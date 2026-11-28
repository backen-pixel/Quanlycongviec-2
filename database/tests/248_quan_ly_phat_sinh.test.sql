-- Kiểm 248: ds_phat_sinh (chỉ việc phát sinh, đúng module + công ty, chưa xong trước, loại / có phí / người cùng làm, thẻ đã xoá ẩn,
--   người HST khác không thấy) và nhac_viec_phat_sinh (báo người làm + cùng làm trừ người bấm, chặn lặp 10 phút, việc xong / không quyền bị chặn), QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- HST A: QT = quản trị HST + quản trị CT1, NV1, NV2 = nhân viên CT1. HST B: NGOAI.
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002480' || x)::uuid, 'u248' || x || '@t.local' from unnest(array['01','02','03','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000248a01', 'h-248', 'H248'), ('30000000-0000-0000-0000-000000248a02', 'h-248b', 'H248B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000248c01', '30000000-0000-0000-0000-000000248a01', 'ct248', 'Công ty 248'),
  ('10000000-0000-0000-0000-000000248c09', '30000000-0000-0000-0000-000000248a02', 'ct248x', 'Công ty HST khác');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id in ('10000000-0000-0000-0000-000000248c01', '10000000-0000-0000-0000-000000248c09') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002480' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000248a02' else '30000000-0000-0000-0000-000000248a01' end::uuid,
       ('00000000-0000-0000-0000-0000002480' || x)::uuid, 'NV 248-' || x, '2024-01-01'
from unnest(array['01','02','03','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000248001', '10000000-0000-0000-0000-000000248c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000248002', '10000000-0000-0000-0000-000000248c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000248003', '10000000-0000-0000-0000-000000248c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000248005', '10000000-0000-0000-0000-000000248c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000248a01', '20000000-0000-0000-0000-000000248001'), ('30000000-0000-0000-0000-000000248a02', '20000000-0000-0000-0000-000000248005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct1', '10000000-0000-0000-0000-000000248c01'), ('qt', '20000000-0000-0000-0000-000000248001'),
  ('nv1', '20000000-0000-0000-0000-000000248002'), ('nv2', '20000000-0000-0000-0000-000000248003');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000248a01' and ma = 'crm';
insert into public.module_phat_sinh_loai (id, module_id, he_sinh_thai_id, ten, co_phi)
select '70000000-0000-0000-0000-000000248001', pg_temp.v('crm'), '30000000-0000-0000-0000-000000248a01', 'Kính có phí', true;

do $$ begin
  assert not has_function_privilege('anon', 'public.ds_phat_sinh(uuid, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.nhac_viec_phat_sinh(uuid)', 'execute'), 'anon không gọi được';
  assert (select bool_and(prosecdef and proconfig @> array['search_path=""']) from pg_proc
          where oid in ('public.ds_phat_sinh(uuid, uuid)'::regprocedure, 'public.nhac_viec_phat_sinh(uuid)'::regprocedure)), 'security definer + search_path rỗng';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000248001');
do $$ begin
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 248"}'));
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 248 sẽ xoá"}'));
end $$;
reset role;
-- 369 v2 (HQ-12): NV1 / NV2 KHÔNG xem được thẻ (không tham gia) nên 356 thay nội dung thông báo bằng mã thẻ; chống lặp 10 phút của nhac_viec_phat_sinh phải vẫn chạy (theo việc + người nhận)
-- việc: p1 phát sinh chưa xong (NV1 làm, NV2 cùng làm, loại có phí), p2 phát sinh đã xong, v3 việc thường, p4 phát sinh trên thẻ đã xoá
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, ps_loai_id, tao_boi) values
  ('60000000-0000-0000-0000-000000248001', pg_temp.v('c1'), 'Thiếu kính', pg_temp.v('nv1'), current_date - 1, 'khach', 'crm', '70000000-0000-0000-0000-000000248001', pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000248003', pg_temp.v('c1'), 'Việc thường', pg_temp.v('nv1'), current_date, null, null, null, pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000248004', pg_temp.v('c2'), 'Trên thẻ xoá', pg_temp.v('nv1'), current_date, 'khach', 'crm', null, pg_temp.v('qt'));
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, xong_luc, tao_boi) values
  ('60000000-0000-0000-0000-000000248002', pg_temp.v('c1'), 'Đã xong', pg_temp.v('nv1'), current_date - 5, 'khach', 'crm', now(), pg_temp.v('qt'));
insert into public.ban_ghi_viec_nguoi (viec_id, nhan_vien_id) values ('60000000-0000-0000-0000-000000248001', pg_temp.v('nv2'));
update public.ban_ghi set da_xoa_luc = now() where id = pg_temp.v('c2');

select pg_temp.la('00000000-0000-0000-0000-000000248001');
do $$ declare d jsonb := public.ds_phat_sinh(pg_temp.v('ct1'), pg_temp.v('crm')); v_loi text; begin
  assert jsonb_array_length(d) = 2, 'chỉ 2 việc phát sinh (bỏ việc thường, thẻ đã xoá): ' || d::text;
  assert d -> 0 ->> 'tieu_de' = 'Thiếu kính' and d -> 1 ->> 'tieu_de' = 'Đã xong', 'chưa xong trước';
  assert d -> 0 ->> 'ps_loai' = 'Kính có phí' and (d -> 0 ->> 'co_phi')::boolean and d -> 0 ->> 'nguoi_lam' = 'NV 248-02', 'loại, có phí, người làm';
  assert d -> 0 -> 'nguoi_cung' -> 0 ->> 'ho_ten' = 'NV 248-03' and d -> 0 ->> 'tao_boi' = 'NV 248-01', 'cùng làm, người tạo';
  assert (d -> 0 ->> 'duoc_sua')::boolean and (d -> 0 ->> 'duoc_doi')::boolean and (d -> 1 ->> 'xong')::boolean, 'quản trị sửa / đổi được; cờ xong';
  -- nhắc: NV1 + NV2 nhận; bấm lại trong 10 phút không gửi nữa
  assert public.nhac_viec_phat_sinh('60000000-0000-0000-0000-000000248001') = 2, 'nhắc người làm + cùng làm';
  assert public.nhac_viec_phat_sinh('60000000-0000-0000-0000-000000248001') = 0, 'chặn lặp 10 phút';
  begin perform public.nhac_viec_phat_sinh('60000000-0000-0000-0000-000000248002'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%đã xong%', 'việc xong không nhắc';
  -- 255: việc thường cũng nhắc được (trang Giao việc) — không còn lỗi "Không có việc phát sinh"
  begin perform public.nhac_viec_phat_sinh('60000000-0000-0000-0000-000000248003'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi is null or v_loi not like '%Không có việc phát sinh%', 'việc thường nhắc được (255)';
end $$;

reset role;
do $$ begin
  -- đúng 2 thông báo của việc p1 (NV1 + NV2); nội dung là bản chỉ-mã (356) vì cả hai không xem được thẻ; chống lặp 10 phút theo (việc, người nhận) đã chạy ở trên
  assert (select count(*) from public.thong_bao where viec_id = '60000000-0000-0000-0000-000000248001' and noi_dung ~ '^Có cập nhật mới ở \[[^]]+ #[0-9]+\]$') = 2, '2 thông báo nhắc việc p1 (chỉ-mã, gắn viec_id)';
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('c1') and viec_id = '60000000-0000-0000-0000-000000248001') = 2, 'không gửi thừa';
end $$;
delete from public.thong_bao where ban_ghi_id = pg_temp.v('c1');

-- NV1 tự nhắc: chỉ NV2 nhận (bỏ người bấm)
select pg_temp.la('00000000-0000-0000-0000-000000248002');
do $$ begin
  if public.co_quyen_ban_ghi(pg_temp.v('c1'), 'xem') then
    assert public.nhac_viec_phat_sinh('60000000-0000-0000-0000-000000248001') = 1, 'người bấm không tự nhận';
    assert (select (d -> 0 ->> 'duoc_doi')::boolean from (select public.ds_phat_sinh(pg_temp.v('ct1'), pg_temp.v('crm')) d) s), 'người làm đổi được trạng thái';
  end if;
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000248005');
do $$ declare v_loi text; begin
  assert jsonb_array_length(public.ds_phat_sinh(pg_temp.v('ct1'), pg_temp.v('crm'))) = 0, 'HST khác không thấy';
  begin perform public.nhac_viec_phat_sinh('60000000-0000-0000-0000-000000248001'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%quyền%', 'HST khác không nhắc được';
end $$;
reset role;

rollback;
