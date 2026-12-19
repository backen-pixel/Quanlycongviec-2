-- Kiểm 445 (CHÉO CÔNG TY): trang Hạn — mốc sắp tới, đề nghị tôi đã gửi, lịch sử gia hạn. Mỗi người chỉ thấy thẻ mình xem được;
--   đội lắp công ty khác, Sale khác không thấy gì. Dựng dữ liệu như test 415. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004450' || x)::uuid, 'u445' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000445a01', 'h-445', 'H445');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000445c01', '30000000-0000-0000-0000-000000445a01', 'ban445', 'Bán 445'),
  ('10000000-0000-0000-0000-000000445c02', '30000000-0000-0000-0000-000000445a01', 'xuong445', 'Xưởng 445'),
  ('10000000-0000-0000-0000-000000445c03', '30000000-0000-0000-0000-000000445a01', 'lapa445', 'Lắp A 445'),
  ('10000000-0000-0000-0000-000000445c04', '30000000-0000-0000-0000-000000445a01', 'lapb445', 'Lắp B 445');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000445c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000445c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000445c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000445c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000445a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004450' || x)::uuid, '30000000-0000-0000-0000-000000445a01', ('00000000-0000-0000-0000-0000004450' || x)::uuid, 'NV 445-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000445001', '10000000-0000-0000-0000-000000445c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000445002', '10000000-0000-0000-0000-000000445c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000445003', '10000000-0000-0000-0000-000000445c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000445004', '10000000-0000-0000-0000-000000445c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000445005', '10000000-0000-0000-0000-000000445c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000445006', '10000000-0000-0000-0000-000000445c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000445a01', '20000000-0000-0000-0000-000000445001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000445c01'), ('xuong', '10000000-0000-0000-0000-000000445c02'),
  ('lapa', '10000000-0000-0000-0000-000000445c03'), ('lapb', '10000000-0000-0000-0000-000000445c04'),
  ('qd', '20000000-0000-0000-0000-000000445003'), ('dp', '20000000-0000-0000-0000-000000445004'), ('dp2', '20000000-0000-0000-0000-000000445005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000445a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000445b01', '30000000-0000-0000-0000-000000445a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 445',
   '20000000-0000-0000-0000-000000445002', '20000000-0000-0000-0000-000000445002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000445b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000445002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set han_chot = pg_temp.ngay(10) where id = pg_temp.v('sx');
update public.ban_ghi set han_chot = pg_temp.ngay(14) where id = pg_temp.v('ld');
update public.ban_ghi set han_chot = pg_temp.ngay(-2) where id = pg_temp.v('deal');   -- deal đã thắng: hạn thẻ không tính
insert into public.han_chot_khach (he_sinh_thai_id, ban_ghi_id, noi_dung, han) values
  ('30000000-0000-0000-0000-000000445a01', pg_temp.v('deal'), 'Chốt màu cánh', pg_temp.ngay(-1)),
  ('30000000-0000-0000-0000-000000445a01', pg_temp.v('deal'), 'Chốt mặt đá', pg_temp.ngay(40));

-- ── 1. Mốc sắp tới ──
select pg_temp.la('00000000-0000-0000-0000-000000445002');   -- Sale phụ trách deal
do $$ begin
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('ban'), 7)) = 1, 'Sale: một mốc trong 7 ngày (hạn chốt khách quá hạn)';
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('ban'), 7) where loai = 'han_khach' and noi_dung = 'Chốt màu cánh' and cua_toi and phan = 'crm') = 1, 'Sale thấy hạn chốt của khách';
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('ban'), 60)) = 2, 'mở rộng 60 ngày thấy mốc xa';
  assert pg_temp.loi(format('select public.ds_han_sap_toi(%L, 61)', pg_temp.v('ban'))) = 'Số ngày sắp tới từ 0 đến 60', 'giới hạn ngày';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445003');   -- quản đốc xưởng
do $$ begin
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('xuong'), 14) where loai = 'han_the' and phan = 'san_xuat' and ngay = pg_temp.ngay(10)) = 1, 'xưởng thấy hạn thẻ SX';
  assert not exists (select 1 from public.ds_han_sap_toi(pg_temp.v('ban'), 60)), 'xưởng không thấy hạn chốt khách của deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445004');   -- điều phối lắp A
do $$ begin
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('lapa'), 20) where loai = 'lay_hang' and ngay = pg_temp.ngay(15)) = 1, 'đội lắp thấy ngày lấy hàng';
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('lapa'), 20) where loai = 'ngay_lap' and ngay = pg_temp.ngay(20)) = 1, 'đội lắp thấy ngày lắp';
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('lapa'), 20) where loai = 'han_the' and ngay = pg_temp.ngay(14)) = 1, 'đội lắp thấy hạn thẻ LĐ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445005');   -- điều phối lắp B (công ty khác)
do $$ begin
  assert not exists (select 1 from public.ds_han_sap_toi(pg_temp.v('lapa'), 60)), 'lắp B không thấy mốc của lắp A';
  assert not exists (select 1 from public.ds_han_sap_toi(pg_temp.v('xuong'), 60)), 'lắp B không thấy mốc của xưởng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445006');   -- Sale khác
do $$ begin
  assert not exists (select 1 from public.ds_han_sap_toi(pg_temp.v('ban'), 60)), 'Sale khác không thấy deal không phụ trách';
end $$;

-- ── 2. Đề nghị tôi đã gửi + lịch sử gia hạn ──
select pg_temp.la('00000000-0000-0000-0000-000000445002');
do $$ begin
  insert into t values ('dn1', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(12), 'Khách đổi màu cánh', 'khach'));
  assert (select count(*) from public.ds_de_nghi_toi_gui() where id = pg_temp.v('dn1') and trang_thai = 'cho' and the_gui = pg_temp.v('deal') and module_ma = 'crm') = 1, 'Sale thấy đề nghị mình gửi';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445003');
do $$ begin
  assert not exists (select 1 from public.ds_de_nghi_toi_gui()), 'người duyệt không thấy ở mục tôi gửi';
  perform public.duyet_de_nghi_doi_han(pg_temp.v('dn1'), true, null);
  insert into t values ('dn2', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(25), 'Thiếu ván nhập', 'noi_bo'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445002');
do $$ begin
  assert (select count(*) from public.ds_de_nghi_toi_gui() where id = pg_temp.v('dn1') and trang_thai = 'duyet' and nguoi_duyet = 'NV 445-03') = 1, 'Sale thấy đã duyệt + người duyệt';
  perform public.duyet_de_nghi_doi_han(pg_temp.v('dn2'), true, null);
  assert (select count(*) from public.lich_su_gia_han(pg_temp.v('ban'), 30)) = 1, 'Sale: một lần dời ngày lắp trên deal';
  assert (select count(*) from public.lich_su_gia_han(pg_temp.v('ban'), 30) where ly_do like 'Dời ngày lắp (nội bộ): %' and tu = pg_temp.ngay(20) and sang = pg_temp.ngay(25) and nguoi = 'NV 445-02') = 1, 'dòng dời ngày lắp đủ từ / sang / người';
  assert pg_temp.loi(format('select public.lich_su_gia_han(%L, 0)', pg_temp.v('ban'))) = 'Khoảng xem từ 1 đến 366 ngày', 'giới hạn khoảng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445003');
do $$ begin
  -- thẻ SX: một lần gia hạn có lý do; lần hạn đổi theo ngày lắp mới (lý do "Dời ngày lắp") không đếm lại
  assert (select count(*) from public.lich_su_gia_han(pg_temp.v('xuong'), 30)) = 1, 'xưởng: một lần gia hạn';
  assert (select count(*) from public.lich_su_gia_han(pg_temp.v('xuong'), 30) where phan = 'san_xuat' and tu = pg_temp.ngay(10) and sang = pg_temp.ngay(12)
          and ly_do = 'Gia hạn (khách): Đề nghị của NV 445-02: Khách đổi màu cánh') = 1, 'dòng gia hạn đúng';
  assert not exists (select 1 from public.lich_su_gia_han(pg_temp.v('ban'), 30)), 'xưởng không thấy lịch sử deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000445005');
do $$ begin
  assert not exists (select 1 from public.lich_su_gia_han(pg_temp.v('xuong'), 30)), 'lắp B không thấy lịch sử xưởng';
  assert not exists (select 1 from public.lich_su_gia_han(pg_temp.v('lapa'), 30)), 'lắp B không thấy lịch sử lắp A';
  assert not exists (select 1 from public.ds_de_nghi_toi_gui()), 'lắp B không có đề nghị';
end $$;

reset role;
rollback;
