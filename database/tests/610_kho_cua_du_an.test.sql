-- Kiểm 610: kho_cua_du_an — nhận vào kho (đơn mua gắn yêu cầu của thẻ) và xuất kho cho thẻ, theo quyền xem từng thẻ; không giá;
--   người xưởng công ty khác chỉ thấy thẻ SX của mình (test chéo công ty). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006100' || x)::uuid, 'u610' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000610a01', 'h-610', 'H610');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000610c01', '30000000-0000-0000-0000-000000610a01', 'ban610', 'Bán 610'),
  ('10000000-0000-0000-0000-000000610c02', '30000000-0000-0000-0000-000000610a01', 'xuong610', 'Xưởng 610');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000610c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000610c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000610a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006100' || x)::uuid, '30000000-0000-0000-0000-000000610a01', ('00000000-0000-0000-0000-0000006100' || x)::uuid, 'NV 610-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
-- 01 SALE (phụ trách deal) · 02 NGOÀI (cùng công ty bán, không phụ trách)
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000610001', '10000000-0000-0000-0000-000000610c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000610002', '10000000-0000-0000-0000-000000610c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000610003', '10000000-0000-0000-0000-000000610c02', 'nhan_vien', '2024-01-01');   -- 03 XƯỞNG: phụ trách thẻ SX

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000610a01' and ma in ('crm', 'san_xuat');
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
update public.module_buoc set ma_chuan = 'l1_610', chang_truc = 'coc' where id = pg_temp.v('l1');
update public.module_buoc set ma_chuan = 'l2_610', chang_truc = null where id = pg_temp.v('l2');
update public.module_buoc set ma_chuan = 'd1_610', chang_truc = 'hop_dong' where id = pg_temp.v('d1');

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id) values
  ('50000000-0000-0000-0000-000000610b01', '30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 610', '20000000-0000-0000-0000-000000610001'),
  ('50000000-0000-0000-0000-000000610b02', '30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c02', pg_temp.v('san_xuat'), pg_temp.v('sx1'), 1, 'SX 610', null);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  ('50000000-0000-0000-0000-000000610b01', '50000000-0000-0000-0000-000000610b02', 'tay:san_xuat', null, 'tom_tat');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, ma_chuan, ps_nguon, ps_khoi, ps_vai) values
  ('60000000-0000-0000-0000-000000610e01', '50000000-0000-0000-0000-000000610b01', 'Việc cột l2', 'l2_610', null, null, null),
  ('60000000-0000-0000-0000-000000610e02', '50000000-0000-0000-0000-000000610b01', 'Việc cột deal', 'd1_610', null, null, null),
  ('60000000-0000-0000-0000-000000610e03', '50000000-0000-0000-0000-000000610b01', 'Thu tiền phát sinh', null, 'khach', 'crm', 'ke_toan'),
  ('60000000-0000-0000-0000-000000610e04', '50000000-0000-0000-0000-000000610b02', 'Gia công SX', null, null, null, null);

update public.ban_ghi set phu_trach_id = '20000000-0000-0000-0000-000000610003' where id = '50000000-0000-0000-0000-000000610b02';
insert into public.hang_hoa (id, he_sinh_thai_id, ma, ten, don_vi) values
  ('80000000-0000-0000-0000-000000610f01', '30000000-0000-0000-0000-000000610a01', 'BL610', 'Bản lề 610', 'cái'),
  ('80000000-0000-0000-0000-000000610f02', '30000000-0000-0000-0000-000000610a01', 'MDF610', 'Ván MDF 610', 'tấm');
insert into public.kho (id, he_sinh_thai_id, cong_ty_id, ten) values ('81000000-0000-0000-0000-000000610f01', '30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', 'Kho chính 610');
insert into public.yeu_cau_vat_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, so_luong, trang_thai) values
  ('70000000-0000-0000-0000-000000610f01', '30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '50000000-0000-0000-0000-000000610b01', '80000000-0000-0000-0000-000000610f01', 'Bản lề mua sớm', 10, 'da_ve'),
  ('70000000-0000-0000-0000-000000610f02', '30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '50000000-0000-0000-0000-000000610b02', '80000000-0000-0000-0000-000000610f02', 'Ván của xưởng', 4, 'da_ve');
insert into public.don_mua (id, he_sinh_thai_id, cong_ty_id, so, trang_thai, kho_id) values
  ('71000000-0000-0000-0000-000000610f01', '30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', 1, 'da_ve', '81000000-0000-0000-0000-000000610f01');
insert into public.don_mua_dong (id, don_mua_id, thu_tu, hang_hoa_id, ten, so_luong, da_nhan, yeu_cau_id, don_gia) values
  ('72000000-0000-0000-0000-000000610f01', '71000000-0000-0000-0000-000000610f01', 1, '80000000-0000-0000-0000-000000610f01', 'Bản lề', 10, 10, '70000000-0000-0000-0000-000000610f01', 55000),
  ('72000000-0000-0000-0000-000000610f02', '71000000-0000-0000-0000-000000610f01', 2, '80000000-0000-0000-0000-000000610f02', 'Ván', 4, 4, '70000000-0000-0000-0000-000000610f02', 77000);
insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, ban_ghi_id, don_mua_dong_id) values
  ('30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '81000000-0000-0000-0000-000000610f01', '80000000-0000-0000-0000-000000610f01', 'nhap', 10, 55000, null, '72000000-0000-0000-0000-000000610f01'),
  ('30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '81000000-0000-0000-0000-000000610f01', '80000000-0000-0000-0000-000000610f01', 'xuat', 6, 55000, '50000000-0000-0000-0000-000000610b01', null),
  ('30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '81000000-0000-0000-0000-000000610f01', '80000000-0000-0000-0000-000000610f02', 'nhap', 4, 77000, null, '72000000-0000-0000-0000-000000610f02'),
  ('30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '81000000-0000-0000-0000-000000610f01', '80000000-0000-0000-0000-000000610f02', 'xuat', 3, 77000, '50000000-0000-0000-0000-000000610b02', null),
  ('30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '81000000-0000-0000-0000-000000610f01', '80000000-0000-0000-0000-000000610f01', 'xuat', 1, 55000, null, null),     -- xuất không gắn thẻ: không tính
  ('30000000-0000-0000-0000-000000610a01', '10000000-0000-0000-0000-000000610c01', '81000000-0000-0000-0000-000000610f01', '80000000-0000-0000-0000-000000610f01', 'dieu_chinh', -2, 55000, null, null);

-- Sale giữ deal: thấy nhận / xuất của deal; KHÔNG thấy sổ kho của thẻ SX (chỉ xem tóm tắt, công ty xưởng); không có giá
select pg_temp.la('00000000-0000-0000-0000-000000610001');
do $$ declare v jsonb := public.kho_cua_du_an('50000000-0000-0000-0000-000000610b01'); begin
  assert jsonb_array_length(v) = 1, 'Sale chỉ thấy một dòng (bản lề của deal) — ra ' || v::text;
  assert v -> 0 ->> 'hang' = 'Bản lề 610' and (v -> 0 ->> 'nhap')::numeric = 10 and (v -> 0 ->> 'xuat')::numeric = 6, 'nhận 10, xuất 6 (không tính xuất không gắn thẻ, điều chỉnh) — ra ' || v::text;
  assert v -> 0 ->> 'kho' = 'Kho chính 610' and v -> 0 ->> 'the' = '50000000-0000-0000-0000-000000610b01', 'có tên kho và thẻ — ra ' || v::text;
  assert v::text !~ '55000|77000' and v::text not like '%don_gia%', 'không trả giá';
  assert v::text not like '%Ván MDF 610%', 'không lộ sổ kho của thẻ SX mình không xem đủ';
end $$;
-- CHÉO CÔNG TY: người xưởng (phụ trách thẻ SX) thấy sổ kho thẻ SX, KHÔNG thấy của deal (công ty bán)
select pg_temp.la('00000000-0000-0000-0000-000000610003');
do $$ declare v jsonb := public.kho_cua_du_an('50000000-0000-0000-0000-000000610b01'); begin
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'hang' = 'Ván MDF 610', 'xưởng chỉ thấy ván của thẻ SX — ra ' || v::text;
  assert (v -> 0 ->> 'nhap')::numeric = 4 and (v -> 0 ->> 'xuat')::numeric = 3, 'nhận 4, xuất 3 — ra ' || v::text;
  assert v::text not like '%Bản lề 610%', 'không thấy sổ kho của deal công ty bán';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000610002');   -- cùng công ty bán, không phụ trách: không xem được dự án
do $$ begin assert pg_temp.loi(format('select public.kho_cua_du_an(%L)', '50000000-0000-0000-0000-000000610b01')) like 'Không có quyền xem dự án%', 'người ngoài bị chặn'; end $$;
rollback;
