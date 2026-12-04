-- Kiểm 515 (vá C1): báo giá hết hạn không "Chấp nhận" tay được (đường lách lý do của 489); chuyen_chung_tu có lý do vẫn chuyển được.
--   01 QT (chốt) · 02 NV (phụ trách, KHÔNG chốt) · 03 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005150' || x)::uuid, 'u515' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000515a01', 'h-515', 'H515'), ('30000000-0000-0000-0000-000000515a02', 'h-515x', 'H515X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000515c01', '30000000-0000-0000-0000-000000515a01', 'ct515', 'Công ty 515'),
  ('10000000-0000-0000-0000-000000515c02', '30000000-0000-0000-0000-000000515a02', 'ct515x', 'Công ty 515X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005150' || x)::uuid, case when x = '03' then '30000000-0000-0000-0000-000000515a02' else '30000000-0000-0000-0000-000000515a01' end::uuid,
  ('00000000-0000-0000-0000-0000005150' || x)::uuid, 'NV515 ' || x, '2024-01-01'
  from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000515001', '10000000-0000-0000-0000-000000515c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000515002', '10000000-0000-0000-0000-000000515c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000515003', '10000000-0000-0000-0000-000000515c02', 'quan_tri', '2024-01-01');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000515a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.dat_han_cu(p uuid) returns void language sql security definer as $$ update public.chung_tu set han = current_date - 3 where id = p $$;
grant execute on function pg_temp.dat_han_cu(uuid) to authenticated;
create function pg_temp.tt(p uuid) returns text language sql security definer as $$ select trang_thai from public.chung_tu where id = p $$;
grant execute on function pg_temp.tt(uuid) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000515a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000515001');
do $$ begin
  insert into t values ('the', public.tao_ban_ghi('10000000-0000-0000-0000-000000515c01', pg_temp.v('crm'),
    '{"tieu_de": "Tủ áo chị Đồng Ý", "phu_trach_id": "20000000-0000-0000-0000-000000515002"}'));
end $$;

-- NV lập ba báo giá: bg1 gửi khách rồi hết hạn, bg2 còn hạn, bg3 bị từ chối rồi hết hạn
select pg_temp.la('00000000-0000-0000-0000-000000515002');
do $$ begin
  perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "Tủ áo", "so_luong": 1, "don_gia": 30000000}]');
  insert into t values ('bg1', public.tao_bao_gia(pg_temp.v('the'), current_date));
  insert into t values ('bg2', public.tao_bao_gia(pg_temp.v('the'), current_date + 10));
  insert into t values ('bg3', public.tao_bao_gia(pg_temp.v('the'), current_date));
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg1'), 'da_gui');
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg3'), 'tu_choi');
end $$;
reset role;
select pg_temp.dat_han_cu(pg_temp.v('bg1')), pg_temp.dat_han_cu(pg_temp.v('bg3'));

-- ── C1: NV (không chốt) "Chấp nhận" báo giá hết hạn → chặn; báo giá còn hạn thì được ──
select pg_temp.la('00000000-0000-0000-0000-000000515002');
do $$ begin
  assert pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg1'), 'chap_nhan'))
    like 'Báo giá BG-00001 v1 hết hạn từ % — bấm "Lập đơn" và ghi lý do, hoặc lập phiên bản mới',
    'NV chấp nhận báo giá hết hạn phải bị chặn: ' || coalesce(pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg1'), 'chap_nhan')), 'lọt');
  assert pg_temp.tt(pg_temp.v('bg1')) = 'da_gui', 'báo giá giữ "đã gửi"';
  assert pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg3'), 'chap_nhan')) like 'Báo giá % hết hạn%',
    'từ chối → chấp nhận khi hết hạn cũng bị chặn';
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg2'), 'chap_nhan');
  assert pg_temp.tt(pg_temp.v('bg2')) = 'chap_nhan', 'báo giá còn hạn chấp nhận như cũ';
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg2'), 'da_gui');
end $$;

-- ── QT (có quyền chốt) cũng không "Chấp nhận" tay được; Lập đơn thiếu lý do → chặn; có lý do → chuyển, ghi dấu ──
select pg_temp.la('00000000-0000-0000-0000-000000515001');
do $$ begin
  assert pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg1'), 'chap_nhan')) like 'Báo giá % hết hạn%', 'QT chấp nhận tay bị chặn';
  assert pg_temp.loi(format('select public.chuyen_chung_tu(%L)', pg_temp.v('bg1'))) like 'Báo giá BG-00001 v1 hết hạn từ % — ghi lý do chuyển thành đơn%', 'Lập đơn thiếu lý do';
  assert public.chuyen_chung_tu(pg_temp.v('bg1'), null, null, null, 'Khách đồng ý giá cũ, anh Hùng đã duyệt') is not null, 'có lý do thì Lập đơn được';
  assert pg_temp.tt(pg_temp.v('bg1')) = 'chap_nhan', 'báo giá thành chấp nhận';
  -- cờ chỉ cho đúng báo giá vừa chuyển: bg3 (cùng giao dịch) vẫn bị chặn
  assert pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg3'), 'chap_nhan')) like 'Báo giá % hết hạn%', 'cờ không lan sang báo giá khác';
end $$;

-- ── X (HST khác) không đổi trạng thái được ──
select pg_temp.la('00000000-0000-0000-0000-000000515003');
do $$ begin
  assert pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg2'), 'chap_nhan')) is not null, 'X không đổi';
end $$;
reset role;
do $$ begin
  assert pg_temp.tt(pg_temp.v('bg2')) = 'da_gui', 'X không đổi được bg2';
  assert exists (select 1 from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('the')
    and noi_dung like 'Chuyển báo giá BG-00001 v1 đã hết hạn (%) thành đơn hàng. Lý do: Khách đồng ý giá cũ, anh Hùng đã duyệt'), 'dòng thời gian có lý do';
  assert not has_function_privilege('authenticated', 'public.chan_chap_nhan_het_han()', 'execute')
     and not has_function_privilege('anon', 'public.chan_chap_nhan_het_han()', 'execute')
     and not has_function_privilege('anon', 'public.chuyen_chung_tu(uuid, date, text, text, text)', 'execute')
     and has_function_privilege('authenticated', 'public.chuyen_chung_tu(uuid, date, text, text, text)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
