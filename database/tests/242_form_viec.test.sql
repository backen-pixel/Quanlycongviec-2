-- Kiểm 242: form trên việc (lưu cấu hình hợp lệ / từ chối sai; chép form khi sinh việc; lưu câu trả lời đúng kiểu, bỏ khoá lạ, trường tệp chỉ giữ
--   tệp của thẻ; chặn xong khi thiếu trường bắt buộc, cho xong khi đủ; xoá tệp gỡ id khỏi câu trả lời), checklist theo mục (uu_tien, tep),
--   ds_viec_ban_ghi / viec_chan / viec_cua_toi trả form.
--   QUYỀN: anon không gọi được; hàm nội bộ đóng; người ngoài thẻ không lưu được câu trả lời; nhân viên không sửa form mẫu. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1 phụ trách thẻ · NV4 người ngoài thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002420' || x)::uuid, 'u242' || x || '@t.local' from unnest(array['01','02','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000242a01', 'h-242', 'H242');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000242c01', '30000000-0000-0000-0000-000000242a01', 'ct242', 'Công ty 242');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000242c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000242a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002420' || x)::uuid, '30000000-0000-0000-0000-000000242a01', ('00000000-0000-0000-0000-0000002420' || x)::uuid, 'NV 242-' || x, '2024-01-01'
from unnest(array['01','02','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000242001', '10000000-0000-0000-0000-000000242c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000242002', '10000000-0000-0000-0000-000000242c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000242005', '10000000-0000-0000-0000-000000242c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000242a01', '20000000-0000-0000-0000-000000242001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
create function pg_temp.viec(the text, k text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v(the))) x where (x ->> 'id')::uuid = pg_temp.v(k) $$;
grant execute on function pg_temp.viec(text, text) to authenticated;
-- cấu hình form mẫu dùng trong test
create function pg_temp.form() returns jsonb language sql as $$ select '{"tieu_de": "Phiếu khảo sát", "truong": [
  {"id": "dia_chi", "kieu": "chu", "nhan": "Địa chỉ", "bat_buoc": true, "nhom": "A", "goi_y": "  Số nhà, đường  "},
  {"id": "loai", "kieu": "mot_lua_chon", "nhan": "Loại công trình", "bat_buoc": true,
   "lua_chon": [{"id": "nha_pho", "nhan": "Nhà phố"}, {"id": "khac", "nhan": "Khác", "khac": true}]},
  {"id": "anh", "kieu": "tep", "nhan": "Ảnh hiện trạng", "bat_buoc": true},
  {"id": "so_nguoi", "kieu": "so", "nhan": "Số người", "lua_chon": [{"id": "x", "nhan": "bỏ"}]},
  {"id": "ngay_ks", "kieu": "ngay", "nhan": "Ngày khảo sát"}]}'::jsonb $$;
grant execute on function pg_temp.form() to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000242c01'), ('qt', '20000000-0000-0000-0000-000000242001'),
  ('nv1', '20000000-0000-0000-0000-000000242002'), ('nv4', '20000000-0000-0000-0000-000000242005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000242a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

do $$ begin
  assert not has_function_privilege('anon', 'public.luu_viec_ban_ghi(uuid, uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.luu_viec_mau(uuid, uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.ds_viec_ban_ghi(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.viec_chan(uuid, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.viec_cua_toi(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.xoa_tep_ban_ghi(uuid)', 'execute'), 'anon không gọi được';
  assert has_function_privilege('authenticated', 'public.luu_viec_ban_ghi(uuid, uuid, jsonb)', 'execute')
     and has_function_privilege('authenticated', 'public.xoa_tep_ban_ghi(uuid)', 'execute'), 'authenticated vẫn gọi được hàm cũ';
  assert not has_function_privilege('authenticated', 'public.kiem_form(jsonb)', 'execute')
     and not has_function_privilege('authenticated', 'public.kiem_form_du_lieu(jsonb, jsonb, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.kiem_form(jsonb)', 'execute'), 'hàm nội bộ không mở';
  assert has_column_privilege('authenticated', 'public.module_viec_mau', 'form', 'select')
     and not has_column_privilege('anon', 'public.ban_ghi_viec', 'form_du_lieu', 'select'), 'cột mới: authenticated đọc được, anon không';
  -- kiem_form: chuẩn hoá
  assert public.kiem_form(null) is null and public.kiem_form('{"truong": []}') is null, 'không trường = không form';
  assert public.kiem_form(pg_temp.form()) ->> 'nut' = 'Phiếu khảo sát', 'nút mặc định = tên form';
  assert public.kiem_form(pg_temp.form()) -> 'truong' -> 0 = '{"id": "dia_chi", "kieu": "chu", "nhan": "Địa chỉ", "nhom": "A", "goi_y": "Số nhà, đường", "bat_buoc": true}',
    public.kiem_form(pg_temp.form()) -> 'truong' -> 0;
  assert public.kiem_form(pg_temp.form()) -> 'truong' -> 3 = '{"id": "so_nguoi", "kieu": "so", "nhan": "Số người", "bat_buoc": false}', 'bỏ lựa chọn ở trường số';
  assert public.kiem_form(pg_temp.form()) -> 'truong' -> 1 -> 'lua_chon' = '[{"id": "nha_pho", "nhan": "Nhà phố"}, {"id": "khac", "nhan": "Khác", "khac": true}]', 'lựa chọn';
end $$;

-- ── QT: mẫu có form; từ chối cấu hình sai ──
select pg_temp.la('00000000-0000-0000-0000-000000242001');
do $$ declare f jsonb; begin
  insert into t values ('bo', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead 242", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('m1', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Khảo sát', 'form', pg_temp.form() || '{"nut": "Điền phiếu"}')));
  assert (select form ->> 'nut' = 'Điền phiếu' and jsonb_array_length(form -> 'truong') = 5 from public.module_viec_mau where id = pg_temp.v('m1')), 'mẫu lưu form';
  -- sửa mẫu không gửi form → giữ form
  perform public.luu_viec_mau(pg_temp.v('crm'), pg_temp.v('m1'), jsonb_build_object('ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Khảo sát nhà'));
  assert (select form is not null from public.module_viec_mau where id = pg_temp.v('m1')), 'không gửi form thì giữ';
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x',
      'form', '{"truong": [{"id": "a", "kieu": "bang", "nhan": "A"}]}'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Kiểu của trường "A" không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x',
      'form', '{"truong": [{"id": "a", "kieu": "chu", "nhan": "A"}, {"id": "a", "kieu": "so", "nhan": "B"}]}'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Mã trường form "a" bị trùng', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x',
      'form', '{"truong": [{"id": "Mã Sai", "kieu": "chu", "nhan": "A"}]}'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm like 'Mã trường "A" chỉ gồm%', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x',
      'form', '{"truong": [{"id": "a", "kieu": "mot_lua_chon", "nhan": "A"}]}'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Trường "A" cần 1–50 lựa chọn', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x',
      'form', '{"truong": [{"id": "a", "kieu": "chu", "nhan": " "}]}'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm like 'Nhập nhãn cho mọi trường form%', sqlerrm; end;
  f := jsonb_build_object('truong', (select jsonb_agg(jsonb_build_object('id', 't' || i, 'kieu', 'chu', 'nhan', 'T' || i)) from generate_series(1, 61) i));
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x', 'form', f));
    raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Form tối đa 60 trường', sqlerrm; end;

  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 242', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t select 'vm', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('m1');
  assert pg_temp.viec('c', 'vm') -> 'form' ->> 'nut' = 'Điền phiếu' and pg_temp.viec('c', 'vm') -> 'form_du_lieu' = '{}', 'việc sinh từ mẫu chép form';
  insert into t values ('vt', public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Việc tay', 'chan_chuyen', true, 'nguoi_lam_id', pg_temp.v('nv1'))));
end $$;
reset role;
with x as (insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, tao_boi, nhom, viec_id)
  values (pg_temp.v('c'), pg_temp.v('c') || '/x/a.png', 'a.png', 'image/png', 1, pg_temp.v('nv1'), 'hinh_anh', pg_temp.v('vm')) returning id)
insert into t select 'tep1', id from x;
with x as (insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, tao_boi, nhom, viec_id)
  values (pg_temp.v('c'), pg_temp.v('c') || '/x/b.png', 'b.png', 'image/png', 1, pg_temp.v('nv1'), 'hinh_anh', pg_temp.v('vt')) returning id)
insert into t select 'tep2', id from x;

-- ── NV1 (phụ trách): điền form ──
select pg_temp.la('00000000-0000-0000-0000-000000242002');
do $$ begin
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"xong": true}'); raise exception 'LỖI: xong khi form trống';
    exception when raise_exception then
      assert sqlerrm = 'Việc "Khảo sát nhà" chưa điền đủ "Phiếu khảo sát": còn trống "Địa chỉ", "Loại công trình", "Ảnh hiện trạng"', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"form_du_lieu": {"so_nguoi": "bốn"}}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Câu trả lời "Số người" không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"form_du_lieu": {"ngay_ks": "26/11/2026"}}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Câu trả lời "Ngày khảo sát" không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"form_du_lieu": {"a": 1}}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Việc này không có form', sqlerrm; end;
  -- nháp: chọn "Khác" chưa ghi, ảnh trỏ cả tệp lạ → chỉ giữ tệp của thẻ; khoá lạ bị bỏ
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), jsonb_build_object('form_du_lieu', jsonb_build_object(
    'dia_chi', '  ', 'loai', '{"chon": null}'::jsonb, 'so_nguoi', 4, 'la', 'x',
    'anh', jsonb_build_array(pg_temp.v('tep1'), gen_random_uuid(), 'khong-phai-uuid'))));
  assert pg_temp.viec('c', 'vm') -> 'form_du_lieu' = jsonb_build_object('dia_chi', '  ', 'loai', '{"chon": null}'::jsonb, 'so_nguoi', 4,
    'anh', jsonb_build_array(pg_temp.v('tep1'))), pg_temp.viec('c', 'vm') -> 'form_du_lieu';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"xong": true}'); raise exception 'LỖI: xong khi thiếu';
    exception when raise_exception then assert sqlerrm like '%còn trống "Địa chỉ", "Loại công trình"', sqlerrm; end;
  -- đủ: chọn "Khác" + ghi chữ
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), jsonb_build_object('form_du_lieu', jsonb_build_object(
    'dia_chi', '12 Lê Lợi', 'loai', '{"chon": "khac", "khac": "Nhà xưởng"}'::jsonb, 'anh', jsonb_build_array(pg_temp.v('tep1')), 'ngay_ks', '2026-11-26'), 'xong', true));
  assert (pg_temp.viec('c', 'vm') ->> 'xong')::boolean, 'đủ trường bắt buộc thì xong được';
  -- checklist theo mục: ưu tiên + tệp (chỉ giữ tệp của thẻ; thường = mặc định không lưu)
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), jsonb_build_object('checklist', jsonb_build_array(
    jsonb_build_object('ten', 'Đo tường', 'xong', false, 'uu_tien', 'cao', 'tep', jsonb_build_array(pg_temp.v('tep2'), gen_random_uuid())),
    jsonb_build_object('ten', 'Chụp ảnh', 'xong', true, 'uu_tien', 'thuong', 'tep', '[]'::jsonb))));
  assert pg_temp.viec('c', 'vt') -> 'checklist' = jsonb_build_array(jsonb_build_object('ten', 'Đo tường', 'xong', false, 'uu_tien', 'cao', 'tep', jsonb_build_array(pg_temp.v('tep2'))),
    '{"ten": "Chụp ảnh", "xong": true}'::jsonb), pg_temp.viec('c', 'vt') -> 'checklist';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"checklist": [{"ten": "a", "xong": false, "uu_tien": "gap"}]}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Mục checklist không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"checklist": [{"ten": "a", "xong": false, "tep": "x"}]}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Mục checklist không hợp lệ', sqlerrm; end;
  -- viec_chan / viec_cua_toi trả form
  assert (select bool_and(x ? 'form' and x ? 'form_du_lieu') from jsonb_array_elements(public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2'))) x)
     and jsonb_array_length(public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2'))) = 1, 'viec_chan trả form';
  assert (select bool_and(x ? 'form' and x ? 'form_du_lieu') from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x) is true, 'viec_cua_toi trả form';
  -- xoá tệp → gỡ id khỏi câu trả lời và mục checklist
  perform public.xoa_tep_ban_ghi(pg_temp.v('tep1'));
  perform public.xoa_tep_ban_ghi(pg_temp.v('tep2'));
  assert pg_temp.viec('c', 'vm') -> 'form_du_lieu' -> 'anh' = '[]' and pg_temp.viec('c', 'vm') -> 'form_du_lieu' ->> 'dia_chi' = '12 Lê Lợi', 'xoá tệp gỡ khỏi form';
  assert pg_temp.viec('c', 'vt') -> 'checklist' -> 0 = '{"ten": "Đo tường", "xong": false, "uu_tien": "cao"}', 'xoá tệp gỡ khỏi mục checklist';
end $$;

-- ── QUYỀN: NV4 không dính thẻ, không quản trị ──
select pg_temp.la('00000000-0000-0000-0000-000000242005');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem'), 'tiền đề: NV4 không xem được thẻ';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"form_du_lieu": {"dia_chi": "Sửa lén"}}'); raise exception 'LỖI: NV4 lưu câu trả lời';
    exception when insufficient_privilege then null; end;
  begin perform public.ds_viec_ban_ghi(pg_temp.v('c')); raise exception 'LỖI: NV4 đọc form';
    exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), pg_temp.v('m1'), jsonb_build_object('ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x', 'form', null));
    raise exception 'LỖI: NV4 sửa form mẫu';
    exception when insufficient_privilege or raise_exception then assert sqlerrm <> 'LỖI: NV4 sửa form mẫu', sqlerrm; end;
end $$;
reset role;
do $$ begin
  assert (select form_du_lieu ->> 'dia_chi' = '12 Lê Lợi' from public.ban_ghi_viec where id = pg_temp.v('vm')), 'câu trả lời không bị NV4 đổi';
  assert (select form is not null from public.module_viec_mau where id = pg_temp.v('m1')), 'form mẫu không bị NV4 đổi';
end $$;

rollback;
