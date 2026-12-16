-- Kiểm 353: công làm việc của một công ty = tổng ngày trong TỪNG đoạn thanh_vien ở công ty đó (không lấy min–max).
-- Tháng 10/2026: 01/10 là thứ Năm, Chủ nhật 04, 11, 18, 25, lịch mặc định T2–T7 (27 ngày làm việc), không có ngày lễ. ROLLBACK.
--   T1 A→B→A: A 01–14/10, B 15–19/10, A lại từ 20/10 (+ đơn nghỉ không lương 16/10, ngày đang làm ở B)
--   T2 chỉ ở A: 01–09/10 và từ 20/10 (khoảng trống 10–19/10, không ở công ty nào)
begin;

-- 367 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
-- mỗi lần gọi một request_id mới, version = bản hiện tại (đọc bỏ qua RLS). Luật cũ được kiểm y như trước.
create function pg_temp.k7_vk(p_ky uuid) returns int language sql security definer as $k7$ select version from public.ky_luong where id = p_ky $k7$;
create function pg_temp.k7_vkt(p_ct uuid, p_thang date) returns int language sql security definer as $k7$
  select version from public.ky_luong where cong_ty_id = p_ct and thang = date_trunc('month', p_thang)::date $k7$;
create function pg_temp.k7_vp(p_id uuid) returns int language sql security definer as $k7$ select version from public.phieu_luong where id = p_id $k7$;
create function pg_temp.tinh_ky_luong(p_ct uuid, p_thang date, p_lay boolean default false) returns uuid language sql as $k7$
  select (public.tinh_ky_luong(gen_random_uuid(), p_ct, p_thang, pg_temp.k7_vkt(p_ct, p_thang), p_lay) ->> 'id')::uuid $k7$;
create function pg_temp.sua_phieu_luong(p_id uuid, p_du jsonb) returns void language plpgsql as $k7$
begin perform public.sua_phieu_luong(gen_random_uuid(), p_id, pg_temp.k7_vp(p_id), p_du); end $k7$;
create function pg_temp.chot_ky_luong(p_ky uuid) returns void language plpgsql as $k7$
begin perform public.chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky)); end $k7$;
create function pg_temp.mo_chot_ky_luong(p_ky uuid, p_ly_do text) returns void language plpgsql as $k7$
begin perform public.mo_chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky), p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
create function pg_temp.ph(p_ct uuid, p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong(p_ct, '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000053b01', 'u53b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000053b01', 'h-353b', 'H53B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000053b01', '30000000-0000-0000-0000-000000053b01', 'A53B', 'A53B', 1),
  ('10000000-0000-0000-0000-000000053b02', '30000000-0000-0000-0000-000000053b01', 'B53B', 'B53B', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000053b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000053b01',
       case when n = 1 then '00000000-0000-0000-0000-000000053b01'::uuid end, '53b-' || n, '2020-01-01'
from generate_series(1, 3) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000053b01', '10000000-0000-0000-0000-000000053b01', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000053b01', '10000000-0000-0000-0000-000000053b02', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000053b02', '10000000-0000-0000-0000-000000053b01', 'nhan_vien', '2020-01-01', '2026-10-14'),
  ('20000000-0000-0000-0000-000000053b02', '10000000-0000-0000-0000-000000053b02', 'nhan_vien', '2026-10-15', '2026-10-19'),
  ('20000000-0000-0000-0000-000000053b02', '10000000-0000-0000-0000-000000053b01', 'nhan_vien', '2026-10-20', null),
  ('20000000-0000-0000-0000-000000053b03', '10000000-0000-0000-0000-000000053b01', 'nhan_vien', '2020-01-01', '2026-10-09'),
  ('20000000-0000-0000-0000-000000053b03', '10000000-0000-0000-0000-000000053b01', 'nhan_vien', '2026-10-20', null);
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh)
select ('20000000-0000-0000-0000-000000053b' || lpad(n::text, 2, '0'))::uuid, 10000000, 10000000 from generate_series(1, 3) n;
insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, trang_thai) values
  ('20000000-0000-0000-0000-000000053b02', '10000000-0000-0000-0000-000000053b01', 'khong_luong', '2026-10-16', '2026-10-16', 1, 'da_duyet');

select pg_temp.la('00000000-0000-0000-0000-000000053b01');
do $$ declare p jsonb; a constant uuid := '10000000-0000-0000-0000-000000053b01'; b constant uuid := '10000000-0000-0000-0000-000000053b02'; begin
  perform pg_temp.tinh_ky_luong(a, '2026-10-01');
  perform pg_temp.tinh_ky_luong(b, '2026-10-01');

  -- T1 ở A: 01–14/10 (12 ngày) + 20–31/10 (11 ngày) = 23; không đếm 15–19/10 (làm ở B)
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000053b02');
  assert (p ->> 'cong_lam_viec')::numeric = 23, 'A→B→A: công ở A chỉ gồm ngày ở A (thấy ' || (p ->> 'cong_lam_viec') || ', mong đợi 23)';
  assert (p ->> 'luong_theo_cong')::numeric = round(10000000 * 23 / 27.0), 'A→B→A: lương theo công ở A theo 23 công';
  assert (p ->> 'nghi_khong_luong')::numeric = 0, 'A→B→A: đơn nghỉ rơi vào ngày làm ở B không tính ở A';
  -- BH L3: A đóng đủ tháng
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000, 'A→B→A: A vẫn đóng BH đủ tháng (L3)';
  -- T1 ở B: 15–19/10 = 4 ngày làm việc, không đóng BH
  p := pg_temp.ph(b, '20000000-0000-0000-0000-000000053b02');
  assert (p ->> 'cong_lam_viec')::numeric = 4, 'A→B→A: công ở B = 4';
  assert (p ->> 'bh_nld')::numeric = 0, 'A→B→A: B không đóng BH';

  -- T2: 01–09/10 (8 ngày) + 20–31/10 (11 ngày) = 19 công; khoảng trống không được tính công; 8 ngày trống < 14 nên vẫn đóng BH
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000053b03');
  assert (p ->> 'cong_lam_viec')::numeric = 19, 'khoảng trống không được tính công (thấy ' || (p ->> 'cong_lam_viec') || ', mong đợi 19)';
  assert (p ->> 'luong_theo_cong')::numeric = round(10000000 * 19 / 27.0), 'lương theo công theo 19 công';
  assert (p ->> 'bh_nld')::numeric = 1050000, '8 ngày trống < 14: vẫn đóng BH';
end $$;
reset role;

rollback;
