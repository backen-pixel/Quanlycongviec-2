-- Kiểm 017: chat — 1-1, nhóm, phòng ban, chưa đọc, quyền kênh realtime, quản trị không đọc trộm. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000017a01', 'nv17a@t.local'), ('00000000-0000-0000-0000-000000017a02', 'nv17b@t.local'),
  ('00000000-0000-0000-0000-000000017a03', 'nv17c@t.local'), ('00000000-0000-0000-0000-000000017a04', 'qt17@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000017a01', 'h-017', 'H17');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000017a01', '30000000-0000-0000-0000-000000017a01', 'A17', 'A17');
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000017a01', '10000000-0000-0000-0000-000000017a01', 'Kinh doanh'),
  ('40000000-0000-0000-0000-000000017a02', '10000000-0000-0000-0000-000000017a01', 'Xưởng');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000017a01', '30000000-0000-0000-0000-000000017a01', '00000000-0000-0000-0000-000000017a01', '17-NV1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000017a02', '30000000-0000-0000-0000-000000017a01', '00000000-0000-0000-0000-000000017a02', '17-NV2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000017a03', '30000000-0000-0000-0000-000000017a01', '00000000-0000-0000-0000-000000017a03', '17-NV3', '2024-01-01'),
  ('20000000-0000-0000-0000-000000017a04', '30000000-0000-0000-0000-000000017a01', '00000000-0000-0000-0000-000000017a04', '17-QT', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000017a01', '10000000-0000-0000-0000-000000017a01', '40000000-0000-0000-0000-000000017a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000017a02', '10000000-0000-0000-0000-000000017a01', '40000000-0000-0000-0000-000000017a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000017a03', '10000000-0000-0000-0000-000000017a01', '40000000-0000-0000-0000-000000017a02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000017a04', '10000000-0000-0000-0000-000000017a01', null, 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id)
values ('30000000-0000-0000-0000-000000017a01', '20000000-0000-0000-0000-000000017a04');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;

-- NV1 nhắn NV2
select pg_temp.la('00000000-0000-0000-0000-000000017a01');
do $$ declare v_id uuid; v jsonb; begin
  v_id := public.mo_chat_truc_tiep('20000000-0000-0000-0000-000000017a02');
  insert into t values ('dm', v_id);
  assert public.mo_chat_truc_tiep('20000000-0000-0000-0000-000000017a02') = v_id, 'mở lại ra đúng hội thoại cũ';
  v := public.gui_tin_nhan(v_id, '  Chào anh, mai họp lúc 9h nhé  ');
  assert v ->> 'noi_dung' = 'Chào anh, mai họp lúc 9h nhé' and v ->> 'ten_nguoi_gui' = '17-NV1', 'gửi tin, cắt khoảng trắng';
  assert public.duoc_vao_kenh('hoi_thoai:' || v_id) and public.duoc_vao_kenh('nv:20000000-0000-0000-0000-000000017a01'), 'vào kênh của mình';
  assert not public.duoc_vao_kenh('nv:20000000-0000-0000-0000-000000017a02'), 'không nghe kênh riêng của người khác';
  assert not public.duoc_vao_kenh('xyz:abc') and not public.duoc_vao_kenh('nv:khong-phai-uuid'), 'kênh lạ bị chặn';
  assert public.duoc_vao_kenh('hst:30000000-0000-0000-0000-000000017a01'), 'kênh online của HST mình';
  -- ds của NV1: 1-1 + phòng ban Kinh doanh (tự tạo)
  assert (select count(*) from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'loai' = 'phong_ban' and x ->> 'ten' = 'Kinh doanh') = 1, 'có chat phòng ban';
  assert (select (x ->> 'chua_doc')::int from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'id' = v_id::text) = 0, 'tin của mình không tính chưa đọc';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from realtime.messages where topic = 'nv:20000000-0000-0000-0000-000000017a02' and event = 'tin_moi'), 'DB phát tin tới kênh của NV2';
end $$;

-- NV2 thấy 1 tin chưa đọc, đọc xong về 0
select pg_temp.la('00000000-0000-0000-0000-000000017a02');
do $$ declare v_id uuid := (select v from t where k = 'dm'); begin
  assert (select (x ->> 'chua_doc')::int from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'id' = v_id::text) = 1, 'NV2 có 1 tin chưa đọc';
  assert (select (x ->> 'ten') from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'id' = v_id::text) = '17-NV1', 'tên hội thoại 1-1 = tên người kia';
  assert jsonb_array_length(public.tin_nhan_hoi_thoai(v_id)) = 1, 'đọc được tin';
  perform public.danh_dau_da_doc(v_id);
  assert (select (x ->> 'chua_doc')::int from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'id' = v_id::text) = 0, 'đã đọc';
  perform public.gui_tin_nhan(v_id, 'OK em');
  -- phòng ban: NV2 cùng phòng NV1
  perform public.gui_tin_nhan((select (x ->> 'id')::uuid from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'loai' = 'phong_ban'), 'Cả phòng: chiều nay nghiệm thu');
end $$;
reset role;

-- NV3 (phòng khác): không đọc, không gửi, không nghe kênh
select pg_temp.la('00000000-0000-0000-0000-000000017a03');
do $$ declare v_id uuid := (select v from t where k = 'dm'); v_pb uuid; begin
  assert (select count(*) from public.tin_nhan) = 0, 'NV3 không thấy tin nào (cả phòng ban khác)';
  assert not public.duoc_vao_kenh('hoi_thoai:' || v_id), 'NV3 không vào kênh đang gõ';
  begin perform public.gui_tin_nhan(v_id, 'chen ngang');
    raise exception 'LỖI: NV3 gửi vào hội thoại người khác'; exception when insufficient_privilege then null; end;
  begin perform public.tin_nhan_hoi_thoai(v_id);
    raise exception 'LỖI: NV3 đọc hội thoại người khác'; exception when insufficient_privilege then null; end;
  assert (select count(*) from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'ten' = 'Kinh doanh') = 0, 'NV3 không thấy chat phòng Kinh doanh';
  -- NV3 lập nhóm với NV1
  v_pb := public.tao_nhom_chat('Dự án Vinhomes', array['20000000-0000-0000-0000-000000017a01'::uuid]);
  insert into t values ('nhom', v_pb);
  perform public.gui_tin_nhan(v_pb, 'Xưởng báo: cắt ván xong');
end $$;
reset role;

-- NV1 thấy nhóm có tin chưa đọc
select pg_temp.la('00000000-0000-0000-0000-000000017a01');
do $$ begin
  assert (select (x ->> 'chua_doc')::int from jsonb_array_elements(public.ds_hoi_thoai()) x where x ->> 'id' = (select v from t where k = 'nhom')::text) = 2, 'nhóm có 2 chưa đọc (tin hệ thống "đã tạo nhóm" + tin của NV3)';
  assert (select count(*) from public.tin_nhan) = 5, 'NV1 thấy 5 tin: 2 của 1-1, 1 phòng ban, 2 nhóm (gồm tin hệ thống)';
end $$;
reset role;

-- Quản trị công ty / HST không đọc trộm chat 1-1
select pg_temp.la('00000000-0000-0000-0000-000000017a04');
do $$ begin
  assert (select count(*) from public.tin_nhan where hoi_thoai_id = (select v from t where k = 'dm')) = 0, 'quản trị không đọc được chat 1-1';
  begin perform public.tin_nhan_hoi_thoai((select v from t where k = 'dm'));
    raise exception 'LỖI: quản trị đọc chat riêng'; exception when insufficient_privilege then null; end;
  raise notice 'TAT CA KIEM DAT';
end $$;
reset role;
rollback;
