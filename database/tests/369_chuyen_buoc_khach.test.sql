-- XFAIL: chờ pkmax-bit (269) — chuyen_buoc đòi quyền chốt cả khi chuyển cột trong pipeline Khách (thắng→thắng); hết lỗi thì XPASS báo đỏ để bỏ dấu
-- Kiểm 369 (HQ-08): khoá 048 trong chuyen_buoc không chặn nhầm việc chuyển cột trong pipeline Khách (toàn cột thắng, 056) của người KHÔNG có quyền chốt,
-- nhưng vẫn chặn: mở lại thẻ đã kết thúc, đổi kết quả (thắng→huỷ), và đưa thẻ đang mở vào cột thắng. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.chan(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlstate || ':' || sqlerrm; end $$;
grant execute on function pg_temp.chan(text) to authenticated;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000369c01', 'u369c1@t.local'), ('00000000-0000-0000-0000-000000369c02', 'u369c2@t.local'), ('00000000-0000-0000-0000-000000369c03', 'u369c3@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000369c01', 'h-369c', 'H369c');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000369c01', '30000000-0000-0000-0000-000000369c01', 'A369c', 'A369c');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000369c01', '30000000-0000-0000-0000-000000369c01', '00000000-0000-0000-0000-000000369c01', '369c-1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369c02', '30000000-0000-0000-0000-000000369c01', '00000000-0000-0000-0000-000000369c02', '369c-2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369c03', '30000000-0000-0000-0000-000000369c01', '00000000-0000-0000-0000-000000369c03', '369c-3', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000369c01', '10000000-0000-0000-0000-000000369c01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369c02', '10000000-0000-0000-0000-000000369c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369c03', '10000000-0000-0000-0000-000000369c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000369c01', '20000000-0000-0000-0000-000000369c01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000369c01' and ma = 'crm';
insert into t select 'b' || b.thu_tu, b.id from public.module_buoc b join public.module m on m.id = b.module_id
  where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000369c01' and m.ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- QA (quan_tri) tạo 2 thẻ, cho NV (nhan_vien, tham gia, KHÔNG có quyền chốt) tham gia; thẻ 1 chốt thắng → tự sang Khách mới (b8)
select pg_temp.la('00000000-0000-0000-0000-000000369c02');
do $$ declare v1 uuid; v2 uuid; begin
  v1 := public.tao_ban_ghi('10000000-0000-0000-0000-000000369c01', pg_temp.v('m_crm'), '{"tieu_de": "Khách 369"}');
  v2 := public.tao_ban_ghi('10000000-0000-0000-0000-000000369c01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ mở 369"}');
  insert into t values ('the1', v1), ('the2', v2);
  perform public.dat_nguoi_ban_ghi(v1, array['20000000-0000-0000-0000-000000369c03'::uuid]);
  perform public.dat_nguoi_ban_ghi(v2, array['20000000-0000-0000-0000-000000369c03'::uuid]);
  perform public.chuyen_buoc(v1, pg_temp.v('b6'));
  assert (select buoc_id from public.ban_ghi where id = v1) = pg_temp.v('b8') and (select ket_thuc_luc is not null from public.ban_ghi where id = v1), 'thẻ 1 chốt xong sang Khách mới';
end $$;
reset role;
create temp table kt as select ket_thuc_luc from public.ban_ghi where id = (select v from t where k = 'the1');
grant all on kt to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000369c03');
do $$ declare v1 uuid := pg_temp.v('the1'); v2 uuid := pg_temp.v('the2'); r text; begin
  assert not public.co_quyen_ban_ghi(v1, 'chot') and public.co_quyen_ban_ghi(v1, 'chuyen_buoc'), 'NV: có chuyen_buoc, không có chot';
  -- chuyển cột trong pipeline Khách (thắng → thắng): được, giữ nguyên thời điểm kết thúc
  perform public.chuyen_buoc(v1, pg_temp.v('b9'));
  assert (select buoc_id from public.ban_ghi where id = v1) = pg_temp.v('b9'), 'Khách mới → Chăm sóc sau bán không cần chốt';
  assert (select ket_thuc_luc from public.ban_ghi where id = v1) = (select ket_thuc_luc from kt), 'giữ nguyên thời điểm kết thúc';
  perform public.chuyen_buoc(v1, pg_temp.v('b8'));
  assert (select buoc_id from public.ban_ghi where id = v1) = pg_temp.v('b8'), 'và chuyển ngược trong Khách';
  -- vẫn chặn: mở lại thẻ đã kết thúc, đổi thắng → huỷ (cần quyền huỷ), đưa thẻ đang mở vào cột thắng
  r := pg_temp.chan(format('select public.chuyen_buoc(%L, %L)', v1, pg_temp.v('b2')));
  assert r like '42501:%', 'mở lại thẻ đã kết thúc phải bị chặn: ' || coalesce(r, '(không lỗi)');
  r := pg_temp.chan(format('select public.chuyen_buoc(%L, %L, %L)', v1, pg_temp.v('b7'), 'khách từ chối'));
  assert r like '42501:%', 'đổi thắng → huỷ phải bị chặn: ' || coalesce(r, '(không lỗi)');
  r := pg_temp.chan(format('select public.chuyen_buoc(%L, %L)', v2, pg_temp.v('b8')));
  assert r like '42501:%', 'đưa thẻ đang mở vào cột thắng khi không có chốt phải bị chặn: ' || coalesce(r, '(không lỗi)');
  assert (select buoc_id from public.ban_ghi where id = v1) = pg_temp.v('b8') and (select ket_thuc_luc is not null from public.ban_ghi where id = v1), 'thẻ 1 vẫn ở Khách, vẫn kết thúc';
end $$;
reset role;
rollback;
