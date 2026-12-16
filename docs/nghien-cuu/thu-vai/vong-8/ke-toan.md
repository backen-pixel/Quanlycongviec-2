# Vòng 8 — Kế toán: K1–K4, tham gia S1, S3, L3

Ngày 08/12/2026, 09:43–10:25. Vai: kế toán, tài khoản "Thử Kế Toán" (vai Nhân viên), `ketoan.localhost:5174`, Chrome "Browser 1".
Chỉ bấm giao diện. Không sửa code, không SQL / API / JavaScript trong trang, không commit.
Phiên này thay phiên Kế toán cũ (lỗi spawn EPERM), nên vào muộn hơn các vai khác khoảng 15 phút.

## Tóm tắt

| Tình huống | Kết cục | Chặn việc |
|---|---|---|
| K1 chuyển thiếu 2 tr, nợ tới lúc lắp | **Phải nhờ Sale làm thay.** Kế toán mở được #305 nhưng không thấy tiền | C1 |
| K2 khách bớt sau phát sinh S1, đòi hoá đơn đúng số cuối | **Sale làm thay; vẫn không ra một hoá đơn đúng số cuối.** Ô thu tiền tự Xong khi chưa thu | C1, C2, C3 |
| K3 ghi thu nhầm deal | **Tự giải được.** Không còn dấu vết khoản đã xoá; Sale nhận tin qua bình luận nhưng không thấy hoá đơn | — |
| K4 quên xuất hoá đơn | **Không dựng được.** #368 không chốt được (bắt tải ảnh) | — (chặn bởi dữ liệu thử) |
| S1 (tham gia) | Nhận tin, không xử lý được tiền S1 | C1, C2 |
| S3 (tham gia) | Nhận việc đúng chỗ; không lập được hoá đơn bù | C1 |
| L3 (tham gia) | Trả lời được: giao diện không có chỗ ghi chi phí công ty chịu | — (TRÌNH ANH HÙNG phần ai chịu) |

**Chặn việc:**
- **C1 (như vòng 7, K-01):** vai Nhân viên không thấy tiền của deal người khác. Vòng 8 PM / Sale thêm kế toán làm **thành viên Tham gia**: kế toán **thấy thẻ**, đọc / viết bình luận, xem tab Phát sinh, nhận việc. Nhưng **không thấy tiền**: trang Hoá đơn / Công nợ chỉ hiện "chứng từ của thẻ bạn được xem giá trị tiền", thẻ không có khối "Báo giá · Hoá đơn", phát sinh không hiện số tiền. **Vai Kế toán (quyền xem tiền): TRÌNH ANH HÙNG.**
- **C2 (như vòng 7):** ô "Thu tiền phát sinh" giao Nguyễn Quản Trị (PM), không phải kế toán. "Thêm ô" trên phát sinh chỉ có "Lịch lắp", "Sale – báo khách" (Sale thấy thêm "Xưởng"; "Kế toán – thu tiền" ẩn vì đã có ô thu tiền). Không ai chuyển được ô cho kế toán.
- **C3 (mới):** K2, sau khi Sale ghi "Giảm tiền", ô "Thu tiền phát sinh" S1 **tự chuyển Xong** dù HD-00048 (+6 tr) **chưa thu**. Việc thu 5 tr còn lại không còn ai giữ. Mức: **chặn việc (tiền không ai thu)**.

**Câu hỏi của vòng (bình luận + @nhắc + chuông):** với kế toán, tin **tới đủ** bằng chuông (7 tin @nhắc, 1 tin việc mới, không tin nào lạc). Trao đổi qua bình luận **thay được việc gọi nhau**: Sale làm thay K1, K2 trong 20 phút. Nhưng bình luận **không gỡ được C1**: kế toán chỉ đọc lại lời Sale, không tự kiểm số.

## Đã kiểm lại so với vòng 7

| Điểm vòng 7 | Vòng 8 |
|---|---|
| Tìm `#305` báo "Không có thẻ nào khớp" | **Thấy**, nhờ là thành viên. Không thấy tiền (C1 còn) |
| Ô thu tiền phát sinh ở quản trị, "Thêm ô" không có Kế toán | **Còn** (C2) |
| Xoá khoản thu không để dấu vết trên hoá đơn / Lịch sử thẻ | **Còn**. Khoản 5 tr xoá 07/12 và 2 tr xoá hôm nay đều không hiện |
| Ô số tiền "Ghi khoản thu" điền sẵn cả số còn nợ | **Còn** (35 tr, 15 tr, 33 tr). Sale gặp ở HD-00031: chọn đợt không tự đổi số |
| Khối "Deal đã chốt chưa có hoá đơn" ghi "Deal đã chốt nào cũng đã có hoá đơn" với người quyền hẹp | **Còn** |
| Tin chuông mở thẳng tab | **Chưa**: mọi tin @nhắc mở thẻ ở tab "Công việc" (5/5 lần), phải tự bấm "Bình luận" |
| Hướng dẫn "?" trang hoá đơn có mục xoá khoản thu | Trang danh sách Hoá đơn: "Trang này chưa có hướng dẫn từng bước" |

## K1 — Khách chuyển thiếu 2 tr đợt 2, xin nợ tới lúc lắp (KH)

1. **Diễn biến:** mở #305 (thấy). Hoá đơn: tìm HD-00048 → "Chưa có hoá đơn nào khớp… Chỉ hiện chứng từ của thẻ bạn được xem giá trị tiền." Công nợ: chỉ 3 deal của mình. Thẻ #305 không có khối tiền; menu Thao tác không có mục tiền. 09:55 nhờ Sale trong luồng #305: ghi khoản thu đợt 2 thiếu 2 tr, cho nợ tới ngày lắp, báo đợt còn nợ và ai được nhắc khi quá hạn.
2. **Kết cục:** **phải nhờ vai khác.** Sale 10:16: mở HD-00031, ghi 32.160.000 đ đợt "Còn lại" (thiếu 2 tr). Đợt "Còn lại" hạn 28/12, đã sau ngày lắp 18/12 nên không dời. Còn nợ đợt 2 tr; công nợ cả deal 35 tr. "Ai được nhắc khi quá hạn": chưa kiểm được (chưa tới hạn). Kế toán không tự kiểm lại được.
3. **Chức năng:** thành viên thẻ (Tham gia), trang Hoá đơn, Công nợ, bình luận + @nhắc.
4. **Hướng dẫn "?":** trang Hoá đơn "chưa có hướng dẫn từng bước".
5. **Chỗ chưa giải:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Kế toán không thấy hoá đơn / công nợ / đợt của deal Sale | quyền (C1) | **chặn việc** |
| Ai được nhắc khi đợt quá hạn | chưa tới hạn; riêng #336 của kế toán quá hạn 20 tr từ 25/11, chuông kế toán chưa từng có tin nhắc nợ | gây phiền (chưa xác nhận) |
| Form ghi thu điền sẵn cả số còn nợ, chọn đợt không đổi số | giao diện | gây phiền |

6. **Đề xuất:** vai Kế toán xem tiền mọi deal trong công ty (**TRÌNH ANH HÙNG**, K-01). Chọn đợt thì ô tiền lấy số còn nợ của đợt [đề xuất].
7. **Đã bấm:** CRM tìm `#305`; trang Hoá đơn (ô tìm `HD-00048`); trang Công nợ; #305 → Thao tác; bình luận #305.
8. **Trao đổi:** 09:55 trả lời luồng PM ở #305, @Nguyễn Quản Trị @Thử Sale. Gửi bị "Máy chủ đang bận, chưa tải xong" hai lần, lần 3 lưu được (một bản). PM và Sale "Đã xem". Sale trả lời 10:16 (tin mới, @Tất cả), kế toán thấy qua **chuông**, bấm tin → tab Công việc. Kế toán trả lời 10:19.

## K2 — Sau phát sinh S1 khách bớt, đòi hoá đơn đúng số cuối (KH)

1. **Diễn biến:** tab Phát sinh #305: phát sinh "Kính có phí — [THỬ-V8-SALE] S1 … tủ trên 1,5 md", **không hiện số tiền**. Ô "Thu tiền phát sinh" → Nguyễn Quản Trị, Đang làm. "Thêm ô" → chỉ "Lịch lắp", "Sale – báo khách". 09:55 nhờ Sale ghi "Giảm tiền" 1 tr và báo số hoá đơn cuối.
2. **Kết cục:** **Sale làm thay; không đạt đúng yêu cầu khách.** Sale 10:10–10:12 ghi phát sinh "Giảm tiền" → **HD-00049 (−1 tr, "Đã thu đủ")**. Số cuối S1 = 5 tr nằm ở **hai chứng từ** (HD-00048 +6 tr chưa thu, HD-00049 −1 tr), không có một hoá đơn 5 tr. Sau khi giảm, **ô "Thu tiền phát sinh" S1 tự Xong** dù HD-00048 chưa thu (C3).
3. **Chức năng:** phiếu phát sinh (538/541), "Giảm tiền", "Thêm ô", bình luận.
4. **Hướng dẫn "?":** trang Hoá đơn không có hướng dẫn. Sale ghi: mục 5 hướng dẫn phát sinh viết "bấm + Thêm ô để thêm kế toán", nhưng ô Kế toán ẩn khi đã có ô thu tiền.
5. **Chỗ chưa giải:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Kế toán không thấy HD-00048 / 49, không thấy số tiền phát sinh | quyền (C1) | **chặn việc** |
| Ô thu tiền ở PM, không chuyển được cho kế toán | thiếu chức năng (C2) | **chặn việc** |
| Ô thu tiền tự Xong khi hoá đơn phát sinh chưa thu | lỗi (C3) | **chặn việc** |
| Khách đòi một hoá đơn đúng số cuối; hệ thống ra hai chứng từ (+6, −1) | thiếu chức năng | gây phiền |

6. **Đề xuất:** ô thu tiền chỉ Xong khi các hoá đơn phát sinh đã thu đủ (gồm cả hoá đơn giảm) [đề xuất]. Ô thu tiền giao người có vai kế toán (**TRÌNH ANH HÙNG** nếu đổi người chốt tiền). Gộp phát sinh và giảm tiền thành một hoá đơn khi chưa thu: **TRÌNH ANH HÙNG** (cách ghi sổ).
7. **Đã bấm:** #305 tab Phát sinh, "Thêm ô" (rồi Escape); trang Hoá đơn.
8. **Trao đổi:** như K1 (cùng luồng). Sale báo C3 trong bình luận 10:16; kế toán xác nhận ghi biên bản 10:19.

## K3 — Kế toán ghi thu nhầm vào deal khác (LỖI)

1. **Diễn biến:**
   - HD-00038 (#336) → "Ghi khoản thu": ô tiền điền sẵn 35 tr. Sửa 2.000.000, ghi chú "[THỬ-V8-KETOAN] K3 khách #369 chuyển khoản 2 tr" → "Ghi khoản thu". Ô ghi chú trống ngay, nhưng dòng khoản thu chỉ hiện sau ~10 giây, không có dấu đang lưu.
   - Thùng rác → hộp "Xoá khoản thu 2.000.000 đ — Lý do ghi vào nhật ký; người chốt tiền và Sale phụ trách được báo." Ghi lý do → xoá. HD-00038 về đã thu 15 tr / còn nợ 35 tr.
   - HD-00045 (#369) ghi 2 tr "K3 ghi lại đúng deal". Nút mờ ~15 giây. Đã thu 7 tr, còn 13 tr.
   - Thêm Thử Sale vào #369 (Thành viên → Thêm thành viên → tích → "Đưa người vào danh sách chờ" → "Thêm 1 thành viên"). Bình luận 10:09 @Thử Sale báo việc ghi nhầm.
2. **Kết cục:** **tự giải được trên giao diện.** Không còn dấu vết khoản đã xoá (như vòng 7).
3. **Chức năng:** "Ghi khoản thu", "Xoá khoản thu" có lý do (532), thành viên thẻ, bình luận.
4. **Hướng dẫn "?":** trang danh sách Hoá đơn "chưa có hướng dẫn từng bước" (vòng 7 có mục "Xoá khoản thu ghi nhầm", có lẽ ở trang khác).
5. **Chỗ chưa giải:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Hoá đơn và Lịch sử thẻ (#336 vẫn "Lịch sử (2)") không có dòng ghi / xoá thu | thiếu nơi ghi | gây phiền |
| Ô tiền điền sẵn cả số còn nợ; không hiện tên khách cạnh ô tiền | giao diện | gây phiền |
| Ghi / xoá không có dấu đang lưu, chờ 10–15 giây | máy chủ chậm + giao diện | gây phiền |
| "Người chốt tiền và Sale phụ trách được báo": thẻ của chính kế toán nên không ai khác nhận. Chuông kế toán không có tin | giao diện không có cách xem ai nhận | chưa xác nhận |

6. **Đề xuất:** như vòng 7: hoá đơn hiện dòng mờ "Đã xoá 2.000.000 đ, lý do, người xoá"; Lịch sử thẻ có dòng ghi / xoá thu [đề xuất].
7. **Đã bấm:** Hoá đơn → HD-00038, HD-00045; #336 tab Lịch sử; #369 tab Thành viên, Bình luận; chuông.
8. **Trao đổi:** 10:09 bình luận #369 @Thử Sale, đánh thức Sale. Ngay sau khi thêm Sale vào thẻ, gõ "@Th" **không có gợi ý** (danh sách @ chưa cập nhật, như PM phát hiện 3); gõ đủ "@Thử Sale" thì gửi ra vẫn thành nhãn. Sale mở lúc 10:24 ("đang làm việc khác"), trả lời 10:28: **nhận qua chuông 2 tin** ("Thử Kế Toán thêm bạn vào #369", "nhắc bạn trong #369"), bấm tin mở thẳng #369. Nhưng **Sale không thấy HD-00045** (thẻ #369 không có khối "Báo giá · Hoá đơn" với Sale) và **không có tin nào về khoản bị xoá ở HD-00038**, vì Sale không phụ trách #336. Kế toán thấy tin trả lời qua chuông (đánh thức lúc ~10:29). Kết quả: **người được báo chỉ biết qua bình luận, không ai ngoài kế toán kiểm được số**. Câu "người chốt tiền và Sale phụ trách được báo" trên hộp xoá không giúp gì khi người ghi nhầm cũng là người phụ trách.

## K4 — Kế toán quên xuất hoá đơn Deal B 10 ngày (LỖI)

1. **Diễn biến:** #368 còn "Deal mới". Trang Công nợ, khối "Deal đã chốt chưa có hoá đơn": "Deal đã chốt nào cũng đã có hoá đơn." 10:02 hỏi Sale chốt #368 được không.
2. **Kết cục:** **không dựng được.** Sale 10:08: bấm "Đã ký hợp đồng" → "Vẫn chuyển" thì hộp "Còn việc chặn chuyển giai đoạn" bắt xong "Hình ảnh thực tế" (phiếu khảo sát có ảnh; phiên thử không tải được tệp) và chưa thu cọc. **Cần người dùng tải một ảnh.**
3. **Chức năng:** trang Công nợ, khối 533.
4. **Hướng dẫn "?":** không mở lại (vòng 7 đã ghi bước 4 "Chỉ hiện deal bạn được xem giá trị tiền").
5. **Chỗ chưa giải:** khối luôn trống với kế toán vì C1, và câu trống làm người đọc tưởng cả công ty không quên hoá đơn (gây phiền, như vòng 7). Phần nhắc deal chốt lâu chưa có hoá đơn: chưa xác nhận.
6. **Đề xuất:** câu trống ghi rõ "trong các deal bạn được xem tiền" [đề xuất].
7. **Đã bấm:** CRM tìm `#368`; trang Công nợ.
8. **Trao đổi:** hỏi trong luồng S3 ở #368 (10:02, 10:03). Sale trả lời 10:08.

## S1 (tham gia) — Khách thêm tủ trên, phát sinh có phí

- **Tin tới:** chuông, 09:33 (PM mở đầu, @Thử Kế Toán), 09:34 (Sale, HD-00048), 09:37 (PM). Kế toán vào lúc 09:43 nên đọc dồn cả ba. Bấm tin → tab Công việc.
- Kế toán nhận đúng việc của mình (kiểm HD-00048, ghi thu) nhưng không làm được (C1, C2). Chi tiết ở K1, K2.
- 09:45 trả lời "đã nhận" trong luồng PM. Gợi ý @ trên #305 chỉ ra Thử Sale (không có Thử Sản Xuất, Thử Lắp Đặt).

## S3 (tham gia) — Sale báo giá thiếu gương cánh giữa (#368)

1. **Diễn biến:** chuông 09:51 "Bạn có việc mới: [THỬ-V8-SALE] S3 Báo giá thiếu hạng mục gương cánh giữa (hạn 11/12)", 09:52 Sale @ trên #368. Bấm tin → #368 tab Công việc, việc có nhãn "Phát sinh", "Giao cho bạn", hạn 11/12. Giao việc → "Của tôi 10": việc ở cột "Tuần này". Kế toán không thấy BG-00029 / DH-00029, thẻ không có khối "Báo giá · Hoá đơn".
2. **Kết cục:** **nhận việc đúng chỗ; không lập được hoá đơn bù** (C1). Sale 10:08: lỗi của Sale nên không ghi "Có phí" bắt khách trả; **công ty chịu hay thu khách là quyết định tiền → TRÌNH ANH HÙNG**.
3. **Chức năng:** phân công phát sinh "Lỗi từ nhân viên" (539), Giao việc → Của tôi, chuông.
4. **Hướng dẫn "?":** trang Hoá đơn không có hướng dẫn.
5. **Chỗ chưa giải:** kế toán không lập được hoá đơn bù (C1, **chặn việc**); nếu công ty chịu thì không có chỗ ghi chi phí (như L3, thiếu chức năng).
7. **Đã bấm:** chuông; #368 tab Công việc, Bình luận; Giao việc → Của tôi; nút "?" trang Hoá đơn.
8. **Trao đổi:** 10:02 trả lời luồng Sale. Ô trả lời **không tự điền @Thử Sale** lần này, nên tin đi không @ ai. 10:03 gửi thêm dòng @Thử Sale; Sale "Đã xem" 10:03. Sale trả lời 10:08 bằng **tin mới @Tất cả** (không trong luồng) và ghi "danh sách @ lúc này chỉ ra 'Tất cả'": Sale **không @ được tên kế toán** trên #368 dù kế toán là thành viên từ 07/12.

## L3 (tham gia) — Đội khoan hỏng ống nước

1. **Diễn biến:** chuông 09:40 (Đội lắp, @Thử Kế Toán: "chi phí thợ nước ghi ở đâu, ai chịu"), 09:47 (Sale). Bấm tin → LĐ #1 tab Công việc. Kế toán thử:
   - "Ghi phát sinh" ở LĐ #1: loại chỉ có "Sự cố"; tính phí "Không phí / Có phí (thu khách) / Giảm tiền (khách bớt)"; hai ô có tiền **mờ** với kế toán ("cần quyền Xem giá trị tiền và Chốt / thắng"). Không có lựa chọn "chi phí công ty chịu". Huỷ, không lưu.
   - Hướng dẫn "?" LĐ, tìm "chi phí": chỉ có "Nhập phí vận chuyển – lắp đặt" (Thông tin → Sửa). Bấm "Sửa": không có ô phí (thiếu quyền tiền). Tải lại, không lưu.
2. **Kết cục:** trả lời được câu hỏi: **giao diện không có chỗ ghi chi phí sự cố công ty chịu**; tạm thời đội giữ hoá đơn thợ nước, ghi số tiền vào ghi chú sự cố. PM 09:56: ai chịu là quyết định tiền → **TRÌNH ANH HÙNG**.
3. **Chức năng:** phát sinh / sự cố LĐ, hướng dẫn "?" có ô tìm.
5. **Chỗ chưa giải:** không có nơi ghi chi phí nội bộ (thợ nước) gắn với sự cố; phân hệ "Tài chính & Kế toán" còn "Sắp có". Mức: gây phiền (tiền nằm ngoài hệ thống).
6. **Đề xuất:** loại tính phí "Chi phí công ty chịu" trên phát sinh / sự cố, ghi số và người chịu, chỉ người có quyền tiền thấy: **TRÌNH ANH HÙNG** (tiền).
7. **Đã bấm:** LĐ #1 tab Phát sinh, "Ghi phát sinh" (Huỷ), "?" (tìm "chi phí"), Thông tin "Sửa" (tải lại), Bình luận.
8. **Trao đổi:** 09:51 trả lời luồng L3 (@Thử Sale @Thử Lắp Đặt). "Đã xem: Thử Lắp Đặt" ngay. Đánh thức Đội lắp. PM trả lời 09:56, tới kế toán qua chuông.

## Phát hiện khác

| Phát hiện | Mức |
|---|---|
| **Kế toán (vai Tham gia) thấy hộp đổi vai (Chịu trách nhiệm / Tham gia / Giám sát / Xem) và thùng rác cho mọi thành viên #305**, kể cả tự đổi vai mình. Không thử đổi. Cần kiểm người Tham gia có được nâng vai / xoá người khác không | **nghi lỗ quyền**, PM kiểm |
| **~10:29 chuông kế toán có ô "Đề nghị đổi hạn chờ bạn duyệt (1)"**: "Dời ngày lắp · #305 · 19/12 → 18/12 · Thử Lắp Đặt: X2 khách xin lắp sớm…", kèm nút "Xem & duyệt" / "Từ chối". Kế toán (Tham gia #305) được hỏi duyệt ngày lắp, không phải việc của kế toán. **Không bấm.** Cần kiểm ai được duyệt đề nghị đổi hạn | **nghi sai người duyệt**, PM kiểm |
| Kế toán (Tham gia) mở được form "Sửa" thông tin LĐ #1 (phụ trách, hạn, mô tả) | cần xác nhận có đúng ý không |
| Ô trả lời bình luận lúc tự điền tên tác giả, lúc không (3/6 lần không, cả khi trả lời tin của Sale), nên dễ gửi tin không @ ai | gây phiền |
| Chuông kế toán nhận nhiều tin không phải việc của mình (đổi địa chỉ lắp, ngày lấy hàng, đơn làm lại SX #30, X2), vì đội lắp thêm mọi người vào LĐ #1 để @ được | gây phiền (tin quan trọng dễ chìm) |
| Máy chủ chậm khi 5 vai cùng bấm: mở thẻ trắng 10–70 giây, "Máy chủ đang bận, chưa tải xong", trang "Đang mở QLCV2…" kẹt hơn 1 phút hai lần (~10:13–10:16), gửi bình luận lỗi 2 lần | gây phiền (môi trường dev) |
| Bấm vào thẻ ngay khi trang chưa tải xong làm thẻ đóng mất (2 lần) | nhỏ |
| Danh sách nhân viên trong "Thêm thành viên" có tên người (Hoàng Dương, Hoàng Thị Phượng Vân…), không phải tài khoản thử. Không chọn | ghi chú dữ liệu dev |

## Dữ liệu thử đã tạo (dev, giao diện, 08/12)

- HD-00038 (#336): khoản 2 tr "[THỬ-V8-KETOAN] K3 khách #369 chuyển khoản 2 tr", **đã xoá có lý do**.
- HD-00045 (#369): khoản 2 tr "[THỬ-V8-KETOAN] K3 ghi lại đúng deal (đã xoá ở HD-00038)". HD-00045 còn nợ 13 tr.
- #369: thêm thành viên Thử Sale (Tham gia).
- Bình luận `[THỬ-V8-KETOAN]`: #305 (09:45, 09:55, 10:19), LĐ #1 (09:51), #368 (10:02, 10:03), #369 (10:09).
- Sale làm thay trên #305 (ghi trong biên bản Sale): phát sinh "Giảm tiền" → HD-00049; khoản thu 32.160.000 đ ở HD-00031.

## Nhật ký giờ

- ~10:25 PM, Đội lắp, Sale lần lượt đánh thức kế toán ("có bình luận mới ở #305 / LĐ #1 / #368"). Kế toán mở chuông: **không có tin nào sau 10:16**. Mở thẳng từng thẻ: #305 bình luận cuối là của kế toán 10:19; #368 cuối là Sale 10:08 (đã đọc); LĐ #1 có 5 tin mới (X2, lần lắp 2, 09:59–10:18) đều @Sale / @Nguyễn Quản Trị, không nhắc kế toán (tin @Tất cả 10:02 đã tới chuông trước đó). Kết luận: lời đánh thức trỏ tới tin kế toán đã đọc, không phải tin bị lạc. #369 (K3) vẫn chưa có "Đã xem" của Sale.
- 09:43 vào trang (đã đăng nhập sẵn, 11 phân hệ, chuông 15). 09:45 trả lời S1. 09:46–09:50 kiểm Hoá đơn, Công nợ, #368. 09:51 trả lời L3. 09:55–09:58 gửi K1/K2 (2 lần lỗi máy chủ). 10:00 thấy S3 trong chuông. 10:02–10:03 trả lời S3 / hỏi K4. 10:04–10:09 K3. 10:08 Sale trả lời S3, K4. 10:13–10:16 máy chủ kẹt. 10:16 Sale trả lời K1, K2. 10:19 kế toán trả lời. 10:25 #369 chưa có "Đã xem".
