-- Kiểm 255: ds_viec_nhom — mọi việc của thẻ (không chỉ phát sinh), bỏ việc khác bộ khi thẻ sang Deal, thẻ người ngoài không thấy;
--   nhac_viec_phat_sinh nhắc được việc thường (báo 'nhắc việc «…»', chặn nhắc lại trong 10 phút). QUYỀN: anon không gọi. ROLLBACK.
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1 phụ trách thẻ · NV4 người ngoài thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002550' || x)::uuid, 'u255' || x || '@t.local' from unnest(array['01','02','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000255a01', 'h-255', 'H255');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000255c01', '30000000-0000-0000-0000-000000255a01', 'ct255', 'Công ty 255');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000255c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000255a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002550' || x)::uuid, '30000000-0000-0000-0000-000000255a01', ('00000000-0000-0000-0000-0000002550' || x)::uuid, 'NV 255-' || x, '2024-01-01'
from unnest(array['01','02','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000255001', '10000000-0000-0000-0000-000000255c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000255002', '10000000-0000-0000-0000-000000255c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000255005', '10000000-0000-0000-0000-000000255c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000255a01', '20000000-0000-0000-0000-000000255001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
create function pg_temp.viec(the text, k text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v(the))) x where (x ->> 'id')::uuid = pg_temp.v(k) $$;
grant execute on function pg_temp.viec(text, text) to authenticated;
-- danh sách giai đoạn của pipeline mặc định để gửi luu_pipeline; p_co = { thu_tu: cờ thêm vào giai đoạn đó }
create function pg_temp.ds_buoc(p_co jsonb) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai) || coalesce(p_co -> thu_tu::text, '{}') order by thu_tu)
  from public.module_buoc where pipeline_id = pg_temp.v('pl') and dang_hoat_dong $$;
grant execute on function pg_temp.ds_buoc(jsonb) to authenticated;
-- hạn của thẻ dạng chữ 'ngày giờ' ('-' = trống) để so gọn
create function pg_temp.han(k text) returns text language sql security definer as $$
  select coalesce(han_chot::text, '-') || ' ' || coalesce(to_char(han_gio, 'HH24:MI'), '-') from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.han(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000255c01'), ('qt', '20000000-0000-0000-0000-000000255001'),
  ('nv1', '20000000-0000-0000-0000-000000255002'), ('nv4', '20000000-0000-0000-0000-000000255005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000255a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;

do $$ begin
  assert not has_function_privilege('authenticated', 'public.viec_dung_bo(uuid, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.viec_dung_bo(uuid, text, text)', 'execute'), 'viec_dung_bo không mở';
  assert has_column_privilege('authenticated', 'public.ban_ghi_viec', 'up_bao_gia', 'select')
     and has_column_privilege('authenticated', 'public.module_viec_mau', 'up_bao_gia', 'select'), 'cột mới đọc được';
end $$;

create function pg_temp.co(k text) returns boolean language sql as $$
  select exists (select 1 from jsonb_array_elements(public.ds_viec_nhom(pg_temp.v('ct'), pg_temp.v('crm'))) x where (x ->> 'id')::uuid = pg_temp.v(k)) $$;
grant execute on function pg_temp.co(text) to authenticated;
do $$ begin
  assert not has_function_privilege('anon', 'public.ds_viec_nhom(uuid, uuid)', 'execute'), 'anon không gọi ds_viec_nhom';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000255001');
do $$ begin
  insert into t values ('bl', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead 255", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('bd', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Deal 255", "loai": "deal", "mac_dinh": true}'));
  insert into t values ('ml', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bl'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Gọi khách')));
  insert into t values ('md', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bd'), 'ma_chuan', pg_temp.ma('b_5'), 'tieu_de', 'Chốt hợp đồng')));
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 255', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t select 'vl', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('ml');
  insert into t values ('vt', public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Gửi catalogue', 'nguoi_lam_id', pg_temp.v('nv1'))));
  assert pg_temp.co('vl') and pg_temp.co('vt'), 'Lead: thấy việc mẫu + việc tay (không phải phát sinh)';
  assert (select x ->> 'giai_doan_viec' from jsonb_array_elements(public.ds_viec_nhom(pg_temp.v('ct'), pg_temp.v('crm'))) x where (x ->> 'id')::uuid = pg_temp.v('vt'))
     = (select ten from public.module_buoc where id = pg_temp.v('b_1')), 'giai đoạn của việc';
  -- nhắc việc thường: báo người làm, chặn nhắc lại ngay
  assert public.nhac_viec_phat_sinh(pg_temp.v('vt')) = 1, 'nhắc việc thường';
  assert public.nhac_viec_phat_sinh(pg_temp.v('vt')) = 0, 'nhắc lại trong 10 phút không gửi';
end $$;

-- người ngoài thẻ không thấy
select pg_temp.la('00000000-0000-0000-0000-000000255005');
do $$ begin assert not pg_temp.co('vt'), 'người ngoài thẻ không thấy việc'; end $$;

-- NV1 chuyển thẻ sang Deal: việc Lead ẩn, việc Deal hiện
select pg_temp.la('00000000-0000-0000-0000-000000255002');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_5'));
  insert into t select 'vd', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('md');
  assert not pg_temp.co('vl') and not pg_temp.co('vt'), 'Deal: việc Lead không hiện';
  assert pg_temp.co('vd'), 'Deal: việc Deal hiện';
end $$;

reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and noi_dung like '% nhắc việc «Gửi catalogue»%'), 'câu báo nhắc việc';
end $$;

rollback;
