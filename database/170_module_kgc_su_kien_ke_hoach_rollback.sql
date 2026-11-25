-- Hoàn tác 170: gỡ ba module mẫu (khong_gian_chung, su_kien, ke_hoach), trả chep_module_mau / dat_chuc_nang_module / tao_khoi_mac_dinh
--   về thân trước 170. DỪNG nếu đã có thẻ trong ba module (không xoá dữ liệu người dùng).
begin;

do $$ begin
  if exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id where m.ma in ('khong_gian_chung', 'su_kien', 'ke_hoach')) then
    raise exception 'Đã có thẻ trong module Không gian chung / Sự kiện / Kế hoạch — chuyển hoặc xoá thẻ trước khi hoàn tác 170';
  end if;
end $$;

drop function public.tao_viec_giao_cheo(uuid, jsonb);

create temp table m170 on commit drop as select id from public.module where ma in ('khong_gian_chung', 'su_kien', 'ke_hoach');
delete from public.khoi_module where module_id in (select id from m170);     -- trigger 031 gỡ cong_ty_module
delete from public.bcn_muc where module_id in (select id from m170);
delete from public.ket_noi_kenh where module_id in (select id from m170);
delete from public.module_truong where module_id in (select id from m170);
delete from public.module_nhan where module_id in (select id from m170);
delete from public.module_nguon where module_id in (select id from m170);
delete from public.module_buoc where module_id in (select id from m170);
delete from public.module_pipeline where module_id in (select id from m170);
delete from public.module where id in (select id from m170);
delete from public.quyen_rieng where quyen ~ '^(khong_gian_chung|su_kien|ke_hoach)\.';
delete from public.vai_tro_quyen where quyen ~ '^(khong_gian_chung|su_kien|ke_hoach)\.';
delete from public.vai_tro_quyen_mau where quyen ~ '^(khong_gian_chung|su_kien|ke_hoach)\.';
delete from public.quyen where module in ('khong_gian_chung', 'su_kien', 'ke_hoach');
delete from public.module_buoc_mau where module_ma in ('khong_gian_chung', 'su_kien', 'ke_hoach');
delete from public.module_mau where ma in ('khong_gian_chung', 'su_kien', 'ke_hoach');
update public.module set chuc_nang = chuc_nang - 'lich' where chuc_nang ? 'lich';

CREATE OR REPLACE FUNCTION public.chep_module_mau(p_hst uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu, b.nhom, b.chuyen_sang
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
$function$;
alter table public.module_mau drop column truong;

CREATE OR REPLACE FUNCTION public.dat_chuc_nang_module(p_module uuid, p_chuc_nang jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; v_k text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_chuc_nang is null or jsonb_typeof(p_chuc_nang) <> 'object' then raise exception 'Dữ liệu chức năng không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_chuc_nang) loop
    -- khoá chỉ thêm vào đây khi khối đó đã có thật
    if v_k <> all (array['doi_tac', 'hoi_thoai', 'tep', 'viec', 'chung_tu', 'hanh_trinh', 'phat_sinh']) then raise exception 'Không có chức năng "%"', v_k; end if;
    if jsonb_typeof(p_chuc_nang -> v_k) <> 'boolean' then raise exception 'Chức năng "%" chỉ bật hoặc tắt', v_k; end if;
  end loop;
  update public.module set chuc_nang = chuc_nang || p_chuc_nang where id = p_module;
end $function$;

CREATE OR REPLACE FUNCTION public.tao_khoi_mac_dinh(p_hst uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_khoi uuid; v_ct uuid;
begin
  insert into public.khoi (he_sinh_thai_id, ma, ten, loai, thu_tu) values
    (p_hst, 'marketing', 'Marketing (chung)', 'chung', 5), (p_hst, 'kinh_doanh', 'Khối Kinh doanh', 'chuc_nang', 10),
    (p_hst, 'san_xuat', 'Khối Sản xuất', 'chuc_nang', 20), (p_hst, 'vc_lap_dat', 'Khối Vận chuyển – Lắp đặt', 'chuc_nang', 30)
  on conflict (he_sinh_thai_id, ma) do nothing;
  insert into public.khoi_module (khoi_id, module_id, he_sinh_thai_id)
  select k.id, m.id, p_hst from public.khoi k
  join public.module m on m.he_sinh_thai_id = p_hst and m.ma = case k.ma when 'marketing' then 'marketing' when 'kinh_doanh' then 'crm'
                                                                         when 'san_xuat' then 'san_xuat' when 'vc_lap_dat' then 'ldvc' end
  where k.he_sinh_thai_id = p_hst
  on conflict do nothing;
  -- đơn vị Marketing chung: nơi nối Trang / OA, nơi thẻ lead nằm trước khi chia cho công ty
  select id into v_khoi from public.khoi where he_sinh_thai_id = p_hst and loai = 'chung';
  select id into v_ct from public.cong_ty where he_sinh_thai_id = p_hst and loai = 'chung';
  if v_ct is null then
    insert into public.cong_ty (he_sinh_thai_id, ma, ten, loai) values (p_hst, 'MKT-CHUNG', 'Marketing chung', 'chung') returning id into v_ct;
  end if;
  insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id) values (v_ct, v_khoi, p_hst) on conflict do nothing;
end $function$;

delete from public.schema_migrations where ten = '170_module_kgc_su_kien_ke_hoach';
commit;
