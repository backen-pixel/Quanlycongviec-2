# Đường thao tác — Thu mua và Kho

Vòng 15, 14/12/2026. Ai làm: **Thử Kế Toán** (chức danh "Nhân viên" + quyền riêng tạm Thu mua – Kho "Bật cả nhóm"), công ty Nhôm Kính Phúc Đạt. Địa chỉ thử: `ketoan.localhost:5174`.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Menu trái của phân hệ Thu mua – Kho: nhóm "THU MUA" → "Mua hàng"; nhóm "KHO" → "Kho".
Vai thường cần quyền nhóm "Thu mua – Kho" (vai Mua hàng / Thủ kho có sẵn; Nhân viên thì phải cấp riêng). Thiếu quyền thì Trang chủ không có ô "Thu mua – Kho" (ô "Kho & Chuỗi cung ứng" ghi "Sắp có" là ô khác, không bấm được).

### Lập đơn mua từ yêu cầu vật tư
- Ai làm: Mua hàng / Kế toán (có quyền Thu mua – Kho) · Địa chỉ thử: ketoan.localhost:5174
- Đường: Trang chủ → ô "Thu mua – Kho" (hoặc thanh trái "Thu mua – Kho") → "Mua hàng" → tab "Yêu cầu chờ mua" → tick ô đầu dòng (cùng nhà cung cấp) → nút "Lập đơn mua (n)" → hộp "Đơn mua mới" → nút "Lưu nháp"
- Điền gì: "Nhà cung cấp" (chọn trong danh sách NCC của công ty), "Kho nhận" (vd. `[THỬ-V9] Kho thử`), "Đơn giá" từng dòng (vd. 150000). Tên hàng, ĐVT, SL lấy sẵn từ yêu cầu (sửa được); dưới tên hàng có dòng "Cho #… <tên thẻ>". "Hẹn giao", "Ghi chú" không bắt buộc.
- Thấy gì khi xong: hộp đóng, dòng yêu cầu rời khỏi "Yêu cầu chờ mua". Tab "Đơn mua" có dòng mới "DM-000xx · <NCC> · Nháp · <ngày> · <tổng>".
- Chặn / lưu ý: Tổng = SL × Đơn giá, tự cộng ở cuối hộp. Không có thông báo nổi. Tick xong trang có thể tự cuộn xuống — nút "Lập đơn mua (n)" ở đầu bảng. Yêu cầu của Xưởng là hàng gõ tay → nhận về không vào kho. Xưởng thấy trên thẻ SX: "Đã đặt · DM-… · <trạng thái>".
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00009 từ `[THỬ-CA2]` #9; DM-00012 từ yêu cầu Xưởng `[THỬ-V15-X] Ván MDF chống ẩm 17 mm` #47; DM-00013, DM-00014)

### Lập đơn mua không có yêu cầu (đơn độc lập)
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Thu mua – Kho → "Mua hàng" → tab "Đơn mua" → nút "Đơn mua mới" (góc phải, chỉ hiện ở tab Đơn mua) → chọn NCC, Kho nhận → ô "+ Thêm hàng từ danh mục…" (hàng có mã) hoặc nút "Dòng ngoài danh mục" (gõ tay) → nút "Lưu nháp"
- Điền gì: mỗi dòng "Hàng", "ĐVT", "SL", "Đơn giá". Mẫu: `[THỬ-V15] Bản lề giảm chấn` · cái · 20 · 25000; `[THỬ-V15] Ray trượt giảm chấn 45cm` · bộ · 10 · 120000 → "Tổng: 1.700.000 đ".
- Thấy gì khi xong: tab "Đơn mua" có "DM-000xx … Nháp".
- Chặn / lưu ý: nút "Lưu nháp" mờ khi dòng chưa có tên hàng. Danh mục hàng hiện chỉ có 1 hàng thử (`ZZTEST-CT01`). **Dòng ngoài danh mục không vào kho** khi nhận (hộp nhận có chữ cam báo).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010 ngoài danh mục; DM-00011 hàng có mã; L2: DM-00015 `[THỬ-V15-L2] Tay nắm âm` 4 × 35.000 = 140.000 đ, rồi huỷ nháp)

### Gửi đơn cho NCC, đánh dấu NCC đã xác nhận
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: "Mua hàng" → tab "Đơn mua" → bấm số đơn (vd. "DM-00010") → hộp "Đơn mua DM-…" → nút "Gửi NCC" → mở lại đơn → nút "NCC đã xác nhận"
- Điền gì: không.
- Thấy gì khi xong: nhãn dưới tên đơn đổi "Nháp" → "Đã gửi NCC" → "NCC xác nhận". Hộp có thêm cột "Đã nhận", "Thiếu" và nút "Nhận hàng".
- Chặn / lưu ý: "Gửi NCC" không hỏi lại. Danh sách đơn có khi **không đổi nhãn ngay** — mở lại đơn hoặc tải lại trang. Không có bước "duyệt" riêng.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010; DM-00012, DM-00014)

### Nhận hàng (có thiếu, có hàng lỗi)
- Ai làm: Mua hàng / Thủ kho / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: "Mua hàng" → tab "Đơn mua" → bấm số đơn → nút "Nhận hàng" → điền → nút "Lưu phiếu nhận". (Hoặc: "Kho" → tab "Chờ nhận hàng" → bấm số đơn → "Nhận hàng".)
- Điền gì: "Ngày nhận" (sẵn hôm nay), "Số phiếu giao của NCC" (vd. `PG-THU-V15-01`), "Nhận vào kho", mỗi dòng "Số đạt" và "Số lỗi" (vd. bản lề 18 / 2, ray 6 / 0). Có số lỗi thì ô "Ghi chú *" bắt buộc (vd. "2 bản lề gãy chốt, NCC giao bù").
- Thấy gì khi xong: mở lại đơn: nhãn "Về một phần"; cột "Đã nhận" / "Thiếu" (18 / 2, 6 / 4); mục "LỊCH SỬ NHẬN HÀNG": "Nhận lần 1 · 14/12/2026 · Thử Kế Toán · [THỬ-V9] Kho thử · phiếu NCC PG-THU-V15-01 …". Nhận đủ thì đơn rời khỏi tab "Chờ nhận hàng".
- Chặn / lưu ý: dòng chữ trên bảng: "Số đạt vào kho (dòng có mã hàng). Số lỗi ghi riêng, không vào kho, không tính đã nhận — NCC giao bù sau." Lưu mất 5–10 giây khi máy chủ chậm.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010 thiếu, có lỗi; DM-00011 đủ; DM-00012 thiếu 4/6)

### Đóng đơn còn thiếu
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: mở đơn "Về một phần" → chữ "Đóng đơn còn thiếu…" (dưới lịch sử nhận) → ô lý do → nút "Đóng đơn"
- Điền gì: "Lý do (NCC hết hàng, giao thiếu...)", vd. `[THỬ-V15] NCC hết ray 45cm, phần thiếu đặt nơi khác`.
- Thấy gì khi xong: nhãn "Đã đóng (thiếu)"; dòng "· Đóng còn thiếu lúc 10:22 14/12/2026: <lý do>"; "Giá trị thực nhận: 1.170.000 đ (phần thiếu đã đóng)".
- Chặn / lưu ý: nút "Đóng đơn" mờ khi chưa có lý do. Dòng nhỏ: "Phần chưa về của từng vật tư trở lại Chờ mua; xưởng và người yêu cầu được báo." (chỉ dòng có yêu cầu / thẻ mới quay lại, ghi "Phần còn thiếu của đơn DM-…"; đơn độc lập thì không).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (DM-00010; DM-00012 → "Phần còn thiếu của đơn DM-00012 · 2 tấm · #47")

### Huỷ đơn mua
- Ai làm: Mua hàng / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: mở đơn (Nháp / Đã gửi NCC) → chữ đỏ "Huỷ đơn mua…" → ô "Lý do huỷ" → nút "Huỷ đơn"
- Điền gì: lý do, vd. `[THỬ-V15] NCC báo hết nhôm hệ, đổi NCC khác`.
- Thấy gì khi xong: danh sách đơn ghi "Huỷ".
- Chặn / lưu ý: nút "Huỷ đơn" mờ khi ô lý do trống. Huỷ đơn **Nháp**: yêu cầu vật tư quay lại "Yêu cầu chờ mua". Huỷ đơn **đã "Gửi NCC"**: yêu cầu **không** quay lại danh sách của Thu mua mà chuyển "Tạm dừng" trên thẻ SX; xưởng nhận chuông "Đơn mua DM-… đã huỷ … chuyển "Tạm dừng". Vẫn cần thì bấm "Mua tiếp"…" — xưởng bấm "Mua tiếp" thì dòng về lại "Yêu cầu chờ mua". Hộp huỷ không báo trước điều này.
- Đã thử: lượt 1 Đạt (DM-00009 đã gửi) · lượt 2 Đạt (DM-00013 nháp → yêu cầu quay lại; DM-00014 đã gửi → "Tạm dừng" bên xưởng, X bấm "Mua tiếp" → về chờ mua)

### Xem tồn kho, sổ kho
- Ai làm: Thủ kho / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: Thu mua – Kho → "Kho" → tab "Tồn kho" (Mã, Hàng, Kho, Tồn, Giá BQ, Giá trị) / tab "Sổ kho" (Thời điểm, Loại, Hàng, SL, Cho thẻ / đơn mua, Người ghi, Ghi chú; nút "In sổ")
- Điền gì: không.
- Thấy gì khi xong: sau khi nhận DM-00011: Tồn 12 m, Giá BQ 1.358.586 đ, Giá trị 16.303.030 đ; Sổ kho dòng "Nhập · 2 m · DM-00011 · Nhận hàng DM-00011 · PG-THU-V15-02".
- Chặn / lưu ý: chỉ hàng có mã mới có trong tồn kho. Dòng "Điều chỉnh" tăng ghi "+1 m", còn giảm ghi "1 m" **không có dấu trừ** (vd. "1 m" là giảm 1 m).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt

### Kiểm kê (điều chỉnh tồn)
- Ai làm: Thủ kho / Kế toán · Địa chỉ thử: ketoan.localhost:5174
- Đường: "Kho" → tab "Tồn kho" → chữ "Kiểm kê" cuối dòng hàng → hộp "Kiểm kê" → nút "Ghi điều chỉnh"
- Điền gì: "Số thực tế đếm được" (vd. 11), "Lý do (vd. hỏng, thất lạc, đếm nhầm)" (vd. `[THỬ-V15-K5] đếm thiếu 1 m, móp cạnh`).
- Thấy gì khi xong: sau vài giây Tồn đổi 12 → 11 m; Sổ kho dòng "Điều chỉnh · 1 m · Kiểm kê: <lý do>".
- Chặn / lưu ý: nút "Ghi điều chỉnh" mờ khi chưa có lý do. Dòng nhỏ: "Số kho không sửa được — chênh lệch ghi thành một dòng điều chỉnh." Bảng tồn đổi sau 5–10 giây.
- Đã thử: lượt 1 Đạt (12 → 11) · lượt 2 Đạt (11 → 12, sổ ghi "+1 m")
