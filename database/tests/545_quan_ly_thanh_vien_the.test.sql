-- Kiểm 545: ai quản lý thành viên thẻ (SIẾT). Sửa được thẻ chưa đủ: chỉ phụ trách, Chịu trách nhiệm, quản trị HST,
--   quản lý trực tiếp của phụ trách được thêm / bỏ / đổi vai; thành viên Tham gia thì không (cả dat_nguoi_ban_ghi, thao tác hàng loạt).
--   Ai xem / sửa thẻ không đổi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách) · 03 TG (Tham gia) · 04 CTN (Chịu trách nhiệm) · 05 QL (quản lý trực tiếp của SALE) · 06 KHAC
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005450' || x)::uuid, 'u545' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000545a01', 'h-545', 'H545');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000545c01', '30000000-0000-0000-0000-000000545a01', 'ct545', 'Công ty 545');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000545c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000545a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005450' || x)::uuid, '30000000-0000-0000-0000-000000545a01', ('00000000-0000-0000-0000-0000005450' || x)::uuid, 'NV 545-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
select ('20000000-0000-0000-0000-0000005450' || x)::uuid, '10000000-0000-0000-0000-000000545c01', 'nhan_vien', '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
update public.thanh_vien set quan_ly_id = '20000000-0000-0000-0000-000000545005'
where nhan_vien_id = '20000000-0000-0000-0000-000000545002' and cong_ty_id = '10000000-0000-0000-0000-000000545c01';
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000545a01', '20000000-0000-0000-0000-000000545001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000545c01'), ('sale', '20000000-0000-0000-0000-000000545002'),
  ('tg', '20000000-0000-0000-0000-000000545003'), ('ctn', '20000000-0000-0000-0000-000000545004'), ('khac', '20000000-0000-0000-0000-000000545006');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000545a01' and ma = 'crm';
-- hàm trả lỗi khi gọi luu_thanh_vien_the với một người + vai (bo = mảng rỗng)
create function pg_temp.them(p_nv text, p_vai text) returns text language sql as $$
  select pg_temp.loi(format('select public.luu_thanh_vien_the(%L, %L, %L)', pg_temp.v('c'),
    jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v(p_nv), 'vai', p_vai)), '{}'::uuid[]))
$$;
grant execute on function pg_temp.them(text, text) to authenticated;

do $$ begin
  assert not has_function_privilege('anon', 'public.quan_ly_thanh_vien_the(uuid)', 'execute'), 'anon không gọi được';
  assert has_function_privilege('authenticated', 'public.quan_ly_thanh_vien_the(uuid)', 'execute'), 'authenticated gọi được';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.quan_ly_thanh_vien_the(uuid)'::regprocedure), 'security definer + search_path rỗng';
end $$;

-- QT tạo thẻ, Sale phụ trách; thêm TG (Tham gia), CTN (Chịu trách nhiệm)
select pg_temp.la('00000000-0000-0000-0000-000000545001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 545', 'phu_trach_id', pg_temp.v('sale'))));
  perform public.luu_thanh_vien_the(pg_temp.v('c'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('tg'), 'vai', 'tham_gia'),
    jsonb_build_object('nhan_vien_id', pg_temp.v('ctn'), 'vai', 'chiu_trach_nhiem')), '{}');
  assert public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'quản trị HST quản lý được';
end $$;
reset role;

-- TG: vẫn sửa được thẻ, nhưng không thêm / bỏ / đổi vai / đặt danh sách người
select pg_temp.la('00000000-0000-0000-0000-000000545003');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('c'), 'sua'), 'Tham gia vẫn sửa được thẻ (không đổi)';
  assert not public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'Tham gia không quản lý thành viên';
  assert pg_temp.them('khac', 'tham_gia') like 'Chỉ người phụ trách%', 'Tham gia không thêm người: ' || coalesce(pg_temp.them('khac', 'tham_gia'), 'null');
  assert pg_temp.them('tg', 'chiu_trach_nhiem') like 'Chỉ người phụ trách%', 'Tham gia không tự nâng vai';
  assert pg_temp.loi(format('select public.luu_thanh_vien_the(%L, %L, %L)', pg_temp.v('c'), '[]', array[pg_temp.v('ctn')])) like 'Chỉ người phụ trách%', 'Tham gia không bỏ người';
  assert pg_temp.loi(format('select public.dat_nguoi_ban_ghi(%L, %L)', pg_temp.v('c'), array[pg_temp.v('tg'), pg_temp.v('khac')])) like 'Chỉ người phụ trách%', 'Tham gia không đặt danh sách người';
  assert (public.thao_tac_hang_loat(array[pg_temp.v('c')], 'tham_gia', jsonb_build_object('nguoi', jsonb_build_array(pg_temp.v('khac')))) ->> 'tu_choi')::int = 1, 'hàng loạt cũng bị chặn';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c') and nhan_vien_id = pg_temp.v('khac')), 'KHAC chưa vào thẻ';
  assert (select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c') and nhan_vien_id = pg_temp.v('tg')) = 'tham_gia', 'TG giữ vai';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c') and nhan_vien_id = pg_temp.v('ctn')), 'CTN còn trong thẻ';
end $$;

-- KHAC (không ở thẻ, không phạm vi): không quản lý, lỗi cũ giữ nguyên
select pg_temp.la('00000000-0000-0000-0000-000000545006');
do $$ begin
  assert not public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'người ngoài thẻ không quản lý';
  assert pg_temp.them('khac', 'tham_gia') = 'Không có quyền sửa thẻ này', 'người ngoài: lỗi cũ';
end $$;
reset role;

-- CTN quản lý được: thêm KHAC
select pg_temp.la('00000000-0000-0000-0000-000000545004');
do $$ begin
  assert public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'Chịu trách nhiệm quản lý được';
  assert pg_temp.them('khac', 'tham_gia') is null, 'Chịu trách nhiệm thêm được người';
end $$;
reset role;

-- Sale (phụ trách) và QL (quản lý trực tiếp của Sale, không ở thẻ) quản lý được
select pg_temp.la('00000000-0000-0000-0000-000000545002');
do $$ begin
  assert public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'phụ trách quản lý được';
  assert pg_temp.loi(format('select public.luu_thanh_vien_the(%L, %L, %L)', pg_temp.v('c'), '[]', array[pg_temp.v('khac')])) is null, 'phụ trách bỏ được người';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000545005');
do $$ begin
  assert public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'quản lý trực tiếp của phụ trách quản lý được';
  assert pg_temp.them('tg', 'giam_sat') is null, 'quản lý đổi vai được';
end $$;
reset role;

-- thẻ đã xoá: không ai quản lý (kể cả quản trị HST)
update public.ban_ghi set da_xoa_luc = now() where id = pg_temp.v('c');
select pg_temp.la('00000000-0000-0000-0000-000000545001');
do $$ begin assert not public.quan_ly_thanh_vien_the(pg_temp.v('c')), 'thẻ đã xoá'; end $$;
reset role;

rollback;
