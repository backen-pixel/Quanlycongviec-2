# Vòng 16 — Sale (S), Thử Sale

Phiên thử vai Sale, 14/12/2026 từ ~17:20. Claude in Chrome "Browser 1", tab mới của phiên, `sale.localhost:5174`.
Vào trang đã đăng nhập sẵn: góc phải "Thử Sale · Kinh doanh". Công ty: Công ty Nhôm Kính Phúc Đạt.
Máy chủ chậm lúc ~17:31–17:34 (tải lại trang mất 20–30 giây, menu trái thiếu mục trong lúc tải); không gặp băng "Máy chủ đang bận".

Thẻ dùng: lead **#517** (S1), **#519 / #520** (S1, P tạo), deal **#518** (S3, BG-00047), deal **#521** (S2, BG-00048 → SX #50), deal #421 (S6 → SX #49), deal **#476** `[THỬ-V13-N4]` → **Lắp đặt #12** (S4, S5), lead #517 (S5).

## S1 — 575: lead chưa có phụ trách, giao sau · Lượt 1 / Kinh doanh · #517, #519, #520 — **Đạt một phần**

(Phần Sale tự làm bị chặn — mục 1–4 dưới. P tạo hộ hai lead chưa giao rồi giao cho Thử Sale — mục 5–7.)

**Diễn biến:**
1. CRM → Danh sách → "Tạo thẻ" → hộp "Tạo mới · CRM — Kinh doanh". Ô "Người phụ trách" có dòng **"— Chưa giao —"** (đứng đầu), mặc định "Thử Sale (tôi)".
   Gõ `[THỬ-V16] S1 Giao phụ trách sau — anh Thử Mười Sáu Một`, SĐT `0900000161`, chọn "— Chưa giao —" → "Tạo" → chữ đỏ trong hộp, nguyên văn: **"Không có quyền tạo bản ghi ở vị trí này"**. Bấm "Tạo" lần 2: y vậy. Không lưu.
2. Cách khác: Kanban → Lead → cột "Mới" → "Tạo nhanh" → gõ tiêu đề, Enter → thẻ **#517** tạo được, nhưng phụ trách tự là **Thử Sale** (ô tạo nhanh không có chỗ chọn người).
   #517 → tab Công việc: "Việc (0/12)", mỗi việc có nhãn "Giao cho bạn".
3. Thử bỏ phụ trách: Thao tác → "Đổi phụ trách" → hộp "Chuyển người phụ trách" → ô "Người phụ trách" chọn "— Chưa giao —" → "Chuyển" → hộp không đóng; phía sau hộp có băng đỏ nguyên văn **"Vị trí mới nằm ngoài phạm vi của bạn"** (đọc được khi hộp còn mở; bấm "Huỷ" thì băng mất). Thử 2 lần, cả 2 không đổi.
4. Nhắn điều phối (17:2x) nhờ P tạo lead `[THỬ-V16] S1b` phụ trách "Chưa giao" rồi giao cho Thử Sale.
5. ~17:39 thấy trên bảng Lead hai thẻ mới **#519 `[THỬ-V16] S1b`** và **#520 `[THỬ-V16] S1c`** (Nguyễn Quản Trị tạo), phụ trách TS. Chuông (99+), mục mới nhất:
   - 17:30 "Bạn được giao [CRM — Kinh doanh #519] [THỬ-V16] S1b — bởi Nguyễn Quản Trị"
   - 17:31 "Bạn được giao [CRM — Kinh doanh #520] [THỬ-V16] S1c — bởi Nguyễn Quản Trị"
   - 17:31 ×3 "**Bạn có việc mới**: Tư vấn lần 1 / 2 / 3 — [CRM — Kinh doanh #520] [THỬ-V16] S1c"
6. **#520** (lịch sử: 17:31 tạo; 17:31 "Phụ trách: chưa giao → Thử Sale"): bấm chuông "Tư vấn lần 1" → mở đúng #520. Việc (0/12); "Theo người": **Thử Sale 0/3** (3 việc cột "Mới", nhãn "Giao cho bạn") + **Chưa giao 0/9** (việc các cột sau).
   Đối chiếu #517 (tạo có phụ trách từ đầu): cũng **Thử Sale 0/3 + Chưa giao 0/9** → việc cột sau chỉ giao khi tới cột; #520 giống hệt thẻ thường. **575 đúng.**
7. **#519** (lịch sử: 17:27 tạo; 17:29 "Phụ trách: chưa giao → Thanh Ngân"; 17:30 "Phụ trách: Thanh Ngân → Thử Sale"): 3 việc cột "Mới" ghi người làm **Thanh Ngân** ("Theo người": Thanh Ngân 0/3, Chưa giao 0/9). Sale chỉ có chuông "Bạn được giao", **không có chuông việc mới**; thẻ của mình mà việc đang ở tay người cũ. (P báo: #519 là P giao nhầm Thanh Ngân rồi sửa; thẻ thử chính thức cho S1 là #520. Điểm #519 giữ làm ghi chú phụ.)

**Kết cục:** Đạt một phần. 575 đúng ở lần giao đầu (#520: việc trống về tay phụ trách, có chuông "Bạn có việc mới", bấm mở đúng thẻ). Nhưng Sale không tự tạo được thẻ chưa giao, và khi đổi phụ trách lần hai (#519) việc chưa làm không đi theo người mới.
**Chức năng dùng:** Tạo thẻ, Tạo nhanh (Kanban), Đổi phụ trách.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Hộp "Tạo mới" và hộp "Chuyển người phụ trách" đều **cho chọn "— Chưa giao —"** rồi mới chặn khi lưu — *gây phiền* (người dùng tưởng được). Có thể đúng luật (Sale chỉ giữ thẻ trong phạm vi mình), cần người có quyền chốt.
- Câu chặn khi đổi phụ trách vẫn nằm **sau hộp** (lặp v15 S4) — *gây phiền*.
- Câu chặn "ở vị trí này" / "Vị trí mới" khó hiểu với Sale (không nói là vì bỏ trống người phụ trách) — *nhỏ*.
- Đổi phụ trách lần hai (#519 Thanh Ngân → Thử Sale): việc chưa làm của người cũ **không chuyển** sang người mới, người mới không có chuông việc — *gây phiền*, cần người có quyền chốt (có thể cố ý: 575 chỉ lấp việc trống).
**Đề xuất:** (1) với vai không có quyền tạo thẻ chưa giao, ẩn dòng "— Chưa giao —" ở hai hộp. Giữ như cũ: để nguyên dòng, chỉ đổi câu chặn ("Bạn không được để thẻ chưa giao — nhờ quản lý") và hiện trong hộp. (2) Hộp đổi phụ trách thêm ô tick "Chuyển cả việc chưa làm của người cũ". Giữ như cũ: không chuyển, nhưng hiện dòng "3 việc vẫn ở Thanh Ngân".
**Trao đổi:** SendMessage điều phối 17:2x (nhờ P làm S1b). P làm #519, #520 (17:27–17:31); Sale nhận chuông "Bạn được giao" và "Bạn có việc mới" — thấy khi mở chuông lúc ~17:39 (mở chuông muộn, không đo được độ trễ).

## S3 — 572: đổi công ty deal có báo giá chưa thu, rồi khôi phục · Lượt 1 + lượt 2 / Kinh doanh · #518 (tạm #240) — **Đạt một phần**

**Chuẩn bị:** Tạo thẻ `[THỬ-V16] S3 Tủ bếp đổi công ty — chị Thử Mười Sáu Ba`, `0900000163`, 20.000.000 → lead **#518** (17:26).
(Tiêu đề lead tự thêm đuôi " — 0900000163".) Gắn khách → "Tạo khách mới" `[THỬ-V16] Chị Thử Mười Sáu Ba` → "Tạo và gắn".
Thao tác → "Sang Deal": địa chỉ `Số 163 đường Thử V16, phường Thử`, Khu vực TP.Hồ Chí Minh (chỉ một lựa chọn), gõ lại Tên Deal → "Chuyển sang Deal" → Deal **#518** cột **"Deal mới"** (pipeline Deal của Phúc Đạt — đúng cột).
Khối BÁO GIÁ · HOÁ ĐƠN → "Mở" → "Dòng tự nhập": Tủ bếp dưới · MDF chống ẩm · md · 4 · 5.000.000 → 20.000.000 → "Lưu dòng hàng" → "Tạo báo giá" → **BG-00047 v1 Nháp 20.000.000 đ**. Không lập đơn, không hoá đơn, không thu.

**Diễn biến lượt 1 (17:29–17:30):**
1. Thao tác → "Chuyển công ty" → hộp **"Đổi công ty của thẻ"**, chữ nguyên văn:
   - "Thẻ sang công ty nhận, ở giai đoạn tương ứng. Việc, tệp, bình luận đi theo thẻ. Đổi nhầm thì bấm Khôi phục trên thẻ."
   - Ô "Công ty nhận \*" (chỉ có "Công ty TNHH Bếp Vạn Phú Thành"), ô "Khu vực" ("Chưa chọn" — chọn công ty xong vẫn không có lựa chọn nào), ô "Lý do \*".
   - Khung vàng: "1 báo giá / đơn / hoá đơn còn mở của công ty hiện tại sẽ bị huỷ và ở lại công ty này. Công ty nhận lập lại. Khôi phục thì trả về như cũ."
   - Chữ xám: "Người phụ trách: bạn (nếu bạn làm ở công ty nhận), không thì để trống và báo quản lý công ty nhận; bạn vẫn xem được thẻ. Khách: công ty nhận đã có khách cùng SĐT thì gắn, chưa có thì chép liên hệ; khách cũ ở lại."
   - Nút "Đổi công ty" mờ tới khi chọn công ty + gõ lý do. **Không có câu chặn** (báo giá Nháp không chặn).
2. Chọn Vạn Phú Thành, lý do `Thử vòng 16: khách làm việc với Bếp Vạn Phú Thành, tạo nhầm công ty` → "Đổi công ty".
3. Sau khi đổi, thẻ vẫn mở trước mặt: mã đổi thành **#240**; dải vàng "Đã đổi công ty Công ty Nhôm Kính Phúc Đạt → Công ty TNHH Bếp Vạn Phú Thành · Thử Sale · 17:29 14/12/2026 · lý do: …" + nút "Khôi phục"; Phụ trách **"Chưa giao"**; mất dòng Khu vực, Giá trị; mất khối BÁO GIÁ · HOÁ ĐƠN; **mất nút "Thao tác"**; dải tiến trình thành một hàng gộp Lead → Deal → Khách của Vạn Phú Thành, "Deal mới" có dấu xong.
   Tab Công việc **vẫn hiện 12 việc cũ** "Việc (0/12)… Bộ mẫu đang dùng: Phúc Đạt — Lead, Phúc Đạt — Deal", nhãn "Giao cho bạn" — **màn chưa tải lại** (xem lượt 2).
4. Tab Lịch sử (sau khi khôi phục): đổi công ty ghi **"Xoá việc …" cho 24 việc** (12 việc Lead "Tư vấn lần 1/2/3" + 12 việc Deal), "Chuyển Deal mới → Chờ sale xác nhận", "Phụ trách: Thử Sale → chưa giao", mỗi dòng kèm lý do. → **576 đúng: bộ việc cũ gỡ, việc chưa xong bị xoá.** Vạn Phú Thành không sinh việc mới.
5. "Khôi phục" → dải hiện ô "Lý do khôi phục \*" + nút "Thôi" / "Về Công ty Nhôm Kính Phúc Đạt" → gõ lý do → bấm → thẻ về **#518**, Deal mới, Phụ trách Thử Sale, Khu vực, Giá trị trở lại; **BG-00047 v1 Nháp 20.000.000 đ** trở lại; Việc (0/12) của bộ Phúc Đạt — Deal. Lịch sử: "Chuyển Chờ sale xác nhận → Deal mới · Lý do: Khôi phục đổi công ty … · Phụ trách: chưa giao → Thử Sale".

**Diễn biến lượt 2 (17:31–17:34, có tải lại trang):**
- Đổi lại sang Vạn Phú Thành → **tải lại trang** → #240: tab Công việc **"Việc — Chưa có việc nào."** (đúng 576); tab Phát sinh → Hành trình deal: "#240 … **Chờ sale xác nhận** · Hạn 16/12/2026 · Chưa giao · Công ty TNHH Bếp Vạn Phú Thành". Dải tiến trình trên cùng **không có cột "Chờ sale xác nhận"** (vẫn tô "Deal mới").
- Trang Báo giá (Bán hàng → Báo giá) lúc thẻ ở Vạn Phú Thành: tìm "00047" → "Chưa có báo giá nào khớp bộ lọc … Chỉ hiện chứng từ của thẻ bạn được xem giá trị tiền." → Sale **không thấy** báo giá đã huỷ ở lại Phúc Đạt.
- Khôi phục → ngay sau đó thẻ hiện "Chưa có việc nào", khối báo giá trống → **tải lại trang** (chờ ~30 giây, máy chủ chậm) → Việc (0/12) sinh lại, BG-00047 v1 Nháp 20.000.000 đ. Đúng.

**Kết cục:** Đạt một phần. Đổi công ty và khôi phục chạy đúng (việc gỡ/sinh lại, báo giá về Nháp, phụ trách trả lại). Người đổi vẫn xem được thẻ ở công ty mới (không sửa được: mất "Thao tác").
**Chức năng dùng:** Tạo thẻ, Gắn khách / Tạo khách mới, Sang Deal, Dòng hàng & báo giá, Tạo báo giá, Chuyển công ty, Khôi phục, Lịch sử, Hành trình deal, trang Báo giá, Bình luận.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Sau "Đổi công ty" / "Khôi phục", thẻ đang mở **không tải lại** phần Công việc và Báo giá: hiện việc đã xoá (lượt 1) hoặc "Chưa có việc nào" / báo giá trống (lượt 2) tới khi tải lại trang — *gây phiền* (Sale tưởng việc không bị xoá, hoặc khôi phục làm mất báo giá).
- Hộp ghi "**Việc**, tệp, bình luận đi theo thẻ" nhưng thực tế việc chưa xong bị **xoá** (576) — *gây phiền*, câu chữ trái với kết quả.
- Ô "Khu vực" của công ty nhận không có lựa chọn nào — *nhỏ* (có thể Vạn Phú Thành chưa có khu vực).
- Dải tiến trình ở công ty mới không có cột "Chờ sale xác nhận" mà Hành trình deal ghi thẻ đang ở đó — *nhỏ*.
- Lúc thẻ ở công ty mới, Sale không thấy báo giá đã huỷ ở công ty cũ (dù là chứng từ của mình) — *nhỏ*, chưa rõ đúng ý.
- Tiêu đề lead tạo từ "Tạo thẻ" tự thêm đuôi " — <SĐT>" — *nhỏ*.
**Đề xuất:** (1) sau đổi / khôi phục, tự tải lại thẻ. (2) Sửa câu hộp: "Việc chưa xong của bộ việc công ty cũ sẽ bị xoá; khôi phục thì sinh lại. Tệp, bình luận đi theo thẻ." Giữ như cũ: giữ câu, thêm dòng vàng "N việc chưa xong sẽ bị xoá".
**Trao đổi:** bình luận #518 17:35 @Thử Kế Toán (nhờ xem K2). Gợi ý @ khi gõ "@" có: Tất cả, Nguyễn Quản Trị, Thử Kế Toán; gõ "@Thử K" thì không ra gợi ý — phải gõ "@" trần rồi chọn.

## S4 — chạy lại S5 v15: Kế hoạch SX & VC/LĐ, ô "Người lắp nhận lệnh" · Lượt 1 / Kinh doanh · #518, #508, #476 → **Lắp đặt #12** — **Đạt một phần**

**Diễn biến:**
1. #518 (Deal mới) → Thao tác → "Kế hoạch SX & VC/LĐ": chữ đỏ "Deal chưa chốt — chuyển sang cột thắng trước."; Đội lắp chọn "Công ty Nhôm Kính Phúc Đạt" (chỉ một lựa chọn ngoài "— Xưởng chọn sau —") → ô **"Người lắp nhận lệnh \*"** = **"— Chọn người lắp —"** (không chọn sẵn ai), chữ cam "Chọn người lắp để lưu kế hoạch."; danh sách **17 người** (v15: 28): [THỬ-V13-H] Nhân viên mới, 2 nhân viên [THỬ-V15], admin cửa, Hoàng Thị Phượng Vân, Kế toán cửa, Lắp Đặt 1, Minh sản xuất cửa, Nguyễn Ngọc Linh, Nguyễn Quản Trị, Nhân Sự, Sản Xuất Bình, Thử Kế Toán, Thử Lắp Đặt, Trần Thị Hồng Phượng, Tu Nguyen Luu 01, Xưởng gia công Phúc Đạt. Đóng, không lưu.
2. #508 (V15-M5, đã chốt): hộp hiện sẵn khối "#10 … Tiếp nhận · Đã tiếp nhận · Giao 22/12/2026 08:00 · Thử Lắp Đặt" (Lắp đặt đã có từ trước) → không có ô chọn người. Đóng.
3. **#476** `[THỬ-V13-N4] Lan can + cổng sắt` (đã chốt, SX #2 ở Công ty Metalla "Chờ tiếp nhận", chưa có Lắp đặt) → "Kế hoạch SX & VC/LĐ" → Đội lắp Phúc Đạt → ô người: "— Chọn người lắp —", cùng 17 người.
   - Bấm "Lưu kế hoạch" khi **chưa chọn người**: nút mờ, không lưu — đúng (v15 không thử được).
   - Chọn "Thử Lắp Đặt", LẤY HÀNG `21/12/2026` "Sáng", ghi chú `[THỬ-V16] S4: Sale lập kế hoạch lắp từ deal #476` → "Lưu kế hoạch" → băng xanh **"Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo."**
   - Tab Phát sinh → Hành trình deal: LẮP ĐẶT **"Chưa có"** → tải lại trang → **"#12 [THỬ-V13-N4] Lan can + … · Tiếp nhận · Hạn 21/12/2026 · Thử Lắp Đặt · Công ty Nhôm Kính Phúc Đạt"**; SỰ KIỆN #17 Lắp đặt 22/12 (Lên lịch), #18 Hoàn thiện SX 19/12. Tab Thành viên: Thử Lắp Đặt (Tham gia).

**Kết cục:** Đạt một phần. Lập được Lắp đặt #12 có người nhận đúng; đã bỏ chọn sẵn, bỏ trống thì không lưu (2 điểm v15 đã sửa).
**Chức năng dùng:** Kế hoạch SX & VC/LĐ, Hành trình deal, Thành viên.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Danh sách người lắp vẫn có người không làm lắp (Kế toán, Nhân sự, Sản xuất, quản trị) — *gây phiền* (lặp v15, đã gọn hơn: 17/28).
- Sau "Lưu kế hoạch", Hành trình deal không tự cập nhật (phải tải lại trang mới thấy LĐ #12) — *nhỏ* (cùng gốc với S3).
**Đề xuất:** chỉ liệt kê người có quyền Lắp đặt, hoặc nhóm "Đội lắp" lên đầu. Giữ như cũ: đủ người, không chọn sẵn (như hiện nay).
**Trao đổi:** bình luận #476 17:43 @Tất cả (báo L có LĐ #12, nhờ xác nhận chuông). Chưa nhận trả lời lúc ghi.

## S5 — chạy lại S4 v15 (đổi phụ trách, câu báo lỗi ở đâu) và S7 v15 (@ Xưởng / Lắp đặt) · Lượt 1 / Kinh doanh · #517, #518, #476 — **Lỗi (gây phiền)**

**Diễn biến S5a (đổi phụ trách):** #517 → Thao tác → "Đổi phụ trách" → hộp "Chuyển người phụ trách" → chọn "Nguyễn Quản Trị" → "Chuyển" → hộp **không đóng, không có chữ nào trong hộp**; câu đỏ **"Vị trí mới nằm ngoài phạm vi của bạn"** hiện trên trang thẻ, **phía sau hộp** (bị lớp mờ che, ngay dưới Tiến trình Lead). Bấm "Chuyển" lần 2: y vậy. Bấm "Huỷ" → băng đỏ vẫn còn trên thẻ, đọc được. (Cùng câu khi chọn "— Chưa giao —" ở S1.)
**Diễn biến S5b (@):**
- #518 (thành viên 1): gõ "@" → gợi ý "Tất cả — người phụ trách và người tham gia", Nguyễn Quản Trị, Thử Kế Toán. Gõ "@Thử K" → **không ra gợi ý** (phải gõ "@" trần rồi chọn).
- #476 sau khi Thử Lắp Đặt thành thành viên (Tham gia) và người nhận LĐ #12: gõ "@" → vẫn chỉ Tất cả, Nguyễn Quản Trị, Thử Kế Toán; gõ "@Thử L" → không gợi ý. **Không @ được Thử Lắp Đặt** (thử 2 thẻ). Đường vòng @Tất cả → gửi 17:43, lên 1 bình luận (không trùng như v15).

**Kết cục:** Lỗi — gây phiền (lặp v15 S4 phần 2 và S7). Câu báo lỗi đổi phụ trách vẫn nằm sau hộp; gợi ý @ không có người lắp / xưởng dù là thành viên.
**Chức năng dùng:** Đổi phụ trách, Bình luận @, Thành viên.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Câu lỗi đổi phụ trách không hiện trong hộp — *gây phiền*.
- Sale vẫn không chuyển được deal cho người khác (lặp v15) — cần người có quyền chốt đúng luật hay không.
- Gợi ý @ chỉ có quản trị + Thử Kế Toán, không có thành viên Thử Lắp Đặt; gõ chữ sau "@" thì danh sách biến mất — *gây phiền*.
**Đề xuất:** như v15: câu lỗi trong hộp; gợi ý @ gồm mọi thành viên thẻ + phụ trách thẻ SX / LĐ của deal, lọc theo chữ gõ có dấu. Giữ như cũ: @Tất cả.
**Trao đổi:** bình luận #518 17:35 @Thử Kế Toán; #476 17:43 @Tất cả.

## S6 — (X nhờ) đưa thẻ SX của deal #421 về Phúc Đạt sau khi xưởng đổi nhầm sang Hucabi (568) · Lượt 1 / Kinh doanh · deal #421 `[THỬ-V11-S] Bếp chữ L — anh Thử S` → **SX #49** — **Đạt**

**Diễn biến:**
1. Tìm "#421" → mở deal (deal thử `[THỬ-V11-S]`, giai đoạn Sản xuất). Tab Phát sinh → Hành trình deal: SẢN XUẤT "**#1** [THỬ-V11-S] … · Tiếp nhận lệnh · Hạn 17/12/2026 · Chưa giao · **Công ty Hucabi**"; LẮP ĐẶT "#4 … Tiếp nhận · Phúc Đạt".
2. Thao tác → "Kế hoạch SX & VC/LĐ" → khối SẢN XUẤT: "#1 … Công ty Hucabi · Tiếp nhận lệnh · Chờ tiếp nhận · Hạn cột: 17/12/2026" + nút **"Đổi xưởng / loại"** → khung vàng nguyên văn **"Xưởng chưa tiếp nhận — đổi được"**, ô "Xưởng" ("Giữ: Công ty Hucabi", Công ty Nhôm Kính Phúc Đạt, Công ty Metalla), ô "Phân loại" ("Giữ"), ô "Lý do \*" (mẫu "Vd: Sale chọn nhầm xưởng"), nút "Thôi" / "Đổi".
3. Chọn "Công ty Nhôm Kính Phúc Đạt", Phân loại giữ, lý do `Thử vòng 16: xưởng đổi nhầm sang Hucabi (X3), đưa về Phúc Đạt` → "Đổi" (~17:47) → chữ xanh **"Đã đổi — xưởng và Sale được báo."**; khối SX nay "**#49** [THỬ-V11-S] Bếp chữ L — anh Thử S · Công ty Nhôm Kính Phúc Đạt · Tiếp nhận lệnh · Chờ tiếp nhận · Hạn cột: 17/12/2026". Bấm "Đóng" (không bấm "Lưu kế hoạch").
4. Tải lại → Hành trình deal: SẢN XUẤT "#49 … Tiếp nhận lệnh · Hạn 17/12/2026 · Chưa giao · Công ty Nhôm Kính Phúc Đạt". Đúng.

**Kết cục:** Đạt. Sale đưa được thẻ SX về Phúc Đạt chỉ bằng giao diện, có lý do, có báo.
**Chức năng dùng:** Hành trình deal, Kế hoạch SX & VC/LĐ → Đổi xưởng / loại.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- Thẻ SX **đổi mã** mỗi lần đổi xưởng (#38 → #1 ở Hucabi → #49): xưởng / Sale đang nhớ "#38" sẽ không tìm ra — *gây phiền*.
- Thẻ SX về Phúc Đạt ở trạng thái "Chưa giao" phụ trách (lặp v13–v15) — *gây phiền*.
- Đường vào nằm sâu (Thao tác → Kế hoạch SX & VC/LĐ → Đổi xưởng / loại); thẻ SX ở Hành trình deal không có nút đổi — *nhỏ*.
**Đề xuất:** giữ mã thẻ SX khi đổi xưởng, hoặc ghi "trước là #38" trên thẻ và trong chuông. Giữ như cũ: đổi mã, nhưng Lịch sử deal ghi "SX #38 → #49".
**Trao đổi:** SendMessage phiên X ~17:48 (mã mới #49).

## S2 — sinh việc khi chuyển Lead → Deal → Khách · Lượt 1 / Kinh doanh · #521 → **SX #50** — **Lỗi (gây phiền)** ở bước lùi; các bước khác Đạt

(Làm sau khi điều phối báo P0b xong. ~17:50–18:06, máy chủ chậm ~17:56–17:58: tải lại trang 20–30 giây, hộp báo giá hiện "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.")

**Diễn biến:**
1. "Tạo thẻ" `[THỬ-V16] S2 Sinh việc khi chuyển — anh Thử Mười Sáu Hai`, `0900000162`, 15.000.000 → lead **#521** (17:50), Việc (0/12) bộ "Phúc Đạt — Lead": Mới 3 · Cold 3 · Warm 3 · Hot 3 (cột "Liên hệ không trả lời" không có việc). "Theo người": Thử Sale 0/3, Chưa giao 0/9. Gắn khách mới `[THỬ-V16] Anh Thử Mười Sáu Hai`.
2. Bấm bước "Liên hệ không trả lời" → sang ngay, không hỏi (việc Mới chưa xong). Bấm "Cold" → sang. Tải lại: "Theo người" **Thử Sale 0/6** (việc Cold về tay mình khi tới cột), không nhân đôi.
3. Thao tác → "Sang Deal" (địa chỉ, TP.HCM, gõ lại Tên Deal) → **Deal #521 "Deal mới"**, Việc (0/12) bộ "Phúc Đạt — Deal": Thử Sale 0/2 (cột Deal mới), Chưa giao 0/10. Việc Lead (12) không còn hiện. Đúng cột Deal mới.
4. **Lùi về Lead:** Thao tác → "Trả về Lead" → hộp "Lý do trả thẻ về Lead (giai đoạn "Chuyển Deal")" · "Lý do được ghi vào dòng thời gian của thẻ." → gõ lý do → "Xác nhận chuyển". Tải lại: thẻ **vẫn là Deal "Deal mới"**. Lịch sử cùng phút: "Chuyển Deal mới → Chuyển Deal · Lý do: …trả về Lead" rồi ngay "Chuyển Chuyển Deal → Deal mới · Lý do: Tự chuyển sang Deal khi tới cột "Chuyển Deal"". Thử lần 2 (17:54): y hệt. → **Không lùi về Lead được**: cột đích của "Trả về Lead" chính là cột tự chuyển sang Deal.
   Việc không nhân đôi: vẫn Việc (0/12), bộ mẫu "Phúc Đạt — Lead, Phúc Đạt — Deal" (mỗi lần tự sang Deal không sinh thêm).
5. Báo giá: "Dòng tự nhập" Tủ áo cánh mở · MDF phủ melamine · cái · 1 · 15.000.000 → "Lưu dòng hàng" → "Tạo báo giá" → **BG-00048 v1 Nháp 15.000.000 đ**.
6. Bấm bước "Đã ký hợp đồng" → hộp "Chuyển sang "Đã ký hợp đồng"?" · "Còn thiếu: 6 việc bắt buộc chưa xong: Bản vẽ 2D, Bản hợp đồng, Tạo sự kiện… · 6 việc khác chưa xong · Báo giá chưa được khách chấp nhận · Chưa thu tiền cọc (đã thu 0 đ)" → "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn":
   - **Báo giá** — nhãn "Cần minh chứng", nút "Xong" mờ, có "Ghi kết quả" / "Tải tệp" → "Ghi kết quả" → ô "Ghi chú kết quả \*" → gõ → "Lưu kết quả và xong" → xong. (P0b có tác dụng: không cần tệp; nhưng việc Báo giá **không tự xong** khi đã tạo BG-00048, khác v15.)
   - Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Bản vẽ 3D: "Xong" từng cái (mỗi lần ~5 giây).
   - Hình ảnh thực tế ("Cần điền form") → "Điền phiếu khảo sát": "Ảnh hiện trạng" **không bắt buộc** (P0b đúng). Bấm "Lưu và xong việc" lần đầu → báo nguyên văn "Đã lưu nháp. Việc "Hình ảnh thực tế" chưa điền đủ "Phiếu khảo sát": còn trống "Nhu cầu khách"" (ô ở dưới, phải cuộn mới thấy) → điền → xong.
   - Hộp "Đã xong việc chặn … Không còn việc nào chặn." → "Chuyển tiếp".
7. Thẻ sang **Khách hàng**, giai đoạn "Sản xuất", "Kết thúc 14/12/2026"; Việc (6/12), dải vàng "Thẻ đã kết thúc, còn 6 việc chưa xong." + nút "Đóng việc còn mở". Không sinh bộ việc mới cho pipeline Khách hàng.
8. Thao tác → "Kế hoạch SX & VC/LĐ" → Xưởng Phúc Đạt (danh sách: Phúc Đạt, Hucabi, Metalla), Phân loại "Khác" (Tủ bếp / Cửa / Cánh kính / Khác — **không có "Tủ áo"**), Ngày lắp 23/12 (tự điền), Đội lắp "— Xưởng chọn sau —", tick "Đã kiểm tra, thông tin đúng" → "Bàn giao Sản xuất" → băng xanh "Đã bàn giao Sản xuất." (~18:05). Tải lại → Hành trình deal: **SX #50** · Tiếp nhận lệnh · Hạn 21/12/2026 · **Chưa giao** · Phúc Đạt; LẮP ĐẶT "Chưa có"; SỰ KIỆN #35 Lắp đặt 23/12, #36 Hoàn thiện SX 21/12.

**Kết cục:** Lỗi — gây phiền ở bước lùi: "Trả về Lead" không giữ được thẻ ở Lead (tự quay lại Deal ngay), thử 2 lần. Phần sinh việc: Đạt — việc mỗi cột về tay phụ trách khi tới cột, Sang Deal sinh bộ Deal, không nhân đôi khi đi đi về về, chốt → Khách không sinh trùng.
**Chức năng dùng:** Tạo thẻ, Gắn khách, bước Tiến trình, Sang Deal, Trả về Lead, Dòng hàng & báo giá, cổng chuyển giai đoạn (Ghi kết quả, Phiếu khảo sát), Kế hoạch SX & VC/LĐ, Hành trình deal, Lịch sử.
**Hướng dẫn "?":** không mở.
**Chưa giải được:**
- "Trả về Lead" đưa thẻ vào cột "Chuyển Deal" — cột này tự chuyển sang Deal, nên thẻ không bao giờ ở lại Lead — *gây phiền* (Sale không trả được khách chưa sẵn sàng về Lead; Lịch sử ghi 2 dòng chuyển qua lại vô ích).
- Việc "Báo giá" không tự xong khi đã có báo giá trên thẻ, phải "Ghi kết quả" bằng tay — *nhỏ*.
- Phiếu khảo sát: ô bắt buộc "Nhu cầu khách" nằm dưới, báo thiếu chỉ sau khi bấm — *nhỏ* (lặp v15).
- Phân loại SX không có "Tủ áo" (chọn "Khác") — *nhỏ*.
- Thẻ SX mới vẫn "Chưa giao" phụ trách — *gây phiền* (lặp v13–v15).
**Đề xuất:** "Trả về Lead" đưa thẻ về cột Lead cuối trước "Chuyển Deal" (vd. "Hot"), hoặc cho chọn cột. Giữ như cũ: bỏ nút "Trả về Lead" khỏi menu Deal để khỏi hiểu nhầm.
**Trao đổi:** SendMessage phiên X ~18:06 (SX #50 cho X1).

## Tổng kết Sale vòng 16 (lượt 1)

**Mã cho phiên khác:** deal S3 cho Kế toán (K2) = **#518** `[THỬ-V16] S3 Tủ bếp đổi công ty — chị Thử Mười Sáu Ba`, báo giá **BG-00047** (khi ở Vạn Phú Thành mang mã #240). SX cho Xưởng (X1) = **SX #50** (deal #521). SX deal #421 về Phúc Đạt = **SX #49**. Lắp đặt cho L = **#12** (deal #476).

| Tình huống | Kết quả |
|---|---|
| S1 575 giao phụ trách sau | Đạt một phần (575 đúng ở #520; Sale không tự tạo được thẻ chưa giao; #519 việc không theo người mới) |
| S2 sinh việc khi chuyển (#521 → SX #50) | Lỗi (gây phiền): "Trả về Lead" tự quay lại Deal; sinh việc đúng |
| S3 572 đổi công ty + khôi phục (#518, BG-00047) | Đạt một phần (đúng; màn không tự tải lại, câu hộp nói "việc đi theo thẻ") |
| S4 Người lắp nhận lệnh | Đạt một phần (LĐ #12; danh sách còn người không lắp) |
| S5 đổi phụ trách + @ | Lỗi (gây phiền) |
| S6 (X nhờ) SX #421 về Phúc Đạt | Đạt (SX nay mã #49) |

Đếm: **6 tình huống · Đạt 1 · Đạt một phần 3 · Lỗi 2 · chặn việc 0.** Mã thẻ deal S3 cho Kế toán: **#518** (khi ở Vạn Phú Thành là #240), báo giá **BG-00047**.
