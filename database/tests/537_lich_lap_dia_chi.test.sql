-- Kiểm 537: tra_lap_dat trả địa chỉ lắp (497) — trống thì địa chỉ khách, Sale đổi thì lịch theo; thẻ lắp lẻ (không deal) null, lịch vẫn chạy;
--   các trường cũ giữ nguyên; CHÉO CÔNG TY: Lắp B không thấy thẻ (và địa chỉ) của Lắp A. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005370' || x)::uuid, 'u537' || x || '@t.local' from unnest(array['02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000537a01', 'h-537', 'H537');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000537c01', '30000000-0000-0000-0000-000000537a01', 'ban537', 'Bán 537'),
  ('10000000-0000-0000-0000-000000537c02', '30000000-0000-0000-0000-000000537a01', 'xuong537', 'Xưởng 537'),
  ('10000000-0000-0000-0000-000000537c03', '30000000-0000-0000-0000-000000537a01', 'lapa537', 'Lắp A 537'),
  ('10000000-0000-0000-0000-000000537c04', '30000000-0000-0000-0000-000000537a01', 'lapb537', 'Lắp B 537');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000537c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000537c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000537c03'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000537c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000537a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005370' || x)::uuid, '30000000-0000-0000-0000-000000537a01', ('00000000-0000-0000-0000-0000005370' || x)::uuid, 'NV 537-' || x, '2024-01-01'
from unnest(array['02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000537002', '10000000-0000-0000-0000-000000537c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000537003', '10000000-0000-0000-0000-000000537c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000537004', '10000000-0000-0000-0000-000000537c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000537005', '10000000-0000-0000-0000-000000537c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000537007', '10000000-0000-0000-0000-000000537c03', 'doi_lap', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000537a01'), ('ban', '10000000-0000-0000-0000-000000537c01'), ('xuong', '10000000-0000-0000-0000-000000537c02'), ('lapa', '10000000-0000-0000-0000-000000537c03'), ('lapb', '10000000-0000-0000-0000-000000537c04'),
  ('sale', '20000000-0000-0000-0000-000000537002'), ('qd', '20000000-0000-0000-0000-000000537003'), ('dp', '20000000-0000-0000-0000-000000537004'), ('dp2', '20000000-0000-0000-0000-000000537005'), ('doi', '20000000-0000-0000-0000-000000537007');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('40000000-0000-0000-0000-000000537d01', pg_temp.v('hst'), pg_temp.v('ban'), 'khach', 'Trần Văn Thử', '0903537537', '12 Lê Lợi');
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ket_thuc_luc)
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 537', pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000537d01', now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Tủ bếp 537';
-- thẻ Lắp đặt lẻ (không nối deal) của Lắp A
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap)
values (pg_temp.v('hst'), pg_temp.v('lapa'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 902, 'Lắp lẻ 537', pg_temp.v('dp'), pg_temp.v('dp'), pg_temp.ngay(16));
insert into t select 'ld_le', id from public.ban_ghi where tieu_de = 'Lắp lẻ 537';
create function pg_temp.lich(the text) returns jsonb language sql as $$
  select e from jsonb_array_elements(public.tra_lap_dat(pg_temp.ngay(10), pg_temp.ngay(25))) e where e ->> 'id' = pg_temp.v(the)::text $$;
grant execute on function pg_temp.lich(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000537002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');

-- ── 1. Điều phối Lắp A: địa chỉ khách (deal chưa có địa chỉ lắp riêng); thẻ lẻ null; trường cũ còn nguyên ──
select pg_temp.la('00000000-0000-0000-0000-000000537004');
do $$ declare v jsonb := pg_temp.lich('ld'); begin
  assert v ->> 'dia_chi_lap' = '12 Lê Lợi', 'lịch có địa chỉ khách: ' || coalesce(v::text, 'null');
  assert v ? 'canh_bao' and v ->> 'ngay_giao' = pg_temp.ngay(15)::text and v ->> 'ngay_lap' = pg_temp.ngay(20)::text and v ? 'nguoi_tham_gia' and v ? 'gio_lap',
    'các trường của 298 / 506 giữ nguyên: ' || v::text;
  assert pg_temp.lich('ld_le') is not null and pg_temp.lich('ld_le') ->> 'dia_chi_lap' is null, 'thẻ lắp lẻ: không có địa chỉ, lịch vẫn trả thẻ';
end $$;

-- ── 2. Sale ghi địa chỉ lắp riêng → lịch theo; đội lắp (người tham gia) cũng thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000537002');
do $$ begin perform public.dat_thong_tin_lap(pg_temp.v('deal'), '{"dia_chi_lap":"99 Đường Mới, Q.9"}', 'Khách chuyển nhà lắp'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000537004');
do $$ begin assert pg_temp.lich('ld') ->> 'dia_chi_lap' = '99 Đường Mới, Q.9', 'lịch theo địa chỉ lắp riêng'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000537007');
do $$ begin
  assert pg_temp.lich('ld') ->> 'dia_chi_lap' = '99 Đường Mới, Q.9', 'đội lắp thấy địa chỉ trên lịch';
  assert pg_temp.lich('ld') ->> 'dia_chi_lap' = public.thong_tin_lap(pg_temp.v('ld')) ->> 'dia_chi_lap', 'cùng giá trị với thẻ (thong_tin_lap)';
end $$;

-- ── 3. CHÉO CÔNG TY: điều phối Lắp B không thấy thẻ Lắp A trong lịch → không có địa chỉ nào lộ ──
select pg_temp.la('00000000-0000-0000-0000-000000537005');
do $$ declare v jsonb := public.tra_lap_dat(pg_temp.ngay(10), pg_temp.ngay(25)); begin
  assert pg_temp.lich('ld') is null and v::text not like '%Đường Mới%' and v::text not like '%Lê Lợi%', 'CHÉO: Lắp B không thấy thẻ / địa chỉ của Lắp A: ' || v::text;
end $$;
reset role;
do $$ begin assert not has_function_privilege('anon', 'public.tra_lap_dat(date, date)', 'execute'), 'anon không gọi được'; end $$;

rollback;
