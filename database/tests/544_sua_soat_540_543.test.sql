-- Kiểm 544: the_trong_du_an chỉ trả thẻ người gọi xem được (chéo công ty); đơn làm lại đã xong không chặn nghiệm thu; đổi công ty ghi nhật ký giá cũ;
--   hạng mục làm lại phải là mảng. Fixture chép từ test 535 (535 → 544). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005440' || x)::uuid, 'u544' || x || '@t.local' from unnest(array['02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000544a01', 'h-544', 'H544');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000544c01', '30000000-0000-0000-0000-000000544a01', 'ban544', 'Bán 544'),
  ('10000000-0000-0000-0000-000000544c02', '30000000-0000-0000-0000-000000544a01', 'xuong544', 'Xưởng 544'),
  ('10000000-0000-0000-0000-000000544c03', '30000000-0000-0000-0000-000000544a01', 'lapa544', 'Lắp A 544'),
  ('10000000-0000-0000-0000-000000544c04', '30000000-0000-0000-0000-000000544a01', 'lapb544', 'Lắp B 544');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000544c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000544c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000544c03'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000544c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000544a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005440' || x)::uuid, '30000000-0000-0000-0000-000000544a01', ('00000000-0000-0000-0000-0000005440' || x)::uuid, 'NV 544-' || x, '2024-01-01'
from unnest(array['02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000544002', '10000000-0000-0000-0000-000000544c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000544003', '10000000-0000-0000-0000-000000544c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000544004', '10000000-0000-0000-0000-000000544c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000544005', '10000000-0000-0000-0000-000000544c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000544007', '10000000-0000-0000-0000-000000544c03', 'doi_lap', '2024-01-01');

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
insert into t values ('hst', '30000000-0000-0000-0000-000000544a01'), ('ban', '10000000-0000-0000-0000-000000544c01'), ('xuong', '10000000-0000-0000-0000-000000544c02'), ('lapa', '10000000-0000-0000-0000-000000544c03'), ('lapb', '10000000-0000-0000-0000-000000544c04'),
  ('sale', '20000000-0000-0000-0000-000000544002'), ('qd', '20000000-0000-0000-0000-000000544003'), ('dp', '20000000-0000-0000-0000-000000544004'), ('dp2', '20000000-0000-0000-0000-000000544005'), ('doi', '20000000-0000-0000-0000-000000544007');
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
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 544', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Tủ bếp 544';
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
create function pg_temp.ps(p_ghi text) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false, 'ghi_chu', p_ghi, 'muc', 'thieu_hang', 'can_xuong', false) $$;
grant execute on function pg_temp.ps(text) to authenticated;

-- Sale bàn giao (lắp +20), lên kế hoạch lắp; đội lắp báo 3 sự cố thiếu hàng
select pg_temp.la('00000000-0000-0000-0000-000000544002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
select pg_temp.la('00000000-0000-0000-0000-000000544007');
do $$ begin
  insert into t values ('sc1', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu cánh tủ trên số 3')));
  insert into t values ('sc2', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu tay nắm')));
  insert into t values ('sc3', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Sai màu nẹp')));
  -- quyền không đổi: đội lắp không tạo được, kể cả khi có ngày
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(40))) like 'Cần quyền "Đơn phát sinh%', 'đội lắp không tạo đơn làm lại';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000544005');
do $$ begin
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, %L)', pg_temp.v('sc1'), pg_temp.ngay(40))) like 'Cần quyền%', 'CHÉO: Lắp B không tạo đơn làm lại';
end $$;
reset role;
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('dp'), pg_temp.v('sale'), pg_temp.v('doi'));


-- ── 1. the_trong_du_an: người Lắp B (không xem được thẻ LĐ của Lắp A) bị chặn; điều phối Lắp A chỉ nhận thẻ mình xem được ──
select pg_temp.la('00000000-0000-0000-0000-000000544005');
do $$ begin
  assert pg_temp.loi(format('select public.the_trong_du_an(%L)', pg_temp.v('ld'))) is not null, 'CHÉO: Lắp B không xem được thẻ → chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000544004');
do $$ declare v jsonb := public.the_trong_du_an(pg_temp.v('ld')); begin
  assert not exists (select 1 from jsonb_array_elements(v) e where not public.co_quyen_ban_ghi((e ->> 'id')::uuid, 'xem')),
    'CHÉO: chỉ thẻ người gọi xem được: ' || v::text;
  assert not exists (select 1 from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('sx')) or public.co_quyen_ban_ghi(pg_temp.v('sx'), 'xem'),
    'không lộ thẻ Sản xuất của xưởng';
end $$;
reset role;

-- ── 2. Đơn làm lại có ngày lắp 2 đã xong ở xưởng: vẫn ở danh sách, không tính là việc mở chặn nghiệm thu ──
select pg_temp.la('00000000-0000-0000-0000-000000544003');
do $$ begin
  insert into t values ('con1', public.tao_don_lam_lai(pg_temp.v('sc1'), 'Làm lại 544', pg_temp.ngay(40)));
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L, null, null, %L::jsonb)', pg_temp.v('sc2'), '{"ten": "x"}')) like 'Hạng mục làm lại phải là danh sách%', 'hạng mục không phải mảng: chặn';
end $$;
reset role;
do $$ begin
  assert public.viec_mo_lap_chu(public.viec_mo_lap(pg_temp.v('ld'))) like '%đơn làm lại%', 'đơn chưa xong: còn chặn';
end $$;
update public.ban_ghi set buoc_id = (select id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1),
  ket_thuc_luc = now() where id = pg_temp.v('con1');
do $$ begin
  assert exists (select 1 from jsonb_array_elements(public.viec_mo_lap(pg_temp.v('ld')) -> 'don_cho') e where (e ->> 'id')::uuid = pg_temp.v('con1')), 'vẫn ở danh sách đang chờ';
  assert coalesce(public.viec_mo_lap_chu(public.viec_mo_lap(pg_temp.v('ld'))), '') not like '%đơn làm lại%', 'đơn đã xong không chặn nghiệm thu';
end $$;

-- ── 3. Thẻ Lắp đặt đổi công ty: giá cũ ghi nhật ký rồi mới xoá ──
insert into public.ban_ghi_nhay_cam (ban_ghi_id, gia_tri) values (pg_temp.v('ld'), 3500000) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
select set_config('app.ly_do', 'Đổi đơn vị lắp 544', true);
update public.ban_ghi set cong_ty_id = pg_temp.v('lapb') where id = pg_temp.v('ld');
do $$ begin
  assert not exists (select 1 from public.ban_ghi_nhay_cam where ban_ghi_id = pg_temp.v('ld')), 'giá cũ đã xoá';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_nhay_cam' and ban_ghi_id = pg_temp.v('ld')::text and hanh_dong = 'DELETE'
                 and (truoc ->> 'gia_tri')::numeric = 3500000 and cong_ty_id = pg_temp.v('lapa') and ly_do = 'Đổi đơn vị lắp 544'), 'nhật ký giữ giá cũ + lý do';
end $$;

rollback;
