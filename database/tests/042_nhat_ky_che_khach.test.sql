-- Kiểm 042: SĐT lưu dạng che; khách không xem được (ở đây: khách đã xoá) → ẩn tên khách + kết quả lấy SĐT / tên;
-- lọc kênh trong DB; quản lý đơn vị khác không đọc được; Trang tắt thì không quét lại tin cũ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

do $$ begin
  assert public.che_sdt('0912345678 (quét lại tin cũ)') = '091****678 (quét lại tin cũ)', 'che số';
  assert public.che_sdt('Chưa bật') = 'Chưa bật', 'không có số: giữ nguyên';
end $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000420' || x)::uuid, 'u42' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000042a01', 'h-042', 'H42'), ('30000000-0000-0000-0000-000000042a02', 'h-042b', 'H42b');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000042a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000042a01' and ma = 'marketing';
insert into t select 'mkt_ct_b', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000042a02' and loai = 'chung';
-- QT = quản lý Marketing H42 · QB = quản lý Marketing H42b
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000042001', '30000000-0000-0000-0000-000000042a01', '00000000-0000-0000-0000-000000042001', '42-01', '2024-01-01'),
  ('20000000-0000-0000-0000-000000042002', '30000000-0000-0000-0000-000000042a02', '00000000-0000-0000-0000-000000042002', '42-02', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000042001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000042002', (select v from t where k = 'mkt_ct_b'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, tu_dong) values
  ('70000000-0000-0000-0000-000000042a01', '30000000-0000-0000-0000-000000042a01', (select v from t where k = 'mkt_ct'), 'facebook', '424201', 'Trang 42',
   (select v from t where k = 'mkt'), '{"tim_sdt": true}'),
  ('70000000-0000-0000-0000-000000042a02', '30000000-0000-0000-0000-000000042a01', (select v from t where k = 'mkt_ct'), 'zalo', '424202', 'OA 42',
   (select v from t where k = 'mkt'), '{"tim_sdt": true}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000042a01', 'v1:a'), ('70000000-0000-0000-0000-000000042a02', 'v1:b');

select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '424201', 'psid-a', 'Khách A', 'vao', 'm.1', 'Số em 0912 345 678', '[]', now());
  perform public.ghi_tin_khach('zalo', '424202', 'uz-1', 'Khách Zalo', 'vao', 'z.1', 'Gọi 0987 654 321', '[]', now());
end $$;
reset role;
do $$ begin
  assert (select chi_tiet from public.tu_dong_nhat_ky where ket_noi_id = '70000000-0000-0000-0000-000000042a01' and viec = 'tim_sdt') = '091****678',
    'lưu dạng che, không lưu số đầy đủ';
  assert not exists (select 1 from public.tu_dong_nhat_ky where chi_tiet ~ '0[0-9]{9}'), 'không dòng nào có số đầy đủ';
end $$;

-- ── Lọc kênh trong DB; xem được khách → thấy tên + kết quả ──
select pg_temp.la('00000000-0000-0000-0000-000000042001');
do $$ declare r jsonb; begin
  r := public.nhat_ky_tu_dong(pg_temp.v('mkt_ct'), null, 'zalo');
  assert jsonb_array_length(r) >= 1 and not exists (select 1 from jsonb_array_elements(r) x where x ->> 'kenh' <> 'zalo'), 'chỉ Zalo';
  r := public.nhat_ky_tu_dong(pg_temp.v('mkt_ct'), null, 'facebook');
  assert r -> 0 ->> 'khach' = 'Khách A' and r -> 0 ->> 'chi_tiet' = '091****678', 'xem được: thấy tên + số đã che';
end $$;
reset role;

-- ── Khách không còn (đã xoá / không xem được) → ẩn tên khách + kết quả lấy SĐT ──
insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 587: dựng dữ liệu thử (rollback) cần sửa nhật ký
update public.tu_dong_nhat_ky set doi_tac_id = null where ket_noi_id = '70000000-0000-0000-0000-000000042a01';
delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
select pg_temp.la('00000000-0000-0000-0000-000000042001');
do $$ declare r jsonb; begin
  r := public.nhat_ky_tu_dong(pg_temp.v('mkt_ct'), '70000000-0000-0000-0000-000000042a01');
  assert r -> 0 ->> 'viec' = 'tim_sdt' and r -> 0 -> 'khach' = 'null'::jsonb and r -> 0 -> 'chi_tiet' = 'null'::jsonb, 'ẩn tên + số';
end $$;

-- ── Quản lý Marketing HST khác: không đọc được ──
select pg_temp.la('00000000-0000-0000-0000-000000042002');
do $$ begin
  begin perform public.nhat_ky_tu_dong(pg_temp.v('mkt_ct')); raise exception 'LỖI: đọc nhật ký đơn vị khác'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Trang tắt chạy tự động → bật Tìm SĐT không quét lại ──
update public.ket_noi_kenh set tu_dong = '{"chay": false}' where id = '70000000-0000-0000-0000-000000042a01';
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '424201', 'psid-b', 'Khách B', 'vao', 'm.2', 'Số 0933 222 111', '[]', now()); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000042001');
do $$ begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000042a01', '{"tim_sdt": true}'); end $$;
reset role;
do $$ begin
  assert (select d.sdt from public.doi_tac_kenh dk join public.doi_tac d on d.id = dk.doi_tac_id where dk.ma = 'psid-b') is null, 'Trang tắt: không quét lại';
end $$;
rollback;
