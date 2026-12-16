-- Kiểm 258: giá vốn — hàng hoá lưu / giữ khi không gửi; dòng hàng lấy giá vốn hàng hoá khi không gửi, nhận giá vốn gửi, null khi gửi null;
--   chứng từ chụp giá vốn (báo giá → đơn), sửa đơn giữ / đổi giá vốn; chặn giá vốn âm. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000258001', 'u258@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000258a01', 'h-258', 'H258');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000258c01', '30000000-0000-0000-0000-000000258a01', 'ct258', 'Công ty 258');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id = '10000000-0000-0000-0000-000000258c01' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000258001', '30000000-0000-0000-0000-000000258a01', '00000000-0000-0000-0000-000000258001', 'NV 258', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay)
values ('20000000-0000-0000-0000-000000258001', '10000000-0000-0000-0000-000000258c01', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000258a01', '20000000-0000-0000-0000-000000258001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000258a01' and ma = 'crm';

-- 602 (T-454 PR-3): cột hang_hoa.gia_von không còn select thẳng được bằng vai authenticated, nên đọc giá vốn qua cửa gia_von_hang_hoa
--   (người chạy là quản trị công ty + quản trị HST, có quyền). Ý nghĩa test giữ nguyên: lưu giá vốn, không gửi thì giữ.
select pg_temp.la('00000000-0000-0000-0000-000000258001');
do $$ declare d jsonb; c jsonb; v_bg uuid; v_dh uuid; v_loi text; v_hh uuid; begin
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000258a01', '10000000-0000-0000-0000-000000258c01',
    '[{"ma": "TB01", "ten": "Tủ bếp dưới", "don_vi": "m", "gia_ban": 2500000, "gia_von": 1600000}]');
  select id into v_hh from public.hang_hoa where ma = 'TB01' and cong_ty_id = '10000000-0000-0000-0000-000000258c01';
  assert (public.gia_von_hang_hoa('30000000-0000-0000-0000-000000258a01', '10000000-0000-0000-0000-000000258c01') ->> v_hh::text)::numeric = 1600000, 'hàng hoá lưu giá vốn';
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000258a01', '10000000-0000-0000-0000-000000258c01',
    '[{"ma": "TB01", "ten": "Tủ bếp dưới", "don_vi": "m", "gia_ban": 2600000}]');
  assert (public.gia_von_hang_hoa('30000000-0000-0000-0000-000000258a01', '10000000-0000-0000-0000-000000258c01') ->> v_hh::text)::numeric = 1600000, 'không gửi giá vốn → giữ';

  insert into t values ('c1', public.tao_ban_ghi('10000000-0000-0000-0000-000000258c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 258"}'));
  perform public.luu_dong_ban_ghi(pg_temp.v('c1'), jsonb_build_array(
    jsonb_build_object('hang_hoa_id', v_hh, 'so_luong', 2),
    jsonb_build_object('ten', 'Lắp đặt', 'so_luong', 1, 'don_gia', 500000, 'gia_von', 200000),
    jsonb_build_object('hang_hoa_id', v_hh, 'so_luong', 1, 'gia_von', null)));
  d := public.ds_dong_ban_ghi(pg_temp.v('c1'));
  assert (d -> 'dong' -> 0 ->> 'gia_von')::numeric = 1600000, 'dòng từ hàng hoá lấy giá vốn hàng hoá';
  assert (d -> 'dong' -> 1 ->> 'gia_von')::numeric = 200000, 'dòng tự nhập nhận giá vốn gửi';
  assert d -> 'dong' -> 2 -> 'gia_von' = 'null'::jsonb, 'gửi null → không có giá vốn';
  v_bg := public.tao_bao_gia(pg_temp.v('c1'), null, null, null, 0, 'tien');
  c := public.chi_tiet_chung_tu(v_bg);
  assert (c -> 'dong' -> 0 ->> 'gia_von')::numeric = 1600000 and (c -> 'dong' -> 1 ->> 'gia_von')::numeric = 200000, 'báo giá chụp giá vốn';
  v_dh := public.chuyen_chung_tu(v_bg, null, null, null);
  assert (public.chi_tiet_chung_tu(v_dh) -> 'dong' -> 1 ->> 'gia_von')::numeric = 200000, 'đơn chép giá vốn';
  perform public.sua_chung_tu(v_dh, '{"dong": [{"ten": "Lắp đặt", "so_luong": 1, "don_gia": 500000, "gia_von": 250000}]}');
  assert (public.chi_tiet_chung_tu(v_dh) -> 'dong' -> 0 ->> 'gia_von')::numeric = 250000, 'sửa đơn đổi giá vốn';
  begin perform public.luu_dong_ban_ghi(pg_temp.v('c1'), '[{"ten": "X", "so_luong": 1, "don_gia": 1, "gia_von": -5}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn giá vốn âm: ' || coalesce(v_loi, 'không lỗi');
end $$;

rollback;
