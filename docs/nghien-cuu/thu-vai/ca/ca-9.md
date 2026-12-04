# Ca 9 — Khách nói đã chuyển khoản cọc, kế toán không thấy, Sale đã cho xưởng làm

Chủ ca: **kế toán**. Vai tham gia: Sale, xưởng. Ngày 03/12/2026. Không sửa code, không commit.

**Cách xác nhận:**
- **PGlite**: kịch bản tạm, đã xoá khỏi repo; 183 migration, 0 lỗi.
- **Đọc mã.**
- **Bấm thật trên dev**: chờ Sale dựng deal `[THỬ-CA9]`, xem mục 7.

Dữ liệu PGlite:
- deal 100 tr của Sale (vai Nhân viên); hoá đơn 100 tr;
- đợt Cọc 30 tr hạn hôm qua, **chưa có khoản thu**;
- Sale đã bàn giao Sản xuất (Xưởng, công ty khác) và lập kế hoạch lắp (Lắp A);
- kế toán thử ở hai dạng: **vai Nhân viên** (giống tài khoản "Thử Kế Toán" trên dev) và **vai riêng** có xem tiền + chốt toàn công ty.

## 1. Diễn biến

| # | Ai | Làm gì, ở đâu | Hệ thống phản ứng |
|---|---|---|---|
| 1 | Sale | Khách gọi "đã chuyển cọc". Sale bàn giao Sản xuất ngay (hộp Kế hoạch SX & VC/LĐ) | **Không hỏi gì về cọc.** `tao_the_san_xuat` không kiểm khoản thu. Xưởng nhận lệnh |
| 2 | Xưởng | Mở thẻ Sản xuất | **Không thấy gì về tiền.** Dòng "Cổng giao hàng: chưa đạt…" chỉ hiện trên thẻ **Lắp đặt** (`KhoiSanXuat.jsx` dòng 327). Gọi thẳng hàm thì quản đốc lấy được "đợt Cọc chưa thu đủ", nhưng giao diện không hiện |
| 3 | Kế toán (vai Nhân viên) | Tìm hoá đơn còn nợ của công ty | **0 hoá đơn**: vai Nhân viên chỉ thấy deal mình phụ trách. Kế toán trên dev **không thấy deal của Sale** |
| 4 | Kế toán (vai riêng) | Màn Công nợ → lọc còn nợ | Thấy HD-00001 còn 100 tr. **Tổng quan dự án → khối Tiền**: "1 đợt quá hạn, thiếu 30 tr", dòng "Cần xử lý" loại `dot_qua_han`. Hệ thống giúp được ở đây, vì deal đã có thẻ Sản xuất |
| 5 | Kế toán | Đối chiếu sao kê ngân hàng | **Không có trong hệ thống.** Không có quỹ, không có tài khoản ngân hàng, không nhập được sao kê. Kế toán phải mở ngân hàng bên ngoài |
| 6 | Kế toán | Muốn ghi "khách báo đã CK, chờ đối soát" | **Không có chỗ.** Bảng khoản thu không có cột trạng thái hay xác nhận. Hai lựa chọn đều sai: ghi khoản thu thì tính ngay là đã thu và **mở cổng**; không ghi thì không có dấu nào |
| 7 | Kế toán | Bình luận trên deal: "chưa thấy cọc 30 tr, đề nghị dừng xưởng" | Được. Sale thấy khi mở deal |
| 8 | Kế toán | Bình luận trên thẻ Sản xuất để báo xưởng | **Bị chặn**: "Không có quyền với bản ghi này" (khác công ty) |
| 9 | Xưởng | Muốn tạm dừng chờ tiền | **Không có nút hay hàm "tạm dừng lệnh".** Chỉ có tin "tạm dừng lệnh, hỏi Sale" **khi deal bị huỷ** |
| 10A | Kế toán | **Kết cục A:** khách gửi ảnh UNC; kế toán ghi thu 30 tr, **ngày khách chuyển (lùi 3 ngày)**, ghi chú mã giao dịch | Ghi được. Cổng đạt. **Không ai được báo**: Sale 0 tin, xưởng 0 tin |
| 10B | Sale | **Kết cục B:** khách thật ra chưa chuyển; Sale huỷ deal "Khách không chuyển cọc" | Xưởng và điều phối nhận "tạm dừng lệnh, hỏi Sale". **Thẻ Sản xuất vẫn mở** (không tự kết thúc). Hoá đơn 100 tr **vẫn nằm trong Công nợ**. Kế toán **không được báo**; phải tự huỷ hoá đơn (huỷ được vì chưa có thu) |

## 2. Kết cục thật

**Cự lộn tiền → giải quyết được, nhưng chỉ bằng cách đi ra ngoài hệ thống**: gọi điện, nhắn tin, mở ngân hàng.
- **Kết cục A** (tiền có thật, về muộn): giải quyết trong hệ thống bằng một khoản thu ghi lùi ngày. Không ai được báo đã xong, xưởng vẫn không biết.
- **Kết cục B** (tiền không có): deal huỷ. Phần xưởng đã làm **không có chỗ ghi**. Hoá đơn treo cho tới khi kế toán tự nhớ huỷ.

Trong suốt thời gian tranh cãi, hệ thống **không giữ được trạng thái "đang tranh cãi"**. Xưởng làm tiếp như bình thường.

## 3. Chỗ hệ thống giúp được

- Tổng quan dự án, khối Tiền: đợt Cọc quá hạn hiện ở "Cần xử lý", **nhưng chỉ khi deal đã bàn giao xưởng**, và chỉ cho người có quyền xem tiền.
- Cổng giao hàng: hàng sẽ không **giao** khi chưa thu cọc (trừ khi bị ghi đè). Nhưng cổng nằm ở bước giao, không phải lúc bắt đầu làm.
- Ghi khoản thu lùi ngày được, nên khớp với ngày tiền thật về.
- Bình luận trên deal là kênh duy nhất để kế toán nói với Sale.

## 4. Chỗ không giải quyết được

| # | Thiếu gì | Vì sao là vấn đề | Bằng chứng |
|---|---|---|---|
| 9-1 | **Thiếu chức năng: kiểm cọc lúc bàn giao Sản xuất** | Xưởng bắt đầu tốn tiền (vật tư, công) trước khi bên bán có tiền. Cổng chỉ chặn ở bước giao hàng, quá muộn | `260` `tao_the_san_xuat` không đọc `ban_ghi_dot_tt` / `khoan_thu` |
| 9-2 | **Thiếu nơi ghi: "khách báo đã chuyển, chờ đối soát"** | Kế toán phải chọn giữa ghi (mở cổng bằng tiền chưa có) và không ghi (mất dấu lời khách). Đây là gốc của cự lộn | Bảng `khoan_thu` không có cột trạng thái / xác nhận |
| 9-3 | **Thiếu thông tin: sao kê ngân hàng** | Kế toán không tra được trong hệ thống. Mọi xác nhận đều từ bên ngoài | Chưa có quỹ, sao kê (đặc tả KT7, KT9) |
| 9-4 | **Thiếu quyền: kế toán vai Nhân viên không thấy deal của Sale** | Trên dev, kế toán thật không làm được việc của mình | PGlite 9.2: 0 hoá đơn; dev: Kanban 0 deal |
| 9-5 | **Thiếu kênh báo xưởng** | Kế toán không bình luận được trên thẻ Sản xuất (khác công ty). Xưởng không thấy dòng cổng trên thẻ Sản xuất | 9.7 CHAN; `KhoiSanXuat.jsx` dòng 327 |
| 9-6 | **Thiếu chức năng: tạm dừng lệnh vì chưa có tiền** | Muốn dừng xưởng chỉ có cách huỷ deal, quá mạnh tay khi tiền chỉ đang về muộn | Không có hàm `tam_dung*` |
| 9-7 | **Thiếu thông báo** | Ghi thu: Sale và xưởng không biết. Huỷ deal: kế toán không biết để huỷ hoá đơn | 9.11, 9.14 |
| 9-8 | **Thiếu nơi ghi: phần xưởng đã làm trước khi huỷ** | Kết cục B: xưởng đã mua vật tư, cắt ván, không có chỗ ghi "chi phí dở dang" để đòi bên bán | Thẻ Sản xuất chỉ có tin "tạm dừng", không đóng, không có dòng chi phí |

## 5. Đề xuất

- [đề xuất] Khoản thu có hai trạng thái: **"khách báo"** (Sale ghi, kèm ảnh UNC, **không** tính vào cổng) và **"đã xác nhận"** (kế toán bấm sau khi thấy sao kê). Gộp với KT9 của đặc tả và lời Sale ở `ke-toan.md` mục 7.3: Sale ghi, kế toán xác nhận trong 24 giờ. **TRÌNH ANH HÙNG** (luật tiền).
- [đề xuất] Bàn giao Sản xuất: nếu đợt Cọc tới hạn chưa có khoản thu "đã xác nhận", hiện cảnh báo đỏ và bắt Sale ghi lý do (cùng cách ghi đè cổng). Lần đó báo kế toán. **TRÌNH ANH HÙNG** (mở thêm một cổng tiền).
- [đề xuất] Nút **"Tạm dừng chờ tiền"** trên deal: báo xưởng / đội lắp (không kèm số tiền), thẻ Sản xuất hiện dải vàng. Bỏ tạm dừng cũng báo. Không đổi quyền xem.
- [đề xuất] Trên thẻ Sản xuất, hiện **một dòng không có số tiền**: "Cọc: đã xác nhận / chưa". Đây là nới quyền xem giữa công ty, dù chỉ là trạng thái: **TRÌNH ANH HÙNG**.
- [đề xuất] Huỷ deal mà còn hoá đơn chưa huỷ: báo kế toán; thẻ Sản xuất chuyển cột "Huỷ lệnh" với dòng "chi phí dở dang" để xưởng ghi phần đã làm (theo lời xưởng ở `ke-toan.md` mục 7.3).
- [đề xuất] Vai mẫu Kế toán (xem tiền + chốt toàn công ty, không sửa thẻ). **TRÌNH ANH HÙNG** (Q-KT2).

## 6. Hỏi các vai

- Sale: đã nhờ dựng deal `[THỬ-CA9]` trên dev. Chờ trả lời.
- **Xưởng trả lời** (bấm thật trên dev, ở các lệnh CA2, CA3, CA7; lệnh `[THỬ-CA9]` chưa tới xưởng):
  - Trên thẻ Sản xuất, quản đốc **không thấy gì về tiền**: không quyền xem tiền, không dòng cọc, không cổng.
    Thứ **duy nhất** nói về cọc là mô tả deal chép sang thẻ lúc bàn giao, ví dụ "Khách đã cọc 30 triệu tiền mặt". Đó là chữ Sale gõ, chụp một lần, không cập nhật, nên xưởng sẽ **tin là đã cọc**. Ca 9 nguy hiểm đúng chỗ này. Đây cũng là lỗ C3 ở `tranh-luan.md`: mô tả deal chép sang xưởng.
  - (1) Ngoài đời xưởng **làm ngay** khi Sale bàn giao, vì coi bàn giao là đã đủ điều kiện.
    Không có chỗ hỏi cọc. Chỉ có bình luận trên thẻ Sản xuất, và bình luận **không báo ai** (Sale cũng không nhận tin).
    Xưởng muốn thẻ hiện một dòng không có số tiền: "Cọc: đã xác nhận / chưa xác nhận (kế toán)", và nhãn "Chưa xác nhận cọc" khi bàn giao lúc cọc chưa xác nhận.
  - (2) Báo **thẳng** xưởng (quản đốc + phụ trách thẻ), đồng thời báo Sale: qua Sale thì chậm, hay bị bỏ.
    Muốn nút "Tạm dừng lệnh" cho kế toán hoặc Sale; xưởng thấy dải "tạm dừng — chờ cọc" giống dải deal huỷ hiện nay.
  - (3) Không có chỗ đúng để ghi phần đã làm. Xưởng chỉ có:
    - việc đã tích xong (không vào nhật ký thẻ);
    - yêu cầu vật tư (có ghi);
    - phát sinh "Sự cố xưởng" không phí (không ghi được tiền, và gia hạn theo phát sinh còn tự ghi bên trễ = Khách).

    Muốn: lệnh bị dừng hoặc huỷ thì xưởng điền "phần đã làm" (công đoạn đã qua + vật tư đã mua + chi phí xưởng ước tính), gửi bên bán; kế toán thấy thành dòng "chi phí dở dang" để đòi.
- **Kế toán kết luận:** xưởng xác nhận các lỗ 9-1, 9-5, 9-6, 9-8, và thêm một lỗ **9-9**:

| # | Thiếu gì | Vì sao là vấn đề | Bằng chứng |
|---|---|---|---|
| 9-9 | **Thông tin sai lan sang xưởng:** mô tả deal ("khách đã cọc…") chép một lần sang thẻ Sản xuất | Xưởng tin chữ Sale gõ hơn trạng thái tiền thật. Không cập nhật khi tiền không về | Xưởng bấm thật trên dev; `293` `tao_the_san_xuat` chép `b.mo_ta` |

## 7. Bấm thật trên dev

**Sale đã dựng** bằng tài khoản "Thử Sale", gọi đúng API của nút giao diện. Công ty Nhôm Kính Phúc Đạt.
- **Deal #292** "[THỬ-CA9] Khách báo đã CK", 80 tr.
- Hoá đơn **HD-00015**.
- Đợt: Cọc 24 tr hạn 02/12; Còn lại 56 tr không hạn.
- **Không có khoản thu.**
- Đã chốt (cột "Đã ký hợp đồng") và bàn giao Sản xuất cho Phúc Đạt → **thẻ Sản xuất #13**, ngày lắp 16/12.

Sale xác nhận trên dev:
- **Hệ thống không hỏi gì về cọc** khi chốt hay khi bàn giao, dù đợt Cọc quá hạn và chưa thu đồng nào (khớp 9-1).
- Sale ghi bình luận thường trên deal "Khách báo đã CK cọc 24tr ngày 02/12/2026, chờ kế toán", không @nhắc ai. Kế toán **không có cách nào nhận tin này** trừ khi tự mở deal; mà vai Nhân viên thì không mở được deal của Sale (9-4).

**Kế toán bấm thật** (03/12/2026). `localhost:5175`, tài khoản **"Thử Kế Toán", vai Nhân viên**, công ty Nhôm Kính Phúc Đạt. Người dùng chọn giữ vai này, không cấp vai kế toán.

| Kế toán làm gì | Thấy |
|---|---|
| Mở thẳng deal #292 | **403** "Không có quyền xem bản ghi này" |
| Mở chứng từ của deal / hoá đơn HD-00015 / tab Tiền | **403** "Cần quyền 'Xem giá trị tiền' của thẻ này" |
| Mở trang dự án #292 | **403** "Không có quyền xem dự án này" |
| Màn **Công nợ** | Chỉ 1 hoá đơn: HD-00003 của deal thử cũ #278 (do chính tài khoản này phụ trách). **Không có HD-00015** |
| **Tổng quan dự án** | 0 dự án. "Kế toán — chờ thu tiền: 0". "Cần xử lý hôm nay": trống |
| **Chuông thông báo** | "Chưa có thông báo". Bình luận "chờ kế toán" của Sale không tới kế toán |

**Kết luận bấm thật:** với tài khoản kế toán hiện có trên dev, ca 9 **không bắt đầu được ở phía kế toán**.
- Kế toán không biết có deal #292.
- Không thấy hoá đơn, không thấy đợt cọc quá hạn.
- Không nhận lời Sale nhờ đối soát.

Lỗ 9-4 thành **lỗ chặn cả ca**. Cự lộn "khách nói đã chuyển, kế toán không thấy" trên dev chỉ đúng theo nghĩa **kế toán không thấy gì cả**, chưa tới bước đối soát sao kê. Phiên đăng nhập "Thử Kế Toán" ở `localhost:4002` đã mất (khung trình duyệt đóng, mở lại thì về trang đăng nhập). Phiên thử không tự nhập mật khẩu.
Chờ deal `[THỬ-CA9]` của Sale và người dùng đăng nhập lại. Sẽ ghi:
- tài khoản "Thử Kế Toán" có thấy deal và hoá đơn của Sale không;
- màn Công nợ, Tổng quan dự án;
- bình luận trên deal.
