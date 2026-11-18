-- Kiểm 036: khoá app Meta theo HST — chỉ quản trị HST đó xem/lưu/xoá; không lộ App Secret; người dùng không đọc thẳng bảng,
-- không gọi được hàm lưu / đọc đủ; verify token tự sinh, giữ nguyên khi sửa; bí mật null = giữ khoá cũ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- A = quản trị HST 1 · B = quản trị HST 2 · N = nhân viên thường của HST 1
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000360' || x)::uuid, 'u36' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000036a01', 'h-036a', 'H36 A'), ('30000000-0000-0000-0000-000000036a02', 'h-036b', 'H36 B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000036001', '30000000-0000-0000-0000-000000036a01', '00000000-0000-0000-0000-000000036001', 'QT A', '2024-01-01'),
  ('20000000-0000-0000-0000-000000036002', '30000000-0000-0000-0000-000000036a02', '00000000-0000-0000-0000-000000036002', 'QT B', '2024-01-01'),
  ('20000000-0000-0000-0000-000000036003', '30000000-0000-0000-0000-000000036a01', '00000000-0000-0000-0000-000000036003', 'NV A', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000036a01', '20000000-0000-0000-0000-000000036001'),
  ('30000000-0000-0000-0000-000000036a02', '20000000-0000-0000-0000-000000036002');

-- ── Lưu (backend, service_role, thay mặt người bấm — p_nguoi là ID tài khoản đăng nhập, như luu_ket_noi_kenh) ──
select pg_temp.may();
do $$ begin
  begin perform public.app_kenh_luu('00000000-0000-0000-0000-000000036003', '30000000-0000-0000-0000-000000036a01', 'facebook', '1234567890', 'v1:x', null);
    raise exception 'LỖI: nhân viên thường lưu khoá'; exception when insufficient_privilege then null; end;
  begin perform public.app_kenh_luu('00000000-0000-0000-0000-000000036002', '30000000-0000-0000-0000-000000036a01', 'facebook', '1234567890', 'v1:x', null);
    raise exception 'LỖI: quản trị HST khác lưu khoá'; exception when insufficient_privilege then null; end;
  begin perform public.app_kenh_luu('00000000-0000-0000-0000-000000036001', '30000000-0000-0000-0000-000000036a01', 'facebook', '1234567890', null, null);
    raise exception 'LỖI: lần đầu không có App Secret'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.app_kenh_luu('00000000-0000-0000-0000-000000036001', '30000000-0000-0000-0000-000000036a01', 'facebook', '1234567890', 'khong-ma-hoa', null);
    raise exception 'LỖI: lưu khoá chưa mã hoá'; exception when check_violation then null; end;
  perform public.app_kenh_luu('00000000-0000-0000-0000-000000036001', '30000000-0000-0000-0000-000000036a01', 'facebook', '1234567890', 'v1:bi-mat-a', '9876543210');
end $$;
reset role;
create temp table t as select verify_token v from public.app_kenh where he_sinh_thai_id = '30000000-0000-0000-0000-000000036a01';
grant select on t to authenticated, service_role;
do $$ begin
  assert (select v from t) ~ '^[a-f0-9]{64}$', 'verify token tự sinh 64 hex';
  assert (select cap_nhat_boi from public.app_kenh where he_sinh_thai_id = '30000000-0000-0000-0000-000000036a01') = '20000000-0000-0000-0000-000000036001', 'ghi người lưu';
end $$;

-- ── Xem: quản trị HST đó thấy (không có bí mật); người khác bị chặn; không đọc thẳng bảng ──
select pg_temp.la('00000000-0000-0000-0000-000000036001');
do $$ declare r jsonb; begin
  r := public.app_kenh_xem('30000000-0000-0000-0000-000000036a01', 'facebook');
  assert r ->> 'app_id' = '1234567890' and (r ->> 'co_bi_mat')::boolean and r ->> 'verify_token' = (select v from t) and r ->> 'login_config_id' = '9876543210';
  assert not (r ? 'bi_mat') and r::text not like '%bi-mat-a%', 'không trả App Secret';
  assert public.app_kenh_xem('30000000-0000-0000-0000-000000036a01', 'zalo') is null, 'kênh chưa khai → null';
  begin perform 1 from public.app_kenh; raise exception 'LỖI: đọc thẳng bảng'; exception when insufficient_privilege then null; end;
  begin perform public.app_kenh_tat_ca('facebook'); raise exception 'LỖI: người dùng đọc đủ khoá'; exception when insufficient_privilege then null; end;
  begin perform public.app_kenh_luu('00000000-0000-0000-0000-000000036001', '30000000-0000-0000-0000-000000036a01', 'facebook', '1', 'v1:x', null);
    raise exception 'LỖI: người dùng gọi thẳng hàm lưu'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000036002');
do $$ begin
  begin perform public.app_kenh_xem('30000000-0000-0000-0000-000000036a01', 'facebook'); raise exception 'LỖI: HST khác xem';
    exception when insufficient_privilege then null; end;
  begin perform public.app_kenh_xoa('30000000-0000-0000-0000-000000036a01', 'facebook'); raise exception 'LỖI: HST khác xoá';
    exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000036003');
do $$ begin
  begin perform public.app_kenh_xem('30000000-0000-0000-0000-000000036a01', 'facebook'); raise exception 'LỖI: nhân viên thường xem';
    exception when insufficient_privilege then null; end;
end $$;

-- ── Sửa: bí mật null giữ khoá cũ, verify token giữ nguyên; xoá được ──
select pg_temp.may();
do $$ begin
  perform public.app_kenh_luu('00000000-0000-0000-0000-000000036001', '30000000-0000-0000-0000-000000036a01', 'facebook', '1111111111', null, '');
end $$;
reset role;
do $$ begin
  assert (select (app_id, bi_mat, verify_token) = ('1111111111', 'v1:bi-mat-a', (select v from t)) and login_config_id is null
          from public.app_kenh where he_sinh_thai_id = '30000000-0000-0000-0000-000000036a01'), 'đổi App ID, giữ khoá + verify token, xoá config ID';
end $$;
select pg_temp.may();
do $$ begin
  assert jsonb_array_length(public.app_kenh_tat_ca('facebook')) >= 1 and public.app_kenh_tat_ca('facebook')::text like '%v1:bi-mat-a%', 'backend đọc đủ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000036001');
do $$ begin perform public.app_kenh_xoa('30000000-0000-0000-0000-000000036a01', 'facebook'); end $$;
reset role;
do $$ begin assert not exists (select 1 from public.app_kenh where he_sinh_thai_id = '30000000-0000-0000-0000-000000036a01'), 'đã xoá'; end $$;

rollback;
