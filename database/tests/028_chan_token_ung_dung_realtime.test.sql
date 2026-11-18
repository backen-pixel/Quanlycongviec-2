-- Kiểm 028: phiên web vào được kênh của mình; cùng người đó nhưng token OAuth (client_id) bị từ chối mọi kênh. ROLLBACK.
begin;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000028001', 'u28@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000028a01', 'h-028', 'H28');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000028a01', '30000000-0000-0000-0000-000000028a01', 'A28', 'A28');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000028001', '30000000-0000-0000-0000-000000028a01', '00000000-0000-0000-0000-000000028001', 'NV28', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000028001', '10000000-0000-0000-0000-000000028a01', 'nhan_vien', '2024-01-01');

-- phiên web
select set_config('request.jwt.claims', '{"sub": "00000000-0000-0000-0000-000000028001", "role": "authenticated"}', true),
       set_config('role', 'authenticated', true);
do $$ begin
  assert public.duoc_vao_kenh('nv:20000000-0000-0000-0000-000000028001'), 'web vào kênh nv của mình';
  assert public.duoc_vao_kenh('hst:30000000-0000-0000-0000-000000028a01'), 'web vào kênh hst của mình';
end $$;

-- cùng người, token OAuth
select set_config('request.jwt.claims', '{"sub": "00000000-0000-0000-0000-000000028001", "role": "authenticated", "client_id": "c0ffee00-0000-0000-0000-000000000001"}', true);
do $$ begin
  assert not public.duoc_vao_kenh('nv:20000000-0000-0000-0000-000000028001'), 'OAuth không nghe kênh nv (tin nhắn)';
  assert not public.duoc_vao_kenh('hst:30000000-0000-0000-0000-000000028a01'), 'OAuth không vào kênh hst';
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
