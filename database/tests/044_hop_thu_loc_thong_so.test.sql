-- Kiểm 044: hộp thư lọc theo Trang / công ty nhận lead / trạng thái lead; thông số tổng + theo Trang + theo công ty;
-- người ngoài không thấy số liệu. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000440' || x)::uuid, 'u44' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000044a01', 'h-044', 'H44'), ('30000000-0000-0000-0000-000000044a02', 'h-044b', 'H44b');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000044a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000044a01' and ma = 'marketing';
insert into t select 'mkt_ct_b', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000044a02' and loai = 'chung';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000044c01', '30000000-0000-0000-0000-000000044a01', 'ct44a', 'Metalla 44'),
  ('10000000-0000-0000-0000-000000044c02', '30000000-0000-0000-0000-000000044a01', 'ct44b', 'Aaa 44');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k, unnest(array['10000000-0000-0000-0000-000000044c01', '10000000-0000-0000-0000-000000044c02']::uuid[]) c
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000044a01' and k.ma = 'kinh_doanh' on conflict do nothing;
-- QT = quản lý Marketing H44 · QB = quản lý Marketing H44b
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000044001', '30000000-0000-0000-0000-000000044a01', '00000000-0000-0000-0000-000000044001', '44-01', '2024-01-01'),
  ('20000000-0000-0000-0000-000000044002', '30000000-0000-0000-0000-000000044a02', '00000000-0000-0000-0000-000000044002', '44-02', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000044001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000044002', (select v from t where k = 'mkt_ct_b'), 'quan_tri', '2024-01-01');
-- QT là quản trị HST: thấy cả hội thoại đã chuyển sang công ty (Marketing thường không thấy — 037)
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000044a01', '20000000-0000-0000-0000-000000044001');
-- P1 → Metalla (tạo lead ngay) · P2 → Aaa (chờ đủ tên + SĐT)
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id, tu_dong) values
  ('70000000-0000-0000-0000-000000044a01', '30000000-0000-0000-0000-000000044a01', (select v from t where k = 'mkt_ct'), 'facebook', '444401', 'Trang P1',
   (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000044c01', '{"tim_sdt": true}'),
  ('70000000-0000-0000-0000-000000044a02', '30000000-0000-0000-0000-000000044a01', (select v from t where k = 'mkt_ct'), 'facebook', '444402', 'Trang P2',
   (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000044c02', '{"tao_the": "du_ten_sdt"}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000044a01', 'v1:a'), ('70000000-0000-0000-0000-000000044a02', 'v1:b');

select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '444401', 'psid-a', 'Khách A', 'vao', 'm.a', 'Số em 0912 345 678', '[]', now());   -- có lead → Metalla
  perform public.ghi_tin_khach('facebook', '444402', 'psid-b', 'Khách B', 'vao', 'm.b', 'Báo giá', '[]', now());              -- chờ SĐT (Aaa)
  perform public.ghi_tin_khach('facebook', '444402', 'psid-c', null, 'vao', 'm.c', 'Hi', '[]', now());                        -- chờ tên + SĐT (Aaa)
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000044001');
do $$ declare r jsonb; ten text[]; begin
  r := public.hop_thu(pg_temp.v('mkt_ct'));
  assert jsonb_array_length(r) = 3, 'không lọc: 3';
  assert (select x -> 'cong_ty' ->> 'ten' from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách A') = 'Metalla 44', 'công ty của thẻ đã chuyển';
  assert (select x -> 'the' ->> 'module_ma' = 'crm' and x -> 'khach' ->> 'sdt' = '0912345678' from jsonb_array_elements(r) x
          where x -> 'khach' ->> 'ten' = 'Khách A'), 'thẻ CRM (để mở) + SĐT khách';
  assert (select x -> 'the' -> 'id' = 'null'::jsonb from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách B'), 'chưa có thẻ';
  assert (select x -> 'cong_ty' ->> 'ten' from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách B') = 'Aaa 44', 'chưa có thẻ: công ty sở hữu Trang';
  r := public.hop_thu(pg_temp.v('mkt_ct'), p_ket_noi => '70000000-0000-0000-0000-000000044a02');
  assert jsonb_array_length(r) = 2, 'lọc Trang P2';
  r := public.hop_thu(pg_temp.v('mkt_ct'), p_cong_ty_nhan => '10000000-0000-0000-0000-000000044c01');
  assert jsonb_array_length(r) = 1 and r -> 0 -> 'khach' ->> 'ten' = 'Khách A', 'lọc công ty Metalla';
  r := public.hop_thu(pg_temp.v('mkt_ct'), p_tim => '0912 345 678');
  assert jsonb_array_length(r) = 1 and r -> 0 -> 'khach' ->> 'ten' = 'Khách A', 'tìm theo SĐT';
  r := public.hop_thu(pg_temp.v('mkt_ct'), p_lead => 'chua');
  assert jsonb_array_length(r) = 2, 'chưa có lead';
  r := public.hop_thu(pg_temp.v('mkt_ct'), p_lead => 'co');
  assert jsonb_array_length(r) = 1, 'đã có lead';

  r := public.hop_thu_thong_so(pg_temp.v('mkt_ct'), 'facebook');
  assert (r ->> 'tong')::int = 3 and (r ->> 'co_lead')::int = 1 and (r ->> 'chua_lead')::int = 2, 'tổng / lead';
  assert (r ->> 'co_sdt')::int = 1 and (r ->> 'co_ten')::int = 2 and (r ->> 'chua_doc')::int = 3 and (r ->> 'hom_nay')::int = 3, 'tên / SĐT / chưa đọc / hôm nay';
  assert jsonb_array_length(r -> 'theo_trang') = 2 and jsonb_array_length(r -> 'theo_cong_ty') = 2, 'bảng theo Trang / công ty';
  assert (select (x ->> 'chua_lead')::int from jsonb_array_elements(r -> 'theo_trang') x where x ->> 'ten' = 'Trang P2') = 2, 'P2 chờ 2';
  r := public.hop_thu_thong_so(pg_temp.v('mkt_ct'), 'facebook', null, '10000000-0000-0000-0000-000000044c02');
  assert (r ->> 'tong')::int = 2 and jsonb_array_length(r -> 'theo_cong_ty') = 2, 'tổng theo lọc, bảng vẫn đủ để chọn';
  begin perform public.hop_thu_loc(pg_temp.v('mkt_ct'), null, null, null); raise exception 'LỖI: gọi thẳng hàm lọc'; exception when insufficient_privilege then null; end;
end $$;

-- ── Quản lý HST khác: không thấy số liệu ──
select pg_temp.la('00000000-0000-0000-0000-000000044002');
do $$ declare r jsonb; begin
  r := public.hop_thu_thong_so(pg_temp.v('mkt_ct'));
  assert (r ->> 'tong')::int = 0 and jsonb_array_length(r -> 'theo_trang') = 0, 'không thấy gì';
end $$;
reset role;
rollback;
