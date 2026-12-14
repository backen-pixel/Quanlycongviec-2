# Vòng 16: báo cáo tổng hợp

14–15/12/2026. Thử vai sau 572, 575, 576 và chạy lại chỗ hỏng vòng 15. 5 phiên, chỉ bấm giao diện. Biên bản: `pm.md`, `sale.md`, `xuong.md`, `lap-dat.md`, `ke-toan-kho.md`.

## Đếm

| Phiên | Tình huống | Đạt | Đạt một phần | Lỗi | Không thử được | Chặn việc |
|---|---|---|---|---|---|---|
| P Quản trị | 6 | 3 | 2 | 1 | 0 | 0 |
| S Sale | 6 | 1 | 3 | 2 | 0 | 0 |
| X Xưởng | 3 | 1 | 2 | 0 | 0 | 0 |
| L Lắp đặt | 3 | 2 | 1 | 0 | 0 | 0 |
| K Kế toán, Kho | 3 | 0 | 1 | 1 | 1 | 1 |
| **Cộng** | **21** | **7** | **9** | **4** | **1** | **1** |

- Chặn việc duy nhất: K3. Kế toán không ghi thu được HD-00066 vì thiếu quyền, lặp vòng 15.
- Không phiên nào gặp CSDL nghẽn (57014 / 503).

## Thay đổi mới chạy đúng chưa

| Thay đổi | Kết quả | Bằng chứng |
|---|---|---|
| 575 giao phụ trách sau | **Đúng ở lần giao đầu.** Việc trống về tay phụ trách, có chuông "Bạn có việc mới" | S1 #520, P-S1b #519 |
| 576 đổi công ty → đổi bộ việc | **Đúng.** Gỡ bộ cũ, xoá việc chưa xong (có lịch sử). Công ty mới chưa có bộ thì không sinh việc | P1, S3 #518 |
| 572 Sale đổi công ty + khôi phục | **Đúng.** Hộp bắt lý do, có dải "Đã đổi công ty · Khôi phục". Khôi phục trả phụ trách, khu vực, bộ việc; báo giá BG-00047 về "Nháp" | P1, S3, K2 |
| "Sang Deal" rơi đúng cột ở pipeline riêng | Đúng | S2 #521 |
| 566, 573, 574 áp lại: "Người lắp nhận lệnh" | **Đúng.** Có người để chọn, bỏ trống thì không lưu | S4 → Lắp đặt #12; X1 → Lắp đặt #13 |
| Bàn giao Lắp đặt từ xưởng | Đúng. Hộp đóng, không còn chữ đỏ như vòng 15; thẻ Lắp đặt tự giao Thử Lắp Đặt, chuông tới | X1, L2 lượt 2 |
| Lịch lắp, Bảng điều phối | Đúng. Thẻ mới hiện ngay, đúng ngày, giờ, người | L3 |
| 567, 568 đổi xưởng / phân loại | Đúng. Sửa thẳng bị chặn, có lý do; Sale đưa thẻ SX về được | X3, S6 |

**Chưa kiểm được:**
- 575 / 576 phía Xưởng và Lắp đặt: Phúc Đạt chưa có bộ việc Sản xuất và Lắp đặt.
- 572 với deal có **hoá đơn**: S3 chỉ có báo giá Nháp. Chưa biết Phải thu / Công nợ / Lãi gộp đổi ra sao khi đổi công ty rồi khôi phục.
- 572 trên deal đã thu tiền: câu chặn chưa thấy trên web.

## Lỗi mới

Xếp theo mức nặng.

| # | Lỗi | Mức | Ở đâu | Gợi ý sửa |
|---|---|---|---|---|
| M1 | **"Trả về Lead" làm thẻ bật ngay lại Deal.** Thẻ rơi vào cột "Chuyển Deal" của Lead, mà cột này tự chuyển sang Deal. Lịch sử ghi 2 dòng qua lại vô ích | gây phiền | S2 #521 (thử 2 lần) | Trả về cột Lead trước "Chuyển Deal" (vd. cột Lead cuối không có cờ tự chuyển), hoặc cho Sale chọn cột |
| M2 | **Đổi phụ trách lần hai không kéo việc theo.** Giao nhầm A rồi sửa sang B: việc chưa làm vẫn ở A, B không có chuông | gây phiền | P-S1b, S1 #519 | Đổi phụ trách thì hỏi "Chuyển cả việc chưa làm của người cũ?". Phương án giữ như cũ: 575 chỉ lấp việc trống (cố ý), thêm nút đổi người hàng loạt |
| M3 | **Không đổi người làm hàng loạt được.** Nhóm "Theo người" chỉ có "Xong hết". Trang "Giao việc" cắt ở 1000 việc nên không tìm ra việc của thẻ mới | gây phiền | P-S1b | Nút "Giao cả nhóm cho…"; trang Giao việc cho tìm theo số thẻ trên toàn bộ |
| M4 | **Tab Công việc và khối Báo giá không tự tải lại** sau đổi công ty / khôi phục. Có lúc hiện việc đã bị xoá, có lúc hiện "Chưa có việc nào" dù đã sinh lại | gây phiền | P1, S3 | Gọi lại tải sau khi hộp 572 / khôi phục đóng |
| M5 | **Câu chữ hộp 572 sai:** "Việc, tệp, bình luận đi theo thẻ", nhưng việc chưa xong bị xoá (576) | gây phiền | S3 | Sửa câu: "Việc chưa xong của bộ công ty cũ bị xoá; việc đã xong, tệp, bình luận giữ" |
| M6 | **Công nợ: ô QUÁ HẠN khác tổng các dòng** khi xem sau nửa đêm (778,75 tr so với 874,75 tr). Ô tổng và dòng dùng hai "hôm nay" khác nhau (giờ quốc tế / giờ Việt Nam) | gây phiền | K1 (01:48 ngày 15/12) | Ô tổng và dòng cùng tính ngày theo giờ Việt Nam |
| M7 | Lịch sử thẻ không ghi chứng từ bị huỷ / trả lại khi đổi công ty / khôi phục | nhỏ (gây phiền khi có hoá đơn) | K2 | Mỗi chứng từ một dòng: số, trạng thái cũ → mới |
| M8 | Sale không tự tạo được thẻ chưa giao. Hộp "Tạo mới" và "Chuyển người phụ trách" vẫn cho chọn "— Chưa giao —" rồi mới chặn khi lưu | gây phiền | S1 | Ẩn "— Chưa giao —" với người không có quyền; hoặc chốt luật cho Sale tạo thẻ chưa giao |
| M9 | Xưởng đổi xưởng xong thì mất quyền xem thẻ, không được báo trước | gây phiền | X3 | Câu cảnh báo trong hộp đổi xưởng |
| M10 | Nhãn tab Bộ nhiệm vụ luôn ghi "(1 bộ)", kể cả nơi "Chưa có bộ." | nhỏ | P2 | Đếm đúng theo công ty / khu vực đang xem |

## Lỗi lặp (chưa sửa từ các vòng trước)

| Lỗi | Từ vòng | Ở đâu vòng này |
|---|---|---|
| **Kế toán không ghi thu được** (cần quyền sửa CRM) — chặn việc | 15 | K3 |
| Công nợ và Kế toán hai số quá hạn khác nhau (778,75 tr và 196,3 tr): Công nợ tính theo hạn hoá đơn, Kế toán theo hạn đợt | 12–15 | K1 |
| "Người mặc định" ở Cài đặt CRM hiện pipeline Mặc định, không phải pipeline thật của công ty; không chọn được pipeline | 15 | P3 |
| Câu lỗi đổi phụ trách nằm sau hộp | 15 | S5 |
| Gợi ý @ không có người Xưởng / Lắp đặt dù họ là thành viên; gõ chữ sau @ thì danh sách mất | 15 | S5 |
| Danh sách người lắp lẫn người không làm lắp (Kế toán, Nhân sự…), đã gọn hơn: 17/28 | 15 | S4, X1 |
| Thẻ SX mới "Chưa giao" phụ trách | 13–15 | S2, S6 |
| Thẻ SX đổi mã mỗi lần đổi xưởng (#38 → #49) | 15 | X3, S6 |
| Tin "cột đầu chưa cài người mặc định" ở mỗi lệnh mới | 13 | X2 |

## Cấu hình còn thiếu (không phải lỗi code)

- Phúc Đạt chưa có bộ việc **Sản xuất** và **Lắp đặt** → xưởng, đội lắp không có danh sách việc; không kiểm được 575 / 576 ở hai phía này.
- Vạn Phú Thành chưa có bộ việc Lead / Deal (P2): đổi công ty sang đó thì thẻ không có việc.

## 572 và PR #29

- Vòng này **không thấy lỗ mới** ngoài 2 CHẶN đã biết từ soát PR #29 (C1, C2).
- S3 thấy người đổi vẫn xem được thẻ ở công ty mới, nhưng không sửa được (mất "Thao tác"). Đây là vai Theo dõi chéo đúng thiết kế.
- Lỗi M4, M5, M7 thuộc 572 / 576. Nên sửa cùng lúc sửa C1, C2, trước khi soát lại PR #29.

## Đề xuất cho vòng 17

1. Sửa M1 (Trả về Lead), M4, M5 cùng C1, C2 của PR #29.
2. Chốt luật cho M2 (đổi phụ trách có kéo việc theo không) và M8 (Sale có được tạo thẻ chưa giao): cần người có quyền.
3. Quản trị tạo bộ việc Sản xuất, Lắp đặt cho Phúc Đạt, rồi chạy lại X2, L2.
4. S3 làm lại với deal **đã có hoá đơn chưa thu** và deal **đã thu một phần**; K so Phải thu / Công nợ trước, trong, sau khi đổi.
5. Cho Thử Kế Toán quyền ghi thu (quyền riêng mới, hoặc tạm CRM "Sửa") để thử hết luồng thu HD-00066.
6. Xem lại K1 sau 07:00 sáng: ô tổng Công nợ có khớp tổng dòng không (để chắc M6 do giờ).

## Thẻ thử đã dùng

- Deal / lead: #517, #518 (BG-00047), #519, #520, #521.
- SX: #38 → #49, #48, #50.
- Lắp đặt: #10, #12, #13.
- Hoá đơn HD-00066 (#506): chỉ xem.
- #519 từng bị giao nhầm cho Thanh Ngân (tài khoản thật) lúc 17:29. P chuyển việc về Thử Sale lúc 17:47. Có thể Thanh Ngân đã nhận chuông.

## Trả lại cuối vòng

P đã trả đủ 4/4 lúc 01:55–01:57 ngày 15/12, chỉ bấm giao diện: P0, P0b-1, P0b-2, và kiểm lại #519. Chi tiết: bảng "Trả lại cuối vòng" trong `pm.md`.
