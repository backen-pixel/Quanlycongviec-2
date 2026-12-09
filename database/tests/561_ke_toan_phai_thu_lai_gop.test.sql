-- Kiểm 561: phải thu theo tuổi nợ (theo đợt, thu trừ dần theo hạn, chỉ tới số còn nợ thật) và lãi gộp dự án; chỉ deal mình xem được tiền.
--   01 AD (quản trị, xem tiền) · 03 N2 (nhân viên, tham gia, không xem tiền) · 04 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005610' || x)::uuid, 'u561' || x || '@t.local' from unnest(array['01','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000561a01', 'h-561', 'H561'), ('30000000-0000-0000-0000-000000561a02', 'h-561b', 'H561b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000561c01', '30000000-0000-0000-0000-000000561a01', 'ct561a', 'Công ty 561A'),
  ('10000000-0000-0000-0000-000000561c02', '30000000-0000-0000-0000-000000561a02', 'ct561x', 'Công ty 561X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005610' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000561a02' else '30000000-0000-0000-0000-000000561a01' end::uuid,
  ('00000000-0000-0000-0000-0000005610' || x)::uuid, 'NV561 ' || x, '2024-01-01'
  from unnest(array['01','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000561001', '10000000-0000-0000-0000-000000561c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000561003', '10000000-0000-0000-0000-000000561c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000561004', '10000000-0000-0000-0000-000000561c02', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000561a01', '20000000-0000-0000-0000-000000561001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000561a01' and vai_tro = 'nhan_vien' and quyen = 'crm.xem_nhay_cam';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000561c01');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000561a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000561001');
do $$ declare i int; begin
  for i in 1..4 loop
    insert into t values ('d' || i, public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
      jsonb_build_object('tieu_de', 'Deal ' || i, 'phu_trach_id', '20000000-0000-0000-0000-000000561001')));
  end loop;
  perform public.dat_nguoi_ban_ghi(pg_temp.v('d1'), array['20000000-0000-0000-0000-000000561003'::uuid]);
end $$;
reset role;

-- Hoá đơn, đợt, khoản thu ghi thẳng (hàm ghi đã có test riêng)
insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_truoc_thue, tien_thue, tong_tien)
select '30000000-0000-0000-0000-000000561a01', pg_temp.v('a'), pg_temp.v('d' || i), 'hoa_don', 56100 + i, 'chua_thu', tien, 0, tien
from (values (1, 10000000), (2, 6000000), (3, 5000000), (4, 1000000)) x(i, tien);
-- deal 1: Cọc 3 tr (quá 45 ngày) · Đợt 2 4 tr (quá 10 ngày) · Đợt 3 3 tr (còn 5 ngày); thu 2 tr → thiếu 1 / 4 / 3
-- deal 3: đợt lập 9 tr nhưng hoá đơn mới 5 tr → chỉ 5 tr là nợ, lấy từ đợt cũ nhất (quá 100 ngày)
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values
  (pg_temp.v('d1'), 1, 'Cọc', 3000000, current_date - 45), (pg_temp.v('d1'), 2, 'Đợt 2', 4000000, current_date - 10),
  (pg_temp.v('d1'), 3, 'Đợt 3', 3000000, current_date + 5),
  (pg_temp.v('d3'), 1, 'Đợt A', 5000000, current_date - 100), (pg_temp.v('d3'), 2, 'Đợt B', 4000000, current_date - 5);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay)
select c.id, x.tien, current_date from public.chung_tu c join (values ('d1', 2000000), ('d4', 1000000)) x(k, tien) on c.ban_ghi_id = pg_temp.v(x.k)
where c.loai = 'hoa_don';

select pg_temp.la('00000000-0000-0000-0000-000000561001');
do $$ declare v jsonb; r jsonb; begin
  v := public.ke_toan_phai_thu(pg_temp.v('a'));
  assert jsonb_array_length(v) = 3, 'deal đã thu đủ không hiện: ' || v::text;
  select x into r from jsonb_array_elements(v) x where x ->> 'id' = pg_temp.v('d1')::text;
  assert (r ->> 'con_no')::numeric = 8000000 and (r ->> 'd31_60')::numeric = 1000000 and (r ->> 'd1_30')::numeric = 4000000
     and (r ->> 'chua_toi_han')::numeric = 3000000 and (r ->> 'chua_co_han')::numeric = 0 and (r ->> 'tren_90')::numeric = 0, 'deal 1: ' || r::text;
  assert r ->> 'han_qua_cu' = (current_date - 45)::text and (r ->> 'so_ngay_qua')::int = 45, 'deal 1 hạn quá cũ nhất';
  select x into r from jsonb_array_elements(v) x where x ->> 'id' = pg_temp.v('d2')::text;
  assert (r ->> 'chua_co_han')::numeric = 6000000 and r ->> 'han_qua_cu' is null, 'deal 2 không đợt: ' || r::text;
  select x into r from jsonb_array_elements(v) x where x ->> 'id' = pg_temp.v('d3')::text;
  assert (r ->> 'tren_90')::numeric = 5000000 and (r ->> 'd1_30')::numeric = 0, 'deal 3 chỉ tới số nợ thật: ' || r::text;
  assert v -> 0 ->> 'id' = pg_temp.v('d1')::text, 'nợ nhiều trước';

  v := public.ke_toan_lai_gop(pg_temp.v('a'));
  assert (v ->> 'tong')::int = 4 and jsonb_array_length(v -> 'ds') = 4 and not (v ->> 'cat')::boolean, 'lãi gộp 4 deal có hoá đơn: ' || v::text;
  select x into r from jsonb_array_elements(v -> 'ds') x where x ->> 'id' = pg_temp.v('d1')::text;
  assert (r ->> 'doanh_thu_truoc_thue')::numeric = 10000000 and jsonb_array_length(r -> 'chi_phi') = 4 and r -> 'thieu_nguon' ? 'dat_xuong',
    'deal 1 lãi gộp: ' || r::text;
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = 'ke_toan:phai_thu' and hanh_dong = 'XEM'), 'nhật ký xem phải thu';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = 'ke_toan:lai_gop' and hanh_dong = 'XEM'), 'nhật ký xem lãi gộp';
end $$;
insert into t select 'k1', k.id from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id where c.ban_ghi_id = pg_temp.v('d1');

-- 560: đảo khoản thu 2 tr của deal 1 → còn nợ 10 tr, Cọc thiếu đủ 3 tr
select pg_temp.la('00000000-0000-0000-0000-000000561001');
do $$ declare r jsonb; begin
  perform public.dao_khoan_thu(pg_temp.v('k1'), 'Khách chuyển nhầm tài khoản');
  select x into r from jsonb_array_elements(public.ke_toan_phai_thu(pg_temp.v('a'))) x where x ->> 'id' = pg_temp.v('d1')::text;
  assert (r ->> 'con_no')::numeric = 10000000 and (r ->> 'd31_60')::numeric = 3000000, 'sau đảo: ' || r::text;
end $$;
reset role;

-- N2 (không xem tiền) và X (HST khác): không thấy deal nào
select pg_temp.la('00000000-0000-0000-0000-000000561003');
do $$ begin
  assert public.ke_toan_phai_thu(pg_temp.v('a')) = '[]'::jsonb, 'N2 không thấy phải thu';
  assert (public.ke_toan_lai_gop(pg_temp.v('a')) ->> 'tong')::int = 0, 'N2 không thấy lãi gộp';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000561004');
do $$ begin
  assert public.ke_toan_phai_thu(pg_temp.v('a')) = '[]'::jsonb, 'X không thấy phải thu công ty A';
  assert public.ke_toan_lai_gop(pg_temp.v('a')) -> 'ds' = '[]'::jsonb, 'X không thấy lãi gộp công ty A';
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.ke_toan_phai_thu(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.ke_toan_lai_gop(uuid)', 'execute'), 'anon không gọi được';
end $$;

rollback;
