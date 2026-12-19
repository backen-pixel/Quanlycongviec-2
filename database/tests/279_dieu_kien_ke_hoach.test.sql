-- Kiểm 279: điều kiện kế hoạch SX & VC/LĐ — chỉ bàn giao khi deal đã chốt; ngày lắp không quá khứ, lấy hàng không sau ngày lắp;
--   giờ + số ngày lắp đi theo deal → SX → LĐ; lịch hẹn Sự kiện tự tạo / dời; Lắp đặt tạm không chuyển cột khi xưởng chưa bàn giao. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (bán) · 02 QĐ (xưởng) · 03 ĐP (lắp đặt)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002790' || x)::uuid, 'u279' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000279a01', 'h-279', 'H279');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000279c01', '30000000-0000-0000-0000-000000279a01', 'ban279', 'Bán 279'),
  ('10000000-0000-0000-0000-000000279c02', '30000000-0000-0000-0000-000000279a01', 'xuong279', 'Xưởng 279'),
  ('10000000-0000-0000-0000-000000279c03', '30000000-0000-0000-0000-000000279a01', 'lap279', 'Lắp đặt 279');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000279c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000279c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000279c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000279a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002790' || x)::uuid, '30000000-0000-0000-0000-000000279a01', ('00000000-0000-0000-0000-0000002790' || x)::uuid, 'NV 279-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000279001', '10000000-0000-0000-0000-000000279c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000279002', '10000000-0000-0000-0000-000000279c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000279003', '10000000-0000-0000-0000-000000279c03', 'dieu_phoi_vc', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
-- lịch hẹn Sự kiện nối từ deal theo tiền tố
create function pg_temp.hen(p text) returns public.ban_ghi language sql security definer as $$
  select e.* from public.ban_ghi_lien_ket lk join public.ban_ghi e on e.id = lk.dich_id where lk.nguon_id = pg_temp.v('deal') and lk.canh_id like 'tay:su_kien:%' and e.tieu_de like p || '%' limit 1 $$;
grant execute on function pg_temp.hen(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000279c01'), ('xuong', '10000000-0000-0000-0000-000000279c02'), ('lap', '10000000-0000-0000-0000-000000279c03'),
  ('sale', '20000000-0000-0000-0000-000000279001'), ('qd', '20000000-0000-0000-0000-000000279002'), ('dp', '20000000-0000-0000-0000-000000279003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000279a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_2', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('lap') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lap'), pg_temp.v('dp'), 1);
update public.module_buoc set tao_ldvc = true where id = pg_temp.v('sx_xong');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000279b01', '30000000-0000-0000-0000-000000279a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Bếp anh Tú',
   pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal', '50000000-0000-0000-0000-000000279b01');
create function pg_temp.ngay(n int) returns text language sql as $$ select to_char((now() at time zone 'Asia/Ho_Chi_Minh')::date + n, 'YYYY-MM-DD') $$;

-- ── 3. deal chưa chốt (cột đầu, pipeline chưa có cờ) → không bàn giao ──
select pg_temp.la('00000000-0000-0000-0000-000000279001');
do $$ declare v jsonb; begin
  v := public.ds_cong_ty_xuong(pg_temp.v('deal'));
  assert not (v ->> 'da_chot')::boolean and not (public.hanh_trinh_ban_ghi(pg_temp.v('deal')) ->> 'tao_sx')::boolean, 'chưa chốt: ' || v::text;
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')))) like 'Deal chưa chốt%', 'chặn bàn giao khi chưa chốt';
end $$;
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('d_thang'), ket_thuc_luc = now() where id = pg_temp.v('deal');   -- deal chốt (cột thắng)

-- ── 2 + 5 + 4: ngày lắp quá khứ bị chặn; bàn giao kèm giờ + 2 ngày lắp; lịch hẹn "Lắp đặt" tự tạo ──
select pg_temp.la('00000000-0000-0000-0000-000000279001');
do $$ begin
  assert (public.ds_cong_ty_xuong(pg_temp.v('deal')) ->> 'da_chot')::boolean, 'đã chốt';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(-1), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')))) like 'Ngày lắp % đã qua%', 'ngày lắp quá khứ';
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'gio_lap', '14:00', 'so_ngay_lap', 2, 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('deal')).gio_lap = '14:00' and (pg_temp.bg('deal')).so_ngay_lap = 2, 'deal giữ giờ + số ngày lắp';
  assert (pg_temp.bg('sx')).gio_lap = '14:00' and (pg_temp.bg('sx')).so_ngay_lap = 2, 'thẻ SX nhận theo';
  assert (pg_temp.hen('Lắp đặt — ')).han_chot = pg_temp.ngay(20)::date and (pg_temp.hen('Lắp đặt — ')).han_gio = '14:00'
     and (pg_temp.hen('Lắp đặt — ')).tieu_de = 'Lắp đặt — Bếp anh Tú (2 ngày)', 'lịch hẹn lắp đặt: ' || coalesce((pg_temp.hen('Lắp đặt — ')).tieu_de, 'không có');
end $$;

-- ── 2 + 4: kế hoạch lắp đặt — lấy hàng quá khứ / sau ngày lắp bị chặn; hợp lệ thì thẻ LĐ nhận giờ + số ngày, lịch hẹn "Lấy hàng" ──
select pg_temp.la('00000000-0000-0000-0000-000000279001');
do $$ begin
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(-2))))
    like 'Ngày lấy hàng % đã qua%', 'lấy hàng quá khứ';
  assert pg_temp.loi(format('select public.ke_hoach_ldvc(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(21))))
    like 'Ngày lấy hàng % sau ngày lắp%', 'lấy hàng sau ngày lắp';
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(18))));
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).gio_lap = '14:00' and (pg_temp.bg('ld')).so_ngay_lap = 2, 'thẻ LĐ nhận giờ + số ngày';
  assert (pg_temp.hen('Lấy hàng — ')).han_chot = pg_temp.ngay(18)::date, 'lịch hẹn lấy hàng';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('deal') and nhan_vien_id = pg_temp.v('dp')), 'người lắp công ty khác không vào deal';
end $$;

-- ── 1: Lắp đặt tạm — ĐP không chuyển cột khi xưởng chưa bàn giao; huỷ không bị khoá; xưởng tới cột Bàn giao Lắp đặt thì chuyển được ──
select pg_temp.la('00000000-0000-0000-0000-000000279003');
do $$ begin
  assert (public.thong_tin_lenh(pg_temp.v('ld')) ->> 'cho_xuong')::boolean, 'thẻ LĐ đang chờ xưởng';
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L, null)', pg_temp.v('ld'), pg_temp.v('ld_2'))) like 'Lắp đặt tạm — xưởng chưa bàn giao%', 'khoá lắp đặt tạm';
  -- 573 (vòng 12 L3): câu chặn nêu đúng tên cột có cờ bàn giao Lắp đặt của Sản xuất, không còn chữ cố định "Bàn giao Lắp đặt"
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L, null)', pg_temp.v('ld'), pg_temp.v('ld_2')))
    like format('%%Chờ xưởng chuyển thẻ tới cột "%s"%%', (select ten from public.module_buoc where pipeline_id = (select pipeline_id from public.module_buoc where id = (pg_temp.bg('sx')).buoc_id)
      and tao_ldvc and dang_hoat_dong order by thu_tu limit 1)), '573: tên cột thật';
  assert pg_temp.loi(format('select public.dat_ngay_giao(%L, %L)', pg_temp.v('ld'), pg_temp.ngay(25))) like 'Ngày lấy hàng % sau ngày lắp%', 'đổi ngày giao sau ngày lắp bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000279002');
do $$ begin perform public.chuyen_buoc(pg_temp.v('sx'), pg_temp.v('sx_xong'), null); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000279003');
do $$ begin
  assert not (public.thong_tin_lenh(pg_temp.v('ld')) ->> 'cho_xuong')::boolean, 'xưởng đã bàn giao';
  perform public.chuyen_buoc(pg_temp.v('ld'), pg_temp.v('ld_2'), null);
  assert (pg_temp.bg('ld')).buoc_id = pg_temp.v('ld_2'), 'chuyển cột được sau khi xưởng bàn giao';
end $$;

-- ── 2 + 5 + 4: đổi ngày lắp (quá khứ / trước lấy hàng bị chặn), đổi giờ + số ngày — SX, LĐ, lịch hẹn dời theo ──
select pg_temp.la('00000000-0000-0000-0000-000000279001');
do $$ begin
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L)', pg_temp.v('deal'), pg_temp.ngay(-1))) like 'Ngày lắp % đã qua%', 'đổi ngày lắp về quá khứ';
  assert pg_temp.loi(format('select public.dat_ngay_lap(%L, %L)', pg_temp.v('deal'), pg_temp.ngay(17))) like 'Ngày lắp % trước ngày lấy hàng%', 'ngày lắp trước lấy hàng';
  perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(22)::date, 'Thử dời ngày', 'noi_bo');
  perform public.dat_lich_lap(pg_temp.v('deal'), '08:00', 3);
  assert pg_temp.loi(format('select public.dat_lich_lap(%L, %L, 0)', pg_temp.v('deal'), '08:00')) = 'Số ngày lắp 1–30', 'số ngày lắp sai';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('ld')).so_ngay_lap = 3 and (pg_temp.bg('ld')).gio_lap = '08:00' and (pg_temp.bg('ld')).ngay_lap = pg_temp.ngay(22)::date, 'LĐ đang mở nhận theo';
  assert (pg_temp.bg('sx')).so_ngay_lap = 2, 'thẻ SX đã xong không đổi (như đổi ngày lắp)';
  assert (pg_temp.hen('Lắp đặt — ')).han_chot = pg_temp.ngay(22)::date and (pg_temp.hen('Lắp đặt — ')).han_gio = '08:00'
     and (pg_temp.hen('Lắp đặt — ')).tieu_de like '% (3 ngày)', 'lịch hẹn dời theo';
  assert (select count(*) from public.ban_ghi_lien_ket lk join public.ban_ghi e on e.id = lk.dich_id
          where lk.nguon_id = pg_temp.v('deal') and lk.canh_id like 'tay:su_kien:%' and e.tieu_de like 'Lắp đặt — %') = 1, 'không tạo trùng lịch hẹn';
end $$;

rollback;
