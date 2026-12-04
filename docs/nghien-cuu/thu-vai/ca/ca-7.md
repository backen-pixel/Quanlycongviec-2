# Ca 7 — Lúc lắp phát hiện thiếu một hạng mục → đơn làm lại, dời lắp lần 2, khách đòi bồi thường

Chủ ca: điều phối / đội lắp · Tham gia: xưởng, Sale, kế toán · Ngày 03/12/2026 · nhánh `viec/pkmax-bit` `8972969`

**Cách xác nhận:** như ca 6 — PGlite với người giả (dev không có công ty bật Lắp đặt), file tạm đã xoá; phần xưởng / Sale / kế toán nhắn các phiên đó làm trên giao diện (mục 7).
Không có thẻ `[THỬ-CA7]` nào do phiên đội lắp tạo trên dev.

## 1. Diễn biến
| Bước | Ai | Làm gì | Hệ thống trả |
|---|---|---|---|
| 0 | Kế toán | Deal 6 tr, đã thu cọc 1 tr → cổng đạt | — |
| 1 | Điều phối | Kéo thẻ Lắp đặt sang cột Vận chuyển (đi lắp lần 1) | OK |
| 2 | Đội | Ghi Sự cố "Thiếu cánh tủ trên số 3. Lắp được phần còn lại." | OK. **Không ai nhận tin** (xưởng, Sale, điều phối đều 0). |
| 3 | Quản đốc | Từ thẻ SX (đã ở cột hoàn thành) tạo "đơn phát sinh" "Làm lại cánh tủ trên số 3" (`tao_sx_con`) | OK — đơn làm lại thành **thẻ SX mới** (#3), nhận theo ngày lắp |
| 4 | Đội | Xem thẻ Lắp đặt: danh sách "đơn con" | **Trống** — đội không thấy có đơn làm lại |
| 5 | Đội | Đề nghị dời ngày lắp +7 "Chờ xưởng làm lại cánh tủ", bên gây trễ = nội bộ | OK → Sale nhận tin |
| 6 | Sale | Duyệt | OK: ngày lắp đổi (23/12 → 30/12); **đơn làm lại nhận ngày lắp mới** (quản đốc nhận tin "Ngày lắp của [Sản xuất #3] Làm lại…"); đội nhận tin |
| 7 | Sale | Ghi phát sinh **giảm** 500.000 "Bồi thường khách vì lắp 2 lần" trên deal | OK (hoá đơn âm, "đã thu"); **kế toán 0 tin** |
| 8 | Sale | Thử giảm 9 tr (vượt còn phải thu) | Chặn: "Giảm vượt số còn phải thu… Khách đã trả thì phần giảm là hoàn tiền — trình duyệt, chưa ghi ở đây" |
| 9 | Điều phối | Nghiệm thu thẻ Lắp đặt (kéo sang cột cuối) **trong khi đơn làm lại chưa xong** | **OK, thẻ kết thúc** — không chặn, không cảnh báo |

Nhật ký deal: `UPDATE: Dời ngày lắp (nội bộ): …` · `ban_ghi_phat_sinh INSERT` (giảm).

## 2. Kết cục thật
**Cự lộn được giải trên giấy, chưa giải thật.** Hàng thiếu được làm lại và ngày lắp lần 2 đi đúng chuỗi (điểm mạnh). Khách được giảm 500k.
Nhưng: (a) không ai ghi **ai chịu** 500k và chi phí làm lại — bên bán tự gánh vì không có chỗ đòi xưởng / đội; (b) thẻ Lắp đặt **đã kết thúc** trong khi cánh tủ chưa lắp,
nên lần lắp thứ hai không còn thẻ nào theo dõi; (c) không có lịch sử "đã lắp phần 1 ngày 23/12" — ngày lắp bị ghi đè thành 30/12.

**Bổ sung (PGlite, khi trả lời ca 4 của xưởng):** đơn làm lại tiếp nhận được rồi "Bàn giao Lắp đặt" **riêng** được → thẻ Lắp đặt mới cho lần 2, có ngày lấy hàng riêng.
Nhưng ngày lắp của thẻ mới = ngày lắp của **deal** (một ô): hẹn ngày lần 2 phải đổi ngày lắp deal, kéo theo thẻ Lắp đặt lần 1 nếu chưa kết thúc. Không ai hướng dẫn đường này;
điều phối dễ nghiệm thu thẻ lần 1 (bước 9) mà không biết phải chờ thẻ lần 2.

## 3. Hệ thống giúp được
- Xưởng tạo đơn làm lại từ thẻ SX đã hoàn thành; đơn làm lại nhận ngày lắp của deal và dời theo khi Sale đổi.
- Đề nghị dời ngày lắp có lý do + bên gây trễ, Sale duyệt một chỗ, cả chuỗi (SX, đơn làm lại, Lắp đặt) đổi theo và được báo.
- Phát sinh giảm trên deal có lý do, có chặn vượt.

## 4. Không giải quyết được
| # | Thiếu gì | Hậu quả | Loại |
|---|---|---|---|
| 1 | Sự cố không báo xưởng / Sale / điều phối | Xưởng chỉ biết nếu đội gọi điện | thiếu thông báo |
| 2 | Sự cố không nối sang đơn làm lại | Không biết đơn làm lại nào xuất phát từ sự cố nào | thiếu nơi ghi |
| 3 | Đội lắp **không thấy** đơn làm lại trên thẻ Lắp đặt | Đội không biết lần 2 mang thêm gì | thiếu thông tin |
| 4 | Nghiệm thu **không chặn** khi còn đơn làm lại / sự cố mở | Thẻ đóng, lần lắp 2 không còn thẻ theo dõi, khách có thể bị đòi đợt cuối khi chưa lắp đủ | thiếu chức năng |
| 5 | Một ô "ngày lắp" cho nhiều lần lắp | Mất lịch sử lần 1; không có "lắp lần 2" trên lịch | thiếu nơi ghi |
| 6 | Không có "bên chịu" cho bồi thường / làm lại | Bên bán gánh hết; không thành khoản đòi xưởng hay đội | thiếu nơi ghi, tiền |
| 7 | Bồi thường vượt số còn phải thu = hoàn tiền: **không có đường** ("trình duyệt, chưa ghi ở đây") | Khách đã trả đủ thì không ghi bồi thường được | thiếu chức năng, tiền |
| 8 | Kế toán không được báo khi Sale giảm tiền | Công nợ đổi mà kế toán không biết | thiếu thông báo |

## 5. Đề xuất
- [đề xuất] Sự cố loại "thiếu / sai hàng" báo quản đốc + Sale kèm ảnh; nút "Tạo đơn làm lại" trên thẻ SX lấy sẵn nội dung sự cố (đã thống nhất với xưởng, `doi-lap.md`).
- [đề xuất] Thẻ Lắp đặt hiện "Đơn làm lại đang chờ" (tên, ngày xưởng xong); **chặn nghiệm thu** khi còn đơn làm lại hoặc sự cố mở (hoặc nghiệm thu "một phần").
- [đề xuất] Lịch sử lần lắp: mỗi lần giao / lắp một dòng (ngày, đội, kết quả), thay cho ghi đè một ô ngày lắp.
- [đề xuất] **TRÌNH ANH HÙNG** (tiền giữa công ty): ô "bên chịu" (khách / xưởng / đội lắp / bên bán) cho bồi thường và chi phí làm lại; bên chịu khác bên bán thì thành khoản đòi nội bộ.
- [đề xuất] **TRÌNH ANH HÙNG** (tiền): đường "hoàn tiền cho khách" có duyệt; mọi giảm / hoàn báo kế toán.

## 6. Cách xác nhận
PGlite (khoá `C7_*`) + đọc mã: `274_lenh_san_xuat_con.sql` (`tao_sx_con`), `thong_tin_lenh` của thẻ Lắp đặt trả `con` rỗng,
`269_gop_ham_048.sql` (`chuyen_buoc` không kiểm đơn làm lại), `425_phat_sinh_giam_va_han.sql` dòng 60–68 (chặn giảm vượt).

## 7. Phần các vai khác (giao diện)
- **Xưởng (bấm thật trên dev, thẻ SX #4 "[THỬ-XUONG] Khách A", deal #279):**
  - Đưa thẻ #4 từ cột **đầu** sang "Hoàn thành – đóng gói" chỉ **một bấm**, nhảy 4 cột, không hỏi, không cần việc nào xong → thẻ kết thúc.
    Cùng kiểu với lỗ "nhảy qua cột có cổng" của Lắp đặt: chuyển cột không kiểm các cột ở giữa.
  - Từ thẻ đã kết thúc: Thao tác → "Đơn phát sinh" → hộp chỉ có "Tên thẻ mới" + "Ghi chú cho xưởng". **Không chọn được hạng mục, không có loại "làm lại",
    không có bên gây lỗi.** Tạo được SX #6 "[THỬ-CA7] Làm lại cánh tủ trên số 3" (thẻ thử của phiên xưởng, để dọn).
  - Đơn #6 mang **ngày lắp cũ 10/12** của đơn gốc, không có ô ngày lắp lần 2, không hạn, "Xưởng dự kiến xong: chưa xếp", phụ trách = Sale của đơn gốc, "Chờ tiếp nhận".
    Khớp PGlite: đơn làm lại chỉ đổi ngày khi Sale đổi ngày lắp của deal; không có gì nối với chuyến lắp lần 2, và không hiện bên Lắp đặt.
  - Xưởng **không nhận "bên chịu: xưởng"** khi chưa có biên bản giao nhận lúc bốc xe: biên bản ghi đủ mà ra công trình thiếu → đội chịu; biên bản ghi thiếu
    hoặc không có biên bản → xưởng chịu. Hiện không có biên bản nên **cãi không ra**; mặc định xưởng làm lại trước (không để khách chờ), tính sau.
  - Xưởng xác nhận không nhận được tin sự cố của đội, chỉ biết khi đội gọi điện.
  → Kết cục ca 7 giữ là **cự lộn chưa giải thật**: hàng được làm lại, nhưng ai chịu phí bị treo vì thiếu biên bản giao nhận (đề xuất ở `doi-lap.md`, đã thống nhất với xưởng).
- **Sale** (tài khoản "Thử Sale", gọi đúng API của nút giao diện; deal #294 "[THỬ-CA7] Khách lắp hai lần", 30 tr, SX #14, chưa có thẻ Lắp đặt — thẻ thử của phiên Sale, để dọn):
  - Đổi ngày lắp 14/12 → 21/12, lý do "Chờ xưởng làm lại cánh tủ", bên trễ nội bộ: lưu được. Xem trước có: hạn cột thẻ SX (không đổi), hoàn thiện 12/12 → 19/12,
    ngày lấy hàng (trống), cờ "dưới 7 ngày". Không có gì về đội lắp.
  - Phát sinh giảm 500.000 "Bồi thường khách vì lắp 2 lần": ghi được, hoá đơn âm "đã thu", tiền dự án 30 tr → 29,5 tr. **Không có ô "bên chịu"** — bồi thường vì lỗi đội lắp
    trừ vào doanh thu công ty bán.
  - Giảm vượt (40 tr): chặn "Giảm vượt số còn phải thu… (còn 29.500.000 đ). Khách đã trả thì phần giảm là hoàn tiền — trình duyệt, chưa ghi ở đây".
    **Không có đường hoàn tiền nào trên giao diện.** Khớp PGlite.
- **Kế toán** (PGlite + lần bấm thật trước trên deal #278; chưa bấm lại ca này vì mất phiên đăng nhập):
  - Hoá đơn giảm (âm) **không hiện trong Công nợ** (lọc "còn nợ") vì mang trạng thái "Đã thu"; chỉ làm doanh thu ở tab Tiền giảm 500k; không có dòng khoản thu nào.
  - **Nguy cơ thu dư:** hoá đơn gốc vẫn hiện "còn nợ" theo số cũ (không trừ 500k) → kế toán có thể thu đủ số cũ, khách bị thu dư 500k (lỗ G2 của kế toán).
  - Ai chịu 500k: hiện là **bên bán** (giảm doanh thu). Lỗi do xưởng / đội lắp thì **không có đường đòi lại** (không có phải trả âm, không trừ tiền đối tác).
  - Hoàn tiền khi giảm vượt số còn phải thu: **không có đường nào** — hệ thống không giải quyết được. Cần anh Hùng chốt cách ghi.
  → Thêm vào mục 4: thu dư do hoá đơn gốc không trừ khoản giảm (tiền khách — mức CHẶN theo kế toán nếu kế toán thu theo từng hoá đơn).
