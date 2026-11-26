-- Kiểm 190: MST + tên công ty khách — thêm, sửa, xoá trắng, chặn MST sai dạng; chi tiết khách trả hai trường; người không sửa được khách
--   không đổi được MST; công ty HST khác không đọc được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 01 QT công ty 1 · 02 X quản trị HST khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001900' || x)::uuid, 'u190' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000190a01', 'h-190', 'H190'), ('30000000-0000-0000-0000-000000190a02', 'h-190b', 'H190b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000190c01', '30000000-0000-0000-0000-000000190a01', 'ct190a', 'Công ty 190A'),
  ('10000000-0000-0000-0000-000000190c02', '30000000-0000-0000-0000-000000190a02', 'ct190x', 'Công ty 190X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000190001', '30000000-0000-0000-0000-000000190a01', '00000000-0000-0000-0000-000000190001', 'QT190', '2024-01-01'),
  ('20000000-0000-0000-0000-000000190002', '30000000-0000-0000-0000-000000190a02', '00000000-0000-0000-0000-000000190002', 'X190', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000190001', '10000000-0000-0000-0000-000000190c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000190002', '10000000-0000-0000-0000-000000190c02', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000190001');
do $$ declare v_id uuid; v jsonb; begin
  v_id := public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', null,
    '{"ten": "Anh D", "sdt": "0902222333", "ma_so_thue": " 0312345678 ", "ten_cong_ty": "Công ty CP D"}');
  insert into t values ('kh', v_id);
  v := public.chi_tiet_doi_tac(v_id) -> 'khach';
  assert v ->> 'ma_so_thue' = '0312345678' and v ->> 'ten_cong_ty' = 'Công ty CP D', 'thêm MST: ' || v::text;
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', v_id, '{"ma_so_thue": "0312345678-001"}');
  v := public.chi_tiet_doi_tac(v_id) -> 'khach';
  assert v ->> 'ma_so_thue' = '0312345678-001' and v ->> 'ten_cong_ty' = 'Công ty CP D', 'sửa MST chi nhánh, giữ tên công ty';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', v_id, '{"ma_so_thue": "001099012345"}');
  assert public.chi_tiet_doi_tac(v_id) -> 'khach' ->> 'ma_so_thue' = '001099012345', 'MST cá nhân 12 số';
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', v_id, '{"ten": "Anh D2"}');
  assert public.chi_tiet_doi_tac(v_id) -> 'khach' ->> 'ma_so_thue' = '001099012345', 'không gửi MST → giữ';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', v_id, '{"ma_so_thue": "12AB"}'); raise exception 'LỖI: MST sai dạng lọt';
    exception when check_violation then null; end;
  perform public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', v_id, '{"ma_so_thue": "", "ten_cong_ty": null}');
  v := public.chi_tiet_doi_tac(v_id) -> 'khach';
  assert v ->> 'ma_so_thue' is null and v ->> 'ten_cong_ty' is null, 'xoá trắng MST / tên công ty';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000190002');
do $$ begin
  assert public.chi_tiet_doi_tac((select v from t where k = 'kh')) is null, 'X không đọc được khách';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000190c01', (select v from t where k = 'kh'), '{"ma_so_thue": "0311111111"}');
    raise exception 'LỖI: X sửa MST'; exception when insufficient_privilege then null; end;
end $$;
reset role;

do $$ begin
  assert (select ma_so_thue from public.doi_tac where id = (select v from t where k = 'kh')) is null, 'X không đổi được';
end $$;

rollback;
