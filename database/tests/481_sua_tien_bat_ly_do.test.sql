-- Kiểm 481: hạ tổng hoá đơn đã thu cần lý do + báo (#16); dời / bỏ hạn / xoá đợt đã tới hạn (so ngày giao) cần lý do + báo + dòng thời gian (#3);
--   tin gấp cho tin 467 và tin tiền; phát sinh giảm / sự cố có phí báo người chốt tiền (#12). Tin không số tiền, không tới N2 / X.
--   01 AD (quản trị, chốt) · 02 NV phụ trách (xem tiền, không chốt) · 03 N2 tham gia (không xem tiền) · 04 X (HST khác) · 05 QL (quản trị). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- quyền gốc, không còn người dùng nào (như thợ chạy nền): toi() = null
create function pg_temp.goc() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true); reset role;
$$;
-- 'OK' = chạy được · 'CHAN' = bị chặn vì quyền (42501) · còn lại = câu lỗi.
create function pg_temp.goi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004810' || x)::uuid, 'u481' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000481a01', 'h-481', 'H481'), ('30000000-0000-0000-0000-000000481a02', 'h-481b', 'H481b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000481c01', '30000000-0000-0000-0000-000000481a01', 'ct481a', 'Công ty 481A'),
  ('10000000-0000-0000-0000-000000481c02', '30000000-0000-0000-0000-000000481a02', 'ct481x', 'Công ty 481X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004810' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000481a02' else '30000000-0000-0000-0000-000000481a01' end::uuid,
  ('00000000-0000-0000-0000-0000004810' || x)::uuid, 'NV481 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000481001', '10000000-0000-0000-0000-000000481c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000481002', '10000000-0000-0000-0000-000000481c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000481003', '10000000-0000-0000-0000-000000481c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000481004', '10000000-0000-0000-0000-000000481c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000481005', '10000000-0000-0000-0000-000000481c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000481a01', '20000000-0000-0000-0000-000000481001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000481a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000481c01'), ('ad', '20000000-0000-0000-0000-000000481001'), ('nv', '20000000-0000-0000-0000-000000481002'),
  ('n2', '20000000-0000-0000-0000-000000481003'), ('x', '20000000-0000-0000-0000-000000481004'), ('ql', '20000000-0000-0000-0000-000000481005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000481a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000481001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 481", "phu_trach_id": "20000000-0000-0000-0000-000000481002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000481003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

-- thẻ con (giả Lắp đặt) có ngày giao +20 → mốc "đã tới hạn" của đợt = hôm nay + 20
select pg_temp.la('00000000-0000-0000-0000-000000481001');
do $$ begin insert into t values ('con', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'), '{"tieu_de": "Thẻ giao"}')); end $$;
reset role;
update public.ban_ghi set ngay_giao = current_date + 20 where id = pg_temp.v('con');
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
values (pg_temp.v('deal'), pg_temp.v('con'), 'tay:ldvc', null, 'tom_tat');
create function pg_temp.dot_ds(p_coc date, p_giua date, p_cuoi date) returns jsonb language sql security definer as $$
  select jsonb_agg(x order by o) from (
    select 1 o, jsonb_build_object('id', (select id from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal') and ten = 'Cọc'), 'ten', 'Cọc', 'so_tien', 5000000, 'han', p_coc) x
    union all select 2, jsonb_build_object('id', (select id from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal') and ten = 'Giữa'), 'ten', 'Giữa', 'so_tien', 3000000, 'han', p_giua)
    union all select 3, jsonb_build_object('id', (select id from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal') and ten = 'Cuối'), 'ten', 'Cuối', 'so_tien', 3000000, 'han', p_cuoi)) s $$;
create function pg_temp.han(p_ten text) returns date language sql security definer as $$
  select han from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal') and ten = p_ten $$;
grant execute on function pg_temp.dot_ds(date, date, date), pg_temp.han(text) to authenticated;

-- ── Đợt: tạo lần đầu (hạn đã qua) không cần lý do ──
select pg_temp.la('00000000-0000-0000-0000-000000481001');
do $$ begin
  assert pg_temp.goi(format('select public.luu_dot_tt(%L, %L)', pg_temp.v('deal'), pg_temp.dot_ds(current_date - 3, current_date + 15, current_date + 40))) = 'OK', 'tạo đợt';
end $$;
-- ── #3: dời Cọc (quá hạn) qua mốc → bắt lý do; dời "Giữa" (+15 ≤ ngày giao +20) qua mốc → bắt lý do; trong mốc / đợt chưa tới hạn → không ──
do $$ declare v text; begin
  v := pg_temp.goi(format('select public.luu_dot_tt(%L, %L)', pg_temp.v('deal'), pg_temp.dot_ds(current_date + 30, current_date + 15, current_date + 40)));
  assert v like 'Cần lý do — dời hạn đợt đã tới hạn ("Cọc"%', 'dời Cọc cần lý do: ' || v;
  v := pg_temp.goi(format('select public.luu_dot_tt(%L, %L, %L)', pg_temp.v('deal'), pg_temp.dot_ds(current_date - 3, current_date + 25, current_date + 40), 'ngắn'));
  assert v like 'Cần lý do%"Giữa"%', 'đợt tới hạn theo ngày giao, lý do ngắn: ' || v;
  v := pg_temp.goi(format('select public.luu_dot_tt(%L, %L)', pg_temp.v('deal'), pg_temp.dot_ds(current_date - 3, current_date + 18, current_date + 50)));
  assert v = 'OK', 'Giữa vẫn trong mốc, Cuối chưa tới hạn: ' || v;
  v := pg_temp.goi(format('select public.luu_dot_tt(%L, %L)', pg_temp.v('deal'), '[]'));
  assert v like 'Cần lý do%xoá đợt%', 'xoá hết đợt cần lý do: ' || v;
  assert pg_temp.han('Cọc') = current_date - 3 and pg_temp.han('Cuối') = current_date + 50, 'lỗi thì không đổi gì; lần lưu đúng thì đổi';
end $$;
-- NV (xem tiền, sửa, không chốt) dời có lý do → được (ai được dời: TRÌNH, không đổi); QL + AD nhận tin, NV không tự nhận
select pg_temp.la('00000000-0000-0000-0000-000000481002');
do $$ begin
  assert pg_temp.goi(format('select public.luu_dot_tt(%L, %L, %L)', pg_temp.v('deal'), pg_temp.dot_ds(current_date + 30, current_date + 18, current_date + 50),
    'Khách xin lùi cọc tới khi duyệt bản vẽ')) = 'OK', 'có lý do thì lưu';
end $$;
reset role;
do $$ declare n public.thong_bao; begin
  select * into n from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and noi_dung like 'Dời hạn đợt đã tới hạn%';
  assert n.id is not null and n.gap and n.ban_ghi_id = pg_temp.v('deal') and n.noi_dung like '%"Cọc"%Lý do: Khách xin lùi cọc%', 'QL nhận tin gấp: ' || coalesce(n.noi_dung, '-');
  assert n.noi_dung !~ '[0-9][.,][0-9]{3}|[0-9]{6,}', 'tin không có số tiền';
  assert pg_temp.tin(pg_temp.v('ad'), 'Dời hạn đợt%') = 1 and pg_temp.tin(pg_temp.v('nv'), 'Dời hạn đợt%') = 0
     and pg_temp.tin(pg_temp.v('n2'), 'Dời hạn đợt%') = 0 and pg_temp.tin(pg_temp.v('x'), 'Dời hạn đợt%') = 0, 'AD nhận; người làm, N2, X không';
  assert exists (select 1 from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('deal') and noi_dung like 'Dời hạn đợt đã tới hạn%'), 'dòng thời gian deal';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_dot_tt' and ban_ghi_id = pg_temp.v('deal')::text and sau ->> 'ly_do' like 'Khách xin lùi%'), 'nhật ký có lý do';
end $$;
-- N2 (không xem tiền), X (HST khác): bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000481003');
do $$ begin assert pg_temp.goi(format('select public.luu_dot_tt(%L, %L, %L)', pg_temp.v('deal'), '[]', 'Lý do đủ mười ký tự')) = 'CHAN', 'N2'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000481004');
do $$ begin assert pg_temp.goi(format('select public.luu_dot_tt(%L, %L, %L)', pg_temp.v('deal'), '[]', 'Lý do đủ mười ký tự')) = 'CHAN', 'X'; end $$;

-- ── #16: hạ tổng hoá đơn đã có khoản thu → bắt lý do, báo QL + Sale ──
select pg_temp.la('00000000-0000-0000-0000-000000481001');
do $$ declare v text; d jsonb := '{"dong": [{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 5000000, "thue": 10}]}'; begin
  assert pg_temp.goi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), '{"ghi_chu": "Giao trước tết"}')) = 'OK', 'chưa thu: sửa thường';
  perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 3000000}');
  v := pg_temp.goi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), d));
  assert v like 'Cần lý do — hoá đơn đã có khoản thu%', 'hạ tổng cần lý do: ' || v;
  v := pg_temp.goi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), d || '{"ly_do": "Khách bớt tủ trên theo phụ lục 2"}'));
  assert v = 'OK', 'có lý do: ' || v;
  assert pg_temp.goi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), '{"dong": [{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 6000000, "thue": 10}]}')) = 'OK',
    'tăng tổng không cần lý do';
end $$;
reset role;
do $$ declare n public.thong_bao; begin
  select * into n from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and noi_dung like 'Sửa giảm hoá đơn%';
  assert n.id is not null and n.gap and n.noi_dung like '%Lý do: Khách bớt tủ trên%' and n.noi_dung !~ '[0-9][.,][0-9]{3}|[0-9]{6,}', 'QL nhận tin gấp không số tiền: ' || coalesce(n.noi_dung, '-');
  assert pg_temp.tin(pg_temp.v('nv'), 'Sửa giảm hoá đơn%') = 1 and pg_temp.tin(pg_temp.v('ad'), 'Sửa giảm hoá đơn%') = 0
     and pg_temp.tin(pg_temp.v('n2'), 'Sửa giảm hoá đơn%') = 0 and pg_temp.tin(pg_temp.v('x'), 'Sửa giảm hoá đơn%') = 0, 'Sale nhận; người làm, N2, X không';
  assert (select count(*) from public.nhat_ky where bang = 'chung_tu' and ban_ghi_id = pg_temp.v('hd')::text and sau ->> 'ly_do' like 'Khách bớt%') = 1, 'nhật ký có lý do';
end $$;
-- NV (không chốt), N2, X: không sửa được hoá đơn
select pg_temp.la('00000000-0000-0000-0000-000000481002');
do $$ begin assert pg_temp.goi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), '{"ghi_chu": "x"}')) = 'CHAN', 'NV'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000481004');
do $$ begin assert pg_temp.goi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), '{"ghi_chu": "x"}')) = 'CHAN', 'X'; end $$;

-- ── #12: phát sinh giảm → "Điều chỉnh giảm"; sự cố có phí → "Sự cố ảnh hưởng tiền"; tin 467 gấp ──
select pg_temp.la('00000000-0000-0000-0000-000000481001');
do $$ begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[{"ten": "Bớt hạng mục", "co_phi": true}]');
  perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id',
    (select id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Bớt hạng mục'), 'giam', true, 'so_tien', 1000000, 'ghi_chu', 'Khách bớt kệ 1 triệu'));
end $$;
select pg_temp.goc();
insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_id, loai_ten, co_phi, so_tien, ngay, su_co)
select pg_temp.v('deal'), id, 'Sự cố trầy', true, 500000, current_date, 'anh_huong' from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') limit 1;
insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, ban_ghi_id)
values ('30000000-0000-0000-0000-000000481a01', pg_temp.v('nv'), 'Xưởng gia hạn Lệnh SX tới 20/12/2026, sau ngày lắp 18/12/2026 của Deal', pg_temp.v('deal'));
do $$ begin
  assert (select gap from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and noi_dung like 'Điều chỉnh giảm:%"Bớt hạng mục"%') is true, 'QL nhận Điều chỉnh giảm, gấp';
  assert pg_temp.tin(pg_temp.v('ql'), '%triệu%') = 0 and pg_temp.tin(pg_temp.v('ql'), 'Điều chỉnh giảm%000%') = 0, 'không chép lý do / số tiền';
  assert pg_temp.tin(pg_temp.v('ad'), 'Điều chỉnh giảm%') = 0, 'người ghi không tự nhận';
  assert (select gap from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and noi_dung like 'Sự cố ảnh hưởng tiền%') is true
     and pg_temp.tin(pg_temp.v('ad'), 'Sự cố ảnh hưởng tiền%') = 1, 'sự cố có phí báo người chốt tiền (chạy bằng quyền gốc: không có người làm)';
  assert (select gap from public.thong_bao where nhan_vien_id = pg_temp.v('nv') and noi_dung like 'Xưởng gia hạn%') is true, 'tin 467 gấp';
  assert pg_temp.tin(pg_temp.v('n2'), 'Điều chỉnh%') + pg_temp.tin(pg_temp.v('n2'), 'Sự cố%') + pg_temp.tin(pg_temp.v('x'), 'Điều chỉnh%')
     + pg_temp.tin(pg_temp.v('x'), 'Sự cố%') = 0, 'N2 (không quyền tiền), X (HST khác): không nhận tin tiền';
  assert not has_function_privilege('anon', 'public.luu_dot_tt(uuid, jsonb, text)', 'execute')
     and has_function_privilege('authenticated', 'public.luu_dot_tt(uuid, jsonb, text)', 'execute')
     and not has_function_privilege('authenticated', 'public.bao_nguoi_chot_tien(public.ban_ghi, text, boolean)', 'execute')
     and not has_function_privilege('authenticated', 'public.bao_tien_phat_sinh()', 'execute')
     and not has_function_privilege('authenticated', 'public.thong_bao_gap_tien()', 'execute')
     and not has_function_privilege('anon', 'public.sua_chung_tu(uuid, jsonb)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
