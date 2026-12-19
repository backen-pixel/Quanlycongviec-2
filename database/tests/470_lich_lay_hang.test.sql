-- Kiểm 470: lịch lấy hàng một lần lưu — Sale (bàn giao deal, công ty bán) và đội lắp tham gia (công ty lắp) đổi được; đổi lịch đã hẹn bắt lý do;
--   báo phụ trách + người TRONG ĐỘI thẻ Lắp đặt, thẻ Sản xuất, không báo chính mình; gộp tin chưa đọc; đổi lại về gốc thì rút tin;
--   CHÉO CÔNG TY: Sale khác, điều phối Lắp B, quản đốc xưởng bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách) · 07 ĐỘI LẮP (lắp A, tham gia thẻ)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004700' || x)::uuid, 'u470' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000470a01', 'h-470', 'H470');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000470c01', '30000000-0000-0000-0000-000000470a01', 'ban470', 'Bán 470'),
  ('10000000-0000-0000-0000-000000470c02', '30000000-0000-0000-0000-000000470a01', 'xuong470', 'Xưởng 470'),
  ('10000000-0000-0000-0000-000000470c03', '30000000-0000-0000-0000-000000470a01', 'lapa470', 'Lắp A 470'),
  ('10000000-0000-0000-0000-000000470c04', '30000000-0000-0000-0000-000000470a01', 'lapb470', 'Lắp B 470');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000470c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000470c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000470c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000470c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000470a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004700' || x)::uuid, '30000000-0000-0000-0000-000000470a01', ('00000000-0000-0000-0000-0000004700' || x)::uuid, 'NV 470-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000470001', '10000000-0000-0000-0000-000000470c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000470002', '10000000-0000-0000-0000-000000470c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000470003', '10000000-0000-0000-0000-000000470c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000470004', '10000000-0000-0000-0000-000000470c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000470005', '10000000-0000-0000-0000-000000470c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000470006', '10000000-0000-0000-0000-000000470c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000470007', '10000000-0000-0000-0000-000000470c03', 'doi_lap', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000470a01', '20000000-0000-0000-0000-000000470001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000470c01'), ('xuong', '10000000-0000-0000-0000-000000470c02'),
  ('lapa', '10000000-0000-0000-0000-000000470c03'), ('lapb', '10000000-0000-0000-0000-000000470c04'),
  ('qd', '20000000-0000-0000-0000-000000470003'), ('sale', '20000000-0000-0000-0000-000000470002'), ('doi', '20000000-0000-0000-0000-000000470007'), ('dp', '20000000-0000-0000-0000-000000470004'), ('dp2', '20000000-0000-0000-0000-000000470005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000470a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000470b01', '30000000-0000-0000-0000-000000470a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 470',
   '20000000-0000-0000-0000-000000470002', '20000000-0000-0000-0000-000000470002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000470b01');

select pg_temp.la('00000000-0000-0000-0000-000000470002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
create function pg_temp.so_tin(k text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like 'Ngày lấy hàng của%' $$;
create function pg_temp.tin(k text) returns text language sql as $$
  select noi_dung from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like 'Ngày lấy hàng của%' order by tao_luc desc, noi_dung limit 1 $$;
do $$ begin assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(15) and (pg_temp.bg('ld')).gio_giao is null, 'lịch ban đầu'; end $$;

-- ── 1. Sale đổi lịch đã hẹn: bắt lý do; một lần lưu ngày + giờ, mỗi người một tin ──
select pg_temp.la('00000000-0000-0000-0000-000000470002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_lich_giao(%L, %L, %L)', pg_temp.v('ld'), pg_temp.ngay(16), '09:30')) like 'Đổi lịch lấy hàng đã hẹn cần ghi lý do%', 'thiếu lý do';
  assert pg_temp.loi(format('select public.dat_ngay_giao(%L, %L)', pg_temp.v('ld'), pg_temp.ngay(16))) like 'Đổi lịch lấy hàng đã hẹn cần ghi lý do%', 'đường cũ cũng bắt lý do';
  assert pg_temp.loi(format('select public.dat_lich_giao(%L, %L, null, %L)', pg_temp.v('ld'), pg_temp.ngay(-1), 'Thử')) like 'Ngày lấy hàng % đã qua%', 'ngày đã qua';
  assert pg_temp.loi(format('select public.dat_lich_giao(%L, %L, null, %L)', pg_temp.v('ld'), pg_temp.ngay(25), 'Thử')) like 'Ngày lấy hàng % sau ngày lắp%', 'sau ngày lắp';
  perform public.dat_lich_giao(pg_temp.v('ld'), pg_temp.ngay(16), '09:30', 'Xưởng xong trễ');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(16) and (pg_temp.bg('ld')).gio_giao = '09:30', 'lưu cả ngày + giờ';
  assert pg_temp.so_tin('dp') = 1 and pg_temp.so_tin('doi') = 1 and pg_temp.so_tin('qd') = 1, 'báo phụ trách Lắp đặt, người trong đội, xưởng';
  assert pg_temp.so_tin('sale') = 0, 'không báo chính mình';
  assert pg_temp.tin('doi') = 'Ngày lấy hàng của ' || public.nhan_ban_ghi(pg_temp.bg('ld')) || ' đổi: ' || to_char(pg_temp.ngay(15), 'DD/MM/YYYY') || ' → '
    || to_char(pg_temp.ngay(16), 'DD/MM/YYYY') || ' 09:30 — Xưởng xong trễ', 'nội dung tin: ' || pg_temp.tin('doi');
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('ld')::text and ly_do = 'Đổi lịch lấy hàng: Xưởng xong trễ'), 'nhật ký có lý do';
end $$;

-- ── 2. Kéo qua kéo lại khi chưa đọc: gộp một tin; về lịch gốc thì rút tin ──
select pg_temp.la('00000000-0000-0000-0000-000000470002');
do $$ begin perform public.dat_lich_giao(pg_temp.v('ld'), pg_temp.ngay(17), '09:30', 'Nhầm ngày'); end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('doi') = 1 and pg_temp.tin('doi') like '% đổi: ' || to_char(pg_temp.ngay(15), 'DD/MM/YYYY') || ' → ' || to_char(pg_temp.ngay(17), 'DD/MM/YYYY') || ' 09:30 — Nhầm ngày',
    'gộp, giữ lịch gốc: ' || pg_temp.tin('doi');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000470002');
do $$ begin perform public.dat_lich_giao(pg_temp.v('ld'), pg_temp.ngay(15), null, 'Trả lại như cũ'); end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('doi') = 0 and pg_temp.so_tin('dp') = 0 and pg_temp.so_tin('qd') = 0, 'về lịch gốc: rút tin chưa đọc';
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(15) and (pg_temp.bg('ld')).gio_giao is null, 'về lịch gốc';
end $$;
-- tin đã đọc thì không gộp
select pg_temp.la('00000000-0000-0000-0000-000000470002');
do $$ begin perform public.dat_lich_giao(pg_temp.v('ld'), pg_temp.ngay(14), null, 'Khách gọi sớm'); end $$;
reset role;
update public.thong_bao set da_doc_luc = now() where nhan_vien_id = pg_temp.v('doi');
select pg_temp.la('00000000-0000-0000-0000-000000470002');
do $$ begin perform public.dat_lich_giao(pg_temp.v('ld'), pg_temp.ngay(13), null, 'Khách gọi sớm hơn'); end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('doi') = 2, 'đã đọc thì gửi tin mới';
  assert pg_temp.so_tin('dp') = 1 and pg_temp.tin('dp') like '% đổi: ' || to_char(pg_temp.ngay(15), 'DD/MM/YYYY') || ' → ' || to_char(pg_temp.ngay(13), 'DD/MM/YYYY') || ' — %',
    'người chưa đọc vẫn gộp: ' || pg_temp.tin('dp');
end $$;

-- ── 3. Đội lắp tham gia (công ty lắp) đổi giờ: bắt lý do khi giờ đã hẹn; Sale (công ty bán) được báo ──
select pg_temp.la('00000000-0000-0000-0000-000000470007');
do $$ begin
  perform public.dat_gio_giao(pg_temp.v('ld'), '08:00');   -- đặt giờ lần đầu: không cần lý do, không báo
  assert pg_temp.loi(format('select public.dat_gio_giao(%L, %L)', pg_temp.v('ld'), '14:00')) like 'Đổi lịch lấy hàng đã hẹn cần ghi lý do%', 'đổi giờ đã hẹn cần lý do';
  perform public.dat_gio_giao(pg_temp.v('ld'), '14:00', 'Xe bận buổi sáng');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).gio_giao = '14:00', 'đội đổi giờ';
  assert pg_temp.tin('sale') like '% đổi: ' || to_char(pg_temp.ngay(13), 'DD/MM/YYYY') || ' 08:00 → ' || to_char(pg_temp.ngay(13), 'DD/MM/YYYY') || ' 14:00 — Xe bận buổi sáng',
    'Sale (công ty bán) được báo: ' || coalesce(pg_temp.tin('sale'), '-');
end $$;

-- ── 4. Chéo công ty: Sale khác, điều phối Lắp B, quản đốc xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000470006');
do $$ begin
  assert pg_temp.loi(format('select public.dat_lich_giao(%L, %L, null, %L)', pg_temp.v('ld'), pg_temp.ngay(12), 'Thử')) like 'Cần quyền sửa thẻ Lắp đặt%', 'Sale khác bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000470005');
do $$ begin
  assert pg_temp.loi(format('select public.dat_lich_giao(%L, %L, null, %L)', pg_temp.v('ld'), pg_temp.ngay(12), 'Thử')) like 'Cần quyền sửa thẻ Lắp đặt%', 'điều phối Lắp B bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000470003');
do $$ begin
  assert pg_temp.loi(format('select public.dat_gio_giao(%L, %L, %L)', pg_temp.v('ld'), '10:00', 'Thử')) like 'Cần quyền sửa thẻ Lắp đặt%', 'quản đốc xưởng bị chặn';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.dat_lich_giao(uuid, date, time, text)', 'execute'), 'anon không gọi được';
end $$;

rollback;
