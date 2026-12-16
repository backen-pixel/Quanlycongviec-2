# Thu mua – Kho: đặc tả đợt hoàn thiện

Lập 02/12/2026. **Trạng thái: [đề xuất]**, chưa ai duyệt.
Theo CLAUDE.md 2.1 và docs/13 TT5: thay đổi lớn phải có đặc tả 6 mục, anh Hùng duyệt trước khi viết code.
Đợt 0 (mục 9) chỉ vá cho đúng luật đã có, làm được ngay. Từ Đợt 1 trở đi phải chờ anh duyệt đặc tả này.

**Nền xây** (ADR-0001):
- Xây tiếp trên phần đã có ở QLCV-2: migration 264, 268, 289, 299 (và các thân hàm sửa lại ở 282).
- Luồng người dùng tham khảo QLCV1 (`/purchasing`, `/procurement`). QLCV1 không có kho, nên phần kho theo docs/18 Đợt 3.
- Luật lấy từ docs/13: TT1 (điểm chốt, sổ ghi thêm), TT2 luật 7 (giá vốn chảy ngược về đơn), TT3 luật 4 (mua hàng trỏ về gốc dự án), TT5 luật 3 (con số để trong bảng luật), TT7 (AI chỉ đề xuất).
- Chỗ lệch giữa các nguồn thì docs/13 và ADR thắng.

**Nguồn đã đọc (02/12):**
- QLCV-2: `database/264_thu_mua_kho.sql`, `268_mua_phu_kien_da.sql`, `282_thanh_vien_cheo_cong_ty.sql`, `286_tien_du_an.sql`, `289_tong_quan_vat_tu.sql`, `299_thu_mua_tu_bao_gia.sql`, `258_gia_von.sql`;
  `backend/src/routes/thuMua.js`; `frontend/src/pages/MuaHang.jsx`, `Kho.jsx`, `HangHoa.jsx`; `components/thuMua/HopDonMua.jsx`; `components/module/khoi/KhoiThuMua.jsx`, `KhoiSanXuat.jsx`; `lib/phanHe.js`; `backend/src/ai/congCu.js`.
- Tài liệu: docs/09 (Q3 giá vốn), docs/18 (Đợt 3 Thu mua + kho), docs/23 (B3), docs/25.
- QLCV1 `origin/main` (chỉ đọc): `database/434_procurement_lite.sql`, `440_purchasing_module.sql`, `routes/purchasing.js`, `routes/procurement.js`.

**Ngoài phạm vi:** sổ phải trả, phiếu chi, đối chiếu công nợ, hoá đơn đầu vào trong sổ thuế. Đó là việc của Kế toán (`docs/modules/tai-chinh-ke-toan.md`, phiên khác đang soạn). Tài liệu này chỉ ghi điểm nối (mục 3.4).

---

## 0. Kiểm kê: QLCV-2 đã có gì

Thân hàm lấy ở file số lớn nhất (vì `create or replace` ở file sau thay file trước). Không migration nào từ 300 trở lên sửa các hàm dưới đây (kiểm 02/12, gồm 350, 400–404).

### 0.1 Dữ liệu

| Bảng | Tạo ở | Ghi chú |
|---|---|---|
| `nha_cung_cap` | 264:18 | Theo công ty. Tên, SĐT, email, MST, địa chỉ, `dang_dung`. Không chặn trùng tên / MST |
| `kho` | 264:34 | Theo công ty, nhiều kho |
| `yeu_cau_vat_tu` | 264:62; thêm `loai_mua`, `nguon_dong_id` ở 268:14; loại kính / thiết bị ở 299:17 | `cho_mua → da_dat → da_ve`, hoặc `huy` (có lý do). `can_ngay` chỉ có khi người nhập tay |
| `don_mua`, `don_mua_dong` | 264:44, 264:82 | Số `DM-00001` theo công ty. `nhap → da_gui → ncc_xac_nhan → ve_mot_phan → da_ve`, hoặc `huy`. Dòng có `don_gia`, `da_nhan`, trỏ `yeu_cau_id` |
| `kho_phat_sinh` (sổ kho) | 264:97 | Chỉ ghi thêm: trigger `chan_sua_so_kho` chặn sửa / xoá (264:117). Loại `nhap`, `xuat`, `dieu_chinh` |
| `hang_hoa.gia_von` | 258:9 | Giá vốn nhập tay trên hàng hoá, dùng cho lãi gộp báo giá |

Mọi bảng bật RLS, không có policy, `revoke` hết với `anon` / `authenticated`. Chỉ đọc ghi qua hàm (264:121–127).

### 0.2 Hàm (thân đang chạy)

| Việc | Hàm | Thân ở |
|---|---|---|
| Nhà cung cấp | `ds_ncc`, `luu_ncc` | 264 |
| Kho | `ds_kho`, `luu_kho` | 264 |
| Yêu cầu vật tư tay từ thẻ Sản xuất | `tao_yeu_cau_vat_tu`, `huy_yeu_cau_vat_tu` | 282 (thêm chặn thành viên chéo) |
| Yêu cầu tự sinh từ báo giá khi bàn giao xưởng | `yc_mua_tu_hang_muc`, phân loại `loai_mua_ngoai` | 299 (bỏ dòng đã gửi mua sớm) |
| Gửi mua sớm từ deal (ngoại lệ TT3, có lý do) | `gui_mua_som`; đọc `du_kien_mua` | 299 |
| Danh sách yêu cầu | `ds_yeu_cau_vat_tu` (theo thẻ), `ds_yeu_cau_cho_mua` (theo công ty) | 268 |
| Đơn mua | `luu_don_mua`, `chi_tiet_don_mua`, `ds_don_mua`, `doi_trang_thai_don_mua` | 264 |
| Nhận hàng (được nhận một phần) | `nhan_hang_don_mua` | 264:424 |
| Xuất kho cho thẻ Sản xuất | `xuat_kho` (không cho quá tồn) | 264:457 |
| Kiểm kê | `kiem_ke_kho` (từng mặt hàng, có lý do) | 264:483 |
| Tồn, sổ kho | `ton_kho`, `so_kho`, phụ `ton_mot` | 264 |
| Giá xuất | Bình quân gia quyền di động lúc ghi (docs/09 Q3, mặc định) | 264:478 |
| Đọc cho AI / MCP | `tra_ton_kho`, `tra_vat_tu_cho` (không giá) | 264:539; công cụ `ton_kho`, `vat_tu_cho` ở `congCu.js:319, 334` |
| Tổng quan dự án, khối Vật tư | `tong_quan_vat_tu`: chờ mua, đơn trễ hẹn, dự án thiếu vật tư sát ngày (≤ 3 ngày, số ghi trong hàm) | 289 |
| Chi phí mua trong Tiền dự án | `tien_du_an`, nguồn `mua_hang` = SL đặt × đơn giá của đơn đã gửi | 299:153 |
| Đếm "chờ vật tư" trên thẻ Sản xuất | trường `cho_vat_tu` trong `ds_ban_ghi` | 264:602 (hàm này nằm trong 5 hàm chờ pkmax-bit, CLAUDE.md 2.3) |

### 0.3 Quyền (264:130–156)

| Quyền | Cho phép | Vai mẫu có |
|---|---|---|
| `thu_mua.xem` | Xem yêu cầu, đơn mua **kèm giá**, NCC, giá trị tồn | Mua hàng, Quản trị |
| `thu_mua.tao` | Sửa NCC, lập / sửa đơn nháp, ghi NCC xác nhận. Được báo khi có yêu cầu | Mua hàng, Quản trị |
| `thu_mua.duyet` | Gửi đơn cho NCC, huỷ đơn | **Mua hàng**, Quản trị |
| `kho.xem` | Tồn, sổ kho, đơn đã gửi (không giá) | Mua hàng, Thủ kho, Quản trị, Quản đốc xưởng |
| `kho.nhap_xuat` | Nhận hàng, xuất kho | Thủ kho, Quản trị |
| `kho.kiem_ke` | Thêm kho, kiểm kê | Thủ kho, Quản trị |

Không có hạn mức theo số tiền. Vai Mua hàng có cả lập lẫn gửi, nên **một người tự lập tự duyệt** được.

### 0.4 Màn hình

- Phân hệ **Thu mua – Kho** (`phanHe.js:39`): `/mua-hang` (`MuaHang.jsx`: tab Yêu cầu chờ mua, Đơn mua, Nhà cung cấp; hộp `HopDonMua.jsx` có nút In) và `/kho` (`Kho.jsx`: tồn, đơn chờ nhận, sổ kho in được, xuất kho, kiểm kê).
- Tab Thu mua trên deal (`KhoiThuMua.jsx`): danh sách dự kiến cần mua từ báo giá, nút "Gửi mua sớm". Không có đơn giá.
- Khối vật tư trên thẻ Sản xuất (`KhoiSanXuat.jsx`): yêu cầu, huỷ có lý do, nút lấy phụ kiện / đá từ báo giá.
- Tổng quan dự án: khối Vật tư (`KhoiVatTu.jsx`) và tab ERP của dự án.

### 0.5 Lỗ thấy khi đọc code

| # | Lỗ | Bằng chứng | Mức |
|---|---|---|---|
| H1 | Gửi đơn, huỷ đơn, NCC xác nhận, sửa NCC **không ghi `nhat_ky`**. Trái TT1-T2 luật 2 (trạng thái + nhật ký cùng giao dịch) | `doi_trang_thai_don_mua` 264:390, `luu_ncc` 264:193 không có câu ghi nhật ký; không có trigger nào trên các bảng này | P1 |
| H2 | Giá vốn dự án **bỏ sót vật tư xuất từ kho** cho thẻ Sản xuất. Chỉ tính đơn mua gắn yêu cầu | `tien_du_an` 299:174–185 không đọc `kho_phat_sinh` | P1, tiền |
| H3 | Chi phí mua tính theo **số đặt**, không theo số đã nhận. Đơn nhận thiếu vẫn tính đủ | 299:175 `l.so_luong * l.don_gia` | P1, tiền, chờ Q-TM5 |
| H4 | Đơn "về một phần" không đóng được. NCC giao thiếu hẳn thì đơn treo mãi, yêu cầu treo ở `da_dat` | 264:411 chỉ huỷ khi chưa nhận | P1 |
| H5 | Không có trả hàng NCC. Nhận nhầm chỉ sửa được bằng kiểm kê (sai nghĩa, mất dấu NCC) | `kho_phat_sinh.loai` chỉ 3 loại (264:103); `da_nhan` chỉ tăng | P2 |
| H6 | Yêu cầu tự sinh không có `can_ngay`. Cảnh báo phải suy từ thẻ, và màn Mua hàng sắp theo ngày lắp chứ không theo ngày cần | `yc_mua_tu_hang_muc` 299:124, `gui_mua_som` 299:85 không ghi `can_ngay` | P2 |
| H7 | Xuất kho được cho thẻ Sản xuất đã kết thúc | `xuat_kho` 264:464 chỉ kiểm `da_xoa_luc` | P2 |
| H8 | Danh sách không có trần hoặc cắt âm thầm. Trái Móng K11 | `so_kho` cắt 300 dòng không báo (264:534); `ds_don_mua`, `ds_ncc` không trần | P2 |
| H9 | Một người tự lập tự gửi đơn mua, không giới hạn số tiền | mục 0.3 | Chờ Q-TM1 |
| H10 | Nhận hàng không ghi ngày giao thực tế, số phiếu giao / hoá đơn của NCC. Kế toán không có chứng từ để đối chiếu | `nhan_hang_don_mua` 264:424 | P2, điểm nối Kế toán |

### 0.6 QLCV1 làm thế nào (chỉ để tham khảo)

- **Hai phần chồng nhau:** yêu cầu mua theo dự án (`purchase_requests`: nguồn nội bộ / ngoài, NCC, ngày NCC cam kết, giá dự kiến và giá thực, QC đạt / lỗi, lý do trễ, việc tiếp theo) và lệnh đặt hàng theo deal (`purchase_orders`, mã LDH-YYYY-NNN, thuế 10%, `partial_received`).
- Danh mục thương hiệu và sản phẩm (Häfele).
- **Không có kho**: nhận hàng không tăng tồn. Không thông báo. Không hạn mức duyệt. Không trả hàng.
- Lệnh đặt hàng **chép tên, SĐT, địa chỉ khách** vào đơn. QLCV-2 không làm theo (TT2 luật 8).
- Đáng học: ngày NCC cam kết, giá dự kiến so với giá thực, kiểm hàng khi nhận (QC), lý do trễ.

---

## 1. Tư tưởng hoá

**Mục tiêu:** vật tư về đủ, đúng hạn, đúng giá, để xưởng không phải chờ và ngày lắp đã hứa được giữ (TT2 "giữ lời").

**KPI** (tự tính từ sổ, không nhập tay):
1. **Về kịp:** tỉ lệ yêu cầu vật tư về đủ trước ngày cần. Ngày cần theo hạn lùi từ ngày lắp (luật TM9).
2. **NCC giao đúng hẹn:** tỉ lệ dòng đơn nhận đủ trước ngày hẹn giao, xem theo NCC.
3. **Lệch giá:** giá mua thực so với giá vốn dự kiến trong báo giá (`ban_ghi_dong.gia_von`), theo dự án.

Nếu chỉ được chọn một: **KPI 1**, vì nó nối thẳng với ngày lắp đã hứa.

**Ranh giới:**
- Thu mua không ghi sổ tiền. Phải trả, phiếu chi, công nợ NCC là việc của Kế toán (mục 3.4).
- Xưởng, thủ kho, Sale không thấy giá mua (luật TM12).
- Đơn mua không mang tên, SĐT khách. Chỉ mang mã thẻ và tên dự án (TT2 luật 8).
- AI chỉ đọc và đề xuất. Không tự lập đơn, không tự gửi NCC (TT7).
- Sổ kho chỉ ghi thêm. Sai thì ghi dòng đảo, không sửa (TT1-T4).

**Chủ dữ liệu:**
- Người mua hàng: NCC, đơn mua, báo giá NCC.
- Thủ kho: nhận hàng, xuất kho, kiểm kê.
- Xưởng (hoặc Sale khi gửi mua sớm): yêu cầu vật tư.

**Quyết định cần người (nặng về tình):** chọn NCC khi không lấy giá thấp nhất; duyệt đơn vượt hạn mức; đóng đơn khi NCC giao thiếu; trả hàng; chênh lệch kiểm kê lớn.

## 2. Công thức hoá (luật "nếu … thì …")

| # | Luật | Nhãn | Hôm nay |
|---|---|---|---|
| TM1 | **So sánh báo giá NCC.** Một yêu cầu (hoặc một nhóm yêu cầu) có thể ghi giá của nhiều NCC: NCC, đơn giá, hẹn giao, hạn báo giá, tệp đính kèm. Lập đơn từ báo giá được chọn. Đơn ≥ ngưỡng `so_bao_gia_tu` mà chỉ có một báo giá → phải ghi lý do. Chọn NCC không rẻ nhất → phải ghi lý do | Ngưỡng **[CHỜ ANH CHỐT]**, xem Q-TM2 | Chưa có |
| TM2 | **Duyệt theo hạn mức.** Gửi đơn cho NCC là một điểm chốt. Tổng đơn ≤ H1: người lập tự gửi. H1 < tổng ≤ H2: người có `thu_mua.duyet` khác người lập. Tổng > H2: giám đốc công ty. Không tách đơn để lách hạn mức: cùng NCC, cùng ngày, cộng dồn | H1, H2, người duyệt **[CHỜ ANH CHỐT]**, Q-TM1 | Không có hạn mức (H9) |
| TM3 | **Đơn đã gửi không sửa.** Đổi giá hay số lượng sau khi gửi → lập điều chỉnh có lý do, giữ bản cũ (giống báo giá đã gửi, TT2 luật 2). Tăng tổng đơn thì xét lại TM2 | [đề xuất] | Chỉ sửa được nháp. Chưa có điều chỉnh |
| TM4 | **Nhận hàng một phần.** Mỗi lần nhận là một phiếu nhận: số phiếu, ngày, người nhận, số phiếu giao / hoá đơn của NCC. Số lỗi khi nhận ghi riêng, không vào kho | [đề xuất, học QC của QLCV1] | Nhận một phần có. Thiếu phiếu, ngày, chứng từ, hàng lỗi (H10) |
| TM5 | **Đóng đơn còn thiếu.** Đơn `ve_mot_phan` đóng được với lý do. Phần chưa về của từng yêu cầu trở lại "chờ mua", người yêu cầu được báo | [đề xuất] | Chưa có (H4) |
| TM6 | **Trả hàng NCC.** Phiếu trả trỏ phiếu nhận gốc. Số trả ≤ đã nhận − đã trả. Dòng sổ kho loại `tra_ncc`, giá = giá nhập của dòng gốc (không lấy bình quân). Không đủ tồn để trả thì chặn. Trả hàng làm giảm số phải trả (Kế toán đọc) | [đề xuất] | Chưa có (H5) |
| TM7 | **Xuất kho theo lệnh sản xuất.** Xuất phải gắn thẻ Sản xuất còn mở cùng công ty; gắn được với yêu cầu vật tư của thẻ. Xuất cho dự án khác hay dùng chung xưởng → ghi lý do. Hàng mua cho dự án (dòng có yêu cầu) khi nhận vào kho: cách xử lý theo Q-TM4 | [đề xuất]; định mức vật tư theo lệnh **chờ Sản xuất v0.3** | Xuất có, gắn thẻ tuỳ chọn; xuất được cho thẻ đã kết thúc (H7) |
| TM8 | **Kiểm kê theo đợt.** Mở đợt kiểm kê một kho → chụp số sổ → nhập số thực tế nhiều mặt hàng → chốt. Chốt sinh dòng điều chỉnh. Giá trị chênh > ngưỡng → người khác người kiểm duyệt | Ngưỡng **[CHỜ ANH CHỐT]**, Q-TM6 | Chỉ từng mặt hàng, không đợt, không duyệt |
| TM9 | **Cảnh báo vật tư chưa về trước ngày cần.** `can_ngay` của yêu cầu tự sinh = hạn bắt đầu công đoạn cần vật tư. Tạm tính = ngày lắp của thẻ − `so_ngay_truoc_lap` của cột bắt đầu Sản xuất (260:14), như hạn lùi ở S1 (docs/25). Người sửa tay được. Mức: **vàng** khi NCC hẹn giao sau `can_ngay`; **đỏ** khi còn ≤ N ngày tới `can_ngay` mà chưa về đủ; **đỏ** khi đơn đã gửi mà chưa ghi ngày hẹn giao. Báo người mua, quản đốc xưởng, PM / Sale của deal. Mỗi yêu cầu một lần mỗi mức | N **[mặc định 3]** như 289, chuyển vào bảng luật | 289 có cảnh báo "thiếu vật tư sát ngày", chưa có mức vàng, không có `can_ngay` (H6) |
| TM10 | **Tồn tối thiểu.** Mỗi (kho, mặt hàng) có mức tồn tối thiểu. Tồn < mức → báo người có `thu_mua.tao` mỗi ngày một lần, kèm số gợi ý bổ sung. Người bấm tạo yêu cầu. Không tự lập đơn | Thiết lập thường (TT1-T3 luật 3): quản trị công ty tự đổi, có nhật ký | Chưa có (289: `duoi_muc_ton` = null) |
| TM11 | **Giá vốn dự án** = hàng mua thẳng cho dự án (số đã nhận × giá đơn, trừ trả hàng) + vật tư xuất kho cho thẻ của dự án (giá bình quân lúc xuất). Đơn đã gửi mà chưa nhận hiện riêng là "đã cam kết", chưa vào giá vốn | [đề xuất]; cách tính **[CHỜ ANH CHỐT]**, Q-TM5 | Thiếu xuất kho (H2), tính theo số đặt (H3) |
| TM12 | **Ai thấy giá mua.** Chỉ người có `thu_mua.xem` của công ty lập đơn. Xưởng, thủ kho, Sale, đội lắp không thấy. PM / Sale của deal thấy **tổng** chi phí mua của dự án mình trong Tiền dự án, không thấy đơn giá từng dòng | Phần PM / Sale **[CHỜ ANH CHỐT]**, Q-TM3 | Tổng chỉ hiện khi có `thu_mua.xem` (299:175) |
| TM13 | **Deal thua hoặc huỷ.** Yêu cầu còn "chờ mua" của các thẻ trong chuỗi chuyển sang dừng, người mua được báo. Đơn đã gửi thì người mua quyết huỷ hay giữ (vào kho dùng sau) | [đề xuất], nối C5 docs/25 | Chưa có |
| TM14 | **NCC trùng.** Cùng công ty mà trùng MST, hoặc trùng tên sau khi bỏ dấu cách → cảnh báo khi lưu. NCC đã có đơn không xoá, chỉ ngừng dùng | [đề xuất] | Không chặn trùng |
| TM15 | **Mọi điểm chốt có nhật ký cùng giao dịch:** gửi, duyệt, điều chỉnh, huỷ, đóng đơn, nhận, trả, chốt kiểm kê, sửa NCC. Ô lý do không chứa PII | TT1-T2 luật 2 [duyệt] | Thiếu (H1) |

Mọi con số (H1, H2, `so_bao_gia_tu`, N, ngưỡng kiểm kê) để trong bảng luật có phiên bản (Móng K8, migration 596, chưa gộp). Khi K8 chưa có: để trong cài đặt công ty, có nhật ký. Không ghi số trong code (TT5 luật 3). Chưa có số thì **chặn an toàn** (TT5 luật 4): mọi đơn cần người thứ hai duyệt.

## 3. Số hoá (dữ liệu, quyền)

### 3.1 Dữ liệu cần thêm

Mỗi bảng mới: `he_sinh_thai_id` + `cong_ty_id` NOT NULL, khoá ngoại ghép theo công ty, RLS bật, `revoke` public / anon, chỉ qua hàm (như 264). Không `on delete cascade` từ chứng từ gốc (TT1-T4 luật 2).

| Bảng / cột | Dùng cho | Ghi chú |
|---|---|---|
| `bao_gia_ncc` (yêu cầu hoặc nhóm, NCC, hạn báo giá, ghi chú, tệp) + `bao_gia_ncc_dong` (yêu cầu, đơn giá, hẹn giao) | TM1 | Chọn báo giá → `luu_don_mua` lấy giá. Lý do chọn để ở bảng phụ |
| `don_mua`: `tong_khi_gui`, `gui_boi`, `duyet_boi`, `gui_luc`, `ly_do_dong`, `phien_ban` | TM2, TM3, TM5 | Tổng chụp lúc gửi để so hạn mức |
| `don_mua_dieu_chinh` (đơn, dòng, cũ, mới, lý do, người, lúc) | TM3 | Chỉ ghi thêm |
| `phieu_nhan` (đơn, số, ngày giao, số phiếu giao / hoá đơn NCC, người nhận) + `phieu_nhan_dong` (dòng đơn, SL đạt, SL lỗi) | TM4, điểm nối Kế toán | `kho_phat_sinh` thêm cột `phieu_nhan_dong_id` |
| `phieu_tra_ncc` + `phieu_tra_ncc_dong` (trỏ `phieu_nhan_dong`, SL, lý do) | TM6 | `kho_phat_sinh.loai` thêm `tra_ncc` |
| `dot_kiem_ke` (kho, mở lúc, chốt lúc, người kiểm, người duyệt) + `dot_kiem_ke_dong` (hàng, số sổ, thực tế) | TM8 | Chốt gọi đúng đường ghi dòng `dieu_chinh` |
| `muc_ton` (kho, hàng, tối thiểu, đặt lại tới) | TM10 | Thiết lập thường |
| `yeu_cau_vat_tu.can_ngay` tự điền; thêm trạng thái `dung` (deal thua) | TM9, TM13 | Không đổi nghĩa trạng thái cũ |
| Nhật ký: dùng `nhat_ky` chung, bảng = tên bảng thu mua, chỉ chứa mã | TM15 | Không chép tên NCC, tên khách vào nhật ký |

### 3.2 Ai được gì

| Việc | Xưởng (sửa thẻ SX) | Sale / PM deal | Mua hàng | Người duyệt mua | Thủ kho | Quản trị công ty | Kế toán |
|---|---|---|---|---|---|---|---|
| Tạo yêu cầu vật tư | ✔ | Gửi mua sớm (có lý do) | ✔ | — | — | ✔ | — |
| Ghi báo giá NCC, lập đơn nháp | — | — | ✔ | — | — | ✔ | — |
| Gửi đơn ≤ H1 | — | — | ✔ | ✔ | — | ✔ | — |
| Duyệt đơn > H1 (khác người lập) | — | — | — | ✔ | — | ✔ | — |
| Điều chỉnh, đóng, huỷ đơn đã gửi | — | — | ✔ (lý do) | ✔ | — | ✔ | — |
| Nhận hàng, ghi hàng lỗi | — | — | — | — | ✔ | ✔ | — |
| Trả hàng NCC | — | — | Lập | Duyệt | Xuất trả | ✔ | Thấy |
| Xuất kho cho thẻ SX | Đề nghị | — | — | — | ✔ | ✔ | — |
| Kiểm kê: nhập số / chốt | — | — | — | — | Nhập | Duyệt chênh lớn | Thấy |
| Đặt mức tồn tối thiểu | — | — | ✔ | — | ✔ | ✔ | — |
| Xem đơn giá mua | — | — | ✔ | ✔ | — | ✔ | ✔ |
| Xem tổng chi phí mua của dự án | — | Q-TM3 | ✔ | ✔ | — | ✔ | ✔ |

Quyền mới đề xuất (theo công ty, đi qua `co_quyen` → `pham_vi_hieu_luc`): `thu_mua.duyet_vuot` (duyệt đơn trên H1), `kho.tra_hang`, `kho.duyet_kiem_ke`. "Người duyệt khác người lập" kiểm ở hàm, không ở giao diện.

Vai mẫu Mua hàng **bỏ** `thu_mua.duyet` khi đã có hạn mức (H1 cho tự gửi). Đổi vai mẫu là NỚI / SIẾT quyền → thân PR phải ghi.

### 3.3 Hàm

Dùng lại và sửa thân: `luu_don_mua`, `doi_trang_thai_don_mua`, `nhan_hang_don_mua`, `xuat_kho`, `kiem_ke_kho`, `yc_mua_tu_hang_muc`, `gui_mua_som`, `tong_quan_vat_tu`, `tien_du_an`.
Thêm: `luu_bao_gia_ncc`, `chon_bao_gia_ncc`, `dieu_chinh_don_mua`, `dong_don_mua`, `tra_hang_ncc`, `mo_dot_kiem_ke` / `ghi_dot_kiem_ke` / `chot_dot_kiem_ke`, `luu_muc_ton`, `ds_duoi_muc_ton`, `nhac_vat_tu` (chạy theo lịch, chỉ báo).

**Không đụng `ds_ban_ghi`** (một trong 5 hàm chờ pkmax-bit, CLAUDE.md 2.3). Số "chờ vật tư" trên thẻ đọc bằng hàm riêng nếu cần thêm.
`tien_du_an` nằm trên chuỗi 286 → 298 → 299: sửa thì gộp thân 299 làm nền.

### 3.4 Điểm nối với Kế toán (chỉ ghi điểm nối)

| Thu mua đưa ra | Kế toán dùng | Ai quyết |
|---|---|---|
| Phiếu nhận (NCC, ngày, số phiếu giao / hoá đơn NCC, dòng, SL đạt × đơn giá) | Ghi nhận phải trả NCC | Lúc ghi nhận: **[CHỜ ANH CHỐT]**, Q-TM7 |
| Phiếu trả NCC | Giảm phải trả | Kế toán |
| Điều chỉnh giá đơn đã gửi | Đối chiếu với hoá đơn NCC | Kế toán |
| Dòng sổ kho (nhập, xuất, trả, điều chỉnh) kèm giá | Giá vốn, giá trị tồn kho | Cách tính giá vốn: docs/09 Q3 (đang mặc định bình quân di động) |
| Hàm đọc đề xuất: `phai_tra_tu_mua(cong_ty, tu, den)` trả theo NCC và phiếu, chỉ đọc | Sổ phải trả, tuổi nợ NCC | Kế toán chủ sổ |

Thu mua **không** ghi phiếu chi, không đánh dấu "đã trả", không giữ số dư công nợ. Màn Mua hàng chỉ hiện "Đã trả / Còn nợ" khi Kế toán có hàm đọc. Tên hàm và cột chốt cùng đặc tả Kế toán.

## 4. Hiện thực hoá (màn hình, luồng)

1. **Mua hàng `/mua-hang`:**
   - Tab Yêu cầu chờ mua: sắp theo `can_ngay`; chip vàng / đỏ theo TM9; lọc theo dự án, loại mua, xưởng (nút + hộp lọc kéo được `HopLoc`, theo docs/05).
   - Chọn yêu cầu → "Hỏi giá" (TM1): bảng so sánh NCC theo cột, đánh dấu rẻ nhất, hẹn giao sớm nhất; chọn → lập đơn nháp.
   - Đơn mua: nút "Gửi" hoặc "Gửi duyệt" tuỳ hạn mức (TM2); "Điều chỉnh" (TM3); "Đóng đơn còn thiếu" (TM5); lịch sử nhật ký trong hộp đơn.
   - Tab **Chờ tôi duyệt** cho người có quyền duyệt.
   - Tab NCC: cảnh báo trùng (TM14); xem điểm giao đúng hẹn của NCC (KPI 2).
2. **Kho `/kho`:**
   - Nhận hàng: hộp phiếu nhận (ngày, số phiếu giao NCC, SL đạt, SL lỗi).
   - Trả hàng: từ phiếu nhận (TM6).
   - Xuất kho: chọn thẻ Sản xuất còn mở; gợi ý dòng theo yêu cầu vật tư của thẻ.
   - Kiểm kê theo đợt (TM8). Tab **Dưới mức tồn** (TM10).
3. **Thẻ Sản xuất, khối vật tư:** cột "Cần ngày", chip vàng / đỏ, mã đơn mua + hẹn giao. Không giá.
4. **Deal, tab Thu mua** (299): thêm trạng thái về hàng từng dòng. Không giá.
5. **Tổng quan dự án, khối Vật tư:** thêm "dưới mức tồn" (thay `chua_co` ở 289:56), mức vàng của TM9.
6. **AI:** công cụ đọc có sẵn (`ton_kho`, `vat_tu_cho`). Thêm đọc "vật tư sắp trễ", "dưới mức tồn", "NCC trễ hẹn". Không giá. AI soạn được nháp đề nghị mua, người bấm tạo. Tắt AI thì mọi việc vẫn chạy bằng người.
7. **Hướng dẫn:** mỗi màn mới có mô tả trong `huong-dan.json` (thiếu thì test backend đỏ, CLAUDE.md 4).

Điểm dừng duyệt: gửi đơn vượt H1; trả hàng; chốt kiểm kê chênh lớn. Người dự phòng: quản trị công ty duyệt thay, có nhật ký.

## 5. Báo cáo hoá

- **Nhật ký đủ:** gửi, duyệt (ai, hạn mức nào), điều chỉnh (cũ → mới, lý do), đóng, huỷ, nhận, trả, chốt kiểm kê, sửa NCC, đổi mức tồn. Chỉ mã, không PII (TT1-T4 luật 5).
- **KPI tự tính:** 3 KPI ở mục 1, xem theo tháng, NCC, xưởng.
- **Báo cáo mới:** giá mua theo mặt hàng qua thời gian; chênh lệch kiểm kê theo kho; đơn treo `ve_mot_phan` quá N ngày.
- **Hỏng âm thầm bao lâu thì có người biết:**
  - Yêu cầu tự sinh mà công ty không có người `thu_mua.tao` → hôm nay `gui_mua_som` chặn, `yc_mua_tu_hang_muc` thì không. Thêm cảnh báo ở Tổng quan dự án.
  - Lịch `nhac_vat_tu` không chạy → Tổng quan hiện giờ chạy gần nhất.
  - Danh sách bị cắt → có cờ "đã cắt" (sửa H8).

## 6. Sửa chữa hoá

- Mỗi lần chọn NCC không rẻ nhất, mỗi lần duyệt vượt hạn mức, mỗi lần đóng đơn thiếu là một dòng có lý do. Hằng tháng người quản lý mua hàng xem lại, để đổi hạn mức hay bỏ NCC.
- Người sửa nháp đề nghị mua do AI soạn thì ghi lại (TT7 luật 4).
- Chênh lệch kiểm kê lặp lại cùng mặt hàng → báo cáo riêng, xem lại cách nhận / xuất.

## 7. Kiểm chứng (xong khi)

- Mỗi luật TM1–TM15 có test SQL ở `database/tests/`: đỏ trước, xanh sau. Chạy PGlite: `KẾT QUẢ` có 0 lỗi và 0 migration lỗi.
- TM2: test "người lập không tự duyệt đơn trên H1"; test "tách đơn cùng NCC cùng ngày vẫn bị cộng dồn".
- TM6, TM11: test số dư tồn, giá trả = giá nhập gốc; giá vốn dự án gồm xuất kho, trừ trả hàng.
- TM12: **test chéo công ty**: xưởng công ty khác, thủ kho, Sale không đọc được đơn giá qua mọi hàm (`chi_tiet_don_mua`, `so_kho`, `ton_kho`, `tien_du_an`, hàm đọc mới cho Kế toán).
- Đụng tiền (TM2, TM3, TM6, TM11, điểm nối Kế toán) hoặc quyền (vai mẫu, quyền mới): thêm Codex 0 CHẶN trên commit cuối (CLAUDE.md 2.5).
- Test backend `node --test` xanh, giao diện build được.

---

## 8. Dùng lại được gì

| Có sẵn | Dùng cho |
|---|---|
| Bảng `nha_cung_cap`, `kho`, `don_mua`, `don_mua_dong`, `yeu_cau_vat_tu`, `kho_phat_sinh` (264) | Toàn bộ, chỉ thêm cột / bảng con |
| Trigger chặn sửa sổ kho `chan_sua_so_kho` | Trả hàng, kiểm kê đợt: ghi thêm dòng |
| `ton_mot` (tồn + giá trị bình quân) | Xuất, trả, kiểm kê, dưới mức tồn |
| `kiem_quyen_ct`, `nguoi_co_quyen`, `hang_cua_ct` | Kiểm quyền, gửi thông báo, kiểm hàng thuộc công ty |
| `loai_mua_ngoai`, `yc_mua_tu_hang_muc`, `gui_mua_som`, `du_kien_mua` (299) | Yêu cầu tự sinh; chỉ thêm `can_ngay` |
| `so_ngay_truoc_lap` (260), `ngay_xong_kh` (272), hạn lùi S1 (404) | Ngày cần vật tư (TM9) |
| `tong_quan_vat_tu` (289) | Khối Vật tư; thêm dưới mức tồn và mức vàng |
| `tien_du_an` (299) | Giá vốn dự án (TM11) |
| `gui_thong_bao`, `nhat_ky` | Nhắc, nhật ký |
| `MuaHang.jsx`, `Kho.jsx`, `HopDonMua.jsx` (có In), `KhoiThuMua.jsx`, `HopLoc` | Màn hình: thêm tab, hộp; không viết lại |
| Vai mẫu Mua hàng, Thủ kho | Giữ, chỉnh quyền |
| Công cụ AI `ton_kho`, `vat_tu_cho` | Mở rộng đọc |
| Ý từ QLCV1: ngày NCC cam kết, giá dự kiến / thực, QC khi nhận, lý do trễ | TM1, TM4, KPI 3 |

## 9. Đề xuất chia đợt

Số migration: dải ≤ 299 của pkmax-bit đã hết. Dùng tiếp 400+ (đã dùng 400–404; dải 400+ còn chờ anh xác nhận, docs/15 mục 2). Kiểm số trống ngay trước khi viết, vì phiên Kế toán có thể cũng lấy số.

**Đã làm 09/12 (migration 562, chưa soát):** V1, V2 của Đợt 0; TM4 phiếu nhận (ngày nhận, số phiếu NCC, số lỗi ghi riêng); TM5 đóng đơn còn thiếu. Giao diện theo bản vẽ Stitch TM3, TM4.
Còn lại của Đợt 0: V3 (trần danh sách), V4. Người dùng pkmax-bit cho làm trước khi anh Hùng duyệt đặc tả, vì giai đoạn phát triển.

**Đợt 0. Vá cho đúng luật đã có. Làm được ngay, khoảng 1 migration:**

| # | Việc | Luật | Rủi ro / cổng soát |
|---|---|---|---|
| V1 | Ghi `nhat_ky` cùng giao dịch cho gửi / huỷ / NCC xác nhận / sửa NCC / lưu kho | TM15, TT1 | Thấp |
| V2 | Chặn xuất kho cho thẻ Sản xuất đã kết thúc | TM7 | Thấp |
| V3 | `so_kho` trả cờ "đã cắt"; `ds_don_mua`, `ds_ncc` có trần | Móng K11 | Thấp |
| V4 | Cảnh báo ở Tổng quan khi công ty xưởng không có người `thu_mua.tao` | mục 5 | Thấp |

H2, H3 (giá vốn) **không** vá ở Đợt 0: cách tính chờ Q-TM5, và đụng tiền.

**Đợt 1. Lõi mua (chờ anh duyệt đặc tả + Q-TM1, Q-TM2, Q-TM5):**
- Hạn mức duyệt TM2, đơn đã gửi không sửa TM3.
- Phiếu nhận TM4, đóng đơn còn thiếu TM5.
- Giá vốn dự án TM11 (sửa `tien_du_an`). Codex.
- `can_ngay` tự điền và cảnh báo hai mức TM9.

**Đợt 2. So giá và kho:**
- So sánh báo giá NCC TM1.
- Trả hàng NCC TM6.
- Kiểm kê theo đợt TM8, tồn tối thiểu TM10.
- NCC trùng TM14, deal thua TM13 (nối C5 docs/25).
- KPI, báo cáo mục 5; công cụ AI đọc thêm.

**Đợt 3. Sau khi có Kế toán và Sản xuất v0.3:**
- Hàm đọc `phai_tra_tu_mua` cho Kế toán; hiện "đã trả / còn nợ" trên màn Mua hàng.
- Xuất kho theo định mức vật tư của lệnh sản xuất (TM7 phần định mức).
- Danh mục thương hiệu (QLCV1 có) nếu anh cần.

**Rủi ro chung:**
- `tien_du_an` đã bị viết lại ba lần (286, 298, 299). Bản sửa sau phải lấy thân 299 làm nền, nếu không mất phí VC–LĐ (298) hoặc đơn gửi mua sớm (299) mà không báo lỗi.
- Không sửa `ds_ban_ghi` (cổng 5 hàm, CLAUDE.md 2.3).
- Phần xuất theo lệnh sản xuất đụng Sản xuất: chưa xây khi anh chưa duyệt v0.3 (CLAUDE.md 2.1).

## 10. Cần anh Hùng chốt

| # | Câu hỏi | Đề xuất | Ảnh hưởng |
|---|---|---|---|
| Q-TM1 | **Hạn mức duyệt đơn mua:** H1 (tự gửi), H2 (lên giám đốc) là bao nhiêu? Ai duyệt mức giữa? | H1 = 20 triệu, H2 = 100 triệu (chỉ là số mẫu, anh điền). Mức giữa: quản lý mua hàng hoặc kế toán trưởng công ty, khác người lập. Trên H2: giám đốc công ty con (như luật chiết khấu, TT2 luật 6). Chưa chốt thì **mọi đơn cần người thứ hai** | TM2, H9; vai mẫu Mua hàng |
| Q-TM2 | **So sánh báo giá:** đơn từ bao nhiêu thì bắt buộc ≥ 2 báo giá? | Bắt buộc từ H1. Dưới H1 không bắt buộc, chỉ ghi lý do khi không chọn NCC rẻ nhất | TM1 |
| Q-TM3 | **Ai thấy giá mua?** PM / Sale của deal có thấy tổng chi phí mua của dự án mình không? | Chỉ `thu_mua.xem` thấy đơn giá. PM / Sale thấy **tổng** chi phí mua trong Tiền dự án (để biết lãi gộp), không thấy từng dòng. Xưởng, thủ kho, đội lắp không thấy gì | TM12, `tien_du_an`. NỚI quyền xem tiền → Codex + test chéo |
| Q-TM4 | **Hàng mua riêng cho một dự án** (có mã hàng) khi về: vào kho rồi thủ kho xuất tay, hay tự xuất thẳng cho thẻ Sản xuất? | Tự xuất thẳng cho thẻ trong cùng giao dịch nhận hàng (thủ kho đỡ một bước, giá vốn đúng dự án). Hàng mua chung thì vào kho | TM7, TM11 |
| Q-TM5 | **Giá vốn dự án tính theo số đặt hay số đã nhận?** | Theo số đã nhận, trừ trả hàng. Đơn đã gửi chưa về hiện riêng là "đã cam kết" | TM11, H2, H3 |
| Q-TM6 | **Kiểm kê:** chênh lệch bao nhiêu thì cần người thứ hai duyệt? | Theo giá trị chênh một đợt, vd. từ 5 triệu (số mẫu, anh điền). Dưới ngưỡng thủ kho tự chốt, có nhật ký | TM8 |
| Q-TM7 | **Công nợ NCC ghi nhận lúc nào:** lúc nhận hàng, hay lúc có hoá đơn NCC? (cần chốt cùng đặc tả Kế toán) | Lúc nhận hàng theo phiếu nhận (đủ chứng từ giao). Hoá đơn NCC về sau thì Kế toán đối chiếu | Mục 3.4, Đợt 3 |
| Q-TM8 | **Giá vốn kho:** giữ bình quân gia quyền di động (docs/09 Q3 đang mặc định) hay đổi nhập trước xuất trước? | Giữ bình quân di động (đã chạy ở 264, đơn giản, hợp chế độ kế toán DN nhỏ) | Toàn bộ sổ kho, Kế toán |
| Q-TM9 | **Trả hàng NCC** có cần người duyệt không, hay người mua tự lập, thủ kho xuất trả là đủ? | Người mua lập, thủ kho xuất trả, không duyệt thêm (ít luật, docs/13 mục 0). Có nhật ký, Kế toán thấy | TM6 |
| Q-TM10 | **Danh mục thương hiệu** (QLCV1 có cho phụ kiện Häfele): có cần ở QLCV-2 không? | Chưa cần. Ghi thương hiệu vào tên / quy cách hàng hoá | Đợt 3 |

Phần thuộc 5 loại phải trình anh: Q-TM1, Q-TM2, Q-TM5, Q-TM6, Q-TM7, Q-TM8 (tiền); Q-TM3 (quyền xem tiền); đổi vai mẫu Mua hàng (quyền).
