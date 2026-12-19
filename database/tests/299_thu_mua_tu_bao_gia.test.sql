-- Kiểm 299: phân loại 4 loại (phụ kiện, đá, kính, thiết bị; bỏ phí, "tủ bếp", "kính chào"); du_kien_mua đọc ngay từ dòng hàng deal,
--   người không xem được deal bị chặn; gửi mua sớm: bắt lý do, chỉ dòng đã chọn, không trùng, báo người mua, người ngoài / xưởng không gửi được;
--   bàn giao xưởng tự tạo yêu cầu cho phần còn lại, KHÔNG tạo lại dòng đã gửi sớm; tiền dự án cộng đơn mua của yêu cầu gửi sớm. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE (phụ trách deal) · 03 QĐ (xưởng) · 04 MUA (mua hàng công ty bán) · 05 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002990' || x)::uuid, 'u299' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000299a01', 'h-299', 'H299');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000299c01', '30000000-0000-0000-0000-000000299a01', 'ban299', 'Bán 299'),
  ('10000000-0000-0000-0000-000000299c02', '30000000-0000-0000-0000-000000299a01', 'xuong299', 'Xưởng 299');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000299c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000299c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000299a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002990' || x)::uuid, '30000000-0000-0000-0000-000000299a01', ('00000000-0000-0000-0000-0000002990' || x)::uuid, 'NV 299-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000299001', '10000000-0000-0000-0000-000000299c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000299002', '10000000-0000-0000-0000-000000299c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000299003', '10000000-0000-0000-0000-000000299c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000299004', '10000000-0000-0000-0000-000000299c01', 'mua_hang', '2024-01-01'),
  ('20000000-0000-0000-0000-000000299005', '10000000-0000-0000-0000-000000299c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000299a01', '20000000-0000-0000-0000-000000299001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000299c01'), ('xuong', '10000000-0000-0000-0000-000000299c02'),
  ('qd', '20000000-0000-0000-0000-000000299003'), ('mua', '20000000-0000-0000-0000-000000299004');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000299a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000299b01', '30000000-0000-0000-0000-000000299a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 299',
   '20000000-0000-0000-0000-000000299002', '20000000-0000-0000-0000-000000299002', null);   -- B7-R khoá dòng hàng thẻ kết thúc: dựng dòng hàng TRƯỚC, kết thúc thẻ SAU (bên dưới)
insert into t values ('deal', '50000000-0000-0000-0000-000000299b01');
-- dòng hàng như báo giá Excel
insert into public.ban_ghi_dong (id, ban_ghi_id, thu_tu, nhom, ten, don_vi, so_luong, don_gia) values
  ('70000000-0000-0000-0000-000000299f01', pg_temp.v('deal'), 1, 'I. TỦ BẾP', 'Tủ bếp dưới', 'md', 3.2, 5000000),
  ('70000000-0000-0000-0000-000000299f02', pg_temp.v('deal'), 2, 'II. PHỤ KIỆN', 'Bản lề giảm chấn', 'cái', 12, 50000),
  ('70000000-0000-0000-0000-000000299f03', pg_temp.v('deal'), 3, 'III. ĐÁ', 'Mặt đá Kim Sa', 'md', 3.2, 2000000),
  ('70000000-0000-0000-0000-000000299f04', pg_temp.v('deal'), 4, 'IV. KHÁC', 'Kính ốp bếp cường lực', 'm2', 2, 800000),
  ('70000000-0000-0000-0000-000000299f05', pg_temp.v('deal'), 5, 'IV. KHÁC', 'Bếp từ đôi', 'cái', 1, 9000000),
  ('70000000-0000-0000-0000-000000299f06', pg_temp.v('deal'), 6, 'V. THIẾT BỊ', 'Máy rửa bát', 'cái', 1, 12000000),
  ('70000000-0000-0000-0000-000000299f07', pg_temp.v('deal'), 7, 'IV. KHÁC', 'Phí vận chuyển kính', 'chuyến', 1, 500000),
  ('70000000-0000-0000-0000-000000299f08', pg_temp.v('deal'), 8, 'IV. KHÁC', 'Kính chào quý khách — tặng lịch', 'cuốn', 1, 0);
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('deal');   -- deal thắng sau khi đã có dòng hàng

-- ── phân loại ──
do $$ begin
  assert public.loai_mua_ngoai('II. PHỤ KIỆN - THIẾT BỊ', 'Ray', null) = 'phu_kien', 'nhóm phụ kiện – thiết bị vẫn là phụ kiện (268)';
  assert public.loai_mua_ngoai('V. THIẾT BỊ', 'Máy rửa bát', null) = 'thiet_bi' and public.loai_mua_ngoai(null, 'Máy hút mùi kính cong', null) = 'kinh',
    'kính đứng riêng thắng tên thiết bị (đọc nhóm / tên theo thứ tự)';
  assert public.loai_mua_ngoai(null, 'Tủ bếp trên', null) is null and public.loai_mua_ngoai(null, 'Kính chào quý khách', null) is null
     and public.loai_mua_ngoai(null, 'Phí lắp kính', null) is null and public.loai_mua_ngoai(null, 'Gương phòng tắm', null) = 'kinh', 'bỏ tủ bếp, kính chào, phí';
end $$;

-- ── du_kien_mua ──
select pg_temp.la('00000000-0000-0000-0000-000000299002');
do $$ declare v jsonb := public.du_kien_mua(pg_temp.v('deal')); begin
  assert (select string_agg(x ->> 'loai', ',' order by x ->> 'id') from jsonb_array_elements(v -> 'dong') x) = 'phu_kien,da,kinh,thiet_bi,thiet_bi', 'dự kiến: ' || (v -> 'dong')::text;
  assert (select bool_and(x -> 'yeu_cau' = 'null'::jsonb) from jsonb_array_elements(v -> 'dong') x) and (v ->> 'gui_som')::boolean
     and not (v ->> 'da_ban_giao')::boolean and jsonb_array_length(v -> 'yeu_cau') = 0, 'chưa gửi gì, Sale gửi sớm được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000299005');
do $$ begin
  assert pg_temp.loi(format('select public.du_kien_mua(%L)', pg_temp.v('deal'))) like 'Không có quyền xem%', 'Sale khác không xem';
  assert pg_temp.loi(format('select public.gui_mua_som(%L, %L, %L)', pg_temp.v('deal'), array['70000000-0000-0000-0000-000000299f03']::uuid[], 'Gấp')) like 'Cần quyền%', 'Sale khác không gửi';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000299003');
do $$ begin
  assert pg_temp.loi(format('select public.gui_mua_som(%L, %L, %L)', pg_temp.v('deal'), array['70000000-0000-0000-0000-000000299f03']::uuid[], 'Gấp')) like 'Cần quyền%', 'xưởng không gửi';
end $$;

-- ── gửi mua sớm: chỉ đá ──
select pg_temp.la('00000000-0000-0000-0000-000000299002');
do $$ begin
  assert pg_temp.loi(format('select public.gui_mua_som(%L, %L, %L)', pg_temp.v('deal'), array['70000000-0000-0000-0000-000000299f03']::uuid[], ' ')) = 'Ghi lý do gửi mua sớm', 'bắt lý do';
  assert public.gui_mua_som(pg_temp.v('deal'), array['70000000-0000-0000-0000-000000299f03', '70000000-0000-0000-0000-000000299f01']::uuid[], 'Đá đặt trước 10 ngày') = 1,
    'chỉ dòng cần mua trong số đã chọn';
  assert public.gui_mua_som(pg_temp.v('deal'), array['70000000-0000-0000-0000-000000299f03']::uuid[], 'Lần hai') = 0, 'không trùng';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('deal') and cong_ty_id = pg_temp.v('ban') and loai_mua = 'da'
          and ghi_chu like 'Gửi mua sớm: Đá đặt trước 10 ngày%' and trang_thai = 'cho_mua') = 1, 'yêu cầu ở công ty bán';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('mua') and noi_dung = 'Có cập nhật mới ở [CRM — Kinh doanh #1]') = 1 and not exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('mua') and noi_dung like '1 món cần mua sớm%'),
    'báo người mua hàng: ngoài công ty của thẻ, không xem được → chỉ mã thẻ (PII-4; kỳ vọng cũ: "1 món cần mua sớm…" đầy đủ)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000299004');
do $$ begin
  assert exists (select 1 from jsonb_array_elements(public.ds_yeu_cau_cho_mua(pg_temp.v('ban'))) x where x ->> 'loai_mua' = 'da'), 'trang Mua hàng thấy yêu cầu';
end $$;

-- ── bàn giao xưởng: phần còn lại tự thành yêu cầu ở xưởng, đá không tạo lại ──
select pg_temp.la('00000000-0000-0000-0000-000000299002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
do $$ begin
  assert (select string_agg(loai_mua, ',' order by loai_mua) from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('sx')) = 'kinh,phu_kien,thiet_bi,thiet_bi',
    'xưởng: ' || coalesce((select string_agg(loai_mua || ':' || ten, ', ') from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('sx')), '-');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000299002');
do $$ declare v jsonb := public.du_kien_mua(pg_temp.v('deal')); begin
  assert (select bool_and(x -> 'yeu_cau' <> 'null'::jsonb) from jsonb_array_elements(v -> 'dong') x) and (v ->> 'da_ban_giao')::boolean
     and jsonb_array_length(v -> 'yeu_cau') = 5, 'sau bàn giao: mọi dòng đã có yêu cầu: ' || v::text;
  assert (select (x -> 'yeu_cau' ->> 'som')::boolean from jsonb_array_elements(v -> 'dong') x where x ->> 'loai' = 'da'), 'đá ghi là gửi sớm';
end $$;

-- ── tiền dự án: đơn mua của yêu cầu gửi sớm ──
reset role;
insert into public.don_mua (id, he_sinh_thai_id, cong_ty_id, so, trang_thai) values
  ('61000000-0000-0000-0000-000000299e01', '30000000-0000-0000-0000-000000299a01', pg_temp.v('ban'), 1, 'da_gui');
insert into public.don_mua_dong (don_mua_id, thu_tu, ten, so_luong, don_gia, yeu_cau_id)
select '61000000-0000-0000-0000-000000299e01', 1, ten, 3, 1500000, id from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('deal');
select pg_temp.la('00000000-0000-0000-0000-000000299001');
do $$ declare v jsonb := public.tien_du_an(pg_temp.v('deal')); begin
  assert (select (x ->> 'so_tien')::numeric from jsonb_array_elements(v -> 'chi_phi') x where x ->> 'nguon' = 'mua_hang') = 4500000, 'mua hàng: ' || (v -> 'chi_phi')::text;
end $$;

rollback;
