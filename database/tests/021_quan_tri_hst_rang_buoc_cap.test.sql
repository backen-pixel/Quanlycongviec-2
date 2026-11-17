-- Kiểm 021: thêm / bỏ quản lý HST; vai trò cấp quản lý phải có phòng ban / khu vực. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000021a01', 'qt21@t.local'), ('00000000-0000-0000-0000-000000021a02', 'nv21@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000021a01', 'h-021', 'H21');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000021a01', '30000000-0000-0000-0000-000000021a01', 'A21', 'A21');
insert into public.phong_ban (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000021a01', '10000000-0000-0000-0000-000000021a01', 'KD');
insert into public.khu_vuc (id, cong_ty_id, ten) values ('50000000-0000-0000-0000-000000021a01', '10000000-0000-0000-0000-000000021a01', 'HCM');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000021a01', '30000000-0000-0000-0000-000000021a01', '00000000-0000-0000-0000-000000021a01', '21-QT', '2024-01-01'),
  ('20000000-0000-0000-0000-000000021a02', '30000000-0000-0000-0000-000000021a01', '00000000-0000-0000-0000-000000021a02', '21-NV', '2024-01-01'),
  ('20000000-0000-0000-0000-000000021a03', '30000000-0000-0000-0000-000000021a01', null, '21-Nghi', '2020-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000021a01', '10000000-0000-0000-0000-000000021a01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000021a02', '10000000-0000-0000-0000-000000021a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000021a03', '10000000-0000-0000-0000-000000021a01', 'nhan_vien', '2020-01-01', '2021-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000021a01', '20000000-0000-0000-0000-000000021a01');

-- ── Ràng buộc vai trò ↔ vị trí ──
do $$ begin
  begin
    insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
      ('20000000-0000-0000-0000-000000021a02', '10000000-0000-0000-0000-000000021a01', 'quan_ly_phong_ban', '2025-01-01');
    raise exception 'LỖI: QL phòng ban không phòng ban';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin
    insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, phong_ban_id, tu_ngay) values
      ('20000000-0000-0000-0000-000000021a02', '10000000-0000-0000-0000-000000021a01', 'quan_ly_khu_vuc', '40000000-0000-0000-0000-000000021a01', '2025-01-01');
    raise exception 'LỖI: QL khu vực không khu vực';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, phong_ban_id, khu_vuc_id, tu_ngay) values
    ('20000000-0000-0000-0000-000000021a02', '10000000-0000-0000-0000-000000021a01', 'quan_ly_khu_vuc',
     '40000000-0000-0000-0000-000000021a01', '50000000-0000-0000-0000-000000021a01', '2026-01-01');
end $$;

-- ── Quản lý HST ──
select pg_temp.la('00000000-0000-0000-0000-000000021a02');
do $$ begin
  begin perform public.them_quan_tri_hst('30000000-0000-0000-0000-000000021a01', '20000000-0000-0000-0000-000000021a02');
    raise exception 'LỖI: nhân viên tự thành quản lý HST'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000021a01');
do $$ begin
  begin perform public.them_quan_tri_hst('30000000-0000-0000-0000-000000021a01', '20000000-0000-0000-0000-000000021a03');
    raise exception 'LỖI: thêm người đã nghỉ'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.bo_quan_tri_hst('30000000-0000-0000-0000-000000021a01', '20000000-0000-0000-0000-000000021a01');
    raise exception 'LỖI: bỏ quản lý cuối cùng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.them_quan_tri_hst('30000000-0000-0000-0000-000000021a01', '20000000-0000-0000-0000-000000021a02');
  assert (select count(*) from public.quan_tri_he_sinh_thai where he_sinh_thai_id = '30000000-0000-0000-0000-000000021a01') = 2, 'thêm được';
  perform public.bo_quan_tri_hst('30000000-0000-0000-0000-000000021a01', '20000000-0000-0000-0000-000000021a01');
end $$;
reset role;
do $$ begin
  assert (select array_agg(nhan_vien_id) from public.quan_tri_he_sinh_thai where he_sinh_thai_id = '30000000-0000-0000-0000-000000021a01')
         = array['20000000-0000-0000-0000-000000021a02'::uuid], 'tự bỏ mình khi còn người khác';
  assert (select count(*) from public.nhat_ky where bang = 'quan_tri_he_sinh_thai' and he_sinh_thai_id = '30000000-0000-0000-0000-000000021a01'
          and hanh_dong in ('INSERT', 'DELETE') and nguoi is not null) = 2, 'thêm / bỏ có nhật ký';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
