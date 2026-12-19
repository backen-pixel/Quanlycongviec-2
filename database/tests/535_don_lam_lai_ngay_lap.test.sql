-- Kiểm 535: nút "Tạo đơn làm lại" từ sự cố nhận ngày lắp lần 2 — đơn mới có ngày lắp riêng (520), không dời theo deal; để trống thì như 495
--   (theo deal); ngày đã qua bị chặn; tin báo kèm ngày; quyền không đổi (đội lắp, Lắp B không tạo được); chữ ký cũ không còn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005350' || x)::uuid, 'u535' || x || '@t.local' from unnest(array['02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000535a01', 'h-535', 'H535');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000535c01', '30000000-0000-0000-0000-000000535a01', 'ban535', 'Bán 535'),
  ('10000000-0000-0000-0000-000000535c02', '30000000-0000-0000-0000-000000535a01', 'xuong535', 'Xưởng 535'),
  ('10000000-0000-0000-0000-000000535c03', '30000000-0000-0000-0000-000000535a01', 'lapa535', 'Lắp A 535'),
  ('10000000-0000-0000-0000-000000535c04', '30000000-0000-0000-0000-000000535a01', 'lapb535', 'Lắp B 535');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000535c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000535c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000535c03'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000535c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000535a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005350' || x)::uuid, '30000000-0000-0000-0000-000000535a01', ('00000000-0000-0000-0000-0000005350' || x)::uuid, 'NV 535-' || x, '2024-01-01'
from unnest(array['02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000535002', '10000000-0000-0000-0000-000000535c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000535003', '10000000-0000-0000-0000-000000535c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000535004', '10000000-0000-0000-0000-000000535c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000535005', '10000000-0000-0000-0000-000000535c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000535007', '10000000-0000-0000-0000-000000535c03', 'doi_lap', '2024-01-01');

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
insert into t values ('hst', '30000000-0000-0000-0000-000000535a01'), ('ban', '10000000-0000-0000-0000-000000535c01'), ('xuong', '10000000-0000-0000-0000-000000535c02'), ('lapa', '10000000-0000-0000-0000-000000535c03'), ('lapb', '10000000-0000-0000-0000-000000535c04'),
  ('sale', '20000000-0000-0000-0000-000000535002'), ('qd', '20000000-0000-0000-0000-000000535003'), ('dp', '20000000-0000-0000-0000-000000535004'), ('dp2', '20000000-0000-0000-0000-000000535005'), ('doi', '20000000-0000-0000-0000-000000535007');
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
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 535', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Tủ bếp 535';
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
create function pg_temp.ps(p_ghi text) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false, 'ghi_chu', p_ghi, 'muc', 'thieu_hang', 'can_xuong', false) $$;
grant execute on function pg_temp.ps(text) to authenticated;

-- Sale bàn giao (lắp +20), lên kế hoạch lắp; đội lắp báo 3 sự cố thiếu hàng
select pg_temp.la('00000000-0000-0000-0000-000000535002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
select pg_temp.la('00000000-0000-0000-0000-000000535007');
do $$ begin
  insert into t values ('sc1', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu cánh tủ trên số 3')));
  insert into t values ('sc2', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu tay nắm')));
  insert into t values ('sc3', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Sai màu nẹp')));
  -- quyền không đổi: đội lắp không tạo được, kể cả khi có ngày
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(40))) like 'Cần quyền "Đơn phát sinh%', 'đội lắp không tạo đơn làm lại';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000535005');
do $$ begin
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(40))) like 'Cần quyền%', 'CHÉO: Lắp B không tạo đơn làm lại';
end $$;
reset role;
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('dp'), pg_temp.v('sale'), pg_temp.v('doi'));

-- ── 1. Quản đốc tạo đơn làm lại có ngày lắp lần 2 = +40 → ngày riêng; ngày đã qua bị chặn; để trống → theo deal như 495 ──
select pg_temp.la('00000000-0000-0000-0000-000000535003');
do $$ begin
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(-1))) like 'Ngày lắp / hạn đã qua%', 'ngày lắp lần 2 đã qua: chặn';
  insert into t values ('con1', public.tao_don_lam_lai(pg_temp.v('sc1'), 'Làm lại cánh số 3', pg_temp.ngay(40)));
  insert into t values ('con2', public.tao_don_lam_lai(pg_temp.v('sc2')));
  insert into t values ('con3', public.tao_don_lam_lai(pg_temp.v('sc3'), null, null));
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(41))) = 'Sự cố này đã có đơn làm lại', 'không tạo hai lần';
end $$;
reset role;
do $$ begin
  assert (select don_lam_lai_id from public.ban_ghi_phat_sinh where id = pg_temp.v('sc1')) = pg_temp.v('con1'), 'đơn nối với sự cố';
  assert (pg_temp.bg('con1')).ngay_lap = pg_temp.ngay(40) and (pg_temp.bg('con1')).lap_rieng and (pg_temp.bg('con1')).tieu_de = 'Làm lại cánh số 3',
    'đơn có ngày lắp riêng: ' || coalesce((pg_temp.bg('con1')).ngay_lap::text, 'null');
  assert (pg_temp.bg('con1')).han_chot <= pg_temp.ngay(40) and (pg_temp.bg('con1')).han_chot > pg_temp.ngay(20), 'hạn xưởng tính theo ngày lắp lần 2';
  assert (pg_temp.bg('con2')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('con2')).lap_rieng is null, 'không nhập ngày: theo deal như 495';
  assert (pg_temp.bg('con3')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('con3')).lap_rieng is null, 'ngày null: theo deal';
  assert pg_temp.so_tin('dp', 'Đã tạo đơn làm lại %Thiếu cánh tủ trên số 3. Ngày lắp lần 2: ' || to_char(pg_temp.ngay(40), 'DD/MM/YYYY')) = 1, 'tin điều phối kèm ngày lắp lần 2';
  assert pg_temp.so_tin('sale', 'Đã tạo đơn làm lại %Ngày lắp lần 2:%') = 1 and pg_temp.so_tin('doi', 'Đã tạo đơn làm lại %Ngày lắp lần 2:%') = 1, 'Sale + đội nhận tin';
  assert pg_temp.so_tin('dp', 'Đã tạo đơn làm lại %Thiếu tay nắm') = 1, 'không ngày: tin như 495';
end $$;

-- ── 2. Sale dời ngày lắp deal sang +25: đơn có ngày riêng giữ +40, đơn theo deal dời ──
select pg_temp.la('00000000-0000-0000-0000-000000535002');
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(25), 'Khách xin dời', 'khach'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('con1')).ngay_lap = pg_temp.ngay(40), 'đơn làm lại có ngày riêng không dời theo deal';
  assert (pg_temp.bg('con2')).ngay_lap = pg_temp.ngay(25), 'đơn làm lại không ngày riêng dời theo deal';
  assert to_regprocedure('public.tao_don_lam_lai(uuid,text)') is null, 'chữ ký cũ đã bỏ (không mơ hồ khi gọi 2 tham số)';
  assert not has_function_privilege('anon', coalesce(to_regprocedure('public.tao_don_lam_lai(uuid,text,date,jsonb)'), to_regprocedure('public.tao_don_lam_lai(uuid,text,date)'))::text, 'execute'), 'anon không gọi được';
end $$;

rollback;
