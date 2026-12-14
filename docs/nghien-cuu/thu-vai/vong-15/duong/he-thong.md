# Đường thao tác · Hệ thống (Phân quyền, Nhật ký, Thùng rác, Quy trình) và Marketing

Phiên P vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị". Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Cách đổi phân hệ: bấm ô "PHÂN HỆ" trên cùng menu trái → chọn tên phân hệ trong danh sách.

### Xem quyền của một vai trò
- Ai làm: quản trị (vai thường cần quyền sửa cơ cấu / quản trị) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Phân quyền & Vai trò" → cột trái bấm thẻ vai (vd. "Kinh doanh") → khung "MA TRẬN PHÂN QUYỀN CHI TIẾT" → bấm chip nhóm (vd. "CRM 9")
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Thiết lập quyền: Kinh doanh"; dòng "Phân hệ: CRM — Kinh doanh · 8 / 9 kích hoạt"; mỗi quyền có công tắc hoặc ô "Phạm vi" (Không cấp · Mình phụ trách · Mình tham gia + nhóm mình quản lý · Khu vực mình · Cả phòng ban · Toàn công ty)
- Chặn / lưu ý: 14 nhóm vai (Chung 5, Nhân sự 1, CRM 2, Sản xuất 2, Lắp đặt – VC 2, Thu mua – Kho 2). **Không có vai Kế toán.** Vai mặc định không xoá được.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (vai Kinh doanh)

### Cấp thêm một quyền cho cả vai trò
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: như "Xem quyền của một vai trò" → bật công tắc quyền (vd. "Quản lý hàng hoá") hoặc đổi ô "Phạm vi" → thanh dưới màn hình hiện → nút "Lưu thiết lập quyền hạn"
- Điền gì: chọn quyền / phạm vi
- Thấy gì khi xong: thanh dưới "Đã phát hiện 1 thay đổi chưa lưu đối với nhóm "Kinh doanh"." với hai nút "Huỷ thay đổi" và "Lưu thiết lập quyền hạn"
- Chặn / lưu ý: vòng thử **chỉ đi tới thanh này rồi bấm "Huỷ thay đổi"** (không lưu); công tắc trở về như cũ. Đổi vai áp cho mọi người mang vai đó (vd. Kinh doanh 14 người).
- Đã thử: lượt 1 Đạt (tới bước Huỷ) · lượt 2 Đạt (tới bước Huỷ, 11:12)

### Cấp quyền riêng cho một người (thêm / bớt so với vai)
- Ai làm: quản trị (vai thường cần quyền sửa hồ sơ) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Nhân sự" → menu trái "Danh sách nhân viên" → ô tìm gõ tên → bấm **vào chữ tên** người đó (bấm chỗ khác trên dòng chỉ mở khung "Xem nhanh hồ sơ" bên phải) → trang hồ sơ → tab "Quyền truy cập" → khung "Quyền riêng của người này" → nút "Thêm / bớt quyền" → hộp "Quyền riêng — <tên>" → bấm nhóm (vd. "Thu mua – Kho") → "Bật cả nhóm" hoặc bật từng công tắc / đổi "Phạm vi" → nút "Lưu quyền riêng"
- Điền gì: vd. Thử Kế Toán: Thu mua – Kho "Bật cả nhóm"; CRM "Xem" và "Xem giá trị tiền" phạm vi "Toàn công ty"
- Thấy gì khi xong: nhóm có nhãn "6 riêng" / "2 riêng"; sau khi lưu, khung "Quyền riêng của người này" hiện chip xanh "+ Xem", "+ Xem kho", "+ Lập đơn mua"…; nhật ký bên phải hồ sơ thêm dòng "Thêm quyen_rieng" giờ lưu
- Chặn / lưu ý: ô tìm danh sách **không tìm theo mã NV** (gõ "NV08293" không lọc), phải gõ tên. Bỏ hết quyền riêng: mở lại hộp → nút "Về đúng vai trò" (góc phải dòng "Quyền của người này", chỉ hiện khi có điều chỉnh riêng) → "Lưu quyền riêng" → còn "Không có — đúng theo vai trò."
- Đã thử: lượt 1 Đạt (Thử Kế Toán, 10:06) · lượt 2 Đạt (trả quyền 11:53 bằng "Về đúng vai trò"; sửa đường: phải bấm vào chữ tên)

### Xem nhật ký: ai làm gì, lúc nào
- Ai làm: quản trị (vai thường cần quyền "Xem nhật ký kiểm toán") · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Nhật ký truy cập" → trang "Nhật ký kiểm toán & truy cập" → chọn tab "Thay đổi dữ liệu" (hoặc "Tất cả", "Đăng nhập", "Đăng nhập sai", "Xem thông tin riêng") → lướt cột "NGƯỜI THỰC HIỆN" → số trang dưới cùng để xem trang sau
- Điền gì: không
- Thấy gì khi xong: bảng 5 cột "THỜI ĐIỂM · HÀNH ĐỘNG · NGƯỜI THỰC HIỆN · ĐỐI TƯỢNG · LÝ DO / CHI TIẾT", 30 dòng mỗi trang; vd. "10:08 14/12/2026 · Đổi tiêu đề: [THỬ-V15-M3] Vách kính văn phòng… · Thử Sale"
- Chặn / lưu ý: **không có ô tìm, không lọc theo người hay ngày** — phải đọc lướt. Tab "Tất cả" đầy dòng "Xem thông tin riêng" (mỗi lần mở thẻ có tiền); dùng tab "Thay đổi dữ liệu" để thấy thay đổi thật. Cột "ĐỐI TƯỢNG" thường để "—" với thẻ CRM.
- Đã thử: lượt 1 Đạt một phần (tìm thấy Thử Sale bằng mắt) · lượt 2 Đạt một phần (11:12, thấy Thử Sale 11:11 "Tự chuyển sang Khách hàng…"; nhiều dòng "Hệ thống · Cập nhật" không chi tiết)

### Xoá một thẻ CRM (vào Thùng rác)
- Ai làm: quản trị (Sale xoá được thẻ của mình) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "CRM — Kinh doanh" → mở thẻ → nút "Thao tác" (góc trên phải) → vòng tròn mở ra → "Xoá thẻ" → hộp "Xoá thẻ" → ô "Lý do xoá *" → nút "Xoá thẻ"
- Điền gì: Lý do xoá: "[THỬ-V15-P] P3 thử xoá rồi khôi phục từ Thùng rác"
- Thấy gì khi xong: khung thẻ đóng; thẻ biến khỏi danh sách CRM; ở Thùng rác hiện dòng "#507 [THỬ-V15-P] P3 thử thùng rác — anh Thử Mười Lăm Chín — 0900000159 · Mới · Nguyễn Quản Trị · CRM — Kinh doanh · 10:22 14/12/2026 · Nguyễn Quản Trị · <lý do>"
- Chặn / lưu ý: hộp ghi rõ "Thẻ bị ẩn khỏi Kanban, danh sách, tìm kiếm và báo cáo; dữ liệu vẫn giữ. Quản trị hệ sinh thái mở lại bằng link và khôi phục được." Có ô "Chặn SĐT" — **để trống** khi thử. Không có thông báo "Đã xoá".
- Đã thử: lượt 1 Đạt (#507) · lượt 2 Đạt (#507, 11:13; số "Thẻ đang mở" 456 → 455)

### Khôi phục thẻ từ Thùng rác
- Ai làm: quản trị HST · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Thùng rác" → (lọc tab "Tất cả" / "CRM" / "Sản xuất" / "Lắp đặt – VC", hoặc ô "Tên, số thẻ, lý do xoá") → dòng thẻ → nút "Khôi phục"
- Điền gì: không
- Thấy gì khi xong: dòng chữ xanh "Đã khôi phục #507 [THỬ-V15-P] P3 thử thùng rác — anh Thử Mười Lăm Chín — 0900000159", dòng biến khỏi bảng; thẻ về đúng giai đoạn cũ
- Chặn / lưu ý: không hỏi lại trước khi khôi phục. Khi máy chủ chậm, lần bấm đầu báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." — bấm lại. Dòng báo lỗi đẩy bảng xuống, nhìn kỹ hàng trước khi bấm.
- Đã thử: lượt 1 Đạt (#507, lần 2 mới được do máy chủ bận) · lượt 2 Đạt (#507, lần đầu được)

### Vào trang Mạng xã hội (chỉ xem)
- Ai làm: quản trị (vai Marketing) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Marketing" → menu trái "Mạng xã hội" (dưới "KÊNH"), hoặc nút "Mạng xã hội" góc trên trang Marketing
- Điền gì: không
- Thấy gì khi xong: trang "Mạng xã hội" với nút "Facebook", "Zalo" và các tab "Nhắn tin", "Danh bạ", "Tự động", "Cài đặt"; ô "Tìm tên, số điện thoại", nút "Lọc hội thoại"; khung phải "Chọn một hội thoại để đọc và trả lời khách."
- Chặn / lưu ý: **chỉ xem đường vào.** Trang chứa hội thoại khách thật — vòng thử không mở hội thoại, không kết nối, không gửi.
- Đã thử: lượt 1 Đạt (đường vào) · lượt 2 Đạt

### Xem một quy trình liên phân hệ (không phát hành)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Quy trình liên module" → trang "Quy trình liên mục" → bấm thẻ quy trình (vd. thẻ "1 · Nháp · CRM — Kinh doanh → Marketing") → canvas mở ra → xem xong bấm mũi tên trái cạnh tên quy trình
- Điền gì: không
- Thấy gì khi xong: dòng "Bản nháp · Đã lưu nháp 14:20"; các nút trên canvas ("Marketing", "CRM — Kinh doanh" kèm danh sách cột, "Điều kiện"); bảng trái "MODULE" (7 phân hệ) và "LOGIC & GHI CHÚ" (Điều kiện, Duyệt, Thông báo, Chờ / hẹn giờ); góc phải "Kiểm tra", "Phát hành"
- Chặn / lưu ý: **không bấm "Phát hành"**, không kéo nút (canvas tự lưu nháp). Trang danh sách còn khu "Khối" và "Danh mục mục" (cột có sẵn của từng phân hệ). Máy chủ chậm thì canvas để xám, chờ hoặc mở lại.
- Đã thử: lượt 1 Đạt (lần 2 mới tải) · lượt 2 Đạt (11:14, tải ngay)
