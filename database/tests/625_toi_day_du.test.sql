-- Kiểm 625: toi_day_du() trả ĐÚNG những gì /auth/toi đọc bằng từng câu trước đây, và chỉ của chính người gọi.
--   Đối chứng = cách đọc cũ chạy bằng quyền của cùng người: bảng nhan_vien, quyen_cua_toi(), hst_toi_quan_tri(), v_nhan_vien (id = tôi, con_lam).
--   TEST CHÉO NGƯỜI / CHÉO CÔNG TY / CHÉO HỆ SINH THÁI: kết quả của một người không chứa id công ty, hệ sinh thái hay hồ sơ của người ngoài phạm vi.
--   HST 1: công ty A, B (đang hoạt động), C (đã tắt). HST 2: công ty D.
--   01 quản trị HST 1 (thành viên A) · 02 nhân viên A: dòng cũ ở A vai quản trị đã hết hạn + dòng mới vai nhân viên, từng ở B (đã rời)
--   03 nhân viên D (HST khác) · 04 bị khoá · 05 phải đổi mật khẩu · 06 đã nghỉ việc · 07 tài khoản chưa gắn hồ sơ · 08 vào B từ tháng sau (chưa tới ngày).
--   Kiểm thêm: hàm KHÔNG security definer (chạy bằng quyền người gọi), stable, search_path rỗng; anon không gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006250' || x)::uuid, 'u625' || x || '@t.local'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values
  ('30000000-0000-0000-0000-000000625a01', 'h-625-1', 'H625 một'), ('30000000-0000-0000-0000-000000625a02', 'h-625-2', 'H625 hai');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, dang_hoat_dong) values
  ('10000000-0000-0000-0000-000000625c01', '30000000-0000-0000-0000-000000625a01', 'a625', 'Công ty A 625', true),
  ('10000000-0000-0000-0000-000000625c02', '30000000-0000-0000-0000-000000625a01', 'b625', 'Công ty B 625', true),
  ('10000000-0000-0000-0000-000000625c03', '30000000-0000-0000-0000-000000625a01', 'c625', 'Công ty C 625', false),
  ('10000000-0000-0000-0000-000000625c04', '30000000-0000-0000-0000-000000625a02', 'd625', 'Công ty D 625', true);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, email, ngay_vao, trang_thai, ngay_nghi, tai_khoan_bi_khoa, phai_doi_mat_khau)
select ('20000000-0000-0000-0000-0000006250' || x)::uuid, case when x = '03' then '30000000-0000-0000-0000-000000625a02' else '30000000-0000-0000-0000-000000625a01' end::uuid,
       ('00000000-0000-0000-0000-0000006250' || x)::uuid, 'NV 625-' || x, 'u625' || x || '@t.local', '2023-01-01',
       case when x = '06' then 'nghi_viec' else 'chinh_thuc' end, case when x = '06' then current_date end, x = '04', x = '05'
from unnest(array['01','02','03','04','05','06','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000625001', '10000000-0000-0000-0000-000000625c01', 'quan_tri', '2023-01-01', null),
  ('20000000-0000-0000-0000-000000625002', '10000000-0000-0000-0000-000000625c01', 'quan_tri', '2023-01-01', '2023-12-31'),
  ('20000000-0000-0000-0000-000000625002', '10000000-0000-0000-0000-000000625c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000625002', '10000000-0000-0000-0000-000000625c02', 'nhan_vien', '2023-01-01', '2023-06-30'),
  ('20000000-0000-0000-0000-000000625003', '10000000-0000-0000-0000-000000625c04', 'quan_tri', '2023-01-01', null),
  ('20000000-0000-0000-0000-000000625004', '10000000-0000-0000-0000-000000625c01', 'quan_tri', '2023-01-01', null),
  ('20000000-0000-0000-0000-000000625005', '10000000-0000-0000-0000-000000625c01', 'quan_tri', '2023-01-01', null),
  ('20000000-0000-0000-0000-000000625006', '10000000-0000-0000-0000-000000625c01', 'quan_tri', '2023-01-01', null),
  ('20000000-0000-0000-0000-000000625008', '10000000-0000-0000-0000-000000625c02', 'quan_tri', current_date + 30, null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000625a01', '20000000-0000-0000-0000-000000625001');

-- So hàm với cách đọc cũ, bằng quyền của người đang giả lập. 'OK' hoặc tên phần lệch.
create function pg_temp.so() returns text language plpgsql as $$
declare f jsonb := public.toi_day_du()::jsonb;
begin
  if f -> 'tinh_trang' is distinct from public.tinh_trang_tai_khoan() then return 'tinh_trang lệch'; end if;
  if f -> 'nhan_vien' is distinct from (
    select jsonb_build_object('id', id, 'ma_nv', ma_nv, 'ho_ten', ho_ten, 'email', email, 'trang_thai', trang_thai, 'he_sinh_thai_id', he_sinh_thai_id)
    from public.nhan_vien where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec' and tai_khoan_bi_khoa = false) then return 'nhan_vien lệch'; end if;
  if f -> 'cong_ty' is distinct from (
    select coalesce(jsonb_agg(to_jsonb(c) || jsonb_build_object('he_sinh_thai', (select to_jsonb(h) from (select h.id, h.ma, h.ten, h.phan_he from public.he_sinh_thai h where h.id = c.he_sinh_thai_id) h)) order by c.ten), '[]')
    from (select id, ma, ten, loai, he_sinh_thai_id from public.cong_ty where dang_hoat_dong = true) c) then return 'cong_ty lệch'; end if;
  if (select count(*) from public.quyen_cua_toi()) <> (select coalesce(sum(jsonb_array_length(e.value)), 0) from jsonb_each(f -> 'quyen') e)
     or exists (select cong_ty_id::text, quyen from public.quyen_cua_toi()
                except select e.key, jsonb_array_elements_text(e.value) from jsonb_each(f -> 'quyen') e) then return 'quyen lệch'; end if;
  if f -> 'vai_tro' is distinct from (select coalesce(jsonb_object_agg(cong_ty_id, vai_tro), '{}') from public.v_nhan_vien where id = public.toi() and con_lam)
    then return 'vai_tro lệch với v_nhan_vien'; end if;
  if (select coalesce(jsonb_agg(x order by x), '[]') from jsonb_array_elements_text(f -> 'quan_tri_he_sinh_thai') x)
     is distinct from (select coalesce(jsonb_agg(h::text order by h::text), '[]') from public.hst_toi_quan_tri() h) then return 'quan_tri_he_sinh_thai lệch'; end if;
  return 'OK';
end $$;
-- công ty CỦA TEST NÀY theo đúng thứ tự hàm trả (HST mới tự có thêm đơn vị "Marketing chung": so đủ danh sách nằm ở pg_temp.so)
create function pg_temp.ct(f jsonb) returns text language sql as $$
  select coalesce(string_agg(right(x ->> 'id', 3), ',' order by n), '') from jsonb_array_elements(f -> 'cong_ty') with ordinality t(x, n) where x ->> 'id' like '%625c0_' $$;
grant execute on function pg_temp.so(), pg_temp.ct(jsonb) to authenticated;

-- 01 quản trị HST 1: thấy A, B (C đã tắt không vào danh sách), quyền ở cả công ty của HST, không dính HST 2
select pg_temp.la('00000000-0000-0000-0000-000000625001');
do $$ declare f jsonb := public.toi_day_du()::jsonb; e text := pg_temp.so();
begin
  assert e = 'OK', '01: ' || e;
  assert f #>> '{nhan_vien,id}' = '20000000-0000-0000-0000-000000625001', '01: hồ sơ của chính mình';
  assert pg_temp.ct(f) = 'c01,c02', '01: công ty đang hoạt động của HST, xếp theo tên: ' || pg_temp.ct(f);
  assert f #> '{cong_ty,0,he_sinh_thai}' = jsonb_build_object('id', '30000000-0000-0000-0000-000000625a01', 'ma', 'h-625-1', 'ten', 'H625 một',
    'phan_he', (select to_jsonb(phan_he) from public.he_sinh_thai where id = '30000000-0000-0000-0000-000000625a01')), '01: hệ sinh thái lồng trong công ty';
  assert jsonb_array_length(f #> '{quyen,10000000-0000-0000-0000-000000625c02}') > 0, '01: quản trị HST có quyền ở công ty B';
  assert f -> 'vai_tro' = '{"10000000-0000-0000-0000-000000625c01": "quan_tri"}', '01: vai trò';
  assert f -> 'quan_tri_he_sinh_thai' = '["30000000-0000-0000-0000-000000625a01"]', '01: HST đang quản trị';
  assert f::text !~ '625c04|625a02|625003', '01: không chứa công ty / HST / người của HST 2';
end $$;
reset role;

-- 02 nhân viên A: chỉ A; vai trò lấy dòng MỚI NHẤT (nhân viên, không phải quản trị cũ); B đã rời không còn; không thấy gì của người khác
select pg_temp.la('00000000-0000-0000-0000-000000625002');
do $$ declare f jsonb := public.toi_day_du()::jsonb; e text := pg_temp.so();
begin
  assert e = 'OK', '02: ' || e;
  assert f #>> '{nhan_vien,id}' = '20000000-0000-0000-0000-000000625002', '02: hồ sơ của chính mình';
  assert pg_temp.ct(f) = 'c01', '02: chỉ công ty A: ' || pg_temp.ct(f);
  assert f -> 'vai_tro' = '{"10000000-0000-0000-0000-000000625c01": "nhan_vien"}', '02: vai trò dòng mới nhất, bỏ công ty đã rời: ' || (f -> 'vai_tro')::text;
  assert f -> 'quan_tri_he_sinh_thai' = '[]', '02: không quản trị HST nào';
  assert not f -> 'quyen' ? '10000000-0000-0000-0000-000000625c02', '02: không có quyền ở công ty B';
  assert f::text !~ '625c02|625c03|625c04|625a02|62500[1345678]', '02: không chứa công ty khác, HST khác, hồ sơ người khác';
end $$;
reset role;

-- 03 nhân viên D (HST 2): chỉ D, không dính HST 1
select pg_temp.la('00000000-0000-0000-0000-000000625003');
do $$ declare f jsonb := public.toi_day_du()::jsonb; e text := pg_temp.so();
begin
  assert e = 'OK', '03: ' || e;
  assert pg_temp.ct(f) = 'c04', '03: chỉ công ty D: ' || pg_temp.ct(f);
  assert f -> 'vai_tro' = '{"10000000-0000-0000-0000-000000625c04": "quan_tri"}', '03: vai trò';
  assert f::text !~ '625c0[123]|625a01|62500[1245678]', '03: không chứa công ty / HST / người của HST 1';
end $$;
reset role;

-- 08 vào B từ tháng sau: chưa thấy công ty nào, chưa có quyền; vai trò theo đúng view (view tính con_lam theo ngày kết thúc)
select pg_temp.la('00000000-0000-0000-0000-000000625008');
do $$ declare f jsonb := public.toi_day_du()::jsonb; e text := pg_temp.so();
begin
  assert e = 'OK', '08: ' || e;
  assert pg_temp.ct(f) = '' and f -> 'quyen' = '{}', '08: chưa tới ngày vào thì chưa thấy công ty, chưa có quyền';
end $$;
reset role;

-- 04 bị khoá · 05 phải đổi mật khẩu · 06 nghỉ việc · 07 chưa gắn hồ sơ: CHỈ có tình trạng, không đọc gì thêm
do $$ declare f jsonb; x text; begin
  foreach x in array array['04', '05', '06', '07'] loop
    perform pg_temp.la(('00000000-0000-0000-0000-0000006250' || x)::uuid);
    f := public.toi_day_du()::jsonb;
    assert (select array_agg(k) from jsonb_object_keys(f) k) = array['tinh_trang'], x || ': chỉ trả tình trạng: ' || f::text;
    assert f -> 'tinh_trang' = public.tinh_trang_tai_khoan(), x || ': tình trạng đúng';
    assert case x when '04' then (f #>> '{tinh_trang,bi_khoa}')::boolean when '05' then (f #>> '{tinh_trang,phai_doi_mat_khau}')::boolean
                  when '06' then (f #>> '{tinh_trang,nghi_viec}')::boolean else not (f #>> '{tinh_trang,co_ho_so}')::boolean end, x || ': đúng cờ';
    reset role;
  end loop;
end $$;
reset role;

do $$ begin
  assert not has_function_privilege('anon', 'public.toi_day_du()', 'execute') and has_function_privilege('authenticated', 'public.toi_day_du()', 'execute'), 'quyền gọi hàm';
  assert (select not prosecdef and provolatile = 's' and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.toi_day_du()'::regprocedure),
    'chạy bằng quyền người gọi (không definer), stable, search_path rỗng';
end $$;

rollback;
