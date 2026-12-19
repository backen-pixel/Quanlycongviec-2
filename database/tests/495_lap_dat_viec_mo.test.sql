-- Kiểm 495: sự cố thiếu hàng → xưởng xác nhận tạo đơn làm lại (đội lắp không tự tạo); hạn nhận hàng đánh dấu; giao không thành (đếm lần,
--   xoá ngày lấy cũ, lùi trước cổng, báo xưởng khi hàng về xưởng); nghiệm thu chặn mềm khi còn đơn làm lại / sự cố mở, vượt bằng lý do;
--   CHÉO CÔNG TY: điều phối Lắp B không xem / ghi trên thẻ của Lắp A. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A, phụ trách thẻ) · 05 ĐP2 (lắp B) · 07 ĐỘI LẮP (lắp A, tham gia)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004950' || x)::uuid, 'u495' || x || '@t.local' from unnest(array['01','02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000495a01', 'h-495', 'H495');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000495c01', '30000000-0000-0000-0000-000000495a01', 'ban495', 'Bán 495'),
  ('10000000-0000-0000-0000-000000495c02', '30000000-0000-0000-0000-000000495a01', 'xuong495', 'Xưởng 495'),
  ('10000000-0000-0000-0000-000000495c03', '30000000-0000-0000-0000-000000495a01', 'lapa495', 'Lắp A 495'),
  ('10000000-0000-0000-0000-000000495c04', '30000000-0000-0000-0000-000000495a01', 'lapb495', 'Lắp B 495');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000495c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000495c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000495c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000495c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000495a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004950' || x)::uuid, '30000000-0000-0000-0000-000000495a01', ('00000000-0000-0000-0000-0000004950' || x)::uuid, 'NV 495-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000495001', '10000000-0000-0000-0000-000000495c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000495002', '10000000-0000-0000-0000-000000495c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000495003', '10000000-0000-0000-0000-000000495c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000495004', '10000000-0000-0000-0000-000000495c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000495005', '10000000-0000-0000-0000-000000495c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000495007', '10000000-0000-0000-0000-000000495c03', 'doi_lap', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000495a01', '20000000-0000-0000-0000-000000495001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000495c01'), ('xuong', '10000000-0000-0000-0000-000000495c02'),
  ('lapa', '10000000-0000-0000-0000-000000495c03'), ('lapb', '10000000-0000-0000-0000-000000495c04'),
  ('qd', '20000000-0000-0000-0000-000000495003'), ('sale', '20000000-0000-0000-0000-000000495002'), ('doi', '20000000-0000-0000-0000-000000495007'),
  ('dp', '20000000-0000-0000-0000-000000495004'), ('dp2', '20000000-0000-0000-0000-000000495005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000495a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_thang', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_lich', id from public.module_buoc where module_id = pg_temp.v('ldvc') and ten = 'Lên lịch giao';
insert into t select 'ld_vc', id from public.module_buoc where module_id = pg_temp.v('ldvc') and ten = 'Vận chuyển';
insert into t select 'ld_lap', id from public.module_buoc where module_id = pg_temp.v('ldvc') and ten = 'Lắp đặt';
insert into t select 'ld_thang', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thang' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000495b01', '30000000-0000-0000-0000-000000495a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 495',
   '20000000-0000-0000-0000-000000495002', '20000000-0000-0000-0000-000000495002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000495b01');

select pg_temp.la('00000000-0000-0000-0000-000000495002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
update public.ban_ghi set buoc_id = pg_temp.v('sx_thang'), ket_thuc_luc = now() where id = pg_temp.v('sx');   -- xưởng đã xong
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
create function pg_temp.ps(p_ghi text) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false, 'ghi_chu', p_ghi, 'muc', 'thieu_hang') $$;
grant execute on function pg_temp.ps(text) to authenticated;

-- ── 1. Điều phối đưa thẻ tới cột Lắp đặt; đội báo 2 sự cố thiếu hàng (một trong hạn nhận hàng, một sau hạn) ──
select pg_temp.la('00000000-0000-0000-0000-000000495004');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_vc'), null);
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_lap'), null);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000495007');
do $$ begin insert into t values ('sc1', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu cánh tủ trên số 3'))); end $$;
reset role;
select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);   -- chạy như hệ thống: trigger 296 bỏ qua
update public.ban_ghi set ngay_giao = pg_temp.ngay(-1), gio_giao = '08:00' where id = pg_temp.v('ld');   -- lấy hàng hôm qua
update public.module_buoc set cong_giao_hang = true where id = pg_temp.v('ld_vc');   -- cổng ở cột Vận chuyển (thẻ đã qua)
select pg_temp.la('00000000-0000-0000-0000-000000495007');
do $$ begin insert into t values ('sc2', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('Thiếu tay nắm, phát hiện hôm sau'))); end $$;
reset role;
do $$ begin
  assert (select sau_han_nhan from public.ban_ghi_phat_sinh where id = pg_temp.v('sc1')) = false, 'ghi trong hạn nhận hàng';
  assert (select sau_han_nhan from public.ban_ghi_phat_sinh where id = pg_temp.v('sc2')) = true, 'ghi sau hạn nhận hàng (2 giờ sau giờ lấy)';
end $$;

-- ── 2. Xưởng thấy sự cố chờ, xác nhận tạo đơn làm lại; đội lắp không tự tạo ──
select pg_temp.la('00000000-0000-0000-0000-000000495007');
do $$ begin
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L)', pg_temp.v('sc1'))) like 'Cần quyền "Đơn phát sinh%', 'đội lắp không tạo đơn làm lại';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000495003');
do $$ declare v jsonb := public.su_co_cho_xuong(pg_temp.v('sx')); begin
  assert jsonb_array_length(v) = 2 and (v -> 0 ->> 'tao_duoc')::boolean and v -> 0 ->> 'ghi_chu' = 'Thiếu cánh tủ trên số 3', 'xưởng thấy 2 sự cố chờ: ' || v::text;
  insert into t values ('con1', public.tao_don_lam_lai(pg_temp.v('sc1')));
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L)', pg_temp.v('sc1'))) = 'Sự cố này đã có đơn làm lại', 'không tạo hai lần';
  assert jsonb_array_length(public.su_co_cho_xuong(pg_temp.v('sx'))) = 1, 'còn 1 sự cố chờ';
end $$;
reset role;
do $$ begin
  assert (select don_lam_lai_id from public.ban_ghi_phat_sinh where id = pg_temp.v('sc1')) = pg_temp.v('con1'), 'nối sự cố → đơn làm lại';
  assert (pg_temp.bg('con1')).tieu_de = 'Làm lại — Thiếu cánh tủ trên số 3' and (pg_temp.bg('con1')).mo_ta like '%Từ sự cố ở %Thiếu cánh tủ trên số 3%', 'tên + ghi chú điền sẵn';
  assert exists (select 1 from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('sx') and dich_id = pg_temp.v('con1') and canh_id like 'tay:phat_sinh:%'), 'đơn con của thẻ SX';
  assert pg_temp.so_tin('dp', 'Đã tạo đơn làm lại %Thiếu cánh tủ%') = 1 and pg_temp.so_tin('doi', 'Đã tạo đơn làm lại %') = 1
     and pg_temp.so_tin('sale', 'Đã tạo đơn làm lại %') = 1 and pg_temp.so_tin('qd', 'Đã tạo đơn làm lại %') = 0, 'báo điều phối, đội, Sale; không báo chính mình';
end $$;

-- ── 3. Đội / điều phối thấy đơn làm lại đang chờ + sự cố mở trên thẻ Lắp đặt ──
select pg_temp.la('00000000-0000-0000-0000-000000495007');
do $$ declare v jsonb := public.tinh_hinh_lap(pg_temp.v('ld')); begin
  assert jsonb_array_length(v -> 'don_cho') = 1 and (v -> 'don_cho' -> 0 ->> 'id')::uuid = pg_temp.v('con1') and v -> 'don_cho' -> 0 ->> 'kieu' = 'phat_sinh', 'đơn làm lại đang chờ: ' || v::text;
  assert jsonb_array_length(v -> 'su_co_mo') = 2 and (v -> 'su_co_mo' -> 0 ->> 'don_lam_lai')::int = (pg_temp.bg('con1')).so, 'sự cố mở + số đơn làm lại';
end $$;

-- ── 4. Giao không thành: lý do, hàng về, ngày mới không sau ngày lắp; xoá ngày cũ, lùi trước cổng, đếm lần, báo xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000495004');
do $$ begin
  assert pg_temp.loi(format('select public.giao_khong_thanh(%L, %L, %L)', pg_temp.v('ld'), 'xe', 'Khách vắng nhà')) like 'Chọn hàng về đâu%', 'bắt nơi hàng về';
  assert pg_temp.loi(format('select public.giao_khong_thanh(%L, %L, %L)', pg_temp.v('ld'), 'xuong', 'x')) like 'Ghi lý do%', 'bắt lý do';
  assert pg_temp.loi(format('select public.giao_khong_thanh(%L, %L, %L, %L)', pg_temp.v('ld'), 'xuong', 'Khách vắng nhà', pg_temp.ngay(30))) like '%sau ngày lắp%', 'ngày mới không sau ngày lắp';
  perform public.giao_khong_thanh(pg_temp.v('ld'), 'xuong', 'Khách chưa chuyển đủ tiền, không nhận', null);
  assert (pg_temp.bg('ld')).ngay_giao is null and (pg_temp.bg('ld')).gio_giao is null, 'xoá ngày + giờ lấy cũ';
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_lich'), 'lùi về cột trước cổng';
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L, null)', pg_temp.v('ld'), pg_temp.v('ld_vc'))) like 'Chưa qua cổng giao hàng%', 'đi lại thì cổng kiểm lại';
  perform public.giao_khong_thanh(pg_temp.v('ld'), 'kho_doi', 'Xe hỏng giữa đường', pg_temp.ngay(16));
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(16), 'đặt ngày lấy mới';
  assert jsonb_array_length(public.tinh_hinh_lap(pg_temp.v('ld')) -> 'giao_khong_thanh') = 2, 'đếm 2 lần giao không thành';
end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('sale', 'Giao không thành lần 1 %Hàng về xưởng. Chưa có ngày lấy hàng mới%') = 1, 'báo Sale lần 1';
  assert pg_temp.so_tin('qd', 'Giao không thành lần 1 %') = 1 and pg_temp.so_tin('qd', 'Giao không thành lần 2 %') = 0, 'hàng về xưởng mới báo xưởng';
  assert pg_temp.so_tin('doi', 'Giao không thành lần 2 %kho đội lắp. Ngày lấy hàng mới%') = 1, 'báo đội lần 2';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('ld')::text and ly_do like 'Giao không thành lần 1%'), 'nhật ký thẻ có lý do';
end $$;
update public.module_buoc set cong_giao_hang = false where id = pg_temp.v('ld_vc');

-- ── 5. Chéo công ty: điều phối Lắp B ──
select pg_temp.la('00000000-0000-0000-0000-000000495005');
do $$ begin
  assert pg_temp.loi(format('select public.tinh_hinh_lap(%L)', pg_temp.v('ld'))) like 'Không có quyền%', 'Lắp B không xem tình hình';
  assert pg_temp.loi(format('select public.giao_khong_thanh(%L, %L, %L)', pg_temp.v('ld'), 'xuong', 'Thử ghi chéo')) like 'Cần quyền%', 'Lắp B không ghi giao không thành';
  assert pg_temp.loi(format('select public.nghiem_thu_co_ly_do(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_thang'), 'Thử nghiệm thu chéo công ty')) like 'Cần quyền%', 'Lắp B không nghiệm thu';
  assert pg_temp.loi(format('select public.su_co_cho_xuong(%L)', pg_temp.v('sx'))) like 'Không có quyền%', 'Lắp B không xem sự cố chờ xưởng';
  assert pg_temp.loi(format('select public.tao_don_lam_lai(%L)', pg_temp.v('sc2'))) like 'Cần quyền%', 'Lắp B không tạo đơn làm lại';
end $$;

-- ── 6. Nghiệm thu: chặn mềm khi còn việc mở; vượt bằng lý do, báo Sale + phụ trách đơn đang chờ ──
select pg_temp.la('00000000-0000-0000-0000-000000495004');
do $$ declare e text; begin
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_vc'), null);
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_lap'), null);
  e := pg_temp.loi(format('select public.chuyen_buoc(%L, %L, null)', pg_temp.v('ld'), pg_temp.v('ld_thang')));
  assert e like 'Còn việc chưa xong trước nghiệm thu: 1 đơn làm lại / xưởng khác chưa xong (#%), 2 sự cố chưa đóng%', 'chặn mềm: ' || coalesce(e, 'không chặn');
  assert pg_temp.loi(format('select public.nghiem_thu_co_ly_do(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_thang'), 'ngắn')) like 'Ghi lý do%', 'bắt lý do ≥ 10';
  assert pg_temp.loi(format('select public.nghiem_thu_co_ly_do(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_lap'), 'Khách ký nhận phần đã lắp')) like 'Chỉ dùng khi nghiệm thu%', 'chỉ cột nghiệm thu';
  perform public.nghiem_thu_co_ly_do(pg_temp.v('ld'), pg_temp.v('ld_thang'), 'Khách ký nhận phần đã lắp, cánh tủ lắp sau');
  assert (pg_temp.bg('ld')).ket_thuc_luc is not null, 'đã nghiệm thu';
end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('sale', 'Nghiệm thu % khi còn 1 đơn làm lại%Lý do: Khách ký nhận phần đã lắp, cánh tủ lắp sau') = 1, 'báo Sale';
  assert pg_temp.so_tin('qd', 'Nghiệm thu % khi còn %') = 1, 'báo phụ trách đơn làm lại (xưởng)';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('ld')::text and ly_do like 'Nghiệm thu khi còn việc mở (%): Khách ký nhận%'), 'lý do vào nhật ký';
end $$;

rollback;
