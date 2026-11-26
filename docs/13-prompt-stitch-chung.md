# Prompt Stitch dùng chung — phong cách QLCV2

Để thành viên tự sinh màn hình trên Stitch mà ra đúng phong cách đang chạy.
Nguồn sự thật vẫn là [`docs/05-quy-tac-giao-dien.md`](05-quy-tac-giao-dien.md); file này chỉ dịch nó thành prompt.

Cách dùng: **A dán một lần** (tạo design system / màn đầu), rồi mỗi màn dán **A + B**.
Stitch hay quên nền ở lượt sau, nên cứ dán lại A cho chắc.

---

## A. Prompt nền — dán trước mọi màn hình

```
Web app quản trị nội bộ (ERP) cho công ty nội thất Việt Nam. Toàn bộ chữ tiếng Việt có dấu, không chen tiếng Anh.
Thiết kế cho desktop 1440px, phải dùng được ở 375px.

PHONG CÁCH: bảng điều khiển SaaS gọn gàng, nhiều dữ liệu, sạch sẽ, hiện đại nhưng điềm đạm (Linear, Notion, Vercel).
Không ảnh minh hoạ, không icon 3D, không hình nền trang trí, không emoji.

MÀU (dùng đúng các mã này, không tự thêm màu):
- Nền trang #f5f7fb, có quầng sáng rất nhẹ xanh/chàm ở góc trên. Thẻ nền trắng #ffffff.
- Chữ chính và nút chính: navy #0f172a (hover #1e293b). Chữ phụ #64748b. Viền #e2e8f0, vạch chia #f1f5f9.
- Màu nhấn: xanh dương #2563eb (liên kết, mục đang chọn, số nổi bật, cột biểu đồ, viền focus).
- Màu nhấn phụ: chàm #6366f1 — CHỈ xuất hiện trong gradient đi cặp với #2563eb.
- Gradient xanh→chàm chỉ dùng ở 3 chỗ: dải đầu trang hồ sơ, nút nổi bật, nút tròn nổi. Không dùng gradient làm nền thẻ.
- Màu trạng thái chỉ cho trạng thái, luôn kèm chữ: xanh lá #10b981 (xong/chính thức), hổ phách #f59e0b (chờ/thử việc), đỏ #ef4444 (lỗi/nghỉ việc), xám #64748b (ngừng dùng).

CHỮ: font Inter. Thân 14px/20px. Tiêu đề trang 30px semibold, tiêu đề thẻ 18px semibold, tiêu đề nhỏ 14px semibold,
chữ phụ 13px, ghi chú 12px, nhãn trường 11px IN HOA giãn chữ. Không dùng cỡ nào khác.
Mọi con số, tiền, ngày giờ dùng chữ số đều cột (tabular-nums) và căn phải trong bảng.

HÌNH KHỐI: thẻ lớn bo 16px, hộp thoại bo 20px, khối nhỏ trong thẻ bo 12px, nút và ô nhập bo 10px, huy hiệu/avatar tròn.
Bóng rất nhẹ ngả xanh navy, không bóng đen đậm. Nút và ô nhập cao 40px.
Lề trang 32px (điện thoại 16px), khoảng cách giữa các khối 24px, trong thẻ 20–24px.

THANH BÊN: cột trái 260px nền navy đậm #0f172a, chữ trắng/xám nhạt, mục đang chọn nền xanh #2563eb bo 10px.
Trên cùng là ô chọn công ty, dưới cùng là người đang đăng nhập + Đăng xuất.

NÚT: tối đa 1 nút chính (navy đặc) mỗi vùng; tối đa 1 nút gradient mỗi màn; còn lại là nút viền trắng.
Nút nguy hiểm (Xoá, Khoá, Cho nghỉ việc) nền đỏ nhạt, chữ đỏ, viền đỏ nhạt.
Chữ nút là động từ + đối tượng ("Lưu hồ sơ", "Gửi đơn"), không "OK", không "Submit".

BỘ LỌC: trên trang chỉ có MỘT nút "Bộ lọc" kèm số bộ lọc đang áp dụng, mở ra là hộp thoại nổi nhỏ (kéo được),
không che kín trang; bộ lọc đang áp dụng hiện thành chip bấm-để-bỏ cạnh nút. KHÔNG trải hàng dropdown lọc trên trang.
Ô tìm kiếm không phải bộ lọc, để riêng bên ngoài và luôn hiện.

BẮT BUỘC CÓ ĐỦ 4 TRẠNG THÁI cho mỗi vùng dữ liệu: đang tải (khung xám bo góc nhấp nháy, không phải chữ "Đang tải"),
trống (một câu nói vì sao trống + việc nên làm tiếp, kèm nút), lỗi (hộp đỏ nhạt có lời giải thích), thành công (dải xanh nhạt ở đầu vùng).

NGÀY GIỜ: luôn dd/mm/yyyy, giờ HH:mm 24 giờ, tháng mm/yyyy. Tiền: 12.500.000 ₫.

CẤM: không tự thêm trường, nút, menu, thẻ KPI, biểu đồ, "quick actions", thanh "mô phỏng trạng thái", chữ Lorem,
không bịa số đẹp kiểu "99,9% SLA", không ảnh người thật. Chỉ vẽ đúng những gì phần mô tả màn hình liệt kê.
```

## B. Mẫu mô tả một màn hình

Viết ngắn, liệt kê thật, và **ghi rõ cái gì KHÔNG có** — Stitch luôn bịa thêm nếu không cấm.

```
Màn hình "<Tên màn>" trong app trên.
Đầu trang: đường dẫn <A › B › C>, tiêu đề H1 "<…>", mô tả một dòng "<…>", bên phải <tối đa 3 nút>.
<Hàng ô số liệu: 4 ô — tên chỉ số + số lớn + ghi chú nhỏ. Bỏ dòng này nếu màn không có.>
Ô tìm kiếm "<tìm theo …>" + nút "Bộ lọc (2)" với chip "<…>".
Nội dung: <bảng cột … | … | …> hoặc <danh sách thẻ …> hoặc <Kanban các cột …>.
<Cột phải 360px: …>
Trạng thái rỗng: "<câu nói vì sao trống + việc nên làm>".
Trên điện thoại: bảng đổi thành danh sách thẻ, thanh điều hướng xuống đáy màn (tối đa 4 mục + nút tròn "Thêm" ở giữa).
KHÔNG có: <liệt kê thứ Stitch hay thêm: biểu đồ, avatar đồng nghiệp, "Hoạt động gần đây", nút Xuất Excel, cài đặt…>.
```

Ví dụ thật đã dùng: [`docs/02-stitch-brief-nhan-vien.md`](02-stitch-brief-nhan-vien.md) (4 màn của module Nhân viên).

---

## Lưu ý khi dùng Stitch

- Stitch **tự viết lại prompt và bịa thêm trường**. Luôn có câu "CHỈ … , KHÔNG có X, Y, Z".
- Sửa màn: đừng dùng `edit_screens` (hay không lưu) — sửa prompt rồi sinh lại bằng `generate_screen_from_text`.
- Mất kết nối giữa lúc sinh nhưng server vẫn làm xong → xem canvas trước khi gọi lại.
- **Kết quả Stitch là bản vẽ tham khảo, không phải mã để chép.** Khi code thật phải dùng component có sẵn
  (`DauTrang`, `TheSo`, `Nhan`, `HopLoc`, `HopThoai`, class `the` / `nut` / `o-nhap`) theo mục 5 của quy tắc giao diện.
