# Bài học vòng 4: 20 ca mới (ca 11–30)

Ngày 03/12/2026 · nhánh `viec/pkmax-bit`, commit `6d7765d` (đã gộp bốn nhánh sửa 460–471). Báo cáo cho người dùng (pkmax-bit).
Nguồn: `DANH-SACH-2.md`, `ca-11.md` … `ca-30.md`, `bai-hoc.md` (vòng 3, lỗ H1–H10), `../bao-cao-tong-hop.md`.
Phiên viết báo cáo này chỉ đọc và viết: không sửa mã, không migration, không chạm CSDL, không commit. Không tên / SĐT người thật (SĐT thử bỏ hết).

**Tóm tắt.** 20 ca mới không có ca nào "hoàn thành trơn tru". Chỉ **báo giá / hợp đồng**, **chi phí** và **nhiều lần lắp** là ba mảng mới lộ ra lỗ lớn. Bản sửa 460–471 chạy đúng ở những chỗ thấy được (gia hạn một lần, báo Sale khi gia hạn qua ngày lắp, thu không vượt deal, cổng so với ngày giao), nhưng có **hai tác dụng phụ mới** và **một đường vòng mở cổng**. Anh sẽ thấy: tiền vẫn khớp được **nhờ Sale sửa tay**, còn giấy tờ và xưởng thì lệch.

**Giới hạn cần đọc trước:**
- Dev (`localhost:5174`) đã áp 460–471 nhưng **vẫn không có công ty nào bật Lắp đặt – Vận chuyển**. Ca 14, 15, 24, 25, 26, 28 và phần lắp của ca 17, 19, 21 chỉ có **PGlite + mã**. Tin sự cố công trình (471) vì thế **chưa thấy trên giao diện lần nào**.
- Kế toán vẫn là vai Nhân viên, **không thấy deal của Sale**: mọi ca kế toán là đọc mã + PGlite, hoặc lời của vai.
- Phần Sale phần lớn là **gọi đúng API mà nút giao diện gọi** (khung trình duyệt ngừng vẽ). Quyền là quyền thật; **chữ, bố cục và các cảnh báo thuần giao diện thì chưa nhìn** (xem mục 6, ca 29).
- Tôi **không bấm, không chạy lại PGlite**. Tôi đọc lại mã cho khẳng định chính (mục 6).

---

## 1. Bảng 20 ca

Nhóm theo `DANH-SACH-2.md`. Cách xác nhận: **BẤM** = bấm giao diện dev · **API** = gọi API của giao diện, cùng token · **PGlite** · **MÃ**.

| Ca | Nhóm | Tình huống | Kết cục thật | Cách xác nhận |
|---|---|---|---|---|
| 11 | Ý khách · báo giá | Đổi thiết kế 3 lần, chốt v3, cọc theo v1 | **Giải được về tiền nhờ Sale tự huỷ / sửa đè**; giấy lệch (hai bản cùng "chấp nhận", đơn v1 còn 70 tr không sửa được) | API (Sale) |
| 12 | Ý khách · báo giá | 3 phương án, chọn rẻ rồi đổi | **Giải được nhờ sửa tay**; không có khái niệm "phương án"; giá trị deal lệch bản khách chọn | API (Sale) |
| 13 | Hợp đồng đổi | Thêm tủ trên rồi bớt | **Tiền đúng, xưởng chịu thiệt** (cắt 4/6 tấm, không đòi được); bớt không báo xưởng | API (Sale), BẤM (xưởng) |
| 14 | Ý khách | Lắp bếp trước, phòng khách sau 1 tháng | **Thất bại**: không lên lịch được đợt lắp 2 (lỗi mã: ngõ cụt) | PGlite + MÃ; BẤM (xưởng), API (Sale) |
| 15 | Ý khách | Đổi địa chỉ lắp sau khi lên lịch | **Giải được bằng điện thoại**; hệ thống chỉ là chỗ chép tay lại; địa chỉ không lan sang thẻ lắp | PGlite + MÃ; API (Sale) |
| 16 | Ý khách · chi phí | Khách mua thêm thiết bị qua thu mua | **Bỏ dở**: không ai theo dõi thiết bị (tin gửi Sale, Sale không mở được) | BẤM (xưởng), API (Sale), PGlite (thu mua) |
| 17 | Ý khách · tiền | Lắp trễ 10 ngày, khách đòi giảm | **Giải được nếu đòi trước khi trả đủ**; sau đó không có đường hoàn tiền; bên bán chưa đòi được xưởng | PGlite + MÃ; API (Sale); BẤM (xưởng) |
| 18 | Ý khách · tiền | Xuất hoá đơn tên công ty khác, tách 2 hoá đơn | **Không giải được**; đường vòng bằng phát sinh làm sai thuế | PGlite + MÃ; API (Sale) |
| 19 | Ý khách · tiền | Đợt 2 trễ, khách đòi giao trước | **Hàng giao trước khi thu Đợt 2 mà cổng không cần ghi đè** (Sale dời hạn đợt) | PGlite + MÃ |
| 20 | Hợp đồng đổi · chi phí | Bỏ một hạng mục sau khi mua vật tư | **Giải được vì chưa ai đặt mua**; nếu đã mua thì bỏ dở, không trả kho / NCC | BẤM (xưởng), API (Sale), PGlite (thu mua) |
| 21 | Lỗi | Sale đo sai | **Cự lộn giải nhanh** (Sale nhận lỗi); chi phí và "lỗi đo" chỉ nằm trong chữ | BẤM (xưởng, Sale), PGlite (lắp) |
| 22 | Lỗi · chi phí | Xưởng cắt sai, mua lại | **Giải về tiến độ, không về chi phí** (mua lại vào thẳng chi phí bên bán) | BẤM (xưởng, Sale), PGlite (thu mua) |
| 23 | Lỗi · chi phí | NCC giao đá sai màu, trễ 10 ngày | **Bỏ dở một nửa**: đá không có lịch lắp; không ai đổi được NCC | BẤM (xưởng, Sale), PGlite (thu mua) |
| 24 | Lỗi · chi phí | Vỡ kính khi vận chuyển, xe thuê ngoài | **Giải phần hàng, chưa giải tiền**; ghi tiền lại sinh một "sự cố" giả | PGlite + MÃ |
| 25 | Lỗi | Bản lề hỏng sau 1 tuần: bảo hành | **Giải được qua đường vòng 7 bước**, mất ngày lắp gốc, đội không gọi được khách | PGlite + MÃ; BẤM (Sale, xưởng) |
| 26 | Lỗi · chi phí | Thợ làm trầy sàn, khách đòi đền | **Giải trên giấy, sai chiều tiền** (tiền ra thành hoá đơn chưa thu) | PGlite + MÃ; Sale, kế toán trả lời |
| 27 | Chi phí | Đơn đủ loại chi phí → lãi gộp | **Không ra lãi gộp thật** (95% "tạm tính" thay vì khoảng 37%; kế toán bên bán không thấy số) | PGlite + MÃ |
| 28 | Chi phí | Phí cẩu tầng 15 không ai báo | **"Ai trả" chưa giải**; một lần cẩu thành 3 chỗ ghi, chi phí tính gấp đôi | PGlite + MÃ |
| 29 | Hợp đồng đổi | Ký lại 3 lần, mỗi lần đổi đợt | **Sai dây chuyền**: xưởng cầm hạng mục hợp đồng cũ (tủ áo đã bỏ, thiếu kệ tivi) | API (Sale), BẤM (xưởng) |
| 30 | Báo giá | Báo giá hết hạn, giá vật tư +8%, khách đòi giữ giá | **Khách giữ giá, không ai duyệt** (Sale tự chuyển báo giá hết hạn thành đơn) | API (Sale) |

Đếm kết cục: giải được nhờ sửa tay / ngoài hệ thống 8 (11, 12, 15, 17 một phần, 20, 21, 22, 25) · thất bại hoặc không giải được 3 (14, 18, 27) · bỏ dở 3 (16, 23, 13 một phần) · giải trên giấy nhưng sai tiền 3 (24, 26, 28) · hở / sai dây chuyền 3 (19, 29, 30).

## 2. Bản sửa 460–471

Đã gộp vào `viec/pkmax-bit` (`git log`: các merge `sua-cong-tien`, `sua-sx-han`, `sua-lap-dat`, `sua-giao-dien`). Bảng dưới là điều **các ca thấy**.

| Bản sửa | Thấy được | Tình trạng |
|---|---|---|
| **460** cổng không nhảy qua được, hạn đợt so với ngày giao, ghi đè báo Sale | Ca 19 (PGlite): kéo qua cột bị chặn; Đợt 2 chưa tới hạn mà hạn ≤ ngày giao thì cổng chặn; ghi đè có báo Sale + dòng trên deal | **Chạy đúng (PGlite, chưa bấm thật).** **Còn hở:** dời hạn đợt sang sau ngày giao thì cổng tự mở, **không cần ghi đè**, không lý do, không báo kế toán (ca 19). Ghi đè vẫn không báo kế toán |
| **461** thu không vượt deal; nhật ký khoản thu; nhật ký lịch thanh toán; Công nợ cộng hoá đơn âm; ô số tiền | Ca 17 (PGlite): thu 30 tr bị chặn "vượt số còn phải thu của deal"; thu nốt 25 tr được. Ca 19: nhật ký sửa đợt có dòng | **Chạy đúng.** **Còn hở:** Công nợ hiện hai dòng (+5 tr và −5 tr) cho deal đã xong, đọc như còn nợ (ca 17, cố ý của 461); kế toán vẫn không đọc được nhật ký (RLS); cảnh báo tổng đợt ≠ hoá đơn có trong mã nhưng ca 29 làm bằng API nên **chưa thấy trên giao diện**; ô số tiền phát sinh Sale gọi bằng API nên **chưa bấm lại ô** |
| **465** gia hạn theo phát sinh một lần, chọn bên | Ca 22 **BẤM**: phải chọn bên (khách / nội bộ / bên thứ ba), lần hai bị chặn "mỗi phát sinh chỉ gia hạn một lần" | **Chạy đúng khi bấm thật.** **Còn hở:** vẫn chưa có bên "xưởng", "nội bộ" gộp Sale, xưởng, đội lắp (ca 17, 22) |
| **466** phụ trách thẻ Sản xuất, hạn, ngày nghỉ, báo đỏ ngày lắp | Ca 13, 16, 20–23 **BẤM**: thẻ mới không phụ trách, chuông quản đốc có tin "Lệnh sản xuất mới … chưa có người phụ trách". Ca 29: hạn thẻ theo ngày hoàn thiện | **Chạy đúng.** **Tác dụng phụ mới:** Sale không còn là phụ trách nên **403 khi mở thẻ Sản xuất** (ca 13, 16): không dừng được đơn mình tạo, không thấy yêu cầu thiết bị, tin đặt / hàng về vẫn gửi người tạo = Sale. Tin đổi ngày / hạng mục vẫn đi theo `phu_trach_id` nên khi thẻ chưa có phụ trách thì quản đốc không nhận (ca 29) |
| **467** báo Sale khi xưởng gia hạn qua ngày lắp | Ca 22 **BẤM**: Sale có tin "Xưởng gia hạn … sau ngày lắp" | **Chạy đúng.** **Còn hở:** tin không gấp, không bắt Sale chọn dời ngày lắp |
| **468** khoá thẻ cùng công ty khi deal huỷ / xoá | Chưa có ca nào huỷ deal lại (ca 13 chỉ bớt) | **Chưa thấy.** Ca 13 cho thấy **bớt (phát sinh giảm) không phải huỷ nên không khoá**: xưởng vẫn "Chờ mua" |
| **470** lịch lấy hàng một lần Lưu, lý do, báo cả đội | Ca 14 (PGlite): đặt ngày lấy hàng đợt 2 bị chặn "sau ngày lắp 23/12" | **Chưa thấy trên giao diện.** Ngõ cụt do lỗi **cũ** của `dat_ngay_lap` (mục 3, M5), không do 470 |
| **471** sự cố công trình theo mức, không xoá | Ca 24, 25, 26, 28 (PGlite): báo đúng điều phối + Sale + xưởng theo mức; không xoá được; đóng có cách xử lý; báo được cả trên thẻ đã kết thúc | **Chạy đúng (PGlite, chưa bấm thật).** **Tác dụng phụ mới:** phát sinh **tiền** loại tên "Sự cố…" bị tự nâng thành sự cố (ca 24, 26, 28): sự cố giả mở mãi, Sale nhận tin thừa. **Còn hở:** kế toán không được báo; không có ô bên chịu |
| **Giao diện** hỏi lại khi thắng deal, hộp lý do, chữ theo vai | Chưa ca nào bấm thắng deal bằng nút | **Chưa thấy** |

**Tóm lại:** bản sửa làm đúng việc đã hứa ở chỗ thấy được. Hai lỗi do chính bản sửa: **471 tự nâng phát sinh tiền thành sự cố**, và **466 làm Sale mất xem thẻ Sản xuất**. Một đường vòng làm vô hiệu cổng: **dời hạn đợt**.

## 3. Lỗ hệ thống mới và so với H1–H10

### 3.1 Lỗ mới (M1–M12)

| # | Lỗ mới | Ca chứng minh | Biểu hiện |
|---|---|---|---|
| **M1** | **Báo giá nhiều phiên bản không có "bản hiệu lực"; không có đối tượng hợp đồng / phụ lục.** Chốt bản mới không thay bản cũ; hai bản cùng "chấp nhận"; mỗi lần chuyển sinh đơn + hoá đơn mới cộng dồn; đơn đã lập hoá đơn không sửa được; hoá đơn sửa đè nên mất bản cũ; dòng hàng thẻ chỉ một bộ nên "phương án" phải ghi đè | 11, 12, 29, 30, 13 | Doanh thu 148 tr cho deal 78 tr; BG v1 và v3 cùng chấp nhận; DH v1 70 tr mãi mãi |
| **M2** | **Đợt thanh toán không đi theo hợp đồng, hoá đơn, lần lắp.** % cọc trôi (30% thành 27 – 38%); tổng đợt ≠ hoá đơn lưu được; điều khoản trên hoá đơn sót chữ cũ; đợt không gắn lần lắp; phát sinh không vào đợt | 11, 13, 14, 19, 28, 29 | Cổng không giữ được đợt của lần lắp 2; Đợt 2 dời hạn bằng tay để mở cổng |
| **M3** | **Chi phí không có sổ, loại, đối tác, bên chịu.** Giá vốn dòng hàng không vào lãi gộp; giá đặt xưởng luôn trống; nhân công xưởng, hoa hồng, cước xe thuê, vật tư hỏng, chênh giá NCC: không chỗ ghi; lãi gộp "tạm tính" sai gần 3 lần | 16, 17, 20, 22, 23, 24, 27, 28 | Quản trị thấy 95%, kế toán bên bán thấy trống |
| **M4** | **Phát sinh gộp "thu thêm" và "đền ra" làm một loại.** Tiền phải trả khách / nhà xe / NCC thành hoá đơn bán "chưa thu" không người nợ, sai chiều; một khoản thành 2–3 chỗ ghi, không cảnh báo trùng; phát sinh có phí vào công nợ khi khách chưa đồng ý; phát sinh không mang thuế | 24, 26, 28, 27, 18 | Chi phí cẩu 2 tr tính 4 tr; hoá đơn tách mất 4 tr VAT |
| **M5** | **Nhiều lần lắp / giao: deal chỉ một ô ngày lắp; `dat_ngay_lap` chỉ dời thẻ cách 2 bước.** Thẻ Lắp đặt của đơn con (3 bước) không dời theo → ngõ cụt khi đặt ngày lấy hàng; mất ngày lắp gốc khi bảo hành | 14, 23, 25, 21 | Đợt lắp 2 kẹt ngày cũ; điều phối không đặt được, Sale không sửa được |
| **M6** | **Không có bảo hành, không có lắp lại.** Không hạn bảo hành, không loại đơn "bảo hành" miễn phí, thẻ Lắp đặt lần 2 không ghi là bảo hành, đội không xem được SĐT khi thẻ đã đóng | 25, 21 | Bảo hành đi qua dời ngày lắp + bắt "bên gây trễ" |
| **M7** | **Thu mua khép kín với xưởng.** Xưởng không thấy đơn mua (NCC, ngày hẹn); đơn đã gửi không sửa ngày hẹn; NCC giao sai chỉ nhận hoặc huỷ; huỷ đơn mua đưa yêu cầu về "chờ mua" (bị mua lại) và không báo; không có trả NCC / kho dư / giao thẳng công trình; tin đặt / hàng về chỉ tới người tạo yêu cầu (Sale) | 16, 20, 22, 23 | Thiết bị về xưởng rồi bốc lần nữa; đá không lịch |
| **M8** | **Thay đổi hợp đồng không lan xuống xưởng và đội.** Bớt không báo, không nối đơn SX con, không rút hạn +3 ngày; hạng mục thẻ SX theo bản cũ; đơn làm lại / đơn phát sinh không mang hạng mục; ghi chú Sale có tiền chép sang xưởng | 13, 20, 29, 21 | Xưởng đóng tủ khách đã bỏ |
| **M9** | **Hoá đơn: không người mua / MST theo hoá đơn, không tách hoá đơn, không số hoá đơn điện tử.** Mỗi đơn một hoá đơn; hoá đơn lấy khách của deal | 18 | Không giải được; đường vòng sai thuế |
| **M10** | **Giá và giảm giá không người duyệt.** Chuyển báo giá hết hạn thành đơn, chiết khấu 5% ở lần ký lại, giữ giá: Sale tự quyết, không lý do, không dấu; lập được báo giá hạn đã qua | 30, 29, 11, 17 | Giảm 4 tr ngoài chính sách (CLAUDE.md 2.8) |
| **M11** | **Địa chỉ, số đo, màu chép một lần vào chữ.** Đổi địa chỉ không lan sang thẻ lắp, không báo điều phối; không có "địa chỉ công trình" riêng; số đo / mã màu không phải trường | 15, 21 | Đội tới nhầm nhà nếu Sale quên gọi |
| **M12** | **Bên gây trễ / bên chịu thiếu "xưởng", "Sale", "đội lắp".** "Nội bộ" gộp cả ba nên không làm bằng chứng trừ riêng ai; khoản bồi thường không nối với lần trễ; hoàn tiền không có đường | 17, 21, 22, 26 | Không đòi được xưởng, không đòi được đội lắp |

### 3.2 So với H1–H10 của `bai-hoc.md`

| H | Lỗ cũ | Ở 20 ca mới | Ghi chú |
|---|---|---|---|
| H1 | Không người phân xử, không bên chịu | **Lặp mạnh** (17, 21, 22, 24, 26, 28) | Hoá thành M3, M4, M12: tiền cụ thể |
| H2 | Không huỷ / tạm dừng / quyết toán | **Lặp** (13 bớt, 20 bỏ hạng mục, 29) | "Bớt" khác "huỷ": 468 không áp (mục 2) |
| H3 | Không biên bản giao nhận, chuyến giao | **Lặp** (14, 23, 25, 24) | Mở rộng thành M5, M6: nhiều lần lắp, bảo hành |
| H4 | Không người thay khi vắng, không leo thang | **Nhẹ** (23: không ai đổi được NCC) | Ca 23 là thiếu **quyền thu mua**, không phải vắng người |
| H5 | Kế toán thiếu vai, quyền, sổ | **Lặp mạnh** (mọi ca có kế toán; Sale ghi thay; kế toán 0 tin) | Thêm: lãi gộp trống với kế toán bên bán (ca 27) |
| H6 | Cổng chỉ chặn đi tuần tự | **Lặp** (19: dời hạn đợt mở cổng; 30: chuyển báo giá hết hạn) | 460 vá nhảy cột; còn đường dời hạn |
| H7 | Thông báo sai người / không có | **Lặp mạnh** (13, 16, 20, 24–29) | 466 và 471 vá một phần; 466 phát sinh tác dụng phụ |
| H8 | Thông tin không đi hết chuỗi | **Lặp mạnh** (13, 20, 21, 29) | Thành M8, M11 |
| H9 | Sửa sai mất dấu | **Lặp** (13 xoá, 29 sửa đè hoá đơn) | 461 có nhật ký nhưng kế toán không đọc |
| H10 | Tiền vô hình với deal chưa bàn giao | **Chưa kiểm** (không ca mới nào) | Giữ nguyên |
| — | M1, M2, M3 (một phần), M4, M6, M7, M9, M10 | **Mới** | Cả báo giá / hợp đồng, thu mua, bảo hành, hoá đơn |

## 4. Bảng "đủ loại chi phí"

"Vào lãi gộp?" theo `tien_du_an` (`299_thu_mua_tu_bao_gia.sql`): bốn nguồn `dat_xuong`, `mua_hang`, `phi_vc_ld`, `phat_sinh`. Giá vốn dòng hàng (258) **không** nằm trong bốn nguồn.

| Loại chi phí (ca) | Ghi được ở đâu | Vào lãi gộp? | Vấn đề |
|---|---|---|---|
| Giá vốn dòng hàng (27) | Ô giá vốn ở dòng hàng báo giá / hoá đơn (`gia_von`, 258) | **Không** (MÃ: `tien_du_an` không đọc `gia_von`) | Khoản lớn nhất không vào |
| Vật tư mua theo dự án, thiết bị (16, 22, 23) | Đơn mua của yêu cầu vật tư | Có, nguồn `mua_hang`, nếu đơn đã gửi | Không thấy riêng từng dòng; với xưởng riêng thì **tính hai lần** khi có giá đặt xưởng |
| Giá đặt xưởng (27) | **Không có chỗ** | Nguồn `dat_xuong` **luôn trống** | Lãi gộp "tạm tính" sai |
| Nhân công xưởng (13, 27) | Chỉ "phát sinh có phí" trên thẻ SX (quản trị ghi) | Có, nguồn `phat_sinh`, nhưng sinh hoá đơn bán của xưởng không khách | Quản đốc không ghi được |
| Công đã làm khi bớt / huỷ hạng mục (13, 20) | **Không ghi được** | Không | Xưởng chịu |
| Vật tư hỏng, mua lại (22) | Yêu cầu mua lại (chữ trong tên) | Có, vào thẳng `mua_hang` bên bán | Sai cho bên bán (không cờ lỗi xưởng) |
| Vật tư dư, đã mua rồi bỏ (20) | **Không có** "trả NCC / kho dư" | Ở lại dự án | Không giảm được |
| NCC giao sai / trễ, bồi thường NCC (23) | **Không ghi được** | Không | Cần "đổi hàng", "giảm phải trả NCC" |
| Chênh giá vật tư +8% (30) | Không có | Không | Phần mất không hiện |
| Vận chuyển + lắp trọn gói (27) | Giá trị thẻ Lắp đặt | Có, nguồn `phi_vc_ld` | Một số trọn gói, không tách công lắp |
| Gửi xe, cẩu (27, 28) | Phát sinh có phí / sự cố có phí trên thẻ Lắp đặt | Có, nguồn `phat_sinh` | Ghi trùng không cảnh báo; hoá đơn bán công ty lắp không người nợ |
| Xe thuê ngoài, cước (24) | **Không ghi được** | Không | Không có đối tác vận chuyển |
| Nhà xe đền (24) | Phát sinh có phí → hoá đơn "chưa thu" | Có (sai) | **Sai chiều** |
| Đền khách: trầy sàn, bồi thường trễ (17, 26) | Phát sinh giảm trên deal → hoá đơn âm | Giảm doanh thu, không vào chi phí | Không đòi lại được thợ / xưởng |
| Bảo hành, chuyến đi bảo hành (25) | Đơn con không giá | Không | Không có "bảo hành, không tính khách" |
| Chuyến giao thêm / giao lại (14, 15, 24) | Không ghi được | Không | — |
| Hoa hồng giới thiệu (27) | **Không có chỗ** | Không | Chi phí bán hàng thật |
| Công làm báo giá, thiết kế nhiều bản (11, 12) | Không có | Không | — |
| Phí cẩu tính khách (28) | Phát sinh có phí trên deal | Doanh thu +2 tr | Vào công nợ khi khách chưa đồng ý |
| Tách hoá đơn qua phát sinh (18) | Phát sinh có phí 44 tr | Doanh thu | Thuế = 0, **khai thiếu 4 tr** |

## 5. Đề xuất chức năng, xếp ưu tiên

Mọi thoả thuận giữa vai là **[đề xuất]**, không phải luật đã duyệt. "TRÌNH ANH HÙNG" = tiền, cách ghi sổ, quyền, dữ liệu giữa công ty, người phân xử, giá cho khách (CLAUDE.md 2.5, 2.7, 2.8).

### 5.1 Làm được ngay (siết, báo, cảnh báo, sửa lỗi mã; không đổi ai thấy gì)

| Ưu tiên | Chức năng | Gốc | Sửa |
|---|---|---|---|
| 1 | **Sửa lỗi mã `dat_ngay_lap`**: dời cả thẻ cách 3 bước (cùng tập thẻ mà phần kiểm ngày lấy hàng dùng): `466` dòng 246–248 so với 267–268. Mở lối "lắp lần 2" | ca 14, 25, 21, 7 | MG |
| 2 | **471 không tự nâng phát sinh có phí / giảm loại tên "Sự cố…" thành sự cố**; thêm loại "Bồi thường / ghi chú tiền" | ca 24, 26, 28 | MG |
| 3 | **Dời hạn đợt đã tới hạn (theo ngày giao): bắt lý do + báo kế toán**, cổng tính như ghi đè; ghi đè và dời hạn đều báo kế toán (tin không số tiền). Việc **ai được dời** giữ TRÌNH | ca 19 | MG |
| 4 | **Chuyển báo giá thành đơn**: cảnh báo khi cùng deal đã có bản "chấp nhận" khác; không lập báo giá hạn đã qua; báo giá quá hạn muốn chuyển thì bắt lý do (người duyệt: TRÌNH) | ca 11, 12, 30 | MG+GD |
| 5 | **Cảnh báo deal có hơn một hoá đơn chưa huỷ**, và cảnh báo ghi trùng phát sinh (cùng thẻ, loại, số, ngày) | ca 11, 27, 28 | MG+GD |
| 6 | **Tin thay đổi không rơi vào khoảng trống**: tin đặt mua / hàng về / đổi ngày / bớt gửi phụ trách thẻ **và** người nhận lệnh mặc định (quản đốc) khi chưa có phụ trách; yêu cầu tự tạo lúc bàn giao có **ngày cần** = ngày hoàn thiện | ca 16, 29, 13 | MG |
| 7 | **Phát sinh giảm báo xưởng** (tin không số tiền) và **rút hạn +N ngày** của phát sinh tăng tương ứng; chọn được "đảo phát sinh nào" | ca 13, 20 | MG+GD |
| 8 | **Thẻ Sản xuất lấy hạng mục theo hoá đơn / đơn đang hiệu lực**, đơn phát sinh và đơn làm lại mang hạng mục; không chép ghi chú có tiền sang xưởng | ca 29, 13, 21, 20 | MG |
| 9 | **Đơn mua**: huỷ đơn → yêu cầu "tạm dừng" (không về "chờ mua") và báo phụ trách; sửa ngày hẹn giao đơn đã gửi; xưởng xem **trạng thái** đơn mua của thẻ mình (không giá) | ca 20, 23, 16 | MG+GD |
| 10 | **Trường "Địa chỉ lắp" riêng** trên deal (mặc định = địa chỉ khách, hoặc lấy từ phiếu khảo sát); thẻ lắp đọc, đổi sau khi có lịch thì báo điều phối + đội; số đo / mã màu là trường | ca 15, 21 | MG+GD |
| 11 | **Phát sinh có phí "chờ khách đồng ý"**: chưa lập hoá đơn, chưa vào công nợ | ca 28, 10 | MG+GD |
| 12 | **Tin 467 đánh gấp**; **kế toán nhận tin** "có điều chỉnh giảm" / "sự cố ảnh hưởng tiền" (không số tiền) | ca 22, 17, 28 | MG |
| 13 | **Màn Công nợ gộp theo deal**: một dòng "còn phải thu của deal", bấm mới thấy hoá đơn | ca 17 | GD |
| 14 | **Lãi gộp**: thiếu giá đặt xưởng / giá vốn thì không hiện số, ghi "chưa có giá vốn / giá đặt xưởng" | ca 27 | GD |
| 15 | **Sale thấy trạng thái** (không giá) của thẻ SX và yêu cầu mua của deal mình, sau khi 466 bỏ Sale khỏi phụ trách (quyền xem: nếu chỉ là trạng thái thì làm ngay, nếu chi tiết thì TRÌNH) | ca 13, 16 | MG+GD |

### 5.2 TRÌNH ANH HÙNG

| Ưu tiên | Chức năng | Vì sao phải trình | Ca |
|---|---|---|---|
| A | **Hợp đồng / phụ lục có số phiên bản và bản hiệu lực**; chốt bản mới thay bản cũ; **chuyển khoản thu sang hoá đơn mới**; hoá đơn "Điều chỉnh" trỏ hoá đơn gốc; đợt thanh toán đi theo phụ lục; giá trị deal theo bản hiệu lực [đề xuất của Sale, kế toán] | Cách ghi sổ, tiền, dữ liệu xuống xưởng | 11, 12, 29, 13 |
| B | **Sổ chi và đối tác**: loại chi phí (vật tư, nhân công, vận chuyển, lắp, cẩu, gửi xe, hoa hồng), nhà cung cấp, nhà xe, xưởng, đội lắp; **bên chịu** (khách / bên bán / xưởng / đội lắp / Sale đo sai); phải trả giữa công ty; giá vốn và giá đặt xưởng **một** trong hai vào lãi gộp | Tiền, cách ghi sổ, dữ liệu giữa công ty | 16, 17, 20–28 |
| C | **Người duyệt giá**: giữ giá báo giá hết hạn, chiết khấu khi ký lại, giảm tiền; ngưỡng nào Sale tự quyết | Giá cho khách thật (2.8) | 30, 29, 11, 17 |
| D | **Mô hình nhiều lần lắp**: ngày lắp theo từng thẻ Lắp đặt, deal giữ danh sách đợt, đợt thanh toán gắn lần lắp; **bảo hành** (hạn, miễn phí, ai chịu) | Đổi mô hình + tiền | 14, 23, 25 |
| E | **Hoá đơn**: người mua / MST theo hoá đơn, tách hoá đơn, số hoá đơn điện tử (Q-KT7) | Thuế, cách ghi sổ | 18 |
| F | **Chiều "chi / đền cho khách"** tách khỏi "thu thêm"; trừ vào đội lắp / lương; **hoàn tiền** có người duyệt | Tiền | 17, 24, 26 |
| G | **Quyền thu mua cho một vai thật**; "giao thẳng công trình"; trả NCC / kho dư | Người và quyền | 16, 20, 23 |
| H | **Kế toán bên bán thấy tổng chi phí** ở công ty khác (không dòng chi tiết) | Nới quyền xem giữa công ty | 27 |
| I | Ai được **dời hạn đợt đã tới hạn** | Quyền tiền (461 đã để TRÌNH) | 19 |
| J | Chi phí nội bộ của xưởng: bên bán chỉ thấy **giá đặt xưởng trọn gói** + phát sinh nội bộ có bên chịu; sổ vật tư và công thợ là sổ riêng của xưởng [thoả thuận xưởng + kế toán, **[đề xuất]**] | Ai thấy số giữa công ty | 27 |

## 6. Kiểm lại trong mã

| Khẳng định trong ca | Kết quả | Chỗ xem |
|---|---|---|
| `tien_du_an` không đọc giá vốn dòng hàng; nguồn `dat_xuong` không có dòng nào (ca 27) | **XÁC NHẬN**: `299` có 0 chỗ `gia_von`, chỉ liệt kê bốn nguồn | `database/299_thu_mua_tu_bao_gia.sql` dòng 179–189 |
| Chuyển báo giá không đặt bản khác "thay thế"; chỉ chặn đơn thứ hai của **cùng** báo giá (ca 11, 12) | **XÁC NHẬN**: `chuyen_chung_tu` chỉ `update … where id = p_id` rồi kiểm `goc_id = p_id` | `086_chung_tu_ban_hang.sql` dòng 171–185 |
| Báo giá hết hạn vẫn chuyển thành đơn, không lý do (ca 30) | **XÁC NHẬN**: `chuyen_chung_tu` không đọc `han`; `han` chỉ là cột "hiệu lực đến" | `086` dòng 26, 171–185 |
| Mỗi đơn chỉ một hoá đơn (ca 18) | **XÁC NHẬN** | `086` dòng 182 |
| Phát sinh có phí sinh hoá đơn thuế = 0; phát sinh giảm sinh hoá đơn "đã thu" (ca 18, 17, 26) | **XÁC NHẬN**: `tien_thue = 0`, `thue = 0`, trạng thái `case when v_giam then 'da_thu'` | `425_phat_sinh_giam_va_han.sql` dòng 76–82 |
| `dat_ngay_lap` dời thẻ cách ≤ 2 bước, phần kiểm ngày lấy hàng đi 3 bước (ca 14) | **XÁC NHẬN**: dòng 267–268 chỉ `lk` và `l1→l2`; dòng 246–248 có thêm `l3` | `466_phu_trach_han_the_sx.sql` |
| 471 tự nâng loại tên "Sự cố…" thành sự cố (ca 24, 26, 28) | **XÁC NHẬN**: `if v_muc is null and new.loai_ten not like 'Sự cố%' then return new` | `471_su_co_cong_trinh.sql` dòng 51 |
| Cảnh báo tổng đợt ≠ hoá đơn (ca 29 nói "dev chưa có") | **LỆCH**: mã **có** (`lechTongDot`, dòng cảnh báo 378). Ca 29 làm bằng API nên **không thể thấy cảnh báo giao diện**. Không phải lỗ | `frontend/src/lib/dotCoc.js` dòng 30–33; `KhoiChungTu.jsx` dòng 378 |
| Ô số tiền phát sinh: nhánh 461 đã đổi sang ô chữ (K5) | **XÁC NHẬN trong mã** (`OSo`); **chưa bấm lại** vì ca dùng API | `KhoiHanhTrinh.jsx` (diff nhánh 461) |
| Bản sửa 468 chỉ khoá khi deal xoá / ở cột huỷ (ca 13 bớt không khoá) | **XÁC NHẬN**: khoá "xoa" / "huy" theo deal gốc | `468_khoa_the_khi_deal_dung.sql` mô tả đầu file |
| Thẻ Sản xuất không còn nhận Sale làm phụ trách (466), nên Sale 403 (ca 13, 16) | **XÁC NHẬN phần 466** (mô tả đầu file); **403 là BẤM / API của vai**, tôi chưa tự kiểm RLS | `466_phu_trach_han_the_sx.sql`; ca 13, 16 |
| Dời hạn đợt mở cổng không cần ghi đè (ca 19) | **XÁC NHẬN theo thiết kế**: 460 so hạn đợt với ngày giao; `luu_dot_tt` chỉ cần quyền sửa (461 thêm nhật ký, không thêm điều kiện) | `460`, `461`, `086` `luu_dot_tt` |
| Các điểm thuần giao diện hoặc thu mua (xưởng không vào Thu mua, minh chứng, tin "đã tiếp nhận" thừa, huỷ đơn mua đưa yêu cầu về "chờ mua", `thong_tin_lenh`) | **Chưa đọc lại mã**: giữ theo biên bản ca | — |

## 7. Bài học chung

1. **Tiền khớp được nhờ Sale sửa tay; giấy tờ và xưởng thì không.** Mọi ca báo giá / hợp đồng kết thúc bằng "huỷ, sửa đè, làm lại tay". Hệ thống thiếu khái niệm **bản hiệu lực** và **phụ lục**.
2. **Chi phí là mảng trống lớn nhất.** Có bốn nguồn trong lãi gộp nhưng một nguồn luôn trống, một khoản lớn nhất (giá vốn) không vào; còn lại phải ghi bằng "phát sinh" vốn dành cho thu tiền khách, nên sai chiều và ghi trùng.
3. **Bản sửa 460–471 đúng ở chỗ thấy được**, nhưng cần xem lại hai tác dụng phụ (471 sự cố giả, 466 Sale mất xem thẻ) và đường dời hạn mở cổng trước khi coi là xong.
4. **Thay đổi ở phía bán (bớt, đổi hạng mục, đổi địa chỉ, đổi ngày) không lan xuống xưởng và đội.** Đây là lỗ lặp xuyên 7 ca.
5. Chưa kiểm chứng trên giao diện: Lắp đặt – Vận chuyển (cả 471), thẻ ở công ty khác, góc nhìn kế toán xem deal của người khác, huỷ deal sau 468, hộp hỏi lại khi thắng deal.
