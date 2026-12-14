# Vòng 15: biên bản Nhân sự – Chung (H)

Phiên `v15-nhansu`. Claude in Chrome, Browser 1, tab riêng. Tài khoản quản trị HST "Nguyễn Quản Trị", `pm.localhost:5174`, HST Phúc Đạt. Ngày 14/12/2026.
Bắt đầu trễ: lúc 10:00 máy chủ dev tắt (cổng 5174, 4001 không nghe); PM gốc bật lại.
Máy chủ chậm suốt buổi (đầu trang ghi "Máy chủ hoạt động · 14000–20000ms" lúc cao điểm), vì sáu phiên chạy cùng lúc. Các lỗi "máy chủ bận" dưới đây bấm lại là được.
Dữ liệu thử: nhân viên `[THỬ-V15] Nhân Viên Mười Lăm` (NV08296, không tài khoản), thẻ Không gian chung #1, Kế hoạch #1, Sự kiện #25, nhóm tin nhắn `[THỬ-V15-H] Nhóm thử`, đầu việc Bảng tuần, đơn nghỉ 28/12 và 29/12 của quản trị (đã từ chối / huỷ).
Không đụng 4 tài khoản thử vai và nhân viên thật. Không tạo tài khoản. Không lưu cấu hình (chức danh, mẫu báo cáo, giờ làm, vùng lương).

Đường thao tác: `duong/nhan-su.md`, `duong/chung.md`.

---

## H1 — Thêm nhân viên thử (không tài khoản)
**L1 · quản trị**

1. **Diễn biến:** Trang chủ → thẻ "Nhân sự" → "Vào phân hệ →" (bấm vào thân thẻ thì không mở) → "Danh sách nhân viên" gõ "THỬ-V15": chưa có, tổng 27 → nút "Thêm mới nhân sự" → bước 1 họ tên → bước 2 phòng "Hành chính - Nhân sự", khu vực TP.HCM, quản lý Nguyễn Quản Trị, lương 9.000.000 → bước 3 để trống email (vai mặc định "Nhân viên") → bước 4 "Rà soát lần cuối" ("Cấp tài khoản: Không") → "Lưu hồ sơ nhân sự". Ra hồ sơ NV08296. Bấm "Xem thông tin nhạy cảm": lương 9.000.000 đ, số HĐ tự sinh.
2. **Kết cục:** **Đạt một phần.** Lưu được, có phòng, khu vực, quản lý; danh sách lên 28. **Không gán được chức danh** (công ty 0 chức danh, như vòng 13).
3. **Chức năng:** Thêm mới nhân sự 4 bước (tự lưu nháp), hồ sơ, xem thông tin riêng.
4. **Hướng dẫn "?":** không mở; gợi ý cột phải từng bước đủ dùng.
5. **Chỗ chưa giải được:**
   - Ô chức danh trống, không có câu chỉ đường. **Gây phiền** (lặp vòng 13).
   - Khối "Phân quyền & Quản trị bảo mật" trên hồ sơ liệt kê ~60 dòng quyền **không có tên nhóm** ("Chốt / thắng · Chỉ bản thân" lặp 7 lần), không biết dòng nào thuộc CRM, Sản xuất hay Lắp đặt. **Gây phiền.**
   - Bấm "Xem thông tin nhạy cảm" có câu "Lần xem này được ghi nhật ký kiểm toán", nhưng khung "Nhật ký hoạt động gần nhất" của hồ sơ không thêm dòng. **Nhỏ.**
   - Vai "Nhân viên" mô tả lệch quyền thật (lặp vòng 13). **Gây phiền.**
6. **Đề xuất:** khối quyền trên hồ sơ gom theo nhóm như hộp "Quyền riêng" (giữ như cũ: để danh sách phẳng, thêm tên nhóm đầu mỗi dòng). Ô chức danh trống thì hiện "Công ty chưa có chức danh — thêm ở Danh mục chức danh".
7. **Trao đổi:** không.

## H2 — Chức danh, sơ đồ tổ chức: nhân viên mới nằm ở đâu
**L1 · quản trị**

1. **Diễn biến:** "Danh mục chức danh": 0 chức danh, cột phải có hộp "Thêm chức danh mới" (không lưu, là cấu hình). "Sơ đồ tổ chức": khối Phúc Đạt "28 nhân sự", phòng "Hành chính - Nhân sự 3", "QL PHÒNG BAN Chưa có". Bấm thẻ phòng: không mở gì. Quay lại "Danh sách nhân viên" → "Bộ lọc" → Phòng ban "Hành chính - Nhân sự" → "Xong": 3 dòng, có NV08296.
2. **Kết cục:** **Đạt một phần.** Tìm được người qua Bộ lọc; sơ đồ chỉ cho số người, không cho danh sách; không có chức danh để xem.
3. **Chức năng:** Danh mục chức danh, Sơ đồ tổ chức, Bộ lọc danh sách.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:** sơ đồ không bấm vào phòng để xem ai trong phòng. **Nhỏ.** Sơ đồ quản trị HST hiện cả 5 công ty, phải cuộn tìm Phúc Đạt. **Nhỏ.**
6. **Đề xuất:** bấm thẻ phòng thì mở Danh sách nhân viên đã lọc sẵn phòng đó (giữ như cũ: thẻ không bấm được).
7. **Trao đổi:** không.

## H3 — Đơn nghỉ: tạo, duyệt / từ chối, lịch
**L1 · quản trị**

1. **Diễn biến:**
   - "Nghỉ phép": form "Gửi đơn xin nghỉ" **không có ô chọn nhân viên**; NV08296 không có tài khoản nên không tạo đơn hộ được. "Tất cả đơn" chỉ có đơn vòng 13 (Từ chối).
   - Tạo đơn cho chính quản trị: Phép năm, 28/12 nửa ngày sáng. Lịch nhỏ: bấm 28 lần 1 ra khoảng 14→28; bấm lần 2 mới thành 28→28.
   - "Gửi đơn": hiện "Đã gửi đơn — chờ người quản lý duyệt" nhưng danh sách và ô "Đang chờ duyệt" **không cập nhật**; bấm sang "Đơn của tôi" mới thấy đơn "Chờ duyệt", ô 0.5 / 1.5.
   - Trên đơn của chính mình, quản trị thấy **"Duyệt", "Từ chối", "Huỷ đơn"**. Tab "Cần duyệt" trống. Bấm "Từ chối" → hộp "Từ chối đơn của Nguyễn Quản Trị" → lý do → "Từ chối đơn": "Đã từ chối đơn", đơn thành "Từ chối", phép về 2. Thẻ đơn vẫn ghi "Chờ duyệt" tới khi đổi tab.
   - Đơn thứ 2: 29/12 nửa ngày chiều → "Lịch tháng": ô 29 có "Tôi · ½ chiều" viền đứt (chờ duyệt) → "Danh sách đơn" → "Huỷ đơn" → hộp trình duyệt "Huỷ đơn này?" → OK → "Đã huỷ".
   - "Lịch làm việc & Ngày lễ": chỉ có giờ làm, công chuẩn, ngày lễ; không hiện đơn nghỉ.
2. **Kết cục:** **Đạt một phần.** Gửi, từ chối, huỷ, lịch đều chạy. Không thử được đơn cho nhân viên thử (không tài khoản). Quản trị tự quyết đơn của mình.
3. **Chức năng:** Nghỉ phép (lịch tháng, danh sách đơn, gửi đơn), Lịch làm việc & Ngày lễ.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:**
   - **Quản trị tự duyệt / tự từ chối đơn của mình.** Vai thường (vòng 13) không có. Có thể đúng thiết kế (quản trị không có cấp trên), nhưng chưa có luật chốt. **Gây phiền**, cần anh chốt: quản trị có được tự duyệt không.
   - Danh sách đơn không tự cập nhật sau "Gửi đơn" (lần 1) và sau "Từ chối đơn". **Gây phiền.**
   - Lịch nhỏ: bấm một ngày lần đầu thành khoảng từ hôm nay. **Nhỏ.**
   - Không có cách tạo đơn hộ cho nhân viên chưa có tài khoản (nhân sự nhập đơn giấy). **Gây phiền.**
   - "Huỷ đơn" dùng hộp `confirm` của trình duyệt. **Nhỏ.**
6. **Đề xuất:** quản trị tự duyệt đơn mình thì ghi rõ trên đơn "Tự duyệt (không có quản lý)" hoặc chuyển cho quản trị khác (giữ như cũ: để quản trị tự duyệt). Nhân sự có ô "Người nghỉ" khi gửi đơn hộ.
7. **Trao đổi:** không.

## H4 — Báo cáo hằng ngày: mẫu, nộp, xem của người khác
**L1 · quản trị**

1. **Diễn biến:** "Báo cáo hằng ngày" → "Phiếu của tôi": "Vai trò của bạn ở công ty này chưa có mẫu báo cáo hằng ngày". "Mẫu báo cáo": "Chưa có mẫu." → "Mẫu mới": hộp "Mẫu báo cáo mới" (tên, chốt kế hoạch 08:00, chốt kết quả 16:45, áp cho vai, gợi ý mục từ phân hệ) → **Huỷ** (tạo mẫu là đổi cấu hình, áp cho cả vai). "Nhóm": "0/0 người đã nộp", "Không có ai trong phạm vi bạn xem có mẫu báo cáo." "CRM theo ngày": lần 1 "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.", "Tải lại" → bảng 4 người × 7 ngày.
2. **Kết cục:** **Không thử được — chưa có mẫu báo cáo** (tạo mẫu là cấu hình, ngoài P0/P0b). Phần xem "CRM theo ngày" chạy.
3. **Chức năng:** Báo cáo hằng ngày (4 tab).
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:** "CRM theo ngày" ghi "Chưa nộp" cho mọi người dù công ty không có mẫu nào, dễ hiểu là nhân viên lười nộp. **Gây phiền.**
6. **Đề xuất:** không có mẫu thì ô ghi "Không áp dụng" thay "Chưa nộp" (giữ như cũ: để "Chưa nộp", thêm dòng chú thích "công ty chưa có mẫu"). Muốn thử nộp: P tạo một mẫu `[THỬ-V15]` áp cho vai "Kinh doanh" ở vòng sau rồi xoá.
7. **Trao đổi:** không.

## H5 — Lương & thuế: chỉ xem đường vào
**L1 · quản trị**

1. **Diễn biến:** "Bảng lương & phiếu lương": nút "Tính lương tháng này", "Chưa tính lương tháng 12/2026.", "Phiếu lương của tôi: Chưa có kỳ lương nào được chốt." Không bấm. "Thuế, BH & Lương vùng": khung xám khoảng 10 giây, rồi hiện vùng lương (công ty và TP.HCM "— Chưa gán —"), lương tối thiểu vùng, bảo hiểm, "Tính thử thuế một tháng".
2. **Kết cục:** **Đạt** (chỉ xem). Không kết luận về lương (dev chưa áp 049, 050).
3. **Chức năng:** Bảng lương, Thuế – BH – Lương vùng.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:** vùng lương của công ty và khu vực "Chưa gán" — tính lương sẽ thiếu vùng. **Nhỏ** (cấu hình dev).
6. **Đề xuất:** không.
7. **Trao đổi:** không.

## H6 — Không gian chung, Kế hoạch phòng ban (thêm: Sự kiện)
**L1 · quản trị**

1. **Diễn biến:**
   - Không gian chung: tab "Kanban" đứng ở khung xám, không ra cột (máy chủ chậm). Tab "Danh sách" ra sau ~20 giây, 0 thẻ. "Tạo thẻ" → `[THỬ-V15-H] Việc chung thử`, phụ trách NV08296 → khung chi tiết hiện sau ~30 giây, #1 "Mới giao". Bình luận: gửi được. Bấm "Đang xử lý": lần 1 "Lỗi máy chủ. Thử tải lại; vẫn lỗi thì báo quản trị.", lần 2 được.
   - Tin nhắn: nút tròn góc phải → ✎ → "Tạo nhóm" → tên nhóm + Thử Kế Toán, Thử Sale → "Tạo nhóm (2 người)" → gửi tin. Được.
   - Kế hoạch phòng ban: Kanban 2 cột "Kế hoạch", "Đang làm". "Tạo thẻ" `[THỬ-V15-H] Kế hoạch tuần thử` hạn 31/12 → #1 → thêm việc con, tick xong (1/1, 100%). "Bảng tuần": 0 đầu việc (thẻ #1 không hiện ở đây). Thêm đầu việc: nút "+ Thêm" báo "Máy chủ đang bận…", không lưu; tải lại, gõ, Enter: lưu được.
   - Sự kiện – Lịch lắp đặt: "Tạo thẻ" `[THỬ-V15-H] Họp phòng nhân sự thử` hạn 18/12 → #25 → tab "Lịch": hiện ở ô 18.
2. **Kết cục:** **Đạt.** Mọi việc làm được; hai lần phải bấm lại do máy chủ bận.
3. **Chức năng:** khung thẻ chung (Tạo thẻ, Tiến trình, Công việc, Bình luận), Tin nhắn nhóm, Bảng tuần, Lịch.
4. **Hướng dẫn "?":** không mở (có nút "Hướng dẫn trang này" góc trái dưới khi mở thẻ).
5. **Chỗ chưa giải được:**
   - ~~Thẻ "Kế hoạch phòng ban" và "Bảng tuần" là hai chỗ riêng~~ (sửa ở L2: **sai**). Đầu việc thêm ở Bảng tuần chính là một thẻ ở Kanban (#2). Bảng tuần chỉ hiện thẻ **kết thúc trong tuần**, nên thẻ #1 hạn 31/12 không hiện ở tuần 14–20/12. Không có dòng nào trên Bảng tuần giải thích điều này. **Nhỏ.**
   - Hộp tạo thẻ của Không gian chung / Kế hoạch / Sự kiện có ô "SĐT khách", "Giá trị (đ)" (lấy từ khung CRM). **Nhỏ.**
   - Máy chủ quá tải: thao tác thất bại báo lỗi chung, người dùng phải tự đoán bấm lại. **Gây phiền** (môi trường dev, nhưng thật cũng có thể gặp).
   - Ô người ở Bảng tuần ghi "— Tôi / chưa giao —" nhưng lưu ra "Chưa giao". **Nhỏ.**
6. **Đề xuất:** đầu Bảng tuần thêm một dòng "Chỉ hiện việc kết thúc trong tuần này" (giữ như cũ: không thêm). Ẩn "SĐT khách" ở ba phân hệ nội bộ.
7. **Trao đổi:** tin nhắn nhóm tới Thử Kế Toán, Thử Sale (tài khoản thử), không cần trả lời.

## H7 — Chuyển phòng ban cho nhân viên thử
**L1 · quản trị**

1. **Diễn biến:** hồ sơ NV08296 → "Chuyển phòng ban". Lần 1 (máy chủ bận): hộp mở với phòng, khu vực, quản lý đều "— Không —", danh sách chọn **không có gì**, không báo lỗi → "Huỷ", tải lại. Lần 2: hộp điền sẵn đúng. Chọn "Kinh doanh", lý do → "Lưu điều chuyển": chặn **"Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại"** (ngày mặc định 14/12 = ngày vào). Đổi 15/12/2026 → lưu: "Đã lưu điều chuyển". Quá trình công tác 2 mốc.
2. **Kết cục:** **Đạt.**
3. **Chức năng:** Chuyển phòng ban / vị trí, Quá trình công tác.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được:**
   - Hộp mở trống khi tải lỗi mà không báo. Lưu lúc đó có thể xoá phòng / quản lý. **Gây phiền** (chưa thử lưu).
   - Ngày hiệu lực mặc định là hôm nay, luôn bị chặn với người mới vào hôm nay. **Nhỏ.**
   - Hiệu lực 15/12 nhưng ngay 14/12 đầu hồ sơ đã ghi "Kinh doanh", mốc ghi "15/12/2026 – HIỆN TẠI". **Nhỏ.**
6. **Đề xuất:** tải danh mục lỗi thì hộp báo "Chưa tải được danh sách phòng ban — thử lại" và khoá nút lưu. Ngày mặc định = sau ngày bắt đầu vị trí hiện tại.
7. **Trao đổi:** không.

---

## Tổng lượt 1

| Mục | Kết cục |
|---|---|
| H1 | Đạt một phần |
| H2 | Đạt một phần |
| H3 | Đạt một phần |
| H4 | Không thử được — chưa có mẫu |
| H5 | Đạt |
| H6 | Đạt |
| H7 | Đạt |

Chặn việc: 0. Cần anh chốt: quản trị tự duyệt đơn nghỉ của mình.

---

## Lượt 2 — chạy lại mọi đường thao tác theo đúng chữ trong file
**L2 · quản trị · khoảng 10:30–11:15, có nghỉ 20 phút theo lời PM gốc để CSDL bớt nghẽn**

Dữ liệu mới: NV08297 `[THỬ-V15] Nhân Viên Mười Lăm Hai` (không tài khoản), đơn nghỉ 30/12 (từ chối) và 31/12 (huỷ) của quản trị, Không gian chung #2, nhóm `[THỬ-V15-H] Nhóm thử 2`, Kế hoạch #3, đầu việc tuần lượt 2, Sự kiện #31.

**Chỗ file ghi sai, đã sửa:**
- `duong/nhan-su.md`: "Danh sách nhân viên → bấm dòng nhân viên" **không** mở trang hồ sơ, chỉ mở khung "Xem nhanh hồ sơ" bên phải. Đường đúng: bấm dòng → cuộn khung đó → nút "Mở toàn bộ hồ sơ 360°". Lượt 1 tôi vào hồ sơ thẳng sau khi lưu nên không thấy chỗ này.
- `duong/chung.md`: chữ trên thẻ là "Hạn thẻ: …", không phải "Hạn thớ". Bảng tuần **có** nối với thẻ Kanban (xem H6).
- Ghi thêm: Danh sách đơn nghỉ và phân hệ thẻ mở lại ở tab dùng lần trước, nên trong đường ghi rõ bấm tab nào.

**Kết quả từng đường:** 14/14 đường nhân sự và 8/8 đường chung chạy được theo chữ trong file (sau khi sửa ở trên). Lặp lại lỗi lượt 1:
- Ô chức danh vẫn trống (H1).
- Lần đầu "CRM theo ngày" vẫn báo "Máy chủ đang bận…", phải "Tải lại".
- Một lần gửi đơn nghỉ báo "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." dưới form và **không lưu**; tải lại, gửi lại thì được. "Đã từ chối đơn" hiện trễ ~15 giây.
- Quản trị vẫn thấy "Duyệt"/"Từ chối" trên đơn của chính mình.

**Khác lượt 1 (tốt hơn):** Kanban Không gian chung ra đủ 3 cột; chuyển giai đoạn "Đang xử lý" được ngay lần bấm đầu; Bảng tuần lưu ngay lần Enter đầu; hộp Chuyển phòng ban điền sẵn đúng ngay lần mở đầu.

H4 vẫn không thử được (chưa có mẫu báo cáo; không tạo vì là cấu hình). H5 chỉ xem.

## Tổng cuối (sau lượt 2)

| Mục | L1 | L2 | Kết cục cuối |
|---|---|---|---|
| H1 Thêm nhân viên | Đạt một phần | Đạt một phần | **Đạt một phần** (không có chức danh) |
| H2 Chức danh, sơ đồ | Đạt một phần | Đạt một phần | **Đạt một phần** (0 chức danh; sơ đồ không bấm vào phòng) |
| H3 Đơn nghỉ | Đạt một phần | Đạt một phần | **Đạt một phần** (không tạo đơn hộ; quản trị tự quyết đơn mình) |
| H4 Báo cáo hằng ngày | Không thử được | Không thử được | **Không thử được** — chưa có mẫu |
| H5 Lương & thuế (chỉ xem) | Đạt | Đạt | **Đạt** |
| H6 Không gian chung, Kế hoạch, Sự kiện | Đạt | Đạt | **Đạt** |
| H7 Chuyển phòng ban | Đạt | Đạt | **Đạt** |

**Đạt 3 · Đạt một phần 3 · Lỗi 0 · Không thử được 1.** Chặn việc: 0.
Cần anh chốt: quản trị có được tự duyệt / tự từ chối đơn nghỉ của chính mình không.
Gợi ý vòng sau: P tạo một mẫu báo cáo `[THỬ]` áp cho một vai thử để chạy H4; quản trị thêm một chức danh thử để chạy lại H1–H2.
