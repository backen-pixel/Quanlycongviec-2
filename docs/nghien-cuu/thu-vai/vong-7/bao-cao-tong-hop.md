# Vòng 7: báo cáo tổng hợp

PM lập 07/12/2026, gom từ `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md` và `ghi-chu-pm.md` cùng thư mục.
Yêu cầu của người dùng (pkmax-bit): tạo tình huống khách và tình huống lỗi cho từng vai, để bốn vai dùng hệ thống hiện có tự giải quyết. Từ giữa vòng: **chỉ thao tác trên giao diện**, không gọi lệnh.

## 1. Cách làm và giới hạn

- 16 tình huống (mỗi vai 2 do khách, 2 do chính mình làm sai) + bước dựng dữ liệu. Tất cả **bấm thật** trên dev, mỗi vai một địa chỉ riêng `<vai>.localhost:5174`.
- Deal A #367, Deal B #368 **không chốt được**: phiếu khảo sát bắt tải ảnh, phiên tự động không chọn được tệp. PM cho dùng chuỗi thẻ đã chốt có sẵn thay Deal A: deal **#305**, Sản xuất #23 / #26 / #27 / #28, Lắp đặt **#1**.
- Vòng bị gián đoạn nhiều vì môi trường (mục 7): đăng nhập bị xoá, CSDL dev chậm, một phiên khác sửa mã giữa vòng.
- Chưa kiểm được: 540 trên giao diện (cần công ty lắp thứ hai), L4 đổi đội (tài khoản thử là vai Đội lắp), K1 / K2 / K4 phía kế toán (tài khoản kế toán không thấy deal).

## 2. Kết quả từng tình huống

| # | Tình huống | Kết cục | Mức cao nhất |
|---|---|---|---|
| S0 | Dựng Deal A, B | Không chốt được: bắt ảnh hiện trạng, "Xoá việc" không giúp | chặn (do lượt thử); với người thật: gây phiền |
| S1 | Khách đã cọc xin thêm tủ trên (#305) | Phần Sale tự giải; ô tiền và ô xưởng dễ bị quên | gây phiền |
| S2 | Khách phàn nàn trễ, đòi ngày lắp chắc chắn (#305) | Tìm được ai giữ, nhắc được; **không có một ngày lắp đúng để báo khách** | gây phiền |
| S3 | Sale báo giá thiếu hạng mục (#368) | Tự giải, phải biết mẹo bỏ trống bộ phận; kế toán nhận tin và thấy việc ở "Của tôi" | gây phiền |
| S4 | Sale ghi sai địa chỉ lắp khi đã có lịch (#305) | Tự giải; đội lắp được báo, lịch đổi theo | nhỏ |
| X1 | Khách đổi màu cánh khi xưởng đã cắt (#305 → SX #23) | Xưởng nhận ô mà **không biết phải làm gì** | gây phiền, gần chặn |
| X2 | Khách giục lấy hàng sớm 3 ngày (SX #27) | Tự giải; xưởng đổi thẳng ngày lắp hẹn khách, Sale không duyệt | gây phiền, TRÌNH |
| X3 | Xưởng cắt sai 2 tấm (SX #26 → đơn làm lại #27) | Tự giải; ngày lắp lần 2 không về deal | gây phiền, gần chặn |
| X4 | Xưởng quên tiếp nhận 2 ngày | Nhắc sau 24 giờ, một lần, chỉ người phụ trách thẻ | gây phiền |
| L1 | Khách vắng nhà (LĐ #1) | Tự giải, phải đi vòng | gây phiền |
| L2 | Khách thấy cánh trầy (LĐ #1 → đơn làm lại #28) | Tự giải một phần: phải hạ mức sự cố vì bắt ảnh | gần chặn |
| L3 | Đội khoan hỏng ống nước (LĐ #1) | Như L2; Sale xác nhận không được báo | gần chặn |
| L4 | Giao 2 đơn cùng giờ cho một đội | Không dựng được (vai tài khoản thử, chỉ một thẻ Lắp đặt) | — |
| K1 | Khách chuyển thiếu đợt 2 (#305) | Bế tắc: kế toán không thấy deal | chặn, TRÌNH |
| K2 | Khách bớt sau phát sinh, đòi hoá đơn đúng số | Bế tắc như K1; ô tiền ở quản trị | chặn, TRÌNH |
| K3 | Kế toán ghi thu nhầm deal (#369) | Tự giải; xoá khoản thu không để dấu vết trên giao diện | nhỏ |
| K4 | Kế toán quên xuất hoá đơn | Không dựng được (deal không chốt), khối luôn trống với kế toán | chặn, TRÌNH |

## 3. Câu hỏi chính: khi có phát sinh, có ai bị quên không?

**Có.** Phiếu phát sinh (538) và phân công theo dự án (539) chạy đúng phần chúng làm, nhưng còn sáu chỗ để người cần biết không biết:

1. **Ô của xưởng không mang nội dung phát sinh** (X1). Tên ô chỉ là "Làm phần phát sinh: <loại> có / không phí", mô tả trống. Xưởng không mở được deal nên không biết "khách đổi màu cánh". Phải hỏi Sale ngoài hệ thống.
2. **Phát sinh không tự mở ô Xưởng** (S1, X1). Phát sinh có phí thêm hạng mục chỉ mở ô Sale và ô tiền; phát sinh không phí không mở ô nào. Ô xưởng chỉ có khi Sale nhớ bấm "Thêm ô", và máy tự gắn vào một thẻ Sản xuất (#23), không cho chọn thẻ đúng.
3. **Tiền phát sinh không tới kế toán** (S1, K2). Ô "Thu tiền phát sinh" giao cho người chốt tiền đầu tiên, trên dev là tài khoản quản trị. "Thêm ô" không có lựa chọn Kế toán. Tài khoản kế toán (vai Nhân viên) cũng không thấy deal để tự tìm.
4. **Sự cố không tới Sale** (L2, L3, X3). Sự cố mức "Ảnh hưởng" / "Thiếu hàng" bắt ảnh; đội lắp không có ảnh trong tay thì hạ mức, và khi đó ô "Sale – báo khách" không mở. "Sự cố xưởng" không tự mở ô nào cho Sale.
5. **Lần lắp thứ hai mờ nhạt** (X3, L1, L2). Ngày lắp lần 2 của đơn làm lại không hiện ở deal (lịch vẫn ghi ngày cũ). Ô "Xếp lịch lắp" của đội tự đóng khi xếp lần 1. Đơn làm lại chuyển "Hoàn thành" thì rơi khỏi dòng "Đơn làm lại đang chờ" ở thẻ Lắp đặt. Thẻ Sản xuất của đơn làm lại ghi "Chưa có đơn vị lắp đặt" dù thật ra đi theo thẻ Lắp đặt cũ.
6. **"Đã xem" không tính khi mở thẻ** (X1). Xưởng đã mở thẻ và tab Phát sinh mà Sale vẫn thấy "Chưa xem"; nhắc "chưa xem" sẽ nhắc sai người đã xem.

Ngoài ra: Sale thấy **ba ngày lắp khác nhau** trên một trang Dự án mà nhãn vẫn "Đúng tiến độ" (S2), nên dễ báo khách sai ngày.

## 4. Đã sửa trong vòng (trên nhánh `viec/pkmax-bit`, chưa commit)

| Sửa | Vì đâu | Trạng thái |
|---|---|---|
| **541** deal đã chốt vẫn mở ô phiếu phát sinh và được nhắc | Kế toán báo (K2, PGlite) | Áp dev; Sale xác nhận bấm thật ở S1 |
| **540** đổi đơn vị lắp / đổi xưởng thì xoá giá của công ty cũ | Vòng 6 L5 | Áp dev; chưa kiểm được trên giao diện |
| Web **không xoá đăng nhập** khi máy chủ chậm (chỉ khi 401 / 403); backend trả 503 cho lỗi tạm của Supabase Auth | Bốn vai cứ bị đá ra trang đăng nhập | Kế toán, đội lắp xác nhận giữ được phiên sau khi sửa |
| Khối Hội thoại **không làm sập cả trang** khi tải hội thoại lỗi | Mở #305 trắng cả trang (S1, S4, X1 kẹt) | Sale làm tiếp được trên #305 |

## 5. Chỗ chặn việc

| Chỗ | Ai bị chặn | Hướng |
|---|---|---|
| Kế toán không thấy deal / hoá đơn của Sale (chưa có vai Kế toán) | Kế toán: K1, K2, K4 | **TRÌNH ANH HÙNG** (K-01) |
| Chốt deal bắt ảnh hiện trạng; "Xoá việc" không hỏi lý do, xoá rồi vẫn không chốt được, lại mất phiếu nháp | Sale (lượt thử) | Luật bắt ảnh giữ nguyên; sửa "Xoá việc" (mục 6) |
| Trang trắng khi hội thoại lỗi | Sale | Đã sửa |

## 6. Đề xuất

### 6.1 Làm được ngay (siết, báo, hiển thị; không đổi ai thấy gì, không đổi tiền)
1. Ô phát sinh mang nội dung phát sinh (tiêu đề + ghi chú của Sale) và có đường mở phát sinh gốc; tên ô kèm ghi chú, không chỉ tên loại. (X1-1, X1-2)
2. "Thêm ô" cho chọn thẻ Sản xuất / Lắp đặt cụ thể trong chuỗi. (S1, X1-4)
3. Mở ô hoặc mở tab Phát sinh của thẻ thì tính "đã xem"; tin chuông mở thẳng tab Phát sinh. (X1-3, X1-5)
4. "Sự cố xưởng" có đổi ngày lắp và đơn làm lại có ngày lắp 2 thì báo Sale của deal; ngày lắp 2 hiện ở Lịch lắp và trang Dự án. (X3-3, X3-8)
5. Trang Dự án: một "Ngày lắp hiện tại" (ngày muộn nhất còn mở), "Có trễ không" so với ngày đó. (S2)
6. Đơn làm lại: thẻ Sản xuất ghi "đi theo Lắp đặt #…" thay "Chưa có đơn vị lắp đặt"; dòng "đang chờ" ở thẻ Lắp đặt giữ tới khi lắp lần 2 xong; ô "Xếp lịch lắp" của lần 2 không tự đóng theo lịch lần 1. (X3-2, L1)
7. Hộp "Tạo đơn làm lại" từ sự cố có ô chọn hạng mục và số lượng. (X3-5, #28)
8. "Xoá việc" với việc bắt buộc: hỏi lý do và cảnh báo "xoá xong vẫn không chốt được". (S0)
9. Hộp phân công: danh sách "Thêm người vào dự án" không lọc theo bộ phận; hỏi lại trước khi thêm (thêm thành viên là cho xem thẻ). (S3)
10. Hướng dẫn "?": sửa câu đơn làm lại "dời theo deal" (sai), thêm mục "Báo đội lắp khi xưởng làm hỏng hàng"; nút "?" phải mở được khi đang mở chi tiết thẻ. (X3, S1)
11. Nhắc "chờ tiếp nhận" gửi cả quản đốc khi thẻ do Sale phụ trách; Sale cũng không có tin riêng cho từng thẻ chưa tiếp nhận, chỉ tin tóm tắt buổi sáng. (X4)
12. Tin chuông bị cắt ở khoảng 100 ký tự nên không đọc được ngày mới và lý do (Sale nhận tin xưởng đổi ngày lắp ở X2): đưa ngày và lý do lên đầu tin, hoặc cho mở rộng.
13. Kiểm hiệu năng: `ghi_phat_sinh` có "Ảnh hưởng hạn", `hoi_thoai_cua_the`, `nhac_han_crm` (mục 7).

### 6.2 TRÌNH ANH HÙNG
- Vai Kế toán: kế toán thấy deal / hoá đơn / phát sinh có phí của công ty (K-01) — gốc của C1.
- Ô "Thu tiền phát sinh" giao cho người có vai kế toán thay vì người chốt tiền đầu tiên (đổi người nhận việc tiền).
- Xưởng đổi ngày lắp hẹn khách của đơn làm lại có cần Sale duyệt không (X2).
- Sự cố mức Ảnh hưởng / Thiếu hàng không có ảnh: cho lưu với lý do "chưa có ảnh" để Sale vẫn được báo, hay giữ bắt ảnh (L2, L3).
- Form thu tiền: số mặc định theo đợt thay vì cả hoá đơn (S0 — Sale suýt ghi đủ 120 tr khi khách mới cọc 36 tr).
- Hai lỗi tiền chỉ thấy bằng PGlite, chưa bấm được: sửa hoá đơn của phát sinh đã bị đảo → khách được trừ hai lần; hạ số tiền đợt đã tới hạn rồi dồn sang đợt mới không cần lý do. Sửa sẽ đi qua Codex.

## 7. Môi trường và lỗi kỹ thuật

- **CSDL dev chậm**: lệnh của người dùng bị cắt ở 8 giây (`57014 statement timeout`). Gặp ở ghi phát sinh có "Ảnh hưởng hạn" (X3-1), `PATCH …/khach`, `GET …/dong`, `GET …/hoi-thoai`; "Lập hoá đơn" báo "Không kết nối được máy chủ" nhưng hoá đơn đã lập. Bấm lại thì qua → người dùng tưởng chưa lưu, dễ lưu hai lần.
- Thống kê câu lệnh trên dev có dấu vết **file test SQL chạy thẳng lên CSDL dev** (không qua PGlite), không phải từ vòng này — cần hỏi ai chạy (CLAUDE.md 2.8: chỉ test trên Postgres tạm).
- Bốn vai cùng `localhost:5174` thì chung chỗ lưu đăng nhập → đổi sang `<vai>.localhost:5174`.
- Phiên tự động không chọn được tệp → mọi chỗ bắt ảnh / tệp cần người dùng.
- Một phiên khác của người dùng sửa frontend / backend trong cùng thư mục giữa vòng → Vite và máy chủ nạp lại liên tục.

## 8. Hướng dẫn "?" có giúp không

- Xưởng (X3): có mục đơn làm lại, chỉ đúng đường; **sai** câu "đơn dời theo deal"; **thiếu** mục báo đội lắp.
- Sale: không mở được "Hướng dẫn trang này" khi đang mở chi tiết thẻ; các tình huống khác chưa cần mở.
- Đội lắp, kế toán: không ghi lần mở nào đáng kể.

## 9. Dữ liệu thử đã tạo trên dev (không xoá khi chưa có lời người dùng)

- Sale: #367, #368 (chưa chốt, phiếu khảo sát nháp), phát sinh S1 + HD-00047 8 tr trên #305, phát sinh "đổi màu cánh" trên #305, phân công S3 trên #368 (Thử Kế Toán được thêm vào dự án), địa chỉ lắp sửa trên #305.
- Xưởng: đơn làm lại SX #27, #28, ô phiếu trên SX #23 / #26.
- Đội lắp: phân công "[THỬ-V7-LAP] Sửa ống nước khoan hỏng nhà khách" trên LĐ #1, sự cố L2 / L3.
- Kế toán: #369 + BG-00030 / DH-00030 / HD-00045, khoản thu 5 tr; khoản thu xoá có lý do trên HD-00038.
- Còn từ vòng 6 chưa dọn: lead #336, HD-00038 / 39 / 40; Thử Kế Toán là người tham gia LĐ #1.
