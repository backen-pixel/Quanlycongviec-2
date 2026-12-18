-- Kiểm 609 (T-500, soát bù PR #29: T-486, soát bù SB29 "NÊN SỬA" của Codex miền a #12): đợt thanh toán đã có khoản thu của CÔNG TY CŨ không bị công ty mới xoá / đổi.
--   Trước 609 (đỏ): luu_dot_tt (481) kiểm quyền theo công ty ĐANG giữ thẻ, nên sau doi_cong_ty_crm A → B, quản trị B xoá đợt (khoá ngoại đặt dot_id của khoản thu
--   lịch sử của A thành null) hoặc đổi tên / số tiền / hạn đợt (nhãn đợt trong sổ thu của A đổi theo). Tiền vẫn đúng nhưng vết của A bị sửa bởi công ty khác.
--   Sau 609: đợt có khoản thu (kể cả dòng đảo) của chứng từ thuộc công ty khác công ty đang giữ thẻ → xoá / đổi tên / số tiền / hạn bị chặn (42501), kể cả quản trị HST
--   (cùng quy tắc 599 kiem_quyen_chung_tu: chứng từ công ty cũ chỉ đọc). Đợt không dính khoản thu công ty cũ, thêm đợt mới, đổi thứ tự: vẫn làm được.
--   TEST CHÉO CÔNG TY (luật 25/11): NV công ty C (quản trị C), kế toán A (đã rời thẻ), quản trị B, quản trị HST; đối chứng thẻ chưa đổi công ty (A giữ nguyên).
--   01 SALE A (phụ trách) · 02 KẾ TOÁN A (xem tiền toàn công ty A) · 03 QUẢN TRỊ B · 04 QUẢN TRỊ C · 05 QT HST. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- sqlstate + câu lỗi ('OK' nếu chạy được)
create function pg_temp.err(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK'; exception when others then return sqlstate || ' ' || sqlerrm; end $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006090' || x)::uuid, 'u609' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000609a01', 'h-609', 'H609');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000609c01', '30000000-0000-0000-0000-000000609a01', 'a609', 'Công ty A 609'),
  ('10000000-0000-0000-0000-000000609c02', '30000000-0000-0000-0000-000000609a01', 'b609', 'Công ty B 609'),
  ('10000000-0000-0000-0000-000000609c03', '30000000-0000-0000-0000-000000609a01', 'c609', 'Công ty C 609');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k join public.cong_ty c on c.he_sinh_thai_id = k.he_sinh_thai_id
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000609a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006090' || x)::uuid, '30000000-0000-0000-0000-000000609a01', ('00000000-0000-0000-0000-0000006090' || x)::uuid, 'NV 609-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000609001', '10000000-0000-0000-0000-000000609c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000609002', '10000000-0000-0000-0000-000000609c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000609003', '10000000-0000-0000-0000-000000609c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000609004', '10000000-0000-0000-0000-000000609c03', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000609a01', '20000000-0000-0000-0000-000000609005');
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
select '30000000-0000-0000-0000-000000609a01', '20000000-0000-0000-0000-000000609002', '10000000-0000-0000-0000-000000609c01', q, 'cong_ty'
from unnest(array['crm.xem', 'crm.xem_nhay_cam', 'crm.sua']) q;

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.err(text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000609a01'), ('a', '10000000-0000-0000-0000-000000609c01'),
  ('b', '10000000-0000-0000-0000-000000609c02'), ('c', '10000000-0000-0000-0000-000000609c03');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select 'd_mo', id from public.module_buoc where pipeline_id = (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;

-- đợt hiện tại của thẻ (bằng quyền gốc), kèm thay đổi: p_sua = { "<tên đợt cũ>": {trường đổi} hoặc null = bỏ đợt }; kết quả gửi thẳng luu_dot_tt
create function pg_temp.dot(p_the text, p_sua jsonb default '{}') returns jsonb language sql security definer as $$
  select coalesce(jsonb_agg(s.x order by s.thu_tu), '[]') from (
    select d.thu_tu, case when p_sua -> d.ten = 'null'::jsonb then null
                          else jsonb_build_object('id', d.id, 'ten', d.ten, 'so_tien', d.so_tien, 'han', d.han) || coalesce(p_sua -> d.ten, '{}') end x
    from public.ban_ghi_dot_tt d where d.ban_ghi_id = pg_temp.v(p_the)) s where s.x is not null $$;
create function pg_temp.luu(p_the text, p_ds jsonb) returns text language sql as $$
  select pg_temp.err(format('select public.luu_dot_tt(%L, %L::jsonb)', pg_temp.v(p_the), p_ds::text)) $$;
create function pg_temp.so_dot(p_the text) returns int language sql security definer as $$ select count(*)::int from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v(p_the) $$;
create function pg_temp.dot_cua_thu(p_hd text) returns int language sql security definer as $$
  select count(*)::int from public.khoan_thu where chung_tu_id = pg_temp.v(p_hd) and dot_id is not null $$;
create function pg_temp.ten_dot(p_the text, p_n int) returns text language sql security definer as $$
  select ten from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v(p_the) order by thu_tu offset p_n - 1 limit 1 $$;
grant execute on function pg_temp.dot(text, jsonb), pg_temp.luu(text, jsonb), pg_temp.so_dot(text), pg_temp.dot_cua_thu(text), pg_temp.ten_dot(text, int) to authenticated;

-- Deal d1 (sẽ đổi A → B): đợt Cọc / Giữa / Cuối; hoá đơn A 10 tr; thu 300.000 vào đợt Cọc rồi đảo lại (dòng đảo cũng gắn đợt Cọc)
-- Deal d2 (ở lại A): đợt Cọc 2 + một khoản thu của A, không đổi công ty — đối chứng
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000609b01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 61, 'Deal 609', '20000000-0000-0000-0000-000000609001', '20000000-0000-0000-0000-000000609001'),
  ('50000000-0000-0000-0000-000000609b02', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 62, 'Deal 609 ở lại A', '20000000-0000-0000-0000-000000609001', '20000000-0000-0000-0000-000000609001');
insert into t values ('d1', '50000000-0000-0000-0000-000000609b01'), ('d2', '50000000-0000-0000-0000-000000609b02');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia) values (pg_temp.v('d1'), 1, 'Tủ bếp 609', 'md', 2, 5000000), (pg_temp.v('d2'), 1, 'Tủ bếp 609b', 'md', 1, 5000000);
insert into public.ban_ghi_dot_tt (id, ban_ghi_id, thu_tu, ten, so_tien, han) values
  ('a0000000-0000-0000-0000-000000609f01', pg_temp.v('d1'), 1, 'Cọc', 3000000, current_date + 30),
  ('a0000000-0000-0000-0000-000000609f02', pg_temp.v('d1'), 2, 'Giữa', 4000000, current_date + 60),
  ('a0000000-0000-0000-0000-000000609f03', pg_temp.v('d1'), 3, 'Cuối', 3000000, current_date + 90),
  ('a0000000-0000-0000-0000-000000609f04', pg_temp.v('d2'), 1, 'Cọc 2', 5000000, current_date + 30);
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, han, tong_tien) values
  ('70000000-0000-0000-0000-000000609e01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'hoa_don', 12, 'chua_thu', null, 10000000),
  ('70000000-0000-0000-0000-000000609e02', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d2'), 'hoa_don', 13, 'chua_thu', null, 5000000);
insert into t values ('hd1', '70000000-0000-0000-0000-000000609e01'), ('hd2', '70000000-0000-0000-0000-000000609e02');
insert into public.khoan_thu (id, chung_tu_id, dot_id, so_tien, ngay, ghi_chu) values
  ('80000000-0000-0000-0000-000000609f01', pg_temp.v('hd1'), 'a0000000-0000-0000-0000-000000609f01', 300000, current_date, 'Thu cọc A'),
  ('80000000-0000-0000-0000-000000609f02', pg_temp.v('hd2'), 'a0000000-0000-0000-0000-000000609f04', 500000, current_date, 'Thu cọc A d2');
insert into public.khoan_thu (chung_tu_id, dot_id, so_tien, ngay, dao_cua_id, ly_do)
values (pg_temp.v('hd1'), 'a0000000-0000-0000-0000-000000609f01', -300000, current_date, '80000000-0000-0000-0000-000000609f01', 'Thu nhầm công ty, hoàn khách');

-- Sale A đổi deal d1 sang B
select pg_temp.la('00000000-0000-0000-0000-000000609001');
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Tạo nhầm công ty'); end $$;
reset role;
do $$ begin
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('d1')) = pg_temp.v('b'), 'tiền đề: d1 đã sang B';
  assert pg_temp.dot_cua_thu('hd1') = 2 and pg_temp.so_dot('d1') = 3, 'tiền đề: 2 dòng sổ thu của A (thu + đảo) gắn đợt, thẻ có 3 đợt';
end $$;

-- ═══ QUẢN TRỊ B (công ty đang giữ thẻ): đợt không dính khoản thu của A → được; đợt dính → bị chặn ═══
select pg_temp.la('00000000-0000-0000-0000-000000609003');
do $$ declare e text; begin
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": null}'));
  assert e like '42501%công ty cũ%', 'B1: B xoá đợt Cọc (có khoản thu của A) phải bị chặn: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": {"ten": "Đợt đầu của B"}}'));
  assert e like '42501%công ty cũ%', 'B2: B đổi tên đợt Cọc phải bị chặn: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": {"so_tien": 9000000}}'));
  assert e like '42501%công ty cũ%', 'B3: B đổi số tiền đợt Cọc phải bị chặn: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": {"han": "2031-01-01"}}'));
  assert e like '42501%công ty cũ%', 'B4: B đổi hạn đợt Cọc phải bị chặn: ' || e;
  -- soát vòng 1: id đợt trùng trong payload — mục đầu giữ nguyên (qua cổng), mục sau cùng id đổi nhãn (vòng ghi chạy UPDATE cho cả hai) → phải bị từ chối
  e := pg_temp.luu('d1', pg_temp.dot('d1') || '[{"id": "a0000000-0000-0000-0000-000000609f01", "ten": "B đổi tên lén", "so_tien": 3000000}]'::jsonb);
  assert e <> 'OK' and e like '%trùng%', 'B8: id đợt Cọc gửi hai lần (lần sau đổi tên) phải bị từ chối: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1') || '[{"id": "A0000000-0000-0000-0000-000000609F01", "ten": "B đổi tên hoa", "so_tien": 9000000}]'::jsonb);
  assert e <> 'OK' and e like '%trùng%', 'B9: id viết HOA (cùng uuid) cũng là id trùng: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1') || '[{"id": "a0000000-0000-0000-0000-000000609f02", "ten": "Giữa 2", "so_tien": 4000000}]'::jsonb);
  assert e <> 'OK' and e like '%trùng%', 'B10: id đợt không dính thu A mà trùng cũng bị từ chối (một đợt một mục): ' || e;
  assert pg_temp.so_dot('d1') = 3 and pg_temp.ten_dot('d1', 1) = 'Cọc' and pg_temp.ten_dot('d1', 2) = 'Giữa' and pg_temp.dot_cua_thu('hd1') = 2, 'B: bị chặn thì đợt và vết thu của A giữ nguyên';
  -- đối chứng: đợt không dính khoản thu của A đổi / xoá được; thêm đợt mới; đổi thứ tự
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Giữa": {"ten": "Giữa (B)"}}'));
  assert e = 'OK', 'B5: đổi tên đợt Giữa (không dính thu A) được: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Giữa (B)": null}') || '[{"ten": "Đợt mới của B", "so_tien": 2000000}]'::jsonb);
  assert e = 'OK' and pg_temp.so_dot('d1') = 3, 'B6: bỏ đợt Giữa (B) + thêm đợt mới được, Cọc giữ nguyên: ' || e;
  e := pg_temp.luu('d1', (select jsonb_agg(x order by o desc) from jsonb_array_elements(pg_temp.dot('d1')) with ordinality as z(x, o)));
  assert e = 'OK' and pg_temp.ten_dot('d1', 3) = 'Cọc', 'B7: đổi thứ tự (giữ nguyên nhãn / số tiền / hạn) được: ' || e || ' / ' || pg_temp.ten_dot('d1', 3);
end $$;

-- ═══ CHÉO CÔNG TY / NGƯỜI KHÁC ═══
select pg_temp.la('00000000-0000-0000-0000-000000609004');   -- quản trị C: không dính thẻ
do $$ declare e text; begin
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": null}'));
  assert e like '42501%', 'X1: quản trị C không xoá được đợt của thẻ B: ' || e;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000609002');   -- kế toán A (xem tiền toàn công ty A, thẻ đã sang B)
do $$ declare e text; begin
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": {"ten": "Kế toán A đổi tên"}}'));
  assert e like '42501%', 'X2: kế toán A (thẻ đã sang B) không đổi được đợt: ' || e;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000609005');   -- quản trị HST: sửa được thẻ B nhưng chứng từ A chỉ đọc
do $$ declare e text; begin
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": null}'));
  assert e like '42501%công ty cũ%', 'X3: quản trị HST cũng không xoá được đợt có khoản thu công ty cũ: ' || e;
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": {"ten": "QT HST đổi tên"}}'));
  assert e like '42501%công ty cũ%', 'X4: quản trị HST không đổi được tên đợt có khoản thu công ty cũ: ' || e;
  -- đối chứng: thẻ d2 chưa đổi công ty — đợt có khoản thu CỦA CHÍNH công ty giữ thẻ vẫn đổi tên / xoá được (cùng pháp nhân)
  e := pg_temp.luu('d2', pg_temp.dot('d2', '{"Cọc 2": {"ten": "Cọc hai"}}'));
  assert e = 'OK' and pg_temp.ten_dot('d2', 1) = 'Cọc hai', 'X5: thẻ chưa đổi công ty: đổi tên đợt có khoản thu của chính A được: ' || e;
  e := pg_temp.luu('d2', pg_temp.dot('d2', '{"Cọc hai": null}'));
  assert e = 'OK' and pg_temp.so_dot('d2') = 0, 'X6: thẻ chưa đổi công ty: xoá đợt được như cũ (481): ' || e;
end $$;

-- ═══ Khôi phục d1 về A: đợt có khoản thu của A là của công ty đang giữ thẻ lại → A sửa được ═══
reset role;
update public.ban_ghi set cong_ty_id = pg_temp.v('a') where id = pg_temp.v('d1');   -- mô phỏng thẻ về A (khoi_phuc_doi_cong_ty_crm đã có test riêng ở 603)
select pg_temp.la('00000000-0000-0000-0000-000000609005');
do $$ declare e text; begin
  e := pg_temp.luu('d1', pg_temp.dot('d1', '{"Cọc": {"ten": "Cọc A sửa"}}'));
  assert e = 'OK', 'K1: thẻ về A, khoản thu của A thành của công ty đang giữ thẻ → sửa được: ' || e;
end $$;

reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.luu_dot_tt(uuid, jsonb, text)', 'execute')
     and has_function_privilege('authenticated', 'public.luu_dot_tt(uuid, jsonb, text)', 'execute'), 'quyền gọi hàm';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.luu_dot_tt(uuid, jsonb, text)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
