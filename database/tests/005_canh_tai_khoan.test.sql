-- Kiểm 005: nhân sự không quản lý được tài khoản của quản trị; không tự khoá mình. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000005a1', 'qh@t.local'), ('00000000-0000-0000-0000-0000000005a2', 'ns@t.local'),
  ('00000000-0000-0000-0000-0000000005a3', 'qt@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000005a1', 'h-005', 'H');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-0000000005a1', '30000000-0000-0000-0000-0000000005a1', 'A', 'A');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-0000000005a1', '30000000-0000-0000-0000-0000000005a1', '00000000-0000-0000-0000-0000000005a1', 'QT HST'),
  ('20000000-0000-0000-0000-0000000005a2', '30000000-0000-0000-0000-0000000005a1', '00000000-0000-0000-0000-0000000005a2', 'Nhân sự'),
  ('20000000-0000-0000-0000-0000000005a3', '30000000-0000-0000-0000-0000000005a1', '00000000-0000-0000-0000-0000000005a3', 'QT công ty'),
  ('20000000-0000-0000-0000-0000000005a4', '30000000-0000-0000-0000-0000000005a1', null, 'Nhân viên');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-0000000005a1', '20000000-0000-0000-0000-0000000005a1');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro) values
  ('20000000-0000-0000-0000-0000000005a1', '10000000-0000-0000-0000-0000000005a1', 'quan_tri'),
  ('20000000-0000-0000-0000-0000000005a2', '10000000-0000-0000-0000-0000000005a1', 'nhan_su'),
  ('20000000-0000-0000-0000-0000000005a3', '10000000-0000-0000-0000-0000000005a1', 'quan_tri'),
  ('20000000-0000-0000-0000-0000000005a4', '10000000-0000-0000-0000-0000000005a1', 'nhan_vien');

select pg_temp.la('00000000-0000-0000-0000-0000000005a2');  -- Nhân sự
do $$ begin
  assert public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-0000000005a4'), 'nhân sự quản lý được tài khoản nhân viên';
  assert not public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-0000000005a1'), 'nhân sự KHÔNG đụng được quản trị HST';
  assert not public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-0000000005a3'), 'nhân sự KHÔNG đụng được quản trị công ty';
  assert not public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-0000000005a2'), 'không tự quản lý tài khoản mình';
  begin
    perform public.dat_khoa_tai_khoan('20000000-0000-0000-0000-0000000005a1', true);
    raise exception 'LỖI: nhân sự khoá được quản trị HST';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-0000000005a3');  -- Quản trị công ty
do $$ begin
  assert not public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-0000000005a1'), 'QT công ty KHÔNG đụng được QT HST';
  -- 591: khoá một mình bằng dat_khoa_tai_khoan đã đóng với client; QT công ty chỉ đề nghị được (người khác duyệt: test 591)
  perform public.de_nghi_khoa_tai_khoan('20000000-0000-0000-0000-0000000005a4', true, 'Kiểm 005');
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-0000000005a1');  -- Quản trị HST
do $$ begin
  assert public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-0000000005a3'), 'QT HST quản lý được QT công ty';
end $$;
reset role;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
