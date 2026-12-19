-- Kiểm 613: don_ngay_ke_hoach — Sale thấy TÊN đơn trong ngày chỉ khi xem được deal gốc (đơn của mình), đơn khác chỉ là số 'khac';
--   thẻ đã xong / đã xoá không tính; người không có quyền Bàn giao trên deal bị chặn. Dữ liệu như 278 + deal thứ hai của Sale khác. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005820' || x)::uuid, 'u582' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000582a01', 'h-601', 'H582');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000582c01', '30000000-0000-0000-0000-000000582a01', 'ban582', 'Bán 601'),
  ('10000000-0000-0000-0000-000000582c02', '30000000-0000-0000-0000-000000582a01', 'xuong582', 'Xưởng 601'),
  ('10000000-0000-0000-0000-000000582c03', '30000000-0000-0000-0000-000000582a01', 'lap582', 'Lắp đặt 601');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000582c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000582c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000582c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000582a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005820' || x)::uuid, '30000000-0000-0000-0000-000000582a01', ('00000000-0000-0000-0000-0000005820' || x)::uuid, 'NV 601-' || x, '2024-01-01'
from unnest(array['01','02']) x;
-- 01 SALE (phụ trách deal) · 02 NGOÀI (cùng công ty bán, không phụ trách)
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000582001', '10000000-0000-0000-0000-000000582c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000582002', '10000000-0000-0000-0000-000000582c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000582a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = (select v from t where k = 'crm') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx1', id from public.module_buoc where module_id = (select v from t where k = 'san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld1', id from public.module_buoc where module_id = (select v from t where k = 'ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, ngay_lap, ngay_giao, ket_thuc_luc, da_xoa_luc) values
  ('50000000-0000-0000-0000-000000582b01', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c01', (select v from t where k = 'crm'), (select v from t where k = 'd1'), 1, 'Deal 601', '20000000-0000-0000-0000-000000582001', null, null, null, null),
  ('50000000-0000-0000-0000-000000582b02', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 1, 'SX A', null, '2027-12-10', null, null, null),
  ('50000000-0000-0000-0000-000000582b03', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 2, 'SX B', null, '2027-12-10', null, null, null),
  ('50000000-0000-0000-0000-000000582b04', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 3, 'SX xong', null, '2027-12-10', null, now(), null),
  ('50000000-0000-0000-0000-000000582b05', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 4, 'SX xoá', null, '2027-12-10', null, null, now()),
  ('50000000-0000-0000-0000-000000582b06', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c03', (select v from t where k = 'ldvc'), (select v from t where k = 'ld1'), 1, 'LĐ A', null, '2027-12-10', '2027-12-08', null, null);

-- deal thứ hai của NV 02 (Sale khác) + liên kết: deal 1 → SX A, deal 2 → SX B; SX xong / xoá / LĐ A không có deal gốc
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id) values
  ('50000000-0000-0000-0000-000000582b07', '30000000-0000-0000-0000-000000582a01', '10000000-0000-0000-0000-000000582c01', (select v from t where k = 'crm'), (select v from t where k = 'd1'), 2, 'Deal khác 601', '20000000-0000-0000-0000-000000582002');
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  ('50000000-0000-0000-0000-000000582b01', '50000000-0000-0000-0000-000000582b02', 'tay:san_xuat', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000582b07', '50000000-0000-0000-0000-000000582b03', 'tay:san_xuat', null, 'tom_tat');

select pg_temp.la('00000000-0000-0000-0000-000000582001');
do $$ declare v jsonb; begin
  v := public.don_ngay_ke_hoach('50000000-0000-0000-0000-000000582b01', '10000000-0000-0000-0000-000000582c02', '10000000-0000-0000-0000-000000582c03', '2027-12-10');
  assert jsonb_array_length(v -> 'don') = 1, 'chỉ một đơn có tên (đơn của mình) — ra ' || v::text;
  assert v -> 'don' -> 0 ->> 'deal' = 'Deal 601' and (v -> 'don' -> 0 ->> 'loai') = 'lap' and (v -> 'don' -> 0 ->> 'cua_deal_nay')::boolean, 'đơn của mình: tên, loại lắp — ra ' || v::text;
  assert (v ->> 'khac')::int = 2, 'SX B (deal Sale khác) + LĐ A (không deal gốc) chỉ là số; SX xong / xoá không tính — ra ' || v::text;
  assert v::text not like '%Deal khác 601%' and v::text not like '%SX B%', 'không lộ tên đơn của người khác';
  v := public.don_ngay_ke_hoach('50000000-0000-0000-0000-000000582b01', null, '10000000-0000-0000-0000-000000582c03', '2027-12-08');
  assert jsonb_array_length(v -> 'don') = 0 and (v ->> 'khac')::int = 1, 'ngày lấy hàng của LĐ A: 1 đơn khác — ra ' || v::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000582002');
do $$ begin
  assert pg_temp.loi('select public.don_ngay_ke_hoach(''50000000-0000-0000-0000-000000582b01'', null, null, ''2027-12-10'')') like 'Cần quyền "Bàn giao%', 'người không phụ trách deal bị chặn';
end $$;

rollback;
