-- Kiểm 285 (chéo công ty — CLAUDE.md 2.5): chi_tiet_du_an gom deal → Sản xuất → Lắp đặt mà KHÔNG cấp thêm quyền xem.
--   QT (quản trị HST) thấy đủ · SALE (công ty bán) thấy deal + khách + tóm tắt thẻ xưởng / lắp, KHÔNG thấy việc, tệp, phát sinh, thành viên, nhật ký của xưởng ·
--   QĐ xưởng mở từ thẻ của mình: deal chỉ tóm tắt (không khách), không việc / tệp CRM · nhân viên công ty bán không ở deal, HST khác, id lạ: lỗi quyền.
--   Không có số tiền. Lấy thẻ theo module_ma. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlstate || ' ' || sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;
-- thẻ theo module_ma trong the[]; id các dòng của một phần (viec, tep…) theo thẻ
create function pg_temp.the(d jsonb, ma text) returns jsonb language sql as $$
  select x from jsonb_array_elements(d -> 'the') x where x ->> 'module_ma' = ma $$;
create function pg_temp.dem(d jsonb, phan text, the uuid) returns int language sql as $$
  select count(*)::int from jsonb_array_elements(d -> phan) x where x ->> 'ban_ghi_id' = the::text $$;
grant execute on function pg_temp.the(jsonb, text), pg_temp.dem(jsonb, text, uuid) to authenticated;

-- 01 QT (quản trị HST) · 02 SALE (phụ trách deal) · 03 QĐ (xưởng) · 04 ĐP (lắp đặt) · 05 NGOÀI (HST khác) · 06 SALE2 (công ty bán, không ở deal)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002850' || x)::uuid, 'u285' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000285a01', 'h-285', 'H285'), ('30000000-0000-0000-0000-000000285a02', 'h-285b', 'H285B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000285c01', '30000000-0000-0000-0000-000000285a01', 'ban285', 'Bán 285'),
  ('10000000-0000-0000-0000-000000285c02', '30000000-0000-0000-0000-000000285a01', 'xuong285', 'Xưởng 285'),
  ('10000000-0000-0000-0000-000000285c03', '30000000-0000-0000-0000-000000285a01', 'lap285', 'Lắp đặt 285'),
  ('10000000-0000-0000-0000-000000285c09', '30000000-0000-0000-0000-000000285a02', 'ct285x', 'HST khác 285');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select v.c, k.id, k.he_sinh_thai_id from (values ('10000000-0000-0000-0000-000000285c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000285a01'::uuid),
  ('10000000-0000-0000-0000-000000285c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000285a01'::uuid),
  ('10000000-0000-0000-0000-000000285c03'::uuid, 'vc_lap_dat', '30000000-0000-0000-0000-000000285a01'::uuid),
  ('10000000-0000-0000-0000-000000285c09'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000285a02'::uuid)) v(c, ma, h)
join public.khoi k on k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002850' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000285a02' else '30000000-0000-0000-0000-000000285a01' end::uuid,
       ('00000000-0000-0000-0000-0000002850' || x)::uuid, 'NV 285-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000285001', '10000000-0000-0000-0000-000000285c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000285002', '10000000-0000-0000-0000-000000285c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000285003', '10000000-0000-0000-0000-000000285c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000285004', '10000000-0000-0000-0000-000000285c03', 'dieu_phoi_vc', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000285005', '10000000-0000-0000-0000-000000285c09', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000285006', '10000000-0000-0000-0000-000000285c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000285a01', '20000000-0000-0000-0000-000000285001'), ('30000000-0000-0000-0000-000000285a02', '20000000-0000-0000-0000-000000285005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000285c01'), ('xuong', '10000000-0000-0000-0000-000000285c02'), ('lap', '10000000-0000-0000-0000-000000285c03'),
  ('qt', '20000000-0000-0000-0000-000000285001'), ('sale', '20000000-0000-0000-0000-000000285002'), ('qd', '20000000-0000-0000-0000-000000285003'),
  ('dp', '20000000-0000-0000-0000-000000285004'),
  ('deal', '50000000-0000-0000-0000-000000285b01'), ('sx', '50000000-0000-0000-0000-000000285b02'), ('ld', '50000000-0000-0000-0000-000000285b03');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000285a01' and ma in ('crm', 'san_xuat', 'ldvc');
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and pipeline_id in (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'ld_dau', id from public.module_buoc where module_id = pg_temp.v('ldvc') and loai = 'bat_dau' and dang_hoat_dong;
-- công ty bán không dùng Sản xuất / Lắp đặt, xưởng không dùng Lắp đặt → quyền ở mỗi khâu chỉ thuộc đúng công ty đó
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id in (pg_temp.v('san_xuat'), pg_temp.v('ldvc'));
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('xuong') and module_id = pg_temp.v('ldvc');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
  ('40000000-0000-0000-0000-000000285d01', '30000000-0000-0000-0000-000000285a01', pg_temp.v('ban'), 'khach', 'Chị Lan 285', '0903285285');

-- deal (SALE) → thẻ SX ở xưởng (QĐ) → thẻ Lắp đặt ở đơn vị lắp (ĐP); cả hai cạnh cho xem tóm tắt
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id, ngay_lap, gio_lap, so_ngay_lap) values
  (pg_temp.v('deal'), '30000000-0000-0000-0000-000000285a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp 285', pg_temp.v('sale'), pg_temp.v('sale'), '40000000-0000-0000-0000-000000285d01', current_date + 10, '08:00', 2),
  (pg_temp.v('sx'), '30000000-0000-0000-0000-000000285a01', pg_temp.v('xuong'), pg_temp.v('san_xuat'), pg_temp.v('sx_dau'), 1, 'Lệnh SX 285', pg_temp.v('qd'), pg_temp.v('qt'), null, current_date + 10, null, null),
  (pg_temp.v('ld'), '30000000-0000-0000-0000-000000285a01', pg_temp.v('lap'), pg_temp.v('ldvc'), pg_temp.v('ld_dau'), 1, 'Lắp đặt 285', pg_temp.v('dp'), pg_temp.v('qt'), null, current_date + 10, null, null);
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  (pg_temp.v('deal'), pg_temp.v('sx'), 'tay:san_xuat', null, 'tom_tat'), (pg_temp.v('sx'), pg_temp.v('ld'), 'tay:ldvc', null, 'tom_tat');
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, nguoi_lam_id, han, chan_chuyen, ps_nguon, ps_khoi, tao_boi) values
  ('60000000-0000-0000-0000-000000285001', pg_temp.v('deal'), 'Việc CRM 285', pg_temp.v('sale'), current_date, true, null, null, pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000285002', pg_temp.v('sx'), 'Việc xưởng 285', pg_temp.v('qd'), current_date + 1, false, null, null, pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000285003', pg_temp.v('sx'), 'PS xưởng 285', pg_temp.v('qd'), current_date + 1, false, 'khach', 'san_xuat', pg_temp.v('qt')),
  ('60000000-0000-0000-0000-000000285004', pg_temp.v('ld'), 'Việc lắp 285', pg_temp.v('dp'), current_date + 2, false, null, null, pg_temp.v('qt'));
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, nhom, tao_boi) values
  ('60000000-0000-0000-0000-000000285f01', pg_temp.v('deal'), '50000000-0000-0000-0000-000000285b01/a/hop-dong-285.pdf', 'hop-dong-285.pdf', 'application/pdf', 100, 'hop_dong', pg_temp.v('sale')),
  ('60000000-0000-0000-0000-000000285f02', pg_temp.v('sx'), '50000000-0000-0000-0000-000000285b02/a/ban-ve-xuong-285.pdf', 'ban-ve-xuong-285.pdf', 'application/pdf', 100, 'ban_ve', pg_temp.v('qd'));
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('sx'), pg_temp.v('qt'), 'theo_doi');
insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_ten, co_phi, so_tien, ghi_chu, nguoi_tao) values (pg_temp.v('deal'), 'Thêm tủ 285', true, 7654321, 'khách thêm', pg_temp.v('sale'));
update public.ban_ghi set tieu_de = 'Lệnh SX 285 (sửa)' where id = pg_temp.v('sx');   -- để có dòng nhật ký trên thẻ xưởng (nếu trigger ghi)

do $$ begin
  assert pg_temp.v('d1') is not null and pg_temp.v('sx_dau') is not null and pg_temp.v('ld_dau') is not null, 'đủ dữ liệu mẫu';
  assert not has_function_privilege('anon', 'public.chi_tiet_du_an(uuid)', 'execute') and has_function_privilege('authenticated', 'public.chi_tiet_du_an(uuid)', 'execute'), 'chỉ authenticated gọi được';
  assert (select prosecdef and proconfig @> array['search_path=""'] and provolatile = 's' from pg_proc where oid = 'public.chi_tiet_du_an(uuid)'::regprocedure), 'stable + security definer + search_path rỗng';
end $$;

-- QT: thấy đủ cả chuỗi
select pg_temp.la('00000000-0000-0000-0000-000000285001');
do $$ declare d jsonb := public.chi_tiet_du_an(pg_temp.v('deal')); begin
  assert d -> 'deal' ->> 'tieu_de' = 'Tủ bếp 285' and (d -> 'deal' ->> 'xem')::boolean and d -> 'deal' ->> 'khach' = 'Chị Lan 285'
     and d -> 'deal' ->> 'ngay_lap' = (current_date + 10)::text and d -> 'deal' ->> 'gio_lap' = '08:00' and (d -> 'deal' ->> 'so_ngay_lap')::int = 2, 'deal: ' || (d -> 'deal')::text;
  assert jsonb_array_length(d -> 'the') = 2 and (pg_temp.the(d, 'san_xuat') ->> 'mo_duoc')::boolean and (pg_temp.the(d, 'ldvc') ->> 'mo_duoc')::boolean
     and pg_temp.the(d, 'san_xuat') ->> 'cong_ty' = 'Xưởng 285', 'chuỗi 2 thẻ, mở được: ' || (d -> 'the')::text;
  assert jsonb_array_length(pg_temp.the(d, 'san_xuat') -> 'buoc_ds') > 0
     and (select count(*) from jsonb_array_elements(pg_temp.the(d, 'san_xuat') -> 'buoc_ds') x where (x ->> 'dang')::boolean) = 1, 'thanh bước có đúng một cột đang đứng';
  assert jsonb_array_length(d -> 'viec') = 4 and pg_temp.dem(d, 'viec', pg_temp.v('sx')) = 2 and pg_temp.dem(d, 'viec', pg_temp.v('ld')) = 1, 'việc cả chuỗi: ' || (d -> 'viec')::text;
  assert (select (x ->> 'dang_chan')::boolean and (x ->> 'chan_chuyen')::boolean from jsonb_array_elements(d -> 'viec') x where x ->> 'tieu_de' = 'Việc CRM 285'), 'việc chặn chuyển cột';
  assert (select (x ->> 'phat_sinh')::boolean from jsonb_array_elements(d -> 'viec') x where x ->> 'tieu_de' = 'PS xưởng 285'), 'việc phát sinh có cờ';
  assert jsonb_array_length(d -> 'tep') = 2 and jsonb_array_length(d -> 'phat_sinh') = 2, 'tệp + phát sinh: ' || (d -> 'phat_sinh')::text;
  assert pg_temp.dem(d, 'thanh_vien', pg_temp.v('sx')) = 2 and pg_temp.dem(d, 'thanh_vien', pg_temp.v('deal')) = 1, 'thành viên: ' || (d -> 'thanh_vien')::text;
  assert (pg_temp.dem(d, 'lich_su', pg_temp.v('sx')) > 0) = exists (select 1 from public.nhat_ky k where k.ban_ghi_id = pg_temp.v('sx')::text and k.bang = 'ban_ghi' and k.hanh_dong <> 'XEM'),
    'nhật ký thẻ xưởng theo sổ nhat_ky';
  assert d::text not like '%7654321%' and d -> 'deal' -> 'gia_tri' is null, 'không có tiền';
end $$;

-- SALE (công ty bán, phụ trách deal): đủ deal + khách; thẻ xưởng / lắp chỉ tóm tắt; KHÔNG việc, tệp, phát sinh, thành viên, nhật ký của xưởng / lắp
select pg_temp.la('00000000-0000-0000-0000-000000285002');
do $$ declare d jsonb := public.chi_tiet_du_an(pg_temp.v('deal')); m text; begin
  assert (d -> 'deal' ->> 'xem')::boolean and d -> 'deal' ->> 'khach' = 'Chị Lan 285', 'sale thấy deal + khách';
  assert jsonb_array_length(d -> 'the') = 2 and not (pg_temp.the(d, 'san_xuat') ->> 'mo_duoc')::boolean and not (pg_temp.the(d, 'ldvc') ->> 'mo_duoc')::boolean
     and pg_temp.the(d, 'san_xuat') ->> 'buoc' is not null and pg_temp.the(d, 'san_xuat') ->> 'phu_trach' = 'NV 285-03', 'thẻ xưởng tóm tắt: ' || (d -> 'the')::text;
  assert pg_temp.the(d, 'san_xuat') -> 'buoc_ds' = 'null' and pg_temp.the(d, 'ldvc') -> 'buoc_ds' = 'null', 'tóm tắt không kèm danh sách cột';
  foreach m in array array['viec', 'tep', 'phat_sinh', 'thanh_vien', 'lich_su'] loop
    assert pg_temp.dem(d, m, pg_temp.v('sx')) = 0 and pg_temp.dem(d, m, pg_temp.v('ld')) = 0, 'sale không thấy ' || m || ' của xưởng / lắp: ' || (d -> m)::text;
  end loop;
  assert jsonb_array_length(d -> 'viec') = 1 and jsonb_array_length(d -> 'tep') = 1 and jsonb_array_length(d -> 'phat_sinh') = 1, 'chỉ phần của deal';
  assert d::text not like '%Việc xưởng 285%' and d::text not like '%ban-ve-xuong-285%' and d::text not like '%PS xưởng 285%' and d::text not like '%Việc lắp 285%', 'không lộ tên việc / tệp xưởng';
  assert d::text not like '%7654321%', 'không có tiền';
end $$;

-- QĐ xưởng: mở dự án từ thẻ của mình — deal chỉ tóm tắt, không khách, không việc / tệp / phát sinh CRM; thẻ lắp chỉ tóm tắt
select pg_temp.la('00000000-0000-0000-0000-000000285003');
do $$ declare d jsonb := public.chi_tiet_du_an(pg_temp.v('deal')); m text; begin
  assert not (d -> 'deal' ->> 'xem')::boolean and not (d -> 'deal' ->> 'mo_duoc')::boolean and not (d -> 'deal') ? 'khach' and not (d -> 'deal') ? 'ke_hoach'
     and d -> 'deal' -> 'buoc_ds' = 'null', 'QĐ chỉ thấy tóm tắt deal: ' || (d -> 'deal')::text;
  assert (pg_temp.the(d, 'san_xuat') ->> 'mo_duoc')::boolean and not (pg_temp.the(d, 'ldvc') ->> 'mo_duoc')::boolean, 'thẻ của mình mở được, thẻ lắp tóm tắt';
  foreach m in array array['viec', 'tep', 'phat_sinh', 'thanh_vien', 'lich_su'] loop
    assert pg_temp.dem(d, m, pg_temp.v('deal')) = 0 and pg_temp.dem(d, m, pg_temp.v('ld')) = 0, 'QĐ không thấy ' || m || ' của CRM / lắp: ' || (d -> m)::text;
  end loop;
  assert pg_temp.dem(d, 'viec', pg_temp.v('sx')) = 2 and pg_temp.dem(d, 'tep', pg_temp.v('sx')) = 1, 'QĐ thấy việc + tệp thẻ mình';
  assert d::text not like '%Chị Lan 285%' and d::text not like '%0903285285%' and d::text not like '%Việc CRM 285%' and d::text not like '%hop-dong-285%'
     and d::text not like '%Thêm tủ 285%' and d::text not like '%7654321%', 'không lộ khách, việc, tệp, phát sinh CRM';
  -- thẻ Sản xuất không phải gốc dự án
  assert pg_temp.loi(format('select public.chi_tiet_du_an(%L)', pg_temp.v('sx'))) like '42501%', 'p_deal phải là thẻ CRM';
end $$;

-- nhân viên công ty bán không ở deal, HST khác, id lạ: cùng một lỗi quyền
select pg_temp.la('00000000-0000-0000-0000-000000285006');
do $$ begin assert pg_temp.loi(format('select public.chi_tiet_du_an(%L)', pg_temp.v('deal'))) = '42501 Không có quyền xem dự án này', 'nhân viên không ở deal bị chặn'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000285005');
do $$ begin
  assert pg_temp.loi(format('select public.chi_tiet_du_an(%L)', pg_temp.v('deal'))) = '42501 Không có quyền xem dự án này', 'HST khác bị chặn';
  assert pg_temp.loi(format('select public.chi_tiet_du_an(%L)', gen_random_uuid())) = '42501 Không có quyền xem dự án này', 'id lạ: cùng câu lỗi';
end $$;
reset role;

rollback;
