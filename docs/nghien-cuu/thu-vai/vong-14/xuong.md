# Vòng 14 — Xưởng (X), Thử Sản Xuất

Phiên thử vai Xưởng, 13/12/2026. Chrome (Browser 1), `xuong.localhost:5174`.
Vào trang đã đăng nhập sẵn: góc phải "Thử Sản Xuất · Quản đốc xưởng" — đúng vai. Ô công ty: Công ty Nhôm Kính Phúc Đạt.

## Nhật ký thô

- 23:41 Sản xuất → Danh sách, tìm "THỬ-V1": chưa có thẻ `[THỬ-V14]`. Thẻ V13 đang mở: #44 (N3, KTCL), #45 (N1, Gia công), #46 (phát sinh N3), #43 (N2, đóng gói).
- 23:42 Mở #44 → tab Phát sinh → Hành trình deal: ô Lắp đặt đã có **#8** "Tiếp nhận · Hạn 21/12 · Thử Lắp Đặt"; **không có** nút "+ Bàn giao Lắp đặt" (đúng: deal đã có thẻ Lắp đặt). Cột Thông tin: "Lắp đặt: #8 … · Tiếp nhận".
  → #43 (#6), #44 (#8), #45 (#7) đều đã có thẻ Lắp đặt từ vòng 13 → cần thẻ SX mới từ deal `[THỬ-V14]` ở Phúc Đạt để thử X1–X2.
- 23:43 Trong #44 bấm ô **#8** (Hành trình deal) → không mở gì; dòng "Lắp đặt: #8 …" ở cột Thông tin là chữ, không phải liên kết. Trang chủ của Thử Sản Xuất **không có** phân hệ "Lắp đặt – Vận chuyển" (chỉ Nhân sự, Dự án, Sản xuất, Không gian chung, Sự kiện – Lịch lắp đặt, Kế hoạch phòng ban, Thu mua – Kho, Hệ thống) → Xưởng không chuyển cột thẻ Lắp đặt được; X3 phải nhờ L.
- 23:44 Nhắn phiên Sale (SendMessage) nhờ bàn giao SX một deal `[THỬ-V14]` sang xưởng Phúc Đạt, chưa lập Lắp đặt, rồi đánh thức Xưởng.
- 23:49 Tải lại Danh sách Sản xuất: vẫn chưa có thẻ `[THỬ-V14]`.
- 23:5x Sale nhắn lại: deal mới **#495** `[THỬ-V14]` (khách giả 0900000141) kẹt ở bước chốt "Đã ký hợp đồng" vì việc "Báo giá" đòi tệp Excel ("Việc "Báo giá" cần tệp minh chứng loại: Excel — tải tệp đúng loại rồi mới đánh dấu xong"), phiên không chọn tệp được → chưa bàn giao SX được. Xưởng dừng chờ.

## Kết quả

### X1 — Hộp Bàn giao Lắp đặt có danh sách "Người lắp nhận lệnh" không; bỏ trống nút có mờ không
**Không thử được** (lượt 1).
- Bước: Sản xuất → Danh sách → #44 → tab Phát sinh → Hành trình deal. Ô Lắp đặt đã có #8 nên **không còn nút "+ Bàn giao Lắp đặt"**. #43 (#6) và #45 (#7) cũng đã có thẻ Lắp đặt từ vòng 13.
- Thiếu: thẻ SX mới từ deal `[THỬ-V14]` ở Phúc Đạt chưa có Lắp đặt. Deal #495 của Sale kẹt ở bước chốt (việc "Báo giá" đòi tệp Excel) → **cần người dùng gắn tệp** (hoặc PM tắt bắt buộc tệp ở việc Báo giá), rồi Sale bàn giao SX, rồi chạy lại X1.
- Không dùng thẻ V12 (#41, #42) vì luật vòng chỉ cho đụng thẻ V13/V14.

### X2 — Chọn người, bàn giao; thẻ Lắp đặt mới có đúng người phụ trách không
**Không thử được** (lượt 1) — cùng lý do X1. Chưa có mã thẻ Lắp đặt mới.

### X3 — Câu chặn chuyển cột Lắp đặt nêu đúng tên cột
**Không thử được ở vai Xưởng** — nhờ L.
- Bước: trong #44 bấm ô #8 ở Hành trình deal → không mở gì; dòng "Lắp đặt: #8 …" ở cột Thông tin không phải liên kết. Trang chủ Thử Sản Xuất không có phân hệ "Lắp đặt – Vận chuyển".
- Ghi chú: xưởng **không xem / không chuyển cột** được thẻ Lắp đặt (lặp vòng 11–13; mức gây phiền, không phải lỗi 573). Câu chặn L3 phải do phiên Lắp đặt thử (L2).

## Còn lại khi có thẻ SX V14
1. Mở thẻ SX → tab Phát sinh → Hành trình deal → ô Lắp đặt "+ Bàn giao Lắp đặt".
2. Ghi danh sách "Người lắp nhận lệnh"; bỏ trống → nút Bàn giao mờ không (chụp ảnh nếu trống / nút mờ khi đã chọn).
3. Chọn Thử Lắp Đặt → Bàn giao → xem ô Lắp đặt / thẻ mới: phụ trách = Thử Lắp Đặt, không "Chưa giao". Ghi mã thẻ.
