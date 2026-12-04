-- Kiểm 521 (soát Sản xuất CHẶN-2): đơn mua NHÁP có vật tư chuyển "tạm dừng" (deal sang huỷ — 468) không gửi được cho nhà cung cấp;
--   deal mở lại (vật tư về "chờ mua") thì gửi được như thường. Trước 521 (--max 520): mục 2 lỗi (đơn gửi được, sang da_gui). ROLLBACK.
--   Deal và xưởng CÙNG công ty (468 chỉ khoá thẻ cùng công ty).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (người mua: duyệt đơn mua) · 02 SALE · 03 QĐ xưởng
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005210' || x)::uuid, 'u521' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000521a01', 'h-521', 'H521');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000521c01', '30000000-0000-0000-0000-000000521a01', 'ban521', 'Bán + xưởng 521');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000521c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000521a01' and k.ma in ('kinh_doanh', 'san_xuat') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005210' || x)::uuid, '30000000-0000-0000-0000-000000521a01', ('00000000-0000-0000-0000-0000005210' || x)::uuid, 'NV 521-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000521001', '10000000-0000-0000-0000-000000521c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000521002', '10000000-0000-0000-0000-000000521c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000521003', '10000000-0000-0000-0000-000000521c01', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.tt(k text) returns text language sql security definer as $$
  select coalesce((select trang_thai from public.yeu_cau_vat_tu where id = pg_temp.v(k)), (select trang_thai from public.don_mua where id = pg_temp.v(k))) $$;
grant execute on function pg_temp.tt(text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000521a01'), ('ct', '10000000-0000-0000-0000-000000521c01'),
  ('qt', '20000000-0000-0000-0000-000000521001'), ('sale', '20000000-0000-0000-0000-000000521002'), ('qd', '20000000-0000-0000-0000-000000521003');
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_huy', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('ct'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc)
values (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal 521', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Deal 521';

select pg_temp.la('00000000-0000-0000-0000-000000521002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('ct'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, ten, so_luong, nguoi_tao)
values (pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('sx'), 'Đá thạch anh 521', 2, pg_temp.v('sale'));
insert into t select 'yc', id from public.yeu_cau_vat_tu where ten = 'Đá thạch anh 521';
insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten) values (pg_temp.v('hst'), pg_temp.v('ct'), 'NCC 521');
insert into t select 'ncc', id from public.nha_cung_cap where ten = 'NCC 521';

-- ── 1. Người mua lập đơn NHÁP gồm đá của thẻ ──
select pg_temp.la('00000000-0000-0000-0000-000000521001');
do $$ begin
  insert into t values ('dm', public.luu_don_mua(pg_temp.v('ct'), null, jsonb_build_object('ncc_id', pg_temp.v('ncc'), 'ngay_hen_giao', pg_temp.ngay(5),
    'dong', jsonb_build_array(jsonb_build_object('ten', 'Đá thạch anh', 'so_luong', 2, 'don_gia', 3000000, 'yeu_cau_id', pg_temp.v('yc'))))));
end $$;

-- ── 2. Khách huỷ: deal sang huỷ → vật tư "tạm dừng"; gửi đơn nháp bị chặn ──
reset role;
update public.ban_ghi set buoc_id = pg_temp.v('d_huy') where id = pg_temp.v('deal');
do $$ begin assert pg_temp.tt('yc') = 'tam_dung', 'deal huỷ → vật tư tạm dừng (468): ' || pg_temp.tt('yc'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000521001');
do $$ declare e text := pg_temp.loi(format('select public.doi_trang_thai_don_mua(%L, %L)', pg_temp.v('dm'), 'da_gui')); begin
  assert e like 'Đơn có vật tư không còn chờ mua%Đá thạch anh 521%', 'gửi đơn có vật tư tạm dừng phải bị chặn — trước 521: ' || coalesce(e, 'GỬI ĐƯỢC');
end $$;
reset role;
do $$ begin
  assert pg_temp.tt('dm') = 'nhap' and pg_temp.tt('yc') = 'tam_dung', 'đơn vẫn nháp, vật tư vẫn tạm dừng';
end $$;

-- ── 3. Deal mở lại (lùi cột cần lý do — 486) → vật tư "chờ mua" → gửi được như thường ──
select set_config('app.ly_do', 'Khách đặt lại', true);
update public.ban_ghi set buoc_id = pg_temp.v('d_thang') where id = pg_temp.v('deal');
select pg_temp.la('00000000-0000-0000-0000-000000521001');
do $$ begin perform public.doi_trang_thai_don_mua(pg_temp.v('dm'), 'da_gui'); end $$;
reset role;
do $$ begin
  assert pg_temp.tt('dm') = 'da_gui' and pg_temp.tt('yc') = 'da_dat', 'gửi được, vật tư đã đặt';
end $$;

rollback;
