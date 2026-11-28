-- Kiểm 052: tong_quan_module theo kỳ — số kỳ này / kỳ trước (tròn tháng lùi đúng một tháng), phễu kết thúc trong kỳ,
-- theo khu vực (kèm "Chưa gán khu vực"), hoạt động gần đây chỉ thẻ mình thấy và không có tiền, hàm 2 tham số = tháng này,
-- kỳ sai bị chặn, người không quyền bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000520' || x)::uuid, 'u52' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000052a01', 'h-052', 'H52');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000052c01', '30000000-0000-0000-0000-000000052a01', 'ct52', 'Công ty 52');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000052c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000052001', '10000000-0000-0000-0000-000000052c01', 'Miền Nam'),
  ('40000000-0000-0000-0000-000000052002', '10000000-0000-0000-0000-000000052c01', 'Miền Bắc');
-- QT = quản lý công ty 52 · NV = nhân viên phạm vi hẹp · NB = người ngoài (không thành viên)
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000052001', '30000000-0000-0000-0000-000000052a01', '00000000-0000-0000-0000-000000052001', 'Quản lý 52', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052002', '30000000-0000-0000-0000-000000052a01', '00000000-0000-0000-0000-000000052002', 'NV 52', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052003', '30000000-0000-0000-0000-000000052a01', '00000000-0000-0000-0000-000000052003', 'Người ngoài 52', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000052001', '10000000-0000-0000-0000-000000052c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052002', '10000000-0000-0000-0000-000000052c01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and ma = 'crm';
-- 056 chia CRM mẫu thành 3 pipeline (9 giai đoạn). Test này dùng bộ 5 giai đoạn cũ làm dữ liệu thử: bỏ 4 giai đoạn mới, đánh số lại, gỡ cờ.
delete from public.module_buoc b using public.module m
where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and m.ma = 'crm'
  and b.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = case b.ten when 'Thiết kế – báo giá' then 3 when 'Chốt hợp đồng' then 4 else 5 end, chuyen_sang = null
from public.module m where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000052a01' and m.ma = 'crm'
  and b.ten in ('Thiết kế – báo giá', 'Chốt hợp đồng', 'Thua / huỷ');
insert into t select 'b_' || loai || thu_tu, id from public.module_buoc where module_id = (select v from t where k = 'crm');
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- mốc: đầu tháng này (giờ VN) → kỳ = tháng này, kỳ trước = tháng trước
create function pg_temp.dau_thang() returns date language sql as $$ select date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
create function pg_temp.cuoi_thang() returns date language sql as $$ select (date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') + interval '1 month - 1 day')::date $$;
grant execute on function pg_temp.dau_thang(), pg_temp.cuoi_thang() to authenticated;

-- Tháng này: A mở (Miền Nam, QT phụ trách, 10tr) · B mở (chưa khu vực, NV phụ trách) · C chốt 20tr (Miền Nam) · D thua
-- Tháng trước: F chốt 5tr (Miền Bắc) · G thua · H thua · I tạo tháng trước, mở
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, khu_vuc_id, tao_luc, ket_thuc_luc)
select ('50000000-0000-0000-0000-0000000520' || x.m)::uuid, '30000000-0000-0000-0000-000000052a01', '10000000-0000-0000-0000-000000052c01',
       pg_temp.v('crm'), pg_temp.v(x.buoc), x.so, x.ten, x.pt, x.kv, x.tao, x.kt
from (values
  ('0a', 'b_bat_dau1', 1, 'A', '20000000-0000-0000-0000-000000052001'::uuid, '40000000-0000-0000-0000-000000052001'::uuid, now() - interval '1 hour', null::timestamptz),
  ('0b', 'b_thuong2', 2, 'B', '20000000-0000-0000-0000-000000052002', null, now() - interval '1 hour', null),
  ('0c', 'b_thang4', 3, 'C', '20000000-0000-0000-0000-000000052001', '40000000-0000-0000-0000-000000052001', now() - interval '2 hours', now() - interval '1 hour'),
  ('0d', 'b_huy5', 4, 'D', '20000000-0000-0000-0000-000000052001', null, now() - interval '2 hours', now() - interval '1 hour'),
  ('0f', 'b_thang4', 5, 'F', '20000000-0000-0000-0000-000000052001', '40000000-0000-0000-0000-000000052002', pg_temp.dau_thang() - 10, pg_temp.dau_thang() - 2),
  ('0e', 'b_huy5', 6, 'G', '20000000-0000-0000-0000-000000052001', null, pg_temp.dau_thang() - 10, pg_temp.dau_thang() - 2),
  ('1a', 'b_huy5', 7, 'H', '20000000-0000-0000-0000-000000052001', null, pg_temp.dau_thang() - 10, pg_temp.dau_thang() - 2),
  ('1b', 'b_thuong2', 8, 'I', '20000000-0000-0000-0000-000000052001', null, pg_temp.dau_thang() - 5, null)
) x(m, buoc, so, ten, pt, kv, tao, kt);
insert into public.ban_ghi_nhay_cam values
  ('50000000-0000-0000-0000-00000005200a', 10000000), ('50000000-0000-0000-0000-00000005200c', 20000000), ('50000000-0000-0000-0000-00000005200f', 5000000);
-- đổi giai đoạn B (để có dòng 'buoc' trong hoạt động) + bình luận của NV
update public.ban_ghi set buoc_id = pg_temp.v('b_thuong3') where id = '50000000-0000-0000-0000-00000005200b';
insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values ('50000000-0000-0000-0000-00000005200b', '20000000-0000-0000-0000-000000052002', 'Đã gọi khách');

-- ── QT, kỳ = tháng này ──
select pg_temp.la('00000000-0000-0000-0000-000000052001');
do $$ declare r jsonb; k jsonb; kt jsonb; hd jsonb; begin
  r := public.tong_quan_module('10000000-0000-0000-0000-000000052c01', pg_temp.v('crm'), pg_temp.dau_thang(), pg_temp.cuoi_thang());
  k := r -> 'ky'; kt := r -> 'ky_truoc';
  assert (k ->> 'moi')::int = 4 and (k ->> 'chot')::int = 1 and (k ->> 'thua')::int = 1 and (k ->> 'ti_le_chot')::int = 50, 'kỳ này: ' || k::text;
  assert (k ->> 'chot_gia_tri')::numeric = 20000000, 'giá trị chốt kỳ này';
  assert (kt ->> 'moi')::int = 4 and (kt ->> 'chot')::int = 1 and (kt ->> 'thua')::int = 2 and (kt ->> 'ti_le_chot')::int = 33, 'kỳ trước: ' || kt::text;
  assert (kt ->> 'chot_gia_tri')::numeric = 5000000, 'giá trị chốt kỳ trước';
  assert (kt ->> 'tu')::date = (pg_temp.dau_thang() - interval '1 month')::date and (kt ->> 'den')::date = pg_temp.dau_thang() - 1, 'kỳ trước = tháng trước: ' || kt::text;
  assert (r ->> 'mo')::int = 3 and (r ->> 'chot_thang_nay')::int = 1, 'số cũ giữ nguyên';
  -- phễu: giai đoạn thua đếm trong kỳ (1, không gồm G H tháng trước)
  assert (select (x ->> 'so')::int from jsonb_array_elements(r -> 'theo_buoc') x where x ->> 'loai' = 'huy') = 1, 'phễu thua trong kỳ 1';
  -- khu vực: 2 khu vực, Miền Nam mở 1 chốt 1 (20tr), Chưa gán mở 2, Miền Bắc không có dòng (F chốt kỳ trước)
  assert (r ->> 'so_khu_vuc')::int = 2, 'số khu vực';
  assert (select (x ->> 'mo')::int || '/' || (x ->> 'chot') || '/' || (x ->> 'gia_tri') from jsonb_array_elements(r -> 'theo_khu_vuc') x where x ->> 'ten' = 'Miền Nam') = '1/1/20000000', 'Miền Nam';
  assert (select (x ->> 'mo')::int from jsonb_array_elements(r -> 'theo_khu_vuc') x where x ->> 'ten' = 'Chưa gán khu vực') = 2, 'chưa gán khu vực 2';
  assert not exists (select 1 from jsonb_array_elements(r -> 'theo_khu_vuc') x where x ->> 'ten' = 'Miền Bắc'), 'Miền Bắc không có thẻ trong kỳ';
  -- hoạt động: 8 tạo + 1 đổi giai đoạn + 1 bình luận → lấy 10 mới nhất; có cả ba loại, không có khoá tiền
  hd := r -> 'hoat_dong_gan_day';
  assert jsonb_array_length(hd) = 10, 'đúng 10 dòng: ' || jsonb_array_length(hd);
  assert exists (select 1 from jsonb_array_elements(hd) x where x ->> 'loai' = 'binh_luan' and x ->> 'nguoi' = 'NV 52' and x ->> 'tieu_de' = 'B'), 'có bình luận của NV trên B';
  assert exists (select 1 from jsonb_array_elements(hd) x where x ->> 'loai' = 'buoc' and x ->> 'tieu_de' = 'B' and x ->> 'den_buoc' is not null), 'có dòng đổi giai đoạn B';
  assert exists (select 1 from jsonb_array_elements(hd) x where x ->> 'loai' = 'tao'), 'có dòng tạo thẻ';
  assert not exists (select 1 from jsonb_array_elements(hd) x where x::text like '%gia_tri%'), 'hoạt động không chứa tiền';
  -- kỳ 30 ngày (không tròn tháng) → kỳ trước lùi đúng 30 ngày
  r := public.tong_quan_module('10000000-0000-0000-0000-000000052c01', pg_temp.v('crm'), pg_temp.dau_thang() + 1, pg_temp.dau_thang() + 30);
  assert (r -> 'ky_truoc' ->> 'tu')::date = pg_temp.dau_thang() - 29 and (r -> 'ky_truoc' ->> 'den')::date = pg_temp.dau_thang(), 'kỳ trước 30 ngày: ' || (r -> 'ky_truoc')::text;
  -- hàm 2 tham số = tháng này
  r := public.tong_quan_module('10000000-0000-0000-0000-000000052c01', pg_temp.v('crm'));
  assert (r -> 'ky' ->> 'tu')::date = pg_temp.dau_thang() and (r -> 'ky' ->> 'chot')::int = 1 and (r ->> 'mo')::int = 3, 'hàm 2 tham số';
  -- kỳ sai
  begin perform public.tong_quan_module('10000000-0000-0000-0000-000000052c01', pg_temp.v('crm'), pg_temp.dau_thang(), pg_temp.dau_thang() - 1);
    raise exception 'LỖI: kỳ ngược vẫn chạy'; exception when invalid_parameter_value then null; end;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where ban_ghi_id = 'module:crm:tong_quan' and hanh_dong = 'XEM' and cong_ty_id = '10000000-0000-0000-0000-000000052c01') = 3, 'mỗi lần thấy tiền ghi một dòng XEM (kỳ sai bị chặn trước khi đọc)';
end $$;

-- ── NV phạm vi hẹp: chỉ thẻ B — hoạt động chỉ của B, khu vực chỉ "Chưa gán", không thấy tiền thẻ người khác ──
select pg_temp.la('00000000-0000-0000-0000-000000052002');
do $$ declare r jsonb; begin
  r := public.tong_quan_module('10000000-0000-0000-0000-000000052c01', pg_temp.v('crm'), pg_temp.dau_thang(), pg_temp.cuoi_thang());
  assert (r ->> 'mo')::int = 1 and (r -> 'ky' ->> 'moi')::int = 1 and (r -> 'ky_truoc' ->> 'chot')::int = 0, 'NV chỉ thấy B';
  assert (r -> 'ky_truoc' ->> 'chot_gia_tri') is null and (r ->> 'mo_gia_tri') is null, 'NV không thấy tiền thẻ người khác (F, A)';
  assert not exists (select 1 from jsonb_array_elements(r -> 'hoat_dong_gan_day') x where x ->> 'tieu_de' <> 'B'), 'hoạt động chỉ thẻ B';
  assert jsonb_array_length(r -> 'theo_khu_vuc') = 1 and r -> 'theo_khu_vuc' -> 0 ->> 'ten' = 'Chưa gán khu vực', 'khu vực chỉ dòng chưa gán';
end $$;
reset role;

-- ── Người ngoài → lỗi quyền ──
select pg_temp.la('00000000-0000-0000-0000-000000052003');
do $$ begin
  begin perform public.tong_quan_module('10000000-0000-0000-0000-000000052c01', pg_temp.v('crm'), pg_temp.dau_thang(), pg_temp.cuoi_thang());
    raise exception 'LỖI: người ngoài xem được'; exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
