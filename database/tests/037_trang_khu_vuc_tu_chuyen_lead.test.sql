-- Kiểm 037: người phụ trách + khu vực theo công ty sở hữu; lead mới tự chuyển sang CRM công ty sở hữu (giao người, gắn khu vực,
-- hội thoại đi theo); chuyển lỗi thì giữ ở Marketing; chia lead tay dùng cấu hình Trang; người nhận trả lời được trên thẻ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- QT = quản lý Marketing chung · N1 = nhân viên Marketing · NK = nhân viên Metalla · NK2 = nhân viên Aaa
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000370' || x)::uuid, 'u37' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000037a01', 'h-037', 'H37');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000037a02', 'h-037b', 'H37 khác');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000037a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000037a01' and ma = 'marketing';
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000037c01', '30000000-0000-0000-0000-000000037a01', 'ct37-metalla', 'Metalla 37'),
  ('10000000-0000-0000-0000-000000037c02', '30000000-0000-0000-0000-000000037a02', 'ct37-khac', 'Công ty HST khác'),
  ('10000000-0000-0000-0000-000000037c03', '30000000-0000-0000-0000-000000037a01', 'ct37-aaa', 'Aaa 37');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k, unnest(array['10000000-0000-0000-0000-000000037c01', '10000000-0000-0000-0000-000000037c03']::uuid[]) c
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000037a01' and k.ma = 'kinh_doanh'
on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten, dang_hoat_dong) values
  ('40000000-0000-0000-0000-000000037b01', '10000000-0000-0000-0000-000000037c01', 'HCM 37', true),
  ('40000000-0000-0000-0000-000000037b02', '10000000-0000-0000-0000-000000037c01', 'Đã đóng 37', false),
  ('40000000-0000-0000-0000-000000037b03', '10000000-0000-0000-0000-000000037c03', 'Aaa HN 37', true);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000370' || x)::uuid, '30000000-0000-0000-0000-000000037a01', ('00000000-0000-0000-0000-0000000370' || x)::uuid, '37-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000037001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000037002', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000037003', '10000000-0000-0000-0000-000000037c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000037004', '10000000-0000-0000-0000-000000037c03', 'nhan_vien', '2024-01-01');
-- 352 (KENH-1): chọn công ty khác làm nơi nhận cần là quản trị HST hoặc có nhan_vien.xem ở công ty đó → QT là quản trị HST
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000037a01', '20000000-0000-0000-0000-000000037001');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000037a01', '30000000-0000-0000-0000-000000037a01', (select v from t where k = 'mkt_ct'), 'facebook', '373737', 'Trang 37',
        (select v from t where k = 'mkt'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000037a01', 'v1:token-ma-hoa');

-- ── Lựa chọn theo công ty đang chọn; ràng buộc khi lưu ──
select pg_temp.la('00000000-0000-0000-0000-000000037001');
do $$ declare r jsonb; begin
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000037a01', '10000000-0000-0000-0000-000000037c01');
  assert (select array_agg(x ->> 'ho_ten') from jsonb_array_elements(r -> 'nguoi') x) = array['37-03'], 'chỉ nhân viên đang làm của Metalla';
  assert (select array_agg(x ->> 'ten') from jsonb_array_elements(r -> 'khu_vuc') x) = array['HCM 37'], 'khu vực đang dùng của Metalla';
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000037a01');
  assert (select array_agg(x ->> 'ho_ten' order by x ->> 'ho_ten') from jsonb_array_elements(r -> 'nguoi') x) = array['37-01', '37-02'],
    'chưa chọn công ty: người của Marketing chung';
  assert jsonb_array_length(r -> 'khu_vuc') = 0, 'chưa chọn công ty: không có khu vực';
  r := public.ket_noi_lua_chon('70000000-0000-0000-0000-000000037a01', '10000000-0000-0000-0000-000000037c02');
  assert (select array_agg(x ->> 'ho_ten' order by x ->> 'ho_ten') from jsonb_array_elements(r -> 'nguoi') x) = array['37-01', '37-02'],
    'công ty HST khác: không lộ người / khu vực của nó';
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000037a01', '10000000-0000-0000-0000-000000037c01', '20000000-0000-0000-0000-000000037002', null);
    raise exception 'LỖI: phụ trách là người Marketing khi đã chọn Metalla'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000037a01', '10000000-0000-0000-0000-000000037c01', null, '40000000-0000-0000-0000-000000037b03');
    raise exception 'LỖI: khu vực của công ty khác'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000037a01', '10000000-0000-0000-0000-000000037c01', null, '40000000-0000-0000-0000-000000037b02');
    raise exception 'LỖI: khu vực đã đóng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000037a01', null, null, '40000000-0000-0000-0000-000000037b01');
    raise exception 'LỖI: khu vực không có công ty sở hữu'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.dat_so_huu_ket_noi('70000000-0000-0000-0000-000000037a01', '10000000-0000-0000-0000-000000037c01',
                                    '20000000-0000-0000-0000-000000037003', '40000000-0000-0000-0000-000000037b01');
  begin perform public.chuyen_lead_noi_bo(null, null, null, null); raise exception 'LỖI: người dùng gọi được phần chuyển không kiểm quyền';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select khu_vuc_id from public.ket_noi_kenh where id = '70000000-0000-0000-0000-000000037a01') = '40000000-0000-0000-0000-000000037b01', 'đã lưu khu vực';
end $$;

-- ── Khách nhắn lần đầu → tự chuyển sang CRM Metalla, giao NK, gắn khu vực; tin sau vào cùng thẻ ──
update public.ket_noi_kenh set tu_dong = '{"giao_nguoi": {"bat": true, "vai_tro": "nhan_vien"}, "bao_lead_moi": true, "tim_sdt": true}'
where id = '70000000-0000-0000-0000-000000037a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '373737', 'psid-a', 'Khách A', 'vao', 'm.a1', 'Báo giá tủ bếp', '[]', now());
  assert (r ->> 'da_chuyen')::boolean and (r ->> 'the_moi')::boolean, 'đã chuyển';
  insert into t values ('crm_a', (r ->> 'ban_ghi_id')::uuid), ('ht_a', (r ->> 'hoi_thoai_id')::uuid);
  r := public.ghi_tin_khach('facebook', '373737', 'psid-a', 'Khách A', 'vao', 'm.a2', 'Số tôi 0912345678', '[]', now());
  assert (r ->> 'ban_ghi_id')::uuid = pg_temp.v('crm_a') and not (r ->> 'the_moi')::boolean, 'tin sau vào cùng thẻ CRM';
end $$;
reset role;
do $$ declare b public.ban_ghi; v_nguon uuid; begin
  select * into b from public.ban_ghi where id = pg_temp.v('crm_a');
  assert b.cong_ty_id = '10000000-0000-0000-0000-000000037c01', 'thẻ ở Metalla';
  assert (select ma from public.module where id = b.module_id) = 'crm', 'thẻ CRM';
  assert b.phu_trach_id = '20000000-0000-0000-0000-000000037003', 'giao NK';
  assert b.khu_vuc_id = '40000000-0000-0000-0000-000000037b01', 'gắn khu vực';
  select nguon_id into v_nguon from public.ban_ghi_lien_ket where dich_id = b.id and canh_id = 'chuyen_cong_ty';
  assert (select ket_thuc_luc is not null and cong_ty_id = pg_temp.v('mkt_ct') and phu_trach_id is null from public.ban_ghi where id = v_nguon),
    'thẻ Marketing đóng (thắng), không giao người Marketing';
  assert (select ban_ghi_id from public.kh_hoi_thoai where id = pg_temp.v('ht_a')) = b.id, 'hội thoại theo thẻ CRM';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht_a') and ban_ghi_id = b.id) = 2, 'cả 2 tin gắn thẻ CRM';
  assert (select sdt from public.doi_tac where id = b.doi_tac_id) is not null, 'SĐT điền cả vào khách bên công ty nhận';
  assert (select count(*) from public.thong_bao where ban_ghi_id = b.id and nhan_vien_id = '20000000-0000-0000-0000-000000037003') >= 1, 'báo NK';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id = v_nguon), 'không báo lead mới bên Marketing';
end $$;

-- ── NK thấy hội thoại trên thẻ và trả lời được ──
select pg_temp.la('00000000-0000-0000-0000-000000037003');
do $$ declare r jsonb; begin
  r := public.hoi_thoai_cua_the(pg_temp.v('crm_a'));
  assert jsonb_array_length(r) = 2, 'hai tin';
  assert (r -> 0 ->> 'hoi_thoai_id')::uuid = pg_temp.v('ht_a') and (r -> 0 ->> 'cua_the')::boolean, 'có id hội thoại của thẻ';
  perform public.gui_tin_khach(pg_temp.v('ht_a'), 'Chào anh, em gửi báo giá');
end $$;
reset role;

-- ── Công ty sở hữu không nhận được (sai HST) → giữ ở Marketing, giao như cũ, không mất tin ──
-- 361 (ISO-4): khoá ngoại ghép (cong_ty_so_huu_id, he_sinh_thai_id) chặn trạng thái này ở CSDL; bỏ tạm trong giao dịch test
--   để vẫn kiểm nhánh phòng thủ của hàm (dữ liệu cũ). "if exists": chạy được cả với --max trước 361.
do $$ begin
  if exists (select 1 from pg_constraint where conname = 'ket_noi_kenh_ct_so_huu_cung_hst') then
    begin
      update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000037c02' where id = '70000000-0000-0000-0000-000000037a01';
      raise exception '361: khoá ngoại ghép không chặn công ty sở hữu khác HST';
    exception when foreign_key_violation then null;
    end;
  end if;
end $$;
alter table public.ket_noi_kenh drop constraint if exists ket_noi_kenh_ct_so_huu_cung_hst;
update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000037c02', khu_vuc_id = null, phu_trach_id = null
where id = '70000000-0000-0000-0000-000000037a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '373737', 'psid-b', 'Khách B', 'vao', 'm.b1', 'Hỏi giá', '[]', now());
  assert not (r ->> 'da_chuyen')::boolean, 'không chuyển';
  insert into t values ('mkt_b', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
do $$ begin
  assert (select cong_ty_id = pg_temp.v('mkt_ct') and ket_thuc_luc is null and phu_trach_id = '20000000-0000-0000-0000-000000037002'
          from public.ban_ghi where id = pg_temp.v('mkt_b')), 'thẻ ở Marketing, tự giao N1';
  assert exists (select 1 from public.kh_tin_nhan where ban_ghi_id = pg_temp.v('mkt_b')), 'tin vẫn được ghi';
end $$;

-- ── Chia lead tay về đúng công ty sở hữu → dùng người + khu vực của Trang; hội thoại đi theo ──
update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000037c01', phu_trach_id = '20000000-0000-0000-0000-000000037003',
  khu_vuc_id = '40000000-0000-0000-0000-000000037b01' where id = '70000000-0000-0000-0000-000000037a01';
select pg_temp.la('00000000-0000-0000-0000-000000037004');
do $$ begin
  begin perform public.chuyen_lead_cong_ty(pg_temp.v('mkt_b'), '10000000-0000-0000-0000-000000037c01'); raise exception 'LỖI: người công ty khác chuyển được thẻ Marketing';
    exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000037001');
do $$ declare v uuid; begin
  v := public.chuyen_lead_cong_ty(pg_temp.v('mkt_b'), '10000000-0000-0000-0000-000000037c01');
  insert into t values ('crm_b', v);
end $$;
reset role;
do $$ begin
  assert (select phu_trach_id = '20000000-0000-0000-0000-000000037003' and khu_vuc_id = '40000000-0000-0000-0000-000000037b01'
          from public.ban_ghi where id = pg_temp.v('crm_b')), 'chia tay: dùng người + khu vực của Trang';
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = pg_temp.v('mkt_b')), 'thẻ Marketing đóng';
  assert (select ban_ghi_id from public.kh_hoi_thoai h join public.doi_tac_kenh d on d.doi_tac_id = h.doi_tac_id where d.ma = 'psid-b') = pg_temp.v('crm_b'),
    'hội thoại đi theo thẻ CRM';
end $$;

-- ── Chia tay sang công ty KHÁC công ty sở hữu → không mang người / khu vực của Trang ──
update public.ket_noi_kenh set cong_ty_so_huu_id = null, phu_trach_id = null, khu_vuc_id = null where id = '70000000-0000-0000-0000-000000037a01';
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '373737', 'psid-c', 'Khách C', 'vao', 'm.c1', 'Xin chào', '[]', now());
  insert into t values ('mkt_c', (r ->> 'ban_ghi_id')::uuid);
end $$;
reset role;
update public.ket_noi_kenh set cong_ty_so_huu_id = '10000000-0000-0000-0000-000000037c01', phu_trach_id = '20000000-0000-0000-0000-000000037003',
  khu_vuc_id = '40000000-0000-0000-0000-000000037b01' where id = '70000000-0000-0000-0000-000000037a01';
select pg_temp.la('00000000-0000-0000-0000-000000037001');
do $$ declare v uuid; begin
  v := public.chuyen_lead_cong_ty(pg_temp.v('mkt_c'), '10000000-0000-0000-0000-000000037c03');
  insert into t values ('crm_c', v);
end $$;
reset role;
do $$ begin
  assert (select cong_ty_id = '10000000-0000-0000-0000-000000037c03' and phu_trach_id is null and khu_vuc_id is null
          from public.ban_ghi where id = pg_temp.v('crm_c')), 'công ty khác: không mang người / khu vực';
end $$;
rollback;
