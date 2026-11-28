# 19 — Phân hệ Dự án (tổng ERP) và đưa Quản lý phát sinh về đó

Lập 28/11/2026. Nối tiếp docs/18 (ERP đợt 1–2 đã xong, migration 260–263). Khảo sát mã QLCV2 tới 263 và QLCV1 (chỉ đọc).

## 1. Hiện trạng

| Thứ | Ở đâu | Hạn chế |
|---|---|---|
| Trang **Quản lý phát sinh** (248) + chế độ Giao việc (255) | `pages/QuanLyPhatSinh.jsx`, route `/modules/:ma/phat-sinh`, menu chỉ có ở CRM (`lib/phanHe.js`) | Một lần xem **một module của một công ty**: RPC `ds_phat_sinh(p_cong_ty, p_module)`. Phát sinh trên thẻ Sản xuất / Lắp đặt (bật từ 260/262) không có trang nào gom; thẻ xưởng là công ty khác nên công ty bán không thấy |
| Phân hệ | `usePhanHe`: Nhân sự, Hệ thống (tĩnh) + **mỗi module một phân hệ** | Không có phân hệ "tổng" ERP; người điều phối phải nhảy CRM → Sản xuất → Lắp đặt |
| Chuỗi deal → SX → LĐ | Khối Hành trình (130, `hanh_trinh_ban_ghi`, `ban_ghi_lien_ket` đệ quy 4 cấp, `tom_tat_the`) | Chỉ xem từ **một thẻ**; không có danh sách mọi dự án đang chạy |
| QLCV1 | `/projects` đã gỡ, chuyển hướng Work Unified; mỗi module (CRM, SX, VC, Kế toán, Mua hàng) một trang phát sinh riêng dùng chung `ProductionPhatSinhPage` | Bảng `projects` trộn SX + VC — docs/18 §1 đã quyết không làm lại |
| Đợt 3 | `database/264_thu_mua_kho.sql` đang soạn, **chưa commit** | Số 264 đã dùng; việc ở đây lấy 265–266 |

## 2. Định nghĩa "Dự án" ở QLCV2

- **Dự án = deal gốc + chuỗi thẻ liên kết** (SX, LĐ, sau này đơn mua, chi phí). Không bảng mới, không pipeline riêng — đúng docs/18 §1 "một chuỗi thẻ, không trộn bảng". Hành trình (130) đã là dự án nhìn từ một thẻ; việc còn lại là **nhìn từ trên xuống**.
- **Phân hệ Dự án = "ứng dụng" tổng ERP**: một thanh bên gom các trang điều hành chuỗi (tổng quan dự án, phát sinh) và lối vào từng module (Sản xuất, Lắp đặt, Thu mua – Kho, Kế toán). Các module vẫn là phân hệ riêng cho người chỉ làm một khâu (xưởng là công ty khác, chỉ có Sản xuất).

## 3. Lộ trình — hai đợt, đợt nào xong cũng dùng được

### Đợt D1 — Phân hệ Dự án + Quản lý phát sinh toàn chuỗi (migration 265, ≈ 1 ngày)

| # | Việc | Cách làm |
|---|---|---|
| D1.1 | **Phân hệ `du_an`** | Khai báo tĩnh trong `lib/phanHe.js` như `NHAN_SU`; hiện khi công ty có ≥ 1 module trong `crm / san_xuat / ldvc` (sau: `thu_mua`, `kho`, `ke_toan`) và có quyền `<module>.xem`. Đường `/du-an`. Nhóm menu: **Dự án** (Tổng quan dự án — D2, Quản lý phát sinh) · **Sản xuất** (Kanban, Cài đặt — chỉ khi công ty có module) · **Lắp đặt** (Kanban, Lịch lắp tuần) · **Thu mua & Kho** (khi 264 lên) · **Kế toán** (`sapCo`). Mục `chinh` (thanh đáy điện thoại): Tổng quan, Phát sinh, Sản xuất |
| D1.2 | **`ds_phat_sinh` toàn chuỗi** | `p_module` cho phép null → mọi module của công ty **+ thẻ liên kết với deal của công ty ở công ty khác** (đi `ban_ghi_lien_ket` 4 cấp như `hanh_trinh_ban_ghi`), vẫn lọc `co_quyen_ban_ghi(b.id, 'xem')`. Trả thêm `module_ma`, `module_ten`, `cong_ty`, `deal_goc` {so, tieu_de}. Chữ ký cũ giữ nguyên (CRM, SX, LĐ gọi riêng vẫn chạy). Rollback + test: thiếu quyền → không thấy; thẻ công ty khác không liên kết → không thấy |
| D1.3 | **Trang** | `QuanLyPhatSinh` thêm chế độ `che="du_an"` (không `:ma`): route `/du-an/phat-sinh`; link thẻ theo `v.module_ma`; HopLoc thêm lọc **Module** (CRM / Sản xuất / Lắp đặt) và chip; cột "Theo thẻ" ghi thêm module + công ty. Tạo phát sinh: `HopChonThe` chọn module trước rồi tìm thẻ (`/ban-ghi/tim` đã nhận `module`); `HopPhanCong` nhận module của thẻ đã chọn (loại phát sinh theo module). Menu CRM bỏ mục Quản lý phát sinh; `/modules/crm/phat-sinh` → `Navigate` sang `/du-an/phat-sinh`; `/modules/:ma/phat-sinh` **giữ** cho link cũ trong thông báo / email |
| D1.4 | **Hướng dẫn** | `huong-dan.json`: màn `/du-an`, `/du-an/phat-sinh`; việc "xem phát sinh của mọi dự án", "tạo phát sinh trên thẻ xưởng từ trang Dự án"; `data-huong-dan` trên nút Tạo phát sinh; test `aiHuongDan` xanh (test này đọc mọi `to:` trong phanHe.js) |
| D1.5 | **AI / MCP** | Công cụ đọc `phat_sinh_du_an` (gọi `ds_phat_sinh` module null, lọc chưa xong / quá hạn / theo người, che tiền) trong `backend/src/ai/congCu.js` → tự có ở cả Trợ lý và MCP. Bộ kiểm: "Dự án nào đang có phát sinh quá hạn?", "Phát sinh chị Lan xưởng xử lý tới đâu?" + câu bẫy quyền (thợ hỏi phát sinh công ty khác) |
| D1.6 | **Phân quyền** | Không quyền mới. Phân hệ hiện theo `*.xem`; từng việc theo `co_quyen_ban_ghi` như 248. Thẻ xưởng (công ty khác) chỉ hiện khi người xem **có quyền xem thẻ đó** — `nguon_duoc_xem = 'tom_tat'` chỉ dùng cho Hành trình, không mở phát sinh qua tóm tắt (phát sinh có người, hạn, khối — không phải tóm tắt) |

### Đợt D2 — Tổng quan dự án (migration 266, ≈ 1–2 ngày)

| # | Việc | Cách làm |
|---|---|---|
| D2.1 | **RPC `ds_du_an(p_cong_ty, p_tu, p_den)`** | Deal của CRM công ty (nhóm deal / khách, chưa huỷ, có thẻ liên kết hoặc đang ở giai đoạn Thắng) + thẻ SX / LĐ liên kết qua `tom_tat_the` (giai đoạn, hạn, quá hạn, phụ trách, công ty, không tiền) + số phát sinh chưa xong + ngày lắp + trạng thái cổng giao hàng (262). Quyền: deal theo `co_quyen_ban_ghi`, thẻ liên kết theo quy tắc Hành trình |
| D2.2 | **Trang `/du-an`** | `DauTrang` + `ChonKy`; hàng `TheSo`: đang sản xuất · đang lắp · trễ hạn · phát sinh mở; danh sách mỗi deal một dòng **ba cột CRM → SX → LĐ** (dùng lại `TheNho` của KhoiHanhTrinh); HopLoc: giai đoạn, xưởng, đội lắp, phụ trách, chỉ trễ; ô tìm. Bấm thẻ → `/modules/<ma>?record=`. Trống: "Chưa có deal nào bàn giao Sản xuất — cờ Bàn giao ở Cài đặt CRM" |
| D2.3 | **AI / hướng dẫn** | Mở rộng `the_san_xuat` trả cả thẻ LĐ liên kết (một câu "đơn chị Lan tới đâu" ra cả chuỗi) thay vì công cụ mới; màn `/du-an` trong kho; `docs/huong-dan/du-an-dieu-phoi.md` (việc hằng ngày của người điều phối) |

**Không làm:** bảng / pipeline Dự án riêng; Kanban dự án; dời Giao việc, Sự kiện, Lịch lắp (chỉ đặt link trong menu Dự án); app di động.

**Đã làm (28/11/2026, migration 265–266, áp dev):**
- D1: `ds_phat_sinh(p_cong_ty, p_module default null)` — không module = mọi module + thẻ liên kết 4 cấp ở công ty khác, quyền từng thẻ, thẻ gốc chỉ lộ khi xem được;
  phân hệ **Dự án** (`lib/phanHe.js`, hiện khi có CRM / Sản xuất / Lắp đặt), trang `/du-an/phat-sinh` (chế độ `du_an` của QuanLyPhatSinh: chip module, công ty, deal gốc,
  lọc Module, tạo phát sinh chọn module → thẻ), `/modules/crm/phat-sinh` chuyển hướng; công cụ AI / MCP `phat_sinh_du_an`; kho hướng dẫn + bộ kiểm.
- D2: `ds_du_an(p_cong_ty)` — deal không huỷ có thẻ liên kết + chuỗi thẻ (tóm tắt theo quy tắc Hành trình) + phát sinh mở + đang chạy / trễ; trang **Tổng quan dự án** `/du-an`
  (`pages/DuAnTongQuan.jsx`, dùng lại `TheNho` / `CHANG` của KhoiHanhTrinh); công cụ AI / MCP `du_an` (thay vì mở rộng `the_san_xuat`); `docs/huong-dan/du-an-dieu-phoi.md`.
- Bỏ `ChonKy` ở Tổng quan dự án: danh sách mặc định là dự án đang chạy, có lọc "gồm đã xong" — đủ dùng, kỳ báo cáo làm sau nếu cần.
- Thu mua – Kho (264) là phân hệ riêng, không nằm trong menu Dự án; Kế toán vẫn "sắp có".

## 4. Chia phiên

| Đợt | Migration | Phiên | Điểm chạm |
|---|---|---|---|
| D1 | 265 | một phiên | `lib/phanHe.js`, `pages/QuanLyPhatSinh.jsx`, `App.jsx`, `database/265_*.sql` + rollback + test, `ai/congCu.js`, `kien-thuc/huong-dan.json` |
| D2 | 266 | một phiên, sau D1 | `pages/DuAnTongQuan.jsx` (mới), `database/266_*.sql`, `ai/congCu.js`, `docs/huong-dan/` |

Mỗi phiên xong: test SQL + backend (gồm test quyền), `aiHuongDan` xanh, thử trên dev bằng **hai tài khoản** (công ty bán có quyền xem thẻ xưởng / không có), commit; không push. Tránh đụng `database/264_*` đang soạn.

## 5. Cần anh quyết

| # | Câu hỏi | Mặc định nếu chưa trả lời |
|---|---|---|
| Q-D1 | **Giao việc** CRM (255) có đi theo sang Dự án và gom mọi module không? | Chưa — để ở CRM; làm sau nếu điều phối cần |
| Q-D2 | Sản xuất, Lắp đặt còn là phân hệ riêng hay **chỉ** nằm trong Dự án? | Giữ cả hai: xưởng / đội lắp là công ty khác, chỉ thấy phân hệ của mình |
| Q-D3 | Người công ty bán xem **phát sinh trên thẻ xưởng** (công ty khác) không? | Chỉ khi được cấp `san_xuat.xem` / `ldvc.xem` ở công ty xưởng (như hiện nay); không mở qua tóm tắt |
| Q-D4 | Tên phân hệ: "Dự án", "ERP" hay "Điều hành"? | "Dự án" |

## 6. Một câu tóm

Dự án không phải bảng mới mà là **deal gốc + chuỗi thẻ liên kết**; phân hệ Dự án là thanh bên tổng của ERP, việc đầu tiên đặt vào đó là **Quản lý phát sinh toàn chuỗi** (một RPC mở rộng, một chế độ trang, một mục menu), rồi tới **Tổng quan dự án** nhìn mọi deal đang chạy qua ba cột CRM → SX → LĐ.
