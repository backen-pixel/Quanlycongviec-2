-- Kiểm 050 (LUONG-1): kỳ CHƯA từng chốt luôn lấy hồ sơ riêng hiện tại (sửa lương → Tính → ra lương mới); kỳ ĐÃ TỪNG CHỐT
-- (đã mở chốt lại) giữ ảnh chụp hồ sơ của phiếu đã có; p_lay_lai_ho_so chỉ dành cho quản trị HST ở kỳ đã từng chốt, có nhật ký;
-- ở kỳ chưa từng chốt cờ truyền true vẫn chạy bình thường. ROLLBACK.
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
-- true nếu bị từ chối 42501 VÀ thông báo chứa p_doan
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
-- phiếu (jsonb) của p_nv trong kỳ 10/2026; người gọi phải có luong.tinh
create function pg_temp.ph(p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- 01 NS nhân sự · 02 X (lương 15 triệu) · 03 Z (vào sau lần tính đầu) · 04 W (lúc đầu chưa có lương) · 05 QH quản trị HST
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000050b' || lpad(n::text, 2, '0'))::uuid, 'u50b' || n || '@t.local'
  from generate_series(1, 5) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000050b01', 'h-050b', 'H50B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000050b01', '30000000-0000-0000-0000-000000050b01', 'B50', 'B50', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000050b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000050b01',
       ('00000000-0000-0000-0000-000000050b' || lpad(n::text, 2, '0'))::uuid, '50b-' || n, case when n = 5 then date '2026-11-01' else date '2020-01-01' end
from generate_series(1, 5) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000050b01', '20000000-0000-0000-0000-000000050b05');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050b01', '10000000-0000-0000-0000-000000050b01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050b02', '10000000-0000-0000-0000-000000050b01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050b05', '10000000-0000-0000-0000-000000050b01', 'quan_tri', '2026-11-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000050b02', 15000000, 15000000);

-- tính lần đầu
select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 15000000 and (p ->> 'muc_dong_bh')::numeric = 15000000, 'lần đầu: lấy hồ sơ hiện tại';
  assert p ->> 'cach_tinh_thue' = 'luy_tien' and (p ->> 'doan_phi')::numeric = 0, 'lần đầu: lũy tiến, không đoàn phí';
end $$;
reset role;

-- hồ sơ đổi sau lần tính: lương, mức đóng, cách tính thuế, đoàn viên, lao động nước ngoài; Z và W vào sau
update public.nhan_vien_rieng_tu set luong = 20000000, muc_dong_bhxh = 20000000, cach_tinh_thue = 'khau_tru', cam_ket_08 = true,
  doan_vien_cong_doan = true, lao_dong_nuoc_ngoai = true
where nhan_vien_id = '20000000-0000-0000-0000-000000050b02';
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050b03', '10000000-0000-0000-0000-000000050b01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050b04', '10000000-0000-0000-0000-000000050b01', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values ('20000000-0000-0000-0000-000000050b03', 18000000, 18000000);

-- ═════ kỳ CHƯA từng chốt: sửa phiếu / Tính đều lấy hồ sơ hiện tại ═════
select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ declare p jsonb; v_id uuid; begin
  v_id := (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'id')::uuid;
  perform pg_temp.sua_phieu_luong(v_id, '{"thuong": 1000000}');
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 20000000 and (p ->> 'muc_dong_bh')::numeric = 20000000, 'nháp, sửa phiếu: lương / mức đóng mới (thấy ' || (p ->> 'luong_thoa_thuan') || ')';
  assert p ->> 'cach_tinh_thue' = 'khau_tru' and (p ->> 'doan_phi')::numeric > 0, 'nháp, sửa phiếu: cách tính thuế và đoàn phí mới';
  assert (p ->> 'bh_nld')::numeric = 1900000, 'nháp, sửa phiếu: lao động nước ngoài không BHTN';
  assert (p ->> 'thuong')::numeric = 1000000, 'nháp, sửa phiếu: phần nhập tay vẫn đổi';

  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b03') ->> 'luong_thoa_thuan')::numeric = 18000000, 'nháp, Tính: người mới lấy hồ sơ hiện tại';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b04') ->> 'luong_thoa_thuan')::numeric = 0, 'W chưa có lương: phiếu 0';
  -- cờ true ở kỳ chưa từng chốt: vẫn chạy bình thường, không cần quản trị HST, không lỗi
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01', true);
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'nháp, cờ true: chạy bình thường';
end $$;
reset role;
do $$ begin
  assert (select lan_chot_dau_luc from public.ky_luong where thang = '2026-10-01') is null, 'chưa chốt: lan_chot_dau_luc trống';
  assert not exists (select 1 from public.nhat_ky where hanh_dong = 'TINH_LAI_HO_SO'), 'kỳ chưa từng chốt: cờ không ghi nhật ký';
end $$;

-- chốt rồi mở chốt (quản trị HST): từ đây kỳ "đã từng chốt"
select pg_temp.la('00000000-0000-0000-0000-000000050b05');
do $$ declare v_ky uuid; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  v_ky := (public.xem_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01') -> 'ky' ->> 'id')::uuid;
  perform pg_temp.chot_ky_luong(v_ky);
  perform pg_temp.mo_chot_ky_luong(v_ky, 'sửa một khoản');
end $$;
reset role;
do $$ begin
  assert (select lan_chot_dau_luc from public.ky_luong where thang = '2026-10-01') is not null, 'lần chốt đầu được ghi';
  assert (select trang_thai from public.ky_luong where thang = '2026-10-01') = 'nhap', 'đã mở chốt';
end $$;

-- hồ sơ đổi lần nữa (như tăng lương tháng 11)
update public.nhan_vien_rieng_tu set luong = 99000000, muc_dong_bhxh = 99000000, cach_tinh_thue = 'luy_tien' where nhan_vien_id = '20000000-0000-0000-0000-000000050b02';
update public.nhan_vien_rieng_tu set luong = 77000000 where nhan_vien_id = '20000000-0000-0000-0000-000000050b03';
-- phiếu Z từ trước 050 (chưa có ảnh chụp): dựng từ các cột đã chụp
update public.phieu_luong set ho_so_chup = null where nhan_vien_id = '20000000-0000-0000-0000-000000050b03';
-- W có lương sau lần tính trước: ô ảnh chụp trống → đọc hồ sơ hiện tại
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values ('20000000-0000-0000-0000-000000050b04', 12000000, 12000000);

-- ═════ kỳ ĐÃ từng chốt: giữ ảnh chụp ═════
select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ declare p jsonb; begin
  perform pg_temp.sua_phieu_luong((pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'id')::uuid, '{"thuong": 2000000}');
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 20000000 and (p ->> 'muc_dong_bh')::numeric = 20000000, 'đã từng chốt, sửa phiếu: giữ lương / mức đóng cũ';
  assert p ->> 'cach_tinh_thue' = 'khau_tru' and (p ->> 'doan_phi')::numeric > 0, 'đã từng chốt, sửa phiếu: giữ cách tính thuế / cờ đoàn viên';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'đã từng chốt, Tính: giữ lương cũ';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b03') ->> 'luong_thoa_thuan')::numeric = 18000000, 'phiếu cũ trước 050: giữ lương đã chụp ở cột';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b04') ->> 'luong_thoa_thuan')::numeric = 12000000, 'ô ảnh chụp trống: đọc hồ sơ hiện tại';
  -- nhân sự (không phải quản trị HST) không được lấy lại hồ sơ mới
  assert pg_temp.chan(format('select pg_temp.tinh_ky_luong(%L, %L, true)', '10000000-0000-0000-0000-000000050b01', '2026-10-01'),
                      'chỉ quản trị hệ sinh thái'), 'đã từng chốt: nhân sự dùng cờ lấy lại hồ sơ';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'cờ bị từ chối: phiếu không đổi';
end $$;
reset role;
do $$ begin assert not exists (select 1 from public.nhat_ky where hanh_dong = 'TINH_LAI_HO_SO'), 'cờ bị từ chối: không ghi nhật ký'; end $$;

select pg_temp.la('00000000-0000-0000-0000-000000050b05');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01', true);
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 99000000 and (p ->> 'muc_dong_bh')::numeric = 99000000, 'quản trị HST + cờ: lương / mức đóng mới';
  assert p ->> 'cach_tinh_thue' = 'luy_tien', 'quản trị HST + cờ: cách tính thuế mới (lũy tiến)';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b03') ->> 'luong_thoa_thuan')::numeric = 77000000, 'quản trị HST + cờ: Z lấy lương mới';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where hanh_dong = 'TINH_LAI_HO_SO' and bang = 'ky_luong'
          and nguoi = '00000000-0000-0000-0000-000000050b05' and nhan_vien_id = '20000000-0000-0000-0000-000000050b05') = 1, 'cờ ghi nhật ký TINH_LAI_HO_SO (kỳ + người)';
  update public.nhan_vien_rieng_tu set luong = 1 where nhan_vien_id = '20000000-0000-0000-0000-000000050b02';
end $$;
-- sau khi lấy lại, các lần Tính sau lại giữ ảnh chụp mới
select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'luong_thoa_thuan')::numeric = 99000000, 'sau khi lấy lại: giữ ảnh chụp mới';
end $$;
reset role;

rollback;
