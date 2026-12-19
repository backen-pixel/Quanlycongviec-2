-- Kiểm 497: địa chỉ lắp riêng của deal (trống = địa chỉ khách) vào thẻ Lắp đặt; đổi sau khi có lịch bắt lý do, sửa mô tả thẻ, báo điều phối + đội;
--   số đo / mã màu báo xưởng + đội; địa chỉ khách đổi thì thẻ theo; xưởng / đội đọc được; CHÉO CÔNG TY: Lắp B không đọc, đội lắp không sửa. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 07 ĐỘI LẮP (lắp A, tham gia)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004970' || x)::uuid, 'u497' || x || '@t.local' from unnest(array['01','02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000497a01', 'h-497', 'H497');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000497c01', '30000000-0000-0000-0000-000000497a01', 'ban497', 'Bán 497'),
  ('10000000-0000-0000-0000-000000497c02', '30000000-0000-0000-0000-000000497a01', 'xuong497', 'Xưởng 497'),
  ('10000000-0000-0000-0000-000000497c03', '30000000-0000-0000-0000-000000497a01', 'lapa497', 'Lắp A 497'),
  ('10000000-0000-0000-0000-000000497c04', '30000000-0000-0000-0000-000000497a01', 'lapb497', 'Lắp B 497');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000497c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000497c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000497c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000497c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000497a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004970' || x)::uuid, '30000000-0000-0000-0000-000000497a01', ('00000000-0000-0000-0000-0000004970' || x)::uuid, 'NV 497-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000497001', '10000000-0000-0000-0000-000000497c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000497002', '10000000-0000-0000-0000-000000497c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000497003', '10000000-0000-0000-0000-000000497c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000497004', '10000000-0000-0000-0000-000000497c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000497005', '10000000-0000-0000-0000-000000497c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000497007', '10000000-0000-0000-0000-000000497c03', 'doi_lap', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000497a01', '20000000-0000-0000-0000-000000497001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000497c01'), ('xuong', '10000000-0000-0000-0000-000000497c02'),
  ('lapa', '10000000-0000-0000-0000-000000497c03'), ('lapb', '10000000-0000-0000-0000-000000497c04'),
  ('qd', '20000000-0000-0000-0000-000000497003'), ('sale', '20000000-0000-0000-0000-000000497002'), ('doi', '20000000-0000-0000-0000-000000497007'),
  ('dp', '20000000-0000-0000-0000-000000497004'), ('dp2', '20000000-0000-0000-0000-000000497005'), ('kh', '40000000-0000-0000-0000-000000497d01');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000497a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000497d01', '30000000-0000-0000-0000-000000497a01', pg_temp.v('ban'), 'khach', 'Trần Văn Thử', '0903497497', '12 Lê Lợi');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000497b01', '30000000-0000-0000-0000-000000497a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 497',
   '20000000-0000-0000-0000-000000497002', '20000000-0000-0000-0000-000000497002', '40000000-0000-0000-0000-000000497d01', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000497b01');
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;

-- ── 1. Sale ghi địa chỉ lắp riêng + số đo + mã màu trước khi có lịch: không cần lý do ──
select pg_temp.la('00000000-0000-0000-0000-000000497002');
do $$ declare v jsonb; begin
  perform public.dat_thong_tin_lap(pg_temp.v('deal'), jsonb_build_object('dia_chi_lap', ' 99 Đường Mới, Q.9 ', 'so_do', 'Tường bếp 3,0 m', 'ma_mau', 'Xám MS-12'));
  v := public.thong_tin_lap(pg_temp.v('deal'));
  assert v ->> 'dia_chi_lap' = '99 Đường Mới, Q.9' and (v ->> 'rieng')::boolean and v ->> 'dia_chi_khach' = '12 Lê Lợi'
     and not (v ->> 'co_lich')::boolean and (v ->> 'sua')::boolean and v ->> 'ma_mau' = 'Xám MS-12', 'thông tin lắp của deal: ' || v::text;
  assert pg_temp.loi(format('select public.dat_thong_tin_lap(%L, %L)', pg_temp.v('deal'), jsonb_build_object('ma_mau', repeat('x', 301)))) like 'Mã màu tối đa%', 'giới hạn độ dài';
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
do $$ begin
  assert (pg_temp.bg('ld')).mo_ta like 'Khách: T. V. Thử — Địa chỉ lắp: 99 Đường Mới, Q.9%' and (pg_temp.bg('ld')).mo_ta not like '%12 Lê Lợi%', 'thẻ Lắp đặt lấy địa chỉ lắp riêng: ' || (pg_temp.bg('ld')).mo_ta;
end $$;

-- ── 2. Đội lắp / xưởng đọc; Lắp B không đọc; đội lắp không sửa ──
select pg_temp.la('00000000-0000-0000-0000-000000497007');
do $$ declare v jsonb := public.thong_tin_lap(pg_temp.v('ld')); begin
  assert v ->> 'dia_chi_lap' = '99 Đường Mới, Q.9' and v ->> 'so_do' = 'Tường bếp 3,0 m' and not v ? 'dia_chi_khach' and not v ? 'sua', 'đội lắp đọc: ' || v::text;
  assert pg_temp.loi(format('select public.dat_thong_tin_lap(%L, %L, %L)', pg_temp.v('ld'), '{"dia_chi_lap":"Nhà khác"}', 'Thử sửa')) is not null, 'đội lắp không sửa ở thẻ lắp';
  assert pg_temp.loi(format('select public.dat_thong_tin_lap(%L, %L, %L)', pg_temp.v('deal'), '{"dia_chi_lap":"Nhà khác"}', 'Thử sửa')) like 'Không có quyền%', 'đội lắp không sửa deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000497003');
do $$ begin assert public.thong_tin_lap(pg_temp.v('sx')) ->> 'ma_mau' = 'Xám MS-12', 'xưởng đọc mã màu'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000497005');
do $$ begin
  assert pg_temp.loi(format('select public.thong_tin_lap(%L)', pg_temp.v('ld'))) like 'Không có quyền%', 'Lắp B không đọc thẻ Lắp A';
  assert pg_temp.loi(format('select public.thong_tin_lap(%L)', pg_temp.v('deal'))) like 'Không có quyền%', 'Lắp B không đọc deal';
end $$;

-- ── 3. Đổi địa chỉ khi đã có lịch: bắt lý do, sửa mô tả thẻ, báo điều phối + đội ──
select pg_temp.la('00000000-0000-0000-0000-000000497002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_thong_tin_lap(%L, %L)', pg_temp.v('deal'), '{"dia_chi_lap":"7 Đường Khác"}')) like 'Deal đã có lịch lắp — ghi lý do%', 'bắt lý do';
  perform public.dat_thong_tin_lap(pg_temp.v('deal'), '{"dia_chi_lap":"7 Đường Khác"}', 'Khách chuyển sang nhà mới');
  perform public.dat_thong_tin_lap(pg_temp.v('deal'), '{"ma_mau":"Trắng"}');   -- chỉ mã màu: không cần lý do
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).mo_ta like '%Địa chỉ lắp: 7 Đường Khác%' and (pg_temp.bg('ld')).mo_ta not like '%99 Đường Mới%', 'mô tả thẻ đổi theo';
  assert pg_temp.so_tin('dp', 'Địa chỉ lắp của % đổi: 99 Đường Mới, Q.9 → 7 Đường Khác. Lý do: Khách chuyển sang nhà mới. Kiểm lại phí vận chuyển.') = 1, 'báo điều phối';
  assert pg_temp.so_tin('doi', 'Địa chỉ lắp của % đổi:%') = 1, 'báo đội';
  assert pg_temp.so_tin('qd', 'Địa chỉ lắp%') = 0, 'không báo xưởng về địa chỉ';
  assert pg_temp.so_tin('qd', 'Số đo / mã màu của % đổi — xem lại trước khi làm.%Mã màu: Trắng') = 1 and pg_temp.so_tin('dp', 'Số đo / mã màu%') = 1, 'mã màu: báo xưởng + đội';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('ld')::text and ly_do = 'Đổi địa chỉ lắp: Khách chuyển sang nhà mới'), 'nhật ký thẻ';
end $$;

-- ── 4. Bỏ địa chỉ riêng → về địa chỉ khách; địa chỉ khách đổi → thẻ theo ──
select pg_temp.la('00000000-0000-0000-0000-000000497002');
do $$ begin perform public.dat_thong_tin_lap(pg_temp.v('deal'), '{"dia_chi_lap":""}', 'Lắp tại nhà cũ như hợp đồng'); end $$;
reset role;
do $$ begin assert (pg_temp.bg('ld')).mo_ta like '%Địa chỉ lắp: 12 Lê Lợi%', 'về địa chỉ khách'; end $$;
update public.doi_tac set dia_chi = '15 Hai Bà Trưng' where id = pg_temp.v('kh');
do $$ begin
  assert (pg_temp.bg('ld')).mo_ta like '%Địa chỉ lắp: 15 Hai Bà Trưng%', 'địa chỉ khách đổi → thẻ theo';
  assert pg_temp.so_tin('dp', 'Địa chỉ lắp của % đổi: 12 Lê Lợi → 15 Hai Bà Trưng. Lý do: địa chỉ khách đổi%') = 1, 'báo điều phối';
end $$;

rollback;
