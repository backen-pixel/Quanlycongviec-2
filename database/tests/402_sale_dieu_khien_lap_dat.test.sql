-- Kiểm 402: Sale (quyền Bàn giao của deal) đổi ngày / giờ lấy hàng trên thẻ Lắp đặt công ty khác, đơn vị lắp được báo; người không bàn giao được deal
--   và quản đốc xưởng (CHÉO CÔNG TY) bị chặn; đổi đơn vị lắp khi chưa tiếp nhận: sang công ty mới, phụ trách mặc định chỗ mới, người cũ ra, báo hai bên,
--   giữ ngày giao; chặn khi không đổi / thiếu lý do / đã tiếp nhận; thẻ đã kết thúc thì Sale hết đổi ngày. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004020' || x)::uuid, 'u402' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000402a01', 'h-402', 'H402');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000402c01', '30000000-0000-0000-0000-000000402a01', 'ban402', 'Bán 402'),
  ('10000000-0000-0000-0000-000000402c02', '30000000-0000-0000-0000-000000402a01', 'xuong402', 'Xưởng 402'),
  ('10000000-0000-0000-0000-000000402c03', '30000000-0000-0000-0000-000000402a01', 'lapa402', 'Lắp A 402'),
  ('10000000-0000-0000-0000-000000402c04', '30000000-0000-0000-0000-000000402a01', 'lapb402', 'Lắp B 402');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000402c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000402c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000402c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000402c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000402a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004020' || x)::uuid, '30000000-0000-0000-0000-000000402a01', ('00000000-0000-0000-0000-0000004020' || x)::uuid, 'NV 402-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000402001', '10000000-0000-0000-0000-000000402c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000402002', '10000000-0000-0000-0000-000000402c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000402003', '10000000-0000-0000-0000-000000402c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000402004', '10000000-0000-0000-0000-000000402c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000402005', '10000000-0000-0000-0000-000000402c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000402006', '10000000-0000-0000-0000-000000402c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000402a01', '20000000-0000-0000-0000-000000402001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000402c01'), ('xuong', '10000000-0000-0000-0000-000000402c02'),
  ('lapa', '10000000-0000-0000-0000-000000402c03'), ('lapb', '10000000-0000-0000-0000-000000402c04'),
  ('qd', '20000000-0000-0000-0000-000000402003'), ('dp', '20000000-0000-0000-0000-000000402004'), ('dp2', '20000000-0000-0000-0000-000000402005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000402a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000402b01', '30000000-0000-0000-0000-000000402a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 402',
   '20000000-0000-0000-0000-000000402002', '20000000-0000-0000-0000-000000402002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000402b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000402002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

-- ── 1. Sale đổi ngày / giờ lấy hàng (thẻ Lắp đặt công ty khác) ──
select pg_temp.la('00000000-0000-0000-0000-000000402002');
do $$ begin
  perform public.dat_ngay_giao(pg_temp.v('ld'), pg_temp.ngay(16), 'Thử đổi (470)');
  perform public.dat_gio_giao(pg_temp.v('ld'), '09:30', 'Thử đổi (470)');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(16) and (pg_temp.bg('ld')).gio_giao = '09:30', 'Sale đổi được ngày + giờ lấy hàng';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('dp') and ban_ghi_id = pg_temp.v('ld') and noi_dung like 'Ngày lấy hàng của%') = 1, 'báo đơn vị lắp';
end $$;
-- chéo công ty: Sale khác (không bàn giao được deal này), quản đốc xưởng
select pg_temp.la('00000000-0000-0000-0000-000000402006');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_giao(%L, %L)', pg_temp.v('ld'), pg_temp.ngay(17))) like 'Cần quyền sửa thẻ Lắp đặt%', 'Sale khác không đổi ngày';
  assert pg_temp.loi(format('select public.dat_gio_giao(%L, %L)', pg_temp.v('ld'), '10:00')) like 'Cần quyền sửa thẻ Lắp đặt%', 'Sale khác không đổi giờ';
  assert pg_temp.loi(format('select public.doi_don_vi_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lapb'), 'Thử')) like 'Cần quyền%', 'Sale khác không đổi đơn vị';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000402003');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_giao(%L, %L)', pg_temp.v('ld'), pg_temp.ngay(17))) like 'Cần quyền sửa thẻ Lắp đặt%', 'quản đốc xưởng không đổi ngày lấy hàng';
end $$;

-- ── 2. Đổi đơn vị lắp A → B ──
-- mốc trước thao tác (soát vòng 1: "không báo" = KHÔNG phát sinh dòng / gói nào cho người Lắp A cũ, mọi nội dung)
reset role;
create temp table moc (k text primary key, tb bigint not null, rt bigint not null);
insert into moc select 'dp', (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('dp')), (select count(*) from realtime.messages where topic = 'nv:' || pg_temp.v('dp'));
select pg_temp.la('00000000-0000-0000-0000-000000402002');
do $$ begin
  assert pg_temp.loi(format('select public.doi_don_vi_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lapb'), ' ')) = 'Ghi lý do đổi', 'bắt lý do';
  assert pg_temp.loi(format('select public.doi_don_vi_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lapa'), 'Không đổi')) = 'Chưa đổi đơn vị lắp', 'không đổi gì';
  assert pg_temp.loi(format('select public.doi_don_vi_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'), 'Nhầm')) = 'Công ty này chưa dùng module Lắp đặt – Vận chuyển', 'công ty không lắp';
  assert public.doi_don_vi_lap(pg_temp.v('deal'), pg_temp.v('lapb'), 'Lắp A kín lịch') = pg_temp.v('ld'), 'giữ mã thẻ';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).cong_ty_id = pg_temp.v('lapb') and (pg_temp.bg('ld')).phu_trach_id = pg_temp.v('dp2') and (pg_temp.bg('ld')).so = 1, 'sang Lắp B, ĐP2 phụ trách';
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(16) and (pg_temp.bg('ld')).gio_giao = '09:30', 'giữ ngày giờ lấy hàng';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('ld') and nhan_vien_id = pg_temp.v('dp')), 'người Lắp A ra';
  assert public.the_ldvc_cua(pg_temp.v('sx')) = pg_temp.v('ld'), 'vẫn nối thẻ SX';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('dp')) = (select tb from moc where k = 'dp')
     and (select count(*) from realtime.messages where topic = 'nv:' || pg_temp.v('dp')) = (select rt from moc where k = 'dp')
     and (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('ld') and nhan_vien_id = pg_temp.v('dp2') and noi_dung like 'Sale đổi đơn vị lắp%') = 1,
    'báo đơn vị mới đủ; người Lắp A cũ đã ra (không còn vai trên thẻ ở công ty khác) → không báo (PII-4 bỏ tin; kỳ vọng cũ: báo hai bên, dp = 1)';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('ld')::text and ly_do = 'Đổi đơn vị lắp: Lắp A kín lịch'), 'nhật ký có lý do';
end $$;

-- ── 3. Đã tiếp nhận thì chặn đổi đơn vị; thẻ xong thì Sale hết đổi ngày ──
select pg_temp.la('00000000-0000-0000-0000-000000402005');
do $$ begin perform public.tiep_nhan_the(pg_temp.v('ld')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000402002');
do $$ begin
  assert pg_temp.loi(format('select public.doi_don_vi_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lapa'), 'Đổi lại')) like 'Đơn vị lắp đã tiếp nhận%', 'đã tiếp nhận thì chặn';
  perform public.dat_ngay_giao(pg_temp.v('ld'), pg_temp.ngay(18), 'Thử đổi (470)');   -- vẫn đổi ngày được khi chưa xong
end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000402002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_giao(%L, %L)', pg_temp.v('ld'), pg_temp.ngay(19))) = 'Thẻ Lắp đặt đã kết thúc', 'thẻ xong thì Sale hết đổi';
end $$;

rollback;
