-- Kiểm 076: bộ nhãn — chỉ quản trị HST lưu, tên trùng / màu lạ bị chặn, xoá nhãn gỡ khỏi thẻ;
-- gắn nhãn: quyền sửa thẻ, nhãn module khác bị chặn, thay cả danh sách; người ngoài không đọc được nhãn của thẻ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000760' || x)::uuid, 'u76' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000076a01', 'h-076', 'H76'), ('30000000-0000-0000-0000-000000076a02', 'h-076b', 'H76b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000076c01', '30000000-0000-0000-0000-000000076a01', 'ct76', 'Công ty 76');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000076001', '30000000-0000-0000-0000-000000076a01', '00000000-0000-0000-0000-000000076001', 'QH 76', '2024-01-01'),
  ('20000000-0000-0000-0000-000000076002', '30000000-0000-0000-0000-000000076a01', '00000000-0000-0000-0000-000000076002', 'QT 76', '2024-01-01'),
  ('20000000-0000-0000-0000-000000076003', '30000000-0000-0000-0000-000000076a02', '00000000-0000-0000-0000-000000076003', 'NG 76', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000076a01', '20000000-0000-0000-0000-000000076001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000076001', '10000000-0000-0000-0000-000000076c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000076002', '10000000-0000-0000-0000-000000076c01', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000076a01' and ma = 'crm';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000076a01' and ma = 'marketing';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.n(p_ten text) returns uuid language sql as $$ select id from public.module_nhan where ten = p_ten and module_id in (pg_temp.v('crm'), pg_temp.v('mkt')) $$;
grant execute on function pg_temp.n(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000076002');
do $$ begin
  begin perform public.luu_module_nhan(pg_temp.v('crm'), '[{"ten": "VIP"}]'); raise exception 'LỖI: QT lưu được nhãn';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000076001');
do $$ begin
  perform public.luu_module_nhan(pg_temp.v('crm'), '[{"ten": "VIP", "mau": "do"}, {"ten": "Gọi lại"}, {"ten": "Công trình", "mau": "lam"}]');
  perform public.luu_module_nhan(pg_temp.v('mkt'), '[{"ten": "Nhãn MKT"}]');
  assert (select array_agg(ten || ':' || mau order by thu_tu) from public.module_nhan where module_id = pg_temp.v('crm'))
    = array['VIP:do', 'Gọi lại:xam', 'Công trình:lam'], 'thêm đủ, màu mặc định xám';
  begin perform public.luu_module_nhan(pg_temp.v('crm'), '[{"ten": "A"}, {"ten": " a "}]'); raise exception 'LỖI: tên trùng lọt';
    exception when raise_exception then assert sqlerrm like '%trùng%', sqlerrm; end;
  begin perform public.luu_module_nhan(pg_temp.v('crm'), '[{"ten": "A", "mau": "hong"}]'); raise exception 'LỖI: màu lạ lọt';
    exception when check_violation then null; end;

  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000076c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 76"}'));
  perform public.dat_nhan_ban_ghi(pg_temp.v('a'), array[pg_temp.n('VIP'), pg_temp.n('Gọi lại')]);
  assert (select count(*) from public.ban_ghi_nhan where ban_ghi_id = pg_temp.v('a')) = 2, 'gắn 2 nhãn';
  perform public.dat_nhan_ban_ghi(pg_temp.v('a'), array[pg_temp.n('Gọi lại'), pg_temp.n('Công trình')]);
  assert (select array_agg(nhan_id order by nhan_id) from public.ban_ghi_nhan where ban_ghi_id = pg_temp.v('a'))
    = (select array_agg(x order by x) from unnest(array[pg_temp.n('Gọi lại'), pg_temp.n('Công trình')]) x), 'thay cả danh sách';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_nhan' and ban_ghi_id = pg_temp.v('a')::text), 'ghi nhật ký';
  begin perform public.dat_nhan_ban_ghi(pg_temp.v('a'), array[pg_temp.n('Nhãn MKT')]); raise exception 'LỖI: nhãn module khác lọt';
    exception when raise_exception then assert sqlerrm like '%không thuộc%', sqlerrm; end;
  -- xoá "Gọi lại" khỏi bộ nhãn → gỡ khỏi thẻ
  perform public.luu_module_nhan(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('id', pg_temp.n('Công trình'), 'ten', 'Công trình', 'mau', 'lam')));
  assert (select array_agg(nhan_id) from public.ban_ghi_nhan where ban_ghi_id = pg_temp.v('a')) = array[pg_temp.n('Công trình')], 'xoá nhãn gỡ khỏi thẻ';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000076003');
do $$ begin
  begin perform public.dat_nhan_ban_ghi(pg_temp.v('a'), '{}'); raise exception 'LỖI: người ngoài gắn được';
    exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.ban_ghi_nhan where ban_ghi_id = pg_temp.v('a')), 'người ngoài không đọc được nhãn của thẻ';
  assert not exists (select 1 from public.module_nhan where module_id = pg_temp.v('crm')), 'người ngoài không đọc được bộ nhãn';
end $$;
reset role;
rollback;
