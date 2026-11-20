-- Kiểm 041: nhật ký chạy tự động — chuyển lead (xong / lỗi), tìm SĐT (chưa bật → bỏ qua có lý do; bật → quét lại tin cũ),
-- lấy tên (lỗi kèm lý do / xong), Trang tắt, tự giao; chỉ người quản lý kết nối đọc được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000410' || x)::uuid, 'u41' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000041a01', 'h-041', 'H41'), ('30000000-0000-0000-0000-000000041a02', 'h-041b', 'H41b');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000041a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000041a01' and ma = 'marketing';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000041c01', '30000000-0000-0000-0000-000000041a01', 'ct41', 'Metalla 41'),
  ('10000000-0000-0000-0000-000000041c02', '30000000-0000-0000-0000-000000041a02', 'ct41b', 'HST khác 41');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000041c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000041a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000410' || x)::uuid, '30000000-0000-0000-0000-000000041a01', ('00000000-0000-0000-0000-0000000410' || x)::uuid, '41-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000041001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000041002', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id, tu_dong)
values ('70000000-0000-0000-0000-000000041a01', '30000000-0000-0000-0000-000000041a01', (select v from t where k = 'mkt_ct'), 'facebook', '414141', 'Trang 41',
        (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000041c01', '{}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000041a01', 'v1:t');

create function pg_temp.nk(p_viec text) returns public.tu_dong_nhat_ky language sql as $$
  select * from public.tu_dong_nhat_ky where ket_noi_id = '70000000-0000-0000-0000-000000041a01' and viec = p_viec order by id desc limit 1 $$;

-- ── Khách A: tự chuyển (xong); tin có số nhưng chưa bật Tìm SĐT → bỏ qua có lý do ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '414141', 'psid-a', null, 'vao', 'm.1', 'Báo giá, số em 0912 345 678', '[]', now());
  insert into t values ('crm_a', (r ->> 'ban_ghi_id')::uuid), ('ht_a', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select ket_qua = 'xong' and chi_tiet = 'Chuyển sang Metalla 41' from pg_temp.nk('chuyen_lead')), 'nhật ký chuyển lead';
  assert (select ket_qua = 'bo_qua' and chi_tiet like 'Chưa bật%' from pg_temp.nk('tim_sdt')), 'tìm SĐT: chưa bật';
end $$;

-- ── Bật Tìm SĐT → quét lại tin cũ: điền số cả hồ sơ Marketing lẫn bản CRM ──
select pg_temp.la('00000000-0000-0000-0000-000000041001');
do $$ begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000041a01', '{"tim_sdt": true}'); end $$;
reset role;
do $$ begin
  assert (select d.sdt from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id where h.id = pg_temp.v('ht_a')) = '0912345678', 'hồ sơ Marketing';
  assert (select d.sdt from public.ban_ghi b join public.doi_tac d on d.id = b.doi_tac_id where b.id = pg_temp.v('crm_a')) = '0912345678', 'bản CRM';
  assert (select ket_qua = 'xong' and chi_tiet like '091****678%quét lại%' from pg_temp.nk('tim_sdt')), 'nhật ký quét lại';
end $$;

-- ── Lấy tên: lỗi kèm lý do kênh báo; được thì ghi tên ──
select pg_temp.may();
do $$ begin perform public.dat_ten_khach('facebook', '414141', 'psid-a', null, '(#200) Missing permission'); end $$;
reset role;
do $$ begin assert (select ket_qua = 'loi' and chi_tiet = '(#200) Missing permission' from pg_temp.nk('lay_ten')), 'lỗi lấy tên + lý do'; end $$;
select pg_temp.may();
do $$ begin perform public.dat_ten_khach('facebook', '414141', 'psid-a', 'Nguyễn Lan'); end $$;
reset role;
do $$ begin assert (select ket_qua = 'xong' and chi_tiet = 'Nguyễn Lan' from pg_temp.nk('lay_ten')), 'lấy được tên'; end $$;

-- ── Chuyển lỗi (công ty sở hữu sai HST) → nhật ký lỗi; tự giao người ở Marketing ──
-- 361 (ISO-4): khoá ngoại ghép chặn trạng thái này ở CSDL; bỏ tạm trong giao dịch test để vẫn kiểm nhánh phòng thủ của hàm.
do $$ begin
  if exists (select 1 from pg_constraint where conname = 'ket_noi_kenh_ct_so_huu_cung_hst') then
    begin
      update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000041c02' where id = '70000000-0000-0000-0000-000000041a01';
      raise exception '361: khoá ngoại ghép không chặn công ty sở hữu khác HST';
    exception when foreign_key_violation then null;
    end;
  end if;
end $$;
alter table public.ket_noi_kenh drop constraint if exists ket_noi_kenh_ct_so_huu_cung_hst;
update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000041c02',
  tu_dong = '{"tim_sdt": true, "giao_nguoi": {"bat": true, "vai_tro": "nhan_vien"}}' where id = '70000000-0000-0000-0000-000000041a01';
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '414141', 'psid-b', null, 'vao', 'm.2', 'Shop ơi', '[]', now()); end $$;
reset role;
do $$ begin
  assert (select ket_qua = 'loi' and chi_tiet = 'Công ty nhận không hợp lệ' from pg_temp.nk('chuyen_lead')), 'nhật ký chuyển lỗi';
  assert (select ket_qua = 'xong' and chi_tiet = 'Giao 41-02' from pg_temp.nk('giao_nguoi')), 'nhật ký tự giao';
end $$;

-- ── Trang tắt chạy tự động → khách mới ghi "Trang đang tắt" ──
update public.ket_noi_kenh set cong_ty_so_huu_id = null, tu_dong = tu_dong || '{"chay": false}' where id = '70000000-0000-0000-0000-000000041a01';
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '414141', 'psid-c', null, 'vao', 'm.3', 'Số 0987 654 321', '[]', now()); end $$;
reset role;
do $$ begin
  assert (select ket_qua = 'bo_qua' and chi_tiet = 'Trang đang tắt chạy tự động' from pg_temp.nk('chay')), 'nhật ký Trang tắt';
  assert (select ket_qua = 'bo_qua' and chi_tiet = 'Trang đang tắt chạy tự động' from pg_temp.nk('tim_sdt')), 'tìm SĐT: Trang tắt';
end $$;

-- ── Đọc: QT đọc được (mới → cũ, lọc theo Trang); N1 không; không đọc thẳng bảng ──
select pg_temp.la('00000000-0000-0000-0000-000000041001');
do $$ declare r jsonb; begin
  r := public.nhat_ky_tu_dong(pg_temp.v('mkt_ct'), '70000000-0000-0000-0000-000000041a01', null, 100);
  assert jsonb_array_length(r) >= 8, 'đủ dòng';
  assert (r -> 0 ->> 'viec') in ('chay', 'tim_sdt') and r -> 0 ->> 'trang' = 'Trang 41', 'mới nhất trước, có tên Trang';
  assert (select count(*) from jsonb_array_elements(r) x where x ->> 'khach' = 'Nguyễn Lan') >= 1, 'có tên khách';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000041002');
do $$ begin
  begin perform public.nhat_ky_tu_dong(pg_temp.v('mkt_ct')); raise exception 'LỖI: N1 đọc được'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.tu_dong_nhat_ky; raise exception 'LỖI: đọc thẳng bảng'; exception when insufficient_privilege then null; end;
  begin perform public.quet_lai_sdt('70000000-0000-0000-0000-000000041a01'); raise exception 'LỖI: gọi quét lại'; exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
