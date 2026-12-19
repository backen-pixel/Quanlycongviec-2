-- Kiểm 612 (CHÉO CÔNG TY): Sale (PM) đề nghị xếp lại ngày xong của lệnh xưởng → quản đốc xưởng duyệt / từ chối; duyệt thì ngay_xong_kh đổi qua
--   dat_ngay_xong_kh (272) với quyền của xưởng, nhật ký có lý do; hai bên được báo. Chặn: ngày đã qua, sau ngày lấy hàng, thiếu lý do, gửi trùng,
--   thẻ không phải Sản xuất. Người ngoài chuỗi (Sale khác, đội lắp công ty khác) không gửi, không duyệt được; Sale không tự duyệt. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005810' || x)::uuid, 'u581' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000581a01', 'h-600', 'H581');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000581c01', '30000000-0000-0000-0000-000000581a01', 'ban581', 'Bán 600'),
  ('10000000-0000-0000-0000-000000581c02', '30000000-0000-0000-0000-000000581a01', 'xuong581', 'Xưởng 600'),
  ('10000000-0000-0000-0000-000000581c03', '30000000-0000-0000-0000-000000581a01', 'lapa581', 'Lắp A 600'),
  ('10000000-0000-0000-0000-000000581c04', '30000000-0000-0000-0000-000000581a01', 'lapb581', 'Lắp B 600');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000581c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000581c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000581c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000581c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000581a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005810' || x)::uuid, '30000000-0000-0000-0000-000000581a01', ('00000000-0000-0000-0000-0000005810' || x)::uuid, 'NV 600-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000581001', '10000000-0000-0000-0000-000000581c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000581002', '10000000-0000-0000-0000-000000581c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000581003', '10000000-0000-0000-0000-000000581c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000581004', '10000000-0000-0000-0000-000000581c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000581005', '10000000-0000-0000-0000-000000581c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000581006', '10000000-0000-0000-0000-000000581c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000581a01', '20000000-0000-0000-0000-000000581001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000581c01'), ('xuong', '10000000-0000-0000-0000-000000581c02'),
  ('lapa', '10000000-0000-0000-0000-000000581c03'), ('lapb', '10000000-0000-0000-0000-000000581c04'),
  ('qd', '20000000-0000-0000-0000-000000581003'), ('dp', '20000000-0000-0000-0000-000000581004'), ('dp2', '20000000-0000-0000-0000-000000581005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000581a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000581b01', '30000000-0000-0000-0000-000000581a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 600',
   '20000000-0000-0000-0000-000000581002', '20000000-0000-0000-0000-000000581002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000581b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000581002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(13) where id = pg_temp.v('sx');   -- xưởng đã xếp xong ngày 13; lấy hàng ngày 15

-- ── 1. Sale gửi: chặn sai, gửi đúng một đề nghị ──
select pg_temp.la('00000000-0000-0000-0000-000000581002');
do $$ begin
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(-1), 'Khách gấp')) like 'Ngày % đã qua%', 'không về quá khứ';
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(11), 'ab')) = 'Ghi lý do (từ 3 ký tự)', 'bắt lý do';
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(13), 'Trùng')) = 'Ngày mới trùng ngày xưởng đang xếp', 'chặn trùng ngày';
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(16), 'Khách lùi')) like 'Ngày xong % sau ngày lấy hàng%', 'không sau ngày lấy hàng';
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('ld'), pg_temp.ngay(11), 'Thử xem')) like '%gửi cho thẻ Sản xuất', 'chỉ thẻ Sản xuất';
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(11), 'Thử xem')) like '%gửi cho thẻ Sản xuất', 'không gửi cho deal';
  insert into t values ('dn1', public.gui_de_nghi_xep_lenh(pg_temp.v('sx'), pg_temp.ngay(11), 'Khách xin lấy hàng sớm'));
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(12), 'Lần nữa')) like '%đang chờ duyệt', 'một đề nghị đang chờ';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn1'))) like 'Không có quyền duyệt%', 'Sale không tự duyệt';
end $$;
reset role;
do $$ begin
  assert (select loai || '|' || han_cu || '|' || han_moi from public.de_nghi_doi_han where id = pg_temp.v('dn1')) = 'ngay_xong|' || pg_temp.ngay(13) || '|' || pg_temp.ngay(11), 'đề nghị đúng loại, ngày cũ, ngày mới';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx')
          and noi_dung like 'NV 600-02 đề nghị xếp lại ngày xong%Khách xin lấy hàng sớm%') = 1, 'báo quản đốc xưởng';
end $$;

-- ── 2. Người ngoài chuỗi: không gửi, không duyệt ──
select pg_temp.la('00000000-0000-0000-0000-000000581006');   -- Sale khác, cùng công ty bán, không giữ deal
do $$ begin
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(12), 'Thử xem')) = 'Chỉ người giữ deal gốc gửi được đề nghị này', 'Sale khác không gửi — chặn ở cổng giữ deal gốc';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn1'))) like 'Không có quyền duyệt%', 'Sale khác không duyệt';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000581005');   -- đội lắp công ty B
do $$ begin
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(12), 'Thử xem')) is not null, 'đội lắp B không gửi';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, false, %L)', pg_temp.v('dn1'), 'Không')) like 'Không có quyền duyệt%', 'đội lắp B không từ chối hộ';
  assert not exists (select 1 from public.ds_de_nghi_doi_han() where id = pg_temp.v('dn1')), 'đội lắp B không thấy đề nghị';
end $$;

-- ── 3. Quản đốc xưởng: thấy, không tự gửi, duyệt ──
select pg_temp.la('00000000-0000-0000-0000-000000581003');
do $$ begin
  assert (select count(*) from public.ds_de_nghi_doi_han() where id = pg_temp.v('dn1') and loai = 'ngay_xong' and han_moi = pg_temp.ngay(11)) = 1, 'xưởng thấy đề nghị';
  assert pg_temp.loi(format('select public.gui_de_nghi_xep_lenh(%L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(12), 'Tự xếp')) is not null, 'xưởng không gửi đề nghị cho chính mình';
  perform public.duyet_de_nghi_doi_han(pg_temp.v('dn1'), true, null);
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn1'))) = 'Đề nghị đã được xử lý', 'không duyệt hai lần';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).ngay_xong_kh = pg_temp.ngay(11), 'duyệt thì ngày xong đổi';
  assert (select trang_thai from public.de_nghi_doi_han where id = pg_temp.v('dn1')) = 'duyet', 'đánh dấu đã duyệt';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('sx')::text and ly_do = 'Đề nghị của NV 600-02: Khách xin lấy hàng sớm'), 'nhật ký thẻ có lý do';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000581002' and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Đề nghị xếp lại ngày xong%: đã duyệt bởi NV 600-03%') = 1, 'báo Sale kết quả';
end $$;

-- ── 4. Từ chối: bắt lý do, ngày không đổi ──
select pg_temp.la('00000000-0000-0000-0000-000000581002');
do $$ begin insert into t values ('dn2', public.gui_de_nghi_xep_lenh(pg_temp.v('sx'), pg_temp.ngay(10), 'Khách hối thêm')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000581003');
do $$ begin
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, false, %L)', pg_temp.v('dn2'), ' ')) = 'Ghi lý do từ chối', 'từ chối bắt lý do';
  perform public.duyet_de_nghi_doi_han(pg_temp.v('dn2'), false, 'Xưởng kín lịch');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).ngay_xong_kh = pg_temp.ngay(11), 'từ chối thì ngày xong giữ nguyên';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000581002'
          and noi_dung like 'Đề nghị xếp lại ngày xong%: bị từ chối%Xưởng kín lịch') = 1, 'báo Sale bị từ chối kèm lý do';
end $$;

rollback;
