-- Kiểm 284: ds_du_an thêm tien_do, chang, han_dang_chay, du_bao, so_ngay — đủ 4 nhánh dự báo (trễ / nguy cơ / đúng / chưa có hạn) + xong;
--   hạn đang chạy theo chặng (ngay_xong_kh, lắp − 2, ngày lắp); % chỉ tính việc trên thẻ người xem được xem (sale không thấy việc thẻ xưởng);
--   chéo công ty: nhân viên bán không phụ trách, quản đốc xưởng, HST khác không thấy dự án. Khoá cũ của 266 còn nguyên. QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách deal) · 03 QĐ (quản đốc xưởng) · 04 SALE2 (nhân viên bán, không phụ trách) · 05 NGOÀI (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002840' || x)::uuid, 'u284' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000284a01', 'h-284', 'H284'), ('30000000-0000-0000-0000-000000284a02', 'h-284b', 'H284B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000284c01', '30000000-0000-0000-0000-000000284a01', 'ban284', 'Bán 284'),
  ('10000000-0000-0000-0000-000000284c02', '30000000-0000-0000-0000-000000284a01', 'xuong284', 'Xưởng 284'),
  ('10000000-0000-0000-0000-000000284c09', '30000000-0000-0000-0000-000000284a02', 'ct284x', 'HST khác 284');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000284c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000284a01'::uuid),
  ('10000000-0000-0000-0000-000000284c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000284a01'::uuid),
  ('10000000-0000-0000-0000-000000284c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000284a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002840' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000284a02' else '30000000-0000-0000-0000-000000284a01' end::uuid,
       ('00000000-0000-0000-0000-0000002840' || x)::uuid, 'NV 284-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000284001', '10000000-0000-0000-0000-000000284c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000284002', '10000000-0000-0000-0000-000000284c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000284003', '10000000-0000-0000-0000-000000284c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000284004', '10000000-0000-0000-0000-000000284c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000284005', '10000000-0000-0000-0000-000000284c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000284a01', '20000000-0000-0000-0000-000000284001'), ('30000000-0000-0000-0000-000000284a02', '20000000-0000-0000-0000-000000284005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- lấy dự án theo tên deal, lấy thẻ theo module_ma — không theo thứ tự
create function pg_temp.da(d jsonb, ten text) returns jsonb language sql as $$ select x from jsonb_array_elements(d) x where x ->> 'tieu_de' = ten $$;
create function pg_temp.the(p jsonb, ma text) returns jsonb language sql as $$ select x from jsonb_array_elements(p -> 'the') x where x ->> 'module_ma' = ma limit 1 $$;
grant execute on function pg_temp.da(jsonb, text), pg_temp.the(jsonb, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000284c01'), ('xuong', '10000000-0000-0000-0000-000000284c02'),
  ('qt', '20000000-0000-0000-0000-000000284001'), ('sale', '20000000-0000-0000-0000-000000284002'), ('qd', '20000000-0000-0000-0000-000000284003');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000284a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));

-- Sáu dự án (deal ở công ty bán, SALE phụ trách) — thẻ Sản xuất / Lắp đặt ở xưởng:
--   1 TRỄ: SX mở, ngay_xong_kh = hôm qua − 1 · 2 NGUY CƠ: SX mở, không ngay_xong_kh → ngày lắp của deal − 2 = còn 3 ngày
--   3 ĐÚNG: SX xong, LĐ mở, ngày lắp của thẻ LĐ còn 10 ngày · 4 CHƯA HẠN: SX mở, không ngày nào
--   5 XONG: deal, SX, LĐ đều đã kết thúc · 6 CHỜ LẮP: SX xong, chưa có thẻ LĐ → hạn = ngày lắp của deal (hôm nay)
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap, ngay_xong_kh, ket_thuc_luc)
select ('50000000-0000-0000-0000-000000284b' || v.ma)::uuid, '30000000-0000-0000-0000-000000284a01', pg_temp.v(v.cty), pg_temp.v(v.md), pg_temp.v(v.buoc), v.so, v.ten,
       pg_temp.v(case v.cty when 'ban' then 'sale' else 'qd' end), pg_temp.v('qt'), current_date + v.lap, current_date + v.xong_kh, case when v.het then now() end
from (values
  ('01', 'ban', 'crm', 'd1', 1, 'DA trễ', 10, null, false),          ('11', 'xuong', 'san_xuat', 'sx_dau', 1, 'SX trễ', 10, -2, false),
  ('02', 'ban', 'crm', 'd1', 2, 'DA nguy cơ', 5, null, false),       ('12', 'xuong', 'san_xuat', 'sx_dau', 2, 'SX nguy cơ', null, null, false),
  ('03', 'ban', 'crm', 'd1', 3, 'DA đúng', 20, null, false),         ('13', 'xuong', 'san_xuat', 'sx_xong', 3, 'SX đúng', 20, 1, true),
                                                                      ('23', 'xuong', 'ldvc', 'ld_dau', 1, 'LĐ đúng', 10, null, false),
  ('04', 'ban', 'crm', 'd1', 4, 'DA chưa hạn', null, null, false),   ('14', 'xuong', 'san_xuat', 'sx_dau', 4, 'SX chưa hạn', null, null, false),
  ('05', 'ban', 'crm', 'd1', 5, 'DA xong', -5, null, true),          ('15', 'xuong', 'san_xuat', 'sx_xong', 5, 'SX xong', -5, -7, true),
                                                                      ('25', 'xuong', 'ldvc', 'ld_dau', 2, 'LĐ xong', -5, null, true),
  ('06', 'ban', 'crm', 'd1', 6, 'DA chờ lắp', 0, null, false),       ('16', 'xuong', 'san_xuat', 'sx_xong', 6, 'SX chờ lắp', 0, -2, true)
) v(ma, cty, md, buoc, so, ten, lap, xong_kh, het);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
select ('50000000-0000-0000-0000-000000284b' || a)::uuid, ('50000000-0000-0000-0000-000000284b' || b)::uuid, c, null, 'tom_tat'
from (values ('01', '11', 'tay:san_xuat'), ('02', '12', 'tay:san_xuat'), ('03', '13', 'tay:san_xuat'), ('13', '23', 'tay:ldvc'), ('04', '14', 'tay:san_xuat'),
  ('05', '15', 'tay:san_xuat'), ('15', '25', 'tay:ldvc'), ('06', '16', 'tay:san_xuat')) v(a, b, c);
-- việc của dự án 1: deal 2 việc (1 xong) · thẻ xưởng 3 việc (2 xong). Bỏ việc trigger tự sinh từ mẫu để đếm cho chắc.
delete from public.ban_ghi_viec where ban_ghi_id::text like '50000000-0000-0000-0000-000000284b%';
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, xong_luc, tao_boi)
select ('50000000-0000-0000-0000-000000284b' || v.the)::uuid, v.ten, pg_temp.v('qt'), case when v.xong then now() end, pg_temp.v('qt')
from (values ('01', 'Việc deal 1', true), ('01', 'Việc deal 2', false), ('11', 'Việc xưởng 1', true), ('11', 'Việc xưởng 2', true), ('11', 'Việc xưởng 3', false)) v(the, ten, xong);

do $$ begin
  assert pg_temp.v('sx_xong') is not null and pg_temp.v('ld_dau') is not null, 'đủ dữ liệu mẫu';
  assert not has_function_privilege('anon', 'public.ds_du_an(uuid)', 'execute') and has_function_privilege('authenticated', 'public.ds_du_an(uuid)', 'execute'), 'quyền gọi giữ như 266';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.ds_du_an(uuid)'::regprocedure), 'security definer + search_path rỗng';
end $$;

-- ── QT (xem được mọi thẻ): đủ nhánh dự báo, hạn đang chạy theo chặng, % gồm cả việc thẻ xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000284001');
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); p jsonb; begin
  assert jsonb_array_length(d) = 6, 'sáu dự án: ' || d::text;
  p := pg_temp.da(d, 'DA trễ');
  assert p ->> 'chang' = 'san_xuat' and p ->> 'han_dang_chay' = (current_date - 2)::text and p ->> 'du_bao' = 'tre' and (p ->> 'so_ngay')::int = 2, 'trễ 2 ngày theo ngay_xong_kh: ' || p::text;
  assert p -> 'tien_do' = '{"xong": 3, "tong": 5}', 'QT: việc deal + việc thẻ xưởng: ' || (p -> 'tien_do')::text;
  assert (pg_temp.the(p, 'san_xuat') ->> 'mo_duoc')::boolean and p ->> 'khach' is null and (p ->> 'dang_chay')::boolean and p ? 'phat_sinh_mo' and p ? 'tre', 'khoá cũ của 266 còn nguyên: ' || p::text;
  p := pg_temp.da(d, 'DA nguy cơ');
  assert p ->> 'chang' = 'san_xuat' and p ->> 'han_dang_chay' = (current_date + 3)::text and p ->> 'du_bao' = 'nguy_co' and (p ->> 'so_ngay')::int = 3, 'nguy cơ: ngày lắp − 2, còn 3 ngày: ' || p::text;
  assert p -> 'tien_do' = '{"xong": 0, "tong": 0}', 'không có việc: ' || (p -> 'tien_do')::text;
  p := pg_temp.da(d, 'DA đúng');
  assert p ->> 'chang' = 'ldvc' and p ->> 'han_dang_chay' = (current_date + 10)::text and p ->> 'du_bao' = 'dung' and (p ->> 'so_ngay')::int = 10, 'đúng: ngày lắp của thẻ LĐ: ' || p::text;
  assert pg_temp.the(p, 'ldvc') ->> 'tieu_de' = 'LĐ đúng' and pg_temp.the(p, 'san_xuat') ->> 'ket_thuc_luc' is not null, 'chuỗi deal → SX → LĐ';
  p := pg_temp.da(d, 'DA chưa hạn');
  assert p ->> 'chang' = 'san_xuat' and p ->> 'han_dang_chay' is null and p ->> 'du_bao' = 'chua_han' and p ->> 'so_ngay' is null, 'chưa có hạn là nhóm riêng: ' || p::text;
  p := pg_temp.da(d, 'DA xong');
  assert p ->> 'chang' = 'xong' and p ->> 'du_bao' is null and p ->> 'han_dang_chay' is null and not (p ->> 'dang_chay')::boolean, 'xong: không dự báo: ' || p::text;
  p := pg_temp.da(d, 'DA chờ lắp');
  assert p ->> 'chang' = 'ldvc' and p ->> 'han_dang_chay' = current_date::text and p ->> 'du_bao' = 'nguy_co' and (p ->> 'so_ngay')::int = 0, 'SX xong, chưa có thẻ LĐ → hạn = ngày lắp của deal: ' || p::text;
  assert not exists (select 1 from jsonb_array_elements(d) x where x ? 'gia_tri' or x -> 'tien_do' ? 'tien'), 'không tiền';
end $$;

-- ── SALE (phụ trách deal, không có quyền ở xưởng): thẻ xưởng chỉ tóm tắt → % chỉ tính việc trên deal; chặng / dự báo vẫn có ──
select pg_temp.la('00000000-0000-0000-0000-000000284002');
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); p jsonb; begin
  assert jsonb_array_length(d) = 6, 'sale thấy dự án mình phụ trách: ' || d::text;
  p := pg_temp.da(d, 'DA trễ');
  assert not (pg_temp.the(p, 'san_xuat') ->> 'mo_duoc')::boolean, 'thẻ xưởng chỉ tóm tắt';
  assert p -> 'tien_do' = '{"xong": 1, "tong": 2}', 'sale: không tính việc thẻ xưởng: ' || (p -> 'tien_do')::text;
  assert p ->> 'du_bao' = 'tre' and p ->> 'chang' = 'san_xuat', 'dự báo vẫn có qua tóm tắt: ' || p::text;
  assert not (pg_temp.the(p, 'san_xuat') ? 'viec') and not (pg_temp.the(p, 'san_xuat') ? 'tien_do'), 'tóm tắt không lộ việc của thẻ xưởng';
end $$;

-- ── Chéo công ty: nhân viên bán không phụ trách, quản đốc xưởng, HST khác — không thấy dự án nào ──
select pg_temp.la('00000000-0000-0000-0000-000000284004');
do $$ begin assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0, 'nhân viên bán không phụ trách không thấy'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000284003');
do $$ begin
  assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0, 'QĐ xưởng không thấy deal công ty bán';
  assert jsonb_array_length(public.ds_du_an(pg_temp.v('xuong'))) = 0, 'gọi theo công ty xưởng cũng không ra dự án của công ty bán';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000284005');
do $$ begin assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0, 'HST khác không thấy'; end $$;
reset role;

rollback;
