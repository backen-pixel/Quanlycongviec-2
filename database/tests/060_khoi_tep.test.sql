-- Kiểm 060: khối Tệp. Người sửa được thẻ ghi tệp (kích thước / loại lấy từ kho), không ghi được tệp của người khác hay thư mục
--   thẻ khác; người không xem được thẻ không thấy tệp, không đọc / tải lên kho; xoá trả đường và mở khoá xoá đối tượng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000060001', 'u60a@t.local'), ('00000000-0000-0000-0000-000000060002', 'u60b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000060a01', 'h-060', 'H60');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000060c01', '30000000-0000-0000-0000-000000060a01', 'ct60', 'Công ty 60');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000060c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000060a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000060001', '30000000-0000-0000-0000-000000060a01', '00000000-0000-0000-0000-000000060001', 'Quản trị 60', '2024-01-01'),
  ('20000000-0000-0000-0000-000000060002', '30000000-0000-0000-0000-000000060a01', '00000000-0000-0000-0000-000000060002', 'Nhân viên 60', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000060001', '10000000-0000-0000-0000-000000060c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000060002', '10000000-0000-0000-0000-000000060c01', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000060a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000060001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000060c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ A"}'));
  insert into t values ('b', public.tao_ban_ghi('10000000-0000-0000-0000-000000060c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ B"}'));
end $$;
reset role;

-- đối tượng trong kho (như sau khi trình duyệt tải lên)
insert into storage.objects (bucket_id, name, owner, owner_id, metadata) values
  ('ban_ghi', pg_temp.v('a') || '/x1/bao_gia.pdf', '00000000-0000-0000-0000-000000060001', '00000000-0000-0000-0000-000000060001', '{"size": 12345, "mimetype": "application/pdf"}'),
  ('ban_ghi', pg_temp.v('a') || '/x2/cua_b.png', '00000000-0000-0000-0000-000000060002', '00000000-0000-0000-0000-000000060002', '{"size": 10, "mimetype": "image/png"}'),
  ('ban_ghi', pg_temp.v('b') || '/x3/the_b.pdf', '00000000-0000-0000-0000-000000060001', '00000000-0000-0000-0000-000000060001', '{"size": 10, "mimetype": "application/pdf"}');

select pg_temp.la('00000000-0000-0000-0000-000000060001');
do $$ declare r jsonb; v_id uuid; begin
  assert public.the_cua_tep('khong-phai-uuid/a.pdf') is null, 'thư mục rác → null';
  v_id := public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x1/bao_gia.pdf', '  Báo giá lần 1.pdf ', 'gửi khách 20/11');
  insert into t values ('tep', v_id);
  r := public.ds_tep_ban_ghi(pg_temp.v('a'));
  assert jsonb_array_length(r) = 1, 'một tệp';
  assert r -> 0 ->> 'ten' = 'Báo giá lần 1.pdf' and (r -> 0 ->> 'co')::bigint = 12345 and r -> 0 ->> 'loai' = 'application/pdf', 'tên cắt khoảng trắng, cỡ / loại từ kho: ' || r::text;
  assert r -> 0 ->> 'nguoi_tao' = 'Quản trị 60' and r -> 0 ->> 'ghi_chu' = 'gửi khách 20/11', 'người tạo + ghi chú';
  begin perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x2/cua_b.png', 'x'); assert false, 'tệp người khác tải → chặn';
  exception when raise_exception then assert sqlerrm = 'Tệp không hợp lệ', sqlerrm; end;
  begin perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('b') || '/x3/the_b.pdf', 'x'); assert false, 'tệp thư mục thẻ khác → chặn';
  exception when raise_exception then assert sqlerrm = 'Tệp không hợp lệ', sqlerrm; end;
  assert (select count(*) from storage.objects where bucket_id = 'ban_ghi' and name like pg_temp.v('a') || '/%') = 2, 'A đọc được kho thẻ A';
  assert not public.tep_ban_ghi_con_dung(pg_temp.v('a') || '/x2/cua_b.png') and public.tep_ban_ghi_con_dung(pg_temp.v('a') || '/x1/bao_gia.pdf'), 'còn dùng';
end $$;
-- policy tải lên: A tải được vào thẻ A
insert into storage.objects (bucket_id, name, owner, owner_id) values ('ban_ghi', pg_temp.v('a') || '/x4/moi.txt', auth.uid(), auth.uid()::text);
reset role;

-- B (nhân viên, không tham gia thẻ) không thấy gì
select pg_temp.la('00000000-0000-0000-0000-000000060002');
do $$ begin
  begin perform public.ds_tep_ban_ghi(pg_temp.v('a')); assert false, 'B không xem được';
  exception when insufficient_privilege then null; end;
  begin perform public.them_tep_ban_ghi(pg_temp.v('a'), pg_temp.v('a') || '/x2/cua_b.png', 'x'); assert false, 'B không sửa được';
  exception when insufficient_privilege then null; end;
  begin perform public.xoa_tep_ban_ghi(pg_temp.v('tep')); assert false, 'B không xoá được';
  exception when insufficient_privilege then null; end;
  assert (select count(*) from public.ban_ghi_tep) = 0, 'B không đọc bảng';
  assert (select count(*) from storage.objects where bucket_id = 'ban_ghi' and name like pg_temp.v('a') || '/%') = 0, 'B không đọc kho';
  begin
    insert into storage.objects (bucket_id, name, owner, owner_id) values ('ban_ghi', pg_temp.v('a') || '/x5/b.txt', auth.uid(), auth.uid()::text);
    assert false, 'B không tải lên được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000060001');
do $$ begin
  assert public.xoa_tep_ban_ghi(pg_temp.v('tep')) = pg_temp.v('a') || '/x1/bao_gia.pdf', 'xoá trả đường';
  assert jsonb_array_length(public.ds_tep_ban_ghi(pg_temp.v('a'))) = 0, 'hết tệp';
  assert not public.tep_ban_ghi_con_dung(pg_temp.v('a') || '/x1/bao_gia.pdf'), 'xoá xong → được xoá đối tượng';
end $$;
reset role;

-- xoá thẻ → xoá tệp theo
do $$ begin
  insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co) values (pg_temp.v('b'), pg_temp.v('b') || '/x3/the_b.pdf', 'b', 'application/pdf', 1);
  delete from public.ban_ghi where id = pg_temp.v('b');
  assert not exists (select 1 from public.ban_ghi_tep where ban_ghi_id = pg_temp.v('b')), 'cascade';
end $$;
rollback;
