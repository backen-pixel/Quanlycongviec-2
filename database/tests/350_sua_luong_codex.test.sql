-- Kiểm 350 (T-474, sau Codex hậu kiểm PR #25) — phần nợ T-473 và các nhánh phụ của 6 CHẶN (6 CHẶN chính có test zz_codex_*):
--   a  C1: nghỉ nửa ngày tính theo so_ngay (0,5) cho ngưỡng 14: 13 ngày + 0,5 = 13,5 → vẫn đóng BH; 13 + 0,5 + 0,5 = 14 → không đóng.
--   b  T-473 (2): kỳ mở lúc lịch đổi (thứ Bảy 0,5 → 1) giữ cong_chuan cũ; sửa một phiếu phải tính theo công chuẩn hiện tại.
--   c  T-473 (3): chốt từ chối khi lịch làm việc / ngày lễ trong tháng / vị trí ở công ty KHÁC trong chuỗi chuyển / vùng lương công ty đổi sau lần Tính;
--      đối chứng: đổi tên công ty, ngày lễ ngoài tháng không buộc Tính lại.
--   d  trigger nhật ký ngay_le: ghi khi người dùng thêm / xoá trực tiếp, KHÔNG ghi lúc chép ngày lễ mẫu cho công ty mới.
--   f  cho_nghi_viec (049): khoá ky_luong FOR SHARE trước khi kiểm đã chốt (dấu xmax).
--   e  T-473 (4): huy_don_nghi dùng ngày giờ Việt Nam (Asia/Ho_Chi_Minh), không theo múi giờ phiên (current_date).
-- Trong một giao dịch now() không đổi → mỗi ca dịch nhật ký cũ lùi 3 giờ, tinh_luc lùi 1 giờ (như 050_chot_ky_kiem_nguon). ROLLBACK.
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
create function pg_temp.ky(p_ct uuid, p_thang date) returns uuid language sql as $$
  select (public.xem_ky_luong(p_ct, p_thang) -> 'ky' ->> 'id')::uuid
$$;
create function pg_temp.ph(p_ct uuid, p_thang date, p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong(p_ct, p_thang) -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;
-- chốt thử rồi HOÀN TÁC: true = chốt được; false = bị từ chối vì "Dữ liệu đã đổi sau lần tính"; lỗi khác thì báo lỗi
create function pg_temp.chot_duoc(p_ky uuid) returns boolean language plpgsql as $$
begin
  perform pg_temp.chot_ky_luong(p_ky);
  raise exception 'HOAN_TAC_CHOT';
exception when others then
  if sqlerrm = 'HOAN_TAC_CHOT' then return true; end if;
  if sqlerrm like 'Dữ liệu đã đổi sau lần tính%' then return false; end if;
  raise exception 'chốt lỗi khác: %', sqlerrm;
end $$;
create function pg_temp.cu() returns void language plpgsql as $$
begin
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 359: dựng dữ liệu thử (giao dịch rollback) cần sửa nhật ký
  update public.nhat_ky set luc = now() - interval '3 hours';
  update public.nhat_ky_tien set luc = now() - interval '3 hours';
  update public.don_nghi set duyet_luc = now() - interval '3 hours' where duyet_luc is not null;
  delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
end $$;
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;

-- 01 QH quản trị HST (quan_tri ở A, B, C) · 02 NSB nhân sự vào 01/11/2026 (không có phiếu 2026-10 trở về trước) · 03 X (A, 2020)
-- 04 H1 · 05 H2 (A, 2020) · 06 P chuyển A → B 16/06/2026 (không tài khoản) · 07 Y (C, 2020; công ty C lịch thứ Bảy 0,5)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000350a' || lpad(n::text, 2, '0'))::uuid, 'u350-' || n || '@t.local'
  from generate_series(1, 5) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000350a01', 'h-350', 'H350');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000350a01', '30000000-0000-0000-0000-000000350a01', 'A350', 'A350', 1),
  ('10000000-0000-0000-0000-000000350a02', '30000000-0000-0000-0000-000000350a01', 'B350', 'B350', 1),
  ('10000000-0000-0000-0000-000000350a03', '30000000-0000-0000-0000-000000350a01', 'C350', 'C350', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000350a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000350a01',
       case when n <= 5 then ('00000000-0000-0000-0000-000000350a' || lpad(n::text, 2, '0'))::uuid end, '350-' || n,
       case when n = 2 then date '2026-11-01' else date '2020-01-01' end
from generate_series(1, 7) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000350a01', '20000000-0000-0000-0000-000000350a01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000350a01', '10000000-0000-0000-0000-000000350a01', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000350a01', '10000000-0000-0000-0000-000000350a02', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000350a01', '10000000-0000-0000-0000-000000350a03', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000350a02', '10000000-0000-0000-0000-000000350a01', 'nhan_su', '2026-11-01', null),
  ('20000000-0000-0000-0000-000000350a02', '10000000-0000-0000-0000-000000350a03', 'nhan_su', '2026-11-01', null),
  ('20000000-0000-0000-0000-000000350a03', '10000000-0000-0000-0000-000000350a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000350a04', '10000000-0000-0000-0000-000000350a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000350a05', '10000000-0000-0000-0000-000000350a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000350a06', '10000000-0000-0000-0000-000000350a01', 'nhan_vien', '2020-01-01', '2026-06-15'),
  ('20000000-0000-0000-0000-000000350a06', '10000000-0000-0000-0000-000000350a02', 'nhan_vien', '2026-06-16', null),
  ('20000000-0000-0000-0000-000000350a07', '10000000-0000-0000-0000-000000350a03', 'nhan_vien', '2020-01-01', null);
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh)
select ('20000000-0000-0000-0000-000000350a' || lpad(n::text, 2, '0'))::uuid, 10000000, 10000000 from generate_series(3, 7) n;
-- công ty C: lịch thứ Bảy nửa công (kỳ 10/2026: 22 ngày T2–T6 + 5 thứ Bảy x 0,5 = 24,5 công)
insert into public.lich_lam_viec (cong_ty_id, cong_ngay) values ('10000000-0000-0000-0000-000000350a03', '{0,1,1,1,1,1,0.5}');

-- công ty F + W (CHẶN 1 Codex, ca h): quản trị bổ sung lễ sau khi W xin nghỉ nửa ngày
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000350a09', 'u350-9@t.local');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000350a06', '30000000-0000-0000-0000-000000350a01', 'F350', 'F350', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000350a09', '30000000-0000-0000-0000-000000350a01', '00000000-0000-0000-0000-000000350a09', '350-9', '2020-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000350a01', '10000000-0000-0000-0000-000000350a06', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000350a09', '10000000-0000-0000-0000-000000350a06', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values ('20000000-0000-0000-0000-000000350a09', 10000000, 10000000);

-- ═════════════ a. C1: nghỉ nửa ngày tính 0,5 ngày cho ngưỡng 14 (tháng 10/2026, lịch mặc định T2–T7) ═════════════
-- H1: không lương 05–19/10 (13 ngày) + nửa ngày 20/10 = 13,5 → đóng. H2: 13 ngày + nửa ngày 20/10 + nửa ngày 21/10 = 14 → không đóng.
select pg_temp.la('00000000-0000-0000-0000-000000350a04');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a01', 'khong_luong', '2026-10-05', '2026-10-19', null, 'việc nhà');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a01', 'khong_luong', '2026-10-20', '2026-10-20', 'sang', 'việc nhà');
select pg_temp.la('00000000-0000-0000-0000-000000350a05');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a01', 'khong_luong', '2026-10-05', '2026-10-19', null, 'việc nhà');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a01', 'khong_luong', '2026-10-20', '2026-10-20', 'sang', 'việc nhà');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a01', 'khong_luong', '2026-10-21', '2026-10-21', 'chieu', 'việc nhà');
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
select public.duyet_don_nghi(d.id, true, null) from public.don_nghi d where d.trang_thai = 'cho_duyet';
select pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a01', '2026-10-01');
do $$ declare p1 jsonb; p2 jsonb; begin
  p1 := pg_temp.ph('10000000-0000-0000-0000-000000350a01', '2026-10-01', '20000000-0000-0000-0000-000000350a04');
  p2 := pg_temp.ph('10000000-0000-0000-0000-000000350a01', '2026-10-01', '20000000-0000-0000-0000-000000350a05');
  assert (p1 ->> 'nghi_khong_luong')::numeric = 13.5 and (p2 ->> 'nghi_khong_luong')::numeric = 14, 'a-nền: 13,5 và 14 công nghỉ không lương';
  assert (p1 ->> 'bh_nld')::numeric = 1050000 and (p1 ->> 'bh_dn')::numeric = 2150000,
         'a: 13 ngày + nửa ngày = 13,5 < 14 → vẫn đóng BH, thấy NLĐ ' || (p1 ->> 'bh_nld');
  assert (p2 ->> 'bh_nld')::numeric = 0 and (p2 ->> 'bh_dn')::numeric = 0 and (p2 ->> 'kpcd')::numeric = 0,
         'a: 13 ngày + hai nửa ngày = 14 → không đóng BH, thấy NLĐ ' || (p2 ->> 'bh_nld');
end $$;
reset role;

-- ═════════════ b. T-473 (2): kỳ mở lúc lịch đổi — sửa một phiếu tính theo công chuẩn hiện tại (công ty C, 10/2026) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000350a02');
select pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a03', '2026-10-01');
do $$ begin
  assert (public.xem_ky_luong('10000000-0000-0000-0000-000000350a03', '2026-10-01') -> 'ky' ->> 'cong_chuan')::numeric = 24.5, 'b-nền: công chuẩn theo lịch T7 0,5 = 24,5';
end $$;
reset role;
-- lịch đổi sang thứ Bảy đủ công (như 050 áp lúc kỳ đang mở): 27 công. Đổi bằng quyền cao nên có dòng nhật ký nhưng cùng now() với tinh_luc
-- (không "sau" lần Tính): chỉ kiểm công chuẩn đã lưu của kỳ mới chặn được chốt (N3).
update public.lich_lam_viec set cong_ngay = '{0,1,1,1,1,1,1}' where cong_ty_id = '10000000-0000-0000-0000-000000350a03';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ declare p jsonb; begin
  perform pg_temp.sua_phieu_luong((pg_temp.ph('10000000-0000-0000-0000-000000350a03', '2026-10-01', '20000000-0000-0000-0000-000000350a07') ->> 'id')::uuid, '{"thuong": 100000}');
  p := pg_temp.ph('10000000-0000-0000-0000-000000350a03', '2026-10-01', '20000000-0000-0000-0000-000000350a07');
  assert (p ->> 'cong_huong_luong')::numeric = 27, 'b-nền: phiếu có 27 công theo lịch mới, thấy ' || (p ->> 'cong_huong_luong');
  assert (p ->> 'luong_theo_cong')::numeric = 10000000, 'b: cả tháng 27/27 công = đủ lương 10.000.000, thấy ' || (p ->> 'luong_theo_cong');
  -- N3: sửa một phiếu KHÔNG đổi công chuẩn của cả kỳ (các phiếu khác còn theo 24,5) và chốt bị chặn tới khi Tính lại cả kỳ
  assert (public.xem_ky_luong('10000000-0000-0000-0000-000000350a03', '2026-10-01') -> 'ky' ->> 'cong_chuan')::numeric = 24.5,
         'b/N3: sửa một phiếu không được đổi cong_chuan của cả kỳ';
  assert not pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a03', '2026-10-01')), 'b/N3: công chuẩn lệch lịch hiện tại mà chốt được';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a03', '2026-10-01');
  assert (public.xem_ky_luong('10000000-0000-0000-0000-000000350a03', '2026-10-01') -> 'ky' ->> 'cong_chuan')::numeric = 27, 'b/N3: Tính lại cả kỳ đặt công chuẩn 27';
  assert pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a03', '2026-10-01')), 'b/N3: Tính lại xong thì chốt được';
end $$;
reset role;

-- ═════════════ c1. T-473 (3): lịch làm việc đổi sau lần Tính (02/2026) ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000350a02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a01', '2026-02-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-02-01' and cong_ty_id = '10000000-0000-0000-0000-000000350a01';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ begin
  assert pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-02-01')), 'c1-đối chứng: chưa đổi gì thì chốt được';
  insert into public.lich_lam_viec (cong_ty_id, cong_ngay) values ('10000000-0000-0000-0000-000000350a01', '{0,1,1,1,1,1,0.5}');   -- quản trị lưu lịch
  assert not pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-02-01')), 'c1: lịch đổi sau lần tính mà chốt được';
end $$;
reset role;

-- ═════════════ c2. T-473 (3): ngày lễ (03/2026); ngày lễ ngoài tháng không buộc Tính lại ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000350a02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a01', '2026-03-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-03-01' and cong_ty_id = '10000000-0000-0000-0000-000000350a01';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ begin
  insert into public.ngay_le (cong_ty_id, ngay, ten) values ('10000000-0000-0000-0000-000000350a01', '2027-01-02', 'Nghỉ bù năm sau');
  assert pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-03-01')), 'c2-đối chứng: ngày lễ ngoài tháng không buộc Tính lại';
  insert into public.ngay_le (cong_ty_id, ngay, ten) values ('10000000-0000-0000-0000-000000350a01', '2026-03-20', 'Nghỉ công ty');
  assert not pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-03-01')), 'c2: ngày lễ thêm trong tháng sau lần tính mà chốt được';
end $$;
reset role;

-- ═════════════ c3. T-473 (3): vị trí ở công ty KHÁC trong chuỗi chuyển công ty (06/2026, P: A → B 16/06) ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000350a02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a01', '2026-06-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-06-01' and cong_ty_id = '10000000-0000-0000-0000-000000350a01';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ begin
  assert pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-06-01')), 'c3-đối chứng: chưa đổi gì thì chốt được';
end $$;
reset role;
-- ngày bắt đầu ở B (công ty khác) đổi → v_chuyen_di ở A đổi theo; dòng nhật ký mang cong_ty_id của B
update public.thanh_vien set tu_ngay = '2026-06-20'
where nhan_vien_id = '20000000-0000-0000-0000-000000350a06' and cong_ty_id = '10000000-0000-0000-0000-000000350a02';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ begin
  assert not pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-06-01')), 'c3: vị trí ở công ty B đổi sau lần tính mà chốt kỳ của A được';
end $$;
reset role;

-- ═════════════ c4. C5: cấu hình công ty (07/2026): đổi tên không buộc Tính lại; đổi vùng lương thì buộc ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000350a02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a01', '2026-07-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-07-01' and cong_ty_id = '10000000-0000-0000-0000-000000350a01';
update public.cong_ty set ten = 'A350 đổi tên' where id = '10000000-0000-0000-0000-000000350a01';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ begin
  assert pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-07-01')), 'c4-đối chứng: đổi tên công ty không buộc Tính lại';
end $$;
reset role;
update public.cong_ty set vung_luong = 2 where id = '10000000-0000-0000-0000-000000350a01';
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
do $$ begin
  assert not pg_temp.chot_duoc(pg_temp.ky('10000000-0000-0000-0000-000000350a01', '2026-07-01')), 'c4: vùng lương công ty đổi sau lần tính mà chốt được';
end $$;
reset role;

-- ═════════════ d. nhật ký ngay_le: không ghi lúc chép ngày lễ mẫu cho công ty mới; ghi khi người dùng thêm / xoá trực tiếp ═════════════
select pg_temp.cu();
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000350a04', '30000000-0000-0000-0000-000000350a01', 'D350', 'D350', 1);
do $$ begin
  assert (select count(*) from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000350a04') > 0, 'd-nền: công ty mới có ngày lễ mẫu';
  assert (select count(*) from public.nhat_ky where bang = 'ngay_le' and cong_ty_id = '10000000-0000-0000-0000-000000350a04') = 0,
         'd: chép ngày lễ mẫu cho công ty mới không ghi nhật ký ngay_le';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
delete from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000350a04' and ngay = '2026-11-24';
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'ngay_le' and cong_ty_id = '10000000-0000-0000-0000-000000350a04' and hanh_dong = 'DELETE') = 1,
         'd: người dùng xoá ngày lễ được ghi nhật ký';
end $$;

-- ═════════════ e. T-473 (4): huy_don_nghi theo ngày giờ Việt Nam, không theo múi giờ phiên ═════════════
-- Đơn đã duyệt chỉ nhân viên tự huỷ được khi tu_ngay > hôm nay (giờ VN). Hai múi giờ phiên lệch hai phía (UTC-11 / UTC+14):
-- bản dùng current_date sai ít nhất một trong hai ca ở bất kỳ giờ nào trong ngày.
do $$ declare v_vn date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  insert into public.don_nghi (id, nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, trang_thai, duyet_luc) values
    ('40000000-0000-0000-0000-000000350a01', '20000000-0000-0000-0000-000000350a03', '10000000-0000-0000-0000-000000350a01', 'phep_nam', v_vn, v_vn, 1, 'da_duyet', now()),
    ('40000000-0000-0000-0000-000000350a02', '20000000-0000-0000-0000-000000350a03', '10000000-0000-0000-0000-000000350a01', 'phep_nam', v_vn + 1, v_vn + 1, 1, 'da_duyet', now());
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000350a03');
set local time zone 'Pacific/Pago_Pago';
do $$ begin
  assert pg_temp.chan(format('select public.huy_don_nghi(%L)', '40000000-0000-0000-0000-000000350a01'), 'Không huỷ được đơn này'),
         'e1: đơn đã duyệt có ngày nghỉ là HÔM NAY (giờ VN) không được tự huỷ, dù múi giờ phiên (UTC-11) đang là hôm qua';
end $$;
set local time zone 'Pacific/Kiritimati';
do $$ begin
  perform public.huy_don_nghi('40000000-0000-0000-0000-000000350a02');
  assert (select trang_thai from public.don_nghi where id = '40000000-0000-0000-0000-000000350a02') = 'da_huy',
         'e2: đơn đã duyệt có ngày nghỉ là NGÀY MAI (giờ VN) tự huỷ được, dù múi giờ phiên (UTC+14) đang là ngày mai';
end $$;
reset role;

-- ═════════════ f. cho_nghi_viec khoá ky_luong (FOR SHARE) trước khi kiểm đã chốt ═════════════
-- PGlite chỉ có một kết nối nên không dựng được hai phiên; kiểm dấu khoá: khoá hàng ghi xmax. Đỏ khi bỏ 'for share'.
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000350a05', '30000000-0000-0000-0000-000000350a01', 'E350', 'E350', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000350a08', '30000000-0000-0000-0000-000000350a01', '350-8', '2020-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000350a08', '10000000-0000-0000-0000-000000350a05', 'nhan_vien', '2020-01-01');
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan) values
  ('10000000-0000-0000-0000-000000350a05', (date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh'))::date, 'nhap', 26),
  ('10000000-0000-0000-0000-000000350a05', (date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') - interval '3 months')::date, 'nhap', 26);
do $$ begin
  assert (select count(*) from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000350a05' and xmax::text::bigint <> 0) = 0, 'f-tiền đề: chưa hàng nào bị khoá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
select public.cho_nghi_viec('20000000-0000-0000-0000-000000350a08', (now() at time zone 'Asia/Ho_Chi_Minh')::date, '10000000-0000-0000-0000-000000350a05');
reset role;
do $$ begin
  assert (select count(*) from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000350a05'
            and thang = date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')::date and xmax::text::bigint <> 0) = 1,
    'f: kỳ tháng của ngày nghỉ phải bị khoá FOR SHARE trước khi kiểm đã chốt';
  assert (select count(*) from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000350a05'
            and thang < date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')::date and xmax::text::bigint <> 0) = 0,
    'f: kỳ không bị ảnh hưởng thì không khoá';
end $$;


-- ═════════════ h. CHẶN 1 Codex: nghỉ nửa ngày rơi vào ngày lễ bổ sung sau đó thì không trừ công / không tính vào ngưỡng 14 ═════════════
-- W (lương / nền BH 10 triệu, công ty F lịch mặc định T2–T7, tháng 10/2026 = 27 công): không lương 05–19/10 (13 ngày) + nửa ngày 20/10 + nửa ngày 21/10;
-- quản trị bổ sung lễ 21/10 → Tính lại. Đúng: nghỉ 13,5 công, lương 10.000.000 x 13,5 / 27 = 5.000.000, 13,5 ngày < 14 → BH NLĐ 1.050.000, DN 2.150.000.
-- (Bản cũ cộng thẳng so_ngay: nghỉ 14 → lương 4.814.815, BH = 0.)
select pg_temp.la('00000000-0000-0000-0000-000000350a09');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a06', 'khong_luong', '2026-10-05', '2026-10-19', null, 'việc nhà');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a06', 'khong_luong', '2026-10-20', '2026-10-20', 'sang', 'việc nhà');
select public.gui_don_nghi('10000000-0000-0000-0000-000000350a06', 'khong_luong', '2026-10-21', '2026-10-21', 'chieu', 'việc nhà');
select pg_temp.la('00000000-0000-0000-0000-000000350a01');
select public.duyet_don_nghi(d.id, true, null) from public.don_nghi d where d.cong_ty_id = '10000000-0000-0000-0000-000000350a06' and d.trang_thai = 'cho_duyet';
insert into public.ngay_le (cong_ty_id, ngay, ten) values ('10000000-0000-0000-0000-000000350a06', '2026-10-21', 'Nghỉ bổ sung');
select pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000350a06', '2026-10-01');
do $$ declare p jsonb; begin
  p := pg_temp.ph('10000000-0000-0000-0000-000000350a06', '2026-10-01', '20000000-0000-0000-0000-000000350a09');
  assert (p ->> 'nghi_khong_luong')::numeric = 13.5, 'h: nghỉ không lương 13,5 công (nửa ngày 21/10 là ngày lễ, không trừ), thấy ' || (p ->> 'nghi_khong_luong');
  assert (p ->> 'luong_theo_cong')::numeric = 5000000, 'h: lương theo công 5.000.000, thấy ' || (p ->> 'luong_theo_cong');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000,
         'h: 13,5 ngày < 14 → BH NLĐ 1.050.000 / DN 2.150.000, thấy ' || (p ->> 'bh_nld') || ' / ' || (p ->> 'bh_dn');
end $$;
reset role;

-- ═════════════ g. N1: cho_nghi_viec khoá nhan_vien bằng FOR NO KEY UPDATE (không xung đột khoá FK KEY SHARE của tinh_ky_luong), sau đó khoá ky_luong ═════════════
-- Không dựng được hai kết nối trong PGlite: kiểm loại khoá và thứ tự ngay trong thân hàm.
do $$ declare v text := (select prosrc from pg_proc where oid = 'public.cho_nghi_viec(uuid, date, uuid)'::regprocedure); begin
  assert v ~* 'from public\.nhan_vien where id = p_nv for no key update', 'g: cho_nghi_viec phải khoá nhan_vien FOR NO KEY UPDATE';
  assert v !~* 'from public\.nhan_vien where id = p_nv for update', 'g: không dùng FOR UPDATE trên nhan_vien (vòng chờ với KEY SHARE của tinh_ky_luong)';
  -- bỏ chú thích (-- ...) rồi so vị trí đúng câu lệnh khoá với lần kiểm đã chốt (chú thích có chữ 'for share' không được làm lệch)
  v := regexp_replace(v, '--[^
]*', '', 'g');
  assert position('order by cong_ty_id, thang for share;' in lower(v)) > 0
     and position('order by cong_ty_id, thang for share;' in lower(v)) < position('if public.thang_da_chot(' in lower(v)),
         'g: khoá ky_luong FOR SHARE phải đứng TRƯỚC lần kiểm thang_da_chot';
  assert v ~* 'from public\.ky_luong\s+where cong_ty_id = any \(v_ct\).*order by cong_ty_id, thang for share', 'g: khoá ky_luong theo thứ tự cố định';
end $$;

rollback;
