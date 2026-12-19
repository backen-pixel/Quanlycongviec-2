-- Kiểm 477: Sale (phụ trách deal) xem được thẻ Sản xuất CÙNG công ty với deal, vai "Xem", không thành phụ trách (ca 13, 16).
--   Trước 477 (--max 476): mục 1 lỗi (403). CHÉO CÔNG TY: thẻ xưởng công ty khác không thêm Sale, kể cả khi Sale làm ở đó; không dòng chéo. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 · 07 ĐỘI LẮP (lắp A) · 08 QĐ của công ty bán
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004770' || x)::uuid, 'u477' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000477a01', 'h-477', 'H477');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000477c01', '30000000-0000-0000-0000-000000477a01', 'ban477', 'Bán 477'),
  ('10000000-0000-0000-0000-000000477c02', '30000000-0000-0000-0000-000000477a01', 'xuong477', 'Xưởng 477'),
  ('10000000-0000-0000-0000-000000477c03', '30000000-0000-0000-0000-000000477a01', 'lapa477', 'Lắp A 477'),
  ('10000000-0000-0000-0000-000000477c04', '30000000-0000-0000-0000-000000477a01', 'lapb477', 'Lắp B 477');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000477c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000477c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000477c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000477c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000477a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004770' || x)::uuid, '30000000-0000-0000-0000-000000477a01', ('00000000-0000-0000-0000-0000004770' || x)::uuid, 'NV 477-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000477001', '10000000-0000-0000-0000-000000477c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477002', '10000000-0000-0000-0000-000000477c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477003', '10000000-0000-0000-0000-000000477c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477004', '10000000-0000-0000-0000-000000477c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477005', '10000000-0000-0000-0000-000000477c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477006', '10000000-0000-0000-0000-000000477c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477007', '10000000-0000-0000-0000-000000477c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000477008', '10000000-0000-0000-0000-000000477c01', 'quan_doc_xuong', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000477a01', '20000000-0000-0000-0000-000000477001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000477a01'), ('ban', '10000000-0000-0000-0000-000000477c01'), ('xuong', '10000000-0000-0000-0000-000000477c02'),
  ('lapa', '10000000-0000-0000-0000-000000477c03'), ('lapb', '10000000-0000-0000-0000-000000477c04'),
  ('qt', '20000000-0000-0000-0000-000000477001'), ('sale', '20000000-0000-0000-0000-000000477002'), ('qd', '20000000-0000-0000-0000-000000477003'),
  ('dp', '20000000-0000-0000-0000-000000477004'), ('dp2', '20000000-0000-0000-0000-000000477005'), ('sale2', '20000000-0000-0000-0000-000000477006'),
  ('doi', '20000000-0000-0000-0000-000000477007'), ('qdb', '20000000-0000-0000-0000-000000477008');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000477a01' and ma in ('crm', 'san_xuat', 'ldvc');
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

create function pg_temp.xem(p_uid text, k text) returns boolean language plpgsql as $$
declare r boolean;
begin
  perform pg_temp.la(p_uid::uuid);
  r := public.co_quyen_ban_ghi(pg_temp.v(k), 'xem');
  reset role;
  return r;
end $$;
create function pg_temp.vai(k_the text, k_nv text) returns text language sql as $$
  select vai || case when cheo then ':cheo' else '' end from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v(k_the) and nhan_vien_id = pg_temp.v(k_nv) $$;

select pg_temp.deal('deal', 'sale');
select pg_temp.deal('deal_b', 'sale');
select pg_temp.deal('deal_x', 'sale');
select pg_temp.deal('deal_y', 'sale');

-- ── 1. Thẻ Sản xuất CÙNG công ty với deal: Sale vai "Xem", không phụ trách; mở được thẻ (ca 13, 16: trước 477 là 403) ──
select pg_temp.la('00000000-0000-0000-0000-000000477002');
do $$ begin perform pg_temp.sx('sx', 'deal', 'ban', 20); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).phu_trach_id = pg_temp.v('qdb'), 'phụ trách = người mặc định cột đầu (466), không phải Sale';
  assert pg_temp.vai('sx', 'sale') = 'theo_doi', 'Sale vai Xem, không cờ chéo: ' || coalesce(pg_temp.vai('sx', 'sale'), 'không có');
  assert pg_temp.xem('00000000-0000-0000-0000-000000477002', 'sx'), 'Sale mở được thẻ Sản xuất của deal mình (trước 477: 403)';
  assert not pg_temp.xem('00000000-0000-0000-0000-000000477006', 'sx'), 'Sale khác (cùng công ty) vẫn không mở được';
end $$;
-- không hơn trước 466: không bàn giao, không xoá thẻ Sản xuất (sửa thẻ: theo vai trò, như khi Sale là phụ trách trước 466)
select pg_temp.la('00000000-0000-0000-0000-000000477002');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('sx'), 'ban_giao') and not coalesce(public.co_quyen_ban_ghi(pg_temp.v('sx'), 'xoa'), false), 'Sale không bàn giao / xoá thẻ';
end $$;
reset role;
-- cột đầu chưa có người mặc định: thẻ không phụ trách (466 giữ), Sale vẫn chỉ là "Xem"
delete from public.module_buoc_nguoi where cong_ty_id = pg_temp.v('ban');
select pg_temp.la('00000000-0000-0000-0000-000000477002');
do $$ begin perform pg_temp.sx('sx_b', 'deal_b', 'ban', 20); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx_b')).phu_trach_id is null, 'không phụ trách (466)';
  assert pg_temp.vai('sx_b', 'sale') = 'theo_doi' and pg_temp.xem('00000000-0000-0000-0000-000000477002', 'sx_b'), 'Sale vai Xem';
end $$;

-- ── 2. CHÉO CÔNG TY: thẻ ở xưởng công ty khác — không thêm Sale, Sale vẫn không mở được (như sau 466) ──
select pg_temp.la('00000000-0000-0000-0000-000000477002');
do $$ begin perform pg_temp.sx('sx_x', 'deal_x', 'xuong', 20); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx_x')).phu_trach_id = pg_temp.v('qd'), 'phụ trách = quản đốc xưởng';
  assert pg_temp.vai('sx_x', 'sale') is null, 'không thêm Sale vào thẻ công ty khác';
  assert not pg_temp.xem('00000000-0000-0000-0000-000000477002', 'sx_x'), 'Sale không mở được thẻ xưởng công ty khác';
end $$;
-- Sale cũng làm ở công ty xưởng (trước 466 thành phụ trách): vẫn không thêm — quyền giữa công ty là việc TRÌNH
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values (pg_temp.v('sale'), pg_temp.v('xuong'), 'nhan_vien', '2024-01-01');
select pg_temp.la('00000000-0000-0000-0000-000000477002');
do $$ begin perform pg_temp.sx('sx_y', 'deal_y', 'xuong', 20); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx_y')).phu_trach_id = pg_temp.v('qd') and pg_temp.vai('sx_y', 'sale') is null, 'thẻ công ty khác: không thêm Sale, kể cả khi Sale làm ở đó';
  assert not exists (select 1 from public.ban_ghi_nguoi where cheo and ban_ghi_id in (pg_temp.v('sx'), pg_temp.v('sx_b'), pg_temp.v('sx_x'), pg_temp.v('sx_y'))),
    'không dòng chéo nào';
end $$;

rollback;
