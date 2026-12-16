-- Kiểm 562: phiếu nhận (ngày, số chứng từ NCC, hàng lỗi ghi riêng không vào kho), đóng đơn còn thiếu (phần thiếu trở lại chờ mua),
--   nhật ký điểm chốt (gửi đơn, sửa NCC, sửa kho, nhận, đóng), không xuất kho cho thẻ Sản xuất đã kết thúc. ROLLBACK.
--   01 QT (quản trị: mua + duyệt + kho) · 02 SALE (nhân viên) · 03 QĐ xưởng. Deal và xưởng cùng công ty.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005620' || x)::uuid, 'u562' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000562a01', 'h-562', 'H562');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000562c01', '30000000-0000-0000-0000-000000562a01', 'ban562', 'Bán + xưởng 562');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000562c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000562a01' and k.ma in ('kinh_doanh', 'san_xuat') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005620' || x)::uuid, '30000000-0000-0000-0000-000000562a01', ('00000000-0000-0000-0000-0000005620' || x)::uuid, 'NV 562-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000562001', '10000000-0000-0000-0000-000000562c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000562002', '10000000-0000-0000-0000-000000562c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000562003', '10000000-0000-0000-0000-000000562c01', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000562a01'), ('ct', '10000000-0000-0000-0000-000000562c01'),
  ('qt', '20000000-0000-0000-0000-000000562001'), ('sale', '20000000-0000-0000-0000-000000562002'), ('qd', '20000000-0000-0000-0000-000000562003');
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('ct'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
values (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal 562', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Deal 562';

select pg_temp.la('00000000-0000-0000-0000-000000562002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('ct'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
insert into public.hang_hoa (id, he_sinh_thai_id, cong_ty_id, ma, ten, don_vi, gia_von) values
  ('70000000-0000-0000-0000-000000562f01', pg_temp.v('hst'), pg_temp.v('ct'), 'MDF562', 'Ván MDF 562', 'tấm', 300000);
insert into t values ('mdf', '70000000-0000-0000-0000-000000562f01');
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, nguoi_tao) values
  (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('sx'), null, 'Đá thạch anh 562', 'tấm', 10, pg_temp.v('sale')),
  (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('sx'), pg_temp.v('mdf'), 'Ván MDF 562', 'tấm', 5, pg_temp.v('sale'));
insert into t select 'yc_da', id from public.yeu_cau_vat_tu where ten = 'Đá thạch anh 562';
insert into t select 'yc_mdf', id from public.yeu_cau_vat_tu where ten = 'Ván MDF 562';
insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten) values (pg_temp.v('hst'), pg_temp.v('ct'), 'NCC 562');
insert into t select 'ncc', id from public.nha_cung_cap where ten = 'NCC 562';
create function pg_temp.dong_cua(yc text) returns uuid language sql security definer as $$
  select id from public.don_mua_dong where yeu_cau_id = pg_temp.v(yc) $$;
grant execute on function pg_temp.dong_cua(text) to authenticated;

-- ── 1. QT: thêm kho (nhật ký), lập đơn 2 dòng, gửi (nhật ký) ──
select pg_temp.la('00000000-0000-0000-0000-000000562001');
do $$ begin
  insert into t values ('kho', public.luu_kho(pg_temp.v('ct'), null, '{"ten": "Kho 562"}'));
  insert into t values ('dm', public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'), 'kho_id', pg_temp.v('kho'),
    'dong', jsonb_build_array(
      jsonb_build_object('ten', 'Đá thạch anh', 'so_luong', 10, 'don_gia', 1000000, 'yeu_cau_id', pg_temp.v('yc_da')),
      jsonb_build_object('ten', 'Ván MDF', 'hang_hoa_id', pg_temp.v('mdf'), 'so_luong', 5, 'don_gia', 300000, 'yeu_cau_id', pg_temp.v('yc_mdf'))))));
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm'), 'da_gui');
  perform public.luu_ncc(pg_temp.v('ct'), pg_temp.v('ncc'), '{"sdt": "0912345678"}');
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'don_mua' and ban_ghi_id = pg_temp.v('dm')::text and sau ->> 'trang_thai' = 'da_gui'
                 and truoc ->> 'trang_thai' = 'nhap'), 'nhật ký gửi đơn';
  assert exists (select 1 from public.nhat_ky where bang = 'nha_cung_cap' and hanh_dong = 'UPDATE' and ban_ghi_id = pg_temp.v('ncc')::text
                 and truoc ->> 'sdt' is null and sau ->> 'sdt' = '0912345678'), 'nhật ký sửa NCC có trước / sau';
  assert exists (select 1 from public.nhat_ky where bang = 'kho' and hanh_dong = 'INSERT' and ban_ghi_id = pg_temp.v('kho')::text), 'nhật ký thêm kho';
end $$;

-- ── 2. Nhận hàng lần 1: đá đạt 4 + lỗi 1, ván đạt 3 + lỗi 2 ──
select pg_temp.la('00000000-0000-0000-0000-000000562001');
create function pg_temp.nhan(p_ds jsonb, p_phieu jsonb) returns text language plpgsql as $$
begin perform public.nhan_hang_don_mua(pg_temp.v('dm'), null, p_ds, p_phieu); return 'OK'; exception when others then return sqlerrm; end $$;
do $$ declare ds jsonb; v jsonb; begin
  ds := jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong_cua('yc_da'), 'so_luong', 4, 'so_loi', 1),
                          jsonb_build_object('dong_id', pg_temp.dong_cua('yc_mdf'), 'so_luong', 3, 'so_loi', 2));
  assert pg_temp.nhan(ds, '{"so_chung_tu": "PGH-001"}') = 'Có hàng lỗi — ghi tình trạng ở ô Ghi chú', 'hàng lỗi phải ghi tình trạng';
  assert pg_temp.nhan(ds, jsonb_build_object('ngay_nhan', pg_temp.ngay(1), 'ghi_chu', 'Nứt góc')) = 'Ngày nhận không được sau hôm nay', 'không nhận ngày mai';
  assert pg_temp.nhan(jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong_cua('yc_da'), 'so_luong', 0, 'so_loi', 0)), '{}')
         = 'Nhập số đạt hoặc số lỗi của ít nhất một dòng', 'phiếu rỗng bị chặn';
  assert pg_temp.nhan(ds, '{"so_chung_tu": "PGH-001", "ghi_chu": "1 tấm đá nứt góc, 2 tấm ván cong"}') = 'OK', 'nhận lần 1';
  v := public.chi_tiet_don_mua(pg_temp.v('dm'));
  assert v ->> 'trang_thai' = 've_mot_phan', 'về một phần: ' || (v ->> 'trang_thai');
  assert jsonb_array_length(v -> 'phieu_nhan') = 1 and v -> 'phieu_nhan' -> 0 ->> 'so_chung_tu' = 'PGH-001'
     and (select sum((x ->> 'so_loi')::numeric) from jsonb_array_elements(v -> 'phieu_nhan' -> 0 -> 'dong') x) = 3, 'phiếu nhận có số lỗi: ' || (v -> 'phieu_nhan')::text;
  assert (select sum((x ->> 'da_nhan')::numeric) from jsonb_array_elements(v -> 'dong') x) = 7, 'đã nhận chỉ tính số đạt';
end $$;
reset role;
do $$ begin
  assert (select so_luong from public.ton_mot(pg_temp.v('kho'), pg_temp.v('mdf'))) = 3, 'kho chỉ vào 3 tấm đạt, không vào 2 tấm lỗi';
  assert exists (select 1 from public.nhat_ky where bang = 'phieu_nhan' and sau ->> 'so_chung_tu' = 'PGH-001' and (sau ->> 'so_loi')::numeric = 3), 'nhật ký phiếu nhận';
  begin update public.phieu_nhan set so_chung_tu = 'sửa' where don_mua_id = pg_temp.v('dm'); raise exception 'LỖI: sửa phiếu nhận';
    exception when raise_exception then assert sqlerrm like 'Sổ kho chỉ ghi thêm%', sqlerrm; end;
end $$;

-- ── 3. Đóng đơn còn thiếu ──
select pg_temp.la('00000000-0000-0000-0000-000000562002');
do $$ declare e text := pg_temp.loi(format('select public.dong_don_mua(%L, %L)', pg_temp.v('dm'), 'NCC hết hàng')); begin
  assert e like 'Cần quyền duyệt đơn mua%', 'Sale không đóng đơn: ' || coalesce(e, 'ĐÓNG ĐƯỢC');
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000562001');
do $$ declare v jsonb; begin
  assert pg_temp.loi(format('select public.dong_don_mua(%L, %L)', pg_temp.v('dm'), 'x')) like 'Ghi lý do đóng đơn%', 'lý do ngắn';
  perform public.dong_don_mua(pg_temp.v('dm'), 'NCC hết đá, giao bù không kịp');
  v := public.chi_tiet_don_mua(pg_temp.v('dm'));
  assert v ->> 'trang_thai' = 'dong' and v ->> 'ly_do_dong' = 'NCC hết đá, giao bù không kịp', 'đơn đã đóng: ' || (v ->> 'trang_thai');
  assert pg_temp.nhan(jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong_cua('yc_da'), 'so_luong', 1)), '{}') like 'Đơn chưa gửi hoặc đã nhận đủ%', 'đơn đóng không nhận nữa';
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.yeu_cau_vat_tu where id = pg_temp.v('yc_da')) = 'da_ve'
     and (select trang_thai from public.yeu_cau_vat_tu where id = pg_temp.v('yc_mdf')) = 'da_ve', 'dòng gốc giữ phần đã về';
  assert exists (select 1 from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('sx') and ten = 'Đá thạch anh 562' and so_luong = 6 and trang_thai = 'cho_mua'
                 and nguoi_tao = pg_temp.v('sale') and ghi_chu like 'Phần còn thiếu của đơn DM-%'), 'đá thiếu 6 trở lại chờ mua';
  assert exists (select 1 from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('sx') and hang_hoa_id = pg_temp.v('mdf') and so_luong = 2 and trang_thai = 'cho_mua'), 'ván thiếu 2 trở lại chờ mua';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and noi_dung like 'Đơn mua DM-%đã đóng còn thiếu%'), 'Sale (người tạo yêu cầu) được báo';
  assert exists (select 1 from public.nhat_ky where bang = 'don_mua' and ban_ghi_id = pg_temp.v('dm')::text and sau ->> 'trang_thai' = 'dong'
                 and (sau ->> 'yeu_cau_tro_lai')::int = 2), 'nhật ký đóng đơn';
end $$;

-- ── 4. Đơn chưa nhận gì không đóng được (huỷ thay); xuất kho cho thẻ Sản xuất đã kết thúc bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000562001');
do $$ declare v_dm uuid; begin
  v_dm := public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Keo', 'so_luong', 1, 'don_gia', 1000))));
  perform public.doi_trang_thai_don_mua(v_dm, 'da_gui');
  assert pg_temp.loi(format('select public.dong_don_mua(%L, %L)', v_dm, 'NCC hết hàng')) like 'Chỉ đóng được đơn đã về một phần%', 'chưa nhận gì thì huỷ, không đóng';
  perform public.xuat_kho(pg_temp.v('kho'), jsonb_build_array(jsonb_build_object('hang_hoa_id', pg_temp.v('mdf'), 'so_luong', 1)), pg_temp.v('sx'), null);
end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('sx');
select pg_temp.la('00000000-0000-0000-0000-000000562001');
do $$ begin
  assert pg_temp.loi(format('select public.xuat_kho(%L, %L::jsonb, %L, null)', pg_temp.v('kho'),
    jsonb_build_array(jsonb_build_object('hang_hoa_id', pg_temp.v('mdf'), 'so_luong', 1)), pg_temp.v('sx'))) like 'Thẻ Sản xuất đã kết thúc%', 'không xuất cho thẻ đã kết thúc';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from pg_proc where proname = 'nhan_hang_don_mua' and pronargs = 3), 'bỏ bản 3 tham số';
  assert not has_function_privilege('anon', 'public.dong_don_mua(uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.dong_don_mua(uuid, text)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
