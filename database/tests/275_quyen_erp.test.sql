-- Kiểm 275: 4 quyền ERP riêng — có trong danh mục, chép đúng vai trò từ quyền gốc (mẫu + HST đang có); thợ xưởng (sửa thẻ tham gia) không còn
--   xếp lịch / tạo đơn con; quản trị gỡ crm.ban_giao khỏi vai trò thì Sale vẫn sửa deal nhưng không bàn giao / đổi ngày lắp / chia sẻ tệp được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

do $$ begin
  assert (select count(*) from public.quyen where ma in ('crm.ban_giao', 'san_xuat.ke_hoach', 'san_xuat.dat_xuong', 'ldvc.ghi_de_cong') and ap_pham_vi) = 4, '4 quyền mới, có phạm vi';
  assert (select count(*) from public.vai_tro_quyen_mau where quyen = 'crm.ban_giao') = (select count(*) from public.vai_tro_quyen_mau where quyen = 'crm.sua'), 'mẫu: ban_giao = sửa CRM';
  assert not exists (select 1 from public.vai_tro_quyen a where a.quyen = 'san_xuat.dat_xuong'
                     and not exists (select 1 from public.vai_tro_quyen b where b.he_sinh_thai_id = a.he_sinh_thai_id and b.vai_tro = a.vai_tro and b.quyen = 'san_xuat.tao' and b.pham_vi = a.pham_vi)), 'HST: dat_xuong chép từ tạo';
  assert not exists (select 1 from public.vai_tro_quyen_mau where vai_tro = 'tho_xuong' and quyen in ('san_xuat.ke_hoach', 'san_xuat.dat_xuong')), 'thợ không có xếp lịch / đơn con';
  assert exists (select 1 from public.vai_tro_quyen_mau where vai_tro = 'quan_doc_xuong' and quyen = 'san_xuat.ke_hoach' and pham_vi = 'cong_ty'), 'quản đốc xếp lịch cả công ty';
end $$;

-- 01 SALE · 02 QĐ · 03 THỢ (tham gia thẻ SX) · 04 ĐỘI lắp
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002750' || x)::uuid, 'u275' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000275a01', 'h-275', 'H275');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000275c01', '30000000-0000-0000-0000-000000275a01', 'ban275', 'Bán 275'),
  ('10000000-0000-0000-0000-000000275c02', '30000000-0000-0000-0000-000000275a01', 'xuong275', 'Xưởng 275');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000275c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000275c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000275a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002750' || x)::uuid, '30000000-0000-0000-0000-000000275a01', ('00000000-0000-0000-0000-0000002750' || x)::uuid, 'NV 275-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000275001', '10000000-0000-0000-0000-000000275c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000275002', '10000000-0000-0000-0000-000000275c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000275003', '10000000-0000-0000-0000-000000275c02', 'tho_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000275004', '10000000-0000-0000-0000-000000275c02', 'doi_lap', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000275c01'), ('xuong', '10000000-0000-0000-0000-000000275c02'), ('tho', '20000000-0000-0000-0000-000000275003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000275a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap) values
  ('50000000-0000-0000-0000-000000275b01', '30000000-0000-0000-0000-000000275a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 275',
   '20000000-0000-0000-0000-000000275001', '20000000-0000-0000-0000-000000275001', '2027-10-20'),
  ('50000000-0000-0000-0000-000000275b02', '30000000-0000-0000-0000-000000275a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal 275 B',
   '20000000-0000-0000-0000-000000275001', '20000000-0000-0000-0000-000000275001', '2027-10-20');
insert into t values ('deal', '50000000-0000-0000-0000-000000275b01'), ('deal2', '50000000-0000-0000-0000-000000275b02');

-- ── SALE (nhân viên: ban_giao chép từ sửa CRM) bàn giao được ──
select pg_temp.la('00000000-0000-0000-0000-000000275001');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('deal'), 'ban_giao'), 'Sale có Bàn giao trên deal mình phụ trách';
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('sx'), pg_temp.v('tho'), 'tham_gia');

-- ── THỢ: sửa thẻ mình tham gia nhưng không xếp lịch, không tạo đơn con ──
select pg_temp.la('00000000-0000-0000-0000-000000275003');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('sx'), 'sua'), 'thợ sửa được thẻ tham gia';
  assert pg_temp.loi(format('select public.xep_ngay_xong(%L, %L, %L)', pg_temp.v('sx'), '2027-10-10', 'Đổi lịch thử')) like 'Cần quyền "Xếp kế hoạch sản xuất"%', 'thợ không xếp lịch';
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %L)', pg_temp.v('sx'), 'phat_sinh', '{}')) like 'Cần quyền "Đơn phát sinh / Đặt xưởng khác"%', 'thợ không tạo đơn con';
  assert not (select (e ->> 'sua')::boolean from jsonb_array_elements(public.ke_hoach_xuong(pg_temp.v('xuong'), '2027-10-01', '2027-10-14') -> 'the') e limit 1), 'lịch xưởng: thợ không kéo được';
end $$;
-- ── QĐ: xếp lịch + tạo đơn con được ──
select pg_temp.la('00000000-0000-0000-0000-000000275002');
do $$ begin
  perform public.xep_ngay_xong(pg_temp.v('sx'), '2027-10-10', 'Đổi lịch thử');
  perform public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', '{}');
  assert (public.ke_hoach_xuong(pg_temp.v('xuong'), '2027-10-01', '2027-10-14') ->> 'sua_suc_lam')::boolean, 'quản đốc đặt sức làm';
end $$;

-- ── Quản trị gỡ crm.ban_giao khỏi vai trò nhân viên: Sale vẫn sửa deal, không bàn giao / đổi ngày lắp / chia sẻ tệp ──
reset role;
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, nhom) values
  ('60000000-0000-0000-0000-000000275f01', pg_temp.v('deal2'), pg_temp.v('deal2')::text || '/a/ban-ve.pdf', 'ban-ve.pdf', 'application/pdf', 1, 'ban_ve');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000275a01' and vai_tro = 'nhan_vien' and quyen = 'crm.ban_giao';
select pg_temp.la('00000000-0000-0000-0000-000000275001');
do $$ begin
  perform public.sua_ban_ghi(pg_temp.v('deal2'), '{"mo_ta": "vẫn sửa được"}');
  assert pg_temp.loi(format('select public.ds_cong_ty_xuong(%L)', pg_temp.v('deal2'))) like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt"%', 'không mở hộp bàn giao';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal2'), pg_temp.v('xuong'), '{}')) like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt"%', 'không bàn giao';
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L)', pg_temp.v('deal'), '2027-10-25')) like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt"%', 'không đổi ngày lắp';
  assert not (public.hanh_trinh_ban_ghi(pg_temp.v('deal2')) ->> 'tao_sx')::boolean, 'hành trình không mời bàn giao';
  assert pg_temp.loi('select public.chia_se_tep(''60000000-0000-0000-0000-000000275f01'', true)') like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt"%', 'không chia sẻ tệp cho xưởng';
end $$;
-- ── ĐỘI lắp: không ghi đè cổng ──
select pg_temp.la('00000000-0000-0000-0000-000000275004');
do $$ begin
  assert not public.co_quyen(pg_temp.v('xuong'), 'ldvc.ghi_de_cong'), 'đội lắp không có ghi đè cổng';
end $$;

rollback;
