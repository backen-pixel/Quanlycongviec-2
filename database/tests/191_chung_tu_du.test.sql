-- Kiểm 191: chiết khấu tổng (% / tiền) tính đúng tổng + thuế, chép sang đơn / hoá đơn, công nợ theo tổng sau chiết khấu; điều khoản, hạn,
--   ghi chú khi lập / chuyển; diễn giải dòng; MST khách trên tờ in; báo giá hết hạn (cờ + lọc); xoá báo giá nháp (quyền, trạng thái, nhật ký).
--   NV (phụ trách, xem tiền, KHÔNG chốt) · N2 (tham gia, KHÔNG xem tiền) · X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 01 QT · 02 NV · 03 N2 · 04 X
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001910' || x)::uuid, 'u191' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000191a01', 'h-191', 'H191'), ('30000000-0000-0000-0000-000000191a02', 'h-191b', 'H191b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, ma_so_thue, dia_chi) values
  ('10000000-0000-0000-0000-000000191c01', '30000000-0000-0000-0000-000000191a01', 'ct191a', 'Công ty 191A', '0109999999', '1 Phố Huế'),
  ('10000000-0000-0000-0000-000000191c02', '30000000-0000-0000-0000-000000191a02', 'ct191x', 'Công ty 191X', null, null);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000001910' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000191a02' else '30000000-0000-0000-0000-000000191a01' end::uuid,
  ('00000000-0000-0000-0000-0000001910' || x)::uuid, 'NV191 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000191001', '10000000-0000-0000-0000-000000191c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000191002', '10000000-0000-0000-0000-000000191c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000191003', '10000000-0000-0000-0000-000000191c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000191004', '10000000-0000-0000-0000-000000191c02', 'quan_tri', '2024-01-01');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000191a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
create function pg_temp.dat_han_cu(p uuid) returns void language sql security definer as $$ update public.chung_tu set han = '2020-01-01' where id = p $$;
grant execute on function pg_temp.dat_han_cu(uuid) to authenticated;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000191a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000191001');
do $$ begin
  insert into t values ('the', public.tao_ban_ghi('10000000-0000-0000-0000-000000191c01', pg_temp.v('crm'),
    '{"tieu_de": "Bếp nhà anh C", "phu_trach_id": "20000000-0000-0000-0000-000000191002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('the'), array['20000000-0000-0000-0000-000000191003'::uuid]);
end $$;
reset role;
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, ma_so_thue, ten_cong_ty)
  values ('40000000-0000-0000-0000-000000191d01', '30000000-0000-0000-0000-000000191a01', '10000000-0000-0000-0000-000000191c01', 'Anh C', '0901111222',
          '0312345678', 'Công ty TNHH C');
update public.ban_ghi set doi_tac_id = '40000000-0000-0000-0000-000000191d01' where id = (select v from t where k = 'the');

-- NV: dòng có diễn giải; báo giá chiết khấu 10%: hàng 4.800.000 − CK 480.000, thuế 360.000 → 324.000, tổng 4.644.000
select pg_temp.la('00000000-0000-0000-0000-000000191002');
do $$ declare v jsonb; begin
  perform public.luu_dong_ban_ghi(pg_temp.v('the'), '[{"ten": "Tủ bếp", "mo_ta": "Gỗ MDF chống ẩm, dài 3,2 m", "so_luong": 2, "don_gia": 2500000, "chiet_khau": 10, "thue": 8},
    {"ten": "Lắp đặt", "so_luong": 1, "don_gia": 300000}]');
  v := public.ds_dong_ban_ghi(pg_temp.v('the'));
  assert v -> 'dong' -> 0 ->> 'mo_ta' = 'Gỗ MDF chống ẩm, dài 3,2 m' and v -> 'dong' -> 1 ->> 'mo_ta' is null, 'diễn giải dòng thẻ';
  begin perform public.luu_dong_ban_ghi(pg_temp.v('the'), jsonb_build_array(jsonb_build_object('ten', 'x', 'so_luong', 1, 'mo_ta', repeat('a', 1001))));
    raise exception 'LỖI: diễn giải quá dài lọt'; exception when raise_exception then assert sqlerrm like 'Dòng 1:%', sqlerrm; end;
  assert jsonb_array_length(public.ds_dong_ban_ghi(pg_temp.v('the')) -> 'dong') = 2, 'dòng cũ còn (lỗi trên huỷ cả lệnh)';

  begin perform public.tao_bao_gia(pg_temp.v('the'), null, null, null, 5000000, 'tien'); raise exception 'LỖI: chiết khấu vượt tiền hàng';
    exception when raise_exception then assert sqlerrm like 'Chiết khấu tổng (5.000.000 đ) lớn hơn%' or sqlerrm like 'Chiết khấu tổng (5,000,000 đ) lớn hơn%', sqlerrm; end;
  begin perform public.tao_bao_gia(pg_temp.v('the'), null, null, null, 150, 'phan_tram'); raise exception 'LỖI: chiết khấu 150%%';
    exception when raise_exception then assert sqlerrm like 'Chiết khấu tổng không hợp lệ%', sqlerrm; end;
  begin perform public.tao_bao_gia(pg_temp.v('the'), null, null, null, 10, 'bitcoin'); raise exception 'LỖI: kiểu chiết khấu sai';
    exception when raise_exception then assert sqlerrm like 'Chiết khấu tổng không hợp lệ%', sqlerrm; end;

  insert into t values ('bg1', public.tao_bao_gia(pg_temp.v('the'), '2099-12-31', 'Giá gồm vận chuyển', 'Cọc 50%, còn lại khi bàn giao', 10, 'phan_tram'));
  v := public.chi_tiet_chung_tu(pg_temp.v('bg1'));
  assert (v ->> 'tong_truoc_thue')::numeric = 4800000 and (v ->> 'tien_chiet_khau')::numeric = 480000, 'cộng hàng + CK: ' || v::text;
  assert (v ->> 'tien_thue')::numeric = 324000 and (v ->> 'tong_tien')::numeric = 4644000, 'thuế theo tỉ lệ + tổng: ' || (v ->> 'tong_tien');
  assert v ->> 'chiet_khau_kieu' = 'phan_tram' and (v ->> 'chiet_khau')::numeric = 10, 'lưu kiểu CK';
  assert v ->> 'han' = '2099-12-31' and v ->> 'ghi_chu' = 'Giá gồm vận chuyển' and v ->> 'dieu_khoan' = 'Cọc 50%, còn lại khi bàn giao', 'hạn, ghi chú, điều khoản';
  assert v -> 'khach' ->> 'ma_so_thue' = '0312345678' and v -> 'khach' ->> 'ten_cong_ty' = 'Công ty TNHH C', 'MST khách để in';
  assert v -> 'cong_ty' ->> 'ma_so_thue' = '0109999999' and v -> 'cong_ty' ->> 'dia_chi' = '1 Phố Huế', 'MST + địa chỉ công ty để in';
  assert v -> 'dong' -> 0 ->> 'mo_ta' = 'Gỗ MDF chống ẩm, dài 3,2 m', 'diễn giải chụp sang chứng từ';
  assert (v ->> 'het_han')::boolean = false and (v ->> 'xoa_duoc')::boolean = true, 'còn hạn, nháp xoá được';

  -- chiết khấu tiền cố định: 800.000 → thuế 360.000 × 4.000.000 / 4.800.000 = 300.000 → tổng 4.300.000; hạn đã qua → hết hạn
  insert into t values ('bg2', public.tao_bao_gia(pg_temp.v('the'), current_date, null, null, 800000, 'tien'));
  perform pg_temp.dat_han_cu(pg_temp.v('bg2'));   -- 489: không lập được báo giá hạn đã qua → lùi hạn bằng tay
  v := public.chi_tiet_chung_tu(pg_temp.v('bg2'));
  assert v ->> 'ma' = 'BG-00001 v2' and (v ->> 'tong_tien')::numeric = 4300000 and (v ->> 'tien_thue')::numeric = 300000, 'CK tiền: ' || (v ->> 'tong_tien');
  assert (v ->> 'het_han')::boolean, 'BG hạn 2020 còn nháp → hết hạn';
  v := public.ds_chung_tu('10000000-0000-0000-0000-000000191c01', 'bao_gia', '{"het_han": true}');
  assert jsonb_array_length(v) = 1 and v -> 0 ->> 'ma' = 'BG-00001 v2' and (v -> 0 ->> 'het_han')::boolean, 'lọc hết hạn';
  assert (select bool_and(not (x ->> 'het_han')::boolean) from jsonb_array_elements(public.ds_chung_tu_ban_ghi(pg_temp.v('the')) -> 'chung_tu') x
          where x ->> 'id' = pg_temp.v('bg1')::text), 'cờ hết hạn trong khối thẻ';
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg2'), 'tu_choi');
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000191c01', 'bao_gia', '{"het_han": true}')) = 0, 'từ chối → không còn "hết hạn"';

  -- xoá báo giá: chỉ nháp
  begin perform public.xoa_bao_gia_nhap(pg_temp.v('bg2')); raise exception 'LỖI: xoá báo giá đã từ chối';
    exception when raise_exception then assert sqlerrm like 'Chỉ xoá được báo giá còn nháp%', sqlerrm; end;
  insert into t values ('bg3', public.tao_bao_gia(pg_temp.v('the')));
  perform public.xoa_bao_gia_nhap(pg_temp.v('bg3'));
  begin perform public.chi_tiet_chung_tu(pg_temp.v('bg3')); raise exception 'LỖI: báo giá đã xoá còn đọc được';
    exception when raise_exception then assert sqlerrm = 'Không có chứng từ này', sqlerrm; end;
  perform public.doi_trang_thai_chung_tu(pg_temp.v('bg1'), 'da_gui');
  begin perform public.xoa_bao_gia_nhap(pg_temp.v('bg1')); raise exception 'LỖI: xoá báo giá đã gửi';
    exception when raise_exception then assert sqlerrm like 'Chỉ xoá được%', sqlerrm; end;
end $$;
reset role;

-- N2 (không xem tiền), X (HST khác): không xoá, không đọc
select pg_temp.la('00000000-0000-0000-0000-000000191001');
do $$ begin insert into t values ('bg4', public.tao_bao_gia(pg_temp.v('the'))); end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000191003');
do $$ begin
  begin perform public.xoa_bao_gia_nhap(pg_temp.v('bg4')); raise exception 'LỖI: N2 xoá báo giá'; exception when insufficient_privilege then null; end;
  begin perform public.chi_tiet_chung_tu(pg_temp.v('bg1')); raise exception 'LỖI: N2 đọc báo giá'; exception when insufficient_privilege then null; end;
  assert jsonb_array_length(public.ds_chung_tu('10000000-0000-0000-0000-000000191c01', 'bao_gia', '{"het_han": true}')) = 0, 'N2: rỗng';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000191004');
do $$ begin
  begin perform public.xoa_bao_gia_nhap(pg_temp.v('bg4')); raise exception 'LỖI: X xoá báo giá'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- QT: chuyển giữ CK + điều khoản; ghi chú mới khi chuyển; hạn thanh toán; thu đủ = tổng sau CK
select pg_temp.la('00000000-0000-0000-0000-000000191001');
do $$ declare v jsonb; begin
  insert into t values ('dh', public.chuyen_chung_tu(pg_temp.v('bg1')));
  v := public.chi_tiet_chung_tu(pg_temp.v('dh'));
  assert (v ->> 'tong_tien')::numeric = 4644000 and (v ->> 'tien_chiet_khau')::numeric = 480000, 'đơn giữ CK: ' || (v ->> 'tong_tien');
  assert v ->> 'ghi_chu' = 'Giá gồm vận chuyển' and v ->> 'dieu_khoan' = 'Cọc 50%, còn lại khi bàn giao' and v ->> 'han' is null, 'đơn chép ghi chú, điều khoản';
  insert into t values ('hd', public.chuyen_chung_tu(pg_temp.v('dh'), '2027-01-15', 'Chuyển khoản trước 15/01', 'Thanh toán một lần'));
  v := public.chi_tiet_chung_tu(pg_temp.v('hd'));
  assert v ->> 'han' = '2027-01-15' and v ->> 'ghi_chu' = 'Chuyển khoản trước 15/01' and v ->> 'dieu_khoan' = 'Thanh toán một lần', 'HĐ: hạn, ghi chú, điều khoản mới';
  assert (v ->> 'tong_tien')::numeric = 4644000 and (v ->> 'het_han')::boolean = false and (v ->> 'xoa_duoc')::boolean = false, 'HĐ tổng sau CK, không xoá';
  begin perform public.xoa_bao_gia_nhap(pg_temp.v('hd')); raise exception 'LỖI: xoá hoá đơn'; exception when raise_exception then null; end;
  begin perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 4800000}'); raise exception 'LỖI: thu theo tổng trước CK';
    exception when raise_exception then assert sqlerrm like 'Thu vượt%', sqlerrm; end;
  perform public.ghi_khoan_thu(pg_temp.v('hd'), '{"so_tien": 4644000}');
  assert public.chi_tiet_chung_tu(pg_temp.v('hd')) ->> 'trang_thai' = 'da_thu', 'thu đủ tổng sau CK';
end $$;
reset role;

do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'chung_tu' and hanh_dong = 'DELETE' and ban_ghi_id = (select v from t where k = 'bg3')::text
                 and truoc ->> 'ma' = 'BG-00001 v3'), 'nhật ký xoá báo giá';
  assert exists (select 1 from public.chung_tu where id = (select v from t where k = 'bg4')), 'bg4 còn (N2, X không xoá được)';
end $$;

rollback;
