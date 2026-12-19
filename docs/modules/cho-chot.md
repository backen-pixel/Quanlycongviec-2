# Câu chờ chốt của các đặc tả: ai chốt, cái gì đang bị chặn

Lập 18/12/2026 (pkmax-bit "Sang Giai đoạn 2"). **Trạng thái: [đề xuất].** Đây là bảng theo dõi, không phải phiếu trình mới.
Phiếu gửi anh Hùng vẫn là `docs/nghien-cuu/phieu-trinh-anh-hung.md` (04/12, sửa lần 2). Tài liệu này không sửa phiếu,
vì "duyệt mặc định" của anh gắn với đúng bản phiếu đó.

## 1. Tình hình (đếm 18/12)

- **Phiếu 04/12:** 40 câu lớn (1.1–7.6) cùng các bảng câu nhỏ Q-KT, Q-TM, Q-CC, Q-LĐ. **Chưa câu nào có lời anh** (bảng "Lời anh trả lời" trống).
  Báo cáo trình bày 16/12 (`docs/bao-cao-trinh-bay-2026-12-16.md` mục 5) đã xin lại 4 việc, cũng chưa có lời.
- **Câu mới chưa vào phiếu:** 53 câu ở 7 đặc tả viết sau hoặc cùng ngày phiếu: 46 cho anh (mục 5), 7 pkmax-bit đã chốt 18/12 (mục 4).
- **Chữ phiếu cần sửa:** 6 chỗ các đặc tả đã chỉ ra (mục 5.2).
- Nút nghẽn của cách làm theo đặc tả là **lời duyệt**, không phải viết đặc tả.

## 2. Ai chốt câu nào

| Loại | Ai chốt | Cách nhận |
|---|---|---|
| Thuộc 5 loại: **tiền; khách; dữ liệu thật và production; người và quyền; nguyên tắc mới** | Anh Hùng | Lời anh nói trực tiếp cho đúng câu (`CLAUDE.md` 2.7). Ghi ở bảng cuối phiếu |
| Không thuộc 5 loại: cách làm, giao diện, cấu hình biểu mẫu, thứ tự làm | pkmax-bit (giai đoạn phát triển) | Ghi nhãn `[pkmax-bit <ngày>]` ở đặc tả; anh đổi được |
| Câu hỏi sự thật (công ty đang dùng gì, luật quy định gì) | Người làm việc đó (kế toán, nhân sự) | Ghi nguồn câu trả lời; không cần duyệt |

Không chắc câu thuộc loại nào thì xếp vào loại của anh.

## 3. Bảy câu chặn việc hôm nay (đều cho anh, đều đã có trong phiếu)

Xếp theo việc đang đứng hoặc mã đang sai. Thứ tự này thay cho "Bảy câu anh nên trả lời trước" của phiếu khi trình lần tới.

| # | Câu phiếu | Đang chặn gì | Câu mới nối vào |
|---|---|---|---|
| 1 | **2.2 + 2.3** Ai ghi tiền thu; kế toán xem tiền cả công ty? | Thử vai vòng 16: kế toán không tự ghi thu được, phải nhờ Sale (việc duy nhất "chặn việc"). Lô đầu đặc tả Kế toán v2 | KT v2 N-2, N-5; PS Q-PS2 |
| 2 | **1.2** Xưởng công ty khác thấy gì của khách? | Lỗ dữ liệu khách phải đóng trước lần chạy thật. Ngoại lệ NG-08 (thẻ Sản xuất ghi tên khách đầy đủ) pkmax-bit giữ 16/12, đang chờ anh xác nhận (`docs/37` 1.2) | Quyền N3 |
| 3 | **2.1** Cổng giao hàng có xét tiền? | Mã lệch luật: `docs/13` ghi không xét, mã 262 chặn, 565 còn siết thêm. Phần A đặc tả Giao nhận, Q-LĐ1 | GN Q-GN1 |
| 4 | **6.1** Hạn gốc chụp lúc nào? | Nhánh máy lô 2b (626) đã chụp "lần đầu thẻ có hạn"; phiếu đề xuất "kế toán xác nhận cọc"; `docs/37` 4.1 đề xuất nút xác nhận cọc. Phải chốt trước khi mở PR 626 | GN Q-GN6 |
| 5 | **5.4** Sản xuất v0.3 | Mọi phần Sản xuất; giá đặt xưởng (2.4, 2.5, Q-KT11). Chưa có bản v0.3 để anh đọc | — |
| 6 | **5.1** Duyệt đặc tả Kế toán | Phiếu ghi "trong lúc chờ: chỉ Đợt 0", nhưng Lô 1 (561) đã làm (mục 6) | KT v2 N-1…N-8 |
| 7 | **7.6** CSDL thử của QLCV-2 | `CLAUDE.md` 2.8 còn [CHỜ ANH CHỐT], trong khi đã dùng một CSDL dev từ 30/11 (mục 6) | — |

## 4. Câu pkmax-bit chốt được (không thuộc 5 loại)

Bảy câu mới (Q1, Q3, Q4, Q-PS4, N11, Q-GN3, Q-GN7) **đã chốt theo đề xuất [pkmax-bit 18/12, "Theo đề xuất cả 7"]**, đã ghi vào từng đặc tả.
Bốn câu đang ở phiếu (Q-LĐ5, Q-LĐ6, Q-TM10, Q-KT6) chưa rút: vẫn để anh trả lời cùng phiếu, hoặc pkmax-bit rút khi trình lần tới.

| Đặc tả | Câu | Đề xuất của đặc tả | Ghi chú |
|---|---|---|---|
| Quy cách | Q1 Thiếu trường bắt buộc thì chặn ở đâu? | Không chặn, chỉ cảnh báo vàng | Đợt 2 cần câu này |
| Quy cách | Q3 Công ty có mẫu riêng cho nhóm dùng chung? | Không | — |
| Quy cách | Q4 Mẫu ở mức từng hàng? | Không; hàng khác hẳn thì cho vào nhóm khác | — |
| Phát sinh | Q-PS4 Người giữ ô được đóng "Không cần làm"? | Được, bắt lý do, báo người ghi | — |
| Quyền giữa công ty | N11 Phụ thuộc việc giữa các thẻ | Để sau | Thứ tự làm |
| Giao nhận | Q-GN3 "Giờ làm việc" để đếm hạn | Mỗi công ty cài giờ làm, mặc định 8:00–17:00, Thứ Hai – Thứ Bảy | Chọn cơ chế; giờ của từng công ty do công ty khai |
| Giao nhận | Q-GN7 Ký biên bản giao nhận bằng gì? | Bấm "Ký nhận" bằng tài khoản + ảnh kiện có tem | Chỉ biên bản giữa công ty trong hệ sinh thái. Đơn vị thuê ngoài cần giá trị pháp lý thì trình anh |
| Lắp đặt (phiếu 5.5) | Q-LĐ5 Xác nhận hai bên hay "Tiếp nhận" là đủ? | Tiếp nhận là đủ | Đang ở phiếu; rút ra được |
| Lắp đặt (phiếu 5.5) | Q-LĐ6 Giữ cột Vận chuyển / Lắp đặt / Hoá đơn ở CRM? | Không | Đang ở phiếu; rút ra được |
| Thu mua – Kho (phiếu 5.2) | Q-TM10 Danh mục thương hiệu | Chưa cần | Đang ở phiếu; rút ra được |
| Kế toán (phiếu 5.1) | Q-KT6 Lấy sao kê thế nào? | Tải tệp trước | Phần "nối API ngân hàng" là đổi biến môi trường: vẫn trình anh |

**Câu hỏi sự thật** (hỏi người làm, không cần duyệt): Q-KT8 phần mềm kế toán đang dùng và tệp mẫu (kế toán); Q-KT14 thời hạn lưu chứng từ
theo luật (kế toán xác nhận); Q-CC6 cách chấm công đang dùng, máy chấm hãng gì (nhân sự); Q-CC7 phần "ngành có được trần 300 giờ" (nhân sự).

## 5. Câu mới cho anh chưa có trong phiếu

### 5.1 Theo đặc tả

Không chép lại câu; mở đặc tả ở mục ghi bên cạnh. Câu đã xếp ở mục 4 không tính ở đây.

| Đặc tả | Mục | Câu | Số câu |
|---|---|---|---|
| `chi-phi-ben-chiu.md` | 10.2 | N1–N10 (hạn trả lời, chia tiền phán quyết, bằng chứng, trừ lương thợ, hoa hồng, kế toán thấy tổng chi phí công ty khác, ai nhận khoản đòi, "giám đốc công ty" là ai, đóng dự án khi còn tranh chấp, hạn phân xử) | 10 |
| `giao-nhan-lap-bao-hanh.md` | 10 | Q-GN1, 2, 4, 5, 6, 8, 9 | 7 |
| `hop-dong-bao-gia.md` | 9.2 | HĐ-Q1–Q5 (ghi sổ khi ký lại, đổi hạng mục sau bàn giao, giá tham chiếu tính % giảm, người duyệt giá vắng, đòi thêm cọc) | 5 |
| `quyen-giua-cong-ty.md` | 9.2 | N1–N10, N12 | 11 |
| `tai-chinh-ke-toan-v2.md` | 10.2 | N-1–N-8 | 8 |
| `phat-sinh-lien-vai.md` | 10 | Q-PS1, 2, 3, 5 | 4 |
| `quy-cach-san-pham.md` | 9 | Q2 (m² tối thiểu, làm tròn: luật tiền) | 1 |

Cộng 46 câu cho anh, 7 câu ở mục 4 pkmax-bit đã chốt (53).

**Câu trùng phải gộp trước khi trình** (hai đặc tả hỏi cùng một việc, có chỗ đề xuất ngược nhau):

| Việc | Câu | Lệch |
|---|---|---|
| Đội lắp xem SĐT trên thẻ đã kết thúc khi còn sự cố / bảo hành | Quyền N4 · Q-GN8 | **Ngược nhau:** Quyền đề xuất nới (B), Giao nhận đề xuất không nới (A, bảo hành tạo thẻ mới) |
| "Vắng" tính thế nào | Quyền N5 · Q-GN1 | Quyền: đơn nghỉ đã duyệt. Giao nhận: đơn nghỉ **hoặc** quá nửa hạn duyệt |
| Ai là "giám đốc công ty", người duyệt thay | Chi phí N8 · HĐ-Q4 · KT v2 N-2 · Quyền N8 | Ba cách: vai mẫu mới, người được gán quyền, quản trị gán quyền kế toán |
| Kế toán là ai khi chưa có vai Kế toán | Q-PS2 · KT v2 N-2 | Phát sinh: người chốt tiền (481). KT v2: quản trị gán `ke_toan.ghi` cho giám đốc |

### 5.2 Chữ phiếu cần sửa (các đặc tả đã chỉ ra)

- **2.2:** "khớp sao kê" nên là "kế toán xác nhận" (tiền mặt không có sao kê); thêm hạn 1 ngày làm việc (`tai-chinh-ke-toan-v2.md` 10.3).
- **2.4:** chưa có câu "kế toán bên bán thấy tổng chi phí ở công ty khác" (`chi-phi-ben-chiu.md` N6).
- **2.5 B:** gộp hoàn tiền và đền khách thành "khoản chi"; KT v2 đề xuất hoàn đi sổ thu, đền là khoản chi.
- **6.3 B:** thiếu `chua_ro`, nhà cung cấp, nhà xe, ô nguyên nhân (`chi-phi-ben-chiu.md` 10.3).
- **6.5 B:** "xưởng gia hạn qua ngày lắp" là đề nghị gửi Sale, không phải quản đốc (`giao-nhan-lap-bao-hanh.md` mục 10).
- **1.4 B:** chặn đổi đơn vị khi còn phát sinh có phí; bốn vai đề xuất giữ lại thẻ cũ (đã thành Q-GN2).

**Đề xuất cách trình lần tới:** gửi anh mục 3 (bảy câu) trước. Phần còn lại làm một "phiếu bổ sung" theo từng đặc tả,
mỗi đặc tả xin "duyệt theo đề xuất" một lần, sau khi đã gộp các câu trùng ở trên. Chưa viết phiếu bổ sung.

## 6. Nợ: mã đã làm trước khi có lời duyệt

Không phải lỗi; ghi để biết anh chọn khác thì phải sửa gì.

| Phần | Mã | Đã làm theo | Câu còn chờ | Anh chọn khác thì |
|---|---|---|---|---|
| Phát sinh liên vai Đợt 1, phần Đợt 2 không tiền | 538 (đã áp dev 05/12), `hanhTrinh.js`, thợ chạy nền | Số [mặc định] của Q-PS1; Q-PS2 tạm dùng người chốt tiền [pkmax-bit 05/12] | Q-PS1, 2, 3 | Đổi số hạn, người nhận tin tiền |
| Kế toán Lô 1: phải thu, lãi gộp | 561 (trên `origin/main` chưa kiểm) | `docs/35` "bản không nới"; phiếu 5.1 ghi trong lúc chờ chỉ Đợt 0 | 5.1, 2.3, 2.4 | Đổi ai xem lãi gộp (2.4) |
| Cổng giao hàng xét tiền | 262, 565 | Chặn theo đợt chưa thu | 2.1 | Bỏ chặn tiền, chỉ cảnh báo |
| Hạn gốc | 626 (nhánh máy lô 2b, chưa PR) | Chụp lần đầu thẻ có hạn | 6.1 | Đổi mốc chụp sang xác nhận cọc |
| Quy cách sản phẩm Đợt 1 | 563, 564, 642 | Mặc định Q1–Q4 [pkmax-bit 09/12] | Q2 | Thêm luật m² tối thiểu có phiên bản |
| Sản xuất | Nhiều migration (bàn giao, kế hoạch xưởng, lệnh con, đổi xưởng…) | Báo cáo 16/12 ghi "Một phần, chờ anh duyệt v0.3"; `CLAUDE.md` 2.1 ghi chưa duyệt thì không xây thêm | 5.4 | Chưa biết: chưa có v0.3 |
| Kiến thức | `KienThuc.jsx`, 624 (số cũ 612) | Coi là trang hướng dẫn, không phải phần nghiệp vụ (nhật ký 17/12) | Không có đặc tả | Thành phần nghiệp vụ thì phải viết đặc tả |
| CSDL dev | CSDL trong `.env` | pkmax-bit xác nhận là CSDL dev 30/11; nhiều migration đã áp | 7.6 | Chuyển sang CSDL thử khác, áp lại |

## 7. Khi có lời trả lời

1. Lời anh: ghi vào bảng "Lời anh trả lời" của phiếu (ngày, kênh, nguyên văn).
2. Đặc tả có câu đó: đổi trạng thái câu, thêm dòng ở bảng lịch sử phiên bản; luật đổi thì tăng phiên bản.
3. Sửa dòng tương ứng ở tài liệu này (mục 3, 4 hoặc 6) và ở `README.md` mục 3 nếu trạng thái đặc tả đổi.
