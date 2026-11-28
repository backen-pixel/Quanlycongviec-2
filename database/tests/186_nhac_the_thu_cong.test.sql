-- Kiểm 186: nhac_the() — gửi phụ trách các thẻ đã chọn, bỏ thẻ chưa giao / của chính mình; không xem được một thẻ → từ chối cả lượt. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001860' || x)::uuid, 'u186' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000186a01', 'h-186', 'H186');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000186c01', '30000000-0000-0000-0000-000000186a01', 'ct186', 'Công ty 186');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000186c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000186a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001860' || x)::uuid, '30000000-0000-0000-0000-000000186a01', ('00000000-0000-0000-0000-0000001860' || x)::uuid, 'NV 186-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000186001', '10000000-0000-0000-0000-000000186c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000186002', '10000000-0000-0000-0000-000000186c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000186003', '10000000-0000-0000-0000-000000186c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000186a01', '20000000-0000-0000-0000-000000186001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000186c01'), ('qt', '20000000-0000-0000-0000-000000186001'),
  ('nv1', '20000000-0000-0000-0000-000000186002'), ('nv2', '20000000-0000-0000-0000-000000186003');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000186a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000186001');
do $$ declare n int; begin
  insert into t values
    ('a', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'A', 'phu_trach_id', pg_temp.v('nv1'), 'han_chot', '2020-01-02'))),
    ('b', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'B'))),
    ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C', 'phu_trach_id', pg_temp.v('qt'))));
  n := public.nhac_the(array[pg_temp.v('a'), pg_temp.v('b'), pg_temp.v('c')]);
  assert n = 1, 'chỉ thẻ A có người phụ trách khác mình: ' || n;
  begin perform public.nhac_the('{}'); raise exception 'LỖI'; exception when raise_exception then assert sqlerrm = 'Chọn ít nhất một thẻ', sqlerrm; end;
end $$;
reset role;
do $$ begin
  assert (select noi_dung from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and ban_ghi_id = pg_temp.v('a'))
    = 'NV 186-01 nhắc bạn: [' || (select ten from public.module where id = pg_temp.v('crm')) || ' #1] A — quá hạn 02/01/2020', 'nội dung';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id in (pg_temp.v('b'), pg_temp.v('c'))), 'không gửi thẻ chưa giao / của mình';
end $$;

-- NV2 không xem được thẻ A (của NV1) → từ chối cả lượt
select pg_temp.la('00000000-0000-0000-0000-000000186003');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem'), 'tiền đề: NV2 không xem được A';
  begin perform public.nhac_the(array[pg_temp.v('a')]); raise exception 'LỖI: nhắc được thẻ không xem được';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
