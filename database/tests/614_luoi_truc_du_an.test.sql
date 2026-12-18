-- Kiểm 614: luoi_truc_du_an — chặng của cột deal theo luật "cột có cờ gần nhất phía trước"; việc CRM xếp chặng theo ma_chuan;
--   việc Kế toán vào luồng tiền; việc / vật tư của thẻ Sản xuất mình chỉ xem tóm tắt KHÔNG trả; người ngoài bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005830' || x)::uuid, 'u583' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000583a01', 'h-602', 'H583');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000583c01', '30000000-0000-0000-0000-000000583a01', 'ban583', 'Bán 602'),
  ('10000000-0000-0000-0000-000000583c02', '30000000-0000-0000-0000-000000583a01', 'xuong583', 'Xưởng 602');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000583c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000583c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000583a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005830' || x)::uuid, '30000000-0000-0000-0000-000000583a01', ('00000000-0000-0000-0000-0000005830' || x)::uuid, 'NV 602-' || x, '2024-01-01'
from unnest(array['01','02']) x;
-- 01 SALE (phụ trách deal) · 02 NGOÀI (cùng công ty bán, không phụ trách)
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000583001', '10000000-0000-0000-0000-000000583c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000583002', '10000000-0000-0000-0000-000000583c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000583a01' and ma in ('crm', 'san_xuat');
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
update public.module_buoc set ma_chuan = 'l1_583', chang_truc = 'coc' where id = pg_temp.v('l1');
update public.module_buoc set ma_chuan = 'l2_583', chang_truc = null where id = pg_temp.v('l2');
update public.module_buoc set ma_chuan = 'd1_583', chang_truc = 'hop_dong' where id = pg_temp.v('d1');

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id) values
  ('50000000-0000-0000-0000-000000583b01', '30000000-0000-0000-0000-000000583a01', '10000000-0000-0000-0000-000000583c01', pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 602', '20000000-0000-0000-0000-000000583001'),
  ('50000000-0000-0000-0000-000000583b02', '30000000-0000-0000-0000-000000583a01', '10000000-0000-0000-0000-000000583c02', pg_temp.v('san_xuat'), pg_temp.v('sx1'), 1, 'SX 602', null);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  ('50000000-0000-0000-0000-000000583b01', '50000000-0000-0000-0000-000000583b02', 'tay:san_xuat', null, 'tom_tat');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, ma_chuan, ps_nguon, ps_khoi, ps_vai) values
  ('60000000-0000-0000-0000-000000583e01', '50000000-0000-0000-0000-000000583b01', 'Việc cột l2', 'l2_583', null, null, null),
  ('60000000-0000-0000-0000-000000583e02', '50000000-0000-0000-0000-000000583b01', 'Việc cột deal', 'd1_583', null, null, null),
  ('60000000-0000-0000-0000-000000583e03', '50000000-0000-0000-0000-000000583b01', 'Thu tiền phát sinh', null, 'khach', 'crm', 'ke_toan'),
  ('60000000-0000-0000-0000-000000583e04', '50000000-0000-0000-0000-000000583b02', 'Gia công SX', null, null, null, null);
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong, trang_thai) values
  ('30000000-0000-0000-0000-000000583a01', '10000000-0000-0000-0000-000000583c01', '50000000-0000-0000-0000-000000583b01', 'Bản lề mua sớm', 4, 'da_dat'),
  ('30000000-0000-0000-0000-000000583a01', '10000000-0000-0000-0000-000000583c01', '50000000-0000-0000-0000-000000583b01', 'Đã huỷ', 1, 'huy'),
  ('30000000-0000-0000-0000-000000583a01', '10000000-0000-0000-0000-000000583c02', '50000000-0000-0000-0000-000000583b02', 'Ván MDF của xưởng', 2, 'cho_mua');

select pg_temp.la('00000000-0000-0000-0000-000000583001');
do $$ declare v jsonb; begin
  v := public.luoi_truc_du_an('50000000-0000-0000-0000-000000583b01');
  assert v ->> 'chang_deal' = 'hop_dong', 'deal ở cột có cờ Hợp đồng — ra ' || v::text;
  assert v -> 'viec' -> '60000000-0000-0000-0000-000000583e01' = '{"chang":"coc","luong":"hua"}', 'cột không cờ thuộc chặng cột có cờ phía trước (Cọc) — ra ' || v::text;
  assert v -> 'viec' -> '60000000-0000-0000-0000-000000583e02' = '{"chang":"hop_dong","luong":"hua"}', 'việc cột deal: Hợp đồng — ra ' || v::text;
  assert v -> 'viec' -> '60000000-0000-0000-0000-000000583e03' ->> 'luong' = 'tien', 'việc giao Kế toán vào luồng tiền — ra ' || v::text;
  assert not (v -> 'viec') ? '60000000-0000-0000-0000-000000583e04', 'việc của thẻ SX chỉ xem tóm tắt không trả — ra ' || v::text;
  assert jsonb_array_length(v -> 'vat_tu') = 1 and v -> 'vat_tu' -> 0 ->> 'ten' = 'Bản lề mua sớm' and v -> 'vat_tu' -> 0 ->> 'chang' = 'chot_ban_ve',
    'chỉ vật tư mua sớm trên deal (bỏ huỷ, bỏ vật tư thẻ SX không xem đủ) — ra ' || v::text;
  assert v::text not like '%Ván MDF%', 'không lộ vật tư của xưởng';
end $$;
-- cột trước mọi cột có cờ → chặng null
reset role;
update public.module_buoc set chang_truc = null where id = pg_temp.v('l1');
select pg_temp.la('00000000-0000-0000-0000-000000583001');
do $$ declare v jsonb; begin
  v := public.luoi_truc_du_an('50000000-0000-0000-0000-000000583b01');
  assert v -> 'viec' -> '60000000-0000-0000-0000-000000583e01' ->> 'chang' is null, 'không có cột có cờ phía trước → null — ra ' || v::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000583002');
do $$ begin
  assert pg_temp.loi('select public.luoi_truc_du_an(''50000000-0000-0000-0000-000000583b01'')') like 'Không có quyền xem dự án%', 'người ngoài bị chặn';
end $$;

rollback;
