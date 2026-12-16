-- Kiểm 241: cờ giai đoạn (backfill / mặc định HST mới; bat_han chặn khi chưa có hạn, cho qua khi có; cho_tra_ve chặn trả về từ giai đoạn tắt cờ;
--   luu_buoc_pipeline nhận cờ, sao_chep_pipeline chép cờ; bao_cao_module tổng doanh thu), loại tệp minh chứng (mẫu → việc, chặn xong khi chưa có
--   tệp đúng loại, cho xong khi có), hạn chót thẻ có giờ (lưu / xoá qua sua_ban_ghi, không lưu khi không có hạn, ds_ban_ghi trả).
--   QUYỀN: anon không gọi được; hàm nội bộ đóng; người ngoài thẻ không sửa hạn / việc; nhân viên không sửa / chép pipeline. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1 phụ trách thẻ · NV4 người ngoài thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002410' || x)::uuid, 'u241' || x || '@t.local' from unnest(array['01','02','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000241a01', 'h-241', 'H241');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000241c01', '30000000-0000-0000-0000-000000241a01', 'ct241', 'Công ty 241');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000241c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000241a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002410' || x)::uuid, '30000000-0000-0000-0000-000000241a01', ('00000000-0000-0000-0000-0000002410' || x)::uuid, 'NV 241-' || x, '2024-01-01'
from unnest(array['01','02','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000241001', '10000000-0000-0000-0000-000000241c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000241002', '10000000-0000-0000-0000-000000241c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000241005', '10000000-0000-0000-0000-000000241c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000241a01', '20000000-0000-0000-0000-000000241001');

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
insert into t values ('ct', '10000000-0000-0000-0000-000000241c01'), ('qt', '20000000-0000-0000-0000-000000241001'),
  ('nv1', '20000000-0000-0000-0000-000000241002'), ('nv4', '20000000-0000-0000-0000-000000241005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000241a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;

do $$ begin
  assert not has_function_privilege('anon', 'public.chuyen_buoc(uuid, uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.sua_ban_ghi(uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.luu_viec_ban_ghi(uuid, uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.luu_viec_mau(uuid, uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.luu_pipeline(uuid, text, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.sao_chep_pipeline(uuid, uuid, uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.bao_cao_module(uuid, uuid, date, date)', 'execute'), 'anon không gọi được';
  assert not has_function_privilege('authenticated', 'public.chuan_loai_tep(jsonb)', 'execute')
     and not has_function_privilege('authenticated', 'public.tep_dung_loai(text, text[])', 'execute')
     and not has_function_privilege('anon', 'public.tep_dung_loai(text, text[])', 'execute'), 'hàm nội bộ không mở';
  assert has_column_privilege('authenticated', 'public.module_buoc', 'doanh_thu', 'select')
     and has_column_privilege('authenticated', 'public.module_viec_mau', 'loai_tep', 'select')
     and not has_column_privilege('anon', 'public.module_buoc', 'bat_han', 'select'), 'cột mới: authenticated đọc được, anon không';
  -- đuôi tệp
  assert public.tep_dung_loai('Ban ve.DWG', '{ban_ve}') and public.tep_dung_loai('hd.pdf', '{ban_ve}') and public.tep_dung_loai('a.heic', '{video,anh}')
     and not public.tep_dung_loai('a.png', '{pdf}') and not public.tep_dung_loai('khong_duoi', '{anh}') and not public.tep_dung_loai('a.xlsx', '{}'), 'tep_dung_loai';
  -- backfill trên dữ liệu đang có
  assert not exists (select 1 from public.module_buoc where nhom in ('deal', 'khach') and not cho_tra_ve), 'backfill cho_tra_ve';
  assert not exists (select 1 from public.module_buoc where cho_tra_ve and (nhom is null or nhom = 'lead')), 'backfill cho_tra_ve chỉ deal / khách';
  assert not exists (select 1 from public.module_buoc where nhom = 'khach' and loai = 'thang' and ma_chuan = 'hoan_thanh' and doanh_thu is distinct from 'hoan_thanh')
     and not exists (select 1 from public.module_buoc where nhom = 'deal' and loai = 'thuong' and doanh_thu is distinct from 'du_kien')
     and not exists (select 1 from public.module_buoc where nhom in ('deal', 'khach') and loai = 'thang' and ma_chuan <> 'hoan_thanh' and doanh_thu is distinct from 'da_ky')
     and not exists (select 1 from public.module_buoc where (loai = 'huy' or nhom = 'lead' or nhom is null) and doanh_thu is not null), 'backfill doanh_thu';
  -- HST mới (chep_module_mau): cờ mặc định như backfill
  assert (select cho_tra_ve and doanh_thu = 'du_kien' and not bat_han and not tao_lich_hen from public.module_buoc where id = pg_temp.v('b_5')), 'mẫu: Deal thường';
  assert (select cho_tra_ve and doanh_thu = 'da_ky' from public.module_buoc where id = pg_temp.v('b_6')), 'mẫu: Deal chốt';
  assert (select cho_tra_ve and doanh_thu = 'da_ky' from public.module_buoc where id = pg_temp.v('b_8')), 'mẫu: Khách';
  assert (select not cho_tra_ve and doanh_thu is null from public.module_buoc where id = pg_temp.v('b_2')), 'mẫu: Lead';
end $$;

-- ── Cài cờ (QT): b_2 bắt hạn + tự mở lịch hẹn; b_5 doanh thu đổi; mẫu việc bắt loại tệp ──
select pg_temp.la('00000000-0000-0000-0000-000000241001');
do $$ begin
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"2": {"bat_han": true, "tao_lich_hen": true}}'));
  assert (select bat_han and tao_lich_hen from public.module_buoc where id = pg_temp.v('b_2')), 'luu_pipeline lưu cờ';
  assert (select cho_tra_ve and doanh_thu = 'du_kien' from public.module_buoc where id = pg_temp.v('b_5')), 'không gửi cờ → giữ giá trị đang lưu';
  begin perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"5": {"doanh_thu": "lai"}}')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Loại doanh thu không hợp lệ', sqlerrm; end;
  begin perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"5": {"bat_han": "co"}}')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Cờ giai đoạn không hợp lệ', sqlerrm; end;

  insert into t values ('bo', public.luu_viec_bo(pg_temp.v('crm'), null, '{"ten": "Lead 241", "loai": "lead", "mac_dinh": true}'));
  insert into t values ('m1', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'),
    'tieu_de', 'Gửi bản vẽ', 'loai_tep', '["ban_ve", "anh", "anh"]'::jsonb)));
  assert (select loai_tep = '{anh,ban_ve}' from public.module_viec_mau where id = pg_temp.v('m1')), 'mẫu lưu loai_tep (bỏ trùng)';
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('bo_id', pg_temp.v('bo'), 'ma_chuan', pg_temp.ma('b_1'),
      'tieu_de', 'x', 'loai_tep', '["zip"]'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Loại tệp minh chứng không hợp lệ (Ảnh, PDF, Excel, Bản vẽ, Video)', sqlerrm; end;
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 241', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t select 'vm', id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c') and mau_id = pg_temp.v('m1');
  assert pg_temp.viec('c', 'vm') -> 'loai_tep' = '["anh", "ban_ve"]', 'việc sinh từ mẫu chép loai_tep';
end $$;

-- ── Hạn chót có giờ + bat_han (NV1 phụ trách) ──
select pg_temp.la('00000000-0000-0000-0000-000000241002');
do $$ begin
  assert pg_temp.han('c') = '- -', 'tiền đề: thẻ chưa có hạn';
  begin perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_2')); raise exception 'LỖI: vào giai đoạn bắt hạn khi chưa có hạn';
    exception when raise_exception then assert sqlerrm = 'Giai đoạn "Tư vấn – khảo sát" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', sqlerrm; end;
  -- giờ không có ngày → không lưu
  perform public.sua_ban_ghi(pg_temp.v('c'), '{"han_gio": "09:00"}');
  assert pg_temp.han('c') = '- -', 'không có hạn chót thì không lưu giờ';
  perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('han_chot', current_date + 3, 'han_gio', '17:30'));
  assert pg_temp.han('c') = (current_date + 3)::text || ' 17:30', 'lưu hạn có giờ';
  assert (select x ->> 'han_gio' from jsonb_array_elements(public.ds_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'))) x where (x ->> 'id')::uuid = pg_temp.v('c')) = '17:30', 'ds_ban_ghi trả giờ';
  assert (public.chi_tiet_ban_ghi(pg_temp.v('c')) ->> 'han_gio') = '17:30:00', 'chi tiết trả giờ';
  perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('han_chot', current_date + 4, 'ly_do', 'Khách hẹn lại', 'ben_tre', 'khach'));   -- 405
  assert pg_temp.han('c') = (current_date + 4)::text || ' 17:30', 'đổi ngày không gửi giờ → giữ giờ';
  perform public.sua_ban_ghi(pg_temp.v('c'), '{"han_gio": null}');
  assert pg_temp.han('c') = (current_date + 4)::text || ' -', 'xoá giờ = cả ngày';
  perform public.sua_ban_ghi(pg_temp.v('c'), '{"han_gio": "08:15"}');
  perform public.sua_ban_ghi(pg_temp.v('c'), '{"han_chot": null, "ly_do": "Khách tạm dừng", "ben_tre": "khach"}');   -- 405
  assert pg_temp.han('c') = '- -', 'bỏ hạn chót thì bỏ cả giờ';
  -- có hạn → vào được giai đoạn bắt hạn
  perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('han_chot', current_date + 3, 'han_gio', '10:00'));
  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_2'));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c')) = pg_temp.v('b_2'), 'có hạn thì vào giai đoạn bắt hạn';
end $$;

-- ── Loại tệp minh chứng: chặn xong khi chưa có tệp đúng loại, cho xong khi có ──
do $$ begin
  insert into t values ('vt', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Nộp hợp đồng", "loai_tep": ["pdf", "excel"]}'));
  assert pg_temp.viec('c', 'vt') -> 'loai_tep' = '["excel", "pdf"]', 'việc tay lưu loai_tep';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"loai_tep": "pdf"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Loại tệp minh chứng không hợp lệ (Ảnh, PDF, Excel, Bản vẽ, Video)', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"xong": true, "ket_qua": "Đã gửi qua Zalo"}');
    raise exception 'LỖI: xong khi chưa có tệp';
    exception when raise_exception then
      assert sqlerrm = 'Việc "Nộp hợp đồng" cần tệp minh chứng loại: Excel, PDF — tải tệp đúng loại rồi mới đánh dấu xong', sqlerrm; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Tạo xong luôn", "loai_tep": ["anh"], "xong": true}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm like 'Việc "Tạo xong luôn" cần tệp minh chứng loại: Ảnh%', sqlerrm; end;
end $$;
reset role;
insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, tao_boi, nhom, viec_id)
values (pg_temp.v('c'), pg_temp.v('c') || '/x/anh.png', 'anh.png', 'image/png', 1, pg_temp.v('nv1'), 'hinh_anh', pg_temp.v('vt'));
select pg_temp.la('00000000-0000-0000-0000-000000241002');
do $$ begin
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"xong": true}'); raise exception 'LỖI: tệp sai loại vẫn xong';
    exception when raise_exception then assert sqlerrm like 'Việc "Nộp hợp đồng" cần tệp minh chứng loại:%', sqlerrm; end;
end $$;
reset role;
insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, tao_boi, nhom, viec_id)
values (pg_temp.v('c'), pg_temp.v('c') || '/x/hd.PDF', 'Hop dong.PDF', 'application/pdf', 1, pg_temp.v('nv1'), 'hop_dong', pg_temp.v('vt'));
select pg_temp.la('00000000-0000-0000-0000-000000241002');
do $$ begin
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"xong": true}');
  assert (pg_temp.viec('c', 'vt') ->> 'xong')::boolean, 'có tệp đúng loại thì xong được';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"tieu_de": "Nộp hợp đồng (đã ký)"}');   -- sửa việc đã xong không kiểm lại
end $$;

-- ── cho_tra_ve (QT có quyền chốt): sang Deal rồi trả về Lead; tắt cờ thì bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000241001');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_3'));   -- cờ chuyển Deal → tự sang b_5
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c')) = pg_temp.v('b_5'), 'tiền đề: thẻ ở Deal';
  perform public.sua_ban_ghi(pg_temp.v('c'), '{"gia_tri": 5000000}');
  assert (public.bao_cao_module(pg_temp.v('ct'), pg_temp.v('crm'), current_date - 1, current_date) -> 'tong' ->> 'dt_du_kien')::numeric = 5000000,
    'báo cáo: doanh thu dự kiến';
  assert (public.bao_cao_module(pg_temp.v('ct'), pg_temp.v('crm'), current_date - 1, current_date) -> 'tong') ?& array['dt_da_ky', 'dt_hoan_thanh'], 'báo cáo: đủ 3 tổng';
  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_2'), 'Khách chưa chốt phương án');
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c')) = pg_temp.v('b_2'), 'giai đoạn bật cờ: trả về Lead được';
  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_3'));
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"5": {"cho_tra_ve": false, "doanh_thu": null}}'));
  assert (select not cho_tra_ve and doanh_thu is null from public.module_buoc where id = pg_temp.v('b_5')), 'tắt cờ';
  begin perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_2'), 'Trả lại'); raise exception 'LỖI: trả về từ giai đoạn tắt cờ';
    exception when raise_exception then assert sqlerrm = 'Giai đoạn "Thiết kế – báo giá" không cho trả thẻ về Lead', sqlerrm; end;
  perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_7'), 'Khách thôi');   -- sang huỷ cùng pipeline vẫn được
end $$;

-- ── sao_chep_pipeline chép cờ ──
do $$ begin
  insert into t values ('pl_ct', public.sao_chep_pipeline(pg_temp.v('pl'), pg_temp.v('ct'), null, 'Pipeline CT 241'));
  assert (select bat_han and tao_lich_hen from public.module_buoc where pipeline_id = pg_temp.v('pl_ct') and ma_chuan = pg_temp.ma('b_2')), 'chép bat_han / tao_lich_hen';
  assert (select not cho_tra_ve and doanh_thu is null from public.module_buoc where pipeline_id = pg_temp.v('pl_ct') and ma_chuan = pg_temp.ma('b_5')), 'chép cờ đã tắt';
  assert (select doanh_thu = 'da_ky' from public.module_buoc where pipeline_id = pg_temp.v('pl_ct') and ma_chuan = pg_temp.ma('b_6')), 'chép doanh_thu';
  perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"5": {"cho_tra_ve": true, "doanh_thu": "du_kien"}}'));
  perform public.sao_chep_pipeline(pg_temp.v('pl'), pg_temp.v('ct'), null, null);   -- chép đè lên pipeline đã có: cập nhật cờ
  assert (select cho_tra_ve and doanh_thu = 'du_kien' from public.module_buoc where pipeline_id = pg_temp.v('pl_ct') and ma_chuan = pg_temp.ma('b_5')), 'chép đè cập nhật cờ';
end $$;

-- ── QUYỀN: NV4 không dính thẻ, không quản trị ──
select pg_temp.la('00000000-0000-0000-0000-000000241005');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem'), 'tiền đề: NV4 không xem được thẻ';
  begin perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('han_chot', current_date, 'han_gio', '08:00')); raise exception 'LỖI: NV4 sửa hạn';
    exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"loai_tep": []}'); raise exception 'LỖI: NV4 sửa loại tệp';
    exception when insufficient_privilege then null; end;
  begin perform public.chuyen_buoc(pg_temp.v('c'), pg_temp.v('b_5')); raise exception 'LỖI: NV4 chuyển thẻ';
    exception when insufficient_privilege then null; end;
  begin perform public.luu_pipeline(pg_temp.v('pl'), null, pg_temp.ds_buoc('{"2": {"bat_han": false}}')); raise exception 'LỖI: NV4 sửa cờ';
    exception when insufficient_privilege or raise_exception then assert sqlerrm <> 'LỖI: NV4 sửa cờ', sqlerrm; end;
  begin perform public.sao_chep_pipeline(pg_temp.v('pl'), pg_temp.v('ct'), null, null); raise exception 'LỖI: NV4 chép pipeline';
    exception when insufficient_privilege or raise_exception then assert sqlerrm <> 'LỖI: NV4 chép pipeline', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), pg_temp.v('m1'), '{"loai_tep": []}'); raise exception 'LỖI: NV4 sửa mẫu';
    exception when insufficient_privilege or raise_exception then assert sqlerrm <> 'LỖI: NV4 sửa mẫu', sqlerrm; end;
end $$;
reset role;
do $$ begin
  assert (select bat_han from public.module_buoc where id = pg_temp.v('b_2')), 'cờ không bị NV4 đổi';
  assert pg_temp.han('c') = (current_date + 3)::text || ' 10:00', 'hạn không bị NV4 đổi';
end $$;

rollback;
