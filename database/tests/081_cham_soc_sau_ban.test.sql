-- Kiểm 081: chăm sóc sau bán — ds_cham_soc chỉ thẻ ở Khách (không cột huỷ), tính ngày không hoạt động; đánh dấu chăm sóc ghi người / ghi chú và làm mới hoạt động; ngưỡng chỉ quản trị HST đổi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- A: quản trị công ty (thấy mọi thẻ); B: nhân viên (crm.xem phạm vi tham gia → chỉ thẻ mình phụ trách)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000081001', 'a081@t.local'), ('00000000-0000-0000-0000-000000081002', 'b081@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000081a01', 'h-081', 'H081');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000081c01', '30000000-0000-0000-0000-000000081a01', 'ct081', 'Công ty 081');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000081c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000081a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000081001', '30000000-0000-0000-0000-000000081a01', '00000000-0000-0000-0000-000000081001', 'A081', '2024-01-01'),
  ('20000000-0000-0000-0000-000000081002', '30000000-0000-0000-0000-000000081a01', '00000000-0000-0000-0000-000000081002', 'B081', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000081001', '10000000-0000-0000-0000-000000081c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000081002', '10000000-0000-0000-0000-000000081c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000081c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000081a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- A tạo ba thẻ; thẻ y giao B
select pg_temp.la('00000000-0000-0000-0000-000000081001');
do $$ begin
  insert into t values ('x', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "X"}'));
  insert into t values ('y', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Y", "phu_trach_id": "20000000-0000-0000-0000-000000081002"}'));
  insert into t values ('z', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Z"}'));
end $$;
reset role;

insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000081a01', '20000000-0000-0000-0000-000000081001');

-- x, y chốt (→ Khách mới, b_8); z còn ở Lead. Đẩy lùi mọi mốc của y về 40 ngày trước.
select pg_temp.la('00000000-0000-0000-0000-000000081001');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('x'), pg_temp.v('b_6'));
  perform public.chuyen_buoc(pg_temp.v('y'), pg_temp.v('b_6'));
end $$;
reset role;
update public.ban_ghi set cap_nhat_luc = now() - interval '40 days', chuyen_khach_luc = now() - interval '40 days' where id = pg_temp.v('y');

select pg_temp.la('00000000-0000-0000-0000-000000081001');
do $$ declare r jsonb; y jsonb; begin
  r := public.ds_cham_soc(pg_temp.v('ct'), pg_temp.v('crm'));
  assert (r ->> 'nguong')::int = 30, 'ngưỡng mặc định 30';
  assert jsonb_array_length(r -> 'ds') = 2, 'chỉ hai thẻ ở Khách, được ' || (r -> 'ds')::text;
  y := r -> 'ds' -> 0;
  assert (y ->> 'id')::uuid = pg_temp.v('y') and (y ->> 'so_ngay')::int = 40 and y -> 'cham_soc' = 'null'::jsonb, 'y lâu nhất lên đầu, 40 ngày, chưa chăm sóc: ' || y::text;
  assert y ->> 'buoc' = 'Khách mới' and y ->> 'phu_trach' = 'B081', 'có tên cột, người phụ trách';

  perform public.danh_dau_cham_soc(pg_temp.v('y'), '  Gọi hỏi thăm, khách hài lòng  ');
  y := (select e from jsonb_array_elements(public.ds_cham_soc(pg_temp.v('ct'), pg_temp.v('crm')) -> 'ds') e where (e ->> 'id')::uuid = pg_temp.v('y'));
  assert (y ->> 'so_ngay')::int = 0, 'chăm sóc là hoạt động → 0 ngày';
  assert y -> 'cham_soc' ->> 'nguoi' = 'A081' and y -> 'cham_soc' ->> 'ghi_chu' = 'Gọi hỏi thăm, khách hài lòng', 'ghi người + ghi chú đã cắt khoảng trắng';

  perform public.dat_cham_soc_ngay(pg_temp.v('crm'), 14);
  assert (public.ds_cham_soc(pg_temp.v('ct'), pg_temp.v('crm')) ->> 'nguong')::int = 14, 'đổi ngưỡng';
  begin perform public.dat_cham_soc_ngay(pg_temp.v('crm'), 0); assert false, 'ngưỡng 0 phải lỗi'; exception when raise_exception then null; end;
end $$;
reset role;

-- B: chỉ thấy y; đánh dấu được thẻ mình thấy, không được thẻ khác; không đổi được ngưỡng
select pg_temp.la('00000000-0000-0000-0000-000000081002');
do $$ declare r jsonb; begin
  r := public.ds_cham_soc(pg_temp.v('ct'), pg_temp.v('crm'));
  assert jsonb_array_length(r -> 'ds') = 1 and (r -> 'ds' -> 0 ->> 'id')::uuid = pg_temp.v('y'), 'B chỉ thấy y';
  perform public.danh_dau_cham_soc(pg_temp.v('y'));
  assert (select count(*) from public.ban_ghi_cham_soc where ban_ghi_id = pg_temp.v('y')) = 2, 'B đọc được lịch sử chăm sóc y (2 lần)';
  begin perform public.danh_dau_cham_soc(pg_temp.v('x')); assert false, 'B chăm sóc x phải lỗi'; exception when insufficient_privilege then null; end;
  begin perform public.dat_cham_soc_ngay(pg_temp.v('crm'), 7); assert false, 'B đổi ngưỡng phải lỗi'; exception when assert_failure then raise; when others then null; end;
end $$;
reset role;

do $$ begin
  assert (select cham_soc_ngay from public.module where id = pg_temp.v('crm')) = 14, 'ngưỡng giữ 14';
  assert exists (select 1 from public.ban_ghi_cham_soc where ban_ghi_id = pg_temp.v('y') and nguoi_id = '20000000-0000-0000-0000-000000081002' and ghi_chu is null), 'ghi chú trống lưu null';
end $$;
rollback;
