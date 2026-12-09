# Vòng 9: biên bản vai Sale

Tài khoản "Thử Sale" (Kinh doanh), công ty Nhôm Kính Phúc Đạt, `sale.localhost:5174`, ngày 09/12/2026, từ 13:40.
Cách làm: chỉ bấm / gõ trên giao diện (Chrome Browser 1, tab riêng). Không API, SQL, JavaScript. Đã đăng nhập sẵn, không nhập mật khẩu.

**Tóm tắt.** Đã làm phần Sale của 5 tình huống: C1, C2, C3, C5, C6 (C4 không có việc cho Sale). Ba tình huống C3, C5, C6 Sale phải **làm thay kế toán**.
**Chặn việc: 1 gốc** (tính cho vai kế toán): kế toán xem được tiền nhưng **không ghi thu, không đảo, không lập đơn / hoá đơn** trên deal do Sale phụ trách. PM đã cấp tạm "CRM xem tiền toàn công ty" rồi "CRM · Sửa · Toàn công ty" mà vẫn không có nút. Gặp ở C2, C3, C5, C6. Phía Sale thì làm được hết.
Đã hết so với vòng 8: K3 (xoá khoản thu không để dấu vết) → nay đảo, dòng gốc gạch ngang "Đã đảo" + dòng âm có lý do. K4 (quên hoá đơn) → trang Kế toán có khối "Deal đã chốt chưa có hoá đơn", bấm mở đúng thẻ, lập xong thì khối tự bỏ deal. C1 vòng 8 (kế toán không thấy tiền) → nay thấy, nhờ quyền tạm.
Gây phiền chính:
- Dấu vết đảo chỉ nằm trên trang hoá đơn; Lịch sử thẻ không có dòng ghi thu / đảo.
- Hoá đơn có tiền thì nút Huỷ biến mất, không có câu chỉ "đảo trước rồi huỷ".
- Hạn thanh toán trên hoá đơn (04/12) khác hạn đợt trên trang Kế toán (02/12); hoá đơn không có lịch đợt.
- Danh sách @ bị luồng tin che, một lần gửi nhầm người (@Thử Kế Toán thay @Tất cả).
- Tin chuông mở thẻ ở tab Công việc, không vào Bình luận; thanh tab xô khi tải, bấm nhầm Lịch sử.
- Máy chủ dev chậm: tải thẻ 10–25 giây, gửi bình luận 10–16 giây, một lần "Máy chủ đang bận".
Chưa kiểm được: Sale có nhận tin chuông khi **người khác** đảo khoản thu trên deal của mình không (C3 do Sale tự đảo, không có tin).
Ghi chú cách đếm: Sale thấy "Deal đã chốt chưa có hoá đơn (1)" (chỉ deal của mình), kế toán thấy 18 (cả công ty).

## Mở đầu (13:40–13:47)

- Chuông 99+. Tin mới nhất 10:14 09/12 (thẻ SX #31 chưa tiếp nhận). **Chưa có tin vòng 9 của PM.**
- Deal #305 → tab Bình luận (12): chỉ có luồng vòng 8. **Chưa có bình luận mở đầu vòng 9.**
- Sale mở được trang Kế toán (`/ke-toan`), thấy cả 3 tab: Việc cần làm (8), Phải thu, Lãi gộp dự án.
- Bình luận mở đầu vòng 9 của PM đăng ở #305 lúc **13:53**, @Tất cả @Thử Sale @Thử Kế Toán. Chuông Sale có tin "Nguyễn Quản Trị nhắc bạn trong [CRM — Kinh doanh #305]… VÒNG 9 KẾ TOÁN BẮT ĐẦU", 13:53. Sale thấy lúc ~14:00 khi PM đánh thức (lần mở chuông 13:52 chưa có).
- Bấm tin → mở #305 ở tab Công việc (tab có nhãn "Bình luận (14) · 2 mới"). Tải thẻ ~14 giây.
- PM giao: C1 = #292, C2 = #305 (HD-00031), C3 = ghi nhầm vào #305 rồi Đảo, ghi lại #369, C5 = #279 (trùng deal Sale đã tìm), C6 = hoá đơn lập ở C5 trên #279.
- Sale trả lời "đã nhận" trong luồng PM lúc 14:02 (gửi ~16 giây). **Lỗi danh sách @:** gõ "@" chỉ thấy dòng "Tất cả", khung danh sách bị luồng tin che phần trên. Bấm "Tất cả" nhưng tin gửi đi mang **@Thử Kế Toán** (bấm trúng dòng khác bị che). PM chỉ nằm trong phần trích dẫn. Mức: gây phiền (gửi nhầm người mà không biết trước khi gửi).

## C5 (chuẩn bị): deal thử đã chốt chưa có hoá đơn

- Kế toán → Việc cần làm → khối "Deal đã chốt chưa có hoá đơn (1)": **#279 [THỬ-XUONG] Khách A – 0900000201**, Sản xuất, Thử Sale, từ 03/12/2026.
- Bấm tên deal → mở đúng thẻ #279 (CRM, ngăn bên phải).
- #279: Giá trị 80.000.000 đ; mô tả "Khách đã cọc 30 triệu tiền mặt, còn nợ 50 triệu. Tủ bếp chữ L". Khối Báo giá · Hoá đơn: "Chưa có báo giá". Thành viên (1): chỉ Thử Sale. Thẻ đã kết thúc, còn 12 việc mở.
- Không cần chốt mới, không cần bắt ảnh.

## C1: nhận nhờ nhắc khách nợ quá hạn, deal #292

1. **Diễn biến.**
   - 13:52 kế toán đánh thức. Chuông tăng 134 → 135. Tin đầu: "Thử Kế Toán nhắc bạn trong [CRM — Kinh doanh #292] [THỬ-CA9] Khách báo đã CK: @Thử Sale [V9-C1]…", 13:52.
   - Bấm tin → mở đúng thẻ #292, nhưng ở tab **Công việc**, không vào thẳng Bình luận. Tab có nhãn "Bình luận (2) · 1 mới".
   - Bấm tab Bình luận hai lần đều trúng **Lịch sử**: thanh tab xô sang khi thẻ tải xong (tab "Hội thoại" lúc hiện lúc mất). Lần ba mới đúng.
   - Đối chiếu khối Báo giá · Hoá đơn của thẻ: BG-00011 Chấp nhận 80 tr, DH-00010 Mới 80 tr, HD-00015 **Chưa thu** 80 tr, Còn nợ 80 tr.
   - Bấm HD-00015: lần đầu (bấm theo nhãn) không chuyển trang, lần sau mới mở. Trang hoá đơn: hạn thanh toán **04/12/2026**, Đã thu 0, Còn phải thu 80 tr, khối "Khoản thu" có ô Đợt thanh toán. **Không có danh sách các đợt và hạn từng đợt.** Không ghi thu.
   - Quay lại thẻ: báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." Tải lại mất khoảng 25 giây.
   - Rê chuột lên tin kế toán → nút Trả lời (mũi tên) → khung "Trả lời Thử Kế Toán". Gõ "@Thử K": **danh sách không hiện**. Xoá, gõ "@" trần: hiện Tất cả / Nguyễn Quản Trị / Thử Kế Toán. Chọn Thử Kế Toán.
   - Gửi lúc 13:58, vòng quay khoảng 10 giây. Tin hiện trong luồng, có trích tin gốc của kế toán.
2. **Kết cục.** Xong. Sale nhận tin, đối chiếu số, trả lời trong luồng. Nhắc khách là việc ngoài phần mềm (gọi điện giả định, khách giả hẹn gửi ảnh CK trước 17:00). Tải ảnh CK lên tab Tài liệu: **cần người dùng** (phiên không chọn tệp được).
3. **Chức năng:** chuông, Bình luận + Trả lời trong luồng + @nhắc, khối Báo giá · Hoá đơn, trang hoá đơn.
4. **Hướng dẫn "?":** không mở (việc quen của Sale).
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Bấm tin chuông mở thẻ ở tab Công việc, không vào Bình luận | Tin là "@nhắc trong bình luận" nhưng phải tự tìm tab | nhỏ |
   | Thanh tab xô khi thẻ tải xong, bấm Bình luận trúng Lịch sử 2 lần | Tab "Hội thoại" hiện sau | gây phiền |
   | Hạn trên hoá đơn (04/12) khác hạn đợt Cọc trên trang Kế toán (02/12); trang hoá đơn không có lịch đợt | Sale không biết khách đang trễ đợt nào, hạn nào để nói với khách | gây phiền |
   | Gõ "@Thử K" không lọc ra tên, phải gõ "@" trần rồi chọn | Lọc tên có dấu / có khoảng trắng | nhỏ |
   | Máy chủ bận, tải thẻ ~25 giây; gửi bình luận ~10 giây | Máy dev đang chạy nhiều phiên | nhỏ (môi trường thử) |
   | Tin ghi chú 03/12 "Khách báo đã CK… chờ kế toán" của Sale không tới kế toán (không @, kế toán không là thành viên) | Như kế toán ghi: tin không có người nhận thì nằm im | gây phiền |
6. **Đề xuất** [đề xuất]: tin chuông "nhắc bạn trong…" mở thẻ ở tab Bình luận và cuộn tới đúng tin. Trang hoá đơn hiện bảng đợt (tên đợt, hạn, đã thu, còn nợ), hoặc ghi rõ "Hạn thanh toán" là hạn của đợt nào. Phương án giữ như cũ: giữ tab Công việc, chỉ thêm nhãn "1 mới" nổi hơn.
7. **Số liệu đối chiếu.** Trang Kế toán (Sale xem lúc 13:45): #292 hạn cũ nhất 02/12/2026, quá hạn 7 ngày, số quá hạn 24.000.000 đ. Thẻ: HD-00015 Chưa thu 80.000.000 đ, Còn nợ 80.000.000 đ. Khớp với tin kế toán (đợt Cọc 24 tr, HĐ còn nợ 80 tr). Hạn: lệch 02/12 (trang Kế toán) với 04/12 (hoá đơn).
8. **Trao đổi.** Nhận: @Thử Sale ở #292, 13:52, tới bằng **chuông** (sau khoảng 1 phút, khi Sale được đánh thức và mở chuông). Bấm chuông mở đúng thẻ, sai tab. Gửi: trả lời trong luồng ở #292, @Thử Kế Toán, 13:58. Đánh thức kế toán công nợ 13:59.

## C3: khoản thu ghi nhầm deal, đảo (Sale làm thay kế toán), deal #305

Kế hoạch là kế toán ghi nhầm rồi đảo, Sale chỉ nhận tin. Kế toán có quyền tạm "CRM xem tiền" rồi "CRM · Sửa · Toàn công ty" mà HD-00031 (#305, Sale phụ trách) vẫn không có ô Ghi khoản thu / nút Đảo. Kế toán nhờ Sale làm thay (bình luận 14:41).

1. **Diễn biến.**
   - 14:41 kế toán đánh thức → chuông có 2 tin kế toán ở #305 (14:06, 14:41) → bấm tin 14:41 → mở #305 (tải ~10 giây) → tab Bình luận.
   - Khối Báo giá · Hoá đơn → HD-00031. Trước khi ghi: đã thu 46.800.000 đ, còn nợ 2.000.000 đ.
   - Khối Khoản thu: Số tiền 1.000.000, Đợt "Còn lại (34.160.000 đ)", Ghi chú "[THỬ-V9-C3] ghi nhầm, của #369" → Ghi khoản thu (14:44). Đã thu 47,8 tr, còn nợ 1 tr. Dòng mới không ghi tên đợt.
   - Nút mũi tên cuối dòng (tên "Đảo khoản thu 1.000.000 đ") → hộp "Đảo khoản thu 1.000.000 đ": "Máy ghi một dòng âm trừ khoản này, khoản gốc vẫn ở lại sổ. Lý do ghi vào nhật ký; người chốt tiền và Sale phụ trách được báo." Lý do bắt buộc. Gõ "ghi nhầm deal, tiền của #369 [THỬ-V9-C3]" → Đảo khoản thu (14:45).
   - Kết quả trên hoá đơn: dòng 1.000.000 đ **gạch ngang**, cuối ghi "· Đã đảo"; thêm dòng **−1.000.000 đ** đỏ "Đảo · ghi nhầm deal, tiền của #369 [THỬ-V9-C3]". Hai dòng này mất nút đảo. Đã thu về 46,8 tr, còn nợ 2 tr.
   - Chuông Sale: **không có tin đảo**.
   - Thẻ #305 → Lịch sử (14): **không có dòng nào** về ghi thu hay đảo; mới nhất vẫn 09:58 08/12.
   - Báo kế toán trong luồng 14:49, đánh thức kế toán 14:50.
2. **Kết cục.** Đảo làm được, dễ hiểu, không mất dấu vết trên hoá đơn (hết chặn K3 vòng 8 ở phía hoá đơn). Nhưng kế toán không tự làm được trên deal của Sale → **chặn việc** cho vai kế toán (giao diện không có cách, kể cả sau "CRM · Sửa · Toàn công ty"). Ghi lại đúng #369: kế toán làm.
3. **Chức năng:** Khoản thu trên hoá đơn, Đảo khoản thu (560), Lịch sử thẻ, chuông.
4. **Hướng dẫn "?":** không mở. Hộp đảo tự giải thích đủ.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Kế toán không có ô Ghi khoản thu / nút Đảo trên deal của Sale, kể cả với "CRM · Sửa · Toàn công ty" | Quyền ghi thu đi theo người phụ trách deal, không theo vai | **chặn việc** (vai kế toán) |
   | Sale tự đảo thì không có tin chuông | Có thể máy không báo người bấm. Chưa kiểm được trường hợp kế toán đảo → Sale có nhận tin không | chưa kiểm |
   | Lịch sử thẻ không ghi ghi thu / đảo; hộp nói "lý do ghi vào nhật ký" nhưng Sale không thấy nhật ký ở đâu | Dấu vết chỉ nằm trên trang hoá đơn | gây phiền |
   | Dòng khoản thu không ghi tên đợt | Không biết khoản bị đảo trừ vào đợt nào | nhỏ |
6. **Đề xuất** [đề xuất]: Lịch sử thẻ thêm dòng "Ghi thu 1.000.000 đ (HD-00031)" và "Đảo khoản thu 1.000.000 đ — lý do …, người đảo". Quyền ghi thu / đảo cho vai kế toán (TRÌNH ANH HÙNG, vai Kế toán C-01). Dòng khoản thu hiện tên đợt.
7. **Số liệu.** HD-00031: trước 46,8 tr / còn 2 tr → sau ghi 47,8 / 1 → sau đảo 46,8 / 2. Công nợ #305 trên thẻ: 35.000.000 đ trước và sau (khớp lời kế toán 14:10: "công nợ deal 35 tr, khớp trang Kế toán").
8. **Trao đổi.** Nhận: kế toán @Thử Sale ở #305 (14:41), tới bằng **chuông** khi được đánh thức. Gửi: trả lời trong luồng ở #305, @Thử Kế Toán, 14:49. Lần này danh sách @ cuộn được, đủ 3 dòng, chọn đúng. Ô soạn giãn ra làm nút Gửi đổi chỗ, bấm lần đầu trượt.

## C5: deal đã chốt quên hoá đơn, deal #279

1. **Diễn biến.**
   - 13:45 Sale tìm ra #279 ở Kế toán → Việc cần làm → "Deal đã chốt chưa có hoá đơn (1)" (xem mục C5 chuẩn bị ở trên).
   - 14:15 kế toán báo: mở được #279 nhưng không có nút Dòng tự nhập / Tạo báo giá. Sau quyền "CRM · Sửa" thì có, kế toán lập BG-00031 80 tr, đặt Chấp nhận, nhưng **không có nút tạo Đơn / Hoá đơn**. Nhờ Sale (14:41).
   - Sale mở #279 → khối Báo giá · Hoá đơn → Mở → hộp "Dòng hàng & báo giá". Dòng BG-00031 có nút **"→ Lập đơn"**.
   - Lập đơn → hộp "Lập đơn hàng" (Điều khoản, Ghi chú "[THỬ-V9-C5] Sale lập thay kế toán") → DH-00031 Mới 80 tr, có nút **"→ Lập hoá đơn"**.
   - Lập hoá đơn → hộp có Hạn thanh toán (mặc định 16/12/2026), Điều khoản, Ghi chú "[THỬ-V9-C5] Sale lập thay kế toán; khách đã cọc 30 tr tiền mặt (chưa ghi thu)" → **HD-00050** Chưa thu 80.000.000 đ (14:47). Công nợ: Hoá đơn 80 tr, Đã thu 0, Còn nợ 80 tr. Đợt thanh toán: "Chưa chia đợt".
2. **Kết cục.** Hoá đơn lập được, nhưng bởi Sale. Kế toán dù có quyền tạm "CRM · Sửa · Toàn công ty" vẫn không có nút Lập đơn / Lập hoá đơn → **chặn việc** cho vai kế toán (cùng gốc C3). K4 vòng 8 (quên hoá đơn): phần "tìm ra" đã hết chặn nhờ khối "Deal đã chốt chưa có hoá đơn".
3. **Chức năng:** trang Kế toán (561) → Việc cần làm, hộp Dòng hàng & báo giá, Lập đơn, Lập hoá đơn.
4. **Hướng dẫn "?":** không mở. Câu dưới khối trên trang Kế toán "Lập hoá đơn từ khối 'Báo giá · Đơn · Hoá đơn' trên thẻ" chỉ đúng đường.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Kế toán không lập được Đơn / Hoá đơn trên deal của Sale | Như C3 | **chặn việc** (vai kế toán) |
   | Phải qua 2 bước BG → Đơn → Hoá đơn, mỗi bước một hộp | Không có "Lập hoá đơn" thẳng từ báo giá đã chấp nhận | nhỏ |
   | Cọc 30 tr tiền mặt chỉ nằm ở Mô tả, chưa có khoản thu | Deal cũ ghi tiền bằng chữ; hoá đơn mới hiện còn nợ 80 tr | gây phiền (số nợ sai cho tới khi ghi thu) |
6. **Đề xuất** [đề xuất]: vai kế toán có nút Lập hoá đơn trên mọi deal được xem tiền (TRÌNH ANH HÙNG). Báo giá đã chấp nhận có thêm "Lập hoá đơn" thẳng (giữ như cũ: vẫn để 2 bước).
7. **Số liệu.** HD-00050 80.000.000 đ = giá trị deal 80.000.000 đ = BG-00031. Trang Kế toán lúc 13:45: #279 trong khối "chưa có hoá đơn"; mở lại lúc 14:52: khối ghi "Deal đã chốt nào cũng đã có hoá đơn." (đã bỏ #279). Bảng quá hạn vẫn 8 deal, không đổi.
8. **Trao đổi.** Nhận nhờ ở #305 (kế toán, 14:41, chuông). Báo kết quả cùng tin C3 ở #305, 14:49, @Thử Kế Toán. Trước đó Sale báo #279 cho PM ở #305 lúc 14:02.

## C6: hoá đơn đã có khoản thu, cần huỷ, HD-00050 deal #279

Kế toán không ghi thu được trên deal của Sale nên nhờ Sale (bình luận 14:55 ở #305): ghi cọc 30 tr tiền mặt vào HD-00050, rồi xem nút "Huỷ hoá đơn". Không đảo, không huỷ thật.

1. **Diễn biến.**
   - Chuông "Thử Kế Toán nhắc bạn trong #305… Đã nhận, cảm ơn chị", 14:55 → bấm → #305 (tải ~10 giây, nhãn "Bình luận (21) · 1 mới", đầu thẻ hiện "TT đang xem").
   - #279 → khối Báo giá · Hoá đơn → HD-00050. Trên đầu trang: nhãn "Chưa thu", nút đỏ **"Huỷ hoá đơn"**, "Sửa hoá đơn", "In / Lưu PDF".
   - Khối Khoản thu: 30.000.000, Hình thức "Tiền mặt", Đợt "— Không theo đợt —" (hoá đơn chưa chia đợt), Ghi chú "[THỬ-V9-C6] khách cọc 30 tr tiền mặt (theo Mô tả thẻ), Sale ghi thay kế toán" → Ghi khoản thu. Đã thu 30 tr, còn nợ 50 tr.
   - Cuộn lên: nhãn đổi "Thu một phần". **Nút "Huỷ hoá đơn" biến mất**, chỉ còn Sửa hoá đơn / In. Không có chữ nào giải thích.
   - Báo kế toán ở #305 lúc 15:00, đánh thức kế toán.
2. **Kết cục.** Máy chặn huỷ hoá đơn đã có tiền (đúng ý 560). Nhưng chặn bằng cách **giấu nút**, không có câu chỉ đường "đảo khoản thu trước rồi mới huỷ". Người không biết sẽ đi tìm nút. Phần "đảo thu rồi huỷ" chưa làm (kế toán dặn không làm).
3. **Chức năng:** Khoản thu (tiền mặt), nút Huỷ hoá đơn (ẩn / hiện theo tiền đã thu).
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Có khoản thu thì nút Huỷ biến mất, không có câu chỉ đường | Không biết phải đảo khoản thu trước | gây phiền |
   | Kế toán không ghi thu / huỷ được trên deal của Sale | Như C3 | **chặn việc** (vai kế toán) |
   | Ghi chú hoá đơn còn "(chưa ghi thu)" sau khi đã ghi thu | Ghi chú gõ tay lúc lập, không tự đổi; sửa được qua "Sửa hoá đơn" | nhỏ |
6. **Đề xuất** [đề xuất]: giữ nút "Huỷ hoá đơn" nhưng mờ đi, rê chuột hoặc bấm thì hiện "Hoá đơn đã thu 30.000.000 đ. Đảo các khoản thu trước rồi mới huỷ được." kèm đường tới khối Khoản thu. Giữ như cũ: vẫn giấu nút, thêm một dòng chữ nhỏ dưới nhãn "Thu một phần".
7. **Số liệu.** HD-00050: 80 tr; trước: đã thu 0 / còn 80; sau: đã thu 30 / còn 50. Khớp mô tả thẻ ("đã cọc 30 triệu, còn nợ 50 triệu"). Kế toán báo (14:55): #279 đã vào Phải thu 80 tr "Chưa có hạn" (trước khi ghi cọc).
8. **Trao đổi.** Nhận: kế toán @Thử Sale ở #305, 14:55, chuông. Gửi: trả lời trong luồng #305, @Thử Kế Toán, 15:00. Danh sách @ phải cuộn mới thấy đủ 3 dòng.

## C2: khách chuyển thiếu 2 tr đợt 2, deal #305

1. **Diễn biến.** Kế toán (14:06, 14:41) báo xem được tiền #305: đợt "Còn lại" đã thu 32,16 / 34,16 tr, còn nợ đợt 2 tr, hạn 28/12; công nợ deal 35 tr, khớp trang Kế toán. Nhưng HD-00031 không có ô Ghi khoản thu → "giao diện không có cách" cho kế toán. Kế toán **không nhờ Sale ghi thêm**: khoản thu thiếu 2 tr này đã có từ vòng 8 (Sale ghi 32.160.000 đ ngày 08/12, ghi chú "[THỬ-V8-SALE] K1 khách chuyển đợt 2 thiếu 2 triệu, xin nợ tới lúc lắp 18/12").
2. **Kết cục.** Không có việc mới cho Sale. Sale thấy trên HD-00031 (lúc làm C3): 2 dòng thu 14.640.000 (Cọc) + 32.160.000, đã thu 46,8 tr, còn nợ 2 tr.
3. **Chức năng:** trang hoá đơn, khối Khoản thu.
4. **Hướng dẫn "?":** không dùng.
5. **Chỗ chưa giải được.** Kế toán không ghi thu được trên deal của Sale (**chặn việc**, như C3). "Ai được nhắc khi đợt 2 quá hạn": chưa kiểm được (hạn 28/12). Sale không được hỏi thêm.
6. **Đề xuất.** Như C3.
7. **Số liệu.** HD-00031 còn nợ 2.000.000 đ = đợt "Còn lại" còn nợ 2 tr (kế toán). Công nợ thẻ #305 35.000.000 đ = trang Kế toán (kế toán đối chiếu).
8. **Trao đổi.** Nhận 2 tin kế toán @Thử Sale ở #305 (14:06, 14:41) qua chuông; tin 14:06 Sale chỉ thấy khi được đánh thức lúc 14:41 (không được đánh thức riêng cho tin 14:06).
