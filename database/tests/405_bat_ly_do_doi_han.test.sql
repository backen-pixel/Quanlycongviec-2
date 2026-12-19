-- Kiểm 405: thẻ CRM / Sản xuất đã có hạn — dời muộn hoặc bỏ hạn bắt lý do (≥ 3 ký tự) + bên gây trễ, kéo sớm bắt lý do; đặt hạn lần đầu và
--   đổi giờ không hỏi; nhật ký ghi Gia hạn / Kéo sớm hạn / Bỏ hạn kèm bên. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004050' || x)::uuid, 'u405' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000405a01', 'h-405', 'H405');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000405c01', '30000000-0000-0000-0000-000000405a01', 'ban405', 'Bán 405'),
  ('10000000-0000-0000-0000-000000405c02', '30000000-0000-0000-0000-000000405a01', 'xuong405', 'Xưởng 405'),
  ('10000000-0000-0000-0000-000000405c03', '30000000-0000-0000-0000-000000405a01', 'lapa405', 'Lắp A 405'),
  ('10000000-0000-0000-0000-000000405c04', '30000000-0000-0000-0000-000000405a01', 'lapb405', 'Lắp B 405');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000405c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000405c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000405c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000405c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000405a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004050' || x)::uuid, '30000000-0000-0000-0000-000000405a01', ('00000000-0000-0000-0000-0000004050' || x)::uuid, 'NV 405-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000405001', '10000000-0000-0000-0000-000000405c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000405002', '10000000-0000-0000-0000-000000405c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000405003', '10000000-0000-0000-0000-000000405c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000405004', '10000000-0000-0000-0000-000000405c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000405005', '10000000-0000-0000-0000-000000405c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000405006', '10000000-0000-0000-0000-000000405c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000405a01', '20000000-0000-0000-0000-000000405001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000405c01'), ('xuong', '10000000-0000-0000-0000-000000405c02'),
  ('lapa', '10000000-0000-0000-0000-000000405c03'), ('lapb', '10000000-0000-0000-0000-000000405c04'),
  ('qd', '20000000-0000-0000-0000-000000405003'), ('dp', '20000000-0000-0000-0000-000000405004'), ('dp2', '20000000-0000-0000-0000-000000405005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000405a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000405b01', '30000000-0000-0000-0000-000000405a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 405',
   '20000000-0000-0000-0000-000000405002', '20000000-0000-0000-0000-000000405002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000405b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000405002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

-- ── Deal: dời / kéo sớm / bỏ hạn ──
reset role;
update public.ban_ghi set ket_thuc_luc = null, han_chot = pg_temp.ngay(5) where id = pg_temp.v('deal');
select pg_temp.la('00000000-0000-0000-0000-000000405002');
do $$ begin
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(8))))
    = 'Đổi hạn đã đặt cần ghi lý do (từ 3 ký tự)', 'dời hạn không lý do bị chặn';
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(8), 'ly_do', 'ab', 'ben_tre', 'khach')))
    = 'Đổi hạn đã đặt cần ghi lý do (từ 3 ký tự)', 'lý do quá ngắn';
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(8), 'ly_do', 'Khách đổi mẫu')))
    = 'Gia hạn cần chọn bên gây trễ', 'gia hạn thiếu bên gây trễ';
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(8), 'ly_do', 'Khách đổi mẫu', 'ben_tre', 'khach'));
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(6), 'ly_do', 'Xưởng làm nhanh'));   -- kéo sớm: không cần bên
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('han_gio', '16:00'));   -- chỉ đổi giờ: không hỏi
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('deal'), '{"han_chot": null, "ly_do": "Khách tạm dừng"}'))
    = 'Gia hạn cần chọn bên gây trễ', 'bỏ hạn thiếu bên';
  perform public.sua_ban_ghi(pg_temp.v('deal'), '{"han_chot": null, "ly_do": "Khách tạm dừng", "ben_tre": "khach"}');
  perform public.sua_ban_ghi(pg_temp.v('deal'), jsonb_build_object('han_chot', pg_temp.ngay(9)));   -- đặt hạn lần đầu: không hỏi
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).han_chot = pg_temp.ngay(9), 'hạn cuối';
  assert (select array_agg(ly_do order by luc) from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('deal')::text and ly_do is not null)
    = array['Gia hạn (khách): Khách đổi mẫu', 'Kéo sớm hạn: Xưởng làm nhanh', 'Bỏ hạn (khách): Khách tạm dừng'], 'nhật ký ghi đúng loại đổi hạn';
end $$;

-- ── Thẻ Sản xuất: quản đốc dời hạn cũng phải có lý do ──
update public.ban_ghi set han_chot = pg_temp.ngay(10) where id = pg_temp.v('sx');
select pg_temp.la('00000000-0000-0000-0000-000000405003');
do $$ begin
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('sx'), jsonb_build_object('han_chot', pg_temp.ngay(12))))
    = 'Đổi hạn đã đặt cần ghi lý do (từ 3 ký tự)', 'thẻ SX dời hạn không lý do bị chặn';
  perform public.sua_ban_ghi(pg_temp.v('sx'), jsonb_build_object('han_chot', pg_temp.ngay(12), 'ly_do', 'Chờ nhôm về', 'ben_tre', 'ben_thu_ba'));
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('sx')::text and ly_do = 'Gia hạn (bên thứ ba): Chờ nhôm về'), 'nhật ký SX';
end $$;

rollback;
