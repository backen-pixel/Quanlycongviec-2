-- Kiểm 410: PM được báo thẻ SX / LĐ sắp hạn (4.2), chưa tiếp nhận sau N giờ (4.5, cả phụ trách thẻ), tóm tắt sáng (4.6);
--   quá hạn N ngày thì báo quản lý cùng công ty chủ thẻ, không báo quản lý công ty khác (4.4); không gửi trùng; ngưỡng chỉ quản trị HST đặt. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 · 07 QL (quản lý của QĐ ở xưởng)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004100' || x)::uuid, 'u410' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000410a01', 'h-410', 'H410');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000410c01', '30000000-0000-0000-0000-000000410a01', 'ban410', 'Bán 410'),
  ('10000000-0000-0000-0000-000000410c02', '30000000-0000-0000-0000-000000410a01', 'xuong410', 'Xưởng 410'),
  ('10000000-0000-0000-0000-000000410c03', '30000000-0000-0000-0000-000000410a01', 'lapa410', 'Lắp A 410'),
  ('10000000-0000-0000-0000-000000410c04', '30000000-0000-0000-0000-000000410a01', 'lapb410', 'Lắp B 410');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000410c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000410c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000410c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000410c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000410a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004100' || x)::uuid, '30000000-0000-0000-0000-000000410a01', ('00000000-0000-0000-0000-0000004100' || x)::uuid, 'NV 410-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000410001', '10000000-0000-0000-0000-000000410c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000410002', '10000000-0000-0000-0000-000000410c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000410003', '10000000-0000-0000-0000-000000410c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000410004', '10000000-0000-0000-0000-000000410c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000410005', '10000000-0000-0000-0000-000000410c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000410006', '10000000-0000-0000-0000-000000410c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000410007', '10000000-0000-0000-0000-000000410c02', 'nhan_vien', '2024-01-01');
-- QĐ có quản lý ở chính xưởng; ĐP có "quản lý" là QT nhưng QT không làm ở Lắp A → không được leo thang
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000410007' where nhan_vien_id = '20000000-0000-0000-0000-000000410003';
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000410001' where nhan_vien_id = '20000000-0000-0000-0000-000000410004';
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000410a01', '20000000-0000-0000-0000-000000410001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000410c01'), ('xuong', '10000000-0000-0000-0000-000000410c02'),
  ('lapa', '10000000-0000-0000-0000-000000410c03'), ('lapb', '10000000-0000-0000-0000-000000410c04'),
  ('qd', '20000000-0000-0000-0000-000000410003'), ('dp', '20000000-0000-0000-0000-000000410004'), ('dp2', '20000000-0000-0000-0000-000000410005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000410a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000410b01', '30000000-0000-0000-0000-000000410a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 410',
   '20000000-0000-0000-0000-000000410002', '20000000-0000-0000-0000-000000410002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000410b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000410002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;


reset role;
insert into t values ('sale', '20000000-0000-0000-0000-000000410002'), ('ql', '20000000-0000-0000-0000-000000410007'),
  ('qt', '20000000-0000-0000-0000-000000410001');

-- ── 1. Ngưỡng: chỉ quản trị HST đặt, kiểm khoảng ──
select pg_temp.la('00000000-0000-0000-0000-000000410002');
do $$ begin
  assert pg_temp.loi(format('select public.dat_nguong_nhac(%L, 3, 12)', pg_temp.v('san_xuat'))) is not null, 'Sale không đặt được ngưỡng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000410001');
do $$ begin
  assert pg_temp.loi(format('select public.dat_nguong_nhac(%L, 0, 12)', pg_temp.v('san_xuat'))) = 'Số ngày báo quản lý từ 1 đến 60', 'ngày sai';
  assert pg_temp.loi(format('select public.dat_nguong_nhac(%L, 2, 721)', pg_temp.v('san_xuat'))) = 'Số giờ chờ tiếp nhận từ 1 đến 720', 'giờ sai';
  perform public.dat_nguong_nhac(pg_temp.v('ldvc'), 2, 48);
end $$;
reset role;
do $$ begin
  assert (select tiep_nhan_gio from public.module where id = pg_temp.v('ldvc')) = 48, 'đã lưu ngưỡng';
  assert (select (leo_thang_ngay, tiep_nhan_gio) = (2, 24) from public.module where id = pg_temp.v('san_xuat')), 'mặc định 2 ngày, 24 giờ';
end $$;

-- ── 2. Một lượt nhắc: SX quá hạn 3 ngày, bàn giao 25 giờ trước chưa tiếp nhận; LĐ hạn ngày mai, bàn giao 25 giờ trước (ngưỡng LĐ 48 giờ) ──
update public.ban_ghi set han_chot = pg_temp.ngay(-3), tao_luc = now() - interval '25 hours' where id = pg_temp.v('sx');
update public.ban_ghi set han_chot = pg_temp.ngay(1), tao_luc = now() - interval '25 hours' where id = pg_temp.v('ld');
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han) values (pg_temp.v('sx'), 'Cắt ván', pg_temp.v('qd'), pg_temp.ngay(-2));
delete from public.thong_bao where nhan_vien_id in (select v from t);
select public.nhac_han_crm();
select public.nhac_han_crm();   -- lượt hai không gửi trùng
do $$ begin
  -- 4.2
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Dự án [CRM — Kinh doanh #1] Tủ bếp 410: thẻ % đến hạn ngày mai — %') = 1, 'PM được báo thẻ LĐ sắp hạn, mở deal, một lần';
  -- 4.5
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id = pg_temp.v('sx')
          and noi_dung like 'Thẻ chờ tiếp nhận từ %') = 1, 'xưởng được nhắc tiếp nhận, một lần';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id = pg_temp.v('deal')
          and noi_dung like 'Dự án [CRM — Kinh doanh #1] Tủ bếp 410: thẻ Sản xuất chưa được tiếp nhận sau 24 giờ — %') = 1, 'PM được báo xưởng chưa tiếp nhận';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id in (pg_temp.v('dp'), pg_temp.v('sale'))
          and (noi_dung like 'Thẻ chờ tiếp nhận%' or noi_dung like '%Lắp đặt chưa được tiếp nhận%')), 'LĐ chưa tới ngưỡng 48 giờ thì chưa nhắc';
  -- 4.4
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and ban_ghi_id = pg_temp.v('sx')
          and noi_dung like 'Báo quản lý: thẻ của NV 410-03 quá hạn 3 ngày (hạn %): [Sản xuất #1] Tủ bếp 410') = 1, 'quản lý cùng xưởng được báo thẻ quá hạn';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and ban_ghi_id = pg_temp.v('sx')
          and noi_dung like 'Báo quản lý: việc của NV 410-03 quá hạn 2 ngày (hạn %): Cắt ván — %') = 1, 'quản lý được báo việc quá hạn';
  -- 4.6: chỉ từ 7:00 giờ VN
  if (now() at time zone 'Asia/Ho_Chi_Minh')::time >= time '07:00' then
    assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and ban_ghi_id is null
            and noi_dung = 'Tóm tắt sáng ' || to_char(pg_temp.ngay(0), 'DD/MM/YYYY')
                           || ' — các dự án của bạn: 1 thẻ quá hạn, 1 thẻ sắp hạn, 2 thẻ chờ tiếp nhận') = 1, 'PM nhận một tin tóm tắt';
  else
    assert not exists (select 1 from public.thong_bao where noi_dung like 'Tóm tắt sáng%'), 'trước 7:00 chưa tóm tắt';
  end if;
  assert not exists (select 1 from public.thong_bao where nhan_vien_id in (pg_temp.v('qd'), pg_temp.v('dp'), pg_temp.v('ql'))
          and noi_dung like 'Tóm tắt sáng%'), 'chỉ PM nhận tóm tắt';
end $$;

-- ── 3. LĐ quá hạn 3 ngày: "quản lý" của ĐP không làm ở Lắp A → không leo thang; đã tiếp nhận thì thôi nhắc ──
update public.ban_ghi set han_chot = pg_temp.ngay(-3) where id = pg_temp.v('ld');
update public.ban_ghi set tao_luc = now() - interval '3 days', tiep_nhan_luc = now() where id = pg_temp.v('sx');
delete from public.thong_bao where nhan_vien_id in (select v from t);
select public.nhac_han_crm();
do $$ begin
  assert not exists (select 1 from public.thong_bao where noi_dung like 'Báo quản lý%Lắp đặt%' or nhan_vien_id = pg_temp.v('qt')),
    'không báo quản lý ở công ty khác công ty chủ thẻ';
  assert not exists (select 1 from public.thong_bao where noi_dung like '%tiếp nhận%' and ban_ghi_id in (pg_temp.v('sx'), pg_temp.v('deal'))
          and noi_dung like '%Sản xuất%'), 'đã tiếp nhận thì không nhắc nữa';
end $$;

rollback;
