-- Kiểm 291: bộ nhiệm vụ theo phân loại (thứ tự chọn sửa ở 546: công ty → khu vực → loại; bộ chung không phân loại); gắn tay chỉ bộ hợp loại;
--   phân loại phải là lựa chọn của trường "Phân loại"; mỗi chỗ + loại một bộ tự động; thẻ mới sinh việc theo bộ của loại. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002910' || x)::uuid, 'u291' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000291a01', 'h-291', 'H291');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000291c01', '30000000-0000-0000-0000-000000291a01', 'ct291', 'Công ty 291');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000291c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000291a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002910' || x)::uuid, '30000000-0000-0000-0000-000000291a01', ('00000000-0000-0000-0000-0000002910' || x)::uuid, 'NV 291-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000291001', '10000000-0000-0000-0000-000000291c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000291002', '10000000-0000-0000-0000-000000291c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000291003', '10000000-0000-0000-0000-000000291c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000291004', '10000000-0000-0000-0000-000000291c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000291a01', '20000000-0000-0000-0000-000000291001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000291c01'), ('qt', '20000000-0000-0000-0000-000000291001'),
  ('nv1', '20000000-0000-0000-0000-000000291002'), ('nv2', '20000000-0000-0000-0000-000000291003'), ('nv3', '20000000-0000-0000-0000-000000291004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000291a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- trường "Phân loại" cho module của thẻ thử (Sản xuất có sẵn từ 261; ở đây gắn vào CRM để dùng lại khung 237)
insert into public.module_truong (id, module_id, he_sinh_thai_id, ten, kieu, lua_chon)
select '50000000-0000-0000-0000-000000291001', pg_temp.v('crm'), '30000000-0000-0000-0000-000000291a01', 'Phân loại', 'chon_mot', '["Tủ bếp", "Cửa"]';

select pg_temp.la('00000000-0000-0000-0000-000000291001');
do $$ begin
  insert into t values ('c', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'C', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'))));
  insert into t values ('p', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'P', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'), 'phan_loai', 'Tủ bếp')));
  insert into t values ('pg', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'PG', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'), 'phan_loai', 'Cửa')));
  assert (select count(*) from public.module_viec_bo where module_id = pg_temp.v('crm') and mac_dinh) = 3, 'mỗi chỗ + loại một bộ tự động';
  -- cùng chỗ cùng loại → bộ cũ thôi tự động; bộ cùng chỗ khác loại giữ
  insert into t values ('p2', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'P2', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'), 'phan_loai', 'Tủ bếp')));
  assert not (select mac_dinh from public.module_viec_bo where id = pg_temp.v('p')) and (select mac_dinh from public.module_viec_bo where id = pg_temp.v('c')), 'đổi tự động chỉ trong cùng chỗ + loại';
  assert (select phan_loai from public.module_viec_bo where id = pg_temp.v('p2')) = 'Tủ bếp', 'lưu phân loại';
  begin perform public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "x", "loai": "lead", "phan_loai": "Xe"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Phân loại không có trong trường "Phân loại"', sqlerrm; end;
  -- đổi tên không đổi được phân loại
  perform public.luu_viec_bo(pg_temp.v('crm'), pg_temp.v('p2'), '{"ten": "P2 mới", "mac_dinh": true, "phan_loai": "Cửa"}');
  assert (select phan_loai from public.module_viec_bo where id = pg_temp.v('p2')) = 'Tủ bếp', 'phân loại chỉ nhận khi thêm';
  perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('p2'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Việc tủ bếp'));
  perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('c'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Việc công ty'));
  insert into t values ('t1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "T1"}'));
  insert into t values ('t2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'),
    jsonb_build_object('tieu_de', 'T2', 'truong', jsonb_build_object('50000000-0000-0000-0000-000000291001', 'Tủ bếp'))));
end $$;
reset role;

do $$ begin
  assert (select array_agg(tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('t1')) = '{"Việc công ty"}', 'thẻ chưa phân loại: bộ công ty';
  assert (select array_agg(tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('t2')) = '{"Việc tủ bếp"}', 'thẻ tủ bếp: bộ tủ bếp của công ty';
  assert public.phan_loai_the(pg_temp.v('t2')) = 'Tủ bếp' and public.phan_loai_the(pg_temp.v('t1')) is null, 'đọc phân loại của thẻ';
  update public.ban_ghi set truong = jsonb_build_object('50000000-0000-0000-0000-000000291001', 'Cửa') where id = pg_temp.v('t1');
  assert public.bo_tu_dong(pg_temp.v('t1'), 'lead') = pg_temp.v('pg'), 'cùng công ty: đúng loại trước mọi loại';
  assert public.bo_hop_the(pg_temp.v('c'), pg_temp.v('t1')) and not public.bo_hop_the(pg_temp.v('p2'), pg_temp.v('t1')), 'gắn tay: bộ mọi loại được, bộ khác loại không';
end $$;

-- hàm nội bộ khoá
select pg_temp.la('00000000-0000-0000-0000-000000291003');
do $$ begin
  begin perform public.phan_loai_the(pg_temp.v('t1')); raise exception 'LỖI: gọi phan_loai_the'; exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
