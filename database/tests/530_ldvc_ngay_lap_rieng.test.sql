-- Kiểm 530 (soát Sản xuất vòng 2, CHẶN-V2-1): bàn giao Lắp đặt cho đơn làm lại có ngày lắp riêng (520) — lấy hàng được sau ngày lắp deal,
--   thẻ Lắp đặt mang ngày lắp riêng; dời ngày lắp deal thì Lắp đặt chính dời, Lắp đặt đơn làm lại giữ. Thẻ chính vẫn kiểm theo ngày deal.
--   Trước 530 (--skip 530): mục 1 lỗi ("Ngày lấy hàng … sau ngày lắp …" theo ngày deal). Xưởng KHÁC công ty với deal. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ xưởng
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005300' || x)::uuid, 'u530' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000530a01', 'h-530', 'H530');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000530c01', '30000000-0000-0000-0000-000000530a01', 'ban530', 'Bán 530'),
  ('10000000-0000-0000-0000-000000530c02', '30000000-0000-0000-0000-000000530a01', 'xuong530', 'Xưởng 530');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000530c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000530c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000530a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005300' || x)::uuid, '30000000-0000-0000-0000-000000530a01', ('00000000-0000-0000-0000-0000005300' || x)::uuid, 'NV 530-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000530001', '10000000-0000-0000-0000-000000530c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000530002', '10000000-0000-0000-0000-000000530c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000530a01'), ('ban', '10000000-0000-0000-0000-000000530c01'), ('xuong', '10000000-0000-0000-0000-000000530c02'),
  ('sale', '20000000-0000-0000-0000-000000530001'), ('qd', '20000000-0000-0000-0000-000000530002');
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
values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal 530', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Deal 530';

-- Sale bàn giao, lắp sau 20 ngày; quản đốc tạo đơn làm lại có ngày lắp lần 2 riêng = +40
select pg_temp.la('00000000-0000-0000-0000-000000530001');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000530002');
do $$ begin
  insert into t values ('ll', public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', jsonb_build_object('tieu_de', 'Làm lại cánh', 'ngay_lap', pg_temp.ngay(40))));
end $$;

-- ── 1. Bàn giao Lắp đặt cho đơn làm lại: lấy hàng +38 (sau ngày lắp deal +20, trước ngày lắp riêng +40) → được, thẻ Lắp đặt lắp +40 ──
do $$ declare e text; begin
  e := pg_temp.loi(format('insert into t values (%L, public.tao_the_ldvc(%L, null, %L::jsonb))', 'ld_ll', pg_temp.v('ll'), jsonb_build_object('ngay_giao', pg_temp.ngay(38))));
  assert e is null, 'bàn giao Lắp đặt đơn làm lại, lấy hàng trước ngày lắp riêng — trước 530: ' || coalesce(e, '');
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, null, %L::jsonb)', pg_temp.v('sx'), jsonb_build_object('ngay_giao', pg_temp.ngay(25))))
    like 'Ngày lấy hàng % sau ngày lắp %', 'thẻ chính vẫn kiểm theo ngày lắp deal';
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), null, jsonb_build_object('ngay_giao', pg_temp.ngay(18))));
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld_ll')).ngay_lap = pg_temp.ngay(40) and (pg_temp.bg('ld_ll')).ngay_giao = pg_temp.ngay(38), 'thẻ Lắp đặt đơn làm lại lắp theo ngày riêng';
  assert (pg_temp.bg('ld')).ngay_lap = pg_temp.ngay(20), 'thẻ Lắp đặt chính theo deal';
end $$;

-- ── 2. Sale dời lần lắp đầu sang +25: Lắp đặt chính dời, Lắp đặt của đơn làm lại giữ +40 (đúng ngày lần 2) ──
select pg_temp.la('00000000-0000-0000-0000-000000530001');
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(25), 'Khách xin dời', 'khach'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).ngay_lap = pg_temp.ngay(25) and (pg_temp.bg('ld_ll')).ngay_lap = pg_temp.ngay(40) and (pg_temp.bg('ll')).ngay_lap = pg_temp.ngay(40),
    'lần 1 dời, lần 2 (SX + Lắp đặt) giữ';
  assert not has_function_privilege('anon', 'public.tao_the_ldvc(uuid, uuid, jsonb)', 'execute'), 'anon không gọi được';
end $$;

rollback;
