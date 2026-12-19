-- Kiểm 450 (CHÉO CÔNG TY): dieu_khien_du_an chỉ trả đề nghị đổi hạn + phát sinh ảnh hưởng hạn trên thẻ mình xem đủ / mình gửi;
--   người ngoài chuỗi báo lỗi quyền như chi_tiet_du_an; đội lắp không thấy đề nghị trên thẻ xưởng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004500' || x)::uuid, 'u450' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000450a01', 'h-450', 'H450');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000450c01', '30000000-0000-0000-0000-000000450a01', 'ban450', 'Bán 450'),
  ('10000000-0000-0000-0000-000000450c02', '30000000-0000-0000-0000-000000450a01', 'xuong450', 'Xưởng 450'),
  ('10000000-0000-0000-0000-000000450c03', '30000000-0000-0000-0000-000000450a01', 'lapa450', 'Lắp A 450'),
  ('10000000-0000-0000-0000-000000450c04', '30000000-0000-0000-0000-000000450a01', 'lapb450', 'Lắp B 450');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000450c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000450c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000450c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000450c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000450a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004500' || x)::uuid, '30000000-0000-0000-0000-000000450a01', ('00000000-0000-0000-0000-0000004500' || x)::uuid, 'NV 450-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000450001', '10000000-0000-0000-0000-000000450c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000450002', '10000000-0000-0000-0000-000000450c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000450003', '10000000-0000-0000-0000-000000450c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000450004', '10000000-0000-0000-0000-000000450c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000450005', '10000000-0000-0000-0000-000000450c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000450006', '10000000-0000-0000-0000-000000450c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000450a01', '20000000-0000-0000-0000-000000450001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000450c01'), ('xuong', '10000000-0000-0000-0000-000000450c02'),
  ('lapa', '10000000-0000-0000-0000-000000450c03'), ('lapb', '10000000-0000-0000-0000-000000450c04'),
  ('qd', '20000000-0000-0000-0000-000000450003'), ('dp', '20000000-0000-0000-0000-000000450004'), ('dp2', '20000000-0000-0000-0000-000000450005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000450a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000450b01', '30000000-0000-0000-0000-000000450a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 450',
   '20000000-0000-0000-0000-000000450002', '20000000-0000-0000-0000-000000450002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000450b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000450002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set han_chot = pg_temp.ngay(10) where id = pg_temp.v('sx');
update public.ban_ghi set han_chot = pg_temp.ngay(14) where id = pg_temp.v('ld');

-- Sale gửi đề nghị đổi hạn thẻ Sản xuất; xưởng gửi đề nghị dời ngày lắp (ban_ghi_id = deal, the_gui = thẻ SX)
select pg_temp.la('00000000-0000-0000-0000-000000450002');
do $$ begin insert into t values ('dn1', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(12), 'Khách đổi màu cánh', 'khach')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000450003');
do $$ begin insert into t values ('dn2', public.gui_de_nghi_doi_han(pg_temp.v('sx'), pg_temp.ngay(25), 'Thiếu ván nhập', 'noi_bo')); end $$;
reset role;
insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_ngay_han) values (pg_temp.v('sx'), 'Đổi màu 450', false, 3);
insert into t select 'ps', id from public.ban_ghi_phat_sinh where loai_ten = 'Đổi màu 450';

-- Sale: thấy cả hai (dn1 mình gửi, dn2 trên deal mình xem); thấy phát sinh xưởng chỉ khi xem đủ thẻ xưởng
select pg_temp.la('00000000-0000-0000-0000-000000450002');
do $$ declare x jsonb := public.dieu_khien_du_an(pg_temp.v('deal')); begin
  assert jsonb_array_length(x -> 'de_nghi') = 2, 'Sale thấy 2 đề nghị chờ';
  assert (select (e ->> 'cua_toi')::boolean from jsonb_array_elements(x -> 'de_nghi') e where (e ->> 'id')::uuid = pg_temp.v('dn1')), 'dn1 là của Sale';
  assert (select e ->> 'ben_tre' from jsonb_array_elements(x -> 'de_nghi') e where (e ->> 'id')::uuid = pg_temp.v('dn2')) = 'noi_bo', 'dn2 có bên gây trễ';
  assert (x -> 'ps_han' ? pg_temp.v('ps')::text) = public.co_quyen_ban_ghi(pg_temp.v('sx'), 'xem'), 'ps_han theo quyền xem thẻ SX';
end $$;

-- quản đốc xưởng: thấy dn1 (thẻ mình) + dn2 (mình gửi) + phát sinh 3 ngày
select pg_temp.la('00000000-0000-0000-0000-000000450003');
do $$ declare x jsonb := public.dieu_khien_du_an(pg_temp.v('deal')); begin
  assert jsonb_array_length(x -> 'de_nghi') = 2, 'xưởng thấy 2 đề nghị';
  assert (x -> 'ps_han' ->> pg_temp.v('ps')::text)::int = 3, 'xưởng thấy phát sinh ảnh hưởng 3 ngày';
end $$;

-- đội lắp A (trong chuỗi, chỉ xem thẻ lắp): không thấy đề nghị trên thẻ xưởng / deal, không thấy phát sinh xưởng
select pg_temp.la('00000000-0000-0000-0000-000000450004');
do $$ declare x jsonb := public.dieu_khien_du_an(pg_temp.v('deal')); begin
  assert jsonb_array_length(x -> 'de_nghi') = 0, 'đội lắp A không thấy đề nghị của xưởng / Sale';
  assert x -> 'ps_han' = '{}'::jsonb, 'đội lắp A không thấy phát sinh xưởng';
end $$;

-- đội lắp B (ngoài chuỗi): lỗi quyền như chi_tiet_du_an
select pg_temp.la('00000000-0000-0000-0000-000000450005');
do $$ begin
  assert pg_temp.loi(format('select public.dieu_khien_du_an(%L)', pg_temp.v('deal'))) = 'Không có quyền xem dự án này', 'người ngoài chuỗi bị chặn';
end $$;
reset role;

rollback;
