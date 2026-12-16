-- Kiểm 598: chặng trục chính của cột Deal — chỉ quản trị HST lưu; chặn chặng lạ, cột huỷ, module khác;
--   dem_chang_truc đếm deal còn mở ở cột có cờ (kèm số trễ), bỏ deal đã xoá, đã kết thúc, ở cột không cờ; chưa đăng nhập bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách các deal)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005790' || x)::uuid, 'u579' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000579a01', 'h-598', 'H579');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000579c01', '30000000-0000-0000-0000-000000579a01', 'ban579', 'Bán 598');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000579c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000579a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005790' || x)::uuid, '30000000-0000-0000-0000-000000579a01', ('00000000-0000-0000-0000-0000005790' || x)::uuid, 'NV 598-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000579001', '10000000-0000-0000-0000-000000579c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000579002', '10000000-0000-0000-0000-000000579c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000579a01', '20000000-0000-0000-0000-000000579001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000579c01');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000579a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
-- pipeline mặc định chỉ có một cột Deal thường: c1 = cột Deal thường, c2 / c3 = hai cột Lead thường (cờ đặt được ở mọi cột CRM không huỷ) + cột huỷ + một cột của Sản xuất
insert into t select 'c1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'c' || (1 + row_number() over (order by thu_tu)), id from (select id, thu_tu from public.module_buoc
  where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 2) x;
insert into t select 'huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_cot', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and dang_hoat_dong order by thu_tu limit 1;
do $$ begin assert (select count(*) from t where k in ('c1', 'c2', 'c3', 'huy', 'sx_cot')) = 5, 'thiếu cột mẫu để thử — có: ' || (select string_agg(k, ',') from t)
  || ' | cột pl: ' || coalesce((select string_agg(nhom || '/' || loai, ' ' order by thu_tu) from public.module_buoc where pipeline_id = pg_temp.v('pl')), '∅'); end $$;

-- deal: 2 ở c1 (một quá hạn), 1 ở c2, 1 ở c3 (cột không gắn cờ), 1 ở c1 đã xoá, 1 ở c1 đã kết thúc
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, han_chot, da_xoa_luc, ket_thuc_luc)
select ('50000000-0000-0000-0000-00000057900' || n)::uuid, '30000000-0000-0000-0000-000000579a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v(cot), n, 'Deal 598-' || n,
       '20000000-0000-0000-0000-000000579002', '20000000-0000-0000-0000-000000579002', han, xoa, kt
from (values (1, 'c1', (now() at time zone 'Asia/Ho_Chi_Minh')::date - 3, null::timestamptz, null::timestamptz),
             (2, 'c1', (now() at time zone 'Asia/Ho_Chi_Minh')::date + 5, null, null),
             (3, 'c2', null::date, null, null),
             (4, 'c3', null, null, null),
             (5, 'c1', null, now(), null),
             (6, 'c1', null, null, now())) v(n, cot, han, xoa, kt);

-- ── 1. Lưu cờ: chỉ quản trị HST; chặn chặng lạ, cột huỷ, module khác ──
select pg_temp.la('00000000-0000-0000-0000-000000579002');
do $$ begin
  assert pg_temp.loi(format('select public.luu_chang_truc(%L, %L)', pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('c1'), 'chang', 'coc')))) is not null,
    'Sale không lưu được cờ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000579001');
do $$ begin
  assert pg_temp.loi(format('select public.luu_chang_truc(%L, %L)', pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('c1'), 'chang', 'la')))) like 'Không có chặng%', 'chặn chặng lạ';
  assert pg_temp.loi(format('select public.luu_chang_truc(%L, %L)', pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('huy'), 'chang', 'coc')))) like 'Cột huỷ%', 'chặn cột huỷ';
  assert pg_temp.loi(format('select public.luu_chang_truc(%L, %L)', pg_temp.v('san_xuat'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx_cot'), 'chang', 'coc')))) like '%chỉ đặt cho cột của CRM', 'chặn module khác';
  assert pg_temp.loi(format('select public.luu_chang_truc(%L, %L)', pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx_cot'), 'chang', 'coc')))) like 'Cột không thuộc%', 'chặn cột của module khác';
  perform public.luu_chang_truc(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('c1'), 'chang', 'coc'),
    jsonb_build_object('buoc_id', pg_temp.v('c2'), 'chang', 'thiet_ke'), jsonb_build_object('buoc_id', pg_temp.v('c3'), 'chang', 'dam_phan')));
  perform public.luu_chang_truc(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('c3'), 'chang', null)));   -- bỏ cờ
end $$;
reset role;
do $$ begin
  assert (select chang_truc from public.module_buoc where id = pg_temp.v('c1')) = 'coc' and (select chang_truc from public.module_buoc where id = pg_temp.v('c2')) = 'thiet_ke', 'đã lưu cờ';
  assert (select chang_truc from public.module_buoc where id = pg_temp.v('c3')) is null, 'bỏ cờ được';
end $$;

-- ── 2. Đếm: chỉ deal còn mở ở cột có cờ; kèm số trễ ──
select pg_temp.la('00000000-0000-0000-0000-000000579002');
do $$ declare d jsonb := public.dem_chang_truc(pg_temp.v('ban')); begin
  assert d -> 'coc' = '{"so": 2, "tre": 1}'::jsonb, 'cọc: 2 deal, 1 trễ (bỏ deal đã xoá, đã kết thúc) — ra ' || d::text;
  assert d -> 'thiet_ke' = '{"so": 1, "tre": 0}'::jsonb, 'thiết kế: 1 deal — ra ' || d::text;
  assert not d ? 'dam_phan', 'cột đã bỏ cờ không đếm — ra ' || d::text;
end $$;

-- ── 2b. (599) Sao chép pipeline chép luôn cờ chặng trục chính ──
select pg_temp.la('00000000-0000-0000-0000-000000579001');
do $$ declare v_moi uuid; begin
  v_moi := public.sao_chep_pipeline(pg_temp.v('pl'), pg_temp.v('ban'), null, 'Bản sao 598');
  assert (select g.chang_truc from public.module_buoc g join public.module_buoc s on s.ma_chuan = g.ma_chuan
          where g.pipeline_id = v_moi and g.dang_hoat_dong and s.id = pg_temp.v('c1')) = 'coc', 'pipeline chép có cờ Cọc ở cột tương ứng';
  assert (select g.chang_truc from public.module_buoc g join public.module_buoc s on s.ma_chuan = g.ma_chuan
          where g.pipeline_id = v_moi and g.dang_hoat_dong and s.id = pg_temp.v('c2')) = 'thiet_ke', 'pipeline chép có cờ Thiết kế';
end $$;

-- ── 3. Chưa đăng nhập bị chặn ──
reset role;
select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
do $$ begin assert pg_temp.loi(format('select public.dem_chang_truc(%L)', pg_temp.v('ban'))) is not null, 'chưa đăng nhập bị chặn'; end $$;

rollback;
