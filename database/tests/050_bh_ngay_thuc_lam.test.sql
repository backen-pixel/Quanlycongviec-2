-- Kiểm 050 (LUONG-2, L1, L2, L4): ngưỡng 14 NGÀY làm việc không làm / không hưởng lương đếm cả ngày TRƯỚC khi vào và SAU khi nghỉ trong tháng
-- (không chỉ đơn nghỉ). Tháng 10/2026, lịch mặc định mới (T2–T7 = 1 ngày, CN nghỉ, không có ngày lễ; 27 ngày làm việc; 01/10 là thứ Năm). ROLLBACK.
--   vào 20/10: 16 ngày trước → không đóng · nghỉ việc 05/10: 23 ngày sau → không đóng · vào 10/10: 8 ngày → vẫn đóng
--   vào 14/10 + đơn không lương 15–20/10 (5 ngày): 11 + 5 = 16 → không đóng · ranh giới: không lương 05–19/10 = 13 (đóng), 05–20/10 = 14 (không đóng)
--   L2: BHYT chung ngưỡng với BHXH / BHTN: NLĐ 10,5% = 8 + 1,5 (BHYT) + 1; DN 21,5% gồm BHYT 3% → khi >= 14 cả hai về 0, khi < 14 đủ.
begin;

-- 595 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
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
create function pg_temp.ph(p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000050c01', '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- 01 NS nhân sự · 02 vào 20/10 · 03 nghỉ việc 05/10 · 04 vào 10/10 · 05 cả tháng · 06 đơn không lương 05–23/10 (17 ngày)
-- 07 vào 14/10 + không lương 15–20/10 · 08 không lương 05–19/10 (13) · 09 không lương 05–20/10 (14)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000050c01', 'u50c@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000050c01', 'h-050c', 'H50C');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000050c01', '30000000-0000-0000-0000-000000050c01', 'C50', 'C50', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000050c' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000050c01',
       case when n = 1 then '00000000-0000-0000-0000-000000050c01'::uuid end, '50c-' || n,
       case n when 2 then date '2026-10-20' when 4 then date '2026-10-10' when 7 then date '2026-10-14' else date '2020-01-01' end,
       case when n = 3 then 'nghi_viec' else 'chinh_thuc' end, case when n = 3 then date '2026-10-05' end
from generate_series(1, 9) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
select ('20000000-0000-0000-0000-000000050c' || lpad(n::text, 2, '0'))::uuid, '10000000-0000-0000-0000-000000050c01',
       case when n = 1 then 'nhan_su' else 'nhan_vien' end,
       case n when 2 then date '2026-10-20' when 4 then date '2026-10-10' when 7 then date '2026-10-14' else date '2020-01-01' end,
       case when n = 3 then date '2026-10-05' end
from generate_series(1, 9) n;
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh)
select ('20000000-0000-0000-0000-000000050c' || lpad(n::text, 2, '0'))::uuid, 10000000, 10000000 from generate_series(1, 9) n;
insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, trang_thai) values
  ('20000000-0000-0000-0000-000000050c06', '10000000-0000-0000-0000-000000050c01', 'khong_luong', '2026-10-05', '2026-10-23', 17, 'da_duyet'),
  ('20000000-0000-0000-0000-000000050c07', '10000000-0000-0000-0000-000000050c01', 'khong_luong', '2026-10-15', '2026-10-20', 5, 'da_duyet'),
  ('20000000-0000-0000-0000-000000050c08', '10000000-0000-0000-0000-000000050c01', 'khong_luong', '2026-10-05', '2026-10-19', 13, 'da_duyet'),
  ('20000000-0000-0000-0000-000000050c09', '10000000-0000-0000-0000-000000050c01', 'khong_luong', '2026-10-05', '2026-10-20', 14, 'da_duyet');

do $$ begin
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000050c01', '2026-10-01', '2026-10-31', true) = 27, 'nền: 10/2026 có 27 công (T7 như ngày thường)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000050c01');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050c01', '2026-10-01');

  -- cả tháng: đóng đủ (BH NLĐ 9,5% + BHTN 1% của 10 triệu = 1.050.000; DN 21,5% = 2.150.000)
  p := pg_temp.ph('20000000-0000-0000-0000-000000050c05');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000, 'cả tháng: đóng đủ';

  -- vào ngày 20: 16 ngày trước ngày vào → không đóng
  p := pg_temp.ph('20000000-0000-0000-0000-000000050c02');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0 and (p ->> 'kpcd')::numeric = 0,
         'vào ngày 20/10: không đóng BH (thấy NLĐ ' || (p ->> 'bh_nld') || ', DN ' || (p ->> 'bh_dn') || ')';
  assert exists (select 1 from jsonb_array_elements_text(p -> 'canh_bao') t where t like 'Không làm việc và không hưởng lương từ 14 ngày%'),
         'vào ngày 20/10: có cảnh báo không đóng BH';

  -- nghỉ việc ngày 05: 21 công sau ngày nghỉ → không đóng
  p := pg_temp.ph('20000000-0000-0000-0000-000000050c03');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'nghỉ việc 05/10: không đóng BH (thấy NLĐ ' || (p ->> 'bh_nld') || ')';

  -- vào ngày 10: 7,5 công trước → dưới ngưỡng, vẫn đóng
  p := pg_temp.ph('20000000-0000-0000-0000-000000050c04');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric > 0, 'vào ngày 10/10: vẫn đóng BH';

  -- nhánh cũ: đơn không lương 17 ngày → không đóng (không đổi)
  p := pg_temp.ph('20000000-0000-0000-0000-000000050c06');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'không lương 17 ngày: không đóng BH';

  -- cộng gộp: 11 ngày trước ngày vào + 5 ngày không lương = 16 → không đóng
  p := pg_temp.ph('20000000-0000-0000-0000-000000050c07');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'vào 14/10 + không lương 5 ngày: không đóng BH';

  -- ranh giới 13 / 14 ngày
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050c08') ->> 'bh_nld')::numeric > 0, '13 ngày không lương: vẫn đóng';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050c09') ->> 'bh_nld')::numeric = 0, '14 ngày không lương: không đóng';
end $$;
reset role;

rollback;
