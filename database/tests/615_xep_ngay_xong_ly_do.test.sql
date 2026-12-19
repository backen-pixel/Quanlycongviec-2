-- Kiểm 615 (CHÉO CÔNG TY): quản đốc xưởng đổi ngày xong đã xếp phải ghi lý do → nhật ký có lý do, Sale giữ deal được báo;
--   xếp lần đầu / không đổi: không cần lý do, không báo; Sale (không có quyền xếp) bị chặn; gọi thẳng dat_ngay_xong_kh bị thu quyền. Dữ liệu như 612. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005840' || x)::uuid, 'u584' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000584a01', 'h-603', 'H584');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000584c01', '30000000-0000-0000-0000-000000584a01', 'ban584', 'Bán 603'),
  ('10000000-0000-0000-0000-000000584c02', '30000000-0000-0000-0000-000000584a01', 'xuong584', 'Xưởng 603'),
  ('10000000-0000-0000-0000-000000584c03', '30000000-0000-0000-0000-000000584a01', 'lapa584', 'Lắp A 603'),
  ('10000000-0000-0000-0000-000000584c04', '30000000-0000-0000-0000-000000584a01', 'lapb584', 'Lắp B 603');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000584c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000584c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000584c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000584c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000584a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005840' || x)::uuid, '30000000-0000-0000-0000-000000584a01', ('00000000-0000-0000-0000-0000005840' || x)::uuid, 'NV 603-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000584001', '10000000-0000-0000-0000-000000584c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000584002', '10000000-0000-0000-0000-000000584c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000584003', '10000000-0000-0000-0000-000000584c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000584004', '10000000-0000-0000-0000-000000584c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000584005', '10000000-0000-0000-0000-000000584c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000584006', '10000000-0000-0000-0000-000000584c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000584a01', '20000000-0000-0000-0000-000000584001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000584c01'), ('xuong', '10000000-0000-0000-0000-000000584c02'),
  ('lapa', '10000000-0000-0000-0000-000000584c03'), ('lapb', '10000000-0000-0000-0000-000000584c04'),
  ('qd', '20000000-0000-0000-0000-000000584003'), ('dp', '20000000-0000-0000-0000-000000584004'), ('dp2', '20000000-0000-0000-0000-000000584005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000584a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000584b01', '30000000-0000-0000-0000-000000584a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 603',
   '20000000-0000-0000-0000-000000584002', '20000000-0000-0000-0000-000000584002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000584b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000584002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(13) where id = pg_temp.v('sx');   -- xưởng đã xếp xong ngày 13; lấy hàng ngày 15

-- ── QUẢN ĐỐC xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000584003');
do $$ begin
  assert pg_temp.loi(format('select public.xep_ngay_xong(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(12), '')) like 'Ghi lý do đổi ngày xưởng xong%', 'đổi ngày đã xếp phải có lý do';
  assert pg_temp.loi(format('select public.xep_ngay_xong(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(16), 'Thiếu ván')) like 'Ngày xong % sau ngày lấy hàng%', 'vẫn chặn sau ngày lấy hàng';
  perform public.xep_ngay_xong(pg_temp.v('sx'), pg_temp.ngay(12), 'Ván về sớm');
  assert (pg_temp.bg('sx')).ngay_xong_kh = pg_temp.ngay(12), 'đã đổi ngày';
  perform public.xep_ngay_xong(pg_temp.v('sx'), pg_temp.ngay(12), null);   -- không đổi: không cần lý do
  assert pg_temp.loi(format('select public.dat_ngay_xong_kh(%L, %L)', pg_temp.v('sx'), pg_temp.ngay(11))) like 'permission denied%', 'không gọi thẳng hàm cũ';
  perform public.xep_ngay_xong(pg_temp.v('sx'), null, 'Chờ khách chốt màu');   -- bỏ xếp cũng là đổi
  perform public.xep_ngay_xong(pg_temp.v('sx'), pg_temp.ngay(10), null);       -- xếp lần đầu: không cần lý do
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000584002' and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like '%đổi ngày xưởng xong%') = 2, 'Sale được báo 2 lần (đổi ngày + bỏ xếp), không báo khi xếp lần đầu / không đổi';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000584002' and noi_dung like '%→ bỏ xếp — Chờ khách chốt màu%'), 'tin bỏ xếp có lý do';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id::text = pg_temp.v('sx')::text and ly_do = 'Đổi ngày xưởng xong: Ván về sớm'), 'nhật ký có lý do';
  assert coalesce(current_setting('app.ly_do', true), '') = '', 'trả lại app.ly_do';
end $$;

-- ── SALE: không có quyền xếp lệnh xưởng (đi đường đề nghị 612) ──
select pg_temp.la('00000000-0000-0000-0000-000000584002');
do $$ begin
  assert pg_temp.loi(format('select public.xep_ngay_xong(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(11), 'Khách gấp')) like 'Cần quyền "Xếp kế hoạch sản xuất"%', 'Sale bị chặn';
end $$;

rollback;
