# Vòng 6: báo cáo tổng hợp bốn vai

Lập 05/12/2026. Đề bài: `HUONG-DAN.md`. Biên bản từng vai: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`.

## 1. Cách làm và giới hạn

- **Không vai nào bấm thật trên giao diện.** Cả bốn tài khoản thử đã hết phiên đăng nhập; các phiên không tự nhập mật khẩu.
- Phần A (dùng thử từng trang) làm bằng **đọc mã giao diện**. Phần B (tình huống) làm bằng **PGlite**, áp đủ 228 migration tới 530, 0 migration lỗi, cộng đọc mã.
- Vì vậy báo cáo này trả lời được "hệ thống có đủ chức năng không". Câu "giao diện dùng có vướng không" (chữ, số bước, chậm, lỗi hiển thị) **chưa trả lời chắc được**.
- Dev chưa có công ty bật Lắp đặt: kể cả đăng nhập lại, vai đội lắp vẫn không bấm thật được các trang Lắp đặt.
- Không vai nào tạo dữ liệu trên dev. Không sửa code, không commit.

## 2. Kết quả theo vai

| Vai | Tình huống tự giải quyết được | Chỗ chặn việc | Chấm chung |
|---|---|---|---|
| Sale | 4/6 trọn vẹn; 2 chỗ bế tắc một phần | 2 | Đủ cho việc hằng ngày trong một công ty |
| Quản đốc xưởng | 4/6 | 2 | Đủ cho xưởng cùng công ty với bên bán |
| Điều phối / đội lắp | 4/6 tự làm; 1 phải nhờ Sale; 1 bế tắc | 1, thêm 1 lỗ lộ giá | Đủ cho việc thường ngày; bế tắc khi đổi đơn vị lắp |
| Kế toán | Phần ghi thu và các chốt chặn tiền chạy đúng | 6 | **Chưa đủ**: chưa có vai Kế toán nên tài khoản kế toán gần như không thấy gì |

## 3. Mười một chỗ chặn việc

| # | Vai | Chặn gì | Tình huống | Đã có trong danh mục | Cần ai quyết |
|---|---|---|---|---|---|
| 1 | Sale, xưởng | Tạm dừng lệnh không khoá, không nhãn, không báo thẻ ở **xưởng khác công ty** | S4, X5 | C-14 | Anh Hùng (phiếu 1.5) |
| 2 | Sale | Khách huỷ sau cọc: không hoàn được cọc; huỷ hoá đơn có thu bắt xoá khoản thu | S6 | C-06, C-15 | Anh Hùng (tiền) |
| 3 | Xưởng | Đơn làm lại **không sửa được ngày lắp riêng** sau khi tạo | X3 | C-26 (một phần) | Xem mục 4 |
| 4 | Đội lắp | Đổi đơn vị lắp sau khi đội đã tiếp nhận: Sale bị chặn, điều phối không có "Trả lệnh" | L5 | C-24 | Anh Hùng (phiếu 1.4) |
| 5 | Kế toán | Tài khoản kế toán không thấy hoá đơn, công nợ, tiền, hạn, tin tiền | K1–K6 | C-01 | Anh Hùng (quyền, Q-KT2) |
| 6 | Kế toán | Không vào được Mua hàng | K5 | C-01 | Như trên |
| 7 | Kế toán | Không vào được Kho | K5 | C-01 | Như trên |
| 8 | Kế toán | Đơn mua về một phần không đóng / huỷ được phần thiếu; chi phí dự án tính cả hàng chưa về | K5 | Đặc tả Thu mua – Kho TM5 | Duyệt đặc tả |
| 9 | Kế toán | Lãi gộp dự án không có số | K6 | C-16 | Anh Hùng (phiếu 2.4, 2.5) |
| 10 | Kế toán | Không có danh sách deal đã chốt chưa lập hoá đơn | K6 | Trang Kế toán (KT1) | Duyệt đặc tả |

Mục 1 tính hai lần (Sale 1, xưởng 1), nên tổng theo vai là 11 và tổng theo việc là 10.

**Lỗ dữ liệu (không chặn việc nhưng phải sửa trước khi chạy thật):** đổi đơn vị lắp khi chưa tiếp nhận thì đơn vị mới thấy giá trị thẻ của đơn vị cũ. Đây là giá nội bộ giữa hai đơn vị, không phải dữ liệu khách. Đã biết từ vòng 2, vẫn còn ở 530. Cách sửa đã thống nhất ở C-24 (kết thúc thẻ cũ, lập thẻ mới giá trống), chờ anh Hùng.

## 4. Việc làm được ngay, không cần trình

| Việc | Vai được lợi | Ghi chú |
|---|---|---|
| Cho sửa ngày lắp riêng của đơn làm lại sau khi tạo | Xưởng, Sale, đội lắp | Chỗ chặn #3. Chỉ thêm đường sửa cho trường đã có (520); không đổi mô hình nhiều lần lắp |
| Nút "Tạo đơn làm lại" từ sự cố có ô ngày lắp lần 2 | Đội lắp | Hôm nay phải nhờ Sale |
| Danh sách deal đã chốt chưa có hoá đơn | Kế toán (khi có quyền), Sale | Chỗ chặn #10; chỉ đọc theo quyền đang có |
| Xoá khoản thu phải có lý do và báo người chốt tiền | Kế toán | Siết, cùng kiểu 481 |
| Địa chỉ lắp trên lịch và bảng điều phối | Đội lắp | Trường đã có (497) |
| Nút duyệt đề nghị đổi hạn ngay ở chuông | Sale | Hôm nay phải vào tab Điều khiển |
| Dòng "Cọc: đã / chưa" trên thẻ Sản xuất, không số tiền | Xưởng | Cùng công ty; khác công ty thì trình |

## 5. Phần đã chạy đúng (xác nhận lại bằng PGlite)

- Báo giá hết hạn: chuyển đơn hoặc chấp nhận phải có lý do (489, 515).
- Nhảy cột: chặn theo việc bắt buộc, kể cả kéo Lead vào giữa Deal và ở Sản xuất / Lắp đặt (485, 516, 517).
- Phát sinh chờ khách đồng ý, đảo phát sinh, chặn trừ tiền hai lần (483, 493, 510, 511).
- Thu không vượt hoá đơn, sửa tiền có lý do, nhắc đợt quá hạn, ghi đè cổng báo người chốt tiền (461, 481, 482, 500).
- Tạm dừng lệnh và chạy lại cho thẻ cùng công ty, nhãn trên thẻ / lịch / bảng điều phối (505, 506).
- Đơn làm lại có ngày lắp riêng không bị dời theo deal (520, 530).
- Thu mua: huỷ đơn mua thì yêu cầu về "tạm dừng", không gửi được đơn có vật tư đang dừng, đổi xưởng thì vật tư đi theo thẻ (492, 521, 522).
- Đội lắp: lịch lấy hàng, cổng tiền, giao không thành, sự cố cần xưởng, đổi đội gỡ đội cũ khỏi deal (470, 460, 495, 507, 496, 526, 528).
- SĐT khách không sang công ty khác qua tiêu đề, thông báo, gói realtime (525, 527, 529).

## 6. Kết luận

1. Trong **một công ty**, Sale, xưởng và đội lắp tự giải quyết được phần lớn tình huống thường gặp.
2. Bế tắc tập trung ở ba chỗ, đều đang chờ anh Hùng: **việc giữa hai công ty** (tạm dừng, đổi đơn vị lắp, giá giữa đơn vị), **tiền ra** (hoàn cọc, sổ chi, lãi gộp), và **vai Kế toán**.
3. Kế toán là vai hệ thống phục vụ kém nhất. Các chốt chặn về tiền đã đúng, nhưng người làm kế toán chưa có quyền để nhìn thấy chúng.
4. Còn thiếu một lượt **bấm thật** để chấm giao diện. Cần người dùng đăng nhập lại bốn tài khoản thử, và bật Lắp đặt cho một công ty trên dev.

## 7. Bổ sung: bấm thật 05/12

Người dùng đã đăng nhập lại bốn tài khoản thử. Chi tiết ở mục 6 của từng biên bản.

### 7.1 Bấm được tới đâu

| Vai | Trang (Phần A) | Tình huống (Phần B) | Chưa bấm, vì sao |
|---|---|---|---|
| Sale | Tổng quan dự án, chi tiết thẻ, báo giá, phát sinh | S1 (một phần), S2 nhảy cóc, S3 trọn | S4–S6, lùi cột, Hạn, chuông dự án, Điều khiển: người dùng bấm dừng phiên Sale giữa chừng, phiên chờ người dùng mở lại |
| Xưởng | Đủ 9 trang, cả màn điện thoại 375 px | X3, X4 trọn; X2 tới "Chờ mua" | X1, X5, X6 cần Sale dựng deal; X2 phần đơn mua: dev không có đơn mua, quản đốc không lập được |
| Kế toán | Đủ các trang tài khoản mở được (bấm ở 5175 / 4002, cùng mã, cùng CSDL dev) | K1, K2, K4, K6 | K3 (dev không có Lắp đặt), K5 (không có quyền Mua hàng / Kho) |
| Đội lắp | Các trang chung | Không tình huống nào | Công ty của tài khoản không bật Lắp đặt |

**Kết luận về chặn việc không đổi:** bấm thật không thêm, không bớt chỗ chặn nào so với mục 3.

### 7.2 Điều bấm thật xác nhận là đã tốt

- Màn điện thoại của xưởng (C-37) chạy đúng: dải "Chưa tiếp nhận · Tiếp nhận" ngay màn đầu, nút "Chuyển sang…" cao 44 px, thanh đáy cố định, không cuộn ngang.
- Chuông có khối "Xưởng cần xử lý": lệnh chưa tiếp nhận và thẻ quá hạn.
- Hộp nhảy cóc gom đủ việc chặn của các cột bị bỏ qua, nút "Chuyển tiếp" bị khoá (485, 516, 517).
- Phát sinh nhận số tròn (lỗi vòng 2 đã hết); "chờ khách đồng ý" → "Khách đồng ý" → đảo → chặn huỷ hoá đơn đã đảo đều đúng (483, 493, 511).
- Công nợ đã gộp một dòng mỗi deal.
- Hộp Gia hạn không còn chọn sẵn "Khách".
- Thu vượt hoá đơn bị chặn ngay ở ô nhập.

### 7.3 Lỗi và chỗ vướng mới, chỉ thấy khi bấm thật

| # | Chỗ | Vấn đề | Vai | Mức |
|---|---|---|---|---|
| G1 | Trang chủ | `GET /api/tong-quan` mất hơn 8 giây rồi trả 500, hiện "Lỗi máy chủ" với tài khoản đội lắp (5/5 lần). Route đếm bảng nhật ký 4 lần mỗi lần mở; nghi quá thời gian câu lệnh với tài khoản ít quyền, **chưa xác nhận** | Đội lắp | gây phiền |
| G2 | Mở thẻ CRM | Mất khoảng 8 giây; mỗi khối gọi máy chủ 2 lần; lần đầu `GET /ban-ghi/:id/hoi-thoai` trả 500 | Sale | gây phiền |
| G3 | Tổng quan dự án | Một lần tải gọi trùng: `ban-ghi/module` ×8, `han/de-nghi` ×5, `luong/thong-bao` ×3 | Sale | nhỏ (chậm) |
| G4 | Trang Hạn | Lần đầu kẹt ở "Đang mở QLCV2…" khoảng 15 giây; console có 403 và 500 | Kế toán | gây phiền |
| G5 | Đợt quá hạn | Các trang nói khác nhau về cùng một đợt: Hạn và khối Tiền báo quá hạn; Công nợ ghi "Quá hạn: 0 đ", "Hạn TT sớm nhất: —"; phần đầu Tổng quan ghi "0 dự án", "Kế toán — chờ thu tiền: 0" | Kế toán | gây phiền |
| G6 | Tab Tiền và trang Hạn | Tab Tiền nói "Cọc đã thu đủ" (cộng theo đợt đã chọn); trang Hạn nói "Cọc — quá 1 ngày" (trừ dần theo hạn) | Kế toán | gây phiền |
| G7 | Hoá đơn đã bị đảo | Hoá đơn gốc vẫn ghi "Chưa thu, còn nợ"; hoá đơn âm ghi "Đã thu đủ"; không chỗ nào ghi "đã đảo" | Sale, kế toán | gây phiền |
| G8 | Đảo phát sinh | Chọn phát sinh cần đảo không tự điền loại và số tiền; phải gõ lại | Sale, kế toán | nhỏ |
| G9 | "Khách đồng ý" | Một bấm là lập hoá đơn, không hỏi lại | Sale | nhỏ |
| G10 | Câu báo của trình duyệt | Tiếng Anh ở ô hạn báo giá và ô số tiền thu ("Value must be …") | Sale, kế toán | nhỏ |
| G11 | Danh sách báo giá | Không hiện ngày hết hạn, Sale không biết báo giá sắp hết | Sale | gây phiền |
| G12 | Hộp Đơn phát sinh | Câu "Sale đổi ngày lắp deal thì đơn này dời theo" sai khi đã nhập ngày lắp lần 2 (520) | Xưởng | gây phiền (chữ sai) |
| G13 | Gia hạn thẻ SX | Không cảnh báo khi hạn mới sau ngày lắp; nhãn "hạn cũ" khó hiểu | Xưởng | nhỏ |
| G14 | Trang Hạn của xưởng | Chỉ có "Hạn thẻ", không có ngày hoàn thiện, ngày lắp | Xưởng | gây phiền |
| G15 | Xoá khoản thu | Hộp xác nhận không hỏi lý do | Kế toán | gây phiền |
| G16 | Tin nhắc đợt quá hạn | Sau khoảng 10 phút chưa thấy tin; chưa kiểm thợ chạy nền trên dev có chạy không | Kế toán | chưa rõ |
| G17 | Trang Lắp đặt khi công ty chưa bật | Kanban trắng không câu báo; Lịch lắp nháy khung trước khi báo; câu báo dùng chữ "module" | Đội lắp | nhỏ |
| G18 | Menu đội lắp | Trang Hạn mở được nhưng không có trong menu | Đội lắp | gây phiền |
| G19 | Màn điện thoại | Nút chat nổi che một phần nút "Bình luận"; chữ thanh đáy bị cắt | Xưởng, đội lắp | nhỏ |

**Dữ liệu lạ, chưa rõ lỗi mã hay dữ liệu thử:** thẻ SX #22 và #25 (deal #304, ca 21) hiện địa chỉ lắp của ca 15.

### 7.4 Dữ liệu thử đã tạo trên dev ở vòng 6

| Vai | Dữ liệu |
|---|---|
| Sale | Deal #334, #335; hai khách thử; BG-00027; HD-00041, HD-00042; hai phát sinh; vài việc của #335 có thể đã ghi "xong" dở dang |
| Xưởng | Thẻ SX #26 (đơn làm lại của SX #23) |
| Kế toán | Lead #336; BG-00026, DH-00027, HD-00038, HD-00039, HD-00040; ba đợt; một khoản thu 15 tr |
| Đội lắp | Không có |

Dọn #335 và #336: xoá phát sinh giảm → huỷ hoá đơn / xoá khoản thu → xoá phát sinh → xoá thẻ (480, 510, 511 chặn thứ tự khác).

### 7.5 Còn thiếu để đủ một lượt bấm thật

1. Người dùng mở lại phiên Sale để bấm S4–S6 và dựng 3 deal cho xưởng (X1, X5, X6).
2. Bật Lắp đặt cho một công ty cùng hệ sinh thái với Sale và xưởng, gắn tài khoản thử Lắp đặt vào đó (L1–L6, K3).
3. Có ít nhất một đơn mua trên dev do người có quyền thu mua lập (X2, K5).

## 8. Đã sửa sau vòng 6 (05/12)

Kiểm trên commit chưa tạo (cây làm việc): SQL PGlite **228 đạt / 0 lỗi, 0 migration lỗi**; backend **188 / 0**; frontend **95 / 0**; build đạt.
Đã áp 531–533, 535–537 lên dev (05/12, so thân hàm trước khi áp: khớp).

### 8.1 Migration mới (đều có rollback và test)

| Số | Việc | Siết / nới |
|---|---|---|
| 531 | Sửa ngày lắp riêng của đơn làm lại sau khi tạo (chỗ chặn #3); thẻ Lắp đặt con đi theo, báo xưởng, đội lắp, Sale | Không thêm quyền: người tạo được đơn đó hoặc Sale có quyền Bàn giao. Luôn bắt lý do |
| 532 | Xoá khoản thu phải có lý do ≥ 10 ký tự; nhật ký ghi lý do; báo người chốt tiền + Sale (G15) | Siết |
| 533 | Công nợ có hạn và số quá hạn theo đợt (G5); nhãn hoá đơn đã đảo (G7); danh sách deal đã chốt chưa có hoá đơn (chỗ chặn #10) | Không nới: cùng điều kiện "xem giá trị tiền" |
| 535 | "Tạo đơn làm lại" từ sự cố nhận ngày lắp lần 2 | Không nới |
| 536 | Dòng "Cọc: đã thu / chưa thu" trên thẻ Sản xuất cùng công ty với deal | **Nới nhỏ:** người xem thẻ SX biết một cờ, không số tiền. Khác công ty không hiện. **Cần Codex** |
| 537 | Địa chỉ lắp trên Lịch lắp tuần và Điều phối lắp | Không nới: chỉ khi xem được thẻ |

### 8.2 Giao diện và máy chủ

| Mã | Kết quả |
|---|---|
| G1 | Sửa: `/tong-quan` không hỏi bảng nhật ký khi người dùng không có quyền xem nhật ký ở công ty (RLS quét cả bảng, quá 8 giây) |
| G2 | Một phần: gom lệnh gọi danh sách phần. "Mỗi khối 2 lần" là StrictMode của bản dev. 500 của `hoi-thoai`: chưa rõ, cần log máy chủ lúc gặp |
| G3 | Sửa: gom `ban-ghi/module`, `han/de-nghi` |
| G4 | Chưa sửa: "Đang mở QLCV2…" là cổng chờ đăng nhập của cả ứng dụng; cần tab mạng để biết lệnh 403 / 500 |
| G5 | Sửa: Công nợ đọc hạn đợt (533); khối Tiền ghi rõ "gồm cả deal có hoá đơn chưa bàn giao xưởng" |
| G6 | **Không sửa — TRÌNH anh Hùng:** cách phân bổ khoản thu vào đợt (theo đợt đã chọn hay trừ dần theo hạn) |
| G7 | Sửa: nhãn "Đã bị đảo" / "Hoá đơn đảo" ở danh sách hoá đơn và Công nợ (trang chi tiết hoá đơn chưa có) |
| G8, G9, G11, G12, G13, G14, G15, G17, G18, G19 | Sửa |
| G10 | Sửa: ô ngày (dùng chung toàn ứng dụng) và ô số tiền thu báo tiếng Việt |
| G16 | Không phải lỗi mã: thợ chạy nền chỉ bật ở production hoặc khi đặt `LUONG_THO=bat`; máy dev không đặt |

Việc làm được ngay (mục 4): cả 7 việc đã làm. Ngoài ra sửa test 280 (so cứng ngày, đỏ khi chạy vào thứ Bảy).

### 8.3 Bấm thử trên dev (tài khoản quản trị, công ty Nhôm Kính Phúc Đạt, 5175 / 4002)

| Chỗ | Kết quả |
|---|---|
| Công nợ | Deal #336: "Quá hạn 25/11/2026 — 20.000.000 đ quá hạn" (trước: "Quá hạn: 0 đ"). Ô đầu: Quá hạn 362.200.000 đ |
| Deal đã chốt chưa có hoá đơn | Hiện 19 deal. Phần lớn là thẻ cũ ở cột Hoàn thành / Hoá đơn / Vận chuyển – lắp đặt chưa từng lập hoá đơn trên QLCV2 |
| Hoá đơn | HD-00039, HD-00041 "Đã bị đảo"; HD-00040, HD-00042 "Hoá đơn đảo" |
| Ô số tiền thu | Báo tiếng Việt: "Không thu quá số còn nợ 35.000.000 đ", "Số tiền thu phải lớn hơn 0", "Nhập số tiền thu" |
| Xoá khoản thu | Hộp hỏi lý do; nút khoá khi dưới 10 ký tự. Đã bấm Huỷ, không xoá thật (để không gửi tin cho người chốt tiền) |
| Thẻ SX #26 | "Cọc: Đã thu"; nút "Đổi ngày lắp lần 2" đổi 18/12 → 19/12 thành công, ngày xưởng xong tự dời 16/12 → 17/12, tin tới Thử Sản Xuất và Thử Sale. Sửa thêm câu chú thích dải mốc hạn ("Sale đổi ngày lắp thì mốc tự dời" sai với đơn có ngày riêng) |
| Trang Hạn | Có "Ngày hoàn thiện", "Ngày lắp" của thẻ Sản xuất (G14); mọi lệnh gọi 200 |
| Lắp đặt (bật 05/12) | Thêm Nhôm Kính Phúc Đạt vào khối "Vận chuyển – Lắp đặt" (như màn Quản trị khối). Bàn giao Lắp đặt từ thẻ SX #26 → thẻ Lắp đặt #1: ngày lắp 19/12 theo ngày riêng của đơn làm lại (530), lấy hàng 18/12 08:00. Lịch lắp tuần và Điều phối hiện địa chỉ lắp ở cả lượt giao và lượt lắp (537). Kanban Lắp đặt có thẻ ở cột Tiếp nhận |
| Tài khoản "Thử Lắp Đặt" | Trang chủ tải xong, ô nhật ký ghi "Cần quyền xem nhật ký", hết lỗi 500 (G1). Menu Lắp đặt có mục "Hạn" (G18). Thẻ #1: trước khi giao đội báo "Không có quyền xem bản ghi này" — đúng, vai đội lắp chỉ xem thẻ mình tham gia; sau khi quản trị giao phụ trách (gọi `sua_ban_ghi` dưới danh nghĩa quản trị) thì mở được, khách hiện tên viết tắt (298), có địa chỉ lắp. Tiếp nhận lệnh được. Báo sự cố "Thiếu / sai hàng" + "Cần xưởng xử lý": tin tới Thử Sản Xuất và Thử Sale. Nút "Tạo đơn làm lại" nằm trên thẻ Sản xuất cho quản đốc (quyền đơn phát sinh), không ở thẻ đội lắp — đúng thiết kế; bước này chưa bấm (cần tài khoản quản đốc), test 535 đã có |
| Màn điện thoại 375 px (đội lắp) | Không cuộn ngang; thanh đáy "Trang chủ · Lắp đặt – Vận chuyển · Thêm" xuống hai dòng, không cắt chữ (G19); nút chat nổi 44 px không đè "Bình luận". Lần tải đầu trắng khoảng 5–10 giây rồi mới hiện Kanban |
| Chưa bấm được | Quản đốc bấm "Tạo đơn làm lại" từ sự cố có ngày lắp lần 2 (535): cần đăng nhập tài khoản "Thử Sản Xuất". 

Dữ liệu thử thêm trên dev:
- thẻ SX #26 ngày lắp lần 2 đổi sang 19/12 (lý do "[THỬ-V6] kiểm nút đổi ngày lắp lần 2");
- thẻ Lắp đặt #1 (`76849eb8-d689-4d30-9b4e-ad89fd2a54a6`), con của SX #26: phụ trách Thử Lắp Đặt, đã tiếp nhận, một sự cố "[THỬ-V6-LAP] 1 tấm cánh trầy khi lắp, cần làm lại" (cần xưởng xử lý);
- deal #305: địa chỉ lắp "[THỬ-V6] 12 Đường Thử, Phường Thử, Quận Thử";
- cấu hình: Nhôm Kính Phúc Đạt thuộc khối "Vận chuyển – Lắp đặt" (gỡ: xoá dòng `cong_ty_khoi` đó, trigger tự tính lại phần được dùng).
