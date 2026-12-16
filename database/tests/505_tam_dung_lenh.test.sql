-- Kiểm 505 (+ nhãn 506 trên thẻ SX): tạm dừng lệnh ở deal — chỉ thẻ CÙNG CÔNG TY bị khoá, vật tư dừng, báo phụ trách / quản đốc / người mua;
--   mở lại có lý do; CHÉO CÔNG TY: thẻ ở xưởng B không khoá, không nhãn, quản đốc B không được báo, không bấm được. ROLLBACK.
--   A = công ty bán có xưởng nội bộ · B = xưởng công ty khác (cùng HST) · X = HST khác.
--   01 SALE (A, phụ trách deal) · 02 QĐA (A, quản đốc) · 03 MUA (A, mua hàng) · 04 QĐB (B, quản đốc) · 05 AD (quản trị HST) · 06 X
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005050' || x)::uuid, 'u505' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000505a01', 'h-505', 'H505'), ('30000000-0000-0000-0000-000000505a02', 'h-505x', 'H505X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000505c01', '30000000-0000-0000-0000-000000505a01', 'a505', 'Bán A 505'),
  ('10000000-0000-0000-0000-000000505c02', '30000000-0000-0000-0000-000000505a01', 'b505', 'Xưởng B 505'),
  ('10000000-0000-0000-0000-000000505c03', '30000000-0000-0000-0000-000000505a02', 'x505', 'Khác 505');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000505c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000505c01'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000505c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000505a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005050' || x)::uuid, case when x = '06' then '30000000-0000-0000-0000-000000505a02' else '30000000-0000-0000-0000-000000505a01' end::uuid,
  ('00000000-0000-0000-0000-0000005050' || x)::uuid, 'NV 505-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000505001', '10000000-0000-0000-0000-000000505c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000505002', '10000000-0000-0000-0000-000000505c01', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000505003', '10000000-0000-0000-0000-000000505c01', 'mua_hang', '2024-01-01'),
  ('20000000-0000-0000-0000-000000505004', '10000000-0000-0000-0000-000000505c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000505006', '10000000-0000-0000-0000-000000505c03', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000505a01', '20000000-0000-0000-0000-000000505005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
create function pg_temp.yc(the text) returns text language sql security definer as $$
  select string_agg(trang_thai, ',' order by ten) from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v(the) $$;
create function pg_temp.cb(the text) returns jsonb language sql as $$ select public.canh_bao_lenh(array[pg_temp.v(the)]) -> pg_temp.v(the)::text $$;
grant execute on function pg_temp.so_tb(text, text), pg_temp.yc(text), pg_temp.cb(text) to authenticated;

insert into t values ('a', '10000000-0000-0000-0000-000000505c01'), ('b', '10000000-0000-0000-0000-000000505c02'),
  ('sale', '20000000-0000-0000-0000-000000505001'), ('qda', '20000000-0000-0000-0000-000000505002'), ('mua', '20000000-0000-0000-0000-000000505003'),
  ('qdb', '20000000-0000-0000-0000-000000505004'), ('ad', '20000000-0000-0000-0000-000000505005');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000505a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'crm_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and loai = 'huy' order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_sau', id from public.module_buoc where pipeline_id = (select pipeline_id from public.module_buoc where id = pg_temp.v('sx_dau'))
  and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_huy', id from public.module_buoc where pipeline_id = (select pipeline_id from public.module_buoc where id = pg_temp.v('sx_dau'))
  and loai = 'huy' order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('b') and module_id = pg_temp.v('crm');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000505b01', '30000000-0000-0000-0000-000000505a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Bếp chị Năm', pg_temp.v('sale'), pg_temp.v('sale')),
  ('50000000-0000-0000-0000-000000505b02', '30000000-0000-0000-0000-000000505a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Bếp anh Sáu', pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal1', '50000000-0000-0000-0000-000000505b01'), ('deal2', '50000000-0000-0000-0000-000000505b02');
do $$ begin assert pg_temp.v('sx_sau') is not null and pg_temp.v('sx_huy') is not null and pg_temp.v('crm_huy') is not null, 'thiếu cột thử'; end $$;

-- deal1 → xưởng nội bộ A (cùng công ty) · deal2 → xưởng B (công ty khác)
select pg_temp.la('00000000-0000-0000-0000-000000505001');
do $$ begin
  insert into t values ('sx1', public.tao_the_san_xuat(pg_temp.v('deal1'), pg_temp.v('a'),
    jsonb_build_object('ngay_lap', '2027-06-15', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('sx2', public.tao_the_san_xuat(pg_temp.v('deal2'), pg_temp.v('b'),
    jsonb_build_object('ngay_lap', '2027-06-20', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000505005');
do $$ begin
  perform public.tao_yeu_cau_vat_tu(pg_temp.v('sx1'), '[{"ten": "MDF", "so_luong": 3}, {"ten": "Bản lề", "so_luong": 10}]');
  perform public.tao_yeu_cau_vat_tu(pg_temp.v('sx2'), '[{"ten": "Kính", "so_luong": 4}]');
end $$;
reset role;
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('mua'), pg_temp.v('qda'), pg_temp.v('qdb'));

-- ── 1. Kiểm đầu vào, quyền ──
select pg_temp.la('00000000-0000-0000-0000-000000505001');
do $$ begin
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('deal1'), 'khac')) = 'Chọn lý do tạm dừng', 'bắt lý do hợp lệ';
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('sx1'), 'cho_coc')) like 'Cần quyền%' or
         pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('sx1'), 'cho_coc')) = 'Tạm dừng lệnh bấm ở deal', 'chỉ bấm ở deal';
  assert pg_temp.loi(format('select public.mo_lai_lenh(%L, %L)', pg_temp.v('deal1'), 'Khách chuyển cọc')) = 'Lệnh của deal này không tạm dừng', 'chưa dừng thì không mở';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000505004');   -- QĐ xưởng B
do $$ begin
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('deal1'), 'cho_coc')) like 'Cần quyền%', 'CHÉO: quản đốc B không dừng deal của A';
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('deal2'), 'cho_coc')) like 'Cần quyền%', 'CHÉO: quản đốc B không dừng deal giao cho mình';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000505006');   -- HST khác
do $$ begin
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('deal1'), 'cho_coc')) like 'Cần quyền%', 'HST khác không dừng';
  assert public.canh_bao_lenh(array[pg_temp.v('deal1'), pg_temp.v('sx1')]) = '{}', 'HST khác không đọc nhãn';
end $$;

-- ── 2. Sale dừng deal1 (chờ cọc) và deal2 (khách hoãn) ──
select pg_temp.la('00000000-0000-0000-0000-000000505001');
do $$ begin
  perform public.tam_dung_lenh(pg_temp.v('deal1'), 'cho_coc', 'Khách hẹn thứ Hai chuyển cọc');
  perform public.tam_dung_lenh(pg_temp.v('deal2'), 'khach_hoan', null);
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('deal1'), 'bot')) = 'Lệnh của deal này đang tạm dừng', 'không dừng hai lần';
  assert pg_temp.cb('deal1') -> 'tam_dung' ->> 'ten' = 'Chờ cọc' and pg_temp.cb('deal1') -> 'tam_dung' ->> 'ghi_chu' = 'Khách hẹn thứ Hai chuyển cọc', 'nhãn trên deal';
end $$;
reset role;
do $$ begin
  assert public.the_khoa_do_deal(pg_temp.v('sx1')) = 'tam_dung', 'thẻ SX cùng công ty bị khoá';
  assert public.the_khoa_do_deal(pg_temp.v('sx2')) is null, 'CHÉO: thẻ ở xưởng B không khoá';
  assert pg_temp.yc('sx1') = 'tam_dung,tam_dung', 'vật tư chờ mua → tạm dừng: ' || pg_temp.yc('sx1');
  assert pg_temp.yc('sx2') = 'cho_mua', 'CHÉO: vật tư ở B giữ nguyên';
  assert pg_temp.so_tb('qda', 'Tạm dừng %Bếp chị Năm%: Chờ cọc (Khách hẹn thứ Hai chuyển cọc) — lệnh sản xuất #%dừng làm%') = 1, 'báo quản đốc A';
  assert pg_temp.so_tb('mua', 'Có cập nhật mới ở [Sản xuất #1]') = 1 and pg_temp.so_tb('mua', '%Bếp chị Năm%') = 0, 'báo người mua: không xem được thẻ → chỉ mã thẻ (PII-4; kỳ vọng cũ: câu đầy đủ "Tạm dừng … tạm dừng 2 yêu cầu vật tư chưa mua")';
  assert pg_temp.so_tb('qdb', '%Tạm dừng%') = 0 and pg_temp.so_tb('sale', '%Tạm dừng%') = 0, 'CHÉO: không báo quản đốc B; không báo chính mình';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('sx_sau'), pg_temp.v('sx1'))) like 'Lệnh đang tạm dừng (Chờ cọc)%',
    'thẻ dừng không chuyển cột';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('sx_sau'), pg_temp.v('sx2'))) is null, 'CHÉO: thẻ ở B chuyển cột được';
  assert exists (select 1 from public.nhat_ky where bang = 'tam_dung_lenh' and ban_ghi_id = pg_temp.v('deal1')::text and hanh_dong = 'INSERT'), 'nhật ký dừng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000505005');
do $$ begin
  assert pg_temp.loi(format('select public.tao_yeu_cau_vat_tu(%L, %L)', pg_temp.v('sx1'), '[{"ten": "Keo", "so_luong": 1}]')) like 'Lệnh đang tạm dừng%',
    'thẻ dừng không thêm vật tư';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000505002');   -- QĐ A thấy nhãn trên thẻ của mình
do $$ begin
  assert pg_temp.cb('sx1') -> 'tam_dung' ->> 'ly_do' = 'cho_coc', 'nhãn Tạm dừng trên thẻ SX cùng công ty: ' || coalesce(pg_temp.cb('sx1')::text, 'null');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000505004');   -- QĐ B: thẻ của B không có nhãn (khác công ty deal)
do $$ begin
  assert pg_temp.cb('sx2') is null, 'CHÉO: thẻ ở B không nhãn tạm dừng';
  assert pg_temp.cb('sx1') is null, 'CHÉO: QĐ B không đọc thẻ của A';
end $$;

-- ── 3. Deal huỷ trong lúc dừng, rồi ra khỏi huỷ: vẫn dừng, vật tư không tự về chờ mua ──
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('crm_huy') where id = pg_temp.v('deal1');
update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = pg_temp.v('deal1');
do $$ begin
  assert public.the_khoa_do_deal(pg_temp.v('sx1')) = 'tam_dung', 'ra khỏi huỷ mà còn tạm dừng → vẫn khoá';
  assert pg_temp.yc('sx1') = 'tam_dung,tam_dung', 'vật tư vẫn tạm dừng: ' || pg_temp.yc('sx1');
end $$;

-- ── 4. Mở lại có lý do ──
select pg_temp.la('00000000-0000-0000-0000-000000505001');
do $$ begin
  assert pg_temp.loi(format('select public.mo_lai_lenh(%L, %L)', pg_temp.v('deal1'), ' x ')) like 'Ghi lý do mở lại%', 'bắt lý do mở lại';
  perform public.mo_lai_lenh(pg_temp.v('deal1'), 'Kế toán báo đã nhận cọc');
  assert pg_temp.cb('deal1') is null, 'hết nhãn trên deal';
end $$;
reset role;
do $$ begin
  assert public.the_khoa_do_deal(pg_temp.v('sx1')) is null, 'mở lại → hết khoá';
  assert pg_temp.yc('sx1') = 'cho_mua,cho_mua', 'vật tư về chờ mua: ' || pg_temp.yc('sx1');
  assert pg_temp.so_tb('qda', 'Mở lại %Bếp chị Năm% (đã dừng: Chờ cọc) — Kế toán báo đã nhận cọc — lệnh sản xuất #%làm tiếp được%') = 1, 'báo quản đốc mở lại';
  assert pg_temp.so_tb('mua', 'Có cập nhật mới ở [Sản xuất #1]') = 2 and pg_temp.so_tb('mua', '%Bếp chị Năm%') = 0, 'báo người mua mua lại: thêm một bản che chỉ mã (PII-4; kỳ vọng cũ: câu "Mở lại … 2 yêu cầu vật tư … chờ mua lại" đầy đủ)';
  assert (select ly_do_mo from public.tam_dung_lenh where deal_id = pg_temp.v('deal1')) = 'Kế toán báo đã nhận cọc', 'lưu lịch sử';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('sx_sau'), pg_temp.v('sx1'))) is null, 'chuyển cột lại được';
end $$;

-- ── 5. Dừng rồi deal huỷ, mở lại lệnh khi deal còn huỷ: vật tư vẫn dừng (khoá 468) ──
select pg_temp.la('00000000-0000-0000-0000-000000505001');
do $$ begin perform public.tam_dung_lenh(pg_temp.v('deal1'), 'huy', 'Khách nói sẽ huỷ'); end $$;
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('crm_huy') where id = pg_temp.v('deal1');
select pg_temp.la('00000000-0000-0000-0000-000000505001');
do $$ begin
  assert pg_temp.loi(format('select public.tam_dung_lenh(%L, %L)', pg_temp.v('deal2'), 'bot')) = 'Lệnh của deal này đang tạm dừng', 'deal2 vẫn dừng';
  perform public.mo_lai_lenh(pg_temp.v('deal1'), 'Khách huỷ thật, dọn thẻ');
end $$;
reset role;
do $$ begin
  assert public.the_khoa_do_deal(pg_temp.v('sx1')) = 'huy', 'deal còn huỷ → vẫn khoá huỷ';
  assert pg_temp.yc('sx1') = 'tam_dung,tam_dung', 'vật tư không về chờ mua khi deal còn huỷ: ' || pg_temp.yc('sx1');
  assert not has_function_privilege('anon', 'public.tam_dung_lenh(uuid, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.mo_lai_lenh(uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.canh_bao_lenh(uuid[])', 'execute'), 'anon';
  assert not has_function_privilege('authenticated', 'public.bao_tam_dung_lenh(public.ban_ghi, boolean, text)', 'execute')
     and not has_function_privilege('authenticated', 'public.deal_cho_tam_dung(uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.canh_bao_the(uuid)', 'execute'), 'hàm nội bộ không cho client';
  assert not has_table_privilege('authenticated', 'public.tam_dung_lenh', 'select'), 'bảng chỉ qua hàm';
end $$;

rollback;
