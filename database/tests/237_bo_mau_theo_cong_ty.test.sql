-- Kiểm 237: bộ mẫu theo công ty / khu vực. Mỗi chỗ một bộ tự động; thẻ lấy bộ khu vực > công ty > dùng chung; gắn tay chỉ bộ hợp chỗ;
--   kiểm khu vực thuộc công ty; hàm nội bộ khoá. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002370' || x)::uuid, 'u237' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000237a01', 'h-237', 'H237');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000237c01', '30000000-0000-0000-0000-000000237a01', 'ct237', 'Công ty 237');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000237c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000237a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002370' || x)::uuid, '30000000-0000-0000-0000-000000237a01', ('00000000-0000-0000-0000-0000002370' || x)::uuid, 'NV 237-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000237001', '10000000-0000-0000-0000-000000237c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000237002', '10000000-0000-0000-0000-000000237c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000237003', '10000000-0000-0000-0000-000000237c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000237004', '10000000-0000-0000-0000-000000237c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000237a01', '20000000-0000-0000-0000-000000237001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000237c01'), ('qt', '20000000-0000-0000-0000-000000237001'),
  ('nv1', '20000000-0000-0000-0000-000000237002'), ('nv2', '20000000-0000-0000-0000-000000237003'), ('nv3', '20000000-0000-0000-0000-000000237004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000237a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');




-- khu vực kv1, kv2 của công ty
insert into public.khu_vuc (id, cong_ty_id, ma, ten) values
  ('40000000-0000-0000-0000-000000237001', '10000000-0000-0000-0000-000000237c01', 'kv1', 'KV1'),
  ('40000000-0000-0000-0000-000000237002', '10000000-0000-0000-0000-000000237c01', 'kv2', 'KV2');
insert into t values ('kv1', '40000000-0000-0000-0000-000000237001'), ('kv2', '40000000-0000-0000-0000-000000237002');

select pg_temp.la('00000000-0000-0000-0000-000000237001');
do $$ begin
  -- ba bộ Lead tự động ở ba chỗ: dùng chung (G), công ty (C), khu vực kv1 (K) — cùng loại, khác chỗ, đều là tự động
  insert into t values ('g', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "G", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('c', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'C', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'))));
  insert into t values ('k', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'K', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'), 'khu_vuc_id', pg_temp.v('kv1'))));
  insert into t values ('k2', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'K2', 'loai', 'lead', 'cong_ty_id', pg_temp.v('ct'), 'khu_vuc_id', pg_temp.v('kv2'))));
  assert (select count(*) from public.module_viec_bo where module_id = pg_temp.v('crm') and loai = 'lead' and mac_dinh) = 3, 'mỗi chỗ một bộ tự động';
  -- đặt tự động trong cùng chỗ → bộ cũ cùng chỗ thôi tự động, chỗ khác giữ nguyên
  insert into t values ('c2', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'C2', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'))));
  assert not (select mac_dinh from public.module_viec_bo where id = pg_temp.v('c')) and (select mac_dinh from public.module_viec_bo where id = pg_temp.v('g'))
     and (select mac_dinh from public.module_viec_bo where id = pg_temp.v('k')), 'đổi tự động chỉ trong cùng chỗ';
  -- kiểm dữ liệu
  begin perform public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'x', 'loai', 'lead', 'cong_ty_id', pg_temp.v('ct'), 'khu_vuc_id', '40000000-0000-0000-0000-000000999999'));
    raise exception 'LỖI'; exception when raise_exception then assert sqlerrm = 'Khu vực không thuộc công ty đã chọn', sqlerrm; end;
  perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('k'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Việc của K'));
  perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('c2'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Việc của C2'));

  -- thẻ không khu vực → bộ công ty (C2)
  insert into t values ('t1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "T1"}'));
end $$;
reset role;

-- chọn bộ theo chỗ của thẻ (đọc ngoài RLS)
do $$ begin
  assert (select array_agg(tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('t1')) = '{"Việc của C2"}', 'thẻ không khu vực lấy bộ công ty';
  update public.ban_ghi set khu_vuc_id = pg_temp.v('kv1') where id = pg_temp.v('t1');
  assert public.bo_tu_dong(pg_temp.v('t1'), 'lead') = pg_temp.v('k'), 'khu vực trước công ty';
  update public.ban_ghi set khu_vuc_id = pg_temp.v('kv2') where id = pg_temp.v('t1');
  assert public.bo_tu_dong(pg_temp.v('t1'), 'lead') = pg_temp.v('c2'), 'khu vực không có bộ tự động → bộ công ty';
  update public.module_viec_bo set mac_dinh = false where id = pg_temp.v('c2');
  assert public.bo_tu_dong(pg_temp.v('t1'), 'lead') = pg_temp.v('g'), 'công ty không có → dùng chung';
  assert public.bo_hop_the(pg_temp.v('k2'), pg_temp.v('t1')) and not public.bo_hop_the(pg_temp.v('k'), pg_temp.v('t1')), 'bộ hợp chỗ';
  update public.ban_ghi set khu_vuc_id = null where id = pg_temp.v('t1');
end $$;

-- gắn tay bộ của khu vực khác → chặn
select pg_temp.la('00000000-0000-0000-0000-000000237001');
do $$ begin
  begin perform public.gan_bo_viec(pg_temp.v('t1'), pg_temp.v('k')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Bộ mẫu này của công ty / khu vực khác', sqlerrm; end;
  assert public.gan_bo_viec(pg_temp.v('t1'), pg_temp.v('g')) = 0, 'gắn bộ dùng chung được (chưa có mẫu)';
end $$;
reset role;

-- hàm nội bộ khoá
select pg_temp.la('00000000-0000-0000-0000-000000237003');
do $$ begin
  begin perform public.bo_tu_dong(pg_temp.v('t1'), 'lead'); raise exception 'LỖI: gọi bo_tu_dong'; exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
