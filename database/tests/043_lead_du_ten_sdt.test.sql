-- Kiểm 043: chỉ tạo lead khi đủ tên + SĐT — chờ thì vẫn ghi tin, hộp thư vẫn thấy / trả lời được, trả lời tự động vẫn chạy;
-- có SĐT trong tin rồi có tên sau → tạo thẻ, chuyển công ty sở hữu, gắn tin cũ; đủ ngay tin đầu → tạo ngay. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000430' || x)::uuid, 'u43' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000043a01', 'h-043', 'H43');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000043a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000043a01' and ma = 'marketing';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000043c01', '30000000-0000-0000-0000-000000043a01', 'ct43', 'Metalla 43');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000043c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000043a01' and k.ma = 'kinh_doanh' on conflict do nothing;
-- QT = quản lý Marketing chung · NK = nhân viên Metalla
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000430' || x)::uuid, '30000000-0000-0000-0000-000000043a01', ('00000000-0000-0000-0000-0000000430' || x)::uuid, '43-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000043001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000043002', '10000000-0000-0000-0000-000000043c01', 'nhan_vien', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, cong_ty_so_huu_id, phu_trach_id)
values ('70000000-0000-0000-0000-000000043a01', '30000000-0000-0000-0000-000000043a01', (select v from t where k = 'mkt_ct'), 'facebook', '434343', 'Trang 43',
        (select v from t where k = 'mkt'), '10000000-0000-0000-0000-000000043c01', '20000000-0000-0000-0000-000000043002');
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000043a01', 'v1:t');

-- ── Bật "chỉ tạo khi đủ tên + SĐT" qua màn Tự động; giá trị lạ bị từ chối ──
select pg_temp.la('00000000-0000-0000-0000-000000043001');
do $$ begin
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000043a01', '{"tao_the": "co_khi"}'); raise exception 'LỖI: nhận giá trị lạ';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000043a01',
    '{"tao_the": "du_ten_sdt", "tra_loi_tin_dau": {"bat": true, "noi_dung": "Anh/chị cho em xin SĐT ạ"}}');
end $$;
reset role;

-- ── Khách A: tin đầu chưa tên, chưa SĐT → không tạo thẻ; tin vẫn ghi; trả lời tự động vẫn chạy; nhật ký "Chờ tên + SĐT" ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-a', null, 'vao', 'm.1', 'Báo giá tủ bếp', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb and not (r ->> 'the_moi')::boolean, 'chưa tạo thẻ';
  insert into t values ('ht_a', (r ->> 'hoi_thoai_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_a') and chieu = 'vao' and ban_ghi_id is null) = 1, 'tin ghi, chưa thẻ';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_a') and chieu = 'ra') = 1, 'vẫn trả lời tự động';
  assert (select chi_tiet from public.tu_dong_nhat_ky where hoi_thoai_id = pg_temp.v('ht_a') and viec = 'tao_lead' order by id desc limit 1) = 'Chờ tên + SĐT';
end $$;

-- ── Hộp thư: QT thấy + trả lời được hội thoại chưa có thẻ; NK (công ty khác) không thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000043001');
do $$ declare r jsonb; begin
  r := public.hop_thu(pg_temp.v('mkt_ct'));
  assert (select count(*) from jsonb_array_elements(r) x where (x ->> 'id')::uuid = pg_temp.v('ht_a')) = 1, 'QT thấy trong hộp thư';
  r := public.hop_thu_chi_tiet(pg_temp.v('ht_a'));
  assert jsonb_array_length(r -> 'tin') = 2 and (r ->> 'duoc_tra_loi')::boolean, 'thấy tin + được trả lời';
  perform public.gui_tin_khach(pg_temp.v('ht_a'), 'Anh cho em xin số điện thoại nhé');
  perform public.hop_thu_da_doc(pg_temp.v('ht_a'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000043002');
do $$ begin
  begin perform public.hop_thu_chi_tiet(pg_temp.v('ht_a')); raise exception 'LỖI: NK xem được'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Khách gửi SĐT (chưa có tên) → lấy số, vẫn chờ tên; lý do chờ đổi thì ghi lại ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-a', null, 'vao', 'm.2', 'Số em 0912 345 678', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb, 'vẫn chưa thẻ (thiếu tên)';
end $$;
reset role;
do $$ begin
  assert (select d.sdt from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id where h.id = pg_temp.v('ht_a')) = '0912345678', 'đã lấy SĐT';
  assert (select chi_tiet from public.tu_dong_nhat_ky where hoi_thoai_id = pg_temp.v('ht_a') and viec = 'tao_lead' order by id desc limit 1) = 'Chờ tên';
end $$;

-- ── Lấy được tên → tạo thẻ, chuyển sang CRM Metalla, giao NK, tin cũ gắn vào thẻ ──
select pg_temp.may();
do $$ begin perform public.dat_ten_khach('facebook', '434343', 'psid-a', 'Nguyễn Lan'); end $$;
reset role;
do $$ declare v_crm uuid; v_mkt uuid; begin
  select ban_ghi_id into v_crm from public.kh_hoi_thoai where id = pg_temp.v('ht_a');
  assert v_crm is not null, 'đã có thẻ';
  assert (select cong_ty_id = '10000000-0000-0000-0000-000000043c01' and phu_trach_id = '20000000-0000-0000-0000-000000043002'
          from public.ban_ghi where id = v_crm), 'thẻ CRM Metalla, giao NK';
  assert (select tieu_de like 'Nguyễn Lan — %' from public.ban_ghi where id = v_crm), 'tiêu đề có tên thật';
  assert (select d.sdt from public.ban_ghi b join public.doi_tac d on d.id = b.doi_tac_id where b.id = v_crm) = '0912345678', 'khách CRM có SĐT';
  select nguon_id into v_mkt from public.ban_ghi_lien_ket where dich_id = v_crm and canh_id = 'chuyen_cong_ty';
  assert not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_a') and ban_ghi_id is null), 'không còn tin chưa gắn thẻ';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_a') and ban_ghi_id = v_crm) = 4, 'tin lúc chờ gắn thẻ CRM (người nhận thấy cả trong hộp thư)';
  assert (select ket_qua from public.tu_dong_nhat_ky where hoi_thoai_id = pg_temp.v('ht_a') and viec = 'tao_lead' order by id desc limit 1) = 'xong';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000043002');
do $$ begin
  assert jsonb_array_length(public.hoi_thoai_cua_the((select ban_ghi_id from public.kh_hoi_thoai where id = pg_temp.v('ht_a')))) = 4,
    'người nhận thấy cả hội thoại trên thẻ CRM';
end $$;
reset role;

-- ── Khách B: có tên ngay + SĐT trong tin đầu → tạo thẻ ngay ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-b', 'Trần Hoa', 'vao', 'm.b1', 'Gọi em 0987 654 321', '[]', now());
  assert (r ->> 'the_moi')::boolean and (r ->> 'da_chuyen')::boolean, 'đủ ngay: tạo + chuyển';
  insert into t values ('ht_b', (r ->> 'hoi_thoai_id')::uuid), ('crm_b', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;

-- ── Khách B quay lại sau khi thẻ CRM đã đóng; SĐT chỉ còn ở bản bên CRM → vẫn đủ, tạo thẻ mới, SĐT chép về ──
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('crm_b');
update public.doi_tac set sdt = null where id = (select doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht_b'));
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-b', 'Trần Hoa', 'vao', 'm.b2', 'Em muốn đặt thêm', '[]', now());
  assert (r ->> 'the_moi')::boolean and (r ->> 'ban_ghi_id')::uuid <> pg_temp.v('crm_b'), 'thẻ mới';
  insert into t values ('crm_b2', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select sdt from public.doi_tac where id = (select doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht_b'))) = '0987654321', 'SĐT chép về';
end $$;

-- ── Khách B quay lại lần nữa, không còn SĐT ở đâu → chờ: hội thoại về hộp thư Marketing, tin mới QT thấy (không bị ẩn) ──
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('crm_b2');
update public.doi_tac set sdt = null where id in ((select doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht_b')),
  (select doi_tac_id from public.ban_ghi where id = pg_temp.v('crm_b')), (select doi_tac_id from public.ban_ghi where id = pg_temp.v('crm_b2')));
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-b', 'Trần Hoa', 'vao', 'm.b3', 'Shop còn hàng không', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb, 'đang chờ SĐT';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000043001');
do $$ declare r jsonb; begin
  assert (select count(*) from jsonb_array_elements(public.hop_thu(pg_temp.v('mkt_ct'))) x where (x ->> 'id')::uuid = pg_temp.v('ht_b')) = 1, 'QT thấy';
  r := public.hop_thu_chi_tiet(pg_temp.v('ht_b'));
  assert (select count(*) from jsonb_array_elements(r -> 'tin') x where x ->> 'noi_dung' = 'Shop còn hàng không') = 1, 'tin mới không bị ẩn';
end $$;
reset role;

-- ── Khách C: có tên, gửi số của shop → không lấy số đó, vẫn chờ SĐT ──
update public.ket_noi_kenh set tu_dong = tu_dong || '{"sdt_trang": ["0909111222"]}' where id = '70000000-0000-0000-0000-000000043a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-c', 'Lê Minh', 'vao', 'm.c1', 'Số shop 0909 111 222 phải không', '[]', now());
  assert r -> 'ban_ghi_id' = 'null'::jsonb, 'số shop không tính';
  assert (select chi_tiet from public.tu_dong_nhat_ky where hoi_thoai_id = (r ->> 'hoi_thoai_id')::uuid and viec = 'tao_lead' order by id desc limit 1) = 'Chờ SĐT';
end $$;
reset role;

-- ── Trang để "luon" → như cũ: tạo thẻ ngay tin đầu ──
update public.ket_noi_kenh set tu_dong = tu_dong || '{"tao_the": "luon"}' where id = '70000000-0000-0000-0000-000000043a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '434343', 'psid-d', null, 'vao', 'm.d1', 'Hi', '[]', now());
  assert (r ->> 'the_moi')::boolean, 'luon: tạo ngay';
end $$;
reset role;
rollback;
