-- Kiểm 055: ds_ban_ghi trả khach_ten / khach_sdt / dia_chi của khách gắn thẻ; thẻ không gắn khách → null. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000055001', 'u55@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000055a01', 'h-055', 'H55');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000055a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000055a01' and ma = 'marketing';
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000055001', '30000000-0000-0000-0000-000000055a01', '00000000-0000-0000-0000-000000055001', '55-01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000055001', pg_temp.v('ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000055a01', '30000000-0000-0000-0000-000000055a01', pg_temp.v('ct'), 'facebook', '555501', 'Bep Trang 55', pg_temp.v('mkt'));

select pg_temp.la('00000000-0000-0000-0000-000000055001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Lan — 0901234567"}'));
  insert into t values ('b', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Việc nội bộ"}'));
end $$;
reset role;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, dia_chi, nguon) values
  ('60000000-0000-0000-0000-000000055d01', '30000000-0000-0000-0000-000000055a01', pg_temp.v('ct'), 'Lan', '0901234567', 'Ninh Kiều, Cần Thơ', 'facebook');
update public.ban_ghi set doi_tac_id = '60000000-0000-0000-0000-000000055d01' where id = pg_temp.v('a');

select pg_temp.la('00000000-0000-0000-0000-000000055001');
do $$ declare r jsonb; a jsonb; b jsonb; begin
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'));
  select x into a from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('a');
  select x into b from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('b');
  assert a ->> 'khach_ten' = 'Lan' and a ->> 'khach_sdt' = '0901234567' and a ->> 'dia_chi' = 'Ninh Kiều, Cần Thơ', 'A đủ thông tin khách, được ' || a::text;
  assert a ->> 'nguon' = 'facebook', 'A giữ nguồn';
  assert b -> 'khach_ten' = 'null'::jsonb and b -> 'dia_chi' = 'null'::jsonb, 'B không gắn khách → null';
end $$;
reset role;
rollback;
