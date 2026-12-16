-- Kiểm 369 (HQ-03 + C-1): khoá thẻ đã kết thúc của sua_ban_ghi (048 B7) và luu_dong_ban_ghi (085, lối thứ hai sửa tiền) chỉ áp thẻ kết thúc NGOÀI nhóm Khách:
--   · thẻ khách (đã thắng, ở pipeline Khách toàn cột thắng của 056) VẪN sửa được thẻ và dòng hàng như main;
--   · thẻ huỷ (cột huỷ, ngoài Khách) bị chặn cả hai; mở lại thì sửa được. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000369d01', 'u369d1@t.local'), ('00000000-0000-0000-0000-000000369d02', 'u369d2@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000369d01', 'h-369d', 'H369d');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000369d01', '30000000-0000-0000-0000-000000369d01', 'A369d', 'A369d');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000369d01', '30000000-0000-0000-0000-000000369d01', '00000000-0000-0000-0000-000000369d01', '369d-1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369d02', '30000000-0000-0000-0000-000000369d01', '00000000-0000-0000-0000-000000369d02', '369d-2', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000369d01', '10000000-0000-0000-0000-000000369d01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369d02', '10000000-0000-0000-0000-000000369d01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000369d01', '20000000-0000-0000-0000-000000369d01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000369d01' and ma = 'crm';
insert into t select 'b' || b.thu_tu, b.id from public.module_buoc b join public.module m on m.id = b.module_id
  where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000369d01' and m.ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000369d02');
do $$ declare k uuid; h uuid; r text; begin
  k := public.tao_ban_ghi('10000000-0000-0000-0000-000000369d01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ khách 369"}');
  h := public.tao_ban_ghi('10000000-0000-0000-0000-000000369d01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ huỷ 369"}');
  insert into t values ('khach', k), ('huy', h);
  assert public.luu_dong_ban_ghi(k, '[{"ten": "Tủ", "so_luong": 2, "don_gia": 1000}]') = 2000 and public.luu_dong_ban_ghi(h, '[{"ten": "Bàn", "so_luong": 1, "don_gia": 500}]') = 500, 'thẻ đang mở: sửa dòng hàng được';
  perform public.chuyen_buoc(k, pg_temp.v('b6'));            -- chốt → tự sang Khách mới (b8, nhóm khach)
  perform public.chuyen_buoc(h, pg_temp.v('b7'), 'khách từ chối');   -- huỷ ở Deal (ngoài nhóm khách)
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = k) and (select ket_thuc_luc is not null from public.ban_ghi where id = h), 'cả hai thẻ đã kết thúc';

  -- thẻ khách (đã thắng, nhóm khach): sửa thẻ + dòng hàng được như main
  perform public.sua_ban_ghi(k, '{"tieu_de": "Thẻ khách 369 (đã sửa)"}');
  assert (select tieu_de from public.ban_ghi where id = k) = 'Thẻ khách 369 (đã sửa)', 'C-1: sua_ban_ghi thẻ khách được';
  assert public.luu_dong_ban_ghi(k, '[{"ten": "Tủ", "so_luong": 3, "don_gia": 1000}]') = 3000, 'C-1: luu_dong_ban_ghi thẻ khách được';

  -- thẻ huỷ (ngoài nhóm khach): bị chặn cả hai
  r := pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', h, '{"tieu_de": "sửa thẻ huỷ"}'));
  assert r like 'Thẻ đã kết thúc%', 'B7: sua_ban_ghi thẻ huỷ phải bị chặn: ' || coalesce(r, '(không lỗi)');
  r := pg_temp.loi(format('select public.luu_dong_ban_ghi(%L, %L)', h, '[{"ten": "Bàn", "so_luong": 9, "don_gia": 9000}]'));
  assert r like 'Thẻ đã kết thúc%', 'HQ-03: luu_dong_ban_ghi thẻ huỷ phải bị chặn: ' || coalesce(r, '(không lỗi)');
  reset role;
  assert (select gia_tri from public.ban_ghi_nhay_cam where ban_ghi_id = h) = 500 and (select count(*) from public.ban_ghi_dong where ban_ghi_id = h) = 1, 'thẻ huỷ: giá trị và dòng hàng không đổi';
  perform set_config('role', 'authenticated', true);
  perform public.chuyen_buoc(h, pg_temp.v('b2'), 'Mở lại để kiểm thử');   -- mở lại (quản trị có quyền chốt)
  assert public.luu_dong_ban_ghi(h, '[{"ten": "Bàn", "so_luong": 2, "don_gia": 500}]') = 1000, 'mở lại rồi sửa dòng hàng được';
end $$;
reset role;
rollback;
