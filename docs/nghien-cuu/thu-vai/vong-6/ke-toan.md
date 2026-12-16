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

## 6. Bấm thật 05/12

**Ở đâu:**
- `http://localhost:5174` vẫn là trang đăng nhập.
- Phiên **"Thử Kế Toán" (vai Nhân viên)** nằm ở **`http://localhost:4002`**: tab đó đã đăng nhập, API trả 200. Kế toán bấm ở 4002.
- **Phiên điều phối đã xác nhận:** 5175 (web) / 4002 (API) là bộ máy chủ dev thứ hai, khởi động 09:44 ngày 05/12 từ chính `C:\Projects\Quanlycongviec-2`, cùng mã nhánh `viec/pkmax-bit`, cùng CSDL dev. Kết quả bấm ở đây dùng được như ở 5174.
- Không tự nhập mật khẩu, không tự cấp quyền.

**Cách bấm:**
- Bấm tay: tạo lead, ghi thu, thử thu vượt, ghi phát sinh có phí, phát sinh giảm có chọn "đảo", mở các trang.
- Gọi đúng API của nút ở bốn chỗ:
  - lập dòng hàng → báo giá → đơn → hoá đơn và đặt đợt (cho nhanh);
  - xoá khoản thu nhầm (nút bật hộp xác nhận của trình duyệt, phiên thử không bấm hộp đó);
  - thử huỷ hoá đơn đã đảo (lý do như trên).
- **K3** (ghi đè cổng): không bấm được, dev chưa có công ty bật Lắp đặt.
- **K5** (đơn mua, kho): không bấm được, tài khoản không có quyền.

### 6.1 Từng trang

| Trang | Kết quả bấm | Khác gì so với đọc mã / PGlite | Vướng giao diện | Mức |
|---|---|---|---|---|
| **Trang chủ / menu** | Thấy các phân hệ Nhân sự, Dự án, CRM, Sản xuất, Không gian chung, Sự kiện, Kế hoạch phòng ban, Hệ thống. **Không có** "Thu mua – Kho". "Tài chính & Kế toán: Sắp có / Chưa kích hoạt" | Khớp | Kế toán không có mục nào của mình; mục "Kế toán" trong menu Dự án ghi "Sắp có" | gây phiền |
| **Hoá đơn** `/modules/crm/invoices` | Chỉ thấy hoá đơn của deal **do chính tài khoản này phụ trách** (#278, #336). Không thấy hoá đơn nào của Sale | Khớp (vai Nhân viên) | Danh sách hiện hoá đơn giảm "−20.000.000 đ, còn nợ −20.000.000 đ, Đã thu đủ" như một hoá đơn thường | **chặn việc** (không thấy deal của người khác) |
| **Công nợ** `/modules/crm/debts` | **Mới: gộp theo deal** (một dòng mỗi deal, ghi "N hoá đơn", cột "Hạn TT sớm nhất", "Còn phải thu"). #336: còn 35 tr, đúng. #278 (khách trả dư từ vòng 2) hiện **−10.000.000 đ**, không có chữ hay màu cảnh báo | **Khác:** đọc mã cũ thấy một dòng mỗi hoá đơn; nay đã gộp (K-07 phần hiển thị có rồi) | **"Quá hạn: 0 đ"** và "Hạn TT sớm nhất: —" dù Đợt 2 quá hạn 10 ngày: ô quá hạn đọc hạn **hoá đơn** (trống), không đọc hạn đợt. Ô "Tổng phải thu 40 tr" và "Còn nợ 25 tr" khó phân biệt. Trang tải **hơn 10 giây** (bảng trống, tiêu đề cột hiện trước) | gây phiền |
| **Trang hoá đơn + khoản thu** | Ghi thu 15 tr chọn đợt Cọc: được. Thu vượt (60 tr khi còn 50): **chặn ngay ở ô nhập** (`max`), câu báo của trình duyệt bằng **tiếng Anh** "Value must be less than or equal to 50000000." Ô số tiền **vẫn điền sẵn toàn bộ số còn nợ**. Xoá khoản thu: hộp xác nhận "Xoá khoản thu 1.500.000 đ?", **không hỏi lý do** | Khớp. Thêm: mã đã có **cảnh báo ghi trùng khoản thu** (`ChungTuChiTiet.jsx` dòng 129) | Chữ báo lỗi tiếng Anh; điền sẵn toàn bộ số dễ bấm nhầm thu đủ | nhỏ / gây phiền |
| **Tab Phát sinh** (chi tiết thẻ) | Phát sinh có phí **5.000.000**: ô nhận số tròn, tự chấm ngàn → HD-00039. Có lựa chọn "Có phí — chờ khách đồng ý". Giảm tiền: có ô **"Đảo phát sinh nào"** → HD-00040 −5 tr "Đã thu đủ" | **Khác (đã sửa):** lỗi G1 (không nhận số tròn) hết | Chọn phát sinh cần đảo mà ô "Số tiền giảm" **không tự điền** 5.000.000. Sau khi đảo, dòng phát sinh tăng và HD-00039 vẫn ghi "Chưa thu", **không có dấu "đã bị đảo"** | nhỏ |
| **Huỷ hoá đơn đã đảo** | Huỷ HD-00039 → **chặn** "Phát sinh của hoá đơn này đã bị đảo bằng phát sinh giảm — xoá phát sinh giảm trước" | Khớp 511 | — | — |
| **Tiền dự án** (tab Vật tư – Tiền) | Doanh thu 50 / đã thu 15 / còn 35. Bảng đợt: Cọc 15/15, Đợt 2 0/20, Còn lại 0/15. Lãi gộp: "Chưa đủ số để tính", thiếu cả 4 nguồn | Khớp | **Lệch với trang Hạn:** tab Tiền nói Cọc đã thu đủ (cộng theo đợt đã chọn), trang Hạn nói **"Đợt thanh toán: Cọc — quá 1 ngày"** (trừ dần theo hạn: 15 tr dồn vào Đợt 2 có hạn sớm hơn). Lỗ 5 cũ vẫn còn | gây phiền |
| **Tổng quan dự án** `/du-an` | Khối **Tiền**: "2 dự án đang chạy", doanh thu 140 tr, đã thu 115 tr, còn 25 tr, **"Đợt quá hạn 2, thiếu 20.000.000 đ"** | **Khác:** 482 làm deal chưa bàn giao (#336 là lead) vào khối Tiền | **Lệch ngay trên cùng trang:** phần đầu ghi "0 dự án", "Kế toán — chờ thu tiền: 0", "Cần xử lý hôm nay: Không có việc nào", trong khi khối Tiền ở dưới có 2 dự án, 2 đợt quá hạn | gây phiền |
| **Hạn** `/du-an/han` | Có mốc **"Đợt thanh toán: Đợt 2 — Quá 10 ngày"**, "Cọc — Quá 1 ngày" (sai, xem dòng trên), hạn thẻ #278 | **Khác:** 482 thêm mốc đợt (đúng như mã) | Lần đầu mở **kẹt ở "Đang mở QLCV2…" khoảng 15 giây**; console có 403 và 500 lúc tải | gây phiền |
| **Mua hàng** `/mua-hang` | "Bạn chưa có quyền xem thu mua ở Công ty Nhôm Kính Phúc Đạt." | Khớp | Câu báo rõ ràng | **chặn việc** |
| **Kho** `/kho` | "Bạn chưa có quyền xem kho ở Công ty Nhôm Kính Phúc Đạt." | Khớp | Câu báo rõ ràng | **chặn việc** |
| **Chuông** | Chuông chung: 1 tin "Thẻ đến hạn ngày mai #278". Chuông dự án của #336: "Không có thông báo mới". **Không tin tiền nào.** Sau khoảng 10 phút có đợt quá hạn vẫn chưa có tin nhắc | Khớp phần "vai Nhân viên không phải người chốt tiền". Phần nhắc của chính Sale phụ trách (ở đây là tài khoản này): **chưa thấy tin** (có thể thợ chạy nền dev chưa tới lượt hoặc không chạy; chưa kiểm) | — | **chặn việc** (kế toán không nhận tin tiền) |

### 6.2 K1–K6 trên dev

| # | Bấm được tới đâu | Kết cục |
|---|---|---|
| K1 | Ghi thu; thu vượt bị chặn ở ô nhập; xoá khoản nhầm (không lý do) | Tự giải quyết được trên deal **của chính mình**. Deal của Sale: không thấy |
| K2 | Đợt quá hạn hiện ở **Hạn** và khối **Tiền** Tổng quan; **không** hiện ở Công nợ (Quá hạn 0 đ) và phần đầu Tổng quan; chưa có tin nhắc | Thấy được nếu tự đi tìm ở đúng hai chỗ; ba chỗ khác nói khác |
| K3 | Không bấm được (dev không có Lắp đặt) | — |
| K4 | Phát sinh 5 tr → đảo → huỷ hoá đơn đã đảo bị chặn đúng | Đúng số. Thiếu dấu "đã bị đảo" trên dòng phát sinh / hoá đơn |
| K5 | Không vào được Mua hàng / Kho | **Bế tắc** |
| K6 | Tổng phải thu 25 tr (Công nợ = Tổng quan). Lãi gộp: không có số. Deal chốt chưa có hoá đơn: không có trang | Một phần |

**Chặn việc khi bấm thật: 5**
1. Không thấy deal / hoá đơn của người khác.
2. Mua hàng: không có quyền.
3. Kho: không có quyền.
4. Không nhận tin tiền.
5. Lãi gộp không có số. Trên dev chỉ thấy được ở deal của chính mình; mã cho thấy nguồn "đặt xưởng" luôn trống.

Cộng với chỗ "không có danh sách deal chốt chưa có hoá đơn" (PGlite, mục 4) là **6**, như mục 4.

### 6.3 Dữ liệu `[THỬ-V6-KT]` đã tạo trên dev

Tất cả do tài khoản "Thử Kế Toán" tạo ngày 05/12/2026, công ty Nhôm Kính Phúc Đạt, qua `localhost:4002`.

| Loại | Tên / số |
|---|---|
| Thẻ CRM (lead) | **#336** "[THỬ-V6-KT] Khách thử kế toán — 0900000966" (`f3f04434-1f8d-42fb-953d-c1dc1dfbdbe2`), giá trị 50 tr, phụ trách Thử Kế Toán. Không gắn khách |
| Dòng hàng | "[THỬ-V6-KT] Tủ bếp" 1 bộ × 50.000.000 |
| Chứng từ | BG-00026 v1 (chấp nhận), DH-00027, **HD-00038** 50 tr (thu một phần) |
| Đợt thanh toán | Cọc 15 tr (hạn 04/12) · Đợt 2 20 tr (hạn 25/11, cố ý cho quá hạn) · Còn lại 15 tr (hạn 25/12) |
| Khoản thu | 15 tr (đợt Cọc, ghi chú "[THỬ-V6-KT] thu cọc") trên HD-00038. Một khoản 1,5 tr ghi nhầm rồi **đã xoá** (nhật ký giữ dòng đã xoá) |
| Phát sinh | Có phí 5 tr "[THỬ-V6-KT] thêm kính" → **HD-00039** (chưa thu); giảm đảo 5 tr "[THỬ-V6-KT] khách bớt kính" → **HD-00040** (−5 tr) |

Dọn: xoá phát sinh giảm trước, rồi phát sinh tăng (510 / 511). Sau đó lead còn hoá đơn và khoản thu nên **không xoá thẻ được** (480). Cần huỷ hoá đơn / xoá khoản thu trước, hoặc dọn bằng quyền quản trị.
