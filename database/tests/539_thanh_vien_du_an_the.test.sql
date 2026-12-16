-- Kiểm 539: thành viên dự án cho hộp phân công — người phụ trách / tham gia các thẻ trong chuỗi, cùng công ty với thẻ đang mở, kèm khối
--   và bộ phận; người ngoài chuỗi không có; công ty khác / HST khác bị chặn. Fixture chép từ test 538 (đổi 538 → 539). ROLLBACK.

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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005390' || x)::uuid, 'u539' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000539a01', 'h-539', 'H539'), ('30000000-0000-0000-0000-000000539a02', 'h-539b', 'H539b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000539c01', '30000000-0000-0000-0000-000000539a01', 'ct539a', 'Công ty 539A'),
  ('10000000-0000-0000-0000-000000539c02', '30000000-0000-0000-0000-000000539a02', 'ct539x', 'Công ty 539X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005390' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000539a02' else '30000000-0000-0000-0000-000000539a01' end::uuid,
  ('00000000-0000-0000-0000-0000005390' || x)::uuid, 'NV539 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000539001', '10000000-0000-0000-0000-000000539c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000539002', '10000000-0000-0000-0000-000000539c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000539003', '10000000-0000-0000-0000-000000539c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000539004', '10000000-0000-0000-0000-000000539c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000539005', '10000000-0000-0000-0000-000000539c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000539a01', '20000000-0000-0000-0000-000000539001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000539a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000539c01'), ('ad', '20000000-0000-0000-0000-000000539001'), ('nv', '20000000-0000-0000-0000-000000539002'),
  ('n2', '20000000-0000-0000-0000-000000539003'), ('x', '20000000-0000-0000-0000-000000539004'), ('ql', '20000000-0000-0000-0000-000000539005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000539a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000539001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 539", "phu_trach_id": "20000000-0000-0000-0000-000000539002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000539003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000539001');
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
reset role;

-- ── Thêm: quản đốc 06 (cùng công ty A), khối SX + LĐ cho A, thẻ SX, đơn SX con, thẻ Lắp đặt; công ty B cùng HST (xưởng khác) ──
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000539006', 'u539006@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000539006', '30000000-0000-0000-0000-000000539a01', '00000000-0000-0000-0000-000000539006', 'QĐ 539', '2024-01-01');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000539c03', '30000000-0000-0000-0000-000000539a01', 'ct539b', 'Xưởng 539B');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000539006', '10000000-0000-0000-0000-000000539c01', 'quan_doc_xuong', '2024-01-01');
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000539005'
where nhan_vien_id = '20000000-0000-0000-0000-000000539002' and cong_ty_id = '10000000-0000-0000-0000-000000539c01';
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000539c01'::uuid, 'san_xuat'),
  ('10000000-0000-0000-0000-000000539c01'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000539c03'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000539a01' and k.ma = v.ma on conflict do nothing;
insert into t values ('qd', '20000000-0000-0000-0000-000000539006'), ('b', '10000000-0000-0000-0000-000000539c03');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000539a01' and ma in ('san_xuat', 'ldvc');
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap) values
  ('50000000-0000-0000-0000-000000539d01', '30000000-0000-0000-0000-000000539a01', pg_temp.v('a'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 901, 'SX 539', pg_temp.v('qd'), pg_temp.v('ad'), current_date + 20),
  ('50000000-0000-0000-0000-000000539d02', '30000000-0000-0000-0000-000000539a01', pg_temp.v('a'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 902, 'LĐ 539', pg_temp.v('n2'), pg_temp.v('ad'), current_date + 20),
  ('50000000-0000-0000-0000-000000539d03', '30000000-0000-0000-0000-000000539a01', pg_temp.v('a'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 903, 'Đơn phát sinh 539', pg_temp.v('qd'), pg_temp.v('ad'), current_date + 20);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('deal'), '50000000-0000-0000-0000-000000539d01', 'tay:san_xuat', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000539d01', '50000000-0000-0000-0000-000000539d02', 'tay:ldvc', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000539d01', '50000000-0000-0000-0000-000000539d03', 'tay:phat_sinh:x', null, 'tom_tat');
insert into t values ('sx', '50000000-0000-0000-0000-000000539d01'), ('ld', '50000000-0000-0000-0000-000000539d02'), ('sxc', '50000000-0000-0000-0000-000000539d03');

create function pg_temp.o(p_ps uuid, p_vai text) returns public.ban_ghi_viec language sql security definer as $$
  select * from public.ban_ghi_viec where phat_sinh_id = p_ps and ps_vai = p_vai order by tao_luc desc limit 1 $$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK'; exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
grant execute on function pg_temp.o(uuid, text), pg_temp.loi(text) to authenticated;
-- pg_temp.tin(nv, mẫu) có sẵn từ fixture 510

-- bộ phận Sản xuất cho QĐ ở công ty A; một nhân viên A (03 = N2) không thuộc chuỗi sẽ bị loại khỏi thẻ LĐ để kiểm "ngoài chuỗi"
insert into public.phong_ban (id, cong_ty_id, ten) values ('70000000-0000-0000-0000-000000539f01', pg_temp.v('a'), 'Sản xuất 539');
update public.thanh_vien set phong_ban_id = '70000000-0000-0000-0000-000000539f01'
where nhan_vien_id = pg_temp.v('qd') and cong_ty_id = pg_temp.v('a');

select pg_temp.la('00000000-0000-0000-0000-000000539001');
do $$ declare v jsonb := public.thanh_vien_du_an_the(pg_temp.v('sx')); qd jsonb; nv jsonb; n2 jsonb; begin
  select e into qd from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('qd');
  select e into nv from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('nv');
  select e into n2 from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('n2');
  assert qd ->> 'phong_ban' = 'Sản xuất 539' and qd -> 'khoi' ? 'san_xuat', 'QĐ: phụ trách SX, có bộ phận: ' || coalesce(qd::text, '-');
  assert nv -> 'khoi' ? 'crm', 'NV: phụ trách deal → khối CRM';
  assert n2 -> 'khoi' ? 'lap_dat' and n2 -> 'khoi' ? 'crm', 'N2: tham gia deal + phụ trách LĐ → hai khối: ' || coalesce(n2::text, '-');
  assert not exists (select 1 from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('ql')), 'QL không ở thẻ nào trong chuỗi → không có';
  assert v::text not like '%so_tien%', 'không tiền';
  -- gọi từ deal hay từ thẻ LĐ: cùng chuỗi
  assert jsonb_array_length(public.thanh_vien_du_an_the(pg_temp.v('deal'))) = jsonb_array_length(v), 'cùng chuỗi từ deal';
end $$;
reset role;
-- thẻ SX ở công ty B: người giữ thẻ ở công ty A không còn là "cùng công ty" với thẻ SX → không có trong danh sách gọi từ thẻ SX
select set_config('app.doi_ban_giao_sx', pg_temp.v('sx')::text, true);   -- 567: thẻ SX nối deal chỉ đổi công ty qua doi_ban_giao_sx (cờ này)
update public.ban_ghi set cong_ty_id = pg_temp.v('b') where id = pg_temp.v('sx');
select pg_temp.la('00000000-0000-0000-0000-000000539001');
do $$ begin
  assert public.thanh_vien_du_an_the(pg_temp.v('sx')) = '[]', 'thẻ ở công ty B: không ai của A';
end $$;
reset role;
update public.ban_ghi set cong_ty_id = pg_temp.v('a') where id = pg_temp.v('sx');
select pg_temp.la('00000000-0000-0000-0000-000000539004');
do $$ begin
  assert pg_temp.loi(format('select public.thanh_vien_du_an_the(%L)', pg_temp.v('deal'))) = 'CHAN', 'HST khác bị chặn';
end $$;
reset role;
do $$ begin assert not has_function_privilege('anon', 'public.thanh_vien_du_an_the(uuid)', 'execute'), 'anon không gọi được'; end $$;

rollback;
