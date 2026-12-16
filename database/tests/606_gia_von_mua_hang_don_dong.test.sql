-- Kiểm 606 (T-500, soát bù PR #29: SB29-d1): đơn mua đã đóng (NCC giao thiếu) chỉ tính chi phí theo số THỰC NHẬN, không theo số đặt.
--   Trước 606 (đỏ): đặt đá 10 × 1 tr + ván 5 × 0,3 tr, nhận 4 tấm đá, đóng đơn còn thiếu → tien_du_an vẫn tính 10 + 1,5 = 11,5 tr cho đơn đã đóng,
--   rồi phần thiếu (6 tấm đá) thành yêu cầu mới, mua lại 6 × 1 tr → 17,5 tr trong khi thực chi 4 + 6 = 10 tr (giá vốn tính hai lần, lãi gộp sai).
--   Sau 606: đơn đóng tính 4 tr (đá nhận 4; ván chưa nhận gì = 0), cộng đơn thay thế 6 tr = 10 tr. Đơn đang chờ (đã gửi / về một phần) vẫn tính theo số đặt (cam kết).
--   01 QT (quản trị công ty + HST). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000606001', 'u606-01@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000606a01', 'h-606', 'H606');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000606c01', '30000000-0000-0000-0000-000000606a01', 'ct606', 'Công ty 606');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000606001', '30000000-0000-0000-0000-000000606a01', '00000000-0000-0000-0000-000000606001', 'NV606 01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000606001', '10000000-0000-0000-0000-000000606c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000606a01', '20000000-0000-0000-0000-000000606001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000606c01'), ('hst', '30000000-0000-0000-0000-000000606a01'), ('qt', '20000000-0000-0000-0000-000000606001');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000606a01' and ma = 'crm';

-- chi phí "mua hàng" của deal theo tien_du_an (người gọi là QT)
create function pg_temp.mua_hang() returns numeric language sql as $$
  select (x ->> 'so_tien')::numeric from jsonb_array_elements(public.tien_du_an(pg_temp.v('deal')) -> 'chi_phi') x where x ->> 'nguon' = 'mua_hang' $$;
create function pg_temp.id_yc(p_ten text, p_tt text) returns uuid language sql security definer as $$
  select id from public.yeu_cau_vat_tu where ban_ghi_id = pg_temp.v('deal') and ten = p_ten and trang_thai = p_tt order by tao_luc desc limit 1 $$;
create function pg_temp.dong_cua(p_yc text) returns uuid language sql security definer as $$
  select id from public.don_mua_dong where yeu_cau_id = pg_temp.v(p_yc) $$;
grant execute on function pg_temp.mua_hang(), pg_temp.id_yc(text, text), pg_temp.dong_cua(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000606001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('m_crm'), '{"tieu_de": "Deal 606"}'));
end $$;
reset role;
-- hai yêu cầu vật tư gắn thẳng deal (gửi mua sớm — 299)
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, nguoi_tao) values
  (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('deal'), null, 'Đá 606', 'tấm', 10, pg_temp.v('qt')),
  (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('deal'), null, 'Ván 606', 'tấm', 5, pg_temp.v('qt'));
insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten) values (pg_temp.v('hst'), pg_temp.v('ct'), 'NCC 606');
insert into t select 'ncc', id from public.nha_cung_cap where ten = 'NCC 606';
insert into t values ('yc_da', pg_temp.id_yc('Đá 606', 'cho_mua')), ('yc_van', pg_temp.id_yc('Ván 606', 'cho_mua'));

-- ── Đặt 10 đá × 1 tr + 5 ván × 0,3 tr, gửi: chi phí cam kết 11,5 tr ──
select pg_temp.la('00000000-0000-0000-0000-000000606001');
do $$ begin
  insert into t values ('dm', public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'),
    'dong', jsonb_build_array(
      jsonb_build_object('ten', 'Đá', 'so_luong', 10, 'don_gia', 1000000, 'yeu_cau_id', pg_temp.v('yc_da')),
      jsonb_build_object('ten', 'Ván', 'so_luong', 5, 'don_gia', 300000, 'yeu_cau_id', pg_temp.v('yc_van'))))));
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm'), 'da_gui');
  assert pg_temp.mua_hang() = 11500000, 'đơn đã gửi tính theo số đặt (cam kết): ' || coalesce(pg_temp.mua_hang()::text, 'null');
  -- nhận 4 tấm đá, ván chưa nhận: về một phần, vẫn tính theo số đặt
  perform public.nhan_hang_don_mua(pg_temp.v('dm'), null, jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong_cua('yc_da'), 'so_luong', 4)), '{}');
  assert pg_temp.mua_hang() = 11500000, 'đơn về một phần vẫn tính theo số đặt: ' || coalesce(pg_temp.mua_hang()::text, 'null');
end $$;

-- ── Đóng đơn còn thiếu: chỉ tính phần thực nhận (đá 4 × 1 tr; ván chưa nhận gì = 0) ──
do $$ begin
  perform public.dong_don_mua(pg_temp.v('dm'), 'NCC hết đá, giao bù không kịp');
  assert pg_temp.mua_hang() = 4000000, 'đơn đã đóng chỉ tính số thực nhận (4 tr), không tính số đặt (11,5 tr): ' || coalesce(pg_temp.mua_hang()::text, 'null');
end $$;

-- ── Mua lại phần thiếu 6 tấm đá ở đơn mới: tổng = 4 + 6 = 10 tr, không phải 17,5 tr ──
do $$ declare v jsonb; begin
  insert into t values ('yc_da2', pg_temp.id_yc('Đá 606', 'cho_mua'));
  insert into t values ('dm2', public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Đá bù', 'so_luong', 6, 'don_gia', 1000000, 'yeu_cau_id', pg_temp.v('yc_da2'))))));
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm2'), 'da_gui');
  assert pg_temp.mua_hang() = 10000000, 'đóng thiếu rồi mua lại: giá vốn không tính hai lần (4 + 6 = 10 tr): ' || coalesce(pg_temp.mua_hang()::text, 'null');
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'tong_chi_phi')::numeric = 10000000, 'tổng chi phí dự án 10 tr: ' || (v ->> 'tong_chi_phi');
  -- đơn thay thế về đủ: vẫn 10 tr (số thực nhận = số đặt)
  perform public.nhan_hang_don_mua(pg_temp.v('dm2'), null, jsonb_build_array(jsonb_build_object('dong_id', pg_temp.dong_cua('yc_da2'), 'so_luong', 6)), '{}');
  assert pg_temp.mua_hang() = 10000000, 'đơn đã về đủ: 10 tr';
end $$;

reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.tien_du_an(uuid)', 'execute')
     and has_function_privilege('authenticated', 'public.tien_du_an(uuid)', 'execute'), 'quyền gọi hàm';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.tien_du_an(uuid)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
