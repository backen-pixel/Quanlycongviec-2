-- PR #26 Codex v1: chuyen_han_cong_ty (CHẶN 1) khoá các kỳ lương bị ảnh hưởng (FOR SHARE, thứ tự cố định) trước khi kiểm đã chốt,
-- và (NÊN SỬA 3) kiểm cả kỳ TƯƠNG LAI đã chốt. ROLLBACK.
-- PGlite chỉ có một kết nối nên không dựng được hai phiên; kiểm khoá bằng dấu xmax trên hàng ky_luong (khoá hàng ghi xmax = xid người khoá).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when raise_exception then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'lỗi sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;

-- 01 QH quản trị HST · 11 X (A) · 12 Y (A) · 13 Z (A)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000055a01', 'u55a1@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000055a01', 'h-353c', 'H53C');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000055a01', '30000000-0000-0000-0000-000000055a01', 'A55', 'Công ty A55', 1),
  ('10000000-0000-0000-0000-000000055a02', '30000000-0000-0000-0000-000000055a01', 'B55', 'Công ty B55', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000055a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000055a01',
       case when n = 1 then '00000000-0000-0000-0000-000000055a01'::uuid end, '55a-' || n, '2020-01-01'
from (select 1 n union all select generate_series(11, 13)) q;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000055a01', '20000000-0000-0000-0000-000000055a01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000055a01', '10000000-0000-0000-0000-000000055a01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000055a11', '10000000-0000-0000-0000-000000055a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000055a12', '10000000-0000-0000-0000-000000055a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000055a13', '10000000-0000-0000-0000-000000055a01', 'nhan_vien', '2020-01-01');

-- (NÊN SỬA 3) kỳ TƯƠNG LAI (+2 tháng) của A đã chốt: chuyển hiệu lực hôm nay phải bị chặn
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan, chot_luc, lan_chot_dau_luc)
values ('10000000-0000-0000-0000-000000055a01', (date_trunc('month', current_date) + interval '2 months')::date, 'da_chot', 26, now(), now());
select pg_temp.la('00000000-0000-0000-0000-000000055a01');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_han_cong_ty(%L, %L, current_date, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000055a11', '10000000-0000-0000-0000-000000055a02'),
         'đã chốt lương ở công ty cũ'), 'NÊN SỬA 3: kỳ tương lai của công ty cũ đã chốt mà vẫn chuyển được';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000055a11') = 1, 'chuyển lỗi không để lại gì';
end $$;
delete from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000055a01';

-- tương tự với kỳ tương lai của công ty MỚI
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan, chot_luc, lan_chot_dau_luc)
values ('10000000-0000-0000-0000-000000055a02', (date_trunc('month', current_date) + interval '1 month')::date, 'da_chot', 26, now(), now());
select pg_temp.la('00000000-0000-0000-0000-000000055a01');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_han_cong_ty(%L, %L, current_date, null, null, null, ''nhan_vien'', null)',
         '20000000-0000-0000-0000-000000055a12', '10000000-0000-0000-0000-000000055a02'),
         'đã chốt lương ở công ty mới'), 'NÊN SỬA 3: kỳ tương lai của công ty mới đã chốt mà vẫn chuyển được';
end $$;
reset role;
delete from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000055a02';

-- (CHẶN 1) kỳ chưa chốt của cả hai công ty bị khoá FOR SHARE trong giao dịch chuyển (chốt đồng thời phải chờ, hoặc thấy nhật ký đổi)
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan)
values ('10000000-0000-0000-0000-000000055a01', date_trunc('month', current_date)::date, 'nhap', 26),
       ('10000000-0000-0000-0000-000000055a02', date_trunc('month', current_date)::date, 'nhap', 26),
       ('10000000-0000-0000-0000-000000055a01', (date_trunc('month', current_date) - interval '3 months')::date, 'nhap', 26);
do $$ begin
  assert (select count(*) from public.ky_luong where xmax::text::bigint <> 0) = 0, 'tiền đề: chưa hàng nào bị khoá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000055a01');
select public.chuyen_han_cong_ty('20000000-0000-0000-0000-000000055a13', '10000000-0000-0000-0000-000000055a02', current_date, null, null, null, 'nhan_vien', null);
reset role;
do $$ begin
  assert (select count(*) from public.ky_luong where thang = date_trunc('month', current_date)::date and xmax::text::bigint <> 0) = 2,
    'CHẶN 1: kỳ tháng này của công ty cũ + mới phải bị khoá';
  assert (select xmax::text::bigint from public.ky_luong where cong_ty_id = '10000000-0000-0000-0000-000000055a01'
            and thang = (date_trunc('month', current_date) - interval '3 months')::date) = 0,
    'kỳ trước ngày hiệu lực không bị ảnh hưởng thì không khoá';
end $$;

-- (khoá nhan_vien) prosrc đã bỏ chú thích: nhan_vien khoá NO KEY UPDATE (không FOR UPDATE: tránh vòng khoá với tinh_ky_luong), và câu FOR SHARE ky_luong
-- đứng TRƯỚC lần kiểm da_chot đầu tiên
do $$ declare v_src text; v_nv int; v_share int; v_chot int; begin
  select regexp_replace(prosrc, E'--[^\n]*', '', 'g') into v_src from pg_proc where proname = 'chuyen_han_cong_ty' and pronamespace = 'public'::regnamespace;
  assert v_src ~* 'from public.nhan_vien n where n.id = p_nv[^;]*for no key update;', 'nhan_vien phải khoá FOR NO KEY UPDATE';
  assert v_src !~* 'nhan_vien[^;]*for update', 'nhan_vien không được khoá FOR UPDATE';
  v_share := position('for share' in lower(v_src));
  v_chot := position('da_chot' in lower(v_src));
  assert v_share > 0 and v_chot > 0 and v_share < v_chot, 'for share trên ky_luong phải đứng trước lần kiểm da_chot đầu tiên';
end $$;
rollback;
