-- Kiểm chứng CHẶN 2 (Codex hậu kiểm PR #25, commit adbfb16): chuyển công ty mà đoạn ở công ty CŨ trong tháng không có công hưởng lương
-- → không công ty nào đóng BH. Luật L3 (anh Hùng 20/11): chuyển giữa tháng → công ty CŨ đóng BH CẢ THÁNG; công ty mới không đóng. ROLLBACK.
-- Tháng 11/2026: 01/11 là Chủ nhật, 02/11 thứ Hai; lịch mặc định mới {0,1,1,1,1,1,1} (CN nghỉ) → 25 công chuẩn; ngưỡng 14 đếm 24 ngày làm việc (trừ lễ mẫu 24/11, Ngày Văn hóa).
-- KHÔNG cần lịch tự cấu hình: Chủ nhật = 0 công ngay trong lịch mặc định.
-- 01 QH quản trị HST + quản trị A, B (gọi Tính / xem kỳ, làm thao tác chuyển)
-- 02 T1 dựng thẳng dữ liệu đúng kịch bản Codex: A 2020-01-01 → 01/11 (CN), B từ 02/11 (thứ Hai), làm đủ ở B
-- 03 T2 cùng kịch bản nhưng dựng bằng RPC client được phép: chuyen_cong_tac(→B, 02/11) rồi cho_nghi_viec(ở A, 01/11)
-- 04 ĐỐI CHỨNG: A → 02/11 (thứ Hai, có 1 công), B từ 03/11 → A đóng đủ (mã hiện tại đã đúng)
-- 05 BIẾN THỂ không phụ thuộc Chủ nhật: A → 04/11, nghỉ không lương được duyệt 02–04/11 ở A (3 ngày < 14), B từ 05/11
begin;

-- 595 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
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
  select x from jsonb_array_elements(public.xem_ky_luong(p_ct, '2026-11-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;
create function pg_temp.bh(p jsonb) returns text language sql as $$
  select coalesce(p ->> 'bh_nld', 'khong-phieu') || '/' || coalesce(p ->> 'bh_dn', '-')
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000c2001', 'uc2@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000c2001', 'h-c2', 'HC2');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-0000000c2001', '30000000-0000-0000-0000-0000000c2001', 'AC2', 'Công ty AC2', 1),
  ('10000000-0000-0000-0000-0000000c2002', '30000000-0000-0000-0000-0000000c2001', 'BC2', 'Công ty BC2', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000c20' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-0000000c2001',
       case when n = 1 then '00000000-0000-0000-0000-0000000c2001'::uuid end, 'c2-' || n, date '2020-01-01'
from generate_series(1, 5) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-0000000c2001', '20000000-0000-0000-0000-0000000c2001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-0000000c2001', '10000000-0000-0000-0000-0000000c2001', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-0000000c2001', '10000000-0000-0000-0000-0000000c2002', 'quan_tri', '2020-01-01', null),
  -- T1: đúng kịch bản Codex
  ('20000000-0000-0000-0000-0000000c2002', '10000000-0000-0000-0000-0000000c2001', 'nhan_vien', '2020-01-01', '2026-11-01'),
  ('20000000-0000-0000-0000-0000000c2002', '10000000-0000-0000-0000-0000000c2002', 'nhan_vien', '2026-11-02', null),
  -- T2: chỉ có dòng ở A; chuyển bằng RPC bên dưới
  ('20000000-0000-0000-0000-0000000c2003', '10000000-0000-0000-0000-0000000c2001', 'nhan_vien', '2020-01-01', null),
  -- đối chứng
  ('20000000-0000-0000-0000-0000000c2004', '10000000-0000-0000-0000-0000000c2001', 'nhan_vien', '2020-01-01', '2026-11-02'),
  ('20000000-0000-0000-0000-0000000c2004', '10000000-0000-0000-0000-0000000c2002', 'nhan_vien', '2026-11-03', null),
  -- biến thể nghỉ không lương
  ('20000000-0000-0000-0000-0000000c2005', '10000000-0000-0000-0000-0000000c2001', 'nhan_vien', '2020-01-01', '2026-11-04'),
  ('20000000-0000-0000-0000-0000000c2005', '10000000-0000-0000-0000-0000000c2002', 'nhan_vien', '2026-11-05', null);
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh)
select ('20000000-0000-0000-0000-0000000c20' || lpad(n::text, 2, '0'))::uuid, 10000000, 10000000 from generate_series(1, 5) n;
insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, trang_thai) values
  ('20000000-0000-0000-0000-0000000c2005', '10000000-0000-0000-0000-0000000c2001', 'khong_luong', '2026-11-02', '2026-11-04', 3, 'da_duyet');

select pg_temp.la('00000000-0000-0000-0000-0000000c2001');

-- T2: thao tác client được phép (route POST /nhan-vien/:id/chuyen-cong-tac và /nghi-viec gọi đúng hai RPC này)
do $$ begin
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000c2003', '10000000-0000-0000-0000-0000000c2002',
                                 null, null, null, 'nhan_vien', null, '2026-11-02', 'Chuyển sang BC2 từ thứ Hai 02/11');
  perform public.cho_nghi_viec('20000000-0000-0000-0000-0000000c2003', '2026-11-01', '10000000-0000-0000-0000-0000000c2001');
end $$;

reset role;
-- kiểm hình dạng dữ liệu (quyền superuser: hàm nội bộ không cấp cho client)
do $$ declare a constant uuid := '10000000-0000-0000-0000-0000000c2001'; b constant uuid := '10000000-0000-0000-0000-0000000c2002'; begin
  -- dữ liệu T2 sau hai RPC đúng hình dạng kịch bản Codex
  assert (select den_ngay from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-0000000c2003' and cong_ty_id = a) = '2026-11-01'
     and (select tu_ngay from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-0000000c2003' and cong_ty_id = b) = '2026-11-02'
     and (select ngay_nghi from public.nhan_vien where id = '20000000-0000-0000-0000-0000000c2003') is null,
         'dựng T2 qua RPC: A hết 01/11, B từ 02/11, hồ sơ không nghỉ việc';
  assert public.ngay_lam_viec_trong_khoang(a, '2026-11-01', '2026-11-30') = 24, 'lịch mặc định: 11/2026 có 24 ngày làm việc (trừ CN và lễ 24/11)';
  assert public.cong_trong_khoang(a, '2026-11-01', '2026-11-01', false) = 0, 'lịch mặc định: Chủ nhật 01/11 = 0 công';

end $$;
select pg_temp.la('00000000-0000-0000-0000-0000000c2001');

do $$
declare
  a constant uuid := '10000000-0000-0000-0000-0000000c2001'; b constant uuid := '10000000-0000-0000-0000-0000000c2002';
  t1a jsonb; t1b jsonb; t2a jsonb; t2b jsonb; t4a jsonb; t4b jsonb; t5a jsonb; t5b jsonb; v_tom text;
begin
  perform pg_temp.tinh_ky_luong(a, '2026-11-01');
  perform pg_temp.tinh_ky_luong(b, '2026-11-01');
  t1a := pg_temp.ph(a, '20000000-0000-0000-0000-0000000c2002'); t1b := pg_temp.ph(b, '20000000-0000-0000-0000-0000000c2002');
  t2a := pg_temp.ph(a, '20000000-0000-0000-0000-0000000c2003'); t2b := pg_temp.ph(b, '20000000-0000-0000-0000-0000000c2003');
  t4a := pg_temp.ph(a, '20000000-0000-0000-0000-0000000c2004'); t4b := pg_temp.ph(b, '20000000-0000-0000-0000-0000000c2004');
  t5a := pg_temp.ph(a, '20000000-0000-0000-0000-0000000c2005'); t5b := pg_temp.ph(b, '20000000-0000-0000-0000-0000000c2005');
  v_tom := 'THẤY (NLĐ/DN, A | B): T1 ' || pg_temp.bh(t1a) || ' | ' || pg_temp.bh(t1b)
        || '; T2 ' || pg_temp.bh(t2a) || ' | ' || pg_temp.bh(t2b)
        || '; T4 đối chứng ' || pg_temp.bh(t4a) || ' | ' || pg_temp.bh(t4b)
        || '; T5 ' || pg_temp.bh(t5a) || ' | ' || pg_temp.bh(t5b)
        || '; T1 A cong_huong_luong=' || coalesce(t1a ->> 'cong_huong_luong', '-') || ' — MONG ĐỢI A 1050000/2150000, B 0/0';

  -- tổng hợp (một dòng, để thấy mọi giá trị khi đỏ)
  assert (t1a ->> 'bh_nld')::numeric = 1050000 and (t1a ->> 'bh_dn')::numeric = 2150000
     and (t2a ->> 'bh_nld')::numeric = 1050000 and (t2a ->> 'bh_dn')::numeric = 2150000
     and (t4a ->> 'bh_nld')::numeric = 1050000
     and (t5a ->> 'bh_nld')::numeric = 1050000 and (t5a ->> 'bh_dn')::numeric = 2150000, v_tom;

  -- ═════ T1 đúng kịch bản Codex ═════
  assert t1a is not null and t1b is not null, 'T1: có phiếu 11/2026 ở cả A và B';
  assert (t1a ->> 'bh_nld')::numeric = 1050000 and (t1a ->> 'bh_dn')::numeric = 2150000,
         'T1 L3: công ty CŨ phải đóng BH đủ tháng (thấy ' || pg_temp.bh(t1a) || ')';
  assert (t1b ->> 'bh_nld')::numeric = 0 and (t1b ->> 'bh_dn')::numeric = 0, 'T1 L3: công ty mới không đóng';
  assert (t1a ->> 'bh_nld')::numeric + (t1b ->> 'bh_nld')::numeric = 1050000, 'T1: tổng NLĐ trong tháng = đúng một công ty';
  -- ═════ T2 cùng kịch bản, dựng qua RPC ═════
  assert (t2a ->> 'bh_nld')::numeric = 1050000 and (t2a ->> 'bh_dn')::numeric = 2150000,
         'T2 L3 (qua chuyen_cong_tac + cho_nghi_viec): công ty CŨ phải đóng đủ (thấy ' || pg_temp.bh(t2a) || ')';
  assert (t2b ->> 'bh_nld')::numeric = 0, 'T2 L3: công ty mới không đóng';
  -- ═════ đối chứng ═════
  assert (t4a ->> 'bh_nld')::numeric = 1050000 and (t4b ->> 'bh_nld')::numeric = 0, 'đối chứng: A hết thứ Hai 02/11 → A đóng, B không';
  -- ═════ biến thể nghỉ không lương 3 ngày ở A ═════
  assert (t5a ->> 'bh_nld')::numeric = 1050000 and (t5a ->> 'bh_dn')::numeric = 2150000,
         'T5 L3: nghỉ không lương 3 ngày (< 14) ở A rồi chuyển → A vẫn phải đóng đủ (thấy ' || pg_temp.bh(t5a) || ')';
  assert (t5b ->> 'bh_nld')::numeric = 0, 'T5 L3: công ty mới không đóng';
end $$;
reset role;

rollback;
