-- Kiểm 588 (T-454 K3): "toàn quyền, quyền riêng không áp" là cột vai_tro.toan_quyen, không còn so chuỗi 'quan_tri'. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000600' || x)::uuid, 'u60' || x || '@t.local'
from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000060a01', 'h-360', 'H60');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000060a01', '30000000-0000-0000-0000-000000060a01', 'A60', 'A60');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000600' || x)::uuid, '30000000-0000-0000-0000-000000060a01', ('00000000-0000-0000-0000-0000000600' || x)::uuid, '60-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000060001', '10000000-0000-0000-0000-000000060a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000060002', '10000000-0000-0000-0000-000000060a01', 'nhan_su', '2024-01-01');
-- quyền riêng BỚT: quan_tri mất crm.xem, nhan_su mất nhan_vien.xem (nhan_su có quyền này theo vai trò) (ghi trực tiếp, bỏ qua kiểm của dat_quyen_rieng)
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi) values
  ('30000000-0000-0000-0000-000000060a01', '20000000-0000-0000-0000-000000060001', '10000000-0000-0000-0000-000000060a01', 'crm.xem', null),
  ('30000000-0000-0000-0000-000000060a01', '20000000-0000-0000-0000-000000060002', '10000000-0000-0000-0000-000000060a01', 'nhan_vien.xem', null);

-- mặc định: chỉ quan_tri toàn quyền, ở cả bản mẫu lẫn bản của HST (kể cả HST vừa tạo)
do $$ begin
  assert (select array_agg(ma order by ma) from public.vai_tro_mau where toan_quyen) = array['quan_tri'], 'mẫu: chỉ quan_tri toàn quyền';
  assert (select array_agg(ma order by ma) from public.vai_tro where toan_quyen and he_sinh_thai_id = '30000000-0000-0000-0000-000000060a01') = array['quan_tri'],
    'HST mới: chỉ quan_tri toàn quyền';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000060001');
do $$ begin
  assert public.co_quyen('10000000-0000-0000-0000-000000060a01', 'crm.xem'), 'quan_tri: quyền riêng bớt không áp (như 022)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000060002');
do $$ begin
  assert not public.co_quyen('10000000-0000-0000-0000-000000060a01', 'nhan_vien.xem'), 'nhan_su: quyền riêng bớt có áp';
end $$;
reset role;

-- đổi dữ liệu, không đổi chuỗi: tắt cờ ở quan_tri → quyền riêng bắt đầu áp; bật cờ ở nhan_su → hết áp
update public.vai_tro set toan_quyen = false where ma = 'quan_tri' and he_sinh_thai_id = '30000000-0000-0000-0000-000000060a01';
update public.vai_tro set toan_quyen = true where ma = 'nhan_su' and he_sinh_thai_id = '30000000-0000-0000-0000-000000060a01';
select pg_temp.la('00000000-0000-0000-0000-000000060001');
do $$ begin
  assert not public.co_quyen('10000000-0000-0000-0000-000000060a01', 'crm.xem'), 'cờ tắt: quyền riêng áp cho quan_tri';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000060002');
do $$ begin
  assert public.co_quyen('10000000-0000-0000-0000-000000060a01', 'nhan_vien.xem'), 'cờ bật: quyền riêng không áp cho nhan_su';
end $$;
reset role;

-- người dùng không sửa được cờ (chỉ đọc)
select pg_temp.la('00000000-0000-0000-0000-000000060002');
do $$ begin
  begin update public.vai_tro set toan_quyen = true; raise exception 'LỖI: client sửa được toan_quyen';
  exception when insufficient_privilege then null; end;
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
