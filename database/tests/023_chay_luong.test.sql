-- Kiểm 023: chạy luồng — rẽ nhánh + thông báo, duyệt (đồng ý / từ chối), bàn giao CRM → SX → LĐVC, không trùng, công ty chưa dùng module. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- AD = quản lý HST · QT = Quản lý công ty (duyệt) · N1, N2 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000230' || x)::uuid, 'u23' || x || '@t.local'
from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000023a01', 'h-023', 'H23');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000023a01', '30000000-0000-0000-0000-000000023a01', 'A23', 'A23');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000230' || x)::uuid, '30000000-0000-0000-0000-000000023a01', ('00000000-0000-0000-0000-0000000230' || x)::uuid, '23-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000023001', '10000000-0000-0000-0000-000000023a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000023002', '10000000-0000-0000-0000-000000023a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000023003', '10000000-0000-0000-0000-000000023a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000023004', '10000000-0000-0000-0000-000000023a01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000023a01', '20000000-0000-0000-0000-000000023001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000023a01';
-- 056 chia CRM mẫu thành 3 pipeline (9 giai đoạn). Test này dùng bộ 5 giai đoạn cũ làm dữ liệu thử: bỏ 4 giai đoạn mới, đánh số lại, gỡ cờ.
delete from public.module_buoc b using public.module m
where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000023a01' and m.ma = 'crm'
  and b.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = case b.ten when 'Thiết kế – báo giá' then 3 when 'Chốt hợp đồng' then 4 else 5 end, chuyen_sang = null
from public.module m where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000023a01' and m.ma = 'crm'
  and b.ten in ('Thiết kế – báo giá', 'Chốt hợp đồng', 'Thua / huỷ');
insert into t select 'b_' || m.ma || '_' || b.loai || '_' || b.thu_tu, b.id
from public.module_buoc b join public.module m on m.id = b.module_id where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000023a01';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- Luồng: CRM "Tư vấn" → rẽ nhánh (giá trị > 50tr → báo QT) ; CRM "Chốt" → Duyệt (QT) → Đồng ý: SX (giao vai Nhân viên),
--        Từ chối: thông báo người phụ trách ; SX "Hoàn thành" → LĐVC (giao người phụ trách SX)
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000023a01', '30000000-0000-0000-0000-000000023a01', 'Đơn 23',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'rn', 'loai', 're_nhanh', 'x', 0, 'y', 0, 'cau_hinh',
        jsonb_build_object('nhanh', jsonb_build_array(jsonb_build_object('id', 'lon', 'truong', 'gia_tri', 'phep', '>', 'gia_tri', '50000000')))),
      jsonb_build_object('id', 'tb_lon', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'vai_tro:quan_tri', 'noi_dung', 'Đơn lớn')),
      jsonb_build_object('id', 'duyet', 'loai', 'duyet', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('vai_tro', 'quan_tri')),
      jsonb_build_object('id', 'tb_tc', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'nguoi_phu_trach', 'noi_dung', 'Đơn bị từ chối')),
      jsonb_build_object('id', 'sx', 'loai', 'module', 'module_id', pg_temp.v('m_san_xuat'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'ld', 'loai', 'module', 'module_id', pg_temp.v('m_ldvc'), 'x', 0, 'y', 0)),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'e_rn', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thuong_2'), 'den', 'rn'),
      jsonb_build_object('id', 'e_lon', 'tu', 'rn', 'tu_cong', 'lon', 'den', 'tb_lon'),
      jsonb_build_object('id', 'e_chot', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thang_4'), 'den', 'duyet'),
      jsonb_build_object('id', 'e_dy', 'tu', 'duyet', 'tu_cong', 'dong_y', 'den', 'sx', 'cau_hinh', jsonb_build_object('giao_cho', 'vai_tro:nhan_vien')),
      jsonb_build_object('id', 'e_tc', 'tu', 'duyet', 'tu_cong', 'tu_choi', 'den', 'tb_tc'),
      jsonb_build_object('id', 'e_sx', 'tu', 'sx', 'tu_cong', pg_temp.v('b_san_xuat_thang_5'), 'den', 'ld',
        'cau_hinh', jsonb_build_object('giao_cho', 'nguoi_phu_trach_nguon', 'cong_ty_dich', 'cung_cong_ty', 'nguon_duoc_xem', 'tom_tat')))));

select pg_temp.la('00000000-0000-0000-0000-000000023001');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000023a01');

-- ── N1 tạo đơn 85tr, sang "Tư vấn" → rẽ nhánh báo QT "Đơn lớn"; sang "Chốt" → chờ QT duyệt ──
select pg_temp.la('00000000-0000-0000-0000-000000023003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000023a01', pg_temp.v('m_crm'), '{"tieu_de": "Tủ bếp anh A", "gia_tri": 85000000}');
  insert into t values ('don1', v);
  assert (select luong_phien_ban_id from public.ban_ghi where id = v) is null, 'giai đoạn bắt đầu không có đường ra → chưa gắn luồng';
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thang_4'));
  assert (select luong_nut from public.ban_ghi where id = v) = 'crm', 'đã gắn luồng ở nút crm';
  assert jsonb_array_length(public.ds_cho_duyet()) = 0, 'N1 không thấy việc chờ duyệt';
  begin perform public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = v), true);
    raise exception 'LỖI: N1 tự duyệt'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000023002' and noi_dung like 'Đơn lớn%') = 1, 'rẽ nhánh > 50tr báo QT';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000023002' and noi_dung like 'Cần bạn duyệt%') = 1, 'báo QT cần duyệt';
end $$;

-- ── QT đồng ý → tạo lệnh SX giao cho một nhân viên, liên kết, báo người nhận ──
select pg_temp.la('00000000-0000-0000-0000-000000023002');
do $$ declare d jsonb; v_sx public.ban_ghi; begin
  d := public.ds_cho_duyet();
  assert jsonb_array_length(d) = 1 and d -> 0 ->> 'tieu_de' = 'Tủ bếp anh A', 'QT thấy 1 yêu cầu';
  perform public.duyet_luong((d -> 0 ->> 'id')::uuid, true);
  begin perform public.duyet_luong((d -> 0 ->> 'id')::uuid, true);
    raise exception 'LỖI: duyệt hai lần'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  select * into v_sx from public.ban_ghi where module_id = pg_temp.v('m_san_xuat');
  assert v_sx.id is not null and v_sx.tieu_de = 'Tủ bếp anh A' and v_sx.buoc_id = pg_temp.v('b_san_xuat_bat_dau_1'), 'có lệnh SX ở giai đoạn bắt đầu';
  assert v_sx.phu_trach_id in ('20000000-0000-0000-0000-000000023003', '20000000-0000-0000-0000-000000023004'), 'giao cho người có vai Nhân viên';
  insert into t values ('sx1', v_sx.id), ('nguoi_sx', v_sx.phu_trach_id);
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('don1') and dich_id = pg_temp.v('sx1')), 'liên kết CRM → SX';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('nguoi_sx') and noi_dung like 'Bạn được giao%'), 'báo người nhận SX';
  assert not exists (select 1 from public.ban_ghi_nhay_cam where ban_ghi_id = pg_temp.v('sx1')), 'không chép tiền sang SX';
end $$;

-- ── N1 thấy tóm tắt lệnh SX trong chi tiết đơn ──
select pg_temp.la('00000000-0000-0000-0000-000000023003');
do $$ declare d jsonb; begin
  d := public.chi_tiet_ban_ghi(pg_temp.v('don1'));
  assert jsonb_array_length(d -> 'lien_ket') = 1 and d -> 'lien_ket' -> 0 ->> 'chieu' = 'di' and d -> 'lien_ket' -> 0 ->> 'module' = 'Sản xuất', 'thấy liên kết đi SX';
  assert not exists (select 1 from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'loai' = 'sua'), 'gắn luồng không hiện thành "sửa"';
end $$;

-- ── Người phụ trách SX hoàn thành → LĐVC giao cho chính họ; kéo lui rồi hoàn thành lại không tạo trùng ──
select set_config('request.jwt.claims', json_build_object('sub', (select auth_user_id from public.nhan_vien where id = pg_temp.v('nguoi_sx')), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('sx1'), pg_temp.v('b_san_xuat_thang_5'));
  perform public.chuyen_buoc(pg_temp.v('sx1'), pg_temp.v('b_san_xuat_thuong_2'), 'Làm lại cánh tủ');   -- 486: mở lại thẻ SX cần lý do
  perform public.chuyen_buoc(pg_temp.v('sx1'), pg_temp.v('b_san_xuat_thang_5'));
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_ldvc')) = 1, 'đúng 1 lệnh LĐVC (không trùng)';
  assert (select phu_trach_id from public.ban_ghi where module_id = pg_temp.v('m_ldvc')) = pg_temp.v('nguoi_sx'), 'LĐVC giao người phụ trách SX';
end $$;

-- ── Đơn 2: QT từ chối (phải có lý do) → báo người phụ trách, không sinh SX ──
select pg_temp.la('00000000-0000-0000-0000-000000023003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000023a01', pg_temp.v('m_crm'), '{"tieu_de": "Tủ áo chị B"}');
  insert into t values ('don2', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thang_4'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000023002');
do $$ declare r uuid := (select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('don2')); begin
  begin perform public.duyet_luong(r, false);
    raise exception 'LỖI: từ chối không lý do'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.duyet_luong(r, false, 'Khách đổi ý');
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 1, 'từ chối không sinh SX';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000023003' and noi_dung like 'Bị từ chối (Khách đổi ý)%'), 'báo bị từ chối';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000023003' and noi_dung like 'Đơn bị từ chối%'), 'nút thông báo nhánh từ chối';
end $$;

-- ── Công ty không dùng Sản xuất: duyệt báo lỗi rõ, không bàn giao ──
select pg_temp.la('00000000-0000-0000-0000-000000023001');
-- 031: công ty rời Khối Sản xuất (thay dat_cong_ty_module cũ)
select public.dat_khoi((select id from public.khoi where he_sinh_thai_id = '30000000-0000-0000-0000-000000023a01' and ma = 'san_xuat'), null, '{}');
select pg_temp.la('00000000-0000-0000-0000-000000023003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000023a01', pg_temp.v('m_crm'), '{"tieu_de": "Đơn 3"}');
  insert into t values ('don3', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thang_4'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000023002');
do $$ begin
  begin perform public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('don3')), true);
    raise exception 'LỖI: bàn giao sang công ty chưa dùng module';
  exception when raise_exception then if sqlerrm like 'LỖI%' or sqlerrm not like '%chưa dùng module%' then raise; end if; end;
  -- thông báo của tôi: đánh dấu đã đọc
  perform public.danh_dau_thong_bao();
  assert (select count(*) from public.thong_bao where da_doc_luc is null) = 0, 'đã đọc hết thông báo của mình';
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
