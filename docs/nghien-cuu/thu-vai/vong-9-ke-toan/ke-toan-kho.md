# Vòng 9 — Kế toán kho – thu mua (biên bản)

Phiên `local_bd2f21f3-ccae-4c7a-9f68-c5f5f0b7b03c`. Tài khoản Thử Kế Toán (vai Nhân viên), `ketoan.localhost:5174`, Claude in Chrome (Browser 1), tab riêng.
Ngày 09/12/2026. Chỉ bấm giao diện.

## Trước khi cấp quyền (Bước 0, mục 1)

- Gõ thẳng `/purchasing`: "Bạn chưa có quyền xem thu mua ở Công ty Nhôm Kính Phúc Đạt." Câu báo rõ.
- Gõ thẳng `/inventory`: "Bạn chưa có quyền xem kho ở Công ty Nhôm Kính Phúc Đạt." Câu báo rõ.
- **Menu không có đường tới Mua hàng / Kho.** Phân hệ Kế toán chỉ có một mục "Kế toán". Thẻ "Kho & Chuỗi cung ứng" ở Trang chủ ghi "Sắp có / Chưa kích hoạt", bấm không mở gì.
- `/ke-toan` mở được: Việc cần làm có 1 đợt quá hạn (#336 [THỬ-V6-KT], 20.000.000 đ, 14 ngày).
- Phân hệ Sản xuất: Kanban 0 thẻ (Thử Kế Toán chưa là thành viên thẻ SX nào).
- Trang mở chậm: mỗi lần gõ địa chỉ mới, màn "Đang mở QLCV2…" 5–8 giây.

## Sau khi PM cấp tạm quyền (~13:50)

- Ô chọn phân hệ có thêm **"Thu mua – Kho"** với hai mục Mua hàng, Kho. Tự tìm được, không cần gõ địa chỉ.
- Thẻ "Kho & Chuỗi cung ứng" ở Trang chủ vẫn "Sắp có". Hai đường khác nhau cho cùng một việc, dễ nghĩ chưa có tính năng. **[nhỏ]**
- **Công ty Phúc Đạt chưa có kho nào** (tab Kho: "Chưa có kho."). Thêm kho cần quyền "Kiểm kê / quản lý kho", PM không cấp. Câu báo vàng nói rõ điều này ở mọi tab Kho.
- Máy chủ rất chậm suốt vòng: mở đơn mua 10–20 giây, lưu phiếu nhận 6–12 giây, một lần đóng đơn báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." Danh sách @ trong bình luận có lần 25 giây mới hiện.

---

## M1 — Xưởng gửi yêu cầu vật tư; lập đơn mua, gửi NCC

1. **Diễn biến.**
   - Chuông có tin "Thử Sản Xuất thêm bạn vào [Sản xuất #30] … vai Tham gia" (13:49). Bấm tin → mở đúng thẻ SX #30. Tab Bình luận có tin @Thử Kế Toán 13:50: 3 vật tư, cần 15/12.
   - Thu mua – Kho → Mua hàng → tab Nhà cung cấp: "Chưa có nhà cung cấp." → "Thêm nhà cung cấp" → tên `[THỬ-V9] NCC Phụ kiện Thử`, SĐT 0900000901, ghi chú → Lưu.
   - Tab Yêu cầu chờ mua: 11 dòng; tích 3 dòng `[THỬ-V9-xuong]` của #30 → nút đổi thành "Lập đơn mua (3)" → bấm.
   - Hộp "Đơn mua mới": chọn NCC, Kho nhận "— Chọn khi nhận —" (không có kho nào để chọn), Hẹn giao 12/12/2026, đơn giá 25.000 / 450.000 / 35.000, ghi chú → Lưu nháp. 3 dòng ở Yêu cầu chờ mua gắn nhãn "trong đơn nháp".
   - Tab Đơn mua → DM-00001 (Nháp) → "Gửi NCC". Trạng thái "Đã gửi NCC". Ở Kho → Chờ nhận hàng bấm thêm "NCC đã xác nhận".
2. **Kết cục.** Xong. DM-00001, 3 dòng, tổng 1.090.000 đ, "Đã gửi NCC". 3 yêu cầu rời Yêu cầu chờ mua; trên thẻ #30 chuyển "Đã đặt", có số đơn và hẹn giao.
3. **Chức năng.** Thêm NCC; Yêu cầu chờ mua → Lập đơn mua; Lưu nháp; Gửi NCC; NCC đã xác nhận.
4. **Hướng dẫn "?".** Không cần. Dòng "Chọn yêu cầu (cùng nhà cung cấp) rồi lập đơn mua" đủ hiểu.
5. **Chưa giải được.**
   - **Nhỏ:** "Gửi NCC" không hỏi lại, không có bước "Duyệt" dù có quyền Duyệt đơn mua. Người lập tự gửi luôn (không rõ đúng ý chưa: ai duyệt đơn mua là việc của P4).
   - **Nhỏ:** "Gửi NCC" chỉ đổi trạng thái, không gửi gì cho NCC (không email, không tệp). In thì có nút "In".
   - **Nhỏ:** công ty chưa có NCC nào; kế toán phải tự thêm. Dễ.
6. **Đề xuất.** Ghi rõ dưới nút: "Gửi NCC = đánh dấu đã gửi; bấm In để gửi bản giấy / ảnh". Giữ như cũ: để nguyên nút.
7. **Số liệu.** 2×25.000 + 2×450.000 + 4×35.000 = 1.090.000 đ, khớp tổng trên đơn.
8. **Trao đổi.** Nhận: tin "thêm bạn vào #30" qua chuông (13:49), bấm mở đúng thẻ. Tin @ của Xưởng lúc 13:50 cũng có trong chuông nhưng tôi thấy khi đã mở thẻ. Lời đánh thức của phiên Xưởng (13:51 theo `xuong.md`) **không tới** phiên này. Gửi: bình luận SX #30 13:58 @Thử Sản Xuất (M1+M2), đánh thức Xưởng.

## M2 — NCC giao lần 1: thiếu, và 2 cái lỗi

1. **Diễn biến.** Kho → Chờ nhận hàng → DM-00001 → "Nhận hàng". Khung phiếu nhận: Ngày nhận (sẵn 09/12/2026), Số phiếu giao của NCC, Nhận vào kho ("— Chọn kho —", trống), Ghi chú; mỗi dòng có Số đạt (sẵn bằng số thiếu), Số lỗi. Gõ phiếu `PG-V9-001`; tay nắm đạt 1; MDF đạt 2; bản lề đạt 2, lỗi 2.
   - Gõ lỗi xong, ô Ghi chú thành "Ghi chú *" với gợi ý "Tình trạng hàng lỗi"; nút "Lưu phiếu nhận" xám. Lý do chỉ có khi rê chuột: "Có hàng lỗi — ghi tình trạng ở ô Ghi chú". Gõ ghi chú "2 bản lề móp vỏ, không đóng êm; NCC giao bù".
   - (Thử M5 trên cùng phiếu, xem M5.) Lưu phiếu nhận với ngày 09/12.
2. **Kết cục.** Xong. Đơn chuyển "Về một phần". Mở lại đơn: Đã nhận 1 / 2 / 2, Thiếu 1 / 0 / 2. Khối **Lịch sử nhận hàng**: "Nhận lần 1 · 09/12/2026 · Thử Kế Toán · phiếu NCC PG-V9-001", từng dòng "đạt …, lỗi 2" và ghi chú. Đúng ý: hàng lỗi không tính đã nhận, nằm trong Thiếu.
3. **Chức năng.** Phiếu nhận (ngày, số phiếu NCC, số đạt / số lỗi, ghi chú bắt buộc khi có lỗi); Lịch sử nhận hàng; cột Đã nhận / Thiếu.
4. **Hướng dẫn "?".** Có ích. Trợ giúp → "Hướng dẫn trang này" → "Nhận hàng đơn mua vào kho": 4 bước, nói rõ ngày không sau hôm nay, số lỗi không vào kho, nhận nhiều lần. Câu dưới phiếu cũng nói "Số lỗi ghi riêng, không vào kho, không tính đã nhận — NCC giao bù sau".
5. **Chưa giải được.**
   - **Chặn việc (đã gỡ 14:16 bằng quyền tạm):** lúc đầu không kiểm được "Kho chỉ cộng số đạt" vì công ty chưa có kho và kế toán không có quyền thêm kho. PM cấp thêm quyền, kế toán tạo kho thử, kiểm lại bằng đơn DM-00002: **tồn chỉ cộng số đạt — đạt** (xem phần M4, "Chuẩn bị").
   - **Gây phiền:** câu "Số đạt vào kho (dòng có mã hàng)": dòng gõ tay (cả 3 dòng xưởng gửi đều ngoài danh mục) **không vào kho** dù có kho. Danh mục hàng của Phúc Đạt chỉ có 1 mục thử (ZZTEST-CT01), nên gần như mọi vật tư xưởng xin sẽ không bao giờ có tồn, không xuất kho được.
   - **Gây phiền:** lưu phiếu nhận khi **chưa chọn kho** vẫn được, không cảnh báo. Đơn ghi Kho "—". Xưởng hỏi lại "hàng đã nhận nằm ở kho nào?" (bình luận #30 14:04).
   - **Gây phiền:** trên thẻ #30, Xưởng chỉ thấy "Đã đặt · Về một phần" cho tay nắm và bản lề: không ghi đã về bao nhiêu, không ghi có lỗi. Muốn biết phải sang Kho.
   - **Nhỏ:** nút Lưu bị khoá mà không có chữ báo lý do (chỉ có khi rê chuột).
6. **Đề xuất.**
   - Thiếu kho / dòng không có mã hàng: hiện một câu ngay trong phiếu nhận "Dòng này không vào kho (chưa có mã hàng)" và "Chưa chọn kho — hàng sẽ không vào tồn". Giữ như cũ: chỉ câu báo vàng đầu trang như bây giờ.
   - Trên thẻ SX, dòng vật tư ghi "Về 1/2 · lỗi 2". Giữ như cũ: "Về một phần".
   - Nút Lưu khoá thì hiện lý do bằng chữ đỏ dưới nút.
7. **Số liệu.** Đặt 2 / 2 / 4; đạt 1 / 2 / 2; lỗi 0 / 0 / 2; Thiếu 1 / 0 / 2 — khớp. Giá trị hàng đạt: 25.000 + 900.000 + 70.000 = 995.000 đ. Tồn kho: không có số (không có kho).
8. **Trao đổi.** Bình luận SX #30 13:58 @Thử Sản Xuất; Xưởng trả lời 14:04 @Thử Kế Toán (thấy qua tab Bình luận "1 mới" khi mở thẻ). Ở thẻ hiện "Đã xem: Thử Sản Xuất".

## M3 — NCC báo hết phần còn lại: đóng đơn còn thiếu

1. **Diễn biến.** Mua hàng → Đơn mua → DM-00001 → "Đóng đơn còn thiếu…" → hiện ô "Lý do (NCC hết hàng, giao thiếu…)" + nút "Đóng đơn" + câu "Phần chưa về của từng vật tư trở lại Chờ mua; xưởng và người yêu cầu được báo." Gõ lý do → Đóng đơn.
   - Lần 1: bấm không thấy gì; bấm lại thì có chữ đỏ ở đáy hộp (phải cuộn mới thấy) "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." Tải lại: đơn chưa đóng.
   - Lần 2 (~20 giây sau): đóng được.
2. **Kết cục.** Xong. Đơn "Đã đóng (thiếu)", đầu hộp ghi "Đóng còn thiếu: NCC báo hết tay nắm 128mm và bản lề giảm chấn, không giao bù được". Hết nút "Nhận hàng" (không nhận thêm được). Yêu cầu chờ mua có 2 dòng mới: bản lề 2 cái, tay nắm 1 cái, ghi "Phần còn thiếu của đơn DM-00001", cùng thẻ #30, cùng người yêu cầu.
3. **Chức năng.** Đóng đơn còn thiếu có lý do; phần thiếu quay về Yêu cầu chờ mua.
4. **Hướng dẫn "?".** Hướng dẫn trang Kho không nói gì về đóng đơn còn thiếu (chỉ nói "nhận đủ thì chuyển Đã về"). Câu ngay dưới ô lý do đủ hiểu.
5. **Chưa giải được.**
   - **Gây phiền (dễ sai):** đóng đơn xong, thẻ SX #30 ghi dòng gốc **tay nắm 2 cái "Đã về"**, **bản lề 4 cái "Đã về"**, kèm hai dòng mới "Chờ mua" 1 và 2. Thực tế chỉ về 1 tay nắm và 2 bản lề đạt. Người xem lướt dễ hiểu là đã đủ hàng, hoặc cộng thành 3 tay nắm, 6 bản lề.
   - **Gây phiền:** tổng đơn vẫn 1.090.000 đ sau khi đóng thiếu; giá trị thật nhận được 995.000 đ. Kế toán đối chiếu công nợ NCC phải tự tính.
   - "Xưởng được báo": **đạt**. Xưởng trả lời 14:07 (@Thử Kế Toán ở #30): nhận tin chuông "Đơn mua DM-00001 đã đóng còn thiếu" lúc 14:02, bấm mở đúng #30, thấy 2 dòng "Chờ mua" mới.
   - **Nhỏ:** lỗi máy chủ bận hiện dưới đáy hộp, ngoài tầm mắt; lần bấm đầu trông như không có gì xảy ra.
6. **Đề xuất.**
   - Dòng gốc trên thẻ SX ghi đúng số đã về ("Đã về 1/2 · đóng thiếu 1"). Giữ như cũ: giữ dòng gốc nhưng đổi số lượng về số thực nhận.
   - Đơn đóng thiếu hiện thêm "Giá trị thực nhận: 995.000 đ" dưới Tổng. Giữ như cũ: chỉ Tổng.
   - Câu báo lỗi đặt cạnh nút vừa bấm.
7. **Số liệu.** Thiếu trước khi đóng 1 / 0 / 2 = đúng 2 dòng quay về Chờ mua (1 tay nắm, 2 bản lề).
8. **Trao đổi.** Bình luận SX #30 14:06 @Thử Sản Xuất @Nguyễn Quản Trị (M3 + nhờ PM tạo kho). Đánh thức Xưởng và PM.
   Gõ "@" sau khi tải lại thẻ: chỉ hiện "Tất cả", gõ lại vài lần vẫn vậy, khoảng 25 giây sau mới có danh sách người. Gõ nhanh "@Thử Sản" một mạch thì không hiện gợi ý.

## M4 — Xuất kho cho thẻ SX đã kết thúc

### Chuẩn bị (sau khi PM cấp thêm quyền kho, 14:16)

- 14:17 PM trả lời ở SX #30: nhận lỗi "kho có sẵn", cấp tạm thêm "Kiểm kê / quản lý kho" (14:16), nhờ tự tạo kho `[THỬ-V9] Kho thử`.
- Kho → tab Kho → giờ có nút "Thêm kho" → tên `[THỬ-V9] Kho thử`, địa chỉ → Lưu. Ngay sau đó đầu trang hiện thêm nút **"Xuất kho"**.
- **Kiểm "Kho chỉ cộng số đạt" (bổ sung M2):** lập đơn thứ hai DM-00002 (NCC thử, Kho nhận `[THỬ-V9] Kho thử`, hàng **có mã** ZZTEST-CT01 "Tủ bếp dưới (thử chứng từ)" — mục thử duy nhất của danh mục, 5 m × 100.000 đ) → Gửi NCC → Kho → Chờ nhận hàng → Nhận hàng: phiếu PG-V9-002, đạt 3, lỗi 1, ghi chú "1 cái trầy mặt, trả NCC" → Lưu.
  - Tồn kho: **ZZTEST-CT01 · [THỬ-V9] Kho thử · 3 m · giá BQ 100.000 đ · 300.000 đ**. Chỉ cộng số đạt — **đạt**.
  - Sổ kho: "14:21 Nhập 3 m · DM-00002 · Thử Kế Toán · Nhận hàng DM-00002 · PG-V9-002". **Nhỏ:** sổ không ghi có 1 cái lỗi bị trả.
  - Nhận được ngay từ "Đã gửi NCC", không cần bấm "NCC đã xác nhận" (ổn).

### M4

1. **Diễn biến.** Kho → "Xuất kho" → hộp: Kho (`[THỬ-V9] Kho thử`), "Cho thẻ Sản xuất" (mặc định "— Không gắn thẻ —"), Hàng ("— Chọn hàng còn tồn —", có "(còn 3 m)"), Số lượng, Thêm dòng, Ghi chú.
   - Mở ô "Cho thẻ Sản xuất": chỉ có **#30** (đang làm). **SX #26 (Hoàn thành – đóng gói, kết thúc 07/12) không có trong danh sách**, dù Thử Kế Toán là thành viên #26.
   - Chọn #30, hàng ZZTEST-CT01, số lượng 4 (tồn 3) → Xuất kho → chặn: "Không đủ tồn "Tủ bếp dưới (thử chứng từ)": còn 3" (ngay trên nút, dễ thấy). Sửa 1 → Xuất kho.
   - Mở thẻ #26: không có nút xuất kho; ô Vật tư cần mua "Chưa yêu cầu vật tư."
2. **Kết cục.** Thẻ đã kết thúc **không xuất được** (không chọn được) — đúng ý chặn. Thẻ đang làm #30 xuất được: Sổ kho "14:23 Xuất −1 m · #30 … · Thử Kế Toán"; tồn còn 2 m.
3. **Chức năng.** Xuất kho (chọn kho, thẻ SX, hàng còn tồn, số lượng); chặn xuất quá tồn; Sổ kho.
4. **Hướng dẫn "?".** Có mục "Xuất vật tư cho thẻ sản xuất" (bấm Xuất kho, chọn kho và thẻ, hàng còn tồn, không xuất quá tồn). Không nói thẻ đã kết thúc không có trong danh sách. Trước khi có kho, hướng dẫn nói "Nút Xuất kho ở đầu trang" nhưng nút không hiện và không có câu báo vì sao.
5. **Chưa giải được.**
   - **Gây phiền:** chặn bằng cách **giấu** thẻ, không có câu báo. Kế toán tìm #26 không thấy sẽ không biết vì đã kết thúc, vì không có quyền, hay vì lỗi. Câu "câu báo rõ" của tình huống: **không đạt**.
   - **Gây phiền:** vẫn chọn được "— Không gắn thẻ —" để xuất hàng ra, nên ai muốn xuất cho việc của #26 vẫn làm được mà không gắn thẻ (không thử thật, chỉ thấy lựa chọn có).
   - **Nhỏ:** ô thẻ dài, tên thẻ bị cắt ("#30 Làm lại — [THỬ-V8-LAP] L2: lắp x…").
6. **Đề xuất.** Dưới ô "Cho thẻ Sản xuất" ghi "Thẻ đã kết thúc không xuất được (n thẻ ẩn)"; hoặc vẫn liệt kê thẻ đã kết thúc nhưng mờ, ghi "đã kết thúc 07/12". Giữ như cũ: ẩn như bây giờ, chỉ thêm câu ghi chú. Xuất "Không gắn thẻ" thì bắt buộc ghi lý do.
7. **Số liệu.** Nhập 3 → xuất 1 → tồn 2 m (Tồn kho và Sổ kho khớp). Xuất 4 > tồn 3 → chặn.
8. **Trao đổi.** Nhận @ của Xưởng ở #26 lúc 13:55 (có trong chuông). Gửi bình luận #26 14:25 @Thử Sản Xuất (kết quả M4), đánh thức Xưởng. Gửi bình luận #26 bị mất kết nối trình duyệt giữa chừng; kiểm lại thì đã lên (14:25).

### Ghi chú chờ kho

- Bình luận mở đầu của PM ở deal #305 (13:53) ghi "kho có sẵn của Phúc Đạt"; thực tế Phúc Đạt không có kho nào. PM không cấp "Kiểm kê / quản lý kho" vì tưởng có kho.
- Theo hướng dẫn "?" trang Kho: "Nút Xuất kho ở đầu trang". Trên trang **không có nút Xuất kho** (có lẽ vì chưa có kho). Không có câu nào báo vì sao nút vắng.
- Xưởng đã chuẩn bị SX #26 (Hoàn thành – đóng gói, kết thúc 07/12) và thêm Thử Kế Toán làm thành viên, @ lúc 13:55.
- 14:06 đã nhờ PM tạo kho (bình luận SX #30, @Nguyễn Quản Trị) và đánh thức PM. 14:1x PM đánh thức "bình luận mới ở deal #305": mở ra chỉ có tin mở đầu 13:53, chưa có trả lời về kho.

## M5 — Gõ nhầm: ngày nhận sau hôm nay, nhận quá số đặt

1. **Diễn biến.** Trên phiếu nhận của DM-00001 (trước khi lưu lần 1):
   - Ngày nhận 11/12/2026 (hôm nay 09/12) → Lưu phiếu nhận.
   - Sửa ngày về 09/12, MDF Số đạt 3 (đặt 2) → Lưu.
2. **Kết cục.** Cả hai bị chặn, không lưu gì.
   - "Ngày nhận không được sau hôm nay".
   - "Nhận quá số lượng đặt ở dòng "[THỬ-V9-xuong] Tấm MDF chống ẩm 17mm"" — chỉ đúng dòng.
   - Phần đã gõ (số phiếu, ghi chú, số đạt / lỗi) còn nguyên.
3. **Chức năng.** Kiểm ngày nhận và số lượng khi lưu phiếu nhận.
4. **Hướng dẫn "?".** Hướng dẫn có câu "ngày nhận (không sau hôm nay)". Không nói về quá số đặt.
5. **Chưa giải được.**
   - **Gây phiền:** câu báo nằm ở đáy hộp, dưới bảng hàng; màn hình laptop phải cuộn mới thấy. Bấm Lưu xong chỉ thấy nút quay vòng rồi thôi, tưởng không có gì xảy ra.
   - **Nhỏ:** chỉ báo khi bấm Lưu (đợi máy chủ 6–12 giây). Ô ngày / ô số không đỏ lên khi gõ sai.
   - **Nhỏ:** sửa ngày cho đúng rồi, câu báo ngày cũ vẫn còn tới lần lưu sau.
   - **Nhỏ:** lịch chọn ngày cho chọn ngày tương lai.
6. **Đề xuất.** Kiểm ngay khi gõ: ô đỏ + chữ báo dưới ô; Số đạt không cho vượt "Thiếu". Giữ như cũ: kiểm khi Lưu nhưng đưa câu báo lên ngay trên nút Lưu.
7. **Số liệu.** Đặt MDF 2, gõ 3 → chặn. Ngày 11/12 > 09/12 → chặn.
8. **Trao đổi.** Không cần.

---

## Tóm tắt kế toán kho

| # | Kết cục | Mức cao nhất còn lại |
|---|---|---|
| M1 | Xong: NCC thử, DM-00001 từ 3 yêu cầu #30, Gửi NCC | nhỏ |
| M2 | Xong: phiếu nhận đủ trường, lỗi không tính đã nhận, lịch sử nhận hàng; tồn chỉ cộng số đạt (kiểm bằng DM-00002 sau khi có kho) | gây phiền (dòng gõ tay không vào kho; thẻ SX không ghi về bao nhiêu / lỗi) |
| M3 | Xong: đóng thiếu có lý do, phần thiếu về Chờ mua, xưởng được báo qua chuông | gây phiền (dòng gốc trên thẻ SX ghi "Đã về" đủ số; tổng đơn không trừ phần không giao) |
| M4 | Chặn đúng (thẻ đã kết thúc không chọn được), thẻ đang làm xuất được, chặn xuất quá tồn | gây phiền (không có câu báo vì sao thẻ vắng) |
| M5 | Chặn đúng cả hai, giữ phần đã gõ | gây phiền (câu báo ở đáy hộp, phải cuộn) |

- **5/5 tình huống xong. Chặn việc còn lại: 0.** Một chặn việc đã gỡ trong vòng: công ty không có kho và vai Nhân viên + quyền tạm ban đầu không tạo được kho; PM phải cấp thêm "Kiểm kê / quản lý kho".
- Gốc chung: (1) kế toán kho cần trọn bộ quyền Thu mua – Kho, kể cả quản lý kho (C-01, vai Kế toán, **TRÌNH ANH HÙNG**); (2) vật tư xưởng gõ tay không có mã nên không vào tồn; (3) thẻ SX hiện số mua hàng sai sau khi đóng thiếu; (4) câu báo lỗi trong hộp đơn mua nằm ngoài tầm mắt; (5) máy chủ dev rất chậm (mở đơn 10–20 giây).
- Dữ liệu thử đã tạo (để PM dọn nếu cần): NCC `[THỬ-V9] NCC Phụ kiện Thử`; kho `[THỬ-V9] Kho thử` (còn 2 m ZZTEST-CT01); DM-00001 (Đã đóng thiếu), DM-00002 (Về một phần, còn thiếu 2 m); 2 yêu cầu chờ mua "Phần còn thiếu của đơn DM-00001" (#30); Sổ kho 1 dòng xuất cho #30.
