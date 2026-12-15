-- Kiểm 578 (soát PR #29 C1, C2; vòng 16 M7): người Chịu trách nhiệm đổi công ty xong chỉ còn XEM thẻ ở công ty nhận (vai Theo dõi), khôi phục
--   trả vai cũ; người ngoài công ty nhận không bị gắn vào hồ sơ khách sẵn có trùng SĐT (chép mới), quản trị HST thì gắn; lý do ở tab Lịch sử
--   kèm chứng từ bị huỷ / trả lại. Fixture như 572. Trước 578 (--max 577): mục 1 lỗi. ROLLBACK.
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

create function pg_temp.sua(k text) returns boolean language sql as $$ select public.co_quyen_ban_ghi(pg_temp.v(k), 'sua') $$;
grant execute on function pg_temp.sua(text) to authenticated;
-- TG là người Chịu trách nhiệm của deal 1; công ty B đã có hồ sơ khách cùng SĐT (có ghi chú riêng của B)
update public.ban_ghi_nguoi set vai = 'chiu_trach_nhiem' where ban_ghi_id = pg_temp.v('d1') and nhan_vien_id = pg_temp.v('tg');
-- tao_luc sớm hơn: trong một giao dịch now() như nhau, khách chép ở mục 1 sẽ trùng giờ với hồ sơ này
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, ghi_chu, tao_luc) values
  ('60000000-0000-0000-0000-000000578d02', pg_temp.v('hst'), pg_temp.v('b'), 'Khách sẵn có của B', '0900000572', 'Ghi chú riêng của B', now() - interval '1 day');

-- ── 1. C1 + C2 + M7: TG (Chịu trách nhiệm, không làm ở B) đổi deal 1 sang B ──
select pg_temp.la('00000000-0000-0000-0000-000000572002');
do $$ begin assert pg_temp.sua('d1'), 'trước: TG sửa được'; perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Tạo nhầm công ty'); end $$;
do $$ begin
  assert not pg_temp.sua('d1'), 'C1: TG ở công ty B chỉ còn xem, không sửa';
  assert public.co_quyen_ban_ghi(pg_temp.v('d1'), 'xem'), 'TG vẫn xem để khôi phục';
end $$;
reset role;
do $$ begin
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('d1') and nhan_vien_id = pg_temp.v('tg')) = 'theo_doi', 'dòng TG về Theo dõi';
  assert (pg_temp.bg('d1')).doi_tac_id is distinct from '60000000-0000-0000-0000-000000578d02'
     and (select cong_ty_id from public.doi_tac where id = (pg_temp.bg('d1')).doi_tac_id) = pg_temp.v('b'), 'C2: không gắn hồ sơ sẵn có của B, chép mới ở B';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('d1')::text and bang = 'ban_ghi'
                 and ly_do like '%chứng từ:%Chấp nhận → Từ chối%' and ly_do like '%Chưa thu → Huỷ%'), 'M7: lý do kèm chứng từ bị huỷ';
end $$;

-- ── 2. TG khôi phục: trả vai Chịu trách nhiệm, lý do kèm chứng từ được trả lại ──
select pg_temp.la('00000000-0000-0000-0000-000000572002');
do $$ begin perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d1'), 'Đổi nhầm, đưa về'); assert pg_temp.sua('d1'), 'TG sửa lại được ở A'; end $$;
reset role;
do $$ begin
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('d1') and nhan_vien_id = pg_temp.v('tg')) = 'chiu_trach_nhiem', 'trả vai cũ';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('d1')::text and bang = 'ban_ghi'
                 and ly_do like 'Khôi phục đổi công ty%Từ chối → Chấp nhận%'), 'M7: lý do khôi phục kèm chứng từ trả lại';
end $$;

-- ── 3. C2: quản trị HST đổi thì gắn hồ sơ sẵn có của B (quản trị xem được mọi công ty) ──
select pg_temp.la('00000000-0000-0000-0000-000000572005');
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Quản trị chuyển đúng công ty'); end $$;
reset role;
do $$ begin assert (pg_temp.bg('d1')).doi_tac_id = '60000000-0000-0000-0000-000000578d02', 'quản trị: gắn khách sẵn có'; end $$;

rollback;
