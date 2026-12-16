-- Kiểm 480: deal còn hoá đơn / khoản thu / thẻ con đang mở thì không xoá (gợi ý Thua / huỷ); deal trống xoá như cũ.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004800' || x)::uuid, 'u480' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000480a01', 'h-480', 'H480'), ('30000000-0000-0000-0000-000000480a02', 'h-480b', 'H480b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000480c01', '30000000-0000-0000-0000-000000480a01', 'ct480a', 'Công ty 480A'),
  ('10000000-0000-0000-0000-000000480c02', '30000000-0000-0000-0000-000000480a02', 'ct480x', 'Công ty 480X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004800' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000480a02' else '30000000-0000-0000-0000-000000480a01' end::uuid,
  ('00000000-0000-0000-0000-0000004800' || x)::uuid, 'NV480 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000480001', '10000000-0000-0000-0000-000000480c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000480002', '10000000-0000-0000-0000-000000480c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000480003', '10000000-0000-0000-0000-000000480c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000480004', '10000000-0000-0000-0000-000000480c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000480005', '10000000-0000-0000-0000-000000480c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000480a01', '20000000-0000-0000-0000-000000480001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000480a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000480c01'), ('ad', '20000000-0000-0000-0000-000000480001'), ('nv', '20000000-0000-0000-0000-000000480002'),
  ('n2', '20000000-0000-0000-0000-000000480003'), ('x', '20000000-0000-0000-0000-000000480004'), ('ql', '20000000-0000-0000-0000-000000480005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000480a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000480001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 480", "phu_trach_id": "20000000-0000-0000-0000-000000480002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000480003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

-- Deal 2: không chứng từ, có thẻ con (thẻ CRM khác nối vào) đang mở
select pg_temp.la('00000000-0000-0000-0000-000000480001');
do $$ begin
  insert into t values ('deal2', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'), '{"tieu_de": "Deal 2"}'));
  insert into t values ('con', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'), '{"tieu_de": "Thẻ con"}'));
  insert into t values ('deal3', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'), '{"tieu_de": "Deal 3 trống"}'));
end $$;
reset role;
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
values (pg_temp.v('deal2'), pg_temp.v('con'), 'tay:san_xuat', null, 'tom_tat');

-- ── Người không quyền chốt / chéo công ty: bị chặn trước mọi thứ (như 244) ──
select pg_temp.la('00000000-0000-0000-0000-000000480002');
do $$ begin assert pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal3'), 'Khách ảo')) = 'CHAN', 'NV không chốt'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000480003');
do $$ begin assert pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal'), 'Khách ảo')) = 'CHAN', 'N2 không chốt, không xem tiền'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000480004');
do $$ begin assert pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal'), 'Khách ảo')) = 'CHAN', 'X (HST khác)'; end $$;

-- ── AD: deal còn hoá đơn → chặn, gợi ý Thua / huỷ; thu tiền → thêm "khoản thu"; huỷ được hoá đơn khi chưa thu ──
select pg_temp.la('00000000-0000-0000-0000-000000480001');
do $$ declare v text; begin
  v := pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal'), 'Khách bỏ'));
  assert v like 'Không xoá được deal còn 1 hoá đơn chưa huỷ.%Thua / huỷ%', 'chặn deal có hoá đơn: ' || v;
  assert v !~ '11[.,]?000[.,]?000', 'câu lỗi không có số tiền';
  perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 2000000}');
  v := pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal'), 'Khách bỏ'));
  assert v like 'Không xoá được deal còn 1 hoá đơn chưa huỷ, 1 khoản thu.%', 'thêm khoản thu: ' || v;
  v := pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal2'), 'Trùng'));
  assert v like 'Không xoá được deal còn 1 thẻ con đang mở.%', 'thẻ con mở: ' || v;
  assert pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal3'), 'Trùng thẻ')) = 'OK', 'deal trống xoá được như cũ';
end $$;
reset role;
do $$ begin
  assert (select da_xoa_luc is null from public.ban_ghi where id = pg_temp.v('deal')) and (select da_xoa_luc is null from public.ban_ghi where id = pg_temp.v('deal2')),
    'deal bị chặn không bị đánh dấu xoá';
  assert (select da_xoa_luc is not null from public.ban_ghi where id = pg_temp.v('deal3')), 'deal trống đã xoá';
end $$;
-- thẻ con kết thúc → deal 2 xoá được; thẻ con cũng là CRM nhưng không còn con nào → xoá được
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('con');
select pg_temp.la('00000000-0000-0000-0000-000000480001');
do $$ begin
  assert pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v('deal2'), 'Trùng')) = 'OK', 'thẻ con đã kết thúc → xoá được';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.xoa_the(uuid, text, boolean)', 'execute')
     and has_function_privilege('authenticated', 'public.xoa_the(uuid, text, boolean)', 'execute'), 'quyền gọi hàm';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.xoa_the(uuid, text, boolean)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
