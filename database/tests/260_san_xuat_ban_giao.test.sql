-- Kiểm 260 (+261, chạy chung): bàn giao CRM → Sản xuất ở công ty xưởng khác, cờ cột chặn, hạng mục không giá, tiếp nhận, hạn theo ngày lắp,
--   đổi ngày lắp, quyền vai trò Quản đốc / Thợ xưởng, đọc cho AI. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST, quản lý công ty bán) · 02 SALE (nhân viên, phụ trách deal) · 03 QĐ (quản đốc xưởng) · 04 THỢ · 05 NGOÀI (nhân viên công ty bán)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002600' || x)::uuid, 'u260' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000260a01', 'h-260', 'H260');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000260c01', '30000000-0000-0000-0000-000000260a01', 'ban260', 'Bán 260'),
  ('10000000-0000-0000-0000-000000260c02', '30000000-0000-0000-0000-000000260a01', 'xuong260', 'Xưởng 260');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000260c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000260c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000260a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002600' || x)::uuid, '30000000-0000-0000-0000-000000260a01', ('00000000-0000-0000-0000-0000002600' || x)::uuid, 'NV 260-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000260001', '10000000-0000-0000-0000-000000260c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000260002', '10000000-0000-0000-0000-000000260c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000260003', '10000000-0000-0000-0000-000000260c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000260004', '10000000-0000-0000-0000-000000260c02', 'tho_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000260005', '10000000-0000-0000-0000-000000260c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000260a01', '20000000-0000-0000-0000-000000260001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- đọc thẳng (bỏ qua quyền) để kiểm kết quả
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.so_dong(p uuid) returns int language sql security definer as $$
  select count(*)::int from public.ban_ghi_dong where ban_ghi_id = p and don_gia = 0 $$;
grant execute on function pg_temp.so_dong(uuid) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.so_tb(text, text) to authenticated;
create function pg_temp.ds_buoc(p_co jsonb) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai) || coalesce(p_co -> id::text, '{}') order by thu_tu)
  from public.module_buoc where pipeline_id = pg_temp.v('pl') and dang_hoat_dong $$;
grant execute on function pg_temp.ds_buoc(jsonb) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000260c01'), ('xuong', '10000000-0000-0000-0000-000000260c02'),
  ('qt', '20000000-0000-0000-0000-000000260001'), ('sale', '20000000-0000-0000-0000-000000260002'), ('qd', '20000000-0000-0000-0000-000000260003'),
  ('tho', '20000000-0000-0000-0000-000000260004'), ('ngoai', '20000000-0000-0000-0000-000000260005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000260a01' and ma = 'crm';
insert into t select 'sx', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000260a01' and ma = 'san_xuat';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'lead1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong and chuyen_sang is null order by thu_tu limit 1;
-- d2 = cột chốt (thắng, có cờ sang Khách) — chỗ đặt cờ bàn giao Sản xuất thực tế
insert into t select 'd2', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx1', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx2', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('sx') and ten = 'Phân loại';
-- công ty bán không có xưởng (như Vạn Phú Thành) — chỉ Xưởng 260 dùng Sản xuất
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('sx');
-- người mặc định cột bắt đầu ở xưởng = quản đốc
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx1'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
-- deal ở d1, phụ trách SALE, khách có SĐT, 2 dòng hàng có giá
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
  ('40000000-0000-0000-0000-000000260d01', '30000000-0000-0000-0000-000000260a01', pg_temp.v('ban'), 'khach', 'Chị Lan 260', '0903260260');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000260b01', '30000000-0000-0000-0000-000000260a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Lan',
   pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000260d01');
insert into t values ('deal', '50000000-0000-0000-0000-000000260b01');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia, quy_cach) values
  (pg_temp.v('deal'), 1, 'Tủ bếp dưới', 'md', 3.5, 4500000, 'Ngang 3500'), (pg_temp.v('deal'), 2, 'Đá bàn bếp', 'md', 3.5, 2000000, null);

do $$ begin
  assert pg_temp.v('d1') is not null and pg_temp.v('d2') is not null and pg_temp.v('sx2') is not null and pg_temp.v('pl_loai') is not null, 'đủ dữ liệu mẫu';
  assert has_column_privilege('authenticated', 'public.module_buoc', 'tao_san_xuat', 'select')
     and has_column_privilege('authenticated', 'public.ban_ghi', 'ngay_lap', 'select'), 'authenticated đọc được cột mới';
end $$;

-- ── Cấu hình (quản trị HST): cờ bàn giao ở d2, hạn theo ngày lắp ở Sản xuất ──
select pg_temp.la('00000000-0000-0000-0000-000000260001');
do $$ begin
  assert pg_temp.loi(format('select public.luu_pipeline(%L, null, %L)', pg_temp.v('pl'), pg_temp.ds_buoc(jsonb_build_object(pg_temp.v('lead1'), '{"tao_san_xuat": true}'::jsonb))))
    like 'Cờ "Bàn giao Sản xuất" chỉ đặt ở giai đoạn Deal%', 'cờ ở Lead bị chặn: ' || coalesce(pg_temp.loi(format('select public.luu_pipeline(%L, null, %L)', pg_temp.v('pl'), pg_temp.ds_buoc(jsonb_build_object(pg_temp.v('lead1'), '{"tao_san_xuat": true}'::jsonb)))), 'không lỗi');
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc(jsonb_build_object(pg_temp.v('d2'), '{"tao_san_xuat": true}'::jsonb)));
  assert (pg_temp.bg('d2')).id is null or (select tao_san_xuat from public.module_buoc where id = pg_temp.v('d2')), 'lưu cờ';
  perform public.dat_han_buoc(pg_temp.v('sx'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('sx1'), 'han_ngay', null, 'so_ngay_truoc_lap', 10),
                                                               jsonb_build_object('buoc_id', pg_temp.v('sx2'), 'han_ngay', null, 'so_ngay_truoc_lap', 7)));
  assert (select so_ngay_truoc_lap from public.module_buoc where id = pg_temp.v('sx2')) = 7, 'lưu số ngày trước lắp';
end $$;

-- ── SALE bàn giao ──
select pg_temp.la('00000000-0000-0000-0000-000000260002');
do $$ declare v_ds jsonb; v_sx uuid; begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('deal'), pg_temp.v('d2'))) like 'Cần bàn giao Sản xuất trước khi vào%', 'cột có cờ chặn khi chưa có thẻ SX';
  v_ds := public.ds_cong_ty_xuong(pg_temp.v('deal'));
  assert v_ds -> 'cong_ty' @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('xuong'))) and not (v_ds -> 'cong_ty' @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('ban')))),
    'chỉ liệt kê công ty có Sản xuất: ' || (v_ds -> 'cong_ty')::text;
  assert v_ds -> 'truong' @> '[{"ten": "Phân loại", "bat_buoc": true}]', 'có trường Phân loại';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('ban'), '{}')) = 'Công ty này chưa dùng module Sản xuất', 'công ty không có xưởng';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'), '{"ngay_lap": "2027-03-20"}'))
    like 'Chưa điền trường bắt buộc: Phân loại%', 'thiếu phân loại';
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-03-20', 'buoc_id', pg_temp.v('d2'),
            'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  insert into t values ('the', v_sx);
  assert (pg_temp.bg('the')).cong_ty_id = pg_temp.v('xuong') and (pg_temp.bg('the')).module_id = pg_temp.v('sx'), 'thẻ SX thuộc công ty xưởng';
  assert (pg_temp.bg('the')).phu_trach_id = pg_temp.v('qd'), 'sale không thuộc xưởng → người mặc định phụ trách';
  assert (pg_temp.bg('the')).ngay_lap = '2027-03-20' and (pg_temp.bg('the')).han_chot = '2027-03-10', 'hạn = ngày lắp − 10';
  assert (pg_temp.bg('the')).truong ->> pg_temp.v('pl_loai')::text = 'Tủ bếp', 'phân loại';
  assert (select nhom from public.module_buoc where id = (pg_temp.bg('deal')).buoc_id) = 'khach' and (pg_temp.bg('deal')).ngay_lap = '2027-03-20',
    'deal qua cột chốt (cờ bàn giao) → sang Khách + giữ ngày lắp';
  assert pg_temp.so_dong(v_sx) = 2, 'chụp 2 hạng mục, giá 0';
  assert pg_temp.so_tb('qd', 'Lệnh sản xuất mới%') = 1, 'báo quản đốc';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'), '{}')) = 'Deal này đã có thẻ Sản xuất', 'không tạo trùng';
end $$;

-- ── QĐ (xưởng): thấy thẻ, không thấy giá / SĐT, tiếp nhận, chuyển cột ──
select pg_temp.la('00000000-0000-0000-0000-000000260003');
do $$ declare v jsonb; begin
  v := public.ds_ban_ghi(pg_temp.v('xuong'), pg_temp.v('sx'))  -> 0;
  assert v ->> 'id' = pg_temp.v('the')::text and (v ->> 'tu_crm')::boolean and v ->> 'khach_sdt' is null, 'Kanban xưởng: ' || v::text;
  assert (pg_temp.bg('the')).doi_tac_id is null and (pg_temp.bg('the')).mo_ta like 'Khách: Chị Lan 260%' and (pg_temp.bg('the')).mo_ta not like '%0903%',
    'xưởng khác công ty: tên khách trong mô tả, không SĐT';
  assert v -> 'viec' is not null and v ->> 'tiep_nhan_luc' is null, 'có [việc xong, tổng] + chưa tiếp nhận';
  v := public.ds_hang_muc(pg_temp.v('the'));
  assert jsonb_array_length(v) = 2 and v -> 0 ->> 'ten' = 'Tủ bếp dưới' and not (v -> 0 ? 'don_gia') and v -> 0 ->> 'quy_cach' = 'Ngang 3500', 'hạng mục không giá';
  assert pg_temp.loi(format('select public.ds_dong_ban_ghi(%L)', pg_temp.v('the'))) like 'Cần quyền "Xem giá trị tiền"%', 'quản đốc không xem tiền';
  assert pg_temp.loi(format('select public.chi_tiet_ban_ghi(%L)', pg_temp.v('deal'))) like 'Không có quyền xem%', 'xưởng không mở được deal';
  perform public.tiep_nhan_the(pg_temp.v('the'));
  assert (pg_temp.bg('the')).tiep_nhan_boi = pg_temp.v('qd') and (pg_temp.bg('the')).tiep_nhan_luc is not null, 'tiếp nhận';
  assert pg_temp.loi(format('select public.tiep_nhan_the(%L)', pg_temp.v('the'))) = 'Thẻ đã được tiếp nhận', 'một lần';
  assert public.chi_tiet_ban_ghi(pg_temp.v('the')) ->> 'tiep_nhan_ten' = 'NV 260-03', 'chi tiết có tên người tiếp nhận';
  perform public.chuyen_buoc(pg_temp.v('the'), pg_temp.v('sx2'));
  assert (pg_temp.bg('the')).han_chot = '2027-03-13', 'sang cột 2: hạn = ngày lắp − 7';
  v := public.tra_san_xuat();
  assert v -> 0 ->> 'so' is not null and (v -> 0 ->> 'da_tiep_nhan')::boolean and v -> 0 ->> 'phan_loai' = 'Tủ bếp' and not (v -> 0 ? 'khach_sdt'), 'AI đọc: ' || (v -> 0)::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000260002');
do $$ begin
  assert pg_temp.so_tb('sale', '%đã tiếp nhận%') = 1, 'báo sale khi xưởng tiếp nhận';
  -- đổi ngày lắp ở deal → thẻ SX nhận theo, hạn tính lại theo cột đang đứng, báo quản đốc
  perform public.dat_ngay_lap(pg_temp.v('deal'), '2027-04-01', 'Thử dời ngày', 'noi_bo');
  assert (pg_temp.bg('the')).ngay_lap = '2027-04-01' and (pg_temp.bg('the')).han_chot = '2027-03-25', 'đổi ngày lắp';
  assert pg_temp.so_tb('qd', 'Ngày lắp của%20/03/2027 → 01/04/2027 — Dời ngày lắp (nội bộ): Thử dời ngày') = 1, 'báo xưởng ngày lắp đổi';
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L)', pg_temp.v('the'), '2027-04-02')) like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt"%'
      or pg_temp.loi(format('select public.dat_ngay_lap(%L, %L)', pg_temp.v('the'), '2027-04-02')) like 'Ngày lắp đặt ở deal%', 'không đặt ngày lắp ở thẻ SX';
  assert pg_temp.loi(format('select public.ds_hang_muc(%L)', pg_temp.v('deal'))) = 'Thẻ CRM xem dòng hàng ở khối Báo giá', 'ds_hang_muc không mở dòng CRM';
end $$;

-- ── THỢ: chỉ thẻ mình tham gia, không chốt ──
select pg_temp.la('00000000-0000-0000-0000-000000260004');
do $$ begin
  assert jsonb_array_length(public.ds_ban_ghi(pg_temp.v('xuong'), pg_temp.v('sx'))) = 0, 'thợ chưa tham gia → không thấy';
  assert pg_temp.loi(format('select public.ds_hang_muc(%L)', pg_temp.v('the'))) like 'Không có quyền xem%', 'thợ ngoài thẻ không đọc hạng mục';
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('the'), pg_temp.v('tho'), 'tham_gia');
select pg_temp.la('00000000-0000-0000-0000-000000260004');
do $$ begin
  assert jsonb_array_length(public.ds_ban_ghi(pg_temp.v('xuong'), pg_temp.v('sx'))) = 1, 'thợ tham gia → thấy';
  assert jsonb_array_length(public.ds_hang_muc(pg_temp.v('the'))) = 2, 'thợ đọc hạng mục';
  assert not public.co_quyen_ban_ghi(pg_temp.v('the'), 'chot') and not public.co_quyen_ban_ghi(pg_temp.v('the'), 'xem_nhay_cam')
     and public.co_quyen_ban_ghi(pg_temp.v('the'), 'chuyen_buoc'), 'thợ: chuyển cột được, không chốt / xem tiền';
  assert not public.co_quyen(pg_temp.v('xuong'), 'crm.xem'), 'thợ không có quyền CRM';
end $$;

-- ── NGOÀI (công ty bán, không ở xưởng): AI không thấy thẻ xưởng ──
select pg_temp.la('00000000-0000-0000-0000-000000260005');
do $$ begin
  assert jsonb_array_length(public.tra_san_xuat()) = 0, 'người ngoài xưởng không thấy';
end $$;

-- ── 261: cấu hình module + vai trò ──
reset role;
do $$ begin
  assert (select chuc_nang ->> 'viec' from public.module where id = pg_temp.v('sx')) = 'true', 'bật khối Việc cho Sản xuất';
  assert not exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000260a01'
                     and vai_tro in ('quan_doc_xuong', 'tho_xuong') and (quyen like 'crm.%' or quyen like 'marketing.%' or quyen = 'san_xuat.xem_nhay_cam')), 'vai trò xưởng không có CRM / tiền';
  assert exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000260a01' and vai_tro = 'quan_doc_xuong' and quyen = 'san_xuat.chot' and pham_vi = 'cong_ty'), 'quản đốc chốt cả công ty';
  -- chỉ kiểm khi CSDL có HST khác (chạy trên CSDL thử có dữ liệu); PGlite rỗng thì bỏ qua
  assert not exists (select 1 from public.he_sinh_thai where id <> '30000000-0000-0000-0000-000000260a01')
      or exists (select 1 from public.vai_tro where ma = 'tho_xuong' and he_sinh_thai_id = (select id from public.he_sinh_thai where id <> '30000000-0000-0000-0000-000000260a01' limit 1)), 'HST có sẵn cũng có vai trò';
end $$;

rollback;
