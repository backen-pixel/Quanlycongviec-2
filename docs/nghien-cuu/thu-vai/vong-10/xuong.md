# Vòng 10 — Biên bản vai Quản đốc xưởng

Tài khoản **Thử Sản Xuất**, công ty Nhôm Kính Phúc Đạt, dev, 10/12/2026, `http://xuong.localhost:5174` (Chrome "Browser 1", tab riêng).
Chỉ bấm, gõ, chọn trên giao diện. Không API, không SQL, không JavaScript trong trang, không sửa code.
Dự án chung: deal #413 `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười`; thẻ Sản xuất **#32**.

| Lượt | Tình huống | Trạng thái | Chặn việc |
|---|---|---|---|
| L1 | X1 (tiếp nhận, xếp kế hoạch, sức làm) | **Xong** ~10:28–10:35 | 0 (2 gây phiền) |
| L1 | X2 (yêu cầu vật tư) | **Xong**, báo K ~10:50 | 0 (2 gây phiền) |
| L1 | X3 (kéo nhầm cột, lùi lại) | **Xong** ~10:36 | 0 (2 gây phiền) |
| L1 | S3 phía xưởng (khách bớt tủ áo) | **Xong phần xưởng** ~10:41; **kẹt**: xưởng không bỏ được hạng mục, không đọc được lời Sale | 1 chặn việc (một phần) |
| L1 | X4 (khách đổi màu cánh khi đã cắt) | **Xong** ~10:44; kẹt nhỏ ở "Việc giao cho xưởng" không hiện | 0 (3 gây phiền) |
| L1 | X5 (xin dời ngày lắp) | **Đã gửi đề nghị** ~10:50, chờ duyệt | 0 (1 gây phiền) |
| L1 | X5 (kết quả) | Đề nghị dời 22/12 **được duyệt** (tin Sale); thẻ đã tự dời lịch theo | 0 |
| L1 | S5 phía xưởng (khách hoãn, thử kéo thẻ khi tạm dừng) | **Xong** ~10:55: bị chặn đúng, có banner; chờ Sale mở lại | 0 (3 gây phiền) |
| L1 | S3 (cập nhật) | PM ghi hộ lời Sale lên thẻ 10:53: bỏ Tủ áo 40 tr; phụ kiện giữ/trả chưa ai trả lời. Hạng mục SX vẫn còn tủ áo | 1 (còn) |
| L1 | X6 (bàn giao Lắp đặt) | **Xong** ~10:57, báo L/Sale/PM | 0 (2 gây phiền) |
| L1 | SX #32 → Hoàn thành; L4 (phân công "thiếu đá"); #33 đơn làm lại → Hoàn thành | **Xong** ~11:05–11:20 | 1 (phân công đội lắp giao xưởng không hiện) |
| L2 | X7 (kệ gia vị S8, bàn giao Lắp lần 2 từ #33) | **Xong**: không có bàn giao riêng, #33 "đi theo #2", kệ phải tạo thẻ #34 | 0 (3 gây phiền) |
| L3 | X8 (#34 → Hoàn thành, bàn giao Lắp đặt) | **Xong** phía SX 11:55; **không bàn giao được** | 1 |

## Tổng kết chặn việc (vòng dừng sau lượt 3)

**Lượt 1 — 2 chặn việc (một phần).**
1. **Việc giao chéo từ deal/đội lắp không tới xưởng**: việc "Kiểm màu cánh" (Sale), Mô tả bỏ tủ áo 40 tr (S3), phân công "thiếu đá" (L4) đều **không hiện** ở thẻ SX (tab Phát sinh/Công việc), Việc của tôi, Quản lý phát sinh; chuông có tin "Bạn có việc mới" nhưng **bấm không mở đâu**. Xưởng chỉ biết nhờ SendMessage/PM ghi hộ. Xưởng không đọc được bình luận ở deal.
2. **Xưởng không có nút bỏ/giảm hạng mục** trên lệnh (Tủ áo vẫn trên lệnh khi đóng gói; hộp Đơn phát sinh vẫn liệt kê tủ áo).

**Lượt 2 — 0 chặn việc mới, 3 gây phiền.** Đơn làm lại không thêm được hạng mục (phải tạo thẻ #34); đơn làm lại không có tiền (kệ 6 tr); bàn giao lần 2 không chọn được người nhận (đi theo thẻ lắp #2).

**Lượt 3 — 1 chặn việc.** #34 (gốc #33) không đường tới đội lắp: không bàn giao, không "đi theo #2", chuông không báo; xưởng vẫn đóng gói được.

**Gây phiền lặp lại ở mọi lượt:** chuyển cột nhảy cóc không cảnh báo (còn vật tư thiếu, hạng mục đã bỏ, kết thúc sớm hơn kế hoạch); chuông cuối danh sách dài; trang tải chậm 10–25 giây; gửi bình luận/Tiếp nhận có lúc không ăn lần đầu; xưởng không @ được kế toán nếu chưa là thành viên thẻ.

**Đạt:** Tạm dừng (banner + chặn chuyển cột, ẩn nút vật tư); lùi cột đòi lý do; Xin dời ngày lắp được duyệt và lịch dời theo; Đơn phát sinh tạo được đơn làm lại; chuông có tin riêng đúng lúc cho vật tư đặt/đã về.

**Không làm thêm** sau lệnh dừng của PM (không thao tác nào ngoài chốt biên bản này).

## X1 — Tiếp nhận lệnh, xếp Kế hoạch sản xuất, nhập sức làm (L1)

1. **Diễn biến.** Tin Sale "Có bình luận mới ở deal #413" tới bằng SendMessage; **chưa mở deal** nên chưa đọc bình luận Sale. Mở trang chủ → bấm chuông (72 tin): đầu danh sách có mục **"Xưởng cần xử lý (16)"**, dòng đầu `#32 [THỬ-V10]… Chưa tiếp nhận lệnh · chưa giao`. Bấm → mở SX #32 ở tab Công việc (tải ~5 giây, có lúc trắng). Cột trái "Lệnh sản xuất": nút **Tiếp nhận** (lệnh #413) → bấm 10:28. Thẻ tự gán phụ trách = Thử Sản Xuất, hiện "Cọc: Đã thu", "Xưởng dự kiến xong 17/12", "Ngày lắp 19/12 (Sale hẹn khách)". Bấm liên kết **Kế hoạch** → trang Kế hoạch sản xuất. Ô **Sức làm** (đơn/ngày) gõ 3, Tab → các ngày hiện "x/3", ngày vượt đỏ (16/12 và 19/12 = 5/3). #32 nằm ở cột T5 17/12 (3/3, đầy), ghi "Lắp 19/12".
2. **Kết cục.** Xong. Lệnh đã tiếp nhận, có ngày xưởng xong 17/12, sức làm lưu.
3. **Chức năng.** Chuông → Xưởng cần xử lý; Tiếp nhận; Kế hoạch sản xuất; ô Sức làm.
4. **Hướng dẫn "?".** Không cần mở; nút "Tiếp nhận" tự giải thích.
5. **Chưa giải được.**
   - **Gây phiền:** tin chuông không có bình luận của Sale; chuông chỉ liệt kê lệnh chưa nhận (16 dòng, lẫn thẻ thử cũ V7–V9, #32 đầu). Muốn đọc lời dặn Sale phải tự mở deal #413. Tin SendMessage nói "ở deal", thẻ SX #32 lúc đó bình luận = 0.
   - **Gây phiền:** layout cột trái nhảy sau khi tiếp nhận (hiện thêm dòng "Cọc"), nút "Kế hoạch" dịch xuống ~26px; bấm theo vị trí cũ trượt. Đầu thẻ lúc tải lại thoáng hiện "Hạn cột: Chưa có / Xưởng xong: Chưa xếp" rồi mới hiện 17/12 (đọc nhầm nếu nhìn sớm).
   - **Nhỏ:** sức làm là ô chung của công ty, không ghi ai nhập / lúc nào; #32 vào 17/12 làm ngày đó đủ 3/3 mà không báo gì.
6. **Đề xuất.** Chuông dự án thêm dòng "có bình luận mới ở deal/thẻ #…" cho lệnh đã tiếp nhận. Giữ như cũ: xưởng tự mở deal.
7. **Trao đổi.** Nhận: SendMessage của Sale (tới lúc xưởng đang chờ). Viết: bình luận SX #32 @Thử Sale, @Nguyễn Quản Trị báo X1 xong. Gửi xong ô trống, đếm "Bình luận (1)"; nội dung chưa hiện (giống vòng 9).

## X2 — Yêu cầu vật tư (L1)

1. **Diễn biến.** Cột trái SX #32, kéo xuống dòng "Vật tư cần mua": máy **đã tự sinh sẵn 2 dòng** từ báo giá — "Đá mặt bếp 1 cái · Đá · Chờ mua" và "Phụ kiện bếp + tủ áo 1 cái · Phụ kiện · Chờ mua" (cần 17/12, người tạo Thử Sale). Nút "Phụ kiện & đá từ báo giá" **biến mất** (không còn gì để sinh). Bấm **Yêu cầu vật tư** → khung gõ: chọn vật tư ngoài danh mục, tên `[THỬ-V10] Ván MDF chống ẩm 17mm`, số lượng 6, ĐVT tấm, ngày cần 13/12/2026 → **Gửi yêu cầu**. Dòng thứ 3 hiện "6 tấm · Chờ mua · cần 13/12/2026 · Thử Sản Xuất".
   Báo kế toán: Thành viên (2) chưa có Thử Kế Toán nên "@" chỉ ra Nguyễn Quản Trị / Thử Sale → Thêm thành viên → tìm "Thử Kế" → tích → "Đưa 1 người vào danh sách chờ" → "Thêm 1 thành viên" → Thành viên (3). **Tải lại trang** (F5), gõ "@Th" → **Thử Kế Toán hiện ngay** (khác vòng 9: không cần xoá gõ lại). Chọn, gõ nội dung, Enter; ô trống ngay, tải lại thấy "Bình luận (2)".
2. **Kết cục.** Xong phía xưởng: 3 dòng Chờ mua (2 máy sinh + 1 xưởng thêm). Đánh thức K và PM.
3. **Chức năng.** Vật tư cần mua → Yêu cầu vật tư; Thành viên → Thêm thành viên; Bình luận @.
4. **Hướng dẫn "?".** Không cần mở.
5. **Chưa giải được.**
   - **Gây phiền:** như vòng 9, xưởng không @ được kế toán nếu chưa là thành viên thẻ; vẫn phải thêm thành viên 2 bước rồi tải lại trang. Ghi nhận **chưa sửa** sau vòng 9.
   - **Gây phiền:** phần "Phụ kiện & đá từ báo giá" đã sinh sẵn lúc bàn giao nên xưởng không biết máy đã sinh; không có chỗ xem "sinh từ lệnh nào" ngoài người tạo Thử Sale. Không phân biệt dòng máy sinh / xưởng thêm ngoài tên người.
   - **Nhỏ:** khung yêu cầu trong cột trái hẹp, tên vật tư bị cắt. Sau khi gửi khung đóng, cột trái cuộn về giữa (phải cuộn tìm lại).
6. **Đề xuất.** Danh sách "@" có thêm "Người mua hàng của công ty". Giữ như cũ: thêm thành viên tay.
7. **Trao đổi.** Viết: bình luận SX #32 @Thử Kế Toán (gửi 10:5x). Đánh thức K (`local_b2ac770d…`) và PM. Nhận: chưa có.

## X3 — Kéo nhầm cột bỏ qua Kiểm tra chất lượng, rồi lùi lại (L1)

1. **Diễn biến.** Sản xuất → tab **Kanban**. Thẻ #32 ở "Tiếp nhận lệnh" (nhãn "Mới", "Chờ vật tư 3"). **Kéo thả bằng chuột qua công cụ không chạy** (hai lần, thẻ đứng yên; đây là hạn chế của công cụ Chrome, không kết luận về giao diện). Dùng nút **Chuyển giai đoạn** hiện khi chọn thẻ → danh sách "Chuyển sang": Bóc tách kỹ thuật / Gia công / Kiểm tra chất lượng → chọn **Kiểm tra chất lượng**. Thẻ sang cột ngay, **không cảnh báo, không hỏi lại**, dù (a) bỏ qua 2 giai đoạn, (b) còn 3 vật tư "Chờ mua". Mở thẻ: thanh tiến trình tick xanh cả bước 2 và 3 như đã làm xong.
   Lùi: Thao tác (7 nút: Đơn phát sinh, Đổi phụ trách, Lịch hẹn, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ) **không có lùi**. Bấm vào **chấm bước 1 "Tiếp nhận lệnh"** trên thanh tiến trình → hộp "Lý do lùi về giai đoạn…" (bắt buộc) → gõ lý do → Xác nhận. Thẻ về Tiếp nhận lệnh, bước 2–3 hết tick, Lịch sử (6).
2. **Kết cục.** Xong. Lùi được, có lý do ghi vào Lịch sử.
3. **Chức năng.** Kanban → Chuyển giai đoạn; thanh tiến trình bấm bước cũ → lý do lùi; Lịch sử.
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.**
   - **Gây phiền:** đi tới (nhảy cóc) **không bị chặn cũng không cảnh báo**, còn lùi lại đòi lý do. Bước nhảy bỏ qua Bóc tách/Gia công tick như đã xong, dễ bị Sale / PM đọc nhầm là xưởng đã làm. Còn 3 vật tư "Chờ mua" không cản việc chuyển Kiểm tra chất lượng.
   - **Gây phiền:** "lùi" nằm ở chỗ khó đoán (chấm bước trên thanh tiến trình), menu Thao tác không có; nút "Chuyển giai đoạn" ở Kanban cũng không liệt kê giai đoạn lùi.
   - **Nhỏ:** bấm một lần vào thẻ Kanban mở luôn chi tiết, nên nút Chuyển giai đoạn chỉ hiện khi rê chuột (không có trên cảm ứng).
6. **Đề xuất.** Khi chuyển nhảy cóc hoặc khi còn vật tư chưa về: hỏi lại một câu ("Bỏ qua Bóc tách, Gia công? Còn 3 vật tư chưa về"). Giữ như cũ: không hỏi.
7. **Trao đổi.** Viết: bình luận SX #32 @Thử Sale 10:36 (hiện ngay, đếm "Bình luận (3)", khác lần X2). Nhận từ PM: SendMessage giao X3. Sale chưa báo S3 / X4.

## S3 (phía xưởng) — Khách bớt tủ áo sau khi cọc, xưởng phải bỏ khỏi lệnh (L1)

1. **Diễn biến.** Nhận SendMessage Sale "bình luận mới ở deal #413… nhờ Xưởng bỏ phần tủ áo khỏi lệnh SX #32". Mở chuông (74 tin) ở trang Sản xuất: đầu danh sách vẫn là mục "Xưởng cần xử lý (15)" lẫn thẻ cũ; **cuộn xuống** mới thấy tin riêng:
   - 10:34 "Deal #413… có phát sinh giảm **'Kính không phí'** (khách bớt / đổi hạng mục) — hỏi Sale phần nào dừng trước khi làm tiếp SX #32";
   - 10:36 "Vật tư của SX #32 đã đặt mua — đơn DM-00003, hẹn giao 13/12" và "Vật tư 'Đá mặt bếp' đã về (đơn DM-00003)".
   Bấm tin phát sinh giảm → mở SX #32 ở tab **Công việc** (không phải Phát sinh/Bình luận). Tab Phát sinh: "Phát sinh (0)", "Phân công phát sinh" trống: phát sinh giảm của deal **không hiện trên thẻ SX**. Bấm thẻ CRM #413 ở "Hành trình deal" → không mở gì (xưởng không vào được deal) nên không đọc được bình luận của Sale. Mục Hạng mục vẫn đủ 4 dòng (Tủ bếp chữ U, **Tủ áo âm tường**, Đá mặt bếp, Phụ kiện bếp + tủ áo), mỗi dòng chỉ có nút "Ghi màu / mã vật liệu", **không có nút bỏ / giảm / đánh dấu dừng**. Trả lời ở Bình luận SX #32 @Thử Sale 10:41 (hiện ngay, Bình luận (5)): tạm dừng phần tủ áo, hỏi bỏ đúng hạng mục nào và phụ kiện đã đặt giữ hay trả.
2. **Kết cục.** Chưa giải xong: xưởng chỉ "dừng" bằng lời, hệ thống không phản ánh. Chờ Sale.
3. **Chức năng.** Chuông; tab Phát sinh; Hạng mục (ghi màu); Bình luận @.
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.**
   - **Chặn việc (một phần):** xưởng **không đọc được bình luận ở deal** (lời Sale) và **không có cách bỏ/giảm hạng mục** trên lệnh. Chỉ biết "có phát sinh giảm" qua chuông; muốn biết bỏ gì phải hỏi lại. Nếu Sale không viết lên thẻ SX thì xưởng cắt thừa.
   - **Gây phiền:** tên khoản trong chuông là "Kính không phí" (tên Sale đặt cho khoản phát sinh giảm?), không nhắc tủ áo; mở thẻ không thấy khoản đó ở tab Phát sinh (0).
   - **Gây phiền:** phụ kiện bếp + tủ áo đã đặt DM-00003; khi bớt tủ áo hệ thống không báo kế toán phần phụ kiện đã đặt có thể phải giảm/trả.
   - **Nhỏ:** tin SendMessage nói "deal #413" nhưng nội dung ở deal, không phải thẻ SX; tin chuông tới đúng lúc (~vài giây), mở thẻ ở tab Công việc.
6. **Đề xuất.** Phát sinh giảm của deal hiện lên tab Phát sinh của thẻ SX (đọc được) kèm hạng mục bị bớt; hạng mục có nút "Dừng / bỏ" cho xưởng. Giữ như cũ: Sale chép lời lên bình luận thẻ SX.
7. **Trao đổi.** Nhận: SendMessage Sale; chuông 10:34 (tin riêng) và 10:36. Viết: bình luận SX #32 @Thử Sale 10:41. Bình luận Sale trên thẻ SX: **chưa có**.

## X4 — Khách đổi màu cánh khi đã cắt: ghi phát sinh của xưởng (L1)

1. **Diễn biến.** Nhận 2 SendMessage của Sale (việc `/giao` "Kiểm màu cánh"; phát sinh giảm 40 tr HD-00052 + đổi màu, còn phải thu 65 tr). Chuông (75 tin, cuộn xuống) có tin 10:37 "**Bạn có việc mới:** Kiểm màu cánh tủ bếp với anh Mười (hạn 12/12/2026) — [CRM #413]". Bấm tin → chỉ **đánh dấu đã đọc, không chuyển trang** (ở lại dashboard). Mở Dự án → **Việc của tôi** (Làm mới): chỉ 2 việc cũ của thẻ #23; **không có "Kiểm màu cánh"**. Việc nằm trong deal CRM nên xưởng không thấy. Thẻ SX #32 tab Công việc cũng trống.
   Ghi phát sinh: SX #32 → tab **Phát sinh** → **Ghi phát sinh** → Loại (chỉ có **Sự cố xưởng**, không có loại "Khách đổi ý/đổi màu"), Ngày, **Tính phí**: Không phí / Có phí / Giảm tiền (hai cái sau mờ: cần quyền "Xem giá trị tiền" + "Chốt/thắng"), Ghi chú, tích **Ảnh hưởng hạn** + 2 ngày → Lưu phát sinh. Hộp **"Gia hạn theo phát sinh (+2 ngày)"**: hạn thẻ 17/12 → 19/12, bắt chọn "Bên gây trễ" (Khách / Nội bộ / Bên thứ ba) → chọn **Khách** → Gia hạn 1 thẻ. Kết quả: dòng phát sinh (Không phí · Ảnh hưởng hạn +2 ngày), và một **việc tự sinh "Gia hạn theo phát sinh…" giao Thử Sale (Chưa xem, hạn 12/12, Thẻ #413)**; Lịch sử (7).
2. **Kết cục.** Xong phía xưởng. Hạn chót thẻ 19/12.
3. **Chức năng.** Chuông; Dự án → Việc của tôi; Tab Phát sinh → Ghi phát sinh; Gia hạn theo phát sinh; Bình luận @.
4. **Hướng dẫn "?".** Không mở. Dòng "Ghi phát sinh có phí hoặc giảm tiền cần quyền…" đủ giải thích vì sao hai ô mờ.
5. **Chưa giải được.**
   - **Gây phiền (kẹt nhẹ):** việc Sale `/giao` "Kiểm màu cánh" **không hiện ở Việc của tôi** của xưởng; chuông báo "có việc mới" nhưng bấm không mở đâu. Xưởng không biết đến đâu mà làm / đóng việc. (Lần này đủ thông tin nhờ SendMessage + bình luận, nhưng không có chỗ đánh dấu xong.)
   - **Gây phiền:** loại phát sinh của xưởng chỉ có "Sự cố xưởng" (lỗi xưởng), nên đổi màu do khách phải đội tên "sự cố"; phải ghi chú tay "không phải lỗi xưởng". Trong khi hộp gia hạn mới hỏi "Bên gây trễ" thì loại đã gán sẵn.
   - **Gây phiền:** gia hạn thẻ lên **19/12 = đúng ngày lắp**, hệ thống không cảnh báo hết ngày giao hàng. Đầu thẻ cùng lúc hiện "XƯỞNG XONG 17/12" (ngày kế hoạch) và "hạn thẻ 19/12": hai mốc lệch nhau.
   - **Nhỏ:** xưởng không tự ghi tiền; số tiền phát sinh đổi màu (nếu có) phải để Sale/kế toán.
6. **Đề xuất.** Việc giao chéo từ deal hiện trong Việc của tôi của xưởng (hoặc tab Công việc của thẻ SX); thêm loại phát sinh "Khách đổi ý". Hộp gia hạn cảnh báo nếu hạn mới ≥ ngày lắp. Giữ như cũ: Sale nhắn qua bình luận.
7. **Trao đổi.** Nhận: 2 SendMessage Sale; chuông 10:37 (có tin riêng, bấm không mở); bình luận Sale trên thẻ SX **chưa có**. Viết: bình luận SX #32 @Thử Sale 10:44 (hiện ngay, Bình luận (6)). Máy chủ chậm: mở thẻ ~25 giây có lúc kẹt màn "Đang mở QLCV2…".

## X5 — Không kịp ngày, xin dời ngày lắp (L1)

1. **Diễn biến.** Nhận SendMessage Sale (lời dặn bỏ "Tủ áo âm tường" 40 tr + đổi màu nằm trong **Mô tả** của việc "Kiểm màu cánh" ở Phân công phát sinh; Sale không mở được thẻ SX; dời ngày lắp thì xưởng gửi đề nghị, PM duyệt). Tìm lời dặn ở chỗ xưởng có: thẻ SX tab Phát sinh → "Phân công phát sinh": **"Chưa có phân công phát sinh nào"**; Dự án → Việc của tôi: chỉ 2 việc thẻ #23; Dự án → Quản lý phát sinh: chỉ 1 mục cũ (#10) → **việc Sale giao không hiện ở đâu với xưởng; Mô tả không đọc được**. Xưởng chỉ biết nhờ SendMessage + (tin chuông bấm không mở).
   Xin dời: thẻ SX cột trái "Ngày lắp 19/12 (Sale hẹn khách)" → **Xin dời ngày lắp** (tooltip "Xin Sale dời ngày lắp của deal") → hộp "Xin dời ngày lắp 19/12 → …": "Gửi **Sale** phụ trách deal. **Sale duyệt** thì ngày lắp đổi cả chuỗi, xưởng và đội lắp được báo". Điền Ngày lắp mới 22/12/2026, Bên gây trễ = Khách, Lý do → **Gửi đề nghị**. Thẻ đổi thành "Đã gửi đề nghị", ngày lắp vẫn 19/12.
2. **Kết cục.** Đã gửi; chưa biết ai duyệt (xem nhận định).
3. **Chức năng.** Xin dời ngày lắp; Hạn; Bình luận @.
4. **Hướng dẫn "?".** Không mở; câu đầu hộp giải thích đủ.
5. **Chưa giải được.**
   - **Chặn việc (đã nêu ở S3/X4):** lời dặn của Sale (hạng mục bỏ) nằm trong Mô tả việc giao chéo, xưởng **không đọc được**.
   - **Gây phiền:** **người duyệt lệch**: hộp nói "Sale duyệt"; Sale và HUONG-DAN (P3) nói "PM duyệt ở chuông hoặc /projects/deadlines". Xưởng không biết đề nghị đang nằm ở ai. Sale lại chưa duyệt vì chưa hỏi khách.
   - **Nhỏ:** xưởng chưa thấy cách xem trạng thái đề nghị ngoài chữ "Đã gửi đề nghị"; không rút lại được (chưa thử).
6. **Đề xuất.** Hộp ghi rõ "Sale duyệt, PM thấy" hoặc đổi người duyệt cho khớp; có nút "Rút đề nghị".
7. **Trao đổi.** Viết: đề nghị dời 22/12 (10:50). Bình luận + đánh thức Sale và PM.

## X6 — Bàn giao Lắp đặt (L1)

1. **Diễn biến.** Sale nhắn "đề nghị dời lắp 19→22/12 đã được duyệt". Mở lại thẻ #32: Ngày lắp **22/12**, lịch công đoạn tự dời (Kế hoạch ≤16/12, Gia công 17–18/12, Hoàn thiện 19–20/12, Giao hàng 21/12, Lắp đặt 22/12), "Xưởng xong 19/12" (kế hoạch trước là 17/12). Tab Phát sinh → Hành trình deal → cột Lắp đặt → **Bàn giao Lắp đặt** → hộp: Đơn vị lắp đặt (mặc định Công ty Nhôm Kính Phúc Đạt), **Ngày giao hàng*** (nhắc "Ngày lắp theo deal 22/12/2026"), Giờ lấy hàng, Ghi chú vận chuyển → gõ 21/12/2026, 08:00 (ô giờ: gõ "0800AM" vào ô nhảy sai thành "--:08 AM", phải bấm phần giờ rồi gõ 08, 00), ghi chú → **Bàn giao**. Kết quả: Hành trình deal thêm thẻ **Lắp đặt #2** (Tiếp nhận · Hạn 21/12 · Chưa giao) và 2 sự kiện lịch **#5 Lắp đặt 22/12**, **#6 Hoàn thiện SX 19/12** (Lên lịch, Nguyễn Quản Trị). Đầu thẻ "LẤY HÀNG" vẫn hiện "Chưa có đơn vị" (chưa làm mới?).
2. **Kết cục.** Xong. Bình luận SX #32 @Thử Sale (10:57, hiện ngay, Bình luận (7)).
3. **Chức năng.** Hành trình deal → Bàn giao Lắp đặt; Lịch.
4. **Hướng dẫn "?".** Không mở; câu mở đầu hộp giải thích.
5. **Chưa giải được.**
   - **Gây phiền:** bàn giao **không bị chặn / không cảnh báo** dù thẻ SX còn ở **Tiếp nhận lệnh**, ván MDF còn thiếu 1, hạng mục "Tủ áo âm tường" chưa bỏ. Lắp đặt nhận lệnh khi xưởng chưa làm gì.
   - **Gây phiền:** hộp không hỏi hạng mục nào được giao (đã bỏ tủ áo thì lệnh lắp có còn tủ áo?); hộp nói "lệnh kèm hạng mục" nhưng Hạng mục SX vẫn còn tủ áo.
   - **Nhỏ:** ô Giờ lấy hàng khó nhập (nhảy ô); ngày giao 21/12 chỉ cách ngày lắp 1 ngày, hộp không nhắc khoảng cách hợp lý.
6. **Đề xuất.** Cảnh báo (không chặn) khi bàn giao mà thẻ SX chưa tới Kiểm tra chất lượng / còn vật tư chưa về. Giữ như cũ: không hỏi.
7. **Trao đổi.** Viết: bình luận 10:57 @Thử Sale; SendMessage L, PM. Nhận: SendMessage Sale (đã duyệt dời).

## S5 (phía xưởng) — Khách hoãn 10 ngày, lệnh bị Tạm dừng; xưởng thử kéo (L1)

1. **Diễn biến.** Nhận SendMessage Sale và PM. Mở Kanban: thẻ #32 có nhãn đỏ **"Tạm dừng · Khách hoãn"** và dòng đỏ **"Không chuyển cột, không thêm vật tư — hỏi Sale mở lại lệnh"** (thấy ngay, không cần mở thẻ). Rê chuột → "Chuyển giai đoạn" vẫn bấm được, menu "Chuyển sang" vẫn liệt kê Bóc tách / Gia công / Kiểm tra chất lượng / Hoàn thành / **Huỷ lệnh** (chưa bấm Huỷ). Chọn **Bóc tách kỹ thuật** → thẻ không chuyển; banner đỏ đầu bảng: "Lệnh đang tạm dừng (Khách hoãn) — chỉ chuyển được sang cột Huỷ. Hỏi Sale mở lại lệnh nếu làm tiếp". Mở thẻ: mục "Vật tư cần mua" **không còn nút "Yêu cầu vật tư" và "Phụ kiện & đá từ báo giá"** (đã bị ẩn). Bình luận báo Sale 10:55.
2. **Kết cục.** Bị chặn đúng ý, có lời giải thích ở Kanban. Chờ Sale mở lại.
3. **Chức năng.** Nhãn Tạm dừng trên thẻ; Chuyển giai đoạn; Vật tư cần mua; Bình luận.
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.**
   - **Gây phiền:** menu "Chuyển sang" vẫn liệt kê cả các cột bị chặn (chỉ báo lỗi sau khi chọn) và **Huỷ lệnh nằm ngay cạnh** (dễ bấm nhầm khi đang hoãn). Nên ẩn các cột bị chặn.
   - **Gây phiền:** trong thẻ chi tiết, hai nút vật tư biến mất **không kèm lời giải thích**; người mở thẻ không biết vì sao.
   - **Gây phiền:** thẻ Lắp đặt #2 (giao 21/12, lắp 22/12, đã bàn giao ở X6) **không tự tạm dừng** theo lệnh SX; chưa kiểm phía đội lắp (L sẽ thấy).
   - **Nhỏ:** nút Xin dời ngày lắp vẫn còn khi tạm dừng (chưa thử bấm).
6. **Đề xuất.** Ẩn cột bị chặn trong menu khi tạm dừng; hiện câu "Đang tạm dừng: …" ở đầu thẻ chi tiết, cạnh chỗ nút vật tư. Giữ như cũ: giữ nguyên banner Kanban.
7. **Trao đổi.** Nhận: SendMessage Sale + PM; bình luận PM 10:53 "[PM chuyển lời S3]" trên thẻ SX (**xưởng đọc được**; đây là lần đầu lời bỏ tủ áo tới thẻ SX). Viết: bình luận SX #32 @Thử Sale 10:55 (hiện ngay, Bình luận (9)).

## S5 kết (xưởng) + hỏi từ đội lắp (L1)

- **Mở lại lệnh.** Sale báo mở lại lệnh (phụ kiện tủ áo DM-00003 giữ lại nhập kho, chưa trả NCC). Kanban: thẻ #32 hết nhãn "Tạm dừng", chỉ còn "Mới", "Chờ vật tư 2". Xưởng chưa kéo cột thêm (chưa tới việc). **Nhỏ:** số bình luận trên thẻ Kanban hiện "0" ngay sau mở lại, trong khi tab Bình luận có 9 (có thể số chưa tải kịp; chưa kiểm lại).
- **Thẻ Lắp đặt #2 (đội lắp hỏi).** Xưởng kiểm ở Hành trình deal: #2 có tạo, Tiếp nhận, Hạn 21/12, Phúc Đạt, **"Chưa giao"** (chưa phụ trách). Hộp Bàn giao của xưởng chỉ có "Đơn vị lắp đặt", không chọn người nhận; xưởng bấm vào #2 không mở được. Đội lắp không thấy ở Kanban/Danh sách, chuông không có tin. **Gây phiền, có thể chặn việc L1** (cần đội lắp xác nhận). Đã báo PM + đội lắp.

## SX #32 đi tới "Hoàn thành – đóng gói" theo đúng thứ tự cột (L1, ~11:05)

1. **Diễn biến.** PM giao phụ trách Lắp đặt #2 = Thử Lắp Đặt (10:58) và nhờ xưởng đưa #32 tới cuối. Kanban: rê chuột vào thẻ → **Chuyển giai đoạn** → chọn lần lượt **Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng → Hoàn thành – đóng gói**, 4 lần bấm. Mỗi lần thẻ sang cột ngay, **không hộp hỏi, không cảnh báo, không đòi lý do** (chỉ lùi mới đòi lý do, xem X3). Mở lại thẻ: thanh tiến trình tick xanh cả 5 bước cùng ngày **10/12/2026**; nhãn "Hoàn thành – đóng gói · Kết thúc 10/12/2026"; đầu thẻ "XƯỞNG XONG 19/12" (kế hoạch) nhưng thực tế kết thúc 10/12; cột trái hiện "**Lắp đặt: #2 [THỬ-V10]… · Tiếp nhận · Lấy hàng 21/12/2026 đã nhận**". Số lệnh đang mở 24 → 23.
2. **Kết cục.** Xong, không bị chặn.
3. **Chỗ đáng bị chặn mà không bị chặn:**
   - Ván MDF còn thiếu 1 tấm (đơn DM-00003 "Về một phần") — **không chặn** sang Gia công / Kiểm tra / Hoàn thành.
   - Hạng mục "Tủ áo âm tường" (đã bỏ 40 tr, HD-00052) vẫn nằm trên lệnh — **không cảnh báo** khi đóng gói.
   - Phụ kiện bếp + tủ áo "Đã đặt" (đã về một phần, tủ áo bỏ) — không nhắc.
   - Không yêu cầu tick Kiểm tra chất lượng (không có việc kiểm, không có danh sách kiểm); bước 2–3 chỉ "xong" vì bấm chuyển.
   - Kết thúc 10/12 trong khi kế hoạch 19/12: không hỏi "xong sớm 9 ngày?".
4. **Chưa giải được.** **Gây phiền (có thể sai sản lượng):** đóng gói được dù thiếu vật tư và còn hạng mục đã bỏ; "Xưởng xong 19/12" lệch ngày kết thúc thật. **Nhỏ:** đóng thẻ rồi mà "Lấy hàng 21/12 đã nhận" ghi là đã nhận (ai nhận?).
5. **Đề xuất.** Cảnh báo (không chặn) khi chuyển sang Hoàn thành: còn vật tư chưa về / còn hạng mục đã bỏ / kết thúc sớm hơn kế hoạch. Giữ như cũ: không hỏi.
6. **Trao đổi.** Nhận: SendMessage PM. Viết: SendMessage PM.

## L4 (nhìn từ xưởng) — Đội lắp báo thiếu 1 tấm đá, giao phân công "thiếu đá" cho xưởng (L1, ~11:15)

1. **Diễn biến.** Nhận SendMessage PM. Tìm phân công:
   - **Việc của tôi** (Dự án → Việc → Của tôi, Làm mới, chờ ~13 giây): chỉ **2 việc cũ của thẻ #23**; **không có** phân công "thiếu đá".
   - **Quản lý phát sinh**: 4 việc cũ (#10, #26, 2 của #23); **không có** việc của #32 / Lắp đặt #2.
   - **Chuông** (83 tin, cuộn xuống phần "Thông báo"): **có** tin 11:10 "**Bạn có việc mới:** [THỬ-V10-LAP] L4 Thiếu 1 tấm đá mặt bếp — làm lại, lắp lần 2 — [Lắp đặt – Vận chuyển #2]…"; tin 11:08 "Giao không thành lần 1 ở [Lắp đặt – Vận chuyển #2]… L3 khách vắng nhà, gọi không bắt máy. Hàng về kho đội lắp. Ngày lấy hàng mới 22/12/2026"; 10:59 "Thử Lắp Đặt thêm bạn vào [Lắp đặt #2] — vai Tham gia"; 10:57 "Công ty Nhôm Kính Phúc Đạt đã tiếp nhận [Lắp đặt #2]…"; 10:56 "Mở lại [CRM #413] (đã dừng: Khách hoãn)… lệnh SX #32: làm tiếp được". Bấm tin 11:10 → chỉ **đánh dấu đã đọc, ở nguyên trang**, không mở đâu.
   Làm đơn làm lại: SX #32 (đã Hoàn thành) → **Thao tác** vẫn còn **Đơn phát sinh** → hộp **"Tạo đơn phát sinh"**: "Thẻ Sản xuất mới ở xưởng này (cũng dùng cho đơn làm lại), giữ khách của dự án, không tạo deal CRM", tick hạng mục thẻ gốc cần làm (Tủ bếp chữ U / **Tủ áo âm tường** / Đá mặt bếp / Phụ kiện), hạng mục mới (không giá), **Ngày lắp lần 2**, **Hạn xưởng xong**, Tên thẻ mới, Ghi chú cho xưởng. Tick **Đá mặt bếp**, ngày lắp lần 2 24/12/2026, tên "[THỬ-V10] Làm lại tấm đá thiếu — anh Thử Mười", ghi chú → **Tạo đơn phát sinh**. Mở thẳng **SX #33** "Làm lại tấm đá thiếu": Chưa tiếp nhận (nút Tiếp nhận), phụ trách Thử Sản Xuất, hạn chót 22/12 (lắp 24/12 trừ 2 ngày), Mô tả chép đúng ghi chú.
2. **Kết cục.** Làm được đơn làm lại (thẻ #33). **Đặt bù** đá: chưa làm (chưa tiếp nhận #33 / chưa gửi yêu cầu vật tư; chờ PM/K nếu muốn đi tiếp).
3. **Chức năng.** Chuông; Việc của tôi; Quản lý phát sinh; Thao tác → Đơn phát sinh.
4. **Hướng dẫn "?".** Không mở; mô tả đầu hộp "cũng dùng cho đơn làm lại" đủ.
5. **Chưa giải được.**
   - **Chặn việc (một phần, lặp lại X4/S3):** phân công do đội lắp giao **không hiện ở Việc của tôi lẫn Quản lý phát sinh** của xưởng; chỉ chuông báo, và bấm tin không mở đâu → xưởng chỉ biết nhờ chuông/SendMessage, không có chỗ đánh dấu xong. Cùng gốc với việc "Kiểm màu cánh" của Sale.
   - **Gây phiền:** hộp "Tạo đơn phát sinh" vẫn liệt kê **Tủ áo âm tường** (đã bỏ) nên có thể tick nhầm; đơn làm lại **không nối với phiếu / thẻ Lắp đặt #2** (không thấy "đơn làm lại cho lắp lần 2" ở thẻ Lắp đặt); chưa thấy ô loại phát sinh ("do lắp thiếu / do xưởng sai") để thống kê lỗi.
   - **Gây phiền:** đơn làm lại **không có tiền / không có phân định bên chịu** (đá do NCC thiếu, đội lắp, hay xưởng?) — "hạng mục không giá".
   - **Nhỏ:** tin chuông "Bạn có việc mới" nằm cuối danh sách (phải cuộn qua mục "Xưởng cần xử lý" dài 15 dòng thẻ cũ).
6. **Đề xuất.** Việc giao chéo từ đội lắp hiện trong Việc của tôi của xưởng; bấm tin chuông mở đúng thẻ/việc; hộp Đơn phát sinh ẩn hạng mục đã bỏ và cho chọn bên chịu. Giữ như cũ: Sale/đội lắp nhắn qua bình luận.
7. **Trao đổi.** Nhận: SendMessage PM; chuông 11:10 và 11:08 (tới đúng, mở không được). Viết: SendMessage PM, đội lắp. Chưa có bình luận trên thẻ SX #33.

## SX #33 (đơn làm lại tấm đá) tiếp nhận → Hoàn thành (L1, ~11:20)

1. **Diễn biến.** PM nói "L4 của đội lắp đã sinh SX #33": **thực tế chính xưởng tạo #33** ở mục trước (Thao tác → Đơn phát sinh); đội lắp chỉ giao phân công, không tạo thẻ (báo PM). Mở #33 → "Chưa tiếp nhận #32 … Tiếp nhận": bấm bằng tham chiếu lần đầu **trang tải lại và không tiếp nhận**; bấm lại bằng chuột → "Đã tiếp nhận · Thử Sản Xuất · 11:19". Kanban: hover → Chuyển giai đoạn → chọn thẳng **Hoàn thành – đóng gói** (nhảy cóc 3 cột). Thẻ sang cột ngay, **không hỏi, không chặn**; Tiếp nhận lệnh 19 → 18, Xong tháng này 9 → 10, lệnh đang mở 24 → 23 (rồi 24 do thêm #33).
2. **Kết cục.** Thấy được thẻ và làm xong được. **Đặt bù đá** không xảy ra: #33 không tự sinh dòng "Vật tư cần mua" cho tấm đá (đá bù đã có DM-00003 "Đá — Đã về" của thẻ gốc), và xưởng cũng chưa gửi yêu cầu vật tư mới.
3. **Chưa giải được.**
   - **Gây phiền:** đơn làm lại **hoàn thành không cần vật tư mới / không cần ai xác nhận đá đã được cắt lại**; không có bước kiểm "tấm bù đạt chưa". Cùng gốc: Hoàn thành không đòi kiểm tra.
   - **Gây phiền:** nút "Tiếp nhận" lần đầu **không ăn** (trang tải lại) — phải bấm lần hai; không có thông báo lỗi.
   - **Nhỏ:** thẻ gốc #32 đã Hoàn thành mà thẻ làm lại #33 mới hoàn thành sau 5 phút: thống kê "Xong tháng này" tăng 2, dù là một đơn khách; "đơn làm lại" không gắn nhãn khác với đơn mới.
4. **Trao đổi.** Nhận: SendMessage PM. Viết: SendMessage PM (đánh thức để đội lắp nghiệm thu).

## X7 — Khách thêm kệ gia vị (S8), bàn giao Lắp đặt lần 2 từ SX #33 (L2, ~11:35)

1. **Diễn biến.** Nhận SendMessage Sale: "S8 — khách thêm kệ gia vị 6 tr, lắp chung lần 2 (24/12)". Mở SX #33 (đã Hoàn thành; trang tải ~20 giây, kẹt màn "Đang mở QLCV2…" một lúc). Đọc thẻ:
   - Hành trình deal: cột **Lắp đặt chỉ có thẻ #2** (nay "Nghiệm thu – bàn giao", phụ trách Thử Lắp Đặt, hạn 21/12); **không có nút "Bàn giao Lắp đặt" cho #33** (khác thẻ #32 lúc đầu). Cột trái #33: "**Lắp đặt: đi theo #2 [THỬ-V10]… · Nghiệm thu – bàn giao của đơn gốc #32 — đội lắp thấy đơn này ở mục 'Đơn làm lại đang chờ'**". "Ngày lắp 24/12 (lần 2 — ngày riêng của đơn này, không dời theo deal)", có nút "Đổi ngày lắp lần 2".
   - Hạng mục #33 chỉ "Đá mặt bếp 1 cái" (nút ghi màu/mã); **không có nút thêm hạng mục**.
   Thêm kệ: Thao tác → Đơn phát sinh (từ #33) → hộp có thêm ô **"Nối với phát sinh (không bắt buộc)"**, mục "Hạng mục mới (không giá)" → **+ Dòng hạng mục** (Tên hạng mục, SL, ĐVT, Quy cách/số đo, Màu/mã) → gõ "Kệ gia vị", ngày lắp lần 2 24/12/2026, tên "[THỬ-V10] Thêm kệ gia vị — anh Thử Mười", ghi chú → Tạo → **SX #34** (Chưa tiếp nhận, lắp 24/12, hạn chót 22/12, Hạng mục "Kệ gia vị 1 cái", "Đơn gốc (Phát sinh): #33"). Chưa tiếp nhận / chưa chuyển cột #34.
2. **Kết cục (trả lời PM).**
   - **Chọn được người nhận khi bàn giao lần 2?** **Không**: #33 không có hộp bàn giao riêng, lắp đặt tự "đi theo thẻ lắp #2" (phụ trách Thử Lắp Đặt); đội lắp thấy ở mục "Đơn làm lại đang chờ".
   - **Thẻ lắp mới có phụ trách?** **Không có thẻ lắp mới**; #33 dùng lại #2 (đã có phụ trách). Với **#34 (kệ)**: hộp ghi "**Chưa có đơn vị lắp đặt (đơn gốc #33 cũng chưa có)**" — **lệch với #33** ("đi theo #2"). Tức đơn gốc là #33 nhưng hệ thống không truy ra #2 cho #34.
   - **Thêm kệ vào #33?** **Không thêm được** vào thẻ đã tạo; chỉ tạo **thẻ mới #34** (nên đá và kệ lắp chung 24/12 nhưng là **2 thẻ SX riêng**, 2 lần bàn giao).
3. **Chức năng.** Hành trình deal; Thao tác → Đơn phát sinh (+ Dòng hạng mục; Nối với phát sinh); Đổi ngày lắp lần 2.
4. **Hướng dẫn "?".** Không mở; dòng "đội lắp thấy đơn này ở mục 'Đơn làm lại đang chờ'" tự giải thích tốt.
5. **Chưa giải được.**
   - **Gây phiền:** "thêm 1 món cho đơn làm lại" phải tạo thẻ SX mới (#34) thay vì thêm hạng mục vào #33; thẻ #33 đã Hoàn thành nên không còn mở lại; hai thẻ lắp chung 24/12 nhưng không gom thành một.
   - **Gây phiền:** truy gốc không nhất quán: #33 "đi theo #2" nhưng #34 (gốc #33) "chưa có đơn vị lắp đặt".
   - **Gây phiền:** hạng mục mới "không giá": **6 tr của kệ không đi đâu** (xưởng không thấy tiền; Sale/kế toán phải tự báo giá/hoá đơn) — chưa kiểm hoá đơn phía kế toán.
   - **Nhỏ:** trang tải chậm ~20 giây có lúc kẹt "Đang mở QLCV2…".
6. **Đề xuất.** Cho thêm hạng mục vào đơn làm lại chưa giao lắp; hoặc đơn gốc kế thừa chuỗi (#34 → #33 → #2). Giữ như cũ: tạo thẻ mới và nhắn qua bình luận.
7. **Trao đổi.** Nhận: SendMessage Sale (S8). Viết: SendMessage PM, Sale. Chưa bình luận trên #34.

## X8 — SX #34 (kệ gia vị) tới Hoàn thành, bàn giao Lắp đặt cho #34 (L3, ~11:55)

1. **Diễn biến.** Mở #34 (trang tải ~25 giây, có lúc kẹt "Đang mở QLCV2…"; bấm "Tiếp nhận" ở cột trái phải cuộn xuống mới thấy, nút nằm sát mép dưới) → tiếp nhận 11:55. Kanban: hover → Chuyển giai đoạn → **Hoàn thành – đóng gói** (nhảy cóc, không hỏi). Mở lại #34: Tiến trình 5 bước tick, "Kết thúc 10/12/2026". Tìm bàn giao Lắp đặt:
   - Tab **Phát sinh → Hành trình deal**: cột Lắp đặt **chỉ có #2** (Nghiệm thu – bàn giao, Thử Lắp Đặt, Hạn 21/12); cột SX liệt kê #32, #33, #34 đều Hoàn thành; sự kiện lịch #5 Lắp đặt **24/12** (đã dời theo đơn làm lại) và #6 Hoàn thiện SX 19/12. **Không có nút "Bàn giao Lắp đặt"** cho #34 (nút chỉ có khi deal chưa có thẻ lắp).
   - Cột trái #34, khối Lệnh sản xuất: "**Chưa có đơn vị lắp đặt (đơn gốc #33 cũng chưa có).**" — **vẫn như vậy sau khi Hoàn thành**; không nút nào để chọn đơn vị lắp.
   - Thao tác (7): không có mục bàn giao.
2. **Kết cục (trả lời PM).** **Không bàn giao được** cho #34 bằng giao diện xưởng: không chọn được đơn vị lắp, không sinh thẻ lắp mới, không có phụ trách mới. #33 thì "đi theo #2" (đội lắp thấy ở "Đơn làm lại đang chờ"), nhưng #34 (gốc #33) **không** tự đi theo #2 → **kệ gia vị có thể không bao giờ đến đội lắp**, trừ khi đội lắp/Sale để ý hoặc PM chỉ định.
3. **Chức năng.** Kanban → Chuyển giai đoạn; Hành trình deal; khối Lệnh sản xuất.
4. **Hướng dẫn "?".** Không mở.
5. **Chưa giải được.**
   - **Chặn việc (một phần):** đơn làm lại thứ hai (#34, gốc là một đơn làm lại #33) **không có đường đến đội lắp**: không bàn giao, không "đi theo #2", chuông xưởng không báo gì cho đội lắp. Nếu đội lắp không chủ động xem Hành trình deal thì bỏ sót kệ. Cùng gốc với lỗi truy gốc ở X7.
   - **Gây phiền:** đóng #34 (Hoàn thành) được dù không có nơi giao → xưởng "xong" mà hàng không có người nhận.
   - **Gây phiền:** thẻ SX nhảy cóc 4 cột không cảnh báo (đã ghi ở X3, #32, #33).
   - **Nhỏ:** trang tải chậm 20–25 giây.
6. **Đề xuất.** Đơn làm lại bất kỳ đời nào cũng truy về thẻ lắp gần nhất của deal ("đi theo #2"); khi không có đơn vị lắp thì chặn Hoàn thành hoặc cảnh báo "chưa có nơi giao". Giữ như cũ: PM / Sale nhắn tay.
7. **Trao đổi.** Nhận: SendMessage PM. Viết: SendMessage PM, đội lắp.

## K4 (nhìn từ xưởng) — Kế toán lập đơn mua, phiếu nhận thiếu + lỗi (L1)

1. **Diễn biến.** Kế toán nhắn trên thẻ SX #32 lúc 10:38 (tới khi xưởng đang mở thẻ, đánh dấu "1 mới"): đơn mua DM-00003 (NCC thử, 35 tr, hẹn giao 13/12), phiếu nhận lần 1: ván MDF đạt 5, lỗi 1 (thiếu 1); đá mặt bếp 1 đủ; phụ kiện chưa giao (thiếu 1). Chuông: "đã đặt mua" và "Đá mặt bếp đã về". Mục "Vật tư cần mua" của thẻ SX: đá **Đã về**; phụ kiện và ván MDF vẫn **Đã đặt**, mỗi dòng ghi "DM-00003 · **Về một phần** · hẹn giao 13/12".
2. **Kết cục.** Xưởng biết đúng tình hình qua bình luận kho. Số "5/6, lỗi 1" **không nằm trên thẻ SX**; chỉ cụm "Về một phần".
3. **Chưa giải được (gây phiền):** như vòng 9, thẻ SX không ghi số đã nhận / lỗi từng dòng; dòng MDF vẫn "Đã đặt" dù đã nhận 5/6 (kế toán nhắc đúng điều này).
4. **Trao đổi.** Nhận: bình luận Kế toán 10:38 (thấy khi đang ở thẻ). Chưa trả lời riêng ngoài bình luận S3 phía trên.

## Ghi chú chung L1

- Chuông: tin bàn giao của Sale tới xưởng ở dạng **mục "Xưởng cần xử lý"** (có sẵn khi mở chuông), chưa thấy tin bình luận riêng; chưa kiểm chuông có tin "Sale nhắc" hay không vì vào thẳng từ SendMessage.
- Máy chủ chậm: mở thẻ 5–10 giây; gửi bình luận chưa hiện tới khi tải lại.
