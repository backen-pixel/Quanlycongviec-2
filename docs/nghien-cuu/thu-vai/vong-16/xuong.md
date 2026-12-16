# Vòng 16 — Xưởng (X), Thử Sản Xuất

Phiên thử vai Xưởng, 14/12/2026. Claude in Chrome (Browser 1), tab riêng, `http://xuong.localhost:5174`.
Góc phải "Thử Sản Xuất · Quản đốc xưởng" — đúng vai, đã đăng nhập sẵn. Ô công ty: Công ty Nhôm Kính Phúc Đạt.

## Nhật ký thô

- 17:22 Sản xuất → Danh sách: 31 lệnh đang mở, chưa có thẻ `[THỬ-V16]`.
- 17:23 Tìm thẻ còn nút "+ Bàn giao Lắp đặt" cho X1: #48 (V15-M5) đã có Lắp đặt #10; #45 có #7; #44 có #8; #42 / #41 đi theo Lắp đặt #5 của đơn gốc; #38 có #4; #35 không nối deal (không có ô Bàn giao). **Không còn thẻ SX thử nào chưa bàn giao Lắp đặt** → X1 chờ Sale bàn giao SX một deal V16.
- 17:24 #48: tab Công việc "Chưa có việc nào" (tiếp nhận 11:29 trước 575, không tính cho X2).
- 17:25–17:29 X3 trên #38 (xem dưới).
- 17:29 Nhắn điều phối (SendMessage) nhờ S đưa #38 về Phúc Đạt + xin thẻ SX mới cho X1, X2. Ghi chú `x-xuong-nho-sale-38.md` ở thư mục chung.
- ~17:30 Điều phối báo đã chuyển cho S: đưa #38 về Phúc Đạt; bàn giao SX deal V16 thì nhắn mã thẻ cho X.
- 17:31 X2 phần 1 trên #48: Bộ nhiệm vụ Sản xuất "Chưa có bộ." ở mọi lựa chọn.
- 17:29 Chuông: không có tin nào về việc đổi xưởng / loại cho chính xưởng (tin "đã báo" là cho xưởng mới và Sale).

## Lượt 1

### X2 — Thẻ SX mới nhận: tab Công việc có việc không, ai làm (L1, phần 1 trên #48)

Thẻ: **SX #48** `[THỬ-V15-M5] Tủ áo cánh lùa` (deal #508, Khác, tiếp nhận 11:29 14/12). Thẻ V16 mới chưa có (chờ S).

1. **Diễn biến.** #48 → tab "Công việc": "Chưa có việc nào. Thêm việc cần làm cho thẻ này ở dưới." → "Bộ nhiệm vụ" (17:31): hộp "Bộ nhiệm vụ — Chỉ quản trị hệ sinh thái sửa được bộ nhiệm vụ.", ba ô Công ty / Khu vực / Phân loại, dòng "Pipeline: Mặc định · ưu tiên: công ty → khu vực → loại → dùng chung". Thử lần lượt: Phúc Đạt + Cả công ty + Mọi loại / Tủ bếp / Khác → **"Chưa có bộ."**; "Dùng chung" → **"Chưa có bộ."** (Khu vực chỉ có thêm TP.Hồ Chí Minh.) Tab "Thành viên (2)": Thử Sản Xuất (Phụ trách), Thử Sale (Xem).
2. **Kết cục: Đạt một phần.** Không có việc nào trống người làm, vì **không có việc tự sinh nào**: Sản xuất của Phúc Đạt chưa có bộ việc, cả bộ dùng chung. 575 không có gì để giao cho xưởng.
3. **Chức năng.** Công việc, Bộ nhiệm vụ, Thành viên.
4. **"?"** —
5. **Chưa giải được.** Gây phiền (lặp v13, v15): Sản xuất chưa có bộ việc nào → xưởng phải gõ tay mọi việc; không kiểm được 575 / 576 phía xưởng. Nhỏ: hộp Bộ nhiệm vụ mở ở "Mọi loại" chứ không theo loại của thẻ (thẻ "Khác").
6. **Đề xuất.** Quản trị lập một bộ việc Sản xuất tối thiểu (dùng chung hoặc Phúc Đạt · Tủ bếp) để vòng sau thử được việc tự sinh + giao người. Hộp Bộ nhiệm vụ mở sẵn theo loại thẻ (giữ như cũ: "Mọi loại").
7. **Trao đổi.** —

### X3 — Đổi phân loại / đổi xưởng thẻ SX (567, 568) (L1)

Thẻ: **SX #38** `[THỬ-V11-S] Bếp chữ L — anh Thử S` (deal #421, Phúc Đạt, đã tiếp nhận 10/12, Lắp đặt #4).

1. **Diễn biến.**
   - a) Cột trái → "THÔNG TIN THÊM" → "Sửa" → ô "Phân loại *" là hộp chọn sửa được → chọn "Khác". Dải đỏ trên thẻ, nguyên văn:
     **"Thẻ Sản xuất của deal — đổi phân loại bằng nút "Đổi xưởng / loại" (ghi lý do, báo Sale, thẻ Lắp đặt và bộ việc theo loại mới)"**. Ô tự về "Tủ bếp".
   - b) Ô "Lệnh sản xuất" → nút "Đổi xưởng / loại" → khung vàng ngay trong cột trái: "Đổi xưởng thì xưởng mới phải tiếp nhận lại; việc đã xong giữ lại", ba ô "Xưởng" (Giữ: Công ty Nhôm Kính Phúc Đạt · Công ty Hucabi · Công ty Metalla), "Phân loại" (Giữ · Tủ bếp · Cửa · Cánh kính · Khác), "Lý do *" (gợi ý "Vd: Sale chọn nhầm xưởng"), nút "Thôi" / "Đổi" (mờ khi lý do trống). Chọn "Khác" + lý do → "Đổi" → chữ xanh **"Đã đổi — xưởng và Sale được báo."**; danh sách ghi "Khác"; giữ "Đã tiếp nhận", giữ cột "Tiếp nhận lệnh", giữ việc đã xong (1/1). Lịch sử 17:26: "Sửa trường thông tin · Lý do: Đổi bàn giao Sản xuất: [THỬ-V16-X] X3: …". Đổi lại "Tủ bếp" cùng cách → ăn (Lịch sử 16).
   - c) Thao tác → "Chuyển công ty" → hộp "Chuyển thẻ sang công ty khác", nguyên văn: **"Không có công ty nào nhận được thẻ này. Cần công ty đã dùng module và bạn có quyền sửa thẻ ở công ty đó."**, nút "Chuyển công ty" mờ. Huỷ.
   - d) Thao tác → "Đặt xưởng khác" → hộp khác hẳn: "Tách một phần đơn … sang xưởng khác: xưởng đó nhận thẻ Sản xuất mới kèm hạng mục đã chọn (không giá), ngày lắp theo deal." Huỷ, không tách.
   - e) "Đổi xưởng / loại" → Xưởng "Công ty Hucabi" + lý do → "Đổi" (17:28) → dải đỏ **"Không có quyền xem bản ghi này"**, danh sách Sản xuất còn 0 thẻ khớp. Khung vàng không báo trước là xưởng sẽ mất quyền xem thẻ.
2. **Kết cục: Đạt một phần.** Đổi loại: Đạt (chặn sửa thẳng, có lý do, giữ tiếp nhận / cột / việc xong). Đổi xưởng: ăn, xưởng cũ mất quyền xem như thiết kế; chờ Sale đưa về (xem "Sau lượt 1").
3. **Chức năng.** Thông tin thêm / Sửa, nút "Đổi xưởng / loại", Thao tác (Chuyển công ty, Đặt xưởng khác), Lịch sử, Bộ nhiệm vụ.
4. **"?"** Không cần; câu trong dải đỏ ở (a) chỉ đúng nút cần bấm — tốt.
5. **Chưa giải được.**
   - Gây phiền: khung đổi xưởng không cảnh báo "bạn sẽ không còn xem được thẻ này"; bấm xong mới hiện "Không có quyền xem bản ghi này", thẻ vẫn mở với dữ liệu cũ.
   - Gây phiền: ba lối na ná nhau — nút "Đổi xưởng / loại", menu "Đặt xưởng khác" (tách đơn), menu "Chuyển công ty" (bị chặn nhưng câu chặn nói về quyền, không chỉ sang nút "Đổi xưởng / loại").
   - Nhỏ: ô "Phân loại" ở Thông tin thêm vẫn mở sửa được rồi mới báo chặn; dải đỏ vẫn đứng trên thẻ sau khi đã đổi bằng nút đúng.
   - Nhỏ: khung vàng nằm trong cột trái hẹp, ô chọn bị cắt chữ ("Giữ:", "Khá").
   - Nhỏ: Lịch sử chỉ ghi "Sửa trường thông tin", không ghi "Phân loại: Tủ bếp → Khác".
   - Nhỏ: Phúc Đạt chưa có bộ việc Sản xuất ("Bộ nhiệm vụ" → "Chưa có bộ."), nên không thấy được việc sinh lại theo loại mới.
6. **Đề xuất.** Khung đổi xưởng thêm dòng "Sau khi đổi, xưởng hiện tại không xem được thẻ nữa" và hỏi lại một lần; câu chặn ở "Chuyển công ty" chỉ sang "Đổi xưởng / loại"; ô Phân loại thẻ SX nối deal hiện chỉ đọc kèm nút "Đổi" (giữ như cũ: mở sửa rồi chặn). Lịch sử ghi giá trị cũ → mới.
7. **Trao đổi.** SendMessage điều phối 17:29 (nhờ S đưa #38 về Phúc Đạt).

## Sau lượt 1 — Sale đưa #38 về, xưởng nhận lại (17:47–17:48)

- 17:47 S (SendMessage): đã đưa thẻ SX của deal #421 về Phúc Đạt bằng "Đổi xưởng / loại" ở Kế hoạch SX & VC/LĐ; **thẻ nay mang số #49**.
- 17:47 Chuông xưởng: "Xưởng cần xử lý (20)", **#49 đứng đầu** "Chưa tiếp nhận lệnh · chưa giao". Mục Thông báo, nguyên văn: "Sale đổi bàn giao Sản xuất — Công ty Hucabi → Công ty Nhôm Kính Phúc Đạt — lý do: Thử vòng 16: xưởng đổi nhầm sang Hucabi (X3), đưa về Phúc Đạt — [Sản xuất #49] [THỬ-V11-S] Bếp chữ L — anh Thử S — 1 yêu cầu vật tư chuyển theo thẻ".
- Bấm tin → mở đúng thẻ (cùng địa chỉ bản ghi với #38 lúc trước, chỉ đổi số). Thẻ: Phụ trách "Chưa giao", Thành viên (0), "Chưa tiếp nhận #421", Phân loại Tủ bếp, Lắp đặt #4 vẫn nối, vật tư "Đá bếp thử · Chờ mua" đi theo, việc cũ đã xong "[THỬ-V11-X] Đo đạc lại tại xưởng" **giữ lại** (1/1).
- 17:48 "Tiếp nhận" → "Đã tiếp nhận · Thử Sản Xuất · 17:48 14/12/2026", Phụ trách Thử Sản Xuất, Thành viên (1), Lịch sử (19). Không có việc mới.

Cập nhật kết quả:

- **X3 → Đạt một phần (giữ).** Vòng đổi xưởng đi rồi về chạy trọn: Sale đổi lại được khi thẻ chờ tiếp nhận sau một lần xưởng đổi đi (568), việc đã xong, vật tư, Lắp đặt #4 đi theo; xưởng có tin chuông và nhận lại được. Thêm điểm 5:
  - Gây phiền: **số thẻ đổi #38 → #49** sau một vòng đi về công ty khác. Ai ghi "#38" trong bình luận, sổ tay, tin nhắn sẽ không tìm ra thẻ. Đề xuất: giữ số cũ khi thẻ quay về công ty cũ, hoặc ghi "(trước là #38)" dưới tiêu đề (giữ như cũ: số mới).
  - Nhỏ: dòng lệnh ghi "Chưa tiếp nhận #421" (số đơn bán), dễ lẫn với số thẻ #49.
- **X2 phần 2 (#49, thẻ vừa về chờ tiếp nhận): Đạt một phần.** Trước tiếp nhận: không phụ trách, không thành viên, không việc mới. Sau tiếp nhận: phụ trách = người bấm. Không có việc nào trống người làm, nhưng vì không có việc tự sinh (Sản xuất chưa có bộ việc, như phần 1). 7 điểm như phần 1; trao đổi: tin S qua SendMessage 17:47 + chuông 17:47, bấm chuông mở đúng thẻ.

## Lượt 2 — thẻ V16 của Sale: SX #50 (18:00–18:05)

Thẻ: **SX #50** `[THỬ-V16] S2 Sinh việc khi chuyển — anh Thử Mười Sáu Hai` (deal #521, Khác, hạn 21/12, lắp 23/12). S nhắn (SendMessage) ~18:06, nhưng chuông đã có tin từ 18:00.

### X2 — phần 3 trên #50 (thẻ SX mới tinh) (L2)
1. **Diễn biến.** Chuông → "Xưởng cần xử lý (20)", #50 đứng đầu "Chưa tiếp nhận lệnh · chưa giao". Thông báo 18:00, nguyên văn: "Lệnh sản xuất mới [Sản xuất #50] … — từ [CRM — Kinh doanh #521] … (Công ty Nhôm Kính Phúc Đạt) chưa có người phụ trách: cột đầu chưa cài người mặc định. Giao người phụ trách để xưởng nhận lệnh." Bấm tin → mở đúng #50. Tab Công việc: "Chưa có việc nào. Thêm việc cần làm cho thẻ này ở dưới." Thành viên (1): Thử Sale (Xem). → "Tiếp nhận" (18:02) → "Đã tiếp nhận · Thử Sản Xuất · 18:02", Phụ trách Thử Sản Xuất, Thành viên (2). Công việc vẫn trống.
2. **Kết cục: Đạt một phần.** Không có việc nào trống người làm, nhưng cũng không có việc tự sinh nào (Sản xuất chưa có bộ việc). Phụ trách đúng người tiếp nhận.
3. **Chức năng.** Chuông, Tiếp nhận, Công việc, Thành viên.
4. **"?"** —
5. **Chưa giải được.** Gây phiền (lặp): không có bộ việc Sản xuất. Nhỏ (lặp v13, v15): tin "cột đầu chưa cài người mặc định" mỗi lệnh mới.
6. **Đề xuất.** Như phần 1: lập bộ việc Sản xuất tối thiểu; cài người mặc định cột "Tiếp nhận lệnh" (giữ như cũ: xưởng tự bấm Tiếp nhận).
7. **Trao đổi.** Chuông 18:00 (trước tin S ~18:06), bấm mở đúng thẻ.

### X1 — Bàn giao Lắp đặt, chọn người nhận lệnh (chạy lại X4 vòng 15) (L2)
1. **Diễn biến.** #50 → tab "Phát sinh" → Hành trình deal → ô Lắp đặt "+ Bàn giao Lắp đặt" → hộp "Bàn giao Lắp đặt". Ô "Người lắp nhận lệnh *" **mặc định "— Chọn người lắp —"**, chữ cam "Chọn người lắp để bàn giao.", nút "Bàn giao" mờ. Danh sách **17 người** (vòng 15: 28): [THỬ-V13-H] Nhân viên mới, [THỬ-V15] Nhân Viên Mười Lăm, [THỬ-V15] Nhân Viên Mười Lăm Hai, admin cửa, Hoàng Thị Phượng Vân, Kế toán cửa, Lắp Đặt 1, Minh sản xuất cửa, Nguyễn Ngọc Linh, Nguyễn Quản Trị, Nhân Sự, Sản Xuất Bình, Thử Kế Toán, Thử Lắp Đặt, Trần Thị Hồng Phượng, Tu Nguyen Luu 01, Xưởng gia công Phúc Đạt. Chọn "Thử Lắp Đặt" (dòng dưới: "Người này phụ trách thẻ Lắp đặt và được báo ngay."), Ngày giao hàng 22/12/2026 (gợi ý "Ngày lắp theo deal: 23/12/2026."), Giờ lấy hàng 08:00, Ghi chú "[THỬ-V16-X] X1: tủ áo cánh mở, gọi khách trước 30 phút" → "Bàn giao" (18:04, một lần).
2. **Kết cục: Đạt.** Hộp **đóng**, không còn chữ đỏ "đã bàn giao" như vòng 15. Hành trình deal: ô Lắp đặt **"#13 … Tiếp nhận · Hạn 22/12/2026 · Thử Lắp Đặt"**; Sự kiện #36 "Hoàn thiện SX" hạn 21/12, #35 "Lắp đặt" hạn 23/12. Sau khi tải lại: cột trái "Lắp đặt: #13 … · Tiếp nhận", "Lấy hàng: 22/12/2026 chờ nhận"; ô trên đầu "LẤY HÀNG 22/12 08:00 · còn 8 ngày".
3. **Chức năng.** Hành trình deal, hộp Bàn giao Lắp đặt.
4. **"?"** Hai dòng dưới ô người và ô ngày đủ rõ.
5. **Chưa giải được.**
   - Gây phiền: danh sách người lắp vẫn lẫn Kế toán, Nhân sự, quản trị, xưởng ("Thử Kế Toán", "Nhân Sự", "Nguyễn Quản Trị", "Xưởng gia công Phúc Đạt"…), dễ giao nhầm.
   - Nhỏ: bàn giao xong, ô trên đầu "LẤY HÀNG" và cột trái vẫn ghi "Chưa có đơn vị" / "Chưa có đơn vị lắp đặt." tới khi tải lại trang; không có câu báo "Đã bàn giao Lắp đặt #13".
   - Lặp: nút bàn giao vẫn giấu trong tab "Phát sinh".
6. **Đề xuất.** Đưa người có quyền Lắp đặt lên đầu, hoặc lọc "chỉ đội lắp" (giữ như cũ: cả danh sách); làm mới ô Lấy hàng / cột trái ngay sau khi bàn giao, kèm câu báo ngắn.
7. **Trao đổi.** Thẻ Lắp đặt #13 cho L (L2 "thẻ Lắp đặt mới") — báo qua kết quả phiên cho điều phối.

## Đếm cuối

| Tình huống | Kết quả | Mức cao nhất |
|---|---|---|
| X1 Bàn giao Lắp đặt, chọn người (SX #50 → Lắp đặt #13) | **Đạt** | gây phiền (danh sách lẫn người) |
| X2 Việc trên thẻ SX mới nhận (#48, #49, #50) | Đạt một phần | gây phiền (Sản xuất chưa có bộ việc → không kiểm được 575 phía xưởng) |
| X3 Đổi loại / đổi xưởng (#38 → Hucabi → #49) | Đạt một phần | gây phiền (không báo trước mất quyền xem; số thẻ đổi #38 → #49) |

**3 tình huống: Đạt 1 · Đạt một phần 2 · Lỗi 0 · Không thử được 0 · chặn việc 0.** Không gặp "Máy chủ đang bận" lần nào.
Thẻ đã đụng: SX #38/#49 (đổi loại đi về, đổi xưởng đi về, tiếp nhận lại), SX #50 (tiếp nhận, bàn giao → Lắp đặt #13), SX #48 (chỉ xem).
