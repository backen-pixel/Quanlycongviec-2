-- Kiểm dấu giao dịch (359 / 369) khi GỌI LỒNG và khi LỖI GIỮA CHỪNG, cho CẢ 5 hàm ghi dấu:
--   an_danh_hoa, an_danh_khach, chuyen_nhat_ky_ca_nhan_cu, chuyen_nhat_ky_ban_ghi_cu (359), gop_doi_tac (369).
--   (a) dấu đã có sẵn trước khi gọi hàm (người gọi ngoài đã chèn) → sau khi hàm trả về dấu VẪN còn (hàm không xoá dấu không phải của nó).
--       Bỏ điều kiện `if v_dau` ở hàm nào thì phần (a) của hàm đó ĐỎ.
--   (b) hàm lỗi giữa chừng (trigger thử ném lỗi ở câu sửa nhật ký, sau khi hàm đã ghi dấu) → dấu do nó tạo không còn. ROLLBACK.
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000359e01', 'u359e1@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000359e01', 'h-359e', 'H359e');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values ('10000000-0000-0000-0000-000000359e01', '30000000-0000-0000-0000-000000359e01', 'A359e', 'A359e', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, email, ngay_vao, trang_thai, ngay_nghi) values
  ('20000000-0000-0000-0000-000000359e01', '30000000-0000-0000-0000-000000359e01', '00000000-0000-0000-0000-000000359e01', '359e-QH', 'qh359e@t.local', '2020-01-01', 'thu_viec', null),
  ('20000000-0000-0000-0000-000000359e0a', '30000000-0000-0000-0000-000000359e01', null, '359e-nghi-a', 'nghia359e@t.local', '2020-01-01', 'nghi_viec', '2025-06-30'),
  ('20000000-0000-0000-0000-000000359e0b', '30000000-0000-0000-0000-000000359e01', null, '359e-nghi-b', 'nghib359e@t.local', '2020-01-01', 'nghi_viec', '2025-06-30');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000359e01', '20000000-0000-0000-0000-000000359e01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'quan_tri', '2020-01-01', null),
  ('20000000-0000-0000-0000-000000359e0a', '10000000-0000-0000-0000-000000359e01', 'nhan_vien', '2020-01-01', '2025-06-30'),
  ('20000000-0000-0000-0000-000000359e0b', '10000000-0000-0000-0000-000000359e01', 'nhan_vien', '2020-01-01', '2025-06-30');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
  values ('70000000-0000-0000-0000-000000359e01', '30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'facebook', '359e01', 'Trang 359e',
          (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000359e01' order by ma limit 1));
-- khách để ẩn danh (KA, KB) và khách để gộp (G1 giữ; G2, G3 bỏ — cùng SĐT khác đầu số), tạo bởi QH để QH sửa được
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, tao_boi) values
  ('50000000-0000-0000-0000-000000359e0a', '30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'Khách A', '0912359001', '20000000-0000-0000-0000-000000359e01'),
  ('50000000-0000-0000-0000-000000359e0b', '30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'Khách B', '0912359002', '20000000-0000-0000-0000-000000359e01'),
  ('50000000-0000-0000-0000-000000359e01', '30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'Giữ', '0903359301', '20000000-0000-0000-0000-000000359e01'),
  ('50000000-0000-0000-0000-000000359e02', '30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'Bỏ 2', '+84903359301', '20000000-0000-0000-0000-000000359e01'),
  ('50000000-0000-0000-0000-000000359e03', '30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', 'Bỏ 3', '84903359301', '20000000-0000-0000-0000-000000359e01');

-- dữ liệu nhật ký cho từng hàm (A: phần (a); B: phần (b))
create function pg_temp.dung_nhat_ky(p text) returns void language plpgsql as $$
declare nv uuid := ('20000000-0000-0000-0000-000000359e0' || p)::uuid; kh uuid := ('50000000-0000-0000-0000-000000359e0' || p)::uuid;
begin
  -- an_danh_hoa: dòng nhật ký có định danh + nhat_ky_ca_nhan
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, nhan_vien_id, he_sinh_thai_id)
  values (null, 'nhan_vien', nv::text, 'UPDATE', '{"ho_ten": "Cu", "email": "x@t.local"}', '{"ho_ten": "Moi", "email": "x@t.local"}', nv, '30000000-0000-0000-0000-000000359e01');
  insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, truoc, sau) values (1, nv, '30000000-0000-0000-0000-000000359e01', '{"dan_toc": "a"}', '{"dan_toc": "b"}');
  -- an_danh_khach: nội dung thẻ + nhật ký tự động của khách
  insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, doi_tac_id, truoc, sau) values (1, gen_random_uuid(), kh, '{"tieu_de": "Khách"}', '{"tieu_de": "x"}');
  insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values ('30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', '70000000-0000-0000-0000-000000359e01', kh, 'tim_sdt', 'xong', '091****');
  -- chuyen_nhat_ky_ca_nhan_cu / chuyen_nhat_ky_ban_ghi_cu: dòng cũ còn khoá cá nhân / nội dung
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, nhan_vien_id, he_sinh_thai_id)
  values (null, 'nhan_vien', '20000000-0000-0000-0000-000000359e01', 'UPDATE', '{"ho_ten": "Cu", "dan_toc": "Cu"}', '{"ho_ten": "Moi", "dan_toc": "Moi"}', '20000000-0000-0000-0000-000000359e01', '30000000-0000-0000-0000-000000359e01');
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (null, 'ban_ghi', gen_random_uuid()::text, 'UPDATE', '{"tieu_de": "Cu", "buoc_id": "0b000000-0000-0000-0000-000000000001"}', '{"tieu_de": "Moi", "buoc_id": "0b000000-0000-0000-0000-000000000002"}',
          '10000000-0000-0000-0000-000000359e01', '30000000-0000-0000-0000-000000359e01');
  -- gop_doi_tac: nhật ký tự động trỏ tới khách bị gộp
  insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values ('30000000-0000-0000-0000-000000359e01', '10000000-0000-0000-0000-000000359e01', '70000000-0000-0000-0000-000000359e01',
          case when p = 'a' then '50000000-0000-0000-0000-000000359e02' else '50000000-0000-0000-0000-000000359e03' end::uuid, 'chuyen_lead', 'xong', null);
end $$;

-- ═══════ (a) dấu đã có sẵn (người gọi ngoài) → hàm KHÔNG xoá dấu không phải của nó ═══════
select pg_temp.dung_nhat_ky('a');
insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current());   -- người gọi ngoài đã ghi dấu
select pg_temp.la('00000000-0000-0000-0000-000000359e01');
do $$ begin perform public.an_danh_hoa('20000000-0000-0000-0000-000000359e0a', 'Đơn yêu cầu xoá dữ liệu'); end $$;
reset role;
do $$ begin assert exists (select 1 from public._cho_sua_nhat_ky), '(a) an_danh_hoa xoá mất dấu của người gọi ngoài'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000359e01');
do $$ begin perform public.an_danh_khach('50000000-0000-0000-0000-000000359e0a', 'Đơn yêu cầu xoá dữ liệu'); end $$;
reset role;
do $$ begin assert exists (select 1 from public._cho_sua_nhat_ky), '(a) an_danh_khach xoá mất dấu của người gọi ngoài'; end $$;
do $$ begin perform public.chuyen_nhat_ky_ca_nhan_cu(); assert exists (select 1 from public._cho_sua_nhat_ky), '(a) chuyen_nhat_ky_ca_nhan_cu xoá mất dấu của người gọi ngoài'; end $$;
do $$ begin perform public.chuyen_nhat_ky_ban_ghi_cu(); assert exists (select 1 from public._cho_sua_nhat_ky), '(a) chuyen_nhat_ky_ban_ghi_cu xoá mất dấu của người gọi ngoài'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000359e01');
do $$ begin perform public.gop_doi_tac('50000000-0000-0000-0000-000000359e01', array['50000000-0000-0000-0000-000000359e02'::uuid]); end $$;
reset role;
do $$ begin assert exists (select 1 from public._cho_sua_nhat_ky), '(a) gop_doi_tac xoá mất dấu của người gọi ngoài'; end $$;
delete from public._cho_sua_nhat_ky;

-- ═══════ (b) hàm lỗi giữa chừng → dấu do nó tạo không còn ═══════
select pg_temp.dung_nhat_ky('b');
create function public.zz_hong_359() returns trigger language plpgsql as $$ begin raise exception 'zz hong 359'; end $$;
do $$ declare b text; begin
  foreach b in array array['nhat_ky', 'luong_nhat_ky', 'tu_dong_nhat_ky', 'nhat_ky_tien', 'nhat_ky_ca_nhan', 'nhat_ky_ban_ghi_noi_dung'] loop
    execute format('create trigger zz_hong before update or delete on public.%I for each row execute function public.zz_hong_359()', b);
  end loop;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000359e01');
do $$ declare v text; begin
  begin perform public.an_danh_hoa('20000000-0000-0000-0000-000000359e0b', 'Đơn yêu cầu xoá dữ liệu'); v := null; exception when others then v := sqlerrm; end;
  assert v like '%zz hong 359%', '(b) an_danh_hoa phải lỗi ở câu sửa nhật ký, được: ' || coalesce(v, '(không lỗi)');
  begin perform public.an_danh_khach('50000000-0000-0000-0000-000000359e0b', 'Đơn yêu cầu xoá dữ liệu'); v := null; exception when others then v := sqlerrm; end;
  assert v like '%zz hong 359%', '(b) an_danh_khach phải lỗi ở câu sửa nhật ký, được: ' || coalesce(v, '(không lỗi)');
  begin perform public.gop_doi_tac('50000000-0000-0000-0000-000000359e01', array['50000000-0000-0000-0000-000000359e03'::uuid]); v := null; exception when others then v := sqlerrm; end;
  assert v like '%zz hong 359%', '(b) gop_doi_tac phải lỗi ở câu sửa nhật ký, được: ' || coalesce(v, '(không lỗi)');
end $$;
reset role;
do $$ declare v text; begin
  begin perform public.chuyen_nhat_ky_ca_nhan_cu(); v := null; exception when others then v := sqlerrm; end;
  assert v like '%zz hong 359%', '(b) chuyen_nhat_ky_ca_nhan_cu phải lỗi ở câu sửa nhật ký, được: ' || coalesce(v, '(không lỗi)');
  begin perform public.chuyen_nhat_ky_ban_ghi_cu(); v := null; exception when others then v := sqlerrm; end;
  assert v like '%zz hong 359%', '(b) chuyen_nhat_ky_ban_ghi_cu phải lỗi ở câu sửa nhật ký, được: ' || coalesce(v, '(không lỗi)');
  assert not exists (select 1 from public._cho_sua_nhat_ky), '(b) hàm lỗi giữa chừng không để sót dấu';
end $$;
rollback;
