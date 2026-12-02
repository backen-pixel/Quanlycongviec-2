-- Kiểm 400: mô tả quyền nhắc chức năng mới (gửi mua sớm, đơn phát sinh từ deal, xem SĐT có nhật ký, giờ lấy hàng…);
--   vai trò lắp đặt mẫu có mô tả mới; ma trận quyền KHÔNG đổi (vai Nhân viên vẫn giữ ldvc.ghi_de_cong cá nhân — chỉ báo, chưa siết). ROLLBACK.
begin;

do $$ begin
  assert (select mo_ta like '%gửi mua sớm%' and mo_ta like '%đơn phát sinh từ deal%' and mo_ta like '%đổi xưởng / phân loại%'
          from public.quyen where ma = 'crm.ban_giao'), 'crm.ban_giao';
  assert (select mo_ta like '%Xem SĐT%nhật ký%' from public.quyen where ma = 'ldvc.xem'), 'ldvc.xem';
  assert (select mo_ta like '%giờ lấy hàng%' from public.quyen where ma = 'ldvc.sua'), 'ldvc.sua';
  assert (select mo_ta like '%gia hạn%' and mo_ta like '%việc còn mở%' from public.quyen where ma = 'crm.sua'), 'crm.sua';
  assert (select mo_ta like '%gửi mua sớm%' from public.quyen where ma = 'thu_mua.tao'), 'thu_mua.tao';
  assert (select mo_ta like '%tên viết tắt%' from public.vai_tro_mau where ma = 'doi_lap'), 'mẫu Đội lắp đặt';
  assert (select mo_ta like '%xem SĐT khách%' from public.vai_tro_mau where ma = 'dieu_phoi_vc'), 'mẫu Điều phối';
  assert not exists (select 1 from public.vai_tro where ma = 'doi_lap'
                     and mo_ta = 'Làm việc trên thẻ Lắp đặt mình tham gia: xem, đánh dấu việc, chuyển giai đoạn. Không chốt, không xem phí.'), 'vai đội lắp các HST đã đổi chữ';
  -- ma trận không đổi ở 400
  assert exists (select 1 from public.vai_tro_quyen_mau where vai_tro = 'nhan_vien' and quyen = 'ldvc.ghi_de_cong'), 'không siết ma trận ở 400 (mẫu)';
end $$;

rollback;
