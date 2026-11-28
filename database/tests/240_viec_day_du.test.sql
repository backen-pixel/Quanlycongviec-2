-- Kiểm 240: minh chứng (chặn tích xong, tệp gắn việc, đánh giá), giờ hạn, giám sát (thông báo khi xong), người cùng làm
--   (tham gia, thông báo, Việc của tôi, nhắc hạn), viec_chan, xep_viec, checklist chi tiết, khôi phục checklist theo mẫu,
--   bộ tuần tự (chỉ việc đầu có hạn, xong việc trước mới mở việc sau), trường mới của mẫu / bộ.
--   QUYỀN: người ngoài thẻ không đọc / ghi / xếp / xem việc chặn; người không phải phụ trách / giám sát không đánh giá. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1 phụ trách thẻ · NV2 giám sát / người làm mẫu · NV3 người cùng làm · NV4 người ngoài thẻ · NV5 đã nghỉ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002400' || x)::uuid, 'u240' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000240a01', 'h-240', 'H240');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000240c01', '30000000-0000-0000-0000-000000240a01', 'ct240', 'Công ty 240');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000240c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000240a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002400' || x)::uuid, '30000000-0000-0000-0000-000000240a01', ('00000000-0000-0000-0000-0000002400' || x)::uuid, 'NV 240-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000240001', '10000000-0000-0000-0000-000000240c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000240002', '10000000-0000-0000-0000-000000240c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000240003', '10000000-0000-0000-0000-000000240c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000240004', '10000000-0000-0000-0000-000000240c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000240005', '10000000-0000-0000-0000-000000240c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000240006', '10000000-0000-0000-0000-000000240c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000240a01', '20000000-0000-0000-0000-000000240001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
create function pg_temp.viec(the text, k text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v(the))) x where (x ->> 'id')::uuid = pg_temp.v(k) $$;
grant execute on function pg_temp.viec(text, text) to authenticated;
create function pg_temp.tb(nv text, mau text) returns bigint language sql security definer as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;
grant execute on function pg_temp.tb(text, text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000240c01'), ('qt', '20000000-0000-0000-0000-000000240001'),
  ('nv1', '20000000-0000-0000-0000-000000240002'), ('nv2', '20000000-0000-0000-0000-000000240003'), ('nv3', '20000000-0000-0000-0000-000000240004'),
  ('nv4', '20000000-0000-0000-0000-000000240005'), ('nv5', '20000000-0000-0000-0000-000000240006');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000240a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
insert into t select 'huy', id from public.module_buoc where module_id = pg_temp.v('crm') and loai = 'huy' order by thu_tu limit 1;

do $$ begin
  assert not has_function_privilege('anon', 'public.viec_chan(uuid, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.xep_viec(uuid, uuid[])', 'execute')
     and not has_function_privilege('anon', 'public.them_tep_ban_ghi(uuid, text, text, text, text, uuid)', 'execute'), 'anon không gọi được';
  assert not has_function_privilege('authenticated', 'public.mo_luot_viec(uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.bao_giao_viec_nguoi()', 'execute'), 'hàm nội bộ không mở cho authenticated';
  assert has_function_privilege('authenticated', 'public.viec_chan(uuid, uuid)', 'execute')
     and has_function_privilege('authenticated', 'public.xep_viec(uuid, uuid[])', 'execute'), 'authenticated gọi được RPC mới';
  assert not has_table_privilege('authenticated', 'public.ban_ghi_viec_nguoi', 'insert') and not has_table_privilege('authenticated', 'public.ban_ghi_viec_nguoi', 'delete')
     and not has_table_privilege('anon', 'public.ban_ghi_viec_nguoi', 'select'), 'bảng người cùng làm: authenticated chỉ đọc, anon không';
  assert to_regprocedure('public.them_tep_ban_ghi(uuid, text, text, text, text)') is null, 'chữ ký cũ đã bỏ';
end $$;

-- ── Mẫu + bộ (QT) ──
select pg_temp.la('00000000-0000-0000-0000-000000240001');
do $$ begin
  insert into t values ('ba', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead thường", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('m1', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('ba'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Khảo sát', 'checklist', '["Đo phòng", "Chụp ảnh", "Ghi yêu cầu"]'::jsonb,'han_ngay', 2, 'han_gio', '17:30',
    'uu_tien', 'cao', 'can_minh_chung', true, 'nguoi_cung_lam', jsonb_build_array(pg_temp.v('nv3'), pg_temp.v('nv5')))));
  assert (select han_gio = '17:30' and uu_tien = 'cao' and can_minh_chung and nguoi_cung_lam = array[pg_temp.v('nv3'), pg_temp.v('nv5')]
          from public.module_viec_mau where id = pg_temp.v('m1')) is not null, 'mẫu lưu trường mới';
  assert (select uu_tien = 'cao' and can_minh_chung from public.module_viec_mau where id = pg_temp.v('m1')), 'mẫu: ưu tiên + minh chứng';
  begin   -- khối con tự huỷ: không để mẫu thử ảnh hưởng phần sau
    assert (select han_gio from public.module_viec_mau where id = public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('ba'),
      'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Không hạn', 'han_gio', '09:00'))) is null, 'mẫu không hạn thì không giờ';
    raise exception 'huy_khoi';
  exception when raise_exception then assert sqlerrm = 'huy_khoi', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('ba'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x', 'uu_tien', 'gap'));
    raise exception 'LỖI'; exception when raise_exception then assert sqlerrm = 'Ưu tiên không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('ba'), 'ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'x',
      'nguoi_cung_lam', jsonb_build_array(gen_random_uuid()))); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người cùng làm không thuộc hệ sinh thái này', sqlerrm; end;
  -- bộ tuần tự (gắn tay): 3 mẫu ở giai đoạn đầu, người làm cụ thể NV2, người cùng làm NV3
  insert into t values ('bt', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead tuần tự", "loai": "lead", "tuan_tu": true}'));
  assert (select tuan_tu from public.module_viec_bo where id = pg_temp.v('bt')), 'bộ lưu tuần tự';
  perform public.luu_viec_bo(pg_temp.v('crm'), pg_temp.v('bt'), '{"ten": "Lead tuần tự (đổi tên)", "mac_dinh": false}');
  assert (select tuan_tu from public.module_viec_bo where id = pg_temp.v('bt')), 'sửa không gửi cờ → giữ tuần tự';
  insert into t values ('t1', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bt'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Bước 1', 'han_ngay', 1, 'nguoi_lam_id', pg_temp.v('nv2'), 'nguoi_cung_lam', jsonb_build_array(pg_temp.v('nv3')))));
  insert into t values ('t2', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bt'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Bước 2', 'han_ngay', 2, 'han_gio', '09:00', 'nguoi_lam_id', pg_temp.v('nv2'), 'nguoi_cung_lam', jsonb_build_array(pg_temp.v('nv3')))));
  insert into t values ('t3', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bt'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Bước 3', 'han_ngay', 3, 'nguoi_lam_id', pg_temp.v('nv2'))));

  -- thẻ C (NV1 phụ trách) → sinh mẫu Khảo sát: chép giờ, ưu tiên, minh chứng; người cùng làm NV3 (NV5 đã nghỉ → bỏ)
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 240', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t select 'vm', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('m1');
  assert pg_temp.viec('c', 'vm') ->> 'han_gio' = '17:30' and pg_temp.viec('c', 'vm') ->> 'uu_tien' = 'cao'
     and (pg_temp.viec('c', 'vm') ->> 'can_minh_chung')::boolean and pg_temp.viec('c', 'vm') ->> 'han' is not null, 'việc sinh chép trường mẫu';
  assert (select array_agg(nhan_vien_id) from public.ban_ghi_viec_nguoi where viec_id = pg_temp.v('vm')) = array[pg_temp.v('nv3')], 'người cùng làm: bỏ người đã nghỉ';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c') and nhan_vien_id = pg_temp.v('nv3') and vai = 'tham_gia'), 'người cùng làm vào tham gia';
  assert pg_temp.tb('nv3', 'Bạn được thêm cùng làm việc: Khảo sát%') = 1, 'người cùng làm nhận thông báo';
end $$;

-- ── Minh chứng + giám sát + đánh giá ──
select pg_temp.la('00000000-0000-0000-0000-000000240002');   -- NV1 phụ trách
do $$ begin
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), jsonb_build_object('giam_sat_id', pg_temp.v('nv2')));
  assert pg_temp.viec('c', 'vm') ->> 'giam_sat' = 'NV 240-03', 'giám sát';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c') and nhan_vien_id = pg_temp.v('nv2') and vai = 'tham_gia'), 'giám sát vào tham gia';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), jsonb_build_object('giam_sat_id', pg_temp.v('nv5'))); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người giám sát không thuộc công ty này', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"xong": true}'); raise exception 'LỖI: xong khi chưa có minh chứng';
    exception when raise_exception then assert sqlerrm = 'Việc "Khảo sát" cần minh chứng: tải tệp hoặc ghi kết quả rồi mới đánh dấu xong', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"danh_gia": "du"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Việc chưa xong — chưa đánh giá được', sqlerrm; end;
  -- ghi kết quả cùng lúc tích xong → được; giám sát nhận thông báo
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"xong": true, "ket_qua": "Đã đo, phòng 4x5"}');
  assert (pg_temp.viec('c', 'vm') ->> 'xong')::boolean and pg_temp.viec('c', 'vm') ->> 'ket_qua' = 'Đã đo, phòng 4x5', 'xong có kết quả';
  assert pg_temp.tb('nv2', 'Việc đã xong: Khảo sát (NV 240-02)%đánh giá minh chứng.') = 1, 'giám sát được báo khi xong';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"danh_gia": "du"}');
  assert pg_temp.viec('c', 'vm') ->> 'danh_gia' = 'du', 'phụ trách đánh giá';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"danh_gia": "tot"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Đánh giá không hợp lệ', sqlerrm; end;
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"xong": false}');
  assert pg_temp.viec('c', 'vm') ->> 'danh_gia' is null, 'bỏ tích xoá đánh giá';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"ket_qua": null}');
end $$;

-- tệp gắn việc là minh chứng (ghi thẳng dòng — đường kho kiểm ở them_tep_ban_ghi 060)
reset role;
insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, tao_boi, nhom, viec_id)
values (pg_temp.v('c'), pg_temp.v('c') || '/x/anh.png', 'anh.png', 'image/png', 1, pg_temp.v('nv1'), 'hinh_anh', pg_temp.v('vm'));
select pg_temp.la('00000000-0000-0000-0000-000000240003');   -- NV2 giám sát
do $$ begin
  assert (pg_temp.viec('c', 'vm') ->> 'so_tep')::int = 1, 'đếm tệp của việc';
  assert (select x ->> 'viec' from jsonb_array_elements(public.ds_tep_ban_ghi(pg_temp.v('c'))) x where x ->> 'ten' = 'anh.png') = 'Khảo sát', 'tệp mang tên việc';
  begin perform public.them_tep_ban_ghi(pg_temp.v('c'), 'x', 'a', null, null, gen_random_uuid()); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Việc không thuộc thẻ này', sqlerrm; end;
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"xong": true}');   -- có tệp → xong được (giám sát tự tích: không tự báo)
  assert pg_temp.tb('nv2', 'Việc đã xong: Khảo sát%') = 1, 'giám sát tự tích không báo chính mình';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"danh_gia": "chua_du"}');
  assert pg_temp.viec('c', 'vm') ->> 'danh_gia' = 'chua_du', 'giám sát đánh giá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000240004');   -- NV3 cùng làm: không phải phụ trách / giám sát
do $$ begin
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"danh_gia": "du"}'); raise exception 'LỖI: người cùng làm đánh giá được';
    exception when insufficient_privilege then null; end;
  -- tự đặt mình làm giám sát cũng không tự chấm được việc mình cùng làm
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), jsonb_build_object('giam_sat_id', pg_temp.v('nv3')));
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"danh_gia": "du"}'); raise exception 'LỖI: giám sát tự chấm việc mình cùng làm';
    exception when insufficient_privilege then null; end;
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), jsonb_build_object('giam_sat_id', pg_temp.v('nv2')));
end $$;

-- ── Giờ hạn, checklist chi tiết, khôi phục checklist, người cùng làm, xếp việc, việc chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000240002');
do $$ begin
  insert into t values ('v2', public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Gọi khách', 'han', current_date, 'han_gio', '08:15')));
  assert pg_temp.viec('c', 'v2') ->> 'han_gio' = '08:15', 'giờ hạn';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"han": null}');
  assert pg_temp.viec('c', 'v2') ->> 'han_gio' is null, 'bỏ ngày → bỏ giờ';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"han_gio": "10:00"}');
  assert pg_temp.viec('c', 'v2') ->> 'han_gio' is null, 'không có ngày thì không nhận giờ';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), jsonb_build_object('han', current_date, 'han_gio', '10:00'));

  -- checklist có người làm + ghi chú; mục cũ {ten, xong} giữ nguyên dạng
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), jsonb_build_object('checklist', jsonb_build_array(
    jsonb_build_object('ten', 'Gọi lần 1', 'xong', true, 'nguoi_id', pg_temp.v('nv3'), 'ghi_chu', ' không nghe máy '),
    jsonb_build_object('ten', 'Gọi lần 2', 'xong', false, 'nguoi_id', null, 'ghi_chu', ''))));
  assert pg_temp.viec('c', 'v2') -> 'checklist' = jsonb_build_array(jsonb_build_object('ten', 'Gọi lần 1', 'xong', true, 'nguoi_id', pg_temp.v('nv3'), 'ghi_chu', 'không nghe máy'),
    '{"ten": "Gọi lần 2", "xong": false}'::jsonb), 'checklist chi tiết: ' || (pg_temp.viec('c', 'v2') -> 'checklist')::text;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), jsonb_build_object('checklist', jsonb_build_array(
      jsonb_build_object('ten', 'x', 'xong', false, 'nguoi_id', gen_random_uuid())))); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người làm mục checklist không thuộc hệ sinh thái này', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"checklist": [{"ten": "x", "xong": false, "ghi_chu": 5}]}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Mục checklist không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"khoi_phuc_checklist": true}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Việc này không sinh từ mẫu', sqlerrm; end;

  -- khôi phục: bỏ "Chụp ảnh", tích "Đo phòng" → khôi phục thêm lại "Chụp ảnh", "Đo phòng" giữ đã tích
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"checklist": [{"ten": "Đo phòng", "xong": true}, {"ten": "Ghi yêu cầu", "xong": false}]}');
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"khoi_phuc_checklist": true}');
  assert pg_temp.viec('c', 'vm') -> 'checklist' = '[{"ten": "Đo phòng", "xong": true}, {"ten": "Ghi yêu cầu", "xong": false}, {"ten": "Chụp ảnh", "xong": false}]',
    'khôi phục: ' || (pg_temp.viec('c', 'vm') -> 'checklist')::text;

  -- người cùng làm: thay danh sách; người làm chính không là người cùng làm; người ngoài công ty bị chặn
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), jsonb_build_object('nguoi_lam_id', pg_temp.v('nv1'), 'nguoi_cung', jsonb_build_array(pg_temp.v('nv3'), pg_temp.v('nv1'))));
  assert (pg_temp.viec('c', 'v2') -> 'nguoi_cung') = jsonb_build_array(jsonb_build_object('id', pg_temp.v('nv3'), 'ho_ten', 'NV 240-04')), 'cùng làm: ' || (pg_temp.viec('c', 'v2') -> 'nguoi_cung')::text;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), jsonb_build_object('nguoi_cung', jsonb_build_array(pg_temp.v('nv5')))); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người cùng làm không thuộc công ty này', sqlerrm; end;

  -- xếp việc
  perform public.xep_viec(pg_temp.v('c'), array[pg_temp.v('v2'), pg_temp.v('vm')]);
  assert (select array_agg((x ->> 'id')::uuid) from (select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v('c'))) x limit 2) s)
    = array[pg_temp.v('v2'), pg_temp.v('vm')], 'đã xếp đứng đầu theo thứ tự gửi';
  begin perform public.xep_viec(pg_temp.v('c'), array[gen_random_uuid()]); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Việc không thuộc thẻ này', sqlerrm; end;

  -- việc chặn: v2 chặn → viec_chan sang giai đoạn sau trả v2; sang cột huỷ / chính giai đoạn đang đứng trả rỗng; chuyen_buoc vẫn chặn
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"chan_chuyen": true, "can_minh_chung": true}');
  -- 241 thêm khoá loai_tep vào viec_chan: so phần 240 (bỏ loai_tep) để test chạy được cả trước và sau 241
  assert (select jsonb_agg(x - 'loai_tep' - 'form' - 'form_du_lieu' - array['ps_nguon', 'ps_khoi', 'ps_khoi_loi', 'ps_loai_id', 'ps_loai', 'phong_ban_id', 'phong_ban', 'bat_dau_luc']) from jsonb_array_elements(public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2'))) x) = jsonb_build_array(jsonb_build_object('id', pg_temp.v('v2'), 'tieu_de', 'Gọi khách',
    'can_minh_chung', true, 'co_minh_chung', false)), 'việc chặn: ' || public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2'))::text;
  assert public.viec_chan(pg_temp.v('c'), pg_temp.v('huy')) = '[]' and public.viec_chan(pg_temp.v('c'), pg_temp.v('b_1')) = '[]', 'huỷ / đứng yên không chặn';
  begin perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_2')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm like 'Chưa chuyển được sang %cần làm xong việc "Gọi khách"', sqlerrm; end;
end $$;

-- ── Việc của tôi + nhắc hạn cho người cùng làm ──
select pg_temp.la('00000000-0000-0000-0000-000000240004');   -- NV3
do $$ begin
  assert exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x
                 where (x ->> 'id')::uuid = pg_temp.v('v2') and (x ->> 'cung_lam')::boolean and x ->> 'han_gio' = '10:00'), 'người cùng làm thấy ở Việc của tôi';
  assert exists (select 1 from public.ban_ghi_viec_nguoi where viec_id = pg_temp.v('v2')), 'RLS: người cùng làm đọc được dòng của việc';
end $$;
reset role;
do $$ begin
  perform public.nhac_han_crm();
  assert exists (select 1 from public.nhac_da_gui g join public.ban_ghi_viec_nguoi n on n.id = g.doi_tuong_id
                 where n.viec_id = pg_temp.v('v2') and g.nhan_vien_id = pg_temp.v('nv3') and g.loai = 'viec_sap_han'), 'nhắc hạn người cùng làm';
  assert exists (select 1 from public.nhac_da_gui where doi_tuong_id = pg_temp.v('v2') and nhan_vien_id = pg_temp.v('nv1')), 'nhắc hạn người làm chính vẫn còn';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv3') and noi_dung like 'Việc đến hạn hôm nay lúc 10:00: Gọi khách%') = 1, 'lời nhắc có giờ';
end $$;

-- ── Bộ tuần tự ──
select pg_temp.la('00000000-0000-0000-0000-000000240002');   -- NV1 phụ trách gắn bộ tuần tự
do $$ declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  assert public.gan_bo_viec(pg_temp.v('c'), pg_temp.v('bt')) = 3, 'gắn bộ tuần tự sinh 3 việc';
  insert into t select 's' || right(tieu_de, 1), id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and tieu_de like 'Bước %';
  assert (select han = v_nay + 1 and not cho_luot from public.ban_ghi_viec where id = pg_temp.v('s1')), 'việc đầu có hạn';
  assert (select bool_and(han is null and cho_luot) from public.ban_ghi_viec where id in (pg_temp.v('s2'), pg_temp.v('s3'))), 'việc sau chờ lượt';
  assert pg_temp.tb('nv2', 'Bạn có việc mới: Bước 1%') = 1 and pg_temp.tb('nv2', 'Bạn có việc mới: Bước 2%') = 0, 'chỉ báo việc đầu';
  -- việc tuần tự sinh ra ở trạng thái chờ lượt rồi mới mở → người cùng làm nhận thông báo "việc mới" lúc mở, không nhận lúc thêm
  assert pg_temp.tb('nv3', 'Bạn có việc mới: Bước 1%') = 1 and pg_temp.tb('nv3', '%Bước 2%') = 0, 'người cùng làm: chỉ việc đầu';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('s1'), '{"xong": true}');
  assert (select han = v_nay + 2 and han_gio = '09:00' and not cho_luot from public.ban_ghi_viec where id = pg_temp.v('s2')), 'xong việc 1 → việc 2 tính hạn';
  assert (select cho_luot and han is null from public.ban_ghi_viec where id = pg_temp.v('s3')), 'việc 3 vẫn chờ';
  assert pg_temp.tb('nv2', 'Bạn có việc mới: Bước 2 (hạn ' || to_char(v_nay + 2, 'DD/MM/YYYY') || ' 09:00)%') = 1, 'báo người làm việc 2';
  assert pg_temp.tb('nv3', 'Bạn có việc mới: Bước 2%') = 1, 'báo người cùng làm việc 2';
  -- việc 3 tích xong trước lượt: không mở gì thêm; xong việc 2 → hết việc chờ
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('s3'), '{"xong": true}');
  assert (select not cho_luot from public.ban_ghi_viec where id = pg_temp.v('s3')), 'xong thì hết chờ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000240003');   -- NV2: việc chờ lượt không ở Việc của tôi
do $$ begin
  assert not exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x where x ->> 'tieu_de' = 'Bước 3'), 'việc đã xong không hiện';
  assert exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x where x ->> 'tieu_de' = 'Bước 2'), 'việc tới lượt hiện';
end $$;

-- ── QUYỀN: NV4 không dính thẻ ──
select pg_temp.la('00000000-0000-0000-0000-000000240005');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem'), 'tiền đề: NV4 không xem được thẻ';
  begin perform public.ds_viec_ban_ghi(pg_temp.v('c')); raise exception 'LỖI: NV4 đọc danh sách'; exception when insufficient_privilege then null; end;
  begin perform public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2')); raise exception 'LỖI: NV4 xem việc chặn'; exception when insufficient_privilege then null; end;
  begin perform public.xep_viec(pg_temp.v('c'), array[pg_temp.v('v2')]); raise exception 'LỖI: NV4 xếp việc'; exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), jsonb_build_object('nguoi_cung', jsonb_build_array(pg_temp.v('nv4'))));
    raise exception 'LỖI: NV4 tự thêm mình cùng làm'; exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"danh_gia": "du"}'); raise exception 'LỖI: NV4 đánh giá'; exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vm'), '{"khoi_phuc_checklist": true}'); raise exception 'LỖI: NV4 khôi phục checklist'; exception when insufficient_privilege then null; end;
  begin perform public.them_tep_ban_ghi(pg_temp.v('c'), 'x', 'a', null, null, pg_temp.v('v2')); raise exception 'LỖI: NV4 gắn tệp'; exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.ban_ghi_viec_nguoi), 'RLS: NV4 không thấy người cùng làm của thẻ khác';
  assert not exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x), 'NV4 không có việc';
  begin insert into public.ban_ghi_viec_nguoi (viec_id, nhan_vien_id) values (pg_temp.v('v2'), pg_temp.v('nv4')); raise exception 'LỖI: ghi thẳng bảng';
    exception when insufficient_privilege then null; end;
  begin perform public.mo_luot_viec(pg_temp.v('c')); raise exception 'LỖI: gọi hàm nội bộ'; exception when insufficient_privilege then null; end;
end $$;
-- NV1 (không phải quản trị HST) không sửa mẫu / bộ
select pg_temp.la('00000000-0000-0000-0000-000000240002');
do $$ begin
  begin perform public.luu_viec_bo(pg_temp.v('crm'), pg_temp.v('bt'), '{"ten": "x", "tuan_tu": false}'); raise exception 'LỖI: NV1 sửa bộ';
    exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select tuan_tu from public.module_viec_bo where id = pg_temp.v('bt')), 'bộ không bị NV1 đổi';
  assert (select count(*) from public.ban_ghi_viec_nguoi where viec_id = pg_temp.v('v2')) = 1, 'không thêm người lén';
  assert (select danh_gia from public.ban_ghi_viec where id = pg_temp.v('vm')) = 'chua_du', 'đánh giá không bị đổi';
  -- dựng lại việc 3 đang chờ lượt (việc 2 chưa xong) để thử tắt tuần tự
  update public.ban_ghi_viec set xong_luc = null, xong_boi = null, cho_luot = true, han = null where id = pg_temp.v('s3');
end $$;
-- QT tắt tuần tự → việc chờ lượt mở ngay
select pg_temp.la('00000000-0000-0000-0000-000000240001');
do $$ begin
  perform public.luu_viec_bo(pg_temp.v('crm'), pg_temp.v('bt'), '{"ten": "Lead tuần tự", "tuan_tu": false}');
  assert (select not cho_luot and han = (now() at time zone 'Asia/Ho_Chi_Minh')::date + 3 from public.ban_ghi_viec where id = pg_temp.v('s3')), 'tắt tuần tự mở việc chờ';
  assert pg_temp.tb('nv2', 'Bạn có việc mới: Bước 3%') = 1, 'báo người làm khi mở';
  perform public.luu_viec_bo(pg_temp.v('crm'), pg_temp.v('bt'), '{"ten": "Lead tuần tự", "tuan_tu": true}');
end $$;
-- xoá việc đang tới lượt → việc kế tiếp mở (không kẹt chờ)
reset role;
update public.ban_ghi_viec set cho_luot = true, han = null where id = pg_temp.v('s3');
select pg_temp.la('00000000-0000-0000-0000-000000240002');
do $$ begin
  perform public.xoa_viec_ban_ghi(pg_temp.v('s2'));
  assert (select not cho_luot and han is not null from public.ban_ghi_viec where id = pg_temp.v('s3')), 'xoá việc tới lượt → việc sau mở';
end $$;

rollback;
