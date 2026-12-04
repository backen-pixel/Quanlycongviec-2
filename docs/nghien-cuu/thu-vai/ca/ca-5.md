# Ca 5: Hai đơn bị tráo hàng khi bốc xe

Chủ ca: quản đốc xưởng ("Thử Sản Xuất", Nhôm Kính Phúc Đạt). Tham gia: đội lắp, Sale. Ngày 03/12/2026, dev, mã `viec/pkmax-bit` 8972969.
Dữ liệu:
- deal #290 `[THỬ-CA5] Khách A - 0900000501` (`941aff5f-7965-40bc-bc9e-e86ef601474c`) → SX #11 (`0c4d7ad5-f91e-4845-8df0-147e8a789389`): "Tủ bếp chữ L, 2,4m + 1,8m, cánh xám", lắp 11/12.
- deal #291 `[THỬ-CA5] Khách B - 0900000502` (`f66e57b7-c0a1-4505-8e12-67dc7e1154dd`) → SX #12 (`25d73270-eaa1-4b3c-bad5-584ff0cadc52`): "Tủ bếp chữ I, 3,2m, cánh xám", lắp 11/12.

## 1. Diễn biến

| Lúc | Ai | Làm gì, trên màn nào | Thấy gì |
|---|---|---|---|
| ~10:50 | Sale | Tạo 2 deal giống nhau (cố ý), thắng, bàn giao cùng ngày lắp 11/12. | Hai thẻ SX #11, #12, phụ trách = Thử Sale. |
| ~11:00 | Xưởng | Tiếp nhận cả hai, chuyển tới "Kiểm tra chất lượng". Xem Hạng mục. | Hạng mục hai thẻ **giống hệt**: "… — hạng mục chính · 1 bộ". Ngày xưởng xong cùng 09/12. Phân biệt chỉ bằng tiêu đề (có tên khách + SĐT) và mô tả tự do. |
| ~11:01 | Xưởng | Tìm cách dán tem / in phiếu giao hàng cho từng kiện. | **Không có**: không tem kiện, mã kiện, phiếu giao, in phiếu trên thẻ SX (chỉ chứng từ bán và đơn mua có in). |
| ~11:02 | Xưởng | Chuyển cả hai sang "Hoàn thành – đóng gói" (kết thúc). | Không hỏi gì. Không có bước "giao cho đội lắp / bốc xe" ở phía xưởng vì dev không có Lắp đặt. |
| (giả định 11/12) | Đội lắp | Xe chở cả hai; tới nhà A mở kiện thấy tủ chữ I của B. (Đọc mã + PGlite.) | **Phát hiện:** thẻ Lắp đặt chỉ có hạng mục chép từ thẻ SX; hai thẻ cùng "hạng mục chính 1 bộ" → không kích thước, không ảnh hàng, không mã kiện; đội chỉ biết khi mở kiện. **Ghi sự cố** "nhầm hàng" được, nhưng là chữ tự do trên một thẻ, không nối sang thẻ B, xưởng / Sale / điều phối **không nhận tin**, đội tự xoá được. **Sửa:** không có chức năng đổi hàng giữa hai thẻ, không có khái niệm "chuyến xe / kiện trên xe". Điều phối làm ngoài hệ thống (chở kiện B sang nhà B, kiện A đi chuyến sau). Trên hệ thống chỉ đổi được ngày lấy hàng từng thẻ (báo Sale + xưởng, không lý do) và xin dời ngày lắp A. **Cổng:** chỉ kiểm lúc kéo cột; hàng B có thể đã tới nhà B thật trong khi thẻ B kẹt ở cổng vì chưa thu đủ, cổng không biết hàng đã rời xưởng. |
| ~11:04 | Xưởng | Mở lại SX #11: bấm lùi từ "Hoàn thành" về "Kiểm tra chất lượng", lý do "[THỬ-CA5] Tráo hàng khi bốc xe, kiểm lại". | Lùi được, thẻ mở lại (hết "kết thúc"). Giao diện chỉ hỏi "Đưa thẻ lùi giai đoạn?", không hỏi lý do (lý do trên đây gửi kèm lệnh). |
| ~11:30 | Sale | (Tài khoản "Thử Sale", cùng lệnh của nút giao diện.) Dời ngày lắp #290 (A) 11/12 → 13/12 và #291 (B) 11/12 → 14/12, bên gây trễ "nội bộ". Ghi phát sinh GIẢM 300.000 trên deal A: "[THỬ-CA5] Bồi thường khách A một buổi nghỉ làm vì giao nhầm hàng". | (1) **Không nhận tin** khi xưởng mở lại #11 (lùi cột không báo Sale). (2) Bên gây trễ chỉ có khách / nội bộ / bên thứ ba. Xem trước A tự tính lại "hoàn thiện 09/12 → 11/12", **không biết thẻ đang làm lại**. Xem trước B **rỗng**: SX #12 đã "Hoàn thành" nên bị bỏ khỏi xem trước; không có gì nói hàng B đang nằm ở nhà A / trên xe. (3) **Báo khách: hệ thống không giúp** (tab Hội thoại chỉ dùng khi khách nối Zalo / Facebook; không mẫu tin "dời lịch"). Sale gọi ngoài hệ thống rồi tự ghi bình luận. (4) Bồi thường chỉ ghi được bằng **phát sinh giảm** (hoá đơn âm "đã thu"): trừ thẳng doanh thu bên bán, **không ghi được là lỗi bốc xe** của xưởng hay đội lắp. |

## 2. Kết cục thật

**Sửa sai dây chuyền: làm được, nhưng gần hết nằm ngoài hệ thống.**
- Hai khách đều lỡ ngày lắp 11/12; Sale dời A → 13/12, B → 14/12; khách A được giảm 300.000 bồi thường.
- Phát hiện, chở kiện về đúng nhà, báo khách, chuyến xe thêm: **làm ngoài hệ thống** (gọi điện, trí nhớ).
- Bên chịu: không ghi được. Bồi thường trừ vào doanh thu bên bán; chuyến thêm không có chỗ ghi. Xưởng và đội lắp coi là lỗi quy trình (không tem, không biên bản), bên bán gánh.
- Dấu vết trên hệ thống: lịch sử thẻ #11 có lần lùi cột kèm lý do; deal A có phát sinh giảm; hai deal có lần dời ngày lắp "nội bộ". Không có chỗ nào nói "tráo hàng" nối hai đơn với nhau.

## 3. Chỗ hệ thống giúp được

- Xưởng mở lại được thẻ đã kết thúc bằng cách lùi cột; lịch sử ghi lại lần chuyển.
- Sale dời ngày lắp có lý do + bên gây trễ, cả chuỗi nhận theo.
- Phát sinh giảm ghi được khoản bồi thường cho khách.

## 4. Chỗ không giải quyết được

(bổ sung)

- **Không có gì gắn hàng với đơn:** không tem / mã kiện / phiếu giao; hạng mục hai đơn giống hệt nhau. Lúc bốc xe chỉ dựa vào trí nhớ và chữ viết tay.
- **Không có biên bản giao nhận** (đề xuất từ vòng 2, đội lắp và xưởng đã thống nhất) nên không biết tráo ở khâu nào.
- **Sự cố không đi đâu:** ghi sự cố trên thẻ Lắp đặt không báo ai, không nối sang đơn kia, đội tự xoá được.
- **Không có "chuyến xe":** không đổi hàng giữa hai thẻ được; cả việc sửa (chở kiện sang nhà đúng, chuyến thêm) nằm ngoài hệ thống; lịch không ghi chuyến hỏng.
- **Cổng giao hàng không biết hàng thật đã rời xưởng.**
- **Mở lại / lùi cột không báo ai**; Sale không biết xưởng đang làm lại.
- **Xem trước khi dời ngày lắp bỏ qua thẻ đã "Hoàn thành"** (thẻ B), nên không cảnh báo được hàng đang ở sai chỗ; với thẻ A thì tự tính lại ngày xong như đơn mới.
- **Báo khách không có đường trong hệ thống** khi khách không nối Zalo / Facebook; không mẫu tin "dời lịch".
- **Bồi thường không có bên chịu:** phát sinh giảm trừ thẳng doanh thu bên bán.
- **Ai chịu chuyến thêm:** đội lắp cho rằng đây là lỗi **quy trình** (không có gì để phân biệt hai kiện), bên bán gánh, ghi bài học; xưởng đồng ý vì không có tem. Có tem + biên bản thì phân xử được: tem đúng mà giao nhầm nhà → đội chịu; tem dán nhầm → xưởng chịu.

## 5. Đề xuất

Tất cả là [đề xuất].
1. **In tem kiện** từ thẻ SX lúc "Hoàn thành – đóng gói": số thẻ Lắp đặt + tên viết tắt khách + "kiện x/y" (đội lắp và xưởng cùng ý).
2. **Biên bản giao nhận** lúc bốc xe tick theo tem + ảnh kiện có tem (đã thống nhất ở vòng 2); chưa ký thì thẻ Lắp đặt không sang cột vận chuyển.
3. **Dòng hàng deal sang Hạng mục** của thẻ SX và thẻ Lắp đặt, có kích thước (để phân biệt chữ L 2,4m+1,8m với chữ I 3,2m).
4. **Sự cố "nhầm hàng"** báo Sale + xưởng + điều phối, nối được hai thẻ liên quan, không tự xoá được sau khi đã báo.
5. Cổng giao hàng ghi **lúc hàng rời xưởng** (biên bản ký), không chỉ lúc kéo cột.
6. Lùi cột / mở lại thẻ SX đã kết thúc **bắt lý do và báo Sale + điều phối**.
7. Xem trước khi dời ngày lắp **liệt kê cả thẻ đã hoàn thành nhưng chưa giao** (hàng đang ở xưởng / trên xe).
8. Bồi thường khách ghi kèm **bên chịu** (dùng chung ô "bên gây ra / bên chịu" của ca 4); việc chuyển chi phí giữa công ty bán / xưởng / đội lắp: TRÌNH ANH HÙNG.
9. Mẫu tin "dời lịch" cho Sale (gửi qua kênh đã nối, hoặc chép để gửi tay), có ghi lại đã báo khách lúc nào.

## 6. Cách xác nhận

- Xưởng: bấm thật trên dev bằng tài khoản quản đốc (cùng lệnh mà nút giao diện gọi).
- Sale: bấm thật bằng tài khoản "Thử Sale" (vai Sale kể lại).
- Đội lắp: đọc mã + PGlite (dev không có công ty bật Lắp đặt).

Dữ liệu ca 5 trên dev: deal #290 (lắp 13/12, có phát sinh giảm 300.000), deal #291 (lắp 14/12); SX #11 (mở lại, cột "Kiểm tra chất lượng"), SX #12 (đã "Hoàn thành").
