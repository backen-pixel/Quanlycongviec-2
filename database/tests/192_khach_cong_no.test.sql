-- Kiểm 192: chứng từ + công nợ trong hồ sơ khách và cột "Còn nợ" ở danh sách khách — chỉ người có quyền tiền, chỉ thẻ mình được xem tiền.
--   Khách K có hai thẻ: A (NV phụ trách; N3, N4 tham gia) và B (QT phụ trách). Hoá đơn A 1.000.000 đã thu 400.000; hoá đơn B 2.000.000.
--   QT thấy cả hai · NV chỉ thẻ A · N3 (có quyền tiền "cá nhân" nhưng không phụ trách) không thấy số nào ·
--   N4 (vai trò không có quyền tiền) chỉ nhận xem_tien = false · X (HST khác) không thấy khách. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001920' || x)::uuid, 'u192' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000192a01', 'h-192', 'H192'), ('30000000-0000-0000-0000-000000192a02', 'h-192b', 'H192b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000192c01', '30000000-0000-0000-0000-000000192a01', 'ct192a', 'Công ty 192A'),
  ('10000000-0000-0000-0000-000000192c02', '30000000-0000-0000-0000-000000192a02', 'ct192x', 'Công ty 192X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000001920' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000192a02' else '30000000-0000-0000-0000-000000192a01' end::uuid,
  ('00000000-0000-0000-0000-0000001920' || x)::uuid, 'NV192 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000192001', '10000000-0000-0000-0000-000000192c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000192002', '10000000-0000-0000-0000-000000192c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000192003', '10000000-0000-0000-0000-000000192c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000192004', '10000000-0000-0000-0000-000000192c01', 'quan_ly_nhom', '2024-01-01'),
  ('20000000-0000-0000-0000-000000192005', '10000000-0000-0000-0000-000000192c02', 'quan_tri', '2024-01-01');
-- N4: vai trò quan_ly_nhom ở HST này không có quyền xem tiền CRM
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000192a01' and vai_tro = 'quan_ly_nhom' and quyen = 'crm.xem_nhay_cam';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000192a01' and ma = 'crm';
insert into t values ('kh', '40000000-0000-0000-0000-000000192d01');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt)
  values ('40000000-0000-0000-0000-000000192d01', '30000000-0000-0000-0000-000000192a01', '10000000-0000-0000-0000-000000192c01', 'Chị K', '0903333444');

select pg_temp.la('00000000-0000-0000-0000-000000192001');
do $$ declare v_hd uuid; begin
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000192c01', pg_temp.v('crm'),
    '{"tieu_de": "Thẻ A", "phu_trach_id": "20000000-0000-0000-0000-000000192002"}'));
  insert into t values ('b', public.tao_ban_ghi('10000000-0000-0000-0000-000000192c01', pg_temp.v('crm'),
    '{"tieu_de": "Thẻ B", "phu_trach_id": "20000000-0000-0000-0000-000000192001"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('a'), array['20000000-0000-0000-0000-000000192003'::uuid, '20000000-0000-0000-0000-000000192004'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('a'), '[{"ten": "Tủ", "so_luong": 1, "don_gia": 1000000}]');
  perform public.luu_dong_ban_ghi(pg_temp.v('b'), '[{"ten": "Bàn", "so_luong": 2, "don_gia": 1000000}]');
  v_hd := public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('a'))));
  perform public.ghi_khoan_thu(v_hd, '{"so_tien": 400000}');
  perform public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('b'))));
end $$;
reset role;
update public.ban_ghi set doi_tac_id = '40000000-0000-0000-0000-000000192d01' where id in (select v from t where k in ('a', 'b'));

-- QT: cả hai thẻ
select pg_temp.la('00000000-0000-0000-0000-000000192001');
do $$ declare v jsonb; begin
  v := public.chung_tu_doi_tac(pg_temp.v('kh'));
  assert (v ->> 'xem_tien')::boolean and jsonb_array_length(v -> 'chung_tu') = 6 and (v ->> 'an_the')::int = 0, 'QT: 6 chứng từ: ' || v::text;
  assert (v ->> 'tong_hoa_don')::numeric = 3000000 and (v ->> 'da_thu')::numeric = 400000 and (v ->> 'con_no')::numeric = 2600000, 'QT: công nợ';
  v := public.ds_doi_tac('10000000-0000-0000-0000-000000192c01', '', '{}', 0, 50);
  assert (v ->> 'xem_tien')::boolean and (v -> 'ds' -> 0 ->> 'con_no')::numeric = 2600000, 'QT: cột còn nợ: ' || v::text;
end $$;
reset role;

-- NV: chỉ thẻ A
select pg_temp.la('00000000-0000-0000-0000-000000192002');
do $$ declare v jsonb; begin
  v := public.chung_tu_doi_tac(pg_temp.v('kh'));
  assert jsonb_array_length(v -> 'chung_tu') = 3 and (v ->> 'an_the')::int = 1, 'NV: 3 chứng từ thẻ A, 1 thẻ ẩn: ' || v::text;
  assert not exists (select 1 from jsonb_array_elements(v -> 'chung_tu') x where (x ->> 'ban_ghi_id')::uuid = pg_temp.v('b')), 'NV: không lộ chứng từ thẻ B';
  assert (v ->> 'tong_hoa_don')::numeric = 1000000 and (v ->> 'con_no')::numeric = 600000, 'NV: công nợ thẻ A';
  v := public.ds_doi_tac('10000000-0000-0000-0000-000000192c01', '', '{}', 0, 50);
  assert (v -> 'ds' -> 0 ->> 'con_no')::numeric = 600000, 'NV: cột còn nợ chỉ thẻ A';
end $$;
reset role;

-- N3: có quyền tiền "cá nhân" nhưng không phụ trách thẻ nào của K → không số nào
select pg_temp.la('00000000-0000-0000-0000-000000192003');
do $$ declare v jsonb; begin
  v := public.chung_tu_doi_tac(pg_temp.v('kh'));
  assert jsonb_array_length(v -> 'chung_tu') = 0 and (v ->> 'tong_hoa_don')::numeric = 0 and (v ->> 'an_the')::int = 2, 'N3: rỗng: ' || v::text;
  v := public.ds_doi_tac('10000000-0000-0000-0000-000000192c01', '', '{}', 0, 50);
  assert jsonb_array_length(v -> 'ds') = 1 and v -> 'ds' -> 0 -> 'con_no' = 'null'::jsonb, 'N3: thấy khách, không thấy nợ: ' || v::text;
end $$;
reset role;

-- N4: vai trò không có quyền tiền
select pg_temp.la('00000000-0000-0000-0000-000000192004');
do $$ declare v jsonb; begin
  v := public.chung_tu_doi_tac(pg_temp.v('kh'));
  assert v = '{"xem_tien": false}'::jsonb, 'N4: chỉ cờ: ' || coalesce(v::text, 'null');
  v := public.ds_doi_tac('10000000-0000-0000-0000-000000192c01', '', '{}', 0, 50);
  assert not (v ->> 'xem_tien')::boolean and jsonb_array_length(v -> 'ds') = 1 and v -> 'ds' -> 0 -> 'con_no' = 'null'::jsonb, 'N4: không nợ: ' || v::text;
  begin perform 1 from public.chung_tu; raise exception 'LỖI: đọc thẳng chung_tu'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- X: HST khác
select pg_temp.la('00000000-0000-0000-0000-000000192005');
do $$ begin
  assert public.chung_tu_doi_tac(pg_temp.v('kh')) is null, 'X: null';
  assert jsonb_array_length(public.ds_doi_tac('10000000-0000-0000-0000-000000192c01', '', '{}', 0, 50) -> 'ds') = 0, 'X: rỗng';
end $$;
reset role;

do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'chung_tu' and hanh_dong = 'XEM' and ban_ghi_id = 'khach:' || (select v from t where k = 'kh')),
    'nhật ký XEM hồ sơ khách';
  assert (select count(*) from public.nhat_ky where bang = 'chung_tu' and ban_ghi_id = 'ds:khach'
          and cong_ty_id = '10000000-0000-0000-0000-000000192c01') = 2, 'nhật ký XEM danh sách: chỉ QT, NV';
end $$;

rollback;
