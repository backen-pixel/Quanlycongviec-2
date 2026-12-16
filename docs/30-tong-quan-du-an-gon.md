# 30. Tổng quan dự án — bản gọn, ít nút

Trang `/du-an` (`frontend/src/pages/DuAnTongQuan.jsx`). Ngày 02/12/2026. Trạng thái: **[đề xuất]**, đã làm trong ứng dụng ở nhánh phiên, chưa ai duyệt giao diện (người duyệt giao diện QLCV-2 còn [CHỜ ANH CHỐT], CLAUDE.md 2.9).

## 1. Mục tiêu

Mở trang ra là trả lời ngay ba câu, theo thứ tự từ trên xuống:

1. **Dự án nào cần tôi xử lý hôm nay?** → khối "Cần xử lý hôm nay" lên đầu trang.
2. **Dự án nào trễ hoặc có nguy cơ?** → bốn ô số dự báo (bấm để lọc).
3. **Mọi dự án đang ở chặng nào?** → dải 7 chặng (bấm để lọc), rồi danh sách: mỗi dự án một dòng.

Không bỏ chức năng nào: chỉ gom hoặc chuyển chỗ. Không thêm API, không migration.

## 2. Thiết kế trên Stitch

Dự án Stitch "QLCV2 · Dự án" (`7685479773920170069`), design system `assets/7108408844541908259`.

| Màn | Mã màn Stitch | Ghi chú |
|---|---|---|
| M5 Tổng quan dự án — gọn (Gemini 3.8 Flash) | **chưa lấy được** | Lệnh sinh báo hết giờ chờ. Dự án Stitch có cập nhật lúc 09:17 (UTC) nên màn có thể đã sinh |
| M5b Tổng quan dự án — gọn (Gemini 3.5 Flash-Lite) | **chưa lấy được** | Sinh xong (phiên Stitch `7721406831613680280`) nhưng công cụ không trả mã màn |

Công cụ Stitch qua MCP lúc này **không cho lấy mã màn**: `list_screens` trả rỗng cho cả dự án (kể cả M1–M4 đã có ở docs/26 mục 5a), lệnh sinh không trả mã. Cần mở https://stitch.withgoogle.com/projects/7685479773920170069 bằng tài khoản chủ dự án để lấy mã M5 / M5b, rồi điền vào bảng trên.
Phần làm trong ứng dụng theo mô tả gửi Stitch (mục 3) và `docs/05-quy-tac-giao-dien.md`.

## 3. Bố cục mới

```
Đầu trang: Dự án › Tổng quan · H1 "Tổng quan dự án" [tên công ty]          [Thao tác ⋯] [chỗ chuông]
Cần xử lý hôm nay (N)  — mỗi dòng: nhãn gấp · #số tên dự án · phần · người giữ · việc · khách   [Nhắc] Mở thẻ
Đang chạy (x chưa có hạn) · Đúng tiến độ · Nguy cơ trễ · Trễ hạn          ← bấm để lọc
Dải 7 chặng: CRM | Sản xuất | Lắp đặt | Kế toán | Xong                      ← bấm để lọc
[Tìm…] [Bộ lọc] [Của tôi]                                N dự án  [Danh sách|Kanban|Hạn]
Dòng dự án: Dự án · Chặng · Hoàn thành · Dự báo (+ hạn) · Việc tiếp theo · Người giữ · [˅]
▸ Số liệu các phần — Sản xuất · Giao – lắp · Vật tư · Tiền · Phát sinh · Lịch tổng   (đóng sẵn)
```

- **Góc phải đầu trang chừa cho nút chuông thông báo** (phiên thông báo theo dự án, 440–444): chèn chuông là phần tử **cuối** trong `<DauTrang>` của `DuAnTongQuan.jsx`, ngay dưới dòng chú thích "góc phải: chừa cho nút chuông". Đầu trang khi đó có 2 nút (Thao tác, chuông), đúng luật ≤ 3 nút (docs/05 mục 4).
- **Việc tiếp theo** hiện ở mọi dòng (trước chỉ hiện khi bật "Của tôi"): dòng "Cần xử lý" gấp nhất của dự án, không có thì suy từ chặng (`viecTiepTheo`, docs/26 M3).
- **Người giữ** = phụ trách thẻ còn mở của phần đang đứng (Sản xuất / Lắp đặt); phần CRM, Kế toán, Xong hoặc thẻ không cho xem tên thì là phụ trách deal (`nguoiGiu` ở `lib/duAn.js`, cùng cách với cột "người" của `du_an_can_xu_ly`, 287). Rê chuột vào tên thấy phụ trách deal.
- **Số liệu các phần** chỉ tải khi mở. Mở rồi thì lần sau mở sẵn (nhớ trên máy, như bộ lọc). Đóng lại thì bỏ lọc "ngày trên lịch" của Lịch tổng.

## 4. Nút: giữ, gom, bỏ

Đếm trên máy tính, không tính nút lặp ở từng dòng. Trước: 2 nút đầu trang + 1 nhãn "Chưa có hạn" + 2 nút mỗi dòng "Cần xử lý" + cột 7 chấm + 6 khối ERP luôn mở (21 ô số, nhiều ô bấm mở danh sách ngắn, lịch tháng).

| Nút / ô | Trước | Sau | Lý do | Đường khác tới chức năng |
|---|---|---|---|---|
| Làm mới | nút đầu trang | **gom** vào menu Thao tác ("Làm mới số liệu") | ít dùng; tải lại trang cũng được | menu Thao tác; F5 |
| Phát sinh | nút đầu trang | **gom** vào menu Thao tác ("Quản lý phát sinh") | là trang khác, không phải thao tác trên trang này | menu Thao tác; menu trái Dự án → Quản lý phát sinh |
| Bốn ô số Đang chạy / Đúng / Nguy cơ / Trễ | giữa trang | **giữ**, đưa lên ngay dưới "Cần xử lý" | trả lời câu 2 | — |
| Nhãn bấm "Chưa có hạn: N" | nút riêng dưới ô số | **bỏ nút**, số ghi dưới ô Đang chạy | thêm một nút cho một số liệu nhỏ | Bộ lọc → Dự báo → Chưa có hạn; kiểu xem Hạn có nhóm "Chưa có hạn" |
| Dải 7 chặng (7 ô bấm) | đầu trang | **giữ**, đặt sau ô số | trả lời câu 3; bấm để lọc | — |
| Cần xử lý: nút Nhắc | mỗi dòng | **giữ** | việc chính của khối | — |
| Cần xử lý: nút "Mở dự án" | mỗi dòng (khi không mở được thẻ) | **bỏ** | trùng với tên dự án (bấm tên mở cùng trang) | bấm tên dự án |
| Cần xử lý: nút "Mở thẻ" | nút mỗi dòng | **giữ**, đổi thành chữ liên kết nhỏ | bớt nặng mắt | — |
| Cần xử lý: "Xem cả N việc" | chữ | **giữ** | — | — |
| Ô tìm, Bộ lọc, Của tôi, kiểu xem Danh sách / Kanban / Hạn | hàng công cụ | **giữ** | ô tìm và kiểu xem không phải bộ lọc (docs/05 mục 9); "Của tôi" có hướng dẫn (`du-an-cua-toi`) | — |
| Cột "Hành trình" (7 chấm) trong dòng dự án | mỗi dòng | **bỏ** | lặp với cột Chặng + % hoàn thành | cột Chặng; dải 7 chặng; trang chi tiết dự án |
| Cột "Hạn" riêng | mỗi dòng | **gộp** vào cột Dự báo (dòng chữ nhỏ dưới nhãn) | dự báo tính từ chính hạn đó | cột Dự báo; kiểu xem Hạn |
| Cột "Trạng thái" | mỗi dòng | đổi tên **Dự báo** | đúng nghĩa hơn | — |
| Cột "Phụ trách" | mỗi dòng | đổi thành **Người giữ** (phụ trách deal ở chữ rê chuột) | trả lời "đang chờ ai" | rê chuột; Bộ lọc → Phụ trách deal; trang chi tiết |
| Mũi tên mở chuỗi thẻ | mỗi dòng | **giữ** | đường duy nhất tới thẻ CRM / SX / LĐ ngay trên trang | — |
| 6 khối ERP (Sản xuất, Giao – lắp, Vật tư, Tiền, Phát sinh, Lịch tổng) | luôn mở, cạnh "Cần xử lý" | **gom** vào "Số liệu các phần" cuối trang, đóng sẵn | chi tiết, không trả lời 3 câu chính; đỡ 6 lần gọi API khi mở trang | bấm "Số liệu các phần"; tiêu đề khối vẫn mở trang của phần đó |

Sau: đầu trang 1 nút (+ chuông), mỗi dòng "Cần xử lý" 1 nút + 1 chữ, mỗi dòng dự án 6 cột + 1 mũi tên, khối ERP 1 thanh.

## 5. Phương án giữ như cũ (CLAUDE.md mục 4)

Mỗi đổi cách hiển thị đều lui được riêng, không đụng dữ liệu:

| Đổi | Giữ như cũ thì |
|---|---|
| Khối ERP đóng sẵn | mở một lần, trang nhớ và lần sau mở sẵn; hoặc đổi mặc định `erp` trong `DuAnTongQuan.jsx` thành mở |
| "Cần xử lý" lên đầu, dải chặng xuống dưới ô số | đổi lại thứ tự ba khối trong `DuAnTongQuan.jsx` |
| Bỏ cột 7 chấm, gộp cột Hạn | `git revert` phần `DongDuAn.jsx` / `DangO.jsx` của commit này |
| Nút Làm mới / Phát sinh vào menu | đưa hai mục trong `MenuThaoTac` ra lại `DauTrang` |

## 6. Không làm trong đợt này

- Không chuyển khối ERP sang "bảng điều khiển dự án": bảng đó do phiên chi tiết + bảng điều khiển (450–454) giữ. Khi bảng đó có, có thể bỏ thanh "Số liệu các phần" và thay bằng một liên kết.
- Không sửa `DuAnChiTiet.jsx`, `components/duAn/chiTiet/`, kiểu xem Kanban / Hạn (`XemNhom.jsx`, `TheDuAn.jsx`).
- Không thêm migration, không sửa hàm SQL nào.
- Chưa có mã màn Stitch (mục 2).
