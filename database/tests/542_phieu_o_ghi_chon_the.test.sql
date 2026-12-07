-- Kiểm 542: "Thêm ô" chọn thẻ + lời ghi; thẻ ngoài dự án / sai loại bị chặn; ô Lịch lắp của phiếu có đơn lắp riêng không tự đóng theo ngày lấy hàng mới.
--   Fixture chép từ test 538 (đổi 538 → 542). ROLLBACK.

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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005420' || x)::uuid, 'u542' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000542a01', 'h-542', 'H542'), ('30000000-0000-0000-0000-000000542a02', 'h-542b', 'H542b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000542c01', '30000000-0000-0000-0000-000000542a01', 'ct542a', 'Công ty 542A'),
  ('10000000-0000-0000-0000-000000542c02', '30000000-0000-0000-0000-000000542a02', 'ct542x', 'Công ty 542X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005420' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000542a02' else '30000000-0000-0000-0000-000000542a01' end::uuid,
  ('00000000-0000-0000-0000-0000005420' || x)::uuid, 'NV542 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000542001', '10000000-0000-0000-0000-000000542c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000542002', '10000000-0000-0000-0000-000000542c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000542003', '10000000-0000-0000-0000-000000542c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000542004', '10000000-0000-0000-0000-000000542c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000542005', '10000000-0000-0000-0000-000000542c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000542a01', '20000000-0000-0000-0000-000000542001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000542a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000542c01'), ('ad', '20000000-0000-0000-0000-000000542001'), ('nv', '20000000-0000-0000-0000-000000542002'),
  ('n2', '20000000-0000-0000-0000-000000542003'), ('x', '20000000-0000-0000-0000-000000542004'), ('ql', '20000000-0000-0000-0000-000000542005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000542a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000542001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 542", "phu_trach_id": "20000000-0000-0000-0000-000000542002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000542003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000542001');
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
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000542006', 'u542006@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000542006', '30000000-0000-0000-0000-000000542a01', '00000000-0000-0000-0000-000000542006', 'QĐ 542', '2024-01-01');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000542c03', '30000000-0000-0000-0000-000000542a01', 'ct542b', 'Xưởng 542B');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000542006', '10000000-0000-0000-0000-000000542c01', 'quan_doc_xuong', '2024-01-01');
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000542005'
where nhan_vien_id = '20000000-0000-0000-0000-000000542002' and cong_ty_id = '10000000-0000-0000-0000-000000542c01';
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000542c01'::uuid, 'san_xuat'),
  ('10000000-0000-0000-0000-000000542c01'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000542c03'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000542a01' and k.ma = v.ma on conflict do nothing;
insert into t values ('qd', '20000000-0000-0000-0000-000000542006'), ('b', '10000000-0000-0000-0000-000000542c03');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000542a01' and ma in ('san_xuat', 'ldvc');
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap) values
  ('50000000-0000-0000-0000-000000542d01', '30000000-0000-0000-0000-000000542a01', pg_temp.v('a'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 901, 'SX 542', pg_temp.v('qd'), pg_temp.v('ad'), current_date + 20),
  ('50000000-0000-0000-0000-000000542d02', '30000000-0000-0000-0000-000000542a01', pg_temp.v('a'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 902, 'LĐ 542', pg_temp.v('n2'), pg_temp.v('ad'), current_date + 20),
  ('50000000-0000-0000-0000-000000542d03', '30000000-0000-0000-0000-000000542a01', pg_temp.v('a'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 903, 'Đơn phát sinh 542', pg_temp.v('qd'), pg_temp.v('ad'), current_date + 20);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('deal'), '50000000-0000-0000-0000-000000542d01', 'tay:san_xuat', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000542d01', '50000000-0000-0000-0000-000000542d02', 'tay:ldvc', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000542d01', '50000000-0000-0000-0000-000000542d03', 'tay:phat_sinh:x', null, 'tom_tat');
insert into t values ('sx', '50000000-0000-0000-0000-000000542d01'), ('ld', '50000000-0000-0000-0000-000000542d02'), ('sxc', '50000000-0000-0000-0000-000000542d03');

create function pg_temp.o(p_ps uuid, p_vai text) returns public.ban_ghi_viec language sql security definer as $$
  select * from public.ban_ghi_viec where phat_sinh_id = p_ps and ps_vai = p_vai order by tao_luc desc limit 1 $$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK'; exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
grant execute on function pg_temp.o(uuid, text), pg_temp.loi(text) to authenticated;
-- pg_temp.tin(nv, mẫu) có sẵn từ fixture 510

select pg_temp.la('00000000-0000-0000-0000-000000542001');
do $$ begin
  assert pg_temp.ps('{"co_phi": false, "ghi_chu": "Khách đổi màu cánh 542"}') = 'OK', 'ghi phát sinh';
  insert into t select 'p', (x ->> 'id')::uuid from jsonb_array_elements(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') x
    where x ->> 'ghi_chu' = 'Khách đổi màu cánh 542';
end $$;
-- danh sách thẻ dự án: có deal, SX, LĐ
do $$ declare v jsonb := public.the_trong_du_an(pg_temp.v('deal')); begin
  assert exists (select 1 from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('sxc')), 'có thẻ SX con: ' || v::text;
  assert exists (select 1 from jsonb_array_elements(v) e where (e ->> 'id')::uuid = pg_temp.v('ld')), 'có thẻ LĐ';
end $$;
-- chọn thẻ SX con + lời ghi → ô nằm đúng thẻ, mô tả là lời ghi
do $$ declare v uuid; o public.ban_ghi_viec; begin
  v := public.them_o_phat_sinh(pg_temp.v('p'), 'xuong', pg_temp.v('sxc'), 'Đổi màu cánh tủ dưới sang trắng mờ, 2 tấm đã cắt bỏ');
  select * into o from public.ban_ghi_viec where id = v;
  assert o.ban_ghi_id = pg_temp.v('sxc') and o.mo_ta like 'Đổi màu cánh%', 'ô trên thẻ đã chọn có lời ghi: ' || to_jsonb(o)::text;
  -- đã có ô Xưởng mở ở #sxc → chọn thẻ SX khác bị chặn
  assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L, %L)', pg_temp.v('p'), 'xuong', pg_temp.v('sx'))) <> 'OK', 'trùng ô ở thẻ khác bị chặn';
  -- thẻ Lắp đặt cho ô Xưởng: sai loại
  assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L, %L)', pg_temp.v('p'), 'sale_bao_khach', pg_temp.v('ld'))) <> 'OK', 'sai loại thẻ bị chặn';
  -- thẻ ngoài dự án
  assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L, %L)', pg_temp.v('p'), 'lich_lap', gen_random_uuid())) <> 'OK', 'thẻ ngoài dự án bị chặn';
end $$;
-- mở tab Phát sinh của thẻ SX con: người giữ ô (QĐ) đánh dấu đã xem; người khác gọi không đổi gì
do $$ begin assert public.xem_o_phat_sinh_the(pg_temp.v('sxc')) = 0, 'NV không giữ ô → 0'; end $$;
reset role;
select pg_temp.la((select n.auth_user_id from public.nhan_vien n join public.ban_ghi_viec v on v.nguoi_lam_id = n.id where v.phat_sinh_id = pg_temp.v('p') and v.ps_vai = 'xuong'));
do $$ begin
  assert public.xem_o_phat_sinh_the(pg_temp.v('sxc')) = 1, 'người giữ ô xem → 1';
end $$;
reset role;
do $$ begin assert (select xem_luc is not null from public.ban_ghi_viec where phat_sinh_id = pg_temp.v('p') and ps_vai = 'xuong'), 'đã xem'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000542001');
-- ô Lịch lắp chọn LĐ; phiếu có đơn lắp riêng (lần 2) → ngày lấy hàng mới của LĐ không đóng ô
do $$ declare v uuid; begin
  v := public.them_o_phat_sinh(pg_temp.v('p'), 'lich_lap', pg_temp.v('ld'), 'Lắp lần 2 cho phần làm lại');
  insert into t values ('oll', v);
end $$;
reset role;
update public.ban_ghi set lap_rieng = true, phat_sinh_id = pg_temp.v('p') where id = pg_temp.v('sxc');
update public.ban_ghi set ngay_giao = current_date + 3 where id = pg_temp.v('ld');
do $$ begin
  assert (select xong_luc is null from public.ban_ghi_viec where id = pg_temp.v('oll')), 'ô Lịch lắp lần 2 vẫn mở sau ngày lấy hàng lần trước';
end $$;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('ld');
do $$ begin
  assert (select xong_luc is not null from public.ban_ghi_viec where id = pg_temp.v('oll')), 'thẻ Lắp đặt kết thúc → ô đóng';
  assert not has_function_privilege('authenticated', 'public.ps_chuoi_du_an(uuid)', 'execute'), 'hàm nội bộ';
end $$;

rollback;
