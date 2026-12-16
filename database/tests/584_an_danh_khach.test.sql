-- Kiểm 356 (PII-5): an_danh_khach — chỉ quản trị HST; lý do bắt buộc; ẩn danh khách + bản chép ở công ty nhận; xoá tên kênh, tin nhắn, tin vào thô;
-- thay tiêu đề thẻ; lọc nhật ký / nội dung nhật ký thẻ / thông báo / nhật ký tự động; ghi một dòng AN_DANH_KHACH không chứa dữ liệu cá nhân; khách khác không bị đụng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- 01 QH quản trị HST · 02 QA quản trị công ty A (không phải quản trị HST) · 03 S nhân viên A (người phụ trách lead)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000056c' || lpad(n::text, 2, '0'))::uuid, 'u56c' || n || '@t.local' from generate_series(1, 3) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000056c01', 'h-356c', 'H56c');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000056c01', '30000000-0000-0000-0000-000000056c01', 'A56c', 'A56c');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000056c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000056c01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000056c' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000056c01',
       ('00000000-0000-0000-0000-000000056c' || lpad(n::text, 2, '0'))::uuid, '56c-' || n, '2024-01-01' from generate_series(1, 3) n;
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000056c01' and loai = 'chung';
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000056c01';
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000056c01', '20000000-0000-0000-0000-000000056c01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000056c01', '10000000-0000-0000-0000-000000056c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000056c02', '10000000-0000-0000-0000-000000056c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000056c03', '10000000-0000-0000-0000-000000056c01', 'nhan_vien', '2024-01-01');
-- Trang của Marketing chung, công ty sở hữu A, phụ trách S: tin tới → thẻ Marketing → tự chuyển CRM A (khách chép sang A)
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id, phu_trach_id, tu_dong) values
  ('70000000-0000-0000-0000-000000056c01', '30000000-0000-0000-0000-000000056c01', (select v from t where k = 'mkt_ct'), 'facebook', '565699', 'Trang M56c',
   (select v from t where k = 'm_marketing'), '10000000-0000-0000-0000-000000056c01', '20000000-0000-0000-0000-000000056c03',
   '{"bao_lead_moi": true, "tim_sdt": true}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000056c01', 'v1:token-ma-hoa');

select pg_temp.may();
do $$ declare r jsonb; begin
  -- khách X (sẽ bị ẩn danh) và khách Y (đối chứng)
  r := public.ghi_tin_khach('facebook', '565699', 'psid-x-123456', 'Trần Lê Khách', 'vao', 'm.1', 'Em là Trần Lê Khách, sđt 0912345678 cần mua sơn', '[]', now());
  insert into t values ('crm_x', (r ->> 'ban_ghi_id')::uuid), ('ht_x', (r ->> 'hoi_thoai_id')::uuid);
  r := public.ghi_tin_khach('facebook', '565699', 'psid-y-654321', 'Lê Người Khác', 'vao', 'm.1', 'Mình là Người Khác, sđt 0988777666 hỏi tủ bếp', '[]', now());
  insert into t values ('crm_y', (r ->> 'ban_ghi_id')::uuid), ('ht_y', (r ->> 'hoi_thoai_id')::uuid);
  perform public.ghi_tin_khach('facebook', '565699', 'psid-x-123456', 'Trần Lê Khách', 'vao', 'm.2', 'Khách Trần Lê Khách hỏi lại giá', '[]', now());
end $$;
reset role;

do $$ declare v_d uuid; begin
  assert (select ban_ghi_id from public.kh_hoi_thoai where id = pg_temp.v('ht_x')) = pg_temp.v('crm_x'), 'hội thoại X về thẻ CRM';
  -- khách Marketing (nguồn) và bản chép ở A
  select doi_tac_id into v_d from public.kh_hoi_thoai where id = pg_temp.v('ht_x');
  insert into t values ('d_x', v_d);
  insert into t select 'd_x2', doi_tac_id from public.ban_ghi where id = pg_temp.v('crm_x');
  insert into t select 'd_y', doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht_y');
  assert pg_temp.v('d_x2') <> pg_temp.v('d_x') and (select nguon_doi_tac_id from public.doi_tac where id = pg_temp.v('d_x2')) = pg_temp.v('d_x'), 'có bản chép từ nguồn';
  -- dữ liệu cá nhân đầy đủ ở cả hai bản
  update public.doi_tac set sdt = '0912345678', email = 'khach.x@mail.local', dia_chi = '12 Cầu Giấy', ghi_chu = 'Khách khó tính Trần Lê Khách'
    where id in (pg_temp.v('d_x'), pg_temp.v('d_x2'));
  update public.doi_tac set sdt = '0988777666', email = 'y@mail.local' where id = pg_temp.v('d_y');
  -- nhân viên công ty nhận sửa tên khách ở bản chép; bình luận trên thẻ X và Y
  update public.doi_tac set ten = 'Anh Bản Chép' where id = pg_temp.v('d_x2');
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values
    (pg_temp.v('crm_x'), '20000000-0000-0000-0000-000000056c03', 'Khách Trần Lê Khách, 0912345678, muốn lấy sơn trắng'),
    (pg_temp.v('crm_y'), '20000000-0000-0000-0000-000000056c03', 'Y hẹn thứ 6');
  -- đổi tiêu đề thẻ CRM của X (sinh nhat_ky_ban_ghi_noi_dung có giá trị cũ)
  update public.ban_ghi set tieu_de = tieu_de || ' (đã tư vấn)', mo_ta = 'Khách Trần Lê Khách hẹn thứ 7' where id = pg_temp.v('crm_x');
  -- dòng nhật ký CŨ chưa chuyển (dựng như trước 356) cho thẻ CRM của X
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id) values
    (null, 'ban_ghi', pg_temp.v('crm_x')::text, 'UPDATE', '{"tieu_de": "Trần Lê Khách cũ", "buoc_id": "0b000000-0000-0000-0000-000000000001"}', '{"tieu_de": "Trần Lê Khách mới", "buoc_id": "0b000000-0000-0000-0000-000000000002"}',
     '10000000-0000-0000-0000-000000056c01', '30000000-0000-0000-0000-000000056c01');
  -- thẻ nối từ quy trình (chép nguyên tiêu đề, không có doi_tac_id) + thẻ không liên quan
  insert into t select 'crm_lk', null where false;
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta)
  select '90000000-0000-0000-0000-000000056c01', b.he_sinh_thai_id, b.cong_ty_id, pg_temp.v('m_san_xuat'),
         (select id from public.module_buoc where module_id = pg_temp.v('m_san_xuat') and loai = 'bat_dau' order by thu_tu limit 1), 1, b.tieu_de, 'lệnh cho Trần Lê Khách'
  from public.ban_ghi b where b.id = pg_temp.v('crm_x');
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
  values (pg_temp.v('crm_x'), '90000000-0000-0000-0000-000000056c01', 'canh-luong', null, 'tom_tat');
  insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de)
  select '90000000-0000-0000-0000-000000056c02', b.he_sinh_thai_id, b.cong_ty_id, pg_temp.v('m_san_xuat'), b.buoc_id, 2, 'Lệnh nội bộ không liên quan'
  from public.ban_ghi b where b.id = '90000000-0000-0000-0000-000000056c01';
  -- tin chờ gửi đi cho X, tin vào thô của X và Y
  insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc, trang_thai, loi)
  values (pg_temp.v('ht_x'), pg_temp.v('crm_x'), 'ra', 'qlcv:cho-gui', 'Chào anh Trần Lê Khách ạ', now(), 'dang_gui', null);
  insert into public.tin_vao (kenh, tai_khoan, ma_su_kien, du_lieu) values
    ('facebook', '565699', 'ev-x-1', '{"entry": [{"messaging": [{"sender": {"id": "psid-x-123456"}, "message": {"text": "Trần Lê Khách đây"}}]}]}'),
    ('facebook', '565699', 'ev-y-1', '{"entry": [{"messaging": [{"sender": {"id": "psid-y-654321"}, "message": {"text": "Người Khác đây"}}]}]}');
  -- điều kiện đầu bài: dữ liệu cá nhân CÓ ở các nơi sẽ bị lọc
  assert exists (select 1 from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = pg_temp.v('crm_x') and truoc::text like '%Trần Lê Khách%'), 'đầu bài: có giá trị cũ trong bảng nội dung';
  assert exists (select 1 from public.thong_bao where noi_dung like '%Trần Lê Khách%' or noi_dung like '%Em là%'), 'đầu bài: có thông báo mang tên khách';
  assert exists (select 1 from public.tu_dong_nhat_ky where doi_tac_id = pg_temp.v('d_x') and chi_tiet is not null), 'đầu bài: nhật ký tự động có chi tiết';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_x') and noi_dung is not null) >= 3, 'đầu bài: tin nhắn X';
end $$;

-- ═════════════ quyền + điều kiện ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000056c02');   -- quản trị công ty A, không phải quản trị HST
do $$ begin
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Đơn yêu cầu xoá dữ liệu ngày 01/12'); raise exception 'LỖI: quản trị công ty ẩn danh được khách';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000056c03');   -- nhân viên
do $$ begin
  begin perform public.an_danh_khach(pg_temp.v('d_x2'), 'Đơn yêu cầu xoá dữ liệu ngày 01/12'); raise exception 'LỖI: nhân viên ẩn danh được khách';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000056c01');
do $$ declare v_msg text; begin
  -- khách không tồn tại: cùng lỗi 42501 (không dò được)
  begin perform public.an_danh_khach('50000000-0000-0000-0000-000000056cff', 'Đơn yêu cầu xoá dữ liệu ngày 01/12'); raise exception 'LỖI: khách không có mà không báo lỗi';
  exception when insufficient_privilege then null; end;
  -- lý do bắt buộc
  begin perform public.an_danh_khach(pg_temp.v('d_x'), null); raise exception 'LỖI: thiếu lý do mà vẫn chạy';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), '   '); raise exception 'LỖI: lý do trắng mà vẫn chạy';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'ok'); raise exception 'LỖI: lý do quá ngắn mà vẫn chạy';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- lý do không được chứa tên / SĐT khách
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Khách trần lê khách đòi xoá'); raise exception 'LỖI: lý do chứa tên khách';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Khách gọi từ 0912345678 đòi xoá'); raise exception 'LỖI: lý do chứa SĐT khách';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- S-2: SĐT viết khác kiểu, tên / email của BẢN CHÉP cũng bị chặn
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Khách gọi từ 0912 345 678 đòi xoá'); raise exception 'LỖI: lý do chứa SĐT có khoảng trắng';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Khách gọi từ +84 912.345.678 đòi xoá'); raise exception 'LỖI: lý do chứa SĐT +84';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Khách gọi từ 091-234-5678 đòi xoá'); raise exception 'LỖI: lý do chứa SĐT có gạch';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Anh bản chép đòi xoá dữ liệu'); raise exception 'LỖI: lý do chứa tên bản chép';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Gửi qua KHACH.X@mail.local đòi xoá'); raise exception 'LỖI: lý do chứa email';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  assert (select an_danh_luc from public.doi_tac where id = pg_temp.v('d_x')) is null, 'các lần bị từ chối chưa đổi gì';
  assert (select ten from public.doi_tac where id = pg_temp.v('d_x')) = 'Trần Lê Khách', 'tên còn nguyên sau các lần từ chối';
end $$;

-- ═════════════ quản trị HST ẩn danh khách X (gọi trên bản chép ở A: cũng ẩn bản nguồn) ═════════════
do $$ begin perform public.an_danh_khach(pg_temp.v('d_x2'), 'Đơn yêu cầu xoá dữ liệu ngày 01/12'); end $$;
reset role;

do $$ declare k text[] := array['Trần Lê Khách', 'Khách', '0912345678', 'khach.x', 'Cầu Giấy', 'psid-x-123456']; begin
  -- doi_tac: cả nguồn và bản chép
  assert (select count(*) from public.doi_tac where id in (pg_temp.v('d_x'), pg_temp.v('d_x2'))
            and ten like 'Khách đã ẩn danh #%' and sdt is null and email is null and dia_chi is null and ghi_chu is null and an_danh_luc is not null) = 2,
    'PII-5: doi_tac nguồn + bản chép chưa ẩn danh hết';
  assert not exists (select 1 from public.doi_tac where id in (pg_temp.v('d_x'), pg_temp.v('d_x2')) and (ten ~* 'Trần Lê' or ten ~ '0912')), 'tên cũ còn';
  assert (select ten from public.doi_tac where id = pg_temp.v('d_x')) <> (select ten from public.doi_tac where id = pg_temp.v('d_x2')), 'mỗi bản một tên ẩn danh riêng';
  -- tên hiển thị trên kênh
  assert (select ten_hien_thi from public.doi_tac_kenh where doi_tac_id = pg_temp.v('d_x')) is null, 'PII-5: doi_tac_kenh.ten_hien_thi còn';
  assert (select ten_hien_thi from public.doi_tac_kenh where doi_tac_id = pg_temp.v('d_y')) = 'Lê Người Khác', 'khách Y giữ tên kênh';
  -- tin nhắn
  assert not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_x') and (noi_dung is not null or tep <> '[]'::jsonb)), 'PII-5: nội dung tin nhắn X còn';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_x')) = 3, 'tin nhắn X vẫn còn dòng (chỉ xoá nội dung): ' || (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_x'));
  assert (select trang_thai || '/' || loi from public.kh_tin_nhan where ma_tin = 'qlcv:cho-gui') = 'loi/Khách đã ẩn danh', 'tin chờ gửi đi bị đánh dấu lỗi';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_y') and noi_dung like 'Mình là Người Khác%') = 1, 'tin của Y còn nguyên';
  -- tin vào thô
  assert not exists (select 1 from public.tin_vao where ma_su_kien = 'ev-x-1'), 'PII-5: tin_vao thô của X còn';
  assert exists (select 1 from public.tin_vao where ma_su_kien = 'ev-y-1'), 'tin_vao của Y giữ';
  -- CHẶN-1: ma kênh (PSID) đã bị thay, không còn tra ra khách cũ
  assert not exists (select 1 from public.doi_tac_kenh where ma in ('psid-x-123456')), 'PII-5: doi_tac_kenh.ma cũ của X còn';
  assert (select count(*) from public.doi_tac_kenh where doi_tac_id in (pg_temp.v('d_x'), pg_temp.v('d_x2')) and ma like 'an_danh:%') >= 1, 'ma thay bằng mã vô nghĩa';
  assert exists (select 1 from public.doi_tac_kenh where doi_tac_id = pg_temp.v('d_y') and ma = 'psid-y-654321'), 'ma của Y giữ';
  -- S-1: bình luận
  assert (select noi_dung from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('crm_x')) = '(đã ẩn danh)', 'PII-5: bình luận thẻ X còn';
  assert (select noi_dung from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('crm_y')) = 'Y hẹn thứ 6', 'bình luận thẻ Y giữ';
  -- thẻ
  assert (select tieu_de from public.ban_ghi where id = pg_temp.v('crm_x')) = 'Khách đã ẩn danh #' || (select so from public.ban_ghi where id = pg_temp.v('crm_x')), 'thẻ CRM X: tiêu đề';
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('crm_x')) is null, 'thẻ CRM X: mô tả xoá';
  assert (select tieu_de from public.ban_ghi where id = '90000000-0000-0000-0000-000000056c01') like 'Khách đã ẩn danh #%'
    and (select mo_ta from public.ban_ghi where id = '90000000-0000-0000-0000-000000056c01') is null, 'thẻ nối từ quy trình cũng ẩn danh';
  assert (select tieu_de from public.ban_ghi where id = '90000000-0000-0000-0000-000000056c02') = 'Lệnh nội bộ không liên quan', 'thẻ không liên quan không đụng';
  assert (select count(*) from public.ban_ghi where doi_tac_id in (pg_temp.v('d_x'), pg_temp.v('d_x2')) and tieu_de like 'Khách đã ẩn danh #%') =
         (select count(*) from public.ban_ghi where doi_tac_id in (pg_temp.v('d_x'), pg_temp.v('d_x2'))), 'mọi thẻ gắn khách X đều ẩn danh (cả thẻ Marketing cũ)';
  assert (select tieu_de from public.ban_ghi where id = pg_temp.v('crm_y')) like 'Lê Người Khác%', 'thẻ của Y còn nguyên';
  -- nhật ký
  assert not exists (select 1 from public.nhat_ky where coalesce(truoc::text, '') || coalesce(sau::text, '') || coalesce(ly_do, '') ~ '(Trần Lê|0912345678|khach\.x|Cầu Giấy|psid-x)'),
    'PII-5: nhat_ky còn dữ liệu khách: ' || coalesce((select left(coalesce(truoc::text, '') || coalesce(sau::text, ''), 120) from public.nhat_ky
       where coalesce(truoc::text, '') || coalesce(sau::text, '') ~ '(Trần Lê|0912345678|khach\.x|Cầu Giấy|psid-x)' limit 1), '');
  assert not exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c where c.ban_ghi_id in
                     (select id from public.ban_ghi where tieu_de like 'Khách đã ẩn danh #%')), 'PII-5: nhat_ky_ban_ghi_noi_dung còn giá trị cũ của thẻ ẩn danh';
  assert not exists (select 1 from public.nhat_ky_ban_ghi_noi_dung where (coalesce(truoc::text, '') || coalesce(sau::text, '')) like '%Trần Lê%'), 'bảng nội dung còn tên khách';
  assert exists (select 1 from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = pg_temp.v('crm_y')), 'bảng nội dung của Y giữ';
  -- thông báo, nhật ký tự động
  assert not exists (select 1 from public.thong_bao where noi_dung ~ '(Trần Lê|Em là|0912345678)' or noi_dung ~ '(Khách Trần|hỏi lại giá)'), 'PII-5: thông báo còn tên / tin khách X';
  assert exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('crm_x') and noi_dung like '%(khách đã ẩn danh)'), 'thông báo của thẻ X: chỉ mã + ghi chú';
  assert exists (select 1 from public.thong_bao where noi_dung like '%Mình là Người Khác%' or noi_dung like '%Lê Người Khác%'), 'thông báo của Y giữ';
  assert not exists (select 1 from public.tu_dong_nhat_ky where (doi_tac_id in (pg_temp.v('d_x'), pg_temp.v('d_x2')) or hoi_thoai_id = pg_temp.v('ht_x')) and chi_tiet is not null),
    'PII-5: nhật ký tự động X còn chi tiết';
  assert exists (select 1 from public.tu_dong_nhat_ky where doi_tac_id = pg_temp.v('d_y') and chi_tiet is not null), 'nhật ký tự động của Y giữ';
  -- dấu vết
  assert (select count(*) from public.nhat_ky where hanh_dong = 'AN_DANH_KHACH') = 1, 'một dòng AN_DANH_KHACH';
  assert exists (select 1 from public.nhat_ky where hanh_dong = 'AN_DANH_KHACH' and bang = 'doi_tac' and ban_ghi_id = pg_temp.v('d_x2')::text
                 and ly_do = 'Đơn yêu cầu xoá dữ liệu ngày 01/12' and (sau ->> 'so_khach')::int = 2 and (sau ->> 'so_the')::int >= 3 and nguoi = '00000000-0000-0000-0000-000000056c01'),
    'dòng AN_DANH_KHACH: lý do, số lượng, người làm';
end $$;

-- CHẶN-1: khách cũ nhắn lại bằng PSID cũ → khách MỚI; bản ẩn danh không đổi, không có SĐT / nội dung cũ quay lại
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '565699', 'psid-x-123456', 'Trần Lê Khách', 'vao', 'm.9', 'Quay lại đây, sđt 0912345678', '[]', now());
  insert into t values ('ht_moi', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert pg_temp.v('ht_moi') <> pg_temp.v('ht_x') and (select doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht_moi')) not in (pg_temp.v('d_x'), pg_temp.v('d_x2')),
    'PII-5: tin của khách cũ nối vào bản đã ẩn danh';
  assert (select count(*) from public.doi_tac where id in (pg_temp.v('d_x'), pg_temp.v('d_x2')) and ten like 'Khách đã ẩn danh #%' and sdt is null and email is null and ghi_chu is null) = 2,
    'bản ẩn danh bị đổi sau khi khách nhắn lại';
  assert not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_x') and noi_dung is not null), 'nội dung quay lại hội thoại cũ';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_x')) = 3, 'hội thoại cũ không thêm tin';
  assert not exists (select 1 from public.ban_ghi where doi_tac_id in (pg_temp.v('d_x'), pg_temp.v('d_x2')) and tieu_de not like 'Khách đã ẩn danh #%'), 'thẻ cũ không đổi lại';
end $$;
-- hộp thư không gửi ra được cho hội thoại của khách đã ẩn danh
select pg_temp.la('00000000-0000-0000-0000-000000056c01');
do $$ begin
  begin perform public.gui_tin_khach(pg_temp.v('ht_x'), 'Chào anh'); raise exception 'LỖI: gửi được tin cho khách đã ẩn danh';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;

-- không hoàn tác / không chạy lại; ACL
select pg_temp.la('00000000-0000-0000-0000-000000056c01');
do $$ begin
  begin perform public.an_danh_khach(pg_temp.v('d_x'), 'Làm lại lần hai theo đơn khác'); raise exception 'LỖI: ẩn danh lần hai';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- Y vẫn ẩn danh được riêng
  perform public.an_danh_khach(pg_temp.v('d_y'), 'Đơn yêu cầu xoá dữ liệu ngày 02/12');
  assert (select ten from public.doi_tac where id = pg_temp.v('d_y')) like 'Khách đã ẩn danh #%', 'Y ẩn danh được riêng';
end $$;
reset role;
do $$ begin
  assert has_function_privilege('authenticated', 'public.an_danh_khach(uuid, text)', 'execute')
    and not has_function_privilege('anon', 'public.an_danh_khach(uuid, text)', 'execute'), 'an_danh_khach: authenticated có, anon không';
end $$;

rollback;
