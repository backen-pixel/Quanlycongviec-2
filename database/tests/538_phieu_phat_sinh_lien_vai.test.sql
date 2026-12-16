-- Kiểm 538: phiếu phát sinh liên vai (Đợt 1). Fixture chép từ test 510 (đổi số 511 → 538), thêm quản đốc, thẻ SX + Lắp đặt cùng công ty,
--   một công ty khác (PS10). Kiểm: tự tạo ô, tự đóng, đảo / xoá, đóng tay có lý do, nhắc chưa xem, đọc không số tiền, chặn người ngoài. ROLLBACK.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005380' || x)::uuid, 'u538' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000538a01', 'h-538', 'H538'), ('30000000-0000-0000-0000-000000538a02', 'h-538b', 'H538b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000538c01', '30000000-0000-0000-0000-000000538a01', 'ct538a', 'Công ty 538A'),
  ('10000000-0000-0000-0000-000000538c02', '30000000-0000-0000-0000-000000538a02', 'ct538x', 'Công ty 538X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005380' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000538a02' else '30000000-0000-0000-0000-000000538a01' end::uuid,
  ('00000000-0000-0000-0000-0000005380' || x)::uuid, 'NV538 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000538001', '10000000-0000-0000-0000-000000538c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000538002', '10000000-0000-0000-0000-000000538c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000538003', '10000000-0000-0000-0000-000000538c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000538004', '10000000-0000-0000-0000-000000538c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000538005', '10000000-0000-0000-0000-000000538c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000538a01', '20000000-0000-0000-0000-000000538001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000538a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000538c01'), ('ad', '20000000-0000-0000-0000-000000538001'), ('nv', '20000000-0000-0000-0000-000000538002'),
  ('n2', '20000000-0000-0000-0000-000000538003'), ('x', '20000000-0000-0000-0000-000000538004'), ('ql', '20000000-0000-0000-0000-000000538005');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000538a01' and ma = 'crm';
-- tin của một người (đọc bằng quyền gốc)
create function pg_temp.tin(p_nv uuid, p_mau text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = p_nv and noi_dung like p_mau $$;

do $$ begin
  assert pg_temp.v('ql') in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm'))
     and pg_temp.v('nv') not in (select public.nguoi_quan_ly_module(pg_temp.v('a'), 'crm')), 'QL là người chốt tiền, NV thì không';
end $$;

-- Deal (NV phụ trách, N2 tham gia), hoá đơn 11.000.000 (10 tr + thuế 10%)
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị 538", "phu_trach_id": "20000000-0000-0000-0000-000000538002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000538003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000538001');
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
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000538006', 'u538006@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000538006', '30000000-0000-0000-0000-000000538a01', '00000000-0000-0000-0000-000000538006', 'QĐ 538', '2024-01-01');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000538c03', '30000000-0000-0000-0000-000000538a01', 'ct538b', 'Xưởng 538B');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000538006', '10000000-0000-0000-0000-000000538c01', 'quan_doc_xuong', '2024-01-01');
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000538005'
where nhan_vien_id = '20000000-0000-0000-0000-000000538002' and cong_ty_id = '10000000-0000-0000-0000-000000538c01';
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000538c01'::uuid, 'san_xuat'),
  ('10000000-0000-0000-0000-000000538c01'::uuid, 'vc_lap_dat'), ('10000000-0000-0000-0000-000000538c03'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000538a01' and k.ma = v.ma on conflict do nothing;
insert into t values ('qd', '20000000-0000-0000-0000-000000538006'), ('b', '10000000-0000-0000-0000-000000538c03');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000538a01' and ma in ('san_xuat', 'ldvc');
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap) values
  ('50000000-0000-0000-0000-000000538d01', '30000000-0000-0000-0000-000000538a01', pg_temp.v('a'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 901, 'SX 538', pg_temp.v('qd'), pg_temp.v('ad'), current_date + 20),
  ('50000000-0000-0000-0000-000000538d02', '30000000-0000-0000-0000-000000538a01', pg_temp.v('a'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 902, 'LĐ 538', pg_temp.v('n2'), pg_temp.v('ad'), current_date + 20),
  ('50000000-0000-0000-0000-000000538d03', '30000000-0000-0000-0000-000000538a01', pg_temp.v('a'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 903, 'Đơn phát sinh 538', pg_temp.v('qd'), pg_temp.v('ad'), current_date + 20);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('deal'), '50000000-0000-0000-0000-000000538d01', 'tay:san_xuat', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000538d01', '50000000-0000-0000-0000-000000538d02', 'tay:ldvc', null, 'tom_tat'),
  ('50000000-0000-0000-0000-000000538d01', '50000000-0000-0000-0000-000000538d03', 'tay:phat_sinh:x', null, 'tom_tat');
insert into t values ('sx', '50000000-0000-0000-0000-000000538d01'), ('ld', '50000000-0000-0000-0000-000000538d02'), ('sxc', '50000000-0000-0000-0000-000000538d03');

create function pg_temp.o(p_ps uuid, p_vai text) returns public.ban_ghi_viec language sql security definer as $$
  select * from public.ban_ghi_viec where phat_sinh_id = p_ps and ps_vai = p_vai order by tao_luc desc limit 1 $$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK'; exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
grant execute on function pg_temp.o(uuid, text), pg_temp.loi(text) to authenticated;
-- pg_temp.tin(nv, mẫu) có sẵn từ fixture 510

-- ── 1. Có phí chờ khách → ô Sale "Lấy ý khách" trên deal, người giữ = Sale phụ trách (NV), hạn 2 ngày làm việc, NV được báo ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 3000000, "cho_khach": true, "ghi_chu": "Khách thêm kệ"}') = 'OK', 'ghi chờ khách';
  insert into t values ('p', pg_temp.id_cho());
end $$;
reset role;
do $$ declare v public.ban_ghi_viec := pg_temp.o(pg_temp.v('p'), 'sale_y_khach'); begin
  assert v.id is not null and v.ban_ghi_id = pg_temp.v('deal') and v.nguoi_lam_id = pg_temp.v('nv') and v.xong_luc is null, 'ô Sale: ' || to_jsonb(v)::text;
  assert v.han = public.cong_ngay_lam(pg_temp.v('a'), (now() at time zone 'Asia/Ho_Chi_Minh')::date, 2), 'hạn 2 ngày làm việc';
  assert v.ps_nguon = 'khach' and v.ps_khoi = 'crm' and v.tieu_de not like '%3.000.000%' and v.tieu_de not like '%3000000%', 'nguồn / khối / không số tiền';
  assert pg_temp.tin(pg_temp.v('nv'), 'Phát sinh cần bạn xử lý — Lấy ý khách%') = 1, 'NV được báo';
  assert pg_temp.o(pg_temp.v('p'), 'ke_toan') is null, 'chưa có ô Kế toán khi khách chưa đồng ý';
end $$;

-- ── 2. Khách đồng ý → ô Sale tự đóng; ô Kế toán mở cho người chốt tiền (QL) ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin perform public.dong_y_phat_sinh(pg_temp.v('p')); end $$;
reset role;
do $$ declare s public.ban_ghi_viec := pg_temp.o(pg_temp.v('p'), 'sale_y_khach'); k public.ban_ghi_viec := pg_temp.o(pg_temp.v('p'), 'ke_toan'); begin
  assert s.xong_luc is not null and s.dong_ly_do = 'Khách đã đồng ý', 'ô Sale tự đóng';
  assert k.id is not null and k.nguoi_lam_id = pg_temp.v('ql') and k.xong_luc is null, 'ô Kế toán cho người chốt tiền: ' || coalesce(to_jsonb(k)::text, '-');
end $$;

-- ── 3. Thêm ô Xưởng (PS1) → thẻ SX, người giữ QĐ; QĐ mở → đã xem; nối đơn SX con → ô Xưởng tự đóng ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L)', pg_temp.v('p'), 'xuong')) = 'OK', 'thêm ô Xưởng';
end $$;
reset role;
do $$ declare x public.ban_ghi_viec := pg_temp.o(pg_temp.v('p'), 'xuong'); begin
  assert x.ban_ghi_id = pg_temp.v('sx') and x.nguoi_lam_id = pg_temp.v('qd') and x.ps_khoi = 'san_xuat', 'ô Xưởng trên thẻ SX: ' || to_jsonb(x)::text;
  assert x.tieu_de = 'Làm phần phát sinh: Thêm kệ', 'ô ngoài deal không chép ghi chú: ' || x.tieu_de;
  insert into t values ('ox', x.id);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000538002');
do $$ begin perform public.xem_o_phat_sinh(pg_temp.v('ox')); end $$;
reset role;
do $$ begin assert (pg_temp.o(pg_temp.v('p'), 'xuong')).xem_luc is null, 'NV không phải người giữ: không ghi đã xem'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000538006');
do $$ begin perform public.xem_o_phat_sinh(pg_temp.v('ox')); end $$;
reset role;
do $$ begin assert (pg_temp.o(pg_temp.v('p'), 'xuong')).xem_luc is not null, 'QĐ đã xem'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin perform public.noi_don_phat_sinh(pg_temp.v('sxc'), pg_temp.v('p')); end $$;
reset role;
do $$ begin
  assert (pg_temp.o(pg_temp.v('p'), 'xuong')).dong_ly_do like 'Đã có đơn phát sinh%', 'ô Xưởng tự đóng khi nối đơn SX';
end $$;

-- ── 4. Thu đủ hoá đơn phát sinh → ô Kế toán tự đóng ──
insert into t select 'hd_p', hoa_don_id from public.ban_ghi_phat_sinh where id = pg_temp.v('p');
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  perform public.ghi_khoan_thu(pg_temp.v('hd_p'), jsonb_build_object('so_tien', 3000000));
end $$;
reset role;
do $$ begin assert (pg_temp.o(pg_temp.v('p'), 'ke_toan')).dong_ly_do = 'Hoá đơn đã thu đủ', 'ô Kế toán tự đóng'; end $$;

-- ── 5. Khách bớt: đảo phát sinh → phiếu mới có ô Xưởng "Bỏ phần đã bớt" (vì có đơn SX nối); đơn SX con kết thúc → ô đó tự đóng ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin assert pg_temp.dao(3000000, pg_temp.v('p')) = 'OK', 'đảo'; end $$;
reset role;
do $$ declare x public.ban_ghi_viec := pg_temp.o(pg_temp.v('giam'), 'xuong'); begin
  assert x.id is not null and x.tieu_de like 'Bỏ phần đã bớt:%' and x.nguoi_lam_id = pg_temp.v('qd'), 'ô Bỏ phần đã bớt: ' || coalesce(to_jsonb(x)::text, '-');
  assert pg_temp.tin(pg_temp.v('qd'), 'Phát sinh cần bạn xử lý — Bỏ phần đã bớt%') = 1, 'QĐ được báo';
end $$;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('sxc');
do $$ begin assert (pg_temp.o(pg_temp.v('giam'), 'xuong')).dong_ly_do = 'Đơn SX của phần đã bớt đã dừng', 'ô Bỏ phần tự đóng'; end $$;

-- ── 6. Sự cố thiếu hàng trên thẻ Lắp đặt, cần xưởng → ô Xưởng (thẻ SX cha) + ô Sale "Báo khách"; ghi đã báo khách → đóng; đóng sự cố → đóng hết ──
-- như hàm ghi sự cố (471): mức đọc từ app.su_co
select set_config('app.su_co', 'thieu_hang', true);
insert into public.ban_ghi_phat_sinh (id, ban_ghi_id, loai_ten, co_phi, ghi_chu, nguoi_tao)
values ('60000000-0000-0000-0000-000000538e01', pg_temp.v('ld'), 'Sự cố', false, 'Thiếu 1 cánh', pg_temp.v('n2'));
select set_config('app.su_co', '', true);
update public.ban_ghi_phat_sinh set can_xuong = true where id = '60000000-0000-0000-0000-000000538e01';
insert into t values ('sc', '60000000-0000-0000-0000-000000538e01');
do $$ begin
  assert (pg_temp.o(pg_temp.v('sc'), 'xuong')).ban_ghi_id = pg_temp.v('sx') and (pg_temp.o(pg_temp.v('sc'), 'xuong')).tieu_de like 'Xử lý sự cố:%', 'ô Xưởng của sự cố trên thẻ SX cha';
  assert (pg_temp.o(pg_temp.v('sc'), 'sale_bao_khach')).ban_ghi_id = pg_temp.v('deal'), 'ô Báo khách trên deal';
end $$;
insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (pg_temp.v('deal'), pg_temp.v('nv'), 'Đã báo khách — sự cố thiếu cánh · qua Zalo');
do $$ begin
  assert (pg_temp.o(pg_temp.v('sc'), 'sale_bao_khach')).dong_ly_do = 'Đã ghi báo khách', 'ô Báo khách tự đóng khi ghi đã báo';
end $$;
update public.ban_ghi_phat_sinh set dong_luc = now(), cach_xu_ly = 'Đã giao bù cánh' where id = pg_temp.v('sc');
do $$ begin assert (pg_temp.o(pg_temp.v('sc'), 'xuong')).dong_ly_do = 'Sự cố đã đóng', 'đóng sự cố → ô còn mở đóng theo'; end $$;

-- ── 7. Lịch lắp: thêm ô lịch lắp (trên thẻ LĐ, người giữ N2) → đổi ngày lấy hàng → tự đóng ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.ps('{"co_phi": false, "ghi_chu": "Khách đổi màu"}') = 'OK', 'ghi không phí';
end $$;
reset role;
insert into t select 'p2', id from public.ban_ghi_phat_sinh where ban_ghi_id = pg_temp.v('deal') and ghi_chu = 'Khách đổi màu';
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L)', pg_temp.v('p2'), 'lich_lap')) = 'OK', 'thêm ô lịch lắp'; end $$;
reset role;
do $$ begin assert (pg_temp.o(pg_temp.v('p2'), 'lich_lap')).ban_ghi_id = pg_temp.v('ld') and (pg_temp.o(pg_temp.v('p2'), 'lich_lap')).nguoi_lam_id = pg_temp.v('n2'), 'ô lịch lắp trên LĐ'; end $$;
update public.ban_ghi set ngay_giao = current_date + 15 where id = pg_temp.v('ld');
do $$ begin assert (pg_temp.o(pg_temp.v('p2'), 'lich_lap')).dong_ly_do like 'Đã xếp ngày lấy hàng%', 'ô lịch lắp tự đóng'; end $$;

-- ── 8. Đóng tay "Không cần làm": thiếu lý do chặn; X (HST khác) bị chặn; người giữ đóng được, người ghi được báo, có nhật ký ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L)', pg_temp.v('p2'), 'xuong')) = 'OK', 'thêm ô Xưởng cho p2'; end $$;
reset role;
insert into t select 'ox2', id from public.ban_ghi_viec where phat_sinh_id = pg_temp.v('p2') and ps_vai = 'xuong';
select pg_temp.la('00000000-0000-0000-0000-000000538004');
do $$ begin assert pg_temp.loi(format('select public.dong_o_phat_sinh(%L, %L)', pg_temp.v('ox2'), 'Không cần làm gì cả')) = 'CHAN', 'X bị chặn'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000538006');
do $$ begin
  assert pg_temp.loi(format('select public.dong_o_phat_sinh(%L, %L)', pg_temp.v('ox2'), 'ngắn')) like '%cần lý do%', 'lý do ngắn bị chặn';
  assert pg_temp.loi(format('select public.dong_o_phat_sinh(%L, %L)', pg_temp.v('ox2'), 'Đổi màu không đụng xưởng')) = 'OK', 'QĐ đóng được';
end $$;
reset role;
do $$ begin
  assert (pg_temp.o(pg_temp.v('p2'), 'xuong')).dong_ly_do = 'Không cần làm: Đổi màu không đụng xưởng', 'lý do lưu';
  assert pg_temp.tin(pg_temp.v('ad'), 'Ô phát sinh đóng "Không cần làm"%') = 1, 'người ghi phát sinh (AD) được báo';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_viec' and ban_ghi_id = pg_temp.v('ox2')::text and sau ->> 'ly_do' = 'Đổi màu không đụng xưởng'), 'nhật ký';
end $$;

-- ── 9. Xoá phát sinh còn ô mở → ô tự đóng, người giữ được báo ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 2000000, "cho_khach": true, "ghi_chu": "Thêm đèn"}') = 'OK', 'ghi p3';
end $$;
reset role;
insert into t select 'p3', id from public.ban_ghi_phat_sinh where ban_ghi_id = pg_temp.v('deal') and ghi_chu = 'Thêm đèn';
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin perform public.xoa_phat_sinh(pg_temp.v('p3')); end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.ban_ghi_viec where ps_vai = 'sale_y_khach' and dong_ly_do = 'Phát sinh đã bị xoá' and tieu_de like '%Thêm đèn%'), 'ô tự đóng khi xoá';
  assert pg_temp.tin(pg_temp.v('nv'), 'Không cần làm nữa — Lấy ý khách%Thêm đèn%') = 1, 'người giữ được báo';
end $$;

-- ── 10. Nhắc chưa xem (PS6): quá 24 giờ → nhắc người giữ; quá 48 giờ → báo quản lý (QL là quản lý của NV) ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 1000000, "cho_khach": true, "ghi_chu": "Thêm tay nắm"}') = 'OK', 'ghi p4';
end $$;
reset role;
insert into t select 'p4', id from public.ban_ghi_phat_sinh where ban_ghi_id = pg_temp.v('deal') and ghi_chu = 'Thêm tay nắm';
update public.ban_ghi_viec set tao_luc = now() - interval '25 hours' where phat_sinh_id = pg_temp.v('p4');
do $$ begin
  perform public.nhac_phat_sinh();
  assert pg_temp.tin(pg_temp.v('nv'), 'Phát sinh chưa xem sau 24 giờ%Thêm tay nắm%') = 1, 'nhắc người giữ';
  perform public.nhac_phat_sinh();
  assert pg_temp.tin(pg_temp.v('nv'), 'Phát sinh chưa xem sau 24 giờ%Thêm tay nắm%') = 1, 'không nhắc lặp';
end $$;
update public.ban_ghi_viec set tao_luc = now() - interval '49 hours' where phat_sinh_id = pg_temp.v('p4');
do $$ begin
  perform public.nhac_phat_sinh();
  assert pg_temp.tin(pg_temp.v('ql'), 'Báo quản lý: phát sinh NV538 02 chưa xem sau 48 giờ%') = 1, 'báo quản lý';
end $$;

-- ── 11. PS10: thẻ SX ở công ty khác (B) → không tạo ô, báo rõ ──
select set_config('app.doi_ban_giao_sx', pg_temp.v('sx')::text, true);   -- 567: thẻ SX nối deal chỉ đổi công ty qua doi_ban_giao_sx (cờ này)
update public.ban_ghi set cong_ty_id = pg_temp.v('b') where id = pg_temp.v('sx');
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L)', pg_temp.v('p4'), 'xuong')) like 'Không có thẻ của phần này trong cùng công ty%', 'khác công ty: không tạo ô';
end $$;
reset role;
update public.ban_ghi set cong_ty_id = pg_temp.v('a') where id = pg_temp.v('sx');

-- ── 12. Đọc: không số tiền; X (HST khác) bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ declare v jsonb := public.o_phat_sinh_the(pg_temp.v('deal')); m jsonb := public.phat_sinh_dang_mo(pg_temp.v('deal')); begin
  assert jsonb_array_length(v) >= 3 and v::text not like '%so_tien%' and v::text not like '%3000000%', 'ô trên deal, không số tiền: ' || left(v::text, 300);
  assert exists (select 1 from jsonb_array_elements(m) e where (e ->> 'id')::uuid = pg_temp.v('p4')), 'phiếu p4 đang mở';
  assert not exists (select 1 from jsonb_array_elements(m) e where (e ->> 'id')::uuid = pg_temp.v('p')), 'phiếu p đã đóng hết không trong danh sách mở';
  assert m::text not like '%so_tien%', 'phiếu không số tiền';
  assert public.phat_sinh_dang_mo(pg_temp.v('sx')) = m, 'gọi bằng thẻ Sản xuất trong chuỗi → cùng danh sách của deal';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000538004');
do $$ begin
  assert pg_temp.loi(format('select public.o_phat_sinh_the(%L)', pg_temp.v('deal'))) = 'CHAN', 'X không đọc ô';
  assert pg_temp.loi(format('select public.phat_sinh_dang_mo(%L)', pg_temp.v('deal'))) = 'CHAN', 'X không đọc phiếu';
  assert pg_temp.loi(format('select public.them_o_phat_sinh(%L, %L)', pg_temp.v('p4'), 'ke_toan')) = 'CHAN', 'X không thêm ô';
end $$;
reset role;

-- ── 13. PS12: loại kiểu "trong ngày" → hạn hôm nay; cấu hình chỉ quản trị HST sửa ──
update public.module_phat_sinh_loai set kieu_han = 'trong_ngay' where id = pg_temp.v('l');
select pg_temp.la('00000000-0000-0000-0000-000000538001');
do $$ begin
  assert pg_temp.ps('{"co_phi": true, "so_tien": 500000, "cho_khach": true, "ghi_chu": "Thêm ốc"}') = 'OK', 'ghi p5';
  perform public.dat_cau_hinh_phat_sinh(pg_temp.v('a'), '{"han_xuong": 3}');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000538002');
do $$ begin assert pg_temp.loi(format('select public.dat_cau_hinh_phat_sinh(%L, %L)', pg_temp.v('a'), '{"han_xuong": 9}')) = 'CHAN', 'NV không sửa cấu hình'; end $$;
reset role;
do $$ begin
  assert (select han from public.ban_ghi_viec where ps_vai = 'sale_y_khach' and tieu_de like '%Thêm ốc%') = (now() at time zone 'Asia/Ho_Chi_Minh')::date, 'hạn trong ngày';
  assert (select han_xuong from public.phat_sinh_cau_hinh where cong_ty_id = pg_temp.v('a')) = 3, 'cấu hình đã sửa';
  assert not has_function_privilege('authenticated', 'public.nhac_phat_sinh()', 'execute')
     and not has_function_privilege('authenticated', 'public.tao_o_phat_sinh(uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.o_phat_sinh_the(uuid)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
