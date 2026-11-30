# 21 — Chi tiết thẻ được xây thế nào (để làm module mới theo đúng khuôn)

Cập nhật 30/11/2026 (sau migration 282). Tài liệu này ghi **mỗi tab của chi tiết thẻ được xây từ đâu**:
giao diện nào, gọi API nào, hàm SQL nào, bảng nào, quyền nào, bật / tắt bằng gì.
Module mới (ví dụ Kho, Bảo hành) dùng lại đúng các phần này — **không viết lại tab**, chỉ bật cờ và thêm khối riêng.

## 1. Khung chung

Mọi module dạng thẻ (CRM, Sản xuất, Lắp đặt – Vận chuyển, Sự kiện, Kế hoạch, Không gian chung, Marketing) dùng **một** màn chi tiết:

| Phần | Nơi |
|---|---|
| Màn chi tiết thẻ | `frontend/src/components/module/ChiTietBanGhi.jsx` |
| Các khối của tab | `frontend/src/components/module/khoi/*.jsx` (+ `KhoiKhach.jsx`, `KhoiTruong.jsx` ở thư mục trên) |
| Dữ liệu thẻ | `GET /api/ban-ghi/:id` → SQL `chi_tiet_ban_ghi(p_id)` — trả thẻ, `dong_thoi_gian`, `nguoi`, `quyen` |
| API khối | `backend/src/routes/banGhi.js`, `banGhiKhoi.js`, `hanhTrinh.js` |
| Bảng | `ban_ghi` (thẻ) + bảng con `ban_ghi_*` (mục 3) |

Ba thứ quyết định một tab có hiện không:

1. **Cờ chức năng của module** — `module.chuc_nang` (jsonb). Mặc định lấy từ `module_mau.chuc_nang`; quản trị HST đổi bằng `dat_chuc_nang_module` (029).
   Tắt = ẩn tab, **không xoá dữ liệu**.

   | Cờ | Bật tab / khối |
   |---|---|
   | `viec` | Công việc; Phân công phát sinh ở tab Phát sinh |
   | `tep` | Tài liệu |
   | `doi_tac` | Khối Khách ở cột Thông tin |
   | `hoi_thoai` | Hội thoại (Facebook / Zalo OA) — chỉ hiện khi khách đã nối kênh hoặc thẻ có tin |
   | `chung_tu` | Báo giá / dòng hàng ở cột Thông tin, nút "Báo giá Excel" |
   | `phat_sinh`, `hanh_trinh` | Phát sinh có phí, hành trình CRM → SX → Lắp đặt |
   | `lich` | Kiểu xem "Lịch" ở trang danh sách module (`ModulePage.jsx`), không phải tab của chi tiết |

   Giá trị hiện tại của `module_mau`:
   `crm` = tep, viec, doi_tac, chung_tu, hoi_thoai, phat_sinh, hanh_trinh ·
   `san_xuat`, `ldvc` = tep, viec, phat_sinh, hanh_trinh ·
   `su_kien`, `ke_hoach`, `khong_gian_chung` = tep, lich, viec · `marketing` = doi_tac, hoi_thoai.

2. **Quyền trên thẻ** — `d.quyen` (từ `chi_tiet_ban_ghi`): `xem`, `sua`, `chot`, `chuyen_buoc`, `xem_tien`…
   Tính bằng `co_quyen_ban_ghi(thẻ, hành động)` → `pham_vi_ban_ghi(công ty, '<module>.<hành động>', …)`.
   Giao diện chỉ ẩn / hiện; **hàm SQL chặn lại lần nữa** (luật CLAUDE.md mục 4).

3. **Quyền riêng của module** (275) — ví dụ `crm.ban_giao`, `san_xuat.ke_hoach`, `san_xuat.dat_xuong`, `ldvc.ghi_de_cong`.
   Ở giao diện dùng `coQ('<mã>')` trong `ChiTietBanGhi.jsx` (= quyền ở công ty của thẻ hoặc quản trị HST).

Danh sách tab nằm ở `dsTab` trong `ChiTietBanGhi.jsx`. Tab đầu tiên hiện được là tab mặc định.
Mở thẳng một tab bằng `?tab_the=<mã>` trên đường dẫn (trang Quản lý phát sinh dùng cách này).

## 2. Từng tab

### Thông tin (cột trái; dưới màn lg là một tab)
- **Hiện:** luôn có.
- **Gồm:** tên, thanh tiến trình giai đoạn, dải ô nhanh (khách, gọi, phụ trách, hạn, giá trị, ưu tiên), trường riêng của module, nhãn.
- **Khối và API:**
  - `KhoiKhach` (cờ `doi_tac`): `GET/PATCH /ban-ghi/:id/khach` → `luu_doi_tac`; chuyển công ty → `chuyen_lead_cong_ty`.
  - `KhoiTruong`: `PUT /ban-ghi/:id/truong` → `dat_truong_ban_ghi`; nhãn → `dat_nhan_ban_ghi`. Trường cấu hình ở `module_truong`.
  - Sửa nhanh (tên, hạn, giá trị, ưu tiên): `PATCH /ban-ghi/:id` → `sua_ban_ghi`.
  - Chuyển giai đoạn: `POST /ban-ghi/:id/chuyen-buoc` → `chuyen_buoc` (**một trong 5 hàm chung, chỉ pkmax-bit sửa thân**, CLAUDE.md 2.3).
  - Khối riêng theo module (cách thêm cho module mới):
    - CRM: `TomTatBaoGia` (cờ `chung_tu` + `xem_tien`).
    - Sản xuất / Lắp đặt: `KhoiSanXuat` (hạng mục, vật tư, tiếp nhận, cổng giao hàng) và `ThongTinLenh` (`GET /ban-ghi/:id/lenh` → `thong_tin_lenh`).

### Công việc (`cong_viec`)
- **Hiện:** cờ `viec`.
- **Khối:** `khoi/KhoiViec.jsx` (+ `HopForm`, `HopViecChan`).
- **API:** `GET/POST /ban-ghi/:id/viec` → `ds_viec_ban_ghi` / `luu_viec_ban_ghi`.
  - Xếp thứ tự → `xep_viec`.
  - Bộ nhiệm vụ: `viec-bo` → `gan_bo_viec`.
  - Việc mẫu thiếu → `bu_viec_mau`.
  - Việc chặn chuyển giai đoạn → `viec_chan`.
- **Bảng:** `ban_ghi_viec`, `ban_ghi_viec_nguoi`, `ban_ghi_viec_bo`.
- **Cấu hình (Cài đặt module):** `module_viec_mau` (việc mẫu theo giai đoạn), `module_viec_bo` (bộ nhiệm vụ).
- **Quyền:** sửa thẻ = thêm / sửa việc. Người được giao việc tự thành thành viên vai Tham gia.

### Phát sinh (`phat_sinh`)
- **Hiện:** luôn có. Trống thì hiện "Thẻ này chưa có hành trình, phát sinh hay việc giao chéo."
- **Khối trong tab:**
  - `KhoiPhanCong` (cờ `viec`): việc có nguồn phát sinh.
  - `KhoiHanhTrinh`: chuỗi thẻ CRM → SX → Lắp đặt.
    - `GET /hanh-trinh/:id` → `hanh_trinh_ban_ghi`.
    - Phát sinh có phí → `ghi_phat_sinh` / `xoa_phat_sinh`.
    - Loại phát sinh lấy từ `module_phat_sinh_loai`.
  - `KhoiGiaoCheo`: việc giao chéo (`POST /hanh-trinh/:id/giao-cheo` → `tao_viec_giao_cheo`, tạo thẻ Không gian chung).
  - `KhoiGiaoCheo ma="su_kien"`: lịch hẹn (`POST /hanh-trinh/:id/su-kien` → `tao_su_kien_tu_the`, tạo thẻ Sự kiện).
- **Bảng:** `ban_ghi_lien_ket` (nối thẻ, khoá `(nguon_id, canh_id)` — mỗi thẻ con một `canh_id` riêng, bài học 274), `ban_ghi_phat_sinh`.

### Tài liệu (`tai_lieu`)
- **Hiện:** cờ `tep`.
- **Khối:** `khoi/KhoiTep.jsx`.
- **API:** `GET/POST/PATCH/DELETE /ban-ghi/:id/tep` → `ds_tep_ban_ghi`, `them_tep_ban_ghi`, `sua_tep_ban_ghi`, `xoa_tep_ban_ghi`. Tệp nằm trong Storage.
- **Chia sẻ cho xưởng (273):**
  - Thẻ CRM: `PUT /tep/:tep/chia-se` → `chia_se_tep`.
  - Thẻ SX / Lắp đặt: xem bằng `TepTuCrm` (`GET /ban-ghi/:id/tep-crm` → `tep_tu_crm`).
- **Bảng:** `ban_ghi_tep`.

### Hội thoại (`hoi_thoai`)
- **Hiện:** cờ `hoi_thoai` và khách đã nối kênh hoặc thẻ đã có tin.
- **Khối:** `KhoiHoiThoai` (nằm trong `components/module/KhoiKhach.jsx`).
- **API:** `GET /ban-ghi/:id/hoi-thoai` → `hoi_thoai_cua_the`; gửi tin qua `/hop-thu/:id/gui`.
- AI không tự gửi tin cho khách (CLAUDE.md 2.8).

### Thành viên (`thanh_vien`)
- **Hiện:** luôn có. Số trên tab = phụ trách + thành viên.
- **Khối:** `khoi/KhoiThanhVien.jsx`.
- **API:**
  - `PUT /ban-ghi/:id/thanh-vien` → `luu_thanh_vien_the(thẻ, thêm [{nhan_vien_id, vai}], bỏ [id])`.
  - Danh sách chọn: `GET /ban-ghi/nguoi?cong_ty_id=` (hoặc `he_sinh_thai_id=` cho quản trị HST, 282).
- **Bảng:** `ban_ghi_nguoi(ban_ghi_id, nhan_vien_id, vai)`.
- **Vai:** `chiu_trach_nhiem`, `tham_gia`, `giam_sat`, `theo_doi` (hiện là "Xem").
- **Luật:**
  - Người trong công ty: quyền theo vai trò + phạm vi như cũ. Vai trên thẻ chỉ quyết ai được báo và ai nằm trong @Tất cả.
  - **282:** chỉ quản trị HST thêm được người công ty khác, và chỉ vào thẻ CRM / Sản xuất (dòng `ban_ghi_nguoi.cheo`). Người ngoài có quyền theo vai:
    - Xem / Giám sát → xem.
    - Tham gia / Chịu trách nhiệm → xem + sửa (việc, tệp, trường, nhãn, phát sinh).
    - Không xoá, không xem tiền, không quản lý thành viên, không chuyển thẻ sang công ty khác.
    - Không đọc / trả lời tin nhắn với khách, không sửa / gắn khách, không yêu cầu vật tư, không bàn giao Lắp đặt.
  - Hàm mới chỉ kiểm quyền sửa thẻ mà thuộc loại "đưa dữ liệu khách ra ngoài / tác động công ty khác": thêm `and not toi_la_thanh_vien_cheo(thẻ)`.

### Bình luận (`binh_luan`) và Lịch sử (`lich_su`)
- **Hiện:** luôn có. Cùng một khối `khoi/KhoiBinhLuan.jsx`, `kieu="binh_luan"` / `"lich_su"`.
- **Dữ liệu:** `d.dong_thoi_gian` (có sẵn trong `chi_tiet_ban_ghi`). Lịch sử là phần không phải bình luận: chuyển giai đoạn, sửa, giao…
- **API bình luận:**
  - `POST /ban-ghi/:id/binh-luan/gui` → `binh_luan_ban_ghi`.
  - Sửa / xoá → `sua_binh_luan_ban_ghi` / `xoa_binh_luan_ban_ghi`.
  - Cảm xúc → `cam_xuc_binh_luan`.
  - Đã xem → `da_xem_binh_luan`.
  - Nhắc tên → `nguoi_nhac_ban_ghi`.
- **Lệnh "/" trong ô bình luận (247):** thêm việc, đổi tên, hẹn, giao, chuyển giai đoạn — cùng quyền với nút trên thẻ.
- **Bảng:** `ban_ghi_binh_luan`, `ban_ghi_binh_luan_cam_xuc`, `ban_ghi_binh_luan_xem`.

### Quy trình & KPI (`quy_trinh`)
- **Hiện:** luôn có. Trống thì hiện "Thẻ này chưa có quy trình duyệt hay điểm KPI."
- **Khối:**
  - `QuyTrinh`: yêu cầu duyệt, thẻ đã bàn giao đi / nhận về.
  - `NhatKyQuyTrinh`: `GET /luong/nhat-ky`.
  - `KhoiKpi`: `GET /kpi/so-diem-the` → `kpi_so_diem_the`.
- **Bảng:** `kpi_so_diem`, `kpi_quy_tac`.

## 3. Nút Thao tác (quạt) và hộp thoại
- **Nơi:** `MenuTron` trong `ChiTietBanGhi.jsx`. Mỗi thao tác: `{ k, ten, Icon, bam, goiY, kieu? }`, có điều kiện quyền đi kèm.
- **Màu múi:** đặt ở `MAU_THEO_NUT` (khoá `k` → màu trong `MAU_QUAT`).
- **Hình quạt:** rộng 100°. Từ 4 thao tác chia hai vòng; vòng trong khoảng 1/3 số mục, khung chữ theo bề rộng múi — không cần chỉnh khi thêm nút.
- **Hộp thoại theo thao tác:** dùng `HopThoai` (`components/HuyHieu.jsx`).
  - Hộp lớn: `rong="!max-w-[97vw] !h-[97vh] !max-h-[97vh]"`, ví dụ `HopKeHoachSx`.
- **Thao tác riêng theo module hiện có:**
  - CRM: Kế hoạch SX & VC/LĐ (`crm.ban_giao`).
  - Sản xuất: Đơn phát sinh, Đặt xưởng khác (`san_xuat.dat_xuong`).

## 4. Làm module mới — danh sách việc theo thứ tự

Theo CLAUDE.md: đặc tả 6 mục, **anh Hùng duyệt trước khi viết code**. Sau khi duyệt:

1. **Migration** (số trong dải của mình, kèm `_rollback.sql` và `database/tests/NNN_*.test.sql`):
   - Thêm dòng `module_mau` (`ma`, `ten`, `chuc_nang` = các cờ cần bật ở mục 1).
   - Giai đoạn mẫu: `module_buoc_mau` (loại `bat_dau` / `thuong` / `thang` / `huy`).
   - Quyền mẫu cho vai trò: `<ma>.xem/tao/sua/xoa/chot/chuyen_buoc/xem_tien` + quyền riêng nếu có (theo 275: chép từ quyền gần nhất).
   - Trường riêng: `module_truong`.
   - Hàm riêng: `security definer`, `set search_path = ''`, kiểm `co_quyen_ban_ghi(...)` đầu hàm, `grant execute` chỉ cho `authenticated`.
   - **Không sửa thân 5 hàm chung** (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`).
   - Không đụng `pham_vi_ban_ghi` trừ khi cố ý đổi quyền, kèm test chéo công ty.
2. **Test SQL:** dựng HST + công ty + nhân viên trong transaction, `ROLLBACK` cuối. Mẫu: `database/tests/271_*.test.sql`, `282_*.test.sql`.
   - Kiểm người không quyền bị chặn.
   - Kiểm thẻ không lộ sang công ty khác.
   - Lấy thẻ theo `module_ma`, **không theo thứ tự** (bài học 270).
3. **Backend:**
   - Đường riêng thêm vào `banGhi.js` / `hanhTrinh.js`, kiểm đầu vào bằng `zod` (`.strict()`), gọi `req.db.rpc(...)` bằng token người dùng.
   - Thêm test `backend/tests/*.test.js`.
4. **Giao diện:**
   - Khai báo trang + menu trong `frontend/src/lib/phanHe.js` (`ICON_MODULE`, mục menu; module dự án thì thêm vào `MODULE_DU_AN`).
   - Các tab ở mục 2 **tự có** nhờ cờ `chuc_nang` — không viết tab mới.
   - Thông tin riêng: thêm một khối vào cột Thông tin (như `KhoiSanXuat`) với điều kiện `module.ma === '<ma>'`.
   - Thao tác riêng: thêm một phần tử vào danh sách nút quạt + màu ở `MAU_THEO_NUT`.
   - Màn ≤ 400 dòng; giao diện theo `docs/05-quy-tac-giao-dien.md` (bộ lọc là nút + hộp thoại kéo được).
5. **Hướng dẫn AI:** mô tả màn và nút (`data-huong-dan`) trong `backend/src/ai/kien-thuc/huong-dan.json` — thiếu thì test backend đỏ.
6. **Kiểm:**
   - `npm --prefix frontend run build`.
   - Test backend.
   - Test SQL (PGlite, hoặc CSDL dev được phép).
   - Mở thẻ thử trên trình duyệt (không dùng thẻ thật của khách).
7. **Gộp:** theo CLAUDE.md mục 2.4–2.6.
   - Thay đổi đụng quyền / dữ liệu khách / tiền: soát ở phiên mới + Codex.
   - Chạy migration trên CSDL thật: trình anh Hùng.
