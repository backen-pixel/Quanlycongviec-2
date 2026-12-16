-- Kiểm 603 (T-454 hậu kiểm PR #29, mục A.3): người đã đổi công ty chỉ TỰ khôi phục khi đủ bốn điều — còn xem được thẻ, còn làm ở công ty
--   cũ, trong 7 ngày, công ty nhận chưa làm gì trên thẻ sau lúc đổi; người quản lý thẻ ở công ty nhận và quản trị HST khôi phục như cũ.
--   Cờ khoi_phuc_duoc của dải (doi_cong_ty_crm_gan_nhat) phải khớp cổng thật của khoi_phuc_doi_cong_ty_crm.
--   Chéo công ty: người công ty C, người đã rời công ty cũ (sang C), quản trị HST. Fixture như 572. Trước 603 (--max 602): đỏ ở mục (a). ROLLBACK.
--   Soát vòng 1 PR-2: "đã làm" đếm thêm việc cần làm (d10), chăm sóc (d11), phát sinh (d12), dòng hàng kể cả chỉ đổi giá vốn (d9); đợt thanh toán
--   (d13, đã có nhật ký) là đối chứng; nhật ký hệ thống tự ghi (người null) không chặn (d5). Trên 2c144fa: đỏ ở mục (c3).
--   Codex vòng 1 PR-2: việc / tệp CÓ SẴN trước lúc đổi — B ghi kết quả việc (d14), sửa ghi chú tệp (d15), mở lại việc đã xong (d16) qua đúng RPC
--   giao diện gọi → Sale bị chặn cả cờ lẫn RPC; việc có sẵn mà B không đụng (d5) không chặn đường đúng. Trên 2bc580a: đỏ ở mục (c4).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (A) · 02 SALE2 (A, sẽ rời A sang C) · 03 QL B (quản trị B) · 04 NV C · 05 QT HST
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006030' || x)::uuid, 'u603' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000603a01', 'h-603', 'H603');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000603c01', '30000000-0000-0000-0000-000000603a01', 'a603', 'Công ty A 603'),
  ('10000000-0000-0000-0000-000000603c02', '30000000-0000-0000-0000-000000603a01', 'b603', 'Công ty B 603'),
  ('10000000-0000-0000-0000-000000603c03', '30000000-0000-0000-0000-000000603a01', 'c603', 'Công ty C 603');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k join public.cong_ty c on c.he_sinh_thai_id = k.he_sinh_thai_id
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000603a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006030' || x)::uuid, '30000000-0000-0000-0000-000000603a01', ('00000000-0000-0000-0000-0000006030' || x)::uuid, 'NV 603-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000603001', '10000000-0000-0000-0000-000000603c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000603002', '10000000-0000-0000-0000-000000603c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000603003', '10000000-0000-0000-0000-000000603c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000603004', '10000000-0000-0000-0000-000000603c03', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000603a01', '20000000-0000-0000-0000-000000603005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
-- giả "đã qua một lúc": lùi giờ lần đổi gần nhất của thẻ (trong một giao dịch now() đứng yên)
create function pg_temp.lui(k text, p interval) returns void language sql security definer as $$
  update public.ban_ghi_chuyen_ct set luc = luc - p where id = (select id from public.ban_ghi_chuyen_ct where ban_ghi_id = pg_temp.v(k) order by luc desc limit 1) $$;
create function pg_temp.duoc(k text) returns boolean language sql as $$ select (public.doi_cong_ty_crm_gan_nhat(pg_temp.v(k)) ->> 'khoi_phuc_duoc')::boolean $$;
grant execute on function pg_temp.duoc(text) to authenticated;
create function pg_temp.kp(k text) returns text language sql as $$
  select pg_temp.loi(format('select public.khoi_phuc_doi_cong_ty_crm(%L, %L)', pg_temp.v(k), 'Đưa về')) $$;
grant execute on function pg_temp.kp(text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000603a01'), ('a', '10000000-0000-0000-0000-000000603c01'),
  ('b', '10000000-0000-0000-0000-000000603c02'), ('c', '10000000-0000-0000-0000-000000603c03'),
  ('sale', '20000000-0000-0000-0000-000000603001'), ('sale2', '20000000-0000-0000-0000-000000603002'), ('qlb', '20000000-0000-0000-0000-000000603003'),
  ('nvc', '20000000-0000-0000-0000-000000603004'), ('qt', '20000000-0000-0000-0000-000000603005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select 'd_mo', id from public.module_buoc where pipeline_id = (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
do $$ begin assert pg_temp.v('crm') is not null and pg_temp.v('d_mo') is not null, 'fixture: có CRM và giai đoạn deal'; end $$;

-- 16 deal của A: d6 Sale2 phụ trách, còn lại Sale phụ trách
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
select ('50000000-0000-0000-0000-000000603b' || lpad(i::text, 2, '0'))::uuid, pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 60 + i, 'Deal 603-' || i,
  case when i = 6 then pg_temp.v('sale2') else pg_temp.v('sale') end, pg_temp.v('sale') from generate_series(1, 16) i;
insert into t select 'd' || i, ('50000000-0000-0000-0000-000000603b' || lpad(i::text, 2, '0'))::uuid from generate_series(1, 16) i;
-- Codex vòng 1: việc / tệp Sale lập TRƯỚC lúc đổi (dữ liệu giả) — d14 việc đang làm, d15 tệp, d16 việc đã xong (xong trước lúc đổi), d5 việc B không đụng
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, tao_boi) values
  ('90000000-0000-0000-0000-000000603e14', pg_temp.v('d14'), 'Khảo sát (giả)', pg_temp.v('sale'), current_date + 3, pg_temp.v('sale')),
  ('90000000-0000-0000-0000-000000603e05', pg_temp.v('d5'), 'Gọi lại khách (giả)', pg_temp.v('sale'), current_date + 3, pg_temp.v('sale'));
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, tao_boi, xong_luc, xong_boi) values
  ('90000000-0000-0000-0000-000000603e16', pg_temp.v('d16'), 'Đo đạc (giả)', pg_temp.v('sale'), current_date, pg_temp.v('sale'), now() - interval '2 hours', pg_temp.v('sale'));
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, tao_boi)
values ('90000000-0000-0000-0000-000000603f15', pg_temp.v('d15'), 'test-603/d15/ban-ve.pdf', 'ban-ve.pdf', 'application/pdf', 100, pg_temp.v('sale'));
-- d5 (đường đúng) và d9 có dòng hàng từ trước lúc đổi (dữ liệu giả); giá trị thẻ khớp tổng dòng → sửa riêng giá vốn không đổi tổng, không ghi nhật ký
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia)
select pg_temp.v(k), 1, 'Tủ bếp dưới (giả)', 'md', 3, 1000000 from unnest(array['d5', 'd9']) k;
insert into public.ban_ghi_nhay_cam (ban_ghi_id, gia_tri)
select ban_ghi_id, sum(thanh_tien + tien_thue) from public.ban_ghi_dong where ban_ghi_id in (pg_temp.v('d5'), pg_temp.v('d9')) group by ban_ghi_id;

select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  perform public.doi_cong_ty_crm(pg_temp.v('d' || i), pg_temp.v('b'), null, 'Tạo nhầm công ty') from generate_series(1, 16) i where i <> 6;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000603002');
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d6'), pg_temp.v('b'), null, 'Tạo nhầm công ty'); end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi where id in (select v from t where k ~ '^d[0-9]+$') and cong_ty_id = pg_temp.v('b')) = 16, 'fixture: 16 thẻ đã sang B';
  assert (select count(*) from public.ban_ghi_viec where id in ('90000000-0000-0000-0000-000000603e14', '90000000-0000-0000-0000-000000603e05',
            '90000000-0000-0000-0000-000000603e16')) = 3 and exists (select 1 from public.ban_ghi_tep where id = '90000000-0000-0000-0000-000000603f15'),
    'fixture: việc / tệp có sẵn vẫn ở thẻ sau lúc đổi';
end $$;

-- ── (a) quản trị B gỡ Sale khỏi d1: Sale không còn dải, gọi thẳng khôi phục cũng bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000603003');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('d1'), '[]'::jsonb, array[pg_temp.v('sale')]); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  assert public.doi_cong_ty_crm_gan_nhat(pg_temp.v('d1')) is null, '(a) bị gỡ: không còn dải';
  assert pg_temp.kp('d1') like 'Chỉ người đã đổi%', '(a) bị gỡ: gọi thẳng cũng chặn';
end $$;

-- ── (b) CHÉO CÔNG TY — Sale2 rời A sang C: còn Theo dõi chéo nên thấy dải, nhưng không có nút và không khôi phục được ──
reset role;
update public.thanh_vien set den_ngay = current_date - 1 where nhan_vien_id = pg_temp.v('sale2') and cong_ty_id = pg_temp.v('a');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values (pg_temp.v('sale2'), pg_temp.v('c'), 'nhan_vien', current_date);
select pg_temp.la('00000000-0000-0000-0000-000000603002');
do $$ begin
  assert public.doi_cong_ty_crm_gan_nhat(pg_temp.v('d6')) is not null and not pg_temp.duoc('d6'), '(b) rời A: thấy dải, không có nút';
  assert pg_temp.kp('d6') like 'Chỉ người đã đổi%', '(b) rời A: không khôi phục';
end $$;

-- ── (c1) quá 7 ngày: Sale không khôi phục d2; quản trị B (quản lý thẻ ở công ty hiện tại) vẫn có nút và khôi phục được ──
select pg_temp.lui('d2', interval '8 days');
select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  assert not pg_temp.duoc('d2'), '(c1) quá hạn: không có nút';
  assert pg_temp.kp('d2') like 'Đã quá 7 ngày%', '(c1) quá hạn: chặn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000603003');
do $$ begin
  assert pg_temp.duoc('d2'), '(c1) quản trị B có nút';
  perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d2'), 'B trả lại A');
end $$;
reset role;
do $$ begin assert (pg_temp.bg('d2')).cong_ty_id = pg_temp.v('a'), '(c1) quản trị B khôi phục được'; end $$;

-- ── (c2) B đã làm trên thẻ sau lúc đổi: bình luận (d3), sửa thẻ (d4), lập báo giá rồi từ chối (d7), tải tệp (d8) → Sale bị chặn "đã làm" ──
reset role;
select pg_temp.lui('d' || i, interval '1 hour') from generate_series(3, 16) i where i <> 6;
insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (pg_temp.v('d3'), pg_temp.v('qlb'), 'Ghi chú nội bộ của B (dữ liệu giả)');
insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien)
values (pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('d7'), 'bao_gia', 1, 'tu_choi', 1000000);
insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, tao_boi)
values (pg_temp.v('d8'), 'test-603/d8/ban-ve.pdf', 'ban-ve.pdf', 'application/pdf', 100, pg_temp.v('qlb'));
select pg_temp.la('00000000-0000-0000-0000-000000603003');
reset role;   -- giữ jwt của quản trị B: nhật ký ghi người sửa là quản trị B
update public.ban_ghi set mo_ta = 'B đã khảo sát' where id = pg_temp.v('d4');
select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  assert not pg_temp.duoc('d3') and not pg_temp.duoc('d4') and not pg_temp.duoc('d7') and not pg_temp.duoc('d8'), '(c2) B đã làm: không có nút';
  assert pg_temp.kp('d3') like 'Công ty "Công ty B 603" đã làm%', '(c2) bình luận của B: chặn';
  assert pg_temp.kp('d4') like 'Công ty "Công ty B 603" đã làm%', '(c2) B sửa thẻ: chặn';
  assert pg_temp.kp('d7') like 'Công ty "Công ty B 603" đã làm%', '(c2) B lập báo giá (đã từ chối): chặn';
  assert pg_temp.kp('d8') like 'Công ty "Công ty B 603" đã làm%', '(c2) B tải tệp: chặn';
end $$;

-- ── (c3) soát vòng 1: B giao việc (d10), ghi chăm sóc (d11), ghi phát sinh (d12), sửa RIÊNG giá vốn dòng hàng (d9, tổng không đổi nên
--        không có nhật ký), sửa đợt thanh toán (d13, đối chứng: luu_dot_tt có ghi nhật ký) → Sale bị chặn "đã làm", câu báo nêu đúng các loại ──
reset role;
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, tao_boi)
values (pg_temp.v('d10'), 'Việc của B (giả)', pg_temp.v('qlb'), current_date + 3, pg_temp.v('qlb'));
insert into public.ban_ghi_cham_soc (ban_ghi_id, nguoi_id, ghi_chu) values (pg_temp.v('d11'), pg_temp.v('qlb'), 'Chăm sóc nội bộ của B (giả)');
insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_tien, ghi_chu, nguoi_tao)
values (pg_temp.v('d12'), 'Thêm tủ (giả)', true, 500000, 'B ghi (giả)', pg_temp.v('qlb'));
-- mỗi lần lưu thật là một giao dịch riêng; test chạy trong MỘT giao dịch nên bọc lần lưu của B bằng savepoint (dòng hàng mang mã giao dịch con, mới hơn lần đổi)
select pg_temp.la('00000000-0000-0000-0000-000000603003');
savepoint b_sua_dong;
select public.luu_dong_ban_ghi(pg_temp.v('d9'), '[{"ten": "Tủ bếp dưới (giả)", "don_vi": "md", "so_luong": 3, "don_gia": 1000000, "gia_von": 700000}]');
release savepoint b_sua_dong;
do $$ begin perform public.luu_dot_tt(pg_temp.v('d13'), '[{"ten": "Cọc (giả)", "so_tien": 1000000}]'); end $$;
reset role;
-- nhật ký do hệ thống tự ghi (người null) trên d5 sau lúc đổi: không tính là công ty nhận đã làm (d5 = đường đúng bên dưới)
select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
values (null, 'ban_ghi', pg_temp.v('d5')::text, 'UPDATE', pg_temp.v('b'), pg_temp.v('hst'));
do $$ begin
  assert (select gia_von from public.ban_ghi_dong where ban_ghi_id = pg_temp.v('d9')) = 700000
     and not exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('d9')::text and bang = 'ban_ghi_nhay_cam' and hanh_dong = 'UPDATE'),
    'fixture: B chỉ đổi giá vốn d9, tổng không đổi nên không có nhật ký';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = pg_temp.v('d5')::text and nguoi is null and bang = 'ban_ghi'), 'fixture: nhật ký hệ thống d5';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  assert not pg_temp.duoc('d9') and not pg_temp.duoc('d10') and not pg_temp.duoc('d11') and not pg_temp.duoc('d12') and not pg_temp.duoc('d13'),
    '(c3) B đã làm: không có nút';
  assert pg_temp.kp('d9') like 'Công ty "Công ty B 603" đã làm%', '(c3) B sửa riêng giá vốn dòng hàng: chặn';
  assert pg_temp.kp('d10') like 'Công ty "Công ty B 603" đã làm%', '(c3) việc cần làm của B: chặn';
  assert pg_temp.kp('d11') like 'Công ty "Công ty B 603" đã làm%', '(c3) chăm sóc của B: chặn';
  assert pg_temp.kp('d12') like 'Công ty "Công ty B 603" đã làm%', '(c3) phát sinh của B: chặn';
  assert pg_temp.kp('d13') like 'Công ty "Công ty B 603" đã làm%', '(c3) đối chứng: đợt thanh toán của B (có nhật ký) chặn';
  assert pg_temp.kp('d10') like '%việc cần làm%chăm sóc%dòng hàng%đợt thanh toán%phát sinh%', '(c3) câu báo nêu đúng các loại được đếm';
end $$;

-- ── (c4) Codex vòng 1: B sửa việc / tệp CÓ SẴN từ trước lúc đổi qua đúng RPC giao diện gọi — không đổi tao_luc, không ghi nhật ký; mở lại việc
--        đã xong thì xong_luc / xong_boi bị xoá → Sale vẫn bị chặn (cờ khoi_phuc_duoc lẫn RPC); việc có sẵn của d5 B không đụng ──
select pg_temp.la('00000000-0000-0000-0000-000000603003');
do $$ begin
  perform public.luu_viec_ban_ghi(pg_temp.v('d14'), '90000000-0000-0000-0000-000000603e14',
    '{"ket_qua": "Kết quả khảo sát của B (giả)", "mo_ta": "Ghi chú nội bộ của B (giả)"}');
  perform public.sua_tep_ban_ghi('90000000-0000-0000-0000-000000603f15', '{"ghi_chu": "Ghi chú tệp của B (giả)", "nhom": "ban_ve"}');
  perform public.luu_viec_ban_ghi(pg_temp.v('d16'), '90000000-0000-0000-0000-000000603e16', '{"xong": false}');
end $$;
reset role;
do $$ begin
  assert (select ket_qua from public.ban_ghi_viec where id = '90000000-0000-0000-0000-000000603e14') = 'Kết quả khảo sát của B (giả)'
     and (select ghi_chu from public.ban_ghi_tep where id = '90000000-0000-0000-0000-000000603f15') = 'Ghi chú tệp của B (giả)'
     and (select xong_luc is null and xong_boi is null from public.ban_ghi_viec where id = '90000000-0000-0000-0000-000000603e16'),
    'fixture: B đã sửa việc d14, tệp d15, mở lại việc d16 (dấu "đánh xong" mất)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  assert not pg_temp.duoc('d14') and not pg_temp.duoc('d15') and not pg_temp.duoc('d16'), '(c4) B sửa việc / tệp có sẵn, mở lại việc: không có nút';
  assert pg_temp.kp('d14') like 'Công ty "Công ty B 603" đã làm%', '(c4) B ghi kết quả việc có sẵn: chặn';
  assert pg_temp.kp('d15') like 'Công ty "Công ty B 603" đã làm%', '(c4) B sửa ghi chú tệp có sẵn: chặn';
  assert pg_temp.kp('d16') like 'Công ty "Công ty B 603" đã làm%', '(c4) B mở lại việc đã xong: chặn';
end $$;

-- ── CHÉO CÔNG TY — quản trị HST: nhánh quản lý giữ nguyên, có nút và khôi phục được cả thẻ B đã làm (d3) ──
select pg_temp.la('00000000-0000-0000-0000-000000603005');
do $$ begin
  assert pg_temp.duoc('d3'), 'quản trị HST có nút trên thẻ B đã làm';
  perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d3'), 'HST trả lại A');
end $$;
reset role;
do $$ begin assert (pg_temp.bg('d3')).cong_ty_id = pg_temp.v('a'), 'quản trị HST khôi phục được'; end $$;

-- ── đường đúng: Sale (còn ở A, còn Theo dõi) khôi phục d5 sau 1 giờ, B chưa làm gì; người công ty C thì không ──
select pg_temp.la('00000000-0000-0000-0000-000000603004');
do $$ begin
  assert public.doi_cong_ty_crm_gan_nhat(pg_temp.v('d5')) is null, 'công ty C không thấy dải';
  assert pg_temp.kp('d5') like 'Chỉ người đã đổi%', 'công ty C không khôi phục';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000603001');
do $$ begin
  assert pg_temp.duoc('d5'), 'đường đúng: có nút';
  perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d5'), 'Đổi nhầm, đưa về');
end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('d5')).cong_ty_id = pg_temp.v('a') and (pg_temp.bg('d5')).phu_trach_id = pg_temp.v('sale'), 'đường đúng: về A, phụ trách là Sale';
  assert (select count(*) from public.ban_ghi where id in (pg_temp.v('d1'), pg_temp.v('d4'), pg_temp.v('d6'), pg_temp.v('d7'), pg_temp.v('d8'),
            pg_temp.v('d9'), pg_temp.v('d10'), pg_temp.v('d11'), pg_temp.v('d12'), pg_temp.v('d13'), pg_temp.v('d14'), pg_temp.v('d15'), pg_temp.v('d16'))
          and cong_ty_id = pg_temp.v('b')) = 13, 'các thẻ bị chặn còn ở B';
  assert exists (select 1 from public.ban_ghi_viec where id = '90000000-0000-0000-0000-000000603e05' and ban_ghi_id = pg_temp.v('d5')),
    'đường đúng: việc có sẵn (B không đụng) không chặn, đi theo thẻ về A';
end $$;

rollback;
