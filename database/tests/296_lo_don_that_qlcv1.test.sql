-- Kiểm 296: (1) gia hạn ghi bên gây trễ + lý do vào nhật ký, không lý do bị chặn từ 405, lý do không dính sang lần ghi sau, bên lạ bị chặn;
--   (2) ngày lấy hàng đã qua bị chặn khi đặt mới / đổi, giữ nguyên ngày cũ thì qua, việc hệ thống không chặn;
--   (3) Sale có quyền bàn giao của deal tạo đơn phát sinh từ deal (ngày lắp theo deal, không thêm deal), không đặt xưởng khác được,
--       Sale không bàn giao được thì bị chặn; quản đốc vẫn tạo từ thẻ Sản xuất như cũ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE (phụ trách deal) · 03 QĐ xưởng · 04 SALE2 (nhân viên bán, không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002960' || x)::uuid, 'u296' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000296a01', 'h-296', 'H296');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000296c01', '30000000-0000-0000-0000-000000296a01', 'ban296', 'Bán 296'),
  ('10000000-0000-0000-0000-000000296c02', '30000000-0000-0000-0000-000000296a01', 'xuong296', 'Xưởng 296');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000296c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000296c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000296a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002960' || x)::uuid, '30000000-0000-0000-0000-000000296a01', ('00000000-0000-0000-0000-0000002960' || x)::uuid, 'NV 296-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000296001', '10000000-0000-0000-0000-000000296c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000296002', '10000000-0000-0000-0000-000000296c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000296003', '10000000-0000-0000-0000-000000296c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000296004', '10000000-0000-0000-0000-000000296c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000296a01', '20000000-0000-0000-0000-000000296001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000296c01'), ('xuong', '10000000-0000-0000-0000-000000296c02'),
  ('sale', '20000000-0000-0000-0000-000000296002'), ('qd', '20000000-0000-0000-0000-000000296003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000296a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, han_chot) values
  ('50000000-0000-0000-0000-000000296b01', '30000000-0000-0000-0000-000000296a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp 296',
   pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.ngay(5));
insert into t values ('deal', '50000000-0000-0000-0000-000000296b01');

-- ── 1. Gia hạn ──
select pg_temp.la('00000000-0000-0000-0000-000000296002');
do $$ begin
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(9), 'ly_do', 'xyz', 'ben_tre', 'troi')))
    = 'Bên gây trễ không hợp lệ', 'bên lạ';
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(9), 'ly_do', 'Khách chưa duyệt bản vẽ', 'ben_tre', 'khach'));
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(12), 'ly_do', 'Thiếu nhôm', 'ben_tre', 'noi_bo'));   -- 405: không lý do thì bị chặn (test 405)
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('tieu_de', 'Tủ bếp 296 (đổi tên)', 'ly_do', 'không dùng'));   -- hạn không đổi: bỏ qua lý do
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).han_chot = pg_temp.ngay(12), 'hạn mới';
  assert (select count(*) from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('deal')::text and ly_do = 'Gia hạn (khách): Khách chưa duyệt bản vẽ') = 1, 'nhật ký có bên + lý do';
  assert (select count(*) from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('deal')::text and ly_do is not null) = 2, 'lý do không dính sang lần sửa sau (2 lần gia hạn, lần đổi tên không có lý do)';
  assert coalesce(current_setting('app.ly_do', true), '') = '', 'trả lại lý do cũ của giao dịch';
end $$;

-- ── 3a. Chốt + bàn giao SX (ngày lắp D+10) ──
select pg_temp.la('00000000-0000-0000-0000-000000296002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', pg_temp.ngay(10), 'buoc_id', pg_temp.v('d_thang'), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;

-- ── 2. Ngày lấy hàng đã qua ──
do $$ begin
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('ban'), jsonb_build_object('ngay_giao', pg_temp.ngay(-2))))
    like 'Ngày lấy hàng % đã qua%', 'kế hoạch VC/LĐ: ngày đã qua bị chặn';
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('ban'), jsonb_build_object('ngay_giao', pg_temp.ngay(8))));
end $$;
reset role;
-- giả như hôm qua đã hẹn lấy hàng hôm qua (hệ thống ghi, không đăng nhập: không chặn)
select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
update public.ban_ghi set ngay_giao = pg_temp.ngay(-1) where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000296001');
do $$ begin
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(-1), 'việc hệ thống không chặn';
  assert pg_temp.loi(format('select public.dat_ngay_giao(%L, %L)', pg_temp.v('ld'), pg_temp.ngay(-3))) like 'Ngày lấy hàng % đã qua%', 'đổi về ngày đã qua bị chặn';
  perform public.sua_ban_ghi(pg_temp.v('ld'), '{"mo_ta": "Ghi chú mới"}');   -- ngày cũ (đã qua) giữ nguyên: sửa thẻ vẫn được
  perform public.dat_ngay_giao(pg_temp.v('ld'), pg_temp.ngay(0), 'Thử đổi (470)');
  assert (pg_temp.bg('ld')).ngay_giao = pg_temp.ngay(0), 'đổi sang hôm nay được';
end $$;

-- ── 3b. Đơn phát sinh từ deal ──
select pg_temp.la('00000000-0000-0000-0000-000000296002');
do $$ begin
  perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(15), 'Thử dời ngày', 'noi_bo');
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L, %L)', pg_temp.v('deal'), 'xuong_khac', jsonb_build_object('cong_ty_id', pg_temp.v('ban'))))
    like 'Từ deal chỉ tạo được đơn phát sinh%', 'Sale không đặt xưởng khác';
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L)', pg_temp.v('sx'), 'phat_sinh')) like 'Cần quyền "Đơn phát sinh%', 'Sale không có quyền trên thẻ SX (như cũ)';
end $$;
reset role;
-- thẻ SX gốc đã xong (không còn nhận ngày lắp mới) — đơn phát sinh vẫn phải lấy ngày lắp của deal
update public.ban_ghi set ngay_lap = pg_temp.ngay(10), ket_thuc_luc = now() where id = pg_temp.v('sx');
update public.ban_ghi set ngay_lap = pg_temp.ngay(20) where id = pg_temp.v('deal');
select pg_temp.la('00000000-0000-0000-0000-000000296002');
do $$ begin
  insert into t values ('ps', public.tao_sx_con(pg_temp.v('deal'), 'phat_sinh', '{"tieu_de": "Phát sinh: 2 cánh tủ", "ghi_chu": "Giống vật liệu cũ"}'));
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ps')).cong_ty_id = pg_temp.v('xuong') and (pg_temp.bg('ps')).module_id = pg_temp.v('san_xuat'), 'thẻ SX mới ở xưởng của deal';
  assert (pg_temp.bg('ps')).ngay_lap = pg_temp.ngay(20), 'ngày lắp theo deal, không theo thẻ gốc: ' || (pg_temp.bg('ps')).ngay_lap;
  assert exists (select 1 from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('sx') and dich_id = pg_temp.v('ps') and canh_id like 'tay:phat_sinh:%'), 'nối về thẻ SX gốc';
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('crm') and he_sinh_thai_id = '30000000-0000-0000-0000-000000296a01') = 1, 'không thêm deal';
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('ps') and nhan_vien_id = pg_temp.v('qd')) = 1, 'báo quản đốc';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000296004');
do $$ begin
  assert pg_temp.loi(format('select public.tao_sx_con(%L, %L)', pg_temp.v('deal'), 'phat_sinh')) like 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal%', 'Sale khác không bàn giao được deal này';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000296003');
do $$ begin
  assert public.tao_sx_con(pg_temp.v('sx'), 'phat_sinh', '{}') is not null, 'quản đốc tạo từ thẻ SX như cũ';
end $$;

rollback;
