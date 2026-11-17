-- Kiểm 018: trả lời, cảm xúc, thu hồi, tệp (kho riêng tư), ghim, tìm, @nhắc, quản lý nhóm. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000018a01', 'nv18a@t.local'), ('00000000-0000-0000-0000-000000018a02', 'nv18b@t.local'),
  ('00000000-0000-0000-0000-000000018a03', 'nv18c@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000018a01', 'h-018', 'H18');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000018a01', '30000000-0000-0000-0000-000000018a01', 'A18', 'A18');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000018a01', '30000000-0000-0000-0000-000000018a01', '00000000-0000-0000-0000-000000018a01', '18-NV1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000018a02', '30000000-0000-0000-0000-000000018a01', '00000000-0000-0000-0000-000000018a02', '18-NV2', '2024-01-01'),
  ('20000000-0000-0000-0000-000000018a03', '30000000-0000-0000-0000-000000018a01', '00000000-0000-0000-0000-000000018a03', '18-NV3', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
select id, '10000000-0000-0000-0000-000000018a01', 'nhan_vien', '2024-01-01' from public.nhan_vien where he_sinh_thai_id = '30000000-0000-0000-0000-000000018a01';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;

-- NV1 mở chat với NV2, gửi tin; tệp đã tải lên kho (giả lập bằng dòng storage.objects)
select pg_temp.la('00000000-0000-0000-0000-000000018a01');
do $$ declare v_ht uuid; r jsonb; begin
  v_ht := public.mo_chat_truc_tiep('20000000-0000-0000-0000-000000018a02');
  insert into t values ('dm', v_ht);
  r := public.gui_tin_nhan(v_ht, 'Gửi anh báo giá tủ bếp');
  insert into t values ('t1', (r ->> 'id')::uuid);
end $$;
reset role;
insert into storage.objects (bucket_id, name, owner, owner_id, metadata)
select 'chat', (select v from t where k = 'dm') || '/abc/bao-gia.pdf', '00000000-0000-0000-0000-000000018a01', '00000000-0000-0000-0000-000000018a01',
       '{"size": 123456, "mimetype": "application/pdf"}';
insert into storage.objects (bucket_id, name, owner, owner_id, metadata)
select 'chat', (select v from t where k = 'dm') || '/def/cua-nguoi-khac.pdf', '00000000-0000-0000-0000-000000018a02', '00000000-0000-0000-0000-000000018a02',
       '{"size": 1, "mimetype": "application/pdf"}';

select pg_temp.la('00000000-0000-0000-0000-000000018a01');
do $$ declare v_ht uuid := (select v from t where k = 'dm'); r jsonb; begin
  r := public.gui_tin_nhan(v_ht, null, null, json_build_array(json_build_object('duong', v_ht || '/abc/bao-gia.pdf', 'ten', 'Báo giá.pdf', 'co', 1))::jsonb);
  assert (r -> 'tep' -> 0 ->> 'co')::bigint = 123456 and r -> 'tep' -> 0 ->> 'loai' = 'application/pdf', 'kích thước / loại lấy từ kho, không theo dữ liệu gửi lên';
  assert (select tin_cuoi from public.hoi_thoai where id = v_ht) = '📎 Báo giá.pdf', 'xem trước tệp';
  insert into t values ('t_tep', (r ->> 'id')::uuid);
  begin perform public.gui_tin_nhan(v_ht, null, null, json_build_array(json_build_object('duong', v_ht || '/def/cua-nguoi-khac.pdf'))::jsonb);
    raise exception 'LỖI: đính kèm tệp người khác tải lên'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.gui_tin_nhan(v_ht, null, null, '[{"duong": "khac/abc/x.pdf"}]');
    raise exception 'LỖI: đính kèm tệp ngoài thư mục cuộc trò chuyện'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.gui_tin_nhan(v_ht, '   ');
    raise exception 'LỖI: gửi tin rỗng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  assert (select count(*) from storage.objects where bucket_id = 'chat') = 2, 'thành viên đọc được tệp trong kho';
end $$;
reset role;

-- NV2: trả lời, thả cảm xúc, không thu hồi tin người khác, ghim
select pg_temp.la('00000000-0000-0000-0000-000000018a02');
do $$ declare v_ht uuid := (select v from t where k = 'dm'); r jsonb; begin
  r := public.gui_tin_nhan(v_ht, 'Em nhận rồi ạ', (select v from t where k = 't1'));
  assert r -> 'tra_loi' ->> 'noi_dung' = 'Gửi anh báo giá tủ bếp' and r -> 'tra_loi' ->> 'ten_nguoi_gui' = '18-NV1', 'trích dẫn tin được trả lời';
  insert into t values ('t2', (r ->> 'id')::uuid);
  r := public.tha_cam_xuc((select v from t where k = 't1'), '👍');
  assert jsonb_array_length(r -> 'cam_xuc') = 1 and r -> 'cam_xuc' -> 0 ->> 'cx' = '👍', 'thả 👍';
  r := public.tha_cam_xuc((select v from t where k = 't1'), '❤️');
  assert jsonb_array_length(r -> 'cam_xuc') = 1 and r -> 'cam_xuc' -> 0 ->> 'cx' = '❤️', 'đổi sang ❤️ (mỗi người một cảm xúc)';
  r := public.tha_cam_xuc((select v from t where k = 't1'), '❤️');
  assert jsonb_array_length(r -> 'cam_xuc') = 0, 'bấm lại = bỏ';
  begin perform public.tha_cam_xuc((select v from t where k = 't1'), '💩');
    raise exception 'LỖI: cảm xúc ngoài danh sách'; exception when check_violation then null; end;
  begin perform public.thu_hoi_tin((select v from t where k = 't1'));
    raise exception 'LỖI: thu hồi tin người khác'; exception when insufficient_privilege then null; end;
  perform public.ghim_tin((select v from t where k = 't_tep'), true);
  assert jsonb_array_length(public.thong_tin_hoi_thoai(v_ht) -> 'ghim') = 1, 'đã ghim';
  assert jsonb_array_length(public.tim_tin_nhan(v_ht, 'báo GIÁ')) = 2, 'tìm theo nội dung và tên tệp (không phân biệt hoa thường)';
  assert jsonb_array_length(public.tim_tin_nhan(v_ht, '%')) = 0, 'ký tự % không phải ký tự đại diện';
end $$;
reset role;

-- NV1 thu hồi tin của mình: nội dung biến mất, trích dẫn báo "đã thu hồi"
select pg_temp.la('00000000-0000-0000-0000-000000018a01');
do $$ declare v_ht uuid := (select v from t where k = 'dm'); r jsonb; begin
  r := public.thu_hoi_tin((select v from t where k = 't1'));
  assert r -> 'noi_dung' = 'null'::jsonb and r ->> 'thu_hoi_luc' is not null, 'thu hồi xoá nội dung';
  assert (select x -> 'tra_loi' ->> 'thu_hoi' from jsonb_array_elements(public.tin_nhan_hoi_thoai(v_ht)) x where x ->> 'id' = (select v from t where k = 't2')::text) = 'true',
    'trích dẫn hiện đã thu hồi';
  r := public.thu_hoi_tin((select v from t where k = 't_tep'));
  assert jsonb_array_length(r -> 'tep') = 0 and jsonb_array_length(public.thong_tin_hoi_thoai(v_ht) -> 'ghim') = 0, 'thu hồi tệp + bỏ ghim';
end $$;
reset role;

-- NV3 (ngoài cuộc trò chuyện): không đọc được tệp trong kho, không ghim / thả cảm xúc
select pg_temp.la('00000000-0000-0000-0000-000000018a03');
do $$ begin
  assert (select count(*) from storage.objects where bucket_id = 'chat') = 0, 'người ngoài không thấy tệp';
  begin perform public.tha_cam_xuc((select v from t where k = 't2'), '👍');
    raise exception 'LỖI'; exception when insufficient_privilege then null; end;
  begin perform public.thong_tin_hoi_thoai((select v from t where k = 'dm'));
    raise exception 'LỖI'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- Nhóm: NV1 lập với NV2; NV2 thêm NV3; NV2 không mời được trưởng ra; NV1 mời NV3 ra; NV1 rời → NV2 làm trưởng
select pg_temp.la('00000000-0000-0000-0000-000000018a01');
do $$ declare v_n uuid; r jsonb; begin
  v_n := public.tao_nhom_chat('Dự án A', array['20000000-0000-0000-0000-000000018a02'::uuid]);
  insert into t values ('nhom', v_n);
  r := public.gui_tin_nhan(v_n, '@18-NV2 xem giúp', null, '[]', array['20000000-0000-0000-0000-000000018a02'::uuid, '20000000-0000-0000-0000-000000018a03'::uuid]);
  assert r -> 'nhac_ten' = '["20000000-0000-0000-0000-000000018a02"]'::jsonb, '@nhắc chỉ giữ người trong nhóm';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000018a02');
do $$ declare v_n uuid := (select v from t where k = 'nhom'); begin
  perform public.them_vao_nhom(v_n, array['20000000-0000-0000-0000-000000018a03'::uuid]);
  assert jsonb_array_length(public.thong_tin_hoi_thoai(v_n) -> 'thanh_vien') = 3, 'đã thêm NV3';
  assert exists (select 1 from public.tin_nhan where hoi_thoai_id = v_n and loai = 'he_thong' and noi_dung = '18-NV2 đã thêm 18-NV3'), 'có tin hệ thống';
  begin perform public.bo_khoi_nhom(v_n, '20000000-0000-0000-0000-000000018a01');
    raise exception 'LỖI: thành viên mời trưởng nhóm ra'; exception when insufficient_privilege then null; end;
  perform public.doi_ten_nhom(v_n, 'Dự án A – Vinhomes');
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000018a01');
do $$ declare v_n uuid := (select v from t where k = 'nhom'); begin
  perform public.bo_khoi_nhom(v_n, '20000000-0000-0000-0000-000000018a03');
  perform public.bo_khoi_nhom(v_n, '20000000-0000-0000-0000-000000018a01');
  begin perform public.tin_nhan_hoi_thoai(v_n);
    raise exception 'LỖI: rời nhóm vẫn đọc được'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ declare v_n uuid := (select v from t where k = 'nhom'); begin
  assert (select vai from public.hoi_thoai_thanh_vien where hoi_thoai_id = v_n and nhan_vien_id = '20000000-0000-0000-0000-000000018a02') = 'truong', 'NV2 thành trưởng nhóm';
  assert (select ten from public.hoi_thoai where id = v_n) = 'Dự án A – Vinhomes', 'đổi tên nhóm';
  assert exists (select 1 from realtime.messages where topic = 'nv:20000000-0000-0000-0000-000000018a03' and event = 'roi_nhom'), 'báo người bị mời ra';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
