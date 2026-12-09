-- Kiểm 086: báo giá (phiên bản) → đơn hàng → hoá đơn → đợt thanh toán → khoản thu → công nợ.
--   NV (phụ trách, xem tiền, KHÔNG có quyền chốt trong HST này): lập / đổi trạng thái báo giá được, chuyển thành đơn bị chặn.
--   QT: chuyển đơn, hoá đơn, đợt, thu tiền; trạng thái hoá đơn tự tính; không thu vượt; không huỷ hoá đơn đã thu; không lập trùng đơn.
--   N2 (tham gia, không xem tiền) và quản trị công ty HST khác không thấy gì; không đọc thẳng bảng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 01 QT = quan_tri công ty 1 · 02 NV = nhân viên phụ trách · 03 N2 = nhân viên tham gia · 04 X = quan_tri công ty HST khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000860' || x)::uuid, 'u86' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000086a01', 'h-086', 'H86'), ('30000000-0000-0000-0000-000000086a02', 'h-086b', 'H86b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000086c01', '30000000-0000-0000-0000-000000086a01', 'ct86a', 'Công ty 86A'),
  ('10000000-0000-0000-0000-000000086c02', '30000000-0000-0000-0000-000000086a02', 'ct86x', 'Công ty 86X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000000860' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000086a02' else '30000000-0000-0000-0000-000000086a01' end::uuid,
  ('00000000-0000-0000-0000-0000000860' || x)::uuid, 'NV86 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000086001', '10000000-0000-0000-0000-000000086c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000086002', '10000000-0000-0000-0000-000000086c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000086003', '10000000-0000-0000-0000-000000086c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000086004', '10000000-0000-0000-0000-000000086c02', 'quan_tri', '2024-01-01');
-- HST này: nhân viên không có quyền chốt
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000086a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000086a01' and ma = 'crm';

-- QT: khách, thẻ giao NV (N2 tham gia), thẻ 2 chưa có dòng
select pg_temp.la('00000000-0000-0000-0000-000000086001');
do $$ begin
  insert into t values ('the', public.tao_ban_ghi('10000000-0000-0000-0000-000000086c01', pg_temp.v('crm'),
    '{"tieu_de": "Bếp nhà chị B", "phu_trach_id": "20000000-0000-0000-0000-000000086002"}'));
  insert into t values ('the2', public.tao_ban_ghi('10000000-0000-0000-0000-000000086c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 2"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('the'), array['20000000-0000-0000-0000-000000086003'::uuid]);
end $$;
reset role;
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt)
  values ('40000000-0000-0000-0000-000000086d01', '30000000-0000-0000-0000-000000086a01', '10000000-0000-0000-0000-000000086c01', 'Chị B', '0901234567');
update public.ban_ghi set doi_tac_id = '40000000-0000-0000-0000-000000086d01' where id = (select v from t where k = 'the');

-- NV: dòng hàng → báo giá v1, sửa dòng → v2 cùng số; đổi trạng thái được; chuyển thành đơn bị chặn (thiếu quyền chốt)
select pg_temp.la('00000000-0000-0000-0000-000000086002');
do $$ declare v jsonb; begin
  perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "Tủ bếp", "so_luong": 2, "don_gia": 2500000, "chiet_khau": 10, "thue": 8},
    {"ten": "Lắp đặt", "so_luong": 1, "don_gia": 300000}]');
  insert into t values ('bg1', public.tao_bao_gia(pg_temp.v('the'), '2026-12-31', 'Hiệu lực 30 ngày'));
  v := public.chi_tiet_chung_tu(pg_temp.v('bg1'));
  assert v ->> 'ma' = 'BG-00001 v1' and v ->> 'trang_thai' = 'nhap', 'BG v1: ' || (v ->> 'ma');
  assert (v ->> 'tong_tien')::numeric = 5160000 and (v ->> 'tong_truoc_thue')::numeric = 4800000, 'tổng báo giá';
  assert jsonb_array_length(v -> 'dong') = 2 and v -> 'khach' ->> 'ten' = 'Chị B' and v -> 'cong_ty' ->> 'ten' = 'Công ty 86A', 'đủ để in';
  perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "Tủ bếp", "so_luong": 2, "don_gia": 2500000, "thue": 8}]');
  insert into t values ('bg2', public.tao_bao_gia(pg_temp.v('the')));
  assert public.chi_tiet_chung_tu(pg_temp.v('bg2')) ->> 'ma' = 'BG-00001 v2', 'v2 cùng số';
  assert (public.chi_tiet_chung_tu(pg_temp.v('bg2')) ->> 'tong_tien')::numeric = 5400000, 'v2 chụp dòng mới';
  assert (public.chi_tiet_chung_tu(pg_temp.v('bg1')) ->> 'tong_tien')::numeric = 5160000, 'v1 giữ nguyên (bản chụp)';
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg2'), 'da_gui');
  begin perform public.doi_trang_thai_chung_tu(pg_temp.v('bg2'), 'da_thu'); raise exception 'LỖI: trạng thái sai lọt';
    exception when raise_exception then assert sqlerrm like 'Trạng thái không hợp lệ%', sqlerrm; end;
  begin perform public.chuyen_chung_tu(pg_temp.v('bg2')); raise exception 'LỖI: NV chuyển đơn khi thiếu quyền chốt';
    exception when insufficient_privilege then null; end;
  -- thẻ chưa có dòng hàng (NV không phụ trách thẻ 2 → cũng không có quyền)
  begin perform public.tao_bao_gia(pg_temp.v('the2')); raise exception 'LỖI: NV lập báo giá thẻ không phụ trách';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- QT: đơn, hoá đơn, đợt, thu tiền
select pg_temp.la('00000000-0000-0000-0000-000000086001');
do $$ declare v jsonb; begin
  begin perform public.tao_bao_gia(pg_temp.v('the2')); raise exception 'LỖI: báo giá không dòng';
    exception when raise_exception then assert sqlerrm like '%chưa có dòng hàng%', sqlerrm; end;
  insert into t values ('dh', public.chuyen_chung_tu(pg_temp.v('bg2')));
  v := public.chi_tiet_chung_tu(pg_temp.v('dh'));
  assert v ->> 'ma' = 'DH-00001' and v ->> 'trang_thai' = 'moi' and (v ->> 'tong_tien')::numeric = 5400000 and v -> 'goc' ->> 'ma' = 'BG-00001 v2', 'đơn từ BG v2';
  assert public.chi_tiet_chung_tu(pg_temp.v('bg2')) ->> 'trang_thai' = 'chap_nhan', 'BG thành chấp nhận';
  begin perform public.chuyen_chung_tu(pg_temp.v('bg2')); raise exception 'LỖI: lập trùng đơn';
    exception when raise_exception then assert sqlerrm like '%đã có đơn hàng%', sqlerrm; end;
  perform public.doi_trang_thai_chung_tu(pg_temp.v('dh'), 'dang_lam');
  insert into t values ('hd', public.chuyen_chung_tu(pg_temp.v('dh'), '2027-01-15'));
  v := public.chi_tiet_chung_tu(pg_temp.v('hd'));
  assert v ->> 'ma' = 'HD-00001' and v ->> 'trang_thai' = 'chua_thu' and v ->> 'han' = '2027-01-15', 'hoá đơn';
  begin perform public.doi_trang_thai_chung_tu(pg_temp.v('dh'), 'huy'); raise exception 'LỖI: huỷ đơn có hoá đơn';
    exception when raise_exception then assert sqlerrm like '%hoá đơn trước%', sqlerrm; end;
  begin perform public.doi_trang_thai_chung_tu(pg_temp.v('hd'), 'da_thu'); raise exception 'LỖI: đặt tay trạng thái hoá đơn';
    exception when raise_exception then assert sqlerrm like '%tự tính%', sqlerrm; end;

  perform public.luu_dot_tt(pg_temp.v('the'), '[{"ten": "Cọc 50%", "so_tien": 2700000, "han": "2026-12-01"}, {"ten": "Còn lại", "so_tien": 2700000}]');
  insert into t values ('dot1', (public.ds_chung_tu_ban_ghi(pg_temp.v('the')) -> 'dot' -> 0 ->> 'id')::uuid);
  perform public.ghi_khoan_thu(pg_temp.v('hd'), jsonb_build_object('so_tien', 2700000, 'dot_id', pg_temp.v('dot1'), 'hinh_thuc', 'tien_mat'));
  assert public.chi_tiet_chung_tu(pg_temp.v('hd')) ->> 'trang_thai' = 'thu_mot_phan', 'thu một phần';
  begin perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 3000000}'); raise exception 'LỖI: thu vượt';
    exception when raise_exception then assert sqlerrm like 'Thu vượt%', sqlerrm; end;
  begin perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 1, "hinh_thuc": "bitcoin"}'); raise exception 'LỖI: hình thức sai';
    exception when raise_exception then assert sqlerrm like 'Khoản thu không hợp lệ%', sqlerrm; end;
  insert into t values ('k2', public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 2700000, "ngay": "2026-11-25"}'));
  assert public.chi_tiet_chung_tu(pg_temp.v('hd')) ->> 'trang_thai' = 'da_thu', 'đã thu đủ';
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000086c01', 'hoa_don', '{"con_no": true}')) = 0, 'hết nợ';

  -- đổi tên đợt giữ liên kết khoản thu; bỏ đợt 2
  perform public.luu_dot_tt(pg_temp.v('the'), jsonb_build_array(jsonb_build_object('id', pg_temp.v('dot1'), 'ten', 'Đặt cọc', 'so_tien', 2700000)));
  v := public.ds_chung_tu_ban_ghi(pg_temp.v('the'));
  assert jsonb_array_length(v -> 'dot') = 1 and v -> 'dot' -> 0 ->> 'ten' = 'Đặt cọc' and (v -> 'dot' -> 0 ->> 'da_thu')::numeric = 2700000, 'đợt + đã thu';
  assert jsonb_array_length(v -> 'chung_tu') = 4 and jsonb_array_length(v -> 'thu') = 2, '4 chứng từ, 2 khoản thu';
  assert (v ->> 'tong_hoa_don')::numeric = 5400000 and (v ->> 'da_thu')::numeric = 5400000, 'tổng thẻ';

  perform public.dao_khoan_thu(pg_temp.v('k2'), 'Ghi nhầm khoản thu');   -- 560
  assert public.chi_tiet_chung_tu(pg_temp.v('hd')) ->> 'trang_thai' = 'thu_mot_phan', 'đảo khoản thu → tính lại';
  v := public.ds_chung_tu('10000000-0000-0000-0000-000000086c01', 'hoa_don', '{"con_no": true, "tim": "chị b"}');
  assert jsonb_array_length(v) = 1 and (v -> 0 ->> 'con_no')::numeric = 2700000 and v -> 0 ->> 'khach' = 'Chị B', 'công nợ, tìm theo khách';
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000086c01', 'bao_gia', '{"trang_thai": "chap_nhan"}')) = 1, 'lọc trạng thái';
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000086c01', 'bao_gia', '{"tu": "2099-01-01"}')) = 0, 'lọc ngày';
  begin perform public.doi_trang_thai_chung_tu(pg_temp.v('hd'), 'huy'); raise exception 'LỖI: huỷ hoá đơn đã thu';
    exception when raise_exception then assert sqlerrm like '%khoản thu%', sqlerrm; end;
  -- báo giá thẻ khác → số kế tiếp
  perform public.luu_dong_ban_ghi(pg_temp.v('the2'), '[{"ten": "x", "so_luong": 1, "don_gia": 1000}]');
  assert public.chi_tiet_chung_tu(public.tao_bao_gia(pg_temp.v('the2'))) ->> 'ma' = 'BG-00002 v1', 'số kế tiếp';
end $$;
reset role;

-- N2 (tham gia, không xem tiền) và X (HST khác): không thấy
select pg_temp.la('00000000-0000-0000-0000-000000086003');
do $$ begin
  begin perform public.ds_chung_tu_ban_ghi(pg_temp.v('the')); raise exception 'LỖI: N2 đọc chứng từ thẻ'; exception when insufficient_privilege then null; end;
  begin perform public.chi_tiet_chung_tu(pg_temp.v('hd')); raise exception 'LỖI: N2 đọc hoá đơn'; exception when insufficient_privilege then null; end;
  begin perform public.tao_bao_gia(pg_temp.v('the')); raise exception 'LỖI: N2 lập báo giá'; exception when insufficient_privilege then null; end;
  begin perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 1}'); raise exception 'LỖI: N2 thu tiền'; exception when insufficient_privilege then null; end;
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000086c01', 'hoa_don')) = 0, 'N2: danh sách rỗng';
  begin perform 1 from public.chung_tu; raise exception 'LỖI: đọc thẳng chung_tu'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.khoan_thu; raise exception 'LỖI: đọc thẳng khoan_thu'; exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000086004');
do $$ begin
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000086c01', 'bao_gia')) = 0, 'X: rỗng';
  begin perform public.chi_tiet_chung_tu(pg_temp.v('bg1')); raise exception 'LỖI: X đọc báo giá'; exception when insufficient_privilege then null; end;
  begin perform public.dao_khoan_thu((select id from public.khoan_thu limit 1), 'Ghi nhầm khoản thu'); raise exception 'LỖI: X đảo khoản thu';
    exception when insufficient_privilege or raise_exception then null; end;
end $$;
reset role;

do $$ begin
  assert (select count(*) from public.khoan_thu where dao_cua_id is not null) = 1, 'X không đảo được (chỉ một dòng đảo của AD)';
  assert exists (select 1 from public.nhat_ky where bang = 'chung_tu' and hanh_dong = 'XEM' and ban_ghi_id = 'ds:hoa_don'), 'nhật ký XEM danh sách';
  assert exists (select 1 from public.nhat_ky where bang = 'khoan_thu' and hanh_dong = 'INSERT' and truoc ? 'khoan_goc'), 'nhật ký đảo khoản thu';
end $$;

rollback;
