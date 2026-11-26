-- Kiểm 183: ds_ban_ghi (cả bản chi_mo) trả ly_do_ket_thuc. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- A: quản trị công ty (thấy mọi thẻ); B: nhân viên (crm.xem phạm vi tham gia → chỉ thẻ mình phụ trách)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000183001', 'a183@t.local'), ('00000000-0000-0000-0000-000000183002', 'b183@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000183a01', 'h-183', 'H183');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000183c01', '30000000-0000-0000-0000-000000183a01', 'ct183', 'Công ty 183');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000183c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000183a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000183001', '30000000-0000-0000-0000-000000183a01', '00000000-0000-0000-0000-000000183001', 'A183', '2024-01-01'),
  ('20000000-0000-0000-0000-000000183002', '30000000-0000-0000-0000-000000183a01', '00000000-0000-0000-0000-000000183002', 'B183', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000183001', '10000000-0000-0000-0000-000000183c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000183002', '10000000-0000-0000-0000-000000183c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000183c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000183a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000183001');
do $$ begin insert into t values ('x', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "X"}')); end $$;
reset role;
update public.ban_ghi set ly_do_ket_thuc = 'ZZ lý do 183' where id = pg_temp.v('x');
select pg_temp.la('00000000-0000-0000-0000-000000183001');
do $$ declare d jsonb := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm')); d2 jsonb := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), true);
begin
  assert (select e->>'ly_do_ket_thuc' from jsonb_array_elements(d) e where (e->>'id')::uuid = pg_temp.v('x')) = 'ZZ lý do 183', 'ds_ban_ghi phải trả ly_do_ket_thuc';
  assert (select e->>'ly_do_ket_thuc' from jsonb_array_elements(d2->'ds') e where (e->>'id')::uuid = pg_temp.v('x')) = 'ZZ lý do 183', 'bản chi_mo cũng trả ly_do_ket_thuc';
end $$;
reset role;
rollback;
