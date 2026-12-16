# Soát giao diện: Marketing, Không gian chung, Sự kiện – Lịch lắp đặt, Kế hoạch phòng ban, thành phần chung

- Ngày soát: 07/12/2026. Người soát: phiên Claude Code (chỉ xem, không tạo / sửa / xoá gì).
- Máy: Chrome, cửa sổ 1920×1080, vùng xem thật 1904×929, thanh bên 264px. Web dev `http://localhost:5174`.
- Tài khoản: Nguyễn Quản Trị (quản trị hệ sinh thái). Công ty: Công ty Nhôm Kính Phúc Đạt (không đổi).
- Ảnh: `docs/nghien-cuu/giao-dien/anh/marketing-chung/` (51 ảnh). Ảnh chụp ở khung 1568×765 (Chrome thu nhỏ từ 1904×929).
- Tiêu chí: `docs/05-quy-tac-giao-dien.md` (gọi tắt "QT"), `design/stitch-erp/DESIGN.md`, token `frontend/src/index.css`.
- **Lưu ý môi trường:** lúc soát có 4 phiên cùng gọi API. Máy chủ có lúc trả lời 4–6,5 giây, có request treo ~30 giây.
  Vài lỗi "Lỗi máy chủ" dưới đây có thể do máy chủ quá tải. Nhưng cách giao diện xử lý lỗi (khung chờ không tắt, lỗi không tự xoá) là lỗi thật của giao diện.
- Console: không có lỗi JavaScript ở mọi trang đã vào. Lỗi chỉ ở mạng (HTTP 500, ghi ở từng trang).

## Bảng tóm tắt

| Trang | Điểm (1–5) | Lỗi nặng nhất |
|---|---|---|
| Marketing – Kanban | 3 | Hai cột thẻ chiếm 1/3 bề ngang, 2/3 còn lại trống |
| Marketing – Tổng quan | 3 | Số liệu tự mâu thuẫn ("Đã chốt 0 đ" nhưng "154 thẻ · tỷ lệ chốt 100%") |
| Marketing – Danh sách | 3 | Cột "Giá trị" để trống, nơi khác ghi "Chưa định giá" / "Chưa nhập" |
| Marketing – Hoạt động | 3 | Ô trống chỉ ghi "Trống", không nói làm gì tiếp |
| Marketing – ngăn chi tiết thẻ | 2 | Bấm nút "Thao tác" không mở được gì; tab Facebook vừa "Lỗi máy chủ" vừa "Chưa có tin nhắn" |
| Mạng xã hội – Nhắn tin (Facebook) | 1 | Hộp thư lỗi 500 sau ~30 giây; 4 ô số liệu ở khung chờ mãi mãi |
| Mạng xã hội – Danh bạ | 3 | Không có số đếm, không phân trang; nút chat nổi che nút "Sửa" |
| Mạng xã hội – Tự động | 3 | 8 nút chính "Lưu tự động" trên một màn; chữ "lead" tiếng Anh |
| Mạng xã hội – Cài đặt | 2 | Chữ kỹ thuật ("máy chủ còn thiếu 3 biến", "kiểm token"); thẻ chỉ rộng nửa màn |
| Mạng xã hội – Zalo | 3 | Hai hàng tab cùng tô xanh đậm, không rõ cái nào là chính |
| Không gian chung (5 kiểu xem) | 3 | Dải số liệu tiền ("Giá trị đang theo", "Đã chốt tháng này") vô nghĩa với việc nội bộ |
| Sự kiện – Kanban | 2 | "Lỗi máy chủ" vẫn hiện dù thẻ đã tải xong |
| Sự kiện – Lịch | 2 | Chip sự kiện không giờ, không người, cùng một màu; lịch bị đẩy xuống dưới nếp gấp |
| Sự kiện – Danh sách | 3 | Cột Loại sự kiện, Giờ bắt đầu, Địa điểm, Giờ kết thúc đều "—" |
| Sự kiện – ngăn chi tiết thẻ | 3 | Thanh tab tràn, hiện thanh cuộn ngang ở màn 1904px |
| Kế hoạch phòng ban – Kanban | 3 | Ô tìm ghi "Tìm tên khách, SĐT…" trong bảng kế hoạch nội bộ |
| Kế hoạch – Bảng tuần | 2 | Ô ngày hiện kiểu Mỹ `12/07/2026`, `11/30/2026` (trái QT mục 7) |
| Thành phần chung – hộp chọn phân hệ | 4 | Mở ra chồng lên danh sách cũ phía sau |
| Thành phần chung – ô tìm thanh đầu | 2 | Ô "Tìm nhân viên" không gợi ý gì khi gõ; vào trang phân hệ thì thành "Tìm thẻ" |
| Thành phần chung – chuông thông báo | 3 | Ba vùng cuộn lồng nhau trong một bảng; bảng tràn khỏi đáy màn |
| Thành phần chung – nút "?" Trợ giúp | 2 | Ghi phím tắt "/ Tìm nhân viên" sai ở trang phân hệ; hướng dẫn viết như đặc tả kỹ thuật |
| Thành phần chung – Tin nhắn | 3 | Dùng ký tự "✎" làm biểu tượng (trái QT mục 14) |
| Thành phần chung – Trợ lý AI | 2 | Báo "Máy chủ chưa cấu hình khoá AI" (chữ kỹ thuật), trong khi "?" lại khuyên hỏi AI |
| Thành phần chung – ẩn menu | 3 | Thanh bên thu gọn chỉ còn biểu tượng, rê chuột không có tên |

---

## 1. Marketing – Kanban

- URL: `/modules/marketing` (= `?view=kanban`)
- Ảnh: `anh/marketing-chung/marketing-kanban.jpg`, `marketing-bo-loc.jpg`, `marketing-loi-con-sot.jpg`
- Điểm tốt: bộ lọc đúng chuẩn HopLoc (nút "Bộ lọc" → hộp kéo được, có "Xong", "Xoá bộ lọc"). Thẻ gọn: tên, SĐT, trang nguồn, giá trị, số bình luận.

**Vừa**
- Thấy: chỉ 2 cột (Mới, Đang tư vấn), mỗi cột ~245px. 2/3 bề ngang bên phải trống trơn.
  Vì sao: màn lớn mà nội dung dồn một góc, nhìn như trang chưa tải xong.
  Đề xuất: khi ít cột, cho cột giãn đều (`flex-1`, tối đa ~420px), hoặc đặt cột "Kết thúc trong kỳ" gọn ở bên phải.
  File: `frontend/src/components/module/Kanban.jsx`.
- Thấy: dải số liệu ghi "ĐÃ CHỐT THÁNG NÀY 0 đ · 154 thẻ · tỷ lệ chốt 100%". "THẺ ĐANG MỞ 1 · +4 thẻ mới hôm nay".
  Vì sao: chủ doanh nghiệp đọc không hiểu: chốt 154 thẻ mà 0 đồng? 4 thẻ mới mà chỉ 1 thẻ mở? Marketing không bán, nên "chốt" và "đồng" dễ hiểu sai.
  Đề xuất: với Marketing, đổi ô thành "Đã chuyển CRM tháng này: 154 thẻ"; bỏ ô tiền. Ghi chú "+4 mới hôm nay (3 đã chuyển CRM)".
  File: `frontend/src/pages/ModulePage.jsx` dòng ~615–625 (mảng ô số liệu dùng chung mọi phân hệ).
- Thấy: sau khi một lần tải lỗi, dải đỏ "Lỗi máy chủ" vẫn nằm đó khi thẻ đã tải lại thành công (ảnh `marketing-loi-con-sot.jpg`).
  Vì sao: người dùng tưởng dữ liệu đang sai.
  Đề xuất: trong `tai()` khi thành công thì `setLoi('')`.
  File: `frontend/src/pages/ModulePage.jsx` dòng 262–266 (`.then` không xoá `loi`).

**Nhẹ**
- Thấy: ô tìm ở thanh đầu ("Tìm thẻ theo tên, SĐT, #số…") và ô tìm trong trang ("Tìm tên khách, SĐT, mã #số…") cùng hiện.
  Vì sao: hai ô gần giống nhau, không rõ khác gì. Đề xuất: ghi rõ ô thanh đầu là "Tìm ở mọi phân hệ"; hoặc ẩn một ô. File: `layouts/AppLayout.jsx` dòng ~172.
- Thấy: cột trống ghi "Thả thẻ vào đây". Vì sao: QT mục 8 muốn câu nói vì sao trống + làm gì. Đề xuất: "Chưa có khách đang tư vấn. Kéo thẻ từ cột Mới sang."
- Thấy: trạng thái máy chủ hiện hai lần (thanh đầu và chân trang). Đề xuất: giữ một chỗ. File: `layouts/AppLayout.jsx`.
- Thấy: hộp lọc dùng ô chọn gốc của trình duyệt (`<select>`), khác kiểu các ô khác. Nhẹ, chấp nhận được.

Console: không lỗi.

## 2. Marketing – Tổng quan

- URL: `/modules/marketing?view=overview`
- Ảnh: `marketing-tong-quan.jpg`, `marketing-tong-quan-giua.jpg`, `marketing-tong-quan-cuoi.jpg`, `marketing-tong-quan-dang-tai.jpg`
- Điểm tốt: có khung chờ đúng QT; có dòng nói rõ kỳ so sánh (01/12 – 31/12 so với 01/11 – 30/11); ô "Cần xử lý ngay" trống có câu dễ hiểu.

**Vừa**
- Thấy: kỳ không thống nhất. Ô số theo tháng, khối "Nguồn" theo "30 ngày gần nhất". Facebook 485 thẻ, nhưng "Mới trong kỳ" 155. Không có nút đổi kỳ.
  Vì sao: hai con số cạnh nhau, khác kỳ, người xem dễ cộng trừ sai.
  Đề xuất: mọi khối theo cùng một kỳ, có ô chọn kỳ ở đầu trang (QT mục 9: chọn kỳ không phải bộ lọc, để ngoài).
  File: `frontend/src/components/module/TongQuan.jsx`.
- Thấy: khối "Hoạt động gần đây" chỉ chiếm nửa trái, nửa phải trống suốt một màn dài (ảnh `-cuoi`). Các dòng lặp "Hệ thống tạo thẻ / chuyển giai đoạn" cho cùng một khách.
  Đề xuất: gộp hai dòng của cùng khách thành một ("Hệ thống tạo thẻ và chuyển CRM"); đặt khối này cạnh "Theo người phụ trách" để lấp cột phải.
- Thấy: tải lâu (khung chờ > 4 giây), chỉ 4 khối chờ nhưng trang thật có 5 ô số + 6 khối. Nhẹ.

**Nhẹ**
- Thấy: "TỈ LỆ" ở đây, "tỷ lệ" ở Kanban. Đề xuất: chọn một cách viết ("tỷ lệ").
- Thấy: chữ tiếng Anh "LEAD THEO TRANG / OA". Đề xuất: "Khách theo trang Facebook / Zalo".
- Thấy: hai hàng khối trên và dưới không thẳng cột (hàng trên chia ~877/897, hàng dưới ~934/955). Đề xuất: dùng chung một lưới.

Console: không lỗi.

## 3. Marketing – Danh sách

- URL: `/modules/marketing?view=list`
- Ảnh: `marketing-danh-sach.jpg`
- Điểm tốt: bảng rộng đủ, có "Cột" và "Xuất CSV", ngày đúng dd/mm/yyyy, chân bảng ghi "Đang hiển thị 1 thẻ".

**Vừa**
- Thấy: cột "Giá trị" để trắng. Thẻ Kanban ghi "Chưa định giá", ngăn chi tiết ghi "Chưa nhập".
  Vì sao: ba chỗ ba cách nói cho cùng một trạng thái; ô trắng tưởng lỗi.
  Đề xuất: một cách nói ở cả ba nơi ("Chưa định giá"); ô bảng hiện "—" xám.
  File: `pages/ModulePage.jsx` (cột bảng), `components/module/ChiTietBanGhi.jsx` (khối Thông tin).
- Thấy: "Số ngày ở giai đoạn" = 2, nhưng thẻ Kanban ghi "1 ngày".
  Vì sao: hai số khác nhau cho người đọc cùng một khách. Đề xuất: nếu "1 ngày" ở thẻ là "lần liên hệ cuối", thêm chữ hoặc tooltip rõ.

**Nhẹ**
- Thấy: cột Nguồn bị cắt "Nhà máy gia công Tủ bếp I…" trong khi cột Tên thẻ thừa chỗ. Đề xuất: chia lại độ rộng cột.

Console: không lỗi.

## 4. Marketing – Hoạt động

- URL: `/modules/marketing?view=activity`
- Ảnh: `marketing-hoat-dong.jpg`
- Điểm tốt: chia cột theo hạn (Quá hạn / Hôm nay / 7 ngày tới / Sau đó / Chưa có hạn), màu đầu cột có kèm chữ.

**Nhẹ**
- Thấy: cột trống chỉ ghi "Trống". Đề xuất: "Không có thẻ quá hạn." (QT mục 8).
- Thấy: nhãn nhóm "MỚI" nhỏ (11px) ngay trên thẻ, dễ lẫn với nhãn thẻ. Đề xuất: thêm khoảng cách / gạch phân nhóm.

Console: không lỗi.

## 5. Marketing – ?view=lich

- URL: `/modules/marketing?view=lich` (Marketing không bật Lịch nên không có tab, chỉ vào bằng URL)
- Ảnh: `marketing-lich-loi-may-chu.jpg`, `chung-tai-lai-menu-sai.jpg`
- **Vừa**: gõ URL này thì không tab nào sáng, khung chờ đứng mãi, sau ~10 giây hiện "Lỗi máy chủ" trơn.
  Đề xuất: kiểu xem không bật thì tự về Kanban; lỗi dùng `BaoLoi` có lời giải thích và nút "Thử lại", và tắt khung chờ khi đã lỗi.
  File: `pages/ModulePage.jsx` dòng 497 (lọc tab) và chỗ chọn `che`.
- **Nhẹ**: lúc tải lại trang, thanh bên hiện "Trang chủ" với 3 phân hệ (Nhân sự, Thu mua, Hệ thống) trong khi URL đang là Marketing, rồi mới nhảy đúng (ảnh `chung-tai-lai-menu-sai.jpg`). Trang chủ cũng hiện "Tất cả (5)" rồi mới thành 13 (ảnh `chung-trang-chu-dang-tai.jpg`).
  Đề xuất: khi danh sách phân hệ chưa tải xong, hiện khung chờ ở thanh bên thay vì danh sách thiếu.

## 6. Marketing – ngăn chi tiết thẻ

- URL: `/modules/marketing?view=kanban&record=<id>` (thẻ #444 Ái Lý)
- Ảnh: `marketing-the-dang-tai.jpg`, `marketing-the-phat-sinh.jpg`, `marketing-the-facebook-loi.jpg`, `marketing-the-thanh-vien.jpg`, `marketing-the-binh-luan.jpg`, `marketing-the-lich-su.jpg`, `marketing-the-quy-trinh-kpi.jpg`
- Điểm tốt: bố cục đúng QT mục 4 (cột thông tin trái, tab bên phải); thanh tiến trình rõ; ngăn rộng ~60% màn, đủ đọc.

**Nặng**
- Thấy: bấm chuột vào nút "Thao tác 4" thì **không mở gì**. Chỉ rê chuột lên mới xoè quạt (ảnh `su-kien-the-quat-thao-tac.jpg`).
  Vì sao: rê chuột đã đặt `mo = true`, cú bấm chạy `setMo(!mo)` nên đóng ngay. Người dùng bấm (thói quen) sẽ nghĩ nút hỏng. Trên máy cảm ứng không có rê chuột.
  Đề xuất: `onClick={() => setMo(true)}` khi đã mở do rê, hoặc bỏ mở bằng rê chuột, chỉ mở khi bấm.
  File: `frontend/src/components/module/ChiTietBanGhi.jsx` dòng 141, 170, 173 (`MenuTron`).
- Thấy: tab Facebook hiện cùng lúc "Lỗi máy chủ" và "Chưa có tin nhắn." Trong khi thẻ ở Kanban có huy hiệu đỏ "2" (2 tin chưa đọc).
  Vì sao: người dùng tin là khách chưa nhắn gì, bỏ sót khách. Lỗi do request `/api/hop-thu…` trả 500 (xem mục 7).
  Đề xuất: khi lỗi thì không hiện câu "Chưa có tin nhắn"; hiện "Chưa tải được tin nhắn. Thử lại" kèm nút.
  File: `components/mxh/HopThu.jsx` (khối hội thoại, `loi` và `d`).

**Vừa**
- Thấy: menu quạt "Thao tác" đặt "Huỷ" và "Xoá thẻ" (đỏ) sát "Đổi phụ trách", "Chuyển công ty"; quạt to ~330px che cả tiến trình.
  Vì sao: dễ bấm nhầm thao tác nguy hiểm; kiểu menu lạ so với phần còn lại của web (QT mục 6 coi "Thao tác" là menu thường).
  Đề xuất: dùng menu thả xuống thường, mục nguy hiểm tách xuống cuối có vạch ngăn, luôn qua hộp xác nhận.
- Thấy: khối "Chia lead cho công ty" lặp ở đầu **mọi** tab (Phát sinh, Facebook, Thành viên…), luôn chiếm ~100px.
  Đề xuất: chỉ hiện ở tab Phát sinh hoặc chuyển vào "Thao tác"; đổi chữ thành "Chuyển khách cho công ty khác".
- Thấy: tab mặc định khi mở thẻ Marketing là "Phát sinh" (đa số trống). Đề xuất: Marketing mở tab Facebook (hội thoại) trước.
- Thấy: tab đang chọn tô nền navy đen, khác kiểu tab xanh ở đầu trang và ở Mạng xã hội. Đề xuất: một kiểu tab cho cả web.

**Nhẹ**
- Thấy: lúc tải, đường dẫn ghi "Marketing › #" (dấu # trơn). Đề xuất: hiện khung chờ nhỏ thay vì "#".
- Thấy: "Tạo bởi — · 09:42 05/12/2026" (gạch ngang thay tên). Đề xuất: "Tạo tự động từ Facebook · 09:42 05/12/2026".
- Thấy: tab Bình luận trống dùng emoji "👋" (QT mục 14 cấm emoji). File: `components/module/khoi/KhoiBinhLuan.jsx` dòng 692.
- Thấy: tab Lịch sử chỉ ghi "Sửa thông tin", không nói sửa gì. Đề xuất: ghi trường và giá trị cũ → mới.
- Thấy: nút chat nổi góc dưới phải đè lên ngăn chi tiết. Đề xuất: ẩn nút chat khi ngăn chi tiết mở, hoặc chừa lề dưới.

Console: không lỗi JS. Mạng: `/api/hop-thu…` 500.

## 7. Mạng xã hội – Nhắn tin (Facebook)

- URL: `/modules/marketing/social` (tab Nhắn tin, kênh Facebook)
- Ảnh: `mxh-hop-thu-dang-tai-lau.jpg`, `mxh-hop-thu-loi-500.jpg`
- Điểm tốt: bố cục hai cột hộp thư quen thuộc; ô tìm để ngoài, lọc qua nút "Lọc hội thoại".

**Nặng**
- Thấy: vào trang, khung chờ đứng ~30 giây. Rồi `/api/hop-thu?…kenh=facebook` và `/api/hop-thu/thong-so…` đều trả **500**.
  Danh sách hiện dải "Lỗi máy chủ"; 4 ô số liệu phía trên **ở khung chờ mãi mãi**.
  Vì sao: đây là chỗ nhân viên Marketing làm việc chính, không đọc được tin khách. Khung chờ không bao giờ tắt làm người dùng ngồi chờ.
  Đề xuất: (1) backend: tìm vì sao hộp thư Facebook trả 500 (chưa rõ; trang Cài đặt báo "máy chủ còn thiếu 3 biến" cấu hình Meta, có thể liên quan);
  (2) `taiTs` đang `.catch(() => {})` nuốt lỗi → đặt `setTs(false)` và hiện "Chưa tải được số liệu"; (3) lỗi hộp thư dùng `BaoLoi` có nút "Thử lại".
  File: `frontend/src/components/mxh/HopThu.jsx` dòng 109 (khung chờ ô số), 174–178 (`taiTs` nuốt lỗi), 162.

**Vừa**
- Thấy: đầu trang kiểu `DauTrang` (đường dẫn + H1 + gạch chân), còn trang Marketing chính kiểu khác (H1 + tab viên thuốc, không đường dẫn).
  Vì sao: hai trang cùng phân hệ, hai kiểu đầu trang (QT mục 4, mục 0.1).
  Đề xuất: chọn một kiểu cho mọi trang phân hệ. File: `pages/MangXaHoi.jsx`, `pages/ModulePage.jsx`.
- Thấy: hai nhóm tab cạnh nhau (Facebook | Zalo) và (Nhắn tin | Danh bạ | Tự động | Cài đặt), cả hai cùng tô xanh đậm khi chọn.
  Đề xuất: kênh là ô chọn nhỏ hoặc tab gạch chân; chỉ nhóm chức năng tô đậm.

Console: không lỗi JS. Mạng: 4 request 500 (`/api/hop-thu`, `/api/hop-thu/thong-so`, mỗi cái 2 lần vì chế độ dev).

## 8. Mạng xã hội – Danh bạ

- URL: `/modules/marketing/social?tab=contacts`
- Ảnh: `mxh-danh-ba.jpg`, `mxh-zalo-danh-ba.jpg`
- Điểm tốt: mỗi dòng nói rõ "Chưa có SĐT · trang · nhắn lúc"; có lối tắt "#365" sang thẻ; Zalo trống có câu dễ hiểu.

**Vừa**
- Thấy: tải ~30 giây mới hiện; không có số đếm khách, không phân trang, không avatar.
  Đề xuất: dòng đầu "120 khách"; dùng `PhanTrang`; thêm `ChuCai` làm avatar.
- Thấy: nút chat nổi đè lên nút "Sửa" ở dòng cuối màn. Đề xuất: chừa lề dưới bằng chiều cao nút nổi.

**Nhẹ**
- Thấy: cột nút lệch nhau (dòng có "#365 Nhắn tin Sửa", dòng chỉ có "Sửa"). Đề xuất: cột cố định cho mã thẻ và nút.

## 9. Mạng xã hội – Tự động

- URL: `/modules/marketing/social?tab=automation`
- Ảnh: `mxh-tu-dong.jpg`, `mxh-tu-dong-cuoi.jpg`
- Điểm tốt: công tắc có chữ "Đang chạy" đi kèm; nhật ký có giờ đúng định dạng và nhãn Xong / Bỏ qua.

**Vừa**
- Thấy: mỗi trang Facebook một thẻ cấu hình, mỗi thẻ một nút navy "Lưu tự động" → 8 nút chính trên một màn (QT mục 6: tối đa 1 nút chính mỗi vùng).
  Đề xuất: lưu ngay khi tích (như công tắc phía trên), hoặc một nút "Lưu thay đổi" chung dính đáy.
- Thấy: "Tắt tất cả" là nút thường, bấm một cái tắt tự động của 8 trang.
  Đề xuất: nút `nut-huy` + hộp xác nhận ghi rõ "8 trang sẽ ngừng tạo thẻ tự động".
- Thấy: nhật ký lặp cặp "Xong Lấy tên khách" + "Bỏ qua Tạo lead Chờ SĐT" cho mỗi khách, làm loãng.
  Đề xuất: ẩn dòng "Bỏ qua" mặc định, có nút "Hiện cả bước bỏ qua".

**Nhẹ**
- Thấy: chữ "Lead khi có tên + SĐT", "Tạo lead", "Báo lead mới". Đề xuất: "khách tiềm năng" hoặc "thẻ khách".
- Thấy: nút chat nổi đè công tắc của trang cuối danh sách.

## 10. Mạng xã hội – Cài đặt

- URL: `/modules/marketing/social?tab=settings`
- Ảnh: `mxh-cai-dat.jpg`
- Điểm tốt: mỗi trang có nhãn "Đang nhận tin" và nút "Kiểm tra kết nối".

**Vừa**
- Thấy: chữ kỹ thuật: "Cấu hình app Meta — máy chủ còn thiếu 3 biến", "ID 660387407158210 · kiểm token 16:19 18/11/2026".
  Vì sao: chủ doanh nghiệp không hiểu "biến", "token"; không biết có cần làm gì không.
  Đề xuất: "Kết nối Facebook chưa đủ cấu hình — nhờ kỹ thuật kiểm (3 mục còn thiếu)"; "Kiểm lần cuối 16:19 18/11/2026"; ẩn ID vào "Chi tiết".
- Thấy: thẻ chỉ rộng ~876px (nửa màn), nửa phải trống. Đề xuất: 2 cột thẻ trang hoặc cho thẻ giãn.
- Thấy: nút "Gỡ" (ngắt kênh) kiểu nút phụ trắng, cạnh nhãn xanh. Đề xuất: `nut-huy` + xác nhận (QT mục 6).

**Nhẹ**
- Thấy: ô chọn công ty bị cắt chữ "Công ty Nhôm Kính Phúc…". Đề xuất: ô rộng hơn hoặc tooltip.
- Thấy: ô chọn dùng `<select>` gốc. Nhẹ.

## 11. Mạng xã hội – Zalo (Nhắn tin)

- URL: `/modules/marketing/social?tab=inbox&channel=zalo`
- Ảnh: `mxh-zalo-hop-thu.jpg`
- Điểm tốt: trống có câu đúng QT ("Chưa có hội thoại. Khách nhắn tới OA đã nối sẽ hiện ở đây.").
- **Nhẹ**: chữ "OA", "ĐÃ CÓ LEAD", "CHƯA CÓ LEAD". Đề xuất: "Trang Zalo", "Đã có thẻ khách", "Chưa có thẻ khách".
- **Nhẹ**: 4 ô số đều 0 vẫn tô màu và biểu tượng đậm. Có thể giữ, nhưng nên ghi "Chưa nối Zalo" nếu đúng là chưa nối.

## 12. Không gian chung

- URL: `/modules/khong_gian_chung` (Kanban), `?view=overview`, `?view=list`, `?view=lich`
- Ảnh: `kgc-kanban.jpg`, `kgc-tong-quan.jpg`, `kgc-danh-sach.jpg`, `kgc-lich.jpg`
- Công ty này **không có thẻ** ở Không gian chung, nên không mở được thẻ nào. Không đổi công ty theo luật.
- Điểm tốt: đủ 5 kiểu xem; lịch tháng rõ, hôm nay khoanh xanh, Chủ nhật chữ đỏ.

**Vừa**
- Thấy: dải số liệu có "GIÁ TRỊ ĐANG THEO 0 đ", "ĐÃ CHỐT THÁNG NÀY 0 đ"; ô tìm ghi "Tìm tên khách, SĐT…".
  Vì sao: Không gian chung là việc nội bộ (giao việc giữa phòng), không có khách, không có tiền. Chữ sai ngữ cảnh làm người dùng bối rối.
  Đề xuất: ô số liệu và chữ ô tìm lấy theo loại phân hệ (cấu hình `module.chuc_nang`); phân hệ không có tiền thì bỏ ô tiền.
  File: `pages/ModulePage.jsx` dòng ~615–625 và ô tìm trong trang. (Lỗi này lặp ở Sự kiện và Kế hoạch.)
- Thấy: trống ở mọi kiểu xem chỉ ghi "Thả thẻ vào đây" / "Không có bản ghi nào." / lịch trắng.
  Đề xuất: một câu chung "Chưa có việc nào ở Không gian chung. Bấm Tạo thẻ để giao việc cho phòng khác." kèm nút.

**Nhẹ**
- Thấy: "Tỉ lệ hoàn thành —" đúng (không bịa 0%). Tốt. Nhưng "Xuất CSV" vẫn bấm được khi bảng trống. Đề xuất: làm mờ.
- Thấy: Tổng quan tải chậm (khung chờ > 6 giây).

Console: không lỗi.

## 13. Sự kiện – Lịch lắp đặt – Kanban

- URL: `/modules/su_kien`
- Ảnh: `su-kien-dang-tai.jpg`, `su-kien-kanban.jpg`, `su-kien-hoat-dong.jpg`
- Điểm tốt: thẻ có ngày hẹn kèm biểu tượng lịch, avatar người phụ trách.

**Vừa**
- Thấy: lần tải đầu `/api/ban-ghi?…module_id=609df1e2…` trả 500, lần tự tải lại thành công, nhưng dải đỏ "Lỗi máy chủ" **vẫn nằm** trên đầu Kanban, Lịch, Danh sách, Hoạt động.
  Vì sao: người dùng thấy cả dữ liệu lẫn báo lỗi, không biết tin cái nào. Nguyên nhân giống mục 1 (`tai()` không xoá lỗi khi thành công).
  File: `pages/ModulePage.jsx` dòng 262–266.
- Thấy: ô số liệu tiền ("Giá trị đang theo 0 đ · 4 thẻ chưa định giá", "Đã chốt tháng này 0 đ") trên lịch lắp đặt.
  Đề xuất: thay bằng "Lắp hôm nay", "Lắp tuần này", "Chưa xác nhận". (Như mục 12.)
- Thấy: chỉ 3 cột (Lên lịch, Đã xác nhận, Đang thực hiện), 2/3 màn trống; không có cột "Hoàn thành".

**Nhẹ**
- Thấy: ngày trên thẻ "14/12 08:00", "12/12" (thiếu năm). QT mục 7 cho phép rút gọn chỉ ở trục biểu đồ. Đề xuất: giữ ngắn nhưng tooltip đủ `dd/mm/yyyy HH:mm`, hoặc ghi rõ ngoại lệ trong QT.
- Thấy: tên thẻ dài lặp loại sự kiện "Lắp đặt — [THỬ-CA22] Khách cắt sai - 0900002201" (do tạo tự động).

Console: không lỗi JS. Mạng: 1 lần 500 ở `/api/ban-ghi` (tự hết khi tải lại).

## 14. Sự kiện – Lịch lắp đặt – kiểu Lịch

- URL: `/modules/su_kien?view=lich`
- Ảnh: `su-kien-lich.jpg`
- Điểm tốt: lịch tháng chuẩn T2 → CN, nút "Hôm nay", ngày hôm nay khoanh.

**Vừa**
- Thấy: chip sự kiện chỉ có tên bị cắt ("Lắp đặt — ZZTEST chứng từ bán hà…"), không giờ, không đội lắp, mọi loại cùng một màu xanh.
  Vì sao: đây là "lịch lắp đặt"; người điều phối cần nhìn giờ và đội ngay trên lịch. Lắp đặt và Hoàn thiện SX trông giống hệt.
  Đề xuất: chip "08:00 · Lắp đặt · Đội A"; màu theo loại sự kiện kèm chữ; tooltip đủ tên.
  File: `frontend/src/components/module/LichThang.jsx`.
- Thấy: dải số liệu + thanh tìm + dải lỗi đẩy lịch xuống, ở 929px chỉ thấy 3 tuần đầu.
  Đề xuất: ở kiểu Lịch, cho dải số liệu thu gọn mặc định (đã có nút "Thu gọn") hoặc ẩn.
- Thấy: không có xem theo tuần / ngày, không chia theo đội. Đề xuất (tính năng): thêm kiểu tuần có hàng theo đội lắp.

## 15. Sự kiện – Danh sách

- URL: `/modules/su_kien?view=list`
- Ảnh: `su-kien-danh-sach.jpg`
- Điểm tốt: nhãn "Hôm nay" vàng ở cột Hạn; số ngày ở giai đoạn đổi màu khi lâu (7 màu cam).

**Vừa**
- Thấy: các cột riêng của sự kiện "Loại sự kiện", "Giờ bắt đầu", "Địa điểm", "Giờ kết thúc" đều "—"; trong khi loại và giờ nằm trong tên thẻ và cột Hạn.
  Vì sao: cột trống chiếm chỗ, thông tin thật lại nằm sai chỗ.
  Đề xuất: khi tạo sự kiện tự động thì điền các trường này; ẩn cột trống hoàn toàn.
- Thấy: thứ tự cột "Giờ bắt đầu, Địa điểm, Giờ kết thúc" (địa điểm chen giữa hai giờ). Đề xuất: "Giờ bắt đầu, Giờ kết thúc, Địa điểm".

## 16. Sự kiện – ngăn chi tiết thẻ

- URL: `/modules/su_kien?view=lich&record=<id>` (thẻ #3)
- Ảnh: `su-kien-the.jpg`, `su-kien-the-quat-thao-tac.jpg`
- Điểm tốt: "Hạn thẻ: 14/12/2026 08:00 · còn 7 ngày" rõ ở góc tiến trình; ô thêm việc có ví dụ.

**Vừa**
- Thấy: thanh tab (Công việc, Phát sinh, Tài liệu, Thành viên, Bình luận, Lịch sử, Quy…) tràn, hiện thanh cuộn ngang ngay ở màn 1904px; tab cuối bị cắt.
  Đề xuất: gom tab ít dùng vào "Thêm ▾", hoặc rút chữ, hoặc bỏ thanh cuộn hiện (dùng mũi tên).
- Thấy: thẻ lắp đặt không có khách, địa chỉ, đội lắp, giờ ở khối Thông tin ("Thông tin thêm: Chưa điền trường nào.").
  Đề xuất: lấy từ deal / dự án nguồn và hiện ở đầu khối Thông tin.
- Thấy: nút "Thao tác" bấm không mở (như mục 6).

## 17. Kế hoạch phòng ban – Kanban (và các kiểu xem)

- URL: `/modules/ke_hoach`
- Ảnh: `ke-hoach-kanban.jpg`
- Chỉ chụp Kanban; Tổng quan / Danh sách / Hoạt động / Lịch dùng chung khung với mục 12 nên không chụp riêng.
- Công ty này chưa có thẻ kế hoạch nào.

**Vừa**
- Thấy: ô tìm "Tìm tên khách, SĐT…", ô tiền "Giá trị đang theo", "Đã chốt tháng này" trong bảng kế hoạch nội bộ (như mục 12).
- Thấy: chỉ 2 cột (Kế hoạch, Đang làm), không có "Xong". Đề xuất: thêm cột kết thúc hoặc nói rõ thẻ xong đi đâu.

## 18. Kế hoạch – Bảng tuần

- URL: `/modules/ke_hoach/tuan`
- Ảnh: `ke-hoach-bang-tuan.jpg`, `ke-hoach-bang-tuan-truoc.jpg`, `ke-hoach-bao-cao.jpg`
- Điểm tốt: dạng bảng giống Sheet quen thuộc; cột ngày T2–CN tô vàng ngày hôm nay; dòng thêm nhanh ngay trên bảng; nút tuần trước / sau.

**Nặng**
- Thấy: ô Bắt đầu / Kết thúc hiện `12/07/2026`, `12/13/2026`, `11/30/2026` (tháng/ngày/năm kiểu Mỹ).
  Vì sao: QT mục 7 bắt buộc dd/mm/yyyy; người dùng sẽ nhập nhầm ngày 12/07 thành 12 tháng 7. Tiêu đề cùng trang lại ghi "30/11/2026 – 06/12/2026".
  Đề xuất: thay `<input type="date">` bằng `ONgay`.
  File: `frontend/src/pages/KeHoachTuan.jsx` dòng 214–215.
  (Cùng lỗi còn ở `pages/DieuPhoiLap.jsx:161`, `pages/LichHen.jsx:216–217`, `pages/QuanLyPhatSinh.jsx:436`, `components/module/khoi/KhoiBinhLuan.jsx:636`, ngoài nhóm này.)

**Vừa**
- Thấy: tên cột viết tắt "NƠI TH", "NGƯỜI TH". Ô chọn người bị cắt "— Tôi / chư". Cột "Đầu công việc" rộng ~330px, cột ngày T2–CN mỗi cột ~30px.
  Đề xuất: "Nơi thực hiện", "Người thực hiện"; co cột Đầu công việc, giãn cột ngày (đây là phần nhìn tiến độ).
- Thấy: "Tiến độ trung bình 0%" khi chưa có đầu việc nào. QT mục 0.3: chưa có dữ liệu thì "—".
- Thấy: tiêu đề H1 "Kế hoạch tuần", mục menu "Bảng tuần", nút chuyển "Bảng tuần | Báo cáo". Đề xuất: một tên.

**Nhẹ**
- Thấy: nút "+ Thêm" xám như bị tắt khi chưa gõ. Có thể giữ, nhưng nên có tooltip "Gõ đầu việc trước".

Console: không lỗi.

## 19. Thành phần chung

### 19.1 Hộp chọn phân hệ (góc trên thanh bên)
- Ảnh: `chung-hop-chon-phan-he.jpg`, `chung-trang-chu.jpg`
- Điểm tốt: có biểu tượng màu riêng mỗi phân hệ, đúng thứ tự với App Hub.
- **Nhẹ**: hộp mở ra đè lên danh sách phân hệ của thanh bên (ở Trang chủ), thấy chữ "Thu mua – Kho" lấp ló phía sau. Đề xuất: nền đặc + bóng, hoặc ở Trang chủ không cần hộp vì thanh bên đã liệt kê đủ.
- **Nhẹ**: hộp không liệt kê phân hệ "Sắp có" trong khi thanh bên có. Chấp nhận được.

### 19.2 Ô tìm ở thanh đầu
- Ảnh: `chung-tim-nhan-vien.jpg`
- **Vừa**: ở Trang chủ ô ghi "Tìm nhân viên theo tên, mã NV, email…", gõ "Nguy" chờ 8 giây không hiện gợi ý nào; phải nhấn Enter mới sang trang Danh sách nhân viên. Trong khi ô tìm ở trang phân hệ có gợi ý ngay.
  Đề xuất: ô nhân viên cũng gợi ý trực tiếp như ô tìm thẻ, hoặc ghi "nhấn Enter để tìm". File: `layouts/AppLayout.jsx` dòng 205–224 (`OTim`).
- **Vừa**: vào trang phân hệ, ô thành "Tìm thẻ…" và ô chọn công ty ở thanh đầu biến mất. Người dùng không biết đang xem công ty nào (chỉ có chữ xám nhỏ "Công ty Nhôm Kính Phúc Đạt · cập nhật 09:29" bên phải).
  Đề xuất: giữ tên công ty ở thanh đầu ở mọi trang (chỉ đọc nếu không cho đổi).
- **Nhẹ**: chữ tiếng Anh "ENTERPRISE CORE", "App Hub & Tổng quan". Đề xuất: "Quản trị nội bộ", "Trang chủ".

### 19.3 Chuông thông báo (99+)
- Ảnh: `chung-chuong-thong-bao.jpg`
- Điểm tốt: gom việc chờ duyệt lên đầu, có nút "Xem & duyệt" ngay tại chỗ; giờ đúng định dạng.
- **Vừa**: trong một bảng có **ba vùng cuộn riêng** (Đề nghị đổi hạn, Xưởng cần xử lý 14, Thông báo), bảng còn dài quá đáy màn. Cuộn chuột dễ kẹt ở vùng giữa.
  Đề xuất: một vùng cuộn duy nhất, mỗi nhóm tối đa 3 mục + "Xem tất cả (14)".
  File: `frontend/src/components/ChuongThongBao.jsx`.
- **Vừa**: nút "Từ chối" đỏ nằm ngay trong bảng thả xuống. Đề xuất: bắt buộc qua hộp xác nhận có ô lý do (chưa bấm thử, theo luật chỉ xem).
- **Nhẹ**: bảng hẹp (~290px) nên tên thẻ bị cắt nhiều. Đề xuất: rộng ~380px.
- **Nhẹ**: mở bảng làm trang hiện thanh cuộn dọc, cả thanh đầu xê dịch ~12px. Đề xuất: `scrollbar-gutter: stable` cho `html`.

### 19.4 Nút "?" Trợ giúp
- Ảnh: `chung-tro-giup.jpg`, `chung-huong-dan-trang.jpg`
- **Vừa**: phím tắt ghi "/ Tìm nhân viên" ở mọi trang; ở trang phân hệ phím "/" lại mở ô "Tìm thẻ". File: `layouts/AppLayout.jsx` dòng 83.
- **Vừa**: "Hướng dẫn trang này" của Bảng tuần là một đoạn đặc tả: "Bảng kế hoạch tuần của phòng ban (như Sheet tuần QLCV1): đầu việc nhóm theo…; …; …" và "Trang này chưa có hướng dẫn từng bước".
  Vì sao: viết cho lập trình viên, có chữ "QLCV1"; chủ doanh nghiệp không đọc được.
  Đề xuất: 3–5 bước ngắn kiểu "1. Gõ đầu việc ở dòng cuối, nhấn Enter…". File: `backend/src/ai/kien-thuc/huong-dan.json`, `components/HuongDanTrang.jsx`.
- **Nhẹ**: dòng "Cần cấp quyền hoặc tài khoản? Liên hệ quản trị hệ sinh thái" hiện cả cho chính quản trị hệ sinh thái. Đề xuất: ẩn với người có quyền quản trị.

### 19.5 Hộp Tin nhắn (góc dưới phải)
- Ảnh: `chung-tin-nhan.jpg`
- Điểm tốt: mở nhanh, có ô tìm cuộc trò chuyện, "Bật thông báo" rõ.
- Tài khoản này chưa có cuộc trò chuyện nào với đồng nghiệp, nên không mở được cuộc nào ngoài Trợ lý AI.
- **Nhẹ**: câu trống "Bấm ✎ để nhắn cho đồng nghiệp" dùng ký tự ✎ làm biểu tượng (QT mục 14). Đề xuất: "Bấm nút bút chì (góc trên) để nhắn…" hoặc đặt biểu tượng lucide `SquarePen` trong câu. File: `components/chat/BongBongChat.jsx` dòng 46.
- **Vừa** (lặp ở nhiều trang): nút chat nổi 48px đè lên nút / công tắc ở góc dưới phải (Danh bạ, Tự động, ngăn chi tiết thẻ, chuông). Đề xuất: chừa lề dưới trang `pb-20`, hoặc thu nút về cỡ nhỏ khi cuộn.

### 19.6 Trợ lý AI
- Ảnh: `chung-tro-ly-ai.jpg`
- **Vừa**: mở ra báo "Máy chủ chưa cấu hình khoá AI", ô gõ ghi "Trợ lý AI chưa sẵn sàng". Trong khi hướng dẫn trang ("?") lại khuyên "Hỏi trợ lý AI".
  Đề xuất: chữ thường "Trợ lý AI đang tạm tắt. Nhờ quản trị bật lại."; khi AI tắt thì ẩn mục Trợ lý AI và bỏ câu khuyên hỏi AI.

### 19.7 Ẩn menu (thu gọn thanh bên)
- Ảnh: `chung-an-menu.jpg`
- Điểm tốt: thu gọn mượt, nội dung giãn ra dùng hết màn.
- **Vừa**: thanh thu gọn chỉ còn biểu tượng; rê chuột lên biểu tượng không hiện tên (đã thử). Biểu tượng "Kế hoạch phòng ban" và "Bảng tuần" khó phân biệt.
  Đề xuất: thêm `title` / tooltip cho từng mục khi thu gọn (nút chọn phân hệ đã có `title`, các mục menu chưa). File: `layouts/AppLayout.jsx`.
- **Nhẹ**: nút mở lại thanh bên (biểu tượng ô vuông nhỏ) nằm dưới logo, khó thấy. Đề xuất: đặt cạnh logo như khi mở.
- Đã mở lại thanh bên sau khi chụp.

---

## Đếm vấn đề

| Mức | Số |
|---|---|
| Nặng | 4 |
| Vừa | 50 |
| Nhẹ | 36 |

## 5 việc nên sửa trước nhất của cả nhóm

1. **Hộp thư Facebook lỗi 500 và khung chờ không bao giờ tắt** (Mạng xã hội, tab Facebook trong thẻ).
   Tìm nguyên nhân 500 ở `/api/hop-thu`; ở giao diện, `taiTs` không nuốt lỗi; khi lỗi thì không ghi "Chưa có tin nhắn". `components/mxh/HopThu.jsx`.
2. **Nút "Thao tác" bấm không mở** (mọi ngăn chi tiết thẻ). Rê mở rồi bấm đóng. Sửa `MenuTron` trong `components/module/ChiTietBanGhi.jsx` dòng 141/173; tiện thì đổi sang menu thả xuống thường, mục Huỷ / Xoá tách cuối.
3. **"Lỗi máy chủ" không tự xoá khi tải lại thành công** (mọi trang phân hệ). Thêm `setLoi('')` trong `.then` của `tai()`, `pages/ModulePage.jsx` dòng 262–266.
4. **Ô ngày kiểu Mỹ mm/dd/yyyy** ở Bảng tuần (và 4 chỗ khác). Thay `<input type="date">` bằng `ONgay`. `pages/KeHoachTuan.jsx` dòng 214–215.
5. **Dải số liệu và chữ ô tìm dùng chung cho mọi phân hệ**: ô tiền ("Giá trị đang theo", "Đã chốt tháng này") và "Tìm tên khách, SĐT" hiện cả ở Không gian chung, Sự kiện, Kế hoạch, Marketing (gây số tự mâu thuẫn "0 đ · 154 thẻ · 100%").
   Cho cấu hình theo phân hệ. `pages/ModulePage.jsx` dòng ~615–625.

## Chưa làm / giới hạn

- Không mở được thẻ ở Không gian chung và Kế hoạch (công ty này không có thẻ). Không mở được cuộc trò chuyện đồng nghiệp (chưa có cuộc nào).
- Không chụp riêng Tổng quan / Danh sách / Hoạt động / Lịch của Kế hoạch phòng ban, và Hoạt động của Không gian chung (cùng khung với trang đã chụp).
- Không bấm nút nào có thể ghi dữ liệu (Từ chối, Lưu, Gỡ, Tắt tất cả, Nhắn tin, công tắc).
- Chỉ xem ở màn lớn; chưa xem 375px / 768px.
