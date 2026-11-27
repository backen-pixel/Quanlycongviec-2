-- Kiểm 256: lich_su_kien — lịch hẹn trong khoảng ngày (loại / giờ / địa điểm, trạng thái, thẻ gốc, sale, khách);
--   người phụ trách sự kiện không xem được deal thì không thấy khách / SĐT; không thấy sự kiện của người khác; khoảng ngày sai bị chặn;
--   anon không gọi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST · NV1, NV2, NV3 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002560' || x)::uuid, 'u256' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000256a01', 'h-256', 'H256');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000256c01', '30000000-0000-0000-0000-000000256a01', 'ct256', 'Công ty 256');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000256c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000256a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002560' || x)::uuid, '30000000-0000-0000-0000-000000256a01', ('00000000-0000-0000-0000-0000002560' || x)::uuid, 'NV 256-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000256001', '10000000-0000-0000-0000-000000256c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000256002', '10000000-0000-0000-0000-000000256c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000256003', '10000000-0000-0000-0000-000000256c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000256004', '10000000-0000-0000-0000-000000256c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000256a01', '20000000-0000-0000-0000-000000256001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000256c01'), ('qt', '20000000-0000-0000-0000-000000256001'),
  ('nv1', '20000000-0000-0000-0000-000000256002'), ('nv2', '20000000-0000-0000-0000-000000256003'), ('nv3', '20000000-0000-0000-0000-000000256004');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000256a01' and ma in ('crm', 'su_kien');
insert into t select case ten when 'Loại sự kiện' then 'loai' when 'Giờ bắt đầu' then 'gio' else 'dia_diem' end, id
from public.module_truong where module_id = pg_temp.v('su_kien') and ten in ('Loại sự kiện', 'Giờ bắt đầu', 'Địa điểm');

do $$ begin
  if (select count(*) from t where k in ('crm', 'su_kien', 'loai', 'gio', 'dia_diem')) <> 5 then raise exception 'Thiếu module / trường mẫu của su_kien'; end if;
  if has_function_privilege('anon', 'public.tao_su_kien_tu_the(uuid, jsonb)', 'execute')
     or has_function_privilege('anon', 'public.ds_su_kien_the(uuid)', 'execute') then raise exception 'LỌT: anon gọi được hàm'; end if;
end $$;
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi)
values ('40000000-0000-0000-0000-000000256001', '30000000-0000-0000-0000-000000256a01', '10000000-0000-0000-0000-000000256c01', 'khach', 'Chị Lan', '0909000256', '12 Lê Lợi');
do $$ begin assert not has_function_privilege('anon', 'public.lich_su_kien(uuid, date, date)', 'execute'), 'anon không gọi được'; end $$;
create function pg_temp.lich(a date, b date) returns jsonb language sql as $$ select public.lich_su_kien(pg_temp.v('ct'), a, b) $$;
grant execute on function pg_temp.lich(date, date) to authenticated;

-- NV1: deal có khách, lịch hẹn cho mình
select pg_temp.la('00000000-0000-0000-0000-000000256002');
insert into t select 'deal', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Deal 256"}');
reset role;
update public.ban_ghi set doi_tac_id = '40000000-0000-0000-0000-000000256001' where id = pg_temp.v('deal');
select pg_temp.la('00000000-0000-0000-0000-000000256002');
insert into t select 'sk1', public.tao_su_kien_tu_the(pg_temp.v('deal'),
  jsonb_build_object('tieu_de', 'Khảo sát nhà chị Lan', 'han_chot', '2030-01-05',
    'truong', jsonb_build_object(pg_temp.v('loai')::text, 'Khảo sát', pg_temp.v('gio')::text, '08:30', pg_temp.v('dia_diem')::text, '12 Lê Lợi')));
do $$ declare v jsonb; x jsonb; v_loi text; begin
  v := pg_temp.lich('2030-01-01', '2030-01-31');
  assert jsonb_array_length(v) = 1, 'NV1 thấy 1 lịch hẹn: ' || v::text;
  x := v -> 0;
  assert x ->> 'gio' = '08:30' and x ->> 'loai' = 'Khảo sát' and x ->> 'dia_diem' = '12 Lê Lợi' and x ->> 'ngay' = '2030-01-05', 'loại / giờ / địa điểm / ngày';
  assert (x -> 'goc' ->> 'id')::uuid = pg_temp.v('deal') and x -> 'goc' ->> 'module' = 'crm' and x -> 'goc' ->> 'sale' is not null, 'thẻ gốc + sale';
  assert x -> 'khach' ->> 'sdt' = '0909000256' and x -> 'khach' ->> 'dia_chi' = '12 Lê Lợi', 'khách của deal (xem được deal)';
  assert x ->> 'buoc' is not null, 'trạng thái';
  assert jsonb_array_length(pg_temp.lich('2030-02-01', '2030-02-28')) = 0, 'ngoài khoảng thì không có';
  begin perform pg_temp.lich('2030-02-01', '2030-01-01'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi = 'Khoảng ngày không hợp lệ', coalesce(v_loi, 'không lỗi');
  begin perform pg_temp.lich('2030-01-01', '2033-06-01'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Khoảng ngày tối đa % ngày', coalesce(v_loi, 'không lỗi');   -- 256: 400, 257: 800
end $$;

-- QT tạo lịch lắp đặt giao NV2 (NV2 không xem được deal)
select pg_temp.la('00000000-0000-0000-0000-000000256001');
insert into t select 'sk2', public.tao_su_kien_tu_the(pg_temp.v('deal'),
  jsonb_build_object('tieu_de', 'Lắp đặt chị Lan', 'han_chot', '2030-02-01', 'phu_trach_id', pg_temp.v('nv2'),
    'truong', jsonb_build_object(pg_temp.v('loai')::text, 'Lắp đặt')));
select pg_temp.la('00000000-0000-0000-0000-000000256003');
do $$ declare v jsonb; begin
  v := pg_temp.lich('2030-01-01', '2030-03-01');
  assert jsonb_array_length(v) = 1 and (v -> 0 ->> 'id')::uuid = pg_temp.v('sk2'), 'NV2 chỉ thấy lịch của mình: ' || v::text;
  assert v -> 0 -> 'khach' = 'null'::jsonb and (v -> 0 -> 'goc' ->> 'so') is not null, 'không xem được deal → không có khách, vẫn có tóm tắt thẻ gốc';
end $$;

rollback;
