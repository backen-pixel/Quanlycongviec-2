-- Kiểm 080: ghim thẻ theo từng người — ds_ban_ghi trả ghim, thẻ ghim lên đầu; người khác không thấy ghim; không xem được thẻ thì không ghim được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- A: quản trị công ty (thấy mọi thẻ); B: nhân viên (crm.xem phạm vi tham gia → chỉ thẻ mình phụ trách)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000080001', 'a080@t.local'), ('00000000-0000-0000-0000-000000080002', 'b080@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000080a01', 'h-080', 'H080');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000080c01', '30000000-0000-0000-0000-000000080a01', 'ct080', 'Công ty 080');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000080c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000080a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000080001', '30000000-0000-0000-0000-000000080a01', '00000000-0000-0000-0000-000000080001', 'A080', '2024-01-01'),
  ('20000000-0000-0000-0000-000000080002', '30000000-0000-0000-0000-000000080a01', '00000000-0000-0000-0000-000000080002', 'B080', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000080001', '10000000-0000-0000-0000-000000080c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000080002', '10000000-0000-0000-0000-000000080c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000080c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000080a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- A tạo ba thẻ; thẻ y giao B
select pg_temp.la('00000000-0000-0000-0000-000000080001');
do $$ begin
  insert into t values ('x', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "X"}'));
  insert into t values ('y', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Y", "phu_trach_id": "20000000-0000-0000-0000-000000080002"}'));
  insert into t values ('z', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Z"}'));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000080001');
do $$ declare r jsonb; begin
  perform public.ghim_ban_ghi(pg_temp.v('x'), true);
  perform public.ghim_ban_ghi(pg_temp.v('z'), true);
  perform public.ghim_ban_ghi(pg_temp.v('z'), true);   -- ghim lại không lỗi
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'));
  assert jsonb_array_length(r) = 3, 'A thấy 3 thẻ';
  assert (r -> 0 ->> 'ghim')::boolean and (r -> 1 ->> 'ghim')::boolean and not (r -> 2 ->> 'ghim')::boolean, 'hai thẻ ghim lên đầu: ' || r::text;
  assert (r -> 2 ->> 'id')::uuid = pg_temp.v('y'), 'thẻ không ghim ở cuối';
  perform public.ghim_ban_ghi(pg_temp.v('x'), false);
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'));
  assert (r -> 0 ->> 'id')::uuid = pg_temp.v('z') and (select count(*) from jsonb_array_elements(r) e where (e ->> 'ghim')::boolean) = 1, 'bỏ ghim x';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000080002');
do $$ declare r jsonb; begin
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'));
  assert jsonb_array_length(r) = 1 and not (r -> 0 ->> 'ghim')::boolean, 'B chỉ thấy y, không thấy ghim của A';
  assert not exists (select 1 from public.ban_ghi_ghim), 'B không đọc được dòng ghim của A';
  perform public.ghim_ban_ghi(pg_temp.v('y'), true);
  assert (public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm')) -> 0 ->> 'ghim')::boolean, 'B ghim y';
  begin
    perform public.ghim_ban_ghi(pg_temp.v('z'), true);
    assert false, 'B ghim thẻ không xem được phải lỗi';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

do $$ begin
  assert (select count(*) from public.ban_ghi_ghim where ban_ghi_id in (pg_temp.v('x'), pg_temp.v('y'), pg_temp.v('z'))) = 2, 'còn ghim z của A và y của B';
end $$;
rollback;
