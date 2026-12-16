-- Kiểm 050 (LUONG-3): chot_ky_luong từ chối khi dữ liệu nguồn đổi sau ky_luong.tinh_luc (đơn nghỉ duyệt / huỷ, hồ sơ riêng,
-- người phụ thuộc, vị trí thanh_vien); sửa phiếu không tính; tính lại xong thì chốt được; duyet_don_nghi / huy_don_nghi
-- vẫn chạy với khoá ky_luong và vẫn chặn tháng đã chốt. ROLLBACK.
-- Trong một giao dịch now() không đổi → mỗi ca dịch dấu thời gian của nhật ký cũ lùi 3 giờ và lùi tinh_luc 1 giờ để phân biệt "trước / sau lần tính".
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
-- true nếu bị từ chối vì luật nghiệp vụ (raise exception thường) VÀ thông báo chứa p_doan
create function pg_temp.loi(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when raise_exception then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'lỗi sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
create function pg_temp.ky(p_thang date) returns uuid language sql as $$
  select (public.xem_ky_luong('10000000-0000-0000-0000-000000050d01', p_thang) -> 'ky' ->> 'id')::uuid
$$;
create function pg_temp.ph(p_thang date, p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000050d01', p_thang) -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;
-- dịch nhật ký / đơn nghỉ đã có lùi 3 giờ (chạy bằng quyền cao, trước mỗi ca)
create function pg_temp.cu() returns void language plpgsql as $$
begin
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 587: dựng dữ liệu thử (giao dịch rollback) cần sửa nhật ký; chỉ role chủ mới có tác dụng
  update public.nhat_ky set luc = now() - interval '3 hours';
  update public.don_nghi set duyet_luc = now() - interval '3 hours' where duyet_luc is not null;
  -- cột / bảng mới của 050 (khi chạy thử trên bản chưa có 050 thì bỏ qua để thấy assert đỏ đúng chỗ)
  if to_regclass('public.nhat_ky_tien') is not null then
    execute 'update public.nhat_ky_tien set luc = now() - interval ''3 hours''';
    execute 'update public.don_nghi set huy_luc = now() - interval ''3 hours'' where huy_luc is not null';
  end if;
  delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
end $$;
-- 01 QH quản trị HST (có phiếu, được miễn tách nhiệm) · 02 NSB nhân sự vào 01/11/2026 (không có phiếu 05–10/2026) · 03 X nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000050d' || lpad(n::text, 2, '0'))::uuid, 'u50d' || n || '@t.local'
  from generate_series(1, 2) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000050d01', 'h-050d', 'H50D');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000050d01', '30000000-0000-0000-0000-000000050d01', 'D50', 'D50', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000050d01', '30000000-0000-0000-0000-000000050d01', '00000000-0000-0000-0000-000000050d01', '50d-1', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050d02', '30000000-0000-0000-0000-000000050d01', '00000000-0000-0000-0000-000000050d02', '50d-2', '2026-11-01'),
  ('20000000-0000-0000-0000-000000050d03', '30000000-0000-0000-0000-000000050d01', null, '50d-3', '2020-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000050d01', '20000000-0000-0000-0000-000000050d01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050d01', '10000000-0000-0000-0000-000000050d01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050d02', '10000000-0000-0000-0000-000000050d01', 'nhan_su', '2026-11-01'),
  ('20000000-0000-0000-0000-000000050d03', '10000000-0000-0000-0000-000000050d01', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000050d01', 30000000, 30000000), ('20000000-0000-0000-0000-000000050d03', 15000000, 15000000);

-- ═════════════ ca a: đơn nghỉ KHÔNG LƯƠNG được duyệt sau lần tính (06/2026) ═════════════
select pg_temp.cu();
insert into public.don_nghi (id, nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay)
values ('40000000-0000-0000-0000-000000050d01', '20000000-0000-0000-0000-000000050d03', '10000000-0000-0000-0000-000000050d01', 'khong_luong', '2026-06-10', '2026-06-10', 1);
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-06-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-06-01';
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin
  perform public.duyet_don_nghi('40000000-0000-0000-0000-000000050d01', true, 'OK');   -- duyệt: khoá ky_luong FOR SHARE rồi mới ghi
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-06-01')), 'bấm Tính lại trước khi chốt'),
         'a: đơn nghỉ duyệt sau lần tính mà chốt được';
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-06-01')), 'Dữ liệu đã đổi sau lần tính ('), 'a: thông báo có mốc lần tính';
  assert (pg_temp.ph('2026-06-01', '20000000-0000-0000-0000-000000050d03') ->> 'nghi_khong_luong')::numeric = 0, 'a: phiếu chưa có ngày nghỉ không lương';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-06-01');   -- tính lại: cập nhật tinh_luc
  assert (select (public.xem_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-06-01') -> 'ky' ->> 'tinh_luc')::timestamptz) > now() - interval '30 minutes',
         'a: tinh_ky_luong đặt lại tinh_luc';
  assert (pg_temp.ph('2026-06-01', '20000000-0000-0000-0000-000000050d03') ->> 'nghi_khong_luong')::numeric = 1, 'a: tính lại có 1 ngày nghỉ không lương';
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-06-01'));   -- NSB không có phiếu, không sửa gì → chốt được
  -- sau chốt: duyệt / huỷ đơn trong tháng đã chốt vẫn bị chặn
  assert pg_temp.loi(format('select public.huy_don_nghi(%L)', '40000000-0000-0000-0000-000000050d01'), 'Tháng này đã chốt lương'), 'a: huỷ đơn tháng đã chốt';
end $$;
reset role;
insert into public.don_nghi (id, nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay)
values ('40000000-0000-0000-0000-000000050d02', '20000000-0000-0000-0000-000000050d03', '10000000-0000-0000-0000-000000050d01', 'khong_luong', '2026-06-11', '2026-06-11', 1);
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin
  assert pg_temp.loi(format('select public.duyet_don_nghi(%L, true)', '40000000-0000-0000-0000-000000050d02'), 'Tháng này đã chốt lương'), 'a: duyệt đơn tháng đã chốt';
end $$;
reset role;

-- ═════════════ ca b: đơn nghỉ đã duyệt bị HUỶ sau lần tính (07/2026) ═════════════
select pg_temp.cu();
insert into public.don_nghi (id, nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, trang_thai, duyet_luc)
values ('40000000-0000-0000-0000-000000050d03', '20000000-0000-0000-0000-000000050d03', '10000000-0000-0000-0000-000000050d01', 'khong_luong', '2026-07-14', '2026-07-14', 1, 'da_duyet', now() - interval '5 hours');
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-07-01');
  assert (pg_temp.ph('2026-07-01', '20000000-0000-0000-0000-000000050d03') ->> 'nghi_khong_luong')::numeric = 1, 'b: phiếu có 1 ngày nghỉ không lương';
end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-07-01';
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin
  assert (select count(*) from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-07-01') -> 'phieu')) = 2, 'b: 2 phiếu';
  perform public.huy_don_nghi('40000000-0000-0000-0000-000000050d03');
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-07-01')), 'bấm Tính lại trước khi chốt'), 'b: đơn nghỉ huỷ sau lần tính mà chốt được';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-07-01');
  assert (pg_temp.ph('2026-07-01', '20000000-0000-0000-0000-000000050d03') ->> 'nghi_khong_luong')::numeric = 0, 'b: tính lại không còn ngày nghỉ';
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-07-01'));
end $$;
reset role;

-- ═════════════ ca c: hồ sơ riêng đổi sau lần tính (08/2026); NSB sửa, quản trị HST chốt (được miễn tách nhiệm, không được miễn kiểm nguồn) ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-08-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-08-01';
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000050d03', '{"luong": 18000000}'); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000050d01');
do $$ begin
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-08-01')), 'bấm Tính lại trước khi chốt'), 'c: hồ sơ riêng đổi sau lần tính mà chốt được';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-08-01');
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-08-01'));
end $$;
reset role;

-- ═════════════ ca d: người phụ thuộc đổi sau lần tính (09/2026) ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-09-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-09-01';
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000050d03', null, '{"ho_ten": "Con X", "quan_he": "con", "giam_tru_tu": "2026-01-01"}'); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000050d01');
do $$ begin
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-09-01')), 'bấm Tính lại trước khi chốt'), 'd: người phụ thuộc đổi sau lần tính mà chốt được';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-09-01');
  assert (pg_temp.ph('2026-09-01', '20000000-0000-0000-0000-000000050d03') ->> 'so_npt')::numeric = 1, 'd: tính lại có người phụ thuộc';
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-09-01'));
end $$;
reset role;

-- ═════════════ ca e: người mới được nhận vào công ty sau lần tính (10/2026) ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-10-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-10-01';
insert into public.nhan_vien (id, he_sinh_thai_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000050d04', '30000000-0000-0000-0000-000000050d01', '50d-4', '2020-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050d04', '10000000-0000-0000-0000-000000050d01', 'nhan_vien', '2026-10-05');
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-10-01')), 'bấm Tính lại trước khi chốt'), 'e: người mới vào sau lần tính mà chốt được';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-10-01');
  assert pg_temp.ph('2026-10-01', '20000000-0000-0000-0000-000000050d04') is not null, 'e: tính lại có phiếu người mới';
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-10-01'));
end $$;
reset role;

-- ═════════════ ca f: chỉ sửa PHIẾU sau lần tính (05/2026) không buộc tính lại ═════════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-05-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-05-01';
select pg_temp.la('00000000-0000-0000-0000-000000050d01');
do $$ begin
  perform pg_temp.sua_phieu_luong((pg_temp.ph('2026-05-01', '20000000-0000-0000-0000-000000050d03') ->> 'id')::uuid, '{"thuong": 1000000}');
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-05-01'));
  assert (pg_temp.ph('2026-05-01', '20000000-0000-0000-0000-000000050d03') ->> 'thuong')::numeric = 1000000, 'f: chốt kỳ đã sửa phiếu';
end $$;
reset role;

-- ═════════ ca g: kỳ ĐÃ từng chốt (mở chốt lại), nguồn đổi → thông báo "Tính giữ số cũ" (04/2026) ═════════
select pg_temp.cu();
select pg_temp.la('00000000-0000-0000-0000-000000050d01');
do $$ begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-04-01');
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-04-01'));
  perform pg_temp.mo_chot_ky_luong(pg_temp.ky('2026-04-01'), 'sửa một khoản');
end $$;
reset role;
do $$ begin
  assert (select lan_chot_dau_luc from public.ky_luong where thang = '2026-04-01') is not null, 'g: lần chốt đầu còn sau khi mở chốt';
end $$;
update public.ky_luong set tinh_luc = now() - interval '1 hour' where thang = '2026-04-01';
select pg_temp.la('00000000-0000-0000-0000-000000050d02');
do $$ begin perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000050d03', '{"luong": 19000000}'); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000050d01');
do $$ begin
  assert pg_temp.loi(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-04-01')), 'kỳ này đã từng chốt nên Tính giữ số cũ'),
         'g: kỳ đã từng chốt, nguồn đổi: thông báo giữ số cũ';
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050d01', '2026-04-01');   -- không cờ: giữ ảnh chụp cũ, tinh_luc mới
  assert (pg_temp.ph('2026-04-01', '20000000-0000-0000-0000-000000050d03') ->> 'luong_thoa_thuan')::numeric = 18000000, 'g: Tính giữ lương cũ';
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-04-01'));
end $$;
reset role;

rollback;
