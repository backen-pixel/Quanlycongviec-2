-- Kiểm 281: đèn ưu tiên khi bàn giao SX (cao/thap, mức sai bị chặn) + giờ lấy hàng ở kế hoạch lắp đặt (cột gio_giao, lịch hẹn có giờ). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (công ty bán) · 02 QĐ (xưởng) · 03 ĐP (điều phối VC, người mặc định lắp đặt) · 04 NGOÀI (nhân viên bán, không phụ trách deal)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002810' || x)::uuid, 'u281' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000281a01', 'h-281', 'H281');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000281c01', '30000000-0000-0000-0000-000000281a01', 'ban281', 'Bán 281'),
  ('10000000-0000-0000-0000-000000281c02', '30000000-0000-0000-0000-000000281a01', 'xuong281', 'Xưởng 281'),
  ('10000000-0000-0000-0000-000000281c03', '30000000-0000-0000-0000-000000281a01', 'lap281', 'Lắp đặt 281');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000281c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000281c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000281c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000281a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002810' || x)::uuid, '30000000-0000-0000-0000-000000281a01', ('00000000-0000-0000-0000-0000002810' || x)::uuid, 'NV 281-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000281001', '10000000-0000-0000-0000-000000281c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000281002', '10000000-0000-0000-0000-000000281c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000281003', '10000000-0000-0000-0000-000000281c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000281004', '10000000-0000-0000-0000-000000281c01', 'nhan_vien', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000281c01'), ('xuong', '10000000-0000-0000-0000-000000281c02'), ('lap', '10000000-0000-0000-0000-000000281c03'),
  ('sale', '20000000-0000-0000-0000-000000281001'), ('qd', '20000000-0000-0000-0000-000000281002'), ('dp', '20000000-0000-0000-0000-000000281003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000281a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
update public.module_buoc set tao_ldvc = true where id = pg_temp.v('sx_xong');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000281d01', '30000000-0000-0000-0000-000000281a01', pg_temp.v('ban'), 'khach', 'Anh Nam 281', '0903281281', '5 Hai Bà Trưng');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000281b01', '30000000-0000-0000-0000-000000281a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp anh Nam',
   pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000281d01');
insert into t values ('deal', '50000000-0000-0000-0000-000000281b01');

-- ── SALE: bàn giao SX có đèn Đỏ (cao); mức sai bị chặn; kế hoạch lắp có giờ lấy hàng → lịch hẹn Lấy hàng có giờ ──
select pg_temp.la('00000000-0000-0000-0000-000000281001');
do $$ declare v_sx uuid; v_ld uuid; begin
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', '2027-06-10', 'uu_tien', 'vang', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')))) = 'Mức ưu tiên không hợp lệ', 'mức sai';
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', '2027-06-10', 'uu_tien', 'cao', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  insert into t values ('sx', v_sx);
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), '{"ngay_giao": "2027-06-08", "gio_giao": "sáng"}'))
    = 'Giờ lấy hàng không hợp lệ', 'giờ sai';
  v_ld := public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lap'), '{"ngay_giao": "2027-06-08", "gio_giao": "08:00"}');
  insert into t values ('ld', v_ld);
end $$;
reset role;
do $$ declare e public.ban_ghi; begin
  assert (pg_temp.bg('sx')).uu_tien = 'cao', 'thẻ SX nhận đèn Đỏ';
  assert (pg_temp.bg('ld')).gio_giao = '08:00' and (pg_temp.bg('ld')).ngay_giao = '2027-06-08', 'thẻ LĐ có giờ lấy hàng';
  select x.* into e from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.dich_id
  where lk.nguon_id = pg_temp.v('deal') and lk.canh_id like 'tay:su_kien:%' and x.tieu_de like 'Lấy hàng — %';
  assert e.han_chot = '2027-06-08' and e.han_gio = '08:00', 'lịch hẹn Lấy hàng có giờ: ' || coalesce(e.han_gio::text, 'null');
  assert public.tom_tat_the(pg_temp.v('ld')) ->> 'gio_giao' = '08:00:00', 'tom_tat_the trả giờ lấy hàng';
end $$;
-- bàn giao không gửi đèn: thẻ SX theo ưu tiên deal (không đổi hành vi cũ) — kiểm ở 260/270 chạy lại

rollback;