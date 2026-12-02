# 26 — Kế hoạch giao diện "Hành trình khách qua các dự án" (Stitch) cho phần Dự án

Lập 02/12/2026. **Trạng thái: [đề xuất]**, chưa ai duyệt giao diện. Người duyệt giao diện QLCV-2 vẫn [CHỜ ANH CHỐT] (CLAUDE.md 2.9).

**Gốc ý:** tư tưởng pkmax-bit nêu ngày 02/12 — "PM (Sale) quản lý tất cả tiến trình của khách hàng, nơi điều khiển chính". Đây là lời pkmax-bit, không phải lời duyệt của anh. docs/13 TT3 và TT4 vẫn viết PM và Sale là hai vai riêng.

**Nguyên tắc vẽ:**
- Theo [docs/13-prompt-stitch-chung.md](13-prompt-stitch-chung.md): dán prompt nền A trước, rồi mới dán mô tả màn B.
- Theo [docs/05-quy-tac-giao-dien.md](05-quy-tac-giao-dien.md).
- Bản Stitch là bản vẽ tham khảo; khi viết code thì dùng component có sẵn.

---

## 1. Mục tiêu

Một khách có thể có nhiều dự án qua nhiều năm: tủ bếp 2027 → bảo trì 2029 → tủ áo 2030. Sale (PM) cần mở một chỗ là thấy:
1. **Khách này đã và đang làm gì với mình**: mọi dự án, mỗi dự án đang ở chặng nào.
2. **Dự án này đang kẹt ở đâu, ai giữ, hạn bao giờ.**
3. **Bấm ngay nút điều khiển**, không phải đi tìm thẻ xưởng hay thẻ lắp.

## 2. Số liệu: có / chưa có (Stitch chỉ được vẽ cột "Có")

| Cần hiện | Có chưa | Nguồn |
|---|---|---|
| Thông tin khách: tên, SĐT (theo quyền), địa chỉ, nguồn | Có | `doi_tac`, trang Khách hàng |
| Mọi thẻ CRM của khách, hội thoại, chứng từ, công nợ | Có | `/modules/crm/customers/:id` |
| Chặng dự án (7 chặng: Chờ bàn giao → Chờ xưởng nhận → Đang sản xuất → Chờ giao → Giao, lắp → Chờ thu tiền → Xong), dự báo trễ | Có | `ds_du_an.chang7` (287) |
| Ngày lắp, ngày lấy hàng, ngày xưởng xong dự kiến, xưởng, đội lắp | Có | thẻ SX / LĐ, hành trình |
| Việc chặn, việc quá hạn, "Cần xử lý hôm nay" | Có | 287 `du_an_can_xu_ly` |
| Tiền dự án: doanh thu, đã thu, còn phải thu, đợt, chi phí | Có (theo quyền xem tiền) | `tien_du_an` (286, 298, 299) |
| Phát sinh, vật tư – mua hàng (gồm gửi mua sớm) | Có | 265, 264, 299 |
| Nút điều khiển của Sale: Kế hoạch SX & VC/LĐ, Gia hạn, Đơn phát sinh, Gửi mua sớm, Đổi xưởng / loại, Đổi đơn vị lắp, Đổi ngày giờ lấy hàng | Có | 295, 296, 299, 402 |
| **Nối dự án sau với dự án gốc** (bảo hành / làm thêm trỏ về dự án đầu) | **Chưa** | TT3, docs/22 P3 chưa làm |
| **Hạn gốc** (đo giữ lời) | **Chưa** | TT4, cột `han_goc` còn đề xuất |
| **Ngày lắp thực tế, nghiệm thu có biên bản** | **Chưa** | docs/modules/lap-dat-van-chuyen.md L1, L5 |
| **Bảo hành** | **Chưa** | B6 "Sắp có" |

Các dòng **Chưa**: màn tạm xếp các dự án của khách theo thời gian. Không vẽ đường nối "từ dự án gốc", không vẽ "hạn gốc / trễ so với hứa", không vẽ ô bảo hành. Khi phần dữ liệu đó được làm thì vẽ bổ sung.

## 3. Các màn sẽ vẽ (4 màn + 1 bản điện thoại)

| # | Màn | Đường dẫn dự kiến | Thay / thêm |
|---|---|---|---|
| M1 | **Hành trình khách**: mọi dự án của một khách | `/du-an/khach/:id` (mở từ trang Khách hàng và từ dự án) | Thêm mới |
| M2 | **Chi tiết dự án, tab Tổng quan**: hành trình từng chặng + bảng điều khiển của Sale | `/du-an/:deal` | Làm lại tab Tổng quan |
| M3 | **Dự án của tôi**: Sale mở đầu ngày | `/du-an?cua_toi=1` | Biến thể của Tổng quan dự án (nút "Của tôi" đã có, 402) |
| M4 | **Hộp điều khiển nhanh** trên M2: Kế hoạch / Gia hạn / Đổi đơn vị lắp… gom một chỗ | trong M2 | Gom các hộp đang rải ở Thao tác |
| M2-ĐT | M2 ở 375px (Sale ở công trình) | — | Bản điện thoại |

## 4. Prompt Stitch

**Dán trước mọi màn:** prompt nền A trong [docs/13-prompt-stitch-chung.md](13-prompt-stitch-chung.md), mục A.

### M1 — Hành trình khách
```
Màn hình "Hành trình khách" trong app trên.
Đầu trang: đường dẫn Dự án › Khách hàng › Chị Lan, tiêu đề H1 "Chị Lan", dưới tiêu đề một dòng chữ phụ:
"Khách từ 03/2027 · Nguồn Facebook · Phụ trách: Minh Anh". Bên phải 2 nút viền: "Mở hồ sơ khách", "Tạo deal mới".
Hàng 4 ô số: "Dự án" 3 · "Đang chạy" 1 · "Doanh thu" 186.500.000 ₫ · "Còn phải thu" 12.000.000 ₫ (2 ô tiền có biểu tượng khoá nhỏ — chỉ người được xem tiền thấy).
Thân trang chia 2 cột.
CỘT TRÁI (rộng): dòng thời gian dọc theo năm (nhãn năm 2030, 2029, 2027 bên trái), mỗi dự án là một thẻ:
 - dòng 1: "#DEAL-412 Tủ áo phòng ngủ" + huy hiệu chặng ("Đang sản xuất" xanh dương) + huy hiệu dự báo ("Nguy cơ trễ" hổ phách);
 - dòng 2: dải 7 chặng nhỏ nằm ngang (Chờ bàn giao, Chờ xưởng nhận, Đang sản xuất, Chờ giao, Giao lắp, Chờ thu tiền, Xong):
   chặng đã qua tô navy, chặng hiện tại tô xanh dương, chặng sau xám nhạt; dưới mỗi chặng đã qua có ngày dd/mm;
 - dòng 3: "Xưởng A · Đội lắp B · Lắp 15/04/2030 · Sale: Minh Anh";
 - góc phải thẻ: nút chữ "Mở dự án ›".
 Dự án đã xong: thẻ thu gọn một dòng, dải 7 chặng toàn navy, nhãn "Xong 20/06/2027".
CỘT PHẢI 360px: thẻ "Liên hệ" (SĐT, địa chỉ, nút "Gọi"), thẻ "Lịch hẹn sắp tới" (2 dòng: ngày giờ + loại + dự án),
thẻ "Tin nhắn gần nhất" (1 tin Facebook / Zalo, giờ, nút "Mở hội thoại").
Trạng thái rỗng: "Khách chưa có dự án nào — dự án bắt đầu khi deal được bàn giao xưởng" + nút "Mở deal".
KHÔNG có: đường nối giữa các dự án, chữ "dự án gốc", "bảo hành", "hạn gốc", biểu đồ, điểm hài lòng, avatar đồng nghiệp,
"Hoạt động gần đây", nút Xuất Excel, AI gợi ý, bản đồ.
```

### M2 — Chi tiết dự án, tab Tổng quan (hành trình + bảng điều khiển của Sale)
```
Màn hình "Chi tiết dự án" trong app trên, đang ở tab "Tổng quan".
Đầu trang: đường dẫn Dự án › #DEAL-412, tiêu đề H1 "Tủ áo phòng ngủ — Chị Lan", chữ phụ "Sale phụ trách: Minh Anh · Công ty bán A".
Bên phải: 1 nút chính navy "Kế hoạch SX & VC/LĐ" và 1 nút viền "Mở deal".
Dưới tiêu đề: hàng tab Tổng quan (đang chọn) · Công việc · Tiến độ · Phát sinh · Vật tư – Mua hàng · Tài liệu · Thành viên · Nhật ký · Tiền.
KHỐI 1 "Hành trình" (rộng hết trang): 7 chặng nằm ngang nối bằng đường mảnh: Chờ bàn giao · Chờ xưởng nhận · Đang sản xuất ·
 Chờ giao · Giao, lắp · Chờ thu tiền · Xong. Mỗi chặng là ô nhỏ có: tên chặng, ngày (dd/mm) hoặc "dự kiến dd/mm" chữ xám,
 người giữ (tên ngắn). Chặng hiện tại "Đang sản xuất" viền xanh dương, có nhãn "Hạn xưởng 12/04 · còn 3 ngày".
 Ba thẻ con dưới dải (CRM · Sản xuất · Giao, lắp), mỗi thẻ: mã thẻ, công ty, cột hiện tại, phụ trách, nút chữ "Mở thẻ".
KHỐI 2 bên trái "Cần làm" (danh sách 3–5 dòng có icon trạng thái): "Việc 'Duyệt bản vẽ' đang chặn chuyển cột · Xưởng A · quá 2 ngày",
 "Đợt thu 'Trước giao' đến hạn 10/04 chưa thu", "Phát sinh 'Thêm 2 cánh' chưa xử lý". Mỗi dòng có nút chữ "Mở".
KHỐI 3 bên phải 360px "Điều khiển" (của Sale): danh sách nút viền đầy chiều ngang, mỗi nút 1 dòng mô tả nhỏ:
 "Gia hạn" (bên gây trễ + lý do), "Đổi ngày lắp", "Đổi ngày / giờ lấy hàng", "Đổi đơn vị lắp" (mờ đi, chú thích "Đơn vị lắp đã tiếp nhận"),
 "Đơn phát sinh", "Gửi mua sớm" (chú thích "4 món chưa gửi").
KHỐI 4 dưới "Mốc ngày": bảng nhỏ 2 cột (Mốc | Ngày): Chốt deal, Bàn giao xưởng, Xưởng tiếp nhận, Xưởng xong dự kiến, Lấy hàng, Lắp.
Trạng thái đang tải: khung xám nhấp nháy cho dải 7 chặng và 3 thẻ con.
KHÔNG có: "hạn gốc", "trễ so với hứa", bảo hành, chữ ký khách, ảnh nghiệm thu, biểu đồ tiến độ phần trăm, Gantt,
khối tiền ở tab này (tiền nằm ở tab Tiền), avatar, bình luận, AI.
```

### M3 — Dự án của tôi
```
Màn hình "Dự án của tôi" trong app trên (người xem là Sale).
Đầu trang: đường dẫn Dự án › Của tôi, tiêu đề H1 "Dự án của tôi", chữ phụ "12 dự án đang chạy · 2 trễ hạn".
Ô tìm "Tìm deal, khách, #số" + nút "Bộ lọc (1)" có chip "Phụ trách: tôi". Nút bật "Của tôi" đang bật (navy).
Hàng 4 ô số: "Chờ bàn giao" 2 · "Đang sản xuất" 5 · "Giao, lắp tuần này" 3 · "Chờ thu tiền" 2.
Nội dung: bảng cột: Dự án (mã + tên + khách) | Chặng (huy hiệu) | Dự báo (huy hiệu) | Việc tiếp theo của tôi (một câu, vd "Chọn đơn vị lắp")
 | Ngày lắp | nút chữ "Mở". Dòng trễ hạn có vạch đỏ bên trái.
Trên điện thoại: bảng thành danh sách thẻ.
Trạng thái rỗng: "Bạn chưa phụ trách dự án nào — dự án hiện khi deal của bạn được bàn giao xưởng".
KHÔNG có: biểu đồ, xếp hạng nhân viên, KPI, doanh số, tiền, bản đồ, lịch tháng, avatar.
```

### M4 — Hộp điều khiển nhanh (mở từ nút trong khối Điều khiển của M2)
```
Hộp thoại "Đổi đơn vị lắp" (bo 20px, rộng 520px) trên nền M2 mờ.
Mô tả: "Đơn vị lắp chưa tiếp nhận — đổi được. Thẻ giữ mã và ngày lấy hàng; hai bên được báo."
Trường: "Đơn vị lắp mới *" (ô chọn), "Lý do *" (ô nhập, ví dụ "Lắp A kín lịch"). Chân: nút viền "Thôi", nút chính "Đổi đơn vị lắp".
Biến thể 2 cùng khuôn: hộp "Gia hạn" — "Hạn 12/04 → 15/04", nhóm nút chọn Bên gây trễ (Khách / Nội bộ / Bên thứ ba), ô "Lý do *".
KHÔNG có: tải tệp, chọn nhiều người, ghi chú dài, AI gợi ý.
```

### M2-ĐT — M2 trên điện thoại 375px
```
Màn "Chi tiết dự án" của M2 trên điện thoại 375px. Đầu trang thu gọn: nút quay lại, mã + tên dự án 1 dòng, huy hiệu chặng.
Dải 7 chặng thành danh sách dọc gọn (chấm + tên + ngày). Khối "Điều khiển" thành thanh nút trượt ngang dưới đầu trang.
"Cần làm" ngay dưới. Thanh điều hướng đáy 4 mục + nút tròn "Thêm" ở giữa.
KHÔNG có: bảng nhiều cột, tab ngang dài (tab gom vào nút "Phần khác").
```

## 5. Các bước

| Bước | Việc | Ai | Ra gì |
|---|---|---|---|
| 1 | Tạo dự án Stitch **"QLCV2 · Dự án"**, chép design system của "QLCV2 · CRM" (cùng màu, chữ, bo góc) | Claude | Dự án Stitch trống, đúng theme |
| 2 | Sinh M1, M2, M3 (desktop), M4, M2-ĐT bằng prompt mục 4 — mỗi màn 1 lần, sai thì sửa prompt sinh lại (không dùng edit) | Claude | 5 màn |
| 3 | Tải ảnh + HTML về `design/stitch-du-an/` (như `design/stitch-erp/`) | Claude | Tệp trong repo |
| 4 | Soát với docs/05 (màu, cỡ chữ, 4 trạng thái, bộ lọc là hộp thoại) và mục 2 (không vẽ phần chưa có) | Claude + pkmax-bit | Danh sách chỗ phải sinh lại |
| 5 | Trình người duyệt giao diện (đang chờ anh chốt là ai) | pkmax-bit | Lời duyệt hoặc góp ý |
| 6 | Viết code theo màn đã duyệt: M3 (nhỏ nhất, chỉ cần thêm cột "Việc tiếp theo") → M2 → M1 → M4 | Claude | PR theo CLAUDE.md 2.4 |

**Số liệu còn thiếu cho code (không chặn bước 1–5):**
- M1 cần một hàm đọc "mọi dự án của một khách". Có thể ghép từ `ds_du_an` lọc theo `doi_tac_id`.
- M3 cần cột "Việc tiếp theo của tôi". Có thể suy từ `du_an_can_xu_ly` (dòng có người giữ là mình).
- Mỗi việc cần migration thì dùng số 403 trở đi (dải 400+ [đề xuất], docs/15).

## 5a. Đã sinh trên Stitch (02/12)

Dự án Stitch **"QLCV2 · Dự án"**, mã `7685479773920170069`, xem ở https://stitch.withgoogle.com/projects/7685479773920170069.
Design system `assets/7108408844541908259` dùng cùng màu và phông với "QLCV2 · CRM".

| Màn | Mã màn Stitch | Ghi chú soát |
|---|---|---|
| M1 Hành trình khách — Chị Lan | `b0e342af0a3c403b9a285094f2bb4e25` | Đúng mô tả. Thanh bên / thanh đầu do Stitch tự vẽ: khi viết code dùng khung thật |
| M2 Chi tiết dự án — DEAL-412 | `1405b5ef3ea44357b3f94aef15db1660` | Đúng mô tả |
| M2-ĐT (375px) | `63a5069e93e14d2ca0a7084b368b55d1` | Đúng mô tả |
| M3 Dự án của tôi | `2e9c8fb87ce041bab9e09b01ee2b8c71` | Tiêu đề trang 24px (quy tắc: 30px); thanh bên có mục bịa ("Kho vận & Lắp đặt", "Thu chi & Kế toán") |
| M4 Đổi đơn vị lắp + Gia hạn | `0dae80b47424454fab6d1610787d7cf8` | Đúng mô tả |

Bản gốc ở Stitch. Chưa chép ảnh / HTML vào `design/stitch-du-an/`: lấy khi bắt đầu viết code màn đó.

## 6. Cần quyết

| # | Câu hỏi | Đề xuất |
|---|---|---|
| Q-26.1 | Ai duyệt giao diện QLCV-2? | [CHỜ ANH CHỐT] (CLAUDE.md 2.9) |
| Q-26.2 | M1 đặt ở phần Dự án (`/du-an/khach/:id`) hay thay trang Khách hàng của CRM? | Đặt ở Dự án, trang Khách hàng CRM có nút "Hành trình" mở sang |
| Q-26.3 | Ghi tư tưởng "PM = Sale" vào docs/13? | Trình anh: docs/13 đang tách hai vai |
