-- Kiểm 488 + 489: việc "Báo giá" tự xong khi báo giá đã gửi / chấp nhận; không lập báo giá hạn đã qua; chuyển báo giá hết hạn bắt lý do.
--   01 QT (chốt, xem tiền) · 02 NV (phụ trách, xem tiền, KHÔNG chốt) · 03 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004880' || x)::uuid, 'u488' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000488a01', 'h-488', 'H488'), ('30000000-0000-0000-0000-000000488a02', 'h-488x', 'H488X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000488c01', '30000000-0000-0000-0000-000000488a01', 'ct488', 'Công ty 488'),
  ('10000000-0000-0000-0000-000000488c02', '30000000-0000-0000-0000-000000488a02', 'ct488x', 'Công ty 488X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004880' || x)::uuid, case when x = '03' then '30000000-0000-0000-0000-000000488a02' else '30000000-0000-0000-0000-000000488a01' end::uuid,
  ('00000000-0000-0000-0000-0000004880' || x)::uuid, 'NV488 ' || x, '2024-01-01'
  from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000488001', '10000000-0000-0000-0000-000000488c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000488002', '10000000-0000-0000-0000-000000488c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000488003', '10000000-0000-0000-0000-000000488c02', 'quan_tri', '2024-01-01');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000488a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.dat_han_cu(p uuid) returns void language sql security definer as $$ update public.chung_tu set han = current_date - 3 where id = p $$;
grant execute on function pg_temp.dat_han_cu(uuid) to authenticated;
create function pg_temp.viec(p_ten text) returns public.ban_ghi_viec language sql security definer as $$
  select * from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('the') and tieu_de = p_ten $$;
grant execute on function pg_temp.viec(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000488a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000488001');
do $$ begin
  insert into t values ('the', public.tao_ban_ghi('10000000-0000-0000-0000-000000488c01', pg_temp.v('crm'),
    '{"tieu_de": "Tủ áo chị Giữ Giá", "phu_trach_id": "20000000-0000-0000-0000-000000488002"}'));
end $$;
reset role;
-- việc "Báo giá" bắt tệp Excel (ca 1), việc cờ "Úp báo giá" (253), việc khác không liên quan
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, chan_chuyen, can_minh_chung, loai_tep) values
  (pg_temp.v('the'), 'Báo giá', true, true, '{excel}'), (pg_temp.v('the'), 'Gọi khách hẹn khảo sát', true, false, '{}');
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, up_bao_gia) values (pg_temp.v('the'), 'Úp file dự toán', true);

-- ── 489: NV lập báo giá hạn đã qua → chặn; hạn hôm nay được. 488: nháp chưa xong việc ──
select pg_temp.la('00000000-0000-0000-0000-000000488002');
do $$ begin
  perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "Tủ áo", "so_luong": 1, "don_gia": 50000000}]');
  assert pg_temp.loi(format('select public.tao_bao_gia(%L, %L)', pg_temp.v('the'), current_date - 1)) like 'Hiệu lực báo giá % đã qua — chọn từ hôm nay',
    'hạn đã qua bị chặn: ' || coalesce(pg_temp.loi(format('select public.tao_bao_gia(%L, %L)', pg_temp.v('the'), current_date - 1)), 'lọt');
  insert into t values ('bg1', public.tao_bao_gia(pg_temp.v('the'), current_date));
  insert into t values ('bg2', public.tao_bao_gia(pg_temp.v('the'), current_date + 15));
  assert (pg_temp.viec('Báo giá')).xong_luc is null, 'báo giá nháp: việc chưa xong';
  -- 488: gửi khách → việc "Báo giá" + "Úp báo giá" tự xong, ghi mã; việc khác giữ
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg2'), 'da_gui');
  assert (pg_temp.viec('Báo giá')).xong_luc is not null and (pg_temp.viec('Báo giá')).ket_qua = 'Tự xong: báo giá BG-00001 v2 đã gửi khách'
     and (pg_temp.viec('Báo giá')).xong_boi = '20000000-0000-0000-0000-000000488002', 'việc Báo giá tự xong: ' || coalesce((pg_temp.viec('Báo giá')).ket_qua, 'chưa');
  assert (pg_temp.viec('Úp file dự toán')).xong_luc is not null, 'việc cờ Úp báo giá tự xong';
  assert (pg_temp.viec('Gọi khách hẹn khảo sát')).xong_luc is null, 'việc khác không đụng';
end $$;

-- ── 489: báo giá hết hạn chuyển thành đơn — NV không chốt thì không chuyển; QT phải ghi lý do ──
reset role;
select pg_temp.dat_han_cu(pg_temp.v('bg1'));
select pg_temp.la('00000000-0000-0000-0000-000000488002');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_chung_tu(%L, null, null, null, %L)', pg_temp.v('bg1'), 'Khách đòi giữ giá cũ')) is not null, 'NV không chốt không chuyển';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000488003');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_chung_tu(%L, null, null, null, %L)', pg_temp.v('bg1'), 'Khách đòi giữ giá cũ')) is not null, 'X (HST khác) không chuyển';
  assert pg_temp.loi(format('select public.tao_bao_gia(%L, %L)', pg_temp.v('the'), current_date + 5)) is not null, 'X không lập báo giá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000488001');
do $$ declare v_dh uuid; begin
  assert pg_temp.loi(format('select public.chuyen_chung_tu(%L)', pg_temp.v('bg1'))) like 'Báo giá BG-00001 v1 hết hạn từ % — ghi lý do chuyển thành đơn%', 'thiếu lý do: ' || coalesce(pg_temp.loi(format('select public.chuyen_chung_tu(%L)', pg_temp.v('bg1'))), 'lọt');
  assert pg_temp.loi(format('select public.chuyen_chung_tu(%L, null, null, null, %L)', pg_temp.v('bg1'), 'giữ giá')) like 'Báo giá BG-00001 v1 hết hạn%', 'lý do quá ngắn';
  assert public.chi_tiet_chung_tu(pg_temp.v('bg1')) ->> 'trang_thai' = 'nhap', 'lỗi thì báo giá giữ nháp';
  v_dh := public.chuyen_chung_tu(pg_temp.v('bg1'), null, null, null, '  Khách đòi giữ giá cũ, chờ anh duyệt  ');
  assert v_dh is not null, 'có lý do thì chuyển được';
  -- báo giá còn hạn: không cần lý do
  assert public.chuyen_chung_tu(pg_temp.v('bg2')) is not null, 'báo giá còn hạn chuyển như cũ';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('the')
    and noi_dung like 'Chuyển báo giá BG-00001 v1 đã hết hạn (%) thành đơn hàng. Lý do: Khách đòi giữ giá cũ, chờ anh duyệt'), 'dòng thời gian có lý do';
  assert (select count(*) from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('the') and noi_dung ~ '50000000|50\.000\.000') = 0, 'không số tiền';
  assert exists (select 1 from public.nhat_ky where bang = 'chung_tu' and ban_ghi_id = pg_temp.v('bg1')::text and sau ->> 'ly_do' = 'Khách đòi giữ giá cũ, chờ anh duyệt'), 'nhật ký có lý do';
  assert (select count(*) from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('the') and noi_dung like 'Chuyển báo giá%') = 1, 'báo giá còn hạn không ghi thêm';
  assert has_function_privilege('authenticated', 'public.chuyen_chung_tu(uuid, date, text, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.chuyen_chung_tu(uuid, date, text, text, text)', 'execute')
     and not exists (select 1 from pg_proc where proname = 'chuyen_chung_tu' and pronargs = 4)
     and not has_function_privilege('authenticated', 'public.bao_gia_xong_viec()', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
