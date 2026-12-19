-- Kiểm 294: bàn giao nhầm xưởng / nhầm đơn vị lắp → xoá thẻ con rồi bàn giao lại được; thẻ đã xoá không còn trong hành trình;
--   thẻ con đang sống vẫn chặn bàn giao trùng; khôi phục thẻ cũ sau khi bàn giao lại thì deal vẫn trỏ thẻ mới. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ xưởng (A và B) · 03 ĐP lắp đặt · 04 QT (quản trị HST)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002940' || x)::uuid, 'u294' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000294a01', 'h-294', 'H294');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000294c01', '30000000-0000-0000-0000-000000294a01', 'ban294', 'Bán 294'),
  ('10000000-0000-0000-0000-000000294c02', '30000000-0000-0000-0000-000000294a01', 'xa294', 'Xưởng A 294'),
  ('10000000-0000-0000-0000-000000294c03', '30000000-0000-0000-0000-000000294a01', 'lap294', 'Lắp đặt 294'),
  ('10000000-0000-0000-0000-000000294c04', '30000000-0000-0000-0000-000000294a01', 'xb294', 'Xưởng B 294');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000294c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000294c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000294c04'::uuid, 'san_xuat'),
  ('10000000-0000-0000-0000-000000294c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000294a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002940' || x)::uuid, '30000000-0000-0000-0000-000000294a01', ('00000000-0000-0000-0000-0000002940' || x)::uuid, 'NV 294-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000294001', '10000000-0000-0000-0000-000000294c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000294002', '10000000-0000-0000-0000-000000294c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000294002', '10000000-0000-0000-0000-000000294c04', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000294003', '10000000-0000-0000-0000-000000294c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000294004', '10000000-0000-0000-0000-000000294c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000294a01', '20000000-0000-0000-0000-000000294004');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns text language sql as $$ select to_char((now() at time zone 'Asia/Ho_Chi_Minh')::date + n, 'YYYY-MM-DD') $$;
grant execute on function pg_temp.ngay(int) to authenticated;
-- id các thẻ con trong hành trình của deal
create function pg_temp.con(k text) returns uuid[] language sql security definer as $$
  select coalesce(array_agg((x ->> 'id')::uuid), '{}') from jsonb_array_elements(public.hanh_trinh_ban_ghi(pg_temp.v(k)) -> 'the') x $$;
grant execute on function pg_temp.con(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000294c01'), ('xa', '10000000-0000-0000-0000-000000294c02'), ('lap', '10000000-0000-0000-0000-000000294c03'),
  ('xb', '10000000-0000-0000-0000-000000294c04'), ('sale', '20000000-0000-0000-0000-000000294001');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xa', 'xb'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000294a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('ldvc');   -- giữ Sản xuất: nút bàn giao (tao_sx) cần công ty deal bật Sản xuất
-- deal đã chốt
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000294b01', '30000000-0000-0000-0000-000000294a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal 294',
   pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t values ('deal', '50000000-0000-0000-0000-000000294b01');
create function pg_temp.giao(xuong text) returns text language sql as $$
  select format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v(xuong),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))) $$;
grant execute on function pg_temp.giao(text) to authenticated;

-- ── bàn giao nhầm Xưởng A + kế hoạch lắp đặt ──
select pg_temp.la('00000000-0000-0000-0000-000000294001');
do $$ begin
  insert into t values ('sx1', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xa'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld1', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(18))));
  -- thẻ con đang sống: vẫn chặn bàn giao trùng
  assert pg_temp.loi(pg_temp.giao('xb')) = 'Deal này đã có thẻ Sản xuất', 'chặn bàn giao trùng khi thẻ SX còn sống';
end $$;

-- ── quản trị xoá thẻ SX nhầm xưởng → hành trình không còn thẻ đó, deal được bàn giao lại sang Xưởng B ──
select pg_temp.la('00000000-0000-0000-0000-000000294004');
do $$ begin perform public.xoa_the(pg_temp.v('sx1'), 'Nhầm xưởng'); end $$;
reset role;
do $$ begin assert public.the_sx_cua_deal(pg_temp.v('deal')) is null, 'the_sx_cua_deal bỏ thẻ đã xoá'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000294001');
do $$ begin
  assert not (pg_temp.v('sx1') = any (pg_temp.con('deal'))), 'hành trình không liệt kê thẻ đã xoá';
  assert (public.hanh_trinh_ban_ghi(pg_temp.v('deal')) ->> 'tao_sx')::boolean, 'nút bàn giao SX hiện lại';
  insert into t values ('sx2', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xb'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  assert pg_temp.v('sx2') = any (pg_temp.con('deal')), 'hành trình có thẻ SX mới';
end $$;
reset role;
do $$ begin
  assert public.the_sx_cua_deal(pg_temp.v('deal')) = pg_temp.v('sx2'), 'deal trỏ thẻ SX mới';
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sx2')) = pg_temp.v('xb'), 'thẻ mới ở Xưởng B';
  assert (select count(*) from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('deal') and canh_id = 'tay:san_xuat') = 1, 'một liên kết tay:san_xuat';
  assert (select da_xoa_luc from public.ban_ghi where id = pg_temp.v('sx1')) is not null, 'thẻ cũ vẫn còn (xoá mềm)';
end $$;

-- ── khôi phục thẻ cũ SAU khi đã bàn giao lại: deal vẫn trỏ thẻ mới ──
select pg_temp.la('00000000-0000-0000-0000-000000294004');
do $$ begin perform public.khoi_phuc_the(pg_temp.v('sx1')); end $$;
reset role;
do $$ begin assert public.the_sx_cua_deal(pg_temp.v('deal')) = pg_temp.v('sx2'), 'khôi phục thẻ cũ không cướp liên kết'; end $$;

-- ── nhầm đơn vị lắp: liên kết cũ trỏ thẻ đã xoá được gỡ khi ghi liên kết mới cùng (nguồn, cạnh); thẻ sống thì vẫn khoá trùng ──
do $$ declare v_nguon uuid; v_canh text; begin
  select nguon_id, canh_id into v_nguon, v_canh from public.ban_ghi_lien_ket where dich_id = pg_temp.v('ld1') and canh_id like 'tay:%' limit 1;
  assert v_nguon is not null, 'thẻ LĐ có liên kết bàn giao';
  assert pg_temp.loi(format('insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, nguon_duoc_xem) values (%L, %L, %L, %L)',
    v_nguon, pg_temp.v('sx1'), v_canh, 'tom_tat')) like 'duplicate key%', 'thẻ LĐ còn sống: vẫn khoá trùng';
  update public.ban_ghi set da_xoa_luc = now(), ly_do_xoa = 'Nhầm đơn vị' where id = pg_temp.v('ld1');
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, nguon_duoc_xem) values (v_nguon, pg_temp.v('sx1'), v_canh, 'tom_tat');
  assert (select dich_id from public.ban_ghi_lien_ket where nguon_id = v_nguon and canh_id = v_canh) = pg_temp.v('sx1'), 'liên kết mới thay liên kết thẻ đã xoá';
  -- liên kết không phải "tay:" (luồng) không bị đụng
  assert (select count(*) from pg_trigger where tgname = 'bo_the_da_xoa') = 1, 'có trigger';
end $$;

-- hàm trigger không gọi thẳng được
select pg_temp.la('00000000-0000-0000-0000-000000294001');
do $$ begin
  assert pg_temp.loi('select public.lien_ket_bo_the_da_xoa()') is not null, 'hàm trigger khoá';
end $$;
reset role;

rollback;
