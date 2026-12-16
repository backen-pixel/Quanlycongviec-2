-- Kiểm 264: yêu cầu vật tư từ thẻ Sản xuất → đơn mua → gửi → nhận hàng từng phần vào kho → xuất cho thẻ / kiểm kê; giá bình quân,
--   sổ kho không sửa được, huỷ đơn trả yêu cầu về chờ mua, quyền Quản đốc / Mua hàng / Thủ kho / người ngoài, đọc cho AI. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST) · 02 QĐ (quản đốc xưởng) · 03 MH (mua hàng) · 04 TK (thủ kho) · 05 NGOÀI (nhân viên công ty khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002640' || x)::uuid, 'u264' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000264a01', 'h-264', 'H264');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000264c01', '30000000-0000-0000-0000-000000264a01', 'xuong264', 'Xưởng 264'),
  ('10000000-0000-0000-0000-000000264c02', '30000000-0000-0000-0000-000000264a01', 'ban264', 'Bán 264');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000264c01'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000264c02'::uuid, 'kinh_doanh')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000264a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002640' || x)::uuid, '30000000-0000-0000-0000-000000264a01', ('00000000-0000-0000-0000-0000002640' || x)::uuid, 'NV 264-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000264001', '10000000-0000-0000-0000-000000264c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000264002', '10000000-0000-0000-0000-000000264c01', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000264003', '10000000-0000-0000-0000-000000264c01', 'mua_hang', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000264004', '10000000-0000-0000-0000-000000264c01', 'thu_kho', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000264005', '10000000-0000-0000-0000-000000264c02', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000264a01', '20000000-0000-0000-0000-000000264001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  -- 369 v2: 356 (PII-4) thay nội dung bằng mã thẻ "Có cập nhật mới ở [...]" cho người không xem được thẻ (vd vai Mua hàng) — đếm bản đầy đủ hoặc ĐÚNG bản chỉ-mã (khớp mẫu); S-2: thông báo Thu mua tới người không xem được thẻ bị rút gọn — nợ T-475 (nên gửi không gắn thẻ / chỉ mã có chủ ý)
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and (noi_dung like mau or noi_dung ~ '^Có cập nhật mới ở \[[^]]+ #[0-9]+\]$') $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;
create function pg_temp.tt_yc(k text) returns text language sql security definer as $$ select trang_thai from public.yeu_cau_vat_tu where id = pg_temp.v(k) $$;
grant execute on function pg_temp.tt_yc(text) to authenticated;
create function pg_temp.yc(the text, ten text) returns uuid language sql security definer as $$
  select id from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v(the) and ten = $2 order by tao_luc desc limit 1 $$;
grant execute on function pg_temp.yc(text, text) to authenticated;
create function pg_temp.dong(dm text, thu int) returns uuid language sql security definer as $$
  select id from public.don_mua_dong where don_mua_id = pg_temp.v(dm) and thu_tu = $2 $$;
grant execute on function pg_temp.dong(text, int) to authenticated;
create function pg_temp.ton(kho text, hang text) returns numeric language sql security definer as $$ select so_luong from public.ton_mot(pg_temp.v(kho), pg_temp.v(hang)) $$;
grant execute on function pg_temp.ton(text, text) to authenticated;

insert into t values ('xuong', '10000000-0000-0000-0000-000000264c01'), ('ban', '10000000-0000-0000-0000-000000264c02'),
  ('qd', '20000000-0000-0000-0000-000000264002'), ('mh', '20000000-0000-0000-0000-000000264003'), ('tk', '20000000-0000-0000-0000-000000264004');
insert into t select 'sxm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000264a01' and ma = 'san_xuat';
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('sxm') and loai = 'bat_dau' and dang_hoat_dong;
insert into public.hang_hoa (id, he_sinh_thai_id, cong_ty_id, ma, ten, don_vi, gia_von) values
  ('70000000-0000-0000-0000-000000264f01', '30000000-0000-0000-0000-000000264a01', pg_temp.v('xuong'), 'MDF18', 'Ván MDF 18mm', 'tấm', 300000),
  ('70000000-0000-0000-0000-000000264f02', '30000000-0000-0000-0000-000000264a01', pg_temp.v('ban'), 'KHAC', 'Hàng của công ty bán', 'cái', 0);
insert into t values ('mdf', '70000000-0000-0000-0000-000000264f01'), ('hh_khac', '70000000-0000-0000-0000-000000264f02');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap) values
  ('50000000-0000-0000-0000-000000264b01', '30000000-0000-0000-0000-000000264a01', pg_temp.v('xuong'), pg_temp.v('sxm'), pg_temp.v('sx_dau'), 1, 'Tủ bếp chị Lan',
   pg_temp.v('qd'), pg_temp.v('qd'), '2027-03-20');
insert into t values ('sx', '50000000-0000-0000-0000-000000264b01');

-- ── QĐ: yêu cầu vật tư ──
select pg_temp.la('00000000-0000-0000-0000-000000264002');
do $$ begin
  assert public.tao_yeu_cau_vat_tu(pg_temp.v('sx'), jsonb_build_array(
    jsonb_build_object('hang_hoa_id', pg_temp.v('mdf'), 'so_luong', 10, 'can_ngay', '2027-03-05'),
    jsonb_build_object('ten', 'Bản lề giảm chấn', 'don_vi', 'cái', 'so_luong', 20))) = 2, 'tạo 2 yêu cầu';
  assert pg_temp.loi(format('select public.tao_yeu_cau_vat_tu(%L, %L)', pg_temp.v('sx'), jsonb_build_array(jsonb_build_object('hang_hoa_id', pg_temp.v('hh_khac'), 'so_luong', 1))))
    = 'Hàng hoá không thuộc công ty này', 'hàng của công ty khác';
  assert jsonb_array_length(public.ds_yeu_cau_vat_tu(pg_temp.v('sx'))) = 2 and public.ds_yeu_cau_vat_tu(pg_temp.v('sx')) -> 0 ->> 'ten' = 'Ván MDF 18mm', 'đọc yêu cầu (tên lấy từ hàng hoá)';
  assert (public.ds_ban_ghi(pg_temp.v('xuong'), pg_temp.v('sxm')) -> 0 ->> 'cho_vat_tu')::int = 2, 'Kanban: 2 vật tư chờ';
  assert pg_temp.loi(format('select public.ds_ncc(%L)', pg_temp.v('xuong'))) = 'Cần quyền xem thu mua', 'quản đốc không xem thu mua';
  assert pg_temp.loi(format('select public.luu_kho(%L, null, %L)', pg_temp.v('xuong'), '{"ten": "K"}')) = 'Cần quyền kiểm kê / quản lý kho', 'quản đốc không tạo kho';
  insert into t values ('y1', pg_temp.yc('sx', 'Ván MDF 18mm')), ('y2', pg_temp.yc('sx', 'Bản lề giảm chấn'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264003');
do $$ begin assert pg_temp.so_tb('mh', '2 vật tư cần mua cho%') = 1, 'báo mua hàng'; end $$;

-- ── TK tạo kho; MH thêm NCC, lập + gửi đơn ──
select pg_temp.la('00000000-0000-0000-0000-000000264004');
do $$ begin insert into t values ('kho', public.luu_kho(pg_temp.v('xuong'), null, '{"ten": "Kho chính"}')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264003');
do $$ declare v jsonb; begin
  insert into t values ('ncc', public.luu_ncc(pg_temp.v('xuong'), null, '{"ten": "Ván An Cường", "sdt": "0909000111"}'));
  assert jsonb_array_length(public.ds_yeu_cau_cho_mua(pg_temp.v('xuong'))) = 2, 'mua hàng thấy 2 yêu cầu chờ';
  insert into t values ('dm', public.luu_don_mua(pg_temp.v('xuong'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'), 'kho_id', pg_temp.v('kho'), 'ngay_hen_giao', '2027-03-01',
    'dong', jsonb_build_array(
      jsonb_build_object('hang_hoa_id', pg_temp.v('mdf'), 'ten', 'Ván MDF 18mm', 'don_vi', 'tấm', 'so_luong', 10, 'don_gia', 320000, 'yeu_cau_id', pg_temp.v('y1')),
      jsonb_build_object('ten', 'Bản lề giảm chấn', 'don_vi', 'cái', 'so_luong', 20, 'don_gia', 15000, 'yeu_cau_id', pg_temp.v('y2'))))));
  assert pg_temp.loi(format('select public.luu_don_mua(%L, null, %L)', pg_temp.v('xuong'), jsonb_build_object('dong', jsonb_build_array(
    jsonb_build_object('ten', 'x', 'so_luong', 1, 'yeu_cau_id', pg_temp.v('y1')))))) like 'Yêu cầu vật tư "Ván MDF 18mm" đã nằm trong đơn mua khác%', 'một yêu cầu một đơn';
  v := public.chi_tiet_don_mua(pg_temp.v('dm'));
  assert v ->> 'ma' = 'DM-00001' and (v ->> 'tong')::numeric = 3500000 and v -> 'dong' -> 0 ? 'don_gia', 'đơn mua có giá cho mua hàng: ' || v::text;
  assert (public.ds_yeu_cau_cho_mua(pg_temp.v('xuong')) -> 0 ->> 'trong_nhap')::boolean, 'đánh dấu đang trong đơn nháp';
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm'), 'da_gui');
  assert pg_temp.tt_yc('y1') = 'da_dat' and pg_temp.tt_yc('y2') = 'da_dat', 'gửi đơn → yêu cầu đã đặt';
  assert pg_temp.loi(format('select public.luu_don_mua(%L, %L, %L)', pg_temp.v('xuong'), pg_temp.v('dm'), '{"dong": [{"ten": "x", "so_luong": 1}]}')) = 'Chỉ sửa được đơn mua nháp', 'không sửa đơn đã gửi';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264002');
do $$ begin assert pg_temp.so_tb('qd', 'Vật tư của % đã đặt mua — đơn DM-00001, hẹn giao 01/03/2027') = 1, 'báo quản đốc đã đặt (492: kèm tên thẻ)'; end $$;

-- ── TK nhận hàng từng phần, xuất, kiểm kê ──
select pg_temp.la('00000000-0000-0000-0000-000000264004');
do $$ declare v jsonb; begin
  v := public.chi_tiet_don_mua(pg_temp.v('dm'));
  assert not (v ->> 'xem_gia')::boolean and not (v -> 'dong' -> 0 ? 'don_gia') and v ->> 'tong' is null, 'thủ kho không thấy giá';
  assert jsonb_array_length(public.ds_don_mua(pg_temp.v('xuong'))) = 1, 'thủ kho thấy đơn đã gửi';
  assert pg_temp.loi(format('select public.luu_don_mua(%L, null, %L)', pg_temp.v('xuong'), '{"dong": [{"ten": "x", "so_luong": 1}]}')) = 'Cần quyền lập đơn mua', 'thủ kho không lập đơn';
  perform public.nhan_hang_don_mua(pg_temp.v('dm'), pg_temp.v('kho'), jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong('dm', 1), 'so_luong', 6)));
  assert pg_temp.ton('kho', 'mdf') = 6 and (public.chi_tiet_don_mua(pg_temp.v('dm')) ->> 'trang_thai') = 've_mot_phan' and pg_temp.tt_yc('y1') = 'da_dat', 'nhận 6/10';
  assert pg_temp.loi(format('select public.nhan_hang_don_mua(%L, %L, %L)', pg_temp.v('dm'), pg_temp.v('kho'),
    jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong('dm', 1), 'so_luong', 5)))) = 'Nhận quá số lượng đặt ở dòng "Ván MDF 18mm"', 'không nhận quá';
  perform public.nhan_hang_don_mua(pg_temp.v('dm'), null, jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong('dm', 1), 'so_luong', 4),
    jsonb_build_object('dong_id', pg_temp.dong('dm', 2), 'so_luong', 20)));
  assert pg_temp.ton('kho', 'mdf') = 10 and (public.chi_tiet_don_mua(pg_temp.v('dm')) ->> 'trang_thai') = 'da_ve', 'nhận đủ (bản lề ngoài danh mục không vào kho)';
  assert pg_temp.tt_yc('y1') = 'da_ve' and pg_temp.tt_yc('y2') = 'da_ve', 'yêu cầu đã về';
  assert pg_temp.loi(format('select public.xuat_kho(%L, %L, %L, null)', pg_temp.v('kho'), jsonb_build_array(jsonb_build_object('hang_hoa_id', pg_temp.v('mdf'), 'so_luong', 12)), pg_temp.v('sx')))
    = 'Không đủ tồn "Ván MDF 18mm": còn 10', 'không xuất quá tồn';
  perform public.xuat_kho(pg_temp.v('kho'), jsonb_build_array(jsonb_build_object('hang_hoa_id', pg_temp.v('mdf'), 'so_luong', 3)), pg_temp.v('sx'), 'Cắt tủ dưới');
  assert pg_temp.ton('kho', 'mdf') = 7, 'xuất 3 cho thẻ';
  v := public.ton_kho(pg_temp.v('xuong'));
  assert jsonb_array_length(v) = 1 and (v -> 0 ->> 'so_luong')::numeric = 7 and not (v -> 0 ? 'gia_tri'), 'thủ kho: tồn không giá — ' || v::text;
  perform public.kiem_ke_kho(pg_temp.v('kho'), pg_temp.v('mdf'), 6, 'Hỏng 1 tấm');
  assert pg_temp.ton('kho', 'mdf') = 6, 'kiểm kê −1';
  assert pg_temp.loi(format('select public.kiem_ke_kho(%L, %L, 6, %L)', pg_temp.v('kho'), pg_temp.v('mdf'), 'lại')) = 'Số thực tế khớp sổ — không cần điều chỉnh', 'khớp thì thôi';
  v := public.so_kho(pg_temp.v('xuong'));
  assert jsonb_array_length(v) = 4 and v -> 0 ->> 'loai' = 'dieu_chinh' and not (v -> 0 ? 'don_gia') and v -> 1 ->> 'the' = '#1 Tủ bếp chị Lan', 'sổ kho: ' || v::text;
  v := public.tra_ton_kho();
  assert v -> 0 ->> 'hang' = 'Ván MDF 18mm' and (v -> 0 ->> 'ton')::numeric = 6, 'AI tồn kho';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264002');
do $$ begin
  assert pg_temp.so_tb('qd', 'Vật tư "%" đã về (đơn DM-00001)') = 2, 'báo quản đốc vật tư đã về';
  assert (public.ds_ban_ghi(pg_temp.v('xuong'), pg_temp.v('sxm')) -> 0 ->> 'cho_vat_tu')::int = 0 and jsonb_array_length(public.tra_vat_tu_cho()) = 0, 'hết chờ vật tư';
  assert jsonb_array_length(public.ton_kho(pg_temp.v('xuong'))) = 1, 'quản đốc xem tồn kho';
end $$;

-- ── MH: giá trị tồn bình quân; huỷ đơn ──
select pg_temp.la('00000000-0000-0000-0000-000000264003');
do $$ declare v jsonb; begin
  v := public.ton_kho(pg_temp.v('xuong')) -> 0;
  assert (v ->> 'don_gia_bq')::numeric = 320000 and (v ->> 'gia_tri')::numeric = 1920000, 'giá trị tồn bình quân: ' || v::text;
  assert pg_temp.loi(format('select public.doi_trang_thai_don_mua(%L, %L, %L)', pg_temp.v('dm'), 'huy', 'đổi ý')) = 'Đơn đã nhận hàng không huỷ được', 'không huỷ đơn đã nhận';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264002');
do $$ begin
  perform public.tao_yeu_cau_vat_tu(pg_temp.v('sx'), '[{"ten": "Tay nắm", "don_vi": "cái", "so_luong": 8}]');
  insert into t values ('y3', pg_temp.yc('sx', 'Tay nắm'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264003');
do $$ begin
  insert into t values ('dm2', public.luu_don_mua(pg_temp.v('xuong'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Tay nắm', 'so_luong', 8, 'don_gia', 50000, 'yeu_cau_id', pg_temp.v('y3'))))));
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm2'), 'da_gui');
  assert pg_temp.loi(format('select public.doi_trang_thai_don_mua(%L, %L)', pg_temp.v('dm2'), 'huy')) = 'Ghi lý do huỷ', 'huỷ cần lý do';
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm2'), 'huy', 'NCC hết hàng');
  assert pg_temp.tt_yc('y3') = 'tam_dung', 'huỷ đơn → yêu cầu tạm dừng (492: không về chờ mua)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000264002');
do $$ begin
  perform public.huy_yeu_cau_vat_tu(pg_temp.v('y3'), 'Không cần nữa');
  assert pg_temp.tt_yc('y3') = 'huy', 'quản đốc huỷ yêu cầu tạm dừng';
end $$;

-- ── NGOÀI: không thấy kho xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000264005');
do $$ begin
  assert pg_temp.loi(format('select public.ton_kho(%L)', pg_temp.v('xuong'))) = 'Cần quyền xem kho', 'người ngoài không xem kho';
  assert jsonb_array_length(public.tra_ton_kho()) = 0 and jsonb_array_length(public.tra_vat_tu_cho()) = 0, 'AI người ngoài trống';
end $$;

-- ── Sổ kho chỉ ghi thêm; vai trò ──
reset role;
do $$ begin
  assert pg_temp.loi('update public.kho_phat_sinh set so_luong = 99') = 'Sổ kho chỉ ghi thêm — sai thì ghi phiếu điều chỉnh', 'chặn sửa sổ';
  assert pg_temp.loi('delete from public.kho_phat_sinh') = 'Sổ kho chỉ ghi thêm — sai thì ghi phiếu điều chỉnh', 'chặn xoá sổ';
  assert not has_table_privilege('authenticated', 'public.kho_phat_sinh', 'select'), 'client không đọc thẳng bảng';
  assert exists (select 1 from public.vai_tro_quyen where vai_tro = 'mua_hang' and quyen = 'thu_mua.duyet')
     and not exists (select 1 from public.vai_tro_quyen where vai_tro = 'thu_kho' and quyen like 'thu_mua.%')
     and not exists (select 1 from public.vai_tro_quyen where vai_tro in ('mua_hang', 'thu_kho') and quyen like 'crm.%'), 'quyền vai trò';
  -- chỉ kiểm khi CSDL có HST khác (CSDL thử có dữ liệu); PGlite rỗng thì bỏ qua
  assert not exists (select 1 from public.he_sinh_thai where id <> '30000000-0000-0000-0000-000000264a01')
      or exists (select 1 from public.vai_tro_quyen where vai_tro = 'quan_tri' and quyen = 'kho.kiem_ke' and he_sinh_thai_id <> '30000000-0000-0000-0000-000000264a01'), 'HST có sẵn: quản lý công ty có quyền kho';
end $$;

rollback;
