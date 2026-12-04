# Ca 8 — Hai đơn cùng ngày lắp, một đội: ưu tiên, đổi đội hoặc dời một khách

Chủ ca: điều phối / đội lắp · Tham gia: Sale · Ngày 03/12/2026 · nhánh `viec/pkmax-bit` `8972969`

**Cách xác nhận:** PGlite với người giả (dev không có công ty bật Lắp đặt; file tạm đã xoá) + chạy thật thư viện giao diện `frontend/src/lib/dieuPhoiLap.js`
bằng node với dữ liệu ca này. Chưa nhìn bảng điều phối bằng mắt. Không có thẻ `[THỬ-CA8]` nào trên dev.

## 1. Diễn biến
| Bước | Ai | Làm gì | Hệ thống trả |
|---|---|---|---|
| 0 | Sale | Hai deal, cả hai ngày lắp 23/12, ngày lấy hàng 18/12, cùng về Lắp A; điều phối là phụ trách cả hai thẻ | — |
| 1 | Sale | Lúc đặt ngày lắp, xem trước (`xem_truoc_ngay_lap`) | Chỉ có: ngày cũ / mới, ngày lấy hàng, < 7 ngày, lý do, các thẻ đổi hạn. **Không có gì về lịch đội lắp.** |
| 2 | Điều phối | Lịch lắp / bảng điều phối | Hai thẻ cùng ô (đội × 23/12) → ô tô vàng "Trùng: 2 thẻ lắp cùng ngày" |
| 3 | Điều phối | Kéo thẻ "Lắp" sang 24/12 trên bảng | Chặn: "Ngày lắp đặt ở deal… Ở bảng này chỉ đổi ngày lấy hàng và đội." Không có nút xin dời ngay đó. |
| 4a | Điều phối | **Phương án A — đổi đội**: thẻ 2 sang đội 2 | OK. Đội 2 thấy 1 thẻ, xem SĐT được. **Đội 2 không nhận tin được giao.** **Đội cũ vẫn trong thẻ 2** (còn thấy 2 thẻ, vẫn nhận tin của thẻ đó). |
| 4b | Điều phối | **Phương án B — xin dời khách 1** +2 ngày, bên gây trễ = nội bộ | OK → Sale nhận tin |
| 5 | Sale | Từ chối "Khách đã xin nghỉ làm ngày đó" | OK → điều phối nhận tin từ chối. Đội không được báo. |

Thử thêm thư viện bảng điều phối (node):
- Hai thẻ cùng đội, cùng ngày → trùng. Đổi đội → hết trùng. Đúng.
- Một thẻ lắp 3 ngày (22–24/12) đè lên thẻ khác ngày 23/12 → trùng. Đúng.
- **Thẻ lắp 08:00 và thẻ lắp 14:00 cùng đội cùng ngày → vẫn báo trùng** (không xét giờ lắp). Báo động giả: sáng một nhà, chiều một nhà là chuyện thường.
- Kéo thẻ "Lắp" sang hàng đội khác cùng ngày → được (đổi đội).

## 2. Kết cục thật
**Giải được bằng phương án A (đổi đội)**, nhưng để lại rác: đội cũ vẫn là người tham gia thẻ đã chuyển, đội mới không biết mình được giao.
Phương án B (dời khách) đúng quy trình nhưng Sale từ chối là xong — không có bước tiếp (ưu tiên thẻ nào, ai quyết).

## 3. Hệ thống giúp được
- Bảng điều phối thấy trùng ngay, đổi đội bằng kéo thả hoặc nút Đổi; đổi sang người công ty khác bị chặn.
- Xin dời ngày lắp đi đúng người duyệt (Sale), có lý do, có trả lời hai chiều.

## 4. Không giải quyết được
| # | Thiếu gì | Hậu quả | Loại |
|---|---|---|---|
| 1 | Sale đặt ngày lắp **không thấy lịch đội** | Hứa khách ngày đội đã kín; điều phối phát hiện sau | thiếu thông tin |
| 2 | Trùng lịch không xét **giờ lắp**; điều phối **không đặt được giờ lắp** (chỉ Sale, ở Kế hoạch SX & VC/LĐ) | Không chia sáng / chiều được; cảnh báo giả làm người ta bỏ qua cảnh báo thật | thiếu chức năng |
| 3 | Đổi đội không gỡ đội cũ, không báo đội mới | Hai đội cùng tưởng mình đi, hoặc không đội nào đi | thiếu thông báo |
| 4 | Đội = một người phụ trách, không có "đội" nhiều người, không có sức chứa / ngày | Không biết đội nào còn trống | thiếu nơi ghi |
| 5 | Kéo thẻ "Lắp" sang ngày khác chỉ báo lỗi chữ, không mở đề nghị dời | Điều phối phải mở thẻ, tìm nút | thiếu chức năng (nhỏ) |
| 6 | Sale từ chối dời thì không có bước "ưu tiên" | Xung đột quay lại điều phối, không ai chốt thứ tự | thiếu chức năng |

## 5. Đề xuất
- [đề xuất] Hộp xem trước ngày lắp của Sale hiện "Lắp A ngày này đã có N đơn" (chỉ số đơn, không tên khách bên khác).
- [đề xuất] Điều phối đặt được **giờ / buổi lắp** (sáng / chiều); trùng lịch xét buổi.
- [đề xuất] Đổi đội: gỡ người tham gia cũ, thêm người mới, báo cả hai.
- [đề xuất] Danh sách đội lắp (nhóm người, số đơn / ngày) thay cho "đội = phụ trách".
- [đề xuất] Kéo thẻ "Lắp" sang ngày khác trên bảng → mở thẳng hộp đề nghị dời ngày lắp.

## 6. Cách xác nhận
PGlite (khoá `C8_*`) + node chạy `bangDieuPhoi` / `keoTha` thật + đọc mã: `lib/dieuPhoiLap.js` dòng 8–17 (`trungLich` không xét giờ), 38;
`416_doi_ngay_lap_ly_do.sql` 68–100 (`xem_truoc_ngay_lap`).

## 7. Phần vai Sale (giao diện)
- Sale (tài khoản "Thử Sale", deal #294): hộp xem trước khi đổi ngày lắp **không có gì về đội lắp / lịch đội / số đơn của đội**; có thẻ Lắp đặt thì chỉ thêm dòng
  "Lấy hàng: … (không tự đổi)". Xác nhận lỗ 4.1.
- Sale **muốn** thấy ngay trong hộp xem trước "Đội X đã có N đơn ngày này" (chỉ đọc, không chặn), vì Sale là người hẹn khách; điều phối vẫn quyết đội nào.
  Đội kín thì hiện vàng "nên hỏi điều phối trước". → Đội lắp đồng ý; thống nhất đề xuất đầu tiên ở mục 5.
