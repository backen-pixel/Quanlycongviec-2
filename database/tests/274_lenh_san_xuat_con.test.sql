-- Kiểm 274: thông tin lệnh (Sale, đơn vị lắp, ngày lấy hàng), đặt xưởng khác (chép hạng mục đã chọn, khách không SĐT, báo xưởng nhận),
--   đơn phát sinh (cùng xưởng, nhiều lần), quyền (Sale / thợ không tham gia không tạo được), hành trình + deal gốc + đổi ngày lắp đi theo,
--   loại "Sự cố xưởng". ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ (xưởng A) · 03 QĐ2 (xưởng B) · 04 THỢ A (không tham gia) · 05 ĐP (lắp đặt)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002740' || x)::uuid, 'u274' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000274a01', 'h-274', 'H274');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000274c01', '30000000-0000-0000-0000-000000274a01', 'ban274', 'Bán 274'),
  ('10000000-0000-0000-0000-000000274c02', '30000000-0000-0000-0000-000000274a01', 'xa274', 'Xưởng A 274'),
  ('10000000-0000-0000-0000-000000274c03', '30000000-0000-0000-0000-000000274a01', 'xb274', 'Xưởng B 274'),
  ('10000000-0000-0000-0000-000000274c04', '30000000-0000-0000-0000-000000274a01', 'lap274', 'Lắp đặt 274');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000274c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000274c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000274c03'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000274c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000274a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002740' || x)::uuid, '30000000-0000-0000-0000-000000274a01', ('00000000-0000-0000-0000-0000002740' || x)::uuid, 'NV 274-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000274001', '10000000-0000-0000-0000-000000274c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000274002', '10000000-0000-0000-0000-000000274c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000274003', '10000000-0000-0000-0000-000000274c03', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000274004', '10000000-0000-0000-0000-000000274c02', 'tho_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000274005', '10000000-0000-0000-0000-000000274c04', 'dieu_phoi_vc', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.so_dong(p uuid) returns int language sql security definer as $$ select count(*)::int from public.ban_ghi_dong where ban_ghi_id = p $$;
grant execute on function pg_temp.so_dong(uuid) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000274c01'), ('xa', '10000000-0000-0000-0000-000000274c02'), ('xb', '10000000-0000-0000-0000-000000274c03'),
  ('lap', '10000000-0000-0000-0000-000000274c04'), ('sale', '20000000-0000-0000-0000-000000274001'), ('qd', '20000000-0000-0000-0000-000000274002'),
  ('qd2', '20000000-0000-0000-0000-000000274003'), ('dp', '20000000-0000-0000-0000-000000274005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xa', 'xb'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000274a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id in (pg_temp.v('xa'), pg_temp.v('xb')) and module_id = pg_temp.v('ldvc');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('lap') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xa'), pg_temp.v('qd'), 1), (pg_temp.v('sx_dau'), pg_temp.v('xb'), pg_temp.v('qd2'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000274d01', '30000000-0000-0000-0000-000000274a01', pg_temp.v('ban'), 'khach', 'Chị Mai 274', '0903274274', '9 Lý Thường Kiệt');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000274b01', '30000000-0000-0000-0000-000000274a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Bếp + tủ áo chị Mai',
   pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000274d01');
insert into t values ('deal', '50000000-0000-0000-0000-000000274b01');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia) values
  (pg_temp.v('deal'), 1, 'Tủ bếp', 'md', 4, 5000000), (pg_temp.v('deal'), 2, 'Tủ áo', 'bộ', 1, 9000000);

select pg_temp.la('00000000-0000-0000-0000-000000274001');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xa'), jsonb_build_object('ngay_lap', '2027-09-20',
    'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lap'), '{"ngay_giao": "2027-09-18"}'));
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %L)', pg_temp.v('sx'), 'phat_sinh', '{}')) like 'Cần quyền "Đơn phát sinh / Đặt xưởng khác"%', 'Sale không tạo đơn con';
end $$;

-- ── QĐ xưởng A: thông tin lệnh, đặt xưởng B phần tủ áo, hai đơn phát sinh ──
select pg_temp.la('00000000-0000-0000-0000-000000274002');
do $$ declare v jsonb; v_ao uuid; v_con uuid; begin
  v := public.thong_tin_lenh(pg_temp.v('sx'));
  assert v -> 'deal' ->> 'sale' = 'NV 274-01' and v -> 'deal' ->> 'so' = '1' and not (v -> 'deal' ->> 'mo_duoc')::boolean, 'deal + Sale, xưởng không mở được deal: ' || (v -> 'deal')::text;
  assert v -> 'lap_dat' ->> 'cong_ty' = 'Lắp đặt 274' and v -> 'lap_dat' ->> 'ngay_giao' = '2027-09-18', 'đơn vị lắp + ngày lấy hàng';
  assert v -> 'goc' is null or v -> 'goc' = 'null', 'thẻ SX từ deal: không có đơn gốc SX';
  v := public.ds_xuong_khac(pg_temp.v('sx'));
  assert v -> 'cong_ty' = jsonb_build_array(jsonb_build_object('id', pg_temp.v('xb'), 'ten', 'Xưởng B 274')), 'chỉ xưởng khác: ' || (v -> 'cong_ty')::text;
  assert jsonb_array_length(v -> 'hang_muc') = 2 and not (v -> 'hang_muc' -> 0 ? 'don_gia'), 'hạng mục có id, không giá';
  v_ao := (select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'hang_muc') e where e ->> 'ten' = 'Tủ áo');
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %L)', pg_temp.v('sx'), 'xuong_khac', jsonb_build_object('cong_ty_id', pg_temp.v('xa'))))
    = 'Chọn xưởng khác với xưởng đang làm', 'không đặt chính xưởng mình';
  v_con := public.tao_sx_con(pg_temp.v('sx'), 'xuong_khac', jsonb_build_object('cong_ty_id', pg_temp.v('xb'), 'dong_ids', jsonb_build_array(v_ao), 'ghi_chu', 'Gỗ sồi'));
  insert into t values ('xb_con', v_con);
  perform public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', '{"ghi_chu": "Thêm kệ gia vị"}');
  insert into t values ('ps2', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', '{"tieu_de": "Phát sinh 2"}'));
  v := public.thong_tin_lenh(pg_temp.v('sx'));
  assert jsonb_array_length(v -> 'con') = 3 and (select count(*) from jsonb_array_elements(v -> 'con') e where e ->> 'kieu' = 'phat_sinh') = 2, 'ba đơn con: ' || (v -> 'con')::text;
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('xb_con')).cong_ty_id = pg_temp.v('xb') and (pg_temp.bg('xb_con')).ngay_lap = '2027-09-20' and pg_temp.so_dong(pg_temp.v('xb_con')) = 1, 'xưởng B: ngày lắp + 1 hạng mục';
  assert (pg_temp.bg('xb_con')).mo_ta like 'Khách: Chị Mai 274 — Địa chỉ lắp: 9 Lý Thường Kiệt%Ghi chú: Gỗ sồi' and (pg_temp.bg('xb_con')).mo_ta not like '%0903%', 'mô tả: ' || (pg_temp.bg('xb_con')).mo_ta;
  assert (pg_temp.bg('xb_con')).phu_trach_id = pg_temp.v('qd2') and (pg_temp.bg('xb_con')).truong ->> pg_temp.v('pl_loai')::text = 'Tủ bếp', 'người mặc định xưởng B + phân loại';
  assert pg_temp.so_tb('qd2', 'Lệnh sản xuất mới%đặt từ xưởng Xưởng A 274%') = 1, 'báo xưởng B';
  assert (pg_temp.bg('ps2')).cong_ty_id = pg_temp.v('xa') and (pg_temp.bg('ps2')).doi_tac_id is not distinct from (pg_temp.bg('sx')).doi_tac_id and pg_temp.so_dong(pg_temp.v('ps2')) = 0, 'phát sinh cùng xưởng, chưa hạng mục';
  assert public.the_deal_goc(pg_temp.v('xb_con')) = pg_temp.v('deal'), 'deal gốc của đơn xưởng B';
  assert (select count(*) from public.module_phat_sinh_loai l join public.module m on m.id = l.module_id where m.ma = 'san_xuat' and l.ten = 'Sự cố xưởng'
          and m.he_sinh_thai_id <> '30000000-0000-0000-0000-000000274a01') = (select count(*) from public.module where ma = 'san_xuat' and he_sinh_thai_id <> '30000000-0000-0000-0000-000000274a01'),
    'mọi module Sản xuất có sẵn đều có loại Sự cố xưởng';
end $$;

-- ── QĐ2: đơn gốc là đơn xưởng A (tóm tắt), không có quyền trên đơn gốc ──
select pg_temp.la('00000000-0000-0000-0000-000000274003');
do $$ declare v jsonb; begin
  v := public.thong_tin_lenh(pg_temp.v('xb_con'));
  assert v -> 'goc' ->> 'kieu' = 'xuong_khac' and v -> 'goc' ->> 'cong_ty' = 'Xưởng A 274' and not (v -> 'goc' ->> 'mo_duoc')::boolean, 'đơn gốc: ' || (v -> 'goc')::text;
  assert v -> 'deal' ->> 'sale' = 'NV 274-01', 'xưởng B thấy Sale';
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %L)', pg_temp.v('sx'), 'phat_sinh', '{}')) like 'Cần quyền "Đơn phát sinh / Đặt xưởng khác"%', 'QĐ2 không tạo từ đơn xưởng A';
end $$;
-- ── THỢ A không tham gia: không tạo ──
select pg_temp.la('00000000-0000-0000-0000-000000274004');
do $$ begin
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %L)', pg_temp.v('sx'), 'phat_sinh', '{}')) like 'Cần quyền "Đơn phát sinh / Đặt xưởng khác"%', 'thợ không tham gia';
end $$;
-- ── ĐP: thẻ Lắp đặt thấy thẻ SX của nó ──
select pg_temp.la('00000000-0000-0000-0000-000000274005');
do $$ declare v jsonb; begin
  v := public.thong_tin_lenh(pg_temp.v('ld'));
  assert v -> 'goc' ->> 'kieu' = 'lap_dat' and v -> 'goc' ->> 'cong_ty' = 'Xưởng A 274' and v -> 'deal' ->> 'sale' = 'NV 274-01', 'thẻ LĐ: ' || v::text;
end $$;
-- ── SALE đổi ngày lắp: đơn xưởng B (tầng 2) nhận theo ──
select pg_temp.la('00000000-0000-0000-0000-000000274001');
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), '2027-09-25', 'Thử dời ngày', 'noi_bo'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('xb_con')).ngay_lap = '2027-09-25', 'đơn xưởng B nhận ngày lắp mới';
end $$;

rollback;
