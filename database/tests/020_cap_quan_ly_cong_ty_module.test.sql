-- Kiểm 020: 6 cấp quản lý (phòng ban > khu vực trong phòng ban > nhóm > nhân viên) và công ty ↔ module. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- A20: phòng KD (khu vực HCM, CT) và SX (HCM).
--   PB = QL phòng KD · KV = QL khu vực HCM trong KD · KV0 = QL khu vực HCM không gắn phòng · NH = QL nhóm (KD, HCM)
--   N1 = NV KD-HCM do NH quản lý · N2 = NV KD-CT · N3 = NV SX-HCM · AD = quản trị HST
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000200' || x)::uuid, 'u20' || x || '@t.local'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000020a01', 'h-020', 'H20'),
  ('30000000-0000-0000-0000-000000020a02', 'h-020b', 'H20B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000020a01', '30000000-0000-0000-0000-000000020a01', 'A20', 'A20'),
  ('10000000-0000-0000-0000-000000020b01', '30000000-0000-0000-0000-000000020a02', 'B20', 'B20');
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000020a01', '10000000-0000-0000-0000-000000020a01', 'Kinh doanh'),
  ('40000000-0000-0000-0000-000000020a02', '10000000-0000-0000-0000-000000020a01', 'Sản xuất');
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('50000000-0000-0000-0000-000000020a01', '10000000-0000-0000-0000-000000020a01', 'HCM'),
  ('50000000-0000-0000-0000-000000020a02', '10000000-0000-0000-0000-000000020a01', 'Cần Thơ');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000200' || x)::uuid, '30000000-0000-0000-0000-000000020a01', ('00000000-0000-0000-0000-0000000200' || x)::uuid, '20-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, phong_ban_id, khu_vuc_id, quan_ly_id, tu_ngay) values
  ('20000000-0000-0000-0000-000000020001', '10000000-0000-0000-0000-000000020a01', 'quan_ly_phong_ban', '40000000-0000-0000-0000-000000020a01', null, null, '2024-01-01'),
  ('20000000-0000-0000-0000-000000020002', '10000000-0000-0000-0000-000000020a01', 'quan_ly_khu_vuc', '40000000-0000-0000-0000-000000020a01', '50000000-0000-0000-0000-000000020a01', null, '2024-01-01'),
  ('20000000-0000-0000-0000-000000020003', '10000000-0000-0000-0000-000000020a01', 'quan_ly_khu_vuc', null, '50000000-0000-0000-0000-000000020a01', null, '2024-01-01'),
  ('20000000-0000-0000-0000-000000020004', '10000000-0000-0000-0000-000000020a01', 'quan_ly_nhom', '40000000-0000-0000-0000-000000020a01', '50000000-0000-0000-0000-000000020a01', null, '2024-01-01'),
  ('20000000-0000-0000-0000-000000020005', '10000000-0000-0000-0000-000000020a01', 'nhan_vien', '40000000-0000-0000-0000-000000020a01', '50000000-0000-0000-0000-000000020a01', '20000000-0000-0000-0000-000000020004', '2024-01-01'),
  ('20000000-0000-0000-0000-000000020006', '10000000-0000-0000-0000-000000020a01', 'nhan_vien', '40000000-0000-0000-0000-000000020a01', '50000000-0000-0000-0000-000000020a02', null, '2024-01-01'),
  ('20000000-0000-0000-0000-000000020007', '10000000-0000-0000-0000-000000020a01', 'nhan_vien', '40000000-0000-0000-0000-000000020a02', '50000000-0000-0000-0000-000000020a01', null, '2024-01-01'),
  ('20000000-0000-0000-0000-000000020008', '10000000-0000-0000-0000-000000020a01', 'nhan_vien', null, null, null, '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000020a01', '20000000-0000-0000-0000-000000020008');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01' and ma = 'crm';

do $$ begin
  assert (select count(*) from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01'
          and ma in ('quan_ly_phong_ban', 'quan_ly_khu_vuc', 'quan_ly_nhom')) = 3, 'HST mới có 3 vai trò quản lý';
  assert (select ten from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01' and ma = 'quan_tri') = 'Quản lý công ty', 'đổi tên';
  assert (select pham_vi from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01'
          and vai_tro = 'quan_ly_khu_vuc' and quyen = 'crm.xem') = 'khu_vuc', 'QL khu vực: crm.xem phạm vi khu vực';
  assert not exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01'
          and vai_tro like 'quan_ly_%' and quyen in ('nhan_vien.xem_rieng_tu', 'nhan_vien.sua', 'nhan_vien.tai_khoan')), 'quản lý không mặc định xem lương / sửa hồ sơ';
  assert (select count(*) from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000020a01') = 6, 'công ty mới vào mọi khối chức năng: CRM, Sản xuất, LĐVC + Không gian chung, Sự kiện, Kế hoạch (170; Marketing ở khối chung)';
end $$;

-- ── Mỗi nhân viên tạo một cơ hội của mình (phòng ban / khu vực lấy theo vị trí) ──
select pg_temp.la('00000000-0000-0000-0000-000000020005');
select public.tao_ban_ghi('10000000-0000-0000-0000-000000020a01', (select v from t where k = 'crm'), '{"tieu_de": "N1 KD-HCM"}');
select pg_temp.la('00000000-0000-0000-0000-000000020006');
select public.tao_ban_ghi('10000000-0000-0000-0000-000000020a01', (select v from t where k = 'crm'), '{"tieu_de": "N2 KD-CT"}');
select pg_temp.la('00000000-0000-0000-0000-000000020007');
select public.tao_ban_ghi('10000000-0000-0000-0000-000000020a01', (select v from t where k = 'crm'), '{"tieu_de": "N3 SX-HCM"}');

create function pg_temp.thay() returns text language sql as $$ select string_agg(tieu_de, ',' order by tieu_de) from public.ban_ghi $$;
select pg_temp.la('00000000-0000-0000-0000-000000020001');
do $$ begin assert pg_temp.thay() = 'N1 KD-HCM,N2 KD-CT', 'QL phòng KD thấy cả phòng: ' || coalesce(pg_temp.thay(), '-'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020002');
do $$ begin
  assert pg_temp.thay() = 'N1 KD-HCM', 'QL khu vực HCM trong KD chỉ thấy KD∩HCM: ' || coalesce(pg_temp.thay(), '-');
  assert public.trong_pham_vi('10000000-0000-0000-0000-000000020a01', 'nghi_phep.duyet', '20000000-0000-0000-0000-000000020005',
         '40000000-0000-0000-0000-000000020a01', '50000000-0000-0000-0000-000000020a01', null), 'duyệt nghỉ N1';
  assert not public.trong_pham_vi('10000000-0000-0000-0000-000000020a01', 'nghi_phep.duyet', '20000000-0000-0000-0000-000000020007',
         '40000000-0000-0000-0000-000000020a02', '50000000-0000-0000-0000-000000020a01', null), 'không duyệt N3 (khác phòng)';
  assert not public.trong_pham_vi('10000000-0000-0000-0000-000000020a01', 'nghi_phep.duyet', '20000000-0000-0000-0000-000000020006',
         '40000000-0000-0000-0000-000000020a01', '50000000-0000-0000-0000-000000020a02', null), 'không duyệt N2 (khác khu vực)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020003');
do $$ begin assert pg_temp.thay() = 'N1 KD-HCM,N3 SX-HCM', 'QL khu vực không gắn phòng thấy cả khu vực: ' || coalesce(pg_temp.thay(), '-'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020004');
do $$ begin
  assert pg_temp.thay() = 'N1 KD-HCM', 'QL nhóm thấy người mình quản lý: ' || coalesce(pg_temp.thay(), '-');
  assert public.trong_pham_vi('10000000-0000-0000-0000-000000020a01', 'nghi_phep.duyet', '20000000-0000-0000-0000-000000020005',
         null, null, '20000000-0000-0000-0000-000000020004'), 'QL nhóm duyệt nghỉ người mình quản lý';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020005');
do $$ begin
  assert pg_temp.thay() = 'N1 KD-HCM', 'nhân viên chỉ thấy của mình';
  assert (select count(*) from public.nhan_vien where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01') = 8, 'vẫn thấy hồ sơ đồng nghiệp';
end $$;

-- ── Công ty ↔ module, qua KHỐI (031): công ty rời Khối Kinh doanh thì mất CRM ──
insert into t select 'kd', id from public.khoi where he_sinh_thai_id = '30000000-0000-0000-0000-000000020a01' and ma = 'kinh_doanh';
select pg_temp.la('00000000-0000-0000-0000-000000020001');
do $$ begin
  begin perform public.dat_khoi((select v from t where k = 'kd'), null, '{}');
    raise exception 'LỖI: QL phòng ban đổi khối'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020008');
do $$ begin
  begin perform public.dat_khoi((select v from t where k = 'kd'), null, array['10000000-0000-0000-0000-000000020b01'::uuid]);
    raise exception 'LỖI: gắn công ty HST khác'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.dat_khoi((select v from t where k = 'kd'), null, '{}');
  assert (select count(*) from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000020a01') = 3, 'rời Khối Kinh doanh: còn Sản xuất, LĐVC, Sự kiện (170, khối LĐVC)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020005');
do $$ begin
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000020a01', (select v from t where k = 'crm'), '{"tieu_de": "x"}');
    raise exception 'LỖI: tạo bản ghi khi công ty không dùng module'; exception when insufficient_privilege then null; end;
  assert pg_temp.thay() = 'N1 KD-HCM', 'bản ghi cũ vẫn xem được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000020008');
select public.dat_khoi((select v from t where k = 'kd'), null, array['10000000-0000-0000-0000-000000020a01'::uuid]);
reset role;
do $$ begin
  assert (select count(*) from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000020a01') = 6, 'vào lại Khối Kinh doanh: có lại CRM';
  assert (select count(*) from public.nhat_ky where bang = 'cong_ty_module' and cong_ty_id = '10000000-0000-0000-0000-000000020a01'
          and hanh_dong = 'DELETE') = 3, 'bỏ module có nhật ký (CRM, Không gian chung, Kế hoạch — 170)';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
