-- Kiểm 286: tien_du_an(deal) — số cộng đúng, đúng quyền, không bịa số.
--   Công ty Bán (deal) → Xưởng (thẻ SX, đơn mua, phát sinh có phí) → thẻ Lắp đặt (phát sinh có phí); cùng HST. Deal 2 nối từ deal 1 (CRM → CRM) không tính.
--   01 GĐ (quản trị ở cả Bán và Xưởng): thấy đủ · 02 SALE (phụ trách deal): thấy doanh thu, chi phí xưởng bị ẩn → null + thieu_nguon ·
--   03 QĐ (quản đốc xưởng, kể cả khi được thêm vào deal làm thành viên chéo 282) · 04 MH (mua hàng xưởng) · 05 NV bán không phụ trách ·
--   06 X (HST khác): đều bị chặn 42501, không lộ số nào. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 'CHAN' = bị chặn vì quyền (42501); lỗi khác trả nguyên văn; không lỗi trả kết quả.
create function pg_temp.goi(p_deal uuid) returns text language plpgsql as $$
begin return public.tien_du_an(p_deal)::text; exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
grant execute on function pg_temp.goi(uuid) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002860' || x)::uuid, 'u286' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000286a01', 'h-286', 'H286'), ('30000000-0000-0000-0000-000000286a02', 'h-286b', 'H286b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000286c01', '30000000-0000-0000-0000-000000286a01', 'ban286', 'Bán 286'),
  ('10000000-0000-0000-0000-000000286c02', '30000000-0000-0000-0000-000000286a01', 'xuong286', 'Xưởng 286'),
  ('10000000-0000-0000-0000-000000286c03', '30000000-0000-0000-0000-000000286a02', 'x286', 'Công ty 286X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002860' || x)::uuid, case when x = '06' then '30000000-0000-0000-0000-000000286a02' else '30000000-0000-0000-0000-000000286a01' end::uuid,
  ('00000000-0000-0000-0000-0000002860' || x)::uuid, 'NV 286-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000286001', '10000000-0000-0000-0000-000000286c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000286001', '10000000-0000-0000-0000-000000286c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000286002', '10000000-0000-0000-0000-000000286c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000286003', '10000000-0000-0000-0000-000000286c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000286004', '10000000-0000-0000-0000-000000286c02', 'mua_hang', '2024-01-01'),
  ('20000000-0000-0000-0000-000000286005', '10000000-0000-0000-0000-000000286c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000286006', '10000000-0000-0000-0000-000000286c03', 'quan_tri', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000286c01'), ('xuong', '10000000-0000-0000-0000-000000286c02'),
  ('gd', '20000000-0000-0000-0000-000000286001'), ('sale', '20000000-0000-0000-0000-000000286002'), ('qd', '20000000-0000-0000-0000-000000286003'),
  ('deal', '50000000-0000-0000-0000-000000286b01'), ('deal2', '50000000-0000-0000-0000-000000286b02'), ('sx', '50000000-0000-0000-0000-000000286b03'),
  ('ld', '50000000-0000-0000-0000-000000286b04'), ('sx2', '50000000-0000-0000-0000-000000286b05');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000286a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', b.id from public.module_buoc b join public.module_pipeline p on p.id = b.pipeline_id
  where p.module_id = pg_temp.v('crm') and p.cong_ty_id is null and b.nhom = 'deal' and b.loai = 'thuong' and b.dang_hoat_dong order by b.thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  (pg_temp.v('deal'),  '30000000-0000-0000-0000-000000286a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('d1'),     1, 'Tủ bếp 286',     pg_temp.v('sale'), pg_temp.v('sale')),
  (pg_temp.v('deal2'), '30000000-0000-0000-0000-000000286a01', pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('d1'),     2, 'Deal khác 286',  pg_temp.v('sale'), pg_temp.v('sale')),
  (pg_temp.v('sx'),    '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'Lệnh SX 286',    pg_temp.v('qd'),   pg_temp.v('qd')),
  (pg_temp.v('ld'),    '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), pg_temp.v('ldvc'),     pg_temp.v('ld_dau'), 1, 'Lắp đặt 286',    pg_temp.v('qd'),   pg_temp.v('qd')),
  (pg_temp.v('sx2'),   '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 2, 'Lệnh SX deal 2', pg_temp.v('qd'),   pg_temp.v('qd'));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('deal'), pg_temp.v('sx'), 'tay:san_xuat', null, 'tom_tat'), (pg_temp.v('sx'), pg_temp.v('ld'), 'tay:ldvc', null, 'tom_tat'),
  (pg_temp.v('deal'), pg_temp.v('deal2'), 'tay:crm', null, 'tom_tat'), (pg_temp.v('deal2'), pg_temp.v('sx2'), 'tay:san_xuat', null, 'tom_tat');

-- Chi phí ở xưởng: đơn mua đã gửi 10 × 320.000 + 20 × 15.000 = 3.500.000 (đơn nháp, đơn huỷ không tính);
-- phát sinh có phí: thẻ SX 500.000 + thẻ Lắp đặt 200.000 = 700.000 (không phí không tính; của chính deal là doanh thu; của deal 2 không thuộc deal 1).
insert into public.yeu_cau_vat_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong) values
  ('60000000-0000-0000-0000-000000286e01', '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), pg_temp.v('sx'), 'Ván MDF', 10),
  ('60000000-0000-0000-0000-000000286e02', '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), pg_temp.v('sx'), 'Bản lề', 20);
insert into public.don_mua (id, he_sinh_thai_id, cong_ty_id, so, trang_thai) values
  ('61000000-0000-0000-0000-000000286e01', '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), 1, 'da_gui'),
  ('61000000-0000-0000-0000-000000286e02', '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), 2, 'nhap'),
  ('61000000-0000-0000-0000-000000286e03', '30000000-0000-0000-0000-000000286a01', pg_temp.v('xuong'), 3, 'huy');
insert into public.don_mua_dong (don_mua_id, thu_tu, ten, so_luong, don_gia, yeu_cau_id) values
  ('61000000-0000-0000-0000-000000286e01', 1, 'Ván MDF', 10, 320000, '60000000-0000-0000-0000-000000286e01'),
  ('61000000-0000-0000-0000-000000286e01', 2, 'Bản lề', 20, 15000, '60000000-0000-0000-0000-000000286e02'),
  ('61000000-0000-0000-0000-000000286e01', 3, 'Không gắn thẻ nào', 1, 8888888, null),
  ('61000000-0000-0000-0000-000000286e02', 1, 'Ván MDF (nháp)', 1, 9999999, '60000000-0000-0000-0000-000000286e01'),
  ('61000000-0000-0000-0000-000000286e03', 1, 'Ván MDF (huỷ)', 1, 6666666, '60000000-0000-0000-0000-000000286e01');
insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_tien) values
  (pg_temp.v('sx'), 'Đổi vật liệu', true, 500000), (pg_temp.v('sx'), 'Sự cố xưởng', false, null), (pg_temp.v('ld'), 'Đi lại thêm', true, 200000),
  (pg_temp.v('deal'), 'Thêm kính', true, 300000), (pg_temp.v('sx2'), 'Của deal 2', true, 7777777);

-- Doanh thu: 1 dòng 10.000.000, thuế 10% → hoá đơn 11.000.000; thu 4.000.000 vào đợt Cọc.
select pg_temp.la('00000000-0000-0000-0000-000000286001');
do $$ declare v_hd uuid; v_dot uuid; begin
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  perform public.luu_dot_tt(pg_temp.v('deal'), '[{"ten": "Cọc", "so_tien": 4000000, "han": "2027-01-10"}, {"ten": "Còn lại", "so_tien": 7000000}]');
  v_dot := (public.ds_chung_tu_ban_ghi(pg_temp.v('deal')) -> 'dot' -> 0 ->> 'id')::uuid;
  v_hd := public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal'))));
  perform public.ghi_khoan_thu(v_hd, jsonb_build_object('so_tien', 4000000, 'ngay', '2027-01-05', 'dot_id', v_dot));
end $$;

-- ── GĐ (quản trị cả Bán và Xưởng): đủ số ──
do $$ declare v jsonb; begin
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'doanh_thu')::numeric = 11000000 and (v ->> 'tien_thue')::numeric = 1000000 and (v ->> 'doanh_thu_truoc_thue')::numeric = 10000000, 'GĐ: doanh thu: ' || v::text;
  assert (v ->> 'da_thu')::numeric = 4000000 and (v ->> 'con_phai_thu')::numeric = 7000000, 'GĐ: đã thu / còn phải thu: ' || v::text;
  assert jsonb_array_length(v -> 'dot') = 2 and v -> 'dot' -> 0 ->> 'ten' = 'Cọc' and (v -> 'dot' -> 0 ->> 'da_thu')::numeric = 4000000
     and (v -> 'dot' -> 1 ->> 'da_thu')::numeric = 0, 'GĐ: đợt thanh toán: ' || (v -> 'dot')::text;
  assert jsonb_array_length(v -> 'thu') = 1 and v -> 'thu' -> 0 ->> 'ngay' = '2027-01-05' and (v -> 'thu' -> 0 ->> 'so_tien')::numeric = 4000000
     and v -> 'thu' -> 0 ->> 'dot' = 'Cọc' and v -> 'thu' -> 0 ->> 'hoa_don' = 'HD-00001', 'GĐ: khoản thu: ' || (v -> 'thu')::text;
  assert v -> 'chi_phi' = '[{"nguon": "dat_xuong", "so_tien": null, "so_dong": 0, "co_du_lieu": false, "bi_an": false},
    {"nguon": "mua_hang", "so_tien": 3500000, "so_dong": 2, "co_du_lieu": true, "bi_an": false},
    {"nguon": "phi_vc_ld", "so_tien": null, "so_dong": 0, "co_du_lieu": false, "bi_an": false},
    {"nguon": "phat_sinh", "so_tien": 700000, "so_dong": 2, "co_du_lieu": true, "bi_an": false}]'::jsonb, 'GĐ: chi phí theo nguồn: ' || (v -> 'chi_phi')::text;
  assert (v ->> 'tong_chi_phi')::numeric = 4200000 and (v ->> 'lai_gop')::numeric = 5800000, 'GĐ: lãi gộp = 10.000.000 − 4.200.000: ' || v::text;
  assert v -> 'thieu_nguon' = '["dat_xuong", "phi_vc_ld"]'::jsonb, 'GĐ: nguồn chưa có số: ' || (v -> 'thieu_nguon')::text;

  -- deal chưa có hoá đơn: không bịa doanh thu, lãi gộp; chuỗi riêng của nó vẫn tính
  v := public.tien_du_an(pg_temp.v('deal2'));
  assert v -> 'doanh_thu' = 'null'::jsonb and v -> 'con_phai_thu' = 'null'::jsonb and v -> 'lai_gop' = 'null'::jsonb and (v ->> 'da_thu')::numeric = 0, 'deal 2: không hoá đơn → null: ' || v::text;
  assert (v ->> 'tong_chi_phi')::numeric = 7777777 and v -> 'thieu_nguon' = '["hoa_don", "dat_xuong", "mua_hang", "phi_vc_ld"]'::jsonb, 'deal 2: thiếu nguồn: ' || v::text;

  assert pg_temp.goi(pg_temp.v('sx')) = 'Tiền dự án chỉ xem từ deal (thẻ CRM)', 'chỉ nhận deal: ' || pg_temp.goi(pg_temp.v('sx'));
  assert pg_temp.goi(gen_random_uuid()) = 'CHAN', 'thẻ không có → chặn';
end $$;
reset role;

-- ── SALE (phụ trách deal, không có quyền ở xưởng): thấy doanh thu; chi phí xưởng không cộng, không lộ ──
select pg_temp.la('00000000-0000-0000-0000-000000286002');
do $$ declare v jsonb; begin
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'doanh_thu')::numeric = 11000000 and (v ->> 'da_thu')::numeric = 4000000 and (v ->> 'con_phai_thu')::numeric = 7000000, 'SALE: doanh thu: ' || v::text;
  assert v -> 'chi_phi' = '[{"nguon": "dat_xuong", "so_tien": null, "so_dong": 0, "co_du_lieu": false, "bi_an": false},
    {"nguon": "mua_hang", "so_tien": null, "so_dong": 0, "co_du_lieu": false, "bi_an": true},
    {"nguon": "phi_vc_ld", "so_tien": null, "so_dong": 0, "co_du_lieu": false, "bi_an": false},
    {"nguon": "phat_sinh", "so_tien": null, "so_dong": 0, "co_du_lieu": false, "bi_an": true}]'::jsonb, 'SALE: chi phí xưởng bị ẩn: ' || (v -> 'chi_phi')::text;
  assert v -> 'tong_chi_phi' = 'null'::jsonb and v -> 'lai_gop' = 'null'::jsonb, 'SALE: không bịa lãi gộp: ' || v::text;
  assert v -> 'thieu_nguon' = '["dat_xuong", "mua_hang", "phi_vc_ld", "phat_sinh"]'::jsonb, 'SALE: thiếu cả bốn nguồn: ' || (v -> 'thieu_nguon')::text;
  assert v::text !~ '\m(3500000|700000|500000|200000|320000)\M','SALE: không lộ số của xưởng: ' || v::text;
end $$;
reset role;

-- ── QĐ xưởng: bị chặn, kể cả khi được thêm vào deal (thành viên thường, và thành viên chéo 282 nếu đã có cột cheo) ──
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('deal'), pg_temp.v('qd'), 'tham_gia');
do $$ begin
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'ban_ghi_nguoi' and column_name = 'cheo') then
    execute format('update public.ban_ghi_nguoi set cheo = true where ban_ghi_id = %L and nhan_vien_id = %L', pg_temp.v('deal'), pg_temp.v('qd'));
  end if;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000286003');
do $$ begin
  assert pg_temp.goi(pg_temp.v('deal')) = 'CHAN', 'QĐ xưởng gọi deal: ' || pg_temp.goi(pg_temp.v('deal'));
  assert pg_temp.goi(pg_temp.v('sx')) !~ '[0-9]{4}', 'QĐ gọi bằng thẻ SX: không số nào: ' || pg_temp.goi(pg_temp.v('sx'));
  begin perform 1 from public.khoan_thu; raise exception 'LỖI: đọc thẳng khoan_thu'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── MH xưởng (có thu_mua.xem), NV bán không phụ trách, người HST khác: bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000286004');
do $$ begin assert pg_temp.goi(pg_temp.v('deal')) = 'CHAN', 'MH xưởng: ' || pg_temp.goi(pg_temp.v('deal')); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000286005');
do $$ begin assert pg_temp.goi(pg_temp.v('deal')) = 'CHAN', 'NV bán không phụ trách: ' || pg_temp.goi(pg_temp.v('deal')); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000286006');
do $$ begin assert pg_temp.goi(pg_temp.v('deal')) = 'CHAN', 'HST khác: ' || pg_temp.goi(pg_temp.v('deal')); end $$;
reset role;

-- ── Chỉ đọc; chỉ authenticated gọi được ──
do $$ begin
  assert (select provolatile = 's' and prosecdef and proconfig = array['search_path=""'] from pg_proc where oid = 'public.tien_du_an(uuid)'::regprocedure), 'stable + security definer + search_path rỗng';
  assert has_function_privilege('authenticated', 'public.tien_du_an(uuid)', 'execute') and not has_function_privilege('anon', 'public.tien_du_an(uuid)', 'execute'), 'chỉ authenticated';
end $$;

rollback;
