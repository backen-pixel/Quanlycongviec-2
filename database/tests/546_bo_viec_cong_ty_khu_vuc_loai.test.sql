-- Kiểm 546: bộ nhiệm vụ + pipeline chọn theo công ty → khu vực → loại; khu vực chỉ lọc; bộ dùng chung không gắn phân loại. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000546001', 'u546@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000546a01', 'h-546', 'H546');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000546c01', '30000000-0000-0000-0000-000000546a01', 'ct546', 'Công ty 546');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000546c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000546a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('60000000-0000-0000-0000-000000546001', '10000000-0000-0000-0000-000000546c01', 'KV1'),
  ('60000000-0000-0000-0000-000000546002', '10000000-0000-0000-0000-000000546c01', 'KV2');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000546001', '30000000-0000-0000-0000-000000546a01', '00000000-0000-0000-0000-000000546001', 'QT 546', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000546001', '10000000-0000-0000-0000-000000546c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000546a01', '20000000-0000-0000-0000-000000546001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000546c01'), ('kv1', '60000000-0000-0000-0000-000000546001'), ('kv2', '60000000-0000-0000-0000-000000546002'),
  ('hst', '30000000-0000-0000-0000-000000546a01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into public.module_truong (id, module_id, he_sinh_thai_id, ten, kieu, lua_chon)
values ('50000000-0000-0000-0000-000000546001', pg_temp.v('crm'), pg_temp.v('hst'), 'Phân loại', 'chon_mot', '["Tủ bếp", "Cửa"]');

-- bộ tự động: chung · công ty · công ty + Tủ bếp · KV1 · KV1 + Tủ bếp (KV1 + Tủ bếp thêm sau, ở đoạn dưới)
insert into public.module_viec_bo (id, module_id, he_sinh_thai_id, loai, ten, mac_dinh, cong_ty_id, khu_vuc_id, phan_loai) values
  ('70000000-0000-0000-0000-000000546001', pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'Chung', true, null, null, null),
  ('70000000-0000-0000-0000-000000546002', pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'Công ty', true, pg_temp.v('ct'), null, null),
  ('70000000-0000-0000-0000-000000546003', pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'Công ty Tủ bếp', true, pg_temp.v('ct'), null, 'Tủ bếp'),
  ('70000000-0000-0000-0000-000000546004', pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'KV1', true, pg_temp.v('ct'), pg_temp.v('kv1'), null);

-- thẻ: A = KV1 Tủ bếp · B = KV2 Tủ bếp · C = KV2 Cửa · D = KV2 chưa phân loại
select pg_temp.la('00000000-0000-0000-0000-000000546001');
do $$ begin
  insert into t select x, public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', x)) from unnest(array['A','B','C','D']) x;
end $$;
reset role;
update public.ban_ghi set khu_vuc_id = case when id = pg_temp.v('A') then pg_temp.v('kv1') else pg_temp.v('kv2') end,
  truong = case when id = pg_temp.v('C') then '{"50000000-0000-0000-0000-000000546001": "Cửa"}'::jsonb
                when id = pg_temp.v('D') then '{}'::jsonb else '{"50000000-0000-0000-0000-000000546001": "Tủ bếp"}'::jsonb end
where id in (pg_temp.v('A'), pg_temp.v('B'), pg_temp.v('C'), pg_temp.v('D'));

do $$ begin
  assert public.bo_tu_dong(pg_temp.v('A'), 'lead') = '70000000-0000-0000-0000-000000546004', 'khu vực trước loại (KV1 thắng Công ty Tủ bếp)';
  assert public.bo_tu_dong(pg_temp.v('B'), 'lead') = '70000000-0000-0000-0000-000000546003', 'bộ KV1 bị lọc với thẻ KV2 → Công ty Tủ bếp';
  assert public.bo_tu_dong(pg_temp.v('C'), 'lead') = '70000000-0000-0000-0000-000000546002', 'công ty chưa có bộ Cửa → bộ mọi loại của công ty';
  assert public.bo_tu_dong(pg_temp.v('D'), 'lead') = '70000000-0000-0000-0000-000000546002', 'thẻ chưa phân loại → bộ công ty, không phải bộ chung';
end $$;
insert into public.module_viec_bo (id, module_id, he_sinh_thai_id, loai, ten, mac_dinh, cong_ty_id, khu_vuc_id, phan_loai) values
  ('70000000-0000-0000-0000-000000546005', pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'KV1 Tủ bếp', true, pg_temp.v('ct'), pg_temp.v('kv1'), 'Tủ bếp');
do $$ begin
  assert public.bo_tu_dong(pg_temp.v('A'), 'lead') = '70000000-0000-0000-0000-000000546005', 'trong khu vực: đúng loại trước mọi loại';
  -- công ty khác không có bộ nào → bộ chung (dự phòng)
  update public.module_viec_bo set mac_dinh = false where cong_ty_id is not null;
  assert public.bo_tu_dong(pg_temp.v('D'), 'lead') = '70000000-0000-0000-0000-000000546001', 'công ty không có bộ → bộ chung';
end $$;

-- bộ chung không gắn phân loại: ràng buộc + câu báo khi lưu
do $$ begin
  begin
    insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, phan_loai) values (pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'x', 'Cửa');
    raise exception 'LỖI: bộ chung có phân loại';
  exception when check_violation then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000546001');
do $$ begin
  begin perform public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "x", "loai": "lead", "phan_loai": "Cửa"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Bộ dùng chung không gắn phân loại — chọn công ty trước', sqlerrm; end;
  assert public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'Cửa công ty', 'loai', 'lead', 'cong_ty_id', pg_temp.v('ct'), 'phan_loai', 'Cửa')) is not null,
    'bộ công ty có phân loại vẫn lưu được';
end $$;
reset role;

-- pipeline cùng luật: chung + mặc định có sẵn; thêm công ty Tủ bếp, KV1
insert into public.module_pipeline (id, module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten, phan_loai) values
  ('80000000-0000-0000-0000-000000546001', pg_temp.v('crm'), pg_temp.v('hst'), pg_temp.v('ct'), null, 'PL công ty Tủ bếp', 'Tủ bếp'),
  ('80000000-0000-0000-0000-000000546002', pg_temp.v('crm'), pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('kv1'), 'PL KV1', null);
do $$ begin
  assert public.pipeline_cua_loai(pg_temp.v('crm'), pg_temp.v('ct'), pg_temp.v('kv1'), 'Tủ bếp') = '80000000-0000-0000-0000-000000546002', 'pipeline: khu vực trước loại';
  assert public.pipeline_cua_loai(pg_temp.v('crm'), pg_temp.v('ct'), pg_temp.v('kv2'), 'Tủ bếp') = '80000000-0000-0000-0000-000000546001', 'pipeline: KV1 bị lọc với KV2';
end $$;

rollback;
