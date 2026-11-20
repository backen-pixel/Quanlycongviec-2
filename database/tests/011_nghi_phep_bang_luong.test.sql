-- Kiểm 011: lịch làm việc, ngày lễ, đơn nghỉ, bảng lương. Chạy rồi ROLLBACK.
begin;

-- 367 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
-- mỗi lần gọi một request_id mới, version = bản hiện tại (đọc bỏ qua RLS). Luật cũ được kiểm y như trước.
create function pg_temp.k7_vk(p_ky uuid) returns int language sql security definer as $k7$ select version from public.ky_luong where id = p_ky $k7$;
create function pg_temp.k7_vkt(p_ct uuid, p_thang date) returns int language sql security definer as $k7$
  select version from public.ky_luong where cong_ty_id = p_ct and thang = date_trunc('month', p_thang)::date $k7$;
create function pg_temp.k7_vp(p_id uuid) returns int language sql security definer as $k7$ select version from public.phieu_luong where id = p_id $k7$;
create function pg_temp.tinh_ky_luong(p_ct uuid, p_thang date, p_lay boolean default false) returns uuid language sql as $k7$
  select (public.tinh_ky_luong(gen_random_uuid(), p_ct, p_thang, pg_temp.k7_vkt(p_ct, p_thang), p_lay) ->> 'id')::uuid $k7$;
create function pg_temp.sua_phieu_luong(p_id uuid, p_du jsonb) returns void language plpgsql as $k7$
begin perform public.sua_phieu_luong(gen_random_uuid(), p_id, pg_temp.k7_vp(p_id), p_du); end $k7$;
create function pg_temp.chot_ky_luong(p_ky uuid) returns void language plpgsql as $k7$
begin perform public.chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky)); end $k7$;
create function pg_temp.mo_chot_ky_luong(p_ky uuid, p_ly_do text) returns void language plpgsql as $k7$
begin perform public.mo_chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky), p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000011a01', 'qt11@t.local'), ('00000000-0000-0000-0000-000000011a02', 'ns11@t.local'),
  ('00000000-0000-0000-0000-000000011a03', 'nv11a@t.local'), ('00000000-0000-0000-0000-000000011a04', 'nv11b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000011a01', 'h-011', 'H11');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000011a01', '30000000-0000-0000-0000-000000011a01', 'A11', 'A11', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000011a01', '30000000-0000-0000-0000-000000011a01', '00000000-0000-0000-0000-000000011a01', '11-QT', '2020-01-01'),
  ('20000000-0000-0000-0000-000000011a02', '30000000-0000-0000-0000-000000011a01', '00000000-0000-0000-0000-000000011a02', '11-NS', '2020-01-01'),
  ('20000000-0000-0000-0000-000000011a03', '30000000-0000-0000-0000-000000011a01', '00000000-0000-0000-0000-000000011a03', '11-NV1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000011a04', '30000000-0000-0000-0000-000000011a01', '00000000-0000-0000-0000-000000011a04', '11-NV2', '2026-11-16');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000011a01', '10000000-0000-0000-0000-000000011a01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000011a02', '10000000-0000-0000-0000-000000011a01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000011a03', '10000000-0000-0000-0000-000000011a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000011a04', '10000000-0000-0000-0000-000000011a01', 'nhan_vien', '2026-11-16');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values ('20000000-0000-0000-0000-000000011a03', 20000000, 20000000);
-- 050: nhân sự có phiếu và đã sửa phiếu không tự chốt được → quản trị HST (11-QT) chốt
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000011a01', '20000000-0000-0000-0000-000000011a01');

do $$ begin
  assert (select count(*) from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000011a01' and ngay < '2027-01-01') = 13, 'công ty mới tự có 13 ngày lễ mẫu 2026';
  assert (select count(*) from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000011a01' and ngay >= '2027-01-01') = 15, 'và 15 ngày lễ mẫu 2027';
  -- Tết 2027: 04–10/02 (Chủ nhật 07/02 vốn không có công) → 4,5 công thứ Hai–thứ Bảy bị trừ
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000011a01', '2027-02-01', '2027-02-14', false)
       - public.cong_trong_khoang('10000000-0000-0000-0000-000000011a01', '2027-02-01', '2027-02-14', true) = 6, 'Tết 2027 trừ 6 công (T5,T6,T7,T2,T3,T4; T7 chấm công như ngày thường — L4 050)';
  -- 11/2026 (L4 050: thứ Bảy như ngày thường): 21 ngày T2–T6 + 4 thứ Bảy = 25 công; trừ lễ 24/11 (thứ Ba) = 24
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000011a01', '2026-11-01', '2026-11-30', false) = 25, 'công chuẩn 11/2026';
  assert public.cong_trong_khoang('10000000-0000-0000-0000-000000011a01', '2026-11-01', '2026-11-30', true) = 24, 'trừ ngày lễ';
  assert public.phep_nam_quy('20000000-0000-0000-0000-000000011a03', 2026) = 12, 'đủ năm: 12 ngày';
  assert public.phep_nam_quy('20000000-0000-0000-0000-000000011a01', 2026) = 13, 'đủ 5 năm thâm niên (từ 2020): +1';
  assert public.phep_nam_quy('20000000-0000-0000-0000-000000011a04', 2026) = 2, 'vào 16/11: 2 tháng → 2 ngày';
end $$;

-- ── Nhân viên tự gửi đơn ──
select pg_temp.la('00000000-0000-0000-0000-000000011a03');
do $$ declare v_id uuid; begin
  v_id := public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'phep_nam', '2026-11-23', '2026-11-25', null, 'Về quê');
  assert (select so_ngay from public.don_nghi where id = v_id) = 2, '23–25/11 = 2 ngày (24/11 là lễ)';
  perform public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'khong_luong', '2026-11-27', '2026-11-27', 'sang', null);
  assert (public.so_du_phep('20000000-0000-0000-0000-000000011a03', 2026) ->> 'con')::numeric = 10, 'còn 10 ngày phép (2 chờ duyệt)';
  begin perform public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'phep_nam', '2026-11-25', '2026-11-26');
    raise exception 'LỖI: nhận đơn trùng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'phep_nam', '2026-11-29', '2026-11-29');
    raise exception 'LỖI: nhận đơn ngày Chủ nhật'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'viec_rieng', '2026-12-07', '2026-12-11');
    raise exception 'LỖI: việc riêng 5 ngày'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'phep_nam', '2026-12-01', '2026-12-31');
    raise exception 'LỖI: vượt quỹ phép'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.duyet_don_nghi(v_id, true);
    raise exception 'LỖI: tự duyệt'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.phieu_luong;
    raise exception 'LỖI: đọc thẳng phiếu lương'; exception when insufficient_privilege then null; end;
  begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-01');
    raise exception 'LỖI: nhân viên tính lương'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- đồng nghiệp không thấy đơn của nhau
select pg_temp.la('00000000-0000-0000-0000-000000011a04');
do $$ begin
  assert (select count(*) from public.don_nghi) = 0, 'NV2 không thấy đơn của NV1';
  begin perform public.duyet_don_nghi((select null::uuid), true);
    raise exception 'LỖI'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Nhân sự: duyệt + tính lương ──
select pg_temp.la('00000000-0000-0000-0000-000000011a02');
do $$ declare d record; v_ky uuid; p jsonb; begin
  assert (select count(*) from public.don_nghi) = 2, 'nhân sự thấy đơn trong phạm vi';
  for d in select id from public.don_nghi loop perform public.duyet_don_nghi(d.id, true, 'OK'); end loop;
  begin
    insert into public.lich_lam_viec (cong_ty_id) values ('10000000-0000-0000-0000-000000011a01');
    raise exception 'LỖI: nhân sự (không có to_chuc.sua) sửa lịch';
  exception when insufficient_privilege then null; end;

  v_ky := pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-15');
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-01') -> 'phieu') x
        where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = '20000000-0000-0000-0000-000000011a03'));
  assert (p ->> 'nghi_khong_luong')::numeric = 0.5 and (p ->> 'nghi_co_luong')::numeric = 2, 'đếm ngày nghỉ';
  assert (p ->> 'cong_huong_luong')::numeric = 24.5, 'công hưởng lương 24,5 / 25 (L4 050: T7 như ngày thường)';
  assert (p ->> 'luong_theo_cong')::numeric = 19600000, 'lương theo công ' || (p ->> 'luong_theo_cong');
  assert (p ->> 'bh_nld')::numeric = 2100000, 'BH NLĐ 10,5%';
  assert (p ->> 'bh_dn')::numeric = 4300000 and (p ->> 'kpcd')::numeric = 400000, 'BH DN 21,5% + KPCĐ 2%';
  assert (p ->> 'thue_tncn')::numeric = 100000, 'thuế ' || (p ->> 'thue_tncn');
  assert (p ->> 'thuc_linh')::numeric = 17400000, 'thực lĩnh ' || (p ->> 'thuc_linh');

  perform pg_temp.sua_phieu_luong((p ->> 'id')::uuid, '{"thuong": 1000000}');
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-01') -> 'phieu') x
        where x ->> 'id' = p ->> 'id');
  assert (p ->> 'thue_tncn')::numeric = 150000 and (p ->> 'thuc_linh')::numeric = 18350000, 'thưởng chịu thuế ' || (p ->> 'thuc_linh');

  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-01') -> 'phieu') x
        where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = '20000000-0000-0000-0000-000000011a04'));
  assert (p ->> 'cong_lam_viec')::numeric = 13, 'vào giữa tháng: 13 công từ 16/11 (T2–T7, trừ CN 22 và 29)';
  assert p -> 'canh_bao' ? 'Chưa có lương thoả thuận', 'cảnh báo thiếu lương';

  perform pg_temp.la('00000000-0000-0000-0000-000000011a01');   -- 050: quản trị HST chốt
  perform pg_temp.chot_ky_luong(v_ky);
  perform pg_temp.la('00000000-0000-0000-0000-000000011a02');
  begin perform pg_temp.sua_phieu_luong((p ->> 'id')::uuid, '{"thuong": 1}');
    raise exception 'LỖI: sửa kỳ đã chốt'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-01');
    raise exception 'LỖI: tính lại kỳ đã chốt'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform pg_temp.mo_chot_ky_luong(v_ky, 'sai');
    raise exception 'LỖI: nhân sự mở khoá'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Sau khi chốt: nhân viên thấy phiếu của mình, không gửi đơn vào tháng đã chốt ──
select pg_temp.la('00000000-0000-0000-0000-000000011a03');
do $$ begin
  assert jsonb_array_length(public.phieu_luong_cua_toi()) = 1, 'thấy phiếu lương đã chốt của mình';
  begin perform public.gui_don_nghi('10000000-0000-0000-0000-000000011a01', 'khong_luong', '2026-11-30', '2026-11-30');
    raise exception 'LỖI: gửi đơn vào tháng đã chốt'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.xem_ky_luong('10000000-0000-0000-0000-000000011a01', '2026-11-01');
    raise exception 'LỖI: nhân viên mở bảng lương'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Quản trị công ty: sửa lịch, luật 48 giờ/tuần ──
select pg_temp.la('00000000-0000-0000-0000-000000011a01');
do $$ begin
  begin
    insert into public.lich_lam_viec (cong_ty_id, cong_ngay) values ('10000000-0000-0000-0000-000000011a01', '{1,1,1,1,1,1,1}');
    raise exception 'LỖI: nhận lịch 56 giờ/tuần';
  exception when check_violation then null; end;
  insert into public.lich_lam_viec (cong_ty_id, cong_ngay) values ('10000000-0000-0000-0000-000000011a01', '{0,1,1,1,1,1,1}');  -- 48 giờ
  insert into public.ngay_le (cong_ty_id, ngay, ten) values ('10000000-0000-0000-0000-000000011a01', '2026-12-31', 'Nghỉ cuối năm');
end $$;
reset role;

do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'bang_luong' and hanh_dong = 'XEM'), 'mở bảng lương có nhật ký';
  assert exists (select 1 from public.nhat_ky where bang = 'ky_luong' and hanh_dong = 'CHOT'), 'chốt có nhật ký';
end $$;

\echo TAT CA KIEM DAT
rollback;
