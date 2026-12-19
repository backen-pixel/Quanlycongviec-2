-- Kiểm 403: 5 giai đoạn tóm tắt — tên mặc định theo module, tự đoán giai đoạn của cột (CRM theo nhóm, module khác chia đều),
--   giai_doan_du_an theo đúng quyền trang dự án (Sale thấy cột thật của deal, xưởng thấy cột thật của thẻ SX, không thấy cột của deal; người ngoài bị chặn),
--   chỉ quản trị HST lưu tên + cờ; cờ đã đặt thắng phần tự đoán; chặn cờ ở cột huỷ, cột module khác, thiếu tên. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004030' || x)::uuid, 'u403' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000403a01', 'h-403', 'H403');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000403c01', '30000000-0000-0000-0000-000000403a01', 'ban403', 'Bán 403'),
  ('10000000-0000-0000-0000-000000403c02', '30000000-0000-0000-0000-000000403a01', 'xuong403', 'Xưởng 403'),
  ('10000000-0000-0000-0000-000000403c03', '30000000-0000-0000-0000-000000403a01', 'lapa403', 'Lắp A 403'),
  ('10000000-0000-0000-0000-000000403c04', '30000000-0000-0000-0000-000000403a01', 'lapb403', 'Lắp B 403');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000403c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000403c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000403c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000403c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000403a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004030' || x)::uuid, '30000000-0000-0000-0000-000000403a01', ('00000000-0000-0000-0000-0000004030' || x)::uuid, 'NV 403-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000403001', '10000000-0000-0000-0000-000000403c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000403002', '10000000-0000-0000-0000-000000403c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000403003', '10000000-0000-0000-0000-000000403c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000403004', '10000000-0000-0000-0000-000000403c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000403005', '10000000-0000-0000-0000-000000403c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000403006', '10000000-0000-0000-0000-000000403c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000403a01', '20000000-0000-0000-0000-000000403001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000403c01'), ('xuong', '10000000-0000-0000-0000-000000403c02'),
  ('lapa', '10000000-0000-0000-0000-000000403c03'), ('lapb', '10000000-0000-0000-0000-000000403c04'),
  ('qd', '20000000-0000-0000-0000-000000403003'), ('dp', '20000000-0000-0000-0000-000000403004'), ('dp2', '20000000-0000-0000-0000-000000403005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000403a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000403b01', '30000000-0000-0000-0000-000000403a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 403',
   '20000000-0000-0000-0000-000000403002', '20000000-0000-0000-0000-000000403002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000403b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000403002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

-- ── 1. Mặc định + tự đoán ──
reset role;
do $$ begin
  assert public.ten_gd_tt(pg_temp.v('crm')) = array['Tiếp nhận', 'Tư vấn', 'Thiết kế – báo giá', 'Chốt – cọc', 'Khách'], 'tên mặc định CRM';
  assert (public.ten_gd_tt(pg_temp.v('ldvc')))[5] = 'Nghiệm thu', 'tên mặc định Lắp đặt';
  assert (select gd from public.gd_tt_pipeline(pg_temp.v('pl')) where buoc_id = pg_temp.v('d_thang')) = 4, 'deal thắng → 4';
  assert not exists (select 1 from public.gd_tt_pipeline(pg_temp.v('pl')) g join public.module_buoc b on b.id = g.buoc_id
                     where (b.loai = 'huy') <> (g.gd is null)), 'chỉ cột huỷ không có giai đoạn';
  assert (select gd from public.gd_tt_pipeline((select pipeline_id from public.module_buoc where id = pg_temp.v('sx_dau'))) where buoc_id = pg_temp.v('sx_dau')) = 1, 'SX bắt đầu → 1';
  -- module khác: cột giữa nằm trong 2–4 và không lùi theo thứ tự
  assert not exists (select 1 from (select b.loai, g.gd, lag(g.gd) over (order by b.thu_tu) truoc
      from public.module_buoc b join public.gd_tt_pipeline(b.pipeline_id) g on g.buoc_id = b.id
      where b.module_id = pg_temp.v('ldvc') and b.pipeline_id = (select pipeline_id from public.module_buoc where id = pg_temp.v('ld_dau')) and b.loai <> 'huy') x
    where (x.loai = 'thuong' and x.gd not between 2 and 4) or x.gd < x.truoc), 'Lắp đặt chia đều 2–4, không lùi';
end $$;

-- ── 2. Dải dự án theo quyền ──
select pg_temp.la('00000000-0000-0000-0000-000000403002');
do $$ declare j jsonb := public.giai_doan_du_an(pg_temp.v('deal')); begin
  assert jsonb_array_length(j) = 3, 'deal + SX + LĐ';
  assert j -> 0 ->> 'module_ma' = 'crm' and (j -> 0 ->> 'gd')::int = 4 and jsonb_typeof(j -> 0 -> 'cot') = 'array', 'Sale: deal ở giai đoạn 4, thấy cột thật';
  assert (j -> 1 ->> 'gd')::int = 1 and j -> 1 ->> 'module_ma' = 'san_xuat', 'thẻ SX ở giai đoạn 1';
  assert (select count(*) from jsonb_array_elements(j -> 0 -> 'cot') c where (c ->> 'dang')::boolean) = 1, 'đánh dấu đúng một cột đang đứng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000403003');
do $$ declare j jsonb := public.giai_doan_du_an(pg_temp.v('deal')); begin
  assert jsonb_typeof(j -> 0 -> 'cot') = 'null', 'xưởng không thấy cột của deal';
  assert jsonb_typeof((select e -> 'cot' from jsonb_array_elements(j) e where e ->> 'module_ma' = 'san_xuat')) = 'array', 'xưởng thấy cột thẻ SX';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000403005');   -- điều phối Lắp B: không dính chuỗi này
do $$ begin
  assert pg_temp.loi(format('select public.giai_doan_du_an(%L)', pg_temp.v('deal'))) = 'Không có quyền xem dự án này', 'người ngoài bị chặn';
end $$;

-- ── 3. Lưu tên + cờ ──
select pg_temp.la('00000000-0000-0000-0000-000000403002');
do $$ begin
  assert pg_temp.loi(format('select public.luu_giai_doan_tt(%L, %L, null)', pg_temp.v('san_xuat'), array['a','b','c','d','e'])) is not null, 'Sale không lưu được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000403001');
do $$ begin
  assert pg_temp.loi(format('select public.luu_giai_doan_tt(%L, %L, null)', pg_temp.v('san_xuat'), array['a','b'])) = 'Cần đủ 5 tên giai đoạn', 'thiếu tên';
  assert pg_temp.loi(format('select public.luu_giai_doan_tt(%L, null, %L)', pg_temp.v('san_xuat'),
    jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('ld_dau'), 'gd', 2)))) = 'Cột không thuộc module này', 'cột module khác';
  assert pg_temp.loi(format('select public.luu_giai_doan_tt(%L, null, %L)', pg_temp.v('crm'),
    jsonb_build_array(jsonb_build_object('buoc_id', (select id from public.module_buoc where pipeline_id = pg_temp.v('pl') and loai = 'huy' limit 1), 'gd', 2))))
    = 'Cột huỷ không thuộc giai đoạn nào', 'cột huỷ';
  perform public.luu_giai_doan_tt(pg_temp.v('san_xuat'), array[' Nhận ', 'Vật tư', 'Cắt', 'Ráp', 'Giao'],
    jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx_dau'), 'gd', 2)));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000403002');
do $$ declare j jsonb := public.giai_doan_du_an(pg_temp.v('deal')); begin
  assert (j -> 1 ->> 'gd')::int = 2, 'cờ đã đặt thắng tự đoán';
  assert (select co from public.gd_tt_pipeline((select pipeline_id from public.module_buoc where id = pg_temp.v('sx_dau'))) where buoc_id = pg_temp.v('sx_dau')) = 2, 'trả cờ đã đặt cho trang cài đặt';
  assert j -> 1 -> 'ten' = '["Nhận", "Vật tư", "Cắt", "Ráp", "Giao"]'::jsonb, 'tên mới, đã cắt khoảng trắng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000403001');
do $$ begin perform public.luu_giai_doan_tt(pg_temp.v('san_xuat'), null, jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx_dau'), 'gd', null))); end $$;
reset role;
do $$ begin
  assert (select giai_doan_tt from public.module_buoc where id = pg_temp.v('sx_dau')) is null, 'bỏ cờ = về tự đoán';
  assert (public.ten_gd_tt(pg_temp.v('san_xuat')))[1] = 'Nhận', 'không gửi tên thì giữ tên cũ';
end $$;

rollback;
