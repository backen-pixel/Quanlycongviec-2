-- Kiểm 357 (PHEP-1): duyệt đơn nghỉ kiểm LẠI trùng ngày với đơn đã duyệt và quỹ phép năm (chỉ tính đơn đã duyệt);
-- gui_don_nghi giữ khoá theo người; đơn hợp lệ vẫn duyệt được; từ chối không bị kiểm. Cuộc đua hai lần gửi song song
-- được dựng bằng cách chèn thẳng hai đơn (như kết quả của đua) rồi duyệt tuần tự. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 NS nhân sự (duyệt) · 02 NV nhân viên vào 2024 (quỹ phép 2026 = 12)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000057a' || lpad(n::text, 2, '0'))::uuid, 'u57a' || n || '@t.local' from generate_series(1, 2) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000057a01', 'h-357a', 'H57a');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000057a01', '30000000-0000-0000-0000-000000057a01', 'A57a', 'A57a', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000057a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000057a01',
       ('00000000-0000-0000-0000-000000057a' || lpad(n::text, 2, '0'))::uuid, '57a-' || n, '2024-01-01' from generate_series(1, 2) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000057a01', '10000000-0000-0000-0000-000000057a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000057a02', '10000000-0000-0000-0000-000000057a01', 'nhan_vien', '2024-01-01');

-- Hai đơn TRÙNG ngày (kết quả của hai lần gửi song song) + hai đơn phép năm 7 + 7 ngày (quỹ 12)
insert into public.don_nghi (id, nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay) values
  ('40000000-0000-0000-0000-000000057a01', '20000000-0000-0000-0000-000000057a02', '10000000-0000-0000-0000-000000057a01', 'khong_luong', '2026-02-02', '2026-02-03', 2),
  ('40000000-0000-0000-0000-000000057a02', '20000000-0000-0000-0000-000000057a02', '10000000-0000-0000-0000-000000057a01', 'khong_luong', '2026-02-03', '2026-02-04', 2),
  ('40000000-0000-0000-0000-000000057a03', '20000000-0000-0000-0000-000000057a02', '10000000-0000-0000-0000-000000057a01', 'phep_nam', '2026-03-02', '2026-03-10', 7),
  ('40000000-0000-0000-0000-000000057a04', '20000000-0000-0000-0000-000000057a02', '10000000-0000-0000-0000-000000057a01', 'phep_nam', '2026-04-01', '2026-04-09', 7);

select pg_temp.la('00000000-0000-0000-0000-000000057a01');
do $$ begin
  -- trùng ngày: đơn 01 duyệt được, đơn 02 bị chặn khi duyệt (vẫn chờ), từ chối đơn 02 vẫn được
  perform public.duyet_don_nghi('40000000-0000-0000-0000-000000057a01', true, 'OK');
  begin perform public.duyet_don_nghi('40000000-0000-0000-0000-000000057a02', true, 'OK');
    raise exception 'LỖI: duyệt đơn trùng ngày với đơn đã duyệt'; exception when raise_exception then
      if sqlerrm like 'LỖI%' or sqlerrm not like 'Trùng ngày%' then raise; end if; end;
  -- phép năm: đơn 03 (7) duyệt được; đơn 04 (7) vượt quỹ 12 → chặn
  perform public.duyet_don_nghi('40000000-0000-0000-0000-000000057a03', true, 'OK');
  begin perform public.duyet_don_nghi('40000000-0000-0000-0000-000000057a04', true, 'OK');
    raise exception 'LỖI: duyệt đơn vượt quỹ phép'; exception when raise_exception then
      if sqlerrm like 'LỖI%' or sqlerrm not like 'Không đủ phép năm%' then raise; end if; end;
  perform public.duyet_don_nghi('40000000-0000-0000-0000-000000057a02', false, 'Trùng');
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.don_nghi where id = '40000000-0000-0000-0000-000000057a01') = 'da_duyet', 'đơn 01 đã duyệt';
  assert (select trang_thai from public.don_nghi where id = '40000000-0000-0000-0000-000000057a02') = 'tu_choi', 'đơn 02 từ chối được dù trùng';
  assert (select trang_thai from public.don_nghi where id = '40000000-0000-0000-0000-000000057a04') = 'cho_duyet', 'đơn 04 vẫn chờ sau khi bị chặn';
  update public.don_nghi set so_ngay = 5 where id = '40000000-0000-0000-0000-000000057a04';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057a01');
select public.duyet_don_nghi('40000000-0000-0000-0000-000000057a04', true, 'OK');   -- 7 + 5 = 12 vừa đủ
reset role;
do $$ begin
  assert (select trang_thai from public.don_nghi where id = '40000000-0000-0000-0000-000000057a04') = 'da_duyet', 'đơn 04 (5 ngày) duyệt được: vừa quỹ';
end $$;

-- gui_don_nghi giữ khoá theo người (giữ tới hết giao dịch)
select pg_temp.la('00000000-0000-0000-0000-000000057a02');
select public.gui_don_nghi('10000000-0000-0000-0000-000000057a01', 'khong_luong', '2026-06-01', '2026-06-01');
reset role;
do $$ begin
  -- đúng khoá 'don_nghi:<nhan_vien_id của người gửi>' (pg_advisory_xact_lock(bigint): classid = 32 bit cao, objid = 32 bit thấp)
  assert exists (select 1 from pg_locks where locktype = 'advisory' and pid = pg_backend_pid() and granted
                 and ((classid::bigint << 32) | objid::bigint) = hashtext('don_nghi:' || '20000000-0000-0000-0000-000000057a02')::bigint),
    'gui_don_nghi phải giữ khoá advisory đúng don_nghi:<nhan_vien_id> của người gửi';
end $$;

rollback;
