-- Kiểm 007: bắt đổi mật khẩu chặn ở DB; đăng nhập sai chỉ service ghi; ẩn danh hoá xoá định danh + lọc nhật ký. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000007a1', 'qt@t.local'), ('00000000-0000-0000-0000-0000000007a2', 'moi@t.local'),
  ('00000000-0000-0000-0000-0000000007a3', 'ns@t.local'), ('00000000-0000-0000-0000-0000000007a4', 'nghi@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000007a1', 'h-007', 'H');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-0000000007a1', '30000000-0000-0000-0000-0000000007a1', 'A', 'A');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, email, so_dien_thoai, phai_doi_mat_khau) values
  ('20000000-0000-0000-0000-0000000007a1', '30000000-0000-0000-0000-0000000007a1', '00000000-0000-0000-0000-0000000007a1', 'Quản Trị', 'qt@t.local', null, false),
  ('20000000-0000-0000-0000-0000000007a2', '30000000-0000-0000-0000-0000000007a1', '00000000-0000-0000-0000-0000000007a2', 'Người Mới', 'moi@t.local', null, true),
  ('20000000-0000-0000-0000-0000000007a3', '30000000-0000-0000-0000-0000000007a1', '00000000-0000-0000-0000-0000000007a3', 'Nhân Sự', 'ns@t.local', null, false),
  ('20000000-0000-0000-0000-0000000007a4', '30000000-0000-0000-0000-0000000007a1', '00000000-0000-0000-0000-0000000007a4', 'Trần Văn Nghỉ', 'nghi@t.local', '0909123456', false);
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro) values
  ('20000000-0000-0000-0000-0000000007a1', '10000000-0000-0000-0000-0000000007a1', 'quan_tri'),
  ('20000000-0000-0000-0000-0000000007a2', '10000000-0000-0000-0000-0000000007a1', 'nhan_vien'),
  ('20000000-0000-0000-0000-0000000007a3', '10000000-0000-0000-0000-0000000007a1', 'nhan_su'),
  ('20000000-0000-0000-0000-0000000007a4', '10000000-0000-0000-0000-0000000007a1', 'nhan_vien');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, cccd, so_tai_khoan, dia_chi, loai_hop_dong)
  values ('20000000-0000-0000-0000-0000000007a4', 15000000, '001099000777', '123456789', 'Số 1 Phố X', 'xac_dinh_thoi_han');
-- nhật ký cũ có tên + email + IP của người sẽ ẩn danh
update public.nhan_vien set so_dien_thoai = '0909000000' where id = '20000000-0000-0000-0000-0000000007a4';
set local role service_role;
select public.ghi_dang_nhap_sai('NGHI@t.local', '1.2.3.4', 'Chrome', 'invalid_credentials');
select public.ghi_dang_nhap_sai('khong.ai@t.local', '5.6.7.8', 'Bot', 'invalid_credentials');
reset role;
do $$ begin
  assert (select nhan_vien_id from public.nhat_ky where hanh_dong = 'DANG_NHAP_SAI' and sau ->> 'ip' = '1.2.3.4') = '20000000-0000-0000-0000-0000000007a4',
    'đăng nhập sai gắn đúng nhân viên theo email (không phân biệt hoa thường)';
  assert (select he_sinh_thai_id from public.nhat_ky where hanh_dong = 'DANG_NHAP_SAI' and sau ->> 'ip' = '5.6.7.8') is null,
    'email lạ: không gắn HST nào';
end $$;

-- ── Người đang dùng mật khẩu tạm: chưa có danh tính, nhưng đọc được tình trạng và tự gỡ cờ được ──
select pg_temp.la('00000000-0000-0000-0000-0000000007a2');
do $$ begin
  assert public.toi() is null, 'mật khẩu tạm → toi() null';
  assert (select count(*) from public.nhan_vien) = 0, 'mật khẩu tạm → không đọc được dữ liệu';
  assert (public.tinh_trang_tai_khoan() ->> 'phai_doi_mat_khau')::boolean, 'tình trạng báo phải đổi mật khẩu';
  begin
    perform public.ghi_dang_nhap_sai('x@x', '', '', '');
    raise exception 'LỖI: người dùng ghi được đăng nhập sai';
  exception when insufficient_privilege then null; end;
  perform public.da_doi_mat_khau();
  assert public.toi() is not null, 'đổi xong → có danh tính';
end $$;
reset role;

-- ── Nhân sự KHÔNG ẩn danh được (quyền chỉ của quản trị) ──
update public.nhan_vien set trang_thai = 'nghi_viec', ngay_nghi = current_date where id = '20000000-0000-0000-0000-0000000007a4';
select pg_temp.la('00000000-0000-0000-0000-0000000007a3');
do $$ begin
  begin
    perform public.an_danh_hoa('20000000-0000-0000-0000-0000000007a4', 'thử');
    raise exception 'LỖI: nhân sự ẩn danh hoá được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Quản trị ẩn danh: không làm được với người đang làm; làm được với người đã nghỉ ──
select pg_temp.la('00000000-0000-0000-0000-0000000007a1');
do $$ declare v_auth uuid; r record; begin
  begin
    perform public.an_danh_hoa('20000000-0000-0000-0000-0000000007a3', 'thử');
    raise exception 'LỖI: ẩn danh được người đang làm';
  exception when raise_exception then null; end;
  begin
    perform public.an_danh_hoa('20000000-0000-0000-0000-0000000007a4', '  ');
    raise exception 'LỖI: ẩn danh không cần căn cứ';
  exception when raise_exception then null; end;
  v_auth := public.an_danh_hoa('20000000-0000-0000-0000-0000000007a4', 'Đơn yêu cầu xoá dữ liệu ngày 15/11/2026');
  assert v_auth = '00000000-0000-0000-0000-0000000007a4', 'trả về tài khoản Auth để backend xoá';
end $$;
reset role;
do $$ declare r record; begin
  select * into r from public.nhan_vien where id = '20000000-0000-0000-0000-0000000007a4';
  assert r.ho_ten like 'Nhân viên đã ẩn danh NV%' and r.email is null and r.so_dien_thoai is null and r.auth_user_id is null
         and r.da_an_danh_luc is not null and r.ngay_vao is not null, 'hồ sơ: xoá định danh, giữ ngày vào';
  assert (select luong from public.nhan_vien_rieng_tu where nhan_vien_id = r.id) = 15000000, 'giữ lương để đối chiếu sổ sách';
  assert (select cccd is null and so_tai_khoan is null and dia_chi is null from public.nhan_vien_rieng_tu where nhan_vien_id = r.id),
    'xoá CCCD / số tài khoản / địa chỉ';
  assert not exists (select 1 from public.nhat_ky where nhan_vien_id = r.id
    and (coalesce(truoc::text, '') || coalesce(sau::text, '') || ban_ghi_id) ~* 'Trần Văn Nghỉ|nghi@t.local|0909|1\.2\.3\.4'),
    'nhật ký cũ (kể cả dòng vừa sinh khi ẩn danh) không còn tên / email / SĐT / IP';
  assert exists (select 1 from public.nhat_ky where nhan_vien_id = r.id and hanh_dong = 'AN_DANH' and ly_do like 'Đơn yêu cầu%'),
    'ghi dấu vết ẩn danh kèm căn cứ';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
