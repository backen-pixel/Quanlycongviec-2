-- Kiểm 266: ds_du_an — chỉ deal có thẻ liên kết (deal rời không hiện), thẻ xưởng ở công ty khác kèm tóm tắt (sale không mở được, QT mở được),
--   phát sinh mở đếm theo thẻ mình xem được, đang chạy / trễ, deal huỷ ẩn, QĐ xưởng và HST khác không thấy. QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 QT (quản trị HST) · 02 SALE (nhân viên công ty bán) · 03 QĐ (quản đốc xưởng) · 05 NGOÀI (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002660' || x)::uuid, 'u266' || x || '@t.local' from unnest(array['01','02','03','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000266a01', 'h-266', 'H266'), ('30000000-0000-0000-0000-000000266a02', 'h-266b', 'H266B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000266c01', '30000000-0000-0000-0000-000000266a01', 'ban266', 'Bán 266'),
  ('10000000-0000-0000-0000-000000266c02', '30000000-0000-0000-0000-000000266a01', 'xuong266', 'Xưởng 266'),
  ('10000000-0000-0000-0000-000000266c09', '30000000-0000-0000-0000-000000266a02', 'ct266x', 'HST khác 266');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000266c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000266a01'::uuid),
  ('10000000-0000-0000-0000-000000266c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000266a01'::uuid),
  ('10000000-0000-0000-0000-000000266c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000266a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002660' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000266a02' else '30000000-0000-0000-0000-000000266a01' end::uuid,
       ('00000000-0000-0000-0000-0000002660' || x)::uuid, 'NV 266-' || x, '2024-01-01'
from unnest(array['01','02','03','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000266001', '10000000-0000-0000-0000-000000266c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000266002', '10000000-0000-0000-0000-000000266c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000266003', '10000000-0000-0000-0000-000000266c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000266005', '10000000-0000-0000-0000-000000266c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000266a01', '20000000-0000-0000-0000-000000266001'), ('30000000-0000-0000-0000-000000266a02', '20000000-0000-0000-0000-000000266005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000266c01'), ('xuong', '10000000-0000-0000-0000-000000266c02'),
  ('qt', '20000000-0000-0000-0000-000000266001'), ('sale', '20000000-0000-0000-0000-000000266002'), ('qd', '20000000-0000-0000-0000-000000266003');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000266a01' and ma in ('crm', 'san_xuat');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_huy', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
  ('40000000-0000-0000-0000-000000266d01', '30000000-0000-0000-0000-000000266a01', pg_temp.v('ban'), 'khach', 'Chị Lan 266', '0903266266');

-- b01 deal (SALE) → b02 thẻ SX ở xưởng (trễ hạn) · b03 deal rời · b04 deal huỷ có thẻ SX b05
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ngay_lap, han_chot) values
  ('50000000-0000-0000-0000-000000266b01', '30000000-0000-0000-0000-000000266a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Lan', pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000266d01', current_date + 10, null),
  ('50000000-0000-0000-0000-000000266b02', '30000000-0000-0000-0000-000000266a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'Lệnh SX chị Lan', pg_temp.v('qd'), pg_temp.v('qt'), null, current_date + 10, current_date - 2),
  ('50000000-0000-0000-0000-000000266b03', '30000000-0000-0000-0000-000000266a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal rời', pg_temp.v('qt'), pg_temp.v('qt'), null, null, null),
  ('50000000-0000-0000-0000-000000266b04', '30000000-0000-0000-0000-000000266a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_huy'), 3, 'Deal huỷ', pg_temp.v('qt'), pg_temp.v('qt'), null, null, null),
  ('50000000-0000-0000-0000-000000266b05', '30000000-0000-0000-0000-000000266a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 2, 'Lệnh SX huỷ', pg_temp.v('qd'), pg_temp.v('qt'), null, null, null);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  ('50000000-0000-0000-0000-000000266b01', '50000000-0000-0000-0000-000000266b02', 'tay:san_xuat', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000266b04', '50000000-0000-0000-0000-000000266b05', 'tay:san_xuat', null, 'tom_tat');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, tao_boi) values
  ('60000000-0000-0000-0000-000000266001', '50000000-0000-0000-0000-000000266b01', 'PS deal', pg_temp.v('sale'), current_date, 'khach', 'crm', pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000266002', '50000000-0000-0000-0000-000000266b02', 'PS xưởng', pg_temp.v('qd'), current_date + 1, 'khach', 'san_xuat', pg_temp.v('qt'));

do $$ begin
  assert pg_temp.v('d_huy') is not null and pg_temp.v('sx_dau') is not null, 'đủ dữ liệu mẫu';
  assert not has_function_privilege('anon', 'public.ds_du_an(uuid)', 'execute'), 'anon không gọi được';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.ds_du_an(uuid)'::regprocedure), 'security definer + search_path rỗng';
end $$;

-- QT: một dự án (deal rời không có thẻ liên kết, deal huỷ ẩn); thẻ SX mở được, trễ, phát sinh mở = 2
select pg_temp.la('00000000-0000-0000-0000-000000266001');
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); p jsonb; begin
  assert jsonb_array_length(d) = 1, 'một dự án: ' || d::text;
  p := d -> 0;
  assert p ->> 'tieu_de' = 'Tủ bếp chị Lan' and p ->> 'khach' = 'Chị Lan 266' and p ->> 'ngay_lap' = (current_date + 10)::text, 'deal gốc: ' || p::text;
  assert (p ->> 'dang_chay')::boolean and (p ->> 'tre')::boolean and (p ->> 'phat_sinh_mo')::int = 2, 'đang chạy, trễ, 2 phát sinh mở: ' || p::text;
  assert jsonb_array_length(p -> 'the') = 1 and p -> 'the' -> 0 ->> 'module_ma' = 'san_xuat' and p -> 'the' -> 0 ->> 'cong_ty' = 'Xưởng 266'
     and (p -> 'the' -> 0 ->> 'mo_duoc')::boolean and (p -> 'the' -> 0 ->> 'qua_han')::boolean and not (p -> 'the' -> 0 ->> 'da_tiep_nhan')::boolean, 'thẻ SX: ' || p::text;
  assert p -> 'the' -> 0 -> 'gia_tri' is null and p -> 'gia_tri' is null, 'không tiền';
end $$;

-- SALE: thấy dự án của mình, thẻ xưởng chỉ tóm tắt (không mở), phát sinh mở chỉ đếm trên deal
select pg_temp.la('00000000-0000-0000-0000-000000266002');
do $$ declare d jsonb := public.ds_du_an(pg_temp.v('ban')); p jsonb; begin
  assert jsonb_array_length(d) = 1, 'sale thấy dự án mình phụ trách: ' || d::text;
  p := d -> 0;
  assert not (p -> 'the' -> 0 ->> 'mo_duoc')::boolean and p -> 'the' -> 0 ->> 'buoc' is not null, 'thẻ xưởng tóm tắt: ' || p::text;
  assert (p ->> 'phat_sinh_mo')::int = 1, 'chỉ đếm phát sinh trên thẻ mình xem được: ' || p::text;
end $$;

-- QĐ xưởng gọi theo công ty bán: không thấy deal → rỗng; HST khác rỗng
select pg_temp.la('00000000-0000-0000-0000-000000266003');
do $$ begin assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0, 'QĐ không thấy deal công ty bán'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000266005');
do $$ begin assert jsonb_array_length(public.ds_du_an(pg_temp.v('ban'))) = 0, 'HST khác không thấy'; end $$;
reset role;

rollback;
