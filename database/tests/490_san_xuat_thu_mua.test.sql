-- Kiểm 490–493 (thử vai: bai-hoc 5.1 #2, #14; bai-hoc-2 5.1 #6–#9). Công ty bán + xưởng KHÁC công ty (chéo). ROLLBACK.
--   490: cọc chưa thu bắt lý do + báo người xem tiền (không số tiền); hạng mục theo hoá đơn chính; ngày cần = ngày hoàn thiện.
--   491: đơn phát sinh / làm lại mang hạng mục (chọn + dòng mới, giá 0), ngày lắp + hạn riêng, báo quản đốc; màu / mã vật liệu.
--   492: tin đặt / về / đổi ngày hẹn / huỷ tới phụ trách thẻ; huỷ đơn → tạm dừng; mua tiếp; xưởng thấy trạng thái đơn (không giá);
--        thành viên chéo công ty không thấy thêm; tin đổi ngày lắp tới quản đốc khi thẻ chưa phụ trách.
--   493: phát sinh giảm báo xưởng (không tiền, không lý do); đảo phát sinh; rút hạn; chặn gia hạn sau đảo.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị cả bán + xưởng: xem tiền bán, mua hàng xưởng) · 02 SALE · 03 QĐ xưởng · 06 SALE2 (bán, không dính deal)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004900' || x)::uuid, 'u490' || x || '@t.local' from unnest(array['01','02','03','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000490a01', 'h-490', 'H490');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000490c01', '30000000-0000-0000-0000-000000490a01', 'ban490', 'Bán 490'),
  ('10000000-0000-0000-0000-000000490c02', '30000000-0000-0000-0000-000000490a01', 'xuong490', 'Xưởng 490');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000490c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000490c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000490a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004900' || x)::uuid, '30000000-0000-0000-0000-000000490a01', ('00000000-0000-0000-0000-0000004900' || x)::uuid, 'NV 490-' || x, '2024-01-01'
from unnest(array['01','02','03','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000490001', '10000000-0000-0000-0000-000000490c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000490001', '10000000-0000-0000-0000-000000490c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000490002', '10000000-0000-0000-0000-000000490c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000490003', '10000000-0000-0000-0000-000000490c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000490006', '10000000-0000-0000-0000-000000490c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
-- số thông báo của người k_nv giống mẫu (và trỏ thẻ k_the nếu có)
create function pg_temp.tb(k_nv text, p_mau text, k_the text default null) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(k_nv) and noi_dung like p_mau
    and (k_the is null or ban_ghi_id = pg_temp.v(k_the)) $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000490a01'), ('ban', '10000000-0000-0000-0000-000000490c01'), ('xuong', '10000000-0000-0000-0000-000000490c02'),
  ('qt', '20000000-0000-0000-0000-000000490001'), ('sale', '20000000-0000-0000-0000-000000490002'), ('qd', '20000000-0000-0000-0000-000000490003'),
  ('sale2', '20000000-0000-0000-0000-000000490006');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
create function pg_temp.deal(k text) returns void language sql as $$
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
  values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'),
          coalesce((select max(so) from public.ban_ghi where module_id = pg_temp.v('crm')), 0) + 1, 'Deal ' || k, pg_temp.v('sale'), pg_temp.v('sale'), now());
  insert into t select k, id from public.ban_ghi where module_id = pg_temp.v('crm') and tieu_de = 'Deal ' || k;
$$;
-- bàn giao (đang là người gọi) sang xưởng, lắp sau 20 ngày; p_ly: lý do cọc
create function pg_temp.sx(k text, p_deal text, p_ly text default null) returns void language plpgsql as $$
begin
  insert into t values (k, public.tao_the_san_xuat(pg_temp.v(p_deal), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))
      || case when p_ly is not null then jsonb_build_object('ly_do_coc', p_ly) else '{}' end));
end $$;
grant execute on function pg_temp.sx(text, text, text) to authenticated;

select pg_temp.deal('hm');     -- hạng mục theo hoá đơn
select pg_temp.deal('coc');    -- cọc quá hạn chưa thu
select pg_temp.deal('tl');     -- đợt hạn tương lai

-- ══ 490 #8: hạng mục = hoá đơn chính (không phải đơn hàng cũ, không phải hoá đơn phát sinh) ══
-- B7-R khoá dòng hàng thẻ kết thúc: mở thẻ deal, dựng dòng hàng, rồi kết thúc lại (dựng test; giữ ý kiểm hạng mục theo hoá đơn chính)
update public.ban_ghi set ket_thuc_luc = null where id = pg_temp.v('hm');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, so_luong, don_gia) values (pg_temp.v('hm'), 1, 'Tủ áo (dòng deal)', 1, 40000000);
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('hm');
insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tao_luc) values
  (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('hm'), 'don_hang', 1, 'moi', now() - interval '2 hour'),
  (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('hm'), 'hoa_don', 1, 'chua_thu', now() - interval '1 hour'),
  (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('hm'), 'hoa_don', 2, 'chua_thu', now());
insert into t select 'dh', id from public.chung_tu where ban_ghi_id = pg_temp.v('hm') and loai = 'don_hang';
insert into t select 'hd', id from public.chung_tu where ban_ghi_id = pg_temp.v('hm') and loai = 'hoa_don' and so = 1;
insert into t select 'hd_ps', id from public.chung_tu where ban_ghi_id = pg_temp.v('hm') and loai = 'hoa_don' and so = 2;
insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue) values
  (pg_temp.v('dh'), 1, 'Tủ áo (đơn cũ)', 'bộ', 1, 40000000, 0, 0),
  (pg_temp.v('hd'), 1, 'Tủ bếp', 'bộ', 1, 60000000, 0, 0),
  (pg_temp.v('hd'), 2, 'Kệ tivi', 'bộ', 1, 18000000, 0, 0),
  (pg_temp.v('hd'), 3, 'BẾP TỪ', 'cái', 1, 15000000, 0, 0),
  (pg_temp.v('hd_ps'), 1, 'Phát sinh: Thêm tủ', 'lần', 1, 12000000, 0, 0);
insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_tien, hoa_don_id) values (pg_temp.v('hm'), 'Thêm tủ', true, 12000000, pg_temp.v('hd_ps'));

select pg_temp.la('00000000-0000-0000-0000-000000490002');
do $$ begin perform pg_temp.sx('sx1', 'hm'); end $$;
reset role;
do $$ declare x public.ban_ghi := pg_temp.bg('sx1'); begin
  assert (select string_agg(ten, '|' order by thu_tu) from public.ban_ghi_dong where ban_ghi_id = x.id) = 'Tủ bếp|Kệ tivi|BẾP TỪ',
    'hạng mục theo hoá đơn chính: ' || coalesce((select string_agg(ten, '|' order by thu_tu) from public.ban_ghi_dong where ban_ghi_id = x.id), 'trống');
  assert not exists (select 1 from public.ban_ghi_dong where ban_ghi_id = x.id and don_gia <> 0), 'hạng mục xưởng không giá';
  assert x.phu_trach_id = pg_temp.v('qd') and x.ngay_xong_kh is not null, 'phụ trách mặc định, có ngày hoàn thiện';
  -- #6: yêu cầu tự tạo (thiết bị) có ngày cần = ngày hoàn thiện
  assert exists (select 1 from public.yeu_cau_vat_tu where ban_ghi_id = x.id and ten like 'BẾP TỪ%' and can_ngay = x.ngay_xong_kh), 'yêu cầu tự tạo có ngày cần';
end $$;

-- ══ 490 #2: đợt Cọc tới hạn chưa thu → bắt lý do (không chặn), báo người xem tiền, không số tiền; chéo công ty: xưởng không nhận ══
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values (pg_temp.v('coc'), 1, 'Cọc 30%', 30000000, pg_temp.ngay(-1)),
  (pg_temp.v('coc'), 2, 'Còn lại', 70000000, null), (pg_temp.v('tl'), 1, 'Cọc 30%', 30000000, pg_temp.ngay(5));
delete from public.module_buoc_nguoi where cong_ty_id = pg_temp.v('xuong');   -- từ đây thẻ mới ở xưởng không có phụ trách
select pg_temp.la('00000000-0000-0000-0000-000000490002');
do $$ begin
  assert public.coc_ban_giao(pg_temp.v('coc')) = 'đợt "Cọc 30%" (hạn ' || to_char(pg_temp.ngay(-1), 'DD/MM/YYYY') || ') chưa thu đủ', 'Sale thấy trước: ' || coalesce(public.coc_ban_giao(pg_temp.v('coc')), 'null');
  assert public.coc_ban_giao(pg_temp.v('tl')) is null, 'đợt chưa tới hạn: không hỏi';
  assert pg_temp.loi('select pg_temp.sx(''sx_coc'', ''coc'')') like 'Chưa thu cọc: đợt "Cọc 30%"%', 'thiếu lý do: báo lỗi để hiện khung đỏ';
  assert pg_temp.loi('select pg_temp.sx(''sx_coc'', ''coc'', ''x'')') like 'Chưa thu cọc:%', 'lý do quá ngắn';
  perform pg_temp.sx('sx_coc', 'coc', 'Khách hẹn chuyển khoản mai');
  perform pg_temp.sx('sx_tl', 'tl');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000490006');
do $$ begin
  assert pg_temp.loi(format('select public.coc_ban_giao(%L)', pg_temp.v('coc'))) like 'Cần quyền%', 'người không bàn giao được deal không đọc trạng thái cọc';
end $$;
reset role;
do $$ begin
  assert pg_temp.v('sx_coc') is not null, 'có lý do thì bàn giao được (mềm)';
  assert pg_temp.tb('qt', 'Bàn giao Sản xuất%Cọc 30%chưa thu đủ%Lý do: Khách hẹn chuyển khoản mai', 'coc') = 1, 'người xem tiền công ty bán được báo';
  assert pg_temp.tb('qt', '%30.000.000%') + pg_temp.tb('qt', '%30000000%') + pg_temp.tb('qt', '%30,000,000%') = 0, 'tin không có số tiền';
  assert pg_temp.tb('qd', 'Bàn giao Sản xuất%chưa thu%') = 0 and pg_temp.tb('sale', 'Bàn giao Sản xuất%') = 0, 'xưởng (công ty khác) và chính Sale không nhận tin cọc';
  assert exists (select 1 from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('coc') and noi_dung like 'Bàn giao Sản xuất%Lý do:%'), 'dòng thời gian deal có ghi';
  assert pg_temp.tb('qt', 'Bàn giao Sản xuất%', 'tl') = 0, 'đợt chưa tới hạn: không báo';
  -- 466 giữ: thẻ không phụ trách → quản đốc nhận lệnh mới
  assert (pg_temp.bg('sx_coc')).phu_trach_id is null and pg_temp.tb('qd', 'Lệnh sản xuất mới%chưa có người phụ trách%', 'sx_coc') = 1, 'quản đốc nhận lệnh';
end $$;

-- ══ 491: đơn phát sinh / làm lại mang hạng mục, ngày lắp + hạn riêng; màu / mã vật liệu ══
insert into t select 'dong_bep', id from public.ban_ghi_dong where ban_ghi_id = pg_temp.v('sx1') and ten = 'Tủ bếp';
select pg_temp.la('00000000-0000-0000-0000-000000490003');
do $$ begin
  perform public.sua_mau_hang_muc(pg_temp.v('dong_bep'), 'Acrylic trắng sứ W01');
  assert (select e ->> 'mau_vat_lieu' from jsonb_array_elements(public.ds_hang_muc(pg_temp.v('sx1'))) e where e ->> 'id' = pg_temp.v('dong_bep')::text) = 'Acrylic trắng sứ W01', 'xưởng ghi màu, hạng mục trả màu + id';
  assert pg_temp.loi(format('select public.sua_mau_hang_muc(%L, %L)', pg_temp.v('dong_bep'), repeat('x', 101))) like '%tối đa 100%', 'màu ≤ 100 ký tự';
  -- đơn làm lại: chọn hạng mục Tủ bếp + dòng mới, ngày lắp lần 2 riêng, hạn tự tính
  insert into t values ('ll', public.tao_sx_con(pg_temp.v('sx1'), 'phat_sinh', jsonb_build_object('tieu_de', 'Làm lại 6 cánh W01',
    'dong_ids', jsonb_build_array(pg_temp.v('dong_bep')), 'dong', jsonb_build_array(jsonb_build_object('ten', 'Cánh acrylic', 'so_luong', 6, 'mau_vat_lieu', 'W01', 'don_gia', 999)),
    'ngay_lap', pg_temp.ngay(30))));
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %s)', pg_temp.v('sx1'), 'phat_sinh', quote_literal(jsonb_build_object('dong_ids', jsonb_build_array(pg_temp.v('hm')))::text) || '::jsonb'))
    like 'Hạng mục không thuộc%', 'chỉ chọn hạng mục của chính thẻ gốc';
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %s)', pg_temp.v('sx1'), 'phat_sinh', quote_literal(jsonb_build_object('ngay_lap', pg_temp.ngay(-1))::text) || '::jsonb'))
    like 'Ngày lắp / hạn đã qua%', 'ngày lắp lần 2 không ở quá khứ';
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %s)', pg_temp.v('sx1'), 'phat_sinh', quote_literal(jsonb_build_object('ngay_lap', pg_temp.ngay(30), 'han_chot', pg_temp.ngay(31))::text) || '::jsonb'))
    like 'Hạn xưởng xong phải trước%', 'hạn không sau ngày lắp';
end $$;
reset role;
do $$ declare x public.ban_ghi := pg_temp.bg('ll'); begin
  assert (select string_agg(ten || ':' || coalesce(mau_vat_lieu, '-') || ':' || don_gia, '|' order by thu_tu) from public.ban_ghi_dong where ban_ghi_id = x.id)
    = 'Tủ bếp:Acrylic trắng sứ W01:0|Cánh acrylic:W01:0', 'đơn làm lại mang hạng mục (giá 0, kể cả khi gửi giá): '
      || coalesce((select string_agg(ten || ':' || coalesce(mau_vat_lieu, '-') || ':' || don_gia, '|' order by thu_tu) from public.ban_ghi_dong where ban_ghi_id = x.id), 'trống');
  assert x.ngay_lap = pg_temp.ngay(30) and (pg_temp.bg('hm')).ngay_lap = pg_temp.ngay(20), 'ngày lắp lần 2 riêng, deal giữ ngày cũ';
  assert x.han_chot is not null and x.han_chot <= pg_temp.ngay(28) and x.ngay_xong_kh = x.han_chot, 'có hạn (trước: trống)';
end $$;
-- Sale tạo đơn phát sinh từ deal (296): dòng mới; thẻ gốc không phụ trách → đơn mới báo quản đốc
select pg_temp.la('00000000-0000-0000-0000-000000490002');
do $$ begin
  insert into t values ('ps_coc', public.tao_sx_con(pg_temp.v('coc'), 'phat_sinh', jsonb_build_object('dong', jsonb_build_array(jsonb_build_object('ten', 'Tủ trên 3,2m', 'so_luong', 1, 'quy_cach', 'Ngang 3200')))));
  assert pg_temp.loi(format('select public.sua_mau_hang_muc(%L, %L)', pg_temp.v('dong_bep'), 'W02')) like 'Cần quyền%', 'Sale (công ty khác) không ghi màu thẻ xưởng';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi_dong where ban_ghi_id = pg_temp.v('ps_coc') and ten = 'Tủ trên 3,2m' and quy_cach = 'Ngang 3200') = 1, 'đơn phát sinh từ deal mang hạng mục';
  assert pg_temp.tb('qd', 'Lệnh sản xuất mới%chưa có người phụ trách%', 'ps_coc') = 1, 'đơn con chưa phụ trách → quản đốc';
  assert pg_temp.loi(format('select public.sua_mau_hang_muc(%L, %L)', (select id from public.ban_ghi_dong where ban_ghi_id = pg_temp.v('hm')), 'W')) is not null, 'không ghi màu dòng hàng deal';
end $$;

-- ══ 492: thu mua ══
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong, nguoi_tao)
values (pg_temp.v('hst'), pg_temp.v('xuong'), pg_temp.v('sx1'), 'Ván MDF tủ trên', 6, pg_temp.v('sale'));
insert into t select 'yc', id from public.yeu_cau_vat_tu where ten = 'Ván MDF tủ trên';
insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten) values (pg_temp.v('hst'), pg_temp.v('xuong'), 'NCC 490');
insert into t select 'ncc', id from public.nha_cung_cap where ten = 'NCC 490';
create function pg_temp.don(k text) returns void language plpgsql as $$
begin
  insert into t values (k, public.luu_don_mua(pg_temp.v('xuong'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'), 'ngay_hen_giao', pg_temp.ngay(5),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Ván MDF', 'so_luong', 6, 'don_gia', 250000, 'yeu_cau_id', pg_temp.v('yc'))))));
  perform public.doi_trang_thai_don_mua(pg_temp.v(k), 'da_gui');
end $$;
grant execute on function pg_temp.don(text) to authenticated;
select pg_temp.la('00000000-0000-0000-0000-000000490001');
do $$ begin perform pg_temp.don('dm1'); end $$;
reset role;
do $$ begin
  assert pg_temp.tb('qd', '%đã đặt mua — đơn DM-%', 'sx1') = 1 and pg_temp.tb('sale', '%đã đặt mua — đơn DM-%', 'sx1') = 0
     and pg_temp.tb('sale', 'Có cập nhật mới ở [Sản xuất #1]', 'sx1') = 1, 'tin đặt mua: phụ trách thẻ nhận đủ; người tạo (Sale, ngoài công ty của thẻ, còn vai trên deal gốc) nhận bản che chỉ mã (PII-4; kỳ vọng cũ: Sale nhận đủ = 1)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000490003');
do $$ declare e jsonb := (select e from jsonb_array_elements(public.ds_yeu_cau_vat_tu(pg_temp.v('sx1'))) e where e ->> 'id' = pg_temp.v('yc')::text); begin
  assert e ->> 'don_mua_trang_thai' = 'da_gui' and (e ->> 'ngay_hen_giao')::date = pg_temp.ngay(5), 'xưởng thấy trạng thái + ngày hẹn giao: ' || e::text;
  assert not (e ? 'don_gia') and not (e ? 'tong') and e::text not like '%250000%' and e::text not like '%NCC 490%', 'không giá, không NCC';
  assert pg_temp.loi(format('select public.doi_ngay_hen_giao(%L, %L, %L)', pg_temp.v('dm1'), pg_temp.ngay(9), 'NCC hẹn lại')) like 'Cần quyền%', 'quản đốc không đổi ngày hẹn';
end $$;
-- chéo công ty: Sale là thành viên chéo của thẻ xưởng → xem được thẻ nhưng không thấy trạng thái đơn mua
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, cheo) values (pg_temp.v('sx1'), pg_temp.v('sale'), 'theo_doi', true);
select pg_temp.la('00000000-0000-0000-0000-000000490002');
do $$ declare e jsonb := (select e from jsonb_array_elements(public.ds_yeu_cau_vat_tu(pg_temp.v('sx1'))) e where e ->> 'id' = pg_temp.v('yc')::text); begin
  assert not (e ? 'don_mua_trang_thai') and not (e ? 'ngay_hen_giao'), 'thành viên chéo công ty không thấy thêm';
  assert pg_temp.loi(format('select public.sua_mau_hang_muc(%L, %L)', pg_temp.v('dong_bep'), 'W02')) like 'Cần quyền%', 'thành viên chéo không ghi màu';
  assert pg_temp.loi(format('select public.tiep_tuc_yeu_cau_vat_tu(%L)', pg_temp.v('yc'))) like 'Không có quyền%', 'thành viên chéo không mua tiếp';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000490006');
do $$ begin
  assert pg_temp.loi(format('select public.ds_yeu_cau_vat_tu(%L)', pg_temp.v('sx1'))) like 'Không có quyền%', 'người ngoài không xem';
end $$;
-- đổi ngày hẹn giao đơn đã gửi; huỷ → tạm dừng; mua tiếp; nhận hàng
select pg_temp.la('00000000-0000-0000-0000-000000490001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_ngay_hen_giao(%L, %L, %L)', pg_temp.v('dm1'), pg_temp.ngay(9), '')) like 'Ghi lý do%', 'bắt lý do';
  perform public.doi_ngay_hen_giao(pg_temp.v('dm1'), pg_temp.ngay(9), 'NCC hẹn giao lại');
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm1'), 'huy', 'NCC giao sai màu');
end $$;
reset role;
do $$ begin
  assert (select ngay_hen_giao from public.don_mua where id = pg_temp.v('dm1')) = pg_temp.ngay(9), 'đã đổi ngày hẹn';
  assert pg_temp.tb('qd', 'Đơn mua DM-%đổi ngày hẹn giao%NCC hẹn giao lại', 'sx1') = 1, 'xưởng nhận tin đổi ngày hẹn';
  assert (select trang_thai from public.yeu_cau_vat_tu where id = pg_temp.v('yc')) = 'tam_dung', 'huỷ đơn → tạm dừng (không về chờ mua)';
  assert pg_temp.tb('qd', 'Đơn mua DM-% đã huỷ: NCC giao sai màu%Tạm dừng%', 'sx1') = 1 and pg_temp.tb('sale', 'Đơn mua DM-% đã huỷ%') = 0
     and (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('sx1') and noi_dung = 'Có cập nhật mới ở [Sản xuất #1]') = 3,
    'báo phụ trách đủ; người tạo (Sale, ngoài công ty của thẻ) nhận bản che chỉ mã (3 lần: đặt mua, đổi ngày hẹn, huỷ) (PII-4; kỳ vọng cũ: Sale nhận "Đơn mua … đã huỷ" = 1)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000490006');
do $$ begin assert pg_temp.loi(format('select public.tiep_tuc_yeu_cau_vat_tu(%L)', pg_temp.v('yc'))) like 'Không có quyền%', 'người ngoài không mua tiếp'; end $$;
reset role;
delete from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('sx1') and nhan_vien_id = pg_temp.v('sale');
select pg_temp.la('00000000-0000-0000-0000-000000490003');
do $$ begin
  perform public.tiep_tuc_yeu_cau_vat_tu(pg_temp.v('yc'));
  assert pg_temp.loi(format('select public.tiep_tuc_yeu_cau_vat_tu(%L)', pg_temp.v('yc'))) like 'Chỉ mua tiếp%', 'chỉ yêu cầu đang tạm dừng';
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.yeu_cau_vat_tu where id = pg_temp.v('yc')) = 'cho_mua', 'mua tiếp → chờ mua';
  assert pg_temp.tb('qt', 'Vật tư "Ván MDF tủ trên"%chờ mua lại%') = 1, 'người mua được báo';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000490001');
do $$ begin perform pg_temp.don('dm2'); end $$;
reset role;
insert into t select 'dong2', id from public.don_mua_dong where don_mua_id = pg_temp.v('dm2');
select pg_temp.la('00000000-0000-0000-0000-000000490001');
do $$ begin
  perform public.nhan_hang_don_mua(pg_temp.v('dm2'), null, jsonb_build_array(jsonb_build_object('dong_id', pg_temp.v('dong2'), 'so_luong', 6)));
end $$;
reset role;
do $$ begin
  assert pg_temp.tb('qd', 'Vật tư "Ván MDF" đã về%', 'sx1') = 1 and pg_temp.tb('sale', 'Vật tư "Ván MDF" đã về%') = 0
     and (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('sx1') and noi_dung = 'Có cập nhật mới ở [Sản xuất #1]') = 5,
    'tin đã về: phụ trách đủ; người tạo (Sale, ngoài công ty của thẻ) thêm một bản che chỉ mã (PII-4; kỳ vọng cũ: Sale nhận "Vật tư … đã về" = 1)';
end $$;
-- đổi ngày lắp thẻ Sản xuất chưa phụ trách → quản đốc
update public.ban_ghi set ngay_lap = pg_temp.ngay(22) where id = pg_temp.v('sx_coc');
update public.ban_ghi set ngay_lap = pg_temp.ngay(23) where id = pg_temp.v('sx1');   -- có phụ trách: dat_ngay_lap đã báo, trigger không báo
do $$ begin
  assert pg_temp.tb('qd', 'Ngày lắp của % đổi:%chưa có người phụ trách%', 'sx_coc') = 1, 'tin đổi ngày lắp tới quản đốc';
  assert pg_temp.tb('qd', 'Ngày lắp của %', 'sx1') = 0, 'thẻ có phụ trách: trigger không báo thêm';
end $$;

-- ══ 493: phát sinh giảm báo xưởng, đảo phát sinh, rút hạn ══
insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten) values (pg_temp.v('crm'), pg_temp.v('hst'), 'Thêm tủ trên');
insert into t select 'loai', id from public.module_phat_sinh_loai where ten = 'Thêm tủ trên';
select pg_temp.la('00000000-0000-0000-0000-000000490001');
do $$ declare v_han date; v_kq jsonb; begin
  insert into t values ('tang', public.ghi_phat_sinh(pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'co_phi', true, 'so_tien', 12000000, 'so_ngay_han', 3)));
  v_han := (pg_temp.bg('sx1')).han_chot;
  v_kq := public.gia_han_theo_phat_sinh(pg_temp.v('tang'), 'khach', array[pg_temp.v('sx1')]);
  assert (pg_temp.bg('sx1')).han_chot = v_han + 3, 'gia hạn +3: ' || v_kq::text;
  assert pg_temp.loi(format('select public.rut_han_theo_phat_sinh(%L, %L)', pg_temp.v('tang'), array[pg_temp.v('sx1')])) like '%chưa bị đảo%', 'chưa đảo thì chưa rút';
  assert pg_temp.loi(format('select public.ghi_phat_sinh_dao(%L, %L, %L)', pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'so_tien', 13000000, 'ghi_chu', 'Bớt'), pg_temp.v('tang')))
    like 'Số giảm vượt%', 'giảm không vượt phát sinh cần đảo';
  insert into t values ('giam', public.ghi_phat_sinh_dao(pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'so_tien', 12000000, 'ghi_chu', 'Khách bớt tủ trên 12 tr'), pg_temp.v('tang')));
  assert pg_temp.loi(format('select public.ghi_phat_sinh_dao(%L, %L, %L)', pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'so_tien', 1, 'ghi_chu', 'Bớt nữa'), pg_temp.v('tang')))
    like '%đã được đảo%', 'mỗi phát sinh tăng đảo một lần';
  v_kq := public.rut_han_theo_phat_sinh(pg_temp.v('tang'), array[pg_temp.v('sx1')]);
  assert (pg_temp.bg('sx1')).han_chot = v_han, 'rút hạn về như trước: ' || v_kq::text;
  assert pg_temp.loi(format('select public.rut_han_theo_phat_sinh(%L, %L)', pg_temp.v('tang'), array[pg_temp.v('sx1')])) like 'Đã rút hạn%', 'rút một lần';
  -- phát sinh tăng đã bị đảo trước khi gia hạn: không gia hạn được nữa
  insert into t values ('tang2', public.ghi_phat_sinh(pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'co_phi', true, 'so_tien', 8000000, 'so_ngay_han', 2)));
  perform public.ghi_phat_sinh_dao(pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'so_tien', 5000000, 'ghi_chu', 'Bớt một phần'), pg_temp.v('tang2'));
  assert pg_temp.loi(format('select public.gia_han_theo_phat_sinh(%L, %L, %L)', pg_temp.v('tang2'), 'khach', array[pg_temp.v('sx1')])) like '%đã bị đảo%', 'chặn gia hạn sau đảo';
end $$;
reset role;
do $$ begin
  assert (select dao_id from public.ban_ghi_phat_sinh where id = pg_temp.v('giam')) = pg_temp.v('tang'), 'giảm trỏ phát sinh tăng';
  assert (select so_tien from public.ban_ghi_phat_sinh where id = pg_temp.v('giam')) = -12000000, 'ghi qua ghi_phat_sinh (giảm, âm)';
  -- báo xưởng: mọi thẻ Sản xuất đang mở của deal (thẻ chính + đơn làm lại), không tiền, không lý do Sale gõ
  assert pg_temp.tb('qd', 'Deal %có phát sinh giảm "Thêm tủ trên"%', 'sx1') = 2 and pg_temp.tb('qd', 'Deal %có phát sinh giảm%', 'll') = 2, 'xưởng nhận tin bớt';
  assert pg_temp.tb('qd', '%phát sinh giảm%12%') + pg_temp.tb('qd', '%phát sinh giảm%Khách bớt%') = 0, 'tin không số tiền, không lý do';
  assert pg_temp.tb('qd', 'Deal %phát sinh giảm%', 'sx_tl') = 0, 'thẻ của deal khác không nhận';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000490006');
do $$ begin
  assert pg_temp.loi(format('select public.ghi_phat_sinh_dao(%L, %L, %L)', pg_temp.v('hm'), jsonb_build_object('loai_id', pg_temp.v('loai'), 'so_tien', 1, 'ghi_chu', 'xx x'), pg_temp.v('tang2')))
    like 'Cần quyền%', 'người không sửa được deal không ghi';
  assert pg_temp.loi(format('select public.rut_han_theo_phat_sinh(%L, %L)', pg_temp.v('tang'), array[pg_temp.v('sx1')])) like 'Cần quyền%', 'người ngoài không rút hạn';
end $$;
reset role;

rollback;
