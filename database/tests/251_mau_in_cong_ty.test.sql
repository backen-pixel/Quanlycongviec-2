-- Kiểm 251: cong_ty.mau_in mặc định {}, chặn không phải object / quá lớn; chi_tiet_chung_tu trả cong_ty.mau_in. ROLLBACK.
begin;
do $$ declare v_loi text; begin
  assert (select bool_and(mau_in = '{}'::jsonb or jsonb_typeof(mau_in) = 'object') from public.cong_ty), 'mặc định object';
  begin update public.cong_ty set mau_in = '[]' where id = (select id from public.cong_ty limit 1); v_loi := null; exception when check_violation then v_loi := 'chan'; end;
  assert v_loi = 'chan', 'chặn mảng';
  begin update public.cong_ty set mau_in = jsonb_build_object('logo', repeat('x', 600000)) where id = (select id from public.cong_ty limit 1); v_loi := null; exception when check_violation then v_loi := 'chan'; end;
  assert v_loi = 'chan', 'chặn quá lớn';
  assert has_column_privilege('authenticated', 'public.cong_ty', 'mau_in', 'UPDATE'), 'authenticated sửa được cột mau_in (RLS quyết dòng)';
  assert pg_get_functiondef('public.chi_tiet_chung_tu(uuid)'::regprocedure) like '%''mau_in'', ct.mau_in%', 'chi_tiet_chung_tu trả mau_in';
end $$;
rollback;
