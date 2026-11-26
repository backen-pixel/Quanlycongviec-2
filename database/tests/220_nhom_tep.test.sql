-- Kiểm 220: nhóm tệp. Tải lên không gửi nhóm → tự xếp (ảnh / bản vẽ / khác), gửi nhóm → giữ, nhóm lạ → chặn; ds trả nhom;
--   sua_tep_ban_ghi đổi nhom / ghi_chu từng phần. QUYỀN: người không xem được thẻ không sửa được tệp (kể cả id tệp không có thật báo
--   giống nhau), không thấy danh sách; anon không gọi được hàm. Gọi kiểu cũ 4 tham số vẫn chạy, không còn bản 4 tham số. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000220001', 'u220a@t.local'), ('00000000-0000-0000-0000-000000220002', 'u220b@t.local'),
  ('00000000-0000-0000-0000-000000220003', 'u220c@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000220a01', 'h-220', 'H220');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000220c01', '30000000-0000-0000-0000-000000220a01', 'ct220', 'Công ty 220');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000220c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000220a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000220001', '30000000-0000-0000-0000-000000220a01', '00000000-0000-0000-0000-000000220001', 'Quản trị 220', '2024-01-01'),
  ('20000000-0000-0000-0000-000000220002', '30000000-0000-0000-0000-000000220a01', '00000000-0000-0000-0000-000000220002', 'Nhân viên 220', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000220001', '10000000-0000-0000-0000-000000220c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000220002', '10000000-0000-0000-0000-000000220c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000220a01' and ma = 'crm';

-- 240 thêm tham số việc (p_viec) → kiểm chữ ký đang có
do $$ declare f oid := coalesce(to_regprocedure('public.them_tep_ban_ghi(uuid, text, text, text, text, uuid)'), to_regprocedure('public.them_tep_ban_ghi(uuid, text, text, text, text)')); begin
  assert to_regprocedure('public.them_tep_ban_ghi(uuid, text, text, text)') is null, 'bản 4 tham số đã bỏ';
  assert not has_function_privilege('anon', f, 'execute')
     and not has_function_privilege('anon', 'public.sua_tep_ban_ghi(uuid, jsonb)', 'execute'), 'anon không gọi được';
  assert has_function_privilege('authenticated', f, 'execute')
     and has_function_privilege('authenticated', 'public.sua_tep_ban_ghi(uuid, jsonb)', 'execute'), 'authenticated gọi được';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000220001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000220c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 220"}'));
end $$;
reset role;

-- tệp có trước 220 (ghi thẳng, nhom mặc định) + đối tượng trong kho như sau khi trình duyệt tải lên
insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co) values (pg_temp.v('a'), pg_temp.v('a') || '/x0/cu.pdf', 'cu.pdf', 'application/pdf', 1);
insert into storage.objects (bucket_id, name, owner, owner_id, metadata)
select 'ban_ghi', pg_temp.v('a') || d, '00000000-0000-0000-0000-000000220001', '00000000-0000-0000-0000-000000220001', jsonb_build_object('size', 10, 'mimetype', m)
from (values ('/x1/hien_trang.jpg', 'image/jpeg'), ('/x2/Mat_bang.DWG', 'image/vnd.dwg'), ('/x3/bao_gia.pdf', 'application/pdf'),
             ('/x4/hd.pdf', 'application/pdf'), ('/x5/la.pdf', 'application/pdf')) x(d, m);

select pg_temp.la('00000000-0000-0000-0000-000000220001');
do $$ declare r jsonb; v_id uuid; begin
  assert (select nhom from public.ban_ghi_tep where ten = 'cu.pdf') = 'khac', 'mặc định khac';
  -- không gửi nhóm (kể cả gọi kiểu cũ theo tên 4 tham số) → tự xếp
  perform public.them_tep_ban_ghi(p_ban_ghi => pg_temp.v('a'), p_duong => pg_temp.v('a') || '/x1/hien_trang.jpg', p_ten => 'Hiện trạng.jpg', p_ghi_chu => null);
  perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x2/Mat_bang.DWG', 'Mặt bằng.DWG');
  perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x3/bao_gia.pdf', 'Báo giá.pdf', 'lần 1');
  v_id := public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x4/hd.pdf', 'HĐ.pdf', null, 'hop_dong');
  insert into t values ('tep', v_id);
  begin perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x5/la.pdf', 'x', null, 'nhom_la'); assert false, 'nhóm lạ → chặn';
  exception when raise_exception then assert sqlerrm = 'Nhóm tệp không hợp lệ', sqlerrm; end;
  r := public.ds_tep_ban_ghi(pg_temp.v('a'));
  assert (select jsonb_object_agg(x ->> 'ten', x ->> 'nhom') from jsonb_array_elements(r) x)
       = '{"cu.pdf": "khac", "Hiện trạng.jpg": "hinh_anh", "Mặt bằng.DWG": "ban_ve", "Báo giá.pdf": "khac", "HĐ.pdf": "hop_dong"}'::jsonb, 'nhóm: ' || r::text;

  -- sửa từng phần: chỉ nhóm → ghi chú giữ; chỉ ghi chú → nhóm giữ; ghi chú rỗng → null
  perform public.sua_tep_ban_ghi(v_id, '{"ghi_chu": "  bản ký  "}');
  perform public.sua_tep_ban_ghi(v_id, '{"nhom": "so_do"}');
  assert (select nhom = 'so_do' and ghi_chu = 'bản ký' from public.ban_ghi_tep where id = v_id), 'sửa từng phần';
  perform public.sua_tep_ban_ghi(v_id, '{"ghi_chu": " "}');
  assert (select nhom = 'so_do' and ghi_chu is null from public.ban_ghi_tep where id = v_id), 'ghi chú rỗng → null';
  begin perform public.sua_tep_ban_ghi(v_id, '{"nhom": "x"}'); assert false, 'sửa nhóm lạ → chặn';
  exception when raise_exception then assert sqlerrm = 'Nhóm tệp không hợp lệ', sqlerrm; end;
  begin perform public.sua_tep_ban_ghi(v_id, '{"nhom": null}'); assert false, 'nhóm null → chặn';
  exception when raise_exception then assert sqlerrm = 'Nhóm tệp không hợp lệ', sqlerrm; end;
  -- khoá ngoài danh sách (đổi tên, đổi thẻ) bị bỏ qua
  perform public.sua_tep_ban_ghi(v_id, jsonb_build_object('ten', 'x', 'ban_ghi_id', gen_random_uuid(), 'duong', 'x'));
  assert (select ten = 'HĐ.pdf' and ban_ghi_id = pg_temp.v('a') and duong like '%/x4/hd.pdf' from public.ban_ghi_tep where id = v_id), 'chỉ sửa nhom + ghi_chu';
end $$;
reset role;

-- B (nhân viên, không tham gia thẻ): không sửa, không thấy; id tệp không có thật báo y như không có quyền
select pg_temp.la('00000000-0000-0000-0000-000000220002');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('a'), 'xem'), 'tiền đề: B không xem được thẻ';
  begin perform public.sua_tep_ban_ghi(pg_temp.v('tep'), '{"nhom": "khac"}'); assert false, 'B không sửa được tệp';
  exception when insufficient_privilege then assert sqlerrm = 'Không có quyền sửa tệp này', sqlerrm; end;
  begin perform public.sua_tep_ban_ghi(gen_random_uuid(), '{"nhom": "khac"}'); assert false, 'tệp không có thật';
  exception when insufficient_privilege then assert sqlerrm = 'Không có quyền sửa tệp này', sqlerrm; end;
  begin perform public.ds_tep_ban_ghi(pg_temp.v('a')); assert false, 'B không xem được danh sách';
  exception when insufficient_privilege then null; end;
  begin perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x5/la.pdf', 'x', null, 'khac'); assert false, 'B không thêm được';
  exception when insufficient_privilege then null; end;
  assert (select count(*) from public.ban_ghi_tep) = 0, 'B không đọc bảng (kể cả cột nhom)';
  begin update public.ban_ghi_tep set nhom = 'khac'; assert false, 'không ai sửa thẳng bảng';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- C: có tài khoản nhưng không là nhân viên của hệ sinh thái nào — gọi thẳng RPC cũng không được
select pg_temp.la('00000000-0000-0000-0000-000000220003');
do $$ begin
  begin perform public.sua_tep_ban_ghi(pg_temp.v('tep'), '{"nhom": "khac"}'); assert false, 'C không sửa được tệp';
  exception when insufficient_privilege then null; end;
  begin perform public.ds_tep_ban_ghi(pg_temp.v('a')); assert false, 'C không xem được danh sách';
  exception when insufficient_privilege then null; end;
  assert (select count(*) from public.ban_ghi_tep) = 0, 'C không đọc bảng';
end $$;
reset role;

do $$ begin
  assert (select nhom from public.ban_ghi_tep where id = pg_temp.v('tep')) = 'so_do', 'B, C không đổi được gì';
  begin insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, nhom) values (pg_temp.v('a'), 'x', 'x', 'x', 1, 'la'); assert false, 'check chặn nhóm lạ';
  exception when check_violation then null; end;
end $$;

rollback;
