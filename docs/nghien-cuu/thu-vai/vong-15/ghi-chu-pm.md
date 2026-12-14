# Vòng 15: ghi chú PM – điều phối

Ngày 14/12/2026. Phiên PM gốc giữ máy chủ dev (web 5174, API 4001). Phiên P (v15-pm) điều phối trên giao diện.

## Bảng mã phiên (SendMessage `to` = mã phiên)

| Vai | Tên phiên | Mã phiên |
|---|---|---|
| PM gốc (giữ máy chủ dev, gộp báo cáo) | phiên gốc | `local_3f83d0ba-cce7-49cc-901e-9ab001784ace` |
| P – PM – Hệ thống | v15-pm | `local_4c25271d-6bc0-4764-823c-b76705802206` |
| S – Sale | v15-sale | `local_8b96b8b0-79e4-4cc5-8de7-103a2952b71f` |
| X – Xưởng | v15-xuong | `local_cf03dcea-18fe-45cb-825d-934c64038bdd` |
| L – Lắp đặt | v15-lapdat | `local_8d349748-22d4-4e25-9bb4-b4c6dc7d1f63` |
| K – Kế toán – Kho | v15-ketoan-kho | `local_31921113-51c0-44ae-a52a-653d0ce6f250` |
| H – Nhân sự – Chung | v15-nhansu | `local_46af4672-b942-49df-b8c1-12a82e726155` |

## Thay đổi tạm phải trả lại cuối vòng (phiên P ghi)

| Lúc | Thay đổi | Trả về | Đã trả |
|---|---|---|---|
| 10:06 14/12 | P0: quyền riêng tạm Thử Kế Toán (NV08293) — Thu mua – Kho "Bật cả nhóm" (6 quyền); CRM "Xem" và "Xem giá trị tiền" phạm vi = Toàn công ty. Đường: Nhân sự → Danh sách nhân viên → tìm "Thử Kế" → hồ sơ → Quyền truy cập → "Thêm / bớt quyền" → "Lưu quyền riêng" | Mở lại hộp, "Tắt cả nhóm" Thu mua – Kho; CRM Xem về "Mình tham gia + nhóm mình", Xem giá trị tiền về "Mình phụ trách" → còn "Không có — đúng theo vai trò" | **Đã trả 11:53 14/12** — dùng nút "Về đúng vai trò" trong hộp (đầu hộp ghi "+ 6 thêm · ↔ 2 đổi phạm vi", đúng 8 thay đổi P0) → "Lưu quyền riêng"; hồ sơ ghi "Không có — đúng theo vai trò." |
| ~10:09 14/12 | P0b-1: Cài đặt CRM → "Pipeline & nhiệm vụ" → "Bộ nhiệm vụ" → Công ty "Công ty Nhôm Kính Phúc Đạt" → "Bộ Deal & Khách hàng" → "Phúc Đạt — Deal" → giai đoạn Báo giá → việc "Báo giá" (bút chì) → "Loại tệp minh chứng bắt buộc": **bỏ chọn "Excel"** → "Lưu mẫu". Chip "Cần tệp: Excel" mất. Giữ nguyên Ưu tiên cao, Chặn chuyển, Cần minh chứng, Úp báo giá | Chọn lại "Excel" → "Lưu mẫu" (chip "Cần tệp: Excel" hiện lại) | **Đã trả ~11:51 14/12** — chọn lại "Excel" → "Lưu mẫu"; dòng việc Báo giá có lại chip "Cần tệp: Excel" |
| ~10:10 14/12 | P0b-2: cùng bộ → giai đoạn Đã khảo sát → việc "Hình ảnh thực tế" → Phiếu khảo sát → trường 6 "Ảnh hiện trạng" (Tệp / ảnh): **bỏ "Bắt buộc"** → "Lưu mẫu". Đã mở lại kiểm: ô trống | Tick lại "Bắt buộc" → "Lưu mẫu" | **Đã trả ~11:52 14/12** — tick lại, lưu, mở lại kiểm: ô "Bắt buộc" trường 6 có dấu |

## Nhật ký

- Trước vòng: 573 + 574 chưa có hiệu lực trên CSDL dev (vòng 14: câu chặn thẻ Lắp đặt vẫn là câu của 279; ô "Người lắp nhận lệnh" trống). Đã nhờ người dùng kiểm và áp lại.
- 10:14 14/12: người dùng báo **đã áp lại 573 + 574** lên CSDL dev. PM gốc báo S, X, L thử lại ô "Người lắp nhận lệnh" và câu chặn Lắp đặt (không còn ghi "chưa áp").
- ~10:15–10:45 CSDL dev nghẽn (57014), giảm tải. PM gốc xem log: mọi câu 15–37 giây, có câu lỗi 57014 statement timeout; không do 573/574. P, K, H tạm dừng 30 phút; ưu tiên luồng S → X → L.
- Phiên P lượt 1 tới 10:31: P0, P0b xong (đã đánh thức K 10:07, S ~10:11). P1, P3, P5, P7 Đạt; P2, P4 Đạt một phần (P4 có 1 Lỗi: "Người mặc định" CRM liệt kê cột pipeline Mặc định, không phải cột Phúc Đạt). P6 Không thử được (Tổng quan dự án 503 do quá giờ). Thẻ thử của P: CRM #507 "[THỬ-V15-P] P3 thử thùng rác…" (0900000159), đã xoá rồi khôi phục.
- H xong lượt 1 (H1–H7, 0 chặn việc). H4 Không thử được: công ty chưa có mẫu báo cáo hằng ngày (lặp vòng 13 H5). P **không tạo mẫu** — tạo mẫu là cấu hình, ngoài P0/P0b; để người dùng quyết.
- ~10:15–10:50 14/12: CSDL dev nghẽn (57014 statement timeout, 503 sau 9–37 giây) khi 6 phiên chạy cùng lúc. PM gốc cho K, H, P tạm dừng.
- ~10:50: log API báo thiếu hàm `doi_cong_ty_crm_gan_nhat` (572) → lần áp 10:14 không vào CSDL của API (`wlgpcrykuemptxmmgkfu`). S5, X4, L5 Lỗi vì lý do này.
- Sau đó: người dùng áp lại 565→574 vào đúng dự án, câu kiểm `pg_proc` ra true cho 567, 568, 572, 573, 574. PM gốc đánh thức lại các phiên (S, X, L, P trước; K sau 15 phút; H sau 20 phút). Bốn phiên S, X, K, H và P từng dừng vì token Claude hết hạn (401).
- H xong lượt 2 (Đạt 3, Đạt một phần 3, Lỗi 0, Không thử được 1 — H4 chưa có mẫu báo cáo; 0 chặn việc). Còn chờ S, X, L, K báo xong trước khi P trả P0/P0b.
- 11:51–11:53: PM gốc báo cả năm phiên S, X, L, K, H xong. P trả P0, P0b-1, P0b-2, mở lại kiểm từng chỗ. Thẻ thử của P: CRM #507 còn lại (giai đoạn Mới, [THỬ-V15-P]) — để người dùng dọn nếu muốn.
