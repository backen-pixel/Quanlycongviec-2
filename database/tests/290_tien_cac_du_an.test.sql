-- Kiểm 290: tien_cac_du_an(công ty) — gộp tiền các dự án đang chạy mà người xem được xem tiền; đúng điều kiện quyền của tien_du_an (286).
--   D1 (SALE phụ trách): hoá đơn 11.000.000, thu 4.000.000; đợt Cọc 4tr (hạn −10 ngày, đủ) · Đợt 2 3tr (hạn −3, thiếu 3tr) · Đợt 3 4tr (hạn +5, thiếu 4tr);
--      thẻ SX và thẻ Lắp đặt đều xong, lắp xong 5 ngày trước → "lắp xong chưa thu đủ".
--   D2 (GĐ phụ trách): hoá đơn 2.200.000 chưa thu, đợt hạn +20 ngày; thẻ SX còn mở.   D5 (GĐ): thẻ SX còn mở, chưa hoá đơn.
--   D3 (có hoá đơn, chưa có thẻ SX / LĐ): từ 482 cũng tính (deal cọc rồi im lặng vẫn phải theo dõi tiền). Không tính: D4 (cột huỷ).
--   01 GĐ quản trị Bán: cả D1, D2, D5 · 02 SALE: chỉ D1 · 03 QĐ xưởng · 04 NV vai trò không có quyền tiền · 06 X (HST khác): null. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.nay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.nay(int) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002900' || x)::uuid, 'u290' || x || '@t.local' from unnest(array['01','02','03','04','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000290a01', 'h-290', 'H290'), ('30000000-0000-0000-0000-000000290a02', 'h-290b', 'H290b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000290c01', '30000000-0000-0000-0000-000000290a01', 'ban290', 'Bán 290'),
  ('10000000-0000-0000-0000-000000290c02', '30000000-0000-0000-0000-000000290a01', 'xuong290', 'Xưởng 290'),
  ('10000000-0000-0000-0000-000000290c03', '30000000-0000-0000-0000-000000290a02', 'x290', 'Công ty 290X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002900' || x)::uuid, case when x = '06' then '30000000-0000-0000-0000-000000290a02' else '30000000-0000-0000-0000-000000290a01' end::uuid,
  ('00000000-0000-0000-0000-0000002900' || x)::uuid, 'NV 290-' || x, '2024-01-01'
from unnest(array['01','02','03','04','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000290001', '10000000-0000-0000-0000-000000290c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000290002', '10000000-0000-0000-0000-000000290c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000290003', '10000000-0000-0000-0000-000000290c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000290004', '10000000-0000-0000-0000-000000290c01', 'quan_ly_nhom', '2024-01-01'),
  ('20000000-0000-0000-0000-000000290006', '10000000-0000-0000-0000-000000290c03', 'quan_tri', '2024-01-01');
-- 04: vai trò quan_ly_nhom ở HST này không có quyền xem tiền CRM
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000290a01' and vai_tro = 'quan_ly_nhom' and quyen = 'crm.xem_nhay_cam';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000290c01'), ('xuong', '10000000-0000-0000-0000-000000290c02'),
  ('gd', '20000000-0000-0000-0000-000000290001'), ('sale', '20000000-0000-0000-0000-000000290002'), ('qd', '20000000-0000-0000-0000-000000290003'),
  ('d1', '50000000-0000-0000-0000-000000290b01'), ('d2', '50000000-0000-0000-0000-000000290b02'), ('d3', '50000000-0000-0000-0000-000000290b03'),
  ('d4', '50000000-0000-0000-0000-000000290b04'), ('d5', '50000000-0000-0000-0000-000000290b05'),
  ('s1', '50000000-0000-0000-0000-000000290b11'), ('l1', '50000000-0000-0000-0000-000000290b12'), ('s2', '50000000-0000-0000-0000-000000290b13'),
  ('s4', '50000000-0000-0000-0000-000000290b14'), ('s5', '50000000-0000-0000-0000-000000290b15');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000290a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'buoc', b.id from public.module_buoc b join public.module_pipeline p on p.id = b.pipeline_id
  where p.module_id = pg_temp.v('crm') and p.cong_ty_id is null and b.nhom = 'deal' and b.loai = 'thuong' and b.dang_hoat_dong order by b.thu_tu limit 1;
insert into t select 'huy', b.id from public.module_buoc b join public.module_pipeline p on p.id = b.pipeline_id
  where p.module_id = pg_temp.v('crm') and p.cong_ty_id is null and b.loai = 'huy' and b.dang_hoat_dong order by b.thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'ld_xong', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
do $$ begin assert (select count(*) from t where k in ('buoc', 'huy', 'sx_dau', 'sx_xong', 'ld_xong')) = 5, 'thiếu giai đoạn mẫu để dựng test'; end $$;

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  (pg_temp.v('d1'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),    1, 'Tủ bếp 290',   pg_temp.v('sale'), pg_temp.v('sale'), null),
  (pg_temp.v('d2'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),    2, 'Tủ áo 290',    pg_temp.v('gd'),   pg_temp.v('gd'),   null),
  (pg_temp.v('d3'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),    3, 'Chưa bàn giao', pg_temp.v('gd'),  pg_temp.v('gd'),   null),
  (pg_temp.v('d4'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('huy'),     4, 'Đã huỷ',       pg_temp.v('gd'),   pg_temp.v('gd'),   null),   -- B7-R khoá dòng hàng thẻ kết thúc: D4 chỉ kết thúc SAU khi dựng dòng hàng (bên dưới)
  (pg_temp.v('d5'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),    5, 'Chưa hoá đơn', pg_temp.v('gd'),   pg_temp.v('gd'),   null),
  (pg_temp.v('s1'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_xong'), 1, 'SX 1',         pg_temp.v('qd'),   pg_temp.v('qd'),   now() - interval '9 days'),
  (pg_temp.v('l1'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('xuong'), pg_temp.v('ldvc'),     pg_temp.v('ld_xong'), 1, 'LĐ 1',         pg_temp.v('qd'),   pg_temp.v('qd'),   now() - interval '5 days'),
  (pg_temp.v('s2'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'),  2, 'SX 2',         pg_temp.v('qd'),   pg_temp.v('qd'),   null),
  (pg_temp.v('s4'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'),  4, 'SX 4',         pg_temp.v('qd'),   pg_temp.v('qd'),   null),
  (pg_temp.v('s5'), '30000000-0000-0000-0000-000000290a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'),  5, 'SX 5',         pg_temp.v('qd'),   pg_temp.v('qd'),   null);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('d1'), pg_temp.v('s1'), 'tay:san_xuat', null, 'tom_tat'), (pg_temp.v('s1'), pg_temp.v('l1'), 'tay:ldvc', null, 'tom_tat'),
  (pg_temp.v('d2'), pg_temp.v('s2'), 'tay:san_xuat', null, 'tom_tat'), (pg_temp.v('d4'), pg_temp.v('s4'), 'tay:san_xuat', null, 'tom_tat'),
  (pg_temp.v('d5'), pg_temp.v('s5'), 'tay:san_xuat', null, 'tom_tat');

-- Hoá đơn + đợt + khoản thu (GĐ làm bằng hàm 086). D4 lập hoá đơn 7.700.000 để chắc deal huỷ không lọt vào tổng.
select pg_temp.la('00000000-0000-0000-0000-000000290001');
do $$ declare v_hd uuid; begin
  perform public.luu_dong_ban_ghi(pg_temp.v('d1'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  perform public.luu_dot_tt(pg_temp.v('d1'), jsonb_build_array(
    jsonb_build_object('ten', 'Cọc', 'so_tien', 4000000, 'han', pg_temp.nay(-10)), jsonb_build_object('ten', 'Đợt 2', 'so_tien', 3000000, 'han', pg_temp.nay(-3)),
    jsonb_build_object('ten', 'Đợt 3', 'so_tien', 4000000, 'han', pg_temp.nay(5)), jsonb_build_object('ten', 'Không hạn', 'so_tien', 1)));
  v_hd := public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('d1'))));
  perform public.ghi_khoan_thu(v_hd, '{"so_tien": 4000000}');
  perform public.luu_dong_ban_ghi(pg_temp.v('d2'), '[{"ten": "Tủ áo", "so_luong": 1, "don_gia": 2000000, "thue": 10}]');
  perform public.luu_dot_tt(pg_temp.v('d2'), jsonb_build_array(jsonb_build_object('ten', 'Cọc', 'so_tien', 2200000, 'han', pg_temp.nay(20))));
  perform public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('d2'))));
  perform public.luu_dong_ban_ghi(pg_temp.v('d3'), '[{"ten": "Kệ", "so_luong": 1, "don_gia": 5500000}]');
  perform public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('d3'))));
  perform public.luu_dong_ban_ghi(pg_temp.v('d4'), '[{"ten": "Bàn", "so_luong": 1, "don_gia": 7700000}]');
  perform public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('d4'))));
end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('d4');   -- huỷ sau khi đã có dòng hàng + hoá đơn
select pg_temp.la('00000000-0000-0000-0000-000000290001');

-- ── GĐ: D1 + D2 + D5 ──
do $$ declare v jsonb; begin
  v := public.tien_cac_du_an(pg_temp.v('ban'));
  assert (v ->> 'so_du_an')::int = 4 and (v ->> 'so_chua_hoa_don')::int = 1, 'GĐ: 4 dự án (482: gồm D3), 1 chưa hoá đơn: ' || v::text;
  assert (v ->> 'doanh_thu')::numeric = 18700000 and (v ->> 'da_thu')::numeric = 4000000 and (v ->> 'con_phai_thu')::numeric = 14700000, 'GĐ: doanh thu / đã thu / còn phải thu: ' || v::text;
  assert (v ->> 'dot_qua_han')::int = 1 and (v ->> 'tien_qua_han')::numeric = 3000000 and (v ->> 'lap_xong_chua_thu')::int = 1, 'GĐ: đợt quá hạn, lắp xong chưa thu: ' || v::text;
  assert v -> 'ds_dot_sap_han' = jsonb_build_array(jsonb_build_object('deal_id', pg_temp.v('d1'), 'tieu_de', 'Tủ bếp 290', 'dot', 'Đợt 3', 'han', pg_temp.nay(5),
    'so_tien', 4000000, 'con_thieu', 4000000)), 'GĐ: đợt đến hạn 7 ngày: ' || (v -> 'ds_dot_sap_han')::text;
  assert v -> 'can_xu_ly' = jsonb_build_array(
    jsonb_build_object('loai', 'lap_xong_chua_thu', 'deal_id', pg_temp.v('d1'), 'tieu_de', 'Tủ bếp 290', 'phan', 'tien', 'the_id', pg_temp.v('d1'), 'mo_duoc', true,
      'nguoi', 'NV 290-02', 'so_ngay', 5, 'ghi_chu', null),
    jsonb_build_object('loai', 'dot_qua_han', 'deal_id', pg_temp.v('d1'), 'tieu_de', 'Tủ bếp 290', 'phan', 'tien', 'the_id', pg_temp.v('d1'), 'mo_duoc', true,
      'nguoi', 'NV 290-02', 'so_ngay', 3, 'ghi_chu', 'Đợt 2')), 'GĐ: dòng cần xử lý: ' || (v -> 'can_xu_ly')::text;
  assert v::text !~ '7700000', 'GĐ: không gồm deal huỷ: ' || v::text;
  assert public.tien_cac_du_an(gen_random_uuid()) is null, 'công ty không có → null';
end $$;
reset role;

-- ── SALE (quyền tiền phạm vi cá nhân): chỉ D1 ──
select pg_temp.la('00000000-0000-0000-0000-000000290002');
do $$ declare v jsonb; begin
  v := public.tien_cac_du_an(pg_temp.v('ban'));
  assert (v ->> 'so_du_an')::int = 1 and (v ->> 'so_chua_hoa_don')::int = 0 and (v ->> 'doanh_thu')::numeric = 11000000
     and (v ->> 'con_phai_thu')::numeric = 7000000 and (v ->> 'dot_qua_han')::int = 1, 'SALE: chỉ D1: ' || v::text;
  assert v::text !~ '2200000|13200000|9200000|Tủ áo', 'SALE: không lộ deal của người khác: ' || v::text;
end $$;
reset role;

-- ── QĐ xưởng (kể cả khi được thêm vào deal làm thành viên, và thành viên chéo 282 nếu có cột cheo): không số nào ──
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('d1'), pg_temp.v('qd'), 'tham_gia');
do $$ begin
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'ban_ghi_nguoi' and column_name = 'cheo') then
    execute format('update public.ban_ghi_nguoi set cheo = true where ban_ghi_id = %L and nhan_vien_id = %L', pg_temp.v('d1'), pg_temp.v('qd'));
  end if;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000290003');
do $$ begin
  assert public.tien_cac_du_an(pg_temp.v('ban')) is null, 'QĐ xem Bán: null: ' || coalesce(public.tien_cac_du_an(pg_temp.v('ban'))::text, '');
  assert coalesce(public.tien_cac_du_an(pg_temp.v('xuong'))::text, '') !~ '[1-9][0-9]{5}', 'QĐ xem Xưởng: không số tiền nào: ' || coalesce(public.tien_cac_du_an(pg_temp.v('xuong'))::text, '');
end $$;
reset role;

-- ── NV vai trò không có quyền tiền; người HST khác: null ──
select pg_temp.la('00000000-0000-0000-0000-000000290004');
do $$ begin assert public.tien_cac_du_an(pg_temp.v('ban')) is null, 'NV không quyền tiền: null'; end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000290006');
do $$ begin assert public.tien_cac_du_an(pg_temp.v('ban')) is null, 'HST khác: null'; end $$;
reset role;

do $$ begin
  assert (select provolatile = 's' and prosecdef and proconfig = array['search_path=""'] from pg_proc where oid = 'public.tien_cac_du_an(uuid)'::regprocedure), 'stable + security definer + search_path rỗng';
  assert has_function_privilege('authenticated', 'public.tien_cac_du_an(uuid)', 'execute') and not has_function_privilege('anon', 'public.tien_cac_du_an(uuid)', 'execute'), 'chỉ authenticated';
end $$;

rollback;
