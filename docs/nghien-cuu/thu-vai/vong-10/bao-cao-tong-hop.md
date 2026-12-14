# Vòng 10: báo cáo tổng hợp (một dự án, mọi vai, 3 lượt)

Ngày 10/12/2026, 09:45–12:00. PM gom từ 5 biên bản: [ghi-chu-pm.md](ghi-chu-pm.md), [sale.md](sale.md), [xuong.md](xuong.md), [doi-lap.md](doi-lap.md), [ke-toan.md](ke-toan.md).
Một dự án duy nhất: deal **#413** `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười`, SX #32 / #33 / #34, Lắp đặt #2. Mọi vai chỉ bấm giao diện trên CSDL dev (Claude in Chrome), không SQL / API / sửa code.
Máy chủ dev chậm suốt vòng (mở trang 10–25 giây, nhiều lần "Máy chủ đang bận"). Một số "gây phiền" có thể do máy chủ; đã ghi riêng trong biên bản.

## Trả lời câu hỏi chính

**Đi trọn được từ lead tới thu đủ, nhưng không vai nào tự đi trọn phần mình.** Dự án tới được Hoàn thành, thu đủ 116 tr. 7 tình huống chỉ xong nhờ PM (quản trị) hoặc vai khác làm hộ (có lúc phải đổi cài đặt, cấp quyền tạm); 9 tình huống chặn không ai gỡ được.
- **Sale** tự làm tốt nhất: 8/11 tình huống không chặn. Chặn ở cổng chốt (ảnh hiện trạng), không có hoá đơn tổng, và đóng deal không bị kiểm. Sale cũng không có chỗ viết cho xưởng.
- **Xưởng** làm được hết việc trên thẻ mình. Không nhận được việc người khác giao chéo. Không bỏ được hạng mục. Kệ làm xong không có đường giao.
- **Đội lắp** cần PM 3 lần: thẻ không phụ trách, thiếu quyền nghiệm thu, mở lại thẻ cho lần lắp 2. Lần lắp thêm hàng (kệ) thì không ai giao được.
- **Kế toán** như vòng 9: xem đúng số mọi nơi, nhưng **mọi lần ghi thu / đảo / lập hoá đơn phải nhờ Sale** (6 lần).
- **Tiền:** hệ thống **không chặn hàng đi khi khách còn nợ** (cổng giao hàng tắt sẵn; bật tạm thì không chạy). Hệ thống cũng **không chặn đóng deal khi còn nợ**. Nợ sau Hoàn thành không thành việc của ai.

**Lý do dừng:** hết 3 lượt (giới hạn HUONG-DAN). Lượt 3 vẫn sinh 2 chỗ kẹt mới (kệ không tới đội lắp; không có hoá đơn tổng). **Chưa đạt điều kiện "một lượt không sinh chỗ kẹt mới"**: cần vòng sau sau khi sửa.

## Kết cục từng tình huống

Mức: **chặn** = chặn việc · phiền = gây phiền · nhỏ. "nhờ" = xong nhờ vai khác / PM làm hộ.

### Lượt 1 (09:51–11:26, bảng HUONG-DAN)

| # | Tình huống | Kết cục | Mức cao nhất |
|---|---|---|---|
| P0 | Cấp quyền tạm Thử Kế Toán | **Xong** (8 quyền, "Bật cả nhóm" mới, 1 bấm thay 6) | nhỏ: nhãn "+ Xem" không ghi nhóm, nhật ký mã thô |
| S1 | Lead → Deal → báo giá → đơn → chốt | **Xong nhờ PM**: cổng chốt đòi ảnh hiện trạng. Quản trị cũng không vượt được (tích Xong không ăn, không câu báo). Người dùng cho "Bỏ qua bước ảnh". Gỡ bằng tạm bỏ "Bắt buộc" ở mẫu (14 phút) + xoá việc + đi lại giai đoạn để sinh việc mới, mất phiếu đã điền | **chặn** |
| K1 | Lập hoá đơn, ghi thu cọc | **Nhờ Sale** (HD-00051, 45 tr). Kế toán không có nút, như vòng 9 | **chặn** |
| S2 | Bàn giao Sản xuất | **Xong** | — |
| X1 | Tiếp nhận, kế hoạch, sức làm | **Xong** | phiền ×2 |
| X2 | Yêu cầu vật tư | **Xong** | phiền ×2 |
| K4 | Mua hàng, phiếu nhận thiếu + lỗi | **Xong** (DM-00003). Thẻ SX vẫn ghi MDF "Đã đặt" khi đã nhận 5/6 | phiền |
| S4 / P2 | Giao nhầm phụ trách | **Sale tự sửa** (không cần PM). Người nhận nhầm còn ở lại thẻ; PM gỡ (P2 thay). Tin giao tới nhưng không có tin thu hồi; bấm tin không mở gì | phiền |
| S3 | Khách bớt tủ áo sau cọc | **Xong phía Sale** (Giảm tiền 40 tr → HD-00052). Loại phát sinh không có "bớt hạng mục", chuông gọi là "Kính không phí" | phiền |
| S3-xưởng | Xưởng bỏ tủ áo khỏi lệnh | **Kẹt**: xưởng không mở deal, lệnh không có nút bỏ hạng mục. Việc Sale giao kèm Mô tả không tới xưởng. PM bắc cầu bằng bình luận trên SX #32 | **chặn** |
| K5 | Phát sinh giảm, công nợ | **Xong** (nợ 65 tr đúng). Đợt không tự chia lại; Sale chia tay 45/35/30 | phiền |
| X3 | Kéo nhầm cột bỏ KCS, lùi lại | **Xong**. Kéo cóc không chặn, không hỏi | phiền |
| S6 | `/giao` gõ sai người | **Xong** | — |
| X4 | Khách đổi màu khi đã cắt | **Xong**. Việc `/giao` "Kiểm màu cánh" không hiện ở Việc của tôi của xưởng | phiền |
| S7 | Khách hỏi "khi nào lắp?" | **Xong** (tra trên deal) | — |
| X5 / P3 | Xin dời ngày lắp, duyệt | **Xong** (19 → 22/12, bên gây trễ: khách). Hộp duyệt không ghi ngày lắp deal sẽ đổi. Sale và PM cùng được nhờ duyệt; người duyệt sau nhận "Đề nghị đã được xử lý". Trang Hạn phải bấm "Làm mới" | phiền |
| S5 | Khách hoãn: tạm dừng, mở lại | **Xong**. Tạm dừng chặn đúng (kéo cột, vật tư), có dải báo. Menu vẫn có "Huỷ lệnh" cạnh. Thẻ Lắp đặt không tự dừng | nhỏ |
| X6 | Bàn giao Lắp đặt | **Xong** nhưng được bàn giao khi SX còn ở Tiếp nhận, MDF thiếu, tủ áo còn trên lệnh | phiền |
| L1 | Tiếp nhận, giao đội | **Xong nhờ PM**: thẻ Lắp đặt #2 sinh ra **không phụ trách** → Đội lắp không thấy, không chuông. PM giao phụ trách. Hộp bàn giao của xưởng không chọn được người | **chặn** |
| L2 / K2 | Giao khi đợt 2 chưa thu | **Không chặn**: cổng giao hàng **tắt ở mọi cột** của công ty, không có cảnh báo cổng đang tắt | **chặn** (tiền) |
| K2 / K3 | Thu thiếu 3 tr; gõ thừa số 0, đảo | **Nhờ Sale**. Gõ 30 tr thay 3 tr được nhận không cảnh báo. Đảo bắt lý do, gạch dòng, có tin chuông (mới so với vòng 9). Trang HD-00051 ghi còn 70 tr ≠ deal 30 tr | **chặn** (Kế toán) |
| L3 | Khách vắng nhà | **Xong** | — |
| L4 | Thiếu 1 tấm đá | **Xong một phần**: Loại phát sinh rỗng (không có "Thiếu / sai hàng"). Việc giao xưởng không hiện ở xưởng; xưởng tự tạo đơn làm lại SX #33 | phiền / chặn một phần |
| L5 | Nghiệm thu khi sự cố mở | **Vai Đội lắp đặt không có quyền nghiệm thu** → PM cấp tạm "Chốt / thắng". Hộp chặn mềm "còn đơn làm lại #33, ghi lý do ≥ 10 ký tự" chạy đúng | **chặn** (quyền) |
| L6 | Nghiệm thu | **Xong**: không đòi ảnh / biên bản (người dùng đã cho bỏ ảnh; vẫn ghi: nghiệm thu không cần bằng chứng gì) | phiền |
| K6 | Thu đợt cuối, Lãi gộp | **Nhờ Sale**. Phải thu về 0; HD-00051 vẫn "Thu một phần", in "còn 40 tr". Lãi gộp 75 tr "Tạm tính, thiếu 3 nguồn" | **chặn** (Kế toán) |
| P1 | /projects sau mỗi bước | Chặng đúng ở mọi bước. "0/17 → 6/12 việc", % không theo; "việc tiếp theo" có lúc đi trước (Lập kế hoạch giao khi chưa tiếp nhận) | nhỏ |
| P4 | Chuông PM | **Còn trôi** như vòng 8–9: tin nhắc tên dưới ~20 dòng đổi hạn / xưởng / quá hạn thẻ cũ; tin không gom theo dự án | phiền |

### Lượt 2 (11:28–11:50, rút từ chỗ kẹt lượt 1)

| # | Tình huống | Kết cục | Mức |
|---|---|---|---|
| P5 | Bật tạm cổng giao hàng cột Vận chuyển (người dùng: "Cho bật tạm") | Bật 11:28, tắt 11:59. Trang ghi "Toàn hệ sinh thái", không chọn công ty | — |
| S8 | Khách thêm kệ 6 tr, lắp lần 2 | **Xong**: tự lập HD-00053. Việc "Thu tiền phát sinh" giao **quản trị**, không phải Kế toán; tích Xong được khi chưa thu (PM thử rồi bỏ tích). Đợt không tự thêm, Sale thêm tay. Còn từ vòng 8 | phiền |
| K8 | #413 có bị báo nhầm vì HD-00051 treo? | **Không báo nhầm**. Nợ 6 tr hạn hôm nay cũng không thành việc ở "Việc cần làm" | phiền |
| K7 | Phụ kiện tủ áo giữ lại, nhập kho chung | **Không làm được**: không tách hàng khỏi dự án / nhập kho chung; Mua hàng #413 vẫn 35 tr | **chặn** |
| X7 | Bàn giao Lắp đặt lần 2 | **Không có bàn giao riêng**: #33 "đi theo thẻ #2" (đã nghiệm thu); kệ phải tạo SX #34 riêng, "chưa có đơn vị lắp đặt", không có tiền | **chặn** |
| L7 | Kéo lắp lần 2 sang Vận chuyển khi đợt 6 tr chưa thu | **Kẹt 2 lớp**: (1) không có thẻ lắp cho lần 2, Đội lắp không có nút mở lại; PM (quản trị) mở lại #2 có lý do. (2) **Cổng bật mà không chặn**: đợt hạn hôm nay không tính; đợt lùi về 09/12 vẫn không chặn; quản trị chuyển cũng không có hộp chặn / ghi đè | **chặn** (tiền) |
| S9 | Sale ghi đè cổng | **Không thử được** (cổng không bật hộp) | — |
| L8 | Lắp, nghiệm thu lần 2 | **Xong** trơn tru. Không kiểm gì: nợ 6 tr, kệ #34 chưa giao | phiền |
| S10 | Đóng deal sớm (còn nợ, lắp 2 chưa xong) | **Không chặn**: bấm "Hoàn thành" sang ngay, không hộp. "Đóng việc còn mở" tích sẵn 8 việc gồm cả việc thu tiền | **chặn** |
| K9 | Nợ sau Hoàn thành | Phải thu còn thấy (cột "Chưa có hạn" dù quá hạn); **Việc cần làm không báo** | **chặn** |
| S11 | Ghi thu trên deal đã Hoàn thành | **Xong**; việc "Thu tiền phát sinh" tự Xong khi thu đủ (tốt) | — |

### Lượt 3 (11:50–11:58, rút từ chỗ kẹt lượt 2)

| # | Tình huống | Kết cục | Mức |
|---|---|---|---|
| X8 | Bàn giao Lắp đặt cho kệ SX #34 | **Không có nút bàn giao**, không sinh thẻ lắp, không phụ trách | **chặn** |
| L9 | Khách hỏi "chưa thấy kệ" | **Không tìm thấy kệ** ở Kanban / Lịch / Bảng điều phối / thẻ #2; không giao được, không trả lời được khách | **chặn** |
| S12 | Khách xin hoá đơn tổng 116 tr | **Không có**: chỉ 3 hoá đơn rời; HD-00051 in "còn 40 tr" (sai). Gộp thì phải huỷ, lệch sổ. Kế toán xác nhận | **chặn** |
| P6 | /projects sau Hoàn thành | #413 không mất (sống lại theo SX #34) nhưng chặng nhảy ngược về Sản xuất, 95% → 15%, "việc tiếp theo" trống, không cảnh báo | phiền |

**Tổng:** 42 tình huống (28 lượt 1, 10 lượt 2 không kể S9 không thử được, 4 lượt 3). Tự xong 26. Xong nhờ vai khác / PM 7 (S1, K1, S3-xưởng, L1, K2/K3, L5, K6). Chặn không ai gỡ được 9 (L2, K7, X7, L7, S10, K9, X8, L9, S12).

## Gốc chặn (gom)

| # | Gốc | Chặn ở | Gặp lần |
|---|---|---|---|
| G1 | **Kế toán không lập hoá đơn / ghi thu / đảo trên deal Sale** (theo người phụ trách deal, không theo vai) | K1, K2, K3, K6, K9 | vòng 9 → **còn** |
| G2 | **Tiền không giữ được hàng:** cổng giao hàng tắt sẵn ở mọi cột, không cảnh báo; bật thì không chạy (đợt hôm nay không tính, đợt quá hạn vẫn không chặn); đóng deal không kiểm nợ; nợ sau Hoàn thành không thành việc | L2, L7, S10, K9 | **mới** |
| G3 | **Sale ↔ Xưởng ↔ Đội lắp không có chỗ chung:** Sale không mở thẻ SX, Xưởng không mở deal / thẻ Lắp đặt; **việc giao chéo phân hệ không hiện ở Việc của tôi**, chuông bấm không mở | S3, X4, L4 (và S4) | vòng 8 G1 → **còn**, thêm chỗ "việc giao chéo" |
| G4 | **Phát sinh không đi theo chứng từ:** giảm không bỏ hạng mục trên lệnh, không trừ dòng hàng; hoá đơn gốc không trừ hoá đơn giảm (treo "Thu một phần", in sai số); không có hoá đơn tổng; đợt không tự chia / thêm; hàng mua cho hạng mục bỏ không tách được | S3, K5, K6, K7, S8, S12 | vòng 8 G3 / vòng 9 C4 → **đổi dạng, còn** |
| G5 | **Lắp đặt sinh thẻ thiếu:** thẻ không phụ trách; lần lắp 2 sau nghiệm thu không có thẻ (mở lại chỉ quản trị); đơn thêm hàng (SX #34) không có đường sang Lắp đặt | L1, L7, X8, L9 | vòng 8 G4 → **còn**, nặng hơn |
| G6 | **Quyền vai thiếu:** Đội lắp đặt không có "Chốt / thắng" (nghiệm thu) | L5 | **mới** |
| G7 | **Ảnh bắt buộc ở cổng chốt, không ai vượt được kể cả quản trị**; xoá việc thì sinh lại, mất phiếu | S1 | vòng 7 → **còn** (xoá việc nay hỏi lý do, có cảnh báo) |

## So với vòng 7–9

| Chỗ cũ | Vòng 10 |
|---|---|
| V7: chốt deal bắt ảnh; "Xoá việc" không hỏi lý do, xoá rồi vẫn không chốt | **Đỡ một nửa**: xoá việc bắt lý do ≥ 10 ký tự, cảnh báo sinh lại (đúng). **Còn**: ảnh vẫn chặn, kể cả quản trị |
| V7 / V8 / V9: Kế toán không thấy tiền | **Hết với quyền tạm** "Xem giá trị tiền · Toàn công ty" (số khớp mọi nơi) |
| V9 gốc 1: Kế toán không ghi thu / đảo / lập hoá đơn | **Còn** (6 lần nhờ Sale) |
| V8 K3: xoá khoản thu không dấu | **Hết** (đảo có lý do, gạch dòng); **mới**: đảo có tin chuông (V9 thiếu) |
| V8 G1: Xưởng / Đội lắp không mở deal, không @ được | **Còn**; thêm: việc giao chéo không hiện ở Việc của tôi |
| V8 G3: giảm tiền đảo cả phát sinh | **Không gặp lại** dạng cũ. Giảm 40 tr ra HD-00052 riêng; nhưng hoá đơn gốc không trừ (G4) |
| V8 G4: lần lắp 2 không xếp được | **Còn, nặng hơn** (thêm: đơn thêm hàng không có đường sang Lắp đặt) |
| V8 G5: duyệt dời lắp không đổi thẻ LĐ | **Đỡ**: duyệt dời đổi ngày lắp trên deal và thẻ SX. **Còn**: hộp duyệt ghi ngày lệch; Kanban ghi "Giao 22/12" khi lắp 24/12 |
| V8: ô "Thu tiền phát sinh" giao PM; ô tự Xong khi chưa thu | **Còn cả hai** (S8). Mới tốt: tự Xong khi thu đủ |
| V8 / V9: chuông PM trôi tin nhắc tên | **Còn** |
| V8 / V9: tin chuông mở thẻ ở tab Công việc | Nhiều tin **bấm không mở gì** (giao việc chéo); tin "Bạn được giao" mở đúng thẻ (tốt) |
| V9 gốc 2: Lãi gộp mãi Tạm tính | **Còn** (75 → 81 tr, "thiếu 3 nguồn", bấm không mở) |
| V9 C1: Phải thu xếp sai cột hạn | **Còn** ("Chưa có hạn" dù hoá đơn / đợt có hạn) |
| V9 gốc 3: hoàn tiền dư | Không thử vòng này |
| V9 P1: không có vai Kế toán, phải cấp từng quyền | **Còn**; "Bật cả nhóm" giúp nhanh hơn |

## Việc phải TRÌNH ANH HÙNG

1. **Vai Kế toán (C-01)** và **vai Đội lắp đặt**: Kế toán có ghi thu / đảo / lập hoá đơn trên deal người khác không (G1). Đội lắp có quyền nghiệm thu không, hay chỉ Sale / quản lý (G6).
2. **Cổng giao hàng (G2):** bật cho công ty nào, ở cột nào (dev đang tắt hết). Đợt "trước giao" tính theo **ngày** hay theo **việc giao**. Ai được ghi đè. Có chặn **đóng deal khi còn nợ** không.
3. **Ảnh hiện trạng bắt buộc khi chốt (G7):** giữ cứng, hay cho người có quyền bỏ qua kèm lý do. Nghiệm thu có bắt ảnh / biên bản không (L6 hiện không bắt gì).
4. **Cách ghi sổ khi khách thêm / bớt (G4):** một hoá đơn tổng cuối cho khách, hay hoá đơn gốc + điều chỉnh. Hàng đã mua cho hạng mục khách bỏ: nhập kho chung, trả NCC, hay tính vào chi phí dự án (ai chịu).
5. **Xưởng / Đội lắp đọc deal (bản rút gọn, không giá) (G3):** đụng quyền xem dữ liệu khách (như vòng 8).
6. **Việc "Thu tiền phát sinh" giao ai:** Kế toán hay người chốt (như vòng 7–8).

## Đề xuất sửa (chưa ai duyệt)

Mọi đề xuất đổi cách hiển thị đều có phương án giữ như cũ, ghi trong biên bản từng vai.

**Tiền (đụng tiền → soát kèm Codex khi làm):**
- Cổng giao hàng tính đợt có hạn **≤ hôm nay** và đợt loại "trước giao" bất kể hạn. Tìm vì sao cổng bật mà không chạy trên #413 (L7). Trang cài đặt cổng ghi rõ đang áp cho công ty nào. Có dải "Cổng giao hàng đang tắt" ở trang Lắp đặt khi deal còn nợ.
- Chuyển deal sang Hoàn thành khi còn nợ / còn đơn SX mở: hộp báo + lý do. "Đóng việc còn mở" không tích sẵn việc thu tiền.
- "Việc cần làm" của Kế toán có mục "Đã hoàn thành / đã lắp mà còn nợ". Phải thu đọc hạn của đợt thêm tay.
- Hoá đơn gốc tính trạng thái và "còn phải thu" theo công nợ sau điều chỉnh. In được "Hoá đơn tổng" (gốc + điều chỉnh) cho khách.
- Phát sinh tăng / giảm tự đề xuất đợt (thêm đợt, chia lại); giữ cảnh báo lệch như nay.
- Việc "Thu tiền phát sinh" chỉ Xong khi hoá đơn phát sinh thu đủ (đã đúng chiều ngược lại); giao người có vai Kế toán (sau khi anh chốt).
- Ghi thu lớn hơn phần còn lại của đợt: hỏi lại.

**Phối hợp:**
- Việc giao chéo phân hệ hiện ở "Việc của tôi" người nhận, kể cả khi họ không mở được thẻ nguồn; chuông mở được việc đó.
- Bình luận deal hiện (bản rút gọn) trên thẻ SX / Lắp đặt cùng chuỗi, và ngược lại.
- Phát sinh giảm chọn được hạng mục bỏ → lệnh SX gạch hạng mục, xưởng được báo đúng tên.
- Bàn giao Lắp đặt có ô "Người nhận" (mặc định theo cài đặt "Người mặc định"). Thẻ sinh ra không phụ trách thì báo người điều phối.
- Đơn làm lại / đơn thêm hàng sau khi đã bàn giao: tạo "lần lắp 2" trên thẻ cũ hoặc thẻ lắp mới; hộp nghiệm thu đếm cả đơn **xong mà chưa lắp**. Đội lắp có "Mở lại" (có lý do) cho thẻ của mình.
- Đổi người làm việc: hỏi "bỏ người cũ khỏi thẻ?", gửi tin thu hồi cho người cũ.
- Nhắc nhiều người trong một bình luận (lần chọn thứ hai đang hỏng); phím mũi tên chọn gợi ý.

**Cổng chốt / mẫu việc:**
- Việc "Cần tệp" bắt buộc: người có quyền được "Bỏ qua có lý do" (sau khi anh chốt luật). Xoá việc ở thẻ nhớ "đã bỏ cho thẻ này" để không sinh lại.
- Tích Xong bị từ chối thì nói lý do (đang im lặng).

**Hiển thị nhỏ:** loại phát sinh "Thiếu / sai hàng", "Bớt hạng mục" (hiện chỉ có "Kính…"); hộp duyệt dời lắp ghi đúng ngày lắp deal sẽ đổi; Kanban Lắp đặt ghi ngày giao theo ngày lắp mới; dải "Thẻ đã kết thúc… Đóng việc còn mở" không hiện khi dự án còn chạy; % hoàn thành trên /projects theo số việc; câu chặn "chờ cột Bàn giao Lắp đặt" dùng đúng tên cột; Lãi gộp "Thiếu 3 nguồn" bấm ra danh sách.

## Thay đổi tạm trong vòng (đã trả lại hết)

| Giờ | Thay đổi | Trả lại |
|---|---|---|
| 09:49 | Quyền tạm **Thử Kế Toán**: CRM Xem + Xem giá trị tiền · Toàn công ty; Thu mua – Kho đủ 6 | **~12:00** "Về đúng vai trò" → "Không có — đúng theo vai trò" |
| 10:12–10:26 | Mẫu việc "Hình ảnh thực tế" (Phúc Đạt — Deal): trường "Ảnh hiện trạng" bỏ "Bắt buộc" (người dùng cho bỏ bước ảnh) | **10:26** bật lại; kiểm lại cuối vòng: đang Bắt buộc |
| 11:17 | Quyền tạm **Thử Lắp Đặt**: Lắp đặt · Chốt / thắng · Mình phụ trách | **~12:00** "Về đúng vai trò" → "Không có — đúng theo vai trò" |
| 11:28–11:59 | **Cổng giao hàng** cột Vận chuyển, pipeline Mặc định (người dùng: "Cho bật tạm"); trang ghi "Toàn hệ sinh thái", có thể áp mọi công ty dùng pipeline Mặc định trên dev | **11:59** tắt, cả 5 cột như đầu vòng |

## Dữ liệu thử để lại (dev, không xoá khi chưa có lời người dùng)

- **Deal #413** `[THỬ-V10] …` (khách giả anh Thử Mười, 0900000110): ở **Hoàn thành**, Việc 8/15 (7 việc còn mở, chưa đóng), 3 thành viên; BG-00032, DH-00032, **HD-00051** (150 tr, "Thu một phần"), **HD-00052** (−40 tr), **HD-00053** (6 tr); khoản thu 45 + 32 + 30 (đã đảo) + 3 + 30 + 6 tr; 4 đợt (45/35/30/6); phát sinh "Giảm tiền" 40 tr, phát sinh có phí 6 tr, phát sinh "Sự cố xưởng" X4. Việc "Hình ảnh thực tế" lần 1 đã xoá (lý do trong bình luận). ~25 bình luận.
- **SX #32** (Hoàn thành; hạng mục tủ áo vẫn còn), **SX #33** (đá làm lại, Hoàn thành), **SX #34** (kệ gia vị, Hoàn thành, **chưa có thẻ lắp — kệ "chưa giao"**).
- **Lắp đặt #2** (Nghiệm thu – bàn giao, kết thúc; đã mở lại 1 lần, lùi 2 lần có lý do), sự kiện lịch #5 (Lắp 22/12), #6 (Hoàn thiện SX 19/12).
- **DM-00003** (NCC thử, 35 tr, "Về một phần": MDF 5 đạt + 1 lỗi, đá đủ, phụ kiện thiếu).
- Đề nghị dời lắp đã duyệt (19 → 22/12, 22 → 24/12).
- Chi tiết từng thẻ: biên bản các vai.

## Môi trường

- Máy chủ dev chậm, nhiều lần "Máy chủ đang bận" (trang /projects, thẻ). Kéo thẻ Kanban có lần không ăn, phải dùng nút "Chuyển giai đoạn".
- Tin giữa phiên: hầu hết tới, nhiều tin "xếp hàng" khi phiên nhận bận (trễ vài phút). Mã "phiên chính" trong bảng (`local_9bc24b4c…`) gửi không tới; dùng phiên đã mở PM.
- Giờ trong ghi-chu-pm.md từ 10:31 đến 11:34 có đoạn PM ước sai, đã ghi chú sửa (giờ thật lượt 1: 09:51–11:26).
