# Vòng 6 — Điều phối / đội lắp: dùng thử từng trang và 6 tình huống

Ngày 05/12/2026 · nhánh `viec/pkmax-bit` `82ea782` (migration tới 530) · phiên vai đội lắp. Không sửa code, không migration, không commit.

## 1. Cách làm

| Phần | Cách | Ghi chú |
|---|---|---|
| Bấm thật trên giao diện | **Không làm được** | Khung trình duyệt của phiên này mở `localhost:5174` ra trang đăng nhập, không có phiên; không tự nhập mật khẩu (đã báo phiên điều phối). Kể cả đăng nhập `lapdat@qlcv2.test`: công ty đó **không bật Lắp đặt**, dev không có công ty nào bật Lắp đặt. |
| Phần A (trang) | **Đọc mã** giao diện: `pages/DieuPhoiLap.jsx`, `pages/LichLapTuan.jsx`, `components/module/khoi/KhoiSanXuat.jsx` (khối Lệnh lắp đặt), `KhoiLapDat.jsx`, `SuCo.jsx`, `NhanCanhBao.jsx`, `lib/dieuPhoiLap.js`, `lib/lapDat.js` | Chữ, bố cục, độ cao nút: theo mã, chưa nhìn bằng mắt |
| Phần B (tình huống) | **PGlite** 228 migration 001…530, **0 lỗi** (`--skip 111`). Người giả: Bán (Sale, người đứng thay kế toán = quản trị công ty bán), Xưởng (quản đốc), Lắp A (điều phối + 2 người vai Đội lắp đặt), Lắp B (điều phối); 5 chuỗi deal → SX → Lắp đặt | File tạm `database/tests/zz_ca_v6lap.test.sql` **đã xoá**. Mã kết quả (L1_…, L6_…) ghi ở cột bằng chứng |

## 2. Phần A — từng trang

| Trang | Việc đã thử | Kết quả | Vướng gì | Mức |
|---|---|---|---|---|
| **Bảng điều phối đội** `/modules/ldvc/dieu-phoi` | Xem tuần, kéo thẻ "Lấy" sang ngày khác (mở hộp Đổi, đổi lịch đã hẹn bắt lý do — 470), đổi đội, đặt giờ lắp (496), kéo thẻ "Lắp" sang ngày khác (mở hộp xin Sale dời — 496), màn hẹp (danh sách theo ngày, nút "Chuyển sang…" 44 px) | Được nhưng vướng | (a) Hộp Đổi vẫn gửi **3 lệnh nối tiếp** (lịch lấy hàng → giờ lắp → đội): lệnh sau lỗi thì lệnh trước đã lưu, tin đã gửi. (b) "Đội" vẫn = **một người phụ trách**; ô chọn đội liệt kê mọi người công ty; không có sức chứa đội. (c) Thẻ trên bảng **không có địa chỉ** (`tra_lap_dat` không trả địa chỉ). (d) Nhãn "Chưa qua cổng" / "Tạm dừng" có (506) ✅ | gây phiền |
| **Lịch lắp tuần** `/modules/ldvc/lich-lap` | Xem tuần, lọc người, nhãn cảnh báo | Được | Không địa chỉ, không giờ lắp theo đội khác ngoài giờ trên thẻ | nhỏ |
| **Thẻ Lắp đặt — khối Lệnh lắp đặt** (`?record=`) | Tiếp nhận; lịch lấy hàng (nút Lưu, lý do 470); Xem SĐT (nhật ký); địa chỉ lắp / số đo / mã màu chỉ đọc (497); tình hình lắp: đơn làm lại đang chờ, sự cố mở, các lần giao không thành + nút "Giao không thành…" (495); xin Sale dời ngày lắp; cổng giao hàng | Được nhưng vướng | (a) Không nút **chỉ đường** / bản đồ, không ô **người nhận tại công trình**. (b) Không có **"Báo lắp xong"** cho đội (đội vai Đội lắp đặt không có quyền chốt → không tự kết thúc; đã thống nhất vòng 5: đội báo xong, Sale nghiệm thu — chưa làm). (c) Không biên bản giao nhận / tem kiện (TRÌNH). (d) Không nút "Trả lệnh" (TRÌNH) | gây phiền |
| **Thẻ Lắp đặt — Sự cố** (khối Phát sinh) | Báo sự cố: chọn mức (tại chỗ / ảnh hưởng / thiếu-sai hàng) + ô **"Cần xưởng xử lý"** (507) + ảnh vào Tệp; đóng sự cố kèm cách xử lý; không xoá được | Được | Ảnh không bắt buộc với hư hại tài sản khách; chưa có ô **bên gây ra / bên chịu** (TRÌNH) | nhỏ |
| **Thẻ Lắp đặt — Việc** | Như cũ (danh sách việc, minh chứng) | Được | — | — |
| **Kanban Lắp đặt** `/modules/ldvc` | Kéo thẻ: nhảy qua cổng bị chặn (460) → hộp ghi đè; kéo vào cột nghiệm thu khi còn việc mở → hộp lý do (495); nhãn cảnh báo trên thẻ (506) | Được | Ghi đè cổng vẫn do **điều phối tự bấm** (xin – duyệt chưa làm, TRÌNH) | gây phiền |
| **Chuông thông báo** | Tin theo từng việc (PGlite, mục 3) | Được | Tin đúng người ở cả 6 tình huống; xem mục 3 | — |

## 3. Phần B — 6 tình huống (PGlite)

### L1 — Nhận lệnh, giao đội, đặt giờ lắp, đặt lịch lấy hàng
- **Diễn biến:** điều phối tiếp nhận → đổi phụ trách thẻ sang đội (`sua_ban_ghi`) → `dat_gio_lap_the` 08:00 (496) → đặt giờ lấy hàng lần đầu (không cần lý do) → đổi ngày lấy hàng đã hẹn **không** lý do: chặn "Đổi lịch lấy hàng đã hẹn cần ghi lý do" → có lý do: OK (470). Sale xem `doi_lap_ngay` (496): "đội X đã có 0 đơn ngày này".
- **Tin:** đội nhận "Bạn được giao đội lắp…", "Giờ lắp…", "Ngày lấy hàng…"; Sale nhận giờ lắp + ngày lấy hàng; xưởng nhận ngày lấy hàng; điều phối (người bấm) không tự nhận ✅.
- **Kết cục:** **tự giải quyết trong hệ thống.**
- **Còn thiếu:** đội là một người (không nhóm, không sức chứa) nên "đội X có N đơn" chỉ đếm theo một người.

### L2 — Sáng ngày giao, cổng tiền chưa qua
- **Diễn biến:** đổi lịch lấy hàng thành ngày mai (có lý do) → lịch lắp trả `canh_bao: {chua_qua_cong: true}` (506) → kéo thẻ nhảy qua cột cổng: chặn (460) → kéo vào cột cổng: chặn "Chưa qua cổng giao hàng…" → điều phối **ghi đè** (lý do ≥ 10 ký tự): OK.
- **Tin:** Sale + người chốt tiền công ty bán nhận "Ghi đè cổng giao hàng…" (460, 500) ✅; đội nhận đổi ngày lấy hàng.
- **Kết cục:** **tự giải quyết** — nhưng đúng là chỗ vòng 5 bốn vai đã thống nhất KHÔNG để điều phối tự quyết: điều phối chỉ "xin mở cổng", kế toán (vắng thì Sale) duyệt trong hạn 2 giờ. Phần này TRÌNH, chưa làm.
- **Còn thiếu:** xin – duyệt mở cổng; người trực duyệt 6–7 giờ sáng (TRÌNH).

### L3 — Giao không thành (khách vắng)
- **Diễn biến:** thẻ qua cổng (đã thu cọc) → `giao_khong_thanh(thẻ, 'xuong', 'Khách vắng nhà, gọi không được', ngày mới)` (495) → thẻ lùi về cột "Lên lịch giao" (trước cổng), ngày lấy hàng cũ bị thay bằng ngày mới, giờ lấy hàng xoá; `tinh_hinh_lap` ghi lần 1 (ngày cũ, hàng về xưởng, lý do, người) → giao lần 2: qua cổng lại được.
- **Tin:** Sale ("… lùi …" + "Giao không thành lần 1…"), xưởng (hàng về xưởng) ✅. Kế toán không nhận (đúng: không có tiền).
- **Kết cục:** **tự giải quyết trong hệ thống.**
- **Còn thiếu:** biên bản ngược khi hàng về xưởng (xưởng kiểm, ký, ảnh) và trạng thái thẻ SX "hàng chở về" (đã thống nhất với xưởng vòng 5); phí chuyến hỏng chưa có chỗ ghi đúng (sổ chi, TRÌNH).

### L4 — Sự cố công trình cần xưởng xử lý → đơn làm lại
- **Diễn biến:** đội báo sự cố mức "ảnh hưởng", **cần xưởng = có** (507): "Cánh tủ trên số 2 lệch bản lề, cần làm lại" → quản đốc thấy trong `su_co_cho_xuong` → bấm `tao_don_lam_lai` (495) → đơn SX con được tạo, nối sự cố → đội thấy "Đơn làm lại đang chờ" trên thẻ Lắp đặt (`tinh_hinh_lap.don_cho` = 1).
- **Tin:** quản đốc "Sự cố cần xưởng xử lý…" ✅; Sale "Sự cố…" ✅; sau khi tạo đơn: đội, điều phối, Sale nhận "Đã tạo đơn làm lại…" ✅.
- **Lần lắp 2 cho đơn làm lại:** đơn tạo từ nút "Tạo đơn làm lại" **không có ngày lắp riêng** (`lap_rieng` = null, ngày lắp = ngày lắp deal). Bàn giao Lắp đặt cho đơn đó với ngày lấy hàng sau ngày lắp deal → **chặn** "Ngày lấy hàng 30/12 sau ngày lắp 25/12".
  Đường đi: Sale dời ngày lắp deal (thẻ Lắp đặt lần 1 đã nghiệm thu nên không bị kéo theo), hoặc xưởng tạo đơn bằng hộp "Đơn phát sinh" có ngày lắp riêng (491/520/530) thay cho nút "Tạo đơn làm lại".
- **Kết cục:** **phải nhờ vai khác** (Sale dời ngày lắp, hoặc xưởng chọn đúng đường tạo đơn).
- **Còn thiếu:** nút "Tạo đơn làm lại" (495) cho chọn **ngày lắp lần 2** như hộp "Đơn phát sinh" (520/530).

### L5 — Đổi đội giữa chừng, rồi đổi đơn vị lắp
- **Đổi đội (cùng công ty):** đội 1 → đội 2: OK (496). Đội 1 nhận "Bạn không còn đi…", **mất quyền xem thẻ** (Xem SĐT: "Không có quyền xem thẻ này"; lịch không còn thẻ) ✅. Đội 2 nhận "Bạn được giao đội lắp…", xem SĐT được ✅. → **tự giải quyết.**
- **Đổi đơn vị sau khi đã tiếp nhận:** Sale `doi_don_vi_lap` → chặn "Đơn vị lắp đã tiếp nhận lệnh — nhờ điều phối"; điều phối không có hàm nào để trả lệnh. → **bế tắc** (chỉ quản trị sửa tay). "Trả lệnh" đã thống nhất 4 vai, nằm trong TRÌNH (đổi đơn vị không tại chỗ).
- **Đổi đơn vị khi chưa tiếp nhận** (giả lập bằng cách xoá dấu tiếp nhận): OK. Đội 2 của Lắp A **mất quyền** thẻ, SĐT, lịch ✅ (526, 528). Đội 2 + điều phối Lắp B nhận "Sale đổi đơn vị lắp — Lắp A → Lắp B — lý do…" ✅.
  **Nhưng điều phối Lắp B đọc `chi_tiet_ban_ghi` thấy `gia_tri` = 2.000.000** — giá trị thẻ (phí VC-LĐ) bên bán đặt với Lắp A **lộ sang Lắp B**. Lỗ này đã báo ở vòng 2 (`../doi-lap.md`), vẫn còn ở 530.
- **Kết cục:** đổi đội **tự giải quyết**; đổi đơn vị sau tiếp nhận **bế tắc**; đổi đơn vị trước tiếp nhận chạy nhưng **lộ giá giữa hai công ty**.
- **Còn thiếu:** "Trả lệnh"; đổi đơn vị không tại chỗ (kết thúc thẻ cũ, thẻ mới giá trị trống) — TRÌNH. Tối thiểu làm ngay được: `doi_don_vi_lap` xoá `ban_ghi_nhay_cam.gia_tri` khi đổi công ty (SIẾT, không nới).

### L6 — Lắp xong còn việc mở: nghiệm thu có lý do
- **Diễn biến (cùng thẻ L4, còn đơn làm lại + sự cố mở):** đội kéo thẻ vào cột nghiệm thu → chặn "Cần quyền Chốt / thắng" (vai Đội lắp đặt không chốt — đúng thiết kế). Điều phối kéo → chặn mềm "Còn việc chưa xong trước nghiệm thu: 1 đ…" (495) → lý do ngắn: chặn → lý do đủ ("Khách ký nhận phần đã lắp, cánh số 2 lắp lần sau"): OK, thẻ kết thúc.
- **Tin:** Sale + quản đốc nhận "Nghiệm thu … khi còn việc mở" kèm lý do ✅.
- **Kết cục:** **tự giải quyết** (điều phối).
- **Còn thiếu:** theo thống nhất vòng 5: đội "Báo lắp xong" (ảnh) → thẻ "Chờ Sale nghiệm thu" → **Sale** nghiệm thu với khách. Hiện người nghiệm thu là điều phối, đội không có nút báo xong.

## 4. Chấm cuối — hệ thống đủ cho điều phối / đội lắp tự giải quyết chưa

| Việc | Đủ / thiếu | Thiếu gì | Mức |
|---|---|---|---|
| Nhận lệnh, tiếp nhận, giao đội | Đủ | Đội = một người, không nhóm / sức chứa | gây phiền |
| Lịch lấy hàng, giờ lắp, trùng lịch theo buổi | Đủ | Hộp Đổi 3 lệnh nối tiếp (lưu dở) | gây phiền |
| Biết trước thẻ chưa qua cổng | Đủ (506) | — | — |
| Qua cổng khi khách chưa trả đủ | Đủ về thao tác, **sai người quyết** | Xin – duyệt mở cổng (kế toán / Sale), hạn 2 giờ, người trực sáng sớm | gây phiền · TRÌNH |
| Giao không thành, giao lại | Đủ (495) | Biên bản ngược, "hàng chở về" ở thẻ SX; phí chuyến hỏng | gây phiền · TRÌNH (phí) |
| Báo sự cố, báo xưởng, đơn làm lại | Đủ (471, 495, 507) | Bên gây ra / bên chịu (TRÌNH); ảnh bắt buộc khi hư hại | nhỏ |
| Lắp lần 2 cho đơn làm lại | **Thiếu** | Nút "Tạo đơn làm lại" không có ngày lắp lần 2 → bàn giao Lắp đặt bị chặn, phải nhờ Sale / đi đường khác | gây phiền |
| Đổi đội | Đủ (496, 526, 528) | — | — |
| **Đổi đơn vị sau khi đã tiếp nhận** | **Thiếu** | Không có "Trả lệnh"; Sale bị chặn, điều phối không có đường → chỉ quản trị sửa tay | **chặn việc** |
| **Đổi đơn vị: giá giữa công ty** | **Sai** | Đơn vị mới thấy giá trị thẻ của đơn vị cũ | **CHẶN (lộ dữ liệu giữa công ty)** |
| Nghiệm thu khi còn việc mở | Đủ (495) | Đội "Báo lắp xong", Sale nghiệm thu (thống nhất vòng 5) | gây phiền |
| Thông tin ngoài công trình | Thiếu một phần | Địa chỉ trên lịch / bảng điều phối, chỉ đường, người nhận tại công trình | gây phiền |
| Biên bản giao nhận, tem kiện | Thiếu | (TRÌNH) | gây phiền |

**Số chỗ "chặn việc": 1** (đổi đơn vị lắp sau khi đội đã tiếp nhận — bế tắc).
Thêm **1 lỗ CHẶN về dữ liệu** (không chặn việc nhưng phải sửa trước khi chạy thật): đổi đơn vị lắp làm đơn vị mới thấy giá của đơn vị cũ.

## 5. Dữ liệu `[THỬ-V6-LAP]` đã tạo trên dev

**Không có.** Không đăng nhập được, không tạo gì trên dev. Toàn bộ dữ liệu thử ở PGlite (bộ nhớ, đã ROLLBACK).

## 6. Bấm thật 05/12

**Tài khoản trong khung trình duyệt:** `lapdat@qlcv2.test` ("Thử Lắp Đặt", vai Đội lắp đặt), hệ sinh thái **Nhôm Kính Phúc Đạt**, chỉ **một** công ty ("Công ty Nhôm Kính Phúc Đạt").
Công ty này **không bật Lắp đặt – Vận chuyển** (menu: Trang chủ, Nhân sự, Không gian chung, Sự kiện – Lịch lắp đặt, Kế hoạch phòng ban, Hệ thống; ô chọn công ty chỉ có một công ty).
→ **Không bấm thật được Phần A cho các trang Lắp đặt và không bấm được L1–L6**: không có thẻ Lắp đặt, không có CRM để Sale bàn giao vào công ty này,
và việc bật Lắp đặt cho công ty là việc của quản trị (không tự làm). Kết luận Phần A / B ở mục 2–4 vẫn là đọc mã + PGlite.

| Trang | Kết quả bấm | Khác gì so với đọc mã | Vướng giao diện | Mức |
|---|---|---|---|---|
| Trang chủ (App Hub) `/dashboard` | Mở được ô phân hệ; sau đó vùng chính hiện **"Lỗi máy chủ"** — `GET /api/tong-quan?cong_ty_id=…` trả **500** (gọi lại bằng tay vẫn 500) với tài khoản vai Đội lắp đặt | Đọc mã không thấy; chỉ thấy khi bấm | Người đội lắp mở app thấy chữ "Lỗi máy chủ" ngay trang đầu | gây phiền |
| Bảng điều phối `/modules/ldvc/dieu-phoi` | "Công ty đang chọn chưa dùng module Lắp đặt – Vận chuyển." | Đúng như mã | Chữ "module" (CLAUDE.md mục 4: nói "phần" / "bảng"); không gợi ý phải làm gì (nhờ quản trị bật) | nhỏ |
| Lịch lắp tuần `/modules/ldvc/lich-lap` | Lần đầu vẽ khung lịch "0 lượt giao / lắp" + nút "Bảng điều phối đội", **rồi** mới đổi sang "chưa dùng module Lắp đặt" (màn điện thoại) | Mã kiểm phần đã bật sau khi tải danh sách phần → nháy khung lịch trước | Nháy nội dung sai trong lúc tải | nhỏ |
| Kanban Lắp đặt `/modules/ldvc` | Vùng chính **trống**, không câu báo nào | — | Trang trắng, người dùng không biết vì sao | nhỏ |
| Hạn `/du-an/han` | Mở được (gõ đường dẫn): ba tab Sắp tới / Đề nghị đổi hạn / Lịch sử gia hạn, "Không có mốc nào…" | Đúng như mã | **Không có mục "Hạn" trong menu** của tài khoản này — đội lắp chỉ tới được khi biết đường dẫn | gây phiền |
| Chuông thông báo | Bấm mở: "Chưa có thông báo" | Đúng (tài khoản chưa nhận tin nào) | Bấm lần đầu bằng chuột đôi khi đóng / mở ngay (bấm hai lần mới thấy bảng) | nhỏ |
| Sự kiện – Lịch lắp đặt `/modules/su_kien` | Mở được (Kanban chung, 0 thẻ); có ô tiền "Giá trị đang theo", "Đã chốt tháng này" | Phần chung, không phải Lắp đặt – Vận chuyển | Ô tiền hiện cho vai đội lắp (đang 0 đ) — đã ghi ở vòng 2 | nhỏ |
| Màn điện thoại 375 px | Không cuộn ngang; thanh dưới có Trang chủ / Không gian chung / Thêm / Sự kiện / Kế hoạch | — | Chữ thanh dưới bị cắt ("Không gian …", "Sự kiện – Lị…") | nhỏ |

**Không có chỗ "chặn việc" mới** từ phần bấm thật (chỉ thấy được các trang ngoài Lắp đặt). Tổng chặn việc của vòng 6 vẫn là **1** (mục 4) + 1 lỗ CHẶN dữ liệu.

**Để bấm thật được phần Lắp đặt:** quản trị bật Lắp đặt – Vận chuyển cho một công ty **cùng hệ sinh thái** với bên bán (Sale) và xưởng, gắn `lapdat@qlcv2.test`
vào công ty đó với vai Đội lắp đặt hoặc Điều phối VC – LĐ; khi đó mới có thẻ Lắp đặt từ deal của Sale.

**Dữ liệu `[THỬ-V6-LAP]` đã tạo trên dev:** không có (không bấm nút ghi nào).
