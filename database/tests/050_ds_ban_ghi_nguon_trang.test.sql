-- Kiểm 050: ds_ban_ghi trả thêm nguon (khách gắn thẻ), trang (tên Trang / OA của các hội thoại) và tin_cuoi_khach.
-- Thẻ không gắn khách / không hội thoại → nguon null, trang [], tin_cuoi_khach null. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000048001', 'u48@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000048a01', 'h-048', 'H48');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000048a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000048a01' and ma = 'marketing';
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000048001', '30000000-0000-0000-0000-000000048a01', '00000000-0000-0000-0000-000000048001', '48-01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000048001', pg_temp.v('ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000048a01', '30000000-0000-0000-0000-000000048a01', pg_temp.v('ct'), 'facebook', '484801', 'Bep Trang 48', pg_temp.v('mkt'));

select pg_temp.la('00000000-0000-0000-0000-000000048001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Lan — 0901234567"}'));
  insert into t values ('b', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Việc nội bộ"}'));
end $$;
reset role;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, nguon)
values ('80000000-0000-0000-0000-000000048d01', '30000000-0000-0000-0000-000000048a01', pg_temp.v('ct'), 'Lan', '0901234567', 'facebook');
update public.ban_ghi set doi_tac_id = '80000000-0000-0000-0000-000000048d01' where id = pg_temp.v('a');
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id, tin_cuoi_khach, tin_cuoi_luc, doc_luc)
values ('90000000-0000-0000-0000-000000048e01', '30000000-0000-0000-0000-000000048a01', pg_temp.v('ct'), '70000000-0000-0000-0000-000000048a01',
        '80000000-0000-0000-0000-000000048d01', pg_temp.v('a'), now() - interval '10 minutes', now() - interval '5 minutes', now() - interval '1 hour');

select pg_temp.la('00000000-0000-0000-0000-000000048001');
do $$ declare r jsonb; a jsonb; b jsonb; begin
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'));
  select x into a from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('a');
  select x into b from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('b');
  assert a ->> 'nguon' = 'facebook', 'A nguồn facebook, được ' || coalesce(a ->> 'nguon', 'null');
  assert a -> 'trang' = '["Bep Trang 48"]'::jsonb, 'A phải mang tên Trang: ' || (a -> 'trang')::text;
  assert (a ->> 'tin_cuoi_khach') is not null, 'A có lần khách nhắn cuối';
  assert (a ->> 'tin_chua_doc')::int = 0, 'A chưa có tin nào sau lúc đọc';
  assert b ->> 'nguon' is null and b -> 'trang' = '[]'::jsonb and (b ->> 'tin_cuoi_khach') is null, 'B tạo tay: không nguồn, không Trang';
end $$;
reset role;

rollback;
