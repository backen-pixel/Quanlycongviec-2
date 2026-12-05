-- Kiểm 533: Công nợ có hạn / số quá hạn theo đợt (trừ dần theo hạn như 482), nhãn hoá đơn đã đảo (493), danh sách deal đã chốt
--   chưa có hoá đơn theo quyền xem tiền. Fixture chép từ test 510 (đổi số 511 → 533). ROLLBACK.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005330' || x)::uuid, 'u533' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000533a01', 'h-533', 'H533'), ('30000000-0000-0000-0000-000000533a02', 'h-533b', 'H533b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000533c01', '30000000-0000-0000-0000-000000533a01', 'ct533a', 'Công ty 533A'),
  ('10000000-0000-0000-0000-000000533c02', '30000000-0000-0000-0000-000000533a02', 'ct533x', 'Công ty 533X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005330' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000533a02' else '30000000-0000-0000-0000-000000533a01' end::uuid,
  ('00000000-0000-0000-0000-0000005330' || x)::uuid, 'NV533 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000533001', '10000000-0000-0000-0000-000000533c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000533002', '10000000-0000-0000-0000-000000533c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000533003', '10000000-0000-0000-0000-000000533c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000533004', '10000000-0000-0000-0000-000000533c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000533005', '10000000-0000-0000-0000-000000533c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000533a01', '20000000-0000-0000-0000-000000533001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000533a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000533c01'), ('ad', '20000000-0000-0000-0000-000000533001'), ('nv', '20000000-0000-0000-0000-000000533002'),
  ('n2', '20000000-0000-0000-0000-000000533003'), ('x', '20000000-0000-0000-0000-000000533004'), ('ql', '20000000-0000-0000-0000-000000533005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000533a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000533001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 533", "phu_trach_id": "20000000-0000-0000-0000-000000533002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000533003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000533001');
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

-- ── G7: phát sinh 3 tr có phí rồi đảo → hoá đơn tăng 'bi_dao', hoá đơn giảm 'dao', hoá đơn chính không nhãn ──
select pg_temp.la('00000000-0000-0000-0000-000000533001');
do $$ declare v jsonb; begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 3000000, "ghi_chu": "Khách thêm kệ"}') = 'OK', 'ghi phát sinh có phí';
  insert into t select 'p', (x ->> 'id')::uuid from jsonb_array_elements(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') x where (x ->> 'so_tien')::numeric > 0;
  assert pg_temp.dao(3000000, pg_temp.v('p')) = 'OK', 'đảo';
  v := public.ds_chung_tu(pg_temp.v('a'), 'hoa_don');
  assert jsonb_array_length(v) = 3, '3 hoá đơn: ' || v::text;
  assert (select count(*) from jsonb_array_elements(v) x where x ->> 'dao' = 'bi_dao' and (x ->> 'tong_tien')::numeric > 0) = 1, 'hoá đơn tăng bị đảo';
  assert (select count(*) from jsonb_array_elements(v) x where x ->> 'dao' = 'dao' and (x ->> 'tong_tien')::numeric < 0) = 1, 'hoá đơn giảm là đảo';
  assert (select count(*) from jsonb_array_elements(v) x where x ->> 'id' = pg_temp.v('hd')::text and x -> 'dao' = 'null') = 1, 'hoá đơn chính không nhãn';
end $$;

-- ── G5: đợt Cọc 5 tr (quá 3 ngày), Còn lại 6 tr (+30); thu 2 tr → quá hạn 3 tr, hạn đợt sớm nhất chưa đủ = Cọc ──
select pg_temp.la('00000000-0000-0000-0000-000000533001');
do $$ declare v jsonb; begin
  perform public.luu_dot_tt(pg_temp.v('deal'), jsonb_build_array(jsonb_build_object('ten', 'Cọc', 'so_tien', 5000000, 'han', current_date - 3),
    jsonb_build_object('ten', 'Còn lại', 'so_tien', 6000000, 'han', current_date + 30)));
  perform public.ghi_khoan_thu(pg_temp.v('hd'), jsonb_build_object('so_tien', 2000000));
  v := (select x from jsonb_array_elements(public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}')) x where x ->> 'id' = pg_temp.v('hd')::text);
  assert (v ->> 'dot_qua_han')::numeric = 3000000 and (v ->> 'dot_han')::date = current_date - 3, 'quá hạn theo đợt: ' || v::text;
  -- thu thêm 4 tr (tổng 6): Cọc đủ, Còn lại thiếu 5 → không quá hạn, hạn sớm nhất chưa đủ = Còn lại
  perform public.ghi_khoan_thu(pg_temp.v('hd'), jsonb_build_object('so_tien', 4000000));
  v := (select x from jsonb_array_elements(public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}')) x where x ->> 'id' = pg_temp.v('hd')::text);
  assert (v ->> 'dot_qua_han')::numeric = 0 and (v ->> 'dot_han')::date = current_date + 30, 'hết quá hạn: ' || v::text;
  -- báo giá không có trường đợt
  assert (select bool_and(x -> 'dot_han' = 'null') from jsonb_array_elements(public.ds_chung_tu(pg_temp.v('a'), 'bao_gia')) x), 'báo giá không có đợt';
end $$;
reset role;

-- ── Việc 3: deal đã chốt chưa có hoá đơn ──
insert into t select 'thang', g.id from public.module_buoc g join public.module_pipeline p on p.id = g.pipeline_id
  where g.module_id = pg_temp.v('m_crm') and p.cong_ty_id is null and g.nhom = 'deal' and g.loai = 'thang' and g.dang_hoat_dong order by g.thu_tu limit 1;
insert into t select 'mo', g.id from public.module_buoc g join public.module_pipeline p on p.id = g.pipeline_id
  where g.module_id = pg_temp.v('m_crm') and p.cong_ty_id is null and g.nhom = 'deal' and g.loai is distinct from 'thang' and g.loai is distinct from 'huy' and g.dang_hoat_dong order by g.thu_tu limit 1;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000533d01', '30000000-0000-0000-0000-000000533a01', pg_temp.v('a'), pg_temp.v('m_crm'), pg_temp.v('thang'), 901, 'Deal chốt chưa HĐ', pg_temp.v('nv'), pg_temp.v('nv'), now()),
  ('50000000-0000-0000-0000-000000533d02', '30000000-0000-0000-0000-000000533a01', pg_temp.v('a'), pg_temp.v('m_crm'), pg_temp.v('mo'), 902, 'Deal đang chạy', pg_temp.v('nv'), pg_temp.v('nv'), null);
update public.ban_ghi set buoc_id = pg_temp.v('thang') where id = pg_temp.v('deal');   -- deal có hoá đơn cũng đã chốt
select pg_temp.la('00000000-0000-0000-0000-000000533001');
do $$ declare v jsonb := public.ds_deal_chua_hoa_don(pg_temp.v('a')); begin
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'id' = '50000000-0000-0000-0000-000000533d01', 'chỉ deal chốt chưa có hoá đơn: ' || v::text;
  assert not (v -> 0 ? 'tong_tien') and not (v -> 0 ? 'gia_tri'), 'không trả số tiền';
end $$;
-- N2 (không xem tiền), X (HST khác): rỗng
select pg_temp.la('00000000-0000-0000-0000-000000533003');
do $$ begin assert public.ds_deal_chua_hoa_don(pg_temp.v('a')) = '[]', 'N2 không thấy'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000533004');
do $$ begin assert public.ds_deal_chua_hoa_don(pg_temp.v('a')) = '[]', 'X không thấy'; end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.ds_deal_chua_hoa_don(uuid)', 'execute'), 'anon không gọi được';
end $$;

rollback;
