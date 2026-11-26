-- Kiểm 236: bộ mẫu có tên, một bộ mặc định mỗi loại; lead về chỉ sinh bộ mặc định; gắn thêm bộ khác; bộ Deal tự gắn khi sang Deal;
--   đổi mặc định; xoá bộ giữ việc đã sinh; quyền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002360' || x)::uuid, 'u236' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000236a01', 'h-236', 'H236');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000236c01', '30000000-0000-0000-0000-000000236a01', 'ct236', 'Công ty 236');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000236c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000236a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002360' || x)::uuid, '30000000-0000-0000-0000-000000236a01', ('00000000-0000-0000-0000-0000002360' || x)::uuid, 'NV 236-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000236001', '10000000-0000-0000-0000-000000236c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000236002', '10000000-0000-0000-0000-000000236c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000236003', '10000000-0000-0000-0000-000000236c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000236004', '10000000-0000-0000-0000-000000236c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000236a01', '20000000-0000-0000-0000-000000236001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000236c01'), ('qt', '20000000-0000-0000-0000-000000236001'),
  ('nv1', '20000000-0000-0000-0000-000000236002'), ('nv2', '20000000-0000-0000-0000-000000236003'), ('nv3', '20000000-0000-0000-0000-000000236004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000236a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');



-- NV1 không tạo được bộ
select pg_temp.la('00000000-0000-0000-0000-000000236002');
do $$ begin
  begin perform public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "x", "loai": "lead"}'); raise exception 'LỖI: NV1 tạo được bộ';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000236001');
do $$ begin
  -- hai bộ Lead: A (mặc định), B; một bộ Deal mặc định
  insert into t values ('ba', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead nhà phố", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('bb', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead công trình", "loai": "lead"}'));
  insert into t values ('bd', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Deal chuẩn", "loai": "deal", "mac_dinh": true}'));
  begin perform public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "x", "loai": "khac"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Loại bộ không hợp lệ', sqlerrm; end;
  insert into t values ('ma', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('ba'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'A chào khách')));
  insert into t values ('mb', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bb'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'B khảo sát công trình')));
  insert into t values ('md', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bd'), 'ma_chuan', pg_temp.ma('b_5'), 'tieu_de', 'D báo giá')));
  -- giai đoạn Deal không vào bộ Lead được
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('ba'), 'ma_chuan', pg_temp.ma('b_5'), 'tieu_de', 'x')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Giai đoạn này không thuộc bộ Lead', sqlerrm; end;

  -- lead về → chỉ bộ mặc định (A)
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C1"}'));
  assert (select array_agg(tieu_de order by tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1')) = '{"A chào khách"}', 'chỉ sinh bộ mặc định';
  assert exists (select 1 from public.ban_ghi_viec_bo where ban_ghi_id = pg_temp.v('c1') and bo_id = pg_temp.v('ba')), 'đã gắn bộ A';
  assert public.dem_viec_mau_thieu(pg_temp.v('c1')) = 0, 'không thiếu (bộ B chưa gắn)';

  -- gắn thêm bộ B → sinh việc của B; bộ Deal không gắn được khi đang ở Lead
  assert public.gan_bo_viec(pg_temp.v('c1'), pg_temp.v('bb')) = 1, 'gắn B sinh 1 việc';
  assert public.gan_bo_viec(pg_temp.v('c1'), pg_temp.v('bb')) = 0, 'gắn lại không sinh trùng';
  begin perform public.gan_bo_viec(pg_temp.v('c1'), pg_temp.v('bd')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Bộ Deal không dùng cho giai đoạn thẻ đang đứng', sqlerrm; end;

  -- đổi mặc định sang B → chỉ một mặc định mỗi loại; thẻ mới lấy B
  perform public.luu_viec_bo(pg_temp.v('crm'), pg_temp.v('bb'), '{"ten": "Lead công trình", "mac_dinh": true}');
  assert (select count(*) from public.module_viec_bo where module_id = pg_temp.v('crm') and loai = 'lead' and mac_dinh) = 1, 'một mặc định';
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C2"}'));
  assert (select array_agg(tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c2')) = '{"B khảo sát công trình"}', 'thẻ mới lấy bộ mặc định mới';

  -- chuyển Deal → tự gắn bộ Deal mặc định
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_3'));
  assert exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('md')), 'sang Deal sinh bộ Deal mặc định';

  -- xoá bộ A: mẫu mất, việc đã sinh còn
  perform public.xoa_viec_bo(pg_temp.v('ba'));
  assert not exists (select 1 from public.module_viec_mau where id = pg_temp.v('ma')), 'xoá bộ xoá mẫu';
  assert exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and tieu_de = 'A chào khách'), 'việc đã sinh giữ lại';
end $$;
reset role;

-- NV2 (không sửa được thẻ c1) không gắn bộ được
select pg_temp.la('00000000-0000-0000-0000-000000236003');
do $$ begin
  begin perform public.gan_bo_viec(pg_temp.v('c2'), pg_temp.v('bb')); raise exception 'LỖI: NV2 gắn bộ';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
