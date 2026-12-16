-- Kiểm 359 (Bước 1 Móng, K5): nhật ký không sửa / xoá / làm rỗng được, kể cả service_role và chủ bảng; bốn hàm ngoại lệ vẫn chạy;
-- dòng nhật ký mới của bảng có cong_ty_id phải có cong_ty_id; bỏ xoá nhật ký tự động 30 ngày. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;
-- chạy p_sql, mong bị chặn (42501) với đoạn p_doan trong thông báo
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
grant execute on function pg_temp.chan(text, text) to service_role, authenticated;

-- 01 QH quản trị HST (có tài khoản) · 02 NV đã nghỉ việc (sẽ ẩn danh)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000059a01', 'u59a1@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000059a01', 'h-359a', 'H59A');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01', 'A59', 'Công ty A59', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, email, ngay_vao, trang_thai, ngay_nghi) values
  ('20000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01', '00000000-0000-0000-0000-000000059a01', '59-QH', 'qh59@t.local', '2020-01-01', 'thu_viec', null),
  ('20000000-0000-0000-0000-000000059a02', '30000000-0000-0000-0000-000000059a01', null, '59-nghi', 'nghi59@t.local', '2020-01-01', 'nghi_viec', '2025-06-30');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000059a01', '20000000-0000-0000-0000-000000059a01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000059a01', '10000000-0000-0000-0000-000000059a01', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000059a02', '10000000-0000-0000-0000-000000059a01', 'nhan_vien', '2020-01-01', '2025-06-30');

-- hàng mẫu cho từng bảng nhật ký (chủ bảng được THÊM)
insert into public.nhat_ky_tien (he_sinh_thai_id, nhan_vien_id, bang, ban_ghi_id, cot, truoc, sau)
  values ('30000000-0000-0000-0000-000000059a01', '20000000-0000-0000-0000-000000059a01', 'nhan_vien_rieng_tu', 'x', 'so_tai_khoan', 'a', 'b');
insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, truoc, sau)
  values (1, '20000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01', '{"dan_toc": "a"}', '{"dan_toc": "b"}');
insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, truoc, sau)
  values (1, '90000000-0000-0000-0000-000000059a01', '{"tieu_de": "a"}', '{"tieu_de": "b"}');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
  values ('70000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01', '10000000-0000-0000-0000-000000059a01', 'facebook', '59001', 'Trang 59',
          (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000059a01' order by ma limit 1));
insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, viec, ket_qua, chi_tiet, luc)
  values ('30000000-0000-0000-0000-000000059a01', '10000000-0000-0000-0000-000000059a01', '70000000-0000-0000-0000-000000059a01', 'chay', 'xong', 'cũ', now() - interval '400 days');
-- luong_nhat_ky: khoá ngoại tắt tạm chỉ cho câu thêm này (dựng dữ liệu thử)
set local session_replication_role = replica;
insert into public.luong_nhat_ky (he_sinh_thai_id, luong_phien_ban_id, ban_ghi_id, nut_id, loai_nut, ket_qua)
  values ('30000000-0000-0000-0000-000000059a01', gen_random_uuid(), gen_random_uuid(), 'n1', 'viec', 'xong');
set local session_replication_role = origin;

-- ═════════════ 1. Đủ trigger trên cả 6 bảng ═════════════
do $$ declare b text; begin
  foreach b in array array['nhat_ky', 'luong_nhat_ky', 'tu_dong_nhat_ky', 'nhat_ky_tien', 'nhat_ky_ca_nhan', 'nhat_ky_ban_ghi_noi_dung'] loop
    assert exists (select 1 from pg_trigger t where t.tgrelid = ('public.' || b)::regclass and t.tgname = 'chan_sua_xoa' and not t.tgisinternal), b || ': thiếu trigger chan_sua_xoa';
    assert exists (select 1 from pg_trigger t where t.tgrelid = ('public.' || b)::regclass and t.tgname = 'chan_rong' and not t.tgisinternal), b || ': thiếu trigger chan_rong (truncate)';
  end loop;
end $$;

-- ═════════════ 2. Chủ bảng (không cờ): sửa / xoá / làm rỗng đều lỗi ═════════════
do $$ declare b text; begin
  foreach b in array array['nhat_ky', 'luong_nhat_ky', 'tu_dong_nhat_ky', 'nhat_ky_tien', 'nhat_ky_ca_nhan', 'nhat_ky_ban_ghi_noi_dung'] loop
    assert pg_temp.chan(format('update public.%I set luc = now()', b), 'Nhật ký không được sửa'), b || ': chủ bảng sửa được';
    assert pg_temp.chan(format('delete from public.%I', b), 'Nhật ký không được sửa'), b || ': chủ bảng xoá được';
    assert pg_temp.chan(format('truncate public.%I', b), 'Nhật ký không được sửa'), b || ': chủ bảng làm rỗng được';
    assert (select count(*) from (select 1 from public.nhat_ky limit 1) x) = 1, 'nhat_ky còn dòng';
  end loop;
end $$;
-- chủ bảng tự đặt cờ nhưng gọi ngoài hàm ngoại lệ: cờ chỉ có tác dụng cho role chủ (dựng dữ liệu thử); service_role đặt cờ KHÔNG qua được
select set_config('app.cho_sua_nhat_ky', '', true);

-- ═════════════ 3. service_role (cả khi tự đặt cờ) và authenticated ═════════════
select pg_temp.may();
do $$ declare b text; begin
  foreach b in array array['nhat_ky', 'luong_nhat_ky', 'tu_dong_nhat_ky', 'nhat_ky_tien', 'nhat_ky_ca_nhan', 'nhat_ky_ban_ghi_noi_dung'] loop
    assert pg_temp.chan(format('update public.%I set luc = now()', b), 'Nhật ký không được sửa'), b || ': service_role sửa được';
    assert pg_temp.chan(format('delete from public.%I', b), 'Nhật ký không được sửa'), b || ': service_role xoá được';
    assert pg_temp.chan(format('truncate public.%I', b), 'Nhật ký không được sửa'), b || ': service_role làm rỗng được';
  end loop;
  -- service_role tự đặt cờ rồi sửa: current_user vẫn là service_role → vẫn lỗi
  perform set_config('app.cho_sua_nhat_ky', '1', true);
  assert pg_temp.chan('update public.nhat_ky set luc = now()', 'Nhật ký không được sửa'), 'service_role tự đặt cờ rồi sửa được nhat_ky';
  assert pg_temp.chan('delete from public.tu_dong_nhat_ky', 'Nhật ký không được sửa'), 'service_role tự đặt cờ rồi xoá được tu_dong_nhat_ky';
  assert pg_temp.chan('truncate public.nhat_ky', 'Nhật ký không được sửa'), 'service_role tự đặt cờ rồi làm rỗng được nhat_ky';
  perform set_config('app.cho_sua_nhat_ky', '', true);
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000059a01');
do $$ declare b text; begin
  perform set_config('app.cho_sua_nhat_ky', '1', true);   -- client tự đặt cờ: vô tác dụng
  foreach b in array array['nhat_ky', 'luong_nhat_ky', 'tu_dong_nhat_ky', 'nhat_ky_tien', 'nhat_ky_ca_nhan', 'nhat_ky_ban_ghi_noi_dung'] loop
    begin execute format('update public.%I set luc = now()', b); raise exception 'LỖI: authenticated sửa được %', b;   -- bị chặn bởi quyền hoặc trigger (cùng mã 42501)
    exception when insufficient_privilege then null; end;
    begin execute format('delete from public.%I', b); raise exception 'LỖI: authenticated xoá được %', b;
    exception when insufficient_privilege then null; end;
  end loop;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.tu_dong_nhat_ky) = 1 and (select count(*) from public.nhat_ky_tien) = 1
     and (select count(*) from public.luong_nhat_ky) = 1, 'các dòng mẫu phải còn nguyên sau các lần thử';
end $$;

-- ═════════════ 4. Ngoại lệ 1: an_danh_hoa lọc được nhat_ky + xoá nhat_ky_ca_nhan, rồi nhật ký lại khoá ═════════════
-- dòng cũ có định danh (dựng như trước ẩn danh)
insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, nhan_vien_id, he_sinh_thai_id) values
  (null, 'nhan_vien', '20000000-0000-0000-0000-000000059a02', 'UPDATE', '{"ho_ten": "Cu", "email": "nghi59@t.local"}', '{"ho_ten": "Moi", "email": "nghi59@t.local"}',
   '20000000-0000-0000-0000-000000059a02', '30000000-0000-0000-0000-000000059a01');
insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, truoc, sau)
  values (1, '20000000-0000-0000-0000-000000059a02', '30000000-0000-0000-0000-000000059a01', '{"dan_toc": "a"}', '{"dan_toc": "b"}');
select pg_temp.la('00000000-0000-0000-0000-000000059a01');
do $$ begin perform public.an_danh_hoa('20000000-0000-0000-0000-000000059a02', 'Đơn yêu cầu xoá dữ liệu ngày 01/12'); end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.nhat_ky where nhan_vien_id = '20000000-0000-0000-0000-000000059a02' and bang = 'nhan_vien'
                      and (truoc ? 'ho_ten' or truoc ? 'email' or sau ? 'ho_ten' or sau ? 'email') and hanh_dong <> 'AN_DANH'), 'an_danh_hoa không lọc được nhat_ky';
  assert not exists (select 1 from public.nhat_ky_ca_nhan where nhan_vien_id = '20000000-0000-0000-0000-000000059a02'), 'an_danh_hoa không xoá được nhat_ky_ca_nhan';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = '20000000-0000-0000-0000-000000059a02' and hanh_dong = 'AN_DANH'), 'thiếu dòng AN_DANH';
  assert not exists (select 1 from public._cho_sua_nhat_ky), 'dấu giao dịch phải xoá sau an_danh_hoa';
  assert pg_temp.chan('update public.nhat_ky set luc = now()', 'Nhật ký không được sửa'), 'sau an_danh_hoa nhật ký phải khoá lại';
end $$;

-- ═════════════ 5. Ngoại lệ 2 + 3: hai hàm chuyển nhật ký cũ ═════════════
insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, nhan_vien_id, he_sinh_thai_id) values
  (null, 'nhan_vien', '20000000-0000-0000-0000-000000059a01', 'UPDATE', '{"ho_ten": "Cu", "dan_toc": "Cu"}', '{"ho_ten": "Moi", "dan_toc": "Moi"}',
   '20000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01');
insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id) values
  (null, 'ban_ghi', '90000000-0000-0000-0000-000000059a02', 'UPDATE', '{"tieu_de": "Cu", "buoc_id": "0b000000-0000-0000-0000-000000000001"}', '{"tieu_de": "Moi", "buoc_id": "0b000000-0000-0000-0000-000000000002"}',
   '10000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01');
do $$ declare n bigint; begin
  n := public.chuyen_nhat_ky_ca_nhan_cu();
  assert n = 1, 'chuyen_nhat_ky_ca_nhan_cu: số dòng ' || n;
  assert not exists (select 1 from public.nhat_ky where bang = 'nhan_vien' and ban_ghi_id = '20000000-0000-0000-0000-000000059a01' and (truoc ? 'dan_toc' or sau ? 'dan_toc')), 'chuyen_nhat_ky_ca_nhan_cu không gỡ được khoá';
  -- NGAY SAU hàm thứ nhất (trước khi gọi hàm thứ hai): dấu giao dịch đã xoá, sửa nhật ký bị chặn lại
  assert not exists (select 1 from public._cho_sua_nhat_ky), 'dấu giao dịch phải xoá ngay sau chuyen_nhat_ky_ca_nhan_cu';
  assert pg_temp.chan('update public.nhat_ky set luc = now()', 'Nhật ký không được sửa'), 'ngay sau chuyen_nhat_ky_ca_nhan_cu nhật ký phải khoá lại';
  assert pg_temp.chan('delete from public.nhat_ky', 'Nhật ký không được sửa'), 'ngay sau chuyen_nhat_ky_ca_nhan_cu xoá nhật ký phải bị chặn';
  n := public.chuyen_nhat_ky_ban_ghi_cu();
  assert n = 1, 'chuyen_nhat_ky_ban_ghi_cu: số dòng ' || n;
  assert not exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = '90000000-0000-0000-0000-000000059a02' and (truoc ? 'tieu_de' or sau ? 'tieu_de')), 'chuyen_nhat_ky_ban_ghi_cu không gỡ được khoá';
  assert not exists (select 1 from public._cho_sua_nhat_ky), 'dấu giao dịch phải xoá sau hai hàm chuyển';
  assert pg_temp.chan('delete from public.nhat_ky', 'Nhật ký không được sửa'), 'sau hàm chuyển nhật ký phải khoá lại';
end $$;

-- ═════════════ 6. Ngoại lệ 4: an_danh_khach ═════════════
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt) values
  ('50000000-0000-0000-0000-000000059a01', '30000000-0000-0000-0000-000000059a01', '10000000-0000-0000-0000-000000059a01', 'Khách Năm Chín', '0912345678');
insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, doi_tac_id, truoc, sau)
  values (1, '90000000-0000-0000-0000-000000059a03', '50000000-0000-0000-0000-000000059a01', '{"tieu_de": "Khách Năm Chín"}', '{"tieu_de": "x"}');
insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values ('30000000-0000-0000-0000-000000059a01', '10000000-0000-0000-0000-000000059a01', '70000000-0000-0000-0000-000000059a01', '50000000-0000-0000-0000-000000059a01', 'tim_sdt', 'xong', '091****678');
select pg_temp.la('00000000-0000-0000-0000-000000059a01');
do $$ begin perform public.an_danh_khach('50000000-0000-0000-0000-000000059a01', 'Đơn yêu cầu xoá dữ liệu ngày 01/12'); end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.nhat_ky_ban_ghi_noi_dung where doi_tac_id = '50000000-0000-0000-0000-000000059a01'), 'an_danh_khach không xoá được nhat_ky_ban_ghi_noi_dung';
  assert (select chi_tiet from public.tu_dong_nhat_ky where doi_tac_id = '50000000-0000-0000-0000-000000059a01') is null, 'an_danh_khach không xoá được chi_tiet của tu_dong_nhat_ky';
  assert exists (select 1 from public.nhat_ky where hanh_dong = 'AN_DANH_KHACH' and ban_ghi_id = '50000000-0000-0000-0000-000000059a01'), 'thiếu dòng AN_DANH_KHACH';
  assert not exists (select 1 from public._cho_sua_nhat_ky), 'dấu giao dịch phải xoá sau an_danh_khach';
  assert pg_temp.chan('update public.tu_dong_nhat_ky set luc = now()', 'Nhật ký không được sửa'), 'sau an_danh_khach tu_dong_nhat_ky phải khoá lại';
end $$;

-- ═════════════ 7. nhat_ky.cong_ty_id: dòng MỚI của bảng có cong_ty_id phải có ═════════════
create function pg_temp.loi23502(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false; exception when not_null_violation then return true; end $$;
do $$ begin
  -- thanh_vien có cong_ty_id NOT NULL → thiếu cong_ty_id là lỗi
  assert pg_temp.loi23502($q$insert into public.nhat_ky (bang, ban_ghi_id, hanh_dong, sau) values ('thanh_vien', 'x', 'INSERT', '{}')$q$), 'thiếu cong_ty_id (cột nguồn NOT NULL) mà vẫn ghi được';
  -- doi_tac: bản ghi nguồn có cong_ty_id → thiếu là lỗi
  assert pg_temp.loi23502($q$insert into public.nhat_ky (bang, ban_ghi_id, hanh_dong, sau) values ('doi_tac', 'x', 'UPDATE', '{"cong_ty_id": "10000000-0000-0000-0000-000000059a01"}')$q$), 'bản ghi nguồn có cong_ty_id mà dòng nhật ký thiếu vẫn ghi được';
  -- có cong_ty_id: qua
  insert into public.nhat_ky (bang, ban_ghi_id, hanh_dong, sau, cong_ty_id) values ('thanh_vien', 'x', 'INSERT', '{}', '10000000-0000-0000-0000-000000059a01');
  -- ca được phép: bảng cấp hệ sinh thái (quan_tri_he_sinh_thai: không có cột cong_ty_id), bảng không tồn tại (tai_khoan), cong_ty (có id, không có cột cong_ty_id)
  insert into public.nhat_ky (bang, ban_ghi_id, hanh_dong, he_sinh_thai_id) values ('quan_tri_he_sinh_thai', 'x', 'INSERT', '30000000-0000-0000-0000-000000059a01');
  insert into public.nhat_ky (bang, ban_ghi_id, hanh_dong) values ('tai_khoan', 'la@khong-co.local', 'DANG_NHAP_SAI');
  -- ghi_dang_nhap_sai với email lạ (không gắn HST) vẫn chạy
  perform public.ghi_dang_nhap_sai('la59@khong-co.local', '1.2.3.4', 'may', 'sai_mat_khau');
  assert exists (select 1 from public.nhat_ky where bang = 'tai_khoan' and ban_ghi_id = 'la59@khong-co.local' and cong_ty_id is null and he_sinh_thai_id is null), 'ghi_dang_nhap_sai email lạ';
  -- trigger ghi_nhat_ky thật: thêm thành viên → dòng nhật ký mang cong_ty_id
  assert exists (select 1 from public.nhat_ky where bang = 'thanh_vien' and hanh_dong = 'INSERT' and cong_ty_id = '10000000-0000-0000-0000-000000059a01'), 'ghi_nhat_ky không ghi cong_ty_id';
end $$;

-- ═════════════ 8. Bỏ xoá nhật ký tự động 30 ngày ═════════════
do $$ declare i int; begin
  assert position('delete' in lower(pg_get_functiondef('public.ghi_nk_tu_dong(public.ket_noi_kenh, uuid, uuid, text, text, text)'::regprocedure))) = 0,
    'ghi_nk_tu_dong còn câu delete';
  assert position('30 days' in pg_get_functiondef('public.ghi_nk_tu_dong(public.ket_noi_kenh, uuid, uuid, text, text, text)'::regprocedure)) = 0, 'ghi_nk_tu_dong còn mốc 30 ngày';
  -- gọi nhiều lần: dòng 400 ngày tuổi còn nguyên
  for i in 1..300 loop
    perform public.ghi_nk_tu_dong((select k from public.ket_noi_kenh k where id = '70000000-0000-0000-0000-000000059a01'), null, null, 'chay', 'xong', 'x');
  end loop;
  assert exists (select 1 from public.tu_dong_nhat_ky where chi_tiet = 'cũ' and luc < now() - interval '300 days'), 'dòng nhật ký tự động cũ bị xoá';
  assert (select count(*) from public.tu_dong_nhat_ky) >= 301, 'đếm dòng nhật ký tự động';
end $$;

-- ═════════════ 9. Hàm mới không gọi được từ client ═════════════
do $$ begin
  assert not has_function_privilege('authenticated', 'public.chan_sua_nhat_ky()', 'execute') and not has_function_privilege('anon', 'public.chan_sua_nhat_ky()', 'execute'), 'chan_sua_nhat_ky mở cho client';
  assert not has_function_privilege('authenticated', 'public.bat_cong_ty_nhat_ky()', 'execute') and not has_function_privilege('anon', 'public.bat_cong_ty_nhat_ky()', 'execute'), 'bat_cong_ty_nhat_ky mở cho client';
end $$;

rollback;
