-- Kiểm 283: kênh "bang:<công ty>:<module>" — người có quyền xem module ở công ty vào được; CHÉO CÔNG TY: người công ty khác cùng HST,
--   người được thêm vào một thẻ từ công ty khác (282), quản trị HST khác, module của HST khác, ứng dụng kết nối, người bị bớt quyền xem → chặn.
--   Client chỉ phát presence (không broadcast) trên kênh bang; trigger phát 'the_doi' chỉ mã thẻ + người đổi, không phát khi đổi cột không liên quan. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- HST A: 01 QT (quản trị HST, làm ở CT1) · 02 NV1 (nhân viên CT1) · 03 NV2 (nhân viên CT2, cùng HST) · 05 NV3 (CT1, bị bớt crm.xem)
-- HST B: 04 NGOAI (quản trị HST B, làm ở CT9)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002830' || x)::uuid, 'u283' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000283a01', 'h-283', 'H283'), ('30000000-0000-0000-0000-000000283a02', 'h-283b', 'H283B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000283c01', '30000000-0000-0000-0000-000000283a01', 'ct283', 'Công ty 283'),
  ('10000000-0000-0000-0000-000000283c02', '30000000-0000-0000-0000-000000283a01', 'ct283b', 'Công ty 283 B'),
  ('10000000-0000-0000-0000-000000283c09', '30000000-0000-0000-0000-000000283a02', 'ct283x', 'Công ty HST khác');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id in ('10000000-0000-0000-0000-000000283c01', '10000000-0000-0000-0000-000000283c02', '10000000-0000-0000-0000-000000283c09') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002830' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000283a02' else '30000000-0000-0000-0000-000000283a01' end::uuid,
       ('00000000-0000-0000-0000-0000002830' || x)::uuid, 'NV 283-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000283001', '10000000-0000-0000-0000-000000283c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000283002', '10000000-0000-0000-0000-000000283c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000283003', '10000000-0000-0000-0000-000000283c02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000283004', '10000000-0000-0000-0000-000000283c09', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000283005', '10000000-0000-0000-0000-000000283c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000283a01', '20000000-0000-0000-0000-000000283001'), ('30000000-0000-0000-0000-000000283a02', '20000000-0000-0000-0000-000000283004');
-- NV3: quyền riêng bớt crm.xem (pham_vi null = bớt, 022)
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
values ('30000000-0000-0000-0000-000000283a01', '20000000-0000-0000-0000-000000283005', '10000000-0000-0000-0000-000000283c01', 'crm.xem', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bang(p_ct text, p_md text) returns text language sql as $$ select 'bang:' || pg_temp.v(p_ct) || ':' || pg_temp.v(p_md) $$;
grant execute on function pg_temp.bang(text, text) to authenticated;
insert into t values ('ct1', '10000000-0000-0000-0000-000000283c01'), ('ct2', '10000000-0000-0000-0000-000000283c02'), ('ct9', '10000000-0000-0000-0000-000000283c09');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000283a01' and ma = 'crm';
insert into t select 'crm_b', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000283a02' and ma = 'crm';

-- ── QUYỀN hàm ──
do $$ begin
  assert pg_temp.v('crm') is not null and pg_temp.v('crm_b') is not null, 'có module CRM ở hai HST';
  assert not has_function_privilege('authenticated', 'public.ban_ghi_bao_doi()', 'execute'), 'hàm trigger đóng';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.ban_ghi_bao_doi()'::regprocedure), 'security definer + search_path rỗng';
end $$;

-- ── Vào kênh ──
select pg_temp.la('00000000-0000-0000-0000-000000283001');
do $$ begin
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 283 bí mật"}'));
  assert public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm')), 'quản trị HST vào bảng CT1';
  assert public.duoc_vao_kenh(pg_temp.bang('ct2', 'crm')), 'quản trị HST vào bảng công ty khác trong HST mình';
  assert not public.duoc_vao_kenh(pg_temp.bang('ct9', 'crm_b')), 'quản trị HST A không vào bảng HST B';
  assert not public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm_b')), 'module HST khác ghép công ty mình bị chặn';
  assert not public.duoc_vao_kenh('bang:' || pg_temp.v('ct1')), 'thiếu module bị chặn';
  assert not public.duoc_vao_kenh('bang:' || pg_temp.v('ct1') || ':khong-phai-uuid'), 'module sai mã bị chặn';
  assert not public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm') || ':x'), 'đuôi thừa bị chặn';
  assert not public.duoc_vao_kenh(upper(pg_temp.bang('ct1', 'crm'))), 'dạng không chuẩn bị chặn';
  assert public.duoc_vao_kenh('the:' || pg_temp.v('c1')) and public.duoc_vao_kenh('nv:20000000-0000-0000-0000-000000283001'), 'kênh cũ vẫn chạy';
end $$;
select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-000000283001', 'role', 'authenticated', 'client_id', 'x')::text, true);
do $$ begin
  assert not public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm')), 'ứng dụng kết nối (client_id) bị chặn';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000283002');
do $$ begin
  assert public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm')), 'nhân viên có crm.xem vào bảng công ty mình';
  assert not public.duoc_vao_kenh(pg_temp.bang('ct2', 'crm')), 'CHÉO CÔNG TY: nhân viên CT1 không vào bảng CT2';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000283005');
do $$ begin
  assert not public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm')), 'bị bớt crm.xem thì không vào bảng';
end $$;

-- NV2 (CT2) được thêm vào thẻ c1 của CT1 (282): xem được đúng thẻ đó nhưng KHÔNG vào bảng CT1
reset role;
select set_config('app.dat_vai_the', '1', true);
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('c1'), '20000000-0000-0000-0000-000000283003', 'theo_doi');
do $$ begin   -- bản sửa 282 đánh dấu dòng chéo công ty bằng cột cheo; bản 282 cũ chưa có cột này
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'ban_ghi_nguoi' and column_name = 'cheo') then
    execute 'update public.ban_ghi_nguoi set cheo = true where ban_ghi_id = $1 and nhan_vien_id = $2' using pg_temp.v('c1'), '20000000-0000-0000-0000-000000283003'::uuid;
  end if;
end $$;
select set_config('app.dat_vai_the', '', true);
select pg_temp.la('00000000-0000-0000-0000-000000283003');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('c1'), 'xem'), 'đối chứng: người chéo công ty xem được đúng thẻ (282)';
  assert not public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm')), 'CHÉO CÔNG TY: người được thêm vào một thẻ không vào bảng công ty đó';
  assert public.duoc_vao_kenh(pg_temp.bang('ct2', 'crm')), 'vào bảng công ty mình';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000283004');
do $$ begin
  assert not public.duoc_vao_kenh(pg_temp.bang('ct1', 'crm')), 'CHÉO HST: quản trị HST B không vào bảng CT1';
  assert public.duoc_vao_kenh(pg_temp.bang('ct9', 'crm_b')), 'quản trị HST B vào bảng của mình';
end $$;

-- ── Policy gửi trên realtime.messages: chỉ presence, chỉ người vào được ──
select pg_temp.la('00000000-0000-0000-0000-000000283002');
do $$ begin
  assert pg_temp.loi(format('insert into realtime.messages (topic, extension, event, payload) values (%L, %L, %L, %L)',
    pg_temp.bang('ct1', 'crm'), 'presence', 'track', '{}')) is null, 'thành viên phát presence được';
  assert pg_temp.loi(format('insert into realtime.messages (topic, extension, event, payload) values (%L, %L, %L, %L)',
    pg_temp.bang('ct1', 'crm'), 'broadcast', 'the_doi', '{}')) is not null, 'client không tự phát broadcast trên kênh bang';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000283003');
do $$ begin
  assert pg_temp.loi(format('insert into realtime.messages (topic, extension, event, payload) values (%L, %L, %L, %L)',
    pg_temp.bang('ct1', 'crm'), 'presence', 'track', '{}')) is not null, 'CHÉO CÔNG TY: không phát presence vào bảng CT1';
end $$;

-- ── Trigger phát đổi thẻ ──
select pg_temp.la('00000000-0000-0000-0000-000000283001');
reset role;
do $$ declare n0 int; n1 int; m jsonb; begin
  select count(*) into n0 from realtime.messages where topic = pg_temp.bang('ct1', 'crm') and event = 'the_doi';
  assert n0 >= 1, 'tạo thẻ có tín hiệu';
  update public.ban_ghi set mo_ta = 'chỉ đổi mô tả' where id = pg_temp.v('c1');
  select count(*) into n1 from realtime.messages where topic = pg_temp.bang('ct1', 'crm') and event = 'the_doi';
  assert n1 = n0, 'đổi cột không hiện trên Kanban thì không phát';
  update public.ban_ghi set han_chot = current_date + 3 where id = pg_temp.v('c1');
  select count(*) into n1 from realtime.messages where topic = pg_temp.bang('ct1', 'crm') and event = 'the_doi';
  assert n1 = n0 + 1, 'đổi hạn phát một tín hiệu';
  select payload into m from realtime.messages where topic = pg_temp.bang('ct1', 'crm') and event = 'the_doi' order by inserted_at desc, id limit 1;
  assert m ->> 'id' = pg_temp.v('c1')::text and m ->> 'boi' = '20000000-0000-0000-0000-000000283001', 'tín hiệu có mã thẻ + người đổi';
  assert (select bool_and(payload::text not like '%bí mật%') from realtime.messages where topic = pg_temp.bang('ct1', 'crm')), 'tín hiệu không mang nội dung thẻ';
  assert (select bool_and(private) from realtime.messages where topic = pg_temp.bang('ct1', 'crm') and event = 'the_doi'), 'tín hiệu đi kênh riêng tư';
end $$;

-- Đọc tín hiệu: thành viên thấy, người công ty khác / HST khác không thấy (policy đọc của 017 qua duoc_vao_kenh)
select pg_temp.la('00000000-0000-0000-0000-000000283002');
do $$ begin
  assert exists (select 1 from realtime.messages where topic = pg_temp.bang('ct1', 'crm') and event = 'the_doi'), 'thành viên đọc được tín hiệu';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000283003');
do $$ begin
  assert not exists (select 1 from realtime.messages where topic = pg_temp.bang('ct1', 'crm')), 'CHÉO CÔNG TY: không đọc được tín hiệu bảng CT1';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000283004');
do $$ begin
  assert not exists (select 1 from realtime.messages where topic = pg_temp.bang('ct1', 'crm')), 'CHÉO HST: không đọc được tín hiệu bảng CT1';
end $$;
reset role;

rollback;
