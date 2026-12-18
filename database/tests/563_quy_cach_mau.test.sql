-- Tiêu chí đặc tả (docs/modules/quy-cach-san-pham.md mục 7): QC-X1 … QC-X5.
-- Kiểm 563: mẫu quy cách theo nhóm hàng — lưu đúng khuôn, chặn sai khuôn, chặn chéo công ty / nhóm chung,
--   hàng hoá lưu giá trị mặc định (thiếu khoá thì giữ), dòng hàng lưu + đọc quy_cach_ct, báo giá vẫn chép chữ + hệ số. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000563001', 'u563a@t.local'), ('00000000-0000-0000-0000-000000563002', 'u563b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000563a01', 'h-563', 'H563');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000563c01', '30000000-0000-0000-0000-000000563a01', 'ct563a', 'Công ty A 563'),
  ('10000000-0000-0000-0000-000000563c02', '30000000-0000-0000-0000-000000563a01', 'ct563b', 'Công ty B 563');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id = '10000000-0000-0000-0000-000000563c01' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000563001', '30000000-0000-0000-0000-000000563a01', '00000000-0000-0000-0000-000000563001', 'NV A 563', '2024-01-01'),
  ('20000000-0000-0000-0000-000000563002', '30000000-0000-0000-0000-000000563a01', '00000000-0000-0000-0000-000000563002', 'NV B 563', '2024-01-01');
-- A: quản trị HST + quản trị công ty A. B: chỉ quản trị công ty B (có hang_hoa.quan_ly ở B, không phải quản trị HST).
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000563001', '10000000-0000-0000-0000-000000563c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000563002', '10000000-0000-0000-0000-000000563c02', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000563a01', '20000000-0000-0000-0000-000000563001');
insert into public.hang_hoa_nhom (id, he_sinh_thai_id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000563001', '30000000-0000-0000-0000-000000563a01', '10000000-0000-0000-0000-000000563c01', 'Tủ bếp'),
  ('40000000-0000-0000-0000-000000563002', '30000000-0000-0000-0000-000000563a01', null, 'Đá chung');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000563a01' and ma = 'crm';

-- [QC-X3] B (chỉ quản lý hàng ở công ty B): không sửa được mẫu nhóm riêng của A, không sửa được nhóm chung.
select pg_temp.la('00000000-0000-0000-0000-000000563002');
do $$ declare v_loi text; v_mau jsonb := '{"truong": [{"ma": "ngang", "nhan": "Ngang", "kieu": "so", "don_vi": "mm"}]}'; begin
  assert public.quan_ly_hang_hoa('30000000-0000-0000-0000-000000563a01', '10000000-0000-0000-0000-000000563c02'), 'B có quyền quản lý hàng ở công ty B';
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', v_mau); v_loi := null; exception when others then v_loi := sqlstate; end;
  assert v_loi = '42501', 'chéo công ty: B sửa mẫu nhóm của A phải bị chặn: ' || coalesce(v_loi, 'không lỗi');
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563002', v_mau); v_loi := null; exception when others then v_loi := sqlstate; end;
  assert v_loi = '42501', 'B sửa mẫu nhóm chung phải bị chặn: ' || coalesce(v_loi, 'không lỗi');
  assert not exists (select 1 from public.hang_hoa_nhom where id = '40000000-0000-0000-0000-000000563001'), 'B không đọc được nhóm riêng của A (RLS)';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000563001');
do $$ declare v_loi text; d jsonb; v_bg uuid; c jsonb; v_mau jsonb := '{
    "truong": [
      {"ma": "ngang", "nhan": "Ngang", "kieu": "so", "don_vi": "mm", "bat_buoc": true},
      {"ma": "cao", "nhan": "Cao", "kieu": "so", "don_vi": "mm", "bat_buoc": true},
      {"ma": "thung", "nhan": "Thùng", "kieu": "chon", "lua_chon": ["MDF chống ẩm", "Nhựa Picomat"], "cho_go_khac": true},
      {"ma": "mau", "nhan": "Màu", "kieu": "chu"}],
    "he_so": {"kieu": "m2", "a": "ngang", "b": "cao"}}'; begin
  -- [QC-X1] lưu đúng khuôn, ghi nhật ký
  perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', v_mau);
  assert (select quy_cach_mau -> 'he_so' ->> 'kieu' = 'm2' from public.hang_hoa_nhom where id = '40000000-0000-0000-0000-000000563001'), 'lưu mẫu';
  assert exists (select 1 from public.nhat_ky where bang = 'hang_hoa_nhom' and ban_ghi_id = '40000000-0000-0000-0000-000000563001' and hanh_dong = 'UPDATE'), 'sửa mẫu ghi nhật ký';
  perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563002', '{"truong": [{"ma": "dai", "nhan": "Dài", "kieu": "so"}], "he_so": {"kieu": "m_dai", "a": "dai"}}');
  -- [QC-X2] sai khuôn
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', '{"truong": [{"ma": "a", "nhan": "A", "kieu": "so"}, {"ma": "a", "nhan": "B", "kieu": "so"}]}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mẫu quy cách không hợp lệ%', 'chặn mã trùng: ' || coalesce(v_loi, 'không lỗi');
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', '{"truong": [{"ma": "a", "nhan": "A", "kieu": "chu"}], "he_so": {"kieu": "m_dai", "a": "a"}}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mẫu quy cách không hợp lệ%', 'chặn hệ số theo trường chữ: ' || coalesce(v_loi, 'không lỗi');
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', '{"truong": [{"ma": "a", "nhan": "A", "kieu": "chon"}]}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mẫu quy cách không hợp lệ%', 'chặn trường lựa chọn không có lựa chọn: ' || coalesce(v_loi, 'không lỗi');
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001',
    jsonb_build_object('truong', (select jsonb_agg(jsonb_build_object('ma', 't' || i, 'nhan', 'T' || i, 'kieu', 'chu')) from generate_series(1, 21) i))); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mẫu quy cách không hợp lệ%', 'chặn > 20 trường: ' || coalesce(v_loi, 'không lỗi');
  begin perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', '{"truong": [{"ma": "A B", "nhan": "A", "kieu": "chu"}]}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mẫu quy cách không hợp lệ%', 'chặn mã sai ký tự: ' || coalesce(v_loi, 'không lỗi');

  -- [QC-X5] hàng hoá: giá trị mặc định; thiếu khoá thì giữ; {} thì xoá; giá trị quá dài bị chặn
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000563a01', '10000000-0000-0000-0000-000000563c01',
    '[{"ma": "TB-TREN", "ten": "Tủ bếp trên", "nhom": "Tủ bếp", "quy_cach": "Cao 810", "quy_cach_ct": {"cao": 810}}]');
  assert (select (quy_cach_ct ->> 'cao')::int = 810 and nhom_id = '40000000-0000-0000-0000-000000563001' from public.hang_hoa where ma = 'TB-TREN'), 'lưu giá trị mặc định + đúng nhóm';
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000563a01', '10000000-0000-0000-0000-000000563c01', '[{"ma": "TB-TREN", "ten": "Tủ bếp trên", "nhom": "Tủ bếp"}]');
  assert (select quy_cach_ct is not null from public.hang_hoa where ma = 'TB-TREN'), 'thiếu khoá quy_cach_ct thì giữ';
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000563a01', '10000000-0000-0000-0000-000000563c01', '[{"ma": "TB-TREN", "ten": "Tủ bếp trên", "nhom": "Tủ bếp", "quy_cach_ct": {}}]');
  assert (select quy_cach_ct is null from public.hang_hoa where ma = 'TB-TREN'), 'gửi {} thì xoá giá trị mặc định';
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000563a01', '10000000-0000-0000-0000-000000563c01',
    jsonb_build_array(jsonb_build_object('ma', 'TB-X', 'ten', 'X', 'quy_cach_ct', jsonb_build_object('mau', repeat('a', 101))))); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn giá trị > 100 ký tự: ' || coalesce(v_loi, 'không lỗi');

  -- [QC-X4] dòng hàng: lưu + đọc quy_cach_ct; báo giá chép chữ + hệ số
  insert into t values ('c1', public.tao_ban_ghi('10000000-0000-0000-0000-000000563c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 563"}'));
  perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "Tủ bếp dưới", "so_luong": 1, "don_gia": 1000000, "he_so": 2.628,
    "quy_cach": "Ngang 3650 mm × Cao 720 mm · Thùng MDF chống ẩm",
    "quy_cach_ct": {"nhom_id": "40000000-0000-0000-0000-000000563001", "gt": {"ngang": 3650, "cao": 720, "thung": "MDF chống ẩm"}}}]');
  d := public.ds_dong_ban_ghi(pg_temp.v('c1'));
  assert (d -> 'dong' -> 0 -> 'quy_cach_ct' -> 'gt' ->> 'ngang')::int = 3650 and d -> 'dong' -> 0 -> 'quy_cach_ct' ->> 'nhom_id' = '40000000-0000-0000-0000-000000563001', 'đọc lại quy_cach_ct';
  assert (d -> 'dong' -> 0 ->> 'thanh_tien')::numeric = 2628000, 'thành tiền theo hệ số m²';
  v_bg := public.tao_bao_gia(pg_temp.v('c1'));
  c := public.chi_tiet_chung_tu(v_bg);
  assert c -> 'dong' -> 0 ->> 'quy_cach' = 'Ngang 3650 mm × Cao 720 mm · Thùng MDF chống ẩm' and (c -> 'dong' -> 0 ->> 'he_so')::numeric = 2.628, 'báo giá chép chữ + hệ số';
  -- dòng không gửi quy_cach_ct (màn cũ, nhập Excel) vẫn lưu được
  perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "Đá", "so_luong": 1, "don_gia": 1, "quy_cach": "Dài 3m"}]');
  assert (public.ds_dong_ban_ghi(pg_temp.v('c1')) -> 'dong' -> 0 -> 'quy_cach_ct') = 'null'::jsonb, 'không gửi thì null';
  begin perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "X", "so_luong": 1, "don_gia": 1, "quy_cach_ct": {"gt": {"a": 1}}}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn quy_cach_ct thiếu nhom_id: ' || coalesce(v_loi, 'không lỗi');

  -- [QC-X1] bỏ mẫu
  perform public.luu_mau_quy_cach('40000000-0000-0000-0000-000000563001', 'null');
  assert (select quy_cach_mau is null from public.hang_hoa_nhom where id = '40000000-0000-0000-0000-000000563001'), 'bỏ mẫu';
end $$;
reset role;
rollback;
