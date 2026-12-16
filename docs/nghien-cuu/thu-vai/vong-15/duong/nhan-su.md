# Đường thao tác · Nhân sự

Phiên H vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị", `pm.localhost:5174`, HST Phúc Đạt. Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Cách đổi phân hệ: bấm ô "PHÂN HỆ" trên cùng menu trái → chọn tên phân hệ. Hoặc từ Trang chủ bấm "Vào phân hệ →" ở thẻ phân hệ.
Quản trị thấy mọi nút. Vai thường: ghi ở dòng "Ai làm" những gì đã biết (từ vòng 13: vai Nhân viên chỉ xem hồ sơ, không thấy lương; vai Nhân sự không thêm được chức danh).
Lưu ý chung: hôm thử máy chủ chậm (10–20 giây mỗi lần). Trang đứng ở khung xám thì **chờ**, đừng bấm lại.

### Thêm nhân viên mới (không cấp tài khoản)
- Ai làm: quản trị; vai "Nhân sự" làm được (vòng 13). Vai thường không thấy mục "Thêm mới nhân sự". · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → thẻ "Nhân sự" → "Vào phân hệ →" → nút "Thêm mới nhân sự" (góc phải trên) → hộp 4 bước:
  - Bước 1 "Thông tin cá nhân": ô "Họ và tên *" → nút "Tiếp tục: Bước 2 (Hợp đồng & Chế độ)"
  - Bước 2 "Hợp đồng & Chế độ": chọn "2. Phòng ban", "3. Khu vực", "Quản lý trực tiếp", ô "Lương thoả thuận thực tế (VNĐ / tháng)" → nút "Tiếp tục: Bước 3 (Tài khoản & Phân quyền)"
  - Bước 3 "Tài khoản & Phân quyền": **để trống** "Email công vụ (dùng để đăng nhập)" → nút "Tiếp tục: Bước 4 (Cấp phát tài sản & Xác nhận)"
  - Bước 4: đọc khung "Rà soát lần cuối" (dòng "Cấp tài khoản: Không") → nút "Lưu hồ sơ nhân sự"
- Điền gì: Họ tên `[THỬ-V15] Nhân Viên Mười Lăm`; Phòng ban "Hành chính - Nhân sự"; Khu vực "TP.Hồ Chí Minh"; Quản lý "Nguyễn Quản Trị"; Lương `9000000`. Vai để mặc định "Nhân viên".
- Thấy gì khi xong: mở thẳng trang hồ sơ, mã **NV08296**, nhãn "Thử việc", dòng "Chưa có chức danh", "Hành chính - Nhân sự / Công ty Nhôm Kính Phúc Đạt". Khung "Nhật ký hoạt động gần nhất" có 4 dòng ("Tạo hồ sơ", "Gán vị trí công tác"…). Danh sách nhân viên lên **28 nhân sự** (lượt 2: NV08297 "[THỬ-V15] Nhân Viên Mười Lăm Hai", 29 nhân sự).
- Chặn / lưu ý:
  - Ô "4. Chức danh công việc" chỉ có "— Chưa chọn —": công ty **chưa có chức danh nào** (xem "Danh mục chức danh").
  - Mỗi bước tự lưu nháp ("Tự động lưu bản nháp lúc …").
  - Vai mặc định "Nhân viên" mô tả "Xem hồ sơ đồng nghiệp cùng công ty" nhưng bật CRM 8/9, Sản xuất 9/9, Lắp đặt 8/8… (như vòng 13).
- Đã thử: lượt 1 Đạt một phần (không gán được chức danh) (NV08296) · lượt 2 Đạt một phần (NV08297, cùng lý do)

### Tìm nhân viên theo phòng ban
- Ai làm: quản trị và mọi vai xem được danh sách · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Danh sách nhân viên" → nút "Bộ lọc" (phải ô tìm) → hộp "Bộ lọc" → ô "Phòng ban" chọn phòng → nút "Xong"
- Điền gì: Phòng ban "Hành chính - Nhân sự" (hoặc gõ "THỬ-V15" vào ô tìm "Tìm theo Họ tên, MNV, Email, Số điện thoại…")
- Thấy gì khi xong: chip "Phòng: Hành chính - Nhân sự ×" cạnh nút; bảng các người của phòng, cột "TRẠNG THÁI" "Thử việc" cho người thử. Lượt 1: 3 dòng có NV08296, ô trên cùng "NHÂN SỰ THỬ VIỆC 2", "CHƯA CÓ TÀI KHOẢN 23". Lượt 2: 3 dòng có NV08297 (NV08296 đã sang Kinh doanh), "29 nhân sự", "NHÂN SỰ THỬ VIỆC 3", "CHƯA CÓ TÀI KHOẢN 24".
- Chặn / lưu ý: không
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem lương, CCCD, ngân hàng của một nhân viên
- Ai làm: quản trị, vai "Nhân sự". Vai thường không thấy khối này (vòng 13). · Địa chỉ thử: pm.localhost:5174
- Đường: "Danh sách nhân viên" → ô tìm gõ tên → bấm dòng nhân viên (bên phải mở khung "Xem nhanh hồ sơ") → cuộn khung đó, nút "Mở toàn bộ hồ sơ 360°" → trang hồ sơ, khối "Hợp đồng lao động, Lương & Bảo hiểm" (đang che ••••••) → nút "Xem thông tin nhạy cảm"
- Điền gì: không
- Thấy gì khi xong: hiện "LƯƠNG THOẢ THUẬN (VNĐ/THÁNG) 9.000.000 đ", "SỐ HỢP ĐỒNG HĐLĐ-2026-…", "LOẠI HỢP ĐỒNG Thử việc"; dòng "Lần xem này được ghi nhật ký kiểm toán".
- Chặn / lưu ý: khung "Nhật ký hoạt động gần nhất" của hồ sơ **không** thêm dòng cho lần xem này.
- Đã thử: lượt 1 Đạt (NV08296) · lượt 2 Đạt (NV08297)

### Xem danh mục chức danh
- Ai làm: quản trị (thêm chức danh cần quyền "Sửa cơ cấu tổ chức"; vai Nhân sự không có, vòng 13) · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Danh mục chức danh"
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Danh mục chức danh · CÔNG TY NHÔM KÍNH PHÚC ĐẠT"; bốn ô "ĐANG DÙNG 0", "ĐÃ NGỪNG 0", "CÓ NGƯỜI GIỮ 0", "CHƯA AI DÙNG 0"; bảng "Không có chức danh nào"; cột phải hộp "Thêm chức danh mới" (ô "Tên chức danh *", "Lý do điều chỉnh / tạo mới *", nút "Lưu chức danh").
- Chặn / lưu ý: vòng thử **không lưu** chức danh (là cấu hình công ty). Muốn gán chức danh cho người thì quản trị phải thêm ở đây trước.
- Đã thử: lượt 1 Đạt (chỉ xem) · lượt 2 Đạt (chỉ xem)

### Xem sơ đồ tổ chức
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Sơ đồ tổ chức" → cuộn xuống khối "Công ty Nhôm Kính Phúc Đạt"
- Điền gì: không
- Thấy gì khi xong: "28 nhân sự" (lượt 2: "29 nhân sự", Kinh doanh 11, dòng "2 người chưa xếp phòng ban."); "QUẢN LÝ CÔNG TY Nguyễn Quản Trị"; mỗi phòng một thẻ có số người (vd. "Hành chính - Nhân sự 3"), dòng "QL PHÒNG BAN Chưa có", "TP.HỒ CHÍ MINH · 3 · QL khu vực: Chưa có". Cuối mỗi công ty có "DANH MỤC" phòng ban / khu vực / chức danh.
- Chặn / lưu ý: bấm thẻ phòng **không** mở danh sách người; muốn biết ai ở phòng nào thì dùng "Tìm nhân viên theo phòng ban". Sơ đồ hiện cả 5 công ty của HST (quản trị HST).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Gửi đơn nghỉ phép (cho chính mình)
- Ai làm: mọi người có tài khoản. **Không có cách tạo đơn hộ** cho nhân viên chưa có tài khoản. · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Nghỉ phép" → cột phải "Gửi đơn xin nghỉ" → ô "Loại nghỉ" → lịch nhỏ: **bấm ngày 2 lần** (lần 1 chỉ đặt "Đến ngày", lần 2 đặt cả "Từ ngày") → ô "Thời lượng" → ô "Lý do" → nút "Gửi đơn"
- Điền gì: Phép năm; 29/12/2026 (lượt 2: 30/12 và 31/12); "Nửa ngày — chiều"; lý do `[THỬ-V15] đơn thử lịch, sẽ huỷ`
- Thấy gì khi xong: dòng xanh "Đã gửi đơn — chờ người quản lý duyệt"; ô "ĐANG CHỜ DUYỆT 0.5 ngày", "CÒN LẠI 1.5 ngày"; nút "Danh sách đơn" → tab "Đơn của tôi" có đơn nhãn "Chờ duyệt".
- Chặn / lưu ý: kết quả hiện chậm (10–20 giây); có lần danh sách và ô số **không tự cập nhật**, bấm sang tab khác rồi quay lại mới thấy. Lượt 2, một lần gửi báo dưới form "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." và **không lưu** (ô "Đang chờ duyệt" vẫn 0): tải lại trang, chọn lại, gửi lại thì được. Kiểm "Đơn của tôi" trước khi gửi lại để khỏi trùng.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (đơn 30/12)

### Xem đơn nghỉ trên lịch tháng
- Ai làm: mọi người · Địa chỉ thử: pm.localhost:5174
- Đường: "Nghỉ phép" → nút "Lịch tháng" → cuộn tới ngày nghỉ
- Điền gì: không
- Thấy gì khi xong: ô ngày 29 có nhãn viền đứt "Tôi · ½ chiều" (chú thích "Chờ duyệt"). Dưới lịch là ngày đang chọn: "T2, 14/12/2026", nút "Xin nghỉ ngày này", dòng "Không có ai nghỉ trong ngày này."
- Chặn / lưu ý: trang "Lịch làm việc & Ngày lễ" **không** hiện đơn nghỉ (chỉ giờ làm, công chuẩn, ngày lễ).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (ô 30)

### Huỷ đơn nghỉ của mình
- Ai làm: người gửi đơn · Địa chỉ thử: pm.localhost:5174
- Đường: "Nghỉ phép" → nút "Danh sách đơn" → tab "Đơn của tôi" (danh sách mở lại ở tab dùng lần trước, nên bấm tab này cho chắc) → nút "Huỷ đơn" trên đơn → hộp của trình duyệt "Huỷ đơn này?" → OK
- Điền gì: không
- Thấy gì khi xong: dòng "Đã huỷ đơn."; đơn đổi nhãn "Đã huỷ"; phép về "CÒN LẠI 2 ngày".
- Chặn / lưu ý: hộp hỏi lại là hộp của trình duyệt (không phải hộp của phần mềm).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (đơn 31/12)

### Duyệt / từ chối đơn nghỉ
- Ai làm: quản lý trực tiếp của người gửi; người không có quản lý thì đơn tới quản trị công ty (vòng 13). · Địa chỉ thử: pm.localhost:5174
- Đường (đã bấm, quản trị trên đơn của mình): "Nghỉ phép" → nút "Danh sách đơn" → tab "Đơn của tôi" → nút "Từ chối" trên đơn "Chờ duyệt" → hộp "Từ chối đơn của Nguyễn Quản Trị", ô "Lý do" (dòng "Lý do gửi kèm cho người xin nghỉ (không bắt buộc).") → nút "Từ chối đơn". Đơn của người khác nằm ở tab "Cần duyệt" (vòng này không có đơn nào để thử).
- Điền gì: lý do `[THỬ-V15] thử tự từ chối đơn của mình`
- Thấy gì khi xong: dòng "Đã từ chối đơn" (lượt 2 hiện sau ~15 giây); đơn nhãn "Từ chối", dòng "Từ chối bởi Nguyễn Quản Trị · <lý do>"; phép trả lại.
- Chặn / lưu ý: **quản trị thấy "Duyệt" / "Từ chối" ngay trên đơn của chính mình** (tab "Đơn của tôi"), và tự từ chối được. Tab "Cần duyệt" thì trống. Vai thường (Thử Kế Toán, vòng 13) chỉ thấy "Huỷ đơn" trên đơn mình. Thử bằng đơn 28/12 của quản trị; **không bấm "Duyệt"** để khỏi trừ phép.
- Đã thử: lượt 1 Đạt (từ chối) · lượt 2 Đạt (từ chối đơn 30/12)

### Xem cấu hình giờ làm và ngày lễ
- Ai làm: quản trị (thấy nút "Lưu lịch", "Thêm", "Nạp ngày lễ quốc gia 2026", thùng rác từng ngày lễ) · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Lịch làm việc & Ngày lễ"
- Điền gì: không (không lưu)
- Thấy gì khi xong: khối "Thời gian làm việc (đang dùng mặc định)", "8 giờ/ngày · 6 công/tuần · 48 giờ/tuần"; "Công chuẩn năm 2026" từng tháng; khối "Ngày lễ (hưởng nguyên lương)" 13 ngày năm 2026.
- Chặn / lưu ý: chỉ xem.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem báo cáo hằng ngày theo CRM
- Ai làm: quản trị (thấy người làm CRM trong phạm vi mình) · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Báo cáo hằng ngày" → tab "CRM theo ngày"
- Điền gì: không
- Thấy gì khi xong: dòng "Nhân viên làm CRM trong phạm vi bạn xem, 7 ngày tới 14/12/2026. Mỗi ô: lead mới · chuyển Deal · chốt · khách đã trả lời."; bảng 4 người × 7 ngày, ô "Chưa nộp" hoặc "Nghỉ" (Chủ nhật) kèm 4 số.
- Chặn / lưu ý: lần đầu báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." → bấm "Tải lại" là ra. Ô ghi "Chưa nộp" dù công ty **chưa có mẫu báo cáo** nào.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (lại phải bấm "Tải lại")

### Xem đường vào bảng lương (không chạy)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Bảng lương & phiếu lương"
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Bảng lương", ô tháng "12/2026", nút "Tính lương tháng này", dòng "Chưa tính lương tháng 12/2026."; khối "Phiếu lương của tôi" "Chưa có kỳ lương nào được chốt."
- Chặn / lưu ý: **không bấm "Tính lương tháng này"**. Dev chưa áp 049, 050: không kết luận về lương.
- Đã thử: lượt 1 Đạt (chỉ xem) · lượt 2 Đạt (chỉ xem)

### Xem thuế, bảo hiểm, lương vùng
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: phân hệ "Nhân sự" → menu trái "Thuế, BH & Lương vùng" → chờ khoảng 10 giây
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Thuế, bảo hiểm & lương vùng"; khối "Vùng lương tối thiểu theo nơi làm việc" (công ty và khu vực TP.HCM đều "— Chưa gán —"), "Lương tối thiểu vùng" (01/01/2026 "Đang áp dụng"), "Bảo hiểm bắt buộc & công đoàn"; cột phải "Tính thử thuế một tháng".
- Chặn / lưu ý: chỉ xem; không gán vùng.
- Đã thử: lượt 1 Đạt (chỉ xem) · lượt 2 Đạt (chỉ xem)

### Chuyển phòng ban cho một nhân viên
- Ai làm: quản trị; vai Nhân sự (vòng 13 chưa thử) · Địa chỉ thử: pm.localhost:5174
- Đường: "Danh sách nhân viên" → ô tìm gõ tên → bấm dòng nhân viên (bên phải mở khung "Xem nhanh hồ sơ") → cuộn khung đó, nút "Mở toàn bộ hồ sơ 360°" → trang hồ sơ → nút "Chuyển phòng ban" (hàng nút dưới tên) → hộp "Chuyển phòng ban / vị trí" → ô "Ngày hiệu lực *" → ô "Phòng ban" → ô "Lý do / căn cứ (ghi vào nhật ký)" → nút "Lưu điều chuyển"
- Điền gì: Ngày hiệu lực `15/12/2026`; Phòng ban "Kinh doanh"; Khu vực, Quản lý, Vai giữ như đã điền sẵn; lý do `[THỬ-V15-H] chuyển phòng thử, dữ liệu giả`
- Thấy gì khi xong: dòng "Đã lưu điều chuyển"; đầu hồ sơ "Kinh doanh / Công ty Nhôm Kính Phúc Đạt"; khối "Quá trình công tác" "2 dấu mốc": "15/12/2026 – HIỆN TẠI · Kinh doanh" và "14/12/2026 – 14/12/2026 · Hành chính - Nhân sự".
- Chặn / lưu ý:
  - Ngày hiệu lực trùng ngày vào làm thì báo **"Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại"**. Người mới vào hôm nay: chọn từ ngày mai.
  - Mỗi người chỉ chuyển được **một lần mỗi ngày**.
  - Lúc máy chủ bận, hộp mở ra **trống hết** ("— Không —") mà không báo lỗi. Đừng lưu; bấm "Huỷ", tải lại trang rồi mở lại.
  - Ngày hiệu lực là ngày mai nhưng đầu hồ sơ đã đổi phòng ngay hôm nay.
- Đã thử: lượt 1 Đạt (NV08296) · lượt 2 Đạt (NV08297)
