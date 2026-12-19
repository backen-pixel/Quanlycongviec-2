# Soát giao diện — tổng hợp 5 nhóm màn (18/12/2026)

Gộp từ 5 phiên kiểm song song (chỉ kiểm, không sửa mã, không ghi CSDL). Chi tiết từng lỗi, `file:dòng` và cách đo:

| Nhóm | File | Lỗi | Nặng | Vừa | Nhẹ |
|---|---|---|---|---|---|
| Trang chủ + Nhân sự | `giao-dien-nhan-su.md` | 26 | 1 | 10 | 15 |
| CRM | `giao-dien-crm.md` | 28 | 5 | 12 | 11 |
| Dự án + Kế toán | `giao-dien-du-an.md` | 29 | 4 | 13 | 12 |
| Sản xuất, Lắp đặt, Thu mua – Kho | `giao-dien-xuong.md` | 40 | 2 | 17 | 21 |
| Hệ thống, Marketing, phần chung | `giao-dien-he-thong.md` | 31 | 1 | 9 | 21 |
| **Cộng** | | **154** | **13** | **61** | **80** |

Cách kiểm: Chrome của người dùng, công ty Nhôm Kính Phúc Đạt, đo ở 375 / 768 / 1280px bằng khung con cùng nguồn.
**Chưa kiểm cảm ứng thật** (`pointer: coarse`): lớp `cham-rong`, nút "Đổi ngày… / Xếp ngày… / Chuyển sang…" chỉ kiểm bằng đọc mã.
Chưa bấm bước lưu nào. Dưới đây gom theo NGUYÊN NHÂN: sửa một chỗ hết lỗi ở nhiều màn.

## A. Lỗi dùng chung — sửa một chỗ, hết ở nhiều màn

| # | Nguyên nhân | Màn bị | Mức | Chỗ sửa | Cách sửa |
|---|---|---|---|---|---|
| A1 | Lưới `grid` không khai cột ở khổ nhỏ: cột tự giãn theo chữ `truncate` dài nhất → cả trang cuộn ngang, cắt nội dung | CRM Tổng quan; Sản xuất / Lắp đặt Tổng quan (khối "Hoạt động gần đây" rộng ~1.180px, cả ở 1280); Hồ sơ khách; Chi tiết dự án (mọi khổ < 1280); Phát sinh "Theo thẻ" (mất nút Dời hạn, Nhắc); Lịch lắp tuần; Lịch làm việc; Sơ đồ tổ chức | **Nặng** | `components/module/TongQuan.jsx:137,179,225`; `pages/KhachHang.jsx:253`; `pages/DuAnChiTiet.jsx:95`; `pages/QuanLyPhatSinh.jsx:426`; `pages/LichLapTuan.jsx:73`; `pages/LichLamViec.jsx:64`; `pages/ToChuc.jsx:193` (nghi cùng mẫu: `kpi/Scorecard.jsx:55`, `HoSoNhanVien.jsx:198`, `CauHinhCongTy.jsx:162`) | Thêm `grid-cols-1` (cột `minmax(0,1fr)`) hoặc `min-w-0` cho ô con |
| A2 | Hàng tiêu đề `ModulePage`: khối nút bên phải `flex-1 min-w-0 justify-end` hẹp hơn nút → nút tràn sang trái, đè nhóm kiểu xem | CRM 768–880 và 1030–1130px: "Tạo thẻ" che tab "Hoạt động"; Marketing 768px: "Mạng xã hội" che "Hoạt động" | **Nặng** | `pages/ModulePage.jsx:408` | Khối nút `ml-auto shrink-0` (bỏ `min-w-0`) để hàng tự xuống dòng |
| A3 | Menu "Thao tác" của Dự án neo `right-0` mà nút nằm bên trái | Tổng quan dự án, Chi tiết dự án ở 375: mục bị đẩy ra ngoài mép trái | **Nặng** | `pages/DuAnTongQuan.jsx:68`; `components/duAn/chiTiet/ThaoTacDuAn.jsx:57` | `max-sm:left-0 max-sm:right-auto` |
| A4 | Nút nổi "Hướng dẫn trang này" (góc trái dưới, z-45) + ô bình luận `pr-14` | Thẻ chi tiết: ở 375 nút "Thêm", "Đính kèm tệp" của Bình luận bị che, ô soạn chỉ rộng 110px; che dòng Giá trị, hàng tab | **Nặng** (Bình luận) · Vừa | `layouts/AppLayout.jsx:84`; `components/module/khoi/KhoiBinhLuan.jsx:739,785` | Ẩn nút nổi khi thẻ mở trên điện thoại (đưa vào đầu thẻ); bỏ `pr-14` trong thẻ |
| A5 | `HopThoai` dùng chung không nghe Esc, không có nút X | ~260 chỗ dùng: mọi hộp Giao việc, Gia hạn, Đơn mua, Xuất kho, Tạo quy trình, Nhập Excel… (4/5 phiên cùng báo) | Vừa | `components/HuyHieu.jsx:122` | `useEffect` bắt Escape gọi `dong()`, nút X `aria-label="Đóng"` |
| A6 | `HopLoc` (Bộ lọc) chỉ kẹp 120px đầu hộp trong màn | Mọi màn có Bộ lọc ở 375 (Nhân viên, CRM, Kế toán…): nút "Xong" rơi xuống dưới đáy màn / dưới thanh đáy | Vừa | `components/HopLoc.jsx:19-22,69` | Kẹp `y ≤ innerHeight − cao hộp − 72`; hoặc dưới 768px mở thành tấm trượt |
| A7 | Lớp chồng: cửa sổ chat `z-50` cùng lớp hộp thoại; nút chat `z-30` ở gốc trang trên tấm thông báo (thanh đầu `z-20`) | Máy tính: hộp thoại mở sau nằm DƯỚI cửa sổ chat, Esc đóng nhầm chat. Điện thoại: nút chat đè danh sách thông báo | Vừa | `components/chat/BongBongChat.jsx:142,155`; `components/ChuongThongBao.jsx:69` | Cửa sổ chat `md:z-40`; ẩn nút chat khi tấm thông báo mở |
| A8 | `useDong` của menu đầu trang không bắt Esc | Menu Trợ giúp, Tài khoản, Chuyển phân hệ | Vừa | `layouts/AppLayout.jsx:21-30` | Bắt Escape như `ChuongThongBao.jsx:40` |
| A9 | Thanh đáy chèn "Thêm" ở vị trí cố định 2 | Phân hệ 1–2 mục chính (Kế toán, Lắp đặt, Marketing, Kế hoạch, Kiến thức): nút tròn lệch phải, chồng nút chat | Vừa | `layouts/AppLayout.jsx:489` | Chèn ở `Math.ceil(nut.length / 2)` |
| A10 | **Mũi tên cuộn mới thêm** (`MuiTenCuon`): dải bấm 64px phủ suốt chiều cao vùng cuộn | Kế hoạch SX, Điều phối, Kanban ở 768 / 1280: che link thẻ và nút bút chì ở cột sát mép; rê qua là tự cuộn | Vừa | `components/MuiTenCuon.jsx:44` | `button` `pointer-events-none`, chỉ vòng tròn 56px nhận chuột / kéo |
| A11 | Thẻ chi tiết (`ChiTietBanGhi`) | 375: tiêu đề bị ép còn 90–110px (nút Thao tác, ghim, X cùng hàng). 768 / 1280: 10 tab một hàng, tab cuối khuất. Esc trên quạt "Thao tác" (Safari / iPad) đóng luôn cả thẻ | Vừa | `components/module/ChiTietBanGhi.jsx:478,710,360` | Cụm nút xuống hàng riêng dưới `sm`; tab `flex-wrap` mọi khổ; Esc ở dòng 360 bỏ qua khi menu / hộp con đang mở |
| A12 | Bảng rộng cuộn trong khung nhưng cột đầu không dính trái (docs/05 mục 11) | CRM Danh sách (1685px), Kế toán Phải thu / Lãi gộp, Lịch sử gia hạn, Gantt (cột tên), Mua hàng, Kho, Kế hoạch tuần, Thùng rác (nút Khôi phục ở cột cuối), Nhật ký, Thuế | Vừa | xem từng file chi tiết | `sticky left-0 bg-white` cột đầu; hoặc danh sách thẻ `md:hidden` như Khách hàng (đề xuất cho Báo giá / Đơn / Hoá đơn / Công nợ, Thùng rác, dòng hàng hộp Đơn mua) |
| A13 | Nút nhỏ chưa có `cham-rong` / `!h-8` trên điện thoại | Kiểu xem ModulePage (28px), Pipeline / tab Bộ lọc (32px), nút trạng thái việc phát sinh (26px, **một chạm là ghi CSDL**), Dời hạn / Nhắc (28px), Duyệt / Từ chối ở chuông (28px, sát nhau), nút trong thẻ Sản xuất, hộp Đơn mua, Lịch nghỉ, chức danh, thanh đầu (36px)… | Vừa · Nhẹ | xem từng file chi tiết | `relative cham-rong` cho nút đứng riêng; `max-sm:!h-10` cho nút chữ / tab; nút trạng thái phát sinh nên mở danh sách chọn thay vì đổi vòng |
| A14 | Thanh tab cuộn ngang lộ thanh cuộn, không dấu còn tab | Cài đặt CRM (11 tab thấy 3), Mua hàng, Kho, Mạng xã hội, Hạn, Việc theo vai, Kế toán (thêm cả thanh cuộn dọc do `-mb-px`) | Vừa · Nhẹ | `pages/ModuleCaiDat.jsx:50`, `MuaHang.jsx:74`, `Kho.jsx:156`, `KeToan.jsx:36`… | `max-md:flex-wrap` (như tab thẻ CRM đã làm); `overflow-y-hidden` |

## B. Lỗi máy chủ (không phải giao diện)

| # | Lỗi | Mức | Ghi chú |
|---|---|---|---|
| B1 | `GET /api/ban-ghi/:id/khach` trả 500 ở 11/12 thẻ thử: khối Khách hàng báo lỗi, rồi lại mời "Gắn khách" cho thẻ đã có khách | **Nặng** | `backend/src/routes/banGhi.js:714`. Nhật ký 18/12 đã ghi: route đọc cột `doi_tac.trung_voi_doi_tac_id` (Móng 580) mà CSDL dev chưa áp 579–597. Giao diện nên ẩn "Gắn khách" khi lỗi, hiện "Thử lại" (`KhoiKhach.jsx:32`) |
| B2 | `GET /api/nhan-vien/:id` trả 500 với mọi hồ sơ; màn lỗi trơ trọi, không tiêu đề, không nút Tải lại | **Nặng** | Rất có thể cùng gốc B1: gọi `xem_ho_so_ca_nhan` (Móng 579). Áp 579–597 lên CSDL dev phải hỏi trước. Màn lỗi: giữ `DauTrang`, `BaoLoi thuLai` (`HoSoNhanVien.jsx:115`) |
| B3 | Hai lần 503 (`/api/ban-ghi/tong-quan`, `/api/hop-thu`) khi 5 phiên cùng chạy, thử lại thì được | — | Theo dõi; có thể do tải |

## C. Lỗi Nặng / Vừa riêng từng màn (không thuộc nhóm A)

- **Nhân sự:** Thêm nhân viên — "Huỷ bỏ" xoá bản nháp không hỏi (`ThemNhanVien.jsx:135`); Bảng lương — nút vẫn ghi "Tính lương tháng này" khi đang chọn tháng khác (`BangLuong.jsx:114`, đụng tiền); Danh sách nhân viên — điện thoại mất "Thao tác hàng loạt", 768px bảng gãy chữ.
- **CRM:** Sự kiện (`LichHen.jsx:175-183`) và Báo cáo (`ChonKy.jsx:52`, `HuyHieu.jsx:53`) cuộn ngang ở 375; Kanban — "Sửa giá trị" vô hình trên cảm ứng (`Kanban.jsx:130`); Lịch hẹn dùng emoji làm biểu tượng.
- **Dự án:** Tổng quan dự án ở 375 dài 7.400–18.000px (Danh sách không chia trang); Lịch tổng 7 cột 39px vỡ chữ, ngày "dồn việc" chỉ báo bằng màu; "Cần xử lý" cắt tên dự án.
- **Xưởng:** Kế hoạch SX — cột Chưa xếp lịch 70vh đẩy lịch khỏi màn đầu, cuộn lồng cuộn; hộp Đơn mua — ô thêm hàng làm thân hộp cuộn ngang, bảng dòng hàng 640px phải cuộn mới nhập được Số đạt / Số lỗi; Điều phối — ô giờ kiểu 12h (SA/CH), điện thoại không đánh dấu thẻ trùng lịch; hàng bấm mở hộp là `tr onClick` (bàn phím không tới); số "Xong tháng này" ra 17 và 15 ở hai chỗ.
- **Hệ thống:** Kiến thức — video tự phát nằm ngoài màn ở 375; Thiết kế quy trình — khung quên trừ thanh đáy, bản đồ nhỏ che; Phân quyền — thanh "chưa lưu" `fixed bottom-0` đè thanh đáy (đọc mã).

## Đã sửa

- **A1–A4 (18/12, phiên điều phối):**
  - A1: `grid-cols-1` ở 9 file. Thêm 2 file cùng mẫu là `HoSoNhanVien.jsx` và `Scorecard.jsx`; không đụng `CauHinhCongTy.jsx` vì phiên khác đang sửa. Lịch làm việc thêm `min-w-0 p-4 sm:p-6`.
  - A2: khối nút `ml-auto shrink-0`.
  - A3: `max-sm:left-0 max-sm:right-auto`.
  - A4: nút nổi "Hướng dẫn" ẩn trên điện thoại, chỉ còn biểu tượng tròn trên máy tính; ô bình luận `md:pr-14`.
- **Đã đo lại** ở 375 / 800 / 1100 / 1280px:
  - 6 màn A1 không còn phần tử tràn. 53 thẻ Phát sinh "Theo thẻ" nằm gọn (317 / 341px). "Hoạt động gần đây" của Sản xuất ở 1280px rộng 465px.
  - CRM và Marketing: 4/4 nút kiểu xem bấm được. "Tạo thẻ" xuống hàng ở 800 và 1100px, vẫn chung hàng ở 1280px.
  - Menu Thao tác của Dự án nằm trong màn (16–240px, 77–333px).
  - Bình luận ở 375px: ô soạn rộng 181px, nút Thêm và Đính kèm bấm được.

- **A5–A10 (19/12, phiên điều phối)**, 5 file dùng chung:
  - A5 `HopThoai`: Esc chỉ đóng hộp trên cùng. Có ngăn xếp hộp, bắt Esc ở pha capture của `window`, nên hộp mở từ trong ngăn thẻ không đóng luôn thẻ. Thêm nút X `aria-label="Đóng"`.
  - A6 `HopLoc`: kẹp cả hộp vào màn; điện thoại chừa 72px cho thanh đáy; kẹp lại khi hộp đổi cỡ (`ResizeObserver`).
  - A7: cửa sổ chat `md:z-40`; thanh đầu `z-[35]`.
  - A8: `useDong` bắt Esc.
  - A9: "Thêm" chèn ở `Math.ceil(n/2)`.
  - A10: dải mũi tên `pointer-events-none`, chỉ vòng tròn nhận chuột.
- **Đã đo lại A5–A10:**
  - Hộp "Tạo quy trình": có X, Esc đóng. Hộp "Chuyển người phụ trách" mở trong thẻ: Esc đóng hộp, thẻ vẫn mở.
  - 1280px: hộp thoại nằm trên cửa sổ chat, Esc đóng hộp mà chat vẫn mở; menu Trợ giúp đóng bằng Esc; vùng ngoài vòng mũi tên trúng thẻ.
  - 375px: đáy Bộ lọc 740 / 740px; tấm thông báo trên nút chat; thanh đáy Kế toán "Trang chủ · Thêm · Kế toán".
  - Lưu ý khi đo: khung xem trước để hoạt hình `vao-trang` của `main` đứng ở 0, mà `transform` làm hộp thoại bị giam dưới chat. Phải cho hoạt hình chạy xong (`finish()`) mới đo đúng; trình duyệt thật chỉ mất 0,22 giây.

- **A11–A14 (19/12, phiên điều phối)**, 33 file:
  - A11 thẻ chi tiết: trên điện thoại cụm nút lên hàng đầu, tiêu đề xuống hàng dưới rộng đủ (đo 335px, 1 dòng). Tab xuống dòng ở mọi khổ. Quạt "Thao tác" bắt Esc ở pha capture, nên Esc chỉ đóng menu.
  - A12: hai lớp mới trong `index.css`, `bang-dinh` (cột đầu dính trái) và `bang-dinh-2` (2 cột khi cột 1 là ô chọn). Gắn cho Danh sách CRM, Kế toán Phải thu / Lãi gộp, Lịch sử gia hạn, Mua hàng (3 bảng), Kho (3 bảng), Nhật ký, Thuế (2 bảng).
  - A13: `cham-rong` cho nút đứng riêng, `pointer-coarse:p-3` cho nút biểu tượng đứng sát nhau, `max-sm:!h-10` hoặc `max-md:py-2.5` cho nút chữ / tab. Gồm: trạng thái và Dời hạn / Nhắc ở Phát sinh, kiểu xem, Pipeline, Sửa giá trị (hiện trên cảm ứng), chuông (Đồng ý / Từ chối / Đánh dấu đã đọc), Trợ giúp, X bảng Thêm, phân trang, Xoá bộ lọc, Sửa tiêu đề, Thêm hạn chốt, Lịch nghỉ, chọn khoảng ngày, chức danh, Báo cáo ngày, người phụ thuộc, bỏ quản trị, hộp Đơn mua, Xin dời / Đề nghị hạn, hộp thư, Hướng dẫn, chat.
  - A14: thanh tab xuống dòng trên điện thoại (Cài đặt CRM, Mua hàng, Kho, Kế toán, Mạng xã hội, Hạn, Việc theo vai, kiểu xem Phát sinh); Kế toán, Mua hàng, Kho thêm `overflow-y-hidden` để bỏ thanh cuộn dọc.
- **Đã đo lại A11–A14:**
  - 375px: tiêu đề thẻ 335px; Phải thu cuộn 400px thì ô đầu và tiêu đề vẫn ở mép trái; tab Kế toán không còn thanh cuộn; nút chuông có vùng chạm 40px.
  - 1280px: Danh sách CRM cuộn 500px thì ô chọn và Tên thẻ vẫn dính; 10 tab thẻ không tab nào khuất; Esc trên quạt đóng menu, thẻ vẫn mở.
- **Chưa sửa ở nhóm A:**
  - Kế hoạch tuần (cần dính 2 cột, cột STT không cố định rộng).
  - Thùng rác (nên đổi sang dạng thẻ).
  - Gantt (lưới, không phải bảng).
  - Nút trong thẻ Sản xuất (`KhoiSanXuat`, `HangMucSx`, `DoiXuongSx`), vì phiên khác đang sửa phần Sản xuất.
  - Liên kết đăng nhập / đăng ký, `QuanLyKhoi`, tab Hướng dẫn, nút chọn công ty của bảng Thêm.

- **Nhóm C (19/12, phiên điều phối)**, 16 file + `components/OGio24.jsx` mới:
  - Nhân sự:
    - "Huỷ bỏ" ở Thêm nhân viên chỉ rời trang, không xoá bản nháp.
    - Nút lương ghi "Tính lương tháng mm/yyyy".
    - Danh sách nhân viên dạng thẻ tới `lg`, ẩn nút "Thao tác hàng loạt" khi không có ô chọn.
    - Giờ chốt ở Báo cáo ngày dùng `OGio24`.
  - CRM:
    - Sự kiện: nhóm lọc và kiểu xem xuống dòng, bỏ hết emoji.
    - Báo cáo: khung nút của `DauTrang` có `min-w-0 max-w-full`, thanh kỳ cuộn trong khung.
  - Dự án:
    - Cột Kanban / Hạn cuộn dọc riêng trên điện thoại (`max-h-[60vh]`).
    - Lịch tổng cuộn ngang trên điện thoại (ô ≥ 30rem / 7), "Dồn việc" hiện bằng chữ.
    - "Cần xử lý": nút xuống dòng dưới tên.
  - Xưởng:
    - Kế hoạch SX bỏ `max-h-[70vh]` dưới `lg`.
    - Ô thêm hàng của hộp Đơn mua `max-w-full`.
    - Giờ lấy hàng / giờ lắp ở Điều phối dùng `OGio24` (24h, cho xoá trống).
  - Hệ thống:
    - Kiến thức cuộn tới video khi chọn bài (< 1024px).
    - Thiết kế quy trình trừ thanh đáy, ẩn bản đồ nhỏ trên điện thoại.
    - Thanh "chưa lưu" của Phân quyền nằm trên thanh đáy.
  - `OGio24` tách từ `LichLamViec.jsx` ra `components/` để dùng chung.
- **Đã đo lại nhóm C:**
  - 375px: Sự kiện và Báo cáo không phần tử tràn; nút lương "Tính lương tháng 12/2026"; Tổng quan dự án không tràn.
  - 768px: Danh sách nhân viên dạng thẻ, bảng và nút hàng loạt ẩn; hộp Đổi lịch có 2 ô giờ HH:MM, không còn ô `type=time`.
  - Kiến thức: khung xem trước không chạy hiệu ứng cuộn mượt; gọi cuộn thẳng thì video vào giữa màn (319–493 / 812px). Cần xem lại trên máy thật.
- **Nhóm C chưa sửa:**
  - Danh sách dự án 49 dòng không chia trang.
  - Hộp Đơn mua: bảng dòng hàng 640px nên đổi sang thẻ.
  - Điều phối trên điện thoại chưa đánh dấu trùng lịch.
  - Hàng `tr onClick` ở Mua hàng / Kho chưa dùng được bằng bàn phím.
  - "Xong tháng này" ra 17 và 15 ở hai chỗ: cần chốt cách đếm.
  - Các mục Nhẹ khác ở 5 file nhóm.

## Đề xuất thứ tự sửa

1. **Nhóm A1–A4** (11 trong 13 lỗi Nặng; 2 lỗi còn lại là B1–B2. Chỉ sửa lớp CSS / vị trí, rủi ro thấp).
2. **A5–A10** (sửa ở thành phần dùng chung, hết ~60 lỗi Vừa ở mọi màn). A10 là lỗi của mũi tên cuộn vừa thêm.
3. **B1–B2**: hỏi trước khi áp Móng 579–597 lên CSDL dev; trong lúc chờ, làm màn lỗi tử tế hơn.
4. **A11–A14 và nhóm C** theo từng màn.
5. Thử lại trên **máy cảm ứng thật** (iPhone / Android) sau khi sửa: `cham-rong`, các nút chỉ hiện trên cảm ứng, iPhone hết tự phóng to.
