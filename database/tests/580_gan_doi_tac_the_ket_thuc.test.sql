-- Kiểm 580 (B7-R), phần khách: trigger chan_doi_khach_the_ket_thuc — thẻ đã thắng / huỷ không đổi / gỡ khách được (gan_doi_tac của pkmax-bit 282 không tự kiểm); gop_doi_tac (nhóm C) vẫn gộp được thẻ đã kết thúc. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 'ok' nếu chạy được; 'quyen:<msg>' nếu 42501; 'nghiep_vu:<msg>' nếu luật nghiệp vụ (raise thường)
create function pg_temp.thu(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return 'ok';
exception when insufficient_privilege then return 'quyen:' || sqlerrm;
          when raise_exception then return 'nghiep_vu:' || sqlerrm; end $$;

-- 01 QB quản trị B (có crm.sua) · 02 NV nhân viên B không dính thẻ (crm.sua phạm vi bản thân → không sửa được thẻ của người khác) · 03 NT nhân viên B (người tham gia)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000052c' || lpad(n::text, 2, '0'))::uuid, 'u52c' || n || '@t.local' from generate_series(1, 3) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000052c01', 'h-352c', 'H52c');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000052e02', '30000000-0000-0000-0000-000000052c01', 'B52c', 'B52c');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000052e02', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000052c01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000052c' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000052c01',
       ('00000000-0000-0000-0000-000000052c' || lpad(n::text, 2, '0'))::uuid, '52c-' || n, '2024-01-01' from generate_series(1, 3) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000052c01', '10000000-0000-0000-0000-000000052e02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052c02', '10000000-0000-0000-0000-000000052e02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000052c03', '10000000-0000-0000-0000-000000052e02', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000052c01' and ma = 'crm';
insert into t select 'dau', id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'bat_dau' order by thu_tu limit 1;
insert into t select 'thang', id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'thang' order by thu_tu limit 1;
insert into t select 'huy', id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'huy' order by thu_tu limit 1;
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, nguon, tao_boi) values
  ('50000000-0000-0000-0000-000000052c01', '30000000-0000-0000-0000-000000052c01', '10000000-0000-0000-0000-000000052e02', 'Khách X', 'nhap_tay', '20000000-0000-0000-0000-000000052c01'),
  ('50000000-0000-0000-0000-000000052c02', '30000000-0000-0000-0000-000000052c01', '10000000-0000-0000-0000-000000052e02', 'Khách Y', 'nhap_tay', '20000000-0000-0000-0000-000000052c01');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
select ('60000000-0000-0000-0000-000000052c0' || n)::uuid, '30000000-0000-0000-0000-000000052c01', '10000000-0000-0000-0000-000000052e02',
       (select v from t where k = 'crm'), (select v from t where k = 'dau'), n, 'Thẻ 52c-' || n, '50000000-0000-0000-0000-000000052c01'
from generate_series(1, 3) n;   -- 1 đang mở · 2 sẽ thắng · 3 sẽ huỷ
-- ── thẻ 2 thắng, thẻ 3 huỷ (đặt như chuyen_buoc: buoc + ket_thuc_luc) ──
update public.ban_ghi set buoc_id = (select v from t where k = 'thang'), ket_thuc_luc = now() where id = '60000000-0000-0000-0000-000000052c02';
update public.ban_ghi set buoc_id = (select v from t where k = 'huy'), ket_thuc_luc = now() where id = '60000000-0000-0000-0000-000000052c03';
insert into public.ban_ghi_nguoi values ('60000000-0000-0000-0000-000000052c02', '20000000-0000-0000-0000-000000052c03', 'tham_gia'),
                                        ('60000000-0000-0000-0000-000000052c03', '20000000-0000-0000-0000-000000052c03', 'tham_gia');

-- ── người có quyền: bị chặn bởi luật "đã kết thúc" ──
select pg_temp.la('00000000-0000-0000-0000-000000052c01');
do $$ declare s text; i int; begin
  for i in 2..3 loop
    s := pg_temp.thu(format('select public.gan_doi_tac(%L, %L)', '60000000-0000-0000-0000-00000005' || '2c0' || i, '50000000-0000-0000-0000-000000052c02'));
    assert s = 'nghiep_vu:Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa', 'B7-R: gan_doi_tac trên thẻ ' || i || ' kết thúc: ' || s;
    s := pg_temp.thu(format('select public.gan_doi_tac(%L, null)', '60000000-0000-0000-0000-00000005' || '2c0' || i));
    assert s = 'nghiep_vu:Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa', 'B7-R: gỡ khách trên thẻ ' || i || ' kết thúc: ' || s;
  end loop;
end $$;
reset role;
do $$ begin
  assert (select doi_tac_id from public.ban_ghi where id = '60000000-0000-0000-0000-000000052c02') = '50000000-0000-0000-0000-000000052c01', 'thẻ thắng giữ nguyên khách';
end $$;
-- gop_doi_tac (nhóm C): thẻ 2 đã thắng, đang giữ khách 01 → gộp 01 vào 02 vẫn được (dấu giao dịch miễn trigger), thẻ vẫn kết thúc
update public.doi_tac set sdt = '0900000052' where id in ('50000000-0000-0000-0000-000000052c01', '50000000-0000-0000-0000-000000052c02');   -- khách giữ phải có SĐT (luật gộp)
select pg_temp.la('00000000-0000-0000-0000-000000052c01');
do $$ begin
  perform public.gop_doi_tac('50000000-0000-0000-0000-000000052c02', array['50000000-0000-0000-0000-000000052c01']::uuid[]);
end $$;
reset role;
do $$ begin
  assert (select doi_tac_id from public.ban_ghi where id = '60000000-0000-0000-0000-000000052c02') = '50000000-0000-0000-0000-000000052c02', 'gop_doi_tac: thẻ đã thắng trỏ về khách giữ';
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = '60000000-0000-0000-0000-000000052c02'), 'thẻ vẫn kết thúc sau khi gộp';
  assert not exists (select 1 from public._cho_doi_khach_the_ket_thuc), 'dấu giao dịch đã xoá sau gộp';
end $$;
rollback;
