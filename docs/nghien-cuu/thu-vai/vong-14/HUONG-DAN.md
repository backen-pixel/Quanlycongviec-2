# Vòng 14: thử lại 573 + 574 (người lắp nhận lệnh)

Lập 13/12/2026. Người dùng đã áp 573 và 574 lên CSDL dev, yêu cầu thử lại bằng Chrome, tạo phiên để thử.
Luật chung, cách đăng nhập, biên bản 7 điểm: như vòng 10 (`../vong-10/HUONG-DAN.md`, mục luật chung). Phần dưới chỉ ghi chỗ khác.

**Câu hỏi chính:** thẻ Lắp đặt sinh ra (từ hộp Kế hoạch của deal, hoặc từ hộp Bàn giao Lắp đặt của Xưởng) có **người phụ trách ngay**, không còn "Chưa giao" (lỗi L1, lặp 6 lần ở vòng 12–13)?

## Mã đang chạy

- 573: hộp **Bàn giao Lắp đặt** (Xưởng) có ô bắt buộc "Người lắp nhận lệnh"; câu chặn chuyển cột Lắp đặt nêu đúng tên cột phải chờ.
- 574: hộp **Kế hoạch SX & VC/LĐ** (deal) có ô bắt buộc "Người lắp nhận lệnh", chọn sẵn người mặc định của đơn vị lắp.
- Người trong danh sách: nhân viên đang thuộc đơn vị lắp và có quyền xem Lắp đặt (hoặc quản trị HST).
- Ô trống hoặc nút mờ: ghi **Lỗi** kèm ảnh chụp. Lần này đã áp, không còn coi là lỗi môi trường.

## Phiên và vai (vai đã trả về từ 13/12)

| Phiên | Tài khoản | Địa chỉ | Vai |
|---|---|---|---|
| Sale | Thử Sale | `sale.localhost:5174` | Kinh doanh |
| Xưởng | Thử Sản Xuất | `xuong.localhost:5174` | Quản đốc xưởng |
| Lắp đặt | Thử Lắp Đặt | `lapdat.localhost:5174` | Đội lắp đặt |

Vai không đúng như bảng (vì lịch trả vai 13/12 chưa có hiệu lực): ghi lại, thử tiếp, báo PM.

## Tình huống

Deal / thẻ: dùng lại của vòng 13 (`[THỬ-V13-N1]`…`[THỬ-V13-N4]`), hoặc tạo deal mới `[THỬ-V14-…]` với khách giả, SĐT `0900000141`–`0900000149`.

**Sale (S)**
- S1: mở deal chưa có thẻ Lắp đặt (vd. N4 #476, hoặc deal `[THỬ-V14]` mới đã bàn giao SX). Mở hộp **Kế hoạch SX & VC/LĐ**, bật phần Lắp đặt, chọn đơn vị lắp.
  - Ghi: ô "Người lắp nhận lệnh" có ai, ai được chọn sẵn.
  - Thử bỏ trống người: nút lưu có bị chặn không.
  - Đổi đơn vị lắp: danh sách người đổi theo không.
- S2: chọn người, lưu. Mở thẻ Lắp đặt mới: **người phụ trách** là ai? Có còn "Chưa giao" không? Ghi mã thẻ, @Thử Lắp Đặt trong bình luận deal.
- S3: Sale có thấy SĐT / email của người lắp trong ô chọn không (chỉ nên thấy tên).

**Xưởng (X)**
- X1: mở thẻ SX của vòng 13 đã qua cột có nút **Bàn giao Lắp đặt** (hoặc thẻ SX mới từ deal `[THỬ-V14]`). Mở hộp Bàn giao Lắp đặt.
  - Ghi: ô "Người lắp nhận lệnh" có ai.
  - Bỏ trống thì nút Bàn giao có mờ không.
- X2: chọn người, bàn giao. Thẻ Lắp đặt mới có người phụ trách đúng người đã chọn không?
- X3 (L3): thử chuyển thẻ Lắp đặt sang cột tiếp khi thẻ SX chưa tới cột cho phép (nếu Xưởng có quyền ở thẻ Lắp đặt; không thì nhờ L). Câu chặn có nêu **tên cột thật** không (không còn nhắc cột "Bàn giao Lắp đặt" không có).

**Lắp đặt (L)**
- L1: mở danh sách Lắp đặt. Thẻ do S2 và X2 tạo có ở "Của tôi" / được giao cho Thử Lắp Đặt không, có thông báo không.
- L2: chuyển cột thử trên thẻ mới (L3 ở trên). Ghi câu chặn nguyên văn.
- L3: thẻ #6, #7, #8 của vòng 13 hiện ai phụ trách (chỉ xem, không sửa).

## Biên bản

Mỗi phiên ghi `vong-14/<vai>.md` (sale.md, xuong.md, lap-dat.md), mỗi tình huống: Đạt / Đạt một phần / Lỗi / Không thử được, kèm bước, kết quả nguyên văn, mã thẻ.
Xong thì dừng; không sửa code, không SQL, không JS trong trang, không đổi cấu hình, không đổi vai.
