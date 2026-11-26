-- Kiểm 238: sao chép pipeline (mặc định → công ty, sang công ty khác, sang khu vực; chép lại thì mã không còn bị ngừng và thẻ dời đúng),
--   xoá pipeline riêng (thẻ về pipeline đang áp, chỗ đó tạo lại được), không xoá mặc định, quyền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002380' || x)::uuid, 'u238' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000238a01', 'h-238', 'H238');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000238c01', '30000000-0000-0000-0000-000000238a01', 'ct238', 'Công ty 238');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000238c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000238a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002380' || x)::uuid, '30000000-0000-0000-0000-000000238a01', ('00000000-0000-0000-0000-0000002380' || x)::uuid, 'NV 238-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000238001', '10000000-0000-0000-0000-000000238c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000238002', '10000000-0000-0000-0000-000000238c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000238003', '10000000-0000-0000-0000-000000238c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000238004', '10000000-0000-0000-0000-000000238c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000238a01', '20000000-0000-0000-0000-000000238001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000238c01'), ('qt', '20000000-0000-0000-0000-000000238001'),
  ('nv1', '20000000-0000-0000-0000-000000238002'), ('nv2', '20000000-0000-0000-0000-000000238003'), ('nv3', '20000000-0000-0000-0000-000000238004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000238a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');





-- công ty thứ hai (đã bật CRM qua khối kinh doanh) + khu vực kv1 của công ty 1
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000238c02', '30000000-0000-0000-0000-000000238a01', 'ct238b', 'Công ty 238B');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000238c02', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000238a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ma, ten) values ('40000000-0000-0000-0000-000000238001', '10000000-0000-0000-0000-000000238c01', 'kv1', 'KV1');
insert into t values ('ct2', '10000000-0000-0000-0000-000000238c02'), ('kv1', '40000000-0000-0000-0000-000000238001');
insert into t select 'mac_dinh', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;

-- NV1 không sao chép / xoá được
select pg_temp.la('00000000-0000-0000-0000-000000238002');
do $$ begin
  begin perform public.sao_chep_pipeline(pg_temp.v('mac_dinh'), pg_temp.v('ct'), null, 'x'); raise exception 'LỖI: NV1 sao chép được';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000238001');
do $$ declare v_n int; begin
  insert into t values ('t1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "T1"}'));
  -- chép mặc định → công ty: thẻ sang pipeline công ty, cùng mã
  insert into t values ('pl_ct', public.sao_chep_pipeline(pg_temp.v('mac_dinh'), pg_temp.v('ct'), null, 'Pipeline CT'));
  assert (select s.pipeline_id = pg_temp.v('pl_ct') and s.ma_chuan = pg_temp.ma('b_1') from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = pg_temp.v('t1')),
    'thẻ sang pipeline công ty, cùng mã';
  select count(*) into v_n from public.module_buoc where pipeline_id = pg_temp.v('pl_ct') and dang_hoat_dong;
  assert v_n = (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('mac_dinh') and dang_hoat_dong), 'chép đủ giai đoạn';
  -- chép sang công ty khác và sang khu vực
  insert into t values ('pl_ct2', public.sao_chep_pipeline(pg_temp.v('pl_ct'), pg_temp.v('ct2'), null, null));
  assert (select ten from public.module_pipeline where id = pg_temp.v('pl_ct2')) = 'Công ty 238B', 'tên mặc định = tên công ty';
  insert into t values ('pl_kv', public.sao_chep_pipeline(pg_temp.v('pl_ct'), pg_temp.v('ct'), pg_temp.v('kv1'), null));
  begin perform public.sao_chep_pipeline(pg_temp.v('pl_ct'), pg_temp.v('ct'), null, null); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Nguồn và đích là cùng một pipeline', sqlerrm; end;
  begin perform public.xoa_pipeline(pg_temp.v('mac_dinh')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Không xoá được pipeline mặc định của hệ sinh thái', sqlerrm; end;
end $$;
reset role;

-- đổi mã cột bắt đầu của pipeline công ty, rồi chép lại từ mặc định: cột cũ ngừng, thẻ sang cột bắt đầu mới (cùng nhóm + loại)
update public.module_buoc set ma_chuan = 'moi_x' where pipeline_id = pg_temp.v('pl_ct') and ma_chuan = pg_temp.ma('b_1');
select pg_temp.la('00000000-0000-0000-0000-000000238001');
do $$ begin
  perform public.sao_chep_pipeline(pg_temp.v('mac_dinh'), pg_temp.v('ct'), null, null);
  assert not exists (select 1 from public.module_buoc where pipeline_id = pg_temp.v('pl_ct') and dang_hoat_dong and ma_chuan = 'moi_x'), 'mã không còn trong nguồn bị ngừng';
  assert (select s.dang_hoat_dong and s.pipeline_id = pg_temp.v('pl_ct') and s.loai = 'bat_dau' from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = pg_temp.v('t1')),
    'thẻ ở cột ngừng sang cột bắt đầu mới';
  -- xoá pipeline công ty: thẻ về mặc định, pipeline mất hẳn, chỗ đó tạo lại được
  perform public.xoa_pipeline(pg_temp.v('pl_ct'));
  assert (select s.pipeline_id = pg_temp.v('mac_dinh') from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = pg_temp.v('t1')), 'thẻ về pipeline mặc định';
  assert not exists (select 1 from public.module_pipeline where id = pg_temp.v('pl_ct')), 'pipeline đã xoá';
  perform public.sao_chep_pipeline(pg_temp.v('mac_dinh'), pg_temp.v('ct'), null, 'Tạo lại');
end $$;
reset role;

-- hàm nội bộ khoá
select pg_temp.la('00000000-0000-0000-0000-000000238001');
do $$ begin
  begin perform public.dua_the_ve_pipeline(pg_temp.v('crm'), pg_temp.v('ct'), 'x'); raise exception 'LỖI: gọi hàm nội bộ'; exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
