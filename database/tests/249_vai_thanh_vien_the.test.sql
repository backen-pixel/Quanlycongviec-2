-- Kiểm 249: luu_thanh_vien_the (thêm nhiều người kèm vai, đổi vai, bỏ, báo người mới, chặn vai sai / người công ty khác / người không có quyền),
--   trigger giữ vai khi hàm giao việc upsert 'tham_gia', @Tất cả gồm Giám sát, QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- HST A: QT quản trị HST + CT1; NV1, NV2 nhân viên CT1; NV3 nhân viên CT2 (cùng HST, công ty khác). HST B: NGOAI.
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002490' || x)::uuid, 'u249' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000249a01', 'h-249', 'H249'), ('30000000-0000-0000-0000-000000249a02', 'h-249b', 'H249B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000249c01', '30000000-0000-0000-0000-000000249a01', 'ct249', 'Công ty 249'),
  ('10000000-0000-0000-0000-000000249c02', '30000000-0000-0000-0000-000000249a01', 'ct249b', 'Công ty 249B'),
  ('10000000-0000-0000-0000-000000249c09', '30000000-0000-0000-0000-000000249a02', 'ct249x', 'Công ty HST khác');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id in ('10000000-0000-0000-0000-000000249c01', '10000000-0000-0000-0000-000000249c02', '10000000-0000-0000-0000-000000249c09') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002490' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000249a02' else '30000000-0000-0000-0000-000000249a01' end::uuid,
       ('00000000-0000-0000-0000-0000002490' || x)::uuid, 'NV 249-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000249001', '10000000-0000-0000-0000-000000249c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000249002', '10000000-0000-0000-0000-000000249c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000249003', '10000000-0000-0000-0000-000000249c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000249004', '10000000-0000-0000-0000-000000249c02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000249005', '10000000-0000-0000-0000-000000249c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000249a01', '20000000-0000-0000-0000-000000249001'), ('30000000-0000-0000-0000-000000249a02', '20000000-0000-0000-0000-000000249005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct1', '10000000-0000-0000-0000-000000249c01'), ('qt', '20000000-0000-0000-0000-000000249001'),
  ('nv1', '20000000-0000-0000-0000-000000249002'), ('nv2', '20000000-0000-0000-0000-000000249003'), ('nv3', '20000000-0000-0000-0000-000000249004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000249a01' and ma = 'crm';

do $$ begin
  assert not has_function_privilege('anon', 'public.luu_thanh_vien_the(uuid, jsonb, uuid[])', 'execute'), 'anon không gọi được';
  assert has_function_privilege('authenticated', 'public.luu_thanh_vien_the(uuid, jsonb, uuid[])', 'execute'), 'authenticated gọi được';
  assert not has_function_privilege('authenticated', 'public.giu_vai_thanh_vien()', 'execute'), 'hàm trigger đóng';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.luu_thanh_vien_the(uuid, jsonb, uuid[])'::regprocedure), 'security definer + search_path rỗng';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000249001');
do $$ declare v_loi text; begin
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 249", "phu_trach_id": null}'));
  -- thêm 2 người kèm vai; người tạo (QT) tự có dòng 'theo_doi' từ tao_ban_ghi
  perform public.luu_thanh_vien_the(pg_temp.v('c1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('nv1'), 'vai', 'giam_sat'),
    jsonb_build_object('nhan_vien_id', pg_temp.v('nv2'), 'vai', 'chiu_trach_nhiem')), '{}');
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv1')) = 'giam_sat', 'NV1 giám sát';
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv2')) = 'chiu_trach_nhiem', 'NV2 chịu trách nhiệm';
  -- đổi vai tự do (kể cả hạ xuống tham_gia) + bỏ người
  perform public.luu_thanh_vien_the(pg_temp.v('c1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('nv2'), 'vai', 'tham_gia')), array[pg_temp.v('nv1')]);
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv2')) = 'tham_gia', 'hạ vai bằng hàm lưu được';
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv1')), 'bỏ NV1';
  -- vai sai, người công ty khác, mã sai, quá 50
  begin perform public.luu_thanh_vien_the(pg_temp.v('c1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('nv1'), 'vai', 'chu')), '{}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Vai thành viên%', 'chặn vai sai';
  begin perform public.luu_thanh_vien_the(pg_temp.v('c1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('nv3'), 'vai', 'tham_gia')), '{}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  -- 282: QT HST thêm được người công ty khác cùng HST vào thẻ CRM (chi tiết ở 282); bỏ lại để phần sau giữ nguyên
  assert v_loi is null, '282: QT HST thêm người công ty khác: ' || coalesce(v_loi, '');
  perform public.luu_thanh_vien_the(pg_temp.v('c1'), '[]', array[pg_temp.v('nv3')]);
  begin perform public.luu_thanh_vien_the(pg_temp.v('c1'), '[{"nhan_vien_id": "abc", "vai": "tham_gia"}]', '{}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Mã nhân viên%', 'chặn mã sai';
  begin perform public.luu_thanh_vien_the(pg_temp.v('c1'), (select jsonb_agg(jsonb_build_object('nhan_vien_id', pg_temp.v('nv1'), 'vai', 'tham_gia')) from generate_series(1, 51)), '{}'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%tối đa 50%', 'chặn quá 50';
  -- NV1 làm giám sát lại, để kiểm trigger + @Tất cả
  perform public.luu_thanh_vien_the(pg_temp.v('c1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('nv1'), 'vai', 'giam_sat')), '{}');
end $$;
reset role;

-- người mới được báo (NV1 hai lần thêm mới, NV2 một lần); đổi vai không báo
do $$ begin
  -- 369 v2: 356 (PII-4) — người vừa được thêm chưa xem được thẻ lúc gửi nên nhận bản chỉ-mã "Có cập nhật mới ở [...]"; số thông báo không đổi; nội dung ĐÚNG bản chỉ-mã (khớp mẫu), không phải nội dung đầy đủ. NỢ T-475 (S-4): luu_thanh_vien_the (249 của pkmax-bit) báo TRƯỚC khi người mới xem được thẻ — nên là bản chỉ-mã
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv1') and noi_dung ~ '^Có cập nhật mới ở \[[^]]+ #[0-9]+\]$') = 2, 'NV1 được báo khi thêm';
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv2') and noi_dung ~ '^Có cập nhật mới ở \[[^]]+ #[0-9]+\]$') = 1, 'đổi vai không báo lại';
end $$;

-- hàm giao việc upsert 'tham_gia' không hạ Giám sát; theo_doi vẫn lên tham_gia như cũ
insert into public.ban_ghi_nguoi values (pg_temp.v('c1'), pg_temp.v('nv1'), 'tham_gia') on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
insert into public.ban_ghi_nguoi values (pg_temp.v('c1'), pg_temp.v('qt'), 'tham_gia') on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
do $$ begin
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv1')) = 'giam_sat', 'trigger giữ Giám sát';
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('qt')) = 'tham_gia', 'theo_doi vẫn lên tham_gia';
end $$;
delete from public.thong_bao where ban_ghi_id = pg_temp.v('c1');

-- @Tất cả: Giám sát (NV1) được nhắc
select pg_temp.la('00000000-0000-0000-0000-000000249001');
do $$ begin perform public.binh_luan_ban_ghi(pg_temp.v('c1'), 'Họp @Tất cả', '{}', 'ghi_chu', null, '{}', true); end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv1')), '@Tất cả gồm Giám sát';
end $$;

-- HST khác không sửa được
select pg_temp.la('00000000-0000-0000-0000-000000249005');
do $$ declare v_loi text; begin
  begin perform public.luu_thanh_vien_the(pg_temp.v('c1'), '[]', array[pg_temp.v('nv1')]); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%quyền%', 'HST khác bị chặn';
end $$;
reset role;

rollback;
