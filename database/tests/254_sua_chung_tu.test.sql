-- Kiểm 254: sửa đơn hàng / hoá đơn — sửa đầu phiếu + dòng hàng, tính lại tổng; hoá đơn tính lại trạng thái theo khoản thu, chặn tổng < đã thu;
--   chặn báo giá / đã huỷ / đơn hoàn thành / đơn đã có hoá đơn (sửa dòng); người ngoài thẻ không sửa; anon không gọi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000254001', 'u254@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000254a01', 'h-254', 'H254');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000254c01', '30000000-0000-0000-0000-000000254a01', 'ct254', 'Công ty 254');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id = '10000000-0000-0000-0000-000000254c01' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000254001', '30000000-0000-0000-0000-000000254a01', '00000000-0000-0000-0000-000000254001', 'NV 254', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
values ('20000000-0000-0000-0000-000000254001', '10000000-0000-0000-0000-000000254c01', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000254a01', '20000000-0000-0000-0000-000000254001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000254a01' and ma = 'crm';

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000254002', 'u254b@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000254002', '30000000-0000-0000-0000-000000254a01', '00000000-0000-0000-0000-000000254002', 'NV ngoài', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
values ('20000000-0000-0000-0000-000000254002', '10000000-0000-0000-0000-000000254c01', 'nhan_vien', '2024-01-01', null);

do $$ begin
  assert not has_function_privilege('anon', 'public.sua_chung_tu(uuid, jsonb)', 'execute'), 'anon không gọi được';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000254001');
do $$ declare c jsonb; v_loi text; begin
  insert into t values ('c1', public.tao_ban_ghi('10000000-0000-0000-0000-000000254c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 254"}'));
  perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "Tủ bếp", "so_luong": 2, "don_gia": 1000}, {"ten": "Đá", "so_luong": 1, "don_gia": 500, "thue": 10}]');
  insert into t values ('bg', public.tao_bao_gia(pg_temp.v('c1'), null, null, null, 0, 'tien'));
  insert into t values ('dh', public.chuyen_chung_tu(pg_temp.v('bg'), null, null, null));
  -- báo giá không sửa
  begin perform public.sua_chung_tu(pg_temp.v('bg'), '{"ghi_chu": "x"}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Báo giá không sửa trực tiếp%', 'chặn báo giá: ' || coalesce(v_loi, 'không lỗi');
  -- đơn: sửa đầu phiếu + dòng
  perform public.sua_chung_tu(pg_temp.v('dh'), jsonb_build_object('han', current_date + 7, 'ghi_chu', ' Giao trước Tết ', 'dieu_khoan', 'Cọc 50%',
    'chiet_khau', 300, 'chiet_khau_kieu', 'tien',
    'dong', '[{"ten": "Tủ bếp", "so_luong": 3, "don_gia": 1000, "quy_cach": "Ngang 3000"}, {"ten": "Đá", "so_luong": 1, "don_gia": 500, "thue": 10}, {"ten": "Bản lề", "so_luong": 1, "don_gia": 0, "tang": true}]'::jsonb));
  c := public.chi_tiet_chung_tu(pg_temp.v('dh'));
  -- hàng 3500, CK 300, thuế 50 × 3200/3500 = 46 → tổng 3246
  assert (c ->> 'tong_truoc_thue')::numeric = 3500 and (c ->> 'tien_chiet_khau')::numeric = 300 and (c ->> 'tong_tien')::numeric = 3246, 'tổng đơn: ' || (c ->> 'tong_tien');
  assert c ->> 'ghi_chu' = 'Giao trước Tết' and c ->> 'dieu_khoan' = 'Cọc 50%' and (c ->> 'han')::date = current_date + 7, 'đầu phiếu';
  assert jsonb_array_length(c -> 'dong') = 3 and c -> 'dong' -> 0 ->> 'quy_cach' = 'Ngang 3000', 'dòng thay đủ';
  -- không gửi dòng → giữ dòng
  perform public.sua_chung_tu(pg_temp.v('dh'), '{"ghi_chu": null}');
  assert jsonb_array_length(public.chi_tiet_chung_tu(pg_temp.v('dh')) -> 'dong') = 3 and public.chi_tiet_chung_tu(pg_temp.v('dh')) ->> 'ghi_chu' is null, 'không gửi dòng → giữ';
  -- dữ liệu sai
  begin perform public.sua_chung_tu(pg_temp.v('dh'), '{"dong": []}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi = 'Chứng từ phải có ít nhất một dòng hàng', coalesce(v_loi, 'không lỗi');
  begin perform public.sua_chung_tu(pg_temp.v('dh'), '{"dong": [{"ten": "X", "so_luong": 0, "don_gia": 1}]}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1:%', coalesce(v_loi, 'không lỗi');
  begin perform public.sua_chung_tu(pg_temp.v('dh'), '{"chiet_khau": 5000}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Chiết khấu tổng%lớn hơn%', coalesce(v_loi, 'không lỗi');
  assert (public.chi_tiet_chung_tu(pg_temp.v('dh')) ->> 'tong_tien')::numeric = 3246, 'lỗi thì không đổi gì';
  -- hoá đơn từ đơn → đơn không sửa dòng được nữa, đầu phiếu vẫn sửa
  insert into t values ('hd', public.chuyen_chung_tu(pg_temp.v('dh'), null, null, null));
  begin perform public.sua_chung_tu(pg_temp.v('dh'), '{"dong": [{"ten": "X", "so_luong": 1, "don_gia": 1}]}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Đơn đã lập hoá đơn%', coalesce(v_loi, 'không lỗi');
  perform public.sua_chung_tu(pg_temp.v('dh'), '{"ghi_chu": "Đã xuất HĐ"}');
  -- hoá đơn: thu 2000 rồi sửa dòng
  perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 2000}');
  assert public.chi_tiet_chung_tu(pg_temp.v('hd')) ->> 'trang_thai' = 'thu_mot_phan', 'tiền đề: thu một phần';
  perform public.sua_chung_tu(pg_temp.v('hd'), '{"chiet_khau": 0, "dong": [{"ten": "Tủ bếp", "so_luong": 2, "don_gia": 1000}], "ly_do": "Khách bớt hàng theo phụ lục"}');   -- 481: hạ tổng đã thu cần lý do
  c := public.chi_tiet_chung_tu(pg_temp.v('hd'));
  assert (c ->> 'tong_tien')::numeric = 2000 and c ->> 'trang_thai' = 'da_thu', 'hoá đơn tính lại trạng thái: ' || (c ->> 'trang_thai');
  begin perform public.sua_chung_tu(pg_temp.v('hd'), '{"dong": [{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 1000}]}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Tổng mới%nhỏ hơn số đã thu%', coalesce(v_loi, 'không lỗi');
  -- đơn hoàn thành / huỷ
  perform public.doi_trang_thai_chung_tu(pg_temp.v('dh'), 'hoan_thanh');
  begin perform public.sua_chung_tu(pg_temp.v('dh'), '{"ghi_chu": "x"}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Đơn đã hoàn thành%', coalesce(v_loi, 'không lỗi');
end $$;

-- người ngoài thẻ
select pg_temp.la('00000000-0000-0000-0000-000000254002');
do $$ declare v_loi text; begin
  begin perform public.sua_chung_tu(pg_temp.v('hd'), '{"ghi_chu": "x"}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi is not null, 'người ngoài thẻ không sửa được';
end $$;

reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'chung_tu' and ban_ghi_id = pg_temp.v('dh')::text and hanh_dong = 'UPDATE' and truoc ? 'tong_tien'), 'ghi nhật ký';
end $$;

rollback;
