-- Kiểm 051: tong_quan_module trả theo_trang — số lead 30 ngày theo tên Trang / OA của hội thoại gắn thẻ;
-- thẻ không có hội thoại không vào khối này. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000049001', 'u48@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000049a01', 'h-049', 'H48');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000049a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000049a01' and ma = 'marketing';
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000049001', '30000000-0000-0000-0000-000000049a01', '00000000-0000-0000-0000-000000049001', '48-01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000049001', pg_temp.v('ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000049a01', '30000000-0000-0000-0000-000000049a01', pg_temp.v('ct'), 'facebook', '494901', 'Bep Trang 49', pg_temp.v('mkt'));

select pg_temp.la('00000000-0000-0000-0000-000000049001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Lan — 0901234567"}'));
  insert into t values ('b', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Việc nội bộ"}'));
end $$;
reset role;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, nguon)
values ('80000000-0000-0000-0000-000000049d01', '30000000-0000-0000-0000-000000049a01', pg_temp.v('ct'), 'Lan', '0901234567', 'facebook');
update public.ban_ghi set doi_tac_id = '80000000-0000-0000-0000-000000049d01' where id = pg_temp.v('a');
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id, tin_cuoi_khach, tin_cuoi_luc, doc_luc)
values ('90000000-0000-0000-0000-000000049e01', '30000000-0000-0000-0000-000000049a01', pg_temp.v('ct'), '70000000-0000-0000-0000-000000049a01',
        '80000000-0000-0000-0000-000000049d01', pg_temp.v('a'), now() - interval '10 minutes', now() - interval '5 minutes', now() - interval '1 hour');

select pg_temp.la('00000000-0000-0000-0000-000000049001');
do $$ declare kq jsonb; t jsonb; begin
  kq := public.tong_quan_module(pg_temp.v('ct'), pg_temp.v('mkt'));
  assert jsonb_array_length(kq -> 'theo_trang') = 1, 'đúng một Trang: ' || (kq -> 'theo_trang')::text;
  t := kq -> 'theo_trang' -> 0;
  assert t ->> 'trang' = 'Bep Trang 49', 'tên Trang sai: ' || coalesce(t ->> 'trang', 'null');
  assert (t ->> 'so')::int = 1, 'một lead từ Trang này, được ' || (t ->> 'so');
  -- thẻ B tạo tay không có hội thoại: không vào theo_trang, nhưng vẫn vào theo_nguon
  assert (select sum((x ->> 'so')::int) from jsonb_array_elements(kq -> 'theo_nguon') x) = 2, 'hai thẻ trong theo_nguon';
end $$;
reset role;

rollback;
