# 16 — Đối chiếu CRM QLCV1 ↔ QLCV2 và đợt cải tiến

Lập 25/11/2026 sau khi gộp đủ docs/14 (migration 060–170). Ba phiên đọc mã đối chiếu từng chức năng người dùng thấy được ở QLCV1 (`C:\Projects\Quanlycongviec`) với QLCV2 nhánh `viec/pkmax-bit`.

## Kết luận

Đường chính đã đủ và nhiều chỗ gọn hơn QLCV1: một thẻ đi ba pipeline, quyền và logic nằm trong SQL (RLS, `chuyen_buoc`, `kiem_quyen_tien`), không chia hai nơi frontend/backend; chăm sóc sau bán lưu từng lần; KPI ghi điểm ngay bằng trigger, không cần chạy đêm.

Chỗ hở gom thành sáu nhóm:

1. **Cổng chặn giai đoạn:** chưa chặn chuyển khi còn việc bắt buộc; lý do thua chỉ là `window.prompt`, nằm trong nhật ký, không lọc/báo cáo được.
2. **Nhắc và thông báo:** chưa tự nhắc hạn thẻ, hạn việc, chăm sóc khách; giao việc và bình luận chưa gửi thông báo; chưa @nhắc tên.
3. **Chứng từ:** giao diện không cho đặt hạn và ghi chú (nên "Quá hạn" công nợ luôn 0); thiếu chiết khấu tổng, điều khoản, diễn giải dòng; tờ in thiếu MST khách, tiền bằng chữ; không xoá được báo giá nháp; chọn hàng không có ô tìm.
4. **Khách hàng:** hồ sơ chưa có chứng từ, doanh thu, công nợ; thiếu MST; chưa tạo thẻ từ khách.
5. **Danh sách / Kanban:** chưa chọn cột, chưa xuất file, chưa có "số ngày ở giai đoạn"; Kanban tải cả thẻ đã đóng; chưa báo trùng khi tạo thẻ.
6. **Báo cáo:** chỉ tab Tổng hợp xuất CSV; kỳ thiếu Hôm nay / Tuần / Năm và mất khi đổi trang; bảng tổ chức chưa drill; KPI chưa khoá kỳ, chưa xem sổ điểm trên thẻ; chưa có màn "Việc của tôi".

**Lỗi phát hiện khi đối chiếu:** thẻ Thắng → mở lại → Thắng lần nữa bị cộng điểm KPI "chốt" lần hai (chống trùng theo dòng nhật ký, không theo thẻ). Đã kiểm trên DB dev.

## Đợt cải tiến (làm ngay)

| Nhánh | Việc | Migration |
|---|---|---|
| I. Luồng thẻ | Việc "chặn giai đoạn" kiểm trong `chuyen_buoc`; danh mục lý do thua + cột `ly_do_ket_thuc`, hộp thoại thay `prompt`; hỏi khi kéo lùi; KPI chốt/thua một lần mỗi thẻ; hiện ghi chú việc | 180–184 |
| II. Nhắc & thông báo | Tự nhắc hạn thẻ / việc / chăm sóc qua thợ chạy nền, không gửi trùng; nút Nhắc ở Theo dõi; thông báo khi giao việc, đổi phụ trách; @nhắc tên trong bình luận thẻ; trang Việc của tôi | 185–189 |
| III. Chứng từ & khách | Hạn + ghi chú khi lập/chuyển; chiết khấu tổng, điều khoản, diễn giải dòng; tờ in đủ; MST khách; hồ sơ khách có chứng từ + công nợ, nút tạo thẻ; báo giá hết hạn; xoá báo giá nháp; ô tìm hàng; khối Chứng từ tự làm mới sau phát sinh | 190–194 |
| IV. Danh sách & Kanban | Chọn cột, xuất CSV, cột số ngày ở giai đoạn và lý do kết thúc; Kanban không tải thẻ đã đóng; báo trùng khi tạo thẻ | 195–199 |
| V. Báo cáo & KPI | Kỳ có sẵn thêm Hôm nay / Tuần / Năm, giữ kỳ trên URL; xuất CSV mọi tab; drill bảng tổ chức; so với kỳ trước; khoá kỳ KPI; sổ điểm KPI trên thẻ | 200–204 |

## Trạng thái 25/11/2026 — đã gộp vào `viec/pkmax-bit`, đã áp DB dev

Migration 180–183, 185–189, 190–192, 195, 200–202 (184, 193–194, 196–199, 203–204 bỏ trống). 48/48 test SQL từ 046 đạt, backend 126/126, build xanh, đã mở trên trình duyệt (Kanban, Danh sách, chi tiết thẻ, tờ in hoá đơn, Khách hàng, KPI, Theo dõi, Việc của tôi, Cài đặt Lý do thua; 375px không tràn ngang).

| Nhánh | Còn hở |
|---|---|
| I | đường tự chuyển sang 'thang' không qua `chuyen_buoc` (037/110) không kiểm việc chặn; cột tự chuyển pipeline chỉ kiểm bước đầu; HST tạo sau 181 chưa có lý do mẫu; hỏi kéo lùi dùng `window.confirm` |
| II | nhắc hạn gọi 5 phút một lần, mỗi mốc nhắc một lần (không nhắc lại hằng ngày); phân công hàng loạt gửi mỗi thẻ một thông báo; `nv_xem_ban_ghi` chép luật `pham_vi_ban_ghi` — sửa hàm kia phải sửa cả hàm này; tích xong ở Việc của tôi cần quyền sửa thẻ |
| III | xoá báo giá nháp số lớn nhất thì số đó có thể dùng lại; ghi chú / điều khoản để trống khi chuyển thì giữ của chứng từ gốc; hoá đơn từ phát sinh không có chiết khấu tổng |
| IV | báo trùng chỉ so trên thẻ đang tải của module; tab Khách vẫn tải mọi thẻ khách; SĐT trong CSV mở bằng Excel có thể mất số 0 |
| V | "kỳ trước" = cùng số ngày lùi lại, không phải tháng lịch; tab đang mở của Báo cáo chưa nằm trên URL |

## Để sau — cần quyết định

- **Quy cách, kích thước, giá vốn trên dòng hàng** (báo giá tủ bếp): cần anh Hùng chọn phạm vi.
- **Sửa chứng từ sau khi lập:** QLCV2 coi chứng từ là bản chụp (báo giá sửa = phiên bản mới). Muốn sửa đơn/hoá đơn thì phải chọn cách ghi vết.
- **Chọn xưởng khi tạo thẻ Sản xuất**, loại lead → xưởng mặc định: phụ thuộc module Sản xuất.
- Việc tuần tự, giao việc theo lịch lặp, chia lead xoay vòng, tệp theo việc + bằng chứng hoàn thành, tải zip.
- Chat nội bộ của thẻ, ghi âm cuộc gọi, PDF máy chủ, MISA, nhập Excel báo giá / kế hoạch, Gantt kế hoạch tuần, thông báo Zalo ZNS.
- Chuyển thẻ sang công ty khác (ngoài Marketing chung), gộp thẻ trùng.
