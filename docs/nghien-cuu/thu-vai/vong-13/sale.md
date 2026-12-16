# Vòng 13 — Sale (Thử Sale, `sale.localhost:5174`)

Lượt 1 vai **Kinh doanh**, lượt 2 vai **Admin kinh doanh**. Công ty Nhôm Kính Phúc Đạt. Claude in Chrome, chỉ bấm giao diện. Ngày 12/12/2026.

Đơn chung: N1 deal #473 → SX #45 · N2 #474 → SX #43, Lắp đặt #6 · N3 #475 → SX #44 + SX #46 (phát sinh) · N4 #476 → SX #2 ở Metalla. Lead thua S10: #477.
CSDL dev nghẽn từ ~22:30 (mở thẻ 10–30 giây, băng "Máy chủ đang bận"); không quá 15 phút liền nên không dừng.

## S0 — Dựng 4 đơn chung · Lượt 1 / Kinh doanh · N1–N4

**Diễn biến**
1. Mỗi đơn: CRM → Tạo thẻ (tiêu đề, SĐT giả) → khối Khách hàng → Gắn khách → Tạo khách mới (tên giả + SĐT) → Thao tác → Sang Deal (gõ địa chỉ giả, gõ lại Tên Deal vì hộp thay theo mẫu, Khu vực TP.HCM).
2. Báo giá · Hoá đơn → Mở → dòng hàng (S1) → Lưu dòng hàng → Tạo báo giá → Đợt thanh toán → Sửa (S2) → Lập đơn → Lập hoá đơn → mở hoá đơn → Khoản thu: ghi cọc đúng đợt.
3. Thao tác → Lịch hẹn (S3, N1 và N2).
4. Bấm bước "Đã ký hợp đồng" → "Còn thiếu 5 việc bắt buộc, 6 việc khác" → Vẫn chuyển → hộp "Còn việc chặn": Xong 4 việc không cần tệp; "Hình ảnh thực tế" đòi Phiếu khảo sát có Ảnh hiện trạng bắt buộc → **N1 kẹt** (Chrome không chọn được tệp). Bình luận @Nguyễn Quản Trị 22:06, đánh thức PM.
5. PM tắt "Bắt buộc" ảnh. N2–N4 tạo phiếu sau đó nên không còn dấu * → điền phiếu → "Đã xong việc chặn" → Chuyển tiếp → pipeline Khách hàng / Sản xuất. N1: việc cũ vẫn đòi ảnh (giữ luật lúc sinh) → xoá việc có lý do → bấm bước "Đã Khảo sát" → việc sinh lại không bắt buộc ảnh → điền lại → chốt được (22:4x).
6. Thao tác → Kế hoạch SX & VC/LĐ (S4) → Bàn giao Sản xuất. Tải lại → tab Phát sinh → Hành trình deal thấy số thẻ SX.
7. Bình luận mỗi deal ghi mã thẻ; đánh thức PM sau N2 và sau cả 4.

**Kết cục:** **Đạt một phần.** Cả 4 đơn tới xưởng (N4 sang xưởng Metalla). N1 kẹt cổng ảnh ~40 phút, cần PM sửa cấu hình rồi Sale tự xoá – sinh lại việc. Không @ được Xưởng / Lắp đặt (xem S4).
**Chức năng dùng:** Tạo thẻ, Gắn khách, Sang Deal, Báo giá / Đơn / Hoá đơn, Khoản thu, cổng chuyển giai đoạn, Phiếu khảo sát, xoá việc bắt buộc, Kế hoạch SX & VC/LĐ, Bình luận.
**Hướng dẫn "?":** không mở.
**Chưa giải được**
- Việc sinh trước khi đổi bộ nhiệm vụ giữ luật cũ (đòi ảnh); muốn theo luật mới phải xoá việc rồi đi lùi / tới để sinh lại, phiếu đã điền mất — *gây phiền* (lặp v12).
- Phiếu khảo sát là mẫu tủ bếp cho mọi ngành (Loại tủ: chữ I / L / U…, "Có thường xuyên nấu"): cửa nhôm, tủ áo, cơ khí phải chọn "Khác" + ghi rõ — **thiếu cấu hình ngành**, *nhỏ*.
- Hộp Sang Deal vẫn thay Tên Deal theo mẫu — *nhỏ*, lặp v10–v12.
- Bấm bước "Đã Khảo sát" nhảy 2 bước không hỏi — *nhỏ*.
- Nháp phiếu khảo sát giữ được khi mở lại (v10 bị mất) — **đã khỏi**.
**Đề xuất:** khi bộ nhiệm vụ bỏ "Bắt buộc", việc đang mở chưa xong cũng theo luật mới (hoặc nút "Áp luật mới" trên việc). Giữ như cũ: việc giữ luật lúc sinh, kèm câu báo "Việc này sinh theo mẫu cũ — xoá để sinh lại".
**Trao đổi:** bình luận #473 22:06 → PM sửa cấu hình (thấy qua việc phiếu N2 hết dấu *, không có bình luận trả lời). Tin SendMessage của PM báo đã bỏ "Bắt buộc" tới Sale **sau khi** Sale đã tự gỡ và chốt N1 (sau 23:1x) — tin tới trễ, không qua Bình luận. Bình luận S0 ở #473 22:45, #474 22:2x (+ SX #43), #475 22:33, #476 22:39. Đánh thức PM 3 lần bằng SendMessage.

## S1 — Báo giá mỗi ngành · Lượt 1 / Kinh doanh · N1–N4

**Diễn biến**
1. Ô tìm hàng: danh mục vẫn chỉ có "ZZTEST-CT01 Tủ bếp dưới (thử chứng từ)" 2,6 tr/m → N1 dùng nó cho tủ dưới, còn lại "Dòng tự nhập".
2. N1 (mét dài): tủ dưới 3,2 m × 2,6 tr; tủ trên 2,4 md × 4 tr; đá 3,2 md × 2,5 tr; bản lề 10 cái, mở rộng dòng (▾) → tick "Hàng tặng" → thành tiền "Tặng". VAT 8% từng dòng → 25.920.000 + 2.073.600 = **27.993.600** (BG-00040). Đúng.
3. N2 (m²): cửa đi SL 1,98 m² (0,9 × 2,2 tự nhân); cửa sổ SL 1,68 m² + ô **Hệ số = 2** (dòng mở rộng) → 10.080.000, hiện "× 2" dưới SL; vách 2 m²; khoá 2 bộ → 22.010.000 + 1.760.800 = **23.770.800** (BG-00041). Đúng.
4. N3 (bộ): tủ áo 18 tr + kệ tivi 7 tr, VAT 0 → **25.000.000** (BG-00042).
5. N4 (doanh nghiệp): Sửa khách → ô "Tên công ty (xuất hoá đơn)" + "Mã số thuế" → lan can 12 md × 1,5 tr + cổng 15 tr, VAT 8% → 33.000.000 + 2.640.000 = **35.640.000** (BG-00043).
6. Lập đơn / hoá đơn: DH và HD cùng tổng với BG cả 4 đơn; hoá đơn in đúng dòng, quy cách, "Tặng", "× 2". Mở lại hoá đơn / khối báo giá: không đổi.

**Kết cục:** **Đạt.**
**Chức năng dùng:** Dòng hàng & báo giá, Dòng tự nhập, dòng mở rộng (Hàng tặng, Hệ số), VAT dòng, Tạo báo giá, Lập đơn, Lập hoá đơn.
**Hướng dẫn "?":** không mở.
**Chưa giải được**
- Không có ô dài × rộng cho hàng tính m² — phải tự nhân, ghi kích thước vào Quy cách — *nhỏ*.
- Ô Quy cách là chữ tự do; mẫu quy cách 563 không hiện với hàng tự nhập — *nhỏ* (danh mục thử gần như trống).
- Bấm "Dòng tự nhập" lần hai: hộp tự cuộn, con trỏ không nằm ở dòng mới, gõ rơi vào ô khác của dòng trước — *gây phiền* (phải sửa cả dòng).
**Đề xuất:** dòng mới tự đặt con trỏ vào ô Tên hàng của dòng đó; ĐVT m² thì hiện thêm hai ô Dài, Rộng. Giữ như cũ: SL gõ tay.
**Trao đổi:** không cần.

## S2 — Đợt thanh toán, thu cọc · Lượt 1 / Kinh doanh · N1–N4

**Diễn biến**
1. Đợt (nhập số tiền, không có %): N1 cọc 13.996.800 (14/12) · nghiệm thu 13.996.800 (không hạn); N2 7.131.240 (14/12) · 14.262.480 (20/12) · 2.377.080 (không hạn); N3 12,5 tr (14/12) · 12,5 tr (22/12); N4 14.256.000 (14/12) · 21.384.000 (22/12). Tổng đợt = tổng hoá đơn.
2. Mỗi hoá đơn → Khoản thu: ô số tiền mặc định **cả công nợ**, Đợt "Không theo đợt"; chọn đợt Đặt cọc **không** đổi số tiền → gõ tay → Ghi khoản thu. Đợt hiện "13.996.800 / 13.996.800", hoá đơn "Thu một phần".
3. Công nợ → tìm "V13": còn 13.996.800 / 16.639.560 / 12.500.000 / 21.384.000, khớp deal.

**Kết cục:** **Đạt một phần.** Số đúng ở deal và Công nợ.
**Chưa giải được**
- Ô số tiền khoản thu mặc định cả nợ, chọn đợt không điền số của đợt — dễ ghi lệch — *gây phiền* (lặp v10–v12).
- Không nhập đợt theo % — *nhỏ*.
- Công nợ "Hạn TT sớm nhất" = hạn hoá đơn mặc định 19/12 cho cả 4 đơn, không theo hạn đợt: đợt nghiệm thu "không hạn" vẫn có thể bị đếm quá hạn từ 20/12 — *gây phiền* (Kế toán K2 kiểm).
**Đề xuất:** chọn đợt → tự điền số còn thiếu của đợt; hạn hoá đơn lấy theo đợt chưa thu sớm nhất. Giữ như cũ: hạn hoá đơn +7 ngày.
**Trao đổi:** không cần.

## S3 — Lịch hẹn khảo sát · Lượt 1 / Kinh doanh · N1, N2

**Diễn biến:** Thao tác → Lịch hẹn → form hiện trong tab Phát sinh (tiêu đề tự "tên deal – tên khách", địa điểm tự lấy địa chỉ khách) → tiêu đề, ngày 14/12, Loại Khảo sát, 09:00–10:00 (N2 14:00–15:00) → Tạo lịch hẹn → #11, #12 "Lên lịch". Trang Sự kiện tháng 12 hiện cả hai ở 14/12, kèm lịch "Hoàn thiện SX" / "Lắp đặt" tự sinh sau bàn giao.
**Kết cục:** **Đạt một phần.** Việc "Tạo sự kiện" (bắt buộc ở bước Chờ khảo sát) **không tự xong** sau khi tạo lịch hẹn; vẫn phải bấm Xong tay ở cổng.
**Chưa giải được:** việc "Tạo sự kiện" không nối với lịch hẹn của deal — *nhỏ*.
**Đề xuất:** tạo lịch hẹn loại Khảo sát trên deal thì việc "Tạo sự kiện" tự xong. Giữ như cũ: bấm Xong tay.

## S4 — Bàn giao SX · Lượt 1 / Kinh doanh · N1–N4

**Diễn biến**
1. Thao tác → Kế hoạch SX & VC/LĐ: Xưởng (Phúc Đạt / Hucabi / Metalla), Phân loại (Tủ bếp / Cửa / Cánh kính / Khác), Ngày lắp (bấm lịch), tick "Đã kiểm tra" → Bàn giao Sản xuất → băng xanh "Đã bàn giao Sản xuất".
2. N1 Tủ bếp lắp 23/12 → SX #45; N2 Cửa 21/12 → SX #43; N3 **Khác** (không có Tủ áo) 22/12 → SX #44; N4 **Metalla**, **Khác** (không có Cơ khí) 22/12 → **SX #2** (số theo Metalla).
3. Thẻ SX mới: Phụ trách **"Chưa giao"**, chưa có việc, "Cọc: Đã thu" (không số). Hành trình deal vẫn hiện "+ Bàn giao Sản xuất" tới khi tải lại trang.
4. Bình luận @ trên deal: gợi ý chỉ "Tất cả", Nguyễn Quản Trị, đôi khi Thử Kế Toán — **không có Thử Sản Xuất, Thử Lắp Đặt** (ở #476 cả Thử Kế Toán cũng không). Trên thẻ SX: Sale chỉ "Xem", không thêm thành viên, @ chỉ "Tất cả". Sale nhờ PM báo xưởng.
5. Xưởng vẫn biết qua danh sách / thông báo công ty: chuông Sale nhận "Công ty Nhôm Kính Phúc Đạt đã tiếp nhận SX #43 / #44 / #45" lúc 22:30–22:45.

**Kết cục:** **Lỗi — gây phiền.** Thẻ SX sinh ra không có người phụ trách; Sale không @ được xưởng. Bàn giao chéo công ty sang Metalla **được** (xưởng Phúc Đạt không thấy thẻ Metalla — đúng cách ly).
**Chưa giải được**
- Không @ được Xưởng / Lắp đặt từ deal hoặc thẻ SX — *gây phiền* (lặp v12).
- Phân loại chỉ 4 loại: tủ áo, cơ khí phải chọn "Khác" — **thiếu cấu hình ngành**, *nhỏ*.
- Đội lắp chỉ "Xưởng chọn sau" / Phúc Đạt, kể cả khi xưởng là Metalla — *nhỏ* (chưa rõ đúng ý).
- N3: hộp hiện "Hoàn thiện 20/12" (Chủ nhật), lịch #16 lại ghi 19/12 rồi 18/12 — hai chỗ lệch — *nhỏ*.
**Đề xuất:** bàn giao SX thì tự giao phụ trách = quản đốc xưởng (hoặc bắt chọn); gợi ý @ trên deal gồm phụ trách các thẻ SX / LĐ của deal. Giữ như cũ: thẻ "Chưa giao", xưởng tự nhận.
**Trao đổi:** bình luận ở deal + SX #43; PM đánh thức Xưởng thay (ghi chú PM).

## S5 — N2 thu đợt "trước giao" sau khi cổng chặn · Lượt 1 / Kinh doanh · N2

**Diễn biến:** Xưởng xong SX #43 (22:41) nhưng hộp Bàn giao Lắp đặt trống người lắp (lỗi môi trường 573) → xưởng nhờ Sale. Sale lập Lắp đặt từ deal #474: Kế hoạch SX & VC/LĐ → Đội lắp Phúc Đạt → hiện "Lấy hàng *" → 21/12 Sáng 08:00 + ghi chú → Lưu kế hoạch → "Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo" → **Lắp đặt #6** (Tiếp nhận, hạn 21/12, Chưa giao; Sale chỉ xem tóm tắt).
Đội lắp báo (lap-dat.md) **không thấy #6 ở đâu, không có chuông**. Sale không đổi phụ trách được → bình luận @Nguyễn Quản Trị ở #474 (23:0x) nhờ giao.
**Thử lại (lượt 2 / Admin kinh doanh, 23:16–23:27):** PM **bật cổng giao hàng ở cột Vận chuyển** (cổng đang tắt trong cấu hình); đội lắp lùi #6 về Lên lịch giao rồi bấm Vận chuyển → **bị chặn**: "chưa qua cổng giao hàng Vận chuyển: đợt Trước giao hàng (hạn 20/12/2026) chưa thu đủ"; thẻ #6 hiện dòng "Cổng giao hàng chưa đạt: đợt 'Trước giao hàng' (hạn 20/12/2026) chưa thu đủ". Sale mở HD-00062 → Khoản thu → đợt "Trước giao hàng (14.262.480 đ)" → gõ tay 14.262.480 (ô vẫn điền sẵn cả nợ) → Ghi → đã thu 21.393.720, còn 2.377.080. Tải lại #6: **"Cổng giao hàng: đã thu đủ các đợt tới hạn"** (không cần ghi đè). Báo đội lắp ở bình luận #6 23:27, đánh thức L; việc kéo qua cổng chờ L ghi.
**Kết cục (sau thử lại):** **Đạt một phần.** Cổng chặn đúng, câu báo nêu rõ đợt và hạn, thu đủ thì mở không cần ghi đè. Thiếu: cổng **tắt sẵn** trong cấu hình nên lần đầu đội lắp đi thẳng tới Lắp đặt không ai biết — *gây phiền* (nên bật mặc định hoặc cảnh báo khi tắt).
**Kết cục lần đầu (lượt 1, giữ để đối chiếu):** **Lỗi — gây phiền (rủi ro tiền).** Sau khi PM giao #6 cho Thử Lắp Đặt, đội lắp kéo #6 Tiếp nhận → Lên lịch giao → Vận chuyển → Lắp đặt (23:09) **không bị cổng giao hàng chặn**, dù đợt "Trước giao hàng" 14.262.480 (hạn 20/12) chưa thu đồng nào. Không thử được vế "cổng mở sau khi thu đủ" vì cổng không đóng. Đoán: cổng chỉ xét đợt đã tới hạn. Sale chưa ghi thu đợt này để giữ hiện trạng.
- Chuông Sale: "Thử Lắp Đặt thêm bạn vào [Lắp đặt #6] — vai Tham gia" (23:10) rồi tin L3 (23:11) → bấm mở đúng #6 (lần đầu bấm nhầm khung "Đề nghị đổi hạn" ở trên cùng chuông, mở #287 cũ). Là thành viên thì Sale mở được thẻ LĐ và @ Thử Lắp Đặt. Trả lời ở #6 23:13, đánh thức L.
**Chưa giải được:** thẻ LĐ lập từ deal "Chưa giao", hộp của Sale không có ô chọn người lắp, đội lắp không thấy — **chặn việc** cho L (lặp v10, v12).
**Đề xuất:** hộp Kế hoạch SX & VC/LĐ của Sale có ô "Người lắp nhận lệnh" như hộp của xưởng (573). Giữ như cũ: thẻ chưa giao hiện cho vai Điều phối.
**Trao đổi:** nhận nhờ của Xưởng qua chuông 22:44 (bấm mở đúng SX #43); trả lời ở SX #43 22:55 (@Thử Sản Xuất được vì đã là phụ trách); đánh thức X, L, PM. Tin SendMessage của L tới Sale **trễ** (tới sau khi Sale đã báo lượt 1 xong). Sale thử bấm link "Lắp đặt: #6" trên thẻ SX #43 → chỉ đóng thẻ, không mở được thẻ LĐ (không quyền) → nhắn L một câu: chờ PM giao.
- Ghi chú phụ: vai Kinh doanh xem được danh sách module **Sản xuất** của công ty (13 lệnh, kể cả thẻ của Sale cũ) — chưa rõ đúng ý.

## S6 — N3 khách đổi màu sau khi xưởng tiếp nhận · Lượt 1 / Kinh doanh · N3

**Diễn biến**
1. Xưởng tiếp nhận SX #44 (22:34). Deal #475 → Thao tác → Đơn phát sinh → hộp "Tạo đơn phát sinh" (thẻ SX mới, hạng mục **không giá**) → "Đổi màu cánh tủ áo + mặt kệ tivi" 1 bộ, màu Trắng mờ, ghi chú → Tạo → **"Máy chủ đang bận, chưa tải xong"**. Kiểm ở tab phụ: chưa có → bấm lại → đúng một thẻ **SX #46** (Thử Sản Xuất, hạn 19/12).
2. Tab Phát sinh → Ghi phát sinh → Loại chỉ "Kính có phí / Kính không phí / Thiếu hàng" → chọn tạm "Kính có phí", "Có phí — lập hoá đơn, cộng vào công nợ", 2.000.000 → Lưu → **HD-00065** Chưa thu + việc "Thu tiền phát sinh" giao Nguyễn Quản Trị hạn 18/12.
3. Công nợ N3: 2 hoá đơn, 27.000.000, còn 14.500.000.

**Kết cục:** **Đạt một phần.** Tiền phát sinh vào công nợ đúng; xưởng có thẻ việc riêng không giá. Phần "xưởng không thấy tiền" chờ X6.
**Chưa giải được**
- Đơn phát sinh (cho xưởng) và Ghi phát sinh (tiền) là hai thao tác rời, không nối nhau — dễ quên một — *gây phiền*.
- Loại phát sinh không có "Khách đổi màu / đổi thiết kế" — **thiếu cấu hình**, *nhỏ*.
- Ô "Giá trị" deal vẫn 25 tr sau phát sinh — *nhỏ*.
- Việc thu tiền phát sinh giao cho quản trị, không phải Sale / Kế toán — *nhỏ*.
- "Máy chủ đang bận" khi thực ra chưa lưu (lần này không trùng) — *nhỏ*.
**Đề xuất:** hộp Ghi phát sinh có ô "Tạo đơn phát sinh cho xưởng" (tick) để làm một lần. Giữ như cũ: hai nút riêng.
**Trao đổi:** bình luận [S6] #475 23:09; đánh thức Xưởng.

## S7 — Dời ngày lắp N1 · Lượt 1 / Kinh doanh · N1

**Diễn biến:** deal #473 → khối "Ngày lắp hẹn khách" 23/12 → gõ 24/12 → Tab → hộp "Dời ngày lắp 23 → 24/12": "Sẽ thay đổi: SX #45 · Thử Sản Xuất, Hạn cột 22/12, Hoàn thiện 21/12 → 22/12; phụ trách và người tham gia được báo kèm lý do" → Bên gây trễ Khách + lý do → Đổi ngày lắp (22:51). Lịch hẹn #19 Lắp đặt → 24/12, #20 Hoàn thiện → 22/12. Xưởng ghi (xuong.md) nhận chuông 22:51 kèm lý do. Hiện khối mới "Báo khách lịch mới" (chép tin, kênh Zalo / gọi…, "Đã báo khách").
**Kết cục:** **Đạt một phần.** Xưởng được báo, lịch hẹn dời. Chưa có thẻ Lắp đặt N1 nên chưa kiểm đội lắp.
**Chưa giải được:** khối "Hành trình deal" cùng thẻ vẫn ghi #19 hạn 23/12, #20 hạn 21/12 (khác khối Lịch hẹn ngay dưới) — *nhỏ*; Bình luận không có dòng tự ghi việc dời — *nhỏ* (lặp v12).
**Trao đổi:** xưởng hỏi ở SX #45 "chuông Sale có báo X7?" → Sale trả lời 23:1x: có, 22:49, bấm mở đúng.

## S8 — Hoá đơn VAT theo MST · Lượt 1 / Kinh doanh · N4

**Diễn biến:** Sửa khách → "Tên công ty (xuất hoá đơn)" `[THỬ-V13] Công ty TNHH Thử Mười Ba Bốn`, MST `0100000134` → HD-00064 in "Đơn vị: …" và "Mã số thuế: 0100000134" cạnh tên khách.
**Kết cục:** **Đạt.** Ghi chú: hoá đơn ghi "Chứng từ nội bộ — không thay hoá đơn điện tử".

## S9 — Tìm lại 4 đơn · Lượt 1 / Kinh doanh · N1–N4

**Diễn biến:** ô tìm trên cùng (ghi "Tìm lead / deal theo tên, SĐT, #số"): "0900000131" → **"Không thấy lead / deal nào khớp"**; "Mười Ba" → 4 thẻ; "#475" → đúng thẻ. Ô tìm trong CRM: "0900000132" → gợi ý #474 đúng. Danh sách CRM: 4 deal V13 nằm trong "Xem 28 bản ghi đã kết thúc".
**Kết cục:** **Lỗi — gây phiền.** Ô tìm trên cùng không tìm theo SĐT khách dù chữ gợi ý ghi có.
**Chưa giải được:** deal đã chốt (pipeline Khách hàng) bị coi "đã kết thúc", ẩn khỏi danh sách mặc định — *nhỏ*.
**Đề xuất:** ô tìm trên cùng tìm cả SĐT khách gắn với thẻ.

## S10 — Lead thua vì chê giá · Lượt 1 / Kinh doanh

**Diễn biến:** Tạo thẻ `[THỬ-V13-S10] Khách chê giá — chị Thử S10` (0900000135), hạn 10/12 → #477 "quá 2 ngày" → Thao tác → Mất → hộp "Lý do chuyển sang Mất" (Giá cao / Chọn đơn vị khác / …) → Giá cao → Xác nhận → nhãn "Mất · Kết thúc 12/12", "Lý do thua / huỷ: Giá cao · Mở lại", hạn hết đỏ. Ô QUÁ HẠN giữ 9.
**Kết cục:** **Đạt.** Dải vàng "Thẻ đã kết thúc, còn 12 việc chưa xong" — việc không tự đóng (*nhỏ*, lặp v12).

## S11 — Xem toàn bộ CRM công ty · Lượt 2 / Admin kinh doanh

**Diễn biến:** PM đổi vai (tin 23:1x) → tải lại trang → góc phải ghi "Admin kinh doanh". CRM Danh sách: **425 thẻ mở** (vai Kinh doanh: 13), 408 "Chưa giao", 402 "khách đang chờ" — gồm lead thật từ kênh Facebook / Zalo (không chép tên / SĐT). Bộ lọc → Người phụ trách liệt kê 27 người cả công ty; lọc "Thử Kế Toán" ra 3 thẻ của Kế toán. Menu CRM thêm Báo cáo, KPI, Theo dõi hạn & chăm sóc, Cài đặt CRM. Nghỉ phép: chỉ lịch / đơn của mình; Bảng lương: chỉ "Phiếu lương của tôi".
**Kết cục:** **Đạt.** Thấy hết thẻ công ty; không thấy lương, đơn nghỉ của người khác.
**Chưa giải được:** 408 thẻ "Chưa giao" hiện cùng thẻ đang làm, không có cách nhanh lọc "của nhóm tôi" ngoài Bộ lọc — *nhỏ*.

## S12 — Hỗ trợ báo giá trên deal người khác · Lượt 2 / Admin kinh doanh

**Diễn biến:** để không ghi lên deal thật / deal vòng cũ, tạo thẻ `[THỬ-V13-S12] Deal của người khác — chị Thử Mười Ba Sáu` (0900000136) với Người phụ trách = **Thử Kế Toán** → #478 (Thành viên 2) → Gắn khách giả → Sang Deal (phụ trách giữ Thử Kế Toán) → Báo giá · Hoá đơn → dòng "Kệ giày" 1 bộ 10 tr → Lưu → Tạo báo giá **BG-00044** (23:18). Lịch sử thẻ: các dòng tạo / sửa / chuyển đều ghi **"Thử Sale"** đúng người; **không có dòng nào cho lưu dòng hàng / tạo báo giá**.
**Kết cục:** **Đạt một phần.** Sửa được; Lịch sử ghi đúng người cho thao tác thẻ nhưng bỏ sót báo giá. Ghi chú: thẻ do chính Sale tạo nên chưa phải "deal người khác tự tạo" đúng nghĩa.
**Chưa giải được:** Lịch sử không ghi lưu dòng hàng / tạo báo giá / đợt — *gây phiền* (không truy được ai đổi giá).
**Đề xuất:** ghi dòng "Lưu dòng hàng: tổng A → B", "Tạo báo giá BG-x" vào Lịch sử.

## S13 — Huỷ deal người khác có lý do · Lượt 2 / Admin kinh doanh

**Diễn biến:** #478 → Thao tác → Thua → hộp "Lý do chuyển sang Thua" → "Chọn đơn vị khác" → Xác nhận → nhãn "Thua · Kết thúc 12/12", "Lý do thua / huỷ: Chọn đơn vị khác · Mở lại"; Lịch sử "Thử Sale · 23:19 Chuyển Deal mới → Thua · Lý do…". Bình luận: gợi ý @ **không có cả người phụ trách** Thử Kế Toán (chỉ "Tất cả", Nguyễn Quản Trị) → dùng "@Tất cả" nhờ Kế toán xem chuông có báo việc Thua; đánh thức K.
**Kết cục:** **Đạt một phần** — làm được. Kế toán ghi (ke-toan-kho.md, phụ lục): chuông có "Bạn được giao #478 … bởi Thử Sale" + 5 tin việc mới, **không có tin báo deal Thua**; nhưng lúc đó tài khoản đã đổi sang vai Mua hàng (không có CRM) nên không chắc. Thêm: Sale giao được deal cho người **không có quyền CRM**; người đó bấm tin "được giao" thì trang im lặng — *gây phiền*. Chốt (chiều ngược) không thử vì thẻ phải qua cổng việc như S0.

## S14 — Vào Nhân sự, Lương, Phân quyền · Lượt 2 / Admin kinh doanh

**Diễn biến:** bộ chọn phân hệ có Trang chủ, **Nhân sự**, Dự án, CRM, Sản xuất, Lắp đặt – Vận chuyển, **Kế toán**, **Hệ thống**.
- Nhân sự → Danh sách nhân viên: mở được, **27 người, có email công việc**, phòng ban, vai trò. Bấm một hồ sơ (Thử Kế Toán) → trang hồ sơ đủ tab (Tổng quan, Hợp đồng & Lương, Thuế & Người phụ thuộc, Quyền truy cập, Quá trình công tác); khối "Phân quyền & Quản trị bảo mật" hiện vai và **quyền riêng của người đó** (vd. "+ Xem lương & thông tin riêng"). Không thấy số lương, CCCD; không có nút thêm / bớt quyền.
- Bảng lương & phiếu lương: chỉ "Phiếu lương của tôi". Nghỉ phép: chỉ của mình.
- Hệ thống → Phân quyền & Vai trò: mở được ma trận quyền, băng "Chỉ quản trị hệ sinh thái mới sửa được ma trận quyền — bạn đang xem ở chế độ chỉ đọc". Menu còn Cấu hình công ty, Quy trình liên module, Thùng rác.
**Kết cục:** **Lỗi — gây phiền.** Không bị chặn và menu vẫn hiện; lương bị giấu đúng, phân quyền chỉ đọc, nhưng Admin kinh doanh xem được danh bạ cả công ty và chi tiết quyền riêng của từng người.
**Đề xuất:** vai không có quyền Nhân sự thì ẩn phân hệ Nhân sự / Hệ thống (trừ "Phiếu lương của tôi", "Nghỉ phép của tôi" đưa ra menu cá nhân). Giữ như cũ: xem chỉ đọc, ẩn khối "Quyền riêng" khi không phải quản trị.

## Việc hộ PM (lượt 2 / Admin kinh doanh, 23:3x)
- PM nhờ lập Lắp đặt từ deal cho N1, N3 (lỗi môi trường 573 ở hộp của xưởng). Thao tác → Kế hoạch SX & VC/LĐ → Đội lắp = Công ty Nhôm Kính Phúc Đạt → Lấy hàng → Lưu kế hoạch → "đội lắp được báo".
  - N1 #473: lấy hàng 23/12 08:00, lắp 24/12 → **Lắp đặt #7** (Tiếp nhận, Chưa giao, hạn 23/12).
  - N3 #475: lấy hàng 21/12 08:00, lắp 22/12 → **Lắp đặt #8** (Tiếp nhận, Chưa giao). Hộp liệt kê cả SX #44 và SX #46 (phát sinh).
  - N4 #476 (Metalla): hộp hiện SX #2 "Chờ tiếp nhận" (chưa ai ở Metalla nhận) kèm nút **"Đổi xưởng / loại"** (N1–N3 xưởng đã nhận thì không có nút, chỉ có câu "nhờ phụ trách xưởng bấm Đổi xưởng / loại"); Đội lắp chỉ "Xưởng chọn sau" / Phúc Đạt (không có đội lắp Metalla). Không lưu. Bấm Esc đóng luôn cả hộp và thẻ (lặp v12).
  - Bình luận ở #473 (23:37) và #475 (23:38) @Nguyễn Quản Trị nhờ giao #7, #8 cho Thử Lắp Đặt; đánh thức PM.
- Ô Đội lắp trong hộp này không bắt được bằng công cụ tìm phần tử nhiều lần (máy chủ chậm) — chọn bằng bàn phím được; không ảnh hưởng người dùng thật.

## Việc hộ vai khác (lượt 1)
- **K3 cho Kế toán** (nhờ ở #476 22:29): Sale mở HD-00064 (đã thu cọc) → Sửa hoá đơn → SL lan can 12 → 13 → **lưu luôn, không hỏi lý do** (35,64 → 37,26 tr). Trả về 12 → hộp "Lý do sửa giảm hoá đơn đã thu tiền" ≥ 10 ký tự → về 35,64 tr. Trả lời ở #476 22:47 (không @ được Thử Kế Toán), đánh thức K. Mức: *gây phiền* (sửa tăng hoá đơn đã thu không cần lý do — lặp v12).
- Sale lỡ ghi số tiền đợt vào bình luận thẻ SX #43 → xưởng đọc được (lỗi người viết, xưởng ghi lại).

## Bảng tổng

| # | Lượt / vai | Ngành | Kết cục | Mức |
|---|---|---|---|---|
| S0 | 1 / Kinh doanh | N1–N4 | Đạt một phần | N1 kẹt cổng ảnh (cần PM + xoá việc) |
| S1 | 1 / Kinh doanh | N1–N4 | Đạt | — |
| S2 | 1 / Kinh doanh | N1–N4 | Đạt một phần | gây phiền |
| S3 | 1 / Kinh doanh | N1, N2 | Đạt một phần | nhỏ |
| S4 | 1 / Kinh doanh | N1–N4 | **Lỗi** | gây phiền |
| S5 | 1–2 | N2 | Đạt một phần (lần đầu Lỗi) | cổng tắt sẵn trong cấu hình; LĐ #6 lúc đầu không tới đội lắp (chặn việc cho L) |
| S6 | 1 / Kinh doanh | N3 | Đạt một phần | gây phiền |
| S7 | 1 / Kinh doanh | N1 | Đạt một phần | nhỏ |
| S8 | 1 / Kinh doanh | N4 | Đạt | — |
| S9 | 1 / Kinh doanh | N1–N4 | **Lỗi** | gây phiền |
| S10 | 1 / Kinh doanh | — | Đạt | — |
| S11 | 2 / Admin KD | — | Đạt | — |
| S12 | 2 / Admin KD | — | Đạt một phần | gây phiền |
| S13 | 2 / Admin KD | — | Đạt một phần | chờ K xác nhận chuông |
| S14 | 2 / Admin KD | — | **Lỗi** | gây phiền |

Tổng: **15 tình huống · 4 Đạt · 8 Đạt một phần · 3 Lỗi (S4, S9, S14) · 0 chặn việc phía Sale** (thẻ LĐ #6 không tới đội lắp là chặn việc cho vai Lắp đặt). Thiếu cấu hình ngành: phân loại bàn giao (Tủ áo, Cơ khí), phiếu khảo sát (mẫu tủ bếp cho mọi ngành), loại phát sinh (khách đổi màu).
## 3 chỗ nặng nhất
1. **Cổng giao hàng tắt sẵn trong cấu hình** nên N2 lần đầu được giao khi đợt "Trước giao hàng" chưa thu đồng nào (S5) — bật lên thì chặn đúng, nhưng không ai biết nó đang tắt; cùng chỗ đó, thẻ Lắp đặt Sale lập từ deal "Chưa giao", đội lắp không thấy, không chuông, Sale không đổi được.
2. **Phối hợp giữa vai không đi được qua hệ thống** (S0, S4, S13): @ trên deal không có Xưởng, Lắp đặt, có lúc cả người phụ trách / Kế toán; Sale chỉ "Xem" thẻ SX / LĐ; thẻ SX sinh ra không người phụ trách → mọi báo tin phải nhờ PM.
3. **Truy vết tiền yếu** (K3, S12): sửa **tăng** hoá đơn đã thu tiền lưu luôn không hỏi lý do; Lịch sử thẻ không ghi lưu dòng hàng / tạo báo giá — không biết ai đổi giá khi nào.

## Phụ lục — ghi nháp lượt 1

- N1 deal #473 (lead tạo 21:55). Khách giả `[THỬ-V13-N1] Anh Thử Mười Ba Một` 0900000131, địa chỉ giả "Số 131 đường Thử V13".
  - Hộp Sang Deal lại thay Tên Deal theo mẫu (lặp vòng 10–12), gõ lại.
  - Danh mục hàng vẫn chỉ 1 mặt hàng (ZZTEST-CT01 Tủ bếp dưới 2,6 tr/m). Ô Quy cách là ô chữ tự do (không có mẫu 563 hiện ra).
  - Bấm "Dòng tự nhập" lần 2: hộp tự cuộn, con trỏ không vào dòng mới → gõ rơi vào ô khác, phải sửa lại cả dòng (*nhỏ*).
  - Báo giá BG-00040: 8.320.000 + 9.600.000 + 8.000.000 + bản lề 10 cái "Tặng" (0 đ) = 25.920.000; VAT 8% 2.073.600; tổng 27.993.600. Đúng.
  - Đợt: Đặt cọc 13.996.800 hạn 14/12; Nghiệm thu 13.996.800 không hạn. Không có cách nhập theo % (phải tự tính).
  - DH-00040 → HD-00061 (hạn TT mặc định 19/12) 27.993.600, cùng tổng.
  - Ghi thu: ô số tiền mặc định = cả công nợ, đợt "Không theo đợt"; chọn đợt Đặt cọc **không** tự đổi số tiền (lặp). Gõ 13.996.800 → HD "Thu một phần".
  - S3: Thao tác → Lịch hẹn → form trong tab Phát sinh (tiêu đề tự = tên deal – tên khách, địa điểm tự lấy địa chỉ khách) → lịch hẹn #11 Khảo sát 14/12 09:00–10:00. Việc "Tạo sự kiện" (Chờ khảo sát, Chặn) **không tự xong** theo lịch hẹn.
  - Chốt: hộp "Còn thiếu 5 việc bắt buộc, 6 việc khác" (không còn dòng chưa thu cọc) → Vẫn chuyển → Xong 4 việc (Tạo sự kiện, Hợp đồng, 2D, 3D) không cần tệp; Phiếu khảo sát: địa chỉ không điền sẵn (lặp), điền đủ trừ ảnh → "Đã lưu nháp… còn trống Ảnh hiện trạng". **Kẹt cổng ảnh** → bình luận @Nguyễn Quản Trị + đánh thức PM 22:0x.
- N2 deal #474: tương tự. Hệ số ở dòng mở rộng dùng được cho "2 bộ cửa sổ": SL 1,68 m² × hệ số 2 × 3 tr = 10.080.000, hiện "× 2" dưới SL và trên hoá đơn. Không có ô dài × rộng (phải tự nhân).
  - BG-00041 23.770.800 (22.010.000 + VAT 1.760.800). 3 đợt 7.131.240 (14/12) · 14.262.480 (20/12) · 2.377.080 (không hạn). DH-00041 → HD-00062. Thu cọc 7.131.240.
  - Lịch hẹn #12 Khảo sát 14/12 14:00–15:00.
- N3 deal #475: 2 dòng theo bộ, VAT 0 (khách lẻ). BG-00042 25.000.000, đợt 12,5 tr (14/12) · 12,5 tr (22/12). DH-00042 → HD-00063. Thu cọc 12.500.000.
- N4 deal #476: khách doanh nghiệp; khối Khách hàng → Sửa có ô "Tên công ty (xuất hoá đơn)" + "Mã số thuế" → lưu, hiện trên thẻ. BG-00043 33.000.000 + VAT 2.640.000 = 35.640.000; đợt 14.256.000 (14/12) · 21.384.000 (22/12). DH-00043 → HD-00064: hoá đơn in "Đơn vị: [THỬ-V13] Công ty TNHH…" + "Mã số thuế: 0100000134" (S8 đạt). Thu cọc 14.256.000.
- Cổng chốt N2–N4: PM đã tắt bắt buộc ảnh (không còn *) → 4 việc Xong + phiếu (Loại tủ phải chọn "Khác"+ghi rõ vì phiếu là mẫu tủ bếp cho mọi ngành — thiếu cấu hình ngành) → "Đã xong việc chặn" → Chuyển tiếp → pipeline Khách hàng / Sản xuất (nhãn "Kết thúc 12/12/2026" + dải vàng "Thẻ đã kết thúc, còn 6 việc" — lặp).
- N1: việc ảnh cũ vẫn đòi ảnh (giữ luật lúc sinh, lặp v12). Nháp phiếu lần này **còn giữ** khi mở lại. Xoá việc (hộp cảnh báo + lý do ≥10 ký tự, lý do thành bình luận) → bấm bước "Đã Khảo sát" (nhảy 2 bước không hỏi) → việc sinh lại, phiếu trống, ảnh không bắt buộc → điền lại → chốt được.
- Kế hoạch SX & VC/LĐ: Xưởng (Phúc Đạt / Hucabi / Metalla), Phân loại chỉ 4 loại (Tủ bếp / Cửa / Cánh kính / Khác) → N3 tủ áo, N4 cơ khí phải chọn "Khác" (thiếu cấu hình ngành). Đội lắp chỉ có "Xưởng chọn sau" / Phúc Đạt (kể cả khi xưởng là Metalla).
  - N2 → SX #43 (Cửa, lắp 21/12); N3 → SX #44 (Khác, lắp 22/12; hộp hiện hoàn thiện 20/12 = Chủ nhật, lịch #16 lại ghi 19/12); N4 → **SX #2 của Metalla** (Khác, lắp 22/12; lịch Metalla hiện "Lắp 1" ngày CN 20/12); N1 → SX #45 (Tủ bếp, lắp 23/12).
  - Thẻ SX sinh ra **"Chưa giao"** (không có người phụ trách), chưa có việc (Chưa tiếp nhận). Thẻ SX hiện "Cọc: Đã thu" (không số tiền).
  - Sau bàn giao, "Hành trình deal" vẫn hiện "+ Bàn giao Sản xuất" tới khi tải lại trang (*nhỏ*).
- @ trong bình luận deal chỉ có "Tất cả", Nguyễn Quản Trị, (đôi khi) Thử Kế Toán; **không có Thử Sản Xuất, Thử Lắp Đặt**. Ở N4 cả Thử Kế Toán (người vừa bình luận) cũng không có. Trên thẻ SX Sale chỉ "Xem", không thêm thành viên, @ chỉ "Tất cả". → Sale không báo được xưởng/đội lắp trong hệ thống — *gây phiền*.
- Gõ "@Thử S" (có dấu cách) thì mất gợi ý; phải chọn khi mới gõ "@Thử".
- Máy chủ chậm từ ~22:30: mở thẻ 10–20 giây, băng đỏ "Máy chủ đang bận, chưa tải xong" (đã báo PM qua tin S0).
- K3 hộ Kế toán (nhờ ở #476 22:29): Sale Sửa hoá đơn HD-00064 (đã thu cọc) → SL lan can 12→13 → **lưu luôn, không hỏi lý do** (35,64 → 37,26 tr). Trả về 12 → hộp "Lý do sửa giảm hoá đơn đã thu tiền" ≥10 ký tự → về 35,64 tr. Trả lời ở #476 22:47 (không @ được Thử Kế Toán), đánh thức K.
- S2 Công nợ (tìm "V13"): 4 deal, 112.404.400 tổng, còn 64.520.360; từng deal khớp. Cột "Hạn TT sớm nhất" = 19/12 cho cả 4 (hạn hoá đơn mặc định +7 ngày), không theo hạn đợt (N1 đợt nghiệm thu không hạn vẫn bị gắn 19/12) — rủi ro bị đếm quá hạn từ 20/12.
- S3 Sự kiện: lịch tháng có #11, #12 ngày 14/12; thêm lịch tự sinh "Hoàn thiện SX"/"Lắp đặt" mỗi đơn. Việc "Tạo sự kiện" không tự xong → Đạt một phần.
- S9: ô tìm trên cùng (ghi "Tìm lead / deal theo tên, SĐT, #số") — "0900000131" → "Không thấy lead / deal nào khớp"; "Mười Ba" → 4 thẻ; "#475" → đúng. Ô tìm trong CRM: "0900000132" → gợi ý #474 đúng. Danh sách CRM: 4 deal V13 nằm ở "Xem 28 bản ghi đã kết thúc" (deal đã chốt bị coi là kết thúc).
- S10: lead #477 `[THỬ-V13-S10] Khách chê giá — chị Thử S10` (0900000135) hạn 10/12 (quá 2 ngày) → Thao tác → Mất → hộp lý do (Giá cao…) → thẻ "Mất · Kết thúc 12/12", dòng "Lý do thua / huỷ: Giá cao · Mở lại", hạn hết đỏ; ô QUÁ HẠN giữ 9. Dải vàng "còn 12 việc chưa xong" (việc không tự đóng, lặp). Đạt.
- S7 (22:51): ô "Ngày lắp hẹn khách" 23/12 → 24/12 → Tab → hộp "Dời ngày lắp" (SX #45 · Thử Sản Xuất: hoàn thiện 21→22/12, hạn cột 22/12 giữ), Bên gây trễ Khách + lý do → đổi. Lịch hẹn #19 → 24/12, #20 → 22/12. Nhưng khối Hành trình deal cùng thẻ vẫn ghi #19 hạn 23/12, #20 hạn 21/12 (lệch). Bình luận không có dòng tự ghi (lặp v12). Có khối mới "Báo khách lịch mới" (chép tin, kênh, "Đã báo khách"). Chưa có thẻ Lắp đặt nên chưa kiểm hạn LĐ.
- Chuông Sale (22:5x) nhận đủ tin vai khác: X7-N1 (xưởng cắt sai, gia hạn SX #45 21→22/12, "Sale kiểm giúp chuông Sale có báo" → có), X5-N2 (hộp Bàn giao LĐ trống người lắp: "Đơn vị này chưa có ai có quyền Lắp đặt", nút mờ → nhờ Sale lập LĐ — lỗi môi trường 573), tin tiếp nhận SX #43/#44/#45, đơn mua DM-00007/00008 của SX #43. Bấm tin X5-N2 → mở đúng SX #43.
- Lập LĐ N2 thay xưởng (đường dự phòng 573): deal #474 → Thao tác → Kế hoạch SX & VC/LĐ (khối SX đã khoá, hiện "Đã tiếp nhận · Thử Sản Xuất"; "giao nhầm thì nhờ phụ trách xưởng bấm Đổi xưởng / loại") → Đội lắp = Phúc Đạt → hiện ô "LẤY HÀNG *" + giờ + ghi chú đội lắp → lấy hàng 21/12 Sáng 08:00 (xưởng xin 20/12 nhưng là CN) → "Lưu kế hoạch" → băng xanh "Đã lập kế hoạch lắp đặt với Công ty Nhôm Kính Phúc Đạt — đội lắp được báo" → thẻ **Lắp đặt #6** (Tiếp nhận, hạn 21/12, Chưa giao; Sale chỉ xem tóm tắt). Trả lời ở SX #43 (lúc này @ có Thử Sản Xuất vì đã là phụ trách), đánh thức X và L.
- S6 N3 (23:0x): Thao tác → "Đơn phát sinh" → hộp "Tạo đơn phát sinh" (thẻ SX mới, hạng mục **không giá**, ngày lắp lần 2 trống = theo deal, ghi chú xưởng) → hạng mục "Đổi màu cánh tủ áo + mặt kệ tivi" 1 bộ, màu "Trắng mờ" → Tạo → **"Máy chủ đang bận, chưa tải xong"** (CSDL nghẽn, mở thẻ >30 s). Phần tiền phát sinh phải làm riêng (Phát sinh / báo giá v2) — đơn phát sinh không có ô tiền.
  - Kiểm ở tab phụ (sau ~1 phút): chưa có thẻ → bấm lại "Tạo đơn phát sinh" → hộp đóng → sau tải lại có đúng **một** thẻ SX #46 "Phát sinh — [THỬ-V13-N3]…" (Tiếp nhận lệnh, Thử Sản Xuất, hạn 19/12). Lần 1 thật sự không lưu.
  - Tiền: tab Phát sinh → "Ghi phát sinh" → Loại phát sinh chỉ có **Kính có phí / Kính không phí / Thiếu hàng** (không có "khách đổi màu" — thiếu cấu hình) → chọn tạm "Kính có phí", Tính phí "Có phí — lập hoá đơn, cộng vào công nợ", 2.000.000, ghi chú → Lưu → "Phát sinh (1): Kính có phí · Có phí · 2.000.000 đ · HD-00065 · Chưa thu" + việc "Thu tiền phát sinh" giao **Nguyễn Quản Trị** hạn 18/12 (không phải Sale/Kế toán). Công nợ N3: 2 hoá đơn, 27.000.000, còn 14.500.000 (đúng). Ô "Giá trị" của deal vẫn 25.000.000 (*nhỏ*).
  - Bình luận [S6] #475 23:09, đánh thức Xưởng. Phần "xưởng không thấy tiền" chờ X6.
- Bình luận S0: #473 22:06 (kẹt ảnh) và 22:45 (bàn giao), #474 22:2x + thẻ SX #43, #475 22:33, #476 22:39. Đánh thức PM 3 lần.
