# Nợ chuẩn: danh sách có trần (T-454 K11, ADR-QLCV2-02 §5.1, T-452 NG-15)

Chuẩn: không cắt âm thầm. Mẫu chung `backend/src/helpers/danhSach.js`: phân trang `{ du_lieu, tong, trang, so_dong }` (so_dong ∈ 10/20/50/100);
cần cả tập thì có trần + header `X-Da-Cat: 1` / `X-Tran-Dong` (route trả mảng) hoặc khoá `da_cat` (route trả đối tượng); xuất file vượt trần → 503 "Danh sách quá lớn, hãy lọc thêm".

## Đã sửa (590)
`banGhi /nguoi` 1000, `banGhi /` (ds_ban_ghi, trước không trần, nay 5000), `chat /nguoi` 2000, `nghiPhep /` 500, `hopThu /` (hop_thu) 100,
`ketNoi /hoi-thoai` 50, `toChuc /` người 5000 (da_cat), `ai /su-dung` 20000 (da_cat), `nhanVien /xuat` 5000 (503).

## Nợ chuẩn (còn cắt, có giới hạn nhưng chưa báo / chưa phân trang)
| File:dòng | Giới hạn | Ghi chú |
|---|---|---|
| backend/src/ai/congCu.js:35 (dsViec) | 20 | kết quả công cụ AI, AI không biết bị cắt; thêm "còn nữa" |
| backend/src/ai/congCu.js:82 | 15 | tìm người cho AI |
| backend/src/ai/congCu.js:170 | 5000 | danh sách người cho AI |
| backend/src/routes/luong.js:113, 134, 175 | 30 / 100 / 150 | thông báo, dòng thời gian, phiên bản: dạng "gần đây", cần phân trang |
| backend/src/routes/nhanVien.js:134 | 30 | nhật ký 1 nhân viên |
| backend/src/routes/nhatKy.js:92, 96 | 8 / 5000 | thẻ tổng quan (thống kê đăng nhập 14 ngày) |
| backend/src/routes/ketNoi.js:312 | 500 | tin cuối của 50 hội thoại: cắt có thể làm thiếu tin cuối |
| database/017_chat.sql:213 (ds_hoi_thoai) | 100 | giới hạn trong hàm chat, chưa trần + cờ |
| database/356:455 (hàm nhật ký) | 200 | chưa cờ |
| database/358 hop_thu_chi_tiet | 500 tin | chi tiết hội thoại, cần cờ trong khoá JSON |
Ngoài ra: các `select` không `.limit` đi qua trần mặc định PostgREST (max-rows, thường 1000) vẫn có thể cắt im — cần rà từng route danh mục (phong_ban, khu_vuc, chuc_danh…) khi dữ liệu lớn.

## Điểm bổ sung (soát vòng 1)
| File:dòng | Giới hạn | Ghi chú |
|---|---|---|
| database/029:167 (tim_doi_tac) | 20 | ô gợi ý / tìm nhanh khách: trần có chủ ý, không phải cắt âm thầm (người dùng gõ thêm để thu hẹp) |
| database/018:222 (tim_tin_nhan) | 30 | tìm tin trong hội thoại: trần có chủ ý, không phải cắt âm thầm; nếu cần xem hết thì làm phân trang sau |

Lưu ý: `ds_ban_ghi` > 5000 thẻ bị cắt (có cờ X-Da-Cat) cho tới khi giao diện T-448 đọc header và hiện cảnh báo / lọc thêm.
