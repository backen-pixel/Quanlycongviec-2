-- 560: KHOẢN THU SAI THÌ ĐẢO, KHÔNG XOÁ (docs/35 Lô 0; docs/13 TT1-T4 luật 2, 3 [duyệt]; KT v1 V1–V3, KT v2 T0).
--   Trước: xoa_khoan_thu (532) xoá hẳn dòng thu (có lý do, có nhật ký); xoá chứng từ thì khoản thu đi theo (on delete cascade).
--   Nay:
--   · dao_khoan_thu(id, lý do ≥ 10 ký tự): ghi một dòng âm cùng hoá đơn, cùng đợt, trỏ dòng gốc (dao_cua_id), ngày = hôm nay.
--     Mỗi dòng gốc đảo một lần (chỉ mục duy nhất), dòng đảo không đảo lại. Quyền như cũ: kiem_quyen_tien 'chot'. Báo người chốt tiền
--     + Sale như 532 (tin không có số tiền). xoa_khoan_thu bị bỏ: không còn đường xoá dòng thu.
--   · Trigger chặn sửa / xoá khoan_thu. Chỉ cho đổi dot_id (khoá ngoại đặt null khi luu_dot_tt bỏ đợt).
--   · khoan_thu.chung_tu_id: cascade → restrict. Xoá báo giá nháp (191) không đụng vì báo giá không có khoản thu.
--   · Các hàm cộng so_tien (cap_nhat_tt_hoa_don, ds_chung_tu, tien_du_an, tien_cac_du_an, thieu_thanh_toan, nhắc 482, cọc 490 / 536…)
--     cộng dòng âm là đúng, không sửa thân.
--   · Hai chỗ chặn "còn khoản thu thì không huỷ" đổi từ "có dòng" sang "tổng khác 0": doi_trang_thai_chung_tu (thân 511),
--     xoa_phat_sinh (thân 510). ds_chung_tu_ban_ghi (thân 191), chi_tiet_chung_tu (thân 258) trả thêm dao_cua_id, ly_do, da_dao.
--   · xoa_the (480) vẫn đếm số dòng thu: deal từng có khoản thu, kể cả đã đảo, không xoá được, chuyển Thua / huỷ (giữ vết tiền).
--   SIẾT. Không ai thấy thêm gì, không đổi ai được làm gì. Không sửa 5 hàm chung, gop_doi_tac.
--   Hoàn tác: 560_dao_khoan_thu_rollback.sql (chỉ chạy được khi chưa có dòng đảo).
begin;

alter table public.khoan_thu
  add column dao_cua_id uuid references public.khoan_thu(id) on delete restrict,
  add column ly_do text check (length(ly_do) <= 500);
create unique index khoan_thu_dao_cua_uq on public.khoan_thu (dao_cua_id) where dao_cua_id is not null;
alter table public.khoan_thu drop constraint khoan_thu_so_tien_check;
alter table public.khoan_thu add constraint khoan_thu_so_tien_check
  check ((dao_cua_id is null and so_tien > 0) or (dao_cua_id is not null and so_tien < 0 and length(ly_do) >= 10));
alter table public.khoan_thu drop constraint khoan_thu_chung_tu_id_fkey;
alter table public.khoan_thu add constraint khoan_thu_chung_tu_id_fkey foreign key (chung_tu_id) references public.chung_tu(id) on delete restrict;

create function public.chan_sua_khoan_thu() returns trigger
language plpgsql set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and (to_jsonb(new) - 'dot_id') = (to_jsonb(old) - 'dot_id') then return new; end if;
  raise exception 'Sổ thu chỉ ghi thêm: khoản thu sai thì đảo, không sửa / xoá';
end $$;
create trigger chan_sua_khoan_thu before update or delete on public.khoan_thu for each row execute function public.chan_sua_khoan_thu();
revoke execute on function public.chan_sua_khoan_thu() from public, anon, authenticated;

drop function public.xoa_khoan_thu(uuid, text);
create function public.dao_khoan_thu(p_id uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; k public.khoan_thu; b public.ban_ghi; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_id uuid;
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id for update;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if k.dao_cua_id is not null then raise exception 'Đây là dòng đảo, không đảo lại được'; end if;
  if length(coalesce(v_ly, '')) < 10 then raise exception 'Đảo khoản thu cần ghi lý do (từ 10 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  perform pg_advisory_xact_lock(hashtext('khoan_thu:' || c.ban_ghi_id::text));   -- cùng khoá với ghi_khoan_thu (461)
  if exists (select 1 from public.khoan_thu where dao_cua_id = p_id) then raise exception 'Khoản thu này đã đảo rồi'; end if;
  insert into public.khoan_thu (chung_tu_id, dot_id, so_tien, ngay, hinh_thuc, nguoi_tao, dao_cua_id, ly_do)
  values (k.chung_tu_id, k.dot_id, -k.so_tien, (now() at time zone 'Asia/Ho_Chi_Minh')::date, k.hinh_thuc, public.toi(), p_id, v_ly)
  returning id into v_id;
  perform public.cap_nhat_tt_hoa_don(c.id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', v_id::text, 'INSERT',
          jsonb_build_object('hoa_don', c.id, 'ma_hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'the', c.ban_ghi_id, 'khoan_goc', k.id,
            'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'dot_id', k.dot_id,
            'dot', (select ten from public.ban_ghi_dot_tt where id = k.dot_id), 'ghi_chu', k.ghi_chu, 'nguoi_tao', k.nguoi_tao, 'tao_luc', k.tao_luc),
          jsonb_build_object('hoa_don', c.id, 'dao_cua_id', k.id, 'so_tien', -k.so_tien, 'ly_do', v_ly), c.cong_ty_id, c.he_sinh_thai_id);
  select * into b from public.ban_ghi where id = c.ban_ghi_id;
  if found then
    perform public.bao_nguoi_chot_tien(b, 'Đảo một khoản thu của hoá đơn ' || public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' — ' || public.nhan_ban_ghi(b)
      || '. Lý do: ' || v_ly, true);
  end if;
  return v_id;
end $$;

revoke execute on function public.dao_khoan_thu(uuid, text) from public, anon;
grant execute on function public.dao_khoan_thu(uuid, text) to authenticated;

create or replace function public.ds_chung_tu_ban_ghi(p_ban_ghi uuid)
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
          'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu, 'nguoi', nv.ho_ten, 'dao_cua_id', k.dao_cua_id, 'ly_do', k.ly_do, 'da_dao', exists (select 1 from public.khoan_thu z where z.dao_cua_id = k.id)) order by k.ngay desc, k.tao_luc desc)
          from public.khoan_thu k join ct on ct.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
          left join public.nhan_vien nv on nv.id = k.nguoi_tao), '[]'),
      'tong_hoa_don', coalesce((select sum(tong_tien) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'da_thu', coalesce((select sum(da_thu) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'))));
end $function$;

create or replace function public.chi_tiet_chung_tu(p_id uuid)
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
    'cong_ty', (select jsonb_build_object('ten', ct.ten, 'ma_so_thue', ct.ma_so_thue, 'dia_chi', ct.dia_chi, 'so_dien_thoai', ct.so_dien_thoai, 'email', ct.email, 'mau_in', ct.mau_in)
                from public.cong_ty ct where ct.id = c.cong_ty_id),
    'khach', (select jsonb_build_object('ten', d.ten, 'sdt', d.sdt, 'email', d.email, 'dia_chi', d.dia_chi, 'ma_so_thue', d.ma_so_thue, 'ten_cong_ty', d.ten_cong_ty) from public.doi_tac d where d.id = b.doi_tac_id),
    'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
             'module', (select ma from public.module where id = b.module_id)),
    'dong', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'mo_ta', d.mo_ta, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'don_gia', d.don_gia,
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma, 'nhom', d.nhom, 'quy_cach', d.quy_cach, 'he_so', d.he_so, 'tang', d.tang, 'thanh_tien_khoa', d.thanh_tien_khoa, 'gia_von', d.gia_von) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu, 'dao_cua_id', k.dao_cua_id, 'ly_do', k.ly_do, 'da_dao', exists (select 1 from public.khoan_thu z where z.dao_cua_id = k.id))
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', public.co_quyen_ban_ghi(b.id, 'chot')));
end $function$;

create or replace function public.doi_trang_thai_chung_tu(p_id uuid, p_trang_thai text) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, case c.loai when 'bao_gia' then 'sua' else 'chot' end);
  if c.loai = 'hoa_don' then
    if p_trang_thai <> 'huy' then raise exception 'Trạng thái hoá đơn tự tính theo khoản thu'; end if;
    -- 560: khoản thu đã đảo hết (tổng 0) thì huỷ được; dòng thu và dòng đảo vẫn ở lại sổ
    if coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0) <> 0 then
      raise exception 'Hoá đơn còn khoản thu — đảo khoản thu trước khi huỷ';
    end if;
    if exists (select 1 from public.ban_ghi_phat_sinh p where p.hoa_don_id = p_id
               and exists (select 1 from public.ban_ghi_phat_sinh g where g.dao_id = p.id)) then
      raise exception 'Phát sinh của hoá đơn này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm trước';
    end if;
  end if;
  if c.loai = 'don_hang' and p_trang_thai = 'huy' and exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Đơn đã có hoá đơn — huỷ hoá đơn trước';
  end if;
  begin
    update public.chung_tu set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = p_id;
  exception when check_violation then raise exception 'Trạng thái không hợp lệ cho loại chứng từ này'; end;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', jsonb_build_object('trang_thai', c.trang_thai), jsonb_build_object('trang_thai', p_trang_thai),
          c.cong_ty_id, c.he_sinh_thai_id);
end $$;

create or replace function public.xoa_phat_sinh(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có phát sinh này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để xoá phát sinh' using errcode = '42501'; end if;
  if p.co_phi then perform public.kiem_quyen_tien(b.id, 'chot'); end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p_id) then
    raise exception 'Phát sinh này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm đảo nó trước';
  end if;
  if p.hoa_don_id is not null then
    if coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p.hoa_don_id), 0) <> 0 then   -- 560: đã đảo hết thì qua
      raise exception 'Hoá đơn của phát sinh này còn khoản thu — đảo khoản thu trước';
    end if;
    update public.chung_tu set trang_thai = 'huy', cap_nhat_luc = now() where id = p.hoa_don_id and trang_thai <> 'huy';
  end if;
  delete from public.ban_ghi_phat_sinh where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'DELETE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'co_phi', p.co_phi),
          b.cong_ty_id, b.he_sinh_thai_id);
end $$;

insert into public.schema_migrations (ten) values ('560_dao_khoan_thu');

commit;
