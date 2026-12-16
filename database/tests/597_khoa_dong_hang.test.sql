-- Kiểm trigger khoa_dong_hang_the_ket_thuc (597) trên ban_ghi_dong, thẻ KHÁCH đã chốt (nhóm Khách của 056):
--   · người ghi KHÔNG có quyền chốt → bị chặn (42501); người CÓ quyền chốt → ghi được;
--   · ngữ cảnh không có JWT (hàm hệ thống) → bị chặn với thẻ đã kết thúc. Kiểm các nơi ghi dòng hàng trong 085 / 191 / 250 / 258 / 260 / 262 / 268 / 271:
--     chỉ luu_dong_ban_ghi (người dùng, có JWT) ghi vào thẻ CRM có thể đã kết thúc; 260 / 262 / 268 / 271 ghi vào thẻ Sản xuất / Lắp đặt VỪA TẠO (đang mở) nên không đụng khoá.
--   · thẻ đang mở: ghi bình thường. ROLLBACK.
-- Dùng claim JWT trên phiên chủ CSDL (không đổi role) để cô lập đúng điều kiện quyền chốt của trigger.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.claim(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlstate; end $$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000369f01', 'u369f1@t.local'), ('00000000-0000-0000-0000-000000369f02', 'u369f2@t.local'), ('00000000-0000-0000-0000-000000369f03', 'u369f3@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000369f01', 'h-369f', 'H369f');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000369f01', '30000000-0000-0000-0000-000000369f01', 'A369f', 'A369f');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000369f01', '30000000-0000-0000-0000-000000369f01', '00000000-0000-0000-0000-000000369f01', '369f-1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369f02', '30000000-0000-0000-0000-000000369f01', '00000000-0000-0000-0000-000000369f02', '369f-2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369f03', '30000000-0000-0000-0000-000000369f01', '00000000-0000-0000-0000-000000369f03', '369f-3', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000369f01', '10000000-0000-0000-0000-000000369f01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369f02', '10000000-0000-0000-0000-000000369f01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369f03', '10000000-0000-0000-0000-000000369f01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000369f01', '20000000-0000-0000-0000-000000369f01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000369f01' and ma = 'crm';
insert into t select 'b' || b.thu_tu, b.id from public.module_buoc b join public.module m on m.id = b.module_id
  where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000369f01' and m.ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000369f02');
do $$ declare k uuid; m uuid; begin
  k := public.tao_ban_ghi('10000000-0000-0000-0000-000000369f01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ khách 369f"}');
  m := public.tao_ban_ghi('10000000-0000-0000-0000-000000369f01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ mở 369f"}');
  insert into t values ('khach', k), ('mo', m);
  perform public.dat_nguoi_ban_ghi(k, array['20000000-0000-0000-0000-000000369f03'::uuid]);
  perform public.chuyen_buoc(k, pg_temp.v('b6'));   -- chốt → Khách mới (b8)
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = k), 'thẻ khách đã chốt';
end $$;
reset role;

do $$ declare k uuid := pg_temp.v('khach'); m uuid := pg_temp.v('mo'); r text; begin
  -- người KHÔNG có chốt (nhan_vien tham gia thẻ)
  perform pg_temp.claim('00000000-0000-0000-0000-000000369f03');
  assert not public.co_quyen_ban_ghi(k, 'chot'), 'NV không có quyền chốt trên thẻ khách (điều kiện của test)';
  r := pg_temp.loi(format('insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, so_luong, don_gia) values (%L, 1, ''x'', 1, 1)', k));
  assert r = '42501', 'N-5: không có chốt → ghi dòng hàng thẻ khách đã chốt phải bị chặn (42501), được: ' || coalesce(r, '(không lỗi)');
  -- người CÓ quyền chốt
  perform pg_temp.claim('00000000-0000-0000-0000-000000369f02');
  assert public.co_quyen_ban_ghi(k, 'chot'), 'QA có quyền chốt (điều kiện của test)';
  r := pg_temp.loi(format('insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, so_luong, don_gia) values (%L, 1, ''x'', 1, 1)', k));
  assert r is null, 'N-5: có chốt → ghi được dòng hàng thẻ khách đã chốt, được: ' || coalesce(r, '(không lỗi)');
  -- không JWT (ngữ cảnh hệ thống): bị chặn với thẻ đã kết thúc
  perform set_config('request.jwt.claims', '', true); perform set_config('request.jwt.claim.sub', '', true);
  r := pg_temp.loi(format('insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, so_luong, don_gia) values (%L, 2, ''y'', 1, 1)', k));
  assert r = '42501', 'không JWT: ghi dòng hàng thẻ đã kết thúc bị chặn (ghi chú: quy trình hệ thống chỉ ghi vào thẻ vừa tạo, đang mở), được: ' || coalesce(r, '(không lỗi)');
  -- thẻ đang mở: ghi bình thường kể cả không JWT
  r := pg_temp.loi(format('insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, so_luong, don_gia) values (%L, 1, ''z'', 1, 1)', m));
  assert r is null, 'thẻ đang mở: ghi bình thường, được: ' || coalesce(r, '(không lỗi)');
end $$;
rollback;
