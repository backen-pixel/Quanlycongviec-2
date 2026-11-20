-- Kiểm 363 (K12): khoá / mở khoá tài khoản cần HAI NGƯỜI; tự duyệt → lỗi; người đích tự duyệt → lỗi; quản trị HST khoá khẩn cấp
-- (có nhật ký); người không quyền → 42501; đường khoá một mình của 005 đóng với client. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- trả 'SQLSTATE:thông điệp' nếu câu lệnh lỗi, null nếu chạy được
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null;
exception when others then return sqlstate || ':' || sqlerrm; end $$;

-- a1 quản trị HST · a2 nhân sự 1 · a3 nhân sự 2 · a4 nhân viên đích (có tài khoản) · a5 quản trị công ty · a6 nhân viên ngoài (không quyền)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000063a' || lpad(n::text, 2, '0'))::uuid, 'u63' || n || '@t.local'
  from generate_series(1, 7) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000063a01', 'h-363', 'H63');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000063a01', '30000000-0000-0000-0000-000000063a01', 'A63', 'A63');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten)
select ('20000000-0000-0000-0000-000000063a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000063a01',
       ('00000000-0000-0000-0000-000000063a' || lpad(n::text, 2, '0'))::uuid, '63-' || n from generate_series(1, 7) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000063a01', '20000000-0000-0000-0000-000000063a01'),
  ('30000000-0000-0000-0000-000000063a01', '20000000-0000-0000-0000-000000063a07');   -- a7: quản trị HST thứ hai
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro) values
  ('20000000-0000-0000-0000-000000063a01', '10000000-0000-0000-0000-000000063a01', 'quan_tri'),
  ('20000000-0000-0000-0000-000000063a02', '10000000-0000-0000-0000-000000063a01', 'nhan_su'),
  ('20000000-0000-0000-0000-000000063a03', '10000000-0000-0000-0000-000000063a01', 'nhan_su'),
  ('20000000-0000-0000-0000-000000063a04', '10000000-0000-0000-0000-000000063a01', 'nhan_vien'),
  ('20000000-0000-0000-0000-000000063a05', '10000000-0000-0000-0000-000000063a01', 'quan_tri'),
  ('20000000-0000-0000-0000-000000063a06', '10000000-0000-0000-0000-000000063a01', 'nhan_vien');

-- ═════════════ Quyền gọi ═════════════
do $$ begin
  assert not has_function_privilege('authenticated', 'public.dat_khoa_tai_khoan(uuid, boolean)', 'execute'), 'client vẫn khoá một mình được bằng dat_khoa_tai_khoan';
  assert not has_function_privilege('anon', 'public.dat_khoa_tai_khoan(uuid, boolean)', 'execute');
  assert has_function_privilege('service_role', 'public.dat_khoa_tai_khoan(uuid, boolean)', 'execute'), 'service_role mất dat_khoa_tai_khoan';
  assert not has_function_privilege('anon', 'public.de_nghi_khoa_tai_khoan(uuid, boolean, text)', 'execute');
  assert not has_function_privilege('anon', 'public.duyet_khoa_tai_khoan(uuid, boolean)', 'execute');
  assert not has_function_privilege('anon', 'public.huy_de_nghi_khoa_tai_khoan(uuid)', 'execute');
  assert not has_function_privilege('anon', 'public.khoa_khan_tai_khoan(uuid, text)', 'execute');
  assert has_function_privilege('authenticated', 'public.de_nghi_khoa_tai_khoan(uuid, boolean, text)', 'execute');
  assert has_function_privilege('authenticated', 'public.duyet_khoa_tai_khoan(uuid, boolean)', 'execute');
  assert has_function_privilege('authenticated', 'public.khoa_khan_tai_khoan(uuid, text)', 'execute');
end $$;

-- ═════════════ Nhân sự 1 (a2) đề nghị khoá a4 ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000063a02');
do $$ declare v_id uuid; begin
  assert pg_temp.loi($q$select public.dat_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true)$q$) like '42501:permission denied for function%',
    'nhân sự khoá một mình được bằng đường cũ';
  assert pg_temp.loi($q$insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
    values ('30000000-0000-0000-0000-000000063a01', '20000000-0000-0000-0000-000000063a04', true, 'ghi thẳng', '20000000-0000-0000-0000-000000063a02')$q$) like '42501:%',
    'ghi thẳng vào bảng đề nghị được';
  assert pg_temp.loi($q$select public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'ngắn')$q$) like 'P0001:Cần ghi lý do%', 'lý do ngắn vẫn qua';
  assert pg_temp.loi($q$select public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', false, 'mở khi chưa khoá')$q$) like 'P0001:%đã ở trạng thái%', 'đề nghị mở người chưa bị khoá vẫn qua';
  assert pg_temp.loi($q$select public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a01', true, 'khoá quản trị HST')$q$) like '42501:%', 'nhân sự đề nghị khoá quản trị HST';
  v_id := public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'Nghi ngờ lộ mật khẩu');
  perform set_config('t63.de_nghi', v_id::text, false);
  assert pg_temp.loi($q$select public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'đề nghị lần hai')$q$) like 'P0001:Đã có đề nghị%', 'hai đề nghị chờ cho một đích';
  assert (select count(*) from public.de_nghi_khoa_tai_khoan) = 1, 'nhân sự không xem được đề nghị của người mình quản lý';
  -- tự duyệt
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, true)', v_id)) = '42501:Không tự duyệt đề nghị khoá của chính mình', 'tự duyệt đề nghị của mình không bị chặn';
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, false)', v_id)) like '42501:Không tự duyệt%', 'tự từ chối không bị chặn';
end $$;
reset role;
do $$ begin
  assert not (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'tài khoản đã bị khoá khi chưa ai duyệt';
end $$;

-- người đích (a4) tự duyệt → lỗi; người ngoài (a6) → 42501; a2 không rút hộ người khác
select pg_temp.la('00000000-0000-0000-0000-000000063a04');
do $$ begin
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, true)', current_setting('t63.de_nghi'))) like '42501:%', 'người đích tự duyệt';
  assert (select count(*) from public.de_nghi_khoa_tai_khoan) = 0, 'người đích xem được đề nghị về mình';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000063a06');
do $$ begin
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, true)', current_setting('t63.de_nghi'))) like '42501:%', 'người không quyền duyệt được';
  assert pg_temp.loi($q$select public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'người ngoài đề nghị')$q$) like '42501:%', 'người không quyền đề nghị được';
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a04', 'người ngoài khoá khẩn')$q$) like '42501:%', 'người không quyền khoá khẩn';
  assert (select count(*) from public.de_nghi_khoa_tai_khoan) = 0, 'người không quyền xem được đề nghị';
end $$;
reset role;

-- ═════════════ Nhân sự 2 (a3) duyệt → khoá ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000063a03');
do $$ declare r jsonb; begin
  assert pg_temp.loi(format('select public.huy_de_nghi_khoa_tai_khoan(%L)', current_setting('t63.de_nghi'))) like '42501:%', 'người khác rút đề nghị';
  r := public.duyet_khoa_tai_khoan(current_setting('t63.de_nghi')::uuid, true);
  assert r = jsonb_build_object('nhan_vien_id', '20000000-0000-0000-0000-000000063a04', 'khoa', true, 'trang_thai', 'da_duyet'), 'kết quả duyệt sai';
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, true)', current_setting('t63.de_nghi'))) like 'P0001:Đề nghị này đã được xử lý', 'duyệt lại đề nghị đã xử lý';
end $$;
reset role;
do $$ begin
  assert (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'duyệt xong mà chưa khoá';
  assert (select trang_thai || nguoi_duyet::text from public.de_nghi_khoa_tai_khoan where id = current_setting('t63.de_nghi')::uuid) = 'da_duyet20000000-0000-0000-0000-000000063a03';
  assert exists (select 1 from public.nhat_ky where bang = 'de_nghi_khoa_tai_khoan' and hanh_dong = 'INSERT' and nhan_vien_id = '20000000-0000-0000-0000-000000063a04'), 'thiếu nhật ký đề nghị';
  assert exists (select 1 from public.nhat_ky where bang = 'de_nghi_khoa_tai_khoan' and hanh_dong = 'UPDATE' and sau ->> 'trang_thai' = 'da_duyet'), 'thiếu nhật ký duyệt';
  assert exists (select 1 from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE' and nhan_vien_id = '20000000-0000-0000-0000-000000063a04'
                   and ly_do like 'Khoá tài khoản (đã duyệt hai người)%'), 'thiếu nhật ký khoá nhân viên kèm lý do';
end $$;

-- ═════════════ MỞ khoá cũng cần hai người ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000063a02');
do $$ declare v_id uuid; begin
  v_id := public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', false, 'Đã đổi mật khẩu xong');
  perform set_config('t63.mo', v_id::text, false);
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, true)', v_id)) like '42501:Không tự duyệt%', 'tự duyệt mở khoá';
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a04', 'đường tắt mở khoá?')$q$) like '42501:%', 'nhân sự khoá khẩn';
end $$;
reset role;
do $$ begin
  assert (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'mở khoá khi chỉ một người đồng ý';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000063a05');   -- quản trị công ty duyệt
do $$ begin perform public.duyet_khoa_tai_khoan(current_setting('t63.mo')::uuid, true); end $$;
reset role;
do $$ begin
  assert not (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'hai người đồng ý mà chưa mở';
end $$;

-- ═════════════ Từ chối giữ nguyên; rút đề nghị ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000063a02');
do $$ begin perform set_config('t63.tc', public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'Đề nghị sẽ bị từ chối')::text, false); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000063a03');
do $$ begin
  assert (public.duyet_khoa_tai_khoan(current_setting('t63.tc')::uuid, false) ->> 'trang_thai') = 'tu_choi';
end $$;
reset role;
do $$ begin
  assert not (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'từ chối mà vẫn khoá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000063a02');
do $$ declare v_id uuid; begin
  v_id := public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'Đề nghị sẽ rút lại');
  perform public.huy_de_nghi_khoa_tai_khoan(v_id);
  assert (select trang_thai from public.de_nghi_khoa_tai_khoan where id = v_id) = 'da_huy', 'rút đề nghị không đổi trạng thái';
  v_id := public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', true, 'Đề nghị mới sau khi rút');   -- hết chờ → đề nghị lại được
end $$;
reset role;

-- ═════════════ Khoá khẩn cấp: quản trị HST một mình, có nhật ký ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000063a05');   -- quản trị công ty KHÔNG phải quản trị HST
do $$ begin
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a04', 'quản trị công ty khoá khẩn')$q$) like '42501:%', 'quản trị công ty khoá khẩn';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000063a01');   -- quản trị HST
do $$ begin
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a01', 'tự khoá chính mình')$q$) like '42501:%', 'quản trị HST tự khoá mình';
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a04', 'ngắn')$q$) like 'P0001:Cần ghi lý do khoá khẩn cấp%', 'khoá khẩn không lý do';
  perform public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a04', 'Tài khoản bị chiếm, khoá ngay');
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a04', 'khoá khẩn lần hai')$q$) like 'P0001:%đã bị khoá%';
end $$;
reset role;
do $$ begin
  assert (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'khoá khẩn chưa khoá';
  assert exists (select 1 from public.nhat_ky where hanh_dong = 'KHOA_KHAN' and nhan_vien_id = '20000000-0000-0000-0000-000000063a04'
                   and nguoi = '00000000-0000-0000-0000-000000063a01' and ly_do = 'Tài khoản bị chiếm, khoá ngay'), 'thiếu nhật ký KHOA_KHAN';
end $$;
-- đề nghị 'cho' của a2 (Đề nghị mới sau khi rút) bị tự huỷ khi khoá khẩn
do $$ begin
  assert not exists (select 1 from public.de_nghi_khoa_tai_khoan where nhan_vien_id = '20000000-0000-0000-0000-000000063a04' and trang_thai = 'cho'), 'khoá khẩn không huỷ đề nghị chờ';
  assert (select count(*) from public.de_nghi_khoa_tai_khoan where nhan_vien_id = '20000000-0000-0000-0000-000000063a04' and trang_thai = 'da_huy' and nguoi_duyet = '20000000-0000-0000-0000-000000063a01') >= 1;
  assert exists (select 1 from public.nhat_ky where bang = 'de_nghi_khoa_tai_khoan' and hanh_dong = 'UPDATE' and ly_do = 'đã khoá khẩn'), 'thiếu nhật ký huỷ do khoá khẩn';
end $$;
-- quản trị HST khoá khẩn quản trị HST khác → lỗi (phải đi đường hai người)
select pg_temp.la('00000000-0000-0000-0000-000000063a01');
do $$ begin
  assert pg_temp.loi($q$select public.khoa_khan_tai_khoan('20000000-0000-0000-0000-000000063a07', 'khoá khẩn quản trị HST khác')$q$)
    = '42501:Không khoá khẩn quản trị hệ sinh thái — dùng đề nghị hai người', 'khoá khẩn nhắm vào quản trị HST';
  -- MỞ khoá sau khẩn cấp: đề nghị tạo được (không còn đề nghị chờ), vẫn hai người
  perform set_config('t63.mo2', public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-000000063a04', false, 'mở sau khi xử lý')::text, false);
  assert pg_temp.loi(format('select public.duyet_khoa_tai_khoan(%L, true)', current_setting('t63.mo2'))) like '42501:Không tự duyệt%';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000063a07');
do $$ begin perform public.duyet_khoa_tai_khoan(current_setting('t63.mo2')::uuid, true); end $$;
reset role;
do $$ begin
  assert not (select tai_khoan_bi_khoa from public.nhan_vien where id = '20000000-0000-0000-0000-000000063a04'), 'mở khoá sau khẩn cấp không thành';
end $$;

-- ═════════════ Khoá ngoại ghép: dòng lệch hệ sinh thái bị từ chối (K12, sau soát vòng 1) ═════════════
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000063a02', 'h-363b', 'H63B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000063a02', '30000000-0000-0000-0000-000000063a02', 'B63', 'B63');
do $$ begin
  -- công ty thuộc HST khác
  assert pg_temp.loi($q$insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, cong_ty_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
    values ('30000000-0000-0000-0000-000000063a01', '10000000-0000-0000-0000-000000063a02', '20000000-0000-0000-0000-000000063a06', true, 'lệch công ty', '20000000-0000-0000-0000-000000063a02')$q$) like '23503:%de_nghi_khoa_cong_ty_cung_hst%',
    'cho chèn đề nghị có công ty khác HST';
  -- nhân viên đích thuộc HST khác
  assert pg_temp.loi($q$insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
    values ('30000000-0000-0000-0000-000000063a02', '20000000-0000-0000-0000-000000063a06', true, 'lệch nhân viên', '20000000-0000-0000-0000-000000063a02')$q$) like '23503:%de_nghi_khoa_nv_cung_hst%',
    'cho chèn đề nghị có nhân viên đích khác HST';
  -- cùng HST (có và không có công ty): chèn được
  assert pg_temp.loi($q$insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, cong_ty_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
    values ('30000000-0000-0000-0000-000000063a01', null, '20000000-0000-0000-0000-000000063a06', true, 'cùng HST, không công ty', '20000000-0000-0000-0000-000000063a02'),
           ('30000000-0000-0000-0000-000000063a01', '10000000-0000-0000-0000-000000063a01', '20000000-0000-0000-0000-000000063a05', true, 'cùng HST, có công ty', '20000000-0000-0000-0000-000000063a02')$q$) is null,
    'dòng hợp lệ bị chặn nhầm';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
