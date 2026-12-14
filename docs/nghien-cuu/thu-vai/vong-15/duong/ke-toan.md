# Đường thao tác — Kế toán

Vòng 15, 14/12/2026. Ai làm: **Thử Kế Toán** (chức danh "Nhân viên" + quyền riêng tạm CRM "Xem" và "Xem giá trị tiền" = Toàn công ty), công ty Nhôm Kính Phúc Đạt. Địa chỉ thử: `ketoan.localhost:5174`.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Trang Kế toán **chỉ xem**, không ghi tiền ở đây. Ghi thu tiền làm trên thẻ deal (khối "Báo giá · Đơn · Hoá đơn").
Phạm vi: không có quyền "Xem giá trị tiền" toàn công ty thì trang Kế toán chỉ thấy deal **mình phụ trách** (vd. 3 deal, còn nợ 37 tr); có quyền thì thấy cả công ty (32 deal, còn nợ 1,1 tỷ). Vai mặc định chưa có vai "Kế toán" — phải cấp quyền riêng từng người.

### Xem đợt thanh toán quá hạn (việc cần làm)
- Ai làm: Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → ô "Kế toán" (hoặc thanh trái "Kế toán") → tab "Việc cần làm"
- Điền gì: không.
- Thấy gì khi xong: ba khối: "Đợt thanh toán quá hạn" (cột Deal, Khách, Phụ trách, Hạn cũ nhất, Quá hạn, Số quá hạn; vd. 9 đợt, cộng 196.300.000 đ), "Lắp xong chưa thu đủ", "Deal đã chốt chưa có hoá đơn (19)". Bấm tên deal mở thẻ.
- Chặn / lưu ý: trang tải 7–60 giây khi máy chủ chậm (lần đầu chỉ có tiêu đề). Tính quá hạn **theo từng đợt**: đợt không có hạn không bị đếm.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (sau 565→574, số không đổi)

### Xem phải thu, chia tuổi nợ
- Ai làm: Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Kế toán → tab "Phải thu" → (tuỳ chọn) ô "Tìm khách, deal…" gõ tên / mã → "Theo khách" / "Theo deal"
- Điền gì: vd. gõ `V13` để chỉ xem đơn thử vòng 13.
- Thấy gì khi xong: bốn ô "CÒN NỢ", "ĐÃ QUÁ HẠN", "QUÁ HẠN TRÊN 90 NGÀY", "DEAL CÒN NỢ"; bảng mỗi deal: Tổng hoá đơn, Đã thu, Còn nợ, Chưa tới hạn, 1–30 / 31–60 / 61–90 / Trên 90 ngày, Chưa có hạn; dòng "Tổng cộng". Không khớp: "Không còn khoản phải thu. Hoá đơn còn nợ sẽ hiện ở đây."
- Chặn / lưu ý: khách trả dư hiện "(trả dư)", có câu "1 deal khách trả dư, tổng 10.000.000 đ: đã trừ vào Còn nợ, không chia tuổi nợ…". Có nút "Bộ lọc", "Xuất CSV".
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (gõ `V15` ra #506 M1 và #508 M5)

### Xem công nợ theo hoá đơn (CRM)
- Ai làm: Kế toán / Sale · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → "CRM — Kinh doanh" → menu trái nhóm "BÁN HÀNG" → "Công nợ" (trang "Chứng từ bán hàng", tab "Công nợ")
- Điền gì: tuỳ chọn ô tìm (chữ mờ "Tìm theo số, tên thẻ, khách...").
- Thấy gì khi xong: bốn ô "TỔNG TIỀN HOÁ ĐƠN", "CÒN NỢ", "QUÁ HẠN", "HOÁ ĐƠN CÒN NỢ"; bảng mỗi deal (Deal / Khách, Phụ trách, Hạn TT sớm nhất, Tổng tiền, Còn phải thu), 20 dòng một trang; dưới cùng "Deal đã chốt chưa có hoá đơn (19)".
- Chặn / lưu ý: **số "QUÁ HẠN" ở đây khác trang Kế toán** (778.750.000 đ so với 196.300.000 đ ngày 14/12): Công nợ lấy hạn của cả hoá đơn, Kế toán lấy hạn từng đợt. Báo cáo nợ quá hạn thì dùng **Kế toán → Phải thu**. "CÒN NỢ" hai trang khớp nhau.
- Đã thử: lượt 1 Đạt (xem được; số quá hạn lệch — xem biên bản K2) · lượt 2 Đạt (sau 565→574 vẫn 778.750.000 đ so với 196.300.000 đ)

### Xem lãi gộp của từng dự án
- Ai làm: Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → ô "Kế toán" → tab "Lãi gộp dự án" → (tuỳ chọn) ô "Tìm dự án, khách, sale..."
- Điền gì: không.
- Thấy gì khi xong: mỗi deal một dòng: Doanh thu trước thuế, Đặt xưởng, Mua hàng, Phí vận chuyển – lắp đặt, Phát sinh có phí, Lãi gộp, Tỷ lệ, Trạng thái. Vd. "#506 [THỬ-V15-M1] … · 28.975.000 đ · — · 2.700.000 đ · — · — · 26.275.000 đ · — · Tạm tính · Thiếu 3 nguồn" (sau khi có đơn mua DM-00012).
- Chặn / lưu ý: nguồn chưa có dữ liệu ghi "—" (không phải 0); lãi gộp tạm tính in nghiêng (vd. #474: 22.010.000 − Mua hàng 7.536.000 = *14.474.000 đ*, "Thiếu 3 nguồn"). Cột Mua hàng lấy **giá trị đơn đặt**, kể cả đơn đã "Đã đóng (thiếu)" (xem "Giá trị thực nhận" trong đơn mua để biết số thật). Ô tìm có chữ mờ "Tìm dự án, khách, sale…". Có nút "Bộ lọc", "Xuất CSV".
- Đã thử: lượt 1 Đạt (#506) · lượt 2 Đạt một phần (#506 Mua hàng 2.700.000 = giá đặt DM-00012, trong khi đơn đã đóng thiếu, thực nhận 1.800.000)

### Xem hoá đơn và khoản đã thu của một deal
- Ai làm: Kế toán / Sale · Địa chỉ thử: ketoan.localhost:5174
- Đường: Kế toán → "Phải thu" → bấm tên deal (vd. "#506 …") → thẻ deal mở ra → cột trái kéo xuống khối "BÁO GIÁ · HOÁ ĐƠN" → "Mở" → hộp "Dòng hàng & báo giá" → mục "Báo giá · Đơn · Hoá đơn" bấm số hoá đơn (vd. "HD-00066"). Lối tắt: trong khối "BÁO GIÁ · HOÁ ĐƠN" ở cột trái cũng bấm thẳng được số hoá đơn.
- Điền gì: không.
- Thấy gì khi xong: trang "HOÁ ĐƠN BÁN HÀNG" (Số, Ngày, Hạn thanh toán, khách, các dòng hàng có CK, Cộng tiền hàng, Thuế, Tổng cộng, Đã thu, Còn phải thu, Bằng chữ); cuối trang mục "Khoản thu" (vd. "Chưa thu khoản nào."). Nút "← Thẻ #506", "In / Lưu PDF".
- Chặn / lưu ý: hộp "Dòng hàng & báo giá" ghi "Ghi khoản thu: mở hoá đơn." Tài khoản chỉ có CRM "Xem" thì **không có nút ghi thu** ở mục "Khoản thu". "Hạn thanh toán" của hoá đơn (mặc định +7 ngày) có thể khác hạn đợt (vd. HD-00066 21/12, đợt 16/12).
- Đã thử: lượt 1 Đạt (xem) · lượt 2 Đạt (xem; vẫn không có nút ghi thu) (#506, HD-00066)
