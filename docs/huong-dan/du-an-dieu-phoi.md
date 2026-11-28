# Hướng dẫn: Điều phối dự án (phân hệ Dự án)

Dành cho người theo dõi đơn hàng từ lúc chốt tới lúc lắp xong: sale trưởng, điều phối, giám đốc. Dự án = deal CRM đã bàn giao Sản xuất + các thẻ Sản xuất / Lắp đặt liên kết — không phải bảng riêng.

## Sáng mở gì

1. **App Hub → Dự án → Tổng quan dự án** (`/du-an`): bốn ô số — đang sản xuất, đang lắp đặt, trễ hạn, phát sinh mở.
2. Mỗi dự án một dòng ba cột **CRM → Sản xuất → Lắp đặt**: giai đoạn, hạn, phụ trách, công ty xưởng. Cột nền hồng = có thẻ quá hạn.
3. Bấm thẻ để mở. Thẻ mờ, viền đứt = bạn không có quyền ở công ty xưởng, chỉ thấy tóm tắt; cần xem chi tiết thì xin quyền `san_xuat.xem` ở công ty đó.

## Khi có việc phát sinh

- **Dự án → Quản lý phát sinh** (`/du-an/phat-sinh`): phát sinh trên thẻ CRM, Sản xuất, Lắp đặt của công ty, kể cả thẻ xưởng liên kết mà bạn xem được. Mỗi thẻ ghi module, công ty, deal gốc.
- Bộ lọc → **Module** để xem riêng một khâu; kiểu xem **Hạn** kéo thẻ sang cột để dời hạn; nút chuông nhắc người nhận.
- **Tạo phát sinh**: chọn module → tìm thẻ (tên khách, SĐT, #số) → điền hộp Phân công phát sinh (loại, khối, người nhận, hạn).

## Hỏi Trợ lý AI

- "Đơn chị Lan tới khâu nào?" · "Dự án nào đang trễ ở khâu lắp đặt?" → công cụ `du_an`.
- "Dự án nào có phát sinh quá hạn?" · "Phát sinh bên xưởng xử lý tới đâu?" → công cụ `phat_sinh_du_an`.
- AI không trả số tiền; cần giá trị đơn thì mở thẻ deal (cần quyền xem tiền).

## Deal chưa thành dự án?

Deal thành dự án khi được bàn giao Sản xuất: bật cờ **Bàn giao Sản xuất** ở giai đoạn chốt (Cài đặt CRM → Pipeline) để thẻ tới cột thì hỏi xưởng, hoặc bấm **Bàn giao Sản xuất** trong khối Hành trình của deal.
