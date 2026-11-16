-- Kiểm 013: đồng nghiệp thấy tên + ngày vắng, không thấy loại / lý do; người ngoài công ty bị chặn. Chạy rồi ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000013a01', 'nv13a@t.local'), ('00000000-0000-0000-0000-000000013a02', 'nv13b@t.local'),
  ('00000000-0000-0000-0000-000000013a03', 'nv13c@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000013a01', 'h-013', 'H13');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000013a01', '30000000-0000-0000-0000-000000013a01', 'A13', 'A13'),
  ('10000000-0000-0000-0000-000000013a02', '30000000-0000-0000-0000-000000013a01', 'B13', 'B13');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000013a01', '30000000-0000-0000-0000-000000013a01', '00000000-0000-0000-0000-000000013a01', '13-NV1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000013a02', '30000000-0000-0000-0000-000000013a01', '00000000-0000-0000-0000-000000013a02', '13-NV2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000013a03', '30000000-0000-0000-0000-000000013a01', '00000000-0000-0000-0000-000000013a03', '13-NV3', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000013a01', '10000000-0000-0000-0000-000000013a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000013a02', '10000000-0000-0000-0000-000000013a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000013a03', '10000000-0000-0000-0000-000000013a02', 'nhan_vien', '2024-01-01');
insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, ly_do, trang_thai) values
  ('20000000-0000-0000-0000-000000013a01', '10000000-0000-0000-0000-000000013a01', 'om_dau', '2026-12-07', '2026-12-08', 2, 'Khám thai', 'da_duyet'),
  ('20000000-0000-0000-0000-000000013a01', '10000000-0000-0000-0000-000000013a01', 'phep_nam', '2026-12-14', '2026-12-14', 1, null, 'cho_duyet'),
  ('20000000-0000-0000-0000-000000013a02', '10000000-0000-0000-0000-000000013a01', 'phep_nam', '2026-12-09', '2026-12-09', 1, null, 'da_duyet');

-- NV2 xem lịch vắng tháng 12
select pg_temp.la('00000000-0000-0000-0000-000000013a02');
do $$ declare r record; begin
  assert (select count(*) from public.lich_vang('10000000-0000-0000-0000-000000013a01', '2026-11-30', '2027-01-10')) = 1,
    'chỉ thấy 1 đơn đã duyệt của đồng nghiệp (không thấy đơn chờ, không lặp đơn của mình)';
  select * into r from public.lich_vang('10000000-0000-0000-0000-000000013a01', '2026-11-30', '2027-01-10');
  assert r.ho_ten = '13-NV1' and r.tu_ngay = '2026-12-07' and r.den_ngay = '2026-12-08', 'tên + ngày vắng';
  assert not (to_jsonb(r) ?| array['loai', 'ly_do', 'trang_thai', 'so_ngay']), 'không lộ loại nghỉ / lý do';
  assert (select count(*) from public.don_nghi where nhan_vien_id = '20000000-0000-0000-0000-000000013a01') = 0, 'bảng đơn vẫn bị RLS chặn';
  begin perform public.lich_vang('10000000-0000-0000-0000-000000013a01', '2026-01-01', '2026-12-31');
    raise exception 'LỖI: nhận khoảng 1 năm'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;

-- NV3 thuộc công ty khác cùng hệ sinh thái
select pg_temp.la('00000000-0000-0000-0000-000000013a03');
do $$ begin
  begin perform public.lich_vang('10000000-0000-0000-0000-000000013a01', '2026-12-01', '2026-12-31');
    raise exception 'LỖI: người ngoài công ty xem được'; exception when insufficient_privilege then null; end;
  raise notice 'TAT CA KIEM DAT';
end $$;
reset role;
rollback;
