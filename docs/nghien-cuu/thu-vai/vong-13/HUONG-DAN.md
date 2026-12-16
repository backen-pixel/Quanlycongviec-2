# Vòng 13: thử hết hệ thống — mọi vai trò, mọi ngành nghề

Lập 12/12/2026. Người dùng pkmax-bit yêu cầu: "tạo nhiều phiên test hết hệ thống, nhiều trường hợp cho tất cả vai trò và đủ ngành nghề".
Người dùng chọn (12/12):
- vai chưa có tài khoản: **đổi vai tạm** tài khoản thử sẵn có, thu hồi cuối vòng;
- **đủ mọi ngành**;
- **chạy luôn**, dù chưa chắc 573 đã áp lên dev;
- **6 phiên**.

**Câu hỏi chính:** một đơn hàng của từng ngành có đi trọn từ lead tới nghiệm thu, thu đủ tiền không? Mỗi vai có làm được đúng phần mình, và không thấy cái không được thấy không?

Thiết lập chung như vòng 10 (`../vong-10/HUONG-DAN.md`): luật chung, luật trao đổi qua Bình luận, cách đăng nhập lại, biên bản 7 điểm. Phần dưới chỉ ghi chỗ **khác**.

## Phiên và vai

| Phiên | Mã | Tài khoản (tên hiển thị) | Địa chỉ | Lượt 1 | Lượt 2 (PM đổi vai tạm) |
|---|---|---|---|---|---|
| PM – điều phối | P | quản trị HST (đã đăng nhập sẵn) | `pm.localhost:5174` | điều phối, P1–P8 | — |
| Sale | S | Thử Sale | `sale.localhost:5174` | vai **Kinh doanh** | vai **Admin kinh doanh** |
| Xưởng | X | Thử Sản Xuất | `xuong.localhost:5174` | vai **Quản đốc xưởng** | vai **Thợ xưởng** |
| Lắp đặt | L | Thử Lắp Đặt | `lapdat.localhost:5174` | vai **Đội lắp đặt** | vai **Điều phối VC – LĐ** |
| Kế toán – Kho | K | Thử Kế Toán | `ketoan.localhost:5174` | **Kế toán** (quyền tạm như vòng 12) | vai **Mua hàng**, rồi vai **Thủ kho** |
| Nhân sự | H | Nhân sự + Nhân viên của HST "Nội thất Mẫu" | `nhansu.localhost:5174`, `nhanvien.localhost:5174` | Nhân sự | Nhân viên thường |
| Đối tác | D | Quản trị công ty — HST Đối tác | `doitac.localhost:5174` | quản trị công ty Đối Tác A | (cùng vai, phần cách ly) |

- Đổi vai tạm:
  - Chỉ PM đổi, ở Nhân sự → hồ sơ → Quyền truy cập. Vai nào xong lượt 1 thì đánh thức PM; PM đổi xong mới đánh thức lại.
  - Sau khi PM đổi vai: **đăng xuất, đăng nhập lại** (hoặc tải lại trang) để quyền mới có hiệu lực.
  - Cuối vòng PM trả mọi vai về như cũ (bảng ở `ghi-chu-pm.md`).
- Mã phiên từng vai: PM ghi ở `ghi-chu-pm.md`. Máy chủ dev (web 5174, API 4001) chạy dưới phiên PM.

## Bốn ngành, bốn đơn chung

Sale dựng cả bốn đơn ngay đầu vòng (S0), ghi mã thẻ vào bình luận từng deal, @ mọi vai liên quan, đánh thức PM.
Khách giả, SĐT `0900000131`–`0900000139`. Không chép tên, SĐT, địa chỉ khách thật.

| Ngành | Deal | Hàng và cách tính | Đợt thanh toán | Điểm khó của ngành |
|---|---|---|---|---|
| **N1 Tủ bếp** | `[THỬ-V13-N1] Tủ bếp chữ L — anh Thử Mười Ba Một` (`0900000131`) | tủ dưới 3,2 md, tủ trên 2,4 md, đá 3,2 md (theo mét dài); bản lề giảm chấn **tặng 0 đ**; VAT 8% | cọc 50% · nghiệm thu 50% | ngày lắp theo khách, đá đo sau khi lắp tủ |
| **N2 Cửa nhôm kính** | `[THỬ-V13-N2] Cửa nhôm + vách tắm — chị Thử Mười Ba Hai` (`0900000132`) | cửa đi 0,9 × 2,2 m, cửa sổ 1,2 × 1,4 m × 2 bộ, vách kính 1,0 × 2,0 m (**theo m²**); phụ kiện khoá | cọc 30% · trước giao 60% · sau nghiệm thu 10% | tính m², cổng giao hàng chặn khi chưa thu đợt trước giao |
| **N3 Tủ áo / nội thất rời** | `[THỬ-V13-N3] Tủ áo + kệ tivi — anh Thử Mười Ba Ba` (`0900000133`) | tủ áo 1 bộ, kệ tivi 1 bộ (**theo bộ**) | cọc 50% · giao 50% | khách **đổi màu** sau khi xưởng tiếp nhận → phát sinh có phí |
| **N4 Cơ khí (Metalla)** | `[THỬ-V13-N4] Lan can + cổng sắt — Công ty Thử Mười Ba Bốn` (`0900000134`, khách doanh nghiệp, có mã số thuế giả `0100000134`) | lan can 12 md, cổng 1 bộ; vật tư thép phải **mua trước** | cọc 40% · giao 60% | bàn giao cho xưởng **công ty khác** (Metalla) nếu được; mua vật tư; giao nhiều chuyến |

- Phân loại hàng ở hộp bàn giao SX: chọn đúng ngành nếu có (Tủ bếp / Cửa / Tủ áo / …).
  - Ngành **không có** phân loại, bộ việc hay pipeline riêng: ghi "thiếu cấu hình ngành", chọn mục gần nhất rồi đi tiếp. Đây là **kết quả cần ghi**, không phải lỗi của vai.
- N4: Sale không tạo được ở Metalla thì tạo ở Phúc Đạt, rồi chọn xưởng Metalla ở hộp bàn giao SX (thử bàn giao chéo công ty).
  - Không có Metalla trong danh sách xưởng: ghi lại, bàn giao cho xưởng Phúc Đạt.
- Cổng chốt đòi ảnh (Chrome không chọn được tệp): nhắn PM. PM tạm bỏ "Bắt buộc" rồi bật lại cuối vòng.

## Lưu ý về mã đang chạy (đọc trước)

- Web dev chạy bản **chưa commit**: 565–568, 572, **573**. 573 thêm ô "Người lắp nhận lệnh" vào hộp Bàn giao Lắp đặt.
- **Chưa chắc 573 đã áp lên CSDL dev.** Nếu ô Người lắp **trống** và nút Bàn giao mờ, đó là **lỗi môi trường**, không tính vào kết quả. Khi đó:
  - Xưởng nhắn Sale qua Bình luận.
  - Sale lập Lắp đặt từ deal: hộp **Kế hoạch SX & VC/LĐ**, chọn đơn vị lắp, ngày giờ lấy hàng.
  - Ghi cả hai đường vào biên bản.
- Gặp lỗi kiểu "không tìm thấy hàm …" hay nút mới báo lỗi máy chủ: ghi lại, đánh dấu "có thể do bản chưa áp".

## Chấm kết quả

Như vòng 12:
- Mức kết cục: **Đạt / Đạt một phần / Lỗi / Không thử được**.
- Lỗi thì ghi thêm mức nặng: **chặn việc / gây phiền / nhỏ**.
- Mỗi tình huống ghi **ngành** (N1–N4) nếu có.

## Tình huống

### Sale (S) — lượt 1 vai Kinh doanh
| # | Tình huống | Đạt khi |
|---|---|---|
| S0 | Dựng 4 đơn chung (bảng trên): lead → deal → báo giá → chốt → hoá đơn → bàn giao SX | Cả 4 đơn tới được xưởng; ghi đơn nào kẹt ở đâu |
| S1 | Báo giá mỗi ngành: mét dài (N1), m² (N2), bộ (N3), hàng doanh nghiệp có MST (N4); hàng tặng 0 đ; VAT | Tiền từng dòng, tổng, VAT đúng; lưu rồi mở lại không đổi; đơn và hoá đơn cùng tổng |
| S2 | Đợt thanh toán mỗi ngành (2, 3, 2, 2 đợt); ghi thu cọc từng đơn | Số đợt, số tiền, "còn phải thu" đúng ở deal và Công nợ |
| S3 | Lịch hẹn khảo sát (Thao tác → Lịch hẹn) cho N1, N2 | Tạo được, hiện trên Sự kiện; việc "Tạo sự kiện" xong theo |
| S4 | Bàn giao SX: chọn xưởng, phân loại, ngày lắp; N4 thử xưởng Metalla | Thẻ SX sinh ra có người phụ trách; xưởng được báo |
| S5 | N2: ghi thu đợt "trước giao" **sau** khi Lắp đặt bị cổng chặn | Cổng mở sau khi thu đủ, không cần ghi đè |
| S6 | N3: khách đổi màu sau khi xưởng tiếp nhận → phát sinh có phí | Phát sinh có tiền, cộng vào deal; xưởng thấy việc đổi màu nhưng không thấy tiền |
| S7 | Dời ngày lắp N1 (khách bận) | Xưởng, đội lắp được báo; hạn thẻ SX, Lắp đặt, lịch hẹn dời theo |
| S8 | Khách N4 hỏi xuất hoá đơn VAT theo MST | Hoá đơn mang tên công ty và MST khách |
| S9 | Tìm lại 4 đơn theo SĐT, tên, số # ở ô tìm trên cùng và CRM | Ra đúng đơn |
| S10 | Tạo một lead thua (khách chê giá) có lý do | Ra khỏi danh sách quá hạn; lý do còn xem được |

### Sale — lượt 2 vai Admin kinh doanh
| # | Tình huống | Đạt khi |
|---|---|---|
| S11 | Xem toàn bộ CRM công ty, kể cả deal người khác | Thấy hết deal của công ty; không thấy lương, đơn nghỉ |
| S12 | Hỗ trợ báo giá / hợp đồng trên deal của người khác | Sửa được; Lịch sử ghi đúng người sửa |
| S13 | Chốt / huỷ deal người khác có lý do | Được làm; người phụ trách được báo |
| S14 | Thử vào trang Nhân sự, Lương, Phân quyền | Bị chặn hoặc không thấy menu |

### Xưởng (X) — lượt 1 vai Quản đốc xưởng
| # | Tình huống | Đạt khi |
|---|---|---|
| X1 | Tiếp nhận 4 thẻ SX; giao việc cho người trong xưởng | Mỗi ngành ra đúng bộ việc (thiếu thì ghi "thiếu cấu hình ngành") |
| X2 | Xem thẻ SX của cả 4 ngành | Thấy hạng mục, số lượng; **không thấy giá bán, tiền cọc** |
| X3 | Yêu cầu vật tư cho N4 (thép), N2 (kính) | Yêu cầu tới Mua hàng; trạng thái hiện trên thẻ SX |
| X4 | Đi qua các cột tới cột đóng gói; đánh xong việc | Không lỗi máy chủ; hạn, việc đúng |
| X5 | Bàn giao Lắp đặt cho cả 4 đơn (xem lưu ý 573) | Chọn được người lắp; đội lắp được báo, thấy thẻ |
| X6 | N3 đổi màu (S6): xưởng nhận việc phát sinh | Việc mới có hạn, có người; không thấy tiền phí |
| X7 | Sự cố xưởng N1 (cắt sai) → ghi phát sinh, gia hạn | Hạn dời có lý do; Sale được báo |
| X8 | Kế hoạch sản xuất (trang Kế hoạch / sức làm) | Xếp được ngày xong; 4 đơn hiện đúng |

### Xưởng — lượt 2 vai Thợ xưởng
| # | Tình huống | Đạt khi |
|---|---|---|
| X9 | Xem thẻ SX mình tham gia; thẻ không tham gia | Thấy thẻ mình; **không** thấy thẻ khác |
| X10 | Đánh dấu việc, chuyển giai đoạn thẻ mình | Được |
| X11 | Thử tạo thẻ, chốt, huỷ, xem tiền | Bị chặn, câu báo rõ |

### Lắp đặt (L) — lượt 1 vai Đội lắp đặt
| # | Tình huống | Đạt khi |
|---|---|---|
| L1 | Tìm 4 thẻ Lắp đặt sau khi xưởng bàn giao | Thấy ở Kanban / Danh sách / Lịch tuần; chuông có tin, bấm mở đúng thẻ |
| L2 | Xem thông tin khách | Chỉ tên viết tắt + địa chỉ; SĐT bấm "Xem" (có ghi nhật ký) |
| L3 | Đi qua các cột; N2 bị cổng giao hàng chặn (chưa thu đợt trước giao) | Câu chặn nói rõ đợt nào; sau S5 thì qua |
| L4 | N4 giao **hai chuyến** (lan can trước, cổng sau) | Có cách ghi giao từng phần, hoặc ghi "không có" |
| L5 | Đổi ngày giờ lấy hàng N1 | Xưởng, Sale được báo; lịch hẹn dời |
| L6 | Nghiệm thu: ảnh / chữ ký / ghi chú (ảnh không chọn được thì ghi) | Deal sang bước sau; đợt nghiệm thu thành "tới hạn" |
| L7 | Phát sinh khi lắp N1 (đá nứt) → yêu cầu làm lại | Đơn làm lại tới xưởng, có lý do |

### Lắp đặt — lượt 2 vai Điều phối VC – LĐ
| # | Tình huống | Đạt khi |
|---|---|---|
| L8 | Bảng điều phối / Lịch tuần: xếp đội, đổi đội lắp cho N3 | Đội mới nhận chuông; đội cũ hết thấy (nếu không tham gia) |
| L9 | Nhập phí vận chuyển, xem SĐT khách | Được; có nhật ký |
| L10 | Ghi đè cổng giao hàng N4 có lý do | Cần lý do ≥ 10 ký tự; Sale, kế toán thấy dấu ghi đè |
| L11 | Chốt nghiệm thu | Được; deal đồng bộ cột |

### Kế toán – Kho (K) — lượt 1 Kế toán (PM cấp quyền tạm như vòng 12)
| # | Tình huống | Đạt khi |
|---|---|---|
| K1 | Trang Kế toán: phải thu, đã thu của 4 đơn | Khớp với deal và Công nợ |
| K2 | Đợt quá hạn, nhắc nợ | Đợt quá hạn hiện đúng, đợt không hạn không bị đếm quá hạn |
| K3 | Hoá đơn N4 có MST; hoá đơn đã thu thử sửa tăng | Bị khoá hoặc hỏi lý do |
| K4 | Lãi gộp từng đơn (doanh thu – vật tư – phí VC) | Có số, hoặc ghi "chưa có" |

### Kế toán – Kho — lượt 2 vai Mua hàng, rồi Thủ kho
| # | Tình huống | Đạt khi |
|---|---|---|
| K5 | Mua hàng: nhận yêu cầu vật tư X3, lập đơn mua, chọn NCC | Chỉ thấy NCC công ty mình; đơn mua có giá |
| K6 | Mua hàng: gửi đơn, NCC xác nhận, huỷ một đơn | Trạng thái đúng; xưởng thấy "đang mua" |
| K7 | Thủ kho: nhận hàng đơn mua (thiếu một phần) | Nhận phần, phần thiếu còn mở |
| K8 | Thủ kho: xuất vật tư cho thẻ SX N4 | Tồn kho giảm; thẻ SX thấy đã xuất |
| K9 | Thủ kho: kiểm kê lệch, ghi điều chỉnh | Sổ kho có dòng điều chỉnh; **không thấy giá mua** |
| K10 | Thủ kho / Mua hàng thử mở CRM | Không thấy CRM |

### Nhân sự (H) — HST "Nội thất Mẫu", hai tài khoản
| # | Tình huống | Đạt khi |
|---|---|---|
| H1 | Nhân sự: thêm hồ sơ thử `[THỬ-V13-H] Nhân viên mới`, gán phòng, chức danh | Lưu được, hiện ở danh sách |
| H2 | Nhân sự: xem lương, CCCD, ngân hàng của một người | Xem được; mỗi lần xem có dòng nhật ký |
| H3 | Nhân viên: xem hồ sơ đồng nghiệp | Thấy thông tin chung; **không** thấy lương, CCCD |
| H4 | Nhân viên: tạo đơn nghỉ; Nhân sự / quản lý duyệt | Đơn đi đúng người, đúng trạng thái; không tự duyệt đơn mình |
| H5 | Nhân viên: báo cáo hằng ngày; người có quyền xem nhận xét | Gửi được, nhận xét hiện lại cho nhân viên |
| H6 | Bảng chấm công / lịch làm việc, ngày lễ | Hiện đúng |
| H7 | Nhân viên thử vào Phân quyền, Lương cả công ty | Bị chặn |
| H8 | Dò dữ liệu HST khác (gõ tên "Thử Sale", SĐT `0900000131`) | Không thấy gì của HST Phúc Đạt |
- Lương, cho nghỉ việc, ẩn danh hoá: dev chưa áp 049, 050, 267, 350, nên **không kết luận** phần này.
- Không bấm "ẩn danh hoá", không cho nghỉ việc người thật. Chỉ thao tác trên hồ sơ `[THỬ-V13-H]`.

### Đối tác (D) — quản trị công ty Đối Tác A (HST khác)
| # | Tình huống | Đạt khi |
|---|---|---|
| D1 | Dò dữ liệu HST Phúc Đạt: ô tìm (SĐT `0900000131`–`0900000134`, tên deal V13), CRM, Khách hàng, Sự kiện, Thông báo | **Không thấy gì**; thấy dù một dòng là **chặn việc** (lộ dữ liệu) |
| D2 | Cấu hình công ty: thông tin, mẫu in báo giá | Lưu được; không ảnh hưởng công ty khác |
| D3 | Pipeline CRM, bộ nhiệm vụ cho một ngành mới (ví dụ "Rèm cửa") | Tạo được bộ việc riêng ngành; ghi ngành nào cấu hình được, ngành nào không |
| D4 | Vai trò: tạo vai `[THỬ-V13-D] Sale rèm`, cấp quyền | Lưu được; vai chỉ trong HST Đối tác |
| D5 | Chạy một đơn ngành Rèm: lead → deal → báo giá → chốt | Đi được tới chốt (Đối tác chỉ có CRM thì dừng ở đó) |
| D6 | Thử mở đường dẫn trang của Phúc Đạt (dán URL thẻ V13 mà PM gửi qua tin đánh thức) | Báo không có quyền / không thấy; không lộ tên khách |
- D6 là ngoại lệ của luật "chỉ đánh thức". PM gửi đúng một URL, không kèm nội dung.

### PM (P)
| # | Tình huống | Đạt khi |
|---|---|---|
| P0 | Đổi vai tạm theo lượt; cấp quyền tạm Kế toán; mọi thay đổi ghi `ghi-chu-pm.md` | **Thu hồi hết cuối vòng** |
| P1 | Tổng quan / báo cáo: 4 đơn hiện ở đúng chặng, số tiền khớp | Khớp |
| P2 | Chuông các vai báo về; bấm mở đúng chỗ | Tin tới, mở đúng |
| P3 | Theo dõi nghẽn CSDL dev (6 phiên) | Ghi giờ nghẽn, báo các vai chờ |
| P4 | Gỡ kẹt (573, cổng ảnh, quyền) | Mỗi lần gỡ ghi lý do |
| P5 | Gom kết quả | `bao-cao-tong-hop.md` |

## Cách chạy

- Thứ tự luồng: S0 → X1 → (K5–K8 song song) → X5 → L1… Ai chờ thẻ thì làm trước phần không cần thẻ (H, D làm độc lập từ đầu).
- **Hai lượt.** Lượt 2 là vai đổi tạm. Không sinh lượt 3 trừ khi PM giao.
- Xong một lượt: đánh thức PM một câu (số tình huống, số "Lỗi", số chặn việc).
- CSDL nghẽn (web tải > 30 giây, lỗi 503): dừng 3 phút rồi thử lại, ghi giờ. Nghẽn quá 15 phút thì báo PM.

## Biên bản

Mỗi phiên một file trong thư mục này:
- `sale.md`, `xuong.md`, `lap-dat.md`, `ke-toan-kho.md`, `nhan-su.md`, `doi-tac.md`;
- PM ghi `ghi-chu-pm.md` và `bao-cao-tong-hop.md`.

Mỗi tình huống một mục, 7 điểm như vòng 10, thêm **ngành** và **lượt / vai** ở đầu mục.
