-- Kiểm 417: hạn chốt của khách trên deal — Sale thêm / sửa / đánh dấu chốt / xoá; quá hạn thì nhắc phụ trách deal một lần mỗi hạn;
--   CHÉO CÔNG TY: xưởng và đội lắp công ty khác không xem, không sửa; không đặt ở thẻ Sản xuất. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004170' || x)::uuid, 'u417' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000417a01', 'h-417', 'H417');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000417c01', '30000000-0000-0000-0000-000000417a01', 'ban417', 'Bán 417'),
  ('10000000-0000-0000-0000-000000417c02', '30000000-0000-0000-0000-000000417a01', 'xuong417', 'Xưởng 417'),
  ('10000000-0000-0000-0000-000000417c03', '30000000-0000-0000-0000-000000417a01', 'lapa417', 'Lắp A 417'),
  ('10000000-0000-0000-0000-000000417c04', '30000000-0000-0000-0000-000000417a01', 'lapb417', 'Lắp B 417');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000417c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000417c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000417c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000417c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000417a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004170' || x)::uuid, '30000000-0000-0000-0000-000000417a01', ('00000000-0000-0000-0000-0000004170' || x)::uuid, 'NV 417-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000417001', '10000000-0000-0000-0000-000000417c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000417002', '10000000-0000-0000-0000-000000417c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000417003', '10000000-0000-0000-0000-000000417c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000417004', '10000000-0000-0000-0000-000000417c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000417005', '10000000-0000-0000-0000-000000417c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000417006', '10000000-0000-0000-0000-000000417c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000417a01', '20000000-0000-0000-0000-000000417001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000417c01'), ('xuong', '10000000-0000-0000-0000-000000417c02'),
  ('lapa', '10000000-0000-0000-0000-000000417c03'), ('lapb', '10000000-0000-0000-0000-000000417c04'),
  ('qd', '20000000-0000-0000-0000-000000417003'), ('dp', '20000000-0000-0000-0000-000000417004'), ('dp2', '20000000-0000-0000-0000-000000417005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000417a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000417b01', '30000000-0000-0000-0000-000000417a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 417',
   '20000000-0000-0000-0000-000000417002', '20000000-0000-0000-0000-000000417002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000417b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000417002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

-- ── Sale ghi mốc khách phải chốt ──
select pg_temp.la('00000000-0000-0000-0000-000000417002');
do $$ begin
  assert pg_temp.loi(format('select public.luu_han_chot_khach(%L, null, %L, null, null)', pg_temp.v('deal'), 'Chốt màu cánh')) = 'Chọn hạn khách phải chốt', 'bắt hạn';
  assert pg_temp.loi(format('select public.luu_han_chot_khach(%L, null, %L, %L, null)', pg_temp.v('deal'), 'x', pg_temp.ngay(3))) = 'Nội dung khách cần chốt 2–200 ký tự', 'bắt nội dung';
  insert into t values ('h1', public.luu_han_chot_khach(pg_temp.v('deal'), null, 'Chốt màu cánh', pg_temp.ngay(-2), null));
  insert into t values ('h2', public.luu_han_chot_khach(pg_temp.v('deal'), null, 'Duyệt bản vẽ', pg_temp.ngay(3), null));
  assert (select count(*) from public.ds_han_chot_khach(pg_temp.v('deal'))) = 2, 'thấy 2 mốc';
  assert (select qua_han from public.ds_han_chot_khach(pg_temp.v('deal')) where id = pg_temp.v('h1')), 'mốc quá hạn';
  assert not (select qua_han from public.ds_han_chot_khach(pg_temp.v('deal')) where id = pg_temp.v('h2')), 'mốc chưa tới hạn';
end $$;

-- CHÉO CÔNG TY: quản đốc xưởng (có thẻ Sản xuất của deal) không xem, không sửa mốc của deal; không đặt mốc ở thẻ Sản xuất
select pg_temp.la('00000000-0000-0000-0000-000000417003');
do $$ begin
  assert pg_temp.loi(format('select count(*) from public.ds_han_chot_khach(%L)', pg_temp.v('deal'))) like 'Không có quyền xem%', 'xưởng không xem';
  assert pg_temp.loi(format('select public.luu_han_chot_khach(%L, %L, null, %L, null)', pg_temp.v('deal'), pg_temp.v('h1'), pg_temp.ngay(9))) like 'Không có quyền sửa%', 'xưởng không sửa';
  assert pg_temp.loi(format('select public.xoa_han_chot_khach(%L)', pg_temp.v('h1'))) like 'Không có quyền sửa%', 'xưởng không xoá';
  assert pg_temp.loi(format('select public.luu_han_chot_khach(%L, null, %L, %L, null)', pg_temp.v('sx'), 'Chốt kính', pg_temp.ngay(3))) = 'Hạn chốt của khách đặt ở deal', 'chỉ ở deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000417005');
do $$ begin
  assert pg_temp.loi(format('select count(*) from public.ds_han_chot_khach(%L)', pg_temp.v('deal'))) like 'Không có quyền xem%', 'đội lắp B không xem';
end $$;

-- ── nhắc PM: mỗi mốc một lần cho mỗi hạn ──
reset role;
do $$ begin
  assert public.nhac_han_chot_khach() = 1, 'nhắc mốc quá hạn';
  assert public.nhac_han_chot_khach() = 0, 'không nhắc trùng';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000417002' and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Khách chưa chốt "Chốt màu cánh" — quá hạn%') = 1, 'báo phụ trách deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000417002');
do $$ begin perform public.luu_han_chot_khach(pg_temp.v('deal'), pg_temp.v('h1'), null, pg_temp.ngay(-1), null); end $$;
reset role;
do $$ begin assert public.nhac_han_chot_khach() = 1, 'đổi hạn thì nhắc lại'; end $$;

-- khách chốt (trễ), xoá mốc
select pg_temp.la('00000000-0000-0000-0000-000000417002');
do $$ begin
  perform public.luu_han_chot_khach(pg_temp.v('deal'), pg_temp.v('h1'), null, null, true);
  assert (select xong_luc is not null and tre and not qua_han and noi_dung = 'Chốt màu cánh' from public.ds_han_chot_khach(pg_temp.v('deal')) where id = pg_temp.v('h1')), 'đã chốt, trễ hạn';
  perform public.xoa_han_chot_khach(pg_temp.v('h2'));
  assert (select count(*) from public.ds_han_chot_khach(pg_temp.v('deal'))) = 1, 'xoá mốc';
  perform public.luu_han_chot_khach(pg_temp.v('deal'), pg_temp.v('h1'), null, null, false);
  assert (select xong_luc is null from public.ds_han_chot_khach(pg_temp.v('deal')) where id = pg_temp.v('h1')), 'bỏ đánh dấu đã chốt';
end $$;

rollback;
