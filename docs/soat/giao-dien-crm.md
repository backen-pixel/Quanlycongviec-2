# Soát giao diện nhóm màn CRM — 18/12/2026

Chỉ kiểm và báo, chưa sửa mã. Phiên kiểm: Claude Code (một trong 5 phiên song song).

**Cách kiểm.** Chrome thật của người dùng (đã đăng nhập), công ty "Nhôm Kính Phúc Đạt", giao diện http://localhost:5174.
Đo ở 375 / 768 / 1280px bằng khung iframe cùng nguồn (không đổi cỡ cửa sổ chung). Mỗi màn: đo cuộn ngang, phần tử tràn,
vùng chạm, mở rồi đóng hộp thoại / menu / tab / bộ lọc. Không bấm Lưu, Tạo, Chuyển, Xoá; không kéo thả.
Thẻ chi tiết kiểm trên một thẻ thử "[THỬ-…]". Báo cáo không chép tên, SĐT, địa chỉ khách.

**Giới hạn.** iframe không giả lập cảm ứng (`pointer: coarse`): lớp `cham-rong`, nút "Chuyển sang…", "Đổi ngày…" chỉ kiểm bằng đọc mã.
Không đọc được console bên trong iframe; lỗi API đọc qua `performance` (mã trạng thái). Chưa kiểm: kiểu xem Lịch (công ty này
không bật), công ty "Bếp Vạn Phú Thành" và "Hucabi", `/modules/crm/changes` (chuyển sang `/projects/changes`, thuộc nhóm Dự án).

## Bảng lỗi

| # | Màn | Khổ | Lỗi | Mức | `file:dòng` | Cách sửa đề xuất |
|---|---|---|---|---|---|---|
| 1 | Thẻ chi tiết, khối Khách hàng | mọi khổ | API `GET /api/ban-ghi/:id/khach` trả 500 ở 11/12 thẻ thử. Khối hiện "Lỗi máy chủ", ngay dưới lại hiện "Chưa gắn khách" + nút "Gắn khách", mời gắn khách khác cho thẻ đã có khách. | Nặng | `backend/src/routes/banGhi.js:714`; `frontend/src/components/module/KhoiKhach.jsx:32` | Xem log backend (nghi CSDL dev thiếu cột của 580/584, hoặc lỗi nhúng `doi_tac_kenh`). Ở giao diện: lỗi thì không đặt `k = null`; ẩn "Gắn khách", hiện nút "Thử lại". |
| 2 | `/modules/crm` Tổng quan | 375 | Hai khối "Theo người phụ trách" và "Cần xử lý ngay" rộng 462px trong vùng 360px. Vùng chính cuộn ngang, cắt bảng. | Nặng | `components/module/TongQuan.jsx:179` (bảng `min-w-[420px]` dòng 183) | Lưới chưa có cột nên tự giãn theo bảng. Thêm `grid-cols-1` (hoặc `min-w-0` cho hai khối). |
| 3 | `/modules/crm/customers/:id` | 375 | Cả trang tràn ngang 602px / 360px. | Nặng | `pages/KhachHang.jsx:253` | Cùng lỗi lưới: thêm `grid-cols-1`. Cùng mẫu ở `kpi/Scorecard.jsx:55`, `HoSoNhanVien.jsx:198`, `CauHinhCongTy.jsx:162` — nên soát luôn. |
| 4 | `/modules/crm` hàng tiêu đề | 768–880px và 1030–1130px | Nút "Tạo thẻ" đè lên tab "Hoạt động", không bấm được tab. | Nặng | `pages/ModulePage.jsx:408` | Khung `min-w-0 flex-1 justify-end` hẹp hơn nút nên nút tràn sang trái. Đổi thành `ml-auto shrink-0` để nút xuống dòng. |
| 5 | Thẻ chi tiết, tab Bình luận | 375 | Ô soạn chỉ rộng 110px vì `pr-14` chừa chỗ cho nút chat, nhưng nút chat nằm dưới thẻ, không thấy. Nút "Thêm" và "Đính kèm tệp" bị nút "Hướng dẫn trang này" che, không bấm được. | Nặng | `components/module/khoi/KhoiBinhLuan.jsx:785` (và 739); `layouts/AppLayout.jsx:84` | Bỏ `pr-14` khi nằm trong thẻ (hoặc `max-md:pr-0`). Xem dòng 6. |
| 6 | Thẻ chi tiết (mọi tab) | 375, 1280 | Nút nổi "Hướng dẫn trang này" (z-45, góc trái dưới) đè nội dung thẻ: 375 che dòng "Giá trị"; 1280 che mục "Hạn chốt của khách" ở cột trái. | Vừa | `layouts/AppLayout.jsx:84` | Đưa nút vào đầu thẻ, hoặc thu thành nút tròn chỉ có biểu tượng; trên điện thoại ẩn khi thẻ mở. |
| 7 | Thẻ chi tiết, đầu thẻ | 375 | Tiêu đề bị ép còn khoảng 110px, xuống 4 dòng, vì nút "Thao tác" và X cùng hàng. Đầu thẻ chiếm gần 1/4 màn. | Vừa | `components/module/ChiTietBanGhi.jsx:478` | Trên màn hẹp, đưa nút "Thao tác" xuống dưới tiêu đề (cạnh nhãn giai đoạn). |
| 8 | Thẻ chi tiết, hàng tab | 768, 1280 | 9–10 tab nằm một hàng, cuộn ngang (1009/720 ở 768; 904/725 ở 1280). "Lịch sử", "Quy trình & KPI" khuất, chữ "Lịch sử (8" bị cắt; trên máy tính bảng thanh cuộn ẩn nên khó biết còn tab. | Vừa | `components/module/ChiTietBanGhi.jsx:710` | Cho xuống dòng ở mọi khổ (`flex-wrap`), hoặc thêm mũi tên / bóng mờ ở mép. |
| 9 | Thẻ chi tiết, thanh "Tiến trình Deal" | 768 | Thanh bước cuộn ngang, bước cuối "Đã ký hợp đồng → Khách hàng" bị cắt. | Nhẹ | `components/module/ChiTietBanGhi.jsx:93` | Cho nhãn bước xuống 2 dòng, thu khoảng cách; hoặc thêm mũi tên mép. |
| 10 | Thẻ chi tiết, menu "Thao tác" (quạt) | 768, 1280 | Esc đóng menu đúng khi tiêu điểm ở trong menu. Nếu tiêu điểm không ở đó (Safari / iPad không đặt tiêu điểm vào nút khi bấm), một lần Esc đóng luôn cả thẻ (thử bằng JS: menu đóng, thẻ cũng đóng). | Vừa | `components/module/ChiTietBanGhi.jsx:360` (nghe Esc ở `window`), `:182` | Ở dòng 360 bỏ qua Esc khi menu hoặc hộp con đang mở (dùng cờ / `e.defaultPrevented`). Bản điện thoại (tấm trượt) đúng: bấm nền đóng menu, thẻ còn mở; mục cao 48px. |
| 11 | `/modules/crm/events` Sự kiện | 375 | Trang tràn ngang 400/360: nhóm lọc khối và 5 tab kiểu xem không xuống dòng. Dùng emoji 🌐 📌 💼 làm biểu tượng (trái docs/05 mục 14). | Vừa | `pages/LichHen.jsx:175`, `:176`, `:183` | `flex-wrap` hoặc `overflow-x-auto max-w-full` cho hai nhóm; thay emoji bằng biểu tượng lucide. File 726 dòng (> 400). |
| 12 | `/modules/crm/reports` Báo cáo | 375 | Trang tràn ngang 739/360 (đo lại sau khi tải xong vẫn vậy): hàng chọn kỳ (Hôm nay… Tuỳ chỉnh) không co lại. | Vừa | `components/module/ChonKy.jsx:52`; `components/HuyHieu.jsx:53` (khung nút của `DauTrang`) | Thêm `min-w-0 max-w-full` cho khung nút của `DauTrang` và nhóm `ChonKy` để thanh kỳ cuộn trong khung. |
| 13 | `/modules/crm/settings` | 375 | 11 tab, chỉ thấy khoảng 3. Thanh cuộn bị ẩn (`an-thanh-cuon`) nên không biết còn 8 tab. | Vừa | `pages/ModuleCaiDat.jsx:50` | Trên màn hẹp cho xuống dòng, hoặc đổi thành ô chọn. |
| 14 | `/modules/crm` Danh sách | 768, 1280 | Bảng 12 cột rộng 1685px. Cột chọn + "Tên thẻ" không dính trái (docs/05 mục 11), cuộn sang phải là mất tên thẻ. | Vừa | `pages/ModulePage.jsx:578–580` | `sticky left-0 bg-white` cho 2 cột đầu (cả `th` và `td`). |
| 15 | Báo giá / Đơn hàng / Hoá đơn / Công nợ | 375 | Bảng `min-w-[760px]` cuộn ngang, không có dạng thẻ như màn Khách hàng. Mã chứng từ (BG-…) là liên kết cao 16px. Thanh loại chứng từ cũng cuộn (336/313). | Vừa | `pages/ChungTuDs.jsx:66` và bảng trong file | Thêm danh sách thẻ `md:hidden` như `KhachHang.jsx`; nới vùng chạm mã chứng từ. |
| 16 | Bộ lọc (`HopLoc`) | 375 | Hộp mở ngay dưới nút (đỉnh khoảng 370px), cao tới 420px ở tab "Phạm vi" / "Thẻ". `max-h` tính theo `100vh`, chưa trừ vị trí đỉnh. Máy thấp (iPhone SE 667px) thì đáy hộp và nút "Xong" ra ngoài màn. | Vừa | `components/HopLoc.jsx:21`, `:69` | Trên điện thoại cho thành tấm trượt từ đáy, hoặc `max-height = innerHeight − y − 8`. Đã thử: Esc và nút X đóng được; bấm nền không đóng (đúng thiết kế "không che trang"); hộp không có `aria-modal` (đúng vì không chặn trang). |
| 17 | Kanban, thẻ ở máy tính bảng | 768 (cảm ứng) | Nút "Sửa giá trị" để `opacity-0`, chỉ hiện khi rê chuột: trên cảm ứng vô hình nhưng vẫn bấm trúng. "Ghim lên đầu" chỉ 24px. | Vừa | `components/module/Kanban.jsx:130`, `:183` | `pointer-coarse:opacity-100`; nới vùng chạm khi `pointer-coarse`. Chỉ đọc mã, chưa thử cảm ứng. |
| 18 | `/modules/crm` hàng "Kiểu xem" | 375 (28px), 768+ (32px) | Nút chuyển kiểu xem thấp hơn 40px, không có `cham-rong`. | Nhẹ | `pages/ModulePage.jsx:405` | `max-md:h-10` (không dùng `cham-rong` vì 4 nút sát nhau). |
| 19 | `/modules/crm` Pipeline + Bộ lọc | 375 | Tab Lead / Deal / Khách hàng cao 32px; tab trong Bộ lọc 32px; ô chọn trong Bộ lọc 36px (`!h-9`); nút "Xoá bộ lọc" cao 20px. | Nhẹ | `pages/ModulePage.jsx:427`, `:439`, `:457–515`; `components/HopLoc.jsx:79` | `max-md:h-10` / bỏ `!h-9` trên màn hẹp. |
| 20 | `/modules/crm` Danh sách (thẻ) | 375 | Ô chọn 20×20 nằm sát tên thẻ, trong khi cả thẻ bấm để mở: dễ bấm nhầm. | Nhẹ | `pages/ModulePage.jsx:558` | Bọc ô chọn trong `label` 40×40. |
| 21 | Dải số liệu (mở rộng) | 375 | Dòng ghi chú bị cắt "…": mất "tỷ lệ chốt 94%", "khách nhắn chưa trả lời". | Nhẹ | `components/module/DaiSoLieuModule.jsx:73` | `line-clamp-2` thay `truncate` dưới `sm`. |
| 22 | `/modules/crm` Kanban (đang tải) | mọi khổ | Trong khoảng 4 giây đầu, tab hiện "Lead 0 · Deal 0 · Khách hàng 0" thay vì khung chờ. Người xem tưởng không có thẻ. | Nhẹ | `pages/ModulePage.jsx:428` | Khi `ds` chưa có: ẩn số hoặc hiện khung chờ. |
| 23 | Ô tìm thẻ | 375 | Chữ gợi ý bị cắt "Tìm tên khách, SĐT, mã #sổ, t…". | Nhẹ | `components/module/OTimGoiY.jsx` | Gợi ý ngắn hơn trên màn hẹp ("Tìm tên, SĐT, #sổ"). |
| 24 | Thẻ chi tiết, tab Thông tin / Công việc | 375 | Vùng chạm nhỏ: "Thêm hạn chốt" cao 16px, "Sửa tiêu đề" 24px, chip BG-… / DH-… cao 20px, "+ Đặt hạn" 16px. | Nhẹ | `components/module/khoi/HanChotKhach.jsx:64`; `components/module/ChiTietBanGhi.jsx:492` | Thêm `cham-rong relative` (nút đứng riêng). |
| 25 | `/modules/crm/customers` phân trang | 375 | Nút trang 36×36. | Nhẹ | `components/PhanTrang.jsx:14` | `size-10` dưới `md`. |
| 26 | Nút chat tròn | 375, 1280 | Đè nút sửa (bút) ở hàng cuối bảng KPI (1280); nằm sát mép phải hộp Bộ lọc, cạnh nút "Xong" (375). | Nhẹ | `layouts` (nút chat nổi) | Chừa `pb-20` cuối trang có bảng, hoặc hạ nút chat khi hộp lọc mở. |
| 27 | Kiểu xem Hoạt động | 768, 1280 | Bảng 4 cột ngang (Quá hạn / Hôm nay / 7 ngày / Chưa có hạn) cuộn ngang nhưng không có mũi tên mép như Kanban. | Nhẹ | `pages/ModulePage.jsx` (nhánh `activity`) | Dùng `MuiTenCuon` như Kanban. |
| 28 | Mã giao diện | — | 7 file vượt 400 dòng (CLAUDE.md mục 4): `KhoiBinhLuan.jsx` 925, `ChiTietBanGhi.jsx` 847, `LichHen.jsx` 726, `KhoiViec.jsx` 675, `ModulePage.jsx` 654, `KhoiChungTu.jsx` 579, `TabCaiDat.jsx` 474. | Nhẹ | — | Tách dần khi sửa các dòng trên. |

## Màn đã kiểm, không thấy lỗi đáng ghi

- `/modules/crm` Kanban ở 375: cột 300px, cuộn có bắt điểm; mũi tên cuộn ẩn trên điện thoại (đúng thiết kế), hiện ở 768 và 1280.
- `/modules/crm` Danh sách ở 375: đổi sang dạng thẻ, cả thẻ bấm được.
- Bộ lọc: đủ 5 tab (Phạm vi, Trạng thái, Thẻ, Nguồn, Ngày tạo), không tràn ngang; Esc và X đóng được.
- Dải số liệu: Mở rộng / Thu gọn chạy đúng, không tràn.
- Thẻ chi tiết ở 375: 9–10 tab xuống dòng đúng; menu "Thao tác" là tấm trượt, 10 mục cao 48px, bấm nền đóng.
- Thẻ chi tiết ở 1280 và 768: quạt "Thao tác" nằm trong màn.
- `/modules/crm/customers` (375: dạng thẻ), `/products`, `/docs/:id`, `/my-tasks`, `/unassigned`, `/kpi`, `/watch`, 11 tab `/settings`:
  không cuộn ngang trang ở 375 (bảng rộng đều nằm trong khung cuộn riêng). Ở 768 và 1280 không thấy tràn.
- Không thấy lỗi 4xx/5xx nào khác ngoài dòng 1 trên các màn đã mở.
