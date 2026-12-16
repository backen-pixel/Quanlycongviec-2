-- Kiểm 487: đề nghị đổi hạn chờ quá 24 giờ → báo quản lý (cùng công ty) của người duyệt, một lần; người duyệt đã nghỉ vẫn tìm được quản lý;
--   quản lý ở công ty khác không nhận; deal không người giữ chỉ quản trị HST xem, đúng công ty.
--   01 QT · 02 SALE (đã nghỉ, quản lý = 03) · 03 QL · 04 SALE2 (quản lý = 05) · 05 QL2 (chỉ ở công ty B) · 06 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004870' || x)::uuid, 'u487' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000487a01', 'h-487', 'H487'), ('30000000-0000-0000-0000-000000487a02', 'h-487x', 'H487X');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000487c01', '30000000-0000-0000-0000-000000487a01', 'a487', 'A 487'),
  ('10000000-0000-0000-0000-000000487c02', '30000000-0000-0000-0000-000000487a01', 'b487', 'B 487'),
  ('10000000-0000-0000-0000-000000487c03', '30000000-0000-0000-0000-000000487a02', 'x487', 'X 487');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000004870' || x)::uuid,
  case when x = '06' then '30000000-0000-0000-0000-000000487a02' else '30000000-0000-0000-0000-000000487a01' end::uuid,
  ('00000000-0000-0000-0000-0000004870' || x)::uuid, 'NV 487-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000487001', '10000000-0000-0000-0000-000000487c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000487003', '10000000-0000-0000-0000-000000487c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000487005', '10000000-0000-0000-0000-000000487c02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000487006', '10000000-0000-0000-0000-000000487c03', 'quan_tri', '2024-01-01', null);
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay, quan_ly_id) values
  ('20000000-0000-0000-0000-000000487002', '10000000-0000-0000-0000-000000487c01', 'nhan_vien', '2024-01-01', current_date - 1, '20000000-0000-0000-0000-000000487003'),
  ('20000000-0000-0000-0000-000000487004', '10000000-0000-0000-0000-000000487c01', 'nhan_vien', '2024-01-01', null, '20000000-0000-0000-0000-000000487005');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000487a01', '20000000-0000-0000-0000-000000487001');
-- SALE đã nghỉ (ca 3)
update public.nhan_vien set trang_thai = 'nghi_viec', ngay_nghi = current_date - 1 where id = '20000000-0000-0000-0000-000000487002';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000487c01'), ('x_ct', '10000000-0000-0000-0000-000000487c03'),
  ('sale', '20000000-0000-0000-0000-000000487002'), ('ql', '20000000-0000-0000-0000-000000487003'), ('sale2', '20000000-0000-0000-0000-000000487004'),
  ('ql2', '20000000-0000-0000-0000-000000487005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000487a01' and ma = 'crm';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'l1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai = 'bat_dau' and dang_hoat_dong;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000487b01', '30000000-0000-0000-0000-000000487a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal của Sale nghỉ', pg_temp.v('sale'), pg_temp.v('sale')),
  ('50000000-0000-0000-0000-000000487b02', '30000000-0000-0000-0000-000000487a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal của Sale2', pg_temp.v('sale2'), pg_temp.v('sale2')),
  ('50000000-0000-0000-0000-000000487b03', '30000000-0000-0000-0000-000000487a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d1'), 3, 'Deal chưa giao', null, pg_temp.v('sale2')),
  ('50000000-0000-0000-0000-000000487b04', '30000000-0000-0000-0000-000000487a01', pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('l1'), 4, 'Lead chưa giao', null, pg_temp.v('sale2'));
insert into t values ('deal1', '50000000-0000-0000-0000-000000487b01'), ('deal2', '50000000-0000-0000-0000-000000487b02'), ('deal3', '50000000-0000-0000-0000-000000487b03');
insert into public.de_nghi_doi_han (id, he_sinh_thai_id, ban_ghi_id, loai, han_cu, han_moi, ly_do, ben_tre, nguoi_gui, tao_luc) values
  ('60000000-0000-0000-0000-000000487e01', '30000000-0000-0000-0000-000000487a01', pg_temp.v('deal1'), 'ngay_lap', '2027-01-17', '2027-01-19', 'Thiếu ván', 'noi_bo', pg_temp.v('ql2'), now() - interval '25 hours'),
  ('60000000-0000-0000-0000-000000487e02', '30000000-0000-0000-0000-000000487a01', pg_temp.v('deal2'), 'ngay_lap', '2027-01-18', '2027-01-20', 'Thiếu ván', 'noi_bo', pg_temp.v('ql'), now() - interval '30 hours');
insert into public.de_nghi_doi_han (he_sinh_thai_id, ban_ghi_id, loai, han_cu, han_moi, ly_do, ben_tre, nguoi_gui, tao_luc) values
  ('30000000-0000-0000-0000-000000487a01', pg_temp.v('deal3'), 'ngay_lap', '2027-01-18', '2027-01-21', 'Mới gửi', 'noi_bo', pg_temp.v('ql'), now() - interval '2 hours');

-- ── Thợ chạy nền: chỉ đề nghị > 24 giờ có quản lý cùng công ty; chạy lại không báo trùng ──
do $$ declare n int; begin
  n := public.nhac_de_nghi_cho();
  assert n = 1, 'một đề nghị được báo, có ' || n;
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('ql') and ban_ghi_id = pg_temp.v('deal1')
          and noi_dung = 'Có cập nhật mới ở [CRM — Kinh doanh #1]') = 1,   -- PII-4: quản lý không xem được thẻ → chỉ mã (kỳ vọng cũ: "Báo quản lý: đề nghị dời ngày lắp … chờ NV 487-02 duyệt quá 24 giờ…")
    'quản lý của Sale đã nghỉ nhận tin: ' || coalesce((select string_agg(noi_dung, ' | ') from public.thong_bao where nhan_vien_id = pg_temp.v('ql')), '');
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('ql2')), 'quản lý ở công ty khác không nhận';
  assert (select leo_thang_luc is not null from public.de_nghi_doi_han where id = '60000000-0000-0000-0000-000000487e01'), 'đánh dấu đã báo';
  assert public.nhac_de_nghi_cho() = 0, 'không báo lần hai';
  assert not has_function_privilege('authenticated', 'public.nhac_de_nghi_cho()', 'execute')
     and not has_function_privilege('anon', 'public.nhac_de_nghi_cho()', 'execute')
     and has_function_privilege('service_role', 'public.nhac_de_nghi_cho()', 'execute')
     and not has_function_privilege('anon', 'public.deal_khong_nguoi_giu(uuid)', 'execute'), 'quyền gọi hàm';
end $$;

-- ── Deal không người giữ: QT thấy deal của Sale đã nghỉ + deal chưa giao (không lead, không deal có người) ──
select pg_temp.la('00000000-0000-0000-0000-000000487001');
do $$ begin
  assert (select count(*) from public.deal_khong_nguoi_giu(pg_temp.v('a'))) = 2, 'hai deal: ' || (select string_agg(tieu_de, ', ') from public.deal_khong_nguoi_giu(pg_temp.v('a')));
  assert exists (select 1 from public.deal_khong_nguoi_giu(pg_temp.v('a')) x where x.id = pg_temp.v('deal1') and x.ly_do = 'nghi_viec' and x.phu_trach = 'NV 487-02' and x.de_nghi_cho = 1),
    'deal Sale nghỉ, có 1 đề nghị chờ';
  assert exists (select 1 from public.deal_khong_nguoi_giu(pg_temp.v('a')) x where x.id = pg_temp.v('deal3') and x.ly_do = 'chua_giao'), 'deal chưa giao';
  assert pg_temp.loi(format('select public.deal_khong_nguoi_giu(%L)', pg_temp.v('x_ct'))) is not null, 'QT không xem công ty HST khác';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000487003');
do $$ begin
  assert pg_temp.loi(format('select public.deal_khong_nguoi_giu(%L)', pg_temp.v('a'))) is not null, 'quản lý (không quản trị) không xem';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000487006');
do $$ begin
  assert pg_temp.loi(format('select public.deal_khong_nguoi_giu(%L)', pg_temp.v('a'))) is not null, 'X (HST khác) không xem';
end $$;

rollback;
