-- Kiểm 189: viec_cua_toi() chỉ trả việc chưa xong của tôi, trên thẻ còn mở của công ty đã chọn; xếp theo hạn (không hạn cuối). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001890' || x)::uuid, 'u189' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000189a01', 'h-189', 'H189');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000189c01', '30000000-0000-0000-0000-000000189a01', 'ct189', 'Công ty 189');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000189c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000189a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001890' || x)::uuid, '30000000-0000-0000-0000-000000189a01', ('00000000-0000-0000-0000-0000001890' || x)::uuid, 'NV 189-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000189001', '10000000-0000-0000-0000-000000189c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000189002', '10000000-0000-0000-0000-000000189c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000189a01', '20000000-0000-0000-0000-000000189001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000189c01'), ('qt', '20000000-0000-0000-0000-000000189001'), ('nv1', '20000000-0000-0000-0000-000000189002');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000189a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000189001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Mở', 'phu_trach_id', pg_temp.v('nv1')))),
                       ('d', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Đóng', 'phu_trach_id', pg_temp.v('nv1'))));
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Không hạn', 'nguoi_lam_id', pg_temp.v('nv1')));
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Hạn muộn', 'nguoi_lam_id', pg_temp.v('nv1'), 'han', '2030-05-01'));
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Hạn sớm', 'nguoi_lam_id', pg_temp.v('nv1'), 'han', '2020-05-01'));
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Đã xong', 'nguoi_lam_id', pg_temp.v('nv1'), 'xong', true));
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Của QT', 'nguoi_lam_id', pg_temp.v('qt')));
  perform public.luu_viec_ban_ghi(pg_temp.v('d'), null, jsonb_build_object('tieu_de', 'Thẻ đóng', 'nguoi_lam_id', pg_temp.v('nv1')));
end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('d');

select pg_temp.la('00000000-0000-0000-0000-000000189002');
do $$ declare d jsonb := public.viec_cua_toi(pg_temp.v('ct')); begin
  assert (select array_agg(x ->> 'tieu_de' order by o) from jsonb_array_elements(d) with ordinality a(x, o)) = array['Hạn sớm', 'Hạn muộn', 'Không hạn'], d::text;
  assert d -> 0 ->> 'module_ma' = 'crm' and d -> 0 ->> 'the' = 'Mở' and (d -> 0 ->> 'ban_ghi_id')::uuid = pg_temp.v('c'), 'kèm thẻ';
  assert public.viec_cua_toi(gen_random_uuid()) = '[]', 'công ty khác rỗng';
end $$;
reset role;

rollback;
