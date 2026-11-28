-- Kiểm 250: dòng hàng có nhóm / quy cách / hệ số / hàng tặng / khoá thành tiền — tính tiền đúng, giá trị thẻ = tổng, đọc lại đủ trường,
--   báo giá chụp đủ trường và tổng khớp, chặn hệ số ≤ 0 / khoá âm / nhóm quá dài. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000250001', 'u250@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000250a01', 'h-250', 'H250');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000250c01', '30000000-0000-0000-0000-000000250a01', 'ct250', 'Công ty 250');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id = '10000000-0000-0000-0000-000000250c01' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000250001', '30000000-0000-0000-0000-000000250a01', '00000000-0000-0000-0000-000000250001', 'NV 250', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
values ('20000000-0000-0000-0000-000000250001', '10000000-0000-0000-0000-000000250c01', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000250a01', '20000000-0000-0000-0000-000000250001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000250a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000250001');
do $$ declare d jsonb; v_tong numeric; v_bg uuid; c jsonb; v_loi text; begin
  insert into t values ('c1', public.tao_ban_ghi('10000000-0000-0000-0000-000000250c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 250"}'));
  v_tong := public.luu_dong_ban_ghi(pg_temp.v('c1'), '[
    {"ten": "Tủ bếp dưới", "nhom": "I. TỦ BẾP", "quy_cach": "Ngang 3650 × Cao 720", "don_vi": "m", "so_luong": 2, "don_gia": 1000, "chiet_khau": 10},
    {"ten": "Tủ bếp trên", "nhom": "I. TỦ BẾP", "so_luong": 2, "don_gia": 1000, "he_so": 1.5},
    {"ten": "Bản lề hỗ trợ", "nhom": "II. PHỤ KIỆN", "so_luong": 1, "don_gia": 500, "tang": true},
    {"ten": "Đá ốp", "nhom": "II. PHỤ KIỆN", "so_luong": 3, "don_gia": 411, "chiet_khau": 35, "thue": 10, "thanh_tien_khoa": 1234}
  ]');
  -- 1800 + 3000 + 0 + 1234 + thuế 123 = 6157
  assert v_tong = 6157, 'tổng sau thuế: ' || v_tong;
  d := public.ds_dong_ban_ghi(pg_temp.v('c1'));
  assert (d -> 'dong' -> 0 ->> 'thanh_tien')::numeric = 1800 and d -> 'dong' -> 0 ->> 'nhom' = 'I. TỦ BẾP' and d -> 'dong' -> 0 ->> 'quy_cach' = 'Ngang 3650 × Cao 720', 'dòng thường + nhóm + quy cách';
  assert (d -> 'dong' -> 1 ->> 'thanh_tien')::numeric = 3000 and (d -> 'dong' -> 1 ->> 'he_so')::numeric = 1.5, 'hệ số';
  assert (d -> 'dong' -> 2 ->> 'thanh_tien')::numeric = 0 and (d -> 'dong' -> 2 ->> 'tang')::boolean, 'hàng tặng = 0';
  assert (d -> 'dong' -> 3 ->> 'thanh_tien')::numeric = 1234 and (d -> 'dong' -> 3 ->> 'tien_thue')::numeric = 123 and (d -> 'dong' -> 3 ->> 'thanh_tien_khoa')::numeric = 1234, 'khoá thành tiền + thuế theo số khoá';
  assert (d ->> 'tong')::numeric = 6157, 'tổng đọc lại';
  -- báo giá chụp đủ trường, tổng khớp
  v_bg := public.tao_bao_gia(pg_temp.v('c1'));
  c := public.chi_tiet_chung_tu(v_bg);
  assert (c ->> 'tong_tien')::numeric = 6157, 'tổng báo giá: ' || (c ->> 'tong_tien');
  assert c -> 'dong' -> 3 ->> 'nhom' = 'II. PHỤ KIỆN' and (c -> 'dong' -> 2 ->> 'tang')::boolean and (c -> 'dong' -> 1 ->> 'he_so')::numeric = 1.5
     and (c -> 'dong' -> 3 ->> 'thanh_tien_khoa')::numeric = 1234 and c -> 'dong' -> 0 ->> 'quy_cach' is not null, 'báo giá chụp đủ trường';
  -- đơn hàng từ báo giá giữ nguyên
  assert (select (public.chi_tiet_chung_tu(public.chuyen_chung_tu(v_bg)) ->> 'tong_tien')::numeric) = 6157, 'đơn hàng giữ tổng';
  -- chặn dữ liệu sai
  begin perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "X", "so_luong": 1, "don_gia": 1, "he_so": 0}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn hệ số 0: ' || coalesce(v_loi, 'không lỗi');
  begin perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "X", "so_luong": 1, "don_gia": 1, "thanh_tien_khoa": -5}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn khoá âm';
  begin perform public.luu_dong_ban_ghi(pg_temp.v('c1'), jsonb_build_array(jsonb_build_object('ten', 'X', 'so_luong', 1, 'don_gia', 1, 'nhom', repeat('a', 201)))); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn nhóm quá dài';
  begin perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "X", "so_luong": 1, "don_gia": 1, "tang": "co"}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn tang sai kiểu';
  -- dòng cũ không có trường mới vẫn tính như trước
  assert public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "Cũ", "so_luong": 3, "don_gia": 1000, "chiet_khau": 10, "thue": 8}]') = 2916, 'cách gọi cũ: 2700 + 216';
end $$;
reset role;
-- giá trị thẻ = tổng lần lưu cuối (bảng nhạy cảm chỉ đọc được ngoài vai người dùng)
do $$ begin assert (select gia_tri from public.ban_ghi_nhay_cam where ban_ghi_id = pg_temp.v('c1')) = 2916, 'giá trị thẻ = tổng'; end $$;

rollback;
