-- Kiểm 525 (soát Lắp đặt C1): SĐT khách nằm trong tiêu đề deal ("Tên — SĐT") không tới đội lắp / xưởng công ty khác
--   qua tiêu đề thẻ, thong_tin_lenh, tra_lap_dat, chi_tiet_ban_ghi.lien_ket, hanh_trinh_ban_ghi; tên khách giữ nguyên.
--   CHÉO CÔNG TY: đội lắp + điều phối (công ty lắp), quản đốc (xưởng). Sale (xem được deal) vẫn thấy đủ. Thẻ SX gắn khách giữ tiêu đề. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ (xưởng) · 04 ĐP (điều phối, công ty lắp) · 05 ĐỘI (đội lắp) · 06 NGOÀI (nhân viên công ty bán, không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005250' || x)::uuid, 'u525' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000525a01', 'h-525', 'H525');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000525c01', '30000000-0000-0000-0000-000000525a01', 'ban525', 'Bán 525'),
  ('10000000-0000-0000-0000-000000525c02', '30000000-0000-0000-0000-000000525a01', 'xuong525', 'Xưởng 525'),
  ('10000000-0000-0000-0000-000000525c03', '30000000-0000-0000-0000-000000525a01', 'lap525', 'Lắp đặt 525');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000525c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000525c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000525c03'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000525a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005250' || x)::uuid, '30000000-0000-0000-0000-000000525a01', ('00000000-0000-0000-0000-0000005250' || x)::uuid, 'NV 525-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000525001', '10000000-0000-0000-0000-000000525c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000525002', '10000000-0000-0000-0000-000000525c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000525003', '10000000-0000-0000-0000-000000525c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000525004', '10000000-0000-0000-0000-000000525c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000525005', '10000000-0000-0000-0000-000000525c03', 'doi_lap', '2024-01-01'),
  ('20000000-0000-0000-0000-000000525006', '10000000-0000-0000-0000-000000525c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000525a01', '20000000-0000-0000-0000-000000525001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000525c01'), ('xuong', '10000000-0000-0000-0000-000000525c02'), ('lap', '10000000-0000-0000-0000-000000525c03'),
  ('qd', '20000000-0000-0000-0000-000000525003'), ('dp', '20000000-0000-0000-0000-000000525004'), ('doi', '20000000-0000-0000-0000-000000525005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000525a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('40000000-0000-0000-0000-000000525d01', '30000000-0000-0000-0000-000000525a01', pg_temp.v('ban'), 'khach', 'Nguyễn Thị Lan', '0903298298', '12 Lê Lợi');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000525b01', '30000000-0000-0000-0000-000000525a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1,
   'Nguyễn Thị Lan — 0903298298', '20000000-0000-0000-0000-000000525002', '20000000-0000-0000-0000-000000525002', '40000000-0000-0000-0000-000000525d01', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000525b01');

-- ── bàn giao SX (xưởng công ty khác) rồi Lắp đặt (công ty lắp khác) ──
select pg_temp.la('00000000-0000-0000-0000-000000525002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000525003');
do $$ begin
  insert into t values ('ld', public.tao_the_ldvc(pg_temp.v('sx'), pg_temp.v('lap'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('ld'), pg_temp.v('doi'), 'tham_gia');

-- ── đội lắp (công ty lắp): mọi đường đọc tiêu đề ──
select pg_temp.la('00000000-0000-0000-0000-000000525005');
do $$ declare v text; begin
  select tieu_de into v from public.ban_ghi where id = pg_temp.v('ld');
  assert v = 'Nguyễn Thị Lan', 'L1 tiêu đề thẻ Lắp đặt (giữ tên, bỏ SĐT): ' || coalesce(v, 'null');
  v := public.thong_tin_lenh(pg_temp.v('ld'))::text;
  assert v not like '%0903298298%' and v like '%Nguyễn Thị Lan%', 'L2 thong_tin_lenh (deal + thẻ SX): ' || v;
  v := (public.chi_tiet_ban_ghi(pg_temp.v('ld')) -> 'lien_ket')::text;
  assert v not like '%0903298298%' and v like '%Nguyễn Thị Lan%', 'L3 chi tiết thẻ — liên kết: ' || v;
  v := public.hanh_trinh_ban_ghi(pg_temp.v('ld'))::text;
  assert v not like '%0903298298%', 'L4 hành trình (deal gốc tóm tắt): ' || v;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000525004');
do $$ declare v jsonb := public.tra_lap_dat(pg_temp.ngay(0), pg_temp.ngay(30)); begin
  assert jsonb_array_length(v) = 1 and v::text not like '%0903298298%', 'L5 lịch lắp của điều phối: ' || v::text;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'doi_tac' and hanh_dong = 'XEM' and nguoi = '00000000-0000-0000-0000-000000525005') = 0,
    'đội chưa bấm xem SĐT';
end $$;

-- ── quản đốc xưởng (công ty khác, thẻ SX không gắn khách) ──
select pg_temp.la('00000000-0000-0000-0000-000000525003');
do $$ declare v text; begin
  select tieu_de into v from public.ban_ghi where id = pg_temp.v('sx');
  assert v = 'Nguyễn Thị Lan', 'X1 tiêu đề thẻ SX công ty khác: ' || coalesce(v, 'null');
  v := (public.chi_tiet_ban_ghi(pg_temp.v('sx')) -> 'lien_ket')::text;
  assert v not like '%0903298298%' and v like '%Nguyễn Thị Lan%', 'X2 chi tiết thẻ SX — liên kết về deal: ' || v;
  v := public.thong_tin_lenh(pg_temp.v('sx'))::text;
  assert v not like '%0903298298%', 'X3 thong_tin_lenh thẻ SX: ' || v;
end $$;

-- ── Sale (xem được deal): tóm tắt deal vẫn đủ ──
select pg_temp.la('00000000-0000-0000-0000-000000525002');
do $$ begin
  assert public.hanh_trinh_ban_ghi(pg_temp.v('deal')) -> 'goc' ->> 'tieu_de' = 'Nguyễn Thị Lan — 0903298298', 'Sale thấy tiêu đề deal đủ';
end $$;

-- ── thẻ SX gắn khách (cùng công ty với deal) giữ tiêu đề; sửa tiêu đề thẻ Lắp đặt cũng che ──
reset role;
do $$ begin
  insert into t values ('sx2', gen_random_uuid());
  insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
    ('40000000-0000-0000-0000-000000525d02', '30000000-0000-0000-0000-000000525a01', pg_temp.v('xuong'), 'khach', 'Nguyễn Thị Lan', '0903298298');
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id)
  values (pg_temp.v('sx2'), '30000000-0000-0000-0000-000000525a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 99,
          'Nguyễn Thị Lan — 0903298298', pg_temp.v('qd'), pg_temp.v('qd'), '40000000-0000-0000-0000-000000525d02');
  assert (pg_temp.bg('sx2')).tieu_de = 'Nguyễn Thị Lan — 0903298298', 'thẻ gắn khách giữ SĐT';
  update public.ban_ghi set tieu_de = 'Lan sửa 0903 298 298 gấp' where id = pg_temp.v('ld');
  assert (pg_temp.bg('ld')).tieu_de = 'Lan sửa gấp', 'sửa tiêu đề thẻ Lắp đặt: ' || (pg_temp.bg('ld')).tieu_de;
end $$;

-- ── bo_sdt ──
do $$ begin
  assert public.bo_sdt('Nguyễn Thị Lan — 0903298298') = 'Nguyễn Thị Lan', 'kiểu lead';
  assert public.bo_sdt('Nguyễn Thị Lan — 0903 298 298 muốn làm tủ') = 'Nguyễn Thị Lan muốn làm tủ', 'kèm tin đầu';
  assert public.bo_sdt('Anh Nam SĐT: 0903.298.298') = 'Anh Nam', 'nhãn SĐT';
  assert public.bo_sdt('+84 903 298 298 - Chị Hoa') = 'Chị Hoa', 'đầu số +84';
  assert public.bo_sdt('Tủ bếp 298') = 'Tủ bếp 298' and public.bo_sdt('Tủ bếp 150.000.000') = 'Tủ bếp 150.000.000' and public.bo_sdt('Đơn 2026 12 10') = 'Đơn 2026 12 10', 'số ngắn giữ nguyên';
  assert public.bo_sdt('0903298298') = '(đã ẩn SĐT)' and public.bo_sdt(null) is null, 'chỉ có SĐT / rỗng';
end $$;

rollback;
