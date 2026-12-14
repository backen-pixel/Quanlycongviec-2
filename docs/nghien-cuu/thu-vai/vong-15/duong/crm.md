# Đường thao tác — CRM (Kinh doanh)

Vòng 15, phiên S (Thử Sale · Kinh doanh), 14/12/2026. Địa chỉ thử: `sale.localhost:5174`. Công ty Nhôm Kính Phúc Đạt.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Dữ liệu mẫu đều là dữ liệu giả `[THỬ-V15]`.
Lưu ý chung: khi máy chủ bận, trang hiện băng đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." — chờ rồi kiểm lại trước khi bấm lần hai (tránh tạo trùng).

### Tạo lead mới
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: Trang chủ → ô "CRM — Kinh doanh" → "Vào phân hệ" → nút "Tạo thẻ" (góc phải trên) → hộp "Tạo mới · CRM — Kinh doanh" → nút "Tạo"
- Điền gì: "Tiêu đề \*" `[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một`; "SĐT khách" `0900000151`; (tuỳ chọn) "Người phụ trách" (mặc định "Thử Sale (tôi)"), "Hạn chót", "Ưu tiên", "Giá trị (đ)", "Mô tả"
- Thấy gì khi xong: thẻ mở ngay, đầu thẻ "CRM — Kinh doanh › Lead › #506", tiêu đề tự thêm " — 0900000151", nhãn "Mới", "Tiến trình Lead" ở bước 1 "Mới"
- Chặn / lưu ý: nếu SĐT thuộc khách đang có thẻ mở, hộp hiện khung vàng "Khách này đang có thẻ #504 (Mới, Thử Sale)" · nút "Mở thẻ" · "Vẫn tạo thẻ mới được nếu đây là nhu cầu khác." (lượt 1, khi khách chỉ có deal đã chốt, không báo)
- Đã thử: lượt 1 Đạt (#504, #505, #506, #508) · lượt 2 Đạt (#512, #514)

### Gắn khách cũ vào lead (khách quay lại, trùng SĐT)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ lead → khối "KHÁCH HÀNG" (cột trái) → nút "Gắn khách" → ô "Tìm khách có sẵn theo tên hoặc…" → gõ SĐT → nút "Gắn" ở dòng khách
- Điền gì: SĐT `0900000131`
- Thấy gì khi xong: khối KHÁCH HÀNG hiện `[THỬ-V13-N1] Anh Thử Mười Ba Một`, SĐT, địa chỉ cũ; bấm "Hồ sơ" → trang khách: "SỐ THẺ 3", mục "Các thẻ của khách" có cả lead mới #504 và deal cũ #473
- Chặn / lưu ý: phải tự gắn; ô tìm trên cùng ("Tìm lead / deal theo tên, SĐT, #số…") gõ SĐT chỉ ra thẻ có SĐT trong tiêu đề
- Đã thử: lượt 1 Đạt (#504) · lượt 2 Đạt (#514)

### Tạo khách mới cho lead
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ lead → khối "KHÁCH HÀNG" → nút "Gắn khách" → "+ Tạo khách mới" (dưới danh sách) → ô "Tên khách \*", "Số điện thoại", "Nguồn" → nút "Tạo và gắn"
- Điền gì: Tên khách `[THỬ-V15-M3] Công ty Thử Mười Lăm Ba`; Số điện thoại `0900000153` (ô **không tự điền** SĐT của lead, phải gõ)
- Thấy gì khi xong: khối KHÁCH HÀNG hiện tên khách, nhãn "Nhập tay", SĐT; có "Hồ sơ", "Sửa"
- Đã thử: lượt 1 Đạt (#505, #506, #508) · lượt 2 Đạt (#512)

### Chuyển lead sang deal
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ lead → nút "Thao tác" (góc phải trên) → "Sang Deal" → hộp "Chuyển Lead sang Deal" → nút "Chuyển sang Deal"
- Điền gì: "Địa chỉ khách hàng" `Số 153 đường Thử V15, phường Thử`; "Khu vực" `TP.Hồ Chí Minh` (bắt buộc); "Tên Deal" (hộp tự thay theo mẫu "Tên khách - Địa chỉ - Số điện thoại" → xoá, gõ lại tên mong muốn); "Người phụ trách sau khi chuyển"
- Thấy gì khi xong: đầu thẻ "… › Deal › #505", nhãn "Deal mới", "Tiến trình Deal" bước 1 "Deal mới", "Hạn thẻ: 16/12/2026 · còn 2 ngày"
- Chặn / lưu ý: ô kiểm phía trên hộp ghi đỏ mục còn thiếu ("Khu vực: Chưa có (bắt buộc)", "Số điện thoại: Chưa có (bắt buộc)"); lúc máy chủ bận có thể chỉ lưu tên + khu vực mà thẻ vẫn là Lead — mở lại thẻ kiểm, bấm lại
- Đã thử: lượt 1 Đạt (#505, #506; #508 qua ở lần 3) · lượt 2 Đạt (#512)

### Báo giá nhiều dòng có chiết khấu
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal → khối "BÁO GIÁ · HOÁ ĐƠN" (cột trái) → "Mở" → hộp "Dòng hàng & báo giá" → nút "+ Dòng tự nhập" (mỗi dòng một lần) → điền các ô, đi ô bằng phím Tab → nút "Lưu dòng hàng" → nút "+ Tạo báo giá" → hộp "Tạo báo giá" → nút "Tạo báo giá"
- Điền gì (mỗi dòng: Hàng hoá / dịch vụ · Quy cách · ĐVT · SL · Đơn giá · CK % · VAT %):
  - Tủ bếp dưới · Thùng MDF chống ẩm · md · `3,5` · 3.000.000 · 5 → 9.975.000
  - Máy hút mùi · Kính cong 70 cm · cái · 1 · 8.000.000 · 5 → 7.600.000
  - Bếp từ đôi · Âm bàn 2 vùng nấu · cái · 1 · 12.000.000 · 5 → 11.400.000
  - Hộp "Tạo báo giá": "Hiệu lực đến" (mặc định +15 ngày), "Chiết khấu tổng" + "Tính theo" (% tiền hàng — cách khác để chiết khấu cả đơn; để 0 nếu đã CK từng dòng), "Điều khoản thanh toán" chọn mẫu "Thanh toán 100% khi ký hợp đồng."
- Thấy gì khi xong: "Tổng cộng 28.975.000 đ", "Bằng chữ: Hai mươi tám triệu chín trăm bảy mươi lăm nghìn đồng."; dòng chứng từ "BG-00045 v1 · Nháp · Hết hạn 29/12/2026 · 28.975.000 đ · → Lập đơn"
- Chặn / lưu ý: số lẻ gõ **dấu phẩy** (`3,5`); gõ `3.5` thành 35. Chữ cam "Chưa lưu — giá trị thẻ và báo giá mới chỉ lấy dòng hàng đã lưu." nhắc bấm "Lưu dòng hàng" trước khi tạo báo giá
- Đã thử: lượt 1 Đạt (#506, BG-00045) · lượt 2 Đạt (#508, BG-00046, 31.350.000)

### Chia đợt thanh toán (một đợt 100%)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: hộp "Dòng hàng & báo giá" → mục "Đợt thanh toán" → "Sửa" → dòng có sẵn "Đặt cọc" (đổi tên) → ô "Số tiền", ô ngày → nút "Lưu" (thêm đợt: "+ Thêm đợt")
- Điền gì: tên `Thanh toán 100% khi ký`; số tiền `28975000`; hạn `16/12/2026`
- Thấy gì khi xong: "Thanh toán 100% khi ký · hạn 16/12/2026 · 0 đ / 28.975.000 đ"
- Chặn / lưu ý: nhập số tiền, không có ô %
- Đã thử: lượt 1 Đạt (#506) · lượt 2 Đạt (#508)

### Lập đơn hàng và hoá đơn từ báo giá
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: hộp "Dòng hàng & báo giá" → dòng BG → nút "→ Lập đơn" → hộp "Lập đơn hàng" → nút "Lập đơn hàng" → dòng DH → nút "→ Lập hoá đơn" → hộp "Lập hoá đơn" → nút "Lập hoá đơn"
- Điền gì: để mặc định (Điều khoản, Ghi chú bỏ trống thì giữ như BG / DH); "Hạn thanh toán" mặc định +7 ngày (21/12/2026)
- Thấy gì khi xong: BG-00045 → "Chấp nhận"; "DH-00044 · Mới · 28.975.000 đ"; "HD-00066 · Chưa thu · 28.975.000 đ"; mục Công nợ "Hoá đơn 28.975.000 đ · Đã thu 0 đ · Còn nợ 28.975.000 đ"
- Chặn / lưu ý: máy chủ chậm thì hoá đơn hiện sau 10–20 giây — **đừng bấm lại**. Xong thì đóng hộp bằng nút "Đóng" (phím Esc đóng luôn cả thẻ)
- Đã thử: lượt 1 Đạt (#506, HD-00066) · lượt 2 Đạt (#508, DH-00045, HD-00067)

### Chốt deal (Đã ký hợp đồng)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal → "Tiến trình Deal" → bấm bước cuối "Đã ký hợp đồng" → hộp "Chuyển sang "Đã ký hợp đồng"?" → nút "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn" → nút "Xong" từng việc; việc có nhãn "Cần điền form" → nút "Điền phiếu khảo sát" → hộp "Phiếu khảo sát" → nút "Lưu và xong việc" → hộp "Đã xong việc chặn" → nút "Chuyển tiếp"
- Điền gì (phiếu khảo sát, ô \*): "Địa chỉ công trình" `Số 151 đường Thử V15, phường Thử`; "Ngày khảo sát" 14/12/2026; "Người khảo sát" `Thử Sale`; "Loại công trình" Nhà phố; "Loại tủ" Chữ L; "Nhu cầu khách" `Tủ dưới + bếp từ + máy hút mùi`
- Thấy gì khi xong: đầu thẻ "… › Khách hàng › #506", nhãn "Sản xuất", "Kết thúc 14/12/2026"; "Tiến trình Khách hàng" bước "Sản xuất"
- Chặn / lưu ý: hộp đầu liệt kê "Còn thiếu: 5 việc bắt buộc chưa xong… · 6 việc khác chưa xong · Chưa thu tiền cọc (đã thu 0 đ)" — chỉ cảnh báo. Việc chặn còn lại (M1): Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Hình ảnh thực tế, Bản vẽ 3D. Việc "Báo giá" tự xong khi đã tạo báo giá (vòng 15: P tạm bỏ "Cần tệp Excel"). Phiếu khảo sát là mẫu tủ bếp; ngành khác chọn "Khác" ở Loại tủ
- Đã thử: lượt 1 Đạt (#506) · lượt 2 Đạt (#508)

### Bàn giao sản xuất
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal đã chốt → nút "Thao tác" → "Kế hoạch SX & VC/LĐ" → hộp "Kế hoạch SX & VC/LĐ" → tick "Đã kiểm tra, thông tin đúng" → nút "Bàn giao Sản xuất"
- Điền gì: "Xưởng \*" Công ty Nhôm Kính Phúc Đạt; "Phân loại \*" Tủ bếp; "NGÀY LẮP \*" (tự điền 23/12/2026, đổi được bằng lịch bên phải); "Đội lắp" `— Xưởng chọn sau —`
- Thấy gì khi xong: băng xanh "Đã bàn giao Sản xuất."; tải lại trang → tab "Phát sinh" → "Hành trình deal": "SẢN XUẤT #47 … Tiếp nhận lệnh · Hạn 21/12/2026 · Chưa giao"; "SỰ KIỆN – LỊCH LẮP ĐẶT" #26 Lắp đặt (23/12), #27 Hoàn thiện SX (21/12)
- Chặn / lưu ý: chọn Đội lắp là một công ty thì phải chọn "Người lắp nhận lệnh \*" — vòng 15 ô này **trống** ("Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước."), nút bàn giao mờ → để "Xưởng chọn sau". Thẻ SX mới chưa có người phụ trách → báo xưởng bằng tin nhắn
- Đã thử: lượt 1 Đạt (#506 → SX #47) · lượt 2 Đạt (#508 → SX #48)

### Chuyển deal sang thua, có lý do
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal → nút "Thao tác" → "Thua" → hộp "Lý do chuyển sang "Thua"" → chọn lý do → nút "Xác nhận chuyển"
- Điền gì: "Chọn lý do \*": Giá cao / **Chọn đơn vị khác** / Không liên lạc được / Chưa có nhu cầu / Khác / Lý do khác…
- Thấy gì khi xong: nhãn "Thua", "Kết thúc 14/12/2026", dòng "Lý do thua / huỷ: Chọn đơn vị khác", nút "Mở lại"; "Tiến trình Deal · Đã dừng ở "Thua""; băng vàng "Thẻ đã kết thúc, còn 12 việc chưa xong." + nút "Đóng việc còn mở"
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512)

### Mở lại deal đã thua
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal thua → nút "Mở lại" (cạnh dòng lý do) → hộp "Mở lại thẻ" → nút "Mở lại thẻ" → hộp "Lý do mở lại thẻ, về giai đoạn "Deal mới"" → ô "Lý do \*" → nút "Xác nhận chuyển"
- Điền gì: lý do `Khách gọi lại, đơn vị kia báo trễ 2 tháng`
- Thấy gì khi xong: nhãn "Deal mới", tiến trình về bước 1, "Hạn giai đoạn" hiện lại
- Chặn / lưu ý: **đừng bấm ra ngoài** hộp thứ hai — hộp đóng, thẻ vẫn "Thua", không báo gì
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512)

### Xem lịch sử thay đổi của thẻ
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ → tab "Lịch sử (n)"
- Thấy gì khi xong: "Lịch sử thay đổi", mỗi dòng có người + giờ: "Chuyển Thua → Deal mới · Lý do: Khách gọi lại…", "Chuyển Deal mới → Thua · Lý do: Chọn đơn vị khác", "Chuyển Mới → Chuyển Deal", "Sửa tiêu đề, khu vực", "Sửa đối tác" (= gắn khách), "Tạo bản ghi"
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512)

### Thêm thành viên vào thẻ (để xưởng / đội lắp theo dõi)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ → tab "Thành viên (n)" → nút "Thêm thành viên" → hộp "Thêm thành viên" → ô tìm → tick người → nút "Đưa người vào danh sách chờ" → nút "Thêm n thành viên"
- Điền gì: ô tìm `Thử`; tick "Thử Lắp Đặt", "Thử Sản Xuất"; "Quyền mặc định" Tham gia
- Thấy gì khi xong: "Thành viên (3)", nhãn "Tham gia 2", mỗi người một dòng vai "Tham gia"
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512, Thử Sản Xuất)

### Bình luận nhắc người trên deal
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ → tab "Bình luận" → ô "Aa — @ nhắc tên, / lệnh nhanh" → gõ `@` → chọn tên trong gợi ý → gõ nội dung → nút gửi (mũi tên xanh) hoặc Enter
- Điền gì: `@Nguyễn Quản Trị [S7 V15] …` hoặc `@Tất cả …`
- Thấy gì khi xong: bong bóng xanh có tên được nhắc tô nền, giờ gửi; tab đổi "Bình luận (n)"
- Chặn / lưu ý: gợi ý @ chỉ có "Tất cả — người phụ trách và người tham gia", Nguyễn Quản Trị, Thử Kế Toán; **không @ được Thử Sản Xuất / Thử Lắp Đặt** kể cả khi họ là thành viên → dùng "@Tất cả" sau khi thêm họ làm thành viên. Máy chủ chậm: chờ bong bóng hiện, đừng gửi lại (dễ trùng)
- Đã thử: lượt 1 Đạt một phần (#505, gửi trùng 2 lần) · lượt 2 Đạt một phần (#512, gửi 1 lần đúng 1 bình luận)

### Báo cáo CRM theo kỳ và theo người
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: CRM — Kinh doanh → menu trái mục "Báo cáo" (nhóm BÁO CÁO) → trang "Báo cáo CRM — Kinh doanh" → nút kỳ (Hôm nay / Tuần này / Tuần trước / Tháng này / Tháng trước / 30 ngày / Quý này / Năm nay / Tuỳ chỉnh) → tab "Tổng hợp" hoặc "Nhân viên Lead/Deal" → bấm một số trong bảng
- Điền gì: "Tuỳ chỉnh" hiện hai ô ngày (vd. 01/11/2026 – 30/11/2026)
- Thấy gì khi xong: tab "Nhân viên Lead/Deal": thẻ LEAD NHẬN / CHUYỂN DEAL / ĐÃ CHỐT / LEAD → DEAL, bảng mỗi nhân viên một dòng; bấm số Thua của Thử Sale → hộp "Thua — Thử Sale · 1 thẻ" liệt kê thẻ
- Chặn / lưu ý: lúc máy chủ nghẽn, thẻ tóm tắt tab "Tổng hợp" có thể lệch bảng ngay dưới (lượt 1: 38/23/79% so với 45/27/93%); tải lại khi máy chủ êm thì khớp (lượt 2: 49/29/94%). Có nút "Xuất CSV" (chưa bấm tải trong vòng này)
- Đã thử: lượt 1 Đạt một phần · lượt 2 Đạt

### Lập kế hoạch lắp đặt từ deal (giao đội lắp)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal đã chốt → nút "Thao tác" → "Kế hoạch SX & VC/LĐ" → khối "LẮP ĐẶT" → ô "Đội lắp" → ô "Người lắp nhận lệnh \*" → khối "LẤY HÀNG \*" → nút "Lưu kế hoạch" (deal chưa bàn giao SX thì nút là "Bàn giao Sản xuất", cần tick "Đã kiểm tra, thông tin đúng")
- Điền gì: Đội lắp "Công ty Nhôm Kính Phúc Đạt"; Người lắp nhận lệnh **"Thử Lắp Đặt"** (ô mở ở dòng trống "— Chọn người lắp —"); Lấy hàng 22/12/2026, "Sáng" (08:00); "Ghi chú cho đội lắp" tuỳ ý
- Thấy gì khi xong: băng xanh "Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo."; tải lại → tab "Phát sinh" → "Hành trình deal": "LẮP ĐẶT #9 … Tiếp nhận · Hạn 22/12/2026 · Thử Lắp Đặt · Công ty Nhôm Kính Phúc Đạt"
- Chặn / lưu ý: chưa chọn người thì nút lưu mờ, dưới ô có chữ "Chọn người lắp để lưu kế hoạch.". Danh sách 17 người có quyền chuyển cột Lắp đặt (vẫn lẫn vài người phòng khác) — chọn đúng người đội lắp. Sale chỉ xem tóm tắt thẻ Lắp đặt ("Bạn chỉ xem được tóm tắt thẻ này")
- Đã thử: lượt 3 Đạt (#506 → Lắp đặt #9, lúc đó danh sách 28 người, chọn sẵn sai) · lượt 4 Đạt (#508 → Lắp đặt #10) — lượt 1, 2 ô này trống (chưa áp 573/574)

## Chưa có đường (Lỗi ở vòng 15, không ghi đường)
- **Đổi người phụ trách deal** (Thao tác → "Đổi phụ trách" → hộp "Chuyển người phụ trách" → "Chuyển"): không lưu; đóng hộp mới thấy băng đỏ trên trang "Vị trí mới nằm ngoài phạm vi của bạn" (vai Kinh doanh, #508, #512). Cần chốt Sale có được chuyển cho người ngoài phạm vi không.
- **@ đích danh xưởng / đội lắp** trong bình luận: không có trong gợi ý → dùng "@Tất cả" sau khi thêm họ làm thành viên.
