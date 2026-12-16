# Vòng 8: báo cáo tổng hợp

PM lập 08/12/2026, gom từ `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md` và `ghi-chu-pm.md` cùng thư mục.
Yêu cầu của người dùng (pkmax-bit): 5 phiên (PM + 4 vai) tương tác với nhau qua trao đổi của dự án, để kiểm giao diện và chức năng có kết hợp đúng không,
sau 540–544 và đổi đường dẫn sang tiếng Anh (`ba4226c`).

**Câu hỏi chính:** chỉ dùng tab Bình luận của thẻ, @nhắc tên và chuông, năm vai có phối hợp xong 16 tình huống không?

**Trả lời ngắn:**
- **Được giữa Sale, Kế toán, PM**, và giữa Đội lắp với Sale.
- **Không được giữa Xưởng và Đội lắp**, cả hai chiều.
- **Không được trên deal** với Xưởng và Đội lắp.
- Mọi đường đi được đều phải tự thêm người vào thẻ trước.
- Bình luận thay được việc gọi nhau, nhưng không thay được chỗ hệ thống thiếu: tiền cho kế toán, lần lắp 2.

## 1. Cách làm và giới hạn

- 16 tình huống của vòng 7 (S1–S4, X1–X4, L1–L4, K1–K4). Tất cả **bấm thật** trên dev, mỗi vai một địa chỉ `<vai>.localhost:5174`, Chrome "Browser 1".
- Thẻ dùng: deal **#305**, SX **#23 / #26 / #28 / #29**, LĐ **#1**; deal **#368** (S3, K4), **#369** (K3). Thẻ mới của vòng: SX **#30** (L2), SX **#31** (X3).
- Mọi trao đổi giữa vai đi qua Bình luận. SendMessage chỉ để đánh thức, đúng một câu.
- Giới hạn:
  - Phiên **Xưởng và Kế toán không khởi động được** lần đầu (lỗi máy EPERM). Phiên chính tạo lại, hai vai vào muộn ~15 phút (09:43–09:44). Tin @nhắc gửi họ trước đó vẫn nằm chờ, không mất.
  - **Sale và Đội lắp chạy trước bình luận mở đầu của PM.** Thứ tự "PM mở đầu → vai làm" không giữ được.
  - **Máy chủ dev quá tải** từ ~09:52, nặng từ ~10:13 (mục 9).
  - Phiên tự động **không chọn được tệp**: K4 (chốt #368 bắt ảnh) và sự cố mức Ảnh hưởng / Thiếu hàng (bắt ảnh) cần người dùng.
  - **Luật tự đăng nhập lại** (HUONG-DAN, `TAI-KHOAN-THU.local.md`): PM và Đội lắp **không làm theo**. Luật an toàn của phiên chỉ cho nhập mật khẩu thử khi người dùng nói trực tiếp trong khung chat. Trong vòng không ai bị đá ra.

## 2. Kết quả từng tình huống

| # | Tình huống | Kết cục | Mức cao nhất |
|---|---|---|---|
| S1 | Khách đã cọc xin thêm tủ trên (#305) | Phần Sale tự giải. Xưởng nhận qua PM nhắc ở SX #23, làm chung đợt, xong 17/12 (sau X2: 16/12). Ô tiền vẫn ở quản trị | **chặn việc** (kênh deal) |
| S2 | Khách đòi ngày lắp chắc chắn (#305) | Sale báo khách: lần 1 ngày 18/12, lần 2 ngày 22/12. **Ngày lần 2 chỉ nằm trong bình luận**, không trên lịch nào | **chặn việc** (cùng gốc L4) |
| S3 | Sale báo giá thiếu hạng mục (#368) | Tự giải. Kế toán nhận việc đúng chỗ ở "Của tôi", không lập được hoá đơn bù. Ai chịu tiền: TRÌNH | gây phiền |
| S4 | Sale ghi sai địa chỉ lắp (#305) | **Tự giải, đạt.** Lý do bắt buộc, nút Lưu mờ khi thiếu lý do. Đội lắp có chuông, lịch đổi theo | nhỏ |
| X1 | Khách đổi màu cánh | Gộp vào S1. Ô xưởng có lời ghi của Sale, đổi trạng thái được; không nối được đơn với phát sinh | gây phiền |
| X2 | Khách giục lấy hàng sớm 3 ngày (SX #23) | **Tự giải đúng đường "xưởng xin, Sale duyệt"** (18/12). Nhưng **LĐ #1 không đổi theo, đội không được báo**; đội tự xin dời, Sale duyệt, LĐ #1 vẫn 19/12 | **chặn việc** (G5) |
| X3 | Xưởng cắt sai 2 tấm (SX #23 → #31) | Tự giải: sự cố có gia hạn, tự mở ô cho Sale, đơn làm lại #31. Không nối đơn với sự cố; #31 chép 2,4 md thay vì 2 tấm | gây phiền |
| X4 | Xưởng quên tiếp nhận 2 ngày | Dựng một phần. Không thấy nhắc "chờ tiếp nhận" tới quản đốc (thẻ chờ 4 ngày) | gây phiền |
| L1 | Khách vắng nhà lần 2 (LĐ #1) | Tự giải, nhờ Sale qua bình luận (Sale dời ngày deal). Hộp Giao không thành vẫn so ngày lắp của deal | gây phiền |
| L2 | Cánh số 2 trầy (LĐ #1 → SX #30) | Xưởng nhận nhờ tích "Cần xưởng" (tin máy), tạo #30 có hạng mục. **Bình luận / @ / "Thêm ô Xưởng" không tới xưởng** | **chặn việc** |
| L3 | Khoan hỏng ống nước (LĐ #1) | Sale biết, báo khách nhờ "Thêm ô Sale – báo khách" + @. Mức sự cố vẫn sai (bắt ảnh). **Không có chỗ ghi chi phí công ty chịu** | gây phiền, TRÌNH |
| L4 | Giao 2 đơn cùng giờ, đổi đội | Không dựng được (một thẻ LĐ, vai Đội lắp không đổi được đội). **Lần lắp 2 không xếp được** | **chặn việc** |
| K1 | Khách chuyển thiếu 2 tr (#305) | **Sale làm thay**: ghi 32,16 tr đợt "Còn lại", còn nợ đợt 2 tr. Kế toán không thấy tiền | **chặn việc**, TRÌNH |
| K2 | Khách bớt sau phát sinh, đòi hoá đơn đúng số | Sale ghi "Giảm tiền" 1 tr → HD-00049. Số cuối nằm ở hai chứng từ. **Đảo cả phát sinh: mọi ô S1 đóng, ô thu tiền tự Xong khi chưa thu, xưởng dừng cắt tủ trên** | **chặn việc** (lỗi mới) |
| K3 | Kế toán ghi thu nhầm (#336 → #369) | Tự giải. Xoá không để dấu vết. Sale nhận tin nhưng không thấy hoá đơn | gây phiền |
| K4 | Kế toán quên xuất hoá đơn (#368) | Không dựng được: #368 không chốt được (bắt ảnh, chưa cọc) | — (cần người dùng) |

Số chặn việc theo vai:
- Sale: 2. Xưởng: 2. Đội lắp: 3. Kế toán: 3.
- Các chặn này **trùng gốc nhiều**. Gộp lại còn **5 gốc** (mục 6).

## 3. Trao đổi qua Bình luận: tin nào tới, không tới, tới chậm; ai bị bỏ sót

### 3.1 Tin tới

- **Chuông báo @nhắc tới nhanh**: 1–3 phút sau khi gửi (L1 09:34, X2 09:56, đơn làm lại #30 09:58). Kế toán: 7/7 tin @ tới, không tin nào lạc.
- **Tin chờ khi người nhận chưa có mặt**: PM nhắc xưởng ở SX #23 lúc 09:38, phiên xưởng vào 09:44 vẫn thấy. Kế toán vào 09:43 đọc dồn ba tin 09:33 / 09:34 / 09:37.
- **"Đã xem: <tên>"** dưới tin và **"<tên> đang xem"** trên thẻ giúp biết người kia đã đọc. Bốn vai đều khen.
- **Trả lời trong luồng (nút Trả lời) tới đúng người** khi ô tự điền @ hoặc người viết tự @.

### 3.2 Tin không tới

| Tin | Ai không nhận | Vì sao |
|---|---|---|
| Bình luận trên **deal #305** (PM mở đầu 09:33, Sale S2 09:41, mọi tin sau) | **Xưởng, Đội lắp** | Không mở được deal dù là thành viên (mục 4.1). "@Tất cả" không tới chuông đội lắp |
| Sale @Tất cả ở #305 (09:41) | **PM** | PM không là thành viên #305. "@Tất cả" = phụ trách + tham gia |
| 10 bình luận ở LĐ #1 (09:34–09:51) | **PM** | PM không là thành viên LĐ #1, không bị @. Trang Dự án không cho biết có trao đổi |
| Đội lắp → Xưởng (L2) | **Xưởng** | Không @ được xưởng ở LĐ #1; "Thêm ô Xưởng" báo sai "không có thẻ cùng công ty" |
| Xưởng → Đội lắp (@Tất cả ở SX #30) | **Đội lắp** | Đội lắp không mở được thẻ SX; tin "thêm bạn vào SX #30" bấm không mở |
| Kế toán 09:55 ở #305 (@Thử Sale) | **Sale qua chuông** | Không có tin chuông; Sale chỉ thấy khi mở thẻ |
| Sale trả lời X2 ở SX #23 (~09:59) | **Xưởng** | **Gửi không đi mà không báo lỗi**, tin nằm lại trong ô nháp, Sale phát hiện lúc 10:20 |
| Duyệt dời ngày lắp 19/12 → 18/12 (X2) | **Đội lắp** | Hộp duyệt chỉ đổi SX #23, #29; không đổi LĐ #1, không có tin máy cho đội |

### 3.3 Tin tới chậm hoặc tới mà không mở đúng chỗ

- **Bấm tin chuông mở thẻ ở tab Công việc, không mở tab Bình luận.** Lặp lại 5/5 lần ở kế toán, mọi lần ở PM, Sale, Xưởng, Đội lắp. Tab ghi "Bình luận (n) · k mới", phải tự bấm.
- **Trong chuông, tin nhắc tên nằm dưới cùng**, sau "Đề nghị đổi hạn chờ duyệt" và "Xưởng cần xử lý (15)". Chuông chỉ ~30 tin, không có "Xem thêm".
- **Lời đánh thức tới trước khi bình luận lưu**, do máy chủ chậm (PM ~09:40, Sale / Đội lắp / Xưởng lượt 3). Người được đánh thức mở thẻ không thấy gì mới. Với người thật, đây là lúc tưởng "tin không tới".
- Gửi một bình luận mất 4–55 giây lúc máy chủ quá tải, có lần "Máy chủ đang bận" 2 lần mới qua.

### 3.4 Ai bị bỏ sót

- **Xưởng và Đội lắp bị bỏ sót khỏi mọi trao đổi trên deal.** Hai vai này chỉ nói được với Sale sau khi tự thêm Sale vào thẻ của mình (SX #23, LĐ #1, SX #30).
- **Xưởng và Đội lắp không nói được với nhau.** L2 chỉ thành nhờ tin máy "Cần xưởng"; X3 không có kênh nào tới đội.
- **PM bỏ sót trao đổi ở thẻ con.** PM chỉ thấy những gì @ đúng tên mình; theo dõi phải mở từng thẻ.
- **Kế toán nhận nhiều tin không phải việc mình** (đổi địa chỉ, ngày lấy hàng, đơn làm lại) vì đội lắp thêm mọi người vào LĐ #1 để @ được. Tin quan trọng dễ chìm.

### 3.5 @nhắc và Trả lời: hành vi không đều

- Danh sách @ **chỉ gồm thành viên thẻ**, và còn lọc thêm theo quyền xem phần: ở deal không có Xưởng, Đội lắp; ở SX không có Đội lắp; ở LĐ không có Xưởng, dù đã là thành viên.
- Danh sách @ **khác nhau theo người gõ và theo lúc**:
  - PM gõ ở LĐ #1 chỉ thấy "Tất cả", trong khi Đội lắp @ được tên PM (PM không là thành viên).
  - Ở #368, Sale chỉ thấy "Tất cả", dù Kế toán là thành viên từ 07/12.
  - Trên SX #23 có "Nguyễn Quản Trị" (không là thành viên, có lẽ vì đã bình luận).
- Thêm thành viên xong, danh sách @ **chưa cập nhật** ở deal, LĐ #1, #369 (phải tải lại). Ở SX #23 thì cập nhật ngay.
- Gõ "@Thử S" (có dấu cách) không lọc ra ai. Gõ "@" rồi chọn thì chắc hơn.
- **Nút Trả lời trích tin gốc của luồng, không trích tin đang trả lời.** Luồng chỉ một tầng, nên không biết đang trả lời câu nào.
- Ô Trả lời lúc tự điền @ tác giả, lúc không (kế toán: 3/6 lần không), nên dễ gửi tin không @ ai.
- Khi đang Trả lời, hộp trích che danh sách @.
- **Thêm người vào thẻ LĐ để @ được thì họ hiện như người đi lắp** trên Lịch lắp tuần và Bảng điều phối. Thành viên thẻ vừa là "người được bàn" vừa là "đội lắp".

## 4. Câu hỏi chính: phối hợp được tới đâu

### 4.1 Thành viên thẻ không có nghĩa là mở được thẻ

PM thêm Kế toán, Xưởng, Đội lắp vào deal #305, cùng vai "Tham gia":
- **Kế toán**: mở được thẻ, đọc / viết bình luận, xem Phát sinh. **Không thấy tiền**: không có khối Báo giá · Hoá đơn; trang Hoá đơn báo "chỉ hiện chứng từ của thẻ bạn được xem giá trị tiền".
- **Xưởng, Đội lắp**: **không mở được deal**. Chữ "Đơn bán #305" không bấm được, menu "Dự án" đưa về Sản xuất, "Hành trình deal" bấm không mở, tin chuông "thêm bạn vào [CRM #305]" bấm không mở.
- Hộp "Thêm thành viên" ghi "Thành viên xem được thẻ (theo phạm vi quyền)" nhưng **không báo người được thêm có mở được hay không**.

### 4.2 Bảng ai nói được với ai (chỉ bằng Bình luận + @ + chuông)

| ↓ gửi / nhận → | Sale | Xưởng | Đội lắp | Kế toán | PM |
|---|---|---|---|---|---|
| **Sale** | — | Được ở SX #23 / #30 **sau khi xưởng thêm Sale**; ở deal: không | Được ở LĐ #1 **sau khi đội thêm Sale**; ở deal: không | Được (#305, #368, #369) | Được |
| **Xưởng** | Như trên | — | **Không** (không @ được, đội không mở được thẻ SX) | Không thử | Được (SX #23) |
| **Đội lắp** | Như trên | **Không** (không @ được, "Thêm ô Xưởng" báo sai) | — | Được (LĐ #1) | Được ở LĐ #1; ở deal: không |
| **Kế toán** | Được | Không thử | Được (LĐ #1) | — | Được |

### 4.3 Bình luận có thay được việc làm thay không

- **Thay được lời nhắn**: Sale làm thay K1, K2 trong 20 phút nhờ bình luận. Xưởng cứu được phần tủ trên (K2) nhờ hỏi Sale trong bình luận.
- **Không thay được quyền và chỗ ghi**:
  - Kế toán vẫn không tự kiểm số.
  - Ngày lắp lần 2 chỉ nằm trong bình luận, không trên lịch.
  - Chi phí thợ nước nằm ngoài hệ thống.

## 5. Kiểm lại chỗ đã sửa (542–544)

| Chỗ sửa | Kết quả vòng 8 |
|---|---|
| Ô phát sinh mang nội dung + lời ghi của Sale | **Đạt một phần.** Ô có dòng lời ghi "[THỬ-V8-SALE] S1: khách xin thêm tủ trên…". Tên ô vẫn chỉ là loại ("Kính có phí" cho việc thêm tủ). Lời ghi không hiện ở phía người tạo ô |
| "Thêm ô" có "Thẻ nhận ô" | **Lùi.** Chỉ có "— Máy tự chọn —", không liệt kê thẻ (vòng 7 có #23, #28). Từ thẻ LĐ: báo sai "không có thẻ cùng công ty", lời ghi mất |
| Phát sinh có phí tự mở ô Xưởng | **Chưa.** Sale vẫn phải bấm "Thêm ô" (PM thấy ô tự có vì Sale đã thêm) |
| Ô "Thu tiền phát sinh" | **Chưa.** Vẫn giao quản trị; "Kế toán – thu tiền" ẩn khi đã có ô thu tiền |
| "Có trễ không" theo ngày lắp hiện tại | **Một nửa.** Có dòng "Ngày lắp hiện tại 22/12 (2 lần lắp) · Hạn lắp 19/12" nhưng vẫn ghi **"Đúng tiến độ"** |
| Sự cố xưởng có gia hạn báo Sale | **Đạt.** Tự mở ô "Gia hạn theo phát sinh" cho Sale |
| Đơn làm lại có hạng mục + số lượng (544) | **Đạt** ở "Tạo đơn làm lại" từ sự cố (#30: 0,6 md); mục hạng mục hiện chậm ~6 giây, không dấu đang tải. Hộp "Đơn phát sinh" không có ô số lượng (#31 chép 2,4 md) |
| Đơn làm lại "đi theo thẻ Lắp đặt #…" (543) | **Đạt** ở #28, #30. Thẻ #1 có "Đơn làm lại đang chờ (3)" + "Chưa nên nghiệm thu" |
| Ô "Xếp lịch lắp" lần 2 không tự đóng (542) | **Chưa rõ.** Ô vẫn mở ngay sau đặt lại ngày, ~8 phút sau thành "Xong" không ai bấm, Lịch sử không ghi. #30 (lần 2 mới) **không có ô xếp lịch nào** |
| Tin chuông mở thẳng tab | **Đạt** với tin "Phát sinh cần bạn xử lý" (mở tab Phát sinh). **Không** với tin @nhắc, "Không cần làm nữa", "phát sinh giảm" (mở tab Công việc) |
| Nút "?" khi đang mở thẻ | **Đạt.** Có mục "Xin dời ngày lắp", "Báo đội lắp khi xưởng làm hỏng hàng". **Không mục nào nói về Bình luận / @nhắc / ai đọc được bình luận ở đâu** |
| Hộp phân công: thêm người vào dự án có hỏi lại (543) | **Đạt.** Bộ phận Kế toán có trong khối CRM, có bước hỏi "Họ sẽ thấy thẻ này…" |
| Nhắc phụ trách có phản hồi | **Đạt** ("Đã nhắc") |
| Tìm "#27" ở Sản xuất | **Đạt** |
| Nhắc "chờ tiếp nhận" tới quản đốc | **Không thấy** |
| Hộp Giao không thành so ngày lắp của thẻ | **Chưa** (vẫn so ngày deal) |
| Mã thô `thieu_hang` ở khối Phát sinh đang mở | **Còn** |

## 6. Chỗ chặn việc (gộp theo gốc)

| # | Gốc | Ai bị chặn | Hướng |
|---|---|---|---|
| G1 | **Kênh trao đổi giữa các phần đứt:** Xưởng / Đội lắp không mở được deal dù là thành viên; danh sách @ lọc theo quyền xem phần; Xưởng ↔ Đội lắp không @ được nhau, không mở được thẻ của nhau; "Thêm ô Xưởng" từ thẻ LĐ báo sai | Sale (S1, S2), Xưởng (S2, L2), Đội lắp (L2, S2) | Làm được ngay (mục 7.1-1, 2). Phần "ai được đọc deal" là quyền dữ liệu khách → **TRÌNH ANH HÙNG** nếu mở thêm quyền xem |
| G2 | **Kế toán không thấy tiền** (K-01, như vòng 7) | Kế toán (K1, K2, S1, S3) | **TRÌNH ANH HÙNG** |
| G3 | **"Giảm tiền" một phần đảo cả phát sinh:** mọi ô S1 đóng, ô thu tiền tự Xong khi HD-00048 (+6 tr) chưa thu, xưởng nhận "Không cần làm nữa" và dừng cắt tủ trên. Ô đóng vì đảo hiện "Xong" gạch ngang như đã làm | Kế toán (tiền không ai thu), Xưởng (dừng nhầm) | Lỗi, sửa được ngay (mục 7.1-3). **Đụng tiền → soát Codex** |
| G4 | **Lần lắp 2 không xếp được:** thẻ LĐ chỉ một ngày lắp; đặt lấy hàng sau ngày lắp bị chặn; đơn làm lại không có thẻ LĐ riêng, không có ô xếp lịch lần 2 | Đội lắp (L4, S2), Sale (S2) | Như vòng 7 C5, chưa sửa (mục 7.1-4) |
| G5 | **Ngày lắp riêng của thẻ LĐ không ai sửa được.** Duyệt dời ngày lắp (của xưởng) không chạy sang thẻ LĐ cùng chuỗi, không báo đội. Cả khi Sale duyệt "Xin dời ngày lắp" **của chính đội lắp** trên LĐ #1, thẻ vẫn 19/12 trong khi khách hẹn 18/12 (Đội lắp cập nhật cuối vòng) | Đội lắp (X2), Sale | **chặn việc** (đội có thể đi sai ngày; không có đường sửa trên giao diện) |

## 7. Đề xuất

### 7.1 Làm được ngay (siết, báo, hiển thị; không đổi ai thấy gì, không đổi tiền)

1. **Danh sách @ của thẻ trong chuỗi deal** gồm phụ trách các thẻ cùng chuỗi (Sale của deal, phụ trách SX, phụ trách LĐ), đánh dấu "ngoài thẻ". Làm mới danh sách ngay khi thêm thành viên. Danh sách giống nhau với mọi người gõ.
2. **Người được @ mà không mở được thẻ đó** thì tin chuông kèm nguyên văn bình luận, và trả lời được từ chuông (hoặc bình luận tự chép sang thẻ SX / LĐ nối với deal mà họ mở được). Hộp "Thêm thành viên" báo trước "người này không mở được phần CRM".
3. **"Giảm tiền" một phần không đảo cả phát sinh**; chỉ đảo hẳn khi số giảm bằng số phát sinh. Ô thu tiền chỉ Xong khi các hoá đơn phát sinh đã thu đủ. Ô đóng vì đảo hiện "Không cần làm" khác màu "Xong". Tin cho xưởng ghi "bớt một phần / bớt toàn bộ" + lời ghi của Sale. (Đụng tiền: qua Codex.)
4. **Thẻ LĐ có "lần lắp 2"** (ngày lấy / lắp riêng, gắn đơn làm lại) hiện trên Lịch lắp tuần và Bảng điều phối; đơn làm lại có ngày lắp 2 thì mở ô "Xếp lịch lắp" cho đội.
5. **Duyệt dời ngày lắp liệt kê và đổi cả thẻ LĐ cùng chuỗi**, có tin cho đội lắp.
6. **Tin chuông @nhắc mở thẳng tab Bình luận và cuộn tới tin.** Mục "Thông báo" (tin nhắc tên) lên trên khối "Xưởng cần xử lý"; chuông có "Xem thêm".
7. **Gửi bình luận lỗi thì báo rõ** ("Chưa gửi được — bấm gửi lại"); không để tin nằm im trong ô nháp.
8. **Nút Trả lời trích đúng tin đang trả lời**, luôn tự điền @ tác giả; hộp trích không che danh sách @.
9. **Tách "người theo dõi" khỏi "người đi lắp"** trên thẻ LĐ: thêm thành viên để bàn việc không hiện trên lịch lắp.
10. **Trang Dự án có khối "Trao đổi gần đây"** gom bình luận của mọi thẻ trong chuỗi, để PM / Sale không phải mở từng thẻ.
11. "Thêm ô" liệt kê lại thẻ cụ thể trong chuỗi (lùi so với vòng 7). Từ thẻ LĐ, máy chủ tự tìm thẻ SX của chuỗi, câu lỗi nói đúng lý do.
12. "Có trễ không" so ngày lắp hiện tại với hạn lắp.
13. Hướng dẫn "?": thêm mục "Bình luận và @nhắc: ai đọc được ở đâu", "Thêm ô cho vai khác"; sửa mục Gia hạn ("Thao tác → Gia hạn" không có ở SX #23) và bước "Nối đơn làm lại với phát sinh" (không làm được).
14. Giữ từ vòng 7, chưa sửa: Giao không thành so ngày lắp của thẻ; tên ô phát sinh kèm lời ghi; "Nối với phát sinh" có "Sự cố xưởng" vừa ghi; hộp gia hạn chỉ tích sẵn thẻ đang mở và đơn con; nhắc "chờ tiếp nhận" tới quản đốc kèm tuổi thẻ; mã thô `thieu_hang`; hoá đơn hiện dòng mờ khoản thu đã xoá.

### 7.2 TRÌNH ANH HÙNG

- **Vai Kế toán xem tiền mọi deal của công ty** (K-01): gốc của G2, chặn K1, K2, S3. Thêm làm thành viên thẻ không gỡ được.
- **Xưởng / Đội lắp có được đọc deal (hay một bản rút gọn: hạng mục, ngày, địa chỉ, bình luận, không giá) không**: gốc của G1. Đụng quyền xem dữ liệu khách.
- **Ô "Thu tiền phát sinh" giao người có vai Kế toán** thay vì người chốt tiền đầu tiên (như vòng 7).
- **Chi phí công ty chịu** (thợ nước L3, lỗi báo giá S3): có loại tính phí "Chi phí công ty chịu" với người chịu không, ai chốt.
- **Khách đòi một hoá đơn đúng số cuối**: gộp phát sinh và giảm tiền thành một hoá đơn khi chưa thu (cách ghi sổ).
- Giữ từ vòng 7: sự cố mức Ảnh hưởng / Thiếu hàng không có ảnh (cho lưu "chưa có ảnh" để Sale vẫn được báo); form thu tiền mặc định theo đợt.

### 7.3 Kết quả kiểm "Tham gia đổi vai / xoá người" (phiên chính, 08/12 ~10:44, bấm thật bằng Thử Kế Toán trên #368)

- **Đổi được vai của chính mình** Tham gia → Chịu trách nhiệm; tải lại trang vẫn giữ. Đã trả về Tham gia.
- **Thêm được bất kỳ ai trong 24 nhân viên của công ty** (hộp "Thêm thành viên" có "Chọn tất cả"). Không bấm thêm ai.
- Thấy nút xoá ở dòng thành viên khác (không xoá Phụ trách được: dòng Thử Sale không có nút xoá). Không bấm xoá.
- Lịch sử chỉ ghi "Cập nhật người tham gia", không ghi đổi vai gì, thêm / bỏ ai. Phụ trách không được báo.
- **Đúng như mã thiết kế** (249, 282: ai có quyền sửa thẻ thì quản lý thành viên; thành viên Tham gia cùng công ty có quyền sửa thẻ).
  Vai trên thẻ **không cho thêm quyền nào** với người cùng công ty (quyền xem / sửa chỉ xét có tên trong danh sách), nên đổi vai
  **không phải leo quyền**.
- **Nhưng là chỗ nới dữ liệu khách:** bất kỳ thành viên Tham gia nào (vd. kế toán được Sale thêm để làm một việc) cũng mở được
  tên, SĐT, địa chỉ khách cho cả công ty, hoặc bỏ người khác khỏi thẻ, mà Phụ trách không biết.
  **TRÌNH ANH HÙNG:** ai được quản lý thành viên thẻ — (a) giữ như nay; (b) chỉ Phụ trách / Chịu trách nhiệm / quản lý theo phạm vi;
  (c) như nay nhưng báo Phụ trách và ghi rõ ai / vai gì vào Lịch sử [đề xuất: (b) + phần ghi của (c); siết, không nới].
- Không thấy dấu hiệu lộ ra ngoài công ty (người thêm vẫn bị chặn ở công ty của thẻ; thành viên chéo không quản lý thành viên — 282).
- **Đã làm hướng (b)** [pkmax-bit 08/12]: migration **545** `quan_ly_thanh_vien_the` — chỉ phụ trách, thành viên Chịu trách nhiệm,
  quản trị HST, người có phạm vi công ty / phòng ban / khu vực, quản lý trực tiếp của phụ trách được thêm / bỏ / đổi vai
  (`luu_thanh_vien_the`, `dat_nguoi_ban_ghi`, cả thao tác hàng loạt). Web ẩn nút ở tab Thành viên theo `quyen.thanh_vien`.
  Chưa làm phần (c) (báo Phụ trách, ghi rõ ai / vai gì vào Lịch sử). **Áp dev 08/12** (thân hai hàm trên dev khớp 282 trước khi áp).
  Bấm thử trên #368: Thử Kế Toán (Tham gia) chỉ còn nhãn vai, hết nút Thêm thành viên / đổi vai / xoá, nút "Sửa" thông tin vẫn còn;
  Thử Sale (phụ trách) vẫn đủ nút.

### 7.4 Cần kiểm thêm (PM chưa kiểm trên giao diện)

- ~~Kế toán (vai Tham gia) thấy hộp đổi vai và thùng rác cho mọi thành viên #305~~ — đã kiểm, xem 7.3.
- **Kế toán được chuông hỏi "Đề nghị đổi hạn chờ bạn duyệt"** cho ngày lắp #305. Người duyệt ngày lắp hẹn khách đang tính cả thành viên Tham gia. Kế toán không bấm.
- Kế toán (Tham gia) mở được form "Sửa" thông tin LĐ #1 (phụ trách, hạn, mô tả): có đúng ý không.

## 8. Hướng dẫn "?" có giúp không

- **Sale:** nút "?" giờ mở được khi đang mở thẻ (đạt). Mục "Theo dõi phát sinh…" đúng. Mục "Thêm ô để thêm kế toán" sai khi đã có ô thu tiền. Trang Lắp đặt: "chưa có hướng dẫn từng bước".
- **Xưởng:** có mục mới "Xin dời ngày lắp", "Báo đội lắp khi xưởng làm hỏng hàng". Sai: mục Gia hạn, bước "Nối đơn làm lại với phát sinh". Không nói nhắc ai, lúc nào (X4).
- **Đội lắp:** như vòng 7 (không nói mức Ảnh hưởng bắt ảnh, đổi đội cần vai điều phối); chưa có câu về "Thêm ô".
- **Kế toán:** trang danh sách Hoá đơn "chưa có hướng dẫn từng bước". Tìm "chi phí" ở LĐ chỉ ra "Nhập phí vận chuyển – lắp đặt" (kế toán không thấy ô).
- **Không trang nào có hướng dẫn về Bình luận / @nhắc**, đúng phần vòng này cần nhất.

## 9. Môi trường và lỗi kỹ thuật

- **Máy chủ dev quá tải khi 5 vai cùng bấm**:
  - Mở thẻ #305 mất 18 giây, rồi 70 giây. Trang Dự án mất 30 giây. "Đang mở QLCV2…" kẹt hơn 1 phút (~10:13–10:16).
  - Dải đỏ "Máy chủ đang bận, chưa tải xong" xuất hiện khi lưu phát sinh, tạo đơn, gửi bình luận, duyệt dời ngày.
  - Có lần menu trái mất mục CRM / Dự án và chuông mất số. Một lần Bảng điều phối báo sai "Công ty đang chọn chưa dùng mục Lắp đặt – Vận chuyển". Tải lại thì đủ.
  - Từ ~10:25: duyệt đề nghị dời ngày lắp báo "Máy chủ đang bận" 2/2 lần. Sau đó Sale duyệt được, nhưng LĐ #1 vẫn 19/12 (G5).
- Bấm lại sau 20–40 giây thường qua, **chưa thấy lưu trùng**. Nhưng có một tin bình luận **mất mà không báo** (Sale X2 09:59).
- Vòng 7 đã ghi nợ hiệu năng (`hoi_thoai_cua_the`, `ghi_phat_sinh` có "Ảnh hưởng hạn"). Vòng 8 cho thấy cần kiểm tải nhiều người dùng cùng lúc trước lần deploy đầu.
- Hai phiên vai không khởi động được (EPERM), phải tạo lại.

## 10. Dữ liệu thử đã tạo / đổi trên dev (không xoá khi chưa có lời người dùng)

- **PM:**
  - Thêm Thử Kế Toán, Thử Lắp Đặt, Thử Sản Xuất làm thành viên **#305** (Tham gia).
  - Bình luận ở #305 (09:33, 09:37), SX #23 (09:38), LĐ #1 (09:56).
- **Sale:**
  - Phát sinh S1 "Kính có phí" 6 tr + **HD-00048**.
  - "Giảm tiền" −1 tr + **HD-00049** (làm đóng mọi ô S1; xưởng đã mở lại ô của mình).
  - Khoản thu 32.160.000 đ đợt "Còn lại" ở HD-00031.
  - Ngày lắp hẹn khách #305: 14/12 → 19/12 → 18/12.
  - Địa chỉ lắp #305 "[THỬ-V8-SALE] 15 Đường Đúng…".
  - Phân công S3 trên #368.
  - Nhắc phụ trách #28. Việc "Báo khách sự cố" đánh xong.
- **Xưởng:**
  - Tiếp nhận #28, #30, #31.
  - **SX #30** (L2, 0,6 md, lắp lần 2 22/12) và **SX #31** (X3).
  - Sự cố xưởng X3 + gia hạn #23, #29 +1 ngày.
  - Đề nghị dời ngày lắp 19/12 → 18/12 (đã duyệt).
  - Thêm Thử Sale vào SX #23; Thử Sale + Thử Lắp Đặt vào SX #30.
- **Đội lắp:**
  - LĐ #1: Giao không thành lần 2; ngày lấy hàng 18/12; sự cố L2.
  - LĐ #1: ô "Báo khách sự cố" cho Sale; thêm Thử Sale + Thử Sản Xuất làm thành viên.
  - Đề nghị dời ngày lắp LĐ #1 19/12 → 18/12: Sale đã duyệt, **thẻ vẫn ghi lắp 19/12** (khách hẹn 18/12).
- **Kế toán:**
  - Khoản thu 2 tr ghi rồi xoá có lý do ở HD-00038 (#336).
  - Khoản thu 2 tr ở HD-00045 (#369).
  - Thêm Thử Sale vào #369.
- **Bình luận `[THỬ-V8-*]`** trên #305, #368, #369, SX #23, SX #30, LĐ #1.
