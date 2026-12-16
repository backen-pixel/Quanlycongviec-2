-- Kiểm trigger huy_yeu_cau_khi_ket_thuc (585) — yêu cầu duyệt khi thẻ đổi trạng thái kết thúc; cả hai cột kết thúc nối CÙNG nút duyệt "duyet". ROLLBACK.
--   1. thắng → huỷ ở giao dịch khác (ket_thuc_luc đổi): yêu cầu cũ bị huỷ + nhả khoá, đúng 1 yêu cầu mới hợp lệ, duyệt được.
--   2. thắng → huỷ TRONG CÙNG giao dịch (ket_thuc_luc không đổi, chỉ đổi loại kết quả): vẫn huỷ + nhả khoá.
--   3. yêu cầu do HỆ THỐNG từ chối (duyet_luong LUONG-5) cũng được nhả khoá khi mở lại → quay về bước duyệt sinh yêu cầu mới (ON CONFLICT không nuốt).
--   4. id nút do người dùng đặt có chứa "~huy~" KHÔNG bị coi là đã nhả khoá (xét theo cột da_huy_khoa, không theo nội dung nut_id).
-- Dựng dữ liệu "giao dịch trước" bằng session_replication_role = replica để KHÔNG kích trigger ở bước dựng; assert yêu cầu còn 'cho' ngay trước thao tác cần kiểm.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000369e01', 'u369e1@t.local'), ('00000000-0000-0000-0000-000000369e02', 'u369e2@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000369e01', 'h-369e', 'H369e');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000369e01', '30000000-0000-0000-0000-000000369e01', 'A369e', 'A369e');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000369e01', '30000000-0000-0000-0000-000000369e01', '00000000-0000-0000-0000-000000369e01', '369e-1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369e02', '30000000-0000-0000-0000-000000369e01', '00000000-0000-0000-0000-000000369e02', '369e-2', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000369e01', '10000000-0000-0000-0000-000000369e01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369e02', '10000000-0000-0000-0000-000000369e01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000369e01', '20000000-0000-0000-0000-000000369e01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000369e01';
insert into t select 'b' || b.thu_tu, b.id from public.module_buoc b join public.module m on m.id = b.module_id
  where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000369e01' and m.ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000369e01', '30000000-0000-0000-0000-000000369e01', 'Đơn 369e',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'duyet', 'loai', 'duyet', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('vai_tro', 'quan_tri')),
      jsonb_build_object('id', 'sx', 'loai', 'module', 'module_id', pg_temp.v('m_san_xuat'), 'x', 0, 'y', 0)),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'e1', 'tu', 'crm', 'tu_cong', pg_temp.v('b8'), 'den', 'duyet'),
      jsonb_build_object('id', 'e2', 'tu', 'crm', 'tu_cong', pg_temp.v('b7'), 'den', 'duyet'),
      jsonb_build_object('id', 'e_dy', 'tu', 'duyet', 'tu_cong', 'dong_y', 'den', 'sx', 'cau_hinh', jsonb_build_object('giao_cho', 'vai_tro:nhan_vien')))));
select pg_temp.la('00000000-0000-0000-0000-000000369e01');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000369e01');
reset role;

-- ── 1. thắng → huỷ, hai giao dịch ──
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369e01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ thắng rồi huỷ"}');
  insert into t values ('the1', v);
  perform public.chuyen_buoc(v, pg_temp.v('b6'));   -- chốt → tự sang Khách mới (b8): sinh yêu cầu D
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, '1: thắng có 1 yêu cầu D đang chờ';
end $$;
reset role;
set local session_replication_role = replica;   -- "giao dịch trước": lùi thời điểm KHÔNG kích trigger
update public.luong_cho_duyet set tao_luc = tao_luc - interval '2 hours' where ban_ghi_id = pg_temp.v('the1');
update public.ban_ghi set ket_thuc_luc = ket_thuc_luc - interval '1 hour' where id = pg_temp.v('the1');
set local session_replication_role = origin;
do $$ begin
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the1') and trang_thai = 'cho' and not da_huy_khoa) = 1, '1: NGAY TRƯỚC khi chuyển, yêu cầu D vẫn đang chờ (bước dựng không kích trigger)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid := pg_temp.v('the1'); yc uuid; begin
  perform public.chuyen_buoc(v, pg_temp.v('b7'), 'khách từ chối');
  assert (select loai from public.module_buoc where id = (select buoc_id from public.ban_ghi where id = v)) = 'huy', '1: đã sang cột huỷ';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, '1: đúng 1 yêu cầu D hợp lệ (của cột huỷ)';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'tu_choi' and da_huy_khoa and nut_id like '%~huy~%') = 1, '1: yêu cầu cũ của cột thắng bị huỷ + nhả khoá';
  select id into yc from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho';
  perform public.duyet_luong(yc, true);
  assert (select trang_thai from public.luong_cho_duyet where id = yc) = 'dong_y', '1: duyệt được yêu cầu của cột huỷ';
end $$;

-- ── 2. thắng → huỷ trong CÙNG giao dịch (ket_thuc_luc giữ nguyên, chỉ đổi loại kết quả) ──
do $$ declare v uuid; k1 timestamptz; k2 timestamptz; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369e01', pg_temp.v('m_crm'), '{"tieu_de": "Thắng huỷ cùng giao dịch"}');
  insert into t values ('the2', v);
  perform public.chuyen_buoc(v, pg_temp.v('b6'));
  select ket_thuc_luc into k1 from public.ban_ghi where id = v;
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, '2: thắng có 1 yêu cầu D';
  perform public.chuyen_buoc(v, pg_temp.v('b7'), 'khách từ chối');
  select ket_thuc_luc into k2 from public.ban_ghi where id = v;
  assert k1 = k2, '2: ket_thuc_luc không đổi trong cùng giao dịch (điều kiện của ca này)';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, '2: đúng 1 yêu cầu D hợp lệ sau thắng → huỷ cùng giao dịch';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and da_huy_khoa) = 1, '2: yêu cầu của cột thắng đã nhả khoá';
end $$;
reset role;

-- ── 3. yêu cầu do HỆ THỐNG từ chối (duyet_luong LUONG-5) được nhả khoá khi mở lại ──
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369e01', pg_temp.v('m_crm'), '{"tieu_de": "Hệ thống từ chối"}');
  insert into t values ('the3', v);
  perform public.chuyen_buoc(v, pg_temp.v('b6'));
end $$;
reset role;
set local session_replication_role = replica;
update public.luong_cho_duyet set tao_luc = tao_luc - interval '2 hours' where ban_ghi_id = pg_temp.v('the3');
update public.ban_ghi set ket_thuc_luc = ket_thuc_luc - interval '1 hour' where id = pg_temp.v('the3');
set local session_replication_role = origin;
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid := pg_temp.v('the3'); begin
  perform public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho'), true);   -- yêu cầu cũ hơn lúc kết thúc → hệ thống từ chối
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'tu_choi' and nguoi_duyet is null and not da_huy_khoa) = 1, '3: yêu cầu bị hệ thống từ chối, khoá còn giữ';
  perform public.chuyen_buoc(v, pg_temp.v('b2'), 'Mở lại để kiểm thử');   -- mở lại (quản trị có quyền chốt) → trigger nhả khoá dòng hệ thống từ chối
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and da_huy_khoa) = 1, '3: dòng hệ thống từ chối đã nhả khoá khi mở lại';
  perform public.chuyen_buoc(v, pg_temp.v('b6'));   -- quay lại cột chốt → b8 nối nút D
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, '3: quay về bước duyệt sinh yêu cầu MỚI (không bị ON CONFLICT nuốt)';
end $$;
reset role;

-- ── 4. id nút của người dùng chứa "~huy~" không bị bỏ sót ──
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369e01', pg_temp.v('m_crm'), '{"tieu_de": "Nút có ~huy~"}');
  insert into t values ('the4', v);
end $$;
reset role;
insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro)
select '30000000-0000-0000-0000-000000369e01', '10000000-0000-0000-0000-000000369e01', pg_temp.v('the4'), (select id from public.luong_phien_ban limit 1), 'nut~huy~cua-nguoi-dung', 'quan_tri';
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid := pg_temp.v('the4'); begin
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho' and not da_huy_khoa and nut_id = 'nut~huy~cua-nguoi-dung') = 1, '4: yêu cầu có id nút chứa ~huy~ đang chờ';
  perform public.chuyen_buoc(v, pg_temp.v('b6'));
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and nut_id like 'nut~huy~cua-nguoi-dung%' and trang_thai = 'tu_choi' and da_huy_khoa) = 1, '4: yêu cầu bị huỷ dù id nút chứa ~huy~';
end $$;
reset role;
-- ── 5. từ chối của NGƯỜI (nguoi_duyet khác null) với lý do trùng lý do hệ thống được GIỮ NGUYÊN khi thẻ đóng / mở lại ──
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369e01', pg_temp.v('m_crm'), '{"tieu_de": "Từ chối của người"}');
  insert into t values ('the5', v);
end $$;
reset role;
insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro, trang_thai, nguoi_duyet, ly_do, duyet_luc)
select '30000000-0000-0000-0000-000000369e01', '10000000-0000-0000-0000-000000369e01', pg_temp.v('the5'), (select id from public.luong_phien_ban limit 1), 'nguoi-tu-choi', 'quan_tri',
       'tu_choi', '20000000-0000-0000-0000-000000369e02', 'thẻ đã kết thúc', now();
select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid := pg_temp.v('the5'); begin
  perform public.chuyen_buoc(v, pg_temp.v('b6'));   -- đóng thẻ
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and nut_id = 'nguoi-tu-choi' and not da_huy_khoa and nguoi_duyet is not null) = 1, '5: từ chối của người giữ nguyên khi thẻ đóng (không đổi nut_id, không da_huy_khoa)';
  perform public.chuyen_buoc(v, pg_temp.v('b2'), 'Mở lại để kiểm thử');   -- mở lại
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and nut_id = 'nguoi-tu-choi' and not da_huy_khoa and nguoi_duyet is not null) = 1, '5: từ chối của người giữ nguyên khi thẻ mở lại';
end $$;
reset role;
rollback;
