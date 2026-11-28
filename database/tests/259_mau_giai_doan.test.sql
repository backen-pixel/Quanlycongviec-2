-- Kiểm 259: màu giai đoạn — luu_pipeline lưu / giữ khi không gửi / bỏ khi gửi rỗng, chặn màu lạ, sao_chep_pipeline chép màu,
--   authenticated đọc được cột. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1 phụ trách thẻ · NV4 người ngoài thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002590' || x)::uuid, 'u259' || x || '@t.local' from unnest(array['01','02','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000259a01', 'h-259', 'H259');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000259c01', '30000000-0000-0000-0000-000000259a01', 'ct259', 'Công ty 259');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000259c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000259a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002590' || x)::uuid, '30000000-0000-0000-0000-000000259a01', ('00000000-0000-0000-0000-0000002590' || x)::uuid, 'NV 259-' || x, '2024-01-01'
from unnest(array['01','02','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000259001', '10000000-0000-0000-0000-000000259c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000259002', '10000000-0000-0000-0000-000000259c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000259005', '10000000-0000-0000-0000-000000259c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000259a01', '20000000-0000-0000-0000-000000259001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
create function pg_temp.viec(the text, k text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v(the))) x where (x ->> 'id')::uuid = pg_temp.v(k) $$;
grant execute on function pg_temp.viec(text, text) to authenticated;
-- danh sách giai đoạn của pipeline mặc định để gửi luu_pipeline; p_co = { thu_tu: cờ thêm vào giai đoạn đó }
create function pg_temp.ds_buoc(p_co jsonb) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai) || coalesce(p_co -> thu_tu::text, '{}') order by thu_tu)
  from public.module_buoc where pipeline_id = pg_temp.v('pl') and dang_hoat_dong $$;
grant execute on function pg_temp.ds_buoc(jsonb) to authenticated;
-- hạn của thẻ dạng chữ 'ngày giờ' ('-' = trống) để so gọn
create function pg_temp.han(k text) returns text language sql security definer as $$
  select coalesce(han_chot::text, '-') || ' ' || coalesce(to_char(han_gio, 'HH24:MI'), '-') from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.han(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000259c01'), ('qt', '20000000-0000-0000-0000-000000259001'),
  ('nv1', '20000000-0000-0000-0000-000000259002'), ('nv4', '20000000-0000-0000-0000-000000259005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000259a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;

do $$ begin
  assert has_column_privilege('authenticated', 'public.module_buoc', 'mau', 'select'), 'authenticated đọc được màu';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000259001');
do $$ declare v_loi text; v_pl uuid; begin
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"2": {"mau": "cam"}, "5": {"mau": "tim"}}'));
  assert (select mau from public.module_buoc where id = pg_temp.v('b_2')) = 'cam' and (select mau from public.module_buoc where id = pg_temp.v('b_5')) = 'tim', 'lưu màu';
  assert (select mau from public.module_buoc where id = pg_temp.v('b_1')) is null, 'không đặt = null (theo loại)';
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{}'));
  assert (select mau from public.module_buoc where id = pg_temp.v('b_2')) = 'cam', 'không gửi khoá → giữ';
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"5": {"mau": ""}}'));
  assert (select mau from public.module_buoc where id = pg_temp.v('b_5')) is null, 'gửi rỗng → bỏ màu';
  begin perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"2": {"mau": "#ff0000"}}')); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi = 'Màu giai đoạn không hợp lệ', coalesce(v_loi, 'không lỗi');
  v_pl := public.sao_chep_pipeline(pg_temp.v('pl'), pg_temp.v('ct'), null, 'Pipeline CT 259');
  assert (select mau from public.module_buoc where pipeline_id = v_pl and ma_chuan = pg_temp.ma('b_2')) = 'cam', 'sao chép pipeline chép màu';
end $$;

rollback;
