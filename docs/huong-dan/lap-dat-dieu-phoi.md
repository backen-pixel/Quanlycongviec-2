# Lắp đặt – Vận chuyển — Hướng dẫn cho Điều phối VC – LĐ

Vai trò **Điều phối VC – LĐ**: điều hành mọi thẻ Lắp đặt của công ty — tiếp nhận lệnh từ xưởng, lên lịch giao, giao đội, nhập phí,
chốt nghiệm thu, ghi đè cổng giao hàng khi cần. Không vào được CRM của Kinh doanh. Các bước cũng nằm trong kho hướng dẫn của Trợ lý AI
(hỏi "tuần này lắp những đâu", "vì sao chưa qua cổng giao hàng"…).

## Mỗi sáng

1. **Lắp đặt – Vận chuyển → Lịch lắp tuần**: 7 ngày từ thứ Hai, mỗi ngày các thẻ **Giao** / **Lắp**; lọc theo người phụ trách, **Xuất CSV** gửi đội.
2. **Kanban**: thẻ mới từ xưởng có nhãn vàng **Chờ tiếp nhận**.

## Nhận lệnh và lên lịch

1. Mở thẻ **Chờ tiếp nhận**. Khối **Lệnh lắp đặt**: ngày giao, ngày lắp (theo deal), trạng thái **cổng giao hàng**, hạng mục.
   Mô tả thẻ có tên viết tắt và địa chỉ lắp của khách; SĐT bấm **Xem SĐT** (có ghi nhật ký). Giờ lấy hàng sửa ngay ở khối này.
2. Bấm **Tiếp nhận** — xưởng được báo. Đổi **Ngày giao hàng** nếu cần: xưởng và sale được báo.
3. Giao đội: sửa **Phụ trách**, thêm thợ vào **Người tham gia** (đội chỉ thấy thẻ mình tham gia).
4. Nhập **Phí vận chuyển – lắp đặt** ở cột Thông tin → Sửa (chỉ người có quyền xem tiền thấy).

## Cổng giao hàng

Cột có **Cổng giao hàng** (thường là *Vận chuyển*) chỉ vào được khi các đợt thanh toán đã tới hạn của deal đã thu đủ.
Chưa đạt: báo sale / kế toán thu tiền, hoặc bấm **Ghi đè và chuyển** và nhập lý do (ít nhất 10 ký tự) — lý do lưu vào nhật ký.

## Sự cố và nghiệm thu

- Sự cố khi giao / lắp: khối **Phát sinh** → loại **Sự cố**.
- Nghiệm thu: đội đính kèm ảnh + biên bản vào việc nghiệm thu, bạn kéo thẻ sang **Nghiệm thu – bàn giao**.
  Cột có "Deal sang" thì deal tự chuyển giai đoạn và sale được báo.

## Cài đặt (quản trị hệ sinh thái)

| Việc | Ở đâu |
|---|---|
| Cổng giao hàng, đóng hết việc, deal sang giai đoạn | Lắp đặt – Vận chuyển → Cài đặt → **Bàn giao & đồng bộ** |
| Hạn theo ngày lắp | Cài đặt → Hạn xử lý → Trước lắp |
| Người nhận lệnh mặc định | Cài đặt → Người mặc định (cột bắt đầu) |
| Việc mẫu (mặt bằng sẵn sàng, nghiệm thu cần minh chứng…) | Cài đặt → Việc mẫu |
| Cột Sản xuất bắt bàn giao Lắp đặt | Sản xuất → Cài đặt → Bàn giao & đồng bộ |
