# Đường thao tác — Lắp đặt – Vận chuyển

Vòng 15, 14/12/2026. Phiên L, tài khoản Thử Lắp Đặt (Đội lắp đặt), công ty Nhôm Kính Phúc Đạt.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Lưu ý chung (lượt 2, 10:13–10:28): máy chủ dev chậm, trang và thẻ có lúc tải 10–30 giây; khi quá bận hiện dải đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." (lúc mở) hoặc "Máy chủ đang bận, chưa ghi xong. Thử lại sau ít phút." (lúc lưu). Gặp câu này: chờ 1 phút, tải lại thẻ, xem đã ghi chưa rồi mới bấm lại.

### Xem danh sách việc lắp đặt của tôi
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Trang chủ → ô "Lắp đặt – Vận chuyển" → "Vào phân hệ" → tab "Danh sách" (mở sẵn) → nút "Bộ lọc" → tab "Phạm vi" → ô "Người phụ trách" chọn "Thử Lắp Đặt (tôi)" → nút "Xong"
- Điền gì: không
- Thấy gì khi xong: nhãn "Phụ trách: Thử Lắp Đặt" cạnh nút Bộ lọc; bảng chỉ còn thẻ mình phụ trách (cột Tên thẻ, Giai đoạn, Số ngày ở giai đoạn, Phụ trách, Hạn, Phân loại, Cập nhật). Đầu trang có "VIỆC ĐANG MỞ", "CHƯA NHẬN", "QUÁ HẠN", "XONG THÁNG NÀY"; dòng nhỏ "chưa có thẻ mới hôm nay" hoặc số thẻ mới.
- Chặn / lưu ý: bỏ lọc bằng dấu "×" trên nhãn, hoặc "Xoá bộ lọc" trong hộp. Mục "(tôi)" nằm giữa danh sách người (xếp theo tên). Thẻ đã xong ẩn sẵn: bấm "Xem 2 bản ghi đã kết thúc" dưới bảng (số thay đổi theo dữ liệu).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#1 #3 #5 #7 #8)

### Nhận lệnh lắp đặt mới từ chuông
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: biểu tượng chuông (góc phải trên) → bấm tin "Kế hoạch lắp đặt [Lắp đặt – Vận chuyển #…] …" → thẻ mở ra → cột trái khối "Lệnh lắp đặt" → nút "Tiếp nhận"
- Điền gì: không
- Thấy gì khi xong: tin chuông nguyên văn: "Kế hoạch lắp đặt [Lắp đặt – Vận chuyển #9] [THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một — xưởng đang sản xuất, dự kiến lấy hàng ngày 22/12/2026. Bấm "Tiếp nhận" khi nhận lệnh." Sau khi bấm: "Đã tiếp nhận · Thử Lắp Đặt · 14:57 14/12/2026". Ở Danh sách, thẻ mới có nhãn "MỚI", phụ trách sẵn là mình, ô "VIỆC ĐANG MỞ" ghi "+1 thẻ mới hôm nay".
- Chặn / lưu ý: thẻ do Sale lập từ deal (hộp Kế hoạch của deal, 574) tự giao cho người lắp Sale chọn. Khi xưởng chưa bàn giao, khối ghi "Lắp đặt tạm · chờ xưởng bàn giao" — tiếp nhận được nhưng chưa chuyển cột được.
- Đã thử: lượt 3 Đạt (#9, deal #506, SX #47; chỉ một lượt vì thẻ mới tới lúc 14:54)

### Xem bảng điều phối đội và lịch lắp tuần
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Lắp đặt – Vận chuyển → menu trái "Bảng điều phối đội" (hoặc "Lịch lắp tuần")
- Điền gì: không
- Thấy gì khi xong: Bảng điều phối: bảng đội × ngày tuần này (T2 14/12 … CN 20/12), mỗi thẻ ghi "Lấy" / "Lắp", số thẻ, giờ, địa chỉ; hàng "Chưa giao đội"; cảnh báo "1 ô trùng lịch" ("Trùng: 2 thẻ lắp cùng ngày") nếu một đội có 2 thẻ lắp cùng ngày. Lịch lắp tuần: từng ngày "Giao" / "Lắp", ô lọc "Mọi người", nút "Xuất CSV".
- Chặn / lưu ý: lúc đang tải, Lịch lắp tuần ghi tạm "0 lượt giao / lắp" và ô trống — chờ vài giây mới ra số thật (lượt 2: 5 lượt). Không thử kéo thẻ / bút sửa trên Bảng điều phối.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#1 #3 #5)

### Ghi giao hàng không thành
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Lắp đặt – Vận chuyển → Danh sách → bấm tên thẻ → cột trái, kéo xuống qua "Lịch công đoạn", "SĐT khách", "Ngày lắp", "Đơn làm lại đang chờ" → nút "Giao không thành…" (chữ đỏ, ngay trên "Hạng mục") → hộp "Giao không thành" → nút "Ghi giao không thành"
- Điền gì: "Hàng về đâu *" chọn "Về xưởng (báo xưởng)" hoặc "Về kho đội lắp"; "Lý do *" (vd. `[THỬ-V15-L] L4: khách vắng nhà (thử giao không thành)`); "Ngày lấy hàng mới" (vd. 21/12/2026, để trống nếu chưa hẹn)
- Thấy gì khi xong: khối Lệnh lắp đặt có "Giao không thành: 1 lần" (lần sau: "2 lần"), mỗi dòng "Lần N · lấy hàng <ngày lấy hàng cũ vừa huỷ> · hàng về kho đội · <lý do> — Thử Lắp Đặt"; ô "LẤY HÀNG" đầu thẻ đổi sang ngày mới (vd. "20/12 · còn 6 ngày"); tab "Lịch sử" tăng 1.
- Chặn / lưu ý: hộp ghi "Ngày lấy hàng cũ bị xoá; thẻ đã qua cổng giao hàng thì lùi về trước cổng." Ngày mới "Không sau ngày lắp … — muộn hơn thì xin Sale dời ngày lắp trước." Hộp không có ô giờ: giờ lấy hàng cũ (08:00) mất. Không có nút giao một phần / nhiều chuyến. Khối "Đơn làm lại đang chờ" và nút này tải chậm hơn phần trên của thẻ.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (lần bấm đầu gặp "Máy chủ đang bận, chưa ghi xong…", bấm lại sau 2 phút thì ghi) (#8)

### Báo sự cố / bảo hành trên thẻ đã nghiệm thu
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Lắp đặt – Vận chuyển → Danh sách → "Xem 2 bản ghi đã kết thúc" → bấm tên thẻ → tab "Phát sinh" → kéo xuống qua "Phân công phát sinh", "Hành trình deal" tới "Phát sinh (0)" → nút "+ Ghi phát sinh" → nút "Lưu phát sinh"
- Điền gì: "Loại phát sinh" chọn "Sự cố"; "Mức sự cố *" chọn "Xử lý tại chỗ"; "Tính phí" để "Không phí"; "Sự cố gì *" (vd. `[THỬ-V15-M4] Bảo hành: khách báo bản lề cửa vách tắm bị xệ…`). "Ảnh sự cố" không bắt buộc.
- Thấy gì khi xong: "Phát sinh (1)" — dòng "Sự cố · Không phí · Xử lý tại chỗ · Đang mở", nội dung, ngày, người ghi; nút "Đóng sự cố".
- Chặn / lưu ý: công ty chỉ cấu hình loại "Sự cố" (không có "Bảo hành"). Thẻ vẫn "Kết thúc", không quay lại "VIỆC ĐANG MỞ"; Lịch sử thẻ không ghi dòng nào.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#6)

### Đóng sự cố đã xử lý
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: trong thẻ → tab "Phát sinh" → "Phát sinh (N)" → nút "Đóng sự cố" bên phải dòng sự cố → hộp "Đóng sự cố" → nút "Đóng sự cố"
- Điền gì: "Cách xử lý *" (vd. `[THỬ-V15-M4] Đã thay gioăng tại nhà khách (thử đóng sự cố)`)
- Thấy gì khi xong: dòng sự cố đổi nhãn "Đang mở" → "Đã đóng", thêm dòng "Cách xử lý: … · Thử Lắp Đặt · 10:21 14/12/2026".
- Chặn / lưu ý: hộp ghi "Sự cố không xoá được; đóng thì giữ nội dung, người đã được báo nhận tin đã xử lý." Lượt 2 lưu mất ~20 giây (máy chủ chậm).
- Đã thử: lượt 2 Đạt (#6, chỉ thử một lượt)

### Hẹn ngày đến bảo hành
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: trong thẻ → tab "Phát sinh" → kéo xuống cuối "Lịch hẹn" → nút "+ Tạo lịch hẹn" → nút "+ Tạo lịch hẹn" (cuối hộp)
- Điền gì: "Tiêu đề *" (điền sẵn tên thẻ; sửa vd. `[THỬ-V15-M4] Bảo hành bản lề vách tắm — thẻ #6`); "Người phụ trách" để "— Tôi —"; "Ngày *" gõ `16/12/2026` (hoặc bấm biểu tượng lịch); "Loại sự kiện" chọn "Bảo hành"; "Giờ bắt đầu" gõ `09:00`
- Thấy gì khi xong (chờ vài giây): dưới "Lịch hẹn" có "#23 [THỬ-V15-M4] Bảo hành bản lề vách tắm — thẻ #6 · Lên lịch · Thử Lắp Đặt · hẹn 16/12/2026 · Loại sự kiện: Bảo hành · Giờ bắt đầu: 09:00"; "Hành trình deal" thêm thẻ ở cột Sự kiện. Kiểm: Trang chủ → ô "Sự kiện – Lịch lắp đặt" → "Vào phân hệ" → tab "Lịch" (mở sẵn): ô ngày 16 có lịch này.
- Chặn / lưu ý: lịch hẹn không hiện ở "Lịch lắp tuần" của Lắp đặt (chỉ Giao / Lắp). Ô giờ là ô chữ: gõ đúng dạng `09:00`.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#6, sự kiện #23, #24)

### Đưa thẻ qua các bước giao và lắp (khi xưởng đã xong)
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Lắp đặt – Vận chuyển → Danh sách → bấm tên thẻ → thanh "Tiến trình" bấm lần lượt vòng 2 "Lên lịch giao" → vòng 3 "Vận chuyển" → vòng 4 "Lắp đặt" (bấm một vòng, chờ đổi màu xanh rồi mới bấm vòng sau)
- Điền gì: không
- Thấy gì khi xong: vòng đã qua có dấu tích xanh và ngày; nhãn dưới tên thẻ đổi theo ("Lên lịch giao" → "Vận chuyển" → "Lắp đặt"); ô đầu trái đổi thành "HẠN CỘT · <tên bước>"; tab "Lịch sử" thêm một dòng mỗi bước.
- Chặn / lưu ý: chỉ đi được khi thẻ Sản xuất đã ở cột "Hoàn thành – đóng gói" (nhãn "Lắp đặt tạm · chờ xưởng bàn giao" đã mất). Bước cuối "Nghiệm thu – bàn giao" vai Đội lắp đặt **không** bấm được: "Cần quyền "Chốt / thắng" để đưa vào giai đoạn Nghiệm thu – bàn giao" — đúng thiết kế: người chốt nghiệm thu là vai Điều phối VC – LĐ (Phúc Đạt hiện chưa ai có vai này, ngoài quản trị).
- Đã thử: lượt 3 Đạt tới "Lắp đặt" (#9, 15:06–15:09; chỉ một lượt vì thẻ không lùi lại được)

### Chuyển thẻ sang "Lên lịch giao" khi xưởng chưa bàn giao (bị chặn)
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Lắp đặt – Vận chuyển → Danh sách → bấm tên thẻ đang "Tiếp nhận" → thanh "Tiến trình" bấm vòng số 2 "Lên lịch giao"
- Điền gì: không
- Thấy gì khi xong: thẻ đứng yên ở "Tiếp nhận"; dải đỏ: "Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất [Sản xuất #45] [THỬ-V13-N1] Tủ bếp chữ L — anh Thử Mười Ba Một đang ở "Gia công"). Chờ xưởng chuyển thẻ tới cột "Hoàn thành – đóng gói" rồi mới chuyển cột"
- Chặn / lưu ý: đây là chặn đúng; câu nêu tên cột thật của pipeline Sản xuất (cột mà xưởng phải chuyển thẻ tới). Trước khi áp 573 (lượt 1–2), câu cũ nhắc cột "Bàn giao Lắp đặt" không có thật. Khối "Lệnh lắp đặt" ghi sẵn "Lắp đặt tạm · chờ xưởng bàn giao" và cột hiện tại của thẻ Sản xuất.
- Đã thử: lượt 1 Đạt (chặn) · lượt 2 Đạt (chặn, câu y hệt lúc 10:27) (câu cũ) · lượt 3 14:54 sau áp lại 566/573/574: Đạt, câu mới (#7, #9; #8 lượt 3 chưa bấm lại)
