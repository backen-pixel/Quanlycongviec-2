-- Kiểm 287: ds_du_an thêm deal đã chốt chưa bàn giao + chang7 (đủ 7 chặng) + xuong / doi_lap / cho_tu_luc; du_an_can_xu_ly đủ 6 loại dòng,
--   xếp mức gấp; ngưỡng đổi (dat_cau_hinh_du_an, chỉ quản trị HST) thì kết quả đổi; "chờ thu tiền" chỉ người xem được tiền của deal thấy, không số tiền nào;
--   chéo công ty: nhân viên bán không phụ trách, quản đốc xưởng (kể cả deal chưa bàn giao), HST khác không thấy gì. QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách deal) · 03 QĐ (quản đốc xưởng) · 04 SALE2 (nhân viên bán, không phụ trách) · 05 NGOÀI (HST khác)
-- 06 TV (người xưởng được thêm vào deal CTT làm thành viên chéo 282: xem được deal, KHÔNG xem được tiền)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002870' || x)::uuid, 'u287' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000287a01', 'h-287', 'H287'), ('30000000-0000-0000-0000-000000287a02', 'h-287b', 'H287B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000287c01', '30000000-0000-0000-0000-000000287a01', 'ban287', 'Bán 287'),
  ('10000000-0000-0000-0000-000000287c02', '30000000-0000-0000-0000-000000287a01', 'xuong287', 'Xưởng 287'),
  ('10000000-0000-0000-0000-000000287c09', '30000000-0000-0000-0000-000000287a02', 'ct287x', 'HST khác 287');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000287c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000287a01'::uuid),
  ('10000000-0000-0000-0000-000000287c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000287a01'::uuid),
  ('10000000-0000-0000-0000-000000287c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000287a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002870' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000287a02' else '30000000-0000-0000-0000-000000287a01' end::uuid,
       ('00000000-0000-0000-0000-0000002870' || x)::uuid, 'NV 287-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000287001', '10000000-0000-0000-0000-000000287c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000287002', '10000000-0000-0000-0000-000000287c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000287003', '10000000-0000-0000-0000-000000287c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000287004', '10000000-0000-0000-0000-000000287c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000287005', '10000000-0000-0000-0000-000000287c09', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000287006', '10000000-0000-0000-0000-000000287c02', 'quan_doc_xuong', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000287a01', '20000000-0000-0000-0000-000000287001'), ('30000000-0000-0000-0000-000000287a02', '20000000-0000-0000-0000-000000287005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- lấy dự án theo tên deal, thẻ theo module_ma, dòng cần xử lý theo loại (+ tên dự án) — không theo thứ tự
create function pg_temp.da(d jsonb, ten text) returns jsonb language sql as $$ select x from jsonb_array_elements(d) x where x ->> 'tieu_de' = ten $$;
create function pg_temp.the(p jsonb, ma text) returns jsonb language sql as $$ select x from jsonb_array_elements(p -> 'the') x where x ->> 'module_ma' = ma limit 1 $$;
create function pg_temp.dong(c jsonb, loai text, ten text default null) returns jsonb language sql as $$
  select coalesce(jsonb_agg(x), '[]') from jsonb_array_elements(c) x where x ->> 'loai' = loai and (ten is null or x ->> 'tieu_de' = ten) $$;
grant execute on function pg_temp.da(jsonb, text), pg_temp.the(jsonb, text), pg_temp.dong(jsonb, text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000287c01'), ('xuong', '10000000-0000-0000-0000-000000287c02'),
  ('qt', '20000000-0000-0000-0000-000000287001'), ('sale', '20000000-0000-0000-0000-000000287002'), ('qd', '20000000-0000-0000-0000-000000287003');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000287a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));

-- Dự án (deal ở công ty bán, SALE phụ trách; thẻ Sản xuất / Lắp đặt ở xưởng). Cột: lap / xong_kh / giao = lệch ngày so với hôm nay;
--   het / tao / nhan = kết thúc / tạo / tiếp nhận cách đây mấy ngày (null = chưa).
--   CBG  chờ bàn giao: deal thắng 3 ngày trước, chưa có thẻ nào          · RỜI  deal chưa chốt, không thẻ → không phải dự án
--   CXN  chờ xưởng nhận: thẻ SX tạo 2 ngày trước, chưa tiếp nhận          · SX   đang sản xuất, hạn hoàn thiện qua 2 ngày (trễ)
--   SXLD đang sản xuất dù thẻ Lắp đặt đã lập sẵn; ngày lắp còn 2 ngày     · CG   SX xong 2 ngày, chưa có thẻ Lắp đặt
--   CG2  SX xong, thẻ Lắp đặt chưa nhận                                    · GL   giao, lắp: thẻ lắp đã nhận, có ngày lấy hàng
--   CTT  lắp xong, hoá đơn còn phải thu                                    · XONG lắp xong, không hoá đơn
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap, ngay_xong_kh, ngay_giao, ket_thuc_luc, tao_luc, tiep_nhan_luc)
select ('50000000-0000-0000-0000-000000287b' || v.ma)::uuid, '30000000-0000-0000-0000-000000287a01', pg_temp.v(v.cty), pg_temp.v(v.md), pg_temp.v(v.buoc), v.so, v.ten,
       pg_temp.v(case v.cty when 'ban' then 'sale' else 'qd' end), pg_temp.v('qt'), current_date + v.lap, current_date + v.xong_kh, current_date + v.giao,
       now() - make_interval(days => v.het), now() - make_interval(days => coalesce(v.tao, 9)), now() - make_interval(days => v.nhan)
from (values
  ('01', 'ban', 'crm', 'd_thang', 1, 'CBG', null, null, null, 3, null, null),
  ('09', 'ban', 'crm', 'd1', 9, 'RỜI', null, null, null, null, null, null),
  ('02', 'ban', 'crm', 'd1', 2, 'CXN', null, null, null, null, null, null),   ('12', 'xuong', 'san_xuat', 'sx_dau', 2, 'SX của CXN', null, null, null, null, 2, null),
  ('03', 'ban', 'crm', 'd1', 3, 'SX', 10, null, null, null, null, null),      ('13', 'xuong', 'san_xuat', 'sx_dau', 3, 'SX của SX', 10, -2, null, null, 5, 1),
  ('04', 'ban', 'crm', 'd1', 4, 'SXLD', 2, null, null, null, null, null),     ('14', 'xuong', 'san_xuat', 'sx_dau', 4, 'SX của SXLD', null, null, null, null, 5, 1),
                                                                               ('24', 'xuong', 'ldvc', 'ld_dau', 4, 'LĐ của SXLD', 2, null, null, null, 4, null),
  ('05', 'ban', 'crm', 'd1', 5, 'CG', 20, null, null, null, null, null),      ('15', 'xuong', 'san_xuat', 'sx_xong', 5, 'SX của CG', 20, 1, null, 2, 8, 7),
  ('06', 'ban', 'crm', 'd1', 6, 'CG2', 20, null, null, null, null, null),     ('16', 'xuong', 'san_xuat', 'sx_xong', 6, 'SX của CG2', 20, 1, null, 5, 8, 7),
                                                                               ('26', 'xuong', 'ldvc', 'ld_dau', 6, 'LĐ của CG2', 20, null, null, null, 6, null),
  ('07', 'ban', 'crm', 'd1', 7, 'GL', 10, null, null, null, null, null),      ('17', 'xuong', 'san_xuat', 'sx_xong', 7, 'SX của GL', 10, 1, null, 3, 8, 7),
                                                                               ('27', 'xuong', 'ldvc', 'ld_dau', 7, 'LĐ của GL', 10, null, 8, null, 4, 1),
  ('08', 'ban', 'crm', 'd1', 8, 'CTT', -3, null, null, null, null, null),     ('18', 'xuong', 'san_xuat', 'sx_xong', 8, 'SX của CTT', -3, -5, null, 6, 9, 8),
                                                                               ('28', 'xuong', 'ldvc', 'ld_dau', 8, 'LĐ của CTT', -3, null, -4, 1, 7, 5),
  ('10', 'ban', 'crm', 'd_thang', 10, 'XONG', -9, null, null, 9, null, null), ('1a', 'xuong', 'san_xuat', 'sx_xong', 10, 'SX của XONG', -9, -11, null, 12, 15, 14),
                                                                               ('2a', 'xuong', 'ldvc', 'ld_dau', 10, 'LĐ của XONG', -9, null, -10, 9, 13, 11)
) v(ma, cty, md, buoc, so, ten, lap, xong_kh, giao, het, tao, nhan);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
select ('50000000-0000-0000-0000-000000287b' || a)::uuid, ('50000000-0000-0000-0000-000000287b' || b)::uuid, c, null, 'tom_tat'
from (values ('02', '12', 'tay:san_xuat'), ('03', '13', 'tay:san_xuat'), ('04', '14', 'tay:san_xuat'), ('14', '24', 'tay:ldvc'), ('05', '15', 'tay:san_xuat'),
  ('06', '16', 'tay:san_xuat'), ('16', '26', 'tay:ldvc'), ('07', '17', 'tay:san_xuat'), ('17', '27', 'tay:ldvc'), ('08', '18', 'tay:san_xuat'), ('18', '28', 'tay:ldvc'),
  ('10', '1a', 'tay:san_xuat'), ('1a', '2a', 'tay:ldvc')) v(a, b, c);
-- phát sinh quá hạn của dự án SX: một việc trên deal (quá 4 ngày), một việc trên thẻ xưởng (quá 1 ngày); một việc chưa tới hạn không tính
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, tao_boi) values
  ('50000000-0000-0000-0000-000000287b03', 'PS deal quá hạn', pg_temp.v('sale'), current_date - 4, 'khach', 'crm', pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000287b13', 'PS xưởng quá hạn', pg_temp.v('qd'), current_date - 1, 'khach', 'san_xuat', pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000287b13', 'PS xưởng chưa tới hạn', pg_temp.v('qd'), current_date + 3, 'khach', 'san_xuat', pg_temp.v('qt'));

do $$ begin
  assert pg_temp.v('d_thang') is not null and pg_temp.v('sx_xong') is not null and pg_temp.v('ld_dau') is not null, 'đủ dữ liệu mẫu';
  assert not has_function_privilege('anon', 'public.du_an_can_xu_ly(uuid)', 'execute') and has_function_privilege('authenticated', 'public.du_an_can_xu_ly(uuid)', 'execute'), 'du_an_can_xu_ly: chỉ authenticated';
  assert not has_function_privilege('anon', 'public.dat_cau_hinh_du_an(uuid, jsonb)', 'execute'), 'dat_cau_hinh_du_an: anon không gọi được';
  assert not has_function_privilege('authenticated', 'public.nguong_du_an(uuid)', 'execute'), 'nguong_du_an không mở';
  assert (select bool_and(prosecdef and proconfig @> array['search_path=""']) from pg_proc where oid in ('public.du_an_can_xu_ly(uuid)'::regprocedure,
    'public.ds_du_an(uuid)'::regprocedure, 'public.dat_cau_hinh_du_an(uuid, jsonb)'::regprocedure, 'public.nguong_du_an(uuid)'::regprocedure)), 'security definer + search_path rỗng';
  assert (select provolatile = 's' from pg_proc where oid = 'public.du_an_can_xu_ly(uuid)'::regprocedure), 'du_an_can_xu_ly stable';
  assert (select relrowsecurity from pg_class where oid = 'public.du_an_cau_hinh'::regclass), 'du_an_cau_hinh bật RLS';
end $$;

-- hoá đơn của CTT (QT lập): 10.000.000, chưa thu đồng nào → còn phải thu
select pg_temp.la('00000000-0000-0000-0000-000000287001');
do $$ begin
  perform public.luu_dong_ban_ghi('50000000-0000-0000-0000-000000287b08', '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 0}]');
  perform public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia('50000000-0000-0000-0000-000000287b08')));
end $$;

-- ── QT (xem mọi thẻ, xem được tiền): đủ 7 chặng, xưởng / đội lắp, chờ từ lúc nào ──
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); c jsonb := public.du_an_can_xu_ly(pg_temp.v('ban')); p jsonb; begin
  assert jsonb_array_length(d) = 9 and pg_temp.da(d, 'RỜI') is null, 'chín dự án, deal chưa chốt không thẻ thì không vào: ' || (select string_agg(x ->> 'tieu_de', ', ') from jsonb_array_elements(d) x);
  assert (select jsonb_object_agg(x ->> 'tieu_de', x -> 'chang7') from jsonb_array_elements(d) x) = '{"CBG": "cho_ban_giao", "CXN": "cho_xuong_nhan", "SX": "san_xuat",
    "SXLD": "san_xuat", "CG": "cho_giao", "CG2": "cho_giao", "GL": "giao_lap", "CTT": "cho_thu_tien", "XONG": "xong"}'::jsonb,
    'đủ 7 chặng: ' || (select jsonb_object_agg(x ->> 'tieu_de', x -> 'chang7') from jsonb_array_elements(d) x)::text;
  p := pg_temp.da(d, 'CBG');
  assert jsonb_array_length(p -> 'the') = 0 and p ->> 'xuong' is null and ((p ->> 'cho_tu_luc')::timestamptz at time zone 'Asia/Ho_Chi_Minh')::date = (now() at time zone 'Asia/Ho_Chi_Minh')::date - 3,
    'chờ bàn giao từ lúc deal thắng: ' || p::text;
  p := pg_temp.da(d, 'SXLD');
  assert p ->> 'chang' = 'ldvc' and p ->> 'du_bao' = 'nguy_co' and p ->> 'xuong' = 'Xưởng 287' and p ->> 'doi_lap' = 'Xưởng 287', 'khoá cũ tính như 284; có xưởng, đội lắp: ' || p::text;
  p := pg_temp.da(d, 'CG');
  assert p ->> 'doi_lap' is null and p ->> 'xuong' = 'Xưởng 287', 'chưa có đội lắp: ' || p::text;
  assert ((pg_temp.da(d, 'XONG') ->> 'cho_tu_luc')::timestamptz at time zone 'Asia/Ho_Chi_Minh')::date = (now() at time zone 'Asia/Ho_Chi_Minh')::date - 9
     and ((pg_temp.da(d, 'CTT') ->> 'cho_tu_luc')::timestamptz at time zone 'Asia/Ho_Chi_Minh')::date = (now() at time zone 'Asia/Ho_Chi_Minh')::date - 1, 'xong từ lúc lắp xong; chờ thu tiền từ lúc lắp xong';
  assert d::text !~ '"(tong_tien|con_phai_thu|gia_tri|so_tien|doanh_thu)"', 'ds_du_an không trả tiền';

  -- hàng đợi: 7 dòng, đủ 6 loại, xếp mức gấp: trễ → phát sinh quá hạn (lâu trước) → các dòng chờ (lâu trước) → nguy cơ
  assert (select jsonb_agg(x ->> 'loai') from jsonb_array_elements(c) x) = '["tre", "phat_sinh_qua_han", "phat_sinh_qua_han", "chot_chua_ban_giao",
    "xuong_chua_nhan", "sx_xong_chua_co_doi_lap", "nguy_co"]'::jsonb, 'QT: 6 loại, đúng thứ tự: ' || c::text;
  p := pg_temp.dong(c, 'tre') -> 0;
  assert p ->> 'tieu_de' = 'SX' and p ->> 'phan' = 'san_xuat' and p ->> 'the_id' = '50000000-0000-0000-0000-000000287b13' and (p ->> 'mo_duoc')::boolean
     and p ->> 'nguoi' = 'NV 287-03' and (p ->> 'so_ngay')::int = 2 and p ->> 'deal_id' = '50000000-0000-0000-0000-000000287b03', 'dòng trễ: ' || p::text;
  p := pg_temp.dong(c, 'phat_sinh_qua_han');
  assert p -> 0 ->> 'viec' = 'PS deal quá hạn' and (p -> 0 ->> 'so_ngay')::int = 4 and p -> 0 ->> 'phan' = 'crm' and p -> 0 ->> 'nguoi' = 'NV 287-02'
     and p -> 1 ->> 'viec' = 'PS xưởng quá hạn' and p -> 1 ->> 'phan' = 'san_xuat' and (p -> 1 ->> 'so_ngay')::int = 1, 'phát sinh quá hạn: ' || p::text;
  p := pg_temp.dong(c, 'chot_chua_ban_giao') -> 0;
  assert p ->> 'tieu_de' = 'CBG' and p ->> 'phan' = 'crm' and (p ->> 'so_ngay')::int = 3 and p ->> 'nguoi' = 'NV 287-02' and p ->> 'the_id' = p ->> 'deal_id', 'chốt chưa bàn giao: ' || p::text;
  p := pg_temp.dong(c, 'xuong_chua_nhan') -> 0;
  assert p ->> 'tieu_de' = 'CXN' and p ->> 'phan' = 'san_xuat' and (p ->> 'so_ngay')::int = 2 and p ->> 'nguoi' = 'NV 287-03' and (p ->> 'mo_duoc')::boolean, 'xưởng chưa nhận: ' || p::text;
  p := pg_temp.dong(c, 'sx_xong_chua_co_doi_lap');
  assert jsonb_array_length(p) = 1 and p -> 0 ->> 'tieu_de' = 'CG' and (p -> 0 ->> 'so_ngay')::int = 2 and p -> 0 ->> 'phan' = 'ldvc', 'SX xong chưa có đội lắp (CG2 đã có thẻ lắp thì không): ' || p::text;
  p := pg_temp.dong(c, 'nguy_co') -> 0;
  assert p ->> 'tieu_de' = 'SXLD' and (p ->> 'so_ngay')::int = 2 and p ->> 'the_id' = '50000000-0000-0000-0000-000000287b24', 'nguy cơ: ' || p::text;
  assert c::text !~ '"(tong_tien|con_phai_thu|gia_tri|so_tien|doanh_thu)"', 'hàng đợi không trả tiền';
end $$;

-- ── Ngưỡng đổi thì kết quả đổi; chỉ quản trị HST đặt được ──
do $$ declare c jsonb; begin
  perform public.dat_cau_hinh_du_an(pg_temp.v('ban'), '{"cho_ban_giao": 5, "nguy_co": 1}');
  c := public.du_an_can_xu_ly(pg_temp.v('ban'));
  assert jsonb_array_length(c) = 5 and pg_temp.dong(c, 'chot_chua_ban_giao') = '[]' and pg_temp.dong(c, 'nguy_co') = '[]', 'nới ngưỡng: mất dòng chờ bàn giao và nguy cơ: ' || c::text;
  assert pg_temp.da(public.ds_du_an(pg_temp.v('ban')), 'SXLD') ->> 'du_bao' = 'dung', 'ngưỡng nguy cơ 1 ngày: còn 2 ngày là đúng tiến độ';
  perform public.dat_cau_hinh_du_an(pg_temp.v('ban'), '{"cho_ban_giao": null, "cho_doi_lap": 2}');
  c := public.du_an_can_xu_ly(pg_temp.v('ban'));
  assert jsonb_array_length(pg_temp.dong(c, 'chot_chua_ban_giao')) = 1 and pg_temp.dong(c, 'sx_xong_chua_co_doi_lap') = '[]', 'null = về mặc định; ngưỡng đội lắp 2 ngày: ' || c::text;
  assert pg_temp.loi(format('select public.dat_cau_hinh_du_an(%L, %L)', pg_temp.v('ban'), '{"la": 1}')) like 'Không có ngưỡng%', 'khoá lạ';
  assert pg_temp.loi(format('select public.dat_cau_hinh_du_an(%L, %L)', pg_temp.v('ban'), '{"nguy_co": -1}')) like 'Ngưỡng "nguy_co"%'
     and pg_temp.loi(format('select public.dat_cau_hinh_du_an(%L, %L)', pg_temp.v('ban'), '{"nguy_co": "3"}')) like 'Ngưỡng "nguy_co"%', 'số sai';
  perform public.dat_cau_hinh_du_an(pg_temp.v('ban'), '{"nguy_co": null, "cho_doi_lap": null}');
  assert jsonb_array_length(public.du_an_can_xu_ly(pg_temp.v('ban'))) = 7, 'về mặc định: đủ 7 dòng';
end $$;

-- ── SALE (phụ trách deal — xem được tiền của deal mình; không có quyền ở xưởng): thẻ xưởng chỉ tóm tắt; không thấy phát sinh của thẻ xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000287002');
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); c jsonb := public.du_an_can_xu_ly(pg_temp.v('ban')); p jsonb; begin
  assert jsonb_array_length(d) = 9, 'sale thấy 9 dự án mình phụ trách';
  assert public.co_quyen_ban_ghi('50000000-0000-0000-0000-000000287b08', 'xem_nhay_cam') and pg_temp.da(d, 'CTT') ->> 'chang7' = 'cho_thu_tien', 'sale xem được tiền deal mình: ' || pg_temp.da(d, 'CTT')::text;
  assert pg_temp.da(d, 'CXN') ->> 'chang7' = 'cho_xuong_nhan' and pg_temp.da(d, 'GL') ->> 'chang7' = 'giao_lap', 'chặng vẫn có qua tóm tắt';
  assert jsonb_array_length(c) = 6 and jsonb_array_length(pg_temp.dong(c, 'phat_sinh_qua_han')) = 1 and pg_temp.dong(c, 'phat_sinh_qua_han') -> 0 ->> 'viec' = 'PS deal quá hạn',
    'sale: không thấy phát sinh trên thẻ xưởng: ' || c::text;
  p := pg_temp.dong(c, 'xuong_chua_nhan') -> 0;
  assert not (p ->> 'mo_duoc')::boolean and (p ->> 'so_ngay')::int = 2, 'xưởng chưa nhận: chỉ tóm tắt, không mở được: ' || p::text;
  assert not (pg_temp.dong(c, 'tre') -> 0 ->> 'mo_duoc')::boolean, 'dòng trễ của thẻ xưởng: chỉ tóm tắt';
  assert pg_temp.loi(format('select public.dat_cau_hinh_du_an(%L, %L)', pg_temp.v('ban'), '{"nguy_co": 9}')) is not null, 'sale không đặt được ngưỡng';
  assert pg_temp.loi('select 1 from public.du_an_cau_hinh') like 'permission denied%', 'không đọc thẳng bảng ngưỡng';
end $$;

-- ── TV (thành viên chéo của deal CTT): xem được deal nhưng không xem được tiền → không biết còn phải thu, thấy xong; không số tiền nào ──
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values ('50000000-0000-0000-0000-000000287b08', '20000000-0000-0000-0000-000000287006', 'tham_gia');
do $$ begin
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'ban_ghi_nguoi' and column_name = 'cheo') then
    update public.ban_ghi_nguoi set cheo = true where ban_ghi_id = '50000000-0000-0000-0000-000000287b08' and nhan_vien_id = '20000000-0000-0000-0000-000000287006';
  end if;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000287006');
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); begin
  assert jsonb_array_length(d) = 1 and d -> 0 ->> 'tieu_de' = 'CTT', 'TV chỉ thấy deal được thêm vào: ' || d::text;
  assert public.co_quyen_ban_ghi('50000000-0000-0000-0000-000000287b08', 'xem') and not public.co_quyen_ban_ghi('50000000-0000-0000-0000-000000287b08', 'xem_nhay_cam'), 'TV: xem được deal, không xem được tiền';
  assert d -> 0 ->> 'chang7' = 'xong', 'không xem được tiền thì không biết còn phải thu: ' || (d -> 0)::text;
  assert d::text !~ '"(tong_tien|con_phai_thu|gia_tri|so_tien|doanh_thu)"' and public.du_an_can_xu_ly(pg_temp.v('ban')) = '[]', 'TV: không tiền, không dòng cần xử lý';
end $$;

-- ── Chéo công ty: nhân viên bán không phụ trách, quản đốc xưởng, HST khác — không dự án, không dòng nào (kể cả deal chưa bàn giao) ──
select pg_temp.la('00000000-0000-0000-0000-000000287004');
do $$ begin
  assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0 and jsonb_array_length(public.du_an_can_xu_ly(pg_temp.v('ban'))) = 0, 'nhân viên bán không phụ trách không thấy';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000287003');
do $$ begin
  assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0 and jsonb_array_length(public.du_an_can_xu_ly(pg_temp.v('ban'))) = 0, 'QĐ xưởng không thấy deal công ty bán, kể cả deal chưa bàn giao';
  assert jsonb_array_length(public.ds_du_an(pg_temp.v('xuong'))) = 0 and jsonb_array_length(public.du_an_can_xu_ly(pg_temp.v('xuong'))) = 0, 'gọi theo công ty xưởng cũng không ra';
  assert pg_temp.loi(format('select public.dat_cau_hinh_du_an(%L, %L)', pg_temp.v('xuong'), '{"nguy_co": 9}')) is not null, 'QĐ không đặt được ngưỡng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000287005');
do $$ begin
  assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0 and jsonb_array_length(public.du_an_can_xu_ly(pg_temp.v('ban'))) = 0, 'HST khác không thấy';
  assert pg_temp.loi(format('select public.dat_cau_hinh_du_an(%L, %L)', pg_temp.v('ban'), '{"nguy_co": 9}')) is not null, 'quản trị HST khác không đặt được ngưỡng';
end $$;
reset role;

rollback;
