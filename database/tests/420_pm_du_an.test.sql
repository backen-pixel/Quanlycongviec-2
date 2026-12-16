-- Kiểm 420–422: Việc tôi giao / tôi giám sát (chỉ việc trên thẻ mình xem được) · Dự án của tôi theo id (trùng tên không lẫn)
--   · sổ quyết định / rủi ro trên deal (chỉ người xem được deal đọc, ghi) · cờ sửa của trang dự án. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị công ty bán) · 02 SALE (phụ trách deal) · 03 QĐ (xưởng, công ty khác) · 06 NV (cùng công ty bán)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004200' || x)::uuid, 'u420' || x || '@t.local' from unnest(array['01','02','03','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000420a01', 'h-420', 'H420');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000420c01', '30000000-0000-0000-0000-000000420a01', 'ban420', 'Bán 420'),
  ('10000000-0000-0000-0000-000000420c02', '30000000-0000-0000-0000-000000420a01', 'xuong420', 'Xưởng 420');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000420c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000420c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000420a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004200' || x)::uuid, '30000000-0000-0000-0000-000000420a01', ('00000000-0000-0000-0000-0000004200' || x)::uuid, 'NV 420-' || x, '2024-01-01'
from unnest(array['01','02','03','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000420001', '10000000-0000-0000-0000-000000420c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000420002', '10000000-0000-0000-0000-000000420c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000420003', '10000000-0000-0000-0000-000000420c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000420006', '10000000-0000-0000-0000-000000420c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000420c01'), ('xuong', '10000000-0000-0000-0000-000000420c02'),
  ('qt', '20000000-0000-0000-0000-000000420001'), ('sale', '20000000-0000-0000-0000-000000420002'),
  ('qd', '20000000-0000-0000-0000-000000420003'), ('nv', '20000000-0000-0000-0000-000000420006');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000420a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000420b01', '30000000-0000-0000-0000-000000420a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 420',
   pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t values ('deal', '50000000-0000-0000-0000-000000420b01');
select pg_temp.la('00000000-0000-0000-0000-000000420002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;

-- việc trên deal: Sale giao cho NV, QT giám sát · việc Sale giao nhưng đã xong · việc Sale tự làm · việc QĐ (công ty khác) giám sát
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, tao_boi, giam_sat_id, han) values
  (pg_temp.v('deal'), 'Gọi khách chốt màu', pg_temp.v('nv'), pg_temp.v('sale'), pg_temp.v('qt'), pg_temp.ngay(2)),
  (pg_temp.v('deal'), 'Việc chưa có người', null, pg_temp.v('sale'), null, null),
  (pg_temp.v('deal'), 'Sale tự làm', pg_temp.v('sale'), pg_temp.v('sale'), null, null),
  (pg_temp.v('deal'), 'QĐ giám sát hộ', pg_temp.v('nv'), pg_temp.v('qt'), pg_temp.v('qd'), null);
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, tao_boi, xong_luc) values (pg_temp.v('deal'), 'Đã xong', pg_temp.v('nv'), pg_temp.v('sale'), now());

-- ── 1. Việc tôi giao / tôi giám sát (420) ──
select pg_temp.la('00000000-0000-0000-0000-000000420002');
do $$ declare g jsonb := public.viec_theo_vai(pg_temp.v('ban'), 'giao'); begin
  assert jsonb_array_length(g) = 2, 'Sale giao 2 việc chưa xong (bỏ việc tự làm, việc đã xong): ' || g::text;
  assert g -> 0 ->> 'tieu_de' = 'Gọi khách chốt màu' and g -> 0 ->> 'nguoi_lam' = 'NV 420-06', 'có hạn trước, ghi người làm';
  assert g -> 1 ->> 'nguoi_lam' is null, 'việc chưa có người vẫn vào "tôi giao"';
  assert jsonb_array_length(public.viec_theo_vai(pg_temp.v('ban'), 'giam_sat')) = 0, 'Sale không giám sát việc nào';
  assert pg_temp.loi(format('select public.viec_theo_vai(%L, %L)', pg_temp.v('ban'), 'khac')) = 'Vai không hợp lệ', 'vai lạ bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000420001');
do $$ declare g jsonb := public.viec_theo_vai(pg_temp.v('ban'), 'giam_sat'); begin
  assert jsonb_array_length(g) = 1 and g -> 0 ->> 'tieu_de' = 'Gọi khách chốt màu', 'QT giám sát đúng 1 việc: ' || g::text;
end $$;
-- QĐ là giám sát một việc trên deal nhưng không xem được deal (công ty khác) → không thấy
select pg_temp.la('00000000-0000-0000-0000-000000420003');
do $$ begin
  assert jsonb_array_length(public.viec_theo_vai(pg_temp.v('ban'), 'giam_sat')) = 0, 'không lộ việc trên thẻ không xem được';
end $$;

-- ── 2. Dự án của tôi theo id (421): QT đổi tên trùng Sale vẫn không thấy dự án của Sale ──
reset role;
-- 579 (ISO-2): chan_tu_sua_nhan_vien đọc auth.uid() từ claims — sau reset role phải xoá claims thì mới là "dựng dữ liệu bằng chủ DB" (dựng test)
select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
update public.nhan_vien set ho_ten = 'NV 420-02' where id = pg_temp.v('qt');
select pg_temp.la('00000000-0000-0000-0000-000000420002');
do $$ declare d jsonb := public.ds_du_an_cua_toi(pg_temp.v('ban')); begin
  assert jsonb_array_length(d) = 1 and (d -> 0 ->> 'id')::uuid = pg_temp.v('deal'), 'Sale thấy dự án mình phụ trách: ' || d::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000420001');
do $$ begin
  assert exists (select 1 from jsonb_array_elements(public.ds_du_an(pg_temp.v('ban'))) x where (x ->> 'id')::uuid = pg_temp.v('deal')), 'QT xem được dự án';
  assert jsonb_array_length(public.ds_du_an_cua_toi(pg_temp.v('ban'))) = 0, 'trùng họ tên không lẫn dự án';
end $$;

-- ── 3. Sổ quyết định / rủi ro (422) ──
select pg_temp.la('00000000-0000-0000-0000-000000420002');
do $$ declare s jsonb; begin
  perform public.ghi_nhat_ky_du_an(pg_temp.v('deal'), 'quyet_dinh', '  Chốt màu cánh trắng sứ  ');
  perform public.ghi_nhat_ky_du_an(pg_temp.v('deal'), 'rui_ro', 'Khách có thể dời ngày lắp');
  s := public.ds_nhat_ky_du_an(pg_temp.v('deal'));
  assert jsonb_array_length(s) = 2, 'đọc lại 2 dòng';
  assert exists (select 1 from jsonb_array_elements(s) x where x ->> 'noi_dung' = 'Chốt màu cánh trắng sứ' and x ->> 'nguoi' = 'NV 420-02'
                 and (x ->> 'cua_toi')::boolean and x ->> 'tao_luc' is not null), 'ghi ai, khi nào, cắt khoảng trắng';
  assert pg_temp.loi(format('select public.ghi_nhat_ky_du_an(%L, %L, %L)', pg_temp.v('deal'), 'khac', 'x')) = 'Loại ghi không hợp lệ', 'loại lạ';
  assert pg_temp.loi(format('select public.ghi_nhat_ky_du_an(%L, %L, %L)', pg_temp.v('deal'), 'hop', '   ')) = 'Nhập nội dung', 'nội dung trống';
  assert pg_temp.loi(format('select public.ghi_nhat_ky_du_an(%L, %L, %L)', pg_temp.v('sx'), 'hop', 'x')) = 'Không có quyền xem dự án này', 'thẻ không phải deal';
  assert (public.quyen_du_an(pg_temp.v('deal')) ->> 'sua')::boolean, 'Sale sửa được deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000420001');
do $$ begin
  assert jsonb_array_length(public.ds_nhat_ky_du_an(pg_temp.v('deal'))) = 2, 'QT xem được deal thì đọc được sổ';
  assert not (select (x ->> 'cua_toi')::boolean from jsonb_array_elements(public.ds_nhat_ky_du_an(pg_temp.v('deal'))) x limit 1), 'không phải dòng của QT';
end $$;
-- chéo công ty: quản đốc xưởng chỉ thấy tóm tắt deal → không đọc, không ghi, không lấy cờ
select pg_temp.la('00000000-0000-0000-0000-000000420003');
do $$ begin
  assert pg_temp.loi(format('select public.ds_nhat_ky_du_an(%L)', pg_temp.v('deal'))) = 'Không có quyền xem dự án này', 'xưởng không đọc sổ';
  assert pg_temp.loi(format('select public.ghi_nhat_ky_du_an(%L, %L, %L)', pg_temp.v('deal'), 'rui_ro', 'x')) = 'Không có quyền xem dự án này', 'xưởng không ghi sổ';
  assert pg_temp.loi(format('select public.quyen_du_an(%L)', pg_temp.v('deal'))) = 'Không có quyền xem dự án này', 'xưởng không lấy cờ';
  assert pg_temp.loi('select count(*) from public.du_an_nhat_ky') is not null, 'không đọc thẳng bảng';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.ghi_nhat_ky_du_an(uuid, text, text)', 'execute'), 'anon không ghi';
  assert not has_function_privilege('anon', 'public.ds_nhat_ky_du_an(uuid)', 'execute'), 'anon không đọc';
  assert not has_function_privilege('anon', 'public.viec_theo_vai(uuid, text)', 'execute'), 'anon không gọi viec_theo_vai';
  assert not has_function_privilege('anon', 'public.ds_du_an_cua_toi(uuid)', 'execute'), 'anon không gọi ds_du_an_cua_toi';
  assert not has_function_privilege('authenticated', 'public.kiem_deal_du_an(uuid)', 'execute'), 'hàm kiểm nội bộ không mở';
end $$;

rollback;
