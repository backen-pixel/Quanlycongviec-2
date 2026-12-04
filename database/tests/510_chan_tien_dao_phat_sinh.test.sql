-- Kiểm 510 #2, #3 + 511 V2-1 (docs/soat/tien.md): đảo phát sinh không làm mất / trừ hai lần tiền nợ. Fixture chép từ test 483 (đổi số 483 → 511).
--   #2 trước 510: đảo phát sinh "chờ khách" → hoá đơn giảm trừ vào nợ thật (11 tr → 8 tr); đồng ý sau đó vẫn được.
--   #3 trước 510: xoá phát sinh tăng đã bị đảo → hoá đơn tăng huỷ, hoá đơn giảm còn (14 → 11 → 8 tr). ROLLBACK.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005110' || x)::uuid, 'u511' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000511a01', 'h-511', 'H511'), ('30000000-0000-0000-0000-000000511a02', 'h-511b', 'H511b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000511c01', '30000000-0000-0000-0000-000000511a01', 'ct511a', 'Công ty 511A'),
  ('10000000-0000-0000-0000-000000511c02', '30000000-0000-0000-0000-000000511a02', 'ct511x', 'Công ty 511X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005110' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000511a02' else '30000000-0000-0000-0000-000000511a01' end::uuid,
  ('00000000-0000-0000-0000-0000005110' || x)::uuid, 'NV511 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000511001', '10000000-0000-0000-0000-000000511c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000511002', '10000000-0000-0000-0000-000000511c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000511003', '10000000-0000-0000-0000-000000511c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000511004', '10000000-0000-0000-0000-000000511c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000511005', '10000000-0000-0000-0000-000000511c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000511a01', '20000000-0000-0000-0000-000000511001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000511a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000511c01'), ('ad', '20000000-0000-0000-0000-000000511001'), ('nv', '20000000-0000-0000-0000-000000511002'),
  ('n2', '20000000-0000-0000-0000-000000511003'), ('x', '20000000-0000-0000-0000-000000511004'), ('ql', '20000000-0000-0000-0000-000000511005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000511a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000511001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 511", "phu_trach_id": "20000000-0000-0000-0000-000000511002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000511003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000511001');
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

create function pg_temp.dt() returns numeric language sql as $$ select (public.tien_du_an(pg_temp.v('deal')) ->> 'doanh_thu')::numeric $$;
create function pg_temp.dao(p_tien numeric, p_dao uuid) returns text language plpgsql as $$
begin
  insert into t values ('giam', public.ghi_phat_sinh_dao(pg_temp.v('deal'),
    jsonb_build_object('loai_id', pg_temp.v('l'), 'co_phi', true, 'so_tien', p_tien, 'ghi_chu', 'Khách bớt kệ'), p_dao));
  return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
grant execute on function pg_temp.dt(), pg_temp.dao(numeric, uuid) to authenticated;

-- ── #2: phát sinh 3 tr chờ khách; đảo nó → chặn, doanh thu giữ 11 tr ──
select pg_temp.la('00000000-0000-0000-0000-000000511001');
do $$ declare e text; begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 3000000, "cho_khach": true, "ghi_chu": "Khách thêm kệ, chờ xác nhận"}') = 'OK', 'ghi chờ khách';
  insert into t values ('p', pg_temp.id_cho());
  assert pg_temp.dt() = 11000000, 'trước đảo 11 tr';
  e := pg_temp.dao(3000000, pg_temp.v('p'));
  assert e like 'Phát sinh đang chờ khách đồng ý%', 'đảo phát sinh chờ khách phải bị chặn: ' || e;
  assert pg_temp.dt() = 11000000 and pg_temp.so_hd() = 1, 'doanh thu giữ 11 tr, không thêm hoá đơn: ' || pg_temp.dt();
end $$;

-- dữ liệu cũ (trước 510) có dòng chờ khách đã bị đảo → không đồng ý được
reset role;
insert into public.ban_ghi_phat_sinh (id, ban_ghi_id, loai_id, loai_ten, co_phi, dao_id)
values ('70000000-0000-0000-0000-000000511f01', pg_temp.v('deal'), pg_temp.v('l'), 'Thêm kệ', false, pg_temp.v('p'));
select pg_temp.la('00000000-0000-0000-0000-000000511001');
do $$ begin
  assert pg_temp.goi(format('select public.dong_y_phat_sinh(%L)', pg_temp.v('p'))) like 'Phát sinh này đã bị đảo%', 'đồng ý dòng đã bị đảo phải bị chặn';
  assert pg_temp.dt() = 11000000, 'doanh thu giữ 11 tr';
end $$;
reset role;
delete from public.ban_ghi_phat_sinh where id = '70000000-0000-0000-0000-000000511f01';

-- ── Khách đồng ý → 14 tr; khách bớt, đảo 3 tr → 11 tr ──
select pg_temp.la('00000000-0000-0000-0000-000000511001');
do $$ declare e text; begin
  perform public.dong_y_phat_sinh(pg_temp.v('p'));
  assert pg_temp.dt() = 14000000, 'đồng ý → 14 tr: ' || pg_temp.dt();
  e := pg_temp.dao(3000000, pg_temp.v('p'));
  assert e = 'OK' and pg_temp.dt() = 11000000, 'đảo → 11 tr: ' || e || ' / ' || pg_temp.dt();
end $$;

-- ── V2-1 (511): huỷ thẳng hoá đơn của phát sinh tăng đã bị đảo → chặn, giữ 11 tr ──
do $$ declare e text; v_hd uuid; begin
  select (x -> 'hoa_don' ->> 'id')::uuid into v_hd from jsonb_array_elements(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') x
  where (x ->> 'id')::uuid = pg_temp.v('p');
  assert v_hd is not null, 'phát sinh tăng có hoá đơn';
  e := pg_temp.goi(format('select public.doi_trang_thai_chung_tu(%L, %L)', v_hd, 'huy'));
  assert e like 'Phát sinh của hoá đơn này đã bị đảo%', 'huỷ hoá đơn tăng đã bị đảo phải bị chặn: ' || e;
  assert pg_temp.dt() = 11000000, 'doanh thu giữ 11 tr: ' || pg_temp.dt();
end $$;

-- ── #3: xoá phát sinh tăng đã bị đảo → chặn, giữ 11 tr; xoá giảm trước (14 tr) rồi xoá tăng (11 tr) thì được ──
do $$ declare e text; begin
  e := pg_temp.goi(format('select public.xoa_phat_sinh(%L)', pg_temp.v('p')));
  assert e like 'Phát sinh này đã bị đảo bằng phát sinh giảm%', 'xoá tăng đã bị đảo phải bị chặn: ' || e;
  assert pg_temp.dt() = 11000000, 'doanh thu giữ 11 tr: ' || pg_temp.dt();
  e := pg_temp.goi(format('select public.xoa_phat_sinh(%L)', pg_temp.v('giam')));
  assert e = 'OK' and pg_temp.dt() = 14000000, 'xoá giảm trước → 14 tr: ' || e || ' / ' || pg_temp.dt();
  e := pg_temp.goi(format('select public.xoa_phat_sinh(%L)', pg_temp.v('p')));
  assert e = 'OK' and pg_temp.dt() = 11000000, 'rồi xoá tăng → 11 tr: ' || e || ' / ' || pg_temp.dt();
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.ghi_phat_sinh_dao(uuid, jsonb, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.dong_y_phat_sinh(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.xoa_phat_sinh(uuid)', 'execute')
     and has_function_privilege('authenticated', 'public.xoa_phat_sinh(uuid)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
