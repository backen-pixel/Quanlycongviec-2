-- Kiểm 053: báo cáo module CRM theo kỳ — tổng, theo người / khu vực / nguồn / ngày đúng; thẻ ngoài kỳ không tính;
-- kỳ sai hoặc quá dài → lỗi; người không có quyền → lỗi quyền; người phạm vi hẹp thấy số nhỏ hơn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000530' || x)::uuid, 'u53' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000053a01', 'h-053', 'H53'), ('30000000-0000-0000-0000-000000053a02', 'h-053b', 'H53b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000053c01', '30000000-0000-0000-0000-000000053a01', 'ct53', 'Công ty 53');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000053c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000053a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000053001', '10000000-0000-0000-0000-000000053c01', 'Khu Bắc');
-- QT = quản lý công ty 53 · NB = người HST khác · NV = nhân viên phạm vi hẹp
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000053001', '30000000-0000-0000-0000-000000053a01', '00000000-0000-0000-0000-000000053001', 'Quản lý 53', '2024-01-01'),
  ('20000000-0000-0000-0000-000000053002', '30000000-0000-0000-0000-000000053a02', '00000000-0000-0000-0000-000000053002', 'Người khác', '2024-01-01'),
  ('20000000-0000-0000-0000-000000053003', '30000000-0000-0000-0000-000000053a01', '00000000-0000-0000-0000-000000053003', 'NV 53', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000053001', '10000000-0000-0000-0000-000000053c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000053003', '10000000-0000-0000-0000-000000053c01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000053a01' and ma = 'crm';
-- 056 chia CRM mẫu thành 3 pipeline (9 giai đoạn). Test này dùng bộ 5 giai đoạn cũ làm dữ liệu thử: bỏ 4 giai đoạn mới, đánh số lại, gỡ cờ.
delete from public.module_buoc b using public.module m
where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000053a01' and m.ma = 'crm'
  and b.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = case b.ten when 'Thiết kế – báo giá' then 3 when 'Chốt hợp đồng' then 4 else 5 end, chuyen_sang = null
from public.module m where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000053a01' and m.ma = 'crm'
  and b.ten in ('Thiết kế – báo giá', 'Chốt hợp đồng', 'Thua / huỷ');
insert into t select 'b_' || loai || thu_tu, id from public.module_buoc where module_id = (select v from t where k = 'crm');
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- kỳ: 8 ngày đến hôm nay (giờ VN)
create function pg_temp.den() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
create function pg_temp.tu() returns date language sql as $$ select pg_temp.den() - 7 $$;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, nguon) values
  ('60000000-0000-0000-0000-000000053d01', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', 'Khách FB', 'facebook');
-- A: mới trong kỳ, mở, QT, Khu Bắc, facebook, quá hạn, 10tr · B: mới trong kỳ, mở, NV, không khu vực, không khách (nguồn khác)
-- C: tạo trước kỳ, chốt trong kỳ, QT, Khu Bắc, facebook, 20tr · D: tạo trước kỳ, thua trong kỳ, chưa giao, Khu Bắc
-- E: chốt TRƯỚC kỳ → không tính · F: tạo trước kỳ, còn mở, QT → chỉ vào "đang mở"
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, khu_vuc_id, han_chot, doi_tac_id, tao_luc, ket_thuc_luc)
values
  ('50000000-0000-0000-0000-00000005300a', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.v('b_bat_dau1'), 1, 'A',
   '20000000-0000-0000-0000-000000053001', '40000000-0000-0000-0000-000000053001', pg_temp.den() - 1, '60000000-0000-0000-0000-000000053d01', now(), null),
  ('50000000-0000-0000-0000-00000005300b', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.v('b_thuong2'), 2, 'B',
   '20000000-0000-0000-0000-000000053003', null, null, null, now(), null),
  ('50000000-0000-0000-0000-00000005300c', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.v('b_thang4'), 3, 'C',
   '20000000-0000-0000-0000-000000053001', '40000000-0000-0000-0000-000000053001', null, '60000000-0000-0000-0000-000000053d01', now() - interval '30 days', now()),
  ('50000000-0000-0000-0000-00000005300d', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.v('b_huy5'), 4, 'D',
   null, '40000000-0000-0000-0000-000000053001', null, null, now() - interval '30 days', now()),
  ('50000000-0000-0000-0000-00000005300e', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.v('b_thang4'), 5, 'E',
   '20000000-0000-0000-0000-000000053001', null, null, null, now() - interval '30 days', now() - interval '20 days'),
  ('50000000-0000-0000-0000-00000005300f', '30000000-0000-0000-0000-000000053a01', '10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.v('b_thuong2'), 6, 'F',
   '20000000-0000-0000-0000-000000053001', null, null, null, now() - interval '30 days', null);
insert into public.ban_ghi_nhay_cam values ('50000000-0000-0000-0000-00000005300a', 10000000), ('50000000-0000-0000-0000-00000005300c', 20000000),
  ('50000000-0000-0000-0000-00000005300e', 99000000);

create function pg_temp.dong(r jsonb, nhom text, ten text) returns jsonb language sql as $$
  select x from jsonb_array_elements(r -> nhom) x where x ->> 'ten' = ten $$;

select pg_temp.la('00000000-0000-0000-0000-000000053001');
do $$ declare r jsonb; d jsonb; begin
  r := public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert r -> 'tong' ->> 'moi' = '2' and r -> 'tong' ->> 'dang_mo' = '3' and r -> 'tong' ->> 'qua_han' = '1', 'tổng: mới 2 (A, B), đang mở 3 (A, B, F), quá hạn 1';
  assert r -> 'tong' ->> 'chot' = '1' and r -> 'tong' ->> 'thua' = '1' and r -> 'tong' ->> 'ti_le_chot' = '50', 'tổng: chốt 1, thua 1, tỉ lệ 50 (E ngoài kỳ không tính)';
  assert (r ->> 'xem_tien')::boolean and (r -> 'tong' ->> 'gia_tri')::numeric = 20000000 and not (r ->> 'tien_mot_phan')::boolean, 'tiền chốt = C 20tr, thấy đủ';
  -- theo người: sắp theo chốt giảm dần → QT đứng đầu
  assert r -> 'theo_nguoi' -> 0 ->> 'ten' = 'Quản lý 53', 'QT đứng đầu';
  d := pg_temp.dong(r, 'theo_nguoi', 'Quản lý 53');
  assert d ->> 'moi' = '1' and d ->> 'dang_mo' = '2' and d ->> 'chot' = '1' and d ->> 'thua' = '0' and d ->> 'qua_han' = '1' and d ->> 'ti_le_chot' = '100', 'QT: A, C, F';
  d := pg_temp.dong(r, 'theo_nguoi', 'NV 53');
  assert d ->> 'moi' = '1' and d ->> 'dang_mo' = '1' and d ->> 'chot' = '0' and d -> 'ti_le_chot' = 'null', 'NV: B, chưa có tỉ lệ';
  d := pg_temp.dong(r, 'theo_nguoi', 'Chưa giao');
  assert d ->> 'thua' = '1' and d ->> 'moi' = '0' and d -> 'id' = 'null', 'chưa giao: D thua';
  -- theo khu vực
  d := pg_temp.dong(r, 'theo_khu_vuc', 'Khu Bắc');
  assert d ->> 'moi' = '1' and d ->> 'dang_mo' = '1' and d ->> 'chot' = '1' and d ->> 'thua' = '1' and d ->> 'qua_han' = '1' and (d ->> 'gia_tri')::numeric = 20000000, 'Khu Bắc: A, C, D';
  d := pg_temp.dong(r, 'theo_khu_vuc', 'Chưa gán khu vực');
  assert d ->> 'moi' = '1' and d ->> 'dang_mo' = '2' and d ->> 'chot' = '0', 'chưa gán khu vực: B, F';
  -- theo nguồn
  d := pg_temp.dong(r, 'theo_nguon', 'facebook');
  assert d ->> 'moi' = '1' and d ->> 'chot' = '1', 'facebook: A mới, C chốt';
  d := pg_temp.dong(r, 'theo_nguon', 'khac');
  assert d ->> 'moi' = '1' and d ->> 'thua' = '1' and d ->> 'dang_mo' = '2', 'khác: B, D, F';
  -- theo ngày: 8 dòng, hôm nay mới 2 chốt 1, ngày đầu 0
  assert jsonb_array_length(r -> 'theo_ngay') = 8, '8 ngày';
  assert r -> 'theo_ngay' -> 7 ->> 'ngay' = pg_temp.den()::text and r -> 'theo_ngay' -> 7 ->> 'moi' = '2' and r -> 'theo_ngay' -> 7 ->> 'chot' = '1', 'hôm nay: mới 2, chốt 1';
  assert r -> 'theo_ngay' -> 0 ->> 'moi' = '0' and r -> 'theo_ngay' -> 0 ->> 'chot' = '0', 'ngày đầu kỳ: 0';
  -- kỳ chỉ hôm qua: không có thẻ mới / chốt, đang mở vẫn 3
  r := public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.den() - 1, pg_temp.den() - 1);
  assert r -> 'tong' ->> 'moi' = '0' and r -> 'tong' ->> 'chot' = '0' and r -> 'tong' ->> 'dang_mo' = '3', 'kỳ hôm qua: không mới / chốt';
  -- kỳ sai → lỗi
  begin perform public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.den(), pg_temp.den() - 1);
    raise exception 'LỖI: từ > đến mà chạy được'; exception when raise_exception then
      if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.den() - 366, pg_temp.den());
    raise exception 'LỖI: kỳ 367 ngày mà chạy được'; exception when raise_exception then
      if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.den() - 365, pg_temp.den());
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = 'module:crm:bao_cao' and hanh_dong = 'XEM'), 'xem tiền ghi nhật ký';
end $$;

-- ── Người HST khác → lỗi quyền · QT gửi module HST khác → lỗi quyền ──
select pg_temp.la('00000000-0000-0000-0000-000000053002');
do $$ begin
  begin perform public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den()); raise exception 'LỖI: người ngoài xem được';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000053001');
do $$ begin
  begin perform public.bao_cao_module('10000000-0000-0000-0000-000000053c01',
    (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000053a02' and ma = 'crm'), pg_temp.tu(), pg_temp.den());
    raise exception 'LỖI: đọc được module HST khác'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── NV phạm vi hẹp: chỉ thấy thẻ mình phụ trách (B) → số nhỏ hơn, không thấy tiền / quá hạn của A ──
select pg_temp.la('00000000-0000-0000-0000-000000053003');
do $$ declare r jsonb; begin
  r := public.bao_cao_module('10000000-0000-0000-0000-000000053c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert r -> 'tong' ->> 'moi' = '1' and r -> 'tong' ->> 'dang_mo' = '1' and r -> 'tong' ->> 'chot' = '0' and r -> 'tong' ->> 'qua_han' = '0', 'NV: chỉ B';
  assert jsonb_array_length(r -> 'theo_nguoi') = 1 and jsonb_array_length(r -> 'theo_khu_vuc') = 1 and jsonb_array_length(r -> 'theo_nguon') = 1, 'mỗi nhóm một dòng';
  assert r -> 'theo_ngay' -> 7 ->> 'moi' = '1', 'theo ngày cũng chỉ B';
end $$;
reset role;
rollback;
