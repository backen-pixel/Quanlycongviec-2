# Báo cáo QLCV-2: các phần đã có và điểm hơn phần mềm cũ

Trình bày 16/12/2026. Người trình: pkmax-bit. Người nghe: anh Hùng.
Số liệu lấy từ: `docs/34-doi-chieu-qlcv1-qlcv2-toan-bo.md` (09/12), `docs/bao-cao-tong-quan-2026-12.md` (14/12),
biên bản thử vai vòng 12 và vòng 16 (`docs/nghien-cuu/thu-vai/`). Nhánh `viec/pkmax-bit`.

---

## Ba câu chốt (nói đầu tiên, 30 giây)

1. QLCV-2 đã có đủ **10 phần**, đi được trọn chuỗi **Lead → Deal → Sản xuất → Lắp đặt → thu tiền** trên giao diện.
2. So với phần mềm cũ: **an toàn hơn** (quyền chặn ở tận CSDL, không xoá cứng, lương có nhật ký xem),
   **có thêm** Lương – Thuế, Kho, trang Hạn, Gantt, kế hoạch xưởng, bảng điều phối đội lắp. Phần lớn lỗi cũ không lặp lại.
3. **Chưa chạy thật.** Còn thiếu lớn nhất: Kế toán đầy đủ, nghiệm thu có ảnh / biên bản, app điện thoại. Có 4 việc cần anh quyết.

---

## 1. QLCV-2 có những phần nào

| Phần | Làm được gì | Mức xong |
|---|---|---|
| **Nhân sự** | Hồ sơ nhân viên, chức danh, sơ đồ tổ chức, nghỉ phép, lịch làm việc và ngày lễ, báo cáo hằng ngày, **bảng lương, phiếu lương, thuế, bảo hiểm** | Một phần (lương chưa thử trên CSDL dev) |
| **CRM** | Một thẻ đi Lead → Deal → Khách; báo giá → đơn → hoá đơn, in PDF; công nợ; hàng hoá; KPI; báo cáo; sự kiện; theo dõi hạn | Đã dùng thử được |
| **Dự án** | Tổng quan nhiều dự án ("Cần xử lý hôm nay"), quản lý phát sinh, việc theo vai, trang Hạn | Đã dùng thử được |
| **Sản xuất** | Nhận bàn giao, kế hoạch xưởng 14 ngày, lệnh con, đổi xưởng, đơn làm lại, sự cố xưởng | Một phần (chờ anh duyệt đặc tả v0.3) |
| **Lắp đặt – Vận chuyển** | Thẻ lắp, lịch lắp tuần, bảng điều phối đội, lắp lần 2, sự cố công trình | Một phần |
| **Mua hàng – Kho** | Yêu cầu vật tư từ báo giá / thẻ sản xuất, đơn mua, nhận hàng, tồn kho, xuất kho, kiểm kê | Một phần |
| **Kế toán** | Phải thu, lãi gộp, đảo khoản thu (không xoá) | Một phần |
| **Marketing** | Nối Facebook / Zalo, hộp thư, lấy lead | Có, chưa thử vai |
| **Không gian chung** | Nhắn nhóm, sự kiện, kế hoạch tuần phòng ban | Một phần |
| **Hệ thống** | Phân quyền theo vai trò, nhật ký truy cập, thùng rác, cấu hình công ty, quy trình kéo thả | Một phần |

Thêm: **trợ lý AI** trong app (dẫn đường, chiếu sáng nút, 22 công cụ đọc) và **cổng MCP** để hỏi phần mềm từ Claude.

---

## 2. Điểm nổi bật hơn phần mềm cũ

### 2.1 An toàn dữ liệu và quyền (điểm khác lớn nhất)

| Phần mềm cũ | QLCV-2 |
|---|---|
| Backend lỗi là có thể lộ dữ liệu | Mỗi lần đọc / ghi mang token của đúng người dùng xuống CSDL. **CSDL tự chặn** theo quyền, kể cả khi backend lỗi |
| Lương, CCCD, ngân hàng để chung bảng nhân viên | Tách vùng riêng. **Mỗi lần xem lương đều ghi nhật ký** ai xem, lúc nào |
| Xoá cứng nhân viên, thẻ | Không xoá cứng. Nhân viên nghỉ thì ghi ngày nghỉ, ẩn danh hoá. Thẻ vào thùng rác, khôi phục được |
| Mật khẩu mặc định chung cho mọi người | Mật khẩu tạm ngẫu nhiên, bắt đổi lần đầu |
| Ghi đè quyền từng người, dễ rối | Chỉ phân quyền theo vai trò, có ma trận, nhân bản vai trò |
| AI MCP dùng một khoá chung cho cả công ty | AI **đăng nhập từng người**, chỉ đọc, chỉ thấy đúng phần người đó được xem |
| Thông báo hiện đủ SĐT khách | **Che SĐT khách** trong thông báo |

Thử vai vòng 13: nhân viên thường **không thấy** lương, CCCD. Xưởng công ty này **không thấy** thẻ của công ty khác.

### 2.2 Tính năng phần mềm cũ không có

- **Lương, phiếu lương, thuế TNCN, bảo hiểm, lương vùng.** Phần mềm cũ không có.
- **Kho:** tồn kho, nhận hàng, sổ kho, xuất cho thẻ sản xuất, kiểm kê. Phần mềm cũ không có Kho.
- **Lịch làm việc và ngày lễ** theo công ty.
- **Trang Hạn:** việc sắp tới hạn, **đề nghị đổi hạn có duyệt hai chiều**, lịch sử gia hạn có lý do, biết ai gây trễ.
- **Gantt toàn dự án.**
- **Kế hoạch xưởng 14 ngày theo sức làm** của xưởng.
- **Bảng điều phối đội lắp:** kéo thẻ vào đội, tự báo khi trùng lịch.
- **Huỷ deal thì thẻ Sản xuất / Lắp đặt được báo và khoá.** Phần mềm cũ để hở chỗ này.
- **Đơn làm lại, lắp lần 2** có luồng riêng.
- **Deal không người giữ** được gom lại để giao.
- **Đổi công ty cho lead / deal** phải ghi lý do, **khôi phục được** (trả lại người phụ trách, khu vực, bộ việc).
- **Quy trình kéo thả trên một màn** (nút duyệt, thông báo, rẽ nhánh), thay cho 4 màn ở phần mềm cũ.

### 2.3 Cách làm việc gọn hơn

- **Một thẻ đi suốt** Lead → Deal → Khách, không tạo lại thẻ. Lịch sử nằm một chỗ.
- **Dự án = deal gốc + các thẻ nối theo** (Sản xuất, Lắp đặt, Mua hàng). Không phải tạo dự án tay 3 bước như cũ.
- **Chọn bộ việc theo thứ tự công ty → khu vực → loại.** Đổi công ty thì bộ việc tự đổi theo.
- **Thanh nút dưới đáy** cho điện thoại, mỗi phần có thanh riêng (xưởng thấy Sản xuất · Kế hoạch · Việc).

### 2.4 Lỗi cũ không lặp lại

Vòng thử 12 kiểm 45 lỗi cũ của phần mềm cũ: **15 khỏi hẳn, 23 khỏi một phần, 3 còn lỗi.** Đã khỏi hẳn, ví dụ:

- Bấm đúp ghi thu ra **hai khoản**; thu được số 0, số âm, chữ.
- Nhà cung cấp công ty khác **lẫn vào đơn mua**.
- Thẻ **nhảy về cột cũ** sau khi tải lại.
- Dời lịch lắp **lưu lỗi ngầm, lệch giờ**.
- Chuông việc Sản xuất **mở sai thẻ**.

---

## 3. Còn thiếu so với phần mềm cũ (nói thật)

Xếp theo mức ảnh hưởng tới việc hằng ngày:

1. **Kế toán đầy đủ:** bảng đối chiếu deal, sổ chi phí dự án, công nợ theo tuổi nợ, hoá đơn điện tử MISA.
2. **Nghiệm thu lắp đặt** có ảnh, biên bản, khách ký.
3. **App điện thoại** riêng cho Sale, xưởng, đội lắp (hiện chỉ có web chạy trên điện thoại).
4. **Sản xuất:** gửi duyệt bản vẽ, theo dõi đặt xưởng ngoài. Chờ đặc tả v0.3.
5. **KPI riêng tủ bếp** (15 KPI × nhân viên). Chờ anh chốt luật.
6. Facebook bình luận, phân tích quảng cáo; khoá API cho hệ thống ngoài đẩy lead.
7. Để sau: Drive, đào tạo, tính giá / cutlist, ghi âm cuộc gọi, website bán hàng, bán gói phần mềm.

Có mấy thứ **cố ý không làm** vì nặng riêng tư: theo dõi vị trí nhân viên trên bản đồ, phân tích hành vi nhân viên.

---

## 4. Đang ở đâu

- **Chưa chạy thật**, chưa có người dùng thật. Mọi thử nghiệm chạy trên CSDL dev, không đụng dữ liệu khách thật.
- **Đã thử vai 11 vòng** (vòng 6–16): người đóng vai Sale, xưởng, đội lắp, kế toán, chỉ bấm giao diện.
  - Vòng 10: một deal đi trọn tới **thu đủ 116 triệu**.
  - Vòng 16 (14–15/12): 21 tình huống. **Đạt 7, đạt một phần 9, lỗi 4, chặn việc 1** (kế toán chưa tự ghi thu được).
    Lỗi lặp nhiều vòng "thẻ Lắp đặt không có người lắp" **đã sửa xong**.
- **Test tự động** (12/12): SQL 248/248, backend 204/204, giao diện 107/107.
- **Việc chưa gộp:** khoảng 130 commit trên nhánh làm việc chưa vào nhánh chính. Kế hoạch: chia nhỏ PR, soát rồi gộp trong 2 tuần tới.

---

## 5. Cần anh quyết

1. **Sản xuất:** xác nhận hướng phần đã xây, và chốt cách làm đặc tả v0.3.
2. **7 câu trong phiếu trình 04/12**, quan trọng nhất:
   - Cổng giao hàng có xét tiền không (khách còn nợ thì có cho giao không)?
   - **Ai được ghi tiền thu**: kế toán hay Sale? (Đang chặn kế toán ở vòng 16.)
   - Xưởng công ty khác được thấy gì của khách?
3. **CSDL thử của QLCV-2**: dùng riêng hay chung với phần mềm cũ.
4. **Quyền vai:** thợ xưởng, vai "Nhân viên" (đang bật 54/72 quyền), ai được xem trang Phân quyền.

---

## 6. Hai tuần tới (15/12 – 28/12)

- Sửa lỗi vòng 16: kế toán ghi thu, "Trả về Lead" bật lại Deal, đổi phụ trách không kéo việc theo, hai số công nợ quá hạn khác nhau.
- Chia PR nhỏ, soát ở phiên mới, gộp vào nhánh chính.
- Dựng CI để test tự chạy mỗi PR.
- Viết đặc tả Sản xuất v0.3 trình anh.

**Câu kết:** QLCV-2 đã chạy được chuỗi chính và an toàn hơn phần mềm cũ. Để thay được phần mềm cũ còn cần Kế toán,
nghiệm thu và app điện thoại. Xin anh trả lời 4 việc ở mục 5 để làm tiếp.
