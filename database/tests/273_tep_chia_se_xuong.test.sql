-- Kiểm 273 (chéo công ty — CLAUDE.md 2.5): Sale chia sẻ tệp deal → xưởng (công ty khác) và đội lắp (công ty thứ ba) thấy + tải được,
--   tệp chưa chia sẻ không thấy, người ngoài không thấy, xưởng không chia sẻ / không đọc tệp deal trực tiếp, bỏ chia sẻ thì mất. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (bán) · 02 QĐ (xưởng) · 03 ĐP (lắp đặt) · 04 NGOÀI (nhân viên công ty bán, không ở deal) · 05 QĐ2 (xưởng khác, không nhận đơn)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002730' || x)::uuid, 'u273' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000273a01', 'h-273', 'H273');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000273c01', '30000000-0000-0000-0000-000000273a01', 'ban273', 'Bán 273'),
  ('10000000-0000-0000-0000-000000273c02', '30000000-0000-0000-0000-000000273a01', 'xuong273', 'Xưởng 273'),
  ('10000000-0000-0000-0000-000000273c03', '30000000-0000-0000-0000-000000273a01', 'lap273', 'Lắp đặt 273'),
  ('10000000-0000-0000-0000-000000273c04', '30000000-0000-0000-0000-000000273a01', 'xuong273b', 'Xưởng B 273');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000273c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000273c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000273c03'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000273c04'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000273a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002730' || x)::uuid, '30000000-0000-0000-0000-000000273a01', ('00000000-0000-0000-0000-0000002730' || x)::uuid, 'NV 273-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000273001', '10000000-0000-0000-0000-000000273c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000273002', '10000000-0000-0000-0000-000000273c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000273003', '10000000-0000-0000-0000-000000273c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000273004', '10000000-0000-0000-0000-000000273c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000273005', '10000000-0000-0000-0000-000000273c04', 'quan_doc_xuong', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000273c01'), ('xuong', '10000000-0000-0000-0000-000000273c02'), ('lap', '10000000-0000-0000-0000-000000273c03'),
  ('sale', '20000000-0000-0000-0000-000000273001'), ('qd', '20000000-0000-0000-0000-000000273002'), ('dp', '20000000-0000-0000-0000-000000273003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000273a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id in (pg_temp.v('xuong'), '10000000-0000-0000-0000-000000273c04') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000273b01', '30000000-0000-0000-0000-000000273a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp 273',
   pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal', '50000000-0000-0000-0000-000000273b01');
-- 3 tệp trên deal: bản vẽ, hợp đồng (chưa chia sẻ), ảnh
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, nhom, tao_boi) values
  ('60000000-0000-0000-0000-000000273f01', pg_temp.v('deal'), '50000000-0000-0000-0000-000000273b01/a/ban-ve.pdf', 'ban-ve.pdf', 'application/pdf', 100, 'ban_ve', pg_temp.v('sale')),
  ('60000000-0000-0000-0000-000000273f02', pg_temp.v('deal'), '50000000-0000-0000-0000-000000273b01/b/hop-dong.pdf', 'hop-dong.pdf', 'application/pdf', 100, 'hop_dong', pg_temp.v('sale')),
  ('60000000-0000-0000-0000-000000273f03', pg_temp.v('deal'), '50000000-0000-0000-0000-000000273b01/c/anh.jpg', 'anh.jpg', 'image/jpeg', 100, 'hinh_anh', pg_temp.v('sale'));
insert into t values ('f_bv', '60000000-0000-0000-0000-000000273f01'), ('f_hd', '60000000-0000-0000-0000-000000273f02'), ('f_anh', '60000000-0000-0000-0000-000000273f03');

do $$ begin
  assert exists (select 1 from pg_policies where schemaname = 'storage' and tablename = 'objects' and policyname = 'qlcv_ban_ghi_tep_chia_se'), 'có chính sách kho';
end $$;

-- ── SALE: bàn giao SX, chia sẻ bản vẽ + ảnh, lập kế hoạch lắp đặt ──
select pg_temp.la('00000000-0000-0000-0000-000000273001');
do $$ declare v_sx uuid; begin
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-08-20', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  insert into t values ('sx', v_sx);
  perform public.chia_se_tep(pg_temp.v('f_bv'), true);
  perform public.chia_se_tep(pg_temp.v('f_anh'), true);
  assert (select count(*) from jsonb_array_elements(public.ds_tep_ban_ghi(pg_temp.v('deal'))) e where (e ->> 'chia_se_xuong')::boolean) = 2, 'deal: 2 tệp đã chia sẻ';
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lap'), '{"ngay_giao": "2027-08-18"}'));
end $$;

-- ── QĐ (xưởng, công ty khác): thấy 2 tệp chia sẻ, không thấy hợp đồng, không chia sẻ được, không đọc tệp deal trực tiếp ──
select pg_temp.la('00000000-0000-0000-0000-000000273002');
do $$ declare v jsonb; begin
  v := public.tep_tu_crm(pg_temp.v('sx'));
  assert jsonb_array_length(v) = 2 and not v::text like '%hop-dong%', 'xưởng: 2 tệp chia sẻ: ' || v::text;
  assert public.tep_chia_se_xem_duoc('50000000-0000-0000-0000-000000273b01/a/ban-ve.pdf'), 'xưởng tải được bản vẽ';
  assert not public.tep_chia_se_xem_duoc('50000000-0000-0000-0000-000000273b01/b/hop-dong.pdf'), 'xưởng không tải được hợp đồng chưa chia sẻ';
  assert pg_temp.loi(format('select public.chia_se_tep(%L, true)', pg_temp.v('f_hd'))) like 'Cần quyền sửa thẻ%', 'xưởng không tự chia sẻ';
  assert pg_temp.loi(format('select public.ds_tep_ban_ghi(%L)', pg_temp.v('deal'))) like 'Không có quyền xem%', 'xưởng không đọc tệp deal trực tiếp';
  assert (select count(*) from public.ban_ghi_tep where ban_ghi_id = pg_temp.v('deal')) = 0, 'RLS bảng tệp vẫn chặn';
end $$;

-- ── ĐP (lắp đặt, công ty thứ ba): thấy qua thẻ Lắp đặt ──
select pg_temp.la('00000000-0000-0000-0000-000000273003');
do $$ begin
  assert jsonb_array_length(public.tep_tu_crm(pg_temp.v('ld'))) = 2, 'đội lắp thấy 2 tệp';
  assert public.tep_chia_se_xem_duoc('50000000-0000-0000-0000-000000273b01/c/anh.jpg'), 'đội lắp tải được ảnh';
end $$;

-- ── NGOÀI (cùng công ty bán, không ở deal) và QĐ2 (xưởng khác, không nhận đơn): không thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000273004');
do $$ begin
  assert not public.tep_chia_se_xem_duoc('50000000-0000-0000-0000-000000273b01/a/ban-ve.pdf'), 'người ngoài không tải được';
  assert pg_temp.loi(format('select public.tep_tu_crm(%L)', pg_temp.v('sx'))) like 'Không có quyền xem%', 'người ngoài không xem thẻ SX';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000273005');
do $$ begin
  assert not public.tep_chia_se_xem_duoc('50000000-0000-0000-0000-000000273b01/a/ban-ve.pdf'), 'xưởng khác không tải được';
end $$;

-- ── SALE bỏ chia sẻ bản vẽ; tệp thẻ SX không chia sẻ "ngược" được ──
select pg_temp.la('00000000-0000-0000-0000-000000273001');
do $$ begin perform public.chia_se_tep(pg_temp.v('f_bv'), false); end $$;
reset role;
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, nhom) values
  ('60000000-0000-0000-0000-000000273f09', pg_temp.v('sx'), pg_temp.v('sx')::text || '/x/xuong.pdf', 'xuong.pdf', 'application/pdf', 1, 'khac');
select pg_temp.la('00000000-0000-0000-0000-000000273002');
do $$ begin
  assert not public.tep_chia_se_xem_duoc('50000000-0000-0000-0000-000000273b01/a/ban-ve.pdf') and jsonb_array_length(public.tep_tu_crm(pg_temp.v('sx'))) = 1, 'bỏ chia sẻ thì mất';
  assert pg_temp.loi('select public.chia_se_tep(''60000000-0000-0000-0000-000000273f09'', true)') = 'Chỉ chia sẻ tệp của thẻ CRM sang xưởng / lắp đặt', 'chỉ tệp CRM';
end $$;

rollback;
