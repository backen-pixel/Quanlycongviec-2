-- Kiểm 529 (soát Lắp đặt, K-1): gói realtime "thong_bao" (kênh nv:<người nhận>) mang đúng nội dung đã lưu ở bảng — SĐT đã che thì gói cũng che.
--   CHÉO CÔNG TY: quản đốc xưởng, điều phối công ty lắp không nhận SĐT qua realtime; Sale (xem được deal) vẫn nhận đủ.
--   gui_thong_bao giữ hành vi: người nhận null thì bỏ qua, cắt 500 ký tự, tin không gắn thẻ giữ nguyên. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (điều phối, công ty lắp) · 05 ĐỘI (đội lắp) · 06 NGOÀI (nhân viên công ty bán, không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005290' || x)::uuid, 'u529' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000529a01', 'h-529', 'H529');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000529c01', '30000000-0000-0000-0000-000000529a01', 'ban529', 'Bán 529'),
  ('10000000-0000-0000-0000-000000529c02', '30000000-0000-0000-0000-000000529a01', 'xuong529', 'Xưởng 529'),
  ('10000000-0000-0000-0000-000000529c03', '30000000-0000-0000-0000-000000529a01', 'lap529', 'Lắp đặt 529');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000529c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000529c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000529c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000529a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005290' || x)::uuid, '30000000-0000-0000-0000-000000529a01', ('00000000-0000-0000-0000-0000005290' || x)::uuid, 'NV 529-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000529001', '10000000-0000-0000-0000-000000529c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000529002', '10000000-0000-0000-0000-000000529c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000529003', '10000000-0000-0000-0000-000000529c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000529004', '10000000-0000-0000-0000-000000529c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000529005', '10000000-0000-0000-0000-000000529c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000529006', '10000000-0000-0000-0000-000000529c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000529a01', '20000000-0000-0000-0000-000000529001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000529c01'), ('xuong', '10000000-0000-0000-0000-000000529c02'), ('lap', '10000000-0000-0000-0000-000000529c03'),
  ('qd', '20000000-0000-0000-0000-000000529003'), ('dp', '20000000-0000-0000-0000-000000529004'), ('doi', '20000000-0000-0000-0000-000000529005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000529a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_xong', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thang' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi) values
  ('40000000-0000-0000-0000-000000529d01', '30000000-0000-0000-0000-000000529a01', pg_temp.v('ban'), 'khach', 'Nguyễn Thị Lan', '0903298298', '12 Lê Lợi');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000529b01', '30000000-0000-0000-0000-000000529a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1,
   'Nguyễn Thị Lan — 0903298298', '20000000-0000-0000-0000-000000529002', '20000000-0000-0000-0000-000000529002', '40000000-0000-0000-0000-000000529d01', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000529b01');

-- ── bàn giao SX (xưởng công ty khác) rồi Lắp đặt (công ty lắp khác) ──
select pg_temp.la('00000000-0000-0000-0000-000000529002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000529003');
do $$ begin
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');
insert into t values ('sale', '20000000-0000-0000-0000-000000529002');
set constraints all immediate;   -- chạy trigger 187 (hoãn tới commit)
set constraints all deferred;

-- ── deal sang huỷ (298: báo phụ trách thẻ SX + Lắp đặt) ──
update public.ban_ghi set buoc_id = pg_temp.v('d_huy') where id = pg_temp.v('deal');
-- gói realtime gửi tới người k, nối thành một chuỗi
create function pg_temp.goi(k text) returns text language sql as $$
  select coalesce(string_agg(payload ->> 'noi_dung', ' ¦ ' order by inserted_at), '') from realtime.messages
  where event = 'thong_bao' and topic = 'nv:' || pg_temp.v(k) $$;
do $$ begin
  assert pg_temp.goi('qd') like '%Lệnh sản xuất mới%Nguyễn Thị Lan%' and pg_temp.goi('qd') like '%Deal gốc%Nguyễn Thị Lan%',
    'quản đốc nhận gói realtime: ' || pg_temp.goi('qd');
  assert pg_temp.goi('qd') not like '%0903298298%', 'R1 gói realtime của quản đốc xưởng (công ty khác) không có SĐT: ' || pg_temp.goi('qd');
  assert pg_temp.goi('dp') like '%Deal gốc%' and pg_temp.goi('dp') not like '%0903298298%', 'R2 gói của điều phối công ty lắp: ' || pg_temp.goi('dp');
  assert pg_temp.goi('sale') like '%Nguyễn Thị Lan — 0903298298%', 'Sale (xem được deal) nhận đủ: ' || pg_temp.goi('sale');
  assert not exists (select 1 from realtime.messages r where r.event = 'thong_bao'
                     and (r.payload ->> 'noi_dung') is distinct from (select noi_dung from public.thong_bao where id = (r.payload ->> 'id')::uuid)),
    'R3 mọi gói realtime = nội dung đã lưu';
end $$;

-- ── hành vi gui_thong_bao giữ nguyên ──
do $$ declare v int := (select count(*) from public.thong_bao); begin
  perform public.gui_thong_bao('30000000-0000-0000-0000-000000529a01', null, 'Không ai nhận', null);
  assert (select count(*) from public.thong_bao) = v, 'người nhận null: bỏ qua';
  perform public.gui_thong_bao('30000000-0000-0000-0000-000000529a01', pg_temp.v('qd'), 'Gọi kỹ thuật 0909111222 ' || repeat('x', 600), null);
  assert (select length(noi_dung) from public.thong_bao where nhan_vien_id = pg_temp.v('qd') and ban_ghi_id is null) = 500, 'cắt 500 ký tự';
  assert pg_temp.goi('qd') like '%Gọi kỹ thuật 0909111222 xxx%', 'tin không gắn thẻ giữ nguyên (cả gói realtime)';
end $$;

rollback;
