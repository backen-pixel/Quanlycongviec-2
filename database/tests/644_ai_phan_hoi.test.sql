-- Kiểm 644 (docs/modules/ai-phan-hoi.md): phản hồi trợ lý AI — ghi cho chính mình, đọc như sổ ai_su_dung, chặn chéo công ty. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- 01 QT quản trị A · 02 NV nhân viên A · 03 QB quản trị B (hệ sinh thái khác) · 04 NV2 nhân viên A
insert into auth.users (id, email) select ('00000000-0000-0000-0000-00000006440' || x)::uuid, 'u644' || x || '@t.local' from unnest(array['1','2','3','4']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000644a01', 'h-644', 'H644'), ('30000000-0000-0000-0000-000000644b01', 'h-644b', 'H644B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000644a01', '30000000-0000-0000-0000-000000644a01', 'A644', 'A644'),
  ('10000000-0000-0000-0000-000000644b01', '30000000-0000-0000-0000-000000644b01', 'B644', 'B644');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000644001', '30000000-0000-0000-0000-000000644a01', '00000000-0000-0000-0000-000000064401', '644-QT', '2024-01-01'),
  ('20000000-0000-0000-0000-000000644002', '30000000-0000-0000-0000-000000644a01', '00000000-0000-0000-0000-000000064402', '644-NV', '2024-01-01'),
  ('20000000-0000-0000-0000-000000644003', '30000000-0000-0000-0000-000000644b01', '00000000-0000-0000-0000-000000064403', '644-QB', '2024-01-01'),
  ('20000000-0000-0000-0000-000000644004', '30000000-0000-0000-0000-000000644a01', '00000000-0000-0000-0000-000000064404', '644-NV2', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000644001', '10000000-0000-0000-0000-000000644a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000644002', '10000000-0000-0000-0000-000000644a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000644003', '10000000-0000-0000-0000-000000644b01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000644004', '10000000-0000-0000-0000-000000644a01', 'nhan_vien', '2024-01-01');

-- ═════════ [PH-X1] quyền gọi và quyền bảng ═════════
do $$ begin
  assert has_function_privilege('authenticated', 'public.ai_phan_hoi_ghi(uuid, text, text, text, text[])', 'execute'), 'authenticated phải gọi được';
  assert not has_function_privilege('anon', 'public.ai_phan_hoi_ghi(uuid, text, text, text, text[])', 'execute'), 'anon gọi được ai_phan_hoi_ghi';
  assert not has_table_privilege('authenticated', 'public.ai_phan_hoi', 'insert, update, delete'), 'authenticated ghi thẳng được bảng';
  assert not has_table_privilege('anon', 'public.ai_phan_hoi', 'select'), 'anon đọc được bảng';
end $$;

-- ═════════ [PH-X2] ghi cho chính mình; cắt 300 ký tự; lý do rỗng thành null ═════════
select pg_temp.la('00000000-0000-0000-0000-000000064402');
do $$ begin
  perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'che', '  ' || repeat('a', 400), '   ', array['viec_cua_toi']);
  perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'khen', 'Hôm nay tôi cần làm gì?');
  perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'khong_thay_nut', 'Gửi đơn xin nghỉ phép', 'gui-don-nghi @ /leave');
  -- loại lạ, câu rỗng
  begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'xoa', 'x');
    raise exception 'LỖI: nhận loại lạ'; exception when invalid_parameter_value then null; end;
  begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'che', '   ');
    raise exception 'LỖI: nhận câu rỗng'; exception when invalid_parameter_value then null; end;
  -- [PH-X3] chéo công ty: nhân viên A không ghi được vào công ty B (hệ sinh thái khác), công ty không có thật cũng vậy
  begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644b01', 'che', 'ghi sang B');
    raise exception 'LỖI: ghi được sang công ty khác'; exception when insufficient_privilege then null; end;
  begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-0000006440ff', 'che', 'công ty ma');
    raise exception 'LỖI: ghi được vào công ty không có'; exception when insufficient_privilege then null; end;
  -- không ghi thẳng, không sửa, không xoá
  begin insert into public.ai_phan_hoi (he_sinh_thai_id, cong_ty_id, nhan_vien_id, loai, cau_hoi)
          values ('30000000-0000-0000-0000-000000644a01', '10000000-0000-0000-0000-000000644a01', '20000000-0000-0000-0000-000000644001', 'che', 'giả người khác');
    raise exception 'LỖI: ghi thẳng được'; exception when insufficient_privilege then null; end;
  begin update public.ai_phan_hoi set ly_do = 'sửa'; raise exception 'LỖI: sửa được'; exception when insufficient_privilege then null; end;
  begin delete from public.ai_phan_hoi; raise exception 'LỖI: xoá được'; exception when insufficient_privilege then null; end;
  -- [PH-X4] mình thấy dòng của mình
  assert (select count(*) from public.ai_phan_hoi) = 3, 'NV phải thấy đúng 3 dòng của mình';
end $$;
reset role;
do $$ declare r public.ai_phan_hoi; begin
  select * into r from public.ai_phan_hoi where loai = 'che';
  assert r.nhan_vien_id = '20000000-0000-0000-0000-000000644002' and r.he_sinh_thai_id = '30000000-0000-0000-0000-000000644a01', 'người và HST lấy từ phiên';
  assert length(r.cau_hoi) = 300 and r.ly_do is null and r.cong_cu = array['viec_cua_toi'], 'cắt 300, lý do rỗng → null, giữ công cụ';
  assert (select count(*) from public.ai_phan_hoi) = 3, 'chỉ 3 dòng hợp lệ được ghi';
end $$;

-- ═════════ [PH-X4] đọc: nhân viên khác không thấy; quản trị công ty thấy; quản trị công ty khác không thấy ═════════
select pg_temp.la('00000000-0000-0000-0000-000000064404');
do $$ begin assert (select count(*) from public.ai_phan_hoi) = 0, 'NV2 thấy phản hồi của người khác'; end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000064401');
do $$ begin assert (select count(*) from public.ai_phan_hoi) = 3, 'quản trị A (to_chuc.sua) phải thấy cả công ty'; end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000064403');
do $$ begin assert (select count(*) from public.ai_phan_hoi) = 0, 'CHÉO CÔNG TY: quản trị B thấy phản hồi của công ty A'; end $$;
reset role;

-- chưa đăng nhập
select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
do $$ begin
  begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'che', 'anon');
    raise exception 'LỖI: anon ghi được'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ═════════ [PH-X5] trần 100 dòng / người / 24 giờ; dòng cũ hơn 24 giờ không tính ═════════
insert into public.ai_phan_hoi (he_sinh_thai_id, cong_ty_id, nhan_vien_id, loai, cau_hoi, luc)
select '30000000-0000-0000-0000-000000644a01', '10000000-0000-0000-0000-000000644a01', '20000000-0000-0000-0000-000000644004', 'khen', 'cũ ' || g, now() - interval '25 hours'
from generate_series(1, 100) g;
insert into public.ai_phan_hoi (he_sinh_thai_id, cong_ty_id, nhan_vien_id, loai, cau_hoi)
select '30000000-0000-0000-0000-000000644a01', '10000000-0000-0000-0000-000000644a01', '20000000-0000-0000-0000-000000644004', 'khen', 'mới ' || g
from generate_series(1, 99) g;
select pg_temp.la('00000000-0000-0000-0000-000000064404');
do $$ begin
  perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'khen', 'dòng thứ 100');
  begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'khen', 'dòng thứ 101');
    raise exception 'LỖI: vượt trần 100 / ngày'; exception when object_not_in_prerequisite_state then null; end;
end $$;
reset role;
-- người khác không bị trần của NV2 chặn
select pg_temp.la('00000000-0000-0000-0000-000000064402');
do $$ begin perform public.ai_phan_hoi_ghi('10000000-0000-0000-0000-000000644a01', 'khen', 'người khác vẫn ghi được'); end $$;
reset role;

rollback;
