-- Kiểm 351 (ISO-2): người kiêm nhiệm A+B — nhân sự A không ghi được hồ sơ riêng / người phụ thuộc / cột hồ sơ của nhan_vien;
-- người có quyền ở cả A và B, quản trị HST được; người chỉ ở A như cũ; người sắp vào B cũng tính; tự sửa hồ sơ thường giữ như cũ. ROLLBACK.
begin;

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
-- trả số dòng đã sửa
create function pg_temp.sua(p_sql text) returns int language plpgsql as $$
declare n int;
begin execute p_sql; get diagnostics n = row_count; return n; end $$;

-- 01 NSA nhân sự A · 02 NSB nhân sự B · 03 NSAB nhân sự cả A và B · 04 QH quản trị HST (có dòng ở A) · 05 X nhân viên cả A và B
-- 06 Y nhân viên chỉ ở A · 07 F nhân viên A, sắp vào B (từ +30 ngày) · 08 S nhân sự A + nhân viên B (tự sửa chính mình)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000051a' || lpad(n::text, 2, '0'))::uuid, 'u51' || n || '@t.local'
  from generate_series(1, 8) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000051a01', 'h-351', 'H51');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000051a01', '30000000-0000-0000-0000-000000051a01', 'A51', 'A51'),
  ('10000000-0000-0000-0000-000000051a02', '30000000-0000-0000-0000-000000051a01', 'B51', 'B51');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai)
select ('20000000-0000-0000-0000-000000051a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000051a01',
       ('00000000-0000-0000-0000-000000051a' || lpad(n::text, 2, '0'))::uuid, '51-' || n, '2020-01-01', 'thu_viec'
from generate_series(1, 8) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000051a01', '20000000-0000-0000-0000-000000051a04');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000051a01', '10000000-0000-0000-0000-000000051a01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a02', '10000000-0000-0000-0000-000000051a02', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a03', '10000000-0000-0000-0000-000000051a01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a03', '10000000-0000-0000-0000-000000051a02', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a04', '10000000-0000-0000-0000-000000051a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a05', '10000000-0000-0000-0000-000000051a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a05', '10000000-0000-0000-0000-000000051a02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a06', '10000000-0000-0000-0000-000000051a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a07', '10000000-0000-0000-0000-000000051a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a07', '10000000-0000-0000-0000-000000051a02', 'nhan_vien', current_date + 30, null),
  ('20000000-0000-0000-0000-000000051a08', '10000000-0000-0000-0000-000000051a01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051a08', '10000000-0000-0000-0000-000000051a02', 'nhan_vien', '2024-01-01', null);

-- ═════════════ nhân sự A (NSA) trên X (A+B), F (A + sắp vào B), Y (chỉ A) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000051a01');
do $$
declare
  m constant text := 'còn làm ở công ty khác';
  x constant uuid := '20000000-0000-0000-0000-000000051a05';
  f constant uuid := '20000000-0000-0000-0000-000000051a07';
  y constant uuid := '20000000-0000-0000-0000-000000051a06';
  v_id uuid;
begin
  assert pg_temp.chan(format($q$select public.ghi_rieng_tu(%L, '{"luong": 99000000}')$q$, x), m), 'ISO-2: NSA ghi_rieng_tu X (kiêm nhiệm)';
  assert pg_temp.chan(format($q$select public.luu_nguoi_phu_thuoc(%L, null, '{"ho_ten":"N","quan_he":"con","giam_tru_tu":"2026-01-01"}')$q$, x), m),
    'ISO-2: NSA luu_nguoi_phu_thuoc X';
  assert pg_temp.chan(format('select public.xoa_nguoi_phu_thuoc(%L, gen_random_uuid())', x), m), 'ISO-2: NSA xoa_nguoi_phu_thuoc X';
  assert pg_temp.chan(format($q$update public.nhan_vien set so_dien_thoai = '0900' where id = %L$q$, x), m), 'ISO-2: NSA UPDATE so_dien_thoai X';
  assert pg_temp.chan(format($q$update public.nhan_vien set ngay_vao = '2019-01-01' where id = %L$q$, x), m), 'ISO-2: NSA UPDATE ngay_vao X';
  assert pg_temp.chan(format('update public.nhan_vien set phep_nam_co_ban = 14 where id = %L', x), m), 'ISO-2: NSA UPDATE phep_nam_co_ban X';
  assert pg_temp.chan(format($q$update public.nhan_vien set dan_toc = 'Kinh' where id = %L$q$, x), m), 'ISO-2: NSA UPDATE dan_toc X';
  -- người sắp vào B (tu_ngay tương lai) cũng tính
  assert pg_temp.chan(format($q$select public.ghi_rieng_tu(%L, '{"luong": 1}')$q$, f), m), 'ISO-2: NSA ghi_rieng_tu F (sắp vào B)';
  assert pg_temp.chan(format($q$update public.nhan_vien set ho_ten = 'F moi' where id = %L$q$, f), m), 'ISO-2: NSA UPDATE F (sắp vào B)';
  -- Y chỉ ở A: như cũ
  perform public.ghi_rieng_tu(y, '{"luong": 15000000}');
  v_id := public.luu_nguoi_phu_thuoc(y, null, '{"ho_ten":"N","quan_he":"con","giam_tru_tu":"2026-01-01"}');
  perform public.xoa_nguoi_phu_thuoc(y, v_id);
  assert pg_temp.sua(format($q$update public.nhan_vien set so_dien_thoai = '0911', dan_toc = 'Kinh', ngay_vao = '2020-02-02' where id = %L$q$, y)) = 1,
    'Y chỉ ở A: NSA sửa được như cũ';
end $$;
reset role;
do $$ begin
  assert (select so_dien_thoai from public.nhan_vien where id = '20000000-0000-0000-0000-000000051a05') is null, 'X không bị sửa';
  assert (select ho_ten from public.nhan_vien where id = '20000000-0000-0000-0000-000000051a07') = '51-7', 'F không bị sửa';
  assert (select luong from public.nhan_vien_rieng_tu where nhan_vien_id = '20000000-0000-0000-0000-000000051a06') = 15000000, 'Y đã ghi';
  assert not exists (select 1 from public.nhan_vien_rieng_tu where nhan_vien_id = '20000000-0000-0000-0000-000000051a05'), 'X chưa có hồ sơ riêng';
end $$;

-- ═════════════ nhân sự B (NSB): X (A+B) không đủ quyền ở A ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000051a02');
do $$ begin
  assert pg_temp.chan(format($q$select public.ghi_rieng_tu(%L, '{"luong": 1}')$q$, '20000000-0000-0000-0000-000000051a05'), 'còn làm ở công ty khác'),
    'ISO-2: NSB ghi_rieng_tu X';
end $$;
reset role;

-- ═════════════ nhân sự cả A và B (NSAB): được ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000051a03');
do $$
declare x constant uuid := '20000000-0000-0000-0000-000000051a05'; f constant uuid := '20000000-0000-0000-0000-000000051a07'; v_id uuid;
begin
  perform public.ghi_rieng_tu(x, '{"luong": 20000000}');
  v_id := public.luu_nguoi_phu_thuoc(x, null, '{"ho_ten":"N","quan_he":"con","giam_tru_tu":"2026-01-01"}');
  perform public.xoa_nguoi_phu_thuoc(x, v_id);
  assert pg_temp.sua(format($q$update public.nhan_vien set so_dien_thoai = '0922', dan_toc = 'Kinh' where id = %L$q$, x)) = 1, 'NSAB sửa X';
  perform public.ghi_rieng_tu(f, '{"luong": 1}');
  assert pg_temp.sua(format($q$update public.nhan_vien set ho_ten = 'F moi' where id = %L$q$, f)) = 1, 'NSAB sửa F';
end $$;
reset role;
do $$ begin
  assert (select luong from public.nhan_vien_rieng_tu where nhan_vien_id = '20000000-0000-0000-0000-000000051a05') = 20000000, 'X đã ghi bởi NSAB';
end $$;

-- ═════════════ quản trị HST: được (kể cả người kiêm nhiệm) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000051a04');
do $$ declare x constant uuid := '20000000-0000-0000-0000-000000051a05'; begin
  perform public.ghi_rieng_tu(x, '{"luong": 21000000}');
  assert pg_temp.sua(format($q$update public.nhan_vien set so_dien_thoai = '0933' where id = %L$q$, x)) = 1, 'quản trị HST sửa X';
end $$;
reset role;

-- ═════════════ tự sửa hồ sơ thường của chính mình (S: nhân sự A + nhân viên B) giữ như cũ; luật 050 vẫn chặn ngày vào ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000051a08');
do $$ declare s constant uuid := '20000000-0000-0000-0000-000000051a08'; begin
  assert pg_temp.sua(format($q$update public.nhan_vien set so_dien_thoai = '0944', ho_ten = 'S moi' where id = %L$q$, s)) = 1, 'tự sửa SĐT / họ tên';
  assert pg_temp.chan(format($q$update public.nhan_vien set ngay_vao = '2019-01-01' where id = %L$q$, s), 'Không tự sửa ngày vào'), '050: tự sửa ngày vào vẫn bị chặn';
end $$;
reset role;
do $$ begin
  assert (select so_dien_thoai from public.nhan_vien where id = '20000000-0000-0000-0000-000000051a08') = '0944', 'S đã tự sửa';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
