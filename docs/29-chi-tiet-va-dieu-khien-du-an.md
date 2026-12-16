# 29 — Chi tiết dự án gọn lại + bảng điều khiển một dự án

Trạng thái: **[đề xuất]**, chờ người duyệt giao diện (CLAUDE.md 2.9 — đang chờ anh chốt là ai). Ngày 02/12/2026.
Màn: `/du-an/:deal` (`frontend/src/pages/DuAnChiTiet.jsx`). Tư tưởng: PM là Sale, deal là nơi điều khiển mọi tiến trình của khách.

## 1. Thiết kế trên Stitch

Dự án Stitch "QLCV2 · Dự án" `7685479773920170069`, design system `assets/7108408844541908259`.

| Màn | Mã màn Stitch | Ghi chú |
|---|---|---|
| M6 Chi tiết dự án — bản gọn (dải Tình trạng, nút Thao tác, 6 tab) | **chưa có mã** | Đã gửi lệnh sinh 02/12; lệnh hết giờ, không trả mã |
| M7 Chi tiết dự án — tab Điều khiển | **chưa có mã** | Như trên |

**Không dùng được công cụ Stitch để lấy mã màn:** `generate_screen_from_text` hết giờ và không trả mã; `list_screens` của dự án trả rỗng,
kể cả các màn cũ M1–M4 đã có mã ở docs/26 mục 5a (`get_screen` các mã cũ vẫn đọc được). Màn có thể đã sinh trên Stitch
(dự án đổi giờ cập nhật sau lệnh), nhưng không lấy được mã. Phiên làm trang Tổng quan dự án gặp đúng lỗi này (docs/30).
Vì vậy phần code làm theo `docs/05-quy-tac-giao-dien.md` và khung màn M2 (docs/26). Mở Stitch trên web, tìm hai màn tên
"Chi tiết dự án" sinh chiều 02/12, rồi ghi mã vào bảng trên.

Prompt đã gửi (tóm tắt): M6 — đầu trang 2 nút (Thao tác ▾, chuông), thẻ "Tình trạng" 4 ô (Đang ở đâu, Việc tiếp theo, Ai đang giữ, Có trễ không),
ba ô CRM → Sản xuất → Lắp đặt, 6 tab. M7 — lưới khối có nút "Xem ›": 5 giai đoạn × 3 phần; Mốc hạn; Việc theo thẻ; Phát sinh; Vật tư; Tiền;
Đề nghị đổi hạn; Lịch sử gia hạn; Sổ quyết định – rủi ro; Nhật ký gần đây. KHÔNG biểu đồ tròn / cột, avatar, AI, ảnh minh hoạ.

## 2. Đã làm trong ứng dụng

### 2.1 Đầu trang
- **Một nút "Thao tác"** (menu): Giao việc trên deal, Gia hạn deal (hai mục này chỉ khi sửa được deal — `quyen_du_an` 422), Kế hoạch SX & VC/LĐ
  (khi deal cho lập kế hoạch), Làm mới. Thay hàng nút "Trên deal" + nút Làm mới + nút Kế hoạch rải ở hai chỗ.
- **Chỗ chuông thông báo:** phần tử cuối trong `<DauTrang>`, ngay dưới chú thích "Chỗ đặt nút chuông thông báo theo dự án".
  Phiên thông báo (440) chèn `<ChuongDuAn deal={deal} />` vào đúng chỗ đó (nhánh của phiên đó đặt sau nút Kế hoạch SX — nút này đã vào menu, gộp thì đặt ở chú thích).
- **Dải "Tình trạng"** (`TinhTrang.jsx`, số ở `lib/dieuKhienDuAn.js`):
  | Ô | Trả lời | Cách tính |
  |---|---|---|
  | Đang ở đâu | chặng + đơn vị + cột, % hoàn thành 7 chặng | `duBaoDuAn`, `chang7ChiTiet` (cùng luật danh sách) |
  | Việc tiếp theo | tên việc, người làm, hạn, thẻ | việc chưa xong: đang chặn → quá hạn → hạn gần. Thẻ đang giữ chỉ có tóm tắt và không thấy việc → "Cần quyền ở …" |
  | Ai đang giữ | phụ trách thẻ đang giữ dự án | thẻ mở của chặng hiện tại; chặng Lắp đặt chưa có thẻ lắp → deal (Sale) |
  | Có trễ không | Đúng tiến độ / Nguy cơ / Trễ N ngày | `NhanDuBao`, hạn đang chạy |

### 2.2 Gom tab: 10 → 6
| Tab mới | Gồm tab cũ |
|---|---|
| Tổng quan | Tổng quan (bỏ 4 ô đếm — đã có ở dải Tình trạng và tab Điều khiển) |
| **Điều khiển** | mới |
| Công việc | Công việc + Phát sinh |
| Tiến độ | Tiến độ |
| Vật tư – Tiền (chỉ "Vật tư" khi không xem được deal) | Vật tư – Mua hàng + Tiền |
| Hồ sơ | Quyết định – Rủi ro + Nhật ký + Thành viên + Tài liệu |

Đường cũ `?tab=phat_sinh|tien|tai_lieu|thanh_vien|nhat_ky|so` tự sang tab gộp.
**Phương án giữ như cũ:** đổi mảng `TAB` trong `DuAnChiTiet.jsx` về 10 mục; các tab cũ giữ nguyên, tab gộp chỉ xếp chúng theo chiều dọc (`TabGop.jsx`).

### 2.3 Tab Điều khiển (`TabDieuKhien.jsx`, `KhoiDieuKhien.jsx`)
Mỗi khối có nút "Xem →" sang tab chi tiết.

| Khối | Nguồn | Quyền |
|---|---|---|
| 5 giai đoạn × từng phần | `giai_doan_du_an` (403) | thẻ tóm tắt vẫn biết giai đoạn, không thấy cột |
| Mốc hạn: hạn chốt khách, ngày hoàn thiện, ngày lấy hàng, ngày lắp + độ trễ | `ds_han_chot_khach` (417), `tom_tat_the` | hạn chốt khách chỉ người xem deal, khác thì "Cần quyền" |
| Việc theo từng thẻ: xong / tổng, chặn, quá hạn | `chi_tiet_du_an.viec` | thẻ tóm tắt: "Cần quyền ở <công ty>" |
| Phát sinh: đang mở, có phí (đếm, không tiền), ảnh hưởng hạn | `chi_tiet_du_an.phat_sinh` + `dieu_khien_du_an.ps_han` (450) | chỉ thẻ xem đủ; có dòng "chưa tính thẻ … cần quyền ở …" |
| Vật tư: chờ mua, đã đặt, đã về | `GET /ban-ghi/:id/vat-tu` từng thẻ Sản xuất mở được (264) | như trên |
| Tiền: doanh thu, đã thu, còn phải thu | `tien_du_an` (286) | không có quyền xem tiền (403) → **không hiện khối** |
| Đề nghị đổi hạn đang chờ | `dieu_khien_du_an.de_nghi` (450) | xem mục 3 |
| Lịch sử đổi hạn + bên gây trễ | `chi_tiet_du_an.lich_su` (lý do 405 "Gia hạn (khách): …") | 200 dòng nhật ký mới nhất của thẻ xem đủ |
| Sổ quyết định – rủi ro (3 dòng mới) | `ds_nhat_ky_du_an` (422) | chỉ người xem deal |
| Nhật ký gần đây (5 dòng) | `chi_tiet_du_an.lich_su` | thẻ xem đủ |

## 3. Migration 450 — `dieu_khien_du_an(p_deal)` (chỉ đọc)
- Gọi `chi_tiet_du_an` để lấy đúng quyền + chuỗi thẻ (không quyền thì cùng câu lỗi). Không sửa hàm nào, không đụng 5 hàm chung.
- `de_nghi`: đề nghị đổi hạn **đang chờ** trên deal và thẻ của chuỗi, chỉ dòng mình xem đủ thẻ bị đổi, hoặc xem đủ thẻ phía người gửi, hoặc chính mình gửi.
  Lý do cần: `ds_de_nghi_doi_han` (415) chỉ trả đề nghị **chờ mình duyệt**, Sale không thấy đề nghị mình đã gửi cho xưởng.
- `ps_han`: số ngày ảnh hưởng hạn (425) của sổ phát sinh trên thẻ xem đủ. Không có tiền.
- SIẾT hay NỚI: **không nới** — chỉ gom dữ liệu người gọi đã thấy được qua 415 / 425 / 285. Test chéo công ty: `database/tests/450_dieu_khien_du_an.test.sql`
  (Sale, quản đốc xưởng, đội lắp A trong chuỗi không thấy đề nghị trên thẻ xưởng, đội lắp B ngoài chuỗi bị chặn).
- Hoàn tác: `450_dieu_khien_du_an_rollback.sql`. Số 451–454 để trống.

## 4. Chưa làm
- Mã màn Stitch (mục 1).
- Chưa chạy trên giao diện thật (cần CSDL có 450; không áp lên CSDL nào).
- Chưa có nút duyệt / từ chối đề nghị đổi hạn ngay trong tab Điều khiển (duyệt ở chuông thông báo như cũ).
- Ngày hoàn thiện vẫn là lắp − 2 khi xưởng tự xếp ngày khác (shortcut cũ của `duBaoDuAn`: `chi_tiet_du_an` chưa trả `ngay_xong_kh`).
- Bản điện thoại riêng (M2-ĐT): dùng bố cục co giãn chung, chưa làm thanh nút trượt ngang.
