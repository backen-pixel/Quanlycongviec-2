-- Kiểm 597 (T-454 nối #22): hàm hai bên cùng viết lại chỉ còn MỘT bản, mang đủ thay đổi của cả hai bên; phần việc của đội AI đã chuyển sang trigger. ROLLBACK.
begin;
do $$ declare r record; v text; begin
  -- mỗi tên hàm (kể cả hàm đã chuyển ra khỏi 3xx) đúng một bản trong pg_proc
  for r in select n, count(p.oid) as so from unnest(array['ds_ban_ghi', 'chuyen_lead_noi_bo', 'chuyen_buoc', 'luong_den', 'tao_the_khach', 'gop_doi_tac', 'duoc_vao_kenh', 'sua_ban_ghi', 'luu_dong_ban_ghi', 'nhac_viec_phat_sinh']) n
           left join pg_proc p on p.proname = n and p.pronamespace = 'public'::regnamespace group by n loop
    assert r.so = 1, format('hàm %s phải còn đúng 1 bản, đang có %s', r.n, r.so);
  end loop;
  assert (select pronargs from pg_proc where proname = 'ds_ban_ghi' and pronamespace = 'public'::regnamespace) = 3, 'ds_ban_ghi: 3 tham số (p_chi_mo)';
  assert (select pronargs from pg_proc where proname = 'chuyen_lead_noi_bo' and pronamespace = 'public'::regnamespace) = 5, 'chuyen_lead_noi_bo: 5 tham số (p_chuyen_tay)';

  -- ds_ban_ghi (gốc 264 + trần K11)
  v := (select prosrc from pg_proc where proname = 'ds_ban_ghi' and pronamespace = 'public'::regnamespace);
  assert v ~ 'limit 5001' and v ~ 'so_an' and v ~ 'ly_do_ket_thuc' and v ~ 'tin_chua_doc' and v ~ 'vao_buoc_luc', 'ds_ban_ghi thiếu trần / chi_mo / ly_do_ket_thuc / trường CRM';
  assert v ~ 'cho_vat_tu' and v ~ 'ngay_giao' and v ~ 'tu_crm' and v ~ 'han_gio', 'ds_ban_ghi mất phần 241 / 260 / 262 / 264 của main';
  assert has_function_privilege('authenticated', 'public.ds_ban_ghi(uuid, uuid, boolean)', 'execute')
     and not has_function_privilege('anon', 'public.ds_ban_ghi(uuid, uuid, boolean)', 'execute'), 'ds_ban_ghi: quyền thực thi';

  -- chuyen_lead_noi_bo (110 + 580/584), luong_den (110 + 584), tao_the_khach (110 + 072 + 584)
  v := (select prosrc from pg_proc where proname = 'chuyen_lead_noi_bo' and pronamespace = 'public'::regnamespace);
  assert v ~ 'p_chuyen_tay' and v ~ 'ma_ban_ghi' and v ~ 'buoc_bat_dau', 'chuyen_lead_noi_bo thiếu phần của một bên';
  assert not has_function_privilege('authenticated', 'public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid, boolean)', 'execute'), 'chuyen_lead_noi_bo là nội bộ';
  v := (select prosrc from pg_proc where proname = 'luong_den' and pronamespace = 'public'::regnamespace);
  assert v ~ 'ma_ban_ghi' and v ~ 'buoc_bat_dau', 'luong_den thiếu phần của một bên';
  v := (select prosrc from pg_proc where proname = 'tao_the_khach' and pronamespace = 'public'::regnamespace);
  assert v ~ 'sdt_bi_chan' and v ~ 'buoc_bat_dau' and v ~ 'ma_ban_ghi', 'tao_the_khach thiếu phần của một bên';

  -- duoc_vao_kenh: bản 246 (nhánh 'the'); hop_thu của 589 làm bằng policy riêng
  v := (select prosrc from pg_proc where proname = 'duoc_vao_kenh' and pronamespace = 'public'::regnamespace);
  assert v ~ '''the''' and v ~ 'client_id' and v !~ 'hop_thu', 'duoc_vao_kenh phải là bản 246 (nhánh the), không bị 589 viết lại';
  assert exists (select 1 from pg_policies where schemaname = 'realtime' and tablename = 'messages' and policyname = 'qlcv_hop_thu_doc' and permissive = 'PERMISSIVE'), '589: thiếu policy permissive qlcv_hop_thu_doc';

  -- chuyen_buoc / sua_ban_ghi / luu_dong_ban_ghi: thân là của pkmax-bit (269 / 258), không còn phần của đội AI trong thân
  v := (select prosrc from pg_proc where proname = 'chuyen_buoc' and pronamespace = 'public'::regnamespace);
  assert v ~ 'cong_giao_hang' and v ~ 'tao_ldvc' and v ~ 'tao_san_xuat' and v ~ 'thieu_dieu_kien_deal' and v ~ 'bat_han' and v ~ 'cho_tra_ve' and v ~ 'Thẻ đã kết thúc', 'chuyen_buoc phải là bản 269 của pkmax-bit';
  assert v !~ '~huy~' and v !~ 'luong_cho_duyet', 'chuyen_buoc không còn khối viết lại của đội AI (đã chuyển sang trigger)';
  v := (select prosrc from pg_proc where proname = 'sua_ban_ghi' and pronamespace = 'public'::regnamespace);
  assert v ~ 'Thẻ đã kết thúc' and v ~ 'han_gio', 'sua_ban_ghi phải là bản 269 (B7 + Khách)';
  assert (select prosrc ~ '_cho_sua_nhat_ky' from pg_proc where proname = 'gop_doi_tac' and pronamespace = 'public'::regnamespace), 'gop_doi_tac (nhóm C, 597) ghi dấu giao dịch 587 quanh câu UPDATE';

  -- trigger của đội AI thay cho phần viết lại thân hàm
  assert exists (select 1 from pg_trigger where tgname = 'huy_yeu_cau_khi_ket_thuc' and tgrelid = 'public.ban_ghi'::regclass and not tgisinternal), 'thiếu trigger huy_yeu_cau_khi_ket_thuc (585)';
  assert exists (select 1 from pg_trigger where tgname = 'khoa_dong_hang_the_ket_thuc' and tgrelid = 'public.ban_ghi_dong'::regclass and not tgisinternal), 'thiếu trigger khoa_dong_hang_the_ket_thuc (597)';
  assert 'huy_yeu_cau_khi_ket_thuc' < 'luong_khi_vao_buoc', 'tên trigger huỷ phải đứng trước luong_khi_vao_buoc (chạy trước luồng cột mới)';
end $$;
rollback;
