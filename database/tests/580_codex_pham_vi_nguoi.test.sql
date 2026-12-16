-- PR #26 Codex v1 (CHẶN 2): ket_noi_lua_chon không được trả người ngoài phạm vi nhan_vien.xem của người gọi ở công ty đích. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.ten_nguoi(r jsonb) returns text[] language sql as $$
  select coalesce(array_agg(x ->> 'ho_ten' order by x ->> 'ho_ten'), '{}') from jsonb_array_elements(r -> 'nguoi') x
$$;

-- 01 M: quản trị Marketing chung + nhân viên B (phòng P1, quyền riêng nhan_vien.xem đổi theo từng ca) · 02 cùng phòng P1 · 03 phòng P2 · 04 không phòng
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000054a01', 'u54a1@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000054a01', 'h-352c', 'H52C');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000054c02', '30000000-0000-0000-0000-000000054a01', 'B54', 'B54');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000054c02', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000054a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('50000000-0000-0000-0000-000000054b01', '10000000-0000-0000-0000-000000054c02', 'P1'),
  ('50000000-0000-0000-0000-000000054b02', '10000000-0000-0000-0000-000000054c02', 'P2');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000054a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000054a01',
       case when n = 1 then '00000000-0000-0000-0000-000000054a01'::uuid end, '54-' || lpad(n::text, 2, '0'), '2024-01-01'
from generate_series(1, 4) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay)
select '20000000-0000-0000-0000-000000054a01', id, null, 'quan_tri', '2024-01-01' from public.cong_ty
where he_sinh_thai_id = '30000000-0000-0000-0000-000000054a01' and loai = 'chung';
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02', '50000000-0000-0000-0000-000000054b01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000054a02', '10000000-0000-0000-0000-000000054c02', '50000000-0000-0000-0000-000000054b01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000054a03', '10000000-0000-0000-0000-000000054c02', '50000000-0000-0000-0000-000000054b02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000054a04', '10000000-0000-0000-0000-000000054c02', null, 'nhan_vien', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
select '70000000-0000-0000-0000-000000054a01', '30000000-0000-0000-0000-000000054a01', c.id, 'facebook', '545401', 'Trang M54',
       (select id from public.module where he_sinh_thai_id = c.he_sinh_thai_id and ma = 'marketing')
from public.cong_ty c where c.he_sinh_thai_id = '30000000-0000-0000-0000-000000054a01' and c.loai = 'chung';
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000054a01', 'v1:token-ma-hoa');

-- phạm vi phong_ban: chỉ người cùng phòng P1 (và chính M)
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
values ('30000000-0000-0000-0000-000000054a01', '20000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02', 'nhan_vien.xem', 'phong_ban');
select pg_temp.la('00000000-0000-0000-0000-000000054a01');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02');
  assert pg_temp.ten_nguoi(r) = array['54-01', '54-02'], 'CHẶN 2: phạm vi phong_ban chỉ thấy người cùng phòng P1: ' || pg_temp.ten_nguoi(r)::text;
end $$;
reset role;

-- phạm vi ca_nhan: chỉ chính M
update public.quyen_rieng set pham_vi = 'ca_nhan' where nhan_vien_id = '20000000-0000-0000-0000-000000054a01';
select pg_temp.la('00000000-0000-0000-0000-000000054a01');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02');
  assert pg_temp.ten_nguoi(r) = array['54-01'], 'CHẶN 2: phạm vi ca_nhan chỉ thấy chính mình: ' || pg_temp.ten_nguoi(r)::text;
end $$;
reset role;

-- đối chứng cong_ty: thấy cả bốn người
update public.quyen_rieng set pham_vi = 'cong_ty' where nhan_vien_id = '20000000-0000-0000-0000-000000054a01';
select pg_temp.la('00000000-0000-0000-0000-000000054a01');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02');
  assert pg_temp.ten_nguoi(r) = array['54-01', '54-02', '54-03', '54-04'], 'cong_ty: thấy cả công ty: ' || pg_temp.ten_nguoi(r)::text;
end $$;
reset role;

-- ── dat_so_huu_ket_noi: người được gán phải trong phạm vi nhan_vien.xem ở công ty đích (phong_ban) ──
update public.quyen_rieng set pham_vi = 'phong_ban' where nhan_vien_id = '20000000-0000-0000-0000-000000054a01';
select pg_temp.la('00000000-0000-0000-0000-000000054a01');
do $$ begin
  begin
    perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02', '20000000-0000-0000-0000-000000054a03', null);
    assert false, 'gán người phòng khác (P2) phải bị từ chối';
  exception when insufficient_privilege then
    assert sqlerrm like '%ngoài phạm vi%', 'từ chối sai lý do: ' || sqlerrm;
  end;
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02', '20000000-0000-0000-0000-000000054a02', null);
end $$;
reset role;
do $$ begin
  assert (select phu_trach_id from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000054a01') = '20000000-0000-0000-0000-000000054a02', 'gán người cùng phòng được';
end $$;
-- quản trị HST gán được người bất kỳ
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000054a05', 'u54a5@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000054a05', '30000000-0000-0000-0000-000000054a01', '00000000-0000-0000-0000-000000054a05', '54-05', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000054a01', '20000000-0000-0000-0000-000000054a05');
select pg_temp.la('00000000-0000-0000-0000-000000054a05');
select public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000054a01', '10000000-0000-0000-0000-000000054c02', '20000000-0000-0000-0000-000000054a03', null);
reset role;
do $$ begin
  assert (select phu_trach_id from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000054a01') = '20000000-0000-0000-0000-000000054a03', 'quản trị HST gán được người phòng khác';
end $$;
rollback;
