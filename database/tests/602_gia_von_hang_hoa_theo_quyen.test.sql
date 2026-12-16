-- Kiểm 602 (T-454 PR-3): giá vốn hàng hoá chỉ đọc theo quyền. Select thẳng cột gia_von / select * bị từ chối với mọi người dùng;
--   cửa gia_von_hang_hoa trả giá vốn cho người có crm.xem_nhay_cam, thu_mua.xem hoặc hang_hoa.quan_ly ở công ty (kể cả quản trị HST),
--   null cho người khác, cho sai cặp HST–công ty, cho công ty khác (chéo công ty) và cho người đã nghỉ; mỗi lần trả ghi 1 dòng nhật ký XEM.
--   Hàm DEFINER vẫn chép giá vốn hàng hoá vào dòng hàng (luồng 258 không hỏng). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlstate || ' ' || sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 THỢ (A, tho_xuong) · 02 SALE (A, nhan_vien: crm.xem_nhay_cam phạm vi cá nhân) · 03 MUA (A, mua_hang: thu_mua.xem)
-- 04 QT B (quan_tri B) · 05 ĐÃ NGHỈ (A nhan_vien, den_ngay đã qua) · 06 QT A · 07 THỦ KHO (A, thu_kho: kho.xem, không thu_mua.xem)
-- 08 QUẢN TRỊ HST (không là thành viên công ty nào)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006020' || x)::uuid, 'u602' || x || '@t.local'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000602a01', 'h-602', 'H602'), ('30000000-0000-0000-0000-000000602a02', 'h-602b', 'H602b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000602c01', '30000000-0000-0000-0000-000000602a01', 'a602', 'A 602'),
  ('10000000-0000-0000-0000-000000602c02', '30000000-0000-0000-0000-000000602a01', 'b602', 'B 602');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.he_sinh_thai_id = '30000000-0000-0000-0000-000000602a01' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006020' || x)::uuid, '30000000-0000-0000-0000-000000602a01', ('00000000-0000-0000-0000-0000006020' || x)::uuid, 'NV 602-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000602001', '10000000-0000-0000-0000-000000602c01', 'tho_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000602002', '10000000-0000-0000-0000-000000602c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000602003', '10000000-0000-0000-0000-000000602c01', 'mua_hang', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000602004', '10000000-0000-0000-0000-000000602c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000602005', '10000000-0000-0000-0000-000000602c01', 'nhan_vien', '2024-01-01', current_date - 1),
  ('20000000-0000-0000-0000-000000602006', '10000000-0000-0000-0000-000000602c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000602007', '10000000-0000-0000-0000-000000602c01', 'thu_kho', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000602a01', '20000000-0000-0000-0000-000000602008');

insert into public.hang_hoa (id, he_sinh_thai_id, cong_ty_id, ma, ten, gia_ban, gia_von) values
  ('70000000-0000-0000-0000-000000602e01', '30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01', 'A1', 'Hàng riêng A', 2000000, 1200000),
  ('70000000-0000-0000-0000-000000602e02', '30000000-0000-0000-0000-000000602a01', null, 'C1', 'Hàng chung', 900000, 500000),
  ('70000000-0000-0000-0000-000000602e03', '30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c02', 'B1', 'Hàng riêng B', 700000, 300000);

-- 1. Thợ: vẫn đọc hàng bình thường (giá bán), không đọc được giá vốn bằng select thẳng, cửa trả null
select pg_temp.la('00000000-0000-0000-0000-000000602001');
do $$ declare n int; v_loi text; begin
  select count(*) into n from public.hang_hoa where he_sinh_thai_id = '30000000-0000-0000-0000-000000602a01' and gia_ban > 0;
  assert n = 2, '1a thợ đọc 2 hàng (riêng A + chung): ' || n;
  v_loi := pg_temp.loi('select gia_von from public.hang_hoa');
  assert v_loi like '42501%', '1b thợ select gia_von phải bị chặn: ' || coalesce(v_loi, 'không lỗi');
  v_loi := pg_temp.loi('select * from public.hang_hoa');
  assert v_loi like '42501%', '1c thợ select * phải bị chặn: ' || coalesce(v_loi, 'không lỗi');
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01') is null, '1d thợ: cửa trả null';
end $$;
reset role;

-- 2. Thủ kho (kho.xem, không thu_mua.xem): cửa trả null, select thẳng bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000602007');
do $$ declare v_loi text; begin
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01') is null, '2a thủ kho: cửa trả null';
  v_loi := pg_temp.loi('select gia_von from public.hang_hoa');
  assert v_loi like '42501%', '2b thủ kho select gia_von phải bị chặn: ' || coalesce(v_loi, 'không lỗi');
end $$;
reset role;

-- 3. Sale (crm.xem_nhay_cam phạm vi cá nhân): đọc qua cửa; select thẳng vẫn bị chặn; HST lệch / công ty khác → null
select pg_temp.la('00000000-0000-0000-0000-000000602002');
do $$ declare v jsonb; v_loi text; begin
  v := public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01');
  assert v = '{"70000000-0000-0000-0000-000000602e01": 1200000, "70000000-0000-0000-0000-000000602e02": 500000}'::jsonb, '3a sale: ' || coalesce(v::text, 'null');
  v_loi := pg_temp.loi('select gia_von from public.hang_hoa');
  assert v_loi like '42501%', '3b sale select thẳng gia_von vẫn bị chặn: ' || coalesce(v_loi, 'không lỗi');
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a02', '10000000-0000-0000-0000-000000602c01') is null, '3c HST lệch → null';
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c02') is null, '3d chéo công ty: sale A hỏi B → null';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'hang_hoa' and ban_ghi_id = 'gia_von' and hanh_dong = 'XEM'
          and nguoi = '00000000-0000-0000-0000-000000602002') = 1, '3e sale: đúng 1 dòng nhật ký XEM (lần trả null không ghi)';
end $$;

-- 4. Mua hàng (thu_mua.xem)
select pg_temp.la('00000000-0000-0000-0000-000000602003');
do $$ begin
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01') ? '70000000-0000-0000-0000-000000602e01', '4 mua hàng đọc được';
end $$;
reset role;

-- 5. Chéo công ty: quản trị B không lấy được A; ở B thấy hàng chung + riêng B, không thấy riêng A
select pg_temp.la('00000000-0000-0000-0000-000000602004');
do $$ declare v jsonb; begin
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01') is null, '5a QT B hỏi A → null';
  v := public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c02');
  assert v = '{"70000000-0000-0000-0000-000000602e02": 500000, "70000000-0000-0000-0000-000000602e03": 300000}'::jsonb, '5b QT B ở B: ' || coalesce(v::text, 'null');
end $$;
reset role;

-- 6. Đã nghỉ việc ở A → null
select pg_temp.la('00000000-0000-0000-0000-000000602005');
do $$ begin
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01') is null, '6 đã nghỉ → null';
end $$;
reset role;

-- 7. Quản trị HST (không là thành viên công ty): đọc được ở mọi công ty trong HST của mình
select pg_temp.la('00000000-0000-0000-0000-000000602008');
do $$ begin
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c01') ? '70000000-0000-0000-0000-000000602e01', '7a QT HST đọc A';
  assert public.gia_von_hang_hoa('30000000-0000-0000-0000-000000602a01', '10000000-0000-0000-0000-000000602c02') ? '70000000-0000-0000-0000-000000602e03', '7b QT HST đọc B';
end $$;
reset role;

-- 8. Quyền: anon không gọi được cửa; authenticated không có quyền cột gia_von, vẫn đọc gia_ban; không ai ghi thẳng bảng
do $$ begin
  assert not has_function_privilege('anon', 'public.gia_von_hang_hoa(uuid, uuid)', 'execute'), '8a anon không gọi cửa';
  assert not has_column_privilege('authenticated', 'public.hang_hoa', 'gia_von', 'select'), '8b authenticated không select cột gia_von';
  assert has_column_privilege('authenticated', 'public.hang_hoa', 'gia_ban', 'select'), '8c authenticated vẫn select gia_ban';
  assert not has_table_privilege('anon', 'public.hang_hoa', 'select'), '8d anon không đọc bảng';
  assert not has_table_privilege('authenticated', 'public.hang_hoa', 'insert, update, delete'), '8e authenticated không ghi thẳng bảng';
end $$;

-- 9. Hàm DEFINER vẫn chép giá vốn: QT A thêm dòng hàng từ hàng hoá, không gửi gia_von → lấy 1200000 (258)
select pg_temp.la('00000000-0000-0000-0000-000000602006');
do $$ declare v_the uuid; d jsonb; begin
  v_the := public.tao_ban_ghi('10000000-0000-0000-0000-000000602c01',
    (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000602a01' and ma = 'crm'), '{"tieu_de": "Thẻ 602"}');
  perform public.luu_dong_ban_ghi(v_the, jsonb_build_array(jsonb_build_object('hang_hoa_id', '70000000-0000-0000-0000-000000602e01', 'so_luong', 1)));
  d := public.ds_dong_ban_ghi(v_the);
  assert (d -> 'dong' -> 0 ->> 'gia_von')::numeric = 1200000, '9 dòng hàng vẫn chép giá vốn hàng hoá';
end $$;
reset role;

-- 10. Soát vòng 1 PR-3 (hợp đồng máy chủ mà màn sửa chứng từ dựa vào): sửa đơn hàng, thêm dòng từ hàng hoá
--   KHÔNG có khoá gia_von (người không có quyền xem giá vốn danh mục — giao diện dongSuaChungTu không gửi khoá) → lấy giá vốn hàng hoá 1200000;
--   có khoá gia_von = null (cố ý xoá) → null; dòng cũ gửi lại khoá gia_von của chính nó → giữ nguyên.
--   Chéo công ty: thêm hàng riêng B vào đơn của A (không khoá gia_von) → chặn, không chép được giá vốn hàng của B.
select pg_temp.la('00000000-0000-0000-0000-000000602006');
do $$ declare v_the uuid; v_bg uuid; v_dh uuid; c jsonb; v_cu jsonb; v_loi text; begin
  v_the := public.tao_ban_ghi('10000000-0000-0000-0000-000000602c01',
    (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000602a01' and ma = 'crm'), '{"tieu_de": "Thẻ 602 sửa đơn"}');
  perform public.luu_dong_ban_ghi(v_the, '[{"ten": "Lắp đặt", "so_luong": 1, "don_gia": 500000, "gia_von": 200000}]');
  v_bg := public.tao_bao_gia(v_the, null, null, null, 0, 'tien');
  v_dh := public.chuyen_chung_tu(v_bg, null, null, null);
  v_cu := public.chi_tiet_chung_tu(v_dh) -> 'dong' -> 0;   -- dòng cũ như màn sửa nhận được (có khoá gia_von)
  assert (v_cu ->> 'gia_von')::numeric = 200000, '10 tiền đề: dòng cũ có giá vốn 200000';
  -- (a) dòng mới không có khoá gia_von → giá vốn hàng hoá
  perform public.sua_chung_tu(v_dh, jsonb_build_object('dong', jsonb_build_array(
    jsonb_build_object('ten', v_cu ->> 'ten', 'so_luong', 1, 'don_gia', 500000, 'gia_von', v_cu -> 'gia_von'),
    jsonb_build_object('hang_hoa_id', '70000000-0000-0000-0000-000000602e01', 'ten', 'Hàng riêng A', 'so_luong', 1, 'don_gia', 2000000))));
  c := public.chi_tiet_chung_tu(v_dh);
  assert (c -> 'dong' -> 0 ->> 'gia_von')::numeric = 200000, '10a dòng cũ giữ giá vốn: ' || coalesce(c -> 'dong' -> 0 ->> 'gia_von', 'null');
  assert (c -> 'dong' -> 1 ->> 'gia_von')::numeric = 1200000, '10a dòng mới không khoá gia_von lấy giá vốn hàng hoá: ' || coalesce(c -> 'dong' -> 1 ->> 'gia_von', 'null');
  -- (b) dòng mới có khoá gia_von = null (cố ý) → null
  perform public.sua_chung_tu(v_dh, jsonb_build_object('dong', jsonb_build_array(
    jsonb_build_object('hang_hoa_id', '70000000-0000-0000-0000-000000602e01', 'ten', 'Hàng riêng A', 'so_luong', 1, 'don_gia', 2000000, 'gia_von', null))));
  c := public.chi_tiet_chung_tu(v_dh);
  assert c -> 'dong' -> 0 -> 'gia_von' = 'null'::jsonb, '10b gửi gia_von null cố ý → null: ' || coalesce(c -> 'dong' -> 0 ->> 'gia_von', 'null');
  -- (c) chéo công ty: hàng riêng B vào đơn của A → chặn
  begin
    perform public.sua_chung_tu(v_dh, jsonb_build_object('dong', jsonb_build_array(
      jsonb_build_object('hang_hoa_id', '70000000-0000-0000-0000-000000602e03', 'so_luong', 1))));
    v_loi := null;
  exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1: hàng không có trong danh mục%', '10c chéo công ty: hàng riêng B vào đơn A phải bị chặn: ' || coalesce(v_loi, 'không lỗi');
end $$;
reset role;

rollback;
