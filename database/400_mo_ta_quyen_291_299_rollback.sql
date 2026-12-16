-- Hoàn tác 400: mô tả quyền và vai trò về chữ trước 400 (lấy từ CSDL dev 01/12 trước khi áp). Ma trận quyền không đổi ở 400 nên không có gì khác.
begin;
update public.quyen set mo_ta = v.mo_ta from (values
  ('crm.ban_giao', 'Lập kế hoạch SX & VC/LĐ: bàn giao xưởng, đổi ngày lắp, chọn đơn vị lắp + ngày lấy hàng, chia sẻ tài liệu deal cho xưởng'),
  ('crm.sua', 'Sửa thông tin, đổi người phụ trách, người tham gia'),
  ('crm.xem', 'Thấy bản ghi trong Kanban, danh sách, chi tiết'),
  ('ldvc.chot', 'Đưa vào giai đoạn hoàn thành (thắng deal, QC đạt, nghiệm thu)'),
  ('ldvc.ghi_de_cong', 'Cho giao / lắp khi deal chưa thu đủ các đợt tới hạn — bắt lý do, ghi nhật ký'),
  ('ldvc.sua', 'Sửa thông tin, đổi người phụ trách, người tham gia'),
  ('ldvc.xem', 'Thấy bản ghi trong Kanban, danh sách, chi tiết'),
  ('thu_mua.tao', 'Thêm nhà cung cấp, lập / sửa đơn mua nháp, ghi NCC xác nhận')
) v(ma, mo_ta) where quyen.ma = v.ma;
update public.vai_tro set mo_ta = 'Làm việc trên thẻ Lắp đặt mình tham gia: xem, đánh dấu việc, chuyển giai đoạn. Không chốt, không xem phí.' where ma = 'doi_lap' and mo_ta like 'Làm việc trên thẻ Lắp đặt mình tham gia: xem (khách chỉ tên viết tắt%';
update public.vai_tro set mo_ta = 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao, nhập phí, chốt nghiệm thu, ghi đè cổng giao hàng. Không thấy CRM.' where ma = 'dieu_phoi_vc' and mo_ta like 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao (ngày + giờ%';
update public.vai_tro_mau set mo_ta = 'Làm việc trên thẻ Lắp đặt mình tham gia: xem, đánh dấu việc, chuyển giai đoạn. Không chốt, không xem phí.' where ma = 'doi_lap';
update public.vai_tro_mau set mo_ta = 'Điều phối Lắp đặt – Vận chuyển cả công ty: tiếp nhận, lên lịch giao, nhập phí, chốt nghiệm thu, ghi đè cổng giao hàng. Không thấy CRM.' where ma = 'dieu_phoi_vc';
commit;
