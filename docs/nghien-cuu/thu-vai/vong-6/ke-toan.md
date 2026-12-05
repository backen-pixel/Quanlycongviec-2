# Vòng 6 — Kế toán dùng thử từng trang và xử lý K1–K6

Ngày 05/12/2026. Vai: kế toán. Không sửa code, không migration, không commit.

## 1. Cách làm

- **Không bấm thật được.** `http://localhost:5174` mở ra trang đăng nhập. Phiên "Thử Kế Toán" lần trước nằm ở cổng 5175, cổng này nay đã tắt. Kế toán không tự nhập mật khẩu và đã báo phiên điều phối.
- Toàn bộ làm bằng **PGlite + đọc mã**:
  - nhánh `viec/pkmax-bit` `82ea782`, áp 001…530, bỏ 111;
  - **0 migration lỗi**, 50 bước;
  - kịch bản tạm đã xoá khỏi repo.
- Hai tài khoản kế toán giả:
  - **KT riêng**: vai có `crm.xem`, `crm.xem_nhay_cam`, `crm.chot` phạm vi cả công ty. Đây cũng là "người chốt tiền" của 481 / 482 / 500.
  - **KT nhân viên**: vai `nhan_vien`, **giống tài khoản "Thử Kế Toán" trên dev**.
- Dữ liệu PGlite:
  - deal 100 tr của Sale; Cọc 30 tr hạn hôm qua; Đợt 2 40 tr (cho quá hạn 10 ngày ở K2); Còn lại 30 tr;
  - Sale bàn giao xưởng khi chưa có cọc. Bản 490 bắt ghi lý do ("Khách hẹn chuyển cọc mai") và báo người xem tiền;
  - thẻ Lắp đặt ở công ty Lắp A.
- "Người chốt tiền" của công ty bán (`nguoi_quan_ly_module(cong_ty, 'crm')`) trong PGlite = **quản trị + KT riêng**. KT nhân viên **không** nằm trong đó.

## 2. Phần A — từng trang

Dòng nào không ghi khác thì chấm cho **KT riêng**. Cột cuối ghi tài khoản dev (vai Nhân viên) thấy gì.

| Trang | Việc đã thử | Kết quả | Vướng gì | Mức | Tài khoản dev (vai Nhân viên) |
|---|---|---|---|---|---|
| **Hoá đơn** `/modules/crm/invoices` | Liệt kê hoá đơn công ty; lọc theo tháng (`tu` / `den`) | Được | Không có cột người mua riêng, không tách hoá đơn (ca 18, chưa làm) | nhỏ | **0 hoá đơn** (chỉ thấy deal mình phụ trách) → **chặn việc** |
| **Công nợ** `/modules/crm/debts` | Lọc còn nợ, cộng tổng | Được nhưng vướng | **Cột hạn trống** (hoá đơn chuyển từ đơn không có hạn) → không biết quá hạn bao lâu, không có tuổi nợ. Deal có phát sinh đảo hiện 3 dòng (+12, −12, 60) | gây phiền | 0 dòng → chặn việc |
| **Khoản thu + đợt trên deal** (trang hoá đơn, khối Chứng từ) | Ghi thu, thu vượt, sửa nhầm | Được nhưng vướng | **Không có sửa / đảo khoản thu**, chỉ xoá rồi ghi lại. Xoá **không hỏi lý do, không báo ai**; nhật ký nay giữ đủ dòng đã xoá (461). Không có trạng thái "khách báo / đã xác nhận" | gây phiền | 403 "Cần quyền Xem giá trị tiền" → chặn việc |
| **Tiền dự án** (tab Vật tư – Tiền) | Xem doanh thu / thu / còn / chi phí / lãi gộp | Được nhưng vướng | **Lãi gộp trống**: đặt xưởng luôn trống; mua hàng, phí VC-LĐ, phát sinh ở công ty khác hiện "bị ẩn" | **chặn việc** (không ra lãi gộp) | 403 |
| **Tổng quan dự án** (khối Tiền, Cần xử lý) | Tìm đợt quá hạn, tổng phải thu | Được | 482: deal có hoá đơn mà chưa bàn giao cũng vào. "Cần xử lý" có dòng `dot_qua_han` | — | Không có số (0 dự án) |
| **Mua hàng** `/mua-hang` | Xem đơn mua của dự án, đối chiếu chi | **Không được** | "Cần quyền xem thu mua hoặc kho". Vai có quyền chốt CRM cũng không có quyền thu mua | **chặn việc** | Không được |
| **Kho** `/kho` | Xem tồn, giá trị kho | **Không được** | "Cần quyền xem kho" | **chặn việc** | Không được |
| **Hạn** `/du-an/han` | Xem mốc đợt thanh toán | Được | 482 thêm mốc "đợt thanh toán" (tên đợt + ngày, không số tiền) cho deal mình có quyền xem tiền | — | Không có mốc của deal Sale |
| **Chuông thông báo** | Nhận tin tiền | Được | Tin tiền (481, 482, 500) tới "người chốt tiền" = mọi người có quyền chốt CRM cả công ty, **gồm cả quản trị**. Không có vai Kế toán riêng | nhỏ | **Không nhận tin tiền nào** → chặn việc |

## 3. Phần B — sáu tình huống

### K1 — Ghi thu cọc; thu vượt; sửa số tiền

- **Diễn biến:**
  - Ghi thu 30 tr vào đợt Cọc: được.
  - Thu 80 tr khi hoá đơn còn 70 tr: **chặn** "Thu vượt số còn nợ của hoá đơn (còn 70.000.000 đ)". Từ 461 còn chặn cả thu vượt số còn phải thu của deal.
  - Ghi nhầm 3 tr: **không có hàm sửa hay đảo khoản thu**. Chỉ có xoá: không hỏi lý do, không tin. Nhật ký giữ đủ dòng đã xoá (số, ngày, hình thức, đợt, ghi chú, người, lúc).
  - Hạ tổng hoá đơn đã có thu (100 → 90): không lý do thì **chặn** (481). Có lý do ≥ 10 ký tự thì được, và Sale + người chốt tiền nhận tin "Sửa giảm hoá đơn … Lý do: …".
- **Kết cục:** tự giải quyết được trong hệ thống. Sửa nhầm thì xoá rồi ghi lại.
- **Dùng:** 086, 461, 481.
- **Còn thiếu:**
  - đảo khoản thu có lý do (K-04);
  - xoá khoản thu không bắt lý do, không báo người chốt tiền;
  - không có "khách báo / đã xác nhận" (K-03).

### K2 — Đợt 2 quá hạn 10 ngày

- **Diễn biến:** chạy thợ `nhac_dot_qua_han` (482).
  - **Sale** nhận "Đợt thanh toán 'Đợt 2' … quá hạn 25/11/2026, chưa thu đủ. Nhắc khách hoặc ghi khoản thu…".
  - **Người chốt tiền** nhận "… quá hạn … hơn 7 ngày, chưa thu đủ".
  - Trong PGlite KT riêng không nhận vì bước thử chạy dưới danh tính KT riêng, mà hàm bỏ qua "chính người làm". Thợ chạy nền thật không có người làm, nên **KT riêng sẽ nhận** (đọc mã `bao_nguoi_chot_tien`).
  - Tin không có số tiền.
  - **Tổng quan:** 2 đợt quá hạn, thiếu 40 tr, "Cần xử lý" có 2 dòng `dot_qua_han`.
  - **Hạn:** mốc "Đợt 2 25/11", "Cọc 04/12".
  - **Công nợ:** HD-00001 còn 60 tr, **hạn trống**.
- **Kết cục:** người có quyền chốt cả công ty thấy và được nhắc. **Tài khoản kế toán trên dev (vai Nhân viên) không thấy, không được nhắc.**
- **Dùng:** 482.
- **Còn thiếu:**
  - vai Kế toán (K-01);
  - hạn / tuổi nợ ở Công nợ;
  - ngưỡng 7 ngày đang ghi cứng trong hàm (482 tự ghi `shortcut`).

### K3 — Ghi đè cổng giao hàng

- **Diễn biến:** đợt 2 chưa thu, điều phối ghi đè "Khách hứa chuyển khoản tối nay".
  - **KT riêng, Sale, quản trị đều nhận tin** (500): tên cổng, thẻ, tên đợt + hạn, lý do; không số tiền.
  - Dòng ghi đè **có trên dòng thời gian deal**: KT riêng mở deal là thấy.
- **Kết cục:** tự giải quyết được. Kế toán biết ngay và thấy ở deal.
- **Dùng:** 460, 500.
- **Còn thiếu:**
  - kế toán duyệt **trước** khi mở (L-04 / K-11(d): xin mở cổng, chưa làm);
  - tài khoản kế toán vai Nhân viên vẫn không nhận.

### K4 — Phát sinh tăng rồi bị đảo

- **Diễn biến:**
  - Sale ghi phát sinh có phí 12 tr → HD-00002. Sale đảo bằng `ghi_phat_sinh_dao` → hoá đơn giảm HD-00003 −12 tr.
  - Tin: **KT riêng và quản trị** nhận "Điều chỉnh giảm: … có phát sinh giảm 'Bớt hạng mục'. Mở deal xem lý do." (481). **Quản đốc** nhận tin bớt (493).
  - Tiền deal: 90 / thu 30 / còn 60, đúng.
  - **Công nợ hiện 3 dòng cho một deal:** HD-00001 còn 60, HD-00002 còn 12, HD-00003 còn −12. Tổng đúng, nhưng đọc dễ nhầm.
  - Kế toán **huỷ HĐ +12 đã đảo**: chặn "xoá phát sinh giảm trước" (511), đúng.
  - Kế toán xoá phát sinh tăng: **chặn** "Cần quyền sửa thẻ" (kế toán không có quyền sửa thẻ).
- **Kết cục:** số tiền đúng, hệ thống chặn đúng đường trừ hai lần. Muốn gỡ cặp phát sinh thì **phải nhờ Sale** (người có quyền sửa thẻ).
- **Dùng:** 493, 510, 511, 481.
- **Còn thiếu:**
  - Công nợ gộp theo deal (K-07);
  - hoá đơn giảm trỏ hoá đơn gốc. Trạng thái của hoá đơn giảm vẫn là "đã thu".

### K5 — Đơn mua về một phần rồi bị huỷ; nhận hàng; tồn kho

- **Diễn biến** (người mua = quản trị; công ty Xưởng không có vai mua hàng):
  - Đơn 4 tấm đá × 3 tr gửi NCC. Nhận 2/4 tấm vào kho: tồn 2 tấm, giá trị 6 tr, giá bình quân 3 tr.
  - **Chi phí mua hàng của dự án = 12 tr** (tính đủ 4 tấm, gồm 2 tấm chưa về).
  - NCC không giao nốt, huỷ đơn: **chặn** "Đơn đã nhận hàng không huỷ được". **Không có "đóng đơn thiếu" hay giảm số đặt.**
  - Kế toán (cả KT riêng) xem Mua hàng / Kho: **không có quyền**.
  - Kế toán bên bán xem chi phí mua hàng của dự án: `bi_an` (đơn ở công ty xưởng).
- **Kết cục:** **bế tắc.** Đơn treo "về một phần" mãi, yêu cầu vật tư treo "đã đặt". Chi phí dự án tính cả 6 tr hàng không bao giờ về. Kế toán không xem được đơn mua hay kho để đối chiếu.
- **Dùng:** 264, 492, 521.
- **Còn thiếu:**
  - "đóng đơn còn thiếu" (giảm số đặt, có lý do, trả yêu cầu phần thiếu về "tạm dừng" / "chờ mua");
  - chi phí mua hàng tính theo **số đã nhận** hoặc đơn đã đóng;
  - quyền xem thu mua / kho cho vai Kế toán (K-01, K-21).

### K6 — Cuối tháng: tổng phải thu, deal chưa có hoá đơn, lãi gộp

- **Diễn biến:**
  - **Tổng phải thu:** Tổng quan 60 tr = Công nợ 60 tr, hai số khớp.
  - Lọc hoá đơn theo tháng (`tu` / `den`) có, được 3 hoá đơn.
  - **Deal đã chốt chưa có hoá đơn:** thêm một deal thắng, giá trị 45 tr, chưa lập hoá đơn, chưa bàn giao. Tổng quan: `so_chua_hoa_don` = **0**, không thấy deal đó. **Không có hàm hay màn nào liệt kê deal đã chốt chưa lập hoá đơn.**
  - **Lãi gộp:** trống, thiếu cả 4 nguồn (đặt xưởng luôn trống; mua hàng, phí VC-LĐ, phát sinh ở công ty khác bị ẩn).
- **Kết cục:** có tổng phải thu. **Không có** danh sách doanh thu chưa lập hoá đơn, **không có** lãi gộp. Phải làm ngoài hệ thống.
- **Dùng:** 290, 482, 086 / 461.
- **Còn thiếu:**
  - màn "Deal đã chốt chưa có hoá đơn" (giá trị deal, ngày chốt, Sale);
  - nguồn giá đặt xưởng / giá vốn (K-16);
  - kế toán bên bán thấy tổng chi phí ở công ty khác (TRÌNH);
  - báo cáo tháng: doanh thu, đã thu, công nợ đầu / cuối kỳ (K-20).

## 4. Chấm cuối

| Việc | Đủ / thiếu | Thiếu gì | Mức |
|---|---|---|---|
| Thấy hoá đơn, công nợ, tiền của **mọi deal** công ty | **Thiếu** trên dev | Vai Kế toán (K-01). Tài khoản dev vai Nhân viên thấy 0. Muốn kế toán làm được thì phải cho vai có quyền chốt CRM cả công ty, quá rộng (được chốt deal, xoá thẻ) | **chặn việc** |
| Ghi thu, chặn thu vượt | Đủ | — | — |
| Sửa / đảo khoản thu nhầm | Thiếu | Chỉ có xoá + ghi lại; xoá không lý do, không báo | gây phiền |
| Biết đợt quá hạn | Đủ (với người chốt tiền) | Công nợ không có hạn / tuổi nợ; ngưỡng 7 ngày cứng | gây phiền |
| Biết ghi đè cổng | Đủ (với người chốt tiền) | Chưa có duyệt trước (xin mở cổng) | nhỏ |
| Phát sinh tăng / đảo | Đủ về số | Công nợ 3 dòng cho một deal; gỡ cặp phát sinh phải nhờ Sale | gây phiền |
| Xem đơn mua, kho, đối chiếu chi | **Thiếu** | Không có quyền thu mua / kho | **chặn việc** |
| Đơn mua về thiếu | **Thiếu** | Không đóng / huỷ được phần còn lại; chi phí dự án tính cả phần chưa về | **chặn việc** |
| Lãi gộp dự án | **Thiếu** | Đặt xưởng trống; nguồn công ty khác bị ẩn | **chặn việc** |
| Doanh thu chưa lập hoá đơn | **Thiếu** | Không có danh sách deal đã chốt chưa có hoá đơn | **chặn việc** |
| Tổng phải thu cuối tháng | Đủ | — | — |

**Số chỗ "chặn việc": 6.**
1. Tài khoản kế toán (vai Nhân viên) không thấy gì.
2. Mua hàng: không có quyền.
3. Kho: không có quyền.
4. Đơn mua về thiếu: không đóng được.
5. Lãi gộp: không có số.
6. Không có danh sách deal chốt chưa có hoá đơn.

Số 1 là gốc: chỉ cần **vai Kế toán** (xem tiền + chốt chứng từ cả công ty, **không** sửa / chốt deal, có xem thu mua / kho) là trang Hoá đơn, Công nợ, Tiền, Hạn, chuông và Mua hàng / Kho mở được cho kế toán. **TRÌNH ANH HÙNG** (quyền, Q-KT2).

## 5. Dữ liệu `[THỬ-V6-KT]` đã tạo trên dev

**Không tạo gì** (không đăng nhập được, làm bằng PGlite).
Dữ liệu cũ của vòng 2 còn trên dev, chưa dọn: deal **#278** "[THỬ-KETOAN] Khách thử", khách giả, SĐT 0900000987, HD-00002 / HD-00003 và hoá đơn giảm. Danh sách ở `../ke-toan.md` mục 6.3.
