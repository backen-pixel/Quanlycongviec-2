-- Kiểm 276: vai trò mẫu có phân hệ, HST mới chép kèm phân hệ (trigger), quản trị HST đổi được, nhân viên không đổi được, giá trị lạ bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;
-- T-454 597 v2: chỉnh vì cửa ghi chuẩn của đội AI (595, K7b): luu_vai_tro nay nhận request_id + version + lý do + p_tao_moi.
-- Không đổi ý kiểm phần phân hệ; version = phiên bản ma trận hiện tại (đọc bỏ qua RLS), request_id mới mỗi lần.
create function pg_temp.k7_vm(p_hst uuid) returns int language sql security definer as $k7$
  select coalesce(max(so_phien_ban), 0) from public.ma_tran_phien_ban where he_sinh_thai_id = p_hst $k7$;
grant execute on function pg_temp.k7_vm(uuid) to authenticated;

do $$ begin
  assert (select phan_he from public.vai_tro_mau where ma = 'quan_doc_xuong') = 'san_xuat' and (select phan_he from public.vai_tro_mau where ma = 'mua_hang') = 'thu_mua'
     and (select phan_he from public.vai_tro_mau where ma = 'nhan_vien') = 'chung', 'mẫu có phân hệ';
  assert not exists (select 1 from public.vai_tro v join public.vai_tro_mau m on m.ma = v.ma where v.phan_he is distinct from m.phan_he), 'HST đang có khớp mẫu';
end $$;

-- HST mới (chép vai trò mẫu): vai trò mang phân hệ theo mẫu
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000276001', 'u27601@t.local'), ('00000000-0000-0000-0000-000000276002', 'u27602@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000276a01', 'h-276', 'H276');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000276c01', '30000000-0000-0000-0000-000000276a01', 'ct276', 'CT 276');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000276001', '30000000-0000-0000-0000-000000276a01', '00000000-0000-0000-0000-000000276001', 'QT 276', '2024-01-01'),
  ('20000000-0000-0000-0000-000000276002', '30000000-0000-0000-0000-000000276a01', '00000000-0000-0000-0000-000000276002', 'NV 276', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000276001', '10000000-0000-0000-0000-000000276c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000276002', '10000000-0000-0000-0000-000000276c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000276a01', '20000000-0000-0000-0000-000000276001');
do $$ begin
  assert (select phan_he from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000276a01' and ma = 'tho_xuong') = 'san_xuat', 'HST mới: thợ → Sản xuất';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000276001');
do $$ begin
  perform public.luu_vai_tro(gen_random_uuid(), '30000000-0000-0000-0000-000000276a01', pg_temp.k7_vm('30000000-0000-0000-0000-000000276a01'), 'sale_276', 'Sale 276', null, 'Thử phân hệ 276', true);
  assert (select phan_he from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000276a01' and ma = 'sale_276') is null, 'vai trò tự tạo: chưa phân hệ (= Chung)';
  perform public.dat_phan_he_vai_tro('30000000-0000-0000-0000-000000276a01', 'sale_276', 'crm');
  assert (select phan_he from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000276a01' and ma = 'sale_276') = 'crm', 'quản trị đặt CRM';
  assert pg_temp.loi('select public.dat_phan_he_vai_tro(''30000000-0000-0000-0000-000000276a01'', ''sale_276'', ''abc'')') = 'Phân hệ không hợp lệ', 'giá trị lạ';
  assert pg_temp.loi('select public.dat_phan_he_vai_tro(''30000000-0000-0000-0000-000000276a01'', ''khong_co'', ''crm'')') = 'Không có vai trò này', 'mã lạ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000276002');
do $$ begin
  assert pg_temp.loi('select public.dat_phan_he_vai_tro(''30000000-0000-0000-0000-000000276a01'', ''sale_276'', ''san_xuat'')') is not null, 'nhân viên không đổi được';
end $$;

rollback;
