-- Kiểm 295: Sale tự đổi xưởng / phân loại khi xưởng chưa tiếp nhận — đổi tại chỗ (giữ mã thẻ, liên kết deal), sang công ty + pipeline loại mới,
--   phụ trách = người mặc định xưởng mới, bộ việc sinh lại theo loại mới, người xưởng cũ ra, báo cả hai bên; chặn khi đã tiếp nhận / thiếu lý do /
--   không đổi gì / loại lạ / không có quyền bàn giao; chỉ đổi loại thì giữ xưởng + phụ trách. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE · 02 QĐ xưởng A · 03 QĐ xưởng B · 04 QT (quản trị HST)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002950' || x)::uuid, 'u295' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000295a01', 'h-295', 'H295');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000295c01', '30000000-0000-0000-0000-000000295a01', 'ban295', 'Bán 295'),
  ('10000000-0000-0000-0000-000000295c02', '30000000-0000-0000-0000-000000295a01', 'xa295', 'Xưởng A 295'),
  ('10000000-0000-0000-0000-000000295c03', '30000000-0000-0000-0000-000000295a01', 'xb295', 'Xưởng B 295');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000295c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000295c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000295c03'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000295a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002950' || x)::uuid, '30000000-0000-0000-0000-000000295a01', ('00000000-0000-0000-0000-0000002950' || x)::uuid, 'NV 295-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000295001', '10000000-0000-0000-0000-000000295c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000295002', '10000000-0000-0000-0000-000000295c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000295003', '10000000-0000-0000-0000-000000295c03', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000295004', '10000000-0000-0000-0000-000000295c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000295a01', '20000000-0000-0000-0000-000000295004');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns text language sql as $$ select to_char((now() at time zone 'Asia/Ho_Chi_Minh')::date + n, 'YYYY-MM-DD') $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.viec(k text) returns text language sql security definer as $$
  select string_agg(tieu_de, ', ' order by tieu_de) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v(k) $$;
insert into t values ('ban', '10000000-0000-0000-0000-000000295c01'), ('xa', '10000000-0000-0000-0000-000000295c02'), ('xb', '10000000-0000-0000-0000-000000295c03'),
  ('sale', '20000000-0000-0000-0000-000000295001'), ('qda', '20000000-0000-0000-0000-000000295002'), ('qdb', '20000000-0000-0000-0000-000000295003');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xa', 'xb'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000295a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong order by thu_tu limit 1;
-- người mặc định cột bắt đầu: QĐ A ở Xưởng A, QĐ B ở Xưởng B
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values
  (pg_temp.v('sx_dau'), pg_temp.v('xa'), pg_temp.v('qda'), 1), (pg_temp.v('sx_dau'), pg_temp.v('xb'), pg_temp.v('qdb'), 1);
-- hai deal đã chốt
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
select ('50000000-0000-0000-0000-000000295b0' || n)::uuid, '30000000-0000-0000-0000-000000295a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), n, 'Deal 295-' || n,
       pg_temp.v('sale'), pg_temp.v('sale'), now() from generate_series(1, 2) n;
insert into t values ('d1', '50000000-0000-0000-0000-000000295b01'), ('d2', '50000000-0000-0000-0000-000000295b02');

-- QT: pipeline riêng Xưởng B · Cửa; bộ việc tự động Sản xuất theo loại (Tủ bếp / Cửa)
select pg_temp.la('00000000-0000-0000-0000-000000295004');
do $$ declare v_ma text := (select ma_chuan from public.module_buoc where id = pg_temp.v('sx_dau')); begin
  insert into t values ('pl_cua_b', public.tao_pipeline(pg_temp.v('san_xuat'), pg_temp.v('xb'), null, null, 'Cửa'));
  -- 546: bộ có phân loại phải thuộc công ty → mỗi xưởng một bộ
  insert into t values ('bo_tb', public.luu_viec_bo(pg_temp.v('san_xuat'), null, jsonb_build_object('ten', 'TB', 'loai', 'chung', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('xa'), 'phan_loai', 'Tủ bếp')));
  insert into t values ('bo_cua', public.luu_viec_bo(pg_temp.v('san_xuat'), null, jsonb_build_object('ten', 'CUA', 'loai', 'chung', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('xa'), 'phan_loai', 'Cửa')));
  insert into t values ('bo_cua_b', public.luu_viec_bo(pg_temp.v('san_xuat'), null, jsonb_build_object('ten', 'CUA B', 'loai', 'chung', 'mac_dinh', true, 'cong_ty_id', pg_temp.v('xb'), 'phan_loai', 'Cửa')));
  perform public.luu_viec_mau(pg_temp.v('san_xuat'), null, jsonb_build_object('bo_id', pg_temp.v('bo_tb'), 'ma_chuan', v_ma, 'tieu_de', 'Đo tủ bếp'));
  perform public.luu_viec_mau(pg_temp.v('san_xuat'), null, jsonb_build_object('bo_id', pg_temp.v('bo_cua'), 'ma_chuan', v_ma, 'tieu_de', 'Đo cửa'));
  perform public.luu_viec_mau(pg_temp.v('san_xuat'), null, jsonb_build_object('bo_id', pg_temp.v('bo_cua_b'), 'ma_chuan', v_ma, 'tieu_de', 'Đo cửa'));
end $$;
reset role;
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu)
select id, pg_temp.v('xb'), pg_temp.v('qdb'), 1 from public.module_buoc where pipeline_id = pg_temp.v('pl_cua_b') and loai = 'bat_dau' on conflict do nothing;

-- Sale bàn giao nhầm: deal 1 sang Xưởng A loại Tủ bếp (đúng: Xưởng B, Cửa); deal 2 Xưởng A Tủ bếp (đúng: Cửa)
select pg_temp.la('00000000-0000-0000-0000-000000295001');
do $$ begin
  insert into t values ('sx1', public.tao_the_san_xuat(pg_temp.v('d1'), pg_temp.v('xa'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('sx2', public.tao_the_san_xuat(pg_temp.v('d2'), pg_temp.v('xa'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
do $$ begin
  assert pg_temp.viec('sx1') = 'Đo tủ bếp' and (pg_temp.bg('sx1')).phu_trach_id = pg_temp.v('qda'), 'trước: Xưởng A, bộ Tủ bếp, QĐ A';
end $$;

-- ── chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000295003');
do $$ begin
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('xb'), 'Nhầm xưởng')) like 'Cần quyền "Bàn giao%', 'QĐ xưởng không có quyền bàn giao deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000295001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('xb'), ' ')) = 'Ghi lý do đổi', 'bắt lý do';
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, null, %L, %L)', pg_temp.v('d1'), 'Tủ bếp', 'Không đổi')) = 'Chưa đổi xưởng hay phân loại', 'không đổi gì';
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, null, %L, %L)', pg_temp.v('d1'), 'Xe', 'Loại lạ')) = 'Phân loại không có trong trường "Phân loại"', 'loại lạ';
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d1'), '10000000-0000-0000-0000-000000999999', 'Công ty lạ'))
    = 'Công ty này chưa dùng module Sản xuất', 'công ty không có Sản xuất';
end $$;

-- ── deal 1: đổi Xưởng A Tủ bếp → Xưởng B Cửa ──
-- mốc trước thao tác: số dòng thong_bao và số gói realtime của người xưởng cũ (soát vòng 1: "không báo" = KHÔNG phát sinh dòng / gói nào, mọi nội dung)
reset role;
create temp table moc (k text primary key, tb bigint not null, rt bigint not null);
insert into moc select 'qda', (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qda')), (select count(*) from realtime.messages where topic = 'nv:' || pg_temp.v('qda'));
select pg_temp.la('00000000-0000-0000-0000-000000295001');
do $$ begin
  assert public.doi_ban_giao_sx(pg_temp.v('d1'), pg_temp.v('xb'), 'Cửa', 'Nhầm xưởng và loại') = pg_temp.v('sx1'), 'giữ mã thẻ';
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx1')).cong_ty_id = pg_temp.v('xb') and (pg_temp.bg('sx1')).so = 1, 'sang Xưởng B, số thẻ mới';
  assert (select pipeline_id from public.module_buoc where id = (pg_temp.bg('sx1')).buoc_id) = pg_temp.v('pl_cua_b'), 'pipeline Xưởng B · Cửa';
  assert (pg_temp.bg('sx1')).phu_trach_id = pg_temp.v('qdb'), 'phụ trách = người mặc định Xưởng B';
  assert public.phan_loai_the(pg_temp.v('sx1')) = 'Cửa', 'phân loại mới';
  assert pg_temp.viec('sx1') = 'Đo cửa', 'bộ việc sinh lại theo loại mới: ' || coalesce(pg_temp.viec('sx1'), '-');
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('sx1') and nhan_vien_id = pg_temp.v('qda')), 'người xưởng cũ ra';
  assert public.the_sx_cua_deal(pg_temp.v('d1')) = pg_temp.v('sx1'), 'deal vẫn trỏ thẻ';
  assert (pg_temp.bg('sx1')).ngay_lap = pg_temp.ngay(20)::date, 'giữ ngày lắp';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('qda')) = (select tb from moc where k = 'qda')
     and (select count(*) from realtime.messages where topic = 'nv:' || pg_temp.v('qda')) = (select rt from moc where k = 'qda'),
    'xưởng cũ: thẻ đã sang xưởng khác công ty và không còn vai trên thẻ → KHÔNG phát sinh dòng / gói nào trong thao tác, mọi nội dung (PII-4 bỏ tin; kỳ vọng cũ: báo = 1)';
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('sx1') and nhan_vien_id = pg_temp.v('qdb') and noi_dung like 'Sale đổi bàn giao%') = 1, 'báo xưởng mới (một lần)';
end $$;

-- ── đã tiếp nhận thì chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000295003');
do $$ begin perform public.tiep_nhan_the(pg_temp.v('sx1')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000295001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_ban_giao_sx(%L, %L, null, %L)', pg_temp.v('d1'), pg_temp.v('xa'), 'Đổi lại')) like 'Xưởng đã tiếp nhận lệnh%', 'chặn sau tiếp nhận';
end $$;

-- ── deal 2: chỉ đổi loại (cùng Xưởng A) → giữ xưởng, số thẻ, phụ trách; bộ việc theo loại mới ──
do $$ begin perform public.doi_ban_giao_sx(pg_temp.v('d2'), null, 'Cửa', 'Nhầm loại'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx2')).cong_ty_id = pg_temp.v('xa') and (pg_temp.bg('sx2')).so = 2 and (pg_temp.bg('sx2')).phu_trach_id = pg_temp.v('qda'), 'giữ xưởng, số, phụ trách';
  assert public.phan_loai_the(pg_temp.v('sx2')) = 'Cửa' and pg_temp.viec('sx2') = 'Đo cửa', 'loại + việc mới: ' || coalesce(pg_temp.viec('sx2'), '-');
end $$;

rollback;
