-- Kiểm 293: đội thành viên dự án của xưởng — chỉ quản trị HST cài, chỉ người của xưởng; ds_cong_ty_xuong trả đội;
-- bàn giao SX thêm đội vào thẻ SX (CRM bỏ bớt được, không thêm người ngoài đội), có thông báo; không gửi danh sách = cả đội. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (bán) · 02 QĐ (xưởng, người mặc định cột đầu) · 03 THỢ (xưởng) · 04 KTV (xưởng) · 05 AD (quản trị HST) · 06 NGOÀI (bán)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002930' || x)::uuid, 'u293' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000293a01', 'h-293', 'H293');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000293c01', '30000000-0000-0000-0000-000000293a01', 'ban293', 'Bán 293'),
  ('10000000-0000-0000-0000-000000293c02', '30000000-0000-0000-0000-000000293a01', 'xuong293', 'Xưởng 293');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000293c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000293c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000293a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002930' || x)::uuid, '30000000-0000-0000-0000-000000293a01', ('00000000-0000-0000-0000-0000002930' || x)::uuid, 'NV 293-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000293001', '10000000-0000-0000-0000-000000293c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000293002', '10000000-0000-0000-0000-000000293c02', 'quan_doc_xuong', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000293003', '10000000-0000-0000-0000-000000293c02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000293004', '10000000-0000-0000-0000-000000293c02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000293006', '10000000-0000-0000-0000-000000293c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000293a01', '20000000-0000-0000-0000-000000293005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.vai(the text, nv text) returns text language sql security definer as $$
  select vai from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v(the) and nhan_vien_id = pg_temp.v(nv) $$;
create function pg_temp.so_tb(nv text, mau text) returns int language sql security definer as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and noi_dung like mau $$;

insert into t values ('ban', '10000000-0000-0000-0000-000000293c01'), ('xuong', '10000000-0000-0000-0000-000000293c02'),
  ('sale', '20000000-0000-0000-0000-000000293001'), ('qd', '20000000-0000-0000-0000-000000293002'), ('tho', '20000000-0000-0000-0000-000000293003'),
  ('ktv', '20000000-0000-0000-0000-000000293004'), ('ad', '20000000-0000-0000-0000-000000293005'), ('ngoai', '20000000-0000-0000-0000-000000293006');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000293a01' and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d1');   -- deal thử coi như đã chốt
insert into t select 'sx_dau', id from public.module_buoc where module_id = pg_temp.v('san_xuat') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.module_buoc_nguoi (buoc_id, cong_ty_id, nhan_vien_id, thu_tu) values (pg_temp.v('sx_dau'), pg_temp.v('xuong'), pg_temp.v('qd'), 1);
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000293b01', '30000000-0000-0000-0000-000000293a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Tủ bếp chị Lan', pg_temp.v('sale'), pg_temp.v('sale')),
  ('50000000-0000-0000-0000-000000293b02', '30000000-0000-0000-0000-000000293a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Tủ áo anh Minh', pg_temp.v('sale'), pg_temp.v('sale'));
insert into t values ('deal', '50000000-0000-0000-0000-000000293b01'), ('deal2', '50000000-0000-0000-0000-000000293b02');

-- ── Cài đội: SALE không được; AD không thêm được người ngoài xưởng; AD lưu THỢ + KTV ──
select pg_temp.la('00000000-0000-0000-0000-000000293001');
do $$ begin
  assert pg_temp.loi(format('select public.luu_sx_thanh_vien(%L, %L)', pg_temp.v('xuong'), array[pg_temp.v('tho')])) like 'Chỉ quản trị hệ sinh thái%', 'SALE không cài được đội';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000293005');
do $$ begin
  assert pg_temp.loi(format('select public.luu_sx_thanh_vien(%L, %L)', pg_temp.v('xuong'), array[pg_temp.v('tho'), pg_temp.v('ngoai')])) = 'Có người không thuộc công ty này', 'chặn người ngoài xưởng';
  perform public.luu_sx_thanh_vien(pg_temp.v('xuong'), array[pg_temp.v('tho'), pg_temp.v('ktv'), pg_temp.v('tho')]);
  assert (select count(*) from public.sx_thanh_vien where cong_ty_id = pg_temp.v('xuong')) = 2, 'đội 2 người (trùng bỏ)';
end $$;
reset role;

-- ── SALE: hộp kế hoạch thấy đội; bàn giao giữ THỢ (+ NGOÀI cố chèn) → chỉ THỢ vào thẻ SX ──
select pg_temp.la('00000000-0000-0000-0000-000000293001');
do $$ declare x jsonb; v_sx uuid; begin
  select c into x from jsonb_array_elements(public.ds_cong_ty_xuong(pg_temp.v('deal')) -> 'cong_ty') c where c ->> 'id' = pg_temp.v('xuong')::text;
  assert jsonb_array_length(x -> 'thanh_vien') = 2 and x -> 'thanh_vien' -> 0 ->> 'ho_ten' = 'NV 293-03', 'ds_cong_ty_xuong trả đội theo thứ tự';
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', '2027-06-10', 'thanh_vien', 'x', 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')))) = 'Danh sách thành viên không hợp lệ', 'thanh_vien sai kiểu';
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-06-10',
    'thanh_vien', jsonb_build_array(pg_temp.v('tho'), pg_temp.v('ngoai')), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  insert into t values ('sx', v_sx);
  v_sx := public.tao_the_san_xuat(pg_temp.v('deal2'), pg_temp.v('xuong'), jsonb_build_object('ngay_lap', '2027-06-10',
    'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')));
  insert into t values ('sx2', v_sx);
end $$;
reset role;
do $$ begin
  assert pg_temp.vai('sx', 'tho') = 'tham_gia', 'THỢ vào dự án';
  assert pg_temp.vai('sx', 'ktv') is null, 'KTV bị CRM bỏ tích';
  assert pg_temp.vai('sx', 'ngoai') is null, 'không thêm người ngoài đội';
  assert pg_temp.vai('deal', 'tho') is null, 'không thêm vào deal';
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('sx')) = pg_temp.v('qd'), 'người mặc định cột đầu vẫn phụ trách';
  assert pg_temp.so_tb('tho', 'Bạn được thêm vào dự án%chị Lan%') = 1 and pg_temp.so_tb('ktv', 'Bạn được thêm vào dự án%chị Lan%') = 0, 'chỉ người được thêm nhận báo';
  assert pg_temp.vai('sx2', 'tho') = 'tham_gia' and pg_temp.vai('sx2', 'ktv') = 'tham_gia', 'không gửi danh sách = cả đội';
end $$;

rollback;
