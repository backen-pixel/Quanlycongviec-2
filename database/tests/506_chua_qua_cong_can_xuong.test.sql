-- Kiểm 506 (nhãn "Chưa qua cổng", nhãn tạm dừng chỉ cùng công ty, trường canh_bao của lịch lắp) và 507 (sự cố "cần xưởng xử lý").
--   Công ty bán · xưởng · Lắp A · Lắp B (CHÉO CÔNG TY: Lắp B không đọc nhãn / không báo sự cố; thẻ Lắp A khác công ty deal → không nhãn tạm dừng). ROLLBACK.
--   01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A, phụ trách thẻ) · 05 ĐP2 (lắp B) · 07 ĐỘI LẮP (lắp A, tham gia)
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005060' || x)::uuid, 'u506' || x || '@t.local' from unnest(array['01','02','03','04','05','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000506a01', 'h-506', 'H506');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000506c01', '30000000-0000-0000-0000-000000506a01', 'ban506', 'Bán 506'),
  ('10000000-0000-0000-0000-000000506c02', '30000000-0000-0000-0000-000000506a01', 'xuong506', 'Xưởng 506'),
  ('10000000-0000-0000-0000-000000506c03', '30000000-0000-0000-0000-000000506a01', 'lapa506', 'Lắp A 506'),
  ('10000000-0000-0000-0000-000000506c04', '30000000-0000-0000-0000-000000506a01', 'lapb506', 'Lắp B 506');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000506c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000506c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000506c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000506c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000506a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005060' || x)::uuid, '30000000-0000-0000-0000-000000506a01', ('00000000-0000-0000-0000-0000005060' || x)::uuid, 'NV 506-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000506001', '10000000-0000-0000-0000-000000506c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000506002', '10000000-0000-0000-0000-000000506c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000506003', '10000000-0000-0000-0000-000000506c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000506004', '10000000-0000-0000-0000-000000506c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000506005', '10000000-0000-0000-0000-000000506c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000506007', '10000000-0000-0000-0000-000000506c03', 'doi_lap', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000506a01', '20000000-0000-0000-0000-000000506001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.cb(the text) returns jsonb language sql as $$ select public.canh_bao_lenh(array[pg_temp.v(the)]) -> pg_temp.v(the)::text $$;
create function pg_temp.lich(the text) returns jsonb language sql as $$
  select e from jsonb_array_elements(public.tra_lap_dat(pg_temp.ngay(-1), pg_temp.ngay(7))) e where e ->> 'id' = pg_temp.v(the)::text $$;
grant execute on function pg_temp.cb(text), pg_temp.lich(text) to authenticated;
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
insert into t values ('ban', '10000000-0000-0000-0000-000000506c01'), ('xuong', '10000000-0000-0000-0000-000000506c02'),
  ('lapa', '10000000-0000-0000-0000-000000506c03'), ('lapb', '10000000-0000-0000-0000-000000506c04'),
  ('qd', '20000000-0000-0000-0000-000000506003'), ('sale', '20000000-0000-0000-0000-000000506002'), ('doi', '20000000-0000-0000-0000-000000506007'),
  ('dp', '20000000-0000-0000-0000-000000506004'), ('dp2', '20000000-0000-0000-0000-000000506005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000506a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_cong', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1 offset 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
update public.module_buoc set cong_giao_hang = true where id = pg_temp.v('ld_cong');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000506b01', '30000000-0000-0000-0000-000000506a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 506',
   '20000000-0000-0000-0000-000000506002', '20000000-0000-0000-0000-000000506002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000506b01');
-- Cọc tới hạn hôm qua, chưa thu → cổng giao hàng chặn
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values (pg_temp.v('deal'), 1, 'Cọc', 1000000, pg_temp.ngay(-1));
do $$ begin assert pg_temp.v('ld_cong') is not null, 'có cột cổng thử'; end $$;

select pg_temp.la('00000000-0000-0000-0000-000000506002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'), 'ly_do_coc', 'Khách hẹn chuyển cọc')));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(1))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
do $$ begin
  assert (select g.thu_tu < c.thu_tu from public.ban_ghi b join public.module_buoc g on g.id = b.buoc_id, public.module_buoc c
          where b.id = pg_temp.v('ld') and c.id = pg_temp.v('ld_cong')), 'thẻ Lắp đặt đứng trước cổng';
  assert public.thieu_thanh_toan(pg_temp.v('ld')) is not null, 'cổng đang chặn';
end $$;

-- ══ 506: "Chưa qua cổng" từ hôm trước ngày lấy hàng ══
select pg_temp.la('00000000-0000-0000-0000-000000506004');
do $$ begin
  assert (pg_temp.cb('ld') ->> 'chua_qua_cong')::boolean, 'Kanban: nhãn Chưa qua cổng: ' || coalesce(pg_temp.cb('ld')::text, 'null');
  assert pg_temp.cb('ld') ->> 'ly_do' is null and pg_temp.cb('ld')::text not like '%1000000%', 'không lộ lý do / số tiền';
  assert (pg_temp.lich('ld') -> 'canh_bao' ->> 'chua_qua_cong')::boolean, 'lịch lắp / điều phối có nhãn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000506005');   -- ĐP Lắp B
do $$ begin
  assert pg_temp.cb('ld') is null and public.canh_bao_lenh(array[pg_temp.v('ld'), pg_temp.v('deal')]) = '{}', 'CHÉO: Lắp B không đọc nhãn thẻ của Lắp A';
  assert pg_temp.lich('ld') is null, 'CHÉO: Lắp B không thấy trong lịch';
end $$;
reset role;
update public.ban_ghi set ngay_giao = pg_temp.ngay(3) where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000506004');
do $$ begin assert pg_temp.cb('ld') is null, 'còn hơn 1 ngày tới ngày lấy hàng → chưa nhãn'; end $$;
reset role;
update public.ban_ghi set ngay_giao = pg_temp.ngay(0) where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000506004');
do $$ begin assert (pg_temp.cb('ld') ->> 'chua_qua_cong')::boolean, 'đúng ngày lấy hàng mà chưa qua cổng → vẫn nhãn'; end $$;
reset role;
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien)
values ('60000000-0000-0000-0000-000000506e01', '30000000-0000-0000-0000-000000506a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 50601, 'thu_mot_phan', 10000000);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000506e01', 1000000, pg_temp.ngay(0));
select pg_temp.la('00000000-0000-0000-0000-000000506004');
do $$ begin assert pg_temp.cb('ld') is null, 'thu đủ đợt tới hạn → hết nhãn'; end $$;

-- Tạm dừng deal: thẻ Lắp A (khác công ty deal) KHÔNG nhãn tạm dừng (TRÌNH); deal có nhãn
select pg_temp.la('00000000-0000-0000-0000-000000506002');
do $$ begin
  perform public.tam_dung_lenh(pg_temp.v('deal'), 'khach_hoan', 'Khách đi công tác');
  assert pg_temp.cb('deal') -> 'tam_dung' ->> 'ten' = 'Khách hoãn', 'deal có nhãn tạm dừng';
end $$;
reset role;
do $$ begin
  assert public.the_khoa_do_deal(pg_temp.v('ld')) is null and public.the_khoa_do_deal(pg_temp.v('sx')) is null, 'CHÉO: thẻ công ty khác không khoá';
  assert pg_temp.so_tin('dp', '%Tạm dừng%') = 0 and pg_temp.so_tin('qd', '%Tạm dừng%') = 0, 'CHÉO: không báo công ty khác';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000506004');
do $$ begin assert pg_temp.cb('ld') is null, 'CHÉO: thẻ Lắp A không nhãn tạm dừng'; end $$;

-- ══ 507: sự cố "cần xưởng xử lý" ══
reset role;
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('qd'), pg_temp.v('dp'), pg_temp.v('sale'));
create function pg_temp.ps(p_muc text, p_ghi text, p_xuong boolean) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false, 'ghi_chu', p_ghi, 'muc', p_muc, 'can_xuong', p_xuong) $$;
grant execute on function pg_temp.ps(text, text, boolean) to authenticated;
-- thẻ Lắp đặt lẻ (không nối thẻ Sản xuất) của Lắp A
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000506b02', '30000000-0000-0000-0000-000000506a01', pg_temp.v('lapa'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 902, 'Lắp lẻ 506',
   pg_temp.v('dp'), pg_temp.v('dp'));
insert into t values ('ld_le', '50000000-0000-0000-0000-000000506b02');

select pg_temp.la('00000000-0000-0000-0000-000000506007');
do $$ begin
  insert into t values ('sc1', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('tai_cho', 'Cánh tủ trầy từ xưởng', true)));
  insert into t values ('sc2', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('thieu_hang', 'Thiếu 2 tay nắm', true)));
  insert into t values ('sc3', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('tai_cho', 'Khách vắng 30 phút', false)));
end $$;
reset role;
do $$ begin
  assert (select can_xuong from public.ban_ghi_phat_sinh where id = pg_temp.v('sc1')) and not (select can_xuong from public.ban_ghi_phat_sinh where id = pg_temp.v('sc3')),
    'lưu ô cần xưởng';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx')
          and noi_dung like 'Sự cố cần xưởng xử lý ở %: Cánh tủ trầy từ xưởng') = 1, 'cần xưởng (tại chỗ): báo quản đốc, gắn thẻ Sản xuất';
  assert pg_temp.so_tin('qd', '%Thiếu 2 tay nắm%') = 1, 'thiếu hàng + cần xưởng: xưởng chỉ nhận một tin (471)';
  assert pg_temp.so_tin('qd', '%Khách vắng%') = 0, 'không chọn cần xưởng: xưởng không nhận';
  assert pg_temp.so_tin('sale', '%Cánh tủ trầy%') = 0, 'tại chỗ: vẫn không báo Sale';
  assert pg_temp.so_tin('doi', 'Sự cố cần xưởng%') = 0, 'không báo chính mình';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000506003');   -- QĐ xưởng thấy sự cố chờ xưởng
do $$ declare v jsonb := public.su_co_cho_xuong(pg_temp.v('sx')); begin
  assert jsonb_array_length(v) = 2 and v::text like '%Cánh tủ trầy%' and v::text like '%Thiếu 2 tay nắm%' and v::text not like '%Khách vắng%',
    'sự cố chờ xưởng gồm cần xưởng + thiếu hàng: ' || v::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000506004');
do $$ begin
  assert (select count(*) from jsonb_array_elements(public.trang_thai_su_co(pg_temp.v('ld'))) e where (e ->> 'can_xuong')::boolean) = 2, 'trạng thái trả can_xuong';
  assert pg_temp.loi(format('select public.bao_su_co(%L, %L)', pg_temp.v('ld_le'), pg_temp.ps('tai_cho', 'Vỡ kính', true))) like 'Thẻ Lắp đặt này không nối thẻ Sản xuất%',
    'thẻ không nối xưởng: không chọn được cần xưởng';
  perform public.dong_su_co(pg_temp.v('sc1'), 'Xưởng gửi cánh mới, đã thay');
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.ban_ghi_phat_sinh where ban_ghi_id = pg_temp.v('ld_le')), 'lỗi thì không ghi';
  assert pg_temp.so_tin('qd', 'Đã đóng sự cố ở %Cánh tủ trầy từ xưởng — cách xử lý: Xưởng gửi cánh mới%') = 1, 'đóng: báo lại xưởng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000506005');   -- ĐP Lắp B
do $$ begin
  assert pg_temp.loi(format('select public.bao_su_co(%L, %L)', pg_temp.v('ld'), pg_temp.ps('tai_cho', 'Thử chéo', true))) like 'Cần quyền%', 'CHÉO: Lắp B không báo';
  assert pg_temp.loi(format('select public.su_co_cho_xuong(%L)', pg_temp.v('sx'))) like 'Không có quyền%', 'CHÉO: Lắp B không đọc sự cố chờ xưởng';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('authenticated', 'public.bao_xuong_su_co(public.ban_ghi, text)', 'execute'), 'hàm báo xưởng nội bộ';
end $$;

rollback;
