-- Kiểm 282: thành viên chéo công ty trên thẻ CRM / Sản xuất (NỚI quyền — test chéo công ty).
--   · Chỉ dòng cheo (quản trị HST thêm) cho quyền: Sale không thêm / không đổi vai được; dòng thường của người công ty khác
--     (nhân viên đã chuyển công ty, người được giao việc cũ) KHÔNG cho xem.
--   · Thành viên chéo: xem đúng thẻ đó theo vai (Xem → xem; Tham gia → sửa), không thấy thẻ khác, không tiền / xoá / chốt / nhạy cảm,
--     không quản lý thành viên, không chuyển thẻ sang công ty khác; hàm giao việc không nâng được vai.
--   · Module khác (Sự kiện) và người HST khác bị chặn; thẻ đã xoá ẩn; bỏ khỏi thẻ / thẻ đổi công ty thì hết quyền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (bán) · 02 THỢ (xưởng) · 03 QT (quản trị HST, làm ở bán) · 04 NGOÀI (HST khác). Công ty: bán, xưởng, bán 2 (nhận thẻ chuyển), khác (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002820' || x)::uuid, 'u282' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000282a01', 'h-282', 'H282'), ('30000000-0000-0000-0000-000000282a02', 'h-282b', 'H282B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000282c01', '30000000-0000-0000-0000-000000282a01', 'ban282', 'Bán 282'),
  ('10000000-0000-0000-0000-000000282c02', '30000000-0000-0000-0000-000000282a01', 'xuong282', 'Xưởng 282'),
  ('10000000-0000-0000-0000-000000282c04', '30000000-0000-0000-0000-000000282a01', 'ban282b', 'Bán 282 B'),
  ('10000000-0000-0000-0000-000000282c03', '30000000-0000-0000-0000-000000282a02', 'khac282', 'Khác 282');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000282c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000282c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000282c04'::uuid, 'kinh_doanh')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000282a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000282001', '30000000-0000-0000-0000-000000282a01', '00000000-0000-0000-0000-000000282001', 'Sale 282', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282002', '30000000-0000-0000-0000-000000282a01', '00000000-0000-0000-0000-000000282002', 'Thợ 282', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282003', '30000000-0000-0000-0000-000000282a01', '00000000-0000-0000-0000-000000282003', 'QT 282', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282004', '30000000-0000-0000-0000-000000282a02', '00000000-0000-0000-0000-000000282004', 'Ngoài 282', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000282001', '10000000-0000-0000-0000-000000282c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282002', '10000000-0000-0000-0000-000000282c02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282003', '10000000-0000-0000-0000-000000282c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282004', '10000000-0000-0000-0000-000000282c03', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000282a01', '20000000-0000-0000-0000-000000282003');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('sale', '20000000-0000-0000-0000-000000282001'), ('tho', '20000000-0000-0000-0000-000000282002'), ('ngoai', '20000000-0000-0000-0000-000000282004'),
  ('ban', '10000000-0000-0000-0000-000000282c01'), ('xuong', '10000000-0000-0000-0000-000000282c02'), ('ban2', '10000000-0000-0000-0000-000000282c04');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000282a01' and ma in ('crm', 'san_xuat', 'su_kien');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong limit 1;
insert into t select 'sk_dau', id from public.module_buoc where module_id = pg_temp.v('su_kien') and dang_hoat_dong order by thu_tu limit 1;
-- a, b: deal của công ty bán · x: thẻ Sản xuất của xưởng · e: thẻ Sự kiện của công ty bán (module không được chéo)
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000282b01', '30000000-0000-0000-0000-000000282a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 282 A', pg_temp.v('sale'), pg_temp.v('sale')),
  ('50000000-0000-0000-0000-000000282b02', '30000000-0000-0000-0000-000000282a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal 282 B', pg_temp.v('sale'), pg_temp.v('sale')),
  ('50000000-0000-0000-0000-000000282b03', '30000000-0000-0000-0000-000000282a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'Lệnh 282', pg_temp.v('tho'), pg_temp.v('tho')),
  ('50000000-0000-0000-0000-000000282b04', '30000000-0000-0000-0000-000000282a01', pg_temp.v('ban'), pg_temp.v('su_kien'), pg_temp.v('sk_dau'), 1, 'Hẹn 282', pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('a', '50000000-0000-0000-0000-000000282b01'), ('b', '50000000-0000-0000-0000-000000282b02'),
  ('x', '50000000-0000-0000-0000-000000282b03'), ('e', '50000000-0000-0000-0000-000000282b04');
-- thẻ B: thợ có dòng THƯỜNG (như nhân viên từng tạo / được giao việc ở công ty bán rồi chuyển sang xưởng) — không được cho quyền gì
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('b'), pg_temp.v('tho'), 'tham_gia');

create function pg_temp.them(the text, vai text, ai text) returns text language sql as $$
  select pg_temp.loi(format('select public.luu_thanh_vien_the(%L, %L, null)', pg_temp.v(the), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v(ai), 'vai', vai)))) $$;
grant execute on function pg_temp.them(text, text, text) to authenticated;
create function pg_temp.thay() returns int language sql as $$ select count(*)::int from public.ban_ghi where id in (pg_temp.v('a'), pg_temp.v('b'), pg_temp.v('e')) $$;
grant execute on function pg_temp.thay() to authenticated;
create function pg_temp.q(the text, hd text) returns boolean language sql as $$ select public.co_quyen_ban_ghi(pg_temp.v(the), hd) $$;
grant execute on function pg_temp.q(text, text) to authenticated;

do $$ begin
  assert not has_function_privilege('authenticated', 'public.vai_thanh_vien_cheo(uuid, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.vai_thanh_vien_cheo(uuid, uuid)', 'execute'), 'hàm phụ đóng với người dùng';
end $$;

-- ── trước khi thêm: thợ không thấy thẻ nào của công ty bán — kể cả thẻ B có dòng thường của thợ (ca nhân sự chuyển công ty) ──
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert pg_temp.thay() = 0 and not pg_temp.q('a', 'xem'), 'thợ chưa là thành viên: không thấy';
  assert not pg_temp.q('b', 'xem') and not pg_temp.q('b', 'sua'), 'dòng thường của người công ty khác không cho quyền';
end $$;
-- ── Sale (người công ty, sửa được thẻ) không thêm được người công ty khác ──
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin
  assert pg_temp.them('a', 'theo_doi', 'tho') like 'Có người không thuộc công ty này — chỉ quản trị hệ sinh thái%', 'Sale không thêm người công ty khác: ' || coalesce(pg_temp.them('a', 'theo_doi', 'tho'), 'null');
end $$;
-- ── quản trị HST: người HST khác bị chặn; module Sự kiện không được chéo; thêm thợ vai Xem vào deal A, thêm Sale vai Xem vào thẻ Sản xuất ──
select pg_temp.la('00000000-0000-0000-0000-000000282003');
do $$ begin
  assert pg_temp.them('a', 'theo_doi', 'ngoai') = 'Có người không thuộc hệ sinh thái này', 'người HST khác';
  assert pg_temp.them('e', 'theo_doi', 'tho') like 'Có người không thuộc công ty này%', 'module Sự kiện: không thêm chéo';
  assert pg_temp.them('a', 'theo_doi', 'tho') is null, 'QT HST thêm thợ xưởng vào deal';
  assert pg_temp.them('x', 'theo_doi', 'sale') is null, 'QT HST thêm Sale vào thẻ Sản xuất';
end $$;
reset role;
do $$ begin
  assert (select cheo from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('a') and nhan_vien_id = pg_temp.v('tho')), 'dòng của thợ có cờ cheo';
  assert not (select cheo from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('b') and nhan_vien_id = pg_temp.v('tho')), 'dòng thường không có cờ';
  -- hàm giao việc (upsert vai = tham_gia, không đặt app.dat_vai_the) không nâng được vai dòng cheo
  update public.ban_ghi_nguoi set vai = 'tham_gia' where ban_ghi_id = pg_temp.v('a') and nhan_vien_id = pg_temp.v('tho');
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('a') and nhan_vien_id = pg_temp.v('tho')) = 'theo_doi', 'trigger giữ vai dòng cheo';
  assert public.nv_xem_ban_ghi(pg_temp.v('tho'), pg_temp.v('a')) and not public.nv_xem_ban_ghi(pg_temp.v('tho'), pg_temp.v('b')), 'nhắc tên: chỉ thẻ được thêm';
end $$;
-- ── thợ (Xem): thấy đúng thẻ A; không sửa / xoá / tiền / nhạy cảm / chốt / chuyển giai đoạn / bàn giao; không thấy B, E ──
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert pg_temp.thay() = 1 and exists (select 1 from public.ban_ghi where id = pg_temp.v('a')), 'thấy đúng thẻ A';
  assert pg_temp.q('a', 'xem') and not pg_temp.q('a', 'sua'), 'Xem: chỉ xem';
  assert not pg_temp.q('a', 'xoa') and not pg_temp.q('a', 'xem_tien') and not pg_temp.q('a', 'xem_nhay_cam') and not pg_temp.q('a', 'chot')
     and not pg_temp.q('a', 'chuyen_buoc') and not pg_temp.q('a', 'ban_giao'), 'không xoá / tiền / nhạy cảm / chốt / chuyển giai đoạn / bàn giao';
end $$;
-- ── Sale thấy thẻ Sản xuất của xưởng (vai Xem), không sửa; Sale KHÔNG đổi được vai dòng cheo của thợ ──
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin
  assert pg_temp.q('x', 'xem') and not pg_temp.q('x', 'sua'), 'thẻ Sản xuất: thành viên chéo vai Xem';
  assert pg_temp.them('a', 'tham_gia', 'tho') like 'Có người không thuộc công ty này — chỉ quản trị hệ sinh thái%', 'Sale không nâng vai dòng cheo';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282003');
do $$ begin assert pg_temp.them('a', 'tham_gia', 'tho') is null, 'QT HST đổi vai thợ sang Tham gia'; end $$;
-- ── thợ (Tham gia): sửa thẻ A; không quản lý thành viên, không chuyển thẻ sang công ty khác ──
-- thợ làm thêm ở công ty bán 2 (có crm.sua ở đó): không có cổng 282 thì thợ kéo được thẻ A về bán 2 và tự làm phụ trách
reset role;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values (pg_temp.v('tho'), pg_temp.v('ban2'), 'nhan_vien', '2024-01-01');
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert public.co_quyen(pg_temp.v('ban2'), 'crm.sua'), 'điều kiện của ca: thợ có crm.sua ở công ty nhận';
  assert pg_temp.loi(format('select public.chuyen_cong_ty_the(%L, %L, null, %L, %L)', pg_temp.v('a'), pg_temp.v('ban2'), pg_temp.v('tho'), 'kéo về bán 2'))
    = 'Không có quyền chuyển thẻ này', 'người ngoài không kéo thẻ về công ty mình (có quyền ở công ty nhận)';
  assert public.cong_ty_nhan_the(pg_temp.v('a')) = '[]'::jsonb, 'người ngoài không có công ty nhận (dù có quyền ở bán 2)';
end $$;
reset role;
delete from public.thanh_vien where nhan_vien_id = pg_temp.v('tho') and cong_ty_id = pg_temp.v('ban2');
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert pg_temp.q('a', 'sua') and not pg_temp.q('b', 'sua') and not pg_temp.q('a', 'xoa'), 'Tham gia: sửa thẻ A, không B, không xoá';
  assert pg_temp.loi(format('select public.luu_thanh_vien_the(%L, %L, %L)', pg_temp.v('a'), '[]', array[pg_temp.v('sale')])) = 'Không có quyền sửa thẻ này', 'người ngoài không bỏ thành viên';
  assert pg_temp.them('a', 'tham_gia', 'tho') = 'Không có quyền sửa thẻ này', 'người ngoài không thêm / đổi vai';
  assert pg_temp.loi(format('select public.dat_nguoi_ban_ghi(%L, %L)', pg_temp.v('a'), '{}')) = 'Không có quyền sửa bản ghi này', 'người ngoài không đặt danh sách người';
end $$;
-- ── quyền sửa của thành viên chéo KHÔNG gồm: tin nhắn với khách, sửa / gắn khách, yêu cầu vật tư, bàn giao Lắp đặt ──
reset role;
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
  ('40000000-0000-0000-0000-000000282d01', '30000000-0000-0000-0000-000000282a01', pg_temp.v('ban'), 'khach', 'Khách 282', '0903282282');
update public.ban_ghi set doi_tac_id = '40000000-0000-0000-0000-000000282d01' where id = pg_temp.v('a');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000282a01', '30000000-0000-0000-0000-000000282a01', pg_temp.v('ban'), 'facebook', '282282', 'Trang 282', pg_temp.v('crm'));
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id, tin_cuoi_khach) values
  ('71000000-0000-0000-0000-000000282e01', '30000000-0000-0000-0000-000000282a01', pg_temp.v('ban'), '70000000-0000-0000-0000-000000282a01',
   '40000000-0000-0000-0000-000000282d01', pg_temp.v('a'), now());
insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc) values
  ('71000000-0000-0000-0000-000000282e01', pg_temp.v('a'), 'vao', 'm.282', 'Xin giá tủ bếp', now());
insert into t values ('dt', '40000000-0000-0000-0000-000000282d01'), ('ht', '71000000-0000-0000-0000-000000282e01');
-- đối chứng: Sale (người trong công ty) đọc được tin và sửa được khách
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin
  assert jsonb_array_length(public.hoi_thoai_cua_the(pg_temp.v('a'))) = 1 and (select count(*) from public.kh_tin_nhan where ban_ghi_id = pg_temp.v('a')) = 1
     and (select count(*) from public.kh_hoi_thoai where ban_ghi_id = pg_temp.v('a')) = 1, 'Sale đọc được tin nhắn + hội thoại với khách';
end $$;
reset role;   -- vẫn giữ danh tính Sale (claims) để gọi hàm nội bộ
do $$ begin assert public.sua_duoc_doi_tac(pg_temp.v('dt')) and public.quyen_hoi_thoai(pg_temp.v('ht'), 'sua'), 'Sale sửa được khách, trả lời được'; end $$;
-- thợ (thành viên chéo, vai Tham gia = sửa thẻ): thấy tên khách của thẻ nhưng không đọc / trả lời tin, không sửa / gắn khách
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert pg_temp.q('a', 'sua') and public.xem_duoc_doi_tac(pg_temp.v('dt')), 'điều kiện của ca: thợ sửa được thẻ, thấy khách của thẻ';
  assert public.hoi_thoai_cua_the(pg_temp.v('a')) = '[]'::jsonb, 'thành viên chéo không đọc tin qua hàm';
  assert (select count(*) from public.kh_tin_nhan where ban_ghi_id = pg_temp.v('a')) = 0
     and (select count(*) from public.kh_hoi_thoai where ban_ghi_id = pg_temp.v('a')) = 0, 'thành viên chéo không đọc tin qua bảng (RLS)';
  assert pg_temp.loi(format('select public.gui_tin_khach(%L, %L)', pg_temp.v('ht'), 'Chào anh')) = 'Cần quyền sửa thẻ lead để trả lời', 'thành viên chéo không trả lời khách';
  assert pg_temp.loi(format('select public.gan_doi_tac(%L, %L)', pg_temp.v('a'), pg_temp.v('dt'))) = 'Không có quyền sửa bản ghi này', 'thành viên chéo không gắn khách';
end $$;
reset role;   -- giữ danh tính thợ
do $$ begin assert not public.sua_duoc_doi_tac(pg_temp.v('dt')) and not public.quyen_hoi_thoai(pg_temp.v('ht'), 'sua'), 'thành viên chéo không sửa khách / hội thoại'; end $$;
-- Sale là thành viên chéo vai Tham gia trên thẻ Sản xuất của xưởng: sửa thẻ được, nhưng không bàn giao Lắp đặt, không yêu cầu vật tư
select pg_temp.la('00000000-0000-0000-0000-000000282003');
do $$ begin assert pg_temp.them('x', 'tham_gia', 'sale') is null, 'QT HST cho Sale vai Tham gia trên thẻ Sản xuất'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin
  assert pg_temp.q('x', 'sua'), 'điều kiện của ca: Sale sửa được thẻ Sản xuất';
  assert pg_temp.loi(format('select public.tao_the_ldvc(%L, %L, %L)', pg_temp.v('x'), pg_temp.v('ban'), '{"ngay_giao": "2027-06-08"}'))
    = 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt', 'thành viên chéo không bàn giao Lắp đặt';
  assert pg_temp.loi(format('select public.ds_cong_ty_ldvc(%L)', pg_temp.v('x'))) = 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt', 'không lấy danh sách đơn vị lắp';
  assert pg_temp.loi(format('select public.tao_yeu_cau_vat_tu(%L, %L)', pg_temp.v('x'), '[{"ten": "Ray trượt", "so_luong": 1}]'))
    = 'Cần quyền sửa thẻ để yêu cầu vật tư', 'thành viên chéo không yêu cầu vật tư';
  assert pg_temp.loi(format('select public.yc_mua_tu_hang_muc(%L, true)', pg_temp.v('x'))) = 'Cần quyền sửa thẻ để tạo yêu cầu mua', 'thành viên chéo không tạo yêu cầu mua';
end $$;
-- ── thẻ đã xoá: ẩn với thành viên chéo như mọi người ──
reset role;
update public.ban_ghi set da_xoa_luc = now() where id = pg_temp.v('a');
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin assert not pg_temp.q('a', 'xem') and pg_temp.thay() = 0, 'thẻ đã xoá ẩn'; end $$;
reset role;
update public.ban_ghi set da_xoa_luc = null where id = pg_temp.v('a');
-- ── Sale (người trong công ty) bỏ được thợ khỏi thẻ → hết xem ──
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('a'), '[]', array[pg_temp.v('tho')]); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin assert pg_temp.thay() = 0 and not pg_temp.q('a', 'xem'), 'bỏ khỏi thẻ: hết xem'; end $$;
-- ── thẻ đổi công ty: cờ cheo bị bỏ; người công ty cũ có dòng thường cũng không còn xem ──
select pg_temp.la('00000000-0000-0000-0000-000000282003');
do $$ begin assert pg_temp.them('a', 'tham_gia', 'tho') is null, 'QT HST thêm lại thợ'; end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('a'), pg_temp.v('sale'), 'tham_gia');
select pg_temp.la('00000000-0000-0000-0000-000000282003');
do $$ begin perform public.chuyen_cong_ty_the(pg_temp.v('a'), pg_temp.v('ban2'), null, null, 'Chuyển thử 282'); end $$;
reset role;
do $$ begin
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('a')) = pg_temp.v('ban2'), 'thẻ đã sang công ty bán 2';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('a') and cheo), 'đổi công ty: bỏ cờ cheo';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin assert not pg_temp.q('a', 'xem') and not pg_temp.q('a', 'sua'), 'thợ hết quyền sau khi thẻ đổi công ty'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin assert not pg_temp.q('a', 'xem') and not pg_temp.q('a', 'sua'), 'người công ty cũ (dòng thường) không xem thẻ ở công ty mới'; end $$;
reset role;

rollback;
