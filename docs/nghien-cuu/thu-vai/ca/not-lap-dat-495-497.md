# Lắp đặt "làm được ngay" — 495–497 (worktree not-lap-dat, cắt từ `viec/pkmax-bit` f624363)

Chưa áp CSDL nào, chưa đẩy, chưa gộp. Dev không có công ty bật Lắp đặt: phần SQL chỉ kiểm bằng PGlite; giao diện chỉ kiểm build, chưa bấm.

## Đã làm

| Mục | Làm gì | Ở đâu |
|---|---|---|
| bai-hoc #5 | Kéo thẻ Lắp đặt vào cột nghiệm thu khi còn đơn làm lại / đặt xưởng khác chưa xong (chưa có thẻ Lắp đặt riêng) hoặc sự cố chưa đóng → **chặn mềm** (trigger, mọi đường đổi cột). Vẫn nghiệm thu được khi ghi lý do ≥ 10 ký tự: nhật ký + báo Sale, phụ trách đơn đang chờ, điều phối. Thẻ Lắp đặt hiện "Đơn làm lại đang chờ", "Sự cố chưa đóng". | 495; `KhoiLapDat.jsx` |
| bai-hoc #11 | Thẻ Sản xuất hiện sự cố "thiếu / sai hàng" của đội lắp chưa có đơn; người có quyền "Đơn phát sinh" bấm **Tạo đơn làm lại** (tên điền sẵn) → gọi `tao_sx_con`, nối sự cố → đơn, báo đội + điều phối + Sale. Không tự tạo khi chưa ai bấm. | 495 |
| bai-hoc #12 | **Giao không thành**: hàng về xưởng / kho đội, lý do, ngày lấy mới (tuỳ); xoá ngày + giờ lấy cũ, lùi thẻ về trước cổng giao hàng (đi lại thì cổng kiểm tiền lại), đếm lần, báo Sale + điều phối + đội (+ xưởng khi hàng về xưởng). **Hạn ghi thiếu / trầy**: sự cố thiếu hàng ghi sau 2 giờ kể từ giờ lấy hàng được đánh dấu "ghi sau hạn nhận hàng". | 495 |
| bai-hoc #7 | Đổi đội (đổi phụ trách thẻ Lắp đặt đang mở, cùng công ty, mọi đường): gỡ phụ trách cũ + mọi người "tham gia" (vai theo dõi giữ), báo người bị gỡ, báo đội mới kèm lịch (thay tin chung của 187). | 496 |
| bai-hoc #8 | Xem trước ngày lắp hiện "Đội X đã có N đơn ngày này (sáng / chiều / chưa giờ)" — chỉ số; vàng "nên hỏi điều phối" khi đụng buổi. Trùng lịch trên bảng xét buổi. Điều phối đặt **giờ lắp** của thẻ (hộp Đổi), báo Sale + đội. | 496; `lib/dieuPhoiLap.js`, `lib/lapDat.js` |
| bai-hoc #9 | Kéo thẻ "Lắp" sang ngày khác trên bảng điều phối mở thẳng hộp xin Sale dời ngày lắp (415), lắp nhiều ngày dời cả khoảng. | `DieuPhoiLap.jsx`, `DeNghiHan.jsx` |
| bai-hoc-2 #10 | Deal có **Địa chỉ lắp** (trống = địa chỉ khách), **Số đo**, **Mã màu / vật liệu**. Thẻ Lắp đặt lấy địa chỉ lắp lúc lập (`tao_the_ldvc`); đổi sau khi có lịch → bắt lý do, sửa dòng "Địa chỉ lắp" trong mô tả thẻ, báo điều phối + đội, nhắc phí vận chuyển. Địa chỉ khách đổi (deal không có địa chỉ riêng) cũng lan sang. Số đo / mã màu đổi → báo xưởng + đội. Thẻ SX / Lắp đặt hiện các trường (chỉ đọc). | 497 |

## Đã có sẵn / bỏ
- #7 "báo đội mới": trigger 187 đã báo "Bạn được giao…" (chạy lúc commit — PGlite ca 8 rollback nên không thấy). 496 thay bằng tin có lịch, không gửi đôi.
- #12 "nhắc đội 30 phút trước hạn" và "quá hạn coi như đủ": BỎ. "Coi như đủ" là quyết ai chịu, gắn biên bản giao nhận → TRÌNH anh Hùng; nhắc cần thợ chạy nền (`thoChayNen.js` đang được phiên tiền sửa).
- #10 "lấy địa chỉ từ phiếu khảo sát": BỎ — phiếu khảo sát là dữ liệu của việc, chưa có trường chuẩn để đọc.
- Số 2 giờ của hạn nhận hàng là [đề xuất] vai xưởng + đội lắp, chưa ai duyệt.

## Chỗ có thể đụng phiên khác
- Thay thân `tao_the_ldvc` (thân 298) — chỉ dòng "Địa chỉ lắp". Thêm cột `ban_ghi.dia_chi_lap, so_do, ma_mau`; `ban_ghi_phat_sinh.don_lam_lai_id, sau_han_nhan`; bảng `giao_khong_thanh`.
- Trigger mới trên `ban_ghi` (before update of buoc_id `chan_nghiem_thu_mo`; after update of phu_trach_id `doi_doi_lap`), trên `ban_ghi_phat_sinh` (before insert `su_co_xet_han_nhan`, chạy sau `su_co_truoc_them`), trên `doi_tac` (after update of dia_chi).
- Không sửa: 5 hàm chung, `chuyen_buoc`, `sua_ban_ghi`, `tao_sx_con`, `tao_the_san_xuat`, `ghi_phat_sinh`, `su_co_truoc_them`, `xem_truoc_ngay_lap`, `dat_ngay_lap`, `thong_tin_lenh`.
- Test 415 sửa phần so ngày hoàn thiện: dùng `lui_ve_ngay_lam` (trước đỏ khi hôm nay + 23 rơi Chủ nhật).
