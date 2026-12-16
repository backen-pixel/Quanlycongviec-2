-- Kiểm 288: tong_quan_erp — số Sản xuất / Giao, lắp / Phát sinh / lịch 35 ngày / dòng cần xử lý đúng với dữ liệu thử;
--   thẻ xưởng, đội lắp ở công ty khác chỉ qua tóm tắt (sale vẫn có số, không mở được, không lộ việc phát sinh của xưởng);
--   tải xưởng chỉ là số đếm (đơn của công ty bán khác được đếm, không lộ tên); cổng giao chỉ có / không, không lý do;
--   chéo công ty: nhân viên bán không phụ trách → toàn số 0; quản đốc xưởng, công ty bán khác, HST khác gọi với công ty bán → mọi phần null;
--   công ty tự dùng Sản xuất mà người xem không có quyền xem Sản xuất → san_xuat null. QUYỀN. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- hôm nay theo giờ Việt Nam (hàm tính theo giờ này; current_date của máy chủ có thể lệch một ngày)
create function pg_temp.nay() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.nay() to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách deal) · 03 QĐ (quản đốc xưởng) · 04 SALE2 (nhân viên bán, không phụ trách) · 05 NGOÀI (HST khác)
-- 06 SALEB (công ty bán B, cùng HST, đặt cùng xưởng) · 07 ĐP (điều phối đội lắp)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002880' || x)::uuid, 'u288' || x || '@t.local' from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000288a01', 'h-288', 'H288'), ('30000000-0000-0000-0000-000000288a02', 'h-288b', 'H288B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000288c01', '30000000-0000-0000-0000-000000288a01', 'ban288', 'Bán 288'),
  ('10000000-0000-0000-0000-000000288c02', '30000000-0000-0000-0000-000000288a01', 'xuong288', 'Xưởng 288'),
  ('10000000-0000-0000-0000-000000288c03', '30000000-0000-0000-0000-000000288a01', 'lap288', 'Lắp 288'),
  ('10000000-0000-0000-0000-000000288c04', '30000000-0000-0000-0000-000000288a01', 'banb288', 'Bán B 288'),
  ('10000000-0000-0000-0000-000000288c09', '30000000-0000-0000-0000-000000288a02', 'ct288x', 'HST khác 288');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000288c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000288a01'::uuid),
  ('10000000-0000-0000-0000-000000288c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000288a01'::uuid),
  ('10000000-0000-0000-0000-000000288c03'::uuid, 'vc_lap_dat', '30000000-0000-0000-0000-000000288a01'::uuid),
  ('10000000-0000-0000-0000-000000288c04'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000288a01'::uuid),
  ('10000000-0000-0000-0000-000000288c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000288a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002880' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000288a02' else '30000000-0000-0000-0000-000000288a01' end::uuid,
       ('00000000-0000-0000-0000-0000002880' || x)::uuid, 'NV 288-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06','07']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000288001', '10000000-0000-0000-0000-000000288c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000288002', '10000000-0000-0000-0000-000000288c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000288003', '10000000-0000-0000-0000-000000288c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000288004', '10000000-0000-0000-0000-000000288c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000288005', '10000000-0000-0000-0000-000000288c09', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000288006', '10000000-0000-0000-0000-000000288c04', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000288007', '10000000-0000-0000-0000-000000288c03', 'dieu_phoi_vc', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000288a01', '20000000-0000-0000-0000-000000288001'), ('30000000-0000-0000-0000-000000288a02', '20000000-0000-0000-0000-000000288005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- lấy dòng theo tên / ngày / loại — không theo thứ tự
create function pg_temp.ten(d jsonb, ten text) returns jsonb language sql as $$ select x from jsonb_array_elements(d) x where x ->> 'tieu_de' = ten or x ->> 'ten' = ten or x ->> 'cong_ty' = ten limit 1 $$;
create function pg_temp.ngay(d jsonb, cong int) returns jsonb language sql as $$ select x from jsonb_array_elements(d) x where x ->> 'ngay' = (pg_temp.nay() + cong)::text $$;
create function pg_temp.loai(d jsonb, loai text) returns jsonb language sql as $$ select x from jsonb_array_elements(d) x where x ->> 'loai' = loai $$;
grant execute on function pg_temp.ten(jsonb, text), pg_temp.ngay(jsonb, int), pg_temp.loai(jsonb, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000288c01'), ('xuong', '10000000-0000-0000-0000-000000288c02'), ('lap', '10000000-0000-0000-0000-000000288c03'),
  ('banb', '10000000-0000-0000-0000-000000288c04'), ('qt', '20000000-0000-0000-0000-000000288001'), ('sale', '20000000-0000-0000-0000-000000288002'),
  ('qd', '20000000-0000-0000-0000-000000288003'), ('saleb', '20000000-0000-0000-0000-000000288006'), ('dp', '20000000-0000-0000-0000-000000288007');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000288a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_vc', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
delete from public.cong_ty_module where cong_ty_id in (pg_temp.v('ban'), pg_temp.v('banb')) and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
-- cổng giao hàng ở cột thường đầu tiên của Lắp đặt; xưởng làm tối đa 3 đơn / ngày
update public.module_buoc set cong_giao_hang = true where id = pg_temp.v('ld_vc');
update public.cong_ty_module set suc_lam_ngay = 3 where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('san_xuat');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
  ('40000000-0000-0000-0000-000000288d01', '30000000-0000-0000-0000-000000288a01', pg_temp.v('ban'), 'khach', 'Chị Khách 288', '0903288288');

-- Dự án của công ty Bán (SALE phụ trách), thẻ ở Xưởng / đội Lắp:
--   01 TRỄ: SX chưa tiếp nhận, xếp xong hôm kia · 02 ĐANG LÀM: SX nhận hôm nay, lắp sau 3 ngày (chưa đủ 7 ngày) + một đơn phát sinh (thẻ con)
--   03 GIAO: SX xong hôm nay, thẻ Lắp đặt lấy hàng + lắp hôm nay (2 ngày), deal còn đợt cọc quá hạn chưa thu → cổng giao chặn
--   04 TẠM: SX đang làm, thẻ Lắp đặt lập sẵn (lấy hàng ngày mai) chờ xưởng · 05 CHỜ NGHIỆM THU: lắp 10 ngày trước, thẻ Lắp đặt chưa kết thúc
--   06 RỜI: deal chưa bàn giao (không tính). Công ty Bán B: một deal đặt cùng xưởng, xếp xong ngày mai (chỉ được đếm vào tải xưởng).
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ngay_lap, so_ngay_lap, ngay_xong_kh, ngay_giao, gio_giao, tiep_nhan_luc, ket_thuc_luc)
select ('50000000-0000-0000-0000-000000288b' || v.ma)::uuid, '30000000-0000-0000-0000-000000288a01', pg_temp.v(v.cty), pg_temp.v(v.md), pg_temp.v(v.buoc), v.so, v.ten,
       pg_temp.v(case v.cty when 'ban' then 'sale' when 'banb' then 'saleb' when 'lap' then 'dp' else 'qd' end), pg_temp.v('qt'),
       case when v.md = 'crm' and v.cty = 'ban' then '40000000-0000-0000-0000-000000288d01'::uuid end,
       pg_temp.nay() + v.lap, v.so_ngay, pg_temp.nay() + v.xong_kh, pg_temp.nay() + v.giao, case when v.giao is not null then '08:30'::time end,
       now() - make_interval(days => v.nhan), now() - make_interval(days => v.het)
from (values
  ('01', 'ban', 'crm', 'd1', 1, 'DA trễ', 10, null, null, null, null, null),            ('11', 'xuong', 'san_xuat', 'sx_dau', 1, 'SX trễ', 10, null, -2, null, null, null),
  ('02', 'ban', 'crm', 'd1', 2, 'DA đang làm', 3, null, null, null, null, null),        ('12', 'xuong', 'san_xuat', 'sx_dau', 2, 'SX đang làm', 3, null, 1, null, 0, null),
                                                                                        ('32', 'xuong', 'san_xuat', 'sx_dau', 7, 'SX phát sinh', 3, null, 1, null, 0, null),
  ('03', 'ban', 'crm', 'd1', 3, 'DA giao', 0, 2, null, null, null, null),               ('13', 'xuong', 'san_xuat', 'sx_xong', 3, 'SX giao', 0, null, -1, null, 9, 0),
                                                                                        ('23', 'lap', 'ldvc', 'ld_dau', 1, 'LĐ giao', 0, 2, null, 0, null, null),
  ('04', 'ban', 'crm', 'd1', 4, 'DA tạm', 10, null, null, null, null, null),            ('14', 'xuong', 'san_xuat', 'sx_dau', 4, 'SX tạm', 10, null, 1, null, 8, null),
                                                                                        ('24', 'lap', 'ldvc', 'ld_dau', 2, 'LĐ tạm', 10, null, null, 1, null, null),
  ('05', 'ban', 'crm', 'd1', 5, 'DA chờ nghiệm thu', -10, null, null, null, null, null), ('15', 'xuong', 'san_xuat', 'sx_xong', 5, 'SX nghiệm thu', -10, null, -12, null, 30, 20),
                                                                                        ('25', 'lap', 'ldvc', 'ld_vc', 3, 'LĐ nghiệm thu', -10, null, null, -11, 12, null),
  ('06', 'ban', 'crm', 'd1', 6, 'DA rời', 5, null, null, null, null, null),
  ('09', 'banb', 'crm', 'd1', 1, 'DA của B', 10, null, null, null, null, null),         ('19', 'xuong', 'san_xuat', 'sx_dau', 6, 'SX của B', 10, null, 1, null, 2, null)
) v(ma, cty, md, buoc, so, ten, lap, so_ngay, xong_kh, giao, nhan, het);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
select ('50000000-0000-0000-0000-000000288b' || a)::uuid, ('50000000-0000-0000-0000-000000288b' || b)::uuid, c, null, 'tom_tat'
from (values ('01', '11', 'tay:san_xuat'), ('02', '12', 'tay:san_xuat'), ('12', '32', 'tay:phat_sinh:50000000-0000-0000-0000-000000288b32'),
  ('03', '13', 'tay:san_xuat'), ('13', '23', 'tay:ldvc'), ('04', '14', 'tay:san_xuat'), ('14', '24', 'tay:ldvc'),
  ('05', '15', 'tay:san_xuat'), ('15', '25', 'tay:ldvc'), ('09', '19', 'tay:san_xuat')) v(a, b, c);
-- đợt thanh toán: deal 03 có đợt cọc tới hạn hôm qua chưa thu (cổng chặn); deal 04 có lịch nhưng chưa đợt nào tới hạn (cổng không chặn)
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values
  ('50000000-0000-0000-0000-000000288b03', 1, 'Cọc bí mật', 7654321, pg_temp.nay() - 1), ('50000000-0000-0000-0000-000000288b04', 1, 'Cọc sau', 1000000, null);
-- phát sinh: deal 01 một việc có phí quá hạn · thẻ xưởng 11 một việc chưa phân loại còn hạn · deal 02 một việc đã xong
insert into public.module_phat_sinh_loai (id, module_id, he_sinh_thai_id, ten, co_phi) values
  ('70000000-0000-0000-0000-000000288e01', pg_temp.v('crm'), '30000000-0000-0000-0000-000000288a01', 'Phí 288', true);
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, ps_loai_id, xong_luc, tao_boi) values
  ('50000000-0000-0000-0000-000000288b01', 'PS có phí', pg_temp.v('sale'), pg_temp.nay() - 1, 'khach', 'crm', '70000000-0000-0000-0000-000000288e01', null, pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000288b11', 'PS việc kín của xưởng', pg_temp.v('qd'), pg_temp.nay() + 1, 'khach', 'san_xuat', null, null, pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000288b02', 'PS đã xong', pg_temp.v('sale'), pg_temp.nay() - 5, 'khach', 'crm', null, now(), pg_temp.v('qt'));

do $$ begin
  assert pg_temp.v('sx_xong') is not null and pg_temp.v('ld_vc') is not null and pg_temp.v('d1') is not null, 'đủ dữ liệu mẫu';
  assert not has_function_privilege('anon', 'public.tong_quan_erp(uuid)', 'execute') and not has_function_privilege('public', 'public.tong_quan_erp(uuid)', 'execute')
     and has_function_privilege('authenticated', 'public.tong_quan_erp(uuid)', 'execute'), 'chỉ authenticated gọi được';
  assert (select prosecdef and provolatile = 's' and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.tong_quan_erp(uuid)'::regprocedure), 'stable, security definer, search_path rỗng';
end $$;

-- ── QT (xem được mọi thẻ): đủ số của ba khối, lịch, dòng cần xử lý ──
select pg_temp.la('00000000-0000-0000-0000-000000288001');
do $$ declare d jsonb := public.tong_quan_erp(pg_temp.v('ban')); s jsonb := d -> 'san_xuat'; g jsonb := d -> 'giao_lap'; x jsonb; r jsonb; begin
  -- Sản xuất
  assert (s ->> 'cho_nhan')::int = 1 and (s ->> 'dang_lam')::int = 3 and (s ->> 'tre')::int = 1 and (s ->> 'xong_tuan')::int = 1, 'số Sản xuất: ' || (s - 'ds' - 'xuong')::text;
  assert (s ->> 'phat_sinh_mo')::int = 1 and (s ->> 'xuong_khac_mo')::int = 0, 'đơn con còn mở: ' || (s - 'ds' - 'xuong')::text;
  assert jsonb_array_length(s -> 'xuong') = 1, 'một xưởng: ' || (s -> 'xuong')::text;
  x := pg_temp.ten(s -> 'xuong', 'Xưởng 288');
  assert (x ->> 'cho_nhan')::int = 1 and (x ->> 'dang_lam')::int = 3 and (x ->> 'tre')::int = 1 and (x ->> 'suc_lam')::int = 3, 'xưởng: ' || (x - 'tai')::text;
  assert jsonb_array_length(x -> 'cot') = 1 and (x -> 'cot' -> 0 ->> 'so')::int = 4, 'bốn thẻ mở cùng cột bắt đầu: ' || (x -> 'cot')::text;
  assert jsonb_array_length(x -> 'tai') = 14 and x -> 'tai' -> 0 ->> 'ngay' = pg_temp.nay()::text, 'tải 14 ngày từ hôm nay';
  assert (pg_temp.ngay(x -> 'tai', 1) ->> 'so')::int = 4 and (pg_temp.ngay(x -> 'tai', 1) ->> 'cua_minh')::int = 3, 'ngày mai: 4 đơn cả xưởng (gồm đơn của Bán B), 3 của mình: ' || (x -> 'tai')::text;
  assert (pg_temp.ngay(x -> 'tai', 0) ->> 'so')::int = 0, 'hôm nay không đơn nào xếp xong';
  assert jsonb_array_length(s -> 'ds') = 5, 'danh sách: 4 thẻ mở + 1 xong tuần này: ' || (s -> 'ds')::text;
  r := (select y from jsonb_array_elements(s -> 'ds') y where y ->> 'the_id' = '50000000-0000-0000-0000-000000288b11');
  assert r ->> 'tieu_de' = 'DA trễ' and (r ->> 'tre')::boolean and not (r ->> 'da_tiep_nhan')::boolean and r ->> 'han' = (pg_temp.nay() - 2)::text and (r ->> 'mo_duoc')::boolean, 'dòng thẻ trễ: ' || r::text;
  assert (select y ->> 'kieu' from jsonb_array_elements(s -> 'ds') y where y ->> 'the_id' = '50000000-0000-0000-0000-000000288b32') = 'phat_sinh', 'đơn phát sinh có kiểu';
  -- Giao, lắp
  assert (g ->> 'lay_hom_nay')::int = 1 and (g ->> 'lay_ngay_mai')::int = 1 and (g ->> 'lap_tuan')::int = 1, 'lấy hàng / lắp: ' || (g - 'ds' - 'doi')::text;
  assert (g ->> 'cong_chan')::int = 1 and (g ->> 'cho_xuong')::int = 1 and (g ->> 'cho_nghiem_thu')::int = 1, 'cổng chặn / chờ xưởng / chờ nghiệm thu: ' || (g - 'ds' - 'doi')::text;
  x := pg_temp.ten(g -> 'doi', 'Lắp 288');
  assert jsonb_array_length(g -> 'doi') = 1 and (x ->> 'dang_mo')::int = 3 and (x ->> 'lay_2_ngay')::int = 2 and (x ->> 'lap_tuan')::int = 1 and jsonb_array_length(x -> 'cot') = 2, 'đội lắp: ' || x::text;
  r := (select y from jsonb_array_elements(g -> 'ds') y where y ->> 'the_id' = '50000000-0000-0000-0000-000000288b23');
  assert jsonb_array_length(g -> 'ds') = 3 and r ->> 'tieu_de' = 'DA giao' and (r ->> 'cong_chan')::boolean and not (r ->> 'cho_xuong')::boolean and r ->> 'gio_giao' = '08:30'
     and (r ->> 'so_ngay_lap')::int = 2 and r ->> 'nguoi' = 'NV 288-07' and (r ->> 'lay_gan')::boolean, 'thẻ giao hôm nay: ' || r::text;
  assert (select count(*) from jsonb_array_elements(g -> 'ds') y where (y ->> 'lay_gan')::boolean) = 2, 'lấy hàng hôm nay + ngày mai: 2 dòng';
  r := (select y from jsonb_array_elements(g -> 'ds') y where y ->> 'the_id' = '50000000-0000-0000-0000-000000288b24');
  assert (r ->> 'cho_xuong')::boolean and not (r ->> 'cong_chan')::boolean and not (r ->> 'cho_nghiem_thu')::boolean, 'Lắp đặt tạm; deal chưa có đợt tới hạn → cổng không chặn: ' || r::text;
  -- Phát sinh (khớp bộ việc của ds_phat_sinh)
  assert (d -> 'phat_sinh' ->> 'mo')::int = 2 and (d -> 'phat_sinh' ->> 'qua_han')::int = 1 and (d -> 'phat_sinh' ->> 'co_phi')::int = 1, 'phát sinh: ' || (d -> 'phat_sinh')::text;
  assert (d -> 'phat_sinh' ->> 'mo')::int = (select count(*) from jsonb_array_elements(public.ds_phat_sinh(pg_temp.v('ban'))) y where not (y ->> 'xong')::boolean), 'khớp trang Phát sinh dự án';
  x := pg_temp.ten(d -> 'phat_sinh' -> 'loai', 'Phí 288');
  assert jsonb_array_length(d -> 'phat_sinh' -> 'loai') = 2 and (x ->> 'co_phi')::boolean and (x ->> 'mo')::int = 1 and (x ->> 'qua_han')::int = 1
     and (pg_temp.ten(d -> 'phat_sinh' -> 'loai', 'Chưa phân loại') ->> 'mo')::int = 1, 'theo loại: ' || (d -> 'phat_sinh' -> 'loai')::text;
  -- Lịch 35 ngày
  assert jsonb_array_length(d -> 'lich') = 35 and d -> 'lich' -> 0 ->> 'ngay' = pg_temp.nay()::text, 'lịch 35 ngày từ hôm nay';
  x := pg_temp.ngay(d -> 'lich', 0);
  assert (x ->> 'xong_sx')::int = 0 and (x ->> 'lay_hang')::int = 1 and (x ->> 'lap')::int = 1 and x -> 'du_an' = '["50000000-0000-0000-0000-000000288b03"]', 'hôm nay: ' || x::text;
  x := pg_temp.ngay(d -> 'lich', 1);
  assert (x ->> 'xong_sx')::int = 2 and (x ->> 'lay_hang')::int = 1 and (x ->> 'lap')::int = 1 and jsonb_array_length(x -> 'du_an') = 3, 'ngày mai: 2 dự án xong SX (đơn phát sinh không đếm đôi), lắp ngày thứ hai: ' || x::text;
  assert (pg_temp.ngay(d -> 'lich', 3) ->> 'lap')::int = 1 and (pg_temp.ngay(d -> 'lich', 10) ->> 'lap')::int = 2 and (pg_temp.ngay(d -> 'lich', 5) ->> 'lap')::int = 0, 'ngày lắp: deal chưa bàn giao không tính';
  -- Cần xử lý
  assert jsonb_array_length(d -> 'can_xu_ly') = 2, 'hai dòng cần xử lý: ' || (d -> 'can_xu_ly')::text;
  r := pg_temp.loai(d -> 'can_xu_ly', 'cong_giao_chan');
  assert r ->> 'deal_id' = '50000000-0000-0000-0000-000000288b03' and r ->> 'tieu_de' = 'DA giao' and r ->> 'phan' = 'ldvc' and r ->> 'the_id' = '50000000-0000-0000-0000-000000288b23'
     and (r ->> 'mo_duoc')::boolean and r ->> 'nguoi' = 'NV 288-07' and (r ->> 'so_ngay')::int = 0, 'cổng giao chặn: ' || r::text;
  r := pg_temp.loai(d -> 'can_xu_ly', 'chua_du_7_ngay');
  assert r ->> 'deal_id' = '50000000-0000-0000-0000-000000288b02' and r ->> 'phan' = 'san_xuat' and r ->> 'the_id' = '50000000-0000-0000-0000-000000288b12' and (r ->> 'so_ngay')::int = 3
     and r ->> 'nguoi' = 'NV 288-03', 'chưa đủ 7 ngày (thiếu 3), đơn phát sinh không xét: ' || r::text;
  assert d::text not like '%Cọc bí mật%' and d::text not like '%7654321%' and d::text not like '%Chị Khách%' and d::text not like '%0903288288%' and d::text not like '%gia_tri%', 'không tiền, không khách, không lý do cổng';
  assert d::text not like '%của B%' and d::text not like '%PS %', 'không lộ đơn của công ty bán khác, không lộ tên việc';
end $$;

-- ── SALE (phụ trách deal, không có quyền ở xưởng / đội lắp): số vẫn có qua tóm tắt, thẻ không mở được, phát sinh chỉ trên deal ──
select pg_temp.la('00000000-0000-0000-0000-000000288002');
do $$ declare d jsonb := public.tong_quan_erp(pg_temp.v('ban')); s jsonb := d -> 'san_xuat'; g jsonb := d -> 'giao_lap'; begin
  assert (s ->> 'cho_nhan')::int = 1 and (s ->> 'dang_lam')::int = 3 and (s ->> 'tre')::int = 1 and (g ->> 'cong_chan')::int = 1 and (g ->> 'cho_xuong')::int = 1, 'sale: số qua tóm tắt: ' || (s - 'ds' - 'xuong')::text || (g - 'ds' - 'doi')::text;
  assert not exists (select 1 from jsonb_array_elements(s -> 'ds' || (g -> 'ds') || (d -> 'can_xu_ly')) y where (y ->> 'mo_duoc')::boolean), 'thẻ xưởng / đội lắp không mở được';
  assert (pg_temp.ngay(pg_temp.ten(s -> 'xuong', 'Xưởng 288') -> 'tai', 1) ->> 'so')::int = 4, 'tải xưởng: chỉ số đếm';
  assert (d -> 'phat_sinh' ->> 'mo')::int = 1 and (d -> 'phat_sinh' ->> 'co_phi')::int = 1, 'phát sinh chỉ đếm trên thẻ mình xem được: ' || (d -> 'phat_sinh')::text;
  assert jsonb_array_length(d -> 'can_xu_ly') = 2, 'dòng cần xử lý vẫn có (tóm tắt): ' || (d -> 'can_xu_ly')::text;
  assert d::text not like '%Cọc bí mật%' and d::text not like '%7654321%' and d::text not like '%Chị Khách%' and d::text not like '%của B%' and d::text not like '%PS %' and d::text not like '%viec%', 'sale: không lộ tiền, khách, đơn công ty khác, việc của xưởng';
end $$;

-- ── Công ty tự dùng Sản xuất mà người xem không có quyền xem Sản xuất ở công ty → khối Sản xuất ẩn, số SX trong lịch null ──
reset role;
insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id) values (pg_temp.v('ban'), pg_temp.v('san_xuat'), '30000000-0000-0000-0000-000000288a01');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000288a01' and vai_tro = 'nhan_vien' and quyen like 'san_xuat.%';
select pg_temp.la('00000000-0000-0000-0000-000000288002');
do $$ declare d jsonb := public.tong_quan_erp(pg_temp.v('ban')); begin
  assert d -> 'san_xuat' = 'null' and d -> 'giao_lap' <> 'null' and d -> 'phat_sinh' <> 'null', 'thiếu quyền Sản xuất ở công ty → san_xuat null: ' || (d - 'lich')::text;
  assert pg_temp.ngay(d -> 'lich', 1) -> 'xong_sx' = 'null' and (pg_temp.ngay(d -> 'lich', 1) ->> 'lay_hang')::int = 1 and jsonb_array_length(pg_temp.ngay(d -> 'lich', 1) -> 'du_an') = 2, 'lịch: bỏ số SX: ' || pg_temp.ngay(d -> 'lich', 1)::text;
  assert pg_temp.loai(d -> 'can_xu_ly', 'chua_du_7_ngay') is null and pg_temp.loai(d -> 'can_xu_ly', 'cong_giao_chan') is not null, 'dòng của Sản xuất cũng ẩn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000288001');
do $$ begin assert (public.tong_quan_erp(pg_temp.v('ban')) -> 'san_xuat' ->> 'cho_nhan')::int = 1, 'quản trị HST vẫn thấy'; end $$;
reset role;
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');

-- ── Chéo công ty ──
-- nhân viên bán không phụ trách: có quyền CRM nhưng không thấy deal nào → khối có mặt, toàn số 0
select pg_temp.la('00000000-0000-0000-0000-000000288004');
do $$ declare d jsonb := public.tong_quan_erp(pg_temp.v('ban')); begin
  assert (d -> 'san_xuat' ->> 'cho_nhan')::int = 0 and (d -> 'san_xuat' ->> 'dang_lam')::int = 0 and d -> 'san_xuat' -> 'xuong' = '[]' and d -> 'san_xuat' -> 'ds' = '[]', 'không phụ trách: Sản xuất 0: ' || (d -> 'san_xuat')::text;
  assert (d -> 'giao_lap' ->> 'lay_hom_nay')::int = 0 and d -> 'giao_lap' -> 'doi' = '[]' and (d -> 'phat_sinh' ->> 'mo')::int = 0 and d -> 'can_xu_ly' = '[]', 'không phụ trách: Giao lắp / phát sinh 0';
  assert not exists (select 1 from jsonb_array_elements(d -> 'lich') y where (y ->> 'lap')::int > 0 or (y ->> 'xong_sx')::int > 0 or y -> 'du_an' <> '[]'), 'lịch trống';
end $$;
-- quản đốc xưởng: gọi với công ty bán → mọi phần null; gọi với công ty mình cũng không ra dự án của công ty bán
select pg_temp.la('00000000-0000-0000-0000-000000288003');
do $$ declare d jsonb := public.tong_quan_erp(pg_temp.v('ban')); begin
  assert d = '{"san_xuat": null, "giao_lap": null, "phat_sinh": null, "lich": null, "can_xu_ly": null}', 'QĐ xưởng gọi với công ty bán → null: ' || d::text;
  assert public.tong_quan_erp(pg_temp.v('xuong'))::text not like '%DA %', 'gọi theo công ty xưởng không ra dự án của công ty bán';
end $$;
-- công ty bán khác cùng HST: với công ty Bán → null; với công ty mình chỉ thấy dự án mình, tải xưởng vẫn là số đếm cả xưởng
select pg_temp.la('00000000-0000-0000-0000-000000288006');
do $$ declare d jsonb := public.tong_quan_erp(pg_temp.v('banb')); x jsonb; begin
  assert public.tong_quan_erp(pg_temp.v('ban')) -> 'san_xuat' = 'null' and public.tong_quan_erp(pg_temp.v('ban')) -> 'lich' = 'null', 'Bán B gọi với công ty Bán → null';
  assert (d -> 'san_xuat' ->> 'dang_lam')::int = 1 and jsonb_array_length(d -> 'san_xuat' -> 'ds') = 1 and d -> 'san_xuat' -> 'ds' -> 0 ->> 'tieu_de' = 'DA của B', 'Bán B thấy dự án mình: ' || (d -> 'san_xuat' -> 'ds')::text;
  x := pg_temp.ngay(d -> 'san_xuat' -> 'xuong' -> 0 -> 'tai', 1);
  assert (x ->> 'so')::int = 4 and (x ->> 'cua_minh')::int = 1, 'Bán B: tải xưởng 4, của mình 1: ' || x::text;
  assert d::text not like '%DA trễ%' and d::text not like '%DA đang làm%' and d::text not like '%SX %' and d::text not like '%NV 288-02%', 'Bán B không thấy dự án, thẻ, người của công ty Bán';
end $$;
-- HST khác
select pg_temp.la('00000000-0000-0000-0000-000000288005');
do $$ begin assert public.tong_quan_erp(pg_temp.v('ban')) -> 'san_xuat' = 'null' and public.tong_quan_erp(pg_temp.v('ban')) -> 'phat_sinh' = 'null', 'HST khác → null'; end $$;
reset role;

rollback;
