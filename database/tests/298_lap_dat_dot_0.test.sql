-- Kiểm 298 (Lắp đặt đợt 0): V1 đội lắp chỉ thấy tên viết tắt + địa chỉ (mô tả không SĐT, thẻ không gắn khách → không đọc được bảng khách),
--   xem SĐT qua hàm có nhật ký, CHÉO CÔNG TY: quản đốc xưởng và nhân viên công ty bán không phụ trách không xem được; lệnh đã xong thì đội hết xem;
--   V2 tiền dự án đọc phí VC–LĐ; V5 lịch lắp có giờ, số ngày, lắp nhiều ngày; V6 sửa giờ lấy hàng (đội được, người ngoài không);
--   V7 deal sang huỷ → báo phụ trách thẻ SX + LĐ, thong_tin_lenh có deal_dung. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (điều phối, công ty lắp) · 05 ĐỘI (đội lắp) · 06 NGOÀI (nhân viên công ty bán, không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002980' || x)::uuid, 'u298' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000298a01', 'h-298', 'H298');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000298c01', '30000000-0000-0000-0000-000000298a01', 'ban298', 'Bán 298'),
  ('10000000-0000-0000-0000-000000298c02', '30000000-0000-0000-0000-000000298a01', 'xuong298', 'Xưởng 298'),
  ('10000000-0000-0000-0000-000000298c03', '30000000-0000-0000-0000-000000298a01', 'lap298', 'Lắp đặt 298');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000298c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000298c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000298c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000298a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002980' || x)::uuid, '30000000-0000-0000-0000-000000298a01', ('00000000-0000-0000-0000-0000002980' || x)::uuid, 'NV 298-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000298001', '10000000-0000-0000-0000-000000298c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000298002', '10000000-0000-0000-0000-000000298c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000298003', '10000000-0000-0000-0000-000000298c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000298004', '10000000-0000-0000-0000-000000298c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000298005', '10000000-0000-0000-0000-000000298c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000298006', '10000000-0000-0000-0000-000000298c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000298a01', '20000000-0000-0000-0000-000000298001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000298c01'), ('xuong', '10000000-0000-0000-0000-000000298c02'), ('lap', '10000000-0000-0000-0000-000000298c03'),
  ('qd', '20000000-0000-0000-0000-000000298003'), ('dp', '20000000-0000-0000-0000-000000298004'), ('doi', '20000000-0000-0000-0000-000000298005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000298a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_xong', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thang' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000298d01', '30000000-0000-0000-0000-000000298a01', pg_temp.v('ban'), 'khach', 'Nguyễn Thị Lan', '0903298298', '12 Lê Lợi');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, nguoi_tao, doi_tac_id, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000298b01', '30000000-0000-0000-0000-000000298a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 298',
   'Gọi khách 0903298298 trước khi tới', '20000000-0000-0000-0000-000000298002', '20000000-0000-0000-0000-000000298002', '40000000-0000-0000-0000-000000298d01', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000298b01');

-- ── bàn giao SX rồi Lắp đặt (giờ lấy hàng 08:30) ──
select pg_temp.la('00000000-0000-0000-0000-000000298002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298003');
do $$ begin
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(15), 'gio_giao', '08:30', 'ghi_chu', 'Thang máy nhỏ')));
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', pg_temp.v('sx'), pg_temp.v('lap'), '{"ngay_giao": "2099-01-01", "gio_giao": "25:99"}')) is not null, 'giờ sai / đã bàn giao bị chặn';
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');

-- ── V1 ──
do $$ begin
  assert (pg_temp.bg('ld')).mo_ta like 'Khách: N. T. Lan — Địa chỉ lắp: 12 Lê Lợi%Ghi chú VC: Thang máy nhỏ', 'mô tả: ' || (pg_temp.bg('ld')).mo_ta;
  assert (pg_temp.bg('ld')).mo_ta not like '%0903298298%', 'mô tả không SĐT (kể cả từ mô tả deal)';
  assert (pg_temp.bg('ld')).doi_tac_id is null, 'thẻ lắp không gắn khách';
  assert (pg_temp.bg('ld')).gio_giao = '08:30', 'giờ lấy hàng từ hộp bàn giao (V6)';
  assert public.ten_viet_tat('Lan') = 'Lan' and public.ten_viet_tat('  Trần   Văn  Bình ') = 'T. V. Bình' and public.ten_viet_tat(null) is null, 'tên viết tắt';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298005');
do $$ begin
  assert (select count(*) from public.doi_tac where id = '40000000-0000-0000-0000-000000298d01') = 0, 'đội lắp không đọc được bảng khách';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld')) = '0903298298', 'đội lắp bấm xem SĐT';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'doi_tac' and hanh_dong = 'XEM' and ban_ghi_id = pg_temp.v('ld')::text
          and nguoi = '00000000-0000-0000-0000-000000298005') = 1, 'mỗi lần xem SĐT có nhật ký';
end $$;
-- chéo công ty: quản đốc xưởng (công ty khác, không ở thẻ lắp) và nhân viên công ty bán không phụ trách
select pg_temp.la('00000000-0000-0000-0000-000000298003');
do $$ begin
  assert pg_temp.loi(format('select public.xem_sdt_lenh_lap(%L)', pg_temp.v('ld'))) like 'Không có quyền xem%', 'quản đốc xưởng không xem SĐT qua lệnh lắp';
  assert pg_temp.loi(format('select public.xem_sdt_lenh_lap(%L)', pg_temp.v('sx'))) is not null, 'không xem SĐT từ thẻ Sản xuất';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298006');
do $$ begin
  assert pg_temp.loi(format('select public.xem_sdt_lenh_lap(%L)', pg_temp.v('ld'))) like 'Không có quyền xem%', 'nhân viên công ty bán không phụ trách';
end $$;

-- ── V6: sửa giờ lấy hàng ──
select pg_temp.la('00000000-0000-0000-0000-000000298005');
do $$ begin perform public.dat_gio_giao(pg_temp.v('ld'), '14:00', 'Thử đổi (470)'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298006');
do $$ begin
  assert pg_temp.loi(format('select public.dat_gio_giao(%L, %L)', pg_temp.v('ld'), '09:00')) like 'Cần quyền sửa thẻ Lắp đặt%', 'người ngoài không sửa giờ';
end $$;
reset role;
do $$ begin assert (pg_temp.bg('ld')).gio_giao = '14:00', 'đội lắp sửa giờ lấy hàng'; end $$;

-- ── V2: phí VC–LĐ vào tiền dự án ──
select pg_temp.la('00000000-0000-0000-0000-000000298004');
do $$ begin perform public.sua_ban_ghi(pg_temp.v('ld'), '{"gia_tri": 1500000}'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298001');
do $$ declare v jsonb := public.tien_du_an(pg_temp.v('deal')); begin
  assert (select (x ->> 'so_tien')::numeric from jsonb_array_elements(v -> 'chi_phi') x where x ->> 'nguon' = 'phi_vc_ld') = 1500000, 'phí VC–LĐ: ' || (v -> 'chi_phi')::text;
  assert not (v -> 'thieu_nguon') ? 'phi_vc_ld', 'phí VC–LĐ không còn thiếu nguồn';
end $$;

-- ── V5: lịch lắp — giờ, số ngày, lắp nhiều ngày bắt đầu trước khoảng ──
reset role;
update public.ban_ghi set so_ngay_lap = 3, gio_lap = '09:00' where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000298004');
do $$ declare v jsonb := public.tra_lap_dat(pg_temp.ngay(21), pg_temp.ngay(22)); begin
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'so_ngay_lap' = '3' and v -> 0 ->> 'gio_lap' = '09:00' and v -> 0 ->> 'gio_giao' = '14:00'
     and v -> 0 ->> 'cong_ty_id' = pg_temp.v('lap')::text and v -> 0 -> 'nguoi_tham_gia' ? 'NV 298-05', 'lịch lắp: ' || v::text;
  assert jsonb_array_length(public.tra_lap_dat(pg_temp.ngay(23), pg_temp.ngay(30))) = 0, 'qua ngày lắp cuối thì không còn';
end $$;

-- ── V7: deal sang huỷ → báo SX + LĐ, dải dừng ──
reset role;   -- như chuyen_buoc sang cột huỷ (trigger bắt mọi đường đổi cột)
update public.ban_ghi set buoc_id = pg_temp.v('d_huy') where id = pg_temp.v('deal');
do $$ begin
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('sx') and nhan_vien_id = pg_temp.v('qd') and noi_dung like '%Thua / huỷ%tạm dừng lệnh sản xuất%') = 1, 'báo quản đốc';
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('ld') and nhan_vien_id = pg_temp.v('dp') and noi_dung like '%tạm dừng lệnh lắp%') = 1, 'báo điều phối';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298004');
do $$ begin assert public.thong_tin_lenh(pg_temp.v('ld')) ->> 'deal_dung' = 'huy', 'thẻ lắp biết deal đã huỷ'; end $$;

-- ── V1: lệnh đã xong thì đội hết xem SĐT (điều phối có quyền chốt vẫn xem) ──
reset role;
update public.ban_ghi set buoc_id = (select id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong limit 1),
  ket_thuc_luc = now() where id = pg_temp.v('sx');   -- xưởng xong trước (279: thẻ lắp chờ xưởng)
update public.ban_ghi set buoc_id = pg_temp.v('ld_xong'), ket_thuc_luc = now() where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000298005');
do $$ begin
  assert pg_temp.loi(format('select public.xem_sdt_lenh_lap(%L)', pg_temp.v('ld'))) like 'Lệnh lắp đã xong%', 'đội hết xem sau khi xong';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000298004');
do $$ begin assert public.xem_sdt_lenh_lap(pg_temp.v('ld')) = '0903298298', 'điều phối vẫn xem'; end $$;

rollback;
