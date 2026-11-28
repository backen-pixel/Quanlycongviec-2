-- Kiểm 235: bộ nhiệm vụ Lead / Deal (Khách chung Deal). Thẻ mới sinh cả bộ Lead (giai đoạn sau ở trạng thái chờ, không người, không hạn,
--   không vào Việc của tôi); vào giai đoạn → kích hoạt (hạn, người phụ trách hiện tại, báo); sang Deal sinh bộ Deal gồm cả giai đoạn Khách;
--   không sinh việc cột huỷ; bù thiếu theo cả bộ; hàm nội bộ khoá. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002350' || x)::uuid, 'u235' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000235a01', 'h-235', 'H235');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000235c01', '30000000-0000-0000-0000-000000235a01', 'ct235', 'Công ty 235');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000235c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000235a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002350' || x)::uuid, '30000000-0000-0000-0000-000000235a01', ('00000000-0000-0000-0000-0000002350' || x)::uuid, 'NV 235-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000235001', '10000000-0000-0000-0000-000000235c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000235002', '10000000-0000-0000-0000-000000235c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000235003', '10000000-0000-0000-0000-000000235c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000235004', '10000000-0000-0000-0000-000000235c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000235a01', '20000000-0000-0000-0000-000000235001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000235c01'), ('qt', '20000000-0000-0000-0000-000000235001'),
  ('nv1', '20000000-0000-0000-0000-000000235002'), ('nv2', '20000000-0000-0000-0000-000000235003'), ('nv3', '20000000-0000-0000-0000-000000235004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000235a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');


-- QT lưu bộ Lead (b_1, b_2, cột huỷ b_4) và bộ Deal (b_5 deal, b_8 khách)
select pg_temp.la('00000000-0000-0000-0000-000000235001');
do $$ begin
  insert into t values ('l1', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Chào khách')));
  insert into t values ('l2', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'Khảo sát', 'han_ngay', 3)));
  insert into t values ('l4', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_4'), 'tieu_de', 'Ghi lý do loại')));
  insert into t values ('d5', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_5'), 'tieu_de', 'Gửi báo giá',
    'han_ngay', 2, 'nguoi_lam_id', pg_temp.v('nv2'))));
  insert into t values ('k8', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_8'), 'tieu_de', 'Chăm sóc', 'han_ngay', 5)));
  assert (select nhom from public.module_buoc where id = pg_temp.v('b_2')) = 'lead' and (select nhom from public.module_buoc where id = pg_temp.v('b_5')) = 'deal'
     and (select nhom from public.module_buoc where id = pg_temp.v('b_8')) = 'khach', 'giai đoạn mẫu có nhóm lead / deal / khach';

  -- thẻ mới (phụ trách QT) → sinh cả bộ Lead: b_1 đang làm, b_2 chờ; không sinh cột huỷ, không sinh bộ Deal
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C1"}'));
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1')) = 2, 'bộ Lead: 2 việc';
  assert (select not cho_giai_doan and nguoi_lam_id = pg_temp.v('qt') from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('l1')), 'việc giai đoạn hiện tại đang làm';
  assert (select cho_giai_doan and han is null and nguoi_lam_id is null from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('l2')), 'việc giai đoạn sau đang chờ';
  assert public.dem_viec_mau_thieu(pg_temp.v('c1')) = 0, 'không thiếu';
  assert not exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) e where e ->> 'tieu_de' = 'Khảo sát'), 'việc chờ không vào Việc của tôi';
  assert (select bool_or((e ->> 'cho_giai_doan')::boolean) from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v('c1'))) e), 'ds trả cờ chờ';
end $$;
reset role;
update public.ban_ghi set phu_trach_id = pg_temp.v('nv1') where id = pg_temp.v('c1');

select pg_temp.la('00000000-0000-0000-0000-000000235001');
do $$ declare v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  -- vào b_2 → kích hoạt "Khảo sát": hạn +3, người = phụ trách hiện tại, có báo
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_2'));
  assert (select not cho_giai_doan and han = v_hom_nay + 3 and nguoi_lam_id = pg_temp.v('nv1')
          from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('l2')), 'kích hoạt: hạn, người';
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1')) = 2, 'chưa sinh bộ Deal';

  -- qua cột có cờ chuyển Deal → vào pipeline Deal: sinh bộ Deal (chung Khách); báo giá đang làm, chăm sóc chờ
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_3'));
  assert (select nhom from public.module_buoc s join public.ban_ghi b on b.buoc_id = s.id where b.id = pg_temp.v('c1')) = 'deal', 'đã sang Deal';
  assert (select not cho_giai_doan and han = v_hom_nay + 2 and nguoi_lam_id = pg_temp.v('nv2')
          from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('d5')), 'bộ Deal: báo giá đang làm, người cụ thể';
  assert (select cho_giai_doan from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('k8')), 'bộ Deal gồm giai đoạn Khách, đang chờ';

  -- tới Khách mới → kích hoạt chăm sóc; xoá rồi bù
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_8'));
  assert (select not cho_giai_doan and han = v_hom_nay + 5 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('k8')), 'kích hoạt ở Khách';
  perform public.xoa_viec_ban_ghi((select id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('k8')));
  assert public.dem_viec_mau_thieu(pg_temp.v('c1')) = 1, 'thiếu 1';
  assert public.bu_viec_mau(pg_temp.v('c1')) = 1 and public.bu_viec_mau(pg_temp.v('c1')) = 0, 'bù đúng một lần';
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('l4')), 'không sinh việc cột huỷ';
end $$;
reset role;
-- thông báo đọc ngoài RLS (người gửi không thấy thông báo của người nhận)
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and noi_dung like 'Bạn có việc mới: Khảo sát%') = 1, 'báo một lần khi kích hoạt';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv2') and noi_dung like 'Bạn có việc mới: Gửi báo giá%') = 1, 'báo người cụ thể';
  assert (select count(*) from public.thong_bao where noi_dung like 'Bạn có việc mới: Chăm sóc%') = 2, 'việc chờ không báo lúc sinh: một lần khi kích hoạt + một lần khi bù lại';
end $$;

-- người dùng thường không gọi được hàm nội bộ
select pg_temp.la('00000000-0000-0000-0000-000000235003');
do $$ begin
  begin perform public.ma_bo_viec(pg_temp.v('c1')); raise exception 'LỖI: gọi ma_bo_viec'; exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
