-- Kiểm 587 (Codex: cờ GUC bị vượt qua khoá ngoại): quyền sửa nhật ký chỉ do DẤU GIAO DỊCH (public._cho_sua_nhat_ky) cấp, không do cờ phiên app.cho_sua_nhat_ky. ROLLBACK.
--   (a) ÂM: authenticated và service_role tự đặt cờ cũ rồi XOÁ khách (FK SET NULL) / xoá hội thoại (FK CASCADE) → vẫn bị chặn, nhật ký nguyên vẹn;
--       client (kể cả service_role) không chèn / đọc được bảng dấu.
--   (b) dấu không sót: sau một hàm ngoại lệ trong CÙNG giao dịch, client vẫn không xoá được — phủ ở 597_gop_doi_tac_nhat_ky (gop_doi_tac xong, rồi xoá khách bị chặn) và 587_nhat_ky_khong_xoa.
--   (c) đúng 5 hàm ghi dấu (đếm theo nguồn): ở 597_gop_doi_tac_nhat_ky.
begin;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000359d01', 'h-359d', 'H359d');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000359d01', '30000000-0000-0000-0000-000000359d01', 'A359d', 'A359d');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt) values
  ('50000000-0000-0000-0000-000000359d01', '30000000-0000-0000-0000-000000359d01', '10000000-0000-0000-0000-000000359d01', 'Khách SET NULL', '0903359001'),
  ('50000000-0000-0000-0000-000000359d02', '30000000-0000-0000-0000-000000359d01', '10000000-0000-0000-0000-000000359d01', 'Khách có hội thoại', '0903359002');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000359d01', '30000000-0000-0000-0000-000000359d01', '10000000-0000-0000-0000-000000359d01', 'facebook', '359359', 'Trang 359',
   (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000359d01' and ma = 'crm'));
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, tin_cuoi_luc, tin_cuoi_khach) values
  ('80000000-0000-0000-0000-000000359d01', '30000000-0000-0000-0000-000000359d01', '10000000-0000-0000-0000-000000359d01', '70000000-0000-0000-0000-000000359d01', '50000000-0000-0000-0000-000000359d02', now(), now());
insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet) values
  ('30000000-0000-0000-0000-000000359d01', '10000000-0000-0000-0000-000000359d01', '70000000-0000-0000-0000-000000359d01', null, '50000000-0000-0000-0000-000000359d01', 'chuyen_lead', 'xong', 'SET NULL'),
  ('30000000-0000-0000-0000-000000359d01', '10000000-0000-0000-0000-000000359d01', '70000000-0000-0000-0000-000000359d01', '80000000-0000-0000-0000-000000359d01', '50000000-0000-0000-0000-000000359d02', 'chuyen_lead', 'xong', 'CASCADE');
create function pg_temp.ma(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlstate; end $$;
grant execute on function pg_temp.ma(text) to authenticated, service_role;

do $$ declare r text; vai text; begin
  foreach vai in array array['service_role', 'authenticated'] loop
    execute format('set local role %I', vai);
    perform set_config('app.cho_sua_nhat_ky', '1', true);   -- cờ CŨ: không còn tác dụng
    r := pg_temp.ma('delete from public.doi_tac where id = ''50000000-0000-0000-0000-000000359d01''');
    assert r = '42501', format('ÂM (%s, cờ cũ): xoá khách (FK SET NULL) phải bị chặn, được: %s', vai, coalesce(r, '(không lỗi)'));
    r := pg_temp.ma('delete from public.kh_hoi_thoai where id = ''80000000-0000-0000-0000-000000359d01''');
    assert r = '42501', format('ÂM (%s, cờ cũ): xoá hội thoại (FK CASCADE) phải bị chặn, được: %s', vai, coalesce(r, '(không lỗi)'));
    r := pg_temp.ma('insert into public._cho_sua_nhat_ky (txid) values (1)');
    assert r = '42501', format('ÂM (%s): chèn vào bảng dấu phải bị chặn, được: %s', vai, coalesce(r, '(không lỗi)'));
    r := pg_temp.ma('select count(*) from public._cho_sua_nhat_ky');
    assert r = '42501', format('ÂM (%s): đọc bảng dấu phải bị chặn, được: %s', vai, coalesce(r, '(không lỗi)'));
    r := pg_temp.ma('delete from public._cho_sua_nhat_ky');
    assert r = '42501', format('ÂM (%s): xoá bảng dấu phải bị chặn, được: %s', vai, coalesce(r, '(không lỗi)'));
    execute 'reset role';
  end loop;
  assert (select count(*) from public.tu_dong_nhat_ky where doi_tac_id is not null) = 2 and (select count(*) from public.tu_dong_nhat_ky) = 2, 'nhật ký nguyên vẹn sau các thử xoá';
  assert exists (select 1 from public.doi_tac where id = '50000000-0000-0000-0000-000000359d01') and exists (select 1 from public.kh_hoi_thoai where id = '80000000-0000-0000-0000-000000359d01'), 'khách / hội thoại chưa bị xoá';
  -- bảng dấu: RLS bật, không policy, không quyền cho vai client
  assert (select relrowsecurity from pg_class where oid = 'public._cho_sua_nhat_ky'::regclass), 'bảng dấu bật RLS';
  assert not exists (select 1 from pg_policies where tablename = '_cho_sua_nhat_ky'), 'bảng dấu không có policy';
  assert not has_table_privilege('anon', 'public._cho_sua_nhat_ky', 'select, insert, update, delete')
     and not has_table_privilege('authenticated', 'public._cho_sua_nhat_ky', 'select, insert, update, delete')
     and not has_table_privilege('service_role', 'public._cho_sua_nhat_ky', 'select, insert, update, delete'), 'bảng dấu không cấp quyền cho vai client';
end $$;
rollback;
