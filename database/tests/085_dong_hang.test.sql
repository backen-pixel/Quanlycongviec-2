-- Kiểm 085: dòng hàng trên thẻ. Người phụ trách (có xem tiền) lưu dòng, giá trị thẻ = tổng sau thuế, lấy mặc định từ danh mục;
-- người tham gia không xem tiền → không đọc / ghi dòng hàng; không đọc thẳng bảng; hàng công ty khác bị chặn; dòng sai bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 01 QH = quản trị HST · 02 QT = quan_tri công ty 1 · 03 NV = nhân viên phụ trách thẻ · 04 N2 = nhân viên tham gia thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000850' || x)::uuid, 'u85' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000085a01', 'h-085', 'H85');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000085c01', '30000000-0000-0000-0000-000000085a01', 'ct85a', 'Công ty 85A'),
  ('10000000-0000-0000-0000-000000085c02', '30000000-0000-0000-0000-000000085a01', 'ct85b', 'Công ty 85B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000000850' || x)::uuid, '30000000-0000-0000-0000-000000085a01', ('00000000-0000-0000-0000-0000000850' || x)::uuid, 'NV85 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000085a01', '20000000-0000-0000-0000-000000085001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000085001', '10000000-0000-0000-0000-000000085c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000085002', '10000000-0000-0000-0000-000000085c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000085003', '10000000-0000-0000-0000-000000085c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000085004', '10000000-0000-0000-0000-000000085c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000085a01' and ma = 'crm';

do $$ begin
  assert (select (chuc_nang ->> 'chung_tu')::boolean from public.module where id = pg_temp.v('crm')), 'CRM HST mới bật chung_tu';
  assert not exists (select 1 from public.module where ma = 'crm' and not coalesce((chuc_nang ->> 'chung_tu')::boolean, false)), 'mọi CRM đã bật';
end $$;

-- QH: hàng chung + hàng riêng công ty 2
select pg_temp.la('00000000-0000-0000-0000-000000085001');
do $$ begin
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000085a01', null, '[{"ma": "TB-01", "ten": "Tủ bếp trên", "don_vi": "m", "gia_ban": 2500000}]');
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000085a01', '10000000-0000-0000-0000-000000085c02', '[{"ma": "B-01", "ten": "Hàng riêng B", "gia_ban": 1}]');
  insert into t select 'tb', id from public.hang_hoa where ma = 'TB-01' and he_sinh_thai_id = '30000000-0000-0000-0000-000000085a01';
  insert into t select 'hb', id from public.hang_hoa where ma = 'B-01' and he_sinh_thai_id = '30000000-0000-0000-0000-000000085a01';
end $$;
reset role;

-- QT: tạo thẻ giao NV, thêm N2 tham gia
select pg_temp.la('00000000-0000-0000-0000-000000085002');
do $$ begin
  insert into t values ('the', public.tao_ban_ghi('10000000-0000-0000-0000-000000085c01', pg_temp.v('crm'),
    '{"tieu_de": "Bếp nhà anh A", "phu_trach_id": "20000000-0000-0000-0000-000000085003"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('the'), array['20000000-0000-0000-0000-000000085004'::uuid]);
end $$;
reset role;

-- NV: lưu dòng (mặc định tên / đơn vị / giá từ danh mục), giá trị thẻ = tổng
select pg_temp.la('00000000-0000-0000-0000-000000085003');
do $$ declare v jsonb; begin
  assert public.luu_dong_ban_ghi(pg_temp.v('the'), jsonb_build_array(
    jsonb_build_object('hang_hoa_id', pg_temp.v('tb'), 'so_luong', 2, 'chiet_khau', 10, 'thue', 8),
    jsonb_build_object('ten', 'Lắp đặt', 'so_luong', 1, 'don_gia', 300000))) = 5160000, 'tổng sau thuế';
  v := public.ds_dong_ban_ghi(pg_temp.v('the'));
  assert jsonb_array_length(v -> 'dong') = 2, '2 dòng';
  assert (v -> 'dong' -> 0 ->> 'ten') = 'Tủ bếp trên' and (v -> 'dong' -> 0 ->> 'don_vi') = 'm' and (v -> 'dong' -> 0 ->> 'ma') = 'TB-01', 'lấy từ danh mục';
  assert (v -> 'dong' -> 0 ->> 'thanh_tien')::numeric = 4500000 and (v -> 'dong' -> 0 ->> 'tien_thue')::numeric = 360000, 'thành tiền, thuế';
  assert (v ->> 'tong_truoc_thue')::numeric = 4800000 and (v ->> 'tong')::numeric = 5160000 and (v ->> 'sua')::boolean, 'tổng';
  assert (public.chi_tiet_ban_ghi(pg_temp.v('the')) ->> 'gia_tri')::numeric = 5160000, 'giá trị thẻ theo dòng hàng';
  -- hàng công ty khác / dòng sai
  begin perform public.luu_dong_ban_ghi(pg_temp.v('the'), jsonb_build_array(jsonb_build_object('hang_hoa_id', pg_temp.v('hb'), 'so_luong', 1)));
    raise exception 'LỖI: hàng công ty khác lọt'; exception when raise_exception then assert sqlerrm like 'Dòng 1:%danh mục%', sqlerrm; end;
  begin perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "x", "so_luong": 0, "don_gia": 1}]');
    raise exception 'LỖI: số lượng 0 lọt'; exception when raise_exception then assert sqlerrm like 'Dòng 1:%', sqlerrm; end;
  begin perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "x", "so_luong": 1, "don_gia": 1, "chiet_khau": 120}]');
    raise exception 'LỖI: chiết khấu 120 lọt'; exception when raise_exception then assert sqlerrm like 'Dòng 1:%', sqlerrm; end;
  -- lỗi giữa chừng không làm mất dòng cũ (cả lô huỷ)
  assert jsonb_array_length(public.ds_dong_ban_ghi(pg_temp.v('the')) -> 'dong') = 2, 'dòng cũ còn nguyên';
  -- không đọc thẳng bảng
  begin perform 1 from public.ban_ghi_dong; raise exception 'LỖI: đọc thẳng bảng'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- N2: tham gia (xem / sửa thẻ được) nhưng không xem tiền → chặn
select pg_temp.la('00000000-0000-0000-0000-000000085004');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('the'), 'sua'), 'N2 sửa được thẻ';
  begin perform public.ds_dong_ban_ghi(pg_temp.v('the')); raise exception 'LỖI: N2 đọc dòng hàng'; exception when insufficient_privilege then null; end;
  begin perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[]'); raise exception 'LỖI: N2 ghi dòng hàng'; exception when insufficient_privilege then null; end;
end $$;
reset role;

do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'ban_ghi_dong' and hanh_dong = 'XEM' and ban_ghi_id = pg_temp.v('the')::text) >= 2, 'ghi nhật ký XEM';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_nhay_cam' and hanh_dong = 'UPDATE' and ban_ghi_id = pg_temp.v('the')::text), 'nhật ký đổi giá trị';
end $$;

rollback;
