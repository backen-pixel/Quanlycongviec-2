# 08 — Quy trình: nút kết nối (Zalo, Facebook, AI, email, báo cáo…)

Lập 17/11/2026. Đợt 1 đã có mã (migration 025); đợt 2–4 là kế hoạch.

## Vì sao cần hàng đợi

Bộ chạy luồng (023) chạy **trong trigger của Postgres**, chung giao dịch với lần kéo thẻ. Gọi dịch vụ ngoài (Zalo, Facebook,
Claude, SMTP) ở đó thì: dịch vụ chậm → người kéo thẻ phải chờ; dịch vụ lỗi → lần kéo thẻ hỏng theo. Nên:

- Nút **chạy ngay trong DB** (đồng bộ): Module, Duyệt, Thông báo trong app, Điều kiện, Cập nhật việc.
- Nút **chạy nền** (không đồng bộ): DB ghi một dòng `luong_viec` rồi dừng; backend nhặt việc đến hạn (`luong_chay_den_han()`,
  FOR UPDATE SKIP LOCKED), làm việc, báo kết quả; lỗi thì hẹn thử lại (tối đa 3 lần). Hiện có: **Chờ** (chạy tiếp ngay trong DB khi
  đến giờ) và **email**. Zalo / Facebook / AI sau này thêm vào cùng chỗ.
- Mọi bước ghi **`luong_nhat_ky`** (xong / đang chờ / lỗi / bỏ qua + lý do): chi tiết việc → "Nhật ký quy trình"; canvas → "Lần chạy".

## Đợt 1 ✅ (migration 025)

| Nút | Làm gì | Ghi chú |
|---|---|---|
| Điều kiện (nâng Rẽ nhánh) | Mỗi nhánh nhiều điều kiện VÀ / HOẶC; trường chọn từ danh sách (giá trị, ưu tiên, hạn chót, giai đoạn, phụ trách, người tạo, phòng ban, khu vực, công ty, tiêu đề, mô tả, số); phép so theo kiểu trường (rỗng, chứa / không chứa, sau / trước ngày, còn ≤ N ngày tới hạn, quá hạn) | Nhánh kiểu cũ vẫn chạy |
| Chờ / hẹn giờ | Đợi N phút / giờ / ngày, hoặc tới N ngày trước hạn chót (8:00 giờ VN) | Mặc định bỏ nếu việc đã chốt / huỷ; kéo thẻ qua lại không hẹn trùng |
| Cập nhật việc | Đổi ưu tiên, hạn chót = hôm nay + N ngày, giao lại cho vai trò (người ít việc nhất) | Ghi thành lần sửa của "Hệ thống" |
| Thông báo + email | Tuỳ chọn gửi kèm email (BCC) tới email công việc | Cần `SMTP_URL`; người không có email chỉ nhận trong app |

Chưa làm trong đợt 1: nút Cập nhật **chuyển giai đoạn** (dễ tạo vòng lặp, cần thiết kế riêng), **bình luận tự động**
(bình luận phải có người viết — cần "người hệ thống").

## Đợt 2 — AI (cần `ANTHROPIC_API_KEY`)

AI phân loại (mỗi nhãn một cổng, ghi lý do), AI soạn / tóm tắt (ghi thành bình luận, không gửi khách), AI trích thông tin
(điền trường). Hạn mức token theo luồng; câu kiểm "lệnh cài cắm" trong tiêu đề / mô tả.

## Đợt 3 — Zalo OA, Facebook Messenger (cần anh quyết)

Điều kiện trước: **hồ sơ khách hàng** trong CRM (tên, SĐT, Zalo ID, Facebook ID) — thẻ CRM hiện chưa có; đụng dữ liệu cá nhân (Q3 docs/07).
Zalo OA: nhắn chủ động chỉ bằng **ZNS** (mẫu được duyệt, tính phí từng tin). Facebook: chỉ trả lời trong **24 giờ**, app phải qua App Review.
Khoá kết nối lưu theo công ty, chỉ quản lý HST sửa, không bao giờ trả về trình duyệt. Có cả chiều nhận: tin nhắn mới → tạo thẻ CRM.

## Đợt 4 — Lịch, Báo cáo, Webhook

Khởi động theo lịch (vd 8:00 thứ Hai), nút Báo cáo (tổng hợp theo phạm vi người nhận → chuông / email), Webhook / HTTP gọi hệ thống khác.

## Cấu hình máy chủ

`SMTP_URL`, `SMTP_FROM`, `APP_URL`, `LUONG_THO` — xem `.env.example`. Thợ chạy trong tiến trình API, **mặc định chỉ bật khi
`NODE_ENV=production`** (`LUONG_THO=bat` ép bật, `tat` ép tắt) để máy dev trỏ DB thật không nhận việc thật; chạy nhiều bản API
cùng lúc vẫn an toàn (mỗi việc chỉ một bản nhặt). Email chỉ mang mã việc (`[CRM #12]`) và link, không tiêu đề — người nhận theo vai
trò chưa chắc có quyền xem việc.

**Rủi ro đã chấp nhận (18/11/2026):** luồng rẽ nhánh theo `gia_tri` thì người xem được việc (nhật ký "Khớp nhánh N", các bước chạy
sau đó) đoán được khoảng giá trị dù không có quyền xem tiền. Không cấm rẽ nhánh theo tiền. Người thiết kế luồng cần biết điều này.
