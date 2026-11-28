-- Kiểm 265: ds_phat_sinh không module = mọi module của công ty + thẻ liên kết ở công ty khác (xưởng) nếu xem được;
--   có module = như 248; thẻ gốc chỉ lộ khi xem được; người công ty bán không có quyền xưởng không thấy việc xưởng;
--   quản đốc xưởng gọi theo công ty bán chỉ thấy việc xưởng, không lộ thẻ gốc; HST khác không thấy. QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 QT (quản trị HST) · 02 SALE (nhân viên công ty bán) · 03 QĐ (quản đốc xưởng) · 05 NGOÀI (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002650' || x)::uuid, 'u265' || x || '@t.local' from unnest(array['01','02','03','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000265a01', 'h-265', 'H265'), ('30000000-0000-0000-0000-000000265a02', 'h-265b', 'H265B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000265c01', '30000000-0000-0000-0000-000000265a01', 'ban265', 'Bán 265'),
  ('10000000-0000-0000-0000-000000265c02', '30000000-0000-0000-0000-000000265a01', 'xuong265', 'Xưởng 265'),
  ('10000000-0000-0000-0000-000000265c09', '30000000-0000-0000-0000-000000265a02', 'ct265x', 'HST khác 265');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000265c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000265a01'::uuid),
  ('10000000-0000-0000-0000-000000265c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000265a01'::uuid),
  ('10000000-0000-0000-0000-000000265c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000265a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002650' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000265a02' else '30000000-0000-0000-0000-000000265a01' end::uuid,
       ('00000000-0000-0000-0000-0000002650' || x)::uuid, 'NV 265-' || x, '2024-01-01'
from unnest(array['01','02','03','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000265001', '10000000-0000-0000-0000-000000265c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000265002', '10000000-0000-0000-0000-000000265c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000265003', '10000000-0000-0000-0000-000000265c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000265005', '10000000-0000-0000-0000-000000265c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000265a01', '20000000-0000-0000-0000-000000265001'), ('30000000-0000-0000-0000-000000265a02', '20000000-0000-0000-0000-000000265005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ten(d jsonb) returns text language sql as $$ select string_agg(x ->> 'tieu_de', ',' order by x ->> 'tieu_de') from jsonb_array_elements(d) x $$;
grant execute on function pg_temp.ten(jsonb) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000265c01'), ('xuong', '10000000-0000-0000-0000-000000265c02'),
  ('qt', '20000000-0000-0000-0000-000000265001'), ('sale', '20000000-0000-0000-0000-000000265002'), ('qd', '20000000-0000-0000-0000-000000265003');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000265a01' and ma in ('crm', 'san_xuat');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');

-- deal ở công ty bán (SALE phụ trách) → thẻ SX ở xưởng (QĐ phụ trách), liên kết như tao_the_san_xuat; thẻ CRM rời không liên kết
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000265b01', '30000000-0000-0000-0000-000000265a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 265', pg_temp.v('sale'), pg_temp.v('sale')),
  ('50000000-0000-0000-0000-000000265b02', '30000000-0000-0000-0000-000000265a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'Lệnh SX 265', pg_temp.v('qd'), pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000265b03', '30000000-0000-0000-0000-000000265a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal rời 265', pg_temp.v('qt'), pg_temp.v('qt'));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
values ('50000000-0000-0000-0000-000000265b01', '50000000-0000-0000-0000-000000265b02', 'tay:san_xuat', null, 'tom_tat');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, tao_boi) values
  ('60000000-0000-0000-0000-000000265001', '50000000-0000-0000-0000-000000265b01', 'PS deal', pg_temp.v('sale'), current_date, 'khach', 'crm', pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000265002', '50000000-0000-0000-0000-000000265b02', 'PS xưởng', pg_temp.v('qd'), current_date + 1, 'khach', 'san_xuat', pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000265003', '50000000-0000-0000-0000-000000265b03', 'PS deal rời', pg_temp.v('qt'), current_date, 'khach', 'crm', pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000265004', '50000000-0000-0000-0000-000000265b02', 'Việc thường xưởng', pg_temp.v('qd'), current_date, null, null, pg_temp.v('qt'));

do $$ begin
  assert not has_function_privilege('anon', 'public.ds_phat_sinh(uuid, uuid)', 'execute'), 'anon không gọi được';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.ds_phat_sinh(uuid, uuid)'::regprocedure), 'security definer + search_path rỗng';
  assert (select pronargdefaults from pg_proc where oid = 'public.ds_phat_sinh(uuid, uuid)'::regprocedure) = 1, 'p_module có mặc định';
end $$;

-- QT: toàn dự án = 3 việc phát sinh (2 deal + xưởng liên kết), có module / công ty / thẻ gốc; theo module CRM = 2 như 248
select pg_temp.la('00000000-0000-0000-0000-000000265001');
do $$ declare d jsonb := public.ds_phat_sinh(pg_temp.v('ban')); x jsonb; begin
  assert pg_temp.ten(d) = 'PS deal,PS deal rời,PS xưởng', 'toàn dự án: ' || d::text;
  select e into x from jsonb_array_elements(d) e where e ->> 'tieu_de' = 'PS xưởng';
  assert x ->> 'module_ma' = 'san_xuat' and x ->> 'cong_ty' = 'Xưởng 265' and x ->> 'cong_ty_id' = pg_temp.v('xuong')::text, 'module, công ty của thẻ xưởng: ' || x::text;
  assert x ->> 'goc_the' = 'Deal 265' and (x ->> 'goc_so')::int = 1 and x ->> 'goc_id' = '50000000-0000-0000-0000-000000265b01', 'thẻ gốc: ' || x::text;
  select e into x from jsonb_array_elements(d) e where e ->> 'tieu_de' = 'PS deal';
  assert x ->> 'module_ma' = 'crm' and x -> 'goc_id' = 'null'::jsonb, 'thẻ của chính công ty không có thẻ gốc: ' || x::text;
  assert pg_temp.ten(public.ds_phat_sinh(pg_temp.v('ban'), pg_temp.v('crm'))) = 'PS deal,PS deal rời', 'theo module như 248';
  assert jsonb_array_length(public.ds_phat_sinh(pg_temp.v('ban'), pg_temp.v('san_xuat'))) = 0, 'module SX ở công ty bán: không thẻ';
  assert pg_temp.ten(public.ds_phat_sinh(pg_temp.v('xuong'))) = 'PS xưởng', 'xưởng gọi theo công ty mình: chỉ việc xưởng (thẻ xưởng không liên kết đi đâu)';
end $$;

-- SALE (công ty bán, không có quyền Sản xuất ở xưởng): không thấy việc xưởng
select pg_temp.la('00000000-0000-0000-0000-000000265002');
do $$ declare d jsonb := public.ds_phat_sinh(pg_temp.v('ban')); begin
  assert not exists (select 1 from jsonb_array_elements(d) e where e ->> 'module_ma' = 'san_xuat'), 'sale không thấy việc xưởng: ' || d::text;
  assert exists (select 1 from jsonb_array_elements(d) e where e ->> 'tieu_de' = 'PS deal'), 'sale thấy phát sinh trên deal mình phụ trách: ' || d::text;
end $$;

-- QĐ xưởng gọi theo công ty bán: chỉ việc xưởng; không xem được deal gốc → không lộ thẻ gốc
select pg_temp.la('00000000-0000-0000-0000-000000265003');
do $$ declare d jsonb := public.ds_phat_sinh(pg_temp.v('ban')); begin
  assert pg_temp.ten(d) = 'PS xưởng', 'QĐ chỉ thấy việc xưởng: ' || d::text;
  assert d -> 0 -> 'goc_id' = 'null'::jsonb and d -> 0 -> 'goc_the' = 'null'::jsonb, 'không lộ deal gốc: ' || d::text;
end $$;

-- HST khác: không thấy gì
select pg_temp.la('00000000-0000-0000-0000-000000265005');
do $$ begin
  assert jsonb_array_length(public.ds_phat_sinh(pg_temp.v('ban'))) = 0, 'HST khác không thấy';
end $$;
reset role;

rollback;
