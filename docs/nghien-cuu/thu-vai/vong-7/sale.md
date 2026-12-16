# Vòng 7 — Biên bản vai Sale

Tài khoản "Thử Sale" (vai kinh_doanh), công ty Nhôm Kính Phúc Đạt, dev `localhost:5174`, ngày 07/12/2026.
Cách làm: **chỉ bấm / gõ trên giao diện** (luật vòng 7). Xem mạng và lỗi bảng điều khiển của trình duyệt để ghi lỗi, không gọi API.

Trạng thái: **xong 4 tình huống** (S1, S2, S4 trên chuỗi #305 theo PM chọn; S3 trên #368). S4 đội lắp đã xác nhận; S3 kế toán đã xác nhận.

**Tóm tắt:** 4 tình huống + Bước 0. **Chặn việc: 2** —
(1) Bước 0: không chốt được deal bằng giao diện khi phiếu khảo sát thiếu ảnh, không có đường bỏ việc có lý do;
(2) mở thẻ CRM làm trắng cả trang khi API hội thoại lỗi — **PM đã sửa trong vòng** (còn lại gây phiền: khối Hội thoại không tải).
Gây phiền chính: ô thu tiền phát sinh giao quản trị thay vì kế toán; phát sinh thêm hạng mục không tự mở ô Xưởng; ba ngày lắp khác nhau trên một trang; bộ phận lọc mất người khác bộ phận khi phân công; form thu tiền mặc định cả hoá đơn.
Từ ~09:20 Sale dùng `sale.localhost:5174` (PM đổi để bốn vai không đè đăng nhập của nhau).

## Bước 0 — Dựng dữ liệu chung

### Diễn biến
1. **Deal A.** CRM → "Tạo thẻ": tên, SĐT, giá trị 120 tr, mô tả → Lead **#367**.
   - Tên thẻ tự thêm " — 0900000701" vào cuối; khối Khách hàng vẫn ghi "Chưa gắn khách" dù đã nhập SĐT.
   - "Gắn khách" → "Tạo khách mới": ô Tên và SĐT **trống**, không lấy SĐT vừa nhập → gõ lại → "Tạo và gắn".
2. Bấm "Chuyển Deal" → hộp "Chuyển Lead sang Deal": đòi Khu vực (bắt buộc), Tên Deal mặc định "Tên khách - SĐT" (bỏ mất "Bếp chữ L" — phải sửa tay), địa chỉ.
   - Lần bấm 1: "Lỗi máy chủ" (`PATCH /ban-ghi/:id/khach` → 500). Bấm lại lần 2 thì qua.
3. "Mở" khối Báo giá · Hoá đơn → "Dòng tự nhập" ×2 (Tủ bếp dưới chữ L 4 md × 18 tr; Tủ bếp trên chữ L 4 md × 12 tr) → "Lưu dòng hàng".
   - Lưu được (PUT 200) nhưng lần đọc lại `GET …/dong` → 500 → giao diện báo "Lỗi máy chủ" + "Chưa lưu". Tải lại trang thì thấy đã lưu.
4. "Tạo báo giá" (điều khoản mẫu "Đặt cọc 30%…") → **BG-00028** → "Lập đơn" → **DH-00028** → "Lập hoá đơn" → **HD-00043** 120 tr.
   Danh sách chứng từ nay có hiện "Hết hạn 22/12/2026" (vòng 6 chưa có).
5. "Đợt thanh toán" → "Sửa" → "Thêm đợt": **Cọc 30%** 36 tr hạn 08/12; **Đợt 2 — 70% khi bàn giao** 84 tr hạn 25/12 → "Lưu".
   - Bấm "Thêm đợt" 2 lần ra 3 dòng (đã có sẵn 1 dòng trống khi bấm "Sửa") → phải "Bỏ đợt" dòng thừa.
6. Khối báo "Ghi khoản thu: mở hoá đơn" → mở HD-00043. **Form thu mở sẵn**, số tiền mặc định = **cả hoá đơn 120 tr**, đợt "— Không theo đợt —"; nút "Ghi khoản thu" là nút lưu.
   - Tôi bấm "Ghi khoản thu" tưởng để mở form → **ghi ngay 120 tr**, hoá đơn thành "Đã thu đủ".
   - Sửa: "Xoá khoản thu" → hộp bắt lý do ("người chốt tiền và Sale phụ trách được báo") → xoá. Chọn đợt "Cọc 30%" — **số tiền không tự đổi theo đợt**, gõ tay 36.000.000 → ghi. HD-00043: đã thu 36 tr, còn 84 tr.
7. Bấm cột "Đã ký hợp đồng" → hộp "Còn thiếu: 5 việc bắt buộc… / 6 việc khác" → "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn".
   - "Đánh dấu xong" được: Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Bản vẽ 3D (mỗi việc một bấm; danh sách co lại sau mỗi bấm).
   - **"Hình ảnh thực tế"** cần phiếu khảo sát. Điền đủ chữ (địa chỉ công trình **không tự lấy** từ địa chỉ deal — gõ lại) → "Lưu và xong việc" → chặn: "còn trống "Ảnh hiện trạng"". Ô này là **tải tệp**.
   - Khung trình duyệt của phiên không chọn được tệp → **dừng ở đây**, đã "Lưu nháp" phiếu, nhờ người dùng tải một ảnh.
8. **Deal B.** Làm như trên → Lead **#368** → Deal (lần này không lỗi 500) → dòng "Tủ áo 3 cánh" 1 bộ × 45 tr → **BG-00029** → **DH-00029**, **không lập hoá đơn**.
   Chốt: đã "Đánh dấu xong" 4 việc, phiếu khảo sát lưu nháp → cũng chờ ảnh.

### Kết cục
Phải nhờ người khác: hệ thống bắt ảnh hiện trạng mới cho chốt deal. Đúng luật (Sale phải có ảnh khảo sát), nhưng làm Bước 0 chậm cho cả bốn vai.

### Chỗ chưa giải được / vướng
| Chỗ | Vì sao | Mức |
|---|---|---|
| Chốt deal bắt ảnh hiện trạng | Luật việc chặn (phiếu khảo sát) — đúng nghiệp vụ; với người thật chỉ là chụp ảnh | nhỏ (với người thật) |
| Form thu tiền: mặc định cả hoá đơn, không theo đợt, nút lưu tên "Ghi khoản thu" giống nút mở | Dễ bấm nhầm ghi đủ tiền khi khách mới cọc. Xoá được nhưng phải có lý do và báo người chốt tiền | **gây phiền** |
| Chọn đợt không tự điền số tiền đợt | Thiếu tiện ích, dễ gõ lệch | gây phiền |
| Lỗi 500 ngắt quãng: `PATCH /ban-ghi/:id/khach`, `GET …/dong`, `GET …/hoi-thoai` (mở thẻ nào cũng gặp lần đầu) | Lỗi máy chủ; bấm lại thì qua → người dùng tưởng chưa lưu | gây phiền |
| Tạo khách mới không lấy SĐT / tên từ thẻ; phiếu khảo sát không lấy địa chỉ deal; tên Deal mặc định bỏ tên hạng mục | Gõ lại nhiều lần | nhỏ |

### Đề xuất [đề xuất]
- Form thu: số mặc định = đợt sắp tới hạn (hoặc trống), chọn đợt thì điền số đợt; nút lưu đổi tên "Lưu khoản thu". (Tiền — TRÌNH ANH HÙNG nếu đổi luật mặc định.)
- Tìm nguyên nhân 500 ngắt quãng ở `/khach`, `/dong`, `/hoi-thoai`.

### Bỏ việc ảnh (người dùng chọn "Bỏ việc ảnh trên giao diện", 07/12)
- Mở chi tiết việc "Hình ảnh thực tế": chỉ có **"Khôi phục"** và **"Xoá việc"**. Không có "Bỏ việc", "Không áp dụng" hay ô lý do.
- Bấm "Xoá việc" trên #367: hộp chỉ hỏi "Việc và checklist của nó bị xoá, không khôi phục được." — **không bắt lý do**. Xoá xong, chốt vẫn bị chặn:
  "Chưa chuyển được sang "Đã ký hợp đồng": đi qua giai đoạn "Đã Khảo sát" trước — còn việc "Hình ảnh thực tế" phải làm xong" (máy so với bộ nhiệm vụ, tốt: không lách được).
- Bấm "Bù việc còn thiếu (1) theo bộ nhiệm vụ" → việc quay lại, nhưng **phiếu nháp đã điền bị mất** theo việc cũ.
- Kết luận: **giao diện không có cách** chốt deal mà không tải ảnh hiện trạng → Bước 0 **chặn việc** cho cả bốn vai (không có thẻ SX / LĐ của Deal A, B). Với người thật chỉ là chụp ảnh, nên ngoài lượt thử mức là nhỏ.
- Phụ: "Xoá việc" chặn không bắt lý do, không cảnh báo "việc này bắt buộc, xoá xong vẫn không chốt được" → người dùng xoá rồi mới biết vô ích, lại mất phiếu nháp. Mức: gây phiền.

### Cách xác nhận
Bấm thật; mã lỗi đọc ở mục mạng của trình duyệt. Thao tác chọn ảnh dự kiến do người dùng làm; sau đó người dùng đổi sang "bỏ việc ảnh", nên chưa có ảnh nào được tải.

## S2 (KH) — Khách gọi phàn nàn trễ, đòi ngày lắp chắc chắn

Deal A chưa có thẻ SX / LĐ, nên làm trên deal có sẵn **#305 "[THỬ-CA22] Khách cắt sai"** (chỉ xem + bấm Nhắc).

1. **Diễn biến.** Trang Dự án → chuông "Thông báo dự án" (89 chưa đọc, có tin gấp) → nhóm #305 (14 tin, 2 gấp) → mở trang Dự án #305.
   Trang có ô "ĐANG Ở ĐÂU: Giao, lắp", "AI ĐANG GIỮ: Thử Lắp Đặt", "CÓ TRỄ KHÔNG: Đúng tiến độ · Hạn lắp 19/12/2026", danh sách thẻ SX #23 / #26 / #27, LĐ #1 kèm hạn và nút "Nhắc".
   Bấm "Nhắc phụ trách #27" → hộp "Nhắc phụ trách thẻ" có ô lời nhắn → "Gửi nhắc" (máy nhận, 200).
2. **Kết cục.** Tìm được ai giữ, thẻ đang ở đâu, nhắc được trong hệ thống. **Không trả lời được khách một ngày lắp chắc chắn**: cùng một trang có 3 ngày khác nhau —
   "NGÀY LẮP 14/12/2026 · 08:00" (khối Lịch lắp), "Hạn lắp 19/12/2026" (LĐ #1 lấy hàng 19/12), SX #26 / #27 hạn 20/12 — mà vẫn ghi "Đúng tiến độ". Chuông có tin gấp "Xưởng gia hạn … sau ngày lắp 14/12/2026 … Báo khách hoặc đề nghị xưởng xong sớm hơn".
3. **Chức năng đã dùng:** chuông dự án theo nhóm, trang Dự án (Đang ở đâu / Ai giữ / Có trễ không), Nhắc phụ trách (467: báo Sale khi xưởng gia hạn qua ngày lắp).
4. **Hướng dẫn "?":** chưa mở (chưa bí).
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Ba ngày lắp khác nhau trên một trang, "Đúng tiến độ" dù xưởng đã gia hạn qua ngày lắp | Thông tin không gộp về một "ngày lắp hiện tại" | **gây phiền** (Sale dễ báo sai ngày cho khách) |
   | Gửi nhắc xong không có chữ "Đã gửi" | Thiếu phản hồi | nhỏ |
   | Khối "Hành trình theo giai đoạn" báo "Không kết nối được máy chủ" | Lỗi máy chủ / tải lại | nhỏ |
6. **Đề xuất** [đề xuất]: một ô "Ngày lắp hiện tại" lấy ngày muộn nhất của lịch lắp / LĐ / SX còn mở; "Có trễ không" so với ngày đó.
7. **Cách xác nhận:** bấm thật.

Trả lời các vai (đọc từ chuông dự án, 07/12 ~09:50):
- Đội lắp L1: **có** tin "Giao không thành lần 1 ở [Lắp đặt – Vận chuyển #1] …" và tin "Ngày lấy hàng … đổi: chưa có → 19/12/2026" (cả hai không gắn Gấp). L3: **không** có tin nào về khoan hỏng ống nước.
- Xưởng X3: **không** có tin nào về SX #27 hay sự cố xưởng hôm nay; trang Dự án có hiện thẻ #27 "Chờ tiếp nhận" hạn 20/12 nhưng không ghi nối với sự cố nào. Ngày lắp 21/12 **không hiện** ở đâu trên deal.

## S1 (KH) — Khách Deal A đã cọc xin thêm tủ trên (đang làm, chưa xong)

Deal A **chưa chốt** (Bước 0 chặn) nên làm trên #367 ở cột "Deal mới" — **chưa kiểm được 541** (deal ở cột chốt).

1. **Diễn biến.** Tab "Phát sinh" → "Ghi phát sinh" → loại "Kính có phí" (chỉ có 3 loại: Kính có phí / Kính không phí / Thiếu hàng — không có loại "thêm hạng mục"), "Có phí — chờ khách đồng ý", 10.000.000, ghi chú → "Lưu phát sinh".
   - Phiếu tự mở **1 ô: "Lấy ý khách" — Bạn (Sale) — Đang làm — hạn 12/12/2026**, có nút "Không cần làm", "Thêm ô".
   - Bấm "Khách đã đồng ý — lập hoá đơn, cộng vào công nợ" → **hộp hỏi lại** "Hệ thống lập ngay một hoá đơn 10.000.000 đ…" (vòng 6 chưa có hộp này) → "Lập hoá đơn" → **HD-00046** 10 tr "Chưa thu".
   - Sau đó: ô "Lấy ý khách" của Sale tự **Xong**; mở ô mới **"Thu tiền phát sinh" — giao cho một tài khoản quản trị, không phải "Thử Kế Toán"** — "Chưa xem", hạn 12/12. Không có ô Xưởng (deal chưa có thẻ SX).
   - Định bấm "Thêm ô" để thêm ô cho Kế toán thì trang dev tự tải lại liên tục (Vite báo "hot updated … HopNhapExcel.jsx": có phiên khác đang sửa mã giao diện) → dừng.
2. **Kết cục (tạm).** Phiếu chạy đúng cho Sale. Ô tiền rơi vào quản trị thay vì kế toán → kế toán không thấy việc của mình.
5. **Chỗ chưa giải được (tạm).**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Ô "Thu tiền phát sinh" giao cho tài khoản quản trị, không phải kế toán | Máy chọn "người chốt tiền" đầu tiên; công ty có vai kế toán mà không được chọn | **gây phiền** (kế toán không biết có tiền phát sinh phải thu) |
   | Không có loại phát sinh "thêm hạng mục" | Cài đặt loại phát sinh của công ty chỉ có kính / thiếu hàng | nhỏ (cài thêm được) |
7. **Cách xác nhận:** bấm thật.

## Chặn chung — mở thẻ CRM làm trắng cả trang (07/12 ~10:10)

PM chọn dùng chuỗi #305 / SX #26, #27 / LĐ #1 thay Deal A. Sau khi PM báo "frontend ổn":
- Mở thẻ #305 → **trắng cả trang**, lặp lại 2/2 lần. Trình duyệt ghi: `GET /api/ban-ghi/:id/hoi-thoai` → **503** "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.",
  rồi `Uncaught TypeError: ds?.findLast is not a function at KhoiHoiThoai (KhoiKhach.jsx:777)` và "An error occurred in the <KhoiHoiThoai> component. Consider adding an error boundary…".
- Mở #368: lúc đầu được, vài giây sau khối Hội thoại tải lại gặp lỗi → **cũng trắng trang**.
- Kết cục: **bế tắc** — khối Hội thoại gặp lỗi máy chủ là sập cả màn, không bấm gì được trên thẻ. Không phải do người dùng.
- Vì sao: lỗi (giao diện không chịu được khi API trả lỗi, không có khung chặn lỗi; máy chủ trả 503 cho `/hoi-thoai`). Mức: **chặn việc**.
- Đề xuất [đề xuất]: khối Hội thoại kiểm dữ liệu trả về là danh sách trước khi dùng `findLast`; bọc từng khối của thẻ trong khung chặn lỗi để một khối hỏng không làm sập cả thẻ.
- Cách xác nhận: bấm thật; lỗi đọc ở bảng điều khiển và mục mạng của trình duyệt.
- Hệ quả lúc đó: S1 trên #305, X1, S3, S4 chưa làm được.
- **PM sửa ~10:10** (khối Hội thoại chỉ hiện lỗi + nút "Tải lại" trong khối). Sau đó thẻ mở bình thường; `/hoi-thoai` của #305 vẫn 503 ("Máy chủ đang bận…") → còn lại mức **gây phiền: khối Hội thoại không tải**.

## S1 (KH) trên deal #305 — khách đã cọc xin thêm tủ trên (PM chọn dùng #305 thay Deal A)

#305 đã thắng, pipeline Khách hàng, "Kết thúc 03/12/2026".
1. **Diễn biến.** Tab Phát sinh → "Ghi phát sinh" → "Kính có phí", "Có phí — chờ khách đồng ý", 8.000.000, ghi chú "[THỬ-V7-SALE] S1 Khách đã cọc xin thêm tủ trên 1 md" → "Lưu phát sinh".
   - Phiếu mở ô **"Lấy ý khách" — Bạn — Đang làm — hạn 12/12** (deal đã kết thúc vẫn mở ô: **541 có tác dụng**).
   - "Khách đã đồng ý — lập hoá đơn, cộng vào công nợ" → hộp hỏi lại → "Lập hoá đơn" → **HD-00047** 8 tr, còn nợ deal 62.160.000 đ.
   - Ô Sale tự Xong; mở ô **"Thu tiền phát sinh: Kính có phí — [THỬ-V7-SALE] S1…" giao tài khoản quản trị** (không phải Thử Kế Toán), "Chưa xem", hạn 12/12.
   - **Không tự mở ô Xưởng** dù thêm tủ là việc xưởng phải làm. "Thêm ô" cho chọn **Xưởng / Lịch lắp / Sale – báo khách** (không có Kế toán) → chọn Xưởng → ô "Làm phần phát sinh: Kính có phí", Thử Sản Xuất, "Chưa xem", hạn 12/12, **gắn Thẻ #23** (máy tự chọn, không cho chọn #26/#27/#28).
   - Trang Dự án #305 → tab **"Điều khiển"** → khối **"Phát sinh đang mở (4)"**: liệt kê từng phát sinh, các ô, người giữ, "Chưa xem", hạn, thẻ gắn. Khối này **không có ở tab Tổng quan**; không có nút nhắc trong khối; một dòng hiện mã thô "thieu_hang".
2. **Kết cục.** Tự giải trong hệ thống cho phần Sale. Phần tiền và phần xưởng **dễ bị quên**: ô tiền rơi vào quản trị; ô xưởng chỉ có nếu Sale nhớ "Thêm ô".
3. **Chức năng:** ghi phát sinh chờ khách (483), phiếu phát sinh liên vai (538), mở ô trên deal đã chốt (541), khối "Phát sinh đang mở".
4. **Hướng dẫn "?":** chưa mở được (bấm "Trợ giúp" khi đang mở thẻ không thấy mục "Hướng dẫn trang này") — chưa chấm.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Ô "Thu tiền phát sinh" giao tài khoản quản trị, không phải kế toán; "Thêm ô" không có lựa chọn Kế toán | Máy chọn "người chốt tiền" đầu tiên; Sale không chuyển được | **gây phiền** (kế toán không thấy tiền phải thu) |
   | Phát sinh có phí thêm hạng mục không tự mở ô Xưởng | Ô xưởng chỉ tự mở theo loại / thẻ SX; Sale phải nhớ "Thêm ô" | **gây phiền** (xưởng không biết phải làm thêm) |
   | Ô xưởng tự gắn thẻ SX #23, không chọn được thẻ đúng (#27/#28) | Thiếu chỗ chọn thẻ | nhỏ |
   | Hai ô xưởng cùng tên "Làm phần phát sinh: Kính …", không kèm ghi chú | Tên ô chỉ lấy loại phát sinh | nhỏ |
   | "Phát sinh đang mở" nằm ở tab Điều khiển, không ở Tổng quan; không nhắc được từ khối | Chỗ đặt / thiếu nút | nhỏ |
6. **Đề xuất** [đề xuất]: ô tiền giao người có vai kế toán của công ty (TRÌNH ANH HÙNG nếu đổi người chốt tiền); phát sinh có phí trên deal có thẻ SX đang mở thì tự mở ô Xưởng và cho chọn thẻ; tên ô kèm ghi chú phát sinh.
7. **Cách xác nhận:** bấm thật.

## X1 (nhờ của xưởng) — ghi phát sinh "đổi màu cánh" trên #305
- "Kính không phí", ghi chú "[THỬ-V7-SALE] Khách đổi màu cánh tủ dưới khi xưởng đã cắt một nửa" → lưu. **Phát sinh không phí không tự mở ô nào.**
- "Thêm ô" → "Xưởng" → ô "Làm phần phát sinh: Kính không phí", Thử Sản Xuất, "Chưa xem", hạn 12/12, gắn Thẻ #23. Đã nhắn xưởng.
- Không có loại phát sinh "đổi màu / đổi mẫu"; phải mượn "Kính không phí" (nhỏ — cài thêm loại được).

## S4 (LỖI) trên #305 — Sale ghi sai địa chỉ lắp khi lịch đã đặt
1. **Diễn biến.** Cột trái thẻ, khối "Ngày lắp hẹn khách" → ô "Địa chỉ lắp" ("Trống = địa chỉ khách") → gõ địa chỉ mới "[THỬ-V7-SALE] 22 Đường Sửa Lại, Quận Thử (Sale ghi sai, sửa)".
   - Hiện ô bắt buộc **"Lý do đổi địa chỉ (đã có lịch lắp — điều phối và đội được báo) \*"**. Lần đầu bấm "Lưu" khi chưa có lý do: **không gửi gì, không báo gì**. Điền lý do "[THỬ-V7-SALE] S4 Sale ghi sai số nhà, khách báo lại" → "Lưu" → lưu được (`PUT …/thong-tin-lap` 200).
2. **Kết cục.** **Tự giải trong hệ thống.** Đội lắp xác nhận (bấm thật ở lapdat.localhost:5174):
   chuông đội 10:17 có tin "Địa chỉ lắp của [Lắp đặt – Vận chuyển #1] … đổi: [địa chỉ cũ] → [địa chỉ mới]. Lý do: … Kiểm lại phí vận chuyển.";
   thẻ LĐ #1 (mô tả + ô "Địa chỉ lắp") và Lịch lắp tuần (19/12) đều hiện địa chỉ mới; lịch sử thẻ có dòng "Đổi địa chỉ lắp".
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Bấm "Lưu" khi chưa có lý do: không có chữ báo thiếu lý do | Thiếu báo lỗi | nhỏ |
7. **Cách xác nhận:** bấm thật (Sale) + đội lắp bấm thật phía họ.

## S3 (LỖI) trên Deal B #368 — báo giá thiếu hạng mục, phát hiện sau khi khách chấp nhận
1. **Diễn biến.** Tab Phát sinh → "Thêm phân công" (deal **chưa chốt vẫn tạo được**) → hộp "Thêm phân công phát sinh": tiêu đề "[THỬ-V7-SALE] S3 Báo giá thiếu hạng mục tay nắm + ray giảm chấn", mô tả, nguồn **"Lỗi từ nhân viên"** (bấm thì hiện thêm ô bắt buộc **"Khối gây lỗi"** → CRM), khối phân công CRM, hạn 10/12.
   - "Người chịu trách nhiệm chính" / "Người giám sát" / "Người thực hiện" **chỉ có Thử Sale** (thành viên duy nhất của dự án) — đúng 539.
   - Ô "Người chưa ở trong dự án? Thêm vào dự án trước": khi đã chọn bộ phận "Kinh doanh" (khối CRM chỉ cho chọn bộ phận Kinh doanh), danh sách **chỉ còn người Kinh doanh** → không thêm được kế toán. Bỏ chọn bộ phận → danh sách đủ người → chọn Thử Kế Toán → "Đã thêm Thử Kế Toán vào dự án (tham gia thẻ này). Giờ chọn được họ ở các ô người."
   - Người thực hiện = Thử Kế Toán → "Tạo phân công" → phân công hiện trong khối Phân công và thành một việc trong tab Công việc (có nút trạng thái Chờ → Đang làm).
2. **Kết cục.** Tự giải được nhưng phải biết mẹo bỏ trống bộ phận. Kế toán xác nhận (bấm thật): chuông có tin "Bạn được thêm cùng làm việc: [THỬ-V7-SALE] S3 …", bấm mở thẳng thẻ #368 (việc ở giai đoạn "Deal mới", nhãn "Phát sinh", "Bạn cùng làm"); Giao việc → "Của tôi" có việc, cột "Tuần này", Chờ, hạn 10/12. Lần mở đầu báo "Máy chủ đang bận" (bấm "Tải lại" thì hiện). Lệch nhỏ phía kế toán: đầu trang Giao việc ghi "9 việc · 4 thẻ" nhưng ô "Việc chưa xong" ghi 11.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Chọn bộ phận theo khối thì không thêm được người bộ phận khác (lỗi Sale cần kế toán biết) | Bộ phận lọc cả danh sách "thêm vào dự án" | **gây phiền** |
   | Thêm người vào dự án ngay trong hộp phân công, không hỏi lại | Thêm thành viên là nới quyền xem thẻ — nên có xác nhận | nhỏ (ghi để soát quyền) |
6. **Đề xuất** [đề xuất]: danh sách "thêm vào dự án" không lọc theo bộ phận (hoặc có nút "mọi bộ phận"); hỏi lại trước khi thêm người vào dự án.
7. **Cách xác nhận:** bấm thật.

## Kiểm bản sửa 542–543 (07/12, bấm thật trên sale.localhost:5174)

| Việc kiểm | Kết quả | Còn vướng | Mức |
|---|---|---|---|
| "Thêm ô" → "Xưởng" có hộp chọn thẻ + lời ghi | **Có.** Hộp "Thêm ô "Xưởng"": "Thẻ nhận ô" (mặc định "— Máy tự chọn —") và "Ghi cho người giữ ô", kèm nhắc "Không ghi số tiền hay số điện thoại khách". Danh sách "Thêm ô" nay có thêm **"Kế toán – thu tiền"**. | Phát sinh X1 đã có ô Xưởng đang mở thì danh sách **ẩn hẳn "Xưởng"**, không hiện câu "Phiếu đã có ô này đang mở…" → phải ghi phát sinh mới (X1b). "Thẻ nhận ô" chỉ có **SX #23, #28 — không có #27** (đang ở cột Hoàn thành – đóng gói), nên không giao được đúng thẻ PM muốn. Lời ghi không hiện trên dòng ô phía Sale. Ghi phát sinh cùng loại cùng ngày: máy cảnh báo trùng, bấm "Lưu phát sinh" lần 2 mới lưu (tốt). | nhỏ |
| Ô "Có trễ không" ghi ngày lắp hiện tại | **Có:** "Ngày lắp hiện tại 22/12/2026 (2 lần lắp) · Hạn lắp 19/12/2026". | Vẫn ghi **"Đúng tiến độ"** dù ngày lắp hiện tại (22/12) muộn hơn hạn lắp (19/12). Khối "Lịch lắp" ở dưới vẫn ghi **"NGÀY LẮP 14/12/2026 · 08:00 · Còn 7 ngày"**. Sale vẫn thấy ba ngày khác nhau. | **gây phiền** (còn) |
| Hộp phân công: "Thêm người vào dự án" | **Đã sửa.** Chọn bộ phận "Kinh doanh" mà danh sách vẫn đủ người mọi bộ phận. Chọn người → hiện bước hỏi lại "Thêm vào dự án? Họ sẽ thấy thẻ này và được nhận việc của thẻ." với "Huỷ" / "Thêm vào dự án". Bấm Huỷ → không thêm (thành viên #368 vẫn 2). | — | — |

Sau khi xưởng xử lý X1 (~10:49, xưởng tạo SX #29 nối phát sinh X1b; đóng ô X1 cũ với lý do "Đóng: trùng…" ghi ở Mô tả), Sale xem lại ~10:55:
- Cả hai ô Xưởng "Kính không phí" hiện **"Xong"**; khối "Phát sinh đang mở" giảm 4 → 3 (hai phiếu không phí đã đóng). Ô xưởng của S1 nay "Đang làm".
- **Chuông Sale không có tin nào** về xưởng xong ô hay đơn SX #29; #29 chỉ thấy trong danh sách thẻ của trang Dự án.
- Lý do "Đóng: trùng…" **không hiện bên Sale** (dòng ô chỉ có tên, người, trạng thái, hạn, thẻ).
- Mức: **gây phiền** — Sale (người ghi phát sinh) không được báo khi phần xưởng xong, không biết vì sao ô bị đóng.

Dữ liệu thêm: phát sinh "Kính không phí" "[THỬ-V7-SALE] X1b Đổi màu cánh tủ dưới sang trắng mờ (kiểm 542)" trên #305 + ô Xưởng gắn SX #23.

## Dữ liệu thử đã tạo trên dev

| Thứ | Mã | Trạng thái |
|---|---|---|
| Deal A "[THỬ-V7] Bếp chữ L — anh Thử A" | #367 | Cột "Deal mới"; 4 việc chặn đã đánh dấu xong; phiếu khảo sát nháp |
| Khách "[THỬ-V7] Anh Thử A" | SĐT 0900000701 | gắn #367 |
| BG-00028 / DH-00028 / HD-00043 | của #367 | HD 120 tr, đã thu 36 tr (Cọc 30%); 1 khoản thu 120 tr ghi nhầm đã xoá có lý do |
| Deal B "[THỬ-V7] Tủ áo 3 cánh — chị Thử B" | #368 | Cột "Deal mới"; 4 việc chặn đã đánh dấu xong; phiếu khảo sát nháp |
| Khách "[THỬ-V7] Chị Thử B" | SĐT 0900000702 | gắn #368 |
| BG-00029 / DH-00029 | của #368 | chưa có hoá đơn |
| Việc "Hình ảnh thực tế" của #367 | — | đã xoá rồi "Bù việc còn thiếu" lại; phiếu nháp mất |
| Phát sinh "Kính có phí" +10 tr (S1) | của #367 | khách đã đồng ý; ô Sale xong, ô "Thu tiền phát sinh" mở (giao quản trị) |
| HD-00046 | của #367 | 10 tr, chưa thu |
| Nhắc phụ trách SX #27 (S2) | deal #305 | một thông báo nội bộ gửi người giữ thẻ (tài khoản thử xưởng) |
| Phát sinh "Kính có phí" +8 tr (S1) | của #305 | khách đã đồng ý; ô Sale xong; ô thu tiền (quản trị) + ô Xưởng (thêm tay, gắn #23) mở |
| HD-00047 | của #305 | 8 tr, chưa thu |
| Phát sinh "Kính không phí" đổi màu cánh (X1) | của #305 | ô Xưởng thêm tay, gắn #23 |
| Địa chỉ lắp #305 (S4) | của #305 | đổi thành "[THỬ-V7-SALE] 22 Đường Sửa Lại, Quận Thử (Sale ghi sai, sửa)", có lý do |
| Phân công phát sinh S3 | của #368 | "Lỗi từ nhân viên", khối CRM, thực hiện Thử Kế Toán, hạn 10/12 |
| Thành viên dự án | #368 | thêm Thử Kế Toán |
