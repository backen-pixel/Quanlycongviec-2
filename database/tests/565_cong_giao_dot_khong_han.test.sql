-- Kiểm 565: cổng giao hàng — tiền của đợt khác không che được đợt đang nợ (vòng thử 10, L7, deal #413).
--   Gọi thieu_thanh_toan thẳng trên deal (không có ngày giao → so với hôm nay). Trigger cổng / ghi đè đã có test 460. ROLLBACK.
begin;

insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000565a01', 'h-565', 'H565');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000565c01', '30000000-0000-0000-0000-000000565a01', 'ban565', 'Bán 565');

create temp table t (k text primary key, v uuid);
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000565a01' and ma = 'crm';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;

-- Mỗi trường hợp một deal + một hoá đơn; pg_temp.thu(deal, tiền) ghi một khoản thu vào hoá đơn của deal đó.
create function pg_temp.deal(p_so int) returns uuid language plpgsql as $$
declare v uuid := gen_random_uuid(); begin
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de)
  values (v, '30000000-0000-0000-0000-000000565a01', '10000000-0000-0000-0000-000000565c01', pg_temp.v('crm'), pg_temp.v('d1'), p_so, 'Deal 565-' || p_so);
  insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien)
  values (gen_random_uuid(), '30000000-0000-0000-0000-000000565a01', '10000000-0000-0000-0000-000000565c01', v, 'hoa_don', 56500 + p_so, 'chua_thu', 200000000);
  return v;
end $$;
create function pg_temp.dot(p_deal uuid, p_tt int, p_ten text, p_tien numeric, p_han date) returns void language sql as $$
  insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values (p_deal, p_tt, p_ten, p_tien, p_han) $$;
create function pg_temp.thu(p_deal uuid, p_tien numeric) returns void language sql as $$
  insert into public.khoan_thu (chung_tu_id, so_tien, ngay) select id, p_tien, current_date from public.chung_tu where ban_ghi_id = p_deal $$;

-- ── 1. Như #413: ba đợt không hạn đã thu 110 tr, đợt "Trước giao lần 2" 6 tr quá hạn chưa thu → CHẶN (460: lọt) ──
do $$ declare d uuid := pg_temp.deal(1); begin
  perform pg_temp.dot(d, 1, 'Đặt cọc', 45000000, null), pg_temp.dot(d, 2, 'Trước giao hàng', 35000000, null),
          pg_temp.dot(d, 3, 'Sau nghiệm thu', 30000000, null), pg_temp.dot(d, 4, 'Trước giao lần 2', 6000000, current_date - 1);
  perform pg_temp.thu(d, 45000000), pg_temp.thu(d, 35000000), pg_temp.thu(d, 30000000);
  assert public.thieu_thanh_toan(d) = format('đợt "Trước giao lần 2" (hạn %s) chưa thu đủ', to_char(current_date - 1, 'DD/MM/YYYY')),
    '#413: ' || coalesce(public.thieu_thanh_toan(d), 'null (lọt cổng)');
  perform pg_temp.thu(d, 6000000);
  assert public.thieu_thanh_toan(d) is null, 'thu đủ 116 tr → qua';
end $$;

-- ── 2. Đợt không hạn đứng trước, thu chưa đủ → vẫn chặn; câu báo nêu đợt có hạn đang thiếu (566: luôn nêu đợt có hạn) ──
do $$ declare d uuid := pg_temp.deal(2); begin
  perform pg_temp.dot(d, 1, 'Cọc', 40000000, null), pg_temp.dot(d, 2, 'Trước giao', 10000000, current_date);
  perform pg_temp.thu(d, 30000000);
  assert public.thieu_thanh_toan(d) = format('đợt "Trước giao" (hạn %s) chưa thu đủ', to_char(current_date, 'DD/MM/YYYY')), '2a: ' || coalesce(public.thieu_thanh_toan(d), 'null');
  perform pg_temp.thu(d, 15000000);
  assert public.thieu_thanh_toan(d) = format('đợt "Trước giao" (hạn %s) chưa thu đủ', to_char(current_date, 'DD/MM/YYYY')), '2b: ' || coalesce(public.thieu_thanh_toan(d), 'null');
  perform pg_temp.thu(d, 5000000);
  assert public.thieu_thanh_toan(d) is null, '2c: đủ 50 tr → qua';
end $$;

-- ── 3. Không đợt nào có hạn → như 460, không tính (K1 chờ anh Hùng) ──
do $$ declare d uuid := pg_temp.deal(3); begin
  perform pg_temp.dot(d, 1, 'Cọc', 40000000, null), pg_temp.dot(d, 2, 'Trước giao', 60000000, null);
  assert public.thieu_thanh_toan(d) is null, '3: không hạn → không tính';
end $$;

-- ── 4. Đợt không hạn đứng SAU đợt tới hạn cuối → không tính; đợt có hạn chưa tới → không tính ──
do $$ declare d uuid := pg_temp.deal(4); begin
  perform pg_temp.dot(d, 1, 'Cọc', 10000000, current_date - 3), pg_temp.dot(d, 2, 'Trước giao', 20000000, current_date + 30),
          pg_temp.dot(d, 3, 'Còn lại', 70000000, null);
  perform pg_temp.thu(d, 10000000);
  assert public.thieu_thanh_toan(d) is null, '4: chỉ Cọc tới hạn, đã thu đủ';
end $$;

-- ── 5. Khoản thu đảo (số âm) trừ vào đã thu ──
do $$ declare d uuid := pg_temp.deal(5); begin
  perform pg_temp.dot(d, 1, 'Cọc', 10000000, null), pg_temp.dot(d, 2, 'Trước giao', 5000000, current_date - 1);
  perform pg_temp.thu(d, 15000000);
  insert into public.khoan_thu (chung_tu_id, so_tien, ngay, dao_cua_id, ly_do)
  select chung_tu_id, -so_tien, current_date, id, 'Ghi nhầm deal, đảo lại' from public.khoan_thu
  where chung_tu_id = (select id from public.chung_tu where ban_ghi_id = d);
  perform pg_temp.thu(d, 10000000);
  assert public.thieu_thanh_toan(d) like 'đợt "Trước giao"%', '5: ' || coalesce(public.thieu_thanh_toan(d), 'null');
  assert not has_function_privilege('authenticated', 'public.thieu_thanh_toan(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.thieu_thanh_toan(uuid)', 'execute'), 'hàm nội bộ, không ai gọi thẳng';
end $$;

rollback;
