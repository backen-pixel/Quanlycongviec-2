-- Kiểm 200: bao_cao_khu_vuc + bao_cao_ds_the lọc khu vực (dữ liệu dựng như test 160).
-- Quyền: NV phạm vi hẹp chỉ thấy thẻ mình; người HST khác bị chặn; anon không gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002000' || x)::uuid, 'u200' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000200a01', 'h-200', 'H200'), ('30000000-0000-0000-0000-000000200a02', 'h-200b', 'H200b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000200c01', '30000000-0000-0000-0000-000000200a01', 'ct200', 'Công ty 200'),
  ('10000000-0000-0000-0000-000000200c02', '30000000-0000-0000-0000-000000200a01', 'ct200b', 'Công ty 200B');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000200c01'::uuid), ('10000000-0000-0000-0000-000000200c02')) c(id)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000200a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000200001', '10000000-0000-0000-0000-000000200c01', 'Khu Bắc');
-- QT = quản trị cả hai công ty · NB = người HST khác · NV = nhân viên công ty 1 (phạm vi hẹp)
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000200001', '30000000-0000-0000-0000-000000200a01', '00000000-0000-0000-0000-000000200001', 'Quản lý 200', '2024-01-01'),
  ('20000000-0000-0000-0000-000000200002', '30000000-0000-0000-0000-000000200a02', '00000000-0000-0000-0000-000000200002', 'Người khác', '2024-01-01'),
  ('20000000-0000-0000-0000-000000200003', '30000000-0000-0000-0000-000000200a01', '00000000-0000-0000-0000-000000200003', 'NV 200', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000200001', '10000000-0000-0000-0000-000000200c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000200001', '10000000-0000-0000-0000-000000200c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000200003', '10000000-0000-0000-0000-000000200c01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000200a01' and ma = 'crm';
insert into t select ma_chuan, id from public.module_buoc where module_id = (select v from t where k = 'crm');
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.den() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
create function pg_temp.tu() returns date language sql as $$ select pg_temp.den() - 7 $$;

-- Công ty 1: A lead mới QT Khu Bắc · B lead mới → Deal, NV · C lead mới → Khách, chốt, QT, 20tr · D tạo trước kỳ, thua, chưa giao
--            E deal cũ đang mở QT · F lead mới QT · G lead mới chưa giao · H lead mới QT. Công ty 2: I lead mới QT
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, khu_vuc_id, tao_luc, ket_thuc_luc, chuyen_deal_luc, chuyen_khach_luc)
select ('50000000-0000-0000-0000-0000002000' || x.k)::uuid, '30000000-0000-0000-0000-000000200a01', x.ct::uuid, pg_temp.v('crm'), pg_temp.v(x.b), x.so, x.ten,
       x.pt::uuid, x.kv::uuid, now() - x.tao, case when x.kt then now() end, now() - x.cd, now() - x.ck
from (values
  ('0a', '10000000-0000-0000-0000-000000200c01', 'b1', 1, 'A', '20000000-0000-0000-0000-000000200001', '40000000-0000-0000-0000-000000200001', interval '0', false, null::interval, null::interval),
  ('0b', '10000000-0000-0000-0000-000000200c01', 'b5', 2, 'B', '20000000-0000-0000-0000-000000200003', null, interval '0', false, interval '0', null),
  ('0c', '10000000-0000-0000-0000-000000200c01', 'b8', 3, 'C', '20000000-0000-0000-0000-000000200001', null, interval '0', true, interval '0', interval '0'),
  ('0d', '10000000-0000-0000-0000-000000200c01', 'b7', 4, 'D', null, null, interval '30 days', true, interval '30 days', null),
  ('0e', '10000000-0000-0000-0000-000000200c01', 'b5', 5, 'E', '20000000-0000-0000-0000-000000200001', null, interval '30 days', false, interval '20 days', null),
  ('0f', '10000000-0000-0000-0000-000000200c01', 'b1', 6, 'F', '20000000-0000-0000-0000-000000200001', null, interval '3 days', false, null, null),
  ('10', '10000000-0000-0000-0000-000000200c01', 'b1', 7, 'G', null, null, interval '2 days', false, null, null),
  ('11', '10000000-0000-0000-0000-000000200c01', 'b2', 8, 'H', '20000000-0000-0000-0000-000000200001', null, interval '5 days', false, null, null),
  ('12', '10000000-0000-0000-0000-000000200c02', 'b1', 1, 'I', '20000000-0000-0000-0000-000000200001', null, interval '0', false, null, null)
) x(k, ct, b, so, ten, pt, kv, tao, kt, cd, ck);
insert into public.ban_ghi_nhay_cam values ('50000000-0000-0000-0000-00000020000c', 20000000);

create function pg_temp.dong(r jsonb, khoa text, ten text) returns jsonb language sql as $$
  select x from jsonb_array_elements(r -> khoa) x where x ->> 'ten' = ten $$;
create function pg_temp.tieu_de(r jsonb) returns text language sql as $$
  select string_agg(x ->> 'tieu_de', ',' order by x ->> 'tieu_de') from jsonb_array_elements(r) x $$;

-- ── QT: theo khu vực công ty 1 ──
select pg_temp.la('00000000-0000-0000-0000-000000200001');
do $$ declare r jsonb; begin
  r := public.bao_cao_khu_vuc('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert jsonb_array_length(r -> 'khu_vuc') = 2, 'hai dòng: Khu Bắc + chưa có khu vực — ' || (r -> 'khu_vuc');
  assert pg_temp.dong(r, 'khu_vuc', 'Khu Bắc') ->> 'lead_nhan' = '1'
     and pg_temp.dong(r, 'khu_vuc', 'Khu Bắc') ->> 'id' = '40000000-0000-0000-0000-000000200001', 'Khu Bắc: A';
  assert pg_temp.dong(r, 'khu_vuc', 'Chưa có khu vực') ->> 'lead_nhan' = '5' and pg_temp.dong(r, 'khu_vuc', 'Chưa có khu vực') ->> 'chot' = '1', 'chưa có KV: B C F G H, chốt C';
  assert r -> 'tong' ->> 'lead_nhan' = '6' and (r -> 'tong' ->> 'gia_tri')::numeric = 20000000, 'tổng: nhận 6, 20tr — ' || (r -> 'tong');

  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'lead_nhan', null, '40000000-0000-0000-0000-000000200001');
  assert pg_temp.tieu_de(r -> 'the') = 'A', 'drill Khu Bắc: A';
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'lead_nhan', null, 'chua_co');
  assert pg_temp.tieu_de(r -> 'the') = 'B,C,F,G,H', 'drill chưa có KV — ' || pg_temp.tieu_de(r -> 'the');
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'lead_nhan', 'chua_giao', 'chua_co');
  assert pg_temp.tieu_de(r -> 'the') = 'G', 'lọc người + khu vực cùng lúc: G';
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'chuyen_deal');
  assert pg_temp.tieu_de(r -> 'the') = 'B,C', 'không lọc khu vực: như cũ';
  r := public.bao_cao_khu_vuc('10000000-0000-0000-0000-000000200c02', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert r -> 'tong' ->> 'lead_nhan' = '1', 'công ty 2: I';
end $$;
reset role;

-- ── NV phạm vi hẹp: chỉ thẻ mình ──
select pg_temp.la('00000000-0000-0000-0000-000000200003');
do $$ declare r jsonb; begin
  r := public.bao_cao_khu_vuc('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert r -> 'tong' ->> 'lead_nhan' = '1' and pg_temp.dong(r, 'khu_vuc', 'Khu Bắc') is null, 'NV: chỉ B, không thấy Khu Bắc';
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'lead_nhan', null, '40000000-0000-0000-0000-000000200001');
  assert r ->> 'so_the' = '0', 'NV drill Khu Bắc: không thấy A';
  begin perform public.bao_cao_khu_vuc('10000000-0000-0000-0000-000000200c02', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
    raise exception 'LỖI: NV xem công ty không thuộc'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── HST khác ──
select pg_temp.la('00000000-0000-0000-0000-000000200002');
do $$ begin
  begin perform public.bao_cao_khu_vuc('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den()); raise exception 'LỖI: khu vực';
    exception when insufficient_privilege then null; end;
  begin perform public.bao_cao_ds_the('10000000-0000-0000-0000-000000200c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'chot', null, 'chua_co'); raise exception 'LỖI: drill';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.bao_cao_khu_vuc(uuid, uuid, date, date)', 'execute'), 'anon không gọi được';
  assert not exists (select 1 from pg_proc where proname = 'bao_cao_ds_the' and pronargs = 6), 'không còn bản 6 tham số';
end $$;
rollback;
