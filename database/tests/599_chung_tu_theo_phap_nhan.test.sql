-- Kiểm 599 (T-454 hậu kiểm PR #29, mục A.1): chứng từ thuộc pháp nhân lập. Sau doi_cong_ty_crm A → B:
--   người B (quản trị B, có crm.xem_nhay_cam / sua / chot ở B) không đọc / sửa chứng từ, sổ thu của A qua thẻ, qua danh sách công ty A, qua hồ sơ khách,
--   qua khối phát sinh; không đổi trạng thái / chuyển / sửa / xoá nháp / ghi thu / đảo thu trên chứng từ A (mục G: mở lại trạng thái để chỉ còn cổng 599 chặn);
--   kế toán A (xem tiền toàn công ty A) vẫn thấy chứng từ + sổ thu của A (chỉ đọc), khách / số thẻ / phụ trách theo ảnh chụp lúc rời A, không lộ khách B;
--   CHÉO CÔNG TY: người đã rời A và quản trị C không thấy; quản trị HST đọc được cả hai bên, không sửa chứng từ công ty cũ.
--   Khôi phục thẻ về A: khối thẻ chỉ còn chứng từ A, quản trị B vẫn thấy báo giá B ở danh sách B (chỉ đọc).
--   Trước 598/599 (--max 597): nhiều mục đỏ (xem thân PR). B8 cần 598. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;
create temp table kq (n serial, ten text, dat boolean);
grant all on kq to authenticated; grant all on sequence kq_n_seq to authenticated;
create function pg_temp.ck(p_ten text, p_dat boolean) returns void language sql as $$ insert into kq (ten, dat) values (p_ten, coalesce(p_dat, false)) $$;
grant execute on function pg_temp.ck(text, boolean) to authenticated;
create function pg_temp.ds(p_sql text) returns jsonb language plpgsql as $$
declare v jsonb; begin execute p_sql into v; return v; exception when others then return jsonb_build_object('loi', sqlerrm); end $$;
grant execute on function pg_temp.ds(text) to authenticated;

-- 01 SALE A (phụ trách) · 02 KẾ TOÁN A (xem tiền toàn công ty A) · 03 QUẢN TRỊ B · 04 NV C · 05 QT HST · 06 ĐÃ RỜI A (từng xem tiền toàn A)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005990' || x)::uuid, 'u599' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000599a01', 'h-599', 'H599');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000599c01', '30000000-0000-0000-0000-000000599a01', 'a599', 'Công ty A 599'),
  ('10000000-0000-0000-0000-000000599c02', '30000000-0000-0000-0000-000000599a01', 'b599', 'Công ty B 599'),
  ('10000000-0000-0000-0000-000000599c03', '30000000-0000-0000-0000-000000599a01', 'c599', 'Công ty C 599');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k join public.cong_ty c on c.he_sinh_thai_id = k.he_sinh_thai_id
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000599a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005990' || x)::uuid, '30000000-0000-0000-0000-000000599a01', ('00000000-0000-0000-0000-0000005990' || x)::uuid, 'NV 599-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000599001', '10000000-0000-0000-0000-000000599c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000599002', '10000000-0000-0000-0000-000000599c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000599003', '10000000-0000-0000-0000-000000599c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000599004', '10000000-0000-0000-0000-000000599c03', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000599006', '10000000-0000-0000-0000-000000599c01', 'nhan_vien', '2024-01-01', current_date - 1);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000599a01', '20000000-0000-0000-0000-000000599005');
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
select '30000000-0000-0000-0000-000000599a01', nv::uuid, '10000000-0000-0000-0000-000000599c01', q, 'cong_ty'
from unnest(array['20000000-0000-0000-0000-000000599002', '20000000-0000-0000-0000-000000599006']) nv, unnest(array['crm.xem', 'crm.xem_nhay_cam']) q;

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000599a01'), ('a', '10000000-0000-0000-0000-000000599c01'),
  ('b', '10000000-0000-0000-0000-000000599c02'), ('c', '10000000-0000-0000-0000-000000599c03');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select 'd_mo', id from public.module_buoc where pipeline_id = (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
create function pg_temp.so_ct(p uuid) returns int language sql security definer as $$ select so from public.chung_tu where id = p $$;
grant execute on function pg_temp.so_ct(uuid) to authenticated;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt) values
  ('60000000-0000-0000-0000-000000599d01', pg_temp.v('hst'), pg_temp.v('a'), 'Khách A 599', '0900000599');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000599b01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 41, 'Deal 599', '20000000-0000-0000-0000-000000599001', '20000000-0000-0000-0000-000000599001', '60000000-0000-0000-0000-000000599d01');
insert into t values ('d1', '50000000-0000-0000-0000-000000599b01');
insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia, gia_von) values (pg_temp.v('d1'), 1, 'Tủ bếp 599', 'md', 2, 5000000, 3000000);
-- chứng từ A: BG-00047 đã gửi, HD-00012 (thu 300.000 rồi đảo), HD-00013 của phát sinh
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, han, tong_tien) values
  ('70000000-0000-0000-0000-000000599e01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'bao_gia', 47, 'da_gui', current_date + 10, 10000000),
  ('70000000-0000-0000-0000-000000599e02', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'hoa_don', 12, 'chua_thu', null, 10000000),
  ('70000000-0000-0000-0000-000000599e03', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('d1'), 'hoa_don', 13, 'chua_thu', null, 200000);
insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue, gia_von)
values ('70000000-0000-0000-0000-000000599e01', 1, 'Tủ bếp 599', 'md', 2, 5000000, 0, 0, 3000000);
insert into t values ('bg', '70000000-0000-0000-0000-000000599e01'), ('hd', '70000000-0000-0000-0000-000000599e02'), ('hd_ps', '70000000-0000-0000-0000-000000599e03');
insert into public.khoan_thu (id, chung_tu_id, so_tien, ngay, ghi_chu) values ('80000000-0000-0000-0000-000000599f01', pg_temp.v('hd'), 300000, current_date, 'Thu cọc A');
insert into public.khoan_thu (chung_tu_id, so_tien, ngay, dao_cua_id, ly_do) values (pg_temp.v('hd'), -300000, current_date, '80000000-0000-0000-0000-000000599f01', 'Thu nhầm công ty, hoàn khách');
insert into public.ban_ghi_phat_sinh (id, ban_ghi_id, loai_ten, co_phi, so_tien, hoa_don_id, nguoi_tao) values
  ('90000000-0000-0000-0000-000000599a01', pg_temp.v('d1'), 'Thêm tủ 599', true, 200000, pg_temp.v('hd_ps'), '20000000-0000-0000-0000-000000599001');
insert into t values ('ps', '90000000-0000-0000-0000-000000599a01');

-- Sale A đổi deal sang B
select pg_temp.la('00000000-0000-0000-0000-000000599001');
do $$ begin   -- vòng 1 (NÊN SỬA test): đối chứng trước khi đổi — Sale A (phụ trách, không toàn công ty) thấy hoá đơn A
  perform pg_temp.ck('S0 Sale A trước khi đổi: ds_chung_tu(A) có HD A', coalesce(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don')) @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('hd'))), false));
end $$;
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Tạo nhầm công ty'); end $$;
reset role;
insert into t select 'kh_b', doi_tac_id from public.ban_ghi where id = pg_temp.v('d1');
update public.doi_tac set ten = 'Khách B 599' where id = pg_temp.v('kh_b');   -- B đặt lại tên hồ sơ khách của mình (dữ liệu riêng của B)
-- vòng 1 (CHẶN tiêu đề): B sửa tiêu đề thẻ sau khi nhận (thao tác thường; tiêu đề lead mặc định chứa tên + SĐT khách) — dữ liệu giả
update public.ban_ghi set tieu_de = 'Khach B 599 — 0911111111 (bi mat B)' where id = pg_temp.v('d1');

-- ── QUẢN TRỊ B (crm.xem_nhay_cam / sua / chot ở B): không thấy, không sửa chứng từ A ──
select pg_temp.la('00000000-0000-0000-0000-000000599003');
do $$ declare x jsonb; begin
  x := pg_temp.ds(format('select public.ds_chung_tu_ban_ghi(%L)', pg_temp.v('d1')));
  perform pg_temp.ck('B1 khối chứng từ thẻ: không có chứng từ A', jsonb_array_length(x -> 'chung_tu') = 0);
  perform pg_temp.ck('B1b khối chứng từ thẻ: không có sổ thu A', jsonb_array_length(x -> 'thu') = 0);
  perform pg_temp.ck('B2 chi tiết HD A: bị chặn', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd'))) is not null);
  perform pg_temp.ck('B2b chi tiết BG A (giá vốn): bị chặn', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('bg'))) is not null);
  perform pg_temp.ck('B3 đổi trạng thái BG A: bị chặn', pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg'), 'da_gui')) is not null);
  perform pg_temp.ck('B3b đổi BG A về Nháp: bị chặn', pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg'), 'nhap')) is not null);
  perform pg_temp.ck('B4 ds_chung_tu(A) báo giá: rỗng', jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'bao_gia'))) = 0);
  perform pg_temp.ck('B4b ds_chung_tu(A) hoá đơn: rỗng', jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don'))) = 0);
  x := pg_temp.ds(format('select public.ds_phat_sinh_ban_ghi(%L)', pg_temp.v('d1')));
  perform pg_temp.ck('B5 phát sinh: không lộ hoá đơn A', (x -> 'ds' -> 0 -> 'hoa_don') is null or jsonb_typeof(x -> 'ds' -> 0 -> 'hoa_don') = 'null');
  perform pg_temp.ck('B6 xoá phát sinh gắn HD A: bị chặn', pg_temp.loi(format('select public.xoa_phat_sinh(%L)', pg_temp.v('ps'))) is not null);
  x := pg_temp.ds(format('select public.chung_tu_doi_tac(%L)', pg_temp.v('kh_b')));
  perform pg_temp.ck('B7 hồ sơ khách B: không có chứng từ A', coalesce(jsonb_array_length(x -> 'chung_tu'), 0) = 0);
end $$;
-- B lập báo giá mới (A.2): số theo dãy B, khối thẻ chỉ thấy báo giá của B
do $$ declare v uuid; x jsonb; begin
  v := public.tao_bao_gia(pg_temp.v('d1'));
  perform pg_temp.ck('B8 (A.2) báo giá B lấy số dãy B (1), không 47', pg_temp.so_ct(v) = 1);
  x := public.ds_chung_tu_ban_ghi(pg_temp.v('d1'));
  perform pg_temp.ck('B9 khối thẻ chỉ còn báo giá B', jsonb_array_length(x -> 'chung_tu') = 1 and x -> 'chung_tu' -> 0 ->> 'id' = v::text);
  insert into t values ('bg_b', v);
end $$;

-- ── KẾ TOÁN A: vẫn thấy chứng từ + sổ thu của A (chỉ đọc), khách là khách A ──
select pg_temp.la('00000000-0000-0000-0000-000000599002');
do $$ declare x jsonb; begin
  x := pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don'));
  perform pg_temp.ck('A1 ds_chung_tu(A) hoá đơn: có HD-00012', coalesce(x @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('hd'))), false));
  perform pg_temp.ck('A1b ds_chung_tu(A): khách là khách A', coalesce((select e ->> 'khach' from jsonb_array_elements(case when jsonb_typeof(x) = 'array' then x else '[]' end) e where e ->> 'id' = pg_temp.v('hd')::text) = 'Khách A 599', false));
  x := pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'bao_gia'));
  perform pg_temp.ck('A1c ds_chung_tu(A) báo giá: có BG A, không có báo giá B',
    coalesce(x @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('bg'))) and not x @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('bg_b'))), false));
  x := pg_temp.ds(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd')));
  perform pg_temp.ck('A2 chi tiết HD A: đọc được, đủ 2 dòng sổ thu', jsonb_array_length(x -> 'thu') = 2);
  perform pg_temp.ck('A2b chi tiết HD A: chỉ đọc', not coalesce((x -> 'quyen' ->> 'sua')::boolean, true) and not coalesce((x -> 'quyen' ->> 'chot')::boolean, true));
  perform pg_temp.ck('A2c chi tiết HD A: khách là khách A', x -> 'khach' ->> 'ten' = 'Khách A 599');
  perform pg_temp.ck('A2d chi tiết HD A: thẻ theo ảnh chụp lúc rời A (số 41, phụ trách Sale A), cờ cong_ty_khac',
    (x -> 'the' ->> 'so')::int = 41 and x -> 'the' ->> 'phu_trach' = 'NV 599-01' and (x -> 'the' ->> 'cong_ty_khac')::boolean);
  x := pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don'));
  perform pg_temp.ck('A1d ds_chung_tu(A): số thẻ 41, phụ trách Sale A, cờ cong_ty_khac, không có hạn đợt của B',
    coalesce((select (e ->> 'the_so')::int = 41 and e ->> 'phu_trach' = 'NV 599-01' and (e ->> 'cong_ty_khac')::boolean and e -> 'dot_han' = 'null'::jsonb
              from jsonb_array_elements(case when jsonb_typeof(x) = 'array' then x else '[]' end) e where e ->> 'id' = pg_temp.v('hd')::text), false));
  perform pg_temp.ck('A1e ds_chung_tu(A): tìm theo tên khách B không ra chứng từ A',
    coalesce(jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L, %L)', pg_temp.v('a'), 'hoa_don', '{"tim": "khách b 599"}'))), -1) = 0);
  -- vòng 1 (CHẶN tiêu đề): chứng từ công ty cũ không trả / không tìm theo tiêu đề do công ty đang giữ thẻ đặt
  x := pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don'));
  perform pg_temp.ck('A1f ds_chung_tu(A): không lộ tiêu đề B đặt (tieu_de null, không chuỗi bí mật B)',
    coalesce((select e -> 'tieu_de' = 'null'::jsonb from jsonb_array_elements(case when jsonb_typeof(x) = 'array' then x else '[]' end) e where e ->> 'id' = pg_temp.v('hd')::text), false)
    and x::text not like '%0911111111%' and x::text not like '%bi mat B%');
  perform pg_temp.ck('A1g ds_chung_tu(A): tìm theo chữ trong tiêu đề B không ra chứng từ A',
    coalesce(jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L, %L)', pg_temp.v('a'), 'hoa_don', '{"tim": "bi mat b"}'))), -1) = 0
    and coalesce(jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L, %L)', pg_temp.v('a'), 'bao_gia', '{"tim": "0911111111"}'))), -1) = 0);
  perform pg_temp.ck('A1h ds_chung_tu(A): tìm theo tên khách A (đang hiển thị) ra chứng từ A',
    coalesce(pg_temp.ds(format('select public.ds_chung_tu(%L, %L, %L)', pg_temp.v('a'), 'hoa_don', '{"tim": "khách a 599"}')) @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('hd'))), false));
  x := pg_temp.ds(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd')));
  perform pg_temp.ck('A2e chi tiết HD A: không lộ tiêu đề B đặt (the.tieu_de null)',
    coalesce(x -> 'the' ? 'tieu_de' and x -> 'the' -> 'tieu_de' = 'null'::jsonb and x::text not like '%0911111111%' and x::text not like '%bi mat B%', false));
  perform pg_temp.ck('A3 kế toán A không đổi trạng thái chứng từ A trên thẻ đã sang B (chỉ xem)', pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg'), 'da_gui')) like '%công ty cũ%');
  perform pg_temp.ck('A4 kế toán A không đọc báo giá B', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('bg_b'))) is not null);
end $$;

-- ── SALE A (phụ trách, không toàn công ty) sau khi thẻ sang B: không còn thấy chứng từ A cũ (hành vi đã chọn; vòng 1 NÊN SỬA test) ──
select pg_temp.la('00000000-0000-0000-0000-000000599001');
do $$ begin
  perform pg_temp.ck('S1 Sale A sau khi đổi: ds_chung_tu(A) không có HD A', not coalesce(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don')) @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('hd'))), true));
  perform pg_temp.ck('S2 Sale A sau khi đổi: chi tiết HD A bị chặn', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd'))) is not null);
end $$;

-- ── ĐÃ RỜI A, NV C: không thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000599006');
do $$ begin
  perform pg_temp.ck('R1 đã rời A: ds_chung_tu(A) rỗng', coalesce(jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don'))), 0) = 0);
  perform pg_temp.ck('R2 đã rời A: chi tiết bị chặn', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd'))) is not null);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000599004');
do $$ begin
  perform pg_temp.ck('C1 quản trị C: ds_chung_tu(A) rỗng', coalesce(jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don'))), 0) = 0);
  perform pg_temp.ck('C2 quản trị C: chi tiết bị chặn', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd'))) is not null);
end $$;

-- ── QUẢN TRỊ HST: thấy cả hai, không sửa chứng từ công ty cũ ──
select pg_temp.la('00000000-0000-0000-0000-000000599005');
do $$ begin
  perform pg_temp.ck('Q1 HST: ds_chung_tu(A) có HD A', coalesce(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('a'), 'hoa_don')) @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('hd'))), false));
  perform pg_temp.ck('Q2 HST: ds_chung_tu(B) có báo giá B', coalesce(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('b'), 'bao_gia')) @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('bg_b'))), false));
  perform pg_temp.ck('Q3 HST: chi tiết HD A đọc được', pg_temp.loi(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('hd'))) is null);
  perform pg_temp.ck('Q4 HST: không đổi trạng thái chứng từ A trên thẻ ở B (chỉ xem)', pg_temp.loi(format('select public.doi_trang_thai_chung_tu(%L, %L)', pg_temp.v('bg'), 'da_gui')) like '%công ty cũ%');
end $$;

-- ── G. CỬA GHI: mở lại trạng thái chứng từ A (giả lập dữ liệu đã bị mở lại trước bản vá) để chỉ còn cổng 599 chặn ──
reset role;
update public.chung_tu set trang_thai = 'nhap' where id = pg_temp.v('bg');
update public.chung_tu set trang_thai = 'chua_thu' where id = pg_temp.v('hd');
insert into public.khoan_thu (id, chung_tu_id, so_tien, ngay, ghi_chu) values ('80000000-0000-0000-0000-000000599f02', pg_temp.v('hd'), 1000, current_date, 'Thu thử A');
insert into t values ('k2', '80000000-0000-0000-0000-000000599f02');
select pg_temp.la('00000000-0000-0000-0000-000000599003');
do $$ begin
  perform pg_temp.ck('G1 quản trị B xoá báo giá nháp của A: chặn', pg_temp.loi(format('select public.xoa_bao_gia_nhap(%L)', pg_temp.v('bg'))) like 'Cần quyền%');
  perform pg_temp.ck('G2 quản trị B sửa hoá đơn A: chặn', pg_temp.loi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), '{"ghi_chu": "B sửa"}')) like 'Cần quyền%');
  perform pg_temp.ck('G3 quản trị B ghi thu vào hoá đơn A: chặn', pg_temp.loi(format('select public.ghi_khoan_thu(%L, %L)', pg_temp.v('hd'), '{"so_tien": 1000}')) like 'Cần quyền%');
  perform pg_temp.ck('G4 quản trị B đảo khoản thu của A: chặn', pg_temp.loi(format('select public.dao_khoan_thu(%L, %L)', pg_temp.v('k2'), 'B đảo thử khoản thu của A')) like 'Cần quyền%');
end $$;
reset role;
update public.chung_tu set trang_thai = 'da_gui' where id = pg_temp.v('bg');
select pg_temp.la('00000000-0000-0000-0000-000000599003');
do $$ begin
  perform pg_temp.ck('G5 quản trị B lập đơn từ báo giá A (đã gửi): chặn', pg_temp.loi(format('select public.chuyen_chung_tu(%L)', pg_temp.v('bg'))) like 'Cần quyền%');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000599005');
do $$ begin
  perform pg_temp.ck('G6 HST ghi thu vào hoá đơn A trên thẻ ở B: chặn (chỉ xem)', pg_temp.loi(format('select public.ghi_khoan_thu(%L, %L)', pg_temp.v('hd'), '{"so_tien": 1000}')) like '%công ty cũ%');
  perform pg_temp.ck('G7 HST đảo khoản thu A: chặn (chỉ xem)', pg_temp.loi(format('select public.dao_khoan_thu(%L, %L)', pg_temp.v('k2'), 'HST đảo thử khoản thu A')) like '%công ty cũ%');
  perform pg_temp.ck('G8 HST lập đơn từ báo giá A: chặn (chỉ xem)', pg_temp.loi(format('select public.chuyen_chung_tu(%L)', pg_temp.v('bg'))) like '%công ty cũ%');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000599002');
do $$ begin
  perform pg_temp.ck('G9 kế toán A sửa hoá đơn A trên thẻ ở B: chặn (chỉ xem)', pg_temp.loi(format('select public.sua_chung_tu(%L, %L)', pg_temp.v('hd'), '{"ghi_chu": "A sửa"}')) like '%công ty cũ%');
end $$;
reset role;
do $$ begin
  perform pg_temp.ck('G10 dữ liệu A không đổi: báo giá còn, không có đơn lấy gốc, sổ thu 3 dòng, ghi chú hoá đơn không đổi',
    exists (select 1 from public.chung_tu where id = pg_temp.v('bg'))
    and not exists (select 1 from public.chung_tu where goc_id = pg_temp.v('bg'))
    and (select count(*) from public.khoan_thu where chung_tu_id = pg_temp.v('hd')) = 3
    and (select ghi_chu from public.chung_tu where id = pg_temp.v('hd')) is null);
end $$;
-- trả trạng thái như sau khi đổi công ty (đảo khoản thu thử bằng dòng đảo: sổ thu chỉ ghi thêm)
insert into public.khoan_thu (chung_tu_id, so_tien, ngay, dao_cua_id, ly_do)
select pg_temp.v('hd'), -1000, current_date, pg_temp.v('k2'), 'Đảo khoản thu thử'
where not exists (select 1 from public.khoan_thu where dao_cua_id = pg_temp.v('k2'));   -- trước bản vá: G4 đã đảo được
update public.chung_tu set trang_thai = 'tu_choi' where id = pg_temp.v('bg');
update public.chung_tu set trang_thai = 'huy' where id = pg_temp.v('hd');

-- ── K. Khôi phục thẻ về A (B đã huỷ báo giá của mình): thẻ chỉ còn chứng từ A; báo giá B ở lại danh sách B, chỉ đọc ──
update public.chung_tu set trang_thai = 'tu_choi' where id = pg_temp.v('bg_b');
select pg_temp.la('00000000-0000-0000-0000-000000599001');
do $$ begin
  perform pg_temp.ck('K0 Sale A khôi phục thẻ về A', pg_temp.loi(format('select public.khoi_phuc_doi_cong_ty_crm(%L, %L)', pg_temp.v('d1'), 'Đổi nhầm, đưa về')) is null);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000599005');
do $$ declare x jsonb; begin
  x := pg_temp.ds(format('select public.ds_chung_tu_ban_ghi(%L)', pg_temp.v('d1')));
  perform pg_temp.ck('K1 khối thẻ ở A: đủ 3 chứng từ A, không có báo giá B',
    coalesce(jsonb_array_length(x -> 'chung_tu') = 3 and not (x -> 'chung_tu') @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('bg_b'))), false));
end $$;
reset role;
update public.ban_ghi set tieu_de = 'Khach A 599 — 0922222222 (bi mat A)' where id = pg_temp.v('d1');   -- A sửa tiêu đề sau khi thẻ về (dữ liệu giả)
select pg_temp.la('00000000-0000-0000-0000-000000599003');
do $$ declare x jsonb; begin
  x := pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('b'), 'bao_gia'));
  perform pg_temp.ck('K5 quản trị B: ds_chung_tu(B) không lộ tiêu đề A đặt sau khi thẻ về A',
    coalesce((select e -> 'tieu_de' = 'null'::jsonb from jsonb_array_elements(case when jsonb_typeof(x) = 'array' then x else '[]' end) e where e ->> 'id' = pg_temp.v('bg_b')::text), false)
    and x::text not like '%0922222222%' and x::text not like '%bi mat A%');
  perform pg_temp.ck('K6 quản trị B: tìm theo chữ trong tiêu đề A không ra báo giá B',
    coalesce(jsonb_array_length(pg_temp.ds(format('select public.ds_chung_tu(%L, %L, %L)', pg_temp.v('b'), 'bao_gia', '{"tim": "bi mat a"}'))), -1) = 0);
  x := pg_temp.ds(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('bg_b')));
  perform pg_temp.ck('K7 quản trị B: chi tiết báo giá B không lộ tiêu đề A đặt',
    coalesce(x -> 'the' ? 'tieu_de' and x -> 'the' -> 'tieu_de' = 'null'::jsonb and x::text not like '%0922222222%', false));
  perform pg_temp.ck('K2 quản trị B vẫn thấy báo giá B ở danh sách B',
    coalesce(pg_temp.ds(format('select public.ds_chung_tu(%L, %L)', pg_temp.v('b'), 'bao_gia')) @> jsonb_build_array(jsonb_build_object('id', pg_temp.v('bg_b'))), false));
  x := pg_temp.ds(format('select public.chi_tiet_chung_tu(%L)', pg_temp.v('bg_b')));
  perform pg_temp.ck('K3 quản trị B đọc chi tiết báo giá B, chỉ đọc, không lộ khách / phụ trách của A',
    x ->> 'id' = pg_temp.v('bg_b')::text and not coalesce((x -> 'quyen' ->> 'sua')::boolean, true) and not coalesce((x ->> 'xoa_duoc')::boolean, true)
    and x -> 'khach' = 'null'::jsonb and x -> 'the' -> 'phu_trach' = 'null'::jsonb);
  perform pg_temp.ck('K4 quản trị B không còn thấy chứng từ qua thẻ đã về A', pg_temp.loi(format('select public.ds_chung_tu_ban_ghi(%L)', pg_temp.v('d1'))) like 'Cần quyền%');
end $$;

reset role;
do $$ begin
  assert not exists (select 1 from kq where not dat), 'Hỏng: ' || (select string_agg(split_part(ten, ' ', 1), ',' order by n) from kq where not dat) || ' ;; Đạt: ' || coalesce((select string_agg(split_part(ten, ' ', 1), ',' order by n) from kq where dat), '-');
end $$;

rollback;
