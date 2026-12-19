-- Kiểm 270: ds_cong_ty_xuong trả cột Sản xuất + số ngày trước lắp của từng xưởng; hành trình deal có ngày lắp / giao, tiếp nhận. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 SALE (nhân viên công ty bán, phụ trách deal) · 02 QĐ (quản đốc xưởng)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002700' || x)::uuid, 'u270' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000270a01', 'h-270', 'H270');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000270c01', '30000000-0000-0000-0000-000000270a01', 'ban270', 'Bán 270'),
  ('10000000-0000-0000-0000-000000270c02', '30000000-0000-0000-0000-000000270a01', 'xuong270', 'Xưởng 270');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000270c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000270c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000270a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002700' || x)::uuid, '30000000-0000-0000-0000-000000270a01', ('00000000-0000-0000-0000-0000002700' || x)::uuid, 'NV 270-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000270001', '10000000-0000-0000-0000-000000270c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000270002', '10000000-0000-0000-0000-000000270c02', 'quan_doc_xuong', '2024-01-01', null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000270c01'), ('xuong', '10000000-0000-0000-0000-000000270c02');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000270a01' and ma = 'crm';
insert into t select 'sx', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000270a01' and ma = 'san_xuat';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- 279: deal thử coi như đã chốt (cột có cờ Bàn giao Sản xuất)
insert into t select 'sx1', id from public.module_buoc where module_id = pg_temp.v('sx') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('sx') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('sx');
update public.module_buoc set so_ngay_truoc_lap = 10 where id = pg_temp.v('sx1');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000270b01', '30000000-0000-0000-0000-000000270a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp 270',
   '20000000-0000-0000-0000-000000270001', '20000000-0000-0000-0000-000000270001');
insert into t values ('deal', '50000000-0000-0000-0000-000000270b01');

select pg_temp.la('00000000-0000-0000-0000-000000270001');
do $$ declare v jsonb; x jsonb; v_sx uuid; begin
  v := public.ds_cong_ty_xuong(pg_temp.v('deal'));
  x := (select e from jsonb_array_elements(v -> 'cong_ty') e where e ->> 'id' = pg_temp.v('xuong')::text);
  assert x is not null and jsonb_array_length(x -> 'buoc') > 1, 'xưởng có danh sách cột: ' || coalesce(x::text, 'null');
  assert x -> 'buoc' -> 0 ->> 'loai' = 'bat_dau' and (x -> 'buoc' -> 0 ->> 'so_ngay_truoc_lap')::int = 10, 'cột đầu = bắt đầu, lắp − 10';
  assert not exists (select 1 from jsonb_array_elements(x -> 'buoc') e where e ->> 'loai' = 'huy'), 'không có cột huỷ';
  assert v ? 'truong' and v ? 'ngay_lap' and v ? 'co_san_xuat', 'giữ các khoá cũ';

  v_sx := public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-05-20',
            'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  -- 279/280: bàn giao còn tạo thẻ lịch hẹn nối vào deal (cùng thời điểm) — lấy đúng thẻ Sản xuất, không dựa thứ tự
  select e into x from jsonb_array_elements(public.hanh_trinh_ban_ghi(pg_temp.v('deal')) -> 'the') e where e ->> 'module_ma' = 'san_xuat';
  assert x ->> 'id' = v_sx::text and x ->> 'module_ma' = 'san_xuat', 'hành trình có thẻ SX';
  assert x ->> 'ngay_lap' = '2027-05-20' and x ->> 'cong_ty_id' = pg_temp.v('xuong')::text and x ? 'tiep_nhan_luc' and x ->> 'tiep_nhan_luc' is null
     and x ? 'ngay_giao', 'tóm tắt có ngày lắp, công ty, tiếp nhận, ngày giao: ' || x::text;
end $$;

rollback;
