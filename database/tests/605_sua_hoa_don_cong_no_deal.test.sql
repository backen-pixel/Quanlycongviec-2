-- Kiểm 605 (T-500, soát bù PR #29: SB29-a1, SB29-a2): sửa hoá đơn không làm công nợ cả deal âm; hoá đơn sinh từ phát sinh (kể cả phát sinh đã đảo)
--   không sửa tiền / dòng qua sua_chung_tu, hoá đơn giảm không đổi dấu.
--   A1 (trước 605: đỏ): deal 10 tr, đã thu 8 tr, phát sinh giảm 2 tr (hoá đơn −2 tr). Hạ hoá đơn gốc xuống 9 tr: kiểm từng hoá đơn đạt (8 ≤ 9) nhưng cả deal
--      còn 9 − 2 = 7 tr < đã thu 8 tr → công nợ deal âm (khách trả dư, chưa có luồng hoàn). Sau 605: bị chặn. Khoản thu đã đảo không tính (đảo hết thì hạ được).
--   A2 (trước 605: đỏ): phát sinh tăng 3 tr đã đảo bằng giảm 3 tr. Sửa hoá đơn của phát sinh tăng (3 → 1 tr) hoặc dòng hoá đơn giảm (−3 → +3 tr)
--      làm lệch phát sinh / hoá đơn / bút đảo. Sau 605: chặn sửa tiền, dòng, chiết khấu; vẫn sửa được ghi chú / hạn / ngày.
--   Đối chứng: hoá đơn thường vẫn sửa tăng / hạ bình thường. 01 AD (quản trị công ty + HST). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 'OK' = chạy được · 'CHAN' = bị chặn vì quyền (42501) · còn lại = câu lỗi.
create function pg_temp.goi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000605001', 'u605-01@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000605a01', 'h-605', 'H605');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000605c01', '30000000-0000-0000-0000-000000605a01', 'ct605', 'Công ty 605');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000605001', '30000000-0000-0000-0000-000000605a01', '00000000-0000-0000-0000-000000605001', 'NV605 01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000605001', '10000000-0000-0000-0000-000000605c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000605a01', '20000000-0000-0000-0000-000000605001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000605c01'), ('ad', '20000000-0000-0000-0000-000000605001');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000605a01' and ma = 'crm';

-- đọc số của deal qua hàm của ứng dụng (người gọi là AD): tổng hoá đơn còn hiệu lực, đã thu, còn phải thu
create function pg_temp.dt(p_deal text) returns numeric language sql as $$ select (public.tien_du_an(pg_temp.v(p_deal)) ->> 'doanh_thu')::numeric $$;
create function pg_temp.thu(p_deal text) returns numeric language sql as $$ select (public.tien_du_an(pg_temp.v(p_deal)) ->> 'da_thu')::numeric $$;
create function pg_temp.tong_hd(p_hd text) returns numeric language sql security definer as $$ select tong_tien from public.chung_tu where id = pg_temp.v(p_hd) $$;
-- sửa hoá đơn bằng một dòng hàng (một số tiền) + lý do; trả 'OK' hoặc câu lỗi
create function pg_temp.sua_dong(p_hd text, p_tien numeric) returns text language plpgsql as $$
begin
  perform public.sua_chung_tu(pg_temp.v(p_hd), jsonb_build_object('ly_do', 'Thoả thuận lại giá với khách',
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Tủ bếp', 'so_luong', 1, 'don_gia', p_tien))));
  return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.sua(p_hd text, p_du_lieu jsonb) returns text language plpgsql as $$
begin perform public.sua_chung_tu(pg_temp.v(p_hd), p_du_lieu); return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
-- đọc thẳng bảng tiền bằng quyền gốc (người dùng không đọc được trực tiếp)
create function pg_temp.id_khoan_thu(p_hd text) returns uuid language sql security definer as $$ select id from public.khoan_thu where chung_tu_id = pg_temp.v(p_hd) and dao_cua_id is null order by tao_luc limit 1 $$;
create function pg_temp.id_ps(p_deal text, p_tien numeric) returns uuid language sql security definer as $$
  select id from public.ban_ghi_phat_sinh where ban_ghi_id = pg_temp.v(p_deal) and so_tien = p_tien and dao_id is null order by tao_luc desc limit 1 $$;
create function pg_temp.hd_cua_ps(p_ps text) returns uuid language sql security definer as $$ select hoa_don_id from public.ban_ghi_phat_sinh where id = pg_temp.v(p_ps) $$;
create function pg_temp.hd_giam_cua(p_ps text) returns uuid language sql security definer as $$ select hoa_don_id from public.ban_ghi_phat_sinh where dao_id = pg_temp.v(p_ps) $$;
grant execute on function pg_temp.id_khoan_thu(text), pg_temp.id_ps(text, numeric), pg_temp.hd_cua_ps(text), pg_temp.hd_giam_cua(text) to authenticated;
grant execute on function pg_temp.dt(text), pg_temp.thu(text), pg_temp.tong_hd(text), pg_temp.sua_dong(text, numeric), pg_temp.sua(text, jsonb) to authenticated;

-- Hai deal, mỗi deal một hoá đơn 10.000.000 (một dòng, không thuế)
select pg_temp.la('00000000-0000-0000-0000-000000605001');
do $$ begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('m_crm'), '[{"ten": "Thêm kệ", "co_phi": true}]');
  insert into t select 'l', id from public.module_phat_sinh_loai where module_id = pg_temp.v('m_crm') and ten = 'Thêm kệ';
  insert into t values ('d1', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'), '{"tieu_de": "Deal 605 A1"}'));
  perform public.luu_dong_ban_ghi(pg_temp.v('d1'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000}]');
  insert into t values ('hd1', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('d1')))));
  insert into t values ('d2', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'), '{"tieu_de": "Deal 605 A2"}'));
  perform public.luu_dong_ban_ghi(pg_temp.v('d2'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000}]');
  insert into t values ('hd2', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('d2')))));
  assert pg_temp.tong_hd('hd1') = 10000000 and pg_temp.tong_hd('hd2') = 10000000, 'tiền đề: hai hoá đơn 10 tr';
end $$;

-- ═══ A1: công nợ cả deal ═══
do $$ declare v text; begin
  perform public.ghi_khoan_thu(pg_temp.v('hd1'), '{"so_tien": 8000000}');
  insert into t values ('k1', pg_temp.id_khoan_thu('hd1'));
  perform public.ghi_phat_sinh(pg_temp.v('d1'), jsonb_build_object('loai_id', pg_temp.v('l'), 'giam', true, 'so_tien', 2000000, 'ghi_chu', 'Khách bớt kệ'));
  assert pg_temp.dt('d1') = 8000000 and pg_temp.thu('d1') = 8000000, 'tiền đề A1: deal 10 − 2 = 8 tr, đã thu 8 tr, hết nợ';
  -- A1: hạ hoá đơn gốc 10 → 9 tr: từng hoá đơn đạt (8 ≤ 9), cả deal còn 7 tr < đã thu 8 tr → phải bị chặn
  v := pg_temp.sua_dong('hd1', 9000000);
  assert v like 'Sửa hoá đơn làm tổng hoá đơn còn hiệu lực của deal%nhỏ hơn số đã thu của deal%', 'A1: hạ hoá đơn làm deal thu dư phải bị chặn: ' || v;
  assert pg_temp.tong_hd('hd1') = 10000000 and pg_temp.dt('d1') = 8000000, 'A1: bị chặn thì không đổi gì';
  -- đối chứng: tăng thì tự do; hạ về mức deal còn đúng bằng đã thu thì vẫn được
  v := pg_temp.sua_dong('hd1', 12000000);
  assert v = 'OK' and pg_temp.dt('d1') = 10000000, 'A1: sửa tăng vẫn được: ' || v || ' / dt=' || pg_temp.dt('d1');
  v := pg_temp.sua_dong('hd1', 10000000);
  assert v = 'OK' and pg_temp.dt('d1') = 8000000 and pg_temp.thu('d1') = 8000000, 'A1: hạ về 10 tr (deal 8 = đã thu 8) vẫn được: ' || v;
end $$;
-- đảo hết khoản thu (trừ khoản đã đảo): hạ 10 → 9 tr được
do $$ declare v text; begin
  perform public.dao_khoan_thu(pg_temp.v('k1'), 'Thu nhầm khách, hoàn lại tiền');
  assert pg_temp.thu('d1') = 0, 'tiền đề: đã đảo hết, đã thu 0';
  v := pg_temp.sua_dong('hd1', 9000000);
  assert v = 'OK', 'A1: khoản thu đã đảo không tính, hạ xuống 9 tr được: ' || v;
  assert pg_temp.dt('d1') = 7000000, 'A1: deal 9 − 2 = 7 tr';
  -- thu lại 7 tr (đúng số còn phải thu) rồi sửa ghi chú: không hạ tổng thì không bị kiểm cả deal chặn
  perform public.ghi_khoan_thu(pg_temp.v('hd1'), '{"so_tien": 7000000}');
  assert pg_temp.sua('hd1', '{"ghi_chu": "Đã thu đủ"}') = 'OK', 'A1: chỉ sửa ghi chú vẫn được khi deal đã thu đủ';
end $$;

-- ═══ A2: hoá đơn sinh từ phát sinh ═══
do $$ declare v text; begin
  perform public.ghi_phat_sinh(pg_temp.v('d2'), jsonb_build_object('loai_id', pg_temp.v('l'), 'co_phi', true, 'so_tien', 3000000, 'ghi_chu', 'Khách thêm kệ'));
  insert into t values ('p', pg_temp.id_ps('d2', 3000000));
  insert into t values ('hd_p', pg_temp.hd_cua_ps('p'));
  perform public.ghi_phat_sinh_dao(pg_temp.v('d2'), jsonb_build_object('loai_id', pg_temp.v('l'), 'co_phi', true, 'so_tien', 3000000, 'ghi_chu', 'Khách bớt kệ'), pg_temp.v('p'));
  insert into t values ('hd_g', pg_temp.hd_giam_cua('p'));
  assert pg_temp.tong_hd('hd_p') = 3000000 and pg_temp.tong_hd('hd_g') = -3000000 and pg_temp.dt('d2') = 10000000, 'tiền đề A2: +3 tr đã đảo bằng −3 tr, deal vẫn 10 tr';
  -- A2a: sửa tiền hoá đơn của phát sinh tăng (đã đảo) 3 → 1 tr
  v := pg_temp.sua_dong('hd_p', 1000000);
  assert v like 'Hoá đơn này sinh từ phát sinh%', 'A2a: sửa dòng hoá đơn của phát sinh đã đảo phải bị chặn: ' || v;
  v := pg_temp.sua('hd_p', '{"chiet_khau_kieu": "tien", "chiet_khau": 500000}');
  assert v like 'Hoá đơn này sinh từ phát sinh%', 'A2a: sửa chiết khấu hoá đơn phát sinh phải bị chặn: ' || v;
  -- A2b: đổi dấu hoá đơn giảm (dòng −3 tr → +3 tr)
  v := pg_temp.sua_dong('hd_g', 3000000);
  assert v like 'Hoá đơn này sinh từ phát sinh%', 'A2b: sửa dòng hoá đơn giảm thành dòng dương phải bị chặn: ' || v;
  assert pg_temp.tong_hd('hd_p') = 3000000 and pg_temp.tong_hd('hd_g') = -3000000 and pg_temp.dt('d2') = 10000000, 'A2: bị chặn thì hoá đơn, bút đảo, doanh thu không đổi';
  -- đối chứng: ghi chú / hạn / ngày của hoá đơn phát sinh vẫn sửa được (không phải tiền)
  assert pg_temp.sua('hd_p', '{"ghi_chu": "Đã báo khách", "han": "2030-01-31"}') = 'OK', 'A2: sửa ghi chú / hạn hoá đơn phát sinh vẫn được';
  assert pg_temp.tong_hd('hd_p') = 3000000, 'ghi chú / hạn không đổi tiền';
end $$;
-- phát sinh tăng CHƯA đảo cũng không sửa tiền qua sua_chung_tu (phiếu phát sinh là nguồn)
do $$ declare v text; begin
  perform public.ghi_phat_sinh(pg_temp.v('d2'), jsonb_build_object('loai_id', pg_temp.v('l'), 'co_phi', true, 'so_tien', 1000000, 'ghi_chu', 'Thêm ngăn kéo'));
  insert into t values ('p2', pg_temp.id_ps('d2', 1000000));
  insert into t values ('hd_p2', pg_temp.hd_cua_ps('p2'));
  v := pg_temp.sua_dong('hd_p2', 2000000);
  assert v like 'Hoá đơn này sinh từ phát sinh%', 'A2c: phát sinh chưa đảo cũng không sửa tiền hoá đơn: ' || v;
  assert pg_temp.tong_hd('hd_p2') = 1000000 and pg_temp.dt('d2') = 11000000, 'A2c: không đổi';
end $$;
-- đối chứng: hoá đơn thường của deal có phát sinh vẫn sửa bình thường (không thu nên không ràng buộc cả deal)
do $$ begin
  assert pg_temp.sua_dong('hd2', 9000000) = 'OK' and pg_temp.tong_hd('hd2') = 9000000, 'đối chứng: hoá đơn thường sửa được';
end $$;

reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.sua_chung_tu(uuid, jsonb)', 'execute')
     and has_function_privilege('authenticated', 'public.sua_chung_tu(uuid, jsonb)', 'execute'), 'quyền gọi hàm';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.sua_chung_tu(uuid, jsonb)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
