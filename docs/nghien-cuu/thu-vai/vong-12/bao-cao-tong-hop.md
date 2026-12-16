# Vòng 12: báo cáo tổng hợp — lỗi cũ của QLCV1 có lặp lại trên QLCV-2 không

11/12/2026, 18:10–23:40. Năm vai, mỗi vai một phiên Claude Code bấm web dev bằng Claude in Chrome: PM (phiên gốc), Sale, Xưởng, Đội lắp, Kế toán.
Tình huống lấy từ repo QLCV1 (38 lỗi) và log các phiên Claude của QLCV1 (44 lỗi), lọc còn các ca bấm lại được: `HUONG-DAN.md`.
Biên bản từng vai: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`. Nhật ký điều phối: `ghi-chu-pm.md`.

**Môi trường.**
- CSDL dev nghẽn từng đợt, nặng nhất 22:25–22:38:
  - log backend có `statement timeout` và 503 sau 15–60 giây;
  - web mở hơn 35 giây.
- Các vai được dặn ghi "Không thử được — máy chủ chậm" và không bấm lặp. Những chỗ "lưu không ăn" lúc nghẽn ghi riêng, không tính là lỗi nghiệp vụ.
- Thư mục làm việc có migration 565–572 chưa commit. Chưa kiểm CSDL dev đã áp chưa. Một ca (S14) đánh dấu "có thể do bản chưa áp".

## Trả lời câu hỏi chính

**Phần lớn lỗi cũ của QLCV1 không lặp lại nguyên dạng.** Còn 3 chỗ lặp hoặc chặn việc, đứng đầu là lỗi "chuyển cho đội lắp thì không thấy đơn": lần thứ 3 liền.

- 45 tình huống chấm được (không tính bước dựng S0, P0 cấp quyền, P6 gom kết quả):
  - **Đã khỏi:** 15
  - **Khỏi một phần:** 23
  - **Còn lỗi:** 3
  - **Không thử được:** 4
- Chặn việc: 2 trên phần mềm (L1, S12) và 1 do môi trường thử (cổng ảnh, Chrome không chọn được tệp).
- Lỗi cũ đã khỏi hẳn:
  - bấm đúp ghi thu ra hai khoản;
  - thu số 0, số âm, chữ;
  - nhà cung cấp công ty khác lẫn vào đơn mua;
  - thẻ chờ tiếp nhận bị đếm vào "đang lắp";
  - chuông việc SX mở sai thẻ;
  - thẻ nhảy về cột cũ sau khi tải lại;
  - dời lịch lắp lưu lỗi ngầm, lệch giờ;
  - tạo sự kiện xong không thấy trên lịch (ở phân hệ Sự kiện);
  - xoá việc có việc con;
  - việc thường lọt vào Phát sinh.

| Vai | Số ca | Đã khỏi | Khỏi một phần | Còn lỗi | Không thử được | Chặn việc |
|---|---|---|---|---|---|---|
| Sale (S1–S14) | 14 | 5 | 6 | 1 (S12) | 2 (S8, S14) | 1 (S12) · cổng ảnh ở S0 |
| Xưởng (X1–X12) | 12 | 6 | 5 | 0 | 1 (X4) | 0 |
| Đội lắp (L1–L7) | 7 | 1 | 5 | 1 (L1) | 0 | 1 (L1) |
| Kế toán (K1–K7) | 7 | 3 | 3 | 1 (K6) | 0 | 0 |
| PM (P1–P5) | 5 | 0 | 4 | 0 | 1 (P4) | 0 |
| **Cộng** | **45** | **15** | **23** | **3** | **4** | **2** |

## Ba chỗ nặng nhất

1. **L1 — Thẻ Lắp đặt sinh ra không có ai phụ trách (chặn việc, lần 3: vòng 10, 11, 12).**
   - Diễn biến:
     - Xưởng bấm "Bàn giao Lắp đặt", thẻ Lắp đặt #5 ra "Chưa giao", 0 thành viên.
     - Đội lắp không thấy thẻ ở Danh sách, Kanban, ô tìm.
     - Chuông chỉ có tin "thêm bạn vào SX #40", bấm không mở thẻ.
     - PM giao tay sau khoảng 3 phút.
   - Gốc (Xưởng X6):
     - hộp Bàn giao Lắp đặt **không có ô chọn người / đội lắp**;
     - chữ "đội Thử Lắp Đặt" chỉ nằm trong ghi chú;
     - thẻ SX #40 cũng sinh ra "Chưa giao".
   - Đề xuất:
     - hộp bàn giao có ô chọn đội / người lắp, mặc định lấy người mặc định của cột Tiếp nhận;
     - nếu để trống thì báo quản trị / điều phối ngay.
   - Giữ như cũ: điều phối giao tay, nhưng chuông phải báo "có thẻ Lắp đặt chưa giao".
2. **S12 — Sale không tạo được sự kiện (chặn việc).**
   - Tạo sự kiện ở CRM → Sự kiện báo "Không có quyền tạo bản ghi ở vị trí này", có hay không gắn deal cũng vậy.
   - PM thử bằng tài khoản quản trị thì tạo được ngay (`[THỬ-V12-P] PM thử tạo sự kiện (S12)`); Đội lắp cũng tạo được (L6). Vậy đây là **quyền của vai Sale**, không phải chức năng hỏng.
   - Việc bắt buộc "Tạo sự kiện" ở cột Chờ khảo sát ghi "nút Thao tác → Lịch hẹn", nhưng menu Thao tác không có mục đó. Sale chỉ qua được bằng bấm "Xong" suông.
   - Đề xuất:
     - vai Sale có quyền tạo sự kiện trên deal mình phụ trách;
     - câu báo nói rõ thiếu quyền gì;
     - sửa chú thích việc trỏ đúng nút.
3. **Hai chữ "bàn giao" không khớp nhau giữa Sản xuất và Lắp đặt (L3, X6).**
   - Thẻ Lắp đặt bị chặn với câu "Chờ xưởng tới cột 'Bàn giao Lắp đặt'", nhưng **pipeline Sản xuất không có cột tên đó**: cột cuối là "Hoàn thành – đóng gói".
   - Xưởng đã bấm nút "Bàn giao Lắp đặt" ở Hành trình nhưng thẻ còn ở Kiểm tra chất lượng. Hai bên chờ nhau, PM phải gỡ.
   - Bình luận @ của Đội lắp ở thẻ Lắp đặt không tới Xưởng.
   - Đề xuất: câu chặn lấy đúng tên cột cuối của Sản xuất. Giữ như cũ: chỉ sửa tên cột trong câu.

## Khỏi một phần: chỗ gây phiền đáng sửa

Nhiều chỗ chung một gốc, gom lại:

- **Ngày lắp dời mà các mốc khác đứng yên** (X5, L2, L3, S11).
  - Sale dời lắp 20 → 22/12: hạn thẻ Lắp đặt vẫn 19/12, ngày lấy hàng và ngày xưởng xong không đổi.
  - Từ 19/12 thẻ sẽ báo quá hạn oan.
  - Không đổi được giờ lắp.
- **Bình luận không thông giữa deal, thẻ SX, thẻ Lắp đặt** (X11, L7, P5).
  - @ ở deal không tới xưởng / đội lắp.
  - Đội lắp không @ được Xưởng.
  - Ô @ không gợi ý "Thử Sản Xuất", "Thử Lắp Đặt".
- **Hoá đơn đã thu tiền** (K3, K2, K4):
  - sửa **tăng** không hỏi lý do;
  - lý do sửa giảm không hiện ở đâu;
  - thu vượt bị chặn hẳn nên khách trả thừa không ghi được;
  - ô tổng hoá đơn ở Công nợ và Phải thu lệch 10 tr.
- **Không có chỗ gán người cho cột Hoá đơn / Vận chuyển-lắp đặt** (K6).
  - Cài đặt CRM › Người mặc định chỉ có 9 giai đoạn mẫu, không có cột của pipeline Phúc Đạt.
  - Bộ nhiệm vụ không có cột Hoá đơn.
  - Mẫu việc chỉ giao theo vai "Người phụ trách".
- **Giai đoạn và việc** (X2, X3, X12, S6):
  - qua giai đoạn không hỏi việc còn mở của giai đoạn trước;
  - thẻ Hoàn thành vẫn đỏ "quá hạn" tới khi bấm "Đóng việc còn mở";
  - "Thêm phân công" ở tab Phát sinh tạo được phân công không hạn;
  - gia hạn mất lặng lẽ khi hộp bị đóng.
- **Tìm kiếm** (S2, S13, X7):
  - SĐT chỉ có ở hồ sơ khách không ra kết quả;
  - mã đơn DH và SĐT không tìm được ở trang ngoài CRM;
  - ô tìm Sản xuất không tìm theo SĐT.
- **Đội lắp chọn người** (L5): phân công phát sinh chỉ chọn được thành viên thẻ, mà thẻ Lắp đặt sinh ra 0 thành viên (cùng gốc L1).
- **Lịch** (L6): lịch hẹn tạo ở Sự kiện không lên "Lịch lắp tuần".
- **Báo giá** (S7): gõ "3.5" thành 35.
- **Tổng quan CRM** (P2): ô Quá hạn 12 khớp danh sách và bảng theo người. Nhưng khối "Cần xử lý ngay" ghi "8 quá hạn" và chỉ liệt kê 8 thẻ (kiểu lỗi QLCV1 "241 quá hạn chỉ thấy 23").

## Phần của PM (P1–P5)

| # | Tình huống | Mức | Ghi chú |
|---|---|---|---|
| P1 | Ô "Giá trị đang theo", chuông quản trị | Khỏi một phần | 999,9 tr → 912,8 tr, khớp (deal #451 100 tr sang Khách hàng, thêm #452 12,87 tr); chuông có tin @ của Kế toán. Không kiểm chuông lúc Sale tạo lead / hoá đơn |
| P2 | Đếm Quá hạn ở CRM / Tổng quan | Khỏi một phần | 12 = 12 = cộng theo người; "Cần xử lý ngay" ghi 8. Lọc khu vực con không thử |
| P3 | Trang Quản lý phát sinh | Khỏi một phần | Không lẫn việc thường; phân công L5 của Đội lắp hiện đúng. Bộ lọc không có ô Công ty (lọc qua ô công ty trên cùng — nhỏ). Phát sinh cho người công ty khác không thử |
| P4 | Lead trùng SĐT với khách công ty khác | Không thử được | Ở công ty khác, hộp Tạo thẻ báo "Người phụ trách không thuộc công ty này" dù ô hiện "— Chưa giao —"; PM không giao cho người thật của công ty kia nên dừng. Gõ SĐT trùng thì chưa thấy cảnh báo nào trước khi bấm Tạo |
| P5 | Chuông các vai báo về | Khỏi một phần | Chuông việc SX mở đúng (X8). Tin "thêm bạn vào SX #40" bấm không mở thẻ (L1); @ ở deal không tới xưởng / đội lắp |

## Không thử được (4) và lượt 2

- **S8 gộp hai lead:** không có chức năng gộp thẻ.
- **S14 bàn giao SX lần hai:** QLCV-2 không cho bàn giao lần hai qua Kế hoạch. Còn "Đơn phát sinh" bấm tạo thì không ra thẻ và không báo gì: có thể do 565–572 chưa áp.
- **X4 cột bắt buộc hạn:** pipeline Sản xuất không cột nào bật "bắt buộc hạn".
- **P4:** như trên.

**Lượt 2: không chạy.**
- Vòng này không sửa code, nên chạy lại các ca đã chấm sẽ ra cùng kết quả.
- Các ca "Không thử được" cần cấu hình hoặc chức năng mới chứ không cần máy rảnh: bật hạn cho một cột SX, có chức năng gộp, áp 565–572.
- Nên chạy lượt 2 sau khi sửa L1 / S12 / câu chặn L3.

## Việc PM đã làm thay / thay đổi tạm trên dev

| Giờ | Việc | Trả lại |
|---|---|---|
| 18:23 | Cấp quyền tạm Thử Kế Toán (Thu mua – Kho 6 quyền; CRM Xem + Xem tiền toàn công ty) | **Đã thu hồi khoảng 23:30** — "Không có — đúng theo vai trò" |
| 22:13 | Tạo NCC `[THỬ-V12-K] NCC công ty khác` ở **Công ty Metalla** (K7) | Để lại (dữ liệu thử, có nhãn) |
| 22:16 | Bỏ "Bắt buộc" ở "Ảnh hiện trạng" (mẫu "Hình ảnh thực tế", bộ "Phúc Đạt — Deal") | **Đã bật lại khoảng 23:30**, mở lại kiểm thấy đã tích |
| 22:30 | Trả K6 "không có chỗ" | — |
| 22:39 | Giao Sale dựng deal K5 (#453) | Để lại (dữ liệu thử) |
| 22:47 | Giao Phụ trách Lắp đặt #5 = Thử Lắp Đặt | Để lại (đúng nghiệp vụ) |
| 23:25 | Nhờ Xưởng chuyển SX #40 (đã ở cột cuối từ 23:18) | — |
| khoảng 23:30 | Tạo sự kiện `[THỬ-V12-P] PM thử tạo sự kiện (S12)` ngày 11/12 để kiểm quyền | Để lại (dữ liệu thử) |

Dữ liệu thử sinh trong vòng: deal #451, #452, #453; SX #39, #40; Lắp đặt #5; HD-00058, HD-00060; NCC ở Metalla; các sự kiện L6 / P. Không đụng thẻ thật, không gửi tin cho người thật.

## Lặt vặt (nhỏ, gom)

- Mở thẻ bằng đường dẫn: hàng tab xê dịch khi tải xong (tab "Hội thoại" hiện rồi mất), dễ bấm nhầm.
- Lúc tải chậm, tiêu đề Bộ nhiệm vụ hiện mã thô "Giai đoạn mã bao_gia (pipeline khu vực)".
- Ô tìm trên cùng ở CRM chỉ tìm lead / deal; phải sang phân hệ Nhân sự mới tìm được nhân viên.
- Trang CRM không có ô chọn công ty; muốn đổi công ty phải sang trang khác (vd. Mua hàng).
- Nhật ký hồ sơ nhân viên ghi "Thêm quyen_rieng """ (mã thô, tên quyền rỗng).
- Nút Tiếp nhận (SX) thất bại im lặng lúc CSDL nghẽn — không câu báo.
- Đội lắp: mục "Dự án" trong menu dẫn về chính trang Lắp đặt; chữ "Chưa nhận" dễ hiểu nhầm; ô Lấy hàng vẫn đếm ngược sau khi đã qua Vận chuyển; cho nhảy Tiếp nhận → Lắp đặt không hỏi.
- Kế toán: hai khối "Phân công phát sinh" và "Phát sinh (0)" tên gần giống, dễ tưởng chưa ghi.

## Đã sửa sau vòng (12/12, chưa commit, chưa áp lên CSDL dev)

- **L1**:
  - Migration `573_ban_giao_ld_chon_nguoi.sql`: hộp Bàn giao Lắp đặt có ô bắt buộc "Người lắp nhận lệnh".
  - Danh sách gồm người của đơn vị lắp có quyền xem Lắp đặt. Người mặc định của cột đầu đứng trước.
  - Người được chọn phụ trách thẻ và được báo. Chọn người ngoài đơn vị thì bị chặn.
- **L3**: câu chặn ở thẻ Lắp đặt nêu đúng tên cột bàn giao của Sản xuất (cột có cờ, ví dụ "Hoàn thành – đóng gói"). Điều kiện chặn giữ nguyên.
- **S12**:
  - Gốc: Thử Sale mang vai **"Kinh doanh"** (vai tự tạo). Vai này chưa được cấp mục **Sự kiện – Lịch lắp đặt** (0/7 quyền). Vì vậy mục "Lịch hẹn" trong Thao tác cũng ẩn. Chú thích việc vẫn đúng khi vai có quyền.
  - Đã sửa: hộp Tạo sự kiện báo rõ "Vai trò của bạn chưa có quyền «Tạo» ở mục …", và nút Tạo bị mờ.
  - Đã cấp trên CSDL dev (12/12, người dùng đồng ý, làm qua Hệ thống → Phân quyền & Vai trò): vai Kinh doanh có Xem / Sửa / Chuyển giai đoạn = Mình tham gia; Tạo / Chốt / Huỷ = Mình phụ trách; không cấp Xem giá trị tiền.
- Test: SQL 248/248 đạt, 0 migration lỗi (PGlite). Backend 204/204. Frontend 107/107, build được.
- Thử lại trên Chrome (12/12, sau khi cấp quyền):
  - **S12: Đã khỏi.** Thử Sale tạo được `[THỬ-V12-S] S12 lượt 2 sau cấp quyền` (Gặp khách, 12/12). Hộp không còn cảnh báo thiếu quyền.
  - Menu Thao tác của deal #452 có mục "Lịch hẹn" (10 mục, trước là 9).
  - **L1, L3: chưa thử.** 573 chưa áp được lên CSDL dev, vì công cụ của phiên PM không kết nối được dự án dev.
  - Trong lúc chờ: hộp Bàn giao Lắp đặt trên web dev hiện danh sách người lắp trống và nút Bàn giao bị mờ. Áp 573 xong thì hết.
