# 10 — Kiến trúc khung module

Lập 18/11/2026. Tài liệu này chỉ mô tả **kiến trúc**. Quy tắc chi tiết (kiểm dữ liệu, giới hạn, quyền từng thao tác, test) để sau.
Đợt A đã chốt; mã viết sau khi gộp PR #2.

## Ý chính

Một module = **định nghĩa** (cấu hình) + **thẻ** (`ban_ghi`, dùng chung) + **các khối chức năng** gắn vào thẻ.
Mỗi khối chỉ có **một bảng dùng chung cho mọi module**. Module chỉ chọn bật khối nào. Đây là chỗ khác với QLCV1: ở đó mỗi module
một bộ bảng riêng (khoảng 7 bảng bình luận, 6 bảng pipeline).

## Ba tầng

| Tầng | Gồm | Ghi chú |
|---|---|---|
| **1. Định nghĩa module** | `module`, `module_buoc` (đã có) · `module_truong` · `module.chuc_nang` · cấu hình riêng của từng khối (`module_checklist_mau`, `module_nhan`) | Quản trị HST cấu hình trên màn hình, không cần migration |
| **2. Thẻ** | `ban_ghi` (đã có) + cột `truong` (jsonb) chứa giá trị các trường tự thêm | Mọi module dùng chung một bảng |
| **3. Khối chức năng** | Mỗi khối là một bảng con gắn `ban_ghi_id` | Bật hoặc tắt theo `module.chuc_nang` |

## Các khối

| Khối | Bảng | Trạng thái |
|---|---|---|
| Bình luận | `ban_ghi_binh_luan` | Đã có |
| Người tham gia | `ban_ghi_nguoi` | Đã có |
| Tiền | `ban_ghi_nhay_cam` | Đã có |
| Liên kết sang module khác | `ban_ghi_lien_ket` | Đã có |
| Lịch sử | `nhat_ky` | Đã có |
| **Tệp đính kèm** | `ban_ghi_tep` + bucket `ban_ghi` | Đợt A |
| **Checklist** | `ban_ghi_checklist` ← `module_checklist_mau` (mẫu theo giai đoạn) | Đợt A |
| **Nhãn** | `ban_ghi_nhan` ← `module_nhan` | Đợt A |
| Đối tác | `doi_tac`, `ban_ghi.doi_tac_id` | **Đưa lên trước** cùng tầng 1, vì module Marketing cần (docs/11) |
| Hội thoại khách | `kh_hoi_thoai`, `kh_tin_nhan` | Cùng Marketing (docs/11) |
| Dòng hàng | `ban_ghi_dong` ← `hang_hoa` | Đợt B |
| Phát sinh | `phat_sinh` | Chặng 1–2 ERP |

## Một khối gồm bốn phần

Thêm một khối mới thì làm đủ bốn phần sau, không đụng tới các module khác:

1. **Bảng con** gắn `ban_ghi_id`, xoá thẻ thì xoá theo (cascade).
2. **Quyền** đi theo quyền của thẻ (`co_quyen_ban_ghi`), không tạo hệ quyền riêng.
3. **Một khoá** trong `module.chuc_nang` để bật hoặc tắt.
4. **Một component giao diện** (`Khoi…`). `ChiTietBanGhi` chỉ ghép những khối đang bật.

Khối nào cần cấu hình theo module (mẫu checklist, bộ nhãn) thì có thêm một bảng `module_<khối>` ở tầng 1.

## Giao diện

| Màn | Vai trò |
|---|---|
| `SuaModule` (trang Quy trình) | Cấu hình tầng 1: giai đoạn, trường, khối bật, cấu hình từng khối |
| `ModulePage` (Kanban / Danh sách / Hoạt động) | Như hiện nay, cộng thêm phần tóm tắt của khối (nhãn, checklist x/y, trường hiện trên thẻ) |
| `ChiTietBanGhi` | Trường + các component khối đang bật |

## Những phần dùng chung, không cần sửa theo từng module

- **Luồng** (canvas, trigger, hàng đợi) chạy trên `ban_ghi`, nên module mới dùng được luồng ngay.
- **Quyền 6 cấp** theo mã `<module>.xem`, `.sua`…, sinh ra khi tạo module.
- **AI / MCP** đọc qua `chi_tiet_ban_ghi`, nên có thêm khối thì AI đọc được thêm khối đó.

## Thứ tự

- **Trước tiên (cho Marketing, docs/11):** tầng 1 (`chuc_nang`) + khối đối tác.
- **Đợt A:** `module_truong` và ba khối tệp, checklist, nhãn, làm song song hoặc ngay sau.
- **Đợt B:** dòng hàng.
- **Đợt C:** các khối và quy tắc nâng cao (bắt buộc bằng chứng khi chuyển giai đoạn, xuất Excel, ghim, thùng rác).
