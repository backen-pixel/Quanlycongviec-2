-- Kiểm 046: ds_ban_ghi trả kenh (mọi kênh của các hội thoại gắn thẻ) + tin_chua_doc (tin khách sau lần đọc cuối, cộng các hội thoại);
-- thẻ không có hội thoại → [] và 0; đọc xong → 0. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000046001', 'u46@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000046a01', 'h-046', 'H46');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000046a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000046a01' and ma = 'marketing';
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000046001', '30000000-0000-0000-0000-000000046a01', '00000000-0000-0000-0000-000000046001', '46-01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000046001', pg_temp.v('ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000046a01', '30000000-0000-0000-0000-000000046a01', pg_temp.v('ct'), 'facebook', '464601', 'Trang 46', pg_temp.v('mkt')),
  ('70000000-0000-0000-0000-000000046a02', '30000000-0000-0000-0000-000000046a01', pg_temp.v('ct'), 'zalo', '464602', 'OA 46', pg_temp.v('mkt'));

-- Hai thẻ: A là lead (có hội thoại), B tạo tay (không hội thoại)
select pg_temp.la('00000000-0000-0000-0000-000000046001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Lan — 0901234567"}'));
  insert into t values ('b', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'), '{"tieu_de": "Việc nội bộ"}'));
end $$;
reset role;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt)
values ('80000000-0000-0000-0000-000000046d01', '30000000-0000-0000-0000-000000046a01', pg_temp.v('ct'), 'Lan', '0901234567');
-- Facebook: đọc lúc -1 giờ; sau đó khách gửi 2 tin (+1 tin trước lúc đọc, +1 tin mình gửi ra — không tính)
-- Zalo: chưa đọc lần nào; khách gửi 1 tin
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id, tin_cuoi_khach, tin_cuoi_luc, doc_luc) values
  ('90000000-0000-0000-0000-000000046e01', '30000000-0000-0000-0000-000000046a01', pg_temp.v('ct'), '70000000-0000-0000-0000-000000046a01',
   '80000000-0000-0000-0000-000000046d01', pg_temp.v('a'), now() - interval '10 minutes', now() - interval '5 minutes', now() - interval '1 hour'),
  ('90000000-0000-0000-0000-000000046e02', '30000000-0000-0000-0000-000000046a01', pg_temp.v('ct'), '70000000-0000-0000-0000-000000046a02',
   '80000000-0000-0000-0000-000000046d01', pg_temp.v('a'), now() - interval '1 minute', now() - interval '1 minute', null);
insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc) values
  ('90000000-0000-0000-0000-000000046e01', pg_temp.v('a'), 'vao', 'f1', 'Chào shop', now() - interval '2 hours'),
  ('90000000-0000-0000-0000-000000046e01', pg_temp.v('a'), 'vao', 'f2', 'Báo giá giúp em', now() - interval '30 minutes'),
  ('90000000-0000-0000-0000-000000046e01', pg_temp.v('a'), 'vao', 'f3', 'SĐT em 0901234567', now() - interval '10 minutes'),
  ('90000000-0000-0000-0000-000000046e01', pg_temp.v('a'), 'ra', 'f4', 'Dạ em gửi ạ', now() - interval '5 minutes'),
  ('90000000-0000-0000-0000-000000046e02', pg_temp.v('a'), 'vao', 'z1', 'Alo', now() - interval '1 minute');

select pg_temp.la('00000000-0000-0000-0000-000000046001');
do $$ declare r jsonb; a jsonb; b jsonb; begin
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'));
  select x into a from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('a');
  select x into b from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('b');
  assert (select jsonb_agg(e order by e) from jsonb_array_elements_text(a -> 'kenh') e) = '["facebook", "zalo"]', 'A có 2 kênh: ' || (a -> 'kenh')::text;
  assert (a ->> 'tin_chua_doc')::int = 3, 'A chưa đọc 2 (FB) + 1 (Zalo), được ' || (a ->> 'tin_chua_doc');
  assert b -> 'kenh' = '[]'::jsonb and (b ->> 'tin_chua_doc')::int = 0, 'B không hội thoại';
end $$;
reset role;

-- Đọc cả hai hội thoại → 0
update public.kh_hoi_thoai set doc_luc = now() where ban_ghi_id = pg_temp.v('a');
select pg_temp.la('00000000-0000-0000-0000-000000046001');
do $$ declare a jsonb; begin
  select x into a from jsonb_array_elements(public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('mkt'))) x where (x ->> 'id')::uuid = pg_temp.v('a');
  assert (a ->> 'tin_chua_doc')::int = 0, 'đọc rồi → 0';
  assert jsonb_array_length(a -> 'kenh') = 2, 'vẫn giữ kênh';
end $$;
reset role;

rollback;
