-- Kiểm 140: mẫu việc theo giai đoạn. Chỉ quản trị HST lưu mẫu; thẻ vào giai đoạn → sinh việc (hạn, checklist, người làm = phụ trách
--   vừa được tự giao bởi 120 / người cụ thể); quay lại giai đoạn không sinh trùng; thẻ mới ở cột bắt đầu cũng sinh; người cụ thể đã rời
--   công ty → phụ trách; bù việc sau khi xoá; module tắt "viec" thì không sinh; thứ tự trigger. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST + công ty · NV1, NV2 = nhân viên · NV3 = đã nghỉ ở công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001400' || x)::uuid, 'u140' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000140a01', 'h-140', 'H140');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000140c01', '30000000-0000-0000-0000-000000140a01', 'ct140', 'Công ty 140');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000140c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000140a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001400' || x)::uuid, '30000000-0000-0000-0000-000000140a01', ('00000000-0000-0000-0000-0000001400' || x)::uuid, 'NV 140-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000140001', '10000000-0000-0000-0000-000000140c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000140002', '10000000-0000-0000-0000-000000140c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000140003', '10000000-0000-0000-0000-000000140c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000140004', '10000000-0000-0000-0000-000000140c01', 'nhan_vien', '2024-01-01', '2025-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000140a01', '20000000-0000-0000-0000-000000140001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ma(k text) returns text language sql as $$ select ma_chuan from public.module_buoc where id = pg_temp.v(k) $$;
grant execute on function pg_temp.ma(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000140c01'), ('qt', '20000000-0000-0000-0000-000000140001'),
  ('nv1', '20000000-0000-0000-0000-000000140002'), ('nv2', '20000000-0000-0000-0000-000000140003'), ('nv3', '20000000-0000-0000-0000-000000140004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000140a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

-- thứ tự trigger: cùng sự kiện Postgres chạy theo tên → sinh_viec_mau phải sau giao_nguoi_mac_dinh
do $$ begin
  assert exists (select 1 from pg_trigger where tgrelid = 'public.ban_ghi'::regclass and tgname = 'sinh_viec_mau'), 'có trigger';
  assert 'sinh_viec_mau' > 'giao_nguoi_mac_dinh' collate "C", 'tên trigger xếp sau 120';
end $$;

-- NV1 không lưu được mẫu, nhưng đọc được (RLS theo HST)
select pg_temp.la('00000000-0000-0000-0000-000000140002');
do $$ begin
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'x'));
    raise exception 'LỖI: NV1 lưu được mẫu'; exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000140001');
do $$ declare v_id uuid; begin
  -- kiểm dữ liệu
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, '{"ma_chuan": "khong_co", "tieu_de": "x"}'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Giai đoạn không thuộc module này', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', '  ')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Nhập tên việc', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'x', 'checklist', '[""]'::jsonb)); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Mục checklist không hợp lệ', sqlerrm; end;
  begin perform public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'x',
      'nguoi_lam_id', '20000000-0000-0000-0000-000000061003')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người làm không thuộc hệ sinh thái này', sqlerrm; end;

  -- b_2: "Gọi khách" (phụ trách, hạn 2 ngày, checklist), "Khảo sát" (NV2, không hạn), "Hỏi ý" (NV3 đã nghỉ → phụ trách)
  insert into t values ('m1', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', ' Gọi khách ',
    'mo_ta', 'Xác nhận nhu cầu', 'han_ngay', 2, 'checklist', jsonb_build_array(' Gọi lần 1 ', 'Ghi chú'))));
  insert into t values ('m2', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'Khảo sát',
    'nguoi_lam_id', pg_temp.v('nv2'))));
  insert into t values ('m3', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'Hỏi ý',
    'nguoi_lam_id', pg_temp.v('nv3'))));
  -- b_1 (cột bắt đầu): một mẫu, để kiểm thẻ mới
  insert into t values ('m0', public.luu_viec_mau(pg_temp.v('crm'), null, jsonb_build_object('ma_chuan', pg_temp.ma('b_1'), 'tieu_de', 'Chào khách')));
  assert (select checklist from public.module_viec_mau where id = pg_temp.v('m1')) = '["Gọi lần 1", "Ghi chú"]', 'checklist cắt khoảng trắng';
  assert (select thu_tu from public.module_viec_mau where id = pg_temp.v('m3')) = 3, 'thứ tự tăng dần';
  -- sửa
  perform public.luu_viec_mau(pg_temp.v('crm'), pg_temp.v('m1'), jsonb_build_object('ma_chuan', pg_temp.ma('b_2'), 'tieu_de', 'Gọi khách',
    'mo_ta', 'Xác nhận nhu cầu', 'han_ngay', 2, 'checklist', jsonb_build_array('Gọi lần 1', 'Ghi chú')));
  assert (select tieu_de from public.module_viec_mau where id = pg_temp.v('m1')) = 'Gọi khách', 'sửa được';

  -- người mặc định b_2 = NV1 (120)
  perform public.luu_nguoi_mac_dinh(pg_temp.v('crm'), pg_temp.v('ct'),
    jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('b_2'), 'nguoi', jsonb_build_array(pg_temp.v('nv1')))));

  -- thẻ mới ở cột bắt đầu → sinh "Chào khách"
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C1"}'));
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m0')) = 1, 'thẻ mới sinh việc cột bắt đầu';
end $$;
reset role;
update public.ban_ghi set phu_trach_id = null where id = pg_temp.v('c1');

select pg_temp.la('00000000-0000-0000-0000-000000140001');
do $$ declare r jsonb; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  -- c1 chưa phụ trách → vào b_2: 120 giao NV1, việc mẫu giao NV1 (đọc phụ trách sau trigger 120)
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_2'));
  assert (select phu_trach_id from public.ban_ghi where id = pg_temp.v('c1')) = pg_temp.v('nv1'), '120 tự giao';
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1')) = 4, 'sinh 3 việc + 1 việc cột đầu';
  assert (select nguoi_lam_id = pg_temp.v('nv1') and han = v_hom_nay + 2 and mo_ta = 'Xác nhận nhu cầu'
            and checklist = '[{"ten": "Gọi lần 1", "xong": false}, {"ten": "Ghi chú", "xong": false}]'
          from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m1')), 'việc phụ trách: người, hạn, mô tả, checklist';
  assert (select nguoi_lam_id = pg_temp.v('nv2') and han is null from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m2')), 'người cụ thể';
  assert (select nguoi_lam_id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m3')) = pg_temp.v('nv1'), 'người đã nghỉ → phụ trách';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('c1') and nhan_vien_id = pg_temp.v('nv2') and vai = 'tham_gia'), 'người làm vào tham gia';
  r := public.ds_viec_ban_ghi(pg_temp.v('c1'));
  assert r -> 0 ->> 'tieu_de' = 'Gọi khách' and r -> 0 ->> 'mo_ta' = 'Xác nhận nhu cầu', 'ds trả mô tả, việc có hạn lên trước: ' || r::text;
  assert public.dem_viec_mau_thieu(pg_temp.v('c1')) = 0, 'không thiếu';

  -- về b_1 rồi lại b_2 → không sinh trùng
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_1'));
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_2'));
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1')) = 4, 'quay lại không sinh trùng';

  -- xoá một việc mẫu → thiếu 1 → bù
  perform public.xoa_viec_ban_ghi((select id from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and mau_id = pg_temp.v('m2')));
  assert public.dem_viec_mau_thieu(pg_temp.v('c1')) = 1, 'thiếu 1';
  assert public.bu_viec_mau(pg_temp.v('c1')) = 1, 'bù 1';
  assert public.bu_viec_mau(pg_temp.v('c1')) = 0, 'bù lần hai không thêm';

  -- xoá mẫu: việc đã sinh còn, mất liên kết
  perform public.xoa_viec_mau(pg_temp.v('m3'));
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1')) = 4, 'xoá mẫu giữ việc';
end $$;
reset role;

-- NV2 đọc được mẫu, không ghi thẳng bảng, không gọi được hàm nội bộ
select pg_temp.la('00000000-0000-0000-0000-000000140003');
do $$ begin
  assert (select count(*) from public.module_viec_mau) = 3, 'NV2 đọc mẫu của HST';
  begin insert into public.module_viec_mau (module_id, he_sinh_thai_id, ma_chuan, tieu_de) values (pg_temp.v('crm'), '30000000-0000-0000-0000-000000140a01', 'b2', 'x');
    raise exception 'LỖI: ghi thẳng bảng'; exception when insufficient_privilege then null; end;
  begin perform public.sinh_viec_tu_mau(pg_temp.v('c1')); raise exception 'LỖI: gọi thẳng hàm nội bộ';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- module tắt "viec" → thẻ vào giai đoạn không sinh, đếm thiếu = 0
update public.module set chuc_nang = chuc_nang || '{"viec": false}' where id = pg_temp.v('crm');
select pg_temp.la('00000000-0000-0000-0000-000000140001');
do $$ begin
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C2"}'));
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_2'));
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c2')), 'tắt viec không sinh';
  assert public.dem_viec_mau_thieu(pg_temp.v('c2')) = 0, 'tắt viec không thiếu';
end $$;
reset role;

rollback;
