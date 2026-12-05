# Vòng 6 — vai Quản đốc xưởng

Ngày 05/12/2026. Mã `viec/pkmax-bit` 82ea782 (dev đã áp 403–530). Tài khoản thử "Thử Sản Xuất", vai Quản đốc xưởng, Nhôm Kính Phúc Đạt.
Không sửa code, không migration, không commit, không tạo dữ liệu dev.

## 1. Cách làm

- **Bấm thật: KHÔNG làm được.** Khung trình duyệt của phiên này đã hết phiên đăng nhập (mở `/modules/san_xuat` bị chuyển về `/login`,
  không còn token). Theo luật vòng 6: không tự nhập mật khẩu; đã báo phiên điều phối lúc bắt đầu; kiểm lại cuối buổi vẫn chưa đăng nhập.
- Thay bằng:
  - **Đọc mã** giao diện các trang xưởng (`ModulePage` → `Kanban.jsx`, `ChiTietBanGhi.jsx`, `KhoiSanXuat.jsx`, `HangMucSx.jsx`, `HopSxCon.jsx`,
    `TamDungLenh.jsx`, `NhanCanhBao.jsx`, `KeHoachXuong.jsx`, `DuAnHan.jsx`, `ChuongThongBao.jsx`, `NhacXuong.jsx`, `DaiTiepNhan.jsx`) và
    mô tả đầu các migration 466, 485–487, 490–492, 505–506, 520–522, 525, 527, 530; commit giao diện **5071e87 (C-37 màn xưởng và điện thoại)**.
  - **PGlite** (migration 001…530, `--skip 111`): chạy lại 7 test sẵn có dựng đúng vai quản đốc (`quan_doc_xuong`), có cả trường hợp **xưởng khác công ty**:
    490, 505, 506, 520, 521, 522, 530 → **7 đạt / 0 lỗi; 0 migration lỗi**. Kết luận về quyền dưới đây lấy từ các khẳng định của các test đó.
- Vì không bấm: cột "Kết quả" Phần A chấm theo mã ("có trong mã"), **chưa nhìn chữ, bố cục, tốc độ**. Không tạo dữ liệu `[THỬ-V6-XUONG]`,
  không nhờ vai Sale dựng deal (không có tài khoản đăng nhập để thao tác trên deal đó).

## 2. Phần A — từng trang (đọc mã)

| Trang | Việc đã thử | Kết quả | Vướng gì | Mức |
|---|---|---|---|---|
| Kanban Sản xuất `/modules/san_xuat?view=kanban` | Xem lệnh mới, nhãn trên thẻ, chuyển cột (mã) | Có trong mã | Nhãn "Tạm dừng · lý do" (506) và "Sau ngày lắp" (C-37) trên thẻ. Màn cảm ứng có nút "Chuyển sang…" / "Bình luận" cao 44 px (C-37) — vòng 1 thiếu. Nhảy cột phải qua việc chặn của cột bị bỏ qua (485). **Nhãn tạm dừng không có với thẻ ở công ty khác deal** (506 ghi rõ) | gây phiền (xưởng khác công ty) |
| Chi tiết thẻ SX — Lệnh sản xuất | Tiếp nhận, xem đơn bán, ngày lắp, hạng mục, màu | Có trong mã | Dải "Chưa tiếp nhận lệnh · [Tiếp nhận]" ở đầu thẻ, ngoài tab (C-37 `DaiTiepNhan`) — vòng 1 bị khuất trên điện thoại. Hạng mục theo **hoá đơn chính mới nhất** (490), không giá; ghi được **màu / mã vật liệu** từng hạng mục (491). Chữ "Đơn bán #…" thay "Deal #…". **Vẫn chép nguyên mô tả deal** sang thẻ (490 ghi "không đổi, TRÌNH") → ghi chú tiền / cọc của Sale vẫn tới xưởng | gây phiền (lộ ghi chú tiền) |
| Chi tiết thẻ SX — Vật tư | Xem trạng thái đơn mua, mua tiếp yêu cầu "tạm dừng", huỷ yêu cầu | Có trong mã | Hiện mã đơn, trạng thái đơn, ngày hẹn giao (492), không giá, không NCC. Nút "Mua tiếp" cho yêu cầu "Tạm dừng" (492). Quản đốc **không đổi được ngày hẹn giao** (chỉ người mua — đúng). Yêu cầu tự tạo có ngày cần = ngày hoàn thiện (490) | nhỏ |
| Chi tiết thẻ SX — Việc | Thêm việc, checklist, minh chứng | Có trong mã (chưa nhìn) | C-37: ô "Thêm mục" giữ con trỏ khi lưu; nút "Chụp ảnh"; ẩn chữ Ctrl+V trên cảm ứng — ba lỗ vòng 1 có bản sửa. Việc tạo tay vẫn không đặt được "chặn chuyển cột" (chỉ việc mẫu) — không đọc thấy bản sửa | nhỏ |
| Kế hoạch xưởng `/modules/san_xuat/ke-hoach` | Xếp ngày xong | Có trong mã (không đổi lớn) | Ngày hoàn thiện tự lùi Chủ nhật / lễ (466). Lưới 7 cột vẫn cuộn ngang trên điện thoại; thanh đáy điện thoại có lối "Kế hoạch" (C-37) | nhỏ |
| Hạn `/du-an/han` | Xem mốc sắp tới, đề nghị đổi hạn | Có trong mã | Người không xem được CRM vào "Dự án" thì vào thẳng Sản xuất (C-37). Trang Hạn chưa đọc thấy thêm ngày hoàn thiện / ngày lắp cho xưởng (lỗ vòng 1) — **chưa kiểm được trên màn** | gây phiền (chưa chắc) |
| Chuông thông báo | Tin lệnh mới, tạm dừng, đổi ngày lắp, vật tư | Có trong mã | Quản đốc có khối **"Xưởng cần xử lý"** (lệnh chưa tiếp nhận, thẻ quá hạn — C-37). Tin tới quản đốc khi thẻ chưa phụ trách: lệnh mới (466), đổi ngày lắp (492), đơn con (491), tạm dừng (505), đổi xưởng (522). Tin bỏ SĐT với người không xem deal (527) | nhỏ |

## 3. Phần B — sáu tình huống

### X1. Nhận thẻ mới bàn giao, cọc chưa thu: tiếp nhận, gán phụ trách, xem hạng mục (466, 490)
- **Diễn biến (mã + test 490):** Sale bàn giao khi đợt cọc đã tới hạn chưa thu → hệ thống bắt **lý do cọc**, có lý do thì bàn giao được (mềm);
  báo người xem tiền công ty bán, ghi dòng thời gian deal. Thẻ SX: phụ trách = người mặc định cột đầu; chưa cài thì quản đốc nhận tin "Lệnh sản xuất mới …
  chưa có người phụ trách". Quản đốc bấm Tiếp nhận ở dải đầu thẻ, gán phụ trách (Thông tin → Phụ trách), xem hạng mục theo hoá đơn, ghi màu.
- **Kết cục:** tự giải quyết được phần **nhận lệnh**. Phần **cọc: không biết**.
- **Còn thiếu:** test 490 khẳng định *"xưởng (công ty khác) và chính Sale không nhận tin cọc"*. Trên thẻ SX **không có dòng "Cọc: đã / chưa xác nhận"**
  (X-20, TRÌNH). Thứ duy nhất nói về cọc vẫn là mô tả deal chép sang (có thể ghi sai "đã cọc"). Xưởng không biết có nên mua vật tư.

### X2. Thiếu vật tư: trạng thái đơn mua, đơn mua bị huỷ, yêu cầu "tạm dừng" (492, 521)
- **Diễn biến (test 490 phần 492, 521):** tin "đã đặt mua" tới **phụ trách thẻ + người tạo**; xưởng thấy trạng thái đơn + ngày hẹn giao (không giá, không NCC);
  người mua đổi ngày hẹn giao đơn đã gửi phải có lý do, **xưởng nhận tin**; người mua huỷ đơn → yêu cầu **"tạm dừng"** (không về "chờ mua"), báo phụ trách + người tạo;
  quản đốc bấm "Mua tiếp" → "chờ mua", báo người mua. Đơn nháp có yêu cầu đang tạm dừng **không gửi được** (521).
- **Kết cục:** tự giải quyết được trong hệ thống (cùng công ty). Thành viên chéo công ty không thấy thêm, không mua tiếp (đúng thiết kế).
- **Còn thiếu:** NCC giao sai / đổi hàng / trả NCC / kho dư (K-21, TRÌNH). Quản đốc vẫn không vào trang Thu mua (đúng quyền), chỉ thấy trên thẻ.

### X3. Cắt sai, phải làm lại: đơn làm lại có hạng mục và ngày lắp riêng (491, 520, 530)
- **Diễn biến (test 490 phần 491, test 520, 530):** Thao tác → Đơn phát sinh: chọn **hạng mục của thẻ gốc** (chỉ của chính thẻ đó), thêm dòng mới (giá luôn 0),
  **ngày lắp lần 2** (không ở quá khứ), **hạn** (không sau ngày lắp). Đơn con chưa phụ trách → quản đốc nhận tin. Sale đổi ngày lắp deal: thẻ chính dời,
  **đơn làm lại giữ ngày riêng**, không nhận tin sai (520). Thẻ Lắp đặt của đơn làm lại lấy ngày riêng (530).
- **Kết cục:** tự giải quyết được.
- **Còn thiếu:**
  - **Không sửa được ngày lắp riêng sau khi tạo** (520 ghi rõ: "chưa có đường", mô hình nhiều lần lắp là TRÌNH). Khách đổi ngày lắp lần 2 → **bế tắc**
    (phải huỷ đơn làm lại, tạo đơn mới). → **chặn việc**.
  - Chưa có **loại** "làm lại / bảo hành" và **bên gây ra** trên đơn (X-07, X-08 — TRÌNH). Mua lại vật tư vẫn không gắn với lỗi.

### X4. Trễ 3 ngày: gia hạn thẻ qua ngày lắp, chọn bên gây trễ (465, 467)
- **Diễn biến (mã):** gia hạn ở Thông tin hoặc gia hạn theo phát sinh (465: bắt chọn bên khách / nội bộ / bên thứ ba, mỗi phát sinh một lần).
  Hạn mới sau ngày lắp → Sale nhận tin "Xưởng gia hạn … sau ngày lắp" (467), tin **gấp** (481 `dat_gap_tien`). Đề nghị đổi hạn chờ quá 24 giờ → báo quản lý người duyệt (487).
- **Kết cục:** tự làm được; Sale được báo đúng.
- **Còn thiếu:** vẫn là "báo", không thành **đề nghị Sale phải trả lời** (X-09, TRÌNH D4). Bên gây trễ chưa có "xưởng" riêng ("nội bộ" gộp Sale / xưởng / đội lắp).

### X5. Sale tạm dừng lệnh giữa chừng (505, 506)
- **Diễn biến (test 505, 506):** Sale bấm "Tạm dừng lệnh" ở deal (lý do: chờ cọc / khách hoãn / khách bớt / khách báo huỷ). Thẻ SX **cùng công ty**:
  nhãn "Tạm dừng · lý do" trên Kanban + dải trên thẻ; **không chuyển cột** ("Lệnh đang tạm dừng (Chờ cọc)…"), **không thêm vật tư**; vật tư chờ mua → tạm dừng;
  báo quản đốc + người mua. Mở lại (bắt lý do) → hết khoá, vật tư về chờ mua, báo quản đốc. Quản đốc **không tự dừng / mở** được (chỉ ở deal).
- **Kết cục:** cùng công ty: hệ thống lo đủ. **Xưởng khác công ty: bế tắc** — test 505 khẳng định *"CHÉO: thẻ ở xưởng B không khoá, vật tư ở B giữ nguyên,
  không báo quản đốc B, thẻ ở B chuyển cột được, không nhãn"*. Xưởng khác công ty làm tiếp, mua tiếp cho lệnh đã dừng mà không ai báo. → **chặn việc** (với xưởng khác công ty; TRÌNH phiếu 1.5).
- **Còn thiếu:** nhắc Sale khi dừng quá 7 ngày (505 chưa làm); "chờ cọc chỉ kế toán gỡ" (vai Kế toán chưa có); ghi "phần đã làm" khi dừng (X-06, TRÌNH).

### X6. Sale đổi xưởng (522)
- **Diễn biến (test 522, mã 295):** Sale đổi xưởng **chỉ khi xưởng cũ chưa tiếp nhận**, chưa kết thúc, chưa việc nào xong, có lý do. Yêu cầu vật tư đi theo thẻ
  sang xưởng mới (hàng hoá riêng xưởng cũ bỏ liên kết, giữ tên); xưởng cũ đã đặt / nhận vật tư thì **chặn**, nhờ xưởng cũ huỷ đơn trước. Báo quản lý Sản xuất
  xưởng mới (thẻ chưa phụ trách) và phụ trách / quản lý xưởng cũ, tin ghi số yêu cầu đã chuyển.
- **Kết cục:** trước tiếp nhận: tự giải quyết được, đúng người được báo.
- **Còn thiếu:** **sau khi xưởng đã tiếp nhận**, Sale không đổi được ("nhờ xưởng chuyển công ty"). Xưởng tự "Chuyển công ty" thì **không qua Sale duyệt**,
  không có chỗ ghi phần đã làm / chi phí dở dang để đòi, không chuyển được vật tư đã đặt. → phải làm ngoài hệ thống (thoả thuận miệng) — gây phiền.

## 4. Chấm cuối: hệ thống đủ cho quản đốc tự giải quyết chưa

| Việc | Đủ / thiếu | Thiếu gì | Mức |
|---|---|---|---|
| Thấy lệnh mới, tiếp nhận, gán phụ trách | Đủ | — (466, C-37 dải Tiếp nhận, khối "Xưởng cần xử lý") | — |
| Đọc hạng mục, màu, ngày lắp | Đủ một phần | Hạng mục theo hoá đơn có (490), màu ghi được (491); **mô tả deal vẫn chép sang** (lộ ghi chú tiền), số đo chưa là trường | gây phiền |
| Biết cọc / có nên mua vật tư | **Thiếu** | Không có dòng "Cọc: đã / chưa"; tin cọc không tới xưởng (490) | gây phiền |
| Theo dõi vật tư, đơn mua | Đủ (cùng công ty) | NCC giao sai / trả NCC / kho dư chưa có | nhỏ |
| Làm lại có hạng mục, ngày lắp riêng | Đủ một phần | **Không sửa được ngày lắp riêng sau khi tạo** | **chặn việc** |
| Gia hạn, báo Sale | Đủ | Chưa thành đề nghị; chưa có bên "xưởng" | nhỏ |
| Bị tạm dừng (cùng công ty) | Đủ | Nhắc dừng lâu, phần đã làm | nhỏ |
| Bị tạm dừng (xưởng khác công ty) | **Thiếu** | Không khoá, không nhãn, không báo | **chặn việc** |
| Bị đổi xưởng trước tiếp nhận | Đủ | — | — |
| Bị đổi xưởng sau tiếp nhận / xưởng tự chuyển | **Thiếu** | Không qua Sale, không ghi phần đã làm, vật tư đã đặt không chuyển | gây phiền |
| Màn điện thoại cho thợ | Có trong mã (C-37) | **Chưa nhìn được** (không đăng nhập) | — |

**Số chỗ "chặn việc": 2** — (1) không sửa được ngày lắp riêng của đơn làm lại sau khi tạo (X3); (2) tạm dừng lệnh không tới thẻ ở xưởng khác công ty (X5).
Cả hai đều đã được chính migration ghi là chờ trình anh Hùng (mô hình nhiều lần lắp; thẻ công ty khác — phiếu 1.5).

## 5. Dữ liệu `[THỬ-V6-XUONG]` đã tạo trên dev

**Không có.** Không đăng nhập được nên không bấm, không nhờ Sale dựng deal. PGlite chạy test sẵn có (ROLLBACK), không thêm file test.

## 6. Bấm thật 05/12

Sau khi người dùng đăng nhập lại "Thử Sản Xuất – Quản đốc xưởng" (khung trình duyệt của phiên này, `http://localhost:5174`).
Thao tác bằng nút giao diện; vài chỗ điền ô bằng mã trong trang (cùng lệnh nút gọi). Màn điện thoại: giả lập 375 × 812.

### 6.1 Phần A — từng trang

| Trang | Kết quả bấm | Khác gì so với đọc mã | Vướng giao diện | Mức |
|---|---|---|---|---|
| Kanban Sản xuất (máy tính) | Được | Đúng mã: nhãn đỏ "Sau ngày lắp" trên thẻ quá ngày lắp; thanh bên thêm "Việc của tôi" | Khối số liệu còn ô "Khách đang chờ — khách nhắn chưa trả lời" (chữ của CRM) trên trang xưởng. Console: một lỗi 401 lúc vào trang (trước khi tải xong phiên), không lặp lại | nhỏ |
| Kanban Sản xuất (375 px) | Được | Đúng mã C-37: số liệu gọn một hàng cuộn ngang, thẻ đầu thấy ngay màn đầu, nút **"Chuyển sang…" cao 44 px luôn hiện**, thanh đáy cố định **Trang chủ · Sản xuất · Thêm · Kế hoạch · Việc**, không cuộn ngang trang | Nút chat nổi vẫn che một phần nút "Bình luận" của thẻ | nhỏ |
| Chi tiết thẻ SX (375 px) | Được | Đúng mã: dải "Chưa tiếp nhận · **[Tiếp nhận]**" ở màn đầu (nút 44 px), không phải vào tab Thông tin; thẻ ghi "**Đơn bán #279**" thay "Deal" | — | — |
| Chi tiết thẻ SX — Vật tư | Được (xem) | Yêu cầu thiết bị hiện "Chờ mua" + nhãn "Thiết bị". **Không thử được** trạng thái / huỷ đơn mua: dev chưa có đơn mua nào, quản đốc không lập được đơn mua (chỉ quản trị) | — | — |
| Chi tiết thẻ SX — Đơn phát sinh | Được | Hộp mới: chọn **hạng mục của thẻ gốc**, thêm dòng mới, **Ngày lắp lần 2**, **Hạn xưởng xong** | Câu giải thích trong hộp "**Sale đổi ngày lắp deal thì đơn này dời theo**" — **sai** khi đã nhập ngày lắp lần 2 (520: đơn có ngày riêng KHÔNG dời). Tên thẻ mặc định "Phát sinh — <tên deal kèm SĐT>" | gây phiền (chữ sai) |
| Chi tiết thẻ SX — Gia hạn | Được | Hộp Gia hạn **không còn chọn sẵn "Khách"** (lỗ vòng 1 đã sửa), bắt chọn bên | Không cảnh báo khi hạn mới **sau ngày lắp**. Thẻ vẫn ghi "Hạn chót 16/12/2026 · **hạn cũ**" cho hạn còn 11 ngày (nhãn khó hiểu, lỗ vòng 1) | nhỏ |
| Kế hoạch xưởng | Được | Như mã | Ô "Sức làm" sửa được (quản đốc có quyền Chốt); lưới 7 cột | — |
| Hạn `/du-an/han` | Được | **Lỗ vòng 1 vẫn còn**: chỉ có "Hạn thẻ"; không có ngày hoàn thiện, ngày lắp | Quản đốc thấy cả thẻ do Sale phụ trách (đúng) | gây phiền |
| Chuông thông báo | Được | Khối "**XƯỞNG CẦN XỬ LÝ (8)**" có thật (lúc đọc mã tưởng không hiện vì tìm chữ thường), liệt kê lệnh chưa tiếp nhận + thẻ quá hạn, kèm người phụ trách / "chưa giao". Tin nhắc tự động "Thẻ chờ tiếp nhận từ …" | Hai danh sách cuộn lồng nhau trong một hộp nhỏ | nhỏ |

**Dữ liệu lạ thấy được:** thẻ SX #22 và #25 (deal #304, ca 21) hiện địa chỉ lắp "**[THỬ-CA15] 99 Đường Mới, Quận Khác (khách đổi nhà lắp)**" — địa chỉ của ca 15. Có thể vai khác ghi nhầm "Địa chỉ lắp" vào deal #304 lúc thử ca 15 (497 đọc địa chỉ lắp của deal gốc). Đã hỏi vai Sale; **chưa xác định là lỗi mã hay dữ liệu thử**.

### 6.2 Phần B — bấm tới đâu

| # | Bấm tới đâu | Kết quả |
|---|---|---|
| X1 | **Chưa bấm** | Chờ vai Sale dựng deal A (cọc chưa thu); phiên Sale bị người dùng tạm dừng, chưa dựng. Kết luận giữ theo mục 3 (đọc mã + test 490) |
| X2 | Xem khối vật tư thẻ #20 | Chỉ tới "Chờ mua": dev không có đơn mua; quản đốc không lập được đơn. Phần huỷ đơn → "tạm dừng" → "Mua tiếp" giữ theo test 490 / 521 |
| X3 | **Bấm đủ** trên thẻ #23: Thao tác → Đơn phát sinh, chọn hạng mục "Tủ bếp dưới MDF chống ẩm", ngày lắp lần 2 18/12, hạn 16/12 | Tạo SX **#26**: mang đúng 1 hạng mục, ngày lắp 18/12 riêng (đánh dấu lắp riêng), hạn và ngày hoàn thiện 16/12, phụ trách = quản đốc. Chưa thử Sale đổi ngày lắp deal #305 (giữ theo test 520) |
| X4 | **Bấm đủ** trên #26: Gia hạn 16/12 → 20/12 (sau ngày lắp 18/12), bên Nội bộ, có lý do | Lưu được. Đang chờ Sale xác nhận có tin gấp (467 + 481) |
| X5 | **Chưa bấm** | Chờ vai Sale tạm dừng deal B |
| X6 | **Chưa bấm** | Chờ vai Sale đổi xưởng deal C |

### 6.3 Dữ liệu đã tạo trên dev

| Dữ liệu | Mã | Ghi |
|---|---|---|
| Thẻ SX **#26** `[THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)` | `2fc163a0-b147-4a6d-8ebe-804158c52d9c` | Đơn phát sinh của SX #23 (deal #305). Tạo ra với tên mặc định "Phát sinh — [THỬ-CA22] …" rồi đổi tên. Hạn 20/12 (đã gia hạn, bên Nội bộ), ngày lắp riêng 18/12 |

Chưa tạo deal. Không đụng thẻ của vai khác ngoài việc tạo đơn con từ thẻ #23 (thẻ thử của chính vai xưởng, vòng 4).

**Trạng thái chờ (05/12):** vai Sale báo phiên Sale đang bị người dùng tạm dừng, chưa dựng 3 deal A/B/C, chưa xem tin gấp của X4 và địa chỉ lắp deal #304. X1, X5, X6 và hai câu hỏi đó còn treo; khi Sale làm tiếp sẽ bổ sung.
