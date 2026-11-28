-- Kiểm 025: điều kiện mới (VÀ / HOẶC, hạn, kiểu cũ), Cập nhật việc, Chờ (khoảng / trước hạn / bỏ khi kết thúc / không trùng),
-- email qua hàng đợi (thử lại, lỗi hẳn), nhật ký chạy + RLS, kiểm tra đồ thị. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- AD = quản lý HST · QT = Quản lý công ty · N1, N2 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000250' || x)::uuid, 'u25' || x || '@t.local'
from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000025a01', 'h-025', 'H25');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000025a01', '30000000-0000-0000-0000-000000025a01', 'A25', 'A25');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, email, ngay_vao)
select ('20000000-0000-0000-0000-0000000250' || x)::uuid, '30000000-0000-0000-0000-000000025a01', ('00000000-0000-0000-0000-0000000250' || x)::uuid,
       '25-' || x, case when x <> '04' then 'nv25-' || x || '@t.local' end, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000025001', '10000000-0000-0000-0000-000000025a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000025002', '10000000-0000-0000-0000-000000025a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000025003', '10000000-0000-0000-0000-000000025a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000025004', '10000000-0000-0000-0000-000000025a01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000025a01', '20000000-0000-0000-0000-000000025001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000025a01';
-- 056 chia CRM mẫu thành 3 pipeline (9 giai đoạn). Test này dùng bộ 5 giai đoạn cũ làm dữ liệu thử: bỏ 4 giai đoạn mới, đánh số lại, gỡ cờ.
delete from public.module_buoc b using public.module m
where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000025a01' and m.ma = 'crm'
  and b.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = case b.ten when 'Thiết kế – báo giá' then 3 when 'Chốt hợp đồng' then 4 else 5 end, chuyen_sang = null
from public.module m where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000025a01' and m.ma = 'crm'
  and b.ten in ('Thiết kế – báo giá', 'Chốt hợp đồng', 'Thua / huỷ');
insert into t select 'b_' || m.ma || '_' || b.loai || '_' || b.thu_tu, b.id
from public.module_buoc b join public.module m on m.id = b.module_id where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000025a01';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.hom_nay() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.hom_nay() to authenticated;

-- ── Hàm so: số, ngày, chữ, rỗng, hạn ──
do $$ begin
  assert public.luong_khop('85000000', '>', '50000000') and not public.luong_khop('abc', '>', '1'), 'so số';
  assert public.luong_khop('2026-12-01', '>', '30/11/2026') and public.luong_khop('2026-12-01', '<', '2026-12-02'), 'so ngày (cả dd/mm/yyyy)';
  assert public.luong_khop('Tủ Bếp', 'chua', 'bếp') and public.luong_khop('Tủ áo', 'khong_chua', 'bếp'), 'chứa / không chứa';
  assert public.luong_khop(null, 'trong', null) and public.luong_khop('x', 'khong_trong', null), 'rỗng';
  assert public.luong_khop((pg_temp.hom_nay() + 2)::text, 'con_duoi_ngay', '3') and not public.luong_khop((pg_temp.hom_nay() + 9)::text, 'con_duoi_ngay', '3'), 'còn dưới N ngày';
  assert public.luong_khop((pg_temp.hom_nay() - 1)::text, 'qua_han', null) and not public.luong_khop(pg_temp.hom_nay()::text, 'qua_han', null), 'quá hạn';
end $$;

-- Luồng: CRM "Tư vấn" → Điều kiện [gấp: ưu tiên cao VÀ còn ≤3 ngày | trễ: quá hạn] → gấp: báo QT ; còn lại: Cập nhật (ưu tiên cao, hạn +7,
--        giao vai Nhân viên) → Thông báo phụ trách kèm email ; CRM "Thiết kế" → Chờ 2 ngày → Nhắc phụ trách ;
--        CRM "Chốt" → Chờ tới 1 ngày trước hạn (không bỏ khi kết thúc) → Nhắc phụ trách
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000025a01', '30000000-0000-0000-0000-000000025a01', 'L25',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'dk', 'loai', 're_nhanh', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('nhanh', jsonb_build_array(
        jsonb_build_object('id', 'gap', 'ket_hop', 'va', 'dieu_kien', jsonb_build_array(
          jsonb_build_object('truong', 'uu_tien', 'phep', '=', 'gia_tri', 'cao'),
          jsonb_build_object('truong', 'han_chot', 'phep', 'con_duoi_ngay', 'gia_tri', '3'))),
        jsonb_build_object('id', 'tre', 'ket_hop', 'hoac', 'dieu_kien', jsonb_build_array(
          jsonb_build_object('truong', 'han_chot', 'phep', 'qua_han', 'gia_tri', '')))))),
      jsonb_build_object('id', 'tb_gap', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'vai_tro:quan_tri', 'noi_dung', 'Đơn gấp')),
      jsonb_build_object('id', 'cn', 'loai', 'cap_nhat', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('uu_tien', 'cao', 'han_chot_sau', '7', 'giao_cho', 'vai_tro:nhan_vien')),
      jsonb_build_object('id', 'tb_mail', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'nguoi_phu_trach', 'noi_dung', 'Việc mới cho bạn', 'kenh_email', true)),
      jsonb_build_object('id', 'cho2', 'loai', 'cho', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('kieu', 'khoang', 'so', 2, 'don_vi', 'ngay')),
      jsonb_build_object('id', 'tb_nhac', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'nguoi_phu_trach', 'noi_dung', 'Nhắc báo giá')),
      jsonb_build_object('id', 'cho_han', 'loai', 'cho', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('kieu', 'truoc_han', 'so', 1, 'bo_neu_ket_thuc', false)),
      jsonb_build_object('id', 'tb_han', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'nguoi_phu_trach', 'noi_dung', 'Mai tới hạn'))),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'e1', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thuong_2'), 'den', 'dk'),
      jsonb_build_object('id', 'e2', 'tu', 'dk', 'tu_cong', 'gap', 'den', 'tb_gap'),
      jsonb_build_object('id', 'e3', 'tu', 'dk', 'tu_cong', 'con_lai', 'den', 'cn'),
      jsonb_build_object('id', 'e4', 'tu', 'cn', 'tu_cong', 'ra', 'den', 'tb_mail'),
      jsonb_build_object('id', 'e5', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thuong_3'), 'den', 'cho2'),
      jsonb_build_object('id', 'e6', 'tu', 'cho2', 'tu_cong', 'ra', 'den', 'tb_nhac'),
      jsonb_build_object('id', 'e7', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thang_4'), 'den', 'cho_han'),
      jsonb_build_object('id', 'e8', 'tu', 'cho_han', 'tu_cong', 'ra', 'den', 'tb_han'))));

-- ── Kiểm tra đồ thị: bản đúng không lỗi; bản sai bắt đủ lỗi của nút mới ──
select pg_temp.la('00000000-0000-0000-0000-000000025001');
do $$ declare l text[]; begin
  assert not exists (select 1 from public.kiem_tra_luong('30000000-0000-0000-0000-000000025a01',
    (select ban_nhap from public.luong where id = '60000000-0000-0000-0000-000000025a01'))), 'luồng mẫu hợp lệ';
  select array_agg(loi) into l from public.kiem_tra_luong('30000000-0000-0000-0000-000000025a01', jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'm', 'loai', 'module', 'module_id', pg_temp.v('m_crm')),
      jsonb_build_object('id', 'c', 'loai', 'cho', 'cau_hinh', jsonb_build_object('so', 0)),
      jsonb_build_object('id', 'u', 'loai', 'cap_nhat', 'cau_hinh', '{}'::jsonb),
      jsonb_build_object('id', 'r', 'loai', 're_nhanh', 'cau_hinh', jsonb_build_object('nhanh', jsonb_build_array(
        jsonb_build_object('id', 'x', 'dieu_kien', jsonb_build_array(jsonb_build_object('truong', 'luong_thang', 'phep', '=')))))),
      jsonb_build_object('id', 'g', 'loai', 'cap_nhat', 'cau_hinh', jsonb_build_object('giao_cho', 'vai_tro:khong_co'))),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'a', 'tu', 'm', 'tu_cong', pg_temp.v('b_crm_thuong_2'), 'den', 'c'),
      jsonb_build_object('id', 'b', 'tu', 'm', 'tu_cong', pg_temp.v('b_crm_thuong_3'), 'den', 'u'),
      jsonb_build_object('id', 'd', 'tu', 'u', 'tu_cong', 'sai', 'den', 'r'),
      jsonb_build_object('id', 'e', 'tu', 'r', 'tu_cong', 'x', 'den', 'g'))));
  assert 'Nút cần có đường ra' = any (l), 'Chờ không có đường ra';
  assert 'Thời gian chờ phải là số nguyên từ 1 tới 365' = any (l), 'Chờ 0 ngày';
  assert 'Chưa chọn cần đổi gì' = any (l), 'Cập nhật trống';
  assert 'Cổng ra không hợp lệ' = any (l), 'Cập nhật chỉ có cổng "ra"';
  assert 'Điều kiện chưa chọn trường hoặc phép so' = any (l), 'trường lạ';
  assert 'Vai trò giao việc không tồn tại' = any (l), 'vai trò lạ';
end $$;
select public.phat_hanh_luong('60000000-0000-0000-0000-000000025a01');

-- ── Đơn A: ưu tiên cao, hạn +2 → nhánh "gấp" báo QT; nhật ký ghi đúng nhánh ──
select pg_temp.la('00000000-0000-0000-0000-000000025003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000025a01', pg_temp.v('m_crm'),
    jsonb_build_object('tieu_de', 'Đơn A', 'uu_tien', 'cao', 'han_chot', pg_temp.hom_nay() + 2));
  insert into t values ('a', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000025002' and noi_dung like 'Đơn gấp%'), 'nhánh gấp báo QT';
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('a') and nut_id = 'dk' and chi_tiet = 'Khớp nhánh 1'), 'nhật ký: khớp nhánh 1';
  assert (select uu_tien from public.ban_ghi where id = pg_temp.v('a')) = 'cao', 'nhánh gấp không đi qua Cập nhật';
end $$;

-- ── Kiểu nhánh cũ {truong, phep, gia_tri} vẫn chạy ──
do $$ declare b public.ban_ghi; begin
  select * into b from public.ban_ghi where id = pg_temp.v('a');
  assert public.luong_nhanh_khop(b, '{"id": "x", "truong": "tieu_de", "phep": "chua", "gia_tri": "đơn"}'), 'nhánh kiểu cũ';
  assert not public.luong_nhanh_khop(b, '{"id": "x", "ket_hop": "va", "dieu_kien": [{"truong": "uu_tien", "phep": "=", "gia_tri": "cao"}, {"truong": "so", "phep": ">", "gia_tri": "99"}]}'), 'VÀ: một sai là sai';
  assert public.luong_nhanh_khop(b, '{"id": "x", "ket_hop": "hoac", "dieu_kien": [{"truong": "uu_tien", "phep": "=", "gia_tri": "thap"}, {"truong": "giai_doan", "phep": "chua", "gia_tri": "tư vấn"}]}'), 'HOẶC + trường giai đoạn';
end $$;

-- ── Đơn B: không hạn → "còn lại" → Cập nhật: ưu tiên cao, hạn +7, giao N2 (ít việc nhất) → thông báo + email cho N2 ──
select pg_temp.la('00000000-0000-0000-0000-000000025003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000025a01', pg_temp.v('m_crm'), '{"tieu_de": "Đơn B"}');
  insert into t values ('b', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
end $$;
reset role;
do $$ declare r public.ban_ghi; j public.luong_viec; begin
  select * into r from public.ban_ghi where id = pg_temp.v('b');
  assert r.uu_tien = 'cao' and r.han_chot = pg_temp.hom_nay() + 7, 'Cập nhật: ưu tiên + hạn';
  assert r.phu_trach_id = '20000000-0000-0000-0000-000000025004', 'giao người vai Nhân viên ít việc nhất (N2)';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = r.phu_trach_id and noi_dung like 'Bạn được giao%quy trình tự giao%'), 'báo người được giao';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = r.phu_trach_id and noi_dung like 'Việc mới cho bạn%'), 'thông báo sau Cập nhật tới người mới';
  select * into j from public.luong_viec where ban_ghi_id = r.id and loai = 'email';
  assert j.trang_thai = 'cho' and j.du_lieu -> 'nguoi' = jsonb_build_array(r.phu_trach_id), 'email vào hàng đợi cho người phụ trách';
  assert j.du_lieu ->> 'noi_dung' like 'Việc mới cho bạn — [% #' || r.so || ']' and j.du_lieu ->> 'noi_dung' not like '%' || r.tieu_de || '%',
    'email chỉ mang mã việc, không tiêu đề';
  assert (select chi_tiet from public.luong_nhat_ky where ban_ghi_id = r.id and nut_id = 'cn') like 'Đổi ưu tiên cao, hạn %, giao 25-04', 'nhật ký Cập nhật';
  insert into t values ('mail_b', j.id);
end $$;

-- ── Thợ chạy nền: người dùng không gọi được; N2 không có email → bỏ qua, ghi lý do ──
select pg_temp.la('00000000-0000-0000-0000-000000025001');
do $$ begin
  begin perform public.luong_chay_den_han(); raise exception 'LỖI: người dùng gọi được thợ chạy nền';
  exception when insufficient_privilege then null; end;
  begin perform 1 from public.luong_viec; raise exception 'LỖI: đọc được hàng đợi';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert jsonb_array_length(public.luong_chay_den_han()) = 0, 'không có email nào để gửi (N2 chưa có email)';
  assert (select trang_thai from public.luong_viec where id = pg_temp.v('mail_b')) = 'xong', 'việc email không người nhận → xong';
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('b') and ket_qua = 'bo_qua' and chi_tiet like 'Người nhận chưa có email%'), 'ghi lý do';
end $$;

-- ── Email có người nhận: lỗi → thử lại; lần sau thành công; 3 lần lỗi → lỗi hẳn ──
do $$ declare ra jsonb; v_id uuid; begin
  insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu)
  select he_sinh_thai_id, id, luong_phien_ban_id, 'tb_mail', 'email', jsonb_build_object('nguoi', jsonb_build_array('20000000-0000-0000-0000-000000025003'), 'noi_dung', 'Thử')
  from public.ban_ghi where id = pg_temp.v('b') returning id into v_id;
  ra := public.luong_chay_den_han();
  assert jsonb_array_length(ra) = 1 and ra -> 0 -> 'den' -> 0 ->> 'email' = 'nv25-03@t.local' and ra -> 0 ->> 'duong_dan' like '/m/crm?mo=%', 'trả email cho backend';
  assert jsonb_array_length(public.luong_chay_den_han()) = 0, 'đang gửi thì không nhặt lại';
  perform public.luong_xong_email(v_id, 'SMTP từ chối');
  assert (select trang_thai = 'cho' and chay_luc > now() from public.luong_viec where id = v_id), 'lỗi → hẹn thử lại';
  update public.luong_viec set chay_luc = now() - interval '1 second' where id = v_id;
  ra := public.luong_chay_den_han();
  perform public.luong_xong_email(v_id, null, 1);
  assert (select trang_thai from public.luong_viec where id = v_id) = 'xong', 'lần 2 thành công';
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('b') and chi_tiet = 'Đã gửi email cho 1 người'), 'nhật ký gửi email';

  update public.luong_viec set trang_thai = 'cho', so_lan_thu = 0, chay_luc = now() - interval '1 second' where id = v_id;
  for i in 1..3 loop
    ra := public.luong_chay_den_han();
    perform public.luong_xong_email(v_id, 'hỏng');
    update public.luong_viec set chay_luc = now() - interval '1 second' where id = v_id and trang_thai = 'cho';
  end loop;
  assert (select trang_thai from public.luong_viec where id = v_id) = 'loi', '3 lần lỗi → lỗi hẳn';
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('b') and ket_qua = 'loi' and chi_tiet like 'Gửi email lỗi (đã thử 3 lần)%'), 'nhật ký lỗi';
end $$;

-- ── Nút Chờ: hẹn 2 ngày, kéo qua lại không hẹn trùng, chưa tới hạn không chạy; tới hạn → nhắc ──
select pg_temp.la('00000000-0000-0000-0000-000000025003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000025a01', pg_temp.v('m_crm'), '{"tieu_de": "Đơn C"}');
  insert into t values ('c', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_3'));
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_bat_dau_1'));
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_3'));
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.luong_viec where ban_ghi_id = pg_temp.v('c') and loai = 'cho' and trang_thai = 'cho') = 1, 'chỉ một lượt chờ';
  assert (select chay_luc from public.luong_viec where ban_ghi_id = pg_temp.v('c') and loai = 'cho') between now() + interval '47 hours' and now() + interval '49 hours', 'hẹn 2 ngày';
  perform public.luong_chay_den_han();
  assert not exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('c') and noi_dung like 'Nhắc báo giá%'), 'chưa tới hạn chưa nhắc';
  update public.luong_viec set chay_luc = now() - interval '1 second' where ban_ghi_id = pg_temp.v('c') and loai = 'cho';
  perform public.luong_chay_den_han();
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000025003' and ban_ghi_id = pg_temp.v('c') and noi_dung like 'Nhắc báo giá%'), 'tới hạn → nhắc';
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('c') and nut_id = 'cho2' and chi_tiet = 'Hết thời gian chờ — chạy tiếp'), 'nhật ký hết chờ';
end $$;

-- ── Chờ rồi việc bị huỷ → không nhắc ──
select pg_temp.la('00000000-0000-0000-0000-000000025003');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000025a01', pg_temp.v('m_crm'), '{"tieu_de": "Đơn D"}');
  insert into t values ('d', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_3'));
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_huy_5'), 'Khách huỷ');
end $$;
reset role;
do $$ begin
  update public.luong_viec set chay_luc = now() - interval '1 second' where ban_ghi_id = pg_temp.v('d') and loai = 'cho';
  perform public.luong_chay_den_han();
  assert (select trang_thai from public.luong_viec where ban_ghi_id = pg_temp.v('d') and loai = 'cho') = 'huy', 'việc đã kết thúc → huỷ chờ';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('d') and noi_dung like 'Nhắc báo giá%'), 'không nhắc việc đã huỷ';
end $$;

-- ── Chờ tới 1 ngày trước hạn (8:00 giờ VN), không bỏ khi việc kết thúc; việc không hạn → bỏ qua ──
select pg_temp.la('00000000-0000-0000-0000-000000025003');
do $$ declare v uuid; w uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000025a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'Đơn E', 'han_chot', pg_temp.hom_nay() + 10));
  w := public.tao_ban_ghi('10000000-0000-0000-0000-000000025a01', pg_temp.v('m_crm'), '{"tieu_de": "Đơn F"}');
  insert into t values ('e', v), ('f', w);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thang_4'));
  perform public.chuyen_buoc(w, pg_temp.v('b_crm_thang_4'));
end $$;
reset role;
do $$ begin
  assert (select chay_luc from public.luong_viec where ban_ghi_id = pg_temp.v('e') and loai = 'cho')
       = ((pg_temp.hom_nay() + 9) + time '08:00') at time zone 'Asia/Ho_Chi_Minh', '8:00 ngày trước hạn';
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('f') and ket_qua = 'bo_qua' and chi_tiet like 'Việc chưa có hạn chót%'), 'không hạn → bỏ qua';
  update public.luong_viec set chay_luc = now() - interval '1 second' where ban_ghi_id = pg_temp.v('e') and loai = 'cho';
  perform public.luong_chay_den_han();
  assert exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('e') and noi_dung like 'Mai tới hạn%'), 'việc đã chốt vẫn nhắc (bo_neu_ket_thuc = false)';
end $$;

-- ── RLS nhật ký chạy: N1 thấy việc của mình, không thấy đơn B (đã giao N2); QT, AD thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000025003');
do $$ begin
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('a')), 'N1 thấy nhật ký đơn A';
  assert not exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('b')), 'N1 không thấy nhật ký đơn đã giao người khác';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000025004');
do $$ begin
  assert exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('b')), 'N2 thấy nhật ký đơn mình phụ trách';
  assert not exists (select 1 from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('a')), 'N2 không thấy đơn A';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000025001');
do $$ begin
  assert (select count(distinct ban_ghi_id) from public.luong_nhat_ky where he_sinh_thai_id = '30000000-0000-0000-0000-000000025a01') = 6, 'quản lý HST thấy cả 6 đơn';
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
