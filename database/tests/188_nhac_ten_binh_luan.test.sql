-- Kiểm 188: nv_xem_ban_ghi khớp co_quyen_ban_ghi (đăng nhập từng người); gợi ý @ chỉ gồm người xem được thẻ, trừ mình;
--   bình luận lưu nhac_ten đã lọc (bỏ mình, người không xem được, id lạ) và gửi thông báo; gọi kiểu cũ 2 tham số vẫn chạy. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001880' || x)::uuid, 'u188' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000188a01', 'h-188', 'H188');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000188c01', '30000000-0000-0000-0000-000000188a01', 'ct188', 'Công ty 188');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000188c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000188a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001880' || x)::uuid, '30000000-0000-0000-0000-000000188a01', ('00000000-0000-0000-0000-0000001880' || x)::uuid, 'NV 188-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000188001', '10000000-0000-0000-0000-000000188c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000188002', '10000000-0000-0000-0000-000000188c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000188003', '10000000-0000-0000-0000-000000188c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000188004', '10000000-0000-0000-0000-000000188c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000188a01', '20000000-0000-0000-0000-000000188001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create temp table xem (nv uuid, duoc boolean);
grant all on xem to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000188c01'), ('qt', '20000000-0000-0000-0000-000000188001'),
  ('nv1', '20000000-0000-0000-0000-000000188002'), ('nv2', '20000000-0000-0000-0000-000000188003'), ('nv3', '20000000-0000-0000-0000-000000188004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000188a01' and ma = 'crm';

-- thẻ do NV1 phụ trách, NV3 tham gia; NV2 không dính
select pg_temp.la('00000000-0000-0000-0000-000000188001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 188', 'phu_trach_id', pg_temp.v('nv1'))));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('c'), array[pg_temp.v('nv3')]);
end $$;
-- ghi lại co_quyen_ban_ghi của từng người khi chính họ đăng nhập
select pg_temp.la('00000000-0000-0000-0000-000000188001'); insert into xem select pg_temp.v('qt'),  public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem');
select pg_temp.la('00000000-0000-0000-0000-000000188002'); insert into xem select pg_temp.v('nv1'), public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem');
select pg_temp.la('00000000-0000-0000-0000-000000188003'); insert into xem select pg_temp.v('nv2'), public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem');
select pg_temp.la('00000000-0000-0000-0000-000000188004'); insert into xem select pg_temp.v('nv3'), public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem');
reset role;
do $$ begin
  assert not has_function_privilege('authenticated', 'public.nv_xem_ban_ghi(uuid, uuid)', 'execute'), 'nv_xem_ban_ghi nội bộ';
  assert (select bool_and(duoc = public.nv_xem_ban_ghi(nv, pg_temp.v('c'))) from xem), 'nv_xem_ban_ghi khớp co_quyen_ban_ghi';
  assert (select duoc from xem where nv = pg_temp.v('nv1')) and (select duoc from xem where nv = pg_temp.v('qt')), 'tiền đề: phụ trách + quản trị xem được';
  assert not (select duoc from xem where nv = pg_temp.v('nv2')), 'tiền đề: NV2 không xem được';
end $$;

-- NV1 gõ @: gợi ý = người xem được trừ mình
select pg_temp.la('00000000-0000-0000-0000-000000188002');
do $$ declare g jsonb := public.nguoi_nhac_ban_ghi(pg_temp.v('c')); begin
  assert (select array_agg((x ->> 'id')::uuid order by x ->> 'id') from jsonb_array_elements(g) x)
       = (select array_agg(nv order by nv::text) from xem where duoc and nv <> pg_temp.v('nv1')), 'gợi ý: ' || g::text;
  insert into t values ('bl', public.binh_luan_ban_ghi(pg_temp.v('c'), '@NV 188-01 xem giúp', array[pg_temp.v('qt'), pg_temp.v('qt'), pg_temp.v('nv1'), pg_temp.v('nv2'), gen_random_uuid()]));
  perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'Kiểu cũ không nhắc');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000188003');
do $$ begin
  begin perform public.nguoi_nhac_ban_ghi(pg_temp.v('c')); raise exception 'LỖI: NV2 xem được gợi ý'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select nhac_ten from public.ban_ghi_binh_luan where id = pg_temp.v('bl')) = array[pg_temp.v('qt')], 'chỉ giữ QT';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qt') and ban_ghi_id = pg_temp.v('c')
          and noi_dung like 'NV 188-02 nhắc bạn trong [%] Thẻ 188: @NV 188-01 xem giúp') = 1, 'QT nhận thông báo';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id in (pg_temp.v('nv1'), pg_temp.v('nv2')) and noi_dung like '%nhắc bạn trong%'), 'không báo mình / người không xem được';
  assert (select nhac_ten from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('c') and noi_dung = 'Kiểu cũ không nhắc') = '{}', 'kiểu cũ';
end $$;

rollback;
