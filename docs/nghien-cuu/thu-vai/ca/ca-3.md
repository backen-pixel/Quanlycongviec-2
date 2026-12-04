# Ca 3 — Sale nghỉ việc đột ngột, hai deal đang chạy không ai giữ

Chủ ca: Sale ("Thử Sale"). Tham gia: xưởng ("Thử Sản Xuất"), kế toán ("Thử Kế Toán").
Ngày 03/12/2026, dev. Dữ liệu `[THỬ-CA3]`, khách giả SĐT 0900000303 / 0900000304.

**Kết cục: BỎ DỞ — không ai nhận lại được** bằng quyền của họ. Đề nghị đổi hạn và tin nhắc của xưởng đổ về người đã nghỉ.
Kế toán không thấy deal. Chỉ quản trị giao lại được, mà không ai biết phải gọi quản trị.

Giới hạn: "nghỉ việc" không giả lập được trên dev (cần quản trị kết thúc thành viên, phiên này không làm). Sale coi như **ngừng thao tác** sau khi bàn giao. Phần "tin gửi người đã nghỉ thì bị bỏ" lấy theo phiên xưởng đọc mã `gui_thong_bao`.

## 1. Diễn biến

| Giờ (≈) | Ai | Làm gì | Ghi chú |
|---|---|---|---|
| 10:45 | Sale | Tạo deal #287 "[THỬ-CA3] Tủ bếp cô Ca Ba A" (50 tr, HD-00010, đợt cọc 25 tr) và #288 "[THỬ-CA3] Cửa nhôm chú Ca Ba B" (40 tr, HD-00011, cọc 20 tr); kéo thẳng "Đã ký hợp đồng" | API của nút giao diện |
| 10:48 | Sale | Bàn giao: #287 → Sản xuất #7 (lắp 17/12), #288 → Sản xuất #8 (lắp 18/12), **chưa có cọc** | Phụ trách cả hai thẻ Sản xuất = Thử Sale (lỗi C1) |
| 10:48 | Sale | Trước khi "nghỉ", thử "Đổi phụ trách": danh sách 26 người trong công ty, **không có vai / chức danh** → không biết ai là Sale để giao | Không giao (không chọn người thật) |
| — | Sale | **Ngừng thao tác** (coi như nghỉ) | — |
| 10:55 | Xưởng | Tiếp nhận #7, #8. Xin dời ngày lắp #7: 17/12 → 19/12, Nội bộ, "Thiếu ván" → gửi được. Bấm "Nhắc" (lệnh của trang dự án) cho #7 → tin về phụ trách thẻ Sản xuất = Thử Sale | Trên thẻ Sản xuất không có nút Nhắc |
| 10:56 | Xưởng | Tìm người thay: không mở được deal, không thấy ai có quyền "Bàn giao" của deal, không có leo thang cho đề nghị đổi hạn. Chỉ "Đổi phụ trách" thẻ Sản xuất về mình được, không đổi được người duyệt bên deal | Phiên xưởng |
| 11:00 | Sale (kiểm) | Đề nghị #287 17/12 → 19/12 nằm ở "Đề nghị chờ duyệt" của Sale (trang Hạn / chuông chung). **Để chờ, không duyệt** | `/han/de-nghi` |
| 11:00 | Kế toán | Khách #287 gọi hỏi tiến độ / đã nhận cọc chưa: kế toán **không thấy deal, không thấy hoá đơn** (vai Nhân viên), không biết ai giữ, không giao lại được | Phiên kế toán |

## 2. Kết cục thật

Bỏ dở. Hai deal và hai thẻ Sản xuất không ai giữ:
- Đề nghị dời ngày lắp của xưởng **treo** ở người đã nghỉ, không leo thang, không hết hạn.
- Tin nhắc của xưởng về người đã nghỉ. Theo phiên xưởng, gửi thông báo bỏ qua người đã nghỉ, nên **không ai nhận**.
- Khách gọi: kế toán không tra được. Xưởng không mở được deal. Không ai trả lời khách tiến độ hay tiền.
- Cọc chưa thu (theo kịch bản): không ai biết khách đã cọc hay chưa.
- Người có thể giao lại: quản trị hệ sinh thái (hoặc trưởng nhóm có phạm vi quyền phủ deal). Nhưng không màn nào nói "deal này đang không có người giữ".

## 3. Chỗ hệ thống giúp được

- Đề nghị đổi hạn được lưu, không mất; ai có quyền "Bàn giao" trên deal sẽ thấy trong "Đề nghị chờ duyệt".
- Xưởng tự nhận lại thẻ Sản xuất về mình được.
- Lịch sử thẻ còn nguyên.

## 4. Chỗ không giải quyết được

| Vướng | Loại | Vì sao |
|---|---|---|
| Không ai biết deal "mồ côi" | thiếu thông báo / thông tin | Không có cảnh báo "phụ trách đã nghỉ"; trang Dự án / Hạn của người khác không thấy deal của Sale |
| Đồng nghiệp Sale không thấy deal | thiếu quyền | Vai nhân viên chỉ thấy deal mình phụ trách (PGlite 60–63 ở `sale.md`) |
| Kế toán không thấy deal / hoá đơn | thiếu quyền | Vai Nhân viên; thêm làm thành viên deal cũng không thấy tiền |
| Đề nghị đổi hạn không leo thang | thiếu chức năng | 415 chỉ báo phụ trách deal; không có hạn chờ, không chuyển quản lý |
| Tin nhắc về người đã nghỉ thì mất | thiếu thông báo | Gửi thông báo bỏ người đã nghỉ, không chuyển ai |
| Không có "người thay / người theo dõi" | thiếu nơi ghi | Deal chỉ có một phụ trách; danh sách "Đổi phụ trách" không có vai / chức danh |
| Khách gọi không ai trả lời | thiếu thông tin | Không có màn tra theo SĐT khách cho người ngoài Sale |
| Giao lại hàng loạt khi nghỉ | thiếu chức năng | Không có "chuyển toàn bộ deal của A sang B" (theo đọc mã; chưa thấy màn nào) |

## 5. Đề xuất

- [đề xuất] Khi kết thúc thành viên (nghỉ việc), bắt chọn người nhận lại các deal / thẻ đang mở; chưa chọn thì giao trưởng nhóm. **TRÌNH ANH HÙNG** (người + quyền).
- [đề xuất] Trường "Người dự phòng" trên deal; tin và đề nghị gửi cả người dự phòng khi phụ trách vắng / nghỉ.
- [đề xuất] Đề nghị đổi hạn chờ quá N giờ thì báo trưởng nhóm (dùng ngưỡng leo thang của 410).
- [đề xuất] Gửi thông báo cho người đã nghỉ → chuyển cho quản lý trực tiếp, không bỏ.
- [đề xuất] Danh sách "Đổi phụ trách" hiện vai / chức danh / phòng.
- [đề xuất] Màn "deal không người giữ" cho quản trị / trưởng nhóm.

## 6. Cách xác nhận

Sale: gọi API của nút giao diện bằng token "Thử Sale". Xưởng: phiên xưởng thao tác và đọc mã gửi thông báo. Kế toán: phiên kế toán (dev và PGlite).
Phần "nghỉ việc" chưa giả lập được trên dev; nên thử lại bằng PGlite (kết thúc `thanh_vien`, rồi gửi đề nghị / nhắc).
Mã: deal #287 `bea9ba4e-50eb-4699-bdaf-7e8bf354ccfd` → Sản xuất #7 `aad57b75-256c-41dd-b437-71f1d7203958`; deal #288 `588bc7c2-8158-4e46-8d91-e9b592c7296e` → Sản xuất #8 `b5420a8c-410a-430e-bfd7-1083ce7eb17c`.
