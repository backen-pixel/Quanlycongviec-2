# 27 — Thông báo theo dự án

Cập nhật 02/12/2026. Trạng thái: **[đề xuất]** — đã code trên nhánh phiên, chưa gộp, chưa áp CSDL nào.

## 1. Việc gì

Ở trang Dự án, góc phải đầu trang có một nút chuông riêng cho dự án:

- **Tổng quan dự án** (`/du-an`): thông báo của mình gom theo từng dự án, ví dụ "Nhà anh Minh – Q7 · 3 thông báo · Gấp 1".
  Bấm một dự án thì mở các tin chưa đọc của dự án đó. Mỗi nhóm có nút **Đã đọc**.
- **Chi tiết dự án** (`/du-an/:deal`): chỉ tin của dự án đó, danh sách phẳng, nút **Đã đọc tất cả**.
- Nút chuông có số tin chưa đọc và **chấm đỏ** khi có tin gấp.
- Chuông chung (`ChuongThongBao`, thanh đầu trang) giữ nguyên.

## 2. Thiết kế Stitch

Project "QLCV2 · Dự án" `7685479773920170069`, design system `assets/7108408844541908259`.

| Màn | Screen id |
|---|---|
| Tổng quan dự án — panel thông báo gom theo dự án | `5c0f82d67f2d4ff4a3b8189776f9f5bc` |
| Chi tiết dự án — panel thông báo của một dự án | `18f322531db14fbca11fd9d7db6baa28` |

Khác với bản Stitch (giữ ít nút): bỏ nút "Đọc tất cả" ở đầu panel tổng quan và dòng "Xem tất cả thông báo" ở chân
(đã có chuông chung); không có nền mờ phía sau panel.

## 3. Máy chủ (migration 440)

- `thong_bao.gap boolean` — cờ "Gấp". Trigger `dat_gap` (BEFORE INSERT) đặt theo nội dung tin.
  **Không sửa `gui_thong_bao`**, không sửa nơi gọi nào.
- `thong_bao_du_an(p_deal)` — chỉ tin của người gọi (`toi()`), tối đa 300 tin mới nhất, gom theo deal gốc (`the_deal_goc`).
  Mỗi nhóm: `deal_id`, `ten`, `chua_doc`, `gap` (số tin gấp chưa đọc), `tin[]`. Nhóm có gấp lên trước, nhóm "Khác" luôn cuối.
  Có `p_deal` thì chỉ nhóm đó.
- `danh_dau_thong_bao_du_an(p_deal)` — đánh dấu đã đọc cả nhóm của mình (`null` = nhóm Khác).
- API: `GET /api/luong/thong-bao/du-an[?deal=]`, `POST /api/luong/thong-bao/du-an/da-doc { deal }`.

### Quy tắc "Gấp"

Tin gấp khi nội dung có (so chữ, phân biệt hoa thường):

| Mẫu | Tin |
|---|---|
| `quá hạn` | thẻ / việc quá hạn, khách chưa chốt quá hạn, leo thang "Báo quản lý", Nhắc khi thẻ đã quá hạn |
| `đề nghị đổi hạn ` / `đề nghị dời ngày lắp ` (chữ "đ" thường) | đề nghị đang **chờ duyệt**. Tin trả lời "Đề nghị …: đã duyệt / bị từ chối" (chữ "Đ" hoa) không gấp |
| đầu tin `Ngày lắp của … đổi:` | đổi ngày lắp |
| `bị chặn` / `đang chặn` | việc bị chặn (chưa có nơi gửi; để sẵn) |

Muốn ép một tin gấp: insert thẳng `gap = true` (trigger chỉ bật, không tắt). Tin có trước 440: không gấp.
Rủi ro: ai đổi chữ của tin nhắc thì cờ gấp có thể mất — test `440_thong_bao_du_an.test.sql` giữ các mẫu trên.

### Quyền

- Chỉ tin của chính mình (lọc `nhan_vien_id = toi()` + RLS bảng `thong_bao`).
- Tên dự án chỉ hiện khi mình xem được deal (`co_quyen_ban_ghi(deal, 'xem')`). Không xem được → tin vào nhóm "Khác", không lộ tên deal.
- `nhom_thong_bao`, hàm trigger: client không gọi được. Hai hàm đọc / đánh dấu: chỉ `authenticated`.

## 4. Chưa làm

- Phân trang quá 300 tin mới nhất.
- Đẩy cờ `gap` qua realtime (chuông tự tải lại khi có tin mới nên chưa cần).
- Tin gửi trước 440 không được đặt lại cờ gấp.
