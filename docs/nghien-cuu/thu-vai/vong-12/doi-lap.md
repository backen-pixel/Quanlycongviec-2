# Vòng 12 — Điều phối / đội lắp (Thử Lắp Đặt)

11/12/2026 · Chrome "Browser 1", `http://lapdat.localhost:5174`, đã đăng nhập sẵn (không phải đăng nhập lại). Chỉ bấm / gõ trên giao diện.
Câu hỏi: lỗi cũ của QLCV1 ở phía đội lắp có lặp lại trên QLCV-2 không.
Thẻ: deal #451 `[THỬ-V12]` (Sale) → SX #40 (Xưởng) → **Lắp đặt #5** (lấy hàng 18/12 14:30, lắp 22/12 08:00 sau khi Sale dời). Riêng: Sự kiện #7, #8.

## Tóm tắt

| # | Tình huống | Mức | Nặng nhất |
|---|---|---|---|
| L1 | Xưởng bàn giao, đội lắp tìm thẻ | **Còn lỗi** | **chặn việc**: thẻ sinh ra chưa có phụ trách, 0 thành viên (lần 3) |
| L2 | Sửa lịch lắp (ngày + giờ) | Khỏi một phần | gây phiền: hạn thẻ / lấy hàng không dời theo ngày lắp; không đổi được giờ lắp |
| L3 | SX đã giao, LĐ chưa tiếp nhận | Khỏi một phần | gây phiền: câu chặn nói cột "Bàn giao Lắp đặt" không có; hạn thẻ 19/12 < lắp 22/12 |
| L4 | Ô đếm Lắp đặt | Đã khỏi | nhỏ: chữ "Chưa nhận" dễ hiểu nhầm |
| L5 | Phát sinh khối Lắp đặt | Khỏi một phần | gây phiền: chỉ chọn được thành viên thẻ; phần khác công ty không thử được |
| L6 | Tạo sự kiện / lịch lắp | Khỏi một phần | gây phiền: lịch hẹn không lên Lịch lắp tuần |
| L7 | Bình luận, tài liệu trên thẻ LĐ | Khỏi một phần | gây phiền: không @ được Xưởng; không đọc được bình luận deal / SX |

7 tình huống · 1 "Còn lỗi" · 1 chặn việc. Không gặp lỗi "không tìm thấy hàm" (không có dấu hiệu bản chưa áp). Máy chủ chậm nhiều lần (30–60 giây), không bấm lặp.

## Mốc trước khi xưởng bàn giao (22:04)

- Lắp đặt – Vận chuyển → Danh sách: 2 thẻ (#3 `[THỬ-V11-L]`, #1 `[THỬ-V6-XUONG]`), cả hai ở cột Lắp đặt, phụ trách Thử Lắp Đặt.
  Ô: Việc đang mở 2 · Chưa nhận 0 · Quá hạn 0 · Xong tháng này 1.
- Tổng quan: Mới trong kỳ 3 · Đang xử lý 2 · Quá hạn 0 · Chưa giao phụ trách 0. Phễu: Lắp đặt 2.
- Kanban: Tiếp nhận 0 · Lên lịch giao 0 · Vận chuyển 0 · Lắp đặt 2.
- Bảng điều phối đội (tuần 07–13/12): chỉ hàng "Chưa giao đội", trống. Lịch lắp tuần 14–20/12: 4 lượt (Giao #1, #3 ngày 18/12; Lắp #1, #3 ngày 19/12).
- Chuông: 30, tin mới nhất 15:50 10/12 (vòng 11). Chưa có tin vòng 12.

## Nhận tin từ Sale (trước khi xưởng bàn giao)

- ~22:24 Sale đánh thức: "Có bình luận mới ở #451 [THỬ-V12] (dự án chung: thẻ Sản xuất #40, lắp 20/12), xem chuông."
- 22:25 mở chuông, rồi tải lại trang: **chuông vẫn 30, không có tin nào của vòng 12 → tin không tới.** Giống vòng 11: bình luận @ ở deal CRM không tới đội lắp (Đội lắp không xem CRM).
- Ô tìm trên cùng gõ "THỬ-V12": "Không thấy thẻ nào khớp". Danh sách Lắp đặt 22:29 vẫn 2 thẻ cũ → xưởng chưa bàn giao (SX #40 chưa sang Lắp đặt).
- Mục **"Dự án"** trong menu phân hệ của Thử Lắp Đặt dẫn về `/modules/ldvc` (chính Lắp đặt – Vận chuyển), không mở được trang dự án (nhỏ, dễ hiểu nhầm).
- Máy chủ chậm lúc 22:26–22:29: trang chủ có lúc chỉ hiện 3 phân hệ, Danh sách mất ~30 giây mới tải (nhỏ, môi trường dev, 5 vai cùng chạy).

## L1 — Xưởng bàn giao Lắp đặt: đội lắp tìm thẻ (lượt 1)

1. **Diễn biến**
   - ~22:42 Xưởng đánh thức: "Có bình luận mới ở Sản xuất #40 [THỬ-V12] (đã bàn giao Lắp đặt #5), xem chuông."
   - 22:43 tải lại Danh sách Lắp đặt: chuông 30 → **31**, nhưng Danh sách vẫn 2 thẻ cũ (#3, #1), ô Chưa nhận 0.
   - Chuông: tin mới duy nhất *"Thử Sản Xuất thêm bạn vào [Sản xuất #40] [THỬ-V12] Bếp + tủ áo — anh Thử Mười Hai — vai Tham gia"* (22:40).
     **Không có tin "được giao Lắp đặt #5"**, **không có tin bình luận @** của xưởng.
   - Bấm tin đó: chuông về 30 (đánh dấu đã đọc) nhưng **không mở thẻ SX #40**, trang đứng yên ở Danh sách Lắp đặt.
   - Ô tìm trên cùng: "THỬ-V12", "Mười Hai" → "Không thấy thẻ nào khớp". Bộ lọc: Mọi khu vực, Mọi người (không lọc gì). Kanban: Tiếp nhận 0.
   - 22:44 nhắn PM (SendMessage) nhờ xem #5 đã có phụ trách / thành viên chưa.
   - PM trả lời: thẻ #5 sinh ra **"Chưa giao", 0 thành viên** (dù ghi chú VC ghi "bàn giao cho đội Thử Lắp Đặt"). PM giao phụ trách lúc 22:45.
   - Chuông có tin *"Bạn được giao [Lắp đặt – Vận chuyển #5] … bởi Nguyễn Quản Trị"* (22:45). 22:46 tải lại Kanban: #5 hiện ở cột **Tiếp nhận**, nhãn "MỚI · Chờ tiếp nhận".
     Bấm tin chuông → mở **đúng thẻ #5**. ✅
   - Trong thẻ: Thành viên (1) chỉ Thử Lắp Đặt; Sale, Xưởng không có. Bình luận của Sale (deal #451) và Xưởng (SX #40) **không hiện** ở #5, không tới chuông.
   - Đầu khối Lệnh lắp đặt ghi **"Lắp đặt tạm · chờ xưởng bàn giao"**, SX #40 ở "Kiểm tra chất lượng", dù xưởng báo đã bàn giao.
   - 22:49 bấm **Tiếp nhận** → "Đã tiếp nhận · Thử Lắp Đặt · 22:49" (một lần bấm ăn ngay).
2. **Mức kết cục: Còn lỗi.** Lặp đúng lỗi QLCV1 "chuyển cho đội lắp thì không thấy đơn" (và lỗi vòng 10, 11): thẻ Lắp đặt sinh ra không có phụ trách, đội lắp không thấy cho tới khi quản trị giao tay (~3 phút sau khi PM được báo, ~5 phút sau bàn giao).
   Sau khi được giao thì thấy đủ: Kanban, Danh sách, Lịch lắp tuần, Bảng điều phối, chuông mở đúng thẻ.
   Phần "xưởng vẫn xem được thẻ Lắp đặt": **chưa xác nhận** — Xưởng không trả lời câu (3) ở bình luận 22:55; đội lắp không @ được Thử Sản Xuất (L7), nên có thể Xưởng không có quyền xem #5 (xem `xuong.md` X6).
3. **Chức năng dùng tới:** Kanban, Danh sách, ô tìm trên cùng, Bộ lọc, chuông, khối Lệnh lắp đặt → Tiếp nhận.
4. **"?" hướng dẫn:** không mở (không cần).
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Thẻ Lắp đặt từ bàn giao SX sinh ra **chưa có phụ trách, 0 thành viên** → đội lắp không thấy, không có chuông; phải chờ quản trị (lặp lần 3: vòng 10, 11, 12) | **chặn việc** |
   | Tin chuông "Thử Sản Xuất thêm bạn vào [Sản xuất #40]" bấm không mở gì (đội lắp không xem được SX) | gây phiền |
   | Bình luận @ của Sale (deal) và Xưởng (thẻ SX) không tới đội lắp; đội lắp không đọc được | gây phiền |
   | Thẻ Lắp đặt không tự kéo Sale, Xưởng làm thành viên → không @ được họ (xem L7) | gây phiền |
   | Thẻ ghi "Lắp đặt tạm · chờ xưởng bàn giao" trong khi xưởng tin là đã bàn giao | nhỏ (chờ xưởng đối chiếu) |
6. **Đề xuất:** bàn giao Lắp đặt bắt buộc chọn đội (hoặc lấy người ghi ở ghi chú VC / người mặc định của cột Tiếp nhận); thẻ sinh ra tự thêm Sale phụ trách deal và quản đốc xưởng làm "Tham gia".
   Giữ như cũ: vẫn cho tạo "Chưa giao", nhưng báo chuông cho người có quyền giao việc Lắp đặt và hiện thẻ ở ô "Chưa nhận" của trang Lắp đặt.
7. **Trao đổi:** Xưởng đánh thức (SendMessage) 22:42; tin chuông của xưởng không tới. PM đánh thức sau khi giao. Đội lắp bình luận @Tất cả ở #5 lúc 22:55 (xem L2, L7).

## L2 — Điều phối sửa lịch lắp (ngày + giờ) (lượt 1)

1. **Diễn biến** (thẻ #5)
   - Khối Lệnh lắp đặt có ô **Ngày lấy hàng / Giờ lấy hàng** sửa được, và dòng "Ngày lắp: 20/12/2026 08:00 (Sale hẹn khách)" kèm nút **"Xin dời ngày lắp"** (đội lắp không sửa thẳng ngày lắp).
   - Đổi lấy hàng 19/12 08:00 → **18/12 14:30**: ô "Lý do đổi lịch đã hẹn \*" tự hiện, nút "Lưu lịch lấy hàng" xám tới khi có lý do. Ghi lý do → Lưu **một lần là ăn** (22:50). Đầu thẻ "Lấy hàng 18/12 14:30 · còn 7 ngày".
   - Tải lại trang: vẫn 18/12 14:30. Lịch lắp tuần: "Giao #5 **14:30**" ở ô 18/12. **Giờ không lệch.** ✅
   - Lịch sử: "Sửa giờ giao, ngày giao · Lý do: Đổi lịch lấy hàng: [THỬ-V12-L] L2: …" (22:50). Vẫn không ghi ngày cũ → mới (chỉ có trong chữ lý do mình gõ).
   - "Xin dời ngày lắp": hộp có Ngày lắp mới \*, Bên gây trễ \* (Khách / Nội bộ / Bên thứ ba), Lý do \*; câu "Gửi Sale phụ trách deal … Sale duyệt thì ngày lắp đổi cả chuỗi, xưởng và đội lắp được báo". **Không có ô giờ lắp.**
     Gửi 20/12 → 21/12, Nội bộ (22:51) → nút đổi thành "Đã gửi đề nghị". Lịch sử thẻ **không thêm dòng** cho đề nghị này.
   - Hỏi Sale, Xưởng ở bình luận 22:55. **Sale trả lời (bình luận 23:15, chuông đội lắp có tin @, bấm mở đúng #5):**
     chuông Sale có cả tin đổi lấy hàng (22:50) và tin đề nghị dời (22:51) + mục "Đề nghị đổi hạn chờ bạn duyệt"; thẻ SX #40 hiện "LẤY HÀNG 18/12 14:30" đúng giờ; deal #451 không có ô lấy hàng; Sale mở được #5.
     23:11 Sale **duyệt** dời 20/12 → 21/12; 23:13 Sale tự dời từ deal 21/12 → 22/12 08:00 (S11).
   - Phía đội lắp: chuông có **2 tin mỗi lần dời** (một cho "Lắp đặt #5", một cho "Sản xuất #40" — đội lắp không mở được SX, tin thứ hai thừa). Thẻ #5: ngày lắp 22/12 08:00, Lịch công đoạn tính lại (Giao hàng 21/12, Lắp 22/12), Lịch lắp tuần 21–27/12 hiện "Lắp #5 08:00" ngày 22/12. ✅
     Nhưng **hạn thẻ #5 vẫn 19/12** và **lấy hàng vẫn 18/12 14:30**, không dời theo (Sale cũng thấy trong hộp xem trước khi duyệt). Lịch sử #5 lên 8 dòng.
   - 23:16 trả lời Sale ở bình luận #5.
   - Xưởng chưa trả lời phần (3) "Xưởng mở được #5 không".
2. **Mức kết cục: Khỏi một phần.** Lỗi QLCV1 (lưu lỗi ngầm, giờ lệch, deal / SX không thấy ngày mới) không lặp: lưu ăn ngay, 14:30 giữ đúng, SX #40 thấy giờ mới, Sale nhận chuông. Còn sót ở hạn thẻ và giờ lắp (bảng dưới).
3. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Sale dời ngày lắp 20 → 22/12: **hạn thẻ Lắp đặt (19/12) và lấy hàng (18/12) không dời theo**; lịch công đoạn đã ghi "Giao hàng 21/12" mà ô lấy hàng vẫn 18/12 → hai số lệch nhau trên cùng thẻ | gây phiền |
   | Mỗi lần dời ngày lắp, đội lắp nhận 2 tin (Lắp đặt #5 + Sản xuất #40); tin SX bấm không mở được | nhỏ |
   | Đội lắp không đổi được **giờ lắp**; hộp "Xin dời ngày lắp" chỉ có ngày | gây phiền |
   | Đề nghị dời ngày lắp không ghi vào Lịch sử thẻ Lắp đặt | nhỏ |
   | Lịch sử đổi lịch lấy hàng không ghi ngày giờ cũ → mới | nhỏ (lặp vòng 11) |
4. **Đề xuất:** hộp xin dời thêm ô giờ; Lịch sử ghi "Lấy hàng 19/12 08:00 → 18/12 14:30" và "Xin dời lắp 20/12 → 21/12 (chờ Sale)". Giữ như cũ: chỉ thêm ngày cũ / mới vào dòng Lịch sử.

## L3 — SX đã giao, Lắp đặt chưa tiếp nhận (lượt 1)

1. **Diễn biến**
   - Trước khi tiếp nhận (22:46–22:48): thẻ #5 ô "Hạn cột · Tiếp nhận: Chưa có", Quá hạn 0, trang **Hạn** (7 ngày tới) không có #5, Tổng quan "Không có thẻ quá hạn". Không báo trễ oan. ✅
     Nhưng hạn lắp 20/12 còn 9 ngày, nên **chưa thử được** trường hợp quá hạn thật (không đổi được ngày về quá khứ).
   - 23:01 Kanban → #5 → Chuyển giai đoạn → **Lắp đặt**: bị chặn, dải đỏ rõ ràng *"Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất [Sản xuất #40] … đang ở 'Kiểm tra chất lượng'). Chờ xưởng tới cột 'Bàn giao Lắp đặt' rồi mới chuyển cột"*.
     Kéo thả thẻ sang cột khác: không có phản hồi.
   - 23:02 bình luận @Tất cả nhờ Xưởng đưa SX #40 tới "Bàn giao Lắp đặt".
   - Xưởng báo (SendMessage): SX #40 đã ở cột cuối "Hoàn thành – đóng gói" từ 23:18; Sản xuất **không có cột tên "Bàn giao Lắp đặt"** (câu báo chặn nói sai tên cột).
   - 23:23 tải lại: khối Lệnh lắp đặt hết dòng "Lắp đặt tạm", ghi SX #40 "Hoàn thành – đóng gói". Chuyển giai đoạn → **Lắp đặt**: được ngay, nhảy thẳng từ Tiếp nhận (Lên lịch giao, Vận chuyển tự đánh dấu xong).
   - Sau khi sang cột Lắp đặt: "Hạn cột · Lắp đặt: Chưa có"; ô **Lấy hàng vẫn đếm "18/12 14:30 · còn 7 ngày"** dù thẻ đã qua Vận chuyển; **hạn thẻ vẫn 19/12**, trước ngày lắp 22/12 (Sale đã dời).
2. **Mức kết cục: Khỏi một phần.** Không báo trễ oan lúc chưa tiếp nhận ✅; cổng chặn chuyển cột khi xưởng chưa xong có câu báo rõ ✅.
   Chưa thử được quá hạn thật (ngày còn xa). Nhìn số trên thẻ thì **19/12 thẻ sẽ hiện quá hạn** trong khi lắp là 22/12 → gần như chắc sẽ báo trễ oan (cùng gốc với L2: hạn thẻ không dời theo ngày lắp).
3. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Hạn thẻ Lắp đặt 19/12 không dời theo ngày lắp 22/12 → sẽ báo quá hạn oan từ 19/12 | gây phiền (chưa xảy ra, suy từ số) |
   | Ô Lấy hàng vẫn đếm ngược sau khi thẻ đã qua Vận chuyển | nhỏ |
   | Câu chặn ghi "Chờ xưởng tới cột 'Bàn giao Lắp đặt'" nhưng Sản xuất không có cột tên đó (cột cuối là "Hoàn thành – đóng gói") | gây phiền (xưởng không biết phải làm gì) |
   | Cho nhảy Tiếp nhận → Lắp đặt, tự đánh dấu xong Lên lịch giao và Vận chuyển, không hỏi | nhỏ |
4. **Đề xuất:** dời ngày lắp thì dời luôn hạn thẻ Lắp đặt (= ngày lắp) và hỏi có dời lấy hàng không; câu chặn lấy đúng tên cột cuối của Sản xuất. Giữ như cũ: chỉ sửa tên cột trong câu báo.
5. **Trao đổi:** bình luận @Tất cả 23:02 → Xưởng trả lời bằng SendMessage (không thấy bình luận trả lời của Xưởng trên #5).

## L5 — Phát sinh khối Lắp đặt, chọn người công ty lắp (lượt 1)

1. **Diễn biến**
   - Đội lắp **không mở được deal** (không có CRM), nên thử trên thẻ Lắp đặt #5 → tab Phát sinh → **Phân công phát sinh → Thêm phân công**.
   - Hộp: Tiêu đề, Mô tả, Nguồn (Phát sinh từ khách / Lỗi từ nhân viên), **Khối phân công** (CRM / Xưởng / Lắp đặt), Loại phát sinh, Bộ phận, Hạn (ngày, giờ), Người chịu trách nhiệm chính \*, Người giám sát, Người thực hiện.
   - Chọn khối Lắp đặt: danh sách người = **thành viên của thẻ** (Thử Lắp Đặt, Thử Sale, Thử Sản Xuất). Chọn Bộ phận "Vận chuyển - Lắp đặt" → chỉ còn "Thử Lắp Đặt · Vận chuyển - Lắp đặt". ✅
   - Tạo `[THỬ-V12-L] L5 phát sinh khối Lắp đặt: khách xin thêm 1 kệ góc`, hạn 17/12 10:00 → "Đã tạo phân công" (22:56).
   - Trước khi thêm thành viên (lúc thẻ chỉ có 1 người), danh sách ghi "Chưa có thành viên phù hợp" khi chưa chọn khối.
2. **Mức kết cục: Khỏi một phần.** Chọn được người đội lắp, lọc theo bộ phận đúng.
   **Không thử được** phần "người công ty lắp **khác** công ty deal": dev chỉ có một công ty (Nhôm Kính Phúc Đạt) cho cả deal và Lắp đặt, và đội lắp không mở được deal.
3. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Danh sách người chỉ lấy **thành viên thẻ**; thẻ Lắp đặt sinh ra 0 thành viên (L1) → không chọn được ai cho tới khi thêm tay | gây phiền |
   | Phân công tạo xong nằm ở khối "Phân công phát sinh", còn ô "Phát sinh (0)" vẫn 0 → hai chỗ tên gần giống, dễ tưởng chưa ghi | nhỏ |
4. **Đề xuất:** khi chọn Bộ phận, cho chọn cả người trong bộ phận đó dù chưa là thành viên (tự thêm làm thành viên). Giữ như cũ: thêm câu "Chỉ hiện thành viên của thẻ — thêm ở tab Thành viên".

## L7 — Bình luận và tài liệu trên thẻ Lắp đặt (lượt 1)

1. **Diễn biến**
   - Tab Tài liệu #5: khối **"Tài liệu từ CRM: Sale chưa chia sẻ tài liệu nào từ deal (bản vẽ, số đo, hình ảnh…)"** và khối Tệp trống. Không có bản vẽ để xem (Chrome không gắn được tệp, Sale chưa chia sẻ).
   - Thẻ #5 **không hiện giá bán, tiền cọc**: chỉ có Hạng mục (Tủ bếp thử V12 · 1 cái; Tủ áo thử V12 · 1 cái), địa chỉ, "Xem SĐT". ✅
   - Mô tả thẻ ghi tên khách dạng **"Khách: [. a. T. M. Hai"** (tên viết tắt bị cắt lệch vì tên deal bắt đầu bằng "[THỬ-V12]") — nhỏ.
   - Bình luận: thẻ chỉ có bình luận đặt **trên chính thẻ Lắp đặt**. Bình luận Sale viết ở deal #451, Xưởng viết ở SX #40 **không thấy** từ thẻ #5, và đội lắp không mở được hai thẻ đó.
   - Thành viên (1) lúc nhận thẻ → @ chỉ có "Tất cả" và "Nguyễn Quản Trị". Đội lắp tự **Thêm thành viên** Thử Sale + Thử Sản Xuất (22:53; phải bấm "Đưa 2 người vào danh sách chờ" rồi mới "Thêm 2 thành viên").
     Sau tải lại, @ có **Thử Sale** nhưng **không có Thử Sản Xuất** (gõ "@Sản" không ra ai) dù Xưởng là thành viên → phải dùng @Tất cả.
   - Bình luận @Tất cả lúc 22:55 và 23:02 gửi được.
2. **Mức kết cục: Khỏi một phần.** Không lộ giá ✅; bình luận trên thẻ dùng được. Còn: không thấy bình luận ở deal / thẻ SX, không @ được Xưởng, tài liệu chưa thử được.
3. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Bình luận ở deal và thẻ SX không tới / không đọc được từ thẻ Lắp đặt; ba thẻ một dự án là ba luồng bình luận tách nhau | gây phiền |
   | Thử Sản Xuất là thành viên nhưng không có trong danh sách @ | gây phiền |
   | Tài liệu (bản vẽ) chỉ có khi Sale chủ động chia sẻ; chưa thử được | không thử được |
   | Tên khách viết tắt bị lệch "[. a. T. M. Hai" | nhỏ |
4. **Đề xuất:** tab Bình luận thẻ Lắp đặt có mục "Bình luận ở deal / SX" (chỉ đọc). Danh sách @ lấy đủ thành viên. Giữ như cũ: giữ ba luồng riêng, chỉ sửa danh sách @.

## L6 — Tạo sự kiện / lịch lắp mới (lượt 1)

1. **Diễn biến**
   - Trang Lịch lắp tuần (Lắp đặt – Vận chuyển) **không có nút tạo**. Câu trên trang: ngày lắp đặt ở deal (Sale chốt), ngày lấy hàng ở thẻ Lắp đặt.
   - Đổi phân hệ → **Sự kiện – Lịch lắp đặt** → "Tạo thẻ". Hộp có: Tiêu đề, SĐT khách, Người phụ trách, Hạn chót (chỉ ngày), Ưu tiên, Giá trị, Mô tả.
     **Không có ô giờ, địa chỉ, không gắn được với thẻ Lắp đặt / deal.**
   - Gõ `[THỬ-V12-L] L6 lịch hẹn lắp thử`, SĐT `0900000127`, hạn 17/12/2026 → Tạo (22:06). Mở ngay thẻ **Sự kiện #7**, tên tự nối "— 0900000127", cột "Lên lịch".
   - Tab **Lịch** của Sự kiện: thẻ hiện **ngay** ở ô 17/12, không phải tải lại. ✅
   - Quay lại Lắp đặt – Vận chuyển → Lịch lắp tuần → tuần 14–20/12: vẫn 4 lượt cũ, ô Thứ Năm 17/12 "Không có lịch". **Sự kiện #7 không hiện trên Lịch lắp tuần.**
2. **Mức kết cục: Khỏi một phần.** Lỗi QLCV1 (tạo xong không thấy trên lịch, phải tạo lại) **không lặp** ở lịch của chính phân hệ Sự kiện.
   Nhưng có hai lịch tách nhau: Lịch lắp tuần (đội lắp dùng hằng ngày) không thấy sự kiện; lịch Sự kiện không thấy ngày giao / lắp của thẻ Lắp đặt.
3. **Chức năng dùng tới:** Sự kiện → Tạo thẻ, tab Lịch; Lắp đặt → Lịch lắp tuần.
4. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Sự kiện không hiện trên Lịch lắp tuần; điều phối phải xem hai lịch | gây phiền |
   | Hộp tạo sự kiện không có giờ hẹn, địa chỉ, không gắn deal / thẻ Lắp đặt; "Hạn chót" đóng vai ngày hẹn | gây phiền |
   | Lịch lắp tuần không có nút tạo lịch; người mới không biết phải sang phân hệ khác | nhỏ |
5. **Đề xuất:** Lịch lắp tuần hiện cả thẻ Sự kiện (nhãn "Hẹn") của cùng công ty. Hộp tạo sự kiện thêm Giờ, Địa chỉ, ô chọn deal.
   Giữ như cũ: để hai lịch riêng, chỉ thêm một dòng trên Lịch lắp tuần "Lịch hẹn khác: xem Sự kiện – Lịch lắp đặt" kèm đường dẫn.
6. **Trao đổi:** không cần.

   - **Bổ sung 22:57:** trên thẻ Lắp đặt #5 → tab Phát sinh → khối **Lịch hẹn → "Tạo lịch hẹn"** có đủ Ngày, Giờ bắt đầu / kết thúc, Địa điểm, Loại sự kiện (Lắp đặt, Khảo sát, Bàn giao, Bảo hành, Gặp khách).
     Tạo `[THỬ-V12-L] L6b hẹn khảo sát trước lắp` 16/12 09:00–10:00 → hiện ngay trong khối Lịch hẹn (Sự kiện #8). Lịch lắp tuần 14–20/12 tải lại: ô 16/12 vẫn "Không có lịch". **Lịch hẹn gắn thẻ Lắp đặt cũng không lên Lịch lắp tuần.**
     → Mức giữ nguyên **Khỏi một phần**; dòng "không có ô giờ" ở bảng trên chỉ đúng với "Tạo thẻ" ở phân hệ Sự kiện, đường "Tạo lịch hẹn" trên thẻ thì có giờ, địa điểm.

## L4 — Ô đếm ở Lắp đặt (lượt 1)

1. **Diễn biến** (22:46–22:48, #5 đang "Chờ tiếp nhận", chưa bấm Tiếp nhận)
   - Kanban: Việc đang mở **3** (+1 mới hôm nay) · Chưa nhận 0 · Quá hạn 0. Cột Tiếp nhận 1 (#5, nhãn "Chờ tiếp nhận"), Lắp đặt 2.
   - Tổng quan: Đang xử lý 3. Phễu: **Tiếp nhận 1 (33%)**, Lắp đặt 2 (67%). Quá hạn 0, Chưa giao phụ trách 0. **Không có ô "đang vận chuyển" / "đang lắp"** riêng.
   - Bảng điều phối 14–20/12: hàng Thử Lắp Đặt có "Lấy #5 08:00" (19/12) và "Lắp #5 08:00" (20/12), ô 19/12 viền vàng "Trùng: 2 thẻ lắp cùng ngày" (#1, #3 lắp; #5 chỉ lấy hàng). Ô của #5 **không có dấu "chờ tiếp nhận"**.
   - Lịch lắp tuần 14–20/12: 6 lượt (thêm Giao + Lắp của #5), dòng #5 ghi **"Tiếp nhận · Thử Lắp Đặt"** (tên cột hiện rõ).
2. **Mức kết cục: Đã khỏi.** Lỗi QLCV1 (thẻ chờ tiếp nhận bị đếm vào "đang vận chuyển / đang lắp") không lặp: phễu và Kanban tách riêng cột Tiếp nhận, không có ô nào gộp nó vào "đang lắp".
3. **Chỗ còn sót**
   | Chỗ | Mức |
   |---|---|
   | Ô "Chưa nhận" nghĩa là "chưa có phụ trách", không phải "chưa tiếp nhận" → thẻ chờ tiếp nhận vẫn hiện 0; người đọc dễ hiểu nhầm | nhỏ |
   | Bảng điều phối không đánh dấu ô của thẻ chưa tiếp nhận (Lịch lắp tuần thì có) | nhỏ |
   | "Đang xử lý 3" gộp cả thẻ chưa tiếp nhận (hợp lý nếu hiểu là "đang mở") | nhỏ |
4. **Đề xuất:** đổi chữ ô thành "Chưa giao" và thêm ô "Chờ tiếp nhận". Giữ như cũ: chỉ thêm dòng phụ "chưa có người phụ trách" (đã có) và nhãn "Chờ tiếp nhận" trên ô Bảng điều phối.
