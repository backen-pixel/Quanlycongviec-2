-- Kiểm chứng CHẶN 1 (Codex hậu kiểm PR #25, commit adbfb16): ngưỡng BH 14 NGÀY làm việc bị cộng lẫn CÔNG (v_kl, 050 dòng 366–368).
-- Điều kiện thực tế: lịch mặc định đã đổi theo L4 ({0,1,1,1,1,1,1}) nên lỗi chỉ xảy ra ở công ty TỰ CẤU HÌNH thứ Bảy nửa công
-- ({0,1,1,1,1,1,0.5}, 8 giờ x 5,5 ngày = 44 giờ/tuần, hợp lệ). Quản trị công ty (to_chuc.sua) lưu lịch đúng như PUT /api/lich
-- (backend/src/routes/lich.js vẫn hiện mặc định cũ T7 = 0,5 khi công ty chưa có dòng lịch, nên bấm Lưu là ghi T7 = 0,5).
-- Mọi bước qua thao tác được phép: quản trị lưu lịch, nhân viên tự gửi đơn (gui_don_nghi), quản trị duyệt (duyet_don_nghi), Tính (tinh_ky_luong).
-- Tháng 10/2026: 01/10 là thứ Năm; CN 04, 11, 18, 25; T7 03, 10, 17, 24, 31; không ngày lễ.
--   E (công ty X, lịch T7 0,5): không lương 05–20/10 = 14 NGÀY làm việc (12 ngày T2–T6 + 2 thứ Bảy) nhưng chỉ 13 CÔNG → luật L4: không đóng BH.
--   G (công ty X): vào 14/10 (11 ngày làm việc trước ngày vào) + không lương 15–17/10 (3 ngày, 2,5 công) = 14 NGÀY → không đóng BH.
--   F (công ty Y, lịch mặc định mới): không lương 05–20/10 = 14 ngày = 14 công → không đóng (đối chứng, đã đúng).
-- Kỳ vọng ĐÚNG theo luật: bh_nld = bh_dn = kpcd = 0 cho cả E và G. Test ĐỎ trên adbfb16 = lỗi có thật. ROLLBACK.
begin;

-- 367 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
-- mỗi lần gọi một request_id mới, version = bản hiện tại (đọc bỏ qua RLS). Luật cũ được kiểm y như trước. (T-454: chép từ 050_chot_ky_kiem_nguon cho test 350 / zz_codex_*; chỉ đổi cách gọi, không đổi điều kiện kiểm.)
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

-- 01 QT quản trị công ty X và Y · 02 E (X, cả tháng) · 03 G (X, vào 14/10) · 04 F (Y, cả tháng, đối chứng)
insert into auth.users (id, email)
select ('00000000-0000-0000-0000-0000c0de01' || lpad(n::text, 2, '0'))::uuid, 'zz1-' || n || '@t.local' from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000c0de0101', 'h-zz1', 'HZZ1');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-0000c0de0101', '30000000-0000-0000-0000-0000c0de0101', 'XZZ1', 'Công ty X (T7 nửa công)', 1),
  ('10000000-0000-0000-0000-0000c0de0102', '30000000-0000-0000-0000-0000c0de0101', 'YZZ1', 'Công ty Y (lịch mặc định)', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai)
select ('20000000-0000-0000-0000-0000c0de01' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-0000c0de0101',
       ('00000000-0000-0000-0000-0000c0de01' || lpad(n::text, 2, '0'))::uuid, 'zz1-' || n,
       case when n = 3 then date '2026-10-14' else date '2020-01-01' end, 'chinh_thuc'
from generate_series(1, 4) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-0000c0de0101', '10000000-0000-0000-0000-0000c0de0101', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-0000c0de0101', '10000000-0000-0000-0000-0000c0de0102', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-0000c0de0102', '10000000-0000-0000-0000-0000c0de0101', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-0000c0de0103', '10000000-0000-0000-0000-0000c0de0101', 'nhan_vien', '2026-10-14', null),
  ('20000000-0000-0000-0000-0000c0de0104', '10000000-0000-0000-0000-0000c0de0102', 'nhan_vien', '2020-01-01', null);
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh)
select ('20000000-0000-0000-0000-0000c0de01' || lpad(n::text, 2, '0'))::uuid, 10000000, 10000000 from generate_series(2, 4) n;

-- Bước 1: quản trị công ty X tự cấu hình lịch thứ Bảy nửa công (đúng câu PUT /api/lich: update không trúng dòng → insert)
select pg_temp.la('00000000-0000-0000-0000-0000c0de0101');
update public.lich_lam_viec set cong_ngay = '{0,1,1,1,1,1,0.5}', gio_vao = '08:00', gio_ra = '17:00', nghi_trua_phut = 60
where cong_ty_id = '10000000-0000-0000-0000-0000c0de0101';
insert into public.lich_lam_viec (cong_ty_id, cong_ngay, gio_vao, gio_ra, nghi_trua_phut)
values ('10000000-0000-0000-0000-0000c0de0101', '{0,1,1,1,1,1,0.5}', '08:00', '17:00', 60);
reset role;

-- nền: đếm ngày / công của các khoảng dùng trong test
do $$ declare x constant uuid := '10000000-0000-0000-0000-0000c0de0101'; begin
  assert (select cong_ngay from public.lich_lam_viec where cong_ty_id = x) = '{0,1,1,1,1,1,0.5}'::numeric[], 'nền: lịch X do quản trị lưu là T7 0,5';
  assert public.ngay_lam_viec_trong_khoang(x, '2026-10-05', '2026-10-20') = 14, 'nền: 05–20/10 = 14 NGÀY làm việc';
  assert public.cong_trong_khoang(x, '2026-10-05', '2026-10-20', true) = 13, 'nền: 05–20/10 = 13 CÔNG (hai thứ Bảy 0,5)';
  assert public.ngay_lam_viec_trong_khoang(x, '2026-10-01', '2026-10-13') = 11, 'nền: trước ngày vào 14/10 = 11 ngày làm việc';
  assert public.ngay_lam_viec_trong_khoang(x, '2026-10-15', '2026-10-17') = 3
     and public.cong_trong_khoang(x, '2026-10-15', '2026-10-17', true) = 2.5, 'nền: 15–17/10 = 3 ngày, 2,5 công';
end $$;

-- Bước 2: nhân viên tự gửi đơn không lương
select pg_temp.la('00000000-0000-0000-0000-0000c0de0102');
select public.gui_don_nghi('10000000-0000-0000-0000-0000c0de0101', 'khong_luong', '2026-10-05', '2026-10-20', null, 'việc gia đình');
select pg_temp.la('00000000-0000-0000-0000-0000c0de0103');
select public.gui_don_nghi('10000000-0000-0000-0000-0000c0de0101', 'khong_luong', '2026-10-15', '2026-10-17', null, 'việc gia đình');
select pg_temp.la('00000000-0000-0000-0000-0000c0de0104');
select public.gui_don_nghi('10000000-0000-0000-0000-0000c0de0102', 'khong_luong', '2026-10-05', '2026-10-20', null, 'việc gia đình');

-- Bước 3: quản trị duyệt đơn rồi Tính lương tháng 10 ở X và Y
select pg_temp.la('00000000-0000-0000-0000-0000c0de0101');
select public.duyet_don_nghi(d.id, true, null) from public.don_nghi d
where d.nhan_vien_id in ('20000000-0000-0000-0000-0000c0de0102', '20000000-0000-0000-0000-0000c0de0103', '20000000-0000-0000-0000-0000c0de0104')
  and d.trang_thai = 'cho_duyet';
select pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000c0de0101', '2026-10-01');
select pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000c0de0102', '2026-10-01');

do $$ declare pe jsonb; pg jsonb; pf jsonb;
  x constant uuid := '10000000-0000-0000-0000-0000c0de0101'; y constant uuid := '10000000-0000-0000-0000-0000c0de0102'; begin
  assert (select count(*) from public.don_nghi where nhan_vien_id in ('20000000-0000-0000-0000-0000c0de0102', '20000000-0000-0000-0000-0000c0de0103',
          '20000000-0000-0000-0000-0000c0de0104') and trang_thai = 'da_duyet') = 3, 'nền: 3 đơn đã duyệt qua duyet_don_nghi';
  pe := pg_temp.ph(x, '20000000-0000-0000-0000-0000c0de0102');
  pg := pg_temp.ph(x, '20000000-0000-0000-0000-0000c0de0103');
  pf := pg_temp.ph(y, '20000000-0000-0000-0000-0000c0de0104');
  assert pe is not null and pg is not null and pf is not null, 'nền: có đủ 3 phiếu';
  assert (pe ->> 'nghi_khong_luong')::numeric = 13, 'nền: phiếu E ghi 13 công nghỉ không lương (thấy ' || (pe ->> 'nghi_khong_luong') || ')';

  -- đối chứng (lịch mặc định mới): 14 ngày = 14 công → không đóng (đã đúng trên adbfb16)
  assert (pf ->> 'bh_nld')::numeric = 0 and (pf ->> 'bh_dn')::numeric = 0, 'đối chứng F (lịch mặc định): 14 ngày không lương → không đóng';

  -- CHẶN 1: công ty T7 0,5 — 14 NGÀY không làm / không hưởng lương nhưng hệ thống cộng CÔNG (13 / 13,5) nên vẫn thu BH
  assert (pe ->> 'bh_nld')::numeric = 0 and (pe ->> 'bh_dn')::numeric = 0 and (pe ->> 'kpcd')::numeric = 0
     and (pg ->> 'bh_nld')::numeric = 0 and (pg ->> 'bh_dn')::numeric = 0 and (pg ->> 'kpcd')::numeric = 0,
     format('CHẶN 1 TÁI HIỆN: 14 ngày làm việc không lương (lịch T7 0,5) vẫn đóng BH. E (không lương 05–20/10): NLĐ %s, DN %s, KPCĐ %s, công hưởng lương %s. '
            'G (vào 14/10 + không lương 15–17/10): NLĐ %s, DN %s, KPCĐ %s. Đúng luật L4: tất cả = 0',
            pe ->> 'bh_nld', pe ->> 'bh_dn', pe ->> 'kpcd', pe ->> 'cong_huong_luong', pg ->> 'bh_nld', pg ->> 'bh_dn', pg ->> 'kpcd');
end $$;
reset role;

rollback;
