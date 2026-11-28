-- Kiểm 369 (N1): gop_doi_tac là lối THỨ NĂM mở cờ app.cho_sua_nhat_ky của 359 — chỉ đúng 5 hàm; gộp khách chỉ đổi cột trỏ của dòng
-- nhật ký tự động cũ (doi_tac_id → khách giữ; hoi_thoai_id → hội thoại đích vì hội thoại bị gộp sẽ bị xoá, khoá ngoại cascade),
-- không đổi nội dung / thời điểm / kết quả; mỗi lần gộp ghi đúng MỘT dòng nhật ký mới. ROLLBACK.
begin;
do $$ declare v text; begin
  v := (select string_agg(p.proname, ',' order by p.proname) from pg_proc p
        where p.pronamespace = 'public'::regnamespace and p.prosrc like '%set_config(''app.cho_sua_nhat_ky'', ''1''%');
  assert v = 'an_danh_hoa,an_danh_khach,chuyen_nhat_ky_ban_ghi_cu,chuyen_nhat_ky_ca_nhan_cu',
    'đúng 4 hàm mở cờ sửa nhật ký (gop_doi_tac KHÔNG mở cờ: 359 cho phép đổi cột trỏ), đang có: ' || coalesce(v, '(không)');
end $$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000369b01', 'u369b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000369b01', 'h-369b', 'H369b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000369b01', '30000000-0000-0000-0000-000000369b01', 'A369b', 'A369b');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000369b01', '30000000-0000-0000-0000-000000369b01', '00000000-0000-0000-0000-000000369b01', '369b', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', 'quan_tri', '2024-01-01');
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, tao_boi) values
  ('50000000-0000-0000-0000-000000369b01', '30000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', 'Giữ', '0903369001', '20000000-0000-0000-0000-000000369b01'),
  ('50000000-0000-0000-0000-000000369b02', '30000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', 'Bỏ', '+84903369001', '20000000-0000-0000-0000-000000369b01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000369b01', '30000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', 'facebook', '369369', 'Trang 369',
   (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000369b01' and ma = 'crm'));
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, tin_cuoi_luc, tin_cuoi_khach) values
  ('80000000-0000-0000-0000-000000369b01', '30000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', '70000000-0000-0000-0000-000000369b01', '50000000-0000-0000-0000-000000369b01', now(), now()),
  ('80000000-0000-0000-0000-000000369b02', '30000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', '70000000-0000-0000-0000-000000369b01', '50000000-0000-0000-0000-000000369b02', now(), now());
insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet, luc)
values ('30000000-0000-0000-0000-000000369b01', '10000000-0000-0000-0000-000000369b01', '70000000-0000-0000-0000-000000369b01',
        '80000000-0000-0000-0000-000000369b02', '50000000-0000-0000-0000-000000369b02', 'chuyen_lead', 'xong', 'nội dung cũ', now() - interval '3 day');
create temp table truoc as select * from public.tu_dong_nhat_ky;
grant all on truoc to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000369b01');
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'doi_tac' and hanh_dong = 'GOP' and ban_ghi_id = '50000000-0000-0000-0000-000000369b01') = 0, 'chưa có dòng GOP';
  perform public.gop_doi_tac('50000000-0000-0000-0000-000000369b01', array['50000000-0000-0000-0000-000000369b02'::uuid]);
end $$;
reset role;
do $$ declare a public.tu_dong_nhat_ky; b public.tu_dong_nhat_ky; begin
  select * into a from truoc;
  select * into b from public.tu_dong_nhat_ky where id = a.id;
  assert found and (select count(*) from public.tu_dong_nhat_ky) = 1, 'dòng nhật ký cũ còn nguyên, không thêm / mất dòng';
  assert b.doi_tac_id = '50000000-0000-0000-0000-000000369b01', 'doi_tac_id → khách giữ';
  assert b.hoi_thoai_id = '80000000-0000-0000-0000-000000369b01', 'hoi_thoai_id → hội thoại đích (hội thoại bị gộp đã xoá)';
  assert (b.id, b.he_sinh_thai_id, b.cong_ty_id, b.ket_noi_id, b.viec, b.ket_qua, b.chi_tiet, b.luc)
       = (a.id, a.he_sinh_thai_id, a.cong_ty_id, a.ket_noi_id, a.viec, a.ket_qua, a.chi_tiet, a.luc), 'nội dung / thời điểm / kết quả không đổi';
  assert (select count(*) from public.nhat_ky where bang = 'doi_tac' and hanh_dong = 'GOP' and ban_ghi_id = '50000000-0000-0000-0000-000000369b01') = 1, 'đúng MỘT dòng nhật ký GOP mới';
  assert coalesce(current_setting('app.cho_sua_nhat_ky', true), '') = '', 'cờ đã tắt sau khi gộp';
end $$;
rollback;
