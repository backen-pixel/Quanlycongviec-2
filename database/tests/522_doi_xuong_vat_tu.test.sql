-- Kiểm 522 (soát Sản xuất CHẶN-3): Sale đổi xưởng (295) — yêu cầu vật tư đi theo thẻ sang xưởng mới (hàng hoá riêng xưởng cũ bỏ liên kết),
--   người mua xưởng mới lập đơn được, xưởng cũ thì không; xưởng mới không có người mặc định → quản lý Sản xuất xưởng mới được báo;
--   xưởng cũ không ai trên thẻ → quản lý Sản xuất xưởng cũ được báo; xưởng cũ đã đưa vật tư vào đơn mua → chặn đổi.
--   Trước 522 (--max 521): mục 1 lỗi (yêu cầu ở lại xưởng cũ). Ba công ty: bán, xưởng B, xưởng C. ROLLBACK.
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

-- Sale bàn giao nhầm: deal 1, deal 2 sang Xưởng B; deal 3 sang Xưởng C (chưa ai phụ trách)
select pg_temp.la('00000000-0000-0000-0000-000000522001');
do $$ begin perform pg_temp.sx('sx1', 'd1', 'xb'); perform pg_temp.sx('sx2', 'd2', 'xb'); perform pg_temp.sx('sx3', 'd3', 'xc'); end $$;
reset role;
-- yêu cầu vật tư (như 268 / 299 tự tạo lúc bàn giao): thuộc công ty thẻ; một dòng gắn hàng hoá riêng của Xưởng B, một dòng hàng hoá chung
insert into public.hang_hoa (he_sinh_thai_id, cong_ty_id, ma, ten) values (pg_temp.v('hst'), pg_temp.v('xb'), 'DA-B', 'Đá riêng B'), (pg_temp.v('hst'), null, 'BL-CHUNG', 'Bản lề chung');
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, so_luong, nguoi_tao) values
  (pg_temp.v('hst'), pg_temp.v('xb'), pg_temp.v('sx1'), (select id from public.hang_hoa where ma = 'DA-B'), 'Đá 522', 2, pg_temp.v('sale')),
  (pg_temp.v('hst'), pg_temp.v('xb'), pg_temp.v('sx1'), (select id from public.hang_hoa where ma = 'BL-CHUNG'), 'Bản lề 522', 10, pg_temp.v('sale')),
  (pg_temp.v('hst'), pg_temp.v('xb'), pg_temp.v('sx2'), null, 'Kính 522', 1, pg_temp.v('sale'));
insert into t select 'yc_da', id from public.yeu_cau_vat_tu where ten = 'Đá 522';
insert into t select 'yc_bl', id from public.yeu_cau_vat_tu where ten = 'Bản lề 522';
insert into t select 'yc_kinh', id from public.yeu_cau_vat_tu where ten = 'Kính 522';
insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten) values (pg_temp.v('hst'), pg_temp.v('xb'), 'NCC B 522'), (pg_temp.v('hst'), pg_temp.v('xc'), 'NCC C 522');
insert into t select 'ncc_b', id from public.nha_cung_cap where ten = 'NCC B 522';
insert into t select 'ncc_c', id from public.nha_cung_cap where ten = 'NCC C 522';
create function pg_temp.don(p_ct text, p_ncc text, p_yc text) returns text language sql as $$
  select pg_temp.loi(format('select public.luu_don_mua(%L, null, %L::jsonb)', pg_temp.v(p_ct), jsonb_build_object('ncc_id', pg_temp.v(p_ncc),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Vật tư', 'so_luong', 1, 'don_gia', 1000, 'yeu_cau_id', pg_temp.v(p_yc))))))
$$;
grant execute on function pg_temp.don(text, text, text) to authenticated;

-- ── 1. Deal 1: đổi Xưởng B → Xưởng C (C chưa cài người mặc định) ──
-- mốc trước thao tác (soát vòng 1: "không báo" = KHÔNG phát sinh dòng / gói nào cho phụ trách cũ, mọi nội dung)
reset role;
create temp table moc (k text primary key, tb bigint not null, rt bigint not null);
insert into moc select 'qdb', (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qdb')), (select count(*) from realtime.messages where topic = 'nv:' || pg_temp.v('qdb'));
select pg_temp.la('00000000-0000-0000-0000-000000522001');
do $$ begin perform public.doi_ban_giao_sx(pg_temp.v('d1'), pg_temp.v('xc'), null, 'Nhầm xưởng'); end $$;
reset role;
do $$ begin
  assert (pg_temp.yc('yc_da')).cong_ty_id = pg_temp.v('xc') and (pg_temp.yc('yc_bl')).cong_ty_id = pg_temp.v('xc'),
    'yêu cầu vật tư đi theo thẻ sang Xưởng C — trước 522 vẫn ở ' || (select ten from public.cong_ty where id = (pg_temp.yc('yc_da')).cong_ty_id);
  assert (pg_temp.yc('yc_da')).hang_hoa_id is null and (pg_temp.yc('yc_da')).ten = 'Đá 522', 'hàng hoá riêng Xưởng B bỏ liên kết, giữ tên';
  assert (pg_temp.yc('yc_bl')).hang_hoa_id = (select id from public.hang_hoa where ma = 'BL-CHUNG'), 'hàng hoá chung giữ';
  assert (pg_temp.bg('sx1')).cong_ty_id = pg_temp.v('xc') and (pg_temp.bg('sx1')).phu_trach_id is null, 'thẻ sang C, chưa phụ trách';
  assert pg_temp.tb('qdc', 'sx1') = 1, 'quản lý Sản xuất Xưởng C được báo (thẻ không phụ trách)';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qdb')) = (select tb from moc where k = 'qdb')
     and (select count(*) from realtime.messages where topic = 'nv:' || pg_temp.v('qdb')) = (select rt from moc where k = 'qdb'),
    'phụ trách cũ ở Xưởng B: thẻ sang xưởng khác công ty và không còn vai → KHÔNG phát sinh dòng / gói nào trong thao tác, mọi nội dung (PII-4 bỏ tin; kỳ vọng cũ = 1)';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('qdc') and ban_ghi_id = pg_temp.v('sx1') and noi_dung like '%2 yêu cầu vật tư chuyển theo thẻ%'),
    'tin ghi số yêu cầu chuyển';
end $$;
-- người mua C lập đơn được; người mua B thì không
select pg_temp.la('00000000-0000-0000-0000-000000522005');
do $$ begin assert pg_temp.don('xc', 'ncc_c', 'yc_da') is null, 'người mua Xưởng C lập đơn với yêu cầu đã chuyển: ' || coalesce(pg_temp.don('xc', 'ncc_c', 'yc_da'), ''); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000522004');
do $$ begin assert pg_temp.don('xb', 'ncc_b', 'yc_bl') is not null, 'người mua Xưởng B không còn mua cho thẻ đã đi'; end $$;

-- ── 2. Deal 2: Xưởng B đã đưa kính vào đơn nháp → chặn đổi xưởng ──
do $$ begin assert pg_temp.don('xb', 'ncc_b', 'yc_kinh') is null, 'Xưởng B lập đơn nháp'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000522001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d2'), pg_temp.v('xc'), 'Nhầm xưởng')) like 'Xưởng cũ đã đặt mua%',
    'chặn khi xưởng cũ đã đưa vật tư vào đơn mua';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx2')).cong_ty_id = pg_temp.v('xb') and (pg_temp.yc('yc_kinh')).cong_ty_id = pg_temp.v('xb'), 'không đổi gì';
end $$;

-- ── 3. Deal 3: thẻ ở Xưởng C chưa ai phụ trách → đổi sang Xưởng B: quản lý Sản xuất Xưởng C (xưởng cũ) được báo ──
select pg_temp.la('00000000-0000-0000-0000-000000522001');
do $$ begin perform public.doi_ban_giao_sx(pg_temp.v('d3'), pg_temp.v('xb'), null, 'Nhầm xưởng'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx3')).phu_trach_id = pg_temp.v('qdb') and pg_temp.tb('qdb', 'sx3') = 1, 'xưởng mới: phụ trách mặc định nhận tin';
  assert pg_temp.tb('qdc', 'sx3') = 0 and pg_temp.tb('qdb', 'sx3') = 1, 'thẻ đã sang xưởng mới: quản lý xưởng cũ không còn vai trên thẻ ở công ty khác → không báo; xưởng mới nhận (PII-4 bỏ tin; kỳ vọng cũ: qdc = 1)';
end $$;

rollback;
