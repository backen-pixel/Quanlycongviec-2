-- Kiểm 543: đơn làm lại có hạng mục; đơn lắp lần 2 xong ở xưởng vẫn "đang chờ" ở thẻ Lắp đặt; đơn lắp riêng qua đường Đơn phát sinh báo Sale +
--   điều phối; tin đổi ngày lắp 2 đưa ngày lên đầu; nhắc tiếp nhận cho quản đốc khi Sale giữ thẻ. Fixture chép từ test 535 (535 → 543). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005430' || x)::uuid, 'u543' || x || '@t.local' from unnest(array['02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000543a01', 'h-543', 'H543');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000543c01', '30000000-0000-0000-0000-000000543a01', 'ban543', 'Bán 543'),
  ('10000000-0000-0000-0000-000000543c02', '30000000-0000-0000-0000-000000543a01', 'xuong543', 'Xưởng 543'),
  ('10000000-0000-0000-0000-000000543c03', '30000000-0000-0000-0000-000000543a01', 'lapa543', 'Lắp A 543'),
  ('10000000-0000-0000-0000-000000543c04', '30000000-0000-0000-0000-000000543a01', 'lapb543', 'Lắp B 543');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000543c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000543c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000543c03'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000543c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000543a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005430' || x)::uuid, '30000000-0000-0000-0000-000000543a01', ('00000000-0000-0000-0000-0000005430' || x)::uuid, 'NV 543-' || x, '2024-01-01'
from unnest(array['02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000543002', '10000000-0000-0000-0000-000000543c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000543003', '10000000-0000-0000-0000-000000543c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000543004', '10000000-0000-0000-0000-000000543c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000543005', '10000000-0000-0000-0000-000000543c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000543007', '10000000-0000-0000-0000-000000543c03', 'doi_lap', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000543a01'), ('ban', '10000000-0000-0000-0000-000000543c01'), ('xuong', '10000000-0000-0000-0000-000000543c02'), ('lapa', '10000000-0000-0000-0000-000000543c03'), ('lapb', '10000000-0000-0000-0000-000000543c04'),
  ('sale', '20000000-0000-0000-0000-000000543002'), ('qd', '20000000-0000-0000-0000-000000543003'), ('dp', '20000000-0000-0000-0000-000000543004'), ('dp2', '20000000-0000-0000-0000-000000543005'), ('doi', '20000000-0000-0000-0000-000000543007');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 543', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Tủ bếp 543';
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
create function pg_temp.ps(p_ghi text) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false, 'ghi_chu', p_ghi, 'muc', 'thieu_hang', 'can_xuong', false) $$;
grant execute on function pg_temp.ps(text) to authenticated;

-- Sale bàn giao (lắp +20), lên kế hoạch lắp; đội lắp báo 3 sự cố thiếu hàng
select pg_temp.la('00000000-0000-0000-0000-000000543002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
select pg_temp.la('00000000-0000-0000-0000-000000543007');
do $$ begin
  insert into t values ('sc1', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu cánh tủ trên số 3')));
  insert into t values ('sc2', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu tay nắm')));
  insert into t values ('sc3', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Sai màu nẹp')));
  -- quyền không đổi: đội lắp không tạo được, kể cả khi có ngày
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(40))) like 'Cần quyền "Đơn phát sinh%', 'đội lắp không tạo đơn làm lại';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000543005');
do $$ begin
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(40))) like 'Cần quyền%', 'CHÉO: Lắp B không tạo đơn làm lại';
end $$;
reset role;
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('dp'), pg_temp.v('sale'), pg_temp.v('doi'));


-- ── 1. Quản đốc tạo đơn làm lại từ sự cố, có hạng mục + ngày lắp 2 ──
select pg_temp.la('00000000-0000-0000-0000-000000543003');
do $$ begin
  insert into t values ('con1', public.tao_don_lam_lai(pg_temp.v('sc1'), 'Làm lại 2 tấm', pg_temp.ngay(40),
    '[{"ten": "Cánh tủ trên số 3", "so_luong": 2, "don_vi": "tấm"}]'::jsonb));
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.ban_ghi_dong where ban_ghi_id = pg_temp.v('con1') and ten = 'Cánh tủ trên số 3' and so_luong = 2), 'đơn làm lại có hạng mục';
  assert (pg_temp.bg('con1')).lap_rieng and (pg_temp.bg('con1')).ngay_lap = pg_temp.ngay(40), 'ngày lắp 2';
end $$;
set constraints all immediate;   -- trigger hoãn chạy ngay trong giao dịch thử
do $$ begin
  assert pg_temp.so_tin('sale', 'Ngày lắp lần 2: %') = 0, 'đường sự cố đã báo (535), trigger không báo lần nữa';
end $$;
set constraints all deferred;

-- ── 2. Đơn xong ở xưởng (cột thắng) vẫn nằm ở "đang chờ" của thẻ Lắp đặt, có da_xong + ngày lắp 2 ──
update public.ban_ghi set buoc_id = (select id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1),
  ket_thuc_luc = now() where id = pg_temp.v('con1');
do $$ declare e jsonb; begin
  select x into e from jsonb_array_elements(public.viec_mo_lap(pg_temp.v('ld')) -> 'don_cho') x where (x ->> 'id')::uuid = pg_temp.v('con1');
  assert e is not null and (e ->> 'da_xong')::boolean and (e ->> 'ngay_lap_2')::date = pg_temp.ngay(40), 'đơn lắp 2 xong vẫn chờ: ' || coalesce(e::text, '-');
end $$;

-- ── 3. Đơn phát sinh có ngày lắp riêng (không từ sự cố) → Sale + điều phối Lắp A được báo; tin đưa ngày lên đầu ──
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('dp'), pg_temp.v('sale'));
select pg_temp.la('00000000-0000-0000-0000-000000543003');
do $$ begin
  insert into t values ('con2', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', jsonb_build_object('tieu_de', 'Đổi màu cánh 543', 'ngay_lap', pg_temp.ngay(45))));
end $$;
reset role;
set constraints all immediate;
do $$ begin
  assert pg_temp.so_tin('sale', 'Ngày lắp lần 2: %') = 1, 'Sale được báo ngày lắp 2';
  assert pg_temp.so_tin('dp', 'Ngày lắp lần 2: %') = 1, 'điều phối Lắp A được báo';
end $$;
set constraints all deferred;
select pg_temp.la('00000000-0000-0000-0000-000000543003');
do $$ begin perform public.dat_ngay_lap_rieng(pg_temp.v('con2'), pg_temp.ngay(46), 'Khách hẹn lại 543'); end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('sale', 'Ngày lắp lần 2 đổi % → % — Khách hẹn lại 543%') = 1, 'tin đổi ngày: ngày + lý do lên đầu';
end $$;

-- ── 4. Thẻ SX chờ tiếp nhận do Sale giữ → quản đốc được nhắc một lần ──
update public.ban_ghi set phu_trach_id = pg_temp.v('sale'), tiep_nhan_luc = null, tao_luc = now() - interval '3 days' where id = pg_temp.v('sx');
delete from public.thong_bao where nhan_vien_id = pg_temp.v('qd');
do $$ begin
  assert public.nhac_tiep_nhan_quan_ly() >= 1, 'có nhắc';
  assert pg_temp.so_tin('qd', 'Chưa ai tiếp nhận thẻ %') >= 1, 'quản đốc nhận tin';
  assert public.nhac_tiep_nhan_quan_ly() = 0, 'không nhắc lại';
  assert not has_function_privilege('authenticated', 'public.nhac_tiep_nhan_quan_ly()', 'execute'), 'chỉ thợ chạy nền';
end $$;

rollback;
