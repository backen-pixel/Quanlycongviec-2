# Soát vòng 2: 549 (sửa C1 của soát 545)

- Commit soát: `9fcec99` (nhánh `viec/pkmax-bit`). Phiên soát mới, không phải phiên viết PR.
- Phạm vi vòng 2 (CLAUDE.md mục 2.5): chỉ phần đã sửa. Gồm C1 có đóng hẳn chưa, và bản sửa có làm hỏng gì khác không.
- File: `database/549_doi_phu_trach_can_quan_ly.sql`, `database/549_doi_phu_trach_can_quan_ly_rollback.sql`,
  `database/tests/549_doi_phu_trach_can_quan_ly.test.sql`, `frontend/src/components/module/ChiTietBanGhi.jsx`.

## Kết luận: C1 ĐÃ ĐÓNG

- `sua_ban_ghi` (549:39–42): đổi `phu_trach_id` (kể cả đặt về null) đòi `quan_ly_thanh_vien_the(p_id)`.
  Hàm xét trên thẻ TRƯỚC khi đổi. Người Tham gia / Giám sát / Xem không tự nhận thẻ, không giao cho người khác, không bỏ giao.
  Nên không còn bước đầu của chuỗi C1.
- `thao_tac_hang_loat 'phu_trach'` (120:28) gọi lại `sua_ban_ghi` nên cũng bị chặn. Test 549 có kiểm.
- `chuyen_cong_ty_the` (549:90–93): ngoài quản trị HST, đòi `quan_ly_thanh_vien_the`. Lỗ cùng gốc ở N3 của vòng 1 đã đóng.
- Thử ngược: bỏ 549 (`--skip 549`) thì test 549 đỏ ("TG tự nhận: null"), probe của người soát cũng đỏ. Áp 549 thì xanh.

## So thân chép

- Thân `sua_ban_ghi` ở 549 so với 405: diff chỉ ra đúng 4 dòng thêm (549:39–42). Rollback 549 khớp 405 từng chữ.
- Thân `chuyen_cong_ty_the` ở 549 so với 282: diff chỉ ra đúng 4 dòng thêm (549:90–93). Rollback 549 khớp 282 từng chữ.
- Không có migration nào giữa 405 và 549 (hay giữa 282 và 549) viết lại hai hàm này. Grep mọi `function public.sua_ban_ghi(` /
  `function public.chuyen_cong_ty_the(`, nên chép từ 405 / 282 là đúng bản mới nhất.
- `create or replace` giữ nguyên grant cũ. Hai hàm không thuộc 5 hàm chung (mục 2.3).

## Các đường khác đổi `phu_trach_id`

Grep mọi câu gán `phu_trach_id =` trong `database/` (bỏ rollback, test):

| Đường | Ai gọi | Người Tham gia tự đặt người được không |
|---|---|---|
| `sua_ban_ghi`, `thao_tac_hang_loat` | authenticated | Không (549 chặn) |
| `chuyen_cong_ty_the` | authenticated | Không (549 chặn) |
| `tiep_nhan_the` (262:230) | authenticated, cần quyền sửa thẻ SX / LĐ | Chỉ khi thẻ chưa có phụ trách và chưa tiếp nhận: người tiếp nhận thành phụ trách. Xem G1 |
| `doi_ban_giao_sx` (522:85), `doi_don_vi_lap` (402:111) | cần quyền `ban_giao` của deal | Không. Người mới lấy từ cấu hình người nhận, người gọi không chọn |
| Quy trình tự giao (110:434), người mặc định giai đoạn (120:104), tin vào Trang (033…110) | trigger / hàm hệ thống | Không. Người mới lấy từ cấu hình |
| `chuyen_lead_cong_ty` → `chuyen_lead_noi_bo` | cần quyền chốt + chuyển giai đoạn | Không. Tạo lead mới, phụ trách lấy theo kết nối |
| UPDATE thẳng bảng `ban_ghi` | không ai (015:146 thu hồi mọi quyền của authenticated) | Không |

Đổi khu vực / phòng ban qua `sua_ban_ghi` (vẫn mở cho người Tham gia) không mở được `quan_ly_thanh_vien_the`.
Nhánh `pham_vi_ban_ghi` với mã thẻ null của phạm vi `tham_gia` chỉ còn "quản lý trực tiếp của phụ trách", không xét khu vực.
Phạm vi `khu_vuc` / `phong_ban` thì không có nhánh danh sách thành viên.

## Luồng hợp lệ có bị chặn nhầm không

Không thấy luồng nào bị chặn nhầm:
- Đề nghị đổi hạn (415:111), gia hạn theo phát sinh (465:54), đảo phát sinh (493:119), hàng loạt "han" (120:29):
  chỉ gửi `han_chot` (kèm lý do, bên trễ). `phu_trach_id` giữ nguyên nên không vào bước kiểm mới.
  `kiem_vi_tri_ban_ghi` (015:152) không đổi người phụ trách khi `p_mac_dinh = false`.
- Lịch hẹn (`LichHen.jsx:653`) luôn gửi `phu_trach_id`. Giá trị lấy từ sự kiện (634) nên không đổi thì không bị chặn.
- Tạo thẻ (`tao_ban_ghi`), giao việc (`luu_viec_ban_ghi`), chuyển giai đoạn: không đi qua `sua_ban_ghi`.
- Thợ chạy nền: backend không gọi `sua_ban_ghi` / `chuyen_cong_ty_the` ngoài route của người dùng.
- Probe của người soát (file tạm trong worktree, đã xoá): người Tham gia chạy hàng loạt "han" → 1 thành công.
  Người Tham gia gửi `phu_trach_id` không đổi kèm mô tả → được. Người Tham gia bỏ giao → bị chặn.
  Thẻ chưa giao: người Tham gia tự nhận bị chặn, người Chịu trách nhiệm nhận được.

## Phát hiện

### NÊN SỬA

**N1. Lệnh "/giao" trong ô bình luận vẫn mở hộp "Chuyển người phụ trách" theo `q.sua`**
- `frontend/src/components/module/ChiTietBanGhi.jsx:721`: `giao: q.sua ? () => setHopGiao(true) : null`.
- Kịch bản: người Tham gia gõ "/" trong ô bình luận, chọn giao, chọn người, bấm "Chuyển" → SQL báo "Chỉ người phụ trách…".
- Chỉ là lỗi giao diện, SQL vẫn chặn. Sửa: đổi thành `q.thanh_vien`, như nút ở dòng 489.

### GHI CHÚ

**G1. `tiep_nhan_the` cho người tiếp nhận làm phụ trách khi thẻ chưa giao** (`database/262_lap_dat_ban_giao.sql:230`, có sẵn từ 260)
- Kịch bản: thẻ Sản xuất / Lắp đặt chưa có phụ trách, chưa tiếp nhận. Một người Tham gia cùng công ty (có quyền sửa nhờ danh sách)
  bấm "Tiếp nhận" → thành phụ trách → qua được `quan_ly_thanh_vien_the`.
- Đây là ý nghiệp vụ của 260 / 262 ("ai tiếp nhận thì phụ trách"). Đường hẹp: chỉ một lần, chỉ khi chưa ai được giao.
  Người thành viên chéo không thành phụ trách được (tìm `thanh_vien` ở công ty thẻ ra null).
  PM xác nhận đây là ý muốn. Nếu không thì thêm `quan_ly_thanh_vien_the` cho nhánh gán phụ trách. Ngoài phạm vi 549.

**G2. Một số chỗ giao diện vẫn cho người Tham gia chọn phụ trách, bấm mới báo lỗi** (SQL chặn, không lộ quyền)
- `ThanhHangLoat.jsx:34–36`: ô "Giao cho…" hàng loạt. Kết quả trả số `tu_choi`, chấp nhận được.
- `LichHen.jsx:708`: ô Phụ trách khi sửa sự kiện. PATCH chạy trước nên lỗi thì không lưu nửa chừng.
- `DieuPhoiLap.jsx:56–58`: kéo đổi cả ngày lẫn đội thì lưu lịch trước, rồi PATCH đội. Người không quản lý được thẻ thì lịch đã đổi
  mà đội không đổi. Kiểu lưu nửa chừng này đã có từ trước; màn này thường do điều phối có phạm vi rộng dùng.

**G3. `backend/src/routes/banGhi.js:192`** (từ 545, không phải 549): RPC `quan_ly_thanh_vien_the` lỗi thì cờ `thanh_vien` lấy theo `sua`.
- Giao diện mở rộng hơn, nhưng SQL vẫn chặn. Chỉ ghi lại.

**G4. Test 549** chưa kiểm luồng đổi hạn (415 / 465 / 493) của người Tham gia. Probe của người soát đã chạy đường hàng loạt "han"
và đường gửi phụ trách không đổi: đạt. Thêm vào test 549 nếu muốn giữ lâu.

## Số

- **CHẶN: 0.** NÊN SỬA: 1. GHI CHÚ: 4.
- C1: **đã đóng**.
- Test SQL (PGlite 0.5.16, worktree tại `9fcec99`):
  - `--tests 549,545` + probe: 3 đạt / 0 lỗi; 0 migration lỗi (247 migration).
  - `--skip 549`: test 549 và probe đều đỏ, đúng như mong đợi.
  - Cả bộ (không có probe): **239 đạt / 0 lỗi / 239 test; 0 migration lỗi**, khớp số trong commit.
- Không chạy test backend và build frontend (vòng 2 chỉ kiểm phần sửa; frontend đổi 4 điều kiện hiển thị).
