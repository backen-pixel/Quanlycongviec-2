-- Kiểm 120: thao tác hàng loạt (kiểm quyền từng thẻ, đếm thành công / từ chối) + người mặc định theo giai đoạn
--   (chỉ quản trị HST lưu, người phải thuộc công ty; thẻ vào giai đoạn chưa có phụ trách thì tự giao, người còn lại vào tham gia;
--   giữ phụ trách đang có; đi qua cột có cờ vẫn giao theo cột đích; lý do chuyển giai đoạn không bị ghi đè). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001200' || x)::uuid, 'u120' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000120a01', 'h-120', 'H120');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000120c01', '30000000-0000-0000-0000-000000120a01', 'ct120', 'Công ty 120');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000120c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000120a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001200' || x)::uuid, '30000000-0000-0000-0000-000000120a01', ('00000000-0000-0000-0000-0000001200' || x)::uuid, 'NV 120-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000120001', '10000000-0000-0000-0000-000000120c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000120002', '10000000-0000-0000-0000-000000120c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000120003', '10000000-0000-0000-0000-000000120c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000120004', '10000000-0000-0000-0000-000000120c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000120a01', '20000000-0000-0000-0000-000000120001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000120c01'), ('qt', '20000000-0000-0000-0000-000000120001'),
  ('nv1', '20000000-0000-0000-0000-000000120002'), ('nv2', '20000000-0000-0000-0000-000000120003'), ('nv3', '20000000-0000-0000-0000-000000120004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000120a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- QT tạo 5 thẻ: c1 NV1 phụ trách, c2 NV2 phụ trách, c3 / c5 chưa giao, c4 NV1
select pg_temp.la('00000000-0000-0000-0000-000000120001');
do $$ begin
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C1', 'phu_trach_id', pg_temp.v('nv1')))),
    ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C2', 'phu_trach_id', pg_temp.v('nv2')))),
    ('c3', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C3"}')),
    ('c4', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C4', 'phu_trach_id', pg_temp.v('nv1')))),
    ('c5', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C5"}'));
end $$;
reset role;
update public.ban_ghi set phu_trach_id = null where id in (pg_temp.v('c3'), pg_temp.v('c5'));

-- ── NV1 hàng loạt: chỉ thẻ mình có quyền thành công, thẻ khác bị từ chối ──
select pg_temp.la('00000000-0000-0000-0000-000000120002');
do $$ declare r jsonb; begin
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1'), pg_temp.v('c2'), pg_temp.v('c1')], 'han', '{"han_chot": "2027-03-01"}');
  assert (r ->> 'thanh_cong')::int = 1 and (r ->> 'tu_choi')::int = 1, 'NV1: 1 thành công (trùng id tính một), 1 từ chối: ' || r;
  assert r -> 'loi' -> 0 ->> 'id' = pg_temp.v('c2')::text, 'lỗi ghi đúng thẻ';
  assert (select han_chot from public.ban_ghi where id = pg_temp.v('c1')) = '2027-03-01', 'đặt hạn được';
  begin perform public.thao_tac_hang_loat(array[pg_temp.v('c1')], 'xoa', '{}'); raise exception 'LỖI: thao tác lạ lọt';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.luu_nguoi_mac_dinh(pg_temp.v('crm'), pg_temp.v('ct'), '[]'); raise exception 'LỖI: NV1 lưu được người mặc định';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin assert (select han_chot from public.ban_ghi where id = pg_temp.v('c2')) is null, 'thẻ bị từ chối không đổi'; end $$;

-- ── QT hàng loạt: phụ trách, thêm tham gia (giữ người cũ), chuyển giai đoạn ──
select pg_temp.la('00000000-0000-0000-0000-000000120001');
do $$ declare r jsonb; begin
  perform public.dat_nguoi_ban_ghi(pg_temp.v('c1'), array[pg_temp.v('qt')]);
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1'), pg_temp.v('c2')], 'tham_gia', jsonb_build_object('nguoi', jsonb_build_array(pg_temp.v('nv2'))));
  assert (r ->> 'thanh_cong')::int = 2, 'thêm tham gia 2 thẻ: ' || r;
  assert (select array_agg(nhan_vien_id order by nhan_vien_id) from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and vai = 'tham_gia')
       = array[pg_temp.v('qt'), pg_temp.v('nv2')], 'giữ người tham gia cũ, thêm người mới';
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1'), pg_temp.v('c2')], 'tham_gia', jsonb_build_object('nguoi', jsonb_build_array(pg_temp.v('nv3'))));
  assert (r ->> 'tu_choi')::int = 2, 'người đã nghỉ không thêm được: ' || r;
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1'), pg_temp.v('c2')], 'phu_trach', jsonb_build_object('phu_trach_id', pg_temp.v('nv2')));
  assert (r ->> 'thanh_cong')::int = 2 and (select count(*) from public.ban_ghi where id in (pg_temp.v('c1'), pg_temp.v('c2')) and phu_trach_id = pg_temp.v('nv2')) = 2, 'giao phụ trách';
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1'), pg_temp.v('c2')], 'buoc', jsonb_build_object('buoc_id', pg_temp.v('b_2')));
  assert (r ->> 'thanh_cong')::int = 2 and (select count(*) from public.ban_ghi where buoc_id = pg_temp.v('b_2')) = 2, 'chuyển giai đoạn';
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1')], 'buoc', jsonb_build_object('buoc_id', pg_temp.v('b_4')));
  assert (r ->> 'tu_choi')::int = 1 and r -> 'loi' -> 0 ->> 'loi' like '%lý do%', 'vào cột huỷ vẫn đòi lý do: ' || r;

  -- ── Người mặc định ──
  begin perform public.luu_nguoi_mac_dinh(pg_temp.v('crm'), pg_temp.v('ct'),
      jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('b_2'), 'nguoi', jsonb_build_array(pg_temp.v('nv3')))));
    raise exception 'LỖI: lưu người đã nghỉ'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.luu_nguoi_mac_dinh(pg_temp.v('crm'), pg_temp.v('ct'), jsonb_build_array(
    jsonb_build_object('buoc_id', pg_temp.v('b_2'), 'nguoi', jsonb_build_array(pg_temp.v('nv2'), pg_temp.v('nv1'))),
    jsonb_build_object('buoc_id', pg_temp.v('b_5'), 'nguoi', jsonb_build_array(pg_temp.v('nv1')))));
  assert (select count(*) from public.module_buoc_nguoi where cong_ty_id = pg_temp.v('ct')) = 3, 'lưu 3 dòng';

  -- c3 chưa giao → vào b_2: NV2 (người đầu) phụ trách, NV1 tham gia; lý do của lần chuyển còn nguyên
  perform public.chuyen_buoc(pg_temp.v('c3'), pg_temp.v('b_2'), 'Khách gọi lại');
  assert current_setting('app.ly_do', true) = 'Khách gọi lại', 'không ghi đè lý do chuyển giai đoạn';
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('c3')) = pg_temp.v('nv2'), 'tự giao người đầu';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c3') and nhan_vien_id = pg_temp.v('nv1') and vai = 'tham_gia'), 'người còn lại tham gia';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c3') and nhan_vien_id = pg_temp.v('nv2')), 'phụ trách không lặp ở tham gia';

  -- c4 đã có NV1 phụ trách → giữ; NV2 vào tham gia
  perform public.chuyen_buoc(pg_temp.v('c4'), pg_temp.v('b_2'));
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('c4')) = pg_temp.v('nv1'), 'giữ phụ trách đang có';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c4') and nhan_vien_id = pg_temp.v('nv2')), 'NV2 tham gia';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c4') and nhan_vien_id = pg_temp.v('nv1')), 'NV1 không thêm vào tham gia';

  -- c5 chưa giao, hàng loạt tới cột có cờ "Chuyển Deal" (b_3) → sang b_5 → NV1 phụ trách (người mặc định cột đích)
  r := public.thao_tac_hang_loat(array[pg_temp.v('c5')], 'buoc', jsonb_build_object('buoc_id', pg_temp.v('b_3')));
  assert (select buoc_id = pg_temp.v('b_5') and phu_trach_id = pg_temp.v('nv1') from public.ban_ghi where id = pg_temp.v('c5')), 'qua cột có cờ vẫn tự giao: ' || r;

  -- lưu lại rỗng → xoá cấu hình của công ty
  perform public.luu_nguoi_mac_dinh(pg_temp.v('crm'), pg_temp.v('ct'), '[]');
  assert not exists (select 1 from public.module_buoc_nguoi where cong_ty_id = pg_temp.v('ct')), 'xoá hết';
end $$;
reset role;

-- NV1 đọc được cấu hình của công ty mình (RLS), không gọi thẳng được hàm trigger
insert into public.module_buoc_nguoi values (pg_temp.v('b_2'), pg_temp.v('ct'), pg_temp.v('nv2'), 1);
select pg_temp.la('00000000-0000-0000-0000-000000120002');
do $$ begin
  assert (select count(*) from public.module_buoc_nguoi) = 1, 'NV1 thấy cấu hình công ty mình';
  begin insert into public.module_buoc_nguoi values (pg_temp.v('b_5'), pg_temp.v('ct'), pg_temp.v('nv1'), 1); raise exception 'LỖI: ghi thẳng bảng';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
