-- 250: DÒNG HÀNG NHƯ QLCV1 (CommercialItemsTable / quotationExcelParser): nhóm hạng mục, quy cách, hệ số, hàng tặng, khoá thành tiền.
--   Áp cho dòng hàng của thẻ (ban_ghi_dong) và dòng chứng từ (chung_tu_dong — báo giá / đơn / hoá đơn chụp lại từ thẻ).
--   · nhom: tên nhóm hạng mục ("I. TỦ BẾP"); dòng liền nhau cùng nhóm in chung một khối, có tổng nhóm.
--   · quy_cach: chữ quy cách / kích thước ("Ngang 3650 × Cao 720"); he_so: hệ số quy cách / m² (thành tiền = SL × hệ số × ĐG × (100 − CK%)).
--   · tang: hàng tặng / hỗ trợ — thành tiền 0. thanh_tien_khoa: giữ đúng thành tiền (vd. số trong file Excel báo giá) thay vì tính lại.
--   thanh_tien / tien_thue vẫn là cột tính sẵn (tạo lại theo công thức mới — số cũ không đổi vì he_so = 1, không khoá, không tặng).
--   Hàm đọc / lưu / chụp chứng từ trả và chép thêm 5 trường; ghi_phat_sinh không đổi (dùng mặc định).
begin;

alter table public.ban_ghi_dong
  add column nhom text constraint ban_ghi_dong_nhom_check check (nhom is null or length(nhom) <= 200),
  add column quy_cach text constraint ban_ghi_dong_quy_cach_check check (quy_cach is null or length(quy_cach) <= 200),
  add column he_so numeric(14, 6) not null default 1 constraint ban_ghi_dong_he_so_check check (he_so > 0),
  add column tang boolean not null default false,
  add column thanh_tien_khoa numeric(16, 0) constraint ban_ghi_dong_thanh_tien_khoa_check check (thanh_tien_khoa is null or thanh_tien_khoa >= 0);
alter table public.ban_ghi_dong drop column tien_thue, drop column thanh_tien;
alter table public.ban_ghi_dong
  add column thanh_tien numeric(16, 0) generated always as
    (case when tang then 0 else coalesce(thanh_tien_khoa, round(so_luong * he_so * don_gia * (100 - chiet_khau) / 100)) end) stored,
  add column tien_thue numeric(16, 0) generated always as
    (round((case when tang then 0 else coalesce(thanh_tien_khoa, round(so_luong * he_so * don_gia * (100 - chiet_khau) / 100)) end) * thue / 100)) stored;

alter table public.chung_tu_dong
  add column nhom text constraint chung_tu_dong_nhom_check check (nhom is null or length(nhom) <= 200),
  add column quy_cach text constraint chung_tu_dong_quy_cach_check check (quy_cach is null or length(quy_cach) <= 200),
  add column he_so numeric(14, 6) not null default 1 constraint chung_tu_dong_he_so_check check (he_so > 0),
  add column tang boolean not null default false,
  add column thanh_tien_khoa numeric(16, 0) constraint chung_tu_dong_thanh_tien_khoa_check check (thanh_tien_khoa is null or thanh_tien_khoa >= 0);
alter table public.chung_tu_dong drop column tien_thue, drop column thanh_tien;
alter table public.chung_tu_dong
  add column thanh_tien numeric(16, 0) generated always as
    (case when tang then 0 else coalesce(thanh_tien_khoa, round(so_luong * he_so * don_gia * (100 - chiet_khau) / 100)) end) stored,
  add column tien_thue numeric(16, 0) generated always as
    (round((case when tang then 0 else coalesce(thanh_tien_khoa, round(so_luong * he_so * don_gia * (100 - chiet_khau) / 100)) end) * thue / 100)) stored;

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
          'so_luong', d.so_luong, 'don_gia', d.don_gia, 'chiet_khau', d.chiet_khau, 'thue', d.thue, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa, 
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
      insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta,
                                       nhom, quy_cach, he_so, tang, thanh_tien_khoa)
      values (p_ban_ghi, v_i, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(trim(v ->> 'don_vi'), ''), h.don_vi, 'cái'),
        (v ->> 'so_luong')::numeric, coalesce((v ->> 'don_gia')::numeric, h.gia_ban), coalesce((v ->> 'chiet_khau')::numeric, 0),
        coalesce((v ->> 'thue')::numeric, 0), nullif(trim(v ->> 'mo_ta'), ''),
        nullif(trim(v ->> 'nhom'), ''), nullif(trim(v ->> 'quy_cach'), ''), coalesce((v ->> 'he_so')::numeric, 1),
        coalesce((v ->> 'tang')::boolean, false), (v ->> 'thanh_tien_khoa')::numeric);
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range or invalid_parameter_value then
      raise exception 'Dòng %: dữ liệu không hợp lệ (cần tên, số lượng > 0, đơn giá ≥ 0, chiết khấu / thuế 0–100%%, diễn giải ≤ 1000 ký tự, nhóm / quy cách ≤ 200 ký tự, hệ số > 0, thành tiền khoá ≥ 0)', v_i;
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

CREATE OR REPLACE FUNCTION public.tao_chung_tu(b ban_ghi, p_loai text, p_goc uuid, p_tt jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa from public.ban_ghi_dong where ban_ghi_id = b.id;
  else
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, thanh_tien_khoa from public.chung_tu_dong where chung_tu_id = p_goc;
  end if;
  if not found then raise exception 'Thẻ chưa có dòng hàng — thêm dòng hàng trước khi lập báo giá'; end if;
  perform public.tinh_tong_chung_tu(v_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', v_id::text, 'INSERT', jsonb_build_object('loai', p_loai, 'ma', public.ma_chung_tu(p_loai, v_so, v_pb), 'the', b.id),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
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
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu)
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', public.co_quyen_ban_ghi(b.id, 'chot')));
end $function$;

commit;
