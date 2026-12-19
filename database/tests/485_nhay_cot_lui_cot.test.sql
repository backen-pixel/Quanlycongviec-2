-- Kiểm 485 + 486: nhảy cột phải qua việc chặn của cột bị bỏ qua (mọi đường người bấm; đường hệ thống không chặn);
--   lùi / mở lại thẻ Sản xuất, mở lại / lùi thẻ CRM đã kết thúc phải có lý do, báo Sale + người của thẻ, không báo người tự làm.
--   01 QT bán · 02 SALE (phụ trách deal) · 03 QĐ xưởng · 04 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- không đăng nhập (thợ chạy nền): xoá claims
create function pg_temp.he_thong() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true), set_config('role', 'postgres', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004850' || x)::uuid, 'u485' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000485a01', 'h-485', 'H485'), ('30000000-0000-0000-0000-000000485a02', 'h-485x', 'H485X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000485c01', '30000000-0000-0000-0000-000000485a01', 'ban485', 'Bán 485'),
  ('10000000-0000-0000-0000-000000485c02', '30000000-0000-0000-0000-000000485a01', 'xuong485', 'Xưởng 485'),
  ('10000000-0000-0000-0000-000000485c04', '30000000-0000-0000-0000-000000485a02', 'x485', 'X 485');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000485c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000485c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000485a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004850' || x)::uuid,
  case when x = '04' then '30000000-0000-0000-0000-000000485a02' else '30000000-0000-0000-0000-000000485a01' end::uuid,
  ('00000000-0000-0000-0000-0000004850' || x)::uuid, 'NV 485-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000485001', '10000000-0000-0000-0000-000000485c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000485002', '10000000-0000-0000-0000-000000485c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000485003', '10000000-0000-0000-0000-000000485c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000485004', '10000000-0000-0000-0000-000000485c04', 'quan_tri', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.tb(text, text) to authenticated;
create function pg_temp.ma(k text) returns text language sql security definer as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000485c01'), ('xuong', '10000000-0000-0000-0000-000000485c02'),
  ('qt', '20000000-0000-0000-0000-000000485001'), ('sale', '20000000-0000-0000-0000-000000485002'), ('qd', '20000000-0000-0000-0000-000000485003'),
  ('x', '20000000-0000-0000-0000-000000485004');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000485a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
-- Deal có 3 cột thường trước cột chốt: d1 (sẵn có) → d2 "Khảo sát chi tiết" → d3 "Ký hợp đồng" → chốt
update public.module_buoc set thu_tu = thu_tu * 10 where pipeline_id = pg_temp.v('pl');
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_chot', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'l1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'l2', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'k1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'khach' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'k2', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'khach' and dang_hoat_dong order by thu_tu limit 1 offset 1;
insert into public.module_buoc (id, module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, nhom, ma_chuan) values
  ('70000000-0000-0000-0000-000000485f02', pg_temp.v('crm'), '30000000-0000-0000-0000-000000485a01', pg_temp.v('pl'), 'Khảo sát chi tiết', 'thuong',
   (select thu_tu + 3 from public.module_buoc where id = pg_temp.v('d1')), 'deal', 'b485a'),
  ('70000000-0000-0000-0000-000000485f03', pg_temp.v('crm'), '30000000-0000-0000-0000-000000485a01', pg_temp.v('pl'), 'Ký hợp đồng', 'thuong',
   (select thu_tu + 6 from public.module_buoc where id = pg_temp.v('d1')), 'deal', 'b485b');
insert into t values ('d2', '70000000-0000-0000-0000-000000485f02'), ('d3', '70000000-0000-0000-0000-000000485f03');
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_giua', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d_chot');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000485b01', '30000000-0000-0000-0000-000000485a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Năm',
   pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal', '50000000-0000-0000-0000-000000485b01');
-- việc chặn ở cột d2 (bị bỏ qua nếu nhảy d1 → d3) và ở cột lead l2 (không tính khi thẻ đã là Deal)
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, chan_chuyen, ma_chuan) values
  ('80000000-0000-0000-0000-000000485e01', pg_temp.v('deal'), 'Khảo sát đo đạc', true, 'b485a'),
  ('80000000-0000-0000-0000-000000485e02', pg_temp.v('deal'), 'Gọi lại lead', true, pg_temp.ma('l2'));
insert into t values ('viec', '80000000-0000-0000-0000-000000485e01');

do $$ begin
  assert pg_temp.v('sx_giua') is not null and pg_temp.v('k2') is not null and pg_temp.v('l2') is not null, 'đủ cột mẫu';
  assert public.ma_bo_qua(pg_temp.v('d1'), pg_temp.v('d_chot')) = array['b485a', 'b485b'], 'bỏ qua d2, d3: ' || public.ma_bo_qua(pg_temp.v('d1'), pg_temp.v('d_chot'))::text;
  assert public.ma_bo_qua(pg_temp.v('d1'), pg_temp.v('d2')) = '{}', 'cột kế tiếp: không bỏ qua cột nào';
  assert public.ma_bo_qua(pg_temp.v('d3'), pg_temp.v('d1')) = '{}', 'lùi: không tính';
  assert not (pg_temp.ma('l2') = any (public.ma_bo_qua(pg_temp.v('l1'), pg_temp.v('d1')))), 'Lead → Deal: cột Lead không tính';
  assert pg_temp.ma('l2') = any (public.ma_bo_qua(pg_temp.v('l1'), pg_temp.v('l1')) || public.ma_bo_qua(pg_temp.v('l1'), (select id from public.module_buoc
    where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and thu_tu > (select thu_tu from public.module_buoc where id = pg_temp.v('l2')) and loai <> 'huy' order by thu_tu limit 1))),
    'Lead → Lead: cột Lead bị bỏ qua có tính';
end $$;

-- ── 485: SALE nhảy d1 → d3 bị chặn vì việc chặn của d2; hộp việc chặn liệt kê việc đó ──
select pg_temp.la('00000000-0000-0000-0000-000000485002');
do $$ declare v jsonb; begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('deal'), pg_temp.v('d3')))
    = 'Chưa chuyển được sang "Ký hợp đồng": cần làm xong việc "Khảo sát đo đạc" (của giai đoạn bị bỏ qua)',
    'nhảy cột bị chặn: ' || coalesce(pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('deal'), pg_temp.v('d3'))), 'lọt');
  assert (pg_temp.bg('deal')).buoc_id = pg_temp.v('d1'), 'thẻ đứng yên';
  v := public.viec_chan(pg_temp.v('deal'), pg_temp.v('d3'));
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'id' = pg_temp.v('viec')::text, 'hộp việc chặn có việc của cột bị bỏ qua: ' || v::text;
  assert public.viec_chan(pg_temp.v('deal'), pg_temp.v('d2')) = '[]', 'việc của chính cột đích không chặn';
  -- đi từng cột: vào d2 được; lùi Deal đang chạy về d1 không cần lý do (486 chỉ bắt khi CRM đã kết thúc)
  perform public.chuyen_buoc(pg_temp.v('deal'), pg_temp.v('d2'));
  perform public.chuyen_buoc(pg_temp.v('deal'), pg_temp.v('d1'));
  assert (pg_temp.bg('deal')).buoc_id = pg_temp.v('d1'), 'lùi Deal đang chạy không cần lý do';
end $$;

-- ── X (HST khác): không chuyển, không xem hộp việc chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000485004');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('deal'), pg_temp.v('d3'))) like 'Không có quyền%', 'X không chuyển';
  assert pg_temp.loi(format('select public.viec_chan(%L, %L)', pg_temp.v('deal'), pg_temp.v('d3'))) like 'Không có quyền xem%', 'X không xem';
end $$;

-- ── Đường hệ thống (không đăng nhập) không bị chặn ──
reset role;
select pg_temp.he_thong();
update public.ban_ghi set buoc_id = pg_temp.v('d3') where id = pg_temp.v('deal');
do $$ begin assert (pg_temp.bg('deal')).buoc_id = pg_temp.v('d3'), 'hệ thống nhảy cột được'; end $$;
update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = pg_temp.v('deal');
update public.ban_ghi_viec set xong_luc = now() where id = pg_temp.v('viec');

-- ── Xong việc → SALE bàn giao Sản xuất (nhảy d1 → chốt qua d2, d3) được ──
select pg_temp.la('00000000-0000-0000-0000-000000485002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', current_date + 30,
    'buoc_id', pg_temp.v('d_chot'), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  assert (select nhom from public.module_buoc where id = (pg_temp.bg('deal')).buoc_id) = 'khach', 'deal sang Khách (bước tự chuyển không bị chặn)';
end $$;

-- ── 486: QĐ làm xong thẻ SX rồi mở lại: thiếu lý do → chặn; có lý do → qua, báo Sale (mở deal), QĐ không tự nhận ──
select pg_temp.la('00000000-0000-0000-0000-000000485003');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('sx'), pg_temp.v('sx_giua'));
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('sx'), pg_temp.v('sx_dau'))) like 'Ghi lý do lùi về giai đoạn "%"', 'lùi SX thiếu lý do';
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L, %L)', pg_temp.v('sx'), pg_temp.v('sx_dau'), ' x ')) like 'Ghi lý do lùi%', 'lý do quá ngắn';
  perform public.chuyen_buoc(pg_temp.v('sx'), pg_temp.v('sx_xong'));
  assert (pg_temp.bg('sx')).ket_thuc_luc is not null, 'thẻ SX đã kết thúc';
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('sx'), pg_temp.v('sx_giua'))) = 'Ghi lý do mở lại thẻ đã kết thúc', 'mở lại thiếu lý do';
  perform public.chuyen_buoc(pg_temp.v('sx'), pg_temp.v('sx_giua'), 'Tráo hàng khi bốc xe, kiểm lại');
  assert (pg_temp.bg('sx')).buoc_id = pg_temp.v('sx_giua') and (pg_temp.bg('sx')).ket_thuc_luc is null, 'có lý do thì mở lại được';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'NV 485-03 mở lại % từ "%" về "%". Lý do: Tráo hàng khi bốc xe, kiểm lại') = 1,
    'báo Sale, mở deal: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = pg_temp.v('sale')), '');
  assert pg_temp.tb('qd', '%Lý do: Tráo hàng%') = 0 and pg_temp.tb('x', '%Lý do%') = 0, 'không báo người tự làm, không báo HST khác';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('sx')::text and ly_do = 'Tráo hàng khi bốc xe, kiểm lại'), 'nhật ký có lý do';
end $$;

-- ── Đường hệ thống lùi thẻ SX: không bắt lý do ──
select pg_temp.he_thong();
update public.ban_ghi set buoc_id = pg_temp.v('sx_dau') where id = pg_temp.v('sx');
do $$ begin assert (pg_temp.bg('sx')).buoc_id = pg_temp.v('sx_dau'), 'hệ thống lùi được'; end $$;

-- ── 486 CRM: thẻ Khách (đã kết thúc) lùi cột phải có lý do; báo phụ trách (Sale) ──
select pg_temp.la('00000000-0000-0000-0000-000000485001');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('deal'), pg_temp.v('k2'));
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('deal'), pg_temp.v('k1'))) like 'Ghi lý do lùi về giai đoạn "%"', 'lùi thẻ Khách thiếu lý do';
  perform public.chuyen_buoc(pg_temp.v('deal'), pg_temp.v('k1'), 'Khách đổi ý, lắp lại');
end $$;
reset role;
do $$ begin
  assert pg_temp.tb('sale', 'NV 485-01 lùi % Lý do: Khách đổi ý, lắp lại') = 1, 'Sale nhận tin lùi thẻ Khách';
  assert (select count(*) from public.thong_bao where noi_dung like '%Lý do:%' and noi_dung ~ '[0-9]{6,}') = 0, 'tin không số tiền';
  assert not has_function_privilege('authenticated', 'public.ma_bo_qua(uuid, uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.chan_nhay_viec()', 'execute')
     and not has_function_privilege('anon', 'public.bat_ly_do_lui_cot()', 'execute')
     and not has_function_privilege('authenticated', 'public.bat_ly_do_lui_cot()', 'execute')
     and has_function_privilege('authenticated', 'public.viec_chan(uuid, uuid)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
