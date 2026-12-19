-- Kiểm 510 #1 (docs/soat/tien.md): đi vòng qua cột HUỶ không qua mặt được cổng giao hàng. Fixture chép từ test 460 (đổi số 460 → 510).
--   Trước 510: Lắp đặt → Huỷ → cột sau cổng lọt khi deal chưa thu đủ đợt tới hạn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005100' || x)::uuid, 'u510' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000510a01', 'h-510', 'H510'), ('30000000-0000-0000-0000-000000510a02', 'h-510x', 'H510X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000510c01', '30000000-0000-0000-0000-000000510a01', 'ban510', 'Bán 510'),
  ('10000000-0000-0000-0000-000000510c02', '30000000-0000-0000-0000-000000510a01', 'xuong510', 'Xưởng 510'),
  ('10000000-0000-0000-0000-000000510c03', '30000000-0000-0000-0000-000000510a01', 'lap510', 'Lắp đặt 510'),
  ('10000000-0000-0000-0000-000000510c04', '30000000-0000-0000-0000-000000510a02', 'x510', 'X 510');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000510c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000510c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000510c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000510a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005100' || x)::uuid,
  case when x = '06' then '30000000-0000-0000-0000-000000510a02' else '30000000-0000-0000-0000-000000510a01' end::uuid,
  ('00000000-0000-0000-0000-0000005100' || x)::uuid, 'NV 510-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000510001', '10000000-0000-0000-0000-000000510c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000510002', '10000000-0000-0000-0000-000000510c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000510003', '10000000-0000-0000-0000-000000510c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000510004', '10000000-0000-0000-0000-000000510c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000510005', '10000000-0000-0000-0000-000000510c03', 'doi_lap', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000510006', '10000000-0000-0000-0000-000000510c04', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000510a01', '20000000-0000-0000-0000-000000510001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.tb(text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000510c01'), ('xuong', '10000000-0000-0000-0000-000000510c02'), ('lap', '10000000-0000-0000-0000-000000510c03'),
  ('sale', '20000000-0000-0000-0000-000000510002'), ('qd', '20000000-0000-0000-0000-000000510003'), ('dp', '20000000-0000-0000-0000-000000510004'),
  ('doi', '20000000-0000-0000-0000-000000510005'), ('x', '20000000-0000-0000-0000-000000510006');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000510a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000510b01', '30000000-0000-0000-0000-000000510a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Hoa',
   pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal', '50000000-0000-0000-0000-000000510b01');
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
select pg_temp.la('00000000-0000-0000-0000-000000510002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-03-20',
    'buoc_id', pg_temp.v('d_chot'), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'), 'ly_do_coc', 'Khách hẹn chuyển cọc')));   -- 490: cọc tới hạn chưa thu → lý do
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000510003');
do $$ begin
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', '2027-03-15', 'buoc_id', pg_temp.v('sx_xong'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000510004');
do $$ begin perform public.tiep_nhan_the(pg_temp.v('ld')); end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');

-- ── N1: thu đủ Cọc thì cổng vẫn chặn vì đợt "Trước giao" có hạn ≤ ngày giao (trước 510 thì cổng đã mở) ──
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien)
values ('60000000-0000-0000-0000-000000510e01', '30000000-0000-0000-0000-000000510a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 51001, 'thu_mot_phan', 10000000);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000510e01', 1000000, current_date);
do $$ begin
  assert public.thieu_thanh_toan(pg_temp.v('ld')) = 'đợt "Trước giao" (hạn 14/03/2027) chưa thu đủ', 'N1: ' || coalesce(public.thieu_thanh_toan(pg_temp.v('ld')), 'null');
  assert public.thieu_thanh_toan(pg_temp.v('deal')) is null, 'không có ngày giao → so với hôm nay như cũ';
end $$;

-- ── ĐP kéo Lắp đặt sang Huỷ (không kiểm), rồi từ Huỷ sang cột sau cổng → cổng chặn; từ Huỷ về cột trước cổng vẫn được ──
select pg_temp.la('00000000-0000-0000-0000-000000510004');
do $$ declare e text; begin
  assert pg_temp.v('ld_huy') is not null, 'có cột huỷ';
  e := pg_temp.loi(format('select public.chuyen_buoc(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_huy'), 'Khách hoãn lắp'));
  assert e is null and (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_huy'), 'sang huỷ: ' || coalesce(e, 'ok');
  e := pg_temp.loi(format('select public.chuyen_buoc(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_sau'), 'Mở lại thẻ lắp đặt'));
  assert e like 'Chưa qua cổng giao hàng "%": đợt "Trước giao"%', 'huỷ → sau cổng phải bị chặn: ' || coalesce(e, 'LỌT');
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_huy'), 'thẻ đứng yên ở huỷ';
  e := pg_temp.loi(format('select public.chuyen_buoc(%L, %L, %L)', pg_temp.v('ld'), pg_temp.v('ld_dau'), 'Mở lại thẻ lắp đặt'));
  assert e is null and (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_dau'), 'huỷ → cột trước cổng vẫn được: ' || coalesce(e, 'ok');
end $$;
reset role;
do $$ begin
  assert public.cong_tren_duong(pg_temp.v('ld_huy'), pg_temp.v('ld_sau')) is not null, 'từ huỷ ra sau cổng → có cổng trên đường';
  assert public.cong_tren_duong(pg_temp.v('ld_huy'), pg_temp.v('ld_dau')) is null, 'từ huỷ về trước cổng → không có cổng';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('ld_huy'), pg_temp.v('ld'))) is null, 'update thẳng sang huỷ';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('ld_sau'), pg_temp.v('ld'))) like 'Chưa qua cổng giao hàng%',
    'update thẳng huỷ → sau cổng cũng qua trigger';
  assert not has_function_privilege('authenticated', 'public.cong_tren_duong(uuid, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.cong_tren_duong(uuid, uuid)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
