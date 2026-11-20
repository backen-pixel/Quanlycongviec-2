-- Kiểm 050, các quyết định anh Hùng 20/11 (L1–L4) về bảo hiểm và lịch làm việc. ROLLBACK.
--   L1 ngày trước khi vào / sau khi nghỉ tính vào ngưỡng 14 (đã xanh từ bản vá đầu) · L2 BHYT chung ngưỡng 14 với BHXH / BHTN (đã xanh từ trước)
--   L3 chuyển công ty giữa tháng → đóng BH cả tháng ở công ty CŨ · L4 thứ Bảy như ngày thường (ngưỡng đếm theo NGÀY làm việc)
-- Tháng 10/2026: 01/10 là thứ Năm; Chủ nhật 04, 11, 18, 25; lịch mặc định mới T2–T7 → 27 ngày làm việc; không có ngày lễ.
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
-- phiếu 10/2026 của p_nv ở công ty p_ct (người gọi phải có luong.tinh ở công ty đó)
create function pg_temp.ph(p_ct uuid, p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong(p_ct, '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- 01 NS nhân sự cả A và B (có phiếu, không liên quan) · 02 T1 chuyển A→B đúng ngày hôm sau (A hết 14/10, B từ 15/10)
-- 03 T2 A hết 14/10, B từ 16/10 (có khoảng trống: không phải chuyển) · 04 T3 A hết 30/09, B từ 01/10 (chuyển đúng ngày 1)
-- 05 T4 A hết 31/10 (ngày cuối), B từ 01/11 · 06 T5 nghỉ hẳn ở A từ 05/10 (không có dòng nối tiếp)
-- 07 T6 công ty C (lịch riêng có thứ Bảy 0,5) vào 20/10
-- 08 T7 A→B→A: A hết 14/10, B 15–19/10, A lại từ 20/10 · 09 T8 A→B→C: A hết 14/10, B 15–19/10, C từ 20/10
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000050e01', 'u50e@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000050e01', 'h-050e', 'H50E');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000050e01', '30000000-0000-0000-0000-000000050e01', 'A50E', 'Công ty A50E', 1),
  ('10000000-0000-0000-0000-000000050e02', '30000000-0000-0000-0000-000000050e01', 'B50E', 'Công ty B50E', 1),
  ('10000000-0000-0000-0000-000000050e03', '30000000-0000-0000-0000-000000050e01', 'C50E', 'Công ty C50E', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000050e' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000050e01',
       case when n = 1 then '00000000-0000-0000-0000-000000050e01'::uuid end, '50e-' || n,
       case when n = 7 then date '2026-10-20' else date '2020-01-01' end,
       case when n = 6 then 'nghi_viec' else 'chinh_thuc' end, case when n = 6 then date '2026-10-05' end
from generate_series(1, 9) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000050e01', '10000000-0000-0000-0000-000000050e01', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000050e01', '10000000-0000-0000-0000-000000050e02', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000050e01', '10000000-0000-0000-0000-000000050e03', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000050e02', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-10-14'),
  ('20000000-0000-0000-0000-000000050e02', '10000000-0000-0000-0000-000000050e02', 'nhan_vien', '2026-10-15', null),
  ('20000000-0000-0000-0000-000000050e03', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-10-14'),
  ('20000000-0000-0000-0000-000000050e03', '10000000-0000-0000-0000-000000050e02', 'nhan_vien', '2026-10-16', null),
  ('20000000-0000-0000-0000-000000050e04', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-09-30'),
  ('20000000-0000-0000-0000-000000050e04', '10000000-0000-0000-0000-000000050e02', 'nhan_vien', '2026-10-01', null),
  ('20000000-0000-0000-0000-000000050e05', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-10-31'),
  ('20000000-0000-0000-0000-000000050e05', '10000000-0000-0000-0000-000000050e02', 'nhan_vien', '2026-11-01', null),
  ('20000000-0000-0000-0000-000000050e06', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-10-05'),
  ('20000000-0000-0000-0000-000000050e07', '10000000-0000-0000-0000-000000050e03', 'nhan_vien', '2026-10-20', null),
  ('20000000-0000-0000-0000-000000050e08', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-10-14'),
  ('20000000-0000-0000-0000-000000050e08', '10000000-0000-0000-0000-000000050e02', 'nhan_vien', '2026-10-15', '2026-10-19'),
  ('20000000-0000-0000-0000-000000050e08', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2026-10-20', null),
  ('20000000-0000-0000-0000-000000050e09', '10000000-0000-0000-0000-000000050e01', 'nhan_vien', '2020-01-01', '2026-10-14'),
  ('20000000-0000-0000-0000-000000050e09', '10000000-0000-0000-0000-000000050e02', 'nhan_vien', '2026-10-15', '2026-10-19'),
  ('20000000-0000-0000-0000-000000050e09', '10000000-0000-0000-0000-000000050e03', 'nhan_vien', '2026-10-20', null);
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh)
select ('20000000-0000-0000-0000-000000050e' || lpad(n::text, 2, '0'))::uuid, 10000000, 10000000 from generate_series(1, 9) n;
-- công ty C tự cấu hình lịch: thứ Bảy nửa công (giữ nguyên, không bị đổi sang mặc định mới)
insert into public.lich_lam_viec (cong_ty_id, cong_ngay) values ('10000000-0000-0000-0000-000000050e03', '{0,1,1,1,1,1,0.5}');
-- công ty A: dòng lịch mới tạo lấy mặc định mới
insert into public.lich_lam_viec (cong_ty_id) values ('10000000-0000-0000-0000-000000050e01');

-- ═════════════ L4: thứ Bảy như ngày thường ═════════════
do $$ begin
  assert (select cong_ngay from public.lich_lam_viec where cong_ty_id = '10000000-0000-0000-0000-000000050e01') = '{0,1,1,1,1,1,1}'::numeric[],
         'L4: cột lich_lam_viec.cong_ngay mặc định mới {0,1,1,1,1,1,1}';
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000050e02', '2026-10-01', '2026-10-31', true) = 27,
         'L4: công ty chưa có dòng lịch: dự phòng mới, 27 công (T7 = 1)';
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000050e01', '2026-10-03', '2026-10-03', true) = 1, 'L4: một thứ Bảy = 1 công';
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000050e03', '2026-10-01', '2026-10-31', true) = 24.5, 'L4: lịch tự cấu hình T7 0,5 giữ nguyên';
  assert public.ngay_lam_viec_trong_khoang('10000000-0000-0000-0000-000000050e03', '2026-10-01', '2026-10-31') = 27,
         'L4: ngưỡng 14 đếm NGÀY: thứ Bảy 0,5 vẫn là 1 ngày';
  assert public.ngay_lam_viec_trong_khoang('10000000-0000-0000-0000-000000050e01', '2026-10-01', '2026-10-31') = 27, 'L4: 27 ngày làm việc';
  assert public.ngay_lam_viec_trong_khoang('10000000-0000-0000-0000-000000050e01', '2026-10-05', '2026-10-04') = 0, 'L4: khoảng ngược = 0';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000050e01');
do $$ declare p jsonb; a constant uuid := '10000000-0000-0000-0000-000000050e01'; b constant uuid := '10000000-0000-0000-0000-000000050e02'; begin
  perform pg_temp.tinh_ky_luong(a, '2026-10-01');
  perform pg_temp.tinh_ky_luong(b, '2026-10-01');
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050e03', '2026-10-01');

  -- ═════ L3: chuyển A→B đúng ngày hôm sau ═════
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e02');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000,
         'L3: công ty cũ đóng BH đủ tháng (thấy NLĐ ' || (p ->> 'bh_nld') || ', DN ' || (p ->> 'bh_dn') || ')';
  assert (p ->> 'cong_lam_viec')::numeric = 12, 'L3: lương theo công vẫn theo ngày thực làm ở công ty cũ (01–14/10 trừ CN = 12)';
  assert (p ->> 'luong_theo_cong')::numeric = round(10000000 * 12 / 27.0), 'L3: lương theo công ở công ty cũ';
  p := pg_temp.ph(b, '20000000-0000-0000-0000-000000050e02');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0 and (p ->> 'kpcd')::numeric = 0,
         'L3: công ty mới không đóng BH tháng chuyển đến (thấy NLĐ ' || (p ->> 'bh_nld') || ')';
  assert exists (select 1 from jsonb_array_elements_text(p -> 'canh_bao') t
                 where t = 'Chuyển từ Công ty A50E giữa tháng: bảo hiểm tháng này đóng ở công ty cũ'), 'L3: cảnh báo trên phiếu công ty mới';
  assert (p ->> 'luong_theo_cong')::numeric > 0, 'L3: công ty mới vẫn trả lương theo công thực làm';

  -- có khoảng trống (A hết 14/10, B từ 16/10): không phải chuyển → L1 như thường
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e03');
  assert (p ->> 'bh_nld')::numeric = 0, 'L3: có khoảng trống: công ty cũ không đóng (15 ngày sau khi rời ≥ 14)';
  p := pg_temp.ph(b, '20000000-0000-0000-0000-000000050e03');
  assert (p ->> 'bh_nld')::numeric = 1050000, 'L3: có khoảng trống: công ty mới đóng (13 ngày trước khi vào < 14)';

  -- chuyển đúng ngày 1 (A hết 30/09, B từ 01/10): mỗi bên bình thường
  p := pg_temp.ph(b, '20000000-0000-0000-0000-000000050e04');
  assert (p ->> 'bh_nld')::numeric = 1050000 and not exists (select 1 from jsonb_array_elements_text(p -> 'canh_bao') t where t like 'Chuyển từ%'),
         'L3: chuyển đúng ngày 1: công ty mới đóng bình thường, không cảnh báo';
  -- A hết ngày cuối tháng, B từ 01/11: A đóng bình thường
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e05');
  assert (p ->> 'bh_nld')::numeric = 1050000, 'L3: hết đúng ngày cuối tháng: công ty cũ đóng bình thường';
  assert pg_temp.ph(b, '20000000-0000-0000-0000-000000050e05') is null, 'L3: chưa có phiếu 10/2026 ở công ty mới';

  -- nghỉ hẳn (không có dòng nối tiếp): giữ L1
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e06');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'L1: nghỉ hẳn 05/10: ngày sau khi nghỉ tính vào 14, không đóng';

  -- một tháng, mỗi người chuyển công ty cùng HST đóng BH đúng MỘT công ty
  -- A→B→A: A (đoạn đầu và đoạn cuối) đóng đủ tháng; B (chỉ đoạn giữa tháng) không đóng, có cảnh báo
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e08');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000,
         'A→B→A: công ty đầu và cuối tháng đóng BH đủ (thấy NLĐ ' || coalesce(p ->> 'bh_nld', 'null') || ')';
  p := pg_temp.ph(b, '20000000-0000-0000-0000-000000050e08');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'A→B→A: công ty đoạn giữa không đóng BH';
  assert exists (select 1 from jsonb_array_elements_text(p -> 'canh_bao') t where t like 'Chuyển từ Công ty A50E giữa tháng%'), 'A→B→A: cảnh báo ở công ty đoạn giữa';
  -- A→B→C: chỉ A đóng
  assert (pg_temp.ph(a, '20000000-0000-0000-0000-000000050e09') ->> 'bh_nld')::numeric = 1050000, 'A→B→C: công ty đầu đóng';
  assert (pg_temp.ph(b, '20000000-0000-0000-0000-000000050e09') ->> 'bh_nld')::numeric = 0, 'A→B→C: công ty giữa không đóng';
  assert (pg_temp.ph('10000000-0000-0000-0000-000000050e03', '20000000-0000-0000-0000-000000050e09') ->> 'bh_nld')::numeric = 0, 'A→B→C: công ty cuối không đóng';

  -- L4: công ty C, vào 20/10; trước ngày vào 01–19/10 trừ CN 04, 11, 18 = 16 ngày (kể cả thứ Bảy nửa công = 1 ngày) → không đóng
  p := pg_temp.ph('10000000-0000-0000-0000-000000050e03', '20000000-0000-0000-0000-000000050e07');
  assert (p ->> 'bh_nld')::numeric = 0, 'L4: ngưỡng đếm ngày, không đếm công 0,5';

  -- L2: BHYT chung ngưỡng với BHXH / BHTN: NLĐ gồm BHYT 1,5%, DN gồm BHYT 3%
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e01');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000,
         'L2: < 14 ngày: cả phần BHYT (1,5% NLĐ, 3% DN) cùng được đóng: NLĐ 10,5% = 8+1,5+1; DN 21,5%';
  p := pg_temp.ph(a, '20000000-0000-0000-0000-000000050e06');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'L2: >= 14 ngày: BHYT cả hai phần = 0 cùng BHXH / BHTN (tổng = 0)';
end $$;
reset role;

-- câu UPDATE đổi lịch cũ sang mặc định mới (hàm nội bộ doi_lich_mac_dinh_cu, chạy đúng câu của migration trên dòng lịch cũ dựng ở đây)
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000050e11', '30000000-0000-0000-0000-000000050e01', 'D1', 'D1'),
  ('10000000-0000-0000-0000-000000050e12', '30000000-0000-0000-0000-000000050e01', 'D2', 'D2'),
  ('10000000-0000-0000-0000-000000050e13', '30000000-0000-0000-0000-000000050e01', 'D3', 'D3');
insert into public.lich_lam_viec (cong_ty_id, cong_ngay, gio_vao, gio_ra, nghi_trua_phut) values
  ('10000000-0000-0000-0000-000000050e11', '{0,1,1,1,1,1,0.5}', '08:00', '17:00', 60),      -- đúng mặc định cũ, 8 giờ → đổi
  ('10000000-0000-0000-0000-000000050e12', '{0,1,1,1,1,1,0.5}', '08:00', '17:30', 60),      -- đúng mặc định cũ nhưng 8,5 giờ × 6 ngày > 48 → bỏ qua
  ('10000000-0000-0000-0000-000000050e13', '{0,1,1,1,1,0,0}', '08:00', '17:00', 60);       -- lịch tự cấu hình khác → giữ nguyên
do $$ begin
  -- trong test này dòng của công ty C (đúng mặc định cũ, giờ mặc định) cũng được đổi: 2 dòng
  assert public.doi_lich_mac_dinh_cu() = 2, 'L4: đổi đúng các dòng đang là mặc định cũ và đủ giờ';
  assert (select cong_ngay from public.lich_lam_viec where cong_ty_id = '10000000-0000-0000-0000-000000050e11') = '{0,1,1,1,1,1,1}'::numeric[], 'L4: dòng mặc định cũ → mới';
  assert (select cong_ngay from public.lich_lam_viec where cong_ty_id = '10000000-0000-0000-0000-000000050e12') = '{0,1,1,1,1,1,0.5}'::numeric[], 'L4: dòng vượt 48 giờ/tuần giữ nguyên';
  assert (select cong_ngay from public.lich_lam_viec where cong_ty_id = '10000000-0000-0000-0000-000000050e13') = '{0,1,1,1,1,0,0}'::numeric[], 'L4: lịch tự cấu hình giữ nguyên';
  assert public.doi_lich_mac_dinh_cu() = 0, 'L4: chạy lại không đổi thêm';
end $$;

rollback;
