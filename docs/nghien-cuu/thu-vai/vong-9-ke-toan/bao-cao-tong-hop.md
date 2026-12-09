# Vòng 9: báo cáo tổng hợp (Kế toán, sau 560–562)

Ngày 09/12/2026, 13:40–15:03. PM – Kế toán trưởng gom từ 5 biên bản: [ghi-chu-pm.md](ghi-chu-pm.md), [ke-toan-cong-no.md](ke-toan-cong-no.md), [ke-toan-kho.md](ke-toan-kho.md), [sale.md](sale.md), [xuong.md](xuong.md).
Mọi vai chỉ bấm giao diện trên CSDL dev, chỉ ghi lên thẻ thử. Máy chủ dev rất chậm suốt vòng (mở trang 10–40 giây, nhiều lần "Máy chủ đang bận"). Một số điểm "gây phiền" có thể do máy chủ, đã ghi riêng.

## Trả lời câu hỏi chính

**Kế toán kho – thu mua: tự làm xong việc hằng ngày.** Có đủ quyền Thu mua – Kho thì làm được 5/5 tình huống, không cần ai làm thay.

**Kế toán công nợ: chưa tự làm xong.** Xem và theo dõi thì tốt: trang Kế toán tìm đúng việc, số khớp ở mọi chỗ đối chiếu. Nhưng **ghi thu, đảo thu và lập hoá đơn chỉ mở cho người phụ trách deal**. Vẫn phải nhờ Sale làm thay, kể cả khi đã cấp tạm "CRM Xem + Xem tiền + Sửa · Toàn công ty".

## Kết cục từng tình huống

| # | Tình huống | Kết cục | Mức cao nhất còn lại |
|---|---|---|---|
| C1 | Đợt quá hạn lâu nhất, nhờ Sale nhắc | **Xong.** Số trên trang Kế toán khớp thẻ #292; bấm deal mở đúng thẻ; Sale nhận qua chuông, trả lời trong luồng | gây phiền: hạn hoá đơn (04/12) khác hạn đợt (02/12); tin Sale "khách báo đã CK, chờ kế toán" từ 03/12 không tới kế toán |
| C2 | Khách chuyển thiếu 2 tr, nợ tới lúc lắp (#305) | **Không tự làm được.** Xem đúng số; không có ô Ghi khoản thu trên hoá đơn deal của Sale | **chặn việc** |
| C3 | Ghi thu nhầm deal, đảo (#305 → #369) | **Xong nhờ Sale.** Sale ghi rồi Đảo trên #305: dòng gốc gạch ngang "Đã đảo", thêm dòng âm có lý do. Kế toán ghi lại đúng #369. Phải thu hai deal đúng | **chặn việc** (kế toán không tự đảo); gây phiền: không có tin chuông, Lịch sử thẻ không ghi ghi thu / đảo |
| C4 | Phải thu có dòng "(trả dư)" (#278) | **Hiểu được, không xử lý được.** Chú thích rõ; không có hoàn tiền, không trừ dư vào hoá đơn khác | **chặn việc** (dư nằm im, HD-00003 vẫn "Chưa thu", đợt 2 sẽ báo quá hạn sai) |
| C5 | Quên xuất hoá đơn (#279) | **Tìm ra tốt, lập bù nhờ Sale.** Kế toán lập được báo giá, không có nút Lập đơn / Lập hoá đơn; Sale lập HD-00050 (BG → Đơn → Hoá đơn, 2 hộp) | **chặn việc** (kế toán); gây phiền: cọc 30 tr tiền mặt chỉ nằm ở Mô tả (Sale ghi thu ở C6) |
| C6 | Huỷ hoá đơn đã có khoản thu | **Xong một phần, nhờ Sale.** Sale ghi cọc 30 tr tiền mặt vào HD-00050 (#279): nút "Huỷ hoá đơn" biến mất, không câu nào chỉ "đảo thu trước". Kế toán thử trên HD-00003 / HD-00045 cùng kết quả. Không làm thật bước đảo rồi huỷ | gây phiền: giấu nút thay vì chỉ đường; nhãn "còn nợ 10 tr" (HD-00003) lệch với câu chặn "deal còn 0 đ"; chặn việc phía kế toán trên deal Sale |
| M1 | Lập đơn mua từ yêu cầu xưởng, gửi NCC | **Xong** (SX #30 → DM-00001) | nhỏ: "Gửi NCC" chỉ đổi trạng thái, không hỏi lại |
| M2 | Giao thiếu, 2 cái lỗi | **Xong.** Phiếu nhận đủ trường, ghi chú bắt buộc khi có lỗi, lịch sử nhận hàng; tồn chỉ cộng số đạt (kiểm bằng DM-00002) | gây phiền: dòng gõ tay (không mã hàng) không bao giờ vào kho; nhận được khi chưa chọn kho, không cảnh báo |
| M3 | NCC hết hàng, đóng đơn còn thiếu | **Xong.** Lý do bắt buộc; phần thiếu về Yêu cầu chờ mua; xưởng nhận chuông | gây phiền: thẻ SX ghi dòng gốc "Đã về" đủ số; tổng đơn và Lãi gộp vẫn tính 1.090.000 đ thay vì 995.000 đ thực nhận; dòng đóng không ghi ai đóng, lúc nào |
| M4 | Xuất kho cho thẻ SX đã kết thúc | **Chặn đúng** (#26 không chọn được), #30 xuất được, chặn xuất quá tồn | gây phiền: chặn bằng cách **giấu** thẻ, không có câu báo |
| M5 | Ngày nhận sau hôm nay, nhận quá số đặt | **Chặn đúng cả hai**, giữ phần đã gõ | gây phiền: câu báo ở đáy hộp, phải cuộn mới thấy |
| P1 | Bước 0 quyền, mở đầu | **Xong.** Cấp được qua "Quyền riêng" ở hồ sơ, không cần SQL. 9 quyền tạm (xem mục Quyền) | gây phiền: không có vai Kế toán, không có quyền "ghi thu"; PM ghi nhầm "kho có sẵn" |
| P2 | Lãi gộp dự án | **Đọc được Tạm tính và thiếu gì; không bổ sung chi phí được.** Xưởng không có ô giá; PM cũng không có chỗ nhập | **chặn việc** (lãi gộp mãi Tạm tính); gây phiền: trang Kế toán hiện lãi 98,7% (in nghiêng), trang Dự án ghi "Chưa có giá vốn" |
| P3 | Phải thu theo khách, lọc phụ trách, so Tổng quan | **Xong; số khớp** (1.333.054.400 / 404.750.000 / 928.304.400 đ). Không xuất được (hướng dẫn "?" nói đợt sau mới có) | gây phiền: Tổng quan "1 dự án chưa lập hoá đơn" và Kế toán "19 deal đã chốt chưa có hoá đơn" đếm khác phạm vi mà không ghi |
| P4 | Duyệt đóng đơn mua | **Không cần PM.** Kế toán kho có quyền tạm "Duyệt" nên tự đóng. Chưa kiểm người chỉ có "Lập" đóng được không; không thấy nút "nhờ duyệt" | — |

Tổng: **15 tình huống**. Tự làm xong 9 (C1, M1–M5, P1, P3, P4). Xong nhờ Sale 3 (C3, C5, C6). Chặn việc không ai gỡ được 3 (C2, C4, P2). Phía kế toán công nợ, 5/6 tình huống (C2–C6) dính cùng một gốc chặn hoặc không có chức năng.

## Gốc chặn

1. **Ghi thu, đảo thu, lập đơn / hoá đơn gắn với người phụ trách deal, không gắn với vai.** Gây chặn C2, C3, C5 (và C6 trên deal Sale). Quyền "Sửa · Toàn công ty" không mở được. Ma trận 72 quyền không có quyền nào tên "ghi thu / đảo thu / lập hoá đơn". Người cấp quyền phải đoán, và đoán sai.
2. **Không có chỗ nhập chi phí ngoài mua hàng** (giá đặt xưởng, phí VC–LĐ, chi phí phát sinh). Gây chặn P2. Quản đốc biết giá nhưng thẻ SX không có ô giá.
3. **Không có hoàn tiền / bù trừ tiền dư.** Gây chặn C4.
4. (đã gỡ trong vòng) **Công ty chưa có kho**, quyền tạm ban đầu không tạo được kho. Gỡ bằng quyền tạm thứ 8.

## So với vòng 8 (Kế toán)

| Chặn vòng 8 | Vòng 9 |
|---|---|
| C1: kế toán không thấy tiền deal người khác | **Hết với quyền tạm** "Xem giá trị tiền · Toàn công ty": thấy mọi deal, trang Kế toán thấy cả công ty. Không có quyền tạm thì vẫn như cũ: trang chỉ hiện deal mình phụ trách, không có câu báo (chỉ hướng dẫn "?" ghi). **Còn: ghi thu** (gốc 1) |
| K3: xoá khoản thu không để dấu vết | **Hết.** Đảo (560) giữ dòng gốc gạch ngang + dòng âm có lý do, không còn nút xoá. Còn: Lịch sử thẻ không ghi, không có tin chuông |
| K4: quên xuất hoá đơn | **Hết phần "tìm ra"** nhờ khối "Deal đã chốt chưa có hoá đơn". **Còn phần lập bù** cho kế toán (gốc 1) |
| C2 vòng 8: ô thu tiền phát sinh giao PM | Chưa kiểm vòng này |
| C3 vòng 8: ô thu tiền tự Xong khi chưa thu | Chưa kiểm vòng này |
| Tin chuông mở thẻ ở tab Công việc, không vào Bình luận | **Còn** (mọi vai ghi lại) |
| Chuông PM: tin nhắc tên nằm dưới cùng | **Còn** (dưới ~17 dòng đổi hạn / việc xưởng) |
| Xưởng không @ được ở deal | **Còn** |
| Ô số tiền ghi thu điền sẵn cả số còn nợ | **Còn** (#369 mặc định 13 tr khi ghi 1 tr) |

## Việc phải TRÌNH ANH HÙNG

1. **Vai Kế toán (C-01):** gồm những quyền gì, phạm vi nào. Vòng này cho thấy tối thiểu phải có: xem tiền mọi deal của công ty; **ghi thu / đảo thu / lập hoá đơn trên deal người khác phụ trách** (hiện giao diện không cấp được); trọn bộ Thu mua – Kho, kể cả quản lý kho. Có tách kế toán công nợ và kế toán kho không.
2. **Ai nhập giá đặt xưởng / giá vốn**, ai được xem: quản đốc không xem tiền (vai hiện tại), kế toán, hay PM.
3. **Cách ghi sổ tiền khách trả dư:** hoàn tiền hay trừ vào hoá đơn sau; hoá đơn giảm chưa hoàn ghi trạng thái gì.
4. **Chi phí mua hàng tính vào lãi gộp** theo tổng đặt hay theo số nhận đạt (vòng này tính theo tổng đặt, kể cả phần đóng thiếu); hàng lỗi trả NCC ghi thế nào.
5. Khoản cọc tiền mặt chỉ ghi ở Mô tả (deal cũ như #279): có cần một lần rà để chuyển thành khoản thu không (dữ liệu thật: phải trình trước khi làm).

## Đề xuất sửa (chưa ai duyệt)

- Ghi thu / Đảo / Lập hoá đơn theo quyền vai, không theo người phụ trách. Khi người xem không có quyền, hiện "Bạn chỉ xem; ghi thu cần quyền …" thay vì giấu.
- Khi thiếu chi phí, trang Kế toán không hiện số lãi (như trang Dự án), hoặc ghi rõ "chỉ trừ mua hàng". Mỗi dòng "Chưa có số" có nút nhập. Bấm dự án ở bảng Lãi gộp thì mở trang Dự án tab Vật tư – Tiền.
- Ghi thu / đảo thu: thêm dòng vào Lịch sử thẻ; báo chuông người phụ trách deal khi người khác đảo.
- Xuất kho: dưới ô "Cho thẻ Sản xuất" ghi "Thẻ đã kết thúc không xuất được (n thẻ ẩn)". Huỷ hoá đơn có thu: giữ nút, bấm thì báo "Đảo n khoản thu trước".
- Phiếu nhận: báo "Chưa chọn kho" và "Dòng không có mã hàng sẽ không vào kho" ngay trong phiếu. Thẻ SX ghi "Về 1/2 · lỗi 2", sau đóng thiếu ghi đúng số thực về.
- Dòng "Đóng còn thiếu" ghi người đóng và giờ. Đơn đóng thiếu hiện "Giá trị thực nhận".
- Câu báo lỗi đặt cạnh nút vừa bấm (phiếu nhận, đóng đơn). Bình luận gửi lỗi giữ chữ trong ô và báo đỏ.
- Nút "Xuất Excel" cho Phải thu và Lãi gộp. Ghi phạm vi dưới các số dễ lệch (Tổng quan và trang Kế toán).
- Trên dòng quá hạn: nút "Nhắc Sale" mở sẵn bình luận có @Sale và số tiền.

Mọi đề xuất đổi cách hiển thị đều có phương án giữ như cũ, ghi trong biên bản từng vai.

## Quyền tạm đã cấp (thu hồi cuối vòng)

Thử Kế Toán, công ty Phúc Đạt, qua hồ sơ → tab "Quyền truy cập" → "Thêm / bớt quyền". Giả định của vòng thử, không phải quyết định.

| Giờ | Quyền | Phạm vi |
|---|---|---|
| 13:49 | CRM · Xem | Toàn công ty (vai: Mình tham gia + nhóm mình) |
| 13:49 | CRM · Xem giá trị tiền | Toàn công ty (vai: Mình phụ trách) |
| 13:49 | Thu mua – Kho · Xem thu mua, Lập đơn mua, Duyệt đơn mua, Xem kho, Nhập / xuất kho | bật |
| 14:16 | Thu mua – Kho · Kiểm kê / quản lý kho | bật |
| 14:22 | CRM · Sửa | Toàn công ty (vai: Mình tham gia + nhóm mình) |

**Đã thu hồi hết** sau khi mọi vai báo xong: nút "Về đúng vai trò" trong hộp quyền riêng → Lưu; hồ sơ ghi "Quyền riêng: Không có — đúng theo vai trò". Chi tiết ở mục cuối [ghi-chu-pm.md](ghi-chu-pm.md). Nhật ký hồ sơ ghi lần cấp là mã thô "Thêm quyen_rieng \"\"" (nhỏ).

## Dữ liệu thử để lại

- NCC `[THỬ-V9] NCC Phụ kiện Thử`; kho `[THỬ-V9] Kho thử` (còn 2 m ZZTEST-CT01); DM-00001 (Đã đóng thiếu), DM-00002 (Về một phần); 2 yêu cầu chờ mua "Phần còn thiếu của đơn DM-00001" (#30); sổ kho 1 dòng xuất cho #30.
- #305: HD-00031 có 1 khoản thu 1 tr đã đảo ([THỬ-V9-C3]). #369: thêm khoản thu 1 tr ([THỬ-V9-C3]).
- #279: BG-00031, DH-00031, HD-00050 (80 tr, đã thu 30 tr tiền mặt [THỬ-V9-C6], còn 50 tr).
- Bình luận vòng 9 trên #305, #292, SX #23, #26, #30.
