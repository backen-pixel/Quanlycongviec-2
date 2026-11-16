-- Kiểm 001: cách ly công ty, lương riêng tư, quyền theo vai trò, nghỉ việc, nhật ký.
-- Chạy trong transaction rồi ROLLBACK — không để lại dữ liệu.
-- psql "<chuỗi kết nối>" -v ON_ERROR_STOP=1 -f database/tests/001_nhan_vien.test.sql
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- Dữ liệu: công ty A có quản trị (qa) + nhân viên (na); công ty B có quản trị (qb).
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'qa@test.local'),
  ('00000000-0000-0000-0000-00000000000b', 'na@test.local'),
  ('00000000-0000-0000-0000-00000000000c', 'qb@test.local');
-- từ 002: công ty và nhân viên phải thuộc một hệ sinh thái; A và B chung một hệ sinh thái
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000000001', 'H1', 'Hệ sinh thái 1');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-00000000000a', '30000000-0000-0000-0000-000000000001', 'A', 'Công ty A'),
  ('10000000-0000-0000-0000-00000000000b', '30000000-0000-0000-0000-000000000001', 'B', 'Công ty B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-00000000000a', '30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000a', 'Quản trị A'),
  ('20000000-0000-0000-0000-00000000000b', '30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b', 'Nhân viên A'),
  ('20000000-0000-0000-0000-00000000000c', '30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000c', 'Quản trị B');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro) values
  ('20000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', 'quan_tri'),
  ('20000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000a', 'nhan_vien'),
  ('20000000-0000-0000-0000-00000000000c', '10000000-0000-0000-0000-00000000000b', 'quan_tri');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong) values
  ('20000000-0000-0000-0000-00000000000b', 15000000);

-- ── Quản trị A ──
select pg_temp.la('00000000-0000-0000-0000-00000000000a');
do $$ begin
  assert (select count(*) from public.nhan_vien) = 2, 'QT A phải thấy đúng 2 người của A';
  assert not exists (select 1 from public.nhan_vien where ho_ten = 'Quản trị B'), 'QT A không được thấy người công ty B';
  assert (public.xem_rieng_tu('20000000-0000-0000-0000-00000000000b')).luong = 15000000, 'QT A phải xem được lương NV A';
  perform public.tao_nhan_vien('10000000-0000-0000-0000-00000000000a', 'Người mới A');
  begin
    perform public.tao_nhan_vien('10000000-0000-0000-0000-00000000000b', 'Lén thêm vào B');
    raise exception 'LỖI: QT A thêm được người vào công ty B';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Nhân viên A ──
select pg_temp.la('00000000-0000-0000-0000-00000000000b');
do $$ declare n int; begin
  assert (select count(*) from public.nhan_vien) = 3, 'NV A thấy 3 người của A';
  begin
    perform public.xem_rieng_tu('20000000-0000-0000-0000-00000000000a');
    raise exception 'LỖI: NV thường xem được lương người khác';
  exception when insufficient_privilege then null; end;
  assert (public.xem_rieng_tu('20000000-0000-0000-0000-00000000000b')).luong = 15000000, 'NV phải xem được lương của chính mình';
  update public.nhan_vien set ho_ten = 'Bị sửa' where id = '20000000-0000-0000-0000-00000000000a';
  get diagnostics n = row_count;
  assert n = 0, 'NV thường không được sửa hồ sơ người khác';
  begin
    perform 1 from public.nhan_vien_rieng_tu;
    raise exception 'LỖI: client đọc thẳng được bảng lương';
  exception when insufficient_privilege then null; end;
  begin
    perform public.tao_nhan_vien('10000000-0000-0000-0000-00000000000a', 'NV tự thêm');
    raise exception 'LỖI: NV thường thêm được nhân viên';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Quản trị B ──
select pg_temp.la('00000000-0000-0000-0000-00000000000c');
do $$ begin
  assert (select count(*) from public.nhan_vien) = 1, 'QT B chỉ thấy chính mình';
  begin
    perform public.xem_rieng_tu('20000000-0000-0000-0000-00000000000b');
    raise exception 'LỖI: QT B xem được lương người công ty A';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Nghỉ việc (B8) ──
select pg_temp.la('00000000-0000-0000-0000-00000000000a');
select public.cho_nghi_viec('20000000-0000-0000-0000-00000000000b');
do $$ begin
  assert exists (select 1 from public.nhan_vien where id = '20000000-0000-0000-0000-00000000000b' and trang_thai = 'nghi_viec'),
    'QT A vẫn tra được người đã nghỉ';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-00000000000b');
do $$ begin
  assert public.toi() is null, 'Người đã nghỉ không còn danh tính';
  assert (select count(*) from public.nhan_vien) = 0, 'Người đã nghỉ không thấy ai';
end $$;
reset role;

-- ── Nhật ký ──
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'nhan_vien_rieng_tu' and hanh_dong = 'XEM'), 'Phải ghi nhật ký lần xem lương';
  assert not exists (select 1 from public.nhat_ky where bang = 'nhan_vien_rieng_tu' and (sau::text like '%15000000%' or truoc::text like '%15000000%')),
    'Nhật ký không được chứa số lương';
  assert exists (select 1 from public.nhat_ky where bang = 'nhan_vien' and hanh_dong = 'UPDATE'
                 and sau ->> 'trang_thai' = 'nghi_viec'), 'Phải ghi nhật ký cho nghỉ việc';
end $$;

-- ── anon không đọc được gì ──
set local role anon;
do $$ begin
  begin
    perform 1 from public.nhan_vien;
    raise exception 'LỖI: anon đọc được danh sách nhân viên';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
