-- Kiểm 596 (T-454 K8 — bảng luật có phiên bản; đặc tả QLCV2-B1-luat-co-phien-ban.md, mục 8 + 11): đọc thiếu luật → chặn, hiệu lực theo ngày,
-- hai người với khoá nhạy, bản đã phát hành không sửa, cột ghi-một-lần / bất biến dùng chung, tu_hop có kiểm dạng, tách HST / công ty,
-- cửa đọc có trần, replay request_id. Chạy dưới SET ROLE authenticated + request.jwt.claims. ROLLBACK.
-- Không chạy được trên PGlite một phiên: AC 12 đồng thời hai kết nối (khoá advisory + khoá dòng có trong mã) → CI-PG.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
create function pg_temp.ma(p_sql text) returns text language plpgsql as $$
declare s text; h text;
begin execute p_sql; return 'ok';
exception when others then get stacked diagnostics s = returned_sqlstate, h = pg_exception_hint;
  return s || coalesce('/' || nullif(h, ''), '');
end $$;
create function pg_temp.goi(p_sql text) returns jsonb language plpgsql as $$
declare v jsonb; begin execute p_sql into v; return v; end $$;
create function pg_temp.hst() returns uuid language sql as $$ select '30000000-0000-0000-0000-000000068a01'::uuid $$;
create function pg_temp.ca() returns uuid language sql as $$ select '10000000-0000-0000-0000-000000068a01'::uuid $$;
create function pg_temp.cb() returns uuid language sql as $$ select '10000000-0000-0000-0000-000000068a02'::uuid $$;
create function pg_temp.hom_nay() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
create function pg_temp.nhap(p_khoa text, p_ct uuid, p_g jsonb, p_hl date default null, p_id uuid default null, p_v int default null)
returns jsonb language sql as $$
  select public.luat_nhap(gen_random_uuid(), '30000000-0000-0000-0000-000000068a01'::uuid, p_ct, p_khoa, p_g, p_hl, p_id, p_v)
$$;
create function pg_temp.denghi(p_id uuid, p_v int) returns jsonb language sql as $$ select public.luat_de_nghi(gen_random_uuid(), p_id, p_v) $$;
create function pg_temp.rut(p_id uuid, p_v int) returns jsonb language sql as $$ select public.luat_rut_de_nghi(gen_random_uuid(), p_id, p_v) $$;
create function pg_temp.phat(p_id uuid, p_v int, p_t jsonb default null) returns jsonb language sql as $$
  select public.luat_phat_hanh(gen_random_uuid(), p_id, p_v, p_t)
$$;
-- đọc bỏ qua RLS (chủ hàm = người chạy test)
create function pg_temp.ver(p_id uuid) returns int language sql security definer as $$ select version from public.luat_phien_ban where id = p_id $$;
create function pg_temp.hl(p_id uuid) returns date language sql security definer as $$ select hieu_luc_tu from public.luat_phien_ban where id = p_id $$;
create function pg_temp.tt(p_id uuid) returns text language sql security definer as $$ select trang_thai from public.luat_phien_ban where id = p_id $$;
create temp table t68 (k text primary key, gt jsonb);
grant all on t68 to authenticated;
create function pg_temp.id(p_k text) returns uuid language sql security definer as $$ select (gt #>> '{}')::uuid from t68 where k = p_k $$;

-- 01 QH quản trị HST H · 02 QH2 quản trị HST H + ủy quyền · 03 UQ ủy quyền (không quản trị) · 04 NV nhân viên A · 05 QA quản lý công ty A
-- 06 QX quản trị HST H2 (khác HST) · 07 NGHI nghỉ việc · 08 NV2 (dùng cho ủy quyền thử ghi-một-lần)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000068a' || lpad(n::text, 2, '0'))::uuid, 'u68' || n || '@t.local' from generate_series(1, 8) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000068a01', 'h-368', 'H68'), ('30000000-0000-0000-0000-000000068a02', 'h-368b', 'H68 khác');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000068a01', '30000000-0000-0000-0000-000000068a01', 'A68', 'A68', 1),
  ('10000000-0000-0000-0000-000000068a02', '30000000-0000-0000-0000-000000068a01', 'B68', 'B68', 1),
  ('10000000-0000-0000-0000-000000068a03', '30000000-0000-0000-0000-000000068a02', 'C68', 'C68', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000068a' || lpad(n::text, 2, '0'))::uuid,
       case when n = 6 then '30000000-0000-0000-0000-000000068a02' else '30000000-0000-0000-0000-000000068a01' end::uuid,
       ('00000000-0000-0000-0000-000000068a' || lpad(n::text, 2, '0'))::uuid, '68-' || n, '2020-01-01',
       case when n = 7 then 'nghi_viec' else 'thu_viec' end, case when n = 7 then date '2025-06-30' end
from generate_series(1, 8) n;
insert into public.quan_tri_he_sinh_thai values
  ('30000000-0000-0000-0000-000000068a01', '20000000-0000-0000-0000-000000068a01'),
  ('30000000-0000-0000-0000-000000068a01', '20000000-0000-0000-0000-000000068a02'),
  ('30000000-0000-0000-0000-000000068a02', '20000000-0000-0000-0000-000000068a06');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000068a01', '10000000-0000-0000-0000-000000068a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000068a02', '10000000-0000-0000-0000-000000068a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000068a03', '10000000-0000-0000-0000-000000068a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000068a04', '10000000-0000-0000-0000-000000068a01', 'nhan_vien', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000068a05', '10000000-0000-0000-0000-000000068a01', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000068a06', '10000000-0000-0000-0000-000000068a03', 'nhan_vien', '2020-01-01', null);
-- ủy quyền phát hành khoá nhạy (cấp bằng seed, không có cửa ghi): QH2 và UQ, cả HST H
insert into public.luat_uy_quyen (nhan_vien_id, he_sinh_thai_id) values
  ('20000000-0000-0000-0000-000000068a02', '30000000-0000-0000-0000-000000068a01'),
  ('20000000-0000-0000-0000-000000068a03', '30000000-0000-0000-0000-000000068a01');
insert into public.luat_khoa (ma, kieu_gia_tri, pham_vi_cho_phep, anh_huong, la_luat_cung, gia_tri_min, gia_tri_max) values
  ('thue.t_bps', 'ty_le_bps', 'ca_hai', 'tien', false, null, null),
  ('nhac.t_ngay', 'so_nguyen', 'ca_hai', 'thuong', false, 0, 30),
  ('nhac.chi_hst', 'so_nguyen', 'he_sinh_thai', 'thuong', false, null, null),
  ('luat.cung', 'so_nguyen', 'ca_hai', 'thuong', true, null, null),
  ('thue.t_bac', 'bang_bac', 'ca_hai', 'tien', false, null, null),
  ('quyen.t_x', 'so_nguyen', 'ca_hai', 'quyen', false, null, null),
  ('kpi.t_y', 'so_nguyen', 'ca_hai', 'kpi', false, null, null),
  ('nhac.t_nhan', 'danh_sach_ma', 'ca_hai', 'thuong', false, null, null),
  ('nhac.t_cuoi', 'ngay', 'ca_hai', 'thuong', false, null, null),
  ('nhac.t_bool', 'bool', 'ca_hai', 'thuong', false, null, null);

-- ═════════════ 1. Bánh cóc EXECUTE + mã lỗi + ngày VN ═════════════
do $$ declare r record; begin
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prosecdef and p.proname <> 'kiem_token_ung_dung' and has_function_privilege('anon', p.oid, 'execute') loop
    raise exception 'bánh cóc: anon / PUBLIC gọi được hàm DEFINER %', r.ham;
  end loop;
  for r in select p.oid::regprocedure as ham from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prorettype = 'trigger'::regtype and has_function_privilege('authenticated', p.oid, 'execute') loop
    raise exception 'bánh cóc: authenticated gọi được hàm trigger %', r.ham;
  end loop;
  -- nội bộ: không mở cho authenticated (đọc thẳng luật của mọi công ty sẽ lộ tham số)
  assert not has_function_privilege('authenticated', 'public.luat_doc(text, uuid, date)', 'execute')
     and not has_function_privilege('authenticated', 'public.luat_bat_buoc(text, uuid, date)', 'execute')
     and not has_function_privilege('authenticated', 'public.luat_co_uy_quyen(uuid, uuid, uuid, text)', 'execute')
     and not has_function_privilege('authenticated', 'public.luat_quyen_cua_toi(uuid, uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.luat_la_nhay(text)', 'execute')
     and not has_function_privilege('authenticated', 'public.luat_gia_tri_hop_le(text, jsonb, numeric, numeric)', 'execute'), 'hàm nội bộ luật mở cho authenticated';
  assert has_function_privilege('authenticated', 'public.luat_nhap(uuid, uuid, uuid, text, jsonb, date, uuid, int)', 'execute')
     and has_function_privilege('authenticated', 'public.luat_phat_hanh(uuid, uuid, int, jsonb)', 'execute')
     and has_function_privilege('authenticated', 'public.luat_hieu_luc(text, uuid, date)', 'execute')
     and has_function_privilege('authenticated', 'public.luat_khoa_doc(uuid, uuid, text, text, date, int, text)', 'execute')
     and not has_function_privilege('anon', 'public.luat_phat_hanh(uuid, uuid, int, jsonb)', 'execute'), 'cửa luật sai quyền';
  -- không bảng luật nào cấp quyền cho client (đọc / ghi chỉ qua hàm)
  assert not has_any_column_privilege('authenticated', 'public.luat_khoa', 'select, insert, update')
     and not has_any_column_privilege('authenticated', 'public.luat_phien_ban', 'select, insert, update')
     and not has_any_column_privilege('authenticated', 'public.luat_ghi_chu', 'select, insert, update')
     and not has_any_column_privilege('authenticated', 'public.luat_uy_quyen', 'select, insert, update')
     and not has_table_privilege('authenticated', 'public.luat_phien_ban', 'delete, truncate'), 'bảng luật mở quyền cho authenticated';
  -- mã mới không dùng 40001 / 40P01; hàm luật không dùng current_date (UTC)
  for r in select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and (p.proname like 'luat\_%' or p.proname in ('chan_doi_bat_bien', 'chan_doi_ghi_mot_lan', 'chan_chi_ghi_them', 'ngay_vn'))
             and (p.prosrc like '%40001%' or p.prosrc ilike '%40P01%' or p.prosrc ilike '%current_date%') loop
    raise exception 'AC 6 / 22: % dùng 40001 / 40P01 / current_date', r.proname;
  end loop;
  -- AC 22: ngày hôm nay theo giờ VN
  assert public.ngay_vn() = (now() at time zone 'Asia/Ho_Chi_Minh')::date, 'ngay_vn() khác ngày giờ VN';
end $$;

-- ═════════════ 2. Kiểm dạng giá trị / tu_hop (hàm thuần) ═════════════
do $$ begin
  assert public.luat_gia_tri_hop_le('ty_le_bps', '1500', null, null) and not public.luat_gia_tri_hop_le('ty_le_bps', '12000', null, null)
     and not public.luat_gia_tri_hop_le('ty_le_bps', '"abc"', null, null) and not public.luat_gia_tri_hop_le('ty_le_bps', '1.5', null, null), 'bps';
  assert public.luat_gia_tri_hop_le('so_nguyen', '30', 0, 30) and not public.luat_gia_tri_hop_le('so_nguyen', '31', 0, 30)
     and not public.luat_gia_tri_hop_le('so_nguyen', '-1', 0, 30), 'so_nguyen min/max';
  assert public.luat_gia_tri_hop_le('tien_vnd', '0', null, null) and not public.luat_gia_tri_hop_le('tien_vnd', '-5', null, null), 'tien';
  assert public.luat_gia_tri_hop_le('bool', 'true', null, null) and not public.luat_gia_tri_hop_le('bool', '"true"', null, null), 'bool';
  assert public.luat_gia_tri_hop_le('ngay', '"2026-02-28"', null, null) and not public.luat_gia_tri_hop_le('ngay', '"2026-02-30"', null, null)
     and not public.luat_gia_tri_hop_le('ngay', '"28/02/2026"', null, null), 'ngay';
  assert public.luat_gia_tri_hop_le('danh_sach_ma', '["a_1", "b"]', null, null) and not public.luat_gia_tri_hop_le('danh_sach_ma', '["a", "a"]', null, null)
     and not public.luat_gia_tri_hop_le('danh_sach_ma', '["A"]', null, null) and not public.luat_gia_tri_hop_le('danh_sach_ma', '"a"', null, null), 'danh_sach_ma';
  assert public.luat_gia_tri_hop_le('bang_bac', '[{"tu":0,"ty_le_bps":500},{"tu":5000000,"ty_le_bps":1000}]', null, null)
     and not public.luat_gia_tri_hop_le('bang_bac', '[{"tu":1,"ty_le_bps":500}]', null, null)
     and not public.luat_gia_tri_hop_le('bang_bac', '[{"tu":0,"ty_le_bps":500},{"tu":0,"ty_le_bps":600}]', null, null)
     and not public.luat_gia_tri_hop_le('bang_bac', '[{"tu":0,"ty_le_bps":20000}]', null, null)
     and not public.luat_gia_tri_hop_le('bang_bac', '[{"tu":0,"ty_le_bps":500,"x":1}]', null, null)
     and not public.luat_gia_tri_hop_le('bang_bac', '[]', null, null), 'bang_bac';
  assert pg_temp.ma($q$select public.luat_gia_tri_hop_le('la_kieu', '1', null, null)$q$) = 'PT503/LUAT_CHUA_CO_VALIDATOR', 'kiểu lạ phải PT503';
  -- tu_hop: danh sách trắng khoá + kiểu (AC 26)
  assert public.luat_tu_hop_hop_le(null) and public.luat_tu_hop_hop_le('{"phien_ban":1,"phap":"dat","rule_versions":{"thue.t_bps":2}}'),
    'tu_hop đúng dạng bị từ chối';
  assert not public.luat_tu_hop_hop_le('{"rule_id":"x"}') and not public.luat_tu_hop_hop_le('{"phap":5}')
     and not public.luat_tu_hop_hop_le('{"ly_note_id":"khong-phai-uuid"}') and not public.luat_tu_hop_hop_le('{"rule_versions":{"A":1}}')
     and not public.luat_tu_hop_hop_le('{"rule_versions":{"thue.t_bps":-1}}') and not public.luat_tu_hop_hop_le('[]')
     and not public.luat_tu_hop_hop_le('{"phap":"Dat"}') and not public.luat_tu_hop_hop_le(jsonb_build_object('phap', repeat('a', 5000))), 'tu_hop sai dạng lọt';
end $$;

-- ═════════════ 3. AC 1, 2: thiếu luật → chặn; nháp không phải luật ═════════════
do $$ begin
  assert pg_temp.ma($q$select public.luat_doc('nhac.t_ngay', '10000000-0000-0000-0000-000000068a01')$q$) = '55000/LUAT_CHUA_PHAT_HANH', 'AC1 thiếu luật phải chặn 55000';
  assert pg_temp.ma($q$select public.luat_bat_buoc('nhac.t_ngay', '10000000-0000-0000-0000-000000068a01')$q$) = '55000/LUAT_CHUA_PHAT_HANH', 'AC1 luat_bat_buoc';
  assert pg_temp.ma($q$select public.luat_doc('khong.co_khoa', '10000000-0000-0000-0000-000000068a01')$q$) = '55000/LUAT_CHUA_PHAT_HANH', 'khoá lạ cũng chặn';
  assert pg_temp.ma($q$select public.luat_doc('nhac.t_ngay', null)$q$) = '55000/LUAT_CHUA_PHAT_HANH', 'không công ty cũng chặn, không trả null';
end $$;

-- ═════════════ 4. Soạn / đề nghị / rút / replay (khoá thường, công ty A) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; v_id uuid; begin
  v := pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '7');
  assert v ->> 'trang_thai' = 'nhap' and (v ->> 'version')::int = 1 and (v ->> 'lap_lai')::boolean = false, 'tạo nháp: ' || v::text;
  v_id := (v ->> 'id')::uuid;
  insert into t68 values ('d1', to_jsonb(v_id));
  assert pg_temp.ma(format($q$select pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '8')$q$)) = '55000/LUAT_TRANG_THAI_SAI', 'một nháp mỗi phạm vi';
  assert pg_temp.ma(format($q$select pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '8', null, %L, 5)$q$, v_id)) = 'PT409/LECH_PHIEN_BAN', 'sửa sai version → PT409';
  v := pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '8', null, v_id, 1);
  assert (v ->> 'version')::int = 2, 'sửa nháp version+1';
  v := pg_temp.denghi(v_id, 2);
  assert (v ->> 'version')::int = 3, 'đề nghị version+1';
  assert pg_temp.ma(format($q$select pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '9', null, %L, 3)$q$, v_id)) = '55000/LUAT_DANG_CHO_DUYET', 'nháp đã đề nghị khoá sửa';
  assert pg_temp.ma(format($q$select pg_temp.denghi(%L, 3)$q$, v_id)) = '55000/LUAT_DANG_CHO_DUYET', 'đề nghị lại';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a02');
do $$ begin
  assert pg_temp.ma(format($q$select pg_temp.rut(%L, 3)$q$, pg_temp.id('d1'))) = '42501/LUAT_KHONG_QUYEN', 'chỉ người đề nghị mới rút được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; begin
  v := pg_temp.rut(pg_temp.id('d1'), 3);
  assert (v ->> 'version')::int = 4, 'rút đề nghị';
  -- phát hành khoá thường: quản trị HST, không cần người thứ hai, giá trị sai kiểu bị chặn lại ở soạn (giá trị 8 hợp lệ 0..30)
  v := pg_temp.phat(pg_temp.id('d1'), 4);
  assert v ->> 'trang_thai' = 'da_phat_hanh' and (v ->> 'version')::int = 5, 'phát hành khoá thường: ' || v::text;
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 4)$q$, pg_temp.id('d1'))) = 'PT409/LECH_PHIEN_BAN', 'phát hành lại với version cũ → PT409';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 5)$q$, pg_temp.id('d1'))) = '55000/LUAT_TRANG_THAI_SAI', 'phát hành bản đã phát hành → 409';
end $$;
reset role;
do $$ declare r jsonb; begin
  -- AC 19: mỗi chuyển trạng thái đúng một dòng nhật ký, không giá trị luật trong sổ
  assert (select count(*) from public.nhat_ky where bang = 'luat_phien_ban' and ban_ghi_id = pg_temp.id('d1')::text) = 5, 'nhat_ky: tạo, sửa, đề nghị, rút, phát hành';
  assert (select count(*) from public.nhat_ky where ban_ghi_id = pg_temp.id('d1')::text and hanh_dong = 'PHAT_HANH' and request_id is not null) = 1, 'một dòng PHAT_HANH';
  assert not exists (select 1 from public.nhat_ky where bang = 'luat_phien_ban' and (sau::text like '%gia_tri%' or truoc is not null)), 'sổ nhật ký lộ giá trị luật';
  r := public.luat_doc('nhac.t_ngay', pg_temp.ca());
  assert r = jsonb_build_object('value', 8, 'version', 1, 'nguon', 'cong_ty'), 'đọc luật hiệu lực: ' || r::text;
  assert (select count(*) from public.yeu_cau_ghi where cong_ty_id = pg_temp.ca()) >= 5, 'yeu_cau_ghi có dòng';
end $$;

-- replay: luật cấp HST (yeu_cau_ghi.cong_ty_id trống)
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v1 jsonb; v2 jsonb; begin
  v1 := public.luat_nhap('68000000-0000-0000-0000-0000000000a1', pg_temp.hst(), null, 'nhac.t_ngay', '9');
  v2 := public.luat_nhap('68000000-0000-0000-0000-0000000000a1', pg_temp.hst(), null, 'nhac.t_ngay', '9');
  assert (v1 ->> 'lap_lai')::boolean = false and (v2 ->> 'lap_lai')::boolean = true and v1 ->> 'id' = v2 ->> 'id', 'replay trả nguyên kết quả';
  assert pg_temp.ma($q$select public.luat_nhap('68000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000068a01', null, 'nhac.t_ngay', '10')$q$)
    = '55000/REQUEST_DA_DUNG', 'cùng mã khác nội dung';
  insert into t68 values ('h1', v1 -> 'id');
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.luat_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000068a01' and cong_ty_id is null
          and khoa = 'nhac.t_ngay') = 1, 'gửi trùng request_id → một bản';
  assert (select count(*) from public.nhat_ky where request_id = '68000000-0000-0000-0000-0000000000a1') = 1, 'replay không thêm nhật ký';
  assert (select count(*) from public.yeu_cau_ghi where request_id = '68000000-0000-0000-0000-0000000000a1') = 1, 'một dòng yeu_cau_ghi';
end $$;
-- phát hành luật HST; AC 8: công ty có luật riêng lấy luật riêng, công ty khác lấy luật HST
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
select pg_temp.phat(pg_temp.id('h1'), 1);
reset role;
do $$ begin
  assert public.luat_doc('nhac.t_ngay', pg_temp.ca()) = jsonb_build_object('value', 8, 'version', 1, 'nguon', 'cong_ty'), 'AC8 công ty A lấy luật riêng';
  assert public.luat_doc('nhac.t_ngay', pg_temp.cb()) = jsonb_build_object('value', 9, 'version', 1, 'nguon', 'tenant'), 'AC8 công ty B lấy luật HST';
  assert pg_temp.ma($q$select public.luat_doc('nhac.t_ngay', '10000000-0000-0000-0000-000000068a03')$q$) = '55000/LUAT_CHUA_PHAT_HANH', 'công ty HST khác không lấy luật HST này';
end $$;

-- AC 6: bản đã phát hành không sửa / xoá / làm rỗng — kể cả owner
do $$ begin
  assert pg_temp.ma(format($q$update public.luat_phien_ban set gia_tri = '99' where id = %L$q$, pg_temp.id('d1'))) = '42501/LUAT_BAN_DA_PHAT_HANH', 'sửa bản đã phát hành';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set hieu_luc_tu = hieu_luc_tu + 1 where id = %L$q$, pg_temp.id('d1'))) = '42501/LUAT_BAN_DA_PHAT_HANH', 'sửa hiệu lực';
  assert pg_temp.ma(format($q$delete from public.luat_phien_ban where id = %L$q$, pg_temp.id('d1'))) = '42501/LUAT_BAN_DA_PHAT_HANH', 'xoá';
  assert pg_temp.ma('truncate public.luat_phien_ban') = '42501/CHI_GHI_THEM', 'làm rỗng';
  -- không đẩy nháp lên đã phát hành bằng UPDATE thẳng (kể cả owner, không cờ giao dịch)
  assert pg_temp.ma(format($q$update public.luat_phien_ban set trang_thai = 'da_phat_hanh', nguoi_phat_hanh = '20000000-0000-0000-0000-000000068a01', phat_hanh_luc = now()
                              where id = %L$q$, pg_temp.id('h1'))) = '42501/LUAT_BAN_DA_PHAT_HANH', 'bản đã phát hành rồi không đụng được';
  assert pg_temp.ma($q$insert into public.luat_phien_ban (he_sinh_thai_id, khoa, so_phien_ban, gia_tri, hieu_luc_tu, trang_thai, nguoi_soan, nguoi_phat_hanh, phat_hanh_luc)
                       values ('30000000-0000-0000-0000-000000068a01', 'nhac.t_bool', 1, 'true', current_date, 'da_phat_hanh', '20000000-0000-0000-0000-000000068a01',
                               '20000000-0000-0000-0000-000000068a01', now())$q$) = '42501/LUAT_BAN_DA_PHAT_HANH', 'chèn thẳng bản đã phát hành';
  assert (select gia_tri from public.luat_phien_ban where id = pg_temp.id('d1')) = '8', 'bản cũ nguyên';
end $$;

-- R5 + AC 7, 10: hiệu lực
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; v_id uuid; begin
  v := pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '12', pg_temp.hom_nay() - 1);
  v_id := (v ->> 'id')::uuid;
  insert into t68 values ('d2', to_jsonb(v_id));
  assert (select count(*) from t68) >= 3, 'ghi t68';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 1)$q$, v_id)) = 'P0001/LUAT_HIEU_LUC_SAI', 'AC10 hiệu lực trước hôm nay';
  v := pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '12', pg_temp.hom_nay(), v_id, 1);
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2)$q$, v_id)) = 'P0001/LUAT_HIEU_LUC_SAI', 'AC10 hiệu lực bằng bản đã phát hành';
  v := pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '12', pg_temp.hom_nay() + 10, v_id, 2);
  -- N1: sửa nháp mà không gửi ngày thì GIỮ ngày cũ (không đặt lại về hôm nay)
  v := pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '12', null, v_id, 3);
  assert (v ->> 'version')::int = 4 and pg_temp.hl(v_id) = pg_temp.hom_nay() + 10, 'N1 sửa không gửi ngày phải giữ ngày cũ';
  v := pg_temp.phat(v_id, 4);
  assert v ->> 'trang_thai' = 'da_phat_hanh', 'phát hành bản hiệu lực tương lai: ' || v::text;
end $$;
reset role;
do $$ begin
  assert (select so_phien_ban from public.luat_phien_ban where id = pg_temp.id('d2')) = 2, 'AC4 số phiên bản = lớn nhất + 1';
  assert (select thay_cho_id from public.luat_phien_ban where id = pg_temp.id('d2')) = pg_temp.id('d1'), 'thay_cho_id trỏ bản trước';
  -- AC 7: trước ngày hiệu lực của v2 lấy v1, đúng ngày lấy v2; v1 vẫn nguyên
  assert public.luat_doc('nhac.t_ngay', pg_temp.ca(), pg_temp.hom_nay() + 9) = jsonb_build_object('value', 8, 'version', 1, 'nguon', 'cong_ty'), 'AC7 v1';
  assert public.luat_doc('nhac.t_ngay', pg_temp.ca(), pg_temp.hom_nay() + 10) = jsonb_build_object('value', 12, 'version', 2, 'nguon', 'cong_ty'), 'AC7 v2';
  assert public.luat_doc('nhac.t_ngay', pg_temp.ca()) ->> 'version' = '1', 'hôm nay vẫn v1';
end $$;
do $$ begin
  -- đọc ngày trước mọi hiệu lực → chặn (không hồi tố, không mặc định)
  assert pg_temp.ma(format($q$select public.luat_doc('nhac.t_ngay', %L, %L)$q$, pg_temp.ca(), pg_temp.hom_nay() - 400)) = '55000/LUAT_CHUA_PHAT_HANH', 'ngày quá khứ → chặn';
end $$;

-- ═════════════ 5. Kiểm đầu vào / quyền soạn (AC 9, 11, 23) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ begin
  assert pg_temp.ma($q$select pg_temp.nhap('thue.t_bps', pg_temp.cb(), '"abc"')$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'AC9 chữ cho bps';
  assert pg_temp.ma($q$select pg_temp.nhap('thue.t_bps', pg_temp.cb(), '12000')$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'AC9 bps 12000';
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.t_ngay', pg_temp.cb(), '31')$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'AC9 ngoài max';
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.chi_hst', pg_temp.ca(), '3')$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'AC11 khoá chỉ HST soạn cho công ty';
  assert pg_temp.ma($q$select pg_temp.nhap('luat.cung', null, '3')$q$) = '42501/LUAT_CUNG_CHI_MIGRATION', 'AC23 luật cứng';
  assert pg_temp.ma($q$select pg_temp.nhap('khong.co_khoa', null, '3')$q$) = 'P0002/LUAT_KHONG_TIM_THAY', 'khoá lạ';
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.t_ngay', '10000000-0000-0000-0000-000000068a03', '3')$q$) = 'P0002/LUAT_KHONG_TIM_THAY', 'công ty HST khác';
  assert pg_temp.ma($q$select public.luat_nhap(null, pg_temp.hst(), null, 'nhac.t_ngay', '3')$q$) = 'P0001/THIEU_REQUEST_ID', 'thiếu request_id';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.luat_phien_ban where he_sinh_thai_id = pg_temp.hst() and cong_ty_id = pg_temp.cb()), 'đầu vào sai không được lưu';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a05');   -- QA: quản lý công ty A, không phải quản trị HST
do $$ begin
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.t_ngay', pg_temp.ca(), '3')$q$) = '42501/LUAT_KHONG_QUYEN', 'quản lý công ty không soạn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a06');   -- QX: quản trị HST khác
do $$ begin
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.t_ngay', null, '3')$q$) = '42501/LUAT_KHONG_QUYEN', 'quản trị HST khác không soạn cho H';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a07');   -- nghỉ việc
do $$ begin
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.t_ngay', null, '3')$q$) = '42501/CHUA_DANG_NHAP', 'nghỉ việc';
  assert pg_temp.ma($q$select public.luat_kha_nang()$q$) = '42501/CHUA_DANG_NHAP', 'nghỉ việc: khả năng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a03');   -- UQ: có ủy quyền nhưng không phải quản trị HST
do $$ begin
  assert pg_temp.ma($q$select pg_temp.nhap('nhac.t_ngay', pg_temp.cb(), '3')$q$) = '42501/LUAT_KHONG_QUYEN', 'ủy quyền phát hành nhạy không có quyền soạn';
end $$;

-- ═════════════ 6. Khoá nhạy: hai người, điểm chốt tu_hop (AC 3, 4, 5, 14, 26, 27) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; begin
  v := pg_temp.nhap('thue.t_bps', pg_temp.ca(), '1000');
  insert into t68 values ('s1', v -> 'id');
  v := pg_temp.denghi(pg_temp.id('s1'), 1);
  -- AC 5: quản trị HST không có ủy quyền
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b"}')$q$, pg_temp.id('s1'))) = '42501/LUAT_KHONG_QUYEN', 'AC5 quản trị không ủy quyền';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a03');   -- UQ phát hành (≠ người đề nghị)
do $$ declare v jsonb; s uuid := pg_temp.id('s1'); begin
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2)$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'AC27 thiếu tu_hop';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b","ly_note_id":"68000000-0000-0000-0000-0000000000b1"}')$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'AC26 khoá ngoài danh sách';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b","rule_id":"x"}')$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'AC26 rule_id do người gọi gửi';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"  ","tinh":"b"}')$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'AC27 ly trống';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a"}')$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'AC27 thiếu tinh';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":5,"tinh":"b"}')$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'ly không phải chữ';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b","phap":"khong"}')$q$, s)) = 'P0001/CHOT_THIEU_TU_HOP', 'phap sai';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b","le":"Sai Dang"}')$q$, s)) = 'P0001/AUDIT_METADATA_KHONG_HOP_LE', 'le sai dạng';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"lien he a@b.vn","tinh":"b"}')$q$, s)) = 'P0001/CO_PII_TRONG_O_CHU', 'AC14 email';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"ma 123456789 nhe"}')$q$, s)) = 'P0001/CO_PII_TRONG_O_CHU', 'AC14 dãy 9 chữ số';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"gọi 0912345678","tinh":"b"}')$q$, s)) = 'P0001/CO_PII_TRONG_O_CHU', 'AC14 số điện thoại';
  assert pg_temp.tt(s) = 'nhap' and pg_temp.ver(s) = 2, 'phát hành lỗi không đổi trạng thái';
  v := pg_temp.phat(s, 2, '{"ly":"Theo quy dinh moi","tinh":"Hop tinh hop ly","san_tinh":"dat"}');
  assert v ->> 'trang_thai' = 'da_phat_hanh', 'AC4 B ≠ A phát hành: ' || v::text;
end $$;
reset role;
do $$ declare t jsonb := (select tu_hop from public.luat_phien_ban where id = pg_temp.id('s1')); begin
  assert (select so_phien_ban from public.luat_phien_ban where id = pg_temp.id('s1')) = 1, 'AC4 số phiên bản';
  assert t ->> 'ly_note_id' is not null and t ->> 'tinh_note_id' is not null and t -> 'rule_versions' = '{"thue.t_bps": 1}'::jsonb
     and t ->> 'phap' = 'dat' and t ->> 'de_xuat_boi' = 'nguoi', 'AC27 tu_hop đủ: ' || t::text;
  assert (select count(*) from public.luat_ghi_chu where he_sinh_thai_id = pg_temp.hst()) = 2, 'đúng hai ghi chú (các lần lỗi lui hết)';
  assert (select noi_dung from public.luat_ghi_chu where id = (t ->> 'ly_note_id')::uuid) = 'Theo quy dinh moi', 'ghi chú giữ chữ';
  assert t::text not like '%Theo quy dinh%' and not exists (select 1 from public.nhat_ky where sau::text like '%Theo quy dinh%'), 'AC27 sổ không chứa chữ tự do';
  assert (select count(*) from public.nhat_ky where ban_ghi_id = pg_temp.id('s1')::text and hanh_dong = 'PHAT_HANH') = 1, 'AC19 một dòng phát hành';
end $$;
-- vòng hai cùng khoá: số phiên bản + 1, bản trước nguyên
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; begin
  v := pg_temp.nhap('thue.t_bps', pg_temp.ca(), '1100', pg_temp.hom_nay() + 5);
  insert into t68 values ('s2', v -> 'id');
  perform pg_temp.denghi(pg_temp.id('s2'), 1);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a02');   -- QH2: quản trị + ủy quyền, ≠ người đề nghị
do $$ declare v jsonb; begin
  v := pg_temp.phat(pg_temp.id('s2'), 2, '{"ly":"Dieu chinh","tinh":"Phu hop"}');
  assert v ->> 'trang_thai' = 'da_phat_hanh', 'vòng hai';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b"}')$q$, pg_temp.id('s2'))) = 'PT409/LECH_PHIEN_BAN', 'AC12 (tuần tự) người sau với version cũ → 409';
end $$;
reset role;
do $$ begin
  assert (select so_phien_ban from public.luat_phien_ban where id = pg_temp.id('s2')) = 2 and (select thay_cho_id from public.luat_phien_ban where id = pg_temp.id('s2')) = pg_temp.id('s1'), 'AC4 +1';
  assert (select count(*) from public.luat_phien_ban where khoa = 'thue.t_bps' and cong_ty_id = pg_temp.ca() and so_phien_ban = 2) = 1, 'không trùng số phiên bản';
  assert public.luat_doc('thue.t_bps', pg_temp.ca()) ->> 'version' = '1', 'bản mới chưa tới ngày thì chưa dùng';
end $$;
-- AC 3: cùng người đề nghị và phát hành (QH2 có cả quản trị lẫn ủy quyền) → chặn, trạng thái không đổi
select pg_temp.la('00000000-0000-0000-0000-000000068a02');
do $$ declare v jsonb; begin
  v := pg_temp.nhap('quyen.t_x', pg_temp.ca(), '1');
  insert into t68 values ('q1', v -> 'id');
  perform pg_temp.denghi(pg_temp.id('q1'), 1);
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b"}')$q$, pg_temp.id('q1'))) = '55000/LUAT_CUNG_NGUOI', 'AC3 cùng người';
  assert pg_temp.tt(pg_temp.id('q1')) = 'nhap' and pg_temp.ver(pg_temp.id('q1')) = 2, 'AC3 trạng thái không đổi';
end $$;
-- nháp nhạy chưa đề nghị → chặn; người đề nghị mất quyền → chặn
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; begin
  v := pg_temp.nhap('kpi.t_y', pg_temp.ca(), '5');
  insert into t68 values ('k1', v -> 'id');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a03');
do $$ begin
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 1, '{"ly":"a","tinh":"b"}')$q$, pg_temp.id('k1'))) = '55000/LUAT_CUNG_NGUOI', 'chưa đề nghị → chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
select pg_temp.denghi(pg_temp.id('k1'), 1);
reset role;
delete from public.quan_tri_he_sinh_thai where nhan_vien_id = '20000000-0000-0000-0000-000000068a01';
select pg_temp.la('00000000-0000-0000-0000-000000068a03');
do $$ begin
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2, '{"ly":"a","tinh":"b"}')$q$, pg_temp.id('k1'))) = '55000/LUAT_DE_NGHI_MAT_QUYEN', 'người đề nghị mất quyền';
end $$;
reset role;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000068a01', '20000000-0000-0000-0000-000000068a01');

-- ═════════════ 7. AC 28 + bất biến: cột ghi-một-lần dùng chung ═════════════
do $$ declare c uuid := pg_temp.id('k1'); begin
  -- tu_hop sai dạng bị CHECK chặn kể cả owner (AC 26 tầng bảng)
  assert pg_temp.ma(format($q$update public.luat_phien_ban set tu_hop = '{"rule_id":"x"}' where id = %L$q$, c)) = '23514', 'tu_hop khoá lạ';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set tu_hop = '{"phap":5}' where id = %L$q$, c)) = '23514', 'tu_hop sai kiểu';
  -- ghi lần đầu NULL → giá trị thành công
  assert pg_temp.ma(format($q$update public.luat_phien_ban set tu_hop = '{"phien_ban":1}' where id = %L$q$, c)) = 'ok', 'ghi lần đầu';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set tu_hop = '{"phien_ban":2}' where id = %L$q$, c)) = '42501/CHI_GHI_MOT_LAN', 'AC28 đổi giá trị';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set tu_hop = null where id = %L$q$, c)) = '42501/CHI_GHI_MOT_LAN', 'AC28 đặt về NULL';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set tu_hop = '{"phien_ban":1}' where id = %L$q$, c)) = 'ok', 'ghi lại cùng giá trị không đổi → được';
  -- bất biến từ INSERT
  assert pg_temp.ma(format($q$update public.luat_phien_ban set khoa = 'nhac.t_bool' where id = %L$q$, c)) = '42501/CHI_GHI_MOT_LAN', 'đổi khoá';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set so_phien_ban = 9 where id = %L$q$, c)) = '42501/CHI_GHI_MOT_LAN', 'đổi số phiên bản';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set nguoi_soan = '20000000-0000-0000-0000-000000068a04' where id = %L$q$, c)) = '42501/CHI_GHI_MOT_LAN', 'đổi người soạn';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set cong_ty_id = null where id = %L$q$, c)) = '42501/CHI_GHI_MOT_LAN', 'công ty → NULL';
  assert pg_temp.ma(format($q$update public.luat_phien_ban set version = version + 2 where id = %L$q$, c)) = '42501/CHI_GHI_VERSION', 'version chỉ +1';
  -- cong_ty_id NULL (cấp HST) không được thành cấp công ty
  assert pg_temp.ma(format($q$update public.luat_phien_ban set cong_ty_id = %L where id = %L$q$, pg_temp.ca(), pg_temp.id('h1'))) in ('42501/CHI_GHI_MOT_LAN', '42501/LUAT_BAN_DA_PHAT_HANH'), 'NULL → công ty';
end $$;
do $$ declare v uuid; begin
  -- nháp cấp HST (chưa phát hành): NULL → giá trị bị chặn bởi bất biến
  insert into public.luat_phien_ban (he_sinh_thai_id, khoa, so_phien_ban, gia_tri, hieu_luc_tu, nguoi_soan)
  values (pg_temp.hst(), 'nhac.t_bool', 1, 'true', current_date, '20000000-0000-0000-0000-000000068a01') returning id into v;
  assert pg_temp.ma(format($q$update public.luat_phien_ban set cong_ty_id = %L where id = %L$q$, pg_temp.ca(), v)) = '42501/CHI_GHI_MOT_LAN', 'AC28 cong_ty_id NULL → giá trị';
  -- N2: nháp → da_phat_hanh bằng UPDATE thẳng (không cờ giao dịch) bị chặn, kể cả owner
  assert pg_temp.ma(format($q$update public.luat_phien_ban set trang_thai = 'da_phat_hanh', nguoi_phat_hanh = '20000000-0000-0000-0000-000000068a01', phat_hanh_luc = now() where id = %L$q$, v)) = '42501/LUAT_BAN_DA_PHAT_HANH', 'N2 nháp lên đã phát hành bằng UPDATE thẳng';
  assert (select trang_thai from public.luat_phien_ban where id = v) = 'nhap', 'N2 nháp còn nguyên';
end $$;
-- luat_uy_quyen: ghi-một-lần revoked_at, nhật ký cấp / thu, không xoá
do $$ declare u uuid; begin
  insert into public.luat_uy_quyen (nhan_vien_id, he_sinh_thai_id) values ('20000000-0000-0000-0000-000000068a08', pg_temp.hst()) returning id into u;
  assert (select count(*) from public.nhat_ky where bang = 'luat_uy_quyen' and ban_ghi_id = u::text) = 1, 'AC19 cấp ủy quyền ghi nhật ký';
  assert pg_temp.ma(format($q$update public.luat_uy_quyen set revoked_at = now() where id = %L$q$, u)) = 'ok', 'thu hồi lần đầu';
  assert (select count(*) from public.nhat_ky where bang = 'luat_uy_quyen' and ban_ghi_id = u::text) = 2, 'AC19 thu hồi ghi nhật ký';
  assert pg_temp.ma(format($q$update public.luat_uy_quyen set revoked_at = now() + interval '1 day' where id = %L$q$, u)) = '42501/CHI_GHI_MOT_LAN', 'đổi revoked_at';
  assert pg_temp.ma(format($q$update public.luat_uy_quyen set revoked_at = null where id = %L$q$, u)) = '42501/CHI_GHI_MOT_LAN', 'hoàn tác thu hồi';
  assert pg_temp.ma(format($q$update public.luat_uy_quyen set hieu_luc_tu = hieu_luc_tu + 1 where id = %L$q$, u)) = '42501/CHI_GHI_MOT_LAN', 'đổi hiệu lực';
  assert pg_temp.ma(format($q$delete from public.luat_uy_quyen where id = %L$q$, u)) = '42501/CHI_GHI_THEM', 'xoá ủy quyền';
  -- ủy quyền đã thu hồi không còn quyền
  assert not public.luat_co_uy_quyen('20000000-0000-0000-0000-000000068a08', pg_temp.hst(), null), 'thu hồi rồi vẫn còn quyền';
  assert public.luat_co_uy_quyen('20000000-0000-0000-0000-000000068a03', pg_temp.hst(), pg_temp.ca()), 'ủy quyền cả HST không có hiệu lực';
  assert not public.luat_co_uy_quyen('20000000-0000-0000-0000-000000068a04', pg_temp.hst(), pg_temp.ca()), 'người không ủy quyền có quyền';
end $$;
-- ghi chú chỉ ghi thêm; PII bị chặn ở bảng; yeu_cau_ghi
do $$ declare g uuid := (select id from public.luat_ghi_chu limit 1); begin
  assert pg_temp.ma(format($q$update public.luat_ghi_chu set noi_dung = 'x' where id = %L$q$, g)) = '42501/CHI_GHI_THEM', 'sửa ghi chú';
  assert pg_temp.ma(format($q$delete from public.luat_ghi_chu where id = %L$q$, g)) = '42501/CHI_GHI_THEM', 'xoá ghi chú';
  assert pg_temp.ma('truncate public.luat_ghi_chu') = '42501/CHI_GHI_THEM', 'làm rỗng ghi chú';
  assert pg_temp.ma($q$insert into public.luat_ghi_chu (he_sinh_thai_id, loai, noi_dung, tao_boi) values ('30000000-0000-0000-0000-000000068a01', 'ly', 'goi 0912345678', '20000000-0000-0000-0000-000000068a01')$q$) = 'P0001', 'PII ở ghi chú';
  assert pg_temp.ma($q$update public.luat_khoa set mo_ta = 'a@b.vn' where ma = 'nhac.t_ngay'$q$) = 'P0001', 'PII ở mô tả khoá';
  assert pg_temp.ma($q$update public.luat_khoa set kieu_gia_tri = 'bool' where ma = 'nhac.t_ngay'$q$) = '42501/CHI_GHI_MOT_LAN', 'đổi kiểu khoá';
  -- khuôn K7: yeu_cau_ghi
  assert pg_temp.ma($q$update public.yeu_cau_ghi set ket_qua = '{"id":"68000000-0000-0000-0000-0000000000c1","version":9}' where request_id = '68000000-0000-0000-0000-0000000000a1'$q$) = '42501/CHI_GHI_MOT_LAN', 'ket_qua ghi một lần';
  assert pg_temp.ma($q$update public.yeu_cau_ghi set ten_ham = 'x_y' where request_id = '68000000-0000-0000-0000-0000000000a1'$q$) = '42501/CHI_GHI_MOT_LAN', 'ten_ham bất biến';
  assert pg_temp.ma($q$update public.yeu_cau_ghi set cong_ty_id = '10000000-0000-0000-0000-000000068a01' where request_id = '68000000-0000-0000-0000-0000000000a1'$q$) = '42501/CHI_GHI_MOT_LAN', 'cong_ty_id (null) bất biến';
end $$;
-- bảng cũ vẫn xong ghi lần đầu (yeu_cau_xong: NULL → giá trị) — đã chứng minh bằng mọi cửa ghi ở trên

-- ═════════════ 8. Tách công ty / HST, cửa đọc (AC 13, 16, 17) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000068a05');   -- QA
do $$ declare k uuid := pg_temp.id('k1'); begin
  assert pg_temp.ma(format($q$select pg_temp.denghi(%L, 2)$q$, k)) = 'P0002/LUAT_KHONG_TIM_THAY', 'AC13 quản lý công ty không thấy nháp';
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2)$q$, k)) = 'P0002/LUAT_KHONG_TIM_THAY', 'AC13 phát hành nháp không thấy';
  assert pg_temp.ma($q$select public.luat_ban_doc('30000000-0000-0000-0000-000000068a01', '10000000-0000-0000-0000-000000068a01', 'kpi.t_y')$q$) = '42501/LUAT_KHONG_QUYEN', 'lịch sử cần quyền xem';
  assert pg_temp.ma($q$select public.luat_khoa_doc('30000000-0000-0000-0000-000000068a01', '10000000-0000-0000-0000-000000068a01')$q$) = '42501/LUAT_KHONG_QUYEN', 'danh sách khoá cần quyền xem';
  assert (public.luat_hieu_luc('nhac.t_ngay', pg_temp.ca()) ->> 'value') = '8', 'quản lý công ty đọc luật hiệu lực công ty mình';
  assert pg_temp.ma(format($q$select public.luat_hieu_luc('nhac.t_ngay', %L)$q$, pg_temp.cb())) = 'P0002/LUAT_KHONG_TIM_THAY', 'công ty khác (cùng HST) không đọc';
  assert pg_temp.ma($q$select public.luat_hieu_luc('nhac.t_ngay', '10000000-0000-0000-0000-000000068a03')$q$) = 'P0002/LUAT_KHONG_TIM_THAY', 'công ty HST khác';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a04');   -- NV
do $$ declare v jsonb; begin
  assert pg_temp.ma($q$select public.luat_hieu_luc('nhac.t_ngay', '10000000-0000-0000-0000-000000068a01')$q$) = 'P0002/LUAT_KHONG_TIM_THAY', 'nhân viên không đọc trực tiếp';
  v := public.luat_kha_nang();
  assert v ->> 'xem' = 'false' and v ->> 'soan' = 'false' and v ->> 'phat_hanh_thuong' = 'false' and v ->> 'phat_hanh_nhay_cam' = 'false', 'AC17 bốn cờ false: ' || v::text;
  assert pg_temp.ma($q$select public.luat_ban_doc('30000000-0000-0000-0000-000000068a01', '10000000-0000-0000-0000-000000068a01', 'kpi.t_y')$q$) = '42501/LUAT_KHONG_QUYEN', 'AC17 ban_doc';
  assert pg_temp.ma(format($q$select pg_temp.denghi(%L, 2)$q$, pg_temp.id('k1'))) = 'P0002/LUAT_KHONG_TIM_THAY', 'nhân viên không thấy nháp';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a06');   -- QX: quản trị HST khác
do $$ declare v jsonb; begin
  assert pg_temp.ma(format($q$select pg_temp.phat(%L, 2)$q$, pg_temp.id('k1'))) = 'P0002/LUAT_KHONG_TIM_THAY', 'AC13 chéo HST';
  assert pg_temp.ma($q$select public.luat_khoa_doc('30000000-0000-0000-0000-000000068a01')$q$) = '42501/LUAT_KHONG_QUYEN', 'AC16 không thấy HST khác';
  assert pg_temp.ma($q$select public.luat_ban_doc('30000000-0000-0000-0000-000000068a01', null, 'nhac.t_ngay')$q$) = '42501/LUAT_KHONG_QUYEN', 'lịch sử HST khác';
  assert pg_temp.ma($q$select public.luat_thieu_doc('30000000-0000-0000-0000-000000068a01')$q$) = '42501/LUAT_KHONG_QUYEN', 'thiếu luật HST khác';
  v := public.luat_ban_doc('30000000-0000-0000-0000-000000068a02', null, 'nhac.t_ngay');
  assert jsonb_array_length(v -> 'du_lieu') = 0, 'HST mình: không dòng của HST khác';
  assert (public.luat_kha_nang() ->> 'soan') = 'true' and (public.luat_kha_nang() ->> 'phat_hanh_nhay_cam') = 'false', 'QX soạn được, không ủy quyền';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a03');   -- UQ
do $$ declare v jsonb; begin
  v := public.luat_kha_nang();
  assert v ->> 'xem' = 'true' and v ->> 'soan' = 'false' and v ->> 'phat_hanh_thuong' = 'false' and v ->> 'phat_hanh_nhay_cam' = 'true', 'UQ khả năng';
  -- AC 16: người giữ ủy quyền thấy bản chờ của công ty trong HST mình; không lộ người đề nghị
  v := public.luat_khoa_doc(pg_temp.hst(), pg_temp.ca(), null, 'cho_duyet');
  assert exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e ->> 'ma' = 'kpi.t_y' and (e -> 'nhap' ->> 'cho_duyet')::boolean), 'AC16 bản chờ: ' || v::text;
  assert exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e ->> 'ma' = 'quyen.t_x'), 'AC16 quyen.t_x chờ';
  assert not exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e ->> 'ma' = 'thue.t_bps'), 'bản đã phát hành không nằm trong chờ';
  assert v::text not like '%368a01%' and v::text not like '%368a02%', 'AC16 lộ người đề nghị';
  v := public.luat_ban_doc(pg_temp.hst(), pg_temp.ca(), 'thue.t_bps');
  assert jsonb_array_length(v -> 'du_lieu') = 2 and (v -> 'du_lieu' -> 0 ->> 'so_phien_ban') = '2' and v::text not like '%368a0%', 'lịch sử: ' || v::text;
  assert pg_temp.ma($q$select public.luat_ban_doc('30000000-0000-0000-0000-000000068a01', null, 'x.y', 101)$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'limit > 100';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; begin
  v := public.luat_kha_nang();
  assert v ->> 'soan' = 'true' and v ->> 'phat_hanh_thuong' = 'true' and v ->> 'phat_hanh_nhay_cam' = 'false', 'QH khả năng';
end $$;

-- ═════════════ 9. AC 24: thiếu luật ═════════════
-- khoá không cứng, không kpi: thue.t_bps, nhac.t_ngay, nhac.chi_hst, thue.t_bac, quyen.t_x, nhac.t_nhan, nhac.t_cuoi, nhac.t_bool = 8 × 2 công ty = 16;
-- đã có luật hiệu lực hôm nay: nhac.t_ngay (A, B), thue.t_bps (A) = 3  →  13
-- (HST H còn công ty tự tạo khi dựng HST: đếm động; công ty nào cũng thừa hưởng luật cấp HST của nhac.t_ngay)
do $$ declare v jsonb; v_tat jsonb := '[]'; v_sau jsonb := null; i int := 0; n int := 0;
  v_nct int := (select count(*) from public.cong_ty where he_sinh_thai_id = pg_temp.hst() and dang_hoat_dong); v_exp int; begin
  v_exp := 8 * v_nct - (v_nct + 1);
  v := public.luat_thieu_doc(pg_temp.hst(), null, 100);
  assert (v ->> 'tong')::int = v_exp and jsonb_array_length(v -> 'du_lieu') = v_exp and (v ->> 'con_nua')::boolean = false, 'thiếu luật: ' || (v ->> 'tong');
  assert exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e ->> 'khoa' = 'thue.t_bps' and e ->> 'cong_ty_id' = pg_temp.cb()::text), 'thue.t_bps thiếu ở B';
  assert not exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e ->> 'khoa' = 'thue.t_bps' and e ->> 'cong_ty_id' = pg_temp.ca()::text), 'thue.t_bps đủ ở A';
  assert not exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e ->> 'khoa' in ('luat.cung', 'kpi.t_y', 'nhac.t_ngay')), 'khoá cứng / kpi / đã đủ không nằm trong thiếu';
  -- phân trang 5 dòng một trang: đủ 13, không trùng
  loop
    v := public.luat_thieu_doc(pg_temp.hst(), null, 5, v_sau ->> 'after_ma', (v_sau ->> 'after_cong_ty')::uuid);
    n := n + jsonb_array_length(v -> 'du_lieu'); i := i + 1;
    v_tat := v_tat || (v -> 'du_lieu');
    exit when not (v ->> 'con_nua')::boolean or i > 5;
    v_sau := v -> 'next';
  end loop;
  assert n = v_exp and i = ceil(v_exp / 5.0) and (select count(distinct e) from jsonb_array_elements(v_tat) e) = v_exp, 'phân trang thiếu luật: n=' || n || ' trang=' || i;
  -- ngày tương lai xa: luật hiệu lực + 10 ngày của A có hiệu lực → vẫn thiếu cho B; ngày hôm nay - 1: thiếu hết 16
  assert (public.luat_thieu_doc(pg_temp.hst(), pg_temp.hom_nay() - 1, 100) ->> 'tong')::int = 8 * v_nct, 'trước mọi hiệu lực thiếu hết';
end $$;

-- ═════════════ 10. AC 15: cửa danh sách có trần ═════════════
reset role;
insert into public.luat_khoa (ma, kieu_gia_tri, anh_huong) select 'zz.k' || lpad(n::text, 3, '0'), 'so_nguyen', 'thuong' from generate_series(1, 120) n;
select pg_temp.la('00000000-0000-0000-0000-000000068a01');
do $$ declare v jsonb; v2 jsonb; begin
  v := public.luat_khoa_doc(pg_temp.hst());
  assert jsonb_array_length(v -> 'du_lieu') = 25 and (v ->> 'con_nua')::boolean and v -> 'next' ->> 'after' = v -> 'du_lieu' -> 24 ->> 'ma', 'AC15 mặc định 25 + next';
  v2 := public.luat_khoa_doc(pg_temp.hst(), null, null, null, null, 100, v -> 'next' ->> 'after');
  assert jsonb_array_length(v2 -> 'du_lieu') = 100 and (v2 -> 'du_lieu' -> 0 ->> 'ma') > (v -> 'du_lieu' -> 24 ->> 'ma'), 'trang kế tiếp theo con trỏ';
  assert pg_temp.ma($q$select public.luat_khoa_doc('30000000-0000-0000-0000-000000068a01', null, null, null, null, 101)$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'AC15 limit 101 → lỗi, không cắt im lặng';
  assert pg_temp.ma($q$select public.luat_khoa_doc('30000000-0000-0000-0000-000000068a01', null, null, 'sai')$q$) = 'P0001/LUAT_DAU_VAO_SAI', 'bộ lọc lạ';
  v := public.luat_khoa_doc(pg_temp.hst(), null, 'zz', null, null, 100);
  assert jsonb_array_length(v -> 'du_lieu') = 100 and (v ->> 'con_nua')::boolean, 'lọc theo miền';
  v := public.luat_khoa_doc(pg_temp.hst(), pg_temp.ca(), 'nhac', 'co_nhap');
  assert not exists (select 1 from jsonb_array_elements(v -> 'du_lieu') e where e -> 'nhap' = 'null'::jsonb), 'lọc co_nhap';
end $$;

-- ═════════════ 11. AC 18: mọi cửa đọc chạy được trong giao dịch chỉ đọc (để cuối: không quay về đọc-ghi được) ═════════════
set transaction_read_only = on;
do $$ declare v jsonb; begin
  v := public.luat_hieu_luc('nhac.t_ngay', pg_temp.ca());
  v := public.luat_kha_nang();
  v := public.luat_khoa_doc(pg_temp.hst());
  v := public.luat_ban_doc(pg_temp.hst(), pg_temp.ca(), 'nhac.t_ngay');
  v := public.luat_thieu_doc(pg_temp.hst());
  assert pg_temp.ma($q$select public.luat_nhap(gen_random_uuid(), '30000000-0000-0000-0000-000000068a01', null, 'nhac.t_bool', 'false')$q$) like '25006%', 'cửa ghi bị chặn trong giao dịch chỉ đọc';
end $$;

rollback;
