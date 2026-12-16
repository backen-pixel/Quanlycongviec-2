-- Kiểm 482: thợ nhắc đợt quá hạn (Sale; quá 7 ngày → người chốt tiền; không trùng; dời hạn nhắc lại); khối Tiền Tổng quan gồm deal chưa bàn giao
--   xưởng mà có hoá đơn; trang Hạn có mốc đợt thanh toán chỉ cho người xem được tiền.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004820' || x)::uuid, 'u482' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000482a01', 'h-482', 'H482'), ('30000000-0000-0000-0000-000000482a02', 'h-482b', 'H482b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000482c01', '30000000-0000-0000-0000-000000482a01', 'ct482a', 'Công ty 482A'),
  ('10000000-0000-0000-0000-000000482c02', '30000000-0000-0000-0000-000000482a02', 'ct482x', 'Công ty 482X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004820' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000482a02' else '30000000-0000-0000-0000-000000482a01' end::uuid,
  ('00000000-0000-0000-0000-0000004820' || x)::uuid, 'NV482 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000482001', '10000000-0000-0000-0000-000000482c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000482002', '10000000-0000-0000-0000-000000482c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000482003', '10000000-0000-0000-0000-000000482c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000482004', '10000000-0000-0000-0000-000000482c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000482005', '10000000-0000-0000-0000-000000482c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000482a01', '20000000-0000-0000-0000-000000482001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000482a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000482c01'), ('ad', '20000000-0000-0000-0000-000000482001'), ('nv', '20000000-0000-0000-0000-000000482002'),
  ('n2', '20000000-0000-0000-0000-000000482003'), ('x', '20000000-0000-0000-0000-000000482004'), ('ql', '20000000-0000-0000-0000-000000482005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000482a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000482001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 482", "phu_trach_id": "20000000-0000-0000-0000-000000482002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000482003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

-- Deal CHƯA bàn giao xưởng (không thẻ con). Đợt Cọc 5 tr quá hạn 10 ngày, Còn lại 6 tr hạn +3. Chưa thu đồng nào.
select pg_temp.la('00000000-0000-0000-0000-000000482001');
do $$ begin
  perform public.luu_dot_tt(pg_temp.v('deal'), jsonb_build_array(jsonb_build_object('ten', 'Cọc', 'so_tien', 5000000, 'han', current_date - 10),
    jsonb_build_object('ten', 'Còn lại', 'so_tien', 6000000, 'han', current_date + 3)));
end $$;
select pg_temp.goc();

-- ── Thợ nhắc: Sale một tin, quá 7 ngày → người chốt tiền (QL, AD); chạy lại không gửi trùng ──
do $$ declare v int; n public.thong_bao; begin
  v := public.nhac_dot_qua_han();
  assert v = 2, 'một tin Sale + một lượt báo người chốt tiền: ' || v;
  select * into n from public.thong_bao where nhan_vien_id = pg_temp.v('nv') and noi_dung like 'Đợt thanh toán "Cọc"%';
  assert n.id is not null and n.gap and n.ban_ghi_id = pg_temp.v('deal') and n.noi_dung like '%quá hạn%' and n.noi_dung !~ '[0-9][.,][0-9]{3}|[0-9]{6,}', 'Sale: ' || coalesce(n.noi_dung, '-');
  assert pg_temp.tin(pg_temp.v('ql'), 'Đợt thanh toán "Cọc"%hơn 7 ngày%') = 1 and pg_temp.tin(pg_temp.v('ad'), 'Đợt thanh toán "Cọc"%hơn 7 ngày%') = 1, 'QL + AD';
  assert pg_temp.tin(pg_temp.v('nv'), '%Còn lại%') = 0, 'đợt chưa tới hạn không nhắc';
  assert pg_temp.tin(pg_temp.v('n2'), 'Đợt thanh toán%') = 0 and pg_temp.tin(pg_temp.v('x'), 'Đợt thanh toán%') = 0, 'N2 (không quyền tiền), X (HST khác): không tin';
  assert public.nhac_dot_qua_han() = 0, 'không gửi trùng';
end $$;
-- dời hạn (vẫn quá hạn, chưa quá 7 ngày) → nhắc Sale lại, chưa báo người chốt tiền lại
update public.ban_ghi_dot_tt set han = current_date - 2 where ban_ghi_id = pg_temp.v('deal') and ten = 'Cọc';
do $$ begin
  assert public.nhac_dot_qua_han() = 1 and pg_temp.tin(pg_temp.v('nv'), 'Đợt thanh toán "Cọc"%') = 2, 'dời hạn thì nhắc Sale lại';
end $$;

-- ── Tổng quan (khối Tiền): deal chưa bàn giao xưởng mà có hoá đơn vẫn là dự án; đợt quá hạn vào Cần xử lý ──
select pg_temp.la('00000000-0000-0000-0000-000000482001');
do $$ declare v jsonb := public.tien_cac_du_an(pg_temp.v('a')); begin
  assert (v ->> 'so_du_an')::int = 1 and (v ->> 'dot_qua_han')::int = 1 and (v ->> 'con_phai_thu')::numeric = 11000000, 'AD thấy deal: ' || v::text;
  assert exists (select 1 from jsonb_array_elements(v -> 'can_xu_ly') x where x ->> 'loai' = 'dot_qua_han' and x ->> 'ghi_chu' = 'Cọc'), 'Cần xử lý có đợt Cọc';
end $$;
-- ── Trang Hạn: Sale (xem tiền) thấy hai mốc đợt; N2 (xem thẻ, không xem tiền) không thấy; X không thấy gì ──
select pg_temp.la('00000000-0000-0000-0000-000000482002');
do $$ begin
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('a'), 7) where loai = 'dot_tt' and ban_ghi_id = pg_temp.v('deal')) = 2, 'Sale: Cọc + Còn lại';
  assert (select noi_dung from public.ds_han_sap_toi(pg_temp.v('a'), 0) where loai = 'dot_tt') = 'Cọc', 'sắp tới 0 ngày: chỉ Cọc, nội dung là tên đợt';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000482003');
do $$ begin
  assert exists (select 1 from public.chi_tiet_ban_ghi(pg_temp.v('deal'))), 'N2 xem được thẻ';
  assert not exists (select 1 from public.ds_han_sap_toi(pg_temp.v('a'), 7) where loai = 'dot_tt'), 'N2 không thấy lịch thanh toán';
  assert coalesce((public.tien_cac_du_an(pg_temp.v('a')) ->> 'so_du_an')::int, 0) = 0, 'N2 không thấy khối Tiền';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000482004');
do $$ begin
  assert not exists (select 1 from public.ds_han_sap_toi(pg_temp.v('a'), 7)), 'X không thấy mốc công ty A';
  assert public.tien_cac_du_an(pg_temp.v('a')) is null, 'X: khối Tiền công ty A = null';
end $$;

-- ── Thu đủ đợt Cọc → hết quá hạn: không nhắc, không còn trên Hạn / Tổng quan ──
select pg_temp.la('00000000-0000-0000-0000-000000482001');
do $$ begin perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 5000000}'); end $$;
select pg_temp.goc();
update public.ban_ghi_dot_tt set han = current_date - 20 where ban_ghi_id = pg_temp.v('deal') and ten = 'Cọc';
do $$ begin
  assert public.nhac_dot_qua_han() = 0, 'thu đủ thì không nhắc';
  assert not has_function_privilege('authenticated', 'public.nhac_dot_qua_han()', 'execute') and not has_function_privilege('anon', 'public.nhac_dot_qua_han()', 'execute')
     and has_function_privilege('service_role', 'public.nhac_dot_qua_han()', 'execute')
     and not has_function_privilege('authenticated', 'public.dot_qua_han_chua_thu()', 'execute')
     and not has_function_privilege('anon', 'public.ds_han_sap_toi(uuid, int)', 'execute') and not has_function_privilege('anon', 'public.tien_cac_du_an(uuid)', 'execute'),
    'quyền gọi hàm';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000482002');
do $$ begin
  assert (select count(*) from public.ds_han_sap_toi(pg_temp.v('a'), 7) where loai = 'dot_tt') = 1, 'chỉ còn đợt Còn lại';
end $$;

rollback;
