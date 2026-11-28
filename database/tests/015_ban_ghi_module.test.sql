-- Kiểm 015: bản ghi chung — phạm vi (phụ trách / tham gia / công ty), tạo, sửa, chuyển giai đoạn (chốt, huỷ), tiền, dòng thời gian. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000015a01', 'qt15@t.local'), ('00000000-0000-0000-0000-000000015a02', 'nv15a@t.local'),
  ('00000000-0000-0000-0000-000000015a03', 'nv15b@t.local'), ('00000000-0000-0000-0000-000000015a04', 'ns15@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000015a01', 'h-015', 'H15');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000015a01', '30000000-0000-0000-0000-000000015a01', 'A15', 'A15');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000015a01', '30000000-0000-0000-0000-000000015a01', '00000000-0000-0000-0000-000000015a01', '15-QT', '2024-01-01'),
  ('20000000-0000-0000-0000-000000015a02', '30000000-0000-0000-0000-000000015a01', '00000000-0000-0000-0000-000000015a02', '15-NV1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000015a03', '30000000-0000-0000-0000-000000015a01', '00000000-0000-0000-0000-000000015a03', '15-NV2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000015a04', '30000000-0000-0000-0000-000000015a01', '00000000-0000-0000-0000-000000015a04', '15-NS', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000015a01', '10000000-0000-0000-0000-000000015a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000015a02', '10000000-0000-0000-0000-000000015a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000015a03', '10000000-0000-0000-0000-000000015a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000015a04', '10000000-0000-0000-0000-000000015a01', 'nhan_su', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
-- 056 chia CRM mẫu thành 3 pipeline (9 giai đoạn). Test này dùng bộ 5 giai đoạn cũ làm dữ liệu thử: bỏ 4 giai đoạn mới, đánh số lại, gỡ cờ.
delete from public.module_buoc b using public.module m
where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000015a01' and m.ma = 'crm'
  and b.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = case b.ten when 'Thiết kế – báo giá' then 3 when 'Chốt hợp đồng' then 4 else 5 end, chuyen_sang = null
from public.module m where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000015a01' and m.ma = 'crm'
  and b.ten in ('Thiết kế – báo giá', 'Chốt hợp đồng', 'Thua / huỷ');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000015a01' and ma = 'crm';

do $$ begin
  -- 7 quyền chung của module; quyền riêng của module (vd crm.ban_giao — 275) không tính
  assert (select count(*) from public.quyen where module = 'crm' and split_part(ma, '.', 2) in ('xem', 'xem_nhay_cam', 'tao', 'sua', 'chuyen_buoc', 'chot', 'huy')) = 7, '7 quyền cho CRM';
  assert (select count(*) from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000015a01' and vai_tro = 'nhan_su'
          and quyen like 'crm.%') = 0, 'nhân sự mặc định không có quyền CRM';
  assert (select pham_vi from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000015a01' and vai_tro = 'nhan_vien'
          and quyen = 'crm.xem') = 'tham_gia', 'nhân viên xem bản ghi mình tham gia';
end $$;

-- ── NV1 tạo cơ hội của mình, có giá trị ──
select pg_temp.la('00000000-0000-0000-0000-000000015a02');
do $$ declare v_id uuid; b record; begin
  v_id := public.tao_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm'),
            '{"tieu_de": "Tủ bếp nhà anh A", "gia_tri": 85000000, "han_chot": "2026-12-01"}');
  insert into t values ('bg1', v_id);
  select * into b from public.ban_ghi where id = v_id;
  assert b.so = 1 and b.phu_trach_id = '20000000-0000-0000-0000-000000015a02', 'số 1, mình phụ trách';
  assert (select loai from public.module_buoc where id = b.buoc_id) = 'bat_dau', 'vào giai đoạn bắt đầu';
  assert ((public.chi_tiet_ban_ghi(v_id)) ->> 'gia_tri')::numeric = 85000000, 'thấy giá trị của mình';
  -- không tạo cho người khác phụ trách (phạm vi cá nhân)
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm'),
          '{"tieu_de": "Giao cho NV2", "phu_trach_id": "20000000-0000-0000-0000-000000015a03"}');
    raise exception 'LỖI: tạo hộ người khác'; exception when insufficient_privilege then null; end;
  -- chốt deal của mình: được; huỷ không lý do: không
  begin perform public.chuyen_buoc(v_id, (select id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'huy'));
    raise exception 'LỖI: huỷ không lý do'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.chuyen_buoc(v_id, (select id from public.module_buoc where module_id = (select v from t where k = 'crm') and thu_tu = 2), null);
  perform public.binh_luan_ban_ghi(v_id, 'Đã gọi khách, hẹn khảo sát thứ Năm');
  perform public.dat_nguoi_ban_ghi(v_id, array['20000000-0000-0000-0000-000000015a03'::uuid]);
end $$;
reset role;

-- ── NV2: thấy vì được thêm vào "tham gia", nhưng không thấy tiền (xem_nhay_cam chỉ cá nhân), không chốt được ──
select pg_temp.la('00000000-0000-0000-0000-000000015a03');
do $$ declare d jsonb; begin
  assert (select count(*) from public.ban_ghi) = 1, 'NV2 thấy bản ghi mình tham gia';
  d := public.chi_tiet_ban_ghi((select v from t where k = 'bg1'));
  assert d -> 'gia_tri' = 'null'::jsonb and not (d -> 'quyen' ->> 'xem_tien')::boolean, 'không thấy giá trị tiền';
  assert (d -> 'quyen' ->> 'sua')::boolean and not (d -> 'quyen' ->> 'chot')::boolean, 'sửa được, không chốt được';
  assert (select count(*) from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'loai' = 'buoc') = 1, 'dòng thời gian có đổi giai đoạn';
  assert (select count(*) from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'loai' = 'binh_luan') = 1, 'có bình luận';
  assert (select jsonb_array_length(public.ds_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm')))) = 1, 'danh sách 1';
  assert (public.ds_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm')) -> 0 -> 'gia_tri') = 'null'::jsonb, 'danh sách không lộ tiền';
  begin perform public.chuyen_buoc((select v from t where k = 'bg1'), (select id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'thang'));
    raise exception 'LỖI: NV2 chốt deal người khác'; exception when insufficient_privilege then null; end;
  begin perform public.sua_ban_ghi((select v from t where k = 'bg1'), '{"gia_tri": 1}');
    raise exception 'LỖI: NV2 sửa tiền'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.ban_ghi_nhay_cam;
    raise exception 'LỖI: đọc thẳng bảng tiền'; exception when insufficient_privilege then null; end;
  begin update public.ban_ghi set buoc_id = buoc_id;
    raise exception 'LỖI: sửa thẳng bảng'; exception when insufficient_privilege then null; end;
  -- NV2 sửa tiêu đề được; đổi phụ trách sang mình (ngoài phạm vi tham_gia của vị trí mới? mình phụ trách = luôn trong phạm vi) → được
  perform public.sua_ban_ghi((select v from t where k = 'bg1'), '{"tieu_de": "Tủ bếp nhà anh A (sửa)"}');
end $$;
reset role;

-- ── Nhân sự: không có quyền CRM ──
select pg_temp.la('00000000-0000-0000-0000-000000015a04');
do $$ begin
  assert (select count(*) from public.ban_ghi) = 0, 'nhân sự không thấy CRM';
  begin perform public.ds_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm'));
    raise exception 'LỖI'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Quản trị: thấy tất cả, tạo hộ, chốt ──
select pg_temp.la('00000000-0000-0000-0000-000000015a01');
do $$ declare v_id uuid; begin
  v_id := public.tao_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm'),
            '{"tieu_de": "Khách B", "phu_trach_id": "20000000-0000-0000-0000-000000015a03"}');
  assert (select so from public.ban_ghi where id = v_id) = 2, 'số tăng dần';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = v_id and nhan_vien_id = '20000000-0000-0000-0000-000000015a01' and vai = 'theo_doi'),
    'người tạo được theo dõi';
  perform public.chuyen_buoc((select v from t where k = 'bg1'), (select id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'thang'));
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = (select v from t where k = 'bg1')), 'chốt ghi thời điểm kết thúc';
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000015a01', (select v from t where k = 'crm'),
          json_build_object('tieu_de', 'x', 'buoc_id', (select id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'thang'))::jsonb);
    raise exception 'LỖI: tạo thẳng vào giai đoạn thắng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;

-- NV1 hết thấy bản ghi số 2 (NV2 phụ trách, NV1 không tham gia)
select pg_temp.la('00000000-0000-0000-0000-000000015a02');
do $$ begin
  assert (select count(*) from public.ban_ghi) = 1, 'NV1 chỉ thấy bản ghi của mình';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000015a01');
do $$ begin
  assert (select count(*) from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-000000015a02')) > 0
     and (select count(*) from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-000000015a02') where quyen like 'crm.%') = 0,
    'quyền module không áp lên nhân viên';
end $$;
reset role;

do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_nhay_cam' and hanh_dong = 'XEM'), 'xem tiền có nhật ký';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
