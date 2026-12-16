# Soát giao diện màn lớn — App Hub, Nhân sự, Hệ thống

Ngày 07/12/2026. Chrome 1920×1080 (vùng xem ~1904×929). Tài khoản "Nguyễn Quản Trị", công ty **Công ty Nhôm Kính Phúc Đạt**. Web dev `localhost:5174`.
Chỉ xem: không lưu, không duyệt, không xoá, không đổi công ty. Không bấm "Xem thông tin nhạy cảm" (bấm là ghi nhật ký).
Ảnh ở `docs/nghien-cuu/giao-dien/anh/nhan-su-he-thong/`. Tiêu chí: `docs/05-quy-tac-giao-dien.md`.

Lưu ý môi trường: 4 phiên cùng dùng một máy chủ dev. Trang tải 5–8 giây, có lần máy chủ báo 15.942 ms. Lỗi chậm có thể nặng hơn bình thường; lỗi 500 và lỗi hiển thị thì vẫn thật.

## Tóm tắt

| Trang | Điểm (1–5) | Lỗi nặng nhất |
|---|---|---|
| `/dashboard` App Hub | 3 | Nhật ký gần nhất hiện tên cột thô và giờ ISO |
| `/employees` danh sách + xem nhanh | 4 | Ba tên gọi khác nhau cho cùng một trang |
| `/employees/:id` hồ sơ | 3 | "Tab" thật ra là liên kết cuộn, không biết đang ở đâu |
| `/employees/new` | 4 | Đường dẫn 4 cấp, chữ "(Wizard)" |
| `/job-titles` | 3 | Nhãn "MODE: CREATE", bộ lọc không qua HopLoc |
| `/organization` | 3 | 5 công ty xếp chồng, công ty đang chọn không lên đầu |
| `/leave` | 4 | Hai lịch tháng cạnh nhau |
| `/calendar` | 3 | Giờ hiện 08:00 AM / 05:00 PM (12 giờ) |
| `/daily-reports` | 2 | Tab "CRM theo ngày" báo "Lỗi máy chủ" |
| `/payroll` | 3 | Chọn 11/2026 mà nút vẫn ghi "Tính lương tháng này" |
| `/tax` | 4 | Vùng lương công ty "Chưa gán" mà không cảnh báo |
| `/roles` | 3 | Chữ kỹ thuật (RBAC, Clone, mã quyền), nút Lưu không dính |
| `/audit-log` | 1 | Tab mặc định lỗi 500; lỗi cũ không tắt khi đổi tab |
| `/thung-rac` | 4 | Cột "MODULE · CÔNG TY" |
| `/settings` | 3 | "Phân hệ đã bật: —" sai số liệu |
| `/workflows` | 2 | Chữ "module" ở tiêu đề; quy trình tên "1" |
| `/signup` | 3 | Đã đăng nhập vẫn mời "Đăng nhập ngay", không có đường về |
| Nút chung (Bộ lọc, ?, chuông, Tin nhắn) | 4 | Bảng chuông cao hơn màn hình, có nút duyệt dễ bấm nhầm |

## Vấn đề chung mọi trang

- **Vừa — Đổi trang không cuộn về đầu.** Thấy: bấm menu sang `/employees`, `/job-titles`, `/leave` thì trang mới mở ở giữa, mất tiêu đề (ảnh `employees-dang-tai-cuon-giu.jpg`, `job-titles-cuon-giu.jpg`). Vì sao: người dùng không thấy tiêu đề và nút chính, tưởng lạc trang. Sửa: cuộn về đầu khi đổi đường dẫn (một `useEffect` theo `location.pathname` ở khung trang). File: `frontend/src/App.jsx` (khung chứa `<main>`); hiện không có `scrollTo` nào.
- **Vừa — Tải chậm chỉ thấy một khối xám.** Hồ sơ, Sơ đồ tổ chức, Lịch, Bảng lương mất 5–8 giây; chỉ có một khối mờ lớn (ảnh `ho-so-dang-tai.jpg`, `organization-dang-tai.jpg`). Sửa: khung chờ theo hình trang thật (đầu trang, hàng số, bảng). Đo lại khi máy chủ không chia cho 4 phiên.
- **Vừa — Chữ tiếng Anh, chữ kỹ thuật.** "module", "Workspace", "RBAC", "Clone", "HRM", "Wizard", "MODE: CREATE", "token", "Canvas". Trái mục 4 CLAUDE.md và nguyên tắc 4. Chi tiết ở từng trang.
- **Nhẹ — Nút chat nổi che nội dung.** Che giá trị "Quản lý trực tiếp" ở khung xem nhanh (ảnh `employees-xem-nhanh.jpg`), đè lên ngăn Hướng dẫn. Sửa: chừa lề dưới cho cột phải, ẩn nút chat khi mở ngăn.
- **Nhẹ — "Máy chủ hoạt động · 2088ms" hiện ba nơi.** Thanh đầu, chân trang, và ô số App Hub. Chủ doanh nghiệp không cần số mili giây ở mọi trang. Sửa: giữ chấm xanh ở thanh đầu, bỏ ở chân trang.
- **Nhẹ — Menu bên không tô mục cha ở trang con.** Ở hồ sơ nhân viên, "Danh sách nhân viên" không sáng (ảnh `ho-so-tong-quan.jpg`).

Console: **0 lỗi** ở tất cả trang đã mở. Lỗi chỉ thấy qua mạng (xem `/audit-log`, `/daily-reports`).

---

## `/dashboard` — App Hub

Ảnh: `dashboard-dau.jpg`, `dashboard-so-lieu.jpg`, `dashboard-nhat-ky.jpg`, `chon-phan-he.jpg`.

Điểm tốt: lưới 4 cột dùng hết chiều rộng; ô số và biểu đồ có số thật, ngày `dd/mm`.

- **Nặng — Nhật ký gần nhất hiện dữ liệu thô.** Thấy: "Đổi buoc_id: đã đổi → đã đổi; cap_nhat_luc: 2026-12-07T02:20:45.190069+00:00 → …". Vì sao: tên cột tiếng Việt không dấu và giờ ISO; chủ doanh nghiệp không đọc được, trái luật ngày `dd/mm/yyyy`. Sửa: dịch tên cột sang chữ có dấu, bỏ cột kỹ thuật (`cap_nhat_luc`), giờ theo `gioNgayVN`; "đã đổi → đã đổi" thì ghi "Chuyển bước". File: `frontend/src/pages/TongQuan.jsx` (khối nhật ký) và chỗ dựng câu mô tả nhật ký ở backend. Hồ sơ nhân viên đã làm đúng việc này ("Đổi trạng thái: Thử việc → Chính thức"), nên dùng chung cách đó.
- **Nhẹ — "Đang kích hoạt" lặp hai lần mỗi thẻ phân hệ** (nhãn góc phải và chân thẻ). Sửa: chân thẻ chỉ giữ "Vào phân hệ".
- **Nhẹ — Cột "Lối tắt quản trị nhanh" thừa khoảng trống lớn** dưới 4 lối tắt. Sửa: thêm lối tắt (Nghỉ phép chờ duyệt, Bảng lương) hoặc thu cột theo nội dung.

## `/employees` — Danh sách nhân viên

Ảnh: `employees-danh-sach.jpg`, `employees-xem-nhanh.jpg`, `employees-xem-nhanh-duoi.jpg`, `employees-phan-trang.jpg`, `employees-bo-loc.jpg`.

Điểm tốt: bộ lọc đúng `HopLoc` (nút + hộp kéo được, đổi lọc thấy ngay); email trong khung xem nhanh bị che, phải bấm "Xem email và điện thoại".

- **Vừa — Một trang ba tên.** Menu "Danh sách nhân viên", đường dẫn "Nhân sự › Quản trị nhân lực › Danh mục nhân sự", H1 "Quản lý Hồ sơ Nhân sự". Hồ sơ lại dùng "Nhân sự › Danh sách nhân viên". Sửa: dùng một tên "Danh sách nhân viên" ở cả ba chỗ; bỏ cấp "Quản trị nhân lực". File: `frontend/src/pages/DanhSachNhanVien.jsx`, `frontend/src/lib/phanHe.js`.
- **Vừa — 4 nút trên đầu trang** (luật tối đa 3). "Thao tác hàng loạt" mờ như bị tắt khi chưa chọn dòng. Sửa: gom "Nhập Excel/CSV" và "Xuất báo cáo" vào menu "Thao tác"; "Thao tác hàng loạt" chỉ hiện khi đã tích dòng.
- **Vừa — Cột "Phòng ban & vị trí": dòng đầu là "—" ở cả 26 người.** Trông như lỗi dữ liệu. Sửa: hiện "Chưa có chức danh" màu xám, hoặc gộp thành một dòng "Kinh doanh · TP.HCM".
- **Nhẹ — "0.0%"** ở ô biến động. Định dạng Việt là "0,0%".
- **Nhẹ — Chân bảng lặp chữ:** "Hiển thị [20] hàng mỗi trang  Hiển thị 1–20 trong tổng số 26". Sửa: "[20] dòng/trang · 1–20 / 26 nhân sự". File: `frontend/src/components/PhanTrang.jsx`.
- **Nhẹ — Hộp lọc** ghi "Đang làm việc (CT + TV)": viết tắt khó hiểu; hộp mở sát mép phải màn hình. Sửa: "Đang làm việc (chính thức + thử việc)".

## `/employees/:id` — Hồ sơ nhân viên

Ảnh: `ho-so-dang-tai.jpg`, `ho-so-tong-quan.jpg`, `ho-so-tong-quan-hop-dong.jpg`, `ho-so-tong-quan-quyen.jpg`, `ho-so-tab-hop-dong.jpg`, `ho-so-tab-thue.jpg`, `ho-so-tab-qua-trinh.jpg`.

Điểm tốt: dữ liệu nhạy cảm che đúng luật (chấm mờ, nút "Xem thông tin nhạy cảm", câu "ghi nhật ký kiểm toán"); nhật ký hoạt động bên phải dễ đọc.

- **Vừa — Thanh "Tổng quan / Hợp đồng & Lương / Thuế / Quyền truy cập / Quá trình công tác" không phải tab.** Thấy: bấm là cuộn trang tới khối (`#hop-dong`, `#qua-trinh`); thanh trôi mất khi cuộn; không tô mục đang xem; bấm "Thuế" ở cuối trang thì khối không lên đầu. Vì sao: người dùng tưởng là tab, bấm mà nội dung không đổi. Sửa: hoặc làm tab thật (mỗi tab một khối), hoặc giữ cuộn nhưng cho thanh dính đầu và tô mục đang xem. File: `frontend/src/pages/HoSoNhanVien.jsx:119`.
- **Vừa — 5 nút trên dải đầu hồ sơ**, nút đỏ cuối chỉ có biểu tượng (là "Cho nghỉ việc"). Vì sao: vượt luật 3 nút; nút nguy hiểm không có chữ, chủ doanh nghiệp không đoán được. Sửa: giữ "Chỉnh sửa hồ sơ" + "Cấp tài khoản"; gom "Chuyển phòng ban", "Xuất PDF", "Cho nghỉ việc" vào menu "Thao tác". File: `frontend/src/pages/HoSoNhanVien.jsx:114-116`.
- **Nhẹ — Ngày lệch:** đầu trang "Gia nhập 17/11/2026", khối Quá trình công tác "18/11/2026 – hiện tại". Có thể do dữ liệu thử; nên kiểm.
- **Nhẹ — Chip quyền lặp "Xem · Nhóm mình quản lý" ba lần** mà không nói xem cái gì. Sửa: ghi tên phần ("CRM: Xem · Nhóm mình quản lý").
- **Nhẹ — "Đăng nhập gần nhất: Chưa có / không có quyền xem"**: hai nghĩa trong một câu. Tách hai trường hợp.
- **Nhẹ — Biểu tượng còi dùng mã màu hex** `text-[#92400e]` (`frontend/src/components/hoSo/TheHoSo.jsx:146`); nên dùng token.

## `/employees/new` — Thêm nhân sự (chỉ xem)

Ảnh: `employees-new.jpg`, `employees-new-duoi.jpg`.

Điểm tốt: mỗi ô có nhãn thật; ô ngày dạng `dd/mm/yyyy`; khung bên phải tóm tắt hồ sơ đang nhập.

- **Vừa — Đường dẫn 4 cấp và chữ tiếng Anh:** "Nhân sự › Quản trị nhân lực › Danh mục nhân sự › Thêm mới nhân sự (Wizard)". Sửa: "Nhân sự › Danh sách nhân viên › Thêm mới". File: `frontend/src/pages/ThemNhanVien.jsx`.
- **Nhẹ — Tiến độ "14% hoàn tất" khi chưa gõ gì.** Sửa: bắt đầu 0%, hoặc hiện "Bước 1/4".
- **Nhẹ — Hai nút huỷ khác tên** ("Huỷ bỏ" trên đầu, "Huỷ" ở chân); vừa có "Lưu bản nháp" vừa có "Tự động lưu bản nháp lúc 09:24". Sửa: một chữ "Huỷ"; bỏ nút "Lưu bản nháp" nếu đã tự lưu.

## `/job-titles` — Danh mục chức danh

Ảnh: `job-titles.jpg`, `job-titles-cuon-giu.jpg`.

Điểm tốt: form thêm nằm cạnh bảng, có ô "Lý do" ghi sổ kiểm toán.

- **Vừa — Chữ kỹ thuật:** nhãn "MODE: CREATE" và mẫu mã "TITLE-ENG-001". Sửa: bỏ nhãn (tiêu đề form đã nói "Thêm chức danh mới"); mẫu "KD-01". File: `frontend/src/pages/DanhMucChucDanh.jsx:128`.
- **Vừa — Ô chọn "Nhóm:" là bộ lọc trải trên trang**, trái mục 9 (phải qua `HopLoc`). Có ít chức danh thì bỏ hẳn.
- **Vừa — Trống mà không chỉ đường.** "Không có chức danh nào" trong khi cả 26 người "Chưa có chức danh". Sửa: "Chưa có chức danh nào. Nhập tên ở khung bên phải để tạo chức danh đầu tiên."
- **Nhẹ — Hai lối thêm:** nút "Thêm chức danh" trên đầu và form luôn mở bên phải.
- **Nhẹ — "Hiển thị 0 / 0 mục"** dùng chữ đơn cách, lệch phong cách.

## `/organization` — Sơ đồ tổ chức

Ảnh: `organization-dang-tai.jpg`, `organization.jpg`, `organization-phuc-dat.jpg`.

Điểm tốt: thẻ phòng ban có số người, khu vực; ghi rõ "2 người chưa xếp phòng ban".

- **Vừa — Công ty đang chọn không lên đầu.** Trang xếp chồng cả 5 công ty; đầu tiên là Công ty Hucabi (0 nhân sự). Phải cuộn rất xa mới tới Phúc Đạt. Sửa: công ty đang chọn ở đầu và mở sẵn; công ty khác thu gọn một dòng (tên + số người). File: `frontend/src/pages/ToChuc.jsx`.
- **Nhẹ — Chữ "Chưa có" màu cam lặp hàng chục lần** (QL phòng ban, QL khu vực) gây nhiễu. Sửa: gom thành một dòng "5 phòng ban chưa có quản lý".
- **Nhẹ — "QL PHÒNG BAN" viết tắt, chip khu vực IN HOA.** Viết đủ "Quản lý phòng ban".
- **Nhẹ — Nút "Thêm" xám như bị tắt** cạnh ô "Thêm người…".

## `/leave` — Nghỉ phép

Ảnh: `leave-lich-thang.jpg`, `leave-danh-sach-don.jpg`.

Điểm tốt: chú giải màu có chữ; ngày "T2 07/12/2026"; ô số phép rõ.

- **Nhẹ — Hai lịch tháng cạnh nhau** (lịch lớn bên trái, lịch nhỏ trong form bên phải). Người dùng không biết chọn ngày ở đâu. Sửa: chọn trên lịch lớn điền vào form, bỏ lịch nhỏ.
- **Nhẹ — Trống "Không có đơn nào."** thiếu bước tiếp. Sửa: "Chưa có đơn nào. Chọn ngày trên lịch để xin nghỉ." (đúng câu mẫu ở mục 8).

## `/calendar` — Lịch làm việc & Ngày lễ

Ảnh: `calendar.jpg`, `calendar-duoi.jpg`.

Điểm tốt: bảng ngày lễ có thứ và căn cứ pháp lý; công chuẩn từng tháng rõ.

- **Vừa — Giờ vào/ra hiện "08:00 AM", "05:00 PM".** Trái luật giờ `HH:mm` 24h (mục 7). Do `<input type="time">` trần theo ngôn ngữ máy. Sửa: ô giờ riêng giống `ONgay`, hoặc hai ô chọn giờ/phút. File: `frontend/src/pages/LichLamViec.jsx:68-69`.
- **Nhẹ — Thẻ trái thừa khoảng trống lớn** dưới "Công chuẩn năm". Nút xoá ngày lễ xám rất nhạt, khó thấy.

## `/daily-reports` — Báo cáo hằng ngày

Ảnh: `daily-reports-phieu-cua-toi.jpg`, `daily-reports-nhom.jpg`, `daily-reports-crm-loi-may-chu.jpg`, `daily-reports-mau.jpg`.

Điểm tốt: chọn ngày có nút lùi/tiến; bảng nhóm có tóm tắt "0/0 người đã nộp".

- **Nặng — Tab "CRM theo ngày" báo "Lỗi máy chủ".** Chỉ hai chữ, không nói làm gì. Gọi `GET /api/bao-cao-ngay/crm/ma-tran`. Sửa: tìm lỗi ở `backend/src/routes/baoCaoNgay.js:58`; câu lỗi nên nói rõ ("Chưa tải được số liệu CRM. Thử lại sau ít phút."). File giao diện: `frontend/src/components/BaoCaoNgayCrm.jsx:124`.
- **Vừa — Trang bó giữa** `max-w-6xl` (`frontend/src/pages/BaoCaoNgay.jsx:355`). Mọi trang khác dùng hết chiều rộng, nên sang trang này bố cục nhảy, hai bên trống lớn ở màn 1920.
- **Vừa — Trống không chỉ đường.** "Vai trò của bạn ở công ty này chưa có mẫu báo cáo hằng ngày" và "Chưa có mẫu." Sửa: kèm nút "Tạo mẫu báo cáo" dẫn sang tab Mẫu.

## `/payroll` — Bảng lương & phiếu lương

Ảnh: `payroll.jpg`, `payroll-thang-11.jpg`. Không mở được bảng lương hay phiếu lương: công ty này chưa tính kỳ nào (12/2026 và 11/2026 đều trống).

Điểm tốt: chọn tháng dạng `mm/yyyy`; câu trống nói rõ tháng.

- **Vừa — Chọn 11/2026, nút vẫn ghi "Tính lương tháng này".** Dễ hiểu là tính tháng hiện tại. Sửa: "Tính lương 11/2026". File: `frontend/src/pages/BangLuong.jsx:94`.
- **Nhẹ — Nút tính lương dùng `nut-chinh`;** mục 6 ghi "Tính lương" là `nut-nhan`.
- **Nhẹ — Trống không nói cần chuẩn bị gì.** Vùng lương chưa gán (xem `/tax`), chưa có chức danh. Sửa: liệt kê việc còn thiếu trước khi tính.
- **Nhẹ — Tên lệch:** menu "Bảng lương & phiếu lương", đường dẫn và H1 "Bảng lương".

## `/tax` — Thuế, bảo hiểm & lương vùng

Ảnh: `tax.jpg`, `tax-bieu-thue.jpg`.

Điểm tốt: số định dạng VN (5.310.000 đ), ghi căn cứ nghị định; ô tính thử thuế dính bên phải.

- **Vừa — Vùng lương của công ty và khu vực đều "Chưa gán" mà không cảnh báo.** Vùng ảnh hưởng lương tối thiểu và bảo hiểm. Sửa: nhãn vàng "Chưa gán vùng — bảng lương sẽ không kiểm được lương tối thiểu".
- **Nhẹ — Ô tính thử "25000000"** không tách nghìn; bảng thuế viết "tr" thay "triệu".

## `/roles` — Phân quyền & Vai trò

Ảnh: `roles.jpg`, `roles-quan-ly-cong-ty.jpg`, `roles-ma-tran-duoi.jpg`.

Điểm tốt: mỗi quyền có câu giải thích tiếng Việt; quyền nhạy cảm có khoá đỏ; thanh tiến độ "5/5 kích hoạt" theo phần.

- **Vừa — Chữ kỹ thuật và tiếng Anh:** "Phân quyền (RBAC)", "Nhân bản quyền (Clone)", mã quyền `nhan_vien.xem` dưới mỗi ô, mô tả "vào module Marketing". Sửa: bỏ chữ trong ngoặc; giấu mã quyền (hiện khi rê chuột). File: `frontend/src/pages/PhanQuyen.jsx`.
- **Vừa — Ma trận rất dài, nút "Lưu ma trận phân quyền" chỉ ở đầu trang.** Sửa xong ở cuối phải cuộn ngược lên. Sửa: thanh lưu dính đáy khi có thay đổi chưa lưu.
- **Nhẹ — Khung giải thích phạm vi** chữ 11px dày đặc ở góc phải. Nên là dòng gợi ý ngắn + liên kết "Xem giải thích".
- **Nhẹ — Biểu tượng thùng rác nằm trong thẻ vai trò** (đã ghi ở nợ mục 16 của `docs/05`).

## `/audit-log` — Nhật ký kiểm toán & truy cập

Ảnh: `audit-log-loi-may-chu.jpg`, `audit-log-dang-nhap-sai-loi-cu.jpg`.

Điểm tốt: tab theo loại rõ; bảng "Đăng nhập sai" có giờ `HH:mm dd/mm/yyyy`, liên kết tới người.

- **Nặng — Tab mặc định "Tất cả" lỗi.** `GET /api/nhat-ky?trang=1` chờ hơn 15 giây rồi trả **500**. Trang hiện "Lỗi máy chủ", khung chờ vẫn nhấp nháy mãi. Tab "Đăng nhập sai" thì trả 200 sau ~10 giây. Nghi truy vấn "tất cả" quá nặng. File: `backend/src/routes/nhatKy.js:24`.
- **Nặng — Lỗi cũ không tắt.** Đổi sang tab có dữ liệu, bảng hiện đúng nhưng dòng đỏ "Lỗi máy chủ" vẫn nằm trên. Khi lỗi, `kq` vẫn `null` nên khung chờ chạy mãi. Sửa: `setLoi('')` mỗi lần gọi lại; khi lỗi thì thôi hiện khung chờ. File: `frontend/src/pages/NhatKy.jsx:21-23`.
- **Nhẹ — Cột "Lý do / chi tiết" là chuỗi trình duyệt thô** ("127.0.0.1 · Mozilla/5.0 (Windows NT 10.0…"). Rút còn "Máy Windows · 127.0.0.1". "Người thực hiện: Hệ thống" ở đăng nhập sai dễ hiểu nhầm; nên ghi "Không rõ (sai mật khẩu)".
- **Nhẹ — Không có tìm kiếm, lọc theo người hay ngày.** Nhật ký sẽ dài nhanh.

## `/thung-rac` — Thùng rác

Ảnh: `thung-rac.jpg`.

Điểm tốt: mỗi dòng có lý do xoá, người xoá, giờ; nút "Khôi phục" rõ; câu giải thích dưới bảng.

- **Nhẹ — Đầu cột "MODULE · CÔNG TY".** Đổi "Phần · Công ty".
- **Nhẹ — Không nói thẻ nằm trong thùng rác bao lâu** và ai xoá hẳn được.

## `/settings` — Cấu hình công ty

Ảnh: `settings.jpg`, `settings-ai-he-sinh-thai.jpg`. **Trang không có tab**: là một trang dài gồm Thông tin công ty, Mẫu in, Trợ lý AI, Hệ sinh thái.

Điểm tốt: mẫu in có ô cho từng chữ trên tờ báo giá; khối AI ghi rõ "dữ liệu gửi tới Claude (Anthropic)".

- **Vừa — "Phân hệ đã bật: —"** trong khi App Hub cho thấy 12 phân hệ đang kích hoạt. Số liệu sai làm mất tin. File: `frontend/src/pages/CauHinhCongTy.jsx:181` (đọc `hst.phan_he`, có thể backend không trả trường này).
- **Vừa — Thẻ "Thông tin công ty" giãn cao theo cột phải**, khoảng trống lớn dưới nút "Lưu cấu hình". Cột phải (360px) lại chứa form Mẫu in rất dài; luật mục 4 dành cột phải cho thông tin phụ. Sửa: Mẫu in thành một thẻ rộng dưới Thông tin công ty, hoặc chia tab.
- **Nhẹ — "Hạn mức token / tháng" = 2000000**, không tách nghìn; chữ "token", "Mã workspace". Sửa: "Hạn mức trợ lý AI / tháng: 2.000.000".
- **Nhẹ — Mẫu chữ "HOÁ ĐƠN BÁN HÀN" bị cắt** trong ô hẹp.

## `/workflows` — Quy trình liên module

Ảnh: `workflows.jpg`, `workflows-danh-muc.jpg`.

Điểm tốt: thẻ phần có các bước dạng chip, ghi công ty đang dùng.

- **Vừa — Chữ "module" ở H1, menu và tiêu đề khối:** "Quy trình liên module", "Danh mục module", "Tạo module tự tạo". Mục 4 CLAUDE.md dặn tránh chữ này. Sửa: "Quy trình liên phần", "Danh mục phần", "Tạo phần mới". File: `frontend/src/pages/QuyTrinh.jsx`, `frontend/src/lib/phanHe.js`.
- **Vừa — Hai thẻ quy trình tên "1", mô tả "—"; một thẻ ghi "Canvas trống".** Không có tiêu đề nhóm "Quy trình" như nhóm "Khối". Sửa: tiêu đề nhóm; tên trống thì hiện "Quy trình chưa đặt tên"; "Canvas trống" → "Chưa có bước nào".
- **Nhẹ — Chấm màu trước mỗi bước** dùng màu trạng thái để trang trí (đỏ cho "Huỷ", xanh cho "Hoàn thành" thì đúng; xám/xanh lam lẫn lộn ở bước giữa).

## `/signup` — Đăng ký Workspace mới (chỉ xem)

Ảnh: `signup.jpg`, `signup-duoi.jpg`.

Điểm tốt: form gọn, có độ mạnh mật khẩu, câu đồng ý theo NĐ 13/2023.

- **Vừa — Đang đăng nhập mà mở trang rời khung app**, đầu trang mời "Đã có tài khoản? Đăng nhập ngay →", không có đường quay về App Hub. Sửa: nếu đã đăng nhập thì có nút "Quay lại" về App Hub; hoặc bỏ mục này khỏi menu Hệ thống. File: `frontend/src/pages/DangKyWorkspace.jsx`.
- **Vừa — Chữ tiếng Anh:** "Workspace", "Quản trị Nhân sự (HRM)", "Phân quyền & RBAC", "ENTERPRISE PLATFORM" (trong app ghi "ENTERPRISE CORE").
- **Nhẹ — Thanh 4 bước trên đầu nhưng cả form nằm một trang;** danh sách phân hệ ở bước 3 khác danh sách App Hub (13 phân hệ).

## Nút chung: Bộ lọc, "?", chuông, Tin nhắn

Ảnh: `employees-bo-loc.jpg`, `chung-nut-hoi.jpg`, `chung-huong-dan-trang.jpg`, `chung-chuong-thong-bao.jpg`, `chung-tin-nhan.jpg`.

Điểm tốt: "?" mở menu nhỏ rồi ngăn "Hướng dẫn trang này" theo từng trang, có bước đánh số; Bộ lọc đúng mục 9.

- **Vừa — Bảng chuông cao hơn màn hình, ba vùng cuộn lồng nhau** (Đề nghị đổi hạn, Xưởng cần xử lý, Thông báo). Có nút "Xem & duyệt" / "Từ chối" ngay trong bảng: dễ bấm nhầm. Mở chuông làm trang xê dịch sang trái (thanh cuộn ẩn). Sửa: giới hạn cao bằng màn hình, một vùng cuộn; nút duyệt chuyển vào trang chi tiết; giữ chỗ thanh cuộn (`scrollbar-gutter: stable`). File: `frontend/src/components/ChuongThongBao.jsx`.
- **Nhẹ — Khung Tin nhắn trống ghi "Bấm ✎ để nhắn"** dùng ký tự thay biểu tượng (mục 14).

---

## 5 việc nên sửa trước nhất

1. **Nhật ký kiểm toán:** sửa lỗi 500 của `GET /api/nhat-ky` (tab mặc định) và xoá lỗi cũ khi đổi tab (`backend/src/routes/nhatKy.js`, `frontend/src/pages/NhatKy.jsx`). Đây là trang kiểm soát quyền và dữ liệu khách.
2. **Báo cáo hằng ngày:** sửa "Lỗi máy chủ" ở tab "CRM theo ngày" (`/api/bao-cao-ngay/crm/ma-tran`), viết câu lỗi dễ hiểu.
3. **Câu nhật ký dễ đọc ở App Hub:** bỏ tên cột thô và giờ ISO, dùng cách viết đã có ở hồ sơ nhân viên.
4. **Cuộn về đầu khi đổi trang** (một chỗ trong khung `App.jsx`, sửa cho mọi trang).
5. **Dọn chữ kỹ thuật/tiếng Anh** trên các trang Hệ thống: "module", "RBAC", "Clone", "MODE: CREATE", "Wizard", "Workspace", "token"; kèm sửa giờ 12h ở Lịch làm việc.
