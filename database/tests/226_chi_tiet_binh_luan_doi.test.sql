-- Kiểm 226 (cần 225 + 226): dòng bình luận có id, cua_toi (đúng theo người hỏi), loai_hd, ket_qua, sua_luc, tep của chính thẻ;
--   dòng sửa có 'doi' hạn chót / phụ trách cũ → mới; khoá cũ còn nguyên; người không xem được thẻ vẫn bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002260' || x)::uuid, 'u226' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000226a01', 'h-226', 'H226');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000226c01', '30000000-0000-0000-0000-000000226a01', 'ct226', 'Công ty 226');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000226c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000226a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002260' || x)::uuid, '30000000-0000-0000-0000-000000226a01', ('00000000-0000-0000-0000-0000002260' || x)::uuid, 'NV 226-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000226001', '10000000-0000-0000-0000-000000226c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000226002', '10000000-0000-0000-0000-000000226c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000226003', '10000000-0000-0000-0000-000000226c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000226004', '10000000-0000-0000-0000-000000226c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000226a01', '20000000-0000-0000-0000-000000226001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create temp table kq (k text primary key, d jsonb);
grant all on kq to authenticated;
-- dòng bình luận "Gọi khách" / dòng nhật ký có 'doi' chứa khoá p_k trong chi tiết đã lưu
create function pg_temp.bl(p_kq text) returns jsonb language sql as $$
  select x from kq, jsonb_array_elements(d -> 'dong_thoi_gian') x where k = p_kq and x ->> 'noi_dung' = 'Gọi khách' $$;
create function pg_temp.doi(p_kq text, p_k text) returns jsonb language sql as $$
  select x from kq, jsonb_array_elements(d -> 'dong_thoi_gian') x where k = p_kq and x -> 'doi' ? p_k $$;
grant execute on function pg_temp.bl(text), pg_temp.doi(text, text) to authenticated;

insert into t values ('ct', '10000000-0000-0000-0000-000000226c01'), ('qt', '20000000-0000-0000-0000-000000226001'),
  ('nv1', '20000000-0000-0000-0000-000000226002'), ('nv2', '20000000-0000-0000-0000-000000226003'), ('nv3', '20000000-0000-0000-0000-000000226004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000226a01' and ma = 'crm';

-- thẻ c: NV1 phụ trách, hạn 01/12, NV3 tham gia; NV2 không dính. c2: thẻ khác có tệp f2.
select pg_temp.la('00000000-0000-0000-0000-000000226001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'),
    jsonb_build_object('tieu_de', 'Thẻ 226', 'phu_trach_id', pg_temp.v('nv1'), 'han_chot', '2026-12-01')));
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ khác 226')));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('c'), array[pg_temp.v('nv3')]);
end $$;
reset role;
insert into t values ('f1', gen_random_uuid()), ('f2', gen_random_uuid());
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, tao_boi) values
  (pg_temp.v('f1'), pg_temp.v('c'),  pg_temp.v('c')  || '/x/anh.png', 'anh.png', 'image/png', 10, pg_temp.v('nv1')),
  (pg_temp.v('f2'), pg_temp.v('c2'), pg_temp.v('c2') || '/x/la.pdf',  'la.pdf',  'application/pdf', 10, pg_temp.v('qt'));

-- NV1 ghi hoạt động gọi điện kèm tệp, một ghi chú thường, rồi tự xem
select pg_temp.la('00000000-0000-0000-0000-000000226002');
do $$ begin
  insert into t values ('bl', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Gọi khách', '{}', 'goi_dien', 'Hẹn thứ 7', array[pg_temp.v('f1')]));
  perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'Ghi chú trơn');
  insert into kq values ('nv1', public.chi_tiet_ban_ghi(pg_temp.v('c')));
end $$;
reset role;
-- dữ liệu bẩn: bình luận trỏ cả tệp của thẻ khác → chi tiết vẫn không được trả tệp đó
update public.ban_ghi_binh_luan set tep = tep || pg_temp.v('f2') where id = pg_temp.v('bl');

-- QT đổi hạn, rồi đổi phụ trách NV1 → NV3; xem bằng cả hai kiểu gọi
select pg_temp.la('00000000-0000-0000-0000-000000226001');
do $$ begin
  perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('han_chot', '2026-12-10', 'ly_do', 'Khách hẹn lại', 'ben_tre', 'khach'));   -- 405: đổi hạn đã có cần lý do
  perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('phu_trach_id', pg_temp.v('nv3')));
  perform public.sua_ban_ghi(pg_temp.v('c'), jsonb_build_object('mo_ta', 'chỉ đổi mô tả'));
  insert into kq values ('qt', public.chi_tiet_ban_ghi(pg_temp.v('c')));
  insert into kq values ('qt_ai', public.chi_tiet_ban_ghi(pg_temp.v('c'), true));
end $$;
-- NV2 không xem được thẻ: vẫn bị chặn, không lấy được bình luận / tệp
select pg_temp.la('00000000-0000-0000-0000-000000226003');
do $$ begin
  begin perform public.chi_tiet_ban_ghi(pg_temp.v('c')); raise exception 'LỖI: NV2 xem được chi tiết'; exception when insufficient_privilege then null; end;
end $$;
reset role;

do $$ declare b jsonb; x jsonb; begin
  -- khoá cũ còn nguyên
  assert (select d ?& array['id', 'so', 'tieu_de', 'gia_tri', 'phu_trach', 'nguoi_tao_ten', 'nguoi', 'quyen', 'lien_ket', 'cho_duyet', 'dong_thoi_gian'] from kq where k = 'qt'), 'khoá cấp trên';
  assert (select d -> 'quyen' ?& array['sua', 'chuyen_buoc', 'chot', 'huy', 'xem_tien'] from kq where k = 'qt'), 'khoá quyen';
  assert (select d -> 'quyen' ->> 'xem_tien' from kq where k = 'qt_ai') = 'false', 'p_khong_tien vẫn tắt tiền';
  assert (select count(*) from kq, jsonb_array_elements(d -> 'dong_thoi_gian') e where k = 'qt' and e ->> 'loai' = 'tao') = 1, 'dòng tạo';

  -- bình luận: NV1 thấy là của mình, QT thì không
  b := pg_temp.bl('nv1');
  assert b ->> 'loai' = 'binh_luan' and b ->> 'nguoi' = 'NV 226-02' and b ? 'luc', 'khoá cũ của dòng bình luận: ' || b::text;
  assert (b ->> 'id')::uuid = pg_temp.v('bl') and (b -> 'cua_toi')::boolean and b ->> 'loai_hd' = 'goi_dien' and b ->> 'ket_qua' = 'Hẹn thứ 7'
     and b -> 'sua_luc' = 'null', 'khoá mới: ' || b::text;
  assert b -> 'tep' = jsonb_build_array(jsonb_build_object('id', pg_temp.v('f1'), 'ten', 'anh.png', 'duong', pg_temp.v('c') || '/x/anh.png', 'loai', 'image/png')), 'tệp: ' || (b -> 'tep')::text;
  b := pg_temp.bl('qt');
  assert not (b -> 'cua_toi')::boolean, 'QT không phải người viết';
  assert jsonb_array_length(b -> 'tep') = 1 and b -> 'tep' -> 0 ->> 'ten' = 'anh.png', 'không trả tệp của thẻ khác: ' || (b -> 'tep')::text;
  select e into x from kq, jsonb_array_elements(d -> 'dong_thoi_gian') e where k = 'qt' and e ->> 'noi_dung' = 'Ghi chú trơn';
  assert x ->> 'loai_hd' = 'ghi_chu' and x -> 'tep' = '[]' and x -> 'ket_qua' = 'null', 'ghi chú thường: ' || x::text;

  -- dòng sửa: cũ → mới
  x := pg_temp.doi('qt', 'han_chot');
  assert x ->> 'loai' = 'sua' and x -> 'cot_doi' ? 'han_chot' and x -> 'doi' = jsonb_build_object('han_chot', jsonb_build_object('cu', '2026-12-01', 'moi', '2026-12-10')), 'đổi hạn: ' || x::text;
  x := pg_temp.doi('qt', 'phu_trach');
  assert x ->> 'loai' = 'sua' and x -> 'cot_doi' ? 'phu_trach_id'
     and x -> 'doi' = jsonb_build_object('phu_trach', jsonb_build_object('cu', 'NV 226-02', 'moi', 'NV 226-04')), 'đổi phụ trách: ' || x::text;
  -- 597 v2: 584 (PII-3) chuyển tieu_de / mo_ta ra khỏi nhat_ky: dòng sửa mô tả chỉ còn khoá cot_doi_noi_dung (nội dung đọc qua lich_su_ban_ghi); doi = null như cũ
  assert (select count(*) from kq, jsonb_array_elements(d -> 'dong_thoi_gian') e where k = 'qt' and e ->> 'loai' = 'sua' and e -> 'cot_doi' ? 'cot_doi_noi_dung' and e -> 'doi' = 'null') = 1,
    'sửa cột khác thì doi = null';
  assert (select count(*) from kq, jsonb_array_elements(d -> 'dong_thoi_gian') e where k = 'qt' and e -> 'doi' <> 'null') = 2, 'chỉ hai dòng có doi';
end $$;

-- xoá tệp khỏi thẻ → bình luận tự hết tệp đó
delete from public.ban_ghi_tep where id = pg_temp.v('f1');
select pg_temp.la('00000000-0000-0000-0000-000000226001');
do $$ begin insert into kq values ('qt2', public.chi_tiet_ban_ghi(pg_temp.v('c'))); end $$;
reset role;
do $$ begin assert pg_temp.bl('qt2') -> 'tep' = '[]', 'tệp đã xoá rơi khỏi bình luận'; end $$;

rollback;
