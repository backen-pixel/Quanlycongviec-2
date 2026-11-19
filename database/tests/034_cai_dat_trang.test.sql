-- Kiểm 034: công ty sở hữu + người phụ trách của Trang — quyền đặt, ràng buộc, lead mới giao người phụ trách,
-- người phụ trách nghỉ thì quay về tự giao, chia lead xếp công ty sở hữu lên đầu. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- QT = quản lý đơn vị Marketing chung · N1, N2 = nhân viên Marketing · NK = nhân viên công ty kinh doanh (không thuộc Marketing)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000340' || x)::uuid, 'u34' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000034a01', 'h-034', 'H34');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000034a02', 'h-034b', 'H34 khác');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000034a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000034a01' and ma = 'marketing';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000034c01', '30000000-0000-0000-0000-000000034a01', 'ct34-metalla', 'Metalla 34'),
  ('10000000-0000-0000-0000-000000034c02', '30000000-0000-0000-0000-000000034a02', 'ct34-khac', 'Công ty HST khác'),
  ('10000000-0000-0000-0000-000000034c03', '30000000-0000-0000-0000-000000034a01', 'ct34-aaa', 'Aaa 34');
-- hai công ty vào khối Kinh doanh (có CRM) để nhận lead; "Aaa 34" đứng trước theo tên
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k, unnest(array['10000000-0000-0000-0000-000000034c01', '10000000-0000-0000-0000-000000034c03']::uuid[]) c
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000034a01' and k.ma = 'kinh_doanh'
on conflict do nothing;   -- công ty mới thường đã được tự cho vào khối mặc định
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000340' || x)::uuid, '30000000-0000-0000-0000-000000034a01', ('00000000-0000-0000-0000-0000000340' || x)::uuid, '34-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000034001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000034002', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000034003', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000034004', '10000000-0000-0000-0000-000000034c01', 'nhan_vien', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000034a01', '30000000-0000-0000-0000-000000034a01', (select v from t where k = 'mkt_ct'), 'facebook', '343434', 'Trang 34',
        (select v from t where k = 'mkt'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000034a01', 'v1:token-ma-hoa');

-- ── Quyền: N1 không đặt / xem lựa chọn được; QT xem lựa chọn ──
select pg_temp.la('00000000-0000-0000-0000-000000034002');
do $$ begin
  begin perform public.ket_noi_lua_chon('70000000-0000-0000-0000-000000034a01'); raise exception 'LỖI: N1 xem lựa chọn';
    exception when insufficient_privilege then null; end;
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000034a01', '10000000-0000-0000-0000-000000034c01', null);
    raise exception 'LỖI: N1 đặt công ty sở hữu'; exception when insufficient_privilege then null; end;
  begin update public.ket_noi_kenh set phu_trach_id = '20000000-0000-0000-0000-000000034002'; raise exception 'LỖI: sửa thẳng bảng';
    exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000034001');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000034a01');
  assert (select array_agg(x ->> 'ten' order by x ->> 'ten') from jsonb_array_elements(r -> 'cong_ty') x) = array['Aaa 34', 'Metalla 34'],
    'chỉ công ty kinh doanh cùng HST (không có Marketing chung, không có HST khác)';
  assert (select array_agg(x ->> 'ho_ten' order by x ->> 'ho_ten') from jsonb_array_elements(r -> 'nguoi') x) = array['34-01', '34-02', '34-03'],
    'người phụ trách: thành viên đang làm của Marketing chung (không có NK)';
  -- ràng buộc
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000034a01', '10000000-0000-0000-0000-000000034c02', null);
    raise exception 'LỖI: công ty HST khác'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000034a01', pg_temp.v('mkt_ct'), null);
    raise exception 'LỖI: chọn đơn vị chung làm công ty sở hữu'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000034a01', null, '20000000-0000-0000-0000-000000034004');
    raise exception 'LỖI: người phụ trách không thuộc đơn vị nhận lead'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- chưa chọn công ty sở hữu: người phụ trách thuộc đơn vị nhận lead (037: có công ty sở hữu thì lead tự chuyển — xem test 037)
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000034a01', null, '20000000-0000-0000-0000-000000034003');
end $$;
reset role;
do $$ begin
  assert (select cong_ty_so_huu_id is null and phu_trach_id = '20000000-0000-0000-0000-000000034003'
          from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000034a01'), 'đã lưu';
end $$;

-- ── Lead mới → giao người phụ trách N2 (dù tự giao đang bật cho vai nhân viên) ──
update public.ket_noi_kenh set tu_dong = '{"giao_nguoi": {"bat": true, "vai_tro": "nhan_vien"}}' where id = '70000000-0000-0000-0000-000000034a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '343434', 'psid-a', 'Khách A', 'vao', 'm.a', 'Báo giá', '[]', now());
  insert into t values ('the_a', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('the_a')) = '20000000-0000-0000-0000-000000034003', 'giao người phụ trách của Trang';
end $$;

-- ── Chia lead: công ty sở hữu đứng đầu, có cờ so_huu ──
update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000034c01' where id = '70000000-0000-0000-0000-000000034a01';
select pg_temp.la('00000000-0000-0000-0000-000000034001');
do $$ declare r jsonb; begin
  r := public.cong_ty_nhan_lead(pg_temp.v('the_a'));
  assert jsonb_array_length(r) = 2, 'hai công ty có CRM';
  assert r -> 0 ->> 'ten' = 'Metalla 34' and (r -> 0 ->> 'so_huu')::boolean, 'công ty sở hữu xếp đầu dù tên đứng sau';
  assert not (r -> 1 ->> 'so_huu')::boolean, 'công ty khác không có cờ';
end $$;
reset role;
update public.ket_noi_kenh set cong_ty_so_huu_id = null where id = '70000000-0000-0000-0000-000000034a01';

-- ── Người phụ trách nghỉ ở Marketing → lead mới quay về tự giao người ít việc nhất ──
update public.thanh_vien set den_ngay = current_date - 1 where nhan_vien_id = '20000000-0000-0000-0000-000000034003';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '343434', 'psid-b', 'Khách B', 'vao', 'm.b', 'Hỏi giá', '[]', now());
  insert into t values ('the_b', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('the_b')) = '20000000-0000-0000-0000-000000034002', 'quay về tự giao (N1)';
end $$;

-- ── Xoá cài đặt: đặt null được ──
select pg_temp.la('00000000-0000-0000-0000-000000034001');
do $$ begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000034a01', null, null); end $$;
reset role;
rollback;
