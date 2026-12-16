# Vòng 9: Kế toán công nợ (Thử Kế Toán, `ketoan.localhost:5174`)

Phiên `local_80571e91`. Chrome "Browser 1", tab riêng. Chỉ bấm giao diện.

## Bước 0: Thử Kế Toán thấy gì TRƯỚC khi PM cấp quyền (09/12, ~13:45)

Vai hiện tại: Nhân viên, công ty Nhôm Kính Phúc Đạt. Chuông: 21 tin chưa đọc.

| Màn | Thấy gì |
|---|---|
| `/ke-toan` → Việc cần làm | Vào được (menu Kế toán có). Đợt quá hạn: 1 dòng, #336 [THỬ-V6-KT], quá hạn 14 ngày, 20.000.000 đ. Lắp xong chưa thu đủ: 0. Deal đã chốt chưa có hoá đơn: "Deal đã chốt nào cũng đã có hoá đơn." |
| `/ke-toan` → Phải thu | Còn nợ 38 tr · Đã quá hạn 20 tr · >90 ngày 0 · Deal còn nợ 2. Ba dòng: #336 (HĐ 50 tr, thu 15 tr, nợ 35 tr: 15 tr chưa tới hạn + 20 tr 1–30 ngày), #369 (20 tr, thu 7 tr, nợ 13 tr, chưa có hạn), #278 (90 tr, thu 100 tr, **-10 tr (trả dư)**). Câu chú thích trả dư có sẵn. |
| `/ke-toan` → Lãi gộp | 3 dự án #369, #336, #278: chỉ có Doanh thu, còn lại "—", "Tạm tính · Thiếu 4 nguồn". |
| `/purchasing` | "Bạn chưa có quyền xem thu mua ở Công ty Nhôm Kính Phúc Đạt." |
| `/inventory` | "Bạn chưa có quyền xem kho ở Công ty Nhôm Kính Phúc Đạt." |
| CRM → Hoá đơn | 7 chứng từ, **chỉ của deal Thử Kế Toán phụ trách** (#369, #336, #278). Cộng 160 tr, còn nợ 38 tr: khớp Phải thu. |
| Deal #305 [THỬ-CA22] | Tìm "305" ở ô tìm CRM ra thẻ, mở được (Khách hàng, Sản xuất, kết thúc 03/12, phụ trách Thử Sale). **Không có giá trị tiền, không có khối "Báo giá · Đơn · Hoá đơn", không có tab tiền.** Chỉ Công việc, Phát sinh, Tài liệu, Thu mua, Thành viên, Bình luận, Lịch sử, Quy trình & KPI. Hoá đơn #305 không có trong danh sách Hoá đơn. |

Nhận xét:
- Trang Kế toán chỉ cho thấy **deal mình phụ trách**, không phải cả công ty. Kế toán không phụ trách deal nào sẽ thấy trang trống mà không có câu báo "bạn chỉ thấy deal mình phụ trách". Mức: **chặn việc** cho vai Kế toán thật (C1 vòng 8 vẫn còn, chỉ là đỡ hơn với deal của mình).
- Ô tìm trên cùng ở trang ngoài CRM chỉ tìm nhân viên; trong CRM mới tìm được thẻ theo số. Nhỏ.

## Sau khi PM cấp quyền (PM báo ~13:50)

PM cấp tạm: CRM xem + xem tiền toàn công ty; thu mua; kho. Tin mở đầu của PM ở Bình luận #305 lúc 13:53, **tới bằng chuông** (thấy khi bấm chuông ~13:54, bấm mở đúng thẻ). Chuông chung hai kế toán: lẫn cả tin xưởng gửi kế toán kho (SX #26, #30). Đã trả lời "đã nhận" trong luồng PM lúc 13:57.

Trang Kế toán sau cấp quyền: Việc cần làm 9 đợt quá hạn; Phải thu 23 deal, còn nợ 928,3 tr, quá hạn 196,3 tr, >90 ngày 0, trả dư 10 tr (#278); Deal đã chốt chưa có hoá đơn **19** (có cả deal thật #150–#166, chỉ xem). Máy chủ chậm: mỗi trang 10–30 giây, nhiều lần "Máy chủ đang bận, chưa tải xong".

## C1. Sáng thứ Hai: đợt quá hạn lâu nhất, nhờ Sale nhắc khách

1. Diễn biến: Kế toán → Việc cần làm → bảng "Đợt thanh toán quá hạn" (9 dòng, xếp theo hạn cũ nhất). Dòng đầu #336 là deal của chính Thử Kế Toán, nên chọn dòng Sale đầu tiên: **#292 [THỬ-CA9] Khách báo đã CK**, Thử Sale, hạn 02/12, quá 7 ngày, 24.000.000 đ. Bấm tên deal → mở đúng thẻ #292 (khung bên phải, trên trang CRM). Khối "Báo giá · Hoá đơn" bên trái → Mở → thấy Đợt thanh toán: Cọc quá hạn 02/12 0 / 24.000.000 đ; Còn lại 0 / 56.000.000 đ; HD-00015 80 tr, còn nợ 80 tr. Tab Bình luận: có tin Sale 03/12 "[THỬ-CA9] Khách báo đã CK cọc 24tr ngày 02/12/2026, **chờ kế toán**" (không @ ai). Viết bình luận @Thử Sale lúc 13:52, đánh thức Sale.
2. Kết cục: **xong**. Tìm được, số khớp, nhờ Sale được. Chờ Sale trả lời.
3. Chức năng: Kế toán → Việc cần làm; link deal; khối Báo giá · Hoá đơn (hộp "Dòng hàng & báo giá"); Bình luận + @nhắc.
4. "?" trang: chưa cần mở.
5. Chưa giải được:
   - Tin Sale "khách báo đã CK, chờ kế toán" từ 03/12 **không tới kế toán** (không @, không có ô việc cho kế toán). Kế toán chỉ biết khi mở thẻ, sau 6 ngày. Mức: **gây phiền** (tiền khách có thể đã về mà sổ vẫn báo quá hạn).
   - Việc cần làm không có nút "Nhắc Sale" ngay trên dòng; phải mở thẻ → tab Bình luận → kéo xuống ô gõ. Nhỏ.
   - Bấm Esc trong hộp "Dòng hàng & báo giá" đóng luôn cả thẻ, phải bấm Quay lại. Nhỏ.
   - Danh sách @ chỉ hiện khi gõ "@" trống; gõ tiếp "Thử Sa" / "Ng" thì danh sách biến mất (có thể do cách gõ của phiên). Nhỏ.
6. Đề xuất: trên dòng quá hạn thêm nút "Nhắc Sale" mở sẵn ô bình luận có @Sale và số tiền (giữ như cũ: vẫn bấm deal để mở thẻ). Tin có chữ "chờ kế toán" / "đã CK" nên có cách @Kế toán hoặc ô việc "Xác nhận tiền về" giao kế toán.
7. Đối chiếu: Kế toán #292 = 24.000.000 đ, quá 7 ngày, hạn 02/12 ↔ thẻ: Cọc quá hạn 02/12, 0 / 24.000.000 đ. **Khớp.** Phải thu #292: HĐ 80 tr, thu 0, còn nợ 80 tr = 24 tr (1–30 ngày) + 56 tr (chưa có hạn) ↔ thẻ HD-00015 còn nợ 80 tr. **Khớp.** (Đợt "Còn lại" có số tiền nhưng Phải thu xếp vào "Chưa có hạn": đợt chưa đặt hạn.)
8. Trao đổi: viết ở Bình luận #292, @Thử Sale, 13:52 (nhờ xin ảnh CK hoặc nhắc khách). Đánh thức phiên Sale 13:52.
   - **Sale trả lời 13:58** trong luồng #292 (tới bằng chuông, đúng #292; kế toán thấy lúc ~14:17 khi mở thẻ, tin trên chuông vẫn để "chưa đọc" dù đã mở thẻ, nhỏ): Sale gọi khách 14:00, khách nói đã CK 24 tr ngày 02/12, hẹn gửi ảnh CK qua Zalo trước 17:00; Sale nhờ kế toán kiểm sổ ngân hàng 02/12. Sale chỉ ra **lệch hạn**: HD-00015 ghi hạn thanh toán 04/12, đợt Cọc (và trang Kế toán) ghi 02/12. Mức: gây phiền (hai hạn cho một khoản, khách và kế toán dễ cãi nhau).
   - Có ảnh CK rồi kế toán cũng **không tự ghi thu được** ở #292 (cùng gốc C2 bên dưới).

## C2. Khách chuyển thiếu 2 tr đợt 2, xin nợ tới lúc lắp (#305, HD-00031)

1. Diễn biến: PM giao C2 = #305. Mở thẻ #305 → khối Báo giá · Hoá đơn → Mở: Đợt Cọc 30% 14,64 / 14,64 tr (hạn 05/12); **Còn lại 32,16 / 34,16 tr, hạn 28/12** (đã có khoản thu thiếu 2 tr do Sale ghi thay ở vòng 8, ghi chú "K1 khách chuyển đợt 2 thiếu 2 triệu, xin nợ tới lúc lắp 18/12"). Cảnh báo cam: "Tổng các đợt 48.800.000 đ khác tổng hoá đơn 81.800.000 đ". Bấm HD-00031 → trang hoá đơn: phần Khoản thu chỉ có 2 dòng, **không có ô "Ghi khoản thu", không có nút Đảo, không có Huỷ / Sửa hoá đơn**. HD-00044 (20 tr, chưa thu) cũng vậy. Tải lại trang (máy chủ bận 2 lần) vẫn vậy. So sánh HD-00045 (#369, Thử Kế Toán phụ trách): **có** ô Ghi khoản thu (Số tiền mặc định = cả phần còn nợ, Ngày, Hình thức, Đợt) và nút Đảo trên từng khoản.
2. Kết cục: **chặn việc**. Kế toán xem được, không ghi được. Báo PM 14:06 ở #305.
3. Chức năng: khối Báo giá · Hoá đơn; trang hoá đơn; Kế toán → Phải thu.
4. "?": chưa mở (không có nút để hỏi cách).
5. Chưa giải được: quyền tạm của PM ("CRM xem + xem tiền toàn công ty") cho **xem**, không cho **ghi thu** trên deal người khác phụ trách. Trang không nói vì sao không có ô ghi thu (không có câu "bạn không có quyền ghi thu"). Mức: **chặn việc**. "Ai được nhắc khi quá hạn": chưa kiểm được (hạn 28/12).
6. Đề xuất: tách quyền "ghi thu / đảo thu" cho vai Kế toán, không gắn với người phụ trách deal (TRÌNH ANH HÙNG cùng câu vai Kế toán). Khi không có quyền, hiện một dòng "Bạn chỉ xem; ghi thu cần quyền …" thay vì giấu hẳn.
7. Đối chiếu: Phải thu #305: HĐ 81,8 tr, thu 46,8 tr, nợ 35 tr = **2 tr chưa tới hạn + 33 tr chưa có hạn** ↔ thẻ: Còn lại nợ 2 tr hạn 28/12; HD-00044 20 tr + HD-00047 8 tr + HD-00048 6 tr − HD-00049 1 tr = 33 tr (phát sinh, không đợt). Công nợ thẻ 35 tr. **Khớp.**
8. Trao đổi: Bình luận #305 @Nguyễn Quản Trị @Thử Sale 14:06; đánh thức PM.

## C4. Phải thu có dòng "(trả dư)" (#278)

1. Diễn biến: Kế toán → Phải thu: #278 HĐ 90 tr, thu 100 tr, **−10.000.000 đ (trả dư)**, câu dưới bảng "1 deal khách trả dư, tổng 10.000.000 đ: đã trừ vào Còn nợ, không chia tuổi nợ (cần hoàn tiền hoặc trừ vào hoá đơn sau)". Tìm "278" ở ô tìm CRM → mở #278 (Thử Kế Toán phụ trách) → Báo giá · Hoá đơn → Mở: HD-00002 100 tr Đã thu đủ; **HD-00003 10 tr Chưa thu**; **HD-00004 −20 tr "Đã thu đủ"**. Đợt: Đặt cọc 20 / 30 tr (hạn 02/12), **Đợt 2 0 / 40 tr hạn 13/12**, Còn lại 0 / 30 tr; cảnh báo "Tổng các đợt 100 tr khác tổng hoá đơn 90 tr". Công nợ: HĐ 90, thu 100, còn nợ −10. Mở HD-00004: Khoản thu "Chưa thu khoản nào", còn nợ −20 tr, không có nút nào. Mở HD-00003: có Huỷ / Sửa hoá đơn và ô Ghi khoản thu; Hình thức chỉ Chuyển khoản / Tiền mặt / Khác; Đợt chỉ "Không theo đợt".
2. Kết cục: **hiểu được, không xử lý được**. Kế toán không ghi gì (ghi 10 tr "Khác" vào HD-00003 sẽ thành dư 20 tr).
3. Chức năng: Phải thu; khối Báo giá · Hoá đơn; trang hoá đơn.
4. "?": chưa mở.
5. Chưa giải được:
   - Không có **hoàn tiền** và không có **trừ tiền dư vào hoá đơn khác** (HD-00003 vẫn "Chưa thu" trong khi deal dư). Mức: **chặn việc** (dư nằm im mãi, HD-00003 sẽ bị nhắc nợ sai).
   - HD-00004 (hoá đơn giảm 20 tr) mang nhãn "Đã thu đủ" ở danh sách dù chưa hoàn đồng nào. Gây phiền.
   - Khoản thu 70 tr + 10 tr không gắn đợt nên **Đợt 2 40 tr hạn 13/12 sẽ báo quá hạn** dù khách đã trả dư. Mức: gây phiền (nhắc nợ sai khách).
6. Đề xuất: nút "Bù trừ tiền dư" trên dòng trả dư (chọn hoá đơn còn nợ của cùng khách) và "Hoàn tiền" (ghi một khoản chi âm có lý do). Khoản thu không gắn đợt thì tự trừ vào đợt sớm nhất (giữ như cũ: cho chọn đợt tay). Hoá đơn giảm chưa hoàn: nhãn "Chờ hoàn" thay "Đã thu đủ".
7. Đối chiếu: Phải thu #278 −10 tr (trả dư), cột tuổi nợ trống ↔ thẻ Công nợ còn nợ −10 tr. **Khớp.** Trang Kế toán Việc cần làm không có #278 (đúng, chưa quá hạn).
8. Trao đổi: không @ được PM ở #278 (PM không là thành viên, danh sách @ chỉ có "Tất cả"). Gộp câu hỏi vào Bình luận #305 @Nguyễn Quản Trị lúc 14:15; đánh thức PM.

## C5. Quên xuất hoá đơn deal đã chốt (#279)

1. Diễn biến: Kế toán → Việc cần làm → "Deal đã chốt chưa có hoá đơn (19)" → thấy #279 [THỬ-XUONG] Khách A (Sản xuất · Thử Sale · từ 03/12). Bấm → mở thẻ (lần đầu "Máy chủ đang bận", tải lại mới được). Giá trị 80 tr; Mô tả "Khách đã cọc 30 triệu tiền mặt, còn nợ 50 triệu"; khối Báo giá · Hoá đơn: "Chưa có báo giá. Bấm Mở để nhập dòng hàng…". Bấm Mở → hộp "Dòng hàng & báo giá": "Chưa có dòng hàng", "Chưa có chứng từ", Đợt "Chưa chia đợt". **Không có ô tìm hàng, Dòng tự nhập, Nhập từ Excel, Tạo báo giá, Sửa đợt** (ở #278 của mình thì có đủ).
2. Kết cục: **chặn việc**. Tìm ra được (trang Kế toán làm tốt phần này), không tự lập được hoá đơn.
3. Chức năng: Việc cần làm → Deal đã chốt chưa có hoá đơn; khối Báo giá · Hoá đơn.
4. "?": chưa mở. Dòng gợi ý của bảng "Lập hoá đơn từ khối Báo giá · Đơn · Hoá đơn trên thẻ" chỉ đúng với người có quyền.
5. Chưa giải được: cùng gốc C2 (quyền tạm chỉ cho xem). Khoản cọc 30 tr tiền mặt chỉ nằm ở Mô tả, chưa thành khoản thu: tiền mặt đã cầm mà sổ không có. Mức: **chặn việc**.
6. Đề xuất: như C2. Bảng "Deal đã chốt chưa có hoá đơn" nên ghi thêm "Khách đã cọc?" / giá trị deal, và khi người xem không lập được thì có nút "Nhờ Sale lập" (mở bình luận @Sale).
7. Đối chiếu: #279 không có trong Phải thu (chưa có hoá đơn) → **30 tr tiền mặt và 50 tr còn nợ không hiện ở đâu trong số Kế toán**. Đây là chỗ hở số liệu.
8. Trao đổi: Sale đã báo ở #305 (14:02) thấy #279 cùng chỗ, thành viên #279 chỉ có Sale. Kế toán báo PM ở #305 lúc 14:15. Chờ PM trả lời quyền.

## Sau quyền thêm "CRM · Sửa · Toàn công ty" (PM cấp 14:22, báo ở #305 lúc 14:23)

Tin PM tới chuông 14:23; bấm tin trên chuông mở đúng #305 nhưng ở tab Công việc, phải tự bấm tab Bình luận (nhỏ). PM trả lời: giao diện Phân quyền **không có quyền riêng "ghi thu / chốt tiền"**; C4 không ghi gì là đúng, hoàn tiền / trừ hoá đơn sau ghi TRÌNH ANH HÙNG.

Máy chủ web treo ~3 phút (trang trắng) lúc ~14:30, tải lại thì lên. Sau đó quyền mới có tác dụng ở #279 (hiện Sửa, Đóng việc còn mở, Xong hết, + Đặt hạn).

- **C2 (cập nhật):** tải lại HD-00031 (14:40): **vẫn không có ô Ghi khoản thu / Đảo / Huỷ / Sửa hoá đơn**. Kết luận: kể cả "CRM Sửa toàn công ty", ghi thu chỉ mở cho người phụ trách deal → **giao diện không có cách**, chặn việc. Thêm một lệch hạn: HD-00031 ghi "Hạn thanh toán 05/12/2026", đợt Còn lại hạn 28/12 (gây phiền, như #292).
- **C5 (cập nhật):** #279 → Báo giá · Hoá đơn → Mở: nay có ô tìm hàng, Dòng tự nhập, Nhập từ Excel, Lưu dòng hàng, Tạo báo giá, Sửa đợt. Kế toán thêm dòng "[THỬ-V9-KETOAN] Tủ bếp chữ L", 1 bộ, 80.000.000 đ → Lưu dòng hàng → Tạo báo giá (hộp: Hiệu lực đến 24/12, chiết khấu, điều khoản, ghi chú) → **BG-00031 v1 Nháp** → mở BG, đổi Trạng thái sang **Chấp nhận**. Việc "Báo giá" trên thẻ tự xong (Việc 1/12). Nhưng **không có nút tạo Đơn hàng / Hoá đơn** ở: khối trên thẻ, trang BG-00031, trang CRM → Báo giá, CRM → Đơn hàng, menu Thao tác (chỉ có Báo giá Excel, Đổi phụ trách, Lịch hẹn, Mở dự án, Kế hoạch SX & VC/LĐ, Đơn phát sinh, Chuyển công ty). "Hướng dẫn trang này" tìm "hoá đơn" chỉ ra các mục phát sinh. Các deal khác có DH ngay sau BG (có lẽ tạo khi chốt deal); #279 đã ở Khách hàng nên không còn bước chốt. → **chặn việc**: deal đã chốt quên hoá đơn thì không có đường lập bù. Nhờ Sale thử (14:41).

## C6. Hoá đơn lập nhầm đã có khoản thu, cần huỷ

Không có hoá đơn mới từ C5 (C5 chặn), nên thử trên hoá đơn deal kế toán phụ trách, không đảo / huỷ thật khoản cũ.

1. Diễn biến:
   - HD-00003 (#278, 10 tr, chưa có khoản thu): có nút **Huỷ hoá đơn** và **Sửa hoá đơn**. Thử ghi khoản thu nhỏ 100.000 đ (ghi chú "[THỬ-V9-C6] …") để tạo tình huống → bị chặn: **"Thu vượt số còn phải thu của deal (còn 0 đ, đã trừ hoá đơn giảm)"**, trong khi nhãn ô vẫn ghi "Số tiền (còn nợ 10.000.000 đ)" và ô số tiền mặc định 10.000.000. Không có gì được ghi.
   - HD-00045 (#369, 20 tr, đã có 2 khoản thu 5 tr + 2 tr): **không có nút Huỷ hoá đơn**, chỉ có Sửa hoá đơn và In. Không có câu nào nói "muốn huỷ thì đảo các khoản thu trước".
2. Kết cục: **xong một phần**. Luật "có khoản thu thì không huỷ được" đúng, nhưng thể hiện bằng cách **giấu nút**, không chỉ đường. Bước "đảo thu rồi huỷ" không làm thật (sẽ phá số #369 dùng cho C3).
3. Chức năng: trang hoá đơn, ô Ghi khoản thu, nút Huỷ / Sửa hoá đơn.
4. "?": không giúp (không có mục nói về huỷ hoá đơn có thu).
5. Chưa giải được:
   - Nút Huỷ biến mất khi có thu, người dùng không biết vì sao. Mức: **gây phiền**.
   - Nhãn "còn nợ 10 tr" của hoá đơn mâu thuẫn với câu chặn "deal còn 0 đ". Kế toán không biết tin số nào. Mức: **gây phiền** (cùng gốc C4: số theo hoá đơn và số theo deal lệch nhau).
   - Ô số tiền mặc định cả phần còn nợ (vòng 8 Sale đã báo). Nhỏ, dễ ghi nhầm.
6. Đề xuất: giữ nút Huỷ nhưng khi bấm báo "Hoá đơn có 2 khoản thu (7 tr). Đảo các khoản này trước" kèm liên kết tới từng dòng. Nhãn ô ghi thu hiện cả hai số: "còn nợ hoá đơn 10 tr · cả deal 0 đ (khách đã dư)". Ô số tiền để trống thay vì mặc định.
7. Đối chiếu: HD-00045 đã thu 7 tr, còn 13 tr ↔ Phải thu #369 thu 7 tr, nợ 13 tr. **Khớp.**
8. Trao đổi: không cần.

## C3. Ghi thu nhầm deal (A = #305 của Sale, B = #369 của kế toán)

1. Diễn biến: kế toán không có ô ghi thu / nút Đảo ở #305 (xem C2), nên nhờ Sale làm thay phần deal A (14:41). Sale báo 14:49 (tin tới chuông, bấm mở đúng #305 nhưng ở tab Công việc): ghi 1.000.000 đ vào HD-00031 đợt "Còn lại", ghi chú "[THỬ-V9-C3] ghi nhầm, của #369" → đã thu 47,8 tr, nợ 1 tr; bấm nút **Đảo** (mũi tên cuối dòng), hộp nói rõ "máy ghi một dòng âm, khoản gốc vẫn ở lại sổ", lý do "ghi nhầm deal…" → dòng 1 tr **gạch ngang "Đã đảo"**, thêm dòng −1.000.000 đ "Đảo · lý do"; HD-00031 về 46,8 tr / nợ 2 tr. Kế toán mở HD-00045 (#369) → ô Ghi khoản thu → sửa số tiền từ mặc định 13.000.000 thành 1.000.000, ghi chú "[THỬ-V9-C3] ghi lại đúng deal, đã đảo ở HD-00031 #305" → Ghi khoản thu → #369 đã thu 8 tr, còn 12 tr.
2. Kết cục: **xong nhờ Sale**. Phần của kế toán (ghi lại đúng deal B) xong; phần đảo ở deal A kế toán **không tự làm được**. Gốc giống C2.
3. Chức năng: ô Ghi khoản thu, nút Đảo + hộp lý do (560), Phải thu.
4. "?": không cần.
5. Chưa giải được:
   - Kế toán không đảo được khoản mình ghi nhầm vào deal người khác (thực tế kế toán là người ghi, cũng là người phải đảo). Mức: **chặn việc**.
   - Sale (người bấm Đảo) không nhận tin chuông nào; Lịch sử thẻ #305 **không có dòng ghi thu / đảo**. Chưa kiểm được "Sale deal A được báo khi kế toán đảo" vì kế toán không đảo được. Mức: gây phiền (dấu vết chỉ nằm trong trang hoá đơn).
   - Đã hết K3 vòng 8 (xoá không dấu vết): nay đảo giữ dòng gốc gạch ngang + dòng âm có lý do. **Tốt.**
6. Đề xuất: mở Ghi thu / Đảo cho vai Kế toán (TRÌNH ANH HÙNG cùng câu vai Kế toán). Ghi một dòng vào Lịch sử thẻ khi có ghi thu / đảo, và báo chuông người phụ trách deal khi người khác đảo.
7. Đối chiếu sau C3 (Phải thu 15:00): **#305 = 81,8 tr / thu 46,8 tr / nợ 35 tr** (2 tr chưa tới hạn + 33 tr chưa có hạn) ↔ HD-00031 46,8 / nợ 2 tr + phát sinh 33 tr. **Khớp, không đổi so với trước C3.** **#369 = 20 tr / thu 8 tr / nợ 12 tr** (chưa có hạn) ↔ HD-00045 thu 8, còn 12. **Khớp.** Tổng Phải thu sau C3 + C5: còn nợ 1.007.304.400 đ (thẻ tóm tắt ghi "1 tỷ"), 24 deal.
8. Trao đổi: Bình luận #305 @Thử Sale @Nguyễn Quản Trị 14:41 → Sale trả lời 14:49 (chuông) → kế toán trả lời 15:05. Đánh thức Sale 14:41, 15:05.

## C5 (kết): Sale lập hoá đơn thay

Sale báo 14:49: ở #279 → Mở, Sale **có** nút "→ Lập đơn" trên BG-00031 → DH-00031 → "→ Lập hoá đơn" → **HD-00050 80.000.000 đ, Chưa thu, hạn 16/12, chưa chia đợt**. Kế toán cùng màn không thấy hai nút này → nút chỉ cho người phụ trách. Sau đó trang Kế toán: "Deal đã chốt chưa có hoá đơn" còn **18** (#279 ra khỏi danh sách, đúng); Phải thu có **#279 80 tr "Chưa có hạn"**. Khách đã cọc 30 tr tiền mặt (Mô tả) nhưng chưa ghi thu → Phải thu **thừa 30 tr** đến khi Sale ghi. Kết cục C5: **xong nhờ Sale; kế toán tự làm: chặn việc** (lập được báo giá, không lập được đơn / hoá đơn).

## C6 (kết): Sale thử trên HD-00050

Sale báo 15:00 (chuông, ở #305): HD-00050 (#279) → Ghi khoản thu 30.000.000 đ Tiền mặt, không theo đợt (hoá đơn chưa chia đợt), ghi chú "[THỬ-V9-C6] khách cọc 30 tr tiền mặt" → "Thu một phần", thu 30 tr, còn 50 tr. **Nút "Huỷ hoá đơn" có trước khi ghi thu, ghi xong thì biến mất**; không có câu "đảo khoản thu trước rồi mới huỷ". Không đảo, không huỷ. Ghi chú hoá đơn vẫn còn chữ "(chưa ghi thu)" do Sale gõ lúc lập (nhỏ: ghi chú tự do dễ sai sự thật).
Đối chiếu: Phải thu #279 = HĐ 80 tr / thu 30 tr / **nợ 50 tr** ↔ HD-00050 thu 30, còn 50. **Khớp.** Tổng còn nợ trang Kế toán: 977.304.400 đ.
Kết cục C6: **xong nhờ Sale; kế toán: gây phiền** (luật đúng, nhưng giấu nút, không chỉ đường).

## Tổng kết kế toán công nợ (15:10)

| # | Kết cục | Mức cao nhất |
|---|---|---|
| C1 nhắc nợ #292 | Xong, kế toán tự làm | gây phiền (tin "chờ kế toán" không tới; hai hạn 02/12 và 04/12) |
| C2 thiếu 2 tr #305 | Kế toán xem được, không ghi được | **chặn việc** |
| C3 ghi nhầm #305 → #369 | Xong nhờ Sale đảo; kế toán ghi lại đúng | **chặn việc** (kế toán không đảo được) |
| C4 trả dư #278 | Hiểu được, không xử lý được | **chặn việc** (không hoàn / không bù trừ) → TRÌNH ANH HÙNG |
| C5 quên hoá đơn #279 | Kế toán lập được báo giá; đơn + hoá đơn Sale lập | **chặn việc** (nút Lập đơn / Lập hoá đơn chỉ cho phụ trách) |
| C6 huỷ hoá đơn có thu | Xong (thử trên HD-00045, HD-00050) | gây phiền (giấu nút Huỷ) |

Gốc chặn chung: **ghi thu, đảo thu, lập đơn / hoá đơn gắn với người phụ trách deal**, không theo vai. Quyền tạm "CRM xem + xem tiền toàn công ty" rồi "CRM · Sửa · Toàn công ty" đều không mở được; giao diện Phân quyền không có quyền "ghi thu / chốt tiền" riêng. → TRÌNH ANH HÙNG cùng câu vai Kế toán (C-01).

So với vòng 8:
- C1 vòng 8 (kế toán không thấy tiền): **đã hết khi có quyền xem tiền** (trước cấp quyền vẫn còn: chỉ thấy deal mình phụ trách).
- K3 (xoá khoản thu không dấu vết): **đã hết**: đảo giữ dòng gốc + dòng âm có lý do. Còn thiếu: không vào Lịch sử thẻ, không báo chuông.
- K4 (quên hoá đơn): **phát hiện được** nhờ Việc cần làm; **sửa được** chỉ khi Sale phụ trách làm.

Trang Kế toán (561) dùng tốt: ba bảng Việc cần làm, Phải thu theo tuổi nợ đều khớp với thẻ ở mọi lần đối chiếu (#292, #305, #369, #278, #279). Lệch số chỉ nằm ở phía hoá đơn: hạn hoá đơn khác hạn đợt (#292, #305), tổng các đợt khác tổng hoá đơn (#305, #278), khoản thu không gắn đợt làm đợt báo nợ sai (#278).

Dữ liệu kế toán đã ghi (chỉ thẻ thử): BG-00031 trên #279; khoản thu 1.000.000 đ trên HD-00045 #369. Khoản 100.000 đ thử trên HD-00003 bị chặn, không ghi.
