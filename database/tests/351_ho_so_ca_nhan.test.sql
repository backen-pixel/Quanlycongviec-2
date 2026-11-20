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

-- ═════════════ ghi 5 cột: người có nhan_vien.sua nhưng KHÔNG có xem_rieng_tu (SK) ═════════════
-- không đè được bằng null / rỗng (form không thấy giá trị nên gửi trống), không đổi được sang giá trị khác; cột khác vẫn đổi
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000051b05', 'u51b5@t.local');
insert into public.vai_tro (he_sinh_thai_id, ma, ten) values ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'Sửa không xem riêng tư');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen) values
  ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'nhan_vien.sua'),
  ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'nhan_vien.xem');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai)
  values ('20000000-0000-0000-0000-000000051b05', '30000000-0000-0000-0000-000000051b01', '00000000-0000-0000-0000-000000051b05', 'SK', '2020-01-01', 'thu_viec');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000051b05', '10000000-0000-0000-0000-000000051b01', 'sua_khong_xem', '2024-01-01', null);
select pg_temp.la('00000000-0000-0000-0000-000000051b05');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; n int; begin
  assert not public.co_quyen_tren_nv(z, 'nhan_vien.xem_rieng_tu') and public.co_quyen_tren_nv(z, 'nhan_vien.sua'), 'SK: có sua, không có xem_rieng_tu';
  -- cập nhật cả bản ghi, 5 cột null / rỗng: giữ giá trị cũ, cột khác đổi
  update public.nhan_vien set ho_ten = 'Z moi', so_dien_thoai = '0955', dan_toc = null, ngay_sinh = null, gioi_tinh = null,
    quoc_tich = '', email_ca_nhan = null where id = z;
  get diagnostics n = row_count;
  assert n = 1, 'SK: UPDATE bị lọc mất dòng';
  assert pg_temp.chan(format($q$update public.nhan_vien set dan_toc = 'Hoa' where id = %L$q$, z), 'Không có quyền sửa thông tin cá nhân'), 'SK: đổi dan_toc';
  assert pg_temp.chan(format($q$update public.nhan_vien set ngay_sinh = '2000-01-01' where id = %L$q$, z), 'Không có quyền sửa thông tin cá nhân'), 'SK: đổi ngay_sinh';
  assert pg_temp.chan(format($q$update public.nhan_vien set gioi_tinh = 'khac', quoc_tich = '' where id = %L$q$, z), 'Không có quyền sửa thông tin cá nhân'), 'SK: đổi gioi_tinh';
  assert pg_temp.chan(format($q$update public.nhan_vien set email_ca_nhan = 'x@y.z' where id = %L$q$, z), 'Không có quyền sửa thông tin cá nhân'), 'SK: đổi email_ca_nhan';
  assert pg_temp.chan(format($q$update public.nhan_vien set quoc_tich = 'Lao' where id = %L$q$, z), 'Không có quyền sửa thông tin cá nhân'), 'SK: đổi quoc_tich';
end $$;
reset role;
do $$ declare r public.nhan_vien; begin
  select * into r from public.nhan_vien where id = '20000000-0000-0000-0000-000000051b03';
  assert r.dan_toc = 'Kinh' and r.ngay_sinh = '1990-05-05' and r.gioi_tinh = 'nam' and r.quoc_tich = 'Việt Nam' and r.email_ca_nhan = 'rieng3@mail.local',
    '5 cột cũ còn nguyên sau khi SK gửi null (thấy ' || coalesce(r.dan_toc, '-') || '/' || coalesce(r.gioi_tinh, '-') || '/' || coalesce(r.quoc_tich, '-') || ')';
  assert r.ho_ten = 'Z moi' and r.so_dien_thoai = '0955', 'cột khác vẫn đổi được';
end $$;
-- nhân sự A (có xem_rieng_tu): đổi và xoá về null được
select pg_temp.la('00000000-0000-0000-0000-000000051b01');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; begin
  update public.nhan_vien set dan_toc = 'Hoa', ngay_sinh = null, quoc_tich = 'Lao', email_ca_nhan = null where id = z;
end $$;
reset role;
do $$ declare r public.nhan_vien; begin
  select * into r from public.nhan_vien where id = '20000000-0000-0000-0000-000000051b03';
  assert r.dan_toc = 'Hoa' and r.ngay_sinh is null and r.quoc_tich = 'Lao' and r.email_ca_nhan is null and r.gioi_tinh = 'nam', 'NS đổi / xoá được 5 cột';
end $$;

-- quyền thực thi
do $$ begin
  assert not has_function_privilege('anon', 'public.xem_ho_so_ca_nhan(uuid)', 'execute'), 'anon gọi được xem_ho_so_ca_nhan';
  assert has_function_privilege('authenticated', 'public.xem_ho_so_ca_nhan(uuid)', 'execute'), 'authenticated mất xem_ho_so_ca_nhan';
  assert not has_function_privilege('authenticated', 'public.du_quyen_moi_cong_ty_cua_nv(uuid, text)', 'execute'), 'hàm nội bộ mở cho authenticated';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
