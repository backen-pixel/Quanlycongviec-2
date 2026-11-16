# Brief Stitch — module Nhân viên

Dùng khi Stitch MCP đã cắm vào. Bám đúng dữ liệu của `database/001_nhan_vien.sql` —
không vẽ trường nào DB không có.

## Bộ nhận diện chung (gửi trước mọi màn hình)

```
Web app quản trị nội bộ cho công ty nội thất Việt Nam. Toàn bộ chữ tiếng Việt có dấu.
Desktop 1440px, phải dùng được ở 375px (điện thoại).
Phong cách: gọn, nhiều dữ liệu, giống bảng điều khiển SaaS (Linear, Notion). Không minh hoạ, không gradient.
Màu: nền trắng / xám rất nhạt; 1 màu chính xanh dương đậm; đỏ chỉ cho cảnh báo / nghỉ việc; xanh lá cho "chính thức"; vàng hổ phách cho "thử việc".
Chữ: Be Vietnam Pro (thiết kế cho dấu tiếng Việt). Cỡ chữ cơ bản 14px. Bo góc 8px. Khoảng cách theo bội số 4px.
Thanh bên trái GIỐNG HỆT nhau ở mọi màn và CHỈ có: ô chọn công ty (dropdown) ở trên; các mục Nhân viên, Phòng ban, Chức danh, Nhật ký; dưới cùng là tài khoản đang đăng nhập và Đăng xuất. Không có Tổng quan, Dự án, Công việc, Khách hàng, Cài đặt, Hỗ trợ.
Trạng thái nhân viên chỉ có đúng 3 giá trị: Thử việc (hổ phách), Chính thức (xanh lá), Nghỉ việc (đỏ).
Vai trò chỉ có đúng 3 giá trị: Quản trị, Nhân sự, Nhân viên.
CHỈ vẽ các trường được liệt kê trong mô tả màn hình. Không tự thêm trường, nút, khu demo hay thanh "mô phỏng trạng thái".
Nút chỉ có biểu tượng phải có nhãn chữ khi rê chuột.
```

## Màn 1 — Danh sách nhân viên

```
Màn hình "Nhân viên" trong app trên.
Đầu trang: tiêu đề "Nhân viên", số lượng, nút chính "+ Thêm nhân viên" (chỉ hiện với người có quyền).
Thanh lọc: ô tìm (tên, mã NV, email, SĐT); lọc Phòng ban; lọc Chức danh; lọc Trạng thái (Thử việc / Chính thức / Nghỉ việc), mặc định ẩn người nghỉ việc.
Bảng cột: Mã NV (NV00012) | Họ tên + email nhỏ bên dưới | SĐT | Phòng ban | Chức danh | Vai trò (Quản trị / Nhân sự / Nhân viên) | Trạng thái (huy hiệu màu) | Ngày vào.
Dòng nghỉ việc: chữ xám, huy hiệu đỏ "Nghỉ việc 12/10/2026".
Bấm dòng mở hồ sơ. Phân trang 50 dòng.
Có trạng thái rỗng ("Chưa có nhân viên — Thêm người đầu tiên") và trạng thái đang tải (skeleton).
Trên điện thoại: bảng thành danh sách thẻ.
```

## Màn 2 — Hồ sơ nhân viên

```
Trang hồ sơ một nhân viên.
Đầu trang: ảnh đại diện chữ cái đầu, họ tên, mã NV, huy hiệu trạng thái, nút "Sửa", nút phụ "Cho nghỉ việc" (màu đỏ viền, có hộp xác nhận chọn ngày nghỉ).
Thẻ "Thông tin": Họ tên, Email, SĐT, Ngày sinh, Ngày vào, Ngày nghỉ (nếu có).
Thẻ "Thuộc về": bảng lịch sử theo thời gian — Công ty | Phòng ban | Chức danh | Vai trò | Từ ngày | Đến ngày (trống = hiện tại).
Thẻ "Thông tin riêng" (Lương, Địa chỉ, Liên hệ khẩn cấp): mặc định bị che "••••••", nút "Xem" có ghi chú nhỏ "Lần xem này được ghi nhật ký". Người không có quyền: thẻ này không hiện.
Thẻ "Nhật ký": danh sách thay đổi gần nhất — ai, lúc nào, đổi gì. Ví dụ: "Đổi trạng thái Thử việc → Chính thức", "Xem thông tin riêng", "Đổi phòng ban Kinh doanh → Thiết kế 3D", "Tạo hồ sơ".
KHÔNG có: giới tính, CMND/CCCD, nơi công tác, phụ cấp, số tài khoản ngân hàng, hợp đồng, dự án phụ trách, đánh giá.
```

## Màn 3 — Thêm / sửa nhân viên (hộp thoại bên phải)

```
Ngăn kéo trượt từ phải, rộng 480px.
Trường: Họ tên* | Email | SĐT | Ngày vào* (mặc định hôm nay) | Phòng ban (dropdown) | Chức danh (dropdown).
Vai trò: 3 lựa chọn dạng thẻ radio — Nhân viên (mặc định; xem hồ sơ đồng nghiệp cùng công ty), Nhân sự (thêm, sửa nhân viên, xem thông tin riêng), Quản trị (toàn quyền công ty; nhãn "Chỉ hiện với quản trị").
Mã NV không nhập — ghi chú "Tự sinh khi lưu".
Lỗi hiện ngay dưới trường. Nút "Lưu" khoá trong lúc gửi, nút "Huỷ".
```

## Màn 4 — Đăng nhập

```
Trang đăng nhập: logo, "Đăng nhập", Email, Mật khẩu (nút hiện/ẩn), "Quên mật khẩu?", nút "Đăng nhập" rộng hết.
Báo lỗi chung "Email hoặc mật khẩu không đúng" — không nói rõ sai cái nào.
Trạng thái: tài khoản chưa được gắn hồ sơ nhân viên → "Tài khoản chưa được cấp quyền, liên hệ quản trị".
Màn này đứng riêng, KHÔNG có thanh bên. KHÔNG có: SSO, số phiên bản, trạng thái máy chủ, hotline, email hỗ trợ, thanh "mô phỏng".
```

## Đã dựng trên Stitch

- Project: `15706625126590666371` ("Quanlycongviec-2 — Nhân viên")
- Design system: `assets/11421716698886010234` — màu chính `#1E40AF`, biến thể NEUTRAL,
  Be Vietnam Pro, bo góc 8px. Mọi màn hình sinh với design system này.
- Gọi lại: `python -I scripts/stitch.py list` / `call <tool> '<json>'` (đọc key từ cấu hình Claude Code, không in ra).
- Sinh lại một màn: `python -I scripts/stitch_gen.py 2-ho-so` → tải về: `python -I scripts/stitch_tai.py`.
  Id màn hiện hành nằm trong `design/stitch/ids.json`.

### Bài học khi dùng Stitch (14/11/2026)

- **Stitch tự viết lại prompt và bịa thêm trường.** Lần đầu nó thêm CCCD, số tài khoản, phụ cấp, dự án phụ
  trách, trạng thái "Đang làm việc", menu Dự án/Khách hàng… Phải ghi rõ "CHỈ các trường này, KHÔNG có X, Y".
- **`edit_screens` không đáng tin qua MCP:** có lúc nó chỉ trả lệnh sửa DOM để giao diện web Stitch tự áp,
  không lưu thành màn → không có gì đổi. Sửa brief rồi sinh lại bằng `generate_screen_from_text`.
- **Kết nối hay bị ngắt** giữa lúc sinh, nhưng phía server vẫn làm xong → đừng gọi lại ngay, xem canvas.
- **Ảnh chụp của Stitch có thể vẽ sai** (màn 2: thanh bên đè nội dung) trong khi HTML đúng — kiểm bằng
  trình duyệt, không tin ảnh.

### Kết quả soát 4 màn

| Màn | Khớp DB 001 | Còn phải xử lý khi chuyển sang React |
|---|---|---|
| 1 Danh sách | Đúng: 4 mục menu, 8 cột, 3 trạng thái, 3 vai trò, ô "hiện người nghỉ việc" mặc định tắt | Hai nút "Thêm nhân viên" (thanh trên + đầu trang) — giữ một. Cột "Thao tác" sát mép phải. Ở 375px vài nút thanh trên tràn ra ngoài |
| 2 Hồ sơ | Đúng: chỉ Lương / Địa chỉ / Liên hệ khẩn cấp (che), vai trò & trạng thái đúng, nhật ký đúng hành động | Ảnh Stitch vẽ đè — HTML ở 1440px đúng |
| 3 Thêm / sửa | Đúng: mã NV tự sinh, 3 vai trò có mô tả | Hộp "Bạn đang đăng nhập với tư cách Quản trị…" chỉ hiện khi đúng là quản trị |
| 4 Đăng nhập | Đúng: không SSO, không phiên bản | Hai hộp lỗi đang hiện cùng lúc để minh hoạ — thật chỉ hiện một |

## Sau khi Stitch sinh xong

1. Lưu HTML từng màn vào `design/stitch/<so>-<ten>.html`.
2. Rút token màu / chữ / khoảng cách chung ra một chỗ trước khi chuyển sang React.
3. Phần Stitch không làm (quyền ẩn nút, lỗi mạng, phân trang thật) làm tay khi nối RPC.
