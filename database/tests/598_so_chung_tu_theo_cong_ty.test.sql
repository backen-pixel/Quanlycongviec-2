-- Kiểm 598 (soát bù PR #29, mục A.2): thẻ đổi công ty xong, công ty nhận lập báo giá thì lấy số theo dãy của CÔNG TY NHẬN (không mượn số
--   báo giá của công ty cũ, không vướng khoá unique (cong_ty_id, loai, so, phien_ban)); khôi phục về công ty cũ rồi lập lại thì nối đúng dãy
--   công ty cũ. Lập đơn từ chứng từ gốc của công ty khác bị chặn. CHÉO CÔNG TY: người công ty C, người đã rời B, người đổi (Theo dõi chéo)
--   không lập được báo giá trên thẻ ở B. Trước 598 (--max 597): mục 2, 3, 4, 5 lỗi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (A, phụ trách deal) · 02 QL A (quản trị A) · 03 QL B (quản trị B) · 04 QT C (quản trị C) · 05 CŨ B (quản trị B, đã rời hôm qua)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005980' || x)::uuid, 'u598' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000598a01', 'h-598', 'H598');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000598c01', '30000000-0000-0000-0000-000000598a01', 'a598', 'Công ty A 598'),
  ('10000000-0000-0000-0000-000000598c02', '30000000-0000-0000-0000-000000598a01', 'b598', 'Công ty B 598'),
  ('10000000-0000-0000-0000-000000598c03', '30000000-0000-0000-0000-000000598a01', 'c598', 'Công ty C 598');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k join public.cong_ty c on c.he_sinh_thai_id = k.he_sinh_thai_id
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000598a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005980' || x)::uuid, '30000000-0000-0000-0000-000000598a01', ('00000000-0000-0000-0000-0000005980' || x)::uuid, 'NV 598-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000598001', '10000000-0000-0000-0000-000000598c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000598002', '10000000-0000-0000-0000-000000598c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000598003', '10000000-0000-0000-0000-000000598c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000598004', '10000000-0000-0000-0000-000000598c03', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000598005', '10000000-0000-0000-0000-000000598c02', 'quan_tri', '2024-01-01', current_date - 1);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.so(p_id uuid) returns text language sql security definer as $$
  select (select ma from public.cong_ty where id = c.cong_ty_id) || ':' || c.so || '.' || c.phien_ban from public.chung_tu c where c.id = p_id $$;
grant execute on function pg_temp.so(uuid) to authenticated;
create function pg_temp.so_the(k_the text, k_ct text) returns text language sql security definer as $$
  select string_agg(pg_temp.so(c.id), ',' order by c.so, c.phien_ban) from public.chung_tu c
  where c.ban_ghi_id = pg_temp.v(k_the) and c.cong_ty_id = pg_temp.v(k_ct) and c.loai = 'bao_gia' $$;
grant execute on function pg_temp.so_the(text, text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000598a01'), ('a', '10000000-0000-0000-0000-000000598c01'),
  ('b', '10000000-0000-0000-0000-000000598c02'), ('c', '10000000-0000-0000-0000-000000598c03');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select 'd_mo', id from public.module_buoc where pipeline_id = (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
do $$ begin assert pg_temp.v('crm') is not null and pg_temp.v('d_mo') is not null
  and exists (select 1 from public.cong_ty_module where cong_ty_id = pg_temp.v('b') and module_id = pg_temp.v('crm')), 'fixture: B dùng CRM'; end $$;

-- d1 (A, BG-00047 v1 Đã gửi của A) · d3 (A, BG-00012 v1 của A) · x (B, BG-00012 v1 + v2 của B: dãy B đang ở 12)
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000598b01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 41, 'Deal 598 nhầm', '20000000-0000-0000-0000-000000598001', '20000000-0000-0000-0000-000000598001'),
  ('50000000-0000-0000-0000-000000598b03', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 43, 'Deal 598 nhầm 2', '20000000-0000-0000-0000-000000598001', '20000000-0000-0000-0000-000000598001'),
  ('50000000-0000-0000-0000-000000598b09', pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('crm'), pg_temp.v('d_mo'), 9, 'Deal X của B', null, '20000000-0000-0000-0000-000000598003');
insert into t values ('d1', '50000000-0000-0000-0000-000000598b01'), ('d3', '50000000-0000-0000-0000-000000598b03'), ('x', '50000000-0000-0000-0000-000000598b09');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia) values
  (pg_temp.v('d1'), 1, 'Tủ bếp', 'md', 3, 4500000), (pg_temp.v('d3'), 1, 'Đá', 'md', 2, 2000000), (pg_temp.v('x'), 1, 'Tủ áo', 'cái', 1, 9000000);
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, phien_ban, trang_thai, han) values
  ('70000000-0000-0000-0000-000000598e01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'bao_gia', 47, 1, 'da_gui', current_date + 30),
  ('70000000-0000-0000-0000-000000598e03', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d3'), 'bao_gia', 12, 1, 'da_gui', current_date + 30),
  ('70000000-0000-0000-0000-000000598e91', pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('x'), 'bao_gia', 12, 1, 'tu_choi', null),
  ('70000000-0000-0000-0000-000000598e92', pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('x'), 'bao_gia', 12, 2, 'da_gui', current_date + 30);
insert into t values ('bg47a', '70000000-0000-0000-0000-000000598e01');
insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue, gia_von) values
  (pg_temp.v('bg47a'), 1, 'Tủ bếp', 'md', 3, 4500000, 0, 0, 3000000);

-- ── 1. Sale đổi d1, d3 sang B (chứng từ A → Từ chối, ở lại A) ──
select pg_temp.la('00000000-0000-0000-0000-000000598001');
do $$ begin
  perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Tạo nhầm công ty');
  perform public.doi_cong_ty_crm(pg_temp.v('d3'), pg_temp.v('b'), null, 'Tạo nhầm công ty');
end $$;

-- ── 2. QL B lập báo giá cho d1: số theo dãy B (BG-00013 v1), không mượn BG-00047 v2 của A; lập lần nữa: BG-00013 v2 ──
select pg_temp.la('00000000-0000-0000-0000-000000598003');
do $$ declare v1 uuid; v2 uuid; begin
  v1 := public.tao_bao_gia(pg_temp.v('d1'), null, null, null, 0, 'tien');
  assert pg_temp.so(v1) = 'b598:13.1', 'B lập báo giá d1 theo dãy B, được ' || coalesce(pg_temp.so(v1), 'null');
  v2 := public.tao_bao_gia(pg_temp.v('d1'), null, null, null, 0, 'tien');
  assert pg_temp.so(v2) = 'b598:13.2', 'phiên bản 2 nối dãy B, được ' || coalesce(pg_temp.so(v2), 'null');
end $$;

-- ── 3. d3 mang BG-00012 của A, B đã có BG-00012 v1 + v2 ở thẻ X: không vướng khoá unique, lấy BG-00014 v1; X vẫn lập v3 ──
do $$ declare e text; begin
  e := pg_temp.loi(format('select public.tao_bao_gia(%L, null, null, null, 0, %L)', pg_temp.v('d3'), 'tien'));
  assert e is null, 'B lập báo giá d3 không lỗi khoá: ' || coalesce(e, '');
  assert pg_temp.so_the('d3', 'b') = 'b598:14.1', 'd3 lấy số kế tiếp của B, được ' || coalesce(pg_temp.so_the('d3', 'b'), 'null');
  assert pg_temp.so(public.tao_bao_gia(pg_temp.v('x'), null, null, null, 0, 'tien')) = 'b598:12.3', 'X nối phiên bản của mình';
end $$;

-- ── 4. Chứng từ gốc của công ty khác: B không lập đơn từ BG-00047 của A (kể cả khi bị đưa về Đã gửi) ──
reset role;
update public.chung_tu set trang_thai = 'da_gui' where id = pg_temp.v('bg47a');
select pg_temp.la('00000000-0000-0000-0000-000000598003');
do $$ declare e text; begin
  e := pg_temp.loi(format('select public.chuyen_chung_tu(%L)', pg_temp.v('bg47a')));
  assert e is not null, 'B không lập đơn từ báo giá của A';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.chung_tu where goc_id = pg_temp.v('bg47a')), 'không có đơn nào lấy gốc là báo giá của A';
end $$;
update public.chung_tu set trang_thai = 'tu_choi' where id = pg_temp.v('bg47a');

-- ── CHÉO CÔNG TY: quản trị công ty C, người đã rời B, Sale (Theo dõi chéo) không lập báo giá cho thẻ đang ở B ──
select pg_temp.la('00000000-0000-0000-0000-000000598004');
do $$ begin assert pg_temp.loi(format('select public.tao_bao_gia(%L)', pg_temp.v('d1'))) like 'Cần quyền%', 'công ty C không lập'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000598005');
do $$ begin assert pg_temp.loi(format('select public.tao_bao_gia(%L)', pg_temp.v('d1'))) like 'Cần quyền%', 'người đã rời B không lập'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000598001');
do $$ begin assert pg_temp.loi(format('select public.tao_bao_gia(%L)', pg_temp.v('d1'))) like 'Cần quyền%', 'Sale (Theo dõi chéo) không lập ở B'; end $$;

-- ── 5. B huỷ báo giá, Sale khôi phục d1 về A; QL A lập lại: BG-00047 v2 (dãy A), không lấy số 13 / số 5 của B ──
reset role;
insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, phien_ban, trang_thai) values
  (pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('d1'), 'bao_gia', 5, 1, 'tu_choi');   -- số nhỏ hơn 47: bản cũ chọn số nhỏ nhất của thẻ
update public.chung_tu set trang_thai = 'tu_choi' where ban_ghi_id = pg_temp.v('d1') and cong_ty_id = pg_temp.v('b');
select pg_temp.la('00000000-0000-0000-0000-000000598001');
do $$ begin perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d1'), 'Đổi nhầm, đưa về'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000598002');
do $$ declare v uuid; begin
  v := public.tao_bao_gia(pg_temp.v('d1'), null, null, null, 0, 'tien');
  assert pg_temp.so(v) = 'a598:47.2', 'A lập lại theo dãy A, được ' || coalesce(pg_temp.so(v), 'null');
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.chung_tu where ban_ghi_id = pg_temp.v('d1') and cong_ty_id = pg_temp.v('b') and trang_thai <> 'tu_choi'),
    'báo giá B ở lại B (Từ chối)';
  assert (select count(*) from public.chung_tu where ban_ghi_id = pg_temp.v('d1') and cong_ty_id = pg_temp.v('a') and so = 47) = 2
     and not exists (select 1 from public.chung_tu where ban_ghi_id = pg_temp.v('d1') and cong_ty_id = pg_temp.v('a') and so <> 47),
    'thẻ ở A chỉ mang số BG-00047 của A';
end $$;

rollback;
