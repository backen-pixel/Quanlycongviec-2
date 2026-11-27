# 17 — Đối chiếu màn chi tiết lead/deal QLCV1 với chi tiết thẻ QLCV2

Lập 25/11/2026. Kiểm kê 948 mục từ `LeadDetail.jsx` và các component con của QLCV1, gộp còn 103 chức năng.

## Làm ngay (25)

| Nhóm | Chức năng | QLCV2 | Mức | Ghi chú |
|---|---|---|---|---|
| Đầu thẻ | Ghim / bỏ ghim thẻ ngay trong chi tiết | Một phần | S | Gói A: ModulePage truyền ghim + onGhim, gắn NutGhim ở đầu ngăn; không cần SQL |
| Đầu thẻ | Trả Deal về Lead: lý do bắt buộc, banner đã trả về | Một phần | S | Gói A: lùi về pipeline trước thì hỏi lý do bằng HopLyDo; dòng thời gian đã hiện 'Lý do' |
| Đầu thẻ | Đổi khu vực của thẻ (kèm phòng ban) | Một phần | S | Gói A: thêm khu_vuc_id vào zod + ô chọn (GET /ban-ghi/khu-vuc đã có) |
| Đầu thẻ | Tạo sự kiện / lịch hẹn gắn thẻ (loại, ngày, giờ, địa điểm, người tham gia; gợi ý tiêu đề + địa điểm) | Thiếu | M | Gói E. Giờ vẫn là trường chữ như 170 |
| Đầu thẻ | Nút hồi lại thẻ đã thua (về giai đoạn trước đó) | Một phần | S | Gói A: nút 'Mở lại' cạnh dòng lý do, về giai đoạn trước lấy từ dòng thời gian |
| Giai đoạn | Tích ✓ theo lịch sử đã đi qua + ngày vào cột dưới mỗi bước | Một phần | S | Gói A: tính ở trình duyệt từ dong_thoi_gian, không cần SQL |
| Giai đoạn | Hộp việc chặn chuyển cột: liệt kê, xử lý ngay trong hộp, tự chuyển khi hết việc chặn | Có | S | 240: hộp việc chặn — tích xong / ghi kết quả / tải tệp trong hộp, hết việc chặn bấm "Chuyển tiếp" |
| Khách hàng | Sửa Công ty (đơn vị) / Mã số thuế của khách tại thẻ | Một phần | S | Gói A: thêm hai cột vào select + zod + ô nhập; không cần SQL |
| Thông tin | Deadline thẻ: đếm ngược 'còn X ngày' / 'quá hạn X ngày' | Một phần | S | Gói A: thêm số ngày vào chip hạn |
| Thông tin | Lịch sử đổi deadline (hạn cũ → mới, ai, lúc nào) và lý do | Một phần | S | Gói D: chi_tiet_ban_ghi trả giá trị cũ → mới cho hạn chót và phụ trách. Không làm lý do bắt buộc |
| Việc | Tiến độ % và số việc quá hạn ở đầu khối | Một phần | S | Gói B |
| Việc | Nhóm việc theo giai đoạn, tiến độ từng nhóm, mở / đóng | Một phần | M | Gói B: ds_viec_ban_ghi trả ma_chuan, nhóm ở trình duyệt theo module.buoc |
| Việc | 'Xong hết' cho cả giai đoạn / nhóm | Thiếu | S | Gói B: lặp PATCH từng việc, có hỏi xác nhận |
| Việc | Kiểu xem theo hạn (quá hạn / hôm nay / tuần này / sau / chưa hạn) và theo người làm | Thiếu | S | Gói B: gom nhóm ở trình duyệt |
| Việc | Việc đã xong: thu gọn, hiện ai xong và lúc nào (lịch sử nhiệm vụ) | Một phần | S | Gói B: cột xong_boi + dòng 'Xong <ngày> · <ai>' |
| Việc | Độ ưu tiên của việc | Thiếu | S | Gói B: cột uu_tien như ban_ghi (thap / thuong / cao) |
| Tệp | Phân loại tài liệu (Yêu cầu KH, Bản vẽ, Hình ảnh, Hợp đồng, Số đo, Khác), tự nhận ảnh / bản vẽ | Thiếu | M | Gói C: cột nhom + chip lọc + đổi loại |
| Tệp | Xem ảnh phóng to, lướt qua lại; phát video tại chỗ | Một phần | S | Gói C |
| Tệp | Nút tải về giữ tên file; in ảnh | Một phần | S | Gói C: link ký có tham số tải về. Không làm nút in (in từ trình duyệt) |
| Tệp | Dán (Ctrl+V) / kéo thả để tải tệp lên | Thiếu | S | Gói C |
| Bình luận | Sửa / xoá bình luận của mình, nhãn 'Đã chỉnh sửa' | Thiếu | M | Gói D |
| Bình luận | Đính kèm / dán ảnh, tệp vào bình luận; xem ảnh | Thiếu | M | Gói D: tải qua khối Tệp sẵn có rồi gắn id tệp vào bình luận |
| Bình luận | Tô sáng @tên và biến URL thành link | Thiếu | S | Gói D |
| Bình luận | Hoạt động có loại (Gọi điện, Gặp mặt, Email, Zalo, Ghi chú, Gửi báo giá) kèm kết quả | Thiếu | M | Gói D: thêm loai + ket_qua vào bình luận, chọn loại khi gửi |
| Kênh | Link mở Hộp thư đúng hội thoại; nút sync lịch sử, lấy tên KH | Một phần | S | Gói A: chỉ thêm link Hộp thư. Sync / lấy tên đã tự chạy |

## Cần quyết định (21)

| Nhóm | Chức năng | QLCV2 | Mức | Ghi chú |
|---|---|---|---|---|
| Đầu thẻ | Chuyển Lead → Deal có kiểm điều kiện (khách, SĐT, địa chỉ, khu vực, phụ trách), tên deal tự dựng | Một phần | M | Cần chốt: bắt buộc những gì trước khi thành Deal |
| Đầu thẻ | Chuyển thẻ sang công ty khác | Thiếu | M | docs/16 đang để sau |
| Đầu thẻ | Phiếu khảo sát (nút đầu thẻ, popup điền form, tóm tắt câu trả lời) | Thiếu | L | Chốt: dùng trường tự thêm hay làm form riêng |
| Đầu thẻ | Nhập báo giá từ Excel, mở lại file Excel gốc | Thiếu | L | docs/16 để sau |
| Đầu thẻ | Gửi Zalo OA nhanh theo mẫu (ZNS) | Thiếu | L | ZNS đang để sau |
| Đầu thẻ | Đơn hàng (deal) phát sinh: tạo deal con, danh sách đơn phát sinh, link deal nguồn | Một phần | M | Chốt: có cần deal con riêng không |
| Đầu thẻ | Xoá lead/deal kèm lý do, chặn SĐT | Thiếu | M | QLCV2 dùng Huỷ + lý do, giữ nhật ký. Chốt: có cho xoá cứng không |
| Việc | Gán nhiều nhân viên cho một việc, vai trò từng người | Có | M | 240: người làm chính + người cùng làm (Việc của tôi, thông báo, nhắc hạn) + người giám sát |
| Việc | File theo việc / mục checklist, minh chứng bắt buộc, đánh giá Đủ/Chưa, dán ảnh vào việc | Một phần | L | 240: tệp theo việc, cần minh chứng, ghi chú kết quả, đánh giá Đủ / Chưa đủ, dán ảnh. Chưa có tệp theo mục checklist |
| Việc | Giao việc chéo sang công ty khác (tab Phát sinh) | Một phần | M | Chốt: có giao sang công ty khác không |
| Việc | Tiện ích quản trị trên việc: nút Excel báo giá, nút điền form, tự đẩy Drive | Thiếu | L | Đi cùng nhập Excel, phiếu khảo sát, Drive |
| Tệp | Tải tất cả tài liệu thành ZIP | Thiếu | M | docs/16 để sau |
| Tệp | Tài liệu gom theo giai đoạn / nhiệm vụ, tài liệu từ Sản xuất | Thiếu | L | Đi cùng 'tệp theo việc' |
| Tệp | Google Drive: thư mục, tải lên, tạo Doc / Sheet, liên kết file | Thiếu | L | Tích hợp ngoài; kho ban_ghi đang đủ dùng |
| Bình luận | Trả lời theo luồng, thả cảm xúc, trạng thái đã xem, bình luận riêng tư, link xem ảnh công khai | Thiếu | L | Gần 'chat nội bộ của thẻ' đang để sau; link công khai là việc về dữ liệu |
| Bình luận | Chat nội bộ của thẻ | Thiếu | L | docs/16 để sau |
| Bình luận | Ghi âm cuộc gọi, chuyển thành văn bản | Thiếu | L | docs/16 để sau |
| Kênh | Gửi ảnh / tệp cho khách qua Messenger, bộ ảnh Drive | Thiếu | L | Đụng thợ gửi tin, cần thử trên Trang / OA thật |
| Kênh | AI soạn nháp trả lời khách | Thiếu | S | Đưa tin nhắn của khách cho AI: cần anh đồng ý |
| Bán hàng | Đặt hàng theo deal: tạo / sửa / huỷ phiếu, chọn sản phẩm theo giá vốn, lọc trạng thái | Một phần | L | docs/16 để sau: sửa chứng từ sau lập, giá vốn. Phần mua hàng ngoài phạm vi |
| KPI | Điểm chéo giữa module, sao khách hàng, gợi ý thưởng / phạt | Thiếu | L | Liên quan thưởng phạt, cần anh chốt cách tính |

## Ngoài phạm vi (3)

| Nhóm | Chức năng | QLCV2 | Mức | Ghi chú |
|---|---|---|---|---|
| Đầu thẻ | Kế hoạch SX & VC/LĐ: panel dự án SX, chọn xưởng, lịch lắp/lấy hàng, công ty VC, bàn giao 3 bên, luồng quy trình | Một phần | L | Xưởng / LĐVC ngoài phạm vi; chọn xưởng chờ quyết định |
| Việc | Chia sẻ ghi chú / file sang khối SX, VC, Công việc dự án | Thiếu | L | Thuộc phần nối Xưởng / LĐVC |
| Việc | Việc Sản xuất / VC trên deal: nhóm CRM/SX, cột lớn SX/VC, bổ sung thiếu SX, ngày đặt/giao của dự án | Thiếu | L | Xưởng ngoài phạm vi |

## Không cần làm (54)

| Nhóm | Chức năng | QLCV2 | Mức | Ghi chú |
|---|---|---|---|---|
| Đầu thẻ | Huy hiệu LEAD/DEAL + mã thẻ | Có | S | Đã có |
| Đầu thẻ | Sửa tên thẻ tại chỗ | Có | S | Đã có |
| Đầu thẻ | Đánh dấu đã xem / đã tương tác với khách | Một phần | S | QLCV2 tự tính từ tin chưa đọc, không cần cờ bấm tay |
| Đầu thẻ | Phân loại lead/deal trên đầu thẻ | Có | S | Có theo cách khác: quản trị thêm trường 'Loại' ở Cài đặt → Trường |
| Đầu thẻ | Dải đường đi module CRM » SX » VC/LĐ | Có | S | Đã có |
| Đầu thẻ | Banner Thua/Mất: lý do, thời điểm | Có | S | Đã có |
| Đầu thẻ | Tour hướng dẫn | Thiếu | M | Màn đã gọn, không cần tour |
| Đầu thẻ | Mở đúng tab / đúng việc qua URL (?tab=, ?crm_task=) | Một phần | S | Thẻ mở sẵn tab Việc; thêm khi có nhu cầu thật |
| Đầu thẻ | Trạng thái tải / lỗi, làm sạch khi đổi thẻ | Có | S | Đã có |
| Đầu thẻ | Nút ghi chú nổi, tìm và ghi chú cho lead/deal khác | Thiếu | M | Bình luận trên thẻ thay được |
| Giai đoạn | Thanh giai đoạn, bấm để chuyển | Có | S | Đã có |
| Giai đoạn | Khoá khi đang chuyển, cập nhật sau khi chuyển | Có | S | Đã có |
| Giai đoạn | Hỏi xác nhận khi lùi giai đoạn | Có | S | Đã có (window.confirm) |
| Giai đoạn | Chặn lùi sau khi thắng / đã có dự án SX, chữa deal mồ côi | Một phần | S | Thẻ Sản xuất là thẻ riêng, mở lại deal không làm hỏng; mọi lần chuyển có nhật ký |
| Giai đoạn | Hộp lý do thua | Có | S | Đã có, thêm danh mục lý do |
| Giai đoạn | Bắt nhập deadline khi vào cột | Có | S | Có theo cách khác: tự đặt, không hỏi |
| Giai đoạn | Hỏi áp người phụ trách mặc định của cột | Một phần | S | Tự giao là đủ; đổi lại được ở mục Thông tin |
| Giai đoạn | Tạo sự kiện khi thẻ vào giai đoạn | Thiếu | M | Sau gói E tạo tay từ thẻ; muốn tự động thì nối bằng Luồng |
| Khách hàng | Sửa Tên / SĐT / Email / Địa chỉ / ghi chú khách tại thẻ | Có | S | Đã có |
| Khách hàng | Tạo / gắn khách khi thẻ chưa có | Có | S | Đã có, thêm tìm khách sẵn có |
| Thông tin | Sửa trường tại chỗ (bút chì, Enter lưu, Esc huỷ) | Có | S | Có theo cách khác |
| Thông tin | Giá trị ước tính | Có | S | Đã có, kèm quyền xem tiền |
| Thông tin | Tiền cọc nhiều đợt (số tiền, đã nhận, mô tả) | Có | S | Có ở tab Bán hàng |
| Thông tin | Dự kiến chốt, Xác suất (+thanh %), Nguồn, Người giới thiệu, Loại | Một phần | S | Quản trị thêm trường ở Cài đặt; không có thanh % xác suất |
| Thông tin | Ngày theo dõi tiếp (next follow-up) | Có | S | Có theo cách khác: hạn chót + tự nhắc |
| Thông tin | Tổng quan hạn (việc → thẻ → SLA cột), tắt / bật deadline, sửa SLA cột từ thẻ | Một phần | M | Bỏ hạn = xoá ngày; SLA sửa ở Cài đặt |
| Thông tin | Lưu deadline thẻ thì đổi luôn hạn việc đang mở | Thiếu | S | Ghi đè hạn việc dễ gây sai; giữ độc lập |
| Thông tin | Người phụ trách, mô tả | Có | S | Đã có |
| Thông tin | Ô thống kê nhanh, huy hiệu số trên tab | Một phần | S | Số đã hiện ở tiêu đề khối |
| Việc | Danh sách việc: tích xong, thêm, sửa, xoá | Có | S | Đã có |
| Việc | Kiểu xem lịch tháng của việc trên thẻ | Có | M | 240: kiểu xem Lịch tháng trong khối Việc |
| Việc | Hạn việc có giờ, sửa hạn ngay trên dòng | Có | S | 240: giờ hạn (việc + mẫu), bấm hạn trên dòng để sửa; bộ mẫu có hạn tuần tự |
| Việc | Người giám sát việc | Có | S | 240: báo khi việc xong, đánh giá minh chứng |
| Việc | Kéo thả sắp xếp việc | Có | M | 240: kéo thả / Lên-Xuống trong một giai đoạn |
| Việc | Gắn bộ mẫu việc, bổ sung việc thiếu theo mẫu | Có | S | Bù theo mẫu của giai đoạn đang đứng |
| Việc | Việc chặn chuyển giai đoạn (ổ khoá) | Có | S | Đã có |
| Việc | Checklist con: tích, thêm, xoá | Có | S | Đã có |
| Việc | Mục checklist có người gán, ưu tiên, ghi chú, file, công ty thực hiện | Một phần | L | 240: người làm + ghi chú mục, khôi phục checklist theo mẫu. Ưu tiên / file / công ty theo mục: tách thành việc riêng |
| Việc | Ghi chú và mô tả hướng dẫn của việc | Có | S | Đã có |
| Việc | Thông báo khi giao việc, trang việc được giao | Có | S | Đã có |
| Việc | Đồng bộ việc realtime giữa nhiều người | Thiếu | M | Ít người cùng sửa một thẻ |
| Tệp | Tải lên nhiều tệp, xoá tệp, ghi chú tệp | Có | S | Đã có (≤ 20 MB, không nén ảnh) |
| Tệp | Tài liệu dạng văn bản, nhãn công ty / phòng ban | Thiếu | M | Dùng mô tả hoặc bình luận |
| Bình luận | Gửi bình luận, @nhắc tên, Ctrl+Enter | Có | S | Đã có (chưa có @Tất cả) |
| Bình luận | Tin mẫu trả lời nhanh | Có | S | 246: đặt ở Cài đặt module (tối đa 12 câu), hiện thành nút trên ô bình luận |
| Bình luận | Lệnh gạch chéo (/đổi tên dự án, /tiến độ, /task) | Một phần | M | 246: /task (theo loại phát sinh hoặc tự do) mở hộp Phân công phát sinh điền sẵn. /tiến độ (cột Xưởng / LĐ) và /đổi tên dự án chưa làm: chưa có dự án xưởng gắn thẻ |
| Bình luận | Dòng thời gian hệ thống (chuyển giai đoạn, sửa, người tham gia) | Có | S | Đã có |
| Bình luận | Bình luận / hoạt động realtime, báo tin mới | Có | M | 246: kênh riêng "the:<thẻ>" (chỉ mang mã), tự tải lại, nút "N bình luận mới" khi ô soạn đã cuộn khuất |
| Thành viên | Danh sách người tham gia, thêm, bỏ | Có | S | Đã có |
| Thành viên | Vai trò trên thẻ (Chịu trách nhiệm / Tham gia / Giám sát / Xem), đổi vai | Một phần | M | Quyền QLCV2 theo vai trò hệ thống + phạm vi, không theo vai trên thẻ |
| Thành viên | Tìm nhân viên, lọc công ty / khu vực, chọn nhiều, thêm người công ty SX / VC | Một phần | M | Người công ty khác thuộc phần Xưởng / LĐVC |
| Kênh | Hội thoại Facebook / Zalo: xem, trả lời chữ, tin mới realtime | Có | S | Đã có, thêm khung trả lời còn lại |
| Bán hàng | Gửi duyệt / phê duyệt dự án | Một phần | M | QLCV1 cũng đang ẩn tab này |
| KPI | Sổ điểm KPI của thẻ | Có | S | Đã có (không chọn kỳ, hiện toàn bộ) |
