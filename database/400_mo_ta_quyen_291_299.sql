-- 400: CẬP NHẬT MÔ TẢ QUYỀN VÀ VAI TRÒ theo chức năng 291–299 (trang Phân quyền & Vai trò đọc thẳng từ quyen.mo_ta / vai_tro.mo_ta).
--   CHỈ đổi chữ mô tả — KHÔNG đổi ma trận quyền (ai có quyền gì): đổi ma trận là luật nhạy (docs/13 TT6 luật 3), người dùng chọn 01/12 "giữ, chỉ báo".
--   Số 400: dải ≤ 299 của pkmax-bit đã hết; 400+ ghi ở docs/15 mục 2 là dải mới của pkmax-bit [đề xuất, chờ anh xác nhận].
--   Chỉ cập nhật dữ liệu, không thân hàm → chạy sau 351–369 của đội AI không đè gì.
--   Hoàn tác: 400_mo_ta_quyen_291_299_rollback.sql (về đúng chữ cũ).
begin;

update public.quyen set mo_ta = v.mo_ta from (values
  ('crm.ban_giao', 'Lập kế hoạch SX & VC/LĐ: bàn giao xưởng, đổi ngày lắp, chọn đơn vị lắp + ngày giờ lấy hàng, chia sẻ tài liệu deal cho xưởng; '
                || 'đổi xưởng / phân loại khi xưởng chưa tiếp nhận; tạo đơn phát sinh từ deal; gửi mua sớm (tab Thu mua, bắt lý do)'),
  ('crm.sua', 'Sửa thông tin, đổi người phụ trách, người tham gia; gia hạn (bên gây trễ + lý do); đóng việc còn mở khi thẻ đã kết thúc'),
  ('crm.xem', 'Thấy bản ghi trong Kanban, danh sách, chi tiết; tab Thu mua (danh sách cần mua từ báo giá, không đơn giá)'),
  ('ldvc.xem', 'Thấy thẻ trong Kanban, Lịch lắp tuần, chi tiết (khách: tên viết tắt + địa chỉ); bấm Xem SĐT khách khi lệnh đang mở — mỗi lần xem ghi nhật ký'),
  ('ldvc.sua', 'Sửa thông tin, đổi người phụ trách, người tham gia; đổi ngày và giờ lấy hàng (xưởng, sale được báo; lịch hẹn dời theo)'),
  ('ldvc.chot', 'Đưa vào giai đoạn hoàn thành (nghiệm thu); vẫn xem được SĐT khách sau khi lệnh lắp đã xong'),
  ('ldvc.ghi_de_cong', 'Cho giao / lắp khi deal chưa thu đủ các đợt tới hạn — bắt lý do (≥ 10 ký tự), ghi nhật ký; mở hộp ghi đè ở Kanban và chi tiết thẻ'),
  ('thu_mua.tao', 'Thêm nhà cung cấp, lập / sửa đơn mua nháp, ghi NCC xác nhận; được báo khi có yêu cầu mua (từ xưởng, hoặc Sale gửi mua sớm từ deal)')
) v(ma, mo_ta) where quyen.ma = v.ma;

-- vai trò lắp đặt: mọi hệ sinh thái (chỉ dòng còn đúng chữ mẫu cũ — quản trị đã tự sửa thì giữ) + mẫu cho hệ sinh thái mới
update public.vai_tro set mo_ta = 'Làm việc trên thẻ Lắp đặt mình tham gia: xem (khách chỉ tên viết tắt + địa chỉ; SĐT bấm xem, có nhật ký, hết xem khi lệnh xong), '
                               || 'đánh dấu việc, đổi ngày giờ lấy hàng, chuyển giai đoạn. Không chốt, không xem phí.'
where ma = 'doi_lap' and mo_ta = 'Làm việc trên thẻ Lắp đặt mình tham gia: xem, đánh dấu việc, chuyển giai đoạn. Không chốt, không xem phí.';
update public.vai_tro set mo_ta = 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao (ngày + giờ lấy hàng), nhập phí, chốt nghiệm thu, '
                               || 'ghi đè cổng giao hàng, xem SĐT khách (có nhật ký). Không thấy CRM.'
where ma = 'dieu_phoi_vc' and mo_ta = 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao, nhập phí, chốt nghiệm thu, ghi đè cổng giao hàng. Không thấy CRM.';
update public.vai_tro_mau set mo_ta = 'Làm việc trên thẻ Lắp đặt mình tham gia: xem (khách chỉ tên viết tắt + địa chỉ; SĐT bấm xem, có nhật ký, hết xem khi lệnh xong), '
                                   || 'đánh dấu việc, đổi ngày giờ lấy hàng, chuyển giai đoạn. Không chốt, không xem phí.' where ma = 'doi_lap';
update public.vai_tro_mau set mo_ta = 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao (ngày + giờ lấy hàng), nhập phí, chốt nghiệm thu, '
                                   || 'ghi đè cổng giao hàng, xem SĐT khách (có nhật ký). Không thấy CRM.' where ma = 'dieu_phoi_vc';

commit;
