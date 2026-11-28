-- Kiểm 082: theo dõi hạn — thẻ mở có hạn thẻ hoặc hạn giai đoạn trong cửa sổ; han = mốc sớm hơn; thẻ kết thúc / ngoài cửa sổ không vào; phạm vi theo quyền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- A: quản trị công ty (thấy mọi thẻ); B: nhân viên (crm.xem phạm vi tham gia → chỉ thẻ mình phụ trách)
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000082001', 'a082@t.local'), ('00000000-0000-0000-0000-000000082002', 'b082@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000082a01', 'h-082', 'H082');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000082c01', '30000000-0000-0000-0000-000000082a01', 'ct082', 'Công ty 082');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000082c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000082a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000082001', '30000000-0000-0000-0000-000000082a01', '00000000-0000-0000-0000-000000082001', 'A082', '2024-01-01'),
  ('20000000-0000-0000-0000-000000082002', '30000000-0000-0000-0000-000000082a01', '00000000-0000-0000-0000-000000082002', 'B082', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000082001', '10000000-0000-0000-0000-000000082c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000082002', '10000000-0000-0000-0000-000000082c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000082c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000082a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- A tạo ba thẻ; thẻ y giao B
select pg_temp.la('00000000-0000-0000-0000-000000082001');
do $$ begin
  insert into t values ('x', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "X"}'));
  insert into t values ('y', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Y", "phu_trach_id": "20000000-0000-0000-0000-000000082002"}'));
  insert into t values ('z', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Z"}'));
end $$;
reset role;

-- hạn giai đoạn: Tiếp nhận (b_1) 2 ngày. x vào Tiếp nhận 5 ngày trước → hạn giai đoạn trễ 3 ngày; y có hạn thẻ ngày mai, z hạn thẻ 30 ngày nữa.
-- (đặt han_ngay SAU khi tạo thẻ nên 054 không tự đặt han_chot cho ba thẻ)
update public.module_buoc set han_ngay = 2 where id = pg_temp.v('b_1');
-- 369: 359 chặn sửa nhật ký; bài kiểm lùi ngày bằng lối ngoại lệ (chỉ quanh câu này, người chạy là chủ CSDL)
insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;
update public.nhat_ky set luc = now() - interval '5 days' where ban_ghi_id = pg_temp.v('x')::text and bang = 'ban_ghi';
delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
update public.ban_ghi set tao_luc = now() - interval '5 days' where id = pg_temp.v('x');
update public.ban_ghi set han_chot = (now() at time zone 'Asia/Ho_Chi_Minh')::date + 1 where id = pg_temp.v('y');
update public.ban_ghi set han_chot = (now() at time zone 'Asia/Ho_Chi_Minh')::date + 30 where id = pg_temp.v('z');
-- y, z vào Tiếp nhận hôm nay → hạn giai đoạn hôm nay + 2 (sau ngày mai) nên y lấy hạn thẻ; z lấy hạn giai đoạn → để z ngoài cửa sổ, đưa z sang Tư vấn (không hạn)
select pg_temp.la('00000000-0000-0000-0000-000000082001');
do $$ begin perform public.chuyen_buoc(pg_temp.v('z'), pg_temp.v('b_2')); end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000082001');
do $$ declare r jsonb; x jsonb; y jsonb; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  r := public.theo_doi_han(pg_temp.v('ct'), pg_temp.v('crm'), 7);
  x := (select e from jsonb_array_elements(r) e where (e ->> 'id')::uuid = pg_temp.v('x'));
  y := (select e from jsonb_array_elements(r) e where (e ->> 'id')::uuid = pg_temp.v('y'));
  assert jsonb_array_length(r) = 2, 'x (hạn giai đoạn) + y (hạn thẻ ngày mai), z ngoài cửa sổ: ' || r::text;
  assert (r -> 0 ->> 'id')::uuid = pg_temp.v('x'), 'xếp theo hạn, trễ nhất lên đầu';
  assert (x ->> 'han_buoc')::date = v_nay - 3 and (x ->> 'tre')::int = 3 and x ->> 'buoc' = 'Tiếp nhận', 'x trễ 3 ngày theo giai đoạn: ' || x::text;
  assert (y ->> 'han')::date = v_nay + 1 and (y ->> 'han_buoc')::date = v_nay + 2 and (y ->> 'tre')::int = -1, 'y: han = mốc sớm hơn = ngày mai: ' || y::text;
  assert jsonb_array_length(public.theo_doi_han(pg_temp.v('ct'), pg_temp.v('crm'), 30)) = 3, 'cửa sổ 30 ngày có z';
  begin perform public.theo_doi_han(pg_temp.v('ct'), pg_temp.v('crm'), 61); assert false, 'cửa sổ > 60 phải lỗi'; exception when raise_exception then null; end;

  -- x sang Tư vấn (không han_ngay, không hạn thẻ) → ra khỏi danh sách; y huỷ (kết thúc) → ra
  perform public.chuyen_buoc(pg_temp.v('x'), pg_temp.v('b_2'));
  perform public.chuyen_buoc(pg_temp.v('y'), pg_temp.v('b_4'), 'không phù hợp');
  r := public.theo_doi_han(pg_temp.v('ct'), pg_temp.v('crm'), 7);
  assert jsonb_array_length(r) = 0, 'không còn thẻ trong cửa sổ: ' || r::text;
end $$;
reset role;

-- B chỉ thấy thẻ mình (z giao B, hạn 30 ngày)
update public.ban_ghi set phu_trach_id = '20000000-0000-0000-0000-000000082002' where id = pg_temp.v('z');
select pg_temp.la('00000000-0000-0000-0000-000000082002');
do $$ declare r jsonb; begin
  r := public.theo_doi_han(pg_temp.v('ct'), pg_temp.v('crm'), 30);
  assert jsonb_array_length(r) = 1 and (r -> 0 ->> 'id')::uuid = pg_temp.v('z') and r -> 0 ->> 'phu_trach' = 'B082', 'B chỉ thấy z: ' || r::text;
end $$;
reset role;
rollback;
