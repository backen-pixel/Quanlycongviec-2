-- Kiểm 594 (T-454 K4): ma trận quyền có phiên bản + lý do; phiên bản chỉ ghi thêm; chỉ quản trị HST đổi / đọc. ROLLBACK.
begin;

-- 595 K7b: 4 cửa đổi ma trận quyền đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký 594 cho test này:
-- mỗi lần gọi một request_id mới, version = phiên bản ma trận hiện tại của HST (đọc bỏ qua RLS). Luật 594 được kiểm y như trước.
create function pg_temp.k7_vm(p_hst uuid) returns int language sql security definer as $k7$
  select coalesce(max(so_phien_ban), 0) from public.ma_tran_phien_ban where he_sinh_thai_id = p_hst $k7$;
create function pg_temp.luu_vai_tro(p_hst uuid, p_ma text, p_ten text, p_mo_ta text default null, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.luu_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_ten, p_mo_ta, p_ly_do); end $k7$;
create function pg_temp.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.dat_quyen_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_quyen, p_ly_do); end $k7$;
create function pg_temp.xoa_vai_tro(p_hst uuid, p_ma text, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.xoa_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_ly_do); end $k7$;
create function pg_temp.dat_quyen_rieng(p_nv uuid, p_cong_ty uuid, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.dat_quyen_rieng(gen_random_uuid(), p_nv, p_cong_ty,
  pg_temp.k7_vm((select he_sinh_thai_id from public.cong_ty where id = p_cong_ty)), p_quyen, p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- chạy câu lệnh, trả sqlstate nếu lỗi (null = không lỗi)
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null;
exception when others then return sqlstate; end $$;

-- 01 quản trị HST · 02 nhân sự (không phải quản trị HST) · 03 nhân viên công ty
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000660' || x)::uuid, 'u66' || x || '@t.local'
from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000066a01', 'h-366', 'H66');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000066a01', '30000000-0000-0000-0000-000000066a01', 'A66', 'A66');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000660' || x)::uuid, '30000000-0000-0000-0000-000000066a01', ('00000000-0000-0000-0000-0000000660' || x)::uuid, '66-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000066a01', '20000000-0000-0000-0000-000000066001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000066001', '10000000-0000-0000-0000-000000066a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000066002', '10000000-0000-0000-0000-000000066a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000066003', '10000000-0000-0000-0000-000000066a01', 'nhan_vien', '2024-01-01');

-- 1. HST mới → phiên bản 1, ảnh chụp có vai trò mẫu
do $$ begin
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 1, 'HST mới: có đúng 1 phiên bản';
  assert (select so_phien_ban from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 1, 'phiên bản đầu = 1';
  assert (select jsonb_array_length(anh_chup -> 'vai_tro') from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') >= 3, 'ảnh chụp có vai trò mẫu';
end $$;

-- 2. Quản trị HST đổi ma trận → phiên bản mới, cũ còn, ảnh chụp đúng
select pg_temp.la('00000000-0000-0000-0000-000000066001');
select pg_temp.luu_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', 'Kế toán', 'Xem lương', 'Thêm vai trò kế toán cho phòng tài chính');
select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', '{"nhan_vien.xem_rieng_tu": "cong_ty"}'::jsonb, 'Kế toán được xem thông tin riêng tư');
reset role;
do $$ declare v1 jsonb; v3 jsonb; begin
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 3, 'sau 2 lần đổi: 3 phiên bản';
  assert (select array_agg(so_phien_ban order by so_phien_ban) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = array[1, 2, 3], 'số phiên bản liên tục';
  select anh_chup into v1 from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 1;
  select anh_chup into v3 from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 3;
  assert not exists (select 1 from jsonb_array_elements(v1 -> 'vai_tro') e where e ->> 'ma' = 'ke_toan'), 'phiên bản 1 còn nguyên: chưa có ke_toan';
  assert exists (select 1 from jsonb_array_elements(v3 -> 'vai_tro_quyen') e
                 where e ->> 'vai_tro' = 'ke_toan' and e ->> 'quyen' = 'nhan_vien.xem_rieng_tu' and e ->> 'pham_vi' = 'cong_ty'), 'phiên bản 3: ảnh chụp SAU khi đổi có quyền mới';
  assert (select ly_do from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 3) = 'Kế toán được xem thông tin riêng tư', 'lý do được lưu';
  assert (select nguoi from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 3) = '20000000-0000-0000-0000-000000066001', 'người đổi được lưu';
end $$;

-- 3. Thiếu / ngắn lý do → lỗi 22023 và KHÔNG đổi gì
select pg_temp.la('00000000-0000-0000-0000-000000066001');
do $$ begin
  assert pg_temp.loi($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', '{"nhan_vien.xem": "cong_ty"}'::jsonb)$q$) = '22023', 'thiếu lý do → 22023';
  assert pg_temp.loi($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', '{"nhan_vien.xem": "cong_ty"}'::jsonb, 'abc')$q$) = '22023', 'lý do < 5 ký tự → 22023';
  assert pg_temp.loi($q$select pg_temp.luu_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', 'Kế toán trưởng')$q$) = '22023', 'đổi tên vai trò thiếu lý do → 22023';
  assert pg_temp.loi($q$select pg_temp.xoa_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan')$q$) = '22023', 'xoá vai trò thiếu lý do → 22023';
  assert pg_temp.loi($q$select pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000066003', '10000000-0000-0000-0000-000000066a01', '{"crm.xem": null}'::jsonb)$q$) = '22023', 'quyền riêng thiếu lý do → 22023';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 3, 'lỗi lý do: không thêm phiên bản';
  assert not exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and vai_tro = 'ke_toan' and quyen = 'nhan_vien.xem'), 'lỗi lý do: ma trận không đổi';
  assert (select ten from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and ma = 'ke_toan') = 'Kế toán', 'lỗi lý do: tên không đổi';
  assert not exists (select 1 from public.quyen_rieng where nhan_vien_id = '20000000-0000-0000-0000-000000066003'), 'lỗi lý do: quyền riêng không đổi';
end $$;

-- 4. Gọi lại đúng nội dung hiện có (không đổi thật) → không bắt lý do, không thêm phiên bản
select pg_temp.la('00000000-0000-0000-0000-000000066001');
select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', '{"nhan_vien.xem_rieng_tu": "cong_ty"}'::jsonb);
reset role;
do $$ begin
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 3, 'không đổi thật: không thêm phiên bản';
end $$;

-- 5. Quyền riêng + xoá vai trò đều ghi phiên bản
select pg_temp.la('00000000-0000-0000-0000-000000066001');
select pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000066003', '10000000-0000-0000-0000-000000066a01', '{"crm.xem": null}'::jsonb, 'Bớt quyền CRM cho nhân viên 03');
select pg_temp.xoa_vai_tro('30000000-0000-0000-0000-000000066a01', 'ke_toan', 'Bỏ vai trò kế toán không dùng');
reset role;
do $$ begin
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 5, 'quyền riêng + xoá vai trò: 5 phiên bản';
  assert exists (select 1 from jsonb_array_elements((select anh_chup from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 4) -> 'quyen_rieng') e
                 where e ->> 'quyen' = 'crm.xem' and e ->> 'nhan_vien_id' = '20000000-0000-0000-0000-000000066003'), 'phiên bản 4: có quyền riêng';
  assert not exists (select 1 from jsonb_array_elements((select anh_chup from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 5) -> 'vai_tro') e
                     where e ->> 'ma' = 'ke_toan'), 'phiên bản 5: hết ke_toan';
  assert exists (select 1 from jsonb_array_elements((select anh_chup from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 3) -> 'vai_tro') e
                 where e ->> 'ma' = 'ke_toan'), 'phiên bản 3 vẫn còn ke_toan (dòng cũ không mất)';
end $$;

-- 6. Đọc lịch sử: quản trị HST đọc được; người khác 42501
select pg_temp.la('00000000-0000-0000-0000-000000066001');
do $$ declare r record; begin
  select * into r from public.lich_su_ma_tran('30000000-0000-0000-0000-000000066a01', 1, 2);
  assert r.so_phien_ban = 5 and r.tong = 5, 'lich_su: mới nhất trước, tổng 5';
  assert (select count(*) from public.lich_su_ma_tran('30000000-0000-0000-0000-000000066a01', 1, 2)) = 2, 'lich_su: phân trang 2 dòng';
  assert (select so_phien_ban from public.lich_su_ma_tran('30000000-0000-0000-0000-000000066a01', 3, 2)) = 1, 'lich_su: trang 3 = phiên bản 1';
  assert (public.xem_ma_tran_phien_ban((select id from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and so_phien_ban = 2))).so_phien_ban = 2, 'xem một phiên bản';
  assert (select count(*) from public.ma_tran_phien_ban) >= 5, 'quản trị HST đọc bảng được';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000066002');
do $$ begin
  assert pg_temp.loi($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'nhan_vien', '{}'::jsonb, 'Thử đổi trái phép')$q$) = '42501', 'không phải quản trị HST đổi ma trận → 42501';
  assert pg_temp.loi($q$select pg_temp.luu_vai_tro('30000000-0000-0000-0000-000000066a01', 'x_x', 'X', null, 'Thử đổi trái phép')$q$) = '42501', 'luu_vai_tro → 42501';
  assert pg_temp.loi($q$select pg_temp.xoa_vai_tro('30000000-0000-0000-0000-000000066a01', 'nhan_vien', 'Thử đổi trái phép')$q$) = '42501', 'xoa_vai_tro → 42501';
  assert pg_temp.loi($q$select pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000066003', '10000000-0000-0000-0000-000000066a01', '{}'::jsonb, 'Thử đổi trái phép')$q$) = '42501', 'dat_quyen_rieng → 42501';
  assert pg_temp.loi($q$select * from public.lich_su_ma_tran('30000000-0000-0000-0000-000000066a01')$q$) = '42501', 'lich_su_ma_tran → 42501';
  assert pg_temp.loi(format($q$select public.xem_ma_tran_phien_ban(%L)$q$, (select id from public.ma_tran_phien_ban limit 1))) is not null, 'xem_ma_tran_phien_ban → lỗi';
  assert (select count(*) from public.ma_tran_phien_ban) = 0, 'không phải quản trị HST: bảng phiên bản rỗng (RLS)';
  assert pg_temp.loi('insert into public.ma_tran_phien_ban (he_sinh_thai_id, so_phien_ban, ly_do, anh_chup) values (gen_random_uuid(), 1, ''giả mạo phiên bản'', ''{}'')') = '42501', 'client không ghi thẳng vào bảng';
  assert pg_temp.loi($q$select public.ghi_ma_tran_phien_ban('30000000-0000-0000-0000-000000066a01', null, 'Giả mạo phiên bản')$q$) = '42501', 'hàm ghi nội bộ: client không gọi được';
end $$;
reset role;

-- 7. Chỉ ghi thêm: sửa / xoá / làm rỗng đều lỗi (kể cả chủ CSDL)
do $$ begin
  assert pg_temp.loi($q$update public.ma_tran_phien_ban set ly_do = 'sửa lại lý do'$q$) = '42501', 'sửa phiên bản → lỗi';
  assert pg_temp.loi($q$delete from public.ma_tran_phien_ban$q$) = '42501', 'xoá phiên bản → lỗi';
  assert pg_temp.loi($q$truncate public.ma_tran_phien_ban$q$) = '42501', 'làm rỗng → lỗi';
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01') = 5, 'còn nguyên 5 phiên bản';
end $$;

-- 8. Gộp nợ K3: logic quyền đọc vai_tro.toan_quyen, không so chuỗi 'quan_tri'
--    04 giữ vai tuỳ chỉnh giam_doc (toan_quyen = true) · 05 giữ vai quan_tri · 02 là nhân sự (có nhan_vien.tai_khoan, KHÔNG có to_chuc.sua)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000660' || x)::uuid, 'u66' || x || '@t.local' from unnest(array['04','05']) x;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000660' || x)::uuid, '30000000-0000-0000-0000-000000066a01', ('00000000-0000-0000-0000-0000000660' || x)::uuid, '66-' || x, '2024-01-01'
from unnest(array['04','05']) x;
insert into public.vai_tro (he_sinh_thai_id, ma, ten, toan_quyen) values ('30000000-0000-0000-0000-000000066a01', 'giam_doc', 'Giám đốc', true);
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000066004', '10000000-0000-0000-0000-000000066a01', 'giam_doc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000066005', '10000000-0000-0000-0000-000000066a01', 'quan_tri', '2024-01-01');

select pg_temp.la('00000000-0000-0000-0000-000000066002');
do $$ begin
  assert not public.co_quyen('10000000-0000-0000-0000-000000066a01', 'to_chuc.sua'), 'điều kiện: nhân sự không có to_chuc.sua';
  assert public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-000000066003'), 'quản lý được tài khoản nhân viên thường';
  assert not public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-000000066004'), 'vai tuỳ chỉnh toan_quyen = true được đối xử như quản trị';
  assert not public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-000000066005'), 'quan_tri (toan_quyen = true) vẫn như cũ';
  begin
    perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000066003', '10000000-0000-0000-0000-000000066a01', null, null, null, 'giam_doc', null, current_date + 1);
    raise exception 'LỖI: nhân sự cấp được vai toan_quyen = true';
  exception when insufficient_privilege then
    assert sqlerrm = 'Không có quyền cấp vai trò quản trị', 'chặn sai chỗ: ' || sqlerrm;
  end;
end $$;
reset role;

-- đổi cờ: giam_doc hết toàn quyền, quan_tri mất cờ → ngược lại
update public.vai_tro set toan_quyen = false where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and ma = 'giam_doc';
update public.vai_tro set toan_quyen = false where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and ma = 'quan_tri';
select pg_temp.la('00000000-0000-0000-0000-000000066002');
do $$ begin
  assert public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-000000066004'), 'giam_doc hết cờ: như vai thường';
  assert public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-000000066005'), 'vai tên quan_tri nhưng toan_quyen = false: không còn như quản trị';
end $$;
reset role;

-- chỉnh ma trận: vai toan_quyen = true không chỉnh được; vai tên quan_tri hết cờ thì chỉnh được
select pg_temp.la('00000000-0000-0000-0000-000000066001');
do $$ begin
  assert pg_temp.loi($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'quan_tri', '{"crm.xem": "cong_ty"}'::jsonb, 'Chỉnh vai hết cờ')$q$) is null,
    'quan_tri hết cờ: chỉnh được';
end $$;
reset role;
update public.vai_tro set toan_quyen = true where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and ma = 'giam_doc';
select pg_temp.la('00000000-0000-0000-0000-000000066001');
do $$ begin
  assert pg_temp.loi($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'giam_doc', '{}'::jsonb, 'Thử chỉnh vai toàn quyền')$q$) = 'P0001',
    'vai tuỳ chỉnh toan_quyen = true: không chỉnh được';
end $$;
reset role;

-- 9. (sau soát vòng 1, K4-1) 4 hàm còn lại trong 7 hàm đã đổi sang vai_toan_quyen_tai: tao_nhan_vien, cho_nghi_viec, chuyen_han_cong_ty, chan_doi_email_dang_nhap
--    Trạng thái cuối mục 8: giam_doc toan_quyen = true (04); quan_tri toan_quyen = false (05). Người gọi: 02 nhân sự (nhan_vien.them / sua, KHÔNG có to_chuc.sua).
--    06 = giam_doc, 07 = quan_tri, cả hai KHÔNG có tài khoản đăng nhập (để vị từ "vai toàn quyền" của trigger email là điều kiện duy nhất).
reset role;
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000066a02', '30000000-0000-0000-0000-000000066a01', 'B66', 'B66');
insert into public.nhan_vien (id, he_sinh_thai_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000066006', '30000000-0000-0000-0000-000000066a01', '66-06', '2024-01-01'),
  ('20000000-0000-0000-0000-000000066007', '30000000-0000-0000-0000-000000066a01', '66-07', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000066006', '10000000-0000-0000-0000-000000066a01', 'giam_doc', '2024-01-01'),
  ('20000000-0000-0000-0000-000000066007', '10000000-0000-0000-0000-000000066a01', 'quan_tri', '2024-01-01');
do $$ begin
  assert (select toan_quyen from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and ma = 'giam_doc')
     and not (select toan_quyen from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000066a01' and ma = 'quan_tri'), 'điều kiện mục 9: giam_doc có cờ, quan_tri hết cờ';
end $$;
-- chạy câu lệnh, trả 'SQLSTATE:thông điệp' nếu lỗi, null nếu chạy được
create function pg_temp.loi_dt(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null;
exception when others then return sqlstate || ':' || sqlerrm; end $$;
grant execute on function pg_temp.loi_dt(text) to authenticated;

select pg_temp.la('00000000-0000-0000-0000-000000066002');
do $$ begin
  -- tao_nhan_vien: cấp vai toan_quyen = true bị chặn; vai tên quan_tri hết cờ thì không bị chặn vì "quản trị"
  assert pg_temp.loi_dt($q$select public.tao_nhan_vien('10000000-0000-0000-0000-000000066a01', 'Mới 1', null, null, null, null, null, 'giam_doc')$q$)
    = '42501:Không có quyền cấp vai trò quản trị', 'tao_nhan_vien: nhân sự cấp được vai toan_quyen = true';
  assert coalesce(pg_temp.loi_dt($q$select public.tao_nhan_vien('10000000-0000-0000-0000-000000066a01', 'Mới 2', null, null, null, null, null, 'quan_tri')$q$), '')
    not like '%cấp vai trò quản trị%', 'tao_nhan_vien: vai tên quan_tri nhưng toan_quyen = false vẫn bị coi là quản trị';
  -- chuyen_han_cong_ty: người đang giữ vai toan_quyen = true ở công ty cũ → cần to_chuc.sua ở đó
  assert pg_temp.loi_dt($q$select public.chuyen_han_cong_ty('20000000-0000-0000-0000-000000066006', '10000000-0000-0000-0000-000000066a02', current_date, null, null, null, 'nhan_vien', null, null)$q$)
    = '42501:Người này là quản trị công ty cũ — cần quyền sửa tổ chức ở công ty đó', 'chuyen_han_cong_ty: vai toan_quyen = true không được đối xử như quản trị';
  assert coalesce(pg_temp.loi_dt($q$select public.chuyen_han_cong_ty('20000000-0000-0000-0000-000000066007', '10000000-0000-0000-0000-000000066a02', current_date, null, null, null, 'nhan_vien', null, null)$q$), '')
    not like '%quản trị công ty cũ%', 'chuyen_han_cong_ty: vai tên quan_tri hết cờ vẫn bị coi là quản trị';
  -- cho_nghi_viec: cho người giữ vai toan_quyen = true nghỉ cần to_chuc.sua
  assert pg_temp.loi_dt($q$select public.cho_nghi_viec('20000000-0000-0000-0000-000000066006', current_date)$q$)
    = '42501:Không có quyền cho quản trị công ty nghỉ việc', 'cho_nghi_viec: vai toan_quyen = true không được đối xử như quản trị';
  assert coalesce(pg_temp.loi_dt($q$select public.cho_nghi_viec('20000000-0000-0000-0000-000000066007', current_date)$q$), '')
    not like '%quản trị công ty nghỉ việc%', 'cho_nghi_viec: vai tên quan_tri hết cờ vẫn bị coi là quản trị';
end $$;
reset role;
-- chan_doi_email_dang_nhap: auth.uid() = 02 (claims), chạy bằng chủ CSDL để bỏ qua RLS / grant cột
select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-000000066002', 'role', 'authenticated')::text, true);
do $$ begin
  assert pg_temp.loi_dt($q$update public.nhan_vien set email = 'moi66-06@t.local' where id = '20000000-0000-0000-0000-000000066006'$q$)
    = '42501:Không có quyền đổi email đăng nhập của người này', 'chan_doi_email_dang_nhap: vai toan_quyen = true (không tài khoản) không được bảo vệ';
  assert pg_temp.loi_dt($q$update public.nhan_vien set email = 'moi66-07@t.local' where id = '20000000-0000-0000-0000-000000066007'$q$) is null,
    'chan_doi_email_dang_nhap: vai tên quan_tri hết cờ vẫn bị bảo vệ như quản trị';
end $$;

-- 10. (K4-2) ly_do của phiên bản ma trận qua bộ chặn dữ liệu cá nhân của 592
select pg_temp.la('00000000-0000-0000-0000-000000066001');
do $$ begin
  assert pg_temp.loi_dt($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'nhan_su', '{"crm.xem": "cong_ty"}'::jsonb, 'Theo yêu cầu khách 0912345678')$q$)
    like 'P0001:Không ghi dữ liệu cá nhân%ma_tran_phien_ban.ly_do%', 'ly_do phiên bản ma trận chứa SĐT mà vẫn ghi được';
  assert pg_temp.loi_dt($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'nhan_su', '{"crm.xem": "cong_ty"}'::jsonb, 'Liên hệ a.b@c.vn')$q$)
    like 'P0001:Không ghi dữ liệu cá nhân%', 'ly_do phiên bản ma trận chứa email mà vẫn ghi được';
  assert pg_temp.loi_dt($q$select pg_temp.dat_quyen_vai_tro('30000000-0000-0000-0000-000000066a01', 'nhan_su', '{"crm.xem": "cong_ty"}'::jsonb, 'Cho nhân sự xem CRM theo công ty')$q$) is null,
    'ly_do sạch bị chặn nhầm';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.ma_tran_phien_ban where ly_do ~ '0912345678|a[.]b@c[.]vn'), 'phiên bản mang SĐT / email trong lý do';
  assert exists (select 1 from public.ma_tran_phien_ban where ly_do = 'Cho nhân sự xem CRM theo công ty'), 'lý do sạch không được ghi';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
