-- Kiểm 640: du_an_tong_quan(công ty[, của tôi]) = { ds: ds_du_an | ds_du_an_cua_toi, can: du_an_can_xu_ly } cho từng vai, so với THÂN CŨ (287) của
--   du_an_can_xu_ly chép nguyên vào hàm đối chứng; du_an_can_xu_ly sau 640 vẫn ra đúng như cũ; dem_chang_truc sau 640 = thân 610.
--   QUYỀN: hàm nội bộ du_an_can_xu_ly_tu không ai gọi thẳng được (đưa danh sách của người khác vào là lộ việc phát sinh trên thẻ không được xem);
--   chéo công ty: nhân viên bán không phụ trách, quản đốc xưởng, HST khác không thấy dự án, không thấy dòng nào; chưa đăng nhập bị chặn. ROLLBACK.
--   Dữ liệu mẫu = của test 287 (đổi mã 287 → 640, bỏ phần hoá đơn).
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách deal) · 03 QĐ (quản đốc xưởng) · 04 SALE2 (nhân viên bán, không phụ trách) · 05 NGOÀI (HST khác)
-- 06 TV (không dùng ở test này)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006280' || x)::uuid, 'u628' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000628a01', 'h-628', 'H628'), ('30000000-0000-0000-0000-000000628a02', 'h-628b', 'H628B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000628c01', '30000000-0000-0000-0000-000000628a01', 'ban628', 'Bán 628'),
  ('10000000-0000-0000-0000-000000628c02', '30000000-0000-0000-0000-000000628a01', 'xuong628', 'Xưởng 628'),
  ('10000000-0000-0000-0000-000000628c09', '30000000-0000-0000-0000-000000628a02', 'ct628x', 'HST khác 628');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000628c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000628a01'::uuid),
  ('10000000-0000-0000-0000-000000628c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000628a01'::uuid),
  ('10000000-0000-0000-0000-000000628c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000628a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006280' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000628a02' else '30000000-0000-0000-0000-000000628a01' end::uuid,
       ('00000000-0000-0000-0000-0000006280' || x)::uuid, 'NV 628-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000628001', '10000000-0000-0000-0000-000000628c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000628002', '10000000-0000-0000-0000-000000628c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000628003', '10000000-0000-0000-0000-000000628c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000628004', '10000000-0000-0000-0000-000000628c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000628005', '10000000-0000-0000-0000-000000628c09', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000628006', '10000000-0000-0000-0000-000000628c02', 'quan_doc_xuong', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000628a01', '20000000-0000-0000-0000-000000628001'), ('30000000-0000-0000-0000-000000628a02', '20000000-0000-0000-0000-000000628005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- lấy dự án theo tên deal, thẻ theo module_ma, dòng cần xử lý theo loại (+ tên dự án) — không theo thứ tự
create function pg_temp.da(d jsonb, ten text) returns jsonb language sql as $$ select x from jsonb_array_elements(d) x where x ->> 'tieu_de' = ten $$;
create function pg_temp.the(p jsonb, ma text) returns jsonb language sql as $$ select x from jsonb_array_elements(p -> 'the') x where x ->> 'module_ma' = ma limit 1 $$;
create function pg_temp.dong(c jsonb, loai text, ten text default null) returns jsonb language sql as $$
  select coalesce(jsonb_agg(x), '[]') from jsonb_array_elements(c) x where x ->> 'loai' = loai and (ten is null or x ->> 'tieu_de' = ten) $$;
grant execute on function pg_temp.da(jsonb, text), pg_temp.the(jsonb, text), pg_temp.dong(jsonb, text, text) to authenticated;

insert into t values ('ban', '10000000-0000-0000-0000-000000628c01'), ('xuong', '10000000-0000-0000-0000-000000628c02'),
  ('qt', '20000000-0000-0000-0000-000000628001'), ('sale', '20000000-0000-0000-0000-000000628002'), ('qd', '20000000-0000-0000-0000-000000628003');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000628a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd_thang', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'sx_xong', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'thang' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));

-- Dự án (deal ở công ty bán, SALE phụ trách; thẻ Sản xuất / Lắp đặt ở xưởng). Cột: lap / xong_kh / giao = lệch ngày so với hôm nay;
--   het / tao / nhan = kết thúc / tạo / tiếp nhận cách đây mấy ngày (null = chưa).
--   CBG  chờ bàn giao: deal thắng 3 ngày trước, chưa có thẻ nào          · RỜI  deal chưa chốt, không thẻ → không phải dự án
--   CXN  chờ xưởng nhận: thẻ SX tạo 2 ngày trước, chưa tiếp nhận          · SX   đang sản xuất, hạn hoàn thiện qua 2 ngày (trễ)
--   SXLD đang sản xuất dù thẻ Lắp đặt đã lập sẵn; ngày lắp còn 2 ngày     · CG   SX xong 2 ngày, chưa có thẻ Lắp đặt
--   CG2  SX xong, thẻ Lắp đặt chưa nhận                                    · GL   giao, lắp: thẻ lắp đã nhận, có ngày lấy hàng
--   CTT  lắp xong, hoá đơn còn phải thu                                    · XONG lắp xong, không hoá đơn
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ngay_lap, ngay_xong_kh, ngay_giao, ket_thuc_luc, tao_luc, tiep_nhan_luc)
select ('50000000-0000-0000-0000-000000628b' || v.ma)::uuid, '30000000-0000-0000-0000-000000628a01', pg_temp.v(v.cty), pg_temp.v(v.md), pg_temp.v(v.buoc), v.so, v.ten,
       pg_temp.v(case v.cty when 'ban' then 'sale' else 'qd' end), pg_temp.v('qt'), current_date + v.lap, current_date + v.xong_kh, current_date + v.giao,
       now() - make_interval(days => v.het), now() - make_interval(days => coalesce(v.tao, 9)), now() - make_interval(days => v.nhan)
from (values
  ('01', 'ban', 'crm', 'd_thang', 1, 'CBG', null, null, null, 3, null, null),
  ('09', 'ban', 'crm', 'd1', 9, 'RỜI', null, null, null, null, null, null),
  ('02', 'ban', 'crm', 'd1', 2, 'CXN', null, null, null, null, null, null),   ('12', 'xuong', 'san_xuat', 'sx_dau', 2, 'SX của CXN', null, null, null, null, 2, null),
  ('03', 'ban', 'crm', 'd1', 3, 'SX', 10, null, null, null, null, null),      ('13', 'xuong', 'san_xuat', 'sx_dau', 3, 'SX của SX', 10, -2, null, null, 5, 1),
  ('04', 'ban', 'crm', 'd1', 4, 'SXLD', 2, null, null, null, null, null),     ('14', 'xuong', 'san_xuat', 'sx_dau', 4, 'SX của SXLD', null, null, null, null, 5, 1),
                                                                               ('24', 'xuong', 'ldvc', 'ld_dau', 4, 'LĐ của SXLD', 2, null, null, null, 4, null),
  ('05', 'ban', 'crm', 'd1', 5, 'CG', 20, null, null, null, null, null),      ('15', 'xuong', 'san_xuat', 'sx_xong', 5, 'SX của CG', 20, 1, null, 2, 8, 7),
  ('06', 'ban', 'crm', 'd1', 6, 'CG2', 20, null, null, null, null, null),     ('16', 'xuong', 'san_xuat', 'sx_xong', 6, 'SX của CG2', 20, 1, null, 5, 8, 7),
                                                                               ('26', 'xuong', 'ldvc', 'ld_dau', 6, 'LĐ của CG2', 20, null, null, null, 6, null),
  ('07', 'ban', 'crm', 'd1', 7, 'GL', 10, null, null, null, null, null),      ('17', 'xuong', 'san_xuat', 'sx_xong', 7, 'SX của GL', 10, 1, null, 3, 8, 7),
                                                                               ('27', 'xuong', 'ldvc', 'ld_dau', 7, 'LĐ của GL', 10, null, 8, null, 4, 1),
  ('08', 'ban', 'crm', 'd1', 8, 'CTT', -3, null, null, null, null, null),     ('18', 'xuong', 'san_xuat', 'sx_xong', 8, 'SX của CTT', -3, -5, null, 6, 9, 8),
                                                                               ('28', 'xuong', 'ldvc', 'ld_dau', 8, 'LĐ của CTT', -3, null, -4, 1, 7, 5),
  ('10', 'ban', 'crm', 'd_thang', 10, 'XONG', -9, null, null, 9, null, null), ('1a', 'xuong', 'san_xuat', 'sx_xong', 10, 'SX của XONG', -9, -11, null, 12, 15, 14),
                                                                               ('2a', 'xuong', 'ldvc', 'ld_dau', 10, 'LĐ của XONG', -9, null, -10, 9, 13, 11)
) v(ma, cty, md, buoc, so, ten, lap, xong_kh, giao, het, tao, nhan);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
select ('50000000-0000-0000-0000-000000628b' || a)::uuid, ('50000000-0000-0000-0000-000000628b' || b)::uuid, c, null, 'tom_tat'
from (values ('02', '12', 'tay:san_xuat'), ('03', '13', 'tay:san_xuat'), ('04', '14', 'tay:san_xuat'), ('14', '24', 'tay:ldvc'), ('05', '15', 'tay:san_xuat'),
  ('06', '16', 'tay:san_xuat'), ('16', '26', 'tay:ldvc'), ('07', '17', 'tay:san_xuat'), ('17', '27', 'tay:ldvc'), ('08', '18', 'tay:san_xuat'), ('18', '28', 'tay:ldvc'),
  ('10', '1a', 'tay:san_xuat'), ('1a', '2a', 'tay:ldvc')) v(a, b, c);
-- phát sinh quá hạn của dự án SX: một việc trên deal (quá 4 ngày), một việc trên thẻ xưởng (quá 1 ngày); một việc chưa tới hạn không tính
insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, ps_nguon, ps_khoi, tao_boi) values
  ('50000000-0000-0000-0000-000000628b03', 'PS deal quá hạn', pg_temp.v('sale'), current_date - 4, 'khach', 'crm', pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000628b13', 'PS xưởng quá hạn', pg_temp.v('qd'), current_date - 1, 'khach', 'san_xuat', pg_temp.v('qt')),
  ('50000000-0000-0000-0000-000000628b13', 'PS xưởng chưa tới hạn', pg_temp.v('qd'), current_date + 3, 'khach', 'san_xuat', pg_temp.v('qt'));

-- cột Deal đầu gắn cờ chặng "Cọc" → dem_chang_truc có số (deal RỜI: còn mở, chưa chốt, chưa có thẻ)
update public.module_buoc set chang_truc = 'coc' where id = pg_temp.v('d1');

-- Bản đối chứng: thân 287 của du_an_can_xu_ly và thân 610 của dem_chang_truc, chép nguyên; cũng security definer như bản thật.
create function pg_temp.can_cu(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $cu$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_ng jsonb := public.nguong_du_an(p_cong_ty);
  v_ds jsonb := public.ds_du_an(p_cong_ty);   -- kiểm đăng nhập + quyền xem từng dự án, từng thẻ ở đây
begin
  return (
    with d as (select x, (x ->> 'id')::uuid as id, x ->> 'chang7' as c7, x ->> 'phu_trach' as pt,
                      v_nay - ((x ->> 'cho_tu_luc')::timestamptz at time zone 'Asia/Ho_Chi_Minh')::date as cho
               from jsonb_array_elements(v_ds) x),
    dong as (
      select 'chot_chua_ban_giao' as loai, 3 as muc, d.x, 'crm' as phan, d.id as the_id, true as mo_duoc, d.pt as nguoi, d.cho as so_ngay, null::text as viec
      from d where d.c7 = 'cho_ban_giao' and d.cho > (v_ng ->> 'cho_ban_giao')::int
      union all
      select 'xuong_chua_nhan', 3, d.x, 'san_xuat', (s.e ->> 'id')::uuid, (s.e ->> 'mo_duoc')::boolean, s.e ->> 'phu_trach', d.cho, null
      from d cross join lateral (select e from jsonb_array_elements(d.x -> 'the') e
                                 where e ->> 'module_ma' = 'san_xuat' and e ->> 'ket_thuc_luc' is null order by (e ->> 'sau')::int limit 1) s
      where d.c7 = 'cho_xuong_nhan' and d.cho > (v_ng ->> 'cho_xuong_nhan')::int
      union all
      -- trễ / nguy cơ: thẻ còn mở của chặng đang chạy (luật L4, L5); Sản xuất xong mà chưa có thẻ Lắp đặt thì trỏ về deal
      select d.x ->> 'du_bao', case d.x ->> 'du_bao' when 'tre' then 1 else 4 end, d.x, d.x ->> 'chang', coalesce((s.e ->> 'id')::uuid, d.id),
             coalesce((s.e ->> 'mo_duoc')::boolean, true), coalesce(s.e ->> 'phu_trach', d.pt), (d.x ->> 'so_ngay')::int, null
      from d left join lateral (select e from jsonb_array_elements(d.x -> 'the') e
                                where e ->> 'module_ma' = d.x ->> 'chang' and e ->> 'ket_thuc_luc' is null order by (e ->> 'sau')::int limit 1) s on true
      where d.x ->> 'du_bao' in ('tre', 'nguy_co')
      union all
      select 'sx_xong_chua_co_doi_lap', 3, d.x, 'ldvc', d.id, true, d.pt, d.cho, null
      from d where d.c7 = 'cho_giao' and d.x ->> 'doi_lap' is null and d.cho > (v_ng ->> 'cho_doi_lap')::int
      union all
      -- phát sinh quá hạn: chỉ việc trên deal và trên thẻ mình xem được (không mở qua tóm tắt, như ds_phat_sinh 265)
      select 'phat_sinh_qua_han', 2, k.x, k.phan, k.the_id, true, nv.ho_ten, v_nay - v.han, v.tieu_de
      from (select d.x, 'crm' as phan, d.id as the_id from d
            union all
            select d.x, e ->> 'module_ma', (e ->> 'id')::uuid from d, jsonb_array_elements(d.x -> 'the') e where (e ->> 'mo_duoc')::boolean) k
      join public.ban_ghi_viec v on v.ban_ghi_id = k.the_id and v.ps_nguon is not null and v.xong_luc is null and v.han < v_nay
      left join public.nhan_vien nv on nv.id = v.nguoi_lam_id)
    select coalesce(jsonb_agg(jsonb_build_object('loai', s.loai, 'deal_id', s.x -> 'id', 'so', s.x -> 'so', 'tieu_de', s.x -> 'tieu_de', 'khach', s.x -> 'khach',
             'phan', s.phan, 'the_id', s.the_id, 'mo_duoc', s.mo_duoc, 'nguoi', s.nguoi, 'so_ngay', s.so_ngay, 'viec', s.viec) order by s.stt), '[]')
    from (select dong.*, row_number() over (order by muc, case when loai = 'nguy_co' then so_ngay else -so_ngay end, x ->> 'so') as stt
          from dong order by stt limit 100) s);
end
$cu$;
create function pg_temp.truoc_cu(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $cu$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_object_agg(x.c, jsonb_build_object('so', x.so, 'tre', x.tre)), '{}') from (
    select g.chang_truc as c, count(*) as so,
           count(*) filter (where b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date) as tre
    from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
    join public.module_buoc g on g.id = b.buoc_id and g.chang_truc is not null
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and b.ket_thuc_luc is null
      and not exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id) and not public.da_chot_de_ban_giao(b.id)
      and public.co_quyen_ban_ghi(b.id, 'xem')
    group by g.chang_truc) x);
end
$cu$;

-- một vai, một công ty: hàm gộp = danh sách + hàng đợi cũ; "của tôi" = 421; số dòng đúng như mong đợi (để chắc không so rỗng với rỗng)
create function pg_temp.kiem(p_vai text, p_ct uuid, p_so_ds int, p_so_can int, p_so_cua_toi int) returns void language plpgsql as $$
declare d jsonb := public.ds_du_an(p_ct); c jsonb := pg_temp.can_cu(p_ct); m jsonb := public.du_an_tong_quan(p_ct); t jsonb := public.du_an_tong_quan(p_ct, true);
begin
  assert (select array_agg(k order by k) from jsonb_object_keys(m) k) = array['can', 'ds'], p_vai || ': đúng hai khoá ds, can';
  assert m -> 'ds' = d, p_vai || ': ds của hàm gộp = ds_du_an';
  assert m -> 'can' = c, p_vai || ': can của hàm gộp = du_an_can_xu_ly cũ: ' || (m -> 'can')::text || ' ≠ ' || c::text;
  assert public.du_an_can_xu_ly(p_ct) = c, p_vai || ': du_an_can_xu_ly sau 628 = thân cũ';
  assert t -> 'ds' = public.ds_du_an_cua_toi(p_ct) and t -> 'can' = c, p_vai || ': của tôi — ds = ds_du_an_cua_toi, can vẫn đủ';
  assert public.dem_chang_truc(p_ct) = pg_temp.truoc_cu(p_ct), p_vai || ': dem_chang_truc sau 628 = thân 598';
  assert jsonb_array_length(d) = p_so_ds and jsonb_array_length(c) = p_so_can and jsonb_array_length(t -> 'ds') = p_so_cua_toi,
    format('%s: mong %s dự án / %s dòng / %s của tôi, ra %s / %s / %s', p_vai, p_so_ds, p_so_can, p_so_cua_toi,
           jsonb_array_length(d), jsonb_array_length(c), jsonb_array_length(t -> 'ds'));
end $$;
grant execute on function pg_temp.can_cu(uuid), pg_temp.truoc_cu(uuid), pg_temp.kiem(text, uuid, int, int, int) to authenticated;

-- ── Quyền gọi và kiểu hàm ──
do $$ begin
  assert not has_function_privilege('authenticated', 'public.du_an_can_xu_ly_tu(uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.du_an_can_xu_ly_tu(uuid, jsonb)', 'execute'), 'hàm nội bộ: anon / authenticated không gọi được';
  assert has_function_privilege('authenticated', 'public.du_an_tong_quan(uuid, boolean)', 'execute')
     and not has_function_privilege('anon', 'public.du_an_tong_quan(uuid, boolean)', 'execute'), 'du_an_tong_quan: chỉ authenticated';
  assert has_function_privilege('authenticated', 'public.du_an_can_xu_ly(uuid)', 'execute') and not has_function_privilege('anon', 'public.du_an_can_xu_ly(uuid)', 'execute')
     and has_function_privilege('authenticated', 'public.dem_chang_truc(uuid)', 'execute') and not has_function_privilege('anon', 'public.dem_chang_truc(uuid)', 'execute'),
    'du_an_can_xu_ly, dem_chang_truc: quyền gọi như trước';
  assert (select bool_and(prosecdef and proconfig @> array['search_path=""'] and provolatile = 's') from pg_proc where oid in ('public.du_an_tong_quan(uuid, boolean)'::regprocedure,
    'public.du_an_can_xu_ly_tu(uuid, jsonb)'::regprocedure, 'public.du_an_can_xu_ly(uuid)'::regprocedure, 'public.dem_chang_truc(uuid)'::regprocedure)), 'stable + security definer + search_path rỗng';
end $$;

-- ── QT (quản trị HST): 9 dự án, 7 dòng, không phụ trách deal nào; giữ lại danh sách của QT để thử đưa lén vào hàm nội bộ ──
select pg_temp.la('00000000-0000-0000-0000-000000628001');
select pg_temp.kiem('QT', pg_temp.v('ban'), 9, 7, 0);
do $$ begin
  assert public.dem_chang_truc(pg_temp.v('ban')) = '{"coc": {"so": 1, "tre": 0}}'::jsonb, 'QT: một deal ở chặng Cọc: ' || public.dem_chang_truc(pg_temp.v('ban'))::text;
end $$;
create temp table ds_qt as select public.ds_du_an(pg_temp.v('ban')) as ds;
grant select on ds_qt to authenticated;

-- ── SALE (phụ trách deal, không có quyền ở xưởng): 9 dự án đều của mình, 6 dòng (không thấy phát sinh trên thẻ xưởng) ──
select pg_temp.la('00000000-0000-0000-0000-000000628002');
select pg_temp.kiem('SALE', pg_temp.v('ban'), 9, 6, 9);
do $$ declare c jsonb := public.du_an_tong_quan(pg_temp.v('ban')) -> 'can'; begin
  assert c::text not like '%PS xưởng quá hạn%' and c::text like '%PS deal quá hạn%', 'SALE: chỉ phát sinh trên deal của mình: ' || c::text;
end $$;

-- ── Chéo công ty: không dự án, không dòng; và KHÔNG gọi thẳng được hàm nội bộ với danh sách của người khác ──
select pg_temp.la('00000000-0000-0000-0000-000000628004');
select pg_temp.kiem('SALE2', pg_temp.v('ban'), 0, 0, 0);
do $$ declare v_loi text := pg_temp.loi(format('select public.du_an_can_xu_ly_tu(%L, %L::jsonb)', pg_temp.v('ban'), (select ds from ds_qt))); begin
  assert v_loi like 'permission denied%', 'SALE2 đưa danh sách của QT vào hàm nội bộ: phải bị từ chối — ra ' || coalesce(v_loi, 'CHẠY ĐƯỢC');
  assert public.du_an_tong_quan(pg_temp.v('ban'))::text not like '%PS %', 'SALE2: không lộ tên việc phát sinh nào';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000628003');
select pg_temp.kiem('QĐ xưởng xem công ty bán', pg_temp.v('ban'), 0, 0, 0);
select pg_temp.kiem('QĐ xưởng xem công ty xưởng', pg_temp.v('xuong'), 0, 0, 0);
select pg_temp.la('00000000-0000-0000-0000-000000628005');
select pg_temp.kiem('HST khác', pg_temp.v('ban'), 0, 0, 0);

-- ── Chưa đăng nhập bị chặn ──
reset role;
select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
do $$ begin
  assert pg_temp.loi(format('select public.du_an_tong_quan(%L)', pg_temp.v('ban'))) is not null, 'chưa đăng nhập: du_an_tong_quan bị chặn';
end $$;

rollback;
