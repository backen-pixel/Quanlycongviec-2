-- Kiểm 012: ngưỡng khấu trừ 10%, ăn giữa ca, hưu trí tự nguyện, TNLĐ-BNN, đoàn phí, lao động nước ngoài. Chạy rồi ROLLBACK.
begin;

-- 595 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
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
  ('00000000-0000-0000-0000-000000012a01', 'ns12@t.local'), ('00000000-0000-0000-0000-000000012a02', 'nv12a@t.local'),
  ('00000000-0000-0000-0000-000000012a03', 'nv12b@t.local'), ('00000000-0000-0000-0000-000000012a04', 'nv12c@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000012a01', 'h-012', 'H12');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000012a01', '30000000-0000-0000-0000-000000012a01', 'A12', 'A12', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000012a01', '30000000-0000-0000-0000-000000012a01', '00000000-0000-0000-0000-000000012a01', '12-NS', '2020-01-01'),
  ('20000000-0000-0000-0000-000000012a02', '30000000-0000-0000-0000-000000012a01', '00000000-0000-0000-0000-000000012a02', '12-NV1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000012a03', '30000000-0000-0000-0000-000000012a01', '00000000-0000-0000-0000-000000012a03', '12-NV2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000012a04', '30000000-0000-0000-0000-000000012a01', '00000000-0000-0000-0000-000000012a04', '12-NV3', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000012a01', '10000000-0000-0000-0000-000000012a01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000012a02', '10000000-0000-0000-0000-000000012a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000012a03', '10000000-0000-0000-0000-000000012a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000012a04', '10000000-0000-0000-0000-000000012a01', 'nhan_vien', '2024-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000012a02', 20000000, 20000000),
  ('20000000-0000-0000-0000-000000012a03', 60000000, 60000000),
  ('20000000-0000-0000-0000-000000012a04', 20000000, 20000000);

-- ── Tham số thuế theo ngày ──
do $$ begin
  assert (public.tinh_thue_tncn(3000000, 0, 'khau_tru', '2026-06-01') ->> 'thue')::numeric = 300000, 'trước 1/7/2026: từ 2 triệu là khấu trừ 10%';
  assert (public.tinh_thue_tncn(4900000, 0, 'khau_tru', '2026-07-01') ->> 'thue')::numeric = 0, 'từ 1/7/2026: dưới 5 triệu không khấu trừ';
  assert (public.tinh_thue_tncn(5000000, 0, 'khau_tru', '2026-07-01') ->> 'thue')::numeric = 500000, 'từ 5 triệu: khấu trừ 10%';
  assert (public.tinh_thue_tncn(40000000, 1, 'luy_tien', '2026-11-01') ->> 'thue')::numeric = 1330000, 'biểu 5 bậc vẫn áp dụng sau 1/7/2026';
  assert (select tran_an_giua_ca from public.chinh_sach_thue_tncn where tu_ngay = '2026-07-01') = 1200000, 'ăn giữa ca 1,2 triệu';
  assert (select count(*) from public.bac_thue_tncn where tu_ngay = '2026-07-01') = 5, 'chép đủ 5 bậc';
  assert (select dn_bhxh + dn_tnld from public.tham_so_bao_hiem where tu_ngay = '2026-07-01') = 17.5, 'tổng BHXH DN vẫn 17,5%';
  assert (select nld_doan_phi from public.tham_so_bao_hiem where tu_ngay = '2025-07-01') = 0.5, 'đoàn phí 0,5% từ 1/7/2025';
end $$;

-- ── Nhân sự khai hồ sơ: đoàn viên, lao động nước ngoài ──
select pg_temp.la('00000000-0000-0000-0000-000000012a01');
do $$ begin
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000012a02', '{"doan_vien_cong_doan": true}');
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000012a03', '{"doan_vien_cong_doan": true}');
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000012a04', '{"lao_dong_nuoc_ngoai": true}');
  assert (public.xem_thue('20000000-0000-0000-0000-000000012a04') ->> 'lao_dong_nuoc_ngoai')::boolean, 'xem_thue trả cờ nước ngoài';
end $$;
reset role;
do $$ begin
  assert (select luong from public.nhan_vien_rieng_tu where nhan_vien_id = '20000000-0000-0000-0000-000000012a04') = 20000000, 'ghi cờ không xoá lương';
end $$;

-- ── Bảng lương 11/2026 ──
select pg_temp.la('00000000-0000-0000-0000-000000012a01');
do $$ declare v_ky uuid; p jsonb; begin
  v_ky := pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01');

  -- NV1: 20tr, đoàn viên → đoàn phí 0,5% = 100.000; BH NLĐ 10,5%; DN 17 + 0,5 + 3 + 1 = 21,5%
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01') -> 'phieu') x where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = '20000000-0000-0000-0000-000000012a02'));
  assert (p ->> 'doan_phi')::numeric = 100000, 'đoàn phí NV1 ' || (p ->> 'doan_phi');
  assert (p ->> 'bh_nld')::numeric = 2100000 and (p ->> 'bh_dn')::numeric = 4300000, 'BH NV1 ' || (p ->> 'bh_dn');
  assert (p ->> 'thue_tncn')::numeric = 120000, 'thuế NV1: (20tr − 2,1tr − 15,5tr) × 5% = 120.000, có ' || (p ->> 'thue_tncn');
  assert (p ->> 'thuc_linh')::numeric = 17680000, 'thực lĩnh NV1 = 20tr − 2,1tr − 0,1tr − 0,12tr, có ' || (p ->> 'thuc_linh');

  -- ăn giữa ca 1,5tr (vượt 300k), hưu trí tự nguyện 4tr (trừ thuế tối đa 3tr)
  perform pg_temp.sua_phieu_luong((p ->> 'id')::uuid, '{"tien_an_giua_ca": 1500000, "huu_tri_tu_nguyen": 4000000}');
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01') -> 'phieu') x where x ->> 'id' = p ->> 'id');
  assert (p ->> 'thu_nhap_chiu_thue')::numeric = 15200000, 'TNCT = 20tr + 0,3tr − 2,1tr − 3tr, có ' || (p ->> 'thu_nhap_chiu_thue');
  assert (p ->> 'thue_tncn')::numeric = 0, 'dưới giảm trừ bản thân → thuế 0';
  assert (p ->> 'thuc_linh')::numeric = 15300000, 'thực lĩnh = 20tr + 1,5tr − 2,1tr − 0,1tr − 4tr, có ' || (p ->> 'thuc_linh');
  assert (p ->> 'chi_phi_dn')::numeric = 20000000 + 1500000 + 4300000 + 400000, 'chi phí DN gồm ăn giữa ca';
  assert array_length(array(select jsonb_array_elements_text(p -> 'canh_bao')), 1) = 2, 'cảnh báo ăn vượt trần + hưu trí vượt trần';

  -- NV2: 60tr, BHXH chặn 50,6tr; BHTN 20 × 5,31tr = 106,2tr → không chặn; đoàn phí trần 253.000
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01') -> 'phieu') x where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = '20000000-0000-0000-0000-000000012a03'));
  assert (p ->> 'bh_nld')::numeric = round(50600000 * 0.095 + 60000000 * 0.01), 'BH NV2 ' || (p ->> 'bh_nld');
  assert (p ->> 'doan_phi')::numeric = 253000, 'đoàn phí trần 10% lương cơ sở, có ' || (p ->> 'doan_phi');

  -- NV3: nước ngoài → không BHTN: NLĐ 9,5%, DN 20,5%
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01') -> 'phieu') x where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = '20000000-0000-0000-0000-000000012a04'));
  assert (p ->> 'bh_nld')::numeric = 1900000 and (p ->> 'bh_dn')::numeric = 4100000, 'BH lao động nước ngoài ' || (p ->> 'bh_nld') || '/' || (p ->> 'bh_dn');
  assert (p ->> 'doan_phi')::numeric = 0, 'không phải đoàn viên → không đoàn phí';
end $$;
reset role;

-- Công ty được duyệt TNLĐ-BNN 0,3%
update public.cong_ty set ty_le_tnld = 0.3 where id = '10000000-0000-0000-0000-000000012a01';
select pg_temp.la('00000000-0000-0000-0000-000000012a01');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01');
  p := (select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000012a01', '2026-11-01') -> 'phieu') x where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = '20000000-0000-0000-0000-000000012a04'));
  assert (p ->> 'bh_dn')::numeric = 4060000, 'TNLĐ 0,3%: 20tr × 20,3% = 4.060.000, có ' || (p ->> 'bh_dn');
end $$;
reset role;

do $$ begin
  begin update public.cong_ty set ty_le_tnld = 0.4 where id = '10000000-0000-0000-0000-000000012a01';
    raise exception 'LỖI: nhận tỷ lệ TNLĐ 0,4'; exception when check_violation then null; end;
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
