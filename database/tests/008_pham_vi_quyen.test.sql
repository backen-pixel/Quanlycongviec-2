-- Kiểm 008: phạm vi quyền (cá nhân / người mình quản lý / phòng ban / khu vực / toàn công ty). Chạy rồi ROLLBACK.
begin;

-- 367 K7b: 4 cửa đổi ma trận quyền đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký 366 cho test này:
-- mỗi lần gọi một request_id mới, version = phiên bản ma trận hiện tại của HST (đọc bỏ qua RLS). Luật 366 được kiểm y như trước.
create function pg_temp.k7_vm(p_hst uuid) returns int language sql security definer as $k7$
  select coalesce(max(so_phien_ban), 0) from public.ma_tran_phien_ban where he_sinh_thai_id = p_hst $k7$;
create function pg_temp.luu_vai_tro(p_hst uuid, p_ma text, p_ten text, p_mo_ta text default null, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.luu_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_ten, p_mo_ta, p_ly_do); end $k7$;
create function pg_temp.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.dat_quyen_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_quyen, p_ly_do); end $k7$;
create function pg_temp.xoa_vai_tro(p_hst uuid, p_ma text, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.xoa_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_ly_do); end $k7$;
create function pg_temp.dat_quyen_rieng(p_nv uuid, p_cong_ty uuid, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.dat_quyen_rieng(gen_random_uuid(), p_nv, p_cong_ty,
  pg_temp.k7_vm((select he_sinh_thai_id from public.cong_ty where id = p_cong_ty)), p_quyen, p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- số hồ sơ người đang đăng nhập thấy trong công ty A
create function pg_temp.thay() returns int language sql as $$
  select count(*)::int from public.nhan_vien where ho_ten like '8-%';
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000008a1', 'qt8@t.local'),
  ('00000000-0000-0000-0000-0000000008a2', 'ns8@t.local'),
  ('00000000-0000-0000-0000-0000000008a3', 'tp8@t.local'),
  ('00000000-0000-0000-0000-0000000008a4', 'nv8@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000008a1', 'h-008', 'H8');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-0000000008a1', '30000000-0000-0000-0000-0000000008a1', 'A8', 'A8');
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('50000000-0000-0000-0000-0000000008a1', '10000000-0000-0000-0000-0000000008a1', 'KD'),
  ('50000000-0000-0000-0000-0000000008a2', '10000000-0000-0000-0000-0000000008a1', 'TK');
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-0000000008a1', '10000000-0000-0000-0000-0000000008a1', 'HN'),
  ('40000000-0000-0000-0000-0000000008a2', '10000000-0000-0000-0000-0000000008a1', 'HCM');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-0000000008a1', '30000000-0000-0000-0000-0000000008a1', '00000000-0000-0000-0000-0000000008a1', '8-QT'),
  ('20000000-0000-0000-0000-0000000008a2', '30000000-0000-0000-0000-0000000008a1', '00000000-0000-0000-0000-0000000008a2', '8-NS'),
  ('20000000-0000-0000-0000-0000000008a3', '30000000-0000-0000-0000-0000000008a1', '00000000-0000-0000-0000-0000000008a3', '8-TP'),
  ('20000000-0000-0000-0000-0000000008a4', '30000000-0000-0000-0000-0000000008a1', '00000000-0000-0000-0000-0000000008a4', '8-NV1'),
  ('20000000-0000-0000-0000-0000000008a5', '30000000-0000-0000-0000-0000000008a1', null, '8-NV2'),
  ('20000000-0000-0000-0000-0000000008a6', '30000000-0000-0000-0000-0000000008a1', null, '8-NV3');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-0000000008a1', '20000000-0000-0000-0000-0000000008a1');

-- QT HST tạo vai "trưởng phòng" trước khi gán
select pg_temp.la('00000000-0000-0000-0000-0000000008a1');
do $$ begin
  perform pg_temp.luu_vai_tro('30000000-0000-0000-0000-0000000008a1', 'truong_phong', 'Trưởng phòng', null, 'Thử ma trận 366');
  perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000008a1', 'truong_phong',
    '{"nhan_vien.xem": "phong_ban", "nhan_vien.sua": "phong_ban", "nhan_vien.xem_rieng_tu": "tham_gia", "nhat_ky.xem": "cong_ty"}', 'Thử ma trận 366');
  begin
    perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000008a1', 'truong_phong', '{"to_chuc.sua": "phong_ban"}');
    raise exception 'LỖI: quyền cấp công ty nhận phạm vi phòng ban';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin
    perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000008a1', 'truong_phong', '{"khong.co": "cong_ty"}');
    raise exception 'LỖI: nhận mã quyền lạ';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;

-- TP và NV1, NV3 ở KD (NV1 do TP quản lý); NV2 ở TK. Khu vực: TP, NV2 ở HN; NV1, NV3 ở HCM.
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, phong_ban_id, khu_vuc_id, quan_ly_id) values
  ('20000000-0000-0000-0000-0000000008a1', '10000000-0000-0000-0000-0000000008a1', 'quan_tri', '2024-01-01', null, null, null),
  ('20000000-0000-0000-0000-0000000008a2', '10000000-0000-0000-0000-0000000008a1', 'nhan_su', '2024-01-01', null, null, null),
  ('20000000-0000-0000-0000-0000000008a3', '10000000-0000-0000-0000-0000000008a1', 'truong_phong', '2024-01-01',
   '50000000-0000-0000-0000-0000000008a1', '40000000-0000-0000-0000-0000000008a1', null),
  ('20000000-0000-0000-0000-0000000008a4', '10000000-0000-0000-0000-0000000008a1', 'nhan_vien', '2024-01-01',
   '50000000-0000-0000-0000-0000000008a1', '40000000-0000-0000-0000-0000000008a2', '20000000-0000-0000-0000-0000000008a3'),
  ('20000000-0000-0000-0000-0000000008a5', '10000000-0000-0000-0000-0000000008a1', 'nhan_vien', '2024-01-01',
   '50000000-0000-0000-0000-0000000008a2', '40000000-0000-0000-0000-0000000008a1', null),
  ('20000000-0000-0000-0000-0000000008a6', '10000000-0000-0000-0000-0000000008a1', 'nhan_vien', '2024-01-01',
   '50000000-0000-0000-0000-0000000008a1', '40000000-0000-0000-0000-0000000008a2', null);

do $$ begin
  assert exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-0000000008a1'
                 and vai_tro = 'nhan_vien' and quyen = 'nhan_vien.xem' and pham_vi = 'cong_ty'),
    'HST mới: vai Nhân viên vẫn thấy đồng nghiệp toàn công ty (hành vi cũ giữ nguyên)';
end $$;

-- ── Nhân viên thường: vẫn thấy cả công ty; không ghi thẳng bảng thành viên ──
select pg_temp.la('00000000-0000-0000-0000-0000000008a4');
do $$ begin
  assert pg_temp.thay() = 6, 'nhân viên thường thấy cả 6 người công ty A';
  begin
    insert into public.thanh_vien (nhan_vien_id, cong_ty_id) values ('20000000-0000-0000-0000-0000000008a5', '10000000-0000-0000-0000-0000000008a1');
    raise exception 'LỖI: client ghi thẳng thanh_vien';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Trưởng phòng: phạm vi phòng ban / người mình quản lý ──
select pg_temp.la('00000000-0000-0000-0000-0000000008a3');
do $$ begin
  assert pg_temp.thay() = 3, 'TP chỉ thấy KD: bản thân, NV1, NV3 (thấy ' || pg_temp.thay() || ')';
  assert not exists (select 1 from public.nhan_vien where id = '20000000-0000-0000-0000-0000000008a5'), 'TP không thấy NV2 (phòng TK)';
  assert public.co_quyen('10000000-0000-0000-0000-0000000008a1', 'nhan_vien.sua'), 'co_quyen theo công ty: có ở phạm vi nào đó';
  assert not public.co_quyen_toan_cong_ty('10000000-0000-0000-0000-0000000008a1', 'nhan_vien.sua'), 'nhưng không phải toàn công ty';
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-0000000008a4', 'nhan_vien.xem_rieng_tu'), 'TP xem lương người mình quản lý';
  assert not public.co_quyen_tren_nv('20000000-0000-0000-0000-0000000008a6', 'nhan_vien.xem_rieng_tu'), 'không xem lương người cùng phòng mình không quản lý';
  assert (select count(*) from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-0000000008a5')) = 0, 'không có quyền gì trên NV2';
  assert (select count(*) from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-0000000008a4')) = 3, 'trên NV1: xem, sửa, xem lương';

  update public.nhan_vien set ho_ten = '8-NV2 bị sửa' where id = '20000000-0000-0000-0000-0000000008a5';
  update public.nhan_vien set ho_ten = '8-NV1 sửa' where id = '20000000-0000-0000-0000-0000000008a4';

  -- đổi chức danh trong phòng: được
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a4', '10000000-0000-0000-0000-0000000008a1',
    '50000000-0000-0000-0000-0000000008a1', '40000000-0000-0000-0000-0000000008a2', null, 'nhan_vien', '20000000-0000-0000-0000-0000000008a3',
    current_date, 'Đổi chức danh');
  begin
    perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a6', '10000000-0000-0000-0000-0000000008a1',
      '50000000-0000-0000-0000-0000000008a2', null, null, 'nhan_vien', null, current_date + 1, null);
    raise exception 'LỖI: TP đẩy người sang phòng khác';
  exception when insufficient_privilege then null; end;
  begin
    perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a5', '10000000-0000-0000-0000-0000000008a1',
      '50000000-0000-0000-0000-0000000008a1', null, null, 'nhan_vien', null, current_date + 1, null);
    raise exception 'LỖI: TP kéo người phòng khác về';
  exception when insufficient_privilege then null; end;
  begin
    perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a6', '10000000-0000-0000-0000-0000000008a1',
      '50000000-0000-0000-0000-0000000008a1', '40000000-0000-0000-0000-0000000008a2', null, 'nhan_su', null, current_date + 1, null);
    raise exception 'LỖI: TP cấp vai trò Nhân sự';
  exception when insufficient_privilege then null; end;
  begin
    perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a3', '10000000-0000-0000-0000-0000000008a1',
      '50000000-0000-0000-0000-0000000008a1', '40000000-0000-0000-0000-0000000008a1', null, 'nhan_su', null, current_date + 1, null);
    raise exception 'LỖI: TP tự đổi vai trò mình';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select ho_ten from public.nhan_vien where id = '20000000-0000-0000-0000-0000000008a5') = '8-NV2', 'RLS chặn TP sửa người ngoài phòng';
  assert (select ho_ten from public.nhan_vien where id = '20000000-0000-0000-0000-0000000008a4') = '8-NV1 sửa', 'TP sửa được người trong phòng';
end $$;

-- ── Nhân sự (toàn công ty) không tự đổi vai trò mình; đổi vai người khác được ──
select pg_temp.la('00000000-0000-0000-0000-0000000008a2');
do $$ begin
  assert pg_temp.thay() = 6, 'nhân sự thấy cả công ty';
  begin
    perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a2', '10000000-0000-0000-0000-0000000008a1',
      null, null, null, 'truong_phong', null, current_date + 1, null);
    raise exception 'LỖI: nhân sự tự đổi vai trò mình';
  exception when insufficient_privilege then null; end;
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000008a6', '10000000-0000-0000-0000-0000000008a1',
    '50000000-0000-0000-0000-0000000008a2', null, null, 'truong_phong', null, current_date + 1, 'Bổ nhiệm');
end $$;
reset role;

-- ── Đổi phạm vi sang khu vực: thấy theo khu vực, có nhật ký UPDATE ──
select pg_temp.la('00000000-0000-0000-0000-0000000008a1');
do $$ begin
  perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000008a1', 'truong_phong',
    '{"nhan_vien.xem": "khu_vuc", "nhan_vien.sua": "phong_ban", "nhan_vien.xem_rieng_tu": "tham_gia", "nhat_ky.xem": "cong_ty"}', 'Thử ma trận 366');
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-0000000008a3');
do $$ begin
  -- 020: khu vực nằm trong phòng ban — TP (KD, HN) không thấy NV2 (TK, HN) dù cùng khu vực
  assert pg_temp.thay() = 1, 'TP theo khu vực HN trong KD: chỉ bản thân (thấy ' || pg_temp.thay() || ')';
  assert not exists (select 1 from public.nhan_vien where id = '20000000-0000-0000-0000-0000000008a5'), 'không thấy NV2 khác phòng';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'vai_tro_quyen' and hanh_dong = 'UPDATE'
                 and he_sinh_thai_id = '30000000-0000-0000-0000-0000000008a1'), 'đổi phạm vi có nhật ký';
  assert exists (select 1 from public.nhat_ky where bang = 'thanh_vien' and ly_do = 'Bổ nhiệm'), 'bổ nhiệm có nhật ký';
  raise notice 'TAT CA KIEM DAT';
end $$;

rollback;
