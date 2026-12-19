-- Kiểm 520 (soát Sản xuất CHẶN-1): đơn làm lại có ngày lắp riêng (491) KHÔNG bị dời theo ngày lắp deal; thẻ Lắp đặt của nó cũng không;
--   đơn con của nó lấy ngày riêng; xem trước không liệt kê; phần kiểm ngày lấy hàng bỏ qua Lắp đặt của đơn làm lại. Đơn phát sinh không
--   ngày riêng và thẻ chính vẫn dời như 475. Trước 520 (--max 519): mục 2 lỗi (ngày lắp lần 2 bị ghi đè). Xưởng KHÁC công ty với deal. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ xưởng
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005200' || x)::uuid, 'u520' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000520a01', 'h-520', 'H520');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000520c01', '30000000-0000-0000-0000-000000520a01', 'ban520', 'Bán 520'),
  ('10000000-0000-0000-0000-000000520c02', '30000000-0000-0000-0000-000000520a01', 'xuong520', 'Xưởng 520');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000520c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000520c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000520a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005200' || x)::uuid, '30000000-0000-0000-0000-000000520a01', ('00000000-0000-0000-0000-0000005200' || x)::uuid, 'NV 520-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000520001', '10000000-0000-0000-0000-000000520c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000520002', '10000000-0000-0000-0000-000000520c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000520a01'), ('ban', '10000000-0000-0000-0000-000000520c01'), ('xuong', '10000000-0000-0000-0000-000000520c02'),
  ('sale', '20000000-0000-0000-0000-000000520001'), ('qd', '20000000-0000-0000-0000-000000520002');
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
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal 520', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Deal 520';

-- Sale bàn giao, lắp sau 20 ngày
select pg_temp.la('00000000-0000-0000-0000-000000520001');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
-- Quản đốc: đơn làm lại, ngày lắp lần 2 riêng = +40; đơn phát sinh không ngày riêng (theo deal); đơn phát sinh của đơn làm lại
select pg_temp.la('00000000-0000-0000-0000-000000520002');
do $$ begin
  insert into t values ('ll', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', jsonb_build_object('tieu_de', 'Làm lại cánh', 'ngay_lap', pg_temp.ngay(40))));
  insert into t values ('ps', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', jsonb_build_object('tieu_de', 'Phát sinh kệ')));
  insert into t values ('llc', public.tao_sx_con(pg_temp.v('ll'), 'phat_sinh', jsonb_build_object('tieu_de', 'Phát sinh của làm lại')));
end $$;
reset role;
-- thẻ Lắp đặt của đơn làm lại (deal → SX → làm lại → Lắp đặt: 3 bước), dựng thẳng như test 475
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, nguoi_tao, ngay_lap)
values ('50000000-0000-0000-0000-000000520d01', pg_temp.v('hst'), pg_temp.v('xuong'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 900, 'Lắp lần 2', pg_temp.v('qd'), pg_temp.ngay(40));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (pg_temp.v('ll'), '50000000-0000-0000-0000-000000520d01', 'tay:ldvc', null, 'tom_tat');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values ('50000000-0000-0000-0000-000000520d01', pg_temp.v('qd'), 'tham_gia');
insert into t values ('ld_ll', '50000000-0000-0000-0000-000000520d01');
do $$ begin
  assert (pg_temp.bg('ll')).ngay_lap = pg_temp.ngay(40) and (pg_temp.bg('ps')).ngay_lap = pg_temp.ngay(20), 'ban đầu: làm lại +40, phát sinh theo deal +20';
  assert (pg_temp.bg('ll')).han_chot <= pg_temp.ngay(38), 'hạn làm lại theo ngày lắp riêng';
end $$;

-- ── 1. Xem trước: đơn làm lại, đơn con của nó và Lắp đặt của nó không nằm trong danh sách sẽ dời ──
select pg_temp.la('00000000-0000-0000-0000-000000520001');
do $$ declare v jsonb := public.xem_truoc_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(25)); begin
  assert exists (select 1 from jsonb_array_elements(v -> 'the') e where (e ->> 'id')::uuid = pg_temp.v('sx'))
     and exists (select 1 from jsonb_array_elements(v -> 'the') e where (e ->> 'id')::uuid = pg_temp.v('ps')), 'xem trước có thẻ chính + đơn phát sinh';
  assert not exists (select 1 from jsonb_array_elements(v -> 'the') e where (e ->> 'id')::uuid in (pg_temp.v('ll'), pg_temp.v('llc'), pg_temp.v('ld_ll'))),
    'xem trước không có đơn làm lại / đơn con / Lắp đặt của nó: ' || v::text;
end $$;

-- ── 2. Khách xin dời lần lắp ĐẦU sang +25: lần lắp 2 (+40) giữ nguyên ──
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(25), 'Khách xin dời', 'khach'); end $$;
reset role;
do $$ declare x public.ban_ghi := pg_temp.bg('ll'); begin
  assert x.ngay_lap = pg_temp.ngay(40), 'đơn làm lại giữ ngày lắp riêng — trước 520 bị ghi đè thành ' || x.ngay_lap;
  assert x.han_chot <= x.ngay_lap and x.ngay_xong_kh <= x.ngay_lap, 'hạn xưởng không sau ngày lắp';
  assert (pg_temp.bg('ld_ll')).ngay_lap = pg_temp.ngay(40), 'Lắp đặt của đơn làm lại giữ ngày';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id in (pg_temp.v('ll'), pg_temp.v('ld_ll'), pg_temp.v('llc')) and noi_dung like 'Ngày lắp của%'),
    'không báo sai cho đơn làm lại';
  assert (pg_temp.bg('sx')).ngay_lap = pg_temp.ngay(25) and (pg_temp.bg('ps')).ngay_lap = pg_temp.ngay(25), 'thẻ chính + phát sinh không ngày riêng vẫn dời (475)';
  assert (pg_temp.bg('deal')).ngay_lap = pg_temp.ngay(25), 'deal đổi ngày';
end $$;

-- ── 3. Đơn con của đơn làm lại lấy ngày lắp lần 2, cũng không dời ──
do $$ begin
  assert (pg_temp.bg('llc')).ngay_lap = pg_temp.ngay(40), 'đơn con của làm lại theo ngày riêng: ' || coalesce((pg_temp.bg('llc')).ngay_lap::text, '-');
end $$;

-- ── 4. Phần kiểm ngày lấy hàng bỏ qua Lắp đặt của đơn làm lại (lấy hàng +38 không chặn dời lần lắp đầu về +22) ──
update public.ban_ghi set ngay_giao = pg_temp.ngay(38) where id = pg_temp.v('ld_ll');
select pg_temp.la('00000000-0000-0000-0000-000000520001');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L, %L)', pg_temp.v('deal'), pg_temp.ngay(22), 'Khách muốn sớm')) is null, 'không vướng ngày lấy hàng lần 2';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).ngay_lap = pg_temp.ngay(22) and (pg_temp.bg('ll')).ngay_lap = pg_temp.ngay(40), 'lần 1 dời, lần 2 giữ';
  -- cờ chỉ ghi qua hàm; hàm nội bộ không lộ ra API
  assert not has_table_privilege('authenticated', 'public.ban_ghi', 'update'), 'authenticated không sửa thẳng ban_ghi';
  assert not has_function_privilege('authenticated', 'public.the_lap_rieng(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.the_lap_rieng(uuid)', 'execute'), 'hàm nội bộ';
end $$;

rollback;
