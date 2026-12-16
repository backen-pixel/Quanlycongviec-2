-- Kiểm 584 (PII-4): thông báo gắn thẻ — người đã nghỉ / rời công ty không nhận; người còn làm nhưng hết quyền xem thẻ chỉ nhận mã "[Module #số]";
-- thông báo gửi theo VAI TRÒ (duyệt, nút Thông báo vai trò, giao theo vai trò, báo lead cho quản lý) chỉ mang mã; người phụ trách xem được thẻ vẫn nhận đủ. ROLLBACK.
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

-- ═════════════ gui_thong_bao trực tiếp ═════════════
do $$ declare v_h constant uuid := '30000000-0000-0000-0000-000000056b01'; v_b constant uuid := '90000000-0000-0000-0000-000000056b01'; begin
  -- S xem được thẻ → đủ nội dung
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b02', 'Tin nhắn mới: Chị Mận hỏi giá 0987654321', v_b);
  assert (select noi_dung from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and ban_ghi_id = v_b) = 'Tin nhắn mới: Chị Mận hỏi giá 0987654321',
    'người xem được thẻ nhận đủ nội dung';
  -- X còn làm nhưng không xem được thẻ → chỉ mã
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b03', 'Tin nhắn mới: Chị Mận hỏi giá 0987654321', v_b);
  assert (select noi_dung from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b03' and ban_ghi_id = v_b) = 'Có cập nhật mới ở [CRM — Kinh doanh #1]',
    'PII-4: người hết quyền xem thẻ nhận tiêu đề / tin khách: ' || coalesce((select noi_dung from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b03'), '(không có)');
  -- L đã rời công ty, N đã nghỉ việc → không nhận gì
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b04', 'Tin nhắn mới: Chị Mận 0987654321', v_b);
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b05', 'Tin nhắn mới: Chị Mận 0987654321', v_b);
  assert not exists (select 1 from public.thong_bao where nhan_vien_id in ('20000000-0000-0000-0000-000000056b04', '20000000-0000-0000-0000-000000056b05')),
    'PII-4: người đã rời / đã nghỉ vẫn nhận thông báo thẻ';
  -- không gắn thẻ: giữ nguyên
  perform public.gui_thong_bao(v_h, '20000000-0000-0000-0000-000000056b03', 'Nhắc: nộp báo cáo', null);
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b03' and noi_dung = 'Nhắc: nộp báo cáo' and ban_ghi_id is null), 'thông báo không gắn thẻ giữ nguyên';
  assert public.co_quyen_ban_ghi_cua('20000000-0000-0000-0000-000000056b02', v_b, 'xem') and not public.co_quyen_ban_ghi_cua('20000000-0000-0000-0000-000000056b03', v_b, 'xem')
    and public.co_quyen_ban_ghi_cua('20000000-0000-0000-0000-000000056b01', v_b, 'xem') and not public.co_quyen_ban_ghi_cua('20000000-0000-0000-0000-000000056b04', v_b, 'xem')
    and not public.co_quyen_ban_ghi_cua('20000000-0000-0000-0000-000000056b05', v_b, 'xem'), 'co_quyen_ban_ghi_cua: QA, S có; X, L, N không';
  assert not has_function_privilege('authenticated', 'public.co_quyen_ban_ghi_cua(uuid, uuid, text)', 'execute')
    and not has_function_privilege('authenticated', 'public.ma_ban_ghi(public.ban_ghi)', 'execute'), 'hàm nội bộ';
end $$;
delete from public.thong_bao;

-- ═════════════ "Tin nhắn mới" qua ghi_tin_khach: S mất quyền / rời công ty giữa chừng ═════════════
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000056b01', '30000000-0000-0000-0000-000000056b01', '10000000-0000-0000-0000-000000056b01', 'facebook', '565601', 'Trang A56b', pg_temp.v('m_crm'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000056b01', 'v1:token-ma-hoa');
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '565601', 'psid-a', 'Anh Dũng', 'vao', 'm.1', 'Tôi tên Dũng muốn mua sơn', '[]', now());
  insert into t values ('the_k', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
update public.ban_ghi set phu_trach_id = '20000000-0000-0000-0000-000000056b02' where id = pg_temp.v('the_k');
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '565601', 'psid-a', 'Anh Dũng', 'vao', 'm.2', 'Cho hỏi giá sơn 5 lít', '[]', now()); end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung = 'Tin nhắn mới: Cho hỏi giá sơn 5 lít') = 1,
    'S còn quyền: nhận đủ tin nhắn mới';
end $$;
-- S bị đổi sang vai trò không xem được thẻ → chỉ mã
update public.thanh_vien set vai_tro = 'chi_nhat_ky' where nhan_vien_id = '20000000-0000-0000-0000-000000056b02';
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '565601', 'psid-a', 'Anh Dũng', 'vao', 'm.3', 'Số tôi 0912345678 gọi lại giúp', '[]', now()); end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung like '%0912345678%'),
    'PII-4: S hết quyền xem mà nhận tin khách';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and ban_ghi_id = pg_temp.v('the_k') and noi_dung = 'Có cập nhật mới ở [CRM — Kinh doanh #2]'),
    'S hết quyền xem: nhận mã thẻ';
end $$;
-- S rời công ty → không nhận gì thêm
update public.thanh_vien set den_ngay = current_date - 1 where nhan_vien_id = '20000000-0000-0000-0000-000000056b02';
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '565601', 'psid-a', 'Anh Dũng', 'vao', 'm.4', 'Alo alo 0912345678', '[]', now()); end $$;
reset role;
do $$ begin
  -- PM duyệt 16/12 (bản che): S rời công ty nhưng còn là phụ trách thẻ → nhận ĐÚNG một dòng chỉ mã thẻ (không nội dung khách); người không còn vai nào thì không nhận gì (test 584_thong_bao_ngoai_cong_ty)
  -- Soát vòng 1 (Codex): S hết hạn MỌI vị trí (hồ sơ vẫn thu_viec), còn là phụ trách → KHÔNG dòng mới, KHÔNG gói (kỳ vọng cũ: một dòng bản che, tổng 3)
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02') = 2, 'PII-4: S hết mọi vị trí: không dòng mới';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and ban_ghi_id = pg_temp.v('the_k')
            and noi_dung = 'Có cập nhật mới ở [CRM — Kinh doanh #2]') = 1, 'PII-4: S hết mọi vị trí: không thêm dòng chỉ mã';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung like '%0912345678%'), 'PII-4: S đã rời nhận SĐT khách';
end $$;
-- Soát vòng 1: S kiêm nhiệm, còn MỘT vị trí hiệu lực ở công ty khác cùng hệ sinh thái (Marketing chung), vẫn đứng tên phụ trách thẻ → bản che
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values ('20000000-0000-0000-0000-000000056b02', pg_temp.v('mkt_ct'), 'nhan_vien', '2024-01-01', null);
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '565601', 'psid-a', 'Anh Dũng', 'vao', 'm.5', 'Alo 0912345678', '[]', now()); end $$;
reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02') = 3
     and (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and ban_ghi_id = pg_temp.v('the_k')
            and noi_dung = 'Có cập nhật mới ở [CRM — Kinh doanh #2]') = 2, 'PII-4: S kiêm nhiệm còn vị trí ở công ty khác: đúng một dòng bản che mới';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung like '%0912345678%'), 'PII-4: S kiêm nhiệm nhận SĐT khách';
end $$;
delete from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and cong_ty_id = (select v from t where k = 'mkt_ct');
update public.thanh_vien set vai_tro = 'nhan_vien', den_ngay = null where nhan_vien_id = '20000000-0000-0000-0000-000000056b02';
delete from public.thong_bao;

-- ═════════════ Báo lead mới theo vai trò (tao_the_khach): chưa giao ai → quản lý chỉ nhận mã; có người giao → người đó nhận đủ ═════════════
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, tu_dong, phu_trach_id) values
  ('70000000-0000-0000-0000-000000056b02', '30000000-0000-0000-0000-000000056b01', '10000000-0000-0000-0000-000000056b01', 'facebook', '565602', 'Trang B56b', pg_temp.v('m_crm'),
   '{"bao_lead_moi": true}', null),
  ('70000000-0000-0000-0000-000000056b03', '30000000-0000-0000-0000-000000056b01', '10000000-0000-0000-0000-000000056b01', 'facebook', '565603', 'Trang C56b', pg_temp.v('m_crm'),
   '{"bao_lead_moi": true}', '20000000-0000-0000-0000-000000056b02');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000056b02', 'v1:token-ma-hoa'), ('70000000-0000-0000-0000-000000056b03', 'v1:token-ma-hoa');
select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '565602', 'psid-b', 'Cô Lan', 'vao', 'm.1', 'Em là Lan 0933333333 cần báo giá', '[]', now());
  perform public.ghi_tin_khach('facebook', '565603', 'psid-c', 'Bác Sơn', 'vao', 'm.1', 'Bác Sơn cần tư vấn tủ bếp', '[]', now());
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and noi_dung ~ '^Lead mới từ Facebook: \[[^]]+ #[0-9]+\]$'),
    'báo quản lý (chưa giao ai): chỉ mã. Thấy: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01'), '(không có)');
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and (noi_dung like '%Lan%' or noi_dung like '%0933333333%')),
    'PII-4: quản lý nhận tin khách trong báo lead theo vai trò';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung = 'Lead mới từ Facebook: Bác Sơn cần tư vấn tủ bếp'),
    'người được giao xem được thẻ: nhận đủ';
end $$;
delete from public.thong_bao;

-- ═════════════ chuyen_lead_noi_bo (Marketing chung → CRM): báo quản lý chỉ mã; báo người được giao đủ tiêu đề ═════════════
do $$ declare v1 uuid; v2 uuid; begin
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de) values
    ('30000000-0000-0000-0000-000000056b01', pg_temp.v('mkt_ct'), pg_temp.v('m_marketing'), pg_temp.v('b_marketing_bat_dau_1'), 1, 'Trần Thị Lệ 0987654321') returning id into v1;
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de) values
    ('30000000-0000-0000-0000-000000056b01', pg_temp.v('mkt_ct'), pg_temp.v('m_marketing'), pg_temp.v('b_marketing_bat_dau_1'), 2, 'Phạm Văn Mai 0911000111') returning id into v2;
  perform public.chuyen_lead_noi_bo(v1, '10000000-0000-0000-0000-000000056b01', null, null);
  perform public.chuyen_lead_noi_bo(v2, '10000000-0000-0000-0000-000000056b01', '20000000-0000-0000-0000-000000056b02', null);
end $$;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and noi_dung ~ '^Lead mới từ Marketing: \[[^]]+ #[0-9]+\]$'),
    'báo quản lý: chỉ mã. Thấy: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01'), '(không có)');
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and noi_dung like '%Lệ%'), 'PII-4: quản lý nhận tiêu đề lead (theo vai trò)';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung = 'Lead mới từ Marketing: Phạm Văn Mai 0911000111'),
    'người được giao nhận đủ tiêu đề';
end $$;
delete from public.thong_bao;

-- ═════════════ luong_den: duyệt + nút Thông báo gửi vai trò + giao theo vai trò chỉ mang mã; nút gửi người phụ trách vẫn đủ ═════════════
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000056b01', '30000000-0000-0000-0000-000000056b01', 'Luồng 56',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'tb_vt', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'vai_tro:quan_tri', 'noi_dung', 'Đơn gấp')),
      jsonb_build_object('id', 'tb_pt', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'nguoi_phu_trach', 'noi_dung', 'Việc của bạn')),
      jsonb_build_object('id', 'duyet', 'loai', 'duyet', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('vai_tro', 'quan_tri')),
      jsonb_build_object('id', 'sx', 'loai', 'module', 'module_id', pg_temp.v('m_san_xuat'), 'x', 0, 'y', 0)),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'e1', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thuong_2'), 'den', 'tb_vt'),
      jsonb_build_object('id', 'e2', 'tu', 'tb_vt', 'tu_cong', 'ra', 'den', 'tb_pt'),
      jsonb_build_object('id', 'e3', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thang_6'), 'den', 'duyet'),
      jsonb_build_object('id', 'e4', 'tu', 'duyet', 'tu_cong', 'dong_y', 'den', 'sx', 'cau_hinh', jsonb_build_object('giao_cho', 'vai_tro:nhan_vien')))));
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000056b01', '20000000-0000-0000-0000-000000056b01');
select pg_temp.la('00000000-0000-0000-0000-000000056b01');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000056b01');
reset role;
-- thẻ do S phụ trách, tiêu đề mang tên khách
update public.thanh_vien set den_ngay = null where nhan_vien_id = '20000000-0000-0000-0000-000000056b02';
select pg_temp.la('00000000-0000-0000-0000-000000056b02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000056b01', pg_temp.v('m_crm'), '{"tieu_de": "Tủ bếp chị Cúc 0905555555"}');
  insert into t values ('don', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thang_6'));
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and noi_dung ~ '^Đơn gấp — \[[^]]+ #[0-9]+\]$'),
    'nút Thông báo vai trò: chỉ mã. Thấy: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01'), '(không có)');
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and noi_dung ~ '^Cần bạn duyệt: \[[^]]+ #[0-9]+\]$'), 'duyệt theo vai trò: chỉ mã';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b01' and (noi_dung like '%Cúc%' or noi_dung like '%0905555555%')),
    'PII-4: thông báo theo vai trò mang tiêu đề thẻ';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung = 'Việc của bạn — [CRM — Kinh doanh #' || (select so from public.ban_ghi where id = pg_temp.v('don')) || '] Tủ bếp chị Cúc 0905555555'),
    'nút gửi người phụ trách: đủ tiêu đề cho người xem được. Thấy: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02'), '(không có)');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000056b01');
do $$ declare d jsonb; begin
  d := public.ds_cho_duyet();
  perform public.duyet_luong((d -> 0 ->> 'id')::uuid, true);
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02' and noi_dung ~ '^Bạn được giao \[[^]]+ #[0-9]+\] — bàn giao từ \[[^]]+ #[0-9]+\]$'),
    'giao theo vai trò: chỉ mã. Thấy: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000056b02'), '(không có)');
  assert not exists (select 1 from public.thong_bao where noi_dung like '%Cúc%' and nhan_vien_id <> '20000000-0000-0000-0000-000000056b02'), 'tiêu đề thẻ chỉ tới người phụ trách';
end $$;

rollback;
