# Vòng 14 — Sale (S), Thử Sale

Phiên thử vai Sale, 13/12/2026 23:4x–23:55. Chrome "Browser 1", `sale.localhost:5174`.
Vào trang đã đăng nhập sẵn: góc phải "Thử Sale · Kinh doanh" — đúng vai. Ô công ty: Công ty Nhôm Kính Phúc Đạt.

**Kết luận nhanh:** lỗi L1 **chưa hết** ở đường của Sale. Hộp Kế hoạch SX & VC/LĐ (574) có ô bắt buộc "Người lắp nhận lệnh", nhưng ô **trống, không có ai để chọn**, nên nút Lưu mờ và Sale **không tạo được thẻ Lắp đặt nào**. Không có mã thẻ Lắp đặt mới.

Thẻ dùng: deal N4 **#476** (vòng 13, SX #2 ở Metalla, chưa có Lắp đặt) và deal mới **#495** `[THỬ-V14] Anh Thử Mười Bốn - Số 14 đường Thử V14, phường Thử - 0900000141` (khách giả `[THỬ-V14] Anh Thử Mười Bốn`, SĐT 0900000141; lead #495 tạo 23:47, sang Deal ngay, chưa chốt).
Ảnh: `anh/sale-s1-n4-476-o-nguoi-trong.png`, `anh/sale-s1-495-o-nguoi-trong.png`.

## S1 — Ô "Người lắp nhận lệnh" · Lượt 1 / Kinh doanh · #476, #495 — **Lỗi (chặn việc)**

**Diễn biến:**
1. CRM → ô tìm "476" → deal `[THỬ-V13-N4] Lan can + cổng sắt — Công ty Thử Mười Ba Bốn` → Thao tác → **Kế hoạch SX & VC/LĐ**.
2. Hộp mở: khối Sản xuất "#2 … Công ty Metalla · Tiếp nhận lệnh · Chờ tiếp nhận · Hạn cột 19/12/2026"; Ngày lắp 22/12/2026; khối LẮP ĐẶT chỉ có ô "Đội lắp" = "— Xưởng chọn sau —". Nút "Lưu kế hoạch" mờ.
3. Danh sách Đội lắp: chỉ 2 dòng "— Xưởng chọn sau —" và "Công ty Nhôm Kính Phúc Đạt". Chọn Phúc Đạt → hiện thêm:
   - ô **"Người lắp nhận lệnh \*"** — **trống, danh sách không có dòng nào** (kể cả dòng trống để chọn);
   - chữ đỏ nguyên văn: **"Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước."**
   - khối "LẤY HÀNG \*" (ngày + Sáng/Chiều/giờ), ô "Ghi chú cho đội lắp".
4. Điền Lấy hàng 21/12/2026 Sáng 08:00 → nút "Lưu kế hoạch" **vẫn mờ**; bấm vào không có gì xảy ra (không thông báo, không tạo thẻ).
5. Đổi Đội lắp về "— Xưởng chọn sau —" → ô người và Lấy hàng ẩn đi. Không có đơn vị lắp thứ hai để thử "đổi đơn vị, danh sách đổi theo".
6. Đóng hộp không lưu (#476 không đổi gì).
7. Để loại trừ "do xưởng Metalla khác công ty": tạo deal mới #495, Thao tác → Kế hoạch → hộp ghi "Deal chưa chốt — chuyển sang cột thắng trước."; chọn Xưởng = Công ty Nhôm Kính Phúc Đạt, Đội lắp = Công ty Nhôm Kính Phúc Đạt → ô "Người lắp nhận lệnh \*" **cũng trống**, cùng câu đỏ. Đóng không lưu.
8. Đối chiếu: deal N1 #473 và N3 #475 đã có Lắp đặt **#7** và **#8** (vòng 13), cả hai ghi phụ trách "Thử Lắp Đặt", đơn vị Công ty Nhôm Kính Phúc Đạt. Tức đơn vị **có** người làm Lắp đặt, nhưng danh sách 574 không hiện ai.

**Kết cục:** Lỗi. Ô bắt buộc có, chặn lưu khi trống — **đúng**; nhưng danh sách người rỗng nên không lập được Lắp đặt từ deal. Đường này trước 574 còn lập được thẻ (dù "Chưa giao"), giờ bị chặn hẳn.
**Chức năng dùng:** CRM tìm thẻ, Thao tác → Kế hoạch SX & VC/LĐ, tạo lead / khách / Sang Deal.
**Hướng dẫn "?":** không mở (câu đỏ đã nói rõ việc cần làm).
**Chưa giải được:** danh sách "Người lắp nhận lệnh" rỗng — **chặn việc**. Đoán (chưa kiểm, không đọc mã): danh sách lọc theo quyền Lắp đặt mà Thử Lắp Đặt chưa được tính (vai đổi tạm / trả vai 13/12?), hoặc Sale không đọc được danh sách nhân viên đơn vị lắp. Cần soi bằng vai quản trị.
**Đề xuất:** khi danh sách rỗng, câu đỏ nêu tên người đang làm Lắp đặt ở đơn vị (nếu có) để biết lệch ở đâu; giữ như cũ là được nếu sửa danh sách.
**Trao đổi:** bình luận #476 23:53 (xem dưới).

## S2 — Chọn người, lưu, xem thẻ Lắp đặt mới · Lượt 1 / Kinh doanh — **Không thử được**

Không có ai để chọn (S1), nút Lưu mờ → không tạo được thẻ Lắp đặt. **Không có mã thẻ Lắp đặt mới.**
Thử mở đường khác: đưa deal mới #495 tới "Đã ký hợp đồng" để bàn giao SX (cũng để Xưởng có thẻ SX mới cho X1–X2). Bấm bước "Đã ký hợp đồng" → hộp "Còn thiếu: 6 việc bắt buộc chưa xong… · Chưa có báo giá · Chưa thu tiền cọc (đã thu 0 đ)" → "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn": Báo giá (Cần minh chứng, Cần tệp: Excel), Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Hình ảnh thực tế (Cần điền form), Bản vẽ 3D. Ghi kết quả cho Báo giá → chặn nguyên văn: **"Việc "Báo giá" cần tệp minh chứng loại: Excel — tải tệp đúng loại rồi mới đánh dấu xong"**. Phiên không chọn tệp được → **cần người dùng** gắn tệp Excel (hoặc PM tắt bắt buộc tệp). Dừng; #495 vẫn ở "Deal mới".

**@Thử Lắp Đặt:** ô @ trong bình luận #476 chỉ gợi ý "Tất cả — người phụ trách và người tham gia" và "Nguyễn Quản Trị"; gõ "@Thử L" không ra gì (lặp vòng 13). Đã bình luận 23:53 @Nguyễn Quản Trị, ghi chữ "Gửi cả Thử Lắp Đặt", nội dung: ô người trống ở #476 và #495, chưa có thẻ Lắp đặt mới, nhờ kiểm danh sách 574. Mức: **gây phiền** (Sale không @ được đội lắp trên deal của mình).

## S3 — Sale có thấy SĐT / email người lắp không · Lượt 1 / Kinh doanh — **Không thử được**

Danh sách trống nên không thấy tên, SĐT hay email nào. Thử lại sau khi sửa S1.

## Việc khác

- Lỡ bấm nhầm vào Hệ thống → Phân quyền & Vai trò (khi tìm mục CRM): chỉ xem, không đổi gì. Thử Sale **xem được** trang ma trận quyền (có dòng "Chỉ quản trị hệ sinh thái mới sửa được ma trận quyền") — *nhỏ*, ghi để PM biết.
- Ô tìm trên cùng ở trang chủ: gõ "#476" + Enter → mở **Quản lý Hồ sơ Nhân sự** với ô tìm "#476" (không ra deal) — *nhỏ*.
- Xưởng (xuong.md 23:44) cần một deal `[THỬ-V14]` đã bàn giao SX ở Phúc Đạt: **chưa làm được** vì cổng tệp Excel ở trên. #495 sẵn để dùng khi có tệp.
