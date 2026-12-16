-- Kiểm 024: công tắc + hạn mức AI theo công ty, sổ sử dụng chỉ ghi qua hàm, ai thấy sổ nào. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- QT = Quản lý công ty A · N1, N2 = nhân viên A · NB = nhân viên công ty B (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000240' || x)::uuid, 'u24' || x || '@t.local'
from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000024a01', 'h-024', 'H24'), ('30000000-0000-0000-0000-000000024b01', 'h-024b', 'H24B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000024a01', '30000000-0000-0000-0000-000000024a01', 'A24', 'A24'),
  ('10000000-0000-0000-0000-000000024b01', '30000000-0000-0000-0000-000000024b01', 'B24', 'B24');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000024001', '30000000-0000-0000-0000-000000024a01', '00000000-0000-0000-0000-000000024001', '24-QT', '2024-01-01'),
  ('20000000-0000-0000-0000-000000024002', '30000000-0000-0000-0000-000000024a01', '00000000-0000-0000-0000-000000024002', '24-N1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000024003', '30000000-0000-0000-0000-000000024a01', '00000000-0000-0000-0000-000000024003', '24-N2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000024004', '30000000-0000-0000-0000-000000024b01', '00000000-0000-0000-0000-000000024004', '24-NB', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000024001', '10000000-0000-0000-0000-000000024a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000024002', '10000000-0000-0000-0000-000000024a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000024003', '10000000-0000-0000-0000-000000024a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000024004', '10000000-0000-0000-0000-000000024b01', 'nhan_vien', '2024-01-01');

select pg_temp.la('00000000-0000-0000-0000-000000024002');
do $$ declare b jsonb; begin
  b := public.ai_bat_dau('10000000-0000-0000-0000-000000024a01');
  assert b ->> 'ho_ten' = '24-N1' and b ->> 'vai_tro' = 'Nhân viên' and (b ->> 'con_lai')::bigint = 2000000, 'bối cảnh + hạn mức mặc định';
  begin perform public.ai_bat_dau('10000000-0000-0000-0000-000000024b01');
    raise exception 'LỖI: dùng AI của công ty khác'; exception when insufficient_privilege then null; end;
end $$;
-- 583: ghi sổ chỉ bằng khoá service (ở đây chạy bằng chủ DB); nhan_vien_id do backend truyền từ ai_bat_dau
reset role;
select public.ai_ghi_su_dung('10000000-0000-0000-0000-000000024a01', '20000000-0000-0000-0000-000000024002', 'claude-opus-5-5', 1200, 300, 5000, 0, array['tim_nhan_vien'], 'Ai đang nghỉ tuần này?');
select public.ai_ghi_su_dung('10000000-0000-0000-0000-000000024a01', '20000000-0000-0000-0000-000000024002', 'claude-opus-5-5', -50, 10, 0, 0, '{}', 'thử số âm');
select pg_temp.la('00000000-0000-0000-0000-000000024002');
do $$ begin
  begin insert into public.ai_su_dung (he_sinh_thai_id, cong_ty_id, nhan_vien_id, mo_hinh) values
      ('30000000-0000-0000-0000-000000024a01', '10000000-0000-0000-0000-000000024a01', '20000000-0000-0000-0000-000000024003', 'x');
    raise exception 'LỖI: ghi thẳng sổ AI'; exception when insufficient_privilege then null; end;
  assert (select count(*) from public.ai_su_dung) = 2, 'N1 thấy 2 lượt của mình';
  assert (select min(token_vao) from public.ai_su_dung) = 0, 'số âm bị chặn về 0';
end $$;

reset role;
select public.ai_ghi_su_dung('10000000-0000-0000-0000-000000024a01', '20000000-0000-0000-0000-000000024003', 'claude-opus-5-5', 100, 100, 0, 0, '{}', 'câu của N2');
select pg_temp.la('00000000-0000-0000-0000-000000024003');
do $$ begin
  assert (select count(*) from public.ai_su_dung) = 1, 'N2 chỉ thấy lượt của mình';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000024001');
do $$ begin
  assert (select count(*) from public.ai_su_dung where cong_ty_id = '10000000-0000-0000-0000-000000024a01') = 3, 'Quản lý công ty thấy cả công ty';
  assert (select nhan_vien_id from public.ai_su_dung where cau_hoi = 'Ai đang nghỉ tuần này?') = '20000000-0000-0000-0000-000000024002', 'ghi đúng người gọi';
end $$;
reset role;

-- hạn mức: 1200+300+5000/10 + 0+10 + 100+100 = 2210 → đặt hạn mức 2210 là hết; tắt AI thì báo
update public.cong_ty set ai_han_muc_thang = 2210 where id = '10000000-0000-0000-0000-000000024a01';
select pg_temp.la('00000000-0000-0000-0000-000000024002');
do $$ begin
  begin perform public.ai_bat_dau('10000000-0000-0000-0000-000000024a01');
    raise exception 'LỖI: vượt hạn mức vẫn dùng'; exception when insufficient_privilege then if sqlerrm not like '%hạn mức%' then raise; end if; end;
end $$;
reset role;
update public.cong_ty set ai_han_muc_thang = 2000000, ai_bat = false where id = '10000000-0000-0000-0000-000000024a01';
select pg_temp.la('00000000-0000-0000-0000-000000024002');
do $$ begin
  begin perform public.ai_bat_dau('10000000-0000-0000-0000-000000024a01');
    raise exception 'LỖI: tắt AI vẫn dùng'; exception when insufficient_privilege then if sqlerrm not like '%chưa bật%' then raise; end if; end;
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
