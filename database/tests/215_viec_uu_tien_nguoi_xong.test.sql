-- Kiểm 215: việc có uu_tien (mặc định thuong, giá trị lạ bị từ chối); tích xong ghi đúng người tích, người khác tích lại không đổi,
--   bỏ tích xoá cả lúc lẫn người; ds_viec_ban_ghi trả ma_chuan / uu_tien / nguoi_xong.
--   QUYỀN: người không xem được thẻ không đọc được danh sách (hàm lẫn bảng), không đổi được ưu tiên / tích xong. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002150' || x)::uuid, 'u215' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000215a01', 'h-215', 'H215');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000215c01', '30000000-0000-0000-0000-000000215a01', 'ct215', 'Công ty 215');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000215c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000215a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002150' || x)::uuid, '30000000-0000-0000-0000-000000215a01', ('00000000-0000-0000-0000-0000002150' || x)::uuid, 'NV 215-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000215001', '10000000-0000-0000-0000-000000215c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000215002', '10000000-0000-0000-0000-000000215c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000215003', '10000000-0000-0000-0000-000000215c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000215a01', '20000000-0000-0000-0000-000000215001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- một việc trong danh sách hàm trả về
create function pg_temp.viec(k text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.ds_viec_ban_ghi(pg_temp.v('c'))) x where (x ->> 'id')::uuid = pg_temp.v(k) $$;
grant execute on function pg_temp.viec(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000215c01'), ('qt', '20000000-0000-0000-0000-000000215001'),
  ('nv1', '20000000-0000-0000-0000-000000215002'), ('nv2', '20000000-0000-0000-0000-000000215003');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000215a01' and ma = 'crm';

do $$ begin
  assert (select column_default from information_schema.columns where table_schema = 'public' and table_name = 'ban_ghi_viec' and column_name = 'uu_tien') like '''thuong''%', 'mặc định thuong';
  assert not has_table_privilege('authenticated', 'public.ban_ghi_viec', 'update') and not has_table_privilege('authenticated', 'public.ban_ghi_viec', 'insert'), 'bảng việc: authenticated chỉ đọc';
  assert not has_function_privilege('anon', 'public.luu_viec_ban_ghi(uuid, uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.ds_viec_ban_ghi(uuid)', 'execute'), 'anon không gọi được';
end $$;

-- QT tạo thẻ giao NV1 phụ trách; NV2 không dính. QT thêm 3 việc.
select pg_temp.la('00000000-0000-0000-0000-000000215001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 215', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t values
    ('v1', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Việc thường"}')),
    ('v2', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Việc gấp", "uu_tien": "cao"}')),
    ('v3', public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Tạo ra đã xong", "xong": true, "uu_tien": "thap"}'));
  assert pg_temp.viec('v1') ->> 'uu_tien' = 'thuong', 'không gửi → thuong';
  assert pg_temp.viec('v2') ->> 'uu_tien' = 'cao', 'gửi cao';
  assert pg_temp.viec('v3') ->> 'uu_tien' = 'thap' and pg_temp.viec('v3') ->> 'nguoi_xong' = 'NV 215-01', 'tạo kèm xong → người tạo là người xong';
  assert pg_temp.viec('v1') ->> 'ma_chuan' = (select mb.ma_chuan from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id where b.id = pg_temp.v('c')), 'ma_chuan = giai đoạn thẻ đang đứng';
  assert pg_temp.viec('v1') ? 'nguoi_xong' and pg_temp.viec('v1') ->> 'nguoi_xong' is null and pg_temp.viec('v1') ->> 'xong_luc' is null, 'chưa xong → trống';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v1'), '{"uu_tien": "khan_cap"}'); raise exception 'LỖI: nhận ưu tiên lạ';
  exception when others then if sqlerrm not like 'Ưu tiên không hợp lệ%' then raise; end if; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v1'), '{"uu_tien": null}'); raise exception 'LỖI: nhận ưu tiên null';
  exception when others then if sqlerrm not like 'Ưu tiên không hợp lệ%' then raise; end if; end;
  -- sửa trường khác không đụng ưu tiên
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"mo_ta": "gọi trước 9h"}');
  assert pg_temp.viec('v2') ->> 'uu_tien' = 'cao', 'sửa ghi chú giữ ưu tiên';
end $$;

-- NV1 (phụ trách) tích xong v1 → người xong là NV1
select pg_temp.la('00000000-0000-0000-0000-000000215002');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('c'), 'sua'), 'tiền đề: phụ trách sửa được thẻ';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v1'), '{"xong": true}');
  assert pg_temp.viec('v1') ->> 'nguoi_xong' = 'NV 215-02' and (pg_temp.viec('v1') ->> 'xong')::boolean and pg_temp.viec('v1') ->> 'xong_luc' is not null, 'NV1 xong';
end $$;

-- QT gửi xong lần nữa / sửa trường khác: vẫn là NV1; QT bỏ tích: xoá; QT tích lại: thành QT
select pg_temp.la('00000000-0000-0000-0000-000000215001');
do $$ begin
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v1'), '{"xong": true, "uu_tien": "cao"}');
  assert pg_temp.viec('v1') ->> 'nguoi_xong' = 'NV 215-02' and pg_temp.viec('v1') ->> 'uu_tien' = 'cao', 'đã xong thì giữ người cũ';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v1'), '{"xong": false}');
  assert pg_temp.viec('v1') ->> 'nguoi_xong' is null and pg_temp.viec('v1') ->> 'xong_luc' is null and not (pg_temp.viec('v1') ->> 'xong')::boolean, 'bỏ tích xoá cả hai';
  perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v1'), '{"xong": true}');
  assert pg_temp.viec('v1') ->> 'nguoi_xong' = 'NV 215-01', 'tích lại → người mới';
end $$;

-- QUYỀN: NV2 không xem được thẻ → không đọc, không ghi
select pg_temp.la('00000000-0000-0000-0000-000000215003');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('c'), 'xem'), 'tiền đề: NV2 không xem được thẻ';
  begin perform public.ds_viec_ban_ghi(pg_temp.v('c')); raise exception 'LỖI: NV2 đọc được danh sách việc'; exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c')), 'RLS: NV2 không thấy dòng việc (kể cả uu_tien, xong_boi)';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"uu_tien": "thap"}'); raise exception 'LỖI: NV2 đổi được ưu tiên'; exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), pg_temp.v('v2'), '{"xong": true}'); raise exception 'LỖI: NV2 tích xong được'; exception when insufficient_privilege then null; end;
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c'), null, '{"tieu_de": "Việc lén", "uu_tien": "cao"}'); raise exception 'LỖI: NV2 thêm được việc'; exception when insufficient_privilege then null; end;
  begin update public.ban_ghi_viec set xong_boi = pg_temp.v('nv2') where id = pg_temp.v('v2'); raise exception 'LỖI: NV2 sửa thẳng bảng'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert (select uu_tien = 'cao' and xong_luc is null and xong_boi is null from public.ban_ghi_viec where id = pg_temp.v('v2')), 'v2 không bị NV2 đổi';
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c')) = 3, 'không thêm việc lén';
  assert (select xong_boi from public.ban_ghi_viec where id = pg_temp.v('v1')) = pg_temp.v('qt'), 'cột xong_boi';
  -- giá trị lạ ghi thẳng cũng bị chặn ở bảng
  begin update public.ban_ghi_viec set uu_tien = 'gap' where id = pg_temp.v('v1'); raise exception 'LỖI: bảng nhận ưu tiên lạ'; exception when check_violation then null; end;
end $$;

rollback;
