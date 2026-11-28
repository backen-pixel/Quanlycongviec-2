-- Kiểm 065: hàng hoá chung (HST) / riêng (công ty). Quản trị HST ghi hàng chung; quan_tri công ty ghi hàng riêng công ty mình,
-- không ghi hàng chung, không ghi công ty khác; nhân viên chỉ đọc; công ty khác không thấy hàng riêng; HST khác không thấy gì.
-- Nhập theo mã không nhân đôi; nhóm theo tên tự tạo; sửa theo id; mã trùng / sai bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · QT = quan_tri công ty 1 · NV = nhân viên công ty 1 · B = quan_tri công ty 2 · X = quan_tri công ty HST khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000650' || x)::uuid, 'u65' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000065a01', 'h-065', 'H65'), ('30000000-0000-0000-0000-000000065a02', 'h-065b', 'H65b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000065c01', '30000000-0000-0000-0000-000000065a01', 'ct65a', 'Công ty 65A'),
  ('10000000-0000-0000-0000-000000065c02', '30000000-0000-0000-0000-000000065a01', 'ct65b', 'Công ty 65B'),
  ('10000000-0000-0000-0000-000000065c03', '30000000-0000-0000-0000-000000065a02', 'ct65x', 'Công ty 65X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000065001', '30000000-0000-0000-0000-000000065a01', '00000000-0000-0000-0000-000000065001', 'QH 65', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065002', '30000000-0000-0000-0000-000000065a01', '00000000-0000-0000-0000-000000065002', 'QT 65', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065003', '30000000-0000-0000-0000-000000065a01', '00000000-0000-0000-0000-000000065003', 'NV 65', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065004', '30000000-0000-0000-0000-000000065a01', '00000000-0000-0000-0000-000000065004', 'B 65', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065005', '30000000-0000-0000-0000-000000065a02', '00000000-0000-0000-0000-000000065005', 'X 65', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000065a01', '20000000-0000-0000-0000-000000065001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000065001', '10000000-0000-0000-0000-000000065c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065002', '10000000-0000-0000-0000-000000065c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065003', '10000000-0000-0000-0000-000000065c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065004', '10000000-0000-0000-0000-000000065c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065005', '10000000-0000-0000-0000-000000065c03', 'quan_tri', '2024-01-01');

do $$ begin
  assert exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000065a01' and vai_tro = 'quan_tri' and quyen = 'hang_hoa.quan_ly'),
    'HST mới: quan_tri có sẵn hang_hoa.quan_ly';
end $$;

-- ── QH: ghi hàng chung, nhóm tự tạo theo tên ──
select pg_temp.la('00000000-0000-0000-0000-000000065001');
do $$ begin
  assert public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', null,
    '[{"ma": "TB-01", "ten": "Tủ bếp trên", "don_vi": "m", "gia_ban": 2500000, "nhom": "Tủ bếp"},
      {"ma": "PK-01", "ten": "Bản lề giảm chấn", "gia_ban": 45000, "nhom": "Phụ kiện"}]') = 2, 'QH thêm 2 hàng chung';
  assert (select count(*) from public.hang_hoa_nhom where he_sinh_thai_id = '30000000-0000-0000-0000-000000065a01') = 2, '2 nhóm tự tạo';
  assert (select don_vi from public.hang_hoa where ma = 'PK-01' and cong_ty_id is null) = 'cái', 'đơn vị mặc định';
  -- nhập lại cùng mã → sửa, không nhân đôi; nhóm viết khác hoa thường vẫn là nhóm cũ
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', null, '[{"ma": "TB-01", "ten": "Tủ bếp trên MDF", "gia_ban": 2600000, "nhom": "TỦ BẾP"}]');
  assert (select count(*) from public.hang_hoa where he_sinh_thai_id = '30000000-0000-0000-0000-000000065a01') = 2, 'không nhân đôi';
  assert (select ten || ':' || gia_ban from public.hang_hoa where ma = 'TB-01') = 'Tủ bếp trên MDF:2600000', 'đã sửa theo mã';
  assert (select count(*) from public.hang_hoa_nhom where he_sinh_thai_id = '30000000-0000-0000-0000-000000065a01') = 2, 'nhóm không nhân đôi';
  -- mã trùng trong lô / mã sai / giá âm bị chặn
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', null, '[{"ma": "A1", "ten": "x"}, {"ma": "a1", "ten": "y"}]');
    raise exception 'LỖI: mã trùng lọt'; exception when raise_exception then assert sqlerrm like '%trùng%', sqlerrm; end;
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', null, '[{"ma": "có dấu", "ten": "x"}]');
    raise exception 'LỖI: mã sai lọt'; exception when raise_exception then assert sqlerrm like 'Dòng 1:%', sqlerrm; end;
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', null, '[{"ma": "Z1", "ten": "x", "gia_ban": -1}]');
    raise exception 'LỖI: giá âm lọt'; exception when raise_exception then assert sqlerrm like 'Dòng 1:%', sqlerrm; end;
end $$;
reset role;

-- ── QT: không ghi hàng chung; ghi hàng riêng công ty 1 (dùng lại nhóm chung theo tên); không ghi công ty 2 ──
select pg_temp.la('00000000-0000-0000-0000-000000065002');
do $$ declare v uuid; begin
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', null, '[{"ma": "X", "ten": "x"}]');
    raise exception 'LỖI: QT ghi được hàng chung'; exception when insufficient_privilege then null; end;
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', '10000000-0000-0000-0000-000000065c02', '[{"ma": "X", "ten": "x"}]');
    raise exception 'LỖI: QT ghi được công ty 2'; exception when insufficient_privilege then null; end;
  -- công ty 1 nhưng khai HST khác → chặn
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a02', '10000000-0000-0000-0000-000000065c01', '[{"ma": "X", "ten": "x"}]');
    raise exception 'LỖI: lệch HST lọt'; exception when insufficient_privilege then null; end;
  -- cùng mã TB-01 với hàng chung vẫn được (khác phạm vi)
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', '10000000-0000-0000-0000-000000065c01',
    '[{"ma": "TB-01", "ten": "Tủ bếp riêng A", "nhom": "Tủ bếp"}]');
  select id into v from public.hang_hoa where cong_ty_id = '10000000-0000-0000-0000-000000065c01';
  assert (select n.cong_ty_id is null from public.hang_hoa h join public.hang_hoa_nhom n on n.id = h.nhom_id where h.id = v), 'dùng lại nhóm chung';
  assert (select count(*) from public.hang_hoa) = 3, 'QT thấy 2 chung + 1 riêng';
  -- sửa theo id (đổi mã), tắt dùng
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', '10000000-0000-0000-0000-000000065c01',
    jsonb_build_array(jsonb_build_object('id', v, 'ma', 'TB-01A', 'ten', 'Tủ bếp riêng A', 'dang_dung', false)));
  assert (select ma || ':' || dang_dung || ':' || (nhom_id is null) from public.hang_hoa where id = v) = 'TB-01A:false:true', 'sửa theo id';
  -- id của hàng chung không sửa được qua phạm vi công ty
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', '10000000-0000-0000-0000-000000065c01',
      jsonb_build_array(jsonb_build_object('id', (select id from public.hang_hoa where ma = 'PK-01'), 'ma', 'PK-01', 'ten', 'hack')));
    raise exception 'LỖI: sửa hàng chung qua phạm vi công ty'; exception when raise_exception then assert sqlerrm like '%phạm vi%', sqlerrm; end;
  -- không ghi thẳng bảng
  begin insert into public.hang_hoa (he_sinh_thai_id, ma, ten) values ('30000000-0000-0000-0000-000000065a01', 'T', 't');
    raise exception 'LỖI: ghi thẳng bảng'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── NV: đọc 3, không ghi ──
select pg_temp.la('00000000-0000-0000-0000-000000065003');
do $$ begin
  assert (select count(*) from public.hang_hoa) = 3, 'NV thấy chung + riêng công ty mình';
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000065a01', '10000000-0000-0000-0000-000000065c01', '[{"ma": "X", "ten": "x"}]');
    raise exception 'LỖI: NV ghi được'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── B (công ty 2): chỉ thấy hàng chung, nhóm chung ──
select pg_temp.la('00000000-0000-0000-0000-000000065004');
do $$ begin
  assert (select count(*) from public.hang_hoa) = 2, 'công ty 2 không thấy hàng riêng công ty 1';
  assert (select count(*) from public.hang_hoa where cong_ty_id is not null) = 0, 'không thấy hàng riêng';
end $$;
reset role;

-- ── X (HST khác): không thấy gì ──
select pg_temp.la('00000000-0000-0000-0000-000000065005');
do $$ begin
  assert (select count(*) from public.hang_hoa) = 0 and (select count(*) from public.hang_hoa_nhom) = 0, 'HST khác không thấy';
end $$;
reset role;

rollback;
