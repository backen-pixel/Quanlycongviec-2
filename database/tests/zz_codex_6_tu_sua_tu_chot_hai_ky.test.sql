-- Kiểm chứng CHẶN 6 (Codex hậu kiểm PR #25, adbfb16): lỗ tách nhiệm không cần thông đồng.
-- Kịch bản: nhân sự R vào 01/11/2026 (không có phiếu 09–10/2026); E mới vào 01/10/2026 (không có phiếu 09).
--   R sửa lương E 20 → 30 triệu → Tính 09 và 10 → R tự chốt 09 → R tự chốt 10.
-- Luật (050 LUONG-4): người chốt không được là người đã sửa lương của người có phiếu trong kỳ (trừ quản trị HST).
-- ĐÚNG: R chốt kỳ 10 phải bị từ chối 42501 "Người chốt phải khác người đã sửa lương / phiếu trong kỳ".
-- Ghi chú thời gian: cả test chạy trong MỘT giao dịch nên now() bằng nhau ở mọi bước; ngoài đời các bước nối tiếp nhau
--   (sửa lương xảy ra TRƯỚC lần chốt 09). Để dựng đúng thứ tự thời gian đó, dòng nhat_ky_tien của lần sửa được lùi 1 giờ
--   (giả lập "R sửa lương 1 giờ trước khi Tính / Chốt"); không đổi dữ liệu nào khác. ROLLBACK.
begin;

-- 595 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
-- mỗi lần gọi một request_id mới, version = bản hiện tại (đọc bỏ qua RLS). Luật cũ được kiểm y như trước. (T-454: chép từ 050_chot_ky_kiem_nguon cho test 350 / zz_codex_*; chỉ đổi cách gọi, không đổi điều kiện kiểm.)
create function pg_temp.k7_vk(p_ky uuid) returns int language sql security definer as $k7$ select version from public.ky_luong where id = p_ky $k7$;
create function pg_temp.k7_vkt(p_ct uuid, p_thang date) returns int language sql security definer as $k7$
  select version from public.ky_luong where cong_ty_id = p_ct and thang = date_trunc('month', p_thang)::date $k7$;
create function pg_temp.k7_vp(p_id uuid) returns int language sql security definer as $k7$ select version from public.phieu_luong where id = p_id $k7$;
create function pg_temp.tinh_ky_luong(p_ct uuid, p_thang date, p_lay boolean default false) returns uuid language sql as $k7$
  select (public.tinh_ky_luong(gen_random_uuid(), p_ct, p_thang, pg_temp.k7_vkt(p_ct, p_thang), p_lay) ->> 'id')::uuid $k7$;
create function pg_temp.sua_phieu_luong(p_id uuid, p_du jsonb) returns void language plpgsql as $k7$
begin perform public.sua_phieu_luong(gen_random_uuid(), p_id, pg_temp.k7_vp(p_id), p_du); end $k7$;
create function pg_temp.chot_ky_luong(p_ky uuid) returns void language plpgsql as $k7$
begin perform public.chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky)); end $k7$;
create function pg_temp.mo_chot_ky_luong(p_ky uuid, p_ly_do text) returns void language plpgsql as $k7$
begin perform public.mo_chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky), p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
create function pg_temp.kyj(p_thang date) returns jsonb language sql as $$
  select public.xem_ky_luong('10000000-0000-0000-0000-0000000c0601', p_thang)
$$;
create function pg_temp.ky(p_thang date) returns uuid language sql as $$ select (pg_temp.kyj(p_thang) -> 'ky' ->> 'id')::uuid $$;

-- 01 QH quản trị HST (không thao tác) · 02 R nhân sự A vào 01/11/2026 · 03 Y nhân viên A từ 2020 · 04 E nhân viên A vào 01/10/2026
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000c06' || lpad(n::text, 2, '0'))::uuid, 'c6-' || n || '@t.local'
  from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000c0601', 'h-c6', 'HC6');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-0000000c0601', '30000000-0000-0000-0000-0000000c0601', 'AC6', 'AC6', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000c06' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-0000000c0601',
       ('00000000-0000-0000-0000-0000000c06' || lpad(n::text, 2, '0'))::uuid, 'c6-' || n,
       case n when 2 then date '2026-11-01' when 4 then date '2026-10-01' else date '2020-01-01' end
from generate_series(1, 4) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-0000000c0601', '20000000-0000-0000-0000-0000000c0601');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-0000000c0601', '10000000-0000-0000-0000-0000000c0601', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-0000000c0602', '10000000-0000-0000-0000-0000000c0601', 'nhan_su', '2026-11-01'),
  ('20000000-0000-0000-0000-0000000c0603', '10000000-0000-0000-0000-0000000c0601', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-0000000c0604', '10000000-0000-0000-0000-0000000c0601', 'nhan_vien', '2026-10-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-0000000c0601', 30000000, 30000000),
  ('20000000-0000-0000-0000-0000000c0603', 15000000, 15000000),
  ('20000000-0000-0000-0000-0000000c0604', 20000000, 20000000);   -- E: lương 20 triệu lúc nhận việc

-- ═════════════ B1. R sửa lương E 20 → 30 triệu (thao tác được phép: R là nhân sự, E là người khác) ═════════════
select pg_temp.la('00000000-0000-0000-0000-0000000c0602');
do $$ begin
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-0000000c0604', '{"luong": 30000000}');
end $$;
reset role;
-- dựng thứ tự thời gian thật: lần sửa xảy ra 1 giờ trước các bước sau
insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 587: dựng dữ liệu thử (giao dịch rollback)
update public.nhat_ky_tien set luc = now() - interval '1 hour'
where nhan_vien_id = '20000000-0000-0000-0000-0000000c0604' and cot = 'luong' and nguoi_nv = '20000000-0000-0000-0000-0000000c0602';
delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
do $$ begin
  assert (select count(*) from public.nhat_ky_tien where nguoi_nv = '20000000-0000-0000-0000-0000000c0602'
          and nhan_vien_id = '20000000-0000-0000-0000-0000000c0604' and cot = 'luong' and truoc = '20000000' and sau = '30000000') = 1,
         'B1: nhật ký ghi R sửa lương E 20 → 30 triệu';
end $$;

-- ═════════════ B2. R Tính kỳ 09 và kỳ 10; đối chứng: R chốt thẳng kỳ 10 bị chặn ═════════════
select pg_temp.la('00000000-0000-0000-0000-0000000c0602');
do $$ declare v_ph jsonb; begin
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c0601', '2026-09-01');
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-0000000c0601', '2026-10-01');
  -- kỳ 09: chỉ QH, Y (E vào 01/10, R vào 01/11 → không có phiếu)
  assert not exists (select 1 from jsonb_array_elements(pg_temp.kyj('2026-09-01') -> 'phieu') x
                     where x ->> 'nhan_vien_id' in ('20000000-0000-0000-0000-0000000c0602', '20000000-0000-0000-0000-0000000c0604')),
         'B2: kỳ 09 không có phiếu của R / E';
  -- kỳ 10: E có phiếu với lương 30 triệu, R không có phiếu
  select x into v_ph from jsonb_array_elements(pg_temp.kyj('2026-10-01') -> 'phieu') x
  where x ->> 'nhan_vien_id' = '20000000-0000-0000-0000-0000000c0604';
  assert (v_ph ->> 'luong_thoa_thuan')::numeric = 30000000, 'B2: phiếu 10 của E theo lương 30 triệu, thấy ' || coalesce(v_ph ->> 'luong_thoa_thuan', 'null');
  assert not exists (select 1 from jsonb_array_elements(pg_temp.kyj('2026-10-01') -> 'phieu') x
                     where x ->> 'nhan_vien_id' = '20000000-0000-0000-0000-0000000c0602'), 'B2: kỳ 10 không có phiếu của R';
  -- đối chứng: chưa chốt 09 thì R chốt thẳng kỳ 10 → bị chặn (mốc = đầu tháng 09)
  assert pg_temp.chan(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-10-01')),
                      'Người chốt phải khác người đã sửa lương / phiếu trong kỳ'), 'B2 đối chứng: R chốt thẳng kỳ 10 phải bị chặn';
end $$;
reset role;

-- ═════════════ B3. R tự chốt kỳ 09 (R không sửa ai có phiếu 09 → chốt được, đúng luật) ═════════════
select pg_temp.la('00000000-0000-0000-0000-0000000c0602');
do $$ begin
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-09-01'));
  assert pg_temp.kyj('2026-09-01') -> 'ky' ->> 'trang_thai' = 'da_chot', 'B3: R chốt kỳ 09';
end $$;
reset role;

-- ═════════════ B4. R tự chốt kỳ 10 → ĐÚNG LUẬT phải bị từ chối 42501 ═════════════
select pg_temp.la('00000000-0000-0000-0000-0000000c0602');
do $$ declare v_chan boolean; v_k jsonb; v_luong text; begin
  v_chan := pg_temp.chan(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-10-01')),
                         'Người chốt phải khác người đã sửa lương / phiếu trong kỳ');
  v_k := pg_temp.kyj('2026-10-01');
  select x ->> 'luong_thoa_thuan' into v_luong from jsonb_array_elements(v_k -> 'phieu') x
  where x ->> 'nhan_vien_id' = '20000000-0000-0000-0000-0000000c0604';
  assert v_chan, format('CHẶN 6 TÁI HIỆN: R tự sửa lương E rồi tự chốt kỳ 10 — LỌT (trang_thai=%s, nguoi_chot_ten=%s, luong_thoa_thuan E=%s)',
                        v_k -> 'ky' ->> 'trang_thai', v_k -> 'ky' ->> 'nguoi_chot_ten', v_luong);
end $$;
reset role;

rollback;
