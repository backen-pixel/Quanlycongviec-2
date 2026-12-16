-- Kiểm 580 (KENH-1 / ISO-3): ket_noi_lua_chon và dat_so_huu_ket_noi chỉ nhận công ty đích khác công ty của kết nối khi kết nối thuộc
-- đơn vị Marketing chung VÀ người gọi là quản trị HST hoặc có nhan_vien.xem ở công ty đích. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- true nếu bị từ chối đúng 42501 và thông báo chứa p_mau
create function pg_temp.chan(p_sql text, p_mau text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_mau || '%' then raise exception 'chặn sai lý do: %', sqlerrm; end if;
  return true;
end $$;
create function pg_temp.ten_nguoi(r jsonb) returns text[] language sql as $$
  select coalesce(array_agg(x ->> 'ho_ten' order by x ->> 'ho_ten'), '{}') from jsonb_array_elements(r -> 'nguoi') x
$$;

-- 01 QM quản trị Marketing chung (không quản trị HST, không có vai ở B) · 02 QMB quản trị Marketing chung + quản trị B
-- 03 QA quản trị A · 04 QH quản trị HST · 05 NB nhân viên B · 06 NA nhân viên A · 07 NM nhân viên Marketing
-- 08 QXM quản trị Marketing chung + NHÂN SỰ ở B (có nhan_vien.xem ở B, không quản trị)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000052a' || lpad(n::text, 2, '0'))::uuid, 'u52' || n || '@t.local' from generate_series(1, 8) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000052a01', 'h-352', 'H52');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and ma = 'marketing';
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and ma = 'crm';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000052c01', '30000000-0000-0000-0000-000000052a01', 'A52', 'A52'),
  ('10000000-0000-0000-0000-000000052c02', '30000000-0000-0000-0000-000000052a01', 'B52', 'B52');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k, unnest(array['10000000-0000-0000-0000-000000052c01', '10000000-0000-0000-0000-000000052c02']::uuid[]) c
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000052b01', '10000000-0000-0000-0000-000000052c01', 'HN A52'),
  ('40000000-0000-0000-0000-000000052b02', '10000000-0000-0000-0000-000000052c02', 'HCM B52');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000052a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000052a01',
       ('00000000-0000-0000-0000-000000052a' || lpad(n::text, 2, '0'))::uuid, '52-' || lpad(n::text, 2, '0'), '2024-01-01'
from generate_series(1, 8) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000052a01', '20000000-0000-0000-0000-000000052a04');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000052a01', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a02', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a02', '10000000-0000-0000-0000-000000052c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a03', '10000000-0000-0000-0000-000000052c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a05', '10000000-0000-0000-0000-000000052c02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a06', '10000000-0000-0000-0000-000000052c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a07', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a08', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052a08', '10000000-0000-0000-0000-000000052c02', 'nhan_su', '2024-01-01');
-- Trang của Marketing chung (M) và Trang của công ty A (TA)
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000052a01', '30000000-0000-0000-0000-000000052a01', (select v from t where k = 'mkt_ct'), 'facebook', '525201', 'Trang M52', (select v from t where k = 'mkt')),
  ('70000000-0000-0000-0000-000000052a02', '30000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c01', 'facebook', '525202', 'Trang A52', (select v from t where k = 'crm'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000052a01', 'v1:token-ma-hoa'), ('70000000-0000-0000-0000-000000052a02', 'v1:token-ma-hoa');

-- ── QM (quản lý Marketing chung, không có quyền gì ở B): không thấy người / khu vực của B, không đặt B làm nơi nhận ──
select pg_temp.la('00000000-0000-0000-0000-000000052a01');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c02');
  assert pg_temp.ten_nguoi(r) = array['52-01', '52-02', '52-07', '52-08'], 'ISO-3: QM chỉ thấy người của Marketing chung, không thấy người B: ' || pg_temp.ten_nguoi(r)::text;
  assert jsonb_array_length(r -> 'khu_vuc') = 0, 'ISO-3: QM không thấy khu vực của B';
  assert jsonb_array_length(r -> 'cong_ty') = 2, 'danh sách công ty (id + tên) giữ nguyên';
  assert pg_temp.chan(format('select public.dat_so_huu_ket_noi(%L, %L, %L, null)', '70000000-0000-0000-0000-000000052a01',
    '10000000-0000-0000-0000-000000052c02', '20000000-0000-0000-0000-000000052a05'), 'chọn công ty này'), 'KENH-1: QM đặt B làm nơi nhận';
end $$;
reset role;
do $$ begin
  assert (select cong_ty_so_huu_id from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000052a01') is null, 'chưa đặt gì';
end $$;

-- ── QMB (quản trị Marketing chung + quản trị B → có nhan_vien.xem ở B): thấy, đặt được ──
select pg_temp.la('00000000-0000-0000-0000-000000052a02');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c02');
  assert pg_temp.ten_nguoi(r) = array['52-02', '52-05', '52-08'], 'QMB thấy người của B: ' || pg_temp.ten_nguoi(r)::text;
  assert (select array_agg(x ->> 'ten') from jsonb_array_elements(r -> 'khu_vuc') x) = array['HCM B52'], 'QMB thấy khu vực B';
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c02',
                                    '20000000-0000-0000-0000-000000052a05', '40000000-0000-0000-0000-000000052b02');
end $$;
reset role;
do $$ begin
  assert (select cong_ty_so_huu_id from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000052a01') = '10000000-0000-0000-0000-000000052c02', 'QMB đã đặt B';
end $$;
update public.ket_noi_kenh set cong_ty_so_huu_id = null, phu_trach_id = null, khu_vuc_id = null where id = '70000000-0000-0000-0000-000000052a01';

-- ── QXM (quản lý Marketing chung + nhân sự B → nhan_vien.xem ở B): thấy người B ──
select pg_temp.la('00000000-0000-0000-0000-000000052a08');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c02');
  assert pg_temp.ten_nguoi(r) = array['52-02', '52-05', '52-08'], 'QXM (nhan_vien.xem ở B) thấy người của B: ' || pg_temp.ten_nguoi(r)::text;
end $$;
reset role;

-- ── QH (quản trị HST): thấy, đặt được ──
select pg_temp.la('00000000-0000-0000-0000-000000052a04');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c01');
  assert pg_temp.ten_nguoi(r) = array['52-03', '52-06'], 'QH thấy người của A: ' || pg_temp.ten_nguoi(r)::text;
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c01', '20000000-0000-0000-0000-000000052a06', '40000000-0000-0000-0000-000000052b01');
end $$;
reset role;
update public.ket_noi_kenh set cong_ty_so_huu_id = null, phu_trach_id = null, khu_vuc_id = null where id = '70000000-0000-0000-0000-000000052a01';

-- ── QA (quản trị công ty A) với Trang của chính A (không phải đơn vị chung): không nhìn / đặt sang B ──
select pg_temp.la('00000000-0000-0000-0000-000000052a03');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000052a02', '10000000-0000-0000-0000-000000052c02');
  assert pg_temp.ten_nguoi(r) = array['52-03', '52-06'], 'ISO-3: QA hỏi B chỉ nhận người của A: ' || pg_temp.ten_nguoi(r)::text;
  assert jsonb_array_length(r -> 'khu_vuc') = 0, 'ISO-3: QA không thấy khu vực B';
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000052a02', '10000000-0000-0000-0000-000000052c01');
  assert pg_temp.ten_nguoi(r) = array['52-03', '52-06'] and (select array_agg(x ->> 'ten') from jsonb_array_elements(r -> 'khu_vuc') x) = array['HN A52'],
    'đối chứng: QA hỏi chính A vẫn thấy người + khu vực của A';
  assert pg_temp.chan(format('select public.dat_so_huu_ket_noi(%L, %L, %L, null)', '70000000-0000-0000-0000-000000052a02',
    '10000000-0000-0000-0000-000000052c02', '20000000-0000-0000-0000-000000052a05'), 'chọn công ty này'), 'KENH-1: QA đặt B làm nơi nhận Trang của A';
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000052a02', '10000000-0000-0000-0000-000000052c01', '20000000-0000-0000-0000-000000052a06', '40000000-0000-0000-0000-000000052b01');
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000052a02', null, null, null);
end $$;
reset role;

-- ── Người không quản lý kết nối: vẫn 42501 như cũ ──
select pg_temp.la('00000000-0000-0000-0000-000000052a07');
do $$ begin
  assert pg_temp.chan(format('select public.ket_noi_lua_chon(%L, %L)', '70000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c02'), 'Quản lý kết nối'), 'NM gọi được lua_chon';
end $$;
reset role;

-- ── Hàm nội bộ không mở cho client ──
do $$ begin
  assert not has_function_privilege('authenticated', 'public.duoc_chon_cong_ty_dich(uuid, uuid)', 'execute'), 'duoc_chon_cong_ty_dich mở cho authenticated';
  assert has_function_privilege('authenticated', 'public.ket_noi_lua_chon(uuid, uuid)', 'execute'), 'ket_noi_lua_chon phải mở cho authenticated';
end $$;
rollback;
