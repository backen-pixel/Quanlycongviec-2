# Soát giao diện — CRM — Kinh doanh (màn hình lớn)

Ngày soát: 07/12/2026. Chrome 1920×1080 (vùng xem ~1904×929). Tài khoản Nguyễn Quản Trị, công ty **Nhôm Kính Phúc Đạt**.
Web dev `localhost:5174`. Chỉ xem: không tạo, sửa, xoá, kéo thẻ. Ảnh ở `anh/crm/` (68 ảnh).

**Lưu ý môi trường:** máy chủ rất chậm khi 4 phiên chụp cùng lúc (trang tải 10–25 giây, có lúc báo phản hồi 13 giây).
Nhiều lỗi 500 có thể do truy vấn hết thời gian vì quá tải. Nhưng **cách giao diện xử lý lỗi** (banner kẹt, lỗi hiện như trống, không nút thử lại) là vấn đề thật, bất kể nguyên nhân.
Console trình duyệt: **không có lỗi JS** ở mọi trang. Lỗi chỉ nằm ở mạng (HTTP 500).

## Tóm tắt

| Trang | Điểm (1–5) | Lỗi nặng nhất |
|---|---|---|
| Tổng quan CRM (`/dashboard`) | 2 | Phễu liệt kê ~70 giai đoạn của mọi pipeline, tên trùng, gần hết là 0 |
| CRM — Kanban | 3 | Banner "Lỗi máy chủ" kẹt dù dữ liệu đã tải xong |
| Ngăn chi tiết thẻ (9 tab) | 3 | Tab Lịch sử hiện tên cột thô (`dia_chi_lap`, `doi_tac_id`); Hội thoại vừa lỗi vừa "Chưa có tin nhắn" |
| CRM — Danh sách | 3 | Banner lỗi kẹt; cột "Tên thẻ" hẹp, gãy 3–4 dòng |
| CRM — Hoạt động | 4 | Banner lỗi kẹt |
| CRM — kiểu Tổng quan (`?view=overview`) | 1 | Chỉ còn 2 dòng "Lỗi máy chủ", không nội dung, không nút thử lại |
| CRM — Lịch (`?view=lich`) | 3 | Không có nút chọn kiểu "Lịch"; chỉ vào được bằng gõ URL |
| Khách hàng | 4 | Avatar lấy chữ "[B", "[A" từ tên có ngoặc |
| Hồ sơ khách | 3 | Lỗi tải chỉ còn một dòng "Lỗi máy chủ", mất cả đường dẫn và nút quay lại |
| Giao việc | 2 | Lỗi tải hiện thành "Chưa có việc" + số 0; cột duy nhất có việc nằm khuất bên phải |
| Sự kiện | 3 | Đầu trang khác kiểu, 9 nút; tuần bắt đầu Chủ nhật (Lịch CRM bắt đầu Thứ 2) |
| Deal không người giữ | 3 | Cột chật, chữ "Chưa giao ai" và tiêu đề cột gãy dòng |
| Báo giá (danh sách) | 3 | Báo giá còn hạn ghi "Hết hạn 22/12/2026" |
| Báo giá (chi tiết) | 4 | Đổi trạng thái bằng ô chọn, không bước xác nhận |
| Đơn hàng | 4 | Nút chat che số tiền dòng cuối |
| Hoá đơn | 3 | Hoá đơn âm ghi "Đã thu đủ", "Còn nợ −8.000.000 đ" |
| Công nợ | 4 | Mọi số "Còn phải thu" đều đỏ, kể cả chưa quá hạn |
| Hàng hoá | 4 | Giá bán tô xanh lá (màu trạng thái dùng để trang trí) |
| Báo cáo (4 tab + 4 nhóm) | 3 | Cùng một số đo ra khác nhau giữa các tab ("Chưa giao" 200 vs 316) |
| KPI (2 tab) | 3 | "Số chốt 20" trong khi Báo cáo và Tổng quan ghi 17 |
| Theo dõi hạn & chăm sóc | 3 | Mỗi dòng một nút chính navy (8+ nút chính một vùng) |
| Cài đặt CRM (11 tab + 2 tab con) | 3 | Nhãn "Toàn hệ sinh thái" nhưng tab ghi "Áp dụng cho Công ty Nhôm Kính Phúc Đạt" |
| Bộ lọc và nút "?" (Kanban, Danh sách) | 4 | Phím tắt "/" ghi "Tìm nhân viên" nhưng ô tìm là tìm lead / deal |

Tổng: **23 trang / khung**, **11 Nặng · 47 Vừa · 28 Nhẹ** (đếm theo gạch đầu dòng; 3 mục Nặng ở từng trang là chỗ gặp lại vấn đề chung C1–C3).

---

## Vấn đề chung (gặp ở nhiều trang)

**Nặng**
- **C1. Lỗi tải bị giữ lại sau khi tải lại thành công.** Kanban, Danh sách, Hoạt động, Lịch đều có dải đỏ "Lỗi máy chủ" dù bảng đã hiện đủ.
  Mạng cho thấy lần gọi `/api/ban-ghi` đầu trả 500, lần sau trả 200, nhưng dải lỗi không mất.
  Vì sao: người dùng không biết dữ liệu đang thấy có đúng không. Đề xuất: `setLoi('')` khi tải thành công; ghi rõ lỗi gì và có nút "Thử lại".
  File: `pages/ModulePage.jsx:262-266` (hàm `tai` chỉ `setLoi` ở nhánh lỗi).
- **C2. Lỗi hiện như "trống".** Giao việc: dải lỗi + "Chưa có việc nào trên các thẻ" + bốn ô số = 0. Thẻ chi tiết → Hội thoại: "Lỗi máy chủ" + "Chưa có tin nhắn".
  Vì sao: chủ doanh nghiệp đọc là "không có việc / không có tin", quyết định sai. Đề xuất: có lỗi thì không vẽ câu trống và không vẽ số 0; ô số để khung chờ hoặc "—".
  File: trang Giao việc (`components/module/` — `ViecConMo` / trang `giao-viec`), `components/module/khoi/` khối hội thoại.
- **C3. Số liệu cùng tên, khác số giữa các màn.** "Chưa giao": 316 (Tổng quan, Kanban) / 200 (Báo cáo → Rủi ro). "Đã chốt": 17 (Tổng quan, Báo cáo) / 20 (KPI).
  "Sản xuất": 18 thẻ ở Kanban Khách / 0 ở Báo cáo → Giai đoạn. Vì sao: mất lòng tin vào toàn bộ số. Đề xuất: mỗi ô số có dòng nhỏ "tính trên …" (kỳ, pipeline, mở/đóng), hoặc dùng chung một nguồn đếm.
  File: `components/module/TongQuan.jsx`, `pages/ModuleBaoCao.jsx`, `pages/ModuleKpi.jsx`.

**Vừa**
- **C4. Tải chậm và gọi trùng.** Mỗi lần vào trang CRM gọi `/api/ban-ghi?…chi_mo=1` 2–3 lần, `/ban-ghi/tong-quan` 2 lần, `/ban-ghi/module` cho cả 5 công ty.
  Có thể một phần do StrictMode ở chế độ dev (cần kiểm bản build). Đề xuất: bỏ gọi trùng, tải module chỉ cho công ty đang chọn.
- **C5. Đầu trang không thống nhất.** Tổng quan, Khách hàng, Báo cáo, KPI dùng `DauTrang` (đường dẫn + H1 + gạch chân).
  Trang CRM chính không có đường dẫn, H1 có chấm xanh, nút kiểu xem cạnh H1. Sự kiện lại kiểu thứ ba (biểu tượng + H1 + 9 nút). Đường dẫn khi "CRM", khi "CRM — Kinh doanh".
  Đề xuất: mọi trang dùng `DauTrang`, đường dẫn gốc luôn "CRM — Kinh doanh". File: `pages/ModulePage.jsx`, `pages/LichHen.jsx`, `pages/ChungTuDs.jsx`, `pages/DealKhongNguoiGiu.jsx`, `pages/HangHoa.jsx`.
- **C6. Nút chat nổi che nội dung góc phải dưới.** Che số tiền dòng cuối ở Báo giá / Đơn hàng / Hoá đơn, nút "Mở thẻ" ở Theo dõi hạn, nút "Lưu người mặc định" ở Cài đặt, một mục trong bảng hướng dẫn.
  Đề xuất: thêm đệm đáy cho `<main>` bằng chiều cao nút, hoặc thu nút khi cuộn.
- **C7. Khung chứa thanh tab có nút lạ "▲ ● ▼"** ở bên phải (Chứng từ, Báo cáo). Trông như thanh cuộn dọc bị lộ. Đề xuất: ẩn thanh cuộn của dải tab (`overflow-x-auto` + ẩn scrollbar) hoặc bỏ `overflow-y`.

**Nhẹ**
- **C8.** Màu xanh lá / đỏ dùng để trang trí số tiền (Giá trị chốt, Giá bán, Còn phải thu chưa quá hạn). Mục 1 quy tắc: màu trạng thái chỉ cho trạng thái.
- **C9.** Ô biểu tượng gradient nhiều màu (hồng, tím, cam) trên mọi `TheSo`. Không sai quy tắc, nhưng 4–5 màu một hàng làm rối mắt ở màn rộng.
- **C10.** Ba file màn hình vượt 400 dòng: `ModulePage.jsx` 756, `LichHen.jsx` 722, `ChiTietBanGhi.jsx` 816.

---

## Từng trang

### 1. Tổng quan CRM
URL `/modules/crm/dashboard` · Ảnh `anh/crm/00-tong-quan-dang-tai.jpg`, `01-tong-quan-dau.jpg`, `02`, `03` (phễu dài), `04-tong-quan-nguoi-phu-trach.jpg`, `05-tong-quan-hoat-dong.jpg`

Điểm tốt: hàng 5 ô số có so sánh kỳ trước rõ; khối "Cần xử lý ngay" có ngày + số ngày quá hạn bằng chữ.

**Nặng**
- Phễu liệt kê **~70 giai đoạn** của mọi pipeline và mọi công ty: "TIẾP NHẬN" ×4, "LIÊN HỆ KHÔNG PHẢN HỒI" ×3, "Thắng" ×3…, gần hết 0%. Khối "Kết thúc trong kỳ" thêm ~45 dòng.
  Vì sao: trang dài hàng chục màn hình, không đọc được phễu. Đề xuất: gộp theo mã chuẩn như Báo cáo → Giai đoạn đã làm (Mới / Deal mới / Sản xuất / Hoàn thành); ẩn bước 0.
  File: `components/module/TongQuan.jsx:70-72, 128`.

**Vừa**
- Cột phải "Theo nguồn" cao bằng phễu → **khoảng trắng lớn** (cả màn hình trống). Khối "Hoạt động gần đây" đứng một mình nửa trái, nửa phải trống.
  Đề xuất: lưới không kéo giãn chiều cao (`items-start`), hoặc xếp hai cột độc lập.
- Nguồn hiện mã thô **"nhap_tay"** cạnh "Nhập tay / khác". Bảng `NGUON` cục bộ thiếu `nhap_tay`. File: `components/module/TongQuan.jsx:18` (dùng lại `NGUON` ở `KhoiKhach.jsx:12`).
- Tên giai đoạn lẫn IN HOA / thường ("TIẾP NHẬN", "Tiếp nhận"). Đề xuất: hiển thị theo một kiểu.
- Tải lần đầu ~10 giây chỉ có khung chờ.

**Nhẹ**
- "Tỉ lệ chốt 100%" khi 0 thua: đúng phép tính nhưng dễ hiểu lầm. Đề xuất: ghi thêm "17 chốt / 0 thua".

Console: không lỗi.

### 2. CRM — Kanban (Lead / Deal / Khách hàng)
URL `/modules/crm?view=kanban[&pipeline=deal|khach]` · Ảnh `06-kanban-loi-may-chu.jpg`, `07-kanban-lead.jpg`, `08-kanban-lead-cuon-phai.jpg`, `09-kanban-deal-giu-vi-tri-cuon.jpg`, `10-kanban-deal.jpg`, `11-kanban-khach-hang.jpg`

Điểm tốt: dải số liệu gọn, có nút "Thu gọn"; thẻ đủ thông tin (mã, SĐT, nguồn, giá trị, số ngày).

**Nặng**
- Banner "Lỗi máy chủ" kẹt (C1).

**Vừa**
- **Đổi pipeline giữ nguyên vị trí cuộn ngang.** Từ Lead (đang cuộn phải) sang Deal: thấy 5 cột trống, cột "Deal mới" có 12 thẻ bị khuất bên trái. Đề xuất: về đầu khi đổi pipeline.
- Dải số liệu **không đổi theo pipeline**: ở tab Deal / Khách vẫn ghi "Thẻ đang mở 328, Chưa giao 316". Đề xuất: lọc theo pipeline đang xem, hoặc ghi "toàn CRM".
- Ở 1904px chỉ hiện 5 cột rộng ~257px; Lead có 6 cột vẫn phải cuộn ngang. Cột trống kéo dài hết chiều cao cột "Mới" (316 thẻ) → nền xám dài vô ích.

**Nhẹ**
- Tiền ở đầu cột ghi đủ "50.000.000 đ", ở dải số liệu ghi "859,9 tr đ". Hai kiểu trong một màn.

Console: không lỗi. Mạng: `/api/ban-ghi` 500 lần đầu, 200 lần sau.

### 3. Ngăn chi tiết thẻ (#305, pipeline Khách)
URL `…&record=<id>` · Ảnh `12-the-cong-viec.jpg` … `20-the-quy-trinh-kpi.jpg`

Điểm tốt: dải tiến trình 4 bước rõ; cột thông tin trái đúng mẫu `ChiTietBanGhi`; tab Quy trình & KPI cho thấy thẻ đã sang xưởng / lịch lắp.

**Nặng**
- Tab **Lịch sử** hiện tên cột thô: "Sửa dia_chi_lap", "Sửa gio_lap, ngay_lap, so_ngay_lap", "Sửa doi_tac_id", "Sửa khu_vuc".
  Vì sao: chủ doanh nghiệp không đọc được. Đề xuất: bổ sung `TEN_COT` (địa chỉ lắp, giờ lắp, ngày lắp, số ngày lắp, khách / đối tác, khu vực). File: `components/module/khoi/KhoiBinhLuan.jsx:23`.
- Tab **Hội thoại**: `/hoi-thoai` trả 500, giao diện hiện cả "Lỗi máy chủ" lẫn "Chưa có tin nhắn" (C2).

**Vừa**
- Dải 9 tab **tràn ngang** ngay ở màn 1920px, có thanh cuộn ngang lộ ra; tab "Bình luận", "Lịch sử", "Quy trình & KPI" bị khuất. Đề xuất: gom tab ít dùng vào "Thêm", hoặc cho ngăn rộng hơn ở màn lớn (ngăn chỉ chiếm ~60%).
- Tab Công việc: khung chờ danh sách việc vẫn còn sau 5 giây.
- Tab Phát sinh → "Hành trình deal": ô hẹp, tên bị cắt ("#305 [THỬ-CA2…", "Thử Sale · Công ty…").
- Nút "Thao tác 8" bấm không thấy menu mở trong 1 giây (có thể do máy chủ chậm). Không kiểm lại được.

**Nhẹ**
- Tab Bình luận trống dùng emoji 👋 ("…ở ô bên dưới 👋"). Mục 14: không emoji. File: `KhoiBinhLuan.jsx:692`.
- Cột trái luôn có ô ngày dạng ô nhập ("14/12/2026") giữa phần chữ xem — khác cách "xem là chữ, bấm Sửa mới thành ô".

### 4. CRM — Danh sách
URL `/modules/crm?view=list` · Ảnh `24-danh-sach.jpg`, `25-danh-sach-cuon.jpg`, `26-danh-sach-bo-loc.jpg`

Điểm tốt: số tiền căn phải, ngày đúng dd/mm/yyyy; có nút "Cột" và "Xuất CSV".

**Vừa**
- Banner lỗi kẹt (C1).
- Cột "Tên thẻ" hẹp (~190px) trong khi cột "Khách nhắn", "Loại lead", "Người giới thiệu" toàn "—". Tên gãy 2–3 dòng, dòng cao gấp đôi.
  Đề xuất: cho cột tên rộng tối thiểu ~320px; ẩn mặc định cột gần như trống.
- Không thấy phân trang / "Xem thêm" ở cuối bảng 300+ dòng (trình đọc trang không tìm thấy). Bảng dài một mạch.

**Nhẹ**
- Huy hiệu "MỚI" (thẻ mới tạo) màu đỏ, cạnh huy hiệu giai đoạn "Mới" màu lam. Hai chữ "Mới" khác nghĩa, khác màu; đỏ là màu lỗi.

### 5. CRM — Hoạt động
URL `/modules/crm?view=activity` · Ảnh `27-hoat-dong.jpg`

Điểm tốt: nhóm theo hạn (Quá hạn / Hôm nay / 7 ngày tới / Sau đó / Chưa có hạn) rất dễ hiểu.

**Vừa** — Banner lỗi kẹt (C1).
**Nhẹ** — Cột trống ghi "Trống", không nói làm gì tiếp (mục 8).

### 6. CRM — kiểu Tổng quan
URL `/modules/crm?view=overview` · Ảnh `28-kieu-tong-quan-loi.jpg`

**Nặng**
- Sau ~25 giây chỉ còn **hai dải "Lỗi máy chủ" chồng nhau**, không nội dung, không nút thử lại. `/ban-ghi/tong-quan` và `/ban-ghi` đều 500.
  Đề xuất: một dải lỗi, câu dễ hiểu ("Máy chủ không trả lời kịp. Bấm Thử lại."), nút "Thử lại".
**Vừa**
- Có hai chỗ "Tổng quan" khác nhau: mục thanh bên "Tổng quan" (`/dashboard`) và nút kiểu xem "Tổng quan" trong trang CRM. Đề xuất: giữ một.

### 7. CRM — Lịch
URL `/modules/crm?view=lich` · Ảnh `29-lich.jpg`

Điểm tốt: lịch tháng gọn, có "+3 thẻ" khi nhiều, ghi rõ "316 thẻ chưa có hạn — xem ở Kanban / Danh sách".

**Vừa**
- Nút kiểu xem không có "Lịch" (chỉ hiện khi `module.chuc_nang.lich` bật), nhưng gõ URL vẫn vào được. Người dùng không tìm thấy.
  File: `pages/ModulePage.jsx:497`. Đề xuất: hoặc hiện nút, hoặc chặn URL cho khớp.
**Nhẹ**
- Lịch này bắt đầu Thứ 2; lịch Sự kiện bắt đầu Chủ nhật. Nên một kiểu.

### 8. Khách hàng
URL `/modules/crm/customers` · Ảnh `30-khach-hang.jpg`

Điểm tốt: bảng thoáng, có nhãn "Trùng SĐT", cột "Còn nợ" rõ.

**Nhẹ**
- Avatar lấy ký tự đầu của tên có ngoặc: "[B", "[A". Đề xuất: bỏ ký tự không phải chữ trước khi lấy chữ cái (`ChuCai`).
- "Còn nợ" đỏ dù chưa quá hạn (C8).

### 9. Hồ sơ khách
URL `/modules/crm/customers/<id>` · Ảnh `31-khach-chi-tiet-loi.jpg`, `32-khach-chi-tiet.jpg`, `33-khach-chi-tiet-cuoi.jpg`

Điểm tốt: bố cục 2 cột hợp lý (thẻ, chứng từ, hội thoại | liên hệ); câu trống ở khối chứng từ nói rõ làm gì tiếp.

**Vừa**
- Khách "[THỬ-V7] Anh Thử A": `/khach-hang/<id>` trả 500 → trang chỉ còn một dòng "Lỗi máy chủ", **mất đường dẫn, mất nút "Danh sách khách"**. Đề xuất: giữ `DauTrang` + nút quay lại khi lỗi.
- Cột "Thông tin liên hệ" luôn là ô nhập trống (Email, Địa chỉ, MST…), có nút "Lưu thông tin". Đề xuất: dạng xem chữ, bấm Sửa mới mở ô (như `ChiTietBanGhi`).

**Nhẹ**
- 3 ô số đầu trang (Số thẻ 1, Hội thoại 1, Trùng SĐT 0) chiếm cả hàng nhưng ít thông tin.

### 10. Giao việc
URL `/modules/crm/giao-viec` · Ảnh `34-giao-viec-dang-tai-so-0.jpg`, `35-giao-viec-loi-hien-trong.jpg`, `36-giao-viec-theo-han.jpg`, `37-giao-viec-chua-co-han.jpg`

Điểm tốt: có nhiều cách xem (Hạn / Trạng thái / Người / Thẻ / Lịch); nút "Làm mới" có sẵn.

**Nặng**
- Lỗi hiện như trống + số 0 (C2). Khi đang tải cũng hiện "0 việc · 0 thẻ" và bốn ô = 0.
- Sau khi tải được: **685 việc đều ở cột "Chưa có hạn"**, nằm **khuất ngoài mép phải**; màn đầu chỉ thấy 6 cột 0 việc. Người dùng tưởng không có việc.
  Đề xuất: khi mọi việc chưa có hạn, đưa cột "Chưa có hạn" lên đầu, hoặc mặc định kiểu "Trạng thái".

**Vừa**
- "Quá hạn 0" ở đây, "Quá hạn 8" ở Tổng quan / Kanban (một bên đếm việc, một bên đếm thẻ). Đề xuất: ghi "việc quá hạn" / "thẻ quá hạn".
- Câu trống cột không thống nhất: "Không có việc" (Quá hạn, Sau đó) vs "Kéo việc vào đây để dời hạn".

### 11. Sự kiện
URL `/modules/crm/lich-hen` · Ảnh `38-su-kien.jpg`

Điểm tốt: lịch tháng có "+" thêm nhanh từng ngày, có khoảng ngày đang xem.

**Vừa**
- Đầu trang khác mọi trang (C5) và có **9 nút** (mục 4: tối đa 3, còn lại gom "Thao tác"). Hai nút màu xanh lá / tím ("Bảng lắp / lấy hàng", "Lịch nghỉ") là màu trang trí.
- Thanh bên ghi "Sự kiện", trong khi URL là `lich-hen`, menu cũ gọi "Lịch hẹn". Nên một tên.

**Nhẹ**
- Tuần bắt đầu Chủ nhật, khác Lịch CRM (Thứ 2).

### 12. Deal không người giữ
URL `/modules/crm/khong-nguoi-giu` · Ảnh `39-khong-nguoi-giu.jpg`

Điểm tốt: dòng mô tả nói rõ vì sao thẻ ở đây và làm gì ("Mở thẻ → Đổi phụ trách").

**Vừa**
- Cột "Thẻ" chiếm ~60% bề ngang; cột "Vì sao", "Phụ trách", "Đề nghị chờ" chật, chữ "Chưa giao ai" và tiêu đề cột gãy 2 dòng. Đề xuất: đặt độ rộng tối thiểu cho cột ngắn.
- Không có đếm số thẻ, không tìm kiếm / bộ lọc.

**Nhẹ**
- Đường dẫn ghi "CRM" thay vì "CRM — Kinh doanh" (C5).

### 13. Báo giá (danh sách)
URL `/modules/crm/quotes` · Ảnh `40-bao-gia.jpg`

Điểm tốt: số tiền căn phải đậm; nhãn "Sắp hết hạn" vàng có chữ.

**Vừa**
- Cột Hiệu lực ghi **"Hết hạn 22/12/2026"** cho báo giá còn hiệu lực. Đọc là "đã hết hạn". Đề xuất: "Còn hạn đến 22/12/2026" / "Đã hết hạn 05/12/2026".
- H1 "Chứng từ bán hàng" giống hệt cho cả 4 mục thanh bên (Báo giá, Đơn hàng, Hoá đơn, Công nợ). Đề xuất: H1 theo mục ("Báo giá"), hoặc gộp 4 mục thanh bên thành 1.

**Nhẹ**
- Nút "▲ ● ▼" lạ cạnh dải tab (C7).

### 14. Báo giá (chi tiết BG-00028)
URL `/modules/crm/docs/<id>` · Ảnh `41-bao-gia-chi-tiet.jpg`

Điểm tốt: bản báo giá giống giấy in thật, có "Bằng chữ", điều khoản thanh toán, chỗ ký.

**Vừa**
- Ô chọn "Trạng thái: Chấp nhận" đổi ngay khi chọn, không bước xác nhận (chưa thử, chỉ thấy là ô chọn). Đổi trạng thái chứng từ tiền nên có xác nhận.
**Nhẹ**
- Không có đường dẫn; số chứng từ dùng phông chữ máy (monospace) khác phần còn lại.

### 15. Đơn hàng
URL `/modules/crm/orders` · Ảnh `42-don-hang.jpg`

Điểm tốt: bảng gọn, đủ cột.
**Nhẹ** — Mọi đơn đều "Mới" kể cả đơn đã sang xưởng; nhãn trạng thái ít giá trị (có thể do dữ liệu thử). Nút chat che số tiền (C6).

### 16. Hoá đơn
URL `/modules/crm/invoices` · Ảnh `43-hoa-don.jpg`

Điểm tốt: có nhãn "Thu một phần", "Chưa thu", "Đã thu đủ" kèm chữ.

**Vừa**
- Hoá đơn âm: "−8.000.000 đ", nhãn "Đã thu đủ" + "Hoá đơn đảo", "Còn nợ −8.000.000 đ". Còn nợ âm mà "đã thu đủ" là mâu thuẫn. Chữ "đảo", "Đã bị đảo" khó hiểu với chủ doanh nghiệp.
  Đề xuất: gọi "Hoá đơn giảm / hoàn tiền", cột còn nợ ghi "—" hoặc "Trả lại khách 8.000.000 đ".
- Hạn TT quá hạn chỉ tô đỏ ("05/12/2026"), không có chữ "Quá hạn" (mục 13). Trang Công nợ đã làm đúng ("Quá hạn 05/12/2026").

### 17. Công nợ
URL `/modules/crm/debts` · Ảnh `44-cong-no.jpg`

Điểm tốt: 4 ô số rõ; quá hạn ghi bằng chữ và số tiền quá hạn; có mở rộng từng deal.
**Nhẹ** — "Còn phải thu" đỏ cả dòng chưa quá hạn (C8).

### 18. Hàng hoá
URL `/modules/crm/products` · Ảnh `45-hang-hoa.jpg`

Điểm tốt: làm đúng mẫu: `DauTrang`, ô tìm ngoài, Bộ lọc có số + chip "Đang dùng ×", phân trang.
**Nhẹ**
- Giá bán tô xanh lá (C8). Nút bút chì chỉ biểu tượng — cần kiểm `aria-label`.
- Công ty này chỉ có 1 mặt hàng thử ("ZZTEST-CT01"); hàng trong báo giá không lấy từ danh mục.

### 19. Báo cáo
URL `/modules/crm/reports` (Tổng hợp, Nhân viên Lead/Deal, Rủi ro, Tổng quan tổ chức; nhóm Nhân viên / Khu vực / Nguồn / Giai đoạn)
Ảnh `46-bao-cao-tong-hop.jpg` … `52-bao-cao-giai-doan.jpg`

Điểm tốt: tab Giai đoạn đã gộp theo mã chuẩn (4 dòng) — cách nên dùng cho Tổng quan; bảng Nhân viên có dòng Tổng cộng và câu giải thích cách tính.

**Nặng**
- Số lệch giữa tab và trang (C3): Rủi ro "Chưa giao 200" vs Nhân viên "Chưa giao 316 đang mở"; Giai đoạn "Sản xuất 0" vs Kanban 18 thẻ.

**Vừa**
- Biểu đồ cột vẽ **vạch xanh cho giá trị 0** (Chưa giao 0, Thử Kế Toán 0…). Nhìn như có số. Đề xuất: 0 thì không vẽ thanh. File: `components/BieuDoCot.jsx` (`CotNgang`).
- Nguồn "nhap_tay" mã thô, trùng nghĩa "Nhập tay / khác" (như trang 1). File: `pages/ModuleBaoCao.jsx`, `components/module/baoCao/` (`tenNguon`).
- Ô "Thua / huỷ 0" có dòng phụ "8 quá hạn" — không liên quan. Tab Tổng quan tổ chức tính 5 công ty nhưng nhãn đầu trang vẫn "Công ty Nhôm Kính Phúc Đạt"; khối "Đang mở theo nhóm" thiếu nhóm Khách.

**Nhẹ**
- Hàng nút chọn kỳ đổi vị trí giữa các tab (có tab có nút Xuất CSV cạnh, có tab không), mắt phải tìm lại.

### 20. KPI
URL `/modules/crm/kpi` · Ảnh `53-kpi-xep-hang.jpg`, `54-kpi-phieu-diem.jpg`

Điểm tốt: bảng xếp hạng rõ; ô "Đạt mục tiêu 0 — Chưa đặt mục tiêu" nói thật.

**Vừa**
- "Số chốt 20" lệch 17 ở Báo cáo (C3).
- Tab "Phiếu điểm tháng" mặc định chọn **người đang đăng nhập** (0 điểm) → màn trống, biểu đồ toàn 0. Đề xuất: mặc định người đứng đầu bảng, hoặc nhắc chọn người.
- 4 nút trên đầu trang (ô tháng, Khoá kỳ, Tính lại, Quy tắc điểm) — quá 3 (mục 4).

### 21. Theo dõi hạn & chăm sóc
URL `/modules/crm/watch` · Ảnh `55-theo-doi-han.jpg`, `56-cham-soc-sau-ban.jpg`

Điểm tốt: nhóm theo người phụ trách, có "5 quá hạn" bằng chữ; tab Chăm sóc có số ngày không hoạt động.

**Vừa**
- Tab Chăm sóc: **mỗi dòng một nút chính navy** "Ghi lần chăm sóc" (8+ nút chính một vùng, mục 6). Đề xuất: `nut-phu`.
- Ô cài đặt ("Báo quản lý khi quá hạn [2] ngày [Lưu]", "Cần chăm sóc khi quá [30] ngày [Lưu]") nằm giữa trang làm việc. Đề xuất: chuyển vào Cài đặt CRM → Hạn xử lý.
- H1 "Theo dõi hạn" khác tên thanh bên "Theo dõi hạn & chăm sóc".

**Nhẹ**
- Nút "Nhắc" màu xám trông như bị tắt.

### 22. Cài đặt CRM
URL `/modules/crm/settings` (Pipeline & nhiệm vụ [Pipeline & giai đoạn, Bộ nhiệm vụ], 5 giai đoạn, Nguồn lead, Hạn xử lý, Người mặc định, Lý do thua, Trường, Nhãn, KPI, Số chặn, Phát sinh)
Ảnh `57-cai-dat-pipeline.jpg` … `68-cai-dat-phat-sinh.jpg`

Điểm tốt: mỗi tab có dòng giải thích ngắn; câu trống có hướng dẫn ("Chưa có nhãn nào. Bấm 'Thêm nhãn' để tạo.").

**Vừa**
- Phạm vi mâu thuẫn: nhãn đầu trang "Toàn hệ sinh thái", tab Người mặc định ghi "Áp dụng cho Công ty Nhôm Kính Phúc Đạt", tab Pipeline có ô "Công ty: Mặc định". Người sửa không biết mình đang sửa cho ai.
  Đề xuất: mỗi tab ghi rõ "Đang sửa cho: …" ngay trên nút Lưu.
- 11 tab, mỗi tab một nút Lưu riêng ("Lưu nguồn", "Lưu hạn", "Lưu lý do thua"…). Đổi tab khi chưa lưu không thấy cảnh báo (chưa thử).
- Nhiều tab chỉ dùng nửa trái (ô chọn người rộng ~170px trên dải 1300px) → khoảng trắng lớn.

**Nhẹ**
- Tab Nguồn lead hiện mã ("nhap_tay") cạnh tên — với chủ doanh nghiệp nên ẩn mã.
- Tab Phát sinh có cú pháp "/task Tên loại: nội dung", "@tên" — khó hiểu nếu không có ví dụ.
- Tab Hạn xử lý: mọi ô "—", không gợi ý giá trị mặc định.

### 23. Bộ lọc và nút "?"
Ảnh `21-kanban-bo-loc.jpg`, `26-danh-sach-bo-loc.jpg`, `22-nut-tro-giup.jpg`, `23-huong-dan-trang.jpg`

Điểm tốt: Bộ lọc đúng `HopLoc` (nút → hộp nổi có thanh kéo, tab Phạm vi / Trạng thái / Thẻ / Nguồn / Ngày tạo, nút Xong, ✕). Hướng dẫn trang có ô tìm và danh sách việc cụ thể.

**Vừa**
- Bộ lọc có ô **"Công ty"** riêng, trùng với ô chọn công ty ở thanh đầu. Hai chỗ chọn công ty dễ gây nhầm (không thử đổi).

**Nhẹ**
- Menu "?" ghi phím tắt "Tìm nhân viên /", nhưng ô tìm ở thanh đầu là "Tìm lead / deal…".
- Mô tả hướng dẫn dùng chữ chung "của một phần (CRM, sản xuất, lắp đặt…)" thay vì nói thẳng CRM.

---

## 5 việc nên sửa trước

1. **Xoá dải lỗi khi tải lại thành công, và không vẽ "trống / 0" khi đang lỗi** (C1, C2). Thêm nút "Thử lại". Ảnh hưởng Kanban, Danh sách, Hoạt động, Lịch, Giao việc, Hội thoại.
   File: `pages/ModulePage.jsx:262-266`, trang Giao việc, khối hội thoại.
2. **Phễu Tổng quan gộp theo mã chuẩn** như Báo cáo → Giai đoạn; ẩn bước 0; sửa nhãn nguồn "nhap_tay". File: `components/module/TongQuan.jsx:18, 70-72`.
3. **Thống nhất cách đếm "Chưa giao", "Đã chốt", "Quá hạn"** giữa Tổng quan, Kanban, Báo cáo, KPI, Giao việc; ô nào khác phạm vi thì ghi rõ phạm vi.
4. **Giao việc: đưa việc chưa có hạn ra chỗ thấy được** (cột đầu hoặc kiểu xem mặc định khác) và **tab Lịch sử của thẻ dịch tên cột** (`KhoiBinhLuan.jsx:23`).
5. **Một kiểu đầu trang cho cả phân hệ** (`DauTrang`, đường dẫn "CRM — Kinh doanh", ≤3 nút), kèm đệm đáy cho nút chat nổi. Trang cần sửa nhiều nhất: CRM chính, Sự kiện, Chứng từ.

---

Không kiểm được: menu "Thao tác" của thẻ (không mở trong lúc chụp); phân trang cuối bảng Danh sách; cảnh báo khi rời tab Cài đặt chưa lưu; bản build (gọi trùng có thể chỉ ở dev).
Không đổi công ty, không thử hành động ghi.
