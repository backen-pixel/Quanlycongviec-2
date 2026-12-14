# Vòng 12: ghi chú PM – điều phối

PM: tài khoản quản trị HST "Nội thất Mẫu" (Nguyễn Quản Trị), `pm.localhost:5174`, Claude in Chrome "Browser 1". Ngày 11/12/2026, giờ theo máy.
Chỉ bấm giao diện. Không API / SQL / JavaScript trong trang, không sửa code, không commit.

## Bảng mã phiên

| Vai | Tên phiên | Mã phiên |
|---|---|---|
| PM | phiên gốc (soạn HUONG-DAN, chạy máy chủ dev) | — |
| Sale (S) | v12-sale | `local_a90d2b88-1f9a-4802-945a-34667915400c` |
| Quản đốc xưởng (X) | v12-xuong | `local_ef59e0a8-4af6-4253-9f0e-d2c177fc8718` |
| Điều phối / đội lắp (L) | v12-lapdat | `local_f262c518-2e68-4a09-8dc2-8af7807e580a` |
| Kế toán (K) | v12-ketoan | `local_c54fe5d2-5d94-4375-84cc-111887b38d2e` |

## Nhật ký

- Đầu vòng: máy chủ dev tắt; PM bật bằng `preview_start` (backend 4001, frontend 5174). **Máy chủ chạy dưới phiên PM.**
- Claude in Chrome lỗi "No group with id" 5 lần liền; người dùng mở lại Chrome thì chạy.
- 22:13: Kế toán nhờ (bình luận #451) tạo NCC ở công ty khác cho K7. PM tạo `[THỬ-V12-K] NCC công ty khác` ở **Công ty Metalla** (Mua hàng → Nhà cung cấp), trả lời trong thẻ. HST không có "Tủ Bếp Phúc Đạt" như Kế toán gợi ý.
  - Nhỏ: mở thẻ bằng đường dẫn, hàng tab xê dịch khi tải xong (tab "Hội thoại" hiện rồi mất), bấm nhầm sang Lịch sử.
- **22:16 đổi cài đặt chung (phải trả lại cuối vòng)**: Sale kẹt cổng chốt deal #451, việc "Hình ảnh thực tế" đòi "Ảnh hiện trạng" (Chrome không chọn được tệp). PM vào Cài đặt CRM → Pipeline & nhiệm vụ → Bộ nhiệm vụ → Công ty Nhôm Kính Phúc Đạt → Bộ Deal & Khách hàng → "Phúc Đạt — Deal" → "Hình ảnh thực tế" → Sửa → trường 6 "Ảnh hiện trạng" bỏ "Bắt buộc" → Lưu mẫu. Đã báo Sale ở #451. **Chờ Sale báo đủ deal qua cổng thì bật lại.**
  - Nhỏ: lúc mở lại thẻ, danh sách phía sau hiện dòng đỏ "Máy chủ đang bận…".
- 22:24 Kế toán nhờ K6 (người mặc định / việc cho cột Hoá đơn rồi đổi người). PM kiểm, **22:30 trả "không có chỗ"** ở #451:
  - Cài đặt CRM › Người mặc định chỉ có 9 giai đoạn mẫu (Tiếp nhận … Chăm sóc sau bán), không có cột của pipeline Phúc Đạt (Hoá đơn, Vận chuyển/lắp đặt).
  - Bộ nhiệm vụ "Phúc Đạt — Deal" cũng không có cột Hoá đơn. Mẫu việc chỉ giao theo vai "Người phụ trách", không chọn đích danh người.
  - Lần tải chậm, tiêu đề Bộ nhiệm vụ hiện mã thô "Giai đoạn mã bao_gia (pipeline khu vực)" thay cho tên cột.
- **22:25–22:30 CSDL dev nghẽn**:
  - Log backend: Supabase `57014 canceling statement due to statement timeout`.
  - `PUT /api/chung-tu/…` 503 sau 15 giây. `GET /api/chung-tu/…` và `/api/chung-tu/ban-ghi/<#451>` 503 sau 57–60 giây.
  - Nhiều GET khác 10–60 giây. Web "Đang mở QLCV2…" hơn 35 giây.
  - PM báo cả 4 vai: gặp thì ghi "Không thử được — máy chủ chậm", không bấm lặp. Nghi do thao tác sửa HD-00058 (K3 của Sale) giữ khoá; chưa kiểm (không chạy SQL).
  - Danh sách CRM phía sau thẻ hiện "Máy chủ đang bận, chưa tải xong".
- Sale báo S0 xong: deal #451 qua cổng ảnh, thẻ SẢN XUẤT #40. PM **chưa bật lại "Bắt buộc"**: theo HUONG-DAN, bật lại cuối vòng, vì Đội lắp / Kế toán có thể còn đưa thẻ riêng qua cổng chốt.
- 22:38 Kế toán nhờ dựng deal riêng cho K5 (thu đủ thì tắt quá hạn). **22:39 PM giao Sale** dựng `[THỬ-V12-K] K5 thu đủ — chị Thử K`, SĐT 0900000129, 10 tr, hạn đã qua nếu được, tới cột Hoá đơn, thêm Thử Kế Toán làm thành viên. Lý do: đi qua báo giá → chốt → hoá đơn → bàn giao là việc của Sale.
- Sale trả K3 / K2 vượt (22:32):
  - Sửa tăng hoá đơn đã thu tiền: không khoá, không hỏi lý do.
  - Sửa giảm: bắt nhập lý do.
  - Đơn đã lập hoá đơn thì khoá dòng hàng.
  - Thu vượt số còn nợ: bị chặn.
  - Lần lưu đầu báo "Máy chủ đang bận" lúc CSDL nghẽn.
- 22:38 máy chạy lại bình thường (thẻ mở khoảng 10 giây).
- 22:44 Đội lắp không thấy Lắp đặt #5 (Danh sách / Kanban / ô tìm đều không có). Chuông "Thử Sản Xuất thêm bạn vào SX #40" bấm không mở thẻ.
  - PM mở #5: "Chưa giao", Thành viên (0), dù ghi chú VC ghi "X6 bàn giao Lắp đặt cho đội Thử Lắp Đặt". **Lặp lại lỗi vòng 11**: chọn đội lúc bàn giao không giao thẻ cho đội.
  - **22:47 PM giao Phụ trách = Thử Lắp Đặt** (Sửa thông tin), bình luận ở #5, báo Đội lắp.
- Sale báo: máy chủ dev quá tải từng đợt từ khoảng 22:30 (lưu báo "Máy chủ đang bận, chưa tải xong", mở trang 15–25 giây). Sale đang dựng thẻ K5 **#453** cho Kế toán.
- **Kế toán xong lượt 1** (`ke-toan.md`, PM đã đọc bảng tổng):
  - 7 tình huống: Đã khỏi 3 (K1, K5, K7) · Khỏi một phần 3 (K2, K3, K4) · Còn lỗi 1 (K6) · chặn việc 0.
  - Chỗ gây phiền: thu vượt chặn hẳn, khách trả thừa không ghi được; sửa tăng hoá đơn đã thu không hỏi lý do, lý do sửa giảm không hiện ở đâu; ô tổng hoá đơn ở Công nợ và Phải thu lệch 10 tr; không có chỗ gán người cho cột Hoá đơn.
  - Quyền tạm vẫn giữ tới cuối vòng (phòng khi chạy lượt 2).
- **Xưởng xong lượt 1** (`xuong.md`, xong 23:20, PM đã đọc bảng tổng):
  - 12 tình huống: Đã khỏi 6 · Khỏi một phần 5 (X2, X3, X5, X6, X12) · Còn lỗi 0 · Không thử được 1 (X4: pipeline SX không cột nào bắt buộc hạn).
  - Gốc của lỗi #5 "Chưa giao": hộp Bàn giao Lắp đặt **không có ô chọn người / đội lắp**; "đội Thử Lắp Đặt" chỉ nằm trong ghi chú. SX #40 cũng sinh ra "Chưa giao".
  - Nút Tiếp nhận im lặng khi thất bại lúc CSDL nghẽn: không tính chặn việc, chỉ giữ phần "thất bại không báo".
  - Chỗ gây phiền:
    - qua giai đoạn không đóng / không hỏi việc của giai đoạn trước;
    - dời ngày lắp chỉ dời một mốc;
    - xưởng không xem được thẻ Lắp đặt;
    - bình luận deal ↔ SX không thông nhau;
    - "Thêm phân công" ở tab Phát sinh tạo được phân công không hạn.
- **Kẹt L3**: Đội lắp chuyển #5 sang Lắp đặt bị chặn đúng ("xưởng chưa bàn giao … đang ở Kiểm tra chất lượng"). SX #40 đã bấm "Bàn giao Lắp đặt" ở tab Phát sinh nhưng **chưa sang cột Bàn giao Lắp đặt**. Đội lắp nhờ bằng bình luận @Tất cả ở #5 (23:02), nhưng bình luận #5 không tới xưởng (X6). PM nhắn thẳng phiên Xưởng chuyển cột rồi báo Đội lắp.
  - Đáng ghi vào báo cáo: hai bước "bàn giao" (nút ở Hành trình và cột Kanban) dễ tưởng là một.
- Đội lắp L2: Khỏi một phần (Sale dời lắp #5 sang 22/12; hạn thẻ và lấy hàng không dời theo, khớp X5).
- **Đội lắp xong lượt 1** (`doi-lap.md`, PM đã đọc bảng tổng):
  - 7 tình huống: Đã khỏi 1 (L4) · Khỏi một phần 5 (L2, L3, L5, L6, L7) · **Còn lỗi 1 (L1) · chặn việc 1**.
  - L1: thẻ Lắp đặt sinh ra chưa có phụ trách, 0 thành viên — lần 3 liền (vòng 10, 11, 12), đúng lỗi QLCV1 "chuyển cho đội lắp thì không thấy đơn".
  - L3: câu chặn bảo chờ cột "Bàn giao Lắp đặt", nhưng **pipeline SX không có cột tên đó** → câu chặn chỉ sai chỗ. Hạn thẻ 19/12 < ngày lắp 22/12.
  - Gây phiền khác: không đổi được giờ lắp; lịch hẹn không lên Lịch lắp tuần; không @ được Xưởng; không đọc được bình luận deal / SX.
- **Sale xong lượt 1** (`sale.md`): 14 + S0, Đã khỏi 5 · Khỏi một phần 6 · Còn lỗi 1 (S12) · Không thử được 2 · chặn việc S12 + cổng ảnh.
- Cuối vòng (khoảng 23:20–23:36):
  - PM chạy P1–P4.
  - S12: tài khoản quản trị tạo được sự kiện, vậy là quyền của vai Sale.
  - **Bật lại "Bắt buộc" ảnh**, mở lại kiểm thấy đã tích.
  - **Thu hồi quyền tạm Thử Kế Toán** ("Về đúng vai trò" → "Không có — đúng theo vai trò").
  - Viết `bao-cao-tong-hop.md`.
- Sale báo (bình luận #451, 22:24): ô @ không gợi ý "Thử Sản Xuất", "Thử Lắp Đặt".
- Hai agent chỉ đọc gom 38 lỗi từ repo QLCV1 và 44 lỗi từ log Claude; PM lọc còn 52 tình huống ở `HUONG-DAN.md`.

## P0: quyền tạm cho Thử Kế Toán (giả định của vòng thử, thu hồi cuối vòng)

Lúc mở: "Không có — Đúng theo vai trò". Đường đi: chọn phân hệ Nhân sự → ô tìm trên cùng "Thử Kế Toán" → Enter → NV08293 → Quyền truy cập → Thêm / bớt quyền.

| Nhóm | Quyền | Cấp tạm |
|---|---|---|
| Thu mua – Kho | 6 quyền | "Bật cả nhóm" |
| CRM — Kinh doanh | Xem | Toàn công ty (vai: Mình tham gia + nhóm mình) |
| CRM — Kinh doanh | Xem giá trị tiền | Toàn công ty (vai: Mình phụ trách) |

Sau lưu: 8 nhãn "+ Xem, + Xem kho, + Kiểm kê / quản lý kho, + Lập đơn mua, + Xem thu mua, + Nhập / xuất kho, + Duyệt đơn mua, + Xem giá trị tiền".
Ghi chú: ô tìm trên cùng ở phân hệ CRM chỉ tìm lead / deal; phải đổi sang phân hệ Nhân sự thì ô mới tìm nhân viên (nhỏ).
