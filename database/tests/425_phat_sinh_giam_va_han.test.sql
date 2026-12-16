-- Kiểm 425: phát sinh GIẢM (2.5) + phát sinh ảnh hưởng hạn (2.7).
--   Deal 11.000.000 (gồm thuế), đã thu 4.000.000. Giảm 2.000.000 → hoá đơn điều chỉnh −2.000.000 (hoá đơn cũ giữ nguyên),
--   tien_du_an: doanh thu 9.000.000, còn phải thu 5.000.000. Giảm vượt còn phải thu / thiếu lý do → chặn. Hoá đơn giảm không nhận khoản thu.
--   01 AD (quản trị) · 02 NV phụ trách (xem tiền, KHÔNG chốt) · 03 N2 tham gia (không xem tiền) · 04 X (HST khác): chặn, không thấy số.
--   2.7: ghi "ảnh hưởng hạn N ngày" không dời hạn nào; gia hạn qua sua_ban_ghi với lý do "Phát sinh: …", bên trễ khách. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 'CHAN' = bị chặn vì quyền (42501); lỗi khác trả nguyên văn; không lỗi trả 'OK'.
create function pg_temp.giam(p_the uuid, p_tien numeric, p_ly text) returns text language plpgsql as $$
begin
  perform public.ghi_phat_sinh(p_the, jsonb_build_object('loai_id', (select v from t where k = 'l_bot'), 'giam', true, 'so_tien', p_tien, 'ghi_chu', p_ly));
  return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.tien(p_deal uuid) returns text language plpgsql as $$
begin return public.tien_du_an(p_deal)::text; exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004250' || x)::uuid, 'u425' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000425a01', 'h-425', 'H425'), ('30000000-0000-0000-0000-000000425a02', 'h-425b', 'H425b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000425c01', '30000000-0000-0000-0000-000000425a01', 'ct425a', 'Công ty 425A'),
  ('10000000-0000-0000-0000-000000425c02', '30000000-0000-0000-0000-000000425a02', 'ct425x', 'Công ty 425X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004250' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000425a02' else '30000000-0000-0000-0000-000000425a01' end::uuid,
  ('00000000-0000-0000-0000-0000004250' || x)::uuid, 'NV425 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000425001', '10000000-0000-0000-0000-000000425c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000425002', '10000000-0000-0000-0000-000000425c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000425003', '10000000-0000-0000-0000-000000425c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000425004', '10000000-0000-0000-0000-000000425c02', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000425a01', '20000000-0000-0000-0000-000000425001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000425a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
grant execute on function pg_temp.giam(uuid, numeric, text), pg_temp.tien(uuid) to authenticated;
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000425a01' and ma = 'crm';

-- ── AD: loại; deal giao NV (N2 tham gia); hoá đơn 11.000.000, thu 4.000.000 ──
select pg_temp.la('00000000-0000-0000-0000-000000425001');
do $$ declare v_hd uuid; begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[{"ten": "Bớt hạng mục", "co_phi": true}, {"ten": "Khách đổi thiết kế", "co_phi": false}]');
  insert into t select 'l_bot', id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Bớt hạng mục';
  insert into t select 'l_doi', id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Khách đổi thiết kế';
  insert into t values ('deal', public.tao_ban_ghi('10000000-0000-0000-0000-000000425c01', pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà anh D", "phu_trach_id": "20000000-0000-0000-0000-000000425002", "han_chot": "2026-12-20"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000425003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  v_hd := public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal'))));
  insert into t values ('hd', v_hd);
  perform public.ghi_khoan_thu(v_hd, '{"so_tien": 4000000}');
end $$;

-- ── AD: giảm — chặn thiếu lý do, vượt còn phải thu; ghi đúng thì hoá đơn điều chỉnh âm ──
do $$ declare v jsonb; v_g uuid; begin
  assert pg_temp.giam(pg_temp.v('deal'), 1000000, '') like 'Phát sinh giảm cần lý do%', 'thiếu lý do: ' || pg_temp.giam(pg_temp.v('deal'), 1000000, '');
  assert pg_temp.giam(pg_temp.v('deal'), 0, 'Bớt tủ') like 'Phát sinh giảm cần số tiền%', 'giảm 0đ';
  assert pg_temp.giam(pg_temp.v('deal'), 7000001, 'Bớt tủ') like 'Giảm vượt số còn phải thu của thẻ (còn 7.000.000 đ)%'
      or pg_temp.giam(pg_temp.v('deal'), 7000001, 'Bớt tủ') like 'Giảm vượt số còn phải thu của thẻ (còn 7,000,000 đ)%',
    'giảm vượt còn phải thu: ' || pg_temp.giam(pg_temp.v('deal'), 7000001, 'Bớt tủ');
  assert pg_temp.giam(pg_temp.v('deal'), 2000000, 'Khách bớt tủ trên') = 'OK', 'giảm 2.000.000';

  v_g := (public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds' -> 0 -> 'hoa_don' ->> 'id')::uuid;
  insert into t values ('hd_giam', v_g), ('ps_giam', (public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')) -> 'ds' -> 0 ->> 'id')::uuid);
  v := public.chi_tiet_chung_tu(v_g);
  assert v ->> 'loai' = 'hoa_don' and (v ->> 'tong_tien')::numeric = -2000000 and v ->> 'trang_thai' = 'da_thu'
     and v -> 'dong' -> 0 ->> 'ten' = 'Giảm trừ: Bớt hạng mục' and (v -> 'dong' -> 0 ->> 'thanh_tien')::numeric = -2000000
     and v ->> 'ghi_chu' = 'Giảm trừ: Bớt hạng mục — Khách bớt tủ trên', 'hoá đơn điều chỉnh giảm: ' || v::text;
  v := public.chi_tiet_chung_tu(pg_temp.v('hd'));
  assert (v ->> 'tong_tien')::numeric = 11000000 and v ->> 'trang_thai' = 'thu_mot_phan', 'hoá đơn cũ giữ nguyên: ' || v::text;

  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'doanh_thu')::numeric = 9000000 and (v ->> 'da_thu')::numeric = 4000000 and (v ->> 'con_phai_thu')::numeric = 5000000,
    'tien_du_an trừ phần giảm: ' || v::text;
  v := public.ds_chung_tu_ban_ghi(pg_temp.v('deal'));
  assert (v ->> 'tong_hoa_don')::numeric = 9000000 and (v ->> 'da_thu')::numeric = 4000000, 'công nợ thẻ: ' || v::text;
  v := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal'));
  assert (v -> 'ds' -> 0 ->> 'so_tien')::numeric = -2000000 and (v ->> 'tong_co_phi')::numeric = -2000000
     and v -> 'ds' -> 0 -> 'hoa_don' ->> 'trang_thai' = 'da_thu' and (v -> 'ds' -> 0 ->> 'co_phi')::boolean, 'ds phát sinh: ' || v::text;

  begin perform public.ghi_khoan_thu(v_g, '{"so_tien": 1000}'); raise exception 'LỖI: thu vào hoá đơn giảm';
    exception when raise_exception then assert sqlerrm like 'Thu vượt số còn nợ%', sqlerrm; end;
  -- giảm tiếp: còn phải thu giờ là 5.000.000
  assert pg_temp.giam(pg_temp.v('deal'), 5000001, 'Bớt thêm') like 'Giảm vượt%', 'lần 2 vượt';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_phat_sinh' and ban_ghi_id = pg_temp.v('deal')::text and (sau ->> 'giam')::boolean), 'nhật ký ghi giảm';
  assert (select so_tien from public.ban_ghi_phat_sinh where id = pg_temp.v('ps_giam')) = -2000000, 'lưu âm';
end $$;

-- ── NV phụ trách: xem được tiền nhưng không có "chốt" → không ghi giảm; ghi phát sinh không phí ảnh hưởng hạn 5 ngày ──
select pg_temp.la('00000000-0000-0000-0000-000000425002');
do $$ begin
  assert pg_temp.giam(pg_temp.v('deal'), 1000, 'Bớt tủ') = 'CHAN', 'NV không chốt: ' || pg_temp.giam(pg_temp.v('deal'), 1000, 'Bớt tủ');
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_doi'), 'co_phi', false, 'so_ngay_han', 0));
    raise exception 'LỖI: 0 ngày lọt'; exception when raise_exception then assert sqlerrm like 'Số ngày ảnh hưởng hạn%', sqlerrm; end;
  begin perform public.ghi_phat_sinh(pg_temp.v('deal'), jsonb_build_object('loai_id', pg_temp.v('l_doi'), 'co_phi', false, 'so_ngay_han', 'năm'));
    raise exception 'LỖI: chữ lọt'; exception when raise_exception then assert sqlerrm like 'Số tiền hoặc ngày%', sqlerrm; end;
  insert into t values ('ps_han', public.ghi_phat_sinh(pg_temp.v('deal'),
    jsonb_build_object('loai_id', pg_temp.v('l_doi'), 'co_phi', false, 'so_ngay_han', 5, 'ghi_chu', 'Đổi màu cánh')));
end $$;
reset role;
do $$ begin
  assert (select so_ngay_han from public.ban_ghi_phat_sinh where id = pg_temp.v('ps_han')) = 5, 'lưu số ngày';
  assert (select han_chot from public.ban_ghi where id = pg_temp.v('deal')) = '2026-12-20', 'ghi phát sinh không tự dời hạn';
end $$;

-- ── N2 (tham gia, không xem tiền): thấy phát sinh, số ngày; không thấy số tiền / hoá đơn; không ghi giảm; không xem tiền dự án ──
select pg_temp.la('00000000-0000-0000-0000-000000425003');
do $$ declare v jsonb; begin
  v := public.ds_phat_sinh_ban_ghi(pg_temp.v('deal'));
  assert jsonb_array_length(v -> 'ds') = 2 and v -> 'tong_co_phi' = 'null'::jsonb, 'N2 thấy 2 phát sinh, không tổng: ' || v::text;
  assert v::text !~ '2000000|so_tien|hoa_don|HD-', 'N2 không thấy số / hoá đơn: ' || v::text;
  assert (select (x ->> 'so_ngay_han')::int from jsonb_array_elements(v -> 'ds') x where x ->> 'loai' = 'Khách đổi thiết kế') = 5, 'N2 thấy số ngày ảnh hưởng hạn';
  assert pg_temp.giam(pg_temp.v('deal'), 1000, 'Bớt tủ') = 'CHAN', 'N2 không ghi giảm';
  assert pg_temp.tien(pg_temp.v('deal')) = 'CHAN', 'N2 không xem tiền dự án';
  begin perform * from public.ban_ghi_phat_sinh; raise exception 'LỖI: đọc thẳng bảng'; exception when insufficient_privilege then null; end;
  begin perform * from public.chung_tu; raise exception 'LỖI: đọc thẳng chứng từ'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── X (HST khác): không ghi, không xem ──
select pg_temp.la('00000000-0000-0000-0000-000000425004');
do $$ begin
  assert pg_temp.giam(pg_temp.v('deal'), 1000, 'Bớt tủ') = 'CHAN', 'X không ghi giảm';
  assert pg_temp.tien(pg_temp.v('deal')) = 'CHAN', 'X không xem tiền';
  begin perform public.ds_phat_sinh_ban_ghi(pg_temp.v('deal')); raise exception 'LỖI: X xem phát sinh'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── AD: 2.7 gia hạn theo phát sinh qua sua_ban_ghi (đường có sẵn); xoá phát sinh giảm → hoá đơn giảm huỷ, doanh thu về 11.000.000 ──
select pg_temp.la('00000000-0000-0000-0000-000000425001');
do $$ declare v jsonb; begin
  perform public.sua_ban_ghi(pg_temp.v('deal'), '{"han_chot": "2026-12-25", "ly_do": "Phát sinh: Khách đổi thiết kế (+5 ngày)", "ben_tre": "khach"}');
  perform public.xoa_phat_sinh(pg_temp.v('ps_giam'));
  assert public.chi_tiet_chung_tu(pg_temp.v('hd_giam')) ->> 'trang_thai' = 'huy', 'hoá đơn giảm huỷ';
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'doanh_thu')::numeric = 11000000 and (v ->> 'con_phai_thu')::numeric = 7000000, 'xoá giảm → số cũ: ' || v::text;
end $$;
reset role;

-- ── Ràng buộc + quyền gọi ──
do $$ begin
  begin insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_tien) values (pg_temp.v('deal'), 'x', true, 0); raise exception 'LỖI: có phí 0đ';
    exception when check_violation then null; end;
  begin insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_tien) values (pg_temp.v('deal'), 'x', false, -5); raise exception 'LỖI: không phí có tiền';
    exception when check_violation then null; end;
  assert (select han_chot from public.ban_ghi where id = pg_temp.v('deal')) = '2026-12-25', 'gia hạn +5 ngày';
  assert (select prosecdef and proconfig = array['search_path=""'] from pg_proc where oid = 'public.ghi_phat_sinh(uuid, jsonb)'::regprocedure), 'security definer + search_path rỗng';
  assert has_function_privilege('authenticated', 'public.ghi_phat_sinh(uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.ghi_phat_sinh(uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.ds_phat_sinh_ban_ghi(uuid)', 'execute'), 'anon không gọi được';
end $$;

rollback;
