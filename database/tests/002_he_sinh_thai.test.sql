-- Kiểm 002: cách ly giữa hai hệ sinh thái, quản trị hệ sinh thái, khu vực đúng công ty.
-- Chạy trong transaction rồi ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- H1: công ty A, B. H2: công ty C.
-- qh1 = quản trị hệ sinh thái H1 (không là thành viên công ty nào); na = nhân viên A; qc = quản trị công ty C (H2).
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000a1', 'qh1@test.local'),
  ('00000000-0000-0000-0000-0000000000a2', 'na@test.local'),
  ('00000000-0000-0000-0000-0000000000a3', 'qc@test.local');
insert into public.he_sinh_thai (id, ma, ten) values
  ('30000000-0000-0000-0000-000000000001', 'H1', 'Hệ sinh thái 1'),
  ('30000000-0000-0000-0000-000000000002', 'H2', 'Hệ sinh thái 2');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000000001', 'A', 'Công ty A'),
  ('10000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-000000000001', 'B', 'Công ty B'),
  ('10000000-0000-0000-0000-0000000000c2', '30000000-0000-0000-0000-000000000002', 'A', 'Công ty C (trùng mã A, khác HST)');
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'Hà Nội'),
  ('40000000-0000-0000-0000-0000000000c2', '10000000-0000-0000-0000-0000000000c2', 'Hà Nội');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Quản trị H1'),
  ('20000000-0000-0000-0000-0000000000a2', '30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a2', 'Nhân viên A'),
  ('20000000-0000-0000-0000-0000000000a3', '30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a3', 'Quản trị C');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-0000000000a1');
-- he_sinh_thai_id của thanh_vien tự điền từ công ty
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, khu_vuc_id, vai_tro) values
  ('20000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000a1', '40000000-0000-0000-0000-0000000000a1', 'nhan_vien'),
  ('20000000-0000-0000-0000-0000000000a3', '10000000-0000-0000-0000-0000000000c2', null, 'quan_tri');

-- ── Ràng buộc DB: không nối chéo hệ sinh thái, kể cả khi chạy bằng quyền cao nhất ──
do $$ begin
  assert (select he_sinh_thai_id from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-0000000000a2')
         = '30000000-0000-0000-0000-000000000001', 'he_sinh_thai_id phải tự điền từ công ty';
  begin
    insert into public.thanh_vien (nhan_vien_id, cong_ty_id) values
      ('20000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000c2');
    raise exception 'LỖI: nối được nhân viên H1 vào công ty H2';
  exception when foreign_key_violation then null; end;
  begin
    insert into public.thanh_vien (nhan_vien_id, cong_ty_id, khu_vuc_id) values
      ('20000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000b1', '40000000-0000-0000-0000-0000000000a1');
    raise exception 'LỖI: gán được khu vực của công ty A cho thành viên công ty B';
  exception when foreign_key_violation then null; end;
  begin
    update public.thanh_vien set he_sinh_thai_id = '30000000-0000-0000-0000-000000000002'
    where nhan_vien_id = '20000000-0000-0000-0000-0000000000a2';
    assert (select he_sinh_thai_id from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-0000000000a2')
           = '30000000-0000-0000-0000-000000000001', 'không được tự đổi he_sinh_thai_id';
  end;
end $$;

-- ── Quản trị H1: thấy A và B, không thấy C; thêm được người vào B; không đụng được H2 ──
select pg_temp.la('00000000-0000-0000-0000-0000000000a1');
do $$ begin
  assert (select count(*) from public.cong_ty where loai = 'cong_ty') = 2, 'QT H1 thấy đúng 2 công ty của H1';
  assert (select count(*) from public.cong_ty where loai = 'chung') = 1, 'cộng đơn vị Marketing chung của H1 (031)';
  assert (select count(*) from public.he_sinh_thai) = 1, 'QT H1 chỉ thấy H1';
  assert not exists (select 1 from public.nhan_vien where he_sinh_thai_id = '30000000-0000-0000-0000-000000000002'),
    'QT H1 không thấy nhân viên H2';
  assert (select count(*) from public.khu_vuc) = 1, 'QT H1 chỉ thấy khu vực của H1';
  perform public.tao_nhan_vien('10000000-0000-0000-0000-0000000000b1', 'Người mới B');
  perform public.tao_cong_ty('30000000-0000-0000-0000-000000000001', 'D', 'Công ty D');
  begin
    perform public.tao_nhan_vien('10000000-0000-0000-0000-0000000000c2', 'Lén vào H2');
    raise exception 'LỖI: QT H1 thêm được người vào công ty H2';
  exception when insufficient_privilege then null; end;
  begin
    perform public.tao_cong_ty('30000000-0000-0000-0000-000000000002', 'X', 'Lén mở công ty H2');
    raise exception 'LỖI: QT H1 mở được công ty trong H2';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Quản trị công ty C (H2): chỉ thấy H2 ──
select pg_temp.la('00000000-0000-0000-0000-0000000000a3');
do $$ begin
  assert (select count(*) from public.cong_ty) = 1, 'QT C chỉ thấy công ty C';
  assert not exists (select 1 from public.nhan_vien where he_sinh_thai_id = '30000000-0000-0000-0000-000000000001'),
    'QT C không thấy ai của H1';
  begin
    perform public.tao_cong_ty('30000000-0000-0000-0000-000000000002', 'Y', 'QT công ty tự mở công ty');
    raise exception 'LỖI: quản trị công ty mở được công ty mới';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Nhân viên A: chỉ thấy công ty A ──
select pg_temp.la('00000000-0000-0000-0000-0000000000a2');
do $$ begin
  assert (select count(*) from public.cong_ty) = 1, 'NV A chỉ thấy công ty A';
  assert (select count(*) from public.quan_tri_he_sinh_thai) = 0, 'NV A không xem được danh sách quản trị HST';
end $$;
reset role;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
