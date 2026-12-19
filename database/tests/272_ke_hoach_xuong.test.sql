-- Kiểm 272: kế hoạch xưởng — quản đốc đặt sức làm + xếp ngày xong, chặn sau ngày lắp / lấy hàng, thợ chỉ thấy thẻ mình tham gia
--   và không đặt sức làm, nhân viên công ty khác không thấy gì, thẻ xếp trước khoảng vẫn hiện (trễ kế hoạch). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QĐ (quản đốc) · 02 THỢ (tham gia thẻ 1) · 03 NGOÀI (nhân viên công ty bán)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002720' || x)::uuid, 'u272' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000272a01', 'h-272', 'H272');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000272c01', '30000000-0000-0000-0000-000000272a01', 'ban272', 'Bán 272'),
  ('10000000-0000-0000-0000-000000272c02', '30000000-0000-0000-0000-000000272a01', 'xuong272', 'Xưởng 272');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000272c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000272c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000272a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002720' || x)::uuid, '30000000-0000-0000-0000-000000272a01', ('00000000-0000-0000-0000-0000002720' || x)::uuid, 'NV 272-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000272001', '10000000-0000-0000-0000-000000272c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000272002', '10000000-0000-0000-0000-000000272c02', 'tho_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000272003', '10000000-0000-0000-0000-000000272c01', 'nhan_vien', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
insert into t values ('xuong', '10000000-0000-0000-0000-000000272c02'), ('qd', '20000000-0000-0000-0000-000000272001'), ('tho', '20000000-0000-0000-0000-000000272002');
insert into t select 'sx', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000272a01' and ma = 'san_xuat';
insert into t select 'sx1', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'bat_dau' and dang_hoat_dong;
-- 3 thẻ ở xưởng: A lắp 20/07 (thợ tham gia), B lắp 25/07, C lắp 30/07 đã xếp 01/06 (trước khoảng → trễ kế hoạch)
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap, ngay_xong_kh) values
  ('50000000-0000-0000-0000-000000272b01', '30000000-0000-0000-0000-000000272a01', pg_temp.v('xuong'), pg_temp.v('sx'), pg_temp.v('sx1'), 1, 'Đơn A', pg_temp.v('qd'), pg_temp.v('qd'), '2027-07-20', null),
  ('50000000-0000-0000-0000-000000272b02', '30000000-0000-0000-0000-000000272a01', pg_temp.v('xuong'), pg_temp.v('sx'), pg_temp.v('sx1'), 2, 'Đơn B', pg_temp.v('qd'), pg_temp.v('qd'), '2027-07-25', null),
  ('50000000-0000-0000-0000-000000272b03', '30000000-0000-0000-0000-000000272a01', pg_temp.v('xuong'), pg_temp.v('sx'), pg_temp.v('sx1'), 3, 'Đơn C', pg_temp.v('qd'), pg_temp.v('qd'), '2027-07-30', '2027-06-01');
insert into t values ('a', '50000000-0000-0000-0000-000000272b01'), ('b', '50000000-0000-0000-0000-000000272b02'), ('c', '50000000-0000-0000-0000-000000272b03');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('a'), pg_temp.v('tho'), 'tham_gia');

-- ── QĐ: sức làm, xếp lịch ──
select pg_temp.la('00000000-0000-0000-0000-000000272001');
do $$ declare v jsonb; begin
  v := public.ke_hoach_xuong(pg_temp.v('xuong'), '2027-07-12', '2027-07-25');
  assert (v ->> 'sua_suc_lam')::boolean and v -> 'suc_lam' = '{}', 'quản đốc đặt được sức làm, chưa đặt: ' || v::text;
  assert jsonb_array_length(v -> 'the') = 3, 'A, B chưa xếp + C trễ kế hoạch: ' || (v -> 'the')::text;
  assert v -> 'the' -> 0 ->> 'ngay_xong_kh' is null and (v -> 'the' -> 0 ->> 'sua')::boolean, 'chưa xếp đứng đầu, sửa được';
  perform public.dat_suc_lam(pg_temp.v('xuong'), 2);
  assert pg_temp.loi(format('select public.dat_suc_lam(%L, 0)', pg_temp.v('xuong'))) = 'Sức làm 1–999 đơn / ngày', 'sức làm sai';
  perform public.xep_ngay_xong(pg_temp.v('a'), '2027-07-15', 'Đổi lịch thử');
  perform public.xep_ngay_xong(pg_temp.v('b'), '2027-07-15', 'Đổi lịch thử');
  assert (pg_temp.bg('a')).ngay_xong_kh = '2027-07-15', 'xếp A';
  assert pg_temp.loi(format('select public.xep_ngay_xong(%L, %L, %L)', pg_temp.v('a'), '2027-07-21', 'Đổi lịch thử')) like 'Ngày xong 21/07/2027 sau ngày lắp (20/07/2027)%', 'chặn sau ngày lắp';
  v := public.ke_hoach_xuong(pg_temp.v('xuong'), '2027-07-12', '2027-07-25');
  assert (v -> 'suc_lam' ->> pg_temp.v('xuong')::text)::int = 2, 'đọc sức làm';
  assert (select count(*) from jsonb_array_elements(v -> 'the') e where e ->> 'ngay_xong_kh' = '2027-07-15') = 2, 'hai đơn ngày 15';
  assert exists (select 1 from jsonb_array_elements(v -> 'the') e where e ->> 'id' = pg_temp.v('c')::text and e ->> 'ngay_xong_kh' = '2027-06-01'), 'C xếp trước khoảng vẫn hiện';
  perform public.xep_ngay_xong(pg_temp.v('b'), null, 'Đổi lịch thử');
  assert (pg_temp.bg('b')).ngay_xong_kh is null, 'bỏ xếp B';
  -- null công ty = mọi công ty xưởng của mình (AI)
  assert jsonb_array_length(public.ke_hoach_xuong(null, '2027-07-12', '2027-07-25') -> 'the') = 3, 'mọi công ty';
  assert pg_temp.loi('select public.ke_hoach_xuong(null, ''2027-07-12'', ''2027-01-01'')') like 'Khoảng ngày không hợp lệ%', 'khoảng ngày sai';
end $$;

-- ── THỢ: chỉ thấy thẻ tham gia, không đặt sức làm, không xếp thẻ không tham gia ──
select pg_temp.la('00000000-0000-0000-0000-000000272002');
do $$ declare v jsonb; begin
  v := public.ke_hoach_xuong(pg_temp.v('xuong'), '2027-07-12', '2027-07-25');
  assert jsonb_array_length(v -> 'the') = 1 and v -> 'the' -> 0 ->> 'id' = pg_temp.v('a')::text and not (v ->> 'sua_suc_lam')::boolean, 'thợ: ' || v::text;
  assert pg_temp.loi(format('select public.dat_suc_lam(%L, 5)', pg_temp.v('xuong'))) like 'Cần quyền "Xếp kế hoạch sản xuất"%', 'thợ không đặt sức làm';
  assert pg_temp.loi(format('select public.xep_ngay_xong(%L, %L, %L)', pg_temp.v('b'), '2027-07-16', 'Đổi lịch thử')) like 'Cần quyền "Xếp kế hoạch sản xuất"%', 'thợ không xếp thẻ không tham gia';
end $$;

-- ── NGOÀI: công ty khác ──
select pg_temp.la('00000000-0000-0000-0000-000000272003');
do $$ begin
  assert jsonb_array_length(public.ke_hoach_xuong(pg_temp.v('xuong'), '2027-07-12', '2027-07-25') -> 'the') = 0, 'người ngoài không thấy thẻ xưởng';
  assert jsonb_array_length(public.ke_hoach_xuong(null, '2027-07-12', '2027-07-25') -> 'the') = 0, 'người ngoài: mọi công ty của mình — không có';
end $$;

rollback;
