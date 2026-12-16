-- zz_codex_5: kiểm chứng CHẶN 5 của Codex (PR #25, commit adbfb16) — chot_ky_luong bỏ qua thay đổi tỷ lệ TNLĐ-BNN của công ty
-- sau lần Tính. ROLLBACK.
-- Kịch bản (giá trị cụ thể): X lương 20.000.000, mức đóng BHXH 20.000.000, công ty D vùng 1, ty_le_tnld trống (= 0,5% chung).
--   1. Nhân sự NS Tính kỳ 10/2026 → BH DN = 20tr × (17 + 0,5 + 3)% + 20tr × 1% = 4.300.000.
--   2. Quản trị công ty QT sửa tỷ lệ TNLĐ thành 0,3% bằng đúng đường của chức năng sửa công ty
--      (PATCH /to-chuc/cong-ty/:id → req.db.from('cong_ty').update({ ty_le_tnld }) = UPDATE cong_ty dưới vai authenticated, RLS "sua"
--      cần to_chuc.sua; quyền cột ty_le_tnld cấp ở 012).
--   3. QT bấm Chốt kỳ 10/2026.
-- Đúng luật (LUONG-3 của chính 050: dữ liệu nguồn đổi sau lần tính → "bấm Tính lại trước khi chốt"): hoặc chốt bị từ chối,
-- hoặc nếu chốt được thì phiếu đã chốt phải là 4.260.000 (= 20tr × 20,3% + 20tr × 1%). Chốt được với 4.300.000 = lỗi.
-- NS và QT vào công ty từ 01/11/2026 nên không có phiếu kỳ 10/2026 (không vướng luật tách nhiệm "tự chốt kỳ có phiếu của mình").
-- Trong một giao dịch now() không đổi → như 050_chot_ky_kiem_nguon: lùi nhật ký dựng sẵn 3 giờ, lùi tinh_luc 1 giờ để phân biệt trước / sau Tính.
begin;

-- 595 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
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
create function pg_temp.ky(p_thang date) returns uuid language sql as $$
  select (public.xem_ky_luong('10000000-0000-0000-0000-0000000c5d01', p_thang) -> 'ky' ->> 'id')::uuid
$$;
create function pg_temp.ph(p_thang date, p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-0000000c5d01', p_thang) -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;
create function pg_temp.cu() returns void language plpgsql as $$
begin
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 587: dựng dữ liệu thử (giao dịch rollback) cần sửa nhật ký
  update public.nhat_ky set luc = now() - interval '3 hours';
  update public.nhat_ky_tien set luc = now() - interval '3 hours';
  delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
end $$;

-- 01 QT quản trị công ty (vào 01/11/2026) · 02 NS nhân sự (vào 01/11/2026) · 03 X nhân viên (vào 2020)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000c5d' || lpad(n::text, 2, '0'))::uuid, 'uc5d' || n || '@t.local'
  from generate_series(1, 2) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000c5d01', 'h-c5d', 'HC5D');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-0000000c5d01', '30000000-0000-0000-0000-0000000c5d01', 'DC5', 'Công ty DC5', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-0000000c5d01', '30000000-0000-0000-0000-0000000c5d01', '00000000-0000-0000-0000-0000000c5d01', 'c5d-QT', '2026-11-01'),
  ('20000000-0000-0000-0000-0000000c5d02', '30000000-0000-0000-0000-0000000c5d01', '00000000-0000-0000-0000-0000000c5d02', 'c5d-NS', '2026-11-01'),
  ('20000000-0000-0000-0000-0000000c5d03', '30000000-0000-0000-0000-0000000c5d01', null, 'c5d-X', '2020-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-0000000c5d01', '10000000-0000-0000-0000-0000000c5d01', 'quan_tri', '2026-11-01'),
  ('20000000-0000-0000-0000-0000000c5d02', '10000000-0000-0000-0000-0000000c5d01', 'nhan_su', '2026-11-01'),
  ('20000000-0000-0000-0000-0000000c5d03', '10000000-0000-0000-0000-0000000c5d01', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-0000000c5d03', 20000000, 20000000);

-- ═════════ Bước 1: NS Tính kỳ 10/2026 với TNLĐ 0,5% ═════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-0000000c5d02');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c5d01', '2026-10-01');
  p := pg_temp.ph('2026-10-01', '20000000-0000-0000-0000-0000000c5d03');
  assert (p ->> 'bh_dn')::numeric = 4300000, 'tiền đề: Tính với TNLĐ 0,5% phải ra BH DN 4.300.000, có ' || (p ->> 'bh_dn');
  assert pg_temp.ph('2026-10-01', '20000000-0000-0000-0000-0000000c5d01') is null
     and pg_temp.ph('2026-10-01', '20000000-0000-0000-0000-0000000c5d02') is null, 'tiền đề: QT / NS không có phiếu kỳ 10/2026';
end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour'
where cong_ty_id = '10000000-0000-0000-0000-0000000c5d01' and thang = '2026-10-01';

-- ═════════ Bước 2: QT sửa tỷ lệ TNLĐ thành 0,3% (đúng câu UPDATE backend gửi qua PostgREST) ═════════
select pg_temp.la('00000000-0000-0000-0000-0000000c5d01');
do $$ declare v_so int; begin
  update public.cong_ty set ty_le_tnld = 0.3 where id = '10000000-0000-0000-0000-0000000c5d01';
  get diagnostics v_so = row_count;
  assert v_so = 1, 'tiền đề: quản trị công ty (to_chuc.sua) phải sửa được tỷ lệ TNLĐ qua RLS, số dòng = ' || v_so;
end $$;
reset role;

-- Đối chứng: Tính kỳ khác (09/2026) sau khi đổi tỷ lệ → 4.260.000 (xác nhận số đúng khi tính lại)
select pg_temp.la('00000000-0000-0000-0000-0000000c5d02');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c5d01', '2026-09-01');
  p := pg_temp.ph('2026-09-01', '20000000-0000-0000-0000-0000000c5d03');
  assert (p ->> 'bh_dn')::numeric = 4260000, 'đối chứng: Tính với TNLĐ 0,3% phải ra BH DN 4.260.000, có ' || (p ->> 'bh_dn');
end $$;
reset role;

-- ═════════ Bước 3: QT Chốt kỳ 10/2026 ═════════
select pg_temp.la('00000000-0000-0000-0000-0000000c5d01');
do $$ declare v_chot boolean := false; v_loi text; v_bh numeric; v_tt text; begin
  begin
    perform pg_temp.chot_ky_luong(pg_temp.ky('2026-10-01'));
    v_chot := true;
  exception when raise_exception then v_loi := sqlerrm;
  end;
  v_bh := (pg_temp.ph('2026-10-01', '20000000-0000-0000-0000-0000000c5d03') ->> 'bh_dn')::numeric;
  v_tt := public.xem_ky_luong('10000000-0000-0000-0000-0000000c5d01', '2026-10-01') -> 'ky' ->> 'trang_thai';
  -- đúng luật: chốt bị từ chối (buộc Tính lại), hoặc phiếu đã chốt khớp tỷ lệ mới 4.260.000
  assert not v_chot or v_bh = 4260000,
    'CHẶN 5 CÓ THẬT: đổi TNLĐ 0,5% → 0,3% sau lần Tính mà vẫn CHỐT ĐƯỢC (trạng thái kỳ = ' || coalesce(v_tt, '?')
    || ') với BH DN = ' || v_bh || ' (đúng phải 4.260.000 hoặc bị từ chối "Tính lại"); thừa ' || (v_bh - 4260000) || ' đ/người';
  -- siết (PR #26): bắt buộc chốt bị từ chối, và đúng câu yêu cầu "Tính lại" (không chấp nhận lỗi khác, không chấp nhận chốt được)
  assert not v_chot, 'đổi TNLĐ sau lần Tính phải buộc Tính lại, nhưng chốt vẫn được (BH DN = ' || v_bh || ')';
  assert v_loi like '%Tính lại%', 'chốt bị từ chối nhưng sai lý do: ' || coalesce(v_loi, '?');
end $$;
reset role;

rollback;
