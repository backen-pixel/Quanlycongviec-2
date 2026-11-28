-- Kiểm 278: Sale (không xem được thẻ xưởng / lắp đặt công ty khác) vẫn thấy SỐ ĐẾM lịch lắp / lấy hàng theo ngày; thẻ đã xong / đã xoá không đếm;
--   người không có quyền Bàn giao trên deal bị chặn; khoảng ngày quá dài bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002780' || x)::uuid, 'u278' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000278a01', 'h-278', 'H278');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000278c01', '30000000-0000-0000-0000-000000278a01', 'ban278', 'Bán 278'),
  ('10000000-0000-0000-0000-000000278c02', '30000000-0000-0000-0000-000000278a01', 'xuong278', 'Xưởng 278'),
  ('10000000-0000-0000-0000-000000278c03', '30000000-0000-0000-0000-000000278a01', 'lap278', 'Lắp đặt 278');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000278c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000278c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000278c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000278a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002780' || x)::uuid, '30000000-0000-0000-0000-000000278a01', ('00000000-0000-0000-0000-0000002780' || x)::uuid, 'NV 278-' || x, '2024-01-01'
from unnest(array['01','02']) x;
-- 01 SALE (phụ trách deal) · 02 NGOÀI (cùng công ty bán, không phụ trách)
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000278001', '10000000-0000-0000-0000-000000278c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000278002', '10000000-0000-0000-0000-000000278c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000278a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = (select v from t where k = 'crm') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx1', id from public.module_buoc where module_id = (select v from t where k = 'san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld1', id from public.module_buoc where module_id = (select v from t where k = 'ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, ngay_lap, ngay_giao, ket_thuc_luc, da_xoa_luc) values
  ('50000000-0000-0000-0000-000000278b01', '30000000-0000-0000-0000-000000278a01', '10000000-0000-0000-0000-000000278c01', (select v from t where k = 'crm'), (select v from t where k = 'd1'), 1, 'Deal 278', '20000000-0000-0000-0000-000000278001', null, null, null, null),
  ('50000000-0000-0000-0000-000000278b02', '30000000-0000-0000-0000-000000278a01', '10000000-0000-0000-0000-000000278c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 1, 'SX A', null, '2027-12-10', null, null, null),
  ('50000000-0000-0000-0000-000000278b03', '30000000-0000-0000-0000-000000278a01', '10000000-0000-0000-0000-000000278c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 2, 'SX B', null, '2027-12-10', null, null, null),
  ('50000000-0000-0000-0000-000000278b04', '30000000-0000-0000-0000-000000278a01', '10000000-0000-0000-0000-000000278c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 3, 'SX xong', null, '2027-12-10', null, now(), null),
  ('50000000-0000-0000-0000-000000278b05', '30000000-0000-0000-0000-000000278a01', '10000000-0000-0000-0000-000000278c02', (select v from t where k = 'san_xuat'), (select v from t where k = 'sx1'), 4, 'SX xoá', null, '2027-12-10', null, null, now()),
  ('50000000-0000-0000-0000-000000278b06', '30000000-0000-0000-0000-000000278a01', '10000000-0000-0000-0000-000000278c03', (select v from t where k = 'ldvc'), (select v from t where k = 'ld1'), 1, 'LĐ A', null, '2027-12-10', '2027-12-08', null, null);

select pg_temp.la('00000000-0000-0000-0000-000000278001');
do $$ declare v jsonb; begin
  assert not public.co_quyen_ban_ghi('50000000-0000-0000-0000-000000278b02', 'xem'), 'Sale không xem thẻ xưởng';
  v := public.lich_ke_hoach('50000000-0000-0000-0000-000000278b01', '10000000-0000-0000-0000-000000278c02', '10000000-0000-0000-0000-000000278c03', '2027-12-01', '2027-12-31');
  assert v = '[{"ngay": "2027-12-08", "lap": 0, "giao": 1, "lap_ld": 0}, {"ngay": "2027-12-10", "lap": 2, "giao": 0, "lap_ld": 1}]'::jsonb, 'đếm: ' || v::text;
  assert not v::text like '%SX A%', 'chỉ số đếm, không tên';
  assert jsonb_array_length(public.lich_ke_hoach('50000000-0000-0000-0000-000000278b01', null, null, '2027-12-01', '2027-12-31')) = 0, 'chưa chọn xưởng / đơn vị: trống';
  assert pg_temp.loi('select public.lich_ke_hoach(''50000000-0000-0000-0000-000000278b01'', null, null, ''2027-01-01'', ''2027-06-01'')') like 'Khoảng ngày không hợp lệ%', 'khoảng quá dài';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000278002');
do $$ begin
  assert pg_temp.loi('select public.lich_ke_hoach(''50000000-0000-0000-0000-000000278b01'', null, null, ''2027-12-01'', ''2027-12-31'')') like 'Cần quyền "Bàn giao%', 'người không phụ trách deal bị chặn';
end $$;

rollback;
