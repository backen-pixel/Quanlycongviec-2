-- Kiểm sinh việc tự động khi thẻ CRM chuyển Lead → Deal → Khách (sinh_viec_mau / sinh_viec_tu_mau, chuyen_buoc) và khi giao phụ trách sau (575). ROLLBACK.
-- Pipeline mặc định: b1 b2 b3(lead, cờ sang Deal) · b5 b6(deal, chốt, cờ sang Khách) · b8 b9(khách).
-- Mỗi bước so tóm tắt "bộ | cột | mã:tổng/có người/đang chờ".
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000140101', 'q140b@t.local'), ('00000000-0000-0000-0000-000000140102', 's140b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000140a01', 'h-140b', 'H140b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000140c01', '30000000-0000-0000-0000-000000140a01', 'ct140b', 'CT 140b');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000140c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000140a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000140101', '30000000-0000-0000-0000-000000140a01', '00000000-0000-0000-0000-000000140101', 'QT 140b', '2024-01-01'),
  ('20000000-0000-0000-0000-000000140102', '30000000-0000-0000-0000-000000140a01', '00000000-0000-0000-0000-000000140102', 'Sale 140b', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000140101', '10000000-0000-0000-0000-000000140c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000140102', '10000000-0000-0000-0000-000000140c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000140a01', '20000000-0000-0000-0000-000000140101');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000140c01'), ('hst', '30000000-0000-0000-0000-000000140a01'),
  ('sale', '20000000-0000-0000-0000-000000140102'), ('boL', gen_random_uuid()), ('boD', gen_random_uuid());
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select ma_chuan, id from public.module_buoc where module_id = pg_temp.v('crm');

-- bộ Lead (b1–b3) và bộ Deal (b5, b6, b8, b9) của công ty, mỗi cột một việc
insert into public.module_viec_bo (id, module_id, he_sinh_thai_id, loai, ten, mac_dinh, cong_ty_id) values
  (pg_temp.v('boL'), pg_temp.v('crm'), pg_temp.v('hst'), 'lead', 'Lead', true, pg_temp.v('ct')),
  (pg_temp.v('boD'), pg_temp.v('crm'), pg_temp.v('hst'), 'deal', 'Deal', true, pg_temp.v('ct'));
insert into public.module_viec_mau (module_id, he_sinh_thai_id, bo_id, ma_chuan, tieu_de)
select pg_temp.v('crm'), pg_temp.v('hst'), pg_temp.v(b), m, b || '-' || m
from (values ('boL', 'b1'), ('boL', 'b2'), ('boL', 'b3'), ('boD', 'b5'), ('boD', 'b6'), ('boD', 'b8'), ('boD', 'b9')) x(b, m);

create function pg_temp.tt(p uuid) returns text language sql as $$
  select (select string_agg(x.ten, '+' order by x.ten) from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id where g.ban_ghi_id = p)
    || ' | ' || (select s.ma_chuan from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = p)
    || ' | ' || coalesce((select string_agg(ma_chuan || ':' || n || '/' || co_nguoi || '/' || cho, ' ' order by ma_chuan) from (
      select ma_chuan, count(*) n, count(nguoi_lam_id) co_nguoi, count(*) filter (where cho_giai_doan) cho
      from public.ban_ghi_viec where ban_ghi_id = p group by 1) s), '-');
$$;
grant execute on function pg_temp.tt(uuid) to authenticated;
create function pg_temp.ky(p uuid, p_mong text, p_buoc text) returns void language plpgsql as $$
begin assert pg_temp.tt(p) = p_mong, p_buoc || ': ' || pg_temp.tt(p); end $$;
grant execute on function pg_temp.ky(uuid, text, text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000140101');
do $$ declare a uuid; begin
  -- A: lead có phụ trách đi hết đường
  a := public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'A', 'phu_trach_id', pg_temp.v('sale')));
  perform pg_temp.ky(a, 'Lead | b1 | b1:1/1/0 b2:1/0/1 b3:1/0/1', 'tạo lead: gắn bộ Lead, việc cột đang đứng có người, cột sau chờ');
  perform public.chuyen_buoc(a, pg_temp.v('b2'));
  perform pg_temp.ky(a, 'Lead | b2 | b1:1/1/0 b2:1/1/0 b3:1/0/1', 'sang b2: việc chờ của b2 bật, giao phụ trách');
  perform public.chuyen_buoc(a, pg_temp.v('b3'));
  perform pg_temp.ky(a, 'Deal+Lead | b5 | b1:1/1/0 b2:1/1/0 b3:1/1/0 b5:1/1/0 b6:1/0/1 b8:1/0/1 b9:1/0/1',
    'cột cờ sang Deal: gắn bộ Deal, sinh việc Deal (b5 có người, sau chờ)');
  assert (select chuyen_deal_luc is not null from public.ban_ghi where id = a), 'ghi giờ chuyển Deal';
  perform public.chuyen_buoc(a, pg_temp.v('b2'), 'khách đổi ý, tư vấn lại');
  perform public.chuyen_buoc(a, pg_temp.v('b5'));
  perform pg_temp.ky(a, 'Deal+Lead | b5 | b1:1/1/0 b2:1/1/0 b3:1/1/0 b5:1/1/0 b6:1/0/1 b8:1/0/1 b9:1/0/1',
    'trả về Lead rồi sang Deal lại: không gắn bộ thứ hai, không sinh trùng');
  perform public.chuyen_buoc(a, pg_temp.v('b6'));
  perform pg_temp.ky(a, 'Deal+Lead | b8 | b1:1/1/0 b2:1/1/0 b3:1/1/0 b5:1/1/0 b6:1/1/0 b8:1/1/0 b9:1/0/1',
    'chốt (cờ sang Khách): bật việc b6 và b8 — cột Khách dùng bộ Deal');
  perform public.chuyen_buoc(a, pg_temp.v('b9'));
  perform pg_temp.ky(a, 'Deal+Lead | b9 | b1:1/1/0 b2:1/1/0 b3:1/1/0 b5:1/1/0 b6:1/1/0 b8:1/1/0 b9:1/1/0', 'sang b9');
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = a and nguoi_lam_id is distinct from pg_temp.v('sale')) = 0,
    'mọi việc giao cho phụ trách';

  -- B: lead nhảy thẳng sang cột Deal (không qua cột cờ)
  a := public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'B', 'phu_trach_id', pg_temp.v('sale')));
  perform public.chuyen_buoc(a, pg_temp.v('b5'));
  perform pg_temp.ky(a, 'Deal+Lead | b5 | b1:1/1/0 b2:1/0/1 b3:1/0/1 b5:1/1/0 b6:1/0/1 b8:1/0/1 b9:1/0/1', 'b1 → b5 thẳng: sinh việc Deal');
end $$;
reset role;

-- 575: lead từ kênh (insert thẳng, chưa phụ trách) → việc cột b1 trống người; giao Sale sau → điền Sale + báo; việc chờ, việc giao phòng ban không đụng
insert into t values ('K', gen_random_uuid()), ('qt', '20000000-0000-0000-0000-000000140101');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de)
values (pg_temp.v('K'), pg_temp.v('hst'), pg_temp.v('ct'), pg_temp.v('crm'), pg_temp.v('b1'), 9001, 'K từ kênh');
select pg_temp.ky(pg_temp.v('K'), 'Lead | b1 | b1:1/0/0 b2:1/0/1 b3:1/0/1', 'lead từ kênh: việc b1 chưa có người');
insert into public.phong_ban (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000140101', pg_temp.v('ct'), 'PB 140b');
update public.ban_ghi_viec set phong_ban_id = '40000000-0000-0000-0000-000000140101', mau_id = null, ma_chuan = 'pb', cho_giai_doan = false
where id = (select id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('K') and ma_chuan = 'b3');
select pg_temp.la('00000000-0000-0000-0000-000000140101');
select public.sua_ban_ghi(pg_temp.v('K'), jsonb_build_object('phu_trach_id', pg_temp.v('sale')));
reset role;
select pg_temp.ky(pg_temp.v('K'), 'Lead | b1 | b1:1/1/0 b2:1/0/1 pb:1/0/0', 'giao phụ trách sau: việc b1 có người; việc chờ b2, việc giao phòng ban vẫn trống');
do $$ begin
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('K') and ma_chuan = 'b1') = pg_temp.v('sale'), 'người làm = phụ trách mới';
  assert exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('K') and nhan_vien_id = pg_temp.v('sale') and noi_dung like 'Bạn có việc mới: boL-b1%'),
    'Sale được báo việc mới';
end $$;
-- đổi phụ trách Sale → QT: việc đã có người giữ nguyên
select pg_temp.la('00000000-0000-0000-0000-000000140101');
select public.sua_ban_ghi(pg_temp.v('K'), jsonb_build_object('phu_trach_id', pg_temp.v('qt')));
select public.chuyen_buoc(pg_temp.v('K'), pg_temp.v('b2'));
reset role;
do $$ begin
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('K') and ma_chuan = 'b1') = pg_temp.v('sale'), 'đổi phụ trách không chuyển việc đã giao';
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('K') and ma_chuan = 'b2') = pg_temp.v('qt'), 'sang b2: việc chờ giao phụ trách hiện tại';
end $$;

-- 576: deal đổi công ty CT → CT2: gỡ bộ của CT, xoá việc chưa xong của bộ đó (việc đã xong giữ), gắn bộ Deal của CT2, việc giao phụ trách mới
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000140c02', pg_temp.v('hst'), 'ct140c', 'CT2 140b');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000140c02', k.id, k.he_sinh_thai_id from public.khoi k where k.he_sinh_thai_id = pg_temp.v('hst') and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values (pg_temp.v('qt'), '10000000-0000-0000-0000-000000140c02', 'quan_tri', '2024-01-01');
insert into t values ('ct2', '10000000-0000-0000-0000-000000140c02'), ('boD2', gen_random_uuid());
insert into public.module_viec_bo (id, module_id, he_sinh_thai_id, loai, ten, mac_dinh, cong_ty_id)
values (pg_temp.v('boD2'), pg_temp.v('crm'), pg_temp.v('hst'), 'deal', 'Deal CT2', true, pg_temp.v('ct2'));
insert into public.module_viec_mau (module_id, he_sinh_thai_id, bo_id, ma_chuan, tieu_de)
values (pg_temp.v('crm'), pg_temp.v('hst'), pg_temp.v('boD2'), 'b5', 'boD2-b5'), (pg_temp.v('crm'), pg_temp.v('hst'), pg_temp.v('boD2'), 'b6', 'boD2-b6');
select pg_temp.la('00000000-0000-0000-0000-000000140101');
do $$ declare a uuid; begin
  a := public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'D', 'phu_trach_id', pg_temp.v('sale')));
  insert into t values ('D', a);
  perform public.chuyen_buoc(a, pg_temp.v('b5'));
end $$;
reset role;
update public.ban_ghi_viec set xong_luc = now() where ban_ghi_id = pg_temp.v('D') and ma_chuan = 'b1';
select pg_temp.la('00000000-0000-0000-0000-000000140101');
select public.doi_cong_ty_crm(pg_temp.v('D'), pg_temp.v('ct2'), null, 'khách ở tỉnh khác');
reset role;
select pg_temp.ky(pg_temp.v('D'), 'Deal CT2 | b5 | b1:1/1/0 b5:1/1/0 b6:1/0/1', 'đổi công ty: chỉ còn bộ CT2; việc b1 đã xong giữ lại');
do $$ begin
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('D') and tieu_de = 'boD2-b5') = pg_temp.v('qt'), 'việc mới giao phụ trách ở CT2';
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('D') and xong_luc is null and nguoi_lam_id = pg_temp.v('sale')),
    'Sale công ty cũ không còn việc mở trên thẻ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000140101');
select public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('D'), 'đổi nhầm công ty');
reset role;
select pg_temp.ky(pg_temp.v('D'), 'Deal | b5 | b1:1/1/0 b5:1/1/0 b6:1/0/1 b8:1/0/1 b9:1/0/1', 'khôi phục: về bộ Deal của công ty cũ');
do $$ begin
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('D') and tieu_de = 'boD-b5') = pg_temp.v('sale'), 'khôi phục: việc giao lại Sale';
end $$;

-- công ty chưa có bộ Deal, không có bộ dùng chung: sang Deal không gắn bộ, không sinh việc, không lỗi
update public.module_viec_bo set mac_dinh = false where id = pg_temp.v('boD');
select pg_temp.la('00000000-0000-0000-0000-000000140101');
do $$ declare a uuid; begin
  a := public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C', 'phu_trach_id', pg_temp.v('sale')));
  perform public.chuyen_buoc(a, pg_temp.v('b5'));
  perform pg_temp.ky(a, 'Lead | b5 | b1:1/1/0 b2:1/0/1 b3:1/0/1', 'không có bộ Deal tự động → không việc Deal');
end $$;
reset role;

rollback;
