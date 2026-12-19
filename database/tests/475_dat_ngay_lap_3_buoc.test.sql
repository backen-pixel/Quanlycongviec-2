-- Kiểm 475: dat_ngay_lap / xem_truoc_ngay_lap dời cả thẻ cách deal 3 bước (deal → SX → đơn con → Lắp đặt) — ca 14, 21, 25 (lỗ M5).
--   Trước 475 (--max 474): mục 1–3 lỗi (thẻ Lắp đặt đơn con kẹt ngày cũ, ngõ cụt khi đặt ngày lấy hàng). CHÉO: deal khác không bị dời; Sale khác,
--   Lắp B, quản đốc không dời được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 · 07 ĐỘI LẮP (lắp A) · 08 QĐ của công ty bán
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004750' || x)::uuid, 'u475' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000475a01', 'h-475', 'H475');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000475c01', '30000000-0000-0000-0000-000000475a01', 'ban475', 'Bán 475'),
  ('10000000-0000-0000-0000-000000475c02', '30000000-0000-0000-0000-000000475a01', 'xuong475', 'Xưởng 475'),
  ('10000000-0000-0000-0000-000000475c03', '30000000-0000-0000-0000-000000475a01', 'lapa475', 'Lắp A 475'),
  ('10000000-0000-0000-0000-000000475c04', '30000000-0000-0000-0000-000000475a01', 'lapb475', 'Lắp B 475');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000475c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000475c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000475c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000475c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000475a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004750' || x)::uuid, '30000000-0000-0000-0000-000000475a01', ('00000000-0000-0000-0000-0000004750' || x)::uuid, 'NV 475-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000475001', '10000000-0000-0000-0000-000000475c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475002', '10000000-0000-0000-0000-000000475c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475003', '10000000-0000-0000-0000-000000475c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475004', '10000000-0000-0000-0000-000000475c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475005', '10000000-0000-0000-0000-000000475c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475006', '10000000-0000-0000-0000-000000475c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475007', '10000000-0000-0000-0000-000000475c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000475008', '10000000-0000-0000-0000-000000475c01', 'quan_doc_xuong', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000475a01', '20000000-0000-0000-0000-000000475001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000475a01'), ('ban', '10000000-0000-0000-0000-000000475c01'), ('xuong', '10000000-0000-0000-0000-000000475c02'),
  ('lapa', '10000000-0000-0000-0000-000000475c03'), ('lapb', '10000000-0000-0000-0000-000000475c04'),
  ('qt', '20000000-0000-0000-0000-000000475001'), ('sale', '20000000-0000-0000-0000-000000475002'), ('qd', '20000000-0000-0000-0000-000000475003'),
  ('dp', '20000000-0000-0000-0000-000000475004'), ('dp2', '20000000-0000-0000-0000-000000475005'), ('sale2', '20000000-0000-0000-0000-000000475006'),
  ('doi', '20000000-0000-0000-0000-000000475007'), ('qdb', '20000000-0000-0000-0000-000000475008');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000475a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('ldvc');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('sx_dau'), pg_temp.v('ban'), pg_temp.v('qdb'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
-- deal đã thắng (công ty bán), phụ trách p_sale
create function pg_temp.deal(k text, p_sale text) returns void language sql as $$
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
  values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'),
          coalesce((select max(so) from public.ban_ghi where module_id = pg_temp.v('crm')), 0) + 1, 'Tủ bếp ' || k, pg_temp.v(p_sale), pg_temp.v(p_sale), now());
  insert into t select k, id from public.ban_ghi where module_id = pg_temp.v('crm') and tieu_de = 'Tủ bếp ' || k;
$$;
-- thẻ Sản xuất của deal ở công ty p_ct, lắp sau p_lap ngày (gọi khi đang là Sale)
create function pg_temp.sx(k text, p_deal text, p_ct text, p_lap int) returns void language plpgsql as $$
begin
  insert into t values (k, public.tao_the_san_xuat(pg_temp.v(p_deal), pg_temp.v(p_ct),
    jsonb_build_object('ngay_lap', pg_temp.ngay(p_lap), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
grant execute on function pg_temp.sx(text, text, text, int) to authenticated;

-- đơn con của thẻ Sản xuất p_sx (deal → SX → đơn con) + thẻ Lắp đặt của đơn con (→ Lắp đặt: cách deal 3 bước), dựng thẳng như 274 / 271 nối
create function pg_temp.chuoi_con(p_sx text, k_con text, k_ld text, p_lap int, p_giao int) returns void language plpgsql as $$
declare v_con uuid := gen_random_uuid(); v_ld uuid := gen_random_uuid(); s public.ban_ghi;
begin
  select * into s from public.ban_ghi where id = pg_temp.v(p_sx);
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap)
  values (v_con, s.he_sinh_thai_id, s.cong_ty_id, s.module_id, s.buoc_id,
          (select max(so) + 1 from public.ban_ghi where module_id = s.module_id and cong_ty_id = s.cong_ty_id), s.tieu_de || ' (đợt 2)',
          s.phu_trach_id, s.nguoi_tao, pg_temp.ngay(p_lap));
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (s.id, v_con, 'tay:con:' || v_con, null, 'tom_tat');
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap, ngay_giao)
  values (v_ld, s.he_sinh_thai_id, pg_temp.v('lapa'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'),
          coalesce((select max(so) from public.ban_ghi where module_id = pg_temp.v('ldvc') and cong_ty_id = pg_temp.v('lapa')), 0) + 1, 'Lắp đợt 2 ' || k_ld,
          pg_temp.v('dp'), pg_temp.v('qd'), pg_temp.ngay(p_lap), pg_temp.ngay(p_giao));
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (v_con, v_ld, 'tay:ldvc', null, 'tom_tat');
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (v_ld, pg_temp.v('doi'), 'tham_gia');
  insert into t values (k_con, v_con), (k_ld, v_ld);
end $$;

-- Deal của SALE: thẻ SX ở xưởng, Lắp đặt đợt 1 (2 bước), đơn con + Lắp đặt đợt 2 (3 bước). Deal của SALE2: chuỗi giống hệt (đối chứng).
select pg_temp.deal('deal', 'sale');
select pg_temp.deal('deal2', 'sale2');
select pg_temp.la('00000000-0000-0000-0000-000000475002');
do $$ begin
  perform pg_temp.sx('sx', 'deal', 'xuong', 20);
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000475006');
do $$ begin perform pg_temp.sx('sx2', 'deal2', 'xuong', 20); end $$;
reset role;
select pg_temp.chuoi_con('sx', 'con', 'ld2', 20, 18);
select pg_temp.chuoi_con('sx2', 'con_b', 'ld2_b', 20, 18);
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('ld');   -- đợt 1 đã nghiệm thu (ca 14 bước 4)
do $$ begin
  assert (pg_temp.bg('deal')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('ld2')).ngay_lap = pg_temp.ngay(20), 'dữ liệu ban đầu';
end $$;

-- ── 1. Xem trước: thẻ Lắp đặt đợt 2 (3 bước) có trong danh sách sẽ dời ──
select pg_temp.la('00000000-0000-0000-0000-000000475002');
do $$ declare v jsonb := public.xem_truoc_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(35)); begin
  assert exists (select 1 from jsonb_array_elements(v -> 'the') e where (e ->> 'id')::uuid = pg_temp.v('ld2')), 'xem trước có Lắp đặt đơn con: ' || v::text;
  assert exists (select 1 from jsonb_array_elements(v -> 'the') e where (e ->> 'id')::uuid = pg_temp.v('con')), 'xem trước có đơn con';
  assert not exists (select 1 from jsonb_array_elements(v -> 'the') e where (e ->> 'id')::uuid in (pg_temp.v('ld'), pg_temp.v('ld2_b'), pg_temp.v('sx2'))),
    'không có thẻ đã kết thúc / thẻ của deal khác';
end $$;

-- ── 2. Sale dời ngày lắp (ca 14 bước 5): thẻ Lắp đặt đơn con dời theo (trước 475: kẹt ngày cũ) ──
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(35), 'Khách hẹn phòng khách sau 1 tháng', 'khach'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld2')).ngay_lap = pg_temp.ngay(35), 'Lắp đặt đơn con (3 bước) dời theo — trước 475 vẫn ' || (pg_temp.bg('ld2')).ngay_lap;
  assert (pg_temp.bg('sx')).ngay_lap = pg_temp.ngay(35) and (pg_temp.bg('con')).ngay_lap = pg_temp.ngay(35), 'SX + đơn con dời như cũ';
  assert (pg_temp.bg('ld')).ngay_lap = pg_temp.ngay(20), 'thẻ đã kết thúc không dời';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('doi') and ban_ghi_id = pg_temp.v('ld2') and noi_dung like 'Ngày lắp của % đổi: %Khách hẹn%') = 1,
    'đội lắp đợt 2 được báo';
  -- deal khác (cùng dạng chuỗi) không bị đụng
  assert (pg_temp.bg('ld2_b')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('con_b')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('sx2')).ngay_lap = pg_temp.ngay(20),
    'chuỗi của deal khác giữ nguyên';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id in (pg_temp.v('ld2_b'), pg_temp.v('con_b')) and noi_dung like 'Ngày lắp của%'), 'không báo nhầm deal khác';
end $$;

-- ── 3. Hết ngõ cụt (ca 14 bước 6): điều phối đặt ngày lấy hàng đợt 2 sau ngày lắp cũ ──
select pg_temp.la('00000000-0000-0000-0000-000000475004');
do $$ begin perform public.dat_lich_giao(pg_temp.v('ld2'), pg_temp.ngay(33), null, 'Lấy hàng phòng khách đợt 2'); end $$;
reset role;
do $$ begin assert (pg_temp.bg('ld2')).ngay_giao = pg_temp.ngay(33), 'đặt được ngày lấy hàng đợt 2'; end $$;
-- phần kiểm của dat_ngay_lap vẫn xét thẻ 3 bước: lắp trước ngày lấy hàng đợt 2 bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000475002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(30), 'Khách muốn sớm')) like 'Ngày lắp % trước ngày lấy hàng%',
    'kiểm ngày lấy hàng của thẻ 3 bước';
end $$;

-- ── 4. Chéo: Sale khác, điều phối Lắp B, quản đốc xưởng không dời được ngày lắp deal của Sale ──
select pg_temp.la('00000000-0000-0000-0000-000000475006');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(40), 'Thử', 'khach')) like 'Cần quyền%', 'Sale khác bị chặn';
  assert pg_temp.loi(format('select public.xem_truoc_ngay_lap(%L, %L)', pg_temp.v('deal'), pg_temp.ngay(40))) like 'Cần quyền%', 'Sale khác không xem trước';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000475005');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(40), 'Thử', 'khach')) like 'Cần quyền%', 'Lắp B bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000475003');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(40), 'Thử', 'khach')) like 'Cần quyền%', 'quản đốc xưởng bị chặn';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).ngay_lap = pg_temp.ngay(35), 'ngày lắp không đổi';
  assert not has_function_privilege('anon', 'public.dat_ngay_lap(uuid, date, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.xem_truoc_ngay_lap(uuid, date)', 'execute'), 'anon không gọi được';
end $$;

rollback;
