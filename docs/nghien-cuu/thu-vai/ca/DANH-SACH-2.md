# 20 ca làm việc vòng 4 (ca 11–30)

Mục đích: thử hệ thống với **đủ kiểu ý muốn của khách**, **đủ loại lỗi phát sinh cần giải quyết**, **đủ loại chi phí**, và **hợp đồng / báo giá đổi liên tục**. Rút ra hệ thống thiếu gì.

Vai, phiên, luật chung, mẫu biên bản: như `DANH-SACH.md` (vòng 3). Bổ sung cho vòng này:
- Dữ liệu: `[THỬ-CA<số>] …`, khách giả, SĐT 0900000xxx.
- Dev **đã áp các bản sửa 460–471** (cổng giao hàng chặn nhảy cột, khoản thu không vượt tổng hoá đơn, lịch lấy hàng, sự cố công trình, gia hạn phát sinh một lần, phụ trách thẻ Sản xuất…). Ghi rõ bạn đang bấm ở địa chỉ nào, và bản sửa nào thấy được hay không.
- Mỗi biên bản có thêm mục **"Chi phí"**: chi phí nào phát sinh, ghi ở đâu trong hệ thống (hay không ghi được), ai trả, có vào lãi gộp / công nợ đúng không.
- Mỗi biên bản có thêm mục **"Báo giá / hợp đồng"** nếu ca có đổi: bản nào là bản đang hiệu lực, bản cũ còn thấy không, đợt thanh toán có đổi theo không.

| Ca | Nhóm | Tình huống | Chủ ca | Vai tham gia |
|---|---|---|---|---|
| 11 | Ý khách · báo giá | Khách đổi thiết kế 3 lần sau báo giá (v1 → v2 → v3), chốt v3; cọc theo v1 | Sale | kế toán |
| 12 | Ý khách · báo giá | Khách xin báo giá 3 phương án (gỗ / nhôm kính / laminate) để so, chọn rẻ nhất rồi đổi sang phương án khác | Sale | kế toán |
| 13 | Hợp đồng đổi | Đã sản xuất, khách thêm tủ trên (phát sinh tăng), tuần sau lại bớt (phát sinh giảm) | Sale | xưởng, kế toán |
| 29 | Hợp đồng đổi | Hợp đồng ký lại 3 lần (đổi giá, đổi hạng mục, đổi ngày lắp), mỗi lần đổi đợt thanh toán | Sale | kế toán, xưởng |
| 30 | Báo giá | Báo giá hết hạn, giá vật tư tăng 8%, khách đòi giữ giá cũ | Sale | kế toán |
| 16 | Ý khách · chi phí | Khách mua thêm thiết bị (bếp từ, máy hút mùi) đi kèm, mua ngoài qua thu mua | Xưởng | Sale, kế toán |
| 20 | Hợp đồng đổi · chi phí | Khách bỏ một hạng mục sau khi vật tư đã mua; vật tư dư xử lý sao | Xưởng | Sale, kế toán |
| 21 | Lỗi | Sale đo sai kích thước, phát hiện lúc lắp | Xưởng | Sale, đội lắp |
| 22 | Lỗi · chi phí | Xưởng cắt sai, hỏng vật tư, phải mua lại | Xưởng | kế toán |
| 23 | Lỗi · chi phí | Nhà cung cấp giao đá sai màu và trễ 10 ngày | Xưởng | Sale, kế toán |
| 14 | Ý khách | Khách muốn lắp bếp trước, phòng khách sau 1 tháng (2 đợt lắp, 2 đợt thu) | Đội lắp | Sale, kế toán |
| 15 | Ý khách | Khách đổi địa chỉ lắp sang nhà khác sau khi đã lên lịch | Đội lắp | Sale |
| 24 | Lỗi · chi phí | Vỡ kính khi vận chuyển (xe thuê ngoài) | Đội lắp | xưởng, kế toán |
| 25 | Lỗi | Lắp xong 1 tuần bản lề hỏng: bảo hành | Đội lắp | xưởng, Sale |
| 26 | Lỗi · chi phí | Thợ lắp làm trầy sàn nhà khách, khách đòi đền | Đội lắp | Sale, kế toán |
| 17 | Ý khách · tiền | Lắp xong trễ hạn 10 ngày, khách đòi giảm giá bồi thường | Kế toán | Sale, xưởng |
| 18 | Ý khách · tiền | Khách đòi xuất hoá đơn tên công ty khác, tách 2 hoá đơn | Kế toán | Sale |
| 19 | Ý khách · tiền | Khách trả nhiều đợt, đợt 2 trễ, đòi giao hàng trước | Kế toán | Sale, đội lắp |
| 27 | Chi phí | Một đơn đủ loại chi phí: vật tư, nhân công xưởng, vận chuyển, lắp, cẩu tầng cao, gửi xe, hoa hồng giới thiệu → lãi gộp thật | Kế toán | Sale, xưởng, đội lắp |
| 28 | Chi phí | Phí cẩu lên tầng 15 không ai báo trước: ai trả, ghi vào đâu | Kế toán | Sale, đội lắp |

Biên bản: `docs/nghien-cuu/thu-vai/ca/ca-<số>.md`, cùng 6 mục như vòng 3, thêm mục **Chi phí** và **Báo giá / hợp đồng**.
