-- Kiểm 460: cổng giao hàng không nhảy qua được (C1), hạn đợt so với ngày giao (N1), ghi đè báo Sale + dòng thời gian deal (#2).
--   Chuỗi deal (Bán) → Sản xuất (Xưởng) → Lắp đặt (Lắp) ở ba công ty, cổng ở cột "vc" của Lắp đặt.
--   01 QT bán · 02 SALE (phụ trách deal) · 03 QĐ xưởng · 04 ĐP điều phối (có ghi đè) · 05 ĐỘI lắp (không ghi đè, không xem tiền) · 06 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004600' || x)::uuid, 'u460' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000460a01', 'h-460', 'H460'), ('30000000-0000-0000-0000-000000460a02', 'h-460x', 'H460X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000460c01', '30000000-0000-0000-0000-000000460a01', 'ban460', 'Bán 460'),
  ('10000000-0000-0000-0000-000000460c02', '30000000-0000-0000-0000-000000460a01', 'xuong460', 'Xưởng 460'),
  ('10000000-0000-0000-0000-000000460c03', '30000000-0000-0000-0000-000000460a01', 'lap460', 'Lắp đặt 460'),
  ('10000000-0000-0000-0000-000000460c04', '30000000-0000-0000-0000-000000460a02', 'x460', 'X 460');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000460c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000460c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000460c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000460a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004600' || x)::uuid,
  case when x = '06' then '30000000-0000-0000-0000-000000460a02' else '30000000-0000-0000-0000-000000460a01' end::uuid,
  ('00000000-0000-0000-0000-0000004600' || x)::uuid, 'NV 460-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000460001', '10000000-0000-0000-0000-000000460c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000460002', '10000000-0000-0000-0000-000000460c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000460003', '10000000-0000-0000-0000-000000460c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000460004', '10000000-0000-0000-0000-000000460c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000460005', '10000000-0000-0000-0000-000000460c03', 'doi_lap', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000460006', '10000000-0000-0000-0000-000000460c04', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000460a01', '20000000-0000-0000-0000-000000460001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.tb(text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000460c01'), ('xuong', '10000000-0000-0000-0000-000000460c02'), ('lap', '10000000-0000-0000-0000-000000460c03'),
  ('sale', '20000000-0000-0000-0000-000000460002'), ('qd', '20000000-0000-0000-0000-000000460003'), ('dp', '20000000-0000-0000-0000-000000460004'),
  ('doi', '20000000-0000-0000-0000-000000460005'), ('x', '20000000-0000-0000-0000-000000460006');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000460a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_chot', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_vc', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1 offset 1;
insert into t select 'ld_sau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and dang_hoat_dong and loai not in ('huy', 'thang')
  and thu_tu > (select thu_tu from public.module_buoc where id = pg_temp.v('ld_vc')) order by thu_tu limit 1;
insert into t select 'ld_huy', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d_chot');
update public.module_buoc set tao_ldvc = true where id = pg_temp.v('sx_xong');
update public.module_buoc set cong_giao_hang = true where id = pg_temp.v('ld_vc');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000460b01', '30000000-0000-0000-0000-000000460a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Hoa',
   pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal', '50000000-0000-0000-0000-000000460b01');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia) values (pg_temp.v('deal'), 1, 'Tủ bếp dưới', 'md', 2, 5000000);
-- Cọc đã tới hạn; "Trước giao" hạn sau hôm nay nhưng trước ngày giao (2027-03-15); "Còn lại" không hạn (K1: chưa tính — TRÌNH)
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values
  (pg_temp.v('deal'), 1, 'Cọc', 1000000, current_date - 1), (pg_temp.v('deal'), 2, 'Trước giao', 2000000, '2027-03-14'),
  (pg_temp.v('deal'), 3, 'Còn lại', 7000000, null);

do $$ begin
  assert pg_temp.v('ld_vc') is not null and pg_temp.v('ld_sau') is not null and pg_temp.v('d_chot') is not null, 'đủ cột mẫu';
  assert public.cong_tren_duong(pg_temp.v('ld_dau'), pg_temp.v('ld_sau')) = (select ten from public.module_buoc where id = pg_temp.v('ld_vc')), 'nhảy qua cổng → có cổng';
  assert public.cong_tren_duong(pg_temp.v('ld_vc'), pg_temp.v('ld_sau')) is null, 'đã ở cột cổng, đi tiếp → không kiểm lại';
  assert public.cong_tren_duong(pg_temp.v('ld_sau'), pg_temp.v('ld_dau')) is null, 'lùi cột → không kiểm';
  assert pg_temp.v('ld_huy') is null or public.cong_tren_duong(pg_temp.v('ld_dau'), pg_temp.v('ld_huy')) is null, 'sang huỷ → không kiểm';
end $$;

-- ── SALE bàn giao SX; QĐ bàn giao Lắp đặt (ngày giao 15/03/2027); ĐP tiếp nhận ──
select pg_temp.la('00000000-0000-0000-0000-000000460002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-03-20',
    'buoc_id', pg_temp.v('d_chot'), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'), 'ly_do_coc', 'Khách hẹn chuyển cọc')));   -- 490: cọc tới hạn chưa thu → lý do
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000460003');
do $$ begin
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-03-15', 'buoc_id', pg_temp.v('sx_xong'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000460004');
do $$ begin perform public.tiep_nhan_the(pg_temp.v('ld')); end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');

-- ── N1: thu đủ Cọc thì cổng vẫn chặn vì đợt "Trước giao" có hạn ≤ ngày giao (trước 460 thì cổng đã mở) ──
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien)
values ('60000000-0000-0000-0000-000000460e01', '30000000-0000-0000-0000-000000460a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 46001, 'thu_mot_phan', 10000000);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000460e01', 1000000, current_date);
do $$ begin
  assert public.thieu_thanh_toan(pg_temp.v('ld')) = 'đợt "Trước giao" (hạn 14/03/2027) chưa thu đủ', 'N1: ' || coalesce(public.thieu_thanh_toan(pg_temp.v('ld')), 'null');
  assert public.thieu_thanh_toan(pg_temp.v('deal')) is null, 'không có ngày giao → so với hôm nay như cũ';
end $$;

-- ── ĐỘI (không ghi đè, không xem tiền): cổng chặn, lý do không có số tiền; không ghi đè được ──
select pg_temp.la('00000000-0000-0000-0000-000000460005');
do $$ declare v jsonb; begin
  v := public.trang_thai_cong(pg_temp.v('ld'));
  assert not (v ->> 'dat')::boolean and not (v ->> 'ghi_de')::boolean and v::text !~ '000', 'đội: cổng chặn, không thấy số: ' || v::text;
  assert pg_temp.loi(format('select public.ghi_de_cong_giao(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_sau'), 'Khách cần gấp, đã hứa'))
    like 'Cần quyền "Ghi đè cổng giao hàng"%', 'đội không ghi đè';
end $$;

-- ── X (HST khác): không ghi đè, không thấy cổng ──
select pg_temp.la('00000000-0000-0000-0000-000000460006');
do $$ begin
  assert pg_temp.loi(format('select public.ghi_de_cong_giao(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_sau'), 'Khách cần gấp, đã hứa'))
    like 'Cần quyền "Ghi đè cổng giao hàng"%', 'X không ghi đè';
  assert pg_temp.loi(format('select public.trang_thai_cong(%L)', pg_temp.v('ld'))) like 'Không có quyền xem%', 'X không xem cổng';
end $$;

-- ── C1: ĐP kéo nhảy thẳng qua cột cổng → chặn (trước 460: lọt vì đích không phải cột cổng) ──
select pg_temp.la('00000000-0000-0000-0000-000000460004');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('ld'), pg_temp.v('ld_sau')))
    like 'Chưa qua cổng giao hàng "%": đợt "Trước giao"%', 'C1 nhảy qua cổng: ' || coalesce(pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('ld'), pg_temp.v('ld_sau'))), 'lọt');
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_dau'), 'thẻ đứng yên';
end $$;
reset role;
do $$ begin
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('ld_sau'), pg_temp.v('ld'))) like 'Chưa qua cổng giao hàng%',
    'mọi đường đổi cột (kể cả update thẳng) đều qua trigger';
end $$;

-- ── #2: ĐP ghi đè nhảy qua cổng → qua; báo Sale; một dòng ở dòng thời gian deal; xưởng / đội không nhận tin ──
select pg_temp.la('00000000-0000-0000-0000-000000460004');
do $$ begin
  perform public.ghi_de_cong_giao(pg_temp.v('ld'), pg_temp.v('ld_sau'), 'Khách chuyển khoản tối nay, kế toán xác nhận sau');
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_sau'), 'ghi đè → qua';
  assert coalesce(current_setting('app.ghi_de_cong', true), '') = '', 'không để lại cờ ghi đè';
end $$;
reset role;
do $$ begin
  assert pg_temp.tb('sale', 'Ghi đè cổng giao hàng "%" ở [%] Tủ bếp chị Hoa khi đợt "Trước giao" (hạn 14/03/2027) chưa thu đủ. Lý do: Khách chuyển khoản tối nay%') = 1,
    'báo Sale: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = pg_temp.v('sale')), '');
  assert pg_temp.tb('qd', '%Ghi đè cổng%') = 0 and pg_temp.tb('doi', '%Ghi đè cổng%') = 0 and pg_temp.tb('x', '%Ghi đè cổng%') = 0, 'chỉ Sale nhận';
  assert (select count(*) from public.thong_bao where noi_dung like '%Ghi đè cổng%' and noi_dung ~ '1000000|1\.000\.000|2000000|2\.000\.000') = 0, 'tin không có số tiền';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('ld')::text and ly_do like 'Ghi đè cổng giao hàng: Khách chuyển khoản%'), 'nhật ký thẻ lắp';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000460002');
do $$ declare v jsonb; begin
  v := public.chi_tiet_ban_ghi(pg_temp.v('deal'));
  assert exists (select 1 from jsonb_array_elements(v -> 'dong_thoi_gian') e where e ->> 'loai' = 'binh_luan' and e ->> 'noi_dung' like 'Ghi đè cổng giao hàng "%Lý do: Khách chuyển khoản%'
                 and e ->> 'nguoi' = 'NV 460-04'), 'dòng thời gian deal có dòng ghi đè';
end $$;

-- ── Thu đủ đợt tới hạn theo ngày giao → nhảy qua cổng không cần ghi đè; ghi đè khi cổng đạt không báo ai ──
reset role;
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000460e01', 2000000, current_date);
select pg_temp.la('00000000-0000-0000-0000-000000460004');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_dau'), 'Thử lại cổng');   -- 486: lùi thẻ Lắp đặt cần lý do
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_sau'));
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_sau'), 'đủ tiền → nhảy qua được';
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_dau'), 'Thử lại cổng');   -- 486: lùi thẻ Lắp đặt cần lý do
  perform public.ghi_de_cong_giao(pg_temp.v('ld'), pg_temp.v('ld_sau'), 'Thử ghi đè khi cổng đã đạt');
end $$;
reset role;
do $$ begin
  assert pg_temp.tb('sale', 'Ghi đè cổng%') = 1, 'cổng đạt → không báo thêm';
  assert not has_function_privilege('authenticated', 'public.cong_tren_duong(uuid, uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.chan_nhay_cong_giao()', 'execute')
     and not has_function_privilege('anon', 'public.ghi_de_cong_giao(uuid, uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.ghi_de_cong_giao(uuid, uuid, text)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
