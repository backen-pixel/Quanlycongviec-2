-- Kiểm 202: sổ điểm KPI của một thẻ — người xem được thẻ thấy các dòng; NV phạm vi hẹp không đọc thẻ người khác;
-- người HST khác bị chặn; module chưa có quy tắc thì bat = false. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002020' || x)::uuid, 'u202' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000202a01', 'h-202', 'H202'), ('30000000-0000-0000-0000-000000202a02', 'h-202b', 'H202b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000202c01', '30000000-0000-0000-0000-000000202a01', 'ct202', 'Công ty 202');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000202c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000202a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000202001', '30000000-0000-0000-0000-000000202a01', '00000000-0000-0000-0000-000000202001', 'Quản lý 202', '2024-01-01'),
  ('20000000-0000-0000-0000-000000202002', '30000000-0000-0000-0000-000000202a01', '00000000-0000-0000-0000-000000202002', 'NV 202', '2024-01-01'),
  ('20000000-0000-0000-0000-000000202003', '30000000-0000-0000-0000-000000202a02', '00000000-0000-0000-0000-000000202003', 'Người khác', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000202001', '10000000-0000-0000-0000-000000202c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000202002', '10000000-0000-0000-0000-000000202c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000202a01', '20000000-0000-0000-0000-000000202001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000202a01' and ma = 'crm';

-- ── chưa có quy tắc: bat = false, không có dòng ──
select pg_temp.la('00000000-0000-0000-0000-000000202001');
do $$ declare r jsonb; begin
  insert into t values ('x', public.tao_ban_ghi('10000000-0000-0000-0000-000000202c01', pg_temp.v('crm'),
    '{"tieu_de": "Thẻ X", "phu_trach_id": "20000000-0000-0000-0000-000000202001"}'));
  r := public.kpi_so_diem_the(pg_temp.v('x'));
  assert r ->> 'bat' = 'false' and jsonb_array_length(r -> 'dong') = 0, 'chưa bật KPI — ' || r;
  -- bật quy tắc, thẻ A của QT: thẻ mới +1
  perform public.luu_kpi_quy_tac(pg_temp.v('crm'), '[{"su_kien": "the_moi", "diem": 1}]');
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000202c01', pg_temp.v('crm'),
    '{"tieu_de": "Thẻ A", "phu_trach_id": "20000000-0000-0000-0000-000000202001"}'));
  r := public.kpi_so_diem_the(pg_temp.v('a'));
  assert r ->> 'bat' = 'true' and jsonb_array_length(r -> 'dong') = 1, 'một dòng — ' || r;
  assert r -> 'dong' -> 0 ->> 'su_kien' = 'the_moi' and r -> 'dong' -> 0 ->> 'nguoi' = 'Quản lý 202' and (r -> 'dong' -> 0 ->> 'diem')::numeric = 1, 'dòng thẻ mới — ' || r;
end $$;
reset role;

-- ── NV phạm vi hẹp: thẻ của QT không đọc được ──
select pg_temp.la('00000000-0000-0000-0000-000000202002');
do $$ begin
  begin perform public.kpi_so_diem_the(pg_temp.v('a')); raise exception 'LỖI: NV đọc thẻ người khác';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── HST khác + thẻ không có ──
select pg_temp.la('00000000-0000-0000-0000-000000202003');
do $$ begin
  begin perform public.kpi_so_diem_the(pg_temp.v('a')); raise exception 'LỖI: NB đọc được';
  exception when insufficient_privilege then null; end;
  begin perform public.kpi_so_diem_the(gen_random_uuid()); raise exception 'LỖI: thẻ không có';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.kpi_so_diem_the(uuid)', 'execute'), 'anon không gọi được';
end $$;
rollback;
