-- Kiểm 003: v_nhan_vien tôn trọng RLS + không trùng người đã chuyển phòng ban; quyen_cua_toi đúng công ty. ROLLBACK.
begin;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000f1','f1@test.local'),('00000000-0000-0000-0000-0000000000f2','f2@test.local');
insert into he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000000f1','HF','HF');
insert into cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-0000000000f1','30000000-0000-0000-0000-0000000000f1','A','A'),('10000000-0000-0000-0000-0000000000f2','30000000-0000-0000-0000-0000000000f1','B','B');
insert into phong_ban (id, cong_ty_id, ten) values ('50000000-0000-0000-0000-0000000000f1','10000000-0000-0000-0000-0000000000f1','KD'),('50000000-0000-0000-0000-0000000000f2','10000000-0000-0000-0000-0000000000f1','TK');
insert into nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values ('20000000-0000-0000-0000-0000000000f1','30000000-0000-0000-0000-0000000000f1','00000000-0000-0000-0000-0000000000f1','QT A'),('20000000-0000-0000-0000-0000000000f2','30000000-0000-0000-0000-0000000000f1','00000000-0000-0000-0000-0000000000f2','NV B');
insert into thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay, den_ngay) values
 ('20000000-0000-0000-0000-0000000000f1','10000000-0000-0000-0000-0000000000f1','50000000-0000-0000-0000-0000000000f1','quan_tri','2024-01-01','2024-12-31'),
 ('20000000-0000-0000-0000-0000000000f1','10000000-0000-0000-0000-0000000000f1','50000000-0000-0000-0000-0000000000f2','quan_tri','2025-01-01',null),
 ('20000000-0000-0000-0000-0000000000f2','10000000-0000-0000-0000-0000000000f2',null,'nhan_vien','2025-01-01',null);
select set_config('request.jwt.claims','{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}',true), set_config('role','authenticated',true);
do $$ begin
  assert (select count(*) from v_nhan_vien) = 1, 'QT A thấy đúng 1 dòng (không trùng, không thấy công ty B)';
  assert (select phong_ban from v_nhan_vien) = 'TK', 'lấy dòng thành viên mới nhất';
  assert (select count(*) from quyen_cua_toi()) = (select count(*) from quyen), 'quản trị có đủ mọi quyền ở công ty A';
  assert not exists (select 1 from quyen_cua_toi() where cong_ty_id = '10000000-0000-0000-0000-0000000000f2'), 'không có quyền ở công ty B';
end $$;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
