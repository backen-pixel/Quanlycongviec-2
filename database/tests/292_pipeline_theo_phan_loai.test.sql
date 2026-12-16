-- Kiểm 292: pipeline theo phân loại (tạo, thẻ mới / đổi loại sang đúng pipeline, pipeline_cua cũ không đổi, xoá pipeline dời thẻ),
--   thẻ nối "tay:ldvc" nhận phân loại của thẻ nguồn và sinh lại bộ việc theo loại. Dùng CRM của HST thử (gắn trường "Phân loại"). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002920' || x)::uuid, 'u292' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000292a01', 'h-292', 'H292');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000292c01', '30000000-0000-0000-0000-000000292a01', 'ct292', 'Công ty 292');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000292c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000292a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002920' || x)::uuid, '30000000-0000-0000-0000-000000292a01', ('00000000-0000-0000-0000-0000002920' || x)::uuid, 'NV 292-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000292001', '10000000-0000-0000-0000-000000292c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000292002', '10000000-0000-0000-0000-000000292c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000292003', '10000000-0000-0000-0000-000000292c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000292004', '10000000-0000-0000-0000-000000292c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000292a01', '20000000-0000-0000-0000-000000292001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000292c01'), ('qt', '20000000-0000-0000-0000-000000292001'),
  ('nv1', '20000000-0000-0000-0000-000000292002'), ('nv2', '20000000-0000-0000-0000-000000292003'), ('nv3', '20000000-0000-0000-0000-000000292004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000292a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- trường "Phân loại" cho CRM thử; công ty dùng CRM; tiện ích đọc pipeline của thẻ
insert into public.module_truong (id, module_id, he_sinh_thai_id, ten, kieu, lua_chon)
select '50000000-0000-0000-0000-000000292001', pg_temp.v('crm'), '30000000-0000-0000-0000-000000292a01', 'Phân loại', 'chon_mot', '["Tủ bếp", "Cửa"]';
insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id) select pg_temp.v('ct'), pg_temp.v('crm'), '30000000-0000-0000-0000-000000292a01' on conflict do nothing;
create function pg_temp.pl(k text) returns uuid language sql as $$
  select s.pipeline_id from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = pg_temp.v(k) $$;
grant execute on function pg_temp.pl(text) to authenticated;
create function pg_temp.loai(k text) returns jsonb language sql as $$ select jsonb_build_object('50000000-0000-0000-0000-000000292001', k) $$;
grant execute on function pg_temp.loai(text) to authenticated;
insert into t select 'mac_dinh', public.pipeline_cua(pg_temp.v('crm'), null, null);

select pg_temp.la('00000000-0000-0000-0000-000000292001');
do $$ begin
  insert into t values ('p_tb', public.tao_pipeline(pg_temp.v('crm'), pg_temp.v('ct'), null, null, 'Tủ bếp'));
  assert (select ten || '|' || phan_loai from public.module_pipeline where id = pg_temp.v('p_tb')) = 'Công ty 292 · Tủ bếp|Tủ bếp', 'tên + loại';
  assert (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('p_tb'))
       = (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('mac_dinh') and dang_hoat_dong), 'chép đủ giai đoạn';
  begin perform public.tao_pipeline(pg_temp.v('crm'), pg_temp.v('ct'), null, null, 'Tủ bếp'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Chỗ này đã có pipeline riêng — sửa pipeline đó', sqlerrm; end;
  begin perform public.tao_pipeline(pg_temp.v('crm'), pg_temp.v('ct'), null, null, 'Xe'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Phân loại không có trong trường "Phân loại"', sqlerrm; end;
  -- bộ việc Lead của công ty (mọi loại) và của Tủ bếp — để kiểm thẻ nối nhận loại thì sinh lại bộ
  insert into t values ('bo_c', public.luu_viec_bo(pg_temp.v('crm'), null, jsonb_build_object('ten', 'C', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'))));
  insert into t values ('bo_tb', public.luu_viec_bo(pg_temp.v('crm'), null,
    jsonb_build_object('ten', 'TB', 'loai', 'lead', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('ct'), 'phan_loai', 'Tủ bếp')));
  perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo_c'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Việc C'));
  perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo_tb'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Việc TB'));
  insert into t values ('t1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "T1"}'));
  insert into t values ('t2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'T2', 'truong', pg_temp.loai('Tủ bếp'))));
  insert into t values ('t3', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "T3"}'));
end $$;
reset role;

do $$ begin
  assert pg_temp.pl('t1') = pg_temp.v('mac_dinh'), 'thẻ chưa loại: pipeline mặc định';
  assert pg_temp.pl('t2') = pg_temp.v('p_tb'), 'thẻ Tủ bếp: pipeline Tủ bếp';
  assert (select s.loai from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = pg_temp.v('t2')) = 'bat_dau', 'vào cột bắt đầu';
  assert public.pipeline_cua(pg_temp.v('crm'), pg_temp.v('ct'), null) = pg_temp.v('mac_dinh'), 'pipeline_cua cũ bỏ qua pipeline theo loại';
  -- đổi loại → sang pipeline đúng, giữ mã giai đoạn
  update public.ban_ghi set truong = pg_temp.loai('Tủ bếp') where id = pg_temp.v('t1');
  assert pg_temp.pl('t1') = pg_temp.v('p_tb'), 'đổi sang Tủ bếp';
  update public.ban_ghi set truong = pg_temp.loai('Cửa') where id = pg_temp.v('t1');
  assert pg_temp.pl('t1') = pg_temp.v('mac_dinh'), 'Cửa chưa có pipeline riêng → mặc định';
  -- chỉ đổi bước sang pipeline khác vẫn bị chặn như 110
  begin update public.ban_ghi set buoc_id = (select id from public.module_buoc where pipeline_id = pg_temp.v('p_tb') and loai = 'bat_dau') where id = pg_temp.v('t3');
    raise exception 'LỖI'; exception when raise_exception then assert sqlerrm like 'Giai đoạn "%" không thuộc pipeline của thẻ', sqlerrm; end;
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000292001');
do $$ begin
  -- pipeline công ty (mọi loại): thẻ Cửa sang đó, thẻ Tủ bếp ở lại pipeline Tủ bếp
  insert into t values ('p_ct', public.tao_pipeline(pg_temp.v('crm'), pg_temp.v('ct'), null, null, null));
  assert pg_temp.pl('t1') = pg_temp.v('p_ct') and pg_temp.pl('t2') = pg_temp.v('p_tb'), 'pipeline công ty không kéo thẻ Tủ bếp';
  -- xoá pipeline Tủ bếp → thẻ về pipeline công ty
  perform public.xoa_pipeline(pg_temp.v('p_tb'));
  assert pg_temp.pl('t2') = pg_temp.v('p_ct'), 'xoá pipeline loại: thẻ về pipeline công ty';
  -- sao chép tới chỗ không loại: thay đúng pipeline công ty
  assert public.sao_chep_pipeline(pg_temp.v('mac_dinh'), pg_temp.v('ct'), null, null) = pg_temp.v('p_ct'), 'sao chép tới pipeline công ty';
end $$;
reset role;

-- thẻ nối "tay:ldvc": nhận loại của thẻ nguồn, sinh lại bộ việc theo loại (thẻ vừa tạo trong giao dịch, chưa việc nào xong)
do $$ begin
  assert (select array_agg(tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('t3')) = '{"Việc C"}', 'trước: bộ công ty';
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, nguon_duoc_xem) values (pg_temp.v('t2'), pg_temp.v('t3'), 'tay:ldvc', 'tom_tat');
  assert public.phan_loai_the(pg_temp.v('t3')) = 'Tủ bếp', 'nhận loại của thẻ nguồn';
  assert (select array_agg(tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('t3')) = '{"Việc TB"}', 'sau: bộ Tủ bếp';
  -- thẻ đích đã có loại thì giữ (nguồn Cửa → đích Tủ bếp)
  update public.ban_ghi set truong = pg_temp.loai('Cửa') where id = pg_temp.v('t3');
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, nguon_duoc_xem) values (pg_temp.v('t3'), pg_temp.v('t2'), 'tay:ldvc', 'tom_tat');
  assert public.phan_loai_the(pg_temp.v('t2')) = 'Tủ bếp', 'giữ loại đã chọn';
end $$;

-- hàm nội bộ khoá
select pg_temp.la('00000000-0000-0000-0000-000000292003');
do $$ begin
  begin perform public.phan_loai_cua(pg_temp.v('crm'), '{}'); raise exception 'LỖI: gọi phan_loai_cua'; exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
