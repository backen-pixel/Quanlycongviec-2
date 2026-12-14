# Đường thao tác — Sản xuất (vai Xưởng)

Vòng 15, 14/12/2026. Ai làm: **Thử Sản Xuất · Quản đốc xưởng**, công ty Nhôm Kính Phúc Đạt. Địa chỉ thử: `xuong.localhost:5174`.
Chỉ ghi đường đã bấm thật và ra đúng kết quả. Chữ trong ngoặc kép chép đúng chữ trên màn hình.
Menu trái của phân hệ Sản xuất (rê chuột vào thanh trái mới hiện chữ): "Sản xuất" · "Kế hoạch sản xuất" · "Việc của tôi" · "Hạn" · "Cài đặt Sản xuất".
CSDL dev đang chậm: mỗi lần bấm lưu chờ 10–20 giây. Gặp dải đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." thì chờ 1–2 phút rồi bấm lại.
Thẻ thử: SX **#47** `[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một` (deal #506); SX #48 (M5, deal #508); SX #44 (V13-N3); lịch hẹn #22, #30.

### Nhận lệnh sản xuất mới từ chuông
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: chuông (góc phải trên) → nhóm "Xưởng cần xử lý" → bấm dòng "#47 · [THỬ-V15-M1] … Chưa tiếp nhận lệnh · chưa giao" → thẻ mở → ô "Lệnh sản xuất" ở cột trái → nút "Tiếp nhận"
- Điền gì: —
- Thấy gì khi xong: ô Lệnh sản xuất thành "Đã tiếp nhận · Thử Sản Xuất · 10:33 14/12/2026"; "Phụ trách: Thử Sản Xuất"; Lịch sử "Phụ trách: chưa giao → Thử Sản Xuất". Thẻ rời nhóm "Xưởng cần xử lý".
- Chặn / lưu ý: mục "Thông báo" (cuộn chuông xuống) có tin "Lệnh sản xuất mới [Sản xuất #47] … chưa có người phụ trách: cột đầu chưa cài người mặc định…". Thẻ không hiện giá; chỉ "Cọc: Chưa thu / Đã thu".
- Đã thử: lượt 1 Đạt (SX #47) · lượt 2 Đạt (SX #48 "[THỬ-V15-M5] Tủ áo cánh lùa — anh Thử Mười Lăm Năm", tiếp nhận 11:29)

### Tìm một lệnh sản xuất
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Trang chủ → ô "Sản xuất" → "Vào phân hệ →" → tab "Danh sách" → ô "Tìm thẻ, #số, tên thẻ, người phụ trách…" → gõ một phần tên → bấm tên thẻ trong bảng (hoặc Enter ở hộp gợi ý)
- Điền gì: vd. "V15-M1"
- Thấy gì khi xong: hộp gợi ý "#47 [THỬ-V15-M1] … Gia công" ("↑↓ chọn · Enter mở · Esc đóng"); bảng chỉ còn thẻ khớp (Tên thẻ, Giai đoạn, Phụ trách, Hạn, Phân loại). Không khớp: "Không có thẻ nào khớp "V15"." và "Không có bản ghi nào."
- Chặn / lưu ý: bốn ô đếm trên đầu (Lệnh đang mở, Chưa nhận, Quá hạn, Xong tháng này) đổi theo ô tìm. Tab "Kanban" xem theo cột giai đoạn.
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#44, #47)

### Thêm việc tay cho lệnh
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → tab "Công việc" → ô "Thêm việc, vd: Đo đạc tại nhà" → gõ tên việc → Enter (hoặc nút "Thêm")
- Điền gì: vd. "[THỬ-V15-X] Bóc tách bản vẽ tủ bếp dưới 3,5 md"
- Thấy gì khi xong: "Việc (0/1)", việc nằm trong nhóm giai đoạn hiện tại (vd. "Gia công · Đang ở"), có "+ Đặt hạn". Tick ô vuông trước tên việc → gạch ngang, "Xong 14/12/2026 · Thử Sản Xuất", "100% hoàn thành".
- Chặn / lưu ý: nút "Bộ nhiệm vụ" mở hộp chọn bộ việc có sẵn — hiện "Chưa có bộ." ở mọi phân loại; "Chỉ quản trị hệ sinh thái sửa được bộ nhiệm vụ."
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (SX #47)

### Chuyển lệnh sang giai đoạn sau
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → khung "Tiến trình" trên đầu → bấm chấm tròn của giai đoạn muốn tới ("Bóc tách kỹ thuật", "Gia công", "Kiểm tra chất lượng", "Hoàn thành – đóng gói")
- Điền gì: —
- Thấy gì khi xong: chấm cũ thành dấu tích xanh, nhãn dưới tên thẻ đổi (vd. "Kiểm tra chất lượng"), ô "HẠN CỘT · …"; Lịch sử "Chuyển Gia công → Kiểm tra chất lượng".
- Chặn / lưu ý: không hỏi việc còn mở của cột trước.
- Đã thử: lượt 1 Đạt (một lần máy chủ bận) · lượt 2 Đạt (SX #47)

### Kiểm tra chất lượng không đạt — trả về Gia công
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: thẻ đang ở "Kiểm tra chất lượng" → khung "Tiến trình" → bấm lùi chấm "Gia công" → hộp "Lý do lùi về giai đoạn "Gia công"" → ô "Lý do *" → nút "Xác nhận chuyển"
- Điền gì: vd. "[THỬ-V15-X] KTCL không đạt: cạnh dán cánh tủ dưới số 2 bong 5 cm, dán lại"
- Thấy gì khi xong: nhãn thẻ về "Gia công"; Lịch sử "Chuyển Kiểm tra chất lượng → Gia công · Lý do: …".
- Chặn / lưu ý: "Xác nhận chuyển" mờ khi lý do trống. Nếu lưu lỗi (máy chủ bận), lý do đã gõ mất — gõ lại.
- Đã thử: lượt 1 Đạt (lần 3 mới ăn, máy chủ bận) · lượt 2 Đạt (SX #47)

### Yêu cầu vật tư cho lệnh
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → cột trái, mục "Vật tư cần mua" → nút "Yêu cầu vật tư" → khung hiện ngay dưới danh sách vật tư (cuộn cột trái xuống) → chọn vật tư hoặc để "— Vật tư ngoài danh mục (gõ tên) —" → điền → nút "Gửi yêu cầu"
- Điền gì: "Tên vật tư" (vd. "[THỬ-V15-X] Ván MDF chống ẩm 17 mm"), "Số lượng" 6, "ĐVT" tấm, ngày cần gõ tay 16/12/2026; "+ Dòng" để thêm dòng
- Thấy gì khi xong: dòng mới trong "Vật tư cần mua": "6 tấm · Chờ mua · cần 16/12/2026 · Thử Sản Xuất". Khi Thu mua đặt hàng, dòng đổi thành "Đã đặt · DM-00012 · NCC xác nhận". Chú thích dưới nút: "Người mua hàng của công ty được báo; bạn được báo khi đặt mua và khi vật tư về."
- Chặn / lưu ý: danh mục vật tư hiện chỉ có "ZZTEST-CT01 · Tủ bếp dưới (thử chứng từ)". Thiết bị trong báo giá (máy hút mùi, bếp từ) đã tự thành dòng "Chờ mua" khi Sale bàn giao. Nếu Thu mua huỷ đơn, dòng thành "Tạm dừng" và chuông báo "… Vẫn cần thì bấm "Mua tiếp"…" → bấm "Mua tiếp" cạnh dòng đó, dòng về "Chờ mua" (đã thử 11:35, #47).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt ("[THỬ-V15-X] Nẹp nhôm chân tủ" 2 cây) (SX #47)

### Đổi hạn chót lệnh sản xuất (gia hạn / kéo sớm)
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → ô "THÔNG TIN" → "Sửa" → ô "Hạn chót" gõ ngày mới → rời ô (Tab) → hộp hiện ra → điền → nút xác nhận → "Xong"
  - Ngày **muộn hơn**: hộp "Gia hạn" → chọn "Bên gây trễ *" (Khách / Nội bộ / Bên thứ ba) → "Lý do *" → nút "Gia hạn"
  - Ngày **sớm hơn**: hộp "Kéo sớm hạn" → "Lý do *" → nút "Kéo sớm hạn"
- Điền gì: vd. Hạn chót 22/12/2026, "Nội bộ", "[THỬ-V15-X] KTCL không đạt, dán lại cạnh cánh số 2 mất thêm 1 ngày"
- Thấy gì khi xong: hộp ghi "Hạn 21/12/2026 → 22/12/2026"; sau lưu "Hạn chót 22/12/2026 · hạn riêng của thẻ"; Lịch sử "Hạn chót: 21/12/2026 → 22/12/2026 · Lý do: Gia hạn (nội bộ): …"; trang Hạn → "Lịch sử gia hạn" có dòng mới ("+1 ngày" / "−1 ngày").
- Chặn / lưu ý: thẻ **không hiện hạn gốc** — xem trong Lịch sử. Sau gia hạn ô "HẠN CỘT" thành "Chưa có · thẻ ghi 22/12" và "XƯỞNG XONG" không tự đổi.
- Đã thử: lượt 1 Đạt (gia hạn 21→22/12) · lượt 2 Đạt (kéo sớm 22→21/12) (SX #47)

### Bình luận trên thẻ SX và @nhắc Sale
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → tab "Bình luận" → ô "Aa — @ nhắc tên, / lệnh nhanh" → gõ chữ, gõ "@" và vài chữ đầu tên (vd. "@Th") → chọn tên trong danh sách hiện ra → nút gửi (mũi tên, bên phải ô)
- Điền gì: vd. "[THỬ-V15-X] #47 đang Gia công, hạn xưởng 21/12. … @Thử Sale nhờ biết."
- Thấy gì khi xong: bong bóng xanh dưới nhãn "Hôm nay" kèm giờ; tab thành "Bình luận (1)"; tên @ tô nền.
- Chặn / lưu ý: chỉ gõ "@" thì có thẻ chỉ hiện "Tất cả — người phụ trách và người tham gia" (#47); gõ thêm chữ mới ra tên. Danh sách @ chỉ gồm người của thẻ (#44: Nguyễn Quản Trị, Thử Sale). **Không có Thử Lắp Đặt.**
- Đã thử: lượt 1 Đạt (#44) · lượt 2 Đạt (#47)

### Tạo lịch hẹn từ thẻ SX
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → nút "Thao tác" (góc phải trên) → "Lịch hẹn" → khung "Lịch hẹn" (mở ở tab "Phát sinh") → điền → nút "Tạo lịch hẹn"
- Điền gì: "Tiêu đề *" (sẵn tên thẻ, sửa được), "Ngày *" gõ tay dạng 17/12/2026; tuỳ chọn: "Người phụ trách" (mặc định "— Tôi —"), "Loại sự kiện" (Lắp đặt / Khảo sát / Bàn giao / Bảo hành / Gặp khách), "Giờ bắt đầu", "Giờ kết thúc", "Địa điểm"
- Thấy gì khi xong: mục "Lịch hẹn" của tab Phát sinh có dòng "#22 [THỬ-V15-X] Hẹn khách xem mẫu cánh tủ áo tại xưởng · Lên lịch · Thử Sản Xuất · hẹn 17/12/2026 · Loại sự kiện: Gặp khách · Giờ bắt đầu: 09:00 · Địa điểm: …". Không có thông báo nổi.
- Chặn / lưu ý: nút "Thôi" để bỏ. Menu "Thao tác" còn: Đơn phát sinh, Đổi phụ trách, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ.
- Đã thử: lượt 1 Đạt (#44 → #22) · lượt 2 Đạt (#47 → #30, 18/12 14:00)

### Xem lịch hẹn của xưởng trên lịch tháng
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Trang chủ → ô "Sự kiện – Lịch lắp đặt" → "Vào phân hệ →" → tab "Lịch" → bấm tên sự kiện trong ô ngày
- Điền gì: —
- Thấy gì khi xong: lịch "Tháng 12, 2026", sự kiện nằm đúng ngày (#22 ở 17, #30 ở 18). Bấm vào mở thẻ sự kiện: tiến trình Lên lịch → Đã xác nhận → Đang thực hiện → Hoàn thành, "Hạn thẻ: 17/12/2026 · còn 3 ngày".
- Chặn / lưu ý: phân hệ mở lại ở tab xem lần trước (có khi là "Danh sách") — bấm tab "Lịch". Xưởng **chỉ thấy lịch hẹn mình tạo**: sự kiện "Lắp đặt" (#26, 23/12) và "Hoàn thiện SX" (#27, 21/12) của M1 do Sale phụ trách **không hiện**. Ngày lắp xem trên thẻ SX (ô "LẮP ĐẶT") hoặc Kế hoạch sản xuất.
- Đã thử: lượt 1 Đạt (#22) · lượt 2 Đạt (#22, #30)

### Xem kế hoạch sản xuất theo ngày
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Sản xuất → menu trái "Kế hoạch sản xuất" → nút "<" / ">" đổi tuần, "Tuần này" quay về; cuộn xuống xem tuần thứ hai; bấm thẻ để mở
- Điền gì: —
- Thấy gì khi xong: "14/12/2026 – 27/12/2026 · 30 đơn đã xếp · 11 chưa xếp"; cột trái "Chưa xếp lịch", mỗi ngày một cột có đếm x/3 (ô "Sức làm 3 đơn / ngày"); thẻ ghi "Lắp dd/mm". #47 ở "T2 21/12" ("Lắp 23/12"), #44 ở "T6 18/12".
- Chặn / lưu ý: kéo thẻ sang ngày khác để đổi ngày xưởng xong (vòng 13 kéo được; vòng này không kéo).
- Đã thử: lượt 1 Đạt · lượt 2 Đạt (#44, #47)

### Xem lịch sử gia hạn của các thẻ
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: Sản xuất → menu trái "Hạn" (mở trang Dự án › Hạn) → tab "Lịch sử gia hạn" → chọn "30 ngày" / "90 ngày" / "1 năm"
- Điền gì: —
- Thấy gì khi xong: bốn ô đếm theo bên gây trễ (KHÁCH, NỘI BỘ, BÊN THỨ BA, KHÔNG GHI) và bảng Lúc · Thẻ · Loại · Từ → sang · Bên gây trễ · Người đổi · Lý do; vd. "11:17 #47 … Kéo sớm hạn · 22/12/2026 → 21/12/2026 −1 ngày" và "10:51 #47 … Gia hạn · 21/12/2026 → 22/12/2026 +1 ngày · Nội bộ".
- Chặn / lưu ý: trang tải chậm; nếu hiện "Máy chủ đang bận…" bấm "Tải lại" sau 1 phút. Tab "Sắp tới" liệt kê hạn thẻ theo 7 / 30 ngày, có nhóm "QUÁ HẠN".
- Đã thử: lượt 1 Đạt (#45) · lượt 2 Đạt (#47)

### Bàn giao Lắp đặt từ thẻ SX
- Ai làm: Quản đốc xưởng · Địa chỉ thử: xuong.localhost:5174
- Đường: mở thẻ SX → tab "Phát sinh" → khung "Hành trình deal" → ô Lắp đặt, nút "+ Bàn giao Lắp đặt" → hộp "Bàn giao Lắp đặt" → điền → nút "Bàn giao"
- Điền gì: "Đơn vị lắp đặt" (Công ty Nhôm Kính Phúc Đạt), "Người lắp nhận lệnh *" chọn **Thử Lắp Đặt**, "Ngày giao hàng *" gõ tay 22/12/2026 (gợi ý "Ngày lắp theo deal: 23/12/2026."), "Giờ lấy hàng" 08:00, "Ghi chú vận chuyển" (tuỳ chọn)
- Thấy gì khi xong: tải lại thẻ → cột trái "Lắp đặt: #9 [THỬ-V15-M1] … · Tiếp nhận", "Lấy hàng: 22/12/2026 chờ nhận"; ô trên đầu "LẤY HÀNG 22/12 08:00"; Hành trình deal ô Lắp đặt "#9 … Tiếp nhận · Hạn 22/12/2026 · Thử Lắp Đặt"; nút "+ Bàn giao Lắp đặt" biến mất; có thêm sự kiện "Lấy hàng" ngày 22/12.
- Chặn / lưu ý: từ 577 ô người lắp **để trống "— Chọn người lắp —"**, dưới có dòng vàng "Chọn người lắp để bàn giao."; chưa chọn người hoặc chưa có ngày giao thì nút "Bàn giao" mờ. Danh sách chỉ còn người được chuyển cột Lắp đặt (Phúc Đạt: 17 người, không có Sale / Quản đốc). Bấm "Bàn giao" một lần, hộp tự đóng sau vài giây. Thẻ SX đã có Lắp đặt thì không còn nút. Thẻ xưởng tự tạo (không deal) vẫn bàn giao được, ô ngày ghi "Ngày lắp theo deal: chưa hẹn." Xưởng không mở được thẻ Lắp đặt.
- Đã thử: lượt 1 Lỗi · lượt 2 Lỗi (ô người trống, trước khi áp lại 566/573/574) · lượt 3 Đạt 14:55 (SX #47 → Lắp đặt #9) · lượt 4 Đạt 17:27 sau 577 (SX #35 → Lắp đặt #11, hộp tự đóng, không chữ đỏ)
