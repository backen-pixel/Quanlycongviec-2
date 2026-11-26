-- 191: CHỨNG TỪ ĐỦ HƠN (docs/16 nhánh III).
--   · chung_tu: chiết khấu tổng (chiet_khau_kieu 'tien' | 'phan_tram', chiet_khau, tien_chiet_khau đã tính) + điều khoản thanh toán (dieu_khoan).
--     Tổng: cộng tiền hàng → trừ chiết khấu tổng → thuế giảm cùng tỉ lệ → tong_tien (tinh_tong_chung_tu). Đơn / hoá đơn chép chiết khấu từ gốc.
--     Chứng từ cũ: chiết khấu 0 → tổng không đổi. Hoá đơn phát sinh (130) chèn thẳng, mặc định 0.
--   · Diễn giải từng dòng: mo_ta trên ban_ghi_dong (085) và chung_tu_dong (chụp theo).
--   · tao_bao_gia nhận thêm điều khoản + chiết khấu tổng; chuyen_chung_tu nhận thêm ghi chú + điều khoản (bỏ trống = chép từ gốc).
--   · Báo giá hết hạn tính lúc đọc (bao_gia_het_han): ds_chung_tu (lọc "het_han"), ds_chung_tu_ban_ghi, chi_tiet_chung_tu trả cờ het_han.
--   · xoa_bao_gia_nhap: xoá báo giá còn nháp, cần quyền sửa thẻ + xem tiền, ghi nhật ký.
--   · chi_tiet_chung_tu trả thêm MST / tên công ty khách (190) để in.
--   Quyền giữ như 086 (mọi bảng tiền không policy, chỉ qua hàm). Hàm dựng lại từ thân đang chạy. Cần 086, 190.
--   Hoàn tác: 191_chung_tu_du_rollback.sql.
begin;

alter table public.chung_tu
  add column chiet_khau_kieu text not null default 'tien' check (chiet_khau_kieu in ('tien', 'phan_tram')),
  add column chiet_khau numeric(16, 2) not null default 0 check (chiet_khau >= 0 and (chiet_khau_kieu = 'tien' or chiet_khau <= 100)),
  add column tien_chiet_khau numeric(16, 0) not null default 0 check (tien_chiet_khau >= 0),
  add column dieu_khoan text check (length(dieu_khoan) <= 2000);
alter table public.ban_ghi_dong add column mo_ta text check (length(mo_ta) <= 1000);
alter table public.chung_tu_dong add column mo_ta text;

drop function public.tao_bao_gia(uuid, date, text);
drop function public.chuyen_chung_tu(uuid, date);
drop function public.tao_chung_tu(public.ban_ghi, text, uuid, date, text);

-- Tổng chứng từ: cộng tiền hàng (sau chiết khấu dòng) → trừ chiết khấu tổng → thuế giảm cùng tỉ lệ (chiết khấu thương mại giảm giá tính thuế)
--   → tong_tien = cộng tiền hàng − chiết khấu tổng + thuế. Công nợ / khoản thu dùng tong_tien.
create function public.tinh_tong_chung_tu(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; v_hang numeric; v_thue numeric; v_ck numeric;
begin
  select * into c from public.chung_tu where id = p_id;
  select coalesce(sum(thanh_tien), 0), coalesce(sum(tien_thue), 0) into v_hang, v_thue from public.chung_tu_dong where chung_tu_id = p_id;
  v_ck := case c.chiet_khau_kieu when 'phan_tram' then round(v_hang * c.chiet_khau / 100) else c.chiet_khau end;
  if v_ck > v_hang then
    raise exception 'Chiết khấu tổng (% đ) lớn hơn cộng tiền hàng (% đ)', to_char(v_ck, 'FM999G999G999G999'), to_char(v_hang, 'FM999G999G999G999');
  end if;
  if v_hang > 0 then v_thue := round(v_thue * (v_hang - v_ck) / v_hang); end if;
  update public.chung_tu set tong_truoc_thue = v_hang, tien_chiet_khau = v_ck, tien_thue = v_thue, tong_tien = v_hang - v_ck + v_thue
  where id = p_id;
end $$;

-- Báo giá hết hạn: tính lúc đọc — có hạn, hạn đã qua (giờ Việt Nam), còn nháp / đã gửi. Không cần job.
create function public.bao_gia_het_han(p_loai text, p_trang_thai text, p_han date) returns boolean
language sql stable set search_path = '' as $$
  select p_loai = 'bao_gia' and p_trang_thai in ('nhap', 'da_gui') and p_han is not null and p_han < (now() at time zone 'Asia/Ho_Chi_Minh')::date
$$;

-- Tạo chứng từ + chụp dòng (từ thẻ khi p_goc null, từ chứng từ gốc khi có) + tính tổng. Trả id.
--   p_tt: {han?, ghi_chu?, dieu_khoan?, chiet_khau_kieu?: 'tien'|'phan_tram', chiet_khau?: số}. Chứng từ chuyển tiếp chép chiết khấu tổng của gốc.
create function public.tao_chung_tu(b public.ban_ghi, p_loai text, p_goc uuid, p_tt jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_so int; v_pb int := 1; v_kieu text; v_ck numeric;
begin
  v_kieu := coalesce(nullif(p_tt ->> 'chiet_khau_kieu', ''), 'tien');
  v_ck := coalesce((p_tt ->> 'chiet_khau')::numeric, 0);
  if v_kieu not in ('tien', 'phan_tram') or v_ck < 0 or (v_kieu = 'phan_tram' and v_ck > 100) or (v_kieu = 'tien' and v_ck <> round(v_ck)) then
    raise exception 'Chiết khấu tổng không hợp lệ (số tiền ≥ 0 hoặc 0–100%%)';
  end if;
  if length(p_tt ->> 'ghi_chu') > 2000 or length(p_tt ->> 'dieu_khoan') > 2000 then raise exception 'Ghi chú / điều khoản tối đa 2000 ký tự'; end if;
  perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || p_loai));
  if p_loai = 'bao_gia' then
    select so, max(phien_ban) + 1 into v_so, v_pb from public.chung_tu
      where ban_ghi_id = b.id and loai = 'bao_gia' group by so order by so limit 1;
  end if;
  if v_so is null then
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = p_loai), 0) + 1;
    v_pb := 1;
  end if;
  insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, phien_ban, goc_id, trang_thai, han, ghi_chu, nguoi_tao,
                               dieu_khoan, chiet_khau_kieu, chiet_khau)
  values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_loai, v_so, v_pb, p_goc,
          case p_loai when 'bao_gia' then 'nhap' when 'don_hang' then 'moi' else 'chua_thu' end,
          (p_tt ->> 'han')::date, nullif(trim(p_tt ->> 'ghi_chu'), ''), public.toi(), nullif(trim(p_tt ->> 'dieu_khoan'), ''), v_kieu, v_ck)
  returning id into v_id;
  if p_goc is null then
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta from public.ban_ghi_dong where ban_ghi_id = b.id;
  else
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta from public.chung_tu_dong where chung_tu_id = p_goc;
  end if;
  if not found then raise exception 'Thẻ chưa có dòng hàng — thêm dòng hàng trước khi lập báo giá'; end if;
  perform public.tinh_tong_chung_tu(v_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', v_id::text, 'INSERT', jsonb_build_object('loai', p_loai, 'ma', public.ma_chung_tu(p_loai, v_so, v_pb), 'the', b.id),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $$;

-- Báo giá mới từ dòng hàng hiện tại của thẻ (thẻ đã có báo giá → cùng số, phiên bản kế tiếp).
create function public.tao_bao_gia(p_ban_ghi uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null,
                                   p_chiet_khau numeric default 0, p_chiet_khau_kieu text default 'tien') returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  return public.tao_chung_tu(b, 'bao_gia', null, jsonb_build_object('han', p_han, 'ghi_chu', p_ghi_chu, 'dieu_khoan', p_dieu_khoan,
    'chiet_khau', p_chiet_khau, 'chiet_khau_kieu', p_chiet_khau_kieu));
end $$;

-- Báo giá → đơn hàng (báo giá thành "chấp nhận"); đơn → hoá đơn. Ghi chú / điều khoản bỏ trống thì chép từ gốc; chiết khấu tổng luôn chép từ gốc.
create function public.chuyen_chung_tu(p_id uuid, p_han date default null, p_ghi_chu text default null, p_dieu_khoan text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; b public.ban_ghi; v_loai text;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'hoa_don' then raise exception 'Hoá đơn là chứng từ cuối'; end if;
  if c.trang_thai in ('tu_choi', 'huy') then raise exception 'Chứng từ đã từ chối / huỷ, không chuyển tiếp được'; end if;
  v_loai := case c.loai when 'bao_gia' then 'don_hang' else 'hoa_don' end;
  if exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Chứng từ này đã có % — huỷ cái đó trước nếu muốn lập lại', case v_loai when 'don_hang' then 'đơn hàng' else 'hoá đơn' end;
  end if;
  if c.loai = 'bao_gia' then
    update public.chung_tu set trang_thai = 'chap_nhan', cap_nhat_luc = now() where id = p_id;
  end if;
  return public.tao_chung_tu(b, v_loai, p_id, jsonb_build_object('han', p_han, 'ghi_chu', coalesce(nullif(trim(p_ghi_chu), ''), c.ghi_chu),
    'dieu_khoan', coalesce(nullif(trim(p_dieu_khoan), ''), c.dieu_khoan), 'chiet_khau', c.chiet_khau, 'chiet_khau_kieu', c.chiet_khau_kieu));
end $$;

-- Xoá báo giá NHÁP (chưa gửi). Cần quyền sửa thẻ + xem tiền. Ghi nhật ký DELETE kèm mã. Báo giá đã gửi / chấp nhận / từ chối thì giữ.
create function public.xoa_bao_gia_nhap(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'sua');
  if c.loai <> 'bao_gia' or c.trang_thai <> 'nhap' then raise exception 'Chỉ xoá được báo giá còn nháp (chưa gửi khách)'; end if;
  if exists (select 1 from public.chung_tu where goc_id = p_id) then raise exception 'Báo giá đã có đơn hàng — không xoá được'; end if;
  delete from public.chung_tu where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'DELETE', jsonb_build_object('ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id,
          'tong_tien', c.tong_tien), c.cong_ty_id, c.he_sinh_thai_id);
end $$;

CREATE OR REPLACE FUNCTION public.ds_dong_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền "Xem giá trị tiền" của thẻ này' using errcode = '42501';
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_dong', p_ban_ghi::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  return (select jsonb_build_object(
      'dong', coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'hang_hoa_id', d.hang_hoa_id, 'ma', h.ma, 'ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi,
          'so_luong', d.so_luong, 'don_gia', d.don_gia, 'chiet_khau', d.chiet_khau, 'thue', d.thue,
          'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue) order by d.thu_tu) filter (where d.id is not null), '[]'),
      'tong_truoc_thue', coalesce(sum(d.thanh_tien), 0), 'tien_thue', coalesce(sum(d.tien_thue), 0),
      'tong', coalesce(sum(d.thanh_tien + d.tien_thue), 0),
      'sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'))
    from (select 1) x left join public.ban_ghi_dong d on d.ban_ghi_id = p_ban_ghi left join public.hang_hoa h on h.id = d.hang_hoa_id);
end $function$;

CREATE OR REPLACE FUNCTION public.luu_dong_ban_ghi(p_ban_ghi uuid, p_ds jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v jsonb; h public.hang_hoa; v_i int := 0; v_tong numeric; v_cu numeric;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền sửa thẻ và "Xem giá trị tiền" để sửa dòng hàng' using errcode = '42501';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách dòng hàng không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 200 then raise exception 'Mỗi thẻ tối đa 200 dòng hàng'; end if;
  delete from public.ban_ghi_dong where ban_ghi_id = p_ban_ghi;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    h := null;
    if nullif(v ->> 'hang_hoa_id', '') is not null then
      select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid
        and he_sinh_thai_id = b.he_sinh_thai_id and (cong_ty_id is null or cong_ty_id = b.cong_ty_id);
      if not found then raise exception 'Dòng %: hàng không có trong danh mục của công ty này', v_i; end if;
    end if;
    begin
      insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta)
      values (p_ban_ghi, v_i, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái'),
        (v ->> 'so_luong')::numeric, coalesce((v ->> 'don_gia')::numeric, h.gia_ban), coalesce((v ->> 'chiet_khau')::numeric, 0),
        coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''));
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
      raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự)', v_i;
    end;
  end loop;

  select sum(thanh_tien + tien_thue) into v_tong from public.ban_ghi_dong where ban_ghi_id = p_ban_ghi;
  if v_tong is not null then
    select gia_tri into v_cu from public.ban_ghi_nhay_cam where ban_ghi_id = p_ban_ghi;
    if v_cu is distinct from v_tong then
      insert into public.ban_ghi_nhay_cam values (p_ban_ghi, v_tong) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
      values (auth.uid(), 'ban_ghi_nhay_cam', p_ban_ghi::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri'), 'tu', 'dong_hang'),
              b.cong_ty_id, b.he_sinh_thai_id);
    end if;
  end if;
  return coalesce(v_tong, 0);
end $function$;

CREATE OR REPLACE FUNCTION public.chi_tiet_chung_tu(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.chung_tu; b public.ban_ghi;
begin
  select * into c from public.chung_tu where id = p_id;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'XEM', c.cong_ty_id, c.he_sinh_thai_id);
  return to_jsonb(c) || jsonb_build_object(
    'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban),
    'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
    'xoa_duoc', c.loai = 'bao_gia' and c.trang_thai = 'nhap' and public.co_quyen_ban_ghi(b.id, 'sua'),
    'goc', (select jsonb_build_object('id', g.id, 'loai', g.loai, 'ma', public.ma_chung_tu(g.loai, g.so, g.phien_ban)) from public.chung_tu g where g.id = c.goc_id),
    'tiep', (select jsonb_agg(jsonb_build_object('id', x.id, 'loai', x.loai, 'ma', public.ma_chung_tu(x.loai, x.so, x.phien_ban), 'trang_thai', x.trang_thai))
             from public.chung_tu x where x.goc_id = c.id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = c.nguoi_tao),
    'cong_ty', (select jsonb_build_object('ten', ct.ten, 'ma_so_thue', ct.ma_so_thue, 'dia_chi', ct.dia_chi, 'so_dien_thoai', ct.so_dien_thoai, 'email', ct.email)
                from public.cong_ty ct where ct.id = c.cong_ty_id),
    'khach', (select jsonb_build_object('ten', d.ten, 'sdt', d.sdt, 'email', d.email, 'dia_chi', d.dia_chi, 'ma_so_thue', d.ma_so_thue, 'ten_cong_ty', d.ten_cong_ty) from public.doi_tac d where d.id = b.doi_tac_id),
    'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
             'module', (select ma from public.module where id = b.module_id)),
    'dong', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'don_gia', d.don_gia,
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu)
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', public.co_quyen_ban_ghi(b.id, 'chot')));
end $function$;

CREATE OR REPLACE FUNCTION public.ds_chung_tu_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', 'the:' || p_ban_ghi, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  return (with ct as (
      select c.*, public.ma_chung_tu(c.loai, c.so, c.phien_ban) ma,
        coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0) da_thu
      from public.chung_tu c where c.ban_ghi_id = p_ban_ghi)
    select jsonb_build_object(
      'chung_tu', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'loai', loai, 'ma', ma, 'phien_ban', phien_ban, 'goc_id', goc_id,
          'trang_thai', trang_thai, 'ngay', ngay, 'han', han, 'tong_tien', tong_tien, 'da_thu', da_thu,
          'het_han', public.bao_gia_het_han(loai, trang_thai, han),
          'con_no', case when loai = 'hoa_don' and trang_thai <> 'huy' then tong_tien - da_thu end,
          'co_tiep', exists (select 1 from public.chung_tu x where x.goc_id = ct.id and x.trang_thai <> 'huy'))
          order by loai, so, phien_ban desc) from ct), '[]'),
      'dot', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
          'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.dot_id = d.id), 0)) order by d.thu_tu)
          from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_ban_ghi), '[]'),
      'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'hoa_don_id', k.chung_tu_id, 'hoa_don', ct.ma, 'dot', d.ten, 'so_tien', k.so_tien,
          'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu, 'nguoi', nv.ho_ten) order by k.ngay desc, k.tao_luc desc)
          from public.khoan_thu k join ct on ct.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
          left join public.nhan_vien nv on nv.id = k.nguoi_tao), '[]'),
      'tong_hoa_don', coalesce((select sum(tong_tien) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'da_thu', coalesce((select sum(da_thu) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'))));
end $function$;

CREATE OR REPLACE FUNCTION public.ds_chung_tu(p_cong_ty uuid, p_loai text, p_loc jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_tim text := lower(nullif(trim(p_loc ->> 'tim'), ''));
begin
  if p_loai not in ('bao_gia', 'don_hang', 'hoa_don') then raise exception 'Loại chứng từ không hợp lệ'; end if;
  select coalesce(jsonb_agg(x order by x ->> 'ngay' desc, x ->> 'ma' desc), '[]') into v from (
    select jsonb_build_object('id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai, 'ngay', c.ngay, 'han', c.han, 'het_han', public.bao_gia_het_han(c.loai, c.trang_thai, c.han),
        'tong_tien', c.tong_tien, 'da_thu', t.thu, 'con_no', case when c.loai = 'hoa_don' and c.trang_thai <> 'huy' then c.tong_tien - t.thu end,
        'ban_ghi_id', b.id, 'the_so', b.so, 'tieu_de', b.tieu_de, 'module', m.ma, 'khach', d.ten, 'phu_trach', nv.ho_ten) x
    from public.chung_tu c
    join public.ban_ghi b on b.id = c.ban_ghi_id
    join public.module m on m.id = b.module_id
    left join public.doi_tac d on d.id = b.doi_tac_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k where k.chung_tu_id = c.id) t
    where c.cong_ty_id = p_cong_ty and c.loai = p_loai
      and (nullif(p_loc ->> 'trang_thai', '') is null or c.trang_thai = p_loc ->> 'trang_thai')
      and (nullif(p_loc ->> 'tu', '') is null or c.ngay >= (p_loc ->> 'tu')::date)
      and (nullif(p_loc ->> 'den', '') is null or c.ngay <= (p_loc ->> 'den')::date)
      and (coalesce((p_loc ->> 'het_han')::boolean, false) = false or public.bao_gia_het_han(c.loai, c.trang_thai, c.han))
      and (coalesce((p_loc ->> 'con_no')::boolean, false) = false or (c.trang_thai <> 'huy' and c.tong_tien > t.thu))
      and (v_tim is null or lower(public.ma_chung_tu(c.loai, c.so, c.phien_ban)) like '%' || v_tim || '%'
           or lower(b.tieu_de) like '%' || v_tim || '%' or lower(coalesce(d.ten, '')) like '%' || v_tim || '%')
      and public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    order by c.ngay desc limit 1000) s;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ds:' || p_loai, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $function$;

revoke execute on function public.tao_chung_tu(public.ban_ghi, text, uuid, jsonb), public.tinh_tong_chung_tu(uuid),
  public.bao_gia_het_han(text, text, date) from public, anon, authenticated;
revoke execute on function public.tao_bao_gia(uuid, date, text, text, numeric, text), public.chuyen_chung_tu(uuid, date, text, text),
  public.xoa_bao_gia_nhap(uuid) from public, anon;
grant execute on function public.tao_bao_gia(uuid, date, text, text, numeric, text), public.chuyen_chung_tu(uuid, date, text, text),
  public.xoa_bao_gia_nhap(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('191_chung_tu_du');
commit;
