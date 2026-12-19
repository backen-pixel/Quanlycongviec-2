-- Kiểm 621: vật tư trên luoi_truc_du_an có ve_ngay (ngày hẹn giao của đơn mua không huỷ) và can_ngay / can_theo
--   (ngày cần trên yêu cầu → ngày xưởng xong → ngày lắp). Vật tư thẻ chỉ xem tóm tắt vẫn không trả. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006090' || x)::uuid, 'u609' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000609a01', 'h-609', 'H609');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000609c01', '30000000-0000-0000-0000-000000609a01', 'ban609', 'Bán 609'),
  ('10000000-0000-0000-0000-000000609c02', '30000000-0000-0000-0000-000000609a01', 'xuong609', 'Xưởng 609');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000609c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000609c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000609a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006090' || x)::uuid, '30000000-0000-0000-0000-000000609a01', ('00000000-0000-0000-0000-0000006090' || x)::uuid, 'NV 609-' || x, '2024-01-01'
from unnest(array['01','02']) x;
-- 01 SALE (phụ trách deal) · 02 NGOÀI (cùng công ty bán, không phụ trách)
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000609001', '10000000-0000-0000-0000-000000609c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000609002', '10000000-0000-0000-0000-000000609c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000609a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
-- ba cột thường của pipeline theo thu_tu: l1 (cờ Cọc) → l2 (không cờ) → d1 (cột deal, cờ Hợp đồng)
insert into t select 'l' || row_number() over (order by thu_tu), id from (select id, thu_tu from public.module_buoc
  where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 2) x;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx1', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
do $$ begin
  assert (select count(*) from t where k in ('l1', 'l2', 'd1', 'sx1')) = 4, 'thiếu cột mẫu — có: ' || (select string_agg(k, ',') from t);
  assert (select l1.thu_tu < l2.thu_tu and l2.thu_tu < d1.thu_tu from public.module_buoc l1, public.module_buoc l2, public.module_buoc d1
          where l1.id = pg_temp.v('l1') and l2.id = pg_temp.v('l2') and d1.id = pg_temp.v('d1')), 'thứ tự cột mẫu không như giả định';
end $$;
update public.module_buoc set ma_chuan = 'l1_609', chang_truc = 'coc' where id = pg_temp.v('l1');
update public.module_buoc set ma_chuan = 'l2_609', chang_truc = null where id = pg_temp.v('l2');
update public.module_buoc set ma_chuan = 'd1_609', chang_truc = 'hop_dong' where id = pg_temp.v('d1');

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id) values
  ('50000000-0000-0000-0000-000000609b01', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c01', pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 609', '20000000-0000-0000-0000-000000609001'),
  ('50000000-0000-0000-0000-000000609b02', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c02', pg_temp.v('san_xuat'), pg_temp.v('sx1'), 1, 'SX 609', null);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  ('50000000-0000-0000-0000-000000609b01', '50000000-0000-0000-0000-000000609b02', 'tay:san_xuat', null, 'tom_tat');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, ma_chuan, ps_nguon, ps_khoi, ps_vai) values
  ('60000000-0000-0000-0000-000000609e01', '50000000-0000-0000-0000-000000609b01', 'Việc cột l2', 'l2_609', null, null, null),
  ('60000000-0000-0000-0000-000000609e02', '50000000-0000-0000-0000-000000609b01', 'Việc cột deal', 'd1_609', null, null, null),
  ('60000000-0000-0000-0000-000000609e03', '50000000-0000-0000-0000-000000609b01', 'Thu tiền phát sinh', null, 'khach', 'crm', 'ke_toan'),
  ('60000000-0000-0000-0000-000000609e04', '50000000-0000-0000-0000-000000609b02', 'Gia công SX', null, null, null, null);
update public.ban_ghi set ngay_lap = date '2027-03-20' where id = '50000000-0000-0000-0000-000000609b01';
insert into public.yeu_cau_vat_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong, trang_thai, can_ngay) values
  ('70000000-0000-0000-0000-000000609f01', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c01', '50000000-0000-0000-0000-000000609b01', 'Có ngày cần', 4, 'da_dat', date '2027-03-01'),
  ('70000000-0000-0000-0000-000000609f02', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c01', '50000000-0000-0000-0000-000000609b01', 'Không ngày cần', 2, 'cho_mua', null),
  ('70000000-0000-0000-0000-000000609f03', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c02', '50000000-0000-0000-0000-000000609b02', 'Ván của xưởng', 2, 'da_dat', null);
insert into public.don_mua (id, he_sinh_thai_id, cong_ty_id, so, trang_thai, ngay_hen_giao) values
  ('71000000-0000-0000-0000-000000609f01', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c01', 1, 'ncc_xac_nhan', date '2027-03-05'),
  ('71000000-0000-0000-0000-000000609f02', '30000000-0000-0000-0000-000000609a01', '10000000-0000-0000-0000-000000609c01', 2, 'huy', date '2027-04-30');
insert into public.don_mua_dong (don_mua_id, thu_tu, ten, so_luong, yeu_cau_id) values
  ('71000000-0000-0000-0000-000000609f01', 1, 'Có ngày cần', 4, '70000000-0000-0000-0000-000000609f01'),
  ('71000000-0000-0000-0000-000000609f02', 1, 'Không ngày cần', 2, '70000000-0000-0000-0000-000000609f02');

select pg_temp.la('00000000-0000-0000-0000-000000609001');
do $$ declare v jsonb; a jsonb; b jsonb; begin
  v := public.luoi_truc_du_an('50000000-0000-0000-0000-000000609b01');
  assert jsonb_array_length(v -> 'vat_tu') = 2, 'chỉ hai vật tư của deal — ra ' || v::text;
  select e into a from jsonb_array_elements(v -> 'vat_tu') e where e ->> 'id' = '70000000-0000-0000-0000-000000609f01';
  select e into b from jsonb_array_elements(v -> 'vat_tu') e where e ->> 'id' = '70000000-0000-0000-0000-000000609f02';
  assert a ->> 've_ngay' = '2027-03-05' and a ->> 'can_ngay' = '2027-03-01' and a ->> 'can_theo' = 'yeu_cau', 'ngày về của đơn mua + ngày cần trên yêu cầu — ra ' || a::text;
  assert b -> 've_ngay' = 'null'::jsonb, 'đơn mua đã huỷ không tính ngày về — ra ' || b::text;
  assert b ->> 'can_ngay' = '2027-03-20' and b ->> 'can_theo' = 'ngay_lap', 'không ngày cần, thẻ deal không có ngày xưởng xong → ngày lắp — ra ' || b::text;
  assert v::text not like '%Ván của xưởng%', 'không lộ vật tư thẻ SX chỉ xem tóm tắt';
end $$;
reset role;
update public.ban_ghi set ngay_xong_kh = date '2027-03-10' where id = '50000000-0000-0000-0000-000000609b01';
select pg_temp.la('00000000-0000-0000-0000-000000609001');
do $$ declare b jsonb; begin
  select e into b from jsonb_array_elements(public.luoi_truc_du_an('50000000-0000-0000-0000-000000609b01') -> 'vat_tu') e
  where e ->> 'id' = '70000000-0000-0000-0000-000000609f02';
  assert b ->> 'can_ngay' = '2027-03-10' and b ->> 'can_theo' = 'xuong_xong', 'có ngày xưởng xong thì ưu tiên hơn ngày lắp — ra ' || b::text;
end $$;
rollback;
