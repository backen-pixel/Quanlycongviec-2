-- Kiểm 583 (DEF-3/AI-2, AI-3, COV-1): ai_ghi_su_dung chỉ service_role, trần mỗi lượt; dat_ai_cong_ty đòi to_chuc.sua. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- 01 QT quản trị A · 02 NV nhân viên A · 03 QB quản trị B (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-00000005500' || x)::uuid, 'u55' || x || '@t.local' from unnest(array['1','2','3']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000055a01', 'h-355', 'H55'), ('30000000-0000-0000-0000-000000055b01', 'h-355b', 'H55B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000055a01', '30000000-0000-0000-0000-000000055a01', 'A55', 'A55'),
  ('10000000-0000-0000-0000-000000055b01', '30000000-0000-0000-0000-000000055b01', 'B55', 'B55');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000055001', '30000000-0000-0000-0000-000000055a01', '00000000-0000-0000-0000-000000055001', '55-QT', '2024-01-01'),
  ('20000000-0000-0000-0000-000000055002', '30000000-0000-0000-0000-000000055a01', '00000000-0000-0000-0000-000000055002', '55-NV', '2024-01-01'),
  ('20000000-0000-0000-0000-000000055003', '30000000-0000-0000-0000-000000055b01', '00000000-0000-0000-0000-000000055003', '55-QB', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000055001', '10000000-0000-0000-0000-000000055a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000055002', '10000000-0000-0000-0000-000000055a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000055003', '10000000-0000-0000-0000-000000055b01', 'quan_tri', '2024-01-01');

-- ═════════ DEF-3 / AI-2: ghi sổ ═════════
do $$ declare r record; begin
  assert not has_function_privilege('authenticated', 'public.ai_ghi_su_dung(uuid, uuid, text, integer, integer, integer, integer, text[], text, text)', 'execute'),
    'DEF-3: authenticated còn gọi được ai_ghi_su_dung';
  assert not has_function_privilege('anon', 'public.ai_ghi_su_dung(uuid, uuid, text, integer, integer, integer, integer, text[], text, text)', 'execute'), 'DEF-3: anon';
  assert has_function_privilege('service_role', 'public.ai_ghi_su_dung(uuid, uuid, text, integer, integer, integer, integer, text[], text, text)', 'execute'), 'service_role mất ai_ghi_su_dung';
  -- không còn bản cũ 9 tham số (bản cũ mở cho authenticated)
  assert not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'ai_ghi_su_dung' and p.pronargs = 9), 'bản cũ ai_ghi_su_dung còn';
  assert has_function_privilege('authenticated', 'public.dat_ai_cong_ty(uuid, boolean, integer)', 'execute'), 'authenticated phải gọi được dat_ai_cong_ty';
  assert not has_function_privilege('anon', 'public.dat_ai_cong_ty(uuid, boolean, integer)', 'execute'), 'anon gọi được dat_ai_cong_ty';
end $$;

-- nhân viên A gọi thẳng để đốt hạn mức → bị từ chối ở mức EXECUTE
select pg_temp.la('00000000-0000-0000-0000-000000055002');
do $$ begin
  begin perform public.ai_ghi_su_dung('10000000-0000-0000-0000-000000055a01', '20000000-0000-0000-0000-000000055002', 'x', 999999, 99999, 0, 0, '{}', 'đốt');
    raise exception 'LỖI: nhân viên ghi được sổ AI'; exception when insufficient_privilege then
      if sqlerrm not like 'permission denied for function%' then raise; end if; end;
end $$;
reset role;
do $$ begin assert (select count(*) from public.ai_su_dung where cong_ty_id = '10000000-0000-0000-0000-000000055a01') = 0, 'sổ AI không được có dòng'; end $$;

-- service_role ghi được; trần mỗi lượt; người ngoài HST bị chặn
set role service_role;
do $$ begin
  perform public.ai_ghi_su_dung('10000000-0000-0000-0000-000000055a01', '20000000-0000-0000-0000-000000055002', 'claude-opus-5-5', 1000000, 100000, 0, 0, array['tim_nhan_vien'], 'câu thật');
  begin perform public.ai_ghi_su_dung('10000000-0000-0000-0000-000000055a01', '20000000-0000-0000-0000-000000055002', 'x', 1000001, 0, 0, 0, '{}', 'vượt vào');
    raise exception 'LỖI: vượt trần vào'; exception when numeric_value_out_of_range then null; end;
  begin perform public.ai_ghi_su_dung('10000000-0000-0000-0000-000000055a01', '20000000-0000-0000-0000-000000055002', 'x', 0, 100001, 0, 0, '{}', 'vượt ra');
    raise exception 'LỖI: vượt trần ra'; exception when numeric_value_out_of_range then null; end;
  begin perform public.ai_ghi_su_dung('10000000-0000-0000-0000-000000055a01', '20000000-0000-0000-0000-000000055003', 'x', 1, 1, 0, 0, '{}', 'người HST khác');
    raise exception 'LỖI: ghi cho người ngoài HST'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ai_su_dung where cong_ty_id = '10000000-0000-0000-0000-000000055a01') = 1, 'chỉ 1 lượt hợp lệ được ghi';
  assert (select nhan_vien_id from public.ai_su_dung where cau_hoi = 'câu thật') = '20000000-0000-0000-0000-000000055002', 'ghi đúng người được truyền';
end $$;

-- ═════════ COV-1: công tắc + hạn mức ═════════
select pg_temp.la('00000000-0000-0000-0000-000000055001');
do $$ begin
  perform public.dat_ai_cong_ty('10000000-0000-0000-0000-000000055a01', false, 5000);
  assert (select ai_bat = false and ai_han_muc_thang = 5000 from public.cong_ty where id = '10000000-0000-0000-0000-000000055a01'), 'quản trị đổi được công tắc + hạn mức';
  perform public.dat_ai_cong_ty('10000000-0000-0000-0000-000000055a01', true);
  assert (select ai_bat and ai_han_muc_thang = 5000 from public.cong_ty where id = '10000000-0000-0000-0000-000000055a01'), 'null giữ nguyên hạn mức';
  begin perform public.dat_ai_cong_ty('10000000-0000-0000-0000-000000055a01', null, -1);
    raise exception 'LỖI: hạn mức âm'; exception when invalid_parameter_value then null; end;
  begin perform public.dat_ai_cong_ty('10000000-0000-0000-0000-000000055b01', false);
    raise exception 'LỖI: quản trị A đổi công ty B'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'cong_ty' and ban_ghi_id = '10000000-0000-0000-0000-000000055a01' and hanh_dong = 'UPDATE'
                 and nguoi = '00000000-0000-0000-0000-000000055001'),'có nhật ký khi đổi cấu hình AI';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000055002');
do $$ begin
  begin perform public.dat_ai_cong_ty('10000000-0000-0000-0000-000000055a01', false, 1);
    raise exception 'LỖI: nhân viên thường đổi được'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin assert (select ai_bat from public.cong_ty where id = '10000000-0000-0000-0000-000000055a01'), 'nhân viên không đổi được ai_bat'; end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
