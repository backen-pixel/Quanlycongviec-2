# Đường thao tác trên giao diện QLCV-2 — theo từng mục

Gộp ngày 14/12/2026 từ vòng thử vai 15 (6 phiên, mỗi đường bấm 2 lượt trên web dev). Dùng để báo cáo "làm việc X trên giao diện thế nào".
Chỉ có đường **đã bấm thật và ra đúng kết quả**. Chữ trong ngoặc kép là chữ trên màn hình. Dữ liệu mẫu đều là dữ liệu giả `[THỬ-V15]`.
Bản gốc từng mục ở `duong/`; biên bản chi tiết (kể cả chỗ Lỗi) ở `sale.md`, `xuong.md`, `lap-dat.md`, `ke-toan-kho.md`, `nhan-su.md`, `pm.md`.

**Cách dùng để báo cáo:** mỗi chức năng có 6 dòng — Ai làm · Đường (bấm gì theo thứ tự) · Điền gì · Thấy gì khi xong · Chặn / lưu ý · Đã thử (lượt 1, lượt 2, mã thẻ).
Báo cáo một việc: chép dòng "Đường" và "Thấy gì khi xong"; nếu bị chặn thì chép câu chặn nguyên văn.

**Chưa có đường vì còn lỗi (14/12):**
- Lập thẻ Lắp đặt có người nhận lệnh — hộp Kế hoạch SX & VC/LĐ trên deal (S5) và hộp Bàn giao Lắp đặt của Xưởng (X4): ô "Người lắp nhận lệnh" trống. Gốc: 573/574 chưa có hiệu lực trên CSDL dev (đang kiểm).
- Câu chặn Lắp đặt khi xưởng chưa bàn giao (L5): còn câu cũ. Cùng gốc.
- Kinh doanh đổi người phụ trách sang người ngoài phạm vi (S4): bị chặn "Vị trí mới nằm ngoài phạm vi của bạn", câu lỗi bị hộp che. Cần chốt luật.
- Kế toán tự ghi thu (K1): vai Kế toán chưa có quyền ghi thu. Cần chốt luật.

## Mục lục

| Mục | Số đường | Phần |
|---|---|---|
| Đường thao tác · Nhân sự | 14 | [xem](#nhan-su) |
| Đường thao tác — CRM (Kinh doanh) | 15 | [xem](#crm) |
| Đường thao tác — Sản xuất (vai Xưởng) | 13 | [xem](#san-xuat) |
| Đường thao tác — Lắp đặt – Vận chuyển | 7 | [xem](#lap-dat) |
| Đường thao tác — Thu mua và Kho | 8 | [xem](#thu-mua-kho) |
| Đường thao tác — Kế toán | 5 | [xem](#ke-toan) |
| Đường thao tác · Dự án (tổng quan) | 2 | [xem](#du-an) |
| Đường thao tác · Không gian chung, Kế hoạch phòng ban, Sự kiện | 8 | [xem](#chung) |
| Đường thao tác · Hệ thống (Phân quyền, Nhật ký, Thùng rác, Quy trình) và Marketing | 8 | [xem](#he-thong) |
| Đường thao tác · Cài đặt CRM / Sản xuất / Lắp đặt | 7 | [xem](#cai-dat) |

<a id="nhan-su"></a>

## Đường thao tác · Nhân sự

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

---

<a id="crm"></a>

## Đường thao tác — CRM (Kinh doanh)

Vòng 15, phiên S (Thử Sale · Kinh doanh), 14/12/2026. Địa chỉ thử: `sale.localhost:5174`. Công ty Nhôm Kính Phúc Đạt.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Dữ liệu mẫu đều là dữ liệu giả `[THỬ-V15]`.
Lưu ý chung: khi máy chủ bận, trang hiện băng đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." — chờ rồi kiểm lại trước khi bấm lần hai (tránh tạo trùng).

### Tạo lead mới
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: Trang chủ → ô "CRM — Kinh doanh" → "Vào phân hệ" → nút "Tạo thẻ" (góc phải trên) → hộp "Tạo mới · CRM — Kinh doanh" → nút "Tạo"
- Điền gì: "Tiêu đề \*" `[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một`; "SĐT khách" `0900000151`; (tuỳ chọn) "Người phụ trách" (mặc định "Thử Sale (tôi)"), "Hạn chót", "Ưu tiên", "Giá trị (đ)", "Mô tả"
- Thấy gì khi xong: thẻ mở ngay, đầu thẻ "CRM — Kinh doanh › Lead › #506", tiêu đề tự thêm " — 0900000151", nhãn "Mới", "Tiến trình Lead" ở bước 1 "Mới"
- Chặn / lưu ý: nếu SĐT thuộc khách đang có thẻ mở, hộp hiện khung vàng "Khách này đang có thẻ #504 (Mới, Thử Sale)" · nút "Mở thẻ" · "Vẫn tạo thẻ mới được nếu đây là nhu cầu khác." (lượt 1, khi khách chỉ có deal đã chốt, không báo)
- Đã thử: lượt 1 Đạt (#504, #505, #506, #508) · lượt 2 Đạt (#512, #514)

### Gắn khách cũ vào lead (khách quay lại, trùng SĐT)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ lead → khối "KHÁCH HÀNG" (cột trái) → nút "Gắn khách" → ô "Tìm khách có sẵn theo tên hoặc…" → gõ SĐT → nút "Gắn" ở dòng khách
- Điền gì: SĐT `0900000131`
- Thấy gì khi xong: khối KHÁCH HÀNG hiện `[THỬ-V13-N1] Anh Thử Mười Ba Một`, SĐT, địa chỉ cũ; bấm "Hồ sơ" → trang khách: "SỐ THẺ 3", mục "Các thẻ của khách" có cả lead mới #504 và deal cũ #473
- Chặn / lưu ý: phải tự gắn; ô tìm trên cùng ("Tìm lead / deal theo tên, SĐT, #số…") gõ SĐT chỉ ra thẻ có SĐT trong tiêu đề
- Đã thử: lượt 1 Đạt (#504) · lượt 2 Đạt (#514)

### Tạo khách mới cho lead
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ lead → khối "KHÁCH HÀNG" → nút "Gắn khách" → "+ Tạo khách mới" (dưới danh sách) → ô "Tên khách \*", "Số điện thoại", "Nguồn" → nút "Tạo và gắn"
- Điền gì: Tên khách `[THỬ-V15-M3] Công ty Thử Mười Lăm Ba`; Số điện thoại `0900000153` (ô **không tự điền** SĐT của lead, phải gõ)
- Thấy gì khi xong: khối KHÁCH HÀNG hiện tên khách, nhãn "Nhập tay", SĐT; có "Hồ sơ", "Sửa"
- Đã thử: lượt 1 Đạt (#505, #506, #508) · lượt 2 Đạt (#512)

### Chuyển lead sang deal
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ lead → nút "Thao tác" (góc phải trên) → "Sang Deal" → hộp "Chuyển Lead sang Deal" → nút "Chuyển sang Deal"
- Điền gì: "Địa chỉ khách hàng" `Số 153 đường Thử V15, phường Thử`; "Khu vực" `TP.Hồ Chí Minh` (bắt buộc); "Tên Deal" (hộp tự thay theo mẫu "Tên khách - Địa chỉ - Số điện thoại" → xoá, gõ lại tên mong muốn); "Người phụ trách sau khi chuyển"
- Thấy gì khi xong: đầu thẻ "… › Deal › #505", nhãn "Deal mới", "Tiến trình Deal" bước 1 "Deal mới", "Hạn thẻ: 16/12/2026 · còn 2 ngày"
- Chặn / lưu ý: ô kiểm phía trên hộp ghi đỏ mục còn thiếu ("Khu vực: Chưa có (bắt buộc)", "Số điện thoại: Chưa có (bắt buộc)"); lúc máy chủ bận có thể chỉ lưu tên + khu vực mà thẻ vẫn là Lead — mở lại thẻ kiểm, bấm lại
- Đã thử: lượt 1 Đạt (#505, #506; #508 qua ở lần 3) · lượt 2 Đạt (#512)

### Báo giá nhiều dòng có chiết khấu
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal → khối "BÁO GIÁ · HOÁ ĐƠN" (cột trái) → "Mở" → hộp "Dòng hàng & báo giá" → nút "+ Dòng tự nhập" (mỗi dòng một lần) → điền các ô, đi ô bằng phím Tab → nút "Lưu dòng hàng" → nút "+ Tạo báo giá" → hộp "Tạo báo giá" → nút "Tạo báo giá"
- Điền gì (mỗi dòng: Hàng hoá / dịch vụ · Quy cách · ĐVT · SL · Đơn giá · CK % · VAT %):
  - Tủ bếp dưới · Thùng MDF chống ẩm · md · `3,5` · 3.000.000 · 5 → 9.975.000
  - Máy hút mùi · Kính cong 70 cm · cái · 1 · 8.000.000 · 5 → 7.600.000
  - Bếp từ đôi · Âm bàn 2 vùng nấu · cái · 1 · 12.000.000 · 5 → 11.400.000
  - Hộp "Tạo báo giá": "Hiệu lực đến" (mặc định +15 ngày), "Chiết khấu tổng" + "Tính theo" (% tiền hàng — cách khác để chiết khấu cả đơn; để 0 nếu đã CK từng dòng), "Điều khoản thanh toán" chọn mẫu "Thanh toán 100% khi ký hợp đồng."
- Thấy gì khi xong: "Tổng cộng 28.975.000 đ", "Bằng chữ: Hai mươi tám triệu chín trăm bảy mươi lăm nghìn đồng."; dòng chứng từ "BG-00045 v1 · Nháp · Hết hạn 29/12/2026 · 28.975.000 đ · → Lập đơn"
- Chặn / lưu ý: số lẻ gõ **dấu phẩy** (`3,5`); gõ `3.5` thành 35. Chữ cam "Chưa lưu — giá trị thẻ và báo giá mới chỉ lấy dòng hàng đã lưu." nhắc bấm "Lưu dòng hàng" trước khi tạo báo giá
- Đã thử: lượt 1 Đạt (#506, BG-00045) · lượt 2 Đạt (#508, BG-00046, 31.350.000)

### Chia đợt thanh toán (một đợt 100%)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: hộp "Dòng hàng & báo giá" → mục "Đợt thanh toán" → "Sửa" → dòng có sẵn "Đặt cọc" (đổi tên) → ô "Số tiền", ô ngày → nút "Lưu" (thêm đợt: "+ Thêm đợt")
- Điền gì: tên `Thanh toán 100% khi ký`; số tiền `28975000`; hạn `16/12/2026`
- Thấy gì khi xong: "Thanh toán 100% khi ký · hạn 16/12/2026 · 0 đ / 28.975.000 đ"
- Chặn / lưu ý: nhập số tiền, không có ô %
- Đã thử: lượt 1 Đạt (#506) · lượt 2 Đạt (#508)

### Lập đơn hàng và hoá đơn từ báo giá
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: hộp "Dòng hàng & báo giá" → dòng BG → nút "→ Lập đơn" → hộp "Lập đơn hàng" → nút "Lập đơn hàng" → dòng DH → nút "→ Lập hoá đơn" → hộp "Lập hoá đơn" → nút "Lập hoá đơn"
- Điền gì: để mặc định (Điều khoản, Ghi chú bỏ trống thì giữ như BG / DH); "Hạn thanh toán" mặc định +7 ngày (21/12/2026)
- Thấy gì khi xong: BG-00045 → "Chấp nhận"; "DH-00044 · Mới · 28.975.000 đ"; "HD-00066 · Chưa thu · 28.975.000 đ"; mục Công nợ "Hoá đơn 28.975.000 đ · Đã thu 0 đ · Còn nợ 28.975.000 đ"
- Chặn / lưu ý: máy chủ chậm thì hoá đơn hiện sau 10–20 giây — **đừng bấm lại**. Xong thì đóng hộp bằng nút "Đóng" (phím Esc đóng luôn cả thẻ)
- Đã thử: lượt 1 Đạt (#506, HD-00066) · lượt 2 Đạt (#508, DH-00045, HD-00067)

### Chốt deal (Đã ký hợp đồng)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal → "Tiến trình Deal" → bấm bước cuối "Đã ký hợp đồng" → hộp "Chuyển sang "Đã ký hợp đồng"?" → nút "Vẫn chuyển" → hộp "Còn việc chặn chuyển giai đoạn" → nút "Xong" từng việc; việc có nhãn "Cần điền form" → nút "Điền phiếu khảo sát" → hộp "Phiếu khảo sát" → nút "Lưu và xong việc" → hộp "Đã xong việc chặn" → nút "Chuyển tiếp"
- Điền gì (phiếu khảo sát, ô \*): "Địa chỉ công trình" `Số 151 đường Thử V15, phường Thử`; "Ngày khảo sát" 14/12/2026; "Người khảo sát" `Thử Sale`; "Loại công trình" Nhà phố; "Loại tủ" Chữ L; "Nhu cầu khách" `Tủ dưới + bếp từ + máy hút mùi`
- Thấy gì khi xong: đầu thẻ "… › Khách hàng › #506", nhãn "Sản xuất", "Kết thúc 14/12/2026"; "Tiến trình Khách hàng" bước "Sản xuất"
- Chặn / lưu ý: hộp đầu liệt kê "Còn thiếu: 5 việc bắt buộc chưa xong… · 6 việc khác chưa xong · Chưa thu tiền cọc (đã thu 0 đ)" — chỉ cảnh báo. Việc chặn còn lại (M1): Tạo sự kiện, Bản hợp đồng, Bản vẽ 2D, Hình ảnh thực tế, Bản vẽ 3D. Việc "Báo giá" tự xong khi đã tạo báo giá (vòng 15: P tạm bỏ "Cần tệp Excel"). Phiếu khảo sát là mẫu tủ bếp; ngành khác chọn "Khác" ở Loại tủ
- Đã thử: lượt 1 Đạt (#506) · lượt 2 Đạt (#508)

### Bàn giao sản xuất
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal đã chốt → nút "Thao tác" → "Kế hoạch SX & VC/LĐ" → hộp "Kế hoạch SX & VC/LĐ" → tick "Đã kiểm tra, thông tin đúng" → nút "Bàn giao Sản xuất"
- Điền gì: "Xưởng \*" Công ty Nhôm Kính Phúc Đạt; "Phân loại \*" Tủ bếp; "NGÀY LẮP \*" (tự điền 23/12/2026, đổi được bằng lịch bên phải); "Đội lắp" `— Xưởng chọn sau —`
- Thấy gì khi xong: băng xanh "Đã bàn giao Sản xuất."; tải lại trang → tab "Phát sinh" → "Hành trình deal": "SẢN XUẤT #47 … Tiếp nhận lệnh · Hạn 21/12/2026 · Chưa giao"; "SỰ KIỆN – LỊCH LẮP ĐẶT" #26 Lắp đặt (23/12), #27 Hoàn thiện SX (21/12)
- Chặn / lưu ý: chọn Đội lắp là một công ty thì phải chọn "Người lắp nhận lệnh \*" — vòng 15 ô này **trống** ("Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước."), nút bàn giao mờ → để "Xưởng chọn sau". Thẻ SX mới chưa có người phụ trách → báo xưởng bằng tin nhắn
- Đã thử: lượt 1 Đạt (#506 → SX #47) · lượt 2 Đạt (#508 → SX #48)

### Chuyển deal sang thua, có lý do
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal → nút "Thao tác" → "Thua" → hộp "Lý do chuyển sang "Thua"" → chọn lý do → nút "Xác nhận chuyển"
- Điền gì: "Chọn lý do \*": Giá cao / **Chọn đơn vị khác** / Không liên lạc được / Chưa có nhu cầu / Khác / Lý do khác…
- Thấy gì khi xong: nhãn "Thua", "Kết thúc 14/12/2026", dòng "Lý do thua / huỷ: Chọn đơn vị khác", nút "Mở lại"; "Tiến trình Deal · Đã dừng ở "Thua""; băng vàng "Thẻ đã kết thúc, còn 12 việc chưa xong." + nút "Đóng việc còn mở"
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512)

### Mở lại deal đã thua
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở deal thua → nút "Mở lại" (cạnh dòng lý do) → hộp "Mở lại thẻ" → nút "Mở lại thẻ" → hộp "Lý do mở lại thẻ, về giai đoạn "Deal mới"" → ô "Lý do \*" → nút "Xác nhận chuyển"
- Điền gì: lý do `Khách gọi lại, đơn vị kia báo trễ 2 tháng`
- Thấy gì khi xong: nhãn "Deal mới", tiến trình về bước 1, "Hạn giai đoạn" hiện lại
- Chặn / lưu ý: **đừng bấm ra ngoài** hộp thứ hai — hộp đóng, thẻ vẫn "Thua", không báo gì
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512)

### Xem lịch sử thay đổi của thẻ
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ → tab "Lịch sử (n)"
- Thấy gì khi xong: "Lịch sử thay đổi", mỗi dòng có người + giờ: "Chuyển Thua → Deal mới · Lý do: Khách gọi lại…", "Chuyển Deal mới → Thua · Lý do: Chọn đơn vị khác", "Chuyển Mới → Chuyển Deal", "Sửa tiêu đề, khu vực", "Sửa đối tác" (= gắn khách), "Tạo bản ghi"
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512)

### Thêm thành viên vào thẻ (để xưởng / đội lắp theo dõi)
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ → tab "Thành viên (n)" → nút "Thêm thành viên" → hộp "Thêm thành viên" → ô tìm → tick người → nút "Đưa người vào danh sách chờ" → nút "Thêm n thành viên"
- Điền gì: ô tìm `Thử`; tick "Thử Lắp Đặt", "Thử Sản Xuất"; "Quyền mặc định" Tham gia
- Thấy gì khi xong: "Thành viên (3)", nhãn "Tham gia 2", mỗi người một dòng vai "Tham gia"
- Đã thử: lượt 1 Đạt (#505) · lượt 2 Đạt (#512, Thử Sản Xuất)

### Bình luận nhắc người trên deal
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: mở thẻ → tab "Bình luận" → ô "Aa — @ nhắc tên, / lệnh nhanh" → gõ `@` → chọn tên trong gợi ý → gõ nội dung → nút gửi (mũi tên xanh) hoặc Enter
- Điền gì: `@Nguyễn Quản Trị [S7 V15] …` hoặc `@Tất cả …`
- Thấy gì khi xong: bong bóng xanh có tên được nhắc tô nền, giờ gửi; tab đổi "Bình luận (n)"
- Chặn / lưu ý: gợi ý @ chỉ có "Tất cả — người phụ trách và người tham gia", Nguyễn Quản Trị, Thử Kế Toán; **không @ được Thử Sản Xuất / Thử Lắp Đặt** kể cả khi họ là thành viên → dùng "@Tất cả" sau khi thêm họ làm thành viên. Máy chủ chậm: chờ bong bóng hiện, đừng gửi lại (dễ trùng)
- Đã thử: lượt 1 Đạt một phần (#505, gửi trùng 2 lần) · lượt 2 Đạt một phần (#512, gửi 1 lần đúng 1 bình luận)

### Báo cáo CRM theo kỳ và theo người
- Ai làm: Kinh doanh · Địa chỉ thử: sale.localhost:5174
- Đường: CRM — Kinh doanh → menu trái mục "Báo cáo" (nhóm BÁO CÁO) → trang "Báo cáo CRM — Kinh doanh" → nút kỳ (Hôm nay / Tuần này / Tuần trước / Tháng này / Tháng trước / 30 ngày / Quý này / Năm nay / Tuỳ chỉnh) → tab "Tổng hợp" hoặc "Nhân viên Lead/Deal" → bấm một số trong bảng
- Điền gì: "Tuỳ chỉnh" hiện hai ô ngày (vd. 01/11/2026 – 30/11/2026)
- Thấy gì khi xong: tab "Nhân viên Lead/Deal": thẻ LEAD NHẬN / CHUYỂN DEAL / ĐÃ CHỐT / LEAD → DEAL, bảng mỗi nhân viên một dòng; bấm số Thua của Thử Sale → hộp "Thua — Thử Sale · 1 thẻ" liệt kê thẻ
- Chặn / lưu ý: lúc máy chủ nghẽn, thẻ tóm tắt tab "Tổng hợp" có thể lệch bảng ngay dưới (lượt 1: 38/23/79% so với 45/27/93%); tải lại khi máy chủ êm thì khớp (lượt 2: 49/29/94%). Có nút "Xuất CSV" (chưa bấm tải trong vòng này)
- Đã thử: lượt 1 Đạt một phần · lượt 2 Đạt

## Chưa có đường (Lỗi ở vòng 15, không ghi đường)
- **Đổi người phụ trách deal** (Thao tác → "Đổi phụ trách" → hộp "Chuyển người phụ trách" → "Chuyển"): không lưu; đóng hộp mới thấy băng đỏ trên trang "Vị trí mới nằm ngoài phạm vi của bạn" (vai Kinh doanh, #508, #512). Cần chốt Sale có được chuyển cho người ngoài phạm vi không.
- **Lập Lắp đặt từ deal** (Kế hoạch SX & VC/LĐ → Đội lắp là công ty → "Người lắp nhận lệnh \*"): ô trống, "Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước." (#506, #508).
- **@ đích danh xưởng / đội lắp** trong bình luận: không có trong gợi ý → dùng "@Tất cả" sau khi thêm họ làm thành viên.

---

<a id="san-xuat"></a>

## Đường thao tác — Sản xuất (vai Xưởng)

Vòng 15, 14/12/2026. Ai làm: **Thử Sản Xuất · Quản đốc xưởng**, công ty Nhôm Kính Phúc Đạt. Địa chỉ thử: `xuong.localhost:5174`.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Menu trái của phân hệ Sản xuất (rê chuột vào thanh trái mới hiện chữ): "Sản xuất" · "Kế hoạch sản xuất" · "Việc của tôi" · "Hạn" · "Cài đặt Sản xuất".
CSDL dev đang chậm: mỗi lần bấm lưu chờ 10–20 giây. Gặp dải đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." thì chờ 1–2 phút rồi bấm lại.
Thẻ thử: SX **#47** `[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một` (deal #506); SX #48 (M5, deal #508); SX #44 (V13-N3); lịch hẹn #22, #30.

### Nhận lệnh sản xuất mới từ chuông
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: chuông (góc phải trên) → nhóm "Xưởng cần xử lý" → bấm dòng "#47 · [THỬ-V15-M1] … Chưa tiếp nhận lệnh · chưa giao" → thẻ mở → ô "Lệnh sản xuất" ở cột trái → nút "Tiếp nhận"
- Điền gì: —
- Thấy gì khi xong: ô Lệnh sản xuất thành "Đã tiếp nhận · Thử Sản Xuất · 10:33 14/12/2026"; "Phụ trách: Thử Sản Xuất"; Lịch sử "Phụ trách: chưa giao → Thử Sản Xuất". Thẻ rời nhóm "Xưởng cần xử lý".
- Chặn / lưu ý: mục "Thông báo" (cuộn chuông xuống) có tin "Lệnh sản xuất mới [Sản xuất #47] … chưa có người phụ trách: cột đầu chưa cài người mặc định…". Thẻ không hiện giá; chỉ "Cọc: Chưa thu / Đã thu".
- Đã thử: lượt 1 Đạt (SX #47) · lượt 2 Đạt (SX #48 "[THỬ-V15-M5] Tủ áo cánh lùa — anh Thử Mười Lăm Năm", tiếp nhận 11:29)

### Tìm một lệnh sản xuất
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Trang chủ → ô "Sản xuất" → "Vào phân hệ →" → tab "Danh sách" → ô "Tìm thẻ, #số, tên thẻ, người phụ trách…" → gõ một phần tên → bấm tên thẻ trong bảng (hoặc Enter ở hộp gợi ý)
- Điền gì: vd. "V15-M1"
- Thấy gì khi xong: hộp gợi ý "#47 [THỬ-V15-M1] … Gia công" ("↑↓ chọn · Enter mở · Esc đóng"); bảng chỉ còn thẻ khớp (Tên thẻ, Giai đoạn, Phụ trách, Hạn, Phân loại). Không khớp: "Không có thẻ nào khớp "V15"." và "Không có bản ghi nào."
- Chặn / lưu ý: bốn ô đếm trên đầu (Lệnh đang mở, Chưa nhận, Quá hạn, Xong tháng này) đổi theo ô tìm. Tab "Kanban" xem theo cột giai đoạn.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#44, #47)

### Thêm việc tay cho lệnh
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → tab "Công việc" → ô "Thêm việc, vd: Đo đạc tại nhà" → gõ tên việc → Enter (hoặc nút "Thêm")
- Điền gì: vd. "[THỬ-V15-X] Bóc tách bản vẽ tủ bếp dưới 3,5 md"
- Thấy gì khi xong: "Việc (0/1)", việc nằm trong nhóm giai đoạn hiện tại (vd. "Gia công · Đang ở"), có "+ Đặt hạn". Tick ô vuông trước tên việc → gạch ngang, "Xong 14/12/2026 · Thử Sản Xuất", "100% hoàn thành".
- Chặn / lưu ý: nút "Bộ nhiệm vụ" mở hộp chọn bộ việc có sẵn — hiện "Chưa có bộ." ở mọi phân loại; "Chỉ quản trị hệ sinh thái sửa được bộ nhiệm vụ."
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (SX #47)

### Chuyển lệnh sang giai đoạn sau
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → khung "Tiến trình" trên đầu → bấm chấm tròn của giai đoạn muốn tới ("Bóc tách kỹ thuật", "Gia công", "Kiểm tra chất lượng", "Hoàn thành – đóng gói")
- Điền gì: —
- Thấy gì khi xong: chấm cũ thành dấu tích xanh, nhãn dưới tên thẻ đổi (vd. "Kiểm tra chất lượng"), ô "HẠN CỘT · …"; Lịch sử "Chuyển Gia công → Kiểm tra chất lượng".
- Chặn / lưu ý: không hỏi việc còn mở của cột trước.
- Đã thử: lượt 1 Đạt (một lần máy chủ bận) · lượt 2 Đạt (SX #47)

### Kiểm tra chất lượng không đạt — trả về Gia công
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: thẻ đang ở "Kiểm tra chất lượng" → khung "Tiến trình" → bấm lùi chấm "Gia công" → hộp "Lý do lùi về giai đoạn "Gia công"" → ô "Lý do *" → nút "Xác nhận chuyển"
- Điền gì: vd. "[THỬ-V15-X] KTCL không đạt: cạnh dán cánh tủ dưới số 2 bong 5 cm, dán lại"
- Thấy gì khi xong: nhãn thẻ về "Gia công"; Lịch sử "Chuyển Kiểm tra chất lượng → Gia công · Lý do: …".
- Chặn / lưu ý: "Xác nhận chuyển" mờ khi lý do trống. Nếu lưu lỗi (máy chủ bận), lý do đã gõ mất — gõ lại.
- Đã thử: lượt 1 Đạt (lần 3 mới ăn, máy chủ bận) · lượt 2 Đạt (SX #47)

### Yêu cầu vật tư cho lệnh
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → cột trái, mục "Vật tư cần mua" → nút "Yêu cầu vật tư" → khung hiện ngay dưới danh sách vật tư (cuộn cột trái xuống) → chọn vật tư hoặc để "— Vật tư ngoài danh mục (gõ tên) —" → điền → nút "Gửi yêu cầu"
- Điền gì: "Tên vật tư" (vd. "[THỬ-V15-X] Ván MDF chống ẩm 17 mm"), "Số lượng" 6, "ĐVT" tấm, ngày cần gõ tay 16/12/2026; "+ Dòng" để thêm dòng
- Thấy gì khi xong: dòng mới trong "Vật tư cần mua": "6 tấm · Chờ mua · cần 16/12/2026 · Thử Sản Xuất". Khi Thu mua đặt hàng, dòng đổi thành "Đã đặt · DM-00012 · NCC xác nhận". Chú thích dưới nút: "Người mua hàng của công ty được báo; bạn được báo khi đặt mua và khi vật tư về."
- Chặn / lưu ý: danh mục vật tư hiện chỉ có "ZZTEST-CT01 · Tủ bếp dưới (thử chứng từ)". Thiết bị trong báo giá (máy hút mùi, bếp từ) đã tự thành dòng "Chờ mua" khi Sale bàn giao. Nếu Thu mua huỷ đơn, dòng thành "Tạm dừng" và chuông báo "… Vẫn cần thì bấm "Mua tiếp"…" → bấm "Mua tiếp" cạnh dòng đó, dòng về "Chờ mua" (đã thử 11:35, #47).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt ("[THỬ-V15-X] Nẹp nhôm chân tủ" 2 cây) (SX #47)

### Đổi hạn chót lệnh sản xuất (gia hạn / kéo sớm)
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → ô "THÔNG TIN" → "Sửa" → ô "Hạn chót" gõ ngày mới → rời ô (Tab) → hộp hiện ra → điền → nút xác nhận → "Xong"
  - Ngày **muộn hơn**: hộp "Gia hạn" → chọn "Bên gây trễ *" (Khách / Nội bộ / Bên thứ ba) → "Lý do *" → nút "Gia hạn"
  - Ngày **sớm hơn**: hộp "Kéo sớm hạn" → "Lý do *" → nút "Kéo sớm hạn"
- Điền gì: vd. Hạn chót 22/12/2026, "Nội bộ", "[THỬ-V15-X] KTCL không đạt, dán lại cạnh cánh số 2 mất thêm 1 ngày"
- Thấy gì khi xong: hộp ghi "Hạn 21/12/2026 → 22/12/2026"; sau lưu "Hạn chót 22/12/2026 · hạn riêng của thẻ"; Lịch sử "Hạn chót: 21/12/2026 → 22/12/2026 · Lý do: Gia hạn (nội bộ): …"; trang Hạn → "Lịch sử gia hạn" có dòng mới ("+1 ngày" / "−1 ngày").
- Chặn / lưu ý: thẻ **không hiện hạn gốc** — xem trong Lịch sử. Sau gia hạn ô "HẠN CỘT" thành "Chưa có · thẻ ghi 22/12" và "XƯỞNG XONG" không tự đổi.
- Đã thử: lượt 1 Đạt (gia hạn 21→22/12) · lượt 2 Đạt (kéo sớm 22→21/12) (SX #47)

### Bình luận trên thẻ SX và @nhắc Sale
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → tab "Bình luận" → ô "Aa — @ nhắc tên, / lệnh nhanh" → gõ chữ, gõ "@" và vài chữ đầu tên (vd. "@Th") → chọn tên trong danh sách hiện ra → nút gửi (mũi tên, bên phải ô)
- Điền gì: vd. "[THỬ-V15-X] #47 đang Gia công, hạn xưởng 21/12. … @Thử Sale nhờ biết."
- Thấy gì khi xong: bong bóng xanh dưới nhãn "Hôm nay" kèm giờ; tab thành "Bình luận (1)"; tên @ tô nền.
- Chặn / lưu ý: chỉ gõ "@" thì có thẻ chỉ hiện "Tất cả — người phụ trách và người tham gia" (#47); gõ thêm chữ mới ra tên. Danh sách @ chỉ gồm người của thẻ (#44: Nguyễn Quản Trị, Thử Sale). **Không có Thử Lắp Đặt.**
- Đã thử: lượt 1 Đạt (#44) · lượt 2 Đạt (#47)

### Tạo lịch hẹn từ thẻ SX
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → nút "Thao tác" (góc phải trên) → "Lịch hẹn" → khung "Lịch hẹn" (mở ở tab "Phát sinh") → điền → nút "Tạo lịch hẹn"
- Điền gì: "Tiêu đề *" (sẵn tên thẻ, sửa được), "Ngày *" gõ tay dạng 17/12/2026; tuỳ chọn: "Người phụ trách" (mặc định "— Tôi —"), "Loại sự kiện" (Lắp đặt / Khảo sát / Bàn giao / Bảo hành / Gặp khách), "Giờ bắt đầu", "Giờ kết thúc", "Địa điểm"
- Thấy gì khi xong: mục "Lịch hẹn" của tab Phát sinh có dòng "#22 [THỬ-V15-X] Hẹn khách xem mẫu cánh tủ áo tại xưởng · Lên lịch · Thử Sản Xuất · hẹn 17/12/2026 · Loại sự kiện: Gặp khách · Giờ bắt đầu: 09:00 · Địa điểm: …". Không có thông báo nổi.
- Chặn / lưu ý: nút "Thôi" để bỏ. Menu "Thao tác" còn: Đơn phát sinh, Đổi phụ trách, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ.
- Đã thử: lượt 1 Đạt (#44 → #22) · lượt 2 Đạt (#47 → #30, 18/12 14:00)

### Xem lịch hẹn của xưởng trên lịch tháng
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Trang chủ → ô "Sự kiện – Lịch lắp đặt" → "Vào phân hệ →" → tab "Lịch" → bấm tên sự kiện trong ô ngày
- Điền gì: —
- Thấy gì khi xong: lịch "Tháng 12, 2026", sự kiện nằm đúng ngày (#22 ở 17, #30 ở 18). Bấm vào mở thẻ sự kiện: tiến trình Lên lịch → Đã xác nhận → Đang thực hiện → Hoàn thành, "Hạn thẻ: 17/12/2026 · còn 3 ngày".
- Chặn / lưu ý: phân hệ mở lại ở tab xem lần trước (có khi là "Danh sách") — bấm tab "Lịch". Xưởng **chỉ thấy lịch hẹn mình tạo**: sự kiện "Lắp đặt" (#26, 23/12) và "Hoàn thiện SX" (#27, 21/12) của M1 do Sale phụ trách **không hiện**. Ngày lắp xem trên thẻ SX (ô "LẮP ĐẶT") hoặc Kế hoạch sản xuất.
- Đã thử: lượt 1 Đạt (#22) · lượt 2 Đạt (#22, #30)

### Xem kế hoạch sản xuất theo ngày
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Sản xuất → menu trái "Kế hoạch sản xuất" → nút "<" / ">" đổi tuần, "Tuần này" quay về; cuộn xuống xem tuần thứ hai; bấm thẻ để mở
- Điền gì: —
- Thấy gì khi xong: "14/12/2026 – 27/12/2026 · 30 đơn đã xếp · 11 chưa xếp"; cột trái "Chưa xếp lịch", mỗi ngày một cột có đếm x/3 (ô "Sức làm 3 đơn / ngày"); thẻ ghi "Lắp dd/mm". #47 ở "T2 21/12" ("Lắp 23/12"), #44 ở "T6 18/12".
- Chặn / lưu ý: kéo thẻ sang ngày khác để đổi ngày xưởng xong (vòng 13 kéo được; vòng này không kéo).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#44, #47)

### Xem lịch sử gia hạn của các thẻ
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Sản xuất → menu trái "Hạn" (mở trang Dự án › Hạn) → tab "Lịch sử gia hạn" → chọn "30 ngày" / "90 ngày" / "1 năm"
- Điền gì: —
- Thấy gì khi xong: bốn ô đếm theo bên gây trễ (KHÁCH, NỘI BỘ, BÊN THỨ BA, KHÔNG GHI) và bảng Lúc · Thẻ · Loại · Từ → sang · Bên gây trễ · Người đổi · Lý do; vd. "11:17 #47 … Kéo sớm hạn · 22/12/2026 → 21/12/2026 −1 ngày" và "10:51 #47 … Gia hạn · 21/12/2026 → 22/12/2026 +1 ngày · Nội bộ".
- Chặn / lưu ý: trang tải chậm; nếu hiện "Máy chủ đang bận…" bấm "Tải lại" sau 1 phút. Tab "Sắp tới" liệt kê hạn thẻ theo 7 / 30 ngày, có nhóm "QUÁ HẠN".
- Đã thử: lượt 1 Đạt (#45) · lượt 2 Đạt (#47)

## Chưa chạy được — chưa dùng để báo cáo

### Bàn giao Lắp đặt từ thẻ SX
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → tab "Phát sinh" → khung "Hành trình deal" → ô Lắp đặt, nút "+ Bàn giao Lắp đặt" → hộp "Bàn giao Lắp đặt"
- Điền gì: "Đơn vị lắp đặt", "Người lắp nhận lệnh *", "Ngày giao hàng *" (gợi ý "Ngày lắp theo deal: 23/12/2026."), "Giờ lấy hàng", "Ghi chú vận chuyển"
- Thấy gì: ô "Người lắp nhận lệnh *" **không có lựa chọn nào**; chữ đỏ "Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước khi bàn giao."; nút "Bàn giao" mờ.
- Chặn / lưu ý: lỗi cả hai lượt (10:47; 11:08 sau khi áp 565→574, đã tải lại trang). Ảnh `../anh/x4-ban-giao-ld-trong-nguoi-47.jpg`, `../anh/x4-l2-ban-giao-ld-trong-nguoi-47.jpg`.
- Đã thử: lượt 1 Lỗi · lượt 2 Lỗi (SX #47)

---

<a id="lap-dat"></a>

## Đường thao tác — Lắp đặt – Vận chuyển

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

### Chuyển thẻ sang "Lên lịch giao" khi xưởng chưa bàn giao (bị chặn)
- Ai làm: Đội lắp đặt · Địa chỉ thử: lapdat.localhost:5174
- Đường: Lắp đặt – Vận chuyển → Danh sách → bấm tên thẻ đang "Tiếp nhận" → thanh "Tiến trình" bấm vòng số 2 "Lên lịch giao"
- Điền gì: không
- Thấy gì khi xong: thẻ đứng yên ở "Tiếp nhận"; dải đỏ: "Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất [Sản xuất #45] [THỬ-V13-N1] Tủ bếp chữ L — anh Thử Mười Ba Một đang ở "Gia công"). Chờ xưởng tới cột "Bàn giao Lắp đặt" rồi mới chuyển cột"
- Chặn / lưu ý: đây là chặn đúng. Câu nêu cột "Bàn giao Lắp đặt" mà pipeline Sản xuất Phúc Đạt không có (lỗi đã báo, chờ 573). Khối "Lệnh lắp đặt" ghi sẵn "Lắp đặt tạm · chờ xưởng bàn giao" và cột hiện tại của thẻ Sản xuất.
- Đã thử: lượt 1 Đạt (chặn) · lượt 2 Đạt (chặn, câu y hệt lúc 10:27) · lượt 3 11:10 sau khi áp lại 565→574: vẫn câu cũ (#7, #8). Khi 573 có hiệu lực, câu phải đổi thành "…Chờ xưởng chuyển thẻ tới cột "<tên cột thật>" rồi mới chuyển cột" — chạy lại và sửa dòng "Thấy gì".

---

<a id="thu-mua-kho"></a>

## Đường thao tác — Thu mua và Kho

Vòng 15, 14/12/2026. Ai làm: **Thử Kế Toán** (chức danh "Nhân viên" + quyền riêng tạm Thu mua – Kho "Bật cả nhóm"), công ty Nhôm Kính Phúc Đạt. Địa chỉ thử: `ketoan.localhost:5174`.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Menu trái của phân hệ Thu mua – Kho: nhóm "THU MUA" → "Mua hàng"; nhóm "KHO" → "Kho".
Vai thường cần quyền nhóm "Thu mua – Kho" (vai Mua hàng / Thủ kho có sẵn; Nhân viên thì phải cấp riêng). Thiếu quyền thì Trang chủ không có ô "Thu mua – Kho" (ô "Kho & Chuỗi cung ứng" ghi "Sắp có" là ô khác, không bấm được).

### Lập đơn mua từ yêu cầu vật tư
- Ai làm: Mua hàng / Kế toán (có quyền Thu mua – Kho) · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → ô "Thu mua – Kho" (hoặc thanh trái "Thu mua – Kho") → "Mua hàng" → tab "Yêu cầu chờ mua" → tick ô đầu dòng (cùng nhà cung cấp) → nút "Lập đơn mua (n)" → hộp "Đơn mua mới" → nút "Lưu nháp"
- Điền gì: "Nhà cung cấp" (chọn trong danh sách NCC của công ty), "Kho nhận" (vd. `[THỬ-V9] Kho thử`), "Đơn giá" từng dòng (vd. 150000). Tên hàng, ĐVT, SL lấy sẵn từ yêu cầu (sửa được); dưới tên hàng có dòng "Cho #… <tên thẻ>". "Hẹn giao", "Ghi chú" không bắt buộc.
- Thấy gì khi xong: hộp đóng, dòng yêu cầu rời khỏi "Yêu cầu chờ mua". Tab "Đơn mua" có dòng mới "DM-000xx · <NCC> · Nháp · <ngày> · <tổng>".
- Chặn / lưu ý: Tổng = SL × Đơn giá, tự cộng ở cuối hộp. Không có thông báo nổi. Tick xong trang có thể tự cuộn xuống — nút "Lập đơn mua (n)" ở đầu bảng. Yêu cầu của Xưởng là hàng gõ tay → nhận về không vào kho. Xưởng thấy trên thẻ SX: "Đã đặt · DM-… · <trạng thái>".
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00009 từ `[THỬ-CA2]` #9; DM-00012 từ yêu cầu Xưởng `[THỬ-V15-X] Ván MDF chống ẩm 17 mm` #47; DM-00013, DM-00014)

### Lập đơn mua không có yêu cầu (đơn độc lập)
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Thu mua – Kho → "Mua hàng" → tab "Đơn mua" → nút "Đơn mua mới" (góc phải, chỉ hiện ở tab Đơn mua) → chọn NCC, Kho nhận → ô "+ Thêm hàng từ danh mục…" (hàng có mã) hoặc nút "Dòng ngoài danh mục" (gõ tay) → nút "Lưu nháp"
- Điền gì: mỗi dòng "Hàng", "ĐVT", "SL", "Đơn giá". Mẫu: `[THỬ-V15] Bản lề giảm chấn` · cái · 20 · 25000; `[THỬ-V15] Ray trượt giảm chấn 45cm` · bộ · 10 · 120000 → "Tổng: 1.700.000 đ".
- Thấy gì khi xong: tab "Đơn mua" có "DM-000xx … Nháp".
- Chặn / lưu ý: nút "Lưu nháp" mờ khi dòng chưa có tên hàng. Danh mục hàng hiện chỉ có 1 hàng thử (`ZZTEST-CT01`). **Dòng ngoài danh mục không vào kho** khi nhận (hộp nhận có chữ cam báo).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010 ngoài danh mục; DM-00011 hàng có mã; L2: DM-00015 `[THỬ-V15-L2] Tay nắm âm` 4 × 35.000 = 140.000 đ, rồi huỷ nháp)

### Gửi đơn cho NCC, đánh dấu NCC đã xác nhận
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: "Mua hàng" → tab "Đơn mua" → bấm số đơn (vd. "DM-00010") → hộp "Đơn mua DM-…" → nút "Gửi NCC" → mở lại đơn → nút "NCC đã xác nhận"
- Điền gì: không.
- Thấy gì khi xong: nhãn dưới tên đơn đổi "Nháp" → "Đã gửi NCC" → "NCC xác nhận". Hộp có thêm cột "Đã nhận", "Thiếu" và nút "Nhận hàng".
- Chặn / lưu ý: "Gửi NCC" không hỏi lại. Danh sách đơn có khi **không đổi nhãn ngay** — mở lại đơn hoặc tải lại trang. Không có bước "duyệt" riêng.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010; DM-00012, DM-00014)

### Nhận hàng (có thiếu, có hàng lỗi)
- Ai làm: Mua hàng / Thủ kho / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: "Mua hàng" → tab "Đơn mua" → bấm số đơn → nút "Nhận hàng" → điền → nút "Lưu phiếu nhận". (Hoặc: "Kho" → tab "Chờ nhận hàng" → bấm số đơn → "Nhận hàng".)
- Điền gì: "Ngày nhận" (sẵn hôm nay), "Số phiếu giao của NCC" (vd. `PG-THU-V15-01`), "Nhận vào kho", mỗi dòng "Số đạt" và "Số lỗi" (vd. bản lề 18 / 2, ray 6 / 0). Có số lỗi thì ô "Ghi chú *" bắt buộc (vd. "2 bản lề gãy chốt, NCC giao bù").
- Thấy gì khi xong: mở lại đơn: nhãn "Về một phần"; cột "Đã nhận" / "Thiếu" (18 / 2, 6 / 4); mục "LỊCH SỬ NHẬN HÀNG": "Nhận lần 1 · 14/12/2026 · Thử Kế Toán · [THỬ-V9] Kho thử · phiếu NCC PG-THU-V15-01 …". Nhận đủ thì đơn rời khỏi tab "Chờ nhận hàng".
- Chặn / lưu ý: dòng chữ trên bảng: "Số đạt vào kho (dòng có mã hàng). Số lỗi ghi riêng, không vào kho, không tính đã nhận — NCC giao bù sau." Lưu mất 5–10 giây khi máy chủ chậm.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010 thiếu, có lỗi; DM-00011 đủ; DM-00012 thiếu 4/6)

### Đóng đơn còn thiếu
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: mở đơn "Về một phần" → chữ "Đóng đơn còn thiếu…" (dưới lịch sử nhận) → ô lý do → nút "Đóng đơn"
- Điền gì: "Lý do (NCC hết hàng, giao thiếu...)", vd. `[THỬ-V15] NCC hết ray 45cm, phần thiếu đặt nơi khác`.
- Thấy gì khi xong: nhãn "Đã đóng (thiếu)"; dòng "· Đóng còn thiếu lúc 10:22 14/12/2026: <lý do>"; "Giá trị thực nhận: 1.170.000 đ (phần thiếu đã đóng)".
- Chặn / lưu ý: nút "Đóng đơn" mờ khi chưa có lý do. Dòng nhỏ: "Phần chưa về của từng vật tư trở lại Chờ mua; xưởng và người yêu cầu được báo." (chỉ dòng có yêu cầu / thẻ mới quay lại, ghi "Phần còn thiếu của đơn DM-…"; đơn độc lập thì không).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010; DM-00012 → "Phần còn thiếu của đơn DM-00012 · 2 tấm · #47")

### Huỷ đơn mua
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: mở đơn (Nháp / Đã gửi NCC) → chữ đỏ "Huỷ đơn mua…" → ô "Lý do huỷ" → nút "Huỷ đơn"
- Điền gì: lý do, vd. `[THỬ-V15] NCC báo hết nhôm hệ, đổi NCC khác`.
- Thấy gì khi xong: danh sách đơn ghi "Huỷ".
- Chặn / lưu ý: nút "Huỷ đơn" mờ khi ô lý do trống. Huỷ đơn **Nháp**: yêu cầu vật tư quay lại "Yêu cầu chờ mua". Huỷ đơn **đã "Gửi NCC"**: yêu cầu **không** quay lại danh sách của Thu mua mà chuyển "Tạm dừng" trên thẻ SX; xưởng nhận chuông "Đơn mua DM-… đã huỷ … chuyển "Tạm dừng". Vẫn cần thì bấm "Mua tiếp"…" — xưởng bấm "Mua tiếp" thì dòng về lại "Yêu cầu chờ mua". Hộp huỷ không báo trước điều này.
- Đã thử: lượt 1 Đạt (DM-00009 đã gửi) · lượt 2 Đạt (DM-00013 nháp → yêu cầu quay lại; DM-00014 đã gửi → "Tạm dừng" bên xưởng, X bấm "Mua tiếp" → về chờ mua)

### Xem tồn kho, sổ kho
- Ai làm: Thủ kho / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Thu mua – Kho → "Kho" → tab "Tồn kho" (Mã, Hàng, Kho, Tồn, Giá BQ, Giá trị) / tab "Sổ kho" (Thời điểm, Loại, Hàng, SL, Cho thẻ / đơn mua, Người ghi, Ghi chú; nút "In sổ")
- Điền gì: không.
- Thấy gì khi xong: sau khi nhận DM-00011: Tồn 12 m, Giá BQ 1.358.586 đ, Giá trị 16.303.030 đ; Sổ kho dòng "Nhập · 2 m · DM-00011 · Nhận hàng DM-00011 · PG-THU-V15-02".
- Chặn / lưu ý: chỉ hàng có mã mới có trong tồn kho. Dòng "Điều chỉnh" tăng ghi "+1 m", còn giảm ghi "1 m" **không có dấu trừ** (vd. "1 m" là giảm 1 m).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Kiểm kê (điều chỉnh tồn)
- Ai làm: Thủ kho / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: "Kho" → tab "Tồn kho" → chữ "Kiểm kê" cuối dòng hàng → hộp "Kiểm kê" → nút "Ghi điều chỉnh"
- Điền gì: "Số thực tế đếm được" (vd. 11), "Lý do (vd. hỏng, thất lạc, đếm nhầm)" (vd. `[THỬ-V15-K5] đếm thiếu 1 m, móp cạnh`).
- Thấy gì khi xong: sau vài giây Tồn đổi 12 → 11 m; Sổ kho dòng "Điều chỉnh · 1 m · Kiểm kê: <lý do>".
- Chặn / lưu ý: nút "Ghi điều chỉnh" mờ khi chưa có lý do. Dòng nhỏ: "Số kho không sửa được — chênh lệch ghi thành một dòng điều chỉnh." Bảng tồn đổi sau 5–10 giây.
- Đã thử: lượt 1 Đạt (12 → 11) · lượt 2 Đạt (11 → 12, sổ ghi "+1 m")

---

<a id="ke-toan"></a>

## Đường thao tác — Kế toán

Vòng 15, 14/12/2026. Ai làm: **Thử Kế Toán** (chức danh "Nhân viên" + quyền riêng tạm CRM "Xem" và "Xem giá trị tiền" = Toàn công ty), công ty Nhôm Kính Phúc Đạt. Địa chỉ thử: `ketoan.localhost:5174`.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Trang Kế toán **chỉ xem**, không ghi tiền ở đây. Ghi thu tiền làm trên thẻ deal (khối "Báo giá · Đơn · Hoá đơn").
Phạm vi: không có quyền "Xem giá trị tiền" toàn công ty thì trang Kế toán chỉ thấy deal **mình phụ trách** (vd. 3 deal, còn nợ 37 tr); có quyền thì thấy cả công ty (32 deal, còn nợ 1,1 tỷ). Vai mặc định chưa có vai "Kế toán" — phải cấp quyền riêng từng người.

### Xem đợt thanh toán quá hạn (việc cần làm)
- Ai làm: Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → ô "Kế toán" (hoặc thanh trái "Kế toán") → tab "Việc cần làm"
- Điền gì: không.
- Thấy gì khi xong: ba khối: "Đợt thanh toán quá hạn" (cột Deal, Khách, Phụ trách, Hạn cũ nhất, Quá hạn, Số quá hạn; vd. 9 đợt, cộng 196.300.000 đ), "Lắp xong chưa thu đủ", "Deal đã chốt chưa có hoá đơn (19)". Bấm tên deal mở thẻ.
- Chặn / lưu ý: trang tải 7–60 giây khi máy chủ chậm (lần đầu chỉ có tiêu đề). Tính quá hạn **theo từng đợt**: đợt không có hạn không bị đếm.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (sau 565→574, số không đổi)

### Xem phải thu, chia tuổi nợ
- Ai làm: Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Kế toán → tab "Phải thu" → (tuỳ chọn) ô "Tìm khách, deal…" gõ tên / mã → "Theo khách" / "Theo deal"
- Điền gì: vd. gõ `V13` để chỉ xem đơn thử vòng 13.
- Thấy gì khi xong: bốn ô "CÒN NỢ", "ĐÃ QUÁ HẠN", "QUÁ HẠN TRÊN 90 NGÀY", "DEAL CÒN NỢ"; bảng mỗi deal: Tổng hoá đơn, Đã thu, Còn nợ, Chưa tới hạn, 1–30 / 31–60 / 61–90 / Trên 90 ngày, Chưa có hạn; dòng "Tổng cộng". Không khớp: "Không còn khoản phải thu. Hoá đơn còn nợ sẽ hiện ở đây."
- Chặn / lưu ý: khách trả dư hiện "(trả dư)", có câu "1 deal khách trả dư, tổng 10.000.000 đ: đã trừ vào Còn nợ, không chia tuổi nợ…". Có nút "Bộ lọc", "Xuất CSV".
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (gõ `V15` ra #506 M1 và #508 M5)

### Xem công nợ theo hoá đơn (CRM)
- Ai làm: Kế toán / Sale · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → "CRM — Kinh doanh" → menu trái nhóm "BÁN HÀNG" → "Công nợ" (trang "Chứng từ bán hàng", tab "Công nợ")
- Điền gì: tuỳ chọn ô tìm (chữ mờ "Tìm theo số, tên thẻ, khách...").
- Thấy gì khi xong: bốn ô "TỔNG TIỀN HOÁ ĐƠN", "CÒN NỢ", "QUÁ HẠN", "HOÁ ĐƠN CÒN NỢ"; bảng mỗi deal (Deal / Khách, Phụ trách, Hạn TT sớm nhất, Tổng tiền, Còn phải thu), 20 dòng một trang; dưới cùng "Deal đã chốt chưa có hoá đơn (19)".
- Chặn / lưu ý: **số "QUÁ HẠN" ở đây khác trang Kế toán** (778.750.000 đ so với 196.300.000 đ ngày 14/12): Công nợ lấy hạn của cả hoá đơn, Kế toán lấy hạn từng đợt. Báo cáo nợ quá hạn thì dùng **Kế toán → Phải thu**. "CÒN NỢ" hai trang khớp nhau.
- Đã thử: lượt 1 Đạt (xem được; số quá hạn lệch — xem biên bản K2) · lượt 2 Đạt (sau 565→574 vẫn 778.750.000 đ so với 196.300.000 đ)

### Xem lãi gộp của từng dự án
- Ai làm: Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → ô "Kế toán" → tab "Lãi gộp dự án" → (tuỳ chọn) ô "Tìm dự án, khách, sale..."
- Điền gì: không.
- Thấy gì khi xong: mỗi deal một dòng: Doanh thu trước thuế, Đặt xưởng, Mua hàng, Phí vận chuyển – lắp đặt, Phát sinh có phí, Lãi gộp, Tỷ lệ, Trạng thái. Vd. "#506 [THỬ-V15-M1] … · 28.975.000 đ · — · 2.700.000 đ · — · — · 26.275.000 đ · — · Tạm tính · Thiếu 3 nguồn" (sau khi có đơn mua DM-00012).
- Chặn / lưu ý: nguồn chưa có dữ liệu ghi "—" (không phải 0); lãi gộp tạm tính in nghiêng (vd. #474: 22.010.000 − Mua hàng 7.536.000 = *14.474.000 đ*, "Thiếu 3 nguồn"). Cột Mua hàng lấy **giá trị đơn đặt**, kể cả đơn đã "Đã đóng (thiếu)" (xem "Giá trị thực nhận" trong đơn mua để biết số thật). Ô tìm có chữ mờ "Tìm dự án, khách, sale…". Có nút "Bộ lọc", "Xuất CSV".
- Đã thử: lượt 1 Đạt (#506) · lượt 2 Đạt một phần (#506 Mua hàng 2.700.000 = giá đặt DM-00012, trong khi đơn đã đóng thiếu, thực nhận 1.800.000)

### Xem hoá đơn và khoản đã thu của một deal
- Ai làm: Kế toán / Sale · Địa chỉ thử: ketoan.localhost:5174
- Đường: Kế toán → "Phải thu" → bấm tên deal (vd. "#506 …") → thẻ deal mở ra → cột trái kéo xuống khối "BÁO GIÁ · HOÁ ĐƠN" → "Mở" → hộp "Dòng hàng & báo giá" → mục "Báo giá · Đơn · Hoá đơn" bấm số hoá đơn (vd. "HD-00066"). Lối tắt: trong khối "BÁO GIÁ · HOÁ ĐƠN" ở cột trái cũng bấm thẳng được số hoá đơn.
- Điền gì: không.
- Thấy gì khi xong: trang "HOÁ ĐƠN BÁN HÀNG" (Số, Ngày, Hạn thanh toán, khách, các dòng hàng có CK, Cộng tiền hàng, Thuế, Tổng cộng, Đã thu, Còn phải thu, Bằng chữ); cuối trang mục "Khoản thu" (vd. "Chưa thu khoản nào."). Nút "← Thẻ #506", "In / Lưu PDF".
- Chặn / lưu ý: hộp "Dòng hàng & báo giá" ghi "Ghi khoản thu: mở hoá đơn." Tài khoản chỉ có CRM "Xem" thì **không có nút ghi thu** ở mục "Khoản thu". "Hạn thanh toán" của hoá đơn (mặc định +7 ngày) có thể khác hạn đợt (vd. HD-00066 21/12, đợt 16/12).
- Đã thử: lượt 1 Đạt (xem) · lượt 2 Đạt (xem; vẫn không có nút ghi thu) (#506, HD-00066)

---

<a id="du-an"></a>

## Đường thao tác · Dự án (tổng quan)

Phiên P vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị". Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Trang Dự án nặng: khi máy chủ chậm, từng khối có thể báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." — chờ 1 phút rồi bấm "Tải lại" của khối đó.

### Tìm một dự án (theo tên đơn / khách)
- Ai làm: quản trị (PM / Sale thấy dự án mình tham gia) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Dự án" → menu trái "Tổng quan dự án" → ô "Tìm deal, khách, #số, xưởng, thẻ…" (trên bảng, cạnh nút "Bộ lọc", "Của tôi") gõ tên → xem ở chế độ "Kanban" (hoặc "Danh sách", "Hạn")
- Điền gì: vd. "V15-M1"
- Thấy gì khi xong: "1 dự án"; dải chặng trên cùng (CRM · SẢN XUẤT · LẮP ĐẶT · KẾ TOÁN · XONG) đếm lại theo kết quả; Kanban cột "ĐANG SẢN XUẤT 1" có thẻ "#506 [THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một · Sản xuất · Gia công · Đúng tiến độ · Hạn SX 21/12/2026 · 8/14 việc · 15%"
- Chặn / lưu ý: trên cùng trang có khối "Cần xử lý hôm nay" (45 việc trễ / phát sinh quá hạn, nút "Nhắc", "Mở thẻ"). Khối này và khối "Số liệu các phần" tải riêng, có thể báo bận trong khi danh sách vẫn ra.
- Đã thử: lượt 1 Không thử được (10:25–11:10, CSDL dev quá giờ) · lượt 2 Đạt (11:18 và 11:20, #506)

### Đọc hành trình một dự án
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: như "Tìm một dự án" → bấm thẻ dự án → trang "#506 …" → tab "Tổng quan" → khung "Hành trình theo giai đoạn" → bấm "Chi tiết" dưới một giai đoạn để xem cột thật
- Điền gì: không
- Thấy gì khi xong: 4 ô đầu trang "ĐANG Ở ĐÂU", "VIỆC TIẾP THEO", "AI ĐANG GIỮ", "CÓ TRỄ KHÔNG"; dải thẻ liên thông CRM → SẢN XUẤT → LẮP ĐẶT → SỰ KIỆN – LỊCH LẮP ĐẶT; hành trình mỗi phần 5 ô, ô xong có dấu tích xanh, ô đang chạy viền xanh (vd. Sản xuất "3. Gia công"); "Chi tiết" của "4. Chốt – cọc" hiện "Đã ký hợp đồng" và "Mở thẻ trong CRM". Dưới là "Lịch lắp và quy định 7 ngày" (ngày lắp, ngày hoàn thiện SX, số ngày còn lại, kế hoạch từng chặng) và "Hồ sơ liên thông"
- Chặn / lưu ý: chưa bàn giao Lắp đặt thì hành trình chỉ có CRM và Sản xuất, dải trên ghi "Chưa bàn giao". Ô "VIỆC TIẾP THEO" có thể chỉ việc CRM cũ chưa đóng (vd. "Thông tin khách hàng") dù deal đã sang sản xuất. Nút "Đề nghị đổi hạn", "Nhắc" cạnh dòng Sản xuất — không bấm khi chỉ xem.
- Đã thử: lượt 1 Không thử được (máy chủ quá giờ) · lượt 2 Đạt (11:19, #506)

---

<a id="chung"></a>

## Đường thao tác · Không gian chung, Kế hoạch phòng ban, Sự kiện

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

---

<a id="he-thong"></a>

## Đường thao tác · Hệ thống (Phân quyền, Nhật ký, Thùng rác, Quy trình) và Marketing

Phiên P vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị". Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Cách đổi phân hệ: bấm ô "PHÂN HỆ" trên cùng menu trái → chọn tên phân hệ trong danh sách.

### Xem quyền của một vai trò
- Ai làm: quản trị (vai thường cần quyền sửa cơ cấu / quản trị) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Phân quyền & Vai trò" → cột trái bấm thẻ vai (vd. "Kinh doanh") → khung "MA TRẬN PHÂN QUYỀN CHI TIẾT" → bấm chip nhóm (vd. "CRM 9")
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Thiết lập quyền: Kinh doanh"; dòng "Phân hệ: CRM — Kinh doanh · 8 / 9 kích hoạt"; mỗi quyền có công tắc hoặc ô "Phạm vi" (Không cấp · Mình phụ trách · Mình tham gia + nhóm mình quản lý · Khu vực mình · Cả phòng ban · Toàn công ty)
- Chặn / lưu ý: 14 nhóm vai (Chung 5, Nhân sự 1, CRM 2, Sản xuất 2, Lắp đặt – VC 2, Thu mua – Kho 2). **Không có vai Kế toán.** Vai mặc định không xoá được.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (vai Kinh doanh)

### Cấp thêm một quyền cho cả vai trò
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: như "Xem quyền của một vai trò" → bật công tắc quyền (vd. "Quản lý hàng hoá") hoặc đổi ô "Phạm vi" → thanh dưới màn hình hiện → nút "Lưu thiết lập quyền hạn"
- Điền gì: chọn quyền / phạm vi
- Thấy gì khi xong: thanh dưới "Đã phát hiện 1 thay đổi chưa lưu đối với nhóm "Kinh doanh"." với hai nút "Huỷ thay đổi" và "Lưu thiết lập quyền hạn"
- Chặn / lưu ý: vòng thử **chỉ đi tới thanh này rồi bấm "Huỷ thay đổi"** (không lưu); công tắc trở về như cũ. Đổi vai áp cho mọi người mang vai đó (vd. Kinh doanh 14 người).
- Đã thử: lượt 1 Đạt (tới bước Huỷ) · lượt 2 Đạt (tới bước Huỷ, 11:12)

### Cấp quyền riêng cho một người (thêm / bớt so với vai)
- Ai làm: quản trị (vai thường cần quyền sửa hồ sơ) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Nhân sự" → menu trái "Danh sách nhân viên" → ô tìm gõ tên → bấm dòng người đó → tab "Quyền truy cập" → khung "Quyền riêng của người này" → nút "Thêm / bớt quyền" → hộp "Quyền riêng — <tên>" → bấm nhóm (vd. "Thu mua – Kho") → "Bật cả nhóm" hoặc bật từng công tắc / đổi "Phạm vi" → nút "Lưu quyền riêng"
- Điền gì: vd. Thử Kế Toán: Thu mua – Kho "Bật cả nhóm"; CRM "Xem" và "Xem giá trị tiền" phạm vi "Toàn công ty"
- Thấy gì khi xong: nhóm có nhãn "6 riêng" / "2 riêng"; sau khi lưu, khung "Quyền riêng của người này" hiện chip xanh "+ Xem", "+ Xem kho", "+ Lập đơn mua"…; nhật ký bên phải hồ sơ thêm dòng "Thêm quyen_rieng" giờ lưu
- Chặn / lưu ý: ô tìm danh sách **không tìm theo mã NV** (gõ "NV08293" không lọc), phải gõ tên. Bỏ hết quyền riêng: mở lại hộp, tắt / trả phạm vi về như vai → còn "Không có — đúng theo vai trò".
- Đã thử: lượt 1 Đạt (Thử Kế Toán, 10:06) · lượt 2: chạy lại khi trả quyền cuối vòng (xem ghi-chu-pm.md)

### Xem nhật ký: ai làm gì, lúc nào
- Ai làm: quản trị (vai thường cần quyền "Xem nhật ký kiểm toán") · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Nhật ký truy cập" → trang "Nhật ký kiểm toán & truy cập" → chọn tab "Thay đổi dữ liệu" (hoặc "Tất cả", "Đăng nhập", "Đăng nhập sai", "Xem thông tin riêng") → lướt cột "NGƯỜI THỰC HIỆN" → số trang dưới cùng để xem trang sau
- Điền gì: không
- Thấy gì khi xong: bảng 5 cột "THỜI ĐIỂM · HÀNH ĐỘNG · NGƯỜI THỰC HIỆN · ĐỐI TƯỢNG · LÝ DO / CHI TIẾT", 30 dòng mỗi trang; vd. "10:08 14/12/2026 · Đổi tiêu đề: [THỬ-V15-M3] Vách kính văn phòng… · Thử Sale"
- Chặn / lưu ý: **không có ô tìm, không lọc theo người hay ngày** — phải đọc lướt. Tab "Tất cả" đầy dòng "Xem thông tin riêng" (mỗi lần mở thẻ có tiền); dùng tab "Thay đổi dữ liệu" để thấy thay đổi thật. Cột "ĐỐI TƯỢNG" thường để "—" với thẻ CRM.
- Đã thử: lượt 1 Đạt một phần (tìm thấy Thử Sale bằng mắt) · lượt 2 Đạt một phần (11:12, thấy Thử Sale 11:11 "Tự chuyển sang Khách hàng…"; nhiều dòng "Hệ thống · Cập nhật" không chi tiết)

### Xoá một thẻ CRM (vào Thùng rác)
- Ai làm: quản trị (Sale xoá được thẻ của mình) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "CRM — Kinh doanh" → mở thẻ → nút "Thao tác" (góc trên phải) → vòng tròn mở ra → "Xoá thẻ" → hộp "Xoá thẻ" → ô "Lý do xoá *" → nút "Xoá thẻ"
- Điền gì: Lý do xoá: "[THỬ-V15-P] P3 thử xoá rồi khôi phục từ Thùng rác"
- Thấy gì khi xong: khung thẻ đóng; thẻ biến khỏi danh sách CRM; ở Thùng rác hiện dòng "#507 [THỬ-V15-P] P3 thử thùng rác — anh Thử Mười Lăm Chín — 0900000159 · Mới · Nguyễn Quản Trị · CRM — Kinh doanh · 10:22 14/12/2026 · Nguyễn Quản Trị · <lý do>"
- Chặn / lưu ý: hộp ghi rõ "Thẻ bị ẩn khỏi Kanban, danh sách, tìm kiếm và báo cáo; dữ liệu vẫn giữ. Quản trị hệ sinh thái mở lại bằng link và khôi phục được." Có ô "Chặn SĐT" — **để trống** khi thử. Không có thông báo "Đã xoá".
- Đã thử: lượt 1 Đạt (#507) · lượt 2 Đạt (#507, 11:13; số "Thẻ đang mở" 456 → 455)

### Khôi phục thẻ từ Thùng rác
- Ai làm: quản trị HST · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Thùng rác" → (lọc tab "Tất cả" / "CRM" / "Sản xuất" / "Lắp đặt – VC", hoặc ô "Tên, số thẻ, lý do xoá") → dòng thẻ → nút "Khôi phục"
- Điền gì: không
- Thấy gì khi xong: dòng chữ xanh "Đã khôi phục #507 [THỬ-V15-P] P3 thử thùng rác — anh Thử Mười Lăm Chín — 0900000159", dòng biến khỏi bảng; thẻ về đúng giai đoạn cũ
- Chặn / lưu ý: không hỏi lại trước khi khôi phục. Khi máy chủ chậm, lần bấm đầu báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." — bấm lại. Dòng báo lỗi đẩy bảng xuống, nhìn kỹ hàng trước khi bấm.
- Đã thử: lượt 1 Đạt (#507, lần 2 mới được do máy chủ bận) · lượt 2 Đạt (#507, lần đầu được)

### Vào trang Mạng xã hội (chỉ xem)
- Ai làm: quản trị (vai Marketing) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Marketing" → menu trái "Mạng xã hội" (dưới "KÊNH"), hoặc nút "Mạng xã hội" góc trên trang Marketing
- Điền gì: không
- Thấy gì khi xong: trang "Mạng xã hội" với nút "Facebook", "Zalo" và các tab "Nhắn tin", "Danh bạ", "Tự động", "Cài đặt"; ô "Tìm tên, số điện thoại", nút "Lọc hội thoại"; khung phải "Chọn một hội thoại để đọc và trả lời khách."
- Chặn / lưu ý: **chỉ xem đường vào.** Trang chứa hội thoại khách thật — vòng thử không mở hội thoại, không kết nối, không gửi.
- Đã thử: lượt 1 Đạt (đường vào) · lượt 2 Đạt

### Xem một quy trình liên phân hệ (không phát hành)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Hệ thống" → menu trái "Quy trình liên module" → trang "Quy trình liên mục" → bấm thẻ quy trình (vd. thẻ "1 · Nháp · CRM — Kinh doanh → Marketing") → canvas mở ra → xem xong bấm mũi tên trái cạnh tên quy trình
- Điền gì: không
- Thấy gì khi xong: dòng "Bản nháp · Đã lưu nháp 14:20"; các nút trên canvas ("Marketing", "CRM — Kinh doanh" kèm danh sách cột, "Điều kiện"); bảng trái "MODULE" (7 phân hệ) và "LOGIC & GHI CHÚ" (Điều kiện, Duyệt, Thông báo, Chờ / hẹn giờ); góc phải "Kiểm tra", "Phát hành"
- Chặn / lưu ý: **không bấm "Phát hành"**, không kéo nút (canvas tự lưu nháp). Trang danh sách còn khu "Khối" và "Danh mục mục" (cột có sẵn của từng phân hệ). Máy chủ chậm thì canvas để xám, chờ hoặc mở lại.
- Đã thử: lượt 1 Đạt (lần 2 mới tải) · lượt 2 Đạt (11:14, tải ngay)

---

<a id="cai-dat"></a>

## Đường thao tác · Cài đặt CRM / Sản xuất / Lắp đặt

Phiên P vòng 15, tài khoản quản trị HST "Nguyễn Quản Trị". Chỉ ghi đường đã bấm thật và ra đúng kết quả.
Ba trang cài đặt cùng một khuôn: hàng tab trên cùng ("Pipeline & nhiệm vụ", "5 giai đoạn", "Hạn xử lý", "Người mặc định", "Trường", "Nhãn", "KPI", "Phát sinh"…), nhãn "Toàn hệ sinh thái" cạnh tiêu đề (đổi ở đây áp cho cả HST).

### Mở trang Cài đặt CRM
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "CRM — Kinh doanh" → menu trái, cuộn xuống mục "CÀI ĐẶT" → "Cài đặt CRM" (từ phân hệ "Dự án" cũng có "Cài đặt CRM" ở menu trái)
- Điền gì: không
- Thấy gì khi xong: tiêu đề "Cài đặt CRM — Kinh doanh", tab "Pipeline & nhiệm vụ · 5 giai đoạn · Nguồn lead · Hạn xử lý · Người mặc định · Lý do thua · Trường · Nhãn · KPI · Số chặn · Phát sinh"
- Chặn / lưu ý: —
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem pipeline (các cột Kanban) của một công ty
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Cài đặt CRM → tab "Pipeline & nhiệm vụ" → nút con "Pipeline & giai đoạn" → ô "Công ty" chọn "Công ty Nhôm Kính Phúc Đạt · riêng"
- Điền gì: không
- Thấy gì khi xong: dòng "Pipeline riêng: Phúc Đạt"; hiện thêm nút "Sao chép pipeline", "Chọn pipeline cho công ty", "Xoá pipeline này" (đỏ); khung "Điều kiện trước khi thành Deal" (đang tick "Khách có SĐT", "Có khu vực")
- Chặn / lưu ý: **không bấm "Xoá pipeline này"**. Ô "Công ty" để "Mặc định" là pipeline dùng chung. Sửa cột: nút "Sửa giai đoạn" (chỉ xem, không thử).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem / sửa bộ nhiệm vụ của deal (mẫu việc tự sinh theo giai đoạn)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Cài đặt CRM → tab "Pipeline & nhiệm vụ" → nút con "Bộ nhiệm vụ" → ô "Công ty" chọn "Công ty Nhôm Kính Phúc Đạt" → (ô "Khu vực" để "Cả công ty") → tab "Bộ Deal & Khách hàng (1 bộ)" → bộ "Phúc Đạt — Deal" → cuộn tới giai đoạn (vd. "Báo giá") → dòng việc (vd. "Báo giá") → bút chì "Sửa mẫu việc"
- Điền gì: (P0b) "Loại tệp minh chứng bắt buộc": bỏ chọn "Excel" → "Lưu mẫu"
- Thấy gì khi xong: dòng việc mất chip "Cần tệp: Excel", còn "Ưu tiên cao · Chặn chuyển · Cần minh chứng · Úp báo giá · Không hạn · Người phụ trách"
- Chặn / lưu ý: ô "Công ty" mặc định "Dùng chung" → "Chưa có bộ."; phải chọn công ty mới thấy bộ của Phúc Đạt (dòng "Pipeline: Phúc Đạt · ưu tiên: công ty → khu vực → loại → dùng chung"). "Lưu mẫu" không báo "Đã lưu"; hộp đóng là xong. Thay đổi là cấu hình thật — vòng thử ghi vào bảng trả lại.
- Đã thử: lượt 1 Đạt (P0b, 10:09) · lượt 2 Đạt phần đi tới dòng việc (11:15, chip "Cần tệp" vẫn mất); bước sửa chạy lại khi trả cuối vòng

### Bỏ "Bắt buộc" một ô trong phiếu của việc (vd. ô ảnh)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: như trên → giai đoạn "Đã Khảo sát" → việc "Hình ảnh thực tế" (chip "Phiếu khảo sát · 24 trường") → bút chì → cuộn tới "Form điền khi làm việc" → trường 6 "Ảnh hiện trạng" (kiểu "Tệp / ảnh") → bỏ tick "Bắt buộc" → "Lưu mẫu"
- Điền gì: không
- Thấy gì khi xong: mở lại hộp, ô "Bắt buộc" của trường 6 trống
- Chặn / lưu ý: muốn tìm nhanh trường ảnh: nhìn cột kiểu "Tệp / ảnh". Vòng thử ghi vào bảng trả lại.
- Đã thử: lượt 1 Đạt (P0b, 10:10) · lượt 2: chạy lại khi trả cuối vòng

### Xem người mặc định theo giai đoạn (CRM)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Cài đặt CRM → tab "Người mặc định"
- Điền gì: không (chỉ xem)
- Thấy gì khi xong: khung "Người mặc định theo giai đoạn", chữ "Áp dụng cho Công ty Nhôm Kính Phúc Đạt. Thẻ chuyển vào giai đoạn mà chưa có người phụ trách sẽ giao cho người đầu tiên…"; mỗi giai đoạn một ô "Chọn người phụ trách…"; nút "Lưu người mặc định"
- Chặn / lưu ý: **danh sách giai đoạn là của pipeline Mặc định** (Tiếp nhận, Tư vấn – khảo sát, Chuyển Deal, Lead không phù hợp, Thiết kế – báo giá, Chốt hợp đồng, Thua / huỷ, Khách mới, Chăm sóc sau bán), **không phải cột thật của Phúc Đạt** (Mới, Liên hệ không trả lời, Cold, Warm, Hot, Chuyển Deal, Deal mới, Đã Khảo sát, Báo giá…). Ghi Lỗi ở biên bản P4. Công ty theo ô công ty trên đầu trang.
- Đã thử: lượt 1 Đạt một phần (xem được, không khớp cột) · lượt 2 Đạt một phần (11:16, vẫn cột pipeline Mặc định)

### Mở trang Cài đặt Sản xuất, xem bộ nhiệm vụ và người mặc định
- Ai làm: quản trị (Quản đốc xưởng nếu có quyền cấu hình) · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Sản xuất" → menu trái "Cài đặt Sản xuất" → tab "Pipeline & nhiệm vụ" → "Bộ nhiệm vụ" → ô "Công ty" chọn "Công ty Nhôm Kính Phúc Đạt"; tab "Người mặc định" để xem người theo cột
- Điền gì: không
- Thấy gì khi xong: tab "Pipeline & nhiệm vụ · 5 giai đoạn · Hạn xử lý · Người mặc định · Trường · Nhãn · KPI · Phát sinh · Bàn giao & đồng bộ · Thành viên dự án". Bộ nhiệm vụ Phúc Đạt: "Pipeline: Mặc định…", "Chưa có bộ." Người mặc định: 6 cột (Tiếp nhận lệnh, Bóc tách kỹ thuật, Gia công, Kiểm tra chất lượng, Hoàn thành – đóng gói, Huỷ lệnh), tất cả "Chọn người phụ trách…" (trống)
- Chặn / lưu ý: ô "Phân loại" (Tủ bếp, Cửa, Cánh kính, Khác) chọn bộ theo loại hàng.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Xem cổng giao hàng và "Deal sang" (Lắp đặt)
- Ai làm: quản trị · Địa chỉ thử: pm.localhost:5174
- Đường: Trang chủ → ô phân hệ "Lắp đặt – Vận chuyển" → menu trái "Cài đặt Lắp đặt – Vận chuyển" → tab "Bàn giao & đồng bộ"
- Điền gì: không (chỉ xem)
- Thấy gì khi xong: 5 dòng cột (Tiếp nhận "Bắt đầu", Lên lịch giao, Vận chuyển, Lắp đặt, Nghiệm thu – bàn giao "Hoàn thành"), mỗi dòng nút "Cổng giao hàng", "Đóng hết việc", ô "Deal sang"; nút "Lưu"
- Chặn / lưu ý: ngày 14/12 **không cột nào bật "Cổng giao hàng"**, mọi "Deal sang" là "— không —" → thẻ Lắp đặt không bị chặn vì chưa thu tiền. Ô "Deal sang" trộn giai đoạn của nhiều pipeline (vd. "Deal: Chốt hợp đồng" và "Deal: ĐÃ KÝ HỢP ĐỒNG").
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

---

