# Vòng 11 — Sale (Thử Sale, `sale.localhost:5174`)

Làm bằng Claude in Chrome, chỉ bấm giao diện. Ngày 10/12/2026, giờ theo máy. Lượt L1.
Máy chủ dev tắt lúc vào (~14:19), PM bật lại ~14:21.

## S1 — Tạo lead trùng khách đã có (cùng SĐT) · L1

**Diễn biến**
1. CRM → Tạo thẻ `[THỬ-V11-S] S1 khách gốc — chị Thử Mười Một`, SĐT 0900000111 → **#418**. Thẻ tự nối " — 0900000111" vào tiêu đề. Khối Khách hàng "Chưa gắn khách".
2. Gắn khách → tìm 0900000111: "Không có khách khớp" → Tạo khách mới (tên + SĐT điền sẵn từ thẻ) → Tạo và gắn.
3. Tạo thẻ thứ hai `[THỬ-V11-S] S1 lead trùng …`, gõ cùng SĐT: hộp tạo **hiện cảnh báo vàng ngay** "Khách này đang có thẻ #418 (Mới, Thử Sale) · Mở thẻ · Vẫn tạo thẻ mới được nếu đây là nhu cầu khác". Cố ý bấm Tạo → **#419**, khối Khách hàng vẫn "Chưa gắn khách" (không tự gắn khách đã có dù SĐT khớp).
4. Thẻ #419 → Thao tác: Báo giá Excel · Sang Deal · Đổi phụ trách · Chuyển công ty · Mất · Xoá thẻ. **Không có "Gộp thẻ"**.
5. Xoá thẻ → hộp "Thẻ bị ẩn khỏi Kanban, danh sách, tìm kiếm và báo cáo; dữ liệu vẫn giữ. Quản trị hệ sinh thái mở lại bằng link và khôi phục được." Lý do bắt buộc; ô tick "Chặn SĐT". Gõ lý do, không tick → Xoá. Kanban **vẫn hiện #419** tới khi tải lại trang.
6. Thử phía khách: Khách hàng → Thêm khách cùng SĐT 0900000111 → **không cảnh báo**, tạo được khách thứ hai. Trang khách mới hiện ô "KHÁCH TRÙNG SĐT 1" và khối "Khách trùng SĐT" có nút "Gộp vào khách này".
7. Mở khách gốc → khối Khách trùng SĐT → tick khách trùng → Gộp vào khách này → hộp "Gộp khách · Không hoàn tác được · thẻ, hội thoại, định danh Facebook/Zalo chuyển sang khách gốc, khách kia bị xoá; ô trống lấy từ khách bị gộp; thẻ của người khác bạn không xem được thì nhờ quản lý" → Gộp 1 khách. Nút quay ~15 giây, hộp đóng, **khách trùng vẫn hiện, không báo gì**. Tải lại: "Không có khách nào khác cùng số điện thoại", khách gốc giữ #418.

**Mức kết cục: Tự sửa.** Thẻ trùng: Sale tự xoá (xoá mềm). Khách trùng: Sale tự gộp.
**Dấu vết:** xoá thẻ bắt buộc lý do, quản trị khôi phục được. Gộp khách: hộp nói rõ không hoàn tác; chưa thấy chỗ xem nhật ký gộp trên trang khách.
**Ai được báo:** không ai (thẻ của chính Sale). Hộp gộp có nhắc "thẻ của người khác … nhờ quản lý".
**Dữ liệu đi kèm:** gộp khách mang theo thẻ, hội thoại, định danh FB/Zalo. Thẻ trùng xoá đi thì bình luận, việc, báo giá trên thẻ đó **không chuyển sang thẻ gốc** (không có gộp thẻ) — lần này thẻ trùng rỗng nên không mất gì.

**Chưa giải được**
- Không có **gộp thẻ**: lead trùng đã có bình luận / việc / báo giá thì phải chép tay sang thẻ gốc rồi xoá — *gây phiền*. Đề xuất: Thao tác → "Gộp vào thẻ #…" (chuyển bình luận, việc, tệp). Giữ như cũ: xoá thẻ trùng như hiện nay.
- Thẻ tạo ra với SĐT trùng khách đã có **không tự gắn khách** đó — *gây phiền*. Đề xuất: cảnh báo vàng thêm nút "Gắn khách này".
- Thêm khách ở trang Khách hàng **không cảnh báo trùng SĐT** trước khi lưu (khác hộp Tạo thẻ) — *nhỏ*, vì sau đó có khối gộp.
- Sau xoá thẻ / gộp khách màn **không tự làm mới**, dễ tưởng chưa ăn và bấm lại — *gây phiền*.
- Ô "Chặn SĐT" trong hộp Xoá thẻ: với thẻ trùng, tick nhầm là chặn luôn SĐT của khách thật — *nhỏ*. Đề xuất: khi SĐT còn ở thẻ khác thì ẩn hoặc cảnh báo ô này.

**Bổ sung (PM hỏi): Sale có tự mở lại thẻ đã xoá không?** — xem cuối biên bản.

## Dựng thẻ cho vai khác · L1
- **#421** `[THỬ-V11-S] Bếp chữ L — anh Thử S` (SĐT 0900000112) — deal của Sale cho S3–S8.
- **#422** `[THỬ-V11-L] Bếp thử đội lắp — anh Thử L` (SĐT 0900000114) — chốt, bàn giao SX cho Phúc Đạt / Tủ bếp, lắp 19/12. Bình luận + đánh thức Xưởng, Đội lắp.
- Dựng deal tốn ~15 phút mỗi cái: Tạo thẻ → Gắn khách (tạo khách mới, **SĐT không tự điền** khi ô tìm trống) → Sang Deal (Tên Deal lại bị thay theo mẫu, phải gõ lại; khu vực chỉ có TP.HCM) → báo giá → đợt TT → lập đơn → chốt (4 việc "Xong" không cần tệp + phiếu khảo sát).
- **Chặn việc (lặp vòng 10):** phiếu khảo sát đòi "Ảnh hiện trạng"; Chrome không chọn được tệp ở ô phiếu. Thử gắn ảnh giả vào *việc* "Hình ảnh thực tế" bằng ô tải tệp của việc: tệp lên việc nhưng **phiếu không tính**, vẫn báo "còn trống Ảnh hiện trạng". PM tạm bỏ bắt buộc ảnh trong mẫu (~14:47). Deal mới sinh việc sau giờ đó (#422) qua được; #421 phải **xoá việc (có lý do) → bấm "Đã Khảo sát" để sinh lại → điền lại phiếu**. Hộp xoá việc cảnh báo đúng: "xoá xong vẫn không chuyển được, hệ thống đòi tạo lại việc này". Lần này phiếu nháp **giữ** giá trị khi mở lại (vòng 10 mất).
- Lời @ trong Bình luận chỉ gợi ý người đã ở trong thẻ (Nguyễn Quản Trị, Thử Kế Toán…), **không @ được Thử Sản Xuất / Thử Lắp Đặt** khi họ chưa là thành viên — *gây phiền*: muốn nhờ xưởng phải ghi tên trơn rồi nhắn ngoài. Đề xuất: @ cho chọn cả người của xưởng / đội lắp đã gắn với deal.

## S3 — Giao nhầm người phụ trách deal · L1
**Diễn biến:** #421 → Thao tác → Đổi phụ trách → hộp "Chuyển người phụ trách" (danh sách 27 người, lẫn nhân viên thật) → chọn Thử Kế Toán → Chuyển: **không đổi**, báo đỏ "Vị trí mới nằm ngoài phạm vi của bạn" — báo lỗi hiện **sau lưng hộp** (hộp vẫn mở, phải đóng hộp mới đọc được). Thử Thử Sản Xuất: cùng lỗi. Huỷ; phụ trách vẫn Thử Sale.
**Mức kết cục: Tự sửa (không nhầm được).** Sale không tự giao deal ra ngoài phạm vi của mình, nên lỗi "giao nhầm" chỉ có thể do quản lý / quản trị gây ra (đã thử 549 ở vòng 10).
**Dấu vết:** lần thử bị chặn không ghi vào Lịch sử. **Ai được báo:** không ai. **Dữ liệu đi kèm:** không đổi.
**Chưa giải được**
- Báo lỗi nằm sau hộp thoại, người dùng tưởng bấm không ăn — *gây phiền*. Đề xuất: hiện lỗi ngay trong hộp.
- Danh sách cho chọn cả người Sale không được giao (kế toán, xưởng, nhân viên thật) rồi mới báo lỗi — *nhỏ*. Đề xuất: chỉ liệt kê người trong phạm vi, hoặc làm mờ người ngoài phạm vi.
- Chưa thử: Sale chuyển cho một Sale khác cùng nhóm (danh sách chỉ có nhân viên thật cùng phòng, không dùng để tránh báo người thật).

## S4 — Báo giá nhầm đơn giá, thiếu hạng mục, đã gửi khách · L1
**Diễn biến**
1. #421 → Báo giá · Hoá đơn → Mở → tìm "tủ" → Tủ bếp dưới (2.600.000/m) → SL 5, **đơn giá gõ nhầm 260.000** → tổng 1.300.000 đ. **Không cảnh báo** giá thấp hơn danh mục 10 lần. Thiếu dòng đá. Lưu dòng hàng → Tạo báo giá → **BG-00033 v1** (Nháp).
2. Mở BG-00033 → Trạng thái: Nháp → **Đã gửi**. Nút "Xoá báo giá nháp" biến mất (chỉ xoá được khi còn nháp).
3. Về thẻ → sửa đơn giá 2.600.000 + Dòng tự nhập "Đá bếp thử" 7.000.000 → tổng 20 tr → Lưu dòng hàng → Tạo báo giá (ghi chú lý do) → **BG-00033 v2** (cùng số, lên phiên bản). v1 vẫn còn nút "→ Lập đơn".
4. Mở v1 → Trạng thái → **Từ chối** → nút Lập đơn của v1 mất.
5. Đợt TT 10 + 10 tr → "→ Lập đơn" trên v2 → **DH-00033**, v2 tự sang "Chấp nhận".
**Mức kết cục: Tự sửa.** Lập lại thành phiên bản v2 cùng số, bản sai đánh "Từ chối".
**Dấu vết:** v1 còn nguyên trong danh sách (tốt). Đổi trạng thái v1 (Đã gửi → Từ chối) **không hỏi lý do**, Lịch sử deal chỉ ghi "Cập nhật giá trị tiền". Ghi chú lý do chỉ có khi Sale tự gõ ở ô Ghi chú lúc tạo v2.
**Ai được báo:** không ai (không có bước gửi khách thật trong hệ thống — "Đã gửi" chỉ là nhãn).
**Dữ liệu đi kèm:** đơn lập từ v2 đúng 20 tr. v1 sai không thành đơn vì đã đánh Từ chối.
**Chưa giải được**
- Báo giá sai đã gửi vẫn để nút "→ Lập đơn" tới khi Sale tự nhớ đánh "Từ chối" — dễ lập đơn từ bản sai — *gây phiền*. Đề xuất: tạo v2 thì tự đánh v1 "Đã thay thế" và ẩn Lập đơn. Giữ như cũ: để Sale tự đánh.
- Không cảnh báo đơn giá lệch xa giá danh mục — *gây phiền*. Đề xuất: cảnh báo vàng khi lệch > 50%.
- Đổi trạng thái báo giá không cần lý do, không vào Lịch sử — *nhỏ*.

## S5 — Bàn giao Sản xuất nhầm xưởng + nhầm loại, xưởng chưa tiếp nhận · L1
**Diễn biến:** #421 (đã chốt, giai đoạn Sản xuất) → Thao tác → Kế hoạch SX & VC/LĐ → Xưởng **Công ty Hucabi**, Phân loại **Cửa** (cố ý sai), tick "Đã kiểm tra" → Bàn giao Sản xuất → "Đã bàn giao". Mở lại Kế hoạch SX & VC/LĐ: khối Sản xuất hiện "#1 … · Công ty Hucabi · Tiếp nhận lệnh · Chờ tiếp nhận" và nút **"Đổi xưởng / loại"** → khung vàng "Xưởng chưa tiếp nhận — đổi được": Xưởng (Giữ / Phúc Đạt / Metalla), Phân loại (Giữ / …), Lý do * → chọn Phúc Đạt + Tủ bếp + lý do → Đổi → "Đã đổi — xưởng và Sale được báo". Thẻ SX thành **#38 · Phúc Đạt · Chờ tiếp nhận**.
**Mức kết cục: Tự sửa** (3 bước, không rời hộp).
**Dấu vết:** lý do bắt buộc. Nhưng **Lịch sử deal không ghi lần đổi** (chỉ có "Sửa ngày lắp, số ngày lắp" lúc bàn giao), Bình luận deal cũng không có dòng tự động. Không biết lý do lưu ở đâu để Sale / PM xem lại.
**Ai được báo:** hộp nói "xưởng và Sale được báo" — chờ Xưởng xác nhận chuông (đã nhờ trong bình luận).
**Dữ liệu đi kèm:** số thẻ SX đổi #1 → #38 (thẻ mới ở xưởng mới). Ngày lắp 19/12, hoàn thiện 17/12 giữ nguyên. Chưa kiểm vật tư (đơn chưa có yêu cầu vật tư).
**Chưa giải được**
- Nút "Đổi xưởng / loại" chỉ nằm trong hộp Kế hoạch SX & VC/LĐ, trên thẻ deal không thấy — phải biết mở lại hộp bàn giao — *gây phiền*. Đề xuất: khối "Ngày lắp hẹn khách" bên trái thêm dòng "Xưởng: … · Đổi".
- Lần đổi không vào Lịch sử deal — *gây phiền* (mất dấu vết khi xưởng cũ hỏi). Đề xuất: ghi "Đổi xưởng Hucabi → Phúc Đạt, loại Cửa → Tủ bếp. Lý do: …".
- Số thẻ SX đổi khi đổi xưởng (#1 → #38): ai đã ghi số cũ sẽ lạc — *nhỏ*.
- Hộp nói "xưởng và Sale được báo" nhưng **chuông Sale không có tin** về lần đổi này (~14:56) — *gây phiền*.

## S6 — Như S5 nhưng xưởng đã tiếp nhận · L1
**Diễn biến:** Xưởng tiếp nhận SX #38 lúc 15:06 (chuông Sale có tin "Công ty Nhôm Kính Phúc Đạt đã tiếp nhận [Sản xuất #38] …", bấm tin mở đúng #421). #421 → Thao tác → Kế hoạch SX & VC/LĐ: khối SX "#38 · Phúc Đạt · Đã tiếp nhận · Thử Sản Xuất", **không còn nút "Đổi xưởng / loại"**, câu nhắc: "Xưởng đã tiếp nhận — giao nhầm thì nhờ phụ trách xưởng bấm 'Đổi xưởng / loại' trên thẻ Sản xuất." Sale ghi bình luận deal (đúng là Metalla), nhờ Thử Sản Xuất làm X2, không được thì PM làm P2; đánh thức Xưởng + PM.
**Kết quả:** 15:31 xưởng đổi được Phúc Đạt → Metalla (chuông Sale: "Xưởng đổi bàn giao Sản xuất … lý do … 1 yêu cầu vật tư chuyển theo thẻ — xưởng mới cần tiếp nhận lại").
**Mức kết cục: Nhờ vai khác** (Xưởng, một bước trên thẻ SX). Câu nhắc "nhờ xưởng" **đúng**.
**Dấu vết:** tin chuông có lý do. **Ai được báo:** Sale có tin. **Dữ liệu đi kèm:** vật tư đi theo (theo tin chuông); SX thành #2 ở Metalla, "Chờ tiếp nhận"; **Lắp đặt #4 vẫn ở Phúc Đạt** (xem S9).
**Chưa giải được**
- Không @ được Thử Sản Xuất trên deal kể cả khi xưởng đã tiếp nhận (ô @ chỉ gợi ý người trong thẻ) — *gây phiền*.
- Bình luận xưởng ghi ở thẻ SX không hiện trên deal; Sale chỉ biết khi có tin nhắn ngoài — *gây phiền*. Đề xuất: deal hiện bình luận của thẻ SX / LĐ con, hoặc đường dẫn "Bình luận ở SX #…".

### S6 — sau 567 (phiên gốc báo đã áp lên dev; phần trên giữ theo hành vi cũ)
- Lần xưởng đổi Phúc Đạt → Metalla lúc 15:31 đã chạy đúng kiểu 567: Sale thấy câu nhắc "nhờ phụ trách xưởng bấm Đổi xưởng / loại", xưởng có nút trên thẻ SX, **Sale nhận tin chuông "Xưởng đổi bàn giao Sản xuất — … → Công ty Metalla — lý do … — 1 yêu cầu vật tư chuyển theo thẻ — xưởng mới cần tiếp nhận lại"** (15:31). Tin X3 (đổi loại, 15:29) cũng tới chuông Sale. Chưa rõ 567 áp trước hay sau 15:31.
- 15:47 nhờ xưởng đổi lại Metalla → Phúc Đạt bằng nút trên thẻ SX: **xưởng Phúc Đạt không làm được** — từ 15:31 mở thẻ SX (nay ở Metalla) chỉ còn "Không có quyền xem bản ghi này" (xưởng kiểm 15:49). Sale thì bị chặn "Thẻ Sản xuất đã có việc xong — nhờ phụ trách / quản lý xưởng đổi trên thẻ SX" (S9).
- **Kẹt vòng:** câu nhắc chỉ Sale tới xưởng, xưởng cũ mất quyền, xưởng mới (Metalla) chưa có người nhận trong vòng thử. **Mức: Chỉ quản trị** cho trường hợp xưởng đổi nhầm sang công ty khác. Đã nhờ PM thử nút trên thẻ SX #2 (15:52). **Kết quả (PM báo):** quản trị bấm "Đổi xưởng / loại" ở khung "chưa tiếp nhận" cũng bị chặn như Sale; PM phải bấm **"Tiếp nhận"** trước (15:53, thành người nhận ở Metalla) rồi mới đổi được → 15:54 "Đã đổi — xưởng và Sale được báo". Thẻ SX **lại là #38** ở Phúc Đạt, "Chưa giao / chờ tiếp nhận", việc Đo đạc vẫn xong, "Đá bếp thử" Chờ mua.
- **Chuông Sale (kiểm 15:55):** có 2 tin 15:53 — "Công ty Metalla đã tiếp nhận [Sản xuất #2] …" và "Xưởng đổi bàn giao Sản xuất — Công ty Metalla → Công ty Nhôm Kính Phúc Đạt — lý do … — [Sản xuất #38] — 1 yêu cầu vật tư chuyển theo thẻ — xưởng mới cần tiếp nhận lại". Tin ghi "Xưởng đổi" dù người bấm là quản trị — *nhỏ*. Đã nhờ Thử Sản Xuất tiếp nhận lại #38 (bình luận 15:56); **xưởng tiếp nhận lại 15:58** — giữ số #38, việc đã xong còn nguyên, vật tư "Đá bếp thử" còn, Lắp đặt #4 vẫn còn (Xưởng báo).
- Cách gỡ phải "tiếp nhận giả" ở xưởng không phải của mình để có quyền đổi — *gây phiền*, để lại dấu "Metalla đã tiếp nhận" sai sự thật trong lịch sử.
- Đề xuất: xưởng vừa đổi đi được "Hoàn tác" trong một khoảng ngắn (vd. tới khi xưởng mới tiếp nhận); hoặc Sale được đổi lại khi thẻ "Chờ tiếp nhận" dù có việc xong mang theo.

## S7 — Nhập nhầm ngày lắp, nhầm đơn vị lắp · L1
**Ngày lắp.** #421 → khối "Ngày lắp hẹn khách" gõ 29/12 → hộp "Dời ngày lắp" hiện trước ảnh hưởng ("SX #38: Hạn cột 17/12 → 26/12, Hoàn thiện 17/12 → 26/12"), bắt buộc **Bên gây trễ** (Khách / Nội bộ / Bên thứ ba) + Lý do → Nội bộ → Đổi. Gõ lại 19/12 → hộp "Lắp sớm hơn" cảnh báo đỏ "ngày lắp mới sớm hơn ngày xưởng hoàn thiện … hỏi xưởng trước khi lưu", hạn trả về 17/12, chỉ đòi Lý do → Đổi. Lịch sử deal ghi cả 2 lần kèm lý do.
- **Mức: Tự sửa.** Hộp nói phụ trách và người tham gia thẻ được báo.
- Gõ nhầm rồi sửa vẫn bị tính **"Dời ngày lắp (nội bộ)"** — số liệu bên gây trễ đếm thêm một lần — *nhỏ*. Đề xuất: lựa chọn "Nhập nhầm, không tính trễ" khi đổi lại trong vài phút.
- Cảnh báo đỏ "lắp sớm hơn hoàn thiện" hiện cả khi đang trả về ngày cũ (hạn xưởng cũng trả về) — *nhỏ*.

**Đơn vị lắp.** Kế hoạch SX & VC/LĐ → Đội lắp chỉ có "Xưởng chọn sau" và "Công ty Nhôm Kính Phúc Đạt" → chọn Phúc Đạt → bắt buộc "Lấy hàng *" → 18/12 → Lưu kế hoạch → "Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo" → **sinh luôn thẻ Lắp đặt #4** (Chờ tiếp nhận, giao 18/12) khi SX chưa xong. Mở lại hộp: **ô Đội lắp biến mất**, chỉ còn Ngày / Giờ lấy hàng; không có nút đổi / huỷ đơn vị lắp.
- **Mức: Bế tắc (phía Sale).** Đã nhờ Đội lắp xem LĐ #4 có trả lại / từ chối được không — chưa có trả lời.
- Chỉ có một đơn vị lắp nên **chưa thử được đổi sang đơn vị khác** (402).
- Đề xuất: khối Lắp đặt có "Đổi đơn vị lắp" như "Đổi xưởng / loại"; chọn đội lắp trong hộp bàn giao nên hỏi lại "Lập thẻ Lắp đặt ngay?" — *gây phiền*.

## S8 — Hoá đơn nhầm số tiền · L1
**Diễn biến**
1. #421 → Báo giá · Hoá đơn → "→ Lập hoá đơn" cạnh DH-00033 → **HD-00056** 20 tr. Số tiền chép từ đơn; nút Lập hoá đơn của đơn biến mất (không lập trùng được).
2. Mở HD-00056: **Huỷ hoá đơn · Sửa hoá đơn · In / Lưu PDF**. Sửa hoá đơn → sửa tự do dòng hàng → cố ý đơn giá đá 70.000.000 → Lưu (lần đầu "Máy chủ đang bận", bấm lại) → hoá đơn **83 tr**, lớn hơn đơn 20 tr, **không cảnh báo**.
3. Huỷ hoá đơn → hộp xác nhận của trình duyệt "Huỷ hoá đơn này?" (**không hỏi lý do**) → OK → nhãn "Huỷ". Bản in không có dấu "ĐÃ HUỶ".
4. Về thẻ: "→ Lập hoá đơn" hiện lại → **HD-00057** 20 tr.
**Mức kết cục: Tự sửa** (sửa thẳng, hoặc huỷ + lập lại).
**Dấu vết:** sửa và huỷ hoá đơn **không vào Lịch sử deal**, không lý do. Hoá đơn huỷ còn trong danh sách, nhãn "Huỷ".
**Ai được báo:** không ai (Kế toán không có tin).
**Dữ liệu đi kèm:** công nợ theo hoá đơn mới đúng 20 tr.
**Chưa giải được**
- Sửa hoá đơn cho tổng vượt đơn hàng không cảnh báo — *gây phiền* (tiền). Đề xuất: cảnh báo khi tổng hoá đơn khác đơn.
- Huỷ hoá đơn dùng hộp `confirm` của trình duyệt, không lý do, không nhật ký, Kế toán không được báo — *gây phiền* (tiền). Đề xuất: hộp có lý do bắt buộc, ghi Lịch sử, báo Kế toán.
- **Ghi chú nội bộ của báo giá v2** ("Lập lại: BG v1 đã gửi khách nhầm đơn giá…") **tự chép sang hoá đơn in cho khách** — *gây phiền*. Đề xuất: tách ghi chú nội bộ và ghi chú in.
- "Nhầm đợt" không có ở hoá đơn (hoá đơn không chia đợt); đợt chỉ chọn lúc ghi khoản thu — xem phần làm hộ Kế toán.

## S2 — Lead nhầm công ty / khu vực · L1
**Diễn biến:** #418 → Thao tác → Chuyển công ty → hộp "Chuyển thẻ sang công ty khác — việc, tệp, bình luận, hội thoại đi theo thẻ" báo **"Không có công ty nào nhận được thẻ này. Cần công ty đó dùng module và bạn có quyền sửa thẻ ở công ty đó."** Khu vực: mọi danh sách chỉ có "TP.Hồ Chí Minh", không tạo được tình huống nhầm khu vực.
**Mức kết cục: Chỉ quản trị.** Đã nhờ PM (bình luận #418, @Nguyễn Quản Trị). PM trả lời 15:50: quản trị có Chuyển công ty, nhưng thẻ CRM **chỉ chọn được "Bếp Vạn Phú Thành"** (Hucabi chưa dùng CRM); phụ trách ở công ty nhận chỉ có "Chưa giao (báo quản lý công ty nhận)"; khách được **chép sang, khách cũ ở lại**; thẻ đã có báo giá / đơn / hoá đơn thì **không chuyển được**. PM không bấm vì sẽ báo quản lý thật của Vạn Phú Thành — #418 ở nguyên Phúc Đạt.
- Hệ quả: deal đã có báo giá mà nhầm công ty thì **bế tắc** (kể cả quản trị) — phải xoá làm lại — *gây phiền*. Chép khách thay vì chuyển sẽ sinh khách trùng ở hai công ty — *nhỏ*.
**Chưa giải được:** nhầm công ty phải chờ quản trị — *gây phiền*; nhầm khu vực chưa thử được trên dev (một khu vực).

## S9 (lượt 2, PM giao) — xưởng đổi nhầm sang Metalla, Sale đưa về Phúc Đạt
**Diễn biến:** #421 → Kế hoạch SX & VC/LĐ: SX "#2 · Công ty Metalla · Tiếp nhận lệnh · **Chờ tiếp nhận**", **nút "Đổi xưởng / loại" hiện lại** cho Sale, khung vàng "Xưởng chưa tiếp nhận — đổi được". Chọn Phúc Đạt + lý do → Đổi → đỏ: **"Thẻ Sản xuất đã có việc xong — nhờ phụ trách / quản lý xưởng đổi trên thẻ Sản xuất."**
**Mức kết cục: Chỉ quản trị** — xưởng Phúc Đạt mất quyền xem thẻ sau khi đổi đi (xem S6 sau 567), Metalla không có người trong vòng thử.
**Dữ liệu đi kèm:** SX ở Metalla về "Chờ tiếp nhận" nhưng mang theo việc đã xong (nên khoá Sale). **Lắp đặt #4 vẫn ở Phúc Đạt** trong khi SX ở Metalla; không ai được báo chỗ lệch.
**Ai được báo:** Sale có tin 15:31 (xưởng đổi). Lần Sale thử bị chặn không sinh tin nào.
**Chưa giải được**
- Khung vàng nói "đổi được" rồi bấm Đổi mới báo không được — *gây phiền*. Đề xuất: kiểm "có việc xong" trước, ẩn nút, hiện câu nhắc ngay.
- Đổi xưởng không kéo theo / không cảnh báo thẻ Lắp đặt đã lập ở xưởng cũ — *chặn việc* khi tới khâu lắp. Đề xuất: đổi xưởng mà đã có LĐ thì hỏi giữ đơn vị lắp cũ hay chuyển.

## Làm hộ Kế toán (K1) — ghi thu nhầm và đảo · L1
Kế toán không có nút ghi thu trên hoá đơn (như vòng 10) nên nhờ Sale bấm, trên HD-00054 (#424) và HD-00055 (#425):
1. Ghi **100 tr** vào Đặt cọc → chặn ngay "Không thu quá số còn nợ 20.000.000 đ". Ghi **15 tr** vào đợt cọc 10 tr → **ghi được** (không chặn vượt đợt).
2. Đảo: nút ↶ trên dòng thu → hộp "Đảo khoản thu — máy ghi một dòng âm, khoản gốc vẫn ở lại sổ; lý do ghi vào nhật ký; người chốt tiền và Sale phụ trách được báo", lý do bắt buộc → dòng gốc gạch "Đã đảo" + dòng âm.
3. Nhầm deal: không có "chuyển khoản thu sang hoá đơn khác", chỉ đảo rồi ghi lại bên đúng. Ghi khoản thứ hai cùng số tiền cùng ngày → hộp hỏi "Deal đã có khoản thu 10.000.000 đ … Vẫn ghi thêm?" (chống trùng — tốt).
4. Nhầm đợt: dòng thu **không hiện đợt**, không có nút đổi đợt → đảo + ghi lại.
- Mỗi lần Ghi / Đảo, form xoá trắng nhưng danh sách và "Đã thu" **không tự làm mới** — phải tải lại — *gây phiền* (dễ ghi hai lần).
- Kết quả: HD-00054 thu đủ 20 tr; HD-00055 thu 10 tr cọc. Đã báo Kế toán ở bình luận #424.

## Thẻ đã xoá: Sale tự mở lại được không (PM hỏi)
Mở đường dẫn cũ của #419 → "Không có quyền xem bản ghi này". Sale không thấy, không khôi phục được; khớp hộp xoá ("Quản trị hệ sinh thái mở lại bằng link và khôi phục được"). **Mức: Chỉ quản trị.**

## Chỗ kẹt phụ khi dựng thẻ (ngoài S1–S9)
- **#425 không chốt được** — *chặn việc*: lần Sang Deal đầu báo "Máy chủ đang bận" nhưng thẻ vẫn ở Lead, và Sale vẫn lập được báo giá / đơn / hoá đơn trên Lead. Sau khi sang Deal, việc bắt buộc "Báo giá" **không tự xong** như các deal khác, đòi "Cần minh chứng · Cần tệp: Excel"; "Ghi kết quả" bị từ chối; tệp .xlsx tải lên việc (ngoài hộp chặn) không được hộp tính. Đề xuất: báo giá đã có trong thẻ thì tự đánh xong việc "Báo giá" bất kể lập lúc nào; hộp chặn cho tải tệp ngay trong hộp. #425 vẫn ở "Deal mới" (HD-00055 vẫn dùng được).
- Máy chủ dev chậm, nhiều lần "Máy chủ đang bận, chưa tải xong". Một lần "Tạo và gắn" khách báo lỗi lặng nhưng khách **vẫn được tạo** mà không gắn vào thẻ (#425) — *gây phiền*: dễ tạo khách trùng.
- Chuông Sale không có tin đổi lịch lấy hàng của Đội lắp (L2, 15:22 / 15:25) dù Sale phụ trách deal #422. Trả lời ở LĐ #3 lần đầu (~15:42) **không lưu** — máy chủ bận, không báo lỗi, chữ nằm lại trong ô; lần gửi lại 15:50 mới lưu — *gây phiền*: người gửi tưởng đã gửi.
- Đội lắp (15:33): không thấy LĐ #4 trong danh sách (không giao cho Thử Lắp Đặt), không mở được deal CRM, chuông không có tin về #421 — nên S7b không có vai nào gỡ trên giao diện.

## Tổng kết (lượt 1 + S9)

| # | Tình huống | Mức |
|---|---|---|
| S1 | Lead trùng SĐT | Tự sửa (xoá thẻ trùng; gộp khách) |
| S1b | Mở lại thẻ đã xoá | Chỉ quản trị |
| S2 | Nhầm công ty / khu vực | Chỉ quản trị (lead chưa có chứng từ); deal đã có báo giá thì bế tắc; khu vực chưa thử được |
| S3 | Giao nhầm phụ trách | Tự sửa (Sale không giao ra ngoài phạm vi được) |
| S4 | Báo giá nhầm, đã gửi | Tự sửa (v2 cùng số, v1 "Từ chối") |
| S5 | Nhầm xưởng / loại, chưa tiếp nhận | Tự sửa |
| S6 | Nhầm xưởng, đã tiếp nhận | Nhờ vai khác (Xưởng) |
| S7a | Nhầm ngày lắp | Tự sửa |
| S7b | Nhầm đơn vị lắp / lập lắp đặt sớm | Bế tắc phía Sale (chờ Đội lắp) |
| S8 | Hoá đơn nhầm số tiền | Tự sửa (sửa, hoặc huỷ + lập lại) |
| S9 | Xưởng đổi nhầm sang công ty khác, đưa về (cả sau 567) | Chỉ quản trị (PM phải "Tiếp nhận" ở Metalla rồi mới đổi về được, 15:54) |

Đếm: **Tự sửa 6** (S1, S3, S4, S5, S7a, S8) · **Nhờ vai khác 1** (S6) · **Chỉ quản trị 3** (S1b, S2, S9) · **Bế tắc 1** (S7b).
Chặn việc ngoài bảng: #425 không chốt được (việc "Báo giá" đòi Excel); S9 lắp đặt lệch xưởng.
