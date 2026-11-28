-- Kiểm 369 (T-454 nối #22): 5 hàm hai bên cùng viết lại chỉ còn MỘT bản, mang đủ thay đổi của cả hai bên. ROLLBACK.
begin;
do $$ declare r record; v text; begin
  -- mỗi tên hàm đúng một bản trong pg_proc
  for r in select n, count(p.oid) as so from unnest(array['ds_ban_ghi', 'chuyen_lead_noi_bo', 'chuyen_buoc', 'luong_den', 'tao_the_khach', 'gop_doi_tac', 'duoc_vao_kenh', 'sua_ban_ghi', 'luu_dong_ban_ghi', 'nhac_viec_phat_sinh']) n
           left join pg_proc p on p.proname = n and p.pronamespace = 'public'::regnamespace group by n loop
    assert r.so = 1, format('hàm %s phải còn đúng 1 bản, đang có %s', r.n, r.so);
  end loop;
  assert (select pronargs from pg_proc where proname = 'ds_ban_ghi' and pronamespace = 'public'::regnamespace) = 3, 'ds_ban_ghi: 3 tham số (p_chi_mo)';
  assert (select pronargs from pg_proc where proname = 'chuyen_lead_noi_bo' and pronamespace = 'public'::regnamespace) = 5, 'chuyen_lead_noi_bo: 5 tham số (p_chuyen_tay)';

  -- ds_ban_ghi: #22 (chi_mo, 13 trường CRM, ly_do_ket_thuc của 183) + trần K11
  v := (select prosrc from pg_proc where proname = 'ds_ban_ghi' and pronamespace = 'public'::regnamespace);
  assert v ~ 'limit 5001' and v ~ 'so_an' and v ~ 'ly_do_ket_thuc' and v ~ 'tin_chua_doc' and v ~ 'vao_buoc_luc', 'ds_ban_ghi thiếu trần / chi_mo / ly_do_ket_thuc / trường CRM';
  assert has_function_privilege('authenticated', 'public.ds_ban_ghi(uuid, uuid, boolean)', 'execute')
     and not has_function_privilege('anon', 'public.ds_ban_ghi(uuid, uuid, boolean)', 'execute'), 'ds_ban_ghi: quyền thực thi';

  -- chuyen_lead_noi_bo: 352/356 (không ghép SĐT từ tin nhắn, thông báo chỉ mã) + 110 (pipeline)
  v := (select prosrc from pg_proc where proname = 'chuyen_lead_noi_bo' and pronamespace = 'public'::regnamespace);
  assert v ~ 'p_chuyen_tay' and v ~ 'ma_ban_ghi' and v ~ 'buoc_bat_dau', 'chuyen_lead_noi_bo thiếu phần của một bên';
  assert not has_function_privilege('authenticated', 'public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid, boolean)', 'execute'), 'chuyen_lead_noi_bo là nội bộ';

  -- chuyen_buoc: 181 (cùng pipeline, việc chặn, lý do) + chốt 048 + 357 (huỷ / dọn yêu cầu duyệt, xét cột cuối)
  v := (select prosrc from pg_proc where proname = 'chuyen_buoc' and pronamespace = 'public'::regnamespace);
  assert v ~ 'chan_chuyen' and v ~ 'ly_do_ket_thuc' and v ~ 'pipeline_id' and v ~ 'chuyen_khach_luc', 'chuyen_buoc thiếu phần CRM của #22';
  assert v ~ 'Thẻ đã kết thúc' and v ~ 'luong_cho_duyet' and v ~ 'coalesce\(t\.loai, d\.loai\)', 'chuyen_buoc thiếu chốt 048 / phần 357';

  -- luong_den: 356 (mã thẻ) + 110 (pipeline theo công ty đích)
  v := (select prosrc from pg_proc where proname = 'luong_den' and pronamespace = 'public'::regnamespace);
  assert v ~ 'ma_ban_ghi' and v ~ 'buoc_bat_dau', 'luong_den thiếu phần của một bên';

  -- tao_the_khach: 072 (SĐT chặn) + 110 + 356
  v := (select prosrc from pg_proc where proname = 'tao_the_khach' and pronamespace = 'public'::regnamespace);
  assert v ~ 'sdt_bi_chan' and v ~ 'buoc_bat_dau' and v ~ 'ma_ban_ghi', 'tao_the_khach thiếu phần của một bên';

  -- 369 v2: giữ phần của main (260 / 262 / 264 / 244 / 241 / 246 / 241 sua_ban_ghi) cùng phần của đội AI
  v := (select prosrc from pg_proc where proname = 'ds_ban_ghi' and pronamespace = 'public'::regnamespace);
  assert v ~ 'cho_vat_tu' and v ~ 'ngay_giao' and v ~ 'tu_crm' and v ~ 'han_gio', 'ds_ban_ghi mất phần 241 / 260 / 262 / 264 của main';
  v := (select prosrc from pg_proc where proname = 'chuyen_buoc' and pronamespace = 'public'::regnamespace);
  assert v ~ 'cong_giao_hang' and v ~ 'tao_ldvc' and v ~ 'tao_san_xuat' and v ~ 'thieu_dieu_kien_deal' and v ~ 'bat_han' and v ~ 'cho_tra_ve', 'chuyen_buoc mất phần 241 / 244 / 260 / 262 của main';
  assert v ~ '~huy~', 'chuyen_buoc thiếu nhả khoá nut_id của yêu cầu huỷ';
  v := (select prosrc from pg_proc where proname = 'duoc_vao_kenh' and pronamespace = 'public'::regnamespace);
  assert v ~ 'hop_thu' and v ~ '''the''' and v ~ 'client_id', 'duoc_vao_kenh: cần cả nhánh hop_thu (361) và the (246)';
  v := (select prosrc from pg_proc where proname = 'sua_ban_ghi' and pronamespace = 'public'::regnamespace);
  assert v ~ 'Thẻ đã kết thúc' and v ~ 'han_gio', 'sua_ban_ghi: cần chốt B7 của 048 và phần han_gio của 241';
end $$;
rollback;
