# 36 — Danh sách nhiệm vụ: trục chính dự án và công cụ điều khiển của PM

Lập 15/12/2026 theo lời pkmax-bit giao trong ngày. **Trạng thái: [đề xuất]**, chưa ai duyệt. Đây là danh sách việc, chưa phải đặc tả.
Phần Dự án thay đổi cách chạy nên trước khi viết mã cần đặc tả 6 mục được anh Hùng duyệt (`CLAUDE.md` 2.1).
Bản vẽ thử đi kèm: `design/prototype-truc-chinh-du-an.html` (dữ liệu mẫu).

Cột "Tình trạng": **Xong bản thử** = đã có trong bản vẽ thử, chưa có trong phần mềm · **Chưa làm** · **Cần kiểm** = phần mềm có thể đã có một phần, chưa đối chiếu.

## A. Trục chính của dự án

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| A1 | Trục chính 10 chặng: Cọc (CRM) → Thiết kế → Đàm phán → Hợp đồng → Chốt bản vẽ với khách → Sản xuất → Chờ giao → Đang lắp → Chờ thu tiền → Hoàn thành | Trang dự án hiện đúng 10 chặng, thay 7 chặng hiện tại (`frontend/src/lib/duAn.js` CHANG7) | **Một phần (15/12):** dải ở Tổng quan dự án đã theo 10 chặng (598). Chặng 1–4 lấy từ cột CRM gắn cờ "Chặng trục chính" (Cài đặt CRM › 5 giai đoạn; Phúc Đạt đã nối trên dev). Tên chặng cũ đổi: Chờ bàn giao → Chốt bản vẽ, Giao, lắp → Đang lắp, Xong → Hoàn thành. Trang một dự án có dòng thời gian 10 chặng (602); % hoàn thành vẫn theo trọng số 7 chặng (chờ C3). **16/12:** pipeline Mặc định gắn Thiết kế – báo giá → Thiết kế, Chốt hợp đồng → Hợp đồng (pipeline chép ra mang theo, 599); 3 pipeline Vạn Phú Thành để công ty tự gắn (thứ tự báo giá trước cọc, khác trục) |
| A2 | Mỗi chặng có điều kiện để qua | Có bảng điều kiện từng chặng được anh chốt; thiếu điều kiện thì không qua chặng (chặn ở SQL) | **Đề xuất (16/12):** mục A2 bên dưới — bảng 10 chặng, ba mức Chặn / Nhắc / Công ty tự bật, đối chiếu cổng đang có; 3 câu chờ anh chốt. **Đợt 1 xong (608, 16/12):** trục chính hiện "Để qua chặng … còn thiếu", chỉ nhắc, chưa chặn |
| A3 | Chặng Thiết kế cho tuỳ chỉnh hạn theo từng dự án | Đổi hạn thiết kế phải ghi lý do; hạn gốc lắp không đổi | **Đã có sẵn (kiểm 16/12):** khi deal ở cột Thiết kế, hạn thẻ chính là hạn thiết kế của dự án đó; đổi hạn bắt buộc lý do + bên gây trễ ở SQL (405, 549), ngày lắp (hạn gốc) không đổi. Gia hạn từ trang dự án: thanh điều khiển nhanh → Gia hạn deal, hoặc kéo thẻ ở trang Hạn |
| A4 | Đổi "Kế toán" thành "Công nợ (thu tiền)" trong quy trình | Mọi chỗ trên trục và trang dự án ghi "Công nợ (thu tiền)" | **Xong (15/12)** trong phần mềm: tên phần ở `TEN_PHAN` (dải, nhãn "Đang ở"). Menu và trang Kế toán riêng giữ tên "Kế toán" |
| A5 | Cờ chặng đi theo khi "Sao chép pipeline" | Pipeline chép ra giữ cờ 5 giai đoạn và cờ chặng trục chính | **Xong (15/12)**, migration 599, có test |

## B. Bốn luồng chạy song song

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| B1 | Trình bày 4 luồng dưới trục chính: Hứa (CRM) · Thực hiện hứa (ERP) · Tài chính / Công nợ · Mua hàng | Mỗi chặng thấy việc của từng luồng | **Xong (15/12, 602)** trên trang một dự án: lưới 10 chặng × 4 luồng; việc CRM xếp theo cột gắn chặng, việc phát sinh Kế toán vào luồng Công nợ, vật tư vào Mua hàng. Việc ở cột chưa gắn chặng xếp vào chặng đang làm |
| B2 | Cọc thì sinh việc cho tài chính | Ghi nhận cọc → tự có việc cho kế toán (tên việc chờ chốt) | **Xong (16/12, 604):** deal vào chặng Cọc → một việc "Xác nhận phiếu thu cọc" cho người chốt tiền của công ty deal — **ưu tiên người có vai Kế toán (605)** — (không giao Sale, không trùng, có báo tin). Chưa làm: danh sách khoản thu thiếu mã giao dịch — QLCV-2 chưa có trường mã giao dịch, sổ thu chỉ ghi thêm |
| B3 | Đàm phán, hợp đồng thì sinh việc cho kế toán | Tới hai chặng này → tự có việc (soát giá, lịch thanh toán, hoá đơn) | **Chốt 16/12:** bỏ soát giá ở Đàm phán; Hợp đồng chỉ "Lập lịch thanh toán + đánh dấu đợt trước giao", khai bằng bộ việc mẫu của cột (công ty tự khai), không viết mã |
| B4 | Lắp đặt (giao nhận) thì sinh việc cho kế toán | Giao nhận xong → tự có việc hoá đơn đợt cuối, thu phát sinh | **Xong (16/12, 604):** thẻ Lắp đặt kết thúc thắng mà deal còn phải thu → một việc "Lập hoá đơn đợt cuối / chốt công nợ" trên deal cho người chốt tiền; đã thu đủ thì không sinh. Giữ việc thu phát sinh của 538, không sinh trùng |
| B5 | Luồng Mua hàng: bắt đầu từ chặng nào, sinh việc gì | Có luật được chốt | **Chốt 16/12:** giữ như hiện có — bắt đầu ở Sản xuất (yêu cầu vật tư khi bàn giao xưởng), mua sớm ở Chốt bản vẽ có lý do; không sinh việc riêng |
| B6 | Bám kiến trúc QLCV1 cho B2–B4 | Đối chiếu với mã QLCV1 (checklist kế toán, cổng giao hàng), ghi chỗ giữ và chỗ sửa | **Xong (16/12):** mục B6 bên dưới — QLCV1 không tự sinh việc kế toán; có đề xuất cho B2–B5, chờ chốt |

## C. Trình bày tiến trình dự án

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| C1 | Tách nhỏ phần Dự án thành từng phần riêng | Trang dự án chia khối rõ: Tổng quan · Trục chính · 4 luồng · Chi tiết chặng | **Một phần (15/12):** trang dự án có Tình trạng · Thông tin dự án · Trục chính × 4 luồng (cột đầu mỗi luồng là nút điều khiển: Nhắc, Đề nghị đổi hạn, Xếp lại lệnh, sang tab Tiền / Vật tư). Còn: Chi tiết chặng (điều kiện qua chặng, chờ chốt) |
| C2 | Khối Tổng quan | Thấy: đang ở chặng nào, điều kiện còn thiếu, công nợ | Xong bản thử |
| C3 | Tiến độ dự án và số lượng | Thấy % tiến độ và số việc xong / tổng, chia theo luồng | **Xong (16/12):** chốt theo số chặng — mỗi chặng đã qua trên trục 10 chặng là 10% (chốt bản vẽ 40%, sản xuất 50%, chờ giao 60%, đang lắp 70%, chờ thu tiền 80%, hoàn thành 100%); danh sách dự án và trang một dự án cùng một cách tính (`phanTramHoanThanh` trong `frontend/src/lib/duAn.js`) |
| C4 | Ẩn / hiện phần trình bày | Bật tắt từng luồng; chỉ xem chặng đang làm và kế tiếp; ẩn việc đã xong | **Xong (15/12, 602)** trên trang một dự án |

## D. Công cụ điều khiển của PM

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| D1 | PM sắp xếp lại lệnh sản xuất khi khách cần đổi thời gian lấy hàng | PM đổi ngày lấy hàng của một đơn → thấy các lệnh xưởng bị ảnh hưởng → xếp lại thứ tự / ngày của lệnh → xưởng và đội lắp được báo, có ghi lý do | **Một phần (15/12).** pkmax-bit chốt "PM đề nghị, xưởng duyệt". Đã làm (600): nút "Đề nghị xếp lại lệnh" ở hàng Sản xuất của trang dự án → xưởng duyệt ở chuông → ngày xưởng xong đổi qua hàm cũ với quyền của xưởng, lý do vào nhật ký, hai bên được báo; có test chéo công ty. Đã làm (601): bấm một ngày trong lịch Kế hoạch thì thấy các đơn cùng ngày (đơn mình xem được có tên, còn lại chỉ là số); tin báo quản lý gọi đúng tên "xếp lại ngày xong". Đã làm (603): xưởng đổi ngày xong đã xếp (kéo lệnh ở Kế hoạch sản xuất hoặc sửa trên thẻ) phải ghi lý do — vào nhật ký, Sale giữ đơn được báo; hàm cũ thu quyền gọi thẳng. **D1 xong phần phần mềm** |
| D2 | Đủ công cụ để PM điều khiển mọi hoạt động của các phần phía dưới (Sản xuất, Lắp đặt, Mua hàng, Công nợ) | Từ trang dự án, PM làm được: xem ai đang giữ, nhắc, đổi hạn, đổi người, xếp lại lệnh, mở phát sinh, xem vật tư và tiền; không phải sang từng phần | **Đã kiểm (D3):** 13/13 thao tác đủ (P4 601; P5 600; P7, P8 qua nút Điều khiển 16/12; P9–P11 qua trục chính và thanh điều khiển 16/12). **15/12:** mỗi thẻ (CRM, Sản xuất, Lắp đặt) trên trang dự án có nút "Điều khiển" mở ngăn chi tiết thẻ ngay tại trang (dùng lại ChiTietBanGhi) — đủ mọi nút của thẻ: chuyển cột, đổi phụ trách, tiếp nhận, việc, phát sinh, vật tư, chứng từ, tài liệu, thành viên, bình luận. Chỉ mở được thẻ mình có quyền (thẻ công ty khác chỉ tóm tắt). Khối Thông tin dự án thêm SĐT, khu vực, ưu tiên, giá trị (theo quyền), địa chỉ lắp, số đo, mã màu, mô tả |
| D3 | Lập bảng "PM cần làm gì × đã có / còn thiếu" | Có bảng đối chiếu từng thao tác với màn hình hiện tại | **Xong (15/12)**: mục D3 bên dưới |

### D3. PM cần làm gì × phần mềm đã có gì (đọc mã nhánh `viec/pkmax-bit`, 15/12)

PM ở đây là người giữ deal (Sale), đứng ở trang một dự án (`/projects/:deal`). Cột "Đường đi hiện tại" là chỗ bấm thật; "Nguồn" là file hoặc hàm quyết định.

| # | PM cần làm | Đường đi hiện tại | Đánh giá | Nguồn |
|---|---|---|---|---|
| P1 | Biết đơn đang ở đâu, ai giữ, có trễ không | Đầu trang dự án: 4 ô Đang ở đâu · Việc tiếp theo · Ai đang giữ · Có trễ không; tab Điều khiển; tab Tiến độ (Gantt) | **Đủ** | `TinhTrang.jsx`, `TabDieuKhien.jsx`, `GanttDuAn.jsx` |
| P2 | Nhắc người đang giữ thẻ xưởng / lắp | Nút Nhắc dưới từng thẻ ở dải giai đoạn và ở Cần xử lý hôm nay | **Đủ** | `HopNhac.jsx`, 404 |
| P3 | Đổi ngày lắp, ngày lấy hàng khi khách xin dời | Thao tác → Kế hoạch SX & VC/LĐ: chọn ngày trên lịch, bấm Lưu kế hoạch. Đổi lịch đã hẹn phải ghi lý do; xưởng, Sale, đội lắp được báo; hạn xưởng tính lại | **Đủ** cho một đơn | `HopKeHoachSx.jsx`, 270–280 |
| P4 | Thấy đổi ngày này đụng lệnh nào khác của xưởng | Lịch tháng trong hộp Kế hoạch ghi số đơn lắp / giao / đội mỗi ngày | **Đủ (601, 15/12):** bấm ngày → danh sách đơn cùng ngày (tên chỉ với deal mình xem được, còn lại là số "đơn khác"). Chưa cảnh báo vượt sức làm | `HopKeHoachSx.jsx`, `dat_suc_lam` 272 |
| P5 | Xếp lại thứ tự / ngày xong của lệnh xưởng | Trang Kế hoạch sản xuất, kéo lệnh sang ngày. **Từ 600:** PM bấm "Đề nghị xếp lại lệnh" ở hàng Sản xuất, xưởng duyệt | **Đủ qua đề nghị (600).** Trước 600 thì **thiếu với PM:** `dat_ngay_xong_kh` đòi quyền sửa thẻ Sản xuất, thẻ đó thuộc công ty xưởng nên Sale thường không có. Đổi ngày xong không ghi lý do, không báo ai | `272_ke_hoach_xuong.sql` |
| P6 | Đề nghị xưởng / đội lắp đổi hạn | Dải giai đoạn → Đề nghị đổi hạn; bên kia duyệt hoặc từ chối; tab Hạn có lịch sử gia hạn | **Đủ** | `DeNghiDoiHan.jsx`, 415–417 |
| P7 | Đổi người phụ trách thẻ xưởng / lắp | Không có trên trang dự án; phải "Mở thẻ" sang phần kia, và cần quyền thành viên ở công ty đó | **Đủ (16/12) qua nút Điều khiển** (mở ngăn thẻ tại trang, đổi phụ trách nếu có quyền ở công ty đó); trước đó: **Thiếu** (có thể là cố ý: công ty riêng) | `DaiGiaiDoan.jsx` |
| P8 | Chuyển cột thẻ xưởng / lắp | Tab Tiến độ chỉ có "Mở thẻ để chuyển cột" | **Đủ (16/12) qua nút Điều khiển** (chuyển cột trong ngăn thẻ, nếu có quyền); trước đó: **Thiếu** trên trang dự án (đúng ý: việc của xưởng / đội lắp) | `TabTienDo.jsx` |
| P9 | Giao việc | Thao tác → Giao việc trên deal. Việc trên thẻ xưởng / lắp phải mở thẻ | **Đủ (16/12):** việc trên thẻ xưởng / lắp — bấm đoạn trên trục chính, nút mở thẻ đi thẳng tới việc đó (nhóm tự mở, chi tiết mở sẵn: giao người, hạn, form) | `ThaoTacDuAn.jsx`, `LuoiTrucChinh.jsx`, `KhoiViec.jsx` |
| P10 | Mở phát sinh | Tab Công việc dẫn sang Dự án → Quản lý phát sinh → Tạo phát sinh; hoặc tab Phát sinh trên thẻ | **Đủ (16/12) không rời trang:** nút "Ghi phát sinh" ở thanh điều khiển nhanh mở ngăn thẻ CRM ở tab Phát sinh | `TabCongViec.jsx`, `QuanLyPhatSinh` |
| P11 | Xem vật tư và trạng thái mua | Tab Vật tư – Tiền, theo từng thẻ Sản xuất mở được; thẻ không đủ quyền ghi rõ | **Đủ (16/12):** nút "Yêu cầu vật tư" ở thanh điều khiển nhanh mở thẻ Sản xuất, bật sẵn ô nhập ở khối Vật tư cần mua; vật tư trên trục chính có nút mở thẻ và sang Mua hàng (607) | `TabErp.jsx`, 264 |
| P12 | Xem tiền, công nợ của đơn | Tab Vật tư – Tiền khối Tiền (chỉ người có "xem giá trị tiền"); ghi khoản thu ở Chứng từ | **Đủ** | 286, 561 |
| P13 | Gia hạn / đặt hạn deal | Thao tác → Gia hạn deal | **Đủ** | `ThaoTacDuAn.jsx` |

**Thiếu chính, xếp theo mức gấp:**

1. **P5 + P4 (chính là D1):** PM không xếp lại được lệnh xưởng, và không thấy đơn nào bị ảnh hưởng khi dời ngày. Hai cách làm, cần chốt (câu D1 bên dưới):
   - *PM đề nghị, xưởng duyệt*: thêm "Đề nghị xếp lại lệnh" giống Đề nghị đổi hạn (415); xưởng bấm duyệt thì `dat_ngay_xong_kh` chạy. Giữ đúng ranh giới công ty.
   - *PM tự xếp*: cho người có quyền chốt deal gọi `dat_ngay_xong_kh` trên thẻ xưởng của đơn mình. Nhanh hơn nhưng là nới quyền giữa hai công ty, phải có test chéo công ty.
   - Cả hai cách đều nên thêm: ghi lý do và báo xưởng khi đổi ngày xong (hiện chưa có), và trong hộp Kế hoạch bấm vào một ngày thì liệt kê các đơn của ngày đó.
2. **P7, P8, P9:** thao tác trên thẻ của phần khác đều phải "Mở thẻ". Đề xuất giữ nguyên (mỗi công ty tự điều thẻ của mình), chỉ thêm nút Nhắc / Đề nghị như P2, P6.
3. **P10:** cho tạo phát sinh ngay trong trang dự án (nút ở tab Công việc), không phải sang trang khác.

### D4. Câu hỏi quản lý: trang dự án điều khiển mọi phần tham gia (16/12) [đề xuất, chờ chốt]

**Đích:** người quản lý đứng ở **một** trang dự án (`/projects/:deal`), làm được mọi việc của các phần tham gia đơn, không phải mở trang khác.
Đã có (D3): 13/13 thao tác của Sale. Nhưng nhiều thao tác phải **mở ngăn thẻ** (nút Điều khiển), và vài phần **chưa có lối nào** từ trang dự án.

Ký hiệu cột "Bây giờ": **Có** = bấm ngay trên trang · **Ngăn** = mở ngăn thẻ tại trang (ChiTietBanGhi) · **Chưa** = phải sang trang khác.
Mỗi câu ghi sẵn phương án đề xuất (in nghiêng), người có quyền chọn hoặc sửa.

#### Câu chung — **đã chốt theo đề xuất [pkmax-bit 16/12]**

| # | Câu hỏi | Phương án | Đề xuất |
|---|---|---|---|
| Q0.1 | "Người quản lý" của trang dự án là ai? | (a) Sale giữ deal · (b) thêm trưởng phòng / giám đốc công ty bán · (c) cả quản lý xưởng, đội lắp, kế toán, mỗi người thấy phần của mình | *(c): một trang, mỗi vai thấy đúng nút của mình; máy chủ vẫn kiểm quyền từng nút* |
| Q0.2 | Với thẻ của **công ty khác** (xưởng, đội lắp), người quản lý được **làm thẳng** hay chỉ **đề nghị**? | (a) làm thẳng khi có quyền ở công ty đó (như nay) · (b) chỉ đề nghị rồi bên kia duyệt (như D1) · (c) làm thẳng việc nhỏ (nhắc, giao việc), đề nghị việc đổi ngày, đổi người | *(c); đổi ranh giới công ty là câu về quyền, phải anh Hùng chốt* |
| Q0.3 | Làm ngay trên trang hay mở ngăn thẻ? | (a) mọi nút nằm thẳng trên trang · (b) nút hay dùng trên thanh điều khiển, còn lại mở ngăn thẻ (như nay) | *(b); một màn ≤ 400 dòng, nhồi hết nút lên một trang sẽ rối* |
| Q0.4 | Việc nào cần **duyệt hai bước** (người làm khác người duyệt)? | đổi ngày lắp đã hẹn · đổi giá / chiết khấu · cho qua chặng thiếu điều kiện (A2) · huỷ đơn · trả tiền / hoàn tiền | *cả năm; tiền và cho qua chặng theo người có quyền chốt (A2 câu 3)* |

**Cách hiểu khi làm (16/12):**
- Q0.1: một trang cho mọi vai; nút nào người xem không dùng được thì ẩn, máy chủ vẫn kiểm từng nút. Không thêm quyền mới.
- Q0.2: "làm thẳng" chỉ khi người bấm **đã có quyền** ở công ty kia (như nay). Không cấp thêm quyền chéo công ty, nên không phải nới quyền và không cần trình anh Hùng. Đổi ngày, đổi người trên thẻ công ty khác đi đường đề nghị → bên kia duyệt (như 600, 415). Đổi người chưa có đường đề nghị: việc mới.
- Q0.3: giữ thanh điều khiển nhanh + ngăn thẻ; thêm nút vào thanh chỉ khi dùng nhiều.
- Q0.4: năm việc duyệt hai bước. Đã có: cho qua cổng giao (500), nghiệm thu có lỗi (495). Còn thiếu: đổi ngày lắp đã hẹn (nay chỉ bắt lý do + báo), đổi giá sau hợp đồng, huỷ đơn, hoàn tiền; cho qua chặng chờ A2.

#### 1. Bán hàng (thẻ CRM: lead → deal → khách)

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q1.1 | Chuyển chặng deal (Cọc → … → Hợp đồng) | Ngăn | Có cần nút "Sang chặng tiếp" ngay trên trục chính (kèm "còn thiếu gì" của A2)? *Đề xuất: có, sau khi A2 đợt 1 xong* |
| Q1.2 | Đổi giá trị deal, hàng hoá, chiết khấu | Ngăn | Ai được đổi sau khi đã có hợp đồng? Đổi có cần lý do và báo kế toán? *Đề xuất: người có quyền chốt; bắt lý do; báo người xem tiền* |
| Q1.3 | Nhắn khách (Zalo, Messenger) | Ngăn (khối hội thoại trên thẻ CRM) | Có đưa khung chat khách lên trang dự án? AI chỉ soạn nháp, người bấm gửi (CLAUDE.md 2.8). *Đề xuất: nút "Nhắn khách" mở ngăn thẻ ở khối hội thoại* |
| Q1.4 | Đổi người giữ deal, chuyển deal sang công ty khác | Ngăn / Chưa | Đổi người giữ deal khi Sale nghỉ: ai được làm, có cần báo xưởng và đội lắp? *Đề xuất: trưởng phòng; báo người đang giữ thẻ xưởng và đội lắp* |
| Q1.5 | Huỷ đơn / khách bỏ | Ngăn (chuyển cột thua) | Huỷ khi xưởng đã làm: thẻ xưởng, đội lắp, đơn mua xử lý ra sao (dừng, giữ, tính phí)? **Chưa có luật** — cần anh Hùng chốt |

#### 2. Thiết kế và chốt bản vẽ (chặng 2–3)

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q2.1 | Xem bản vẽ mới nhất, biết khách đã duyệt bản nào | Có (tab Hồ sơ, tệp) | Có cần đánh dấu "bản đã chốt" (một bản duy nhất) để xưởng chỉ làm theo bản đó? *Đề xuất: có; chốt bản vẽ là điều kiện qua chặng 3 (A2)* |
| Q2.2 | Giao việc thiết kế, đặt hạn | Có (Giao việc) | Người thiết kế ở công ty khác thì giao thế nào? *Đề xuất: như giao việc chéo hiện có (khối Giao chéo)* |

#### 3. Mua hàng

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q3.1 | Tạo yêu cầu vật tư | Ngăn (nút "Yêu cầu vật tư" mở sẵn ô nhập, P11) | Đủ chưa, hay cần nhập ngay trên trang? *Đề xuất: đủ* |
| Q3.2 | Theo dõi đơn mua: đã đặt, nhà cung cấp hẹn ngày nào, về chưa | Có (trục chính hiện trạng thái vật tư) · Chưa (chi tiết đơn mua ở trang Mua hàng) | Có cần thấy **ngày hàng về dự kiến** trên trục chính, và báo đỏ khi ngày về muộn hơn ngày xưởng cần? *Đề xuất: có — đây là chỗ trễ hay gặp nhất* |
| Q3.3 | Giục mua, đổi nhà cung cấp, huỷ dòng mua | Chưa | Người quản lý dự án được **làm** hay chỉ **nhắc** người mua? *Đề xuất: chỉ nhắc (nút Nhắc như P2); mua là việc của phòng mua* |
| Q3.4 | Mua sớm từ deal (trước khi bàn giao xưởng) | Ngăn (khối Thu mua trên thẻ CRM, bắt lý do) | Giữ như nay? *Đề xuất: giữ (B5)* |

#### 4. Kho

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q4.1 | Biết vật tư của đơn đã về kho, đã xuất cho xưởng chưa | Chưa (trang Kho xuất được cho một lệnh, nhưng trang dự án không hiện) | Có cần khối "Kho của đơn này" trên tab Vật tư – Tiền (nhận vào, xuất ra, còn giữ)? *Đề xuất: có, chỉ xem* |
| Q4.2 | Giữ hàng tồn cho đơn (không cho đơn khác lấy) | Chưa | Có cần "giữ chỗ" hàng tồn theo đơn không? *Đề xuất: chưa làm; hỏi lại khi kho chạy thật* |

#### 5. Sản xuất (thẻ xưởng)

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q5.1 | Nhắc, đề nghị đổi hạn, đề nghị xếp lại lệnh | Có | Đủ |
| Q5.2 | Xem từng hạng mục xưởng làm tới đâu (công đoạn) | Ngăn | Có cần thanh % theo hạng mục ngay trên trục chính? *Đề xuất: có, chỉ xem* |
| Q5.3 | Tạm dừng / mở lại lệnh | Có (505) | Tạm dừng có cần lý do và báo khách? *Đề xuất: lý do có (đã có); báo khách do Sale tự quyết, không tự gửi* |
| Q5.4 | Đổi xưởng làm (chuyển sang xưởng khác) | Có (hộp Kế hoạch SX & VC/LĐ) · Ngăn | Ai được đổi xưởng khi xưởng cũ đã tiếp nhận? *Đề xuất: chỉ đề nghị; xưởng cũ đồng ý* |
| Q5.5 | Báo sự cố / làm lại | Ngăn (Sự cố trên thẻ) | Sự cố có tự sinh phát sinh chi phí và báo kế toán? *Đề xuất: sinh phát sinh nháp, người quản lý xác nhận* |

#### 6. Lắp đặt – Vận chuyển (thẻ đội lắp)

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q6.1 | Chọn đội lắp, đặt ngày lắp | Có (Kế hoạch SX & VC/LĐ) | Đủ cho một đơn. Có cần thấy lịch bận của các đội ngay trong hộp đó (trang Điều phối lắp)? *Đề xuất: có, chỉ số đơn mỗi ngày như P4* |
| Q6.2 | Báo khách đổi lịch | Ngăn (Báo khách đổi lịch) | AI soạn tin, người bấm gửi. Có đưa ra thanh điều khiển? *Đề xuất: có* |
| Q6.3 | Nghiệm thu, ảnh lắp xong, biên bản | Có (khối giao lắp tổng quan) · Ngăn (nghiệm thu) | Nghiệm thu có lỗi thì ai quyết "cho qua có lý do"? *Đề xuất: người có quyền chốt (như 495)* |
| Q6.4 | Bảo hành sau lắp | Chưa | Bảo hành là chặng 11 của trục, hay thẻ riêng? **Chưa có luật** |

#### 7. Tiền (kế toán)

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q7.1 | Xem lịch thanh toán, đã thu, còn thiếu | Có (tab Vật tư – Tiền, chỉ người xem tiền) | Đủ |
| Q7.2 | Ghi khoản thu, lập hoá đơn | Ngăn (khối Chứng từ) | Ai được ghi khoản thu: Sale hay chỉ kế toán? (câu "tách quyền ghi khoản thu" đang mở) *Đề xuất: Sale ghi, kế toán xác nhận (B2)* |
| Q7.3 | Xem **lãi gộp** của đơn (giá bán – vật tư – công) | Chưa (chỉ ở trang Kế toán) | Người quản lý dự án có được xem lãi gộp không? Đây là câu về quyền xem tiền. *Đề xuất: chỉ người có "xem giá trị tiền", khối nhỏ ở tab Vật tư – Tiền* |
| Q7.4 | Nhắc khách trả tiền, nhắc kế toán thu | Chưa | AI soạn tin nhắc khách, người bấm gửi? *Đề xuất: có nút "Nhắc thu" — chỉ nhắc nội bộ; tin cho khách phải người bấm* |

#### 8. Phát sinh, hạn, việc, người (dùng chung mọi phần)

| # | Người quản lý cần làm | Bây giờ | Câu hỏi |
|---|---|---|---|
| Q8.1 | Ghi phát sinh, duyệt phát sinh | Ngăn (Ghi phát sinh) | Phát sinh có tiền thì ai duyệt? *Đề xuất: người có quyền chốt; kế toán được báo (538)* |
| Q8.2 | Gia hạn, đề nghị đổi hạn | Có | Đủ |
| Q8.3 | Giao việc cho người ở mọi phần | Có (deal) · Ngăn (thẻ khác, đi thẳng tới việc P9) | Đủ |
| Q8.4 | Biết ai đang làm gì, ai quá tải | Chưa | Có cần khối "Người trong đơn" (ai, giữ việc gì, bao nhiêu việc khác đang có)? *Đề xuất: có, chỉ xem, không hiện lương / KPI* |

**Thiếu chính nếu theo đề xuất (xếp theo mức gấp):**
1. Ngày hàng về của đơn mua trên trục chính, báo đỏ khi muộn hơn ngày xưởng cần (Q3.2).
2. "Kho của đơn này" chỉ xem (Q4.1).
3. Nút "Sang chặng tiếp" + "còn thiếu gì" trên trục chính (Q1.1, cùng A2 đợt 1).
4. Lãi gộp của đơn trên tab Vật tư – Tiền (Q7.3), sau khi chốt quyền xem.
5. Nhắn khách / báo khách đổi lịch / nhắc thu từ thanh điều khiển (Q1.3, Q6.2, Q7.4); AI chỉ soạn, người bấm gửi.

**Kết quả chốt Q1–Q8 [pkmax-bit 16/12]:** mọi câu theo phương án đề xuất (in nghiêng ở bảng trên), trừ Q5.4. Bốn câu hỏi riêng:
- Q1.2 đổi giá sau hợp đồng: người có quyền chốt deal, bắt lý do, người xem tiền được báo.
- Q1.4 đổi người giữ deal: trưởng phòng bán hàng; người giữ thẻ xưởng, đội lắp, kế toán được báo.
- Q5.4 đổi xưởng sau khi xưởng đã tiếp nhận: **Sale tự đổi, bắt lý do**, hai xưởng được báo (khác đề xuất). Hiện 567 chỉ cho người quản lý thẻ Sản xuất đổi sau tiếp nhận, nên đây là **NỚI quyền chéo công ty**, ngược cách hiểu Q0.2 → ghi là ngoại lệ của Q0.2. PR làm việc này phải có test chéo công ty (thiếu là CHẶN) và Codex. Nếu coi là luật nghiệp vụ giữa các công ty thì trình anh Hùng trước khi gộp.
- Q7.2 khoản thu: Sale ghi, kế toán xác nhận mới tính là đã thu đủ (khớp B2).

**Đã làm (16/12) — thanh điều khiển nhanh theo từng phần** (`ThanhDieuKhien.jsx`, chỉ giao diện, dùng lại hành động đã có, không quyền mới):
- Bán hàng: thêm "Chuyển cột, đổi người giữ" (mở thẻ deal), "Nhắn khách" (tab Hội thoại — Q1.3), "Ghi đã báo khách" (bật sẵn khung ghi — Q6.2), "Bình luận".
- Lắp đặt (mới, thẻ Lắp đặt đang mở): Nhắc, Đề nghị đổi hạn, Nghiệm thu (tab Công việc), Báo sự cố (tab Phát sinh), Lịch lắp tuần (Q6.1 tạm bằng trang lịch).
- Mua hàng – Kho (mới): Vật tư của đơn, trang Mua hàng, Kho chờ nhận (Q3, Q4 tạm bằng trang chung — chưa lọc theo đơn).
- **Giao diện theo bản vẽ Stitch (16/12, pkmax-bit "Làm theo bản vẽ"):** `design/stitch-erp/chi-tiet-du-an-dieu-khien-theo-phan.png` (Stitch "QLCV2 · Dự án", màn "Chi tiết dự án #473 — Ai đang làm gì (3 cột ngang 1440px)"). Tình trạng 4 ô lên trên; thanh điều khiển thành **Trung tâm điều khiển** có tab theo phần (chấm đỏ khi lệnh chưa nhận / quá hạn); "Chuỗi thẻ" cột trái thành **"Ai đang làm gì cho đơn này"** trải ngang theo bước (Bán hàng → Sản xuất → Lắp đặt → phần khác của chuỗi), mỗi thẻ một câu: ai đang ở cột nào, bước i/n, hạn, nhãn Người giữ đơn / Chờ tiếp nhận / Trễ; nút có chữ Nhắc (chưa nhận: "Nhắc nhận lệnh") · Mở để xử lý; thẻ đã xong gom "Đã xong N phần việc · Xem lại". Chưa làm: ký hiệu đơn con, chấm đỏ cho tab Mua hàng – Kho.
- **Ngày hàng về (Q3.2, 609, 16/12):** vật tư trên trục chính ghi "về dd/mm" (ngày hẹn giao của đơn mua) và "cần dd/mm" (ngày cần trên yêu cầu → ngày xưởng xong → ngày lắp); chữ đỏ khi quá ngày hẹn về, hẹn về muộn hơn ngày cần, hoặc quá ngày cần mà chưa có ngày về; rãnh Mua hàng đếm "N trễ".
- **Kho của đơn này (Q4.1, 610, 16/12):** tab Vật tư – Tiền có bảng mỗi dòng (hàng, kho, thẻ): nhận vào kho (đơn mua theo yêu cầu của thẻ), xuất cho đơn, còn trong kho, ngày mới nhất. Chỉ thẻ mình xem đủ, không giá. Nới nhỏ (chỉ xem): người xem thẻ thấy nhận / xuất kho của chính thẻ đó dù không có quyền xem kho; có test chéo công ty.
- Còn phải viết thêm phía máy chủ: nhắc người mua (Q3.3), nhắc thu (Q7.4), duyệt hai bước (Q0.4), Sale đổi xưởng sau tiếp nhận (Q5.4, nới quyền), % theo hạng mục (Q5.2), người trong đơn (Q8.4), sự cố sinh phát sinh nháp (Q5.5).

**Phải anh Hùng chốt (không tự quyết):** Q1.5 (huỷ khi xưởng đã làm), Q6.4 (bảo hành), Q7.3 (ai xem lãi gộp).

### D5. Các tab của trang chi tiết dự án — phân tích (17/12) [đề xuất, chờ chốt]

Từ 16/12, phần đầu trang đã trả lời "đang ở đâu, ai giữ, cần làm gì" (Tình trạng, Trung tâm điều khiển, Ai đang làm gì, Trục chính, Công nợ).
Nên 6 tab bên dưới phải làm việc **khác** phần đầu: đi sâu vào một loại việc và làm được ngay tại đó. Đọc mã 17/12:

| Tab hiện tại | Đang có (mã) | Trùng với đầu trang | Đề xuất |
|---|---|---|---|
| **Tổng quan** | Dải 5 giai đoạn × từng thẻ (`DaiGiaiDoan`, 403) · Lịch lắp và quy định 7 ngày (280) · Hồ sơ liên thông (các thẻ của chuỗi) | Hồ sơ liên thông = "Ai đang làm gì"; dải giai đoạn ≈ "Bước i/n" | **Bỏ tab.** Lịch 7 ngày và dải giai đoạn chuyển sang Tiến độ. Trang mở thẳng tab Cần xử lý |
| **Điều khiển** | 11 khối số (`TabDieuKhien`, 450): giai đoạn, mốc hạn, việc theo thẻ, phát sinh, vật tư, tiền, phát sinh đang mở, đề nghị đổi hạn chờ, lịch sử đổi hạn, sổ, nhật ký | Phần lớn khối đếm trùng Tình trạng / Công nợ / Trục chính | **Đổi thành "Cần xử lý"**: một danh sách việc phải làm ngay, mỗi dòng có nút làm: đề nghị đổi hạn chờ mình duyệt (đã duyệt tại chỗ được) · lệnh chưa nhận · việc quá hạn / đang chặn chuyển cột · vật tư trễ (609) · còn thiếu để qua chặng (608) · phát sinh chờ ý khách · đợt thanh toán quá hạn (chỉ người xem tiền). Bỏ các khối chỉ đếm |
| **Công việc** (+ Phát sinh) | Danh sách việc gom theo thẻ, chặn / quá hạn lên đầu; phát sinh của các thẻ — **chỉ đọc** | Khung đoạn trên trục chính có tick xong | **Làm được tại chỗ**: tick xong / mở lại (như trục chính), bấm việc → mở ngăn thẻ đi thẳng tới việc (giao người, hạn, form — đã có P9); lọc Của tôi · Quá hạn · Đang chặn · theo phần; nút Giao việc, Ghi phát sinh ở đầu tab |
| **Tiến độ** | Gantt cả dự án (5.8) · thanh bước từng thẻ (chuyển cột phải mở thẻ) | Trục chính (theo chặng) | **Gom mọi thứ về thời gian**: Gantt + dải giai đoạn + lịch 7 ngày + lịch sử đổi hạn; mỗi thanh ghi **hạn gốc** (không đổi, docs/13) cạnh hạn hiện tại; nút Đề nghị đổi hạn / Xếp lại lệnh ngay trên thanh của thẻ |
| **Vật tư – Tiền** | Vật tư theo thẻ Sản xuất (264) · Kho của đơn (610) · Tiền (286: doanh thu, đã thu, đợt, khoản thu, chi phí, lãi gộp) | Công nợ ở cột trái | **Tách hai tab.** *Vật tư*: một bảng mọi yêu cầu (cả mua sớm của deal) có về / cần / trễ (609), kho của đơn (610), nút Yêu cầu vật tư. *Tiền* (chỉ người xem tiền): đợt thanh toán + khoản thu chờ kế toán xác nhận (Q7.2) + hoá đơn; nút Ghi khoản thu, Nhắc thu (Q7.4, nhắc nội bộ). Lãi gộp chờ anh Hùng (Q7.3) |
| **Hồ sơ** | Sổ quyết định – rủi ro (422, ghi được) · Nhật ký · Thành viên · Tài liệu | — | Giữ. Thêm: Tài liệu ghim **bản vẽ đã chốt** (Q2.1); Thành viên thành "Người trong đơn" (Q8.4: ai, giữ việc gì); Nhật ký lọc theo loại |

**Bộ tab sau khi đổi:** Cần xử lý (mặc định) · Công việc · Tiến độ · Vật tư · Tiền · Hồ sơ. Mã tab cũ trên đường dẫn (`?tab=tong_quan`, `dieu_khien`, `vat_tu`) tự chuyển như `TAB_CU` đang làm.

**Cách làm và độ lớn** (không thêm quyền; mọi nút gọi hành động đã có, máy chủ tự kiểm):
| Tab | Dữ liệu | Việc mới | Cỡ |
|---|---|---|---|
| Cần xử lý | Đã có hết: 450, 608, 609, 538, chi_tiet_du_an; đợt quá hạn từ 286 (người xem tiền) | Một hàm giao diện gom thành danh sách + test thuần; dùng lại `DeNghiHanCho`, `NutNhac`, ngăn thẻ | Vừa |
| Công việc | chi_tiet_du_an | Tick xong dùng `PATCH /ban-ghi/:id/viec/:id` như trục chính; bộ lọc theo `docs/05` (nút + hộp HopLoc) | Nhỏ |
| Tiến độ | 285, 403, 280, lịch sử gia hạn | Chuyển khối, thêm hạn gốc lên Gantt (cần kiểm cột hạn gốc có trong dữ liệu trả về) | Vừa |
| Vật tư | 609, 610, 264 | Gộp danh sách theo thẻ thành một bảng | Nhỏ |
| Tiền | 286, 561 | Nút ghi khoản thu dùng khối Chứng từ; xác nhận của kế toán cần luật Q7.2 (đã chốt "Sale ghi, kế toán xác nhận") → có thể cần migration | Vừa – lớn (đụng tiền: soát + Codex) |
| Hồ sơ | 422, tệp, thành viên | Ghim bản vẽ chốt cần cờ trên tệp (migration) | Vừa |

**Chốt và làm (17/12, pkmax-bit "Chốt, làm Cần xử lý"):** bộ tab mới được chốt. Đã làm tab **Cần xử lý** (`TabCanXuLy.jsx`, `lib/canXuLyDuAn.js` có test): danh sách lệnh chưa nhận, việc quá hạn / đang chặn, vật tư trễ, còn thiếu để qua chặng, đợt thanh toán quá hạn — mỗi dòng có nút làm luôn; bên dưới là đề nghị đổi hạn đang chờ (duyệt tại chỗ) và phát sinh đang mở. Là tab mở đầu tiên. Bỏ tab Tổng quan và Điều khiển (`?tab=` cũ tự chuyển); mốc hạn, lịch sử đổi hạn, dải giai đoạn, lịch 7 ngày sang Tiến độ; bỏ "Hồ sơ liên thông" (trùng "Ai đang làm gì"). Kho hướng dẫn AI đã đổi tên tab. **Tab Công việc xong (17/12):** vòng tròn đánh dấu xong / mở lại tại chỗ, bấm tên việc mở ngăn thẻ tới đúng việc, bộ lọc (Của tôi · Quá hạn · Đang chặn · Chưa xong, theo `docs/05`: nút + hộp kéo được), nút Giao việc và Ghi phát sinh ở đầu tab. **Tab Vật tư và tab Tiền đã tách (17/12):** Vật tư = một bảng mọi yêu cầu (cả mua sớm trên deal) có hẹn về / cần / trễ, trễ xếp trước, nút Mua hàng · Mở để xử lý · Yêu cầu vật tư; kho của đơn; "Chi tiết theo thẻ" thu gọn (mã đơn mua, ghi chú, đã huỷ). Tiền = nội dung tiền cũ, tab chỉ hiện khi xem được deal; các nút "Tiền, đợt thanh toán", "Xem tiền", "Đợt thanh toán, khoản thu" trỏ sang tab Tiền. Phần mới của tab Tiền (ghi khoản thu, kế toán xác nhận, nhắc thu) chưa làm. **Tab Tiến độ xong (17/12):** mỗi thẻ ghi "Hạn gốc dd/mm · đã đổi N lần" cạnh hạn hiện tại (suy từ nhật ký đổi hạn — `hanGoc`, có test; chưa có cột hạn gốc riêng); nút Đề nghị đổi hạn (Sản xuất, Lắp đặt) và Đề nghị xếp lại lệnh (Sản xuất) ngay trên thanh của thẻ; "Mở thẻ để chuyển cột" mở ngăn thẻ tại trang. Chưa làm: vạch hạn gốc trên Gantt. Còn lại theo thứ tự: **Tab Hồ sơ xong phần không cần máy chủ (17/12):** Tài liệu có khối Bản vẽ lên đầu (tệp nhóm "Bản vẽ", bản mới nhất có nhãn); "Thành viên" thành **Người trong đơn** (mỗi người một dòng: vai ở từng thẻ, số việc đang mở / quá hạn trong đơn — Q8.4, chưa có "việc ở đơn khác"); Nhật ký lọc theo loại (Chuyển cột · Đổi hạn · Giao người · Tạo thẻ · Sửa khác). Chưa làm: cờ "bản vẽ đã chốt" (Q2.1 — cần migration và luật ai chốt). **Tab Tiền — phần không đổi luật tiền xong (17/12):** khối Hoá đơn ở đầu tab (mã, ngày, hạn, tổng, còn nợ, trạng thái), hoá đơn còn nợ có nút "Ghi khoản thu" mở trang hoá đơn (nơi ghi khoản thu đang có); nút "Lập hoá đơn, lịch thanh toán" mở ngăn thẻ deal. **Kế toán xác nhận khoản thu — chỉ đánh dấu (611, 17/12, pkmax-bit chọn "Chỉ đánh dấu"):** bảng `khoan_thu_xac_nhan` + `xac_nhan_khoan_thu` / `ds_xac_nhan_khoan_thu`; tab Tiền có khối "Kế toán xác nhận khoản thu" (chờ xác nhận xếp trước, nút Xác nhận / Bỏ xác nhận). Cần quyền xem tiền + chốt của deal, người ghi không tự xác nhận; bỏ xác nhận giữ vết; khoản đã đảo không xác nhận. **Không đổi cách tính** đã thu / còn phải thu / cổng giao. Có test chéo công ty. **Còn chờ chốt (đợt riêng, cần đặc tả):** đổi cách tính theo Q7.2 — — CSDL chưa có bước xác nhận; nếu "xác nhận mới tính đã thu đủ" thì đổi cách tính của cổng giao (460, 566), còn phải thu (606), tiền dự án (286) → là đổi luật tiền, cần đặc tả + soát + Codex; nhắc thu nội bộ (Q7.4) cần đường nhắc tới người chốt tiền. ~~Vật tư~~ ~~Tiến độ~~ ~~Hồ sơ~~ → Tiến độ (hạn gốc) → Tiền → Hồ sơ.

**Câu đã chốt:** (1) bỏ tab Tổng quan, đổi Điều khiển thành Cần xử lý? (2) tách Vật tư và Tiền? (3) làm theo thứ tự: Cần xử lý → Công việc → Vật tư → Tiến độ → Tiền → Hồ sơ?

## E. Trình bày bằng hình chụp

| # | Việc | Xong khi | Tình trạng |
|---|---|---|---|
| E1 | Dùng hình chụp trình bày tiến trình của một dự án, đi theo trục chính | Có video hoặc bộ hình một dự án thử đi qua các chặng | **Xong (16/12):** bộ 8 hình dòng thời gian trục chính của 8 đơn thử ở 8 chặng (Cọc → Hoàn thành), `docs/hinh/truc-chinh-du-an/01-coc.png` … `08-xong.png`. Chụp từ dev bằng tài khoản Sale; không có đơn thử nào đứng ở chặng 2–4 (Thiết kế, Đàm phán, Hợp đồng) |

### B6. Đối chiếu QLCV1 cho B2–B5 (đọc mã `Quanlycongviec` nhánh `origin/main`, 16/12)

**Ý chính:** QLCV1 **không tự sinh việc cho kế toán** khi ghi cọc, khi tới đàm phán / hợp đồng hay khi giao lắp. Kế toán làm theo hai cách:
- **Danh sách tự kéo:** checklist hồ sơ kế toán 10 mục cho mỗi deal (`backend/src/helpers/accountingChecklist.js:19-104`). Mỗi mục ở trạng thái ok / thiếu / để sau. Ví dụ: "Cọc ghi nhận đúng", "Khoản thu có mã chứng từ", "Đã xuất HĐ" (thành thiếu khi SX xong), "Thu đủ" (thành thiếu khi lắp xong).
- **Bộ việc mẫu gắn cột pipeline**, do từng công ty tự khai (`helpers/autoGenCrmTasks.js`, `workshopApplyTemplates.js`). Bộ mặc định cứng giao "Thu tiền cọc" cho **Sale**, không phải kế toán (`helpers/stageFlow.js`).

**Cổng giao hàng QLCV1** (`helpers/deliveryGate.js`): kiểm các đợt được đánh dấu "phải thu trước giao" và mặt bằng đã xác nhận. Có 3 chế độ theo công ty là tắt / cảnh báo / chặn, mặc định **cảnh báo**. QLCV-2 hiện tính theo hạn đợt (565, 566), ghi đè phải có lý do và báo Sale lẫn người chốt tiền (500). QLCV-2 chưa có phần xác nhận mặt bằng và chưa có chế độ cảnh báo / chặn. Luật "đủ tiền mới giao" vẫn chờ anh Hùng (K1).

**Mua hàng QLCV1:** lệnh mua tạo tay, gắn deal, không có cổng giai đoạn. Việc vật tư nằm ở cột SX "Chuẩn bị vật tư".

| Mục | QLCV1 | QLCV-2 đã có | Đề xuất **[đề xuất, chờ chốt]** |
|---|---|---|---|
| B2 Cọc → việc tài chính | Không sinh việc; checklist bắt lỗi "cọc ghi chưa đúng", "thiếu mã giao dịch" | Đợt thanh toán + khoản thu (482, 561, 566). Bàn giao xưởng mà chưa thu cọc thì phải ghi lý do và báo người xem tiền (490) | Sinh **một** việc "Xác nhận phiếu thu cọc" cho mỗi deal (không trùng), giao **người chốt tiền**, không giao Sale. Thêm danh sách "khoản thu chưa xác nhận / thiếu mã giao dịch" vào tab Việc của Kế toán |
| B3 Đàm phán, Hợp đồng → việc kế toán | Không có việc kế toán; lịch thanh toán tạo sẵn | Cơ chế bộ việc theo cột (291, 546, 575) | **Bỏ** "soát giá" ở Đàm phán. Ở Hợp đồng chỉ giữ "Lập lịch thanh toán + đánh dấu đợt phải thu trước giao". Làm bằng **mục trong bộ việc mẫu của cột** (công ty tự khai), không viết cứng |
| B4 Giao lắp xong → hoá đơn cuối, thu phát sinh | Checklist: "Đã xuất HĐ", "Phí VC/LĐ", "Thu đủ" | Tab Việc của Kế toán: đợt quá hạn, lắp xong chưa thu đủ, deal chốt chưa có HĐ (533). **"Thu tiền phát sinh" đã tự sinh cho kế toán** (538, 542) | **Giữ** các danh sách trên và việc phát sinh của 538. **Thêm** đúng một việc "Lập hoá đơn đợt cuối / chốt công nợ" khi thẻ Lắp đặt kết thúc mà deal còn phải thu. **Không** sinh thêm việc "thu phát sinh" (sẽ trùng 538) |
| B5 Luồng Mua hàng | Lệnh mua tạo tay bất cứ lúc nào | Yêu cầu vật tư tự tạo khi bàn giao xưởng (264, 299). Mua sớm từ deal phải có lý do. Lưới xếp mua sớm vào Chốt bản vẽ (602) | **Giữ:** luồng bắt đầu chính thức ở **Sản xuất**; mua sớm ở **Chốt bản vẽ** là ngoại lệ có lý do. Không sinh việc riêng: yêu cầu vật tư chính là việc |

**Bài học QLCV1 phải tránh:**
- **Việc kế toán về nhầm người.** Bộ mẫu không gắn cột nên người nhận rơi về phụ trách phân loại; ngày 28/09 việc công nợ dồn hết về một người thiết kế. QLCV-2 (575) đang điền phụ trách thẻ (Sale) vào việc mẫu trống người, nên việc kế toán của B2–B4 phải có **người nhận cố định hoặc theo vai**. Cần kiểm `sinh_viec_tu_mau` trước khi làm.
- **Cọc có hai nguồn sự thật** (cờ "đã nhận cọc" và khoản thu thật) dẫn tới lệch số. QLCV-2 giữ **một nguồn: khoản thu**.
- **Khi tự đóng việc lúc đã giao hàng, không được đóng việc công nợ ở các cột sau.**
- Cọc từng bị chép sang dự án xưởng công ty khác, làm lộ tiền khách. Mọi việc hoặc tin tiền mới thêm phải giữ ranh giới công ty.

### A2. Điều kiện qua từng chặng — bản đề xuất (16/12) [đề xuất, chờ anh chốt]

Nguồn: bản vẽ thử `design/prototype-truc-chinh-du-an.html` · luật nền `docs/13` (điểm hứa, điểm cọc, thu hai đợt, cổng giao) · các cổng đang chạy trong CSDL (dò 16/12, ghi số migration).

**Ba mức** — không phải điều kiện nào cũng nên chặn:
- **Chặn**: thiếu thì không kéo thẻ qua chặng sau. Người có quyền chốt được cho qua, phải ghi lý do ≥ 10 ký tự, vào nhật ký (như ghi đè cổng giao 500).
- **Nhắc**: hiện ở khối Tình trạng / Tổng quan của trang dự án ("còn thiếu: …"), không chặn.
- **Công ty tự bật**: làm bằng việc mẫu "chặn chuyển cột" (đã có, 180 / 517) — mỗi công ty tự chọn việc nào bắt buộc, không cần viết mã.

**Áp từ ngày phát hành, không hồi tố**: dự án đang ở giữa chặng không bị kẹt lại.

| Chặng | Điều kiện để qua sang chặng sau | Mức đề xuất | Hiện có trong phần mềm |
|---|---|---|---|
| 1 · Cọc | Có khách, SĐT, khu vực | Chặn | **Đã có**: điều kiện lên deal, công ty tự chọn (244) |
| | Đã gửi báo giá có phiên bản (điểm hứa) | Nhắc | Chưa kiểm |
| | Kế toán đã ghi phiếu thu cọc (điểm cọc) | **Chặn** | Chưa chặn. Đã có việc "Xác nhận phiếu thu cọc" giao kế toán (604, 605) |
| 2 · Thiết kế | Có người thiết kế, có hạn thiết kế | Công ty tự bật | **Đã có**: cột bắt hạn (241), việc chặn chuyển cột |
| | Đã tải bản vẽ lần 1 | Công ty tự bật | **Đã có**: việc chặn có tệp minh chứng |
| 3 · Đàm phán | Có báo giá phiên bản cuối | Nhắc | Chưa kiểm |
| | Chiết khấu trong mức, hoặc đã duyệt | Bỏ khỏi đợt này | Chưa có luật mức chiết khấu (B3 đã bỏ "soát giá") |
| 4 · Hợp đồng | Đã tải hợp đồng có chữ ký | Công ty tự bật | **Đã có**: việc chặn có tệp |
| | Có lịch thanh toán theo đợt | **Chặn** | Chưa chặn. Cần vì cổng giao và "còn phải thu" (606) dựa vào lịch này |
| 5 · Chốt bản vẽ | Khách xác nhận bản vẽ cuối | Công ty tự bật | **Đã có**: việc chặn có tệp |
| | Khách chốt vật liệu, màu | Nhắc | Có ô "Mã màu" trên deal, chưa kiểm |
| | Có ngày lắp hẹn khách, cách hôm nay ≥ 7 ngày | Chặn | **Đã có** khi bàn giao xưởng (280, 490) |
| | Cọc đã thu | Không chặn, phải ghi lý do | **Đã có** (490) |
| 6 · Sản xuất | Xưởng đã tiếp nhận lệnh | **Chặn** | Chưa chặn: chưa tiếp nhận vẫn kéo cột được |
| | Đã gửi yêu cầu vật tư | Nhắc | Chưa kiểm (không phải đơn nào cũng cần mua) |
| | Kiểm tra chất lượng đạt | Công ty tự bật | **Đã có**: việc chặn ở cột Kiểm tra chất lượng |
| | Xưởng bàn giao lắp đặt | Chặn | **Đã có** (279, 573) |
| 7 · Chờ giao | Có đội lắp, đội lắp đã nhận lệnh | **Chặn** | Chưa chặn tiếp nhận |
| | Có ngày lấy hàng | Nhắc | Chưa kiểm |
| | Mặt bằng sẵn sàng, an toàn | Công ty tự bật | **Đã có**: việc chặn |
| | Các đợt tới hạn đã thu | **CHỜ ANH CHỐT** | **Lệch**: docs/13 ghi mặc định 21/11 "cổng giao không xét tiền"; phần mềm đang có cổng giao hàng **xét tiền** (460), bật theo từng cột, người có quyền ghi đè có lý do (500) |
| 8 · Đang lắp | Lắp xong, khách ký biên bản (ảnh) | Công ty tự bật | **Đã có**: việc chặn có tệp ở cột nghiệm thu |
| | Không còn đơn làm lại, sự cố đang mở | Chặn | **Đã có** (495), ghi đè có lý do |
| 9 · Chờ thu tiền | Đã lập hoá đơn đợt cuối, đã thu đủ | Tự chuyển, không kéo | **Đã có**: việc "Lập hoá đơn đợt cuối" (604), cờ còn phải thu (606) |
| 10 · Hoàn thành | Thu đủ, không còn phát sinh mở | Nhắc | Thu đủ đã có (606); phát sinh mở chưa tính |

**Phải viết mới nếu anh duyệt** (một migration, không sửa thân `chuyen_buoc` và 5 hàm chung):
1. Hàm `dieu_kien_chang(deal)` trả danh sách điều kiện của chặng đang đứng: đạt / thiếu, mức Chặn / Nhắc. Trang dự án hiện "còn thiếu" (C2).
2. Bốn chặn mới, gắn bằng trigger trước khi đổi cột: phiếu thu cọc (1 → 2), lịch thanh toán (4 → 5), xưởng tiếp nhận (6), đội lắp tiếp nhận (7). Mỗi chặn có đường cho qua: người có quyền chốt + lý do ≥ 10 ký tự + nhật ký.
3. Test chéo công ty: xưởng / đội lắp là công ty khác, không thấy tiền của deal qua lời báo chặn.

**Câu cần anh chốt** (mỗi câu một dòng):
1. Bốn chặn mới (cọc, lịch thanh toán, xưởng tiếp nhận, đội lắp tiếp nhận) có đúng không? Bớt hay thêm cái nào?
2. Chờ giao có xét tiền không? Giữ như docs/13 (không xét tiền, chỉ QC + mặt bằng + an toàn) thì tắt cổng xét tiền ở các cột đang bật; hay giữ cổng xét tiền như phần mềm đang chạy.
3. Ai được cho qua khi thiếu điều kiện: người có quyền chốt của phần đó (đề xuất), hay chỉ quản lý công ty.

**Ảnh hưởng (đánh giá 16/12, dữ liệu dev chỉ đọc):**
- Mức: SIẾT, đụng tiền → soát phiên mới + Codex + test chéo công ty. Lui sạch: một migration thêm hàm + trigger, không đổi dữ liệu; lui = bỏ trigger, bỏ hàm.
- Có khoảng 47 file SQL tự đổi cột thẻ (chuyển công ty, đổi pipeline, đổi xưởng, bàn giao, khu vực…). Trigger mới phải bỏ qua đường tự động như `chan_nhay_viec` (517), nếu không sẽ kẹt các việc đó.
- Dev hôm nay: 20 deal mở, **không deal nào đứng ở cột đã gắn chặng** → chặn Cọc / Hợp đồng chỉ chạm deal mới. Chỉ 2 pipeline deal của Phúc Đạt có gắn chặng; pipeline chưa gắn (Vạn Phú Thành) thì hai chặn này tự tắt.
- 14/20 deal mở chưa có lịch thanh toán.
- Thẻ Sản xuất: 16/34 thẻ mở chưa tiếp nhận, 1 thẻ đã rời cột đầu khi chưa tiếp nhận (sẽ bị chặn khi kéo tiếp). Lắp đặt: 3/11 chưa nhận, 0 thẻ rời cột đầu.
- Cổng giao xét tiền (460): **không cột nào bật trên dev** — lệch với docs/13 mới nằm trên giấy, chưa chạy.
- Vênh phải giải trước khi viết: "cọc" ở 490 là đợt 1 của lịch thanh toán thu đủ, nhưng lịch lập ở chặng Hợp đồng (4), sau chặng Cọc (1). Chặn ở Cọc phải hiểu là "deal đã có ít nhất một khoản thu". Chặn này cũng làm lối "cọc chưa thu, ghi lý do" của 490 gần như không dùng tới.
- Test: 65 test SQL có đổi cột; 24 có thẻ Sản xuất / Lắp đặt, 6 đã đặt tiếp nhận → tới khoảng 18 test phải thêm bước tiếp nhận. Chặn Cọc / Hợp đồng chỉ chạy ở cột có cờ chặng → test cũ không đỏ.
- Đề xuất làm hai đợt: (1) hàm "còn thiếu" chỉ để Nhắc ở trang dự án (C2) — không chặn, rủi ro thấp; (2) bốn chặn sau khi anh chốt.

**Đợt 1 đã làm (608, 16/12, pkmax-bit chọn):** hàm chỉ đọc `dieu_kien_chang(deal)` trả đạt / thiếu cho 11 điều kiện chưa có cổng (báo giá đã gửi, phiếu thu cọc, báo giá được chấp nhận, lịch thanh toán, mã màu, ngày lắp ≥ 7 ngày, xưởng tiếp nhận, yêu cầu vật tư, đội lắp nhận lệnh, ngày lấy hàng, đã lập hoá đơn và thu đủ). Trục chính trang dự án hiện dòng "Để qua chặng …" của chặng đang làm: xanh = đạt, vàng = thiếu (nhắc), đỏ "sẽ chặn" = thiếu, mức Chặn của đợt 2. Điều kiện tiền chỉ người có "xem giá trị tiền" của deal thấy; xưởng / đội lắp công ty khác chỉ thấy tiếp nhận, ngày lấy hàng (test chéo công ty trong `database/tests/608_dieu_kien_chang.test.sql`). Không chặn gì, không đổi dữ liệu. Đợt 2 (bốn trigger chặn) vẫn chờ anh chốt ba câu trên; khi làm sẽ dùng lại hàm này.

## Thứ tự đề xuất

1. Chốt bản vẽ thử (A1, B1, C1–C4) và bảng điều kiện từng chặng (A2).
2. ~~D3: bảng PM còn thiếu thao tác nào~~ (xong 15/12). D1 chốt "PM đề nghị, xưởng duyệt" (600); P4 xong (601). Xưởng kéo lệnh có lý do + báo Sale xong (603). Nối chặng: Mặc định xong (16/12), Vạn Phú Thành để công ty tự gắn.
3. ~~B6: đối chiếu QLCV1~~ (xong 16/12). B2–B5 chốt và làm 16/12 (604).
4. Viết đặc tả 6 mục, trình anh Hùng.
5. Sau khi duyệt mới viết mã; E1 làm sau khi có màn hình thật.

## Câu cần người có quyền chốt

- Điều kiện từng chặng (A2): ba câu ở cuối mục A2 (bốn chặn mới; Chờ giao có xét tiền; ai được cho qua).
- PM được tự xếp lại lệnh của xưởng, hay chỉ đề nghị rồi xưởng duyệt (D1). Xưởng là công ty riêng nên đây là câu về quyền giữa các công ty.
- Trang dự án điều khiển mọi phần (D4): Q0.1–Q0.4 đã chốt (pkmax-bit 16/12, Q0.2 không nới quyền). Còn chờ anh Hùng: Q1.5 huỷ khi xưởng đã làm, Q6.4 bảo hành, Q7.3 ai xem lãi gộp; các câu còn lại có phương án đề xuất.
- Chặng Chờ giao có xét tiền không: vẫn là câu đang chờ anh Hùng (cổng giao hàng).
