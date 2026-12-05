# Vòng 6 — Vai Sale: dùng thử từng trang và 6 tình huống S1–S6

Ngày 05/12/2026. Mã ở `viec/pkmax-bit`, commit `82ea782` (dev đã áp tới 530 theo phiên điều phối).
Phiên THỬ: không sửa code, không migration, không commit. Không tạo dữ liệu trên dev (xem mục 5).

## 1. Cách làm

- **Bấm thật: KHÔNG làm được.** Mở `http://localhost:5174/du-an` trong khung trình duyệt của phiên Sale thì bị chuyển về `/login`.
  Bộ nhớ trình duyệt không còn token: phiên đăng nhập "Thử Sale" đã hết hạn. Theo luật, tôi không tự nhập mật khẩu và đã báo phiên điều phối.
- **PGlite (Postgres tạm, không chạm dev):**
  - Áp **228 migration (001…530, bỏ 111), 0 lỗi**.
  - (a) Chạy lại 14 test của các bản sửa dính tới 6 tình huống (415, 440, 475, 480, 483, 485, 488, 505, 510 ×2, 515, 516, 517, 520): **14 đạt / 0 lỗi**.
  - (b) Viết thêm một kịch bản riêng **đóng vai Sale** (vai nhân viên, phụ trách deal; xưởng ở công ty khác, theo mẫu test 402) cho S1, S3, S4, S6. Kịch bản để ở thư mục tạm ngoài repo, không thêm file nào vào `database/tests/`. Số trong cột bằng chứng ("PG 63") là số bước của kịch bản đó.
- **Đọc mã giao diện:** `ChiTietBanGhi.jsx`, `KhoiChungTu.jsx`, `KhoiHanhTrinh.jsx`, `TamDungLenh.jsx`, `KhoiSanXuat.jsx`, `ChuongDuAn.jsx`, `DeNghiHan.jsx`, `DealKhongNguoiGiu.jsx`, `phanHe.js`.
- **Hệ quả:** mục 2 (Phần A) là **đọc mã + kinh nghiệm bấm / API các vòng 1–4**, chưa nhìn lại giao diện sau 480–530. Chữ, bố cục, độ chậm chưa kiểm. Phần B là **PGlite + đọc mã**: quyền và chặn ở máy chủ là thật, phần "nút nằm đâu" là đọc mã.

## 2. Phần A — từng trang của Sale

| Trang | Việc đã thử | Kết quả | Vướng gì | Mức |
|---|---|---|---|---|
| Lead / Deal — Kanban CRM `/modules/crm` | (Đọc mã + vòng 2–4) tạo lead, kéo sang Deal, kéo nhảy cột | được nhưng vướng | Kéo nhảy cột nay bị chặn đúng (485/516/517) và mở hộp việc chặn. Deal đã thắng biến khỏi Kanban, chỉ còn link "Xem N bản ghi đã kết thúc" | gây phiền |
| Chi tiết thẻ (deal) | (Đọc mã) thanh tiến trình, nút thao tác, Thua / huỷ, Trả về Deal | được nhưng vướng | Thẻ ở pipeline Khách **không có nút "Thua / huỷ"** (danh sách cột chỉ lấy nhóm đang đứng — `ChiTietBanGhi.jsx:397–399`). Phải bấm "Trả về Lead / Deal" trước rồi mới có nút Thua. Câu lỗi xoá deal (480) bảo "chuyển sang cột Thua / huỷ" nhưng không nói đường này | gây phiền |
| Báo giá · Đơn · Hoá đơn (khối Chứng từ trên thẻ + `/modules/crm/quotes…`) | (PG 10–14 + đọc mã) lập báo giá, chấp nhận, lập đơn, hoá đơn | được | 489/515: hết hạn thì bắt lý do ≥ 10 ký tự, có cảnh báo "đã có bản chấp nhận khác". **Chưa có người duyệt giữ giá** (489 ghi rõ TRÌNH). Bản hiệu lực / phụ lục (S-01, S-03 vòng 5) chưa có | gây phiền |
| Dự án — Tổng quan `/du-an` | (Đọc mã) chuông, Cần xử lý, danh sách | được | Chuông ở trang này nay có mục **duyệt đề nghị đổi hạn** (`ChuongDuAn.jsx:72`, 440 + sửa) | nhỏ |
| Dự án — Chi tiết `/du-an/:deal` | (Đọc mã) chuông riêng dự án | được nhưng vướng | Chuông **của một dự án** vẫn **không có nút duyệt** (`!deal &&` — chỉ chuông tổng mới có). Tin "Duyệt ở chuông thông báo" mở ở trang dự án thì vẫn phải sang chuông khác | gây phiền |
| Dự án — tab Điều khiển | (Đọc mã) đề nghị đang chờ, lịch sử đổi hạn | được nhưng vướng | Danh sách đề nghị vẫn chỉ xem, không duyệt (như vòng 2, lỗ #3) | gây phiền |
| Hạn `/du-an/han` | (Đọc mã) mốc sắp tới, đề nghị, lịch sử | được | 482 thêm đợt thanh toán quá hạn và mọi deal có hoá đơn (theo ghi chú phiên tiền). Thẻ ở công ty khác vẫn theo quyền xem | nhỏ |
| Chuông thông báo dự án | (Đọc mã + PG 44) | được nhưng vướng | Tin gấp đã gắn cho tin tiền + tin 467 (480–484). Tin "đề nghị" vào nhóm đúng dự án | nhỏ |
| Deal không người giữ `/modules/crm/khong-nguoi-giu` | (Đọc mã) | không áp dụng | **Chỉ quản trị hệ sinh thái** thấy mục menu và gọi được hàm (487). Sale không cần trang này, nhưng cũng không có cách nào tự báo "deal này đang không ai giữ" | nhỏ |

## 3. Phần B — 6 tình huống

### S1 — Lead → deal → báo giá → khách chấp nhận khi báo giá **đã hết hạn** (489, 515)

- **Diễn biến (PG 10–14):**
  - Lập báo giá hạn hôm qua: **chặn** "Hiệu lực báo giá 04/12/2026 đã qua — chọn từ hôm nay".
  - Lập báo giá hạn +3 ngày, giả lập quá hạn, rồi bấm "Chấp nhận": **chặn** "…hết hạn từ 03/12/2026 — bấm "Lập đơn" và ghi lý do, hoặc lập phiên bản mới".
  - Lập đơn không lý do, hoặc lý do 5 ký tự: **chặn** "ghi lý do … (ít nhất 10 ký tự)".
  - Lý do đủ dài: **lập đơn được**.
- **Kết cục:** tự giải quyết trong hệ thống. Đường lách "Chấp nhận" (vòng 4, ca 30) đã bị bịt.
- **Chức năng đã dùng:** 489 (lý do khi chuyển báo giá hết hạn, không lập báo giá hạn đã qua), 515 (chặn "Chấp nhận" báo giá hết hạn).
- **Còn thiếu:** **người duyệt giữ giá** — Sale vẫn tự quyết chỉ bằng một câu lý do (CLAUDE.md 2.8: giá ngoài luật cho khách → TRÌNH ANH HÙNG); không ghi phần chênh so với giá mới; bản hiệu lực / phụ lục (S-01).

### S2 — Kéo thẻ nhảy cóc hai cột khi còn việc bắt buộc; rồi lùi cột (485, 486, 516, 517)

- **Diễn biến (test 485, 516, 517 đạt + đọc mã):**
  - Kéo nhảy cột khi các cột bị bỏ qua còn việc chặn: **chặn** "… cần làm xong việc …". Giao diện mở hộp việc chặn, liệt kê cả việc của cột bị bỏ qua (485).
  - Lead kéo thẳng vào giữa Deal (bộ việc chưa gắn): **chặn**, câu báo bảo đi qua cột đó trước (516).
  - Thẻ Sản xuất / Lắp đặt kéo thẳng tới "Hoàn thành": **chặn** (517).
  - Lùi cột ở Lead / Deal đang chạy: **tự do** (thao tác thường ngày).
  - Lùi hay mở lại deal **đã kết thúc**, hoặc lùi trong pipeline Khách: **bắt lý do ≥ 3 ký tự**, báo phụ trách, người tham gia và Sale (486).
- **Kết cục:** tự giải quyết trong hệ thống. Lỗ "làm đúng bị chặn, nhảy cóc thì qua" (vòng 4, ca 1) đã đóng.
- **Còn thiếu:**
  - Lùi cột ở Lead / Deal không để dấu lý do. Ổn cho việc thường ngày, nhưng không biết vì sao một deal bị kéo lùi.
  - Việc "Báo giá" đòi tệp Excel dù báo giá lập ngay trên thẻ: 488 có sửa ("báo giá xong việc"), nhưng chưa bấm lại để kiểm.

### S3 — Phát sinh có phí **chờ khách đồng ý** → khách đồng ý → tuần sau bớt (483, 493, 510)

- **Diễn biến (PG 30–36, test 483 / 510 đạt):**
  - Ghi phát sinh có phí 8 tr "chờ khách": được, **chưa lập hoá đơn**, chưa vào công nợ (483).
  - Đảo khi còn chờ: **chặn** "Phát sinh đang chờ khách đồng ý (chưa lập hoá đơn) — khách không đồng ý thì xoá phát sinh, không đảo" (510).
  - Khách đồng ý: lập hoá đơn (483).
  - Tuần sau khách bớt: chọn **"đảo phát sinh nào"**, được (493). Xưởng được báo, tin không có số tiền. Hạn +N ngày rút được (493).
  - Huỷ hoá đơn tăng đã bị đảo: bị chặn theo test 511. Kịch bản của tôi không đọc thẳng được bảng chứng từ (đúng quyền), nên phần này lấy theo test.
- **Kết cục:** tự giải quyết trong hệ thống (khác hẳn vòng 4, ca 13).
- **Còn thiếu:**
  - Phần "xưởng đã làm" khi bớt vẫn **không có chỗ ghi để đòi** (X-06, chưa làm).
  - Phát sinh đồng ý chưa chọn được "cộng vào đợt nào" (S-09 vòng 5).
  - Chưa có ô "bên chịu" (S-08).

### S4 — Khách hoãn 2 tuần: tạm dừng lệnh, đổi ngày lắp, rồi chạy lại (505, 475, 520)

- **Diễn biến (PG 40–44, test 505 / 475 / 520 đạt):**
  - Sale bấm **Tạm dừng lệnh** lý do "Khách hoãn": được (505). Nút nằm ở khối Sản xuất của deal (`KhoiSanXuat.jsx` → `TamDungLenh.jsx`).
  - Đổi ngày lắp +14 ngày khi đang dừng: được, có lý do, bên "khách" (475). Đơn làm lại có ngày lắp riêng không bị kéo theo (520).
  - Mở lại không lý do: **chặn** "Ghi lý do mở lại (ít nhất 3 ký tự)". Có lý do thì được.
  - **Xưởng ở công ty khác (PG 44):** quản đốc chỉ nhận "Lệnh sản xuất mới" và "Ngày lắp … đổi". **Không có tin tạm dừng nào.** Thẻ không bị khoá (505 chỉ khoá thẻ cùng công ty; ghi rõ TRÌNH phiếu 1.5).
- **Kết cục:** xưởng cùng công ty thì **tự giải quyết được**. Xưởng khác công ty thì **phải nhắn ngoài hệ thống**: xưởng vẫn làm, vẫn mua vật tư.
- **Còn thiếu:** tạm dừng cho thẻ công ty khác (khoá + báo). "Chờ cọc chỉ kế toán gỡ" chưa có (vai Kế toán chưa có).

### S5 — Xưởng báo trễ qua ngày lắp: nhận tin ở chuông, xử lý đề nghị đổi hạn, báo khách (467, 415, 440)

- **Diễn biến (test 415 / 440 đạt + đọc mã):**
  - Xưởng gia hạn qua ngày lắp: Sale nhận tin (467), nay là **tin gấp** (480–484).
  - Đề nghị dời ngày lắp: Sale duyệt được ở **chuông tổng** và ở chuông trang `/du-an`.
  - Ở chuông **của một dự án** (`/du-an/:deal`) thì **không có nút duyệt** (`ChuongDuAn.jsx:26, 72`).
  - Báo khách: **không có gì** (không mẫu tin, không ghi "đã báo khách").
- **Kết cục:** duyệt đề nghị tự giải quyết được, nhưng phải đi vòng sang chuông khác. **Báo khách phải làm ngoài hệ thống.**
- **Còn thiếu:**
  - Nút duyệt ở chuông và tab Điều khiển của dự án.
  - Gia hạn qua ngày lắp chưa thành đề nghị bắt buộc (X-09, đã chốt ở vòng 5, chưa làm).
  - Mẫu tin / ghi lần báo khách (S-20).

### S6 — Khách đòi xoá deal đã cọc; Sale thử xoá, thử huỷ hoá đơn (480, 511)

- **Diễn biến (PG 60–67):**
  - Deal có hoá đơn 40 tr, cọc 12 tr, đã chốt thắng (nằm ở pipeline Khách "Khách mới").
  - **Xoá deal: chặn** "Không xoá được deal còn 1 hoá đơn chưa huỷ, 1 khoản thu. Muốn dừng deal: chuyển sang cột Thua / huỷ …" (480).
  - **Huỷ hoá đơn có cọc: chặn** "Hoá đơn đã có khoản thu — xoá khoản thu trước khi huỷ".
  - **Chuyển sang Thua / huỷ từ pipeline Khách:** máy chủ **cho** (PG 65–66). Giao diện không có nút Thua ở pipeline Khách, phải "Trả về Deal" trước (mục 2).
  - Sau khi Thua, xoá vẫn chặn: đúng, vì chứng từ phải giữ.
- **Kết cục:** dừng được deal (Thua), thẻ con cùng công ty tự khoá. Nhưng **khách đã cọc 12 tr thì bế tắc**: không có hoàn tiền, không có quyết toán (giữ bao nhiêu, hoàn bao nhiêu). Muốn huỷ hoá đơn phải **xoá khoản thu**, trái thoả thuận K-04 vòng 5 (không xoá, chỉ đảo).
- **Còn thiếu:**
  - Huỷ hợp đồng + quyết toán + hoàn tiền (S-06, K-06, K-13; TRÌNH).
  - Nút "Thua / huỷ" cho deal ở pipeline Khách, hoặc câu lỗi 480 chỉ đúng đường.

## 4. Chấm cuối — Sale tự giải quyết được chưa

| Việc | Đủ / thiếu | Thiếu gì | Mức |
|---|---|---|---|
| Báo giá hết hạn → lập đơn | đủ (có siết) | Người duyệt giữ giá; ghi phần chênh | gây phiền (TRÌNH) |
| Đi cột / nhảy cột / lùi cột | đủ | Lùi cột Lead / Deal không lý do (chấp nhận được) | nhỏ |
| Phát sinh chờ khách → đồng ý → bớt | đủ | "Phần xưởng đã làm" khi bớt; chọn đợt; bên chịu | gây phiền |
| Tạm dừng / đổi ngày / chạy lại — xưởng cùng công ty | đủ | — | — |
| Tạm dừng — xưởng **khác công ty** | **thiếu** | Không khoá, **không báo** xưởng khác công ty | **chặn việc** |
| Duyệt đề nghị đổi hạn | đủ nhưng đi vòng | Nút duyệt ở chuông / tab Điều khiển của dự án | gây phiền |
| Báo khách khi dời lịch | thiếu | Mẫu tin, ghi "đã báo khách" | gây phiền |
| Dừng deal đã thắng | đủ nhưng đi vòng | Nút Thua ở pipeline Khách; câu lỗi 480 chỉ đúng đường | gây phiền |
| **Khách huỷ sau khi cọc: hoàn cọc / huỷ hoá đơn có thu** | **thiếu** | Hoàn tiền, quyết toán; huỷ hoá đơn bắt xoá khoản thu | **chặn việc** |
| Ghi thu tiền | đủ cho Sale, thiếu cho công ty | Vai Kế toán chưa có, Sale vẫn ghi thay | gây phiền (TRÌNH) |
| Deal không người giữ | không áp dụng cho Sale | Chỉ quản trị thấy (đúng thiết kế) | nhỏ |

**Số chỗ "chặn việc": 2.**
1. Tạm dừng lệnh không khoá và không báo xưởng ở **công ty khác** (S4).
2. Khách huỷ sau khi cọc: **không hoàn được cọc**, không huỷ được hoá đơn có thu mà không xoá khoản thu (S6).

Cả hai đã có trong danh mục vòng 5 và đều phải TRÌNH ANH HÙNG (dữ liệu giữa công ty; tiền).

## 5. Dữ liệu `[THỬ-V6-SALE]` đã tạo trên dev

**Không có.** Phiên đăng nhập hết hạn nên không gọi được API dev. Dữ liệu `[THỬ-V6-SALE] S1…S6` chỉ nằm trong PGlite (bộ nhớ, đã tắt), không có gì phải dọn.
