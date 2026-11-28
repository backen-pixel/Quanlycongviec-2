-- Kiểm 245: phân công phát sinh = việc của thẻ có ps_nguon. Tạo từ khách / lỗi NV (có khối gây lỗi), loại + bộ phận + hạn mặc định của loại;
--   từ chối thiếu khối / thiếu khối lỗi / nguồn sai / loại module khác / loại ngừng dùng / bộ phận công ty khác; đổi nguồn về khách bỏ khối lỗi;
--   ds_viec_ban_ghi / viec_cua_toi / viec_chan trả cột mới kèm tên. Trạng thái Chờ → Đang làm → Xong → Chờ.
--   QUYỀN: người làm / cùng làm KHÔNG có quyền sửa thẻ vẫn đổi trạng thái việc mình (chỉ bat_dau / xong / ket_qua), không sửa được trường khác;
--   người ngoài thẻ bị chặn; anon không gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST · NV1 phụ trách thẻ · NV2 người làm (chính) · NV3 người cùng làm · NV4 người ngoài thẻ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002450' || x)::uuid, 'u245' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000245a01', 'h-245', 'H245');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000245c01', '30000000-0000-0000-0000-000000245a01', 'ct245', 'Công ty 245'),
  ('10000000-0000-0000-0000-000000245c02', '30000000-0000-0000-0000-000000245a01', 'ct245b', 'Công ty 245 B');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000245c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000245a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002450' || x)::uuid, '30000000-0000-0000-0000-000000245a01', ('00000000-0000-0000-0000-0000002450' || x)::uuid, 'NV 245-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
select ('20000000-0000-0000-0000-0000002450' || x)::uuid, '10000000-0000-0000-0000-000000245c01', case x when '01' then 'quan_tri' else 'nhan_vien' end, '2024-01-01', null
from unnest(array['01','02','03','04','05']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000245a01', '20000000-0000-0000-0000-000000245001');
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000245b01', '10000000-0000-0000-0000-000000245c01', 'Kỹ thuật'),
  ('40000000-0000-0000-0000-000000245b02', '10000000-0000-0000-0000-000000245c02', 'Kỹ thuật B');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.viec(the text, k text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v(the))) x where (x ->> 'id')::uuid = pg_temp.v(k) $$;
grant execute on function pg_temp.viec(text, text) to authenticated;
-- gọi luu_viec_ban_ghi, trả lỗi ('' = được) để so lời báo
create function pg_temp.loi(the text, k text, d jsonb) returns text language plpgsql as $$
begin perform public.luu_viec_ban_ghi(pg_temp.v(the), pg_temp.v(k), d); return '';
exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text, text, jsonb) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000245c01'), ('qt', '20000000-0000-0000-0000-000000245001'),
  ('nv1', '20000000-0000-0000-0000-000000245002'), ('nv2', '20000000-0000-0000-0000-000000245003'), ('nv3', '20000000-0000-0000-0000-000000245004'),
  ('nv4', '20000000-0000-0000-0000-000000245005'), ('pb', '40000000-0000-0000-0000-000000245b01'), ('pb_khac', '40000000-0000-0000-0000-000000245b02');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000245a01' and ma = 'crm';
insert into t select 'sx', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000245a01' and ma = 'san_xuat';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

do $$ begin
  assert not has_function_privilege('anon', 'public.luu_viec_ban_ghi(uuid, uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.ds_viec_ban_ghi(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.viec_cua_toi(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.viec_chan(uuid, uuid)', 'execute')
     and not has_function_privilege('anon', 'public.luu_module_phat_sinh_loai(uuid, jsonb)', 'execute'), 'anon không gọi được';
  assert has_function_privilege('authenticated', 'public.luu_viec_ban_ghi(uuid, uuid, jsonb)', 'execute')
     and has_function_privilege('authenticated', 'public.ds_viec_ban_ghi(uuid)', 'execute'), 'authenticated gọi được';
  assert not has_table_privilege('authenticated', 'public.ban_ghi_viec', 'update')
     and not has_table_privilege('anon', 'public.ban_ghi_viec', 'select'), 'bảng việc: chỉ qua hàm';
  assert pg_temp.v('sx') is not null, 'HST thử có module Sản xuất';
end $$;

-- ── Loại phát sinh có hạn mặc định (QT) ──
select pg_temp.la('00000000-0000-0000-0000-000000245001');
do $$ begin
  perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), '[{"ten": "Kính cường lực", "co_phi": true, "han_ngay": 3},
    {"ten": "Sửa lỗi lắp", "co_phi": false}, {"ten": "Ngừng", "dang_dung": false}]');
  insert into t select 'l_kinh', id from public.module_phat_sinh_loai where module_id = pg_temp.v('crm') and ten = 'Kính cường lực';
  insert into t select 'l_ngung', id from public.module_phat_sinh_loai where module_id = pg_temp.v('crm') and ten = 'Ngừng';
  assert (select han_ngay from public.module_phat_sinh_loai where id = pg_temp.v('l_kinh')) = 3, 'lưu hạn mặc định';
  assert (select han_ngay from public.module_phat_sinh_loai where module_id = pg_temp.v('crm') and ten = 'Sửa lỗi lắp') is null, 'không gửi hạn → null';
  begin perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), '[{"ten": "Quá dài", "han_ngay": 400}]'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Loại 1: hạn mặc định 0–365 ngày', sqlerrm; end;
  perform public.luu_module_phat_sinh_loai(pg_temp.v('sx'), '[{"ten": "Loại xưởng"}]');
  insert into t select 'l_sx', id from public.module_phat_sinh_loai where module_id = pg_temp.v('sx');

  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 245', 'phu_trach_id', pg_temp.v('nv1'))));
  -- phân công từ khách: khối CRM, loại, bộ phận, người làm NV2, cùng làm NV3, giám sát NV1, hạn có giờ
  insert into t values ('pk', public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Thay kính phòng tắm', 'mo_ta', 'Khách đổi ý',
    'ps_nguon', 'khach', 'ps_khoi', 'crm', 'ps_khoi_loi', 'san_xuat', 'ps_loai_id', pg_temp.v('l_kinh'), 'phong_ban_id', pg_temp.v('pb'),
    'nguoi_lam_id', pg_temp.v('nv2'), 'nguoi_cung', jsonb_build_array(pg_temp.v('nv3')), 'giam_sat_id', pg_temp.v('nv1'),
    'uu_tien', 'cao', 'han', current_date + 3, 'han_gio', '17:00')));
  assert pg_temp.viec('c', 'pk') ->> 'ps_nguon' = 'khach' and pg_temp.viec('c', 'pk') ->> 'ps_khoi' = 'crm'
     and pg_temp.viec('c', 'pk') -> 'ps_khoi_loi' = 'null' and pg_temp.viec('c', 'pk') ->> 'ps_loai' = 'Kính cường lực'
     and pg_temp.viec('c', 'pk') ->> 'phong_ban' = 'Kỹ thuật' and pg_temp.viec('c', 'pk') -> 'bat_dau_luc' = 'null'
     and pg_temp.viec('c', 'pk') ->> 'han_gio' = '17:00' and pg_temp.viec('c', 'pk') ->> 'nguoi_lam' = 'NV 245-03', 'từ khách (bỏ khối lỗi gửi kèm): ' || pg_temp.viec('c', 'pk')::text;
  assert (pg_temp.viec('c', 'pk') -> 'nguoi_cung') = jsonb_build_array(jsonb_build_object('id', pg_temp.v('nv3'), 'ho_ten', 'NV 245-04')), 'người thực hiện = cùng làm';
  -- phân công lỗi NV: khối Lắp đặt, gây lỗi ở Xưởng
  insert into t values ('pl', public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Lắp lại cánh tủ', 'ps_nguon', 'loi_nv',
    'ps_khoi', 'lap_dat', 'ps_khoi_loi', 'san_xuat', 'nguoi_lam_id', pg_temp.v('nv2'), 'chan_chuyen', true)));
  assert pg_temp.viec('c', 'pl') ->> 'ps_khoi_loi' = 'san_xuat' and pg_temp.viec('c', 'pl') ->> 'ps_khoi' = 'lap_dat', 'lỗi NV có khối lỗi';
  -- việc thường vẫn như cũ
  insert into t values ('vt', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Gọi khách"}'));
  assert pg_temp.viec('c', 'vt') -> 'ps_nguon' = 'null' and pg_temp.viec('c', 'vt') -> 'ps_khoi' = 'null', 'việc thường không có nguồn';

  -- từ chối
  assert pg_temp.loi('c', 'vt', '{"ps_nguon": "khach"}') = 'Chọn khối phân công', 'thiếu khối';
  assert pg_temp.loi('c', 'vt', '{"ps_nguon": "loi_nv", "ps_khoi": "crm"}') = 'Chọn khối gây lỗi', 'thiếu khối lỗi';
  assert pg_temp.loi('c', 'vt', '{"ps_nguon": "doi_tac", "ps_khoi": "crm"}') = 'Nguồn phát sinh không hợp lệ', 'nguồn sai';
  assert pg_temp.loi('c', 'vt', '{"ps_nguon": "khach", "ps_khoi": "kho"}') = 'Khối phân công không hợp lệ', 'khối sai';
  assert pg_temp.loi('c', 'vt', '{"ps_nguon": "loi_nv", "ps_khoi": "crm", "ps_khoi_loi": "kho"}') = 'Khối gây lỗi không hợp lệ', 'khối lỗi sai';
  assert pg_temp.loi('c', 'vt', jsonb_build_object('ps_nguon', 'khach', 'ps_khoi', 'crm', 'ps_loai_id', pg_temp.v('l_sx')))
     = 'Loại phát sinh không thuộc module này hoặc đã ngừng dùng', 'loại module khác';
  assert pg_temp.loi('c', 'vt', jsonb_build_object('ps_nguon', 'khach', 'ps_khoi', 'crm', 'ps_loai_id', pg_temp.v('l_ngung')))
     = 'Loại phát sinh không thuộc module này hoặc đã ngừng dùng', 'loại ngừng dùng';
  assert pg_temp.loi('c', 'vt', jsonb_build_object('phong_ban_id', pg_temp.v('pb_khac'))) = 'Bộ phận không thuộc công ty của thẻ', 'bộ phận công ty khác';
  assert pg_temp.viec('c', 'vt') -> 'ps_nguon' = 'null', 'từ chối không đổi việc';
end $$;
reset role;

do $$ begin
  -- ràng buộc bảng: việc thường không mang loại; lỗi NV phải có khối lỗi
  begin update public.ban_ghi_viec set ps_loai_id = pg_temp.v('l_kinh') where id = pg_temp.v('vt'); raise exception 'LỖI';
    exception when check_violation then null; end;
  begin update public.ban_ghi_viec set ps_khoi_loi = null where id = pg_temp.v('pl'); raise exception 'LỖI';
    exception when check_violation then null; end;
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000245001');
do $$ begin
  -- đổi nguồn lỗi NV → khách: bỏ khối lỗi; bỏ nguồn → về việc thường (bỏ khối, loại)
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pl'), '{"ps_nguon": "khach"}');
  assert pg_temp.viec('c', 'pl') -> 'ps_khoi_loi' = 'null' and pg_temp.viec('c', 'pl') ->> 'ps_khoi' = 'lap_dat', 'về khách bỏ khối lỗi';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pl'), '{"ps_nguon": "loi_nv", "ps_khoi_loi": "crm"}');
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), jsonb_build_object('ps_nguon', 'khach', 'ps_khoi', 'crm', 'ps_loai_id', pg_temp.v('l_kinh')));
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('vt'), '{"ps_nguon": null}');
  assert pg_temp.viec('c', 'vt') -> 'ps_khoi' = 'null' and pg_temp.viec('c', 'vt') -> 'ps_loai_id' = 'null', 'bỏ nguồn về việc thường';
  -- loại bị tắt sau khi chọn: sửa việc gửi lại loại cũ vẫn được
  perform public.luu_module_phat_sinh_loai(pg_temp.v('crm'), (select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'co_phi', co_phi,
    'han_ngay', han_ngay, 'dang_dung', dang_dung and id <> pg_temp.v('l_kinh')) order by thu_tu) from public.module_phat_sinh_loai where module_id = pg_temp.v('crm')));
  assert not (select dang_dung from public.module_phat_sinh_loai where id = pg_temp.v('l_kinh'))
     and (select han_ngay from public.module_phat_sinh_loai where id = pg_temp.v('l_kinh')) = 3, 'sửa loại giữ id + hạn';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pk'), jsonb_build_object('ps_loai_id', pg_temp.v('l_kinh'), 'tieu_de', 'Thay kính phòng tắm 2'));
  assert pg_temp.viec('c', 'pk') ->> 'ps_loai' = 'Kính cường lực', 'giữ loại đã ngừng';

  -- viec_chan trả cột mới (việc chặn đang ở giai đoạn đầu)
  assert (select x ->> 'ps_khoi' from jsonb_array_elements(public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2'))) x where (x ->> 'id')::uuid = pg_temp.v('pl')) = 'lap_dat',
    'viec_chan: ' || public.viec_chan(pg_temp.v('c'), pg_temp.v('b_2'))::text;
end $$;
reset role;

-- người làm / cùng làm KHÔNG có quyền sửa thẻ (bỏ crm.sua của vai nhân viên ở HST thử)
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000245a01' and vai_tro = 'nhan_vien' and quyen = 'crm.sua';

select pg_temp.la('00000000-0000-0000-0000-000000245003');   -- NV2 người làm
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('c'), 'sua'), 'NV2 không còn quyền sửa thẻ';
  assert exists (select 1 from jsonb_array_elements(public.viec_cua_toi(pg_temp.v('ct'))) x
                 where (x ->> 'id')::uuid = pg_temp.v('pk') and x ->> 'ps_nguon' = 'khach' and x ->> 'ps_loai' = 'Kính cường lực' and x ->> 'phong_ban' = 'Kỹ thuật'),
    'Việc của tôi trả cột mới';
  -- Chờ → Đang làm
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pk'), '{"bat_dau": true}');
  assert pg_temp.viec('c', 'pk') ->> 'bat_dau_luc' is not null and not (pg_temp.viec('c', 'pk') ->> 'xong')::boolean, 'đang làm';
  -- sửa trường khác: chặn (cả khi gửi kèm trạng thái)
  assert pg_temp.loi('c', 'pk', '{"tieu_de": "Đổi tên"}') = 'Không có quyền sửa bản ghi này', 'người làm không sửa tên';
  assert pg_temp.loi('c', 'pk', '{"xong": true, "ps_khoi": "lap_dat"}') = 'Không có quyền sửa bản ghi này', 'kèm khoá khác bị chặn';
  assert pg_temp.loi('c', 'vt', '{"xong": true}') = 'Không có quyền sửa bản ghi này', 'việc không phải của mình: ' || pg_temp.loi('c', 'vt', '{"xong": true}');
  -- Đang làm → Xong (luồng xong việc sẵn có: người xong, giám sát được báo)
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pk'), '{"xong": true}');
  assert (pg_temp.viec('c', 'pk') ->> 'xong')::boolean and pg_temp.viec('c', 'pk') ->> 'nguoi_xong' = 'NV 245-03', 'xong';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000245004');   -- NV3 cùng làm
do $$ begin
  -- Xong → Chờ (bỏ xong + bỏ bắt đầu một lần)
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pk'), '{"xong": false, "bat_dau": false}');
  assert not (pg_temp.viec('c', 'pk') ->> 'xong')::boolean and pg_temp.viec('c', 'pk') -> 'bat_dau_luc' = 'null', 'về chờ';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('pk'), '{"bat_dau": true, "ket_qua": "Đã đặt kính"}');
  assert pg_temp.viec('c', 'pk') ->> 'ket_qua' = 'Đã đặt kính', 'cùng làm ghi kết quả';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000245005');   -- NV4 người ngoài thẻ
do $$ begin
  assert pg_temp.loi('c', 'pk', '{"bat_dau": false}') = 'Không có quyền sửa bản ghi này', 'người ngoài không đổi trạng thái';
  assert pg_temp.loi('c', 'pk', '{"xong": true}') = 'Không có quyền sửa bản ghi này', 'người ngoài không tích xong';
  begin perform public.ds_viec_ban_ghi(pg_temp.v('c')); raise exception 'LỖI: NV4 xem việc'; exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "x", "ps_nguon": "khach", "ps_khoi": "crm"}'); raise exception 'LỖI: NV4 tạo';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- thẻ đã xoá: người làm cũng không đổi được
update public.ban_ghi set da_xoa_luc = now() where id = (select v from t where k = 'c');
select pg_temp.la('00000000-0000-0000-0000-000000245003');
do $$ begin
  assert pg_temp.loi('c', 'pk', '{"bat_dau": false}') = 'Không có quyền sửa bản ghi này', 'thẻ đã xoá';
end $$;
reset role;

select 'OK 245' as ket_qua;
rollback;
