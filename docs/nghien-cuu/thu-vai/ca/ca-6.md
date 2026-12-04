# Ca 6 — Xe tới công trình, khách không nhận vì chưa đủ tiền, mà cổng đã bị ghi đè

Chủ ca: điều phối / đội lắp · Tham gia: Sale, kế toán · Ngày 03/12/2026 · nhánh `viec/pkmax-bit` `8972969`

**Cách xác nhận:** dev không có công ty nào bật Lắp đặt – Vận chuyển → phần lắp chạy bằng **PGlite** (183 migration 001…450, 0 lỗi) với người giả:
Bán (Sale, người 08 đứng thay kế toán vì chưa có vai "Kế toán"), Xưởng (quản đốc), Lắp A (điều phối + đội tham gia thẻ). File tạm `zz_ca678.test.sql` đã xoá.
Phần Sale / kế toán: đã nhắn hai phiên đó làm trên giao diện (mục 7). Không có thẻ `[THỬ-CA6]` nào trên dev.

## 1. Diễn biến
| Bước | Ai | Làm gì (hàm / màn) | Hệ thống trả |
|---|---|---|---|
| 0 | Sale, xưởng | Deal 6 tr, đợt "Cọc" 1 tr hạn hôm qua, **chưa thu**. Xưởng hoàn thành, bàn giao Lắp A; điều phối tiếp nhận. | Thẻ Lắp đặt ở cột đầu; cổng: "đợt Cọc (hạn 02/12) chưa thu đủ" |
| 1 | Điều phối | Ghi đè cổng, lý do "Khách hứa chuyển khoản tối nay" (`ghi_de_cong_giao`) | OK, thẻ sang cột Vận chuyển. **Sale, kế toán: 0 tin.** |
| 2 | Đội | Tới nơi, khách không nhận. Ghi Sự cố "Khách không nhận hàng: chưa chuyển đủ tiền. Hàng chở về." | OK. **Không ai nhận tin.** |
| 3 | Đội | Đề nghị dời ngày lắp +5 ngày, bên gây trễ = khách | OK → Sale nhận tin "đề nghị dời ngày lắp" |
| 4 | Điều phối | Ghi phí chuyến hỏng 300.000 (phát sinh có phí) trên thẻ Lắp đặt | OK → hoá đơn ở **công ty Lắp**, gắn thẻ Lắp đặt, "chưa thu", không gắn khách |
| 5 | Điều phối | Kéo thẻ lùi về cột đầu | OK, không hỏi lý do |
| 6 | Sale | Duyệt đề nghị "Khách hứa trả trước ngày mới" | OK: ngày lắp 23/12 → 28/12; **ngày lấy hàng vẫn 18/12** (đã qua chuyến hỏng, không tự dời) |
| 7 | Kế toán | Ghi khoản thu cọc 1 tr (dựng thẳng trong PGlite) | — |
| 8 | Điều phối | Kéo thẻ vào lại cột Vận chuyển | OK, cổng đạt (không cần ghi đè) |

Tin trong cả ca: Sale 1 (đề nghị dời), điều phối 1 (ngày lắp đổi), kế toán 0, xưởng 0.
Nhật ký thẻ Lắp đặt: `UPDATE: Ghi đè cổng giao hàng: Khách hứa…` · 2× `ban_ghi_phat_sinh INSERT` · `UPDATE` (kéo lùi, không lý do) · `UPDATE: Dời ngày lắp (khách): …` · `UPDATE`.

## 2. Kết cục thật
**Thất bại giao hàng, rồi gỡ được** — nhưng gỡ được là nhờ khách tự trả cọc. Hệ thống không giúp bên nào biết kịp: Sale biết qua "đề nghị dời", không biết vì sao
(không biết cổng bị ghi đè, không thấy sự cố); kế toán không biết gì; phí chuyến hỏng nằm ở hoá đơn không ai thu.

## 3. Hệ thống giúp được
- Cổng chặn đúng lúc đầu; vào lại cột cổng sau khi kéo lùi thì cổng chặn lại (không có "vé ghi đè" vĩnh viễn); thu đủ thì qua.
- Lý do ghi đè vào nhật ký thẻ. Đề nghị dời ngày lắp có bên gây trễ = khách, Sale duyệt một chỗ, cả chuỗi đổi ngày.

## 4. Không giải quyết được
| # | Thiếu gì | Hậu quả | Loại |
|---|---|---|---|
| 1 | Ghi đè cổng **không báo** Sale / kế toán bên bán; quyền ghi đè ở bên lắp | Bên lắp quyết thay bên bán việc "giao khi chưa thu" | thiếu thông báo, sai chỗ quyền |
| 2 | Sự cố **không báo** ai | Sale chỉ thấy "xin dời", không biết khách từ chối vì tiền | thiếu thông báo |
| 3 | Không có trạng thái "hàng chở về / lưu kho" | Thẻ SX vẫn "Hoàn thành – đóng gói"; không ai biết hàng đang ở đâu, ai giữ | thiếu nơi ghi |
| 4 | **Ngày lấy hàng không dời** theo lần giao lại | Lịch vẫn ghi "Lấy 18/12"; chuyến thứ hai không có ngày lấy hàng mới trừ khi điều phối nhớ sửa | thiếu chức năng |
| 5 | Phí chuyến hỏng: hoá đơn ở công ty Lắp, không gắn khách, không có "bên chịu" | Không thu được của khách, không đòi được bên bán | thiếu nơi ghi, tiền |
| 6 | Không đếm số chuyến / lần giao | Không đo được "giao hỏng bao nhiêu lần" | thiếu thông tin |

## 5. Đề xuất
- [đề xuất] **TRÌNH ANH HÙNG** (tiền, quyền giữa công ty): điều phối chỉ "xin mở cổng"; Sale hoặc kế toán bên bán duyệt; mỗi lần mở báo cả hai, hiện trên sổ tiền deal
  (đã thống nhất 4 vai, `doi-lap.md` mục 2b).
- [đề xuất] Sự cố báo Sale + điều phối; sự cố loại "khách từ chối nhận" tự gợi ý đề nghị dời ngày lắp.
- [đề xuất] Nút "Giao không thành" trên thẻ Lắp đặt: bắt lý do, chọn hàng về đâu (xưởng / kho đội), tự xoá ngày lấy hàng cũ và bắt chọn ngày mới, đếm lần giao.
- [đề xuất] **TRÌNH ANH HÙNG** (tiền): phí chuyến hỏng có ô "bên chịu"; nếu = khách thì thành phát sinh trên **deal** (bên bán thu), không phải hoá đơn ở công ty Lắp.

## 6. Cách xác nhận
PGlite (khoá `C6_*`) + đọc mã: `275_quyen_erp.sql` 446–457 (ghi đè không báo), `425_phat_sinh_giam_va_han.sql` (`ghi_phat_sinh` không báo, hoá đơn ở `b.cong_ty_id`),
`416_doi_ngay_lap_ly_do.sql` (đổi ngày lắp không đụng `ngay_giao`).

## 7. Phần các vai khác (giao diện)
- **Sale** (tài khoản "Thử Sale"): **không thấy "cổng bị ghi đè" ở đâu.** Trang Hạn chỉ có hạn thẻ / ngày lắp / lấy hàng / hạn chốt khách; chuông chỉ có tin chứa
  chữ khoá gấp; không có tin sự cố. Sale muốn tin **GẤP** "Cổng giao hàng #… bị mở khi khách còn thiếu X đ — người mở, lý do".
- **Kế toán** (PGlite của phiên kế toán + lần bấm thật trước trên deal #278; phiên đăng nhập kế toán trên dev đã mất nên chưa bấm lại ca này):
  - Kế toán bên bán **không thấy** hoá đơn 300k của công ty Lắp: tab Tiền chỉ hiện "còn dòng ở công ty khác bạn không xem được"; Công nợ bên bán không có.
  - Muốn thu của khách: Sale ghi phát sinh có phí 300k **trên deal** → hoá đơn bán cho khách, có trong Công nợ bên bán. Làm được, nhưng không nối với hoá đơn của Lắp.
  - Kết quả **2 hoá đơn cho một chuyến**: hoá đơn của Lắp (không ai nợ) và hoá đơn bán cho khách. Khoản bên bán phải trả Lắp 300k **không có sổ chi** để ghi.
  - Kế toán 0 tin suốt ca (khớp PGlite).
  → Thêm vào mục 4: **không có sổ phải trả giữa các công ty** trong hệ sinh thái (bên bán ↔ đơn vị lắp). **TRÌNH ANH HÙNG.**
