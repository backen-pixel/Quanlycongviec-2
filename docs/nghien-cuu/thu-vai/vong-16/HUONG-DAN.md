# Vòng 16: thử vai sau 572–576 và chạy lại chỗ hỏng vòng 15

Lập 14/12/2026. Người dùng pkmax-bit: "test tiếp 5 phiên" (chọn thử vai 5 phiên).

**Luật chung, đăng nhập, biên bản 7 điểm: như vòng 10.** Xem `../vong-10/HUONG-DAN.md`, mục "Luật chung" và "Biên bản". Chỉ khác:

- **Chỉ bấm giao diện.** Không API, SQL hay JavaScript trong trang.
- **Thẻ thử:** chỉ ghi lên thẻ tạo mới có tiêu đề bắt đầu `[THỬ-V16]`, hoặc thẻ thử của vòng trước (`[THỬ-…]`). Không đụng thẻ khác.
- **Biên bản:** `vong-16/<phiên>.md`.
  - Mỗi tình huống ghi Đạt / Đạt một phần / Lỗi / Không thử được, theo 7 điểm.
  - Tình huống Lỗi thì thử lại thêm một lượt trước khi kết luận.
- **CSDL dev nghẽn khi nhiều phiên chạy cùng lúc** (vòng 15: lỗi 57014, 503). Gặp thì chờ 1–2 phút rồi thử lại, đừng bấm dồn. Ghi giờ bị nghẽn vào biên bản.
- **Không chọn được tệp:** ghi "Không thử được — cần tệp", đi tiếp.

## Đã thay đổi trên dev từ vòng 15

| Số | Thay đổi | Người dùng thấy gì |
|---|---|---|
| 566, 573, 574 | Đã áp lại cuối 14/12 | Ô "Người lắp nhận lệnh" (Kế hoạch của deal; Bàn giao Lắp đặt của xưởng) nay có người để chọn; Công nợ quá hạn có thể đã khớp |
| 575 | Giao phụ trách sau | Thẻ tạo lúc chưa có phụ trách có việc không người làm. Giao phụ trách xong thì các việc đó về tay phụ trách, kèm chuông "Bạn có việc mới" |
| 576 | Đổi công ty | Bộ việc của công ty cũ gỡ khỏi thẻ, việc chưa xong của bộ đó bị xoá; công ty mới có bộ việc thì sinh việc mới |
| 572 | Sale tự đổi công ty lead / deal | Nút đổi công ty trên thẻ CRM mở hộp mới, bắt nhập lý do; trên thẻ có dải "Đã đổi công ty · Khôi phục" |
| (giao diện) | "Sang Deal" | Ở khu vực có pipeline riêng, thẻ phải rơi đúng cột Deal của pipeline đó |

**572 đã biết 2 lỗ (soát PR #29), không cần báo lại:**
- người Chịu trách nhiệm đổi xong vẫn sửa được thẻ ở công ty mới;
- người đổi đọc được hồ sơ khách sẵn có của công ty mới khi trùng SĐT.

Thấy thêm điều gì khác thì ghi.

## Phiên và tình huống

| Phiên | Tài khoản · địa chỉ | Biên bản |
|---|---|---|
| P – Quản trị | quản trị HST (Nguyễn Quản Trị) · `pm.localhost:5174` | `pm.md` (cùng bảng trả lại) |
| S – Sale | Thử Sale · `sale.localhost:5174` | `sale.md` |
| X – Xưởng | Thử Sản Xuất · `xuong.localhost:5174` | `xuong.md` |
| L – Lắp đặt | Thử Lắp Đặt · `lapdat.localhost:5174` | `lap-dat.md` |
| K – Kế toán, Kho | Thử Kế Toán · `ketoan.localhost:5174` | `ke-toan-kho.md` |

### P – Quản trị

- **P0** (làm trước, rồi kết thúc lượt bằng câu "P0 xong" để điều phối đánh thức K và S):
  - cấp quyền riêng tạm cho Thử Kế Toán như vòng 15: Thu mua – Kho "Bật cả nhóm"; CRM "Xem" + "Xem giá trị tiền" = Toàn công ty;
  - P0b: tạm bỏ "Cần tệp" ở việc "Báo giá" (bộ Deal Phúc Đạt), và bỏ "Bắt buộc" ở trường ảnh nếu còn chặn.
  - Ghi mọi thay đổi vào bảng "Trả lại cuối vòng" trong `pm.md`.
- **P1 (576 + 572):** tạo lead `[THỬ-V16] P1`, chuyển sang Deal, xem tab Công việc. Bấm đổi công ty sang công ty khác cùng HST, rồi xem lại tab Công việc (bộ việc cũ đã gỡ chưa, có việc mới không). Bấm "Khôi phục", xem lại lần nữa.
- **P2:** xem Cài đặt CRM → Bộ nhiệm vụ. Công ty nào có bộ Lead / Deal, công ty nào chưa. Chỉ xem, không tạo bộ mới.
- **P3:** chạy lại P4 vòng 15: "Người mặc định" ở cài đặt CRM hiện cột của pipeline nào.
- **Cuối vòng:** khi điều phối nhắn "trả lại", trả mọi thay đổi tạm, ghi "Đã trả".

### S – Sale

Chưa có P0b thì làm S1, S3, S4 trước. S2 cần chốt deal.

- **S1 (575):**
  1. Tạo lead `[THỬ-V16] S1`, bỏ trống phụ trách nếu giao diện cho. Không cho thì ghi lại, rồi nhờ cách khác như tạo từ danh sách.
  2. Xem tab Công việc: việc có người làm chưa.
  3. Giao phụ trách cho chính mình. Xem việc đã về tay mình chưa, chuông có báo không.
- **S2 (sinh việc khi chuyển):**
  1. Lead `[THỬ-V16] S2` đi qua các cột Lead, rồi "Sang Deal". Xem việc của bộ Deal có sinh không.
  2. Kéo lùi về Lead: việc có bị nhân đôi không.
  3. Sang Deal lại, chốt thắng → Khách. Xem việc ở mỗi bước.
- **S3 (572):** deal `[THỬ-V16] S3` có báo giá chưa thu tiền.
  1. Đổi công ty: chép nguyên văn câu chữ của hộp, câu chặn nếu có.
  2. Sau khi đổi: mình còn thấy thẻ không, thấy gì.
  3. Bấm "Khôi phục". Báo giá về trạng thái cũ chưa.
- **S4:** chạy lại S5 vòng 15. Từ deal → Kế hoạch SX & VC/LĐ, chọn "Người lắp nhận lệnh".
- **S5:** chạy lại S4 vòng 15 (đổi phụ trách sang người khác, câu báo lỗi nằm ở đâu) và S7 vòng 15 (@ nhắc Xưởng / Lắp đặt trong bình luận deal).

### X – Xưởng

- **X1:** chạy lại X4 vòng 15. Thẻ SX → Bàn giao Lắp đặt, chọn người nhận lệnh.
- **X2:** thẻ SX mới nhận: tab Công việc có việc không, người làm là ai, có việc nào trống người làm không.
- **X3:** đổi xưởng / phân loại thẻ SX của thẻ thử (567, 568). Ghi câu chặn nguyên văn.

### L – Lắp đặt

- **L1:** chạy lại L5 vòng 15, và L2 vòng 15 nếu SX #44 đã bàn giao.
- **L2:** thẻ Lắp đặt mới: tab Công việc có việc không, giao cho ai.
- **L3:** lịch lắp của đội: thẻ vừa lập có hiện không.

### K – Kế toán, Kho

Chờ P0 rồi mới bắt đầu.

- **K1:** chạy lại K2 vòng 15. Công nợ quá hạn ở trang Công nợ và trang Kế toán có khớp không.
- **K2:** sau khi S làm S3: deal đã đổi công ty rồi khôi phục thì báo giá / hoá đơn hiện ra sao ở Kế toán.
- **K3:** chạy lại các tình huống Lỗi / Không thử được của `../vong-15/ke-toan-kho.md`.

## Xong

Mỗi phiên chạy xong phần mình thì kết thúc lượt bằng một câu: số tình huống, số Đạt / Lỗi / chặn việc. Điều phối (phiên mở vòng này) gom kết quả vào `bao-cao-tong-hop.md`.
