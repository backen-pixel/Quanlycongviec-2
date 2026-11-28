-- Kiểm 253: cờ up_bao_gia (mẫu → việc sinh ra, việc tay lưu / tắt), ẩn việc khác bộ: thẻ Lead sang Deal thì việc Lead (sinh từ mẫu và việc tay
--   gắn giai đoạn Lead) không còn ở ds_viec_ban_ghi / viec_cua_toi, việc Deal hiện; việc không bị xoá. QUYỀN: viec_dung_bo đóng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1 phụ trách thẻ · NV4 người ngoài thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002530' || x)::uuid, 'u253' || x || '@t.local' from unnest(array['01','02','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000253a01', 'h-253', 'H253');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000253c01', '30000000-0000-0000-0000-000000253a01', 'ct253', 'Công ty 253');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000253c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000253a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002530' || x)::uuid, '30000000-0000-0000-0000-000000253a01', ('00000000-0000-0000-0000-0000002530' || x)::uuid, 'NV 253-' || x, '2024-01-01'
from unnest(array['01','02','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000253001', '10000000-0000-0000-0000-000000253c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000253002', '10000000-0000-0000-0000-000000253c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000253005', '10000000-0000-0000-0000-000000253c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000253a01', '20000000-0000-0000-0000-000000253001');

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
insert into t values ('ct', '10000000-0000-0000-0000-000000253c01'), ('qt', '20000000-0000-0000-0000-000000253001'),
  ('nv1', '20000000-0000-0000-0000-000000253002'), ('nv4', '20000000-0000-0000-0000-000000253005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000253a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;

do $$ begin
  assert not has_function_privilege('authenticated', 'public.viec_dung_bo(uuid, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.viec_dung_bo(uuid, text, text)', 'execute'), 'viec_dung_bo không mở';
  assert has_column_privilege('authenticated', 'public.ban_ghi_viec', 'up_bao_gia', 'select')
     and has_column_privilege('authenticated', 'public.module_viec_mau', 'up_bao_gia', 'select'), 'cột mới đọc được';
end $$;

-- ── QT: bộ Lead (mẫu ở b_1 bật úp báo giá) + bộ Deal (mẫu ở b_5) ──
select pg_temp.la('00000000-0000-0000-0000-000000253001');
do $$ begin
  insert into t values ('bl', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead 253", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('bd', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Deal 253", "loai": "deal", "mac_dinh": true}'));
  insert into t values ('ml', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bl'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Báo giá sơ bộ', 'up_bao_gia', true)));
  insert into t values ('md', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bd'), 'ma_chuan', pg_temp.ma('b_5'),
    'tieu_de', 'Chốt hợp đồng')));
  assert (select up_bao_gia from public.module_viec_mau where id = pg_temp.v('ml')), 'mẫu lưu up_bao_gia';
  assert (select not up_bao_gia from public.module_viec_mau where id = pg_temp.v('md')), 'mẫu mặc định tắt';
  perform public.luu_viec_mau(pg_temp.v('crm'), pg_temp.v('md'), jsonb_build_object('bo_id', pg_temp.v('bd'), 'ma_chuan', pg_temp.ma('b_5'),
    'tieu_de', 'Chốt hợp đồng', 'up_bao_gia', true));
  assert (select up_bao_gia from public.module_viec_mau where id = pg_temp.v('md')), 'sửa mẫu bật cờ';
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 253', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t select 'vl', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('ml');
  assert pg_temp.v('vl') is not null, 'tiền đề: thẻ Lead sinh việc từ mẫu Lead';
  assert (pg_temp.viec('c', 'vl') ->> 'up_bao_gia')::boolean, 'việc sinh từ mẫu chép up_bao_gia';
end $$;

-- ── NV1 phụ trách: việc tay bật / tắt cờ; sang Deal thì việc Lead ẩn ──
select pg_temp.la('00000000-0000-0000-0000-000000253002');
do $$ begin
  insert into t values ('vt', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Gửi báo giá", "up_bao_gia": true}'));
  assert (pg_temp.viec('c', 'vt') ->> 'up_bao_gia')::boolean, 'việc tay lưu up_bao_gia';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"tieu_de": "Gửi báo giá"}');
  assert (pg_temp.viec('c', 'vt') ->> 'up_bao_gia')::boolean, 'không gửi cờ → giữ';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"up_bao_gia": false}');
  assert not (pg_temp.viec('c', 'vt') ->> 'up_bao_gia')::boolean, 'tắt cờ';
  assert exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x where (x ->> 'id')::uuid = pg_temp.v('vl')), 'Lead: việc Lead ở Việc của tôi';

  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_5'));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c')) = pg_temp.v('b_5'), 'tiền đề: thẻ đã sang Deal';
  insert into t select 'vd', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('md');
  assert pg_temp.viec('c', 'vd') is not null and (pg_temp.viec('c', 'vd') ->> 'up_bao_gia')::boolean, 'Deal: việc Deal hiện, mang cờ';
  assert pg_temp.viec('c', 'vl') is null, 'Deal: việc Lead (từ mẫu) không hiện';
  assert pg_temp.viec('c', 'vt') is null, 'Deal: việc tay làm lúc còn Lead không hiện';
  assert not exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x where (x ->> 'id')::uuid = pg_temp.v('vl')), 'Deal: việc Lead rời Việc của tôi';
  assert exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x where (x ->> 'id')::uuid = pg_temp.v('vd')), 'Deal: việc Deal ở Việc của tôi';
  -- việc tay tạo lúc đã là Deal thì hiện
  insert into t values ('vt2', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Gọi lại khách"}'));
  assert pg_temp.viec('c', 'vt2') is not null, 'Deal: việc tay mới hiện';
end $$;

reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi_viec where id in (pg_temp.v('vl'), pg_temp.v('vt'))) = 2, 'việc Lead không bị xoá';
  assert public.viec_dung_bo(pg_temp.v('c'), null, null) and public.viec_dung_bo(pg_temp.v('c'), pg_temp.ma('b_1'), 'tay'), 'không mã / phát sinh luôn hiện';
  assert not public.viec_dung_bo(pg_temp.v('c'), pg_temp.ma('b_1'), null) and public.viec_dung_bo(pg_temp.v('c'), pg_temp.ma('b_8'), null), 'Deal: Lead ẩn, Khách (chung bộ Deal) hiện';
end $$;

rollback;
