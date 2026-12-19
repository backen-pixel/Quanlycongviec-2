-- Kiểm 268: nhận diện phụ kiện / đá trong hạng mục báo giá; bàn giao Sản xuất tự tạo yêu cầu mua (người yêu cầu = phụ trách xưởng,
--   mua hàng được báo), chạy lại không trùng, dòng mới thì thêm, quyền. ROLLBACK.
begin;

-- ── quy tắc nhận diện (hàm thuần) ──
do $$ begin
  assert public.loai_mua_ngoai('II. PHỤ KIỆN - THIẾT BỊ - CHIẾT KHẤU 35%', 'Giá dao thớt EPD5240', null) = 'phu_kien', 'nhóm phụ kiện';
  assert public.loai_mua_ngoai('II. PHỤ KIỆN - THIẾT BỊ', 'Máy hút mùi âm tủ EUH1270DB', null) = 'phu_kien', 'thiết bị cùng nhóm phụ kiện';
  assert public.loai_mua_ngoai('I. PHÒNG BẾP', 'Mặt đá bàn bếp granite', null) = 'da', 'mặt đá';
  assert public.loai_mua_ngoai('III. ĐÁ', 'Thạch anh trắng vân mây', null) = 'da', 'nhóm ĐÁ';
  assert public.loai_mua_ngoai(null, 'Bộ phụ kiện tay nắm', null) = 'phu_kien', 'tên có phụ kiện';
  assert public.loai_mua_ngoai(null, 'Tay nắm âm', 'Phụ kiện Häfele') = 'phu_kien', 'nhóm hàng hoá phụ kiện';
  assert public.loai_mua_ngoai('I. PHÒNG BẾP', 'Tủ bếp dưới', null) is null, 'tủ — xưởng làm';
  assert public.loai_mua_ngoai('I. PHÒNG BẾP', 'Đánh bóng cánh tủ', null) is null and public.loai_mua_ngoai(null, 'Kệ đa năng', null) is null, 'không bắt "đánh", "đa năng"';
  assert public.loai_mua_ngoai('II. PHỤ KIỆN - THIẾT BỊ', 'Lắp đặt phụ kiện', null) is null and public.loai_mua_ngoai('III. ĐÁ', 'Phí cắt đá', null) is null
     and public.loai_mua_ngoai('II. PHỤ KIỆN', 'Chiết khấu 35%', null) is null, 'bỏ dòng lắp đặt / phí / chiết khấu';
end $$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 THỢ · 05 MH (mua hàng xưởng)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002680' || x)::uuid, 'u268' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000268a01', 'h-268', 'H268');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000268c01', '30000000-0000-0000-0000-000000268a01', 'ban268', 'Bán 268'),
  ('10000000-0000-0000-0000-000000268c02', '30000000-0000-0000-0000-000000268a01', 'xuong268', 'Xưởng 268');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000268c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000268c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000268a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002680' || x)::uuid, '30000000-0000-0000-0000-000000268a01', ('00000000-0000-0000-0000-0000002680' || x)::uuid, 'NV 268-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000268001', '10000000-0000-0000-0000-000000268c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000268002', '10000000-0000-0000-0000-000000268c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000268003', '10000000-0000-0000-0000-000000268c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000268004', '10000000-0000-0000-0000-000000268c02', 'tho_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000268005', '10000000-0000-0000-0000-000000268c02', 'mua_hang', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000268a01', '20000000-0000-0000-0000-000000268001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.yc(the text) returns jsonb language sql security definer as $$
  select coalesce(jsonb_agg(jsonb_build_object('ten', ten, 'loai', loai_mua, 'nguoi', nguoi_tao, 'sl', so_luong, 'ghi_chu', ghi_chu) order by tao_luc, ten), '[]')
  from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v(the) $$;
grant execute on function pg_temp.yc(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  -- 597 v2: 584 (PII-4) thay nội dung bằng mã thẻ "Có cập nhật mới ở [...]" cho người không xem được thẻ (vd vai Mua hàng) — đếm bản đầy đủ hoặc ĐÚNG bản chỉ-mã (khớp mẫu); S-2: thông báo Thu mua tới người không xem được thẻ bị rút gọn — nợ T-475 (nên gửi không gắn thẻ / chỉ mã có chủ ý)
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and (noi_dung like mau or noi_dung ~ '^Có cập nhật mới ở \[[^]]+ #[0-9]+\]$') $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000268c01'), ('xuong', '10000000-0000-0000-0000-000000268c02'),
  ('qd', '20000000-0000-0000-0000-000000268003'), ('mh', '20000000-0000-0000-0000-000000268005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000268a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000268b01', '30000000-0000-0000-0000-000000268a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Lan',
   '20000000-0000-0000-0000-000000268002', '20000000-0000-0000-0000-000000268002');
insert into t values ('deal', '50000000-0000-0000-0000-000000268b01');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, nhom, ten, don_vi, so_luong, don_gia, quy_cach, tang) values
  (pg_temp.v('deal'), 1, 'I. PHÒNG BẾP', 'Tủ bếp dưới', 'md', 3.5, 4500000, null, false),
  (pg_temp.v('deal'), 2, 'I. PHÒNG BẾP', 'Mặt đá bàn bếp granite', 'md', 3.5, 2000000, 'Sâu 600', false),
  (pg_temp.v('deal'), 3, 'II. PHỤ KIỆN - THIẾT BỊ', 'Giá dao thớt EPD5240', 'Bộ', 1, 1500000, 'Ngang 400', false),
  (pg_temp.v('deal'), 4, 'II. PHỤ KIỆN - THIẾT BỊ', 'Lắp đặt phụ kiện', 'gói', 1, 300000, null, false),
  (pg_temp.v('deal'), 5, null, E'Bộ phụ kiện tay nắm\n mạ vàng', 'Bộ', 10, 0, null, true),
  (pg_temp.v('deal'), 6, 'I. PHÒNG BẾP', 'Đánh bóng cánh tủ', 'gói', 1, 500000, null, false),
  (pg_temp.v('deal'), 7, 'III. ĐÁ', 'Thạch anh trắng vân mây', 'md', 1.2, 3000000, null, false);

-- ── SALE bàn giao → tự tạo yêu cầu mua ──
select pg_temp.la('00000000-0000-0000-0000-000000268002');
do $$ declare v jsonb; begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  v := pg_temp.yc('sx');
  assert jsonb_array_length(v) = 4, 'tạo 4 yêu cầu (2 đá, 2 phụ kiện): ' || v::text;
  assert (select count(*) from jsonb_array_elements(v) x where x ->> 'loai' = 'da') = 2 and (select count(*) from jsonb_array_elements(v) x where x ->> 'loai' = 'phu_kien') = 2, 'phân loại';
  assert not exists (select 1 from jsonb_array_elements(v) x where x ->> 'ten' in ('Tủ bếp dưới', 'Lắp đặt phụ kiện', 'Đánh bóng cánh tủ')), 'không tạo cho tủ / lắp đặt / đánh bóng';
  assert v @> jsonb_build_array(jsonb_build_object('ten', 'Bộ phụ kiện tay nắm mạ vàng', 'loai', 'phu_kien')), 'tên gộp dòng: ' || v::text;
  assert v @> jsonb_build_array(jsonb_build_object('ten', 'Mặt đá bàn bếp granite', 'ghi_chu', 'Từ báo giá · Đá · Sâu 600')), 'ghi chú có quy cách';
  assert not exists (select 1 from jsonb_array_elements(v) x where (x ->> 'nguoi')::uuid <> pg_temp.v('qd')), 'người yêu cầu = phụ trách xưởng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000268005');
do $$ declare v jsonb; begin
  assert pg_temp.so_tb('mh', '4 phụ kiện / đá cần mua (từ báo giá)%') = 1, 'báo mua hàng một lần';
  v := public.ds_yeu_cau_cho_mua(pg_temp.v('xuong'));
  assert jsonb_array_length(v) = 4 and v -> 0 ? 'loai_mua', 'mua hàng thấy 4 yêu cầu có loại';
end $$;

-- ── QĐ chạy lại: không trùng; dòng mới thì thêm. THỢ (không sửa thẻ): bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000268003');
do $$ begin
  assert public.yc_mua_tu_hang_muc(pg_temp.v('sx')) = 0, 'chạy lại không tạo trùng';
  assert (public.ds_yeu_cau_vat_tu(pg_temp.v('sx')) -> 0 ->> 'loai_mua') is not null, 'thẻ hiện loại';
end $$;
reset role;
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, nhom, ten, don_vi, so_luong, don_gia) values (pg_temp.v('sx'), 8, 'II. PHỤ KIỆN', 'Ray trượt giảm chấn', 'Bộ', 4, 0);
select pg_temp.la('00000000-0000-0000-0000-000000268003');
do $$ begin assert public.yc_mua_tu_hang_muc(pg_temp.v('sx')) = 1, 'dòng phụ kiện mới → thêm 1'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000268004');
do $$ begin
  assert pg_temp.loi(format('select public.yc_mua_tu_hang_muc(%L)', pg_temp.v('sx'))) like 'Cần quyền sửa thẻ%', 'thợ ngoài thẻ không chạy được';
  assert pg_temp.loi(format('select public.yc_mua_tu_hang_muc(%L)', pg_temp.v('deal'))) like 'Cần quyền sửa thẻ%'
      or pg_temp.loi(format('select public.yc_mua_tu_hang_muc(%L)', pg_temp.v('deal'))) = 'Yêu cầu mua từ thẻ Sản xuất', 'không chạy trên deal';
end $$;

rollback;
