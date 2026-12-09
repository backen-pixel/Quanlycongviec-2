# Vòng 9: ghi chú PM – Kế toán trưởng

PM (phiên `local_40fcdc12…`), tài khoản quản trị HST "Nội thất Mẫu", `pm.localhost:5174`, Chrome "Browser 1". Ngày 09/12/2026, giờ theo máy.
Chỉ bấm giao diện. Không API / SQL / JavaScript trong trang, không sửa code, không commit.

## Nhật ký

- ~13:45 Đọc `HUONG-DAN.md`, `vong-8/ke-toan.md`, `vong-8/ghi-chu-pm.md`.
- Mở `pm.localhost:5174/ke-toan`: còn đăng nhập. Trang "Kế toán — Việc tiền cần xử lý của Công ty Nhôm Kính Phúc Đạt", 3 tab: Việc cần làm · Phải thu · Lãi gộp dự án.
  - Việc cần làm của PM: "Đợt thanh toán quá hạn", "Lắp xong chưa thu đủ" (đóng), "Deal đã chốt chưa có hoá đơn (19)" mở sẵn. Có #279 [THỬ-XUONG] Khách A (Thử Sale, Sản xuất) dùng được cho C5.
  - Trang tải chậm: ~10 giây chỉ hiện "Đang mở QLCV2…".
- ~13:46 Nhờ phiên Kế toán công nợ ghi Bước 0 (Thử Kế Toán thấy gì trước khi cấp quyền).
- 13:47 Kế toán công nợ và Kế toán kho đã tự ghi Bước 0 (mục 1) trong `ke-toan-cong-no.md`, `ke-toan-kho.md` trước khi PM cấp. Tóm tắt: `/ke-toan` vào được nhưng chỉ thấy deal mình phụ trách (#336, #369, #278); `/purchasing`, `/inventory` báo "Bạn chưa có quyền…"; #305 mở được, không có tiền, không có khối hoá đơn.

## Bước 0: cấp tạm quyền cho Thử Kế Toán (~13:48–13:50)

**Giả định của vòng thử, chờ anh Hùng chốt vai Kế toán. Không phải quyết định.**

Đường đi tìm chỗ cấp:
1. Phân hệ → "Hệ thống" → "Phân quyền & Vai trò" (`/roles`): 14 nhóm vai trò, **không có vai "Kế toán"**. Ma trận có 72 quyền, **không có quyền nào tên "ghi thu" / "chốt tiền"**. Phân hệ "Kế toán" có trong ô chọn phân hệ của vai trò nhưng ma trận không có nhóm Kế toán.
2. Không tạo vai mới. Dùng **quyền riêng của người**: ô tìm trên cùng gõ "Thử Kế Toán" → Danh sách nhân viên → bấm dòng → hồ sơ → tab "Quyền truy cập" → khối "Quyền riêng của người này — thêm / bớt so với vai trò" → nút "Thêm / bớt quyền".
3. Hộp "Quyền riêng — Thử Kế Toán · Tại Công ty Nhôm Kính Phúc Đạt": mở nhóm, bật / đổi phạm vi, "Lưu quyền riêng". Mỗi ô đổi hiện nhãn "+ Thêm riêng" hoặc "↔ Đổi phạm vi · Vai trò: …", nhóm hiện "N riêng". Dễ hiểu.

Đã cấp (công ty Phúc Đạt, 7 quyền riêng):

| Nhóm | Quyền | Vai Nhân viên có | Cấp tạm |
|---|---|---|---|
| CRM — Kinh doanh | Xem | Mình tham gia + nhóm mình | **Toàn công ty** |
| CRM — Kinh doanh | Xem giá trị tiền | Mình phụ trách | **Toàn công ty** |
| Thu mua – Kho | Xem thu mua | không | **bật** (không có phạm vi) |
| Thu mua – Kho | Lập đơn mua | không | **bật** |
| Thu mua – Kho | Duyệt đơn mua | không | **bật** |
| Thu mua – Kho | Xem kho | không | **bật** |
| Thu mua – Kho | Nhập / xuất kho | không | **bật** |

Không cấp: Kiểm kê / quản lý kho (dùng kho có sẵn), Quản lý hàng hoá, CRM Sửa / Chốt (giữ như vai), Sản xuất Xem.
"Ghi thu (chốt tiền)": **giao diện không có quyền riêng tên này**. Chờ kế toán thử ghi thu sau khi có "Xem giá trị tiền · Toàn công ty"; không ghi được thì ghi lại, không cấp thêm Sửa toàn công ty.

Số bước: 4 bấm để tới hộp (tìm, dòng, tab, nút) + 2 chọn phạm vi + 5 bật + 1 lưu. Khoảng 3 phút khi đã biết chỗ; tìm chỗ mất ~3 phút (đi nhầm vào `/roles` trước).

Phát hiện khi cấp:
- [nhỏ] Sau khi lưu, nhãn quyền riêng chỉ ghi "+ Xem", "+ Xem giá trị tiền", **không ghi nhóm (CRM) và phạm vi (Toàn công ty)**. Đọc lại không biết "+ Xem" là xem gì.
- [nhỏ] Danh sách "Vai trò được kích hoạt" lặp 7 lần "Chốt / thắng · Chỉ bản thân" … không ghi phân hệ nào.
- [gây phiền] Không có vai "Kế toán" sẵn; muốn có phải cấp từng quyền cho từng người (TRÌNH ANH HÙNG, C-01).

## Mở đầu vòng (13:51–13:57)

- 13:49 Đánh thức hai phiên kế toán (một câu: đã cấp quyền, tải lại trang).
- Mở #305: CRM — Kinh doanh → ô tìm trên cùng `#305` → Enter. Khối "Báo giá · Hoá đơn" PM thấy: BG-00022 48,8 tr; HD-00031 Thu một phần 48,8 tr; HD-00044 Chưa thu 20 tr; HD-00047 Chưa thu 8 tr; "… và 2 chứng từ nữa"; **Còn nợ 35.000.000 đ**. Thẻ "Kết thúc 03/12/2026", còn 15 việc chưa xong.
- Gõ `@` trên #305: chỉ có Tất cả, Thử Kế Toán, Thử Sale. **Thử Sản Xuất / Thử Lắp Đặt vẫn không @ được ở deal** (vòng 8 phát hiện 4 còn).
- [nhỏ] Gõ `@Thử S` (có dấu cách) không ra gợi ý; phải gõ `@Th` rồi chọn.
- **13:53 bình luận mở đầu trên #305** (@Tất cả @Thử Sale @Thử Kế Toán). Thẻ chọn:

| # | Thẻ |
|---|---|
| C1 | #292 [THỬ-CA9] (quá hạn 7 ngày, Thử Sale). #336 quá hạn lâu nhất (14 ngày) nhưng phụ trách là chính Thử Kế Toán, không có Sale để nhờ |
| C2 | #305 (HD-00031) |
| C3 | ghi nhầm vào #305 (deal A, Sale) → Đảo → ghi lại #369 (deal B) |
| C4 | #278 (-10 tr trả dư) |
| C5 | #279 [THỬ-XUONG] Khách A (đã chốt, chưa hoá đơn, Thử Sale) |
| C6 | hoá đơn lập ở C5 trên #279: ghi thu nhỏ → thử huỷ → đảo thu → huỷ |
| M1–M3, M5 | thẻ SX thử đang làm (gợi ý SX #23), NCC `[THỬ-V9] …`, kho có sẵn |
| M4 | thẻ SX thử đã kết thúc (xưởng báo số) |

- Đổi phân hệ: lần đầu bấm "Sản xuất" trong hộp phân hệ **không ăn** (vẫn ở CRM, ô tìm tìm Lead #23). Bấm lại mới sang. Cùng lúc thanh đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." Có thể máy chủ dev đang bị 5 phiên dùng cùng lúc.
- SX #23 [THỬ-CA22] ở cột Gia công, "Chờ vật tư 2", 80%, Thành viên 2.
- [nhỏ] Gõ `@` ở SX #23: lúc đầu chỉ có "Tất cả"; chờ ~3 giây mới hiện Thử Sale, Thử Sản Xuất.
- **13:56 bình luận trên SX #23** (@Thử Sản Xuất): việc M1–M4 của xưởng. Bấm gửi → nút xám, chữ còn trong ô **~25 giây** mới hiện bình luận. Không có câu "đang gửi".
- 13:57 Đánh thức Sale (#305), Xưởng (SX #23), hai phiên kế toán (#305).
- [ghi để theo dõi] Kế toán kho và xưởng **không có chỗ chung để bình luận**: Thử Kế Toán không là thành viên SX #23 và không có quyền xem Sản xuất; xưởng không mở được deal. Chờ xem kế toán kho dùng đường nào (đơn mua có bình luận không).

## P2: Lãi gộp dự án (~13:58–14:05)

1. **Diễn biến:** `/ke-toan` → tab "Lãi gộp dự án" (`?tab=lai_gop`; lần đầu bảng trống ~5 giây). Bảng: Dự án · Sale · Doanh thu trước thuế · Đặt xưởng · Mua hàng · Phí vận chuyển – lắp đặt · Phát sinh có phí · Lãi gộp · Tỷ lệ · Trạng thái. Có ô tìm + Bộ lọc.
   - #305: Doanh thu 81.800.000 đ, Mua hàng 1.090.000 đ, các cột khác "—", **Lãi gộp 80.710.000 đ (98,7%) chữ nghiêng**, "Tạm tính · Thiếu 3 nguồn". Rê chuột lên "Thiếu 3 nguồn": chú thích "Thiếu: đặt xưởng, phí vận chuyển – lắp đặt, phát sinh có phí".
   - Mọi dự án khác (#369, #367, #336, #335, #308, #307, #306 …): chỉ có Doanh thu, Lãi gộp "—", "Tạm tính · Thiếu 4 nguồn".
   - Bấm tên dự án → mở **thẻ CRM**, không mở trang Dự án. Phải Thao tác → "Mở dự án" → tab "Vật tư – Tiền".
   - Trang dự án #305, tab "Vật tư – Tiền" (tải ~15 giây, "Máy chủ hoạt động · 5018ms"): Doanh thu 81.800.000 đ (gồm thuế 0 đ) · Đã thu 46.800.000 đ · Còn phải thu 35.000.000 đ. Khối "Chi phí theo nguồn": Đặt xưởng "Chưa có số", Mua hàng "3 dòng 1.090.000 đ", Phí VC–LĐ "Chưa có số", Phát sinh có phí "Chưa có số", Tổng chi phí đã có số 1.090.000 đ. Ô "Lãi gộp": **"Chưa có giá vốn / giá đặt xưởng — còn thiếu: …"**, không có số.
   - 14:01 hỏi xưởng ở SX #23 (@Thử Sản Xuất): giá đặt xưởng #23 / #28 / #30 / #31, xưởng có chỗ nhập không. Gửi xong ô trống nhưng thanh đỏ "Máy chủ đang bận, chưa tải xong", bình luận **không hiện** sau 30 giây (kiểm lại sau khi tải lại).
2. **Kết cục:** đọc được tạm tính và thiếu gì. **Không có đường bổ sung chi phí** từ cả hai trang: các dòng "Chưa có số" không bấm được, không có nút "Nhập giá đặt xưởng". Thẻ SX #23 ô "Giá trị: Chưa nhập" (chờ xưởng trả lời có nhập được không).
3. **Chức năng:** trang Kế toán tab Lãi gộp, trang Dự án tab Vật tư – Tiền, bình luận SX.
4. **Hướng dẫn "?":** chưa mở (ghi sau).
5. **Chỗ chưa giải:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Không có chỗ nhập giá đặt xưởng / phí VC–LĐ / chi phí phát sinh; lãi gộp mãi "Tạm tính" | thiếu chức năng (hoặc chưa biết chỗ) | **chặn việc** (kế toán trưởng không ra được lãi thật) |
| Hai trang nói khác nhau: trang Kế toán hiện **80,71 tr · 98,7%** (nghiêng), trang Dự án ghi "Chưa có giá vốn", không số | cách hiển thị | gây phiền (dễ đọc nhầm lãi 98,7%) |
| Bấm dự án ở bảng Lãi gộp mở thẻ CRM, không mở trang Dự án nơi có "Chi phí theo nguồn" | đường đi | gây phiền |
| "Phát sinh có phí" thiếu dù #305 có phát sinh có phí 6 tr (HD-00048): cột này là chi phí của phát sinh hay doanh thu? Không có chú thích | chữ | nhỏ |
| Bảng "Đợt thanh toán" của dự án chỉ có 2 đợt của HD-00031; HD-00044 (20 tr), HD-00047 (8 tr), HD-00048 không có đợt nào, nên "Còn phải thu 35 tr" không thấy đến từ đâu | cách hiển thị | gây phiền |

6. **Đề xuất:** khi thiếu nguồn, trang Kế toán **không hiện số lãi**, ghi "Chưa đủ chi phí" như trang Dự án [đề xuất]; phương án giữ như cũ: giữ số nghiêng nhưng ghi rõ "chỉ trừ mua hàng". Mỗi dòng "Chưa có số" có nút nhập / nút nhờ người nhập (giá đặt xưởng: ai nhập là câu **TRÌNH ANH HÙNG**: xưởng không xem tiền). Bấm dự án ở bảng Lãi gộp mở trang Dự án tab Vật tư – Tiền.
7. **Số liệu đối chiếu:** #305 doanh thu 81,8 tr = HD-00031 48,8 + HD-00044 20 + HD-00047 8 + HD-00048 6 − HD-00049 1 (khớp). Mua hàng 1,09 tr = 3 dòng đơn mua DM-00001 của SX #30 (vật tư V9 xưởng vừa đặt). Trang Kế toán và trang Dự án khớp doanh thu và mua hàng.
8. **Trao đổi:** 13:59 xưởng trả lời ở SX #23 (@Nguyễn Quản Trị): M1 làm ở **SX #30** (không ở #23 vì #23 còn 2 dòng MDF chờ mua từ vòng trước), 3 dòng `[THỬ-V9-xuong]` (MDF 17mm 2 tấm, bản lề giảm chấn 4 cái, tay nắm 128mm 2 cái, cần 15/12); M4 dùng **SX #26** (kết thúc 07/12); xưởng đã @Thử Kế Toán ở bình luận #30 và #26. Xưởng ghi: tin mở đầu của PM tới chuông xưởng lúc 13:56, **sau khi xưởng đã làm M1** theo hướng dẫn vòng (vai chạy trước tin mở đầu, như vòng 8).
   - 14:05 Tải lại SX #23 (trang mở mất ~20 giây): tab ghi **Bình luận (13)**: câu hỏi 14:01 **đã lưu**, chỉ không hiện tới khi tải lại. [gây phiền] Gửi xong ô trống, không hiện tin, có thanh "Máy chủ đang bận": người dùng dễ tưởng mất và gửi lại thành hai bản. Đánh thức xưởng.

## P3: Phải thu theo khách, lọc phụ trách, so Tổng quan dự án (~14:06–14:12)

1. **Diễn biến:** `/ke-toan` (trang mở ~40 giây, "Đang mở QLCV2…") → tab "Phải thu". Bốn ô: Còn nợ 928,3 tr · Đã quá hạn 196,3 tr · Quá hạn trên 90 ngày 0 · Deal còn nợ 23. Bảng mặc định nhóm theo deal (cột Deal, Khách, Tổng hoá đơn, Đã thu, Còn nợ, Chưa tới hạn, 1–30, 31–60, 61–90, Trên 90, Chưa có hạn). Bấm "Theo khách": cột Khách lên trước; dữ liệu thử mỗi khách một deal nên không thấy gộp.
   - "Bộ lọc" mở hộp kéo được (HopLoc): "Chỉ deal có nợ quá hạn", "Phụ trách" (Tất cả / Nguyễn Quản Trị / Thử Kế Toán / Thử Sale). Chọn Thử Sale → Xong: nút "Bộ lọc 1" + nhãn "Thử Sale ×". Còn nợ 887,8 tr · quá hạn 176,3 tr · 20 deal.
   - Tìm nút xuất: **không có** nút Xuất / Excel / CSV / In. Nút "⋮" bên phải thanh tab chỉ thu gọn bốn ô số.
   - So: Dự án → Tổng quan dự án → cuối trang "Số liệu các phần" (bấm mở) → khối "Tiền" (tải ~18 giây).
2. **Kết cục:** đạt phần xem và lọc; **không xuất được danh sách** (ghi "chưa có").
3. **Chức năng:** trang Kế toán tab Phải thu (Theo khách / Theo deal, Bộ lọc phụ trách), Tổng quan dự án khối Tiền.
4. **Hướng dẫn "?":** chưa mở.
5. **Chỗ chưa giải:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Không xuất được danh sách phải thu (gửi giám đốc, đối chiếu) | thiếu chức năng | gây phiền |
| Tổng quan ghi "1 dự án chưa lập hoá đơn", trang Kế toán ghi "Deal đã chốt chưa có hoá đơn (19)" | hai trang đếm khác phạm vi (Tổng quan chỉ đếm 26 deal đang chạy; Kế toán gồm cả deal cũ #150–#166 đã "Hoàn thành"), không câu nào nói phạm vi | gây phiền |
| Tổng quan có "Đến hạn 7 ngày: 1 đợt"; trang Kế toán không có mục "sắp đến hạn" để nhắc trước | thiếu | nhỏ |
| Tổng quan "Đợt quá hạn 10", Kế toán "Đợt thanh toán quá hạn 9" (9 deal, 10 đợt) | đơn vị khác nhau, cùng chữ "đợt" | nhỏ |
| Theo khách: không có cột Phụ trách (Theo deal có tên Sale dưới deal) | cách hiển thị | nhỏ |

6. **Đề xuất:** thêm nút "Xuất Excel" cho Phải thu và Lãi gộp [đề xuất]. Ghi phạm vi dưới mỗi số ("trong 26 deal đang chạy" / "mọi deal đã chốt"); hoặc giữ như cũ và thêm chú thích ở trang Kế toán.
7. **Số liệu đối chiếu (khớp):**

| | Trang Kế toán – Phải thu (tất cả) | Tổng quan dự án – Tiền |
|---|---|---|
| Tổng hoá đơn / Doanh thu | 1.333.054.400 đ | 1.333.054.400 đ |
| Đã thu | 404.750.000 đ | 404.750.000 đ |
| Còn nợ / Còn phải thu | 928.304.400 đ | 928.304.400 đ |
| Quá hạn | 196.300.000 đ (cột 1–30 ngày) | "thiếu 196.300.000 đ" |

   #305: Phải thu 35.000.000 đ (chưa tới hạn 2 tr + chưa có hạn 33 tr) = trang Dự án #305 "Còn phải thu 35.000.000 đ" = thẻ CRM "Còn nợ 35.000.000 đ". #278 "-10.000.000 đ (trả dư)" đã trừ vào tổng; câu chú thích dưới bảng: "1 deal khách trả dư, tổng 10.000.000 đ: đã trừ vào Còn nợ, không chia tuổi nợ (cần hoàn tiền hoặc trừ vào hoá đơn sau)".
8. **Trao đổi:** không cần.

## P4: Duyệt đóng đơn mua (~14:10–14:13)

1. **Diễn biến:** gõ `/purchasing` (menu PM có "Thu mua – Kho" → "Mua hàng"). Trang mở ~15 giây. Tab "Đơn mua": một đơn **DM-00001 · [THỬ-V9] NCC Phụ kiện Thử · Đã đóng (thiếu) · 09/12 · hẹn 12/12 · 1.090.000 đ**. Bấm số đơn → hộp "Đơn mua DM-00001" (trống ~15 giây rồi mới hiện):
   - "Đã đóng (thiếu) · Lập bởi Thử Kế Toán · 09/12/2026 · Đóng còn thiếu: NCC báo hết tay nắm 128mm và bản lề giảm chấn, không giao bù được".
   - Kho nhận: **"—"**. NCC, hẹn giao 12/12.
   - Bảng: Tay nắm 128mm SL 2 · 25.000 · nhận 1 · thiếu 1; MDF 17mm SL 2 · 450.000 · nhận 2 · thiếu 0; Bản lề giảm chấn SL 4 · 35.000 · nhận 2 · thiếu 2. Mỗi dòng ghi "Cho #30 Làm lại — …".
   - Lịch sử nhận hàng: "Nhận lần 1 · 09/12/2026 · Thử Kế Toán · phiếu NCC PG-V9-001 … Bản lề: đạt 2, lỗi 2 · 2 bản lề móp vỏ, không đóng êm; NCC giao bù". Nút "In", "Đóng".
2. **Kết cục:** **không cần PM duyệt.** Kế toán kho có quyền tạm "Duyệt đơn mua" nên tự gửi NCC và tự đóng đơn còn thiếu. Ai được đóng khi chỉ có "Lập đơn mua": **chưa kiểm** (phải bớt quyền giữa vòng; để vòng sau). Đường "nhờ duyệt": không thấy nút nào trong hộp đơn.
3. **Chức năng:** Mua hàng → Đơn mua → hộp đơn (562: phiếu nhận có số lỗi, đóng còn thiếu có lý do).
4. **Hướng dẫn "?":** chưa mở.
5. **Chỗ chưa giải:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| **Lãi gộp tính Mua hàng = 1.090.000 đ = tổng đặt**, trong khi đơn đã đóng thiếu: thực nhận 1 tay nắm + 2 MDF + 2 bản lề đạt (2 lỗi) ≈ 995.000 đ; phần thiếu 95.000 đ không mua mà vẫn tính vào chi phí | cách tính (kiểm lại sau khi trang Lãi gộp tải xong) | gây phiền (sai số chi phí) |
| Dòng "Đóng còn thiếu: …" không ghi **ai đóng, lúc nào** (chỉ có "Lập bởi") | thiếu dấu vết | gây phiền |
| "Kho nhận: —" mà vẫn nhận hàng được; không biết hàng vào kho nào | chờ biên bản kế toán kho | gây phiền (chưa xác nhận) |
| Không có đường "nhờ duyệt" khi người lập không có quyền duyệt | chưa kiểm được | — |
| Hộp đơn mua mở trống ~15 giây, không chữ "đang tải" | máy chủ chậm | nhỏ |

6. **Đề xuất:** dòng đóng ghi "Đóng còn thiếu bởi <người> lúc <giờ>: <lý do>" [đề xuất]. Chi phí mua hàng của Lãi gộp tính theo số **đã nhận đạt** (hoặc trừ phần đã đóng thiếu); cách ghi giá vốn hàng lỗi: **TRÌNH ANH HÙNG** nếu đổi cách ghi sổ.
7. **Số liệu:** đơn 1.090.000 đ = 50.000 + 900.000 + 140.000 (khớp tổng). Thực nhận đạt: 25.000 + 900.000 + 70.000 = 995.000 đ.
8. **Trao đổi:** kế toán kho không nhờ PM (đủ quyền). Xưởng ghi đã nhận tin hàng về một phần ở SX #30.

## Kiểm lại sau P4 và hướng dẫn "?" (~14:13–14:15)

- 14:12 Tải lại tab Lãi gộp: #305 vẫn **Mua hàng 1.090.000 đ, Lãi gộp 80.710.000 đ (98,7%)** sau khi DM-00001 đã "Đóng (thiếu)". Xác nhận điểm "chi phí mua tính theo tổng đặt, không theo số nhận".
- Doanh thu trước thuế #109 = 5.180.000 đ, Phải thu tổng hoá đơn #109 = 5.554.400 đ (gồm thuế): hai tab dùng hai mức (trước thuế / gồm thuế), có ghi ở tên cột. Nhỏ, đúng.
- Nút "?" trên thanh trên → "Hướng dẫn trang này" (ngăn bên phải tải ~8 giây). Mục "Cách dùng trang này" 5 ý: trang chỉ xem, không ghi tiền; bấm tên deal để ghi thu / lập hoá đơn ở khối "Báo giá · Đơn · Hoá đơn"; tuổi nợ tính theo đợt (tiền thu trừ đợt hạn sớm nhất trước, nợ không thuộc đợt vào cột "Chưa có hạn"); Lãi gộp thiếu nguồn ghi Tạm tính, số in nghiêng xám, ô thiếu ghi gạch, không phải 0; "Chỉ hiện deal bạn được xem giá trị tiền. Tab Phải trả, Sổ quỹ, Đối soát, **Xuất tệp** sẽ có ở các đợt sau".
  - **Giúp được** cho P2 (hiểu Tạm tính / "—") và P3 (biết xuất tệp chưa có, không phải mình tìm sót). **Không nói** chỗ nhập giá đặt xưởng / phí lắp đặt.
  - Ý 5 giải thích vì sao Thử Kế Toán trước Bước 0 chỉ thấy deal mình phụ trách. Nhưng trên trang không có câu báo đó, phải mở "?" mới biết.

## Trả lời kế toán kho: kho thử (~14:14–14:18)

- Đọc `ke-toan-kho.md`: 14:06 kế toán kho nhờ PM tạo kho ở bình luận SX #30 (@Nguyễn Quản Trị) và đánh thức PM. **Lời đánh thức chưa tới PM** (PM đang bận trong lượt; tin đánh thức xếp hàng). PM biết qua biên bản, không qua chuông.
- **Lỗi của PM:** tin mở đầu ghi "kho có sẵn của Phúc Đạt"; thực tế **Phúc Đạt chưa có kho nào**. PM không kiểm trước khi viết.
- 14:16 **cấp thêm tạm quyền thứ 8** cho Thử Kế Toán: Thu mua – Kho → **Kiểm kê / quản lý kho** (bật). Hộp quyền riêng có tóm tắt "+5 thêm · ↔ 2 đổi phạm vi" và nút **"Về đúng vai trò"** (dùng để thu hồi cuối vòng). Lý do: để kế toán kho tự tạo `[THỬ-V9] Kho thử` và ghi phiếu kiểm kê cho M4, thay vì PM làm hộ.
- 14:17 bình luận SX #30 (@Thử Kế Toán): xin lỗi ghi nhầm, đã cấp quyền, tự tạo `[THỬ-V9] Kho thử`, cần tồn thì ghi phiếu điều chỉnh trên kho thử, không đụng kho / hàng thật. Lần gửi đầu bằng Enter: chữ còn trong ô, thanh "Máy chủ đang bận"; bấm nút gửi lần 2 thì lưu (~15 giây). Đánh thức kế toán kho.
- Thấy trên thẻ: nhãn **"TT đang xem"** cạnh số thẻ (biết kế toán đang mở cùng thẻ). Tốt.
- Xưởng (14:07, SX #30) xác nhận nhận tin chuông "Đơn mua DM-00001 đã đóng còn thiếu" lúc 14:02, thấy 2 dòng "Chờ mua" mới; cũng thấy dòng gốc ghi "Đã về" sai số.
- Tin đánh thức của kế toán công nợ ("Bước 0 đã ghi xong… chờ PM báo cấp quyền", gửi ~13:47) **tới PM lúc kết thúc lượt** (~14:19), trễ ~30 phút: tin giữa các phiên chỉ tới khi phiên nhận rảnh. Không phải lỗi phần mềm QLCV2. PM đã cấp quyền lúc 13:49 dựa trên biên bản, không chờ tin.

## Nhận tin đợt 2 (~14:19–14:25)

- ~14:19 năm lời đánh thức tới cùng lúc khi PM rảnh (Xưởng ×2 SX #23, kế toán kho SX #30, kế toán công nợ ×2 #305). Tin trễ 5–15 phút so với lúc gửi (do phiên PM bận, không phải phần mềm).
- Chuông PM (99+): trên cùng "Đề nghị đổi hạn chờ bạn duyệt (2)", rồi "Xưởng cần xử lý (15)"; phải cuộn qua ~17 dòng mới tới mục **"Thông báo"** có 3 tin nhắc tên: kế toán C4+C5 14:15, xưởng P2 14:11, kế toán C2 14:06. **Như vòng 8: tin nhắc tên bị chìm dưới cùng** (gây phiền). Mở chuông phải đóng thẻ đang mở trước (khung thẻ che chuông).
- **Xưởng trả lời P2 (14:11, SX #23):** thẻ SX của xưởng **không có dòng "Giá trị"** và không có ô giá ở "Sửa" (chỉ phụ trách, khu vực, hạn, ưu tiên, mô tả, phân loại). Giá đặt xưởng thử theo md: #23 17,6 tr; #28, #30 mỗi thẻ 2,4 tr; #31 lỗi xưởng, xưởng chịu 0 đ. Tổng 22,4 tr. → P2: giá đặt xưởng chỉ nằm trong bình luận; PM cũng không có chỗ nhập (xem P2). Nếu nhập được, lãi gộp #305 ≈ 81,8 − 22,4 − 1,09 = 58,3 tr (chưa có phí VC–LĐ).
- **Kế toán C2 (14:06):** quyền "CRM Xem + Xem giá trị tiền · Toàn công ty" **chỉ cho xem**; HD-00031, HD-00044 (deal Sale) **không có ô Ghi khoản thu, không nút Đảo, không Huỷ / Sửa hoá đơn**; ở HD-00045 (#369, kế toán phụ trách) thì có. Hỏi PM có quyền "ghi thu" riêng không.
- **Kế toán C4 + C5 (14:15):** #278 trả dư hiểu được nhưng không có cách hoàn tiền / trừ vào HD-00003; #279 mở được hộp "Dòng hàng & báo giá" nhưng không có nút nhập dòng / tạo báo giá (cùng gốc C2).
- 14:22 **cấp thêm tạm quyền thứ 9:** CRM → **Sửa · Toàn công ty** (vai: Mình tham gia + nhóm mình). Lý do: giao diện không nói quyền nào mở ô ghi thu; thử xem "Sửa" có mở không. Ghi rõ đây là **thử dò**, kết quả do kế toán báo. Quyền riêng giờ: + Xem, + Xem kho, + Lập đơn mua, + Xem thu mua, + Nhập / xuất kho, + Duyệt đơn mua, + Xem giá trị tiền, + Kiểm kê / quản lý kho, + Sửa.
  - **[gây phiền, cho anh Hùng]** Ma trận quyền không có quyền nào ghi rõ "ghi thu / đảo thu / lập hoá đơn". Người cấp quyền phải đoán.
- 14:23 trả lời ở #305 (@Thử Kế Toán): (1) không có quyền "ghi thu" riêng; đã cấp thử "Sửa · Toàn công ty", tải lại, thử lại C2, C3, C5; vẫn không được thì ghi "giao diện không có cách" và nhờ Sale. (2) C4: không ghi gì thêm là đúng; hoàn tiền / bù trừ dư là cách ghi sổ, **TRÌNH ANH HÙNG**. Đánh thức kế toán công nợ.
- 14:27 **Kế toán kho báo xong 5/5 (M1–M5), 0 chặn việc** (chặn "chưa có kho" đã gỡ nhờ quyền kho tạm 14:16). Dữ liệu thử kế toán kho tạo: NCC `[THỬ-V9] NCC Phụ kiện Thử`, kho `[THỬ-V9] Kho thử`, DM-00001 (đóng thiếu), DM-00002 (ZZTEST-CT01, nhận 3 đạt / 1 lỗi), xuất 1 m cho #30, tồn còn 2 m. Điểm chính: M4 chặn bằng cách **giấu** thẻ đã kết thúc khỏi danh sách, không có câu báo; dòng vật tư gõ tay (không mã hàng) không bao giờ vào kho; thẻ SX ghi "Đã về" đủ số sau khi đóng thiếu.
- 14:29 **Xưởng báo xong 5/5 (M1–M4 phối hợp, P2), 0 chặn việc.** Xưởng báo máy chủ quá tải (thẻ SX #30 trắng trang hơn 1 phút).
- 14:50 Đọc biên bản: kế toán công nợ thử lại với quyền Sửa: **ghi thu vẫn chỉ mở cho người phụ trách deal** (giao diện không có cách); C5 lập được báo giá BG-00031 trên #279 nhưng **không có nút tạo đơn / hoá đơn** sau khi deal đã chốt; C6 thử trên HD-00003 / HD-00045 (nút Huỷ bị giấu khi có thu). Sale làm thay C3 trên #305 và thử C5.
- 15:01 Viết nháp `bao-cao-tong-hop.md`. Kế toán công nợ và Sale còn đang chạy, **chưa thu hồi quyền** để không cắt ngang thử.
- ~14:58 Sale báo xong (C1, C2, C3, C5, C6; Sale làm thay C3, C5, C6 trên deal mình). ~15:00 kế toán công nợ báo xong 6/6, 4 chặn việc (C2, C3, C4, C5).

## Thu hồi quyền tạm (15:03)

- Mọi vai đã báo xong, không còn phiên nào cần quyền.
- Hồ sơ Thử Kế Toán → tab "Quyền truy cập" → "Thêm / bớt quyền". Đầu hộp ghi "Theo vai trò Nhân viên, kèm **9 điều chỉnh riêng** · +6 thêm · ↔ 3 đổi phạm vi" (khớp 9 quyền đã cấp: 6 bật mới ở Thu mua – Kho, 3 đổi phạm vi CRM Xem / Xem giá trị tiền / Sửa).
- Bấm **"Về đúng vai trò"** → đầu hộp đổi "Đang dùng đúng quyền của vai trò Nhân viên", Thu mua – Kho "Chưa có quyền nào", CRM "8 trên 9" không còn nhãn riêng → **Lưu quyền riêng**.
- Sau khi lưu: khối "Quyền riêng của người này" ghi **"Không có — đúng theo vai trò."** Thu hồi xong, 3 bước bấm.
- [nhỏ] Nhật ký hoạt động bên phải hồ sơ ghi các lần cấp là **"Thêm quyen_rieng \"\""**: mã thô, không nói quyền nào. Người soát sau không biết đã cấp gì.
- Không thu hồi dữ liệu thử (NCC, kho, đơn mua, hoá đơn [THỬ-V9]); danh sách ở `bao-cao-tong-hop.md`.
