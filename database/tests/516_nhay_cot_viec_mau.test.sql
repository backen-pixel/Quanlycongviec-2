-- Kiểm 516 (vá C2): Lead kéo thẳng vào giữa Deal phải qua mẫu việc chặn của bộ Deal sẽ gắn (485 chỉ thấy việc đã có).
--   01 QT · 02 SALE · 03 X (HST khác). Đường hệ thống không chặn. ROLLBACK.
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

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005160' || x)::uuid, 'u516' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000516a01', 'h-516', 'H516'), ('30000000-0000-0000-0000-000000516a02', 'h-516x', 'H516X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000516c01', '30000000-0000-0000-0000-000000516a01', 'ban516', 'Bán 516'),
  ('10000000-0000-0000-0000-000000516c03', '30000000-0000-0000-0000-000000516a02', 'x516', 'X 516');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005160' || x)::uuid,
  case when x = '03' then '30000000-0000-0000-0000-000000516a02' else '30000000-0000-0000-0000-000000516a01' end::uuid,
  ('00000000-0000-0000-0000-0000005160' || x)::uuid, 'NV 516-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000516001', '10000000-0000-0000-0000-000000516c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000516002', '10000000-0000-0000-0000-000000516c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000516003', '10000000-0000-0000-0000-000000516c03', 'quan_tri', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000516c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000516a01' and ma = 'crm';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
-- Deal: d1 (sẵn có) → d2 "Khảo sát chi tiết" → d3 "Ký hợp đồng"
update public.module_buoc set thu_tu = thu_tu * 10 where pipeline_id = pg_temp.v('pl');
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'l1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'bat_dau' and dang_hoat_dong;
insert into public.module_buoc (id, module_id, he_sinh_thai_id, pipeline_id, ten, loai, thu_tu, nhom, ma_chuan) values
  ('70000000-0000-0000-0000-000000516f02', pg_temp.v('crm'), '30000000-0000-0000-0000-000000516a01', pg_temp.v('pl'), 'Khảo sát chi tiết', 'thuong',
   (select thu_tu + 3 from public.module_buoc where id = pg_temp.v('d1')), 'deal', 'b516a'),
  ('70000000-0000-0000-0000-000000516f03', pg_temp.v('crm'), '30000000-0000-0000-0000-000000516a01', pg_temp.v('pl'), 'Ký hợp đồng', 'thuong',
   (select thu_tu + 6 from public.module_buoc where id = pg_temp.v('d1')), 'deal', 'b516b');
insert into t values ('d2', '70000000-0000-0000-0000-000000516f02'), ('d3', '70000000-0000-0000-0000-000000516f03');
-- bộ Deal mặc định (dùng chung) có mẫu việc chặn ở d2
insert into public.module_viec_bo (module_id, he_sinh_thai_id, loai, ten, mac_dinh)
select pg_temp.v('crm'), '30000000-0000-0000-0000-000000516a01', 'deal', 'Bộ Deal 516', true
where not exists (select 1 from public.module_viec_bo where module_id = pg_temp.v('crm') and loai = 'deal' and mac_dinh and cong_ty_id is null);
insert into t select 'bo', id from public.module_viec_bo where module_id = pg_temp.v('crm') and loai = 'deal' and mac_dinh and cong_ty_id is null;
insert into public.module_viec_mau (module_id, he_sinh_thai_id, bo_id, ma_chuan, tieu_de, chan_chuyen, thu_tu) values
  (pg_temp.v('crm'), '30000000-0000-0000-0000-000000516a01', pg_temp.v('bo'), 'b516a', 'Khảo sát đo đạc (mẫu)', true, 1);
-- ba lead ở cột Lead đầu
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
select ('50000000-0000-0000-0000-000000516b0' || n)::uuid, '30000000-0000-0000-0000-000000516a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('l1'), n,
  'Lead 516-' || n, '20000000-0000-0000-0000-000000516002', '20000000-0000-0000-0000-000000516002'
from generate_series(1, 3) n;
insert into t values ('lead', '50000000-0000-0000-0000-000000516b01'), ('lead2', '50000000-0000-0000-0000-000000516b02'),
  ('lead3', '50000000-0000-0000-0000-000000516b03');

do $$ begin
  assert public.bo_tu_dong(pg_temp.v('lead'), 'deal') = pg_temp.v('bo'), 'bộ Deal sẽ gắn là bộ có mẫu chặn';
  assert not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id
    where g.ban_ghi_id = pg_temp.v('lead') and x.loai = 'deal'), 'Lead chưa gắn bộ Deal';
end $$;

-- ── C2: SALE kéo Lead thẳng sang d3 → chặn (mẫu chặn ở d2 bị bỏ qua); thẻ đứng yên, không sinh việc kẹt ──
select pg_temp.la('00000000-0000-0000-0000-000000516002');
do $$ declare e text; begin
  e := pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('lead'), pg_temp.v('d3')));
  assert e = 'Chưa chuyển được sang "Ký hợp đồng": đi qua giai đoạn "Khảo sát chi tiết" trước — còn việc "Khảo sát đo đạc (mẫu)" phải làm xong',
    'Lead nhảy vào giữa Deal phải bị chặn: ' || coalesce(e, 'lọt');
  assert (pg_temp.bg('lead')).buoc_id = pg_temp.v('l1'), 'Lead đứng yên';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('lead') and cho_giai_doan and xong_luc is null and ma_chuan = 'b516a'),
    'không sinh việc kẹt ở giai đoạn đã qua';
end $$;

-- ── Đi đúng đường: Lead → d1 được (không cột Deal nào bị bỏ qua); d1 → d3 bị 485 chặn bằng việc đã sinh; d1 → d2 được ──
select pg_temp.la('00000000-0000-0000-0000-000000516002');
do $$ begin
  perform public.chuyen_buoc(pg_temp.v('lead2'), pg_temp.v('d1'));
  assert (pg_temp.bg('lead2')).buoc_id = pg_temp.v('d1'), 'Lead vào cột Deal đầu được';
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('lead2'), pg_temp.v('d3')))
    = 'Chưa chuyển được sang "Ký hợp đồng": cần làm xong việc "Khảo sát đo đạc (mẫu)" (của giai đoạn bị bỏ qua)', 'đã là Deal: chặn như 485';
  perform public.chuyen_buoc(pg_temp.v('lead2'), pg_temp.v('d2'));
  assert (pg_temp.bg('lead2')).buoc_id = pg_temp.v('d2'), 'đi từng cột được';
end $$;

-- ── X (HST khác) không chuyển ──
select pg_temp.la('00000000-0000-0000-0000-000000516003');
do $$ begin
  assert pg_temp.loi(format('select public.chuyen_buoc(%L, %L)', pg_temp.v('lead'), pg_temp.v('d1'))) like 'Không có quyền%', 'X không chuyển';
end $$;

-- ── Đường hệ thống (không đăng nhập) không bị chặn ──
reset role;
select pg_temp.he_thong();
update public.ban_ghi set buoc_id = pg_temp.v('d3') where id = pg_temp.v('lead3');
do $$ begin
  assert (pg_temp.bg('lead3')).buoc_id = pg_temp.v('d3'), 'hệ thống nhảy Lead → giữa Deal được';
  assert not has_function_privilege('authenticated', 'public.chan_nhay_viec()', 'execute')
     and not has_function_privilege('anon', 'public.chan_nhay_viec()', 'execute'), 'quyền gọi hàm trigger';
end $$;

rollback;
