# Vòng 8 — Biên bản vai Quản đốc xưởng

Tài khoản **Thử Sản Xuất**, công ty Nhôm Kính Phúc Đạt, dev, 08/12/2026, 09:44–10:28, `http://xuong.localhost:5174` (Chrome "Browser 1").
Chỉ bấm, gõ, chọn trên giao diện. Không API, không SQL, không JavaScript trong trang, không sửa code. Phiên thay cho phiên Xưởng hỏng lúc khởi động
(vào muộn: PM, Sale, Đội lắp đã chạy trước).

| Tình huống | Trạng thái | Chặn việc |
|---|---|---|
| X1 (KH: đổi màu cánh) | **Gộp vào S1** theo Sale (Sale không ghi phát sinh X1 riêng vòng này). Phần xưởng đã kiểm qua ô S1: ô mang lời ghi của Sale, đổi trạng thái được | 0 |
| X2 (KH: giục lấy hàng sớm 3 ngày) | **Xong** trên SX #23 (#27 đã kết thúc): từ chối 3 ngày, "Xin dời ngày lắp" sớm 1 ngày → Sale duyệt 18/12 | 0 |
| X3 (LỖI: cắt sai 2 tấm) | **Xong** trên SX #23: ghi "Sự cố xưởng" + gia hạn 1 ngày, đơn làm lại **SX #31**; không nối được đơn với sự cố | 0 |
| X4 (LỖI: quên tiếp nhận 2 ngày) | **Dựng một phần** (không có thẻ chờ đủ 24/48 giờ trong vòng). Nhắc vẫn như vòng 7 | 0 |
| S1 (tham gia: thêm tủ trên) | Xong: nhận ô, báo ngày; sau K2 máy đóng ô như "bớt hẳn", hỏi Sale rồi mở lại | 0 (1 gây phiền nặng) |
| S2 (tham gia: khách đòi ngày chắc) | Xong: tiếp nhận #28, xác nhận lắp lần 2 22/12 | **1** (kênh deal, cùng gốc với Sale) |
| L2 (tham gia: cánh trầy) | Xong: tạo đơn làm lại **SX #30** có hạng mục 0,6 md, lắp lần 2 22/12 | **1** (xưởng ↔ đội lắp, cùng gốc với Đội lắp) |

**Chặn việc: 2** (cả hai đã có ở biên bản Sale / Đội lắp; đây là phía xưởng của cùng gốc):
1. **Xưởng không mở được deal #305** dù là thành viên: chữ "Đơn bán #305" không bấm được, menu "Dự án" đưa về Sản xuất, "Hành trình deal" bấm CRM #305 không mở. Bình luận ở deal không tới xưởng; Sale không @ được xưởng ở deal. Đường vòng: xưởng thêm Sale vào thẻ SX #23 rồi trao đổi ở đó.
2. **Xưởng không trao đổi được với đội lắp qua bình luận**: trên SX #30 đã thêm Thử Lắp Đặt làm thành viên nhưng danh sách @ không có tên đội lắp; đội lắp lại không mở được thẻ SX (biên bản đội lắp). Xưởng báo đội lắp chỉ bằng @Tất cả trên thẻ mà đội không đọc được.

## Kiểm lại chỗ đã sửa (542–544)

| Kiểm gì | Kết quả |
|---|---|
| Ô phát sinh mang nội dung + lời ghi của Sale | **Đạt một phần.** Ô S1 trên SX #23 có dòng "[THỬ-V8-SALE] S1: khách xin thêm tủ trên 1,5 md…". Tên ô vẫn chỉ là loại "Làm phần phát sinh: Kính có phí" (loại "Kính" cho việc thêm tủ). |
| Mở tab Phát sinh = đã xem | **Chưa xác nhận được** từ phía xưởng (dòng ô của xưởng chỉ có Chờ / Đang làm / Xong, không có "Đã xem"). Cần Sale / PM xem trên trang Dự án. |
| Tin chuông mở thẳng tab Phát sinh | **Đạt** với tin "Phát sinh cần bạn xử lý…" (mở #23 tab Phát sinh). **Không** với tin nhắc tên ("… nhắc bạn trong [SX #23]": mở tab Công việc, tab ghi "Bình luận (n) · 1 mới"), tin "Không cần làm nữa…" và tin "phát sinh giảm…" (mở tab Công việc). |
| Đơn làm lại có hạng mục | **Đạt** ở hộp "Tạo đơn làm lại" từ sự cố (#30: "Tủ bếp dưới 0,6 md"), nhưng mục hạng mục hiện chậm ~6 giây, không có dấu đang tải. Hộp "Đơn phát sinh" (Thao tác) có hạng mục gốc nhưng **không có ô số lượng** (chép cả 2,4 md vào #31). |
| Ghi "đi theo thẻ Lắp đặt của đơn gốc" | **Đạt** ở #28, #30 ("Lắp đặt: đi theo #1 … đội lắp thấy đơn này ở mục 'Đơn làm lại đang chờ'"). #27 đã kết thúc thì quay về "Chưa có đơn vị lắp đặt". #31 (đơn gốc #23 không có LĐ) ghi thật "Chưa có đơn vị lắp đặt (đơn gốc #23 cũng chưa có)". |
| Nhắc chờ tiếp nhận tới quản đốc | **Không thấy.** Chuông xưởng (~30 tin gần nhất) không có tin "chờ tiếp nhận" cho thẻ Sale phụ trách (#16, #14, #13, #6 chờ 4 ngày). Khối "Xưởng cần xử lý" vẫn không ghi đã chờ bao lâu; ô "Chờ tiếp nhận" ở Tổng quan bấm không ra danh sách. |
| Thêm, từ vòng 7 | Tìm "#27" ra thẻ (X2-5 đạt). Kế hoạch hiện đủ 2 tuần (X2-4 đỡ, "Sức làm" vẫn trống). Sự cố xưởng có gia hạn tự mở ô cho Sale (X3-3 đạt một phần). Hướng dẫn "?" có mục "Xin dời ngày lắp" và "Báo đội lắp khi xưởng làm hỏng hàng". Lưu sự cố có "Ảnh hưởng hạn" vẫn hỏng lần đầu (X3-1 còn). Mô tả đơn làm lại từ sự cố vẫn chép ghi chú cũ (X3-13 còn). Thẻ đã kết thúc còn việc mở có băng nhắc "Đóng việc còn mở" (X3-7 đỡ). |

---

## X2 — Khách giục lấy hàng sớm 3 ngày (SX #23)

1. **Diễn biến.** #27 (thẻ giao) đã "Kết thúc 07/12" từ vòng 7, menu Thao tác không có Gia hạn / Đề nghị → chuyển sang #23 (đang Gia công, lắp 19/12).
   Kế hoạch sản xuất: #23 xếp 17/12 (ngày 4 đơn); 14/12: 1, 15/12: 3, 16/12: 2. Kéo #23 sang 16/12 không ăn (có thể do công cụ).
   #23 → "Xin dời ngày lắp" → ngày 18/12 (ô "Bên gây trễ" tự ẩn khi chọn ngày sớm hơn) → lý do "[THỬ-V8-XUONG] X2: … không kịp 3 ngày … xin sớm 1 ngày" → Gửi đề nghị (~9 giây). Bình luận @Thử Sale ở #23 (09:56).
2. **Kết cục.** Sale duyệt 09:58. Xưởng nhận 3 tin: đề nghị đã duyệt, ngày lắp #23 và #29 đổi 19/12 → 18/12. #23 tính lại xưởng xong 16/12. **Tự giải trong hệ thống**, đúng đường "xưởng xin, Sale duyệt" (vòng 7 xưởng phải đổi thẳng).
3. **Chức năng.** Kế hoạch sản xuất, Xin dời ngày lắp / duyệt ở chuông Sale, tính lại lịch công đoạn, bình luận + @.
4. **Hướng dẫn "?".** Có mục "Xưởng / đội lắp xin Sale dời ngày lắp" (vòng 7 thiếu). Mục Gia hạn vẫn ghi "Thao tác → Gia hạn" nhưng menu Thao tác của #23 không có Gia hạn.
5. **Chỗ chưa giải được.**

   | # | Chỗ | Vì sao | Mức |
   |---|---|---|---|
   | X2-1 | Sau khi duyệt, **LĐ #1 vẫn lắp 19/12 / lấy 19/12** (đội lắp ghi); hộp duyệt chỉ đổi SX #23, #29 | LĐ #1 thuộc #26, không nằm trong "Sẽ thay đổi" | gây phiền |
   | X2-2 | Hộp "Xin dời ngày lắp" co lại khi ẩn "Bên gây trễ", chữ đang gõ rơi ra ô tìm trên cùng | Bố cục nhảy | nhỏ |
   | X2-3 | Thẻ đã kết thúc (#27) không có cách xin / đổi ngày; hạn chót 20/12 vẫn sau ngày lắp 19/12 | Thẻ kết thúc bị khoá | nhỏ |
   | X2-4 | "Sức làm" trống, không biết ngày nào quá tải | như vòng 7 | gây phiền |
6. **Đề xuất.** [đề xuất] Duyệt dời ngày lắp của deal thì liệt kê cả thẻ Lắp đặt của chuỗi đang chờ lắp. [đề xuất] Giữ vị trí con trỏ khi hộp co lại. [đề xuất] Sửa mục Gia hạn ở "?" cho khớp menu.
7. **Đã bấm.** Sản xuất → ô tìm (#27); #27 → Thao tác; Kế hoạch sản xuất; #23 → Xin dời ngày lắp → Gửi đề nghị; tab Bình luận; chuông.
8. **Trao đổi.** Viết: #23 09:56 @Thử Sale (X2). Nhận: chuông 09:58 (3 tin máy, ~2 phút sau khi gửi); tin @ của Sale 09:56 / 10:21 (mở tab Công việc, không thẳng Bình luận). Đánh thức Sale. Sale ghi lời trả lời X2 lúc 09:59 của Sale "không gửi được, nằm lại trong ô nháp" → xưởng không nhận câu đó (tin không tới).

## X3 — Xưởng cắt sai 2 tấm (SX #23 → đơn làm lại SX #31)

1. **Diễn biến.** #26 đã kết thúc → làm trên #23. Tab Phát sinh → Ghi phát sinh "Sự cố xưởng", "[THỬ-V8-XUONG] X3: xưởng cắt sai 2 tấm MDF tủ dưới…", Ảnh hưởng hạn 1 ngày. Lần 1 "Máy chủ đang bận", lần 2 lưu được.
   Hộp "Gia hạn theo phát sinh (+1 ngày)" tích sẵn #23, #29, #28, #30 → bỏ #28, #30 → Nội bộ → Gia hạn 2 thẻ (#23 hạn 16/12 → 17/12).
   Thao tác → Đơn phát sinh: "Nối với phát sinh" không có sự cố X3. Hai lần tạo với "+ Dòng hạng mục" (2 tấm) đều "Máy chủ đang bận", không tạo. Lần 3 (tab mới) tích hạng mục gốc + ghi chú "chỉ 2 tấm" → **SX #31** (10:13), Tiếp nhận. Bình luận @Thử Sale ở #23 (10:16).
2. **Kết cục.** Tự giải: sự cố ghi được, hạn gia hạn đúng thẻ, đơn làm lại có, ngày lắp không đổi (18/12). Máy **tự mở ô "Gia hạn theo phát sinh" cho Sale** (Sale đã đánh Xong). Hở: đơn #31 không nối với sự cố; hạng mục #31 ghi 2,4 md thay vì 2 tấm.
3. **Chức năng.** Ghi phát sinh / Sự cố xưởng có gia hạn, Gia hạn theo phát sinh (chọn thẻ, bên gây trễ), ô tự mở cho Sale, Đơn phát sinh, Tiếp nhận.
4. **Hướng dẫn "?".** Có mục "Báo đội lắp khi xưởng làm hỏng hàng" (mới). Bước "Nối đơn làm lại với phát sinh vừa ghi" **không làm được**. Không nói hộp gia hạn tích sẵn cả đơn làm lại khác.
5. **Chỗ chưa giải được.**

   | # | Chỗ | Vì sao | Mức |
   |---|---|---|---|
   | X3-1 | "Nối với phát sinh" không có "Sự cố xưởng" vừa ghi; các dòng vẫn "loại · ngày · thẻ", hai dòng "Kính có phí · 07/12" giống hệt | Lọc danh sách / thiếu nội dung | gây phiền |
   | X3-2 | Tạo đơn có "+ Dòng hạng mục" hai lần đều "Máy chủ đang bận"; bỏ dòng mới thì tạo được | Nghi lỗi lưu dòng hạng mục mới (hoặc máy chủ quá tải lúc đó) | gây phiền (cần thử lại khi máy chủ rảnh) |
   | X3-3 | Lưu sự cố có "Ảnh hưởng hạn" hỏng lần đầu (~15 giây, "Máy chủ đang bận") | như vòng 7 X3-1 | gây phiền |
   | X3-4 | Hộp gia hạn tích sẵn cả #28, #30 (đơn làm lại khác) | Lấy mọi thẻ SX của deal | gây phiền (bấm nhanh là gia hạn sai thẻ) |
   | X3-5 | Hộp Đơn phát sinh: hạng mục gốc không có ô số lượng; hộp hiện đủ sau ~14 giây | Thiếu ô / tải chậm | nhỏ |
6. **Đề xuất.** [đề xuất] "Nối với phát sinh" liệt kê mọi phát sinh của thẻ đang mở (cả Sự cố xưởng), hiện ghi chú. [đề xuất] Hộp gia hạn chỉ tích sẵn thẻ đang mở và đơn con của nó. [đề xuất] Hộp Đơn phát sinh có ô số lượng cho hạng mục gốc như hộp Tạo đơn làm lại.
7. **Đã bấm.** #23 → Phát sinh → Ghi phát sinh (2 lần) → Gia hạn 2 thẻ; Thao tác → Đơn phát sinh (3 lần, 2 tab); ô tìm; #31 → Tiếp nhận; Bình luận.
8. **Trao đổi.** Viết: #23 10:16 @Thử Sale (lần gửi đầu "Máy chủ đang bận", lần 2 qua). Nhận: Sale xác nhận 10:21 ("X3 … Sale đã nhận"). Đội lắp: không báo (ngày lắp không đổi; và không có kênh tới đội).

## X4 — Quên tiếp nhận thẻ 2 ngày

1. **Diễn biến.** Không có thẻ mới chờ đủ 24 / 48 giờ trong vòng (#29 chờ từ 07/12 ~10:50, chưa đủ 24 giờ lúc thử). Xem: Tổng quan, khối "Xưởng cần xử lý (15)" trong chuông, phần Thông báo.
2. **Kết cục.** Như vòng 7: Tổng quan "CHỜ TIẾP NHẬN 10" chỉ có số, bấm không ra danh sách; "Xưởng cần xử lý" liệt kê "Chưa tiếp nhận lệnh · <phụ trách>" không ghi tuổi; không thấy tin "chờ tiếp nhận" nào cho quản đốc về thẻ Sale phụ trách (#16, #14, #13, #6 chờ 4 ngày, "Quá 3 ngày" ở Thẻ quá hạn).
3. **Chức năng.** Tổng quan xưởng, khối Xưởng cần xử lý, chuông.
4. **Hướng dẫn "?".** Mục "Xưởng tiếp nhận lệnh sản xuất mới" và "Xem tổng quan xưởng" đúng; không nói hệ thống nhắc ai, lúc nào.
5. **Chỗ chưa giải được.**

   | # | Chỗ | Vì sao | Mức |
   |---|---|---|---|
   | X4-1 | Không thấy nhắc "chờ tiếp nhận" tới quản đốc cho thẻ Sale phụ trách | Chưa sửa, hoặc chỉ chạy theo giờ cố định (không dựng được) | gây phiền |
   | X4-2 | Chuông chỉ hiện ~30 tin gần nhất, không có "xem thêm"; khối "Xưởng cần xử lý" chiếm trên, tin nhắc tên nằm dưới cùng | Bố cục chuông | gây phiền |
6. **Đề xuất.** Như vòng 7 X4 (nhắc quản đốc, ghi tuổi thẻ, bấm ô ra danh sách); thêm "Xem thêm" trong chuông.
7. **Đã bấm.** Sản xuất → Tổng quan → ô Chờ tiếp nhận; chuông.
8. **Trao đổi.** Không cần vai khác.

## X1 — Khách đổi màu cánh (gộp vào S1)

Sale ghi "X1 / X3 gộp vào S1 / S2", không ghi phát sinh X1 riêng. Phần xưởng của X1 (nhận ô phát sinh có nội dung, đổi trạng thái, nối đơn) đã kiểm qua ô S1 và X3: ô có lời ghi ✅, đổi Chờ → Đang làm ✅, nối đơn với phát sinh ✗ (X3-1). Đơn phát sinh X1 vòng 7 (#29) tự dời ngày lắp theo deal 19/12 → 18/12 ✅.

## S1 (tham gia) — Thêm tủ trên, rồi K2 "khách bớt"

1. **Diễn biến.** Chuông 09:38 PM nhắc trên #23 (tin mở tab Công việc). Ô S1 có lời ghi Sale. 09:45 trả lời PM, ô → Đang làm. 09:50 thêm Sale vào #23, báo Sale (làm chung đợt, xong 17/12; sau X2 là 16/12, lắp 18/12).
   10:11 chuông: 4 tin giống hệt "Deal #305 có phát sinh giảm 'Kính có phí' (khách bớt / đ…)" (mỗi tin mở một thẻ SX khác, vd. #28) + "Không cần làm nữa — Làm phần phát sinh: Kính có phí · Phát sinh đã bị đảo (khách bớt)". Ô S1 lúc đầu không còn nhãn, sau hiện **"Xong"** gạch ngang; việc biến khỏi tab Công việc. 10:18 hỏi Sale. 10:21 Sale: khách **chỉ bớt bản lề 1 triệu, vẫn làm đủ tủ trên**. Xưởng bấm nhãn "Xong" → Chờ → Đang làm (mở lại được), 10:26 báo Sale.
2. **Kết cục.** Xong nhờ bình luận. Nếu xưởng không hỏi, xưởng đã dừng phần tủ trên khách đã trả tiền.
5. **Chỗ chưa giải được.**

   | # | Chỗ | Vì sao | Mức |
   |---|---|---|---|
   | S1-1 | Sale "Giảm tiền" 1 tr có chọn "đảo phát sinh S1" → máy đóng mọi ô của S1 và báo xưởng "không cần làm nữa" như bớt hẳn | Đảo phát sinh = huỷ toàn bộ, không phân biệt bớt một phần | **gây phiền nặng** (gần chặn: xưởng dừng nhầm việc đã bán) |
   | S1-2 | Ô bị đóng do đảo hiện "Xong" gạch ngang như đã làm | Trạng thái "Không cần làm" hiển thị như Xong | gây phiền |
   | S1-3 | 4 tin "phát sinh giảm" chữ giống hệt cùng lúc | Mỗi thẻ SX một tin, không ghi số thẻ ở đầu | nhỏ |
6. **Đề xuất.** [đề xuất] Giảm tiền một phần không đảo cả phát sinh; nếu đảo thì tin cho xưởng ghi rõ "bớt toàn bộ" kèm lời ghi của Sale. [đề xuất] Ô đóng vì đảo hiện "Không cần làm" khác màu với "Xong".
8. **Trao đổi.** Nhận PM 09:38 (chuông, thấy ~09:44 khi phiên vào). Viết 09:45 (trả lời PM trong luồng), 09:50, 10:04, 10:18, 10:26 (@Thử Sale / @Tất cả ở #23). Sale trả lời 09:56, 10:21. "Đã xem: Thử Sale" hiện dưới tin xưởng.

## S2 (tham gia) — Khách đòi ngày lắp chắc chắn

1. **Diễn biến.** Chuông 09:39 "Thử Sale nhắc bạn (dự án CRM #305): [SX #28] …" — tin của nút "Nhắc" trên trang Dự án, mở **#28 tab Công việc**; Bình luận #28 trống (tin nhắc không thành bình luận). Sale dặn trả lời ở Bình luận deal #305 → **xưởng không mở được deal** (chặn việc 1). 09:47 Tiếp nhận #28 (nhãn trước đó ghi "Chưa tiếp nhận #26" — số đơn gốc, dễ nhầm). Trả lời ở #23 09:50.
2. **Kết cục.** Sale xác nhận 09:56: #28 thay cánh số 1, khách lắp lần 2 ngày 22/12. #28 vẫn "Chưa có hạng mục" (tạo từ vòng 7).
8. **Trao đổi.** Bình luận @Tất cả của Sale ở deal #305 (09:41) **không tới xưởng** (không mở được deal). Kênh dùng được: SX #23 sau khi xưởng thêm Sale.

## L2 (tham gia) — Cánh tủ dưới số 2 trầy

1. **Diễn biến.** Chuông 09:42 "Sự cố cần xưởng xử lý ở [LĐ #1] … [THỬ-V8-LAP] L2 …" (tin máy, do đội tích "Cần xưởng"). Đội lắp không @ được xưởng. SX #26 → "Đội lắp báo thiếu / sai hàng (2)" → Tạo đơn làm lại → hạng mục 0,6 md, lắp lần 2 22/12 → **SX #30** (09:58), Tiếp nhận. Thêm Thử Lắp Đặt + Thử Sale vào #30; bình luận @Tất cả @Thử Sale (10:00). Báo Sale thêm ở #23 (10:04).
2. **Kết cục.** Đội lắp có chuông "Đã tạo đơn làm lại [SX #30]…" và thấy #30 ở "Đơn làm lại đang chờ (3)" trên LĐ #1; Sale có chuông 09:58. Nhưng **bình luận của xưởng ở #30 đội không đọc được** (đội không có phần Sản xuất), và không có ô "Xếp lịch lắp" lần 2 cho đội (biên bản đội lắp).
5. **Chỗ chưa giải được.**

   | # | Chỗ | Vì sao | Mức |
   |---|---|---|---|
   | L2-1 | Danh sách @ của thẻ SX không có Thử Lắp Đặt dù đã là thành viên; đội lắp không mở được thẻ SX | Lọc @ / quyền xem theo phần | **chặn việc** (trao đổi xưởng ↔ đội, cùng gốc với đội lắp) |
   | L2-2 | Tạo đơn từ sự cố: trang không tự mở thẻ mới, "Đơn con" của #26 chưa cập nhật | Làm mới chậm | nhỏ |
   | L2-3 | Mô tả #30 chép ghi chú V6 "Cắt sai 2 tấm…" của thẻ gốc | như vòng 7 X3-13 | nhỏ |
6. **Đề xuất.** [đề xuất] Danh sách @ của thẻ trong cùng chuỗi deal gồm phụ trách các thẻ cùng chuỗi; người được @ mà không mở được thẻ thì tin chuông kèm nguyên văn bình luận.
8. **Trao đổi.** Đội lắp → xưởng: không bình luận nào tới (chỉ tin máy). Xưởng → đội: @Tất cả ở #30 (đội không đọc được). Đánh thức Đội lắp 10:00.

## @nhắc và Trả lời (thấy ở phía xưởng)

- Danh sách @ có "Nguyễn Quản Trị" dù không là thành viên (có lẽ vì đã bình luận), nhưng không có Thử Lắp Đặt dù là thành viên.
- Khi đang Trả lời, hộp trích tin che danh sách @ (chỉ thấy "Tất cả", phải bấm mũi tên xuống). Gõ "@Thử" có lúc ra gợi ý, có lúc không; gõ "@" rồi chọn thì chắc hơn. Hộp Trả lời không tự điền @ người được trả lời.
- Thêm thành viên rồi gõ @ ngay: có tên mới, không phải tải lại (khác PM ghi ở deal).

## Ghi chung về máy chủ dev

- Nhiều lần "Máy chủ đang bận, chưa tải xong" (lưu phát sinh, tạo đơn, gửi bình luận); "Đang mở QLCV2…" có lần > 35 giây. Bấm lại sau 20–40 giây thường qua, chưa thấy lưu trùng.
- Bình luận gửi lỗi nằm lại trong ô (không mất chữ) — tốt; nhưng không có câu báo đủ rõ, nên Sale có một tin "nằm lại trong ô nháp" mà không biết.

## Dữ liệu thử đã tạo / đổi trên dev

| Dữ liệu | Ở đâu |
|---|---|
| Tiếp nhận SX #28 (09:47), #30 (09:58), #31 (10:1x) | Sản xuất |
| Thành viên: Thử Sale vào SX #23; Thử Lắp Đặt + Thử Sale vào SX #30 | tab Thành viên |
| Ô S1 vòng 8 trên #23: Chờ → Đang làm; sau khi máy đóng: Xong → Chờ → Đang làm | SX #23, tab Phát sinh |
| Đề nghị dời ngày lắp 19/12 → 18/12 (Sale duyệt) | SX #23 / deal #305 |
| **SX #30** "Làm lại — [THỬ-V8-LAP] L2 …", Tủ bếp dưới 0,6 md, lắp lần 2 22/12 | từ sự cố L2 trên SX #26 |
| Phát sinh "Sự cố xưởng · [THỬ-V8-XUONG] X3 …", ảnh hưởng hạn +1; gia hạn #23, #29 +1 ngày (Nội bộ) | SX #23 |
| **SX #31** "[THỬ-V8-XUONG] X3 Cắt lại 2 tấm MDF tủ dưới (xưởng cắt sai)", đơn phát sinh từ #23 | Sản xuất |
| Bình luận 09:45, 09:50, 09:56, 10:04, 10:16, 10:18, 10:26 (SX #23); 10:00 (SX #30) | tab Bình luận |

## Nhật ký

- ~09:44 mở trang: đã đăng nhập sẵn. Chuông **58**. Mở chuông: khối "XƯỞNG CẦN XỬ LÝ (15)" ở trên, mục "Thông báo" ở dưới cùng (như PM ghi).
  Tin mới nhất 09:42. Tin cho xưởng: PM nhắc trên SX #23 (09:38, S1); Thử Sale nhắc (09:39, S2, về SX #28);
  "Sự cố cần xưởng xử lý ở LĐ #1 — [THỬ-V8-LAP] L2 …" (09:42); "Địa chỉ lắp của LĐ #1 đổi … (S4)" (09:42).
- Bấm tin PM → mở SX #23 ở **tab Công việc**, tab ghi "Bình luận (1) · 1 mới". Phải tự bấm tab Bình luận.
- SX #23 tab Phát sinh: ô S1 vòng 8 "Làm phần phát sinh: Kính có phí" **có dòng lời ghi của Sale** "[THỬ-V8-SALE] S1: khách xin thêm tủ trên 1,5 md…". Tên ô vẫn chỉ là loại.
- 09:45 trả lời PM trong luồng (Trả lời, @Nguyễn Quản Trị). Hộp trả lời **không tự điền @**; danh sách @ trên SX #23 chỉ có "Tất cả" + Nguyễn Quản Trị.
- Đổi ô S1 Chờ → **Đang làm** (bấm nhãn trạng thái).
- Bấm tin "Thử Sale nhắc bạn" (S2) → mở **SX #28** tab Công việc. Bình luận #28 trống: tin "Nhắc" không thành bình luận. Sale dặn trả lời ở Bình luận deal #305.
- 09:47 Tiếp nhận SX #28. Nhãn trước khi bấm ghi "Chưa tiếp nhận **#26**" trên thẻ #28 (số đơn gốc, dễ nhầm).
  #28: xưởng xong 19/12, lắp lần 2 22/12, Lắp đặt "đi theo #1 … đội lắp thấy đơn này ở mục 'Đơn làm lại đang chờ'" (sửa 543 đạt), địa chỉ lắp đã là địa chỉ mới của S4. Vẫn "Chưa có hạng mục" (đơn tạo từ vòng 7).
- **Xưởng không mở được deal #305**: chữ "Đơn bán #305" không bấm được; menu trái "Dự án" và nút "Vào phân hệ" của Dự án đều về trang Sản xuất; khối "Hành trình deal" trên #23 bấm thẻ CRM #305 không mở gì. Xưởng là thành viên deal (PM thêm) nhưng không có đường tới.
- Cách vòng: tab Thành viên của SX #23 → Thêm thành viên → Thử Sale (Tham gia). Danh sách @ có Thử Sale ngay, không phải tải lại.
- 09:50 bình luận @Thử Sale trên SX #23: S1 xong 17/12 kịp lắp 19/12; S2 #28 đã tiếp nhận, lắp lần 2 22/12; hỏi hạng mục #28. Đánh thức Sale và PM.
- ~09:51 tìm "#27" ở ô tìm thẻ Sản xuất: **ra thẻ** (vòng 7 X2-5 không ra; đã sửa).
- #27 đã "Kết thúc 07/12" (vòng 7 chuyển tới Hoàn thành để thử bàn giao). Hạn chót 20/12 vẫn sau ngày lắp 19/12; dòng Lắp đặt lại ghi "Chưa có đơn vị lắp đặt" (thẻ đã kết thúc không còn câu "đi theo thẻ Lắp đặt của đơn gốc"). Thao tác của #27 không có Gia hạn / Đề nghị đổi hạn. → làm X2 trên #23 (thẻ đang chạy, có nút "Xin dời ngày lắp").
- Mở Sản xuất lần 2: trang kẹt khung xám > 10 giây, menu trái tạm hiện mục Trang chủ, chuông mất số. Tải lại thì "Đang mở QLCV2…" ~14 giây mới vào.
- Kế hoạch sản xuất: giờ hiện đủ lưới 2 tuần 07–20/12, không phải cuộn (vòng 7 X2-4 đỡ). "Sức làm" vẫn trống. #23 xếp ngày 17/12 (4 đơn); 14/12: 1 đơn, 15/12: 3, 16/12: 2. Kéo #23 sang 16/12 không ăn (có thể do công cụ kéo thả của phiên, không kết luận).
- ~09:54 #23 → "Xin dời ngày lắp" (nút ghi "Xin Sale dời ngày lắp của deal"). Hộp: ngày mới, "Bên gây trễ" (Khách / Nội bộ / Bên thứ ba), lý do. Chọn ngày **sớm hơn** (18/12) thì ô "Bên gây trễ" tự ẩn (đúng). Hộp co lại làm chữ đang gõ rơi ra ô tìm trên cùng (phải gõ lại). Gửi mất ~9 giây; thẻ đổi thành "Đã gửi đề nghị".
- 09:56 bình luận @Thử Sale trên #23 (X2: không kịp 3 ngày, xin sớm 1 ngày). Gợi ý @ hiện khi gõ "@Thử".
- 09:58 Sale duyệt. Chuông xưởng có 3 tin cùng lúc: "Đề nghị dời ngày lắp … 19/12 → 18/12: đã duyệt", "Ngày lắp của [SX #23] đổi 19/12 → 18/12 — Lắp sớm hơn…", "Ngày lắp của [SX #29] đổi 19/12 → 18/12" (đơn con đi theo). #23 tính lại: xưởng xong 16/12, hạn cột 16/12, lịch công đoạn dời đúng. Lúc đầu ô "Xưởng xong" hiện "Chưa xếp", "Lấy hàng" "Chưa đặt" vài giây (đang tải), rồi về đúng.
- L2: SX #26 khối "Đội lắp báo thiếu / sai hàng (2)" có dòng "[THỬ-V8-LAP] L2: … cánh tủ dưới số 2 bị trầy 3cm" + nút "Tạo đơn làm lại". Hộp mở ra lúc đầu **không có mục hạng mục**; ~6 giây sau mới hiện "Hạng mục làm lại (đánh dấu và ghi số lượng)", không có dấu đang tải (bấm Tạo đơn sớm sẽ ra đơn không hạng mục). Tích "Tủ bếp dưới (md)" (mặc định 2,4 → sửa 0,6), ngày lắp lần 2 22/12.
- 09:58 tạo **SX #30**. Trang không tự mở thẻ mới, "Đơn con" của #26 chưa cập nhật; dòng L2 biến khỏi khối sự cố. Tìm "V8-LAP" ra #30: hạng mục "Tủ bếp dưới 0,6 md" (544 đạt), "Lắp đặt: đi theo #1 … đội lắp thấy đơn này ở mục 'Đơn làm lại đang chờ'" (543 đạt). Mô tả vẫn chép ghi chú V6 "Cắt sai 2 tấm…" của thẻ gốc (vòng 7 X3-13 còn). Nhãn "Chưa tiếp nhận #26" trên thẻ #30.
- #26 hiện băng "Thẻ đã kết thúc, còn 1 việc chưa xong. Đóng việc còn mở" (vòng 7 X3-7: giờ có nhắc, sau khi đã kết thúc).
- 09:58 Tiếp nhận #30. Thêm thành viên Thử Lắp Đặt + Thử Sale. **Danh sách @ của #30 không có Thử Lắp Đặt** (có Tất cả, Nguyễn Quản Trị — không phải thành viên —, Thử Sale). Gõ "@Thử L" không gợi ý gì. Dùng @Tất cả + @Thử Sale. Gửi ~8 giây. Đánh thức Đội lắp và Sale.
- ~10:00 Sale nhắc trên #23 (09:56): xác nhận S2 (thay cánh số 1), nhờ xưởng làm L2. Tin chuông mở #23 tab Công việc; tab ghi "Bình luận (5) · 1 mới". Sale viết tin mới, không dùng Trả lời.
- 10:04 Trả lời Sale trong luồng. Khi đang trả lời, gợi ý @ bị hộp trích che, chỉ thấy "Tất cả"; phải bấm mũi tên xuống mới thấy Thử Sale. Lần gửi đầu: băng đỏ "Máy chủ đang bận, chưa tải xong", tin nằm lại trong ô; bấm gửi lần 2 sau ~25 giây thì qua, một bản.
- X3 trên #23: tab Phát sinh → Ghi phát sinh → "Sự cố xưởng", ghi "[THỬ-V8-XUONG] X3: xưởng cắt sai 2 tấm MDF tủ dưới…", tích **Ảnh hưởng hạn 1 ngày**. Lần 1: quay ~15 giây → băng "Máy chủ đang bận, chưa tải xong", không lưu (vòng 7 X3-1 còn, chữ báo khác). Lần 2: lưu được, một bản.
- Hộp "Gia hạn theo phát sinh (+1 ngày)" tích sẵn **4 thẻ**: #23, #29 (đơn con) và cả #28, #30 (đơn làm lại khác, không liên quan sự cố này). Bỏ tích #28, #30, chọn "Nội bộ", Gia hạn 2 thẻ → #23 hạn chót 16/12 → 17/12 (lắp vẫn 18/12).
- Ghi sự cố xưởng có gia hạn **tự mở ô cho Sale**: "Gia hạn theo phát sinh (+1 ngày): Sự cố xưởng — … · Thử Sale · Chưa xem · Hạn 10/12 · Thẻ #305" (vòng 7 X3-3: không mở ô nào). Sale đã đánh Xong lúc ~10:1x.
- Thao tác → Đơn phát sinh trên #23: hộp mở ra thiếu "hạng mục thẻ gốc" và "Nối với phát sinh", ~14 giây sau mới hiện. **"Nối với phát sinh" không có sự cố X3 vừa ghi** (chỉ 3 dòng "Kính có phí · ngày · CRM #305", hai dòng giống hệt, và "Sự cố · 05/12 · LĐ #1"). Không nối được đơn làm lại với sự cố của chính nó.
- Lần 1–2 tạo đơn với "+ Dòng hạng mục" (Tấm MDF tủ dưới (cắt lại), 2, tấm): đều quay ~20 giây rồi "Máy chủ đang bận", không tạo (kiểm ở tab 2: không có thẻ). Lần 3 trên tab mới, tích hạng mục gốc "Tủ bếp dưới" (không dòng mới) + ghi chú "chỉ 2 tấm": **tạo được SX #31** 10:13. Nghi dòng hạng mục mới làm lỗi; cũng có thể do máy chủ lúc đó quá tải — chưa tách được.
- #31: lắp 18/12 theo deal, hạn xưởng 16/12, hạng mục chép cả "Tủ bếp dưới 2,4 md" (hộp Đơn phát sinh không có ô số lượng cho hạng mục gốc — hộp "Tạo đơn làm lại" từ sự cố thì có), dòng Lắp đặt "Chưa có đơn vị lắp đặt (đơn gốc #23 cũng chưa có)" (vòng 7 X1-7: giờ nói thật). Mô tả sạch, không chép ghi chú cũ. Bấm Tiếp nhận.
- 10:16 bình luận @Thử Sale trên #23 báo X3 (ngày lắp không đổi). Lần gửi đầu lại "Máy chủ đang bận"; bấm lại, ~40 giây sau mới hiện, một bản.
- 10:11 chuông: **4 tin giống hệt** "Deal #305 có phát sinh giảm 'Kính có phí' (khách bớt / đ…" + "Không cần làm nữa — Làm phần phát sinh: Kính có phí · Phát sinh đã bị đảo (khách bớt)" (K2 của kế toán). Bấm tin → #23 tab Công việc. Ô S1 (tủ trên) trên tab Phát sinh **không còn nhãn trạng thái** (các ô khác ghi Chờ / Xong), việc biến khỏi tab Công việc. Không rõ khách bớt hẳn tủ trên hay bớt một phần. 10:18 hỏi Sale ở #23.
- X4: Tổng quan "CHỜ TIẾP NHẬN 10" vẫn chỉ số, bấm không ra danh sách; khối "Xưởng cần xử lý" vẫn không ghi đã chờ bao lâu. Chuông chỉ hiện ~30 tin gần nhất (về tới 07/12 09:57), không có tin "chờ tiếp nhận" nào cho thẻ Sale phụ trách (#16, #14, #13, #6 chờ 4 ngày). Không dựng được thẻ mới chờ đủ 24 / 48 giờ trong vòng.
- Hướng dẫn "?" (nút ? trên cùng → Hướng dẫn trang này): **có** mục "Xưởng / đội lắp xin Sale dời ngày lắp" và "Báo đội lắp khi xưởng làm hỏng hàng" (vòng 7 thiếu). Còn sai: bước "Nối đơn làm lại với phát sinh vừa ghi" không làm được; mục Gia hạn vẫn chỉ "Thao tác → Gia hạn" nhưng menu Thao tác của #23 không có Gia hạn; mục "Tạo đơn làm lại từ sự cố" chưa nói phần chọn hạng mục / số lượng. Nút "Hướng dẫn trang này" góc trái dưới chỉ hiện khi đang mở thẻ.
- ~10:30 nhận 3 lời đánh thức (PM: "bình luận mới ở SX #23"; Đội lắp: "sự cố mới cần xưởng ở LĐ #1 (cánh số 2 trầy)"; Sale: "bình luận mới ở SX #23"). Mở chuông: tin mới nhất vẫn 10:21; SX #23 vẫn 10 bình luận (tin cuối của xưởng 10:26); SX #26 khối "Đội lắp báo thiếu / sai hàng" chỉ còn dòng V6 cũ. **Không có tin mới**: ba lời đánh thức là của tin đã xử lý (L2 → SX #30 lúc 09:58), tới trễ do SendMessage xếp hàng khi phiên kia bận. Không trả lời thêm.
