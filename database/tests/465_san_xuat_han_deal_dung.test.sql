-- Kiểm 465–468 (báo cáo thử bốn vai, mục 4: #9, #13 phần cùng công ty, #14 cảnh báo, #16 báo Sale, #19, #20). ROLLBACK.
--   A = công ty bán có xưởng nội bộ (CRM + Sản xuất) · B = xưởng công ty khác (CHÉO CÔNG TY: thẻ ở B không bị khoá / dừng mua).
--   01 SALE (A, nhân viên, phụ trách deal) · 02 QĐA (A, quản đốc xưởng) · 03 MUA (A, mua hàng) · 04 QĐB (B, quản đốc xưởng)
--   05 AD (quản trị HST) · 06 X (HST khác).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004650' || x)::uuid, 'u465' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000465a01', 'h-465', 'H465'), ('30000000-0000-0000-0000-000000465a02', 'h-465x', 'H465X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000465c01', '30000000-0000-0000-0000-000000465a01', 'a465', 'Bán A 465'),
  ('10000000-0000-0000-0000-000000465c02', '30000000-0000-0000-0000-000000465a01', 'b465', 'Xưởng B 465'),
  ('10000000-0000-0000-0000-000000465c03', '30000000-0000-0000-0000-000000465a02', 'x465', 'Khác 465');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000465c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000465c01'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000465c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000465a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004650' || x)::uuid, case when x = '06' then '30000000-0000-0000-0000-000000465a02' else '30000000-0000-0000-0000-000000465a01' end::uuid,
  ('00000000-0000-0000-0000-0000004650' || x)::uuid, 'NV 465-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000465001', '10000000-0000-0000-0000-000000465c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000465002', '10000000-0000-0000-0000-000000465c01', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000465003', '10000000-0000-0000-0000-000000465c01', 'mua_hang', '2024-01-01'),
  ('20000000-0000-0000-0000-000000465004', '10000000-0000-0000-0000-000000465c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000465006', '10000000-0000-0000-0000-000000465c03', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000465a01', '20000000-0000-0000-0000-000000465005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
create function pg_temp.the(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
create function pg_temp.yc(the text) returns text language sql security definer as $$
  select string_agg(trang_thai, ',' order by ten) from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v(the) $$;
grant execute on function pg_temp.so_tb(text, text), pg_temp.yc(text) to authenticated;

insert into t values ('a', '10000000-0000-0000-0000-000000465c01'), ('b', '10000000-0000-0000-0000-000000465c02'),
  ('sale', '20000000-0000-0000-0000-000000465001'), ('qda', '20000000-0000-0000-0000-000000465002'), ('mua', '20000000-0000-0000-0000-000000465003'),
  ('qdb', '20000000-0000-0000-0000-000000465004'), ('ad', '20000000-0000-0000-0000-000000465005');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000465a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'crm_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and loai = 'huy' order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- deal thử coi như đã chốt
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_sau', id from public.module_buoc where pipeline_id = (select pipeline_id from public.module_buoc where id = pg_temp.v('sx_dau'))
  and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_huy', id from public.module_buoc where pipeline_id = (select pipeline_id from public.module_buoc where id = pg_temp.v('sx_dau'))
  and loai = 'huy' order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('b') and module_id = pg_temp.v('crm');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, han_chot) values
  ('50000000-0000-0000-0000-000000465b01', '30000000-0000-0000-0000-000000465a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Bếp chị Một', pg_temp.v('sale'), pg_temp.v('sale'), '2026-12-05'),
  ('50000000-0000-0000-0000-000000465b02', '30000000-0000-0000-0000-000000465a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Bếp anh Hai', pg_temp.v('sale'), pg_temp.v('sale'), '2027-08-20'),
  ('50000000-0000-0000-0000-000000465b03', '30000000-0000-0000-0000-000000465a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 3, 'Bếp cô Ba', pg_temp.v('sale'), pg_temp.v('sale'), null);
insert into t values ('deal1', '50000000-0000-0000-0000-000000465b01'), ('deal2', '50000000-0000-0000-0000-000000465b02'), ('deal3', '50000000-0000-0000-0000-000000465b03');
do $$ begin
  assert pg_temp.v('sx_sau') is not null and pg_temp.v('sx_huy') is not null and pg_temp.v('crm_huy') is not null, 'thiếu cột thử';
  assert (select so_ngay_truoc_lap from public.module_buoc where id = pg_temp.v('sx_dau')) is null, 'cột đầu Sản xuất chưa cài số ngày trước lắp';
end $$;

-- ══ 466 #19 + #20: SALE bàn giao ══
select pg_temp.la('00000000-0000-0000-0000-000000465001');
do $$ begin
  -- deal1 → xưởng nội bộ A, cột đầu chưa có người mặc định; lắp T3 15/06/2027 → hoàn thiện CN 13/06 lùi về T7 12/06
  insert into t values ('sx1', public.tao_the_san_xuat(pg_temp.v('deal1'), pg_temp.v('a'),
    jsonb_build_object('ngay_lap', '2027-06-15', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  -- deal3 → xưởng công ty B (không người mặc định)
  insert into t values ('sx3', public.tao_the_san_xuat(pg_temp.v('deal3'), pg_temp.v('b'),
    jsonb_build_object('ngay_lap', '2027-06-15', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('a'), pg_temp.v('qda'), 1);
select pg_temp.la('00000000-0000-0000-0000-000000465001');
do $$ begin
  -- deal2 → A, có người mặc định QĐA; lắp CN 05/09/2027 → 03/09 (lễ) → 02/09 (lễ) → T4 01/09
  insert into t values ('sx2', public.tao_the_san_xuat(pg_temp.v('deal2'), pg_temp.v('a'),
    jsonb_build_object('ngay_lap', '2027-09-05', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
do $$ declare s public.ban_ghi; begin
  s := pg_temp.the('sx1');
  assert s.phu_trach_id is null, 'K13: Sale cùng công ty xưởng KHÔNG thành phụ trách thẻ SX';
  assert s.ngay_xong_kh = '2027-06-12' and s.han_chot = '2027-06-12', 'K19: hoàn thiện lùi Chủ nhật, hạn cột = hoàn thiện (không chép hạn deal 05/12): ' || s.ngay_xong_kh || ' / ' || s.han_chot;
  assert pg_temp.so_tb('qda', 'Lệnh sản xuất mới%chưa có người phụ trách%') = 1, 'báo quản đốc A khi thẻ chưa có phụ trách';
  assert pg_temp.so_tb('sale', 'Lệnh sản xuất mới%') = 0, 'Sale không nhận lệnh như người phụ trách';
  s := pg_temp.the('sx2');
  assert s.phu_trach_id = pg_temp.v('qda'), 'phụ trách = người mặc định cột đầu';
  assert s.ngay_xong_kh = '2027-09-01' and s.han_chot = '2027-09-01', 'hoàn thiện lùi qua hai ngày lễ Quốc khánh: ' || s.ngay_xong_kh;
  s := pg_temp.the('sx3');
  assert s.phu_trach_id is null and s.cong_ty_id = pg_temp.v('b'), 'thẻ ở xưởng B không phụ trách';
  assert pg_temp.so_tb('qdb', 'Lệnh sản xuất mới%chưa có người phụ trách%') = 1, 'báo quản đốc B';
  assert pg_temp.so_tb('qda', 'Lệnh sản xuất mới%Bếp cô Ba%') = 0, 'quản đốc A không nhận tin thẻ ở B';
end $$;

-- ══ 466 #20 + #14: dời ngày lắp, xem trước ══
select pg_temp.la('00000000-0000-0000-0000-000000465001');
do $$ declare v jsonb; x jsonb; begin
  v := public.xem_truoc_ngay_lap(pg_temp.v('deal1'), '2027-06-22');
  x := v -> 'the' -> 0;
  assert x ->> 'ngay_xong_moi' = '2027-06-19' and x ->> 'han_moi' = '2027-06-19' and not (x ->> 'som_hon_xuong')::boolean,
    'xem trước dời muộn: hoàn thiện CN 20/06 lùi T7 19/06, hạn theo, không đỏ: ' || x::text;
  perform public.dat_ngay_lap(pg_temp.v('deal1'), '2027-06-22', 'Khách đi vắng', 'khach');
  v := public.xem_truoc_ngay_lap(pg_temp.v('deal1'), '2027-06-20');
  assert (v -> 'the' -> 0 ->> 'som_hon_xuong')::boolean, 'C5: lắp 20/06 < hoàn thiện 19/06 + 2 → đỏ: ' || v::text;
  v := public.xem_truoc_ngay_lap(pg_temp.v('deal1'), '2027-06-29');
  assert not (v -> 'the' -> 0 ->> 'som_hon_xuong')::boolean, 'lắp muộn hơn không đỏ';
end $$;
reset role;
do $$ declare s public.ban_ghi; begin
  s := pg_temp.the('sx1');
  assert s.ngay_lap = '2027-06-22' and s.ngay_xong_kh = '2027-06-19' and s.han_chot = '2027-06-19', 'dat_ngay_lap: hoàn thiện + hạn cột đổi theo: ' || s.han_chot;
  assert pg_temp.so_tb('sale', 'Xưởng gia hạn%') = 0, 'dời ngày lắp không phải xưởng gia hạn';
end $$;

-- ══ 465 #9: gia hạn theo phát sinh trên thẻ Sản xuất (sự cố xưởng) ══
select pg_temp.la('00000000-0000-0000-0000-000000465005');
do $$ declare v jsonb; begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('san_xuat'), '[{"ten": "Sự cố xưởng", "co_phi": false}]');
  insert into t select 'ps', public.ghi_phat_sinh(pg_temp.v('sx2'), jsonb_build_object('loai_id',
    (select id from public.module_phat_sinh_loai where module_id = pg_temp.v('san_xuat') and ten = 'Sự cố xưởng'), 'ghi_chu', 'Cắt sai cánh', 'so_ngay_han', 2));
  assert pg_temp.loi(format('select public.gia_han_theo_phat_sinh(%L, null, %L)', pg_temp.v('ps'), array[pg_temp.v('sx2')])) = 'Chọn bên gây trễ', 'bắt chọn bên';
  v := public.gia_han_theo_phat_sinh(pg_temp.v('ps'), 'noi_bo', array[pg_temp.v('sx2'), pg_temp.v('deal2'), pg_temp.v('deal1')]);
  assert v ->> pg_temp.v('sx2')::text = 'ok' and v ->> pg_temp.v('deal2')::text = 'ok', 'gia hạn thẻ trong chuỗi: ' || v::text;
  assert v ->> pg_temp.v('deal1')::text = 'Thẻ không thuộc chuỗi của phát sinh này', 'thẻ ngoài chuỗi không gia hạn';
  assert pg_temp.loi(format('select public.gia_han_theo_phat_sinh(%L, %L, %L)', pg_temp.v('ps'), 'khach', array[pg_temp.v('sx2')])) like 'Phát sinh này đã gia hạn lúc %',
    'mỗi phát sinh một lần';
end $$;
reset role;
do $$ begin
  assert (pg_temp.the('sx2')).han_chot = '2027-09-03' and (pg_temp.the('deal2')).han_chot = '2027-08-22' and (pg_temp.the('deal1')).han_chot = '2026-12-05',
    'hạn +2 ngày đúng thẻ';
  assert (select gia_han_ben from public.ban_ghi_phat_sinh where id = pg_temp.v('ps')) = 'noi_bo', 'ghi bên gây trễ người chọn';
  assert pg_temp.so_tb('sale', 'Xưởng gia hạn%') = 0, 'hạn mới 03/09 chưa qua ngày lắp 05/09: không báo';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000465006');
do $$ begin
  assert pg_temp.loi(format('select public.gia_han_theo_phat_sinh(%L, %L, %L)', pg_temp.v('ps'), 'khach', array[pg_temp.v('sx2')])) like 'Cần quyền sửa thẻ%',
    'CHÉO: HST khác không gia hạn được';
end $$;
reset role;

-- ══ 467 #16: xưởng gia hạn qua ngày lắp → báo Sale ══
select pg_temp.la('00000000-0000-0000-0000-000000465005');
do $$ begin
  perform public.sua_ban_ghi(pg_temp.v('sx2'), jsonb_build_object('han_chot', '2027-09-08', 'ly_do', 'Thiếu ván MDF', 'ben_tre', 'noi_bo'));
end $$;
reset role;
do $$ begin
  assert pg_temp.so_tb('sale', 'Xưởng gia hạn%08/09/2027, sau ngày lắp 05/09/2027%Bếp anh Hai%Thiếu ván MDF%') = 1, 'Sale nhận tin gia hạn qua ngày lắp';
  assert pg_temp.so_tb('qda', 'Xưởng gia hạn%') = 0, 'chỉ Sale (phụ trách deal) nhận';
end $$;

-- ══ 468 #13: deal huỷ / xoá sau bàn giao ══
select pg_temp.la('00000000-0000-0000-0000-000000465005');
do $$ begin
  perform public.tao_yeu_cau_vat_tu(pg_temp.v('sx1'), '[{"ten": "MDF", "so_luong": 3}, {"ten": "Bản lề", "so_luong": 10}]');
  perform public.tao_yeu_cau_vat_tu(pg_temp.v('sx3'), '[{"ten": "Kính", "so_luong": 4}]');
end $$;
reset role;
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('mua'), pg_temp.v('qda'), pg_temp.v('qdb'));
insert into t select 'yc_banle', id from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('sx1') and ten = 'Bản lề';
update public.ban_ghi set buoc_id = pg_temp.v('crm_huy') where id = pg_temp.v('deal1');   -- deal1 (cùng công ty xưởng A) sang huỷ
update public.ban_ghi set da_xoa_luc = now() where id = pg_temp.v('deal3');                  -- deal3 (thẻ ở xưởng B) bị xoá
do $$ begin
  assert public.the_khoa_do_deal(pg_temp.v('sx1')) = 'huy', 'thẻ SX cùng công ty bị khoá';
  assert public.the_khoa_do_deal(pg_temp.v('sx3')) is null, 'CHÉO: thẻ ở xưởng B không khoá';
  assert public.the_khoa_do_deal(pg_temp.v('sx2')) is null, 'deal khác không ảnh hưởng';
  assert pg_temp.yc('sx1') = 'tam_dung,tam_dung', 'yêu cầu chưa mua → tạm dừng: ' || pg_temp.yc('sx1');
  assert pg_temp.yc('sx3') = 'cho_mua', 'CHÉO: yêu cầu ở xưởng B giữ nguyên';
  assert pg_temp.so_tb('mua', 'Có cập nhật mới ở [Sản xuất #1]') = 1 and pg_temp.so_tb('mua', '%Bếp chị Một%') = 0, 'báo người mua: không xem được thẻ → chỉ mã thẻ, không tên khách (PII-4; kỳ vọng cũ: câu đầy đủ "Thua / huỷ — tạm dừng 2 yêu cầu vật tư chưa mua")';
  assert pg_temp.so_tb('qda', '%Bếp chị Một%chưa có người phụ trách, đang khoá%') = 1, 'báo quản đốc khi thẻ chưa có phụ trách';
  assert pg_temp.so_tb('qdb', '%đang khoá%') = 0, 'CHÉO: không báo khoá thẻ ở B';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('sx_sau'), pg_temp.v('sx1'))) like 'Deal gốc đã Thua / huỷ — thẻ đang khoá%',
    'thẻ khoá không chuyển cột';
  assert pg_temp.loi(format('update public.ban_ghi set buoc_id = %L where id = %L', pg_temp.v('sx_sau'), pg_temp.v('sx3'))) is null, 'CHÉO: thẻ ở B chuyển cột được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000465005');
do $$ begin
  assert pg_temp.loi(format('select public.tao_yeu_cau_vat_tu(%L, %L)', pg_temp.v('sx1'), '[{"ten": "Keo", "so_luong": 1}]')) like 'Deal gốc đã huỷ / bị xoá — thẻ đang khoá%',
    'thẻ khoá không thêm yêu cầu vật tư';
  perform public.huy_yeu_cau_vat_tu(pg_temp.v('yc_banle'), 'Khách huỷ đơn');
end $$;
reset role;
do $$ begin
  assert pg_temp.yc('sx1') = 'huy,tam_dung', 'huỷ được yêu cầu tạm dừng: ' || pg_temp.yc('sx1');
  -- deal mở lại → hết khoá, yêu cầu tạm dừng về chờ mua, báo người mua
  update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = pg_temp.v('deal1');
  assert public.the_khoa_do_deal(pg_temp.v('sx1')) is null, 'deal mở lại → hết khoá';
  assert pg_temp.yc('sx1') = 'huy,cho_mua', 'tạm dừng → chờ mua';
  assert pg_temp.so_tb('mua', 'Có cập nhật mới ở [Sản xuất #1]') = 2 and pg_temp.so_tb('mua', '%Bếp chị Một%') = 0, 'báo người mua mua lại: thêm một bản che chỉ mã (PII-4; kỳ vọng cũ: câu "đã mở lại — 1 yêu cầu vật tư … chờ mua lại" đầy đủ)';
  -- thẻ khoá vẫn sang được cột Huỷ
  update public.ban_ghi set buoc_id = pg_temp.v('crm_huy') where id = pg_temp.v('deal1');
  update public.ban_ghi set buoc_id = pg_temp.v('sx_huy') where id = pg_temp.v('sx1');
  assert (pg_temp.the('sx1')).buoc_id = pg_temp.v('sx_huy'), 'thẻ khoá chuyển sang Huỷ được';
end $$;

rollback;
