-- Kiểm 517 (vá V2-N1): thẻ ĐÃ gắn bộ việc nhưng việc của cột giữa chưa sinh (Sản xuất / Lắp đặt / phần không nhóm cột)
--   nhảy qua cột có mẫu việc chặn → bị chặn. Đi từng cột được; đường hệ thống không chặn.
--   01 QĐ xưởng · 02 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.he_thong() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true), set_config('role', 'postgres', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005170' || x)::uuid, 'u517' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000517a01', 'h-517', 'H517'), ('30000000-0000-0000-0000-000000517a02', 'h-517x', 'H517X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000517c01', '30000000-0000-0000-0000-000000517a01', 'xuong517', 'Xưởng 517'),
  ('10000000-0000-0000-0000-000000517c02', '30000000-0000-0000-0000-000000517a02', 'x517', 'X 517');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000517c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000517a01' and k.ma = 'san_xuat' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005170' || x)::uuid,
  case when x = '02' then '30000000-0000-0000-0000-000000517a02' else '30000000-0000-0000-0000-000000517a01' end::uuid,
  ('00000000-0000-0000-0000-0000005170' || x)::uuid, 'NV 517-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000517001', '10000000-0000-0000-0000-000000517c01', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000517002', '10000000-0000-0000-0000-000000517c02', 'quan_tri', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;

insert into t values ('xuong', '10000000-0000-0000-0000-000000517c01');
insert into t select 'sx', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000517a01' and ma = 'san_xuat';
update public.module set chuc_nang = chuc_nang || '{"viec": true}' where id = pg_temp.v('sx');
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_giua', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_sau', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1 offset 1;
-- bộ "chung" mặc định: mẫu việc chặn ở cột giữa
insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh)
select pg_temp.v('sx'), '30000000-0000-0000-0000-000000517a01', 'chung', 'Bộ SX 517', true
where not exists (select 1 from public.module_viec_bo where module_id = pg_temp.v('sx') and loai = 'chung' and mac_dinh and cong_ty_id is null);
insert into t select 'bo', id from public.module_viec_bo where module_id = pg_temp.v('sx') and loai = 'chung' and mac_dinh and cong_ty_id is null;
insert into public.module_viec_mau (module_id, he_sinh_thai_id, bo_id, ma_chuan, tieu_de, chan_chuyen, thu_tu)
select pg_temp.v('sx'), '30000000-0000-0000-0000-000000517a01', pg_temp.v('bo'), ma_chuan, 'Kiểm vật tư (mẫu)', true, 1
from public.module_buoc where id = pg_temp.v('sx_giua');
-- hai thẻ SX ở cột đầu (tạo ra là gắn bộ)
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
select ('50000000-0000-0000-0000-000000517b0' || n)::uuid, '30000000-0000-0000-0000-000000517a01', pg_temp.v('xuong'), pg_temp.v('sx'), pg_temp.v('sx_dau'), n,
  'SX 517-' || n, '20000000-0000-0000-0000-000000517001', '20000000-0000-0000-0000-000000517001'
from generate_series(1, 3) n;
insert into t values ('the', '50000000-0000-0000-0000-000000517b01'), ('the2', '50000000-0000-0000-0000-000000517b02'), ('the3', '50000000-0000-0000-0000-000000517b03');

do $$ begin
  assert pg_temp.v('sx_sau') is not null, 'đủ cột mẫu';
  assert exists (select 1 from public.ban_ghi_viec_bo where ban_ghi_id = pg_temp.v('the') and bo_id = pg_temp.v('bo')), 'thẻ SX đã gắn bộ';
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('the') and tieu_de = 'Kiểm vật tư (mẫu)'), 'việc cột giữa chưa sinh';
end $$;

-- ── V2-N1: QĐ nhảy cột đầu → cột sau (bỏ qua cột giữa có mẫu chặn) → chặn; thẻ đứng yên ──
select pg_temp.la('00000000-0000-0000-0000-000000517001');
do $$ declare e text; begin
  e := pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('the'), pg_temp.v('sx_sau')));
  assert e like 'Chưa chuyển được sang "%": đi qua giai đoạn "%" trước — còn việc "Kiểm vật tư (mẫu)" phải làm xong',
    'thẻ đã gắn bộ nhảy qua cột có mẫu chặn phải bị chặn: ' || coalesce(e, 'lọt');
  assert (pg_temp.bg('the')).buoc_id = pg_temp.v('sx_dau'), 'thẻ đứng yên';
  -- đi từng cột: vào cột giữa sinh việc; việc chưa xong thì chuyen_buoc chặn; xong thì qua
  perform public.chuyen_buoc(pg_temp.v('the2'), pg_temp.v('sx_giua'));
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('the2'), pg_temp.v('sx_sau'))) like '%Kiểm vật tư (mẫu)%', 'việc cột giữa chặn';
end $$;
reset role;
update public.ban_ghi_viec set xong_luc = now() where ban_ghi_id = pg_temp.v('the2') and tieu_de = 'Kiểm vật tư (mẫu)';
select pg_temp.la('00000000-0000-0000-0000-000000517001');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('the2'), pg_temp.v('sx_sau'));
  assert (pg_temp.bg('the2')).buoc_id = pg_temp.v('sx_sau'), 'xong việc thì đi tiếp';
  -- việc từ mẫu đã xong thì nhảy lùi về đầu rồi nhảy qua cột giữa lần nữa không bị mẫu chặn lại (lùi SX cần lý do — 486)
  perform public.chuyen_buoc(pg_temp.v('the2'), pg_temp.v('sx_dau'), 'Kiểm lại bản vẽ');
  perform public.chuyen_buoc(pg_temp.v('the2'), pg_temp.v('sx_sau'));
  assert (pg_temp.bg('the2')).buoc_id = pg_temp.v('sx_sau'), 'việc mẫu đã xong: nhảy được';
end $$;

-- ── X (HST khác) không chuyển ──
select pg_temp.la('00000000-0000-0000-0000-000000517002');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('the'), pg_temp.v('sx_giua'))) like 'Không có quyền%', 'X không chuyển';
end $$;

-- ── Đường hệ thống (không đăng nhập) không bị chặn ──
reset role;
select pg_temp.he_thong();
update public.ban_ghi set buoc_id = pg_temp.v('sx_sau') where id = pg_temp.v('the3');
do $$ begin
  assert (pg_temp.bg('the3')).buoc_id = pg_temp.v('sx_sau'), 'hệ thống nhảy cột được';
  assert not has_function_privilege('authenticated', 'public.chan_nhay_viec()', 'execute')
     and not has_function_privilege('anon', 'public.chan_nhay_viec()', 'execute'), 'quyền gọi hàm trigger';
end $$;

rollback;
