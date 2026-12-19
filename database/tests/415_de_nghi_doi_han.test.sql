-- Kiểm 415 + 416 (CHÉO CÔNG TY): Sale gửi đề nghị đổi hạn thẻ Sản xuất (công ty xưởng) → quản đốc xưởng duyệt, hạn đổi qua sua_ban_ghi, nhật ký có lý do;
--   xưởng gửi đề nghị dời ngày lắp → Sale xem trước ảnh hưởng rồi duyệt / từ chối; hai bên được báo; người ngoài chuỗi (Sale khác, đội lắp công ty khác)
--   không gửi, không thấy, không duyệt được. 416: đổi ngày lắp đã hẹn bắt lý do + bên gây trễ, báo đội lắp kèm lý do. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004150' || x)::uuid, 'u415' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000415a01', 'h-415', 'H415');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000415c01', '30000000-0000-0000-0000-000000415a01', 'ban415', 'Bán 415'),
  ('10000000-0000-0000-0000-000000415c02', '30000000-0000-0000-0000-000000415a01', 'xuong415', 'Xưởng 415'),
  ('10000000-0000-0000-0000-000000415c03', '30000000-0000-0000-0000-000000415a01', 'lapa415', 'Lắp A 415'),
  ('10000000-0000-0000-0000-000000415c04', '30000000-0000-0000-0000-000000415a01', 'lapb415', 'Lắp B 415');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000415c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000415c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000415c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000415c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000415a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004150' || x)::uuid, '30000000-0000-0000-0000-000000415a01', ('00000000-0000-0000-0000-0000004150' || x)::uuid, 'NV 415-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000415001', '10000000-0000-0000-0000-000000415c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000415002', '10000000-0000-0000-0000-000000415c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000415003', '10000000-0000-0000-0000-000000415c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000415004', '10000000-0000-0000-0000-000000415c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000415005', '10000000-0000-0000-0000-000000415c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000415006', '10000000-0000-0000-0000-000000415c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000415a01', '20000000-0000-0000-0000-000000415001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000415c01'), ('xuong', '10000000-0000-0000-0000-000000415c02'),
  ('lapa', '10000000-0000-0000-0000-000000415c03'), ('lapb', '10000000-0000-0000-0000-000000415c04'),
  ('qd', '20000000-0000-0000-0000-000000415003'), ('dp', '20000000-0000-0000-0000-000000415004'), ('dp2', '20000000-0000-0000-0000-000000415005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000415a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000415b01', '30000000-0000-0000-0000-000000415a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 415',
   '20000000-0000-0000-0000-000000415002', '20000000-0000-0000-0000-000000415002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000415b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000415002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set han_chot = pg_temp.ngay(10) where id = pg_temp.v('sx');
update public.ban_ghi set han_chot = pg_temp.ngay(14) where id = pg_temp.v('ld');

-- ── 1. Sale → xưởng: đề nghị đổi hạn thẻ Sản xuất ──
select pg_temp.la('00000000-0000-0000-0000-000000415002');
do $$ begin
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, null)', pg_temp.v('ld'), pg_temp.ngay(16), 'Khách đổi giờ'))
    = 'Dời muộn hơn cần chọn bên gây trễ', 'dời muộn bắt bên gây trễ';
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(12), 'ab', 'khach')) = 'Ghi lý do (từ 3 ký tự)', 'bắt lý do';
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(-1), 'Khách gấp', 'khach')) like 'Ngày % đã qua%', 'không về quá khứ';
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(12), 'Thử', 'khach')) like 'Đề nghị đổi hạn gửi từ thẻ%', 'chỉ từ thẻ SX / LĐ';
  insert into t values ('dn1', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(12), 'Khách đổi màu cánh', 'khach'));
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(13), 'Lần nữa', 'khach'))
    = 'Thẻ này đã có đề nghị đang chờ duyệt', 'một đề nghị chờ mỗi thẻ';
  assert not exists (select 1 from public.ds_de_nghi_doi_han()), 'người gửi không thấy đề nghị của mình trong danh sách chờ duyệt';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn1'))) like 'Không có quyền duyệt%', 'Sale không tự duyệt hạn thẻ xưởng';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx') and noi_dung like 'NV 415-02 đề nghị đổi hạn%Khách đổi màu cánh%') = 1, 'báo quản đốc xưởng';
  assert (pg_temp.bg('sx')).han_chot = pg_temp.ngay(10), 'chưa duyệt thì hạn giữ nguyên';
end $$;

-- người ngoài chuỗi: Sale khác cùng công ty bán, điều phối lắp công ty khác
select pg_temp.la('00000000-0000-0000-0000-000000415006');
do $$ begin
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, %L)', pg_temp.v('ld'), pg_temp.ngay(16), 'Thử xem', 'khach')) like 'Không có quyền gửi%', 'Sale khác không gửi';
  assert not exists (select 1 from public.ds_de_nghi_doi_han()), 'Sale khác không thấy';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn1'))) like 'Không có quyền duyệt%', 'Sale khác không duyệt';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000415005');
do $$ begin
  assert pg_temp.loi(format('select public.gui_de_nghi_doi_han(%L, %L, %L, %L)', pg_temp.v('sx'), pg_temp.ngay(30), 'Thử xem', 'noi_bo')) like 'Không có quyền gửi%', 'đội lắp B không gửi';
  assert not exists (select 1 from public.ds_de_nghi_doi_han()), 'đội lắp B không thấy';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, false, %L)', pg_temp.v('dn1'), 'Không')) like 'Không có quyền duyệt%', 'đội lắp B không từ chối hộ';
  assert pg_temp.loi(format('select public.xem_truoc_ngay_lap(%L, %L)', pg_temp.v('deal'), pg_temp.ngay(25))) like 'Cần quyền%', 'đội lắp B không xem trước ngày lắp';
end $$;

-- quản đốc xưởng (chủ thẻ) duyệt
select pg_temp.la('00000000-0000-0000-0000-000000415003');
do $$ begin
  assert (select count(*) from public.ds_de_nghi_doi_han() where id = pg_temp.v('dn1') and loai = 'han_chot' and han_moi = pg_temp.ngay(12) and nguoi_gui = 'NV 415-02') = 1, 'chủ thẻ thấy đề nghị';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, false, %L)', pg_temp.v('dn1'), ' ')) = 'Ghi lý do từ chối', 'từ chối bắt lý do';
  perform public.duyet_de_nghi_doi_han(pg_temp.v('dn1'), true, null);
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn1'))) = 'Đề nghị đã được xử lý', 'không duyệt hai lần';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).han_chot = pg_temp.ngay(12), 'duyệt thì hạn đổi';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('sx')::text and ly_do = 'Gia hạn (khách): Đề nghị của NV 415-02: Khách đổi màu cánh'), 'nhật ký thẻ có lý do + bên';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000415002' and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Đề nghị đổi hạn%: đã duyệt bởi NV 415-03%') = 1, 'báo Sale, mở deal';
end $$;

-- ── 2. Xưởng → Sale: đề nghị dời ngày lắp; Sale xem trước rồi duyệt ──
select pg_temp.la('00000000-0000-0000-0000-000000415003');
do $$ begin
  insert into t values ('dn2', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(25), 'Thiếu ván nhập', 'noi_bo'));
  assert not exists (select 1 from public.ds_de_nghi_doi_han()), 'xưởng không duyệt đề nghị của mình';
  assert pg_temp.loi(format('select public.duyet_de_nghi_doi_han(%L, true, null)', pg_temp.v('dn2'))) like 'Không có quyền duyệt%', 'xưởng không tự dời ngày lắp';
end $$;
-- 466 lùi ngày hoàn thiện khỏi Chủ nhật / lễ: ngày mong đợi tính bằng chính hàm đó (trước đây so ngay(23) → đỏ khi ngày đó là Chủ nhật)
reset role;
create temp table k415 as select public.lui_ve_ngay_lam(pg_temp.v('xuong'), pg_temp.ngay(23)) d;
grant select on k415 to authenticated;
select pg_temp.la('00000000-0000-0000-0000-000000415002');
do $$ declare x jsonb := public.xem_truoc_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(25)); begin
  assert (select count(*) from public.ds_de_nghi_doi_han() where id = pg_temp.v('dn2') and loai = 'ngay_lap' and han_cu = pg_temp.ngay(20)) = 1, 'Sale thấy đề nghị dời ngày lắp';
  assert jsonb_array_length(x -> 'the') = 2 and (x ->> 'can_ly_do')::boolean and (x ->> 'can_ben')::boolean and x ->> 'loi' is null, 'xem trước: 2 thẻ, cần lý do + bên';
  assert (select count(*) from jsonb_array_elements(x -> 'the') e where e ->> 'module_ma' = 'san_xuat' and (e ->> 'ngay_xong_moi')::date = (select d from k415)) = 1, 'ngày hoàn thành SX dời theo';   -- 466: lắp − 2 rơi Chủ nhật thì lùi một ngày
  assert (public.xem_truoc_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(14)) ->> 'loi') like 'Ngày lắp trước ngày lấy hàng%', 'xem trước báo lỗi trước ngày lấy hàng';
  perform public.duyet_de_nghi_doi_han(pg_temp.v('dn2'), true, null);
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).ngay_lap = pg_temp.ngay(25) and (pg_temp.bg('sx')).ngay_lap = pg_temp.ngay(25) and (pg_temp.bg('ld')).ngay_lap = pg_temp.ngay(25), 'duyệt thì ngày lắp đổi cả chuỗi';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('deal')::text and ly_do = 'Dời ngày lắp (nội bộ): Đề nghị của NV 415-03: Thiếu ván nhập'), 'nhật ký deal có lý do';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx') and noi_dung like 'Đề nghị dời ngày lắp%: đã duyệt%') = 1, 'báo xưởng kết quả';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('dp') and ban_ghi_id = pg_temp.v('ld') and noi_dung like 'Ngày lắp của%Dời ngày lắp (nội bộ)%') = 1, 'báo đội lắp kèm lý do';
end $$;

-- từ chối: ngày giữ nguyên, xưởng được báo
select pg_temp.la('00000000-0000-0000-0000-000000415003');
do $$ begin insert into t values ('dn3', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(28), 'Máy hỏng', 'noi_bo')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000415002');
do $$ begin perform public.duyet_de_nghi_doi_han(pg_temp.v('dn3'), false, 'Khách không đồng ý dời'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).ngay_lap = pg_temp.ngay(25), 'từ chối thì giữ ngày lắp';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and noi_dung like '%bị từ chối bởi NV 415-02 — Khách không đồng ý dời') = 1, 'báo xưởng bị từ chối';
end $$;

-- ── 3. 416: Sale đổi thẳng ngày lắp đã hẹn ──
select pg_temp.la('00000000-0000-0000-0000-000000415002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L)', pg_temp.v('deal'), pg_temp.ngay(27))) = 'Đổi ngày lắp đã hẹn cần ghi lý do (từ 3 ký tự)', 'bắt lý do';
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(27), 'Khách đi vắng')) = 'Dời ngày lắp cần chọn bên gây trễ', 'dời muộn bắt bên';
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(27), 'Khách đi vắng', 'xyz')) = 'Bên gây trễ không hợp lệ', 'bên không hợp lệ';
  perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(24), 'Khách muốn lắp sớm');   -- kéo sớm: chỉ cần lý do
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).ngay_lap = pg_temp.ngay(24), 'kéo sớm được';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('deal')::text and ly_do = 'Lắp sớm hơn: Khách muốn lắp sớm'), 'nhật ký kéo sớm';
end $$;

rollback;
