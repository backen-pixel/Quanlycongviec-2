-- Kiểm 623: đổi ngôn ngữ ba hàm lõi sang plpgsql KHÔNG đổi kết quả.
--   Bản đối chứng = thân sql cũ (007, 002, 282) chép vào hàm tạm, tự gọi nhau (không dùng bản mới).
--   So trên mọi tổ hợp: 9 người (quản trị HST, quản trị công ty, nhân viên theo phòng / khu vực, quản lý, người công ty khác, người HST khác,
--   tài khoản bị khoá, chưa đăng nhập) × mọi thẻ (kể cả thẻ đã xoá, thẻ công ty khác, thẻ HST khác, thẻ đang tạo) × 3 công ty × 6 quyền;
--   riêng NV4 thêm 5 phạm vi của quyền riêng (công ty / phòng ban / khu vực / tham gia / cá nhân). Có thành viên thường và thành viên CHÉO công ty.
--   Kiểm thêm: ngôn ngữ plpgsql, vẫn stable + security definer + search_path rỗng. ROLLBACK.
begin;

create function pg_temp.toi_cu() returns uuid language sql stable security definer set search_path = '' as $$
  select id from public.nhan_vien
  where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec' and not tai_khoan_bi_khoa and not phai_doi_mat_khau
$$;
create function pg_temp.hst_cu() returns setof uuid language sql stable security definer set search_path = '' as $$
  select he_sinh_thai_id from public.quan_tri_he_sinh_thai where nhan_vien_id = pg_temp.toi_cu()
$$;
create function pg_temp.pv_cu(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid) returns boolean language sql stable security definer set search_path = '' as $$
  -- 244: thẻ đã xoá (da_xoa_luc) ngoài phạm vi của MỌI người, kể cả quản trị: ẩn khỏi danh sách, tìm, báo cáo, Kanban, khối con.
  --      Quản trị xem qua the_da_xoa, khôi phục qua khoi_phuc_the. p_ban_ghi null (thẻ đang tạo) không bị ảnh hưởng.
  select not exists (select 1 from public.ban_ghi x where x.id = p_ban_ghi and x.da_xoa_luc is not null) and (exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select pg_temp.hst_cu())
  ) or exists (
    select 1
    from public.thanh_vien toi
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = pg_temp.toi_cu() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_phu_trach = toi.nhan_vien_id or case h.pv
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
                           or exists (select 1 from public.thanh_vien d
                                      where d.nhan_vien_id = p_phu_trach and d.cong_ty_id = p_cong_ty and d.quan_ly_id = toi.nhan_vien_id
                                        and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
        else false end)
  )
  -- 282: thành viên CHÉO công ty (dòng ban_ghi_nguoi.cheo do quản trị HST thêm) của thẻ CRM / Sản xuất — quyền theo vai trên thẻ:
  --      Xem / Giám sát → xem; Tham gia / Chịu trách nhiệm → xem + sửa. CASE: dò khoá chính trước, chỉ gọi hàm khi có dòng cheo.
  or (p_quyen ~ '^(crm|san_xuat)\.(xem|sua)$'
      and case when exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = pg_temp.toi_cu() and n.cheo)
        then exists (
          select 1 from public.ban_ghi x join public.module m on m.id = x.module_id
          cross join lateral (select public.vai_thanh_vien_cheo(x.id, pg_temp.toi_cu()) vai) c
          where x.id = p_ban_ghi and x.cong_ty_id = p_cong_ty and c.vai is not null
            and (p_quyen = m.ma || '.xem' or (p_quyen = m.ma || '.sua' and c.vai in ('tham_gia', 'chiu_trach_nhiem'))))
        else false end)
  )
$$;

-- đặt người đang đăng nhập (null = chưa đăng nhập); không đổi role vì ba hàm là security definer
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', case when p_uid is null then '' else json_build_object('sub', p_uid, 'role', 'authenticated')::text end, true),
         set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
$$;

-- 1 QT HST · 2 quản trị công ty · 3 NV (phòng P1, khu K1, quản lý là 8) · 4 NV (P1, K1; quyền riêng đổi dần; là quản lý của 8) · 5 thợ xưởng
-- 6 người HST khác · 7 tài khoản bị khoá · 8 NV phòng P2
insert into auth.users (id, email) select ('00000000-0000-0000-0000-00000062300' || x)::uuid, 'u623' || x || '@t.local' from generate_series(1, 8) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000623a01', 'h-623', 'H623'), ('30000000-0000-0000-0000-000000623a02', 'h-623b', 'H623B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000623c01', '30000000-0000-0000-0000-000000623a01', 'ban623', 'Bán 623'), ('10000000-0000-0000-0000-000000623c02', '30000000-0000-0000-0000-000000623a01', 'xuong623', 'Xưởng 623'), ('10000000-0000-0000-0000-000000623c03', '30000000-0000-0000-0000-000000623a02', 'khac623', 'Khác 623');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id
where c.he_sinh_thai_id in ('30000000-0000-0000-0000-000000623a01', '30000000-0000-0000-0000-000000623a02') on conflict do nothing;
insert into public.phong_ban (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000623b01', '10000000-0000-0000-0000-000000623c01', 'P1 623'), ('40000000-0000-0000-0000-000000623b02', '10000000-0000-0000-0000-000000623c01', 'P2 623');
insert into public.khu_vuc (id, cong_ty_id, ten) values ('50000000-0000-0000-0000-000000623d01', '10000000-0000-0000-0000-000000623c01', 'K1 623'), ('50000000-0000-0000-0000-000000623d02', '10000000-0000-0000-0000-000000623c01', 'K2 623');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-00000062300' || x)::uuid, case when x = 6 then '30000000-0000-0000-0000-000000623a02' else '30000000-0000-0000-0000-000000623a01' end::uuid,
       ('00000000-0000-0000-0000-00000062300' || x)::uuid, 'NV 623-' || x, '2024-01-01' from generate_series(1, 8) x;
update public.nhan_vien set tai_khoan_bi_khoa = true where id = '20000000-0000-0000-0000-000000623007';
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, phong_ban_id, khu_vuc_id, quan_ly_id) values
  ('20000000-0000-0000-0000-000000623001', '10000000-0000-0000-0000-000000623c01', 'nhan_vien', '2024-01-01', null, null, null),
  ('20000000-0000-0000-0000-000000623002', '10000000-0000-0000-0000-000000623c01', 'quan_tri', '2024-01-01', null, null, null),
  ('20000000-0000-0000-0000-000000623004', '10000000-0000-0000-0000-000000623c01', 'nhan_vien', '2024-01-01', '40000000-0000-0000-0000-000000623b01', '50000000-0000-0000-0000-000000623d01', null),
  ('20000000-0000-0000-0000-000000623008', '10000000-0000-0000-0000-000000623c01', 'nhan_vien', '2024-01-01', '40000000-0000-0000-0000-000000623b02', null, '20000000-0000-0000-0000-000000623004'),
  ('20000000-0000-0000-0000-000000623003', '10000000-0000-0000-0000-000000623c01', 'nhan_vien', '2024-01-01', '40000000-0000-0000-0000-000000623b01', '50000000-0000-0000-0000-000000623d01', '20000000-0000-0000-0000-000000623008'),
  ('20000000-0000-0000-0000-000000623005', '10000000-0000-0000-0000-000000623c02', 'nhan_vien', '2024-01-01', null, null, null),
  ('20000000-0000-0000-0000-000000623006', '10000000-0000-0000-0000-000000623c03', 'nhan_vien', '2024-01-01', null, null, null),
  ('20000000-0000-0000-0000-000000623007', '10000000-0000-0000-0000-000000623c01', 'nhan_vien', '2024-01-01', null, null, null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000623a01', '20000000-0000-0000-0000-000000623001');

-- thẻ CRM của công ty bán: mọi tổ hợp phụ trách × phòng ban × khu vực; thêm thẻ xưởng và thẻ HST khác
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, phong_ban_id, khu_vuc_id)
select '30000000-0000-0000-0000-000000623a01', '10000000-0000-0000-0000-000000623c01', m.id, (select s.id from public.module_buoc s where s.module_id = m.id and s.dang_hoat_dong order by s.thu_tu limit 1),
       row_number() over (), 'Thẻ 623', pt.id, pb.id, kv.id
from public.module m
cross join (values ('20000000-0000-0000-0000-000000623003'::uuid), ('20000000-0000-0000-0000-000000623004'), ('20000000-0000-0000-0000-000000623008'), (null)) pt(id)
cross join (values ('40000000-0000-0000-0000-000000623b01'::uuid), ('40000000-0000-0000-0000-000000623b02'), (null)) pb(id)
cross join (values ('50000000-0000-0000-0000-000000623d01'::uuid), ('50000000-0000-0000-0000-000000623d02'), (null)) kv(id)
where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000623a01' and m.ma = 'crm';
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id)
select m.he_sinh_thai_id, c.id, m.id, (select s.id from public.module_buoc s where s.module_id = m.id and s.dang_hoat_dong order by s.thu_tu limit 1), x.so, 'Thẻ 623 ' || m.ma, x.pt
from (values ('10000000-0000-0000-0000-000000623c02'::uuid, 'san_xuat', 1, '20000000-0000-0000-0000-000000623005'::uuid), ('10000000-0000-0000-0000-000000623c02', 'san_xuat', 2, null), ('10000000-0000-0000-0000-000000623c03', 'crm', 1, '20000000-0000-0000-0000-000000623006')) x(ct, ma, so, pt)
join public.cong_ty c on c.id = x.ct join public.module m on m.he_sinh_thai_id = c.he_sinh_thai_id and m.ma = x.ma;
create temp table t623 (k text primary key, id uuid);
insert into t623 select 'trong', id from public.ban_ghi where cong_ty_id = '10000000-0000-0000-0000-000000623c01' and phu_trach_id is null and phong_ban_id is null and khu_vuc_id is null;
insert into t623 select 'cua3', id from public.ban_ghi where cong_ty_id = '10000000-0000-0000-0000-000000623c01' and phu_trach_id = '20000000-0000-0000-0000-000000623003' and phong_ban_id = '40000000-0000-0000-0000-000000623b02' and khu_vuc_id is null;
insert into t623 select 'cua8', id from public.ban_ghi where cong_ty_id = '10000000-0000-0000-0000-000000623c01' and phu_trach_id = '20000000-0000-0000-0000-000000623008' and phong_ban_id is null and khu_vuc_id = '50000000-0000-0000-0000-000000623d02';
insert into t623 select 'xoa', id from public.ban_ghi where cong_ty_id = '10000000-0000-0000-0000-000000623c01' and phu_trach_id = '20000000-0000-0000-0000-000000623004' and phong_ban_id = '40000000-0000-0000-0000-000000623b01' and khu_vuc_id = '50000000-0000-0000-0000-000000623d01';
-- thành viên thường (NV4 trên thẻ trống; thợ xưởng trên thẻ của 3 — KHÔNG cho quyền) và thành viên CHÉO (thợ xưởng trên thẻ của 8)
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, cheo) values
  ((select id from t623 where k = 'trong'), '20000000-0000-0000-0000-000000623004', 'tham_gia', false),
  ((select id from t623 where k = 'cua3'), '20000000-0000-0000-0000-000000623005', 'tham_gia', false),
  ((select id from t623 where k = 'cua8'), '20000000-0000-0000-0000-000000623005', 'tham_gia', true);
update public.ban_ghi set da_xoa_luc = now() where id = (select id from t623 where k = 'xoa');

-- ── ngôn ngữ và thuộc tính ──
do $$ declare r record; begin
  for r in select p.oid::regprocedure::text ten, l.lanname, p.prosecdef, p.provolatile, p.proconfig from pg_proc p join pg_language l on l.oid = p.prolang
           where p.oid in ('public.toi()'::regprocedure, 'public.hst_toi_quan_tri()'::regprocedure, 'public.pham_vi_ban_ghi(uuid,text,uuid,uuid,uuid,uuid)'::regprocedure) loop
    assert r.lanname = 'plpgsql', r.ten || ' phải là plpgsql';
    assert r.prosecdef and r.provolatile = 's' and r.proconfig = array['search_path=""'], r.ten || ' giữ stable + security definer + search_path rỗng: ' || coalesce(r.proconfig::text, 'null');
  end loop;
end $$;

-- ── bản mới = bản cũ ──
create function pg_temp.so(p_uid uuid, out tong int, out dung int, out lech int) language plpgsql as $$
begin
  perform pg_temp.la(p_uid);
  assert public.toi() is not distinct from pg_temp.toi_cu(), 'toi() lệch với người ' || coalesce(p_uid::text, 'chưa đăng nhập');
  assert array(select public.hst_toi_quan_tri() order by 1) = array(select pg_temp.hst_cu() order by 1), 'hst_toi_quan_tri() lệch với người ' || coalesce(p_uid::text, 'chưa đăng nhập');
  select count(*), count(*) filter (where x.moi), count(*) filter (where x.moi is distinct from x.cu) into tong, dung, lech
  from (select public.pham_vi_ban_ghi(ct.id, q.q, b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as moi,
               pg_temp.pv_cu(ct.id, q.q, b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as cu
        from (select id, phu_trach_id, phong_ban_id, khu_vuc_id from public.ban_ghi where he_sinh_thai_id in ('30000000-0000-0000-0000-000000623a01', '30000000-0000-0000-0000-000000623a02')
              union all select null, '20000000-0000-0000-0000-000000623003'::uuid, '40000000-0000-0000-0000-000000623b01'::uuid, null   -- thẻ đang tạo
              union all select null, null, null, null) b
        cross join (select id from public.cong_ty where he_sinh_thai_id in ('30000000-0000-0000-0000-000000623a01', '30000000-0000-0000-0000-000000623a02')) ct
        cross join unnest(array['crm.xem', 'crm.sua', 'crm.xem_nhay_cam', 'san_xuat.xem', 'san_xuat.sua', 'khong_co.xem']) q(q)) x;
end $$;
do $$ declare u uuid; pv text; r record; n_tong int := 0; n_dung int := 0; n_lech int := 0; n_toi int := 0; begin
  -- mọi người, quyền theo vai trò mặc định
  foreach u in array array['00000000-0000-0000-0000-000000623001', '00000000-0000-0000-0000-000000623002', '00000000-0000-0000-0000-000000623003', '00000000-0000-0000-0000-000000623004', '00000000-0000-0000-0000-000000623005', '00000000-0000-0000-0000-000000623006', '00000000-0000-0000-0000-000000623007', '00000000-0000-0000-0000-000000623008', null]::uuid[] loop
    r := pg_temp.so(u); n_tong := n_tong + r.tong; n_dung := n_dung + r.dung; n_lech := n_lech + r.lech;
    if public.toi() is not null then n_toi := n_toi + 1; end if;
  end loop;
  assert n_toi = 7, 'toi(): 7 người có hồ sơ dùng được (tài khoản khoá và chưa đăng nhập thì null), thực tế ' || n_toi;
  -- NV4: quyền riêng crm.xem / crm.sua theo từng phạm vi
  foreach pv in array array['cong_ty', 'phong_ban', 'khu_vuc', 'tham_gia', 'ca_nhan'] loop
    delete from public.quyen_rieng where nhan_vien_id = '20000000-0000-0000-0000-000000623004';
    insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
    select '30000000-0000-0000-0000-000000623a01', '20000000-0000-0000-0000-000000623004', '10000000-0000-0000-0000-000000623c01', q, pv from unnest(array['crm.xem', 'crm.sua']) q;
    r := pg_temp.so('00000000-0000-0000-0000-000000623004'); n_tong := n_tong + r.tong; n_dung := n_dung + r.dung; n_lech := n_lech + r.lech;
    assert r.dung > 0, 'NV4 phạm vi ' || pv || ' phải thấy ít nhất một thẻ';
  end loop;
  assert n_tong > 8000, 'đủ tổ hợp để so: ' || n_tong;
  assert n_dung > 200 and n_dung < n_tong / 2, 'có cả được lẫn không được: ' || n_dung || '/' || n_tong;
  assert n_lech = 0, 'pham_vi_ban_ghi mới lệch bản cũ ở ' || n_lech || '/' || n_tong || ' tổ hợp';
end $$;

-- ── vài điểm chốt đọc được bằng mắt (không phụ thuộc bản đối chứng) ──
do $$ declare v_cheo uuid := (select id from t623 where k = 'cua8'); v_thuong uuid := (select id from t623 where k = 'cua3'); v_xoa uuid := (select id from t623 where k = 'xoa'); begin
  perform pg_temp.la('00000000-0000-0000-0000-000000623001');   -- quản trị HST
  assert public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_cheo, null, null, null), 'quản trị HST xem thẻ công ty mình';
  assert not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_xoa, null, null, null), 'thẻ đã xoá ngoài phạm vi cả quản trị';
  assert not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c03', 'crm.xem', null, null, null, null), 'quản trị HST này không sang HST khác';
  perform pg_temp.la('00000000-0000-0000-0000-000000623005');   -- thợ xưởng: thành viên chéo thẻ của 8, thành viên thường thẻ của 3
  assert public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_cheo, '20000000-0000-0000-0000-000000623008', null, '50000000-0000-0000-0000-000000623d02'), 'thành viên chéo xem đúng thẻ đó';
  assert not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_thuong, '20000000-0000-0000-0000-000000623003', '40000000-0000-0000-0000-000000623b02', null), 'dòng thành viên thường của người công ty khác KHÔNG cho xem';
  assert not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem_nhay_cam', v_cheo, '20000000-0000-0000-0000-000000623008', null, '50000000-0000-0000-0000-000000623d02'), 'thành viên chéo không xem tiền';
  perform pg_temp.la('00000000-0000-0000-0000-000000623006');   -- người HST khác
  assert not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_cheo, null, null, null), 'người HST khác bị chặn';
  perform pg_temp.la('00000000-0000-0000-0000-000000623007');   -- tài khoản bị khoá
  assert public.toi() is null and not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_cheo, null, null, null), 'tài khoản bị khoá không có quyền';
  perform pg_temp.la(null);
  assert public.toi() is null and not public.pham_vi_ban_ghi('10000000-0000-0000-0000-000000623c01', 'crm.xem', v_cheo, null, null, null), 'chưa đăng nhập không có quyền';
end $$;

rollback;
