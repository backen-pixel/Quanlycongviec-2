# Soát giao diện — Dự án, Sản xuất, Lắp đặt – Vận chuyển, Thu mua – Kho (màn hình lớn)

Ngày soát: 07/12/2026. Chrome 1920×1080 (vùng xem ~1904×929). Tài khoản Nguyễn Quản Trị, công ty **Nhôm Kính Phúc Đạt**.
Web dev `localhost:5174`. Chỉ xem: không tạo, sửa, xoá, kéo thẻ; hộp thoại mở ra đều đóng bằng Esc. Ảnh ở `anh/du-an-erp/` (96 ảnh).

**Lưu ý môi trường:** 4 phiên chụp cùng lúc nên máy chủ chậm. Trang tải 8–20 giây; đèn "Máy chủ hoạt động" có lúc báo 18.503 ms.
Một số API trả **HTTP 500** (có thể do quá tải): `/api/du-an-erp`, `/api/du-an-gop/tien` (lần 2), `/api/theo-doi-module/du-an`, `/api/theo-doi-module/du-an/can-xu-ly`, `/api/han/lich-su`.
Nguyên nhân 500 chưa xác minh (không đọc được log máy chủ). Nhưng **cách giao diện hiện lỗi** (lỗi đi kèm số 0 và câu "chưa có") là vấn đề thật, bất kể nguyên nhân.
Console trình duyệt: **không có lỗi JS** ở mọi trang. Lỗi chỉ nằm ở mạng.

**Không chụp được:** kiểu xem Kanban và Hạn của `/du-an` (lần thử cuối API 500, trang trống). Phiếu phát sinh **không mở được từ trang Quản lý phát sinh** (bấm thẻ không có gì xảy ra); phiếu được xem trong tab Phát sinh của thẻ Lắp đặt #1.

## Tóm tắt

| Trang | Điểm (1–5) | Lỗi nặng nhất |
|---|---|---|
| Tổng quan dự án (`/du-an`) | 2 | API lỗi thì vẫn hiện số 0 và câu "Chưa có dự án nào"; 5/6 khối "Số liệu các phần" báo "Lỗi máy chủ" |
| Chi tiết dự án — Tổng quan | 3 | Chữ "module" trên giao diện; "Sản xuất 15%" trong khi thẻ SX đã tick hết 5 giai đoạn |
| Chi tiết dự án — Điều khiển | 3 | Số tiền bị cắt "45.000.00…"; "Phát sinh đang mở: 1" nhưng khối dưới ghi "(0)" |
| Chi tiết dự án — Công việc | 3 | Mã thô "Nguồn: loi_nv"; phiếu tên "Kính có phí" gắn nhãn "Không phí" |
| Chi tiết dự án — Tiến độ (Gantt) | 4 | Tên thẻ bị cắt, không xem được tên đủ |
| Chi tiết dự án — Vật tư – Tiền | 4 | "Đã thu 0 đ" tô xanh (màu "tốt") |
| Chi tiết dự án — Hồ sơ | 3 | Nút "Ghi vào sổ" bị nút chat tròn che một nửa |
| Quản lý phát sinh (`/du-an/phat-sinh`) | 3 | Bảng 7 cột tràn ngang ở 1904px; cột "Chưa có hạn" (có việc đang làm) bị khuất |
| Việc theo vai (`/du-an/viec`) | 3 | Dòng việc chỉ có tên, không mở được, không nút xong |
| Hạn (`/du-an/han`) | 2 | Tab Lịch sử gia hạn: API 500 mà vẫn hiện 4 ô "0 lần" |
| Sản xuất — Kanban | 3 | Hàng số liệu kiểu CRM ("Khách đang chờ", "tỷ lệ chốt 86%") trên trang xưởng |
| Sản xuất — Tổng quan | 3 | 14 ô số, lặp ý (Trễ hạn 8 / Quá hạn xử lý 8 / 8 quá hạn); nguồn hiện mã thô `nhap_tay` |
| Sản xuất — Danh sách | 4 | Cột "Giá trị" trống cả bảng; nhãn "MỚI" màu đỏ |
| Sản xuất — Hoạt động | 3 | Tên "Hoạt động" nhưng nội dung là bảng theo hạn |
| Sản xuất — Lịch (`?view=lich`) | 3 | Không có nút chọn kiểu "Lịch"; chỉ vào được bằng gõ URL |
| Thẻ Sản xuất (7 tab) | 2 | Tab Lịch sử hiện tên cột thô (`tiep_nhan_boi`, `gio_lap`, `ngay_xong_kh`) |
| Kế hoạch sản xuất | 4 | Cột ngày hẹp, tên thẻ gãy 3 dòng |
| Cài đặt Sản xuất (10 tab) | 3 | Chữ CRM lọt sang xưởng: "Chuyển Deal", "Thành khách", "Huỷ / thua", "loại lead" |
| Bộ lọc + nút "?" (trang Kanban SX) | 4 | Phím tắt ghi "Tìm nhân viên" trong khi ô tìm trang này là tìm thẻ |
| Lắp đặt — Kanban / Tổng quan / Danh sách / Hoạt động | 3 | Tên phân hệ bị cắt ở thanh bên ("Lắp đặt – Vận chuy…") |
| Lắp đặt — Lịch (`?view=lich`) | 3 | Thẻ đặt ở ngày hạn 18/12, không phải ngày lắp 19/12 |
| Thẻ Lắp đặt (7 tab) | 3 | Lịch sử hiện `ngay_giao`, `gio_giao` |
| Lịch lắp tuần | 3 | Tuần này "Không có lịch" cả 7 ngày, không nói vì sao; lưới 4+3 thay vì dải tuần |
| Bảng điều phối đội | 2 | Không có đội nào, không câu trống, không chỉ chỗ thêm đội |
| Cài đặt Lắp đặt (9 tab) | 3 | Gợi ý tin mẫu "Đã nhận deal / Đang lên bảng vẽ" (chữ CRM) |
| Mua hàng (3 tab) | 3 | Thanh cuộn lạ (▲●▼) cạnh hàng tab; không có tìm kiếm / bộ lọc |
| Kho (4 tab) | 4 | Thanh cuộn lạ cạnh hàng tab; tab "Kho" trong trang "Kho" |

Đếm vấn đề (mỗi gạch đầu dòng một vấn đề): **Nặng 6 · Vừa 61 · Nhẹ 36**.

---

## 1. Dự án

### 1.1 Tổng quan dự án — `/du-an`

Ảnh: `anh/du-an-erp/du-an-tong-quan-dang-tai.jpg`, `du-an-tong-quan-1.jpg`, `du-an-tong-quan-danh-sach.jpg`, `du-an-tong-quan-cuoi-danh-sach.jpg`, `du-an-tong-quan-bang-loi-danh-sach.jpg`, `du-an-so-lieu-cac-phan-dang-tai.jpg`, `du-an-so-lieu-cac-phan-loi.jpg`, `du-an-tong-quan-loi-500.jpg`

**Điểm tốt**
- Bố cục rõ: "Cần xử lý hôm nay" → 4 ô số → dải chặng CRM › Sản xuất › Lắp đặt › Kế toán › Xong → danh sách. Dùng hết bề ngang.
- Mỗi dòng dự án có "Việc tiếp theo" và dự báo trễ, chủ doanh nghiệp đọc là biết việc.

**Nặng**
- **Lỗi hiện như "không có dữ liệu".** Khi `/api/theo-doi-module/du-an` trả 500, trang hiện "Lỗi máy chủ" **cùng lúc** với 4 ô số = 0, dải chặng toàn 0, "0 dự án" và câu "Chưa có dự án nào — deal thành dự án khi…" (`du-an-tong-quan-loi-500.jpg`).
  Chủ doanh nghiệp sẽ tin là mất hết dự án. Đề xuất: khi lỗi thì ẩn số và câu trống, chỉ hiện `BaoLoi` + nút "Tải lại". File: `frontend/src/pages/DuAnTongQuan.jsx`.
  Ghi thêm: lần đó có 2 lời gọi trùng (StrictMode), một lời 200 một lời 500, giao diện vẫn báo lỗi và 0 dự án → nghi lời lỗi về sau ghi đè lời thành công. Cần kiểm thứ tự xử lý kết quả.
- **"Số liệu các phần": 5/6 khối báo "Lỗi máy chủ"** (Sản xuất, Giao – lắp, Tiền, Phát sinh, Lịch tổng) do `/api/du-an-erp` trả 500; khối Tiền lỗi do `/api/du-an-gop/tien` lần 2 trả 500. Chỉ khối Vật tư có số.
  Lỗi chỉ ghi "Lỗi máy chủ", không nói làm gì tiếp, không nút thử lại. File: `components/duAn/tongQuan/useTongQuanErp.js`, `khoiGop.jsx`. Cần xem log máy chủ cho `/api/du-an-erp`.

**Vừa**
- Thời gian tải ~10–15 giây, khung chờ xám to cả khối (`du-an-tong-quan-dang-tai.jpg`). Lần đầu trang hiện một dải "Lỗi máy chủ" phía trên danh sách rồi tự mất khi tải lại (`du-an-tong-quan-bang-loi-danh-sach.jpg`). Người dùng không biết nên tin số nào.
- Người giữ thẻ CRM chưa giao hiện avatar "?" **màu xanh lá** + "Chưa giao". Xanh là màu "tốt" theo quy tắc mục 1 → sai nghĩa. Nên dùng avatar xám. File: danh sách dự án `components/duAn/DongDuAn.jsx`.
- Danh sách 36 dự án không phân trang, mỗi dòng là một thẻ cao ~60px → trang dài ~2.500px. Nên phân trang (`PhanTrang`) hoặc nhóm theo chặng.
- Tên dự án dài (cả SĐT, địa chỉ, chữ IN HOA) cắt "…" ở dòng dưới nhưng dòng trên hiện đủ → độ cao dòng không đều.

**Nhẹ**
- Tên công ty lặp 3 lần trên cùng màn: ô chọn công ty, chip cạnh H1, dòng "Người giữ".
- Dòng #305 ghi "Công ty Nhôm Kính Phúc Đạt → Công ty Nhôm Kính Phúc Đạt" (chuyển trong cùng công ty) — thừa.
- "Số liệu các phần" mặc định thu gọn, nằm tận cuối trang dài → khó thấy.

**Lỗi console:** không. Mạng: 500 ở `/api/du-an-erp`, `/api/du-an-gop/tien`, `/api/theo-doi-module/du-an`, `/api/theo-doi-module/du-an/can-xu-ly`.

### 1.2 Chi tiết dự án #289 — `/du-an/b2f269c6-…`

Có 6 tab: Tổng quan, Điều khiển, Công việc, Tiến độ, Vật tư – Tiền, Hồ sơ (Tài liệu và Sổ nằm trong tab Hồ sơ).

#### Tab Tổng quan
Ảnh: `du-an-chi-tiet-dang-tai.jpg`, `du-an-chi-tiet-tong-quan-1.jpg`, `-2.jpg`, `-3.jpg`

**Điểm tốt**
- Dải 4 ô "Đang ở đâu · Việc tiếp theo · Ai đang giữ · Có trễ không" trả lời đúng 4 câu chủ doanh nghiệp hỏi.
- "Lịch lắp và quy định 7 ngày" tính lùi từ ngày lắp, có "hôm nay" — rất dễ hiểu.

**Vừa**
- Mô tả khối ghi "bấm Chi tiết để xem các cột thật **trong module**" — chữ "module" bị cấm khi viết cho anh Hùng. Đề xuất "…xem các cột thật của từng phần". File: `components/duAn/chiTiet/DaiGiaiDoan.jsx:30`.
- "Đang ở đâu: Sản xuất 15%" trong khi thẻ SX #10 đã tick xanh cả 5 giai đoạn, thẻ #16 ở bước 1. Con số 15% không khớp hình nào trên trang. Cần ghi rõ 15% tính từ đâu, hoặc tách theo thẻ.
- "Việc tiếp theo: Bản vẽ 2D · Chưa giao · CRM" trong khi dự án đã sang Sản xuất. Việc CRM còn sót lại không nên là "việc tiếp theo".
- Lúc tải, H1 là chữ chung "Chi tiết dự án" rồi mới đổi sang tên — nhảy chữ.

**Nhẹ**
- Cột "Lắp đặt" chỉ có chữ "Chưa bàn giao" → 1/3 khung trống.

#### Tab Điều khiển
Ảnh: `du-an-chi-tiet-dieu-khien-1.jpg`, `-2.jpg`

**Điểm tốt**
- Gom đủ mốc hạn, việc theo thẻ, phát sinh, vật tư, tiền, đề nghị đổi hạn, sổ rủi ro, nhật ký — đúng "bảng điều khiển".

**Nặng**
- **Số tiền bị cắt:** "Doanh thu 45.000.00…", "Còn phải thu 45.000.00…". Số tiền là thứ không được cắt. Ô quá hẹp (3 ô trong 1/3 bề ngang). Đề xuất: cho khối Tiền rộng gấp đôi, hoặc dùng số gọn "45 tr" kèm `title` đủ số. File: `components/duAn/chiTiet/KhoiDieuKhien.jsx:29` (`OSo`), `TabDieuKhien.jsx:87`.

**Vừa**
- Khối Phát sinh ghi "Đang mở: 1", khối ngay dưới ghi "Phát sinh đang mở (0) — Không có phát sinh nào đang chờ ai". Hai số mâu thuẫn. Cần cùng một định nghĩa "đang mở". File: `TabDieuKhien.jsx:67`, `PhatSinhDangMo.jsx:21`.
- Lịch sử đổi hạn ghi "— → 05/12/2026" (gạch từ không). Nên ghi "Đặt hạn 05/12/2026".

**Nhẹ**
- "Đã về 0" tô xanh; tên thẻ trong lưới "5 giai đoạn × từng phần" cắt "Khách …".
- Khối "Mốc hạn" và "Đề nghị đổi hạn" có khoảng trống lớn bên dưới (lưới 2 cột đẩy cao theo khối bên cạnh).

#### Tab Công việc
Ảnh: `du-an-chi-tiet-cong-viec-1.jpg`, `-2.jpg`

**Điểm tốt**
- Gom việc của cả 3 thẻ (CRM, SX #10, SX #16) một chỗ, có "0/12 việc xong".

**Vừa**
- Phát sinh hiện mã thô **"Nguồn: loi_nv"**. Nên là "Lỗi nhân viên".
- Phiếu tên **"Kính có phí"** lại gắn nhãn **"Không phí"**, mô tả "KHÔNG tính khách". Tên và nhãn mâu thuẫn — người đọc không biết có thu tiền khách hay không.
- Dòng việc chỉ có vòng tròn + tên + người; không có hạn, vòng tròn không bấm được. Giữa tên và người là ~1.000px trống.

**Nhẹ**
- Thẻ #16 trống: "Mở thẻ, tab Công việc để thêm" — bắt người dùng rời trang, không có nút mở thẻ.

#### Tab Tiến độ (Gantt)
Ảnh: `du-an-chi-tiet-tien-do-gantt.jpg`, `du-an-chi-tiet-tien-do-2.jpg`

**Điểm tốt**
- Gantt có vạch "Hôm nay", dải "Quy định 7 ngày", chú giải màu — dễ thấy chậm ở đâu.

**Vừa**
- Tên thẻ ở cột trái bị cắt ("#289 [THỬ-CA4] Khách …"), cột trái chỉ ~150px trong khi màn còn rộng.
- Thanh #10 ghi "Xong" nhưng kéo dài tới 10/12, trong khi thẻ ghi "Đã kết thúc 03/12/2026".

**Nhẹ**
- Chữ viết tắt "VC/LĐ" trong mô tả. Thẻ CRM có cột tên "Sản xuất" trùng tên phần Sản xuất → dễ nhầm.

#### Tab Vật tư – Tiền
Ảnh: `du-an-chi-tiet-vat-tu-tien-dang-tai.jpg`, `-1.jpg`, `-2.jpg`

**Điểm tốt**
- "Lãi gộp: Chưa đủ số để tính — chưa có: đặt xưởng, mua hàng…" — nói thẳng, đúng nguyên tắc "không số bịa".
- Bảng đợt thanh toán có số tiền căn phải, ngày dd/mm/yyyy.

**Vừa**
- **"Đã thu 0 đ" tô xanh.** Xanh là "tốt/xong". 0 đ đã thu khi cọc đã quá hạn là tin xấu. File: `components/duAn/chiTiet/TabErp.jsx:90`, `TabDieuKhien.jsx:87`, `tongQuan/KhoiTien.jsx:21`.
- Hạn "Cọc 50%: 04/12/2026" chỉ tô đỏ, không có chữ "quá hạn" (vi phạm "không để màu tự nói").

#### Tab Hồ sơ
Ảnh: `du-an-chi-tiet-ho-so-1.jpg`, `du-an-chi-tiet-ho-so-nhat-ky.jpg`, `du-an-chi-tiet-ho-so-thanh-vien.jpg`

**Điểm tốt**
- "Ghi vào sổ dự án" có 3 loại rõ (Quyết định / Rủi ro / Biên bản họp) và câu "Ghi xong không sửa, không xoá".

**Vừa**
- **Nút "Ghi vào sổ" bị nút chat tròn nổi che một nửa** (góc phải dưới). Đề xuất: chừa lề phải/dưới cho nút nổi ở vùng có nút cuối form.
- Tài liệu trống: "Tải tệp lên ở tab Tài liệu của từng thẻ" — bắt rời trang, không có liên kết sang thẻ.

**Nhẹ**
- Thẻ thành viên chỉ rộng 1/3, 2/3 trống. Nhật ký 15 dòng không nhóm theo ngày.

**Lỗi console:** không.

### 1.3 Quản lý phát sinh — `/du-an/phat-sinh`

Ảnh: `phat-sinh-han.jpg`, `phat-sinh-han-cuon-phai.jpg`, `phat-sinh-theo-the.jpg`, `phat-sinh-trang-thai.jpg`

**Điểm tốt**
- 4 ô số + ô tìm + nút Bộ lọc + 5 kiểu xem (Hạn, Trạng thái, Theo người, Theo thẻ, Lịch) — đúng khuôn mục 4 của quy tắc.
- Thẻ phát sinh có nhãn rõ: phần, loại, "Lỗi NV · Lắp đặt", người làm, "Tạo bởi".

**Vừa**
- **Kiểu Hạn có 7 cột × ~230px → tràn ngang ngay ở 1904px.** Cột "Chưa có hạn" (2 việc, có việc "Đang làm") nằm khuất bên phải, phải cuộn mới thấy. Đề xuất: cột co giãn cho vừa màn (`grid-cols-7` với `minmax`), hoặc đưa "Chưa có hạn" lên đầu.
- **Bấm thẻ không mở phiếu.** Không có cách xem phiếu chi tiết từ trang quản lý (chỉ có nút trạng thái, dời hạn, nhắc). Phải vào từng thẻ SX/LĐ để xem.
- Nút trạng thái "Chờ" trên thẻ: bấm một lần là chuyển sang "Đang làm", không hỏi lại → dễ bấm nhầm.
- Dòng mô tả cạnh H1 đổi theo kiểu xem: "4 việc · 4 thẻ" (Hạn) rồi "26 việc · 20 thẻ" (Trạng thái). Người dùng không hiểu vì sao số đổi.
- Kiểu Trạng thái chỉ 3 cột, chiếm nửa trái; nửa phải trống.

**Nhẹ**
- Ô trống 2 kiểu chữ: "Không có việc" và "Kéo việc vào đây để dời hạn", cả hai `text-[12px] text-slate-400` (dưới mức tương phản 4,5:1, mục 13). File: `pages/QuanLyPhatSinh.jsx:351`.
- Tên người bị cắt "Thử Sản Xuấ".
- Việc "Xong" vẫn ghi "Chưa giao".

**Lỗi console:** không.

### 1.4 Việc theo vai — `/du-an/viec`

Ảnh: `viec-theo-vai-cua-toi.jpg`, `viec-theo-vai-toi-giao.jpg`, `viec-theo-vai-toi-giam-sat.jpg`

**Điểm tốt**
- Câu trống tốt: "Bạn chưa giám sát việc nào đang mở. Người giao việc chọn người giám sát trong hộp việc của thẻ."

**Vừa**
- Dòng việc chỉ có tên, mã thẻ và "Chưa có hạn". Không nút mở thẻ, không nút đánh dấu xong. Không biết bấm vào đâu.
- Số đếm trên tab chỉ hiện sau khi đã bấm vào tab đó ("Của tôi 2", rồi mới thấy "Tôi giao 0"). Nên tải cả 3 số ngay.
- Mỗi tab tải ~10 giây với khung chờ to.

**Nhẹ**
- Tên lệch nhau: menu "Việc theo vai", đường dẫn "Dự án › Việc › Của tôi", tab "Của tôi". Chọn một tên.
- 2/3 màn trống khi có 2 việc.

**Lỗi console:** không.

### 1.5 Hạn — `/du-an/han`

Ảnh: `han-sap-toi.jpg`, `han-de-nghi-doi-han.jpg`, `han-lich-su-loi.jpg`

**Điểm tốt**
- Danh sách hạn có nhãn phần (CRM / Sản xuất), số ngày quá hạn tô đỏ kèm chữ "Quá 12 ngày".
- Tab Đề nghị đổi hạn có câu trống tốt ("Gửi từ thẻ Sản xuất / Lắp đặt (nút Đề nghị đổi hạn…)").

**Nặng**
- **Tab Lịch sử gia hạn: `/api/han/lich-su` trả 500 (2 lần, sau ~20 giây), trang hiện "Lỗi máy chủ" mà vẫn hiện 4 ô "Khách 0 lần · Nội bộ 0 lần · Bên thứ ba 0 lần · Không ghi 0 lần".** Số 0 là sai — đó là "không tải được". File: `pages/DuAnHan.jsx`, `components/duAn/han/LichSuGiaHan.jsx`.

**Vừa**
- Mục **"QUÁ HẠN · 26"** nằm trong tab tên **"Sắp tới"**. Nên đổi tên tab "Hạn cần lo" hoặc tách "Quá hạn" ra tab riêng.
- Cột ngày gãy 2 dòng: "Quá 12 ngày ·" / "25/11/2026".

**Nhẹ**
- Tab Đề nghị đổi hạn không có Bộ lọc trong khi 2 tab kia có.
- Mạng: `/api/han/de-nghi` bị gọi lặp hơn 13 lần trong vài phút (nhiều chỗ cùng hỏi) — tốn tải.

**Lỗi console:** không. Mạng: 500 ở `/api/han/lich-su`.

---

## 2. Sản xuất

### 2.1 Sản xuất — Kanban (`/modules/san_xuat`)

Ảnh: `san-xuat-kanban.jpg`, `san-xuat-kanban-cuon.jpg`

**Điểm tốt**
- Thẻ có nhãn trạng thái rõ ("Chờ tiếp nhận", "Chờ vật tư 2", "Sau ngày lắp"), ngày lắp, người phụ trách.
- Có "Tạo nhanh" ở cột đầu, ô trống "Thả thẻ vào đây".

**Vừa**
- **Hàng số liệu kiểu CRM trên trang xưởng:** "Khách đang chờ · khách nhắn chưa trả lời", "Giá trị đang theo 0 đ · 20 thẻ chưa định giá", "Đã chốt tháng này 0 đ · tỷ lệ chốt 86%". Xưởng không chốt khách, không định giá. Đề xuất: Sản xuất dùng ô riêng (Chờ tiếp nhận, Chờ vật tư, Trễ hạn, Xong tuần này). File: `pages/ModulePage.jsx:616-623`.
- Đầu trang khác hẳn trang Dự án: không `DauTrang`, không đường dẫn; tên + chấm cam + tab kiểu xem cùng dòng. Thanh trên cùng cũng đổi: mất ô chọn công ty, ô tìm đổi thành "Tìm thẻ…". Hai phân hệ cạnh nhau trông như hai sản phẩm.
- Chỉ thấy 4 cột (Tiếp nhận lệnh, Bóc tách, Gia công, Kiểm tra); cột "Hoàn thành – đóng gói" không hiện. ~280px bên phải trống.

**Nhẹ**
- Chữ "NHẬP TAY" và "Chưa định giá" lặp trên mọi thẻ — tốn chỗ, ít thông tin.
- Ngày hạn đỏ "05/12" chỉ có màu, không chữ "quá hạn".

### 2.2 Sản xuất — Tổng quan (`?view=overview`)

Ảnh: `san-xuat-tong-quan-1.jpg`, `-2.jpg`, `-3.jpg`

**Điểm tốt**
- "Thẻ trễ hạn" và "Cần xử lý ngay" xếp trễ lâu nhất lên đầu, có ngày.

**Vừa**
- **14 ô số, nhiều ô lặp ý:** "Trễ hạn 8", "Quá hạn xử lý 8", "Cần xử lý ngay · 8 quá hạn"; "Xong tháng này 6" và "Hoàn thành trong kỳ 6". Gộp còn 4–6 ô.
- Mỗi ô một màu gradient (cam, hồng, tím, chàm, xanh) chỉ để trang trí — quy tắc mục 1 cấm màu trạng thái để trang trí.
- **Bảng Nguồn hiện mã thô `nhap_tay`** và một dòng "Nhập tay / khác" ngay dưới — hai dòng cùng nghĩa. File: `components/module/TongQuan.jsx:18` (bảng `NGUON` thiếu khoá `nhap_tay`).
- Khối "Đang làm theo phân loại" cao ~300px chỉ có 2 dòng; "Hoạt động gần đây" chiếm 1/2 bề ngang, nửa phải trống.

**Nhẹ**
- Cột "Giá trị" ở bảng người phụ trách toàn "—". "Tỉ lệ" và "tỷ lệ" viết hai kiểu.

### 2.3 Sản xuất — Danh sách / Hoạt động / Lịch

Ảnh: `san-xuat-danh-sach.jpg`, `san-xuat-hoat-dong.jpg`, `san-xuat-lich.jpg`

**Điểm tốt**
- Danh sách có nút "Cột" và "Xuất CSV", số căn phải, ngày dd/mm/yyyy.
- Lịch tháng gọn, "+4 thẻ" khi ngày đầy.

**Vừa**
- Kiểu **"Hoạt động"** thật ra là bảng theo hạn (Quá hạn / Hôm nay / 7 ngày tới / Sau đó / Chưa có hạn). Nên đổi tên "Theo hạn". File: `pages/ModulePage.jsx:34`.
- **Kiểu Lịch không có nút** trong dãy Tổng quan / Kanban / Danh sách / Hoạt động; khi mở bằng URL thì không tab nào sáng. Mảng `KIEU` có `lich` nhưng nút bị ẩn.

**Nhẹ**
- Danh sách: cột "Giá trị" trống cả bảng; nhãn "MỚI" màu đỏ (đỏ = lỗi). Kanban theo hạn: ô trống ghi "Trống", Kanban thường ghi "Thả thẻ vào đây".

### 2.4 Thẻ Sản xuất #23 (ngăn chi tiết, 7 tab)

Ảnh: `san-xuat-the-cong-viec.jpg`, `san-xuat-the-phat-sinh-1.jpg`, `-2.jpg`, `-3.jpg`, `san-xuat-the-tai-lieu.jpg`, `san-xuat-the-thanh-vien.jpg`, `san-xuat-the-binh-luan.jpg`, `san-xuat-the-lich-su-ma-tho.png`, `san-xuat-the-quy-trinh-kpi.jpg`

**Điểm tốt**
- Tiến trình 5 bước có ngày; 4 ô "Hạn cột / Xưởng xong / Lấy hàng / Lắp đặt" kèm "còn 5 ngày".
- "Lệnh sản xuất" ở cột trái ghi rõ ai tiếp nhận, lúc nào, đơn bán gốc, "Cọc: Đã thu".

**Nặng**
- **Tab Lịch sử hiện tên cột thô:** "Sửa tiep_nhan_boi, tiep_nhan_luc", "Sửa gio_lap, co_ngay_lap, ngay_xong_kh". Chủ doanh nghiệp không đọc được. File: `components/module/khoi/KhoiBinhLuan.jsx:23` (bảng `TEN_COT` thiếu các cột này) và dòng 158 (rơi về tên cột thô). Đề xuất: thêm tên; cột không có tên thì ghi "thông tin khác", không in mã.

**Vừa**
- **Thanh tab trong thẻ tràn ngang ngay ở 1904px** ("Quy…" bị cắt, phải kéo thanh cuộn). Ngăn chi tiết chỉ rộng ~60% màn. Đề xuất: ở màn ≥1600px cho ngăn rộng hơn, hoặc rút chữ tab.
- **Tab "Phát sinh" trộn 5 khối khác nghĩa:** "Phân công phát sinh", "Hành trình deal", "Phát sinh (1)", "Việc giao chéo", "Lịch hẹn". Hai khối "phát sinh" lại mâu thuẫn: "Chưa có phân công phát sinh nào" và "Phát sinh (1)". Tách "Hành trình deal", "Việc giao chéo", "Lịch hẹn" ra chỗ khác.
- Thẻ trong "Hành trình deal" cắt tên "#305 [THỬ-CA2…" — 4 cột nhét trong ~600px.
- Dòng phát sinh có nút xoá (thùng rác) ngay cạnh, cần chắc chắn có bước xác nhận (không bấm thử).
- Hai thanh cuộn dọc lồng nhau (cột Thông tin và cả ngăn).

**Nhẹ**
- Bình luận trống dùng emoji 👋 — quy tắc mục 14 cấm emoji. File: `KhoiBinhLuan.jsx:692`.
- Tab "Quy trình & KPI" không có KPI nào, chỉ quy trình. "Không gian chung" là chữ kỹ thuật.
- Đoạn giải thích ở tab Thành viên dài 3 dòng chữ nhỏ.

### 2.5 Kế hoạch sản xuất — `/modules/san_xuat/ke-hoach`

Ảnh: `san-xuat-ke-hoach-1.jpg`, `san-xuat-ke-hoach-2.jpg`

**Điểm tốt**
- Dùng hết bề ngang: cột "Chưa xếp lịch" + 2 tuần × 7 ngày, nhãn "Chờ tiếp nhận" / "Trễ hạn cột" / "Xong", hướng dẫn kéo thả ở chân trang.

**Vừa**
- Cột ngày ~140px → tên thẻ gãy 3 dòng, "Hoàn thành – …" bị cắt.

**Nhẹ**
- Ô "Sức làm — đơn / ngày" trống, không nói để làm gì. Chữ "Trễ hạn cột" khó hiểu với chủ doanh nghiệp.
- Trang này có `DauTrang` + đường dẫn, trang Kanban Sản xuất thì không.

### 2.6 Cài đặt Sản xuất — `/modules/san_xuat/settings` (10 tab)

Ảnh: `san-xuat-cai-dat-pipeline.jpg`, `-5-giai-doan.jpg`, `-han-xu-ly.jpg`, `-nguoi-mac-dinh.jpg`, `-truong.jpg`, `-nhan.jpg`, `-kpi.jpg`, `-phat-sinh.jpg`, `-ban-giao.jpg`, `-thanh-vien.jpg`

**Điểm tốt**
- Mỗi tab có tiêu đề + một câu giải thích; nút Lưu ở chân, căn phải.

**Vừa**
- **Chữ CRM lọt sang xưởng:** KPI có nút "Chuyển Deal", "Thành khách", "Chốt", "Thua / huỷ"; Hạn xử lý gắn nhãn "Huỷ / thua"; Trường ghi "(loại lead, người giới thiệu…)"; Bàn giao ghi "Deal sang". File: `components/module/kpi/kpi.js:6`, `components/luong/mau.js:39` (`LOAI_BUOC.huy`).
- Chữ tiếng Anh "Pipeline", "Sao chép pipeline", "Pipeline riêng". Đề xuất "Quy trình cột".
- Tab Phát sinh hướng dẫn gõ lệnh "/task Tên loại: nội dung" — cú pháp lập trình, chủ doanh nghiệp không dùng.
- Hạn xử lý: tên giai đoạn ở mép trái, ô nhập ở mép phải, cách nhau ~1.300px — mắt phải đi xa. Nên gom gọn trong khung ~800px.

**Nhẹ**
- Nút "Lưu nhãn", "Lưu thành viên" luôn sáng dù chưa đổi gì. Ô "Phân loại" kéo dài ~1.000px. Tab Thành viên dự án không có câu trống.

### 2.7 Bộ lọc và nút "?" (trang Kanban Sản xuất)

Ảnh: `san-xuat-bo-loc.jpg`, `san-xuat-nut-hoi.jpg`, `san-xuat-huong-dan.jpg`

**Điểm tốt**
- Bộ lọc đúng `HopLoc`: một nút, hộp nổi kéo được (có tay nắm), không che kín trang, tab Phạm vi / Trạng thái / Thẻ / Nguồn / Ngày tạo, nút "Xoá bộ lọc" + "Xong", Esc đóng được.
- Ngăn hướng dẫn có ô tìm và ~15 mục việc cụ thể ("Xưởng / đội lắp xin Sale dời ngày lắp"…).

**Vừa**
- Menu "?" ghi phím tắt "/ — Tìm nhân viên", nhưng ở trang này ô tìm là "Tìm thẻ theo tên, SĐT, #số". File: `layouts/AppLayout.jsx:82`.

**Nhẹ**
- Trong bộ lọc có ô "Công ty" — trùng vai với ô chọn công ty ở thanh trên (ở trang này thanh trên lại không có ô đó).
- Mô tả ngăn hướng dẫn chung chung: "Bảng Kanban / danh sách / hoạt động của một phần (CRM, sản xuất, lắp đặt…)". Nút chat tròn đè lên nội dung ngăn.

**Lỗi console (cả mục 2):** không.

---

## 3. Lắp đặt – Vận chuyển

### 3.1 Kanban / Tổng quan / Danh sách / Hoạt động / Lịch (`/modules/ldvc`)

Ảnh: `ldvc-kanban.jpg`, `ldvc-tong-quan-1.jpg`, `ldvc-tong-quan-2.jpg`, `ldvc-danh-sach.jpg`, `ldvc-hoat-dong.jpg`, `ldvc-lich.jpg`

**Điểm tốt**
- Thẻ có "Giao 19/12/2026 · Lắp 19/12/2026", thanh % việc, và "TĐ đang xem" (biết ai đang mở thẻ).
- "Cần xử lý ngay" trống có câu "Không có thẻ quá hạn. Việc đang theo đúng hạn."

**Vừa**
- **Tên phân hệ bị cắt ở thanh bên:** "Lắp đặt – Vận chuy…", "Cài đặt Lắp đặt – Vận chuy…". Thanh bên 217px. Đề xuất: cho xuống dòng hoặc dùng tên ngắn "Lắp đặt".
- **Kiểu Lịch đặt thẻ ở ngày hạn (18/12) chứ không ở ngày lắp (19/12).** Đội lắp nhìn lịch sẽ hiểu sai ngày đi lắp.
- Cùng các lỗi của Sản xuất: hàng số kiểu CRM ("Giá trị đang theo", "Đã chốt tháng này"), Tổng quan lặp ô, "Hoạt động" là bảng theo hạn, kiểu Lịch không có nút.

**Nhẹ**
- 4 cột Kanban, ~290px bên phải trống. Bảng Nguồn "Nhập tay / khác".

### 3.2 Thẻ Lắp đặt #1 (ngăn chi tiết, 7 tab)

Ảnh: `ldvc-the-cong-viec.jpg`, `ldvc-the-phat-sinh-phieu.jpg`, `ldvc-the-lich-su.jpg`, `ldvc-the-quy-trinh.jpg`

**Điểm tốt**
- Tab Công việc tốt hơn thẻ SX: "Việc (2/3)", thanh 67%, tab con Giai đoạn / Theo hạn / Theo người / Lịch tháng, nút "Xong hết" từng nhóm.
- Phiếu phát sinh liên vai: lọc Tất cả / CRM / Xưởng / Lắp đặt, mỗi dòng có trạng thái, loại, "Lỗi NV · Lắp đặt", hạn, người chính.

**Vừa**
- Lịch sử hiện "Sửa ngay_giao", "Sửa gio_giao, ngay_giao" (cùng lỗi `TEN_COT` ở `KhoiBinhLuan.jsx:23`).
- Thanh tab vẫn tràn ngang như thẻ SX.

**Nhẹ**
- Viết tắt "Phí VC – LĐ". Mô tả có "Khách: [. K. c. sai" (dữ liệu thử lỗi, không phải lỗi giao diện).

### 3.3 Lịch lắp tuần — `/modules/ldvc/lich-lap`

Ảnh: `ldvc-lich-lap-tuan-nay.jpg`, `ldvc-lich-lap-tuan-sau.jpg`

**Điểm tốt**
- Thẻ có nhãn "Giao" / "Lắp", địa chỉ, người; có "Xuất CSV" và chọn người.

**Vừa**
- Tuần 07–13/12: cả 7 ngày "Không có lịch", "0 lượt giao / lắp". Nhưng trang Dự án ghi nhiều dự án "Lắp 09/12, 10/12, 12/12, 13/12". Chủ doanh nghiệp thấy mâu thuẫn. Câu trống nên nói lý do: "Chưa có đơn nào bàn giao sang Lắp đặt trong tuần này".
- Lưới 4 + 3 ô (Thứ Hai–Năm trên, Thứ Sáu–Chủ nhật dưới) thay vì một dải 7 ngày → khó so sánh ngày. File: `pages/LichLapTuan.jsx:70` (`xl:grid-cols-4`).

**Nhẹ**
- "Không có lịch" `text-[12px] text-slate-400` — tương phản thấp. File: `pages/LichLapTuan.jsx:90`.

### 3.4 Bảng điều phối đội — `/modules/ldvc/dieu-phoi`

Ảnh: `ldvc-dieu-phoi-doi.jpg`

**Nặng**
- **Bảng chỉ có một hàng "Chưa giao đội", không đội nào, không câu trống, không chỉ chỗ tạo đội.** Cài đặt Lắp đặt cũng không có tab đội lắp. Người dùng bị kẹt. Đề xuất: câu trống "Chưa có đội lắp. Thêm đội ở …" + nút. File: `pages/DieuPhoiLap.jsx:110`.

**Nhẹ**
- Menu ghi "Bảng điều phối đội", H1 ghi "Bảng điều phối đội lắp".

### 3.5 Cài đặt Lắp đặt — `/modules/ldvc/settings` (9 tab)

Ảnh: `ldvc-cai-dat-pipeline.jpg`, `ldvc-cai-dat-giai-doan.jpg`, `-5-giai-doan.jpg`, `-han-xu-ly.jpg`, `-nguoi-mac-dinh.jpg`, `-truong.jpg`, `-nhan.jpg`, `-kpi.jpg`, `-phat-sinh.jpg`, `-ban-giao.jpg`

**Điểm tốt**
- Danh sách giai đoạn có nhãn Bắt đầu / Hoàn thành / Huỷ, cùng khuôn với Sản xuất.

**Vừa**
- Gợi ý tin mẫu "Đã nhận deal / Đang lên bảng vẽ" — chữ CRM, không hợp đội lắp.
- Các lỗi chung với Cài đặt Sản xuất: "Huỷ / thua", KPI "Chuyển Deal / Thành khách", "Pipeline", "Deal sang".

**Nhẹ**
- Không có tab "Thành viên dự án" như Sản xuất → hai trang cài đặt cùng khuôn nhưng khác tab, không giải thích.

**Lỗi console (cả mục 3):** không.

---

## 4. Thu mua – Kho

### 4.1 Mua hàng — `/mua-hang` (Yêu cầu chờ mua, Đơn mua, Nhà cung cấp)

Ảnh: `mua-hang-yeu-cau-cho-mua.jpg`, `mua-hang-don-mua.jpg`, `mua-hang-nha-cung-cap.jpg`

**Điểm tốt**
- Bảng yêu cầu có vật tư, số lượng + đơn vị (tấm, cái, md, cây), ngày cần theo ngày lắp, liên kết về thẻ, người yêu cầu.
- Hướng dẫn một câu "Chọn yêu cầu (cùng nhà cung cấp) rồi lập đơn mua"; nút "Lập đơn mua" mờ khi chưa chọn.

**Vừa**
- **Thanh cuộn lạ (▲ ● ▼) ngay cạnh hàng tab**, góc phải. Hàng tab bị tràn dọc nên trình duyệt vẽ thanh cuộn. Cũng có ở trang Kho.
- Không có ô tìm kiếm, không bộ lọc (theo thẻ, theo người, theo ngày cần) — khi yêu cầu nhiều sẽ khó dùng.

**Nhẹ**
- Ô trống "Chưa có đơn mua." / "Chưa có nhà cung cấp." không nói bước tiếp (vd "Chọn yêu cầu ở tab Yêu cầu chờ mua rồi bấm Lập đơn mua").
- Tổng quan dự án ghi "Chờ mua 5 yêu cầu", trang này có 8 dòng — cần kiểm cách đếm.

### 4.2 Kho — `/kho` (Tồn kho, Chờ nhận hàng, Sổ kho, Kho)

Ảnh: `kho-ton-kho.jpg`, `kho-cho-nhan-hang.jpg`, `kho-so-kho.jpg`, `kho-danh-sach-kho.jpg`

**Điểm tốt**
- Thông báo vàng nói rõ: "Công ty chưa có kho — sang tab Kho để thêm (cần quyền kiểm kê / quản lý kho)". Câu trống "Kho trống — hàng vào kho khi nhận hàng đơn mua."

**Vừa**
- Thanh cuộn lạ cạnh hàng tab (như Mua hàng).

**Nhẹ**
- Tab "Kho" trong trang "Kho" — đổi thành "Danh sách kho". Tab này trống chỉ ghi "Chưa có kho." trong khi nút "Thêm kho" là nút phụ ở góc.

**Lỗi console (cả mục 4):** không.

---

## 5 việc nên sửa trước nhất

1. **Lỗi tải không được trông như "không có gì".** Khi API lỗi: ẩn số 0 và câu "chưa có", chỉ hiện lỗi dễ hiểu + nút "Tải lại". Kiểm lời gọi lỗi về sau ghi đè lời thành công. Chỗ: `DuAnTongQuan.jsx`, `useTongQuanErp.js`, `LichSuGiaHan.jsx`. Song song: xem log máy chủ cho 500 ở `/api/du-an-erp`, `/api/theo-doi-module/du-an*`, `/api/han/lich-su`.
2. **Bỏ mã thô khỏi giao diện.** Thêm tên cột vào `TEN_COT` (`KhoiBinhLuan.jsx:23`: `tiep_nhan_boi`, `tiep_nhan_luc`, `gio_lap`, `co_ngay_lap`, `ngay_xong_kh`, `ngay_giao`, `gio_giao`), cột lạ ghi "thông tin khác". Dịch `loi_nv`, `nhap_tay` (`TongQuan.jsx:18`). Bỏ chữ "module" (`DaiGiaiDoan.jsx:30`).
3. **Tách chữ CRM khỏi Sản xuất và Lắp đặt.** Hàng số liệu riêng cho xưởng / đội lắp (`ModulePage.jsx:616-623`); KPI, "Huỷ / thua", "loại lead", "Deal sang", tin mẫu "Đã nhận deal" theo từng phần (`kpi.js`, `mau.js:39`).
4. **Dùng đúng màn rộng.** Bảng Hạn ở Quản lý phát sinh co cột cho vừa 1904px và đưa "Chưa có hạn" lên đầu; thanh tab trong thẻ không tràn; số tiền không bị cắt (`OSo` ở `KhoiDieuKhien.jsx:29`); bỏ thanh cuộn lạ ở hàng tab Mua hàng / Kho.
5. **Lắp đặt cho người dùng thật.** Bảng điều phối đội có câu trống + chỗ tạo đội; Lịch lắp tuần là dải 7 ngày và nói vì sao trống; kiểu Lịch đặt thẻ theo ngày lắp, không theo hạn.
