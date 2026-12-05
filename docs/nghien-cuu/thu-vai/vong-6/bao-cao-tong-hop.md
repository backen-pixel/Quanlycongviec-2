# Vòng 6: báo cáo tổng hợp bốn vai

Lập 05/12/2026. Đề bài: `HUONG-DAN.md`. Biên bản từng vai: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`.

## 1. Cách làm và giới hạn

- **Không vai nào bấm thật trên giao diện.** Cả bốn tài khoản thử đã hết phiên đăng nhập; các phiên không tự nhập mật khẩu.
- Phần A (dùng thử từng trang) làm bằng **đọc mã giao diện**. Phần B (tình huống) làm bằng **PGlite**, áp đủ 228 migration tới 530, 0 migration lỗi, cộng đọc mã.
- Vì vậy báo cáo này trả lời được "hệ thống có đủ chức năng không". Câu "giao diện dùng có vướng không" (chữ, số bước, chậm, lỗi hiển thị) **chưa trả lời chắc được**.
- Dev chưa có công ty bật Lắp đặt: kể cả đăng nhập lại, vai đội lắp vẫn không bấm thật được các trang Lắp đặt.
- Không vai nào tạo dữ liệu trên dev. Không sửa code, không commit.

## 2. Kết quả theo vai

| Vai | Tình huống tự giải quyết được | Chỗ chặn việc | Chấm chung |
|---|---|---|---|
| Sale | 4/6 trọn vẹn; 2 chỗ bế tắc một phần | 2 | Đủ cho việc hằng ngày trong một công ty |
| Quản đốc xưởng | 4/6 | 2 | Đủ cho xưởng cùng công ty với bên bán |
| Điều phối / đội lắp | 4/6 tự làm; 1 phải nhờ Sale; 1 bế tắc | 1, thêm 1 lỗ lộ giá | Đủ cho việc thường ngày; bế tắc khi đổi đơn vị lắp |
| Kế toán | Phần ghi thu và các chốt chặn tiền chạy đúng | 6 | **Chưa đủ**: chưa có vai Kế toán nên tài khoản kế toán gần như không thấy gì |

## 3. Mười một chỗ chặn việc

| # | Vai | Chặn gì | Tình huống | Đã có trong danh mục | Cần ai quyết |
|---|---|---|---|---|---|
| 1 | Sale, xưởng | Tạm dừng lệnh không khoá, không nhãn, không báo thẻ ở **xưởng khác công ty** | S4, X5 | C-14 | Anh Hùng (phiếu 1.5) |
| 2 | Sale | Khách huỷ sau cọc: không hoàn được cọc; huỷ hoá đơn có thu bắt xoá khoản thu | S6 | C-06, C-15 | Anh Hùng (tiền) |
| 3 | Xưởng | Đơn làm lại **không sửa được ngày lắp riêng** sau khi tạo | X3 | C-26 (một phần) | Xem mục 4 |
| 4 | Đội lắp | Đổi đơn vị lắp sau khi đội đã tiếp nhận: Sale bị chặn, điều phối không có "Trả lệnh" | L5 | C-24 | Anh Hùng (phiếu 1.4) |
| 5 | Kế toán | Tài khoản kế toán không thấy hoá đơn, công nợ, tiền, hạn, tin tiền | K1–K6 | C-01 | Anh Hùng (quyền, Q-KT2) |
| 6 | Kế toán | Không vào được Mua hàng | K5 | C-01 | Như trên |
| 7 | Kế toán | Không vào được Kho | K5 | C-01 | Như trên |
| 8 | Kế toán | Đơn mua về một phần không đóng / huỷ được phần thiếu; chi phí dự án tính cả hàng chưa về | K5 | Đặc tả Thu mua – Kho TM5 | Duyệt đặc tả |
| 9 | Kế toán | Lãi gộp dự án không có số | K6 | C-16 | Anh Hùng (phiếu 2.4, 2.5) |
| 10 | Kế toán | Không có danh sách deal đã chốt chưa lập hoá đơn | K6 | Trang Kế toán (KT1) | Duyệt đặc tả |

Mục 1 tính hai lần (Sale 1, xưởng 1), nên tổng theo vai là 11 và tổng theo việc là 10.

**Lỗ dữ liệu (không chặn việc nhưng phải sửa trước khi chạy thật):** đổi đơn vị lắp khi chưa tiếp nhận thì đơn vị mới thấy giá trị thẻ của đơn vị cũ. Đây là giá nội bộ giữa hai đơn vị, không phải dữ liệu khách. Đã biết từ vòng 2, vẫn còn ở 530. Cách sửa đã thống nhất ở C-24 (kết thúc thẻ cũ, lập thẻ mới giá trống), chờ anh Hùng.

## 4. Việc làm được ngay, không cần trình

| Việc | Vai được lợi | Ghi chú |
|---|---|---|
| Cho sửa ngày lắp riêng của đơn làm lại sau khi tạo | Xưởng, Sale, đội lắp | Chỗ chặn #3. Chỉ thêm đường sửa cho trường đã có (520); không đổi mô hình nhiều lần lắp |
| Nút "Tạo đơn làm lại" từ sự cố có ô ngày lắp lần 2 | Đội lắp | Hôm nay phải nhờ Sale |
| Danh sách deal đã chốt chưa có hoá đơn | Kế toán (khi có quyền), Sale | Chỗ chặn #10; chỉ đọc theo quyền đang có |
| Xoá khoản thu phải có lý do và báo người chốt tiền | Kế toán | Siết, cùng kiểu 481 |
| Địa chỉ lắp trên lịch và bảng điều phối | Đội lắp | Trường đã có (497) |
| Nút duyệt đề nghị đổi hạn ngay ở chuông | Sale | Hôm nay phải vào tab Điều khiển |
| Dòng "Cọc: đã / chưa" trên thẻ Sản xuất, không số tiền | Xưởng | Cùng công ty; khác công ty thì trình |

## 5. Phần đã chạy đúng (xác nhận lại bằng PGlite)

- Báo giá hết hạn: chuyển đơn hoặc chấp nhận phải có lý do (489, 515).
- Nhảy cột: chặn theo việc bắt buộc, kể cả kéo Lead vào giữa Deal và ở Sản xuất / Lắp đặt (485, 516, 517).
- Phát sinh chờ khách đồng ý, đảo phát sinh, chặn trừ tiền hai lần (483, 493, 510, 511).
- Thu không vượt hoá đơn, sửa tiền có lý do, nhắc đợt quá hạn, ghi đè cổng báo người chốt tiền (461, 481, 482, 500).
- Tạm dừng lệnh và chạy lại cho thẻ cùng công ty, nhãn trên thẻ / lịch / bảng điều phối (505, 506).
- Đơn làm lại có ngày lắp riêng không bị dời theo deal (520, 530).
- Thu mua: huỷ đơn mua thì yêu cầu về "tạm dừng", không gửi được đơn có vật tư đang dừng, đổi xưởng thì vật tư đi theo thẻ (492, 521, 522).
- Đội lắp: lịch lấy hàng, cổng tiền, giao không thành, sự cố cần xưởng, đổi đội gỡ đội cũ khỏi deal (470, 460, 495, 507, 496, 526, 528).
- SĐT khách không sang công ty khác qua tiêu đề, thông báo, gói realtime (525, 527, 529).

## 6. Kết luận

1. Trong **một công ty**, Sale, xưởng và đội lắp tự giải quyết được phần lớn tình huống thường gặp.
2. Bế tắc tập trung ở ba chỗ, đều đang chờ anh Hùng: **việc giữa hai công ty** (tạm dừng, đổi đơn vị lắp, giá giữa đơn vị), **tiền ra** (hoàn cọc, sổ chi, lãi gộp), và **vai Kế toán**.
3. Kế toán là vai hệ thống phục vụ kém nhất. Các chốt chặn về tiền đã đúng, nhưng người làm kế toán chưa có quyền để nhìn thấy chúng.
4. Còn thiếu một lượt **bấm thật** để chấm giao diện. Cần người dùng đăng nhập lại bốn tài khoản thử, và bật Lắp đặt cho một công ty trên dev.
