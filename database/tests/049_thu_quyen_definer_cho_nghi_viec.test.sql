-- Kiểm 049: (DEF-1) chep_vai_tro_mau không gọi được từ client; (DEF-4) không hàm SECURITY DEFINER nào trong public mở cho anon,
--           hàm nội bộ / trigger không mở cho authenticated; (ISO-1) cho_nghi_viec chỉ đóng vị trí ở công ty người gọi có quyền,
--           không vô hiệu hoá quản trị HST / quản trị công ty, chỉ đặt "nghỉ việc" khi hết vị trí; an_danh_hoa đòi quyền ở mọi
--           công ty người đó từng thuộc (hoặc quản trị HST). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- true nếu câu lệnh bị từ chối vì thiếu quyền (42501: hàm tự raise, hoặc "permission denied for function")
create function pg_temp.chan(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false; exception when insufficient_privilege then return true; end $$;

-- 01 QA quản trị A · 02 NSA nhân sự A · 03 QH quản trị HST (có dòng nhân viên ở A) · 04 K kiêm nhiệm (A nhân viên, B quản trị)
-- 05 Y nhân viên chỉ ở A · 06 QB quản trị B · 07 K2 đã nghỉ hẳn (từng ở B, dòng cuối ở A) · 08 Y2 nhân viên chỉ ở A
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000049a' || lpad(n::text, 2, '0'))::uuid, 'u49' || n || '@t.local'
  from generate_series(1, 8) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000049a01', 'h-049', 'H49');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000049a01', '30000000-0000-0000-0000-000000049a01', 'A49', 'A49'),
  ('10000000-0000-0000-0000-000000049a02', '30000000-0000-0000-0000-000000049a01', 'B49', 'B49');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000049a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000049a01',
       ('00000000-0000-0000-0000-000000049a' || lpad(n::text, 2, '0'))::uuid,
       '49-' || n, '2020-01-01', case when n = 7 then 'nghi_viec' else 'thu_viec' end, case when n = 7 then date '2025-06-30' end
from generate_series(1, 8) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000049a01', '20000000-0000-0000-0000-000000049a03');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000049a01', '10000000-0000-0000-0000-000000049a01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a02', '10000000-0000-0000-0000-000000049a01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a03', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a04', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a04', '10000000-0000-0000-0000-000000049a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a05', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a06', '10000000-0000-0000-0000-000000049a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a07', '10000000-0000-0000-0000-000000049a02', 'nhan_vien', '2020-01-01', '2025-06-01'),
  ('20000000-0000-0000-0000-000000049a07', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2020-01-01', '2025-06-30'),
  ('20000000-0000-0000-0000-000000049a08', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null);

-- ═════════════ DEF-1 + DEF-4: quyền EXECUTE ═════════════
do $$ declare r record; begin
  assert not has_function_privilege('authenticated', 'public.chep_vai_tro_mau(uuid)', 'execute'), 'DEF-1: authenticated gọi được chep_vai_tro_mau';
  assert not has_function_privilege('anon', 'public.chep_vai_tro_mau(uuid)', 'execute'), 'DEF-1: anon gọi được chep_vai_tro_mau';
  assert not has_function_privilege('authenticated', 'public.kiem_quan_tri_hst(uuid)', 'execute'), 'DEF-4: authenticated gọi được kiem_quan_tri_hst';
  -- mọi hàm SECURITY DEFINER trong public: anon không gọi được (trừ hook kiểm token của PostgREST chạy cho mọi role)
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prosecdef and p.proname <> 'kiem_token_ung_dung'
             and has_function_privilege('anon', p.oid, 'execute') loop
    raise exception 'DEF-4: anon gọi được hàm SECURITY DEFINER %', r.ham;
  end loop;
  -- hàm trigger SECURITY DEFINER: client không gọi trực tiếp được
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prosecdef and p.prorettype = 'trigger'::regtype
             and has_function_privilege('authenticated', p.oid, 'execute') loop
    raise exception 'DEF-4: authenticated gọi được hàm trigger %', r.ham;
  end loop;
  -- không làm gãy hàm người dùng
  assert has_function_privilege('authenticated', 'public.toi()', 'execute')
     and has_function_privilege('authenticated', 'public.co_quyen(uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.hst_toi_quan_tri()', 'execute')
     and has_function_privilege('authenticated', 'public.an_danh_hoa(uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.cho_nghi_viec(uuid, date, uuid)', 'execute'), 'authenticated mất quyền gọi hàm người dùng';
end $$;

-- NSA gọi thẳng chep_vai_tro_mau để lấy lại quyền quản trị HST đã gỡ → bị từ chối
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000049a01'
  and vai_tro = 'nhan_su' and quyen = 'nhan_vien.xem_rieng_tu';
select pg_temp.la('00000000-0000-0000-0000-000000049a02');
do $$ begin
  assert pg_temp.chan(format('select public.chep_vai_tro_mau(%L)', '30000000-0000-0000-0000-000000049a01')),
    'DEF-1: nhân sự gọi được chep_vai_tro_mau';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000049a01'
                     and vai_tro = 'nhan_su' and quyen = 'nhan_vien.xem_rieng_tu'), 'DEF-1: quyền đã gỡ quay lại';
end $$;
-- trigger tạo HST mới vẫn chép vai trò mẫu
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000049a02', 'h-049b', 'H49B');
do $$ begin
  assert exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000049a02'),
    'HST mới vẫn được chép vai trò mẫu (trigger)';
end $$;

-- ═════════════ ISO-1 — nhân sự công ty A (NSA) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000049a02');
do $$ declare k constant uuid := '20000000-0000-0000-0000-000000049a04'; begin
  -- ca 2: quản trị HST có dòng ở A
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a03')),
    'ISO-1: nhân sự A cho quản trị HST nghỉ việc';
  -- ca 3: quản trị công ty A
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a01')),
    'ISO-1: nhân sự A cho quản trị công ty A nghỉ việc';
  -- ca 1: không chỉ định công ty → chỉ đóng dòng ở A
  perform public.cho_nghi_viec(k);
  -- nhân viên chỉ ở A: như cũ
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a05');
end $$;
reset role;
do $$ declare k constant uuid := '20000000-0000-0000-0000-000000049a04'; begin
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = k and cong_ty_id = '10000000-0000-0000-0000-000000049a02'
                 and den_ngay is null), 'ISO-1: dòng quản trị B của K bị đóng theo';
  assert (select trang_thai from public.nhan_vien where id = k) <> 'nghi_viec', 'ISO-1: K (còn làm ở B) bị đặt nghỉ việc toàn hồ sơ';
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = k and cong_ty_id = '10000000-0000-0000-0000-000000049a01'
                 and den_ngay = current_date), 'dòng A của K đã đóng';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a03') <> 'nghi_viec', 'ISO-1: quản trị HST bị đặt nghỉ';
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a03' and den_ngay is null),
    'ISO-1: dòng của quản trị HST bị đóng';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a01') <> 'nghi_viec', 'ISO-1: quản trị A bị đặt nghỉ';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a05') = 'nghi_viec', 'Y (chỉ ở A) đã nghỉ';
end $$;

-- K vẫn là quản trị B, vẫn có danh tính
select pg_temp.la('00000000-0000-0000-0000-000000049a04');
do $$ begin
  assert public.toi() is not null and public.co_quyen('10000000-0000-0000-0000-000000049a02', 'to_chuc.sua'), 'ISO-1: K mất quyền quản trị B';
end $$;
reset role;

-- NSA chỉ định công ty B (không có quyền ở B) → từ chối, dòng B của K vẫn mở
select pg_temp.la('00000000-0000-0000-0000-000000049a02');
do $$ begin
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L, current_date, %L)', '20000000-0000-0000-0000-000000049a04',
                             '10000000-0000-0000-0000-000000049a02')), 'ISO-1: nhân sự A đóng vị trí của K ở công ty B';
end $$;
reset role;

-- quản trị HST vẫn là quản trị HST
select pg_temp.la('00000000-0000-0000-0000-000000049a03');
do $$ begin
  assert '30000000-0000-0000-0000-000000049a01' in (select public.hst_toi_quan_tri()), 'ISO-1: mất quản trị HST';
end $$;
reset role;

-- quản trị A không tự cho mình nghỉ; cho nhân viên Y2 nghỉ được (chỉ định đúng công ty A)
select pg_temp.la('00000000-0000-0000-0000-000000049a01');
do $$ begin
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a01')), 'ISO-1: tự cho mình nghỉ việc';
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a08', current_date, '10000000-0000-0000-0000-000000049a01');
  -- an_danh_hoa: K2 từng ở cả B, dòng cuối ở A → quản trị A không đủ quyền (không có quyền ở B)
  assert pg_temp.chan(format('select public.an_danh_hoa(%L, %L)', '20000000-0000-0000-0000-000000049a07', 'Đơn yêu cầu xoá')),
    'ISO-1: quản trị A ẩn danh hoá người từng ở công ty B';
  -- người chỉ từng ở A: như cũ
  perform public.an_danh_hoa('20000000-0000-0000-0000-000000049a08', 'Đơn yêu cầu xoá dữ liệu');
end $$;
reset role;
do $$ begin
  assert (select da_an_danh_luc is not null from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a08'), 'Y2 đã ẩn danh';
  assert (select da_an_danh_luc is null from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a07'), 'K2 chưa bị ẩn danh';
end $$;

-- quản trị HST: cho K nghỉ không chỉ định công ty → đóng mọi dòng còn lại, đặt nghỉ; ẩn danh K2 được
select pg_temp.la('00000000-0000-0000-0000-000000049a03');
do $$ begin
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a04');
  perform public.an_danh_hoa('20000000-0000-0000-0000-000000049a07', 'Đơn yêu cầu xoá dữ liệu');
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a04'
                     and (den_ngay is null or den_ngay > current_date)), 'quản trị HST đóng hết vị trí của K';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a04') = 'nghi_viec', 'K đã nghỉ';
  assert (select da_an_danh_luc is not null from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a07'), 'quản trị HST ẩn danh được K2';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
