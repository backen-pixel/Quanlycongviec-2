-- Kiểm 547 + 548: báo Sale khi dự án sắp trễ (≤ ngưỡng nguy_co) / trễ (qua hạn đang chạy, trong 7 ngày) — hạn hoàn thiện ở xưởng khi đang
--   sản xuất, ngày lắp khi đang lắp; mỗi hạn một lần mỗi loại, dời hạn thì báo lại; chỉ phụ trách deal; chỉ service_role gọi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 · 07 QL (quản lý của QĐ ở xưởng)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005470' || x)::uuid, 'u547' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000547a01', 'h-547', 'H547');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000547c01', '30000000-0000-0000-0000-000000547a01', 'ban547', 'Bán 547'),
  ('10000000-0000-0000-0000-000000547c02', '30000000-0000-0000-0000-000000547a01', 'xuong547', 'Xưởng 547'),
  ('10000000-0000-0000-0000-000000547c03', '30000000-0000-0000-0000-000000547a01', 'lapa547', 'Lắp A 547'),
  ('10000000-0000-0000-0000-000000547c04', '30000000-0000-0000-0000-000000547a01', 'lapb547', 'Lắp B 547');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000547c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000547c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000547c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000547c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000547a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005470' || x)::uuid, '30000000-0000-0000-0000-000000547a01', ('00000000-0000-0000-0000-0000005470' || x)::uuid, 'NV 547-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000547001', '10000000-0000-0000-0000-000000547c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000547002', '10000000-0000-0000-0000-000000547c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000547003', '10000000-0000-0000-0000-000000547c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000547004', '10000000-0000-0000-0000-000000547c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000547005', '10000000-0000-0000-0000-000000547c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000547006', '10000000-0000-0000-0000-000000547c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000547007', '10000000-0000-0000-0000-000000547c02', 'nhan_vien', '2024-01-01');
-- QĐ có quản lý ở chính xưởng; ĐP có "quản lý" là QT nhưng QT không làm ở Lắp A → không được leo thang
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000547007' where nhan_vien_id = '20000000-0000-0000-0000-000000547003';
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000547001' where nhan_vien_id = '20000000-0000-0000-0000-000000547004';
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000547a01', '20000000-0000-0000-0000-000000547001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000547c01'), ('xuong', '10000000-0000-0000-0000-000000547c02'),
  ('lapa', '10000000-0000-0000-0000-000000547c03'), ('lapb', '10000000-0000-0000-0000-000000547c04'),
  ('qd', '20000000-0000-0000-0000-000000547003'), ('dp', '20000000-0000-0000-0000-000000547004'), ('dp2', '20000000-0000-0000-0000-000000547005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000547a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000547b01', '30000000-0000-0000-0000-000000547a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 547',
   '20000000-0000-0000-0000-000000547002', '20000000-0000-0000-0000-000000547002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000547b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000547002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;


reset role;
insert into t values ('sale', '20000000-0000-0000-0000-000000547002'), ('ql', '20000000-0000-0000-0000-000000547007'),
  ('qt', '20000000-0000-0000-0000-000000547001');


create function pg_temp.so_tin(p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where ban_ghi_id = pg_temp.v('deal') and noi_dung like p_mau $$;
delete from public.thong_bao where nhan_vien_id in (select v from t);

-- ── 1. Đang sản xuất (chưa có thẻ Lắp đặt — có thẻ Lắp đặt mở thì chặng là lắp, như ds_du_an 284): hạn hoàn thiện còn 10 ngày → chưa báo;
--      còn 2 ngày → "sắp trễ" ──
update public.ban_ghi set da_xoa_luc = now() where id = pg_temp.v('ld');
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(10) where id = pg_temp.v('sx');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án %') = 0, 'còn xa hạn: chưa báo';
end $$;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(2) where id = pg_temp.v('sx');
do $$ begin
  assert public.nhac_du_an_tre() >= 1, 'có tin';
  assert pg_temp.so_tin('Dự án sắp trễ — còn 2 ngày tới hạn hoàn thiện ở xưởng %') = 1, 'báo sắp trễ';
  assert (select nhan_vien_id from public.thong_bao where ban_ghi_id = pg_temp.v('deal') and noi_dung like 'Dự án sắp trễ%') = pg_temp.v('sale'), 'chỉ Sale phụ trách deal';
  assert not (select gap from public.thong_bao where ban_ghi_id = pg_temp.v('deal') and noi_dung like 'Dự án sắp trễ%'), 'sắp trễ: không gấp';
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án sắp trễ%') = 1, 'không gửi trùng';
end $$;

update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(0) where id = pg_temp.v('sx');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án đến hạn hôm nay — hạn hoàn thiện ở xưởng %') = 1, 'hạn hôm nay';
end $$;

-- ── 2. Qua hạn 1 ngày → "quá hạn", gấp; dời hạn (hạn mới) rồi lại trễ → báo lại; trễ quá 7 ngày → không báo ──
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(-1) where id = pg_temp.v('sx');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án quá hạn 1 ngày — hạn hoàn thiện ở xưởng %') = 1, 'báo trễ';
  assert (select gap from public.thong_bao where ban_ghi_id = pg_temp.v('deal') and noi_dung like 'Dự án quá hạn%'), 'trễ: gấp (440)';
end $$;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(-2) where id = pg_temp.v('sx');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án quá hạn%') = 2, 'hạn khác → báo lại';
end $$;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(-9) where id = pg_temp.v('sx');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án quá hạn%') = 2, 'trễ quá 7 ngày: không dội tin cũ';
end $$;

-- ── 2b (548). Sản xuất xong, CHƯA có thẻ Lắp đặt, deal còn mở → hạn = ngày lắp của deal (khớp Tổng quan); deal đã đóng và không còn thẻ nào mở → không báo ──
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('sx');
-- ngày khác các ca trên: khoá chống trùng là (deal, loại, ngày), không theo chặng
update public.ban_ghi set ket_thuc_luc = null, ngay_lap = pg_temp.ngay(3) where id = pg_temp.v('deal');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án sắp trễ — còn 3 ngày tới ngày lắp %') = 1, 'xưởng xong, chưa có đội lắp: báo theo ngày lắp của deal';
end $$;
update public.ban_ghi set ket_thuc_luc = now(), ngay_lap = pg_temp.ngay(1) where id = pg_temp.v('deal');
-- thẻ khác trong chuỗi (lịch hẹn của deal) cũng đóng → không còn gì chạy (Tổng quan: xong)
update public.ban_ghi set ket_thuc_luc = now() where ket_thuc_luc is null and id in (select dich_id from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('deal'));
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án sắp trễ — còn 1 ngày%') = 0, 'deal đã đóng, không còn thẻ mở: dự án xong, không báo';
end $$;

-- ── 3. Sản xuất xong, đang lắp: hạn = ngày lắp của thẻ Lắp đặt ──
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('sx');
update public.ban_ghi set ngay_lap = pg_temp.ngay(1), da_xoa_luc = null where id = pg_temp.v('ld');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án sắp trễ — còn 1 ngày tới ngày lắp %') = 1, 'đang lắp: theo ngày lắp';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id in (pg_temp.v('qd'), pg_temp.v('dp')) and noi_dung like 'Dự án %'), 'xưởng / đội lắp không nhận';
end $$;

-- ── 4. Lắp xong → hết chặng có hạn, không báo; deal đã xoá cũng không ──
update public.ban_ghi set ket_thuc_luc = now(), ngay_lap = pg_temp.ngay(-1) where id = pg_temp.v('ld');
do $$ begin
  perform public.nhac_du_an_tre();
  assert pg_temp.so_tin('Dự án quá hạn%ngày lắp%') = 0, 'dự án xong: không báo';
end $$;

-- ── 5. Chỉ thợ chạy nền gọi được ──
select pg_temp.la('00000000-0000-0000-0000-000000547002');
do $$ begin
  assert pg_temp.loi('select public.nhac_du_an_tre()') like 'permission denied%', 'người dùng không gọi được';
end $$;
reset role;

rollback;
