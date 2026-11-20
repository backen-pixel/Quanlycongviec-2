-- Kiểm 358: hop_thu / hop_thu_chi_tiet trả khach.trung_voi_doi_tac_id + khach.an_danh_luc; khoá cũ giữ nguyên; người ngoài vẫn không thấy. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000580' || x)::uuid, 'u44' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000058a01', 'h-358', 'H58'), ('30000000-0000-0000-0000-000000058a02', 'h-358b', 'H58b');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000058a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000058a01' and ma = 'marketing';
insert into t select 'mkt_ct_b', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000058a02' and loai = 'chung';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000058c01', '30000000-0000-0000-0000-000000058a01', 'ct58a', 'Metalla 44'),
  ('10000000-0000-0000-0000-000000058c02', '30000000-0000-0000-0000-000000058a01', 'ct58b', 'Aaa 44');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k, unnest(array['10000000-0000-0000-0000-000000058c01', '10000000-0000-0000-0000-000000058c02']::uuid[]) c
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000058a01' and k.ma = 'kinh_doanh' on conflict do nothing;
-- QT = quản lý Marketing H58 · QB = quản lý Marketing H58b
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000058001', '30000000-0000-0000-0000-000000058a01', '00000000-0000-0000-0000-000000058001', '44-01', '2024-01-01'),
  ('20000000-0000-0000-0000-000000058002', '30000000-0000-0000-0000-000000058a02', '00000000-0000-0000-0000-000000058002', '44-02', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000058001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000058002', (select v from t where k = 'mkt_ct_b'), 'quan_tri', '2024-01-01');
-- QT là quản trị HST: thấy cả hội thoại đã chuyển sang công ty (Marketing thường không thấy — 037)
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000058a01', '20000000-0000-0000-0000-000000058001');
-- P1 → Metalla (tạo lead ngay) · P2 → Aaa (chờ đủ tên + SĐT)
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id, tu_dong) values
  ('70000000-0000-0000-0000-000000058a01', '30000000-0000-0000-0000-000000058a01', (select v from t where k = 'mkt_ct'), 'facebook', '444401', 'Trang P1',
   (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000058c01', '{"tim_sdt": true}'),
  ('70000000-0000-0000-0000-000000058a02', '30000000-0000-0000-0000-000000058a01', (select v from t where k = 'mkt_ct'), 'facebook', '444402', 'Trang P2',
   (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000058c02', '{"tao_the": "du_ten_sdt"}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000058a01', 'v1:a'), ('70000000-0000-0000-0000-000000058a02', 'v1:b');

select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '444401', 'psid-a', 'Khách A', 'vao', 'm.a', 'Số em 0912 345 678', '[]', now());   -- có lead → Metalla
  perform public.ghi_tin_khach('facebook', '444402', 'psid-b', 'Khách B', 'vao', 'm.b', 'Báo giá', '[]', now());              -- chờ SĐT (Aaa)
  perform public.ghi_tin_khach('facebook', '444402', 'psid-c', null, 'vao', 'm.c', 'Hi', '[]', now());                        -- chờ tên + SĐT (Aaa)
end $$;
reset role;


reset role;
-- Khách B: trùng SĐT với khách A (cờ chỉ là uuid) · Khách A: đã ẩn danh
update public.doi_tac set trung_voi_doi_tac_id = (select id from public.doi_tac where ten = 'Khách A' and cong_ty_id = pg_temp.v('mkt_ct')) where ten = 'Khách B' and cong_ty_id = pg_temp.v('mkt_ct');
update public.doi_tac set an_danh_luc = now() where ten = 'Khách A' and cong_ty_id = pg_temp.v('mkt_ct');

select pg_temp.la('00000000-0000-0000-0000-000000058001');
do $$ declare r jsonb; a jsonb; b jsonb; v_a uuid; v_hb uuid; ct jsonb; begin
  select id into v_a from public.doi_tac where ten = 'Khách A' and cong_ty_id = pg_temp.v('mkt_ct');
  r := public.hop_thu(pg_temp.v('mkt_ct'));
  a := (select x -> 'khach' from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách A');
  b := (select x -> 'khach' from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách B');
  assert a ? 'trung_voi_doi_tac_id' and a ? 'an_danh_luc' and b ? 'trung_voi_doi_tac_id' and b ? 'an_danh_luc', 'đủ 2 khoá ở mọi khách';
  assert a -> 'an_danh_luc' <> 'null'::jsonb and a -> 'trung_voi_doi_tac_id' = 'null'::jsonb, 'A: đã ẩn danh, không trùng';
  assert b -> 'an_danh_luc' = 'null'::jsonb and (b ->> 'trung_voi_doi_tac_id')::uuid = v_a, 'B: trùng với A, chưa ẩn danh';
  assert (select count(*) from jsonb_object_keys(b)) = 5, 'khach chỉ có id, ten, sdt + 2 khoá mới (không lộ gì thêm)';
  assert jsonb_array_length(r) = 3 and r -> 0 ? 'chua_doc' and r -> 0 ? 'het_han_tra_loi' and r -> 0 ? 'tin_cuoi' and r -> 0 ? 'the', 'khoá cũ còn nguyên';
  v_hb := (select (x ->> 'id')::uuid from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách B');
  ct := public.hop_thu_chi_tiet(v_hb);
  assert (ct -> 'khach' ->> 'trung_voi_doi_tac_id')::uuid = v_a and ct -> 'khach' -> 'an_danh_luc' = 'null'::jsonb, 'chi tiết: cờ trùng';
  assert ct ? 'tin' and ct ? 'duoc_tra_loi' and ct ? 'ly_do_khoa' and ct ? 'het_han_tra_loi', 'chi tiết: khoá cũ còn nguyên';
  v_hb := (select (x ->> 'id')::uuid from jsonb_array_elements(r) x where x -> 'khach' ->> 'ten' = 'Khách A');
  assert (public.hop_thu_chi_tiet(v_hb) -> 'khach' ->> 'an_danh_luc') is not null, 'chi tiết: đã ẩn danh';
end $$;
reset role;

-- Quản lý HST khác: vẫn không thấy gì, không đọc được chi tiết
select pg_temp.la('00000000-0000-0000-0000-000000058002');
do $$ begin
  assert jsonb_array_length(public.hop_thu(pg_temp.v('mkt_ct'))) = 0, 'người ngoài: danh sách rỗng';
end $$;
reset role;
do $$ declare v uuid; begin
  select h.id into v from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id where d.ten = 'Khách A' limit 1;
  perform pg_temp.la('00000000-0000-0000-0000-000000058002');
  begin perform public.hop_thu_chi_tiet(v); raise exception 'LỖI: người ngoài đọc được chi tiết'; exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
