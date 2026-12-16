# Vòng 11 — Biên bản vai Quản đốc xưởng

Tài khoản **Thử Sản Xuất**, công ty Nhôm Kính Phúc Đạt, dev, 10/12/2026, `http://xuong.localhost:5174` (Chrome "Browser 1", tab riêng).
Chỉ bấm, gõ, chọn trên giao diện. Không API, SQL, JavaScript trong trang, không sửa code.
Câu hỏi vòng: làm nhầm thì tự sửa được không, có dấu vết không, ai được báo.

Thẻ của xưởng: SX **#35** `[THỬ-V11-X] Tủ bếp dưới — xưởng tự tạo (X4–X6)` (xưởng tự tạo bằng nút "Tạo thẻ", SĐT 0900000113);
SX **#36** `[THỬ-V11-X] Đơn làm lại NHẦM (X6)` (đơn phát sinh từ #35, đã huỷ).

Khởi động ~14:19: máy chủ dev tắt (5174, 4001 không nghe), PM bật lại ~14:20.

## Bảng kết cục

| # | Tình huống | Mức kết cục | Chỗ kẹt nặng nhất |
|---|---|---|---|
| X1 | Tiếp nhận nhầm thẻ | **Tự sửa** (gián tiếp, sau 567) | Gây phiền: không có "Bỏ tiếp nhận / Trả lại Sale" |
| X2 | Đã nhận, nhầm xưởng | **Tự sửa** sau 567 (trước 567: **Chỉ quản trị**) | Gây phiền: xưởng cũ mất hẳn thẻ, không kiểm được dữ liệu đi theo |
| X3 | Đã nhận, nhầm phân loại | **Tự sửa** (sau 567) | Gây phiền: sửa thẳng trường Phân loại không lý do, không báo Sale |
| X4 | Yêu cầu vật tư nhầm số / trùng | **Tự sửa** (huỷ + tạo lại) | Gây phiền: không sửa được số, không cảnh báo trùng, lý do huỷ không xem lại được |
| X5a | Đánh xong việc nhầm | **Tự sửa** | Nhỏ: bỏ tick không hỏi lý do, không vào Lịch sử |
| X5b | Chuyển nhầm cột (nhảy cóc) | **Tự sửa** | Gây phiền: đi tới không cảnh báo; lùi phải bấm chấm tiến trình |
| X6 | Tạo đơn làm lại nhầm | **Tự sửa** (Huỷ lệnh có lý do, có "Mở lại") | Gây phiền: lần đầu lỗi "máy chủ bận", lệnh không ăn mà không báo rõ |

**Đếm theo mức (lượt 1):** Tự sửa 7/7 tình huống (X1, X2, X3, X4, X5a, X5b, X6) · Nhờ vai khác 0 · Chỉ quản trị 0 sau 567 (X2 trước 567: 1) · Bế tắc 0.
**Chỗ chưa giải được:** chặn việc 0 · gây phiền 10 (thêm "tin không tới" ở mục Sau 567, "không tự đổi ngược" ở X2) · nhỏ 9.
**Đổi ngược X2 (xưởng đổi nhầm sang Metalla):** **Nhờ vai khác** — quản trị đưa về lúc 15:53, xưởng tiếp nhận lại 15:58; xưởng cũ mất quyền xem thẻ nên không tự làm được.

Gây phiền chính:
1. Không có "Bỏ tiếp nhận / Trả lại Sale" (X1).
2. Trường Phân loại sửa thẳng được, không lý do, không báo Sale — lách nút 567 (X3).
3. Đổi xưởng xong, xưởng cũ mất hẳn thẻ và không thấy dữ liệu đi theo (X2).
4. Vật tư: không sửa số tại chỗ, không cảnh báo trùng (X4).
5. Nhảy cóc cột không cảnh báo (X5, lặp vòng 10).
6. Lưu thất bại "máy chủ bận" mà hộp đã đóng, người dùng tưởng xong (X6); hộp Đổi phụ trách không đóng sau khi lưu (X1).

Phối hợp vai khác trong vòng: tiếp nhận SX #37 `[THỬ-V11-L]` và bàn giao Lắp đặt → **Lắp đặt #3** (giao 18/12 08:00, lắp 19/12) cho Đội lắp, 15:02–15:04.
~15:41 Đội lắp nhờ qua SendMessage (không bình luận được ở SX #37: bấm "#37" trên thẻ Lắp đặt chỉ đóng thẻ, Đội lắp không mở được thẻ SX; @Thử Sản Xuất trên #3 không tới chuông xưởng): thẻ #3 bị chặn "xưởng chưa bàn giao". Xưởng bấm chấm **Hoàn thành – đóng gói** trên #37 → nhảy thẳng từ Tiếp nhận lệnh, 4 bước tick xanh, "Kết thúc 10/12/2026", **không cảnh báo** dù vật tư còn "Chờ mua" và cọc "Chưa thu". Sản xuất không có cột tên "Bàn giao Lắp đặt" như Đội lắp gọi.

## Sau 567 — tóm tắt X2, X3 bằng nút "Đổi xưởng / loại" (theo lời nhờ của phiên gốc)

Phần trên ghi theo hành vi cũ giữ nguyên. Nút có ở khối Lệnh sản xuất của thẻ SX nối deal (#37, #38), **không có** trên thẻ xưởng tự tạo (#35). Hiện cả trước và sau khi tiếp nhận.

| Câu hỏi | Kết quả trên #38 |
|---|---|
| Đổi loại có giữ tiếp nhận? | **Giữ.** Sau khi đổi Cửa → Tủ bếp (15:29) vẫn "Đã tiếp nhận · Thử Sản Xuất 15:06", phụ trách giữ |
| Đổi loại có giữ cột? | **Giữ** (Tiếp nhận lệnh). Chưa thử khi thẻ ở cột sau (không có thẻ SX nối deal nào khác để thử mà không phá thẻ của vai khác) |
| Đổi xưởng có bỏ tiếp nhận? | **Có.** Ở Metalla thẻ thành #2, "Chưa tiếp nhận #421", phụ trách "Chưa giao" (PM kiểm) |
| Vật tư có đi theo? | **Có.** "Đá bếp thử · Chờ mua" sang Thu mua Metalla, Phúc Đạt hết dòng (PM kiểm) |
| Việc đã xong? | **Giữ** ("Đo đạc lại" vẫn Xong 1/1) |
| Thẻ Lắp đặt? | **Ở lại Phúc Đạt** (#4) — chưa rõ đúng ý hay không |
| Sale được báo? | Hộp ghi "xưởng và Sale được báo". **Chưa có xác nhận từ phía Sale** cho X2 / X3. Chiều ngược (Sale đổi ở S5) thì xưởng mới **có nhận** tin chuông đủ lý do |
| Lách được không? | **Có:** sửa thẳng trường "Phân loại" ở Thông tin thêm không cần lý do, không báo ai (X3 cách 1) |

**Tin không tới (15:38):** Sale đánh thức 3 lần ("bình luận mới ở deal #421 / #422") và Đội lắp 2 lần ("bình luận mới ở Lắp đặt #3"). Chuông xưởng **không có tin nào** về các bình luận đó (tin mới nhất 15:21). Xưởng không đọc được bình luận deal (lặp vòng 10). Với Lắp đặt #3, chuông có tin 15:19 "Bạn không còn đi Lắp đặt #3 — đã chuyển cho Thử Kế Toán", nên xưởng đã bị đưa ra khỏi thẻ lắp do chính mình bàn giao. **Gây phiền:** lời nhờ giữa Sale / Đội lắp và xưởng chỉ đi được qua SendMessage ngoài hệ thống.

Trùng ý Sale: S6 của Sale nhờ "đúng xưởng là Metalla, xưởng thử Đổi xưởng / loại trên #38" — tin tới sau khi xưởng đã đổi #38 sang Metalla (15:31), nên X2 cũng là phía xưởng của S6.

## X4 — Yêu cầu vật tư nhầm số lượng, rồi tạo trùng (L1, ~14:23–14:25)

1. **Diễn biến.** SX #35 → cột trái "Vật tư cần mua" → **Yêu cầu vật tư** → vật tư ngoài danh mục `[THỬ-V11-X] Ván MDF chống ẩm 17mm`, **60** tấm (cố ý gõ thừa số 0), cần 15/12/2026 → Gửi yêu cầu. Dòng "60 tấm · Chờ mua" hiện.
   Tạo trùng: mở lại Yêu cầu vật tư, cùng tên, 6 tấm → Gửi. **Không cảnh báo trùng**, hai dòng cùng tên đều "Chờ mua".
   Sửa: bấm vào "60 tấm" không có gì xảy ra. Dòng chỉ có một nút thùng rác ("Huỷ yêu cầu …"). Bấm → hiện ô **Lý do huỷ** + nút Huỷ / Thôi → gõ lý do → Huỷ. Dòng 60 tấm gạch ngang, nhãn "Huỷ". Thẻ Kanban đếm "Chờ vật tư 1" (không tính dòng huỷ).
2. **Mức kết cục.** **Tự sửa** (bằng cách huỷ rồi tạo lại; không sửa tại chỗ được).
3. **Dấu vết.** Có lý do lúc huỷ, nhưng **không xem lại được**: nhãn "Huỷ" không hiện lý do, rê chuột không có gì. Tab Lịch sử của thẻ **không ghi** cả lúc tạo yêu cầu lẫn lúc huỷ (chỉ "Tạo bản ghi").
4. **Ai được báo.** Dưới form ghi "Người mua hàng của công ty được báo; bạn được báo khi đặt mua và khi vật tư về". Xưởng không thấy được kế toán có nhận tin huỷ không (cần K đối chiếu).
5. **Dữ liệu đi kèm.** Đếm "Chờ vật tư" trên Kanban đúng (bỏ dòng huỷ).
6. **Chưa giải được.**
   - **Gây phiền:** không sửa số lượng / ngày cần tại chỗ; phải huỷ rồi tạo lại (2 thao tác, sinh thêm dòng gạch).
   - **Gây phiền:** không cảnh báo khi tạo dòng trùng tên trên cùng thẻ; dễ mua gấp đôi.
   - **Nhỏ:** lý do huỷ không hiện lại ở đâu trên thẻ; Lịch sử thẻ không ghi vật tư.
   - **Chưa thử được:** huỷ khi kế toán đã "Đặt mua" (cần K đặt trước). Ghi để lượt 2 nếu PM muốn.
7. **Đề xuất.** Cho sửa số lượng / ngày cần khi còn "Chờ mua"; khi gửi dòng trùng tên thì hỏi lại một câu. Giữ như cũ: chỉ huỷ + tạo lại.

## X5 — Đánh xong việc nhầm; chuyển nhầm cột (L1, ~14:25–14:28)

1. **Diễn biến.**
   - Việc: tab Công việc → thêm việc `[THỬ-V11-X] Cắt ván tủ dưới` → tick ô vuông. Mất ~8 giây (có vòng xoay) mới hiện gạch ngang, "Xong 10/12/2026 · Thử Sản Xuất", 100%. Bỏ tick → ~8 giây sau về 0/1, hiện lại "+ Đặt hạn".
   - Cột: bấm chấm **Gia công** (bước 3) trên thanh tiến trình. Thẻ sang Gia công **không hỏi gì**, bước 1–2 tick xanh như đã xong, dù việc giai đoạn 1 còn 0/1 và vật tư còn "Chờ mua". Lùi: bấm chấm **Tiếp nhận lệnh** → hộp "Lý do lùi về giai đoạn…" (bắt buộc, "ghi vào dòng thời gian") → gõ lý do → Xác nhận chuyển. Mất ~12 giây mới về.
2. **Mức kết cục.** **Tự sửa** cả hai.
3. **Dấu vết.** Lịch sử (3): "Chuyển Tiếp nhận lệnh → Gia công" và "Chuyển Gia công → Tiếp nhận lệnh · Lý do: …". **Tick / bỏ tick việc không vào Lịch sử**; dòng việc chỉ hiện người + ngày xong khi đang tick.
4. **Ai được báo.** Không thấy báo ai (thẻ xưởng tự tạo, không có Sale).
5. **Dữ liệu đi kèm.** Sau khi lùi, thanh tiến trình vẫn ghi ngày "10/12/2026" dưới bước Gia công (dấu bước đã đi qua), không còn tick.
6. **Chưa giải được.**
   - **Gây phiền (lặp vòng 10):** đi tới nhảy cóc không cảnh báo (việc chưa xong, vật tư chưa về), lùi thì đòi lý do. Nhảy cóc tick xanh các bước bỏ qua.
   - **Nhỏ:** bỏ tick việc không hỏi lý do và không ghi Lịch sử: ai đó bỏ tick việc đã xong thì không ai biết.
   - **Nhỏ:** tick việc và chuyển cột chậm 8–12 giây, không có chữ báo đang lưu (chỉ vòng xoay nhỏ).
7. **Đề xuất.** Đi tới bỏ qua bước hoặc còn việc / vật tư mở: hỏi lại một câu. Ghi tick / bỏ tick việc vào Lịch sử. Giữ như cũ: không hỏi.

## X6 — Tạo đơn làm lại nhầm, rồi huỷ (L1, ~14:26–14:31)

1. **Diễn biến.** SX #35 → **Thao tác** (7 nút: Đơn phát sinh, Đổi phụ trách, Lịch hẹn, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ; **không có** "Đổi xưởng / loại") → **Đơn phát sinh** → hộp "Tạo đơn phát sinh" (tên mặc định "Phát sinh — …") → đổi tên `[THỬ-V11-X] Đơn làm lại NHẦM (X6)`, ghi chú → Tạo đơn phát sinh. ~13 giây sau mở thẻ mới **#36**, "Chưa tiếp nhận #35", có nút Tiếp nhận, dòng "Đơn gốc (Phát sinh): #35".
   Bấm **Tiếp nhận** (~14 giây) → "Đã tiếp nhận · Thử Sản Xuất 14:27". **Không có nút bỏ tiếp nhận** (tìm khắp thẻ và menu Thao tác).
   Huỷ: Thao tác → **Huỷ lệnh** → hộp "Lý do chuyển sang 'Huỷ lệnh'" (bắt buộc) → gõ lý do → Xác nhận chuyển. Lần 1: chờ ~20 giây, hiện băng đỏ **"Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút."**; tải lại trang thì thẻ **vẫn ở Tiếp nhận lệnh** (lệnh huỷ không ăn). Lần 2 làm lại: được. Đầu thẻ: nhãn "Huỷ lệnh", "Kết thúc 10/12/2026", dòng "Lý do thua / huỷ: Tạo nhầm đơn làm lại, không cần làm", nút **"Mở lại"**; tiến trình ghi "Đã dừng ở 'Huỷ lệnh'". Thao tác còn 4 nút.
2. **Mức kết cục.** **Tự sửa.** Huỷ nhầm cũng có đường lui ("Mở lại").
3. **Dấu vết.** Có: lý do hiện ngay đầu thẻ, Lịch sử (3).
4. **Ai được báo.** Không thấy báo ai (đơn xưởng tự tạo, không gắn deal).
5. **Dữ liệu đi kèm.** Đơn làm lại không có hạng mục, không tiền (giống vòng 10), nên huỷ không kéo theo gì.
6. **Chưa giải được.**
   - **Gây phiền:** lần huỷ đầu thất bại vì "máy chủ bận" mà hộp đã đóng; người dùng tưởng đã huỷ. Lời báo không nói "chưa lưu".
   - **Nhỏ:** chữ "Lý do thua / huỷ" dùng chữ "thua" (của CRM) trên thẻ Sản xuất.
   - **Nhỏ:** không có "bỏ tiếp nhận" — xem thêm X1.
7. **Đề xuất.** Lưu thất bại thì giữ hộp mở và nói rõ "chưa huỷ, bấm lại". Thẻ SX ghi "Lý do huỷ". Giữ như cũ: chỉ băng đỏ chung.

## X1 — Tiếp nhận nhầm thẻ không phải của xưởng mình (L1, ~15:01–15:09)

Thẻ: SX **#38** `[THỬ-V11-S] Bếp chữ L — anh Thử S` (deal #421, Sale đã đổi Hucabi → Phúc Đạt ở S5). Coi như "thẻ không phải của mình" để thử đường lui.

1. **Diễn biến.**
   - Nhận tin: chuông có nhóm "Xưởng cần xử lý (17)", #38 và #37 ở đầu ("Chưa tiếp nhận lệnh · chưa giao"). Phần Thông báo có tin 14:55 **"Sale đổi bàn giao Sản xuất — Công ty Hucabi → Công ty Nhôm Kính Phúc Đạt — phân loại Tủ bếp — lý do: … — 1 yêu cầu vật tư chuyển theo thẻ"**. Tin S5 tới đúng xưởng mới.
   - Trước khi nhận: Lịch sử #38 có dòng "Thử Sale 14:55 Sửa thông tin khác… Lý do: Đổi bàn giao Sản xuất: … Sale chọn nhầm xưởng Hucabi và loại Cửa…". **Dấu vết lần đổi S5 có trên thẻ SX** (Sale ghi là Lịch sử deal không có).
   - Bấm **Tiếp nhận** (~20 giây) → "Đã tiếp nhận · Thử Sản Xuất 15:06", phụ trách = Thử Sản Xuất, nút **"Đổi xưởng / loại"** hiện ngay dưới (mới của 567).
   - Tìm đường lui: menu Thao tác (7 nút: Đơn phát sinh, Đổi phụ trách, Lịch hẹn, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ). **Không có "Bỏ tiếp nhận" hay "Trả lại Sale".**
   - Thử Đổi phụ trách → "— Chưa giao —" → Chuyển: phụ trách thành "Chưa giao" nhưng dòng **"Đã tiếp nhận · Thử Sản Xuất 15:06" vẫn giữ**. Trả lại phụ trách cho mình: lưu được (Lịch sử ghi) nhưng **hộp không tự đóng**, nút Chuyển xám mãi, phải bấm Huỷ mới thấy đã lưu.
   - Trên thẻ tự tạo #36 (X6) cũng không có bỏ tiếp nhận.
2. **Mức kết cục.** **Tự sửa (sau 567), gián tiếp.** Không có nút bỏ tiếp nhận. Nếu thẻ thuộc xưởng khác: dùng **"Đổi xưởng / loại"** (X2) đẩy sang đúng xưởng; nếu thẻ thuộc đúng xưởng nhưng nhận nhầm người: Đổi phụ trách. Không có cách trả thẻ về "chờ tiếp nhận" cho Sale.
3. **Dấu vết.** Tiếp nhận vào Lịch sử ("Sửa người tiếp nhận, thời điểm tiếp nhận; Phụ trách: chưa giao → Thử Sản Xuất"). Đổi phụ trách vào Lịch sử, **không hỏi lý do**.
4. **Ai được báo.** Không thấy tin nào gửi Sale khi xưởng tiếp nhận (Sale phải mở thẻ mới biết). Chưa kiểm phía Sale.
5. **Dữ liệu đi kèm.** Tiếp nhận không đổi vật tư (Đá bếp thử 1 cái · Chờ mua) hay hạng mục (Tủ bếp dưới 5 m, Đá bếp thử 1 cái).
6. **Chưa giải được.**
   - **Gây phiền:** không có "Bỏ tiếp nhận / Trả lại Sale". Nhận nhầm thì thẻ đứng "Đã tiếp nhận" mãi, kể cả khi bỏ phụ trách.
   - **Gây phiền:** hộp Đổi phụ trách không đóng sau khi lưu (người dùng sẽ bấm lại). Băng đỏ "Máy chủ đang bận" hiện 3 lần trong 10 phút ở thẻ #36, #38.
   - **Nhỏ:** thẻ SX từ deal có 0 thành viên ngoài xưởng: bình luận không @ được Sale; nội dung bình luận vừa gửi không hiện, chỉ tăng số đếm (lặp vòng 9–10).
7. **Đề xuất.** Thêm "Trả lại Sale" khi thẻ còn ở cột đầu, chưa có việc xong: xoá người tiếp nhận, có lý do, báo Sale. Giữ như cũ: xưởng dùng Đổi xưởng / loại hoặc nhờ Sale.
8. **Trao đổi.** Viết bình luận #38 (gửi Thử Sale, chữ trơn) 15:09 + SendMessage Sale nhờ làm S6.

## X3 — Đã tiếp nhận, Sale báo nhầm phân loại (L1, ~15:27–15:30, **sau 567**)

Thẻ SX #38 (đã tiếp nhận 15:06). Lúc thử, #38 đã có **Lắp đặt #4** (lấy hàng 18/12, chờ nhận) do Sale tạo ở S7. Sale không làm S6 trên thẻ này trước X3 (đợi ~25 phút, Sale đã sang S7).

1. **Diễn biến.**
   - **Cách 1 — sửa thẳng trường:** cột trái → Thông tin thêm → **Sửa** → ô Phân loại (Tủ bếp / Cửa / Cánh kính / Khác) → Cửa → Xong. Lưu ngay (~10 giây). **Không hỏi lý do.**
   - **Cách 2 — nút 567:** Lệnh sản xuất → **Đổi xưởng / loại** → khung vàng "Đổi xưởng thì xưởng mới phải tiếp nhận lại; việc đã xong giữ lại" → Xưởng: Giữ, Phân loại: Tủ bếp, Lý do* → Đổi → dòng xanh **"Đã đổi — xưởng và Sale được báo."**
2. **Mức kết cục.** **Tự sửa** (sau 567). Cả hai cách đều do xưởng làm, 1 bước.
3. **Dấu vết.** Cách 1: Lịch sử chỉ ghi "Sửa trường thông tin" — **không ghi Tủ bếp → Cửa, không lý do**. Cách 2: Lịch sử ghi "Sửa trường thông tin · Lý do: Đổi bàn giao Sản xuất: …" — có lý do, **vẫn không ghi loại cũ → mới**.
4. **Ai được báo.** Cách 2 nói "xưởng và Sale được báo"; chuông xưởng không có tin (xưởng là người làm). **Phía Sale chưa xác nhận** (cần Sale xem chuông). Cách 1 không báo ai — đây là đường "lách" 567: sửa loại không lý do, Sale không biết.
5. **Dữ liệu đi kèm.**
   - Cột: không đổi (Tiếp nhận lệnh) — Sản xuất Phúc Đạt dùng một quy trình chung cho mọi loại.
   - Bộ việc: **không kiểm được** — "Bộ nhiệm vụ" của Sản xuất Phúc Đạt báo "Chưa có bộ" cho mọi loại; thẻ trước và sau đều 0 việc.
   - Thẻ Lắp đặt #4: dòng trên thẻ SX không đổi gì; không thấy được loại của thẻ Lắp đặt từ phía xưởng (cần Đội lắp kiểm).
   - Hạng mục (Tủ bếp dưới 5 m, Đá bếp thử) và vật tư (Đá bếp thử · Chờ mua) giữ nguyên.
   - Tên thẻ vẫn "Bếp chữ L" khi loại là Cửa — không có gì nhắc lệch.
6. **Chưa giải được.**
   - **Gây phiền:** trường Phân loại sửa thẳng được, không lý do, không báo Sale, Lịch sử không ghi giá trị — đi vòng qua nút 567. Đề xuất: khoá trường Phân loại trên thẻ SX nối deal, chỉ đổi qua "Đổi xưởng / loại"; hoặc giữ như cũ nhưng hỏi lý do và báo Sale.
   - **Nhỏ:** Lịch sử ghi "Sửa trường thông tin" mà không nói trường nào, cũ → mới.
7. **Đề xuất.** Lịch sử ghi "Phân loại: Cửa → Tủ bếp". Giữ như cũ: chỉ ghi lý do.

## X2 — Đã tiếp nhận, Sale báo nhầm xưởng (L1, ~15:30–15:33, **sau 567**)

1. **Diễn biến.**
   - Trước 567 (thử ~14:31 trên #35 tự tạo): menu Thao tác có "Đặt xưởng khác" = **tách một phần đơn** sang xưởng khác thành thẻ mới (không phải chuyển); "Chuyển công ty" báo "Không có công ty nào nhận được thẻ này… cần quyền sửa thẻ ở công ty đó" → xưởng không tự chuyển được. Khớp điều phiên gốc đã biết.
   - Sau 567 trên #38: thêm việc `[THỬ-V11-X] Đo đạc lại tại xưởng` và đánh **xong** (để kiểm "việc đã xong giữ lại"). Lệnh sản xuất → **Đổi xưởng / loại** → Xưởng: Công ty Metalla (chọn được Hucabi / Metalla), Phân loại: Giữ, Lý do* → Đổi → "Đã đổi — xưởng và Sale được báo." cùng băng đỏ **"Không có quyền xem bản ghi này"** (khung thẻ cũ vẫn hiện tới khi đóng). Kanban: lệnh đang mở 26 → 25, #38 biến khỏi Tiếp nhận lệnh. Tải lại đường dẫn thẻ: chỉ còn "Không có quyền xem bản ghi này".
   - PM (P2) đã thử "Chuyển công ty" #38 bằng quản trị trước đó: **bị chặn** (567), chỉ sang nút "Đổi xưởng / loại".
2. **Mức kết cục.** **Tự sửa** (sau 567), 1 bước, có lý do. Trước 567: **Chỉ quản trị** (và quản trị chuyển thì dữ liệu lệch, theo phiên gốc).
3. **Dấu vết.** Lý do bắt buộc. Xưởng cũ **không còn xem được thẻ** nên không tự kiểm Lịch sử sau khi đổi.
4. **Ai được báo.** Hộp nói "xưởng và Sale được báo". Phía Metalla / Sale: chưa ai xác nhận.
5. **Dữ liệu đi kèm — xưởng cũ không kiểm được, PM kiểm hộ 15:33–15:37** (`ghi-chu-pm.md`): thẻ thành **#2 ở Metalla** (cùng đường dẫn); **tiếp nhận reset** ("Chưa tiếp nhận #421" + nút Tiếp nhận), phụ trách "Chưa giao", 0 thành viên; việc "Đo đạc lại" **vẫn Xong** (1/1); vật tư "Đá bếp thử" **đi theo** (Thu mua Metalla có, Phúc Đạt hết); Lịch sử 15:31 có lý do X2. **Lắp đặt #4 ở lại Phúc Đạt** (thẻ SX ghi "Lắp đặt: #4 … Phúc Đạt · Tiếp nhận"). Chưa rõ ai ở Metalla được báo (không có tài khoản thử ở Metalla).
6. **Chưa giải được.**
   - **Gây phiền:** sau khi đổi, xưởng cũ mất hẳn thẻ, không còn dòng nào "đã chuyển sang Metalla lúc…, lý do…" ở phía mình để tra khi Sale hay khách hỏi. Đề xuất: Kanban xưởng cũ giữ một dòng mờ "Đã chuyển sang <xưởng> · lý do" trong mục đã kết thúc. Giữ như cũ: mất thẻ.
   - **Nhỏ:** băng "Không có quyền xem bản ghi này" hiện như lỗi ngay sau một thao tác thành công; nên đóng thẻ và báo "Thẻ đã sang Metalla".
   - **Cần lưu ý:** đổi xưởng khi đã có thẻ Lắp đặt (#4) — chưa rõ Lắp đặt đi theo hay ở lại Phúc Đạt.
   - **Gây phiền — đổi nhầm thì xưởng không tự đổi ngược:** ~15:48 Sale nhờ xưởng bấm "Đổi xưởng / loại" đưa #2 Metalla về Phúc Đạt. Xưởng mở lại đường dẫn thẻ lúc 15:49: vẫn "Không có quyền xem bản ghi này". Ai đổi ngược được thì phải là vai khác: Sale (nút trong Kế hoạch SX & VC/LĐ, vì thẻ ở Metalla "Chưa tiếp nhận"), người của Metalla, hoặc quản trị. Đã trả lời Sale như vậy. Đề xuất: sau khi đổi, xưởng cũ có "Hoàn tác" trong vài phút. Giữ như cũ: nhờ Sale.
   - **Kết quả đổi ngược (15:53–15:58):** quản trị đưa thẻ về Phúc Đạt. Chuông xưởng có tin 15:53 "Xưởng đổi bàn giao Sản xuất — Công ty Metalla → Công ty Nhôm Kính Phúc Đạt — lý do: … quản trị đưa về Phúc Đạt — [Sản xuất #38] — 1 yêu cầu vật tư chuyển theo thẻ — xưởng mới cần tiếp nhận lại". Tin ghi "Xưởng đổi" dù người bấm là quản trị (**nhỏ**). Thẻ về **giữ số #38**, "Chưa tiếp nhận", phụ trách "Chưa giao", 0 thành viên; việc "Đo đạc lại" vẫn Xong 1/1; vật tư Đá bếp thử quay về; Lắp đặt #4 vẫn gắn; loại Tủ bếp; bình luận cũ còn (1); Lịch sử 13 → 14. Xưởng bấm Tiếp nhận: lần 1 khung thẻ tự đóng, không ăn; lần 2 được, "Đã tiếp nhận · Thử Sản Xuất 15:58". **Mức đổi ngược: Nhờ vai khác (quản trị), 1 bước + xưởng tiếp nhận lại.**
7. **Trao đổi.** Báo PM để PM xem #38 ở Metalla và nhờ Sale đổi về Phúc Đạt nếu còn cần thẻ.
