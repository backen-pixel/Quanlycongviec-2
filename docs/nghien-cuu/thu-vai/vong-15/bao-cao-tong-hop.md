# Vòng 15: báo cáo tổng hợp

14/12/2026. 6 phiên, mỗi phiên chạy tình huống mới hai lượt và viết đường thao tác. Hướng dẫn ở `HUONG-DAN.md`, nhật ký điều phối ở `ghi-chu-pm.md`.
Đầu ra chính: **`DUONG-THAO-TAC.md`**, gồm 87 đường thao tác đã bấm thật, chia theo 10 mục.

## Kết quả

| Phiên | Tình huống | Đạt | Đạt một phần | Lỗi | Không thử được | Biên bản |
|---|---|---|---|---|---|---|
| P – Hệ thống, Dự án | 7 | 5 | 2 | 0 | 0 | `pm.md` |
| S – CRM | 7 | 1 | 3 | 3 | 0 | `sale.md` |
| X – Sản xuất | 6 | 3 | 2 | 1 | 0 | `xuong.md` |
| L – Lắp đặt | 5 | 1 | 2 | 1 | 1 | `lap-dat.md` |
| K – Kế toán, Thu mua, Kho | 6 | 1 | 3 | 1 | 1 | `ke-toan-kho.md` |
| H – Nhân sự, Chung | 7 | 3 | 3 | 0 | 1 | `nhan-su.md` |
| **Cộng** | **38** | **14** | **15** | **6** | **3** | |

## Chỗ hỏng chính

1. **Lập thẻ Lắp đặt có người nhận lệnh (S5, X4, L5, chặn việc).**
   - Ô "Người lắp nhận lệnh" trống ở hai đường:
     - deal → Kế hoạch SX & VC/LĐ;
     - thẻ SX → Bàn giao Lắp đặt.
   - Câu chặn Lắp đặt vẫn là câu cũ của 279.
   - Gốc:
     - Lần áp lúc 10:14 không vào CSDL của API. Log báo thiếu hàm của 572.
     - Sau lần áp lại vẫn như cũ. **Đã xác nhận (so thân hàm trên CSDL dev):** lúc áp đã chạy cả `*_rollback.sql`, file rollback gỡ 566, 573, 574 (565, 567, 568, 572, 575 còn nguyên).
   - **Đã áp lại 566, 573, 574 (chỉ file chính) cuối ngày 14/12.** Kiểm lại: 15/15 hàm đúng bản mới; `la_nguoi_lap` của Thử Lắp Đặt = true (vai doi_lap đang hiệu lực).
   - Lượt 3 (sau áp lại): L5 Đạt; S5 lập được Lắp đặt nhưng ô người liệt kê cả Kinh doanh và tự chọn người đầu bảng chữ cái; hộp Bàn giao vẫn mở khi SX đã bàn giao.
   - **Sửa thêm: 577** (`la_nguoi_lap` lọc theo `ldvc.chuyen_buoc`, SIẾT), hai hộp có dòng trống + câu nhắc, hộp Bàn giao chặn khi đã bàn giao. Áp 577 lên dev 14/12: Phúc Đạt còn 17 người lắp, không còn vai Kinh doanh.
   - **Lượt 4: S5 Đạt** (deal #508 → Lắp đặt #10; câu nhắc thấy trên #512). **X4 Đạt** (SX #35 → Lắp đặt #11, phụ trách Thử Lắp Đặt).
   - Còn lại (nhỏ): danh sách 17 người gồm cả vai Nhân viên (kế toán, nhân sự…) vì vai Nhân viên có sẵn `ldvc.chuyen_buoc`. Muốn gọn hơn thì sửa quyền vai Nhân viên ở Phúc Đạt (cấu hình), hoặc đặt người mặc định cho đội lắp.
   - K2 có thể cũng do 566 bị gỡ, cần thử lại.
2. **S4 – Kinh doanh không đổi được phụ trách sang người khác.**
   - Hệ thống báo: "Vị trí mới nằm ngoài phạm vi của bạn".
   - Câu lỗi bị hộp che, người dùng tưởng máy chủ treo.
   - Cần chốt luật. Lỗi giao diện thì sửa nhỏ: báo lỗi ngay trong hộp.
3. **S7 – @ nhắc Xưởng / Lắp đặt trên deal:** vẫn không gợi ý được (lặp từ vòng 11).
4. **K2 – Công nợ quá hạn:** 778,75 tr ở Công nợ, 196,3 tr ở Kế toán (lặp vòng 13).
5. **K1 – Kế toán chưa tự ghi thu được.** Quyền tạm chỉ có CRM "Xem". Cần chốt luật ai ghi thu (phiếu trình 2.2).
6. **P4 – "Người mặc định" ở cài đặt CRM** hiện cột của pipeline "Mặc định", không phải cột của Phúc Đạt.

## Đã chạy đúng (đáng ghi)

- Lead trùng SĐT với khách cũ: báo trùng khi khách có thẻ đang mở; gắn khách cũ vào lead mới được (S2).
- Deal thua → mở lại → lịch sử ghi đủ; báo cáo không đếm thua (S3).
- KTCL không đạt → quay lại Gia công, có hỏi lý do và ghi lịch sử (X2).
- Yêu cầu vật tư sang Thu mua, đặt hàng (X3, K4).
- Huỷ đơn mua đã gửi NCC (K6):
  - yêu cầu vật tư chuyển "Tạm dừng", xưởng bấm "Mua tiếp" thì về lại;
  - Thu mua không thấy dòng Tạm dừng.
- Tổng quan dự án đọc đúng hành trình M1 (P6 lượt 2), khi CSDL hết nghẽn.

## Môi trường

- CSDL dev nghẽn lúc 10:15–10:50 khi 6 phiên chạy cùng lúc:
  - lỗi 57014 statement timeout, 503 sau 9–37 giây;
  - các trang Tổng quan dự án quá giờ.
  - Giảm tải bằng cách chạy so le thì đỡ.
- Bốn phiên dừng giữa chừng vì token Claude hết hạn (401). Đánh thức lại thì chạy tiếp.
- Chrome của phiên thử không chọn được tệp. P0b tạm bỏ "Cần tệp".

## Thay đổi tạm

P0 (quyền tạm Thử Kế Toán) và P0b (bỏ "Cần tệp: Excel" ở Báo giá, bỏ "Bắt buộc" ở Ảnh hiện trạng): phiên P trả cuối vòng. Xem cột "Đã trả" trong `ghi-chu-pm.md`.

## Việc tiếp

- ~~Sửa 573/574 trên CSDL dev, chạy lại S5, X4, L5~~: xong (áp lại + 577, lượt 4 Đạt).
  - Chạy lại L2 khi SX #44 đã bàn giao.
- Sửa nhỏ: hộp "Chuyển người phụ trách" báo lỗi trong hộp.
- Chốt luật (trình anh Hùng):
  - Sale có được giao deal cho người ngoài phạm vi không (S4);
  - Kế toán có tự ghi thu không (K1).
- Sửa lỗi lặp: @ nhắc Xưởng / Lắp đặt (S7); Công nợ quá hạn đếm lệch (K2); P4 người mặc định.
