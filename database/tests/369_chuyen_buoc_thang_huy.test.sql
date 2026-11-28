-- Kiểm 369 (Codex lượt 2): đổi giữa hai cột kết thúc KHÁC kết quả (thắng → huỷ) khi cả hai cột nối CÙNG nút duyệt: yêu cầu cũ bị huỷ + nhả khoá (nut_id~huy~),
-- yêu cầu mới của cột huỷ KHÔNG bị ON CONFLICT nuốt → đúng 1 yêu cầu hợp lệ, duyệt được. Mô phỏng hai giao dịch: lùi thời điểm yêu cầu cũ / kết thúc trước lần chuyển thứ hai. ROLLBACK.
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
-- b8 (Khách mới, thắng) và b7 (Thua / huỷ, huỷ) cùng nối nút "duyet"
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

select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369e01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ thắng rồi huỷ"}');
  insert into t values ('the', v);
  perform public.chuyen_buoc(v, pg_temp.v('b6'));   -- chốt → tự sang Khách mới (b8): sinh yêu cầu duyệt D
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, 'thắng: 1 yêu cầu D đang chờ';
end $$;
reset role;
-- giao dịch khác: lùi yêu cầu D và thời điểm kết thúc
update public.luong_cho_duyet set tao_luc = tao_luc - interval '2 hours' where ban_ghi_id = pg_temp.v('the');
update public.ban_ghi set ket_thuc_luc = ket_thuc_luc - interval '1 hour' where id = pg_temp.v('the');

select pg_temp.la('00000000-0000-0000-0000-000000369e02');
do $$ declare v uuid := pg_temp.v('the'); yc uuid; begin
  perform public.chuyen_buoc(v, pg_temp.v('b7'), 'khách từ chối');   -- thắng → huỷ, cột huỷ cũng nối D
  assert (select loai from public.module_buoc where id = (select buoc_id from public.ban_ghi where id = v)) = 'huy', 'đã sang cột huỷ';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, 'đúng 1 yêu cầu D hợp lệ (của cột huỷ), không bị khoá duy nhất nuốt';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'tu_choi' and nut_id like '%~huy~%') = 1, 'yêu cầu cũ của cột thắng bị huỷ + nhả khoá';
  select id into yc from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho';
  perform public.duyet_luong(yc, true);
  assert (select trang_thai from public.luong_cho_duyet where id = yc) = 'dong_y', 'duyệt được yêu cầu của cột huỷ';
end $$;
reset role;
rollback;
