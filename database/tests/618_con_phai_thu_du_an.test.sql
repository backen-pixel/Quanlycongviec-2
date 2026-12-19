-- Kiểm 618: con_phai_thu_du_an — true chỉ khi người xem có 'xem_nhay_cam' của deal và hoá đơn chưa huỷ còn nợ; đã thu đủ / hoá đơn huỷ → false;
--   người không xem được deal → lỗi quyền. Dữ liệu như 612 (Sale 02 phụ trách deal, Sale khác 06). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT · 02 SALE · 03 QĐ · 04 ĐP (lắp A) · 05 ĐP2 (lắp B) · 06 SALE2 (không phụ trách)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005870' || x)::uuid, 'u587' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000587a01', 'h-606', 'H587');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000587c01', '30000000-0000-0000-0000-000000587a01', 'ban587', 'Bán 606'),
  ('10000000-0000-0000-0000-000000587c02', '30000000-0000-0000-0000-000000587a01', 'xuong587', 'Xưởng 606'),
  ('10000000-0000-0000-0000-000000587c03', '30000000-0000-0000-0000-000000587a01', 'lapa587', 'Lắp A 606'),
  ('10000000-0000-0000-0000-000000587c04', '30000000-0000-0000-0000-000000587a01', 'lapb587', 'Lắp B 606');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000587c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000587c02'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000587c03'::uuid, 'vc_lap_dat'),
  ('10000000-0000-0000-0000-000000587c04'::uuid, 'vc_lap_dat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000587a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005870' || x)::uuid, '30000000-0000-0000-0000-000000587a01', ('00000000-0000-0000-0000-0000005870' || x)::uuid, 'NV 606-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000587001', '10000000-0000-0000-0000-000000587c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000587002', '10000000-0000-0000-0000-000000587c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000587003', '10000000-0000-0000-0000-000000587c02', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000587004', '10000000-0000-0000-0000-000000587c03', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000587005', '10000000-0000-0000-0000-000000587c04', 'dieu_phoi_vc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000587006', '10000000-0000-0000-0000-000000587c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000587a01', '20000000-0000-0000-0000-000000587001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000587c01'), ('xuong', '10000000-0000-0000-0000-000000587c02'),
  ('lapa', '10000000-0000-0000-0000-000000587c03'), ('lapb', '10000000-0000-0000-0000-000000587c04'),
  ('qd', '20000000-0000-0000-0000-000000587003'), ('dp', '20000000-0000-0000-0000-000000587004'), ('dp2', '20000000-0000-0000-0000-000000587005');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000587a01' and ma in ('crm', 'san_xuat', 'ldvc');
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
  ('50000000-0000-0000-0000-000000587b01', '30000000-0000-0000-0000-000000587a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Tủ bếp 606',
   '20000000-0000-0000-0000-000000587002', '20000000-0000-0000-0000-000000587002', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000587b01');

-- Sale bàn giao xưởng + lập kế hoạch lắp ở Lắp A
select pg_temp.la('00000000-0000-0000-0000-000000587002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('ld', public.ke_hoach_ldvc(pg_temp.v('deal'), pg_temp.v('lapa'), jsonb_build_object('ngay_giao', pg_temp.ngay(15))));
end $$;

reset role;
update public.ban_ghi set ngay_xong_kh = pg_temp.ngay(13) where id = pg_temp.v('sx');   -- xưởng đã xếp xong ngày 13; lấy hàng ngày 15

insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien) values
  ('60000000-0000-0000-0000-000000587d01', '30000000-0000-0000-0000-000000587a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 1, 'thu_mot_phan', 100000000),
  ('60000000-0000-0000-0000-000000587d02', '30000000-0000-0000-0000-000000587a01', pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 2, 'huy', 50000000);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000587d01', 60000000, pg_temp.ngay(0));

select pg_temp.la('00000000-0000-0000-0000-000000587002');   -- Sale giữ deal: xem được tiền
do $$ begin assert public.con_phai_thu_du_an(pg_temp.v('deal')), 'còn nợ 40 triệu (hoá đơn huỷ không tính)'; end $$;
-- (soát PR #36) người xem được deal nhưng không xem được tiền: không được biết "còn phải thu" dù deal còn nợ
reset role;
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi) values
  ('30000000-0000-0000-0000-000000587a01', '20000000-0000-0000-0000-000000587006', '10000000-0000-0000-0000-000000587c01', 'crm.xem', 'cong_ty'),
  ('30000000-0000-0000-0000-000000587a01', '20000000-0000-0000-0000-000000587006', '10000000-0000-0000-0000-000000587c01', 'crm.xem_nhay_cam', null);
select pg_temp.la('00000000-0000-0000-0000-000000587006');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('deal'), 'xem') and not public.co_quyen_ban_ghi(pg_temp.v('deal'), 'xem_nhay_cam'), 'dựng đúng: xem deal, không xem tiền';
  assert not public.con_phai_thu_du_an(pg_temp.v('deal')), 'không xem được tiền → false dù còn nợ';
end $$;
reset role;
delete from public.quyen_rieng where nhan_vien_id = '20000000-0000-0000-0000-000000587006';
reset role;
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000587d01', 40000000, pg_temp.ngay(0));
select pg_temp.la('00000000-0000-0000-0000-000000587002');
do $$ begin assert not public.con_phai_thu_du_an(pg_temp.v('deal')), 'thu đủ → false'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000587006');   -- Sale khác: không xem được deal
do $$ begin assert pg_temp.loi(format('select public.con_phai_thu_du_an(%L)', pg_temp.v('deal'))) like 'Không có quyền xem dự án%', 'người ngoài bị chặn'; end $$;

rollback;
