# Vòng 6: mỗi vai dùng thử từng phần của mình, rồi xử lý tình huống

Lập 05/12/2026. Mục đích: xem **giao diện từng phần có đủ chức năng để mỗi vai tự giải quyết việc của mình không**, sau khi dev đã áp hết 403–530 (Đợt 1 và các bản vá sau soát).

Vai và phiên (nhắn nhau bằng SendMessage, `to` = mã phiên):
- Sale — `local_db6c0c0d-c8a5-4094-9b23-657376d421ba`
- Quản đốc xưởng — `local_0e884d9f-4047-4392-a6fc-9ffdcdf8bea8`
- Điều phối / đội lắp — `local_44529ec6-87b1-452f-bb36-40e48eef596d`
- Kế toán — `local_bcd3bd37-0c90-44c6-8b2c-f79d49a76534`

## Luật chung

- Bấm thật trên giao diện dev: web `http://localhost:5174`, API `:4001` (phiên điều phối đã bật). Máy chủ tắt hoặc phiên đăng nhập hết hạn thì **báo lại, không tự nhập mật khẩu, không tự tạo tài khoản**; phần đó làm bằng đọc mã + PGlite và ghi rõ.
- Dev chưa có công ty bật Lắp đặt: vai đội lắp làm phần đó bằng đọc mã + PGlite (`PGLITE_DIR=C:/Projects/pglite-qlcv node scripts/test-sql-pglite.mjs --skip 111`), ghi rõ.
- Chỉ dùng dữ liệu `[THỬ-V6-<vai>] …`, khách giả, SĐT 0900000xxx. Không đụng thẻ có sẵn, không gửi tin cho khách thật.
- Không sửa code, không migration, không commit. Chỉ ghi file biên bản của mình.
- Việc cần vai khác làm thì nhắn thẳng vai đó; vai được nhờ thao tác như người thật rồi nhắn lại kết quả.

## Phần A: dùng thử từng phần (trang) của vai mình

Với mỗi trang trong danh sách của vai: mở, làm một việc thường ngày từ đầu tới cuối, rồi chấm:

| Cột | Nội dung |
|---|---|
| Trang | tên + đường dẫn |
| Việc đã thử | bấm gì, mấy bước |
| Kết quả | được / được nhưng vướng / không được |
| Vướng gì | thiếu nút, thiếu thông tin, chữ khó hiểu, lỗi, chậm, phải đi vòng |
| Mức | chặn việc / gây phiền / nhỏ |

## Phần B: tình huống

Mỗi vai 6 tình huống (bảng dưới). Mỗi tình huống ghi: diễn biến (bấm gì, ở đâu), kết cục (tự giải quyết được trong hệ thống / phải nhờ vai khác / phải làm ngoài hệ thống / bế tắc), chức năng đã dùng (số migration nếu biết), **chức năng còn thiếu**.

### Sale — trang: Lead / Deal (Kanban CRM), chi tiết thẻ, Báo giá · Đơn · Hoá đơn, Dự án (Tổng quan, Chi tiết, Điều khiển), Hạn, Chuông thông báo dự án, Deal không người giữ
| # | Tình huống |
|---|---|
| S1 | Lead mới → deal → báo giá → khách chấp nhận khi báo giá **đã hết hạn** (489, 515) |
| S2 | Kéo thẻ **nhảy cóc** hai cột khi còn việc bắt buộc; rồi lùi cột (485, 486, 516, 517) |
| S3 | Khách xin thêm hạng mục: phát sinh có phí **chờ khách đồng ý**, khách đồng ý, rồi tuần sau bớt (483, 493, 510) |
| S4 | Khách hoãn 2 tuần: **tạm dừng lệnh**, đổi ngày lắp, rồi chạy lại (505, 475, 520) |
| S5 | Xưởng báo trễ qua ngày lắp: nhận tin ở chuông, xử lý đề nghị đổi hạn, báo khách (467, 415, 440) |
| S6 | Khách đòi xoá deal đã cọc; Sale thử xoá, thử huỷ hoá đơn (480, 511) |

### Quản đốc xưởng — trang: Kanban Sản xuất, chi tiết thẻ SX (Lệnh sản xuất, Vật tư, Việc), Kế hoạch xưởng, Hạn, Chuông thông báo
| # | Tình huống |
|---|---|
| X1 | Nhận thẻ mới bàn giao, cọc chưa thu: tiếp nhận, gán phụ trách, xem hạng mục (466, 490) |
| X2 | Thiếu vật tư: xem trạng thái đơn mua, đơn mua bị huỷ, yêu cầu "tạm dừng" (492, 521) |
| X3 | Cắt sai, phải làm lại: tạo đơn làm lại có hạng mục và **ngày lắp riêng** (491, 520, 530) |
| X4 | Trễ 3 ngày: gia hạn thẻ qua ngày lắp, chọn bên gây trễ (465, 467) |
| X5 | Sale tạm dừng lệnh giữa chừng: thẻ hiện gì, còn kéo được không, khi chạy lại thì sao (505, 506) |
| X6 | Sale đổi xưởng: thẻ và yêu cầu vật tư đi đâu, xưởng cũ / mới có được báo (522) |

### Điều phối / đội lắp — trang: Điều phối lắp, Lịch lắp tuần, thẻ Lắp đặt (Lệnh lắp đặt, Sự cố, Việc), Chuông thông báo
| # | Tình huống |
|---|---|
| L1 | Nhận lệnh, giao đội, đặt giờ lắp, đặt lịch lấy hàng (470, 496) |
| L2 | Sáng ngày giao, cổng tiền chưa qua: nhãn "Chưa qua cổng", thử kéo thẻ qua cổng (460, 506) |
| L3 | Giao không thành (khách vắng): ghi, hàng về đâu, lần giao 2 (495) |
| L4 | Sự cố công trình cần xưởng xử lý → đơn làm lại (471, 495, 507) |
| L5 | Đổi đội giữa chừng, rồi đổi **đơn vị lắp**: đội cũ còn thấy deal / SĐT khách không (496, 526, 528, 525, 527, 529) |
| L6 | Lắp xong còn việc mở: nghiệm thu có lý do (495) |

### Kế toán — trang: Chứng từ (Hoá đơn, Công nợ), khoản thu và đợt thanh toán trên deal, Tiền dự án / Tổng quan, Mua hàng, Kho, Hạn
| # | Tình huống |
|---|---|
| K1 | Ghi thu cọc; thử ghi thu **vượt** hoá đơn; sửa số tiền có lý do (461, 481) |
| K2 | Đợt 2 quá hạn 10 ngày: ai được nhắc, thấy ở Tổng quan / Hạn / Công nợ không (482) |
| K3 | Sale ghi đè cổng giao hàng: kế toán có được báo, thấy ở đâu (460, 500) |
| K4 | Phát sinh tăng rồi bị đảo: hoá đơn, công nợ đổi ra sao; thử huỷ hoá đơn đã đảo (493, 510, 511) |
| K5 | Đơn mua về một phần rồi bị huỷ; nhận hàng, tồn kho (492, 521) |
| K6 | Cuối tháng: tìm tổng phải thu, deal chưa có hoá đơn, lãi gộp một dự án — có số không, thiếu gì |

## Biên bản

Mỗi vai ghi `docs/nghien-cuu/thu-vai/vong-6/<vai>.md` (`sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`):
1. Cách làm (bấm thật / API / PGlite / đọc mã) cho từng phần.
2. Bảng Phần A.
3. Sáu tình huống Phần B.
4. **Chấm cuối:** hệ thống đủ cho vai mình tự giải quyết chưa: bảng "việc — đủ / thiếu — thiếu gì — mức".
5. Dữ liệu `[THỬ-V6-…]` đã tạo trên dev (để dọn sau).

Xong thì nhắn phiên điều phối một câu: đã xong, đường dẫn file, số chỗ "chặn việc".
