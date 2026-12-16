# Đường thao tác · Cài đặt CRM / Sản xuất / Lắp đặt

Phiên P vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị". Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Ba trang cài đặt cùng một khuôn: hàng tab trên cùng ("Pipeline & nhiệm vụ", "5 giai đoạn", "Hạn xử lý", "Người mặc định", "Trường", "Nhãn", "KPI", "Phát sinh"…), nhãn "Toàn hệ sinh thái" cạnh tiêu đề (đổi ở đây áp cho cả HST).

### Mở trang Cài đặt CRM
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "CRM — Kinh doanh" → menu trái, cuộn xuống mục "CÀI ĐẶT" → "Cài đặt CRM" (từ phân hệ "Dự án" cũng có "Cài đặt CRM" ở menu trái)
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Cài đặt CRM — Kinh doanh", tab "Pipeline & nhiệm vụ · 5 giai đoạn · Nguồn lead · Hạn xử lý · Người mặc định · Lý do thua · Trường · Nhãn · KPI · Số chặn · Phát sinh"
- Chặn / lưu ý: —
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem pipeline (các cột Kanban) của một công ty
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Cài đặt CRM → tab "Pipeline & nhiệm vụ" → nút con "Pipeline & giai đoạn" → ô "Công ty" chọn "Công ty Nhôm Kính Phúc Đạt · riêng"
- Điền gì: không
- Thấy gì khi xong: dòng "Pipeline riêng: Phúc Đạt"; hiện thêm nút "Sao chép pipeline", "Chọn pipeline cho công ty", "Xoá pipeline này" (đỏ); khung "Điều kiện trước khi thành Deal" (đang tick "Khách có SĐT", "Có khu vực")
- Chặn / lưu ý: **không bấm "Xoá pipeline này"**. Ô "Công ty" để "Mặc định" là pipeline dùng chung. Sửa cột: nút "Sửa giai đoạn" (chỉ xem, không thử).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem / sửa bộ nhiệm vụ của deal (mẫu việc tự sinh theo giai đoạn)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Cài đặt CRM → tab "Pipeline & nhiệm vụ" → nút con "Bộ nhiệm vụ" → ô "Công ty" chọn "Công ty Nhôm Kính Phúc Đạt" → (ô "Khu vực" để "Cả công ty") → tab "Bộ Deal & Khách hàng (1 bộ)" → bộ "Phúc Đạt — Deal" → cuộn tới giai đoạn (vd. "Báo giá") → dòng việc (vd. "Báo giá") → bút chì "Sửa mẫu việc"
- Điền gì: (P0b) "Loại tệp minh chứng bắt buộc": bỏ chọn "Excel" → "Lưu mẫu"
- Thấy gì khi xong: dòng việc mất chip "Cần tệp: Excel", còn "Ưu tiên cao · Chặn chuyển · Cần minh chứng · Úp báo giá · Không hạn · Người phụ trách"
- Chặn / lưu ý: ô "Công ty" mặc định "Dùng chung" → "Chưa có bộ."; phải chọn công ty mới thấy bộ của Phúc Đạt (dòng "Pipeline: Phúc Đạt · ưu tiên: công ty → khu vực → loại → dùng chung"). "Lưu mẫu" không báo "Đã lưu"; hộp đóng là xong. Thay đổi là cấu hình thật — vòng thử ghi vào bảng trả lại.
- Đã thử: lượt 1 Đạt (P0b, 10:09) · lượt 2 Đạt phần đi tới dòng việc (11:15, chip "Cần tệp" vẫn mất); bước sửa Đạt khi trả (11:51, chọn lại "Excel", chip hiện lại)

### Bỏ "Bắt buộc" một ô trong phiếu của việc (vd. ô ảnh)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: như trên → giai đoạn "Đã Khảo sát" → việc "Hình ảnh thực tế" (chip "Phiếu khảo sát · 24 trường") → bút chì → cuộn tới "Form điền khi làm việc" → trường 6 "Ảnh hiện trạng" (kiểu "Tệp / ảnh") → bỏ tick "Bắt buộc" → "Lưu mẫu"
- Điền gì: không
- Thấy gì khi xong: mở lại hộp, ô "Bắt buộc" của trường 6 trống
- Chặn / lưu ý: muốn tìm nhanh trường ảnh: nhìn cột kiểu "Tệp / ảnh". Vòng thử ghi vào bảng trả lại.
- Đã thử: lượt 1 Đạt (P0b, 10:10) · lượt 2 Đạt (trả 11:52, tick lại, mở lại kiểm có dấu)

### Xem người mặc định theo giai đoạn (CRM)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Cài đặt CRM → tab "Người mặc định"
- Điền gì: không (chỉ xem)
- Thấy gì khi xong: khung "Người mặc định theo giai đoạn", chữ "Áp dụng cho Công ty Nhôm Kính Phúc Đạt. Thẻ chuyển vào giai đoạn mà chưa có người phụ trách sẽ giao cho người đầu tiên…"; mỗi giai đoạn một ô "Chọn người phụ trách…"; nút "Lưu người mặc định"
- Chặn / lưu ý: **danh sách giai đoạn là của pipeline Mặc định** (Tiếp nhận, Tư vấn – khảo sát, Chuyển Deal, Lead không phù hợp, Thiết kế – báo giá, Chốt hợp đồng, Thua / huỷ, Khách mới, Chăm sóc sau bán), **không phải cột thật của Phúc Đạt** (Mới, Liên hệ không trả lời, Cold, Warm, Hot, Chuyển Deal, Deal mới, Đã Khảo sát, Báo giá…). Ghi Lỗi ở biên bản P4. Công ty theo ô công ty trên đầu trang.
- Đã thử: lượt 1 Đạt một phần (xem được, không khớp cột) · lượt 2 Đạt một phần (11:16, vẫn cột pipeline Mặc định)

### Mở trang Cài đặt Sản xuất, xem bộ nhiệm vụ và người mặc định
- Ai làm: quản trị (Quản đốc xưởng nếu có quyền cấu hình) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Sản xuất" → menu trái "Cài đặt Sản xuất" → tab "Pipeline & nhiệm vụ" → "Bộ nhiệm vụ" → ô "Công ty" chọn "Công ty Nhôm Kính Phúc Đạt"; tab "Người mặc định" để xem người theo cột
- Điền gì: không
- Thấy gì khi xong: tab "Pipeline & nhiệm vụ · 5 giai đoạn · Hạn xử lý · Người mặc định · Trường · Nhãn · KPI · Phát sinh · Bàn giao & đồng bộ · Thành viên dự án". Bộ nhiệm vụ Phúc Đạt: "Pipeline: Mặc định…", "Chưa có bộ." Người mặc định: 6 cột (Tiếp nhận lệnh, Bóc tách kỹ thuật, Gia công, Kiểm tra chất lượng, Hoàn thành – đóng gói, Huỷ lệnh), tất cả "Chọn người phụ trách…" (trống)
- Chặn / lưu ý: ô "Phân loại" (Tủ bếp, Cửa, Cánh kính, Khác) chọn bộ theo loại hàng.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem cổng giao hàng và "Deal sang" (Lắp đặt)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Lắp đặt – Vận chuyển" → menu trái "Cài đặt Lắp đặt – Vận chuyển" → tab "Bàn giao & đồng bộ"
- Điền gì: không (chỉ xem)
- Thấy gì khi xong: 5 dòng cột (Tiếp nhận "Bắt đầu", Lên lịch giao, Vận chuyển, Lắp đặt, Nghiệm thu – bàn giao "Hoàn thành"), mỗi dòng nút "Cổng giao hàng", "Đóng hết việc", ô "Deal sang"; nút "Lưu"
- Chặn / lưu ý: ngày 14/12 **không cột nào bật "Cổng giao hàng"**, mọi "Deal sang" là "— không —" → thẻ Lắp đặt không bị chặn vì chưa thu tiền. Ô "Deal sang" trộn giai đoạn của nhiều pipeline (vd. "Deal: Chốt hợp đồng" và "Deal: ĐÃ KÝ HỢP ĐỒNG").
- Đã thử: lượt 1 Đạt · lượt 2 Đạt
