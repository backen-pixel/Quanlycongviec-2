-- Kiểm 070: danh sách khách (tìm, lọc, trùng SĐT, phân trang, chỉ khách xem được), chi tiết khách (thẻ, hội thoại, trùng). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · QT = quản lý công ty A · N1, N2 = nhân viên A
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000700' || x)::uuid, 'u70' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000070a01', 'h-070', 'H70');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000070a01', '30000000-0000-0000-0000-000000070a01', 'A70', 'A70');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000700' || x)::uuid, '30000000-0000-0000-0000-000000070a01', ('00000000-0000-0000-0000-0000000700' || x)::uuid, '70-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000070a01', '20000000-0000-0000-0000-000000070001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000070002', '10000000-0000-0000-0000-000000070a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000070003', '10000000-0000-0000-0000-000000070a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000070004', '10000000-0000-0000-0000-000000070a01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000070a01' and ma = 'crm';

do $$ begin
  assert public.sdt9('0903 123 456') = '903123456' and public.sdt9('+84903123456') = '903123456' and public.sdt9('84903123456') = '903123456', 'sdt9 gộp đầu số';
  assert public.sdt9('12345') is null and public.sdt9(null) is null, 'số ngắn / rỗng → null';
end $$;

-- ── N1 tạo 3 khách (2 trùng SĐT khác đầu số) + một thẻ CRM gắn kh1 ──
select pg_temp.la('00000000-0000-0000-0000-000000070003');
do $$ declare v uuid; begin
  insert into t values ('kh1', public.luu_doi_tac('10000000-0000-0000-0000-000000070a01', null, '{"ten": "Anh Nam", "sdt": "0903123456", "email": "nam@x.vn"}'));
  insert into t values ('kh2', public.luu_doi_tac('10000000-0000-0000-0000-000000070a01', null, '{"ten": "Nam Zalo", "sdt": "+84903123456"}'));
  insert into t values ('kh3', public.luu_doi_tac('10000000-0000-0000-0000-000000070a01', null, '{"ten": "Chị Lan"}'));
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000070a01', pg_temp.v('crm'), '{"tieu_de": "Tủ bếp nhà anh Nam"}');
  insert into t values ('t1', v);
  perform public.gan_doi_tac(v, pg_temp.v('kh1'));
end $$;
reset role;
-- hội thoại: của chính kh1, và của kh3 nhưng gắn thẻ của kh1 (như lead tự chuyển công ty, 037)
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000070a01', '30000000-0000-0000-0000-000000070a01', '10000000-0000-0000-0000-000000070a01', 'facebook', '707070', 'Trang 70', (select v from t where k = 'crm'));
insert into public.kh_hoi_thoai (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id, tin_cuoi_luc)
select '30000000-0000-0000-0000-000000070a01', '10000000-0000-0000-0000-000000070a01', '70000000-0000-0000-0000-000000070a01', v, (select v from t where k = 't1'), now()
from t where k in ('kh1', 'kh3');

select pg_temp.la('00000000-0000-0000-0000-000000070003');
do $$ declare r jsonb; begin
  r := public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{}', 0, 50);
  assert (r ->> 'tong')::int = 3 and jsonb_array_length(r -> 'ds') = 3, 'N1 thấy 3 khách mình tạo';
  assert r -> 'cac_nguon' = '["nhap_tay"]', 'các nguồn';
  r := public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{"trung": true}', 0, 50);
  assert (r ->> 'tong')::int = 2 and (select bool_and((x ->> 'so_trung')::int = 1) from jsonb_array_elements(r -> 'ds') x), 'lọc trùng SĐT';
  r := public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '0903', '{}', 0, 50);
  assert (r ->> 'tong')::int = 1 and r -> 'ds' -> 0 ->> 'ten' = 'Anh Nam', 'tìm theo SĐT';
  assert (public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', 'LAN', '{}', 0, 50) ->> 'tong')::int = 1, 'tìm theo tên, không phân biệt hoa';
  assert (public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', 'nam@', '{}', 0, 50) ->> 'tong')::int = 1, 'tìm theo email';
  r := public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{"the": "co"}', 0, 50);
  assert (r ->> 'tong')::int = 1 and (r -> 'ds' -> 0 ->> 'so_the')::int = 1, 'lọc có thẻ';
  assert (public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{"the": "chua"}', 0, 50) ->> 'tong')::int = 2, 'lọc chưa có thẻ';
  assert (public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{"nguon": "zalo"}', 0, 50) ->> 'tong')::int = 0, 'lọc nguồn';
  r := public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{}', 1, 1);
  assert (r ->> 'tong')::int = 3 and jsonb_array_length(r -> 'ds') = 1, 'phân trang';
  r := public.chi_tiet_doi_tac(pg_temp.v('kh1'));
  assert r -> 'khach' ->> 'ten' = 'Anh Nam' and (r ->> 'duoc_sua')::boolean, 'chi tiết + được sửa';
  assert jsonb_array_length(r -> 'the') = 1 and r -> 'the' -> 0 ->> 'module_ma' = 'crm' and (r ->> 'an_the')::int = 0, 'thẻ của khách';
  assert jsonb_array_length(r -> 'hoi_thoai') = 2, 'hội thoại của khách + hội thoại gắn thẻ của khách';
  assert jsonb_array_length(r -> 'trung') = 1 and (r -> 'trung' -> 0 ->> 'id')::uuid = pg_temp.v('kh2'), 'khách trùng SĐT';
end $$;

-- ── N2 không thấy gì; QT chỉ thấy khách qua thẻ; QH thấy hết ──
select pg_temp.la('00000000-0000-0000-0000-000000070004');
do $$ begin
  assert (public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{}', 0, 50) ->> 'tong')::int = 0, 'N2 không thấy khách của N1';
  assert public.chi_tiet_doi_tac(pg_temp.v('kh1')) is null, 'N2 không xem được chi tiết';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000070002');
do $$ declare r jsonb; begin
  r := public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{}', 0, 50);
  assert (r ->> 'tong')::int = 1 and (r -> 'ds' -> 0 ->> 'so_trung')::int = 0, 'QT thấy khách qua thẻ; không đếm trùng với khách không xem được';
  assert jsonb_array_length(public.chi_tiet_doi_tac(pg_temp.v('kh1')) -> 'trung') = 0, 'QT không thấy khách trùng mình không xem được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000070001');
do $$ begin
  assert (public.ds_doi_tac('10000000-0000-0000-0000-000000070a01', '', '{}', 0, 50) ->> 'tong')::int = 3, 'QH thấy hết';
end $$;
reset role;
rollback;
