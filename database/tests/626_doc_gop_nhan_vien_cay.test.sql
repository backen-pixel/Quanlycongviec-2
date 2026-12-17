-- Kiểm 626: hai hàm đọc gộp thong_ke_nhan_vien / cay_to_chuc trả ĐÚNG thứ người gọi tự đọc được qua RLS, không hơn.
--   (1) thuộc tính: security INVOKER, stable; anon không gọi được.
--   (2) số tuyệt đối với quản trị HST; (3) với mọi vai: kết quả hàm = các câu đọc thẳng cũ dưới cùng vai;
--   (4) CHÉO CÔNG TY / HST: người HST khác và tài khoản bị khoá không đếm được, không thấy công ty, người, quản lý HST của bên kia. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;

-- HST A: công ty C1 (người 1–5, 7), C2 (người 8). HST B: công ty C3 (người 6).
-- 1 quản trị HST A · 2 nhân viên thường · 3 thử việc, chưa có tài khoản · 4 tài khoản bị khoá · 5 nghỉ năm nay · 7 nghỉ năm trước
insert into auth.users (id, email) select ('00000000-0000-0000-0000-00000062600' || x)::uuid, 'u626' || x || '@t.local' from unnest(array[1, 2, 4, 6]) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000626a01', 'h-626', 'H626'), ('30000000-0000-0000-0000-000000626a02', 'h-626b', 'H626B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000626c01', '30000000-0000-0000-0000-000000626a01', 'c1-626', 'Một 626'),
  ('10000000-0000-0000-0000-000000626c02', '30000000-0000-0000-0000-000000626a01', 'c2-626', 'Hai 626'),
  ('10000000-0000-0000-0000-000000626c03', '30000000-0000-0000-0000-000000626a02', 'c3-626', 'Ba 626');
insert into public.phong_ban (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000626b02', '10000000-0000-0000-0000-000000626c01', 'P2 626'), ('40000000-0000-0000-0000-000000626b01', '10000000-0000-0000-0000-000000626c01', 'P1 626');
insert into public.khu_vuc (id, cong_ty_id, ten) values ('50000000-0000-0000-0000-000000626d01', '10000000-0000-0000-0000-000000626c01', 'K1 626');
insert into public.chuc_danh (id, cong_ty_id, ten, thu_tu) values ('60000000-0000-0000-0000-000000626e01', '10000000-0000-0000-0000-000000626c01', 'A 626', 2), ('60000000-0000-0000-0000-000000626e02', '10000000-0000-0000-0000-000000626c01', 'B 626', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-00000062600' || x)::uuid, case when x = 6 then '30000000-0000-0000-0000-000000626a02' else '30000000-0000-0000-0000-000000626a01' end::uuid,
       case when x in (1, 2, 4, 6) then ('00000000-0000-0000-0000-00000062600' || x)::uuid end, 'NV 626-' || x, '2024-01-01',
       case when x = 3 then 'thu_viec' when x in (5, 7) then 'nghi_viec' else 'chinh_thuc' end,
       case x when 5 then date '2026-03-01' when 7 then date '2025-06-01' end
from generate_series(1, 8) x;
update public.nhan_vien set tai_khoan_bi_khoa = true where id = '20000000-0000-0000-0000-000000626004';
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay, phong_ban_id, chuc_danh_id, quan_ly_id) values
  ('20000000-0000-0000-0000-000000626001', '10000000-0000-0000-0000-000000626c01', 'nhan_vien', '2024-01-01', null, null, null, null),
  ('20000000-0000-0000-0000-000000626002', '10000000-0000-0000-0000-000000626c01', 'nhan_vien', '2024-01-01', null, '40000000-0000-0000-0000-000000626b01', '60000000-0000-0000-0000-000000626e01', '20000000-0000-0000-0000-000000626001'),
  ('20000000-0000-0000-0000-000000626003', '10000000-0000-0000-0000-000000626c01', 'nhan_vien', '2024-01-01', null, '40000000-0000-0000-0000-000000626b01', null, '20000000-0000-0000-0000-000000626002'),
  ('20000000-0000-0000-0000-000000626004', '10000000-0000-0000-0000-000000626c01', 'nhan_vien', '2024-01-01', null, null, null, null),
  ('20000000-0000-0000-0000-000000626005', '10000000-0000-0000-0000-000000626c01', 'nhan_vien', '2024-01-01', '2026-03-01', null, null, null),
  ('20000000-0000-0000-0000-000000626007', '10000000-0000-0000-0000-000000626c01', 'nhan_vien', '2024-01-01', '2025-06-01', null, null, null),
  ('20000000-0000-0000-0000-000000626008', '10000000-0000-0000-0000-000000626c02', 'nhan_vien', '2024-01-01', null, null, null, null),
  ('20000000-0000-0000-0000-000000626006', '10000000-0000-0000-0000-000000626c03', 'nhan_vien', '2024-01-01', null, null, null, null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000626a01', '20000000-0000-0000-0000-000000626001');

-- ── (1) thuộc tính ──
do $$ declare r record; n int := 0; begin
  for r in select p.oid::regprocedure::text ten, p.prosecdef, p.provolatile from pg_proc p
           where p.oid in ('public.thong_ke_nhan_vien(uuid,date)'::regprocedure, 'public.cay_to_chuc(int)'::regprocedure) loop
    n := n + 1;
    assert not r.prosecdef, r.ten || ' phải là security INVOKER (RLS của người gọi quyết)';
    assert r.provolatile = 's', r.ten || ' phải stable';
    assert has_function_privilege('authenticated', r.ten, 'execute') and not has_function_privilege('anon', r.ten, 'execute'), r.ten || ': chỉ authenticated được gọi';
  end loop;
  assert n = 2;
end $$;

-- (3) kết quả hàm = các câu đọc thẳng (đúng 6 câu đếm và 7 danh sách của route cũ), chạy dưới vai người gọi
create function pg_temp.khop(p_nhan text) returns void language plpgsql as $$
declare ct uuid; tk jsonb; cay jsonb; b text; dn date := '2026-01-01';
begin
  foreach ct in array array['10000000-0000-0000-0000-000000626c01', '10000000-0000-0000-0000-000000626c02', '10000000-0000-0000-0000-000000626c03']::uuid[] loop
    tk := public.thong_ke_nhan_vien(ct, dn);
    assert (tk ->> 'chinh_thuc')::int = (select count(*) from public.v_nhan_vien where cong_ty_id = ct and trang_thai = 'chinh_thuc')
       and (tk ->> 'thu_viec')::int = (select count(*) from public.v_nhan_vien where cong_ty_id = ct and trang_thai = 'thu_viec')
       and (tk ->> 'nghi_viec')::int = (select count(*) from public.v_nhan_vien where cong_ty_id = ct and trang_thai = 'nghi_viec')
       and (tk ->> 'chua_tai_khoan')::int = (select count(*) from public.v_nhan_vien where cong_ty_id = ct and trang_thai <> 'nghi_viec' and co_tai_khoan = false)
       and (tk ->> 'bi_khoa')::int = (select count(*) from public.v_nhan_vien where cong_ty_id = ct and trang_thai <> 'nghi_viec' and tai_khoan_bi_khoa = true)
       and (tk ->> 'nghi_nam_nay')::int = (select count(*) from public.v_nhan_vien where cong_ty_id = ct and trang_thai = 'nghi_viec' and ngay_nghi >= dn),
      p_nhan || ': thống kê lệch câu đếm thẳng ở ' || ct || ' → ' || tk::text;
  end loop;
  cay := public.cay_to_chuc(5001);
  foreach b in array array['he_sinh_thai', 'cong_ty', 'phong_ban', 'khu_vuc'] loop
    assert (select coalesce(jsonb_agg(e -> 'id'), '[]') from jsonb_array_elements(cay -> b) e)
         = (select coalesce(jsonb_agg(to_jsonb(x.id)), '[]') from pg_temp.ds_id(b) x), p_nhan || ': ' || b || ' lệch (tập hoặc thứ tự)';
  end loop;
  assert (select coalesce(jsonb_agg(e -> 'id'), '[]') from jsonb_array_elements(cay -> 'chuc_danh') e)
       = (select coalesce(jsonb_agg(to_jsonb(id) order by thu_tu, ten), '[]') from public.chuc_danh), p_nhan || ': chuc_danh lệch';
  assert (select coalesce(jsonb_agg(e order by e ->> 'id', e ->> 'cong_ty_id'), '[]') from jsonb_array_elements(cay -> 'nguoi') e)
       = (select coalesce(jsonb_agg(to_jsonb(x) order by x.id::text, x.cong_ty_id::text), '[]')
          from (select id, ho_ten, cong_ty_id, phong_ban_id, khu_vuc_id, chuc_danh_id, vai_tro, quan_ly_id from public.v_nhan_vien where con_lam = true and trang_thai <> 'nghi_viec') x),
    p_nhan || ': nguoi lệch';
  assert (select coalesce(jsonb_agg(e order by e ->> 'nhan_vien_id'), '[]') from jsonb_array_elements(cay -> 'quan_tri_hst') e)
       = (select coalesce(jsonb_agg(jsonb_build_object('he_sinh_thai_id', q.he_sinh_thai_id, 'nhan_vien_id', q.nhan_vien_id,
                                                        'ho_ten', (select nv.ho_ten from public.nhan_vien nv where nv.id = q.nhan_vien_id)) order by q.nhan_vien_id::text), '[]')
          from public.quan_tri_he_sinh_thai q), p_nhan || ': quan_tri_hst lệch';
end $$;
-- id của một bảng danh mục theo thứ tự tên, đọc thẳng dưới vai người gọi
create function pg_temp.ds_id(p_bang text) returns table (id uuid) language plpgsql as $$
begin return query execute format('select id from public.%I order by ten', p_bang); end $$;
grant execute on function pg_temp.khop(text), pg_temp.ds_id(text), pg_temp.loi(text) to authenticated;

-- ── (2) quản trị HST A: số tuyệt đối ──
select pg_temp.la('00000000-0000-0000-0000-000000626001');
do $$ declare tk jsonb; cay jsonb; begin
  tk := public.thong_ke_nhan_vien('10000000-0000-0000-0000-000000626c01', '2026-01-01');
  assert tk = '{"chinh_thuc": 3, "thu_viec": 1, "nghi_viec": 2, "chua_tai_khoan": 1, "bi_khoa": 1, "nghi_nam_nay": 1}'::jsonb, 'QT thống kê C1: ' || tk::text;
  assert public.thong_ke_nhan_vien('10000000-0000-0000-0000-000000626c01', '2027-01-01') ->> 'nghi_nam_nay' = '0', 'p_dau_nam phải lọc ngày nghỉ';
  cay := public.cay_to_chuc(5001);
  assert (select jsonb_agg(e ->> 'ten') from jsonb_array_elements(cay -> 'he_sinh_thai') e) = '["H626"]', 'QT chỉ thấy HST của mình: ' || (cay -> 'he_sinh_thai')::text;
  assert (select jsonb_agg(e ->> 'ten') from jsonb_array_elements(cay -> 'cong_ty') e where e ->> 'ma' like 'c_-626') = '["Hai 626", "Một 626"]', 'công ty xếp theo tên: ' || (cay -> 'cong_ty')::text;
  assert (select jsonb_agg(e ->> 'ten') from jsonb_array_elements(cay -> 'phong_ban') e) = '["P1 626", "P2 626"]', 'phòng ban xếp theo tên';
  assert (select jsonb_agg(e ->> 'ten') from jsonb_array_elements(cay -> 'chuc_danh') e) = '["B 626", "A 626"]', 'chức danh xếp theo thứ tự rồi tên';
  assert jsonb_array_length(cay -> 'nguoi') = 5, 'QT thấy 5 người đang làm (1–4 ở C1, 8 ở C2), không tính người đã nghỉ: ' || jsonb_array_length(cay -> 'nguoi');
  assert cay -> 'quan_tri_hst' = '[{"he_sinh_thai_id": "30000000-0000-0000-0000-000000626a01", "nhan_vien_id": "20000000-0000-0000-0000-000000626001", "ho_ten": "NV 626-1"}]'::jsonb, 'quản lý HST: ' || (cay -> 'quan_tri_hst')::text;
  -- đủ cột như route cũ trả
  assert (select array_agg(k order by k) from jsonb_object_keys(cay -> 'cong_ty' -> 0) k)
       = array['ai_bat', 'ai_han_muc_thang', 'dang_hoat_dong', 'dia_chi', 'email', 'he_sinh_thai_id', 'id', 'ma', 'ma_so_thue', 'so_dien_thoai', 'ten', 'ty_le_tnld', 'vung_luong'], 'cột công ty';
  assert (select array_agg(k order by k) from jsonb_object_keys(cay -> 'nguoi' -> 0) k)
       = array['chuc_danh_id', 'cong_ty_id', 'ho_ten', 'id', 'khu_vuc_id', 'phong_ban_id', 'quan_ly_id', 'vai_tro'], 'cột người';
  assert jsonb_array_length(public.cay_to_chuc(2) -> 'nguoi') = 2, 'p_tran_nguoi phải cắt số người';
  perform pg_temp.khop('QT');
end $$;

-- ── (3) nhân viên thường của C1 ──
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000626002');
do $$ begin
  perform pg_temp.khop('NV2');
  assert not exists (select 1 from jsonb_array_elements(public.cay_to_chuc(5001) -> 'cong_ty') e where e ->> 'ma' = 'c3-626'), 'NV2 không thấy công ty HST khác';
end $$;

-- ── (4) chéo HST: người 6 (HST B) không đếm được C1 / C2, không thấy gì của HST A ──
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000626006');
do $$ declare cay jsonb; ct uuid; begin
  foreach ct in array array['10000000-0000-0000-0000-000000626c01', '10000000-0000-0000-0000-000000626c02']::uuid[] loop
    assert public.thong_ke_nhan_vien(ct, '2026-01-01') = '{"chinh_thuc": 0, "thu_viec": 0, "nghi_viec": 0, "chua_tai_khoan": 0, "bi_khoa": 0, "nghi_nam_nay": 0}'::jsonb,
      'người HST khác đếm được công ty ' || ct || ': ' || public.thong_ke_nhan_vien(ct, '2026-01-01')::text;
  end loop;
  assert public.thong_ke_nhan_vien('10000000-0000-0000-0000-000000626c03', '2026-01-01') ->> 'chinh_thuc' = '1', 'người 6 đếm được chính mình ở C3';
  cay := public.cay_to_chuc(5001);
  assert (select jsonb_agg(e ->> 'ma') from jsonb_array_elements(cay -> 'cong_ty') e where e ->> 'ma' like 'c_-626') = '["c3-626"]', 'người 6 chỉ thấy C3: ' || (cay -> 'cong_ty')::text;
  assert (select jsonb_agg(e ->> 'ten') from jsonb_array_elements(cay -> 'he_sinh_thai') e) = '["H626B"]', 'người 6 chỉ thấy HST B';
  assert cay -> 'phong_ban' = '[]' and cay -> 'chuc_danh' = '[]' and cay -> 'khu_vuc' = '[]', 'người 6 không thấy danh mục của C1';
  assert (select jsonb_agg(e ->> 'id') from jsonb_array_elements(cay -> 'nguoi') e) = '["20000000-0000-0000-0000-000000626006"]', 'người 6 chỉ thấy mình: ' || (cay -> 'nguoi')::text;
  assert cay -> 'quan_tri_hst' = '[]', 'người 6 không thấy quản lý HST A';
  perform pg_temp.khop('NV6');
end $$;

-- ── (4) tài khoản bị khoá: không thấy gì ──
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000626004');
do $$ declare cay jsonb := public.cay_to_chuc(5001); begin
  assert public.thong_ke_nhan_vien('10000000-0000-0000-0000-000000626c01', '2026-01-01') ->> 'chinh_thuc' = '0', 'tài khoản bị khoá không đếm được';
  assert cay -> 'cong_ty' = '[]' and cay -> 'nguoi' = '[]' and cay -> 'quan_tri_hst' = '[]', 'tài khoản bị khoá không thấy cây: ' || cay::text;
  perform pg_temp.khop('NV4 khoá');
end $$;

-- ── anon không gọi được ──
reset role;
set local role anon;
do $$ begin
  assert pg_temp.loi($q$select public.cay_to_chuc(10)$q$) ~ 'permission denied', 'anon gọi được cay_to_chuc';
  assert pg_temp.loi($q$select public.thong_ke_nhan_vien('10000000-0000-0000-0000-000000626c01', '2026-01-01')$q$) ~ 'permission denied', 'anon gọi được thong_ke_nhan_vien';
end $$;
reset role;

rollback;
