-- Kiểm 160: báo cáo nhân viên Lead/Deal + drill, rủi ro, tổng quan tổ chức, bao_cao_module.theo_giai_doan gộp theo ma_chuan.
-- Quyền: NV phạm vi hẹp chỉ thấy thẻ mình; người HST khác bị chặn; hàm nội bộ không gọi thẳng được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001600' || x)::uuid, 'u160' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000160a01', 'h-160', 'H160'), ('30000000-0000-0000-0000-000000160a02', 'h-160b', 'H160b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000160c01', '30000000-0000-0000-0000-000000160a01', 'ct160', 'Công ty 160'),
  ('10000000-0000-0000-0000-000000160c02', '30000000-0000-0000-0000-000000160a01', 'ct160b', 'Công ty 160B');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000160c01'::uuid), ('10000000-0000-0000-0000-000000160c02')) c(id)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000160a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000160001', '10000000-0000-0000-0000-000000160c01', 'Khu Bắc');
-- QT = quản trị cả hai công ty · NB = người HST khác · NV = nhân viên công ty 1 (phạm vi hẹp)
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000160001', '30000000-0000-0000-0000-000000160a01', '00000000-0000-0000-0000-000000160001', 'Quản lý 160', '2024-01-01'),
  ('20000000-0000-0000-0000-000000160002', '30000000-0000-0000-0000-000000160a02', '00000000-0000-0000-0000-000000160002', 'Người khác', '2024-01-01'),
  ('20000000-0000-0000-0000-000000160003', '30000000-0000-0000-0000-000000160a01', '00000000-0000-0000-0000-000000160003', 'NV 160', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000160001', '10000000-0000-0000-0000-000000160c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000160001', '10000000-0000-0000-0000-000000160c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000160003', '10000000-0000-0000-0000-000000160c01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000160a01' and ma = 'crm';
insert into t select ma_chuan, id from public.module_buoc where module_id = (select v from t where k = 'crm');
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.den() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
create function pg_temp.tu() returns date language sql as $$ select pg_temp.den() - 7 $$;
-- giai đoạn "Tư vấn – khảo sát" (b2) có hạn 2 ngày
update public.module_buoc set han_ngay = 2 where id = pg_temp.v('b2');

-- Công ty 1 (kỳ = 8 ngày tới hôm nay):
-- A: lead mới, QT, Tiếp nhận, Khu Bắc        · B: lead mới đã lên Deal trong kỳ, NV, Thiết kế – báo giá
-- C: lead mới → Deal → Khách, chốt trong kỳ, QT, 20tr · D: tạo trước kỳ, thua trong kỳ, chưa giao
-- E: tạo 30 ngày trước, deal đang mở, QT, hạn mai, 50tr (đứng lâu > 14 ngày, deal sắp hạn)
-- F: lead mới 3 ngày, QT, chưa đụng tới (chưa liên hệ) · G: lead mới 2 ngày, chưa giao
-- H: lead mới 5 ngày, QT, Tư vấn (quá hạn giai đoạn 2 ngày), đã có bình luận → không tính "chưa liên hệ"
-- Công ty 2: I: lead mới, QT
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, khu_vuc_id, han_chot, tao_luc, ket_thuc_luc, chuyen_deal_luc, chuyen_khach_luc)
select ('50000000-0000-0000-0000-0000001600' || x.k)::uuid, '30000000-0000-0000-0000-000000160a01', x.ct::uuid, pg_temp.v('crm'), pg_temp.v(x.b), x.so, x.ten,
       x.pt::uuid, x.kv::uuid, x.han, now() - x.tao, case when x.kt then now() end, now() - x.cd, now() - x.ck
from (values
  ('0a', '10000000-0000-0000-0000-000000160c01', 'b1', 1, 'A', '20000000-0000-0000-0000-000000160001', '40000000-0000-0000-0000-000000160001', null::date, interval '0', false, null::interval, null::interval),
  ('0b', '10000000-0000-0000-0000-000000160c01', 'b5', 2, 'B', '20000000-0000-0000-0000-000000160003', null, null, interval '0', false, interval '0', null),
  ('0c', '10000000-0000-0000-0000-000000160c01', 'b8', 3, 'C', '20000000-0000-0000-0000-000000160001', null, null, interval '0', true, interval '0', interval '0'),
  ('0d', '10000000-0000-0000-0000-000000160c01', 'b7', 4, 'D', null, null, null, interval '30 days', true, interval '30 days', null),
  ('0e', '10000000-0000-0000-0000-000000160c01', 'b5', 5, 'E', '20000000-0000-0000-0000-000000160001', null, (now() at time zone 'Asia/Ho_Chi_Minh')::date + 1, interval '30 days', false, interval '20 days', null),
  ('0f', '10000000-0000-0000-0000-000000160c01', 'b1', 6, 'F', '20000000-0000-0000-0000-000000160001', null, null, interval '3 days', false, null, null),
  ('10', '10000000-0000-0000-0000-000000160c01', 'b1', 7, 'G', null, null, null, interval '2 days', false, null, null),
  ('11', '10000000-0000-0000-0000-000000160c01', 'b2', 8, 'H', '20000000-0000-0000-0000-000000160001', null, null, interval '5 days', false, null, null),
  ('12', '10000000-0000-0000-0000-000000160c02', 'b1', 1, 'I', '20000000-0000-0000-0000-000000160001', null, null, interval '0', false, null, null)
) x(k, ct, b, so, ten, pt, kv, han, tao, kt, cd, ck);
insert into public.ban_ghi_nhay_cam values ('50000000-0000-0000-0000-00000016000c', 20000000), ('50000000-0000-0000-0000-00000016000e', 50000000);
insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values ('50000000-0000-0000-0000-000000160011', '20000000-0000-0000-0000-000000160001', 'Đã gọi');

create function pg_temp.dong(r jsonb, khoa text, ten text) returns jsonb language sql as $$
  select x from jsonb_array_elements(r -> khoa) x where x ->> 'ten' = ten $$;
create function pg_temp.tieu_de(r jsonb) returns text language sql as $$
  select string_agg(x ->> 'tieu_de', ',' order by x ->> 'tieu_de') from jsonb_array_elements(r) x $$;

-- ── Hàm nội bộ không gọi thẳng được ──
select pg_temp.la('00000000-0000-0000-0000-000000160001');
do $$ begin
  begin perform * from public.bqt_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), 'crm', pg_temp.tu(), pg_temp.den());
    raise exception 'LỖI: gọi thẳng bqt_the được'; exception when insufficient_privilege then null; end;
end $$;

-- ── QT: nhân viên Lead/Deal ──
do $$ declare r jsonb; d jsonb; begin
  r := public.bao_cao_nhan_vien('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  d := r -> 'tong';
  assert d ->> 'lead_nhan' = '6' and d ->> 'chuyen_deal' = '2' and d ->> 'chuyen_khach' = '1' and d ->> 'chot' = '1' and d ->> 'thua' = '1', 'tổng: nhận 6 (A B C F G H), Deal 2 (B C), Khách 1, chốt 1, thua 1 — ' || d;
  assert d ->> 'dang_mo' = '6' and (d ->> 'gia_tri')::numeric = 20000000 and d ->> 'ti_le_deal' = '33' and d ->> 'ti_le_khach' = '50', 'tổng: mở 6, 20tr, L→D 33%, D→K 50% — ' || d;
  assert r -> 'nguoi' -> 0 ->> 'ten' = 'Quản lý 160', 'QT đứng đầu (chốt nhiều nhất)';
  d := pg_temp.dong(r, 'nguoi', 'Quản lý 160');
  assert d ->> 'lead_nhan' = '4' and d ->> 'chuyen_deal' = '1' and d ->> 'chot' = '1' and d ->> 'dang_mo' = '4' and d ->> 'ti_le_deal' = '25' and d ->> 'ti_le_khach' = '100', 'QT: A C F H — ' || d;
  d := pg_temp.dong(r, 'nguoi', 'NV 160');
  assert d ->> 'lead_nhan' = '1' and d ->> 'chuyen_deal' = '1' and d ->> 'ti_le_deal' = '100' and d ->> 'ti_le_khach' = '0' and d -> 'gia_tri' = 'null', 'NV: B — ' || d;
  d := pg_temp.dong(r, 'nguoi', 'Chưa giao');
  assert d -> 'id' = 'null' and d ->> 'lead_nhan' = '1' and d ->> 'thua' = '1', 'chưa giao: G, D — ' || d;
  assert (r ->> 'xem_tien')::boolean, 'QT thấy tiền';

  -- drill
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'chuyen_deal');
  assert r ->> 'so_the' = '2' and pg_temp.tieu_de(r -> 'the') = 'B,C', 'drill chuyển Deal: B, C';
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'lead_nhan', 'chua_giao');
  assert pg_temp.tieu_de(r -> 'the') = 'G', 'drill nhận của "chưa giao": G';
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'chot', '20000000-0000-0000-0000-000000160001');
  assert pg_temp.tieu_de(r -> 'the') = 'C' and (r -> 'the' -> 0 ->> 'gia_tri')::numeric = 20000000 and r -> 'the' -> 0 ->> 'buoc' = 'Khách mới', 'drill chốt của QT: C 20tr';
  begin perform public.bao_cao_ds_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'xoa_het');
    raise exception 'LỖI: chỉ số lạ mà chạy được'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.bao_cao_nhan_vien('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.den() - 366, pg_temp.den());
    raise exception 'LỖI: kỳ 367 ngày mà chạy được'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;

-- ── QT: rủi ro ──
do $$ declare r jsonb; begin
  r := public.bao_cao_rui_ro('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'));
  assert pg_temp.tieu_de(r -> 'dung_lau') = 'E,H' and r -> 'dung_lau' -> 0 ->> 'tieu_de' = 'E', 'đứng lâu: E (30 > 14 ngày) trước, H (5 > hạn giai đoạn 2) — ' || (r -> 'dung_lau');
  assert (select x ->> 'nguong' from jsonb_array_elements(r -> 'dung_lau') x where x ->> 'tieu_de' = 'H') = '2', 'H: ngưỡng theo han_ngay = 2';
  assert pg_temp.tieu_de(r -> 'deal_sap_han') = 'E' and (r -> 'deal_sap_han' -> 0 ->> 'gia_tri')::numeric = 50000000, 'deal sắp hạn: E 50tr';
  assert pg_temp.tieu_de(r -> 'chua_giao') = 'G', 'chưa giao: G';
  assert pg_temp.tieu_de(r -> 'chua_lien_he') = 'F', 'chưa liên hệ: F (A mới tạo, H đã bình luận)';
  r := public.bao_cao_rui_ro('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), 14, 3, 60000000);
  assert jsonb_array_length(r -> 'deal_sap_han') = 0, 'ngưỡng 60tr: không deal nào';
  begin perform public.bao_cao_rui_ro('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), 0);
    raise exception 'LỖI: 0 ngày mà chạy được'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;

-- ── QT: tổng quan tổ chức (hai công ty) ──
do $$ declare r jsonb; begin
  r := public.bao_cao_to_chuc(pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert jsonb_array_length(r -> 'cong_ty') = 2, 'hai công ty';
  assert pg_temp.dong(r, 'cong_ty', 'Công ty 160') ->> 'lead_nhan' = '6' and pg_temp.dong(r, 'cong_ty', 'Công ty 160B') ->> 'lead_nhan' = '1', 'mỗi công ty số nhận riêng';
  assert r -> 'tong' ->> 'lead_nhan' = '7' and (r -> 'tong' ->> 'gia_tri')::numeric = 20000000, 'tổng: 7 lead, 20tr';
  assert r -> 'pheu' ->> 'lead_nhan' = '7' and r -> 'pheu' ->> 'len_deal' = '2' and r -> 'pheu' ->> 'len_khach' = '1', 'phễu 7 → 2 → 1';
  assert r -> 'dang_mo_theo_nhom' ->> 'lead' = '5' and r -> 'dang_mo_theo_nhom' ->> 'deal' = '2', 'đang mở: lead 5 (A F G H I), deal 2 (B E)';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = 'module:crm:to_chuc' and hanh_dong = 'XEM' and cong_ty_id = '10000000-0000-0000-0000-000000160c01'), 'xem tiền tổ chức ghi nhật ký';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = 'module:crm:rui_ro' and hanh_dong = 'XEM'), 'xem tiền rủi ro ghi nhật ký';
end $$;

-- ── NV phạm vi hẹp: chỉ B ──
select pg_temp.la('00000000-0000-0000-0000-000000160003');
do $$ declare r jsonb; begin
  r := public.bao_cao_nhan_vien('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert r -> 'tong' ->> 'lead_nhan' = '1' and jsonb_array_length(r -> 'nguoi') = 1 and r -> 'tong' -> 'gia_tri' = 'null', 'NV: chỉ B — ' || r;
  r := public.bao_cao_ds_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'lead_nhan', '20000000-0000-0000-0000-000000160001');
  assert r ->> 'so_the' = '0', 'NV drill thẻ của QT: không thấy';
  r := public.bao_cao_rui_ro('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'));
  assert jsonb_array_length(r -> 'dung_lau') + jsonb_array_length(r -> 'deal_sap_han') + jsonb_array_length(r -> 'chua_giao') + jsonb_array_length(r -> 'chua_lien_he') = 0, 'NV: không thấy rủi ro thẻ người khác';
  r := public.bao_cao_to_chuc(pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert jsonb_array_length(r -> 'cong_ty') = 1 and r -> 'tong' ->> 'lead_nhan' = '1', 'NV: chỉ công ty mình, chỉ B';
  begin perform public.bao_cao_nhan_vien('10000000-0000-0000-0000-000000160c02', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
    raise exception 'LỖI: NV xem công ty không thuộc'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Người HST khác → lỗi quyền ở mọi hàm ──
select pg_temp.la('00000000-0000-0000-0000-000000160002');
do $$ begin
  begin perform public.bao_cao_nhan_vien('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den()); raise exception 'LỖI: nhân viên';
    exception when insufficient_privilege then null; end;
  begin perform public.bao_cao_ds_the('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den(), 'chot'); raise exception 'LỖI: drill';
    exception when insufficient_privilege then null; end;
  begin perform public.bao_cao_rui_ro('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm')); raise exception 'LỖI: rủi ro';
    exception when insufficient_privilege then null; end;
  begin perform public.bao_cao_to_chuc(pg_temp.v('crm'), pg_temp.tu(), pg_temp.den()); raise exception 'LỖI: tổ chức';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Pipeline riêng của Khu Bắc: bước cùng ma_chuan gộp chung một dòng theo_giai_doan, tên theo pipeline mặc định ──
insert into public.module_pipeline (id, module_id, he_sinh_thai_id, cong_ty_id, khu_vuc_id, ten) values
  ('70000000-0000-0000-0000-000000160001', pg_temp.v('crm'), '30000000-0000-0000-0000-000000160a01', '10000000-0000-0000-0000-000000160c01', '40000000-0000-0000-0000-000000160001', 'Pipeline Bắc');
insert into public.module_buoc (id, module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, nhom, ma_chuan) values
  ('70000000-0000-0000-0000-000000160b01', pg_temp.v('crm'), '30000000-0000-0000-0000-000000160a01', '70000000-0000-0000-0000-000000160001', 'Tiếp nhận Bắc', 'bat_dau', 1, 'lead', 'b1'),
  ('70000000-0000-0000-0000-000000160b05', pg_temp.v('crm'), '30000000-0000-0000-0000-000000160a01', '70000000-0000-0000-0000-000000160001', 'Báo giá Bắc', 'thuong', 2, 'deal', 'b5');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, khu_vuc_id, chuyen_deal_luc)
values ('50000000-0000-0000-0000-000000160013', '30000000-0000-0000-0000-000000160a01', '10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'),
        '70000000-0000-0000-0000-000000160b05', 9, 'J', '20000000-0000-0000-0000-000000160001', '40000000-0000-0000-0000-000000160001', now());
select pg_temp.la('00000000-0000-0000-0000-000000160001');
do $$ declare r jsonb; d jsonb; begin
  assert (select buoc_id from public.ban_ghi where tieu_de = 'J' and cong_ty_id = '10000000-0000-0000-0000-000000160c01') = '70000000-0000-0000-0000-000000160b05', 'J nằm ở pipeline Bắc';
  r := public.bao_cao_module('10000000-0000-0000-0000-000000160c01', pg_temp.v('crm'), pg_temp.tu(), pg_temp.den());
  assert r -> 'theo_giai_doan' -> 0 ->> 'ten' = 'Tiếp nhận', 'giai đoạn xếp theo thứ tự pipeline mặc định';
  d := pg_temp.dong(r, 'theo_giai_doan', 'Thiết kế – báo giá');
  assert d ->> 'id' = 'b5' and d ->> 'dang_mo' = '3', 'b5 gộp B, E (mặc định) + J (Bắc) — ' || d;
  assert pg_temp.dong(r, 'theo_giai_doan', 'Báo giá Bắc') is null, 'không tách dòng theo tên pipeline khu vực';
  assert pg_temp.dong(r, 'theo_giai_doan', 'Khách mới') ->> 'chot' = '1', 'Khách mới: C chốt';
  assert r -> 'theo_nguoi' -> 0 ? 'thu_tu' = false, 'các nhóm cũ không thêm khoá';
end $$;
reset role;
rollback;
