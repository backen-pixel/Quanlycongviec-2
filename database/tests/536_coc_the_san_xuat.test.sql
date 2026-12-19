-- Kiểm 536: coc_the_sx — thẻ Sản xuất CÙNG công ty với deal: null khi deal chưa có đợt, 'chua_thu' / 'da_thu' theo đợt đầu (không số tiền);
--   chứng từ huỷ không tính; CHÉO CÔNG TY: thẻ ở xưởng khác công ty deal luôn null, người công ty khác không đọc được thẻ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005360' || x)::uuid, 'u536' || x || '@t.local' from unnest(array['02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000536a01', 'h-536', 'H536');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000536c01', '30000000-0000-0000-0000-000000536a01', 'ban536', 'Bán 536'),
  ('10000000-0000-0000-0000-000000536c02', '30000000-0000-0000-0000-000000536a01', 'xuong536', 'Xưởng 536');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000536c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000536c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000536a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005360' || x)::uuid, '30000000-0000-0000-0000-000000536a01', ('00000000-0000-0000-0000-0000005360' || x)::uuid, 'NV 536-' || x, '2024-01-01'
from unnest(array['02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000536002', '10000000-0000-0000-0000-000000536c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000536003', '10000000-0000-0000-0000-000000536c01', 'quan_doc_xuong', '2024-01-01'),
  ('20000000-0000-0000-0000-000000536004', '10000000-0000-0000-0000-000000536c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
create function pg_temp.so_tin(k text, mau text) returns bigint language sql as $$
  select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v(k) and noi_dung like mau $$;
insert into t values ('hst', '30000000-0000-0000-0000-000000536a01'), ('ban', '10000000-0000-0000-0000-000000536c01'), ('xuong', '10000000-0000-0000-0000-000000536c02'),
  ('sale', '20000000-0000-0000-0000-000000536002'), ('qd', '20000000-0000-0000-0000-000000536003'), ('qd2', '20000000-0000-0000-0000-000000536004');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd_thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
do $$ begin
  assert exists (select 1 from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat')), 'công ty bán có Sản xuất (xưởng cùng công ty)';
end $$;
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('ban'), pg_temp.v('qd'), 1),
  (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd2'), 1);
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Deal cùng 536', pg_temp.v('sale'), pg_temp.v('sale'), now()),
  (pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 2, 'Deal chéo 536', pg_temp.v('sale'), pg_temp.v('sale'), now());
insert into t select 'deal', id from public.ban_ghi where tieu_de = 'Deal cùng 536';
insert into t select 'deal2', id from public.ban_ghi where tieu_de = 'Deal chéo 536';

select pg_temp.la('00000000-0000-0000-0000-000000536002');
do $$ begin
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('ban'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  insert into t values ('sx2', public.tao_the_san_xuat(pg_temp.v('deal2'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
  assert public.coc_the_sx(pg_temp.v('deal')) is null, 'deal không phải thẻ Sản xuất → null';
end $$;

-- ── 1. Deal chưa có đợt thanh toán → không hiện gì ──
select pg_temp.la('00000000-0000-0000-0000-000000536003');
do $$ begin assert public.coc_the_sx(pg_temp.v('sx')) is null, 'chưa có đợt: null'; end $$;

-- ── 2. Có đợt cọc (chưa tới hạn) + đợt 2: chưa thu → thu một phần → thu đủ đợt đầu; chứng từ huỷ không tính ──
reset role;
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han)
select d, x.tt, x.ten, x.tien, pg_temp.ngay(x.n) from (values (pg_temp.v('deal')), (pg_temp.v('deal2'))) v(d),
  (values (1, 'Cọc', 1000000, 5), (2, 'Đợt 2', 5000000, 30)) x(tt, ten, tien, n);
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien) values
  ('60000000-0000-0000-0000-000000536e01', pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 53601, 'thu_mot_phan', 10000000),
  ('60000000-0000-0000-0000-000000536e02', pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('deal'), 'hoa_don', 53602, 'huy', 10000000),
  ('60000000-0000-0000-0000-000000536e03', pg_temp.v('hst'), pg_temp.v('ban'), pg_temp.v('deal2'), 'hoa_don', 53603, 'thu_mot_phan', 10000000);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000536e02', 1000000, pg_temp.ngay(0)),
  ('60000000-0000-0000-0000-000000536e03', 6000000, pg_temp.ngay(0));
select pg_temp.la('00000000-0000-0000-0000-000000536003');
do $$ begin assert public.coc_the_sx(pg_temp.v('sx')) = 'chua_thu', 'có đợt, chỉ có khoản thu trên chứng từ huỷ: chưa thu'; end $$;
reset role;
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000536e01', 400000, pg_temp.ngay(0));
select pg_temp.la('00000000-0000-0000-0000-000000536003');
do $$ begin assert public.coc_the_sx(pg_temp.v('sx')) = 'chua_thu', 'thu một phần đợt đầu: chưa thu'; end $$;
reset role;
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000536e01', 600000, pg_temp.ngay(0));
select pg_temp.la('00000000-0000-0000-0000-000000536003');
do $$ begin
  assert public.coc_the_sx(pg_temp.v('sx')) = 'da_thu', 'thu đủ đợt đầu (đợt 2 chưa thu): đã thu';
  assert pg_temp.loi(format('select public.coc_the_sx(%L)', pg_temp.v('sx2'))) like 'Không có quyền%', 'CHÉO: quản đốc công ty bán không đọc thẻ của xưởng khác';
end $$;

-- ── 3. CHÉO CÔNG TY: thẻ Sản xuất ở xưởng khác công ty deal → luôn null dù deal đã thu đủ cọc; không đọc được thẻ công ty bán ──
select pg_temp.la('00000000-0000-0000-0000-000000536004');
do $$ begin
  assert public.coc_the_sx(pg_temp.v('sx2')) is null, 'CHÉO: xưởng khác công ty deal không thấy cờ cọc';
  assert pg_temp.loi(format('select public.coc_the_sx(%L)', pg_temp.v('sx'))) like 'Không có quyền%', 'CHÉO: xưởng khác không đọc thẻ công ty bán';
  assert pg_temp.loi(format('select public.coc_the_sx(%L)', pg_temp.v('deal'))) like 'Không có quyền%', 'CHÉO: xưởng khác không đọc deal';
end $$;
reset role;
do $$ begin assert not has_function_privilege('anon', 'public.coc_the_sx(uuid)', 'execute'), 'anon không gọi được'; end $$;

rollback;
