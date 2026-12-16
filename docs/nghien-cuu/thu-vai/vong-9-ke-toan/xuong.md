# Vòng 9 — Biên bản vai Quản đốc xưởng

Tài khoản **Thử Sản Xuất**, công ty Nhôm Kính Phúc Đạt, dev, 09/12/2026, từ 13:40, `http://xuong.localhost:5174` (Chrome "Browser 1", tab riêng).
Chỉ bấm, gõ, chọn trên giao diện. Không API, không SQL, không JavaScript trong trang, không sửa code.

| Tình huống | Trạng thái | Chặn việc |
|---|---|---|
| Mở đầu | Tin PM tới chuông 13:56 (ở SX #23), sau khi xưởng đã làm M1; đã trả lời "đã nhận" + số thẻ 14:00 | 0 |
| M1 (yêu cầu vật tư) | **Xong** trên SX #30: 3 dòng "Chờ mua", báo kế toán kho qua Bình luận @Thử Kế Toán 13:50 | 0 (2 gây phiền) |
| M2 (hàng về một phần, có lỗi) | **Xong**: nhận tin 13:58, đối chiếu ở Kho → Chờ nhận hàng, trả lời 14:04 | 0 (2 gây phiền) |
| M3 (đơn đóng còn thiếu) | **Xong**: tin chuông 14:02, phần thiếu quay về "Chờ mua" đúng số; trả lời 14:07 | 0 (1 gây phiền: dòng cũ ghi sai "Đã về" đủ số) |
| M4 (thẻ SX đã kết thúc) | **Xong** phía xưởng: SX #26 (kết thúc 07/12). Kho báo 14:25: #26 không có trong ô "Cho thẻ Sản xuất" (bị chặn, không có câu báo vì sao); #30 xuất được 14:23 | 0 |
| P2 (PM hỏi giá đặt xưởng) | **Xong** trả lời 14:11. Thẻ SX của xưởng **không có ô giá** ("giao diện không có cách" cho xưởng) | 0 (1 gây phiền) |

**Chặn việc: 0.** Gây phiền chính (phía xưởng):
1. Xưởng không @ được kế toán kho nếu kế toán chưa là thành viên thẻ; thêm thành viên xong phải tải lại trang mới @ được (M1).
2. Thẻ SX không ghi số đã về / thiếu / lỗi từng dòng vật tư; khi đóng đơn còn thiếu, dòng cũ ghi "Đã về" với **số đặt** (sai), cộng dòng "Chờ mua" mới dễ đọc thành gấp đôi (M2, M3).
3. Xưởng không có chỗ nhập giá đặt xưởng trên thẻ SX; giá chỉ nằm trong bình luận (P2).
4. Máy chủ bận (nhiều phiên cùng chạy): mở thẻ 8–60 giây, có lúc trắng trang; gửi bình luận không báo lỗi, ô trống mà bình luận chưa hiện.

Đạt: tin chuông vật tư đặt mua / đã về / đơn đóng còn thiếu tới đúng và mở đúng thẻ; phần thiếu quay về "Chờ mua" đúng số; xưởng xem được chi tiết đơn mua (đã nhận, thiếu, lịch sử nhận, số lỗi) ở Kho → Chờ nhận hàng; thẻ đã kết thúc bị chặn xuất kho.

## M1 — Xưởng gửi yêu cầu vật tư

1. **Diễn biến.** Sản xuất → ô tìm "#30" → mở SX #30 (Làm lại — L2, Tiếp nhận lệnh). Thao tác (7 nút) không có "Yêu cầu vật tư".
   Tìm thấy ở cột trái, kéo xuống dưới "Địa chỉ lắp": dòng **Vật tư cần mua** với hai nút "Phụ kiện & đá từ báo giá" và "Yêu cầu vật tư".
   Bấm "Yêu cầu vật tư" → khung nhỏ trong cột trái: chọn vật tư (danh mục) / tên, số lượng, ĐVT, ngày cần, "+ Dòng", "Gửi yêu cầu".
   Gõ 3 dòng vật tư ngoài danh mục, cần 15/12/2026: `[THỬ-V9-xuong] Tấm MDF chống ẩm 17mm` 2 tấm; `… Bản lề giảm chấn` 4 cái; `… Tay nắm nhôm 128mm` 2 cái → Gửi yêu cầu.
   Sang tab Bình luận để báo kế toán kho: gõ "@Th" chỉ ra **Thử Sale**. Sang Thành viên (3: Thử Sản Xuất, Thử Lắp Đặt, Thử Sale) → Thêm thành viên → tìm "Thử Kế" → tích → phải bấm **"Đưa 1 người vào danh sách chờ"** rồi mới bấm "Thêm 1 thành viên".
   Quay lại Bình luận, gõ "@": vẫn chỉ Tất cả / Nguyễn Quản Trị / Thử Sale. **Tải lại trang** thẻ → gõ "@" lần đầu chỉ ra "Tất cả", xoá gõ lại mới có Thử Kế Toán. Gửi bình luận lúc 13:50.
2. **Kết cục.** Xong. Cột trái hiện 3 dòng, mỗi dòng "Chờ mua", "cần 15/12/2026 · Thử Sản Xuất", có nút xoá. Đánh thức kế toán kho 13:51.
3. **Chức năng.** Vật tư cần mua → Yêu cầu vật tư (nhiều dòng); Thành viên → Thêm thành viên; Bình luận @.
4. **Hướng dẫn "?".** Không cần mở. Câu dưới khung "Người mua hàng của công ty được báo; bạn được báo khi đặt mua và khi vật tư về" đủ hiểu.
5. **Chưa giải được.**
   - **Gây phiền:** xưởng không @ được kế toán kho nếu kế toán chưa là thành viên thẻ. Câu dưới khung nói "người mua hàng được báo", nhưng muốn dặn thêm (ngày cần, ưu tiên) thì phải thêm kế toán vào từng thẻ. Cùng gốc với vòng 8 (xưởng không @ được đội lắp).
   - **Gây phiền:** thêm thành viên xong, danh sách @ không có người mới cho tới khi tải lại trang; sau tải lại, lần gõ "@" đầu chỉ ra "Tất cả" (danh sách chưa kịp tải, không có dấu đang tải).
   - **Nhỏ:** hộp Thêm thành viên phải bấm hai nút (đưa vào danh sách chờ → thêm). Tích xong bấm "Thêm thành viên" ngay thì không có gì xảy ra.
   - **Nhỏ:** khung yêu cầu vật tư nằm trong cột trái hẹp, tên vật tư bị cắt khi gõ; danh mục vật tư của Phúc Đạt chỉ có 1 mục thử (ZZTEST-CT01), nên gần như mọi vật tư phải gõ tay.
6. **Đề xuất.**
   - Danh sách @ có thêm "Người mua hàng của công ty" (hoặc tự thêm người mua hàng vào thẻ khi xưởng gửi yêu cầu vật tư). Giữ như cũ: thêm thành viên tay như hiện nay.
   - Danh sách @ tải lại khi thêm thành viên; có dấu "đang tải".
   - Hộp Thêm thành viên: tích xong bấm "Thêm" là thêm luôn. Giữ như cũ: vẫn giữ danh sách chờ cho trường hợp thêm nhiều người, chỉ bỏ bước bắt buộc.
7. **Số liệu.** 3 dòng / 8 đơn vị, cần 15/12; hạn thẻ 19/12, lắp 22/12.
8. **Trao đổi.** Bình luận SX #30 13:50, @Thử Kế Toán. Đánh thức kế toán kho (`local_bd2f21f3…`) 13:51. Đầu thẻ hiện "TT đang xem" ngay sau khi thêm thành viên (kế toán đã mở thẻ, có lẽ từ tin "được thêm vào thẻ").

## Mở đầu — tin PM

- Tin "Nguyễn Quản Trị nhắc bạn trong [Sản xuất #23] … VÒNG 9 KẾ TOÁN bắt đầu" tới chuông lúc **13:56**, PM đánh thức lúc ~13:59. Bấm tin → mở #23 ở **tab Công việc**, không vào thẳng Bình luận (như vòng 8); tab ghi "Bình luận (11) · 1 mới".
- PM gợi ý làm M1 trên #23. Xưởng đã làm trên #30 từ 13:50 vì #23 đã có sẵn 2 dòng MDF "Chờ mua" từ vòng trước, dễ lẫn. Trả lời PM ở #23 lúc 14:00: đã nhận, M1 ở #30, M4 là #26.
- Lần mở thẻ #23 / #30 bằng tải trang: 8–25 giây "Đang mở QLCV2…"; có lúc báo đỏ "Máy chủ đang bận, chưa tải xong" (nhiều phiên cùng chạy).

## M2 — Hàng về một phần, có hàng lỗi

1. **Diễn biến.** Chuông (lúc ~13:59) có 3 tin vật tư: "Vật tư của [SX #30] … đã đặt mua — đơn DM-00001, hẹn giao 12/12/2026" (13:52); "Vật tư '[THỬ-V9-xuong] Tấm MDF chống ẩm 17mm' đã về (đơn DM-00001)" (13:56); "Thử Kế Toán nhắc bạn trong [SX #30] … M1+M2 …" (13:58).
   Bấm tin nhắc → #30 mở ở tab Công việc → sang Bình luận đọc tin kho: MDF đủ 2; tay nắm 1/2 (thiếu 1); bản lề 4 về, 2 lỗi (móp vỏ), nhận 2 đạt, thiếu 2; NCC hẹn giao bù.
   Cột trái #30, Vật tư cần mua: MDF 2 tấm **"Đã về"**; bản lề 4 cái và tay nắm 2 cái **"Đã đặt"**, dòng phụ "cần 15/12/2026 · DM-00001 · Về một phần hẹn giao 12/12/2026". Chữ "Về một phần" hiện **cả ở dòng MDF đã về đủ** (là trạng thái của đơn, không phải của dòng). "DM-00001" không bấm được.
   Trang chủ → Thu mua – Kho: báo "Bạn chưa có quyền xem thu mua ở Công ty Nhôm Kính Phúc Đạt", menu chỉ có **Kho**. Kho → Tồn kho: "Công ty chưa có kho — sang tab Kho để thêm", "Kho trống". Kho → **Chờ nhận hàng**: DM-00001, [THỬ-V9] NCC Phụ kiện Thử, Về một phần, hẹn 12/12, Kho "—". Bấm dòng → hộp **Đơn mua DM-00001**: bảng SL / Đã nhận / Thiếu và **Lịch sử nhận hàng** "Nhận lần 1 · 09/12/2026 · Thử Kế Toán · phiếu NCC PG-V9-001 … Bản lề: đạt 2, lỗi 2 · 2 bản lề móp vỏ, không đóng êm; NCC giao bù".
   Trả lời ở Bình luận #30 lúc 14:04 @Thử Kế Toán (lần gõ "@" đầu lại chỉ ra "Tất cả" vì máy chủ bận; chờ 10 giây gõ lại mới có tên).
2. **Kết cục.** Xong. Xưởng biết đúng phần đã về / còn thiếu, nhưng **chỉ nhờ bình luận của kho và hộp đơn mua ở Kho**; thẻ SX không đủ.
3. **Chức năng.** Tin chuông vật tư (đặt mua, đã về); cột Vật tư cần mua; Kho → Chờ nhận hàng → hộp Đơn mua (Đã nhận, Thiếu, Lịch sử nhận hàng).
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.**
   - **Gây phiền:** thẻ SX không ghi số đã về / số thiếu / số lỗi của từng dòng. Dòng về một phần vẫn "Đã đặt". Chữ "Về một phần" là của cả đơn, nên dòng MDF đã đủ cũng mang chữ này. Không có tin chuông cho dòng về thiếu hoặc hàng lỗi (chỉ có tin "MDF đã về").
   - **Gây phiền:** từ dòng vật tư trên thẻ không bấm sang đơn mua được; phải tự biết vào Thu mua – Kho → Kho → Chờ nhận hàng.
   - **Hỏi lại kho / PM:** Kho báo "Công ty chưa có kho", Tồn kho trống, đơn có cột Kho "—", trong khi MDF đã "Đã về". Xưởng không biết hàng đã nhận nằm ở đâu, có xuất cho #30 được không (liên quan M4).
6. **Đề xuất.**
   - Dòng vật tư trên thẻ ghi "đã về 1/2 · thiếu 1" và "lỗi 2" (nếu có); trạng thái dòng là "Về một phần" khi dòng đó về chưa đủ. Giữ như cũ: giữ nhãn Đã đặt / Đã về, chỉ thêm số bên cạnh.
   - Tin chuông khi dòng về thiếu hoặc có hàng lỗi, gửi người yêu cầu.
   - "DM-00001" trên thẻ bấm được, mở hộp Đơn mua như ở Kho.
7. **Số liệu.** Thẻ: MDF Đã về; bản lề, tay nắm Đã đặt. Hộp đơn: tay nắm SL 2 / nhận 1 / thiếu 1; MDF 2 / 2 / 0; bản lề 4 / 2 / 2, lịch sử "đạt 2, lỗi 2". Khớp bình luận kho.
8. **Trao đổi.** Nhận: bình luận kho ở #30 13:58, tới bằng chuông (đánh thức của kho chưa thấy tới riêng; thấy khi mở chuông lúc ~13:59 do PM đánh thức). Gửi: bình luận #30 14:04 @Thử Kế Toán; đánh thức kế toán kho và PM 14:05.

## M3 — Đơn đóng còn thiếu

1. **Diễn biến.** Kho đánh thức lúc ~14:07. Chuông có tin hệ thống **14:02**: "Đơn mua DM-00001 đã đóng còn thiếu: NCC báo hết tay nắm 128mm và bản lề giảm chấn, không giao bù được — phần chưa về của vật tư [SX #30] … trở lại 'Chờ mua'." Bấm tin → mở đúng #30 (tab Công việc). Cột trái, Vật tư cần mua, giờ có 5 dòng:
   MDF 2 tấm "Đã về"; **tay nắm 2 cái "Đã về"**; **bản lề 4 cái "Đã về"** (cả ba ghi "DM-00001 · Đã đóng (thiếu)"); dòng mới **tay nắm 1 cái "Chờ mua"**; dòng mới **bản lề 2 cái "Chờ mua"** (có nút xoá).
   Bình luận kho 14:06 xác nhận, và tự ghi rằng "tay nắm 2 cái, bản lề 4 cái Đã về là SAI". Xưởng trả lời 14:07 @Thử Kế Toán.
2. **Kết cục.** Xong. Phần thiếu quay về chờ mua đúng số (1 + 2); xưởng được báo bằng chuông, bấm mở đúng thẻ.
3. **Chức năng.** Tin chuông "đơn đóng còn thiếu"; cột Vật tư cần mua (dòng tách mới "Chờ mua").
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.** **Gây phiền (dễ sai):** khi đóng đơn, dòng cũ đổi sang "Đã về" mà vẫn mang **số đặt** (2 tay nắm, 4 bản lề) thay vì số thực nhận (1, 2). Cộng với dòng "Chờ mua" mới, người đọc thấy 3 tay nắm, 6 bản lề. Xưởng có thể bốc nhầm hoặc báo thiếu sai.
6. **Đề xuất.** Khi đóng đơn còn thiếu, dòng cũ ghi đúng số đã nhận ("Đã về 1 cái", "Đã về 2 cái · lỗi 2 trả NCC"). Giữ như cũ: giữ số đặt nhưng ghi thêm "(nhận 1)".
7. **Số liệu.** Đặt: tay nắm 2, bản lề 4. Nhận đạt: 1, 2. Chờ mua lại: 1, 2. Khớp với hộp Đơn mua ở Kho (M2) và bình luận kho.
8. **Trao đổi.** Nhận: tin hệ thống 14:02 + bình luận kho 14:06 ở #30, tới bằng chuông. Gửi: bình luận #30 14:07; đánh thức kho 14:12. Lời đánh thức của kho cho bình luận 14:06 tới xưởng **sau 14:13** (khi xưởng đã đọc và trả lời qua chuông); mở lại chuông, #30 (6 bình luận), #26 (1 bình luận): không có tin mới. Ghi chú nhỏ: tin chuông vẫn còn chấm "chưa đọc" dù đã đọc bình luận trong thẻ; chỉ bấm vào tin mới hết chấm.

## P2 — PM hỏi giá đặt xưởng

1. **Diễn biến.** PM đánh thức; chuông có "Nguyễn Quản Trị nhắc bạn trong [SX #23] … P2 (Lãi gộp) …" 14:03. PM hỏi giá đặt xưởng #23, #28, #30, #31 và xưởng có nhập được ở ô "Giá trị" (PM thấy "Chưa nhập") không.
   Trên #23 (xưởng): cột Thông tin **không có dòng "Giá trị"**. Bấm "Sửa" ở Thông tin: chỉ có Người phụ trách, Khu vực, Hạn chót, Giờ, Ưu tiên, Mô tả. Bấm "Sửa" ở Thông tin thêm: chỉ có Phân loại. Hạng mục chỉ có tên + md (+ một biểu tượng màu), không có đơn giá. Đóng hai form không đổi gì.
   Trả lời ở Bình luận #23 @Nguyễn Quản Trị: không thấy ô giá; giá đặt xưởng **số thử** theo md: #23 (2,4 + 2 md × 4 tr) = 17,6 tr; #28, #30 mỗi thẻ 0,6 md = 2,4 tr; #31 (xưởng cắt sai) xưởng chịu, 0 đ cho dự án.
   Lần gửi đầu (Enter, 14:09) gặp "Máy chủ đang bận": chữ còn nguyên trong ô, không báo gửi lỗi. Bấm gửi lại: ô trống, bình luận **không hiện** (vẫn 13). Tải lại thẻ (~40 giây) mới thấy 14 bình luận, bình luận P2 lúc **14:11**, chỉ một bản.
2. **Kết cục.** Đã trả lời trong luồng. Giá chỉ nằm trong bình luận; xưởng không tự nhập được vào chỗ trang Kế toán đọc.
3. **Chức năng.** Bình luận; Sửa Thông tin / Thông tin thêm.
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.**
   - **Gây phiền (giao diện không có cách cho xưởng):** người biết giá đặt xưởng là quản đốc, nhưng thẻ SX của xưởng không có ô giá; PM / kế toán phải chép tay từ bình luận. Trang Kế toán sẽ còn ghi "Thiếu: đặt xưởng" tới khi có người nhập.
   - **Gây phiền:** lúc máy chủ bận, gửi bình luận không báo lỗi, ô trống mà bình luận không hiện; dễ gửi lại thành hai bản hoặc tưởng mất.
6. **Đề xuất.**
   - Cho người phụ trách thẻ SX (quản đốc) nhập "Giá đặt xưởng" trên thẻ, hoặc đơn giá theo hạng mục (md × đơn giá). Ai được xem số này là câu của PM / anh Hùng (tiền). Giữ như cũ: kế toán nhập ở chỗ PM đang thấy, xưởng báo qua bình luận.
   - Bình luận gửi lỗi: báo đỏ và giữ chữ trong ô; gửi được mà danh sách chưa tải: hiện tạm bình luận với dấu "đang gửi".
7. **Số liệu.** #23: 2,4 + 2 md; #28, #30: 0,6 md; #31: lỗi xưởng. Tổng thử cho #305: 17,6 + 2,4 + 2,4 = 22,4 tr. Không đối chiếu được với trang Kế toán (xưởng không mở được).
8. **Trao đổi.** Nhận: PM ở #23 14:03, tới bằng chuông (bấm tin mở #23 ở tab Công việc). Gửi: bình luận #23 14:11 @Nguyễn Quản Trị; đánh thức PM 14:12.

## M4 — Thẻ SX đã kết thúc cho kế toán thử xuất kho

1. **Diễn biến.** Sản xuất → Danh sách → "Xem 8 bản ghi đã kết thúc": SX **#26** `[THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)` Hoàn thành – đóng gói, "Kết thúc 07/12/2026", phụ trách Thử Sản Xuất. Mở #26 → Thành viên (1) → thêm Thử Kế Toán (hai bước như M1) → tải lại → Bình luận @Thử Kế Toán lúc 13:55.
2. **Kết cục.** Đã có thẻ thử đã kết thúc, không cần tạo thẻ mới hay kết thúc thẻ nào. Thẻ đã kết thúc vẫn thêm thành viên và bình luận được.
3. **Chức năng.** Danh sách + bản ghi đã kết thúc; Thành viên; Bình luận.
4. **Hướng dẫn "?".** Không dùng.
   Kết quả từ kho (bình luận #26 lúc 14:25, chuông xưởng "Thử Kế Toán nhắc bạn trong [SX #26]…" 14:25; bấm tin mở #26 tab Công việc, tab ghi "Bình luận (2) · 1 mới"): Kho → Xuất kho, ô "Cho thẻ Sản xuất" chỉ có #30, **không có #26** nên không xuất được, đúng ý chặn; nhưng **không có câu báo vì sao #26 vắng**; thẻ SX cũng không có nút xuất. Thẻ đang làm #30 xuất được (14:23, 1 m hàng thử ZZTEST từ "[THỬ-V9] Kho thử", kho này có sau M3). Xưởng trả lời "đã nhận" ở #26 lúc ~14:27.
   Xưởng mở #30 để xem lần xuất có hiện trên thẻ không: trang **trắng hơn 1 phút** (máy chủ quá tải), dừng theo hướng dẫn, **chưa kiểm được**.
5. **Chưa giải được.**
   - **Nhỏ:** thẻ đã kết thúc biến khỏi ô chọn thẻ khi xuất kho, không có câu báo; người xuất không biết là chặn có chủ ý hay gõ sai số thẻ (phía kho ghi chi tiết).
   - **Chưa kiểm:** lần xuất 1 m cho #30 có hiện ở thẻ SX #30 (cột Vật tư / Lịch sử) cho xưởng thấy không.
   - Thẻ #26 còn "1 việc chưa xong" (Xử lý sự cố, quá hạn 07/12) dù đã kết thúc; không thuộc vòng này.
6. **Đề xuất.** Ô "Cho thẻ Sản xuất" ghi một dòng dưới: "Thẻ đã kết thúc không xuất được" (hoặc hiện thẻ đã kết thúc ở dạng mờ kèm lý do). Giữ như cũ: giữ danh sách chỉ thẻ đang làm, thêm câu đó.
7. **Số liệu.** #26 kết thúc 07/12/2026; #30 đang Tiếp nhận lệnh, nhận xuất 1 m hàng thử ZZTEST 14:23 (theo kho).
8. **Trao đổi.** Gửi: bình luận #26 13:55 @Thử Kế Toán; trả lời 14:27. Nhận: bình luận kho 14:25 ở #26, tới bằng chuông; đánh thức của kho tới sau đó.
