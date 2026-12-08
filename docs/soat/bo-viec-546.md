# Soát 4fbaef8 + 8c7cecb (bình luận, 546 bộ việc công ty → khu vực → loại)

Ngày 08/12/2026. Agent soát rủi ro cao chạy ở ngữ cảnh mới (không nhận kết luận của phiên viết). Chỉ đọc mã bằng git show / diff.
Báo cáo do phiên viết chép lại, vì vai soát không được ghi file.

**Kết luận: 0 CHẶN.**

Agent soát chưa tự chạy test. Số liệu test là số trong commit 8c7cecb: SQL 237/237, 0 migration lỗi, backend 198/198.

## Đã kiểm, đạt
- bo_tu_dong và pipeline_cua_loai giống hệt thân 291 và 292, chỉ đổi dòng `order by`.
- luu_viec_bo giống hệt thân 291, chỉ thêm một dòng kiểm.
- Sau 291 và 292 không có migration nào viết lại ba hàm này.
- Rollback trả đúng các thân cũ, rồi bỏ ràng buộc.
- Thứ tự sắp xếp ở frontend khớp với SQL: TabViecMau (hai chỗ) và TabCaiDat.
- Cách lọc theo công ty và khu vực không đổi.
- Số 546 không trùng với số nào trên main.
- Không đụng 5 hàm của PR #22.
- 253, 516 và 517 cùng gọi bo_tu_dong, nên chọn bộ nhất quán với nhau.
- 4fbaef8:
  - Ô nhập chỉ bị xoá sau khi gửi bình luận (POST) thành công.
  - `tai` tự bắt lỗi, nên tải lại thẻ lỗi thì không mất chữ.
  - Không gửi trùng được, vì cờ `dang` vẫn khoá và ô đã trống.

## NÊN SỬA
1. TabViecMau.jsx:39 và :95: chú thích còn ghi thứ tự cũ ("đúng loại > mọi loại, rồi khu vực > công ty").
2. 546 chỉ đổi cách chọn cho thẻ mới.
   - Thẻ cũ giữ nguyên pipeline và bộ cũ, cho tới khi đổi công ty, khu vực hoặc loại thì trigger mới chuyển.
   - Ràng buộc ở 546.sql:11 không kèm câu kiểm dữ liệu trước khi áp lên một CSDL khác. Nếu có dữ liệu vi phạm thì cả migration lỗi và lui lại, không ghi dở.
3. 295_doi_ban_giao_sx.sql:49 và 522_doi_xuong_vat_tu.sql:59 truyền khu vực là null vào pipeline_cua_loai.
   - Kịch bản: thẻ Sản xuất ở KV1, có pipeline riêng cho KV1. Khi đổi loại, hàm lấy cột bắt đầu và người mặc định từ pipeline của công ty, rồi trigger mới dời thẻ sang pipeline KV1.
   - Lỗi này có từ trước. 546 làm nó xảy ra ở nhiều trường hợp hơn.
4. Test 546 còn thiếu hai ca:
   - trigger ban_ghi_dung_pipeline thật sự dời thẻ sang pipeline đúng;
   - ca âm với công ty khác (237 đã có ca này).

## GHI CHÚ
- ChiTietBanGhi.jsx:715: nếu một lượt tải thẻ đọc từ trước "đã xem" nhưng về sau đó, nhãn "N mới" hiện lại. Chỉ hiếm và chỉ sai hiển thị.
- KhoiBinhLuan.jsx:537–542: chữ gõ thêm trong lúc đang gửi bình luận bị xoá theo. Lỗi này có từ trước.
- Bộ dùng chung giờ không gắn được phân loại. Nơi nào cần bộ theo loại cho mọi xưởng thì phải tạo bộ cho từng công ty. Đây đúng là luật đã chốt ngày 08/12.
