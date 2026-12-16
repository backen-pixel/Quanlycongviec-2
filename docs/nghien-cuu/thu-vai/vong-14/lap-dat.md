# Vòng 14 — Lắp đặt (L), Thử Lắp Đặt

Phiên thử vai Lắp đặt, 13/12/2026. Chrome (Browser 1), `lapdat.localhost:5174`.
Vào trang đã đăng nhập sẵn: góc phải "Thử Lắp Đặt · Đội lắp đặt" — đúng vai trong bảng.

## L3 — Ai phụ trách thẻ #6, #7, #8 của vòng 13 (chỉ xem)

**Kết quả: Đạt** (nhưng do vòng 13 giao tay, không chứng minh 573/574).

- Bước: Trang chủ → Lắp đặt – Vận chuyển → Danh sách (23:41). Bộ lọc → "Xem 2 bản ghi đã kết thúc" để thấy #6.
- Nguyên văn danh sách:
  - `[THỬ-V13-N3] Tủ áo + kệ tivi — anh Thử Mười Ba Ba #8` · Tiếp nhận · Phụ trách **Thử Lắp Đặt** · hạn 21/12/2026 · Khác
  - `[THỬ-V13-N1] Tủ bếp chữ L — anh Thử Mười Ba Một #7` · Tiếp nhận · Phụ trách **Thử Lắp Đặt** · hạn 23/12/2026 · Tủ bếp
  - `[THỬ-V13-N2] Cửa nhôm + vách tắm — chị Thử Mười Ba Hai #6` · Nghiệm thu – bàn giao · Phụ trách **Thử Lắp Đặt** · hạn 21/12/2026 · Cửa
- Ghi chú: cả ba thẻ ra "Chưa giao" lúc tạo ở vòng 13; người phụ trách hiện nay là do PM (#6), Điều phối kéo trên Bảng điều phối (#7) và Sửa tay (#8) gán. 573/574 không đổi thẻ cũ.
- Thẻ "VIỆC ĐANG MỞ 5 — chưa có thẻ mới hôm nay"; "CHƯA NHẬN 0".
- Chuông (23:42): tin mới nhất 23:27 12/12/2026 (Thử Sale nhắc #6). Chưa có tin hôm nay.

## L1 — Thẻ do S2 / X2 tạo có được giao cho Thử Lắp Đặt, có thông báo không

**Không thử được: chưa có thẻ mới.**

- Bước: tải lại Lắp đặt – Vận chuyển → Danh sách lúc 23:41, 23:46, 23:52, 23:57 (khoảng 16 phút) và mở chuông lúc 23:42, 23:57.
- Lần nào cũng: "VIỆC ĐANG MỞ 5 — chưa có thẻ mới hôm nay", "CHƯA NHẬN 0". Không thẻ `[THỬ-V14]` nào. Chuông: tin mới nhất vẫn 23:27 12/12/2026.
- Lý do (theo biên bản Xưởng): deal mới #495 `[THỬ-V14]` của Sale kẹt ở bước chốt — việc "Báo giá" đòi tệp Excel, phiên không chọn tệp được → chưa bàn giao SX, nên Sale (S2) và Xưởng (X2) chưa lập được thẻ Lắp đặt. **Cần người dùng** gắn tệp (hoặc PM tắt bắt buộc tệp) rồi chạy lại.

## L2 — Chuyển cột khi thẻ SX chưa tới cột cho phép (cũng là X3 nhờ L)

**Lỗi** (gây phiền) — chặn đúng, nhưng câu chặn vẫn nêu cột không có (chưa có thẻ mới nên thử trên thẻ V13 #7).

- Bước (23:58): Danh sách → mở `[THỬ-V13-N1] Tủ bếp chữ L — anh Thử Mười Ba Một #7` (đang Tiếp nhận; khối Lệnh lắp đặt ghi "Lắp đặt tạm · chờ xưởng bàn giao") → trên thanh Tiến trình bấm bước 2 "Lên lịch giao".
- Kết quả: thẻ **đứng yên ở Tiếp nhận** ✅. Dải đỏ nguyên văn:
  > Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất [Sản xuất #45] [THỬ-V13-N1] Tủ bếp chữ L — anh Thử Mười Ba Một đang ở "Gia công"). Chờ xưởng tới cột "Bàn giao Lắp đặt" rồi mới chuyển cột
- Vấn đề: câu chặn **y hệt vòng 12** (#5, 23:01 11/12). Pipeline Sản xuất của Phúc Đạt (biên bản Xưởng vòng 13) chỉ có Tiếp nhận lệnh → Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng → Hoàn thành – đóng gói; **không có cột "Bàn giao Lắp đặt"**. Nút "+ Bàn giao Lắp đặt" nằm ở tab Phát sinh → Hành trình deal, không phải cột. Phần "nêu đúng tên cột phải chờ" của 573 **chưa thấy hiệu lực**. Vai Lắp đặt không mở được Sản xuất nên không tự kiểm cột hiện tại; nhờ PM / Xưởng xác nhận.
- Mức: **gây phiền** (đội lắp và xưởng không biết chờ cột nào; câu đúng ở phần "đang ở Gia công").
- Đề xuất: nêu tên cột thật đã cấu hình (vd. "Chờ xưởng tới cột 'Hoàn thành – đóng gói' hoặc bấm 'Bàn giao Lắp đặt' ở thẻ Sản xuất"). Giữ như cũ: để câu hiện tại nhưng đổi chữ "cột" thành "bước".
- Thẻ không chuyển: thanh Tiến trình vẫn ở bước 1 sau khi báo chặn (chưa mở tab Lịch sử để kiểm).

## Tóm tắt

| Tình huống | Kết quả | Thẻ |
|---|---|---|
| L1 | Không thử được: chưa có thẻ mới (deal #495 kẹt tệp Excel) | — |
| L2 | Lỗi: chặn đúng, câu vẫn nêu cột "Bàn giao Lắp đặt" không có | #7 (V13) |
| L3 | Đạt: #6, #7, #8 đều Thử Lắp Đặt (giao tay ở vòng 13) | #6, #7, #8 |

Câu hỏi chính (thẻ mới có người phụ trách ngay) **chưa trả lời được** ở vai Lắp đặt. Chạy lại L1 khi Sale / Xưởng có mã thẻ Lắp đặt mới.
