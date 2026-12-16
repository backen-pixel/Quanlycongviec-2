-- Kiểm 580 (KENH-2 / PII-6): lead từ webhook KHÔNG ghép vào khách có sẵn theo SĐT lấy từ tin nhắn (tạo bản mới + đánh dấu trùng);
-- ghép khi khách nguồn do nhân viên nhập hoặc khi chuyển tay bởi người xem được khách đích; SĐT không chảy ngược khi thẻ đích đổi khách. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- 01 QMB quản trị Marketing chung + quản trị B (tạo khách V, xem được V) · 02 QM quản trị Marketing chung (không có gì ở B)
-- 03 S nhân viên B (người phụ trách lead) · 04 QB quản trị B
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000052b' || lpad(n::text, 2, '0'))::uuid, 'u52b' || n || '@t.local' from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000052b01', 'h-352b', 'H52b');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000052b01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000052b01' and ma = 'marketing';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000052d02', '30000000-0000-0000-0000-000000052b01', 'B52b', 'B52b');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000052d02', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000052b01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000052b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000052b01',
       ('00000000-0000-0000-0000-000000052b' || lpad(n::text, 2, '0'))::uuid, '52b-' || n, '2024-01-01' from generate_series(1, 4) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000052b01', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052b01', '10000000-0000-0000-0000-000000052d02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052b02', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052b03', '10000000-0000-0000-0000-000000052d02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052b04', '10000000-0000-0000-0000-000000052d02', 'quan_tri', '2024-01-01');
-- Khách có sẵn của B: V (SĐT nhân viên nhập, do QMB tạo, cũ hơn) ; Y (khách khác, do QB tạo)
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, nguon, tao_boi, tao_luc) values
  ('50000000-0000-0000-0000-000000052b01', '30000000-0000-0000-0000-000000052b01', '10000000-0000-0000-0000-000000052d02', 'Khách V', '0912345678', 'nhap_tay',
   '20000000-0000-0000-0000-000000052b01', now() - interval '1 day'),
  ('50000000-0000-0000-0000-000000052b02', '30000000-0000-0000-0000-000000052b01', '10000000-0000-0000-0000-000000052d02', 'Khách Y', '0900000001', 'nhap_tay',
   '20000000-0000-0000-0000-000000052b04', now() - interval '1 day');
-- T1: Trang của Marketing chung, công ty sở hữu B, phụ trách S (tự chuyển) · T2: Trang không có công ty sở hữu (chuyển tay)
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id, phu_trach_id, tu_dong) values
  ('70000000-0000-0000-0000-000000052b01', '30000000-0000-0000-0000-000000052b01', (select v from t where k = 'mkt_ct'), 'facebook', '525301', 'Trang T1', (select v from t where k = 'mkt'),
   '10000000-0000-0000-0000-000000052d02', '20000000-0000-0000-0000-000000052b03', '{"tao_the": "du_ten_sdt", "tim_sdt": true}'),
  ('70000000-0000-0000-0000-000000052b02', '30000000-0000-0000-0000-000000052b01', (select v from t where k = 'mkt_ct'), 'facebook', '525302', 'Trang T2', (select v from t where k = 'mkt'),
   null, null, '{"tao_the": "du_ten_sdt", "tim_sdt": true}');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000052b01', 'v1:token-ma-hoa'), ('70000000-0000-0000-0000-000000052b02', 'v1:token-ma-hoa');

-- ═════════════ KENH-2 (a): webhook, SĐT lạ gõ trùng khách V → KHÔNG ghép ═════════════
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '525301', 'psid-1', 'Kẻ Lạ', 'vao', 'm.1', 'Tên em Lạ, sđt 0912345678', '[]', now());
  assert (r ->> 'da_chuyen')::boolean and (r ->> 'the_moi')::boolean, 'đã tự chuyển sang CRM của B';
  insert into t values ('crm1', (r ->> 'ban_ghi_id')::uuid), ('ht1', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ declare b public.ban_ghi; d public.doi_tac; begin
  select * into b from public.ban_ghi where id = pg_temp.v('crm1');
  assert b.cong_ty_id = '10000000-0000-0000-0000-000000052d02', 'thẻ ở B';
  assert b.doi_tac_id <> '50000000-0000-0000-0000-000000052b01', 'KENH-2: thẻ lead từ webhook gắn vào khách V có sẵn';
  select * into d from public.doi_tac where id = b.doi_tac_id;
  assert d.cong_ty_id = '10000000-0000-0000-0000-000000052d02' and d.sdt = '0912345678', 'bản khách mới ở B, có SĐT';
  assert d.trung_voi_doi_tac_id = '50000000-0000-0000-0000-000000052b01', 'đánh dấu trùng SĐT với V';
  assert d.nguon_doi_tac_id = (select doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht1')), 'ghi nguồn bản chép';
  insert into t values ('n1', d.id), ('mkt_d1', d.nguon_doi_tac_id);
  assert (select ten from public.doi_tac where id = '50000000-0000-0000-0000-000000052b01') = 'Khách V', 'V không bị đổi';
end $$;
-- S (người được giao): thấy bản mới, KHÔNG thấy V
select pg_temp.la('00000000-0000-0000-0000-000000052b03');
do $$ begin
  assert exists (select 1 from public.doi_tac where id = pg_temp.v('n1')), 'S thấy bản khách mới';
  assert not exists (select 1 from public.doi_tac where id = '50000000-0000-0000-0000-000000052b01'), 'KENH-2: S thấy khách V qua thẻ lead';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000052d02', '50000000-0000-0000-0000-000000052b01', '{"ten": "S sửa trộm"}');
    raise exception 'LỖI: KENH-2: S sửa được khách V'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- cùng người nhắn lại (thẻ CRM cũ đã đóng) → dùng lại bản chép, không đẻ thêm bản khách
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('crm1');
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '525301', 'psid-1', 'Kẻ Lạ', 'vao', 'm.2', 'Em muốn đặt thêm', '[]', now());
  assert (r ->> 'the_moi')::boolean and (r ->> 'ban_ghi_id')::uuid <> pg_temp.v('crm1'), 'thẻ mới';
  insert into t values ('crm1b', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select doi_tac_id from public.ban_ghi where id = pg_temp.v('crm1b')) = pg_temp.v('n1'), 'dùng lại bản chép cũ';
  assert (select count(*) from public.doi_tac where nguon_doi_tac_id = pg_temp.v('mkt_d1')) = 1, 'chỉ một bản chép cho một người nhắn';
end $$;

-- ═════════════ KENH-2 (b): chuyển tay ═════════════
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '525302', 'psid-2', 'Lan Lạ', 'vao', 'm.1', 'sđt 0912345678', '[]', now());
  assert not (r ->> 'da_chuyen')::boolean and r ->> 'ban_ghi_id' is not null, 'thẻ ở Marketing';
  insert into t values ('mkt2', (r ->> 'ban_ghi_id')::uuid);
  r := public.ghi_tin_khach('facebook', '525302', 'psid-3', 'Mai Lạ', 'vao', 'm.1', 'sđt 0912345678', '[]', now());
  insert into t values ('mkt3', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
-- QMB xem được V → ghép như cũ
select pg_temp.la('00000000-0000-0000-0000-000000052b01');
do $$ declare v uuid; begin
  v := public.chuyen_lead_cong_ty(pg_temp.v('mkt2'), '10000000-0000-0000-0000-000000052d02');
  assert (select doi_tac_id from public.ban_ghi where id = v) = '50000000-0000-0000-0000-000000052b01', 'chuyển tay bởi người xem được V → ghép vào V';
end $$;
reset role;
-- QM không xem được khách của B → không ghép, tạo bản mới đánh dấu trùng
select pg_temp.la('00000000-0000-0000-0000-000000052b02');
do $$ declare v uuid; begin
  v := public.chuyen_lead_cong_ty(pg_temp.v('mkt3'), '10000000-0000-0000-0000-000000052d02');
  insert into t values ('crm3', v);
end $$;
reset role;
do $$ declare d public.doi_tac; begin
  select x.* into d from public.ban_ghi b join public.doi_tac x on x.id = b.doi_tac_id where b.id = pg_temp.v('crm3');
  assert d.id <> '50000000-0000-0000-0000-000000052b01', 'KENH-2: người không xem được V mà ghép được vào V';
  assert d.trung_voi_doi_tac_id = '50000000-0000-0000-0000-000000052b01', 'đánh dấu trùng V';
end $$;

-- khách nguồn do nhân viên nhập (nguon = nhap_tay) → ghép như cũ, kể cả đường tự động
do $$ declare v_d uuid; v_b uuid; v_crm uuid; begin
  insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, ten, sdt, nguon, tao_boi)
  values ('30000000-0000-0000-0000-000000052b01', pg_temp.v('mkt_ct'), 'Khách nhập tay', '0912345678', 'nhap_tay', '20000000-0000-0000-0000-000000052b02') returning id into v_d;
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
  values ('30000000-0000-0000-0000-000000052b01', pg_temp.v('mkt_ct'), pg_temp.v('mkt'),
          (select id from public.module_buoc where module_id = pg_temp.v('mkt') and loai = 'bat_dau' order by thu_tu limit 1), 9001, 'nhập tay', v_d) returning id into v_b;
  v_crm := public.chuyen_lead_noi_bo(v_b, '10000000-0000-0000-0000-000000052d02', null, null);
  assert (select doi_tac_id from public.ban_ghi where id = v_crm) = '50000000-0000-0000-0000-000000052b01', 'nhap_tay: ghép vào V';
end $$;

-- ═════════════ PII-6: SĐT không chảy ngược khi thẻ đích đổi sang khách khác ═════════════
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '525301', 'psid-4', 'Hoa Lạ', 'vao', 'm.1', 'sđt 0933333333', '[]', now());
  insert into t values ('crm4', (r ->> 'ban_ghi_id')::uuid), ('mkt_d4', (select doi_tac_id from public.kh_hoi_thoai where id = (r ->> 'hoi_thoai_id')::uuid));
end $$;
reset role;
update public.doi_tac set sdt = null where id = pg_temp.v('mkt_d4');
do $$ begin
  assert public.sdt_ban_chep(pg_temp.v('mkt_d4')) = '0933333333', 'SĐT ở bản chép chảy về đúng khi thẻ đích còn gắn bản chép';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000052b04');
do $$ begin perform public.gan_doi_tac(pg_temp.v('crm4'), '50000000-0000-0000-0000-000000052b02'); end $$;
reset role;
do $$ begin
  assert public.sdt_ban_chep(pg_temp.v('mkt_d4')) is distinct from '0900000001', 'PII-6: SĐT của khách Y chảy ngược về Marketing';
  assert public.sdt_ban_chep(pg_temp.v('mkt_d4')) is null, 'thẻ đích đã sang khách khác: không còn số để chảy';
end $$;
-- hàm nội bộ không mở cho client
do $$ begin
  assert not has_function_privilege('authenticated', 'public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid, boolean)', 'execute'), 'chuyen_lead_noi_bo mở cho authenticated';
  assert not has_function_privilege('authenticated', 'public.sdt_ban_chep(uuid)', 'execute'), 'sdt_ban_chep mở cho authenticated';
end $$;
rollback;
