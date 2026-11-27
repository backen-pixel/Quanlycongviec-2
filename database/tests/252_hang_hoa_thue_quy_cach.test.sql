-- Kiểm 252: luu_hang_hoa lưu thuế + quy cách; thiếu khoá thì giữ; thuế > 100 bị chặn. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000252001', 'u252@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000252a01', 'h-252', 'H252');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000252c01', '30000000-0000-0000-0000-000000252a01', 'ct252', 'Công ty 252');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000252001', '30000000-0000-0000-0000-000000252a01', '00000000-0000-0000-0000-000000252001', 'NV 252', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values ('20000000-0000-0000-0000-000000252001', '10000000-0000-0000-0000-000000252c01', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000252a01', '20000000-0000-0000-0000-000000252001');

select pg_temp.la('00000000-0000-0000-0000-000000252001');
do $$ declare v_loi text; begin
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000252a01', null, '[{"ma": "TB-01", "ten": "Tủ bếp dưới", "gia_ban": 5800000, "thue": 8, "quy_cach": "Ngang 1000 × Cao 810 × Sâu 560"}]');
  assert (select thue = 8 and quy_cach = 'Ngang 1000 × Cao 810 × Sâu 560' from public.hang_hoa where ma = 'TB-01' and he_sinh_thai_id = '30000000-0000-0000-0000-000000252a01'), 'lưu thuế + quy cách';
  -- màn cũ / CSV cũ không có khoá: giữ nguyên
  perform public.luu_hang_hoa('30000000-0000-0000-0000-000000252a01', null, '[{"ma": "TB-01", "ten": "Tủ bếp dưới (đổi tên)", "gia_ban": 6000000}]');
  assert (select thue = 8 and quy_cach is not null and gia_ban = 6000000 from public.hang_hoa where ma = 'TB-01' and he_sinh_thai_id = '30000000-0000-0000-0000-000000252a01'), 'thiếu khoá thì giữ';
  begin perform public.luu_hang_hoa('30000000-0000-0000-0000-000000252a01', null, '[{"ma": "TB-02", "ten": "X", "thue": 120}]'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi like 'Dòng 1%', 'chặn thuế > 100: ' || coalesce(v_loi, 'không lỗi');
end $$;
reset role;
rollback;
