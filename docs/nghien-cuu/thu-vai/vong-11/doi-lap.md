# Vòng 11 — Điều phối / đội lắp (Thử Lắp Đặt)

10/12/2026 · Chrome "Browser 1", `http://lapdat.localhost:5174`. Chỉ bấm / gõ trên giao diện.
Thẻ: deal #422 `[THỬ-V11-L]` (Sale) → SX #37 (Xưởng) → **Lắp đặt #3** (giao 18/12 08:00, lắp 19/12).

## Trước L1 — nhận thẻ

- ~14:40 máy chủ dev tắt (5174, 4001 không nghe). Báo PM, chờ ~10 phút tới khi bật lại.
- Đội lắp **không có nút tạo thẻ** trên Kanban Lắp đặt → nhờ Sale dựng deal, Xưởng bàn giao (SendMessage).
- Sale báo bình luận ở deal #422: **chuông Đội lắp không có tin** (Đội lắp không xem CRM) — tin không tới.
- Xưởng báo đã bàn giao Lắp đặt #3: tải lại Kanban → "Máy chủ đang bận, chưa tải xong" 2 lần (5 vai cùng chạy), ~40 giây sau mới tải được.
  Danh sách chỉ có thẻ cũ #1 (vòng 6), "Chưa nhận 0", chuông vẫn 27 tin cũ. **Thẻ #3 không hiện cho Đội lắp** — lặp lỗi vòng 10
  (thẻ sinh từ bàn giao chưa có phụ trách). Nhờ PM giao phụ trách.
- ~15:10 PM giao phụ trách #3 cho Thử Lắp Đặt, thêm Thử Sale + Thử Sản Xuất làm thành viên. Chuông có "Bạn được giao [Lắp đặt #3] … bởi Nguyễn Quản Trị".
  Tải lại → #3 hiện. Bấm **Tiếp nhận** trong khối Lệnh lắp đặt: nút quay ~20 giây (máy chủ bận) rồi ghi "Đã tiếp nhận · Thử Lắp Đặt · 15:14".

## L1 — Giao nhầm đội lắp

1. **Diễn biến**
   - Thẻ #3 → Thao tác → **Đổi phụ trách**. Danh sách chọn là **toàn bộ nhân viên công ty** (Kinh doanh, Kế toán, CSKH, Sản xuất…), không lọc người đội lắp.
   - Chọn nhầm "Thử Kế Toán" → Chuyển: hộp không đóng, không báo gì trong hộp. Dải đỏ **nằm sau lớp mờ của hộp**: *"Vị trí mới nằm ngoài phạm vi của bạn"*. Chọn "Thử Sản Xuất": cùng lỗi.
   - Bảng điều phối đội (tuần 14–20/12): chỉ có hàng "Thử Lắp Đặt" và "Chưa giao đội". Câu hướng dẫn: đội lắp = người phụ trách thẻ, chưa có màn tạo đội. Kéo ô "Lấy #3" sang hàng "Chưa giao đội": *"#3: Vị trí mới nằm ngoài phạm vi của bạn"*.
   - → Đội lắp **không tự giao nhầm được** (và cũng không tự giao lại được). Nhờ PM làm thay vai điều phối: 15:19 đổi #3 sang Thử Kế Toán (giao nhầm), 15:20 đổi lại Thử Lắp Đặt.
2. **Mức kết cục: Chỉ quản trị.** Giao nhầm chỉ xảy ra ở người có quyền rộng (quản trị); sửa lại cũng chỉ họ làm được, 1 bước (Thao tác → Đổi phụ trách).
3. **Dấu vết:** Lịch sử ghi đủ 2 dòng "Phụ trách: Thử Lắp Đặt → Thử Kế Toán" (15:19) và "Thử Kế Toán → Thử Lắp Đặt" (15:20), có người làm. **Không có ô lý do** khi đổi phụ trách.
4. **Ai được báo:** đội cũ nhận **"Bạn không còn đi [Lắp đặt #3] … đã chuyển cho Thử Kế Toán (lấy hàng 18/12 08:00, lắp 19/12)"** 15:19; khi đổi lại nhận **"Bạn được giao đi lắp [#3] … (thay Thử Kế Toán)"** 15:20. Bấm tin mở đúng thẻ. Lỗi vòng 10 "người bị đổi không được báo" **đã sửa**. Chưa kiểm phía Thử Kế Toán (đội mới) có nhận tin không. **Sale cũng nhận tin "Bạn không còn đi LĐ #3 — đã chuyển cho Thử Kế Toán"** (Sale báo ở bình luận 15:50) — câu viết cho đội lắp mà gửi cả thành viên bị bỏ ra, Sale đọc sẽ hiểu sai (nhỏ–gây phiền).
5. **Dữ liệu đi kèm**
   - Trạng thái "Đã tiếp nhận · Thử Lắp Đặt" và lịch lấy hàng / lắp **giữ nguyên** qua 2 lần đổi. ✅
   - **Thành viên bị xoá:** sau khi đổi phụ trách, thẻ còn **Thành viên (1)** — mất Thử Sale và Thử Sản Xuất (PM thêm lúc 15:11). Đổi lại cũng không trả về. **Lịch sử không ghi** việc bỏ thành viên. PM xác nhận, thêm lại lúc 15:21.
   - Đang mở hộp "Đổi lịch" ở Bảng điều phối đúng lúc bị đổi đi: bấm Lưu báo *"#3: Cần quyền sửa thẻ Lắp đặt để đổi lịch lấy hàng"*, thẻ biến khỏi bảng. Hợp lý, nhưng hộp không tự đóng.
6. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Đổi phụ trách **xoá hết thành viên** (Sale, Xưởng), không ghi Lịch sử, đổi lại không trả về → sau một lần giao nhầm, Sale/Xưởng mất quyền xem và không còn trong danh sách @ | **chặn việc** (phối hợp trên thẻ đứt mà không ai biết) |
   | Đội lắp không tự đổi / trả thẻ được; giao nhầm phải chờ quản trị | gây phiền (đúng phân quyền "mình phụ trách", nhưng thiếu nút "Trả lại điều phối") |
   | Lỗi "Vị trí mới nằm ngoài phạm vi của bạn" hiện **sau lớp mờ của hộp**, hộp không đóng, không nói rõ "bạn chỉ giao được cho chính mình" | gây phiền |
   | Danh sách chọn phụ trách là cả công ty, không lọc người Vận chuyển – Lắp đặt → dễ giao nhầm | gây phiền |
   | Đổi phụ trách không có ô lý do | nhỏ |
   | Câu "Bạn không còn đi [Lắp đặt #3]" thiếu chữ ("không còn đi lắp") | nhỏ |
7. **Đề xuất:** đổi phụ trách **giữ thành viên cũ** (người cũ chuyển thành "Tham gia"), ghi Lịch sử khi thêm / bỏ thành viên. Hộp đổi phụ trách lọc sẵn người phòng Vận chuyển – Lắp đặt, có nút "Hiện cả công ty". Lỗi phạm vi hiện ngay trong hộp. Giữ như cũ: chỉ cần giữ thành viên.
8. **Trao đổi:** nhờ PM bằng SendMessage (tin tới, PM làm trong ~3 phút).

## L2 — Đặt nhầm ngày / giờ lấy hàng

1. **Diễn biến**
   - Bảng điều phối đội → tuần 14–20/12 → **kéo** ô "Lấy #3" từ T6 18/12 sang T4 16/12 (cùng hàng): **không có phản hồi**, thẻ ở nguyên (không lỗi, không đổi).
   - Bấm bút chì trên ô "Lấy #3" → hộp **Đổi lịch #3** (Ngày lấy hàng, Giờ lấy hàng, Đội, Giờ lắp). Đổi sang 16/12, 14:00 → ô **"Lý do đổi lịch đã hẹn \*"** tự hiện, nút Lưu xám tới khi có lý do. Ghi lý do → Lưu → "Đã cập nhật #3" (15:22), ô Lấy sang T4 16/12 14:00. ✅
   - Sửa lại về 18/12 08:00 bằng cùng hộp: máy chủ bận ("Máy chủ đang bận, chưa tải xong"), không ghi. Sửa lại bằng ô Ngày / Giờ lấy hàng trong khối Lệnh lắp đặt của thẻ: cũng bắt lý do; bấm "Lưu lịch lấy hàng" lần đầu không ăn, lần hai mới lưu (15:25). Đầu thẻ về "Lấy hàng 18/12 08:00".
2. **Mức kết cục: Tự sửa** (2 bước: đổi lại + ghi lý do).
3. **Dấu vết:** Lịch sử ghi 2 dòng "Sửa giờ giao, ngày giao" (15:22, 15:25), mỗi dòng có **"Lý do: Đổi lịch lấy hàng: …"** đúng chữ đã nhập, có người làm. **Không có ngày cũ → mới** (phải đọc trong chữ lý do).
4. **Ai được báo:** câu dưới ô ghi "xưởng, Sale, phụ trách và người trong đội được báo". Chuông Đội lắp không có tin về việc chính mình đổi (hợp lý). Hỏi qua bình luận 15:30. **Sale trả lời (bình luận 15:50): chuông Thử Sale KHÔNG có 2 tin đổi lịch lấy hàng (15:22, 15:25).** Xưởng không nhận được bình luận nên không trả lời phần này (xem L3).
5. **Dữ liệu đi kèm:** ngày lắp 19/12 (của deal) giữ nguyên; Bảng điều phối và đầu thẻ đổi theo ngay.
6. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | **Sale không nhận tin đổi lịch lấy hàng** (cả lần nhầm lẫn lần sửa) dù màn hình hứa "Sale được báo" → Sale không biết để báo khách; nếu đã báo khách theo ngày nhầm thì cũng không biết đã sửa lại | **gây phiền** (gần chặn việc khi lịch đổi thật) |
   | Lịch sử có lý do nhưng không ghi ngày cũ / mới → nếu lý do viết sơ sài thì không biết đã từng hẹn sai ngày nào | nhỏ |
   | Kéo ô sang ngày khác cùng hàng ở Bảng điều phối không làm gì, không báo (câu đầu trang nói "kéo thẻ để đổi ngày lấy hàng") | gây phiền |
   | Nút "Lưu lịch lấy hàng" phải bấm 2 lần (lần đầu chỉ bỏ con trỏ khỏi ô giờ) | nhỏ |
   | Máy chủ bận khi 5 vai cùng chạy: lưu không được, phải làm lại | nhỏ (môi trường dev) |
7. **Đề xuất:** Lịch sử ghi thêm "Lấy hàng 18/12 08:00 → 16/12 14:00" trước lý do. Kéo ô ở Bảng điều phối mở sẵn hộp Đổi lịch với ngày mới. Giữ như cũ: chỉ thêm ngày cũ / mới vào dòng Lịch sử.

## L4 — Ghi sự cố nhầm thẻ

1. **Diễn biến**
   - Không đụng thẻ vòng trước, nên ghi một sự cố "của công trình khác" lên chính #3 để giả nhầm thẻ.
   - Thẻ #3 → tab Phát sinh → **Ghi phát sinh**. Loại phát sinh chỉ có **"Sự cố"** (vòng 10 danh sách rỗng — nay đã có). Chọn Sự cố → 4 mức: Xử lý tại chỗ (báo điều phối) · Ảnh hưởng ngày hoặc tiền (báo điều phối + Sale) · **Thiếu / sai hàng** (báo điều phối, Sale, xưởng) · ô "Cần xưởng xử lý".
   - Chọn Thiếu / sai hàng, ghi "[THỬ-V11-L] L4 GHI NHẦM THẺ: thiếu 1 tay nắm tủ (của công trình khác)" → Lưu phát sinh: **"Chụp ít nhất một ảnh sự cố"** (phiên không gắn được ảnh — cần người dùng). Đổi sang **Xử lý tại chỗ** → lưu được, không đòi ảnh. Phát sinh (1), nhãn "Đang mở".
   - Tìm sửa / xoá: dòng sự cố chỉ có **"Đóng sự cố"** và "+ Thêm ô". Rê chuột không hiện nút khác.
   - Đóng sự cố → hộp: *"Cách xử lý \*"* + câu *"Sự cố không xoá được; đóng thì giữ nội dung, người đã được báo nhận tin đã xử lý."* Ghi "Ghi nhầm thẻ… Đóng, không xử lý" → nhãn **"Đã đóng"**, dòng "Cách xử lý: … · Thử Lắp Đặt · 15:29".
2. **Mức kết cục: Tự sửa một phần.** Đội lắp tự đóng được ngay, có lý do. Nhưng **không sửa nội dung, không xoá, không chuyển sang thẻ đúng** — sự cố nằm vĩnh viễn trên thẻ sai.
3. **Dấu vết:** dòng sự cố giữ nội dung gốc + cách xử lý + người + giờ. Lịch sử thẻ không thêm dòng (vẫn 10).
4. **Ai được báo:** mức Xử lý tại chỗ chỉ báo điều phối (chính mình) → không ai khác bị làm phiền. Nếu nhầm ở mức Thiếu / sai hàng thì Sale + xưởng đã nhận tin; theo câu trong hộp, đóng sẽ gửi họ tin "đã xử lý" (chưa thử được vì cần ảnh).
5. **Dữ liệu đi kèm:** Phát sinh vẫn đếm (1), loại "Sự cố" → số sự cố của công trình / đội lắp bị đếm sai nếu sau này có báo cáo theo phát sinh. Sự cố đã đóng không chặn chuyển cột (chưa thử nghiệm thu vì kẹt xưởng chưa bàn giao).
6. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Không có "Sửa" nội dung / mức sự cố; ghi sai chữ hay sai mức (vd. Thiếu / sai hàng thay vì Xử lý tại chỗ) thì chỉ đóng rồi ghi cái mới | gây phiền |
   | Không có "Chuyển sang thẻ khác"; sự cố nhầm thẻ ở lại thẻ sai, đếm vào số sự cố | gây phiền |
   | Không có trạng thái "Ghi nhầm / huỷ" tách khỏi "Đã đóng (đã xử lý)" → người đọc tưởng sự cố có thật | nhỏ–gây phiền |
   | Mức Thiếu / sai hàng bắt ảnh — đúng, nhưng phiên thử không gắn ảnh được | nhỏ (cần người dùng) |
7. **Đề xuất:** thêm lựa chọn "Ghi nhầm — huỷ" trong hộp Đóng sự cố (không đếm vào số sự cố, báo người đã nhận "huỷ, ghi nhầm"); cho sửa nội dung / mức trong 15 phút đầu. Giữ như cũ: chỉ thêm ô chọn "Ghi nhầm" khi đóng.

## L3 — Bấm "giao xong" / nghiệm thu nhầm

- 15:30 thử chuyển #3 sang "Lên lịch giao": dải đỏ *"Lắp đặt tạm — xưởng chưa bàn giao (thẻ SX #37 … đang ở 'Tiếp nhận lệnh'). Chờ xưởng tới cột 'Bàn giao Lắp đặt' rồi mới chuyển cột"*. Xưởng đã báo "đã bàn giao" (bằng hộp bàn giao) nhưng thẻ SX chưa tới cột đó — lặp lệch vòng 10. Đã bình luận @Thử Sản Xuất (gõ tay vì gợi ý @ chỉ có Thử Sale — lặp vòng 10; gõ tay vẫn được tô như nhắc tên) và đánh thức Xưởng.
- Xưởng trả lời (SendMessage): **chuông xưởng không có tin** nào từ 2 bình luận trên #3. Thử Sản Xuất vẫn là thành viên "Tham gia" của #3 (PM thêm lại 15:21) — tức **@ người ngoài phạm vi Lắp đặt không tới chuông**. Bấm liên kết "SX #37" trên thẻ #3: thẻ đóng, ở nguyên Danh sách Lắp đặt — Đội lắp **không mở được thẻ Sản xuất** để bình luận ở đó. → Đội lắp **không có đường nào trên giao diện** nhắn xưởng (mức **chặn việc** cho phối hợp lắp ↔ xưởng). Phải nhắn ngoài hệ thống (SendMessage).
- ~15:41 Xưởng đưa SX #37 sang **"Hoàn thành – đóng gói"** và báo: Sản xuất **không có cột tên "Bàn giao Lắp đặt"** như dải đỏ của Lắp đặt nói → câu chữ dải đỏ sai tên cột (nhỏ–gây phiền: hai bên hiểu khác nhau, vòng 10 cũng lệch như vậy).

1. **Diễn biến**
   - Tải lại #3 → bấm lần lượt trên thanh Tiến trình: Lên lịch giao → Vận chuyển → Lắp đặt (15:41). Không hộp nào, **không cổng tiền** (deal #422 có lẽ không có đợt "trước giao", hoặc cổng tắt — Đội lắp không thấy gì về tiền trên thẻ).
   - Khối Lệnh lắp đặt **không có nút "giao xong" / "lắp xong" riêng**; giao / lắp xong = chuyển cột. Chỉ có "Giao không thành…".
   - **"Giao xong" nhầm:** đang ở Lắp đặt khi chưa tới ngày lấy hàng 18/12 → bấm bước "Lên lịch giao": hộp **"Lý do lùi về giai đoạn…"** bắt buộc → ghi lý do → lùi thẳng 2 cột (15:42). Bấm thẳng bước 4 "Lắp đặt": **nhảy qua Vận chuyển**, không cảnh báo (15:43).
   - **Nghiệm thu nhầm:** bấm "Nghiệm thu – bàn giao" → lần đầu chặn *"Cần quyền 'Chốt / thắng'…"* (quyền tạm vòng 10 đã thu). PM cấp lại tạm "Lắp đặt · Chốt / thắng · Mình phụ trách". Bấm lại (15:46): **thẻ kết thúc ngay**, nhãn "Kết thúc 10/12/2026", **không hỏi lại, không cảnh báo** dù ngày lấy hàng 18/12 và ngày lắp 19/12 chưa tới, chưa có ảnh / biên bản.
   - Mở lại: menu Thao tác có Chuyển công ty · Đổi phụ trách · Lịch hẹn · Huỷ · **Xoá thẻ** (mục thứ 5, hiện khi có Chốt/thắng) — **không có "Mở lại"**. Nhưng bấm bước "Lắp đặt" trên thanh Tiến trình của thẻ đã kết thúc → hộp **"Lý do mở lại thẻ, về giai đoạn 'Lắp đặt'"** → ghi lý do → thẻ về Lắp đặt (15:47), hết nhãn Kết thúc, vẫn đủ lịch, sự cố, bình luận, thành viên.
2. **Mức kết cục: Tự sửa** (Đội lắp có Chốt/thắng tự mở lại, 1 bước + lý do). Không có Chốt/thắng thì Đội lắp cũng không nghiệm thu được, nên nhầm chỉ xảy ra ở người có quyền đó. Chưa thử: người **không** có Chốt/thắng có mở lại được không.
3. **Dấu vết:** Lịch sử ghi từng lần chuyển "A → B" có người, giờ; lùi cột và mở lại có **"Lý do: …"**. Chuyển tới không cần lý do.
4. **Ai được báo:** chuông Đội lắp không có tin gì (tự làm). Sale trả lời lúc 15:50 không nhắc tin nghiệm thu / mở lại (chưa hỏi riêng). Kế toán không được báo gì.
5. **Dữ liệu đi kèm:** lịch lấy hàng / lắp, hạng mục, sự cố đã đóng, thành viên giữ nguyên. Thanh Tiến trình sau khi mở lại **vẫn ghi ngày 10/12 dưới bước Nghiệm thu** (dấu cũ, dễ tưởng đã nghiệm thu) — nhỏ.
   **Tiền — chưa kiểm được thật.** Kế toán xem deal #422 (~16:0x, nhắn thẳng vì Kế toán không ở trong thẻ): chưa có hoá đơn (chỉ báo giá, đơn hàng); đợt "Đặt cọc 0/10 tr · Sau lắp 0/10 tr", không có đợt "sau nghiệm thu", đợt không hiện hạn; công nợ 0; Phải thu không có #422; "Lắp xong chưa thu đủ" = 0. Vì chưa có hoá đơn nên nghiệm thu nhầm rồi mở lại không đổi được gì về tiền. Kế toán không thấy được trạng thái trong 1 phút nhầm 15:46–15:47. Cần lượt sau: deal có hoá đơn + đợt "sau lắp / sau nghiệm thu" rồi mới kết luận "tiền có bị tính sai không".
6. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Nghiệm thu **một cú bấm, không hỏi lại**, kể cả trước ngày lấy hàng / ngày lắp, không đòi ảnh / biên bản → bấm nhầm rất dễ (vòng 10 đã ghi) | **gây phiền** (nghiêm trọng nếu nghiệm thu kéo theo đợt thu tiền) |
   | Không có nút "Mở lại" trong Thao tác; đường mở lại là bấm lại bước cũ trên thanh Tiến trình — người dùng khó đoán | gây phiền |
   | Bấm thẳng bước sau trên thanh Tiến trình nhảy cóc qua Vận chuyển, không cảnh báo | nhỏ–gây phiền |
   | Dải đỏ chặn nghiệm thu nói tên quyền, không nói ai có quyền / cách xin | nhỏ (lặp vòng 10) |
   | Dải đỏ "chờ xưởng tới cột 'Bàn giao Lắp đặt'" nhưng Sản xuất không có cột tên đó | nhỏ–gây phiền |
7. **Đề xuất:** nghiệm thu hỏi lại một lần ("Nghiệm thu là kết thúc thẻ, báo Sale / Kế toán. Ngày lắp 19/12 chưa tới — vẫn nghiệm thu?"); thêm "Mở lại" vào menu Thao tác (gọi cùng hộp lý do); không cho bấm cóc quá 1 bước mà không hỏi. Giữ như cũ: chỉ thêm câu hỏi lại khi nghiệm thu trước ngày lắp.

- 15:33 Sale báo bình luận ở deal #421 về thẻ Lắp đặt #4 (Sale tạo nhầm ở S7): chuông Đội lắp không có tin, #4 không hiện trong Danh sách (không giao cho Thử Lắp Đặt), deal CRM không mở được → tin không tới. Đã báo Sale.

## Tổng kết lượt 1 (Đội lắp)

| # | Tình huống | Mức kết cục | Chỗ nặng nhất |
|---|---|---|---|
| L1 | Giao nhầm đội lắp | **Chỉ quản trị** | Đổi phụ trách xoá hết thành viên (Sale, Xưởng), không ghi Lịch sử — **chặn việc** |
| L2 | Đặt nhầm ngày / giờ lấy hàng | **Tự sửa** | Sale không nhận tin đổi lịch dù màn hình hứa báo — gây phiền |
| L3 | Bấm giao xong / nghiệm thu nhầm | **Tự sửa** (cần quyền Chốt/thắng) | Nghiệm thu một cú bấm, không hỏi lại, kể cả trước ngày lắp; tiền chưa kiểm được (deal chưa có hoá đơn) — gây phiền |
| L4 | Ghi sự cố nhầm thẻ | **Tự sửa một phần** (chỉ đóng được) | Không sửa, không xoá, không chuyển thẻ; sự cố nhầm vẫn đếm — gây phiền |

Theo mức: Tự sửa 3 (L2, L3, L4 — L4 một phần) · Nhờ vai khác 0 · Chỉ quản trị 1 (L1) · Bế tắc 0.

Chặn việc mới / lặp, ngoài 4 tình huống:
- Thẻ Lắp đặt sinh từ bàn giao **chưa có phụ trách** → Đội lắp không thấy, chuông không báo (lặp vòng 10).
- Đội lắp **không có đường nào trên giao diện nhắn xưởng**: @Thử Sản Xuất không tới chuông dù xưởng là thành viên; không mở được thẻ SX để bình luận ở đó.

Đã sửa so với vòng 10: người bị đổi phụ trách được báo ("Bạn không còn đi…" / "Bạn được giao đi lắp… (thay …)"); có loại phát sinh "Sự cố" với 4 mức; có đường mở lại thẻ đã nghiệm thu (bấm lại bước cũ + lý do).

Môi trường: máy chủ dev tắt ~10 phút đầu; nhiều lần "Máy chủ đang bận, chưa tải xong" khi 5 vai cùng chạy (tiếp nhận, đổi lịch, bình luận của Sale phải làm lại).

Việc PM cần nhớ: **thu hồi** quyền tạm "Lắp đặt · Chốt / thắng · Mình phụ trách" của Thử Lắp Đặt (cấp ~15:45). Thẻ #3 đang ở cột Lắp đặt.
