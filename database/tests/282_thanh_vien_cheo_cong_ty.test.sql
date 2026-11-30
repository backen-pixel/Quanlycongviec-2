-- Kiểm 282: thành viên chéo công ty trên thẻ CRM (NỚI quyền — test chéo công ty).
--   Sale (công ty bán) không thêm được thợ xưởng; quản trị HST thêm được; thợ xem đúng thẻ đó theo vai (Xem → xem; Tham gia → sửa),
--   không xem thẻ khác của công ty bán, không xem tiền / xoá; người HST khác bị chặn; bỏ khỏi thẻ thì hết xem. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 SALE (bán) · 02 THỢ (xưởng) · 03 QT (quản trị HST, làm ở bán) · 04 NGOÀI (HST khác)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002820' || x)::uuid, 'u282' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000282a01', 'h-282', 'H282'), ('30000000-0000-0000-0000-000000282a02', 'h-282b', 'H282B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000282c01', '30000000-0000-0000-0000-000000282a01', 'ban282', 'Bán 282'),
  ('10000000-0000-0000-0000-000000282c02', '30000000-0000-0000-0000-000000282a01', 'xuong282', 'Xưởng 282'),
  ('10000000-0000-0000-0000-000000282c03', '30000000-0000-0000-0000-000000282a02', 'khac282', 'Khác 282');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000282c01'::uuid, 'kinh_doanh', '30000000-0000-0000-0000-000000282a01'::uuid),
  ('10000000-0000-0000-0000-000000282c02'::uuid, 'san_xuat', '30000000-0000-0000-0000-000000282a01'::uuid)) v(c, ma, h)
where k.he_sinh_thai_id = v.h and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000282001', '30000000-0000-0000-0000-000000282a01', '00000000-0000-0000-0000-000000282001', 'Sale 282', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282002', '30000000-0000-0000-0000-000000282a01', '00000000-0000-0000-0000-000000282002', 'Thợ 282', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282003', '30000000-0000-0000-0000-000000282a01', '00000000-0000-0000-0000-000000282003', 'QT 282', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282004', '30000000-0000-0000-0000-000000282a02', '00000000-0000-0000-0000-000000282004', 'Ngoài 282', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000282001', '10000000-0000-0000-0000-000000282c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282002', '10000000-0000-0000-0000-000000282c02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282003', '10000000-0000-0000-0000-000000282c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000282004', '10000000-0000-0000-0000-000000282c03', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000282a01', '20000000-0000-0000-0000-000000282003');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('tho', '20000000-0000-0000-0000-000000282002'), ('ngoai', '20000000-0000-0000-0000-000000282004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000282a01' and ma = 'crm';
insert into t select 'd1', id from public.module_buoc where module_id = pg_temp.v('crm') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000282b01', '30000000-0000-0000-0000-000000282a01', '10000000-0000-0000-0000-000000282c01', pg_temp.v('crm'), pg_temp.v('d1'), 1, 'Deal 282 A',
   '20000000-0000-0000-0000-000000282001', '20000000-0000-0000-0000-000000282001'),
  ('50000000-0000-0000-0000-000000282b02', '30000000-0000-0000-0000-000000282a01', '10000000-0000-0000-0000-000000282c01', pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal 282 B',
   '20000000-0000-0000-0000-000000282001', '20000000-0000-0000-0000-000000282001');
insert into t values ('a', '50000000-0000-0000-0000-000000282b01'), ('b', '50000000-0000-0000-0000-000000282b02');
create function pg_temp.them(vai text, ai text) returns text language sql as $$
  select pg_temp.loi(format('select public.luu_thanh_vien_the(%L, %L, null)', pg_temp.v('a'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v(ai), 'vai', vai)))) $$;
grant execute on function pg_temp.them(text, text) to authenticated;
create function pg_temp.thay() returns int language sql as $$ select count(*)::int from public.ban_ghi where id in (pg_temp.v('a'), pg_temp.v('b')) $$;
grant execute on function pg_temp.thay() to authenticated;

-- ── trước khi thêm: thợ không thấy thẻ nào của công ty bán; Sale không thêm được thợ ──
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin assert pg_temp.thay() = 0 and not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem'), 'thợ chưa là thành viên: không thấy'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin
  assert pg_temp.them('theo_doi', 'tho') like 'Có người không thuộc công ty này — chỉ quản trị hệ sinh thái%', 'Sale không thêm người công ty khác: ' || coalesce(pg_temp.them('theo_doi', 'tho'), 'null');
end $$;
-- ── quản trị HST: thêm thợ vai Xem; người HST khác bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000282003');
do $$ begin
  assert pg_temp.them('theo_doi', 'ngoai') = 'Có người không thuộc hệ sinh thái này', 'người HST khác';
  assert pg_temp.them('theo_doi', 'tho') is null, 'QT HST thêm thợ xưởng';
end $$;
-- ── thợ (Xem): thấy đúng thẻ A, không sửa / xoá / xem tiền, không thấy thẻ B ──
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert pg_temp.thay() = 1 and exists (select 1 from public.ban_ghi where id = pg_temp.v('a')), 'thấy đúng thẻ A (không thấy B)';
  assert public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem') and not public.co_quyen_ban_ghi(pg_temp.v('a'), 'sua'), 'Xem: chỉ xem';
  assert not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xoa') and not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem_tien')
     and not public.co_quyen_ban_ghi(pg_temp.v('a'), 'ban_giao'), 'không xoá / xem tiền / bàn giao';
end $$;
-- ── Sale (người trong công ty, sửa được thẻ) đổi vai thợ sang Tham gia: được vì thợ đã là thành viên ──
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin assert pg_temp.them('tham_gia', 'tho') is null, 'đổi vai người đã là thành viên'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('a'), 'sua') and not public.co_quyen_ban_ghi(pg_temp.v('b'), 'sua'), 'Tham gia: sửa thẻ A, không B';
  assert not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xoa'), 'Tham gia vẫn không xoá';
end $$;
-- ── bỏ khỏi thẻ → hết xem ──
select pg_temp.la('00000000-0000-0000-0000-000000282001');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('a'), '[]', array[pg_temp.v('tho')]); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000282002');
do $$ begin assert pg_temp.thay() = 0 and not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem'), 'bỏ khỏi thẻ: hết xem'; end $$;
reset role;

rollback;