-- Kiểm 010: thuế TNCN, người phụ thuộc, vùng lương tối thiểu. Chạy rồi ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- ── Tính thuế: số tay đối chiếu ──
do $$ begin
  -- 2026: 40tr, 1 NPT → giảm trừ 21,7tr → TNTT 18,3tr → 10tr×5% + 8,3tr×10% = 1.330.000
  assert (public.tinh_thue_tncn(40000000, 1, 'luy_tien', '2026-03-01') ->> 'thue')::numeric = 1330000, '2026: 40tr 1 NPT';
  -- 2025 (biểu 7 bậc): 40tr, 1 NPT → 15,4tr → TNTT 24,6tr → 250k + 500k + 1,2tr + 1,32tr = 3.270.000
  assert (public.tinh_thue_tncn(40000000, 1, 'luy_tien', '2025-06-01') ->> 'thue')::numeric = 3270000, '2025: 40tr 1 NPT';
  assert (public.tinh_thue_tncn(15000000, 0, 'luy_tien', '2026-03-01') ->> 'thue')::numeric = 0, 'dưới mức giảm trừ: 0';
  -- bậc cuối không giới hạn: TNTT 200tr → 0,5 + 2 + 6 + 12 + 35 = 55,5tr
  assert (public.tinh_thue_tncn(215500000, 0, 'luy_tien', '2026-03-01') ->> 'thue')::numeric = 55500000, '2026: bậc 5';
  assert jsonb_array_length(public.tinh_thue_tncn(215500000, 0, 'luy_tien', '2026-03-01') -> 'bac') = 5, 'đủ 5 bậc';
  assert (public.tinh_thue_tncn(5000000, 3, 'khau_tru', '2026-03-01') ->> 'thue')::numeric = 500000, 'khấu trừ 10%, không giảm trừ';
  assert (public.tinh_thue_tncn(5000000, 0, 'khong_cu_tru', '2026-03-01') ->> 'thue')::numeric = 1000000, 'không cư trú 20%';
  begin
    perform public.tinh_thue_tncn(-1, 0);
    raise exception 'LỖI: nhận thu nhập âm';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000010a01', 'ns10@t.local'),
  ('00000000-0000-0000-0000-000000010a02', 'nv10@t.local'),
  ('00000000-0000-0000-0000-000000010a03', 'nv10b@t.local'),
  ('00000000-0000-0000-0000-000000010a04', 'ngoai10@t.local');
insert into public.he_sinh_thai (id, ma, ten) values
  ('30000000-0000-0000-0000-000000010a01', 'h-010', 'H10'),
  ('30000000-0000-0000-0000-000000010a02', 'h-010b', 'H10b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000010a01', '30000000-0000-0000-0000-000000010a01', 'A10', 'A10', 3),
  ('10000000-0000-0000-0000-000000010a02', '30000000-0000-0000-0000-000000010a02', 'B10', 'B10', 1);
insert into public.khu_vuc (id, cong_ty_id, ten, vung_luong) values
  ('40000000-0000-0000-0000-000000010a01', '10000000-0000-0000-0000-000000010a01', 'HN', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten) values
  ('20000000-0000-0000-0000-000000010a01', '30000000-0000-0000-0000-000000010a01', '00000000-0000-0000-0000-000000010a01', '10-NS'),
  ('20000000-0000-0000-0000-000000010a02', '30000000-0000-0000-0000-000000010a01', '00000000-0000-0000-0000-000000010a02', '10-NV'),
  ('20000000-0000-0000-0000-000000010a03', '30000000-0000-0000-0000-000000010a01', '00000000-0000-0000-0000-000000010a03', '10-NVB'),
  ('20000000-0000-0000-0000-000000010a04', '30000000-0000-0000-0000-000000010a02', '00000000-0000-0000-0000-000000010a04', '10-NGOAI');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, khu_vuc_id) values
  ('20000000-0000-0000-0000-000000010a01', '10000000-0000-0000-0000-000000010a01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000010a02', '10000000-0000-0000-0000-000000010a01', 'nhan_vien', '2024-01-01', '40000000-0000-0000-0000-000000010a01'),
  ('20000000-0000-0000-0000-000000010a03', '10000000-0000-0000-0000-000000010a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000010a04', '10000000-0000-0000-0000-000000010a02', 'quan_tri', '2024-01-01', null);

-- ── Nhân sự: hồ sơ thuế + người phụ thuộc ──
select pg_temp.la('00000000-0000-0000-0000-000000010a01');
do $$ declare v_id uuid; v jsonb; begin
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000010a02',
    '{"luong": 5000000, "muc_dong_bhxh": 6000000, "ma_so_thue": "001090000001", "cach_tinh_thue": "luy_tien", "nam_uy_quyen_qtt": 2025}');
  v_id := public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a02', null,
    '{"ho_ten": "Con A", "quan_he": "con", "so_dinh_danh": "001200000001", "giam_tru_tu": "2024-03-15"}');
  perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a02', null,
    '{"ho_ten": "Mẹ", "quan_he": "cha_me", "giam_tru_tu": "2023-01-01", "giam_tru_den": "2023-12-10"}');

  -- cùng người, cùng thời gian, nhân viên khác → chặn
  begin
    perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a03', null,
      '{"ho_ten": "Con A", "quan_he": "con", "so_dinh_danh": "001200000001", "giam_tru_tu": "2025-01-01"}');
    raise exception 'LỖI: một người phụ thuộc giảm trừ cho hai người';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- kết thúc ở hồ sơ cũ rồi chuyển sang người kia: được
  perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a02', v_id,
    '{"ho_ten": "Con A", "quan_he": "con", "so_dinh_danh": "001200000001", "giam_tru_tu": "2024-03-01", "giam_tru_den": "2024-12-01"}');
  perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a03', null,
    '{"ho_ten": "Con A", "quan_he": "con", "so_dinh_danh": "001200000001", "giam_tru_tu": "2025-01-01"}');

  v := public.xem_thue('20000000-0000-0000-0000-000000010a02');
  assert (v ->> 'vung')::int = 1, 'vùng lấy theo khu vực (1), không theo công ty (3)';
  assert (v ->> 'luong_toi_thieu')::numeric = 5310000, 'lương tối thiểu vùng I hiện hành';
  assert (v ->> 'luong_duoi_toi_thieu')::boolean, 'cảnh báo lương dưới tối thiểu vùng';
  assert not (v ->> 'bhxh_duoi_toi_thieu')::boolean, 'BHXH 6tr không dưới';
  assert jsonb_array_length(v -> 'nguoi_phu_thuoc') = 2, 'thấy 2 người phụ thuộc';
  assert (select x ->> 'giam_tru_tu' from jsonb_array_elements(v -> 'nguoi_phu_thuoc') x where x ->> 'ho_ten' = 'Con A') = '2024-03-01', 'tháng giảm trừ về ngày 1';
  assert (select x ->> 'giam_tru_den' from jsonb_array_elements(v -> 'nguoi_phu_thuoc') x where x ->> 'ho_ten' = 'Mẹ') = '2023-12-31', 'tháng kết thúc về ngày cuối tháng';
  assert not (v -> 'nguoi_phu_thuoc' -> 0) ? 'he_sinh_thai_id', 'không trả cột nội bộ';
  assert (v ->> 'so_npt_thang_nay')::int = 0, 'cả hai đã hết giảm trừ';
  assert (public.xem_thue('20000000-0000-0000-0000-000000010a03') ->> 'vung')::int = 3, 'không có khu vực → vùng công ty';
end $$;
reset role;

do $$ begin
  assert not exists (select 1 from public.nhat_ky where bang = 'nguoi_phu_thuoc' and (sau::text like '%Con A%' or sau::text like '%001200000001%')),
    'nhật ký không chép tên / số định danh người thân';
  assert exists (select 1 from public.nhat_ky where bang = 'thue' and hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000010a02'),
    'xem thuế được ghi nhật ký';
  assert '010_thue_tncn' in (select ten from public.schema_migrations) and '009_module_luong' in (select ten from public.schema_migrations), 'sổ migration';
end $$;

-- ── Nhân viên: xem của mình, không sửa, không xem người khác, không chạm bảng ──
select pg_temp.la('00000000-0000-0000-0000-000000010a02');
do $$ begin
  assert jsonb_array_length(public.xem_thue('20000000-0000-0000-0000-000000010a02') -> 'nguoi_phu_thuoc') = 2, 'tự xem hồ sơ thuế mình';
  begin
    perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a02', null, '{"ho_ten": "X", "quan_he": "con", "giam_tru_tu": "2026-01-01"}');
    raise exception 'LỖI: nhân viên tự thêm người phụ thuộc';
  exception when insufficient_privilege then null; end;
  begin
    perform public.xem_thue('20000000-0000-0000-0000-000000010a03');
    raise exception 'LỖI: xem thuế đồng nghiệp';
  exception when insufficient_privilege then null; end;
  begin
    perform 1 from public.nguoi_phu_thuoc;
    raise exception 'LỖI: đọc thẳng bảng người phụ thuộc';
  exception when insufficient_privilege then null; end;
  begin
    update public.luong_toi_thieu_vung set muc_thang = 1;
    raise exception 'LỖI: client sửa lương tối thiểu vùng';
  exception when insufficient_privilege then null; end;
  begin
    update public.khu_vuc set vung_luong = 2 where id = '40000000-0000-0000-0000-000000010a01';
    if found then raise exception 'LỖI: nhân viên đổi vùng khu vực'; end if;
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Hệ sinh thái khác: không thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000010a04');
do $$ begin
  begin
    perform public.xem_thue('20000000-0000-0000-0000-000000010a02');
    raise exception 'LỖI: HST khác xem thuế';
  exception when insufficient_privilege then null; end;
  begin
    perform public.xoa_nguoi_phu_thuoc('20000000-0000-0000-0000-000000010a02', (select null::uuid));
    raise exception 'LỖI: HST khác xoá người phụ thuộc';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Ẩn danh hoá → xoá định danh người thân ──
update public.nhan_vien set da_an_danh_luc = now() where id = '20000000-0000-0000-0000-000000010a02';
do $$ begin
  assert not exists (select 1 from public.nguoi_phu_thuoc where nhan_vien_id = '20000000-0000-0000-0000-000000010a02'
                     and (ho_ten <> 'Đã ẩn danh' or so_dinh_danh is not null)), 'ẩn danh xoá tên + số định danh người thân';
  assert (select count(*) from public.nguoi_phu_thuoc where nhan_vien_id = '20000000-0000-0000-0000-000000010a02') = 2, 'giữ dòng để đối chiếu thuế';
end $$;

\echo TAT CA KIEM DAT
rollback;
