# Vòng 10 — Sale (Thử Sale, `sale.localhost:5174`)

Dự án chung: deal #413 `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười`, SĐT 0900000110. Làm bằng Claude in Chrome, chỉ bấm giao diện.

## S1 — Lead → Deal → báo giá → đơn → chốt (L1, đang dở)

**Diễn biến**
1. CRM → Tạo thẻ (tiêu đề, SĐT, giá trị 150 tr) → Lead #413.
2. Thao tác → Sang Deal bị chặn: "Khách hàng chưa có, Số điện thoại chưa có (bắt buộc), Khu vực chưa có (bắt buộc)". SĐT gõ lúc tạo thẻ KHÔNG được coi là SĐT khách.
3. Cột Khách hàng → Gắn khách → Tạo khách mới (tên + SĐT) → gắn được. Sửa khách → nhập địa chỉ lắp. Mở lại hộp Sang Deal: địa chỉ có, còn thiếu Khu vực → chọn TP.Hồ Chí Minh.
4. Hộp Sang Deal tự đặt **Tên Deal theo mẫu "Tên khách · Địa chỉ · SĐT"**, đè tên đã đặt → phải gõ lại tên `[THỬ-V10]…` (có nút "Dựng lại theo mẫu").
5. Tab/ô Báo giá · Hoá đơn → Mở: danh mục chỉ có 1 mặt hàng ("Tủ bếp dưới"), không có đá/phụ kiện → dùng "Dòng tự nhập" 4 dòng (tủ bếp 60 tr, tủ áo 40 tr, đá 30 tr, phụ kiện 20 tr = 150 tr). Cột Quy cách để trống (mẫu quy cách 563 không tới được vì hàng tự nhập).
6. Lưu dòng hàng → Tạo báo giá (BG-00032 v1) → Đợt thanh toán Sửa: 3 đợt 45 / 75 / 30 tr → Lập đơn (DH-00032, báo giá chuyển "Chấp nhận").
7. Bấm bước "Đã ký hợp đồng": báo "Còn thiếu: 5 việc bắt buộc, 6 việc khác, chưa thu tiền cọc (đã thu 0 đ)" kèm nút "Vẫn chuyển". Bấm Vẫn chuyển → hiện danh sách việc chặn (Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Hình ảnh thực tế, Bản vẽ 3D). Bấm "Xong" được cho 4 việc đầu **không cần tệp**. "Hình ảnh thực tế" đòi Phiếu khảo sát, trường bắt buộc "Ảnh hiện trạng" cần tệp.
8. Điền phiếu (địa chỉ, ngày, người khảo sát, loại công trình, loại tủ chữ C/U, nhu cầu) → Lưu nháp. Bấm "Xong" → "Việc … chưa điền đủ Phiếu khảo sát: còn trống Ảnh hiện trạng". **Dừng: cần người dùng gắn ảnh** (Chrome không chọn được tệp).

**Kết cục:** deal #413 ở "Deal mới", chưa sang "Đã ký hợp đồng", Kế toán chưa lập hoá đơn/cọc được. Bình luận [S1] đã ghi trên deal.
**Chức năng dùng:** Tạo thẻ, Gắn khách, Sang Deal, Báo giá/Đợt TT/Lập đơn, chuyển giai đoạn có cổng, Phiếu khảo sát.
**Hướng dẫn "?":** chưa mở.
**Chưa giải được**
- Hộp Sang Deal tự thay Tên Deal theo mẫu, mất tên đã đặt — *gây phiền*. Đề xuất: giữ tên đang có, chỉ gợi ý mẫu.
- SĐT gõ lúc Tạo thẻ không thành SĐT khách; phải tạo khách lần nữa — *gây phiền*. Đề xuất: Tạo thẻ có SĐT thì tự tạo/gắn khách.
- Danh mục hàng gần như trống → báo giá phải gõ tay, không kiểm được mẫu quy cách 563 trên đường báo giá — *chặn việc kiểm 563*. Đề xuất: nhập danh mục thử (đá, kính, phụ kiện) trước vòng.
- Cổng chốt cho Xong 4 việc bắt buộc (hợp đồng, bản vẽ) mà không có tệp, trong khi "Hình ảnh thực tế" lại đòi tệp: không đồng đều — *nhỏ*. Đề xuất: việc "Cần: tệp" phải có tệp mới Xong.
- Khảo sát (ảnh hiện trạng) là điều kiện chốt hợp đồng cho deal đã có báo giá và đơn — thứ tự thật có thể ngược — *nhỏ*, hỏi anh Hùng.
- Địa chỉ lắp chỉ nằm ở hồ sơ khách; phiếu khảo sát phải gõ lại địa chỉ — *nhỏ*.
- Phần "lịch hẹn tư vấn" của S1 chưa làm (chưa thấy chỗ đặt lịch hẹn trên lead ngoài tab "Lịch tháng") — còn làm.
**Trao đổi:** viết bình luận [S1] trên deal. Chưa nhận tin vai khác.

## S1 tiếp (L1) — sau khi PM xoá việc ảnh
- Bấm thẳng "Đã ký hợp đồng" → đỏ: "Chưa chuyển được: đi qua giai đoạn 'Đã Khảo sát' trước — còn việc 'Hình ảnh thực tế' phải làm xong" (cổng không cho nhảy cóc, tải lại mới thấy bước thật).
- Bấm "Đã Khảo sát": chuyển được (mất ~8 giây, nút quay), nhưng **việc "Hình ảnh thực tế" tự sinh lại** từ bộ nhiệm vụ khi thẻ vào giai đoạn (Việc 5/11 → 5/12). Xác nhận chuyển sang "Đã ký hợp đồng" lại báo "1 việc bắt buộc chưa xong: Hình ảnh thực tế". **Chặn việc**: xoá việc không giữ được qua chuyển giai đoạn. Cần PM/ người dùng xoá lại khi deal đang ở Đã Khảo sát, hoặc tắt việc này trong Bộ nhiệm vụ. Đề xuất: xoá việc ở thẻ nên nhớ "đã bỏ" cho thẻ đó.
- Chuyển giai đoạn / xác nhận chậm 4–8 giây, màn hộp chỉ có khung xám lúc đầu — *nhỏ*.

## S1 kết (L1)
PM cho việc ảnh sinh lại theo mẫu tạm bỏ bắt buộc ảnh → điền lại phiếu khảo sát (phiếu nháp cũ mất, phải gõ lại toàn bộ) → "Lưu và xong việc" được → chốt "Đã ký hợp đồng" qua hộp "Vẫn chuyển" (còn cảnh báo 6 việc khác + chưa thu cọc, vẫn cho). Deal sang pipeline Khách hàng, giai đoạn **Sản xuất** (4 việc: đặt kính ốp, đặt đá, đặt phụ kiện, mô tả công trình). Đơn DH-00032 "Mới". Bình luận [S1 xong] đã ghi; Kế toán + PM đã được đánh thức (SendMessage đầu tiên gõ nhầm mã phiên, gửi lại đúng).
- Phiếu nháp không giữ giá trị khi mở lại — *gây phiền*.
- Chốt khi chưa thu cọc vẫn cho qua (chỉ cảnh báo) — ghi để PM xét, *nhỏ*.
- S1 chưa làm: lịch hẹn tư vấn.

## K1 hộ (L1) — Sale lập hoá đơn + ghi thu cọc
Kế toán (Thử Kế Toán) nhắn: trên thẻ #413 Kế toán không có nút Lập hoá đơn / Ghi khoản thu, nhờ Sale làm. Sale: Mở khối Báo giá · Hoá đơn → "→ Lập hoá đơn" cạnh DH-00032 → Lập hoá đơn (HD-00051, hạn 17/12). Bấm số HD-00051 → trang hoá đơn → cuộn xuống ô "Khoản thu": số tiền mặc định = toàn bộ nợ 150 tr (phải sửa thành 45.000.000), chọn Đợt "Đặt cọc (45.000.000 đ)" (mặc định là "Không theo đợt" — dễ quên), Ghi khoản thu → Đã thu 45 tr, còn 105 tr; đợt cọc 45/45 sau đó. Bình luận ghi lại, hai vai được đánh thức (nhận tin Kế toán qua tin nhắn đánh thức, mở thẻ thấy bình luận).
- Kế toán không có nút lập hoá đơn/ghi thu trên thẻ, vai Sale phải làm hộ — *gây phiền* (quyền cho kế toán ghi thu nằm ngoài thẻ: trang Hoá đơn / Công nợ?). Đề xuất: cho Kế toán nút ngay trên thẻ, hoặc ghi rõ ở hướng dẫn rằng làm ở /modules/crm/invoices.
- Ô Khoản thu điền sẵn toàn bộ công nợ và để "Không theo đợt": ghi thu cọc dễ lệch đợt — *nhỏ*. Đề xuất: điền sẵn số tiền của đợt đầu chưa thu.
- Dòng Đợt thanh toán dưới hoá đơn vẫn chưa kiểm sau ghi thu (cần mở lại khối).

## S2 — Bàn giao Sản xuất (L1)
**Diễn biến:** deal #413 → Thao tác (bánh xe) → "Kế hoạch SX & VC/LĐ" → hộp toàn màn hình: Xưởng (3 lựa chọn: Phúc Đạt / Hucabi / Metalla), Phân loại (Tủ bếp/Cửa/Cánh kính/Khác), Ngày lắp mặc định 19/12/2026 (máy tính sẵn kế hoạch 13/12, gia công 15, hoàn thiện 17, giao 18), lịch tháng hiện tải xưởng, Đội lắp "Xưởng chọn sau", tick "Đã kiểm tra, thông tin đúng" → "Bàn giao Sản xuất" → thanh xanh "Đã bàn giao Sản xuất", thẻ hiện "Ngày lắp hẹn khách 19/12/2026". Bình luận [S2] ghi, Xưởng + PM đánh thức.
**Kết cục:** xong, 0 chặn. **Hướng dẫn "?":** chưa mở.
- Xưởng liệt kê cả công ty khác (Hucabi, Metalla) trong danh sách chọn xưởng của deal Phúc Đạt — *nhỏ*, cần hỏi có đúng ý (xưởng gia công ngoài).
- Phân loại chỉ có 4 loại, deal này gồm Tủ bếp + tủ áo nhưng chỉ chọn được 1 — *nhỏ*.
- Ngày lắp tự gợi ý 19/12 (thứ Bảy) — dễ chấp nhận nhầm, không cảnh báo ngày nghỉ — *nhỏ*.

## S4 — Giao nhầm phụ trách một việc (LỖI, L1)
**Diễn biến:** tab Công việc → nhóm Sản xuất → việc "Đặt Đá" → mũi tên "Mở chi tiết việc" → ô "Người làm" (danh sách 25 người, **lẫn cả nhân viên thật** của công ty như Hoàng Thị Phượng Vân, Trần Hoàng Danh… cạnh tài khoản Thử) → chọn Thử Lắp Đặt (sai người: việc mua đá không phải của điều phối) → ô đổi ngay, thẻ ghi "Thành viên (2)". Sale chọn lại Thử Sale → được ngay, **không cần quản lý** (quy tắc 549 chỉ chặn đổi phụ trách của deal, không chặn đổi người làm một việc).
**Kết cục:** việc về lại Thử Sale; PM @ báo, chưa có trả lời. 0 chặn.
- Nhấp chip "Giao cho bạn" trên dòng việc không mở gì (phải mở chi tiết việc để đổi người) — *nhỏ*.
- Sau khi đổi lại, Thử Lắp Đặt **vẫn nằm trong Thành viên** của thẻ (2 người), không tự gỡ — *gây phiền*; chưa kiểm Thử Lắp Đặt có nhận chuông việc nhầm không (để vai Lắp đặt báo).
- Danh sách chọn người làm chứa nhân viên thật — dễ giao nhầm cho người thật và báo chuông cho họ — *gây phiền* (an toàn khi thử: chỉ chọn tài khoản Thử).
- Việc đổi người có hỏi lại/ghi lịch sử? Lịch sử thẻ tăng 9→10 (chưa đọc nội dung).

## S3 — Khách bớt tủ áo sau cọc (KH, L1)
**Diễn biến:** deal #413 → tab Phát sinh → "Ghi phát sinh": Loại phát sinh chỉ có 3 (Kính có phí, Kính không phí, Thiếu hàng) → chọn tạm "Kính không phí" (không có loại "bớt hạng mục") → mục Tính phí chọn "Giảm tiền — khách bớt hạng mục, lập hoá đơn điều chỉnh giảm" (hiện ô Số tiền giảm + Lý do bắt buộc, chú thích "Hoá đơn cũ giữ nguyên; doanh thu và còn phải thu giảm theo; xưởng được báo, không kèm số tiền") → 40.000.000 đ + lý do → Lưu phát sinh → dòng "Giảm tiền −40.000.000 đ · HD-00052 · Đã thu đủ". Bình luận [S3] ghi, đánh thức Kế toán, Xưởng, PM.
**Kết cục:** làm được trọn trên giao diện, 0 chặn. Hệ thống tự lập HD-00052 (hoá đơn điều chỉnh).
**Hướng dẫn "?":** chưa mở. Dòng chú thích tại chỗ đủ rõ.
- Loại phát sinh bắt buộc chọn nhưng không có loại hợp "bớt hạng mục" → phải chọn đại loại kính — *gây phiền* (số liệu báo cáo phát sinh theo loại sẽ sai). Đề xuất: loại "Khách bớt hạng mục" / cho phép để trống khi chọn Giảm tiền.
- Phát sinh giảm không chọn được hạng mục bị bớt (tủ áo) — chỉ gõ lý do; xưởng "được báo không kèm số tiền" nhưng không biết bỏ hạng mục nào — *gây phiền*, Sale phải ghi tay trong bình luận. Đề xuất: liên kết dòng hàng của đơn.
- Tab Phát sinh → "Hành trình deal" cột Sản xuất vẫn hiện nút "Bàn giao Sản xuất" dù đã bàn giao (SX #32 có rồi) — có thể dữ liệu cũ, chưa kiểm sau tải lại — *nhỏ*.
- Không có cổng riêng: bớt sau cọc không hỏi quản lý duyệt — chưa rõ cần không — hỏi anh Hùng.

## S6 — Lệnh /giao gõ sai người (LỖI, L1)
**Diễn biến:** tab Bình luận → gõ `/giao` → menu "Lệnh nhanh · Giao phát sinh": Kính có phí / Kính không phí / Thiếu hàng / **Tự do** (nội dung | thời gian | người) → chọn Tự do (ô thành `/task : `, hiện khung nhỏ "Chịu trách nhiệm: …" và ô Hạn bắt buộc chọn ngày) → gõ "Kiểm màu cánh tủ bếp với anh Mười | | Thử Sản Xúat" (cố ý gõ sai dấu): khung tự nhận **"Thử Sản Xuất"** (nhận gần đúng, sửa luôn lỗi chính tả) — nên để tạo lỗi thật tôi đổi sang người sai chức năng "Thử Lắp Đặt" → điền Hạn 12/12/2026 → Gửi. Kết quả: tin hệ thống "Đã tạo phát sinh — người nhận thấy ở Giao việc (Của tôi)"; trong tab Phát sinh → "Phân công phát sinh" có dòng, khối **CRM**, nguồn "Từ khách", chính: Thử Lắp Đặt. Sửa: bút chì → hộp "Sửa phân công phát sinh" → Khối phân công = Xưởng, Người chịu trách nhiệm chính = Thử Sản Xuất → Lưu → "Đã lưu phân công", dòng hiện Xưởng · Thử Sản Xuất.
**Kết cục:** sửa được trọn trên giao diện, 0 chặn. Hướng dẫn "?": chưa mở, nhưng khung gợi ý của lệnh tự giải thích.
- `/giao` tạo "phân công phát sinh" (không phải việc trong tab Công việc) và mặc định khối **CRM** + nguồn "Từ khách"; giao cho xưởng vẫn phải sửa tay khối — *gây phiền*. Đề xuất: lệnh đoán khối theo vai người nhận.
- Gõ sai người: nhận gần đúng tên tốt, nhưng nếu trùng người khác (danh sách có nhân viên thật) có thể gắn nhầm — chưa thử — *nhỏ*.
- Sửa xong **Thành viên của thẻ lên 3** (Thử Lắp Đặt từ S4/S6 + Thử Sản Xuất): người giao nhầm không tự bị gỡ — *gây phiền* (lặp S4).
- Bắt buộc có Hạn (ngày) mới gửi — hợp lý; nhưng hộp nhập ngày không báo lỗi khi bỏ trống (nút xám?) — chưa kiểm.
- Lỗi của tôi: bình luận S3 ghi "đơn còn 110 tr" — đúng là đơn 110 tr, còn phải thu 65 tr; đã đính chính ở bình luận S6.

## X4 báo Xưởng (KH, L1)
Báo khách đổi màu cánh qua bình luận [S6]/[S4/X4], đánh thức Xưởng. Chờ Xưởng làm.

## Xưởng không đọc được bình luận deal (phát hiện L1, sau S3/S6)
Xưởng nhắn: không đọc được bình luận của deal, nhờ Sale ghi rõ hạng mục bỏ lên thẻ SX. Sale thử mở thẻ SX #32 từ "Hành trình deal" → quay về danh sách CRM, **Sale không có menu Sản xuất**, không viết lên thẻ SX được — *chặn việc* (cách thông tin giữa Sale và xưởng). Đường vòng: tab Phát sinh → sửa "Phân công phát sinh" → ô Mô tả ghi rõ "bỏ Tủ áo âm tường 40 tr khỏi lệnh SX #32, khách đổi màu cánh" (giao Thử Sản Xuất, khối Xưởng); hộp có chú thích "xưởng ở công ty khác sẽ không thấy việc này — dùng Đơn phát sinh để xưởng nhận lệnh". Đề xuất: bình luận deal tự hiện ở thẻ SX liên kết, hoặc phát sinh giảm có chọn hạng mục bị bớt và đẩy sang xưởng.

## S7 — Khách hỏi "khi nào lắp?" (KH, L1)
**Diễn biến:** mở deal #413: cột trái "Ngày lắp hẹn khách 19/12/2026" (kèm chú thích đổi ngày phải ghi lý do); tab Phát sinh → "Hành trình deal": CRM "Sản xuất hạn 12/12" → SX #32 "Tiếp nhận lệnh, hạn 17/12/2026" → Lắp đặt "Chưa có". Trả lời khách: dự kiến lắp 19/12 (thứ Bảy), đội + giờ báo sau khi xưởng hoàn thiện 17/12. Ghi bình luận [S7].
**Kết cục:** trả lời được 1 nửa: có ngày hẹn, **không có đội lắp, giờ, trạng thái giao** trên thẻ Sale — *gây phiền*. Mở "?" không làm.
- Mục "Ngày lắp hẹn khách" ghi 19/12/2026 là thứ Bảy, không cảnh báo — *nhỏ*.
- Hạn CRM 12/12 (hạn thẻ) ≠ hạn xưởng 17/12 ≠ ngày lắp 19/12: ba mốc, dễ nhầm khi trả lời khách — *nhỏ*; đề xuất đặt nhãn rõ.
- Sale không có màn Lịch lắp (menu chỉ CRM/Bán hàng) nên không xem được đội/giờ — *gây phiền*.

## K5 theo sau — Sale chia lại đợt thanh toán
Kế toán đối chiếu: đơn sau giảm 110 tr, đã thu 45, còn phải thu 65 tr; báo "đợt 45/75/30 (150) khác hoá đơn 110". Sale: Mở khối Báo giá → hộp đợt tự hiện dòng cam "Tổng các đợt 150.000.000 đ khác tổng hoá đơn 110.000.000 đ" (tốt: tự cảnh báo) → Sửa → đợt 2 = 35 tr (đợt 3 giữ 30) → Lưu → hết cảnh báo, đợt: cọc 45/45, trước giao 0/35, sau NT 0/30.
- Phát sinh giảm **không tự chia lại đợt**, Sale phải sửa tay (dễ quên) — *gây phiền*. Đề xuất: khi lưu giảm, hỏi trừ vào đợt nào.

## X5 — Xưởng xin dời ngày lắp 19/12 → 22/12 (L1, Sale thấy ở chuông)
Xưởng nhắn "bên gây trễ Khách, hộp ghi Sale duyệt". Sale mở chuông → khối đầu **"ĐỀ NGHỊ ĐỔI HẠN CHỜ BẠN DUYỆT (2)"** (1 của #287 deal khác — không đụng; 1 của #413: "Dời ngày lắp — [CRM #413] … 19/12/2026 → 22/12/2026 — Khách đổi màu cánh khi đã cắt (X4), bỏ tủ áo; hạn thẻ đã lên 19/12 trùng ngày lắp, không còn ngày giao hàng. Xin lắp 22/12") → "Xem & duyệt" → hộp "Duyệt dời ngày lắp" (kèm "Sẽ thay đổi: Sản xuất #32 hạn cột 19/12, hoàn thiện 19/12 · Phụ trách và người tham gia các thẻ trên được báo xem lý do") → bấm "Đồng ý dời" → dòng đỏ **"Đề nghị đã được xử lý"** (không rõ ai xử lý trước, mình hay PM). Mở lại deal: "Ngày lắp hẹn khách 22/12/2026", Lịch sử +1. Tức ngày đã dời, nhưng báo lỗi đỏ gây hoang mang.
- Hộp duyệt báo lỗi đỏ "đã được xử lý" ngay sau khi bấm Đồng ý (có thể 2 người duyệt cùng lúc: PM + Sale) — *gây phiền*; không biết đã duyệt chưa tới khi mở lại thẻ. Đề xuất: hiện "Đã duyệt bởi X lúc …" thay vì lỗi đỏ.
- Chuông có chỗ "đề nghị chờ duyệt" tách khỏi danh sách thông báo — tốt, thấy được ngay (chuông không trôi tin ở đây).
- Dời lắp 19→22/12: 22/12 là thứ Hai; chưa kiểm khách đồng ý — Sale phải tự gọi khách (ngoài hệ thống) — *nhỏ*.
- Thẻ CRM hiện nền vàng "Thẻ đã kết thúc, còn 7 việc chưa xong" + nhãn "Kết thúc 10/12/2026" ở đầu thẻ dù deal đang ở Sản xuất (Khách hàng) — gây hiểu nhầm — *gây phiền*. Đề xuất: dùng nhãn "Đã ký" thay "Kết thúc".

## S5 — Khách hoãn 10 ngày khi xưởng đang làm (KH, L1, đang dở: đã tạm dừng, chưa mở lại)
**Diễn biến:** deal #413 → cột trái (cuộn xuống dưới "Ngày lắp hẹn khách") có 2 nút **"Ghi đã báo khách"** và **"Tạm dừng lệnh"** → hộp "Tạm dừng lệnh" (Thẻ Sản xuất / Lắp đặt cùng công ty dừng theo; xưởng, điều phối, người mua được báo): Lý do bắt buộc chọn 1 trong **Chờ cọc / Khách hoãn / Khách bớt hạng mục / Khách báo huỷ** + Ghi chú → Tạm dừng. Kết quả: hộp đỏ trong cột trái "Lệnh đang tạm dừng — Khách hoãn — Khách hoãn 10 ngày, hẹn mở lại sau 20/12; Thử Sale dừng lúc 10:50 10/12/2026. Thẻ Sản xuất / Lắp đặt cùng công ty không chuyển cột, không thêm vật tư" + nút "Mở lại lệnh". Bình luận [S5] ghi, đánh thức Xưởng + PM. Mở lại: chờ Xưởng báo đã thử kéo thẻ.
**Kết cục:** tạm dừng làm được 1 lần bấm; 0 chặn. Chưa kiểm xưởng/đội lắp bị chặn thật chưa (Xưởng báo), chưa mở lại.
- Hộp chỉ có lý do "Khách bớt hạng mục" (đúng với S3!) — nhưng S3 đã đi bằng Phát sinh giảm, hai chức năng chồng nhau, người dùng không biết chọn nút nào — *nhỏ*.
- Tạm dừng chỉ có ghi chú, không có ngày hẹn mở lại tự nhắc (ghi trong ghi chú) — *gây phiền*; đề xuất: ô "Hẹn mở lại ngày" + máy nhắc.
- Tạm dừng nằm nửa dưới cột trái, phải cuộn mới thấy — *nhỏ*.
- Sale **không viết được lên thẻ SX #32**: menu Sale không có Sản xuất, bấm "#32 … " ở Hành trình deal quay về danh sách CRM — giao diện không có cách — *chặn việc* (liên lạc Sale → xưởng chỉ qua Mô tả phân công phát sinh).

## S3 phần 2 — PM hỏi phụ kiện tủ áo (DM-00003) giữ hay trả (L1)
PM ghi hộ S3 lên thẻ SX #32 và nhờ Sale trả lời ở bình luận deal. Câu hỏi PM đến Sale **chỉ qua SendMessage** (không thấy ở tab Bình luận của deal, không có chuông báo dòng nào) — Sale không đọc được thẻ SX. Sale trả lời bằng bình luận [S3 trả lời PM] @Nguyễn Quản Trị: giữ nhập kho, chưa trả NCC; Kế toán/Mua quyết trả sau nếu NCC nhận. Phụ kiện tủ áo đã mua (DM-00003) vẫn nằm trong giảm 40 tr (phát sinh giảm không tách riêng tiền vật tư đã mua) — *gây phiền*: lệch giữa giảm cho khách và vật tư đã mua cho hạng mục bị bớt.
- Phát sinh giảm không phản ánh đơn mua/nhập kho liên quan (Sale phải hỏi qua lại qua PM) — *gây phiền*.

## S5 kết (L1) — Mở lại lệnh
Xưởng thử kéo thẻ SX khi đang tạm dừng: **bị chặn đúng** (banner chỉ cho sang Huỷ). Sale cuộn cột trái → "Mở lại lệnh" → hộp "Mở lại lệnh" (nhắc "Đang dừng: Khách hoãn — …"; ô **Lý do mở lại bắt buộc**, gợi ý "Kế toán báo đã nhận cọc…") → Mở lại → hộp đỏ biến mất, nút "Tạm dừng lệnh" trở lại. Bình luận [S5 mở lại] ghi, Xưởng + PM được đánh thức. 0 chặn.
- Nhận ra bên Xưởng chặn đúng: tốt. Chưa kiểm đội lắp (thẻ Lắp đặt chưa có).
- Hộp Mở lại bắt lý do — tốt (có dấu vết).
- Tin của Xưởng/PM đến Sale chỉ qua tin nhắn đánh thức + bình luận deal; bình luận ở thẻ SX không tới Sale (xem trên).

## Tóm lượt 1 (Sale) — đến 10:58
S1 xong (chặn việc: ảnh hiện trạng, đã qua nhờ PM bỏ bắt buộc). S2 xong 0 chặn. S3 xong 0 chặn. S4 xong 0 chặn. S5 xong 0 chặn. S6 xong 0 chặn. S7 xong 0 chặn. Thêm: K1 hộ (Kế toán không có nút), X5 duyệt dời lắp, chia lại đợt thanh toán sau giảm.
**Chặn việc còn lại:** Sale không vào được thẻ SX (viết/đọc bình luận), Kế toán không có nút lập hoá đơn/ghi thu trên thẻ.

## Nhận tin từ Đội lắp / Xưởng qua chuông (L1)
Mở chuông Sale lúc ~11:01 thấy: (11:00) "Thử Lắp Đặt nhắc bạn trong [Lắp đặt – Vận chuyển #2]: @Thử Sale L1: Đội lắp đã tiếp nhận thẻ Lắp đặt #2 (lấy hàng 21/12 08:00, lắp 22/12). Lệnh SX #32 đang tạm dừng (khách hoãn) nên đội chưa lên lịch giao cho tới khi xưởng báo làm lại" (tin này viết lúc lệnh còn dừng; Sale đã mở lại ~10:58 → Đội lắp thấy tin cũ, phải báo lại); (10:59) "thêm bạn vào Lắp đặt #2 — vai Tham gia"; (10:55) Xưởng báo kết quả thử kéo; (10:53) Xưởng báo X6 bàn giao lắp đặt (đơn vị lắp Công ty Nhôm Kính Phúc Đạt, giao 21/12, giờ lấy hàng 08:00; "Ngày lắp deal 22/12 đã tự cập nhật"). Bấm tin có mở đúng thẻ không: chưa thử.
- Chuông của Sale nhận được tin @Sale từ thẻ Lắp đặt/SX (khác tin ở bình luận thẻ SX không tới) — tốt: tin @ tới chuông sau ≤1 phút.
- Tin có dấu thời gian lúc lệnh còn dừng, sau mở lại tin cũ vẫn nằm đầu chuông không đánh dấu hết hiệu lực — *nhỏ*.
- Sale thành "Tham gia" thẻ Lắp đặt #2 nhưng vẫn không có menu Lắp đặt để mở thẻ — chưa kiểm bấm từ chuông.

## K2 + K3 hộ Kế toán (L1, Sale ghi thu)
**K2** (khách chuyển thiếu 3 tr đợt 2): trang HD-00051 (bấm số HD trong khối Báo giá·Hoá đơn của deal) → cuộn xuống "Khoản thu": số tiền mặc định = toàn bộ nợ 105 tr (sửa 32.000.000), chọn Đợt "Trước giao hàng (35.000.000 đ)" → Ghi khoản thu → đã thu 77 tr.
**K3** (ghi sai số): cố ý gõ 30.000.000 (thừa số 0) đợt Trước giao hàng → **được nhận ngay, không cảnh báo** dù 32+30 = 62 tr > đợt 35 tr (đã thu 107, còn nợ 43). Đảo: biểu tượng mũi tên quay lại cuối dòng → hộp "Đảo khoản thu 30.000.000 đ" ("Máy ghi một dòng âm hủy khoản; khoản gốc vẫn ở sổ. Lý do ghi vào nhật ký, người chốt tiền và Sale phụ trách được báo") — Lý do **bắt buộc** → khoản gốc gạch ngang "Đã đảo" + dòng đỏ "−30.000.000 đ Đảo · <lý do>" → đã thu về 77. Ghi lại 3.000.000 đợt 2 → đã thu 80 tr, còn nợ 70 tr (trên trang HD-00051).
**Kết cục:** làm được trọn, 0 chặn. Đảo có dấu vết, sổ không xoá — tốt.
- Ghi thu vượt đợt (62 > 35) **không cảnh báo**, chỉ chặn khi vượt công nợ hoá đơn — *gây phiền*. Đề xuất: cảnh báo vượt số đợt.
- Số tiền mặc định = toàn bộ công nợ và đợt = "Không theo đợt": dễ ghi sai (lặp K1) — *nhỏ*.
- Trang hoá đơn HD-00051 ghi "Còn phải thu 70.000.000" (150 − 80), **không trừ HD-00052 (−40)** → công nợ thật 30 tr; khối deal hiện 30 tr; hai nơi lệch 40 tr — *gây phiền / có thể chặn thu nhầm* khi thu đợt cuối theo số trên trang hoá đơn. Đề xuất: trang hoá đơn hiện công nợ cả đơn sau điều chỉnh, hoặc cảnh báo đã có hoá đơn điều chỉnh.
- Mọi lần ghi thu đều phải Sale làm vì Kế toán không có nút (lặp K1) — *chặn việc* nếu Sale vắng.

## K6 hộ — thu đợt cuối (L1)
Kế toán nhờ Sale ghi thu 30 tr đợt "Sau nghiệm thu" (chuyển khoản). Sale: trang HD-00051 → ô Khoản thu: số tiền 30.000.000 + đợt "Sau nghiệm thu (30.000.000 đ)" → Ghi khoản thu. Trang hoá đơn: đã thu 110 tr, **còn nợ 40 tr** (không trừ HD-00052). Khối deal: **Còn nợ 0 đ**. Nhưng HD-00051 vẫn nhãn **"Thu một phần"**, không thành "Đã thu đủ" — *gây phiền* (hoá đơn gốc không biết hoá đơn điều chỉnh âm); đề xuất: trạng thái hoá đơn tính theo công nợ sau điều chỉnh. Thẻ deal vẫn "Sản xuất / Kết thúc 10/12" và dải "Thẻ đã kết thúc, còn 7 việc chưa xong" (đã thu đủ nhưng thẻ không tự sang Hoàn thành). 0 chặn. Bình luận [K6 hộ] ghi, Kế toán + PM đánh thức.

## LƯỢT 2 — S8: khách thêm kệ gia vị 6 tr sau nghiệm thu, lắp chung lần 2 (24/12) (KH, L2)
**Diễn biến:** deal #413 → tab Phát sinh → "Ghi phát sinh" → Loại phát sinh bắt buộc (chọn "Kính có phí" — không có loại "thêm hạng mục"), Tính phí = "Có phí — lập hoá đơn, cộng vào công nợ" → ô "Số tiền" 6.000.000 + ghi chú → Lưu phát sinh. Kết quả: dòng "Kính có phí · Có phí 6.000.000 đ · **HD-00053 · Chưa thu**" + tự sinh dòng **"Thu tiền phát sinh: Kính có phí — … · Nguyễn Quản Trị · Chưa xem · hạn 16/12/2026"**. Mở khối Báo giá·Hoá đơn: có HD-00053 6 tr; Công nợ: hoá đơn 116 tr, đã thu 110, **còn 6 tr**; **đợt không tự thêm** — dòng cam "Tổng các đợt 110.000.000 đ khác tổng hoá đơn 116.000.000 đ". Sửa đợt → Thêm đợt "Trước giao lần 2" 6.000.000, hạn 10/12/2026 (hôm nay) → Lưu → hết cảnh báo, hiện "Trước giao lần 2 · hạn 10/12/2026 · 0 đ / 6.000.000 đ". Không ghi thu theo yêu cầu PM. Bình luận [S8] ghi, Xưởng (X7) + PM được đánh thức.
**Kết cục:** làm trọn bằng giao diện, 0 chặn. Trả lời câu hỏi PM: đợt **không** tự thêm.
- Việc "Thu tiền phát sinh" tự giao **Nguyễn Quản Trị** (quản trị), không giao Kế toán, hạn 16/12 (6 ngày) — *gây phiền*; đề xuất: giao người có quyền thu (Kế toán) và hạn theo đợt.
- Loại phát sinh không có "Thêm hạng mục / làm thêm" (chỉ Kính có phí/không phí/Thiếu hàng) — *gây phiền* (lặp S3).
- Phát sinh tăng không tự cộng vào báo giá/đơn (BG, DH vẫn 150 tr, chỉ có hoá đơn 6 tr) — *nhỏ*, hỏi anh Hùng (đơn bán không khớp hoá đơn).
- Tin nhắn/thông tin kệ gia vị chỉ nằm ở ghi chú phát sinh, không có hạng mục để xưởng thấy trên lệnh SX (xưởng phải đọc bình luận deal — mà xưởng không đọc được) — *chặn việc* nếu không có đường báo (lặp phát hiện lượt 1).

## L2 — duyệt dời lắp lần 2 + đặt đợt quá hạn để thử cổng (Sale)
**Duyệt 22/12 → 24/12:** chuông (11:40) → "Đề nghị đổi hạn chờ bạn duyệt (2)" → mục #413 "Thử Lắp Đặt: [THỬ-V10-LAP] L7 lắp lần 2 tấm đá bù, xưởng làm xong đá, lắp 24/12" → Xem & duyệt → hộp tải ~3 giây (khung xám; bấm quá sớm trúng nút khác vì hộp dịch xuống), hiện "Sẽ thay đổi: Lắp đặt – Vận chuyển #2 · Hạn cột 21/12/2026 · Lấy hàng 22/12/2026 (không lệch đổi)" → Đồng ý dời → mục biến khỏi chuông, **không báo lỗi đỏ** (khác lần trước ở X5). Chuông còn tin "Ngày lắp lần 2: 24/12/2026 (không theo ngày lắp deal)" — tách ngày lắp lần 2 khỏi ngày lắp deal tốt.
**Đợt quá hạn:** khối Báo giá·Hoá đơn → Sửa → đổi hạn đợt "Trước giao lần 2" 10/12 → 09/12/2026: ô hạn hiện đỏ khi nhập ngày quá khứ (không chặn) → Lưu → "Trước giao lần 2 · hạn 09/12/2026 · 0 đ/6.000.000 đ". Không ghi thu. 0 chặn.
- Hộp duyệt có khung tải, nút chuyển vị trí khi dữ liệu về — *nhỏ*.
- Cho nhập hạn đợt trong quá khứ, chỉ tô đỏ — *nhỏ* (đúng yêu cầu thử cổng).

## S9 — Ghi đè cổng giao hàng "khách trả khi lắp" (LỖI, L2): KHÔNG THỬ ĐƯỢC
PM bỏ S9: cổng giao hàng không bật hộp nào (kể cả với quản trị) nên không có hộp "ghi đè" để Sale thử; quyền "Ghi đè cổng giao hàng · Chỉ bản thân" không có chỗ dùng trên giao diện. Ghi nhận: **tính năng ghi đè cổng giao hàng không kiểm được ở vòng này** (cờ cổng chỉ bật tạm, không thấy hộp/nút ghi đè trên thẻ Sale) — *chưa kiểm*. Sale chưa ghi thu 6 tr (HD-00053, đợt Trước giao lần 2) theo dặn PM.

## S10 — Đóng deal trước khi lắp lần 2 xong, 6 tr chưa thu (LỖI, L2)
**Diễn biến (11:47):** mở deal #413 (đang "Sản xuất", lắp lần 2 chưa xong, HD-00053 6 tr chưa thu, đợt "Trước giao lần 2" quá hạn 09/12) → bấm bước cuối **"Hoàn thành"** trên thanh tiến trình. **KHÔNG hộp xác nhận, KHÔNG cảnh báo, KHÔNG chặn**: thẻ chuyển thẳng sang Hoàn thành (3 bước trước đều đánh dấu xanh Vận chuyển/lắp đặt, Hoá đơn, Hoàn thành), nhãn "Hoàn thành · Kết thúc 10/12/2026", Lịch sử 12→14. Dải vàng "Thẻ đã kết thúc, còn **8** việc chưa xong" + nút "Đóng việc còn mở" (trước đó còn 7 → thêm việc "Thu tiền phát sinh" 6 tr). Bấm "Đóng việc còn mở" → hộp **"Đóng việc còn mở — Việc được đánh dấu xong, kết quả ghi lý do bạn nhập"**: danh sách tích sẵn 8 việc: Kiểm màu cánh tủ bếp (Thử Sản Xuất), **Thu tiền phát sinh: kệ gia vị 6 tr (Nguyễn Quản Trị)**, Thông tin khách hàng, Đặt kính ốp, Đặt Đá, Nhu cầu, Đặt phụ kiện, Mô tả công trình (Thử Sale); ô **Lý do bắt buộc**; nút "Huỷ" / "Đóng 8 việc". Sale bấm **Huỷ** (không xác nhận) — không đóng việc nào.
**Kết cục:** thử "kéo deal sang Hoàn thành" **thành công ngay** — hệ thống KHÔNG chặn dù còn 6 tr chưa thu và lắp lần 2 chưa xong. Deal #413 hiện đang ở **Hoàn thành** (do bấm thử); PM quyết có lùi lại không (bấm lại bước "Vận chuyển/lắp đặt" hoặc "Sản xuất").
- **Chặn việc lớn:** đóng deal không kiểm công nợ (còn nợ 6 tr), không kiểm thẻ SX/lắp đặt còn mở, không kiểm việc "Thu tiền phát sinh" — mất dấu thu tiền, xưởng/lắp tiếp tục chạy trên thẻ đã "Hoàn thành". Đề xuất: chặn Hoàn thành khi công nợ > 0 hoặc thẻ SX/Lắp còn mở; hoặc hộp xác nhận liệt kê.
- Hộp "Đóng việc còn mở" tích sẵn mọi việc, kể cả việc giao cho người khác (Thu tiền phát sinh của quản trị, Kiểm màu của xưởng): người đóng hộ việc của người khác — *gây phiền*; bắt lý do là tốt.
- Nhãn "Kết thúc 10/12/2026" hiện từ trước khi thẻ hoàn thành (lặp phát hiện cũ) — *nhỏ*.

## S11 — Ghi thu 6 tr hộ Kế toán khi deal đã Hoàn thành (L2)
Kế toán nhờ ghi thu 6 tr HD-00053 (chuyển khoản). Sale: khối Báo giá·Hoá đơn → bấm số HD-00053 → trang hoá đơn → Khoản thu: số tiền đã sẵn 6.000.000 (đúng công nợ), chọn đợt "Trước giao lần 2 (6.000.000 đ)" → Ghi khoản thu → đã thu 6 tr, còn 0.
**Kết cục:** ĐƯỢC — hệ thống không chặn, không cảnh báo dù deal #413 đang **Hoàn thành**. Deal: HD-00053 "Đã thu đủ", **Còn nợ 0 đ**, việc "Thu tiền phát sinh" tự chuyển **Xong 10/12/2026** (Việc 8/15, "Thẻ đã kết thúc, còn 7 việc chưa xong"). Thanh tiến trình thẻ hiện "Hoá đơn · (đang ở)" và "Hoàn thành 10/12" cùng lúc (vạch nhãn lạ) — *nhỏ*. HD-00051 vẫn "Thu một phần" (lặp K6) — *gây phiền*.
- Ghi thu sau Hoàn thành không bị gì chặn: tốt cho việc thu muộn, nhưng cùng cơ chế với S10 — thẻ Hoàn thành không "khoá" — *nhỏ* (hỏi anh Hùng có muốn khoá).
- 0 chặn.

## S12 — Khách xin MỘT hoá đơn tổng cuối 116 tr đã thu đủ (KH, L3)
**Diễn biến:** (1) Menu Sale → Hoá đơn (`/modules/crm/invoices`): danh sách 41 chứng từ; dòng #413: **HD-00053** 6 tr "Đã thu đủ" còn 0; **HD-00052** −40 tr "Đã thu đủ" còn **−40.000.000**; **HD-00051** 150 tr "Thu một phần" hạn 17/12 còn **40.000.000** (tổng "Cộng" cuối bảng gộp mọi thẻ, không lọc theo khách). (2) Mở HD-00051: nút "Huỷ hoá đơn", "Sửa hoá đơn", "In / Lưu PDF" — chỉ in từng hoá đơn, **không có nút gộp / hoá đơn tổng cuối**. (3) "Sửa hoá đơn" HD-00051 mở hộp sửa (ngày, hạn, chiết khấu, 4 dòng hàng sửa/xoá/thêm được): có thể xoá dòng "Tủ áo 40 tr" và thêm "Kệ gia vị 6 tr" để HD-00051 = 116 tr, nhưng khi đó HD-00052 (−40) và HD-00053 (+6) vẫn còn → công nợ lệch, phải huỷ cả hai — Sale **không làm** (chỉ mở rồi Huỷ hộp, không lưu). (4) Nhờ Kế toán xem bên họ (Phải thu / Công nợ / báo cáo) có phiếu tổng không.
**Kết cục:** giao diện Sale **không có cách ra một hoá đơn tổng đúng 116 tr trong 1 thao tác**: khách phải nhận 3 hoá đơn (150 / −40 / +6) hoặc Sale sửa HD-00051 + huỷ HD-00052/53 (rủi ro lệch sổ) — *gây phiền / chặn việc* khi khách cần hoá đơn gốc. Đề xuất: nút "Hoá đơn tổng" gom hoá đơn + hoá đơn điều chỉnh của một thẻ thành 1 phiếu in (116 tr, đã thu 116, còn 0); trạng thái HD-00051 tính theo công nợ sau điều chỉnh. Hướng dẫn "?": chưa mở.
- Danh sách hoá đơn cho thấy HD-00052 "Đã thu đủ" nhưng còn nợ −40 tr (số âm) — dễ hiểu nhầm — *nhỏ*.
- In / Lưu PDF chưa bấm (mở hộp in của trình duyệt, phiên không xem được bản in).

**S12 phía Kế toán (xác nhận):** Kế toán báo cũng không có hoá đơn tổng 116 tr; chỉ in rời HD-00051/52/53, HD-00051 còn ghi 40 tr (sai). Hai phía khớp: không có cách trên giao diện — kết luận S12 giữ nguyên (*chặn việc*).
Chi tiết Kế toán thêm: Phải thu / Công nợ chỉ liệt kê deal còn nợ → #413 (nợ 0) không xuất hiện; Lãi gộp dự án có dòng #413 doanh thu 116 tr nhưng là báo cáo nội bộ (có chi phí, "Tạm tính"), không giao khách được; Kế toán không lập/gộp hoá đơn. Cách duy nhất hiện nay: in rời HD-00051/52/53 và giải thích (HD-00051 còn ghi 40 tr sai).

## TÓM TẮT CHẶN VIỆC THEO LƯỢT (chốt khi PM dừng vòng sau lượt 3)
**Lượt 1 (S1–S7 + K1/K2/K3/K6 hộ + X5):** *chặn việc* — (a) việc "Hình ảnh thực tế" đòi tệp ảnh, rồi tự sinh lại khi vào "Đã Khảo sát" (PM phải đổi mẫu tạm); (b) Sale không vào được thẻ SX, xưởng không đọc được bình luận deal → báo xưởng chỉ qua Mô tả phân công phát sinh; (c) Kế toán không có nút lập hoá đơn / ghi thu → Sale phải làm hộ mọi khoản thu. *Gây phiền:* tên Deal bị đè khi Sang Deal; SĐT lúc Tạo thẻ không thành SĐT khách; loại phát sinh không có "bớt hạng mục"; phát sinh giảm không tự chia lại đợt; thành viên thẻ không tự gỡ người giao nhầm; ghi thu vượt đợt không cảnh báo; trang hoá đơn không trừ hoá đơn điều chỉnh; hộp duyệt dời ngày báo lỗi đỏ khi đã xử lý.
**Lượt 2 (S8, S9 bỏ, S10, S11, L2):** *chặn việc* — S10: bấm "Hoàn thành" trên deal chuyển thẳng, không hộp xác nhận, không kiểm công nợ 6 tr / lắp lần 2 chưa xong (hộp "Đóng việc còn mở" tích sẵn 8 việc, lý do bắt buộc); S9 không thử được (cổng giao hàng không có hộp ghi đè). *Gây phiền:* phát sinh tăng không tự thêm đợt, việc "Thu tiền phát sinh" tự giao quản trị chứ không Kế toán; thẻ Hoàn thành vẫn ghi thu được (S11 ok, công nợ về 0, HD-00051 vẫn "Thu một phần").
**Lượt 3 (S12):** *chặn việc* — không có hoá đơn tổng 116 tr trên giao diện Sale hay Kế toán (chỉ in rời HD-00051/52/53; HD-00051 ghi còn 40 tr sai).
**Số liệu cuối deal #413:** hoá đơn 116 tr, đã thu 116 tr (HD-00051 còn nhãn Thu một phần), công nợ deal 0, thẻ ở "Hoàn thành". Tạm dừng lệnh đã mở lại. Không còn lệnh Sale nào đang chạy. Biên bản kết thúc, Sale không thao tác thêm.

## Còn chờ
(không — vòng 10 dừng sau lượt 3)
- S10 (đóng deal trước khi lắp lần 2 xong): chờ PM báo sau khi Đội lắp nghiệm thu lần 2. Chưa ghi thu 6 tr.
- S2 bàn giao Sản xuất (chờ Kế toán cọc? chưa kiểm).
- Người dùng gắn ảnh hiện trạng (qua PM) để chốt deal → Kế toán K1 → S2 bàn giao Sản xuất.
