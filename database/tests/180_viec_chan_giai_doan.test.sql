-- Kiểm 180: việc chặn giai đoạn + ghi chú việc. Mẫu có cờ → việc sinh ra mang cờ và mã giai đoạn; tiến lên / chốt bị chặn khi còn
--   việc chặn chưa xong (lỗi kể tên việc, không kể việc thường); lùi cột và sang cột huỷ không bị chặn; việc chặn của giai đoạn khác
--   không chặn; xong việc thì đi được; việc tay gắn giai đoạn đang đứng, lưu/sửa ghi chú; hàng loạt báo lỗi từng thẻ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000180001', 'u180@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000180a01', 'h-180', 'H180');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000180c01', '30000000-0000-0000-0000-000000180a01', 'ct180', 'Công ty 180');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000180c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000180a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000180001', '30000000-0000-0000-0000-000000180a01', '00000000-0000-0000-0000-000000180001', 'QT 180', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000180001', '10000000-0000-0000-0000-000000180c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000180a01', '20000000-0000-0000-0000-000000180001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
-- lỗi của một lời gọi chuyen_buoc ('' = không lỗi)
create function pg_temp.loi(p_the uuid, p_buoc uuid, p_ly_do text default null) returns text language plpgsql as $$
begin perform public.chuyen_buoc(p_the, p_buoc, p_ly_do); return ''; exception when raise_exception then return sqlerrm; end $$;
grant execute on function pg_temp.loi(uuid, uuid, text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000180c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000180a01' and ma = 'crm';
-- b_1 Tiếp nhận · b_2 Tư vấn · b_3 Chuyển Deal (→ b_5) · b_4 Lead không phù hợp (huy) · b_5 Thiết kế · b_6 Chốt (thang) · b_7 Thua (huy)
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

select pg_temp.la('00000000-0000-0000-0000-000000180001');
do $$ declare e text; r jsonb; begin
  insert into t values ('m_chan', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'Gọi khách', 'chan_chuyen', true)));
  insert into t values ('m_thuong', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'Gửi tài liệu')));
  insert into t values ('m_b5', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_5'), 'tieu_de', 'Đo đạc', 'chan_chuyen', true)));
  assert (select chan_chuyen from public.module_viec_mau where id = pg_temp.v('m_chan')), 'mẫu lưu cờ';
  assert not (select chan_chuyen from public.module_viec_mau where id = pg_temp.v('m_thuong')), 'mặc định không chặn';

  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C1"}'));
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_2'));
  assert (select chan_chuyen and ma_chuan = pg_temp.ma('b_2') from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m_chan')),
    'việc sinh ra mang cờ + mã giai đoạn';
  r := public.ds_viec_ban_ghi(pg_temp.v('c1'));
  assert exists (select 1 from jsonb_array_elements(r) x where x ->> 'tieu_de' = 'Gọi khách' and (x ->> 'chan_chuyen')::boolean), 'ds trả chan_chuyen';

  -- tiến lên: chặn, kể tên việc chặn, không kể việc thường
  e := pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_3'));
  assert e = 'Chưa chuyển được sang "Chuyển Deal": cần làm xong việc "Gọi khách"', e;
  -- sang cột thắng (bỏ qua nhiều cột): cũng chặn
  e := pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_6'));
  assert e like 'Chưa chuyển được sang "Chốt hợp đồng"%Gọi khách%', e;
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c1')) = pg_temp.v('b_2'), 'vẫn ở b_2';
  -- lùi cột: không chặn; quay lại b_2 (tiến từ b_1, b_1 không có việc chặn): không chặn
  assert pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_1')) = '', 'lùi không chặn';
  assert pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_2')) = '', 'việc chặn của giai đoạn khác không chặn';
  -- sang huỷ: không chặn (vẫn cần lý do); mở lại (lùi) rồi xong việc thì tiến được
  assert pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_4'), 'Không phù hợp') = '', 'huỷ không chặn';
  assert pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_2'), 'Khách quay lại') = '', 'mở lại';   -- 486: mở lại cần lý do
  perform public.luu_viec_ban_ghi(pg_temp.v('c1'), (select id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m_chan')),
    '{"xong": true}');
  assert pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_3')) = '', 'xong việc thì đi được';
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c1')) = pg_temp.v('b_5'), 'tự chuyển sang Deal';

  -- b_5: việc mẫu "Đo đạc" chặn + việc tay chặn có ghi chú → kể cả hai
  insert into t values ('v_tay', public.luu_viec_ban_ghi(pg_temp.v('c1'), null, '{"tieu_de": "Duyệt bản vẽ", "chan_chuyen": true, "mo_ta": "  Gửi khách ký  "}'));
  assert (select chan_chuyen and ma_chuan = pg_temp.ma('b_5') and mo_ta = 'Gửi khách ký' from public.ban_ghi_viec where id = pg_temp.v('v_tay')),
    'việc tay gắn giai đoạn đang đứng, ghi chú cắt khoảng trắng';
  e := pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_6'));
  assert e like '%"Đo đạc"%' and e like '%"Duyệt bản vẽ"%', e;
  -- sửa ghi chú không đổi trường khác; xoá ghi chú
  perform public.luu_viec_ban_ghi(pg_temp.v('c1'), pg_temp.v('v_tay'), '{"mo_ta": "Ký bản 2"}');
  assert (select mo_ta = 'Ký bản 2' and chan_chuyen and tieu_de = 'Duyệt bản vẽ' from public.ban_ghi_viec where id = pg_temp.v('v_tay')), 'sửa ghi chú';
  perform public.luu_viec_ban_ghi(pg_temp.v('c1'), pg_temp.v('v_tay'), '{"mo_ta": ""}');
  assert (select mo_ta is null from public.ban_ghi_viec where id = pg_temp.v('v_tay')), 'xoá ghi chú';
  begin perform public.luu_viec_ban_ghi(pg_temp.v('c1'), pg_temp.v('v_tay'), jsonb_build_object('mo_ta', repeat('x', 2001))); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Ghi chú việc tối đa 2000 ký tự', sqlerrm; end;

  -- hàng loạt: mỗi thẻ bị chặn báo lỗi riêng. 516: Lead c2 nhảy thẳng sang Chốt bỏ qua "Thiết kế" (mẫu chặn "Đo đạc") cũng bị chặn
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C2"}'));
  r := public.thao_tac_hang_loat(array[pg_temp.v('c1'), pg_temp.v('c2')], 'buoc', jsonb_build_object('buoc_id', pg_temp.v('b_6')));
  -- thứ tự các dòng lỗi không cố định: kiểm theo id thẻ
  assert (r ->> 'thanh_cong')::int = 0 and (r ->> 'tu_choi')::int = 2
    and exists (select 1 from jsonb_array_elements(r -> 'loi') x(l) where l ->> 'id' = pg_temp.v('c1')::text and l ->> 'loi' like '%Duyệt bản vẽ%')
    and exists (select 1 from jsonb_array_elements(r -> 'loi') x(l) where l ->> 'id' = pg_temp.v('c2')::text and l ->> 'loi' like '%đi qua giai đoạn%"Đo đạc"%'), r::text;

  -- bỏ cờ việc tay, xong việc mẫu → chốt được
  perform public.luu_viec_ban_ghi(pg_temp.v('c1'), pg_temp.v('v_tay'), '{"chan_chuyen": false}');
  perform public.luu_viec_ban_ghi(pg_temp.v('c1'), (select id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m_b5')), '{"xong": true}');
  assert pg_temp.loi(pg_temp.v('c1'), pg_temp.v('b_6')) = '', 'hết việc chặn thì chốt được';
end $$;
reset role;

rollback;
