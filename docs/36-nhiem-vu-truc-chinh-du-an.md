# 36 — Danh sách nhiệm vụ: trục chính dự án và công cụ điều khiển của PM

Lập 15/12/2026 theo lời pkmax-bit giao trong ngày. **Trạng thái: [đề xuất]**, chưa ai duyệt. Đây là danh sách việc, chưa phải đặc tả.
Phần Dự án thay đổi cách chạy nên trước khi viết mã cần đặc tả 6 mục được anh Hùng duyệt (`CLAUDE.md` 2.1).
Bản vẽ thử đi kèm: `design/prototype-truc-chinh-du-an.html` (dữ liệu mẫu).

Cột "Tình trạng": **Xong bản thử** = đã có trong bản vẽ thử, chưa có trong phần mềm · **Chưa làm** · **Cần kiểm** = phần mềm có thể đã có một phần, chưa đối chiếu.

## A. Trục chính của dự án

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| A1 | Trục chính 10 chặng: Cọc (CRM) → Thiết kế → Đàm phán → Hợp đồng → Chốt bản vẽ với khách → Sản xuất → Chờ giao → Đang lắp → Chờ thu tiền → Hoàn thành | Trang dự án hiện đúng 10 chặng, thay 7 chặng hiện tại (`frontend/src/lib/duAn.js` CHANG7) | Xong bản thử |
| A2 | Mỗi chặng có điều kiện để qua | Có bảng điều kiện từng chặng được anh chốt; thiếu điều kiện thì không qua chặng (chặn ở SQL) | Xong bản thử, điều kiện là đề xuất |
| A3 | Chặng Thiết kế cho tuỳ chỉnh hạn theo từng dự án | Đổi hạn thiết kế phải ghi lý do; hạn gốc lắp không đổi | Chưa làm |
| A4 | Đổi "Kế toán" thành "Công nợ (thu tiền)" trong quy trình | Mọi chỗ trên trục và trang dự án ghi "Công nợ (thu tiền)" | Xong bản thử |

## B. Bốn luồng chạy song song

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| B1 | Trình bày 4 luồng dưới trục chính: Hứa (CRM) · Thực hiện hứa (ERP) · Tài chính / Công nợ · Mua hàng | Mỗi chặng thấy việc của từng luồng | Xong bản thử |
| B2 | Cọc thì sinh việc cho tài chính | Ghi nhận cọc → tự có việc cho kế toán (tên việc chờ chốt) | Xong bản thử (tên việc là đề xuất) |
| B3 | Đàm phán, hợp đồng thì sinh việc cho kế toán | Tới hai chặng này → tự có việc (soát giá, lịch thanh toán, hoá đơn) | Xong bản thử (tên việc là đề xuất) |
| B4 | Lắp đặt (giao nhận) thì sinh việc cho kế toán | Giao nhận xong → tự có việc hoá đơn đợt cuối, thu phát sinh | Xong bản thử (tên việc là đề xuất) |
| B5 | Luồng Mua hàng: bắt đầu từ chặng nào, sinh việc gì | Có luật được chốt | Đề xuất: từ Chốt bản vẽ |
| B6 | Bám kiến trúc QLCV1 cho B2–B4 | Đối chiếu với mã QLCV1 (checklist kế toán, cổng giao hàng), ghi chỗ giữ và chỗ sửa | Chưa làm |

## C. Trình bày tiến trình dự án

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| C1 | Tách nhỏ phần Dự án thành từng phần riêng | Trang dự án chia khối rõ: Tổng quan · Trục chính · 4 luồng · Chi tiết chặng | Xong bản thử; phần mềm chưa làm |
| C2 | Khối Tổng quan | Thấy: đang ở chặng nào, điều kiện còn thiếu, công nợ | Xong bản thử |
| C3 | Tiến độ dự án và số lượng | Thấy % tiến độ và số việc xong / tổng, chia theo luồng | Xong bản thử; cách tính % cần chốt (theo số chặng hay theo trọng số như hiện nay) |
| C4 | Ẩn / hiện phần trình bày | Bật tắt từng luồng; chỉ xem chặng đang làm và kế tiếp; ẩn việc đã xong | Xong bản thử |

## D. Công cụ điều khiển của PM

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| D1 | PM sắp xếp lại lệnh sản xuất khi khách cần đổi thời gian lấy hàng | PM đổi ngày lấy hàng của một đơn → thấy các lệnh xưởng bị ảnh hưởng → xếp lại thứ tự / ngày của lệnh → xưởng và đội lắp được báo, có ghi lý do | Cần kiểm: hộp Kế hoạch SX & VC/LĐ đã đổi được ngày lắp, ngày lấy hàng; trang Kế hoạch sản xuất đã kéo được lệnh nhưng theo quyền của xưởng. Chưa rõ PM có làm được hết từ một chỗ không |
| D2 | Đủ công cụ để PM điều khiển mọi hoạt động của các phần phía dưới (Sản xuất, Lắp đặt, Mua hàng, Công nợ) | Từ trang dự án, PM làm được: xem ai đang giữ, nhắc, đổi hạn, đổi người, xếp lại lệnh, mở phát sinh, xem vật tư và tiền; không phải sang từng phần | Cần kiểm: đã có tab Điều khiển, nút Nhắc, Đề nghị đổi hạn, Quản lý phát sinh. Cần liệt kê PM còn thiếu thao tác nào |
| D3 | Lập bảng "PM cần làm gì × đã có / còn thiếu" | Có bảng đối chiếu từng thao tác với màn hình hiện tại | Chưa làm (việc đầu tiên của nhóm D) |

## E. Trình bày bằng hình chụp

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| E1 | Dùng hình chụp trình bày tiến trình của một dự án, đi theo trục chính | Có video hoặc bộ hình một dự án thử đi qua các chặng | Chưa làm. Phần mềm hiện chưa có 10 chặng nên chỉ chụp được theo 7 chặng cũ, hoặc dựng từ bản vẽ thử |

## Thứ tự đề xuất

1. Chốt bản vẽ thử (A1, B1, C1–C4) và bảng điều kiện từng chặng (A2).
2. D3: bảng PM còn thiếu thao tác nào.
3. B6: đối chiếu QLCV1 cho việc sinh cho tài chính.
4. Viết đặc tả 6 mục, trình anh Hùng.
5. Sau khi duyệt mới viết mã; E1 làm sau khi có màn hình thật.

## Câu cần người có quyền chốt

- Điều kiện từng chặng (A2) và tên việc tự sinh (B2–B4).
- Luồng Mua hàng bắt đầu ở chặng nào (B5).
- Tiến độ tính theo số chặng hay theo trọng số (C3).
- PM được tự xếp lại lệnh của xưởng, hay chỉ đề nghị rồi xưởng duyệt (D1). Xưởng là công ty riêng nên đây là câu về quyền giữa các công ty.
- Chặng Chờ giao có xét tiền không: vẫn là câu đang chờ anh Hùng (cổng giao hàng).
