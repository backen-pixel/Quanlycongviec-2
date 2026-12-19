-- Kiểm 404: Sale nhắc thẻ Sản xuất / Lắp đặt công ty khác trong chuỗi deal của mình (tin có tên dự án + lời nhắn); Sale khác và công ty lắp khác
--   bị chặn; không tự nhắc mình; tự nhắc hạn thẻ SX / LĐ cho phụ trách, thẻ SX / LĐ quá hạn báo thêm PM (mở deal), không gửi trùng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004040' || x)::uuid, 'u404' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000404a01', 'h-404', 'H404');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000404c01', '30000000-0000-0000-0000-000000404a01', 'ban404', 'Bán 404'),
  ('10000000-0000-0000-0000-000000404c02', '30000000-0000-0000-0000-000000404a01', 'xuong404', 'Xưởng 404'),
  ('10000000-0000-0000-0000-000000404c03', '30000000-0000-0000-0000-000000404a01', 'lapa404', 'Lắp A 404'),
  ('10000000-0000-0000-0000-000000404c04', '30000000-0000-0000-0000-000000404a01', 'lapb404', 'Lắp B 404');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000404c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000404c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000404c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000404c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000404a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004040' || x)::uuid, '30000000-0000-0000-0000-000000404a01', ('00000000-0000-0000-0000-0000004040' || x)::uuid, 'NV 404-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000404001', '10000000-0000-0000-0000-000000404c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000404002', '10000000-0000-0000-0000-000000404c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000404003', '10000000-0000-0000-0000-000000404c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000404004', '10000000-0000-0000-0000-000000404c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000404005', '10000000-0000-0000-0000-000000404c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000404006', '10000000-0000-0000-0000-000000404c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000404a01', '20000000-0000-0000-0000-000000404001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000404c01'), ('xuong', '10000000-0000-0000-0000-000000404c02'),
  ('lapa', '10000000-0000-0000-0000-000000404c03'), ('lapb', '10000000-0000-0000-0000-000000404c04'),
  ('qd', '20000000-0000-0000-0000-000000404003'), ('dp', '20000000-0000-0000-0000-000000404004'), ('dp2', '20000000-0000-0000-0000-000000404005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000404a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000404b01', '30000000-0000-0000-0000-000000404a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 404',
   '20000000-0000-0000-0000-000000404002', '20000000-0000-0000-0000-000000404002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000404b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000404002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

-- ── 1. Sale nhắc thẻ Sản xuất / Lắp đặt công ty khác ──
reset role;
insert into t values ('sale', '20000000-0000-0000-0000-000000404002');
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('qd'), pg_temp.v('dp'), pg_temp.v('sale'));
select pg_temp.la('00000000-0000-0000-0000-000000404002');
do $$ begin
  assert public.nhac_chuoi(pg_temp.v('sx'), ' Gấp giúp em ') = 1, 'Sale nhắc xưởng';
  assert public.nhac_chuoi(pg_temp.v('ld'), null) = 1, 'Sale nhắc đơn vị lắp';
  assert pg_temp.loi(format('select public.nhac_chuoi(%L, null)', pg_temp.v('deal'))) = 'Bạn đang phụ trách thẻ này', 'không tự nhắc mình';
  assert pg_temp.loi(format('select public.nhac_chuoi(%L, %L)', pg_temp.v('sx'), repeat('a', 301))) = 'Lời nhắn tối đa 300 ký tự', 'lời nhắn dài';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx')
          and noi_dung like 'NV 404-02 nhắc bạn (dự án [CRM — Kinh doanh #1] Tủ bếp 404): [Sản xuất #1] Tủ bếp 404 — hạn __/__/____ — Gấp giúp em') = 1, 'xưởng nhận tin có tên dự án + lời nhắn';   -- 466: hạn cột = ngày hoàn thiện
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('dp') and ban_ghi_id = pg_temp.v('ld')) = 1, 'đơn vị lắp nhận tin';
end $$;
-- chéo: Sale khác (không bàn giao được deal), điều phối công ty lắp khác
select pg_temp.la('00000000-0000-0000-0000-000000404006');
do $$ begin
  assert pg_temp.loi(format('select public.nhac_chuoi(%L, null)', pg_temp.v('sx'))) = 'Không có quyền nhắc thẻ này', 'Sale khác bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000404005');
do $$ begin
  assert pg_temp.loi(format('select public.nhac_chuoi(%L, null)', pg_temp.v('sx'))) = 'Không có quyền nhắc thẻ này', 'công ty lắp khác bị chặn';
end $$;

-- ── 2. Tự nhắc hạn thẻ Sản xuất / Lắp đặt + báo PM ──
reset role;
update public.ban_ghi set han_chot = pg_temp.ngay(-2) where id = pg_temp.v('sx');
update public.ban_ghi set han_chot = pg_temp.ngay(1) where id = pg_temp.v('ld');
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('qd'), pg_temp.v('dp'), pg_temp.v('sale'));
select public.nhac_han_crm();
select public.nhac_han_crm();   -- lượt hai không gửi trùng
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx') and noi_dung like 'Thẻ quá hạn%') = 1, 'quản đốc nhận thẻ SX quá hạn, một lần';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('dp') and ban_ghi_id = pg_temp.v('ld') and noi_dung like 'Thẻ đến hạn ngày mai%') = 1, 'đơn vị lắp nhận sắp hạn';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Dự án [CRM — Kinh doanh #1] Tủ bếp 404: thẻ Sản xuất quá hạn%') = 1, 'PM được báo thẻ SX quá hạn, mở deal, một lần';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and noi_dung like '%Lắp đặt quá hạn%'), 'sắp hạn thì chưa báo PM quá hạn (410 báo sắp hạn riêng)';
end $$;

rollback;
