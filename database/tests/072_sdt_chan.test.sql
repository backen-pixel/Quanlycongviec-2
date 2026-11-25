-- Kiểm 072: số chặn — chỉ quản trị HST thêm / xem / bỏ; khớp 9 số cuối; khách nhắn có SĐT bị chặn thì không tạo lead
-- (cả chế độ tạo ngay lẫn "đủ tên + SĐT"), tin vẫn ghi, nhật ký ghi một lần; bỏ chặn thì tạo lại được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- QH = quản trị HST · NV = nhân viên Marketing chung
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000720' || x)::uuid, 'u72' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000072a01', 'h-072', 'H72'), ('30000000-0000-0000-0000-000000072b01', 'h-072b', 'H72B');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000072a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000072a01' and ma = 'marketing';
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000720' || x)::uuid, '30000000-0000-0000-0000-000000072a01', ('00000000-0000-0000-0000-0000000720' || x)::uuid, '72-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000072a01', '20000000-0000-0000-0000-000000072001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000072002', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000072a01', '30000000-0000-0000-0000-000000072a01', (select v from t where k = 'mkt_ct'), 'facebook', '727272', 'Trang 72',
        (select v from t where k = 'mkt'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000072a01', 'v1:t');
-- khách B đã có SĐT (nhân viên nhập trước đó) và định danh trên Trang
insert into t values ('kh_b', gen_random_uuid());
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, nguon)
values ((select v from t where k = 'kh_b'), '30000000-0000-0000-0000-000000072a01', (select v from t where k = 'mkt_ct'), 'Khách B', '0903123456', 'facebook');
insert into public.doi_tac_kenh (doi_tac_id, kenh, tai_khoan, ma, ten_hien_thi) values ((select v from t where k = 'kh_b'), 'facebook', '727272', 'psid-b', 'Khách B');

-- ── Thêm / xem / bỏ: chỉ quản trị HST ──
select pg_temp.la('00000000-0000-0000-0000-000000072002');
do $$ begin
  begin perform public.chan_sdt('30000000-0000-0000-0000-000000072a01', '0903123456', null); raise exception 'LỖI: nhân viên chặn số';
    exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000072001');
do $$ declare v uuid; begin
  v := public.chan_sdt('30000000-0000-0000-0000-000000072a01', '0903 123 456', 'Đối thủ hỏi giá');
  insert into t values ('chan', v);
  assert public.chan_sdt('30000000-0000-0000-0000-000000072a01', '+84903123456', null) = v, 'cùng 9 số cuối → cùng dòng';
  assert (select ghi_chu from public.sdt_chan where id = v) = 'Đối thủ hỏi giá', 'không có ghi chú mới thì giữ cũ';
  begin perform public.chan_sdt('30000000-0000-0000-0000-000000072a01', 'abc', null); raise exception 'LỖI: nhận số rác';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.chan_sdt('30000000-0000-0000-0000-000000072b01', '0903123456', null); raise exception 'LỖI: chặn ở HST khác';
    exception when insufficient_privilege then null; end;
  assert (select count(*) from public.sdt_chan) = 1, 'QH thấy danh sách';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000072002');
do $$ begin
  assert (select count(*) from public.sdt_chan) = 0, 'nhân viên không đọc được số chặn';
  begin perform public.bo_chan_sdt(pg_temp.v('chan')); raise exception 'LỖI: nhân viên bỏ chặn';
    exception when insufficient_privilege then null; end;
  begin insert into public.sdt_chan (he_sinh_thai_id, so9, sdt) values ('30000000-0000-0000-0000-000000072a01', '111222333', '0111222333');
    raise exception 'LỖI: ghi thẳng bảng'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Tạo ngay (mặc định): khách B (số bị chặn) nhắn → không thẻ, tin vẫn ghi, nhật ký một lần; khách A (không số) → có thẻ ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '727272', 'psid-b', 'Khách B', 'vao', 'b.1', 'Báo giá giúp', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb and not (r ->> 'the_moi')::boolean and (r ->> 'tin_moi')::boolean, 'số chặn: không thẻ, có tin';
  insert into t values ('ht_b', (r ->> 'hoi_thoai_id')::uuid);
  r := public.ghi_tin_khach('facebook', '727272', 'psid-b', 'Khách B', 'vao', 'b.2', 'Alo', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb, 'tin sau vẫn không thẻ';
  r := public.ghi_tin_khach('facebook', '727272', 'psid-a', 'Khách A', 'vao', 'a.1', 'Chào shop', '[]', now());
  assert (r ->> 'the_moi')::boolean, 'khách không bị chặn: có thẻ';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_b') and ban_ghi_id is null) = 2, 'tin ghi, chưa thẻ';
  assert not exists (select 1 from public.ban_ghi where doi_tac_id = pg_temp.v('kh_b')), 'không thẻ cho khách bị chặn';
  assert (select count(*) from public.tu_dong_nhat_ky where hoi_thoai_id = pg_temp.v('ht_b') and viec = 'tao_lead' and chi_tiet = 'SĐT bị chặn') = 1,
    'nhật ký ghi một lần';
end $$;

-- ── Chỉ tạo khi đủ tên + SĐT: khách C gửi số bị chặn trong tin → lấy số, không tạo thẻ ──
update public.ket_noi_kenh set tu_dong = '{"tao_the": "du_ten_sdt"}' where id = '70000000-0000-0000-0000-000000072a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '727272', 'psid-c', 'Chị C', 'vao', 'c.1', 'Số em 84 903 123 456 nhé', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb, 'đủ tên + SĐT nhưng số bị chặn: không thẻ';
  insert into t values ('ht_c', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select d.sdt is not null from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id where h.id = pg_temp.v('ht_c')), 'vẫn lấy số vào hồ sơ khách';
  assert (select chi_tiet from public.tu_dong_nhat_ky where hoi_thoai_id = pg_temp.v('ht_c') and viec = 'tao_lead' order by id desc limit 1) = 'SĐT bị chặn';
end $$;

-- ── Bỏ chặn → tin sau của khách B tạo thẻ, gắn cả tin cũ ──
update public.ket_noi_kenh set tu_dong = '{}' where id = '70000000-0000-0000-0000-000000072a01';
select pg_temp.la('00000000-0000-0000-0000-000000072001');
select public.bo_chan_sdt(pg_temp.v('chan'));
reset role;
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '727272', 'psid-b', 'Khách B', 'vao', 'b.3', 'Còn hàng không', '[]', now());
  assert (r ->> 'the_moi')::boolean, 'bỏ chặn: có thẻ';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_b') and ban_ghi_id is not null) = 3, 'tin cũ gắn vào thẻ mới';
  assert not exists (select 1 from public.sdt_chan where he_sinh_thai_id = '30000000-0000-0000-0000-000000072a01'), 'đã bỏ chặn';
end $$;
rollback;
