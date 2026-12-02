-- Kiểm 440: cờ gấp theo nội dung tin (gui_thong_bao giữ chữ ký cũ, nơi gọi không đổi); thong_bao_du_an gom tin của CHÍNH mình theo deal gốc,
--   thẻ Sản xuất về đúng deal, tin không thẻ / deal mình không xem được → "Khác" (không lộ tên deal); lọc theo deal; đánh dấu đã đọc theo nhóm;
--   người A không thấy tin của người B. ROLLBACK.
--   01 SALE (phụ trách D1, công ty Bán) · 02 B (phụ trách D2, công ty Bán) · 03 QĐ xưởng (không ở công ty Bán → không xem được D1).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004400' || x)::uuid, 'u440' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000440a01', 'h-440', 'H440');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000440c01', '30000000-0000-0000-0000-000000440a01', 'ban440', 'Bán 440'),
  ('10000000-0000-0000-0000-000000440c02', '30000000-0000-0000-0000-000000440a01', 'xuong440', 'Xưởng 440');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004400' || x)::uuid, '30000000-0000-0000-0000-000000440a01', ('00000000-0000-0000-0000-0000004400' || x)::uuid, 'NV 440-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000440001', '10000000-0000-0000-0000-000000440c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000440002', '10000000-0000-0000-0000-000000440c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000440003', '10000000-0000-0000-0000-000000440c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000440c01'), ('xuong', '10000000-0000-0000-0000-000000440c02'), ('hst', '30000000-0000-0000-0000-000000440a01'),
  ('sale', '20000000-0000-0000-0000-000000440001'), ('b', '20000000-0000-0000-0000-000000440002'), ('qd', '20000000-0000-0000-0000-000000440003'),
  ('d1', '50000000-0000-0000-0000-000000440b01'), ('d2', '50000000-0000-0000-0000-000000440b02'), ('s1', '50000000-0000-0000-0000-000000440b11');
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'buoc', b.id from public.module_buoc b join public.module_pipeline p on p.id = b.pipeline_id
  where p.module_id = pg_temp.v('crm') and p.cong_ty_id is null and b.nhom = 'deal' and b.loai = 'thuong' and b.dang_hoat_dong order by b.thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
do $$ begin assert (select count(*) from t where k in ('buoc', 'sx_dau')) = 2, 'thiếu giai đoạn mẫu để dựng test'; end $$;

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  (pg_temp.v('d1'), pg_temp.v('hst'), pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),   1, 'Tủ bếp 440', pg_temp.v('sale'), pg_temp.v('sale')),
  (pg_temp.v('d2'), pg_temp.v('hst'), pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),   2, 'Tủ áo 440',  pg_temp.v('b'),    pg_temp.v('b')),
  (pg_temp.v('s1'), pg_temp.v('hst'), pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'SX 440',     pg_temp.v('qd'),   pg_temp.v('qd'));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('d1'), pg_temp.v('s1'), 'tay:san_xuat', null, 'tom_tat');
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('sale'), pg_temp.v('b'), pg_temp.v('qd'));

-- ── 1. Cờ gấp: gui_thong_bao giữ chữ ký 4 tham số; tin gấp theo nội dung, tin thường không ──
do $$ begin
  assert to_regprocedure('public.gui_thong_bao(uuid, uuid, text, uuid)') is not null, 'gui_thong_bao phải giữ chữ ký cũ';
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('b'), x, null) from unnest(array[
    'g1 Việc quá hạn 01/12/2026: Đo đạc — CRM #1',
    'g2 Báo quản lý: thẻ của A quá hạn 3 ngày (hạn 28/11/2026): SX #1',
    'g3 NV A đề nghị đổi hạn SX #1: 01/12/2026 → 05/12/2026 — lý do. Duyệt ở chuông thông báo.',
    'g4 NV A đề nghị dời ngày lắp LĐ #1: 01/12/2026 → 05/12/2026 — lý do. Duyệt ở chuông thông báo.',
    'g5 Việc đang chặn chuyển cột: Đo đạc',
    'k1 Đề nghị đổi hạn SX #1 01/12/2026 → 05/12/2026: đã duyệt bởi NV B',
    'k2 Bạn được giao CRM #1',
    'k3 Ngày giao của SX #1 đổi: 01/12/2026 → 03/12/2026']) x;
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('b'), 'Ngày lắp của LĐ #1 đổi: 01/12/2026 → 03/12/2026', null);
  insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, gap) values (pg_temp.v('hst'), pg_temp.v('b'), 'k9 ép gấp', true);
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('b') and gap) = 7, 'đúng 7 tin gấp (g1–g5, đổi ngày lắp, ép gấp)';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('b') and gap = (noi_dung like 'k_ %' and noi_dung <> 'k9 ép gấp')),
    'tin k1–k3 không gấp, còn lại gấp';
end $$;
delete from public.thong_bao where nhan_vien_id = pg_temp.v('b');

-- Tin thật: SALE có 2 tin của dự án D1 (1 trên thẻ SX, gấp; 1 trên deal) và 1 tin không thẻ; B có 1 tin trên D2; QĐ có 1 tin trên thẻ SX.
do $$ begin
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Dự án Tủ bếp 440: thẻ Sản xuất quá hạn 01/12/2026 — SX 440', pg_temp.v('s1'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Bạn được giao CRM #1', pg_temp.v('d1'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Tin chung không gắn thẻ', null);
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('b'), 'Việc quá hạn 30/11/2026: Đo — bí mật của B', pg_temp.v('d2'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('qd'), 'Ngày lắp của SX 440 đổi: 01/12/2026 → 03/12/2026', pg_temp.v('s1'));
end $$;

-- ── 2. SALE: gom theo dự án, D1 trước (có gấp), Khác cuối; không thấy tin của B ──
select pg_temp.la('00000000-0000-0000-0000-000000440001');
do $$ declare r jsonb := public.thong_bao_du_an(null); begin
  assert jsonb_array_length(r) = 2, format('SALE có 2 nhóm: %s', r);
  assert (r -> 0 ->> 'deal_id')::uuid = pg_temp.v('d1') and r -> 0 ->> 'ten' like '%Tủ bếp 440%', format('nhóm đầu là D1: %s', r -> 0);
  assert (r -> 0 ->> 'chua_doc')::int = 2 and (r -> 0 ->> 'gap')::int = 1, 'D1: 2 chưa đọc, 1 gấp (tin trên thẻ SX về đúng deal gốc)';
  assert (r -> 0 -> 'tin' -> 0 ->> 'module_ma') in ('san_xuat', 'crm'), 'tin có module_ma để mở thẻ';
  assert r -> 1 ->> 'deal_id' is null and r -> 1 ->> 'ten' = 'Khác' and (r -> 1 ->> 'chua_doc')::int = 1, 'tin không thẻ vào nhóm Khác';
  assert r::text not like '%bí mật của B%' and r::text not like '%Tủ áo 440%', 'A không thấy tin của B';
  -- lọc theo deal
  r := public.thong_bao_du_an(pg_temp.v('d1'));
  assert jsonb_array_length(r) = 1 and jsonb_array_length(r -> 0 -> 'tin') = 2, format('lọc D1: 1 nhóm 2 tin: %s', r);
  assert public.thong_bao_du_an(pg_temp.v('d2')) = '[]'::jsonb, 'lọc D2 (tin của B) với SALE: rỗng';
  -- đánh dấu đã đọc theo nhóm
  assert public.danh_dau_thong_bao_du_an(pg_temp.v('d1')) = 2, 'đã đọc nhóm D1: 2 tin';
  r := public.thong_bao_du_an(null);
  assert (r -> 0 ->> 'chua_doc')::int = 0 and (r -> 0 ->> 'gap')::int = 0, format('D1 hết chưa đọc, hết gấp: %s', r);
  assert (r -> 1 ->> 'deal_id') is null and (r -> 1 ->> 'chua_doc')::int = 1, 'Khác vẫn ở cuối, còn 1 chưa đọc';
  assert public.danh_dau_thong_bao_du_an(pg_temp.v('d2')) = 0, 'không đánh dấu được tin của B';
  assert public.danh_dau_thong_bao_du_an(null) = 1, 'đã đọc nhóm Khác';
  -- RLS: bảng thong_bao chỉ trả tin của mình
  assert (select count(*) from public.thong_bao) = 3, 'SALE đọc thẳng bảng chỉ thấy 3 tin của mình';
end $$;

-- ── 3. QĐ xưởng: tin trên thẻ SX của deal mình không xem được → Khác, không lộ tên deal ──
select pg_temp.la('00000000-0000-0000-0000-000000440003');
do $$ declare r jsonb := public.thong_bao_du_an(null); begin
  assert jsonb_array_length(r) = 1 and r -> 0 ->> 'deal_id' is null and r -> 0 ->> 'ten' = 'Khác', format('QĐ: một nhóm Khác: %s', r);
  assert (r -> 0 ->> 'gap')::int = 1, 'đổi ngày lắp là gấp';
  assert r::text not like '%Tủ bếp 440%', 'không lộ tên deal';
  assert public.thong_bao_du_an(pg_temp.v('d1')) = '[]'::jsonb, 'QĐ lọc theo D1: rỗng';
end $$;

-- ── 4. B vẫn còn tin chưa đọc (SALE đánh dấu không chạm tin của B) ──
select pg_temp.la('00000000-0000-0000-0000-000000440002');
do $$ declare r jsonb := public.thong_bao_du_an(null); begin
  assert jsonb_array_length(r) = 1 and (r -> 0 ->> 'deal_id')::uuid = pg_temp.v('d2') and (r -> 0 ->> 'chua_doc')::int = 1 and (r -> 0 ->> 'gap')::int = 1,
    format('B: D2 còn 1 tin gấp chưa đọc: %s', r);
end $$;

-- ── 5. Quyền gọi ──
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.thong_bao_du_an(uuid)', 'execute'), 'anon không gọi được thong_bao_du_an';
  assert not has_function_privilege('anon', 'public.danh_dau_thong_bao_du_an(uuid)', 'execute'), 'anon không gọi được danh_dau_thong_bao_du_an';
  assert not has_function_privilege('authenticated', 'public.nhom_thong_bao(uuid)', 'execute'), 'nhom_thong_bao là nội bộ';
  assert not has_function_privilege('authenticated', 'public.thong_bao_dat_gap()', 'execute'), 'hàm trigger không mở cho client';
  assert has_function_privilege('authenticated', 'public.thong_bao_du_an(uuid)', 'execute'), 'người dùng gọi được thong_bao_du_an';
end $$;

rollback;
