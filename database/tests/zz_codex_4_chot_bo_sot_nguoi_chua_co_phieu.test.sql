-- Kiểm chứng CHẶN 4 (Codex hậu kiểm PR #25, commit adbfb16): chot_ky_luong bỏ sót người vừa đủ điều kiện nhận lương.
-- Kịch bản (giá trị cụ thể, chỉ dùng thao tác được phép bình thường):
--   X có vị trí (thanh_vien) ở công ty từ 01/11/2026, ngày vào ban đầu 01/11/2026.
--   1. Nhân sự NSB sửa hồ sơ X, nhập nhầm ngày vào 01/12/2026 (UPDATE nhan_vien bằng vai authenticated = đường PATCH /nhan-vien/:id).
--   2. NSB bấm Tính tháng 11/2026 → X không có phiếu (ngày vào sau cuối tháng).
--   3. NSB sửa lại ngày vào X thành 16/11/2026 (nhat_ky_tien có dòng ngay_vao 2026-12-01 → 2026-11-16, sau lần tính).
--   4. Quản trị HST bấm Chốt (không Tính lại).
-- Đúng luật (LUONG-3: dữ liệu nguồn đổi sau lần tính → phải Tính lại trước khi chốt; chú thích 050 ghi rõ "ngày vào"):
--   chốt phải bị từ chối, HOẶC kỳ đã chốt phải có phiếu của X. Chốt được mà thiếu phiếu X = lỗi có thật.
-- Trong một giao dịch now() không đổi → dịch nhật ký cũ lùi 3 giờ và tinh_luc lùi 1 giờ (như 050_chot_ky_kiem_nguon). ROLLBACK.
begin;

-- 367 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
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
create function pg_temp.ky(p_thang date) returns uuid language sql as $$
  select (public.xem_ky_luong('10000000-0000-0000-0000-000000c04d01', p_thang) -> 'ky' ->> 'id')::uuid
$$;
-- thử chốt: null = chốt được; ngược lại 'SQLSTATE: thông báo'
create function pg_temp.thu_chot(p_ky uuid) returns text language plpgsql as $$
begin
  perform pg_temp.chot_ky_luong(p_ky);
  return null;
exception when others then
  return sqlstate || ': ' || sqlerrm;
end $$;
create function pg_temp.cu() returns void language plpgsql as $$
begin
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 359: dựng dữ liệu thử (giao dịch rollback) cần sửa nhật ký
  update public.nhat_ky set luc = now() - interval '3 hours';
  update public.nhat_ky_tien set luc = now() - interval '3 hours';
  delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
end $$;

-- 01 QH quản trị HST (có phiếu, miễn tách nhiệm, KHÔNG miễn kiểm nguồn) · 02 NSB nhân sự · 03 X nhân viên vào 01/11/2026
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000c04d' || lpad(n::text, 2, '0'))::uuid, 'u4c' || n || '@t.local'
  from generate_series(1, 2) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000c04d01', 'h-c04', 'HC04');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000c04d01', '30000000-0000-0000-0000-000000c04d01', 'C04', 'C04', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000c04d01', '30000000-0000-0000-0000-000000c04d01', '00000000-0000-0000-0000-000000c04d01', 'c4-QH', '2020-01-01'),
  ('20000000-0000-0000-0000-000000c04d02', '30000000-0000-0000-0000-000000c04d01', '00000000-0000-0000-0000-000000c04d02', 'c4-NSB', '2020-01-01'),
  ('20000000-0000-0000-0000-000000c04d03', '30000000-0000-0000-0000-000000c04d01', null, 'c4-X', '2026-11-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000c04d01', '20000000-0000-0000-0000-000000c04d01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000c04d01', '10000000-0000-0000-0000-000000c04d01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000c04d02', '10000000-0000-0000-0000-000000c04d01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000c04d03', '10000000-0000-0000-0000-000000c04d01', 'nhan_vien', '2026-11-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000c04d01', 30000000, 30000000), ('20000000-0000-0000-0000-000000c04d03', 15000000, 15000000);

-- ═════ 1. NSB nhập nhầm ngày vào của X thành 01/12/2026 (thao tác client được phép) ═════
select pg_temp.la('00000000-0000-0000-0000-000000c04d02');
do $$ declare v_so int; begin
  update public.nhan_vien set ngay_vao = '2026-12-01' where id = '20000000-0000-0000-0000-000000c04d03';
  get diagnostics v_so = row_count;
  assert v_so = 1, '4-tiền đề: nhân sự sửa được ngày vào của X bằng UPDATE trực tiếp (vai authenticated)';
end $$;
reset role;
select pg_temp.cu();

-- ═════ 2. NSB Tính tháng 11/2026 → X không có phiếu ═════
select pg_temp.la('00000000-0000-0000-0000-000000c04d02');
do $$ begin perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000c04d01', '2026-11-01'); end $$;
reset role;
update public.ky_luong set tinh_luc = now() - interval '1 hour'
where cong_ty_id = '10000000-0000-0000-0000-000000c04d01' and thang = '2026-11-01';
do $$ begin
  assert not exists (select 1 from public.phieu_luong p join public.ky_luong k on k.id = p.ky_luong_id
                     where k.cong_ty_id = '10000000-0000-0000-0000-000000c04d01' and k.thang = '2026-11-01'
                       and p.nhan_vien_id = '20000000-0000-0000-0000-000000c04d03'),
         '4-tiền đề: lần tính với ngày vào 01/12 không có phiếu X';
end $$;

-- ═════ 3. NSB sửa lại ngày vào X thành 16/11/2026 (sau lần tính) ═════
select pg_temp.la('00000000-0000-0000-0000-000000c04d02');
do $$ declare v_so int; begin
  update public.nhan_vien set ngay_vao = '2026-11-16' where id = '20000000-0000-0000-0000-000000c04d03';
  get diagnostics v_so = row_count;
  assert v_so = 1, '4-tiền đề: nhân sự sửa lại được ngày vào X';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky_tien t join public.ky_luong k
                   on k.cong_ty_id = '10000000-0000-0000-0000-000000c04d01' and k.thang = '2026-11-01'
                 where t.nhan_vien_id = '20000000-0000-0000-0000-000000c04d03' and t.cot = 'ngay_vao'
                   and t.truoc = '2026-12-01' and t.sau = '2026-11-16' and t.luc > k.tinh_luc),
         '4-tiền đề: nhat_ky_tien có dòng đổi ngày vào X sau lần tính';
end $$;

-- ═════ 4. Quản trị HST bấm Chốt, không Tính lại ═════
select pg_temp.la('00000000-0000-0000-0000-000000c04d01');
do $$ begin
  perform set_config('t4.loi_chot', coalesce(pg_temp.thu_chot(pg_temp.ky('2026-11-01')), ''), true);
end $$;
reset role;
do $$ declare v_loi text := nullif(current_setting('t4.loi_chot'), ''); v_tt text; v_so int; v_x boolean; begin
  select k.trang_thai, (select count(*) from public.phieu_luong p where p.ky_luong_id = k.id),
         exists (select 1 from public.phieu_luong p where p.ky_luong_id = k.id and p.nhan_vien_id = '20000000-0000-0000-0000-000000c04d03')
    into v_tt, v_so, v_x
  from public.ky_luong k where k.cong_ty_id = '10000000-0000-0000-0000-000000c04d01' and k.thang = '2026-11-01';
  assert (v_loi is not null and v_loi not like '42501%') or (v_tt = 'da_chot' and v_x),
         format('4: CHỐT ĐƯỢC kỳ 11/2026 mà THIẾU phiếu X (ngày vào sửa 01/12 → 16/11 sau lần tính) — trạng thái kỳ=%s, số phiếu=%s, X có phiếu=%s, lỗi chốt=%s',
                v_tt, v_so, v_x, coalesce(v_loi, '(không có — chốt thành công)'));
end $$;

-- ═════ 5. (bản đã sửa, chốt bị từ chối ở bước 4) Tính lại → X có phiếu 13 công (16–30/11, lịch T2–T7) → chốt được ═════
select pg_temp.la('00000000-0000-0000-0000-000000c04d02');
do $$ begin
  if nullif(current_setting('t4.loi_chot'), '') is not null then
    perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000c04d01', '2026-11-01');
  end if;
end $$;
reset role;
do $$ begin
  assert (select p.cong_lam_viec from public.phieu_luong p join public.ky_luong k on k.id = p.ky_luong_id
          where k.cong_ty_id = '10000000-0000-0000-0000-000000c04d01' and k.thang = '2026-11-01'
            and p.nhan_vien_id = '20000000-0000-0000-0000-000000c04d03') = 13,
         '4: tính lại có phiếu X 13 công';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000c04d01');
do $$ begin
  if nullif(current_setting('t4.loi_chot'), '') is not null then
    assert pg_temp.thu_chot(pg_temp.ky('2026-11-01')) is null, '4: sau khi tính lại thì chốt được';
  end if;
end $$;
reset role;

rollback;
