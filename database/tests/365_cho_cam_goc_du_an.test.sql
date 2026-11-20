-- Kiểm 365 (T-454 K9): chỗ cắm gốc Dự án. Gắn deal vào gốc được; gốc thứ hai → lỗi; gốc khác công ty → lỗi; gốc là chính nó / vòng → lỗi;
-- không quyền → 42501; thẻ kết thúc → lỗi; gỡ gốc cần quyền chốt; trigger chặn cả ghi thẳng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when others then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'lỗi sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
grant execute on function pg_temp.loi(text, text) to authenticated;
create function pg_temp.loi42501(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then return true;
end $$;
grant execute on function pg_temp.loi42501(text) to authenticated;

-- 01 QA quản trị công ty A · 02 QB quản trị công ty B · 03 NV nhân viên A (không chốt) · 04 người ngoài (chỉ ở B, nhân viên)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000065b' || lpad(n::text, 2, '0'))::uuid, 'u65b' || n || '@t.local' from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000065b01', 'h-365b', 'H65b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000065b01', '30000000-0000-0000-0000-000000065b01', 'A65b', 'A65b'),
  ('10000000-0000-0000-0000-000000065b02', '30000000-0000-0000-0000-000000065b01', 'B65b', 'B65b');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000065b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000065b01',
       ('00000000-0000-0000-0000-000000065b' || lpad(n::text, 2, '0'))::uuid, '65b-' || n, '2024-01-01' from generate_series(1, 4) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000065b01', '10000000-0000-0000-0000-000000065b01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065b02', '10000000-0000-0000-0000-000000065b02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065b03', '10000000-0000-0000-0000-000000065b01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000065b04', '10000000-0000-0000-0000-000000065b02', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000065b01' and ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- A: deal d1, d2, d3, gốc g1, g2, thẻ đóng dx ; B: gốc gb
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
do $$ declare k text; begin
  foreach k in array array['d1','d2','d3','g1','g2','dx'] loop
    insert into t values (k, public.tao_ban_ghi('10000000-0000-0000-0000-000000065b01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'T65 ' || k)));
  end loop;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000065b02');
do $$ begin insert into t values ('gb', public.tao_ban_ghi('10000000-0000-0000-0000-000000065b02', pg_temp.v('m_crm'), '{"tieu_de": "T65 gb"}')); end $$;
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('dx');

-- 1. Gắn deal vào gốc 1 được; gán lại cùng gốc không lỗi
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
select public.gan_goc_ban_ghi(pg_temp.v('d1'), pg_temp.v('g1'));
select public.gan_goc_ban_ghi(pg_temp.v('d1'), pg_temp.v('g1'));
reset role;
do $$ begin assert (select goc_id from public.ban_ghi where id = pg_temp.v('d1')) = pg_temp.v('g1'), '365-1: d1 thuộc g1'; end $$;

-- 2. Gắn sang gốc thứ hai → lỗi
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
do $$ begin assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('d1'), pg_temp.v('g2')), 'Thẻ đã thuộc một gốc khác'), '365-2'; end $$;
reset role;
do $$ begin assert (select goc_id from public.ban_ghi where id = pg_temp.v('d1')) = pg_temp.v('g1'), '365-2b: vẫn g1'; end $$;
-- ghi thẳng (không qua hàm) cũng bị trigger chặn
do $$ begin assert pg_temp.loi(format('update public.ban_ghi set goc_id = %L where id = %L', pg_temp.v('g2'), pg_temp.v('d1')), 'Thẻ đã thuộc một gốc khác'), '365-2c: ghi thẳng'; end $$;
do $$ begin assert pg_temp.loi(format('update public.ban_ghi set goc_id = null where id = %L', pg_temp.v('d1')), 'Thẻ đã thuộc một gốc khác'), '365-2d: gỡ thẳng'; end $$;

-- 3. Gốc khác công ty → lỗi (hàm báo rõ; ghi thẳng bị khoá ngoại ghép)
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
do $$ begin assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('d2'), pg_temp.v('gb')), 'không cùng công ty'), '365-3'; end $$;
reset role;
do $$ begin assert pg_temp.loi(format('update public.ban_ghi set goc_id = %L where id = %L', pg_temp.v('gb'), pg_temp.v('d2')), 'ban_ghi_goc_fk'), '365-3b: khoá ghép'; end $$;

-- 4. Chính nó / vòng / hai tầng
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
do $$ begin assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('d2'), pg_temp.v('d2')), 'chính thẻ này'), '365-4a: chính nó'; end $$;
do $$ begin assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('g1'), pg_temp.v('d1')), 'đang là gốc của thẻ khác'), '365-4b: gốc gắn vào con (vòng)'; end $$;
do $$ begin assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('d2'), pg_temp.v('d1')), 'gốc một tầng'), '365-4c: gốc của gốc'; end $$;
reset role;
do $$ begin assert pg_temp.loi(format('update public.ban_ghi set nguon_id = id where id = %L', pg_temp.v('d2')), 'ban_ghi_nguon_khac_chinh_no'), '365-4d: nguồn là chính nó'; end $$;

-- 5. Không quyền → 42501 (người ngoài công ty; nhân viên không chốt không gỡ được)
select pg_temp.la('00000000-0000-0000-0000-000000065b04');
do $$ begin assert pg_temp.loi42501(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('d2'), pg_temp.v('g1'))), '365-5a: người ngoài gán'; end $$;
do $$ begin assert pg_temp.loi42501(format('select public.go_goc_ban_ghi(%L)', pg_temp.v('d1'))), '365-5b: người ngoài gỡ'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000065b03');
do $$ begin assert pg_temp.loi42501(format('select public.go_goc_ban_ghi(%L)', pg_temp.v('d1'))), '365-5c: nhân viên không chốt gỡ'; end $$;
-- client không ghi thẳng bảng
do $$ begin assert pg_temp.loi42501(format('update public.ban_ghi set goc_id = %L where id = %L', pg_temp.v('g1'), pg_temp.v('d2'))), '365-5d: không UPDATE trực tiếp'; end $$;
reset role;
do $$ begin assert not has_function_privilege('authenticated', 'public.kiem_goc_ban_ghi()', 'execute'), '365-5e: hàm trigger nội bộ';
  assert has_function_privilege('authenticated', 'public.gan_goc_ban_ghi(uuid, uuid)', 'execute') and not has_function_privilege('anon', 'public.gan_goc_ban_ghi(uuid, uuid)', 'execute'), '365-5f: EXECUTE'; end $$;

-- 6. Thẻ đã kết thúc → lỗi (gán)
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
do $$ begin assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('dx'), pg_temp.v('g1')), 'đã kết thúc'), '365-6: thẻ kết thúc'; end $$;

-- 7. Gỡ gốc: người có quyền chốt gỡ được, rồi gắn gốc khác được
select public.go_goc_ban_ghi(pg_temp.v('d1'));
select public.gan_goc_ban_ghi(pg_temp.v('d1'), pg_temp.v('g2'));
reset role;
do $$ begin assert (select goc_id from public.ban_ghi where id = pg_temp.v('d1')) = pg_temp.v('g2'), '365-7: d1 sang g2 sau khi gỡ'; end $$;

-- 8. Phải XEM được gốc (sau soát vòng 1): nhân viên A (b03) sửa được thẻ CỦA MÌNH nhưng không xem được gốc của người khác → lỗi như "không cùng công ty"
select pg_temp.la('00000000-0000-0000-0000-000000065b03');
do $$ begin insert into t values ('d_nv', public.tao_ban_ghi('10000000-0000-0000-0000-000000065b01', pg_temp.v('m_crm'), '{"tieu_de": "T65 dnv"}')); end $$;
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('d_nv'), 'sua'), '365-8: giả định — b03 sửa được thẻ của mình';
  assert not public.co_quyen_ban_ghi(pg_temp.v('g2'), 'xem'), '365-8: giả định — b03 không xem được gốc g2 của người khác';
  assert pg_temp.loi(format('select public.gan_goc_ban_ghi(%L, %L)', pg_temp.v('d_nv'), pg_temp.v('g2')), 'Gốc không cùng công ty'), '365-8a: gắn vào gốc không xem được';
end $$;
reset role;
do $$ begin assert (select goc_id from public.ban_ghi where id = pg_temp.v('d_nv')) is null, '365-8b: không gắn'; end $$;
-- gốc xem được thì vẫn gắn được (b01 quản trị: xem mọi thẻ)
select pg_temp.la('00000000-0000-0000-0000-000000065b01');
select public.gan_goc_ban_ghi(pg_temp.v('d_nv'), pg_temp.v('g2'));
reset role;
do $$ begin assert (select goc_id from public.ban_ghi where id = pg_temp.v('d_nv')) = pg_temp.v('g2'), '365-8c: gốc xem được thì gắn được'; end $$;

rollback;
