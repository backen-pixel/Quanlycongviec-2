-- Kiểm 528 (soát Lắp đặt vòng 2, V2-2): Sale đổi đơn vị lắp (402 doi_don_vi_lap) từ đội nhà sang công ty lắp khác → gỡ khỏi deal các dòng
--   do bàn giao Lắp đặt thêm (đội nhà hết xem deal + SĐT), giữ người ở deal từ trước; đơn vị lắp mới (công ty khác) không vào deal,
--   không xem được deal / khách (CHÉO CÔNG TY). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (bán + lắp, phụ trách thẻ lắp) · 05 ĐP2 (Lắp B) · 06 KHÁC (đã ở deal từ trước, cũng đi lắp)
-- 07 ĐỘI 1 · 08 ĐỘI 2 (cùng công ty bán, vai nhan_vien: crm.xem theo tham gia)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005280' || x)::uuid, 'u528' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000528a01', 'h-528', 'H528');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000528c01', '30000000-0000-0000-0000-000000528a01', 'ban528', 'Bán + lắp 528'),
  ('10000000-0000-0000-0000-000000528c02', '30000000-0000-0000-0000-000000528a01', 'xuong528', 'Xưởng 528'),
  ('10000000-0000-0000-0000-000000528c04', '30000000-0000-0000-0000-000000528a01', 'lapb528', 'Lắp B 528');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000528c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000528c01'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000528c02'::uuid, 'san_xuat'),
  ('10000000-0000-0000-0000-000000528c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000528a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005280' || x)::uuid, '30000000-0000-0000-0000-000000528a01', ('00000000-0000-0000-0000-0000005280' || x)::uuid, 'NV 528-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000528001', '10000000-0000-0000-0000-000000528c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528002', '10000000-0000-0000-0000-000000528c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528003', '10000000-0000-0000-0000-000000528c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528004', '10000000-0000-0000-0000-000000528c01', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528005', '10000000-0000-0000-0000-000000528c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528006', '10000000-0000-0000-0000-000000528c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528007', '10000000-0000-0000-0000-000000528c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000528008', '10000000-0000-0000-0000-000000528c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000528a01', '20000000-0000-0000-0000-000000528001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000528c01'), ('xuong', '10000000-0000-0000-0000-000000528c02'), ('lapb', '10000000-0000-0000-0000-000000528c04'),
  ('sale', '20000000-0000-0000-0000-000000528002'), ('qd', '20000000-0000-0000-0000-000000528003'), ('dp', '20000000-0000-0000-0000-000000528004'),
  ('dp2', '20000000-0000-0000-0000-000000528005'), ('khac', '20000000-0000-0000-0000-000000528006'),
  ('doi', '20000000-0000-0000-0000-000000528007'), ('doi2', '20000000-0000-0000-0000-000000528008'),
  ('khach', '40000000-0000-0000-0000-000000528d01');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000528a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('ban'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('ban'), pg_temp.v('doi'), 2),
  (pg_temp.v('ld_dau'), pg_temp.v('ban'), pg_temp.v('khac'), 3), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  (pg_temp.v('khach'), '30000000-0000-0000-0000-000000528a01', pg_temp.v('ban'), 'khach', 'Nguyễn Thị Lan', '0903528528', '12 Lê Lợi');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000528b01', '30000000-0000-0000-0000-000000528a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 528',
   pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.v('khach'), now());
insert into t values ('deal', '50000000-0000-0000-0000-000000528b01');
-- KHÁC đã là thành viên deal từ trước (lý do khác, không do giao đội lắp)
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('deal'), pg_temp.v('khac'), 'tham_gia');

-- người k (đăng nhập) xem được deal không / đọc được SĐT khách không: "true/0903…" hoặc "false/-"
create function pg_temp.thay(k text) returns text language plpgsql as $$
declare v_xem boolean; v_sdt text; begin
  perform pg_temp.la((select auth_user_id from public.nhan_vien where id = pg_temp.v(k)));
  v_xem := public.co_quyen_ban_ghi(pg_temp.v('deal'), 'xem');
  select sdt into v_sdt from public.doi_tac where id = pg_temp.v('khach');
  reset role;
  return v_xem || '/' || coalesce(v_sdt, '-');
end $$;
create function pg_temp.o_deal(k text) returns boolean language sql as $$
  select exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('deal') and nhan_vien_id = pg_temp.v(k)) $$;

select pg_temp.la('00000000-0000-0000-0000-000000528002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('ban'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
set constraints all immediate;   -- chạy trigger 187 (hoãn tới commit) của phần dựng thẻ
set constraints all deferred;

-- ── trước khi đổi: đội cũ ở deal (279), xem được deal + SĐT ──
do $$ begin
  assert pg_temp.o_deal('dp') and pg_temp.o_deal('doi') and pg_temp.o_deal('khac'), 'bàn giao thêm đội vào deal (279)';
  assert pg_temp.thay('doi') = 'true/0903528528', 'đội 1 trước đổi: ' || pg_temp.thay('doi');
  assert pg_temp.thay('dp2') = 'false/-', 'Lắp B không xem deal / khách (trước)';
end $$;


-- ── Sale đổi đơn vị lắp sang Lắp B ──
select pg_temp.la('00000000-0000-0000-0000-000000528002');
do $$ begin perform public.doi_don_vi_lap(pg_temp.v('deal'), pg_temp.v('lapb'), 'Đội nhà bận, thuê ngoài'); end $$;
reset role;
set constraints all immediate;
do $$ begin
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('ld')) = pg_temp.v('lapb'), 'thẻ Lắp đặt sang Lắp B';
  assert not pg_temp.o_deal('doi') and not pg_temp.o_deal('dp'), 'gỡ đội nhà khỏi thành viên deal';
  assert pg_temp.thay('doi') = 'false/-', 'đội nhà sau đổi hết xem deal + SĐT: ' || pg_temp.thay('doi');
  assert pg_temp.o_deal('khac') and pg_temp.thay('khac') = 'true/0903528528', 'người ở deal từ trước giữ nguyên';
  assert not pg_temp.o_deal('dp2') and pg_temp.thay('dp2') = 'false/-', 'đơn vị lắp mới (Lắp B) không vào deal, không xem khách';
  assert pg_temp.thay('sale') = 'true/0903528528', 'Sale vẫn xem';
end $$;

rollback;
