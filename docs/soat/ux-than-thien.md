# Soát độ thân thiện người dùng (UX) — 19/12/2026

Đợt soát trước (`giao-dien-tong-hop.md`) lo bố cục: tràn ngang, vùng chạm, hộp thoại. Đợt này xem **người dùng có làm được việc của mình dễ không**:
hành trình từng vai, chữ nghĩa, phản hồi, trạng thái trống / lỗi, chỗ dễ nhầm. Chỉ soát, chưa sửa.

**Cách xem.** Khung xem trước, công ty Nhôm Kính Phúc Đạt, khổ 1440px (đã xem 375px ở đợt trước), tài khoản quản trị hệ sinh thái.
Màn đã mở thật: Trang chủ, CRM Kanban, thẻ chi tiết lead, Sản xuất Tổng quan, Kế hoạch sản xuất, Kế toán "Việc cần làm".
Không bấm lưu gì, nên **chưa kiểm phản hồi sau khi lưu** (câu báo thành công, nút đang chạy). Máy chủ dev đang chậm vì nhiều phiên chạy cùng lúc, nên tốc độ tải không tính.

Mỗi vai và việc chính của họ:
- **Sale:** nhận lead, giao người, gọi khách, chuyển giai đoạn, ra báo giá.
- **Xưởng:** tiếp nhận lệnh, xếp ngày, báo xong.
- **Đội lắp:** xem lịch, đổi giờ.
- **Kế toán:** thấy khoản quá hạn và xử lý.

## Phải sửa — gây hiểu sai hoặc chặn việc chính

| # | Ở đâu | Vấn đề với người dùng | Cách sửa đề xuất |
|---|---|---|---|
| U1 | Mọi trang phân hệ khi máy chủ lỗi / đang khởi động lại | Lời gọi danh sách phân hệ trả 500 thì trang báo **"Công ty đang chọn chưa dùng mục CRM. Nhờ quản trị bật…"**, thanh bên lặng lẽ mất bớt phân hệ. Người dùng tưởng bị mất quyền, đi hỏi quản trị (đã gặp thật lúc soát). | Tách "tải lỗi" với "chưa bật": lỗi thì hiện "Không tải được danh sách phân hệ" + nút Thử lại; chỉ báo "chưa dùng" khi tải xong mà thật sự không có. Chỗ: `lib/module.js` (`useModules`) và kiểm `coModule` trong `pages/ModulePage.jsx`. |
| U2 | Thẻ chi tiết, khối Khách hàng | Khối báo "Lỗi máy chủ…" rồi ngay dưới lại hiện "Chưa gắn khách" + nút **Gắn khách** — mời gắn khách khác cho thẻ đã có khách. (Lỗi máy chủ là B1; đây là phần giao diện.) | Khi lỗi: ẩn "Chưa gắn khách" và "Gắn khách", hiện nút Thử lại. `components/module/KhoiKhach.jsx:32`. |
| U3 | Thẻ lead mới, dòng "Phụ trách: Chưa giao" | Dải số ghi **517 thẻ chưa giao**, nhưng giao người phải vào "Sửa" hoặc menu Thao tác → Đổi phụ trách. Việc đầu tiên với lead mới lại bị giấu. | Khi chưa giao: dòng Phụ trách thành nút "Giao người…" mở thẳng hộp Đổi phụ trách. Ô "Chưa giao 517" bấm được để lọc. |
| U4 | Ô số liệu ở Tổng quan (Sản xuất: Chờ tiếp nhận 12, Trễ hạn 17, Chờ vật tư 9…) | Ô số chỉ để xem. Người xưởng thấy "12 lệnh chưa tiếp nhận" nhưng **bấm không đi đâu** — phải tự sang Kanban, tự lọc. | Ô số thành nút: mở Kanban / Danh sách đã lọc đúng nhóm (như dải số liệu CRM đã làm với `bam`). `components/module/TongQuan.jsx`, `TongQuanXuong`. |

## Nên sửa — khó dùng, dễ nhầm, rối mắt

| # | Ở đâu | Vấn đề | Cách sửa đề xuất |
|---|---|---|---|
| U5 | Trang chủ | Không trả lời "hôm nay tôi làm gì". 14 thẻ phân hệ giống hệt, mỗi thẻ ghi "Đang kích hoạt" **hai lần**, lặp lại đúng danh sách ở thanh bên. Hai nút lớn nhất là "Xuất báo cáo tổng hợp" và "Thêm nhân viên mới" — không phải việc hằng ngày của Sale, xưởng, kế toán. | Đầu trang: khối "Việc của tôi hôm nay" theo vai (dùng lại `CanXuLy` của Dự án). Thẻ phân hệ: bỏ chữ lặp, thay bằng một số đáng xem ("12 lệnh chờ tiếp nhận"). Nút đầu trang theo quyền. |
| U6 | Chuông thông báo | Luôn "99+" (647 mục chưa đọc). Số lớn mãi thì người dùng thôi nhìn, bỏ lỡ việc cần duyệt thật. | Số trên chuông chỉ đếm **việc cần bạn làm** (chờ duyệt, được giao). Tin để biết vào mục riêng, tự đánh dấu đã đọc sau N ngày. |
| U7 | Tên giai đoạn CRM | "Cold ( > 1 tháng )", "Warm ( > 1 tuần - 1 tháng )", "Hot ( < 1 tuần )" — lẫn tiếng Anh, dấu cách thừa trong ngoặc. | Đổi tên trong Cài đặt CRM → Pipeline (dữ liệu, không phải mã): "Nguội (trên 1 tháng)", "Ấm (1 tuần – 1 tháng)", "Nóng (dưới 1 tuần)". Cần anh / người phụ trách CRM chốt tên. |
| U8 | Thẻ Kanban CRM | Gần như thẻ nào cũng có dòng nghiêng "Chưa định giá" (lead mới chưa có giá là bình thường) → nhiễu, đẩy thông tin quan trọng xuống. | Chỉ hiện "Chưa định giá" ở Deal; ở Lead bỏ dòng này. |
| U9 | Chữ khó hiểu | "Trễ hạn cột" (Kanban, Kế hoạch SX) — "cột" là thuật ngữ nội bộ. "Chưa giao 517" đứng cạnh "Khách đang chờ 511". Hai chỗ cùng tên "Xong tháng này" ra 17 và 15. Form Tạo thẻ hỏi "Tiêu đề *" trong khi Sale nghĩ là "Tên khách". | "Quá hạn ở bước này"; "Chưa có người phụ trách"; thống nhất cách đếm "Xong tháng này" (cần chốt có tính thẻ huỷ không); "Tên khách / nhu cầu *". |
| U10 | Kế hoạch sản xuất ở 1440px | Cột ngày ~95px: tên đơn gãy 4–5 dòng, màn 1440px chỉ thấy **5 / 7 ngày** — phải cuộn ngang trong một tuần. | Tên đơn tối đa 2 dòng (`line-clamp-2`), bỏ dòng phụ trùng; hạ `min-w` lưới để 7 ngày vừa từ 1280px; hoặc nút chuyển "Tuần / 3 ngày". |
| U11 | Trang phân hệ (CRM, Sản xuất…) | Thanh đầu thay ô **chọn công ty** bằng ô tìm thẻ. Câu báo (U1) bảo "đổi sang công ty khác" mà không có chỗ đổi; phải biết vào menu tài khoản. | Giữ tên công ty đang chọn ở đầu trang phân hệ (dạng nút nhỏ mở danh sách công ty); câu báo kèm nút "Đổi công ty". |
| U12 | Kế toán → Việc cần làm | Bảng "Đợt thanh toán quá hạn" rõ, nhưng **không có tổng tiền quá hạn** và không có thao tác trên dòng (nhắc Sale, ghi nhận đã thu) — phải mở deal rồi tìm. "đ" rớt xuống dòng riêng. | Dòng tổng ở đầu bảng; nút "Nhắc Sale" trên từng dòng (đã có `NutNhac`); số tiền `whitespace-nowrap`. |
| U13 | Sản xuất → Tổng quan | 11 ô số (6 ô trên, 5 ô dưới), mỗi ô một biểu tượng màu gradient; nhãn gãy 2–3 dòng. Nhiều số cùng nặng như nhau, mắt không biết nhìn đâu trước. | Giữ 4–5 ô cần hành động (Chờ tiếp nhận, Trễ hạn, Sắp tới hạn, Chờ vật tư); số liệu kỳ chuyển xuống phần Báo cáo. |
| U14 | Thanh đầu mọi trang | "Máy chủ hoạt động · 10ms" luôn hiện — thông tin kỹ thuật, chiếm chỗ trên thanh đầu, đặc biệt ở 768px. | Chỉ hiện khi mất kết nối / chậm. |

## Nhỏ — làm khi tiện

| # | Ở đâu | Vấn đề | Cách sửa |
|---|---|---|---|
| U15 | Thẻ chi tiết, dòng việc | Biểu tượng ổ khoá ("Cần minh chứng") chỉ giải thích bằng tooltip — máy cảm ứng không thấy. | Thêm chữ nhỏ "Cần tệp" cạnh khoá, hoặc nhãn trong hàng. |
| U16 | Thẻ chi tiết, chân cột trái | "Tạo bởi — · 13:43" khi lead đến từ Facebook. | Ghi nguồn: "Tạo tự động từ Facebook · 13:43". |
| U17 | Trang chủ | Khối chào có gradient, 14 thẻ cùng một khuôn → trông như mẫu dựng sẵn, ít thông tin. | Đi cùng U5. |

## Đã tốt (giữ nguyên)

- Kanban CRM gọn, bộ lọc thành nút + chip rõ đang lọc gì; dải số liệu bấm để lọc được.
- Thẻ chi tiết có dải "Tiến trình Lead" cho thấy đang ở bước nào; câu trống "Chưa có báo giá. Bấm Mở…" chỉ rõ bước tiếp theo.
- Sản xuất → "Thẻ trễ hạn" xếp trễ lâu nhất lên đầu, có ngày đỏ — đúng thứ người xưởng cần xem trước.
- Kế toán "Việc cần làm" có số ngày quá hạn rõ, xếp theo mức trễ.

## Chưa kiểm

- Phản hồi sau khi lưu (câu báo thành công, nút đang chạy, hoàn tác) — không bấm lưu.
- Hành trình trên điện thoại thật, chỉ dùng bàn phím, chữ phóng to.
- Đội lắp (Lịch lắp, Điều phối) và Nhân sự chỉ xem ở đợt soát bố cục, chưa xem kỹ theo hành trình.
- Lần đầu dùng (chưa có dữ liệu, chưa có hướng dẫn).
