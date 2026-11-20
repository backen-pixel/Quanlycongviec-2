-- Kiểm 050 (LUONG-1): tính lại phiếu ĐÃ CÓ giữ ảnh chụp hồ sơ (lương, mức đóng BH, cách tính thuế, cờ đoàn viên / nước ngoài);
-- chỉ đọc hồ sơ hiện tại khi phiếu chưa có, ô ảnh chụp còn trống, hoặc người gọi truyền p_lay_lai_ho_so = true. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- phiếu (jsonb) của p_nv trong kỳ 10/2026; người gọi phải có luong.tinh
create function pg_temp.ph(p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- 01 NS nhân sự · 02 X (lương 15 triệu) · 03 Z (vào sau lần tính đầu) · 04 W (lúc đầu chưa có lương)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000050b' || lpad(n::text, 2, '0'))::uuid, 'u50b' || n || '@t.local'
  from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000050b01', 'h-050b', 'H50B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000050b01', '30000000-0000-0000-0000-000000050b01', 'B50', 'B50', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000050b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000050b01',
       ('00000000-0000-0000-0000-000000050b' || lpad(n::text, 2, '0'))::uuid, '50b-' || n, '2020-01-01'
from generate_series(1, 4) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050b01', '10000000-0000-0000-0000-000000050b01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050b02', '10000000-0000-0000-0000-000000050b01', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000050b02', 15000000, 15000000);

-- tính lần đầu
select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ declare p jsonb; begin
  perform public.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 15000000 and (p ->> 'muc_dong_bh')::numeric = 15000000, 'lần đầu: lấy hồ sơ hiện tại';
  assert p ->> 'cach_tinh_thue' = 'luy_tien' and (p ->> 'doan_phi')::numeric = 0, 'lần đầu: lũy tiến, không đoàn phí';
end $$;
reset role;

-- hồ sơ đổi sau đó (như tăng lương tháng 11): lương, mức đóng, cách tính thuế, đoàn viên, lao động nước ngoài
update public.nhan_vien_rieng_tu set luong = 20000000, muc_dong_bhxh = 20000000, cach_tinh_thue = 'khau_tru', cam_ket_08 = true,
  doan_vien_cong_doan = true, lao_dong_nuoc_ngoai = true
where nhan_vien_id = '20000000-0000-0000-0000-000000050b02';
-- Z và W vào sau lần tính đầu
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050b03', '10000000-0000-0000-0000-000000050b01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050b04', '10000000-0000-0000-0000-000000050b01', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values ('20000000-0000-0000-0000-000000050b03', 18000000, 18000000);

select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ declare p jsonb; v_id uuid; begin
  -- sửa một phiếu: không kéo hồ sơ mới vào
  v_id := (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'id')::uuid;
  perform public.sua_phieu_luong(v_id, '{"thuong": 1000000}');
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 15000000, 'sửa phiếu: giữ lương thoả thuận cũ (thấy ' || (p ->> 'luong_thoa_thuan') || ')';
  assert (p ->> 'muc_dong_bh')::numeric = 15000000, 'sửa phiếu: giữ mức đóng BH cũ';
  assert p ->> 'cach_tinh_thue' = 'luy_tien', 'sửa phiếu: giữ cách tính thuế cũ';
  assert (p ->> 'doan_phi')::numeric = 0, 'sửa phiếu: không đoàn phí (cờ đoàn viên cũ)';
  assert (p ->> 'bh_nld')::numeric = 1575000, 'sửa phiếu: BHTN vẫn tính (10,5% của 15 triệu) (cờ lao động nước ngoài cũ)';
  assert (p ->> 'thuong')::numeric = 1000000, 'sửa phiếu: phần nhập tay vẫn đổi';

  -- tính lại cả kỳ không cờ: vẫn giữ; người mới (chưa có phiếu) lấy hồ sơ hiện tại
  perform public.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 15000000 and p ->> 'cach_tinh_thue' = 'luy_tien', 'tính lại không cờ: giữ ảnh chụp';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b03') ->> 'luong_thoa_thuan')::numeric = 18000000, 'phiếu chưa có: lấy hồ sơ hiện tại';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b04') ->> 'luong_thoa_thuan')::numeric = 0, 'W chưa có lương: phiếu 0';
end $$;
reset role;

-- phiếu từ trước 050 (chưa có ảnh chụp): dựng từ các cột đã chụp sẵn, không kéo lương mới
update public.phieu_luong set ho_so_chup = null
where nhan_vien_id = '20000000-0000-0000-0000-000000050b03';
update public.nhan_vien_rieng_tu set luong = 99000000 where nhan_vien_id = '20000000-0000-0000-0000-000000050b03';
-- W có lương sau lần tính trước: ô ảnh chụp trống → đọc hồ sơ hiện tại
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values ('20000000-0000-0000-0000-000000050b04', 12000000, 12000000);

select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ declare p jsonb; begin
  perform public.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b03') ->> 'luong_thoa_thuan')::numeric = 18000000, 'phiếu cũ trước 050: giữ lương đã chụp ở cột';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b04') ->> 'luong_thoa_thuan')::numeric = 12000000, 'ô ảnh chụp trống: đọc hồ sơ hiện tại';

  -- cờ rõ ràng: lấy lại hồ sơ hiện tại
  perform public.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01', true);
  p := pg_temp.ph('20000000-0000-0000-0000-000000050b02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 20000000 and (p ->> 'muc_dong_bh')::numeric = 20000000, 'p_lay_lai_ho_so: lương / mức đóng mới';
  assert p ->> 'cach_tinh_thue' = 'khau_tru', 'p_lay_lai_ho_so: cách tính thuế mới';
  assert (p ->> 'doan_phi')::numeric > 0, 'p_lay_lai_ho_so: đoàn phí theo cờ mới';
  assert (p ->> 'bh_nld')::numeric = 1900000, 'p_lay_lai_ho_so: lao động nước ngoài không BHTN → 9,5% của 20 triệu';
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b03') ->> 'luong_thoa_thuan')::numeric = 99000000, 'p_lay_lai_ho_so: Z lấy lương mới';

end $$;
reset role;
-- sau khi lấy lại, các lần sau lại giữ ảnh chụp mới
do $$ begin
  update public.nhan_vien_rieng_tu set luong = 1 where nhan_vien_id = '20000000-0000-0000-0000-000000050b02';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000050b01');
do $$ begin
  perform public.tinh_ky_luong('10000000-0000-0000-0000-000000050b01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-000000050b02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'sau khi lấy lại: giữ ảnh chụp mới';
end $$;
reset role;

rollback;
