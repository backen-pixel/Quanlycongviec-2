# Ca 1 — Đơn tủ bếp chuẩn, hoàn thành trọn vẹn

Chủ ca: Sale ("Thử Sale", vai kinh doanh, Công ty Nhôm Kính Phúc Đạt). Tham gia: xưởng ("Thử Sản Xuất"), kế toán ("Thử Kế Toán"), đội lắp ("Thử Lắp Đặt").
Ngày 03/12/2026, dev. Dữ liệu `[THỬ-CA1]`, khách giả SĐT 0900000301.

**Kết cục: HOÀN THÀNH về giấy tờ và tiền.** Deal ở cột "Hoàn thành", hoá đơn thu đủ 60 tr, Sản xuất xong.
Nhưng **"trọn vẹn" là nhờ Sale làm thay hai vai**: kế toán không có quyền ghi thu; đội lắp và nghiệm thu không có chỗ ghi.
Hệ thống còn cho "Hoàn thành" trước ngày lắp hẹn khách (17/12).

## 1. Diễn biến

| Giờ (≈) | Ai | Làm gì | Hệ thống |
|---|---|---|---|
| 10:40 | Sale | Tạo lead "[THỬ-CA1] Tủ bếp chị Ca Một", 60 tr; gắn khách giả | OK |
| 10:40 | Sale | Chuyển Deal | Chặn "còn thiếu: khu vực" → đặt khu vực → OK |
| 10:41 | Sale | Đi từng cột: Chờ khảo sát → Đã Khảo sát | Chặn "cần làm xong việc Tạo sự kiện" → đánh dấu xong 10/12 việc → qua |
| 10:41 | Sale | → Đã cọc thiết kế | Chặn: việc "Hình ảnh thực tế" cần **Phiếu khảo sát** đủ 7 ô bắt buộc, có **Ảnh hiện trạng** |
| 10:42 | Sale | Lập dòng hàng (tủ dưới 3 md, tủ trên 2 md = 60 tr) → báo giá BG-00004 → đơn hàng DH-00003 → hoá đơn HD-00008; đợt "Cọc 50%" 30 tr, "Thanh toán khi lắp xong" 30 tr | OK |
| 10:43 | Sale | Điền phiếu khảo sát + tải 1 ảnh thử (bằng hàm tải tệp của giao diện) | Qua. Đi tiếp tới cột "Báo giá" |
| 10:44 | Sale | → Đã ký hợp đồng | Chặn: việc "Báo giá" cần **tệp Excel** làm minh chứng, dù báo giá BG-00004 do chính hệ thống lập. Tải một tệp thử `.xlsx` (nội dung giả) → **qua** (chỉ kiểm đuôi tệp) |
| 10:44 | Sale | Thử bàn giao trước khi có cọc | Chặn "Deal chưa chốt" (vì chưa tới cột Thắng). Khi đã thắng thì **không** kiểm cọc (xem ca 2, 3, 9) |
| 10:50 | Kế toán | Ghi thu cọc 30 tr | **Không làm được**: tài khoản kế toán vai Nhân viên không thấy deal và hoá đơn của Sale |
| 10:58 | Sale | Ghi thu cọc 30 tr (chuyển khoản), ghi chú "Sale ghi thay kế toán" | OK |
| 10:58 | Sale | Bàn giao Sản xuất cho Phúc Đạt, Tủ bếp, lắp 17/12 08:00 → **Sản xuất #15** | OK. Phụ trách thẻ Sản xuất = Thử Sale (lỗi C1) |
| 10:55 | Xưởng | Tiếp nhận → Bóc tách → Gia công → Kiểm tra → "Hoàn thành – đóng gói" | OK. Hạng mục hiện đủ 2 dòng, không giá. Việc "Gia công tủ bếp" **chưa tích xong** mà thẻ vẫn kết thúc |
| 11:10 | Sale | Tạo lịch "Giao + lắp, nghiệm thu" từ deal | **Chặn** "Không có quyền tạo bản ghi ở vị trí này" (Sale không có quyền tạo Sự kiện) |
| 11:10 | Đội lắp | Lắp, nghiệm thu | Không làm được trên dev: không công ty nào bật Lắp đặt |
| 11:10 | Sale | Chuyển khách: Sản xuất → Vận chuyển/lắp đặt → Hoá đơn → Hoàn thành | Qua hết, **không hỏi** lắp xong chưa, nghiệm thu chưa, ngày lắp 17/12 chưa tới |
| 11:10 | Sale | Ghi thu nốt 30 tr đợt "Thanh toán khi lắp xong", ghi chú "Sale ghi thay kế toán" | HD-00008 "đã thu", còn nợ 0; tiền dự án: doanh thu 60 tr, đã thu 60 tr |

## 2. Kết cục thật

Hoàn thành trên hệ thống:
- Deal #285 ở "Hoàn thành". Sản xuất #15 "Hoàn thành – đóng gói". HD-00008 thu đủ.

Còn hở:
- Đơn hàng DH-00003 vẫn "mới".
- Không có bản ghi giao hàng, lắp đặt, nghiệm thu, biên bản bàn giao.
- **Lãi gộp không tính được**: thiếu nguồn chi phí đặt xưởng, mua hàng, phí vận chuyển – lắp đặt.
- Toàn bộ tiền do Sale ghi, kế toán chưa xác nhận.

## 3. Chỗ hệ thống giúp được

- Đi từng cột thì có cổng việc bắt buộc: khu vực, phiếu khảo sát, minh chứng báo giá.
- Báo giá → đơn → hoá đơn → đợt → khoản thu liền mạch; tiền dự án cộng đúng.
- Xưởng thấy hạng mục không có giá (không lộ tiền qua dòng hàng).
- Bàn giao trước khi thắng bị chặn.

## 4. Chỗ không giải quyết được

| Vướng | Loại | Vì sao |
|---|---|---|
| Cổng việc chỉ chặn người đi từng cột | thiếu kiểm | Đi tuần tự bị chặn ở từng việc; deal khác **nhảy thẳng** "Deal mới" → "Đã ký hợp đồng" thì qua (ca 2, 3, 4, 5, 9, 10). Làm đúng bị phạt, nhảy cóc được thưởng |
| Việc "Báo giá" không công nhận báo giá trong hệ thống | thiếu chức năng | Bắt tải Excel ngoài, trong khi BG-00004 nằm ngay trên thẻ |
| Minh chứng chỉ kiểm đuôi tệp | thiếu kiểm | Tệp `.xlsx` nội dung giả vẫn qua |
| Kế toán không ghi thu được | thiếu quyền | Vai Nhân viên không thấy deal / hoá đơn của Sale; Sale phải ghi thay, không ai đối soát |
| Sale không tạo được lịch giao / lắp | thiếu quyền | Không có quyền tạo Sự kiện; mục việc "Tạo sự kiện" lại bắt Sale đánh dấu xong |
| Lắp, nghiệm thu không có chỗ ghi | thiếu chức năng / cấu hình | Không công ty nào bật Lắp đặt; pipeline Khách hàng không có bước "nghiệm thu" có minh chứng |
| "Hoàn thành" trước ngày lắp | thiếu kiểm | Chuyển Vận chuyển → Hoá đơn → Hoàn thành không hỏi gì, ngày lắp 17/12 chưa tới |
| Thẻ Sản xuất kết thúc khi việc chưa xong | thiếu kiểm | Việc "Gia công tủ bếp" chưa tích vẫn "Hoàn thành – đóng gói" (phiên xưởng) |
| Lãi gộp | thiếu thông tin | Không có giá vốn / chi phí xưởng, mua hàng, vận chuyển – lắp đặt |
| Đơn hàng không đóng | thiếu chức năng | DH-00003 vẫn "mới" khi deal đã Hoàn thành |
| Thời gian thật của deal | số lệch | `ket_thuc_luc` giữ giờ thắng (10:48), không cập nhật khi Hoàn thành |

## 5. Đề xuất

- [đề xuất] Nhảy cột phải qua cùng cổng việc như đi từng cột (kiểm mọi cột bị bỏ qua). Hoặc cho nhảy nhưng bắt lý do và ghi nhật ký "bỏ qua việc bắt buộc".
- [đề xuất] Việc "Báo giá" tự xong khi trên thẻ có báo giá đã gửi / được chấp nhận.
- [đề xuất] Cột "Hoàn thành" của khách chỉ vào được khi có nghiệm thu (ảnh / chữ ký) và qua ngày lắp.
- [đề xuất] Sale có quyền tạo lịch giao / lắp từ deal của mình (hoặc việc "Tạo sự kiện" chỉ giao cho người tạo được).
- [đề xuất] Kế toán có vai thấy tiền toàn công ty; khoản thu do Sale ghi hiện "chờ kế toán xác nhận". **TRÌNH ANH HÙNG** (quyền + tiền).
- [đề xuất] Đơn hàng tự đóng khi hoá đơn thu đủ / deal Hoàn thành.

## 6. Cách xác nhận

Gọi đúng API mà nút giao diện gọi, bằng token "Thử Sale": `/ban-ghi`, `/khach-hang`, `/ban-ghi/:id/chuyen-buoc`, `/ban-ghi/:id/viec/:v`, `/chung-tu/...`, `/hanh-trinh/:id/san-xuat`.
Hai tệp minh chứng tải bằng hàm `taiTepLayId` của giao diện: ảnh 64×48 "THU-CA1" và tệp `.xlsx` nội dung giả. Biên bản ghi rõ đây là tệp thử.
Xưởng: phiên xưởng thao tác thật và nhắn lại. Kế toán: phiên kế toán báo không có quyền. Đội lắp: không thử được (dev không có Lắp đặt).
Mã: deal #285 `7784c1f9-b18e-4e56-b6b1-f062bd2ee057`, Sản xuất #15 `08bdebd3-318a-4431-a33e-cd7d7c67565b`, BG-00004, DH-00003, HD-00008.
