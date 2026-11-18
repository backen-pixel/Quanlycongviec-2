-- Kiểm 026: token ứng dụng ngoài (client_id) chỉ qua được PostgREST khi có đúng khoá cổng MCP; chi_tiet_ban_ghi không đọc tiền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid, p_ct text default null) returns void language sql as $$
  select set_config('request.jwt.claims', (jsonb_build_object('sub', p_uid, 'role', 'authenticated')
           || case when p_ct is null then '{}'::jsonb else jsonb_build_object('client_id', p_ct) end)::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000026001', 'u26@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000026a01', 'h-026', 'H26');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000026a01', '30000000-0000-0000-0000-000000026a01', 'A26', 'A26');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000026001', '30000000-0000-0000-0000-000000026a01', '00000000-0000-0000-0000-000000026001', 'QT26', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000026001', '10000000-0000-0000-0000-000000026a01', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- ── PostgREST đã gắn hàm kiểm trước request ──
do $$ begin
  assert exists (select 1 from pg_roles where rolname = 'authenticator'
                 and 'pgrst.db_pre_request=public.kiem_token_ung_dung' = any (rolconfig)), 'authenticator có db_pre_request';
end $$;

-- ── Người dùng không đặt / đọc được khoá ──
select pg_temp.la('00000000-0000-0000-0000-000000026001');
do $$ begin
  begin perform public.dat_khoa_cong_mcp(repeat('a', 64)); raise exception 'LỖI: người dùng đặt được khoá';
  exception when insufficient_privilege then null; end;
  begin perform 1 from public.khoa_cong_mcp; raise exception 'LỖI: đọc được bảng khoá';
  exception when insufficient_privilege then null; end;
  -- phiên web (không client_id) qua bình thường
  perform public.kiem_token_ung_dung();
end $$;
reset role;
select public.dat_khoa_cong_mcp(encode(extensions.digest('khoa-dung', 'sha256'), 'hex'));

-- ── Token ứng dụng: không header / sai khoá → chặn; đúng khoá → qua ──
select pg_temp.la('00000000-0000-0000-0000-000000026001', 'c0ffee00-0000-0000-0000-000000000001');
do $$ begin
  perform set_config('request.headers', '{}', true);
  begin perform public.kiem_token_ung_dung(); raise exception 'LỖI: token ứng dụng không khoá vẫn qua';
  exception when insufficient_privilege then null; end;
  perform set_config('request.headers', '{"x-qlcv-mcp": "khoa-sai"}', true);
  begin perform public.kiem_token_ung_dung(); raise exception 'LỖI: khoá sai vẫn qua';
  exception when insufficient_privilege then null; end;
  perform set_config('request.headers', '{"x-qlcv-mcp": "khoa-dung"}', true);
  perform public.kiem_token_ung_dung();
end $$;

-- ── chi_tiet_ban_ghi: mặc định có tiền + ghi XEM; p_khong_tien → không tiền, không ghi ──
select pg_temp.la('00000000-0000-0000-0000-000000026001');
do $$ declare v uuid; d jsonb; n int; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000026a01',
    (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000026a01' and ma = 'crm'),
    '{"tieu_de": "Đơn 26", "gia_tri": 70000000}');
  insert into t values ('v', v);
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000026001');
do $$ declare d jsonb; begin
  d := public.chi_tiet_ban_ghi(pg_temp.v('v'), true);
  assert d ->> 'gia_tri' is null and (d -> 'quyen' ->> 'xem_tien')::boolean = false, 'p_khong_tien: không trả tiền';
  d := public.chi_tiet_ban_ghi(pg_temp.v('v'));
  assert (d ->> 'gia_tri')::numeric = 70000000, 'mặc định vẫn trả tiền cho người có quyền';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'ban_ghi_nhay_cam' and hanh_dong = 'XEM' and ban_ghi_id = pg_temp.v('v')::text) = 1,
    'chỉ lần đọc có tiền mới ghi XEM';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
