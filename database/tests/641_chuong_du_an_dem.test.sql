-- Kiểm 641: thong_bao_du_an (thân mới) trả ĐÚNG như thân 440 với mọi người, mọi p_deal; thong_bao_du_an_dem khớp con số của danh sách.
--   CHÉO CÔNG TY: QĐ xưởng (không ở công ty Bán) có tin trên thẻ SX và trên chính deal D1 mà mình không xem được → nhóm "Khác", không lộ tên deal,
--   đếm theo D1 = 0. Deal đã xoá → "Khác". Người A không đếm được tin của người B. ROLLBACK.
--   01 SALE (phụ trách D1, công ty Bán) · 02 B (phụ trách D2, công ty Bán) · 03 QĐ xưởng (công ty Xưởng).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006290' || x)::uuid, 'u629' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000629a01', 'h-629', 'H629');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000629c01', '30000000-0000-0000-0000-000000629a01', 'ban629', 'Bán 629'),
  ('10000000-0000-0000-0000-000000629c02', '30000000-0000-0000-0000-000000629a01', 'xuong629', 'Xưởng 629');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006290' || x)::uuid, '30000000-0000-0000-0000-000000629a01', ('00000000-0000-0000-0000-0000006290' || x)::uuid, 'NV 629-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000629001', '10000000-0000-0000-0000-000000629c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000629002', '10000000-0000-0000-0000-000000629c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000629003', '10000000-0000-0000-0000-000000629c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000629c01'), ('xuong', '10000000-0000-0000-0000-000000629c02'), ('hst', '30000000-0000-0000-0000-000000629a01'),
  ('sale', '20000000-0000-0000-0000-000000629001'), ('b', '20000000-0000-0000-0000-000000629002'), ('qd', '20000000-0000-0000-0000-000000629003'),
  ('d1', '50000000-0000-0000-0000-000000629b01'), ('d2', '50000000-0000-0000-0000-000000629b02'), ('s1', '50000000-0000-0000-0000-000000629b11'),
  ('la', '50000000-0000-0000-0000-000000629bff');
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'buoc', b.id from public.module_buoc b join public.module_pipeline p on p.id = b.pipeline_id
  where p.module_id = pg_temp.v('crm') and p.cong_ty_id is null and b.nhom = 'deal' and b.loai = 'thuong' and b.dang_hoat_dong order by b.thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
do $$ begin assert (select count(*) from t where k in ('buoc', 'sx_dau')) = 2, 'thiếu giai đoạn mẫu để dựng test'; end $$;

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  (pg_temp.v('d1'), pg_temp.v('hst'), pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),   1, 'Tủ bếp 629', pg_temp.v('sale'), pg_temp.v('sale')),
  (pg_temp.v('d2'), pg_temp.v('hst'), pg_temp.v('ban'),   pg_temp.v('crm'),      pg_temp.v('buoc'),   2, 'Tủ áo 629',  pg_temp.v('b'),    pg_temp.v('b')),
  (pg_temp.v('s1'), pg_temp.v('hst'), pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'SX 629',     pg_temp.v('qd'),   pg_temp.v('qd'));
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('d1'), pg_temp.v('s1'), 'tay:san_xuat', null, 'tom_tat');
delete from public.thong_bao where nhan_vien_id in (pg_temp.v('sale'), pg_temp.v('b'), pg_temp.v('qd'));

-- Thân 440 dưới tên khác (mất khi ROLLBACK): chuẩn để so từng byte
create function public.thong_bao_du_an_cu(p_deal uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (
    with t as (select * from public.thong_bao where nhan_vien_id = v_toi order by tao_luc desc limit 300),
    m as (select x.ban_ghi_id, public.nhom_thong_bao(x.ban_ghi_id) as deal, (select md.ma from public.ban_ghi b join public.module md on md.id = b.module_id
            where b.id = x.ban_ghi_id) as module_ma
          from (select distinct ban_ghi_id from t where ban_ghi_id is not null) x),
    g as (select m.deal, m.module_ma, t.* from t left join m using (ban_ghi_id) where p_deal is null or m.deal = p_deal),
    n as (select g.deal, count(*) filter (where g.da_doc_luc is null) as chua_doc, count(*) filter (where g.da_doc_luc is null and g.gap) as so_gap,
            max(g.tao_luc) as moi,
            jsonb_agg(jsonb_build_object('id', g.id, 'noi_dung', g.noi_dung, 'ban_ghi_id', g.ban_ghi_id, 'module_ma', g.module_ma, 'gap', g.gap,
              'da_doc_luc', g.da_doc_luc, 'tao_luc', g.tao_luc) order by g.tao_luc desc) as tin
          from g group by g.deal)
    select coalesce(jsonb_agg(jsonb_build_object('deal_id', n.deal,
        'ten', coalesce((select public.nhan_ban_ghi(b) from public.ban_ghi b where b.id = n.deal), 'Khác'),
        'chua_doc', n.chua_doc, 'gap', n.so_gap, 'tin', n.tin)
      order by n.deal is null, n.so_gap > 0 desc, n.chua_doc > 0 desc, n.moi desc), '[]'::jsonb)
    from n);
end $$;
grant execute on function public.thong_bao_du_an_cu(uuid) to authenticated;

-- SALE: 2 tin của D1 (1 trên thẻ SX, gấp; 1 trên deal, đã đọc sẵn), 1 tin không thẻ, 1 tin gấp trên D2 (deal của B, SALE không xem được). B: 1 tin trên D2.
-- QĐ: 1 tin gấp trên thẻ SX của mình (deal gốc D1 không xem được) + 1 tin trên CHÍNH deal D1 của công ty khác.
do $$ begin
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Dự án Tủ bếp 629: thẻ Sản xuất quá hạn 01/12/2026 — SX 629', pg_temp.v('s1'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Bạn được giao CRM #1', pg_temp.v('d1'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Tin chung không gắn thẻ', null);
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('sale'), 'Việc quá hạn 29/11/2026: Gọi lại — CRM #2', pg_temp.v('d2'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('b'), 'Việc quá hạn 30/11/2026: Đo — bí mật của B', pg_temp.v('d2'));
  perform public.gui_thong_bao(pg_temp.v('hst'), pg_temp.v('qd'), 'Ngày lắp của SX 629 đổi: 01/12/2026 → 03/12/2026', pg_temp.v('s1'));
end $$;
-- Dòng "tin gắn deal của công ty khác": trigger thong_bao_pii4 (584) bỏ dòng này lúc ghi; CSDL chưa áp 584 (dev) vẫn có dòng kiểu này,
-- và hàm phải xếp nó vào "Khác". Tắt trigger trong giao dịch test (có thì tắt) để dựng được dòng.
do $$ declare v_co boolean := exists (select 1 from pg_trigger where tgrelid = 'public.thong_bao'::regclass and tgname = 'thong_bao_pii4'); begin
  if v_co then alter table public.thong_bao disable trigger thong_bao_pii4; end if;
  insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, ban_ghi_id) values (pg_temp.v('hst'), pg_temp.v('qd'), 'Tin gắn deal của công ty khác', pg_temp.v('d1'));
  if v_co then alter table public.thong_bao enable trigger thong_bao_pii4; end if;
end $$;
-- cùng một giao dịch thì tao_luc trùng nhau → thứ tự không xác định; đặt mỗi tin một mốc riêng để so được từng byte
update public.thong_bao tb set tao_luc = now() - x.n * interval '1 minute'
from (select id, row_number() over (order by noi_dung, nhan_vien_id) n from public.thong_bao where he_sinh_thai_id = pg_temp.v('hst')) x where x.id = tb.id;
update public.thong_bao set da_doc_luc = now() where nhan_vien_id = pg_temp.v('sale') and noi_dung = 'Bạn được giao CRM #1';

create function pg_temp.so(p_deal uuid, p_chua_doc int, p_gap int, p_ghi text) returns void language plpgsql as $$
declare c jsonb := public.thong_bao_du_an_cu(p_deal); m jsonb := public.thong_bao_du_an(p_deal); d jsonb := public.thong_bao_du_an_dem(p_deal);
begin
  assert m = c, format('%s: thân mới phải trả đúng như thân 440. cũ %s · mới %s', p_ghi, c, m);
  assert (d ->> 'chua_doc')::int = (select coalesce(sum((x ->> 'chua_doc')::int), 0) from jsonb_array_elements(c) x)
     and (d ->> 'gap')::int = (select coalesce(sum((x ->> 'gap')::int), 0) from jsonb_array_elements(c) x), format('%s: đếm phải khớp danh sách. đếm %s · danh sách %s', p_ghi, d, c);
  assert d = jsonb_build_object('chua_doc', p_chua_doc, 'gap', p_gap), format('%s: mong %s chưa đọc, %s gấp và chỉ hai con số; được %s', p_ghi, p_chua_doc, p_gap, d);
end $$;
grant execute on function pg_temp.so(uuid, int, int, text) to authenticated;

-- ── 1. SALE ──
select pg_temp.la('00000000-0000-0000-0000-000000629001');
do $$ declare r jsonb := public.thong_bao_du_an(null); begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('d2'), 'xem'), 'điều kiện test: SALE (phạm vi của mình) không xem được deal của B';
  assert jsonb_array_length(r) = 2 and r -> 1 ->> 'deal_id' is null and r::text not like '%Tủ áo 629%',
    format('SALE có 2 nhóm (D1, Khác); tin trên deal của B vào Khác, không lộ tên deal: %s', r);
  perform pg_temp.so(null, 3, 2, 'SALE, mọi dự án');
  perform pg_temp.so(pg_temp.v('d1'), 1, 1, 'SALE, D1 (tin trên thẻ SX về đúng deal gốc; tin đã đọc không đếm)');
  perform pg_temp.so(pg_temp.v('d2'), 0, 0, 'SALE, D2 (deal của B, không xem được): đếm 0');
  perform pg_temp.so(pg_temp.v('s1'), 0, 0, 'SALE, mã thẻ SX không phải deal');
  perform pg_temp.so(pg_temp.v('la'), 0, 0, 'SALE, mã không tồn tại');
  assert r::text not like '%bí mật của B%', 'SALE không thấy tin của B';
  assert public.danh_dau_thong_bao_du_an(pg_temp.v('d1')) = 1, 'đã đọc nhóm D1';
  perform pg_temp.so(null, 2, 1, 'SALE sau khi đọc D1');
  perform pg_temp.so(pg_temp.v('d1'), 0, 0, 'SALE, D1 sau khi đọc');
end $$;

-- ── 2. CHÉO CÔNG TY: QĐ xưởng không xem được D1 ──
select pg_temp.la('00000000-0000-0000-0000-000000629003');
do $$ declare r jsonb := public.thong_bao_du_an(null); begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('d1'), 'xem'), 'điều kiện test: QĐ xưởng không xem được deal của công ty Bán';
  assert jsonb_array_length(r) = 1 and r -> 0 ->> 'deal_id' is null and r -> 0 ->> 'ten' = 'Khác' and jsonb_array_length(r -> 0 -> 'tin') = 2,
    format('QĐ: cả hai tin vào một nhóm Khác: %s nhóm, deal %s, tên %s, %s tin', jsonb_array_length(r), r -> 0 ->> 'deal_id', r -> 0 ->> 'ten', jsonb_array_length(r -> 0 -> 'tin'));
  assert r::text not like '%Tủ bếp 629%', 'không lộ tên deal của công ty khác';
  assert public.thong_bao_du_an(pg_temp.v('d1')) = '[]'::jsonb, 'QĐ lọc theo D1: rỗng';
  perform pg_temp.so(null, 2, 1, 'QĐ, mọi dự án');
  perform pg_temp.so(pg_temp.v('d1'), 0, 0, 'QĐ, D1 (deal công ty khác): đếm 0, không lộ là có tin');
  perform pg_temp.so(pg_temp.v('d2'), 0, 0, 'QĐ, D2');
end $$;

-- ── 3. B: chỉ tin của mình; deal bị xoá → Khác ──
select pg_temp.la('00000000-0000-0000-0000-000000629002');
do $$ begin
  perform pg_temp.so(null, 1, 1, 'B, mọi dự án');
  perform pg_temp.so(pg_temp.v('d2'), 1, 1, 'B, D2');
  perform pg_temp.so(pg_temp.v('d1'), 0, 0, 'B, D1 (không có tin)');
end $$;
reset role;
update public.ban_ghi set da_xoa_luc = now() where id = pg_temp.v('d2');
select pg_temp.la('00000000-0000-0000-0000-000000629002');
do $$ declare r jsonb := public.thong_bao_du_an(null); begin
  assert jsonb_array_length(r) = 1 and r -> 0 ->> 'deal_id' is null, format('deal đã xoá → nhóm Khác: %s', r);
  perform pg_temp.so(null, 1, 1, 'B sau khi D2 bị xoá');
  perform pg_temp.so(pg_temp.v('d2'), 0, 0, 'B, D2 đã xoá');
end $$;

-- ── 4. Chưa đăng nhập / quyền gọi ──
select set_config('request.jwt.claims', '{"role":"authenticated"}', true), set_config('request.jwt.claim.sub', '', true);
do $$ begin
  begin perform public.thong_bao_du_an_dem(null); assert false, 'chưa đăng nhập phải bị chặn';
  exception when insufficient_privilege then null; end;
  begin perform public.thong_bao_du_an(null); assert false, 'chưa đăng nhập phải bị chặn (danh sách)';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.thong_bao_du_an_dem(uuid)', 'execute'), 'anon không gọi được thong_bao_du_an_dem';
  assert not has_function_privilege('anon', 'public.thong_bao_du_an(uuid)', 'execute'), 'anon vẫn không gọi được thong_bao_du_an';
  assert has_function_privilege('authenticated', 'public.thong_bao_du_an_dem(uuid)', 'execute') and has_function_privilege('authenticated', 'public.thong_bao_du_an(uuid)', 'execute'),
    'người dùng gọi được hai hàm';
  assert not has_function_privilege('authenticated', 'public.nhom_thong_bao(uuid)', 'execute'), 'nhom_thong_bao vẫn là nội bộ';
  assert (select prosecdef and provolatile = 's' and proconfig = array['search_path=""'] from pg_proc where oid = 'public.thong_bao_du_an_dem(uuid)'::regprocedure),
    'hàm đếm: stable, security definer, search_path rỗng';
end $$;

rollback;
