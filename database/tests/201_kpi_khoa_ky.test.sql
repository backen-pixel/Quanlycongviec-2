-- Kiểm 201: khoá kỳ KPI — chỉ quản lý công ty khoá / mở được; tháng khoá không nhận điểm mới (thẻ vẫn tạo / sửa được),
-- Tính lại bị chặn và sổ giữ nguyên; mở khoá thì Tính lại như cũ; người HST khác không đọc được trạng thái. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002010' || x)::uuid, 'u201' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000201a01', 'h-201', 'H201'), ('30000000-0000-0000-0000-000000201a02', 'h-201b', 'H201b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000201c01', '30000000-0000-0000-0000-000000201a01', 'ct201', 'Công ty 201');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000201c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000201a01' and k.ma = 'kinh_doanh' on conflict do nothing;
-- QT = quản lý công ty · NV = nhân viên · NB = người HST khác
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000201001', '30000000-0000-0000-0000-000000201a01', '00000000-0000-0000-0000-000000201001', 'Quản lý 201', '2024-01-01'),
  ('20000000-0000-0000-0000-000000201002', '30000000-0000-0000-0000-000000201a01', '00000000-0000-0000-0000-000000201002', 'NV 201', '2024-01-01'),
  ('20000000-0000-0000-0000-000000201003', '30000000-0000-0000-0000-000000201a02', '00000000-0000-0000-0000-000000201003', 'Người khác', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000201001', '10000000-0000-0000-0000-000000201c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000201002', '10000000-0000-0000-0000-000000201c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000201a01', '20000000-0000-0000-0000-000000201001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000201a01' and ma = 'crm';
create function pg_temp.thang() returns date language sql as $$ select date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.thang() to authenticated;
create function pg_temp.so_dong() returns int language sql security definer as $$
  select count(*)::int from public.kpi_so_diem where cong_ty_id = '10000000-0000-0000-0000-000000201c01' $$;
grant execute on function pg_temp.so_dong() to authenticated;

-- ── QT đặt quy tắc (thẻ mới +1) và tạo thẻ A → 1 dòng ──
select pg_temp.la('00000000-0000-0000-0000-000000201001');
do $$ begin
  perform public.luu_kpi_quy_tac(pg_temp.v('crm'), '[{"su_kien": "the_moi", "diem": 1}]');
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'),
    '{"tieu_de": "Thẻ A", "phu_trach_id": "20000000-0000-0000-0000-000000201002"}'));
  assert pg_temp.so_dong() = 1, 'thẻ A: 1 dòng';
  assert public.kpi_trang_thai_khoa('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang()) ->> 'khoa' = 'false', 'chưa khoá';
end $$;
reset role;

-- ── NV không khoá được ──
select pg_temp.la('00000000-0000-0000-0000-000000201002');
do $$ begin
  begin perform public.kpi_khoa_thang('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang(), true); raise exception 'LỖI: NV khoá được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── QT khoá tháng này: thẻ B vẫn tạo được nhưng không ghi điểm; Tính lại bị chặn, sổ giữ nguyên ──
select pg_temp.la('00000000-0000-0000-0000-000000201001');
do $$ declare r jsonb; begin
  perform public.kpi_khoa_thang('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang() + 9, true);   -- ngày bất kỳ trong tháng
  perform public.kpi_khoa_thang('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang(), true);       -- khoá lại: không lỗi
  r := public.kpi_trang_thai_khoa('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang() + 3);
  assert r ->> 'khoa' = 'true' and r ->> 'khoa_boi' = 'Quản lý 201', 'đã khoá bởi QT — ' || r;
  insert into t values ('b', public.tao_ban_ghi('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'),
    '{"tieu_de": "Thẻ B", "phu_trach_id": "20000000-0000-0000-0000-000000201002"}'));
  assert pg_temp.v('b') is not null and pg_temp.so_dong() = 1, 'thẻ B tạo được, không thêm điểm';
  begin perform public.tinh_lai_kpi('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang()); raise exception 'LỖI: tính lại tháng khoá';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; assert sqlerrm like '%đã khoá%', sqlerrm; end;
  assert pg_temp.so_dong() = 1, 'sổ giữ nguyên';
  -- tháng khác vẫn tính lại được
  perform public.tinh_lai_kpi('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), (pg_temp.thang() - interval '1 month')::date);
end $$;
reset role;

-- ── NV đọc được trạng thái; NB thì không ──
select pg_temp.la('00000000-0000-0000-0000-000000201002');
do $$ begin
  assert public.kpi_trang_thai_khoa('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang()) ->> 'khoa' = 'true', 'NV thấy đã khoá';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000201003');
do $$ begin
  begin perform public.kpi_trang_thai_khoa('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang()); raise exception 'LỖI: NB đọc được';
  exception when insufficient_privilege then null; end;
  begin perform public.kpi_khoa_thang('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang(), false); raise exception 'LỖI: NB mở khoá được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── QT mở khoá → Tính lại đọc lại nhật ký: A + B = 2 dòng ──
select pg_temp.la('00000000-0000-0000-0000-000000201001');
do $$ begin
  perform public.kpi_khoa_thang('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang(), false);
  assert public.kpi_trang_thai_khoa('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang()) ->> 'khoa' = 'false', 'đã mở';
  assert public.tinh_lai_kpi('10000000-0000-0000-0000-000000201c01', pg_temp.v('crm'), pg_temp.thang()) = 2, 'tính lại: 2 dòng';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.kpi_khoa_thang(uuid, uuid, date, boolean)', 'execute'), 'anon không khoá được';
  assert not has_function_privilege('authenticated', 'public.kpi_so_diem_chan_khoa()', 'execute'), 'hàm trigger không gọi thẳng';
end $$;
rollback;
