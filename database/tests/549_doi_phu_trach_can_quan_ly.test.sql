-- Kiểm 549 (sửa C1 soát 545): đổi người phụ trách (sua_ban_ghi, thao tác hàng loạt) và chuyển công ty thẻ cần quyền quản lý thành viên thẻ.
--   Thành viên Tham gia vẫn sửa được thẻ nhưng không tự nhận / giao lại phụ trách, không chuyển công ty; phụ trách, Chịu trách nhiệm,
--   quản lý trực tiếp của phụ trách, quản trị HST vẫn làm được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách) · 03 TG (Tham gia) · 04 CTN (Chịu trách nhiệm) · 05 QL (quản lý trực tiếp của SALE) · 06 KHAC
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005490' || x)::uuid, 'u549' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000549a01', 'h-549', 'H549');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000549c01', '30000000-0000-0000-0000-000000549a01', 'ct549', 'Công ty 549');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000549c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000549a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005490' || x)::uuid, '30000000-0000-0000-0000-000000549a01', ('00000000-0000-0000-0000-0000005490' || x)::uuid, 'NV 549-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
select ('20000000-0000-0000-0000-0000005490' || x)::uuid, '10000000-0000-0000-0000-000000549c01', 'nhan_vien', '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000549005'
where nhan_vien_id = '20000000-0000-0000-0000-000000549002' and cong_ty_id = '10000000-0000-0000-0000-000000549c01';
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000549a01', '20000000-0000-0000-0000-000000549001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000549c01'), ('sale', '20000000-0000-0000-0000-000000549002'),
  ('tg', '20000000-0000-0000-0000-000000549003'), ('ctn', '20000000-0000-0000-0000-000000549004'), ('khac', '20000000-0000-0000-0000-000000549006');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000549a01' and ma = 'crm';
create function pg_temp.pt() returns uuid language sql security definer as $$ select phu_trach_id from public.ban_ghi where id = pg_temp.v('c') $$;
grant execute on function pg_temp.pt() to authenticated;
create function pg_temp.giao(p_nv text) returns text language sql as $$
  select pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('c'), jsonb_build_object('phu_trach_id', pg_temp.v(p_nv))))
$$;
grant execute on function pg_temp.giao(text) to authenticated;
insert into t values ('ql', '20000000-0000-0000-0000-000000549005');

-- QT tạo thẻ, Sale phụ trách; thêm TG (Tham gia), CTN (Chịu trách nhiệm)
select pg_temp.la('00000000-0000-0000-0000-000000549001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 549', 'phu_trach_id', pg_temp.v('sale'))));
  perform public.luu_thanh_vien_the(pg_temp.v('c'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('tg'), 'vai', 'tham_gia'),
    jsonb_build_object('nhan_vien_id', pg_temp.v('ctn'), 'vai', 'chiu_trach_nhiem')), '{}');
end $$;
reset role;

-- TG: sửa thẻ được, nhưng không tự nhận phụ trách, không giao cho người khác, không hàng loạt, không chuyển công ty
select pg_temp.la('00000000-0000-0000-0000-000000549003');
do $$ begin
  assert pg_temp.loi(format('select public.sua_ban_ghi(%L, %L)', pg_temp.v('c'), '{"mo_ta": "TG sửa mô tả"}')) is null, 'Tham gia vẫn sửa thẻ';
  assert pg_temp.giao('tg') = 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới đổi người phụ trách', 'TG tự nhận: ' || coalesce(pg_temp.giao('tg'), 'null');
  assert pg_temp.giao('khac') like 'Chỉ người phụ trách%', 'TG giao cho người khác';
  assert (public.thao_tac_hang_loat(array[pg_temp.v('c')], 'phu_trach', jsonb_build_object('phu_trach_id', pg_temp.v('tg'))) ->> 'tu_choi')::int = 1, 'hàng loạt bị chặn';
  assert pg_temp.loi(format('select public.chuyen_cong_ty_the(%L, %L, null, null, %L)', pg_temp.v('c'), gen_random_uuid(), 'Chuyển thử'))
    = 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới chuyển thẻ sang công ty khác', 'TG không chuyển công ty';
  assert pg_temp.pt() = pg_temp.v('sale'), 'phụ trách không đổi';
end $$;
reset role;
do $$ begin
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('c')) = 'TG sửa mô tả', 'mô tả đã lưu';
end $$;

-- KHAC: lỗi cũ giữ nguyên
select pg_temp.la('00000000-0000-0000-0000-000000549006');
do $$ begin
  assert pg_temp.giao('khac') = 'Không có quyền sửa bản ghi này', 'KHAC: ' || coalesce(pg_temp.giao('khac'), 'null');
end $$;
reset role;

-- QL (quản lý trực tiếp của Sale): nhận rồi trả phụ trách
select pg_temp.la('00000000-0000-0000-0000-000000549005');
do $$ begin
  assert pg_temp.giao('ql') is null, 'QL nhận phụ trách: ' || coalesce(pg_temp.giao('ql'), '');
  assert pg_temp.giao('sale') is null, 'QL trả cho Sale';
end $$;
reset role;
-- CTN: nhận rồi trả
select pg_temp.la('00000000-0000-0000-0000-000000549004');
do $$ begin
  assert pg_temp.giao('ctn') is null, 'CTN nhận phụ trách: ' || coalesce(pg_temp.giao('ctn'), '');
  assert pg_temp.giao('sale') is null, 'CTN trả cho Sale';
end $$;
reset role;
-- Sale (phụ trách): chuyển công ty qua được bước kiểm mới (công ty rác → lỗi của bước kiểm sau). Giao cho người khác vẫn theo phạm vi
--   vị trí mới như 048 (Sale phạm vi cá nhân → không giao được; không phải kiểm của 549)
select pg_temp.la('00000000-0000-0000-0000-000000549002');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_cong_ty_the(%L, %L, null, null, %L)', pg_temp.v('c'), gen_random_uuid(), 'Chuyển thử'))
    = 'Công ty nhận không hợp lệ', 'phụ trách qua bước kiểm mới';
  assert pg_temp.giao('tg') = 'Vị trí mới nằm ngoài phạm vi của bạn', 'kiểm phạm vi 048 giữ nguyên';
end $$;
reset role;
-- QT giao cho TG
select pg_temp.la('00000000-0000-0000-0000-000000549001');
do $$ begin
  assert pg_temp.giao('tg') is null, 'QT giao cho TG: ' || coalesce(pg_temp.giao('tg'), '');
end $$;
reset role;
-- TG nay là phụ trách → quản lý được
select pg_temp.la('00000000-0000-0000-0000-000000549003');
do $$ begin
  assert pg_temp.pt() = pg_temp.v('tg') and public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'TG làm phụ trách thì quản lý được';
end $$;
reset role;

rollback;
