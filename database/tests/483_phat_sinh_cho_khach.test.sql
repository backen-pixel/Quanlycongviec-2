-- Kiểm 483: phát sinh có phí "chờ khách đồng ý" không lập hoá đơn, không vào công nợ / doanh thu / tổng có phí; khách đồng ý thì lập hoá đơn;
--   từ chối thì xoá. N2 thấy cờ không thấy số; NV không chốt, X (HST khác) bị chặn.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004830' || x)::uuid, 'u483' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000483a01', 'h-483', 'H483'), ('30000000-0000-0000-0000-000000483a02', 'h-483b', 'H483b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000483c01', '30000000-0000-0000-0000-000000483a01', 'ct483a', 'Công ty 483A'),
  ('10000000-0000-0000-0000-000000483c02', '30000000-0000-0000-0000-000000483a02', 'ct483x', 'Công ty 483X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004830' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000483a02' else '30000000-0000-0000-0000-000000483a01' end::uuid,
  ('00000000-0000-0000-0000-0000004830' || x)::uuid, 'NV483 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000483001', '10000000-0000-0000-0000-000000483c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000483002', '10000000-0000-0000-0000-000000483c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000483003', '10000000-0000-0000-0000-000000483c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000483004', '10000000-0000-0000-0000-000000483c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000483005', '10000000-0000-0000-0000-000000483c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000483a01', '20000000-0000-0000-0000-000000483001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000483a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000483c01'), ('ad', '20000000-0000-0000-0000-000000483001'), ('nv', '20000000-0000-0000-0000-000000483002'),
  ('n2', '20000000-0000-0000-0000-000000483003'), ('x', '20000000-0000-0000-0000-000000483004'), ('ql', '20000000-0000-0000-0000-000000483005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000483a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000483001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 483", "phu_trach_id": "20000000-0000-0000-0000-000000483002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000483003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000483001');
do $$ begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[{"ten": "Thêm kệ", "co_phi": true}]');
  insert into t select 'l', id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Thêm kệ';
end $$;
create function pg_temp.ps(p jsonb) returns text language plpgsql as $$
begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l')) || p); return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
grant execute on function pg_temp.ps(jsonb) to authenticated;
-- đọc qua hàm của ứng dụng (người gọi là AD) — bảng tiền không cho đọc thẳng
create function pg_temp.so_hd() returns int language sql as $$
  select count(*)::int from jsonb_array_elements(public.ds_chung_tu_ban_ghi(pg_temp.v('deal')) -> 'chung_tu') x
  where x ->> 'loai' = 'hoa_don' and x ->> 'trang_thai' <> 'huy' $$;
create function pg_temp.id_cho() returns uuid language sql as $$
  select (x ->> 'id')::uuid from jsonb_array_elements(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') x where (x ->> 'cho_khach')::boolean $$;
grant execute on function pg_temp.so_hd(), pg_temp.id_cho() to authenticated;

-- ── AD ghi phát sinh 3 tr "chờ khách đồng ý": không lập hoá đơn, không vào công nợ / doanh thu / tổng có phí ──
select pg_temp.la('00000000-0000-0000-0000-000000483001');
do $$ declare v jsonb; begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 3000000, "cho_khach": true, "ghi_chu": "Khách thêm kệ, chờ xác nhận"}') = 'OK', 'ghi chờ khách';
  assert pg_temp.so_hd() = 1, 'chưa lập hoá đơn';
  insert into t values ('p', pg_temp.id_cho());
  v := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal'));
  assert (v ->> 'tong_co_phi')::numeric = 0 and (v -> 'ds' -> 0 ->> 'cho_khach')::boolean and (v -> 'ds' -> 0 ->> 'so_tien')::numeric = 3000000
     and v -> 'ds' -> 0 -> 'hoa_don' = 'null', 'danh sách: ' || v::text;
  assert (public.tien_du_an(pg_temp.v('deal')) ->> 'doanh_thu')::numeric = 11000000, 'doanh thu không đổi';
  assert (select sum((x ->> 'con_no')::numeric) from jsonb_array_elements(public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}')) x) = 11000000, 'công nợ không đổi';
  -- chờ khách chỉ cho phát sinh có phí tăng
  assert pg_temp.ps('{"co_phi": false, "cho_khach": true}') like '"Chờ khách đồng ý" chỉ dùng%', 'không phí';
  assert pg_temp.ps('{"co_phi": true, "giam": true, "so_tien": 1000, "cho_khach": true, "ghi_chu": "Bớt kệ"}') like '"Chờ khách đồng ý" chỉ dùng%', 'giảm';
end $$;

-- ── N2 (xem thẻ, không xem tiền): thấy cờ chờ, không thấy số tiền; không đồng ý / ghi được ──
select pg_temp.la('00000000-0000-0000-0000-000000483003');
do $$ declare v jsonb := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')); begin
  assert (v -> 'ds' -> 0 ->> 'cho_khach')::boolean and not (v -> 'ds' -> 0 ? 'so_tien') and v ->> 'tong_co_phi' is null, 'N2: ' || v::text;
  assert pg_temp.goi(format('select public.dong_y_phat_sinh(%L)', pg_temp.v('p'))) = 'CHAN', 'N2 không đồng ý được';
end $$;
-- NV (xem tiền, không chốt), X (HST khác): bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000483002');
do $$ begin
  assert pg_temp.goi(format('select public.dong_y_phat_sinh(%L)', pg_temp.v('p'))) = 'CHAN', 'NV không chốt';
  assert pg_temp.ps('{"co_phi": true, "so_tien": 1000, "cho_khach": true}') = 'CHAN', 'NV không ghi có phí';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000483004');
do $$ begin
  assert pg_temp.goi(format('select public.dong_y_phat_sinh(%L)', pg_temp.v('p'))) = 'CHAN', 'X';
  assert pg_temp.goi(format('select public.ds_phat_sinh_ban_ghi(%L)', pg_temp.v('deal'))) = 'CHAN', 'X không xem';
end $$;

-- ── AD: khách đồng ý → lập hoá đơn 3 tr, hết chờ; đồng ý lần nữa lỗi. Phát sinh chờ thứ hai: khách từ chối → xoá, không hoá đơn ──
select pg_temp.la('00000000-0000-0000-0000-000000483001');
do $$ declare v_hd uuid; v jsonb; begin
  v_hd := public.dong_y_phat_sinh(pg_temp.v('p'));
  v := public.chi_tiet_chung_tu(v_hd);
  assert (v ->> 'tong_tien')::numeric = 3000000 and v ->> 'trang_thai' = 'chua_thu' and v ->> 'ghi_chu' like 'Phát sinh: Thêm kệ%', 'hoá đơn 3 tr: ' || v::text;
  assert pg_temp.id_cho() is null and exists (select 1 from jsonb_array_elements(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') x
    where (x ->> 'id')::uuid = pg_temp.v('p') and (x -> 'hoa_don' ->> 'id')::uuid = v_hd), 'hết chờ, trỏ hoá đơn';
  v := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal'));
  assert (v ->> 'tong_co_phi')::numeric = 3000000 and pg_temp.so_hd() = 2, 'tổng có phí + 1 hoá đơn';
  assert pg_temp.goi(format('select public.dong_y_phat_sinh(%L)', pg_temp.v('p'))) like 'Phát sinh này không ở trạng thái chờ%', 'không đồng ý hai lần';
  assert pg_temp.ps('{"co_phi": true, "so_tien": 2000000, "cho_khach": true}') = 'OK', 'chờ thứ hai';
  perform public.xoa_phat_sinh(pg_temp.id_cho());
  assert pg_temp.so_hd() = 2 and pg_temp.id_cho() is null, 'từ chối = xoá';
  -- phát sinh có phí thường vẫn lập hoá đơn ngay như 425
  assert pg_temp.ps('{"co_phi": true, "so_tien": 1000000}') = 'OK' and pg_temp.so_hd() = 3, 'có phí thường như cũ';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_phat_sinh' and sau ->> 'cho_khach' = 'true')
     and exists (select 1 from public.nhat_ky where bang = 'ban_ghi_phat_sinh' and sau ->> 'khach_dong_y' = 'true'), 'nhật ký ghi chờ + đồng ý';
  assert not has_function_privilege('anon', 'public.dong_y_phat_sinh(uuid)', 'execute') and has_function_privilege('authenticated', 'public.dong_y_phat_sinh(uuid)', 'execute')
     and (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.dong_y_phat_sinh(uuid)'::regprocedure), 'quyền gọi hàm';
end $$;

rollback;
