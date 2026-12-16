# 10 ca làm việc của 4 vai (vòng 3)

Mục đích: thử hệ thống qua các kết cục khác nhau — hoàn thành, thất bại, bỏ dở, cự lộn rồi giải quyết — và rút ra **hệ thống thiếu gì mà người dùng không tự giải quyết được**.

Vai và phiên (nhắn nhau bằng SendMessage, `to` = mã phiên):
- Sale — `local_db6c0c0d-c8a5-4094-9b23-657376d421ba` (tài khoản "Thử Sale")
- Quản đốc xưởng — `local_0e884d9f-4047-4392-a6fc-9ffdcdf8bea8` ("Thử Sản Xuất")
- Điều phối / đội lắp — `local_44529ec6-87b1-452f-bb36-40e48eef596d` ("Thử Lắp Đặt"; dev không có công ty bật Lắp đặt → làm bằng đọc mã + PGlite, ghi rõ)
- Kế toán — `local_bcd3bd37-0c90-44c6-8b2c-f79d49a76534` ("Thử Kế Toán")

| Ca | Tình huống | Kết cục cần dựng | Chủ ca | Vai tham gia |
|---|---|---|---|---|
| 1 | Đơn tủ bếp chuẩn: lead → báo giá → cọc → sản xuất → giao → lắp → nghiệm thu → thu đủ | Hoàn thành trọn vẹn | Sale | cả 4 |
| 2 | Khách huỷ sau khi đã cọc, xưởng đã làm một nửa; hoàn cọc một phần, vật tư đã mua | Thất bại (huỷ giữa chừng) | Sale | xưởng, kế toán |
| 3 | Sale nghỉ việc đột ngột, 2 deal đang chạy không ai giữ; khách gọi hỏi tiến độ | Bỏ dở → có người nhận lại hay không | Sale | kế toán, xưởng |
| 4 | Lắp xong khách chê sai màu cánh; xưởng nói Sale chốt sai, Sale nói xưởng làm sai | Cự lộn → giải quyết (ai chịu phí làm lại) | Xưởng | Sale, đội lắp, kế toán |
| 5 | Hai đơn bị tráo hàng khi bốc xe (đơn A mang hàng đơn B) | Sửa sai dây chuyền | Xưởng | đội lắp, Sale |
| 6 | Xe tới công trình, khách không nhận vì chưa đủ tiền mà cổng đã bị ghi đè | Thất bại giao hàng | Đội lắp | Sale, kế toán |
| 7 | Lúc lắp phát hiện thiếu 1 hạng mục → đơn làm lại, dời lắp lần 2, khách đòi bồi thường | Cự lộn → giải quyết | Đội lắp | xưởng, Sale, kế toán |
| 8 | Hai đơn cùng ngày lắp, một đội; phải ưu tiên, đổi đội hoặc dời một khách | Giải quyết xung đột lịch | Đội lắp | Sale |
| 9 | Khách nói đã chuyển khoản cọc, kế toán không thấy; Sale đã cho xưởng làm | Cự lộn tiền → giải quyết | Kế toán | Sale, xưởng |
| 10 | Khách nhận báo giá, cọc rồi im lặng 30 ngày; phát sinh treo, hạn chốt khách quá, công nợ treo | Bỏ dở kéo dài | Kế toán | Sale |

Luật chung:
- Chỉ dùng dữ liệu `[THỬ-CA<số>] …` (khách giả, SĐT 0900000xxx). Không đụng thẻ có sẵn, không gửi tin cho khách thật.
- Không sửa code, không migration, không commit.
- Chủ ca dựng dữ liệu, điều phối các vai khác (nhắn thẳng), và ghi biên bản `docs/nghien-cuu/thu-vai/ca/ca-<số>.md`.
- Vai tham gia trả lời bằng cách thao tác trên hệ thống như người thật (nếu đăng nhập được), rồi nhắn chủ ca kết quả.

Biên bản mỗi ca gồm:
1. Diễn biến theo thời gian: ai làm gì, trên màn nào.
2. Kết cục thật (hoàn thành / thất bại / bỏ dở / cự lộn đã giải / cự lộn chưa giải).
3. Chỗ hệ thống giúp được.
4. Chỗ **không giải quyết được** và vì sao: thiếu chức năng, thiếu thông tin, thiếu quyền, thiếu thông báo, thiếu nơi ghi.
5. Đề xuất (ghi [đề xuất]; việc đụng quyền / tiền / dữ liệu giữa công ty ghi "TRÌNH ANH HÙNG").
6. Cách xác nhận: bấm thật / API / PGlite / đọc mã.
