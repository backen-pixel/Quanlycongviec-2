-- Kiểm 049 (DEF-1, DEF-4): chep_vai_tro_mau không gọi được từ client; không hàm SECURITY DEFINER nào trong public mở cho anon;
-- hàm trigger không mở cho authenticated; hàm người dùng vẫn mở cho authenticated; service_role không mất gì. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- true nếu câu lệnh bị từ chối vì thiếu quyền (42501: hàm tự raise, hoặc "permission denied for function")
create function pg_temp.chan(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  -- chỉ nhận "permission denied for function" (thu EXECUTE), không nhận 42501 do thân hàm tự raise
  if sqlerrm not like 'permission denied for function%' then raise exception 'chặn sai chỗ: %', sqlerrm; end if;
  return true;
end $$;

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
  -- service_role (backend khoá service) không mất hàm SECURITY DEFINER nào
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prosecdef and not has_function_privilege('service_role', p.oid, 'execute') loop
    raise exception 'service_role mất quyền gọi %', r.ham;
  end loop;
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

rollback;
