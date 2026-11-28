# Sản xuất — Hướng dẫn cho Quản đốc xưởng

Vai trò **Quản đốc xưởng**: điều hành mọi thẻ Sản xuất của công ty xưởng — tiếp nhận lệnh, giao việc, chuyển giai đoạn, chốt / huỷ.
Không xem được tiền, không vào được CRM của Kinh doanh. Các bước dưới đây cũng nằm trong kho hướng dẫn của Trợ lý AI
(hỏi "tiếp nhận lệnh ở đâu", "xưởng trễ mấy đơn"…).

## Mỗi sáng

1. Mở **App Hub → Sản xuất → Tổng quan**. Năm ô số: *Chờ tiếp nhận*, *Trễ hạn*, *Sắp tới hạn* (2 ngày), *Đúng tiến độ*, *Xong tháng này*.
   Danh sách **Thẻ trễ hạn** xếp trễ lâu nhất lên đầu — bấm để mở.
2. Sang kiểu xem **Kanban**. Thẻ mới từ deal có nhãn vàng **Chờ tiếp nhận**.

## Tiếp nhận lệnh mới

1. Mở thẻ có nhãn **Chờ tiếp nhận**. Khối **Lệnh sản xuất** ở cột Thông tin có: deal gốc, ngày lắp hẹn khách, **hạng mục** (tên, quy cách, số lượng — không có giá).
2. Kiểm hạng mục, bấm **Tiếp nhận**. Người phụ trách deal bên Kinh doanh được báo; thẻ chưa có phụ trách thì bạn thành phụ trách.
3. Giao người làm: sửa **Phụ trách** ở cột Thông tin, thêm thợ vào **Người tham gia** (thợ chỉ thấy thẻ mình tham gia).

## Theo dõi tiến độ

- **% tiến độ** trên thẻ Kanban = việc đã xong / tổng việc của thẻ (không theo vị trí cột).
- Việc mẫu tự sinh khi thẻ vào giai đoạn — cài ở **Sản xuất → Cài đặt → Việc mẫu**. Việc có cờ "chặn" chưa xong thì thẻ chưa sang giai đoạn kế được.
- **Hạn** mỗi giai đoạn = ngày lắp − số ngày (cài ở **Cài đặt → Hạn xử lý → cột Trước lắp**). Kinh doanh đổi ngày lắp thì hạn tự tính lại và bạn nhận thông báo.
- Phát sinh (làm thêm, làm lại): khối **Phát sinh** trong thẻ.

## Bàn giao Lắp đặt

Đóng gói xong: kéo thẻ vào cột có cờ **Bàn giao Lắp đặt** → hộp tự mở, chọn **đơn vị lắp đặt** và **ngày giao hàng** → Bàn giao.
Đơn vị lắp đặt nhận thẻ kèm hạng mục và thông tin khách; bạn được báo khi họ tiếp nhận hoặc đổi ngày giao.
Theo dõi ở khối **Hành trình** của thẻ (deal → xưởng → lắp đặt).

## Cài đặt (quản trị hệ sinh thái)

| Việc | Ở đâu |
|---|---|
| Giai đoạn Sản xuất | Sản xuất → Cài đặt → Pipeline & giai đoạn |
| Hạn theo ngày lắp | Sản xuất → Cài đặt → Hạn xử lý → Trước lắp |
| Người nhận lệnh mặc định | Sản xuất → Cài đặt → Người mặc định (cột bắt đầu) |
| Phân loại (Tủ bếp / Cửa / Cánh kính…) | Sản xuất → Cài đặt → Trường |
| Cột Deal bắt bàn giao | CRM → Cài đặt → Sửa giai đoạn → tab Deal → nút **Bàn giao Sản xuất** |
| Bàn giao Lắp đặt, đóng hết việc, deal tự sang giai đoạn | Sản xuất → Cài đặt → **Bàn giao & đồng bộ** |
