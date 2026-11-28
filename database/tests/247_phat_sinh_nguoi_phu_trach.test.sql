-- Kiểm 247: người chịu trách nhiệm theo loại phát sinh — lưu đúng thứ tự, bỏ trùng; thiếu khoá thì giữ; mảng rỗng thì xoá;
--   chặn người HST khác / mã sai / quá 10 người / không phải mảng; quản trị HST khác không lưu được; QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- HST A: QT = quản trị HST, NV1 = nhân viên. HST B: NGOAI = quản trị HST B.
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002470' || x)::uuid, 'u247' || x || '@t.local' from unnest(array['01','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000247a01', 'h-247', 'H247'), ('30000000-0000-0000-0000-000000247a02', 'h-247b', 'H247B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000247c01', '30000000-0000-0000-0000-000000247a01', 'ct247', 'Công ty 247'),
  ('10000000-0000-0000-0000-000000247c09', '30000000-0000-0000-0000-000000247a02', 'ct247x', 'Công ty HST khác');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id in ('10000000-0000-0000-0000-000000247c01', '10000000-0000-0000-0000-000000247c09') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002470' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000247a02' else '30000000-0000-0000-0000-000000247a01' end::uuid,
       ('00000000-0000-0000-0000-0000002470' || x)::uuid, 'NV 247-' || x, '2024-01-01'
from unnest(array['01','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000247001', '10000000-0000-0000-0000-000000247c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000247004', '10000000-0000-0000-0000-000000247c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000247005', '10000000-0000-0000-0000-000000247c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000247a01', '20000000-0000-0000-0000-000000247001'), ('30000000-0000-0000-0000-000000247a02', '20000000-0000-0000-0000-000000247005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000247a01' and ma = 'crm';
insert into t values ('qt', '20000000-0000-0000-0000-000000247001'), ('nv1', '20000000-0000-0000-0000-000000247004'), ('ngoai', '20000000-0000-0000-0000-000000247005');

do $$ begin
  assert not has_function_privilege('anon', 'public.luu_module_phat_sinh_loai(uuid, jsonb)', 'execute'), 'anon không lưu được loại phát sinh';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.luu_module_phat_sinh_loai(uuid, jsonb)'::regprocedure), 'security definer + search_path rỗng';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000247001');
do $$ declare v_loi text; v_id uuid; begin
  -- lưu mới: đúng thứ tự, bỏ trùng (người trùng giữ lần đầu)
  perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('ten', 'Kính', 'han_ngay', 2,
    'nguoi_phu_trach', jsonb_build_array(pg_temp.v('nv1'), pg_temp.v('qt'), pg_temp.v('nv1')))));
  select id into v_id from public.module_phat_sinh_loai where module_id = pg_temp.v('crm') and ten = 'Kính';
  assert (select nguoi_phu_trach = array[pg_temp.v('nv1'), pg_temp.v('qt')] from public.module_phat_sinh_loai where id = v_id), 'lưu đúng thứ tự, bỏ trùng';
  -- màn cũ lưu không có khoá → giữ nguyên người
  perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('id', v_id, 'ten', 'Kính đổi tên')));
  assert (select nguoi_phu_trach = array[pg_temp.v('nv1'), pg_temp.v('qt')] and ten = 'Kính đổi tên' from public.module_phat_sinh_loai where id = v_id), 'thiếu khoá thì giữ người';
  -- mảng rỗng → xoá người
  perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('id', v_id, 'ten', 'Kính', 'nguoi_phu_trach', '[]'::jsonb)));
  assert (select nguoi_phu_trach = '{}' from public.module_phat_sinh_loai where id = v_id), 'mảng rỗng thì xoá';
  -- người HST khác
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('id', v_id, 'ten', 'Kính',
    'nguoi_phu_trach', jsonb_build_array(pg_temp.v('ngoai'))))); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%hệ sinh thái%', 'chặn người HST khác: ' || coalesce(v_loi, 'không lỗi');
  -- mã sai
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), '[{"ten": "Kính", "nguoi_phu_trach": ["abc"]}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%không hợp lệ%', 'chặn mã sai: ' || coalesce(v_loi, 'không lỗi');
  -- không phải mảng
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), '[{"ten": "Kính", "nguoi_phu_trach": "x"}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%không hợp lệ%', 'chặn không phải mảng';
  -- quá 10 người
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('ten', 'Kính',
    'nguoi_phu_trach', (select jsonb_agg(gen_random_uuid()) from generate_series(1, 11))))); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like '%tối đa 10%', 'chặn quá 10 người';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000247005');
do $$ declare v_loi text; begin
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), '[{"ten": "X"}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi is not null, 'quản trị HST khác không lưu được';
end $$;
reset role;

rollback;
