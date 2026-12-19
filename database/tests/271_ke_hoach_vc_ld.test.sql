-- Kiểm 271: Sale lập kế hoạch VC / LĐ từ deal (công ty bán → xưởng → lắp đặt, ba công ty): danh sách đơn vị lắp, chưa có thẻ SX thì chặn,
--   tạo trước thẻ Lắp đặt dù Sale không sửa được thẻ SX, ghi chú VC, báo đội lắp; gọi thẳng tao_the_ldvc vẫn bị chặn;
--   xưởng vào cột "Bàn giao Lắp đặt" thì không chặn và đội lắp được báo hàng sẵn sàng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (công ty bán) · 02 QĐ (xưởng) · 03 ĐP (điều phối VC, người mặc định lắp đặt) · 04 NGOÀI (nhân viên bán, không phụ trách deal)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002710' || x)::uuid, 'u271' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000271a01', 'h-271', 'H271');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000271c01', '30000000-0000-0000-0000-000000271a01', 'ban271', 'Bán 271'),
  ('10000000-0000-0000-0000-000000271c02', '30000000-0000-0000-0000-000000271a01', 'xuong271', 'Xưởng 271'),
  ('10000000-0000-0000-0000-000000271c03', '30000000-0000-0000-0000-000000271a01', 'lap271', 'Lắp đặt 271');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000271c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000271c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000271c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000271a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002710' || x)::uuid, '30000000-0000-0000-0000-000000271a01', ('00000000-0000-0000-0000-0000002710' || x)::uuid, 'NV 271-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000271001', '10000000-0000-0000-0000-000000271c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000271002', '10000000-0000-0000-0000-000000271c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000271003', '10000000-0000-0000-0000-000000271c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000271004', '10000000-0000-0000-0000-000000271c01', 'nhan_vien', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000271c01'), ('xuong', '10000000-0000-0000-0000-000000271c02'), ('lap', '10000000-0000-0000-0000-000000271c03'),
  ('sale', '20000000-0000-0000-0000-000000271001'), ('qd', '20000000-0000-0000-0000-000000271002'), ('dp', '20000000-0000-0000-0000-000000271003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000271a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
update public.module_buoc set tao_ldvc = true where id = pg_temp.v('sx_xong');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000271d01', '30000000-0000-0000-0000-000000271a01', pg_temp.v('ban'), 'khach', 'Anh Nam 271', '0903271271', '5 Hai Bà Trưng');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000271b01', '30000000-0000-0000-0000-000000271a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp anh Nam',
   pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000271d01');
insert into t values ('deal', '50000000-0000-0000-0000-000000271b01');

-- ── SALE: danh sách đơn vị lắp; chưa có thẻ SX thì chặn; bàn giao SX rồi lập kế hoạch lắp đặt ──
select pg_temp.la('00000000-0000-0000-0000-000000271001');
do $$ declare v jsonb; v_sx uuid; v_ld uuid; begin
  v := public.ds_cong_ty_xuong(pg_temp.v('deal'));
  assert (select jsonb_agg(c - 'nguoi') from jsonb_array_elements(v -> 'cong_ty_ld') c) = jsonb_build_array(jsonb_build_object('id', pg_temp.v('lap'), 'ten', 'Lắp đặt 271')),
    'chỉ công ty có Lắp đặt: ' || (v -> 'cong_ty_ld')::text;
  -- 574 (vòng 13 L1): hộp Kế hoạch có danh sách người lắp — người mặc định đứng đầu, không có người công ty bán / xưởng
  assert v -> 'cong_ty_ld' -> 0 -> 'nguoi' = jsonb_build_array(jsonb_build_object('id', pg_temp.v('dp'), 'ten', 'NV 271-03', 'mac_dinh', true)),
    '574: người lắp: ' || (v -> 'cong_ty_ld' -> 0 -> 'nguoi')::text;
  assert jsonb_array_length(v -> 'cong_ty' -> 0 -> 'buoc') > 0, 'giữ danh sách cột xưởng (270)';
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), '{"ngay_giao": "2027-06-08"}'))
    like 'Deal chưa bàn giao Sản xuất%', 'chưa có thẻ SX';
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-06-10', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  insert into t values ('sx', v_sx);
  assert not public.co_quyen_ban_ghi(v_sx, 'sua'), 'Sale không sửa được thẻ SX ở xưởng';
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', v_sx, pg_temp.v('lap'), '{"ngay_giao": "2027-06-08"}')) like 'Cần quyền sửa thẻ Sản xuất%',
    'gọi thẳng tao_the_ldvc vẫn chặn';
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), null, '{"ngay_giao": "2027-06-08"}')) = 'Chọn đơn vị lắp đặt', 'thiếu đơn vị';
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), '{}')) = 'Chọn ngày giao hàng', 'thiếu ngày lấy hàng';
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-06-08', 'phu_trach_id', pg_temp.v('qd'))))
    = 'Người lắp không thuộc đơn vị lắp đặt này hoặc chưa có quyền xem Lắp đặt', '574: chặn người ngoài đơn vị lắp';
  v_ld := public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-06-08', 'ghi_chu', 'Thang máy nhỏ, gọi trước 30 phút', 'phu_trach_id', pg_temp.v('dp')));
  insert into t values ('ld', v_ld);
  assert current_setting('app.ldvc_tu_deal', true) = '', 'cờ phiên đã tắt sau khi tạo';
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', v_sx, pg_temp.v('lap'), '{"ngay_giao": "2027-06-09"}')) like 'Cần quyền sửa thẻ Sản xuất%',
    'cờ phiên không còn hiệu lực cho lần gọi sau';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).cong_ty_id = pg_temp.v('lap') and (pg_temp.bg('ld')).ngay_giao = '2027-06-08' and (pg_temp.bg('ld')).ngay_lap = '2027-06-10', 'thẻ lắp đặt: công ty, ngày giao, ngày lắp';
  assert (pg_temp.bg('ld')).mo_ta like 'Khách: A. N. 271 — Địa chỉ lắp: 5 Hai Bà Trưng%'   -- 298: tên viết tắt, không SĐT
     and (pg_temp.bg('ld')).mo_ta not like '%0903271271%' and (pg_temp.bg('ld')).mo_ta like '%Ghi chú VC: Thang máy nhỏ, gọi trước 30 phút',
    'mô tả: khách + ghi chú VC: ' || (pg_temp.bg('ld')).mo_ta;
  assert (pg_temp.bg('ld')).phu_trach_id = pg_temp.v('dp') and pg_temp.so_tb('dp', 'Kế hoạch lắp đặt%xưởng đang sản xuất, dự kiến lấy hàng ngày 08/06/2027%') = 1, 'báo điều phối kiểu kế hoạch';
  assert pg_temp.so_tb('sale', '%đã bàn giao lắp đặt%') = 0, 'không tự báo cho Sale vừa lập';
end $$;

-- ── QĐ: xưởng vào cột "Bàn giao Lắp đặt" — không chặn (thẻ đã có), đội lắp được báo hàng sẵn sàng ──
select pg_temp.la('00000000-0000-0000-0000-000000271002');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('sx'), pg_temp.v('sx_xong'), null);
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).buoc_id = pg_temp.v('sx_xong'), 'xưởng qua cột Bàn giao Lắp đặt';
  assert pg_temp.so_tb('dp', 'Xưởng đã tới "%sẵn sàng, lấy hàng ngày 08/06/2027.') = 1, 'báo đội lắp hàng sẵn sàng';
end $$;

-- ── NGOÀI (không phụ trách deal): không lập được ──
select pg_temp.la('00000000-0000-0000-0000-000000271004');
do $$ begin
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), '{"ngay_giao": "2027-06-08"}'))
    like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt"%', 'người ngoài không lập kế hoạch';
end $$;

rollback;
