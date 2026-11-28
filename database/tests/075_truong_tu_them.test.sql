-- Kiểm 075: trường tự thêm — chỉ quản trị HST lưu, thay cả danh sách, không đổi kiểu; kiểm kiểu từng giá trị;
-- tạo thẻ đòi đủ trường bắt buộc; sửa không xoá được trường bắt buộc; người ngoài không sửa được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · QT = quản trị công ty 75 · NG = người HST khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000750' || x)::uuid, 'u75' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000075a01', 'h-075', 'H75'), ('30000000-0000-0000-0000-000000075a02', 'h-075b', 'H75b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000075c01', '30000000-0000-0000-0000-000000075a01', 'ct75', 'Công ty 75');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000075001', '30000000-0000-0000-0000-000000075a01', '00000000-0000-0000-0000-000000075001', 'QH 75', '2024-01-01'),
  ('20000000-0000-0000-0000-000000075002', '30000000-0000-0000-0000-000000075a01', '00000000-0000-0000-0000-000000075002', 'QT 75', '2024-01-01'),
  ('20000000-0000-0000-0000-000000075003', '30000000-0000-0000-0000-000000075a02', '00000000-0000-0000-0000-000000075003', 'NG 75', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000075a01', '20000000-0000-0000-0000-000000075001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000075001', '10000000-0000-0000-0000-000000075c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000075002', '10000000-0000-0000-0000-000000075c01', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000075a01' and ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.f(p_ten text) returns text language sql as $$ select id::text from public.module_truong where module_id = pg_temp.v('crm') and ten = p_ten $$;
grant execute on function pg_temp.f(text) to authenticated;

-- ── QT không phải quản trị HST: không lưu được trường ──
select pg_temp.la('00000000-0000-0000-0000-000000075002');
do $$ begin
  begin perform public.luu_module_truong(pg_temp.v('crm'), '[{"ten": "A", "kieu": "chu"}]'); raise exception 'LỖI: QT lưu được trường';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── QH lưu: thêm, sửa, sắp xếp; không đổi kiểu; lựa chọn trùng bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000075001');
do $$ declare v_id text; begin
  perform public.luu_module_truong(pg_temp.v('crm'), '[
    {"ten": "Loại lead", "kieu": "chon_mot", "lua_chon": ["Khách lẻ", "Đại lý"], "bat_buoc": true},
    {"ten": "Người giới thiệu", "kieu": "chu"}, {"ten": "Số phòng", "kieu": "so"}, {"ten": "Ngân sách", "kieu": "tien"},
    {"ten": "Ngày hẹn", "kieu": "ngay"}, {"ten": "Hạng mục", "kieu": "chon_nhieu", "lua_chon": ["Bếp", "Tủ áo"]}]');
  assert (select array_agg(ten order by thu_tu) from public.module_truong where module_id = pg_temp.v('crm'))
    = array['Loại lead', 'Người giới thiệu', 'Số phòng', 'Ngân sách', 'Ngày hẹn', 'Hạng mục'], 'thêm đủ, đúng thứ tự';
  assert (select lua_chon from public.module_truong where id::text = pg_temp.f('Người giới thiệu')) = '[]', 'kiểu chữ không giữ lựa chọn';
  -- đổi thứ tự + đổi tên + gửi kiểu khác: giữ kiểu cũ; bỏ "Số phòng" khỏi mảng → xoá
  v_id := pg_temp.f('Ngân sách');
  perform public.luu_module_truong(pg_temp.v('crm'), jsonb_build_array(
    jsonb_build_object('id', v_id, 'ten', 'Ngân sách dự kiến', 'kieu', 'chu'),
    jsonb_build_object('id', pg_temp.f('Loại lead'), 'ten', 'Loại lead', 'lua_chon', '["Khách lẻ", "Đại lý", "Công trình"]'::jsonb, 'bat_buoc', true),
    jsonb_build_object('id', pg_temp.f('Người giới thiệu'), 'ten', 'Người giới thiệu'),
    jsonb_build_object('id', pg_temp.f('Ngày hẹn'), 'ten', 'Ngày hẹn'),
    jsonb_build_object('id', pg_temp.f('Hạng mục'), 'ten', 'Hạng mục', 'lua_chon', '["Bếp", "Tủ áo"]'::jsonb)));
  assert (select ten || ':' || kieu || ':' || thu_tu from public.module_truong where id::text = v_id) = 'Ngân sách dự kiến:tien:1', 'sửa tên, giữ kiểu, lên đầu';
  assert pg_temp.f('Số phòng') is null, 'bỏ khỏi mảng → xoá';
  begin perform public.luu_module_truong(pg_temp.v('crm'), '[{"ten": "X", "kieu": "chon_mot", "lua_chon": ["A", "A"]}]'); raise exception 'LỖI: lựa chọn trùng lọt';
    exception when raise_exception then assert sqlerrm like '%không trùng%', sqlerrm; end;
  begin perform public.luu_module_truong(pg_temp.v('crm'), '[{"id": "00000000-0000-0000-0000-000000000000", "ten": "X"}]'); raise exception 'LỖI: id lạ lọt';
    exception when raise_exception then assert sqlerrm like '%không thuộc%', sqlerrm; end;
end $$;

-- ── Tạo thẻ: thiếu trường bắt buộc bị chặn; giá trị sai kiểu bị chặn; đủ thì lưu ──
do $$ begin
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000075c01', pg_temp.v('crm'), '{"tieu_de": "Thiếu"}'); raise exception 'LỖI: thiếu bắt buộc lọt';
    exception when raise_exception then assert sqlerrm like 'Chưa điền trường bắt buộc: Loại lead%', sqlerrm; end;
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000075c01', pg_temp.v('crm'),
      jsonb_build_object('tieu_de', 'Sai', 'truong', jsonb_build_object(pg_temp.f('Loại lead'), 'Lạ'))); raise exception 'LỖI: lựa chọn lạ lọt';
    exception when raise_exception then assert sqlerrm like '%trong danh sách%', sqlerrm; end;
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000075c01', pg_temp.v('crm'),
      jsonb_build_object('tieu_de', 'Sai', 'truong', jsonb_build_object(pg_temp.f('Loại lead'), 'Đại lý', pg_temp.f('Ngân sách dự kiến'), -5))); raise exception 'LỖI: tiền âm lọt';
    exception when raise_exception then assert sqlerrm like '%tiền%', sqlerrm; end;
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000075c01', pg_temp.v('crm'),
      jsonb_build_object('tieu_de', 'Sai', 'truong', jsonb_build_object(pg_temp.f('Loại lead'), 'Đại lý', pg_temp.f('Ngày hẹn'), '2026-02-30'))); raise exception 'LỖI: ngày sai lọt';
    exception when raise_exception then assert sqlerrm like '%phải là ngày%', sqlerrm; end;
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000075c01', pg_temp.v('crm'),
      jsonb_build_object('tieu_de', 'Sai', 'truong', jsonb_build_object(pg_temp.f('Loại lead'), 'Đại lý', '00000000-0000-0000-0000-000000000000', 'x'))); raise exception 'LỖI: trường lạ lọt';
    exception when raise_exception then assert sqlerrm like '%không thuộc%', sqlerrm; end;
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000075c01', pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Đủ',
    'truong', jsonb_build_object(pg_temp.f('Loại lead'), 'Đại lý', pg_temp.f('Người giới thiệu'), '  Anh Tư  ', pg_temp.f('Ngân sách dự kiến'), 120000000,
      pg_temp.f('Ngày hẹn'), '2026-12-01', pg_temp.f('Hạng mục'), jsonb_build_array('Bếp', 'Bếp', 'Tủ áo')))));
end $$;
do $$ declare r jsonb; begin
  select truong into r from public.ban_ghi where id = pg_temp.v('a');
  assert r ->> pg_temp.f('Loại lead') = 'Đại lý' and r ->> pg_temp.f('Người giới thiệu') = 'Anh Tư', 'lưu + cắt khoảng trắng, được ' || r::text;
  assert (r ->> pg_temp.f('Ngân sách dự kiến'))::numeric = 120000000 and r ->> pg_temp.f('Ngày hẹn') = '2026-12-01', 'tiền, ngày';
  assert jsonb_array_length(r -> pg_temp.f('Hạng mục')) = 2, 'chọn nhiều bỏ trùng';
  assert (public.chi_tiet_ban_ghi(pg_temp.v('a')) -> 'truong') = r, 'chi tiết thẻ trả truong';
end $$;

-- ── Sửa: gộp, xoá trường thường, không xoá được trường bắt buộc ──
do $$ declare r jsonb; begin
  perform public.dat_truong_ban_ghi(pg_temp.v('a'), jsonb_build_object(pg_temp.f('Người giới thiệu'), null, pg_temp.f('Loại lead'), 'Công trình'));
  select truong into r from public.ban_ghi where id = pg_temp.v('a');
  assert not r ? pg_temp.f('Người giới thiệu') and r ->> pg_temp.f('Loại lead') = 'Công trình' and r ? pg_temp.f('Ngày hẹn'), 'gộp + xoá, được ' || r::text;
  begin perform public.dat_truong_ban_ghi(pg_temp.v('a'), jsonb_build_object(pg_temp.f('Loại lead'), '')); raise exception 'LỖI: xoá được bắt buộc';
    exception when raise_exception then assert sqlerrm like '%bắt buộc%', sqlerrm; end;
  begin perform public.dat_truong_ban_ghi(pg_temp.v('a'), jsonb_build_object(pg_temp.f('Ngân sách dự kiến'), '1000')); raise exception 'LỖI: chuỗi vào ô tiền';
    exception when raise_exception then null; end;
end $$;
reset role;

-- ── Người HST khác không sửa được trường của thẻ ──
select pg_temp.la('00000000-0000-0000-0000-000000075003');
do $$ begin
  begin perform public.dat_truong_ban_ghi(pg_temp.v('a'), '{}'); raise exception 'LỖI: người ngoài sửa được';
    exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.module_truong where module_id = pg_temp.v('crm')), 'người ngoài không đọc được trường của HST khác';
end $$;
reset role;
rollback;
