# Phiếu trình anh Hùng: các việc cần anh quyết

Lập 04/12/2026, sửa lần 2 cùng ngày. **Trạng thái: [đề xuất], chưa có lời duyệt nào.** Phiếu chỉ gom câu hỏi, không sửa code, không migration.

Phiếu gom mọi mục "TRÌNH ANH HÙNG", [CHỜ ANH CHỐT] và câu hỏi cho anh từ 10 tài liệu. Câu trùng đã gộp, mỗi câu ghi nguồn.
Thoả thuận giữa các vai trong buổi thử chỉ là **[đề xuất]**, không phải luật. Phương án ghi "[đề xuất của bốn vai]" là chỗ bốn vai thử đã thống nhất.

**Sửa lần 2:** câu 3.1, 3.2 đổi phương án đề xuất theo thoả thuận bốn vai; thêm câu 3.5, 3.6, 3.7, 4.3, 5.2a, 6.5; thêm 5.5 (đặc tả Lắp đặt, gom Q-LĐ2 – Q-LĐ6).

**Cách anh trả lời.** Mỗi câu có 2–3 phương án. Anh chỉ cần ghi "2.1 B", hoặc "duyệt mặc định" cho cả nhóm.
"Duyệt mặc định" nghĩa là anh chọn đúng phương án **Đề xuất** ghi trong phiếu bản này, không hơn.
Muốn bàn thêm câu nào thì ghi "bàn" ở câu đó.

**Viết tắt nguồn** (mọi file ở `docs/`):
- **ERP** = `nghien-cuu/reports/Chức năng quản lý dự án ERP.md` (số mục 1.1 … 7.2)
- **TH** = `nghien-cuu/thu-vai/bao-cao-tong-hop.md` (mục 4, hàng #1 … #29)
- **BH1** = `nghien-cuu/thu-vai/ca/bai-hoc.md` (ca 1–10; mục 5.2 dòng A … L)
- **BH2** = `nghien-cuu/thu-vai/ca/bai-hoc-2.md` (ca 11–30; mục 5.2 dòng A … J)
- **KT**, **TM**, **CC** = đặc tả nháp `modules/tai-chinh-ke-toan.md`, `modules/thu-mua-kho.md`, `modules/cham-cong.md`
- **LĐ** = đặc tả nháp `modules/lap-dat-van-chuyen.md` (mục 9, Q-LĐ1 … Q-LĐ6)
- **DM** = `nghien-cuu/thu-vai/chuc-nang/danh-muc.md` (chức năng C-01 … C-38; mục 3.1 thoả thuận bốn vai, 3.3 câu còn thiếu)
- **D25** = `25-con-thieu-crm-sx-ld-ai.md` · **D13** = `13-bay-tu-tuong-cot-loi.md` (luật nền)

**Tứ hợp** (CLAUDE.md 2.7): hợp pháp là cổng cứng; sau đó chọn theo thứ tự hợp tình → hợp lý → hợp lệ.

---

## Bảy câu anh nên trả lời trước

Xếp theo mức chặn việc hằng ngày và rủi ro tiền, dữ liệu khách.

1. **1.2** Xưởng ở công ty khác có được thấy ghi chú deal (có tiền cọc) và SĐT khách trong tên thẻ không? *(mã hiện nay đang để lộ, CHẶN C3, C4)*
2. **2.1** Cổng giao hàng có chặn khi khách chưa trả đủ đợt tiền không? *(luật ghi "không", mã đang chặn)*
3. **2.2** Ai ghi tiền khách trả, và tiền đã ghi có được xoá không?
4. **2.3** Kế toán xem tiền của cả công ty, hay chỉ deal mình được giao như hôm nay?
5. **3.1** Khi xưởng, đội lắp, Sale cãi nhau "ai chịu khoản này", ai là người chốt?
6. **1.1** Sale (PM của deal) có được xem và giao việc trên thẻ xưởng, đội lắp ở công ty khác không?
7. **6.1** Hạn hứa với khách được "đóng băng" từ lúc nào?

Câu kế tiếp nên trả lời: **4.1** (Sale tự giảm giá tới đâu thì cần người duyệt) và **5.1** (duyệt đặc tả Kế toán).

**Lưu ý về dữ liệu khách.** Lỗ C3, C4 (mục 1.2) là đường lộ tiền và SĐT khách sang công ty khác **trong mã**.
Chưa phải sự cố: QLCV-2 chưa chạy thật, buổi thử chỉ dùng dữ liệu thử trên CSDL dev. Nhưng phải đóng trước lần chạy thật đầu tiên.

---

## Nhóm 1. Quyền xem giữa các công ty

### 1.1 Sale (PM của deal) có được xem và giao việc trên thẻ xưởng, đội lắp ở công ty khác không?
- **Vì sao hỏi anh:** nới quyền dữ liệu giữa công ty (CLAUDE.md 2.5: phải có test chéo công ty). Đây là lõi của "deal điều khiển mọi tiến trình".
  Lần chạy thử xác nhận PM không giao được việc trên thẻ Sản xuất, Lắp đặt. Ca 3, 13, 16: Sale không mở được thẻ xưởng, đề nghị treo.
- **Nguồn:** ERP 6.4, 1.8, 3.6, 5.7, 1.7, 1.5; ERP mục "Mười ba chức năng"; mô tả đầu `database/477_sale_xem_the_sx.sql`.
- **A. Giữ như nay + đề nghị – duyệt.** PM chỉ thấy tóm tắt thẻ (giai đoạn, hạn, phụ trách, ngày lắp). Muốn đổi gì thì gửi đề nghị, người phụ trách bên kia bấm duyệt. Không lộ thêm dữ liệu; chậm hơn một bước.
- **B. PM xem (chỉ đọc)** việc, tệp, nhật ký của thẻ xưởng, đội lắp trong chuỗi deal mình. Vẫn sửa qua đề nghị. PM nắm việc tốt hơn; xưởng lộ thêm ghi chú nội bộ.
- **C. PM xem và sửa thẳng**: giao việc, đổi người, dời hạn trên thẻ công ty khác. Nhanh nhất; quyền rộng nhất; dễ đè việc của quản đốc.
- **Đề xuất: A ngay, B sau** khi bộ quyền 402–404 đã qua soát và có test chéo công ty.
  Pháp: cả ba đạt. Tình: xưởng vẫn làm chủ thẻ mình, PM vẫn đẩy được việc. Lý: thị trường dùng "mời người ngoài", nhưng đề nghị – duyệt giải được phần lớn nhu cầu mà không đổi quyền (ERP kết luận).
- **Trong lúc chờ:** PM thấy tóm tắt; nhắc tay được người phụ trách bên kia; gửi được đề nghị đổi hạn.
  Sale xem được thẻ Sản xuất **cùng công ty** với deal (477). Thẻ ở công ty khác: không mở được.

### 1.2 Xưởng ở công ty khác được thấy gì từ deal?
- **Vì sao hỏi anh:** đổi thứ xưởng (công ty riêng) đang thấy. Luật đã có (D13 TT2 luật 8, [duyệt]): bàn giao chỉ chép mã + thông số kỹ thuật, không chép tên, SĐT khách.
  Mã hôm nay làm trái: chép nguyên mô tả deal (tiền cọc, ghi chú nội bộ) và tên deal (mẫu tên tự ghép SĐT) sang thẻ Sản xuất, rồi Lắp đặt.
  Ca 4, 9: xưởng đọc "khách đã cọc" trong mô tả nên làm sai.
- **Nguồn:** TH C3, C4, #10, #11, #26, #27; BH1 dòng L; BH2 5.1 #8.
- **A. Giữ như nay.** Xưởng thấy mọi chữ Sale ghi, kể cả tiền và SĐT. Trái luật TT2; lộ dữ liệu khách. **Không đề xuất.**
- **B. Làm đúng luật TT2.** Không chép mô tả deal; thêm ô "Ghi chú cho xưởng" Sale tự viết. Tên thẻ và chuông của xưởng, đội lắp = "Phân loại + mã dự án", không tên, không SĐT. Hạn chốt của khách không hiện cho xưởng.
- **C. Như B, nhưng cho thêm tên viết tắt khách** (vd. "Bếp – A.T. Q7") để xưởng, đội lắp dễ gọi tên đơn.
- **Đề xuất: C.** Pháp: không chép SĐT, giữ tối thiểu dữ liệu cá nhân. Tình: xưởng, đội lắp gọi tên đơn quen miệng, đỡ nhầm hai đơn giống nhau (ca 5). Lý: tên viết tắt không đủ để tìm ra khách.
  Nếu anh coi tên viết tắt cũng là "tên khách" theo TT2 thì chọn B.
- **Ở cả B và C** (DM mục 3.3 câu 7): xưởng thấy dòng "Cọc: đã / chưa xác nhận", không số tiền (câu 2.9), nhưng không thấy giá bán cho khách (D13 TT2 luật 8).
- **Trong lúc chờ:** mã vẫn chép nguyên mô tả và tên deal. Chưa phải sự cố vì chưa chạy thật (xem lưu ý đầu phiếu).

### 1.3 Sale thấy trạng thái thẻ xưởng ở công ty khác, và xưởng thấy tên dự án trên trang Hạn?
- **Vì sao hỏi anh:** Sale thấy ngày của thẻ công ty khác; xưởng thấy tên dự án của bên bán (CLAUDE.md 2.5).
  Ca 8: Sale hẹn khách mà không thấy lịch đội. Ca 13, 16: Sale không biết thiết bị đã về chưa.
- **Nguồn:** TH #21; BH2 5.1 #15; BH1 ca 8.
- **A. Giữ như nay.** Sale chỉ thấy tóm tắt ở trang Dự án; trang Hạn thiếu ngày lắp, lấy hàng, hoàn thiện.
- **B. Thêm dòng ngày + trạng thái** (ngày lắp, lấy hàng, hoàn thiện, "đã về / chưa về" của yêu cầu mua), không giá, không tên người làm.
- **C. Như 1.1 B**: Sale xem toàn bộ thẻ.
- **Đề xuất: B.** Pháp: không có dữ liệu cá nhân, không giá. Tình: Sale hứa được với khách đúng ngày. Lý: chỉ là ngày, PM đã thấy một phần qua tóm tắt.
- **Trong lúc chờ:** như A.

### 1.4 Đổi xưởng, đổi đơn vị lắp: đổi tại chỗ hay lập thẻ mới?
- **Vì sao hỏi anh:** khi đổi tại chỗ, giá của đơn vị cũ hiện cho đơn vị mới (lộ giá giữa công ty, K6); hoá đơn của đơn vị cũ mắc lại.
  Cũng hỏi: bên nhận có được "trả lệnh" không (ngược "Sale điều khiển").
- **Nguồn:** TH K6, #12; BH1 dòng I; ca 5, 6, 8.
- **A. Giữ như nay.** Chỉ đổi khi bên kia chưa tiếp nhận; đổi tại chỗ, mang giá cũ sang. Đã tiếp nhận thì kẹt, không ai gỡ được.
- **B. Không đổi tại chỗ.** Kết thúc thẻ cũ có lý do, lập thẻ mới giá trống; chặn khi còn phát sinh có phí chưa huỷ; báo kế toán.
  Bên đã tiếp nhận được bấm "Trả lệnh" có lý do; Sale lập lại.
- **C. Như B, thêm:** xưởng tự sửa bàn giao nhầm (khi chưa làm việc nào, cùng hệ sinh thái).
- **Đề xuất: B.** Pháp: đóng lỗ lộ giá. Tình: bên nhận không bị kẹt. Lý: vẫn giữ Sale là người lập lệnh.
- **Trong lúc chờ:** như A.

### 1.5 Deal huỷ: có tự khoá thẻ ở công ty khác không?
- **Vì sao hỏi anh:** tự đổi trạng thái thẻ của công ty khác là nới quyền. Ca 2: thẻ xưởng mồ côi vẫn mua vật tư.
- **Nguồn:** ERP 6.5; TH #13; BH1 dòng L; D25 C5.
- **A. Giữ như nay.** Khoá thẻ cùng công ty (468); công ty khác chỉ nhận tin.
- **B. Gửi đề nghị huỷ** sang công ty khác, người phụ trách bấm; yêu cầu mua còn "chờ mua" tạm dừng ngay, báo người mua.
- **C. Tự khoá** thẻ ở công ty khác khi deal huỷ.
- **Đề xuất: B.** Không cần nới quyền (ERP 6.5). Tình: xưởng biết ngay, không mua thêm. Lý: xưởng có thể đã làm dở, cần tự quyết phần đã làm (xem 2.7).
  Nếu anh không trả lời câu này, đội làm B.
- **Trong lúc chờ:** như A.

---

## Nhóm 2. Tiền và cách ghi sổ

### 2.1 Cổng giao hàng có chặn khi khách chưa trả đủ đợt tiền không?
- **Vì sao hỏi anh:** luật tiền. Luật D13 TT2 luật 5 ([mặc định 21/11]) ghi "cổng giao không xét tiền". Mã 262 lại chặn theo tiền, và bản sửa 460 siết thêm.
  Ca 6: xe tới, khách không nhận vì chưa đủ tiền. Ca 19: Sale dời hạn đợt 2 là cổng tự mở, không cần ai duyệt. Đợt không có hạn thì cổng luôn mở (K1).
- **Nguồn:** D25 L5 / Q-25.2; `modules/lap-dat-van-chuyen.md` Q-LĐ1; TH K1, #1; BH2 mục 2 (460), dòng I.
- **A. Giữ như mã hiện nay.** Chặn khi đợt tới hạn chưa thu. Còn hở: dời hạn đợt là qua cổng; đợt không hạn không chặn.
- **B. Theo luật D13.** Không chặn theo tiền; chỉ cảnh báo đỏ và báo kế toán. Cổng chỉ xét QC, mặt bằng, an toàn.
- **C. Chặn theo tiền, đóng lỗ.** Đợt không hạn tính hạn = ngày giao. Dời hạn đợt đã tới hạn phải có lý do, báo kế toán, và tính như vượt cổng (ai được vượt: câu 3.2).
- **Đề xuất: C.** Pháp: cả ba đạt. Tình: không để công ty giao hàng rồi đòi tiền không được; khách biết trước điều kiện. Lý: ca 6, 19 cho thấy mất tiền thật. Lệ: phải sửa luật D13 TT2 luật 5 (đang là mặc định, anh đổi được).
- **Trong lúc chờ:** như A.

### 2.2 Ai ghi tiền khách trả, và tiền đã ghi có được xoá không?
- **Vì sao hỏi anh:** cách ghi sổ. Luật D13 TT2 luật 2 ([duyệt]): "điểm cọc = kế toán ghi phiếu thu". Hôm nay Sale ghi và xoá được.
  Ca 1: Sale ghi thay kế toán, không ai đối soát. Ca 9: khách nói đã chuyển, ghi thì mở cổng, không ghi thì mất dấu.
- **Nguồn:** KT Q-KT1, KT2, KT9; TH K3, #4; BH1 dòng D, H5; ca 1, 9, 10.
- **A. Giữ như nay.** Sale ghi; Sale xoá được (từ 461 nhật ký giữ đủ số tiền). Đội đánh giá xoá chứng từ tiền không đạt luật lưu chứng từ (KT, Đợt 0). **Không đề xuất.**
- **B. Sale ghi, kế toán xác nhận.** Khoản Sale ghi ở trạng thái "khách báo đã chuyển"; chưa tính vào cổng và cọc cho tới khi kế toán đánh dấu "khớp sao kê".
  Không ai xoá; sai thì kế toán hoặc giám đốc **đảo bút** có lý do.
- **C. Chỉ kế toán ghi.** Đúng chữ TT2; chậm khi kế toán vắng, Sale phải chờ.
- **Đề xuất: B.** Pháp: giữ chứng từ. Tình: Sale không phải chờ, kế toán không bị qua mặt. Lý: sửa đúng ca 1, 9. Lệ: khớp TT2 vì điểm cọc là lúc kế toán xác nhận.
- **Trong lúc chờ:** Sale ghi và xoá được; nhật ký giữ đủ số, ngày, hình thức (461).

### 2.3 Kế toán xem tiền của cả công ty, hay chỉ deal được giao như hôm nay?
- **Vì sao hỏi anh:** quyền xem tiền. Chưa có vai mẫu Kế toán. Kế toán vai Nhân viên không thấy deal của Sale, nên mọi ca có tiền đều kẹt ở kế toán (BH1 bài học 2).
- **Nguồn:** KT Q-KT2, Q-KT12, mục 3; TH #22; BH1 dòng D, H5; BH2 H5; ca 1, 3, 9, 10.
- **A. Giữ như nay.** Kế toán chỉ thấy deal mình được giao hoặc phụ trách.
- **B. Theo công ty.** Vai Kế toán thấy mọi khoản tiền của công ty mình: thu, hoá đơn, đợt, ghi đè cổng, đổi đơn vị. Thấy tên khách, MST; không thấy SĐT. Không sửa thẻ. Mỗi lần xem ghi nhật ký.
- **C. Như B, thêm hội sở** xem gộp tiền các công ty con (chỉ đọc).
- **Đề xuất: B ngay; C** khi có báo cáo gộp (Q-KT12).
  Pháp: không SĐT, có nhật ký. Tình: kế toán làm được việc của mình, Sale thôi ghi thay. Lý: mở đúng phần tiền, không mở thẻ.
- **Trong lúc chờ:** như A. Không có màn đọc dấu vết tiền cho kế toán.

### 2.4 Ai thấy giá vốn, chi phí và lãi gộp của dự án?
- **Vì sao hỏi anh:** quyền xem tiền, trong công ty và giữa công ty. Hai đặc tả nháp đang đề xuất ngược nhau:
  KT Q-KT3 muốn Sale **không** thấy giá vốn; TM Q-TM3 muốn Sale, PM thấy **tổng** chi phí mua.
  Ca 27: quản trị thấy lãi gộp "tạm tính" 95% (thật khoảng 37%), kế toán bên bán thấy trống.
- **Nguồn:** KT Q-KT3; TM Q-TM3, TM12; BH2 dòng H, J; TH #29; D13 TT2 luật 7, 8.
- **A. Giữ như nay.** Ai có "xem giá trị tiền" của deal là thấy lãi gộp; tổng mua chỉ người thu mua thấy; lãi gộp hiện cả khi thiếu giá vốn.
- **B. Tách quyền "xem giá vốn / lãi gộp".** Sale thấy doanh thu, đã thu, còn nợ. Quản lý Sale, giám đốc, kế toán thấy lãi gộp. Thiếu giá vốn thì ghi "chưa có giá vốn", không hiện số.
  Giữa công ty: bên bán chỉ thấy **giá đặt xưởng trọn gói** + phát sinh có bên chịu; sổ vật tư, công thợ là sổ riêng của xưởng.
- **C. Như B, nhưng Sale, PM thấy tổng chi phí mua và lãi gộp** dự án mình (không đơn giá từng dòng).
- **Đề xuất: B.** Pháp: đạt. Tình: Sale không mặc cả với khách dựa trên giá vốn. Lý: đúng TT2 luật 8 (xưởng chỉ thấy giá đặt xưởng, bên bán không thấy sổ trong xưởng). Lệ: TT2 luật 7 cho giá vốn chảy về deal, B giữ điều đó cho người có quyền.
- **Trong lúc chờ:** như A.

### 2.5 Tiền chi ra (chi phí, đền khách, trả nhà xe) có tách khỏi tiền thu thêm của khách không?
- **Vì sao hỏi anh:** cách ghi sổ. Hôm nay mọi khoản đi qua "phát sinh có phí" và sinh **hoá đơn bán**, kể cả tiền công ty phải trả ra.
  Ca 24, 26: tiền đền thành hoá đơn "chưa thu", sai chiều. Ca 28: một lần cẩu ghi 3 chỗ, chi phí tính gấp đôi. Ca 4, 5, 6, 7: phát sinh trên thẻ xưởng thành hoá đơn bán không ai nợ.
- **Nguồn:** BH1 dòng F; BH2 dòng B, F, J, M3, M4, mục 4 (bảng chi phí); TH #7; KT Đợt 2; KT Q-KT11.
- **A. Giữ như nay.** Một loại "phát sinh" cho cả thu và chi.
- **B. Tách hai chiều.** Phát sinh trên thẻ xưởng, đội lắp là **chi phí nội bộ** có ô "bên gây ra / bên chịu"; không sinh hoá đơn bán. Chỉ khoản "khách chịu" vào công nợ khách.
  Đền khách, hoàn tiền là khoản **chi** có người duyệt (xem 2.7). Giá vốn dòng hàng hoặc giá đặt xưởng, **một trong hai**, vào lãi gộp (không tính hai lần).
- **C. Như B, thêm ngay sổ phải trả giữa các công ty** (bên bán nợ xưởng, nợ đội lắp).
- **Đề xuất: B**, làm cùng sổ chi của Kế toán Đợt 2. C để sau khi có đặc tả Sản xuất v0.3 (giá đặt xưởng).
  Pháp: sổ đúng chiều. Tình: xưởng, đội lắp không phải gánh hoá đơn ảo. Lý: sửa ca 24–28.
- **Trong lúc chờ:** như A. Đội làm ngay phần cảnh báo ghi trùng phát sinh (BH2 5.1 #5).

### 2.6 Khách đổi hợp đồng nhiều lần: có "bản hiệu lực" và phụ lục không?
- **Vì sao hỏi anh:** cách ghi sổ và lời hứa với khách. Ca 11: hai bản báo giá cùng "chấp nhận", doanh thu 148 tr cho deal 78 tr. Ca 29: xưởng cầm hạng mục hợp đồng cũ, đóng tủ khách đã bỏ.
- **Nguồn:** BH2 dòng A, M1, M2, M8; BH1 dòng K; TH #6 (phương án b); D13 TT2 luật 2 (báo giá đã gửi không sửa, đổi là phiên bản mới).
- **A. Giữ như nay.** Sửa đè, huỷ rồi làm lại tay; mỗi lần chuyển sinh thêm đơn và hoá đơn.
- **B. Bản hiệu lực + phụ lục.** Chốt bản mới thì bản cũ thành "đã thay". Hoá đơn "Điều chỉnh" trỏ hoá đơn gốc; khoản đã thu chuyển sang hoá đơn mới; đợt thanh toán theo phụ lục. Xưởng nhận hạng mục của bản hiệu lực.
- **C. Chỉ làm hoá đơn Điều chỉnh** (phần nhỏ của B), chưa có phụ lục.
- **Đề xuất: B.** Pháp: không viết lại doanh thu. Tình: xưởng làm đúng thứ khách muốn. Lý: đúng TT2 luật 2.
- **Trong lúc chờ:** như A. Đội làm ngay phần cảnh báo "deal đã có bản chấp nhận khác" (BH2 5.1 #4).

### 2.7 Khách huỷ sau khi đã ký: quyết toán, hoàn tiền, và đóng deal bỏ dở thế nào?
- **Vì sao hỏi anh:** tiền, cách ghi sổ, thẻ ở công ty khác. Hôm nay deal đã thắng chỉ có đường **xoá**; không hoàn tiền được.
  Ca 2: xưởng làm nửa chừng, ba con số tiền lệch. Ca 10: khách cọc rồi im 30 ngày, sổ không đóng được. Ca 17, 26: không có đường hoàn tiền.
- **Nguồn:** BH1 dòng B, J, H2; BH2 dòng F; KT Q-KT15; TH #13.
- **A. Giữ như nay** (đã chặn xoá deal có tiền: việc làm ngay). Quyết toán làm ngoài hệ thống.
- **B. Nút "Huỷ hợp đồng" có quyết toán:** phần xưởng đã làm (%), vật tư đã mua, số giữ lại, số hoàn. Người duyệt khác người đề nghị.
  Hoàn tiền là khoản chi có người duyệt. "Đóng deal bỏ dở": giữ cọc, phần còn lại ghi "khách bỏ, không thu", hai người.
- **C. Như B, nhưng người duyệt là hội sở** (anh) thay vì giám đốc công ty bán.
- **Đề xuất: B, người duyệt = giám đốc công ty bán.** Pháp: có chứng từ hoàn tiền. Tình: khách được hoàn đúng, xưởng được trả phần đã làm. Lý: giống luật chiết khấu (giám đốc công ty con duyệt, TT2 luật 6).
- **Trong lúc chờ:** như A.

### 2.8 Hoá đơn: tách hoá đơn, tên công ty khác, hoá đơn điện tử
- **Vì sao hỏi anh:** thuế (hợp pháp) và cách ghi sổ. Ca 18: khách cần hoá đơn tên công ty khác, tách hai hoá đơn; đường vòng qua phát sinh làm **thuế = 0, khai thiếu 4 tr**.
- **Nguồn:** BH2 dòng E, M9; KT Q-KT7 (= Q-E3 docs/18); D25 C11; TH "còn lại" (chữ "Hoá đơn").
- **A. Giữ như nay.** Một đơn một hoá đơn, người mua = khách của deal. Không phát hành hoá đơn điện tử.
- **B. Hoá đơn nội bộ có người mua + MST riêng, tách được nhiều hoá đơn;** phát sinh mang thuế. QLCV-2 **không** phát hành hoá đơn điện tử; kế toán ghi tay số hoá đơn điện tử vào hoá đơn nội bộ.
  Đổi chữ "Hoá đơn" trên màn thành "Chứng từ bán hàng" để không nhầm hoá đơn thuế (tờ in đã ghi "chứng từ nội bộ").
- **C. Như B, và phát hành hoá đơn điện tử từ QLCV-2** (như MISA ở phần mềm cũ). Cần khoá dịch vụ ngoài, đổi biến môi trường: trình riêng.
- **Đề xuất: B.** Pháp: thuế đúng trên từng hoá đơn. Tình: khách lấy được hoá đơn đúng tên. Lý: hoá đơn điện tử đã có phần mềm riêng làm.
  Phương án giữ chữ "Hoá đơn" như cũ vẫn được nếu anh muốn.
- **Trong lúc chờ:** như A. Đội không tự làm đường vòng thuế.

### 2.9 Chưa có cọc thì có cho bàn giao sang xưởng không?
- **Vì sao hỏi anh:** mở thêm cổng tiền; xưởng thấy trạng thái cọc. Luật D13 TT2 luật 3 ([duyệt]): "không đẩy việc sang xưởng trước điểm cọc, trừ ngoại lệ có người chốt và lý do". Mã hôm nay không kiểm cọc.
  Ca 2, 9: xưởng đã làm mà khách chưa cọc.
- **Nguồn:** BH1 dòng H, 4.2; TH "còn lại" (cọc theo đơn hay theo hoá đơn).
- **A. Giữ như nay.** Bàn giao không kiểm cọc. Trái TT2 luật 3. **Không đề xuất.**
- **B. Chặn bàn giao khi đợt cọc chưa được kế toán xác nhận;** ngoại lệ do giám đốc công ty bán chốt, có lý do. Thẻ xưởng hiện "Cọc: đã xác nhận / chưa" (không số tiền). Cọc tính theo đơn hàng.
- **C. Chỉ cảnh báo đỏ + bắt lý do + báo kế toán**, không chặn.
- **Đề xuất: B.** Pháp: đạt. Tình: xưởng không làm không công. Lý: đúng TT2 luật 3. Nếu anh thấy B làm chậm đơn gấp thì chọn C.
- **Trong lúc chờ:** đội làm C (cảnh báo mềm, không đổi ai thấy gì; BH1 5.1 #2).

---

## Nhóm 3. Người phân xử và người duyệt

### 3.1 Xưởng, đội lắp, Sale cãi nhau "ai chịu khoản này": ai chốt?
- **Vì sao hỏi anh:** chọn người, đụng tiền và dữ liệu giữa công ty. Mọi ca cự lộn kết thúc bằng "người có quyền lớn hơn phân xử miệng" (BH1 bài học 3).
  Ca 4: khách chê màu, 3 tr không ai chốt. Ca 7: lắp thiếu hạng mục, ai chịu bị treo. Ca 21, 22, 24, 26, 28 lặp lại.
- **Nguồn:** BH1 dòng A, H1; BH2 H1, M12; TH #25; DM C-17, mục 3.1 thoả thuận 1; ca 4, 5, 6, 7, 9, 17, 21, 22, 24, 26, 28.
- Phần chung của B và C: mỗi khoản tranh cãi có trạng thái "đang tranh chấp", một chỗ ghi chung hai công ty cùng đọc. Bên bị ghi tên được báo và trả lời trong 48 giờ; quá hạn thì tự lên người phân xử. Chốt xong thì khoản tiền vào bên chịu.
- **A. Giữ như nay.** Không người chốt, không chỗ ghi chung; ai gõ trước thì "thắng".
- **B. Giám đốc công ty bán chốt mọi khoản.** Nhanh, một đầu mối; xưởng, đội lắp ở công ty khác không có tiếng nói ngang bằng.
- **C. [đề xuất của bốn vai] Theo phạm vi.** Hai bên cùng công ty: giám đốc công ty đó chốt. Hai bên khác công ty: hai giám đốc cùng chốt. Bế tắc, hoặc khoản trên ngưỡng (câu 3.7): anh chốt, hoặc quản trị hệ sinh thái được anh giao.
- **Đề xuất: C** (bốn vai thử đã thống nhất). Pháp: đạt. Tình: bên ở công ty khác có tiếng nói ngang bằng; bên bị ghi tên có quyền trả lời. Lý: khoản nhỏ chốt ngay ở công ty, khoản lớn mới lên anh. Lệ: hai giám đốc cùng chốt là "hai người", khớp nguyên tắc người duyệt khác người đề nghị (D13).
  Nếu anh muốn một đầu mối cho nhanh, chọn B.
- **Trong lúc chờ:** như A. Phân công phát sinh đã có ô "khối gây lỗi" nhưng không gắn tiền, không báo, không phản bác được.

### 3.2 Ai được cho xe chạy khi cổng giao hàng chưa qua (hoặc dời hạn đợt đã tới hạn)?
- **Vì sao hỏi anh:** đổi quyền giữa công ty, tiền. Hôm nay điều phối **bên lắp** tự ghi đè, chỉ cần lý do ≥ 10 ký tự; từ 460 có báo Sale, chưa báo kế toán. Ca 6: bên bán không biết cổng bị ghi đè.
  Câu này chỉ cần nếu anh chọn 2.1 A hoặc C.
- **Nguồn:** BH1 dòng E; TH C2/K17, #3, #5; BH2 dòng I; DM C-13, mục 3.1 thoả thuận 2.
- Phần chung của B và C: điều phối không tự ghi đè nữa, chỉ bấm "Xin mở cổng" có lý do. Hạn duyệt 2 giờ trước giờ lấy hàng; hết hạn thì xe không chạy. Dời hạn đợt đã tới hạn cũng qua người duyệt này.
  "Khách báo đã chuyển + ảnh ủy nhiệm chi" dùng làm căn cứ, tính là vượt cổng; kế toán xác nhận lại trong 1 ngày làm việc.
- **A. Giữ như nay.** Điều phối tự ghi đè; Sale tự dời hạn đợt.
- **B. [đề xuất của bốn vai] Kế toán bên bán duyệt trước; kế toán vắng thì Sale của deal duyệt, bắt lý do.** Tin gửi cả kế toán và Sale. Xe không phải chờ khi kế toán vắng.
- **C. Kế toán bên bán duyệt; kế toán vắng thì giám đốc công ty bán duyệt** (Sale không duyệt).
- **Đề xuất: B** (bốn vai thử đã thống nhất). Pháp: đạt. Tình: Sale là người gần khách nhất, thường có mặt sớm khi xe chạy. Lý: kế toán vẫn được báo và xác nhận lại trong 1 ngày. Lệ: người duyệt (kế toán hoặc Sale) khác người xin (điều phối).
  Rủi ro của B: Sale muốn giao cho xong đơn nên dễ duyệt. Nếu anh muốn Sale không bao giờ tự mở cổng tiền, chọn C.
- Người trực khi xe chạy ngoài giờ (6–7 giờ sáng): câu 3.5.
- **Trong lúc chờ:** như A; ghi đè báo Sale và ghi vào dòng thời gian deal (460).

### 3.3 Có biên bản giao nhận lúc bốc hàng lên xe không?
- **Vì sao hỏi anh:** gán trách nhiệm hàng giữa xưởng và đội lắp (hai công ty). Ca 5: hai đơn tráo hàng, không phân xử được. Ca 7: lắp thiếu hạng mục.
- **Nguồn:** BH1 dòng C, H3; TH #18; BH2 H3.
- **A. Giữ như nay.** Không biên bản; tranh cãi giải bằng điện thoại.
- **B. Biên bản chung xưởng + đội:** tick hạng mục + ảnh, hai bên ký nhận. Ghi thiếu, trầy trong 2 giờ. Chưa ký thì thẻ Lắp đặt không sang bước vận chuyển. Có nút "Tạo đơn làm lại".
- **C. Chỉ ảnh lúc bốc**, không ký.
- **Đề xuất: B.** Pháp: đạt. Tình: hai bên có bằng chứng, bớt cãi. Lý: là chứng cứ cho câu 3.1.
- **Trong lúc chờ:** như A. Lưu ý: Lắp đặt – Vận chuyển chưa bấm thử thật lần nào (dev không có công ty bật phần này).

### 3.4 Sale nghỉ hoặc vắng: ai nhận deal?
- **Vì sao hỏi anh:** người và quyền. Ca 3: Sale nghỉ đột ngột, 2 deal treo, không ai nhận lại bằng quyền của họ; đề nghị chỉ báo một người nên treo.
- **Nguồn:** BH1 dòng G, H4; TH "còn lại".
- **A. Giữ như nay.** Chỉ quản trị đổi phụ trách từng thẻ.
- **B. Mỗi Sale có người dự phòng** (đặt trong hồ sơ). Quản lý trực tiếp thấy deal chưa bàn giao của nhóm và chuyển hàng loạt khi có người nghỉ. Đề nghị chờ quá N giờ thì báo trưởng nhóm.
- **C. Trưởng nhóm tự động thấy mọi deal của nhóm**, không cần người dự phòng.
- **Đề xuất: B.** Pháp: đạt. Tình: khách không bị bỏ rơi. Lý: chỉ mở cho người dự phòng và quản lý trực tiếp, không mở cả nhóm.
- **Trong lúc chờ:** như A. Đội làm ngay phần báo trưởng nhóm khi đề nghị treo và màn "deal không người giữ" cho quản trị (BH1 5.1 #10).

### 3.5 Xe chạy sớm (6–7 giờ sáng), kế toán chưa làm: ai duyệt mở cổng?
- **Vì sao hỏi anh:** người và quyền tiền. Theo 3.2, hết hạn duyệt thì xe không chạy; xe lắp thường đi trước giờ làm của kế toán. Bốn vai chưa ai đưa phương án.
- **Nguồn:** DM C-13, mục 3.3 câu 1; ca 6.
- **A. Không có người trực.** Xin mở cổng phải được duyệt trong giờ làm việc hôm trước; bảng điều phối hiện nhãn "Chưa qua cổng" từ hôm trước để còn kịp xử lý.
- **B. Mỗi công ty bán đặt người trực theo tuần** (kế toán hoặc quản lý bán), nhận tin gấp ngoài giờ.
- **C. Ngoài giờ coi như kế toán vắng:** Sale của deal duyệt, có lý do (giống 3.2 B).
- **Đề xuất của đội: A.** Pháp: đạt. Tình: không bắt ai trực sáng sớm. Lý: lịch lấy hàng đã có từ hôm trước, nhãn báo sớm thì xử lý trong giờ được. Nếu anh chọn 3.2 B thì C là cách hiểu tự nhiên, anh có thể chọn C cho đồng bộ.
- **Trong lúc chờ:** điều phối tự ghi đè bất cứ giờ nào (như 3.2 A).

### 3.6 Ai nghiệm thu với khách sau khi lắp xong?
- **Vì sao hỏi anh:** nghiệm thu là mốc đưa đợt tiền cuối vào công nợ (D13 TT2 luật 5). Luật hiện nay ([mặc định 21/11]): đội trưởng lắp ghi "khách ký biên bản" kèm ảnh, không ai duyệt, đợt 2 vào công nợ ngay. Đặc tả Lắp đặt hỏi có giữ không (Q-LĐ3).
  Bốn vai đề xuất khác: Sale nghiệm thu. Ca 4: khách chê màu sau khi lắp. Ca 7: lắp thiếu hạng mục mà thẻ đã kết thúc. Ca 25: bảo hành.
- **Nguồn:** DM C-27, mục 3.1 thoả thuận 7, mục 3.3 câu 2; LĐ Q-LĐ3, luật L5; ERP 5.10; D25 L1.
- **A. Giữ luật hiện nay (Q-LĐ3).** Đội trưởng lắp ghi biên bản khách ký + ảnh tại nhà khách (điều phối ghi thay được), không ai duyệt, đợt 2 vào công nợ ngay.
- **B. [đề xuất của bốn vai] Đội báo "Lắp xong" (ít nhất 1 ảnh), Sale nghiệm thu với khách** (ngày, người ký, ảnh biên bản). Quá N ngày chưa nghiệm thu thì nhắc Sale, quá thêm thì báo quản lý bán (anh đặt N). Còn đơn làm lại hoặc sự cố mở thì không nghiệm thu, trừ "nghiệm thu một phần" có lý do. Khách chưa chịu nghiệm thu thì ghi lý do + ảnh.
- **Đề xuất: B.** Pháp: đạt. Tình: Sale là người hứa với khách, khách chê thì Sale nghe trực tiếp. Lý: đợt 2 chỉ vào công nợ khi khách đã thật sự nhận. Lệ: đổi mặc định D13 (anh đổi được).
  Hệ quả: đợt 2 vào công nợ chậm hơn vài ngày. Muốn thu nhanh, không thêm bước, chọn A.
- **Trong lúc chờ:** chưa có chỗ ghi nghiệm thu. Nhánh đang làm (495, chưa gộp) chỉ chặn mềm khi còn đơn làm lại hoặc sự cố mở.

### 3.7 Khoản tranh chấp, hoàn tiền, đền khách từ bao nhiêu tiền thì lên anh?
- **Vì sao hỏi anh:** luật tiền do anh phát hành. Bốn vai đều ghi "trên ngưỡng anh đặt", không ai đưa số. Ảnh hưởng 3.1 C (lên anh), 4.3 (phí khách ký tại chỗ), 2.7 (hoàn tiền).
  Phiếu đã có ngưỡng chi (Q-KT5) và ngưỡng đơn mua (Q-TM1); chưa có ngưỡng cho tranh chấp.
- **Nguồn:** DM mục 3.3 câu 6, C-06, C-17, C-19.
- **A. Không có ngưỡng.** Khoản nào cũng chốt ở giám đốc (một hoặc hai công ty); chỉ bế tắc mới lên anh.
- **B. Một ngưỡng tiền chung** cho tranh chấp, hoàn tiền, đền khách. Số mẫu 20 triệu một khoản, như H1 của Q-TM1 (anh điền). Trên ngưỡng thì lên anh.
- **C. Ngưỡng theo % giá trị deal** (vd. 5%, cùng mức luật chiết khấu).
- **Đề xuất: B,** anh điền số. Pháp: đạt. Tình: khoản nhỏ không phải chờ anh. Lý: một số dễ nhớ, dễ kiểm hơn %. Lệ: ngưỡng là luật tiền có phiên bản, anh đổi được về sau.
- **Trong lúc chờ:** chưa có ngưỡng; chưa có người phân xử nên chưa dùng tới.

---

## Nhóm 4. Giá cho khách

### 4.1 Sale tự giảm giá tới đâu thì cần người duyệt?
- **Vì sao hỏi anh:** giá cho khách thật (CLAUDE.md 2.8). Luật D13 TT2 luật 6 ([duyệt 21/11]): Sale tự cho tới 5%, vượt thì giám đốc công ty con duyệt. **Hệ thống chưa áp luật này.**
  Ca 30: Sale tự chuyển báo giá hết hạn thành đơn, giữ giá cũ khi vật tư +8%. Ca 29: chiết khấu 5% ở lần ký lại. Ca 17: giảm tiền vì trễ.
- **Nguồn:** BH2 dòng C, M10; TH "còn lại" (Sale tự giảm tiền); ERP 2.5.
- **A. Giữ như nay.** Sale tự quyết mọi kiểu giảm, không lý do, không dấu.
- **B. Áp luật 5% cho mọi kiểu giảm**: chiết khấu lúc ký, ký lại, giữ giá báo giá hết hạn, phát sinh giảm. Cộng dồn trên một deal. Vượt 5% thì giám đốc công ty con duyệt. Luôn ghi lý do.
- **C. Mọi giảm sau khi ký** đều cần duyệt, bất kể mức.
- **Đề xuất: B.** Pháp: đạt. Tình: Sale vẫn linh hoạt dưới 5%. Lý: dùng lại luật anh đã duyệt, không đặt luật mới. Lệ: cần anh xác nhận "cộng dồn" và "giữ giá hết hạn" tính là giảm.
- **Trong lúc chờ:** như A. Đội làm ngay: không lập báo giá hạn đã qua; chuyển báo giá quá hạn phải ghi lý do (BH2 5.1 #4).

### 4.2 Bảo hành: hạn bao lâu, miễn phí cho lỗi nào, ai chịu tiền?
- **Vì sao hỏi anh:** lời hứa với khách và tiền. Ca 25: bản lề hỏng sau 1 tuần, phải đi đường vòng 7 bước, mất ngày lắp gốc.
- **Nguồn:** BH2 dòng D, M6; D25 L6.
- **A. Giữ như nay.** Không có bảo hành; xử lý như đơn mới, dời ngày lắp.
- **B. Hạn bảo hành theo phân loại** (anh đặt số tháng). Có loại đơn "bảo hành" không tính tiền khách; ai chịu theo câu 3.1. Lần lắp bảo hành không ghi đè ngày lắp gốc.
- **Đề xuất: B,** anh đặt số tháng cho từng phân loại (tủ bếp, nhôm kính…).
- **Trong lúc chờ:** như A.

### 4.3 Phí phát sinh tại công trình (cẩu, gửi xe, khiêng bộ…): có bảng giá để khách ký tại chỗ không?
- **Vì sao hỏi anh:** giá cho khách thật (CLAUDE.md 2.8). Ca 28: phí cẩu tầng 15 không ai báo trước, "ai trả" chưa giải; một lần cẩu ghi 3 chỗ.
- **Nguồn:** DM C-19, mục 3.1 thoả thuận 8 và 9, mục 3.3 câu 4; BH2 ca 28.
- **A. Giữ như nay.** Không có bảng giá. Mọi phí tại công trình phải gọi Sale; Sale ghi phát sinh (nhánh đang làm 483 để phát sinh ở "chờ khách đồng ý").
- **B. [đề xuất của bốn vai] Công ty bán phát hành bảng giá phí** (cẩu theo tầng, gửi xe, khiêng bộ, chờ thang…), có phiên bản.
  Phí theo bảng và dưới ngưỡng (câu 3.7): khách ký tại chỗ trên thẻ Lắp đặt, vào phát sinh "khách đã đồng ý".
  Ngoài bảng hoặc trên ngưỡng: Sale trả lời trong 1 giờ khi xe chờ, 4 giờ khi không chờ. Khách không đồng ý thì bên bán chịu.
  Ai chịu khi thiếu thông tin: phiếu khảo sát thiếu ô thì bên bán; phiếu ghi đúng mà đội không chuẩn bị thì đội; khách khai sai thì khách.
- **Đề xuất: B;** anh duyệt bảng giá đầu tiên và ngưỡng (luật tiền anh phát hành). Pháp: khách ký trước khi tính tiền. Tình: xe không phải chờ lâu, khách biết giá trước. Lý: phiếu khảo sát có ô tầng, thang, cẩu, chỗ đỗ nên ít bất ngờ.
- **Trong lúc chờ:** như A.

---

## Nhóm 5. Phần mới: Kế toán, Thu mua – Kho, Chấm công, Lắp đặt – Vận chuyển

Bốn đặc tả nháp đều chờ anh duyệt trước khi viết code (CLAUDE.md 2.1). Câu lớn có đủ phương án; câu nhỏ để ở bảng, anh trả "theo đề xuất" là được.

### 5.1 Duyệt đặc tả Tài chính – Kế toán (`modules/tai-chinh-ke-toan.md`)?
- **A. Chưa duyệt.** Chỉ làm Đợt 0: đổi "xoá khoản thu" thành "đảo bút", chặn sửa, xoá chứng từ tiền. Đội coi đây là vá cho đúng luật lưu chứng từ, không chờ duyệt (KT 8.3).
- **B. Duyệt Đợt 0 + Đợt 1** (nhìn được tiền: vai Kế toán, quỹ, phải thu theo tuổi nợ, lãi gộp, xuất tệp cho phần mềm thuế).
- **C. Duyệt cả ba đợt** (thêm sổ chi, đối soát sao kê, chốt kỳ).
- **Đề xuất: B.** Đợt 2 cần câu 2.5 và Sản xuất v0.3 trước. **Trong lúc chờ:** chỉ Đợt 0.

Câu nhỏ (KT mục 10; Q-KT1, 2, 3, 7, 11, 12, 15 đã đưa vào 2.2, 2.3, 2.4, 2.8, 2.5, 2.7):

| Mã | Câu hỏi | Đề xuất | Giữ như nay / mặc định trong lúc chờ |
|---|---|---|---|
| Q-KT4 | Hạn trả đợt 2 sau nghiệm thu bao nhiêu ngày? Nhắc nội bộ lúc nào? Có tính lãi trả chậm? | Hạn = nghiệm thu + N ngày (anh đặt N). Nhắc Sale, kế toán khi quá 3, 7, 15 ngày. Không tính lãi. AI chỉ soạn nháp nhắc khách | Không có hạn, không nhắc đợt quá hạn (ca 10) |
| Q-KT5 | Chi bao nhiêu thì cần người duyệt, ai duyệt? | Dưới ngưỡng kế toán tự ghi; trên ngưỡng giám đốc công ty con, khác người đề nghị. Anh đặt ngưỡng | Chưa có sổ chi |
| Q-KT6 | Sao kê ngân hàng: tải tệp lên hay nối API ngân hàng? | Tải tệp trước. API là đổi môi trường, trình riêng | Không đối soát |
| Q-KT8 | Công ty dùng phần mềm kế toán thuế nào, nhận tệp gì? | Xuất CSV / Excel theo mẫu của phần mềm đó; cần một tệp mẫu | Không xuất |
| Q-KT9 | Ai chốt kỳ tháng, trước ngày nào? Mở lại cần ai? | Kế toán chốt trước ngày 10 tháng sau; mở lại cần giám đốc công ty, có lý do | Không chốt kỳ |
| Q-KT10 | Lương vào sổ chi thế nào? | Một dòng tổng mỗi kỳ đã chốt, không tên từng người | Lương tách riêng |
| Q-KT13 | Số dư đầu kỳ và công nợ cũ ở phần mềm cũ: nhập tay hay chuyển dữ liệu? | Nhập tay số dư quỹ; công nợ cũ ở lại phần mềm cũ tới khi có kế hoạch chuyển riêng | Chưa nhập |
| Q-KT14 | Giữ chứng từ tiền bao lâu? | Kế toán xác nhận mốc (5 hoặc 10 năm tuỳ loại) | Không có nút xoá |

### 5.2 Duyệt đặc tả Thu mua – Kho (`modules/thu-mua-kho.md`)?
- **A. Chưa duyệt.** Giữ như nay: một người tự lập, tự gửi đơn mua, không giới hạn tiền (H9). Đội làm Đợt 0 (vá lỗi không đổi tiền).
- **B. Duyệt Đợt 1** (hạn mức duyệt đơn, so sánh báo giá, đơn đã gửi không sửa, đóng đơn thiếu) cùng các ngưỡng dưới đây.
- **Đề xuất: B.** Ca 16, 20, 22, 23: thu mua khép kín, xưởng không thấy đơn mua, huỷ đơn làm yêu cầu bị mua lại.
- **Thêm (BH2 dòng G):** giao quyền thu mua cho một vai thật (vai mẫu Mua hàng) thay vì người tạo yêu cầu. **Đề xuất:** có. **Trong lúc chờ:** tin đặt mua, hàng về gửi người tạo yêu cầu.

| Mã | Câu hỏi | Đề xuất | Mặc định trong lúc chờ |
|---|---|---|---|
| Q-TM1 | Hạn mức duyệt đơn mua H1 (tự gửi), H2 (lên giám đốc)? Ai duyệt mức giữa? | Số mẫu H1 = 20 tr, H2 = 100 tr (anh điền). Mức giữa: quản lý mua hàng hoặc kế toán trưởng, khác người lập | Đội đề xuất: mọi đơn cần người thứ hai. Hôm nay: không ai duyệt |
| Q-TM2 | Đơn từ bao nhiêu thì bắt buộc ≥ 2 báo giá? | Từ H1 | Không bắt buộc |
| Q-TM4 | Hàng mua riêng cho một dự án khi về: vào kho rồi xuất tay, hay xuất thẳng cho thẻ Sản xuất? | Xuất thẳng trong cùng lần nhận hàng | Vào kho |
| Q-TM5 | Giá vốn dự án tính theo số đặt hay số đã nhận? | Số đã nhận, trừ trả hàng; đơn chưa về hiện riêng "đã cam kết" | Theo số đặt (đơn nhận thiếu vẫn tính đủ) |
| Q-TM6 | Kiểm kê chênh bao nhiêu thì cần người thứ hai? | Số mẫu 5 tr (anh điền) | Thủ kho tự chỉnh từng mặt hàng |
| Q-TM7 | Ghi nợ nhà cung cấp lúc nhận hàng hay lúc có hoá đơn NCC? | Lúc nhận hàng; hoá đơn về thì kế toán đối chiếu | Chưa có sổ phải trả |
| Q-TM8 | Giá vốn kho: bình quân di động hay nhập trước xuất trước? | Giữ bình quân di động (đang chạy) | Bình quân di động |
| Q-TM9 | Trả hàng NCC có cần người duyệt? | Không; người mua lập, thủ kho xuất, có nhật ký | Chưa có trả hàng |
| Q-TM10 | Có cần danh mục thương hiệu? | Chưa cần | Ghi trong tên hàng |

**5.2a Thiết bị (bếp từ, máy hút mùi…) có cho nhà cung cấp giao thẳng tới công trình không? Ai ký nhận?**
- **Vì sao hỏi anh:** tiền và trách nhiệm hàng. Ca 16: thiết bị về xưởng rồi bốc lần nữa, không ai theo dõi. Nếu đội lắp ký nhận hàng của nhà cung cấp thì đội chịu khi thiếu, dù đội không kiểm.
- **Nguồn:** DM C-35, mục 3.3 câu 5; BH2 M7; ca 16, 23.
- **A. Giữ như nay.** Thiết bị về xưởng hoặc kho, rồi đi cùng xe hàng.
- **B. [đề xuất của bốn vai] Cho giao thẳng công trình;** người mua hàng hoặc khách ký nhận với nhà cung cấp, đội lắp không ký. Hàng ghi vào dự án như hàng mua riêng (Q-TM4).
- **Đề xuất: B.** Pháp: phiếu nhận có người ký. Tình: đội lắp không gánh hàng mình không kiểm. Lý: bớt một lần bốc xếp.
- **Trong lúc chờ:** như A; thu mua chưa có kiểu "giao thẳng".

### 5.3 Duyệt đặc tả Chấm công (`modules/cham-cong.md`)?
- **A. Chưa duyệt.** Giữ như nay: không có chấm công.
- **B. Duyệt Đợt 1** (nút vào ca / ra ca, bảng công tháng, đơn sửa công) cùng các câu dưới.
- **Đề xuất: B, sau khi anh trả lời 5.3a, 5.3b và chia vùng (7.6).** **Trong lúc chờ:** không viết code chấm công.

**5.3a Có thu vị trí khi nhân viên chấm công ngoài văn phòng không?**
- **Vì sao hỏi anh:** hợp pháp. NĐ 13/2023 xếp vị trí cá nhân là dữ liệu nhạy cảm, phải báo và có đồng ý (CC Q-CC1).
- **A. Giữ như cũ:** không dùng vị trí; chỉ mạng văn phòng + đơn sửa công.
- **B. Hỏi vị trí đúng lúc bấm;** máy chủ chỉ giữ "trong / ngoài bán kính" + khoảng cách làm tròn 50 m, **không** giữ toạ độ; nhân viên ký đồng ý một lần.
- **Đề xuất: B.** Pháp: có đồng ý, giữ tối thiểu. Tình: đội lắp, Sale đi ngoài vẫn chấm được. Nếu anh chưa muốn đụng vị trí thì A vẫn chạy được.
- **Trong lúc chờ:** không thu gì.

**5.3b Đi muộn, về sớm có trừ tiền không?**
- **Vì sao hỏi anh:** hợp pháp và tiền lương. Điều 127 BLLĐ 2019 cấm phạt tiền, cắt lương thay kỷ luật (CC Q-CC3).
- **A. Không trừ tiền.** Chỉ đếm, hiện trên bảng công, báo quản lý.
- **B. Chỉ không trả đúng số phút thực vắng** (quy ra giờ công), không làm tròn bất lợi cho người làm.
- **C. Trừ cố định** (vd. muộn 30 phút trừ nửa công). **Không đạt hợp pháp, đội không đề xuất.**
- **Đề xuất: A.** Pháp: an toàn nhất. Tình: không tạo cảm giác bị phạt. B cũng hợp pháp nếu anh muốn công bằng theo giờ.
- **Trong lúc chờ:** không có chấm công nên không trừ gì.

| Mã | Câu hỏi | Đề xuất |
|---|---|---|
| Q-CC2 | Ảnh chấm ở công trình: ai xem, giữ bao lâu? | Người trong ảnh, người duyệt, nhân sự; giữ 3 tháng sau chốt kỳ rồi xoá tự động (xoá là việc luôn trình anh: anh phát hành lịch xoá một lần) |
| Q-CC4 | Ai duyệt đơn sửa công, tăng ca? | Người duyệt đơn nghỉ hiện nay; tăng ca của quản lý thì cấp trên duyệt |
| Q-CC5 | Ai chốt kỳ công, hạn xác nhận? | Nhân sự chốt; nhân viên gửi đơn sửa tới ngày 3 tháng sau |
| Q-CC6 | Dùng cách chấm nào? Có máy chấm thật không, hãng gì? | Văn phòng: mạng văn phòng; đội lắp: ảnh công trình; xưởng: máy chấm nếu đã có |
| Q-CC7 | Tăng ca đăng ký trước hay duyệt bù? Trần 200 hay 300 giờ/năm? | Đăng ký trước, duyệt bù trong 2 ngày; trần 200 giờ trừ khi anh xác nhận ngành được 300 |
| Q-CC9 | Đội lắp nhiều ngày ở công trình: công theo lịch lắp hay theo ảnh từng ngày? | Theo ảnh từng ngày hoặc đội trưởng xác nhận |

### 5.4 Sản xuất v0.3
Anh đã duyệt: chưa xây thêm Sản xuất khi chưa duyệt v0.3 (CLAUDE.md 2.1). **Chưa có bản v0.3 để anh đọc** (D25 Q-25.5).
Nhiều câu ở trên chờ nó: giá đặt xưởng (2.4, 2.5, Q-KT11), sổ phải trả xưởng (2.5 C). Không cần anh trả lời ở phiếu này; đội sẽ trình bản v0.3 riêng.

### 5.5 Duyệt đặc tả Lắp đặt – Vận chuyển (`modules/lap-dat-van-chuyen.md`)?
Đặc tả ghi: Đợt 0 chỉ vá cho đúng luật đã có nên làm ngay; từ Đợt 1 phải chờ anh duyệt.
- **A. Chưa duyệt.** Chỉ làm Đợt 0.
- **B. Duyệt Đợt 1** cùng các câu dưới.
- **Đề xuất: B, sau khi anh trả lời 2.1, 3.3 và 3.6** (ba câu này đổi cổng giao, biên bản, nghiệm thu của phần lắp). Lưu ý: phần Lắp đặt chưa bấm thử thật lần nào.
- **Trong lúc chờ:** chỉ Đợt 0.

Câu nhỏ (LĐ mục 9; Q-LĐ1 đã gộp vào 2.1, Q-LĐ3 vào 3.6):

| Mã | Câu hỏi | Đề xuất | Giữ như nay / mặc định trong lúc chờ |
|---|---|---|---|
| Q-LĐ2 | Đội trưởng lắp là một vai mới, hay một dấu "trưởng đội" trong danh sách đội? | Dấu "trưởng đội" trong danh sách đội (ít vai, đổi người dễ) | Chưa có đội trưởng; chỉ có vai "Đội lắp đặt" |
| Q-LĐ4 | Đơn vị vận chuyển, lắp thuê ngoài có tài khoản trong phần mềm không, hay chỉ ghi tên? | Chỉ ghi tên; điều phối nội bộ ghi thay (như "công ty lắp ngoài" ở phần mềm cũ). Không mở kênh ra ngoài (nối 7.2) | Chưa có đơn vị ngoài |
| Q-LĐ5 | Có cần "xác nhận hai bên" (xưởng + vận chuyển) như phần mềm cũ, hay bấm "Tiếp nhận" là đủ? | "Tiếp nhận" là đủ; bỏ mốc "tới nơi". Nếu anh chọn 3.3 B thì biên bản bốc xe thay cho xác nhận hai bên | "Tiếp nhận" |
| Q-LĐ6 | Có giữ các cột "Vận chuyển / Lắp đặt / Hoá đơn" ở bảng CRM như phần mềm cũ không? | Không: deal sang Khách khi thắng, theo dõi bằng hành trình. Giữ như cũ vẫn chọn được nếu anh quen cách cũ | Không có các cột đó |

---

## Nhóm 6. Hạn gốc

### 6.1 Hạn hứa với khách được "đóng băng" từ lúc nào?
- **Vì sao hỏi anh:** luật D13 TT4 ([duyệt]) bắt có hạn gốc không sửa được, nhưng chưa nói rõ chụp lúc nào; câu Q-25.1 chờ anh. Chưa có hạn gốc thì không đo được "giữ lời với khách".
  Đã chốt, không hỏi lại: PM tự gia hạn, ghi bên gây trễ + lý do [duyệt 21/11].
- **Nguồn:** D25 C4, Q-25.1; ERP 3.3, 3.4; D13 TT4.
- **A. Lúc kế toán xác nhận cọc** (= "mở dự án" theo D13 TT2 luật 5).
- **B. Lúc thắng deal / ký hợp đồng.**
- **C. Lúc bàn giao sang xưởng** (khi đã có ngày lắp theo lịch lùi).
- **Đề xuất: A.** Pháp: đạt. Tình: hứa với khách tính từ lúc khách đã cam kết bằng tiền. Lý: khớp TT2 (cọc mở dự án) và câu 2.2. Lệ: đúng chữ TT4 luật 1.
  Không có phương án "giữ như nay" vì không lưu hạn gốc là trái TT4.
- **Trong lúc chờ:** không lưu hạn gốc. Dời hạn ở chi tiết thẻ bắt lý do + bên gây trễ; kéo thẻ và sửa hàng loạt vẫn dời không lý do. Bắt lý do ở mọi đường là việc đội tự làm được, không chờ anh (ERP 3.4).

### 6.2 Hạn gốc khi khách ký phụ lục đổi hợp đồng, hoặc lắp nhiều lần
- **Vì sao hỏi anh:** đổi mô hình lời hứa và tiền. Ca 14: lắp bếp trước, phòng khách sau 1 tháng, không lên lịch được đợt 2. Ca 23, 25: một ô ngày lắp cho nhiều lần giao.
- **Nguồn:** BH2 dòng D, M2, M5; D13 TT4.
- **A. Một hạn gốc cho cả deal, không bao giờ đổi.** Khách đổi thì ghi trễ, bên gây trễ = khách.
- **B. Mỗi lần lắp một hạn gốc;** deal giữ danh sách lần lắp; mỗi đợt thanh toán gắn một lần lắp. Phụ lục thêm hạng mục mới thì lần lắp mới có hạn gốc riêng; hạn gốc cũ không đổi.
- **Đề xuất: B.** Pháp: đạt. Tình: không bắt khách "trễ" vì chính họ muốn lắp hai đợt. Lý: hạn gốc cũ vẫn bất biến, đúng TT4.
- **Trong lúc chờ:** deal có một ô ngày lắp. Bản sửa 475 gỡ ngõ cụt khi đặt lịch lắp lần 2, nhưng ngày lắp vẫn ghi đè lên nhau.

### 6.3 Bên gây trễ có tách "nội bộ" thành xưởng / Sale / đội lắp không?
- **Vì sao hỏi anh:** sửa luật D13 TT4 luật 2 ([duyệt 21/11]: khách / nội bộ / bên thứ ba). Ca 17, 21, 22, 26: "nội bộ" gộp ba bên nên không làm bằng chứng đòi được ai.
- **Nguồn:** BH2 M12, mục 2 (465); TH K8.
- **A. Giữ như nay:** khách / nội bộ / bên thứ ba.
- **B. Khách / bên bán (Sale) / xưởng / đội lắp / bên thứ ba.**
- **Đề xuất: B.** Tình: không đổ chung cho "nội bộ". Lý: là đầu vào cho 3.1 và KPI 6.4.
- **Trong lúc chờ:** như A.

### 6.4 KPI hai số (công ty đếm thô; người làm trừ phần chờ khách, bên thứ ba)
- **Vì sao hỏi anh:** D13 TT4 luật 6 và D25 Q-25.4: chờ anh. Anh chưa quyết thì KPI này chưa tính, chưa gắn lương thưởng.
- **A. Giữ như nay:** chưa tính.
- **B. Tính hai số, chỉ hiện để xem**, chưa gắn lương thưởng trong 3 tháng đầu.
- **Đề xuất: B,** sau khi có 6.1 và 6.3. **Trong lúc chờ:** chưa tính.

### 6.5 Sale dời lịch sát ngày làm xưởng không kịp: xưởng có được hỏi trước không?
- **Vì sao hỏi anh:** đổi ai quyết ngày. Luật D13 TT4 luật 3 ([mặc định 22/11]): trước khi xưởng giao hàng, chỉ PM (Sale) đổi ngày lắp.
  Ca 4, 8, 22; TH C5: Sale kéo ngày lắp sớm hơn ngày xưởng xong, lưu được, xưởng có thể không biết.
- **Nguồn:** DM C-31, mục 3.1 thoả thuận 6, mục 3.3 câu 3; TH C5, #14, #15, #16.
- **A. Giữ như nay.** Sale đổi ngay. Xem trước báo đỏ khi sớm hơn ngày xưởng xong (466); xưởng gia hạn qua ngày lắp thì báo Sale (467); đổi lịch lấy hàng bắt lý do, báo cả đội (470).
- **B. [đề xuất của bốn vai] Ba trường hợp thành đề nghị cho quản đốc:** ngày lắp mới sớm hơn ngày xưởng xong; xưởng gia hạn qua ngày lắp; đổi lịch lấy hàng trong vòng 1 ngày trước ngày lấy.
  Xưởng trả lời trong 4 giờ làm việc (ngày lắp) hoặc 2 giờ (lịch lấy hàng). Quá hạn: ngày lắp thì Sale quyết và ghi "xưởng không trả lời"; lịch lấy hàng thì giữ lịch cũ.
  Ngoại lệ: "khách hoãn" đã được Sale xác nhận thì đổi ngay, xưởng được báo.
- **Đề xuất: B.** Pháp: đạt. Tình: xưởng không bị ép ngày làm không kịp. Lý: Sale vẫn chốt khi xưởng im lặng. Lệ: giữ luật TT4 (PM quyết ngày), chỉ thêm bước hỏi xưởng.
- **Trong lúc chờ:** như A.

---

## Nhóm 7. Còn lại

### 7.1 Trợ lý AI và kết nối Claude có được đọc số tiền không?
- **Nguồn:** D25 M4 / Q-25.3; KT mục 4 (Q-E5 docs/18). **Vì sao hỏi anh:** quyền xem tiền.
- **A. Giữ như nay: cấm.** AI chỉ dẫn tới trang tiền.
- **B. Người đã có quyền xem tiền được hỏi qua AI;** cùng luật quyền như web, có test chéo công ty và test "không thấy hơn web".
- **Đề xuất: A** tới khi xong 2.3 và 2.4. **Trong lúc chờ:** A.

### 7.2 Mở kênh cho người ngoài: cổng khách, link chia sẻ tệp, nhắc khách qua Zalo, đội lắp thuê ngoài
- **Nguồn:** ERP 6.6, 6.7, 4.8; D25 C9. **Vì sao hỏi anh:** kênh đưa dữ liệu ra ngoài (phải có test chéo công ty); gửi tin cho khách luôn trình anh (CLAUDE.md 2.8).
- **A. Giữ như nay: chưa mở kênh nào.**
- **B. Mở từng kênh,** mỗi kênh một phiếu riêng.
- **Đề xuất: A** (đều là việc để sau). **Trong lúc chờ:** A. Không gửi tin nào cho khách.

### 7.3 Sale có khôi phục được thẻ mình lỡ xoá không?
- **Nguồn:** TH #24; D25 C1. **Vì sao hỏi anh:** quyền khôi phục.
- **A. Giữ như nay:** chỉ quản trị khôi phục.
- **B. Sale xem và khôi phục thẻ chính mình xoá trong 30 ngày.**
- **Đề xuất: B.** Tình: sửa sai không phải nhờ người. **Trong lúc chờ:** A.

### 7.4 Trợ lý AI (docs/07 Q1–Q5, D25 mục 8)

| Mã | Câu hỏi | Mặc định trong lúc chờ |
|---|---|---|
| Q1 | Khoá API và ngân sách tháng cho AI | Chưa chạy bộ kiểm bằng mô hình thật |
| Q2 | AI được **ghi** những việc nào (luôn qua người bấm xác nhận) | AI chỉ đọc, chỉ đề xuất |
| Q3 | Có gửi ảnh có dữ liệu khách (bản vẽ, tin Zalo) lên AI không | Không gửi |
| Q4 | Tóm tắt định kỳ gửi ai, khi nào | Không gửi |
| Q5 | Cấu hình lưu dữ liệu phía nhà cung cấp AI (NĐ 13) | Chưa cấu hình |

### 7.5 Có bắt buộc lịch khảo sát trước khi chuyển lead thành deal không?
- **Nguồn:** D13 TT2 luật 4: "anh hỏi lại 21/11, đang giữ, chờ anh quyết". **Trong lúc chờ:** vẫn bắt buộc.

### 7.6 Các ô [CHỜ ANH CHỐT] trong CLAUDE.md
Không thuộc các báo cáo thử vai, nhưng đang chặn việc: CSDL thử riêng cho QLCV-2 hay dùng chung với phần mềm cũ (2.8);
chia màn giữa đội AI và lập trình viên của repo, người duyệt giao diện, vai một thành viên khác ở repo này (2.9).
Thêm CC Q-CC8: ai viết phần Chấm công (nhân sự, lương là vùng đội AI; yêu cầu đến từ lập trình viên của repo). **Đề xuất:** anh chia vùng trước khi viết code.

**Câu của đặc tả Lắp đặt:** Q-LĐ1 gộp vào 2.1, Q-LĐ3 vào 3.6, Q-LĐ2, 4, 5, 6 ở 5.5.

---

## Lời anh trả lời

**Lời duyệt phải là lời anh nói trực tiếp** cho đúng câu đó (CLAUDE.md 2.7, [duyệt 17/11]).
Tin chuyển qua phiên khác, bình luận PR hay ghi chú trong tài liệu chỉ để phối hợp, không phải lời duyệt.
"Duyệt mặc định" chỉ phủ phương án **Đề xuất** ghi trong phiếu bản 04/12/2026 sửa lần 2; phiếu sửa sau bản này thì hỏi lại.
Duyệt hướng không phải duyệt chạy thật: migration trên CSDL thật, đổi biến môi trường, gửi tin khách vẫn trình riêng (CLAUDE.md 2.8).

Ngày anh trả lời: ____________ · Anh trả lời qua: ____________

| Câu | Anh chọn (A / B / C / bàn) | Ghi thêm của anh |
|---|---|---|
| 1.1 | | |
| 1.2 | | |
| 1.3 | | |
| 1.4 | | |
| 1.5 | | |
| 2.1 | | |
| 2.2 | | |
| 2.3 | | |
| 2.4 | | |
| 2.5 | | |
| 2.6 | | |
| 2.7 | | |
| 2.8 | | |
| 2.9 | | |
| 3.1 | | |
| 3.2 | | |
| 3.3 | | |
| 3.4 | | |
| 3.5 | | |
| 3.6 | | |
| 3.7 (số tiền) | | |
| 4.1 | | |
| 4.2 | | |
| 4.3 | | |
| 5.1 (+ bảng Q-KT) | | |
| 5.2, 5.2a (+ bảng Q-TM) | | |
| 5.3, 5.3a, 5.3b (+ bảng Q-CC) | | |
| 5.5 (+ bảng Q-LĐ) | | |
| 6.1 | | |
| 6.2 | | |
| 6.3 | | |
| 6.4 | | |
| 6.5 | | |
| 7.1 – 7.6 | | |
