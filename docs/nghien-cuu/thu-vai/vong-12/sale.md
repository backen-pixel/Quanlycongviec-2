# Vòng 12 — Sale (Thử Sale, `sale.localhost:5174`)

Làm bằng Claude in Chrome ("Browser 1", tab riêng), chỉ bấm giao diện. Ngày 11/12/2026, giờ theo máy (~22:05 bắt đầu). Lượt L1.
Vào trang đã đăng nhập sẵn Thử Sale, không phải đăng nhập lại.

## S0 — Dựng dự án chung · L1

**Diễn biến**
1. CRM → Tạo thẻ: tiêu đề `[THỬ-V12] Bếp + tủ áo — anh Thử Mười Hai`, SĐT 0900000120, giá trị 100.000.000 → **#451** (tiêu đề tự nối " — 0900000120"). Hộp Tạo thẻ không có ô chọn pipeline / khu vực.
2. Khối Khách hàng → Gắn khách → Tạo khách mới: ô tên và SĐT **để trống** (không lấy từ thẻ, lặp vòng 11) → gõ tay → Tạo và gắn. Khối vẫn hiện "Chưa gắn khách" ~3 giây rồi mới đổi.
3. Thao tác → Sang Deal → hộp "Chuyển Lead sang Deal": SĐT điền sẵn; Địa chỉ trống (lead chưa có); **Tên Deal bị thay theo mẫu** "Tên khách – Địa chỉ – SĐT" (lặp vòng 10–11), phải gõ lại; Khu vực bắt buộc (chỉ có TP.HCM). Không chặn vì việc của Lead chưa xong. → Deal #451, giai đoạn "Deal mới".
4. Báo giá · Hoá đơn → Mở → 2 dòng tự nhập (Tủ bếp 60 tr, Tủ áo 40 tr) → Lưu dòng hàng → Tạo báo giá **BG-00037 v1** 100 tr → Đợt thanh toán: Đặt cọc 50 tr, Sau nghiệm thu 50 tr (không có hạn) → Lập đơn **DH-00037** (BG tự "Chấp nhận") → Lập hoá đơn **HD-00058** 100 tr "Chưa thu", hạn 18/12.
5. Esc trong hộp báo giá **đóng luôn cả thẻ** (về Kanban) — *nhỏ*.
6. Bấm bước "Đã ký hợp đồng": hộp "Còn thiếu: 5 việc bắt buộc, 6 việc khác, chưa thu tiền cọc" → Vẫn chuyển → hộp "Còn việc chặn chuyển giai đoạn": Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Bản vẽ 3D bấm "Xong" được (không cần tệp); "Hình ảnh thực tế" cần phiếu khảo sát.
7. Phiếu khảo sát: Địa chỉ công trình **không lấy từ deal** (deal đã có địa chỉ), gõ lại. Điền đủ trừ "Ảnh hiện trạng" → Lưu và xong việc → báo "Đã lưu nháp … còn trống Ảnh hiện trạng". Bấm "Xong" thẳng trong hộp cổng: chặn đúng, câu báo đỏ nêu rõ việc và ô còn thiếu.
8. **Kẹt cổng ảnh** (Chrome không chọn được tệp) → nhắn PM (~22:16) nhờ tạm bỏ "Bắt buộc".
9. PM trả lời trong Bình luận #451 lúc 22:17 (đã bỏ bắt buộc 22:16). Tin đánh thức của PM **không tới** Sale; Sale thấy khi mở thẻ. Bấm lại "Đã ký hợp đồng" → việc ảnh cũ **vẫn đòi ảnh** (giữ luật lúc sinh) → Công việc → thùng rác việc "Hình ảnh thực tế" → hộp "Xoá việc?" cảnh báo đúng "việc bắt buộc … xoá xong vẫn không chuyển được — hệ thống sẽ đòi tạo lại", lý do ≥ 10 ký tự, lý do tự thành một dòng Bình luận → bấm bước "Đã Khảo sát" (đi tiếp, không hỏi) → việc sinh lại, **phiếu trống** (nháp cũ mất theo việc) → điền lại → "Lưu và xong việc" được.
10. "Đã ký hợp đồng" → hộp còn "6 việc khác chưa xong" (hết dòng "chưa thu cọc" vì đã thu 50 tr) → Vẫn chuyển → deal sang pipeline Khách hàng, giai đoạn **Sản xuất**, nhãn lạ "Kết thúc 11/12/2026" (lặp vòng 10).
11. Thao tác → Kế hoạch SX & VC/LĐ → Xưởng: Phúc Đạt / Hucabi / Metalla; Phân loại Tủ bếp; ngày lắp mặc định 20/12 (tự tính hoàn thiện 18/12, kế hoạch 14/12, gia công 16/12, giao 19/12); Giờ lắp "Sáng" = 08:00; Đội lắp "Xưởng chọn sau"; tick "Đã kiểm tra" → Bàn giao Sản xuất → thanh xanh "Đã bàn giao Sản xuất", ô "Ngày lắp hẹn khách 20/12/2026 08:00".
12. Mã thẻ SX: **Lịch sử không ghi bàn giao SX** (chỉ "Sửa giờ lắp, ngày lắp, số ngày lắp"). Tab Phát sinh → "Hành trình deal" cột Sản xuất **vẫn hiện nút "+ Bàn giao Sản xuất"** ngay sau bàn giao (lặp vòng 10); tải lại trang mới ra **SX #40** "Tiếp nhận lệnh, hạn 18/12, Chưa giao".
13. Bình luận báo bàn giao (22:24): ô @ **chỉ gợi ý Nguyễn Quản Trị và Thử Kế Toán**, không có Thử Sản Xuất / Thử Lắp Đặt kể cả sau bàn giao SX (lặp vòng 11) → @ Kế toán + Quản trị, ghi tên trơn hai vai kia. Đánh thức PM, Xưởng, Đội lắp, Kế toán bằng tin nhắn.

**Mức: xong, 1 chặn việc tạm** (cổng ảnh, qua nhờ PM). Thời gian ~20 phút (22:05 → 22:24), phần lớn do cổng ảnh và tải trang chậm (mở lại trang mất 10–17 giây "Đang mở QLCV2…").

**Chỗ còn lỗi**
- Cổng ảnh hiện trạng: Chrome không chọn được tệp, việc cũ giữ luật cũ sau khi PM đổi mẫu, phải xoá việc + đi lại giai đoạn + gõ lại phiếu — *chặn việc* (lặp vòng 10–11, môi trường thử).
- Tên Deal bị thay theo mẫu khi Sang Deal; tên / SĐT khách không lấy từ thẻ khi Tạo khách mới; địa chỉ công trình phiếu khảo sát không lấy từ deal — *gây phiền* (lặp).
- @ không gọi được xưởng / đội lắp trên deal đã bàn giao — *gây phiền* (lặp vòng 11).
- Hành trình deal không tự làm mới sau bàn giao, Lịch sử không ghi bàn giao — *nhỏ*.

## K1 / K2 hộ Kế toán (Sale bấm, trên HD-00058) · L1

Kế toán nhờ trong Bình luận #451 lúc 22:09 (tin đánh thức không tới Sale; thấy khi mở thẻ). Đường đi: khối Báo giá · Hoá đơn → Mở → bấm số HD-00058 → trang hoá đơn → cuộn xuống "Khoản thu".
- Ô số tiền **mặc định = toàn bộ công nợ** (100 tr) và Đợt = "Không theo đợt" (lặp vòng 10).
- **K2:** gõ 0 → bóng báo "Số tiền thu phải lớn hơn 0", không ghi. −5000000 → trình duyệt báo tiếng Anh "Value must be greater than or equal to 1." khi gõ, bấm Ghi → "Số tiền thu phải lớn hơn 0", không ghi. "abc" → ô số không nhận chữ, bấm Ghi → "Nhập số tiền thu", không ghi.
- **K1:** 25.000.000, đợt "Đặt cọc (50.000.000 đ)", **bấm đúp** "Ghi khoản thu" → **một** khoản. Ghi khoản 25.000.000 thứ hai (khách trả hai lần thật) → hộp xác nhận của trình duyệt "Deal đã có khoản thu 25.000.000 đ ngày 11/12/2026 (Chuyển khoản) ở HD-00058. Vẫn ghi thêm khoản này?" → OK → khoản thứ hai. HD-00058: đã thu 50 tr, còn nợ 50 tr, nhãn "Thu một phần".
- Dòng khoản thu không hiện tên đợt; danh sách đợt trong ô chọn ghi "Đặt cọc (50.000.000 đ)" chứ không ghi số còn lại — *nhỏ*.
- Trả lời Kế toán bằng Bình luận 22:19 (@Thử Kế Toán), đánh thức bằng tin nhắn.

## S1 — Tạo lead ở khu vực / pipeline khác mặc định · L1

**Diễn biến**
1. Bộ lọc → Khu vực: Sale chỉ có "TP.Hồ Chí Minh" và "Chưa gán khu vực" → **không có khu vực thứ hai để thử**.
2. Hộp Tạo thẻ không có ô chọn pipeline / khu vực / giai đoạn. Đứng ở tab **Deal** (`?pipeline=deal`) bấm Tạo thẻ `[THỬ-V12-S] S1 tạo ở pipeline Deal — chị Thử S1` (0900000121) → **#452** mở ra là **Lead / Mới**. Đóng thẻ: Kanban Deal vẫn 11 thẻ, không có #452, **không câu báo nào** nói thẻ đã vào Lead. Chuyển tab Lead: #452 nằm **đầu cột "Mới"**, đếm Lead 2 → 3, thấy ngay không cần F5.
3. Cột Deal không có nút "Tạo nhanh" (chỉ cột Mới của Lead có).

**Mức: Khỏi một phần.** Lỗi QLCV1 (thẻ tạo ra không thấy trên Kanban) không lặp: thẻ ở cột đầu, thấy ngay. Sót: tạo khi đang xem Deal thì thẻ âm thầm vào Lead — *nhỏ*; phần "khu vực khác" **không thử được** (Sale chỉ có 1 khu vực).
**Đề xuất:** khi tạo từ tab Deal / Khách hàng, hộp Tạo thẻ ghi "Thẻ mới vào Lead · Mới" (hoặc sau khi tạo tự chuyển sang tab Lead). Giữ như cũ: tạo luôn vào Lead, không báo.

## S2 — Tìm kiếm · L1

**(a) SĐT chỉ lưu ở khách.** #452 (SĐT thẻ 0900000121) → Gắn khách → Tạo khách mới `[THỬ-V12-S] chị Thử S2`, SĐT **0900000122** → khối Khách hàng hiện "Chưa gắn khách" **5–8 giây** rồi mới đổi (lần đầu ở S0 cũng vậy). Tìm 0900000122:
- Ô tìm trên Kanban: "Không có thẻ nào khớp", Lead 0 / Deal 0 / Khách hàng 0.
- Ô tìm trên cùng (Enter): "Không thấy lead / deal nào khớp".
- Trang Khách hàng: ra khách, cột "Số thẻ: 1 thẻ".
- Lạ: khi gõ "V12", gợi ý dưới ô tìm Kanban hiện #452 kèm dòng "chị Thử S2 · **0900000122**" — có SĐT khách mà tìm bằng SĐT đó lại không ra.
→ **Còn lỗi** (lặp QLCV1 `1a2854a4`), *gây phiền*: Sale phải sang trang Khách hàng rồi bấm vào khách mới tới thẻ.

**(b) Bấm kết quả rồi đổi bộ lọc người.** Ô tìm Kanban tab Deal "V12" → gợi ý #452, #451 → bấm #451 (mở thẻ) → đóng → Bộ lọc → Người phụ trách "Thử Kế Toán": Deal 0, có chip "Phụ trách: Thử Kế Toán" → đổi "Thử Sale (tôi)": #451 hiện lại ngay. Không cần F5, kết quả tìm cũ không kẹt. Bộ lọc công ty: Sale chỉ ở một công ty, không có ô đổi công ty trên Kanban → không thử. → **Đã khỏi** (phần người); phần công ty **không thử được**.
- Ô tìm trên cùng gõ tên + Enter: chỉ một kết quả thì **mở thẳng thẻ**, không qua danh sách (tốt).

**(c) Tìm + khoảng ngày.** Ô tìm "V12" + Bộ lọc → Ngày tạo → Tuỳ chỉnh 01/12–10/12: Deal 0 (đúng, #451 tạo 11/12). Đổi đến 11/12: #451 hiện. Chip "Tạo 01/12/2026 – 11/12/2026". → **Đã khỏi** (lọc theo cả hai).

**Mức S2: Khỏi một phần** — (a) còn lỗi *gây phiền*; (b), (c) đã khỏi.
**Đề xuất (a):** ô tìm Kanban và ô tìm trên cùng tìm cả SĐT của khách đã gắn với thẻ. Giữ như cũ: tìm qua trang Khách hàng.

## K3 / K2 vượt hộ Kế toán (Sale bấm) · L1

Kế toán nhờ lúc 22:24 (Bình luận #451).
- **HD-00058 (đã thu 50 tr) → Sửa hoá đơn:** hộp mở thẳng, không khoá. Sửa **tăng** SL tủ áo 1 → 2: tổng tự tính 140 tr, **không hỏi lý do**. Lưu lần 1: sau ~15 giây báo đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.", không lưu. Lưu lần 2: quay ~45 giây rồi lưu (140 tr, đã thu 50, còn 90), băng đỏ "Máy chủ đang bận" vẫn treo trên trang dù đã lưu. Sửa **giảm** lại 2 → 1: hộp "Lý do sửa giảm hoá đơn đã thu tiền" bắt buộc ≥ 10 ký tự → về 100 tr.
- **DH-00037 → Sửa đơn:** "Đơn đã lập hoá đơn — chỉ sửa ngày, hạn, điều khoản, ghi chú. Sửa dòng hàng ở hoá đơn." (dòng hàng khoá — tốt).
- **Bảng dòng hàng trên thẻ:** vẫn sửa được (bản nháp cho báo giá sau, BG-00037 đã chụp không đổi). Không lưu.
- **K2 vượt:** 60.000.000 đợt "Sau nghiệm thu" (còn nợ 50 tr) → **chặn**, bóng báo "Không thu quá số còn nợ 50.000.000 đ". Không cần Đảo.
- Chỗ đáng ghi cho Kế toán: hoá đơn đã thu tiền **sửa tăng không hỏi lý do, không khoá** (QLCV1 `2a14e0cc5` muốn khoá / hỏi lý do) — chỉ sửa giảm mới hỏi. Trả lời trong Bình luận 22:32, Kế toán đã xem.

## S3 — Hộp chuyển Lead → Deal · L1

**Diễn biến:** #452 (lead, 12 việc Lead chưa làm việc nào) → khối Khách hàng → Sửa → thêm Địa chỉ cho khách → Xong (địa chỉ hiện sau ~5 giây) → Thao tác → Sang Deal → hộp "Chuyển Lead sang Deal":
- Ô kiểm đầu hộp: Khách hàng ✓, SĐT ✓, Địa chỉ ✓, Người phụ trách ✓, Khu vực ✗ "Chưa có (bắt buộc)".
- **SĐT điền sẵn** = SĐT của khách (0900000122), không phải SĐT gõ lúc tạo thẻ (0900000121). **Địa chỉ điền sẵn** từ khách.
- **Tên Deal** điền sẵn theo mẫu "Tên khách – Địa chỉ – SĐT" (tên thẻ lead bị bỏ); có nút "Dựng lại theo mẫu".
- **Không chặn** vì việc của Lead chưa xong (0/12) — chuyển được ngay sau khi chọn Khu vực.
→ Deal #452 `[THỬ-V12-S] Deal thử S4–S6 — chị Thử S2`.

**Mức: Đã khỏi.** Tên, SĐT, địa chỉ có sẵn; không chặn oan (lỗi QLCV1 không lặp).
- Sót nhỏ: tên Deal theo mẫu đè tên lead (người đã đặt tên thẻ phải gõ lại) — *nhỏ*, lặp vòng 10–11. SĐT lấy theo khách, khác SĐT trên tiêu đề thẻ — *nhỏ*, không cảnh báo khi hai số khác nhau.

## S5 — Việc chặn cột chưa xong, kéo sang cột sau · L1

**Diễn biến:** #452 ở "Chờ khảo sát", việc "Tạo sự kiện" gắn nhãn **Chặn** chưa xong. Kanban Deal → kéo thả bằng chuột trong Chrome **không ăn** (thẻ không nhích; không rõ do công cụ hay do Kanban) → dùng nút "Chuyển giai đoạn →" trên thẻ → chọn "Đã Khảo sát" → băng đỏ trên Kanban: **'Chưa chuyển được sang "Đã Khảo sát": cần làm xong việc "Tạo sự kiện"'**. Thẻ ở nguyên cột.
(Trên thẻ, bấm bước ở thanh tiến trình thì hiện hộp "Còn việc chặn chuyển giai đoạn" kèm nút Xong từng việc — thấy ở S0.)

**Mức: Đã khỏi.** Bị chặn, câu báo nói rõ việc nào.

## S4 — Lùi cột; Thua có lý do; mở lại · L1

**Diễn biến**
1. Kanban → #452 "Chờ khảo sát" → Chuyển giai đoạn → "Deal mới" → hộp xác nhận của trình duyệt **"Đưa "[THỬ-V12-S] Deal thử S4–S6 — chị Thử S2" lùi về giai đoạn "Deal mới"?"** → OK → thẻ sang cột Deal mới sau ~12 giây (máy chủ chậm).
2. Mở thẻ → Thao tác → **Thua** → hộp "Lý do chuyển sang Thua" (chọn một: Giá cao / Chọn đơn vị khác / Không liên lạc được / Chưa có nhu cầu / Khác / Lý do khác…) → Giá cao → Xác nhận. Thẻ: nhãn "Thua · Kết thúc 11/12/2026", dòng "Lý do thua / huỷ: Giá cao · Mở lại", **hạn thẻ hết đếm ngày** (chỉ còn "Hạn thẻ: 13/12/2026"), "Không có việc quá hạn", ô THẺ ĐANG MỞ 13 → 12. Dải vàng "Thẻ đã kết thúc, còn 12 việc chưa xong · Đóng việc còn mở" — việc **không tự đóng**.
3. Bấm "Mở lại" → hộp "Thẻ về lại giai đoạn "Deal mới" — giai đoạn trước khi vào Thua; lý do thua / huỷ được gỡ khỏi thẻ, vẫn còn trong dòng thời gian" → Mở lại thẻ → **hộp thứ hai "Lý do mở lại thẻ" bắt buộc**. Lần đầu mình bấm sang tab khác trong lúc chờ nên hộp thứ hai bị đóng → thẻ vẫn Thua, không báo gì; Kanban phía sau hiện "Máy chủ đang bận". Làm lại, gõ lý do → về "Deal mới", hết khối "Lý do thua", hạn lại đếm "còn 2 ngày".
4. Lịch sử: "Chuyển Thua → Deal mới · Lý do: …", "Chuyển Deal mới → Thua · Lý do: Giá cao", "Chuyển Chờ khảo sát → Deal mới" — đều ghi **Thử Sale** và giờ.

**Mức: Đã khỏi.** Lùi có hỏi, cột đổi thật; Thua có lý do, tắt hạn; mở lại hết khối lý do, Lịch sử ghi người, lý do cũ vẫn xem được.
- Chưa kiểm được "ra khỏi danh sách quá hạn" (thẻ chưa quá hạn) và "hết nhắc".
- Thua không đóng việc, phải bấm "Đóng việc còn mở" — *nhỏ* (có thể cố ý).
- Mở lại phải qua hai hộp liền; hộp thứ hai đóng mất nếu bấm ra ngoài mà không báo — *nhỏ*.

## S6 — Sửa hạn thẻ; tick việc trên thẻ có hạn · L1

**Diễn biến**
1. #452 → Thông tin → Sửa → Hạn chót 13/12 → gõ 15/12/2026 → bấm "Xong" ở đầu khối. Hạn **vẫn 13/12**, **không báo gì**, Lịch sử không thêm dòng. Làm lại, gõ ngày rồi Tab: hiện hộp **"Gia hạn — Hạn 13/12/2026 → 15/12/2026"** (Bên gây trễ: Khách / Nội bộ / Bên thứ ba — bắt buộc; Lý do — bắt buộc). Lần đầu hộp này hiện ra và bị đóng bởi cú bấm "Xong" bên dưới → thay đổi mất lặng lẽ.
2. Chọn Khách + lý do → Gia hạn → "Hạn thẻ: 15/12/2026 · còn 4 ngày"; Lịch sử **một** dòng "Hạn chót: 13/12/2026 → 15/12/2026 · Lý do: Gia hạn (khách): …". Bấm Xong đóng khối: không thêm dòng trùng. Không có câu "đã lưu", nhưng cũng không báo lỗi giả.
3. "Tick đã tương tác": **giao diện không có** nút / cột "đã tương tác" (Kanban, Danh sách, thẻ). Thử tương đương: tick việc "Thông tin khách hàng" → xong sau ~6 giây, không báo lỗi, hạn thẻ giữ 15/12, thẻ vẫn ở cột hạn của Danh sách. Việc vừa xong **tụt xuống cuối nhóm**, việc kế ("Nhu cầu") trồi lên đúng chỗ con trỏ — bấm thêm một lần là tick nhầm việc khác — *nhỏ*.

**Mức: Khỏi một phần.** Lỗi QLCV1 (báo lỗi giả, Lịch sử ghi trùng) không lặp. Sót: gia hạn bị bỏ lặng lẽ khi hộp "Gia hạn" bị đóng ngoài ý muốn — *gây phiền* (người dùng tưởng đã đổi hạn). Phần "đã tương tác" **không thử được** (không có chức năng).
**Đề xuất:** đóng hộp Gia hạn mà chưa lưu thì ô hạn tô vàng + câu "Hạn chưa đổi — cần ghi lý do gia hạn". Giữ như cũ: hộp hiện khi rời ô ngày.

## S7 — Báo giá có hàng tặng 0 đ, VAT, dòng theo diện tích · L1

**Diễn biến** (deal #452)
1. Mở Báo giá · Hoá đơn → tìm "tủ" → danh mục chỉ có **một** mặt hàng "Tủ bếp dưới (thử chứng từ)" 2.600.000/m. Dòng mở rộng (▾) có: Diễn giải, Nhóm hạng mục, **Hệ số**, ô **Hàng tặng** — **không có ô dài × rộng / diện tích**; muốn tính theo m² thì gõ SL lẻ với ĐVT m2.
2. SL gõ **"3.5" → thành 35** (dấu chấm bị bỏ, thành tiền 91.000.000, không cảnh báo). Gõ "3,5" → 3,5 đúng (9.100.000). — *gây phiền / dễ sai tiền gấp 10*.
3. Dòng 1: Tủ bếp dưới SL 3,5 × 2.600.000, VAT 8% = 9.100.000. Dòng 2 tự nhập "Kính ốp bếp thử (tính m²)" ĐVT m2, SL 2,35 × 1.200.000, VAT 8% = 2.820.000. Dòng 3 tự nhập "Kệ gia vị thử (quà tặng)" 500.000, VAT 8%, tick **Hàng tặng** → đơn giá "—", thành tiền "**Tặng**", tổng **không** cộng 500.000 và **không** cộng VAT của dòng tặng.
4. Tổng: Cộng tiền hàng 11.920.000 · Thuế 953.600 · Tổng 12.873.600 — khớp tính tay (VAT cộng một lần, 8% × 11.920.000).
5. Lần đầu nhập xong 3 dòng, một cú bấm rơi ra ngoài hộp → hộp đóng, **mất hết dòng chưa lưu, không hỏi** (dòng nhắc "Chưa lưu — …" có nhưng không chặn đóng) — *gây phiền*. Làm lại, "Lưu dòng hàng".
6. Đóng hộp, mở lại: 3,5 · 2,35 · Tặng · 12.873.600 — **không đổi**.
7. Tạo báo giá **BG-00038 v1** 12.873.600 → Lập đơn **DH-00038** 12.873.600 → Lập hoá đơn **HD-00059** 12.873.600. Trang HD-00059 in từng dòng: 3,5 m · 2,35 m2 · "Kệ gia vị thử (quà tặng) · 8% · Tặng"; Cộng 11.920.000, Thuế 953.600, Tổng 12.873.600.

**Mức: Đã khỏi.** Số từng dòng và tổng giữ nguyên sau mở lại; VAT cộng một lần; báo giá = đơn = hoá đơn (lỗi QLCV1 `619c3a748`, `61de00978` không lặp).
**Sót:** "3.5" thành 35 không cảnh báo (*gây phiền*, tiền gấp 10 lần); không có ô kích thước để tính diện tích (*nhỏ*, hỏi anh Hùng có cần không); bấm ra ngoài mất dòng chưa lưu (*gây phiền*).
**Đề xuất:** ô SL nhận cả "." và "," là dấu thập phân (hoặc báo "dùng dấu phẩy"); hỏi "Bỏ dòng chưa lưu?" khi đóng hộp. Giữ như cũ: chỉ nhận dấu phẩy.

## S8 — Gộp hai lead cùng khách · L1

**Diễn biến:** menu Thao tác của lead (#451 lúc còn lead, #452, #453): Báo giá Excel · Sang Deal · Đổi phụ trách · Chuyển công ty · Mất · Xoá thẻ. Menu Thao tác của deal: Mở dự án · Trả về Lead · Đổi phụ trách · Báo giá Excel · Kế hoạch SX & VC/LĐ · Đơn phát sinh · Chuyển công ty · Thua · Xoá thẻ. **Không có "Gộp thẻ"** ở đâu (giống vòng 11). Chỉ có gộp **khách** ở trang khách (vòng 11 đã thử: gộp khách mang thẻ sang khách gốc nhưng hai thẻ vẫn là hai thẻ).
**Mức: Không thử được** (giao diện không có chức năng gộp thẻ). Lỗi QLCV1 (gộp mất việc / bình luận) không thể xảy ra, nhưng hai lead trùng có việc và bình luận thì phải chép tay sang một thẻ rồi xoá thẻ kia — *gây phiền* (lặp vòng 11).
**Đề xuất:** Thao tác → "Gộp vào thẻ #…" chuyển việc, bình luận, tệp, lịch sử. Giữ như cũ: xoá thẻ trùng.

## S9 — Xoá việc trên deal; việc thường không lọt vào Phát sinh · L1

**Diễn biến** (deal #452)
1. Ô "Thêm việc" cuối tab Công việc → gõ `[THỬ-V12-S] S9 việc thường: gọi lại khách` → Enter → việc vào nhóm giai đoạn đang ở (Deal mới), Lịch sử +1.
2. Tab **Phát sinh**: "Phân công phát sinh: chưa có", "Phát sinh (0)" — việc thường **không** lọt vào. (Menu CRM của Sale không có trang "Phát sinh" riêng; trang quản lý phát sinh để PM thử ở P3.)
3. Thùng rác cạnh việc → hộp "Xoá việc? Việc và checklist của nó bị xoá, không khôi phục được." (việc thường: không đòi lý do) → Xoá → việc biến mất sau ~6 giây.
4. (Ở S0: xoá việc **bắt buộc** "Hình ảnh thực tế" thì hộp đòi lý do ≥ 10 ký tự, cảnh báo sẽ phải tạo lại, lý do tự thành dòng Bình luận.)
5. Chưa thử "không có quyền xoá" (chỉ có thẻ của chính Sale; không đụng thẻ cũ của vai khác).

**Mức: Đã khỏi** (xoá được; việc thường không lẫn vào Phát sinh). Phần câu báo khi không có quyền: chưa thử.
- Việc bắt buộc có biểu tượng khoá 🔒 nhưng vẫn có thùng rác ở một số dòng — chưa rõ khoá nghĩa là gì — *nhỏ*.

## K5 dựng thẻ cho Kế toán (PM giao lúc 22:39) · L1

**Diễn biến:** Tạo thẻ `[THỬ-V12-K] K5 thu đủ — chị Thử K` (0900000129, 10 tr), **Hạn chót 09/12/2026 nhập được ngay ở hộp Tạo thẻ** → **#453** hiện "Hạn thẻ: 09/12/2026 · quá 2 ngày" → Gắn khách mới → Sang Deal (hạn vẫn đỏ "quá 2 ngày") → dòng hàng 10 tr → **BG-00039** (lần 1 báo "Máy chủ đang bận", lần 2 tạo được, chỉ một BG) → đợt "Thu đủ một đợt" 10 tr hạn **09/12** (ô ngày tô đỏ nhưng cho lưu; lần 1 báo "Máy chủ đang bận" và khối vẫn "Chưa chia đợt", **thực ra đã lưu** — lần 2 hiện hộp "Lý do dời hạn đợt đã tới hạn ("Thu đủ một đợt" 09/12 → xoá đợt) … như ghi đè", mình Huỷ) → **DH-00039** → **HD-00060** hạn thanh toán **09/12/2026** (lùi được) → cổng chốt (4 việc Xong + phiếu khảo sát không ảnh) → Chuyển tiếp → pipeline Khách hàng / Sản xuất → bấm thẳng bước **Hoá đơn** (qua Sản xuất, Vận chuyển/lắp đặt **không hỏi, không cần bàn giao SX**) → Thành viên → Thêm thành viên → tìm "Thử Kế" → tick → phải bấm thêm "Đưa 1 người vào danh sách chờ" rồi "Thêm 1 thành viên" → Thử Kế Toán (Tham gia).
Trả mã thẻ trong Bình luận #451 lúc 23:03, đánh thức Kế toán.
**Ghi nhận cho K5:** từ khi sang pipeline Khách hàng, thẻ mang nhãn "**Kết thúc 11/12/2026**" và dải "Thẻ đã kết thúc, còn 6 việc chưa xong"; hạn thẻ 09/12 **hết tô đỏ quá hạn** dù chưa thu đồng nào. Tức là "tắt quá hạn" xảy ra lúc **chốt hợp đồng**, không phải lúc thu đủ — Kế toán kiểm tiếp.
- Báo "Máy chủ đang bận" trong khi thao tác **đã lưu** → người dùng dễ bấm lại và tạo trùng (ở đây đợt có hộp lý do chặn lại; báo giá thì không thấy trùng) — *gây phiền*.
- Nhảy cột Sản xuất → Hoá đơn không hỏi gì trên deal chưa bàn giao SX — *nhỏ*, hỏi anh Hùng có cần chặn không.

## S10 — Đổi tên deal đã bàn giao SX · L1

**Diễn biến:** #451 (đã có SX #40, Lắp đặt #5) → bút chì cạnh tiêu đề → thêm " (S10 đổi tên)" → Lưu → tiêu đề đổi, Lịch sử "Sửa tiêu đề".
- Tab Phát sinh → Hành trình deal: SX #40 và Lắp đặt #5 **giữ tên cũ** `[THỬ-V12] Bếp + tủ áo — anh Thử Mười Hai`. Trên thẻ SX / LĐ, dòng "Đơn bán: #451 … (S10 đổi tên)" hiện **tên mới** của deal → không đổi ngoài ý muốn, vẫn thấy liên kết.
- Tìm tên **mới** ("S10 đổi tên"): ô tìm trên cùng CRM ra #451 ✓; trang Tổng quan dự án ("S10") ra #451 ✓; **Kanban Sản xuất "S10": "Không có thẻ nào khớp"** ✗.
- Tìm tên **cũ** ("Thử Mười Hai"): CRM ra #451 ✓; Dự án ✓; Sản xuất ra #40 ✓.

**Mức: Khỏi một phần.** Tên thẻ SX / LĐ không bị đổi theo (đúng), có đường nối. Sót: ở trang Sản xuất tìm theo tên deal mới không ra thẻ SX — *nhỏ* (tìm tên khách vẫn ra). Không có dòng ghi "đổi tên có chủ đích" ở thẻ SX.
**Đề xuất:** ô tìm Sản xuất / Lắp đặt tìm cả tên đơn bán. Giữ như cũ: tìm theo tên khách.

## S13 — Tìm đơn ở trang ngoài CRM sau khi bàn giao SX · L1

**Diễn biến**
- **Phân hệ Dự án → Tổng quan dự án**: ô "Tìm deal, khách, đơn, xưởng, thẻ…": "Mười Hai" ra #451 (Sản xuất · Kiểm tra chất lượng · 1 phát sinh · Lắp 20/12 · Thử Sản Xuất) ✓; "S10" ✓; **"DH-00037" ✗** và **"0900000120" ✗** → chỉ báo "Không có dự án nào khớp bộ lọc", không nói vì sao.
- Ô tìm trên cùng ở phân hệ Dự án lại là "**Tìm nhân viên** theo tên, mã NV, email" (khác CRM) — dễ nhầm, *nhỏ*.
- **Phân hệ Sản xuất → Kanban**: Sale **thấy và mở được** thẻ SX #40 (vòng 10 không mở được). Ô tìm Kanban: "Mười Hai" ra #40 ✓; "0900000120" ✗; "S10" ✗. Ô tìm trên cùng (ghi "Tìm thẻ theo tên, **SĐT**, #số…"): "0900000120" → "Không thấy thẻ nào khớp" ✗.
- **Phân hệ Lắp đặt**: mở được thẻ #5 qua chuông và qua link "Đơn bán #451".

**Mức: Khỏi một phần.** Lỗi QLCV1 (sau bàn giao không tìm thấy đơn ngoài CRM) đã khỏi khi tìm theo **tên**. Còn: tìm theo **SĐT** và **mã đơn (DH-…)** ở Dự án / Sản xuất không ra dù ô gợi ý ghi "SĐT", "đơn" — *gây phiền*; câu báo không nói vì sao.
**Đề xuất:** ô tìm Dự án / Sản xuất / Lắp đặt tìm cả SĐT khách và mã DH / HD; hoặc sửa chữ gợi ý cho đúng cái tìm được.

## X11 / L2 trả lời Xưởng và Đội lắp · L1

- **Chuông Sale** (mở lúc ~23:07) có đủ: 22:30 "Công ty Nhôm Kính Phúc Đạt đã tiếp nhận [SX #40]"; 22:31 "Thử Sản Xuất nhắc bạn trong [SX #40] … @Thử Sale (X11)"; 22:34 "#451 đã bàn giao lắp đặt…"; 22:50 "Ngày lấy hàng của [LĐ #5] đổi…"; 22:51 "Thử Lắp Đặt đề nghị dời ngày lắp [#451]"; 22:53 "Thẻ quá hạn 09/12: #453"; 23:03 Kế toán nhắc trong #453. Mục riêng **"Đề nghị đổi hạn chờ bạn duyệt (2)"** có nút Xem & duyệt / Từ chối. **Tin đánh thức (SendMessage) từ Xưởng / Đội lắp không tới phiên Sale** — Sale chỉ thấy khi tự mở chuông. Bình luận của xưởng / đội lắp **không hiện trên deal #451** (phải mở thẻ SX / LĐ).
- Bấm tin chuông: tin Kế toán → mở đúng #453 (nhưng ở tab Công việc, không nhảy tới Bình luận — *nhỏ*); tin Đội lắp → mở đúng thẻ Lắp đặt #5 (phân hệ Lắp đặt).
- **X11** trả lời trong Bình luận SX #40 (23:13, @Thử Sản Xuất — ô @ ở thẻ SX có Thử Sản Xuất và Quản trị).
- **L2 duyệt dời lắp**: chuông → Xem & duyệt → hộp "Duyệt dời ngày lắp 20/12 → 21/12" có bảng "Sẽ thay đổi": SX #40 hạn cột 18 → 19/12, hoàn thiện 18 → 19/12; Lắp đặt #5 hạn cột 19/12, lấy hàng 18/12 (không tự đổi) → Đồng ý dời → deal hiện 21/12 08:00, thẻ LĐ hiện 21/12 08:00. Lịch sử deal "Sửa ngày lắp · Lý do: Dời ngày lắp (nội bộ): Đề nghị của Thử Lắp Đặt…". **Bình luận deal không có dòng nào.**
- Mô tả thẻ Lắp đặt #5 hiện tên khách bị cắt lạ "Khách: [. a. T. M. Hai" — *nhỏ* (có thể là che tên, nhưng che hỏng).
- Trả lời Đội lắp trong Bình luận LĐ #5 (23:15, ô @ chỉ có "Tất cả").

## S11 — Dời ngày lắp từ deal · L1

**Diễn biến:** #451 → khối "Ngày lắp hẹn khách" (21/12/2026, 08:00; chú thích "Đổi ngày đã hẹn thì ghi lý do; thẻ Sản xuất / Lắp đặt nhận theo, hạn xưởng tính lại, xưởng và đội lắp được báo") → gõ 22/12/2026 → Tab → hộp **"Dời ngày lắp 21/12/2026 → 22/12/2026"**: bảng "Sẽ thay đổi" (SX #40 hạn cột 19/12, hoàn thiện 19/12 — không đổi vì 20/12 là Chủ nhật; LĐ #5 hạn cột 19/12, lấy hàng 18/12 không tự đổi), Bên gây trễ (bắt buộc), Lý do (bắt buộc) → Khách + lý do → Đổi ngày lắp → ô hiện 22/12/2026 08:00.
- Lịch sử: "Sửa ngày lắp · Lý do: Dời ngày lắp (khách): …" — **không ghi ngày cũ → mới**.
- **Bình luận: không có dòng nào** (vẫn 12).
- Thẻ Lắp đặt #5: ô "LẮP ĐẶT 22/12 08:00 · còn 11 ngày" ✓ nhưng **hạn thẻ LĐ vẫn 19/12**, lấy hàng 18/12 (giữ). Thẻ SX #40 hạn 19/12.
- Sự kiện lịch lắp: Hành trình deal có cột "Sự kiện – lịch lắp đặt" với #8 (sự kiện của Đội lắp, hạn 16/12) — không thấy sự kiện lắp mang ngày 22/12.
- Chuông xưởng / đội lắp: nhờ hai vai ghi lại (đã đánh thức).

**Mức: Khỏi một phần.** Có nút / ô dời ngay trên deal, hộp xem trước rõ, bắt lý do; ngày lắp sang thẻ LĐ. Sót: **không có dòng ở Bình luận** (QLCV1 WL:869 đòi có) — *gây phiền*, xưởng / đội lắp đọc thẻ của mình không thấy lý do Sale ghi; Lịch sử không ghi ngày cũ → mới — *nhỏ*; hạn thẻ LĐ và ngày lấy hàng không dời theo (có ghi "không tự đổi") — *nhỏ*, chờ Đội lắp xác nhận.
**Đề xuất:** dời ngày lắp thì tự ghi một dòng Bình luận trên deal và thẻ SX / LĐ: "Sale dời lắp 21/12 → 22/12 · Lý do: …".
- **Bổ sung S11 (Đội lắp trả lời 23:18 trong Bình luận LĐ #5):** chuông đội lắp **có** tin dời 20→21/12 (23:11) và 21→22/12 (23:13), mỗi lần 2 tin (một cho LĐ #5, một cho SX #40); thẻ #5 ngày lắp 22/12 08:00, lịch công đoạn tính lại (Giao hàng 21/12), **Lịch lắp tuần hiện #5 22/12 08:00**; nhưng hạn thẻ #5 vẫn 19/12 và lấy hàng vẫn 18/12 14:30. Chuông xưởng: chờ Xưởng ghi ở `xuong.md`.

## S12 — Tạo sự kiện (lịch hẹn khách) · L1

**Diễn biến**
1. CRM → Sự kiện → lịch tháng 12/2026 trống ("0 sự kiện") → **Tạo sự kiện** → hộp: Tiêu đề, Loại (Lắp đặt / Khảo sát / Bàn giao / Bảo hành / Gặp khách), Ngày, Giờ bắt đầu / kết thúc, Địa điểm (để trống = địa chỉ khách của deal), Deal (không bắt buộc), Phụ trách, Người tham gia, Mô tả.
2. `[THỬ-V12-S] S12 hẹn gặp khách chị Thử S2`, Gặp khách, 14/12/2026 09:00–10:00, Deal: gõ "#452" → gợi ý hiện chậm ~5 giây → chọn #452 → **Tạo sự kiện** → đỏ trong hộp: **"Không có quyền tạo bản ghi ở vị trí này"**. Bỏ gắn deal, bấm lại → cùng câu. Lịch vẫn trống.
3. Thử đường khác: việc "Tạo sự kiện" (nhãn **Chặn**) trên deal #452 ghi chú "Tạo lịch khảo sát (nút Thao tác → Lịch hẹn)" — menu Thao tác của deal (9 mục) **không có "Lịch hẹn"**.

**Mức: Còn lỗi — chặn việc.** Sale không tạo được lịch hẹn khách nào (khác lỗi QLCV1 "tạo rồi không hiện", nhưng nặng hơn: không tạo được). Có thể do cấu hình quyền của Thử Sale trên CSDL dev (câu báo nói "vị trí") — nhờ PM kiểm quyền "Sự kiện" của vai Sale. Hệ quả kèm: việc bắt buộc "Tạo sự kiện" ở cột Chờ khảo sát chỉ qua được bằng bấm "Xong" suông (S0), không gắn với sự kiện thật.
**Đề xuất:** Sale có quyền tạo sự kiện trên deal mình phụ trách; sửa chú thích việc "Tạo sự kiện" trỏ đúng nút; câu báo quyền nói rõ thiếu quyền gì.

## S14 — Bàn giao SX lần hai cùng xưởng, cùng phân loại · L1

**Diễn biến**
1. #451 (đã có SX #40, xưởng đã tiếp nhận) → Thao tác → Kế hoạch SX & VC/LĐ → hộp chuyển sang chế độ "đã bàn giao": khối SX #40 "Công ty Nhôm Kính Phúc Đạt · Hoàn thành – đóng gói · Đã tiếp nhận · Thử Sản Xuất", dòng "Xưởng đã tiếp nhận — giao nhầm thì nhờ phụ trách xưởng bấm 'Đổi xưởng / loại' trên thẻ Sản xuất"; **không còn ô chọn xưởng / phân loại, không có nút "Bàn giao Sản xuất"**, chỉ "Lưu kế hoạch". → Không bàn giao lần hai qua đây được.
2. Thao tác → **Đơn phát sinh** → hộp "Tạo đơn phát sinh — Thẻ Sản xuất mới ở xưởng này (cùng công ty làm lại), giữ khách của #451, không tạo deal CRM mới…" (Hạng mục mới, Ngày lắp lần 2, Hạn xưởng xong, Tên thẻ mới *, Ghi chú; **không có ô phân loại, không cảnh báo trùng**) → tên `[THỬ-V12-S] S14 bàn giao lần hai — anh Thử Mười Hai` + ghi chú "xưởng bỏ qua" → Tạo đơn phát sinh → hộp **đóng ngay, không câu báo**. Hành trình deal, Kanban / Danh sách Sản xuất (tìm "S14"): **không có thẻ mới**. Làm lại lần 2: y hệt.

**Mức: Không thử được** (phần "giao lần hai"). Ghi nhận: QLCV-2 **không cho** bàn giao lần hai qua Kế hoạch (khác QLCV1 đã bỏ chặn trùng); đường "Đơn phát sinh" bấm tạo **không ra thẻ, không báo lỗi** — *gây phiền*, đánh dấu **có thể do bản chưa áp** (565–572 chưa rõ đã áp chưa), không tính vào kết quả.

---

## Tổng kết Sale · L1

| # | Tình huống | Mức | Nặng (nếu còn lỗi) |
|---|---|---|---|
| S0 | Dựng dự án chung #451 → SX #40 | Xong | chặn việc tạm: cổng ảnh (qua nhờ PM) |
| S1 | Lead ở pipeline / khu vực khác | Khỏi một phần | nhỏ (tạo từ tab Deal âm thầm vào Lead); khu vực: không thử được |
| S2 | Tìm SĐT khách / đổi lọc / ngày | Khỏi một phần | (a) SĐT chỉ ở khách không ra — gây phiền |
| S3 | Hộp Lead → Deal | Đã khỏi | — |
| S4 | Lùi cột, Thua, mở lại | Đã khỏi | — |
| S5 | Việc chặn cột | Đã khỏi | — |
| S6 | Sửa hạn, tick việc | Khỏi một phần | gây phiền (gia hạn mất lặng lẽ khi hộp bị đóng) |
| S7 | Báo giá tặng / VAT / m² | Đã khỏi | (thêm: "3.5" thành 35 — gây phiền) |
| S8 | Gộp hai lead | Không thử được | không có chức năng gộp thẻ |
| S9 | Xoá việc; việc thường vs Phát sinh | Đã khỏi | — |
| S10 | Đổi tên deal đã bàn giao | Khỏi một phần | nhỏ |
| S11 | Dời ngày lắp từ deal | Khỏi một phần | gây phiền (không có dòng Bình luận) |
| S12 | Tạo sự kiện | **Còn lỗi** | **chặn việc** ("Không có quyền tạo bản ghi ở vị trí này") |
| S13 | Tìm đơn ngoài CRM | Khỏi một phần | gây phiền (SĐT, mã DH không tìm được) |
| S14 | Bàn giao SX lần hai | Không thử được | Đơn phát sinh không ra thẻ, không báo (có thể do bản chưa áp) |

**Đếm:** 14 tình huống (S1–S14) + S0. Đã khỏi 5 · Khỏi một phần 6 · Còn lỗi 1 · Không thử được 2. **Chặn việc: 2** (S12 tạo sự kiện; cổng ảnh ở S0 — môi trường thử).
**Việc làm hộ:** K1/K2/K3 cho Kế toán trên HD-00058; dựng thẻ K5 #453 và ghi thu đủ 10 tr (HD-00060); duyệt đề nghị dời lắp của Đội lắp (L2); trả lời X11 (SX #40) và Đội lắp (LĐ #5).

**Chỗ đáng sửa nhất (Sale thấy)**
1. Sale không tạo được sự kiện (S12) — *chặn việc*.
2. Máy chủ báo "Máy chủ đang bận, chưa tải xong" trong khi thao tác **đã lưu** (đợt thanh toán, sửa hoá đơn) → dễ bấm lại tạo trùng; mở trang mất 10–25 giây suốt vòng — *gây phiền* (có thể do 5 phiên cùng chạy trên máy chủ dev).
3. Tìm theo SĐT không ra (SĐT chỉ ở khách — S2a; Dự án / Sản xuất — S13).
4. Dời ngày lắp không để dòng ở Bình luận (S11); hoá đơn đã thu sửa **tăng** không hỏi lý do (K3).
5. Ô SL nhận "3.5" thành 35 (S7); bấm ra ngoài hộp báo giá / hộp gia hạn mất dữ liệu chưa lưu, không hỏi (S6, S7).
6. Không có gộp thẻ (S8); @ không gọi được Xưởng / Đội lắp từ deal (S0, lặp vòng 11).

**Trao đổi:** tin đánh thức (SendMessage) từ các vai **tới trễ, dồn một lần** sau khi Sale đã xong (~23:25: 9 tin của PM, Kế toán, Xưởng, Đội lắp gửi từ 22:09 trở đi) — mở lại #451 (12 bình luận), #453 (2) và chuông: không có gì mới ngoài những tin đã xử lý. Trong lúc làm, mọi việc Sale biết đều qua **Bình luận khi mở thẻ** hoặc **chuông** (chuông có đủ tin, bấm mở đúng thẻ). Sale đánh thức PM 4 lần, Kế toán 4, Xưởng 3, Đội lắp 2.

Lưu ý dữ liệu thử còn lại: #451 (lắp 22/12, HD-00058 còn 50 tr), #452 (BG/DH/HD-00059 12.873.600, Deal mới), #453 (K5, đã thu đủ, cột Hoá đơn). Cổng ảnh: #451 và #453 đã qua — PM bật lại "Bắt buộc" được.
