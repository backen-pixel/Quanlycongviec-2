-- Kiểm chứng CHẶN số 3 (Codex hậu kiểm PR #25, commit adbfb16): tinh_ky_luong(..., p_lay_lai_ho_so => NULL).
-- Kịch bản: kỳ 10/2026 đã chốt với lương X = 20 triệu, quản trị HST mở chốt để điều chỉnh; hồ sơ X đổi thành 30 triệu.
-- Nhân sự NS (KHÔNG phải quản trị HST, có luong.tinh) gọi RPC tinh_ky_luong(cty, '2026-10-01', NULL) bằng vai authenticated.
-- ĐÚNG theo luật 050 LUONG-1: kỳ đã từng chốt chỉ quản trị HST mới lấy lại hồ sơ mới (người khác 42501, có nhật ký TINH_LAI_HO_SO)
--   → với NULL: hoặc bị từ chối 42501, hoặc coi như false và phiếu GIỮ 20 triệu. Phiếu đổi sang 30 triệu = lỗi. ROLLBACK.
begin;

-- 367 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
-- mỗi lần gọi một request_id mới, version = bản hiện tại (đọc bỏ qua RLS). Luật cũ được kiểm y như trước. (T-454: chép từ 050_chot_ky_kiem_nguon cho test 350 / zz_codex_*; chỉ đổi cách gọi, không đổi điều kiện kiểm.)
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
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
create function pg_temp.ph(p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-0000000c3a01', '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- 01 NS nhân sự (không phải quản trị HST) · 02 X nhân viên lương 20 triệu · 05 QH quản trị HST
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000c3a' || lpad(n::text, 2, '0'))::uuid, 'uc3a' || n || '@t.local'
  from generate_series(1, 5) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000c3a01', 'h-c3a', 'HC3A');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-0000000c3a01', '30000000-0000-0000-0000-0000000c3a01', 'C3A', 'C3A', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000c3a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-0000000c3a01',
       ('00000000-0000-0000-0000-0000000c3a' || lpad(n::text, 2, '0'))::uuid, 'c3a-' || n, case when n = 5 then date '2026-11-01' else date '2020-01-01' end
from generate_series(1, 5) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-0000000c3a01', '20000000-0000-0000-0000-0000000c3a05');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-0000000c3a01', '10000000-0000-0000-0000-0000000c3a01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-0000000c3a02', '10000000-0000-0000-0000-0000000c3a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-0000000c3a05', '10000000-0000-0000-0000-0000000c3a01', 'quan_tri', '2026-11-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-0000000c3a02', 20000000, 20000000);

-- Tính kỳ 10/2026 (NS) → X = 20 triệu
select pg_temp.la('00000000-0000-0000-0000-0000000c3a01');
do $$ begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c3a01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-0000000c3a02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'lần tính đầu: 20 triệu';
end $$;
reset role;

-- Quản trị HST chốt rồi mở chốt để điều chỉnh → kỳ "đã từng chốt"
select pg_temp.la('00000000-0000-0000-0000-0000000c3a05');
do $$ declare v_ky uuid; begin
  v_ky := (public.xem_ky_luong('10000000-0000-0000-0000-0000000c3a01', '2026-10-01') -> 'ky' ->> 'id')::uuid;
  perform pg_temp.chot_ky_luong(v_ky);
  perform pg_temp.mo_chot_ky_luong(v_ky, 'điều chỉnh một khoản');
end $$;
reset role;
do $$ begin
  assert (select lan_chot_dau_luc from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-0000000c3a01') is not null, 'đã từng chốt';
  assert (select trang_thai from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-0000000c3a01') = 'nhap', 'đã mở chốt';
end $$;

-- Hồ sơ hiện tại của X đổi thành 30 triệu (như tăng lương từ tháng sau), do NS sửa qua RPC ghi_rieng_tu (thao tác được phép)
select pg_temp.la('00000000-0000-0000-0000-0000000c3a01');
select public.ghi_rieng_tu('20000000-0000-0000-0000-0000000c3a02', '{"luong": 30000000, "muc_dong_bhxh": 30000000}');
reset role;
do $$ begin
  assert (select luong from public.nhan_vien_rieng_tu where nhan_vien_id = '20000000-0000-0000-0000-0000000c3a02') = 30000000, 'hồ sơ hiện tại 30 triệu';
end $$;

-- ═════ Đối chứng: các giá trị cờ khác chạy đúng ═════
select pg_temp.la('00000000-0000-0000-0000-0000000c3a01');
do $$ begin
  -- bỏ tham số (mặc định false): giữ ảnh chụp 20 triệu
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c3a01', '2026-10-01');
  assert (pg_temp.ph('20000000-0000-0000-0000-0000000c3a02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'bỏ tham số: giữ 20 triệu';
  -- false: giữ ảnh chụp 20 triệu
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c3a01', '2026-10-01', false);
  assert (pg_temp.ph('20000000-0000-0000-0000-0000000c3a02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'false: giữ 20 triệu';
  -- true: NS không phải quản trị HST → 42501
  assert pg_temp.chan(format('select pg_temp.tinh_ky_luong(%L, %L, true)', '10000000-0000-0000-0000-0000000c3a01', '2026-10-01'),
                      'chỉ quản trị hệ sinh thái'), 'true: NS phải bị từ chối 42501';
  assert (pg_temp.ph('20000000-0000-0000-0000-0000000c3a02') ->> 'luong_thoa_thuan')::numeric = 20000000, 'true bị từ chối: vẫn 20 triệu';
end $$;
reset role;

-- ═════ CHẶN 3: NS truyền NULL ═════
select pg_temp.la('00000000-0000-0000-0000-0000000c3a01');
do $$ declare v_tu_choi boolean := false; p jsonb; begin
  begin
    perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c3a01', '2026-10-01', null);
  exception when insufficient_privilege then v_tu_choi := true;
  end;
  p := pg_temp.ph('20000000-0000-0000-0000-0000000c3a02');
  assert (p ->> 'luong_thoa_thuan')::numeric = 20000000 and (p ->> 'muc_dong_bh')::numeric = 20000000,
    format('CHẶN 3: NS truyền NULL (bị từ chối 42501: %s) → phiếu phải giữ 20 triệu, thấy lương %s / mức đóng %s / BH NLĐ %s',
           v_tu_choi, p ->> 'luong_thoa_thuan', p ->> 'muc_dong_bh', p ->> 'bh_nld');
end $$;
reset role;
-- nếu NULL lọt qua thì cũng không có nhật ký TINH_LAI_HO_SO (dấu vết bị bỏ qua) — chỉ kiểm khi phiếu đã giữ đúng ở trên
do $$ begin
  assert not exists (select 1 from public.nhat_ky where hanh_dong = 'TINH_LAI_HO_SO'
                     and nguoi = '00000000-0000-0000-0000-0000000c3a01'), 'NS không được để lại TINH_LAI_HO_SO (không phải quản trị HST)';
end $$;

rollback;
