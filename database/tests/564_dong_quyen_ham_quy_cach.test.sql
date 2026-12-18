-- Tiêu chí đặc tả (docs/modules/quy-cach-san-pham.md mục 7): QC-X10.
-- Kiểm 564: anon / authenticated không gọi thẳng được 4 hàm kiểm khuôn; ghi qua hàm (CHECK vẫn chạy) vẫn được. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000564001', 'u564@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000564a01', 'h-564', 'H564');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000564c01', '30000000-0000-0000-0000-000000564a01', 'ct564', 'Công ty 564');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000564001', '30000000-0000-0000-0000-000000564a01', '00000000-0000-0000-0000-000000564001', 'NV 564', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values ('20000000-0000-0000-0000-000000564001', '10000000-0000-0000-0000-000000564c01', 'quan_tri', '2024-01-01', null);
insert into public.hang_hoa_nhom (id, he_sinh_thai_id, cong_ty_id, ten)
values ('40000000-0000-0000-0000-000000564001', '30000000-0000-0000-0000-000000564a01', '10000000-0000-0000-0000-000000564c01', 'Nhóm 564');

-- anon: không gọi được hàm nào
set local role anon;
do $$ declare v_loi text; f text; begin
  foreach f in array array['quy_cach_gt_hop_le', 'quy_cach_mau_hop_le', 'quy_cach_dong_hop_le', 'quy_cach_ct_hang'] loop
    begin execute format('select public.%I(%L::jsonb)', f, '{}'); v_loi := null; exception when others then v_loi := sqlstate; end;
    assert v_loi = '42501', 'anon gọi được ' || f || ': ' || coalesce(v_loi, 'không lỗi');
  end loop;
end $$;
reset role;

-- authenticated: không gọi thẳng được; vẫn lưu mẫu và hàng có quy cách qua hàm (CHECK chạy dưới quyền chủ hàm)
select pg_temp.la('00000000-0000-0000-0000-000000564001');
do $$ declare v_loi text; f text; begin
  foreach f in array array['quy_cach_gt_hop_le', 'quy_cach_mau_hop_le', 'quy_cach_dong_hop_le', 'quy_cach_ct_hang'] loop
    begin execute format('select public.%I(%L::jsonb)', f, '{}'); v_loi := null; exception when others then v_loi := sqlstate; end;
    assert v_loi = '42501', 'authenticated gọi được ' || f || ': ' || coalesce(v_loi, 'không lỗi');
  end loop;
  perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000564001', '{"truong": [{"ma": "cao", "nhan": "Cao", "kieu": "so"}]}');
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000564a01', '10000000-0000-0000-0000-000000564c01',
    '[{"ma": "H564", "ten": "Hàng 564", "nhom": "Nhóm 564", "quy_cach_ct": {"cao": 810}}]');
  assert (select (quy_cach_ct ->> 'cao')::int = 810 from public.hang_hoa where ma = 'H564'), 'ghi qua hàm vẫn được';
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000564001', '{"truong": []}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mẫu quy cách không hợp lệ%', 'CHECK vẫn chặn mẫu sai: ' || coalesce(v_loi, 'không lỗi');
end $$;
reset role;
rollback;
