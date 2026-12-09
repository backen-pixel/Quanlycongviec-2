-- Kiểm 130: hành trình deal (CRM → SX → LĐVC, ẩn bước "không cho nguồn xem"), tạo thẻ SX từ deal (tay / theo quy trình, không trùng),
--   loại phát sinh (chỉ quản trị HST), phát sinh không phí / có phí → hoá đơn vào công nợ 086, xoá (đã thu → chặn, chưa thu → huỷ hoá đơn),
--   người không xem tiền không thấy số tiền, HST khác không thấy gì, không đọc thẳng bảng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 01 AD = quản trị HST + quan_tri công ty · 02 NV = nhân viên phụ trách (không quyền chốt) · 03 N2 = tham gia (không xem tiền) · 04 X = HST khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001300' || x)::uuid, 'u130' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000130a01', 'h-130', 'H130'), ('30000000-0000-0000-0000-000000130a02', 'h-130b', 'H130b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000130c01', '30000000-0000-0000-0000-000000130a01', 'ct130a', 'Công ty 130A'),
  ('10000000-0000-0000-0000-000000130c02', '30000000-0000-0000-0000-000000130a02', 'ct130x', 'Công ty 130X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000001300' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000130a02' else '30000000-0000-0000-0000-000000130a01' end::uuid,
  ('00000000-0000-0000-0000-0000001300' || x)::uuid, 'NV130 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000130001', '10000000-0000-0000-0000-000000130c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000130002', '10000000-0000-0000-0000-000000130c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000130003', '10000000-0000-0000-0000-000000130c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000130004', '10000000-0000-0000-0000-000000130c02', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000130a01', '20000000-0000-0000-0000-000000130001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000130a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000130a01';
insert into t select 'm2_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000130a02' and ma = 'crm';
insert into t select 'b_sx_dau', id from public.module_buoc where module_id = (select v from t where k = 'm_san_xuat') and loai = 'bat_dau';
-- 466: phụ trách thẻ Sản xuất theo người mặc định cột đầu (không còn lấy người phụ trách deal) → NV 02 là người mặc định của xưởng cùng công ty
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu)
select v, '10000000-0000-0000-0000-000000130c01', '20000000-0000-0000-0000-000000130002', 1 from t where k = 'b_sx_dau';
insert into t select 'b_crm_thang', id from public.module_buoc where module_id = (select v from t where k = 'm_crm') and loai = 'thang' order by thu_tu limit 1;
do $$ begin assert (select (chuc_nang ->> 'phat_sinh')::boolean and (chuc_nang ->> 'hanh_trinh')::boolean from public.module where id = pg_temp.v('m_crm')), 'bật khối cho CRM'; end $$;

-- ── AD: loại phát sinh; deal giao NV (N2 tham gia), deal 2 cho quy trình ──
select pg_temp.la('00000000-0000-0000-0000-000000130001');
do $$ begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[{"ten": "Thêm kính", "co_phi": true}, {"ten": "Sửa lỗi lắp", "co_phi": false}]');
  insert into t select 'l_kinh', id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Thêm kính';
  insert into t select 'l_sua', id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Sửa lỗi lắp';
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[{"ten": "A"}, {"ten": "a"}]'); raise exception 'LỖI: trùng tên lọt';
    exception when raise_exception then assert sqlerrm like 'Tên loại phát sinh bị trùng%', sqlerrm; end;
  -- sửa một, giữ một (đổi tên giữ id)
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), jsonb_build_array(
    jsonb_build_object('id', pg_temp.v('l_kinh'), 'ten', 'Thêm kính cường lực', 'co_phi', true),
    jsonb_build_object('id', pg_temp.v('l_sua'), 'ten', 'Sửa lỗi lắp', 'co_phi', false)));
  assert (select ten from public.module_phat_sinh_loai where id = pg_temp.v('l_kinh')) = 'Thêm kính cường lực', 'đổi tên giữ id';
  insert into t values ('deal', public.tao_ban_ghi('10000000-0000-0000-0000-000000130c01', pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị C", "phu_trach_id": "20000000-0000-0000-0000-000000130002", "han_chot": "2026-12-20"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000130003'::uuid]);
  insert into t values ('deal2', public.tao_ban_ghi('10000000-0000-0000-0000-000000130c01', pg_temp.v('m_crm'), '{"tieu_de": "Deal có quy trình"}'));
end $$;
reset role;

-- 261: trường Phân loại của Sản xuất là bắt buộc → dữ liệu bàn giao kèm phân loại
create function pg_temp.pl() returns jsonb language sql security definer as $$
  select jsonb_build_object('truong', jsonb_build_object(id, 'Tủ bếp')) from public.module_truong where module_id = pg_temp.v('m_san_xuat') and ten = 'Phân loại' $$;
grant execute on function pg_temp.pl() to authenticated;
update public.module_buoc set tao_san_xuat = true where id = (select buoc_id from public.ban_ghi where id = pg_temp.v('deal'));   -- 279: deal thử coi như đã chốt
-- NV: không cài loại được; hành trình trống + được tạo SX; tạo SX; lần 2 bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000130002');
do $$ declare v jsonb; begin
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[]'); raise exception 'LỖI: NV cài loại phát sinh';
    exception when insufficient_privilege then null; end;
  assert (select count(*) from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm')) = 2, 'NV đọc được loại';
  v := public.hanh_trinh_ban_ghi(pg_temp.v('deal'));
  assert v -> 'goc' ->> 'module_ma' = 'crm' and jsonb_array_length(v -> 'the') = 0 and (v ->> 'tao_sx')::boolean, 'hành trình trống: ' || v::text;
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), null, pg_temp.pl()));
  begin perform public.tao_the_san_xuat(pg_temp.v('deal'), null, pg_temp.pl()); raise exception 'LỖI: tạo SX trùng';
    exception when raise_exception then assert sqlerrm = 'Deal này đã có thẻ Sản xuất', sqlerrm; end;
end $$;
reset role;
do $$ declare s public.ban_ghi; begin
  select * into s from public.ban_ghi where id = pg_temp.v('sx');
  assert s.module_id = pg_temp.v('m_san_xuat') and s.buoc_id = pg_temp.v('b_sx_dau') and s.tieu_de = 'Bếp nhà chị C'
    and s.phu_trach_id = '20000000-0000-0000-0000-000000130002' and s.han_chot = '2026-12-20', 'thẻ SX đúng';
  assert (select canh_id from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('deal')) = 'tay:san_xuat', 'liên kết tay';
  assert exists (select 1 from public.thong_bao where ban_ghi_id = s.id and nhan_vien_id = '20000000-0000-0000-0000-000000130002'), 'báo người được giao';
  -- SX → LĐVC (tóm tắt) và SX → thẻ bí mật (nguồn không được xem)
  insert into t select 'ld', id from (select gen_random_uuid() id) x;
  insert into t select 'bm', id from (select gen_random_uuid() id) x;
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, han_chot, phu_trach_id, nguoi_tao)
  select x.id, s.he_sinh_thai_id, s.cong_ty_id, pg_temp.v('m_ldvc'),
         (select id from public.module_buoc where module_id = pg_temp.v('m_ldvc') and loai = 'bat_dau'), x.so, x.ten, x.han,
         '20000000-0000-0000-0000-000000130001'::uuid, '20000000-0000-0000-0000-000000130001'::uuid
  from (values (pg_temp.v('ld'), 1, 'Lắp chị C', '2020-01-01'::date), (pg_temp.v('bm'), 2, 'Bí mật', null::date)) x(id, so, ten, han);
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, nguon_duoc_xem) values
    (s.id, pg_temp.v('ld'), 'thu_ld', 'tom_tat'), (s.id, pg_temp.v('bm'), 'thu_bm', 'khong');
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000130002');
do $$ declare v jsonb; x jsonb; begin
  v := public.hanh_trinh_ban_ghi(pg_temp.v('deal'));
  assert jsonb_array_length(v -> 'the') = 2 and not (v ->> 'tao_sx')::boolean, 'SX + LĐVC, ẩn thẻ bí mật: ' || (v -> 'the')::text;
  x := v -> 'the' -> 0;
  assert x ->> 'module_ma' = 'san_xuat' and x ->> 'buoc' = 'Tiếp nhận lệnh' and x ->> 'phu_trach' = 'NV130 02' and (x ->> 'sau')::int = 1, 'bước 1: ' || x::text;
  x := v -> 'the' -> 1;
  assert x ->> 'module_ma' = 'ldvc' and (x ->> 'cha_id')::uuid = pg_temp.v('sx') and (x ->> 'sau')::int = 2 and (x ->> 'qua_han')::boolean
    and x ->> 'phu_trach' = 'NV130 01', 'bước 2: ' || x::text;
  assert not (v -> 'the')::text like '%gia_tri%', 'không có tiền';
end $$;
reset role;

-- Quy trình: CRM thắng → Duyệt (quan_tri) → SX. Tạo tay trước thì luồng tới sau KHÔNG tạo trùng.
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000130a01', '30000000-0000-0000-0000-000000130a01', 'Đơn 130',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'duyet', 'loai', 'duyet', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('vai_tro', 'quan_tri')),
      jsonb_build_object('id', 'sx', 'loai', 'module', 'module_id', pg_temp.v('m_san_xuat'), 'x', 0, 'y', 0)),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'e_chot', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thang'), 'den', 'duyet'),
      jsonb_build_object('id', 'e_dy', 'tu', 'duyet', 'tu_cong', 'dong_y', 'den', 'sx'))));
select pg_temp.la('00000000-0000-0000-0000-000000130001');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000130a01');
do $$ declare v_sx uuid; begin
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal2'), null, pg_temp.pl());
  assert (select canh_id from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('deal2')) = 'e_dy', 'đi đúng đường nối của quy trình';
  assert (select luong_nut from public.ban_ghi where id = v_sx) = 'sx', 'thẻ SX gắn nút quy trình';
end $$;
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('b_crm_thang') where id = pg_temp.v('deal2');
select pg_temp.la('00000000-0000-0000-0000-000000130001');
do $$ begin
  perform public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('deal2')), true);
  assert (select count(*) from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('deal2')) = 1, 'luồng không tạo thẻ SX trùng';
end $$;
reset role;

-- ── Phát sinh ──
select pg_temp.la('00000000-0000-0000-0000-000000130002');
do $$ declare v jsonb; begin
  perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_sua'), 'co_phi', false, 'ghi_chu', 'Chỉnh bản lề'));
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_kinh'), 'co_phi', true, 'so_tien', 100000));
    raise exception 'LỖI: NV ghi phát sinh có phí khi thiếu quyền chốt';
    exception when insufficient_privilege then null; end;
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), '{"co_phi": false}'); raise exception 'LỖI: thiếu loại lọt';
    exception when raise_exception then assert sqlerrm like 'Chọn loại phát sinh%', sqlerrm; end;
  begin perform * from public.ban_ghi_phat_sinh; raise exception 'LỖI: đọc thẳng bảng phát sinh';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000130001');
do $$ declare v jsonb; v_hd uuid; begin
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_kinh'), 'co_phi', true)); raise exception 'LỖI: có phí không tiền';
    exception when raise_exception then assert sqlerrm like 'Phát sinh có phí cần số tiền%', sqlerrm; end;
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_kinh'), 'co_phi', true, 'so_tien', 'abc')); raise exception 'LỖI: tiền chữ';
    exception when raise_exception then assert sqlerrm like 'Số tiền hoặc ngày%', sqlerrm; end;
  insert into t values ('ps', public.ghi_phat_sinh(pg_temp.v('deal'),
    jsonb_build_object('loai_id', pg_temp.v('l_kinh'), 'co_phi', true, 'so_tien', 1500000, 'ngay', '2026-11-20', 'ghi_chu', 'Kính 8 ly')));
  v := public.ds_chung_tu_ban_ghi(pg_temp.v('deal'));
  assert (v ->> 'tong_hoa_don')::numeric = 1500000 and (v ->> 'da_thu')::numeric = 0, 'phát sinh vào công nợ: ' || v::text;
  v_hd := (v -> 'chung_tu' -> 0 ->> 'id')::uuid;
  assert v -> 'chung_tu' -> 0 ->> 'ma' like 'HD-%' and (v -> 'chung_tu' -> 0 ->> 'con_no')::numeric = 1500000, 'hoá đơn phát sinh';
  assert (public.chi_tiet_chung_tu(v_hd) -> 'dong' -> 0 ->> 'ten') = 'Phát sinh: Thêm kính cường lực', 'dòng hoá đơn';
  v := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal'));
  assert jsonb_array_length(v -> 'ds') = 2 and (v ->> 'tong_co_phi')::numeric = 1500000 and v -> 'ds' -> 1 -> 'hoa_don' ->> 'trang_thai' = 'chua_thu', 'ds QT: ' || v::text;
  -- thu một phần → xoá phát sinh bị chặn
  insert into t values ('thu', public.ghi_khoan_thu(v_hd, '{"so_tien": 500000}'));
  begin perform public.xoa_phat_sinh(pg_temp.v('ps')); raise exception 'LỖI: xoá phát sinh đã thu';
    exception when raise_exception then assert sqlerrm like '%còn khoản thu%', sqlerrm; end;
end $$;
reset role;

-- N2: thấy phát sinh nhưng không thấy tiền / hoá đơn; không ghi được phát sinh có phí. X (HST khác): không thấy gì.
select pg_temp.la('00000000-0000-0000-0000-000000130003');
do $$ declare v jsonb; begin
  v := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal'));
  assert jsonb_array_length(v -> 'ds') = 2 and v -> 'tong_co_phi' = 'null'::jsonb and not v::text like '%1500000%' and not v::text like '%hoa_don%', 'N2 không thấy tiền: ' || v::text;
  assert jsonb_array_length(public.hanh_trinh_ban_ghi(pg_temp.v('deal')) -> 'the') = 2, 'N2 xem hành trình';
  assert not (public.hanh_trinh_ban_ghi(pg_temp.v('deal')) ->> 'tao_sx')::boolean, 'N2 không tạo SX';
  -- người tham gia sửa được thẻ (quyền 015) nhưng không xem tiền → không ghi được phát sinh có phí
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_kinh'), 'co_phi', true, 'so_tien', 1000)); raise exception 'LỖI: N2 ghi có phí';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000130004');
do $$ begin
  begin perform public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')); raise exception 'LỖI: HST khác xem phát sinh'; exception when insufficient_privilege then null; end;
  begin perform public.hanh_trinh_ban_ghi(pg_temp.v('deal')); raise exception 'LỖI: HST khác xem hành trình'; exception when insufficient_privilege then null; end;
  begin perform public.tao_the_san_xuat(pg_temp.v('deal2')); raise exception 'LỖI: HST khác tạo SX'; exception when insufficient_privilege then null; end;
  begin perform public.xoa_phat_sinh(pg_temp.v('ps')); raise exception 'LỖI: HST khác xoá'; exception when insufficient_privilege then null; end;
  assert (select count(*) from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm')) = 0, 'HST khác không đọc loại';
end $$;
reset role;

-- AD: đảo khoản thu rồi xoá phát sinh → hoá đơn huỷ, công nợ về 0; loại phát sinh của module khác bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000130001');
do $$ declare v jsonb; v_hd uuid; begin
  perform public.dao_khoan_thu(pg_temp.v('thu'), 'Ghi nhầm khoản thu');   -- 560: đảo hết thì xoá phát sinh được
  select (x -> 'hoa_don' ->> 'id')::uuid into v_hd from jsonb_array_elements(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') x where x ->> 'co_phi' = 'true';
  perform public.xoa_phat_sinh(pg_temp.v('ps'));
  assert public.chi_tiet_chung_tu(v_hd) ->> 'trang_thai' = 'huy', 'hoá đơn huỷ';
  v := public.ds_chung_tu_ban_ghi(pg_temp.v('deal'));
  assert (v ->> 'tong_hoa_don')::numeric = 0, 'công nợ về 0';
  assert jsonb_array_length(public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds') = 1, 'còn phát sinh không phí';
  begin perform public.ghi_phat_sinh(pg_temp.v('sx'), jsonb_build_object('loai_id', pg_temp.v('l_sua'), 'co_phi', false)); raise exception 'LỖI: loại của module khác';
    exception when raise_exception then assert sqlerrm like 'Chọn loại phát sinh%', sqlerrm; end;
  -- xoá loại: phát sinh đã ghi giữ tên loại
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[]');
  assert public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds' -> 0 ->> 'loai' = 'Sửa lỗi lắp', 'giữ tên loại đã xoá';
end $$;
reset role;

rollback;
