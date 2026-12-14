# Vòng 10 — Kế toán (Thử Kế Toán, `ketoan.localhost:5174`)

Deal chung: #413 `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười`. Báo giá BG-00032 v1 150 tr (4 dòng), đơn DH-00032, 3 đợt 45 / 75 / 30 tr.

## Nhận tin (ghi theo luật trao đổi)

- P0: PM nhắn (SendMessage) 09:49 — quyền tạm đã cấp, tải lại trang. Menu sau tải lại có đủ CRM, Thu mua – Kho, Kế toán.
- Bảng mã phiên + S1: Sale nhắn "Có bình luận mới ở deal #413". **Chuông không có tin vòng 10 ở đầu danh sách** (toàn tin vòng 9 cũ, chuông 32 tin). Phải tìm thẻ bằng ô tìm kiếm, gõ "THỬ-V10". Tin tới = SendMessage; chuông: **không tới** / bị trôi (vòng 9 đã ghi, còn lặp lại). Bình luận Sale đọc được khi mở thẻ, tab Bình luận.

## L1 · K1 — Lập hoá đơn, ghi thu cọc 30% (LUỒNG)

1. Diễn biến: CRM → Deal → tìm "THỬ-V10" → mở #413 (đã ở pipeline Khách hàng, chặng Sản xuất) → khối Báo giá · Hoá đơn → "Mở": chỉ có BG-00032 (Chấp nhận), DH-00032 (Mới), Đợt thanh toán: Đặt cọc 0/45.000.000, Trước giao hàng 0/75.000.000, Sau nghiệm thu 0/30.000.000; Công nợ 0. Không có nút lập hoá đơn. Bấm DH-00032 → trang in đơn, không có nút. CRM → Hoá đơn / Đơn hàng (danh sách) không có nút lập. Thao tác (bánh xe) chỉ có Mở dự án / Lịch hẹn / Kế hoạch SX & VC/LĐ / Đơn phát sinh. Trang Kế toán chỉ liệt kê Đợt quá hạn, Phải thu, Lãi gộp.
2. Kết cục: **chưa làm được K1.** Đã nhờ Thử Sale (phụ trách) lập hoá đơn + ghi thu 45 tr bằng bình luận 10:23 (có thẻ @ Thử Sale chọn từ danh sách).
3. Chức năng dùng tới: thẻ #413, khối Báo giá · Hoá đơn, Thao tác, CRM Hoá đơn / Đơn hàng, trang Kế toán.
4. Hướng dẫn "?": chưa mở trong lượt này.
5. Chỗ chưa giải được: **chặn việc** — Kế toán (dù có "CRM Xem + Xem giá trị tiền · toàn công ty") không lập hoá đơn, không ghi thu, đúng như vòng 9 (C2). Quy trình chuẩn giao việc này cho Kế toán nhưng giao diện chỉ mở cho người phụ trách deal.
   Gây phiền: khối Báo giá hiện cột Quy cách toàn "—" dù báo giá được nói là theo quy cách (563) (chưa rõ do Sale không chọn mẫu hay lỗi hiển thị).
   Gây phiền: lúc chốt, cảnh báo "chưa thu cọc" vẫn cho chuyển (Sale ghi), hợp với việc Kế toán không thu được cọc.
6. Đề xuất: mở Lập hoá đơn / Ghi khoản thu cho vai Kế toán (như đề xuất vòng 9, trình anh Hùng). Phương án giữ như cũ: chỉ người phụ trách, nhưng thêm nút "Nhờ phụ trách lập hoá đơn" gửi chuông kèm số tiền đợt.
7. Trao đổi: viết bình luận 10:23 @ Thử Sale + SendMessage Sale và PM. Chưa nhận trả lời.

Phụ: mở thẻ lần đầu sau khi tải lại, khối Khách hàng và Việc hiện khung xám vài giây; thanh bên hiện thoáng chỉ 4 phân hệ trước khi đủ menu (nhỏ).

**K1 cập nhật (Sale làm thay, SendMessage tới mình ~10:30):** Sale lập HD-00051 (hạn thanh toán 17/12/2026) và ghi thu cọc 45 tr. Kế toán mở HD-00051: Tổng 150 tr, Đã thu 45 tr, Còn phải thu 105 tr. Trang Kế toán → Phải thu, dòng #413: 150 / 45 / 105 tr, **khớp**. Chỗ lệch nhỏ (gây phiền): cả 105 tr nằm cột "Chưa có hạn", không vào "Chưa tới hạn" dù hoá đơn có hạn 17/12 (cột hạn không đọc hạn của hoá đơn, chỉ đọc hạn đợt?). Kết cục K1: **xong bằng đường vòng qua Sale**, Kế toán vẫn không tự làm được (chặn việc, như trên).

## L1 · K4 — Mua hàng: yêu cầu chờ mua → đơn mua → gửi NCC → phiếu nhận thiếu + 1 lỗi (LUỒNG)

1. Diễn biến: Xưởng nhắn (SendMessage) + @ ở bình luận thẻ SX #32. Thu mua – Kho → Mua hàng → tab Yêu cầu chờ mua: có 3 dòng V10 (Ván MDF chống ẩm 17mm 6 tấm, người yêu cầu Xưởng; Đá mặt bếp 1, Phụ kiện bếp + tủ áo 1, người yêu cầu Thử Sale, "Từ báo giá"). Tích 3 dòng → "Lập đơn mua (3)" → chọn NCC (chỉ có 1 NCC thử vòng 9), kho nhận (chỉ 1 kho thử), hẹn giao 13/12, đơn giá 500.000 / 20.000.000 / 12.000.000 → Lưu nháp (DM-00003, Nháp, 35 tr) → mở lại → "Gửi NCC" (Đã gửi NCC) → "Nhận hàng": ván MDF đạt 5 lỗi 1; đá đạt 1; phụ kiện đạt 0; số phiếu NCC PG-V10-01; ghi chú (bắt buộc khi có lỗi) → Lưu phiếu nhận. DM-00003 thành "Về một phần".
2. Kết cục: **xong.** Đơn mua DM-00003: MDF đã nhận 5 / thiếu 1, đá 1 / 0, phụ kiện 0 / 1. Lịch sử nhận hàng ghi "đạt 5, lỗi 1 · đạt 1" đúng.
3. Chức năng dùng tới: Yêu cầu chờ mua, Lập đơn mua, Gửi NCC, Nhận hàng, Lịch sử nhận hàng, bình luận thẻ SX.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Gây phiền:** thẻ SX #32 mục "Vật tư cần mua" vẫn ghi ván MDF "Đã đặt" (không "Về một phần", không "lỗi 1") dù đã nhận 5/6; đá "Đã về" đúng, phụ kiện "Đã đặt" đúng. Xưởng nhìn thẻ không biết có 1 tấm lỗi.
   - **Gây phiền:** ô đơn giá có sẵn "0", gõ số thì dính vào sau số 0 (gõ 500000 thành 5000000, tổng 350 tr thay 35 tr). Phải bôi đen rồi gõ lại. Dễ ghi sai tiền gấp 10 lần (cùng loại lỗi K3).
   - **Nhỏ:** hộp phiếu nhận cảnh báo "3 dòng ngoài danh mục (không có mã hàng): ghi là đã nhận nhưng không vào kho" — hàng sinh từ yêu cầu vật tư không có mã nên không vào tồn kho; Kế toán không tự thêm mã được ở đó.
   - **Nhỏ:** danh sách chỉ có 1 NCC / 1 kho thử vòng 9, không thể thử chọn NCC khác.
   - Tín hiệu tốt: số đã nhận / thiếu theo từng dòng rõ; ghi chú bắt buộc khi có số lỗi.
6. Đề xuất: thẻ SX hiện đúng trạng thái theo dòng đơn mua (đã nhận 5/6, 1 lỗi). Ô đơn giá: bôi đen sẵn khi bấm vào (phương án giữ như cũ: để trống thay vì "0").
7. Trao đổi: nhận lệnh từ Xưởng bằng SendMessage + bình luận thẻ SX #32 (@ Thử Kế Toán; mở thẻ mới thấy, không qua chuông); viết bình luận K4 (có @ Thử Sản Xuất chọn từ danh sách, danh sách @ có Nguyễn Quản Trị, Thử Sale, Thử Sản Xuất; gõ tên sau @ thì danh sách tắt, phải chọn bằng chuột ngay).

## L1 · K5 — Thu tiền phát sinh giảm (S3): hoá đơn âm, công nợ đúng không (KH)

1. Diễn biến: Sale nhắn + bình luận thẻ #413 (10:38): ghi Phát sinh "Giảm tiền" 40 tr (khách bớt tủ áo), hệ thống tự lập HD-00052. Kế toán mở thẻ #413 → khối Báo giá · Hoá đơn "Mở" (kéo xuống Công nợ), rồi Kế toán → Phải thu.
2. Kết cục: **công nợ đúng.** HD-00052 = −40.000.000 đ, nhãn "Đã thu đủ". Công nợ: hoá đơn 110 tr, đã thu 45 tr, còn nợ 65 tr — khớp cả hộp trên thẻ và Phải thu (#413: 110 / 45 / 65 tr, vẫn nằm cột "Chưa có hạn"). Sale đã tự đính chính bình luận (ban đầu nói còn 110 tr).
3. Chức năng dùng tới: Phát sinh "Giảm tiền" (Sale), khối Báo giá · Hoá đơn, Công nợ, Phải thu.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Gây phiền (có thể thành chặn ở K2/K6):** đợt thanh toán không tự chia lại. Vẫn Đặt cọc 45/45, Trước giao hàng 0/75, Sau nghiệm thu 0/30 (tổng 150 tr) và hệ thống cảnh báo cam "Tổng các đợt 150.000.000 đ khác tổng hoá đơn 110.000.000 đ". Còn nợ thật 65 tr nhưng hai đợt còn lại đòi 105 tr → khi khách trả đủ 65 tr, đợt 2 / đợt 3 vẫn hiện thiếu (xem K2, K6). Kế toán không có nút sửa đợt (như vòng 9).
   - **Gây phiền:** bảng báo giá và đơn DH-00032 vẫn 150 tr, còn dòng "Tủ áo âm tường 40 tr"; chỉ hoá đơn thay đổi. Người xem báo giá không thấy phần giảm.
   - **Nhỏ:** nhãn HD-00052 "Đã thu đủ" cho hoá đơn âm (nên là "Điều chỉnh giảm"); HD-00051 vẫn "Thu một phần" 150 tr, không có dấu liên kết hoá đơn gốc với HD-00052 trong danh sách.
**K5 cập nhật (~10:45):** sau bình luận của Kế toán, Sale chia lại đợt bằng tay: Đặt cọc 45/45, Trước giao hàng 0/35, Sau nghiệm thu 0/30 (tổng 110 tr); hộp Công nợ vẫn 110 / 45 / 65 tr và cảnh báo cam "tổng các đợt khác tổng hoá đơn" **đã biến mất**. Vậy chỗ lệch giải được, nhưng phải do Sale làm tay (hệ thống không tự chia). Đợt 2 mới là 35 tr → K2 "thiếu 3 tr" tính trên 35 tr (khách chuyển 32 tr).
6. Đề xuất: khi có phát sinh giảm, hỏi Sale chia lại đợt (hoặc tự trừ vào đợt cuối), kèm phương án giữ như cũ: chỉ hiện cảnh báo như hiện nay nhưng gửi chuông cho người phụ trách và Kế toán.
7. Trao đổi: nhận SendMessage từ Sale + bình luận thẻ #413 (thấy khi mở thẻ, không qua chuông); viết bình luận K5 10:41 (@ Thử Sale chọn từ danh sách, nhắc PM bằng chữ vì danh sách @ không có PM ở thẻ này).

## L1 · K2 (bước báo đội lắp) — Cổng giao hàng, đợt 2 chưa thu (KH)

1. Diễn biến: đội lắp nhắn (SendMessage) + @ ở bình luận thẻ Lắp đặt #2 (11:03): thử kéo sang Vận chuyển bị chặn vì xưởng chưa bàn giao, nhờ Kế toán báo đợt 2 (35 tr) đã thu chưa. Kế toán mở Kế toán → Phải thu: #413 hoá đơn 110 / đã thu 45 / còn nợ 65 tr → đợt 2 chưa thu. Viết bình luận trả lời trên thẻ Lắp đặt #2 (11:10), @ Thử Sale chọn từ danh sách; @ Thử Lắp Đặt gõ tay (không thành thẻ nhắc, nhưng người phụ trách thẻ vẫn thấy).
2. Kết cục: đội lắp có đủ thông tin để chờ. **Chưa làm phần "khách chuyển thiếu 3 tr"**: chưa có khoản đợt 2 nào được ghi vì PM chưa báo; Kế toán không có nút ghi thu nên sẽ nhờ Sale ghi 32 tr vào đợt 2 và xem cổng giao phản ứng.
3. Chức năng dùng tới: Phải thu, bình luận thẻ Lắp đặt.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được: **gây phiền** — không có chỗ nào cho đội lắp tự thấy đợt 2 đã thu chưa trên thẻ Lắp đặt (phải nhờ Kế toán qua bình luận); thẻ Lắp đặt #2 thấy đã nhảy sang cột Vận chuyển (10/12) sau khi xưởng bàn giao, có thể cổng đã mở hoặc chặn tuỳ đợt 2, đội lắp ghi.
   **Gây phiền (thao tác):** khi thẻ đang mở, nếu trang tải lại ngầm thì ô nhập bình luận mất và chữ gõ lần đầu rơi vào ô tìm kiếm trên cùng (mất công gõ lại, không mất dữ liệu).
6. Đề xuất: hiện dòng "Đợt trước giao: đã thu x / y" trên thẻ Lắp đặt cho đội lắp (chỉ đọc), phương án giữ như cũ: giữ nhờ Kế toán qua bình luận.
7. Trao đổi: SendMessage + bình luận thẻ (không qua chuông). Sau 11:10 chưa có trả lời.

## L1 · K2 (thu thiếu 3 tr) + K3 (ghi sai số, đảo, ghi lại)

1. Diễn biến: PM giao K2 + K3 (11:09). Kế toán mở lại trang HD-00051 (11:15): vẫn không có ô Ghi khoản thu / Đảo → nhờ Sale làm hộ bằng bình luận #413 (@ Thử Sale). Sale làm (báo 11:11 theo giờ Sale): (1) ghi 32.000.000 đ đợt "Trước giao hàng" (chuyển khoản) → đã thu 77 tr; (2) cố ý gõ thừa số 0: ghi 30.000.000 đ đợt 2 → hệ thống **nhận, không cảnh báo vượt đợt** (đã thu 107 tr); (3) bấm Đảo: hộp "Đảo khoản thu" bắt lý do → dòng 30 tr gạch ngang "Đã đảo" + dòng −30.000.000 "Đảo · Gõ thừa số 0: đúng là 3 tr, không phải 30 tr", khoản gốc vẫn giữ trong sổ; (4) ghi lại 3.000.000 đ → đã thu 80 tr.
   Kế toán đối chiếu: trang hoá đơn HD-00051, mục Khoản thu: 45 tr · 32 tr · ~~30 tr~~ Đã đảo · −30 tr (Đảo) · 3 tr, cùng ngày 10/12, tất cả chuyển khoản; "Đã thu 80.000.000 · còn nợ 70.000.000". Kế toán → Phải thu, dòng #413: tổng 110 / đã thu 80 / còn nợ 30 tr. Hộp Công nợ trên thẻ #413: còn nợ 30 tr.
2. Kết cục: **số đúng ở Phải thu và thẻ (30 tr), lệch ở trang hoá đơn (70 tr).** Sổ đảo rõ, có dấu vết. Đợt 2 ghi tổng 32 + 3 = 35 tr theo lời Sale (Kế toán chưa mở lại khối Đợt thanh toán để thấy 35/35).
3. Chức năng dùng tới: ghi khoản thu, Đảo khoản thu (hộp lý do), sổ Khoản thu, Phải thu, Công nợ trên thẻ.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Chặn việc (lặp K1):** Kế toán không ghi thu, không đảo được; mọi bước phải qua Sale. Với việc "ghi sai rồi đảo" đây là vai chịu trách nhiệm nhưng không có công cụ.
   - **Gây phiền (số sai hiển thị):** trang hoá đơn HD-00051 ghi "Còn phải thu 70 tr" (150 − 80), không trừ HD-00052 (−40 tr); Phải thu và thẻ ghi 30 tr. Người cầm bản in hoá đơn nói khách còn nợ 70 tr, sai 40 tr so với thực tế. Nên hiện "Hoá đơn điều chỉnh: −40 tr" trên HD-00051 hoặc tổng lại theo hoá đơn gốc + điều chỉnh.
   - **Gây phiền:** thu 30 tr cho đợt 2 chỉ cần 35 tr, hệ thống không cảnh báo (thu quá đợt, hoặc thu 107 tr khi hoá đơn 110 tr nhưng nợ chỉ 43 tr...). Gõ thừa số 0 không bị chặn; chỉ phát hiện khi ai đó đối chiếu.
   - **Nhỏ:** dòng đảo ghi cùng ngày 10/12, không ghi giờ, không ghi ai đảo trong sổ (chỉ lý do).
   - Tín hiệu tốt: Đảo bắt lý do, khoản gốc không bị xoá, tổng đã thu tự trừ đúng.
6. Đề xuất: cảnh báo khi một khoản ghi lớn hơn phần còn thiếu của đợt (không chặn, chỉ hỏi lại "Bạn ghi 30 tr, đợt này còn 3 tr, đúng không?"); mở Ghi thu / Đảo cho vai Kế toán (trình anh Hùng); trang hoá đơn trừ hoá đơn điều chỉnh. Phương án giữ như cũ: không cảnh báo, chỉ sổ đảo.
7. Trao đổi: viết bình luận 11:09 (@ Thử Sale chọn từ danh sách); Sale báo lại bình luận + SendMessage (không qua chuông); Kế toán đọc ở tab Bình luận.

## L1 · K6 — Thu đợt cuối; xem Lãi gộp dự án (LUỒNG)

1. Diễn biến: PM báo đội lắp đã nghiệm thu (L6). Kế toán mở #413 → bình luận (11:22) nhờ @ Thử Sale ghi thu hộ 30 tr đợt "Sau nghiệm thu" (Kế toán vẫn không có nút). Sale làm, báo (SendMessage + bình luận): đã thu 110 tr; deal còn nợ 0; trang HD-00051 ghi còn 40 tr (không trừ −40 tr) và nhãn vẫn "Thu một phần". Kế toán → Phải thu: **#413 không còn trong danh sách (nợ 0)**. Kế toán → Lãi gộp dự án, dòng #413: Doanh thu trước thuế 110.000.000 · Đặt xưởng — · Mua hàng 35.000.000 · Phí vận chuyển – lắp đặt — · Phát sinh có phí — · Lãi gộp 75.000.000 (chữ nghiêng) · Tỷ lệ — · trạng thái "Tạm tính, Thiếu 3 nguồn". Bấm vào ô "Thiếu 3 nguồn" không mở gì.
2. Kết cục: thu đủ đúng 110 tr, công nợ về 0 ở Phải thu / thẻ. Lãi gộp **chưa chốt**: vẫn "Tạm tính".
3. Chức năng dùng tới: ghi thu (Sale), Phải thu, Lãi gộp dự án.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Chặn việc (lặp K1):** Kế toán không ghi thu đợt cuối; phải nhờ Sale.
   - **Gây phiền:** Lãi gộp 75 tr sai về bản chất: ba nguồn chi phí trống (Đặt xưởng, Vận chuyển – lắp đặt, Phát sinh có phí) dù xưởng đã làm, đã giao, đã lắp, và có phát sinh đổi màu cánh. Lãi gộp = doanh thu − mua hàng nên bị thổi phồng. Không có chỗ nào cho Kế toán nhập hoặc xem "thiếu nguồn nào"; chỉ có chữ "Thiếu 3 nguồn" (suy ra từ 3 cột trống), không bấm xem chi tiết.
   - **Gây phiền:** cột Mua hàng 35 tr = cả đơn DM-00003 theo giá đặt, dù phụ kiện chưa giao và 1 tấm MDF lỗi (NCC giao bù), phụ kiện tủ áo "giữ lại nhập kho" (Sale). Số mua hàng không phản ánh nhận thực tế.
   - **Gây phiền (lặp):** trang HD-00051 còn 40 tr và nhãn "Thu một phần" khi đã thu đủ (thiếu trừ HD-00052 −40 tr); Phải thu và thẻ đúng. Hai nơi nói hai số.
   - **Nhỏ:** Tỷ lệ lãi gộp để "—" thay vì ước tính (110 − 35) / 110 ≈ 68%.
6. Đề xuất: ô "Thiếu 3 nguồn" bấm ra danh sách (Đặt xưởng · Lắp đặt · Phát sinh) kèm chỗ nhập chi phí hoặc liên kết sang thẻ SX / Lắp đặt; HD-00051 tính theo hoá đơn gốc + điều chỉnh; cột Mua hàng đọc theo số đã nhận. Phương án giữ như cũ: giữ "Tạm tính" nhưng hiện rõ chữ "Chưa gồm chi phí xưởng và lắp đặt".
7. Trao đổi: viết bình luận 11:22 (@ Thử Sale chọn từ danh sách); Sale báo SendMessage + bình luận (không qua chuông); Kế toán đối chiếu Phải thu và Lãi gộp.

## L2 · K8 — "Việc cần làm" / Phải thu: #413 có bị báo nhầm vì HD-00051 "Thu một phần" không

1. Diễn biến: Kế toán → tab Việc cần làm (đọc cả trang), rồi tab Phải thu. Làm hai lần: trước K7 và sau K7 (lúc đó #413 đã có thêm khoản phát sinh 6 tr).
2. Kết cục: **không bị báo nhầm.** Việc cần làm: "Đợt thanh toán quá hạn" 9 dòng (không có #413); "Lắp xong chưa thu đủ" 0; "Deal đã chốt chưa có hoá đơn" 18 dòng (không có #413). Phải thu lúc đầu: không có #413 (nợ 0), sau đó #413 hiện **116 / 110 / còn nợ 6 tr** (phát sinh 6 tr mới, không nhận ra do ai ghi; HD-00051 vẫn nhãn "Thu một phần").
3. Chức năng dùng tới: Việc cần làm (3 khối), Phải thu.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Nhỏ:** nợ 6 tr của #413 không xuất hiện ở bất kỳ khối nào của Việc cần làm (không quá hạn vì chưa có hạn, "Lắp xong chưa thu đủ" 0 vì thẻ còn lắp lần 2). Phải mở Phải thu mới thấy; Kế toán không được nhắc thu 6 tr.
   - **Gây phiền (nhiễu):** khối "Deal đã chốt chưa có hoá đơn" 18 dòng gồm toàn deal khách thật cũ #150–#166 và thẻ thử #53; chiếm trang, khó thấy việc thật.
   - **Gây phiền (lặp):** nhãn HD-00051 "Thu một phần" khi deal đã thu đủ 110 tr (vẫn thiếu trừ HD-00052 −40 tr), nhưng không làm Việc cần làm báo sai.
6. Đề xuất: khối Việc cần làm thêm "Còn nợ chưa có hạn" (phát sinh mới ghi nợ); lọc bỏ deal "Hoàn thành từ lâu" khỏi "chưa có hoá đơn". Phương án giữ như cũ: giữ ba khối, chỉ thêm số đếm "Còn nợ khác: n".
7. Trao đổi: PM nhờ bằng SendMessage; bình luận #413 ghi kết quả.

## L2 · K7 — Nhận phần phụ kiện còn thiếu DM-00003, nhập kho không gắn dự án; Lãi gộp có trừ không

1. Diễn biến: Thu mua – Kho → Mua hàng → Đơn mua → DM-00003 → Nhận hàng: hộp tự điền Số đạt = số thiếu (MDF 1, phụ kiện 1). Mình đặt MDF 0, phụ kiện 1, số phiếu PG-V10-02, ghi chú "Phụ kiện về, giữ lại kho (khách bỏ tủ áo)" → Lưu phiếu nhận. Kho → Tồn kho: chỉ có mã thử cũ ZZTEST-CT01 (2 m); không có phụ kiện. Lãi gộp dự án: xem dòng #413 trước/sau.
2. Kết cục: nhận lưu được (DM-00003 vẫn "Về một phần" vì MDF còn thiếu 1 và hàng lỗi). **Không có cách nhập phụ kiện vào kho không gắn dự án:** dòng đơn mua vẫn ghi "Cho #32 [THỬ-V10]"; hàng ngoài danh mục (không mã) "ghi là đã nhận nhưng không vào kho" nên Tồn kho không tăng. Lãi gộp #413: Mua hàng vẫn 35 tr (không trừ 12 tr phụ kiện giữ lại). Doanh thu 110 → 116 tr (do phát sinh có phí 6 tr, không phải K7), lãi gộp 75 → 81 tr, vẫn "Tạm tính, Thiếu 3 nguồn".
3. Chức năng dùng tới: Nhận hàng, Tồn kho, Lãi gộp dự án.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Chặn việc (cho ý định "giữ lại nhập kho"):** giao diện không có cách chuyển phụ kiện đã mua thành tồn kho chung / bỏ liên kết khỏi #413; hàng mua theo yêu cầu vật tư không có mã nên không vào kho. Kế toán không tạo được mã hàng ở màn này (chỉ chọn từ danh mục, danh mục chỉ có 1 mã thử).
   - **Gây phiền:** chi phí 12 tr phụ kiện không dùng vẫn tính vào Mua hàng của #413 → lãi gộp #413 thấp hơn thực tế khi coi phụ kiện là tồn kho dùng cho việc khác; không có chỗ chuyển chi phí ra khỏi dự án.
   - **Nhỏ:** cột "Ngày" của DM-00003 ở danh sách đổi từ 10/12 sang 13/12/2026 sau khi nhận (đang hiện ngày hẹn giao hoặc ngày nhận?), dễ nhầm.
6. Đề xuất: ở phiếu nhận thêm lựa chọn "Giữ lại kho chung (không tính cho dự án)" kèm hộp tạo mã hàng nhanh; khi chọn thì dòng bỏ liên kết dự án và Mua hàng của dự án trừ phần đó. Phương án giữ như cũ: giữ nguyên, nhưng báo trên Lãi gộp "Mua hàng gồm hàng chưa dùng 12 tr".
7. Trao đổi: Sale (bình luận #413, 10:57) quyết "giữ lại nhập kho"; PM giao K7 bằng SendMessage.

## L2 · K9 — Sale kéo #413 sang Hoàn thành khi còn nợ 6 tr: Phải thu / Việc cần làm còn thấy nợ không (KH/LỖI)

1. Diễn biến: PM báo (SendMessage). Kế toán → Phải thu (cuộn tới dòng #413) → Việc cần làm (đọc cả khối) → mở thẻ #413 → bình luận (@ Thử Sale chọn từ danh sách) nhờ ghi thu 6 tr trên HD-00053.
2. Kết cục: Phải thu **còn thấy** #413: tổng 116 / đã thu 110 / còn nợ 6 tr, nằm cột "Chưa có hạn" (HD-00053 phát sinh không có hạn). Việc cần làm **không báo**: "Lắp xong chưa thu đủ" = 0 ("Không có dự án lắp xong mà còn nợ") dù thẻ đã Hoàn thành; "Đợt thanh toán quá hạn" vẫn 9 dòng cũ, không có #413. Thẻ #413 Hoàn thành (ngày 10/12, Hạn thẻ 12/12) với 6 tr chưa thu: hệ thống không chặn (theo PM).
3. Chức năng dùng tới: Phải thu, Việc cần làm (khối Lắp xong chưa thu đủ, Đợt quá hạn), thẻ #413, bình luận.
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Gây phiền (đáng kể):** nợ 6 tr của deal đã Hoàn thành chỉ lộ ở Phải thu; Việc cần làm (nơi Kế toán nhìn mỗi sáng) không báo vì khối "Lắp xong chưa thu đủ" không tính hoá đơn phát sinh không có hạn / deal đã Hoàn thành. Không ai nhắc thu 6 tr. Dễ rơi mất tiền.
   - **Gây phiền (lặp):** kéo Hoàn thành khi còn nợ không chặn, không cảnh báo (đã ghi ở bước 1 của vòng này: cảnh báo "chưa thu cọc" cũng chỉ là nhắc).
   - **Chặn việc (lặp K1):** Kế toán không ghi thu 6 tr; phải qua Sale.
6. Đề xuất: khối "Lắp xong chưa thu đủ" thêm "Deal Hoàn thành còn nợ"; hoá đơn phát sinh mặc định có hạn (7 ngày) để vào "Đợt quá hạn"; cảnh báo khi kéo Hoàn thành lúc còn nợ (hỏi "Còn nợ 6 tr, vẫn hoàn thành?"). Phương án giữ như cũ: không chặn, nhưng gửi chuông cho Kế toán.
7. Trao đổi: nhận SendMessage từ PM; viết bình luận #413 (@ Thử Sale chọn từ danh sách).

**K9 cập nhật:** Sale ghi thu 6 tr đợt "Trước giao lần 2" trên HD-00053 (deal đang Hoàn thành **vẫn ghi thu được**, không chặn); báo HD-00053 "Đã thu đủ", deal còn nợ 0. Kế toán → Phải thu: **#413 không còn trong danh sách** → khớp (nợ về 0). Vậy việc ghi thu sau Hoàn thành chạy được, chỉ thiếu nhắc nợ chủ động.

## L3 · Phối hợp S12 — Hoá đơn tổng cuối 116 tr của #413: in / xuất được đúng số không (LUỒNG)

1. Diễn biến: PM báo (SendMessage). Kế toán → CRM → Hoá đơn (danh sách, 49 chứng từ) và Công nợ (nhóm theo deal, "n hoá đơn"); mở từng hoá đơn của #413 ở các lượt trước (trang in có nút "In / Lưu PDF").
2. Kết cục: **không có hoá đơn tổng 116 tr.** #413 có 3 hoá đơn rời: HD-00051 150 tr (còn nợ 40 tr, nhãn "Thu một phần"), HD-00052 −40 tr (còn nợ −40 tr, "Đã thu đủ"), HD-00053 6 tr (còn nợ 0, "Đã thu đủ"). Cộng lại 116 tr / còn nợ 0 (40 − 40 + 0), nhưng từng tờ hiện số khác nhau và HD-00051 in ra "Còn phải thu 40 tr". Công nợ ẩn #413 (nợ 0). Không thấy nút "Hoá đơn tổng", "Gộp", "Xuất" trên danh sách Hoá đơn hay Công nợ; chỉ in từng tờ.
3. Chức năng dùng tới: CRM → Hoá đơn, Công nợ, trang in hoá đơn ("In / Lưu PDF").
4. Hướng dẫn "?": không mở.
5. Chỗ chưa giải được:
   - **Gây phiền (đáng kể):** muốn đưa khách bản chốt "116 tr, đã thu 116 tr" thì không có; phải in 3 tờ, tờ HD-00051 còn ghi "Còn phải thu 40 tr" (sai so với thực tế). Khách có thể hiểu còn nợ 40 tr.
   - **Chặn việc (cho nhu cầu "một hoá đơn tổng"):** giao diện không có cách gộp / lập hoá đơn tổng sau điều chỉnh; Kế toán cũng không lập hoá đơn được (lặp K1).
   - **Nhỏ:** hoá đơn âm HD-00052 in ra "Đã thu đủ −40 tr", dễ nhầm với phiếu hoàn tiền.
6. Đề xuất: nút "Bản chốt dự án" trên thẻ / Công nợ in tổng: 150 − 40 + 6 = 116, đã thu 116, còn 0, liệt kê 3 hoá đơn và các khoản thu; HD-00051 tính theo hoá đơn gốc + điều chỉnh. Phương án giữ như cũ: giữ in từng tờ, nhưng thêm dòng "Có hoá đơn điều chỉnh HD-00052, HD-00053 — xem Công nợ" trên tờ HD-00051.
7. Trao đổi: nhận SendMessage từ PM; trả lời Sale bằng bình luận #413. Sale hỏi thêm (SendMessage): có báo cáo công nợ đúng số không → Phải thu và Công nợ **không liệt kê** #413 vì nợ 0 (chỉ deal còn nợ), nên không có báo cáo nào cho khách "116 tr đã thu đủ"; Lãi gộp dự án có dòng #413 doanh thu 116 tr nhưng là báo cáo nội bộ (cột chi phí, lãi, Tạm tính), không phải chứng từ giao khách, có "Xuất CSV" cho cả bảng. Chưa mở thử file CSV.

---
**CHỐT VÒNG 10 (Kế toán, 3 lượt):** L1 K1–K6, L2 K7 + K8, L2 K9, L3 phối hợp S12. 3 chặn việc gốc: (1) không lập hoá đơn / ghi thu / đảo (K1, K2, K3, K6, K9), (2) không đưa phụ kiện đã mua vào kho chung / bỏ liên kết dự án (K7), (3) không có hoá đơn tổng sau điều chỉnh (S12). Gây phiền chính: HD-00051 không trừ hoá đơn điều chỉnh (in "còn 40 tr"), Việc cần làm không nhắc nợ deal Hoàn thành, Lãi gộp thiếu 3 nguồn, đợt không tự chia lại. Quyền tạm P0 do PM thu hồi.

Trạng thái lượt 1: **xong K1–K6 (6/6).** 1 chặn việc gốc: Kế toán không có nút Lập hoá đơn / Ghi khoản thu / Đảo (K1, K2, K3, K6 phải nhờ Sale, K5 chỉ đọc). Gây phiền chính: trang hoá đơn không trừ hoá đơn điều chỉnh (70 → 40 tr lệch 40 tr), Lãi gộp thiếu 3 nguồn chi phí, thẻ SX không hiện nhận thiếu / lỗi, đợt thanh toán không tự chia lại sau giảm, ô đơn giá dính số 0, gõ thừa số 0 không cảnh báo. Mốc @ trong bình luận: chọn từ danh sách mới thành thẻ nhắc; chuông không có tin vòng 10, tin tới nhờ SendMessage.
