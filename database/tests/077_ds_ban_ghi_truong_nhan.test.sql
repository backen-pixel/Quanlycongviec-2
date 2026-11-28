-- Kiểm 077: ds_ban_ghi trả truong (giá trị trường) và nhan ({id, ten, mau} theo thứ tự nhãn); thẻ không có → {} và []. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000077001', 'u77@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000077a01', 'h-077', 'H77');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000077c01', '30000000-0000-0000-0000-000000077a01', 'ct77', 'Công ty 77');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000077001', '30000000-0000-0000-0000-000000077a01', '00000000-0000-0000-0000-000000077001', '77-01', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000077a01', '20000000-0000-0000-0000-000000077001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000077001', '10000000-0000-0000-0000-000000077c01', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000077a01' and ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000077001');
do $$ declare f text; r jsonb; a jsonb; b jsonb; begin
  perform public.luu_module_truong(pg_temp.v('crm'), '[{"ten": "Người giới thiệu", "kieu": "chu"}]');
  perform public.luu_module_nhan(pg_temp.v('crm'), '[{"ten": "VIP", "mau": "do"}, {"ten": "Gọi lại", "mau": "vang"}]');
  f := (select id::text from public.module_truong where module_id = pg_temp.v('crm'));
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000077c01', pg_temp.v('crm'),
    jsonb_build_object('tieu_de', 'Có', 'truong', jsonb_build_object(f, 'Anh Tư'))));
  insert into t values ('b', public.tao_ban_ghi('10000000-0000-0000-0000-000000077c01', pg_temp.v('crm'), '{"tieu_de": "Không"}'));
  perform public.dat_nhan_ban_ghi(pg_temp.v('a'), array(select id from public.module_nhan where module_id = pg_temp.v('crm')));

  r := public.ds_ban_ghi('10000000-0000-0000-0000-000000077c01', pg_temp.v('crm'));
  select x into a from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('a');
  select x into b from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('b');
  assert a -> 'truong' ->> f = 'Anh Tư', 'A có trường, được ' || a::text;
  assert (select array_agg(x ->> 'ten' || ':' || (x ->> 'mau')) from jsonb_array_elements(a -> 'nhan') x) = array['VIP:do', 'Gọi lại:vang'], 'A có 2 nhãn theo thứ tự';
  assert b -> 'truong' = '{}'::jsonb and b -> 'nhan' = '[]'::jsonb, 'B trống';
  assert a ? 'khach_ten' and a ? 'nguon', 'giữ khoá cũ của 055';
end $$;
reset role;
rollback;
