# Vòng 8: ghi chú PM

PM (phiên `local_e8be17b6…`) ghi dần trong vòng. Giờ theo máy, ngày 08/12/2026.

## Nhật ký

- Đọc `vong-8/HUONG-DAN.md`, `vong-7/HUONG-DAN.md`, `vong-7/bao-cao-tong-hop.md`.
- Chọn Chrome "Browser 1", mở `http://pm.localhost:5174` → trang đăng nhập (`/login?next=/dashboard`). Dừng, chờ người dùng đăng nhập. Chưa đánh thức vai nào (bình luận mở đầu phải có trước).
- Sale tự báo (trước khi PM đánh thức): `sale.localhost:5174` cũng ở trang đăng nhập, cần người dùng đăng nhập "Thử Sale". Ba vai còn lại chưa báo; nhiều khả năng cũng phải đăng nhập.
- Đội lắp tự báo: `lapdat.localhost:5174` ở trang đăng nhập, cần "Thử Lắp Đặt".
- Phiên chính báo: đã đăng nhập sẵn 5 địa chỉ (PM = quản trị hệ sinh thái). Phiên **Xưởng và Kế toán không khởi động được** (lỗi spawn EPERM). Làm tiếp với Sale + Đội lắp; bước cần Xưởng / Kế toán vẫn bình luận @nhắc, ghi "tin không có người nhận".
- PM không tự nhập mật khẩu nếu bị đá ra (luật an toàn của phiên PM: lời cho phép phải tới từ người dùng trong khung chat, không qua phiên khác); gặp thì dừng, báo người dùng.

### Mở đầu trên deal #305 (~09:31–09:33)

- Mở: CRM — Kinh doanh → ô tìm trên cùng, gõ `#305` → kết quả "[THỬ-CA22] Khách cắt sai" (pipeline Khách hàng, bước Sản xuất). Tab Bình luận: 0 bình luận.
- **[Phát hiện 1] @nhắc chỉ liệt kê thành viên thẻ.** #305 chỉ có 1 thành viên (Thử Sale, phụ trách). Gõ `@Thử Sản…` không có gợi ý nào. Muốn nhắc 3 vai kia phải vào tab Thành viên → "Thêm thành viên".
  PM thêm Thử Kế Toán, Thử Lắp Đặt, Thử Sản Xuất, quyền "Tham gia". **Đổi điều kiện so với vòng 7**: xưởng / đội lắp / kế toán giờ là thành viên deal #305 (vòng 7 xưởng không mở được deal).
- [Phát hiện 2, gây phiền] Hộp "Thêm thành viên" hai bước: tích người → "Đưa 3 người vào danh sách chờ" → nút "Thêm 3 thành viên" mới sáng. Lần đầu dễ tưởng nút xám là lỗi.
- **[Phát hiện 3, gây phiền] Danh sách @nhắc không cập nhật sau khi thêm thành viên**: cùng thẻ đang mở, gõ `@` vẫn chỉ có "Tất cả" + Thử Sale. Phải tải lại trang.
- **[Phát hiện 4, nghi chặn việc] Sau khi tải lại, @nhắc chỉ có "Tất cả", Thử Kế Toán, Thử Sale.** Thử Lắp Đặt và Thử Sản Xuất đã là thành viên (tab Thành viên ghi 4) nhưng **không nhắc tên được** trên deal. Đoán: lọc theo quyền xem CRM. Hệ quả: xưởng và đội lắp không được @nhắc tên trên deal.
- Gửi bình luận mở đầu: `@Tất cả @Thử Sale @Thử Kế Toán (và Thử Sản Xuất, Thử Lắp Đặt) — PM: VÒNG 8 BẮT ĐẦU …` (thứ tự: S1 trước vì X1, K2 phụ thuộc; đội lắp L1/L3/L4 trên LĐ #1 song song; ai nhận thì trả lời "đã nhận" trong luồng). Dùng "@Tất cả" để thử xem xưởng / đội lắp có nhận qua "Tất cả" không.
- Bình luận hiện giờ 09:33, đúng giờ máy. @Tất cả / @Thử Sale / @Thử Kế Toán hiện thành nhãn; tên Xưởng / Lắp Đặt chỉ là chữ thường.
- 09:34 đánh thức Sale và Đội lắp (một câu).
- **Sale và Đội lắp đã chạy trước bình luận mở đầu của PM** (nhật ký dự án: 09:31 Đội lắp sửa LĐ #1, đổi hạn sự kiện #3, #4; phát sinh `[THỬ-V8-SALE] S1` ngày 08/12 đã có). Thứ tự "PM mở đầu → vai làm" không giữ được. Do phiên chính khởi động vai trước, không phải lỗi hệ thống.

### Trang Dự án #305, tab Điều khiển (~09:36)

Đường tới: thẻ #305 → nút "Thao tác" (menu quạt) → "Mở dự án" → `/projects/<id>` → tab "Điều khiển".
- Đầu trang: "Có trễ không: **Đúng tiến độ** · Ngày lắp hiện tại 22/12/2026 (2 lần lắp) · Hạn lắp 19/12/2026". **Ngày lắp hiện tại sau hạn lắp 3 ngày mà vẫn "Đúng tiến độ"** (vòng 7 S2, đề xuất 6.1-5 chưa đạt). Cùng trang: lịch "Ngày lắp 14/12/2026", khối Mốc hạn "Ngày lắp 19/12/2026". Vẫn **ba ngày lắp** trên một trang.
- Ô số Phát sinh: "ĐANG MỞ 9 · CÓ PHÍ 10 · ẢNH HƯỞNG HẠN 2 (+4 ngày)". Danh sách dưới: "Phát sinh đang mở (4)". Hai số 9 và 4 không khớp, chưa rõ đếm gì (ô hay phát sinh).
- Phát sinh S1 vòng 8 (Sale tạo 08/12): "**Kính có phí** — [THỬ-V8-SALE] S1 Khách đã cọc xin thêm tủ trên 1,5 md (màu như tủ dưới)".
  - Ô "Thu tiền phát sinh" → **"Bạn"** (tài khoản quản trị của PM), Đang làm, hạn 14/12, thẻ #305. **Ô tiền vẫn không tới Kế toán** (như vòng 7 C3).
  - Ô "Làm phần phát sinh: Kính có phí" → Thử Sản Xuất, **Chưa xem**, hạn 14/12, thẻ #23. Ô xưởng đã tự mở (vòng 7 C2 phải bấm tay). Tên ô vẫn chỉ là "Kính có phí", **không mang nội dung "thêm tủ trên 1,5 md"** (vòng 7 C1 chưa đạt, kiểm lại khi Xưởng chạy).
  - Loại phát sinh hiện "Kính có phí" cho việc thêm tủ trên. Hỏi Sale vì sao chọn loại này (danh mục loại thiếu "Thêm hạng mục"?).
- Còn treo từ vòng 7: S1-V7 (ô tiền "Bạn", ô xưởng Đang làm); phát sinh 07/12 "Kính có phí" (ô tiền **Sale Admin Nhã Chưa xem**, ô Sale báo khách, ô Đội lắp xếp lịch); Sự cố LĐ #1 05/12 hiện mã thô **`thieu_hang`** (vòng 7 đã ghi, chưa sửa), ô Xưởng "Xử lý sự cố" **Chưa xem, quá hạn 07/12**.
- Khối không có nút nhắc riêng từng ô (như vòng 7).

### Tin về PM (~09:37)

- Chuông góc phải (99+): mở ra thấy **"Đề nghị đổi hạn chờ bạn duyệt (2)" và "Xưởng cần xử lý (15)" ở trên**. Mục "Thông báo" (có tin nhắc tên) nằm **dưới cùng**, phải cuộn qua 17 dòng mới thấy. Tin nhắc tên dễ bị chìm (gây phiền).
- Tin: "Thử Sale nhắc bạn trong [CRM — Kinh doanh #305] … Đã nhận. @Nguyễn Quản Trị @Thử Kế Toán @Tất cả S1 xong phần Sale …", 09:36. Sale trả lời lúc 09:34, PM thấy qua chuông ~3 phút sau (PM mở chuông lúc đó, không phải tin chậm).
- **Bấm tin chuông → mở thẻ #305 ở tab "Công việc", không mở tab Bình luận** (tab ghi "Bình luận (2) · 1 mới"). Phải tự bấm tab. Vòng 7 đề xuất 6.1-3 "tin chuông mở thẳng tab" chưa đạt cho bình luận.
- Bình luận có dòng "Đã xem: Thử Sale" dưới tin PM (biết ai đã đọc, tốt). Sale trả lời đúng trong luồng (nút Trả lời), có trích tin gốc.
- Nội dung Sale: phát sinh "Kính có phí" 6.000.000 đ, khách đồng ý, HD-00048. Sale cũng gặp **"Xưởng không @ được tên riêng"** (khớp phát hiện 4). Sale báo ô thu tiền phát sinh máy giao Nguyễn Quản Trị (PM), không phải kế toán.
- 09:37 PM trả lời trong luồng (@Thử Sale @Thử Kế Toán): ô thu tiền S1 đang ở PM, nhờ kế toán kiểm HD-00048 và ghi thu (K2). **Kế toán: tin không có người nhận** (phiên chưa chạy).
  - [Phát hiện 6, nhỏ] Bấm "Trả lời" trên tin của Sale → hộp ghi **"Trả lời Nguyễn Quản Trị"** và trích **tin gốc của PM**, không trích tin Sale; ô tự điền `@Thử Sale`. Luồng chỉ một tầng: trả lời một câu trả lời thì trích câu gốc. Người đọc không biết PM đang trả lời câu nào của Sale.
- Thấy trên #305 lúc 09:37: "Ngày lắp hẹn khách" đổi **14/12 → 19/12/2026** (chưa biết ai đổi; nghi Sale S4 hoặc đội lắp). Thẻ SX #23 hiện "Lắp đặt 19/12 08:00", "Xưởng xong 17/12", "Hạn chót 16/12 · hạn riêng của thẻ". Cùng thẻ có ba ngày (16, 17, 19).
- 09:38 PM bình luận trên **SX #23** (`@Thử Sản Xuất`): nội dung S1 (thêm tủ trên 1,5 md, cùng màu), nhờ báo ngày xong phần tủ trên. Ở SX #23 danh sách @ chỉ có "Tất cả" + Thử Sản Xuất. **Sale không @ được ở thẻ SX** vì không là thành viên. Hai vai muốn nói với nhau phải dùng hai thẻ khác nhau (Sale ở deal, xưởng ở SX). **Xưởng: tin không có người nhận** (phiên chưa chạy).
  - Việc trên SX #23: ba dòng "Làm phần phát sinh: Kính có phí", không dòng nào nói "tủ trên". Xưởng chỉ biết nội dung nếu đọc bình luận PM (vòng 7 C1 vẫn còn).
- ~09:40 Sale đánh thức PM ("Có bình luận mới ở deal #305, xem chuông"). PM mở chuông: tin trên cùng vẫn là tin 09:36. Mở #305 → **Bình luận (3)**, tin cuối là của PM lúc 09:37. Chờ ~30 giây, tải lại: vẫn 3. **Không thấy tin mới.** Có thể lời đánh thức là của tin 09:34, tới chậm (SendMessage xếp hàng khi PM đang bận). Cũng có thể bình luận mới của Sale chưa lưu được. Hỏi Sale trong biên bản của Sale.
- Phiên chính báo: Xưởng (`local_7d0a6045…`) và Kế toán (`local_cd3d0f0a…`) đã tạo lại, đang chạy; mã cũ hỏng. PM đánh thức một câu: Xưởng → "Sản xuất #23", Kế toán → "deal #305". Tin @nhắc gửi họ trước đó (09:33 và 09:37 trên #305, 09:38 trên SX #23) đã nằm sẵn trong hệ thống. Chờ họ ghi tin tới bằng chuông hay không tới.
### Đọc lại lúc ~09:52 (sau khi Xưởng đánh thức PM)

- Chuông PM, mục Thông báo, trên cùng: "Thử Sản Xuất nhắc bạn trong [Sản xuất #23] …", rồi "Thử Kế Toán nhắc bạn trong [CRM — Kinh doanh #305] …". **Cả hai tin tới PM qua chuông.**
- Bấm tin Xưởng → mở SX #23 ở **tab Công việc** (lại không mở Bình luận; tab ghi "Bình luận (3) · 2 mới").
- **SX #23, Xưởng 09:50** (hai câu trả lời trong luồng của PM):
  - `@Nguyễn Quản Trị` "Xưởng đã nhận S1 (09:45). Thêm tủ trên 1,5 md cùng màu: làm chung đợt #23, xưởng xong 17/12, kịp lắp 19/12. Cần thêm 1 tấm MDF chống ẩm (đang chờ mua). Ô 'Làm phần phát sinh' S1 chuyển Đang làm."
  - `@Thử Sale` "Xin lỗi phải trả lời ở đây: **xưởng KHÔNG mở được deal #305** (menu Dự án về Sản xuất, Hành trình deal không bấm được) nên thêm chị vào thành viên thẻ này." Kèm X1 (xong 17/12, kịp 19/12) và S2 (#28 xong 19/12, lắp lần 2 22/12; #28 chưa có hạng mục, hỏi có phải thay 1 cánh tủ dưới số 1 cùng màu).
  - → **[Phát hiện 7, chặn việc trao đổi] Thành viên deal ≠ mở được deal.** PM đã thêm Thử Sản Xuất vào #305 (Tham gia) mà xưởng vẫn không mở được. Thông báo "Thành viên xem được thẻ (theo phạm vi quyền)" đúng chữ, nhưng người thêm không biết người được thêm có xem được không. Hộp "Thêm thành viên" không cảnh báo.
  - Cách Xưởng tự gỡ: thêm Thử Sale làm thành viên SX #23 (Thành viên 1 → 2) để @ được Sale ở thẻ SX. Cách này chạy, nhưng hai luồng trao đổi tách ở hai thẻ.
  - Tin PM gửi 09:38 tới xưởng lúc 09:45 (phiên xưởng mới chạy lúc đó). Tin nằm chờ trong hệ thống, không mất.
- **#305 (mở mất ~18 giây; lần đầu kẹt khung trống, menu trái mất mục CRM / Dự án, chuông mất số; nền báo "Máy chủ bận…")**, Bình luận 5:
  - Sale 09:41 `@Tất cả` S2: trả lời khách lắp 19/12 (deal + LĐ #1 + lịch khớp), riêng cánh thay (SX #28) lắp lần 2 ngày 22/12; nhờ xưởng tiếp nhận #28, nhờ đội lắp xác nhận 19/12 và 22/12.
    **[Phát hiện 8] PM không nhận tin "@Tất cả" này** (không có trong chuông PM). Đúng nghĩa "phụ trách + tham gia", PM không là thành viên #305. Đây là lời đánh thức của Sale lúc ~09:40. PM mở #305 trước khi tin này lưu nên lúc đó thấy 3 tin.
  - Kế toán 09:45 `@Nguyễn Quản Trị @Thử Sale`: "Kế toán đã nhận (09:44). **Nay kế toán mở được #305 vì PM thêm làm thành viên** (vòng 7 tìm không thấy). Đang kiểm HD-00048 và công nợ #305 cho K1, K2."
    → **Thêm thành viên gỡ được chặn K-01 của vòng 7 cho từng thẻ** (kế toán thấy deal, hoá đơn). Với xưởng thì không (phát hiện 7). Hai vai cùng quyền "Tham gia", kết quả khác nhau.
  - Dưới tin PM 09:37: "Đã xem: Thử Sale, Thử Kế Toán".
- Đội lắp chưa trả lời trên #305 (Sale @Tất cả hỏi ngày lắp lúc 09:41). PM sang LĐ #1 để nhắc (trang Dự án mở mất ~30 giây).

### LĐ #1 (~09:55): Đội lắp đã trao đổi nhiều ở đây, PM không biết

- **LĐ #1 có 10 bình luận** từ 09:34 tới 09:51 (Đội lắp ↔ Sale ↔ Kế toán) về L1, L2, L3, S4. **PM không nhận tin nào** vì không là thành viên, không bị @. Nhìn từ trang Dự án #305 cũng **không thấy có trao đổi** (chỉ biết khi mở từng thẻ). → **[Phát hiện 9, gây phiền] Không có chỗ gom bình luận của cả chuỗi thẻ.** PM theo dõi phải mở từng thẻ (#305, SX #23, LĐ #1…).
- Diễn biến tóm tắt (theo bình luận):
  - L1 09:34: khách vắng lần 2. Hộp "Giao không thành" **không cho đặt 19/12** vì ngày lắp deal còn 14/12. Sale gọi khách, đổi "Ngày lắp hẹn khách" deal #305 14/12 → 19/12 (bên gây trễ: Khách, có lý do). Đội đặt lấy hàng 19/12 được ngay. **Sale ↔ Đội lắp xong L1 trong 3 phút qua bình luận.**
  - L3 09:44: khoan trúng ống nước; **không chụp ảnh → chỉ ghi mức "tại chỗ"** (như vòng 7). Đội thêm ô "Báo khách sự cố" cho Sale. Sale báo khách xong; **ô ở LĐ #1 chỉ có nút "Không cần làm", không có "Xong"**, phải sang tab Công việc của deal để đánh dấu.
  - L2 09:44: cánh số 2 trầy; ghi "tại chỗ + Cần xưởng" (mức Thiếu/sai hàng bắt ảnh). **Không thêm được ô Xưởng** ("không có thẻ cùng công ty"); **không @ được Thử Sản Xuất dù đã thêm vào LĐ #1**. Sale cũng không nhắc được xưởng đúng chỗ: không thấy SX #26/#28 ở mục Sản xuất, trang Dự án #26 không có nút Nhắc.
  - S4 09:48 → 09:51: Sale sửa địa chỉ lắp. Đội lắp nhận **chuông 09:42** "Địa chỉ lắp … đổi … Kiểm lại phí vận chuyển". Lịch lắp tuần và Bảng điều phối đội hiện địa chỉ mới. **Đạt.**
  - **[Phát hiện 10, gây phiền] Thêm người vào thẻ Lắp đặt để @ được thì họ hiện như người đi lắp:** "lịch lắp giờ ghi cả chị (Sale), Kế toán, Xưởng như người đi lắp". Thành viên thẻ vừa là "người được nhắc" vừa là "đội lắp". Muốn trao đổi phải làm sai lịch.
  - L3 Kế toán 09:51: **"GIAO DIỆN KHÔNG CÓ CHỖ" ghi chi phí thợ nước.** "Ghi phát sinh" chỉ có Không phí / Có phí (thu khách) / Giảm tiền, không có "chi phí công ty chịu". Với kế toán, hai ô tiền **mờ** (cần quyền Xem giá trị tiền). Tài chính & Kế toán "Sắp có". Kế toán nhờ quản lý / PM chốt ai chịu.
- 09:56 PM trả lời trong luồng L3 (`@Thử Kế Toán @Tất cả`): ai chịu tiền là **TRÌNH ANH HÙNG**, PM không chốt; đội giữ hoá đơn; nhắc Đội lắp xác nhận lắp lần 2 ngày 22/12 (SX #28). Ở LĐ #1, gõ `@` **chỉ hiện "Tất cả"**, không hiện tên từng người dù thẻ có 4 thành viên (khác #305 và SX #23).
- 09:56 đánh thức Đội lắp ("Có bình luận mới ở Lắp đặt #1, xem chuông"). PM không là thành viên LĐ #1, @Tất cả không tới PM. Đội lắp chỉ trả lời được PM nếu @ được tên PM.
### ~10:00–10:05 (Đội lắp đánh thức PM)

- Chuông PM: "Thử Lắp Đặt nhắc bạn trong [Lắp đặt – Vận chuyển #1] … 09:59" và "Thử Kế Toán nhắc bạn trong [CRM — Kinh doanh #305] … 09:55". **Cả hai tới bằng chuông.** Đội lắp @ được tên PM ở LĐ #1 (PM không là thành viên), trong khi PM gõ @ ở LĐ #1 chỉ thấy "Tất cả". Danh sách @ khác nhau theo người gõ.
- Bấm tin chuông → LĐ #1 mở ở tab Công việc (lần thứ 3), có dải đỏ **"Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút."**
- **LĐ #1, Đội lắp 09:59** (`@Nguyễn Quản Trị @Thử Sale`, trả lời trong luồng L3 nhưng trích tin L3 gốc, không trích tin PM):
  "S2 / lắp lần 2: đội **CHƯA xác nhận được 22/12 trên hệ thống**. Thẻ LĐ #1 chỉ có một ngày lắp (19/12); Bảng điều phối → Đổi lịch #1 đặt lấy hàng 22/12 thì báo 'Ngày lấy hàng sau ngày lắp', nút Lưu tắt. Đơn #28 không có thẻ Lắp đặt riêng. Đội vẫn đi 22/12 nhưng chỉ ghi ngoài hệ thống (ghi chú này). … **Em không mở được deal #305** (đội lắp không có phần CRM, bấm tin chuông / liên kết 'Thẻ #305' không mở), nên bình luận ở deal em không đọc được."
  → **[Phát hiện 11, gần chặn] Lần lắp 2 vẫn không có chỗ trên thẻ Lắp đặt** (vòng 7 C5 chưa đạt). → **Đội lắp cũng không mở được deal dù là thành viên** (như xưởng, phát hiện 7). **Tin chuông dẫn tới thẻ không mở được.**
- **#305 mở mất ~70 giây.** "Ngày lắp hẹn khách" giờ **18/12/2026** (09:37 là 19/12). Chưa biết ai đổi, đối chiếu biên bản Sale / Xưởng (X2 khách giục sớm?).
- **#305, Kế toán 09:55** (`@Nguyễn Quản Trị @Thử Sale`): "là thành viên Tham gia thì kế toán MỞ được thẻ, đọc/viết bình luận, xem tab Phát sinh, nhưng **KHÔNG thấy tiền**: trang Hoá đơn tìm HD-00048 báo 'Chỉ hiện chứng từ của thẻ bạn được xem giá trị tiền'; Công nợ không có #305; thẻ không có khối Báo giá · Hoá đơn; phát sinh S1 không hiện số tiền. Ô 'Thu tiền phát sinh' vẫn ở PM; 'Thêm ô' chỉ có Lịch lắp / Sale – báo khách. Vậy **K1, K2 kế toán KHÔNG làm được**. Nhờ Sale: (a) K1 thử ghi khoản thu đợt 2 thiếu 2 tr…; (b) K2 khách bớt 1 tr … PM: kế toán cần quyền xem tiền của deal (vai Kế toán, K-01) mới làm được việc."
  → Sửa phát hiện ở trên: thành viên deal giúp kế toán **thấy thẻ**, **không** gỡ chặn tiền. **K-01 vẫn chặn K1, K2. TRÌNH ANH HÙNG** (như vòng 7).
### Báo xong

- **Sale xong** (đánh thức PM): S1–S4 + trả lời L1, L2, L3, X2 (X1 / X3 gộp vào S1 / S2); 1 chặn việc (Xưởng / Đội lắp không đọc được bình luận deal, Sale không @ được họ trên deal). Biên bản `sale.md`.
- **Đội lắp xong**: L1–L4 + tham gia S2, S4, X2 (X3 không được @); 2 chặn việc (đội lắp ↔ xưởng không trao đổi được qua bình luận / ô; lần lắp 2 không xếp được). Biên bản `doi-lap.md`.
- **Kế toán xong**: K1–K4 + tham gia S1, S3, L3; 3 chặn việc (C1 không thấy tiền dù là thành viên; C2 ô thu tiền ở PM; **C3 mới: ô "Thu tiền phát sinh" S1 tự Xong khi HD-00048 chưa thu**, PM là người giữ ô đó và **không bấm Xong**). Biên bản `ke-toan.md`.
- **Sale lượt 2 xong**: trả lời thêm K1, K2, K4, S3. Chặn việc nay 2. Chặn mới: **"Giảm tiền" một phần có đảo phát sinh làm đóng mọi ô S1, xưởng dừng cắt tủ trên.** Nhiều khả năng đây là gốc của C3 bên Kế toán (ô thu tiền tự Xong). Khách chỉ bớt 1 tr / 6 tr mà cả phát sinh bị coi như huỷ.
- [Môi trường] Sale báo **máy chủ dev quá tải từ ~10:25**: duyệt đề nghị dời ngày lắp #305 (của Đội lắp) báo "Máy chủ đang bận" 2/2 lần, chưa duyệt được; gửi bình luận mất 20–55 giây. PM cũng gặp từ ~09:52 (#305 mở 18 giây, rồi 70 giây; trang Dự án 30 giây; dải đỏ "Máy chủ đang bận" ở LĐ #1). K3 Sale đã trả lời ở #369.
- Kế toán cập nhật: K3 xong (Sale nhận tin nhưng không thấy HD-00045). **Kế toán được chuông hỏi "Đề nghị đổi hạn chờ bạn duyệt" ngày lắp #305** (không bấm). Người duyệt đổi ngày lắp hẹn khách lại là Kế toán, vì Kế toán là thành viên deal (do PM thêm).
- 10:30 `xuong.md` còn "(đang ghi dần)", sửa lần cuối 10:21. Chờ Xưởng.
- **Xưởng xong**: X2, X3 xong; X1 gộp S1; X4 dựng một phần; tham gia S1, S2, L2. 2 chặn việc (cùng gốc Sale / Đội lắp). Biên bản `xuong.md`.
- PM viết `bao-cao-tong-hop.md`. Vòng 8 đóng.
- Đội lắp cập nhật sau đó: chặn việc thành 3. Ngày lắp riêng của LĐ #1 không ai sửa được, kể cả khi Sale duyệt "Xin dời ngày lắp" của chính đội (thẻ vẫn 19/12, khách hẹn 18/12). PM sửa báo cáo: G5 lên chặn việc, X2 lên chặn việc.
- Hai tin máy khác về PM lúc 09:30: "Bạn có việc mới: Thu tiền phát sinh: Kính có phí — [THỬ-V8-SALE] S1 …" và "Phát sinh cần bạn xử lý …". PM nhận việc tiền mà không phải người thu tiền. Không đánh thức Xưởng / Kế toán (phiên không chạy) → tin #305 cho hai vai này: **không có người nhận**.
