# Vòng 12 — Biên bản vai Quản đốc xưởng (X)

Tài khoản **Thử Sản Xuất**, công ty Nhôm Kính Phúc Đạt, dev, 11/12/2026, `http://xuong.localhost:5174` (Claude in Chrome "Browser 1", tab riêng).
Đã đăng nhập sẵn, không phải đăng nhập lại. Chỉ bấm, gõ, chọn trên giao diện. Không API, SQL, JavaScript trong trang, không sửa code. Lượt L1.

Thẻ của xưởng: SX **#39** `[THỬ-V12-X] Tủ áo xưởng tự tạo (X2, X4, X9, X10, X12)` (xưởng tự tạo bằng "Tạo thẻ", SĐT 0900000121, phân loại Tủ bếp), 22:05.
Thẻ cũ chỉ xem: SX #23 `[THỬ-CA22]` (X7, X8).

Kéo thả bằng chuột qua công cụ Chrome **không ăn** (hai lần, giống vòng 10) — hạn chế của công cụ, không kết luận về giao diện. Thay "kéo" bằng nút **Chuyển giai đoạn** trên thẻ Kanban hoặc bấm chấm Tiến trình trong thẻ.

## Bảng kết cục

| # | Tình huống | Mức kết cục | Chỗ còn lỗi (mức) |
|---|---|---|---|
| X1 | Qua các cột giữa không tự đẩy Lắp đặt | **Đã khỏi** | — |
| X2 | Tick việc một lần; xong giai đoạn | **Khỏi một phần** | Gây phiền: qua giai đoạn không đóng / không hỏi việc của giai đoạn trước |
| X3 | Vào cột Hoàn thành | **Khỏi một phần** | Nhỏ: trong thẻ việc vẫn đỏ "quá hạn" tới khi bấm "Đóng việc còn mở"; ô đếm Kanban chỉ đổi sau F5 |
| X4 | Cột bắt buộc hạn, không nhập hạn | **Không thử được** | Pipeline Sản xuất không cột nào "bắt buộc hạn" |
| X5 | Sale dời ngày lắp → hạn SX dời | **Khỏi một phần** | Gây phiền: lần dời 21→22/12 chỉ dời mốc "quy định 7 ngày"; Hạn chót, Xưởng xong, Lấy hàng đứng yên → mốc trên thẻ mâu thuẫn |
| X6 | Sau bàn giao Lắp đặt | **Khỏi một phần** | Gây phiền: xưởng không mở / không xem được thẻ Lắp đặt #5 (kể cả khi là thành viên), không @ được đội lắp, bình luận #5 không tới xưởng |
| X7 | Xưởng không thấy giá | **Đã khỏi** | Nhỏ: ô tìm không tìm thẻ SX theo SĐT khách |
| X8 | Bấm tin chuông việc SX | **Đã khỏi** | — |
| X9 | Chuyển cột, tải lại | **Đã khỏi** | — |
| X10 | Xoá việc có việc con / phát sinh | **Đã khỏi** | Nhỏ: câu hỏi xoá không nói việc đó là phân công phát sinh |
| X11 | Bình luận SX @Thử Sale | **Đã khỏi** | Gây phiền: bình luận deal ↔ thẻ SX không thông nhau; @ trên deal không tới xưởng |
| X12 | `/task` bắt buộc hạn, người | **Khỏi một phần** | Gây phiền: nút "Thêm phân công" ở tab Phát sinh tạo được phân công **không hạn** |

**Đếm (lượt 1, xong 23:20):** 12 tình huống · Đã khỏi 6 (X1, X7, X8, X9, X10, X11) · Khỏi một phần 5 (X2, X3, X5, X6, X12) · **Còn lỗi 0** · Không thử được 1 (X4).
**Mức nặng chỗ còn sót:** chặn việc 0 · gây phiền 7 · nhỏ ~10.
Chặn việc tạm thời (không tính vì CSDL dev nghẽn, PM báo ~22:46): nút **Tiếp nhận** trên SX #40 bấm 3 lần không ăn, **không câu báo lỗi**; sau khi giao phụ trách thì lần 4 ăn.

Gây phiền chính (để PM gom):
1. Xưởng **không vào được thẻ Lắp đặt** mình vừa bàn giao, kể cả khi đã là thành viên Tham gia; bình luận ở thẻ Lắp đặt không tới chuông xưởng (X6, lặp vòng 11).
2. Không @ được đội lắp từ thẻ SX (danh sách @ không có tên, kể cả sau khi thêm thành viên) (X6).
3. Bình luận deal ↔ thẻ SX không thông; @ xưởng trên deal không tới (X11, lặp vòng 10–11).
4. Dời ngày lắp lần hai: hạn xưởng / lấy hàng đứng yên, mốc trên thẻ mâu thuẫn (X5).
5. Chuyển giai đoạn không hỏi việc còn mở của giai đoạn trước (X2).
6. "Thêm phân công" phát sinh không bắt buộc hạn (X12).
7. Bấm tin chuông lúc khung đang nạp nhóm "Xưởng cần xử lý" → trúng nhầm thẻ khác (#31 thay vì #40).

## X2 — Tick việc một lần; xong giai đoạn (L1, 22:09–22:13)

1. **Diễn biến.** SX #39 → tab Công việc → thêm việc `[THỬ-V12-X] Cắt ván tủ áo` (rơi vào nhóm "Tiếp nhận lệnh") → "+ Đặt hạn" 10/12/2026 (đã qua) → việc đỏ "Quá hạn 10/12/2026", góc phải "1 việc quá hạn".
   Bấm ô vuông **một lần** → ngay lập tức gạch ngang, "Xong 11/12/2026 · Thử Sản Xuất", 50% hoàn thành, "Không có việc quá hạn". Chờ 8 giây, chụp lại: **không giật về**.
   Thêm việc `[THỬ-V12-X] Đo kiểm lại kích thước` (chưa xong) → Chuyển giai đoạn sang Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng. Việc "Đo kiểm lại" **vẫn mở** ở nhóm Tiếp nhận lệnh (1/2); chấm "Tiếp nhận lệnh" vẫn tick xanh như đã xong.
2. **Kết cục: Khỏi một phần.** Lỗi cũ "bấm một lần không ăn, việc giật về, vẫn đỏ" **đã khỏi**. Phần "xong giai đoạn thì việc tương ứng tự đóng": không tự đóng, cũng **không hỏi** khi chuyển giai đoạn còn việc mở.
3. **So QLCV1.** Lỗi tick giật về: khỏi. Việc của cột trước bị bỏ quên: còn, nhưng nhẹ hơn vì cuối cùng có nút "Đóng việc còn mở" (xem X3).
4. **Còn lỗi.** **Gây phiền:** chuyển giai đoạn khi còn việc chưa xong của giai đoạn cũ: không cảnh báo, chấm tiến trình vẫn tick xanh.
5. **Đề xuất.** Khi chuyển cột còn việc mở của cột cũ: hiện một dòng "còn N việc của cột trước — Đóng / Để mở". Giữ như cũ: không hỏi, dồn tới lúc kết thúc thẻ.

## X3 — Vào cột Hoàn thành khi còn việc quá hạn (L1, 22:13–22:17)

1. **Diễn biến.** #39 ở Kiểm tra chất lượng. Đặt hạn việc "Đo kiểm lại" 10/12 (đỏ quá hạn); Sửa Thông tin → Hạn chót 10/12/2026 → ô "Hạn cột" đỏ "10/12 · quá 1 ngày". Kanban: ô **Quá hạn 8 → 9**. Thêm việc phát sinh `/task` (X12) hạn 17/12 giao Thử Sản Xuất.
   Kanban → Chuyển giai đoạn → **Hoàn thành – đóng gói**: thẻ rời bảng ngay, **không hỏi** dù còn 2 việc mở. Ô đếm vẫn 26 / 9 / 13 tới khi tải lại; F5: **Lệnh đang mở 25, Quá hạn 8, Xong tháng này 14** (đúng).
   Mở lại thẻ: nhãn "Hoàn thành – đóng gói · Kết thúc 11/12/2026"; Hạn chót 10/12 **không còn đỏ**. Có dải vàng "Thẻ đã kết thúc, còn 2 việc chưa xong" + nút **Đóng việc còn mở**; nhưng ô Việc vẫn ghi đỏ "1 việc quá hạn".
   Trang Việc theo vai → Của tôi: **không còn** việc nào của #39 (chỉ còn 2 việc của #23). Chuông không có nhắc cho #39.
   Bấm "Đóng việc còn mở" → hộp liệt kê 2 việc (tick sẵn) + **Lý do \*** → gõ lý do → "Đóng 2 việc" → Việc 3/3, 100%, "Không có việc quá hạn".
2. **Kết cục: Khỏi một phần.** Thẻ hết quá hạn, không bị đếm "đang SX", hết nhắc ở Của tôi. Việc không tự xong nhưng có nút đóng hàng loạt có lý do (có chủ đích).
3. **So QLCV1.** Lỗi lặp ≥ 5 phiên "vào cột tắt hạn vẫn đỏ, vẫn nhắc, vẫn đếm": **phần lớn đã khỏi**.
4. **Còn lỗi.** **Nhỏ:** trong thẻ đã kết thúc, ô Việc vẫn đỏ "1 việc quá hạn" cho tới khi bấm Đóng việc còn mở. **Nhỏ:** ô đếm đầu Kanban không tự cập nhật sau khi chuyển cột, phải F5.
5. **Đề xuất.** Thẻ đã kết thúc: đổi chữ đỏ "quá hạn" thành xám "còn mở". Giữ như cũ: đỏ tới khi đóng.
   Chưa thử: cột **Huỷ lệnh** (giống Hoàn thành ở Cài đặt: loại "Huỷ", Không hạn).

## X4 — Cột bắt buộc hạn, không nhập hạn (L1, 22:18)

1. **Diễn biến.** #39 không có hạn chót, đi qua cả 5 cột: không cột nào hỏi hạn, không lỗi máy chủ. Sản xuất → Cài đặt (nhãn "Chỉ xem"): tab Pipeline và tab **Hạn xử lý** ghi cả 6 giai đoạn "**Không hạn**" ("Hạn = ngày vào giai đoạn + số ngày, khi thẻ chưa có hạn").
2. **Kết cục: Không thử được** — dev không có cột Sản xuất nào bắt buộc hạn; xưởng không có quyền sửa Cài đặt.
3. **Đề xuất.** PM / quản trị bật hạn cho một cột (vd Gia công 3 ngày) nếu muốn lượt 2.

## X8 — Bấm tin chuông về việc SX (L1, 22:17)

1. **Diễn biến.** Chuông (99+) → tin "Việc đến hạn ngày mai: Làm phần phát sinh: Kính có phí — [Sản xuất #23] [THỬ-CA22] Khách cắt sai" → bấm.
   Mở thẳng **thẻ Sản xuất #23** trong trang Sản xuất (địa chỉ `/modules/san_xuat?record=…`), đúng tên, tab Công việc thấy việc "Hạn 12/12/2026". Không vào CRM, không 403.
2. **Kết cục: Đã khỏi.**
3. **So QLCV1.** Lỗi "bấm tin đưa vào CRM / 403 / sai tên thẻ": khỏi (với tin loại "việc đến hạn").
   Đầu danh sách chuông có nhóm "Xưởng cần xử lý (15)" (thẻ chờ tiếp nhận, quá hạn) — chưa bấm thử từng tin.

## X9 — Chuyển cột, tải lại trang (L1, 22:12)

1. **Diễn biến.** Kéo chuột không ăn (công cụ). Kanban → thẻ #39 → **Chuyển giai đoạn** → "Bóc tách kỹ thuật" → thẻ sang cột ngay (33%). F5: thẻ **vẫn ở** Bóc tách kỹ thuật. Mở thẻ → Lịch sử: "Thử Sản Xuất · 22:12 · Chuyển Tiếp nhận lệnh → Bóc tách kỹ thuật". Các lần chuyển sau (chấm tiến trình) cũng vào Lịch sử, đủ giờ.
2. **Kết cục: Đã khỏi** (chuyển bằng nút; kéo thả thật chưa thử được bằng công cụ).
3. **Nhỏ:** thẻ xưởng tự tạo giữ nhãn "MỚI" suốt cả khi đã sang Gia công / KTCL.

## X10 — Xoá việc có việc con / có phát sinh gắn (L1, 22:06–22:08)

1. **Diễn biến.** Việc không có "việc con"; chỉ có **Checklist** trong việc. Thêm việc `[THỬ-V12-X] Dán cạnh (việc cha X10)` + 2 mục checklist → **Xoá việc** → hộp "Xoá việc? … Việc và checklist của nó bị xoá, không khôi phục được." → Xoá → mất cả việc lẫn checklist.
   Phát sinh: tab Phát sinh → **Thêm phân công** (nguồn Lỗi từ nhân viên, khối Xưởng, giao Thử Sản Xuất) → hiện thành việc nhóm "Phát sinh" ở tab Công việc → Xoá việc ở đó → **cùng hộp hỏi** → Xoá → tab Phát sinh cũng hết phân công (không mồ côi).
   Lịch sử ghi cả hai lần "Xoá việc …" kèm giờ, người.
2. **Kết cục: Đã khỏi.** Có hỏi trước, xoá theo, không để mồ côi, có dấu vết.
3. **Nhỏ:** hộp xoá không nói việc đó là **phân công phát sinh** (xoá luôn phân công) — người xoá dễ tưởng chỉ xoá một việc thường.

## X12 — Tạo phát sinh bằng `/task` trong bình luận (L1, 22:08–22:10)

1. **Diễn biến.** Tab Bình luận → gõ `/` → bảng Lệnh nhanh: "Sự cố xưởng", "Tự do (nội dung | thời gian | người)", "Thêm việc", "Đổi tên thẻ", "Đặt lịch hẹn", chuyển giai đoạn, Huỷ lệnh.
   - "Tự do" → `/task : [THỬ-V12-X] Thiếu ốc bản lề (X12)` → Enter: **chặn** "Chọn ngày hạn — ô 'Hạn' ngay trên ô nhập, hoặc gõ | 17/12 |". Thêm `| 17/12` → **chặn** "Ghi người chịu trách nhiệm ở ô cuối". Thêm `| @Thử Sản Xuất` → "Đã tạo việc phát sinh — người nhận thấy ở Giao việc (Của tôi)". Bình luận hiện "⚠ Đã tạo phát sinh «…» — giao @Thử Sản Xuất — hạn 17/12".
   - "Sự cố xưởng" không hạn → chặn hạn; có hạn, không người → chặn "Loại 'Sự cố xưởng' chưa khai người chịu trách nhiệm — khai ở Cài đặt → Phát sinh, hoặc gõ @tên". Đã xoá câu, không gửi.
   - Cách khác: tab Phát sinh → **Thêm phân công**: ô "Hạn (ngày, giờ)" **không có dấu \***; bỏ trống hạn → **tạo được** ("Đã tạo phân công").
2. **Kết cục: Khỏi một phần.** `/task` bắt buộc hạn + người, câu báo rõ. Nút Thêm phân công thì không bắt buộc hạn.
3. **Còn lỗi.** **Gây phiền:** phân công phát sinh không hạn → không bao giờ quá hạn, không ai bị nhắc (đúng lỗi QLCV1). **Nhỏ:** việc tạo bằng `/task` không hiện ngay ở tab Công việc (phải mở lại tab / thẻ mới thấy).
4. **Đề xuất.** Cho ô Hạn của "Thêm phân công" bắt buộc như `/task`. Giữ như cũ: cho trống nhưng hiện nhãn "Chưa hạn" đỏ.

## Dự án chung: nhận lệnh SX #40 (L1, 22:22–22:30)

- **Tin tới.** Sale đánh thức qua SendMessage ~22:24 ("bình luận mới ở #451"). Chuông xưởng có **một** tin 22:22 "Lệnh sản xuất mới [Sản xuất #40] [THỬ-V12] … chưa có người phụ trách: cột đầu chưa cài người mặc định. Giao người phụ trách để xưởng nhận lệnh." **Không có tin** về bình luận @ của Sale ở deal #451 (tin không tới; xưởng cũng không đọc được bình luận deal — lặp vòng 10–11).
- **Bấm tin mở sai thẻ (gây phiền).** Lần đầu bấm tin #40 thì mở **SX #31**: lúc bấm, khung chuông vừa nạp xong nhóm "Xưởng cần xử lý (15)" chèn lên đầu, đẩy tin xuống, chuột trúng dòng #31. Lặp lại lần sau: khung chuông luôn hiện nhóm này trước, tin thường nằm dưới.
- **Tiếp nhận không ăn, không báo (chặn việc tạm thời).** SX #40 "Chưa tiếp nhận #451", Phụ trách "Chưa giao". Bấm **Tiếp nhận** 3 lần (22:25–22:28): nút quay vài giây rồi về như cũ, **không câu báo lỗi**, Lịch sử không đổi. Lúc này máy chủ chậm (trang tải 11–50 giây, dải đỏ "Máy chủ đang bận, chưa tải xong"). Cách vượt: **Sửa → Người phụ trách = Thử Sản Xuất** → lưu được → bấm Tiếp nhận lần 4 → "Đã tiếp nhận · Thử Sản Xuất · 22:30". Chưa tách được do máy chủ bận hay do thẻ chưa có phụ trách; dù lý do nào, nút **im lặng khi thất bại** là lỗi. ~22:46 PM báo CSDL dev đang nghẽn (tải 30–60 giây, lưu báo 503 / quá thời gian) → nhiều khả năng do nghẽn; không tính là lỗi nghiệp vụ, chỉ giữ phần "thất bại không báo".
- Thẻ Kanban #40 vẫn giữ nhãn "MỚI" sau khi đã tiếp nhận và qua KTCL (nhỏ).

## X1 — Qua các cột giữa không tự đẩy Lắp đặt (L1, 22:33)

1. **Diễn biến.** SX #40 bấm chấm tiến trình Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng (máy chủ chậm, mỗi bước ~8 giây). Tab Phát sinh → **Hành trình deal**: ô Lắp đặt vẫn chỉ là nút "+ Bàn giao Lắp đặt". Thẻ đứng ở KTCL, không tự sang Hoàn thành.
2. **Kết cục: Đã khỏi.** Chỉ bước bàn giao mới sinh thẻ Lắp đặt (xem X6). Pipeline SX không có cột "Hoàn thiện" như QLCV1; thử ở Gia công → KTCL.

## X6 — Bàn giao Lắp đặt (L1, 22:36–22:45)

1. **Diễn biến.** SX #40 (đang KTCL) → tab Phát sinh → Hành trình deal → **Bàn giao Lắp đặt** → hộp: Đơn vị lắp đặt (Công ty Nhôm Kính Phúc Đạt), **Ngày giao hàng \*** 19/12/2026, Giờ lấy hàng 08:00, ghi chú → Bàn giao. Hộp đóng, ô Lắp đặt **chưa đổi**; tải lại thẻ (~30 giây) mới hiện: Lấy hàng "19/12 08:00 · còn 8 ngày", Hành trình có **Lắp đặt #5** "Tiếp nhận · Hạn 19/12/2026 · **Chưa giao** · Công ty Nhôm Kính Phúc Đạt". Hộp bàn giao không có ô chọn người / đội lắp.
   Xưởng mở thẻ Lắp đặt #5: ô #5 trong Hành trình, dòng "Lắp đặt: **#5** …" ở cột trái (chữ xanh như liên kết) — **bấm không mở gì**. Trang chủ xưởng không có phân hệ Lắp đặt; phân hệ "Sự kiện – Lịch lắp đặt": Kanban 0 thẻ, Lịch tháng 12 trống (không có lịch lắp 20/12).
   @ đội lắp: danh sách @ trên SX #40 chỉ có "Tất cả", Nguyễn Quản Trị, Thử Sale. Tab Thành viên → Thêm thành viên → tìm "Thử Lắp" → tick → phải bấm thêm "**Đưa người vào danh sách chờ**" rồi mới "Thêm 1 thành viên" (lần 1 lỗi "Máy chủ đang bận", lần 2 được, vai Tham gia). Tải lại thẻ: danh sách @ **vẫn không có Thử Lắp Đặt** → dùng **@Tất cả** kèm tên trong câu (22:42) → SendMessage đánh thức đội lắp.
   Kéo cột cuối (23:18, sau X5): chấm "Hoàn thành – đóng gói" → nhãn "Kết thúc 11/12/2026", Lịch sử "Chuyển Kiểm tra chất lượng → Hoàn thành – đóng gói". Kanban: tìm "Mười Hai" vẫn ra "#40 … Hoàn thành – đóng gói"; ô "Xong tháng này" lọc ra 1. ⇒ Xưởng vẫn lọc / tìm được thẻ đã giao.
   **Lời nhờ của PM (~23:25):** chuyển SX #40 sang cột "Bàn giao Lắp đặt" vì Đội lắp kẹt L3 (#5 chặn sang Lắp đặt khi xưởng chưa tới cột đó; @ của họ ở #5 không tới xưởng). Mở lại SX #40: **đã ở cột cuối "Hoàn thành – đóng gói", nhãn "Kết thúc 11/12/2026"** từ 23:18. Pipeline Sản xuất chỉ có 5 cột + Huỷ lệnh, **không có cột tên "Bàn giao Lắp đặt"** (lặp vòng 11: Đội lắp gọi tên cột mà xưởng không có). Không cần bấm thêm; nhắn Đội lắp kiểm lại #5. Nếu #5 vẫn chặn sau khi SX đã kết thúc thì là lỗi bên Lắp đặt (cổng không nhận "Hoàn thành – đóng gói" là đã bàn giao) — **gây phiền / có thể chặn việc**, để Đội lắp ghi.
   **Sau khi đội lắp làm (22:49–22:57).** Chuông xưởng có 3 tin: 22:49 "Công ty Nhôm Kính Phúc Đạt đã tiếp nhận [Lắp đặt – Vận chuyển #5] … của [Sản xuất #40]"; 22:50 "Ngày lấy hàng của Lắp đặt #5 đổi 19/12 08:00 → 18/12 14:30 — [THỬ-V12-L] L2 …"; 22:53 "Thử Lắp Đặt thêm bạn vào Lắp đặt #5 — vai Tham gia". Đội lắp báo (SendMessage ~22:55) có bình luận mới ở #5 — **chuông xưởng không có tin bình luận đó**.
   Bấm tin 22:53: chỉ đánh dấu đã đọc, **không mở thẻ #5**. Trang chủ xưởng vẫn không có phân hệ Lắp đặt; ô tìm trên cùng ở Sản xuất chỉ tìm thẻ SX. ⇒ Dù đã là thành viên Tham gia, xưởng **vẫn không có đường nào vào thẻ Lắp đặt #5** để đọc bình luận đội lắp.
   Đội lắp đánh thức lần 2 (~23:03, "bình luận mới ở Lắp đặt #5"): chuông xưởng **vẫn không có tin** (mới nhất 22:53). ⇒ Bình luận trên thẻ Lắp đặt không tới xưởng dù xưởng là thành viên Tham gia — **gây phiền** (lời đội lắp nhắn xưởng chỉ đi được ngoài hệ thống).
   Ghi chép phụ cho S10 (~23:03): trên SX #40, dòng "Đơn bán: #451 [THỬ-V12] Bếp + tủ áo — anh Thử Mười Hai **(S10 đổi tên)**" đã theo tên deal mới; **tên thẻ SX #40 giữ nguyên**; xưởng không nhận tin chuông về việc đổi tên.
   Đồng bộ ngược (cho L2): SX #40 tải lại 22:58 hiện ô **Lấy hàng "18/12 14:30"** — khớp ngày đội lắp vừa đổi. Mốc trước X5: Hạn cột KTCL 18/12 · Xưởng xong 18/12 · Lấy hàng 18/12 14:30 · Lắp đặt 20/12 08:00.
2. **Kết cục: Khỏi một phần.** Bàn giao được, đội lắp nhận thẻ #5 (họ tiếp nhận 22:49); xưởng vẫn tìm / lọc được SX #40 và kéo được sang cột cuối. Phần "xưởng vẫn xem được thẻ Lắp đặt" **chưa đạt** (lặp vòng 11).
3. **Còn lỗi.**
   - **Gây phiền:** xưởng **không mở / không xem được thẻ Lắp đặt** mình vừa bàn giao (lặp vòng 11).
   - **Gây phiền:** không @ được đội lắp từ thẻ SX, kể cả sau khi thêm họ làm thành viên; phải @Tất cả.
   - **Nhỏ:** sau khi bấm Bàn giao, thẻ không tự cập nhật; Thêm thành viên cần 2 bước (danh sách chờ) không có gợi ý.

## X7 — Xưởng không thấy giá (L1, 22:18 và 22:30–22:35)

1. **Diễn biến.** SX #23 (nối Đơn bán #305) và SX #40 (dự án chung, báo giá 100 tr: Tủ bếp 60 tr, Tủ áo 40 tr):
   - Khối Lệnh sản xuất: "Đơn bán #451 … · Sale phụ trách: Thử Sale · **Cọc: Đã thu**" — chỉ trạng thái, **không số tiền**.
   - Hạng mục: "Tủ bếp thử V12 · 1 cái", "Tủ áo thử V12 · 1 cái" — **không đơn giá, không thành tiền**; có nút "Ghi màu / mã vật liệu".
   - Tab Tài liệu: "Tài liệu từ CRM — Sale chưa chia sẻ tài liệu nào từ deal" (Sale chọn chia sẻ từng tệp).
   - Bình luận SX #40: không có bình luận nào từ deal chảy sang.
   - Mở deal: ô deal trong Hành trình, dòng "Đơn bán #451" **không bấm được**; ô tìm trên cùng gõ "Mười Hai" chỉ ra **SX #40**, không ra deal; gõ "0900000120" → "Không thấy thẻ nào khớp".
2. **Kết cục: Đã khỏi.** Xưởng không thấy giá bán, tiền cọc, file báo giá.
3. **Nhỏ:** ô tìm trên cùng không tìm được thẻ SX theo SĐT khách (thẻ SX không mang SĐT), nên xưởng nghe khách gọi không tra ra lệnh.

## X11 — Bình luận SX @Thử Sale (L1, 22:31)

1. **Diễn biến.** SX #40 → Bình luận → gõ "@Thử Sa" không hiện gợi ý; xoá, gõ "@" một mình → gợi ý "Tất cả / Nguyễn Quản Trị / Thử Sale" → chọn Thử Sale → nội dung hỏi Sale thấy bình luận ở đâu → gửi 22:31. SendMessage đánh thức Sale.
   **Trả lời của Sale (bình luận SX #40, 23:11):** tin @Thử Sale 22:31 **tới bằng chuông** ("Thử Sản Xuất nhắc bạn trong [Sản xuất #40]"), Sale mở chuông muộn (~23:07); bình luận **không hiện trên deal #451**; Sale vào được thẻ SX #40 (phân hệ Sản xuất → Kanban, hoặc tìm "Mười Hai") và trả lời ngay trên thẻ SX.
   Chiều ngược: Sale @Thử Sản Xuất trên SX #40 → chuông xưởng có tin 23:11 "Thử Sale nhắc bạn trong [Sản xuất #40] …"; bấm → mở thẳng SX #40, nhưng đứng ở tab **Công việc**, phải tự bấm sang Bình luận (nhãn "Bình luận (3) · 1 mới").
2. **Kết cục: Đã khỏi.** Sale nhận chuông và đọc / trả lời được trên thẻ SX; hai chiều @ giữa xưởng và Sale trên thẻ SX đều tới.
3. **Còn lỗi.** **Gây phiền:** bình luận ở thẻ SX không hiện ở deal, bình luận ở deal không hiện ở thẻ SX, và @ từ deal không tới xưởng (Sale @ trên deal #451 lúc 22:24: chuông xưởng không có tin). Hai bên phải hẹn nhau nói trên thẻ SX. **Nhỏ:** bấm tin @ mở thẻ ở tab Công việc chứ không ở tab Bình luận; gõ "@" kèm chữ có dấu một lượt thì khung gợi ý không bật, phải gõ "@" trước.
4. **Đề xuất.** Bấm tin "nhắc bạn" thì mở thẳng tab Bình luận, cuộn tới bình luận đó. Hiện bình luận SX ở deal (khối "Từ xưởng") cho Sale. Giữ như cũ: hai luồng tách riêng, Sale vào thẻ SX để đọc.

**Ghi chép phụ (23:12):** ô "Xưởng xong" trên SX #40 đổi từ "18/12 · còn 7 ngày" sang "**19/12** · còn 8 ngày · *sau lắp − 2*" (chữ đỏ); ô Hạn cột thành "Chưa có · thẻ ghi 18/12". Lúc mở, tab Lịch sử còn 7 dòng (mới nhất 22:40); mở lại 23:16 thì có dòng **23:11 Thử Sale "Sửa ngày lắp, ngày xong dự kiến — Hạn chót 18/12 → 19/12 — lý do (nội bộ): đề nghị của Thử Lắp Đặt L2"** ⇒ là Sale dời 20→21/12 theo lời đội lắp, Lịch sử có ghi nhưng thẻ đang mở không tự cập nhật (nhỏ). Chữ "sau lắp − 2" xuất hiện trong lúc thẻ ở trạng thái lẫn (lắp 20/12 cũ, xưởng xong 19/12 mới); sau khi tải lại không còn. **Nhỏ.**

## X5 — Sale dời ngày lắp, xưởng mở thẻ SX (L1, 23:11–23:17)

1. **Diễn biến.** Mốc trước (22:58): Hạn chót 18/12 · Xưởng xong 18/12 · Lấy hàng 18/12 14:30 · Lắp 20/12 08:00 · Lịch công đoạn "Kế hoạch ≤14/12 · Gia công 15–16/12 · Hoàn thiện 17–18/12 · Giao 19/12 · Lắp 20/12". SX #40 không có việc nào (nên "hạn từng việc" không thử được).
   Sale dời hai lần: 23:11 lắp 20→21/12 (lý do nội bộ, theo đề nghị đội lắp L2, Sale sửa kèm "ngày xong dự kiến"); 23:13 lắp 21→22/12 (S11, lý do khách).
   **Chuông xưởng:** có tin "Ngày lắp của [Sản xuất #40] … đổi: 21/12/2026 → 22/12/2026" (23:13) và tin tương ứng cho Lắp đặt #5 (20→21, 21→22). Sale đánh thức qua SendMessage lúc ~23:15.
   **Thẻ SX #40 sau 23:16:** Lắp đặt "22/12 08:00 · còn 11 ngày"; Kanban "Lắp 22/12/2026"; Lịch công đoạn dời theo: "Kế hoạch ≤16/12 · Gia công 17–18/12 · Hoàn thiện 19–20/12 · Giao 21/12 · Lắp 22/12". Nhưng **Hạn chót 19/12, Hạn cột 19/12, Xưởng xong 19/12** (chỉ dời 1 ngày ở lần 1), **Lấy hàng 18/12 14:30** (không dời). Lịch sử: 23:13 "Sửa ngày lắp" — không có dòng dời hạn.
2. **Kết cục: Khỏi một phần.** Xưởng nhận chuông; ngày lắp và lịch công đoạn theo quy định dời đúng. Hạn thẻ / xưởng xong chỉ dời khi Sale tự sửa kèm; lần dời thứ hai không dời.
3. **So QLCV1.** Lỗi "Sale dời lắp mà thẻ SX giữ hạn cũ, xưởng không biết": phần "xưởng không biết" đã khỏi; phần "hạn SX giữ cũ" **còn** (tuỳ Sale có sửa kèm hay không).
4. **Còn lỗi.** **Gây phiền:** cùng một thẻ hiện mốc mâu thuẫn: quy định nói "Hoàn thiện 19–20/12, Giao 21/12" trong khi ô Xưởng xong 19/12 và Lấy hàng 18/12 14:30. Xưởng không biết theo mốc nào. **Nhỏ:** thẻ không có việc nên chưa kiểm hạn từng việc.
5. **Đề xuất.** Khi dời ngày lắp, hỏi một câu "dời luôn hạn xưởng và ngày lấy hàng theo?" (mặc định có). Giữ như cũ: chỉ dời ngày lắp, Sale tự sửa hạn.
