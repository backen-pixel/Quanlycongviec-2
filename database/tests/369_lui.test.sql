-- Kiểm lui 369: sao_luu_369.lui() (hàm file lui gọi) phục hồi ĐÚNG định nghĩa + quyền của 6 hàm như ngay trước 369, bản chỉ có sau 369 bị bỏ. ROLLBACK.
begin;
do $$ begin assert (select count(*) from sao_luu_369.ham) >= 10, 'có bản lưu của cả 10 hàm'; end $$;

-- trạng thái sau 369: mỗi tên đúng 1 bản (test 369_noi_pr22_nam_ham); lui xong phải trùng bản lưu
select sao_luu_369.lui();
do $$ declare r record; begin
  for r in select * from sao_luu_369.ham loop
    assert pg_get_functiondef(r.chu_ky::regprocedure) = r.dinh_nghia, 'định nghĩa phục hồi trùng bản lưu: ' || r.chu_ky;
    assert (select array_agg(x::text order by x::text) from unnest((select coalesce(proacl, acldefault('f', proowner)) from pg_proc where oid = r.chu_ky::regprocedure)) x)
         = (select array_agg(x::text order by x::text) from unnest(r.acl) x), 'ACL phục hồi trùng bản lưu: ' || r.chu_ky;
  end loop;
  assert (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace
          and p.proname in ('ds_ban_ghi', 'chuyen_lead_noi_bo', 'chuyen_buoc', 'luong_den', 'tao_the_khach', 'gop_doi_tac', 'duoc_vao_kenh', 'sua_ban_ghi', 'luu_dong_ban_ghi', 'nhac_viec_phat_sinh'))
       = (select count(*) from sao_luu_369.ham), 'không còn bản chữ ký nào ngoài bản lưu';
  -- trạng thái trước 369 của chuỗi này: ds_ban_ghi 2 bản (362 + 195), không có phần cột cuối của chuyen_buoc
  assert (select prosrc !~ 'coalesce\(t\.loai, d\.loai\)' from pg_proc where proname = 'chuyen_buoc' and pronamespace = 'public'::regnamespace), 'chuyen_buoc về bản trước 369';
end $$;
-- ACL đầy đủ: quyền cấp riêng cho một vai NGOÀI PUBLIC / anon / authenticated trên chữ ký đã bị drop sau 369 phải được phục hồi
select sao_luu_369.lui();
create role vai_thu_369;
update sao_luu_369.ham set acl = acl || makeaclitem((select oid from pg_roles where rolname = 'vai_thu_369'), (select proowner from pg_proc where oid = chu_ky::regprocedure), 'EXECUTE', false)
where ten = 'ds_ban_ghi';
select sao_luu_369.lui();
do $$ declare r record; begin
  for r in select chu_ky from sao_luu_369.ham where ten = 'ds_ban_ghi' loop
    assert has_function_privilege('vai_thu_369', r.chu_ky::regprocedure, 'execute'), 'vai ngoài ba vai mất quyền sau lui: ' || r.chu_ky;
  end loop;
end $$;
rollback;
