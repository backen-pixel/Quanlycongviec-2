# Đường thao tác · Không gian chung, Kế hoạch phòng ban, Sự kiện

Phiên H vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị", `pm.localhost:5174`, HST Phúc Đạt. Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Cách đổi phân hệ: bấm ô "PHÂN HỆ" trên cùng menu trái → chọn tên phân hệ.
Ba phân hệ này dùng **cùng một khung thẻ**: tab "Tổng quan · Kanban · Danh sách · Hoạt động · Lịch", nút "Tạo thẻ", hộp "Tạo mới · <phân hệ>", khung chi tiết thẻ có "Tiến trình", tab "Công việc · Phát sinh · Tài liệu · Thành viên · Bình luận · Lịch sử · Quy trình & KPI".
Quyền: vai mặc định "Nhân viên" bật đủ 7/7 quyền cả ba phân hệ (thấy ở bước 3 thêm nhân viên); vai thường chưa thử ở vòng này.
Lưu ý chung: hôm thử máy chủ chậm (10–20 giây). Khung xám thì chờ; gặp "Lỗi máy chủ. Thử tải lại; vẫn lỗi thì báo quản trị." thì bấm lại một lần.

## Không gian chung

Tab "Kanban" có 3 cột "Mới giao · Đang xử lý · Chờ phản hồi" (lượt 1 đứng ở khung xám do máy chủ chậm; lượt 2 ra đủ sau ~20 giây).

### Tạo thẻ việc chung và giao người
- Ai làm: quản trị (vai Nhân viên có quyền "Tạo") · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Không gian chung" → tab "Danh sách" (phân hệ mở lại ở tab dùng lần trước) → nút "Tạo thẻ" (góc phải trên) → hộp "Tạo mới · Không gian chung" → ô "Tiêu đề *", ô "Người phụ trách", ô "Mô tả" → nút "Tạo"
- Điền gì: Tiêu đề `[THỬ-V15-H] Việc chung thử`; Người phụ trách "[THỬ-V15] Nhân Viên Mười Lăm"; Mô tả `Thẻ thử vòng 15 phiên H, dữ liệu giả.`
- Thấy gì khi xong: mở khung chi tiết "Không gian chung › #1", tiêu đề thẻ, nhãn "Mới giao"; "Tiến trình" 4 bước "Mới giao · Đang xử lý · Chờ phản hồi · Hoàn thành"; cột trái "Phụ trách [THỬ-V15] Nhân Viên Mười Lăm", "Khu vực TP.Hồ Chí Minh". Bảng "Danh sách" có 1 dòng.
- Chặn / lưu ý: khung chi tiết mất khoảng 30 giây mới hiện hết (máy chủ chậm). Hộp tạo có ô "SĐT khách" dù là việc nội bộ. Danh sách người phụ trách có cả nhân viên chưa có tài khoản.
- Đã thử: lượt 1 Đạt (#1) · lượt 2 Đạt (#2 "[THỬ-V15-H] Việc chung thử lượt 2", khung hiện sau ~20 giây)

### Bình luận trên thẻ
- Ai làm: thành viên thẻ · Địa chỉ thử: pm.localhost:5174
- Đường: mở thẻ (bấm dòng ở "Danh sách") → tab "Bình luận" → ô "Aa — @ nhắc tên, / lệnh nhanh" ở đáy → nút gửi (mũi tên, tên "Gửi")
- Điền gì: `[THỬ-V15-H] bình luận thử trên thẻ chung`
- Thấy gì khi xong: tab thành "Bình luận (1)"; bóng chat xanh bên phải dưới dòng "Hôm nay", giờ gửi.
- Chặn / lưu ý: sau khi gửi khung cuộn xuống đáy, phải cuộn lên mới thấy bình luận.
- Đã thử: lượt 1 Đạt (#1) · lượt 2 Đạt (#2)

### Chuyển giai đoạn thẻ
- Ai làm: thành viên thẻ (quyền "Chuyển giai đoạn") · Địa chỉ thử: pm.localhost:5174
- Đường: mở thẻ → thanh "Tiến trình" → bấm vòng "2 Đang xử lý"
- Điền gì: không
- Thấy gì khi xong: vòng 1 thành dấu tích xanh, nhãn đầu thẻ "Đang xử lý", tab "Lịch sử (2)".
- Chặn / lưu ý: lần bấm đầu báo "Lỗi máy chủ. Thử tải lại; vẫn lỗi thì báo quản trị." (máy chủ quá tải); bấm lại lần 2 thì được.
- Đã thử: lượt 1 Đạt (#1, bấm lần 2) · lượt 2 Đạt (#2, bấm lần 1 là được)

### Lập nhóm nhắn tin và gửi tin
- Ai làm: mọi người có tài khoản · Địa chỉ thử: pm.localhost:5174
- Đường: nút tròn xanh góc phải dưới (mọi trang) → khung "Tin nhắn" → nút ✎ (cạnh "Bật thông báo") → khung "Tin nhắn mới" → nút "Tạo nhóm" → ô "Tên nhóm (vd: Dự án Vinhomes)" → ô "Tìm đồng nghiệp" gõ tên → tick vòng tròn bên phải từng người → nút "Tạo nhóm (2 người)" → ô "Aa — gõ @ để nhắc tên" → Enter
- Điền gì: Tên nhóm `[THỬ-V15-H] Nhóm thử`; người: "Thử Kế Toán", "Thử Sale"; tin `[THỬ-V15-H] tin thử trong nhóm, không cần trả lời`
- Thấy gì khi xong: khung nhóm "[THỬ-V15-H] Nhóm thử · 3 thành viên", dòng "Nguyễn Quản Trị đã tạo nhóm "[THỬ-V15-H] Nhóm thử"", tin của mình bóng xanh bên phải.
- Chặn / lưu ý: chỉ chọn tài khoản Thử. Danh sách đồng nghiệp của quản trị HST có cả người các công ty khác trong HST. Nhóm đã tạo hiện trong danh sách khung "Tin nhắn" kèm tin cuối.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt ("[THỬ-V15-H] Nhóm thử 2")

## Kế hoạch phòng ban

### Tạo thẻ kế hoạch có hạn
- Ai làm: quản trị (vai Nhân viên có quyền "Tạo") · Địa chỉ thử: pm.localhost:5174
- Đường: ô phân hệ "Kế hoạch phòng ban" → (tab "Kanban", cột "Kế hoạch", "Đang làm") → nút "Tạo thẻ" → hộp "Tạo mới · Kế hoạch phòng ban" → ô "Tiêu đề *", "Hạn chót" (gõ dd/mm/yyyy), "Mô tả" → nút "Tạo"
- Điền gì: Tiêu đề `[THỬ-V15-H] Kế hoạch tuần thử`; Hạn chót `31/12/2026`; Người phụ trách để "Nguyễn Quản Trị (tôi)"
- Thấy gì khi xong: khung chi tiết "Kế hoạch phòng ban › #1", nhãn "Kế hoạch", góc phải "Hạn thẻ: 31/12/2026 · còn 17 ngày"; "Tiến trình" 3 bước "Kế hoạch · Đang làm · Hoàn thành".
- Chặn / lưu ý: hộp tạo có ô "SĐT khách", "Giá trị (đ)" không hợp với kế hoạch nội bộ. "Bảng tuần" chỉ hiện thẻ **kết thúc trong tuần**: thẻ hạn 31/12 không hiện ở tuần 14–20/12.
- Đã thử: lượt 1 Đạt (#1) · lượt 2 Đạt (#3)

### Thêm việc con và đánh dấu xong
- Ai làm: thành viên thẻ · Địa chỉ thử: pm.localhost:5174
- Đường: mở thẻ → tab "Công việc" → ô "Thêm việc, vd. Đo đạc tại nhà" → nút "+ Thêm" → tick ô vuông trước tên việc
- Điền gì: `[THỬ-V15-H] việc con thử`
- Thấy gì khi xong: "Việc (1/1)", "100% hoàn thành", dưới việc "Xong 14/12/2026 · Nguyễn Quản Trị".
- Chặn / lưu ý: không
- Đã thử: lượt 1 Đạt (#1) · lượt 2 Đạt (#3; việc gạch ngang khi xong)

### Thêm đầu việc vào bảng kế hoạch tuần
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Kế hoạch phòng ban" → menu trái "Bảng tuần" → chờ bảng hiện → dòng cuối, ô "Thêm đầu việc… (Enter để lưu)" → gõ → **Enter**
- Điền gì: `[THỬ-V15-H] đầu việc tuần thử`; ngày để mặc định 14/12/2026 – 20/12/2026
- Thấy gì khi xong: đầu trang "14/12/2026 – 20/12/2026 · 1 đầu việc"; ô "ĐẦU VIỆC TRONG TUẦN 1"; nhóm "CHƯA CÓ NHÓM ĐẦU VIỆC 1 việc", dòng "1.1", "Thường", "Chưa giao", 14/12 – 20/12, trạng thái "Kế hoạch", "0%". Mỗi đầu việc cũng là **một thẻ** ở Kanban "Kế hoạch phòng ban" (đầu việc lượt 1 thành thẻ #2, cột "Kế hoạch", hạn 20/12).
- Chặn / lưu ý: bấm nút "+ Thêm" lần đầu thì báo "Máy chủ đang bận, chưa trả lời xong. Thử lại sau ít phút." và **không lưu**; tải lại trang, gõ lại, bấm Enter thì được. Ô người mặc định ghi "— Tôi / chưa giao —" nhưng dòng lưu ra "Chưa giao".
- Đã thử: lượt 1 Đạt (lần 2; thành thẻ #2) · lượt 2 Đạt (Enter lần 1 là lưu; "2 đầu việc")

## Sự kiện – Lịch lắp đặt (phần chung; phần xưởng / lắp đặt xem `san-xuat.md`, `lap-dat.md`)

### Tạo sự kiện và xem trên lịch
- Ai làm: quản trị (vai Nhân viên có quyền "Tạo") · Địa chỉ thử: pm.localhost:5174
- Đường: ô phân hệ "Sự kiện – Lịch lắp đặt" → nút "Tạo thẻ" → hộp "Tạo mới · Sự kiện – Lịch lắp đặt" → ô "Tiêu đề *", "Hạn chót", "Mô tả" → nút "Tạo" → đóng khung (dấu ×) → tab "Lịch"
- Điền gì: Tiêu đề `[THỬ-V15-H] Họp phòng nhân sự thử`; Hạn chót `18/12/2026`
- Thấy gì khi xong: khung chi tiết "Sự kiện – Lịch lắp đặt › #25", nhãn "Lên lịch", "Hạn thẻ: 18/12/2026 · còn 4 ngày"; "Tiến trình" 4 bước "Lên lịch · Đã xác nhận · Đang thực hiện · Hoàn thành". Tab "Lịch" tháng 12/2026: ô ngày 18 có "[THỬ-V15-H] Họp phòng nhân sự thử".
- Chặn / lưu ý: ngày nhiều thẻ thì ô lịch ghi "+1 thẻ". Kanban "Lên lịch" đang có 24–25 thẻ thử các vòng trước (hoàn thiện SX, lắp đặt, khảo sát…).
- Đã thử: lượt 1 Đạt (#25, ô 18) · lượt 2 Đạt (#31 "[THỬ-V15-H] Họp phòng nhân sự lượt 2", hạn 19/12, ô 19)
