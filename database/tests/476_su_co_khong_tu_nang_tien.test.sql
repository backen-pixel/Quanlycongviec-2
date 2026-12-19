-- Kiểm 476: phát sinh CÓ PHÍ / GIẢM loại "Sự cố…" trên thẻ Lắp đặt không tự thành sự cố (ca 24, 26, 28); giữ hành vi đúng của 471.
--   Trước 476 (--max 475): mục 1 lỗi (dòng tiền thành sự cố "ảnh hưởng", Sale nhận tin, không xoá được). CHÉO: Lắp B, Sale khác không ghi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 · 07 ĐỘI LẮP (lắp A) · 08 QĐ của công ty bán
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004760' || x)::uuid, 'u476' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000476a01', 'h-476', 'H476');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000476c01', '30000000-0000-0000-0000-000000476a01', 'ban476', 'Bán 476'),
  ('10000000-0000-0000-0000-000000476c02', '30000000-0000-0000-0000-000000476a01', 'xuong476', 'Xưởng 476'),
  ('10000000-0000-0000-0000-000000476c03', '30000000-0000-0000-0000-000000476a01', 'lapa476', 'Lắp A 476'),
  ('10000000-0000-0000-0000-000000476c04', '30000000-0000-0000-0000-000000476a01', 'lapb476', 'Lắp B 476');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000476c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000476c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000476c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000476c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000476a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004760' || x)::uuid, '30000000-0000-0000-0000-000000476a01', ('00000000-0000-0000-0000-0000004760' || x)::uuid, 'NV 476-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000476001', '10000000-0000-0000-0000-000000476c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476002', '10000000-0000-0000-0000-000000476c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476003', '10000000-0000-0000-0000-000000476c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476004', '10000000-0000-0000-0000-000000476c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476005', '10000000-0000-0000-0000-000000476c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476006', '10000000-0000-0000-0000-000000476c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476007', '10000000-0000-0000-0000-000000476c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000476008', '10000000-0000-0000-0000-000000476c01', 'quan_doc_xuong', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000476a01', '20000000-0000-0000-0000-000000476001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000476a01'), ('ban', '10000000-0000-0000-0000-000000476c01'), ('xuong', '10000000-0000-0000-0000-000000476c02'),
  ('lapa', '10000000-0000-0000-0000-000000476c03'), ('lapb', '10000000-0000-0000-0000-000000476c04'),
  ('qt', '20000000-0000-0000-0000-000000476001'), ('sale', '20000000-0000-0000-0000-000000476002'), ('qd', '20000000-0000-0000-0000-000000476003'),
  ('dp', '20000000-0000-0000-0000-000000476004'), ('dp2', '20000000-0000-0000-0000-000000476005'), ('sale2', '20000000-0000-0000-0000-000000476006'),
  ('doi', '20000000-0000-0000-0000-000000476007'), ('qdb', '20000000-0000-0000-0000-000000476008');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000476a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('ldvc');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('sx_dau'), pg_temp.v('ban'), pg_temp.v('qdb'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
-- deal đã thắng (công ty bán), phụ trách p_sale
create function pg_temp.deal(k text, p_sale text) returns void language sql as $$
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
  values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'),
          coalesce((select max(so) from public.ban_ghi where module_id = pg_temp.v('crm')), 0) + 1, 'Tủ bếp ' || k, pg_temp.v(p_sale), pg_temp.v(p_sale), now());
  insert into t select k, id from public.ban_ghi where module_id = pg_temp.v('crm') and tieu_de = 'Tủ bếp ' || k;
$$;
-- thẻ Sản xuất của deal ở công ty p_ct, lắp sau p_lap ngày (gọi khi đang là Sale)
create function pg_temp.sx(k text, p_deal text, p_ct text, p_lap int) returns void language plpgsql as $$
begin
  insert into t values (k, public.tao_the_san_xuat(pg_temp.v(p_deal), pg_temp.v(p_ct),
    jsonb_build_object('ngay_lap', pg_temp.ngay(p_lap), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
grant execute on function pg_temp.sx(text, text, text, int) to authenticated;

select pg_temp.deal('deal', 'sale');
select pg_temp.la('00000000-0000-0000-0000-000000476002');
do $$ begin
  perform pg_temp.sx('sx', 'deal', 'xuong', 20);
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
create function pg_temp.so_tin(k text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like 'Sự cố ở%' $$;
create function pg_temp.ps(p_phi boolean, p_tien numeric, p_ghi text, p_giam boolean default false) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', p_phi, 'so_tien', p_tien, 'ghi_chu', p_ghi, 'giam', p_giam) $$;
grant execute on function pg_temp.ps(boolean, numeric, text, boolean) to authenticated;
do $$ begin assert pg_temp.v('loai_su_co') is not null, 'có loại Sự cố (401)'; end $$;

-- ── 1. Ca 24 / 26 / 28: điều phối ghi TIỀN loại "Sự cố" qua đường phát sinh chung → phát sinh thường, không sự cố, không báo Sale ──
select pg_temp.la('00000000-0000-0000-0000-000000476004');
do $$ begin
  insert into t values ('tien', public.ghi_phat_sinh(pg_temp.v('ld'), pg_temp.ps(true, 1500000, 'Nhà xe thuê ngoài đền 2 tấm kính')));
  insert into t values ('giam', public.ghi_phat_sinh(pg_temp.v('ld'), pg_temp.ps(true, 500000, 'Giảm cho khách vì trầy sàn', true)));
end $$;
reset role;
do $$ begin
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('tien')) is null, 'phát sinh có phí loại Sự cố không thành sự cố (trước 476: anh_huong)';
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('giam')) is null, 'phát sinh giảm loại Sự cố không thành sự cố';
  assert pg_temp.so_tin('sale') = 0 and pg_temp.so_tin('dp') = 0 and pg_temp.so_tin('qd') = 0, 'không ai nhận tin sự cố';
  assert (select count(*) from public.chung_tu where ban_ghi_id = pg_temp.v('ld') and loai = 'hoa_don' and trang_thai <> 'huy') = 2, 'phần tiền như cũ (hoá đơn)';
end $$;
-- dòng tiền là phát sinh thường: xoá được (trước 476: "Sự cố không xoá được")
select pg_temp.la('00000000-0000-0000-0000-000000476004');
do $$ begin perform public.xoa_phat_sinh(pg_temp.v('tien')); end $$;
reset role;
do $$ begin assert not exists (select 1 from public.ban_ghi_phat_sinh where id = pg_temp.v('tien')), 'xoá được dòng tiền'; end $$;

-- ── 2. Giữ hành vi đúng của 471 ──
select pg_temp.la('00000000-0000-0000-0000-000000476007');
do $$ begin
  -- không phí, loại Sự cố, đường chung → sự cố tại chỗ (báo điều phối, không báo Sale)
  insert into t values ('sc1', public.ghi_phat_sinh(pg_temp.v('ld'), pg_temp.ps(false, null, 'Vỡ ốc chân tủ')));
  -- không phí, ảnh hưởng hạn → tự nâng "ảnh hưởng", báo Sale
  insert into t values ('sc2', public.ghi_phat_sinh(pg_temp.v('ld'), pg_temp.ps(false, null, 'Tường không phẳng') || '{"so_ngay_han": 2}'));
end $$;
reset role;
do $$ begin
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('sc1')) = 'tai_cho', 'không phí: sự cố tại chỗ';
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('sc2')) = 'anh_huong', 'không phí + ảnh hưởng hạn: ảnh hưởng';
  assert pg_temp.so_tin('dp') = 2 and pg_temp.so_tin('sale') = 1, 'báo như 471';
end $$;
-- báo sự cố tự chọn mức (bao_su_co) có phí: vẫn là sự cố "ảnh hưởng" (ca 28 bước 1)
select pg_temp.la('00000000-0000-0000-0000-000000476004');
do $$ begin
  insert into t values ('sc3', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps(true, 2000000, 'Phải cẩu lên tầng 15') || '{"muc": "tai_cho"}'));
end $$;
reset role;
do $$ begin
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('sc3')) = 'anh_huong', 'bao_su_co có phí: ảnh hưởng';
  assert pg_temp.so_tin('sale') = 2, 'Sale được báo sự cố có phí báo qua bao_su_co';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000476004');
do $$ begin
  assert pg_temp.loi(format('select public.xoa_phat_sinh(%L)', pg_temp.v('sc1'))) like 'Sự cố không xoá được%', 'sự cố vẫn không xoá';
end $$;

-- ── 3. Chéo công ty: Lắp B, Sale (công ty bán) không ghi phát sinh trên thẻ Lắp A; trigger không cho client ──
select pg_temp.la('00000000-0000-0000-0000-000000476005');
do $$ begin
  assert pg_temp.loi(format('select public.ghi_phat_sinh(%L, %L)', pg_temp.v('ld'), pg_temp.ps(false, null, 'Thử chéo'))) like 'Cần quyền%', 'Lắp B không ghi';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000476006');
do $$ begin
  assert pg_temp.loi(format('select public.ghi_phat_sinh(%L, %L)', pg_temp.v('ld'), pg_temp.ps(true, 100000, 'Thử chéo'))) like 'Cần quyền%', 'Sale khác không ghi';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('authenticated', 'public.su_co_truoc_them()', 'execute')
     and not has_function_privilege('anon', 'public.su_co_truoc_them()', 'execute'), 'trigger không cho client';
end $$;

rollback;
