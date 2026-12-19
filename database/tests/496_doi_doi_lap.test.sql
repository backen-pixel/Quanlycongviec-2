-- Kiểm 496: đổi đội lắp gỡ đội cũ (phụ trách + tham gia; giữ theo dõi), báo cả hai, không gửi đôi với 187; đổi sang người công ty khác vẫn chặn;
--   số đơn của đội vào ngày lắp (chỉ số, chia buổi, bỏ thẻ của chính deal); điều phối đặt giờ lắp, báo Sale + đội;
--   CHÉO CÔNG TY: điều phối Lắp B không xem số đơn / không đặt giờ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 02 SALE · 03 QĐ · 04 ĐP (lắp A, phụ trách thẻ) · 05 ĐP2 (lắp B) · 07 ĐỘI 1 (lắp A, tham gia) · 08 ĐỘI 2 (lắp A) · 09 THEO DÕI (lắp A)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004960' || x)::uuid, 'u496' || x || '@t.local' from unnest(array['01','02','03','04','05','07','08','09']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000496a01', 'h-496', 'H496');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000496c01', '30000000-0000-0000-0000-000000496a01', 'ban496', 'Bán 496'),
  ('10000000-0000-0000-0000-000000496c02', '30000000-0000-0000-0000-000000496a01', 'xuong496', 'Xưởng 496'),
  ('10000000-0000-0000-0000-000000496c03', '30000000-0000-0000-0000-000000496a01', 'lapa496', 'Lắp A 496'),
  ('10000000-0000-0000-0000-000000496c04', '30000000-0000-0000-0000-000000496a01', 'lapb496', 'Lắp B 496');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000496c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000496c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000496c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000496c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000496a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004960' || x)::uuid, '30000000-0000-0000-0000-000000496a01', ('00000000-0000-0000-0000-0000004960' || x)::uuid, 'NV 496-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','07','08','09']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000496001', '10000000-0000-0000-0000-000000496c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496002', '10000000-0000-0000-0000-000000496c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496003', '10000000-0000-0000-0000-000000496c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496004', '10000000-0000-0000-0000-000000496c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496005', '10000000-0000-0000-0000-000000496c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496007', '10000000-0000-0000-0000-000000496c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496008', '10000000-0000-0000-0000-000000496c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000496009', '10000000-0000-0000-0000-000000496c03', 'doi_lap', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000496a01', '20000000-0000-0000-0000-000000496001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000496c01'), ('xuong', '10000000-0000-0000-0000-000000496c02'),
  ('lapa', '10000000-0000-0000-0000-000000496c03'), ('lapb', '10000000-0000-0000-0000-000000496c04'),
  ('qd', '20000000-0000-0000-0000-000000496003'), ('sale', '20000000-0000-0000-0000-000000496002'), ('doi', '20000000-0000-0000-0000-000000496007'),
  ('doi2', '20000000-0000-0000-0000-000000496008'), ('theo', '20000000-0000-0000-0000-000000496009'),
  ('dp', '20000000-0000-0000-0000-000000496004'), ('dp2', '20000000-0000-0000-0000-000000496005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000496a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('doi'), 2),
  (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000496b01', '30000000-0000-0000-0000-000000496a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 496',
   '20000000-0000-0000-0000-000000496002', '20000000-0000-0000-0000-000000496002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000496b01');

select pg_temp.la('00000000-0000-0000-0000-000000496002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
set constraints all immediate;   -- chạy trigger 187 (hoãn tới commit) của phần dựng thẻ
set constraints all deferred;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('theo'), 'theo_doi');
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
do $$ begin
  assert (pg_temp.bg('ld')).phu_trach_id = pg_temp.v('dp')
     and exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('ld') and nhan_vien_id = pg_temp.v('doi') and vai = 'tham_gia'), 'đội cũ: phụ trách + tham gia';
end $$;

-- ── 1. Đổi đội: điều phối giao thẻ cho đội 2 (đường chung sửa phụ trách) ──
select pg_temp.la('00000000-0000-0000-0000-000000496004');
do $$ begin
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('ld'), jsonb_build_object('phu_trach_id', pg_temp.v('dp2')))) is not null,
    'không giao cho người công ty khác (Lắp B)';
  perform public.sua_ban_ghi(pg_temp.v('ld'), jsonb_build_object('phu_trach_id', pg_temp.v('doi2')));
end $$;
reset role;
set constraints all immediate;
do $$ begin
  assert (pg_temp.bg('ld')).phu_trach_id = pg_temp.v('doi2'), 'đội mới phụ trách';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('ld') and vai = 'tham_gia'), 'gỡ người tham gia của đội cũ';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('ld') and nhan_vien_id = pg_temp.v('theo') and vai = 'theo_doi'), 'giữ người theo dõi';
  assert pg_temp.so_tin('doi', 'Có cập nhật mới ở [Lắp đặt – Vận chuyển #1]') = 1 and pg_temp.so_tin('doi', 'Bạn không còn đi %') = 0, 'báo đội cũ: không xem được thẻ → chỉ mã thẻ (PII-4; kỳ vọng cũ: "Bạn không còn đi … đã chuyển cho NV 496-08")';
  assert pg_temp.so_tin('dp', 'Bạn không còn đi %') = 0, 'không báo chính người đổi';
  assert pg_temp.so_tin('doi2', 'Bạn được giao đội lắp % — lấy hàng %, lắp % (thay NV 496-04)') = 1, 'báo đội mới kèm lịch';
  assert pg_temp.so_tin('doi2', 'Bạn được giao%') = 1, 'không gửi đôi với tin chung 187';
end $$;
set constraints all deferred;

-- ── 2. Số đơn của đội vào ngày lắp: chỉ số, chia buổi, bỏ thẻ của chính deal ──
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap, gio_lap, so_ngay_lap)
values ('30000000-0000-0000-0000-000000496a01', pg_temp.v('lapa'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 91, 'Khách khác sáng', pg_temp.v('doi2'), pg_temp.v('dp'), pg_temp.ngay(20), '08:00', 1),
       ('30000000-0000-0000-0000-000000496a01', pg_temp.v('lapa'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 92, 'Khách khác 2 ngày', pg_temp.v('doi2'), pg_temp.v('dp'), pg_temp.ngay(19), null, 2),
       ('30000000-0000-0000-0000-000000496a01', pg_temp.v('lapa'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 93, 'Đội khác', pg_temp.v('doi'), pg_temp.v('dp'), pg_temp.ngay(20), '14:00', 1);
select pg_temp.la('00000000-0000-0000-0000-000000496002');
do $$ declare v jsonb := public.doi_lap_ngay(pg_temp.v('deal'), pg_temp.ngay(20)); begin
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'doi' = 'NV 496-08' and (v -> 0 ->> 'so_don')::int = 2
     and (v -> 0 ->> 'sang')::int = 1 and (v -> 0 ->> 'chieu')::int = 0 and (v -> 0 ->> 'chua_gio')::int = 1, 'đội 2 đã có 2 đơn: ' || v::text;
  assert v::text not like '%Khách khác%', 'không lộ tên khách khác';
  assert (public.doi_lap_ngay(pg_temp.v('deal'), pg_temp.ngay(19)) -> 0 ->> 'so_don')::int = 1, 'thẻ lắp 2 ngày (19–20) tính cả ngày đầu';
  assert (public.doi_lap_ngay(pg_temp.v('deal'), pg_temp.ngay(21)) -> 0 ->> 'so_don')::int = 0, 'ngày sau khoảng lắp: trống';
  assert (public.doi_lap_ngay(pg_temp.v('deal'), pg_temp.ngay(25)) -> 0 ->> 'so_don')::int = 0, 'ngày trống';
  assert public.doi_lap_ngay(pg_temp.v('deal'), null) = '[]'::jsonb, 'bỏ ngày: rỗng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000496005');
do $$ begin
  assert pg_temp.loi(format('select public.doi_lap_ngay(%L, %L)', pg_temp.v('deal'), pg_temp.ngay(20))) like 'Cần quyền%', 'Lắp B không xem lịch đội qua deal';
  assert pg_temp.loi(format('select public.dat_gio_lap_the(%L, %L)', pg_temp.v('ld'), '14:00')) like 'Cần quyền%', 'Lắp B không đặt giờ lắp';
end $$;

-- ── 3. Điều phối đặt giờ lắp của thẻ ──
select pg_temp.la('00000000-0000-0000-0000-000000496004');
do $$ begin
  perform public.dat_gio_lap_the(pg_temp.v('ld'), '14:00');
  assert to_char((pg_temp.bg('ld')).gio_lap, 'HH24:MI') = '14:00', 'đặt giờ lắp';
  assert pg_temp.loi(format('select public.dat_gio_lap_the(%L, %L)', pg_temp.v('sx'), '09:00')) is not null, 'không đặt ở thẻ khác Lắp đặt';
end $$;
reset role;
do $$ begin
  assert pg_temp.so_tin('sale', 'Giờ lắp của % ngày %: chưa có → 14:00 (điều phối đặt)') = 1, 'báo Sale';
  assert pg_temp.so_tin('doi2', 'Giờ lắp của %14:00%') = 1, 'báo đội';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000496002');
do $$ begin
  assert (public.doi_lap_ngay(pg_temp.v('deal'), pg_temp.ngay(20)) -> 0 ->> 'so_don')::int = 2, 'giờ của chính thẻ không đổi số đơn đội';
end $$;

rollback;
