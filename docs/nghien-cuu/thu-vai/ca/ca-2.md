# Ca 2 — Khách huỷ sau khi đã cọc, xưởng đã làm một nửa

Chủ ca: Sale (tài khoản "Thử Sale", vai kinh doanh, Công ty Nhôm Kính Phúc Đạt). Tham gia: xưởng ("Thử Sản Xuất"), kế toán ("Thử Kế Toán").
Ngày 03/12/2026, dev. Dữ liệu `[THỬ-CA2]`, khách giả SĐT 0900000302.

**Kết cục: THẤT BẠI, và hệ thống không khép được ca.** Deal bị xoá (không có đường "huỷ"). Thẻ Sản xuất vẫn chạy, vật tư vẫn chờ mua.
Hoàn cọc không ghi được. Sau khi xoá, Sale mất quyền xem tiền cọc. Hoá đơn gốc vẫn báo còn nợ.

## 1. Diễn biến

| Giờ (≈) | Ai | Làm gì | Màn / cách |
|---|---|---|---|
| 10:45 | Sale | Tạo lead "[THỬ-CA2] Tủ áo anh Ca Hai", 80 tr; gắn khách giả; khu vực; chuyển Deal → #286 | API của nút giao diện (`/ban-ghi`, `/khach-hang`, `/ban-ghi/:id/chuyen-buoc`) |
| 10:45 | Sale | Dòng hàng 80 tr → báo giá → đơn hàng → hoá đơn HD-00009; đợt "Cọc 50%" 40 tr, "Thanh toán khi lắp xong" 40 tr | `/chung-tu/ban-ghi/:id/dong`, `/bao-gia`, `/chung-tu/:id/chuyen`, `/dot` |
| 10:47 | Sale | Kéo deal thẳng từ "Deal mới" sang "Đã ký hợp đồng" | Không bị chặn, dù 0/12 việc xong (xem mục 4) |
| 10:48 | Sale | Bàn giao Sản xuất cho xưởng Phúc Đạt, Cửa, lắp 21/12 → **Sản xuất #9** | **Chưa có đồng cọc nào**, hệ thống không hỏi |
| 10:50 | Kế toán | Không ghi được cọc: vai Nhân viên không thấy deal / hoá đơn của Sale (Kanban CRM 0 deal) | Phiên kế toán báo lại |
| 10:55 | Xưởng | Tiếp nhận #9; chuyển "Tiếp nhận lệnh" → "Gia công" (nhảy 2 cột, không hỏi); yêu cầu vật tư "[THỬ-CA2] Nhôm hệ 2 thanh" × 20 cây → "Chờ mua" | Phiên xưởng |
| 10:56 | Xưởng | Không có ô "% đã làm" → bình luận @Tất cả "Xưởng đã làm khoảng 50%…" | Tin về Sale (Sale là người phụ trách #9, lỗi C1) |
| 10:58 | Sale | Ghi thu cọc 40 tr tiền mặt vào đợt Cọc, ghi chú "Sale ghi thay kế toán" | `/chung-tu/:hd/thu` |
| 10:59 | Sale | Khách huỷ → ghi **phát sinh giảm 40 tr** "Khách huỷ — bỏ phần còn lại" → HD-00020 (−40 tr, "đã thu") | Tổng dự án: doanh thu 40 tr, đã thu 40 tr, còn phải thu 0 |
| 10:59 | Sale | Thử hoàn cọc 25 tr (giữ 15 tr bù vật tư) bằng phát sinh giảm | **Bị chặn**: "Giảm vượt số còn phải thu (còn 0 đ). Khách đã trả thì phần giảm là hoàn tiền — trình duyệt, chưa ghi ở đây" |
| 11:00 | Sale | Tìm "Thua / huỷ": deal đã thắng nằm ở pipeline Khách hàng (Sản xuất → Vận chuyển/lắp đặt → Hoá đơn → Hoàn thành), **không có cột huỷ**; menu Thao tác không có "huỷ". Đành **Xoá thẻ** với lý do | `/ban-ghi/:id/xoa` |
| 11:00 | — | Sau khi xoá: `/du-an/#286` trả 403; `/chung-tu/ban-ghi/#286` trả 403 "Cần quyền Xem giá trị tiền"; thẻ Sản xuất #9 **không đóng, không khoá**; vật tư vẫn "cho_mua"; tin "Deal gốc #286 đã bị xoá — tạm dừng lệnh sản xuất #9" về **Sale** (người phụ trách #9), nằm ở nhóm "Khác" của chuông | API đọc |

## 2. Kết cục thật

Thất bại, chưa khép:
- Khách huỷ. Cọc 40 tr đã ghi; số định giữ 15 tr, hoàn 25 tr **không có chỗ ghi**.
- Deal không "huỷ" được, chỉ "xoá". Sale tự xoá mà không tự khôi phục được (Thùng rác chỉ quản trị).
- Sản xuất #9 làm dở khoảng 50%, vẫn mở, vẫn lịch lắp 21/12. Vật tư 20 cây nhôm vẫn chờ mua, thu mua không được báo.
- Tiền: HD-00009 vẫn ghi "thu một phần, nợ 40 tr"; HD-00020 ghi "nợ −40 tr"; tổng dự án ghi còn phải thu 0. **Ba con số không khớp.**
  Sau khi xoá deal, Sale (người duy nhất đang thấy) mất quyền xem; kế toán vốn không thấy. Chỉ quản trị còn thấy 40 tr cọc.

## 3. Chỗ hệ thống giúp được

- Bàn giao, tiếp nhận, yêu cầu vật tư chạy được.
- Phát sinh giảm phần chưa thu trừ đúng tổng dự án.
- Giảm vượt bị chặn, có câu giải thích (tuy chưa có đường đi tiếp).
- Xoá thẻ bắt lý do. Xưởng thấy dải đỏ "Deal gốc đã bị xoá · tạm dừng, hỏi Sale" khi mở thẻ (theo phiên xưởng).

## 4. Chỗ không giải quyết được

| Vướng | Loại | Vì sao |
|---|---|---|
| Không có "huỷ hợp đồng" cho deal đã thắng | thiếu chức năng | Pipeline Khách hàng toàn cột "thắng"; cột "Thua" chỉ có ở pipeline Deal |
| Xoá là đường duy nhất, mà xoá thì mất hết | thiếu chức năng / quyền | Sale mất trang dự án, mất chứng từ (403); khôi phục chỉ quản trị |
| Thẻ Sản xuất không dừng theo deal | thiếu chức năng | Xoá deal không đóng / khoá thẻ Sản xuất; vẫn bấm "Yêu cầu vật tư", "Xin dời ngày lắp" được (phiên xưởng) |
| Vật tư đã yêu cầu không dừng, thu mua không biết | thiếu thông báo | Yêu cầu vẫn "cho_mua" |
| Hoàn cọc | thiếu chức năng | Không có khoản thu âm, không có "hoàn tiền"; giảm sau khi thu bị chặn |
| Giữ bao nhiêu, bù cái gì | thiếu nơi ghi | Không có chỗ ghi "chi phí đã làm 50%", "vật tư đã mua" để tính số giữ lại |
| Hoá đơn gốc không trừ phần giảm | số lệch | HD-00009 vẫn nợ 40 tr dù tổng đã 0 |
| Kế toán không ghi được cọc | thiếu quyền | Tài khoản kế toán vai Nhân viên không thấy deal của Sale; Sale phải ghi thay |
| Bàn giao khi chưa có cọc | thiếu kiểm | Không có cổng "đủ cọc mới bàn giao" |
| "% đã làm" của xưởng | thiếu nơi ghi | Xưởng chỉ ghi được bằng bình luận |
| Tin "tạm dừng lệnh" về Sale, không về quản đốc | sai người nhận | Người phụ trách thẻ Sản xuất = người bấm bàn giao (lỗi C1) |

**Kế toán xác nhận (phiên kế toán, đọc mã):**
- `xoa_the` (244) chỉ kiểm quyền Chốt và lý do, **không kiểm hoá đơn hay khoản thu**. Trong khi `chuyen_cong_ty_the` cùng file lại chặn thẻ có chứng từ.
  Kế toán ghi lỗ này là S8, mức **CHẶN**, trong `ke-toan.md`.
- HD-00009 vẫn "nợ 40 tr" và HD-00020 "nợ −40 tr": khớp lỗ G2 của kế toán (hoá đơn gốc không trừ phần giảm).
- Hoàn 25 tr bị chặn: khớp, hệ thống chưa có đường hoàn tiền.

## 5. Đề xuất

- [đề xuất] Thêm "Huỷ hợp đồng" cho deal đã thắng: bắt lý do, khoá thẻ Sản xuất / Lắp đặt con ở trạng thái "tạm dừng – chờ quyết toán", báo quản đốc + thu mua + kế toán. **TRÌNH ANH HÙNG** (tiền + dữ liệu giữa công ty).
- [đề xuất] Quyết toán huỷ: một hộp ghi "đã làm %", "vật tư đã mua", "giữ lại", "hoàn lại", người duyệt; sinh khoản hoàn tiền có người duyệt. **TRÌNH ANH HÙNG** (tiền).
- [đề xuất] Xoá deal có thẻ con / có khoản thu: chặn, chỉ cho "huỷ".
- [đề xuất] Cổng "đủ cọc mới bàn giao", có ngoại lệ có người duyệt. **TRÌNH ANH HÙNG**.
- [đề xuất] Kế toán có vai thấy tiền toàn công ty để ghi thu. **TRÌNH ANH HÙNG** (quyền).
- [đề xuất] Hoá đơn giảm trỏ tới hoá đơn gốc, trạng thái "Điều chỉnh" (khớp đề nghị của kế toán).

## 6. Cách xác nhận

Gọi đúng API mà nút giao diện gọi, bằng token "Thử Sale" (khung trình duyệt của phiên Sale vẽ chậm). Phần xưởng: phiên xưởng thao tác và nhắn lại. Phần kế toán: phiên kế toán báo không có quyền (đã thấy trên dev và PGlite).
Mã: deal `0ca76900-3195-473c-96a8-7735d27286a6` (#286, đã xoá), Sản xuất #9 `63ed6489-b5a8-4a86-b07d-4dc8e3922ba9`, HD-00009, HD-00020.
