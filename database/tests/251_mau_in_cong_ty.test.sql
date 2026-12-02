-- Kiểm 251: cong_ty.mau_in mặc định {}, chặn không phải object / quá lớn; chi_tiet_chung_tu trả cong_ty.mau_in. ROLLBACK.
begin;
-- một công ty thử (CSDL rỗng như PGlite không có công ty nào để kiểm ràng buộc)
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000251a01', 'h-251', 'H251');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000251c01', '30000000-0000-0000-0000-000000251a01', 'ct251', 'Công ty 251');
do $$ declare v_loi text; begin
  assert (select coalesce(bool_and(mau_in = '{}'::jsonb or jsonb_typeof(mau_in) = 'object'), true) from public.cong_ty), 'mặc định object';   -- CSDL rỗng (PGlite): không công ty nào thì đạt
  begin update public.cong_ty set mau_in = '[]' where id = '10000000-0000-0000-0000-000000251c01'; v_loi := null; exception when check_violation then v_loi := 'chan'; end;
  assert v_loi = 'chan', 'chặn mảng';
  begin update public.cong_ty set mau_in = jsonb_build_object('logo', repeat('x', 600000)) where id = '10000000-0000-0000-0000-000000251c01'; v_loi := null; exception when check_violation then v_loi := 'chan'; end;
  assert v_loi = 'chan', 'chặn quá lớn';
  assert has_column_privilege('authenticated', 'public.cong_ty', 'mau_in', 'UPDATE'), 'authenticated sửa được cột mau_in (RLS quyết dòng)';
  assert pg_get_functiondef('public.chi_tiet_chung_tu(uuid)'::regprocedure) like '%''mau_in'', ct.mau_in%', 'chi_tiet_chung_tu trả mau_in';
end $$;
rollback;
