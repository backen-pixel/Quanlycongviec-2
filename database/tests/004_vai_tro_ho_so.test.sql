-- Kiểm 004: vai trò tách theo HST, quản lý vai trò, hồ sơ mở rộng, chuyển công tác, chức danh, khoá tài khoản,
-- workspace chỉ service gọi, grant theo cột. Chạy rồi ROLLBACK.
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

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000004a1', 'qh1@t.local'),   -- quản trị HST H1
  ('00000000-0000-0000-0000-0000000004a2', 'ns1@t.local'),   -- nhân sự công ty A (H1)
  ('00000000-0000-0000-0000-0000000004a3', 'ns2@t.local');   -- nhân sự công ty C (H2)
insert into public.he_sinh_thai (id, ma, ten) values
  ('30000000-0000-0000-0000-0000000004a1', 'h1-004', 'H1'),
  ('30000000-0000-0000-0000-0000000004a2', 'h2-004', 'H2');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-0000000004a1', '30000000-0000-0000-0000-0000000004a1', 'A', 'A'),
  ('10000000-0000-0000-0000-0000000004c2', '30000000-0000-0000-0000-0000000004a2', 'C', 'C');
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('50000000-0000-0000-0000-0000000004a1', '10000000-0000-0000-0000-0000000004a1', 'KD'),
  ('50000000-0000-0000-0000-0000000004a2', '10000000-0000-0000-0000-0000000004a1', 'TK');
insert into public.chuc_danh (id, cong_ty_id, ten) values ('60000000-0000-0000-0000-0000000004a1', '10000000-0000-0000-0000-0000000004a1', 'KTS');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-0000000004a1', '30000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000004a1', 'QT H1'),
  ('20000000-0000-0000-0000-0000000004a2', '30000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000004a2', 'NS A'),
  ('20000000-0000-0000-0000-0000000004a3', '30000000-0000-0000-0000-0000000004a2', '00000000-0000-0000-0000-0000000004a3', 'NS C'),
  ('20000000-0000-0000-0000-0000000004a4', '30000000-0000-0000-0000-0000000004a1', null, 'NV A');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-0000000004a1', '20000000-0000-0000-0000-0000000004a1');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, chuc_danh_id, phong_ban_id) values
  ('20000000-0000-0000-0000-0000000004a2', '10000000-0000-0000-0000-0000000004a1', 'nhan_su', '2024-01-01', null, null),
  ('20000000-0000-0000-0000-0000000004a3', '10000000-0000-0000-0000-0000000004c2', 'nhan_su', '2024-01-01', null, null),
  ('20000000-0000-0000-0000-0000000004a4', '10000000-0000-0000-0000-0000000004a1', 'nhan_vien', '2024-01-01',
   '60000000-0000-0000-0000-0000000004a1', '50000000-0000-0000-0000-0000000004a1');

do $$ begin
  assert (select count(*) from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-0000000004a1') = 12, 'HST mới tự có 12 vai trò mẫu (020: thêm 3 cấp quản lý; 261: quản đốc + thợ xưởng; 263: điều phối VC + đội lắp; 264: mua hàng + thủ kho)';
  assert (select count(*) from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-0000000004a2' and vai_tro = 'nhan_su') = 7,
    'nhân sự mẫu có 7 quyền (gồm duyệt nghỉ, tính lương)';
end $$;

-- ── Quản trị H1 bỏ quyền xem lương của vai Nhân sự TRONG H1 ──
select pg_temp.la('00000000-0000-0000-0000-0000000004a1');
do $$ begin
  perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000004a1', 'nhan_su', '{"nhan_vien.xem": "cong_ty", "nhan_vien.them": "cong_ty", "nhan_vien.sua": "cong_ty"}', 'Thử ma trận 366');
  perform pg_temp.luu_vai_tro('30000000-0000-0000-0000-0000000004a1', 'ke_toan', 'Kế toán', 'Xem lương', 'Thử ma trận 366');
  perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000004a1', 'ke_toan', '{"nhan_vien.xem_rieng_tu": "cong_ty"}', 'Thử ma trận 366');
  begin
    perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000004a2', 'nhan_su', '{}');
    raise exception 'LỖI: quản trị H1 sửa được vai trò của H2';
  exception when insufficient_privilege then null; end;
  begin
    perform pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-0000000004a1', 'quan_tri', '{}');
    raise exception 'LỖI: tước được quyền của vai Quản trị';
  exception when raise_exception then null; end;
  begin
    perform pg_temp.xoa_vai_tro('30000000-0000-0000-0000-0000000004a1', 'nhan_vien');
    raise exception 'LỖI: xoá được vai trò mặc định';
  exception when raise_exception then null; end;
  perform pg_temp.xoa_vai_tro('30000000-0000-0000-0000-0000000004a1', 'ke_toan', 'Thử ma trận 366');
  assert exists (select 1 from public.nhat_ky where bang = 'vai_tro_quyen' and he_sinh_thai_id = '30000000-0000-0000-0000-0000000004a1'),
    'đổi quyền phải vào nhật ký, QT HST xem được';
end $$;
reset role;

-- ── Nhân sự A (H1) mất quyền xem lương; nhân sự C (H2) vẫn còn ──
select pg_temp.la('00000000-0000-0000-0000-0000000004a2');
do $$ begin
  assert not public.co_quyen('10000000-0000-0000-0000-0000000004a1', 'nhan_vien.xem_rieng_tu'), 'NS A đã mất quyền xem lương';
  assert public.co_quyen('10000000-0000-0000-0000-0000000004a1', 'nhan_vien.sua'), 'NS A còn quyền sửa';
  begin
    perform pg_temp.luu_vai_tro('30000000-0000-0000-0000-0000000004a1', 'x', 'X');
    raise exception 'LỖI: nhân sự tạo được vai trò';
  exception when insufficient_privilege then null; end;
  -- grant theo cột: không đổi được he_sinh_thai_id của công ty / cong_ty_id của phòng ban
  begin
    update public.cong_ty set he_sinh_thai_id = '30000000-0000-0000-0000-0000000004a2';
    raise exception 'LỖI: client đổi được hệ sinh thái của công ty';
  exception when insufficient_privilege then null; end;
  begin
    update public.thanh_vien set nhan_vien_id = '20000000-0000-0000-0000-0000000004a2';
    raise exception 'LỖI: client đổi được nhan_vien_id của dòng thành viên';
  exception when insufficient_privilege then null; end;
  -- chuyển công tác: đóng dòng cũ, mở dòng mới, có lý do
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-0000000004a4', '10000000-0000-0000-0000-0000000004a1',
    '50000000-0000-0000-0000-0000000004a2', null, '60000000-0000-0000-0000-0000000004a1', 'nhan_vien', '20000000-0000-0000-0000-0000000004a2',
    '2026-01-01', 'Điều chuyển theo QĐ 01');
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-0000000004a4') = 2, 'có 2 mốc công tác';
  assert (select den_ngay from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-0000000004a4' and tu_ngay = '2024-01-01') = '2025-12-31',
    'dòng cũ kết thúc hôm trước';
  assert (select quan_ly from public.v_nhan_vien where id = '20000000-0000-0000-0000-0000000004a4') = 'NS A', 'view có quản lý trực tiếp';
  assert exists (select 1 from public.nhat_ky where bang = 'thanh_vien' and ly_do = 'Điều chuyển theo QĐ 01'), 'lý do vào nhật ký';
end $$;

-- ── Nhân sự C (H2) vẫn còn quyền xem lương (H2 không bị ảnh hưởng) ──
select pg_temp.la('00000000-0000-0000-0000-0000000004a3');
do $$ begin
  assert public.co_quyen('10000000-0000-0000-0000-0000000004c2', 'nhan_vien.xem_rieng_tu'), 'H2 không bị ảnh hưởng khi H1 sửa vai trò';
  begin
    perform public.tao_workspace(gen_random_uuid(), 'x', 'X', null, null, null, null, 'X', 'x@x', null);
    raise exception 'LỖI: người dùng thường gọi được tao_workspace';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── QT H1: hồ sơ mở rộng + thông tin riêng ghi một phần, nhật ký không chứa giá trị ──
select pg_temp.la('00000000-0000-0000-0000-0000000004a1');
do $$ declare v_id uuid; r record; begin
  v_id := public.tao_nhan_vien('10000000-0000-0000-0000-0000000004a1', 'Người Wizard', p_ngay_vao => '2026-11-01',
    p_ho_so => '{"gioi_tinh":"nu","quoc_tich":"Việt Nam","ngay_sinh":"1995-05-05"}',
    p_rieng_tu => '{"luong":30000000,"cccd":"001095000111","so_tai_khoan":"999888777","loai_hop_dong":"thu_viec"}');
  assert (public.xem_ho_so_ca_nhan(v_id) ->> 'gioi_tinh') = 'nu', 'lưu hồ sơ mở rộng';  -- 351: cột đọc qua hàm, không qua bảng
  perform public.ghi_rieng_tu(v_id, '{"ngan_hang":"VCB"}');
  r := public.xem_rieng_tu(v_id);
  assert r.luong = 30000000 and r.ngan_hang = 'VCB' and r.cccd = '001095000111', 'ghi một phần không xoá cột khác';
  assert not exists (select 1 from public.nhat_ky where bang = 'nhan_vien_rieng_tu' and nhan_vien_id = v_id
                     and (sau::text like '%001095000111%' or sau::text like '%999888777%' or sau::text like '%30000000%')),
    'nhật ký không chứa CCCD / số tài khoản / lương';
  perform public.xac_nhan_chinh_thuc(v_id);
  assert (select trang_thai from public.nhan_vien where id = v_id) = 'chinh_thuc', 'xác nhận chính thức';
  -- chức danh: không ngừng được khi còn người giữ; bắt buộc lý do
  begin
    perform public.luu_chuc_danh('60000000-0000-0000-0000-0000000004a1', null, 'KTS', null, null, null, false, 'thử');
    raise exception 'LỖI: ngừng được chức danh còn người giữ';
  exception when raise_exception then null; end;
  begin
    perform public.luu_chuc_danh(null, '10000000-0000-0000-0000-0000000004a1', 'Mới', 'Kỹ thuật', 'T-1', 1, true, '  ');
    raise exception 'LỖI: tạo chức danh không cần lý do';
  exception when raise_exception then null; end;
  perform public.luu_chuc_danh(null, '10000000-0000-0000-0000-0000000004a1', 'Mới', 'Kỹ thuật', 'T-1', 1, true, 'Mở vị trí');
end $$;
reset role;

-- ── Khoá tài khoản: mất danh tính ngay ──
update public.nhan_vien set tai_khoan_bi_khoa = true where id = '20000000-0000-0000-0000-0000000004a2';
select pg_temp.la('00000000-0000-0000-0000-0000000004a2');
do $$ begin
  assert public.toi() is null, 'tài khoản bị khoá không còn danh tính';
  assert (select count(*) from public.nhan_vien) = 0, 'tài khoản bị khoá không thấy ai';
end $$;
reset role;

-- ── Workspace bằng service: tạo đủ HST + công ty + quản trị + vai trò ──
insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000004b1', 'ws@t.local');
set local role service_role;
do $$ declare v_hst uuid; begin
  v_hst := public.tao_workspace('00000000-0000-0000-0000-0000000004b1', 'ws-004', 'Workspace Thử', '0101', '1-50', 'Nội thất',
                                array['hrm'], 'Chủ WS', 'ws@t.local', null);
  assert (select count(*) from public.vai_tro where he_sinh_thai_id = v_hst) = 12, 'workspace có 12 vai trò mẫu';
  assert exists (select 1 from public.quan_tri_he_sinh_thai q join public.nhan_vien n on n.id = q.nhan_vien_id
                 where q.he_sinh_thai_id = v_hst and n.auth_user_id = '00000000-0000-0000-0000-0000000004b1'), 'người đăng ký là quản trị HST';
end $$;
reset role;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
