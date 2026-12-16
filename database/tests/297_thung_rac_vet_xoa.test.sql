-- Kiểm 297: (C1) thùng rác chỉ quản trị HST xem, đúng HST, lọc module / tìm, khôi phục thì ra khỏi thùng rác; HST khác không thấy;
--   (C2) xoá việc, xoá tệp ghi nhật ký kèm tên, hiện trên dòng thời gian thẻ; (C3) đóng việc còn mở: chỉ thẻ đã kết thúc, bắt lý do,
--   chỉ việc đã chọn, người không có quyền sửa bị chặn, dòng thời gian ghi "đóng N việc". ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE (phụ trách) · 03 NV khác (không phụ trách) · 04 QT của HST khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002970' || x)::uuid, 'u297' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000297a01', 'h-297', 'H297'), ('30000000-0000-0000-0000-000000297a02', 'h-297b', 'H297B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000297c01', '30000000-0000-0000-0000-000000297a01', 'ban297', 'Bán 297'),
  ('10000000-0000-0000-0000-000000297c02', '30000000-0000-0000-0000-000000297a02', 'khac297', 'Khác 297');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000297c01'::uuid, '30000000-0000-0000-0000-000000297a01'::uuid),
  ('10000000-0000-0000-0000-000000297c02'::uuid, '30000000-0000-0000-0000-000000297a02'::uuid)) v(c, h)
where k.he_sinh_thai_id = v.h and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002970' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000297a02' else '30000000-0000-0000-0000-000000297a01' end::uuid,
       ('00000000-0000-0000-0000-0000002970' || x)::uuid, 'NV 297-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000297001', '10000000-0000-0000-0000-000000297c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000297002', '10000000-0000-0000-0000-000000297c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000297003', '10000000-0000-0000-0000-000000297c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000297004', '10000000-0000-0000-0000-000000297c02', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000297a01', '20000000-0000-0000-0000-000000297001'), ('30000000-0000-0000-0000-000000297a02', '20000000-0000-0000-0000-000000297004');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000297a01' and ma = 'crm';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'k1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'khach' and dang_hoat_dong order by thu_tu limit 1;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
select ('50000000-0000-0000-0000-000000297b0' || n)::uuid, '30000000-0000-0000-0000-000000297a01', '10000000-0000-0000-0000-000000297c01', pg_temp.v('crm'), pg_temp.v('d1'), n,
       'Thẻ 297-' || n, '20000000-0000-0000-0000-000000297002', '20000000-0000-0000-0000-000000297002' from generate_series(1, 2) n;
insert into t values ('the1', '50000000-0000-0000-0000-000000297b01'), ('the2', '50000000-0000-0000-0000-000000297b02');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de) values
  ('60000000-0000-0000-0000-000000297e01', pg_temp.v('the1'), 'Báo giá'), ('60000000-0000-0000-0000-000000297e02', pg_temp.v('the1'), 'Hợp đồng'),
  ('60000000-0000-0000-0000-000000297e03', pg_temp.v('the1'), 'Cọc'), ('60000000-0000-0000-0000-000000297e04', pg_temp.v('the1'), 'Đặt kính ốp');
insert into public.ban_ghi_tep (id, ban_ghi_id, ten, duong, loai, co) values ('70000000-0000-0000-0000-000000297f01', pg_temp.v('the1'), 'ban-ve.pdf', pg_temp.v('the1') || '/x/ban-ve.pdf', 'application/pdf', 10);

-- ── C2. Vết xoá ──
select pg_temp.la('00000000-0000-0000-0000-000000297002');
do $$ begin
  perform public.xoa_viec_ban_ghi('60000000-0000-0000-0000-000000297e04');
  perform public.xoa_tep_ban_ghi('70000000-0000-0000-0000-000000297f01');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000297001');
do $$ declare v jsonb := public.chi_tiet_ban_ghi(pg_temp.v('the1')) -> 'dong_thoi_gian'; begin
  assert exists (select 1 from jsonb_array_elements(v) x where x ->> 'loai' = 'xoa_viec' and x ->> 'ten' = 'Đặt kính ốp' and x ->> 'nguoi' = 'NV 297-02'), 'dòng thời gian: xoá việc ' || v::text;
  assert exists (select 1 from jsonb_array_elements(v) x where x ->> 'loai' = 'xoa_tep' and x ->> 'ten' = 'ban-ve.pdf'), 'dòng thời gian: xoá tệp';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang in ('ban_ghi_viec', 'ban_ghi_tep') and hanh_dong = 'DELETE' and ban_ghi_id = pg_temp.v('the1')::text
          and cong_ty_id = '10000000-0000-0000-0000-000000297c01') = 2, 'nhật ký có công ty';
end $$;

-- ── C3. Đóng việc còn mở ──
select pg_temp.la('00000000-0000-0000-0000-000000297002');
do $$ begin
  assert pg_temp.loi(format('select public.dong_viec_con_mo(%L, %L, %L)', pg_temp.v('the1'), array['60000000-0000-0000-0000-000000297e01']::uuid[], 'Đơn xong'))
    = 'Thẻ chưa kết thúc — làm xong từng việc như thường', 'thẻ chưa kết thúc';
end $$;
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('k1'), ket_thuc_luc = now() where id = pg_temp.v('the1');
select pg_temp.la('00000000-0000-0000-0000-000000297003');
do $$ begin
  assert pg_temp.loi(format('select public.dong_viec_con_mo(%L, %L, %L)', pg_temp.v('the1'), array['60000000-0000-0000-0000-000000297e01']::uuid[], 'Đơn xong'))
    like 'Không có quyền sửa%', 'NV không phụ trách bị chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000297002');
do $$ begin
  assert pg_temp.loi(format('select public.dong_viec_con_mo(%L, %L, %L)', pg_temp.v('the1'), array['60000000-0000-0000-0000-000000297e01']::uuid[], ' ')) = 'Ghi lý do đóng việc', 'bắt lý do';
  assert pg_temp.loi(format('select public.dong_viec_con_mo(%L, %L, %L)', pg_temp.v('the1'), '{}'::uuid[], 'Đơn xong')) = 'Chưa chọn việc nào', 'phải chọn';
  assert public.dong_viec_con_mo(pg_temp.v('the1'), array['60000000-0000-0000-0000-000000297e01', '60000000-0000-0000-0000-000000297e02']::uuid[], 'Đơn đã hoàn thành') = 2, 'đóng 2 việc đã chọn';
end $$;
reset role;
do $$ begin
  assert (select xong_luc is null from public.ban_ghi_viec where id = '60000000-0000-0000-0000-000000297e03'), 'việc không chọn vẫn mở';
  assert (select ket_qua from public.ban_ghi_viec where id = '60000000-0000-0000-0000-000000297e01') = 'Đóng khi thẻ kết thúc: Đơn đã hoàn thành', 'kết quả ghi lý do';
  assert (select xong_boi from public.ban_ghi_viec where id = '60000000-0000-0000-0000-000000297e02') = '20000000-0000-0000-0000-000000297002', 'người đóng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000297002');
do $$ declare v jsonb := public.chi_tiet_ban_ghi(pg_temp.v('the1')) -> 'dong_thoi_gian'; begin
  assert exists (select 1 from jsonb_array_elements(v) x where x ->> 'loai' = 'dong_viec' and (x ->> 'so')::int = 2 and x ->> 'ly_do' = 'Đơn đã hoàn thành'), 'dòng thời gian: đóng 2 việc';
end $$;

-- ── C1. Thùng rác ──
select pg_temp.la('00000000-0000-0000-0000-000000297001');
do $$ begin perform public.xoa_the(pg_temp.v('the2'), 'Khách trùng'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000297002');
do $$ begin
  assert pg_temp.loi('select public.ds_the_da_xoa()') like 'Chỉ quản trị hệ sinh thái%', 'nhân viên không xem thùng rác';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000297004');
do $$ begin assert public.ds_the_da_xoa() = '[]'::jsonb, 'quản trị HST khác không thấy'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000297001');
do $$ declare v jsonb := public.ds_the_da_xoa(); begin
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'id' = pg_temp.v('the2')::text and v -> 0 ->> 'ly_do_xoa' = 'Khách trùng'
     and v -> 0 ->> 'nguoi_xoa' = 'NV 297-01' and v -> 0 ->> 'module_ma' = 'crm', 'thùng rác: ' || v::text;
  assert jsonb_array_length(public.ds_the_da_xoa('san_xuat')) = 0, 'lọc module';
  assert jsonb_array_length(public.ds_the_da_xoa(null, 'trùng')) = 1 and jsonb_array_length(public.ds_the_da_xoa(null, 'không có')) = 0, 'tìm theo lý do';
  perform public.khoi_phuc_the(pg_temp.v('the2'));
  assert public.ds_the_da_xoa() = '[]'::jsonb, 'khôi phục thì ra khỏi thùng rác';
end $$;

rollback;
