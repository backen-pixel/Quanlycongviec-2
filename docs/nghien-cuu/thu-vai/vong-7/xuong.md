# Vòng 7 — Biên bản vai Quản đốc xưởng

Tài khoản **Thử Sản Xuất**, công ty Nhôm Kính Phúc Đạt, dev, 07/12/2026.
Chỉ bấm, gõ và chọn trên giao diện. Không gọi API, không chạy SQL, không chạy JavaScript.

**Lưu ý địa chỉ.** X3 bấm trên `localhost:5174` trần vì lúc bắt đầu chưa biết luật "mỗi vai một địa chỉ".
Phiên đăng nhập lúc đó vẫn là Thử Sản Xuất: thẻ ghi "Đã tiếp nhận · Thử Sản Xuất", "Tạo bởi Thử Sản Xuất".
X1, X2, X4 sẽ bấm trên `xuong.localhost:5174`.

| Tình huống | Trạng thái | Chặn việc |
|---|---|---|
**Đổi dữ liệu (PM chốt 07/12).** Deal A #367 và Deal B #368 không chốt được trên giao diện: bắt tải ảnh, không có đường bỏ qua.
PM chọn dùng chuỗi có sẵn: deal #305, SX #26, SX #27 (đơn làm lại), LĐ #1.

| Tình huống | Trạng thái | Chặn việc |
|---|---|---|
| X1 (KH: khách đổi màu cánh) | **Xong**: đơn phát sinh SX #29 nối với phát sinh X1b, hai ô đã Xong (Sale xác nhận) | 0 (8 chỗ gây phiền, 3 chỗ nhỏ) |
| X2 (KH: khách giục lấy hàng sớm 3 ngày) | **Xong**, trên SX #27 | 0 (3 chỗ gây phiền, 1 chỗ nhỏ) |
| X3 (LỖI: xưởng cắt sai 2 tấm) | **Xong** 0 (9 chỗ gây phiền, 4 chỗ nhỏ; X3-9 lúc đầu ghi chặn việc, đã hạ mức) |
| X4 (LỖI: quên tiếp nhận thẻ 2 ngày) | **Dựng một phần.** Không có thẻ mới nào chờ đủ 2 ngày. Xem nhắc trên các thẻ thử đã chờ 3–5 ngày | 0 (2 chỗ gây phiền) |

---

## X3 — Xưởng cắt sai 2 tấm (SX #26 / LĐ #1 / deal #305)

### 1. Diễn biến
1. Mở Sản xuất → Kanban → thẻ **#26** "[THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)", ở cột "Chờ tiếp nhận".
   Thẻ ghi lắp 19/12, lấy hàng 18/12 08:00, xưởng xong 17/12, hạn chót 20/12 ("hạn riêng của thẻ").
   Kanban gắn nhãn đỏ "Sau ngày lắp" vì hạn thẻ 20/12 nằm sau ngày lắp 19/12.
2. Bấm **Tiếp nhận** trên khối "Lệnh sản xuất". Thẻ chuyển sang "Đã tiếp nhận · Thử Sản Xuất · 09:02 07/12/2026".
3. Tab **Phát sinh** có sẵn một ô "Xử lý sự cố: Sự cố", ghi "Xưởng · Từ khách · Hạn 07/12/2026 · Thử Sản Xuất · chính".
   Ô này do đội lắp mở ở vòng 6.
   Khối "Đội lắp báo thiếu / sai hàng (1)" ở cột trái có ghi nội dung "[THỬ-V6-LAP] 1 tấm cánh trầy khi lắp, cần làm lại" và nút "Tạo đơn làm lại".
4. Bấm **Ghi phát sinh** rồi điền:
   - Loại: "Sự cố xưởng".
   - Tính phí: "Không phí". Hai lựa chọn "Có phí" và "Giảm tiền" bị khoá.
   - Ghi chú: "[THỬ-V7-XUONG] Xưởng cắt sai 2 tấm MDF tủ dưới, phải cắt lại".
   - Tích "Ảnh hưởng hạn" rồi bấm Lưu. Ô số ngày báo "Please fill out this field". Gõ 2 rồi bấm Lưu lại.
5. Lần lưu này nút quay vòng khoảng 15 giây rồi hiện **"Lỗi máy chủ"**, phát sinh không được ghi.
6. Bỏ tích "Ảnh hưởng hạn" rồi bấm Lưu: lưu được. Mục "Phát sinh (1)" hiện "Sự cố xưởng · Không phí · [THỬ-V7-XUONG] … · 07/12/2026 · Thử Sản Xuất".
   Không có ô việc nào tự mở. "Phân công phát sinh" vẫn là "1 việc · 1 người".
7. Bấm **+ Thêm ô** trên phát sinh. Menu có 3 lựa chọn: "Kế toán – thu tiền", "Xưởng", "Lịch lắp". Chọn "Lịch lắp".
   Ô hiện ra: "Xếp lịch lắp cho phát sinh: Sự cố xưởng · Thử Lắp Đặt · Chưa xem · Hạn 09/12/2026 · Thẻ #1 · nút Không cần làm".
8. Bấm **Thao tác → Đơn phát sinh**. Hộp đơn có các ô sau:
   - "Hạng mục của thẻ gốc cần làm (không bắt buộc)" kèm ô tích "Tủ bếp dưới MDF chống ẩm".
   - "Hạng mục mới (không giá)" và nút "+ Dòng hạng mục".
   - "Ngày lắp lần 2" và "Hạn xưởng xong". Dòng gợi ý: "Hạn trống: lắp − 2 ngày (lùi ngày nghỉ). Đơn này có ngày lắp riêng: Sale đổi ngày lắp deal thì đơn này KHÔNG dời theo".
   - "Nối với phát sinh (không bắt buộc)". Danh sách có cả "Sự cố xưởng · 07/12/2026 · Sản xuất #26" lẫn "Sự cố · 05/12/2026 · Lắp đặt – Vận chuyển #1".
   - Ô lý do, gợi ý "vd. Thêm kệ gia vị, khách đổi màu cánh".
9. Tích hạng mục tủ dưới, gõ ngày lắp lần 2 là 21/12/2026, bỏ trống hạn xưởng, nối với "Sự cố xưởng · Sản xuất #26".
   Lý do gõ "[THỬ-V7-XUONG] Xưởng cắt sai 2 tấm tủ dưới, làm lại". Bấm **Tạo đơn phát sinh**.
10. Trang tự mở thẻ mới **SX #27** "Phát sinh — [THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)", cột "Chờ tiếp nhận", nhãn MỚI.
    - Ngày lắp 21/12/2026, kèm dòng "(lần 2 — ngày riêng của đơn này, không dời theo deal)". Hạn xưởng xong 19/12.
    - Lịch công đoạn 7 ngày có ghi đủ, địa chỉ lắp lấy từ thẻ gốc.
    - Thẻ ghi "Đơn gốc (Phát sinh): #26", "Lệnh từ #26", "Cọc: Đã thu".
    - Hạng mục chép cả dòng "Tủ bếp dưới MDF chống ẩm 2,4 md".
    - Hai ô vẫn trống: **"Lấy hàng: Chưa có đơn vị"** và **"Chưa có đơn vị lắp đặt."**
11. Đóng thẻ, mở **chuông**. Số tin tăng từ 36 lên 37, nhưng không có tin "Lệnh sản xuất mới [Sản xuất #27]".
    Lý do có thể là quản đốc tự tạo đơn cho mình.
    Đã nhắn Sale hỏi chuông và trang Dự án deal #305 có tin gì. Sale trả lời là không có tin nào, và ngày 21/12 không hiện ở deal (xem X3-8).
    Tin mới nhất về xưởng trong chuông Sale là "Xưởng gia hạn [Sản xuất #23] … tới 16/12, sau ngày lắp 14/12" (09:46, Gấp).
    Khối "Hành trình theo giai đoạn" bên Sale báo "Không kết nối được máy chủ".
12. Biên bản đội lắp `vong-7/doi-lap.md` ghi rằng chuông đội lắp có nhận 2 tin:
    - "Bạn có việc mới: Xếp lịch lắp cho phát sinh: Sự cố…"
    - "Phát sinh cần bạn xử lý — … Sự cố xưởng · hạn 09/12"

    Vậy tin đã tới đúng đội lắp.

### 2. Kết cục
Xưởng **tự giải trong hệ thống**: ghi được sự cố xưởng, tạo được đơn làm lại có hạng mục, ngày lắp lần 2 và hạn riêng, nối được với phát sinh, và báo được đội lắp bằng ô "Lịch lắp".
Hai chỗ còn hở:
- Ghi sự cố kèm "Ảnh hưởng hạn" thì lỗi máy chủ.
- Đơn #27 chưa có đơn vị lắp đặt nên ngày lắp 21/12 chưa nằm ở thẻ Lắp đặt nào.

### 3. Chức năng đã dùng
- Tiếp nhận lệnh (C-37, 505).
- Ghi phát sinh loại "Sự cố xưởng".
- Phiếu phát sinh liên vai: thêm ô "Lịch lắp" (538).
- Phân công phát sinh (539).
- Đơn phát sinh / làm lại có hạng mục, ngày lắp lần 2 và hạn riêng (491, 520, 531, 535).
- Nối đơn với phát sinh.
- Chuông thông báo.

### 4. Hướng dẫn "?" (Sản xuất → Hướng dẫn trang này)
- **Có** mục "Tạo đơn làm lại / đơn phát sinh có hạng mục, ngày lắp lần 2 và hạn riêng", chỉ đúng đường Thao tác → Đơn phát sinh.
- **Sai** ở bước 4: câu "Lưu ý: Sale đổi ngày lắp deal thì đơn này dời theo". Khi đơn có ngày lắp lần 2 thì đơn **không** dời theo deal.
  Cả hộp tạo đơn lẫn thẻ #27 đều ghi "không dời theo deal".
- **Thiếu**: không có mục nào nói "Ghi phát sinh → Sự cố xưởng → Thêm ô Lịch lắp" để báo đội lắp.
  Cũng không nói rằng ghi sự cố **không** tự mở ô cho ai.
- **Thiếu**: không nói đơn làm lại mới cần gắn đơn vị lắp đặt. Không rõ việc này là của ai: xưởng, Sale hay điều phối.

### 5. Chỗ chưa giải được

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X3-1 | Ghi phát sinh có tích "Ảnh hưởng hạn" + 2 ngày → quay vòng khoảng 15 giây → "Lỗi máy chủ", không lưu | Lỗi máy chủ | **Gây phiền**: bỏ tích thì lưu được, nhưng mất phần gợi ý gia hạn thẻ |
| X3-2 | Đơn làm lại #27: "Chưa có đơn vị lắp đặt", "Lấy hàng: Chưa có đơn vị". Ô "Lịch lắp" vừa mở trỏ về LĐ #1 (hạn 09/12), không trỏ về đơn #27 | Thiếu chức năng / thông tin: đơn làm lại không tự nối đội lắp của đơn gốc | **Gây phiền**: đội lắp phải tự đoán lần lắp 21/12 thuộc thẻ nào |
| X3-3 | Ghi "Sự cố xưởng" không tự mở ô cho ai. Sale không được báo, trừ khi xưởng tự "Thêm ô"; menu "Thêm ô" lại không có ô cho Sale / CRM | Thiếu thông báo | **Gây phiền**: Sale có thể không biết lịch lắp dời từ 19/12 sang 21/12 (chờ Sale xác nhận) |
| X3-8 | **Sale xác nhận** (xem lúc khoảng 09:5x 07/12): chuông dự án #305 có 14 tin, **không tin nào** về SX #27 hay về sự cố xưởng hôm nay. Trang Dự án #305 có hiện thẻ #27 (Chờ tiếp nhận, hạn 20/12) nhưng không ghi thẻ nối với sự cố nào. **Ngày lắp lần 2 (21/12) không hiện ở bất kỳ chỗ nào trên deal**: Lịch lắp vẫn ghi 14/12 08:00, LĐ #1 ghi "Hạn lắp 19/12" | Thiếu thông báo và thông tin: ngày lắp lần 2 không về deal | **Gây phiền** (gần chặn): Sale không có ngày đúng để báo khách |
| X3-4 | Ô cũ "Xử lý sự cố: Sự cố" ghi nguồn **"Từ khách"**, nhưng đây là sự cố đội lắp báo | Nhãn sai | Nhỏ |
| X3-5 | Đơn làm lại chép cả hạng mục "Tủ bếp dưới 2,4 md". Không có ô ghi "chỉ 2 tấm"; phải ghi bằng lời trong lý do | Thiếu ô số lượng phần làm lại | Nhỏ |

### 6. Đề xuất
- [đề xuất] Sửa lỗi lưu phát sinh khi tích "Ảnh hưởng hạn" (X3-1). Thêm câu báo rõ hơn "Lỗi máy chủ".
- [đề xuất] Khi tạo đơn làm lại từ thẻ đã có Lắp đặt:
  - Tự gắn đơn vị lắp đặt của đơn gốc, hoặc hỏi ngay trong hộp tạo đơn.
  - Ô "Lịch lắp" của phát sinh trỏ sang thẻ Lắp đặt của đơn mới.
- [đề xuất] Ghi "Sự cố xưởng" có đổi ngày lắp thì tự báo Sale của deal (ô "CRM – báo khách").
  Menu "Thêm ô" thêm lựa chọn "Sale / CRM".
- [đề xuất] Đơn làm lại có ngày lắp lần 2 thì ngày này hiện ở Lịch lắp và trang Dự án của deal, và báo Sale khi tạo hay đổi.
- [đề xuất] Ô xử lý sự cố mở từ báo cáo của đội lắp thì ghi nguồn "Lỗi từ đội lắp", không ghi "Từ khách".
- [đề xuất] Hộp đơn phát sinh cho chọn số lượng hoặc số tấm của từng hạng mục làm lại.
- [đề xuất] Sửa câu hướng dẫn "?" bước 4 thành: "Đơn có ngày lắp lần 2 thì **không** dời theo deal".
  Thêm mục "Báo đội lắp khi xưởng làm hỏng hàng".
- Không có đề xuất nào đụng quyền, tiền hay dữ liệu giữa công ty.

### 7. Đã bấm ở đâu
Sản xuất → Kanban → thẻ #26:
- Tiếp nhận.
- Tab Phát sinh → Ghi phát sinh (2 lần) → + Thêm ô → Lịch lắp.
- Thao tác → Đơn phát sinh → Tạo đơn phát sinh.

Sau đó: thẻ #27 → Đóng → chuông.
**Chưa bấm**: đóng ô "Xử lý sự cố: Sự cố" kèm lý do, để chờ Sale và đội lắp xem xong.

---

## X2 — Khách giục lấy hàng sớm 3 ngày (SX #27)

### 1. Diễn biến
1. Nút "?" → Hướng dẫn trang này (Sản xuất). **Không có mục** "khách giục làm sớm".
   Chỉ có một dòng trong mục Gia hạn: "Muốn Sale đồng ý trước: dùng Đề nghị đổi hạn thay vì tự gia hạn".
2. Menu trái → **Kế hoạch sản xuất** để xem tải việc, kỳ 07–20/12, có 22 đơn đã xếp.
   - #27 xếp xong ngày 19/12, cùng ngày với 3 đơn khác.
   - Ngày 16/12 có 2 đơn, 17/12 có 1 đơn, 18/12 trống.
   - Ô **"Sức làm … đơn / ngày" để trống**, nên trang không báo ngày nào quá tải.
3. Thử kéo #27 sang ngày khác. Ở bề rộng khung (khoảng 800 px), trang chỉ hiện 3 ngày một lúc và cuộn ngang rất chậm, nên **không kéo được** #27 từ 19/12 sang 16/12.
   Chân trang ghi: "ngày lắp hẹn khách do Sale giữ — muốn dời, bấm 'Xin dời ngày lắp' trên thẻ Sản xuất".
4. Ô tìm thẻ (placeholder "Tìm thẻ theo tên, SĐT, #số…"), gõ "#27": **"Không thấy thẻ nào khớp '#27'"**. Phải mở thẻ bằng cách bấm vào nó trên trang Kế hoạch.
5. Thẻ #27 **không có nút "Xin dời ngày lắp"** như chân trang Kế hoạch chỉ.
   Menu Thao tác (Đổi phụ trách, Lịch hẹn, Đơn phát sinh, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ) **không có "Gia hạn" hay "Đề nghị đổi hạn"**, kể cả sau khi đã bấm Tiếp nhận.
   Hướng dẫn "?" lại ghi đường "Thao tác → Gia hạn".
6. Menu trái → **Hạn** → tab "Đề nghị đổi hạn". Lần đầu trang báo "Không kết nối được máy chủ"; bấm Làm mới thì hiện.
   Tab chỉ liệt kê "Tôi đã gửi · 3" (các đề nghị "Dời ngày lắp" cũ), **không có nút tạo đề nghị mới**.
7. Quay lại #27 → bấm **Tiếp nhận** → **Đổi ngày lắp lần 2**.
   Hộp ghi: "Thẻ Lắp đặt của đơn này đổi theo; xưởng, đội lắp và Sale được báo".
   Gõ ngày 19/12/2026 và lý do "[THỬ-V7-XUONG] Khách giục sớm 3 ngày; xưởng chỉ kịp sớm 2 ngày (16/12 đã 2 đơn, MDF chưa về). Sale báo khách lắp 19/12".
8. Bấm "Đổi ngày lắp" lần đầu: **"Không kết nối được máy chủ"**. Bấm lần hai thì nút quay vòng, trang trắng rồi tự tải lại, và ngày lắp đã đổi.
   Trong lúc làm X2 và X4, ứng dụng còn tự tải lại ("Đang mở QLCV2…") hai lần nữa.
9. Sau khi đổi, thẻ #27 ghi:
   - Lắp 19/12, Xưởng xong 17/12, lịch công đoạn tính lại đúng (Kế hoạch ≤13/12 … Lắp 19/12).
   - **Hạn chót đổi từ 19/12 thành 20/12** ("hạn riêng của thẻ"), Kanban gắn nhãn **"Sau ngày lắp"**.
10. Trong chuông có tin Sale gửi bằng nút Nhắc lúc 09:56: "[THỬ-V7-SALE] Khách phàn nàn trễ, hỏi ngày lắp chắc chắn. Tiếp nhận #27 và báo ngày xong giúp em". Đã nhắn Sale câu trả lời của xưởng.

11. **Sale xác nhận** (xem lúc khoảng 10:15): chuông Sale **có** tin lúc 09:58: "Ngày lắp lần 2 của đơn làm lại 'Phát sinh — [THỬ-V6-XUONG] …' đổi: 21/…".
    Dòng tin bị cắt ở khoảng 100 ký tự, nên **không đọc được ngày mới và lý do** ngay trong chuông (nhỏ).

### 2. Kết cục
Xưởng **tự giải trong hệ thống**: đổi được ngày lắp lần 2 kèm lý do, hệ thống báo Sale và đội lắp.
Nhưng xưởng đổi **thẳng ngày lắp hẹn khách**, Sale không phải duyệt trước. Đường "đề nghị để Sale duyệt" mà hướng dẫn và trang Kế hoạch nhắc tới **không có trên thẻ này**.
Muốn **từ chối có lý do** thì giao diện không có chỗ ghi riêng. Chỉ còn cách bình luận trên thẻ hoặc nhắn ngoài.

### 3. Chức năng đã dùng
Kế hoạch sản xuất (kéo thả), trang Hạn → Đề nghị đổi hạn, Đổi ngày lắp lần 2 (531, 535), Tiếp nhận, chuông và tin Nhắc của Sale.

### 4. Hướng dẫn "?"
- **Thiếu**: không có mục "khách giục làm sớm / xin đổi ngày".
- **Sai**: hướng dẫn ghi "Thao tác → Gia hạn", nhưng thẻ Sản xuất #27 không có "Gia hạn" trong Thao tác.
- **Sai**: chân trang Kế hoạch ghi "bấm 'Xin dời ngày lắp' trên thẻ Sản xuất". Thẻ có ngày lắp lần 2 thì chỉ có "Đổi ngày lắp lần 2", và nút này đổi thẳng, không xin.

### 5. Chỗ chưa giải được

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X2-1 | Đổi ngày lắp sớm 2 ngày (21/12 → 19/12) nhưng hạn chót thẻ lại **lùi** từ 19/12 sang 20/12 → nhãn "Sau ngày lắp" | Lỗi tính hạn khi đổi ngày lắp lần 2 | **Gây phiền**: thẻ báo đỏ sai, hạn chót sau ngày lắp |
| X2-2 | Xưởng không có đường "đề nghị / từ chối có lý do" cho yêu cầu làm sớm: "Gia hạn" và "Xin dời ngày lắp" đều không có trên #27; tab Đề nghị đổi hạn không có nút tạo | Thiếu chức năng | **Gây phiền**: hoặc xưởng tự đổi ngày khách, hoặc trả lời ngoài hệ thống |
| X2-3 | Xưởng đổi được **ngày lắp hẹn khách** mà Sale không duyệt. Trang Kế hoạch lại ghi "ngày lắp hẹn khách do Sale giữ" | Quyền không khớp với luật trên màn | **Gây phiền** (đụng quyền) |
| X2-4 | Kế hoạch: "Sức làm" trống nên không biết ngày nào quá tải. Màn hẹp chỉ hiện 3 ngày, cuộn chậm, không kéo xa được | Thiếu thông tin / giao diện | Gây phiền |
| X2-5 | Ô tìm thẻ gõ "#27" không ra thẻ | Lỗi tìm theo số thẻ | Nhỏ |
| X2-6 | "Đổi ngày lắp" và trang Hạn lần đầu báo "Không kết nối được máy chủ"; ứng dụng tự tải lại 3 lần | Máy chủ dev khởi động lại (có thể do phiên khác sửa mã) | Nhỏ (chỉ ở dev) |

### 6. Đề xuất
- [đề xuất] Đổi ngày lắp lần 2 thì hạn chót thẻ tính lại theo ngày lắp mới (lắp − 2).
- [đề xuất] Thẻ có ngày lắp lần 2 cũng có nút "Đề nghị đổi ngày lắp", để Sale duyệt; từ chối thì có ô ghi lý do.
- [đề xuất] **TRÌNH ANH HÙNG**: ai được đổi ngày lắp hẹn khách của đơn làm lại? Hiện xưởng đổi thẳng được; màn Kế hoạch ghi Sale giữ.
- [đề xuất] Ô tìm thẻ nhận "#27" như số thẻ. Kế hoạch có nút nhảy tới ngày khi màn hẹp.

### 7. Đã bấm ở đâu
Nút "?" → Hướng dẫn trang này; Kế hoạch sản xuất (cuộn, kéo); ô tìm thẻ; thẻ #27 → Thao tác, Tiếp nhận, Đổi ngày lắp lần 2; Hạn → Đề nghị đổi hạn → Làm mới; chuông.
**Chưa bấm**: kéo #27 sang ngày khác (màn hẹp không kéo được).

---

## X4 — Quên tiếp nhận thẻ mới 2 ngày

### 1. Diễn biến
**Không dựng được** đúng tình huống: phải chờ thật 2 ngày, và Deal B không bàn giao được nên không có thẻ mới.
Thay vào đó, xem nhắc trên các thẻ thử đã nằm ở "Chờ tiếp nhận" từ 3–5 ngày. Chỉ xem, không bấm gì trên các thẻ đó:
#25 (TX), #3 (TX), #2 (TX), #17 (chưa giao), #16, #14, #13, #6 (Thử Sale phụ trách), #1 (Nguyễn Quản Trị).
1. **Sản xuất → Tổng quan**: ô "CHỜ TIẾP NHẬN 8 — lệnh từ bên bán chưa bấm Tiếp nhận".
   Chỉ có số, **không có tuổi thẻ**. Bấm vào ô **không mở ra danh sách**.
   Danh sách "Thẻ trễ hạn" có #14, #13 (đang chờ tiếp nhận, quá 2 ngày), nhưng không ghi rằng các thẻ này chưa tiếp nhận.
2. **Chuông**: phía trên có khối "**XƯỞNG CẦN XỬ LÝ (13)**", liệt kê mọi thẻ "Chưa tiếp nhận lệnh · <phụ trách>", kể cả thẻ Sale phụ trách. Khối này **không ghi đã chờ bao lâu**.
3. **Chuông, phần tin**: có tin "Thẻ chờ tiếp nhận từ <giờ>: [Sản xuất #…]" cho #26, #25, #3, #2, tức là thẻ **Thử Sản Xuất phụ trách**:
   - #25: chờ từ 11:59 03/12, tin đến lúc **12:03 04/12**.
   - #3: chờ từ 09:40 03/12, tin đến lúc **09:45 04/12**.

   Vậy tin nhắc đến **sau khoảng 24 giờ, chỉ một lần**. Không thấy tin nhắc lần 2 ở mốc 48 giờ hay muộn hơn.
4. **Không thấy tin nào** cho #16, #14, #13, #6 (Thử Sale phụ trách) hay #17 (chưa giao).
   **Sale xác nhận** (xem lúc khoảng 10:15): phía Sale cũng **không có tin riêng** cho #16, #14, #13, #6.
   Chỉ có tin gộp "Tóm tắt sáng 07/12/2026 — các dự án của bạn: 6 thẻ quá hạn, 8 thẻ chờ tiếp nhận" (07:02), và một bản giống vậy ngày 06/12. Hai tin này **không ghi số thẻ**.
   Tin riêng duy nhất loại này là ở dự án #305: "thẻ Sản xuất chưa được tiếp nhận sau 24 giờ — [Sản xuất #26]" (10:00 06/12).
   Vậy các thẻ Sale phụ trách mà chưa có dự án nối thì **không ai nhận tin riêng**, chỉ có con số gộp.
5. Ai phát hiện trước, xem trên #27: thẻ chờ từ 09:07. Sale bấm **Nhắc** lúc 09:56 ("Tiếp nhận #27 và báo ngày xong giúp em"), sớm hơn tin nhắc tự động 24 giờ. **Sale phát hiện trước**, vì khách phàn nàn.

### 2. Kết cục
Hệ thống có nhắc: khối "Xưởng cần xử lý" luôn hiện, và một tin sau 24 giờ.
Còn hở: tin nhắc chỉ tới người phụ trách thẻ. Thẻ Sale phụ trách hoặc chưa giao thì quản đốc không nhận tin, và không ai được nhắc lần 2.

### 3. Chức năng đã dùng
Tổng quan xưởng, khối "Xưởng cần xử lý" trong chuông (C-37), tin "Thẻ chờ tiếp nhận" (410 nhắc), nút Nhắc của Sale.

### 4. Hướng dẫn "?"
Có mục "Xem tổng quan xưởng: lệnh chờ tiếp nhận, trễ hạn, sắp hạn…" và "Mở thẻ … → bấm Tiếp nhận".
**Thiếu**: không nói hệ thống nhắc ai, lúc nào.

### 5. Chỗ chưa giải được

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X4-1 | Tin "Thẻ chờ tiếp nhận" chỉ tới người phụ trách thẻ. Thẻ Sale phụ trách (#16, #14, #13, #6) hoặc chưa giao (#17) thì quản đốc không nhận | Thiếu thông báo (gửi sai người) | **Gây phiền**: thẻ dễ bị quên đúng như X4 |
| X4-2 | Chỉ nhắc một lần sau 24 giờ, không nhắc lần 2 hay báo cấp trên. Tổng quan và khối "Xưởng cần xử lý" không ghi đã chờ bao lâu; bấm ô "Chờ tiếp nhận" không ra danh sách | Thiếu leo thang / thông tin | **Gây phiền** |

### 6. Đề xuất
- [đề xuất] Tin "chờ tiếp nhận" gửi cho quản đốc (vai xưởng của công ty nhận lệnh), không chỉ người phụ trách.
  Sau 48 giờ nhắc lại và báo Sale của deal.
- [đề xuất] Khối "Xưởng cần xử lý" và Tổng quan ghi "chờ … giờ"; bấm ô "Chờ tiếp nhận" thì lọc ra danh sách.

### 7. Đã bấm ở đâu
Sản xuất → Tổng quan (bấm ô Chờ tiếp nhận); chuông (cuộn đọc). **Không bấm** gì trên các thẻ của vòng trước.

---

## X1 — Khách đổi màu cánh khi xưởng đã cắt một nửa (deal #305, SX #23 → đơn #29)

Sale đã gửi mã Deal A = CRM **#367** và Deal B = CRM **#368**.
Hai deal không chốt được trên giao diện vì phiếu khảo sát bắt tải ảnh, nên không có thẻ SX. PM chuyển X1 sang chuỗi #305.

Đã nhắn Sale ghi phát sinh "[THỬ-V7-SALE] Khách đổi màu cánh tủ dưới khi xưởng đã cắt một nửa" trên #305, mở ô cho vai Xưởng.
Xưởng sẽ làm khi Sale ghi xong.
Khoảng 10:1x Sale báo **vẫn chưa ghi được**. Mở thẻ #305 hay #368 thì cả trang trắng: khối Hội thoại gặp lỗi 503 rồi sập ("ds?.findLast is not a function"). Sale đã báo PM.
Trong chuông xưởng đã có ô khác của chuỗi này: "Bạn có việc mới: Làm phần phát sinh: Kính có phí (hạn 12/12/2026) — [Sản xuất #23]". Chưa bấm vào.

**Đang làm X1 (khoảng 10:14–10:20, chưa xong):**
1. Sale ghi trên deal #305 phát sinh loại "Kính", không phí, nội dung "[THỬ-V7-SALE] Khách đổi màu cánh tủ dưới khi xưởng đã cắt một nửa".
   Phát sinh không phí **không tự mở ô**. Sale bấm "Thêm ô → Xưởng"; máy tự gắn ô vào SX #23 và không cho chọn #26 hay #27.
2. Chuông xưởng có 2 tin cho cùng một ô:
   - "Bạn có việc mới: Làm phần phát sinh: Kính không phí (hạn 12/12/2026) — [Sản xuất #23] …"
   - "Phát sinh cần bạn xử lý — Làm phần phát sinh: Kính không phí · [Sản xuất #23] …"

   Bấm tin thì mở thẻ #23 (đang Gia công, khớp "đã cắt một nửa"), nhưng mở ở **tab Công việc**, không trỏ tới ô.
3. Tab Phát sinh của #23 có 3 ô: "Kính có phí" (Chờ), "Kính không phí" (Chờ), "Kính có phí" (Xong).
   **Không có chỗ nào ghi "đổi màu cánh":**
   - bấm tên ô không mở ra gì;
   - "Sửa phân công" có ô Mô tả **trống**;
   - mục "Phát sinh" của thẻ không hiện phát sinh Sale ghi trên deal;
   - "Hành trình deal" không bấm vào được #305.
4. Thao tác → Đơn phát sinh (để nối đơn với phát sinh): menu có đủ mục, nhưng **bấm "Đơn phát sinh" không mở hộp**, thử 5 lần.
   Lúc đó khung trình duyệt trong ứng dụng đang ẩn, nên có thể do khung, không phải lỗi phần mềm. Đã nhờ người dùng mở khung để làm tiếp.
5. Sale xem lúc khoảng 10:15, ở Dự án #305 → tab Điều khiển → khối "Phát sinh đang mở (4)":
   - Ô "Kính không phí" (X1) và ô "Kính có phí" (S1) của xưởng **vẫn "Chưa xem"**, dù xưởng đã mở thẻ #23 và tab Phát sinh lúc khoảng 10:14.
   - Ô cũ "Xử lý sự cố: Sự cố" trên #26 cũng "Chưa xem".

**Làm tiếp X1 sau bản sửa 542 (khoảng 10:47–10:52):**
6. Phát sinh X1 cũ không cho thêm ô Xưởng thứ hai. Sale ghi phát sinh mới "Kính không phí — [THỬ-V7-SALE] X1b Đổi màu cánh tủ dưới sang trắng mờ".
   Máy cảnh báo trùng loại cùng ngày; Sale bấm Lưu lần hai thì mới lưu.
   Sale thêm ô Xưởng có lời ghi, gắn vào #23.
7. Xưởng bấm tin chuông có lời ghi → mở thẳng tab Phát sinh của #23. Ô mới hiện mô tả "Đổi màu cánh tủ dưới sang trắng mờ".
8. Thao tác → Đơn phát sinh (khung trình duyệt đã hiện lại; menu là một hình quạt). Hộp có:
   - hạng mục của thẻ gốc (Tủ bếp dưới 2,4 md, Tủ trên 2 md);
   - "+ Dòng hạng mục";
   - Ngày lắp lần 2 và Hạn xưởng xong;
   - **"Nối với phát sinh"**;
   - Tên thẻ mới và Ghi chú cho xưởng.

   Danh sách "Nối với phát sinh" có **hai dòng giống hệt nhau** "Kính không phí · 07/12/2026 · CRM — Kinh doanh #305", và hai dòng "Kính có phí" cũng trùng. **Không biết dòng nào là "đổi màu cánh"**, nên chọn dòng đầu.
   Đã tích Tủ bếp dưới, để trống ngày (đi theo deal), gõ tên "[THỬ-V7-XUONG] Cánh tủ dưới đổi màu trắng mờ (X1)" và ghi chú, rồi bấm **Tạo đơn phát sinh**.
9. Ra thẻ **SX #29**: hạng mục Tủ bếp dưới 2,4 md, lắp 14/12 theo deal, hạn xưởng 12/12, ghi chú đúng.
   Dòng Lắp đặt ghi "đi theo thẻ Lắp đặt của đơn gốc #23", **nhưng #23 ghi "Chưa có đơn vị lắp đặt"**. #23 có thêm dòng "Đơn con: Phát sinh #29".
   Thẻ #29 **không ghi đã nối với phát sinh nào**.
10. Quay lại #23: ô X1b ("Kính không phí", có lời ghi) **tự chuyển sang Xong** khi tạo đơn có nối. Dòng đầu trong danh sách hoá ra đúng là X1b, nhưng là may.
11. Ô X1 cũ (không lời ghi, trùng việc): phía xưởng **không có nút "Không cần làm" kèm lý do**, chỉ có đánh dấu xong, xoá, hoặc đổi trạng thái Chờ → Đang làm → Xong.
    Đã ghi lý do vào Mô tả qua "Sửa phân công": "[THỬ-V7-XUONG] Đóng: trùng với ô X1b … đã làm bằng đơn phát sinh SX #29". Rồi bấm trạng thái hai lần để thành Xong.
    Hộp "Sửa phân công" có ô "+ Thêm người vào dự án…" liệt kê toàn bộ nhân viên của công ty, kể cả người thật (không chép tên ở đây).
12. **Sale xác nhận** (xem lúc khoảng 10:55):
    - Cả hai ô "Kính không phí" hiện **"Xong"** trên deal #305. Khối "Phát sinh đang mở" giảm từ 4 xuống 3.
    - **Chuông Sale không có tin nào** về việc xưởng nhận hay làm xong ô, hay về đơn #29. SX #29 chỉ hiện trong danh sách thẻ của trang Dự án.
    - Lý do "Đóng: trùng…" **không hiện bên Sale**: dòng ô chỉ có tên, người, "Xong", hạn, thẻ.
    - Sale thấy ô "Kính có phí" của S1 đã thành **"Đang làm"**. Xưởng không bấm vào ô đó: lúc khoảng 10:52, phía xưởng vẫn thấy ô này "Chờ". Chưa rõ ai đổi.

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X1-10 | Xưởng làm xong ô (tạo đơn #29) nhưng Sale **không nhận tin nào**; phải tự mở Dự án mới biết | Thiếu thông báo khi ô xong hay khi có đơn phát sinh mới | **Gây phiền**: Sale không biết để báo khách |
| X1-11 | Lý do đóng ô mà xưởng ghi vào Mô tả không hiện bên Sale: Sale chỉ thấy "Xong", không biết ô trùng hay đã làm | Đã ghi ở X1-8 | Gây phiền |

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X1-6 | "Nối với phát sinh" có các dòng giống hệt nhau (loại · ngày · deal), không có nội dung, nên xưởng phải chọn mò | Thiếu thông tin trong danh sách | **Gây phiền**: nối sai thì ô sai tự xong |
| X1-7 | Đơn #29 ghi "đi theo thẻ Lắp đặt của đơn gốc #23", nhưng #23 không có thẻ Lắp đặt | Câu 542 không kiểm đơn gốc có LĐ không | Gây phiền |
| X1-8 | Xưởng không có cách "đóng ô có lý do" (Không cần làm + lý do). Phải chép lý do vào Mô tả rồi bấm Xong; bên Sale có thể chỉ thấy "Xong" | Thiếu chức năng phía xưởng | Gây phiền |
| X1-9 | Thẻ đơn phát sinh (#29) không ghi đã nối với phát sinh nào | Thiếu thông tin | Nhỏ |
| X1-1 | Ô phát sinh tới xưởng **không mang nội dung phát sinh**. Tên ô chỉ là "Làm phần phát sinh: <loại> có / không phí", mô tả trống; trên thẻ SX không có chỗ nào ghi "khách đổi màu cánh" | Thiếu thông tin: nội dung phát sinh nằm ở deal, xưởng không mở được deal | **Gây phiền**, gần chặn: xưởng nhận việc mà không biết làm gì, phải hỏi Sale ngoài hệ thống |
| X1-2 | Tên ô gần trùng: hai ô "Kính có phí" và một ô "Kính không phí" trên cùng thẻ. Loại phát sinh "Kính" không tả được "đổi màu cánh tủ" | Đặt tên theo loại, không theo nội dung | Gây phiền |
| X1-3 | Xưởng đã mở thẻ và tab Phát sinh mà ô vẫn "Chưa xem" bên Sale | "Đã xem" không tính khi mở thẻ, hoặc phải bấm đúng chỗ (không rõ chỗ nào) | Gây phiền |
| X1-4 | Ô tự gắn vào #23; Sale không chọn được thẻ SX khác (#26, #27) | Thiếu lựa chọn | Nhỏ |
| X1-5 | Bấm tin chuông thì mở thẻ ở tab Công việc, không trỏ tới ô phát sinh | Liên kết chưa đúng chỗ | Nhỏ |

- [đề xuất] Ô phát sinh mang theo nội dung phát sinh: tiêu đề hoặc mô tả lấy từ ghi chú Sale, và có đường mở phát sinh gốc.
- [đề xuất] Mở ô (hoặc bấm vào ô) thì tính "đã xem". Tin chuông mở thẳng tab Phát sinh.

### Việc đội lắp nhờ: đưa SX #26 tới "Bàn giao Lắp đặt"

Lý do: Lắp đặt #1 bị khoá "xưởng chưa bàn giao", nên đội lắp không làm được L1.

Đã bấm trên `xuong.localhost:5174` sau khi người dùng đăng nhập. Mở thẻ #26 và bấm lần lượt các bước trên thanh Tiến trình:
Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng → Hoàn thành – đóng gói.
Thẻ ghi "Hoàn thành – đóng gói · Kết thúc 07/12/2026". Đã nhắn đội lắp thử lại.

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X3-6 | Thẻ Sản xuất **không có cột tên "Bàn giao Lắp đặt"** mà câu khoá của Lắp đặt nhắc tới. Chỉ có 5 bước, cột cuối là "Hoàn thành – đóng gói". Người dùng phải tự đoán cột cuối là bàn giao | Chữ trên hai màn không khớp | Gây phiền |
| X3-7 | Chuyển hết 4 bước trong chưa tới 1 phút, mỗi bước một cái bấm. Việc "Xử lý sự cố: Sự cố" vẫn 0/1 mà không bị chặn, không có câu nhắc. Thẻ #26 thực tế là hàng cắt sai, đã có đơn làm lại #27, vẫn lên được "Hoàn thành" | Không kiểm việc còn mở khi chuyển bước | Gây phiền |

### Đội lắp hỏi về sự cố L2 trên LĐ #1 (xem lúc khoảng 10:05)

Sự cố đội lắp báo: "[THỬ-V7-LAP] Lắp xong khách thấy cánh tủ dưới số 1 bị trầy 5cm, đòi thay cánh", có tích "Cần xưởng xử lý".
Đội lắp đặt mức "Xử lý tại chỗ", vì mức "Thiếu / sai hàng" bắt tải ảnh mà phiên không chọn được tệp.
1. Chuông xưởng **có** tin lúc 09:56: "Sự cố cần xưởng xử lý ở [Lắp đặt – Vận chuyển #1] …".
2. SX #26 **có** dòng mới trong khối "Đội lắp báo thiếu / sai hàng (2)", kèm nút "Tạo đơn làm lại" riêng.
   Sự cố mức "Xử lý tại chỗ" vẫn nằm dưới tiêu đề "thiếu / sai hàng", chữ không khớp (nhỏ).
3. **Không** có ô phiếu phát sinh nào tự mở cho xưởng: Phân công phát sinh vẫn chỉ có ô cũ "Xử lý sự cố: Sự cố".
   Lần tải đầu, khối này báo "Máy chủ đang bận, chưa tải xong".
   Sau khi #26 vào "Hoàn thành", khối Lệnh sản xuất không còn dòng Đơn bán / Lắp đặt; "Xưởng xong" ghi "Chưa xếp", "Lấy hàng" ghi "Chưa đặt" (trước đó là 17/12 và 18/12 08:00).

### Đội lắp nhờ: "Tạo đơn làm lại" cho sự cố trầy 5cm (khoảng 10:09)

Bấm "Tạo đơn làm lại" ở dòng [THỬ-V7-LAP] trên SX #26.
Hộp tạo ghi: "Thẻ Sản xuất mới (đơn phát sinh của thẻ này), nối với sự cố; đội lắp, điều phối và Sale được báo".
Hộp chỉ có hai ô: **Tên đơn** (lấy sẵn từ sự cố) và **Ngày lắp lần 2** (gõ 22/12/2026). **Không có ô chọn hạng mục.**
Kết quả là thẻ **SX #28** "Làm lại — [THỬ-V7-LAP] …":
- Lắp 22/12, hạn xưởng 19/12, cột Chờ tiếp nhận.
- Ghi chú có câu "Từ sự cố ở [Lắp đặt – Vận chuyển #1] …".
- **"Chưa có hạng mục (bên bán chưa nhập dòng hàng / đơn hàng)"** và **"Chưa có đơn vị lắp đặt."**

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X3-11 | Đơn làm lại tạo từ sự cố **không có hạng mục**: xưởng không biết làm lại cánh nào, kích thước, màu gì. Câu "bên bán chưa nhập dòng hàng" đổ cho Sale, nhưng đơn do xưởng tạo | Thiếu ô hạng mục trong hộp "Tạo đơn làm lại". Hộp "Đơn phát sinh" ở Thao tác thì có ô này | **Gây phiền** |
| X3-12 | Đơn #28 cũng "Chưa có đơn vị lắp đặt", giống #27 (X3-9) | Như X3-9 | Như X3-9 |
| X3-14 | **Đội lắp xác nhận** (10:1x): chuông đội có tin 10:09 "Đã tạo đơn làm lại [SX #28] … Ngày lắp lần 2: 22/12/2026"; thẻ LĐ #1 hiện "Đơn làm lại đang chờ: #28"; sự cố ghi "· đơn làm lại #28". Vậy đơn làm lại **có đi theo thẻ LĐ cũ** (X3-12 nhẹ hơn X3-9). Nhưng đội không có ô việc mới, và #28 chưa có hạng mục nên đội chưa biết lần 2 mang gì. Còn **#27 đã biến khỏi danh sách "đang chờ"** trên LĐ #1, vì #27 sang Hoàn thành mà không bàn giao: lần lắp 2 của #27 mất dấu phía đội | Đơn làm lại chỉ hiện ở LĐ khi còn "đang chờ"; xong mà không bàn giao thì rơi mất | **Gây phiền** (#27 do thử mà sang Hoàn thành; ngoài đời có thể gặp khi xưởng chuyển cột nhầm) |
| X3-13 | Mô tả của #28 chép cả ghi chú cũ "[THỬ-V6-XUONG] Cắt sai 2 tấm…" của thẻ gốc, không liên quan sự cố trầy cánh | Chép mô tả máy móc | Nhỏ |

### PM nhờ: bàn giao Lắp đặt cho SX #27 (đội lắp cần thẻ LĐ thứ hai cho L4)

**Giao diện không có cách.**
- Thẻ #27 ghi "Chưa có đơn vị lắp đặt." nhưng không có nút chọn đơn vị; menu Thao tác cũng không có.
- Hướng dẫn "?" ghi: "kéo thẻ vào cột có cờ 'Bàn giao Lắp đặt' (thường là Hoàn thành – đóng gói), hộp Bàn giao Lắp đặt hiện".
- Cột "Hoàn thành – đóng gói" nằm xa bên phải nên không kéo tới được. Dùng nút **Chuyển giai đoạn → Hoàn thành – đóng gói** trên Kanban: sau khoảng 5 giây thẻ mới chuyển, không có câu báo nào.
- Hộp bàn giao **không hiện**. #27 giờ ghi "Kết thúc 07/12/2026" mà vẫn "Chưa có đơn vị lắp đặt". Nút "Đổi ngày lắp lần 2" cũng biến mất.

Hệ quả: đơn làm lại #27 thành **"xong" trên giấy** để thử bàn giao. Thực tế chưa làm gì.

| # | Chỗ | Vì sao | Mức |
|---|---|---|---|
| X3-9 | Đơn làm lại không có đơn vị lắp đặt, và xưởng không có nút nào để bàn giao. Chuyển tới cột cuối cũng không hiện hộp bàn giao như hướng dẫn nói | Hướng dẫn chỉ sai: đơn làm lại **đi theo thẻ LĐ cũ** (LĐ #1 hiện "Đơn làm lại đang chờ: #…", xem X3-14), không cần bàn giao mới. Nhưng không màn nào nói điều này, và chuyển đơn tới Hoàn thành thì nó rơi khỏi danh sách đang chờ | **Gây phiền.** Lúc đầu ghi chặn việc; hạ mức sau khi đội lắp xác nhận #28 hiện trên LĐ #1 |
| X3-10 | Nút "Chuyển giai đoạn" trên Kanban mất khoảng 5 giây mới chuyển, không có câu báo đã chuyển | Phản hồi chậm | Nhỏ |

- [đề xuất] Thẻ đơn làm lại ghi rõ "Lắp đặt: đi theo LĐ #… (đang chờ)", thay cho câu "Chưa có đơn vị lắp đặt".
  Hướng dẫn "?" sửa lại cho đúng: đơn làm lại không cần bàn giao mới.
  Đơn làm lại đã sang Hoàn thành vẫn giữ trên thẻ LĐ cho tới khi lắp xong.
- [đề xuất] Câu khoá ở Lắp đặt ghi đúng tên cột cuối của Sản xuất: "chờ xưởng chuyển tới 'Hoàn thành – đóng gói'".
- [đề xuất] Thẻ còn việc phát sinh mở (0/1) thì hỏi lại trước khi chuyển sang "Hoàn thành".

---

## Kiểm bản sửa 542–543 (PM áp dev 07/12, bấm trên `xuong.localhost:5174`, khoảng 10:30)

| # | Kiểm gì | Kết quả |
|---|---|---|
| 1 | Sale thêm ô Xưởng có lời ghi vào SX #27. Bấm tin chuông phải mở thẳng tab Phát sinh; việc phát sinh có mô tả là lời ghi của Sale; ô thành "Đã xem" | **Đạt phần lớn, thử trên SX #23 thay cho #27.** Hộp "Thêm ô" của Sale chỉ cho chọn #23 hoặc #28; #27 không có, có lẽ vì #27 đã ở Hoàn thành. Kết quả: (a) chuông xưởng có tin 10:47 "Phát sinh cần bạn xử lý — Làm phần phát sinh: Kính không phí · [Sản xuất #23] … hạn 12/12/2026 — [THỬ-V7-SALE] Đổi màu cánh tủ dưới sang trắng mờ" ✅ có lời ghi. Tin đi kèm "Bạn có việc mới: …" thì **không** có lời ghi. (b) Bấm tin mở thẳng **tab Phát sinh** của #23 ✅. (c) Ô hiện dòng mô tả "[THỬ-V7-SALE] Đổi màu cánh tủ dưới sang trắng mờ" ngay dưới tên ✅. (d) "Đã xem": **không thấy bước "Đã xem"**. Sale chỉ thấy ô nhảy thẳng sang "Xong" sau khi xưởng làm; trước đó ô vẫn "Chưa xem", dù xưởng đã mở thẻ. Chuông Sale không có tin xưởng đã xem hay đã làm |
| 2 | SX #27 và #28: dòng Lắp đặt ghi "đi theo thẻ Lắp đặt của đơn gốc" | **Đạt.** Cả hai thẻ ghi "Lắp đặt: đi theo thẻ Lắp đặt của đơn gốc — đội lắp thấy đơn này ở mục 'Đơn làm lại đang chờ'", không còn "Chưa có đơn vị lắp đặt". **Còn hở với #27:** #27 đã sang Hoàn thành nên đội lắp báo #27 **không còn** trong mục "Đơn làm lại đang chờ". Câu trên thẻ #27 vì thế không đúng (xem X3-14) |
| 3 | Hộp "Tạo đơn làm lại" từ sự cố còn mở có danh sách hạng mục và số lượng | **Đạt.** Mở từ sự cố V6 "1 tấm cánh trầy" trên SX #26. Hộp có thêm mục "Hạng mục làm lại (đánh dấu và ghi số lượng phần làm lại)", dòng "Tủ bếp dưới MDF chống ẩm (md)". Tích vào thì hiện ô "Số lượng làm lại". Dòng dưới ghi "Không chọn hạng mục nào: đơn không có hạng mục, ghi phần làm lại bằng lời ở tên đơn". Đã bấm **Huỷ**, không tạo đơn. Ghi thêm (nhỏ): số lượng theo đơn vị của dòng hàng (md), nên không ghi được "2 tấm" hay "1 cánh" |
| 4 | Xoá một việc bắt buộc: có hộp cảnh báo và ô lý do | **Chưa thử được đúng.** Các thẻ thử của xưởng (#26, #27, #28) không có việc nào ghi "bắt buộc". Thử xoá việc "Xử lý sự cố: Sự cố" (ô phát sinh) trên #26: hộp "Xoá việc?" chỉ ghi "Việc và checklist của nó bị xoá, không khôi phục được", **không có ô lý do**. Đã bấm **Huỷ**, việc còn nguyên. Muốn thử đúng cần một thẻ có việc bắt buộc từ bộ nhiệm vụ giai đoạn |

---

## Dữ liệu thử đã tạo trên dev

| Dữ liệu | Ở đâu |
|---|---|
| Tiếp nhận lệnh (09:02 07/12) | SX #26 |
| Phát sinh "Sự cố xưởng · Không phí · [THỬ-V7-XUONG] Xưởng cắt sai 2 tấm MDF tủ dưới, phải cắt lại" | SX #26, tab Phát sinh |
| Ô "Xếp lịch lắp cho phát sinh: Sự cố xưởng" → Thử Lắp Đặt, hạn 09/12, nối LĐ #1 | SX #26, phiếu phát sinh |
| Chuyển SX #26 từ "Tiếp nhận lệnh" tới "Hoàn thành – đóng gói" (kết thúc 07/12), theo lời nhờ của đội lắp | SX #26 |
| SX #27: Tiếp nhận (09:57 07/12); đổi ngày lắp lần 2 từ 21/12 sang 19/12, lý do "[THỬ-V7-XUONG] Khách giục sớm 3 ngày…" | SX #27 |
| Thẻ **SX #29** "[THỬ-V7-XUONG] Cánh tủ dưới đổi màu trắng mờ (X1)", đơn phát sinh từ #23, nối phát sinh X1b | Sản xuất, Chờ tiếp nhận |
| Hai ô "Làm phần phát sinh: Kính không phí" trên SX #23 → Xong; ô cũ có mô tả "[THỬ-V7-XUONG] Đóng: trùng…" | SX #23, tab Phát sinh |
| Thẻ **SX #28** "Làm lại — [THỬ-V7-LAP] Lắp xong khách thấy cánh tủ dưới số 1 bị trầy 5cm, đòi thay cánh", lắp lần 2 22/12 (đội lắp nhờ tạo) | Sản xuất, Chờ tiếp nhận |
| SX #27: chuyển tới "Hoàn thành – đóng gói" (Kết thúc 07/12) để thử bàn giao Lắp đặt; **chưa làm thật** | SX #27 |
| Thẻ **SX #27** "Phát sinh — [THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)", lắp lần 2 21/12, hạn xưởng 19/12, nối phát sinh Sự cố xưởng #26 | Sản xuất, cột Chờ tiếp nhận |
