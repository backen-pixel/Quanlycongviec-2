-- Kiểm 289: tong_quan_vat_tu(công ty) — vật tư của các dự án (deal gốc) thuộc công ty, đúng quyền từng dòng.
--   Bán có deal 1 (lắp sau 4 ngày → hạn hoàn thiện SX còn 2 ngày) và deal 2 (lắp sau 30 ngày); thẻ SX nằm ở Xưởng (công ty khác, cùng HST).
--   Deal 1: 1 yêu cầu chờ mua, 1 đã đặt (đơn DM-1 trễ hẹn 2 ngày), 1 đã về, 1 huỷ. Deal 2: 1 chờ mua, 1 đã đặt (đơn DM-2 chưa tới hẹn).
--   Không tính: deal của chính Xưởng, thẻ SX không có deal, đơn nháp.
--   01 GĐ (quản trị Bán + Xưởng) · 02 SALE (phụ trách deal, không có gì ở xưởng) → null · 03 QĐ (phụ trách thẻ SX) ·
--   04 MH (mua hàng xưởng: thấy số, không thấy tên deal) · 05 QT chỉ ở Bán → 0 + bi_an · 06 X (HST khác) → null. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.nay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.nay(int) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002890' || x)::uuid, 'u289' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000289a01', 'h-289', 'H289'), ('30000000-0000-0000-0000-000000289a02', 'h-289b', 'H289b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000289c01', '30000000-0000-0000-0000-000000289a01', 'ban289', 'Bán 289'),
  ('10000000-0000-0000-0000-000000289c02', '30000000-0000-0000-0000-000000289a01', 'xuong289', 'Xưởng 289'),
  ('10000000-0000-0000-0000-000000289c03', '30000000-0000-0000-0000-000000289a02', 'x289', 'Công ty 289X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002890' || x)::uuid, case when x = '06' then '30000000-0000-0000-0000-000000289a02' else '30000000-0000-0000-0000-000000289a01' end::uuid,
  ('00000000-0000-0000-0000-0000002890' || x)::uuid, 'NV 289-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000289001', '10000000-0000-0000-0000-000000289c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000289001', '10000000-0000-0000-0000-000000289c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000289002', '10000000-0000-0000-0000-000000289c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000289003', '10000000-0000-0000-0000-000000289c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000289004', '10000000-0000-0000-0000-000000289c02', 'mua_hang', '2024-01-01'),
  ('20000000-0000-0000-0000-000000289005', '10000000-0000-0000-0000-000000289c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000289006', '10000000-0000-0000-0000-000000289c03', 'quan_tri', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000289c01'), ('xuong', '10000000-0000-0000-0000-000000289c02'),
  ('sale', '20000000-0000-0000-0000-000000289002'), ('qd', '20000000-0000-0000-0000-000000289003'),
  ('d1', '50000000-0000-0000-0000-000000289b01'), ('d2', '50000000-0000-0000-0000-000000289b02'), ('d3', '50000000-0000-0000-0000-000000289b03'),
  ('s1', '50000000-0000-0000-0000-000000289b11'), ('s2', '50000000-0000-0000-0000-000000289b12'), ('s3', '50000000-0000-0000-0000-000000289b13'),
  ('s4', '50000000-0000-0000-0000-000000289b14');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000289a01' and ma in ('crm', 'san_xuat');
insert into t select 'buoc', b.id from public.module_buoc b join public.module_pipeline p on p.id = b.pipeline_id
  where p.module_id = pg_temp.v('crm') and p.cong_ty_id is null and b.nhom = 'deal' and b.loai = 'thuong' and b.dang_hoat_dong order by b.thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap) values
  (pg_temp.v('d1'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),   1, 'Tủ bếp 289',      pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.nay(4)),
  (pg_temp.v('d2'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),   2, 'Tủ áo 289',       pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.nay(30)),
  (pg_temp.v('d3'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), pg_temp.v('crm'),      pg_temp.v('buoc'),   3, 'Deal của xưởng',  pg_temp.v('qd'),   pg_temp.v('qd'),   pg_temp.nay(1)),
  (pg_temp.v('s1'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'Lệnh SX 289-1',   pg_temp.v('qd'),   pg_temp.v('qd'),   null),
  (pg_temp.v('s2'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 2, 'Lệnh SX 289-2',   pg_temp.v('qd'),   pg_temp.v('qd'),   null),
  (pg_temp.v('s3'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 3, 'Lệnh SX của xưởng', pg_temp.v('qd'), pg_temp.v('qd'),   null),
  (pg_temp.v('s4'), '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 4, 'Lệnh SX không deal', pg_temp.v('qd'), pg_temp.v('qd'),  pg_temp.nay(1));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('d1'), pg_temp.v('s1'), 'tay:san_xuat', null, 'tom_tat'), (pg_temp.v('d2'), pg_temp.v('s2'), 'tay:san_xuat', null, 'tom_tat'),
  (pg_temp.v('d3'), pg_temp.v('s3'), 'tay:san_xuat', null, 'tom_tat');

insert into public.yeu_cau_vat_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong, trang_thai)
select ('60000000-0000-0000-0000-0000002890' || x.so)::uuid, '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), pg_temp.v(x.the), 'Vật tư ' || x.so, 1, x.tt
from (values ('01', 's1', 'cho_mua'), ('02', 's1', 'da_dat'), ('03', 's1', 'da_ve'), ('04', 's1', 'huy'), ('05', 's2', 'cho_mua'), ('06', 's2', 'da_dat'),
             ('07', 's3', 'cho_mua'), ('08', 's4', 'cho_mua')) x(so, the, tt);
insert into public.nha_cung_cap (id, he_sinh_thai_id, cong_ty_id, ten) values
  ('62000000-0000-0000-0000-000000289e01', '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), 'NCC 289');
insert into public.don_mua (id, he_sinh_thai_id, cong_ty_id, so, ncc_id, trang_thai, ngay_hen_giao) values
  ('61000000-0000-0000-0000-000000289e01', '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), 1, '62000000-0000-0000-0000-000000289e01', 'da_gui', pg_temp.nay(-2)),
  ('61000000-0000-0000-0000-000000289e02', '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), 2, '62000000-0000-0000-0000-000000289e01', 'da_gui', pg_temp.nay(5)),
  ('61000000-0000-0000-0000-000000289e03', '30000000-0000-0000-0000-000000289a01', pg_temp.v('xuong'), 3, '62000000-0000-0000-0000-000000289e01', 'nhap', pg_temp.nay(-9));
insert into public.don_mua_dong (don_mua_id, thu_tu, ten, so_luong, don_gia, yeu_cau_id) values
  ('61000000-0000-0000-0000-000000289e01', 1, 'Vật tư 02', 1, 123456, '60000000-0000-0000-0000-000000289002'),
  ('61000000-0000-0000-0000-000000289e02', 1, 'Vật tư 06', 1, 123456, '60000000-0000-0000-0000-000000289006'),
  ('61000000-0000-0000-0000-000000289e03', 1, 'Vật tư 01 (nháp)', 1, 123456, '60000000-0000-0000-0000-000000289001');

-- ── GĐ (quản trị Bán + Xưởng): đủ số, tên deal, mở được thẻ ──
select pg_temp.la('00000000-0000-0000-0000-000000289001');
do $$ declare v jsonb; begin
  v := public.tong_quan_vat_tu(pg_temp.v('ban'));
  assert (v ->> 'cho_mua')::int = 2 and (v ->> 'don_mua_tre')::int = 1 and (v ->> 'thieu_vat_tu')::int = 1, 'GĐ: ba số: ' || v::text;
  assert v -> 'duoi_muc_ton' = 'null'::jsonb and v -> 'chua_co' = '["muc_ton"]'::jsonb and not (v ->> 'bi_an')::boolean, 'GĐ: chưa có mức tồn, không dòng ẩn: ' || v::text;
  assert v -> 'ds_don_mua_tre' = jsonb_build_array(jsonb_build_object('ma', 'DM-00001', 'ncc', 'NCC 289', 'ngay_hen_giao', pg_temp.nay(-2), 'so_ngay', 2,
    'deal_id', pg_temp.v('d1'), 'tieu_de', 'Tủ bếp 289', 'xem_du_an', true)), 'GĐ: đơn mua trễ: ' || (v -> 'ds_don_mua_tre')::text;
  assert v -> 'ds_thieu_vat_tu' = jsonb_build_array(jsonb_build_object('deal_id', pg_temp.v('d1'), 'tieu_de', 'Tủ bếp 289', 'the_id', pg_temp.v('s1'), 'mo_duoc', true,
    'xuong', 'Xưởng 289', 'han', pg_temp.nay(2), 'so_ngay', 2, 'so_yeu_cau', 2, 'xem_du_an', true)), 'GĐ: dự án thiếu vật tư: ' || (v -> 'ds_thieu_vat_tu')::text;
  assert v -> 'can_xu_ly' = jsonb_build_array(jsonb_build_object('loai', 'vat_tu_chua_ve', 'deal_id', pg_temp.v('d1'), 'tieu_de', 'Tủ bếp 289', 'phan', 'san_xuat',
    'the_id', pg_temp.v('s1'), 'mo_duoc', true, 'nguoi', 'NV 289-03', 'so_ngay', 2)), 'GĐ: dòng cần xử lý: ' || (v -> 'can_xu_ly')::text;
  assert v::text !~ '123456', 'không có giá mua: ' || v::text;
  -- xem theo công ty Xưởng: chỉ dự án (deal) của chính Xưởng
  v := public.tong_quan_vat_tu(pg_temp.v('xuong'));
  assert (v ->> 'cho_mua')::int = 1 and (v ->> 'don_mua_tre')::int = 0 and (v ->> 'thieu_vat_tu')::int = 1, 'GĐ xem Xưởng: chỉ deal của xưởng: ' || v::text;
end $$;
reset role;

-- ── SALE (phụ trách deal, không có quyền thu mua, không xem được thẻ xưởng): null ──
select pg_temp.la('00000000-0000-0000-0000-000000289002');
do $$ begin assert public.tong_quan_vat_tu(pg_temp.v('ban')) is null, 'SALE: null: ' || coalesce(public.tong_quan_vat_tu(pg_temp.v('ban'))::text, ''); end $$;
reset role;

-- ── QĐ (phụ trách thẻ SX, có kho.xem ở xưởng): thấy vật tư thẻ mình; không xem được deal → tên thẻ SX ──
select pg_temp.la('00000000-0000-0000-0000-000000289003');
do $$ declare v jsonb; begin
  v := public.tong_quan_vat_tu(pg_temp.v('ban'));
  assert (v ->> 'cho_mua')::int = 2 and (v ->> 'don_mua_tre')::int = 1 and (v ->> 'thieu_vat_tu')::int = 1, 'QĐ: ba số: ' || v::text;
  assert v -> 'ds_thieu_vat_tu' -> 0 ->> 'tieu_de' = 'Lệnh SX 289-1' and (v -> 'ds_thieu_vat_tu' -> 0 ->> 'mo_duoc')::boolean
     and v -> 'ds_don_mua_tre' -> 0 ->> 'tieu_de' = 'Lệnh SX 289-1' and not (v -> 'ds_don_mua_tre' -> 0 ->> 'xem_du_an')::boolean
     and v::text !~ 'Tủ bếp 289', 'QĐ: không lộ tên deal: ' || v::text;
end $$;
reset role;

-- ── MH (mua hàng xưởng: thu_mua.xem, không xem thẻ): thấy số; không mở được thẻ, không tên người, không tên deal ──
select pg_temp.la('00000000-0000-0000-0000-000000289004');
do $$ declare v jsonb; begin
  v := public.tong_quan_vat_tu(pg_temp.v('ban'));
  assert (v ->> 'cho_mua')::int = 2 and (v ->> 'don_mua_tre')::int = 1 and (v ->> 'thieu_vat_tu')::int = 1, 'MH: ba số: ' || v::text;
  assert v -> 'can_xu_ly' -> 0 ->> 'tieu_de' = 'Lệnh SX 289-1' and not (v -> 'can_xu_ly' -> 0 ->> 'mo_duoc')::boolean
     and v -> 'can_xu_ly' -> 0 -> 'nguoi' = 'null'::jsonb and v::text !~ 'Tủ bếp 289', 'MH: chỉ tóm tắt: ' || v::text;
end $$;
reset role;

-- ── QT chỉ ở Bán (có thu_mua.xem của Bán, không có gì ở Xưởng): số 0 + bi_an, không dòng nào ──
select pg_temp.la('00000000-0000-0000-0000-000000289005');
do $$ declare v jsonb; begin
  v := public.tong_quan_vat_tu(pg_temp.v('ban'));
  assert (v ->> 'cho_mua')::int = 0 and (v ->> 'don_mua_tre')::int = 0 and (v ->> 'thieu_vat_tu')::int = 0 and (v ->> 'bi_an')::boolean, 'QT Bán: 0 + bi_an: ' || v::text;
  assert v -> 'ds_don_mua_tre' = '[]'::jsonb and v -> 'ds_thieu_vat_tu' = '[]'::jsonb and v -> 'can_xu_ly' = '[]'::jsonb and v::text !~ 'DM-|NCC 289|Lệnh SX', 'QT Bán: không lộ dòng xưởng: ' || v::text;
  assert public.tong_quan_vat_tu(pg_temp.v('xuong')) is null, 'QT Bán xem Xưởng: null';
end $$;
reset role;

-- ── X (HST khác): null ──
select pg_temp.la('00000000-0000-0000-0000-000000289006');
do $$ begin assert public.tong_quan_vat_tu(pg_temp.v('ban')) is null, 'X: null'; end $$;
reset role;

do $$ begin
  assert (select provolatile = 's' and prosecdef and proconfig = array['search_path=""'] from pg_proc where oid = 'public.tong_quan_vat_tu(uuid)'::regprocedure), 'stable + security definer + search_path rỗng';
  assert has_function_privilege('authenticated', 'public.tong_quan_vat_tu(uuid)', 'execute') and not has_function_privilege('anon', 'public.tong_quan_vat_tu(uuid)', 'execute'), 'chỉ authenticated';
end $$;

rollback;
