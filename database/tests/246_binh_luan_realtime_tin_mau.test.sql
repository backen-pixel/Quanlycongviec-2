-- Kiểm 246: kênh "the:<thẻ>" (người xem được thẻ vào được, người HST khác / mã sai / ứng dụng kết nối bị chặn), bình luận mới phát
--   tín hiệu không kèm nội dung, tin mẫu (quản trị HST đặt được, kiểm độ dài / số câu / kiểu, người thường và HST khác bị chặn), QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- HST A: QT = quản trị HST + quản trị CT1 · NV1 = nhân viên CT1. HST B: NGOAI = quản trị HST B.
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002460' || x)::uuid, 'u246' || x || '@t.local' from unnest(array['01','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000246a01', 'h-246', 'H246'), ('30000000-0000-0000-0000-000000246a02', 'h-246b', 'H246B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000246c01', '30000000-0000-0000-0000-000000246a01', 'ct246', 'Công ty 246'),
  ('10000000-0000-0000-0000-000000246c09', '30000000-0000-0000-0000-000000246a02', 'ct246x', 'Công ty HST khác');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id in ('10000000-0000-0000-0000-000000246c01', '10000000-0000-0000-0000-000000246c09') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002460' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000246a02' else '30000000-0000-0000-0000-000000246a01' end::uuid,
       ('00000000-0000-0000-0000-0000002460' || x)::uuid, 'NV 246-' || x, '2024-01-01'
from unnest(array['01','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000246001', '10000000-0000-0000-0000-000000246c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000246004', '10000000-0000-0000-0000-000000246c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000246005', '10000000-0000-0000-0000-000000246c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000246a01', '20000000-0000-0000-0000-000000246001'), ('30000000-0000-0000-0000-000000246a02', '20000000-0000-0000-0000-000000246005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct1', '10000000-0000-0000-0000-000000246c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000246a01' and ma = 'crm';

-- ── QUYỀN hàm ──
do $$ begin
  assert not has_function_privilege('anon', 'public.dat_tin_mau_binh_luan(uuid, jsonb)', 'execute'), 'anon không đặt tin mẫu';
  assert has_function_privilege('authenticated', 'public.dat_tin_mau_binh_luan(uuid, jsonb)', 'execute'), 'authenticated gọi được';
  assert not has_function_privilege('authenticated', 'public.binh_luan_bao_moi()', 'execute'), 'hàm trigger đóng';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.dat_tin_mau_binh_luan(uuid, jsonb)'::regprocedure)
     and (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.binh_luan_bao_moi()'::regprocedure), 'security definer + search_path rỗng';
  assert (select tin_mau_binh_luan = '{}' from public.module where id = pg_temp.v('crm')), 'mặc định không có tin mẫu';
end $$;

-- ── A. Kênh "the:" ──
select pg_temp.la('00000000-0000-0000-0000-000000246001');
do $$ begin
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 246"}'));
  assert public.duoc_vao_kenh('the:' || pg_temp.v('c1')), 'người xem được thẻ vào kênh thẻ';
  assert not public.duoc_vao_kenh('the:khong-phai-uuid'), 'mã sai bị chặn';
  assert not public.duoc_vao_kenh('the:' || gen_random_uuid()), 'thẻ không tồn tại bị chặn';
  assert public.duoc_vao_kenh('nv:20000000-0000-0000-0000-000000246001'), 'kênh cũ vẫn chạy';
end $$;
select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-000000246001', 'role', 'authenticated', 'client_id', 'x')::text, true);
do $$ begin
  assert not public.duoc_vao_kenh('the:' || pg_temp.v('c1')), 'ứng dụng kết nối (client_id) bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000246005');
do $$ begin
  assert not public.duoc_vao_kenh('the:' || pg_temp.v('c1')), 'quản trị HST khác không vào kênh thẻ';
end $$;
reset role;

-- bình luận mới (kể cả riêng tư) phát tín hiệu chỉ có mã + người viết; ghi bình luận không hỏng
insert into public.ban_ghi_binh_luan (id, ban_ghi_id, nguoi_id, noi_dung, rieng)
values ('60000000-0000-0000-0000-000000246001', pg_temp.v('c1'), '20000000-0000-0000-0000-000000246001', 'Bí mật 246', true);
do $$ declare m jsonb; begin
  select payload into m from realtime.messages where topic = 'the:' || pg_temp.v('c1') and event = 'binh_luan' order by inserted_at desc limit 1;
  assert m is not null, 'có tín hiệu trên kênh thẻ';
  assert m ->> 'id' = '60000000-0000-0000-0000-000000246001' and m ->> 'nguoi_id' = '20000000-0000-0000-0000-000000246001', 'tín hiệu có mã + người';
  assert m::text not like '%Bí mật%', 'tín hiệu không mang nội dung';
end $$;

-- ── B. Tin mẫu ──
select pg_temp.la('00000000-0000-0000-0000-000000246001');
do $$ declare v_loi text; begin
  perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), '["  Đã nhận deal ", "Đang lên bảng vẽ"]');
  assert (select tin_mau_binh_luan = array['Đã nhận deal', 'Đang lên bảng vẽ'] from public.module where id = pg_temp.v('crm')), 'lưu đúng thứ tự, cắt khoảng trắng';
  begin perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), '["   "]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Tin mẫu%', 'câu rỗng bị chặn';
  begin perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), to_jsonb(array[repeat('a', 201)])); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Tin mẫu%', 'câu quá 200 ký tự bị chặn';
  begin perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), (select jsonb_agg('c' || g) from generate_series(1, 13) g)); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Tin mẫu%', 'quá 12 câu bị chặn';
  begin perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), '[1]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Tin mẫu%', 'không phải chuỗi bị chặn';
  perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), '[]');
  assert (select tin_mau_binh_luan = '{}' from public.module where id = pg_temp.v('crm')), 'xoá hết được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000246004');
do $$ declare v_loi text; begin
  begin perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), '["x"]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi is not null, 'nhân viên thường không đặt được tin mẫu';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000246005');
do $$ declare v_loi text; begin
  begin perform public.dat_tin_mau_binh_luan(pg_temp.v('crm'), '["x"]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi is not null, 'quản trị HST khác không đặt được tin mẫu';
end $$;
reset role;

rollback;
