-- Tiêu chí đặc tả (docs/modules/quy-cach-san-pham.md mục 7): QC-X2.
-- Kiểm 642: hệ số m dài / m² thiếu trường A, B (thiếu khoá, null, A = B) bị chặn; mẫu đúng và mẫu "cái" vẫn lưu. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000642001', 'u642a@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000642a01', 'h-642', 'H642');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000642c01', '30000000-0000-0000-0000-000000642a01', 'ct642a', 'Công ty A 642');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000642001', '30000000-0000-0000-0000-000000642a01', '00000000-0000-0000-0000-000000642001', 'NV A 642', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000642001', '10000000-0000-0000-0000-000000642c01', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000642a01', '20000000-0000-0000-0000-000000642001');
insert into public.hang_hoa_nhom (id, he_sinh_thai_id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000642001', '30000000-0000-0000-0000-000000642a01', '10000000-0000-0000-0000-000000642c01', 'Tủ bếp');

select pg_temp.la('00000000-0000-0000-0000-000000642001');
do $$ declare v_loi text; h jsonb; n uuid := '40000000-0000-0000-0000-000000642001';
  t jsonb := '[{"ma": "ngang", "nhan": "Ngang", "kieu": "so"}, {"ma": "cao", "nhan": "Cao", "kieu": "so"}, {"ma": "mau", "nhan": "Màu", "kieu": "chu"}]';
begin
  -- [QC-X2] các khuôn hệ số phải bị chặn
  foreach h in array array['{"kieu": "m_dai"}', '{"kieu": "m_dai", "a": null}', '{"kieu": "m2", "a": "ngang"}', '{"kieu": "m2", "b": "cao"}',
      '{"kieu": "m2", "a": "ngang", "b": null}', '{"kieu": "m2", "a": "ngang", "b": "ngang"}', '{"kieu": "m_dai", "a": "mau"}', '{"kieu": "m_dai", "a": "khong_co"}']::jsonb[] loop
    begin perform public.luu_mau_quy_cach(n, jsonb_build_object('truong', t, 'he_so', h)); v_loi := null; exception when others then v_loi := sqlerrm; end;
    assert v_loi like 'Mẫu quy cách không hợp lệ%', 'phải chặn hệ số ' || h::text || ': ' || coalesce(v_loi, 'không lỗi');
  end loop;
  assert (select quy_cach_mau is null from public.hang_hoa_nhom where id = n), 'mẫu sai không được lưu';
  -- khuôn đúng vẫn lưu
  foreach h in array array['{"kieu": "m_dai", "a": "ngang"}', '{"kieu": "m2", "a": "ngang", "b": "cao"}', '{"kieu": "cai"}']::jsonb[] loop
    perform public.luu_mau_quy_cach(n, jsonb_build_object('truong', t, 'he_so', h));
    assert (select quy_cach_mau -> 'he_so' = h from public.hang_hoa_nhom where id = n), 'lưu được hệ số ' || h::text;
  end loop;
  perform public.luu_mau_quy_cach(n, jsonb_build_object('truong', t));
  assert (select quy_cach_mau is not null and not quy_cach_mau ? 'he_so' from public.hang_hoa_nhom where id = n), 'mẫu không khai hệ số (= cái) vẫn lưu';
end $$;
reset role;
rollback;
