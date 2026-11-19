-- Kiểm 039: chuẩn hoá SĐT, tìm mọi số trong tin, chỉ lấy số của KHÁCH (bỏ số shop / mẫu trả lời tự động / tin Trang đã gửi /
-- số nhân viên), lưu "SĐT của Trang" dạng chuẩn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- ── Chuẩn hoá + tìm số ──
do $$ begin
  assert public.sdt_vn('+84 912.345.678') = '0912345678', '+84 có dấu';
  assert public.sdt_vn('84912345678') = '0912345678', '84 liền';
  assert public.sdt_vn('0212345678') is null, 'không phải di động';
  assert public.sdt_vn('091234567') is null, 'thiếu số';
  assert public.sdt_trong_tin('Gọi 0912 345 678 hoặc +84 987654321, mã đơn 12345678901') = array['0912345678', '0987654321'], 'hai số, bỏ dãy dài';
  assert public.sdt_trong_tin(null) = '{}', 'rỗng';
end $$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000039001', 'u39@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000039a01', 'h-039', 'H39');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000039a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000039a01' and ma = 'marketing';
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, so_dien_thoai)
values ('20000000-0000-0000-0000-000000039001', '30000000-0000-0000-0000-000000039a01', '00000000-0000-0000-0000-000000039001', 'Tú 39', '2024-01-01', '0977.888.999');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000039001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000039a01', '30000000-0000-0000-0000-000000039a01', (select v from t where k = 'mkt_ct'), 'facebook', '393939', 'Trang 39',
        (select v from t where k = 'mkt'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000039a01', 'v1:token-39');

-- ── Lưu "SĐT của Trang": sai → lỗi; đúng → dạng chuẩn, bỏ trùng ──
select pg_temp.la('00000000-0000-0000-0000-000000039001');
do $$ begin
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000039a01', '{"sdt_trang": ["123"]}');
    raise exception 'LỖI: nhận số sai'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000039a01', '{"sdt_trang": "0909111222"}');
    raise exception 'LỖI: nhận chuỗi thay vì danh sách'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000039a01',
    '{"tim_sdt": true, "sdt_trang": ["0909.111.222", "+84 909 111 222"], "tra_loi_tin_dau": {"bat": true, "noi_dung": "Cảm ơn! Hotline 0933 444 555"}}');
end $$;
reset role;
do $$ begin
  assert (select tu_dong -> 'sdt_trang' from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000039a01') = '["0909111222"]', 'chuẩn hoá, bỏ trùng';
end $$;

-- ── Khách nhắc số của shop / hotline mẫu / số nhân viên → không lấy ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.1', 'Số shop 0909 111 222 phải không?', '[]', now());
  insert into t values ('ht', (r ->> 'hoi_thoai_id')::uuid), ('dt', (select doi_tac_id from public.kh_hoi_thoai where id = (r ->> 'hoi_thoai_id')::uuid));
  perform public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.2', 'Hotline 0933444555 có Zalo không', '[]', now());
  perform public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.3', 'Anh Tú 0977888999 tư vấn em rồi', '[]', now());
end $$;
reset role;
-- nhân viên trả lời có số riêng → khách nhắc lại số đó cũng không lấy
insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc)
values (pg_temp.v('ht'), (select ban_ghi_id from public.kh_hoi_thoai where id = pg_temp.v('ht')), 'ra', 'm.ra1', 'Chị gọi em 0966-000-111 nhé', now());
select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.4', '0966000111 là số của chị à', '[]', now());
end $$;
reset role;
do $$ begin
  assert (select sdt from public.doi_tac where id = pg_temp.v('dt')) is null, 'chưa lấy số nào của phía Trang';
end $$;

-- ── Tin có cả số shop lẫn số khách → lấy số khách (dạng chuẩn); số sau không đè ──
select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.5', 'Shop 0909111222 gọi lại em số +84 912 345 678 nhé', '[]', now());
  perform public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.6', 'À số khác 0911111111', '[]', now());
end $$;
reset role;
do $$ begin
  assert (select sdt from public.doi_tac where id = pg_temp.v('dt')) = '0912345678', 'số khách, dạng chuẩn, không bị đè';
end $$;

-- ── Đã có số → không quét nữa (đếm số lần gọi sdt_khach trong giao dịch) ──
set track_functions = 'all';
create temp table dem (n bigint);
grant all on dem to service_role;
insert into dem select coalesce(pg_stat_get_xact_function_calls('public.sdt_khach'::regproc), 0);
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '393939', 'psid-a', 'Khách A', 'vao', 'm.8', 'Số mới 0922 333 444', '[]', now()); end $$;
reset role;
do $$ begin
  assert coalesce(pg_stat_get_xact_function_calls('public.sdt_khach'::regproc), 0) = (select n from dem), 'khách đã có số: không gọi sdt_khach';
  assert (select sdt from public.doi_tac where id = pg_temp.v('dt')) = '0912345678', 'số cũ giữ nguyên';
end $$;
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '393939', 'psid-d', 'Khách D', 'vao', 'm.d1', 'Em 0944 555 666', '[]', now()); end $$;
reset role;
do $$ begin
  assert coalesce(pg_stat_get_xact_function_calls('public.sdt_khach'::regproc), 0) = (select n from dem) + 1, 'khách chưa có số: có quét (đếm hoạt động)';
end $$;

-- ── Mẫu trả lời có hotline nhưng chưa gửi (tắt trả lời tự động) → vẫn bỏ số trong mẫu ──
update public.ket_noi_kenh set tu_dong = '{"tim_sdt": true, "tra_loi_tin_dau": {"bat": false, "noi_dung": "Hotline 0933 444 555"}}'
where id = '70000000-0000-0000-0000-000000039a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '393939', 'psid-c', 'Khách C', 'vao', 'm.c1', 'Gọi 0933444555 được không', '[]', now());
  assert not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = (r ->> 'hoi_thoai_id')::uuid and chieu = 'ra'), 'không có tin ra';
  assert (select d.sdt from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id where h.id = (r ->> 'hoi_thoai_id')::uuid) is null,
    'số trong mẫu trả lời bị bỏ';
end $$;
reset role;

-- ── Tắt tìm SĐT → không lấy ──
update public.ket_noi_kenh set tu_dong = '{"tim_sdt": false}' where id = '70000000-0000-0000-0000-000000039a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '393939', 'psid-b', 'Khách B', 'vao', 'm.7', 'Số em 0988 777 666', '[]', now());
  assert (select d.sdt from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id where h.id = (r ->> 'hoi_thoai_id')::uuid) is null, 'tắt thì không lấy';
end $$;
reset role;

-- người dùng không gọi thẳng sdt_khach
select pg_temp.la('00000000-0000-0000-0000-000000039001');
do $$ begin
  begin perform public.sdt_khach(null::public.ket_noi_kenh, null, 'x'); raise exception 'LỖI: người dùng gọi sdt_khach';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
