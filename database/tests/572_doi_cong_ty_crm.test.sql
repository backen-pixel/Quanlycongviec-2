-- Kiểm 572: Sale tự đổi công ty lead / deal tạo nhầm (không cần quyền ở công ty nhận), chứng từ công ty cũ huỷ và ở lại, khách chép,
--   Sale giữ xem thẻ (Theo dõi chéo), quản lý công ty nhận được báo; đã thu tiền thì chặn; khôi phục đưa thẻ + khách + chứng từ về như cũ;
--   công ty mới đã lập chứng từ thì không khôi phục. CHÉO CÔNG TY: người công ty khác / người chỉ Tham gia không đổi, không khôi phục,
--   không xem được lịch sử đổi. Trước 572 (--max 571): hàm chưa có. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (A, phụ trách deal) · 02 TG (A, chỉ Tham gia trên deal) · 03 QL B (quản trị B) · 04 NV C (nhân viên C) · 05 QT HST
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005720' || x)::uuid, 'u572' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000572a01', 'h-572', 'H572');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000572c01', '30000000-0000-0000-0000-000000572a01', 'a572', 'Công ty A 572'),
  ('10000000-0000-0000-0000-000000572c02', '30000000-0000-0000-0000-000000572a01', 'b572', 'Công ty B 572'),
  ('10000000-0000-0000-0000-000000572c03', '30000000-0000-0000-0000-000000572a01', 'c572', 'Công ty C 572');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k join public.cong_ty c on c.he_sinh_thai_id = k.he_sinh_thai_id
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000572a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005720' || x)::uuid, '30000000-0000-0000-0000-000000572a01', ('00000000-0000-0000-0000-0000005720' || x)::uuid, 'NV 572-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000572001', '10000000-0000-0000-0000-000000572c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000572002', '10000000-0000-0000-0000-000000572c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000572003', '10000000-0000-0000-0000-000000572c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000572004', '10000000-0000-0000-0000-000000572c03', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000572a01', '20000000-0000-0000-0000-000000572005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
create function pg_temp.ct(k text) returns text language sql security definer as $$ select trang_thai from public.chung_tu where id = pg_temp.v(k) $$;
create function pg_temp.tin(k_nv text, k_the text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(k_nv) and ban_ghi_id = pg_temp.v(k_the) $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000572a01'), ('a', '10000000-0000-0000-0000-000000572c01'),
  ('b', '10000000-0000-0000-0000-000000572c02'), ('c', '10000000-0000-0000-0000-000000572c03'),
  ('sale', '20000000-0000-0000-0000-000000572001'), ('tg', '20000000-0000-0000-0000-000000572002'), ('qlb', '20000000-0000-0000-0000-000000572003'),
  ('nvc', '20000000-0000-0000-0000-000000572004'), ('qt', '20000000-0000-0000-0000-000000572005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select 'd_mo', id from public.module_buoc where pipeline_id = (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
do $$ begin assert pg_temp.v('crm') is not null and pg_temp.v('d_mo') is not null
  and exists (select 1 from public.cong_ty_module where cong_ty_id = pg_temp.v('b') and module_id = pg_temp.v('crm')), 'fixture: B dùng CRM'; end $$;

-- khách A (có SĐT); deal 1 có báo giá đã gửi + hoá đơn chưa thu; deal 2 có khoản thu
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, dia_chi) values
  ('60000000-0000-0000-0000-000000572d01', pg_temp.v('hst'), pg_temp.v('a'), 'Khách 572', '0900000572', '1 Đường 572');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000572b01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 41, 'Deal 572 nhầm công ty', pg_temp.v('sale'), pg_temp.v('sale'), '60000000-0000-0000-0000-000000572d01'),
  ('50000000-0000-0000-0000-000000572b02', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 42, 'Deal 572 đã thu', pg_temp.v('sale'), pg_temp.v('sale'), null);
insert into t values ('d1', '50000000-0000-0000-0000-000000572b01'), ('d2', '50000000-0000-0000-0000-000000572b02');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('d1'), pg_temp.v('tg'), 'tham_gia');
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, han, tong_tien) values
  ('70000000-0000-0000-0000-000000572e01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'bao_gia', 1, 'chap_nhan', current_date - 10, 1000000),
  ('70000000-0000-0000-0000-000000572e02', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'hoa_don', 1, 'chua_thu', null, 1000000),
  ('70000000-0000-0000-0000-000000572e03', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d2'), 'hoa_don', 2, 'thu_mot_phan', null, 1000000);
insert into t values ('bg', '70000000-0000-0000-0000-000000572e01'), ('hd', '70000000-0000-0000-0000-000000572e02'), ('hd2', '70000000-0000-0000-0000-000000572e03');
insert into public.khoan_thu (id, chung_tu_id, so_tien, ngay) values ('80000000-0000-0000-0000-000000572f01', pg_temp.v('hd2'), 300000, current_date);

-- ── 1. chặn: người chỉ Tham gia (A), người công ty C, người quản trị B (CHÉO CÔNG TY) không đổi / không xem lựa chọn ──
select pg_temp.la('00000000-0000-0000-0000-000000572002');
do $$ begin
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('b'), 'Nhầm')) like 'Chỉ người phụ trách%', 'Tham gia không đổi';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000572004');
do $$ begin
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('c'), 'Kéo về C')) like 'Chỉ người phụ trách%', 'công ty C không kéo deal A';
  assert pg_temp.loi(format('select public.cong_ty_nhan_crm(%L)', pg_temp.v('d1'))) like 'Chỉ người phụ trách%', 'công ty C không xem lựa chọn';
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', gen_random_uuid(), pg_temp.v('c'), 'Dò')) like 'Chỉ người phụ trách%', 'thẻ không có: cùng câu';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000572003');
do $$ begin
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('b'), 'Kéo về B')) like 'Chỉ người phụ trách%', 'quản trị B không kéo deal A';
end $$;

-- ── 2. Sale: lựa chọn; deal đã thu tiền bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000572001');
do $$ declare x jsonb := public.cong_ty_nhan_crm(pg_temp.v('d1')); begin
  assert x -> 'cong_ty' @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('b'))) and not (x -> 'cong_ty' @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('a')))),
    'lựa chọn: B, C (không có A)';
  assert (x ->> 'chung_tu_mo')::int = 2 and not (x ->> 'da_thu')::boolean, 'báo trước 2 chứng từ sẽ huỷ, chưa thu';
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d2'), pg_temp.v('b'), 'Nhầm')) like 'Deal đã thu tiền%', 'đã thu thì chặn';
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('b'), ' ')) = 'Ghi lý do đổi công ty', 'bắt lý do';
end $$;

-- ── 3. Sale đổi deal 1 sang B ──
do $$ begin insert into t values ('h1', public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Tạo nhầm công ty')); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('d1')).cong_ty_id = pg_temp.v('b') and (pg_temp.bg('d1')).phu_trach_id is null, 'sang B, chưa phụ trách';
  assert (select cong_ty_id from public.doi_tac where id = (pg_temp.bg('d1')).doi_tac_id) = pg_temp.v('b')
     and (select sdt from public.doi_tac where id = (pg_temp.bg('d1')).doi_tac_id) = '0900000572', 'khách chép sang B';
  assert exists (select 1 from public.doi_tac where id = '60000000-0000-0000-0000-000000572d01' and cong_ty_id = pg_temp.v('a')), 'khách cũ ở lại A';
  assert pg_temp.ct('bg') = 'tu_choi' and pg_temp.ct('hd') = 'huy', 'chứng từ A huỷ';
  assert (select bool_and(cong_ty_id = pg_temp.v('a')) from public.chung_tu where ban_ghi_id = pg_temp.v('d1')), 'chứng từ ở lại A';
  assert pg_temp.tin('qlb', 'd1') = 1, 'quản trị B được báo';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('d1') and nhan_vien_id = pg_temp.v('sale') and vai = 'theo_doi' and cheo), 'Sale giữ Theo dõi chéo';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('d1')::text and bang = 'ban_ghi_chuyen_cong_ty' and cong_ty_id = pg_temp.v('a')), 'nhật ký cho A';
end $$;
-- Sale còn xem thẻ, thấy dải khôi phục; người công ty C không thấy lịch sử, không khôi phục (CHÉO CÔNG TY)
select pg_temp.la('00000000-0000-0000-0000-000000572001');
do $$ declare x jsonb := public.doi_cong_ty_crm_gan_nhat(pg_temp.v('d1')); begin
  assert x ->> 'den' = 'Công ty B 572' and (x ->> 'khoi_phuc_duoc')::boolean and (x ->> 'chung_tu_huy')::int = 2, 'Sale thấy dải: ' || coalesce(x::text, 'null');
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('c'), 'Đổi tiếp')) like 'Chỉ người phụ trách%', 'Sale (chéo) không đổi tiếp';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000572004');
do $$ begin
  assert public.doi_cong_ty_crm_gan_nhat(pg_temp.v('d1')) is null, 'công ty C không thấy lịch sử';
  assert pg_temp.loi(format('select public.khoi_phuc_doi_cong_ty_crm(%L, %L)', pg_temp.v('d1'), 'Đưa về')) like 'Chỉ người đã đổi%', 'công ty C không khôi phục';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000572002');
do $$ begin
  assert pg_temp.loi(format('select public.khoi_phuc_doi_cong_ty_crm(%L, %L)', pg_temp.v('d1'), 'Đưa về')) like 'Chỉ người đã đổi%', 'Tham gia ở A không khôi phục';
end $$;

-- ── 4. B lập báo giá mới → chặn khôi phục; huỷ (Từ chối) thì khôi phục được ──
reset role;
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai) values
  ('70000000-0000-0000-0000-000000572e04', pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('d1'), 'bao_gia', 1, 'nhap');
select pg_temp.la('00000000-0000-0000-0000-000000572001');
do $$ begin
  assert pg_temp.loi(format('select public.khoi_phuc_doi_cong_ty_crm(%L, %L)', pg_temp.v('d1'), 'Đưa về')) like 'Công ty "Công ty B 572" đã lập%', 'B đã lập chứng từ: chặn';
end $$;
reset role;
update public.chung_tu set trang_thai = 'tu_choi' where id = '70000000-0000-0000-0000-000000572e04';
select pg_temp.la('00000000-0000-0000-0000-000000572001');
do $$ begin perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d1'), 'Đổi nhầm, đưa về'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('d1')).cong_ty_id = pg_temp.v('a') and (pg_temp.bg('d1')).so = 41 and (pg_temp.bg('d1')).phu_trach_id = pg_temp.v('sale'), 'về A, giữ số 41, phụ trách Sale';
  assert (pg_temp.bg('d1')).doi_tac_id = '60000000-0000-0000-0000-000000572d01', 'khách cũ gắn lại';
  assert pg_temp.ct('bg') = 'chap_nhan' and pg_temp.ct('hd') = 'chua_thu', 'chứng từ về trạng thái cũ (báo giá hết hạn vẫn về Chấp nhận)';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('d1') and nhan_vien_id = pg_temp.v('sale')), 'bỏ dòng Theo dõi đã thêm';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('d1') and nhan_vien_id = pg_temp.v('tg')), 'thành viên cũ còn';
  assert (select khoi_phuc_boi from public.ban_ghi_chuyen_ct where id = pg_temp.v('h1')) = pg_temp.v('sale'), 'lịch sử ghi người khôi phục';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000572001');
do $$ begin
  assert pg_temp.loi(format('select public.khoi_phuc_doi_cong_ty_crm(%L, %L)', pg_temp.v('d1'), 'Lần nữa')) = 'Không có lần đổi công ty nào để khôi phục', 'khôi phục một lần';
  assert public.doi_cong_ty_crm_gan_nhat(pg_temp.v('d1')) is null, 'hết dải';
end $$;

-- ── 5. đảo hết khoản thu thì deal 2 đổi được; người dùng không đọc thẳng bảng lịch sử ──
reset role;
insert into public.khoan_thu (chung_tu_id, so_tien, ngay, dao_cua_id, ly_do) values (pg_temp.v('hd2'), -300000, current_date, '80000000-0000-0000-0000-000000572f01', 'Thu nhầm công ty, hoàn khách');
select pg_temp.la('00000000-0000-0000-0000-000000572001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_cong_ty_crm(%L, %L, null, %L)', pg_temp.v('d2'), pg_temp.v('c'), 'Nhầm công ty')) is null, 'đảo hết thu: đổi được';
  assert pg_temp.loi('select count(*) from public.ban_ghi_chuyen_ct') like '%permission denied%', 'không đọc thẳng bảng lịch sử';
end $$;
reset role;
do $$ begin assert (pg_temp.bg('d2')).cong_ty_id = pg_temp.v('c'), 'deal 2 sang C'; end $$;

rollback;
