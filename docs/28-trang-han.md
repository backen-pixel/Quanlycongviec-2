# 28 — Trang Hạn của phần Dự án (`/du-an/han`)

Một trang, ba tab, cho công ty đang chọn. Đơn giản, ít nút. Chỉ thẻ CRM / Sản xuất / Lắp đặt mình xem được; không có tiền.
Quyền như cũ, không nới: hàm SQL lọc từng thẻ bằng `co_quyen_ban_ghi(thẻ, 'xem')`; duyệt đề nghị vẫn đi qua `duyet_de_nghi_doi_han` (415).

## 1. Màn Stitch (02/12)

Dự án Stitch **"QLCV2 · Dự án"** `7685479773920170069`, design system `assets/7108408844541908259`.

| Màn | Mã màn Stitch | Ghi chú |
|---|---|---|
| Hạn — Sắp tới | `6740aaee1099470d8c27121619ffed28` | Đúng mô tả. Lọc phần + Của tôi Stitch vẽ thành chip trên trang; code đưa vào nút Bộ lọc (`HopLoc`, docs/05 mục 9). |
| Hạn — Đề nghị đổi hạn | (không lấy được mã) | Lần sinh đầu hết giờ chờ; lần hai (Flash-Lite) báo đã đưa lên canvas nhưng không trả mã màn, `list_screens` trả rỗng. Mở dự án Stitch để xem. |
| Hạn — Lịch sử gia hạn | `0fc97da4a3d34431b227d6de92a7b824` | Đúng mô tả. Stitch thêm ô tìm kiếm và phân trang: code bỏ (tối đa 1.000 dòng, lọc qua ô đếm và Bộ lọc). |

Bản gốc ở Stitch, chưa chép ảnh / HTML vào repo.

## 2. Ba tab

| Tab | Nguồn | Làm được gì |
|---|---|---|
| **Sắp tới** | `ds_han_sap_toi(cong_ty, sap)` (445) | Mốc chia Quá hạn · Hôm nay · 7 (hoặc 30) ngày tới: hạn thẻ đang mở, ngày lấy hàng và ngày lắp của thẻ Lắp đặt đang mở, hạn chốt của khách chưa chốt (417). Bộ lọc: phần, Của tôi (mình phụ trách / cùng làm). Bấm tên mở thẻ. Không nút trên dòng. |
| **Đề nghị đổi hạn** | `ds_de_nghi_doi_han()` (415) + `ds_de_nghi_toi_gui()` (445) | Chờ tôi duyệt: dùng lại khối của chuông (`DeNghiHanCho`) — Đồng ý, dời ngày lắp thì xem trước ảnh hưởng, Từ chối bắt lý do. Tôi đã gửi: đang chờ, đã duyệt, bị từ chối kèm câu trả lời (30 ngày). |
| **Lịch sử gia hạn** | `lich_su_gia_han(cong_ty, ngay)` (445) đọc `nhat_ky` | Mỗi lần đổi hạn có lý do: "Gia hạn / Kéo sớm hạn / Bỏ hạn" (405) trên thẻ, "Dời ngày lắp / Lắp sớm hơn / Bỏ ngày lắp" (416) trên deal — thẻ con ăn theo ngày lắp không đếm lại. Cột: lúc, thẻ, loại, từ → sang (± ngày), bên gây trễ, người đổi, lý do. Ô đếm Khách / Nội bộ / Bên thứ ba / Không ghi: số lần và số ngày bị dời (chỉ lần làm hạn muộn đi), thanh tỉ lệ; bấm ô để lọc. Khoảng 30 / 90 ngày / 1 năm. |

Tách lý do và đếm theo bên: `frontend/src/lib/hanDuAn.js` (test `hanDuAn.test.js`).

## 3. Mã

- SQL: `database/445_trang_han.sql` (+ `_rollback`, test `database/tests/445_trang_han.test.sql`, chéo công ty). Không bảng mới, không thay thân hàm cũ.
- API: `GET /api/han/sap-toi`, `/api/han/de-nghi/toi-gui`, `/api/han/lich-su` (`backend/src/routes/hanThe.js`).
- Màn: `frontend/src/pages/DuAnHan.jsx`, `frontend/src/components/duAn/han/*`. Menu: Dự án → Hạn (`phanHe.js`).

## 4. Chưa làm

- Gộp nhiều công ty trong một lần xem (như các trang Dự án khác: theo công ty đang chọn).
- Từ chối đề nghị vẫn hỏi lý do bằng hộp nhắc của trình duyệt (như chuông), chưa là ô nhập trên dòng như bản Stitch.
