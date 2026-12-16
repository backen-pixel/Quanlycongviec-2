-- Kiểm 607 (T-500, soát bù PR #29: SB29-c5): không xoá thẻ Sản xuất còn đơn mua chưa huỷ hoặc thẻ con (lệnh lắp) đang mở.
--   Trước 607 (đỏ): 480 chỉ chặn thẻ CRM, nên xoá thẻ Sản xuất thành công dù còn đơn mua đã gửi / lệnh lắp đang chạy — chi phí rơi khỏi tien_du_an
--   (cây tính chi phí loại thẻ đã xoá), lãi gộp bị thổi lên, khôi phục không nối lại.
--   Sau 607: chặn, báo số từng loại (không số tiền); đơn mua đã huỷ / thẻ con đã kết thúc hoặc xoá thì xoá được; thẻ Sản xuất trống xoá như cũ; thẻ CRM như 480.
--   01 AD (quản trị công ty + HST, chốt) · 02 NV (nhân viên, không chốt). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 'OK' = chạy được · 'CHAN' = bị chặn vì quyền (42501) · còn lại = câu lỗi.
create function pg_temp.goi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006070' || x)::uuid, 'u607' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000607a01', 'h-607', 'H607');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000607c01', '30000000-0000-0000-0000-000000607a01', 'ct607', 'Công ty 607');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000607c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000607a01' and k.ma in ('kinh_doanh', 'san_xuat', 'vc_lap_dat') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006070' || x)::uuid, '30000000-0000-0000-0000-000000607a01', ('00000000-0000-0000-0000-0000006070' || x)::uuid, 'NV607 ' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000607001', '10000000-0000-0000-0000-000000607c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000607002', '10000000-0000-0000-0000-000000607c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000607a01', '20000000-0000-0000-0000-000000607001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text), pg_temp.goi(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000607c01'), ('hst', '30000000-0000-0000-0000-000000607a01'),
  ('ad', '20000000-0000-0000-0000-000000607001'), ('nv', '20000000-0000-0000-0000-000000607002');
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000607a01' and ma in ('crm', 'san_xuat', 'ldvc');
create function pg_temp.da_xoa(k text) returns boolean language sql security definer as $$ select da_xoa_luc is not null from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.da_xoa(text) to authenticated;
create function pg_temp.xoa(k text) returns text language sql as $$ select pg_temp.goi(format('select public.xoa_the(%L, %L)', pg_temp.v(k), 'Làm nhầm thẻ')) $$;
grant execute on function pg_temp.xoa(text) to authenticated;

-- bốn thẻ Sản xuất: sx1 có đơn mua đã gửi · sx2 có lệnh lắp đang mở · sx3 có đơn mua nháp · sx4 trống (dựng thẳng bằng quyền gốc; thẻ Sản xuất thật đi qua tao_the_san_xuat)
select pg_temp.la('00000000-0000-0000-0000-000000607001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('m_crm'), '{"tieu_de": "Deal 607 trống"}'));
end $$;
reset role;
insert into t select 'b_sx', id from public.module_buoc where module_id = pg_temp.v('m_san_xuat') and loai = 'bat_dau' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'b_ld', id from public.module_buoc where module_id = pg_temp.v('m_ldvc') and loai = 'bat_dau' and dang_hoat_dong order by thu_tu limit 1;
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
select pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('m_san_xuat'), pg_temp.v('b_sx'), s.so, s.ten, pg_temp.v('ad'), pg_temp.v('ad')
from (values (1, 'SX 607 đơn mua'), (2, 'SX 607 lệnh lắp'), (3, 'SX 607 đơn nháp'), (4, 'SX 607 trống')) s(so, ten);
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
values (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('m_ldvc'), pg_temp.v('b_ld'), 1, 'Lệnh lắp 607', pg_temp.v('ad'), pg_temp.v('ad'));
insert into t select 'sx1', id from public.ban_ghi where tieu_de = 'SX 607 đơn mua';
insert into t select 'sx2', id from public.ban_ghi where tieu_de = 'SX 607 lệnh lắp';
insert into t select 'sx3', id from public.ban_ghi where tieu_de = 'SX 607 đơn nháp';
insert into t select 'sx4', id from public.ban_ghi where tieu_de = 'SX 607 trống';
insert into t select 'ld', id from public.ban_ghi where tieu_de = 'Lệnh lắp 607';
-- lệnh lắp có chi phí (giá trị lắp đặt 2 tr — nguồn phi_vc_ld của tien_du_an)
insert into public.ban_ghi_nhay_cam (ban_ghi_id, gia_tri) values (pg_temp.v('ld'), 2000000);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
values (pg_temp.v('sx2'), pg_temp.v('ld'), 'tay:ldvc', null, 'tom_tat');
-- thẻ Sản xuất có kế hoạch lắp chưa có chi phí (luồng 294: bàn giao nhầm xưởng rồi xoá thẻ): vẫn xoá được
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
values (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('m_san_xuat'), pg_temp.v('b_sx'), 5, 'SX 607 kế hoạch lắp', pg_temp.v('ad'), pg_temp.v('ad')),
       (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('m_ldvc'), pg_temp.v('b_ld'), 2, 'Kế hoạch lắp 607', pg_temp.v('ad'), pg_temp.v('ad'));
insert into t select 'sx5', id from public.ban_ghi where tieu_de = 'SX 607 kế hoạch lắp';
insert into t select 'ld0', id from public.ban_ghi where tieu_de = 'Kế hoạch lắp 607';
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
values (pg_temp.v('sx5'), pg_temp.v('ld0'), 'tay:ldvc', null, 'tom_tat');
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, nguoi_tao) values
  (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('sx1'), null, 'Đá 607 a', 'tấm', 4, pg_temp.v('ad')),
  (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('sx3'), null, 'Đá 607 b', 'tấm', 2, pg_temp.v('ad'));
insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten) values (pg_temp.v('hst'), pg_temp.v('ct'), 'NCC 607');
insert into t select 'ncc', id from public.nha_cung_cap where ten = 'NCC 607';
insert into t select 'yc1', id from public.yeu_cau_vat_tu where ten = 'Đá 607 a';
insert into t select 'yc3', id from public.yeu_cau_vat_tu where ten = 'Đá 607 b';

select pg_temp.la('00000000-0000-0000-0000-000000607001');
do $$ begin
  insert into t values ('dm1', public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Đá', 'so_luong', 4, 'don_gia', 1000000, 'yeu_cau_id', pg_temp.v('yc1'))))));
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm1'), 'da_gui');
  insert into t values ('dm3', public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Đá', 'so_luong', 2, 'don_gia', 1000000, 'yeu_cau_id', pg_temp.v('yc3'))))));
end $$;

-- ── Chặn: người không chốt vẫn bị chặn quyền trước (như 244) ──
select pg_temp.la('00000000-0000-0000-0000-000000607002');
do $$ begin assert pg_temp.xoa('sx4') = 'CHAN', 'NV không chốt'; end $$;

-- ── AD ──
select pg_temp.la('00000000-0000-0000-0000-000000607001');
do $$ declare v text; begin
  v := pg_temp.xoa('sx1');
  assert v like 'Không xoá được thẻ Sản xuất còn 1 đơn mua chưa huỷ.%', 'chặn thẻ Sản xuất còn đơn mua đã gửi: ' || v;
  assert v !~ '[0-9]{1,3}([.,]?[0-9]{3})+', 'câu lỗi không có số tiền: ' || v;
  v := pg_temp.xoa('sx2');
  assert v like 'Không xoá được thẻ Sản xuất còn 1 thẻ con đang mở có chi phí.%', 'chặn thẻ Sản xuất còn lệnh lắp mở có chi phí: ' || v;
  v := pg_temp.xoa('sx3');
  assert v like 'Không xoá được thẻ Sản xuất còn 1 đơn mua chưa huỷ.%', 'đơn nháp cũng tính (như chặn đổi xưởng 522): ' || v;
  assert not pg_temp.da_xoa('sx1') and not pg_temp.da_xoa('sx2') and not pg_temp.da_xoa('sx3'), 'bị chặn thì không đánh dấu xoá';
  -- đối chứng: thẻ Sản xuất trống xoá như cũ; thẻ CRM trống như 480
  assert pg_temp.xoa('sx4') = 'OK' and pg_temp.da_xoa('sx4'), 'thẻ Sản xuất trống xoá được như cũ';
  assert pg_temp.xoa('deal') = 'OK' and pg_temp.da_xoa('deal'), 'thẻ CRM trống xoá như cũ (480)';
  assert pg_temp.xoa('sx5') = 'OK' and pg_temp.da_xoa('sx5'), 'thẻ Sản xuất chỉ có kế hoạch lắp chưa chi phí xoá được (luồng 294)';
end $$;
-- huỷ đơn mua → xoá được; đơn nháp huỷ → xoá được; lệnh lắp kết thúc → xoá được
do $$ begin
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm1'), 'huy', 'Khách bỏ, huỷ đơn');
  perform public.doi_trang_thai_don_mua(pg_temp.v('dm3'), 'huy', 'Khách bỏ, huỷ đơn');
  assert pg_temp.xoa('sx1') = 'OK' and pg_temp.da_xoa('sx1'), 'đơn mua đã huỷ → xoá được';
  assert pg_temp.xoa('sx3') = 'OK' and pg_temp.da_xoa('sx3'), 'đơn nháp đã huỷ → xoá được';
end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('ld');
select pg_temp.la('00000000-0000-0000-0000-000000607001');
do $$ begin
  assert pg_temp.xoa('sx2') = 'OK' and pg_temp.da_xoa('sx2'), 'lệnh lắp đã kết thúc → xoá được';
end $$;

reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.xoa_the(uuid, text, boolean)', 'execute')
     and has_function_privilege('authenticated', 'public.xoa_the(uuid, text, boolean)', 'execute'), 'quyền gọi hàm';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.xoa_the(uuid, text, boolean)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
