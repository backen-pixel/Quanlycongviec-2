-- Kiểm 038: hỏi tên khách mới (trả token), danh sách khách cũ thiếu tên, ghi tên thay tên mặc định ở hồ sơ + bản chép CRM + tiêu đề thẻ,
-- không đè tên đã sửa tay, hỏi lỗi thì hẹn 1 ngày; chỉ service_role gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000038001', 'u38@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000038a01', 'h-038', 'H38');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000038a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000038a01' and ma = 'marketing';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000038c01', '30000000-0000-0000-0000-000000038a01', 'ct38', 'Metalla 38');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000038c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000038a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000038001', '30000000-0000-0000-0000-000000038a01', '00000000-0000-0000-0000-000000038001', '38-01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000038001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id)
values ('70000000-0000-0000-0000-000000038a01', '30000000-0000-0000-0000-000000038a01', (select v from t where k = 'mkt_ct'), 'facebook', '383838', 'Trang 38',
        (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000038c01');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000038a01', 'v1:token-38');

-- ── Người dùng không gọi được ──
select pg_temp.la('00000000-0000-0000-0000-000000038001');
do $$ begin
  begin perform public.khach_can_ten('facebook', '383838', 'psid-1234'); raise exception 'LỖI: người dùng lấy được token';
    exception when insufficient_privilege then null; end;
  begin perform public.khach_thieu_ten(10); raise exception 'LỖI: người dùng đọc danh sách kèm token';
    exception when insufficient_privilege then null; end;
  begin perform public.dat_ten_khach('facebook', '383838', 'psid-1234', 'X'); raise exception 'LỖI: người dùng đặt tên khách';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Khách mới: trả token; hỏi lỗi → tên mặc định, thẻ chép sang CRM; ghi đã hỏi → không còn trong danh sách ──
select pg_temp.may();
do $$ declare r jsonb; begin
  assert public.khach_can_ten('facebook', '383838', 'psid-1234') = 'v1:token-38', 'khách mới: trả token';
  r := public.ghi_tin_khach('facebook', '383838', 'psid-1234', null, 'vao', 'm.1', 'Báo giá', '[]', now());
  assert (r ->> 'da_chuyen')::boolean, 'đã chuyển sang CRM';
  insert into t values ('crm', (r ->> 'ban_ghi_id')::uuid);
  assert public.khach_can_ten('facebook', '383838', 'psid-1234') is null, 'đã có: không hỏi lại ở luồng tin';
  assert (select count(*) from jsonb_array_elements(public.khach_thieu_ten(10)) x where x ->> 'ma' = 'psid-1234') = 1, 'nằm trong danh sách thiếu tên';
  perform public.dat_ten_khach('facebook', '383838', 'psid-1234', null);
  assert (select count(*) from jsonb_array_elements(public.khach_thieu_ten(10)) x where x ->> 'ma' = 'psid-1234') = 0, 'hỏi lỗi: hẹn 1 ngày';
end $$;
reset role;
update public.doi_tac_kenh set thu_ten_luc = now() - interval '25 hours' where ma = 'psid-1234';
select pg_temp.may();
do $$ begin
  assert (select count(*) from jsonb_array_elements(public.khach_thieu_ten(10)) x where x ->> 'ma' = 'psid-1234') = 1, 'quá 1 ngày: hỏi lại';
  -- ── Lấy được tên: thay ở hồ sơ Marketing, bản chép CRM, tiêu đề cả hai thẻ ──
  perform public.dat_ten_khach('facebook', '383838', 'psid-1234', '  Nguyễn Lan ');
end $$;
reset role;
do $$ declare v_nguon uuid; begin
  select nguon_id into v_nguon from public.ban_ghi_lien_ket where dich_id = pg_temp.v('crm');
  assert (select ten from public.doi_tac where id = (select doi_tac_id from public.ban_ghi where id = v_nguon)) = 'Nguyễn Lan', 'hồ sơ Marketing';
  assert (select ten from public.doi_tac where id = (select doi_tac_id from public.ban_ghi where id = pg_temp.v('crm'))) = 'Nguyễn Lan', 'bản chép CRM';
  assert (select tieu_de from public.ban_ghi where id = pg_temp.v('crm')) = 'Nguyễn Lan — Báo giá', 'tiêu đề thẻ CRM';
  assert (select tieu_de from public.ban_ghi where id = v_nguon) = 'Nguyễn Lan — Báo giá', 'tiêu đề thẻ Marketing';
  assert (select ten_hien_thi from public.doi_tac_kenh where ma = 'psid-1234') = 'Nguyễn Lan', 'tên trên kênh';
end $$;

-- ── Tên đã sửa tay giữ nguyên ──
update public.ket_noi_kenh set cong_ty_so_huu_id = null where id = '70000000-0000-0000-0000-000000038a01';
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '383838', 'psid-5678', null, 'vao', 'm.2', 'Hỏi', '[]', now()); end $$;
reset role;
update public.doi_tac set ten = 'Chị Hoa' where id = (select doi_tac_id from public.doi_tac_kenh where ma = 'psid-5678');
select pg_temp.may();
do $$ begin perform public.dat_ten_khach('facebook', '383838', 'psid-5678', 'Hoa Trần'); end $$;
reset role;
do $$ begin
  assert (select ten from public.doi_tac where id = (select doi_tac_id from public.doi_tac_kenh where ma = 'psid-5678')) = 'Chị Hoa', 'không đè tên sửa tay';
  assert (select tieu_de from public.ban_ghi where doi_tac_id = (select doi_tac_id from public.doi_tac_kenh where ma = 'psid-5678'))
         = 'Khách Facebook …5678 — Hỏi', 'tên sửa tay: tiêu đề thẻ cũng giữ';
end $$;

-- ── Nhặt là đánh dấu: lần nhặt sau không trả trùng; tên lọc ký tự điều khiển / đảo chiều ──
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '383838', 'psid-4444', null, 'vao', 'm.4', 'Hi', '[]', now()); end $$;
do $$ begin
  assert (select count(*) from jsonb_array_elements(public.khach_thieu_ten(10)) x where x ->> 'ma' = 'psid-4444') = 1, 'nhặt lần 1';
  assert (select count(*) from jsonb_array_elements(public.khach_thieu_ten(10)) x where x ->> 'ma' = 'psid-4444') = 0, 'nhặt lần 2 không trùng';
  perform public.dat_ten_khach('facebook', '383838', 'psid-4444', E'Mai‮\n Anh');
end $$;
reset role;
do $$ begin
  assert (select ten from public.doi_tac where id = (select doi_tac_id from public.doi_tac_kenh where ma = 'psid-4444')) = 'Mai Anh', 'đã lọc ký tự lạ';
end $$;

-- ── Có tên ngay từ đầu: dùng luôn ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '383838', 'psid-9999', 'Lê Minh', 'vao', 'm.3', 'Chào', '[]', now());
  assert (select ten from public.doi_tac where id = (select doi_tac_id from public.ban_ghi where id = (r ->> 'ban_ghi_id')::uuid)) = 'Lê Minh', 'tên thật ngay lần đầu';
end $$;
reset role;
rollback;
