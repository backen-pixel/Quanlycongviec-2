-- Kiểm 356 (PII-3): nhật ký thẻ không còn chứa tieu_de / mo_ta (tên khách, SĐT) cho người chỉ có nhat_ky.xem; giá trị cũ / mới nằm ở
-- nhat_ky_ban_ghi_noi_dung (client không SELECT), đọc qua lich_su_ban_ghi (đòi quyền xem thẻ); dòng nhật ký cũ được chuyển, chạy lại = 0. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 QA quản trị A (tạo / sửa thẻ) · 02 NK chỉ có nhat_ky.xem · 03 XT chỉ có crm.xem (cả công ty) · 04 NV nhân viên thường (crm.xem phạm vi tham_gia)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000056a' || lpad(n::text, 2, '0'))::uuid, 'u56a' || n || '@t.local' from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000056a01', 'h-356a', 'H56a');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000056a01', '30000000-0000-0000-0000-000000056a01', 'A56', 'A56');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000056a01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000056a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.vai_tro (he_sinh_thai_id, ma, ten) values
  ('30000000-0000-0000-0000-000000056a01', 'chi_nhat_ky', 'Chỉ nhật ký'), ('30000000-0000-0000-0000-000000056a01', 'chi_xem_the', 'Chỉ xem thẻ');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen) values
  ('30000000-0000-0000-0000-000000056a01', 'chi_nhat_ky', 'nhat_ky.xem'),
  ('30000000-0000-0000-0000-000000056a01', 'chi_xem_the', 'crm.xem');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000056a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000056a01',
       ('00000000-0000-0000-0000-000000056a' || lpad(n::text, 2, '0'))::uuid, '56a-' || n, '2024-01-01' from generate_series(1, 4) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000056a01', '10000000-0000-0000-0000-000000056a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000056a02', '10000000-0000-0000-0000-000000056a01', 'chi_nhat_ky', '2024-01-01'),
  ('20000000-0000-0000-0000-000000056a03', '10000000-0000-0000-0000-000000056a01', 'chi_xem_the', '2024-01-01'),
  ('20000000-0000-0000-0000-000000056a04', '10000000-0000-0000-0000-000000056a01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000056a01' and ma = 'crm';

-- QA tạo thẻ lead mang tên + SĐT khách, rồi sửa tiêu đề
select pg_temp.la('00000000-0000-0000-0000-000000056a01');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000056a01', pg_temp.v('crm'),
        '{"tieu_de": "Nguyễn Văn Bí 0912345678", "mo_ta": "Khách hẹn gặp ở Cầu Giấy"}');
  insert into t values ('the', v);
  perform public.sua_ban_ghi(v, '{"tieu_de": "Nguyễn Văn Bí chốt 0912345678", "mo_ta": "Khách hẹn gặp ở Cầu Giấy", "uu_tien": "cao"}');
end $$;
reset role;

-- ═════════════ nhat_ky không còn nội dung thẻ; còn tên cột + các cột khác ═════════════
do $$ declare r record; begin
  assert not exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and (truoc ?| array['tieu_de', 'mo_ta'] or sau ?| array['tieu_de', 'mo_ta'])),
    'PII-3: nhat_ky bang ban_ghi còn khoá tieu_de / mo_ta';
  assert not exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and (coalesce(truoc::text, '') || coalesce(sau::text, '')) ~ '(Bí|0912345678|Cầu Giấy)'),
    'PII-3: nhat_ky còn chữ của tiêu đề / mô tả';
  select * into r from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('the')::text and hanh_dong = 'INSERT';
  assert r.sau -> 'cot_doi_noi_dung' ? 'tieu_de' and r.sau -> 'cot_doi_noi_dung' ? 'mo_ta', 'INSERT: nhat_ky ghi tên cột nội dung';
  assert r.sau ->> 'buoc_id' is not null and r.sau ->> 'uu_tien' = 'thuong', 'INSERT: cột khác vẫn có giá trị trong nhat_ky';
  select * into r from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('the')::text and hanh_dong = 'UPDATE';
  assert r.sau -> 'cot_doi_noi_dung' = '["tieu_de"]'::jsonb, 'UPDATE: chỉ tieu_de đổi, thấy ' || (r.sau -> 'cot_doi_noi_dung')::text;
  assert r.sau ->> 'uu_tien' = 'cao' and r.truoc ->> 'uu_tien' = 'thuong', 'UPDATE: cột khác vẫn trước / sau';
  -- giá trị nằm ở bảng mới
  assert (select count(*) from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = pg_temp.v('the')) = 2, 'bảng nội dung có 2 dòng (INSERT, UPDATE)';
  assert exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c join public.nhat_ky n on n.id = c.nhat_ky_id
                 where n.hanh_dong = 'UPDATE' and c.truoc ->> 'tieu_de' = 'Nguyễn Văn Bí 0912345678' and c.sau ->> 'tieu_de' = 'Nguyễn Văn Bí chốt 0912345678'), 'UPDATE: tiêu đề trước / sau ở bảng nội dung';
  assert exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c join public.nhat_ky n on n.id = c.nhat_ky_id
                 where n.hanh_dong = 'INSERT' and c.truoc is null and c.sau ->> 'mo_ta' = 'Khách hẹn gặp ở Cầu Giấy'), 'INSERT: mô tả ở bảng nội dung';
end $$;

-- ═════════════ NK: có nhat_ky.xem, không xem được thẻ CRM → không thấy tiêu đề ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000056a02');
do $$ declare n int; begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('the'), 'xem'), 'NK không xem được thẻ';
  select count(*) into n from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('the')::text;
  assert n = 2, 'NK đọc được nhật ký thẻ (thấy ' || n || ' dòng)';
  assert not exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and (coalesce(truoc::text, '') || coalesce(sau::text, '')) ~ '(Bí|0912345678|Cầu Giấy)'),
    'PII-3: NK thấy chữ của tiêu đề / mô tả trong nhat_ky';
  assert not has_table_privilege('authenticated', 'public.nhat_ky_ban_ghi_noi_dung', 'select'), 'client SELECT được nhat_ky_ban_ghi_noi_dung';
  begin perform count(*) from public.nhat_ky_ban_ghi_noi_dung; raise exception 'LỖI: NK đọc thẳng bảng nội dung';
  exception when insufficient_privilege then null; end;
  begin perform public.lich_su_ban_ghi(pg_temp.v('the')); raise exception 'LỖI: NK đọc được lich_su_ban_ghi';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ═════════════ NV (không dính thẻ) 42501; XT (xem được thẻ) đọc lich_su_ban_ghi có giá trị ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000056a04');
do $$ begin
  begin perform public.lich_su_ban_ghi(pg_temp.v('the')); raise exception 'LỖI: NV đọc được lịch sử thẻ không dính';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000056a03');
do $$ declare r jsonb; begin
  r := public.lich_su_ban_ghi(pg_temp.v('the'));
  assert jsonb_array_length(r) = 2, 'XT: lịch sử 2 dòng';
  assert r -> 0 ->> 'hanh_dong' = 'UPDATE' and r -> 1 ->> 'hanh_dong' = 'INSERT', 'mới → cũ';
  assert r -> 0 -> 'noi_dung_truoc' ->> 'tieu_de' = 'Nguyễn Văn Bí 0912345678' and r -> 0 -> 'noi_dung_sau' ->> 'tieu_de' = 'Nguyễn Văn Bí chốt 0912345678',
    'XT: thấy tiêu đề cũ / mới';
  assert r -> 1 -> 'noi_dung_sau' ->> 'mo_ta' = 'Khách hẹn gặp ở Cầu Giấy', 'XT: thấy mô tả lúc tạo';
  assert r -> 0 ->> 'nguoi' = '56a-1', 'tên người sửa';
end $$;
reset role;

-- ═════════════ Dữ liệu cũ: dựng dòng như trước 356 rồi chạy khối chuyển ═════════════
insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id) values
  (null, 'ban_ghi', pg_temp.v('the')::text, 'UPDATE',
   '{"tieu_de": "Cũ Lan 0911111111", "mo_ta": "mô tả cũ", "buoc_id": "0b000000-0000-0000-0000-000000000001", "doi_tac_id": null}',
   '{"tieu_de": "Mới Lan 0911111111", "mo_ta": "mô tả cũ", "buoc_id": "0b000000-0000-0000-0000-000000000002", "doi_tac_id": null}',
   '10000000-0000-0000-0000-000000056a01', '30000000-0000-0000-0000-000000056a01');
do $$ declare n bigint; begin
  n := public.chuyen_nhat_ky_ban_ghi_cu();
  assert n = 1, 'chuyển nhật ký cũ: số dòng ' || n;
  assert not exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and (truoc ?| array['tieu_de', 'mo_ta'] or sau ?| array['tieu_de', 'mo_ta'])), 'còn khoá nội dung sau khi chuyển';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and truoc ->> 'buoc_id' = '0b000000-0000-0000-0000-000000000001' and sau ->> 'buoc_id' = '0b000000-0000-0000-0000-000000000002' and sau -> 'cot_doi_noi_dung' = '["tieu_de"]'::jsonb),
    'dòng cũ: cột khác còn, có tên cột đổi';
  assert exists (select 1 from public.nhat_ky_ban_ghi_noi_dung where truoc ->> 'tieu_de' = 'Cũ Lan 0911111111' and sau ->> 'tieu_de' = 'Mới Lan 0911111111'
                 and truoc ->> 'mo_ta' = 'mô tả cũ'), 'giá trị cũ đã chuyển, không mất';
  assert public.chuyen_nhat_ky_ban_ghi_cu() = 0, 'chạy lại không chuyển thêm';
  assert (select count(*) from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = pg_temp.v('the')) = 3, 'tổng 3 dòng nội dung';
  assert not has_function_privilege('authenticated', 'public.chuyen_nhat_ky_ban_ghi_cu()', 'execute')
    and not has_function_privilege('anon', 'public.chuyen_nhat_ky_ban_ghi_cu()', 'execute'), 'hàm chuyển phải là nội bộ';
  assert has_function_privilege('authenticated', 'public.lich_su_ban_ghi(uuid)', 'execute')
    and not has_function_privilege('anon', 'public.lich_su_ban_ghi(uuid)', 'execute'), 'lich_su_ban_ghi: authenticated có, anon không';
end $$;

rollback;
