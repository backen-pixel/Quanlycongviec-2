# Vòng 8: biên bản vai Sale

Tài khoản "Thử Sale" (Kinh doanh), công ty Nhôm Kính Phúc Đạt, `sale.localhost:5174`, ngày 08/12/2026, khoảng 09:29–10:03.
Cách làm: chỉ bấm / gõ trên giao diện (Chrome Browser 1). Không API, SQL, JavaScript. Không nhập mật khẩu (đăng nhập do người dùng làm lúc 09:29).

**Tóm tắt.** Đã làm 4 tình huống chủ (S1, S2, S3, S4). Đã tham gia 10 tình huống của vai khác: L1, L2, L3, X1 (qua S1), X2, X3, K1, K2, K4 (lượt 2), và K3 không có việc cho Sale.
**Chặn việc: 2.**
1. Bình luận trên deal không tới Xưởng và Đội lắp: hai vai này không mở được deal #305, Sale không @ được họ trên deal, và Sale không mở được thẻ SX #26 / #28. Mọi việc chỉ đi được khi người kia thêm Sale vào thẻ của họ (SX #23, LĐ #1) rồi trao đổi ở đó.
2. (lượt 2, K2) Ghi "Giảm tiền" một phần (1 tr) có chọn "Đảo phát sinh S1" thì máy coi như bớt **cả** phát sinh. Mọi ô của S1 bị đóng, xưởng nhận tin "Không cần làm nữa", ô tủ trên biến mất, xưởng **tạm dừng cắt** tủ trên mà khách vẫn mua. Sale phải nhắn xưởng bằng bình luận mới cứu được.
Gây phiền chính:
- Ô thu tiền phát sinh vẫn giao quản trị.
- "Thẻ nhận ô" trống.
- Duyệt dời ngày lắp không đổi thẻ LĐ #1.
- Lần lắp 2 không có chỗ ghi.
- "Có trễ không" vẫn ghi "Đúng tiến độ".
- Danh sách @ lúc đủ người, lúc thiếu.
- Máy chủ chậm: gửi một bình luận mất 4–20 giây, có lúc báo "Máy chủ đang bận".

## Kiểm lại chỗ đã sửa của vòng 7

| Chỗ sửa | Kết quả vòng 8 | Mức còn lại |
|---|---|---|
| "Thêm ô" → Xưởng có "Thẻ nhận ô" + "Ghi cho người giữ ô" | Có hộp và ô lời ghi. **"Thẻ nhận ô" chỉ có "— Máy tự chọn —"**, không liệt kê thẻ SX nào (thử 2 lần, chờ 5 giây; vòng 7 có #23, #28). Máy tự gắn #23. Lời ghi không hiện trên dòng ô phía Sale. Đội lắp cũng gặp: thêm ô Xưởng báo "không có thẻ cùng công ty". | **gây phiền** (lùi so với vòng 7) |
| "Có trễ không" có ngày lắp hiện tại | Có: "Ngày lắp hiện tại 22/12/2026 (2 lần lắp) · Hạn lắp 19/12/2026". Vẫn ghi **"Đúng tiến độ"** dù 22/12 > 19/12. Khối Lịch lắp nay khớp ngày deal. | gây phiền |
| Thêm người vào dự án trong hộp phân công | **Đã sửa.** Bộ phận "Kế toán" có trong khối CRM (vòng 7 chỉ có Kinh doanh). Danh sách "Thêm người vào dự án" đủ mọi bộ phận. Chọn người thì hiện bước hỏi lại "Thêm Thử Lắp Đặt vào dự án? Họ sẽ thấy thẻ này…"; bấm Huỷ thì không thêm. | — |
| Nút "?" khi đang mở thẻ | **Đã sửa.** Nút "Hướng dẫn trang này" luôn hiện khi mở thẻ. CRM có nhiều mục đúng việc. Mục "Theo dõi phát sinh tới khi mọi người làm xong phần của mình" giải đúng cách ô tự đóng. Trang Lắp đặt: "Trang này chưa có hướng dẫn từng bước". **Không mục nào nói về Bình luận / @nhắc / ai đọc được bình luận ở đâu.** | nhỏ |
| Nhắc phụ trách có phản hồi | **Đã sửa.** Nút đổi thành "Đã nhắc". | — |
| Sale được báo khi xưởng tạo đơn làm lại | **Có.** Chuông 09:58 "Đã tạo đơn làm lại [Sản xuất #30] … L2 … ngày lắp lần 2: 22/12/2026". | — |

## S1 (KH): khách đã cọc xin thêm tủ trên, deal #305

1. **Diễn biến.**
   - Deal #305 → tab Phát sinh → "Ghi phát sinh".
   - Loại vẫn chỉ có Kính có phí / Kính không phí / Thiếu hàng. Mục "Tính phí" có thêm "Giảm tiền — khách bớt hạng mục".
   - Chọn "Kính có phí", "Có phí — chờ khách đồng ý", 6.000.000, ghi chú "[THỬ-V8-SALE] S1 Khách đã cọc xin thêm tủ trên 1,5 md (màu như tủ dưới)" → Lưu. Phiếu mở ô "Lấy ý khách" cho Sale, hạn 14/12.
   - "Khách đồng ý" → hộp hỏi lại → "Lập hoá đơn" → **HD-00048** 6 tr. Ô Sale tự Xong. Mở ô "Thu tiền phát sinh" giao **Nguyễn Quản Trị** (không phải Thử Kế Toán), "Chưa xem".
   - Không tự mở ô Xưởng. "Thêm ô" có Xưởng / Lịch lắp / Sale – báo khách ("Kế toán – thu tiền" ẩn vì đã có ô thu tiền). Chọn Xưởng, ghi lời cho xưởng, "Thẻ nhận ô" để máy tự chọn. Ô "Làm phần phát sinh" hiện sau ~3 giây, gắn Thẻ #23.
   - Tab Bình luận: gõ "@" chỉ ra Tất cả / Nguyễn Quản Trị / Thử Kế Toán. **Không có Thử Sản Xuất, Thử Lắp Đặt** dù cả hai là thành viên "Tham gia" (tab Thành viên 4). PM cũng gặp và ghi "(và Thử Sản Xuất, Thử Lắp Đặt)" bằng chữ thường.
   - Trả lời bình luận của PM (09:34): @Nguyễn Quản Trị @Thử Kế Toán @Tất cả, kèm tóm tắt S1.
2. **Kết cục.** Phần Sale tự giải. Xưởng nhận được nhưng phải đi đường vòng: PM nhắc xưởng ở SX #23 (09:38). Xưởng trả lời ở SX #23 (09:45, 09:50): "xưởng KHÔNG mở được deal #305… nên thêm chị vào thành viên thẻ này". Kết quả: S1 làm chung đợt #23, xong 17/12, kịp lắp 19/12.
3. **Chức năng:** ghi phát sinh chờ khách, khách đồng ý lập hoá đơn, phiếu phát sinh liên vai (538), Thêm ô có Thẻ nhận ô (542), Bình luận + @nhắc.
4. **Hướng dẫn "?":** mục "Theo dõi phát sinh…" đúng. Mục 5 viết "Người sửa được thẻ bấm + Thêm ô để thêm kế toán, xưởng…", nhưng ô Kế toán ẩn khi đã có ô thu tiền (giao quản trị), nên không chuyển được sang kế toán.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Trên deal không @ được Xưởng / Đội lắp; hai vai này không mở được deal | Danh sách @ / quyền xem deal | **chặn việc** (kênh deal) |
   | Ô "Thu tiền phát sinh" giao quản trị, không phải kế toán | Như vòng 7, chưa sửa | gây phiền |
   | Phát sinh thêm hạng mục không tự mở ô Xưởng | Như vòng 7 | gây phiền |
   | "Thẻ nhận ô" không liệt kê thẻ | Lùi so với vòng 7 | gây phiền |
6. **Đề xuất** [đề xuất]: danh sách @ trên deal gồm mọi thành viên thẻ. Nếu người được @ không mở được deal thì tin chuông đưa họ tới bản đọc được (hoặc bình luận chép sang thẻ SX / LĐ nối với deal). Ô thu tiền giao người có vai kế toán (TRÌNH ANH HÙNG nếu đổi người chốt tiền).
7. **Đã bấm:** CRM → #305 → Phát sinh, Ghi phát sinh, Khách đồng ý, Lập hoá đơn, Thêm ô → Xưởng; tab Thành viên; tab Bình luận.
8. **Trao đổi.**
   - Nhận bình luận PM ở #305 (09:33): thấy khi mở thẻ (nhãn "1 mới"), sau đó thấy trong chuông.
   - Viết trả lời ở #305 (09:34), @Nguyễn Quản Trị @Thử Kế Toán @Tất cả. Hiện "đã xem: Nguyễn Quản Trị". PM trả lời 09:37, nhưng trích tin gốc của PM, không trích tin của Sale.
   - Xưởng không đọc được bình luận ở deal. Tin của xưởng tới Sale bằng chuông "Thử Sản Xuất nhắc bạn trong [Sản xuất #23]" và "Thử Sản Xuất thêm bạn vào [Sản xuất #23]". Sale trả lời ở SX #23 (09:56).

## S2 (KH): khách phàn nàn trễ, đòi ngày lắp chắc chắn, deal #305

1. **Diễn biến.**
   - Dự án → tìm "#305" → trang Dự án.
   - "Đang ở đâu: Giao, lắp", "Ai đang giữ: Thử Lắp Đặt", "Việc tiếp theo: Sửa ống nước… hạn 09/12", "Có trễ không: Đúng tiến độ · Ngày lắp hiện tại 22/12 (2 lần lắp) · Hạn lắp 19/12".
   - SX #28, #29 "Chờ tiếp nhận". Bấm "Nhắc phụ trách #28" kèm lời nhắn → nút thành "Đã nhắc".
   - Bấm thẻ #28 trên trang Dự án: không mở. Mục Sản xuất → tìm #28: "Không có thẻ nào khớp" (Sale không là thành viên).
   - Bình luận ở #305 (09:41) @Tất cả: trả lời khách lắp 19/12, cánh thay lắp lần 2 ngày 22/12, nhờ xưởng / đội xác nhận.
2. **Kết cục.**
   - Xưởng tiếp nhận #28 lúc 09:47, xong 19/12, lần 2 giữ 22/12 (trả lời ở SX #23).
   - Đội lắp trả lời ở LĐ #1 (09:59): "đội CHƯA xác nhận được 22/12 trên hệ thống. Thẻ LĐ #1 chỉ có một ngày lắp…; đặt lấy hàng 22/12 thì báo 'Ngày lấy hàng sau ngày lắp', nút Lưu tắt. Đơn #28 không có thẻ Lắp đặt riêng". Đội cũng không mở được deal #305, nên không đọc được bình luận 09:41.
   - Sale trả lời khách được: lần 1 ngày 19/12 (sau X2 đổi thành 18/12), lần 2 ngày 22/12. Ngày lần 2 chỉ nằm trong bình luận, không có trên lịch.
3. **Chức năng:** trang Dự án (Đang ở đâu / Ai giữ / Có trễ không), Nhắc phụ trách, Bình luận.
4. **Hướng dẫn "?":** không mở (không bí).
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Lần lắp 2 (22/12) không ghi được vào thẻ LĐ / lịch | LĐ #1 chỉ có một ngày lắp; đơn làm lại không có thẻ LĐ riêng | **gây phiền** (đội đi theo ghi chú ngoài) |
   | "Có trễ không" ghi "Đúng tiến độ" khi ngày lắp hiện tại muộn hơn hạn lắp | Như vòng 7 | gây phiền |
   | Sale không mở được thẻ SX của deal mình; #26 không có nút Nhắc | Quyền xem thẻ SX | gây phiền |
   | Bình luận @Tất cả ở deal không tới xưởng / đội | Họ không mở được deal | (gộp vào chặn việc ở S1) |
6. **Đề xuất** [đề xuất]: thẻ LĐ có "lần lắp 2" (ngày + đơn làm lại) hiện trên Lịch lắp tuần. "Có trễ không" so ngày lắp hiện tại với hạn lắp. Thẻ SX trên trang Dự án bấm mở được (chỉ xem) cho Sale của deal.
7. **Đã bấm:** Dự án → Tổng quan dự án → ô tìm → #305; Nhắc #28; Sản xuất → ô tìm; CRM #305 → Bình luận.
8. **Trao đổi.**
   - Bình luận ở #305 @Tất cả (09:41): xưởng và đội không đọc được.
   - Tin xưởng tới bằng chuông (SX #23). Tin đội tới bằng chuông và khi mở LĐ #1 (nhãn "4 mới").
   - Bấm tin chuông thì mở đúng thẻ, nhưng ở tab Công việc, không vào thẳng tab Bình luận.

## S3 (LỖI): Sale báo giá thiếu hạng mục, deal #368

1. **Diễn biến.**
   - #368 → Phát sinh → "Thêm phân công".
   - Tiêu đề "[THỬ-V8-SALE] S3 Báo giá thiếu hạng mục gương cánh giữa", mô tả. Nguồn "Lỗi từ nhân viên" → hiện "Khối gây lỗi" → CRM. Khối phân công CRM → Bộ phận có **Kế toán, Kinh doanh** → chọn Kế toán.
   - Người chính lọc còn "Thử Kế Toán". "Thêm người vào dự án" đủ mọi bộ phận. Chọn Thử Lắp Đặt → hỏi lại → Huỷ.
   - Người chính Thử Kế Toán, hạn 11/12 → "Tạo phân công" → "Đã tạo phân công". Hộp chuyển sang "Sửa phân công", ô "Loại phát sinh" đổi thành "Chưa có loại — thêm ở Cài đặt → Phát…".
   - Bình luận ở #368 (09:52) @Thử Kế Toán.
2. **Kết cục.** Tự giải trong hệ thống. Lúc kết thúc phiên chưa có trả lời của Kế toán ở #368.
3. **Chức năng:** phân công phát sinh "Lỗi từ nhân viên" (539), thêm người vào dự án có hỏi lại (543).
4. **Hướng dẫn "?":** không cần mở.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Sau khi tạo, ô "Loại phát sinh" báo "Chưa có loại — thêm ở Cài đặt" | Hộp sửa không nạp lại loại | nhỏ |
6. **Đề xuất:** không.
7. **Đã bấm:** CRM → tìm 368 → #368 → Phát sinh → Thêm phân công → Tạo phân công → Đóng; Bình luận.
8. **Trao đổi.** @Thử Kế Toán ở #368 (09:52). Phiên Kế toán lần 1 chưa chạy; đã đánh thức phiên "lần 2" lúc ~10:00. Chưa có trả lời.

## S4 (LỖI): Sale ghi sai địa chỉ lắp khi đã có lịch, deal #305

1. **Diễn biến.**
   - Cột trái #305 → "Địa chỉ lắp" → gõ "[THỬ-V8-SALE] 15 Đường Đúng, Quận Thử (S4 sửa số nhà)". Hiện ô bắt buộc "Lý do đổi địa chỉ (đã có lịch lắp — điều phối và đội được báo)".
   - Nút "Lưu" **mờ** khi chưa có lý do (vòng 7: bấm không báo gì). Ghi lý do → Lưu → Lịch sử tăng 12 → 13.
   - Bình luận ở LĐ #1 (09:48) @Thử Lắp Đặt.
2. **Kết cục.** Tự giải. Đội lắp xác nhận (09:51):
   - Có chuông 09:42 "Địa chỉ lắp … đổi … Kiểm lại phí vận chuyển".
   - Lịch lắp tuần 19/12 và Bảng điều phối đội hiện địa chỉ mới; LĐ #1 và SX #23 cũng hiện.
   - Phụ: Lịch lắp nay ghi cả Sale, Kế toán, Xưởng như người đi lắp, vì đội thêm mọi người vào thẻ để @ được.
3. **Chức năng:** đổi địa chỉ lắp có lý do, báo điều phối / đội.
4. **Hướng dẫn "?":** không cần.
5. **Chỗ chưa giải được.**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Thêm người vào thẻ LĐ để @ được thì họ thành "người đi lắp" trên lịch | Thành viên thẻ = người lắp | gây phiền |
6. **Đề xuất** [đề xuất]: tách "người được bàn" (theo dõi / bình luận) khỏi "người đi lắp".
7. **Đã bấm:** CRM #305 → Địa chỉ lắp, Lý do, Lưu; LĐ #1 → Bình luận.
8. **Trao đổi.** LĐ #1 @Thử Lắp Đặt (09:48). Đội trả lời trong luồng (09:51). Sale thấy khi mở LĐ #1 (nhãn "mới").

## Tình huống của vai khác Sale đã tham gia

### L1 (Đội lắp): khách vắng nhà lần 2
- **Tin tới:** chuông 09:34 "Thử Lắp Đặt nhắc bạn trong [Lắp đặt – Vận chuyển #1] … Nhờ chị gọi khách hẹn lại… Đội rảnh 15/12 hoặc 19/12. Lưu ý: hộp Giao không thành không cho đặt 19/12 (so với ngày lắp 14/12 của deal)". Trước đó có chuông "Thử Lắp Đặt thêm bạn vào [LĐ #1] — vai Tham gia" (09:32). Bấm chuông mở LĐ #1 ở tab Công việc.
- **Sale làm:**
  - Giả lập gọi khách, khách chọn 19/12.
  - Deal #305 → "Ngày lắp hẹn khách" 14/12 → 19/12 → hộp "Dời ngày lắp" (Bên gây trễ: Khách; Lý do; "Sẽ thay đổi" SX #23, #29) → Đổi ngày lắp.
  - Trả lời trong luồng ở LĐ #1 (09:37).
- **Kết cục:** đội đặt lấy hàng 19/12 (trả lời 09:40). Xong.
- **Lệch thấy được:** trước khi đổi, deal ghi 14/12 nhưng LĐ #1 ghi "Ngày lắp 19/12 (Sale hẹn khách)".

### L2 (Đội lắp): cánh số 2 trầy
- **Tin tới:** ở LĐ #1 (09:44). Đội không thêm được ô Xưởng ("không có thẻ cùng công ty") và không @ được Thử Sản Xuất.
- **Sale làm:** báo khách (giả lập). Trả lời trong luồng (09:49): Sale cũng không nhắc được xưởng đúng chỗ. Báo xưởng ở SX #23 (09:56).
- **Kết cục:** xưởng tạo **SX #30** (làm lại cánh số 2, lắp lần 2 ngày 22/12). Sale có chuông 09:58.

### L3 (Đội lắp): khoan hỏng ống nước
- **Tin tới:** ở LĐ #1 (09:40), @Thử Sale @Thử Kế Toán, có ô "Báo khách sự cố" cho Sale.
- **Sale làm:**
  - Dòng ô ở tab Phát sinh của LĐ #1 chỉ có "Không cần làm", **không có nút Xong**. Bấm nhãn "Đang làm": không có gì.
  - Mở "?" ở trang Lắp đặt: "Trang này chưa có hướng dẫn từng bước"; tìm "ô phát sinh": "Không có việc nào khớp".
  - Tìm được việc ở tab Công việc của deal #305 → tick "Đánh dấu xong" → "Xong 08/12/2026 · Thử Sale".
  - Sau này mới đọc ở "?" của CRM: ô tự đóng khi bấm "Ghi đã báo khách" ở cột trái deal.
  - Trả lời luồng L3 (09:47) @Thử Lắp Đặt @Thử Kế Toán.
- **Kết cục:** Kế toán trả lời (09:51): "GIAO DIỆN KHÔNG CÓ CHỖ" ghi chi phí công ty chịu. PM: ai chịu chi phí là quyết định tiền → **TRÌNH ANH HÙNG**.
- **Mức (phía Sale):** gây phiền. Ô giao Sale ở thẻ LĐ không có nút Xong; phải biết tìm ở deal.

### X1 / X3 (Xưởng)
Gộp vào S1 / S2 ở trên. Xưởng nhận ô S1, tiếp nhận #28, hỏi lại hạng mục #28 (thay cánh số 1 cùng màu). Sale xác nhận ở SX #23 (09:56).

### X2 (Xưởng): khách giục lấy hàng sớm 3 ngày
- **Tin tới:** chuông 09:56 "Thử Sản Xuất nhắc bạn trong [Sản xuất #23] … X2 … Xưởng đã bấm 'Xin dời ngày lắp' 19/12 → 18/12". Chuông cũng có khối "Đề nghị đổi hạn chờ bạn duyệt (2)".
- **Sale làm:**
  - Giả lập khách nhận 18/12. Chuông → "Xem & duyệt" → hộp "Duyệt dời ngày lắp".
  - Hộp có cảnh báo đỏ "Ngày lắp mới sớm hơn ngày xưởng hoàn thiện… hỏi xưởng trước khi lưu", dù chính xưởng đề nghị.
  - "Sẽ thay đổi" chỉ có SX #23, #29 → "Đồng ý dời" (09:58). Đề nghị biến khỏi danh sách; thẻ SX #23 ghi "Lắp 18/12/2026".
  - Trả lời xưởng ở SX #23 (~09:59). Báo đội ở LĐ #1 (~10:02).
- **Chỗ hở:** sau khi duyệt, **thẻ LĐ #1 vẫn ghi "Giao 19/12 · Lắp 19/12", "Lấy hàng 19/12"** (trang tải lúc 10:00). Đội lắp có thể đi sai ngày.
  - Mức: **gây phiền** (có thể là lỗi dữ liệu; cần đội lắp xác nhận chuông có tin dời ngày không).
  - Chưa kiểm lại ô "Ngày lắp hẹn khách" của deal #305 sau khi duyệt.

## Lượt 2 (10:04–10:22): trả lời Kế toán, Xưởng, Đội lắp

PM, Kế toán, Xưởng, Đội lắp đánh thức nhiều lần.
- Chuông 10:04 có tin ở #368, SX #23, SX #30, LĐ #1.
- **Không có tin chuông nào cho bình luận 09:55 của Kế toán ở deal #305** (tin @Thử Sale). Sale chỉ thấy khi mở #305.

### S3 / K4 (Kế toán, #368)
- Kế toán trả lời 10:02 và 10:03. Đã nhận việc ở "Của tôi", nhưng **không lập được hoá đơn bù**: không thấy khối Báo giá · Hoá đơn, không thấy BG-00029 / DH-00029.
  - Cách hệ thống có: Sale ghi phát sinh "Có phí" nếu khách trả.
  - Lỗi của Sale thì công ty chịu, nhưng giao diện không có chỗ ghi chi phí này.
- Sale trả lời (10:06, @Tất cả vì danh sách @ chỉ còn "Tất cả"):
  - Sale không tự bắt khách trả. Ai chịu là quyết định tiền → **TRÌNH ANH HÙNG**.
  - **K4: Sale không chốt được #368.** "Đã ký hợp đồng" → "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn" bắt xong "Hình ảnh thực tế" (phiếu khảo sát có ảnh) và báo chưa thu cọc.
  - Phiên thử không tải được tệp nên K4 cần người dùng tải một ảnh. Giống vòng 7.

### K2 (Kế toán nhờ Sale, #305)
- Kế toán (09:55) không thấy tiền của deal nên nhờ Sale ghi. Đề nghị cấp quyền xem tiền cho vai Kế toán (K-01, TRÌNH ANH HÙNG).
- Sale làm:
  - Phát sinh → "Giảm tiền — khách bớt hạng mục, lập hoá đơn điều chỉnh giảm".
  - "Đảo phát sinh nào" chọn "Kính có phí · 6.000.000 đ · 08/12" → số tiền tự điền 6.000.000 → sửa thành 1.000.000, lý do → Lưu. Ra **HD-00049** −1.000.000 đ "Đã thu đủ".
- Kết quả:
  - Số cuối 5 tr nằm ở hai chứng từ (HD-00048 +6 tr chưa thu, HD-00049 −1 tr). Không có một hoá đơn 5 tr.
  - **Lỗi:** mọi ô của S1 chuyển "Xong", kể cả "Thu tiền phát sinh" dù HD-00048 chưa thu, và "Làm phần phát sinh" của xưởng. Xưởng nhận 10:11 "Không cần làm nữa — … Phát sinh đã bị đảo (khách bớt)" và tạm dừng cắt tủ trên.
  - Sale báo xưởng ở SX #23 (~10:21): khách chỉ bớt bản lề, vẫn làm tủ trên.
- Mức: **chặn việc** (xưởng dừng làm phần khách vẫn mua; tiền phải thu bị đánh dấu xong).
- Đề xuất [đề xuất]: giảm một phần thì không đóng ô; chỉ đảo hẳn khi số giảm bằng số phát sinh. Tin cho xưởng nói rõ "bớt một phần".

### K1 (Kế toán nhờ Sale, #305)
- #305 → HD-00031 → khối "Khoản thu".
- Form vẫn như vòng 7: số mặc định = cả phần còn nợ (34.160.000), đợt "— Không theo đợt —"; chọn đợt "Còn lại" **không tự đổi số**.
- Ghi 32.160.000 đ đợt "Còn lại" (thiếu 2 tr) → còn nợ đợt 2.000.000 đ.
- Đợt "Còn lại" hạn 28/12, đã sau ngày lắp 18/12 nên không dời. Khối Đợt thanh toán có dòng "Tổng các đợt 48.800.000 đ khác tổng hoá đơn 81.800.000 đ" (do các hoá đơn phát sinh). Còn nợ cả deal 35 tr.
- Ai được nhắc khi quá hạn: chưa kiểm được (chưa tới hạn).
- Báo Kế toán ở #305 lúc 10:16. Gửi mất ~55 giây, có báo "Máy chủ đang bận".

### X2 (tiếp)
- Đội lắp xác nhận (10:05): **chuông đội KHÔNG có tin dời ngày lắp** sau khi Sale duyệt; chỉ có tin Sale @.
  - Đội tự đặt lại lấy hàng 18/12. Ngày lắp trên LĐ #1 vẫn 19/12, đội không sửa được (chỉ có "Xin dời ngày lắp").
  - Deal #305 và SX #23 đã là 18/12.
  - **Kết luận:** duyệt đề nghị dời ngày của xưởng không đổi thẻ LĐ và không báo đội. Mức: **gây phiền cao** (đội có thể đi sai ngày).
- **Tin trả lời X2 của Sale ở SX #23 lúc ~09:59 không gửi được**, không có báo lỗi. Bản nháp còn nằm trong ô bình luận, phát hiện lúc 10:20 khi gõ tin mới. Mức: **gây phiền** (tin không tới mà người gửi tưởng đã tới).
- Xưởng (10:04) tạo SX #30 cho L2 (lắp lần 2 ngày 22/12) và SX #31 cho X3 (cắt lại 2 tấm, ngày lắp không đổi).

## Lượt 3 (10:22–10:30)

- **Đội lắp (X2):** đội đánh thức báo "có bình luận mới ở LĐ #1", nhưng LĐ #1 không có bình luận mới (vẫn 15; tin cuối là của Sale lúc 10:18, "Đã xem: Thử Lắp Đặt").
  - Thay vào đó chuông có "Thử Lắp Đặt đề nghị dời ngày lắp [#305] 19/12 → 18/12 … deal #305 đã 18/12 nhưng thẻ LĐ #1 còn 19/12". Đội dùng "Xin dời ngày lắp" để vá chỗ LĐ #1 không theo deal.
  - Sale bấm "Xem & duyệt": phần "Sẽ thay đổi" tải mãi. "Đồng ý dời" báo **"Máy chủ đang bận, chưa tải xong"** 2/2 lần → chưa duyệt được. Đã báo PM.
  - Bình luận 10:25 của đội ("đã bấm Xin dời ngày lắp… nhờ chị duyệt") **chỉ hiện ở lần mở thẻ thứ hai** (~10:30). Lần mở 10:23 không thấy.
  - ~10:31 duyệt lại được. "Sẽ thay đổi" chỉ có SX #23, #29, #31, **không có LĐ #1**. Sau khi duyệt, **LĐ #1 vẫn "Lắp đặt 19/12"** (lấy hàng 18/12 do đội tự đặt).
  - Kết luận: cả đề nghị dời ngày do chính đội lắp gửi cũng không đổi được ngày lắp của thẻ LĐ. Mức: **gây phiền cao**. Đội đi theo 18/12 ngoài hệ thống. Đã trả lời đội ở LĐ #1.
- **Xưởng (K2, tiếp):** xưởng báo qua chuông đã mở lại ô tủ trên S1 (bấm nhãn Xong → Chờ → Đang làm), làm tiếp đủ 1,5 md, xong 16/12, lắp 18/12. Chặn việc K2 được xưởng tự gỡ bằng tay; lỗi gốc vẫn còn.
- **Xưởng:** báo "có bình luận mới ở SX #23" hai lần, nhưng SX #23 vẫn 9 bình luận (tin cuối của Sale). Tin trong chuông chỉ là tin cũ (10:04 X3, 10:19 hỏi K2).
  - Có thể tin của xưởng cũng chưa gửi được (giống tin X2 09:59 của Sale). Chưa xác minh được.
- **K3 (Kế toán, #369):**
  - Tin tới bằng chuông ("Thử Kế Toán thêm bạn vào [#369]" + "nhắc bạn trong [#369]", 10:09). Bấm chuông mở thẳng thẻ #369, tab Công việc.
  - Kế toán hỏi Sale có thấy HD-00045 không: **không**. Thẻ #369 (Lead, phụ trách Thử Kế Toán) không có khối Báo giá · Hoá đơn với Sale. Sale cũng không có tin gì về khoản thu bị xoá ở HD-00038 (#336), vì không phải Sale phụ trách.
  - Đã trả lời ở #369 (~10:27). Mức: nhỏ với Sale. Ý chính thuộc biên bản Kế toán: "người chốt tiền và Sale phụ trách được báo" nhưng cả hai đều là kế toán.

## Trao đổi: nhận xét chung (điểm 8)

| Câu hỏi | Kết quả |
|---|---|
| Tin tới bằng gì | Chuông: có, sau ≤ 1 phút (L1 09:34, X2 09:56, đơn làm lại #30 09:58). Khi mở thẻ: nhãn "N mới" ở tab Bình luận. |
| Mở chuông có đưa thẳng tới bình luận không | **Không.** Mở đúng thẻ nhưng ở tab Công việc; phải bấm tab Bình luận. |
| Ai không thấy bình luận của ai | Xưởng và Đội lắp **không đọc được bình luận ở deal** (không mở được deal). Sale không mở được thẻ SX nếu chưa được thêm. Kênh dùng được thật: thẻ SX #23 và LĐ #1 sau khi người giữ thẻ thêm Sale vào. |
| @nhắc | Trên deal: không @ được Thử Sản Xuất / Thử Lắp Đặt. Trên LĐ #1: lúc 09:47 có Thử Kế Toán + Thử Lắp Đặt, lúc 10:01 chỉ còn "Tất cả". Gõ dấu cách sau "@Thử" làm mất gợi ý (không lọc theo họ tên đủ). Một lần gõ "@Thử" ở SX #23 không ra gợi ý, gõ "@" thì ra. |
| Nút Trả lời | Tạo tin mới có trích dẫn, không lồng luồng. Xoá chữ khi ô trống làm mất khung "Trả lời…" mà không báo. |
| Đã xem | Tin có dòng "đã xem: <tên>". Tốt. |
| Tin "báo có bình luận" nhưng không thấy bình luận | Lượt 3: Đội lắp và Xưởng báo có bình luận mới ở LĐ #1 / SX #23, nhưng Sale không thấy tin nào mới; tin X2 09:59 của Sale cũng từng nằm lại trong ô nháp. Gửi lỗi không báo nên người gửi tưởng đã gửi. |
| Tốc độ | Gửi một bình luận mất 4–55 giây. Từ ~10:25, duyệt đề nghị dời ngày báo "Máy chủ đang bận" 2/2 lần. Mở thẻ bằng đường dẫn mất 10–16 giây. Có lúc hiện "Máy chủ đang bận, chưa tải xong". |

## Dữ liệu thử đã tạo / đổi trên dev

| Thứ | Ở đâu | Trạng thái |
|---|---|---|
| Phát sinh "Kính có phí" 6 tr "[THỬ-V8-SALE] S1 …" + **HD-00048** | deal #305 | khách đồng ý; ô Sale xong; ô thu tiền (Nguyễn Quản Trị) + ô Xưởng (gắn #23) mở |
| Ngày lắp hẹn khách | deal #305 | 14/12 → 19/12 (L1, lý do "Khách") → 18/12 (duyệt đề nghị X2 của xưởng) |
| Địa chỉ lắp | deal #305 | "[THỬ-V8-SALE] 15 Đường Đúng, Quận Thử (S4 sửa số nhà)", có lý do |
| Nhắc phụ trách SX #28 | trang Dự án #305 | đã gửi |
| Việc "Báo khách sự cố … ống nước" | deal #305, Công việc | đánh dấu xong |
| Phân công phát sinh S3 "Lỗi từ nhân viên", CRM, Thử Kế Toán, hạn 11/12 | deal #368 | mới tạo |
| Phát sinh "Giảm tiền" −1 tr đảo S1 + **HD-00049** (K2) | deal #305 | đã lưu; làm đóng mọi ô S1 (lỗi, xem K2) |
| Khoản thu 32.160.000 đ đợt "Còn lại" (K1) | HD-00031 | còn nợ đợt 2.000.000 đ |
| Duyệt đề nghị dời ngày lắp 19/12 → 18/12 (X2) | deal #305 / SX #23, #29 | LĐ #1 không đổi theo |
| Bình luận | #305 (2), #368 (1), LĐ #1 (5), SX #23 (2) | — |
