-- Kiểm 351 (PII-2): dan_toc / ngay_sinh / gioi_tinh / quoc_tich / email_ca_nhan không đọc được qua SELECT bảng bởi authenticated;
-- cột còn lại vẫn đọc; xem_ho_so_ca_nhan: chính mình / có xem_rieng_tu / quản trị HST, ghi nhật ký XEM (trừ tự xem); đồng nghiệp 42501;
-- ghi vẫn qua UPDATE; v_nhan_vien không lộ lại 5 cột. ROLLBACK.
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

-- 01 NS nhân sự A · 02 C đồng nghiệp thường A · 03 Z nhân viên (người được xem) A · 04 QH quản trị HST (có dòng ở A)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000051b' || lpad(n::text, 2, '0'))::uuid, 'u51b' || n || '@t.local'
  from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000051b01', 'h-351b', 'H51B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000051b01', '30000000-0000-0000-0000-000000051b01', 'A51B', 'A51B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, dan_toc, ngay_sinh, gioi_tinh, quoc_tich, email_ca_nhan)
select ('20000000-0000-0000-0000-000000051b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000051b01',
       ('00000000-0000-0000-0000-000000051b' || lpad(n::text, 2, '0'))::uuid, '51b-' || n, '2020-01-01', 'thu_viec',
       'Tay', '1990-05-05', 'nu', 'Việt Nam', 'rieng' || n || '@mail.local'
from generate_series(1, 4) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000051b01', '20000000-0000-0000-0000-000000051b04');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000051b01', '10000000-0000-0000-0000-000000051b01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051b02', '10000000-0000-0000-0000-000000051b01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051b03', '10000000-0000-0000-0000-000000051b01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051b04', '10000000-0000-0000-0000-000000051b01', 'nhan_vien', '2024-01-01', null);

-- quyền cấp cột: đúng 5 cột bị thu SELECT (vẫn UPDATE được), cột khác giữ nguyên
do $$ declare c text; begin
  foreach c in array array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'] loop
    assert not has_column_privilege('authenticated', 'public.nhan_vien', c, 'select'), 'authenticated còn SELECT cột ' || c;
    assert has_column_privilege('authenticated', 'public.nhan_vien', c, 'update'), 'authenticated mất UPDATE cột ' || c;
  end loop;
  assert not exists (select 1 from pg_attribute a where a.attrelid = 'public.nhan_vien'::regclass and a.attnum > 0 and not a.attisdropped
    and a.attname not in ('dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan')
    and not has_column_privilege('authenticated', 'public.nhan_vien', a.attname, 'select')), 'có cột khác bị mất SELECT';
  assert not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'v_nhan_vien'
    and column_name in ('dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan')), 'v_nhan_vien lộ lại cột nhạy cảm';
end $$;

-- đồng nghiệp thường (C)
select pg_temp.la('00000000-0000-0000-0000-000000051b02');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; n int; begin
  assert pg_temp.chan('select dan_toc from public.nhan_vien', 'permission denied'), 'C đọc dan_toc qua bảng';
  assert pg_temp.chan('select ngay_sinh from public.nhan_vien', 'permission denied'), 'C đọc ngay_sinh qua bảng';
  assert pg_temp.chan('select * from public.nhan_vien', 'permission denied'), 'C select * qua bảng';
  assert pg_temp.chan(format('select email_ca_nhan from public.nhan_vien where id = %L', z), 'permission denied'), 'C đọc email_ca_nhan có lọc';
  select count(*) into n from public.nhan_vien where ho_ten like '51b-%';
  assert n = 4, 'C vẫn đọc được họ tên đồng nghiệp (thấy ' || n || ')';
  select count(*) into n from public.v_nhan_vien where ho_ten like '51b-%';
  assert n >= 1, 'C vẫn đọc v_nhan_vien';
  assert pg_temp.chan(format('select public.xem_ho_so_ca_nhan(%L)', z), 'Không có quyền xem thông tin cá nhân'), 'C xem_ho_so_ca_nhan Z';
  -- chính mình: được, không ghi nhật ký
  assert (public.xem_ho_so_ca_nhan('20000000-0000-0000-0000-000000051b02') ->> 'dan_toc') = 'Tay', 'C xem mình';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b02'), 'tự xem mình không ghi nhật ký';
  assert not exists (select 1 from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03'), 'C bị chặn nên không có XEM';
end $$;

-- nhân sự A (xem_rieng_tu): đọc được, có nhật ký XEM; ghi vẫn qua UPDATE
select pg_temp.la('00000000-0000-0000-0000-000000051b01');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; v jsonb; begin
  v := public.xem_ho_so_ca_nhan(z);
  assert v ->> 'dan_toc' = 'Tay' and v ->> 'ngay_sinh' = '1990-05-05' and v ->> 'gioi_tinh' = 'nu'
     and v ->> 'quoc_tich' = 'Việt Nam' and v ->> 'email_ca_nhan' = 'rieng3@mail.local', 'NS đọc đủ 5 cột';
  update public.nhan_vien set dan_toc = 'Kinh', gioi_tinh = 'nam' where id = z;
  assert (public.xem_ho_so_ca_nhan(z) ->> 'dan_toc') = 'Kinh', 'ghi qua UPDATE vẫn chạy';
  assert pg_temp.chan(format('select dan_toc from public.nhan_vien where id = %L', z), 'permission denied'), 'NS vẫn không SELECT cột qua bảng';
  assert pg_temp.chan(format('select public.xem_ho_so_ca_nhan(%L)', gen_random_uuid()), 'Không có quyền'), 'người lạ';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03'
          and nguoi = '00000000-0000-0000-0000-000000051b01' and bang = 'nhan_vien') = 2, 'có dòng nhật ký XEM của NS (2 lần xem)';
  assert (select he_sinh_thai_id from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03' limit 1)
         = '30000000-0000-0000-0000-000000051b01', 'nhật ký XEM có hệ sinh thái';
end $$;

-- quản trị HST (không có vai trò đặc biệt trong công ty): đọc được
select pg_temp.la('00000000-0000-0000-0000-000000051b04');
do $$ begin
  assert (public.xem_ho_so_ca_nhan('20000000-0000-0000-0000-000000051b03') ->> 'quoc_tich') = 'Việt Nam', 'quản trị HST đọc được';
end $$;
reset role;

-- quyền thực thi
do $$ begin
  assert not has_function_privilege('anon', 'public.xem_ho_so_ca_nhan(uuid)', 'execute'), 'anon gọi được xem_ho_so_ca_nhan';
  assert has_function_privilege('authenticated', 'public.xem_ho_so_ca_nhan(uuid)', 'execute'), 'authenticated mất xem_ho_so_ca_nhan';
  assert not has_function_privilege('authenticated', 'public.du_quyen_moi_cong_ty_cua_nv(uuid, text)', 'execute'), 'hàm nội bộ mở cho authenticated';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
