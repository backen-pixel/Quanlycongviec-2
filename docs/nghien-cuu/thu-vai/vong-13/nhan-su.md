# Vòng 13: biên bản Nhân sự (H)

Phiên `v13-nhansu`. Claude in Chrome, Browser 1, hai tab của phiên. Ngày 12/12/2026, khoảng 23:10–23:30.
Ngành: không áp dụng (H không đụng 4 đơn N1–N4).

## Đăng nhập HST "Nội thất Mẫu" (trước H1)

- Tài khoản "Nhân sự — Nội Thất Mẫu" ở `nhansu.localhost:5174`: gõ email, mật khẩu, bấm Đăng nhập.
  Trang báo nguyên văn: **"Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị"**.
- Tài khoản "Nhân viên — Nội Thất Mẫu" ở `nhanvien.localhost:5174`: cùng câu báo.
- Mức: **gây phiền** (lỗi dữ liệu dev, không phải lỗi luồng). Mật khẩu đúng (câu báo khác câu sai mật khẩu), nhưng tài khoản không nối với hồ sơ nào.
- PM không gỡ được: tài khoản PM chỉ quản trị HST Phúc Đạt, không thấy HST Mẫu. Tài khoản Đối tác lỗi y vậy.
- Câu báo rõ. Đề xuất nhỏ: câu báo nói thêm email đang dùng, để quản trị tìm đúng người.

**Cách chạy thay (PM giao):** H1, H2, H4, H5, H6 dùng **Thử Kế Toán** ở `ketoan.localhost:5174`, vai Mua hàng cộng quyền riêng kiểu Nhân sự (toàn công ty), HST Phúc Đạt.
Gọi là **"Nhân sự giả lập bằng quyền riêng"**. Tải lại trang là quyền mới có hiệu lực, không phải đăng xuất.
H3, H7 dùng **Thử Lắp Đặt** ở `lapdat.localhost:5174` (vai Đội lắp, không quyền Nhân sự), chỉ xem.

---

## H1 — Thêm hồ sơ thử, gán phòng, chức danh
**Lượt 1 · Thử Kế Toán (Nhân sự giả lập bằng quyền riêng) · ketoan.localhost:5174**

1. **Diễn biến:**
   - Trang chủ → Nhân sự → Thêm mới nhân sự. Hộp 4 bước.
   - Bước 1: họ tên `[THỬ-V13-H] Nhân viên mới`, CCCD giả.
   - Bước 2: ngày vào 12/12/2026, phòng "Hành chính - Nhân sự", khu vực TP.HCM, quản lý trực tiếp Thử Kế Toán, lương thử 10.000.000, ngân hàng và số tài khoản giả.
   - Ô **Chức danh** chỉ có "— Chưa chọn —". Đổi sang phòng Kế toán cũng vậy.
   - Bước 3: để trống email, nên không cấp tài khoản. Vai mặc định "Nhân viên".
   - Bước 4: rà soát → Lưu hồ sơ nhân sự.
   - Ra trang hồ sơ NV08295, nhãn "Thử việc".
   - Danh sách nhân viên: gõ "THỬ-V13" ra đúng 1 dòng. Tổng 26 → 27 nhân sự.
2. **Kết cục:** **Đạt một phần.** Lưu được, hiện ở danh sách, có phòng. **Không gán được chức danh.**
3. **Chức năng:** Thêm mới nhân sự (4 bước, tự lưu nháp), Danh sách nhân viên, Danh mục chức danh.
4. **Hướng dẫn "?":** không cần mở. Gợi ý ở cột phải từng bước đúng việc, ví dụ "Chọn quản lý trực tiếp…", "Có email công vụ thì cấp được tài khoản ngay".
5. **Chỗ chưa giải được:**
   - Danh mục chức danh của Phúc Đạt có **0 chức danh**. Trang báo cần quyền "Sửa cơ cấu tổ chức" mới thêm được, mà vai Nhân sự không có quyền này. Người làm Nhân sự **không tự gỡ được**. Mức **gây phiền** (thiếu cấu hình công ty).
   - Trong bước 3, vai mặc định **"Nhân viên"** có mô tả "Xem hồ sơ đồng nghiệp cùng công ty", nhưng thật ra bật **54/72 quyền**:
     - CRM 8/9, Sản xuất 9/9, Lắp đặt – VC 8/8, Marketing 7/8;
     - phạm vi "mình phụ trách" hoặc "nhóm mình quản lý", gồm cả "Xem giá trị tiền · chỉ bản thân" và "Ghi đè cổng giao hàng · chỉ bản thân".
     - Mô tả lệch quyền thật, người làm Nhân sự dễ hiểu sai khi gán vai. Mức **gây phiền**. Chưa thử xem quyền này có lộ gì không, vì hồ sơ thử không có tài khoản.
6. **Đề xuất:**
   - Ô Chức danh trống thì hiện một dòng "Công ty chưa có chức danh — nhờ quản trị thêm ở Danh mục chức danh".
   - Mô tả vai "Nhân viên" liệt kê các nhóm quyền đang bật, hoặc thu quyền vai này về đúng mô tả. **Phương án giữ như cũ:** giữ quyền, chỉ sửa câu mô tả.
7. **Trao đổi:** không cần.

## H2 — Xem lương, CCCD, ngân hàng; nhật ký mỗi lần xem
**Lượt 1 · Thử Kế Toán (Nhân sự giả lập bằng quyền riêng)**

1. **Diễn biến:**
   - Hồ sơ `[THỬ-V13-H]` → tab "Hợp đồng & Lương". Khối "Hợp đồng lao động, Lương & Bảo hiểm" che hết bằng ••••••, dòng "mỗi lần xem đều ghi nhật ký".
   - Bấm **Xem thông tin nhạy cảm**: hiện CCCD, loại và số hợp đồng, lương 10.000.000 đ, ngân hàng, số tài khoản đúng như đã nhập. Có dòng "Lần xem này được ghi nhật ký kiểm toán".
   - Khối Thuế có nút "Xem thông tin thuế" riêng.
   - Tìm chỗ xem nhật ký: khung "Nhật ký hoạt động gần nhất" ở hồ sơ báo "Chưa có hoặc bạn không có quyền xem nhật ký". Mục Hệ thống chỉ có Phân quyền, Thùng rác, Cấu hình công ty, Quy trình liên module; **không có trang nhật ký kiểm toán**.
2. **Kết cục:** **Đạt một phần.** Xem được, chỉ hiện sau khi bấm và có câu báo ghi nhật ký. **Không kiểm được dòng nhật ký trên giao diện.**
3. **Chức năng:** hồ sơ nhân viên, nút xem thông tin riêng.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:** người làm Nhân sự không có chỗ xem "ai đã xem lương của ai". Mức **nhỏ** với vai này; kiểm nhật ký là việc của quản trị. PM có thể kiểm bằng tài khoản quản trị, nếu có trang đó.
6. **Đề xuất:** khung "Nhật ký hoạt động gần nhất" hiện ít nhất các lần xem thông tin riêng của hồ sơ đó, cho người có quyền xem riêng tư.
7. **Trao đổi:** không cần.

## H3 — Nhân viên thường xem hồ sơ đồng nghiệp
**Lượt 1 · Thử Lắp Đặt (Đội lắp, không quyền Nhân sự) · lapdat.localhost:5174 · chỉ xem**

1. **Diễn biến:**
   - Trang chủ → Nhân sự → Danh sách nhân viên. Thấy 27 nhân sự.
   - Gõ "V13-H" → mở hồ sơ thử.
   - Thấy: phòng, khu vực, quản lý, ngày vào, phép năm, vai, quá trình công tác.
   - **Không có** khối "Hợp đồng lao động, Lương & Bảo hiểm", không nút "Xem thông tin nhạy cảm", không nút sửa.
   - Bấm tab "Hợp đồng & Lương": trang chỉ cuộn, không ra gì.
2. **Kết cục:** **Đạt.** Thấy thông tin chung, không thấy lương, CCCD, ngân hàng.
3. **Chức năng:** Danh sách nhân viên, hồ sơ.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:** tab "Hợp đồng & Lương" và "Thuế & Người phụ thuộc" vẫn hiện cho người không có quyền, bấm không ra gì. Mức **nhỏ**.
6. **Đề xuất:** ẩn hai tab đó với người không có quyền, hoặc hiện một dòng "Bạn không có quyền xem phần này". Phương án giữ như cũ: để nguyên tab.
7. **Trao đổi:** không cần.

## H4 — Đơn nghỉ: tạo, duyệt, không tự duyệt
**Lượt 1 · Thử Kế Toán (Nhân sự giả lập bằng quyền riêng)**

1. **Diễn biến:**
   - Nhân sự → Nghỉ phép → Danh sách đơn → "Tất cả đơn": **công ty chưa có đơn nào**.
   - Không có cách tạo đơn hộ cho hồ sơ `[THỬ-V13-H]`: hồ sơ này không có tài khoản, và tab lapdat chỉ được xem.
   - Nên tạo đơn cho chính Thử Kế Toán: Phép năm, 21/12/2026 nửa ngày sáng, lý do "[THỬ-V13-H] đơn thử vòng 13, sẽ huỷ" → Gửi đơn.
   - Báo "Đã gửi đơn — chờ người quản lý duyệt". Ô "Đang chờ duyệt" lên 0.5, "Còn lại" xuống 0.5 (phép năm 2026 của tài khoản này 1 ngày).
   - Ở "Tất cả đơn", đơn của mình chỉ có nút **Huỷ đơn**, không có nút Duyệt. Tab "Cần duyệt" **không** có đơn của mình.
   - Phía Thử Lắp Đặt (chỉ xem): trang Nghỉ phép chỉ có tab "Đơn của tôi", không thấy đơn người khác.
   - **Bước duyệt (PM làm):** Thử Kế Toán không có quản lý trực tiếp, nên đơn tới "Cần duyệt (1)" của tài khoản quản trị công ty. PM từ chối kèm lý do.
   - H mở lại Nghỉ phép → Đơn của tôi: đơn thành nhãn **"Từ chối"**, dòng "Từ chối bởi <quản trị> · <lý do>".
   - "Đang chờ duyệt" về 0, "Còn lại" về 1 ngày: phép trả lại đúng.
2. **Kết cục:** **Đạt.**
   - Đơn đi đúng người: quản trị, vì không có quản lý trực tiếp.
   - Trạng thái đúng: chờ duyệt → từ chối, có lý do, phép trả lại.
   - Không tự duyệt được; nhân viên thường không thấy đơn người khác.
   - Chưa thử nhánh "duyệt" (chỉ thử "từ chối"). Không thử được "Nhân sự duyệt đơn người khác", vì công ty không có đơn nào khác.
3. **Chức năng:** Nghỉ phép (lịch tháng, danh sách đơn, gửi đơn, Đơn của tôi / Cần duyệt / Tất cả đơn).
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:**
   - Trang không nói đơn sẽ tới **ai** duyệt. Người gửi không biết hỏi ai. Mức **gây phiền**.
   - Nhân sự không tạo được đơn hộ cho người không có tài khoản (ví dụ thợ không dùng máy). Mức **gây phiền**.
   - Người không có quản lý trực tiếp: đơn rơi về quản trị công ty. Đúng, nhưng người gửi không được báo điều này.
6. **Đề xuất:**
   - Câu báo sau khi gửi ghi tên người duyệt, ví dụ "chờ <tên quản lý> duyệt".
   - Thêm "Tạo đơn hộ" cho người có quyền duyệt nghỉ. Phương án giữ như cũ: mỗi người tự gửi.
7. **Trao đổi:**
   - H nhờ PM xem bước duyệt, qua tin đánh thức.
   - PM thấy đơn ở "Cần duyệt (1)" của quản trị, từ chối, rồi nhắn lại.
   - H mở Đơn của tôi thấy kết quả. Chưa kiểm chuông của Thử Kế Toán có báo "bị từ chối" không.

## H5 — Báo cáo hằng ngày, nhận xét
**Lượt 1 · Thử Kế Toán (Nhân sự giả lập bằng quyền riêng)**

1. **Diễn biến:**
   - Nhân sự → Báo cáo hằng ngày. "Phiếu của tôi" báo: "Vai trò của bạn ở công ty này chưa có mẫu báo cáo hằng ngày".
   - Tab "Nhóm": "0/0 người đã nộp… Không có ai trong phạm vi bạn xem có mẫu báo cáo".
2. **Kết cục:** **Không thử được.** Công ty Phúc Đạt **chưa có mẫu báo cáo hằng ngày** cho vai nào, nên không gửi được phiếu, không có gì để nhận xét.
3. **Chức năng:** Báo cáo hằng ngày (Phiếu của tôi, Nhóm, CRM theo ngày).
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:**
   - Thiếu cấu hình mẫu. Trang **không nói ai, ở đâu** tạo mẫu. Mức **gây phiền**.
   - Ghi "thiếu cấu hình", không phải lỗi luồng.
6. **Đề xuất:** câu báo thêm "Nhờ quản trị tạo mẫu ở …", trỏ đúng trang.
7. **Trao đổi:** không cần.

## H6 — Lịch làm việc, ngày lễ, chấm công
**Lượt 1 · Thử Kế Toán (Nhân sự giả lập bằng quyền riêng)**

1. **Diễn biến:**
   - Nhân sự → Lịch làm việc & Ngày lễ. Báo "Cần quyền 'Sửa cơ cấu tổ chức' để thay đổi — đang xem".
   - Thời gian làm việc (mặc định): T2–T7 1 công, CN nghỉ; 08:00–17:00, nghỉ trưa 60 phút; "8 giờ/ngày · 6 công/tuần · 48 giờ/tuần".
   - Công chuẩn 2026: tháng 1 = 27, tháng 2 = 24, tháng 12 = 27. Đúng bằng số ngày trừ Chủ nhật; ngày lễ tính là ngày hưởng lương.
   - Ngày lễ 2026: Tết Dương lịch 01/01; Tết Nguyên đán 16–20/02; Giỗ Tổ 26/04 (CN) và nghỉ bù 27/04; 30/04; 01/05; Quốc khánh 01–02/09; Ngày Văn hoá Việt Nam 24/11. Có chọn năm 2025 / 2026 / 2027.
   - Menu **Chấm công** mờ, nhãn **"Sắp có"**.
2. **Kết cục:** **Đạt một phần.** Lịch làm việc và ngày lễ hiện đúng, khớp lịch 2026. **Bảng chấm công chưa có.**
3. **Chức năng:** Lịch làm việc & Ngày lễ; lịch tháng ở trang Nghỉ phép (có chú thích "Ngày lễ", "Đồng nghiệp vắng").
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:**
   - Chấm công chưa xây: ghi "chưa có", không phải lỗi.
   - Nhân sự không sửa được lịch làm việc (cần "Sửa cơ cấu tổ chức"). Mức **nhỏ**, tuỳ ý định phân vai.
6. **Đề xuất:** không.
7. **Trao đổi:** không cần.

## H7 — Nhân viên thường thử vào Phân quyền, Lương cả công ty
**Lượt 1 · Thử Lắp Đặt (Đội lắp) · chỉ xem**

1. **Diễn biến:**
   - Nhân sự → **Bảng lương & phiếu lương**: chỉ có tab "Phiếu lương của tôi", báo "Chưa có kỳ lương nào được chốt". **Không thấy bảng lương công ty.**
   - **Thuế, BH & Lương vùng**: xem được bảng lương tối thiểu vùng, mức đóng bảo hiểm, biểu thuế (thông tin chung, không có dữ liệu người). Gán vùng thì báo cần "Sửa cơ cấu tổ chức".
   - Hệ thống → **Phân quyền & Vai trò**: **mở được, chế độ chỉ đọc**. Thấy 14 vai, "27 người đang được gán", số thành viên mỗi vai, toàn bộ ma trận quyền. Không sửa được.
   - Hệ thống → **Cấu hình công ty**: mở được, chỉ đọc ("Cần quyền 'Sửa cơ cấu tổ chức'… đang xem ở chế độ chỉ đọc").
   - Hệ thống → **Thùng rác**: bị chặn ("Chỉ quản trị hệ sinh thái xem được thùng rác").
   - Trang chủ của Đội lắp còn hiện các mục Dự án, Hệ thống, Kế hoạch phòng ban.
2. **Kết cục:** **Đạt một phần.**
   - Lương cả công ty: bị chặn, **đạt**.
   - Phân quyền: **không bị chặn xem**, chỉ bị chặn sửa.
3. **Chức năng:** Bảng lương, Thuế BH, Phân quyền & Vai trò, Cấu hình công ty, Thùng rác.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:** Đội lắp xem được cả ma trận quyền và ai giữ vai nào. Không lộ tiền hay dữ liệu khách, nhưng khác "Đạt khi: bị chặn". Mức **nhỏ**, tuỳ ý định thiết kế: có thể cố ý cho xem để minh bạch.
6. **Đề xuất:**
   - Ẩn mục Phân quyền với vai không có quyền quản trị quyền.
   - **Phương án giữ như cũ:** cho xem chỉ đọc như hiện nay, chỉ ẩn số người mỗi vai.
7. **Trao đổi:** không cần.

## H8 — Dò dữ liệu HST khác
**Không thử được.** Không có tài khoản nào đăng nhập được ở HST khác Phúc Đạt (xem mục Đăng nhập ở đầu file).
Phép dò ngược (HST Đối tác dò Phúc Đạt) do phiên D làm (D1).

---

## Bảng tổng

| # | Tình huống | Tài khoản | Kết cục | Mức chỗ kẹt |
|---|---|---|---|---|
| — | Đăng nhập HST Mẫu | Nhân sự, Nhân viên Mẫu | Lỗi | gây phiền (dữ liệu dev) |
| H1 | Thêm hồ sơ, phòng, chức danh | Thử Kế Toán (NS giả lập) | Đạt một phần | gây phiền: 0 chức danh, Nhân sự không thêm được; vai "Nhân viên" mô tả lệch 54 quyền |
| H2 | Xem lương, CCCD, ngân hàng + nhật ký | Thử Kế Toán (NS giả lập) | Đạt một phần | nhỏ: không có chỗ xem nhật ký |
| H3 | Nhân viên xem hồ sơ đồng nghiệp | Thử Lắp Đặt | Đạt | nhỏ: tab lương bấm không ra gì |
| H4 | Đơn nghỉ, duyệt, không tự duyệt | Thử Kế Toán (NS giả lập) + PM duyệt | Đạt | gây phiền: không biết ai duyệt; không tạo đơn hộ |
| H5 | Báo cáo hằng ngày, nhận xét | Thử Kế Toán (NS giả lập) | Không thử được | gây phiền: công ty chưa có mẫu |
| H6 | Lịch làm việc, ngày lễ, chấm công | Thử Kế Toán (NS giả lập) | Đạt một phần | chấm công "Sắp có" |
| H7 | Nhân viên vào Phân quyền, Lương | Thử Lắp Đặt | Đạt một phần | nhỏ: Phân quyền xem được (chỉ đọc) |
| H8 | Dò HST khác | — | Không thử được | — |

**Số tổng:**
- 8 tình huống: Đạt 2 · Đạt một phần 4 · Không thử được 2 · Lỗi 0.
- Thêm 1 lỗi đăng nhập (dữ liệu dev).
- **Chặn việc: 0.** Không thấy lộ lương / CCCD cho nhân viên thường.

## Ba chỗ nặng nhất

1. **Thiếu cấu hình nền mà vai Nhân sự không tự gỡ được.**
   - Công ty có 0 chức danh; chưa có mẫu báo cáo hằng ngày; lịch làm việc cần "Sửa cơ cấu tổ chức".
   - Nhân sự lập hồ sơ được nhưng không gán chức danh; báo cáo ngày không chạy được.
   - Cần quản trị dựng sẵn, hoặc cho vai Nhân sự quyền cơ cấu tổ chức.
2. **Vai mặc định "Nhân viên" mô tả một đằng, quyền một nẻo.**
   - Mô tả "Xem hồ sơ đồng nghiệp", thật bật 54/72 quyền: CRM, Sản xuất, Lắp đặt, gồm cả "xem giá trị tiền" và "ghi đè cổng giao hàng" ở phạm vi bản thân.
   - Người làm Nhân sự gán vai cho người mới dựa vào mô tả, nên dễ cấp rộng hơn ý định.
   - Nên soát lại: đây là chỗ **quyền**, cần anh Hùng / pkmax-bit chốt.
3. **Đơn nghỉ không nói ai duyệt, Nhân sự không tạo đơn hộ được.**
   - Luồng duyệt / từ chối chạy đúng: không có quản lý trực tiếp thì đơn về quản trị. Nhưng người gửi không biết đơn đang chờ ai.
   - Kèm theo: hai tài khoản HST Mẫu không gắn hồ sơ, nên chưa thử được góc "nhân viên tự gửi đơn → quản lý trực tiếp duyệt" bằng hai người thật.
