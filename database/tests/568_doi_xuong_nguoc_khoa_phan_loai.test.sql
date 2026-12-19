-- Kiểm 568 (vòng 11 S9 / X3): xưởng đổi nhầm thẻ sang Xưởng C (xưởng cũ mất quyền) → Sale đưa về được dù thẻ có việc xong (việc xong giữ);
--   "Phân loại" của thẻ Sản xuất nối deal không sửa thẳng được (dat_truong_ban_ghi), chỉ qua nút đổi; thẻ SX không nối deal sửa như cũ.
--   Trước 568 (--max 567): mục 1 lỗi "Thẻ Sản xuất đã có việc xong". Fixture như 567. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ B (người mặc định B) · 03 QĐ C (KHÔNG là người mặc định C) · 04 QT B (người mua B) · 05 QT C (người mua C)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005220' || x)::uuid, 'u522' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000522a01', 'h-522', 'H522');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000522c01', '30000000-0000-0000-0000-000000522a01', 'ban522', 'Bán 522'),
  ('10000000-0000-0000-0000-000000522c02', '30000000-0000-0000-0000-000000522a01', 'xb522', 'Xưởng B 522'),
  ('10000000-0000-0000-0000-000000522c03', '30000000-0000-0000-0000-000000522a01', 'xc522', 'Xưởng C 522');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000522c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000522c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000522c03'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000522a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005220' || x)::uuid, '30000000-0000-0000-0000-000000522a01', ('00000000-0000-0000-0000-0000005220' || x)::uuid, 'NV 522-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000522001', '10000000-0000-0000-0000-000000522c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000522002', '10000000-0000-0000-0000-000000522c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000522003', '10000000-0000-0000-0000-000000522c03', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000522004', '10000000-0000-0000-0000-000000522c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000522005', '10000000-0000-0000-0000-000000522c03', 'quan_tri', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.yc(k text) returns public.yeu_cau_vat_tu language sql security definer as $$ select * from public.yeu_cau_vat_tu where id = pg_temp.v(k) $$;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.tb(k_nv text, k_the text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(k_nv) and ban_ghi_id = pg_temp.v(k_the) and noi_dung like 'Sale đổi bàn giao%' $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000522a01'), ('ban', '10000000-0000-0000-0000-000000522c01'),
  ('xb', '10000000-0000-0000-0000-000000522c02'), ('xc', '10000000-0000-0000-0000-000000522c03'),
  ('sale', '20000000-0000-0000-0000-000000522001'), ('qdb', '20000000-0000-0000-0000-000000522002'), ('qdc', '20000000-0000-0000-0000-000000522003'),
  ('qtb', '20000000-0000-0000-0000-000000522004'), ('qtc', '20000000-0000-0000-0000-000000522005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xb', 'xc'));
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
-- chỉ Xưởng B có người mặc định cột đầu
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xb'), pg_temp.v('qdb'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
select ('50000000-0000-0000-0000-000000522b0' || n)::uuid, pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), n, 'Deal 522-' || n,
       pg_temp.v('sale'), pg_temp.v('sale'), now() from generate_series(1, 3) n;
insert into t values ('d1', '50000000-0000-0000-0000-000000522b01'), ('d2', '50000000-0000-0000-0000-000000522b02'), ('d3', '50000000-0000-0000-0000-000000522b03');
create function pg_temp.sx(k text, p_deal text, p_ct text) returns void language plpgsql as $$
begin
  insert into t values (k, public.tao_the_san_xuat(pg_temp.v(p_deal), pg_temp.v(p_ct),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
grant execute on function pg_temp.sx(text, text, text) to authenticated;
create function pg_temp.tbx(k_nv text, k_the text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(k_nv) and ban_ghi_id = pg_temp.v(k_the) and noi_dung like 'Xưởng đổi bàn giao%' $$;
create function pg_temp.lc(k text) returns jsonb language sql as $$ select public.lua_chon_doi_xuong(pg_temp.v(k)) $$;
grant execute on function pg_temp.lc(text) to authenticated;
-- 06: quản trị HST
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000522006', 'u522-06@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000522006', pg_temp.v('hst'), '00000000-0000-0000-0000-000000522006', 'QT HST 567', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values (pg_temp.v('hst'), '20000000-0000-0000-0000-000000522006');

-- Sale bàn giao deal 1, deal 2 sang Xưởng B (Tủ bếp); Xưởng B tiếp nhận thẻ deal 1
select pg_temp.la('00000000-0000-0000-0000-000000522001');
do $$ begin perform pg_temp.sx('sx1', 'd1', 'xb'); perform pg_temp.sx('sx2', 'd2', 'xb'); end $$;
reset role;
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong, nguoi_tao)
values (pg_temp.v('hst'), pg_temp.v('xb'), pg_temp.v('sx1'), 'Kính 567', 1, pg_temp.v('sale'));
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, xong_luc) values (pg_temp.v('sx1'), 'Đo 567 (đã xong)', now()), (pg_temp.v('sx1'), 'Cắt 567 (chưa xong)', null);
select pg_temp.la('00000000-0000-0000-0000-000000522002');
do $$ begin perform public.tiep_nhan_the(pg_temp.v('sx1')); end $$;
reset role;
insert into t select 'cot_sx1', (pg_temp.bg('sx1')).buoc_id;

-- ── 1. QĐ B đổi nhầm sang Xưởng C → mất quyền; Sale đưa về Xưởng B (thẻ chờ tiếp nhận, có việc xong) ──
select pg_temp.la('00000000-0000-0000-0000-000000522002');
do $$ begin perform public.doi_xuong_the_sx(pg_temp.v('sx1'), pg_temp.v('xc'), null, 'Đổi nhầm'); end $$;
do $$ begin
  assert pg_temp.loi(format('select public.doi_xuong_the_sx(%L, %L, null, %L)', pg_temp.v('sx1'), pg_temp.v('xb'), 'Đưa về')) like 'Chỉ người phụ trách%', 'xưởng cũ hết quyền';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000522001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('xb'), 'Xưởng đổi nhầm, đưa về')) is null,
    'Sale đưa về được: ' || coalesce(pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('xb'), 'Xưởng đổi nhầm, đưa về')), '');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx1')).cong_ty_id = pg_temp.v('xb') and (pg_temp.bg('sx1')).tiep_nhan_luc is null, 'về Xưởng B, chờ tiếp nhận';
  assert exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('sx1') and tieu_de = 'Đo 567 (đã xong)'), 'việc xong vẫn giữ';
  assert (select bool_and(cong_ty_id = pg_temp.v('xb')) from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('sx1')), 'vật tư về Xưởng B';
  assert pg_temp.tb('qdb', 'sx1') = 1, 'QĐ B (người mặc định) được báo thẻ về';
end $$;

-- ── 2. "Phân loại" thẻ SX nối deal: sửa thẳng bị chặn (cả QĐ B có quyền sửa), nút đổi vẫn được ──
select pg_temp.la('00000000-0000-0000-0000-000000522002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_truong_ban_ghi(%L, %L::jsonb)', pg_temp.v('sx2'), jsonb_build_object(pg_temp.v('pl_loai'), 'Cửa'))) like 'Thẻ Sản xuất của deal — đổi phân loại%',
    'sửa thẳng Phân loại bị chặn: ' || coalesce(pg_temp.loi(format('select public.dat_truong_ban_ghi(%L, %L::jsonb)', pg_temp.v('sx2'), jsonb_build_object(pg_temp.v('pl_loai'), 'Cửa'))), 'ĐƯỢC');
  assert pg_temp.loi(format('select public.dat_truong_ban_ghi(%L, %L::jsonb)', pg_temp.v('sx2'), jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))) is null, 'giữ nguyên loại: lưu được';
  perform public.doi_xuong_the_sx(pg_temp.v('sx2'), null, 'Cửa', 'Sale báo nhầm loại');
end $$;
reset role;
do $$ begin assert public.phan_loai_the(pg_temp.v('sx2')) = 'Cửa', 'nút đổi loại vẫn chạy'; end $$;
-- thẻ SX không nối deal: sửa như cũ
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, nguoi_tao, truong)
values ('50000000-0000-0000-0000-000000568e01', pg_temp.v('hst'), pg_temp.v('xb'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 9568, 'SX tự tạo 568',
        pg_temp.v('qdb'), jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'));
update public.ban_ghi set truong = jsonb_build_object(pg_temp.v('pl_loai'), 'Cửa') where id = '50000000-0000-0000-0000-000000568e01';
do $$ begin assert public.phan_loai_the('50000000-0000-0000-0000-000000568e01') = 'Cửa', 'thẻ không nối deal sửa loại như cũ'; end $$;

rollback;
