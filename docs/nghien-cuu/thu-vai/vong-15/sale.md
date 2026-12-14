# Vòng 15 — Sale (S), Thử Sale

Phiên thử vai Sale, 14/12/2026 từ 10:04. Claude in Chrome "Browser 1", `sale.localhost:5174`.
Vào trang đã đăng nhập sẵn: góc phải "Thử Sale · Kinh doanh" — đúng vai. Công ty: Công ty Nhôm Kính Phúc Đạt.
Lúc bắt đầu (~10:00) máy chủ dev tắt (5174, 4001 không trả lời) → báo PM gốc, PM bật lại.

Thẻ dùng: lead M2 **#504** (gắn khách cũ `[THỬ-V13-N1]`), deal M3 **#505**, deal M1 **#506** → **SX #47** (BG-00045, DH-00044, HD-00066; lịch #26, #27), lead M5 **#508**.
CSDL dev nghẽn từ ~10:15 (PM ghi: lỗi 57014 hết giờ chờ): mở thẻ 15–40 giây, băng "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." Một lần tạo thẻ M1 không lưu (tạo lại được → #506).

## S1 — M1: lead → deal → báo giá nhiều dòng CK 5% → đợt 100% → chốt → bàn giao SX · Lượt 1 / Kinh doanh · #506, SX #47 — **Đạt một phần**

**Diễn biến:**
1. "Tạo thẻ" → `[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một`, `0900000151` → lần 1 báo đỏ trong hộp "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." (không lưu; kiểm danh sách lọc "V15-M1" = không có) → bấm lại → lead **#506** (10:19).
2. Gắn khách → "Tạo khách mới" `[THỬ-V15-M1] Chị Thử Mười Lăm Một`, `0900000151` → "Tạo và gắn". Thao tác → Sang Deal: địa chỉ `Số 151 đường Thử V15, phường Thử`, Khu vực TP.Hồ Chí Minh, gõ lại Tên Deal → "Chuyển sang Deal".
3. Khối BÁO GIÁ · HOÁ ĐƠN → "Mở" → hộp "Dòng hàng & báo giá" (ô tìm ghi "Danh mục hàng hoá trống") → "Dòng tự nhập" ×3, đi ô bằng phím Tab (Tên → Quy cách → ĐVT → SL → Đơn giá → CK % → VAT %):
   - Tủ bếp dưới · Thùng MDF chống ẩm · md · **3,5** · 3.000.000 · CK 5 → 9.975.000
   - Máy hút mùi · Kính cong 70 cm · cái · 1 · 8.000.000 · CK 5 → 7.600.000
   - Bếp từ đôi · Âm bàn 2 vùng nấu · cái · 1 · 12.000.000 · CK 5 → 11.400.000
   - Cộng tiền hàng 28.975.000, Thuế 0, **Tổng cộng 28.975.000 đ**, "Bằng chữ: Hai mươi tám triệu chín trăm bảy mươi lăm nghìn đồng." — đúng.
   - Gõ SL `3.5` thành **35** (dấu chấm = dấu nghìn) → phải gõ `3,5`.
4. "Lưu dòng hàng" (chữ cam "Chưa lưu — …" mất) → "Tạo báo giá" → hộp "Tạo báo giá": Hiệu lực đến 29/12/2026, **"Chiết khấu tổng"** + "Tính theo: % tiền hàng" (cách thứ hai để CK 5%, để 0 vì đã CK từng dòng), Điều khoản thanh toán chọn mẫu "Thanh toán 100% khi ký hợp đồng." → "Tạo báo giá" → **BG-00045 v1** Nháp, 28.975.000.
5. "Đợt thanh toán" → "Sửa" → dòng có sẵn "Đặt cọc" → đổi tên `Thanh toán 100% khi ký`, số tiền `28975000`, hạn `16/12/2026` → "Lưu" → "Thanh toán 100% khi ký · hạn 16/12/2026 · 0 đ / 28.975.000 đ".
6. BG-00045 → "→ Lập đơn" → hộp "Lập đơn hàng" → "Lập đơn hàng" → **DH-00044** Mới (BG → Chấp nhận) → "→ Lập hoá đơn" → hộp "Lập hoá đơn" (Hạn thanh toán mặc định **21/12/2026**, không theo hạn đợt 16/12) → "Lập hoá đơn" → **HD-00066** "Chưa thu" 28.975.000; Công nợ còn nợ 28.975.000. Không ghi thu (việc K1 của Kế toán) — đã nhắn K.
7. Bấm bước "Đã ký hợp đồng" → hộp "Chuyển sang "Đã ký hợp đồng"?" → "Còn thiếu: 5 việc bắt buộc chưa xong: Bản hợp đồng, Bản vẽ 2D, Tạo sự kiện… · 6 việc khác chưa xong · Chưa thu tiền cọc (đã thu 0 đ)" → "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn": Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Hình ảnh thực tế ("Cần điền form"), Bản vẽ 3D. **Việc "Báo giá" không còn trong danh sách** (đã tự xong khi tạo báo giá; P0b bỏ "Cần tệp" có tác dụng).
8. "Xong" từng việc (mỗi lần chờ 10–15 giây) → "Điền phiếu khảo sát": ô "Ảnh hiện trạng" **không còn dấu \*** (P0b) → điền Địa chỉ công trình, Ngày khảo sát 14/12/2026, Người khảo sát "Thử Sale", Nhà phố, Chữ L, Nhu cầu khách → "Lưu và xong việc" → hộp "Đã xong việc chặn … Không còn việc nào chặn." → "Chuyển tiếp" → thẻ sang pipeline **Khách hàng**, giai đoạn "Sản xuất", "Kết thúc 14/12/2026".
9. Thao tác → "Kế hoạch SX & VC/LĐ" → Xưởng "Công ty Nhôm Kính Phúc Đạt", Phân loại "Tủ bếp", Ngày lắp 23/12/2026 (tự điền, Hoàn thiện 21/12, dải Kế hoạch 17/12 · Gia công 19/12 · H.thiện 21/12 · Giao 22/12 · Lắp 23/12), Đội lắp "— Xưởng chọn sau —" (vì S5), tick "Đã kiểm tra, thông tin đúng" → "Bàn giao Sản xuất" → băng xanh "Đã bàn giao Sản xuất." (10:31).
10. Tải lại → tab "Phát sinh" → "Hành trình deal": SẢN XUẤT **#47** Tiếp nhận lệnh, hạn 21/12/2026, **"Chưa giao"** · Phúc Đạt; LẮP ĐẶT "Chưa có"; SỰ KIỆN #26 Lắp đặt 23/12, #27 Hoàn thiện SX 21/12. Nhắn X (SendMessage) 10:3x kèm mã.

**Kết cục:** Đạt một phần. Đi trọn lead → SX #47. Chiết khấu từng dòng đúng tiền. Chốt **không cần thu** đợt 100% (chỉ cảnh báo "Chưa thu tiền cọc", bấm "Vẫn chuyển" qua được).
**Chức năng dùng:** Tạo thẻ, Tạo khách mới, Sang Deal, Dòng hàng & báo giá (CK %), Tạo báo giá, Đợt thanh toán, Lập đơn, Lập hoá đơn, cổng chuyển giai đoạn, Phiếu khảo sát, Kế hoạch SX & VC/LĐ.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- SL thập phân phải gõ dấu phẩy; gõ dấu chấm bị nhân 10 mà không báo — *gây phiền* (dễ báo giá sai tiền).
- Đợt "Thanh toán 100% khi ký" chưa thu mà vẫn chốt / bàn giao SX được (chỉ cảnh báo) — *gây phiền*, chưa rõ đúng ý (cổng tiền ở cột Vận chuyển, vòng 13 S5).
- Hạn hoá đơn mặc định +7 ngày (21/12), không theo hạn đợt (16/12) — *nhỏ* (lặp v13).
- Thẻ SX mới vẫn "Chưa giao" phụ trách — *gây phiền* (lặp v13 S4).
- Mỗi lần "Xong" việc chờ 10–15 giây khi CSDL nghẽn; tạo thẻ lần đầu không lưu — *gây phiền* (môi trường).
**Đề xuất:** ô SL nhận cả "3.5" là 3,5 khi có đúng một dấu chấm và ≤ 2 số lẻ (hoặc báo "Bạn gõ 35?"). Giữ như cũ: dấu phẩy, kèm chữ gợi ý dưới ô.
**Trao đổi:** SendMessage K (HD-00066 để ghi thu, 10:2x), X (SX #47, 10:3x), PM gốc (S5, nghẽn).

## S4 — M5: đổi người phụ trách deal sang Nguyễn Quản Trị · Lượt 1 / Kinh doanh · #508 — **Lỗi (chặn việc, có thể do CSDL nghẽn)**

**Diễn biến:**
1. Tạo thẻ `[THỬ-V15-M5] Tủ áo cánh lùa — anh Thử Mười Lăm Năm`, `0900000155`, 35.000.000 → lead **#508** (10:33). Tạo khách mới `[THỬ-V15-M5] Anh Thử Mười Lăm Năm`.
2. Sang Deal lần 1 (10:34): hộp ghi "Số điện thoại: Chưa có (bắt buộc)" dù vừa gõ SĐT ở hộp tạo khách → gõ lại → "Chuyển sang Deal" → **chỉ lưu một nửa**: tiêu đề và khu vực đổi (Lịch sử 3), thẻ vẫn ở Lead "Mới", không có câu báo lỗi; băng "Máy chủ đang bận…". Lần 2 giống vậy. Lần 3 (~10:45) → thành **Deal mới** #508.
3. Thao tác → "Đổi phụ trách" → hộp **"Chuyển người phụ trách"** ("Đổi người phụ trách và khu vực. Khu vực có pipeline riêng thì thẻ sang giai đoạn tương ứng của pipeline đó."), ô "Người phụ trách" liệt kê mọi nhân viên Phúc Đạt (kể cả Thử Lắp Đặt, Thử Sản Xuất), ô "Khu vực" → chọn "Nguyễn Quản Trị" → "Chuyển": nút quay vài giây rồi thôi, **hộp không đóng, không báo lỗi**, phụ trách vẫn Thử Sale. Thử 3 lần (2 lần lúc là lead, 1 lần lúc là deal), cả 3 không đổi.
4. Vì không đổi được nên **chưa thử** "người cũ còn thấy / sửa được không"; không cần nhờ P trả lại.

**Kết cục:** Lỗi — Đổi phụ trách không lưu được trong lúc CSDL nghẽn, và hộp **im lặng** (không câu lỗi, không đóng). Cần chạy lại ở lượt 2 khi CSDL hết nghẽn.
**Chưa giải được:**
- Hộp "Chuyển người phụ trách" / "Chuyển Lead sang Deal" không báo lỗi khi lưu hỏng — người dùng không biết đã lưu hay chưa — *gây phiền*.
- Sang Deal lưu một nửa (tên, khu vực đổi; giai đoạn không đổi) — *gây phiền*.
- Hộp Sang Deal mở lần nữa lại thay Tên Deal theo mẫu (phải gõ lại mỗi lần) — *nhỏ*.
**Đề xuất:** khi lưu hỏng, hộp hiện câu đỏ "Chưa lưu — máy chủ bận, thử lại" và giữ hộp mở. Giữ như cũ: băng đỏ trên trang (nhưng nói rõ "thao tác vừa rồi chưa lưu").
**Trao đổi:** SendMessage PM gốc 10:4x.

## S5 — Hộp Kế hoạch SX & VC/LĐ trên M1: ô "Người lắp nhận lệnh" (574) · Lượt 1 / Kinh doanh · #506 — **Lỗi (chặn việc)**

**Diễn biến:** (sau khi người dùng áp lại 573 + 574 lúc 10:14) #506 → Thao tác → "Kế hoạch SX & VC/LĐ" → Đội lắp "Công ty Nhôm Kính Phúc Đạt" → hiện ô **"Người lắp nhận lệnh \*"** — **trống, không có dòng nào**; chữ đỏ nguyên văn **"Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước."**; khối "LẤY HÀNG \*"; nút "Bàn giao Sản xuất" mờ. Ảnh: `anh/sale-s5-506-o-nguoi-trong.png`. Đổi Đội lắp về "— Xưởng chọn sau —" thì bàn giao được (S1).
Đối chiếu: hộp "Chuyển người phụ trách" của Sale liệt kê "Thử Lắp Đặt — Vận chuyển - Lắp đặt", "Nguyễn Ngọc Linh — Vận chuyển - Lắp đặt", "Lắp Đặt 1" — tức đơn vị **có** người phòng Lắp đặt.
**Kết cục:** Lỗi — chặn việc, y như vòng 14, dù 573/574 đã áp. Sale không lập được Lắp đặt từ deal.
**Chưa giải được:** danh sách người lắp rỗng — **chặn việc**. Đoán (không đọc mã): lọc theo một quyền Lắp đặt mà chưa ai trong Phúc Đạt có, hoặc Sale không được đọc danh sách đó.
**Đề xuất:** như vòng 14 — câu đỏ nêu quyền cụ thể đang thiếu (tên quyền) để quản trị biết cấp gì.
**Trao đổi:** SendMessage PM gốc 10:3x.

## S2 — M2: tạo lead trùng SĐT khách cũ · Lượt 1 / Kinh doanh · #504 — **Đạt một phần**

**Diễn biến:**
1. CRM — Kinh doanh → nút "Tạo thẻ" → hộp "Tạo mới · CRM — Kinh doanh": Tiêu đề `[THỬ-V15-M2] Tủ giày — anh Thử Mười Ba Một`, SĐT khách `0900000131` → nút "Tạo".
2. Gõ SĐT xong **không có cảnh báo trùng**; bấm Tạo → mở ngay lead **#504**, tiêu đề tự thêm " — 0900000131", khối Khách hàng "Chưa gắn khách". Không tự gắn vào khách cũ.
3. Khối KHÁCH HÀNG → "Gắn khách" → ô "Tìm khách có sẵn theo tên hoặc…" → gõ `0900000131` → ra đúng một dòng `[THỬ-V13-N1] Anh Thử Mười Ba Một · 0900000131` → "Gắn". Khối khách hiện tên, SĐT, địa chỉ cũ.
4. "Hồ sơ" → trang khách: "SỐ THẺ 3", "KHÁCH TRÙNG SĐT 0"; "Các thẻ của khách": #504 (Lead, Mới), SX #45, deal #473. Báo giá · Đơn · Hoá đơn của #473 (tổng 27.993.600, còn nợ 13.996.800) hiện ở hồ sơ.
5. Ô tìm trên cùng ("Tìm lead / deal theo tên, SĐT, #số…") gõ `0900000131` → chỉ ra **#504** (vì SĐT nằm trong tiêu đề), **không ra deal cũ #473**.

**Kết cục:** Đạt một phần. Gom về một khách được (bằng tay, qua Gắn khách). Hệ thống **không báo trùng** khi tạo lead bằng SĐT khách đã có.
**Chức năng dùng:** Tạo thẻ, Gắn khách (tìm theo SĐT), Hồ sơ khách, ô tìm trên cùng.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Tạo lead với SĐT đã có khách: không báo "SĐT này đã có khách …", không tự gợi ý gắn — Sale dễ tạo khách trùng — *gây phiền*.
- Ô tìm trên cùng tìm SĐT trong **tiêu đề** thẻ, không tìm SĐT của khách gắn với thẻ (lặp S9 vòng 13) — *gây phiền*.
**Đề xuất:** khi gõ SĐT ở hộp Tạo thẻ mà đã có khách, hiện dòng "Đã có khách … — gắn vào khách này?" (tick sẵn). Giữ như cũ: lead mới chưa gắn, Sale tự Gắn khách.
**Trao đổi:** không cần.

## S3 — M3: deal thua kèm lý do → mở lại → lịch sử · Lượt 1 / Kinh doanh · #505 — **Đạt**

**Diễn biến:**
1. Tạo thẻ `[THỬ-V15-M3] Vách kính văn phòng — Công ty Thử Mười Lăm Ba`, SĐT `0900000153`, Giá trị 40.000.000 → lead **#505**.
2. Gắn khách → "Tạo khách mới" → Tên khách `[THỬ-V15-M3] Công ty Thử Mười Lăm Ba`, Số điện thoại (ô **trống, phải gõ lại** dù lead đã có SĐT) → "Tạo và gắn".
3. "Thao tác" → "Sang Deal" → hộp "Chuyển Lead sang Deal": Địa chỉ `Số 153 đường Thử V15, phường Thử`, Khu vực "TP.Hồ Chí Minh" (bắt buộc), Tên Deal tự đổi theo mẫu "Tên khách - Địa chỉ - Số điện thoại" → gõ lại tên → "Chuyển sang Deal" → Deal mới, hạn thẻ 16/12/2026.
4. "Thao tác" → "Thua" → hộp **"Lý do chuyển sang "Thua""** (bắt buộc chọn): Giá cao / Chọn đơn vị khác / Không liên lạc được / Chưa có nhu cầu / Khác / Lý do khác… → chọn "Chọn đơn vị khác" → "Xác nhận chuyển".
5. Đầu thẻ: nhãn "Thua", "Kết thúc 14/12/2026", dòng **"Lý do thua / huỷ: Chọn đơn vị khác"**, nút "Mở lại"; băng vàng "Thẻ đã kết thúc, còn 12 việc chưa xong." + nút "Đóng việc còn mở".
6. "Mở lại" → hộp "Mở lại thẻ" ("Thẻ về lại giai đoạn "Deal mới" … Lý do thua / huỷ được gỡ khỏi thẻ, vẫn còn trong dòng thời gian.") → "Mở lại thẻ" → hộp thứ hai **"Lý do mở lại thẻ, về giai đoạn "Deal mới""**, ô "Lý do *" → gõ `Khách gọi lại, đơn vị kia báo trễ 2 tháng (thử V15)` → "Xác nhận chuyển" → thẻ về "Deal mới".
7. Tab "Lịch sử (7)": "Chuyển Thua → Deal mới · Lý do: Khách gọi lại…", "Chuyển Deal mới → Thua · Lý do: Chọn đơn vị khác", các dòng chuyển Lead → Deal, sửa tiêu đề, "Sửa đối tác", "Tạo bản ghi" — có người và giờ.
8. Báo cáo CRM → Nhân viên Lead/Deal → số "Thua" của Thử Sale = 1 (chỉ #477 cũ) → #505 đã mở lại **không** bị đếm thua — đúng.

**Kết cục:** Đạt.
**Chức năng dùng:** Tạo thẻ, Tạo khách mới, Sang Deal, Thua (lý do), Mở lại (lý do), Lịch sử, Báo cáo.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Lần đầu bấm "Mở lại thẻ" rồi bấm ra ngoài: hộp thứ hai (lý do) đóng **không báo gì**, thẻ vẫn "Thua" — người dùng tưởng đã mở lại — *nhỏ*.
- Hộp "Tạo khách mới" không điền sẵn SĐT đã gõ ở lead — *nhỏ*.
- Hộp Sang Deal vẫn thay Tên Deal theo mẫu (lặp v10–v14) — *nhỏ*.
- Lịch sử ghi gắn khách là "Sửa đối tác" — chữ khó hiểu với Sale — *nhỏ*.
**Đề xuất:** gộp hai hộp mở lại thành một (ô lý do ngay trong hộp "Mở lại thẻ"). Giữ như cũ: hai bước, nhưng hộp 2 không đóng khi bấm ra ngoài.
**Trao đổi:** không cần.

## S6 — Báo cáo CRM · Lượt 1 / Kinh doanh — **Đạt một phần**

**Diễn biến:**
1. Menu trái "Báo cáo" (nhóm BÁO CÁO) → trang "Báo cáo CRM — Kinh doanh", tab "Tổng hợp", kỳ mặc định "Tháng này". Nút kỳ: Hôm nay / Tuần này / Tuần trước / Tháng này / Tháng trước / 30 ngày / Quý này / Năm nay / Tuỳ chỉnh.
2. Tháng này: thẻ tóm tắt THẺ MỚI **38**, ĐÃ CHỐT **23** (1,4 tỷ), THUA / HUỶ 2, TỈ LỆ CHỐT **79 %**. Bảng "Theo nhân viên" ngay dưới: Tổng cộng Mới **45**, Chốt **27**, Thua 2, Tỉ lệ chốt **93%**. Hai chỗ **lệch nhau** trên cùng trang, cùng kỳ.
3. "Tháng trước": mọi số = 0 (dữ liệu thử đều từ 12/2026 — hợp lý). "Tuỳ chỉnh": hiện hai ô ngày 01/11/2026 – 30/11/2026, địa chỉ trang mang `?from=…&to=…`.
4. Lọc theo người: tab "Nhân viên Lead/Deal" → bảng mỗi người một dòng (Lead nhận, Chuyển deal, Lên khách, Chốt, Thua, Giá trị chốt, Lead → Deal, Deal → Khách, Đang mở); "Bấm một số để xem danh sách thẻ" → bấm số Thua của Thử Sale → hộp "Thua — Thử Sale · 1 thẻ" liệt kê #477. Không có ô chọn một người để lọc cả trang.
5. Xuất CSV: có nút "Xuất CSV" ở góc phải trang và trong bảng Nhân viên Lead/Deal. **Không bấm** (luật phiên không tự tải tệp về máy) → phần tải tệp: Không thử được.

**Kết cục:** Đạt một phần. Lọc theo kỳ, theo người (bấm số) chạy được; số trên thẻ tóm tắt lệch bảng.
**Chưa giải được:** Thẻ tóm tắt (38 / 23 / 79%) lệch bảng dưới (45 / 27 / 93%) cùng kỳ — người đọc không biết tin số nào — *gây phiền*. Chưa rõ hai chỗ đếm khác nhau theo gì (ngày tạo hay người phụ trách); trang không ghi.
**Đề xuất:** ghi chú nhỏ dưới mỗi số "đếm theo …", hoặc cho hai chỗ cùng một cách đếm. Giữ như cũ được nếu có ghi chú.
**Trao đổi:** không cần.

## S7 — @Xưởng / @Lắp đặt trong bình luận deal · Lượt 1 / Kinh doanh · #505 — **Lỗi (gây phiền)**

**Diễn biến:**
1. Deal #505 → tab "Bình luận" → ô "Aa — @ nhắc tên, / lệnh nhanh" → gõ `@` → gợi ý: "Tất cả — người phụ trách và người tham gia", Nguyễn Quản Trị, Thử Kế Toán. Gõ `@Thử S`, `@Thử L` → **không ra gợi ý nào**.
2. Gửi bình luận @Nguyễn Quản Trị 10:12 ghi lại việc này.
3. Đường vòng: tab "Thành viên (1)" → "Thêm thành viên" → hộp "Thêm thành viên" (lọc Phòng ban / Khu vực / Quyền mặc định "Tham gia", ô tìm) → gõ "Thử" → tick Thử Lắp Đặt, Thử Sản Xuất → "Đưa người vào danh sách chờ" → "Thêm 2 thành viên" → "Thành viên (3)" (hai người vai Tham gia).
4. Bình luận gõ `@` lại → vẫn **không có** tên Thử Sản Xuất / Thử Lắp Đặt (sau khi tải lại trang còn mỗi "Tất cả"). Chọn "@Tất cả" → gửi bình luận hỏi hai người có nhận chuông không (10:16).
5. Máy chủ chậm: bấm gửi không thấy dấu đang gửi, bấm nút gửi lần nữa → **bình luận lên hai lần**.

**Kết cục:** Lỗi — gây phiền (lặp v12–v14). Không @ được đích danh xưởng / đội lắp, kể cả khi họ đã là thành viên thẻ. Đường vòng: thêm làm thành viên rồi @Tất cả.
**Chưa giải được:**
- Gợi ý @ không có Thử Sản Xuất / Thử Lắp Đặt, kể cả khi là thành viên — *gây phiền*.
- Gửi bình luận khi máy chủ chậm: không có dấu "đang gửi", dễ gửi trùng — *nhỏ*.
**Đề xuất:** gợi ý @ gồm mọi thành viên thẻ + phụ trách các thẻ SX / LĐ của deal. Giữ như cũ: @Tất cả.
**Trao đổi:** bình luận #505 10:12 (@Nguyễn Quản Trị), 10:16 (@Tất cả, trùng 2 lần). Chờ X / L xác nhận chuông.

## Lượt 2 — chạy lại đường thao tác · Kinh doanh · 14/12/2026 ~10:50–11:25

Đi đúng chữ trong `duong/crm.md`. CSDL vẫn chậm (mỗi bước 10–30 giây); 565→574 được người dùng áp lại ~10:55 (PM gốc báo).
Thẻ mới lượt 2: deal M5 **#508** → **SX #48** (BG-00046, DH-00045, HD-00067, 31.350.000); deal **#512** `[THỬ-V15-L2] Kệ tivi — chị Thử Mười Lăm Sáu` (0900000156); lead **#514** (M2 lượt 2, gắn khách `[THỬ-V13-N1]`).

| Đường | Lượt 2 | Ghi |
|---|---|---|
| Tạo lead mới | Đạt | #512, #514 |
| Gắn khách cũ | Đạt | #514. **Mới:** hộp "Tạo mới" nay báo vàng ngay dưới ô SĐT: "Khách này đang có thẻ #504 (Mới, Thử Sale)" · nút "Mở thẻ" · "Vẫn tạo thẻ mới được nếu đây là nhu cầu khác." (ảnh `anh/sale-l2-bao-trung-sdt.png`). Lượt 1 không báo — lúc đó khách chỉ có deal đã chốt #473 (chưa rõ: báo theo thẻ đang mở, hay do 565→574 áp lại) |
| Tạo khách mới | Đạt | #512 |
| Chuyển lead sang deal | Đạt | #512 lần 1 qua |
| Báo giá nhiều dòng có chiết khấu | Đạt | #508: 2 dòng CK 5% → 31.350.000. "Lưu dòng hàng" lần 1 báo đỏ **trong hộp** "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." → bấm lại qua |
| Chia đợt thanh toán | Đạt | #508 |
| Lập đơn hàng và hoá đơn | Đạt | DH-00045, HD-00067. Hộp đóng bằng nút "Đóng" (phím Esc đóng cả thẻ) |
| Chốt deal | Đạt | #508 (Loại tủ chọn "Khác" cho tủ áo) |
| Bàn giao sản xuất | Đạt | #508 → SX #48 "Chưa giao" |
| Thua có lý do / Mở lại / Lịch sử | Đạt | #512 |
| Thêm thành viên | Đạt | #512 (Thử Sản Xuất) |
| Bình luận nhắc người | Đạt một phần | #512: gợi ý vẫn không có Thử Sản Xuất dù là thành viên; @Tất cả gửi 1 lần lên 1 bình luận (11:20) |
| Báo cáo theo kỳ và người | Đạt | Lượt 2 **khớp**: thẻ tóm tắt Thẻ mới 49 · Đã chốt 29 · 94% = bảng Mới 49 · Chốt 29 · 94%. Chỗ lệch lượt 1 nhiều khả năng do CSDL nghẽn lúc tải → hạ S6 thành ghi chú *nhỏ* |

**Chạy lại tình huống Lỗi sau khi áp lại 565→574:**
- **S5 (#506, rồi #508):** vẫn **Lỗi — chặn việc**. Đội lắp "Công ty Nhôm Kính Phúc Đạt" → "Người lắp nhận lệnh \*" không có dòng nào, chữ đỏ y nguyên. Hộp nay hiện khối SX "#47 … Gia công · Đã tiếp nhận · Thử Sản Xuất" (xưởng đã nhận SX #47). Chưa có thẻ Lắp đặt nào từ Sale.
- **S4 (#508 deal, #512 deal):** vẫn **Lỗi — chặn việc**. "Đổi phụ trách" → Nguyễn Quản Trị → "Chuyển": tổng 5/5 lần không lưu, hộp không đóng, không câu lỗi trong hộp (băng đỏ trên trang). Các thao tác ghi khác cùng lúc đều lưu → nghi lỗi riêng của nút này, không chỉ do nghẽn. Chưa thử được "người cũ còn thấy / sửa không"; không có gì nhờ P trả lại.

**Trao đổi lượt 2:** SendMessage PM gốc (S5, S4), X (SX #48). Chưa nhận trả lời của X / L về chuông @Tất cả (S7).

## Tổng kết Sale vòng 15

| Tình huống | Kết quả cuối |
|---|---|
| S1 M1 lead → bàn giao SX | Đạt một phần (#506 → SX #47; lượt 2 #508 → SX #48 Đạt) |
| S2 M2 lead trùng SĐT | Đạt một phần (lượt 2: có báo trùng khi khách có thẻ đang mở) |
| S3 M3 thua → mở lại → lịch sử | Đạt |
| S4 M5 đổi phụ trách | Lỗi (chặn việc) |
| S5 ô Người lắp nhận lệnh (574) | Lỗi (chặn việc) |
| S6 Báo cáo CRM | Đạt một phần (CSV chưa tải — luật phiên) |
| S7 @Xưởng / @Lắp đặt | Lỗi (gây phiền) |

Đếm: **Đạt 1 · Đạt một phần 3 · Lỗi 3 · Không thử được 0.**

### S4 — bổ sung ~11:30 (sau khi PM gốc đọc log API)

PM gốc báo: lệnh "Chuyển" trả **403** (máy chủ từ chối quyền), không phải do máy chủ bận. Thử lại trên #512 một lần: "Đổi phụ trách" → Nguyễn Quản Trị → "Chuyển" → chờ 15 giây → "Huỷ" đóng hộp → trên trang thẻ, ngay dưới "Tiến trình Deal", có băng đỏ nguyên văn: **"Vị trí mới nằm ngoài phạm vi của bạn"**. Ảnh: `anh/sale-s4-512-ngoai-pham-vi.jpg`. (Các lần trước tôi đọc nhầm băng "Máy chủ đang bận…" của danh sách phía sau là lỗi của hộp.)

S4 ghi lại thành **hai vấn đề**:
1. Vai Kinh doanh **không chuyển được deal của mình sang người khác** ("Vị trí mới nằm ngoài phạm vi của bạn"). Có thể đúng luật (Sale chỉ trong phạm vi của mình), **cần người có quyền chốt**. Nếu đúng luật thì hộp không nên liệt kê người ngoài phạm vi. Mức: **chặn việc** nếu Sale cần bàn giao khách giữa chừng.
2. Hộp "Chuyển người phụ trách" không hiện câu lỗi **trong hộp**: câu đỏ nằm trên trang phía sau, bị hộp che, nên người dùng tưởng máy chủ treo — *gây phiền*.

**Đề xuất:** (1) ô "Người phụ trách" chỉ liệt kê người Sale được chuyển cho; hoặc thêm nút "Nhờ quản lý chuyển". (2) Câu lỗi hiện ngay trong hộp. Giữ như cũ: băng đỏ trên trang, nhưng hộp tự đóng khi lỗi để thấy băng.
Kết quả S4 giữ **Lỗi**; đếm cuối không đổi: Đạt 1 · Đạt một phần 3 · Lỗi 3 · Không thử được 0.

## Lượt 3 (sau áp lại 566/573/574) — S5 · Kinh doanh · #506 → **Lắp đặt #9** — **Đạt một phần**

**Diễn biến:** tải mới deal #506 → "Thao tác" → "Kế hoạch SX & VC/LĐ" → Đội lắp "Công ty Nhôm Kính Phúc Đạt" → ô **"Người lắp nhận lệnh \*"** nay **có danh sách**, không còn chữ đỏ → chọn "Thử Lắp Đặt" → "LẤY HÀNG \*" 22/12/2026, "Sáng" (tự điền 08:00) → "Ghi chú cho đội lắp" → nút **"Lưu kế hoạch"** (trước là "Bàn giao Sản xuất", vì SX #47 đã có) → băng xanh **"Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo."**; tab Thành viên tăng lên (2).
Tải lại → tab "Phát sinh" → "Hành trình deal": **LẮP ĐẶT #9** "[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một" · Tiếp nhận · Hạn 22/12/2026 · **Thử Lắp Đặt** · Công ty Nhôm Kính Phúc Đạt ("Bạn chỉ xem được tóm tắt thẻ này"). Không còn "Chưa giao".

**Kết cục:** Đạt một phần. Lập được Lắp đặt có người nhận đúng.
**Chưa giải được:**
- Danh sách "Người lắp nhận lệnh" liệt kê **mọi nhân viên Phúc Đạt** (28 người: kế toán, kinh doanh, nhân sự…), không chỉ người lắp — dễ chọn nhầm — *gây phiền*.
- Người **chọn sẵn** là "[THỬ-V13-H] Nhân viên mới" (tên đầu theo ABC), không phải người lắp mặc định — *gây phiền* (bấm Lưu luôn là giao nhầm).
- Danh sách không có dòng trống → **không thử được** "bỏ trống thì nút lưu chặn".
**Đề xuất:** chỉ liệt kê người có quyền Lắp đặt (hoặc đưa họ lên đầu, có nhóm "Đội lắp"), chọn sẵn người mặc định của cột Lắp đặt; nếu chưa có mặc định thì để trống + bắt chọn. Giữ như cũ: danh sách đủ người, nhưng không chọn sẵn.
**Trao đổi:** SendMessage PM gốc, L (thẻ #9). L xác nhận: thẻ #9 có trong Danh sách của Thử Lắp Đặt (nhãn "MỚI"); chuông 14:54 "Kế hoạch lắp đặt [Lắp đặt – Vận chuyển #9] … Bấm "Tiếp nhận" khi nhận lệnh.", bấm mở đúng thẻ; L Tiếp nhận 14:57; "Lên lịch giao" bị chặn đúng vì SX #47 còn Gia công (chờ xưởng chuyển tới "Hoàn thành – đóng gói").

Đếm cuối (S5 từ Lỗi → Đạt một phần): **Đạt 1 · Đạt một phần 4 · Lỗi 2 · Không thử được 0.**

## Lượt 4 (sau áp 577 + sửa giao diện) — S5 ô người lắp · Kinh doanh · #508 → **Lắp đặt #10** — **Đạt một phần**

**Diễn biến:** tải mới deal M5 #508 (đã có SX #48, chưa có Lắp đặt) → "Thao tác" → "Kế hoạch SX & VC/LĐ" → Đội lắp "Công ty Nhôm Kính Phúc Đạt" → ô "Người lắp nhận lệnh \*" mở ra ở dòng trống **"— Chọn người lắp —"** (không tự chọn người đầu ABC) — đúng. Điền "LẤY HÀNG" 22/12/2026 "Sáng" → nút "Lưu kế hoạch" **mờ**; bấm vào không lưu gì → **chặn đúng** (nhưng không có chữ nào nói vì sao mờ). Chọn "Thử Lắp Đặt" → "Lưu kế hoạch" → băng xanh "Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo." → tải lại → "Hành trình deal": **LẮP ĐẶT #10** "[THỬ-V15-M5] Tủ áo cánh lùa — anh Thử Mười Lăm Năm" · Tiếp nhận · Hạn 22/12/2026 · **Thử Lắp Đặt** · Công ty Nhôm Kính Phúc Đạt.

**Danh sách người (17):** [THỬ-V13-H] Nhân viên mới, [THỬ-V15] Nhân Viên Mười Lăm, [THỬ-V15] Nhân Viên Mười Lăm Hai, admin cửa, Hoàng Thị Phượng Vân, Kế toán cửa, Lắp Đặt 1, Minh sản xuất cửa, Nguyễn Ngọc Linh, Nguyễn Quản Trị, Nhân Sự, Sản Xuất Bình, Thử Kế Toán, Thử Lắp Đặt, Trần Thị Hồng Phượng, Tu Nguyen Luu 01, Xưởng gia công Phúc Đạt.
Đã mất khỏi danh sách so với lượt 3: Thử Sale, Hoàng Dương, Linh, Lê Minh Tiển, Nhiên ( Phúc Đạt ), NVKD - NGUYỄN ĐIỀN, Rốt Trần, Sale Admin Nhã, Thanh Ngân, Trần Hoàng Danh, Vũ Pd.

**Kết cục:** Đạt một phần (lần xem lại câu nhắc: Đạt).
**Chưa giải được:**
- ~~Còn 2 người phòng Kinh doanh~~ — **không phải lỗi**: PM gốc kiểm, "Trần Thị Hồng Phượng" và "[THỬ-V15] Nhân Viên Mười Lăm" có **vai Nhân viên** (có quyền chuyển cột Lắp đặt); "— Kinh doanh" trong hộp đổi phụ trách là **phòng ban**, không phải vai. Đúng luật 577.
- Danh sách vẫn có nhiều người không phải đội lắp (Kế toán cửa, Thử Kế Toán, Nhân Sự, Hoàng Thị Phượng Vân — Kế toán, Tu Nguyen Luu 01 — Kế toán…), chắc vì có quyền chuyển cột Lắp đặt (quản trị / quyền riêng tạm) — *nhỏ*.
- ~~Nút "Lưu kế hoạch" mờ mà không có câu nhắc~~ — **đã sửa**: xem lại trên deal #512 (chưa có Lắp đặt; chỉ xem, không lưu) → chọn Đội lắp Phúc Đạt → ô "— Chọn người lắp —" và ngay dưới có chữ **"Chọn người lắp để lưu kế hoạch."**; nút "Bàn giao Sản xuất" mờ. Đóng hộp không lưu.
**Trao đổi:** SendMessage PM gốc.

Đếm cuối không đổi: **Đạt 1 · Đạt một phần 4 · Lỗi 2 · Không thử được 0.**
