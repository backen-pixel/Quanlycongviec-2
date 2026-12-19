-- Kiểm 471: sự cố công trình — đội lắp (công ty lắp) báo; điều phối luôn được báo, Sale (công ty bán) khi ảnh hưởng ngày / tiền hoặc thiếu hàng,
--   xưởng (công ty xưởng) khi thiếu hàng; sự cố không xoá, chỉ đóng kèm cách xử lý; CHÉO CÔNG TY: Lắp B và Sale không ghi / đóng; xoá hẳn thẻ không kẹt. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A, phụ trách thẻ) · 05 ĐP2 (lắp B) · 06 SALE2 · 07 ĐỘI LẮP (lắp A, tham gia) · 08 ĐP thứ hai của lắp A
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004710' || x)::uuid, 'u471' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000471a01', 'h-471', 'H471');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000471c01', '30000000-0000-0000-0000-000000471a01', 'ban471', 'Bán 471'),
  ('10000000-0000-0000-0000-000000471c02', '30000000-0000-0000-0000-000000471a01', 'xuong471', 'Xưởng 471'),
  ('10000000-0000-0000-0000-000000471c03', '30000000-0000-0000-0000-000000471a01', 'lapa471', 'Lắp A 471'),
  ('10000000-0000-0000-0000-000000471c04', '30000000-0000-0000-0000-000000471a01', 'lapb471', 'Lắp B 471');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000471c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000471c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000471c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000471c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000471a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004710' || x)::uuid, '30000000-0000-0000-0000-000000471a01', ('00000000-0000-0000-0000-0000004710' || x)::uuid, 'NV 471-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07','08']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000471001', '10000000-0000-0000-0000-000000471c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471002', '10000000-0000-0000-0000-000000471c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471003', '10000000-0000-0000-0000-000000471c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471004', '10000000-0000-0000-0000-000000471c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471005', '10000000-0000-0000-0000-000000471c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471006', '10000000-0000-0000-0000-000000471c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471007', '10000000-0000-0000-0000-000000471c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000471008', '10000000-0000-0000-0000-000000471c03', 'dieu_phoi_vc', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000471a01', '20000000-0000-0000-0000-000000471001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000471c01'), ('xuong', '10000000-0000-0000-0000-000000471c02'),
  ('lapa', '10000000-0000-0000-0000-000000471c03'), ('lapb', '10000000-0000-0000-0000-000000471c04'),
  ('qd', '20000000-0000-0000-0000-000000471003'), ('sale', '20000000-0000-0000-0000-000000471002'), ('doi', '20000000-0000-0000-0000-000000471007'), ('dpa2', '20000000-0000-0000-0000-000000471008'), ('dp', '20000000-0000-0000-0000-000000471004'), ('dp2', '20000000-0000-0000-0000-000000471005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000471a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000471b01', '30000000-0000-0000-0000-000000471a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 471',
   '20000000-0000-0000-0000-000000471002', '20000000-0000-0000-0000-000000471002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000471b01');

select pg_temp.la('00000000-0000-0000-0000-000000471002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
insert into t select 'loai_su_co', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Sự cố';
insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, thu_tu, dang_dung)
values (pg_temp.v('ldvc'), '30000000-0000-0000-0000-000000471a01', 'Thêm vật tư', false, 2, true);
insert into t select 'loai_khac', id from public.module_phat_sinh_loai where module_id = pg_temp.v('ldvc') and ten = 'Thêm vật tư';
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
create function pg_temp.ps(p_muc text, p_ghi text) returns jsonb language sql as $$
  select jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false, 'ghi_chu', p_ghi, 'muc', p_muc) $$;
grant execute on function pg_temp.ps(text, text) to authenticated;
do $$ begin assert pg_temp.v('loai_su_co') is not null, 'có loại Sự cố (401)'; end $$;

-- ── 1. Đội lắp (công ty lắp) báo sự cố: kiểm đầu vào; mức quyết định ai được báo ──
select pg_temp.la('00000000-0000-0000-0000-000000471007');
do $$ begin
  assert pg_temp.loi(format('select public.bao_su_co(%L, %L)', pg_temp.v('ld'), pg_temp.ps(null, 'Vỡ ốc'))) = 'Chọn mức sự cố', 'bắt mức';
  assert pg_temp.loi(format('select public.bao_su_co(%L, %L)', pg_temp.v('ld'), pg_temp.ps('tai_cho', ' x '))) like 'Ghi rõ sự cố%', 'bắt mô tả';
  insert into t values ('sc1', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('tai_cho', 'Vỡ ốc chân tủ')));
end $$;
reset role;
do $$ begin
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('sc1')) = 'tai_cho', 'mức tại chỗ';
  assert pg_temp.so_tin('dp', 'Sự cố ở % (xử lý tại chỗ): Vỡ ốc chân tủ') = 1 and pg_temp.so_tin('dpa2', 'Sự cố ở %') = 1, 'báo điều phối (phụ trách + vai điều phối)';
  assert pg_temp.so_tin('sale', 'Sự cố%') = 0 and pg_temp.so_tin('qd', 'Sự cố%') = 0 and pg_temp.so_tin('doi', 'Sự cố%') = 0, 'tại chỗ: không báo Sale, xưởng, chính mình';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000471007');
do $$ begin insert into t values ('sc2', public.bao_su_co(pg_temp.v('ld'), pg_temp.ps('thieu_hang', 'Thiếu 2 cánh tủ trên'))); end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Sự cố ở % (thiếu / sai hàng): Thiếu 2 cánh tủ trên') = 1, 'thiếu hàng: báo Sale (công ty bán), gắn deal';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx') and noi_dung like 'Sự cố ở %Thiếu 2 cánh%') = 1,
    'thiếu hàng: báo xưởng (công ty xưởng), gắn thẻ Sản xuất';
  assert pg_temp.so_tin('dp', 'Sự cố ở %') = 2, 'điều phối luôn được báo';
end $$;

-- đường phát sinh chung, loại "Sự cố", ảnh hưởng hạn → tự là "ảnh hưởng", báo Sale
select pg_temp.la('00000000-0000-0000-0000-000000471007');
do $$ begin
  insert into t values ('sc3', public.ghi_phat_sinh(pg_temp.v('ld'), jsonb_build_object('loai_id', pg_temp.v('loai_su_co'), 'co_phi', false,
    'ghi_chu', 'Tường không phẳng, phải đục', 'so_ngay_han', 2)));
  insert into t values ('ps_khac', public.ghi_phat_sinh(pg_temp.v('ld'), jsonb_build_object('loai_id', pg_temp.v('loai_khac'), 'co_phi', false, 'ghi_chu', 'Thêm nẹp')));
end $$;
reset role;
do $$ begin
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('sc3')) = 'anh_huong', 'tự suy mức ảnh hưởng';
  assert pg_temp.so_tin('sale', 'Sự cố ở % (ảnh hưởng ngày hoặc tiền): Tường không phẳng, phải đục · ảnh hưởng hạn +2 ngày') = 1, 'ảnh hưởng: báo Sale';
  assert pg_temp.so_tin('qd', 'Sự cố ở %Tường%') = 0, 'ảnh hưởng: không báo xưởng';
  assert (select su_co from public.ban_ghi_phat_sinh where id = pg_temp.v('ps_khac')) is null, 'loại khác không phải sự cố';
end $$;

-- ── 2. Không xoá, chỉ đóng kèm cách xử lý ──
select pg_temp.la('00000000-0000-0000-0000-000000471007');
do $$ begin
  assert pg_temp.loi(format('select public.xoa_phat_sinh(%L)', pg_temp.v('sc2'))) like 'Sự cố không xoá được%', 'sự cố không xoá';
  perform public.xoa_phat_sinh(pg_temp.v('ps_khac'));   -- phát sinh thường vẫn xoá được
  assert pg_temp.loi(format('select public.dong_su_co(%L, %L)', pg_temp.v('sc2'), 'ok')) like 'Ghi cách xử lý%', 'bắt cách xử lý';
  perform public.dong_su_co(pg_temp.v('sc2'), 'Xưởng giao bù chiều nay, đã lắp đủ');
  assert pg_temp.loi(format('select public.dong_su_co(%L, %L)', pg_temp.v('sc2'), 'Lần hai')) = 'Sự cố đã đóng', 'không đóng hai lần';
end $$;
reset role;
do $$ declare v jsonb; begin
  assert not exists (select 1 from public.ban_ghi_phat_sinh where id = pg_temp.v('ps_khac')), 'phát sinh thường đã xoá';
  assert (select dong_boi from public.ban_ghi_phat_sinh where id = pg_temp.v('sc2')) = pg_temp.v('doi')
     and (select ghi_chu from public.ban_ghi_phat_sinh where id = pg_temp.v('sc2')) = 'Thiếu 2 cánh tủ trên', 'đóng, giữ nội dung';
  assert pg_temp.so_tin('sale', 'Đã đóng sự cố ở %Thiếu 2 cánh tủ trên — cách xử lý: Xưởng giao bù%') = 1 and pg_temp.so_tin('qd', 'Đã đóng sự cố%') = 1, 'báo lại người đã được báo';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_phat_sinh' and ban_ghi_id = pg_temp.v('ld')::text and hanh_dong = 'UPDATE' and sau ->> 'dong' = 'true'), 'nhật ký đóng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000471004');
do $$ declare v jsonb; begin
  v := public.trang_thai_su_co(pg_temp.v('ld'));
  assert jsonb_array_length(v) = 3 and (select count(*) from jsonb_array_elements(v) e where e ->> 'dong_luc' is not null and e ->> 'cach_xu_ly' like 'Xưởng giao bù%') = 1,
    'trạng thái sự cố: ' || v::text;
end $$;

-- ── 3. Chéo công ty: điều phối Lắp B, Sale (công ty bán) không ghi / đóng / đọc trạng thái trên thẻ của Lắp A ──
select pg_temp.la('00000000-0000-0000-0000-000000471005');
do $$ begin
  assert pg_temp.loi(format('select public.bao_su_co(%L, %L)', pg_temp.v('ld'), pg_temp.ps('tai_cho', 'Thử chéo'))) like 'Cần quyền%', 'Lắp B không báo';
  assert pg_temp.loi(format('select public.dong_su_co(%L, %L)', pg_temp.v('sc1'), 'Thử chéo')) like 'Cần quyền%', 'Lắp B không đóng';
  assert pg_temp.loi(format('select public.trang_thai_su_co(%L)', pg_temp.v('ld'))) like 'Không có quyền%', 'Lắp B không xem';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000471002');
do $$ begin
  assert pg_temp.loi(format('select public.dong_su_co(%L, %L)', pg_temp.v('sc1'), 'Sale đóng hộ')) like 'Cần quyền%', 'Sale không đóng thay đội lắp';
  assert pg_temp.loi(format('select public.bao_su_co(%L, %L)', pg_temp.v('deal'), pg_temp.ps('tai_cho', 'Thử ở deal'))) = 'Sự cố công trình ghi ở thẻ Lắp đặt', 'chỉ thẻ Lắp đặt';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.bao_su_co(uuid, jsonb)', 'execute') and not has_function_privilege('anon', 'public.dong_su_co(uuid, text)', 'execute'), 'anon';
  assert not has_function_privilege('authenticated', 'public.bao_tin_su_co(public.ban_ghi, text, text)', 'execute')
     and not has_function_privilege('authenticated', 'public.su_co_truoc_them()', 'execute'), 'hàm nội bộ / trigger không cho client';
end $$;

-- ── 4. Xoá hẳn thẻ thì sự cố đi theo (không kẹt) ──
delete from public.ban_ghi where id = pg_temp.v('ld');
do $$ begin assert not exists (select 1 from public.ban_ghi_phat_sinh where ban_ghi_id = pg_temp.v('ld')), 'xoá thẻ kéo theo sự cố'; end $$;

rollback;
