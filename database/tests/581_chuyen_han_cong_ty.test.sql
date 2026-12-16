-- Kiểm 581: chuyen_han_cong_ty (mở vị trí mới + đóng mọi vị trí cũ cùng HST trong MỘT lời gọi), quyền ở công ty cũ, quản trị công ty cũ,
-- tháng đã chốt, người tự chuyển mình, và L3 tự áp khi Tính lương. ROLLBACK.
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
-- true nếu bị từ chối 42501 VÀ thông báo chứa p_doan
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
create function pg_temp.loi(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when raise_exception then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'lỗi sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
create function pg_temp.ph(p_ct uuid, p_nv uuid) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.xem_ky_luong(p_ct, '2026-10-01') -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- 01 NSAB nhân sự cả A và B · 02 NSB nhân sự chỉ B · 03 QH quản trị HST (có dòng ở A)
-- 11 X chuyển thành công · 12 X2 thiếu quyền ở A · 13 Q2 quản trị công ty A · 14 X3 (A, tháng 09 đã chốt) · 15 X4 nhân viên ở A và C
-- C là công ty cũ thứ hai của X4 mà NSAB không có quyền
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000053a' || lpad(n::text, 2, '0'))::uuid, 'u53a' || n || '@t.local'
  from generate_series(1, 3) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000053a01', 'h-353a', 'H53A');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000053a01', '30000000-0000-0000-0000-000000053a01', 'A53', 'Công ty A53', 1),
  ('10000000-0000-0000-0000-000000053a02', '30000000-0000-0000-0000-000000053a01', 'B53', 'Công ty B53', 1),
  ('10000000-0000-0000-0000-000000053a03', '30000000-0000-0000-0000-000000053a01', 'C53', 'Công ty C53', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000053a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000053a01',
       case when n <= 3 then ('00000000-0000-0000-0000-000000053a' || lpad(n::text, 2, '0'))::uuid end, '53a-' || n, '2020-01-01'
from (select generate_series(1, 3) n union all select generate_series(11, 17)) q;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000053a01', '20000000-0000-0000-0000-000000053a03');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053a01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053a02', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a02', '10000000-0000-0000-0000-000000053a02', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a03', '10000000-0000-0000-0000-000000053a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a11', '10000000-0000-0000-0000-000000053a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a12', '10000000-0000-0000-0000-000000053a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a13', '10000000-0000-0000-0000-000000053a01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a14', '10000000-0000-0000-0000-000000053a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a15', '10000000-0000-0000-0000-000000053a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a15', '10000000-0000-0000-0000-000000053a03', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a16', '10000000-0000-0000-0000-000000053a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000053a17', '10000000-0000-0000-0000-000000053a03', 'nhan_vien', '2020-01-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000053a11', 10000000, 10000000);
-- tháng 09/2026 của A đã chốt
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan, chot_luc, lan_chot_dau_luc)
values ('10000000-0000-0000-0000-000000053a01', '2026-09-01', 'da_chot', 26, now(), now());

-- tháng 09/2026 của B cũng đã chốt (để thử ngày lùi về trước: chốt nằm SAU tháng hiệu lực)
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan, chot_luc, lan_chot_dau_luc)
values ('10000000-0000-0000-0000-000000053a02', '2026-09-01', 'da_chot', 26, now(), now());

-- ═════════════ lỗi: không có gì thay đổi ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000053a02');   -- NSB: chỉ có quyền ở B
do $$ begin
  assert pg_temp.chan(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a12', '10000000-0000-0000-0000-000000053a02', '2026-10-15'),
         'công ty cũ'), 'thiếu quyền ở công ty cũ';
end $$;
reset role;
do $$ begin
  assert (select den_ngay from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000053a12' and cong_ty_id = '10000000-0000-0000-0000-000000053a01') is null,
         'thiếu quyền: vị trí cũ không đổi';
  assert not exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000053a12' and cong_ty_id = '10000000-0000-0000-0000-000000053a02'),
         'thiếu quyền: không mở vị trí mới';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000053a01');   -- NSAB: nhan_vien.sua ở A và B, không có to_chuc.sua, không có quyền ở C
do $$ begin
  assert pg_temp.chan(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a13', '10000000-0000-0000-0000-000000053a02', '2026-10-15'),
         'quản trị công ty cũ'), 'quản trị công ty cũ thiếu to_chuc.sua';
  assert pg_temp.chan(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a15', '10000000-0000-0000-0000-000000053a02', '2026-10-15'),
         'công ty cũ'), 'có hai công ty cũ, thiếu quyền ở một: chặn cả lời gọi';
  assert pg_temp.chan(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053a03', '2026-10-15'),
         'Không tự chuyển'), 'tự chuyển công ty của mình';
  assert pg_temp.loi(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a14', '10000000-0000-0000-0000-000000053a02', '2026-09-10'),
         'đã chốt lương ở công ty cũ'), 'tháng đã chốt ở công ty cũ';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thanh_vien where nhan_vien_id in ('20000000-0000-0000-0000-000000053a13', '20000000-0000-0000-0000-000000053a15',
          '20000000-0000-0000-0000-000000053a14') and den_ngay is not null) = 0, 'các ca bị chặn: không vị trí nào bị đóng';
  assert (select count(*) from public.thanh_vien where cong_ty_id = '10000000-0000-0000-0000-000000053a02' and nhan_vien_id in
          ('20000000-0000-0000-0000-000000053a13', '20000000-0000-0000-0000-000000053a15', '20000000-0000-0000-0000-000000053a14')) = 0,
         'các ca bị chặn: không mở vị trí mới';
end $$;

-- ngày hiệu lực lùi về 10/08/2026 (08/2026 chưa chốt) nhưng 09/2026 đã chốt SAU đó: chặn ở công ty cũ (A) và ở công ty mới (B)
select pg_temp.la('00000000-0000-0000-0000-000000053a03');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a16', '10000000-0000-0000-0000-000000053a02', '2026-08-10'),
         'đã chốt lương ở công ty cũ'), 'ngày lùi, tháng sau đã chốt ở công ty cũ';
  assert pg_temp.loi(format('select public.chuyen_han_cong_ty(%L, %L, %L, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000053a17', '10000000-0000-0000-0000-000000053a02', '2026-08-10'),
         'đã chốt lương ở công ty mới'), 'ngày lùi, tháng sau đã chốt ở công ty mới';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thanh_vien where nhan_vien_id in ('20000000-0000-0000-0000-000000053a16', '20000000-0000-0000-0000-000000053a17')
          and (den_ngay is not null or cong_ty_id = '10000000-0000-0000-0000-000000053a02')) = 0, 'ngày lùi bị chặn: không đổi gì';
end $$;

-- ═════════════ thành công: một lời gọi ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000053a01');
do $$ begin
  perform public.chuyen_han_cong_ty('20000000-0000-0000-0000-000000053a11', '10000000-0000-0000-0000-000000053a02', '2026-10-15', null, null, null, 'nhan_vien', null, 'điều chuyển');
end $$;
reset role;
do $$ begin
  assert (select den_ngay from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000053a11' and cong_ty_id = '10000000-0000-0000-0000-000000053a01') = date '2026-10-14',
         'công ty cũ đóng ngày p_ngay − 1';
  assert (select tu_ngay || '/' || coalesce(den_ngay::text, '') from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000053a11'
          and cong_ty_id = '10000000-0000-0000-0000-000000053a02') = '2026-10-15/', 'công ty mới mở ngày p_ngay';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000053a11') <> 'nghi_viec', 'không đặt nghỉ việc';
end $$;

-- quản trị công ty cũ: quản trị HST chuyển được (được miễn kiểm quyền từng công ty)
select pg_temp.la('00000000-0000-0000-0000-000000053a03');
do $$ begin
  perform public.chuyen_han_cong_ty('20000000-0000-0000-0000-000000053a13', '10000000-0000-0000-0000-000000053a02', '2026-10-15', null, null, null, 'nhan_vien', null);
  -- nhiều công ty cũ cùng lúc: mọi vị trí cũ đều đóng
  perform public.chuyen_han_cong_ty('20000000-0000-0000-0000-000000053a15', '10000000-0000-0000-0000-000000053a02', '2026-10-15', null, null, null, 'nhan_vien', null);
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thanh_vien where nhan_vien_id in ('20000000-0000-0000-0000-000000053a13', '20000000-0000-0000-0000-000000053a15')
          and cong_ty_id <> '10000000-0000-0000-0000-000000053a02' and den_ngay = date '2026-10-14') = 3, 'quản trị HST: đóng cả ba vị trí cũ';
end $$;

-- ═════════════ L3 tự áp khi Tính lương 10/2026 ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000053a01');
do $$ declare p jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000053a01', '2026-10-01');
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000053a02', '2026-10-01');
  p := pg_temp.ph('10000000-0000-0000-0000-000000053a01', '20000000-0000-0000-0000-000000053a11');
  assert (p ->> 'bh_nld')::numeric = 1050000 and (p ->> 'bh_dn')::numeric = 2150000, 'L3: công ty cũ đóng BH tháng chuyển';
  p := pg_temp.ph('10000000-0000-0000-0000-000000053a02', '20000000-0000-0000-0000-000000053a11');
  assert (p ->> 'bh_nld')::numeric = 0 and (p ->> 'bh_dn')::numeric = 0, 'L3: công ty mới không đóng BH tháng chuyển';
  assert exists (select 1 from jsonb_array_elements_text(p -> 'canh_bao') t where t like 'Chuyển từ Công ty A53 giữa tháng%'), 'L3: cảnh báo công ty mới';
end $$;
reset role;

rollback;
