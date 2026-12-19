-- Kiểm 645 (docs/modules/don-qua-crm-xuong.md): đơn của công ty khác vào CRM của xưởng trước, xưởng chốt đơn mới sinh lệnh. CHÉO CÔNG TY. ROLLBACK.
--   Bán · Xưởng (có CRM như mọi công ty: đơn đi qua CRM của xưởng) · Xưởng B (đã bỏ mục CRM: như cũ, thẻ Sản xuất sinh ngay).
--   Tiêu chí: mục 1 [DX-X1] [DX-X2] [DX-X3] · mục 2 [DX-X3] · mục 3 [DX-X4] · mục 4 [DX-X5] · mục 5 [DX-X6] · mục 6 [DX-X7] · mục 7 [DX-X10].
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT bán · 02 SALE bán (giữ deal) · 03 QT xưởng + xưởng 2 (chốt đơn) · 05 NV xưởng (không giữ đơn)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006450' || x)::uuid, 'u645' || x || '@t.local' from unnest(array['01','02','03','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000645a01', 'h-645', 'H645');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000645c01', '30000000-0000-0000-0000-000000645a01', 'ban645', 'Bán 645'),
  ('10000000-0000-0000-0000-000000645c02', '30000000-0000-0000-0000-000000645a01', 'xuong645', 'Xưởng 645'),
  ('10000000-0000-0000-0000-000000645c03', '30000000-0000-0000-0000-000000645a01', 'xuong645b', 'Xưởng 645 B');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000645c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000645c02'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000645c02'::uuid, 'san_xuat'),
  ('10000000-0000-0000-0000-000000645c03'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000645a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006450' || x)::uuid, '30000000-0000-0000-0000-000000645a01', ('00000000-0000-0000-0000-0000006450' || x)::uuid, 'NV 645-' || x, '2024-01-01'
from unnest(array['01','02','03','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000645001', '10000000-0000-0000-0000-000000645c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000645002', '10000000-0000-0000-0000-000000645c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000645003', '10000000-0000-0000-0000-000000645c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000645003', '10000000-0000-0000-0000-000000645c03', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000645005', '10000000-0000-0000-0000-000000645c02', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.tb(k_nv text, p_mau text, k_the text default null) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(k_nv) and noi_dung like p_mau
    and (k_the is null or ban_ghi_id = pg_temp.v(k_the)) $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000645a01'), ('ban', '10000000-0000-0000-0000-000000645c01'),
  ('xuong', '10000000-0000-0000-0000-000000645c02'), ('xuong2', '10000000-0000-0000-0000-000000645c03'),
  ('sale', '20000000-0000-0000-0000-000000645002'), ('qtx', '20000000-0000-0000-0000-000000645003'), ('nvx', '20000000-0000-0000-0000-000000645005');
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_dau', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000645d01', pg_temp.v('hst'), pg_temp.v('ban'), 'khach', 'Nguyễn Văn Khách Lẻ', '0909123456', '12 Đường Riêng');
-- deal đã thắng của Sale, có khách lẻ thật, mô tả có SĐT, một dòng hàng có giá bán lẻ
create function pg_temp.deal(k text) returns void language sql as $$
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, nguoi_tao, doi_tac_id)
  values (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'),
          coalesce((select max(so) from public.ban_ghi where module_id = pg_temp.v('crm')), 0) + 1, 'Deal ' || k, 'Gọi 0909123456 trước khi tới',
          pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000645d01');
  insert into t select k, id from public.ban_ghi where module_id = pg_temp.v('crm') and tieu_de = 'Deal ' || k;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, so_luong, don_gia) values (pg_temp.v(k), 1, 'Tủ bếp nhôm', 1, 60000000);
$$;
-- bàn giao (đang là người gọi): trả id thẻ Sản xuất, hoặc null khi đơn vào CRM xưởng
create function pg_temp.giao(p_the text, p_xuong text, p_ngay int default 20) returns uuid language sql as $$
  select public.tao_the_san_xuat(pg_temp.v(p_the), pg_temp.v(p_xuong),
    jsonb_build_object('ngay_lap', pg_temp.ngay(p_ngay), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')))
$$;
grant execute on function pg_temp.giao(text, text, int) to authenticated;
create function pg_temp.don(k text) returns uuid language sql security definer as $$
  select deal_ban_id from public.don_dat_xuong where deal_mua_id = pg_temp.v(k) order by tao_luc desc limit 1 $$;
grant execute on function pg_temp.don(text) to authenticated;

-- mọi công ty mặc định đều có mục CRM (020) → đơn đi qua CRM của xưởng. Xưởng 645 B bị bỏ mục CRM (không có nơi nhận đơn) → đường cũ
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong2') and module_id = pg_temp.v('crm');
select pg_temp.deal('a');   -- đi qua CRM xưởng
select pg_temp.deal('c');   -- xưởng không dùng CRM: như cũ
select pg_temp.deal('d');   -- xưởng từ chối

-- ══ 1. Bên đặt bàn giao sang xưởng có CRM → thẻ đơn ở CRM xưởng, CHƯA có thẻ Sản xuất ══
select pg_temp.la('00000000-0000-0000-0000-000000645002');
do $$ begin
  assert public.don_cho_xuong(pg_temp.v('a')) is null, 'chưa gửi: không có trạng thái đơn';
  assert pg_temp.giao('a', 'xuong') is null, 'đơn vào CRM xưởng: trả null, chưa có thẻ Sản xuất';
  assert public.don_cho_xuong(pg_temp.v('a')) like 'Đơn đã gửi sang CRM của Xưởng 645 lúc %', 'bên đặt thấy đơn đang chờ: ' || coalesce(public.don_cho_xuong(pg_temp.v('a')), 'null');
  -- bên đặt KHÔNG đọc thẳng bảng đơn, không gọi được hàm nội bộ
  assert pg_temp.loi('select count(*) from public.don_dat_xuong') like 'permission denied%', 'bảng đơn không đọc thẳng';
  assert pg_temp.loi(format('select public.gui_don_dat_xuong(%L, %L, %L, ''{}'')', pg_temp.v('a'), pg_temp.v('xuong'), pg_temp.v('crm'))) like 'permission denied%', 'hàm gửi đơn là nội bộ';
  -- bên đặt không có quyền gì trên thẻ đơn của xưởng
  assert not public.co_quyen_ban_ghi(pg_temp.don('a'), 'xem') and public.don_cua_the(pg_temp.don('a')) is null, 'Sale bên đặt không xem được thẻ đơn của xưởng, không thấy nút';
end $$;
reset role;
insert into t values ('don_a', pg_temp.don('a'));
do $$ declare x public.ban_ghi := pg_temp.bg('don_a'); a public.ban_ghi := pg_temp.bg('a'); begin
  assert public.the_sx_cua_deal(a.id) is null and not exists (select 1 from public.ban_ghi where module_id = pg_temp.v('san_xuat')), 'chưa sinh thẻ Sản xuất nào';
  assert x.cong_ty_id = pg_temp.v('xuong') and x.module_id = pg_temp.v('crm') and x.buoc_id = pg_temp.v('d_dau'), 'thẻ đơn ở cột Deal đầu của CRM xưởng';
  assert x.tieu_de = 'Đơn ban645-' || a.so || ' — Bán 645', 'tiêu đề = mã đơn chung: ' || x.tieu_de;
  -- dữ liệu khách lẻ KHÔNG sang xưởng
  assert x.mo_ta is null and x.tieu_de not like '%Khách Lẻ%' and x.tieu_de not like '%0909%', 'thẻ đơn không mang tên / SĐT / mô tả khách lẻ';
  assert (select ten from public.doi_tac where id = x.doi_tac_id) = 'Bán 645'
     and (select sdt is null and dia_chi is null and cong_ty_id = pg_temp.v('xuong') from public.doi_tac where id = x.doi_tac_id), 'khách của thẻ đơn = công ty đặt, không SĐT / địa chỉ khách lẻ';
  assert not exists (select 1 from public.doi_tac where cong_ty_id = pg_temp.v('xuong') and (ten like '%Khách Lẻ%' or sdt is not null)), 'hồ sơ khách lẻ không chép sang xưởng';
  assert (select string_agg(ten || ':' || don_gia, '|') from public.ban_ghi_dong where ban_ghi_id = x.id) = 'Tủ bếp nhôm:0', 'hạng mục sang đơn, giá 0 (xưởng tự ghi giá sỉ)';
  assert x.ngay_lap = pg_temp.ngay(20) and a.ngay_lap = pg_temp.ngay(20), 'ngày lắp ghi ở deal và ở đơn';
  assert pg_temp.tb('qtx', 'Đơn đặt mới%', 'don_a') = 1, 'quản lý CRM xưởng được báo đơn mới';
end $$;

-- ══ 2. Xưởng không thấy deal của bên đặt; người không giữ đơn không tạo được lệnh ══
select pg_temp.la('00000000-0000-0000-0000-000000645003');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem'), 'quản trị xưởng không xem được deal của bên đặt';
  assert public.don_cho_xuong(pg_temp.v('a')) is null, 'xưởng không đọc trạng thái đơn qua deal bên đặt';
  assert public.don_cho_xuong(pg_temp.v('don_a')) like 'Thẻ này là đơn của Bán 645: %(' || to_char(pg_temp.ngay(20), 'DD/MM/YYYY') || ')%', 'hộp bàn giao trên thẻ đơn: báo lệnh theo ngày lắp bên đặt';
  assert public.don_cua_the(pg_temp.v('don_a')) = jsonb_build_object('cong_ty_dat', 'Bán 645', 'ngay_lap', pg_temp.ngay(20), 'co_lenh', false, 'da_huy', false), 'thẻ đơn: hiện nút Lệnh sản xuất';
  assert public.don_cua_the(pg_temp.v('a')) is null, 'thẻ không phải đơn (và không có quyền): không có nút';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000645005');
do $$ begin
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, null, ''{}'')', pg_temp.v('don_a'))) like 'Cần quyền%', 'người xưởng không giữ đơn: không sinh lệnh';
  assert public.don_cho_xuong(pg_temp.v('don_a')) is null and public.don_cua_the(pg_temp.v('don_a')) is null, 'người không bàn giao được thẻ đơn: không đọc câu báo, không thấy nút';
end $$;

-- ══ 3. Bên đặt gửi lại = cập nhật đơn; không gửi được xưởng khác khi đơn còn chờ ══
select pg_temp.la('00000000-0000-0000-0000-000000645002');
do $$ begin
  assert pg_temp.giao('a', 'xuong', 25) is null, 'gửi lại: vẫn chờ';
  assert pg_temp.loi('select pg_temp.giao(''a'', ''xuong2'')') like 'Đơn đang chờ Xưởng 645 tạo lệnh%', 'đơn còn chờ: không bàn giao xưởng khác';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.don_dat_xuong where deal_mua_id = pg_temp.v('a')) = 1, 'gửi lại không sinh đơn thứ hai';
  assert (pg_temp.bg('don_a')).ngay_lap = pg_temp.ngay(25) and (pg_temp.bg('a')).ngay_lap = pg_temp.ngay(25), 'ngày lắp mới sang đơn';
  assert (select count(*) from public.ban_ghi_dong where ban_ghi_id = pg_temp.v('don_a')) = 1, 'gửi lại không chép lại hạng mục';
end $$;

-- ══ 3b. [DX-X12] (648) Trang Dự án khi đơn đang chờ: bên đặt thấy "chờ xưởng nhận", xưởng không có dự án "thẻ đơn" ══
update public.ban_ghi set buoc_id = pg_temp.v('d_thang') where id = pg_temp.v('don_a');   -- xưởng kéo thẻ đơn sang cột chốt
select pg_temp.la('00000000-0000-0000-0000-000000645002');
do $$ declare p jsonb := (select x from jsonb_array_elements(public.ds_du_an(pg_temp.v('ban'))) x where (x ->> 'id')::uuid = pg_temp.v('a'));
               c jsonb := public.chi_tiet_du_an(pg_temp.v('a')) -> 'deal'; begin
  assert p ->> 'chang7' = 'cho_xuong_nhan' and (p ->> 'don_cho')::boolean and p ->> 'xuong' = 'Xưởng 645',
    'dự án bên đặt: chờ xưởng nhận, cột Xưởng = công ty nhận đơn: ' || coalesce(p::text, 'không có dòng');
  assert p ->> 'cho_tu_luc' is not null, 'chờ tính từ lúc gửi đơn';
  assert c -> 'don_cho' ->> 'cong_ty' = 'Xưởng 645', 'chi tiết dự án: deal có don_cho';
  assert not exists (select 1 from jsonb_array_elements(public.du_an_can_xu_ly(pg_temp.v('ban'))) r
                     where (r ->> 'deal_id')::uuid = pg_temp.v('a') and r ->> 'loai' = 'chot_chua_ban_giao'), 'không nhắc "chốt chưa bàn giao"';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000645003');
do $$ begin
  assert not exists (select 1 from jsonb_array_elements(public.ds_du_an(pg_temp.v('xuong'))) x where (x ->> 'id')::uuid = pg_temp.v('don_a')),
    'thẻ đơn đã ở cột chốt vẫn không thành dự án của công ty sản xuất';
end $$;
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('d_dau') where id = pg_temp.v('don_a');

-- ══ 4. Xưởng sửa hạng mục, bấm "Lệnh sản xuất" (thẻ đơn vẫn ở cột Deal đầu) → sinh lệnh, nối từ deal gốc của bên đặt ══
update public.ban_ghi_dong set ten = 'Tủ bếp nhôm (xưởng nhận)', don_gia = 35000000 where ban_ghi_id = pg_temp.v('don_a');
select pg_temp.la('00000000-0000-0000-0000-000000645003');
do $$ begin
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, ''{}'')', pg_temp.v('don_a'), pg_temp.v('xuong2'))) like 'Đơn đặt xưởng sản xuất tại công ty nhận đơn%', 'không đẩy đơn sang xưởng khác';
  -- người xưởng gửi ngày lắp khác: bị bỏ qua, lệnh theo ngày lắp của bên đặt
  insert into t values ('sx_a', public.tao_the_san_xuat(pg_temp.v('don_a'), null, jsonb_build_object('ngay_lap', pg_temp.ngay(40))));
  assert pg_temp.v('sx_a') is not null, 'xưởng bấm Lệnh sản xuất: có thẻ Sản xuất';
  assert (public.don_cua_the(pg_temp.v('don_a')) ->> 'co_lenh')::boolean, 'đã có lệnh: nút ẩn';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, null, ''{}'')', pg_temp.v('don_a'))) = 'Deal này đã có thẻ Sản xuất', 'không sinh lệnh lần hai';
end $$;
reset role;
do $$ declare s public.ban_ghi := pg_temp.bg('sx_a'); begin
  assert s.cong_ty_id = pg_temp.v('xuong') and s.module_id = pg_temp.v('san_xuat'), 'lệnh ở xưởng nhận đơn';
  assert s.ngay_lap = pg_temp.ngay(25), 'lệnh theo ngày lắp của bên đặt, không theo ngày người xưởng gửi';
  assert (s.truong ->> pg_temp.v('pl_loai')::text) = 'Tủ bếp', 'trường bên đặt chọn lúc gửi đơn theo sang lệnh';
  assert exists (select 1 from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('a') and dich_id = s.id and canh_id = 'tay:san_xuat')
     and not exists (select 1 from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('don_a')), 'lệnh nối từ deal gốc của bên đặt, thẻ đơn không thành nguồn thứ hai';
  assert public.the_sx_cua_deal(pg_temp.v('a')) = s.id and public.the_sx_cua_deal(pg_temp.v('don_a')) = s.id, 'cả deal bên đặt và thẻ đơn đều trỏ lệnh này';
  assert public.the_deal_goc(s.id) = pg_temp.v('a'), 'deal gốc của lệnh vẫn là deal bên đặt (cổng tiền, điều khiển của Sale như cũ)';
  assert (select string_agg(ten || ':' || don_gia, '|') from public.ban_ghi_dong where ban_ghi_id = s.id) = 'Tủ bếp nhôm (xưởng nhận):0', 'hạng mục lệnh chép từ thẻ đơn, không giá';
  assert pg_temp.tb('sale', '%đã xác nhận đơn%', 'a') = 1, 'người giữ deal bên đặt được báo';
  -- lệnh sinh từ đơn: không đổi xưởng tại chỗ, kể cả qua nút "Đổi xưởng / loại" (567 mở cờ app.doi_ban_giao_sx cho đúng thẻ)
  perform set_config('app.doi_ban_giao_sx', s.id::text, true);
  assert pg_temp.loi(format('update public.ban_ghi set cong_ty_id = %L where id = %L', pg_temp.v('xuong2'), s.id)) like 'Lệnh này sinh từ đơn%', 'không đổi xưởng của lệnh sinh từ đơn';
  perform set_config('app.doi_ban_giao_sx', '', true);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000645002');
do $$ begin
  assert public.don_cho_xuong(pg_temp.v('a')) is null, 'đã có lệnh: hết trạng thái chờ';
  -- 648: có lệnh rồi thì dự án đi theo thẻ Sản xuất như trước (don_cho = false)
  assert (select x ->> 'chang7' = 'cho_xuong_nhan' and not (x ->> 'don_cho')::boolean and x ->> 'xuong' = 'Xưởng 645'
          from jsonb_array_elements(public.ds_du_an(pg_temp.v('ban'))) x where (x ->> 'id')::uuid = pg_temp.v('a')), 'dự án sau khi có lệnh: theo thẻ Sản xuất';
  assert pg_temp.loi('select pg_temp.giao(''a'', ''xuong'')') = 'Deal này đã có thẻ Sản xuất', 'bên đặt không bàn giao lần hai';
end $$;

-- ══ 5. Công ty xưởng đã bỏ mục CRM: như cũ, thẻ Sản xuất sinh ngay ══
do $$ begin
  insert into t values ('sx_c', pg_temp.giao('c', 'xuong2'));
  assert pg_temp.v('sx_c') is not null, 'xưởng không có CRM: thẻ Sản xuất sinh ngay';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.don_dat_xuong where deal_mua_id = pg_temp.v('c')), 'đường cũ không sinh đơn';
  assert (pg_temp.bg('sx_c')).cong_ty_id = pg_temp.v('xuong2'), 'thẻ ở xưởng 2';
end $$;

-- ══ 6. Xưởng từ chối (thẻ đơn vào cột huỷ) → bên đặt thấy, gửi lại là đơn mới ══
select pg_temp.la('00000000-0000-0000-0000-000000645002');
do $$ begin assert pg_temp.giao('d', 'xuong') is null, 'gửi đơn d'; end $$;
reset role;
insert into t values ('don_d', pg_temp.don('d'));
update public.ban_ghi set buoc_id = pg_temp.v('d_huy'), ly_do_ket_thuc = 'Hết công suất tháng này' where id = pg_temp.v('don_d');
update public.don_dat_xuong set tao_luc = now() - interval '1 hour' where deal_ban_id = pg_temp.v('don_d');   -- cùng giao dịch thì now() trùng nhau
select pg_temp.la('00000000-0000-0000-0000-000000645002');
do $$ begin
  assert public.don_cho_xuong(pg_temp.v('d')) like 'Xưởng 645 đã từ chối đơn%Hết công suất tháng này%', 'bên đặt thấy xưởng từ chối: ' || coalesce(public.don_cho_xuong(pg_temp.v('d')), 'null');
  assert pg_temp.giao('d', 'xuong') is null, 'gửi lại sau khi bị từ chối';
end $$;
-- [DX-X11] (647) thẻ đơn đã bị từ chối: nút "Lệnh sản xuất" ẩn (da_huy); thẻ đơn mới thì hiện
select pg_temp.la('00000000-0000-0000-0000-000000645003');
do $$ begin
  assert (public.don_cua_the(pg_temp.v('don_d')) ->> 'da_huy')::boolean, 'thẻ đơn đã huỷ: da_huy = true';
  assert not (public.don_cua_the(pg_temp.don('d')) ->> 'da_huy')::boolean, 'thẻ đơn mới: da_huy = false';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.don_dat_xuong where deal_mua_id = pg_temp.v('d')) = 2 and pg_temp.don('d') <> pg_temp.v('don_d'), 'sau từ chối: đơn mới, thẻ đơn mới';
  assert (select count(*) from public.doi_tac where cong_ty_id = pg_temp.v('xuong') and ten = 'Bán 645') = 1, 'hồ sơ khách "công ty đặt" dùng lại, không sinh trùng';
  -- chưa đăng nhập: không gọi được gì
  assert not has_function_privilege('anon', 'public.don_cho_xuong(uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.don_dang_cho(uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.chep_hang_muc_khong_gia(uuid, uuid)', 'execute'), 'quyền gọi hàm';
  assert (select relrowsecurity from pg_class where oid = 'public.don_dat_xuong'::regclass), 'RLS bật';
end $$;

-- ══ 7. [DX-X10] (646) Kéo deal vào một cột rồi gửi đơn: các kiểm chuyển cột của chuyen_buoc chạy TRƯỚC khi đơn sang xưởng ══
select pg_temp.deal('e');   -- kéo vào cột không hợp lệ
select pg_temp.deal('f');   -- kéo vào cột có cờ "Bàn giao Sản xuất"
update public.ban_ghi set buoc_id = pg_temp.v('d_dau') where id in (pg_temp.v('e'), pg_temp.v('f'));
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d_thang');
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong order by thu_tu limit 1;
select pg_temp.la('00000000-0000-0000-0000-000000645001');
do $$ declare v_dl jsonb := jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')); begin
  -- cột không thuộc CRM: chuyen_buoc từ chối → KHÔNG gửi đơn
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('e'), pg_temp.v('xuong'), v_dl || jsonb_build_object('buoc_id', pg_temp.v('sx_dau'))))
    = 'Giai đoạn không thuộc module này', 'kéo vào cột không hợp lệ: báo lỗi chuyển cột';
  -- cột có cờ: các kiểm đứng trước đã qua, chỉ còn câu "Cần bàn giao Sản xuất" → gửi đơn, deal chưa chuyển cột
  assert public.tao_the_san_xuat(pg_temp.v('f'), pg_temp.v('xuong'), v_dl || jsonb_build_object('buoc_id', pg_temp.v('d_thang'))) is null, 'kéo vào cột có cờ: đơn vào CRM xưởng';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.don_dat_xuong where deal_mua_id = pg_temp.v('e')), 'chuyển cột bị chặn thì không có đơn nào sang xưởng';
  assert (select count(*) from public.don_dat_xuong where deal_mua_id = pg_temp.v('f')) = 1 and (pg_temp.bg('f')).buoc_id = pg_temp.v('d_dau'), 'cột có cờ: có đơn, deal vẫn ở cột cũ chờ lệnh';
  assert (select du_lieu ? 'buoc_id' from public.don_dat_xuong where deal_mua_id = pg_temp.v('f')) is false, 'đơn không giữ cột đích của bên đặt';
end $$;

rollback;
