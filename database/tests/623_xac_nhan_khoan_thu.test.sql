-- Kiểm 623: kế toán xác nhận khoản thu — CHỈ ĐÁNH DẤU. Người thứ hai có quyền chốt xác nhận được, người ghi không tự xác nhận;
--   bỏ xác nhận giữ vết; khoản đã đảo không xác nhận; người không xem được tiền / công ty khác bị chặn; SỐ TIỀN KHÔNG ĐỔI. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006110' || x)::uuid, 'u611' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000611a01', 'h-611', 'H611');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000611c01', '30000000-0000-0000-0000-000000611a01', 'ban611', 'Bán 611'),
  ('10000000-0000-0000-0000-000000611c02', '30000000-0000-0000-0000-000000611a01', 'xuong611', 'Xưởng 611'),
  ('10000000-0000-0000-0000-000000611c03', '30000000-0000-0000-0000-000000611a01', 'lapa611', 'Lắp A 611'),
  ('10000000-0000-0000-0000-000000611c04', '30000000-0000-0000-0000-000000611a01', 'lapb611', 'Lắp B 611');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000611c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000611c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000611c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000611c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000611a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006110' || x)::uuid, '30000000-0000-0000-0000-000000611a01', ('00000000-0000-0000-0000-0000006110' || x)::uuid, 'NV 611-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000611001', '10000000-0000-0000-0000-000000611c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000611002', '10000000-0000-0000-0000-000000611c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000611003', '10000000-0000-0000-0000-000000611c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000611004', '10000000-0000-0000-0000-000000611c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000611005', '10000000-0000-0000-0000-000000611c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000611006', '10000000-0000-0000-0000-000000611c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000611a01', '20000000-0000-0000-0000-000000611001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000611c01'), ('xuong', '10000000-0000-0000-0000-000000611c02'),
  ('lapa', '10000000-0000-0000-0000-000000611c03'), ('lapb', '10000000-0000-0000-0000-000000611c04'),
  ('qd', '20000000-0000-0000-0000-000000611003'), ('dp', '20000000-0000-0000-0000-000000611004'), ('dp2', '20000000-0000-0000-0000-000000611005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000611a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1),
  (pg_temp.v('ld_dau'), pg_temp.v('lapa'), pg_temp.v('dp'), 1), (pg_temp.v('ld_dau'), pg_temp.v('lapb'), pg_temp.v('dp2'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000611b01', '30000000-0000-0000-0000-000000611a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 611',
   '20000000-0000-0000-0000-000000611002', '20000000-0000-0000-0000-000000611002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000611b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000611002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(13) where id = pg_temp.v('sx');   -- xưởng đã xếp xong ngày 13; lấy hàng ngày 15

insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien) values
  ('60000000-0000-0000-0000-000000611d01', '30000000-0000-0000-0000-000000611a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 1, 'thu_mot_phan', 100000000),
  ('60000000-0000-0000-0000-000000611d02', '30000000-0000-0000-0000-000000611a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 2, 'huy', 50000000);
-- hai khoản thu: K1 do QT (01) ghi, K2 do Sale (02) ghi
insert into public.khoan_thu (id, chung_tu_id, so_tien, ngay, nguoi_tao) values
  ('61100000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000611d01', 60000000, pg_temp.ngay(0), '20000000-0000-0000-0000-000000611001'),
  ('61100000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000611d01', 10000000, pg_temp.ngay(0), '20000000-0000-0000-0000-000000611002');
create function pg_temp.xn(r jsonb, p_id text) returns jsonb language sql as $$
  select e from jsonb_array_elements(r -> 'thu') e where e ->> 'id' = p_id $$;
grant execute on function pg_temp.xn(jsonb, text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000611001');   -- QT: xem tiền + chốt
do $$ declare r jsonb; begin
  assert public.con_phai_thu_du_an(pg_temp.v('deal')), 'trước: còn nợ 30 triệu';
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000001')$q$) like 'Không tự xác nhận%', 'người ghi không tự xác nhận';
  perform public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000002');
  r := public.ds_xac_nhan_khoan_thu(pg_temp.v('deal'));
  assert (r ->> 'chot')::boolean and jsonb_array_length(r -> 'thu') = 2, 'hai khoản thu, có quyền chốt — ra ' || r::text;
  assert pg_temp.xn(r, '61100000-0000-0000-0000-000000000002') ->> 'xac_nhan_boi' = 'NV 611-01', 'K2 đã xác nhận bởi QT — ra ' || r::text;
  assert pg_temp.xn(r, '61100000-0000-0000-0000-000000000001') -> 'xac_nhan_luc' = 'null'::jsonb and (pg_temp.xn(r, '61100000-0000-0000-0000-000000000001') ->> 'cua_toi')::boolean, 'K1 chưa xác nhận, là khoản mình ghi';
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000002')$q$) like '%đã được xác nhận', 'không xác nhận hai lần';
  assert public.con_phai_thu_du_an(pg_temp.v('deal')), 'KHÔNG đổi cách tính: vẫn còn nợ như trước';
  -- bỏ xác nhận giữ vết, xác nhận lại được
  perform public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000002', true);
  assert pg_temp.xn(public.ds_xac_nhan_khoan_thu(pg_temp.v('deal')), '61100000-0000-0000-0000-000000000002') -> 'xac_nhan_luc' = 'null'::jsonb, 'đã bỏ xác nhận';
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000002', true)$q$) like '%chưa được xác nhận', 'bỏ lần hai báo lỗi';
  perform public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000002');
  -- đảo K2 → không còn trong danh sách, không xác nhận được dòng gốc lẫn dòng đảo
  perform public.dao_khoan_thu('61100000-0000-0000-0000-000000000002', 'Ghi nhầm hoá đơn, đảo lại (thử 611)');
  r := public.ds_xac_nhan_khoan_thu(pg_temp.v('deal'));
  assert jsonb_array_length(r -> 'thu') = 1, 'khoản đã đảo và dòng đảo không nằm trong danh sách — ra ' || r::text;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.khoan_thu_xac_nhan where khoan_thu_id = '61100000-0000-0000-0000-000000000002') = 2
    and (select count(*) from public.khoan_thu_xac_nhan where khoan_thu_id = '61100000-0000-0000-0000-000000000002' and bo_luc is not null) = 1, 'giữ vết: 2 lần xác nhận, 1 lần đã bỏ';
end $$;

-- Sale 02 (người ghi K2, đã đảo): K1 không phải mình ghi; xác nhận được hay không tuỳ có quyền chốt — không có thì đúng câu lỗi quyền chốt
select pg_temp.la('00000000-0000-0000-0000-000000611002');
do $$ declare l text := pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000001')$q$); begin
  assert l is null or l like 'Cần quyền "Chốt / thắng"%', 'Sale: hoặc xác nhận được (có chốt), hoặc bị chặn đúng câu quyền chốt — ra ' || coalesce(l, 'null');
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000002')$q$) is not null, 'khoản đã đảo không xác nhận';
end $$;
-- CHÉO CÔNG TY + người ngoài: không xem được tiền của deal → cả đọc lẫn xác nhận đều bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000611003');   -- quản đốc xưởng (công ty khác)
do $$ begin
  assert pg_temp.loi(format('select public.ds_xac_nhan_khoan_thu(%L)', pg_temp.v('deal'))) like 'Cần quyền "Xem giá trị tiền"%', 'xưởng không đọc được';
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000001')$q$) like 'Cần quyền "Xem giá trị tiền"%', 'xưởng không xác nhận được';
  assert pg_temp.loi('select count(*) from public.khoan_thu_xac_nhan') is not null, 'không đọc thẳng bảng được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000611006');   -- Sale khác, không phụ trách
do $$ begin
  assert pg_temp.loi(format('select public.ds_xac_nhan_khoan_thu(%L)', pg_temp.v('deal'))) like 'Cần quyền "Xem giá trị tiền"%', 'người ngoài không đọc được';
end $$;

-- 643 (soát PR #36): khoản thu của hoá đơn đã huỷ không xác nhận được
reset role;
insert into public.khoan_thu (id, chung_tu_id, so_tien, ngay, nguoi_tao) values
  ('61100000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000611d02', 5000000, pg_temp.ngay(0), '20000000-0000-0000-0000-000000611002');
select pg_temp.la('00000000-0000-0000-0000-000000611001');   -- QT: xem tiền + chốt, không phải người ghi
do $$ begin
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000003')$q$) like 'Hoá đơn đã huỷ%', 'hoá đơn huỷ: không xác nhận';
end $$;

-- 643: thẻ đổi sang công ty khác → khoản thu của chứng từ công ty CŨ chỉ xem (luật 599), không đánh dấu được — kể cả quản trị HST
reset role;
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000611c05', '30000000-0000-0000-0000-000000611a01', 'ban611b', 'Bán B 611');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000611c05', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000611a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000611b09', '30000000-0000-0000-0000-000000611a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 9, 'Deal đổi công ty 643',
   '20000000-0000-0000-0000-000000611002', '20000000-0000-0000-0000-000000611002');
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien) values
  ('60000000-0000-0000-0000-000000611d09', '30000000-0000-0000-0000-000000611a01', pg_temp.v('ban'), '50000000-0000-0000-0000-000000611b09', 'hoa_don', 9, 'thu_mot_phan', 20000000);
insert into public.khoan_thu (id, chung_tu_id, so_tien, ngay, nguoi_tao) values
  ('61100000-0000-0000-0000-000000000009', '60000000-0000-0000-0000-000000611d09', 5000000, pg_temp.ngay(0), '20000000-0000-0000-0000-000000611002');
update public.ban_ghi set cong_ty_id = '10000000-0000-0000-0000-000000611c05' where id = '50000000-0000-0000-0000-000000611b09';
select pg_temp.la('00000000-0000-0000-0000-000000611001');   -- quản trị HST: có quyền chốt ở công ty mới của thẻ
do $$ begin
  assert pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000009')$q$) like 'Chứng từ % thuộc công ty cũ của thẻ%',
    'chứng từ công ty cũ: chỉ xem, không xác nhận — ra ' || coalesce(pg_temp.loi($q$select public.xac_nhan_khoan_thu('61100000-0000-0000-0000-000000000009')$q$), 'null');
end $$;

rollback;
