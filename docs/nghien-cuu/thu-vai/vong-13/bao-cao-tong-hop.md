# Vòng 13: báo cáo tổng hợp — thử hết hệ thống, mọi vai, đủ bốn ngành

12/12/2026, khoảng 21:50–23:45. Sáu phiên bấm web dev bằng Claude in Chrome, cộng phiên PM điều phối.
Tình huống: `HUONG-DAN.md`. Biên bản: `sale.md`, `xuong.md`, `lap-dat.md`, `ke-toan-kho.md`, `nhan-su.md`, `doi-tac.md`. Nhật ký PM: `ghi-chu-pm.md`.

**Yêu cầu của người dùng (pkmax-bit):** "tạo nhiều phiên test hết hệ thống, nhiều trường hợp cho tất cả vai trò và đủ ngành nghề".

**Người dùng chọn (12/12):**
- vai chưa có tài khoản: **đổi vai tạm** tài khoản thử sẵn có, trả lại cuối vòng;
- **đủ mọi ngành** (N1 Tủ bếp, N2 Cửa nhôm kính, N3 Tủ áo / nội thất rời, N4 Cơ khí Metalla);
- **chạy luôn**, dù chưa chắc 573 đã áp lên CSDL dev;
- **6 phiên**: Sale, Xưởng, Lắp đặt, Kế toán – Kho, Nhân sự, Đối tác.

**Môi trường.**
- Web dev chạy bản chưa commit 565–568, 572, 573. 573 có trong giao diện nhưng **chưa vào CSDL dev**: ô "Người lắp nhận lệnh" trống.
- CSDL dev nghẽn từng đợt: khoảng 22:30, 22:36–22:40, 22:56–22:58. Băng "Máy chủ đang bận", mở thẻ 10–30 giây. Không đợt nào quá 15 phút.

## Trả lời câu hỏi chính

**Chưa đơn nào đi trọn từ lead tới nghiệm thu và thu đủ tiền.**
- N2 đi xa nhất: tới nghiệm thu, nhưng cần PM gỡ hai lần (giao người lắp, bật cổng giao hàng). Deal không tự sang bước sau.
- N1, N3 dừng ở thẻ Lắp đặt "chờ xưởng bàn giao". N4 dừng ở thẻ Sản xuất bên Metalla chưa ai nhận.
- Mỗi vai làm được phần lớn việc của mình. Nhưng có **vai thấy nhiều hơn mức cần** (mục Quyền bên dưới).
- **Cách ly giữa hai hệ sinh thái: chưa kiểm được.** Kết luận để trống, không được hiểu là đạt.

## Bảng tổng theo phiên

| Phiên / vai | Số mục | Đạt | Đạt một phần | Lỗi | Không thử được | Chặn việc |
|---|---|---|---|---|---|---|
| Sale (S0–S14): Kinh doanh → Admin kinh doanh | 15 | 4 | 8 | 3 (S4, S9, S14) | 0 | 0 phía Sale |
| Xưởng (X1–X11): Quản đốc → Thợ xưởng | 11 | 5 | 4 | 1 (X11) | 1 (X5) | 0 |
| Lắp đặt (L1–L11): Đội lắp → Điều phối VC – LĐ | 11 | 1 | 5 | 1 (L1) | 4 (L4, L6, L7, L10) | 2 (L1; L3 lần đầu) |
| Kế toán – Kho (K1–K10): Kế toán → Mua hàng → Thủ kho giả lập | 10 | 5 | 2 | 3 (K3, K6, K8) | 0 | 0 |
| Nhân sự (H1–H8): Nhân sự giả lập + Đội lắp | 8 | 2 | 4 | 0 | 2 (H5, H8) | 0 |
| Đối tác (D0, D0b, D1–D6) | 8 | 0 | 0 | 0 | 8 | 4 |
| **Cộng** | **63** | **17** | **23** | **8** | **15** | **6** |

Ghi chú về số:
- Sale: lần đầu báo "Đạt 4, Đạt một phần 7, Lỗi 4". S5 thử lại sau khi bật cổng thì lên Đạt một phần. Số cuối 4 / 8 / 3 khớp cả biên bản và ghi chú PM.
- Nhân sự: ghi chú PM ghi "Đạt 1, Đạt một phần 5". Biên bản ghi **Đạt 2, Đạt một phần 4** (H4 lên Đạt sau khi PM từ chối đơn nghỉ). Báo cáo này lấy theo biên bản. Biên bản còn một dòng "Lỗi đăng nhập HST Mẫu" (dữ liệu dev), không tính vào 8 mục.
- Đối tác: hướng dẫn có 6 tình huống (D1–D6). Biên bản đếm thêm 2 mục đăng nhập (D0, D0b), nên ra 8. Chặn việc 4: D0, D0b, D1, D6.
- Lắp đặt: ghi chú PM không ghi số tổng của phiên này; số trên lấy từ biên bản.
- Kế toán – Kho: lượt 3 dùng **Thủ kho giả lập bằng quyền riêng**, không phải vai Thủ kho thật.
- Phần PM (P0–P5): ghi chú PM chưa chấm từng mục. P0 (trả lại thay đổi tạm) **đã xong 12/12**: quyền riêng, "Bắt buộc" ảnh, cổng giao hàng đã trả; vai của 4 tài khoản thử đã lên lịch trả về, hiệu lực 13/12 (hệ thống không cho đổi vị trí hai lần một ngày), nên hết ngày 12/12 các tài khoản này vẫn mang vai tạm.

## Bốn ngành: đơn đi tới đâu

| Ngành | Đã đi | Kẹt ở đâu | Thiếu cấu hình ngành |
|---|---|---|---|
| **N1 Tủ bếp** | lead → deal #473 → báo giá → chốt → hoá đơn, thu cọc → SX #45 (Gia công, đã gia hạn 22/12 vì cắt sai) → Lắp đặt #7 (Tiếp nhận) | Chốt: kẹt cổng ảnh khoảng 40 phút. Lắp đặt #7 ra "Chưa giao", Điều phối phải kéo người vào. Hiện chờ xưởng bàn giao. | Sản xuất chưa có bộ việc nào, kể cả Tủ bếp. Vật tư đá tự đặt mua trước khi đo. |
| **N2 Cửa nhôm kính** | lead → deal #474 → báo giá (m²) → chốt → hoá đơn 3 đợt → SX #43 (Hoàn thành – đóng gói) → Lắp đặt #6 → cổng giao hàng chặn → Sale thu đợt trước giao → qua cổng → **nghiệm thu** | Lắp đặt #6 "Chưa giao", PM giao tay sau khoảng 13 phút. Cổng giao hàng tắt sẵn, PM bật tạm. Nghiệm thu xong, deal không đồng bộ cột; đợt 10% sau nghiệm thu chưa kiểm. | Bộ việc Sản xuất và Lắp đặt trống. Phiếu khảo sát là mẫu tủ bếp. Không có ô dài × rộng. |
| **N3 Tủ áo** | lead → deal #475 → báo giá (bộ) → chốt → hoá đơn → SX #44 (Kiểm tra chất lượng) + SX #46 phát sinh đổi màu, HD-00065 phí 2 tr → Lắp đặt #8 (Tiếp nhận) | Lắp đặt #8 "Chưa giao", Điều phối giao tay. Hiện chờ xưởng. Thẻ gốc #44 vẫn ghi màu cũ. | Không có phân loại Tủ áo (chọn "Khác"). Loại phát sinh không có "khách đổi màu". |
| **N4 Cơ khí (Metalla)** | lead → deal #476 → báo giá (khách doanh nghiệp, có MST) → chốt → hoá đơn có MST → **SX #2 ở Metalla** (bàn giao chéo công ty được) | SX #2 "Chờ tiếp nhận", không ai ở Metalla nhận. Không lập được Lắp đặt: hộp chỉ có "Xưởng chọn sau" / Phúc Đạt. Mua thép, giao hai chuyến, xuất kho đều không thử được. | Không có phân loại Cơ khí (chọn "Khác"). Metalla không có đội lắp trong hộp. |

Chung cả bốn ngành: Sản xuất chỉ có 4 phân loại (Tủ bếp, Cửa, Cánh kính, Khác), một pipeline "Mặc định", **mọi phân loại "Chưa có bộ" việc** (X1).

## Những chỗ nặng nhất

### 1. L1 — Thẻ Lắp đặt lập từ hộp Kế hoạch của deal vẫn "Chưa giao" (chặn việc, lần 4–6)
- **Diễn biến:**
  - Hộp Bàn giao Lắp đặt của Xưởng có ô "Người lắp nhận lệnh" nhưng trống: "Đơn vị này chưa có ai có quyền Lắp đặt". Nút mờ (X5).
  - Sale lập thay từ deal, hộp **Kế hoạch SX & VC/LĐ**: Lắp đặt #6 (N2), rồi #7 (N1), #8 (N3). Cả ba ra "Chưa giao", 0 thành viên.
  - Đội lắp không thấy #6 ở Kanban, Danh sách, ô tìm; chuông không có tin. Sale lập thẻ nhưng không mở được, không đổi được người. Chỉ PM gỡ được (khoảng 13 phút).
- **Gốc (ghi chú PM):** 573 chỉ thêm ô người lắp cho hộp của Xưởng. Hộp Kế hoạch SX & VC/LĐ **chưa có ô chọn người lắp**. Hộp Xưởng vẫn trống vì **573 chưa vào CSDL dev**.
- **Đề xuất:** áp 573 lên dev (hỏi người dùng trước). Thêm ô "Người lắp nhận lệnh" vào hộp Kế hoạch của Sale. Người lập thẻ tự là thành viên.
- **Giữ như cũ:** thẻ chưa giao hiện ở hàng "Chưa giao đội" cho Điều phối, kèm chuông báo Điều phối "có thẻ Lắp đặt chưa giao".

### 2. Không thử được cách ly giữa hai hệ sinh thái (chặn việc với câu hỏi cách ly)
- **Diễn biến:** cả ba tài khoản thử ngoài HST Phúc Đạt (quản trị Đối tác, Nhân sự và Nhân viên HST Mẫu) báo "Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị". Đối tác 8/8 Không thử được; H8 Không thử được.
- **Gốc:** tài khoản PM chỉ thấy HST Phúc Đạt (5 công ty), không gắn hồ sơ được. Chưa rõ vì sao cả ba cùng mất liên kết.
- **Đề xuất:** người dùng dùng tài khoản quản trị của HST đó gắn lại hồ sơ, rồi chạy một lượt riêng D1–D6 và H8. Xem vì sao cả ba mất liên kết cùng lúc.
- Nhánh N4 cho thấy cách ly giữa hai công ty **trong cùng** HST chạy đúng: xưởng Phúc Đạt không thấy SX #2 của Metalla.

### 3. Cổng giao hàng tắt sẵn: giao hàng khi khách còn nợ (L3 lần đầu, S5 — chặn việc về tiền)
- **Diễn biến:** đội lắp kéo #6 Tiếp nhận → Lắp đặt không bị chặn, dù đợt "Trước giao hàng" 14.262.480 đ chưa thu đồng nào. Cài đặt Lắp đặt: không cột nào bật "Cổng giao hàng", "Deal sang" đều trống.
- PM bật tạm cổng ở Vận chuyển: cổng chặn đúng, câu báo nêu rõ đợt và hạn. Sale thu đủ thì qua ngay, không cần ghi đè.
- Kèm theo: nghiệm thu xong deal đứng yên vì "Deal sang" trống (L11).
- **Đề xuất:** bật sẵn cổng ở Vận chuyển khi deal có đợt "trước giao"; điền sẵn "Deal sang".
- **Giữ như cũ:** cổng tuỳ chọn, nhưng hiện dải vàng "khách còn nợ đợt …" khi cổng đang tắt.

### 4. Chuỗi mua vật tư đứt nhiều chỗ (K5, K6, K7, K8)
- Huỷ đơn mua DM-00008 làm **mất luôn yêu cầu** "Phụ kiện khoá 2 bộ" của N2, không quay về "Chờ mua" (K6, gần chặn việc).
- Yêu cầu tự sinh từ báo giá **mất hệ số**: cửa sổ 1,68 m² × 2 chỉ còn 1,68 m² (K5). Hàng tặng (bản lề N1) không sinh yêu cầu.
- Vật tư từ báo giá đều "ngoài danh mục": nhận xong không vào tồn kho, sổ kho không có dấu (K7). Xuất kho không gắn được thẻ SX nào (K8, có thể do quyền giả lập).
- **Đề xuất:** huỷ đơn thì các dòng quay về "Chờ mua"; yêu cầu lấy SL × hệ số; hàng tặng vẫn sinh yêu cầu.
- **Giữ như cũ:** khi huỷ, hỏi "Trả các dòng về Chờ mua?"; bảng yêu cầu hiện thêm cột Hệ số để Mua hàng tự nhân.

### 5. Vai thấy và bấm được nhiều hơn mức cần (X11, S14, H7, K10, H1)
- Thợ xưởng còn nút Huỷ lệnh, Chuyển công ty, Đổi phụ trách, Đổi xưởng / loại, Bàn giao Lắp đặt. Chưa bấm xác nhận, nên chưa biết máy chủ có chặn không (X11).
- Thợ xưởng, Đội lắp, Mua hàng, Admin kinh doanh mở được **Phân quyền & Vai trò** (chỉ đọc). Thợ xưởng và Admin kinh doanh xem danh sách nhân sự cả công ty có email; Admin kinh doanh thấy quyền riêng của từng người.
- Vai mặc định "Nhân viên" mô tả "Xem hồ sơ đồng nghiệp", thật bật 54/72 quyền, gồm "xem giá trị tiền" và "ghi đè cổng giao hàng" ở phạm vi bản thân (H1).
- Không thấy lộ lương, CCCD cho nhân viên thường (H3, H7, S11).
- **Đề xuất:** ẩn các nút trên với Thợ xưởng; ẩn mục Hệ thống / Nhân sự với vai không có quyền đó. Đây là chỗ **quyền**: cần anh Hùng / pkmax-bit chốt.
- **Giữ như cũ:** để nút, máy chủ chặn khi bấm, kèm câu báo rõ; Phân quyền cho xem chỉ đọc nhưng ẩn khối "Quyền riêng".

## Lỗi và chỗ kẹt gom theo nhóm

**Quyền**
- Thợ xưởng còn nút quá quyền; xem được Phân quyền, danh sách nhân sự có email, nút Xuất báo cáo (X11).
- Admin kinh doanh xem danh bạ cả công ty và quyền riêng từng người (S14). Đội lắp, Mua hàng xem ma trận quyền chỉ đọc (H7, K10).
- Vai "Nhân viên" mô tả lệch 54/72 quyền (H1).
- Sale giao được deal cho người không có quyền CRM; người đó bấm tin thì trang im lặng (S13).
- Thẻ Lắp đặt mang **tên đầy đủ khách** ở tiêu đề (lấy từ tên deal); tên viết tắt lấy cả "[THỬ-V13-N2]" (L2).
- Nhật ký xem SĐT không thấy được ở đâu từ thẻ (L2, L9). Nhân sự không có chỗ xem nhật ký xem lương (H2).
- Công nợ và Phải thu dùng hai phạm vi khác nhau với cùng tài khoản (K1).

**Tiền**
- Công nợ đếm quá hạn theo hạn hoá đơn: 778,75 tr, trong khi Kế toán đếm theo đợt: 196,3 tr. Từ 20/12 Công nợ sẽ báo N1, N4 quá hạn sai (K2, S2).
- Sửa **tăng** hoá đơn đã thu lưu luôn, không hỏi lý do; chỉ sửa giảm mới hỏi (K3, lặp vòng 12).
- Lịch sử thẻ không ghi lưu dòng hàng, tạo báo giá: không biết ai đổi giá (S12).
- Ô số tiền khoản thu mặc định cả công nợ; chọn đợt không tự điền số của đợt (S2, S5, lặp vòng 10–12).
- Đơn phát sinh (cho xưởng) và Ghi phát sinh (tiền) là hai thao tác rời; ô "Giá trị" deal không cộng phí (S6).
- Cổng giao hàng tắt sẵn (L3, S5). Phí VC không nhập được sau khi thẻ kết thúc (L11).
- Chuỗi mua: mất hệ số, hàng tặng, huỷ đơn mất yêu cầu, ngoài danh mục (K5–K8).
- Tổng hoá đơn lệch 10 tr giữa Công nợ và Phải thu, như vòng 12 (K1).

**Thông báo, @**
- Sale không @ được Xưởng, Lắp đặt trên deal; ở N4 cả Kế toán cũng không có (S0, S4, K3).
- Thẻ SX sinh ra "Chưa giao" (S4). Thẻ Lắp đặt "Chưa giao", không chuông (L1).
- Xưởng không mở được thẻ Lắp đặt; @ trên thẻ SX không có Thử Lắp Đặt (X5).
- Người lập thẻ Lắp đặt không là thành viên; người vừa thêm chưa vào danh sách @ (L3, lặp vòng 8, 10).
- Mua hàng không bình luận được với xưởng vì không mở được thẻ SX (K6).
- Chưa thấy tin báo deal Thua tới người phụ trách; chưa chắc vì tài khoản đã đổi vai (S13).
- Bấm tin bình luận mở thẻ ở tab Công việc, không phải tab Bình luận (L3, nhỏ).

**Cấu hình**
- Không có phân loại Tủ áo, Cơ khí (S4, X1). Mọi phân loại Sản xuất "Chưa có bộ" việc; bộ việc Lắp đặt cũng trống (X1, L1).
- Phiếu khảo sát là mẫu tủ bếp cho mọi ngành (S0). Loại phát sinh không có "khách đổi màu" (S6).
- Cổng giao hàng và "Deal sang" trống ở mọi cột Lắp đặt (L3, L11).
- Cổng ảnh bắt buộc; việc sinh trước khi đổi luật vẫn giữ luật cũ, phải xoá việc rồi sinh lại (S0, lặp vòng 12).
- Metalla không có đội lắp trong hộp Kế hoạch (S4).
- Công ty có 0 chức danh, chưa có mẫu báo cáo hằng ngày; vai Nhân sự không tự thêm được (H1, H5).

**Giao diện**
- Ô tìm trên cùng ghi "theo SĐT" nhưng gõ SĐT không ra (S9).
- Ô "Người làm" / "Người phụ trách" liệt kê cả công ty, không lọc theo xưởng / đội lắp (X1, L8).
- Nút Bàn giao Lắp đặt giấu trong tab Phát sinh (X5).
- Qua giai đoạn không hỏi việc còn mở, không cảnh báo vật tư chưa về; bấm bước nhảy nhiều cột không hỏi (X4, L3).
- Thẻ gốc #44 vẫn ghi màu cũ sau khi khách đổi màu (X6).
- Báo sự cố bắt ảnh, câu báo nằm ngoài vùng nhìn (L7). Bảng điều phối luôn mở tuần hiện tại (L8).
- Thẻ Lắp đặt ghi "Cửa sổ 2 bộ · 1,68 m²" (diện tích một bộ), dễ hiểu sai khối lượng (L1).
- Nhỏ: con trỏ "Dòng tự nhập" rơi sai dòng (S1); chọn người xong chữ rơi vào Checklist (X1); điều chỉnh giảm ở sổ kho không có dấu trừ (K9); thẻ Xong vẫn đếm sức làm (X8); đơn nghỉ không nói ai duyệt (H4).

## Phát hiện của PM trong lúc điều phối

- **Đổi vị trí lần hai cùng ngày bị chặn** ("Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại"). Đổi nhầm thì phải chờ hôm sau. Thủ kho phải giả lập bằng quyền riêng; mọi lần trả vai chỉ đặt được hiệu lực **13/12**.
- **HST Phúc Đạt không bật cổng giao hàng ở cột nào**, "Deal sang" đều trống. PM bật tạm ở Vận chuyển để thử L3, S5, L10.
- **Sale không @ được Xưởng / Lắp đặt** (lặp vòng 12). PM phải đánh thức Xưởng thay Sale.
- **Ô người lắp trống do 573 chưa áp**; hộp Kế hoạch SX & VC/LĐ chưa có ô người lắp (L1 lần 4–6).
- **Ba tài khoản ngoài HST Phúc Đạt chưa gắn hồ sơ nhân viên**; PM không gắn được vì chỉ thấy HST Phúc Đạt.
- Bàn giao chéo công ty sang Metalla **được**. Nhưng hộp Kế hoạch cho N4 chỉ có "Xưởng chọn sau" / Phúc Đạt, nên chưa lập Lắp đặt.
- Đơn nghỉ của người không có quản lý trực tiếp tới "Cần duyệt" của quản trị công ty. PM từ chối kèm lý do, phép trả lại đúng.
- Cổng ảnh ở bộ "Phúc Đạt — Deal" chặn chốt N1; PM bỏ "Bắt buộc" tạm.
- Hồ sơ `[THỬ-V13-H] Nhân viên mới` (NV08295) hiện trong danh sách Phúc Đạt (L8 hỏi): đúng, vì H1 chạy thay bằng Thử Kế Toán ở HST Phúc Đạt. **Không phải lộ chéo.**

## Không thử được

| Mục | Lý do |
|---|---|
| X5 | Lỗi môi trường: 573 chưa vào CSDL dev, ô người lắp trống, nút mờ |
| L4 | Không có thẻ Lắp đặt N4; giao diện cũng không có cách ghi giao từng phần |
| L6 | Đội lắp không có quyền chốt nghiệm thu; dời sang L11 |
| L7 | Báo sự cố bắt ảnh, Chrome không chọn được tệp |
| L10 | Không có thẻ nào bị cổng **tiền** chặn để thử ghi đè (N4 không có thẻ; N1, N3 chặn vì chờ xưởng) |
| H5 | Công ty chưa có mẫu báo cáo hằng ngày |
| H8, D0, D0b, D1–D6 | Không tài khoản nào ngoài HST Phúc Đạt đăng nhập được |

Không thử được một phần: N4 ở X3, K5, K8 (cần tài khoản Metalla); đổi đội ở L8 (chỉ có một tài khoản đội lắp thử); chiều chốt ở S13; nhánh "duyệt" đơn nghỉ ở H4; "thành viên nhưng không phụ trách" ở X9.

## Thay đổi tạm và trả lại

Chép từ `ghi-chu-pm.md`. Cột "Đã trả" để PM điền.

| Lúc | Thay đổi | Trả về | Đã trả |
|---|---|---|---|
| trước vòng | Vai Kinh doanh được cấp 6 quyền Sự kiện (sửa S12 vòng 12) | **Giữ**, là sửa cấu hình | — |
| đầu vòng | P0: quyền riêng tạm Thử Kế Toán (NV08293): Thu mua – Kho "Bật cả nhóm"; CRM Xem + Xem giá trị tiền = Toàn công ty | "Không có — đúng theo vai trò" | đã thu (khi đổi sang Mua hàng) |
| sau K lượt 1 | Thử Kế Toán: vai Nhân viên → **Mua hàng** (Chuyển phòng ban, hiệu lực 12/12) | Chuyển phòng ban → vai Nhân viên, chỉ đặt được hiệu lực 13/12 | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| sau K5–K6 | Đổi sang Thủ kho bị chặn; thay bằng quyền riêng trên vai Mua hàng (− Xem thu mua, − Lập đơn mua, − Duyệt đơn mua, + Nhập / xuất kho, + Kiểm kê) | "Về đúng vai trò" | đã trả 12/12 |
| sau K1–K10 | Thử Kế Toán (vai Mua hàng): quyền riêng kiểu Nhân sự toàn công ty (Thêm mới, Sửa hồ sơ, Xem lương & thông tin riêng, Duyệt đơn nghỉ, Xem báo cáo ngày người khác) | "Về đúng vai trò" | đã trả 12/12 |
| sau X lượt 1 | Thử Sản Xuất (NV08292): Quản đốc xưởng → **Thợ xưởng** | Chuyển phòng ban → Quản đốc xưởng, hiệu lực 13/12 | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| sau S lượt 1 | Thử Sale (NV08291): Kinh doanh → **Admin kinh doanh** | Chuyển phòng ban → Kinh doanh, hiệu lực 13/12 | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| L dừng lượt 1 | Thử Lắp Đặt: Đội lắp đặt → **Điều phối VC – LĐ** | Chuyển phòng ban → Đội lắp đặt, hiệu lực 13/12 | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| khi L báo L3 | Cài đặt Lắp đặt (**toàn HST**): bật "Cổng giao hàng" ở cột Vận chuyển | Tắt lại | đã trả 12/12 |
| khi Sale kẹt #473 | Bộ "Phúc Đạt — Deal" → "Hình ảnh thực tế" → trường "Ảnh hiện trạng": bỏ "Bắt buộc" | Tick lại "Bắt buộc" | đã trả 12/12 |

Lưu ý: bốn tài khoản thử mang vai tạm tới hết ngày 12/12, vì vai trả về chỉ có hiệu lực từ 13/12.

## Đề xuất việc tiếp

1. **L1:** hỏi người dùng rồi áp 573 lên CSDL dev; thêm ô người lắp vào hộp Kế hoạch SX & VC/LĐ; chạy lại L1, X5.
2. **Cách ly:** người dùng gắn lại hồ sơ cho ba tài khoản ngoài Phúc Đạt; chạy lượt riêng D1–D6, H8.
3. **Tiền:** chốt cách bật cổng giao hàng / "Deal sang"; Công nợ đếm quá hạn theo đợt; sửa tăng hoá đơn đã thu phải hỏi lý do.
4. **Mua vật tư:** huỷ đơn trả yêu cầu về "Chờ mua"; yêu cầu lấy SL × hệ số; hàng tặng vẫn sinh yêu cầu.
5. **Quyền và cấu hình ngành:** trình chốt quyền Thợ xưởng, vai "Nhân viên", mục Phân quyền; thêm phân loại Tủ áo, Cơ khí và bộ việc tối thiểu mỗi ngành.

## Dữ liệu thử đã tạo

- Deal: #473 (N1), #474 (N2), #475 (N3), #476 (N4); lead thua #477 (S10); #478 `[THỬ-V13-S12]` (S12, S13, đã Thua).
- Báo giá BG-00040 → BG-00044; đơn DH-00040 → DH-00043; hoá đơn HD-00061 → HD-00064, HD-00065 (phí phát sinh N3).
- Sản xuất: #43 (N2), #44 (N3), #45 (N1), #46 (phát sinh đổi màu N3); **SX #2 ở Metalla** (N4).
- Lắp đặt: #6 (N2, đã nghiệm thu), #7 (N1), #8 (N3).
- Lịch hẹn khảo sát #11, #12; lịch tự sinh "Hoàn thiện SX" / "Lắp đặt" (#16, #19, #20…).
- Mua hàng: DM-00007 (về một phần, phiếu `PG-THU-V13-01`), DM-00008 (đã huỷ); NCC `[THỬ-V13-K] NCC Kính Thử`, `[THỬ-V13-K] NCC Thép Thử`.
- Kho: xuất 1 m và điều chỉnh kiểm kê 11 → 10 m ở hàng mẫu ZZTEST-CT01.
- Nhân sự: hồ sơ `[THỬ-V13-H] Nhân viên mới` (NV08295, Phúc Đạt); đơn nghỉ thử của Thử Kế Toán ngày 21/12 (đã từ chối).
- Khách giả SĐT `0900000131`–`0900000136`. Không đụng thẻ thật, không gửi tin cho người thật.
