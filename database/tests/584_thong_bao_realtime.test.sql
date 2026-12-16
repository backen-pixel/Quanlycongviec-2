-- Kiểm 584 (PII-4) phần realtime: gói "thong_bao" trên kênh nv:<người nhận> chỉ chở nội dung ĐÃ che (người không xem được thẻ → chỉ mã thẻ, không tên / SĐT khách); người đã nghỉ / rời công ty KHÔNG nhận gói realtime NÀO (kể cả gói rỗng kèm id / mã thẻ — thân gộp gui_thong_bao có kiểm v_id null; nợ T-482). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- 01 QA quản trị A · 02 S nhân viên A (xem được thẻ của mình) · 03 X chỉ có nhat_ky.xem (không xem được thẻ) · 04 L đã rời A hôm qua
-- 05 N đã nghỉ việc · 06 QM quản trị Marketing chung
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000056b' || lpad(n::text, 2, '0'))::uuid, 'u56b' || n || '@t.local' from generate_series(1, 6) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000056b01', 'h-356b', 'H56b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000056b01', '30000000-0000-0000-0000-000000056b01', 'A56b', 'A56b');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000056b01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000056b01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.vai_tro (he_sinh_thai_id, ma, ten) values ('30000000-0000-0000-0000-000000056b01', 'chi_nhat_ky', 'Chỉ nhật ký');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen) values ('30000000-0000-0000-0000-000000056b01', 'chi_nhat_ky', 'nhat_ky.xem');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000056b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000056b01',
       ('00000000-0000-0000-0000-000000056b' || lpad(n::text, 2, '0'))::uuid, '56b-' || n, '2024-01-01',
       case when n = 5 then 'nghi_viec' else 'thu_viec' end, case when n = 5 then date '2025-06-30' end from generate_series(1, 6) n;
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000056b01' and loai = 'chung';
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000056b01';
insert into t select 'b_' || m.ma || '_' || b.loai || '_' || b.thu_tu, b.id
from public.module_buoc b join public.module m on m.id = b.module_id where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000056b01';
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000056b01', '10000000-0000-0000-0000-000000056b01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000056b02', '10000000-0000-0000-0000-000000056b01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000056b03', '10000000-0000-0000-0000-000000056b01', 'chi_nhat_ky', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000056b04', '10000000-0000-0000-0000-000000056b01', 'nhan_vien', '2024-01-01', current_date - 1),
  ('20000000-0000-0000-0000-000000056b05', '10000000-0000-0000-0000-000000056b01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000056b06', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01', null);

-- Thẻ CRM do S phụ trách, tiêu đề có tên + SĐT khách
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id) values
  ('90000000-0000-0000-0000-000000056b01', '30000000-0000-0000-0000-000000056b01', '10000000-0000-0000-0000-000000056b01', pg_temp.v('m_crm'),
   pg_temp.v('b_crm_bat_dau_1'), 1, 'Chị Mận 0987654321', '20000000-0000-0000-0000-000000056b02');

-- ═════════════ gói realtime của thông báo gắn thẻ (kênh nv:<người nhận>) ═════════════
do $$ declare v_h constant uuid := '30000000-0000-0000-0000-000000056b01'; v_b constant uuid := '90000000-0000-0000-0000-000000056b01'; begin
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b02', 'Tin nhắn mới: Chị Mận hỏi giá 0987654321', v_b);   -- xem được thẻ
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b03', 'Tin nhắn mới: Chị Mận hỏi giá 0987654321', v_b);   -- không xem được thẻ
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b05', 'Tin nhắn mới: Chị Mận hỏi giá 0987654321', v_b);   -- đã nghỉ việc
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b04', 'Tin nhắn mới: Chị Mận hỏi giá 0987654321', v_b);   -- đã rời công ty
  assert (select count(*) from realtime.messages where topic = 'nv:20000000-0000-0000-0000-000000056b02' and payload ->> 'noi_dung' = 'Tin nhắn mới: Chị Mận hỏi giá 0987654321') = 1,
    'người xem được thẻ: gói realtime đủ nội dung';
  assert (select count(*) from realtime.messages where topic = 'nv:20000000-0000-0000-0000-000000056b03' and payload ->> 'noi_dung' = 'Có cập nhật mới ở [CRM — Kinh doanh #1]') = 1,
    'PII-4: người không xem được thẻ: gói realtime chỉ mã thẻ';
  assert not exists (select 1 from realtime.messages where topic = 'nv:20000000-0000-0000-0000-000000056b03' and (payload::text like '%Chị Mận%' or payload::text like '%0987654321%')),
    'PII-4: gói realtime của người không xem được thẻ lộ tên / SĐT khách';
  -- người đã nghỉ / đã rời: KHÔNG nhận gói realtime nào (thân gộp gui_thong_bao: trigger thong_bao_pii4 bỏ dòng → v_id null → không realtime.send; nợ T-482)
  assert not exists (select 1 from realtime.messages where topic in ('nv:20000000-0000-0000-0000-000000056b04', 'nv:20000000-0000-0000-0000-000000056b05')),
    'PII-4: người đã nghỉ / rời vẫn nhận gói realtime (kể cả gói rỗng kèm mã thẻ / ban_ghi_id)';
  -- người không xem được thẻ chỉ nhận mã (đã kiểm ở trên); người xem được thẻ nhận đúng một gói
  assert (select count(*) from realtime.messages where topic = 'nv:20000000-0000-0000-0000-000000056b03') = 1, 'người không xem được thẻ: đúng một gói (chỉ mã)';
end $$;
rollback;
