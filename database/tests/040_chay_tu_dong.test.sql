-- Kiểm 040: công tắc "Chạy tự động" từng Trang — tắt thì bỏ mọi mục tự động, cài đặt giữ nguyên; lưu mục không bật lại;
-- bật / tắt nhiều Trang một lần; thiếu quyền một Trang thì không đổi Trang nào. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000400' || x)::uuid, 'u40' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000040a01', 'h-040', 'H40'), ('30000000-0000-0000-0000-000000040a02', 'h-040b', 'H40b');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000040a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000040a01' and ma = 'marketing';
insert into t select 'mkt_ct_b', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000040a02' and loai = 'chung';
insert into t select 'mkt_b', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000040a02' and ma = 'marketing';
-- QT = quản lý Marketing chung (quản lý kết nối) · N1 = nhân viên
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000400' || x)::uuid, '30000000-0000-0000-0000-000000040a01', ('00000000-0000-0000-0000-0000000400' || x)::uuid, '40-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000040001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000040002', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, tu_dong) values
  ('70000000-0000-0000-0000-000000040a01', '30000000-0000-0000-0000-000000040a01', (select v from t where k = 'mkt_ct'), 'facebook', '404001', 'Trang 40A',
   (select v from t where k = 'mkt'),
   '{"tra_loi_tin_dau": {"bat": true, "noi_dung": "Chào bạn"}, "giao_nguoi": {"bat": true, "vai_tro": "nhan_vien"}, "tim_sdt": true, "bao_lead_moi": true}'),
  ('70000000-0000-0000-0000-000000040a02', '30000000-0000-0000-0000-000000040a01', (select v from t where k = 'mkt_ct'), 'facebook', '404002', 'Trang 40B',
   (select v from t where k = 'mkt'), '{"tim_sdt": true}'),
  ('70000000-0000-0000-0000-000000040a03', '30000000-0000-0000-0000-000000040a02', (select v from t where k = 'mkt_ct_b'), 'facebook', '404003', 'Trang HST khác',
   (select v from t where k = 'mkt_b'), '{}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000040a01', 'v1:a'), ('70000000-0000-0000-0000-000000040a02', 'v1:b'), ('70000000-0000-0000-0000-000000040a03', 'v1:c');

-- ── Quyền: N1 không tắt được; lẫn Trang HST khác → không đổi Trang nào; tham số sai ──
select pg_temp.la('00000000-0000-0000-0000-000000040002');
do $$ begin
  begin perform public.dat_chay_tu_dong(array['70000000-0000-0000-0000-000000040a01']::uuid[], false); raise exception 'LỖI: N1 tắt được';
    exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000040001');
do $$ begin
  begin perform public.dat_chay_tu_dong(array['70000000-0000-0000-0000-000000040a01', '70000000-0000-0000-0000-000000040a03']::uuid[], false);
    raise exception 'LỖI: tắt được Trang HST khác'; exception when insufficient_privilege then null; end;
  begin perform public.dat_chay_tu_dong('{}', false); raise exception 'LỖI: danh sách rỗng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_chay_tu_dong(array['70000000-0000-0000-0000-000000040a01']::uuid[], null); raise exception 'LỖI: null';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.ket_noi_kenh where id::text like '70000000-0000-0000-0000-000000040a0%' and tu_dong ? 'chay'), 'lỗi thì không Trang nào đổi';
end $$;

-- ── Tắt cả hai Trang một lần ──
select pg_temp.la('00000000-0000-0000-0000-000000040001');
do $$ begin
  assert public.dat_chay_tu_dong(array['70000000-0000-0000-0000-000000040a01', '70000000-0000-0000-0000-000000040a02']::uuid[], false) = 2, 'đổi 2 Trang';
  -- lưu lại các mục (màn Tự động không gửi "chay") → vẫn tắt
  perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000040a01',
    '{"tra_loi_tin_dau": {"bat": true, "noi_dung": "Chào bạn"}, "giao_nguoi": {"bat": true, "vai_tro": "nhan_vien"}, "tim_sdt": true, "bao_lead_moi": true}');
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000040a01', '{"chay": "co"}'); raise exception 'LỖI: chay không phải bật/tắt';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;
do $$ begin
  assert (select (tu_dong ->> 'chay')::boolean = false and (tu_dong -> 'tra_loi_tin_dau' ->> 'bat')::boolean
          from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000040a01'), 'tắt, cài đặt mục giữ nguyên, lưu mục không bật lại';
end $$;

-- ── Đang tắt: khách mới → không trả lời tự động, không giao người, không lấy SĐT, không báo lead; tin vẫn ghi ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '404001', 'psid-a', 'Khách A', 'vao', 'm.1', 'Số em 0912 345 678', '[]', now());
  insert into t values ('the_a', (r ->> 'ban_ghi_id')::uuid), ('ht_a', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_a')) = 1, 'chỉ tin của khách, không có tin trả lời tự động';
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('the_a')) is null, 'không tự giao';
  assert (select d.sdt from public.ban_ghi b join public.doi_tac d on d.id = b.doi_tac_id where b.id = pg_temp.v('the_a')) is null, 'không lấy SĐT';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('the_a')), 'không báo lead';
end $$;

-- ── Bật lại Trang A → chạy như cũ ──
select pg_temp.la('00000000-0000-0000-0000-000000040001');
do $$ begin perform public.dat_chay_tu_dong(array['70000000-0000-0000-0000-000000040a01']::uuid[], true); end $$;
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '404001', 'psid-b', 'Khách B', 'vao', 'm.2', 'Số em 0987 654 321', '[]', now());
  insert into t values ('the_b', (r ->> 'ban_ghi_id')::uuid), ('ht_b', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_b') and chieu = 'ra') = 1, 'có trả lời tự động';
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('the_b')) = '20000000-0000-0000-0000-000000040002', 'tự giao N1';
  assert (select d.sdt from public.ban_ghi b join public.doi_tac d on d.id = b.doi_tac_id where b.id = pg_temp.v('the_b')) = '0987654321', 'lấy SĐT';
  assert (select (tu_dong ->> 'chay')::boolean from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000040a02') = false, 'Trang B vẫn tắt';
end $$;
rollback;
