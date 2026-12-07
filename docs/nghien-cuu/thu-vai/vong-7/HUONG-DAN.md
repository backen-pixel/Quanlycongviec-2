# Vòng 7: tình huống khách và tình huống lỗi của từng vai

Lập 07/12/2026. PM (phiên điều phối) giao; người dùng pkmax-bit yêu cầu: "tạo các tình huống giả định về khách hàng, tình huống lỗi của từng vai trò, cho chúng làm việc và dùng hệ thống đang có để giải quyết".

Mục đích: xem **hệ thống hiện có** (sau 531–539) có đủ để bốn vai tự giải quyết khi khách đổi ý và khi chính mình làm sai không. Trọng tâm mới so với vòng 6:
- **Phiếu phát sinh liên vai (538):** mỗi phát sinh có ô cho từng vai, tự tạo, tự đóng, nhắc khi chưa xem, đóng tay có lý do; khối "Phát sinh đang mở" ở trang Dự án.
- **Phân công phát sinh (539):** ô người chỉ có thành viên dự án; người ngoài phải "Thêm vào dự án" trước; Bộ phận chọn sau Khối phân công.
- **Nút "?" → Hướng dẫn trang này:** khi bí, mở nó như người dùng thật. Ghi lại hướng dẫn có giúp không.
- 531–537 (ngày lắp riêng, xoá khoản thu có lý do, công nợ theo đợt, deal chốt chưa có hoá đơn, đơn làm lại có ngày lắp 2, cờ cọc trên thẻ SX, địa chỉ lắp trên lịch).
- **540 (đổi công ty thì xoá giá của công ty cũ) CHƯA áp dev** — đừng kết luận gì về nó trên dev.

Vai và phiên (nhắn nhau bằng SendMessage, `to` = mã phiên):
- PM — `local_bd862dc4-196e-49dd-90e3-ddfbb04c2500` (giao việc, theo dõi, gom báo cáo)
- Sale — `local_db6c0c0d-c8a5-4094-9b23-657376d421ba` (tài khoản "Thử Sale")
- Quản đốc xưởng — `local_0e884d9f-4047-4392-a6fc-9ffdcdf8bea8` ("Thử Sản Xuất")
- Điều phối / đội lắp — `local_44529ec6-87b1-452f-bb36-40e48eef596d` ("Thử Lắp Đặt"; công ty Nhôm Kính Phúc Đạt **đã bật Lắp đặt** từ 05/12)
- Kế toán — `local_bcd3bd37-0c90-44c6-8b2c-f79d49a76534` ("Thử Kế Toán")

## Luật chung (như vòng 6)

- **Chỉ thao tác trên giao diện, như người dùng thật** [pkmax-bit 07/12]: bấm, gõ, kéo trên web `http://localhost:5174`. **Không** gọi API, không chạy SQL / PGlite, không gọi `fetch` hay JavaScript trong trang, không đọc mã để thay cho việc bấm. Giao diện không làm được thì đó chính là kết quả: ghi "giao diện không có cách" và mức chặn.
- **Mỗi vai một địa chỉ riêng** (07/12): bốn phiên dùng chung `localhost:5174` thì chung chỗ lưu đăng nhập, người đăng nhập sau đè mất phiên của người trước. Dùng đúng địa chỉ của vai mình (cùng máy chủ, cùng CSDL dev, chỗ lưu đăng nhập tách riêng):
  Sale `http://sale.localhost:5174` · Xưởng `http://xuong.localhost:5174` · Đội lắp `http://lapdat.localhost:5174` · Kế toán `http://ketoan.localhost:5174`. Không mở `localhost:5174` trần.
- Hết phiên đăng nhập hay máy chủ tắt: **dừng, báo PM, không tự nhập mật khẩu, không tạo tài khoản**; chờ người dùng đăng nhập lại rồi làm tiếp.
- Chỉ dùng dữ liệu `[THỬ-V7-<vai>] …` hoặc thẻ chung `[THỬ-V7] …`, khách giả, SĐT 0900000xxx. Không đụng thẻ có sẵn khác, không gửi tin cho khách thật, không nhắn người thật.
- **Không sửa code, không migration, không commit, không áp gì lên CSDL.** Chỉ ghi biên bản của mình.
- Cần vai khác làm: nhắn thẳng vai đó; vai được nhờ thao tác như người thật rồi nhắn lại. Chờ quá lâu hoặc bế tắc: nhắn PM.

## Dữ liệu chung

Sale dựng trước (bước 0), xong nhắn cả ba vai + PM mã các thẻ:
- **Deal A** `[THỬ-V7] Bếp chữ L — anh Thử A`: báo giá ~120 tr, cọc 30%, bàn giao Sản xuất rồi Lắp đặt (công ty có Lắp đặt). Dùng cho S1, X1, L2, K2.
- **Deal B** `[THỬ-V7] Tủ áo 3 cánh — chị Thử B`: ~45 tr, đã chốt, **chưa có hoá đơn**. Dùng cho S3, K4, X4.
- Dùng lại khi cần: LĐ #1 / SX #26 / deal #305 `[THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)` (X3, L1, L3, L4).

## Tình huống

Ký hiệu: **KH** = khách gây ra · **LỖI** = chính vai đó làm sai. Mỗi tình huống có chủ (người dẫn) và vai tham gia.

### Sale
| # | Loại | Tình huống | Tham gia |
|---|---|---|---|
| S1 | KH | Khách Deal A đã cọc, xin **thêm tủ trên** (phát sinh có phí, chờ khách đồng ý → đồng ý). Theo phiếu phát sinh: ô nào tự mở cho ai, khối "Phát sinh đang mở" ở Dự án, tới khi mọi ô đóng | Kế toán, Xưởng |
| S2 | KH | Khách gọi phàn nàn trễ hẹn, đòi biết ngày lắp chắc chắn. Sale tìm trong hệ thống: thẻ SX / LĐ đang ở đâu, ai giữ, hạn nào; nhắc xưởng / đội lắp; trả lời khách | Xưởng, Đội lắp |
| S3 | LỖI | Sale **báo giá thiếu một hạng mục** cho Deal B, phát hiện sau khi khách chấp nhận. Tạo phân công phát sinh "Lỗi từ nhân viên", khối gây lỗi CRM; chọn người theo thành viên dự án; thử giao cho người chưa ở dự án | Kế toán |
| S4 | LỖI | Sale **ghi sai địa chỉ lắp** khi lịch lắp đã đặt. Sửa ở đâu, đội lắp và lịch có thấy địa chỉ mới, có được báo không | Đội lắp |

### Quản đốc xưởng
| # | Loại | Tình huống | Tham gia |
|---|---|---|---|
| X1 | KH | Khách Deal A **đổi màu cánh** khi xưởng đã cắt một nửa. Xưởng nhận ô phát sinh của mình (xem / đóng có lý do), nối đơn sản xuất với phát sinh | Sale |
| X2 | KH | Khách giục **lấy hàng sớm 3 ngày**. Xưởng xem tải việc, trả lời bằng đề nghị đổi hạn hoặc từ chối có lý do | Sale |
| X3 | LỖI | Xưởng **cắt sai 2 tấm** (SX #26): đơn làm lại có hạng mục, ngày lắp lần 2, sự cố; ai được báo | Đội lắp, Sale |
| X4 | LỖI | Xưởng **quên tiếp nhận** thẻ mới 2 ngày. Hệ thống nhắc ai, lúc nào (nhắc ô chưa xem, quá hạn); ai phát hiện trước | Sale, PM |

### Điều phối / đội lắp
| # | Loại | Tình huống | Tham gia |
|---|---|---|---|
| L1 | KH | Tới nơi **khách vắng nhà**: ghi giao không thành, hàng về đâu, hẹn lần 2 | Sale |
| L2 | KH | Lắp xong khách thấy **cánh bị trầy**, đòi thay: báo sự cố có ảnh, đơn làm lại, phiếu phát sinh | Xưởng, Sale |
| L3 | LỖI | Đội **khoan hỏng ống nước** nhà khách: sự cố mức ảnh hưởng (bắt ảnh), phân công phát sinh "Lỗi từ nhân viên" khối Lắp đặt, ai chịu (chỉ ghi, không quyết tiền) | Sale, Kế toán |
| L4 | LỖI | Điều phối **giao 2 đơn cùng giờ cho một đội**: phát hiện ở đâu, đổi đội, đội cũ còn thấy thẻ / SĐT không | Sale |

### Kế toán
| # | Loại | Tình huống | Tham gia |
|---|---|---|---|
| K1 | KH | Khách Deal A **chuyển thiếu 2 triệu** đợt 2, xin nợ tới lúc lắp. Ghi thu, công nợ theo đợt, ai được nhắc khi quá hạn | Sale |
| K2 | KH | Sau phát sinh của S1 khách **bớt lại** một phần, đòi xuất hoá đơn đúng số cuối. Hoá đơn / đảo phát sinh, ô Kế toán của phiếu | Sale |
| K3 | LỖI | Kế toán **ghi thu nhầm** vào deal khác: xoá khoản thu có lý do, ghi lại đúng deal; ai được báo | Sale |
| K4 | LỖI | Kế toán **quên xuất hoá đơn** Deal B 10 ngày: tìm thấy ở đâu (deal chốt chưa có hoá đơn), có ai nhắc không | Sale, PM |

### PM
- Theo dõi khối **"Phát sinh đang mở"** ở trang Dự án của Deal A: ô nào treo quá hạn, ai giữ; nhắc bằng hệ thống (không nhắn ngoài) nếu có cách.
- Kiểm câu hỏi chính của vòng: **có ai quên, có ai mất thông tin khi có phát sinh không**.
- Gom biên bản, viết `vong-7/bao-cao-tong-hop.md`, cập nhật sổ tình huống.

## Biên bản

Mỗi vai ghi `docs/nghien-cuu/thu-vai/vong-7/<vai>.md` (`sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`). Mỗi tình huống một mục:
1. **Diễn biến:** bấm gì, ở trang nào, nhắn ai.
2. **Kết cục:** tự giải trong hệ thống / phải nhờ vai khác / phải làm ngoài hệ thống / bế tắc.
3. **Chức năng đã dùng** (số migration nếu biết).
4. **Hướng dẫn "?"** của trang có chỉ đúng việc không (có / thiếu / sai — chép câu thiếu).
5. **Chỗ chưa giải được**, mỗi chỗ ghi vì sao (thiếu chức năng / thông tin / quyền / thông báo / nơi ghi / lỗi) và mức (chặn việc / gây phiền / nhỏ).
6. **Đề xuất** ([đề xuất]; đụng quyền / tiền / dữ liệu giữa công ty ghi "TRÌNH ANH HÙNG").
7. **Đã bấm ở đâu:** trang, nút (chỉ bấm thật; phần chưa bấm được ghi "chưa bấm" và vì sao).

Cuối biên bản: danh sách dữ liệu thử đã tạo (mã thẻ). Xong thì nhắn PM một dòng: số tình huống, số chặn việc.
