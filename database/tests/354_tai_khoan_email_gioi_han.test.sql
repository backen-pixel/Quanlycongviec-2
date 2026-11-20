-- Kiểm 354: đổi email hồ sơ của người đã có tài khoản / đang là quản trị (T-447 NODE-1). ROLLBACK.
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

-- 01 NS nhân sự (có tài khoản) · 02 QT quản trị công ty, chưa có tài khoản · 03 NV nhân viên có tài khoản · 04 NV2 chưa có tài khoản
-- 05 QH quản trị HST (có tài khoản)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000054a' || lpad(n::text, 2, '0'))::uuid, 'u54a' || n || '@t.local'
  from generate_series(1, 5) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000054a01', 'h-354a', 'H54A');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000054a01', '30000000-0000-0000-0000-000000054a01', 'A54', 'Công ty A54', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, email, ngay_vao)
select ('20000000-0000-0000-0000-000000054a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000054a01',
       case when n in (1, 3, 5) then ('00000000-0000-0000-0000-000000054a' || lpad(n::text, 2, '0'))::uuid end,
       '54a-' || n, 'nv54a' || n || '@t.local', '2020-01-01'
from generate_series(1, 5) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000054a01', '20000000-0000-0000-0000-000000054a05');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054a01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000054a02', '10000000-0000-0000-0000-000000054a01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000054a03', '10000000-0000-0000-0000-000000054a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000054a04', '10000000-0000-0000-0000-000000054a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000054a05', '10000000-0000-0000-0000-000000054a01', 'nhan_vien', '2020-01-01');

select pg_temp.la('00000000-0000-0000-0000-000000054a01');   -- nhân sự
do $$ begin
  assert pg_temp.chan($q$update public.nhan_vien set email = 'chiem@t.local' where id = '20000000-0000-0000-0000-000000054a02'$q$,
         'đổi email đăng nhập'), 'nhân sự đổi email quản trị công ty (chưa có tài khoản) phải bị chặn';
  assert pg_temp.chan($q$update public.nhan_vien set email = 'x@t.local' where id = '20000000-0000-0000-0000-000000054a05'$q$,
         'đổi email đăng nhập'), 'nhân sự đổi email quản trị HST phải bị chặn';
  assert pg_temp.chan($q$update public.nhan_vien set email = 'tu@t.local' where id = '20000000-0000-0000-0000-000000054a01'$q$,
         'đổi email đăng nhập'), 'tự đổi email khi đã có tài khoản phải bị chặn';
  -- nhân viên thường đã có tài khoản: nhân sự có nhan_vien.tai_khoan → được
  update public.nhan_vien set email = 'moi3@t.local' where id = '20000000-0000-0000-0000-000000054a03';
  assert (select email from public.nhan_vien where id = '20000000-0000-0000-0000-000000054a03') = 'moi3@t.local', 'đổi email nhân viên thường có tài khoản';
  -- người chưa có tài khoản, không phải quản trị: như cũ
  update public.nhan_vien set email = 'moi4@t.local' where id = '20000000-0000-0000-0000-000000054a04';
  assert (select email from public.nhan_vien where id = '20000000-0000-0000-0000-000000054a04') = 'moi4@t.local', 'người chưa có tài khoản đổi như cũ';
  -- cột khác của quản trị vẫn sửa được
  update public.nhan_vien set ho_ten = 'QT mới' where id = '20000000-0000-0000-0000-000000054a02';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000054a05');   -- quản trị HST
do $$ begin
  update public.nhan_vien set email = 'qt-moi@t.local' where id = '20000000-0000-0000-0000-000000054a02';
  assert (select email from public.nhan_vien where id = '20000000-0000-0000-0000-000000054a02') = 'qt-moi@t.local', 'quản trị HST đổi email quản trị công ty';
end $$;

reset role;
select set_config('request.jwt.claims', '', true);
do $$ begin
  update public.nhan_vien set email = 'dv@t.local' where id = '20000000-0000-0000-0000-000000054a01';   -- không JWT (service_role)
  assert (select email from public.nhan_vien where id = '20000000-0000-0000-0000-000000054a01') = 'dv@t.local', 'service_role không bị chặn';
end $$;

rollback;
