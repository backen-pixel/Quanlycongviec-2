-- Kiểm 185: nhac_han_crm() — thẻ CRM sắp hạn / quá hạn → phụ trách; việc sắp hạn / quá hạn → người làm; khách cần chăm sóc → phụ trách;
--   không gửi lần hai cùng mốc; quá hạn cũ hơn 7 ngày, thẻ đã đóng, việc đã xong thì không nhắc; chỉ service_role gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001850' || x)::uuid, 'u185' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000185a01', 'h-185', 'H185');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000185c01', '30000000-0000-0000-0000-000000185a01', 'ct185', 'Công ty 185');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000185c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000185a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001850' || x)::uuid, '30000000-0000-0000-0000-000000185a01', ('00000000-0000-0000-0000-0000001850' || x)::uuid, 'NV 185-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000185001', '10000000-0000-0000-0000-000000185c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000185002', '10000000-0000-0000-0000-000000185c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000185003', '10000000-0000-0000-0000-000000185c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000185a01', '20000000-0000-0000-0000-000000185001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000185c01'), ('nv1', '20000000-0000-0000-0000-000000185002'), ('nv2', '20000000-0000-0000-0000-000000185003');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000185a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000185001');
do $$ declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  insert into t values
    ('mai',   public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Mai', 'phu_trach_id', pg_temp.v('nv1'), 'han_chot', v_nay + 1))),
    ('qua',   public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Quá', 'phu_trach_id', pg_temp.v('nv1'), 'han_chot', v_nay - 3))),
    ('cu',    public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Cũ', 'phu_trach_id', pg_temp.v('nv1'), 'han_chot', v_nay - 30))),
    ('xa',    public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Xa', 'phu_trach_id', pg_temp.v('nv1'), 'han_chot', v_nay + 5))),
    ('khach', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Khách', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t values
    ('v1', public.luu_viec_ban_ghi(pg_temp.v('xa'), null, jsonb_build_object('tieu_de', 'Gọi khách', 'nguoi_lam_id', pg_temp.v('nv2'), 'han', v_nay))),
    ('v2', public.luu_viec_ban_ghi(pg_temp.v('xa'), null, jsonb_build_object('tieu_de', 'Đã xong', 'nguoi_lam_id', pg_temp.v('nv2'), 'han', v_nay, 'xong', true)));
end $$;
reset role;

-- thẻ khách: sang cột Khách, 40 ngày không hoạt động (ngưỡng mặc định 30)
update public.ban_ghi set buoc_id = (select id from public.module_buoc where module_id = pg_temp.v('crm') and nhom = 'khach' and loai <> 'huy' order by thu_tu limit 1)
where id = pg_temp.v('khach');
update public.ban_ghi set cap_nhat_luc = now() - interval '40 days', chuyen_khach_luc = now() - interval '40 days' where id = pg_temp.v('khach');

do $$ declare n int; begin
  assert not has_function_privilege('authenticated', 'public.nhac_han_crm()', 'execute'), 'người dùng không gọi được';
  assert has_function_privilege('service_role', 'public.nhac_han_crm()', 'execute'), 'service_role gọi được';

  perform public.nhac_han_crm();
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and ban_ghi_id = pg_temp.v('mai') and noi_dung like 'Thẻ đến hạn ngày mai:%') = 1, 'sắp hạn';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and ban_ghi_id = pg_temp.v('qua') and noi_dung like 'Thẻ quá hạn%') = 1, 'quá hạn';
  assert not exists (select 1 from public.thong_bao where ban_ghi_id in (pg_temp.v('cu'), pg_temp.v('xa')) and nhan_vien_id = pg_temp.v('nv1')), 'quá hạn cũ / hạn xa không nhắc';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv2') and ban_ghi_id = pg_temp.v('xa') and noi_dung like 'Việc đến hạn hôm nay: Gọi khách%') = 1, 'việc → người làm';
  assert not exists (select 1 from public.thong_bao where noi_dung like '%Đã xong%' and nhan_vien_id = pg_temp.v('nv2')), 'việc xong không nhắc';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and ban_ghi_id = pg_temp.v('khach') and noi_dung like 'Khách cần chăm sóc (40 ngày%') = 1, 'chăm sóc';

  -- lượt sau: không gửi trùng
  select count(*) into n from public.thong_bao where nhan_vien_id in (pg_temp.v('nv1'), pg_temp.v('nv2'));
  perform public.nhac_han_crm();
  assert (select count(*) from public.thong_bao where nhan_vien_id in (pg_temp.v('nv1'), pg_temp.v('nv2'))) = n, 'không gửi lần hai';

  -- đổi hạn → mốc mới, nhắc lại; thẻ đã đóng thì không
  update public.ban_ghi set han_chot = (now() at time zone 'Asia/Ho_Chi_Minh')::date where id = pg_temp.v('mai');
  update public.ban_ghi set han_chot = (now() at time zone 'Asia/Ho_Chi_Minh')::date - 1, ket_thuc_luc = now() where id = pg_temp.v('qua');
  perform public.nhac_han_crm();
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('mai') and noi_dung like 'Thẻ đến hạn hôm nay:%') = 1, 'đổi hạn nhắc lại';
  assert (select count(*) from public.thong_bao where ban_ghi_id = pg_temp.v('qua')) = 1, 'thẻ đóng không nhắc';
end $$;

rollback;
