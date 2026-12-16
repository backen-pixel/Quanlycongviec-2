-- Kiểm 269: chuyen_buoc / sua_ban_ghi giữ đủ logic CRM + ERP (pipeline, cờ, bàn giao, cổng) VÀ có luật B7 của 048:
--   thẻ đã kết thúc ngoài pipeline Khách — không sửa (mở lại trước, cần quyền chốt); thẻ ở pipeline Khách sửa như thường, giá trị cần chốt. ROLLBACK.
begin;

do $$ declare cb text := (select prosrc from pg_proc where proname = 'chuyen_buoc'); sb text := (select prosrc from pg_proc where proname = 'sua_ban_ghi'); begin
  assert cb like '%tao_san_xuat%' and cb like '%tao_ldvc%' and cb like '%cong_giao_hang%' and cb like '%chan_chuyen%' and cb like '%chuyen_sang%'
     and cb like '%thieu_dieu_kien_deal%' and cb like '%pipeline_id%', 'chuyen_buoc còn đủ logic 056…262';
  assert cb like '%Thẻ đã kết thúc — cần quyền%', 'chuyen_buoc có B7';
  assert sb like '%Thẻ đã kết thúc (thắng / huỷ)%' and sb like '%han_gio%', 'sua_ban_ghi có B7 + 241';
end $$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 PT (nhân viên, phụ trách thẻ: chốt "cá nhân") · 02 TG (nhân viên, chỉ tham gia thẻ: sửa / chuyển, không chốt)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002690' || x)::uuid, 'u269' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000269a01', 'h-269', 'H269');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000269c01', '30000000-0000-0000-0000-000000269a01', 'ct269', 'CT 269');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000269c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000269a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002690' || x)::uuid, '30000000-0000-0000-0000-000000269a01', ('00000000-0000-0000-0000-0000002690' || x)::uuid, 'NV 269-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000269001', '10000000-0000-0000-0000-000000269c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000269002', '10000000-0000-0000-0000-000000269c01', 'nhan_vien', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000269a01' and ma = 'crm';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thua', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'huy' and dang_hoat_dong limit 1;
insert into t select 'k1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'khach' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'k2', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'khach' and dang_hoat_dong order by thu_tu desc limit 1;
-- thẻ Khách (đã kết thúc) do PT phụ trách, TG tham gia; thẻ deal đã thua cũng vậy
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000269b01', '30000000-0000-0000-0000-000000269a01', '10000000-0000-0000-0000-000000269c01', pg_temp.v('crm'), pg_temp.v('k1'), 1, 'Khách A',
   '20000000-0000-0000-0000-000000269001', '20000000-0000-0000-0000-000000269001', now()),
  ('50000000-0000-0000-0000-000000269b02', '30000000-0000-0000-0000-000000269a01', '10000000-0000-0000-0000-000000269c01', pg_temp.v('crm'), pg_temp.v('d_thua'), 2, 'Deal thua B',
   '20000000-0000-0000-0000-000000269001', '20000000-0000-0000-0000-000000269001', now());
insert into t values ('khach', '50000000-0000-0000-0000-000000269b01'), ('thua', '50000000-0000-0000-0000-000000269b02');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('khach'), '20000000-0000-0000-0000-000000269002', 'tham_gia'),
  (pg_temp.v('thua'), '20000000-0000-0000-0000-000000269002', 'tham_gia');

-- ── TG (không chốt): không sửa, không mở lại thẻ đã kết thúc ──
select pg_temp.la('00000000-0000-0000-0000-000000269002');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('khach'), 'sua') and not public.co_quyen_ban_ghi(pg_temp.v('khach'), 'chot'), 'TG sửa được, không chốt được';
  perform public.sua_ban_ghi(pg_temp.v('khach'), '{"mo_ta": "TG ghi chú"}');
  assert (pg_temp.bg('khach')).mo_ta = 'TG ghi chú', 'thẻ Khách: TG sửa nội dung được';
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('khach'), '{"gia_tri": 1000}')) like 'Thẻ khách đã chốt — cần quyền%', 'thẻ Khách: TG không sửa giá trị';
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('thua'), '{"mo_ta": "x"}')) like 'Thẻ đã kết thúc (thắng / huỷ)%', 'deal thua: không sửa';
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L, null)', pg_temp.v('thua'), pg_temp.v('d1'))) like 'Thẻ đã kết thúc — cần quyền%', 'TG không mở lại deal thua';
end $$;

-- ── PT (chốt cá nhân): sửa thẻ Khách, đi giữa các cột Khách, mở lại deal thua ──
select pg_temp.la('00000000-0000-0000-0000-000000269001');
do $$ begin
  perform public.sua_ban_ghi(pg_temp.v('khach'), '{"mo_ta": "Khách đang lắp", "han_chot": "2027-01-10", "gia_tri": 5000000}');
  assert (pg_temp.bg('khach')).mo_ta = 'Khách đang lắp', 'PT sửa thẻ Khách';
  perform public.chuyen_buoc(pg_temp.v('khach'), pg_temp.v('k2'), null);
  assert (pg_temp.bg('khach')).buoc_id = pg_temp.v('k2') and (pg_temp.bg('khach')).ket_thuc_luc is not null, 'PT chuyển giữa các cột Khách, giữ ngày chốt';
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('thua'), '{"mo_ta": "x"}')) like 'Thẻ đã kết thúc (thắng / huỷ)%', 'deal thua: PT cũng phải mở lại trước';
  perform public.chuyen_buoc(pg_temp.v('thua'), pg_temp.v('d1'), 'Khách quay lại');   -- 486: mở lại cần lý do
  assert (pg_temp.bg('thua')).buoc_id = pg_temp.v('d1') and (pg_temp.bg('thua')).ket_thuc_luc is null, 'PT mở lại deal thua';
end $$;
-- thẻ đang mở: TG sửa bình thường (luật chỉ chạm thẻ đã kết thúc)
select pg_temp.la('00000000-0000-0000-0000-000000269002');
do $$ begin
  perform public.sua_ban_ghi(pg_temp.v('thua'), '{"mo_ta": "mở lại rồi"}');
  assert (pg_temp.bg('thua')).mo_ta = 'mở lại rồi', 'thẻ đang mở: TG sửa được';
end $$;

rollback;
