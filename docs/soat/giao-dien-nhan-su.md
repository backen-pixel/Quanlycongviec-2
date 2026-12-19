# Soát giao diện: Trang chủ + Nhân sự (18/12/2026)

Phiên kiểm con của "Kiểm tra giao diện mobile". Chỉ kiểm và báo, không sửa mã.

**Cách kiểm.** Chrome của người dùng (đã đăng nhập), giao diện `localhost:5174`, công ty đang chọn Nhôm Kính Phúc Đạt (không đổi).
Không đổi cỡ cửa sổ. Mỗi màn mở trong khung con (iframe) cùng nguồn rộng 375, 768, 1280px, rồi đo bằng mã:
cuộn ngang, phần tử tràn mép, nút nhỏ hơn 40px. Mở rồi đóng các hộp, menu, tab. Không bấm Lưu, Gửi, Xoá, Duyệt, Tính lương.

**Giới hạn.** Khung con không giả lập cảm ứng, nên lớp `cham-rong` (nới vùng chạm khi `pointer: coarse`) chưa kiểm trên máy thật.
Nút có `cham-rong` không tính là lỗi. Hồ sơ `/employees/:id` lỗi 500 nên chưa kiểm được các tab hồ sơ.
Công ty này chưa có kỳ lương, chưa có chức danh, chưa có đơn nghỉ. Vì vậy bảng lương, dòng chức danh và nút Duyệt/Từ chối chỉ kiểm bằng đọc mã.

**Phần đạt.** Ở 768 và 1280px không màn nào cuộn ngang trang. Ở 375px, mọi màn đạt trừ Lịch làm việc và Sơ đồ tổ chức.
Hộp thoại nằm trên nút chat và thanh đáy. Hộp Bộ lọc đóng được bằng Esc và nút ✕. Ô nhập trên điện thoại cao 40px, chữ 16px.
Bảng "CRM theo ngày" có cột tên dính trái. Không gặp lỗi 4xx/5xx nào ngoài hồ sơ nhân viên.

## Bảng lỗi

| # | Màn | Khổ | Lỗi | Mức | file:dòng | Đề xuất sửa |
|---|---|---|---|---|---|---|
| 1 | `/employees/:id` | mọi khổ | Mọi hồ sơ (đã thử 2 người) trả 500 sau khoảng 20 giây khung chờ. Màn lỗi chỉ có một dòng chữ: không có tiêu đề, không có đường dẫn, không có nút Tải lại hay Quay lại. | Nặng (500, đã biết) · Vừa (màn lỗi) | `pages/HoSoNhanVien.jsx:115` | Sửa 500 ở backend. Màn lỗi: giữ `DauTrang`, dùng `BaoLoi thuLai={…}`, thêm liên kết "Về danh sách". |
| 2 | Mọi màn có hộp thoại (Nhập Excel/CSV, Mẫu báo cáo mới, ô CRM theo ngày, Quyền riêng…) | mọi khổ | `HopThoai` dùng chung không đóng bằng Esc. Hộp cũng không có nút ✕, chỉ đóng bằng nền hoặc nút Đóng/Huỷ. Trái mục 13. | Vừa | `components/HuyHieu.jsx:122` | Thêm `useEffect` bắt Esc (gọi `dong`) và nút ✕ ở đầu hộp. Sửa một chỗ là áp cho khoảng 260 chỗ dùng. |
| 3 | `/calendar` | 375 | Hai thẻ rộng 371px trong khung 343px, trang cuộn ngang. Ô "CN" của hàng 7 ô chọn công bị cắt. | Vừa | `pages/LichLamViec.jsx:64-65`, `:70`, `:93` | Thẻ dùng `p-4 sm:p-6`, lưới dùng `grid-cols-1 xl:grid-cols-2` hoặc thêm `min-w-0`. Hàng 7 ô: `gap-1`, ô `min-w-0`. |
| 4 | `/organization` | 375 | Cả trang cuộn ngang tới 825px. Địa chỉ khu vực dài (chữ `truncate`) làm cột lưới `grid` (không khai cột) phình theo chữ. | Vừa | `pages/ToChuc.jsx:193` (chữ dài ở `:43`) | `grid grid-cols-1 md:grid-cols-3` (cột `minmax(0,1fr)`) hoặc `min-w-0` ở gốc `Nhanh`. |
| 5 | `/employees` (Bộ lọc) và mọi màn dùng `HopLoc` | 375 | Hộp mở ngay dưới nút. Hàm kẹp chỉ giữ 120px trong màn, nên nút "Xong" / "Xoá bộ lọc" rơi xuống dưới đáy màn (đo: hộp 431→871 trên màn cao 810). Hộp đè cả thanh đáy. | Vừa | `components/HopLoc.jsx:19-22` | Sau khi hộp hiện, kẹp theo chiều cao thật: `y ≤ innerHeight − h − 8` (trên điện thoại trừ thêm thanh đáy). Hoặc dưới 768px mở thành tấm trượt từ đáy. |
| 6 | `/employees` | 375 | Dạng thẻ không có ô chọn, nên nút "Thao tác hàng loạt" luôn mờ: điện thoại mất thao tác hàng loạt. | Vừa | `pages/DanhSachNhanVien.jsx:212` | Thêm ô chọn ở từng thẻ (hoặc chế độ "Chọn"). Nếu cố ý bỏ trên điện thoại thì ẩn nút. |
| 7 | `/employees` | 768 | Bảng rộng 913px trong khung 687px. Cột "Phòng ban & vị trí" chỉ 96px, gãy 3–4 dòng. Phải cuộn ngang mới thấy Trạng thái và Ngày vào. | Vừa | `pages/DanhSachNhanVien.jsx:170` (thẻ `md:hidden` ở `:212`) | Dùng dạng thẻ tới `lg` (`lg:hidden` / `hidden lg:block`), hoặc ẩn cột Vai trò, Ngày vào dưới `xl`, cho cột Phòng ban `min-w-40`. |
| 8 | Đầu trang (mọi màn) | mọi khổ | Menu Trợ giúp và menu tài khoản không đóng bằng Esc (chỉ đóng khi bấm ra ngoài). Chuông thông báo thì đóng được bằng Esc. | Vừa | `layouts/AppLayout.jsx:21-30` | Thêm bắt `keydown` Escape trong `useDong`, như `ChuongThongBao.jsx:40`. |
| 9 | `/employees/new` | mọi khổ | Nút "Huỷ bỏ" xoá ngay bản nháp đã lưu (`localStorage`) rồi rời trang, không hỏi. Bấm nhầm là mất cả biểu mẫu đã gõ. | Vừa | `pages/ThemNhanVien.jsx:135` | Hỏi xác nhận khi bản nháp có dữ liệu, hoặc giữ nháp và để nút riêng "Xoá bản nháp". |
| 10 | `/payroll` | mọi khổ | Chọn tháng khác (vd 11/2026), nút vẫn ghi "Tính lương tháng này", dễ hiểu nhầm là tính tháng hiện tại. Việc đụng tiền. | Vừa | `pages/BangLuong.jsx:114` | Ghi theo tháng đang chọn: "Tính lương 11/2026". |
| 11 | `/leave`, `/daily-reports`, `/job-titles`, `/organization`, hồ sơ (thẻ Thuế) | 375 | Nút biểu tượng 28–30px chưa có `cham-rong`: mũi tên tháng ở Lịch nghỉ (30px) và ô chọn ngày nghỉ (28px); Sửa / Ngừng / Dùng lại chức danh; Xoá dòng ở Báo cáo ngày; Sửa / Xoá người phụ thuộc; nút ✕ bỏ quản trị hệ sinh thái (khoảng 22px). "Thêm mục" ở hộp Mẫu báo cáo cao 20px. | Vừa | `components/nghiPhep/LichNghi.jsx:51,53`; `components/nghiPhep/ChonKhoangNgay.jsx:31,33`; `pages/DanhMucChucDanh.jsx:108-111`; `pages/BaoCaoNgay.jsx:93,103,291,304`; `components/hoSo/TheThue.jsx:151-152`; `pages/ToChuc.jsx:132` | Thêm `cham-rong relative` (nút đứng riêng). Hai nút sát nhau (Sửa + Ngừng) thì nới `p-2.5` hoặc giãn `gap-2`. |
| 12 | `/leave`, `/dashboard`, `/job-titles`, `/organization`, phân trang | 375 | Nút / tab cao 32–34px, đứng riêng, không `cham-rong`: tab "Lịch tháng / Danh sách đơn", "Hôm nay", "Xin nghỉ ngày này", Duyệt / Từ chối / Huỷ đơn (`!h-8`); tab Phân hệ ở Trang chủ; tab Đang hoạt động / Đã ngừng; ô chọn số dòng; ô "Thêm người" và nút Thêm (`!h-8`). | Nhẹ | `pages/NghiPhep.jsx:100-104,132-136`; `components/nghiPhep/LichNghi.jsx:54,104`; `pages/DanhMucChucDanh.jsx:86-89`; `components/PhanTrang.jsx:20`; `pages/ToChuc.jsx:29,139` | Trên điện thoại bỏ `!h-8` (dùng `max-sm:!h-10`) hoặc thêm `cham-rong`. |
| 13 | Đầu trang (mọi màn) | 375 | Nút Thông báo và Trợ giúp 36×36px (`p-2` + biểu tượng 20px). | Nhẹ | `layouts/AppLayout.jsx:80`; `components/ChuongThongBao.jsx:63` | `p-2.5` hoặc `cham-rong`. |
| 14 | `/daily-reports` | 375 | 4 tab gãy 2–3 dòng, cao 72px. Ô ngày bị biểu tượng lịch che, cắt còn "18/12/202". | Nhẹ | `pages/BaoCaoNgay.jsx:364-367`, `:359` | Tab: cho cuộn ngang một hàng (`overflow-x-auto whitespace-nowrap`) hoặc chỉ biểu tượng + chữ ngắn. Ô ngày: `!w-40`. |
| 15 | `/daily-reports` (hộp Mẫu báo cáo mới) | mọi khổ | Giờ chốt hiện kiểu 12 giờ "08:00 AM / 04:45 PM", trong khi Lịch làm việc dùng 24 giờ. | Nhẹ | `pages/BaoCaoNgay.jsx:273-274` | Dùng `OGio24` như `LichLamViec.jsx:76-77`. |
| 16 | `/tax` | 375 | Bảng vùng lương và bảo hiểm nằm trong thẻ có lề dày, chỉ còn 278px. Số bị cắt ở mép phải, không có cột dính. | Nhẹ | `pages/ThueVung.jsx:74`, `:97` | Thẻ `p-4 sm:p-6`, cột đầu `sticky left-0`. Hoặc dưới `sm` đổi sang danh sách thẻ. |
| 17 | `/payroll` | 375 | (Đọc mã, chưa có kỳ lương để xem.) Cột tên dính rộng tối thiểu 208px, chỉ còn khoảng 120px cho 15 cột tiền. | Nhẹ | `pages/BangLuong.jsx:150` | `min-w-36 sm:min-w-52`. |
| 18 | `/job-titles`, `/leave`, `/payroll`, `/daily-reports` | mọi khổ | Câu trống không nói làm gì tiếp (mục 8): "Không có chức danh nào", "Không có đơn nào.", "Chưa tính lương tháng …", "Vai trò của bạn … chưa có mẫu báo cáo hằng ngày". | Nhẹ | `pages/DanhMucChucDanh.jsx:118`; `pages/NghiPhep.jsx:114`; `pages/BangLuong.jsx:128` | Thêm vế "làm gì tiếp", vd "Bấm Thêm chức danh để tạo." / "Chọn ngày trên lịch để xin nghỉ." |
| 19 | `/employees`, `/job-titles` | 375 | Nút phụ vẫn hiện chữ ("Nhập Excel/CSV", "Xuất báo cáo", "Xuất Excel"). 4 nút xếp thành 4 hàng, đẩy danh sách xuống gần một màn. Trái mục 6 và 11. | Nhẹ | `pages/DanhSachNhanVien.jsx:126-127`; `pages/DanhMucChucDanh.jsx:63` | Bọc chữ trong `<span className="max-sm:sr-only">`, xếp các nút một hàng. |
| 20 | `/job-titles` | mọi khổ | Bộ lọc "Nhóm" là ô chọn đặt thẳng trên trang, không qua `HopLoc` (mục 9). | Nhẹ | `pages/DanhMucChucDanh.jsx:81-83` | Chuyển vào `HopLoc` (khoá `chuc-danh`), hiện chip khi đang lọc. |
| 21 | `/leave` | mọi khổ | Hàng tab "Đơn của tôi / Cần duyệt / Tất cả đơn" thiếu `role="tab"` và `aria-selected` (hàng "Cách xem" thì có). | Nhẹ | `pages/NghiPhep.jsx:109-112` | Thêm `role="tablist"` / `role="tab"` / `aria-selected`. |
| 22 | `/leave`, `/calendar` | mọi khổ | Xác nhận bằng `window.confirm` (Huỷ đơn, Xoá ngày lễ). Đã ghi nợ ở mục 16. | Nhẹ | `pages/NghiPhep.jsx:136`; `pages/LichLamViec.jsx:105` | Dùng hộp xác nhận chung khi có `HopXacNhan`. |
| 23 | `/employees/new` | 375 | Ô Họ tên tự chọn khi mở trang: trên điện thoại trang cuộn qua phần đầu và bật bàn phím ngay. Khung 4 bước chiếm khoảng 300px trước biểu mẫu. | Nhẹ | `pages/ThemNhanVien.jsx:158` (ô Họ tên `autoFocus`) | Chỉ tự chọn ô ở khổ `md` trở lên. Dưới `sm` thu khung bước thành một dòng "Bước 1/4". |
| 24 | `/organization` | 375 | Trang dài khoảng 7.900px: 5 công ty mở hết cơ cấu, không thu gọn được. | Nhẹ | `pages/ToChuc.jsx:180-201` | Mỗi công ty một khối thu gọn (`<details>`), mở sẵn công ty đang chọn. |
| 25 | `/employees` | 375 | Ô tìm kiếm: gợi ý chữ dài bị cắt ("Tìm theo Họ tên, MNV, Email, Số…"). | Nhẹ | `pages/DanhSachNhanVien.jsx:142` | Gợi ý ngắn: "Tên, MNV, email, SĐT…". |
| 26 | Thanh đáy (chung) | 375 | Nhãn "CRM — Kinh doanh" gãy 2 dòng, lệch với các mục khác. | Nhẹ | `lib/phanHe.js` (`nhanNgan` của CRM) | Thêm `nhanNgan: 'CRM'`. |

## Chưa kiểm

- Cảm ứng thật (`pointer: coarse`): các nút đã có `cham-rong` (ô chọn ngày `ONgay`, "Vào phân hệ", Xoá ngày lễ). Đã kiểm mã: có lớp.
- Các tab trong hồ sơ nhân viên và các hộp ở đó (Cho nghỉ việc, Chuyển công tác, Mật khẩu tạm, Quyền riêng): bị chặn bởi lỗi 500.
- Bảng lương có dữ liệu, dòng chức danh có dữ liệu, nút Duyệt / Từ chối đơn nghỉ: công ty đang chọn chưa có dữ liệu.
- Lỗi console bên trong khung con: công cụ chỉ đọc được console của trang ngoài (không có lỗi).
