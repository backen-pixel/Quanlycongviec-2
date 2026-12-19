-- Kiểm 531: sửa ngày lắp riêng của đơn làm lại sau khi tạo. Dựng như test 520 (xưởng KHÁC công ty với deal). ROLLBACK.
--   Quản đốc (quyền dat_xuong của thẻ) và Sale (quyền ban_giao của deal) sửa được; thẻ Lắp đặt con đi theo; đơn theo deal thì từ chối;
--   thiếu lý do, ngày đã qua, ngày trước ngày lấy hàng đều chặn; dời deal sau đó vẫn không đụng ngày riêng (520).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ xưởng
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005310' || x)::uuid, 'u531' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000531a01', 'h-531', 'H531');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000531c01', '30000000-0000-0000-0000-000000531a01', 'ban531', 'Bán 531'),
  ('10000000-0000-0000-0000-000000531c02', '30000000-0000-0000-0000-000000531a01', 'xuong531', 'Xưởng 531');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000531c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000531c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000531a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005310' || x)::uuid, '30000000-0000-0000-0000-000000531a01', ('00000000-0000-0000-0000-0000005310' || x)::uuid, 'NV 531-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000531001', '10000000-0000-0000-0000-000000531c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000531002', '10000000-0000-0000-0000-000000531c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000531a01'), ('ban', '10000000-0000-0000-0000-000000531c01'), ('xuong', '10000000-0000-0000-0000-000000531c02'),
  ('sale', '20000000-0000-0000-0000-000000531001'), ('qd', '20000000-0000-0000-0000-000000531002');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal 531', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Deal 531';

-- Sale bàn giao, lắp sau 20 ngày
select pg_temp.la('00000000-0000-0000-0000-000000531001');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
-- Quản đốc: đơn làm lại, ngày lắp lần 2 riêng = +40; đơn phát sinh không ngày riêng (theo deal); đơn phát sinh của đơn làm lại
select pg_temp.la('00000000-0000-0000-0000-000000531002');
do $$ begin
  insert into t values ('ll', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', jsonb_build_object('tieu_de', 'Làm lại cánh', 'ngay_lap', pg_temp.ngay(40))));
  insert into t values ('ps', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', jsonb_build_object('tieu_de', 'Phát sinh kệ')));
  insert into t values ('llc', public.tao_sx_con(pg_temp.v('ll'), 'phat_sinh', jsonb_build_object('tieu_de', 'Phát sinh của làm lại')));
end $$;
reset role;
-- thẻ Lắp đặt của đơn làm lại (deal → SX → làm lại → Lắp đặt: 3 bước), dựng thẳng như test 475
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, nguoi_tao, ngay_lap)
values ('50000000-0000-0000-0000-000000531d01', pg_temp.v('hst'), pg_temp.v('xuong'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 900, 'Lắp lần 2', pg_temp.v('qd'), pg_temp.ngay(40));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (pg_temp.v('ll'), '50000000-0000-0000-0000-000000531d01', 'tay:ldvc', null, 'tom_tat');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values ('50000000-0000-0000-0000-000000531d01', pg_temp.v('qd'), 'tham_gia');
insert into t values ('ld_ll', '50000000-0000-0000-0000-000000531d01');

-- ── 1. Quản đốc dời lần lắp 2 sang +45: thẻ + Lắp đặt con đổi, hạn không sau ngày lắp, Sale được báo ──
select pg_temp.la('00000000-0000-0000-0000-000000531002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ll'), pg_temp.ngay(45), '')) like '%lý do%', 'thiếu lý do phải chặn';
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ll'), pg_temp.ngay(-1), 'Khách hẹn lại')) like '%đã qua%', 'ngày đã qua phải chặn';
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ps'), pg_temp.ngay(45), 'Khách hẹn lại')) like '%theo ngày lắp của deal%', 'đơn theo deal: từ chối';
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ll'), pg_temp.ngay(45), 'Khách hẹn lại')) is null, 'quản đốc sửa được';
end $$;
reset role;
do $$ declare x public.ban_ghi := pg_temp.bg('ll'); begin
  assert x.ngay_lap = pg_temp.ngay(45) and x.lap_rieng, 'đơn làm lại sang +45: ' || x.ngay_lap;
  assert x.han_chot <= x.ngay_lap and x.ngay_xong_kh <= x.ngay_lap, 'hạn xưởng không sau ngày lắp mới';
  assert (pg_temp.bg('ld_ll')).ngay_lap = pg_temp.ngay(45), 'Lắp đặt con đi theo';
  assert (pg_temp.bg('sx')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('ps')).ngay_lap = pg_temp.ngay(20) and (pg_temp.bg('deal')).ngay_lap is distinct from pg_temp.ngay(45),
    'thẻ chính, đơn phát sinh, deal không đổi';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('deal') and noi_dung like 'Ngày lắp lần 2%Khách hẹn lại%'),
    'Sale của deal được báo';
end $$;

-- ── 2. Ngày lắp trước ngày lấy hàng của Lắp đặt con: chặn ──
update public.ban_ghi set ngay_giao = pg_temp.ngay(43) where id = pg_temp.v('ld_ll');
select pg_temp.la('00000000-0000-0000-0000-000000531001');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ll'), pg_temp.ngay(42), 'Khách muốn sớm')) like '%ngày lấy hàng%', 'trước ngày lấy hàng phải chặn';
  -- ── 3. Sale (quyền bàn giao của deal) cũng sửa được; dời deal sau đó không đụng ngày riêng ──
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ll'), pg_temp.ngay(50), 'Khách hẹn lại lần nữa')) is null, 'Sale sửa được';
  perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(25), 'Khách xin dời', 'khach');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ll')).ngay_lap = pg_temp.ngay(50) and (pg_temp.bg('ld_ll')).ngay_lap = pg_temp.ngay(50), 'ngày riêng giữ +50 sau khi deal dời';
  assert (pg_temp.bg('sx')).ngay_lap = pg_temp.ngay(25), 'thẻ chính dời theo deal';
  assert not has_function_privilege('anon', 'public.dat_ngay_lap_rieng(uuid, date, text)', 'execute'), 'anon không gọi được';
end $$;

-- ── 4. Người ngoài (không quyền thẻ, không quyền deal): 42501 ──
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000531003', 'u53103@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000531003', pg_temp.v('hst'), '00000000-0000-0000-0000-000000531003', 'NV 531-03', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000531003', pg_temp.v('ban'), 'nhan_vien', '2024-01-01');
select pg_temp.la('00000000-0000-0000-0000-000000531003');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap_rieng(%L, %L, %L)', pg_temp.v('ll'), pg_temp.ngay(55), 'Thử')) like '%Cần quyền%', 'người ngoài phải bị chặn';
end $$;
reset role;

rollback;
