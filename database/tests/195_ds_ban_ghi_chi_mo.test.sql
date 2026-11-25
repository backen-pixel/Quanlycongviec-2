-- Kiểm 195: ds_ban_ghi p_chi_mo — bỏ thẻ đã kết thúc trước tháng này (trừ pipeline Khách), đếm so_an theo phạm vi xem;
--   mặc định vẫn trả mảng mọi thẻ; mỗi thẻ có vao_buoc_luc. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- A: quản trị công ty (thấy mọi thẻ); B: nhân viên (crm.xem phạm vi tham gia → chỉ thẻ mình phụ trách)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000195001', 'a195@t.local'), ('00000000-0000-0000-0000-000000195002', 'b195@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000195a01', 'h-195', 'H195');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000195c01', '30000000-0000-0000-0000-000000195a01', 'ct195', 'Công ty 195');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000195c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000195a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000195001', '30000000-0000-0000-0000-000000195a01', '00000000-0000-0000-0000-000000195001', 'A195', '2024-01-01'),
  ('20000000-0000-0000-0000-000000195002', '30000000-0000-0000-0000-000000195a01', '00000000-0000-0000-0000-000000195002', 'B195', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000195001', '10000000-0000-0000-0000-000000195c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000195002', '10000000-0000-0000-0000-000000195c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000195c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000195a01' and ma = 'crm';

-- A tạo bốn thẻ: x mở; y (giao B) thua tháng trước; w thua hôm nay; z ở pipeline Khách, kết thúc từ lâu
select pg_temp.la('00000000-0000-0000-0000-000000195001');
do $$ begin
  insert into t values ('x', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "X"}'));
  insert into t values ('y', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Y", "phu_trach_id": "20000000-0000-0000-0000-000000195002"}'));
  insert into t values ('w', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "W"}'));
  insert into t values ('z', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Z"}'));
end $$;
reset role;

insert into t select 'huy', id from public.module_buoc where module_id = pg_temp.v('crm') and loai = 'huy' order by thu_tu limit 1;
insert into t select 'khach', id from public.module_buoc where module_id = pg_temp.v('crm') and nhom = 'khach' order by thu_tu limit 1;
update public.ban_ghi set buoc_id = pg_temp.v('huy') where id in (pg_temp.v('y'), pg_temp.v('w'));
update public.ban_ghi set buoc_id = pg_temp.v('khach') where id = pg_temp.v('z');
update public.ban_ghi set ket_thuc_luc = now() - interval '40 days' where id in (pg_temp.v('y'), pg_temp.v('z'));
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('w');

select pg_temp.la('00000000-0000-0000-0000-000000195001');
do $$ declare r jsonb; m jsonb; begin
  r := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'));
  assert jsonb_typeof(r) = 'array' and jsonb_array_length(r) = 4, 'mặc định: mảng đủ 4 thẻ: ' || r::text;
  assert (select (e ->> 'vao_buoc_luc')::timestamptz = (e ->> 'tao_luc')::timestamptz from jsonb_array_elements(r) e where (e ->> 'id')::uuid = pg_temp.v('x')),
    'x chưa đổi giai đoạn: vao_buoc_luc = tao_luc';
  m := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), true);
  assert (m ->> 'so_an')::int = 1, 'A: ẩn 1 thẻ (y): ' || m::text;
  assert (select array_agg((e ->> 'id')::uuid order by e ->> 'tieu_de') from jsonb_array_elements(m -> 'ds') e)
    = array[pg_temp.v('w'), pg_temp.v('x'), pg_temp.v('z')], 'A chỉ mở: w (kết thúc tháng này), x (mở), z (Khách): ' || m::text;
end $$;
reset role;

-- B chỉ thấy y (thẻ mình phụ trách): ds rỗng, so_an = 1; không đếm thẻ của A. Hàm phụ không gọi thẳng được.
select pg_temp.la('00000000-0000-0000-0000-000000195002');
do $$ declare m jsonb; begin
  m := public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), true);
  assert jsonb_array_length(m -> 'ds') = 0 and (m ->> 'so_an')::int = 1, 'B: ds rỗng, ẩn 1: ' || m::text;
  begin
    perform public.giu_khi_chi_mo(b, now()) from public.ban_ghi b limit 1;
    assert false, 'authenticated không gọi thẳng hàm phụ';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
