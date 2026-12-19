-- Kiểm 616 (CHÉO CÔNG TY): deal vào chặng Cọc → một việc 'Xác nhận phiếu thu cọc' cho người chốt tiền công ty bán (không trùng khi vào lại);
--   thẻ Lắp đặt (công ty lắp khác) kết thúc thắng: deal đã thu đủ → không sinh; còn phải thu → một việc 'Lập hoá đơn đợt cuối'; tin chỉ tới người công ty deal.
--   Lưới trục chính xếp hai việc vào luồng Công nợ. Dữ liệu như 612. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005850' || x)::uuid, 'u585' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000585a01', 'h-604', 'H585');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000585c01', '30000000-0000-0000-0000-000000585a01', 'ban585', 'Bán 604'),
  ('10000000-0000-0000-0000-000000585c02', '30000000-0000-0000-0000-000000585a01', 'xuong585', 'Xưởng 604'),
  ('10000000-0000-0000-0000-000000585c03', '30000000-0000-0000-0000-000000585a01', 'lapa585', 'Lắp A 604'),
  ('10000000-0000-0000-0000-000000585c04', '30000000-0000-0000-0000-000000585a01', 'lapb585', 'Lắp B 604');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000585c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000585c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000585c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000585c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000585a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005850' || x)::uuid, '30000000-0000-0000-0000-000000585a01', ('00000000-0000-0000-0000-0000005850' || x)::uuid, 'NV 604-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000585001', '10000000-0000-0000-0000-000000585c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000585002', '10000000-0000-0000-0000-000000585c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000585003', '10000000-0000-0000-0000-000000585c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000585004', '10000000-0000-0000-0000-000000585c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000585005', '10000000-0000-0000-0000-000000585c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000585006', '10000000-0000-0000-0000-000000585c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000585a01', '20000000-0000-0000-0000-000000585001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000585c01'), ('xuong', '10000000-0000-0000-0000-000000585c02'),
  ('lapa', '10000000-0000-0000-0000-000000585c03'), ('lapb', '10000000-0000-0000-0000-000000585c04'),
  ('qd', '20000000-0000-0000-0000-000000585003'), ('dp', '20000000-0000-0000-0000-000000585004'), ('dp2', '20000000-0000-0000-0000-000000585005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000585a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000585b01', '30000000-0000-0000-0000-000000585a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 604',
   '20000000-0000-0000-0000-000000585002', '20000000-0000-0000-0000-000000585002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000585b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000585002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(13) where id = pg_temp.v('sx');   -- xưởng đã xếp xong ngày 13; lấy hàng ngày 15

-- cột CRM: d1 (deal thường đầu tiên) gắn cờ Cọc; deal2 bắt đầu ở cột lead đầu tiên
insert into t select 'l1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'ld_thang', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_thang', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set chang_truc = 'coc' where id = pg_temp.v('d1');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000585b02', '30000000-0000-0000-0000-000000585a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('l1'), 2, 'Deal cọc 604',
   '20000000-0000-0000-0000-000000585002', '20000000-0000-0000-0000-000000585002');
insert into t values ('deal2', '50000000-0000-0000-0000-000000585b02');

do $$ begin
  -- B2: vào chặng Cọc → một việc, người chốt tiền (quản trị công ty bán); vào lại không trùng
  update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = pg_temp.v('deal2');
  update public.ban_ghi set buoc_id = pg_temp.v('l1') where id = pg_temp.v('deal2');
  update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = pg_temp.v('deal2');
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('deal2') and viec_he_thong = 'kt_coc') = 1, 'một việc cọc, không trùng';
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('deal2') and viec_he_thong = 'kt_coc') = '20000000-0000-0000-0000-000000585001',
    'giao người chốt tiền công ty bán, không giao Sale';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000585001' and noi_dung like 'Xác nhận phiếu thu cọc: %') = 1, 'báo người chốt tiền một lần';
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('deal2') and viec_he_thong = 'kt_hd_cuoi'), 'chưa có việc hoá đơn cuối';

  -- B4: xưởng xong trước (cổng Lắp đặt tạm); deal đã thu đủ → Lắp đặt xong không sinh việc
  update public.ban_ghi set buoc_id = pg_temp.v('sx_thang'), ket_thuc_luc = now() where id = pg_temp.v('sx');
  insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien) values
    ('60000000-0000-0000-0000-000000585d01', '30000000-0000-0000-0000-000000585a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 1, 'da_thu', 100000000);
  insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000585d01', 100000000, pg_temp.ngay(0));
  update public.ban_ghi set buoc_id = pg_temp.v('ld_thang'), ket_thuc_luc = now() where id = pg_temp.v('ld');
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('deal') and viec_he_thong = 'kt_hd_cuoi'), 'đã thu đủ: không sinh';

  -- còn phải thu (thêm hoá đơn chưa thu) → mở lại rồi xong lần nữa → một việc trên deal
  perform set_config('app.ly_do', 'Thử 604: mở lại để lắp lần nữa', true);
  update public.ban_ghi set buoc_id = pg_temp.v('ld_dau'), ket_thuc_luc = null where id = pg_temp.v('ld');
  insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien) values
    ('30000000-0000-0000-0000-000000585a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 2, 'chua_thu', 5000000);
  update public.ban_ghi set buoc_id = pg_temp.v('ld_thang'), ket_thuc_luc = now() where id = pg_temp.v('ld');
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('deal') and viec_he_thong = 'kt_hd_cuoi') = 1, 'còn phải thu: một việc trên deal';
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('deal') and viec_he_thong = 'kt_hd_cuoi') = '20000000-0000-0000-0000-000000585001', 'người chốt tiền công ty bán';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id in (pg_temp.v('dp'), pg_temp.v('qd')) and noi_dung like 'Lập hoá đơn đợt cuối%'), 'không báo người công ty lắp / xưởng';
  assert not exists (select 1 from public.thong_bao where noi_dung like 'Lập hoá đơn đợt cuối%' and noi_dung ~ '[0-9]{4,}'), 'tin không ghi số tiền';
end $$;

-- 643 (soát PR #36): deal thua kéo vào cột Huỷ — cột này kế thừa chặng "Cọc" của cột có cờ phía trước — KHÔNG sinh việc cọc
reset role;
insert into t select 'd_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and loai = 'huy' and dang_hoat_dong order by thu_tu desc limit 1;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000585b03', '30000000-0000-0000-0000-000000585a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('l1'), 3, 'Deal thua 643',
   '20000000-0000-0000-0000-000000585002', '20000000-0000-0000-0000-000000585002');
do $$ begin
  assert public.chang_truc_cua_cot(pg_temp.v('d_huy')) = 'coc', 'dựng đúng: cột Huỷ kế thừa chặng Cọc';
  update public.ban_ghi set buoc_id = pg_temp.v('d_huy') where id = '50000000-0000-0000-0000-000000585b03';
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = '50000000-0000-0000-0000-000000585b03' and viec_he_thong = 'kt_coc'),
    'deal thua vào cột Huỷ: không sinh việc cọc';
  update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = '50000000-0000-0000-0000-000000585b03';
  assert exists (select 1 from public.ban_ghi_viec where ban_ghi_id = '50000000-0000-0000-0000-000000585b03' and viec_he_thong = 'kt_coc'),
    'vào đúng cột Cọc thì vẫn sinh việc';
end $$;

-- lưới trục chính (Sale của deal xem): hai việc kế toán vào luồng Công nợ đúng chặng
select pg_temp.la('00000000-0000-0000-0000-000000585002');
do $$ declare v jsonb; begin
  v := public.luoi_truc_du_an(pg_temp.v('deal2'));
  assert (select count(*) from jsonb_each(v -> 'viec') e where e.value = '{"chang":"coc","luong":"tien"}') = 1, 'việc cọc ở chặng Cọc, luồng tiền — ' || v::text;
  v := public.luoi_truc_du_an(pg_temp.v('deal'));
  assert (select count(*) from jsonb_each(v -> 'viec') e where e.value = '{"chang":"cho_thu_tien","luong":"tien"}') = 1, 'việc hoá đơn cuối ở Chờ thu tiền — ' || v::text;
end $$;

rollback;
