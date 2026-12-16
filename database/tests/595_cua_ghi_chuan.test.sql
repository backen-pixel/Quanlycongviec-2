-- Kiểm 595 (T-454 K7 — cửa ghi chuẩn; đặc tả QLCV2-B1-cua-ghi-chuan.md mục 8 + 12): request_id chống trùng (replay vẫn kiểm quyền),
-- version + PT409, nhật ký cùng giao dịch, công ty / quyền ở server, mã lỗi ở HINT, bánh cóc EXECUTE. Hồi tố 4 cửa lương.
-- Chạy dưới SET ROLE authenticated + request.jwt.claims; có ca khác công ty, đã chuyển công ty, nghỉ việc. ROLLBACK.
-- Ca đồng thời (AC 7, 8: hai kết nối) không chạy được trên PGlite một phiên → CI-PG (ghi trong T-454-K7.md).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- 'ok' hoặc 'SQLSTATE/HINT' (lỗi trong khối con: mọi thứ câu lệnh đã ghi đều lui)
create function pg_temp.ma(p_sql text) returns text language plpgsql as $$
declare s text; h text;
begin execute p_sql; return 'ok';
exception when others then get stacked diagnostics s = returned_sqlstate, h = pg_exception_hint;
  return s || coalesce('/' || nullif(h, ''), '');
end $$;
create function pg_temp.goi(p_sql text) returns jsonb language plpgsql as $$
declare v jsonb; begin execute p_sql into v; return v; end $$;
-- đọc bỏ qua RLS (chủ hàm = người chạy test)
create function pg_temp.vk(p_ky uuid) returns int language sql security definer as $$ select version from public.ky_luong where id = p_ky $$;
create function pg_temp.vp(p_id uuid) returns int language sql security definer as $$ select version from public.phieu_luong where id = p_id $$;
create temp table t67 (k text primary key, gt jsonb);
grant all on t67 to authenticated;

-- 01 NS nhân sự A · 02 NS2 nhân sự A · 03 QH quản trị HST (vào A từ 11/2026, không có phiếu 10/2026) · 04 QB quản trị B
-- 05 NV nhân viên A (không có luong.tinh) · 06 CH đã chuyển A → B · 07 NGHI nghỉ việc · 08 X nhân viên A có lương
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000067a' || lpad(n::text, 2, '0'))::uuid, 'u67' || n || '@t.local'
  from generate_series(1, 8) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000067a01', 'h-367', 'H67');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000067a01', '30000000-0000-0000-0000-000000067a01', 'A67', 'A67', 1),
  ('10000000-0000-0000-0000-000000067a02', '30000000-0000-0000-0000-000000067a01', 'B67', 'B67', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000067a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000067a01',
       ('00000000-0000-0000-0000-000000067a' || lpad(n::text, 2, '0'))::uuid, '67-' || n,
       case when n = 3 then date '2026-11-01' else date '2020-01-01' end,
       case when n = 7 then 'nghi_viec' else 'thu_viec' end, case when n = 7 then date '2025-06-30' end
from generate_series(1, 8) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000067a01', '20000000-0000-0000-0000-000000067a03');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000067a01', '10000000-0000-0000-0000-000000067a01', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000067a02', '10000000-0000-0000-0000-000000067a01', 'nhan_su', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000067a03', '10000000-0000-0000-0000-000000067a01', 'quan_tri', '2026-11-01', null),
  ('20000000-0000-0000-0000-000000067a04', '10000000-0000-0000-0000-000000067a02', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000067a05', '10000000-0000-0000-0000-000000067a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000067a06', '10000000-0000-0000-0000-000000067a01', 'nhan_su', '2020-01-01', '2026-01-31'),
  ('20000000-0000-0000-0000-000000067a06', '10000000-0000-0000-0000-000000067a02', 'nhan_vien', '2026-02-01', null),
  ('20000000-0000-0000-0000-000000067a07', '10000000-0000-0000-0000-000000067a01', 'nhan_su', '2020-01-01', '2025-06-30'),
  ('20000000-0000-0000-0000-000000067a08', '10000000-0000-0000-0000-000000067a01', 'nhan_vien', '2020-01-01', null);
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000067a08', 15000000, 15000000);

-- ═════════════ 1. Bánh cóc EXECUTE (12.1; AC 14) + không raise 40001 / 40P01 (AC 6) ═════════════
do $$ declare r record; begin
  -- hàm SECURITY DEFINER trong public: không mở cho anon / PUBLIC (trừ hook token 026)
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prosecdef and p.proname <> 'kiem_token_ung_dung'
             and has_function_privilege('anon', p.oid, 'execute') loop
    raise exception 'bánh cóc: anon / PUBLIC gọi được hàm DEFINER %', r.ham;
  end loop;
  -- hàm trả trigger (DEFINER hay INVOKER): không mở cho authenticated
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prorettype = 'trigger'::regtype
             and has_function_privilege('authenticated', p.oid, 'execute') loop
    raise exception 'bánh cóc: authenticated gọi được hàm trigger %', r.ham;
  end loop;
  -- nội bộ của khuôn: không mở cho authenticated
  assert not has_function_privilege('authenticated', 'public.toi_hoac_chan()', 'execute')
     and not has_function_privilege('authenticated', 'public.nem_lech_phien_ban()', 'execute')
     and not has_function_privilege('authenticated', 'public.yeu_cau_bat_dau(uuid, text, uuid, jsonb, uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.yeu_cau_xong(uuid, jsonb)', 'execute')
     and not has_function_privilege('authenticated', 'public.don_yeu_cau_ghi(interval)', 'execute'), 'hàm nội bộ mở cho authenticated';
  -- cửa: authenticated gọi được, anon không
  assert has_function_privilege('authenticated', 'public.tinh_ky_luong(uuid, uuid, date, int, boolean)', 'execute')
     and has_function_privilege('authenticated', 'public.sua_phieu_luong(uuid, uuid, int, jsonb)', 'execute')
     and has_function_privilege('authenticated', 'public.chot_ky_luong(uuid, uuid, int)', 'execute')
     and has_function_privilege('authenticated', 'public.mo_chot_ky_luong(uuid, uuid, int, text)', 'execute')
     and has_function_privilege('authenticated', 'public.yeu_cau_cua_toi(int, timestamptz, uuid)', 'execute'), 'cửa ghi không mở cho authenticated';
  assert not has_function_privilege('anon', 'public.chot_ky_luong(uuid, uuid, int)', 'execute'), 'anon gọi được chot_ky_luong';
  -- chữ ký cũ (không request_id / version) đã bỏ: không còn đường ghi vòng
  assert to_regprocedure('public.chot_ky_luong(uuid)') is null and to_regprocedure('public.sua_phieu_luong(uuid, jsonb)') is null
     and to_regprocedure('public.mo_chot_ky_luong(uuid, text)') is null and to_regprocedure('public.tinh_ky_luong(uuid, date, boolean)') is null,
    'còn chữ ký cũ của cửa ghi lương';
  -- AC 6: thân các hàm của khuôn không raise 40001 / 40P01
  for r in select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname in ('toi_hoac_chan', 'nem_lech_phien_ban', 'yeu_cau_bat_dau', 'yeu_cau_xong',
             'tinh_ky_luong', 'sua_phieu_luong', 'chot_ky_luong', 'mo_chot_ky_luong', 'giu_version')
             and (p.prosrc like '%40001%' or p.prosrc ilike '%40P01%' or p.prosrc ilike '%serialization_failure%') loop
    raise exception 'AC 6: % dùng mã 40001 / 40P01', r.proname;
  end loop;
end $$;

-- ═════════════ 2. AC 1: lần đầu → đúng 1 dòng nghiệp vụ đổi, version +1, 1 nhat_ky, 1 yeu_cau_ghi ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v jsonb; begin
  v := public.tinh_ky_luong('67000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-000000067a01', '2026-10-01', null);
  assert v ->> 'trang_thai' = 'nhap' and (v ->> 'version')::int = 1 and (v ->> 'lap_lai')::boolean = false, 'tính lần đầu: ' || v::text;
  insert into t67 values ('ky', v -> 'id');
  insert into t67 select 'px', to_jsonb(x ->> 'id') from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000067a01', '2026-10-01') -> 'phieu') x
    where x ->> 'ho_ten' = '67-8';
  assert (select count(*) from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000067a01', '2026-10-01') -> 'phieu')) = 4,
    'tính: phiếu của 4 người A trong 10/2026';
end $$;
reset role;
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000a1') = 1, 'tính: đúng 1 dòng nhật ký có request_id';
  assert (select count(*) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a1') = 1, 'tính: đúng 1 dòng yeu_cau_ghi';
  assert (select cong_ty_id from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a1') = '10000000-0000-0000-0000-000000067a01',
    'yeu_cau_ghi mang công ty của kỳ';
  assert pg_temp.vk(v_ky) = 1, 'kỳ mới version 1';
end $$;

-- sửa phiếu X: version phiếu +1 đúng một lần, kỳ +1, 1 nhật ký, 1 yêu cầu
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v jsonb; v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); v0 int := pg_temp.vp(v_p); begin
  v := public.sua_phieu_luong('67000000-0000-0000-0000-0000000000a2', v_p, v0, '{"thuong": 1000000}');
  assert (v ->> 'version')::int = v0 + 1 and v ->> 'id' = v_p::text and (v ->> 'lap_lai')::boolean = false, 'sửa phiếu: ' || v::text;
  insert into t67 values ('kq_a2', v);
end $$;
reset role;
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); begin
  assert (select thuong from public.phieu_luong where id = v_p) = 1000000, 'sửa phiếu: đã ghi';
  assert pg_temp.vk((select (gt #>> '{}')::uuid from t67 where k = 'ky')) = 2, 'sửa phiếu: version kỳ +1';
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000a2') = 1, 'sửa phiếu: 1 dòng nhật ký';
  assert (select count(*) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a2') = 1, 'sửa phiếu: 1 yêu cầu';
  insert into t67 values ('dem_tien', to_jsonb((select count(*) from public.nhat_ky_tien where ban_ghi_id = v_p::text)));
end $$;

-- ═════════════ 3. AC 2: gửi lại cùng R cùng nội dung → kết quả cũ, lap_lai, không ghi lần hai ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v jsonb; v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); v_cu jsonb := (select gt from t67 where k = 'kq_a2'); begin
  v := public.sua_phieu_luong('67000000-0000-0000-0000-0000000000a2', v_p, (v_cu ->> 'version')::int - 1, '{"thuong": 1000000}');
  assert v - 'lap_lai' = v_cu - 'lap_lai' and (v ->> 'lap_lai')::boolean, 'gửi lại: phải trả kết quả cũ, lap_lai = true: ' || v::text;
end $$;
reset role;
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); begin
  assert pg_temp.vp(v_p) = ((select gt from t67 where k = 'kq_a2') ->> 'version')::int, 'gửi lại: version không tăng';
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000a2') = 1, 'gửi lại: không thêm nhật ký';
  assert (select count(*) from public.nhat_ky_tien where ban_ghi_id = v_p::text) = ((select gt from t67 where k = 'dem_tien') #>> '{}')::int,
    'gửi lại: không thêm nhật ký tiền';
end $$;

-- ═════════════ 4. AC 3: R dùng cho việc khác → 55000 REQUEST_DA_DUNG, không ghi ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky');
  v_ver int := ((select gt from t67 where k = 'kq_a2') ->> 'version')::int; begin
  assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000a2', v_p, v_ver - 1, '{"thuong": 2000000}'))
    = '55000/REQUEST_DA_DUNG', 'cùng R khác nội dung';
  assert pg_temp.ma(format('select public.chot_ky_luong(%L, %L, %s)', '67000000-0000-0000-0000-0000000000a2', v_ky, 2))
    = '55000/REQUEST_DA_DUNG', 'cùng R khác hàm (chốt)';
  assert pg_temp.ma(format('select public.tinh_ky_luong(%L, %L, %L, %s)', '67000000-0000-0000-0000-0000000000a2',
    '10000000-0000-0000-0000-000000067a01', '2026-10-01', 2)) = '55000/REQUEST_DA_DUNG', 'cùng R khác hàm';
end $$;
reset role;
do $$ begin
  assert (select thuong from public.phieu_luong where id = (select (gt #>> '{}')::uuid from t67 where k = 'px')) = 1000000, 'REQUEST_DA_DUNG: không ghi';
  assert pg_temp.vk((select (gt #>> '{}')::uuid from t67 where k = 'ky')) = 2, 'REQUEST_DA_DUNG: kỳ không đổi';
end $$;

-- ═════════════ 5. AC 4 / 5.2: version lệch → PT409, không đổi gì; gửi lại đúng R cũ + version cũ vẫn PT409 ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a02');
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); v_cu int := pg_temp.vp(v_p) - 1; v jsonb; begin
  assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000a3', v_p, v_cu, '{"thuong": 5}'))
    = 'PT409/LECH_PHIEN_BAN', 'sửa bản cũ → PT409';
  assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000a3', v_p, v_cu, '{"thuong": 5}'))
    = 'PT409/LECH_PHIEN_BAN', 'gửi lại cùng R + version cũ → vẫn PT409';
  -- đọc lại rồi gửi: cùng R (đã lui) với version mới được xử lý như lần đầu
  v := public.sua_phieu_luong('67000000-0000-0000-0000-0000000000a3', v_p, v_cu + 1, '{"thuong": 5}');
  assert (v ->> 'version')::int = v_cu + 2 and not (v ->> 'lap_lai')::boolean, 'sau PT409: gửi với version mới được';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000a3') = 1, 'PT409: không có nhật ký của lần lỗi';
  assert (select count(*) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a3') = 1, 'PT409: chỉ dòng của lần thành công';
end $$;

-- chốt theo version kỳ cũ (trước lần sửa phiếu) → PT409; tính lại theo version cũ → PT409; tạo kỳ đã có (version null) → PT409
select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert pg_temp.ma(format('select public.chot_ky_luong(%L, %L, %s)', '67000000-0000-0000-0000-0000000000b1', v_ky, 1)) = 'PT409/LECH_PHIEN_BAN',
    'chốt bảng lương cũ → PT409';
  assert pg_temp.ma(format('select public.tinh_ky_luong(%L, %L, %L, null)', '67000000-0000-0000-0000-0000000000b2',
    '10000000-0000-0000-0000-000000067a01', '2026-10-01')) = 'PT409/LECH_PHIEN_BAN', 'kỳ đã có mà gửi version null → PT409';
  assert pg_temp.ma(format('select public.mo_chot_ky_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000b3', v_ky, 1, 'mở lại kiểm')) = 'PT409/LECH_PHIEN_BAN',
    'mở chốt bản cũ → PT409';
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.ky_luong where id = (select (gt #>> '{}')::uuid from t67 where k = 'ky')) = 'nhap', 'PT409: kỳ chưa chốt';
  assert not exists (select 1 from public.yeu_cau_ghi where request_id in ('67000000-0000-0000-0000-0000000000b1', '67000000-0000-0000-0000-0000000000b2',
    '67000000-0000-0000-0000-0000000000b3')), 'PT409: không giữ yeu_cau_ghi';
end $$;

-- ═════════════ 5b. request_id của người khác: không đọc được, không nhận kết quả cũ (soát vòng 1 N5-2) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a02');
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); begin
  -- NS2 gửi ĐÚNG request_id + nội dung của NS (a2): là yêu cầu MỚI của NS2 (khoá là (người, request_id)) → so phiên bản → PT409,
  -- không bao giờ trả kết quả của NS
  assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, 1, %L)', '67000000-0000-0000-0000-0000000000a2', v_p, '{"thuong": 1000000}'))
    = 'PT409/LECH_PHIEN_BAN', 'request_id của người khác → không replay';
  assert (select count(*) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a2') = 0, 'NS2 không đọc được dòng yêu cầu của NS';
  assert not exists (select 1 from jsonb_array_elements(public.yeu_cau_cua_toi(100) -> 'du_lieu') x
                     where x ->> 'request_id' = '67000000-0000-0000-0000-0000000000a2'), 'yeu_cau_cua_toi của NS2 không có a2';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a2') = 1, 'vẫn chỉ dòng của NS';
end $$;

-- ═════════════ 6. AC 10: payload mang công ty / người / version / trạng thái → bị bỏ ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); v0 int := pg_temp.vp(v_p); v jsonb; begin
  v := public.sua_phieu_luong('67000000-0000-0000-0000-0000000000a4', v_p, v0, jsonb_build_object('thuong', 7,
    'cong_ty_id', '10000000-0000-0000-0000-000000067a02', 'nhan_vien_id', '20000000-0000-0000-0000-000000067a04',
    'nguoi', '00000000-0000-0000-0000-000000067a04', 'version', 999, 'trang_thai', 'da_chot', 'he_sinh_thai_id', gen_random_uuid()));
  assert (v ->> 'version')::int = v0 + 1, 'version do server tăng, không theo payload';
end $$;
reset role;
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); n record; begin
  assert (select nhan_vien_id from public.phieu_luong where id = v_p) = '20000000-0000-0000-0000-000000067a08', 'phiếu vẫn của X';
  assert (select trang_thai from public.ky_luong where id = (select (gt #>> '{}')::uuid from t67 where k = 'ky')) = 'nhap', 'trạng thái không theo payload';
  select * into n from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000a4';
  assert n.cong_ty_id = '10000000-0000-0000-0000-000000067a01' and n.nguoi = '00000000-0000-0000-0000-000000067a01'
     and n.version_sau = n.version_truoc + 1, 'nhật ký: công ty của dòng đã khoá, nguoi = auth.uid() người gọi';
  -- AC 16: nhật ký / kết quả không chép giá trị, chỉ tên cột
  assert n.sau = '{"cot_doi": ["thuong"]}'::jsonb, 'nhật ký chỉ tên cột đổi: ' || n.sau::text;
  assert not exists (select 1 from public.yeu_cau_ghi y, jsonb_object_keys(y.ket_qua) k where k not in ('id', 'version', 'trang_thai')),
    'ket_qua chỉ {id, version, trang_thai}';
end $$;

-- ═════════════ 7. AC 11, 12, 13: khác công ty / nghỉ việc / đã chuyển / không quyền ghi → 42501, không giữ yêu cầu ═════════════
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky');
  v_vp int := pg_temp.vp(v_p); v_vk int := pg_temp.vk(v_ky); u text; begin
  foreach u in array array['04', '06', '05'] loop   -- QB (công ty B) · CH (đã chuyển A → B) · NV (nhân viên A, không có luong.tinh)
    perform pg_temp.la(('00000000-0000-0000-0000-000000067a' || u)::uuid);
    assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, %s, %L)', gen_random_uuid(), v_p, v_vp, '{"thuong": 9}')) = '42501', u || ': sửa phiếu A';
    assert pg_temp.ma(format('select public.chot_ky_luong(%L, %L, %s)', gen_random_uuid(), v_ky, v_vk)) = '42501', u || ': chốt kỳ A';
    assert pg_temp.ma(format('select public.tinh_ky_luong(%L, %L, %L, %s)', gen_random_uuid(), '10000000-0000-0000-0000-000000067a01', '2026-10-01', v_vk))
      = '42501', u || ': tính kỳ A';
    assert pg_temp.ma(format('select public.mo_chot_ky_luong(%L, %L, %s, %L)', gen_random_uuid(), v_ky, v_vk, 'thử mở')) = '42501', u || ': mở chốt';
    perform set_config('role', 'none', true);
  end loop;
  perform pg_temp.la('00000000-0000-0000-0000-000000067a07');   -- nghỉ việc: toi() null
  assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, %s, %L)', gen_random_uuid(), v_p, v_vp, '{"thuong": 9}')) = '42501/CHUA_DANG_NHAP',
    'nghỉ việc: sửa phiếu';
  assert pg_temp.ma(format('select public.chot_ky_luong(%L, %L, %s)', gen_random_uuid(), v_ky, v_vk)) = '42501/CHUA_DANG_NHAP', 'nghỉ việc: chốt';
  assert pg_temp.ma('select public.yeu_cau_cua_toi()') = '42501/CHUA_DANG_NHAP', 'nghỉ việc: đọc yêu cầu';
  perform set_config('role', 'none', true);
  assert not exists (select 1 from public.yeu_cau_ghi where nhan_vien_id in ('20000000-0000-0000-0000-000000067a04', '20000000-0000-0000-0000-000000067a05',
    '20000000-0000-0000-0000-000000067a06', '20000000-0000-0000-0000-000000067a07')), 'bị chặn: không giữ yeu_cau_ghi';
  assert not exists (select 1 from public.nhat_ky where nguoi in ('00000000-0000-0000-0000-000000067a04', '00000000-0000-0000-0000-000000067a05',
    '00000000-0000-0000-0000-000000067a06', '00000000-0000-0000-0000-000000067a07') and request_id is not null), 'bị chặn: không có nhật ký';
  assert pg_temp.vp(v_p) = v_vp and pg_temp.vk(v_ky) = v_vk, 'bị chặn: không đổi version';
end $$;
reset role;

-- ═════════════ 7b. Cùng người, cùng R, khác công ty → 55000 (soát vòng 1 N5-3) ═════════════
-- QH (quản trị HST) có luong.tinh ở cả A và B
select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); v jsonb; begin
  v := public.tinh_ky_luong('67000000-0000-0000-0000-0000000000d1', '10000000-0000-0000-0000-000000067a01', '2026-10-01', pg_temp.vk(v_ky));
  assert not (v ->> 'lap_lai')::boolean, 'QH tính lại kỳ A';
  assert pg_temp.ma(format('select public.tinh_ky_luong(%L, %L, %L, null)', '67000000-0000-0000-0000-0000000000d1',
    '10000000-0000-0000-0000-000000067a02', '2026-10-01')) = '55000/REQUEST_DA_DUNG', 'cùng R, khác công ty → 55000';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000067a02'), 'khác công ty: không tạo kỳ B';
end $$;

-- ═════════════ 8. AC 15 / 9: lỗi giữa chừng (PII ở ô lý do; ép lỗi khi ghi nhật ký) → lui hết ═════════════
-- QH chốt (quản trị HST: miễn tách nhiệm); trước đó ép lỗi ở bước ghi nhật ký CHỐT
create function public.t67_hong() returns trigger language plpgsql as $$
begin if new.hanh_dong = 'CHOT' then raise exception 'ép lỗi nhật ký' using errcode = 'P0001'; end if; return new; end $$;
create trigger t67_hong before insert on public.nhat_ky for each row execute function public.t67_hong();
select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert pg_temp.ma(format('select public.chot_ky_luong(%L, %L, %s)', '67000000-0000-0000-0000-0000000000c1', v_ky, pg_temp.vk(v_ky))) = 'P0001',
    'ép lỗi nhật ký: chốt phải lỗi';
end $$;
reset role;
drop trigger t67_hong on public.nhat_ky;
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert (select trang_thai from public.ky_luong where id = v_ky) = 'nhap', 'AC 9: lỗi nhật ký → kỳ không chốt';
  assert not exists (select 1 from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000c1'), 'AC 9: yeu_cau_ghi lui theo';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); v jsonb; v_c jsonb; begin
  -- cùng R sau lần lỗi: xử lý như lần đầu
  v_c := public.chot_ky_luong('67000000-0000-0000-0000-0000000000c1', v_ky, pg_temp.vk(v_ky));
  assert v_c ->> 'trang_thai' = 'da_chot' and not (v_c ->> 'lap_lai')::boolean, 'chốt: ' || v_c::text;
  -- gửi lại → kết quả cũ (không vấp "Kỳ lương đã chốt")
  v := public.chot_ky_luong('67000000-0000-0000-0000-0000000000c1', v_ky, (v_c ->> 'version')::int - 1);
  assert v - 'lap_lai' = v_c - 'lap_lai' and (v ->> 'lap_lai')::boolean, 'gửi lại chốt: kết quả cũ';
  -- AC 15: lý do mở chốt chứa SĐT → P0001, không mở
  assert pg_temp.ma(format('select public.mo_chot_ky_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000c2', v_ky, (v_c ->> 'version')::int,
    'gọi 0912 345 678 để hỏi')) = 'P0001', 'PII ở lý do → P0001';
  assert pg_temp.ma(format('select public.mo_chot_ky_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000c2', v_ky, (v_c ->> 'version')::int,
    '  ')) = 'P0001', 'thiếu lý do → P0001 (luật 011)';
  v := public.mo_chot_ky_luong('67000000-0000-0000-0000-0000000000c2', v_ky, (v_c ->> 'version')::int, 'sửa khoản thưởng');
  assert v ->> 'trang_thai' = 'nhap' and (v ->> 'version')::int = (v_c ->> 'version')::int + 1, 'mở chốt: ' || v::text;
  v := public.mo_chot_ky_luong('67000000-0000-0000-0000-0000000000c2', v_ky, (v_c ->> 'version')::int, 'sửa khoản thưởng');
  assert (v ->> 'lap_lai')::boolean, 'gửi lại mở chốt: kết quả cũ';
end $$;
reset role;
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000c1' and hanh_dong = 'CHOT') = 1, 'chốt: đúng 1 nhật ký';
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000c2' and hanh_dong = 'MO_CHOT') = 1, 'mở chốt: đúng 1 nhật ký';
  assert (select trang_thai from public.ky_luong where id = v_ky) = 'nhap', 'mở chốt: kỳ về nháp';
end $$;

-- ═════════════ 8b. K7-2 (soát K7): tính lại lấy hồ sơ mới ở kỳ đã từng chốt → dòng TINH_LAI_HO_SO mang version như dòng TINH ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); v0 int := pg_temp.vk(v_ky); v jsonb; begin
  v := public.tinh_ky_luong('67000000-0000-0000-0000-0000000000e1', '10000000-0000-0000-0000-000000067a01', '2026-10-01', v0, true);
  assert (v ->> 'version')::int = v0 + 1, 'tính lại lấy hồ sơ mới: ' || v::text;
  insert into t67 values ('e1_v0', to_jsonb(v0));
end $$;
reset role;
do $$ declare v0 int := (select (gt #>> '{}')::int from t67 where k = 'e1_v0'); begin
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000e1') = 2, 'hai dòng: TINH_LAI_HO_SO + TINH';
  assert not exists (select 1 from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000e1'
                     and (version_truoc is distinct from v0 or version_sau is distinct from v0 + 1)), 'cả hai dòng có version trước / sau đúng';
  assert exists (select 1 from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000e1' and hanh_dong = 'TINH_LAI_HO_SO'),
    'có dòng TINH_LAI_HO_SO';
end $$;

-- ═════════════ 9. AC 17: yêu cầu của tôi — chỉ của mình, có trần + next ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v jsonb; v2 jsonb; begin
  v := public.yeu_cau_cua_toi();
  assert jsonb_array_length(v -> 'du_lieu') = 3 and not (v ->> 'con_nua')::boolean, 'NS: 3 yêu cầu của mình (a1, a2, a4): ' || v::text;
  assert not exists (select 1 from jsonb_array_elements(v -> 'du_lieu') x where x ->> 'request_id' = '67000000-0000-0000-0000-0000000000a3'),
    'NS không thấy yêu cầu của NS2';
  v := public.yeu_cau_cua_toi(2);
  assert jsonb_array_length(v -> 'du_lieu') = 2 and (v ->> 'con_nua')::boolean and v -> 'next' is not null and v -> 'next' <> 'null', 'trần 2: có next';
  v2 := public.yeu_cau_cua_toi(2, (v #>> '{next,sau_luc}')::timestamptz, (v #>> '{next,sau_id}')::uuid);
  assert jsonb_array_length(v2 -> 'du_lieu') = 1 and not (v2 ->> 'con_nua')::boolean, 'trang 2: dòng còn lại';
  assert jsonb_array_length(public.yeu_cau_cua_toi(1000) -> 'du_lieu') = 3, 'trần tối đa 100 không làm lỗi';
end $$;
reset role;

-- ═════════════ 10. AC 20: ghi thẳng bảng bị từ chối; version chỉ +1 ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ begin
  assert pg_temp.ma(format('insert into public.yeu_cau_ghi (nhan_vien_id, request_id, cong_ty_id, ten_ham, bang_hash) values (%L, %L, %L, %L, %L)',
    '20000000-0000-0000-0000-000000067a01', gen_random_uuid(), '10000000-0000-0000-0000-000000067a01', 'x_y', repeat('0', 64))) = '42501', 'insert yeu_cau_ghi';
  assert pg_temp.ma('update public.yeu_cau_ghi set ket_qua = null') = '42501', 'update yeu_cau_ghi';
  assert pg_temp.ma('delete from public.yeu_cau_ghi') = '42501', 'delete yeu_cau_ghi';
  assert pg_temp.ma('update public.ky_luong set version = version + 1') = '42501', 'update ky_luong';
  assert pg_temp.ma('update public.phieu_luong set thuong = 1') = '42501', 'update phieu_luong';
  assert pg_temp.ma('update public.nhat_ky set request_id = null') = '42501', 'update nhat_ky';
  assert pg_temp.ma('select public.yeu_cau_bat_dau(gen_random_uuid(), ''x_y'', null, ''{}'')') = '42501', 'gọi thẳng hàm nội bộ';
  assert pg_temp.ma('select public.nem_lech_phien_ban()') = '42501', 'gọi thẳng nem_lech_phien_ban';
end $$;
reset role;
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert pg_temp.ma(format('update public.ky_luong set version = version + 5 where id = %L', v_ky)) = '42501/CHI_GHI_VERSION', 'version nhảy';
  assert pg_temp.ma(format('update public.ky_luong set version = version - 1 where id = %L', v_ky)) = '42501/CHI_GHI_VERSION', 'version lùi';
  assert pg_temp.ma('select public.nem_lech_phien_ban()') = 'PT409/LECH_PHIEN_BAN', 'nem_lech_phien_ban: PT409 + hint';
end $$;

-- ═════════════ 11. AC 21: yêu cầu 8 ngày tuổi vẫn trả kết quả cũ; dọn chỉ xoá quá 30 ngày ═════════════
-- 596: tao_luc nay bất biến (trigger); lùi giờ trong test thì tắt trigger (session_replication_role) quanh hai lệnh
set local session_replication_role = replica;
update public.yeu_cau_ghi set tao_luc = now() - interval '8 days' where request_id = '67000000-0000-0000-0000-0000000000a1';
update public.yeu_cau_ghi set tao_luc = now() - interval '31 days' where request_id = '67000000-0000-0000-0000-0000000000a4';
set local session_replication_role = origin;
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ declare v jsonb; begin
  v := public.tinh_ky_luong('67000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-000000067a01', '2026-10-01', null);
  assert (v ->> 'lap_lai')::boolean and (v ->> 'version')::int = 1, '8 ngày: kết quả cũ, không tính lại: ' || v::text;
end $$;
reset role;
do $$ begin
  assert public.don_yeu_cau_ghi(interval '1 day') = 1, 'dọn: giữ tối thiểu 30 ngày (chỉ xoá dòng 31 ngày)';
  assert exists (select 1 from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000a1'), 'dọn: dòng 8 ngày còn';
  assert (select count(*) from public.nhat_ky where request_id = '67000000-0000-0000-0000-0000000000a4') = 1, 'dọn: nhật ký không đổi';
end $$;

-- ═════════════ 12. Replay vẫn kiểm quyền: mất quyền thì gửi lại cùng R → 42501 (không trả kết quả cũ) ═════════════
update public.thanh_vien set vai_tro = 'nhan_vien' where nhan_vien_id = '20000000-0000-0000-0000-000000067a02';
select pg_temp.la('00000000-0000-0000-0000-000000067a02');
do $$ declare v_p uuid := (select (gt #>> '{}')::uuid from t67 where k = 'px'); begin
  assert pg_temp.ma(format('select public.sua_phieu_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000a3', v_p, 2, '{"thuong": 5}')) = '42501',
    'mất quyền: replay phải bị chặn';
end $$;
reset role;

-- ═════════════ 13. Replay của tinh / chốt / mở chốt khi người gửi đã mất quyền → 42501 (soát vòng 1 N5-1) ═════════════
-- Tham số gửi lại ĐÚNG như lần đầu (version đầu vào = version kết quả − 1), nên nếu còn quyền thì đã là replay.
insert into t67 select 'c1_vao', to_jsonb(((ket_qua ->> 'version')::int) - 1) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000c1';
insert into t67 select 'c2_vao', to_jsonb(((ket_qua ->> 'version')::int) - 1) from public.yeu_cau_ghi where request_id = '67000000-0000-0000-0000-0000000000c2';
-- kiểm trước: QH còn quyền thì gửi lại chốt / mở chốt ra kết quả cũ
select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert (public.chot_ky_luong('67000000-0000-0000-0000-0000000000c1', v_ky, (select (gt #>> '{}')::int from t67 where k = 'c1_vao')) ->> 'lap_lai')::boolean,
    'đối chứng: còn quyền → replay chốt';
  assert (public.mo_chot_ky_luong('67000000-0000-0000-0000-0000000000c2', v_ky, (select (gt #>> '{}')::int from t67 where k = 'c2_vao'),
    'sửa khoản thưởng') ->> 'lap_lai')::boolean, 'đối chứng: còn quyền → replay mở chốt';
end $$;
reset role;
update public.thanh_vien set vai_tro = 'nhan_vien' where nhan_vien_id in ('20000000-0000-0000-0000-000000067a01', '20000000-0000-0000-0000-000000067a03');
delete from public.quan_tri_he_sinh_thai where nhan_vien_id = '20000000-0000-0000-0000-000000067a03';
select pg_temp.la('00000000-0000-0000-0000-000000067a01');
do $$ begin
  assert pg_temp.ma(format('select public.tinh_ky_luong(%L, %L, %L, null)', '67000000-0000-0000-0000-0000000000a1',
    '10000000-0000-0000-0000-000000067a01', '2026-10-01')) = '42501', 'mất quyền: replay tính kỳ bị chặn';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000067a03');
do $$ declare v_ky uuid := (select (gt #>> '{}')::uuid from t67 where k = 'ky'); begin
  assert pg_temp.ma(format('select public.chot_ky_luong(%L, %L, %s)', '67000000-0000-0000-0000-0000000000c1', v_ky,
    (select (gt #>> '{}')::int from t67 where k = 'c1_vao'))) = '42501', 'mất quyền: replay chốt bị chặn';
  assert pg_temp.ma(format('select public.mo_chot_ky_luong(%L, %L, %s, %L)', '67000000-0000-0000-0000-0000000000c2', v_ky,
    (select (gt #>> '{}')::int from t67 where k = 'c2_vao'), 'sửa khoản thưởng')) = '42501', 'mất quyền: replay mở chốt bị chặn';
end $$;
reset role;

rollback;
