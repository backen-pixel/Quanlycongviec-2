-- Kiểm 262 (+263, chạy chung trên nền 260–261): deal → Sản xuất → Lắp đặt ở ba công ty, cờ bàn giao Lắp đặt, đóng hết việc,
--   cổng giao hàng (thiếu thanh toán chặn, ghi đè cần quyền chốt + lý do, thu đủ thì qua), ngày giao / ngày lắp, đồng bộ deal,
--   hành trình từ deal gốc, quyền Điều phối VC / Đội lắp, đọc cho AI. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (điều phối VC) · 05 ĐỘI (đội lắp) · 06 NGOÀI (nhân viên công ty bán) · 07 KD (kinh doanh ở đơn vị lắp, 577)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002620' || x)::uuid, 'u262' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000262a01', 'h-262', 'H262');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000262c01', '30000000-0000-0000-0000-000000262a01', 'ban262', 'Bán 262'),
  ('10000000-0000-0000-0000-000000262c02', '30000000-0000-0000-0000-000000262a01', 'xuong262', 'Xưởng 262'),
  ('10000000-0000-0000-0000-000000262c03', '30000000-0000-0000-0000-000000262a01', 'lap262', 'Lắp đặt 262');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000262c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000262c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000262c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000262a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002620' || x)::uuid, '30000000-0000-0000-0000-000000262a01', ('00000000-0000-0000-0000-0000002620' || x)::uuid, 'NV 262-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07']) x;
-- 577: vai tự tạo giống "Kinh doanh" ở Phúc Đạt — chỉ có ldvc.xem phạm vi tham gia
insert into public.vai_tro (he_sinh_thai_id, ma, ten) values ('30000000-0000-0000-0000-000000262a01', 'kinh_doanh', 'Kinh doanh');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi) values ('30000000-0000-0000-0000-000000262a01', 'kinh_doanh', 'ldvc.xem', 'tham_gia');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000262001', '10000000-0000-0000-0000-000000262c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000262002', '10000000-0000-0000-0000-000000262c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000262003', '10000000-0000-0000-0000-000000262c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000262004', '10000000-0000-0000-0000-000000262c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000262005', '10000000-0000-0000-0000-000000262c03', 'doi_lap', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000262006', '10000000-0000-0000-0000-000000262c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000262007', '10000000-0000-0000-0000-000000262c03', 'kinh_doanh', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000262a01', '20000000-0000-0000-0000-000000262001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;
create function pg_temp.gd(k text) returns text language sql security definer as $$
  select g.ten from public.ban_ghi b join public.module_buoc g on g.id = b.buoc_id where b.id = pg_temp.v(k) $$;
grant execute on function pg_temp.gd(text) to authenticated;
create function pg_temp.viec_mo(k text) returns int language sql security definer as $$
  select count(*)::int from public.ban_ghi_viec where ban_ghi_id = pg_temp.v(k) and xong_luc is null $$;
grant execute on function pg_temp.viec_mo(text) to authenticated;
create function pg_temp.ds_buoc(p_co jsonb) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai) || coalesce(p_co -> id::text, '{}') order by thu_tu)
  from public.module_buoc where pipeline_id = pg_temp.v('pl') and dang_hoat_dong $$;
grant execute on function pg_temp.ds_buoc(jsonb) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000262c01'), ('xuong', '10000000-0000-0000-0000-000000262c02'), ('lap', '10000000-0000-0000-0000-000000262c03'),
  ('qt', '20000000-0000-0000-0000-000000262001'), ('sale', '20000000-0000-0000-0000-000000262002'), ('qd', '20000000-0000-0000-0000-000000262003'),
  ('dp', '20000000-0000-0000-0000-000000262004'), ('doi', '20000000-0000-0000-0000-000000262005'), ('ngoai', '20000000-0000-0000-0000-000000262006');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000262a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_chot', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'k_cs', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'khach' and dang_hoat_dong order by thu_tu desc limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_vc', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1 offset 1;
insert into t select 'ld_xong', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thang' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
-- công ty bán chỉ CRM; người mặc định: QĐ nhận lệnh SX, ĐP nhận lệnh lắp
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000262d01', '30000000-0000-0000-0000-000000262a01', pg_temp.v('ban'), 'khach', 'Chị Lan 262', '0903262262', '12 Lê Lợi');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000262b01', '30000000-0000-0000-0000-000000262a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Lan',
   pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000262d01');
insert into t values ('deal', '50000000-0000-0000-0000-000000262b01');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia) values (pg_temp.v('deal'), 1, 'Tủ bếp dưới', 'md', 3.5, 4500000), (pg_temp.v('deal'), 2, 'Đá', 'md', 3.5, 2000000);
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values
  (pg_temp.v('deal'), 1, 'Cọc 1', 1000000, current_date - 1), (pg_temp.v('deal'), 2, 'Còn lại', 5000000, null);

do $$ begin
  assert pg_temp.v('d_chot') is not null and pg_temp.v('k_cs') is not null and pg_temp.v('ld_vc') is not null and pg_temp.v('sx_xong') is not null, 'đủ dữ liệu mẫu';
  assert has_column_privilege('authenticated', 'public.module_buoc', 'cong_giao_hang', 'select') and has_column_privilege('authenticated', 'public.ban_ghi', 'ngay_giao', 'select'), 'đọc được cột mới';
end $$;

-- ── Cấu hình (QT): bàn giao SX ở cột chốt CRM; SX xong → bàn giao Lắp đặt + đóng hết việc; cổng ở "Vận chuyển"; nghiệm thu → deal sang Khách cuối ──
select pg_temp.la('00000000-0000-0000-0000-000000262001');
do $$ declare v_ma text := (select ma_chuan from public.module_buoc where id = pg_temp.v('k_cs')); v jsonb; begin
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc(jsonb_build_object(pg_temp.v('d_chot'), '{"tao_san_xuat": true}'::jsonb)));
  assert pg_temp.loi(format('select public.dat_co_buoc_erp(%L, %L)', pg_temp.v('ldvc'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('ld_vc'), 'tao_ldvc', true))))
    = 'Cờ "Bàn giao Lắp đặt" chỉ ở module Sản xuất', 'tao_ldvc sai module';
  assert pg_temp.loi(format('select public.dat_co_buoc_erp(%L, %L)', pg_temp.v('san_xuat'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx_xong'), 'cong_giao_hang', true))))
    = 'Cổng giao hàng chỉ ở module Lắp đặt', 'cổng sai module';
  assert pg_temp.loi(format('select public.dat_co_buoc_erp(%L, %L)', pg_temp.v('ldvc'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('ld_xong'), 'dong_bo_crm', 'khong_co_ma'))))
    like 'Giai đoạn CRM để đồng bộ không có%', 'mã CRM lạ';
  assert pg_temp.loi(format('select public.dat_co_buoc_erp(%L, %L)', pg_temp.v('crm'), '[]')) = 'Cờ bàn giao / đồng bộ chỉ cho module Sản xuất, Lắp đặt', 'không cho CRM';
  perform public.dat_co_buoc_erp(pg_temp.v('san_xuat'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx_xong'), 'tao_ldvc', true, 'dong_het_viec', true)));
  perform public.dat_co_buoc_erp(pg_temp.v('ldvc'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('ld_vc'), 'cong_giao_hang', true),
    jsonb_build_object('buoc_id', pg_temp.v('ld_xong'), 'dong_bo_crm', v_ma)));
  v := public.giai_doan_crm_dong_bo(pg_temp.v('ldvc'));
  assert v @> jsonb_build_array(jsonb_build_object('ma', v_ma)), 'liệt kê giai đoạn CRM: ' || v::text;
end $$;

-- ── SALE bàn giao SX ──
select pg_temp.la('00000000-0000-0000-0000-000000262002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-03-20',
    'buoc_id', pg_temp.v('d_chot'), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'), 'ly_do_coc', 'Khách hẹn chuyển cọc')));   -- 490: cọc tới hạn chưa thu → lý do
  assert (pg_temp.bg('sx')).cong_ty_id = pg_temp.v('xuong'), 'thẻ SX ở xưởng';
end $$;
reset role;
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de) values (pg_temp.v('sx'), 'Cắt ván');

-- ── QĐ: cột "xong" có cờ bàn giao Lắp đặt ──
select pg_temp.la('00000000-0000-0000-0000-000000262003');
do $$ declare v jsonb; begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('sx'), pg_temp.v('sx_xong'))) like 'Cần bàn giao Lắp đặt trước khi vào%', 'chặn khi chưa có thẻ Lắp đặt';
  v := public.ds_cong_ty_ldvc(pg_temp.v('sx'));
  assert (select jsonb_agg(c - 'nguoi') from jsonb_array_elements(v -> 'cong_ty') c) = jsonb_build_array(jsonb_build_object('id', pg_temp.v('lap'), 'ten', 'Lắp đặt 262'))
    and v ->> 'ngay_lap' = '2027-03-20', 'chỉ công ty có Lắp đặt: ' || v::text;
  -- 573 (vòng 12 L1): hộp bàn giao có danh sách người lắp — người mặc định cột bắt đầu đứng đầu; không có người xưởng / công ty bán
  -- 577 (vòng 15 S5): không có NV 262-07 (kinh doanh ở đơn vị lắp: có ldvc.xem "tham gia" nhưng không chuyển cột Lắp đặt)
  assert v -> 'cong_ty' -> 0 -> 'nguoi' = jsonb_build_array(jsonb_build_object('id', pg_temp.v('dp'), 'ten', 'NV 262-04', 'mac_dinh', true),
    jsonb_build_object('id', pg_temp.v('doi'), 'ten', 'NV 262-05', 'mac_dinh', false)), '573: người lắp: ' || (v -> 'cong_ty' -> 0 -> 'nguoi')::text;
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-03-15', 'phu_trach_id', pg_temp.v('sale'))))
    = 'Người lắp không thuộc đơn vị lắp đặt này hoặc chưa có quyền xem Lắp đặt', '573: chặn người ngoài đơn vị lắp';
  assert pg_temp.loi('select public.ds_nguoi_lap(null, null)') like 'permission denied%', '573: không gọi thẳng ds_nguoi_lap';
  -- 573: chọn đội lắp → đội lắp phụ trách + được báo, người mặc định vào Tham gia (khối con, hoàn tác để phần dưới chạy như cũ)
  begin
    insert into t values ('ld_thu', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-03-15', 'phu_trach_id', pg_temp.v('doi'))));
    assert (pg_temp.bg('ld_thu')).phu_trach_id = pg_temp.v('doi'), '573: người chọn phụ trách';
    assert pg_temp.so_tb('doi', 'Lệnh lắp đặt mới%') = 1 and pg_temp.so_tb('dp', 'Lệnh lắp đặt mới%') = 1, '573: cả hai được báo';
    raise exception 'hoan_tac_573';
  exception when others then if sqlerrm <> 'hoan_tac_573' then raise; end if;
  end;
  assert (public.hanh_trinh_ban_ghi(pg_temp.v('sx')) ->> 'tao_ld')::boolean, 'hành trình: nút bàn giao Lắp đặt';
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', pg_temp.v('sx'), pg_temp.v('lap'), '{}')) = 'Chọn ngày giao hàng', 'bắt ngày giao';
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', pg_temp.v('sx'), pg_temp.v('xuong'), '{"ngay_giao": "2027-03-15"}'))
    = 'Công ty này chưa dùng module Lắp đặt – Vận chuyển', 'xưởng không có Lắp đặt';
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-03-15', 'buoc_id', pg_temp.v('sx_xong'))));
  assert (pg_temp.bg('ld')).cong_ty_id = pg_temp.v('lap') and (pg_temp.bg('ld')).phu_trach_id = pg_temp.v('dp'), 'thẻ Lắp đặt ở công ty lắp, người mặc định phụ trách';
  assert (pg_temp.bg('ld')).ngay_giao = '2027-03-15' and (pg_temp.bg('ld')).ngay_lap = '2027-03-20' and (pg_temp.bg('ld')).han_chot = '2027-03-15', 'ngày giao / lắp / hạn';
  assert (pg_temp.bg('ld')).mo_ta like 'Khách: C. L. 262 — Địa chỉ lắp: 12 Lê Lợi%' and (pg_temp.bg('ld')).doi_tac_id is null, 'đội lắp: tên viết tắt + địa chỉ, không SĐT (298)';
  assert pg_temp.loi(format('select public.ds_hang_muc(%L)', pg_temp.v('ld'))) like 'Không có quyền xem%', 'xưởng không mở thẻ Lắp đặt công ty khác';
  assert pg_temp.gd('sx') = (select ten from public.module_buoc where id = pg_temp.v('sx_xong')) and pg_temp.viec_mo('sx') = 0, 'SX sang cột xong + đóng hết việc';
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', pg_temp.v('sx'), pg_temp.v('lap'), '{"ngay_giao": "2027-03-15"}')) = 'Thẻ Sản xuất này đã bàn giao Lắp đặt', 'không trùng';
  assert pg_temp.so_tb('dp', 'Lệnh lắp đặt mới%') = 1, 'báo điều phối';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000262002');
do $$ begin assert pg_temp.so_tb('sale', '%đã bàn giao lắp đặt cho Lắp đặt 262%') = 1, 'báo sale'; end $$;

-- ── ĐP: tiếp nhận, cổng giao hàng ──
select pg_temp.la('00000000-0000-0000-0000-000000262004');
do $$ declare v jsonb; begin
  v := public.ds_ban_ghi(pg_temp.v('lap'), pg_temp.v('ldvc')) -> 0;
  assert v ->> 'id' = pg_temp.v('ld')::text and (v ->> 'tu_crm')::boolean and v ->> 'ngay_giao' = '2027-03-15' and v -> 'viec' is not null, 'Kanban lắp đặt: ' || v::text;
  perform public.tiep_nhan_the(pg_temp.v('ld'));
  assert jsonb_array_length(public.ds_hang_muc(pg_temp.v('ld'))) = 2, 'hạng mục chép từ SX';
  assert (pg_temp.bg('ld')).tiep_nhan_boi = pg_temp.v('dp'), 'tiếp nhận thẻ Lắp đặt';
  v := public.trang_thai_cong(pg_temp.v('ld'));
  assert not (v ->> 'dat')::boolean and v ->> 'ly_do' like 'đợt "Cọc 1"%chưa thu đủ' and (v ->> 'ghi_de')::boolean, 'cổng chưa đạt: ' || v::text;
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('ld'), pg_temp.v('ld_vc'))) like 'Chưa qua cổng giao hàng%Cọc 1%', 'cổng chặn';
  assert pg_temp.loi(format('select public.ghi_de_cong_giao(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_vc'), 'gấp')) = 'Ghi lý do ghi đè (ít nhất 10 ký tự)', 'lý do ngắn';
  perform public.dat_ngay_giao(pg_temp.v('ld'), '2027-03-16', 'Thử đổi (470)');
  assert (pg_temp.bg('ld')).ngay_giao = '2027-03-16', 'đổi ngày giao';
  v := public.hanh_trinh_ban_ghi(pg_temp.v('ld'));
  assert v -> 'goc' ->> 'module_ma' = 'crm' and (select count(*) from jsonb_array_elements(v -> 'the') e where e ->> 'module_ma' in ('san_xuat', 'ldvc')) = 2, 'hành trình từ deal gốc (279: lịch hẹn kế hoạch cũng nối từ deal): ' || v::text;
  v := public.tra_lap_dat('2027-03-01', '2027-03-31');
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'ngay_giao' = '2027-03-16' and (v -> 0 ->> 'da_tiep_nhan')::boolean, 'AI lịch lắp: ' || v::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000262003');
do $$ begin
  assert pg_temp.so_tb('qd', '%đã tiếp nhận%') = 1 and pg_temp.so_tb('qd', 'Ngày lấy hàng của%15/03/2027 → 16/03/2027%') = 1, 'báo xưởng: tiếp nhận + đổi ngày giao';
end $$;

-- ── ĐỘI: ngoài thẻ không thấy; không ghi đè được ──
select pg_temp.la('00000000-0000-0000-0000-000000262005');
do $$ begin
  assert jsonb_array_length(public.ds_ban_ghi(pg_temp.v('lap'), pg_temp.v('ldvc'))) = 0, 'đội chưa tham gia → không thấy';
  assert pg_temp.loi(format('select public.ghi_de_cong_giao(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_vc'), 'Khách cần gấp, đã hứa')) like 'Cần quyền "Ghi đè cổng giao hàng"%', 'đội không ghi đè';
end $$;

-- ── ĐP ghi đè (có nhật ký lý do); thu đủ thì cổng đạt ──
select pg_temp.la('00000000-0000-0000-0000-000000262004');
do $$ begin
  perform public.ghi_de_cong_giao(pg_temp.v('ld'), pg_temp.v('ld_vc'), 'Khách cọc chuyển khoản, kế toán xác nhận sau');
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_vc'), 'ghi đè → qua cổng';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('ld')::text and ly_do like 'Ghi đè cổng giao hàng: Khách cọc%'), 'nhật ký có lý do ghi đè';
  assert coalesce(current_setting('app.ghi_de_cong', true), '') = '', 'không để lại cờ ghi đè';
end $$;
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai)
values ('60000000-0000-0000-0000-000000262e01', '30000000-0000-0000-0000-000000262a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 26201, 'chua_thu');
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000262e01', 1000000, current_date);
do $$ begin assert public.thieu_thanh_toan(pg_temp.v('ld')) is null, 'thu đủ đợt đã tới hạn → cổng đạt (đợt không hạn chưa tính)'; end $$;

-- ── Ngày lắp ở deal đẩy tới thẻ Lắp đặt; nghiệm thu → deal tự sang Khách cuối ──
select pg_temp.la('00000000-0000-0000-0000-000000262002');
do $$ begin
  perform public.dat_ngay_lap(pg_temp.v('deal'), '2027-04-01', 'Thử dời ngày', 'noi_bo');
  assert (pg_temp.bg('ld')).ngay_lap = '2027-04-01', 'thẻ Lắp đặt nhận ngày lắp mới';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000262004');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_xong'));
  assert (pg_temp.bg('deal')).buoc_id = pg_temp.v('k_cs'), 'nghiệm thu → deal tự sang giai đoạn CRM cùng mã';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000262002');
do $$ begin assert pg_temp.so_tb('sale', '%tự sang%') = 1, 'báo sale deal tự chuyển'; end $$;

-- ── NGOÀI: không thấy lịch lắp ──
select pg_temp.la('00000000-0000-0000-0000-000000262006');
do $$ begin assert jsonb_array_length(public.tra_lap_dat('2027-01-01', '2027-12-31')) = 0, 'người ngoài không thấy'; end $$;

-- ── 263 ──
reset role;
do $$ begin
  assert (select chuc_nang ->> 'phat_sinh' from public.module where id = pg_temp.v('ldvc')) = 'true', 'bật Phát sinh cho Lắp đặt';
  assert exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000262a01' and vai_tro = 'dieu_phoi_vc' and quyen = 'ldvc.chot' and pham_vi = 'cong_ty'), 'điều phối chốt';
  assert not exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000262a01'
                     and vai_tro in ('dieu_phoi_vc', 'doi_lap') and (quyen like 'crm.%' or quyen like 'san_xuat.%')), 'không quyền CRM / SX';
  assert not exists (select 1 from public.vai_tro_quyen where vai_tro = 'doi_lap' and quyen in ('ldvc.chot', 'ldvc.xem_nhay_cam')), 'đội không chốt / xem phí';
  assert exists (select 1 from public.module_phat_sinh_loai l join public.module m on m.id = l.module_id where m.ma = 'ldvc' and l.ten = 'Sự cố'), 'loại Sự cố';
end $$;

rollback;
