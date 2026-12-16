# Thử vai Sale (PM của khách): lỗ hổng giao diện và quyền

Ngày 03/12/2026. Mã ở nhánh `viec/pkmax-bit`, commit `8972969`. Đây là phiên THỬ: không sửa code, không chạy migration, không commit.

## 0. Cách thử và giới hạn

- **Đợt 1 (mục 1–3): chưa bấm thật.** Lúc đó khung trình duyệt chưa đăng nhập được, nên đợt này chỉ dựa trên PGlite và đọc mã.
- **Đợt 2 (mục 5): đã bấm thật trên dev** sau khi người dùng đăng nhập khung trình duyệt của phiên này.
  Tài khoản đang dùng: **"Thử Sale"**, vai `kinh_doanh` ở Công ty Nhôm Kính Phúc Đạt, **không** phải quản trị hệ sinh thái
  (`/api/auth/toi`: `quan_tri_he_sinh_thai = []`; quyền: crm.ban_giao, chot, chuyen_buoc, huy, sua, tao, xem, xem_nhay_cam; ldvc.xem; san_xuat.xem; nhan_vien.xem).
  Vậy mục 5 là **quyền Sale thật**, không bị lệch vì tài khoản quản trị. Thẻ tạo ra ghi ở mục 4.
- **PGlite** (Postgres tạm trong bộ nhớ, không chạm CSDL dev): áp 183 migration (001…450, bỏ 111), 0 migration lỗi.
  Dựng theo mẫu test 402: công ty Bán (Sale = vai `nhan_vien`, phụ trách deal; Sale 2 cùng công ty, không phụ trách),
  công ty Xưởng (quản đốc), công ty Lắp A (điều phối). Sale bàn giao xưởng và lập kế hoạch lắp, rồi gọi từng hàm SQL bằng đúng người đó.
  Kịch bản và bộ chạy để ở thư mục tạm ngoài repo, không thêm file nào vào `database/tests/`.
  Số trong cột Bằng chứng ("PGlite 15") là số thứ tự bước trong kịch bản đó.
- **Đọc mã giao diện**: `ThaoTacDuAn.jsx`, `TabDieuKhien.jsx`, `KhoiDieuKhien.jsx`, `DaiGiaiDoan.jsx`, `ChuongDuAn.jsx`, `ChuongThongBao.jsx`,
  `HopNhac.jsx`, `DeNghiHan.jsx`, `XemTruocNgayLap.jsx`, `HopKeHoachSx.jsx`, `HanChotKhach.jsx`, `ONgay.jsx`.
- Cách đọc kết luận:
  - Dòng ghi "PGlite": quyền **thật** của Sale vai nhân viên, kết luận đứng được.
  - Dòng ghi "mã": suy từ mã giao diện, **chưa nhìn bằng mắt**. Cần bấm lại để chốt chữ, số lần bấm, bố cục điện thoại.
  - **Kết luận bị ảnh hưởng nếu sau này bấm bằng tài khoản quản trị:**
    - Nút "Đề nghị đổi hạn" ở hàng Sản xuất / Lắp đặt sẽ luôn báo "Bạn sửa được hạn thẻ này — đổi thẳng ở thẻ" (`415` dòng 48), vì quản trị sửa được thẻ đó. Sale thật thì gửi được (PGlite 11, 13).
    - Quản trị mở được thẻ Sản xuất / Lắp đặt, thấy cột, vật tư, trang Hạn đầy đủ. Sale thật **không xem được** thẻ Sản xuất / Lắp đặt ở công ty khác (PGlite 2). Mọi chỗ "Sale thấy gì" phải lấy từ PGlite, không lấy từ lần bấm quản trị.
    - Quản trị thấy deal của mọi Sale. Sale 2 cùng công ty thì không thấy deal của Sale 1 (PGlite 60–63).

## 1. Quyền thật của Sale vai nhân viên (PGlite)

| Việc | Kết quả |
|---|---|
| Trên deal mình phụ trách: sửa / bàn giao / chốt / xem tiền | Được cả bốn (PGlite 1) |
| Xem / sửa thẻ Sản xuất, thẻ Lắp đặt (công ty khác) | Không xem, không sửa (PGlite 2) |
| Xem trước dời ngày lắp | Được: thấy hạn cột, ngày hoàn thiện, ngày lấy hàng từng thẻ (PGlite 3) |
| Đổi ngày lắp đã hẹn | Bắt lý do ≥ 3 ký tự; chặn ngày đã qua; chặn trước ngày lấy hàng; bỏ trống ngày lắp được (PGlite 4–10) |
| Đề nghị chủ thẻ Sản xuất / Lắp đặt đổi hạn | Được; lần 2 khi còn chờ bị chặn "đã có đề nghị đang chờ" (PGlite 11–13) |
| Nhắc phụ trách thẻ Sản xuất / Lắp đặt | Được, **không giới hạn số lần** (PGlite 15–17) |
| Hạn chốt của khách | Thêm được, **kể cả ngày đã qua** (PGlite 18–19) |
| Phát sinh có phí / giảm tiền / ảnh hưởng hạn trên deal | Được cả ba, **không cần ai duyệt** (PGlite 20–23) |
| Ghi phát sinh trên thẻ Sản xuất | Bị chặn "Cần quyền sửa thẻ" (PGlite 31). Quản đốc xưởng thì ghi được (PGlite 44) |
| Nhận và duyệt đề nghị dời ngày lắp của xưởng | Nhận tin gấp trong chuông dự án; duyệt được, không cần lời trả lời; ngày lắp đổi (PGlite 50–54) |
| Sale 2 cùng công ty (không phụ trách) | Không xem deal, không mở trang dự án, không nhắc được (PGlite 60–63) |

## 2. Bảng lỗ hổng

Mức: **CHẶN** (phải sửa trước khi Sale dùng thật) · **NÊN SỬA** · **GHI CHÚ**.

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|---|
| 1 | Trang **Hạn** `/du-an/han` của Sale | Chỉ có "hạn chốt của khách". **Không có** ngày lắp, ngày lấy hàng, hạn thẻ Sản xuất / Lắp đặt của deal mình. Lý do: hàm chỉ lấy thẻ của công ty đang chọn và thẻ mình xem được. Thẻ Sản xuất / Lắp đặt ở công ty khác, Sale không xem được. Deal đã thắng thì bị coi là kết thúc nên hạn deal cũng không hiện. | Sale thấy mọi mốc của chuỗi deal mình phụ trách: ngày lắp, ngày lấy hàng, hạn xưởng xong. Chỉ ngày và tên, không mở thẻ. Tương tự cách `chi_tiet_du_an` cho xem tóm tắt. | **CHẶN** (trang dành để theo hạn lại trống đúng phần Sale cần) | PGlite 2, 28. Mã `database/445_trang_han.sql` dòng 24–27 |
| 2 | Hộp **Kế hoạch SX & VC/LĐ**: ô "Ngày lấy hàng" của thẻ Lắp đặt đã có | Đổi ngày là **lưu ngay** và báo đội lắp. Không có nút Lưu, không lý do, không xem trước, trong khi phần còn lại của hộp phải bấm "Lưu kế hoạch". Sửa nhầm rồi sửa lại = đội lắp nhận 2 tin. Giờ lấy hàng cũng vậy (bấm Sáng / Chiều là lưu). | Gom vào nút "Lưu kế hoạch". Đổi ngày lấy hàng đã hẹn thì hỏi lý do như ngày lắp. | **CHẶN** (thao tác bình thường gây báo sai sang công ty khác) | Mã `HopKeHoachSx.jsx` dòng 71–72, 74; tin báo "Ngày lấy hàng của…" (test 402) |
| 3 | Tin "X đề nghị dời ngày lắp … **Duyệt ở chuông thông báo**" | Trên `/du-an` và `/du-an/:deal` có **hai chuông**. Chuông dự án (góc phải trang) **không có nút duyệt**. Bấm tin trong chuông dự án thì bị đưa sang `/modules/crm?record=…`, rời trang dự án. Tab **Điều khiển** liệt kê "Đề nghị đổi hạn đang chờ" nhưng cũng không có nút duyệt. Nút duyệt chỉ có ở chuông chung trên thanh đầu và tab Đề nghị của trang Hạn. | Đặt nút Duyệt / Từ chối ở chuông dự án và ở tab Điều khiển. Sửa chữ trong tin thành chỗ cụ thể. | **NÊN SỬA** (gần CHẶN: Sale theo chữ trong tin sẽ không tìm ra nút) | Mã `ChuongDuAn.jsx` (không dùng `DeNghiHanCho`), `ChuongThongBao.jsx` dòng 88, `KhoiDieuKhien.jsx` dòng 113–133, `415` dòng 78 |
| 4 | Không thấy lối **đổi ngày lắp** trên trang dự án | Menu Thao tác chỉ có: Giao việc, Gia hạn deal, Kế hoạch SX & VC/LĐ, Làm mới. Đổi ngày lắp nằm trong hộp "Kế hoạch SX & VC/LĐ" (hộp gần toàn màn). Tên không gợi việc dời ngày lắp. Mục còn chỉ hiện khi deal cho lập kế hoạch. | Thêm mục "Dời ngày lắp" trong menu Thao tác, mở thẳng hộp dời ngày lắp có xem trước (`HopDoiNgayLap`). | NÊN SỬA | Mã `ThaoTacDuAn.jsx` dòng 53–56 |
| 5 | Nút **Nhắc** (dải giai đoạn, Cần xử lý hôm nay) | Gửi xong nút đổi chữ "Đã nhắc" nhưng **vẫn bấm được**; máy chủ không chặn, mỗi lần một tin. Tải lại trang thì mất "Đã nhắc". Không thấy lần nhắc trước lúc nào. | Hiện "Đã nhắc lúc 10:30". Khoá trong một khoảng ngắn (vd. 1 giờ) hoặc hỏi "Đã nhắc 2 lần hôm nay, nhắc nữa?". | NÊN SỬA | PGlite 15, 16. Mã `HopNhac.jsx` dòng 10–19 |
| 6 | Nhắc / Đề nghị ở hàng thẻ **chưa có phụ trách** | Dải giai đoạn hiện nút cho mọi thẻ Sản xuất / Lắp đặt chưa kết thúc. Thẻ chưa có người phụ trách thì bấm Nhắc mới báo lỗi "Thẻ chưa có người phụ trách". Khối thẻ ở đầu trang chi tiết thì có ẩn nút khi không có phụ trách: hai chỗ làm khác nhau. | Ẩn nút, hoặc hiện "Chưa có người nhận — nhắc quản lý xưởng" và gửi cho người duyệt thẻ. | NÊN SỬA | Mã `DaiGiaiDoan.jsx` dòng 48–49 so với `DuAnChiTiet.jsx` dòng 87; `404` dòng 26 |
| 7 | Sale **đề nghị đổi hạn thẻ Sản xuất** | Hộp hỏi "Hạn mới", đổi **hạn cột**. Nhưng thứ Sale quan tâm là ngày **hoàn thiện** (hộp xem trước ngày lắp có cột này). Thẻ mới bàn giao chưa có hạn cột, nên đề nghị ghi "chưa có → 11/12". Ở tab Điều khiển, ô ngày cũ để trống. | Gọi đúng tên: "Xin xưởng xong trước ngày …" và hiện ngày hoàn thiện hiện tại. Thống nhất một mốc "xưởng xong" cho cả hai bên. | NÊN SỬA | PGlite 11 (`han_cu` null), 3 (`ngay_xong_cu`). Mã `DaiGiaiDoan.jsx` dòng 48 (`cu={x.han_chot}`) |
| 8 | Sale đề nghị đổi hạn thẻ **Lắp đặt** sớm hơn ngày lấy hàng | Gửi được: hạn mới 14/12 trong khi ngày lấy hàng 18/12. Đội lắp đồng ý thì hạn thẻ trước ngày lấy hàng. | Chặn hoặc cảnh báo "trước ngày lấy hàng 18/12", như khi đổi ngày lắp. | NÊN SỬA | PGlite 13 |
| 9 | **Hạn chốt của khách** | Ô ngày không chặn ngày đã qua, máy chủ cũng nhận. Mốc vừa thêm đã "quá hạn", rồi thành gợi ý lý do "Khách chốt trễ" khi gia hạn. Đổ lỗi cho khách bằng mốc ghi sau. Nút xoá mốc xoá ngay, không hỏi lại, kể cả mốc quá hạn: mất bằng chứng khách trễ. | Chặn ngày đã qua khi thêm. Mốc đã quá hạn hoặc chốt trễ thì không xoá được (hoặc bắt lý do). | NÊN SỬA | PGlite 18–19. Mã `HanChotKhach.jsx` dòng 57 (ô ngày không có `min`), 47–48 (xoá) |
| 10 | Hộp Kế hoạch, deal **chưa có ngày lắp**, chưa bàn giao | Ô ngày lắp **tự điền hôm nay + 9**, chữ to đậm như ngày đã hẹn. Sale bấm nhanh "Bàn giao" là hẹn khách theo ngày máy đoán. | Để trống, bắt Sale chọn. Nếu gợi ý thì ghi rõ "gợi ý sớm nhất". | NÊN SỬA | Mã `HopKeHoachSx.jsx` dòng 122, 232 |
| 11 | **Từ chối** đề nghị đổi hạn | Lý do từ chối hỏi bằng hộp `window.prompt` của trình duyệt: ô một dòng, không thấy đề nghị, xấu trên điện thoại. Còn **Đồng ý** đề nghị đổi hạn thẻ thì một lần bấm là đổi, không hỏi lại (đề nghị dời ngày lắp thì có xem trước). | Dùng hộp `HopThoai` có ô lý do. Đồng ý đổi hạn thẻ cũng hiện ngày cũ → mới trước khi chốt. | NÊN SỬA | Mã `DeNghiHan.jsx` dòng 46, 67 |
| 12 | Sale **nghỉ phép** | Sale 2 cùng công ty không thấy deal, không nhắc, không duyệt được đề nghị. Tin đề nghị của xưởng chỉ tới Sale phụ trách. | Có người thay (trưởng nhóm thấy deal của nhóm, hoặc giao "người theo dõi"). Đề nghị chờ quá N giờ thì báo quản lý. | GHI CHÚ (cấu hình phạm vi quyền; cần quyết định) | PGlite 60–63 |
| 13 | Sale **tự giảm tiền** | Sale vai nhân viên có quyền "Chốt" và "Xem tiền" trên deal mình, nên tự ghi phát sinh giảm tiền, không ai duyệt. Có chặn giảm vượt số còn phải thu. | Hỏi anh: giảm tiền trên deal đã chốt có cần quản lý duyệt không (luật "áp giá, chiết khấu ngoài luật đã chốt" ở CLAUDE.md mục 2.8). | GHI CHÚ (cần anh quyết) | PGlite 1, 21 |
| 14 | **Bỏ ngày lắp** (để trống) | Được, chỉ cần lý do và bên gây trễ. Hộp đổi tiêu đề thành "Bỏ ngày lắp". Chưa kiểm xưởng / đội lắp thấy gì sau đó. | Bấm thật để xem thẻ Sản xuất / Lắp đặt hiện ra sao khi deal không còn ngày lắp. | GHI CHÚ | PGlite 8–10 |
| 15 | Tin đề nghị trong chuông chung | Bấm tên đề nghị mở `/modules/crm?record=…` (trang module), không mở trang dự án. | Mở `/du-an/:deal`, tab Điều khiển. | GHI CHÚ | Mã `DeNghiHan.jsx` dòng 61 |
| 16 | **Điện thoại** (375 px) | Dải giai đoạn luôn 5 cột (`grid-cols-5`): mỗi ô khoảng 60 px, tên giai đoạn bị cắt, nút "Chi tiết" chật. Hộp chuông rộng 23rem neo phải nút: nút không sát mép phải thì có thể tràn trái. | Dưới 640 px: giai đoạn xếp dọc hoặc cuộn ngang. Kiểm bằng mắt. | GHI CHÚ (chưa nhìn) | Mã `DaiGiaiDoan.jsx` dòng 51; `ChuongDuAn.jsx` dòng 63 |

Chưa thử được (cần bấm thật): bấm hai lần nút Lưu kế hoạch / Bàn giao (các nút đều có `disabled={dang}`, nên có lẽ ổn); mạng chậm; dự án nhiều thẻ Sản xuất con; Gantt; trang Việc theo vai; luồng lead → deal → báo giá → cọc → thắng trên giao diện.

## 3. Điểm muốn tranh luận với vai xưởng và đội lắp

Đối chiếu với báo cáo vai xưởng (`docs/nghien-cuu/thu-vai/xuong.md`).

1. **Ai được kéo ngày lắp sớm hơn?** Sale muốn tự đổi khi khách gấp. Xưởng muốn duyệt (xưởng #3: ngày lắp trước ngày xưởng xong mà vẫn lưu được).
   Đề xuất của Sale: dời **muộn hơn** thì Sale tự đổi; kéo **sớm hơn ngày xưởng xong** thì thành đề nghị cho xưởng duyệt.
2. **Xưởng gia hạn qua ngày lắp** (xưởng #5). Sale muốn: hạn mới sau ngày lắp thì bắt buộc thành đề nghị dời ngày lắp gửi Sale, vì Sale phải báo khách. Xưởng có thể muốn tự gia hạn cho nhanh.
3. **Ngày lấy hàng.** Sale đổi thẳng được (402) và hiện lưu ngay (lỗ #2). Đội lắp có thể muốn xác nhận trước khi nhận lịch mới, nhất là khi đã xếp xe.
4. **Đổi đơn vị lắp trước khi tiếp nhận.** Sale muốn tự do đổi. Đội lắp muốn biết mình có bao lâu để tiếp nhận trước khi bị đổi.
5. **Nhắc.** Sale muốn nhắc bao nhiêu lần cũng được. Xưởng / đội lắp muốn giới hạn hoặc gom tin (lỗ #5).
6. **Mốc "xưởng xong".** Sale nghĩ theo ngày hoàn thiện, xưởng làm theo hạn cột (lỗ #7). Cần chốt một mốc chung để hai bên đề nghị đổi.
7. **Phát sinh cho xưởng.** Sale không ghi được phát sinh trên thẻ Sản xuất, xưởng thì ghi được (PGlite 31, 44). Sale muốn ghi từ deal rồi tự sinh "đơn phát sinh" sang xưởng. Xưởng muốn tự ghi để kiểm khối lượng.
8. **Chuông của xưởng / đội lắp gom hết vào "Khác".** Họ không xem được deal nên mất tên dự án (PGlite 42; xưởng #8). Sale đồng ý cho họ thấy tên dự án dạng "Phân loại + tên viết tắt khách" (không SĐT, không tiền) để chuông có ích.
9. **Ghi chú cho xưởng.** Xưởng #1: mô tả deal chép nguyên sang thẻ Sản xuất. Sale đồng ý tách ô "Ghi chú cho xưởng" riêng lúc bàn giao. Sale cũng không nên ghi SĐT vào tên deal (xưởng #2).
10. **Bên gây trễ mặc định "Khách"** (xưởng #6). Sale đồng ý bỏ mặc định, vì số trễ theo bên dùng để nói chuyện với khách.
11. **Hạn chốt của khách có cho xưởng thấy không?** Sale muốn xưởng thấy "đang chờ khách chốt màu cánh đến 05/12" để hiểu vì sao chưa bàn giao đủ. Xưởng có thể không cần.
12. **Bàn giao khi chưa cọc** (B3). Một lần bấm là deal thắng và Sale bàn giao xưởng được ngay. Xưởng chắc muốn khoá bàn giao đến khi có cọc. Sale muốn có ngoại lệ cho khách quen, nhưng phải ghi lý do.
13. **Hạn thẻ Sản xuất lấy từ đâu** (B7). Hiện chép hạn deal (05/12), không theo ngày hoàn thiện (18/12). Sale và xưởng cần chốt: hạn thẻ Sản xuất = ngày hoàn thiện, tự đổi khi dời ngày lắp.
14. **Tên deal có SĐT** (B2). Mẫu tên deal của phần mềm ghép SĐT vào tên, nên xưởng ở Hucabi thấy SĐT. Sale đồng ý bỏ SĐT khỏi mẫu tên. Đổi lại, Sale cần thấy SĐT ngay trên thẻ, không phải mở hồ sơ khách.

## 4. Dữ liệu `[THỬ-SALE]` đã tạo trên dev (để dọn sau)

Tất cả tạo bằng tài khoản "Thử Sale" ngày 03/12/2026, khoảng 09:31–09:45. Không gửi Zalo / Facebook cho khách.

| Loại | Tên / nội dung | Mã |
|---|---|---|
| Thẻ CRM (lead → deal → đã ký hợp đồng) | #277 `[THỬ-SALE] Chị Thử A - 0900000101` (lúc tạo là `[THỬ-SALE] Tủ bếp chị Thử A`), Công ty Nhôm Kính Phúc Đạt | `888bbdf4-70f8-406c-a290-9de33a9a3333` |
| Khách (đối tác) | `[THỬ-SALE] Chị Thử A`, SĐT 0900000101, nguồn Nhập tay | `9dd5c703-8a65-4100-beeb-2ba85959f8ed` |
| Thẻ Sản xuất | #1 `[THỬ-SALE] Chị Thử A - 0900000101`, **Công ty Hucabi**, cột Tiếp nhận lệnh, chưa có phụ trách | `6aa02d01-b27e-4aec-92fa-3b4343cef622` |
| Hạn chốt của khách | "Chốt màu cánh", hạn 01/12/2026 (đặt lùi ngày, đang quá hạn) | trên deal #277 |
| Phát sinh | Loại "Kính có phí", Không phí, ảnh hưởng hạn +3 ngày, ghi chú `[THỬ-SALE] Thêm 2 tấm kính` | trên deal #277 |
| Đề nghị đổi hạn | Thẻ Sản xuất #1: 05/12 → 15/12, bên trễ Nội bộ, đang **chờ duyệt** | gửi từ deal #277 |
| Đổi ngày lắp | 12/12 → 20/12, bên trễ Khách (ghi vào lịch sử gia hạn) | deal #277 |

| Thẻ CRM (tạo cho vai xưởng) | #279 `[THỬ-XUONG] Khách A - 0900000201`, đã ký hợp đồng, ngày lắp 14/12 → **17/12** (duyệt đề nghị của xưởng) | `54dc5b93-9e0a-4c44-a731-ceecc7af6f85` |
| Khách | `[THỬ-XUONG] Khách A`, SĐT 0900000201 | `0e37de55-8cf0-4c50-9fb2-fcf98841cb2f` |
| Thẻ Sản xuất | #4 `[THỬ-XUONG] Khách A - 0900000201`, Công ty Nhôm Kính Phúc Đạt, Tủ bếp; xưởng đã tiếp nhận và gia hạn 16/12 | `360cac52-09e2-4571-90e5-52b5c7be8de5` |
| Thẻ CRM (tạo cho vai xưởng) | #280 `[THỬ-XUONG] Khách B - 0900000202`, đã ký hợp đồng, ngày lắp 15/12 | `2ee2c96d-449e-47c9-8450-82b244f0b497` |
| Khách | `[THỬ-XUONG] Khách B`, SĐT 0900000202 | `474c68be-12d8-48cc-9c6d-adec1f1c8edb` |
| Thẻ Sản xuất | #5 `[THỬ-XUONG] Khách B - 0900000202`, Công ty Nhôm Kính Phúc Đạt, Cửa | `b5bd277d-4515-42cd-9e64-8812415d0a82` |

| Đổi xưởng (vòng 3) | Thẻ Sản xuất #1 của deal #277: Hucabi → **Metalla** (vẫn chưa tiếp nhận) | `6aa02d01-b27e-4aec-92fa-3b4343cef622` |
| Lead trùng SĐT (vòng 3, **đang trong Thùng rác**) | `[THỬ-SALE] Trùng SĐT chị Thử A — 0900000101`, đã xoá, lý do "[THỬ-SALE] Xoá nhầm". Chỉ quản trị khôi phục / xoá hẳn được | không lấy được mã (Sale không xem Thùng rác) |
| Khách trùng SĐT (vòng 3) | `[THỬ-SALE] Chị Thử A (nhập lại)`, SĐT 0900000101 | `ee9498a5-4bc6-4999-9bef-db959bdbafd8` |
| Deal #280 (vòng 3, **đã xoá**) | Lý do "[THỬ-SALE] Khách huỷ hợp đồng sau khi đã bàn giao xưởng"; thẻ Sản xuất #5 **vẫn còn, chưa kết thúc** | `2ee2c96d-…`, SX `b5bd277d-…` |
| Phát sinh (vòng 3) trên #277 | Có phí 30.000.001 đ (nhầm, đã xoá → HD-00005 huỷ); có phí 3.000.001 đ (HD-00006 chưa thu); giảm 1.000.001 đ (HD-00007 âm, "đã thu") | deal #277 |
| Sổ quyết định – rủi ro (vòng 3) | Ghi tranh cãi lỗi kích thước trên deal #279 | `ed196630-7ccc-4e52-b832-d6ff57e5cd32` |

**Vòng 10 ca (03/12, ~10:40–11:15), deal do Sale dựng.** Đều có khách giả; đều do Sale tạo báo giá → đơn → hoá đơn và đợt thanh toán:

| Ca | Deal | Sản xuất | Tiền / ghi chú |
|---|---|---|---|
| 1 | #285 `[THỬ-CA1] Tủ bếp chị Ca Một` (7784c1f9-…), Hoàn thành | #15 (08bdebd3-…) xong | HD-00008 thu đủ 60 tr (Sale ghi thay kế toán); 2 tệp minh chứng thử (ảnh, .xlsx giả) |
| 2 | #286 `[THỬ-CA2] Tủ áo anh Ca Hai` (0ca76900-…), **đã xoá** | #9 (63ed6489-…) vẫn mở, vật tư "Nhôm hệ 2 thanh" × 20 chờ mua | HD-00009 thu 40 tr cọc; HD-00020 giảm −40 tr |
| 3 | #287 (bea9ba4e-…), #288 (588bc7c2-…) | #7 (aad57b75-…), #8 (b5420a8c-…) | HD-00010, HD-00011 chưa thu; đề nghị dời #287 đang chờ |
| 4 | #289 `[THỬ-CA4] Khách màu - 0900000401` (b2f269c6-…) | #10 (f8fd6d85-…); xưởng tạo thêm #16 làm lại | Phát sinh không phí +5 ngày; bình luận trên #10; Sổ rủi ro |
| 5 | #290 (941aff5f-…), #291 (f66e57b7-…) | #11 (0c4d7ad5-…), #12 (25d73270-…) | Ngày lắp dời 13/12, 14/12; giảm 300.000 bồi thường khách A |
| 7 | #294 `[THỬ-CA7] Khách lắp hai lần` (a3937c2e-…) | #14 | Ngày lắp 21/12; giảm 500.000 |
| 9 | #292 `[THỬ-CA9] Khách báo đã CK` (014add00-…) | #13 (f2a109ad-…) | HD-00015 chưa thu; bình luận "Khách báo đã CK" |
| 10 | #293 `[THỬ-CA10] Khách im lặng` (93ca3188-…), **đã xoá** ~11:20 theo lời nhờ của kế toán | — | HD-00016 thu 18 tr (ngày 03/11), HD-00017 phát sinh 3 tr; hạn chốt khách quá hạn. Sau khi xoá, **HD-00016 (nợ 42 tr) và HD-00017 (nợ 3 tr) biến khỏi Công nợ của Sale** |

**Vòng 4 (03/12, ~11:30–12:25), deal do Sale dựng** (khách giả, Sale ghi thay kế toán mọi khoản thu):
- Sale làm chủ: #297 CA11, #298 CA12, #301 CA13 (SX #18, #19 đã huỷ), #300 CA29 (SX #17), #299 CA30.
- Dựng cho xưởng: #302 CA16 (SX #20), #303 CA20 (SX #21), #304 CA21 (SX #22, làm lại SX #25), #305 CA22 (SX #23), #306 CA23 (SX #24).
- Dựng cho kế toán: #307 CA17, #308 CA18.
- Sửa trên deal cũ: #285 (CA1) ngày lắp bị đổi 17/12 → 24/12 cho ca 25 bảo hành; #304 đổi địa chỉ khách cho ca 15.

Ghi chú deal #279 / #280 có câu tiền cọc giả ("đã cọc 30 triệu…", "Cọc 50% = 60 triệu…") để vai xưởng kiểm lộ tiền.
Phiên vai xưởng có thể đã thêm dữ liệu trên #4 / #5 (tiếp nhận, gia hạn, đề nghị): dọn chung.

Thông báo có thể đã sinh ra: tin "Lệnh sản xuất mới" gửi người của Hucabi (nếu có người ở bước đầu), tin đổi ngày lắp. Lần Nhắc bị lỗi nên không có tin nhắc.
Thẻ Sản xuất ở Hucabi có thể đang được phiên vai xưởng nhìn thấy: dọn chung một lượt.

## 5. Bấm thật trên giao diện (đợt 2, tài khoản "Thử Sale")

Luồng đã chạy: tạo lead → gắn khách → chuyển deal → (một lần bấm) Đã ký hợp đồng → trang dự án → Kế hoạch SX & VC/LĐ → bàn giao xưởng Hucabi
(nháy đúp) → dời ngày lắp 12/12 → 20/12 → Nhắc → Đề nghị đổi hạn → tab Điều khiển → hai chuông → Phát sinh → trang Hạn (3 tab) →
Tổng quan dự án → Việc theo vai → Tiến độ (Gantt) → điện thoại 375 px → đổi ngày lắp về quá khứ.
Khung trình duyệt vẽ chậm (khung bị ẩn), nên vài chỗ tôi đọc trạng thái bằng chính API giao diện gọi (`/api/ban-ghi/:id`, `/api/du-an/:deal`, `/api/hanh-trinh/:deal/xuong`), cùng token Sale.

### 5.1 Lỗ mới

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bước lặp lại |
|---|---|---|---|---|---|
| B1 | Thẻ deal → Phát sinh → Ghi phát sinh, **Có phí** hoặc **Giảm tiền** | Nhập 3000000 bấm Lưu: trình duyệt chặn "Please enter a valid value. The two nearest valid values are 2999001 and 3000001" (tiếng Anh). Ô số tiền có `min="1" step="1000"` nên chỉ nhận 1, 1.001, 2.001…: **không nhận số tròn nghìn nào**. Sale không ghi được phát sinh có phí / giảm tiền với số tiền bình thường. | Bỏ `step` hoặc `min="0" step="1000"` / `step="any"`. Báo lỗi tiếng Việt. | **CHẶN** | Mở #277 → tab Phát sinh → Ghi phát sinh → Có phí → 3000000 → Lưu. Mã `KhoiHanhTrinh.jsx` dòng 137 |
| B2 | Tạo thẻ CRM có ô "SĐT khách" | Hộp tạo thẻ **tự ghép SĐT vào tiêu đề**: gõ tiêu đề `[THỬ-SALE] Tủ bếp chị Thử A` + SĐT → lưu thành `… — 0900000101`. Hộp "Chuyển Lead sang Deal" lại đặt tên deal theo mẫu "Tên khách - Địa chỉ - Số điện thoại" (`[THỬ-SALE] Chị Thử A - 0900000101`), **bỏ mất "Tủ bếp"**. Bàn giao xong, thẻ Sản xuất ở **Hucabi (công ty khác)** mang nguyên tiêu đề có SĐT. | Tiêu đề deal không chứa SĐT; mẫu tên deal là "Tên khách – hạng mục – khu vực". Thẻ Sản xuất đặt tên riêng không SĐT. | **CHẶN** (xác nhận lỗ xưởng #2: không phải "thói quen Sale" mà là **mẫu của phần mềm**) | Tạo thẻ có SĐT → `GET /api/ban-ghi/888bbdf4…` trả `tieu_de` có SĐT; `GET /api/du-an/888bbdf4…` → thẻ san_xuat `tieu_de: "[THỬ-SALE] Chị Thử A - 0900000101"`, `cong_ty: "Công ty Hucabi"` |
| B3 | Thanh tiến trình deal: bấm ô cuối "Đã ký hợp đồng" | **Một lần bấm**, không hỏi lại: deal từ "Deal mới" nhảy thẳng "Đã ký hợp đồng" → sang pipeline Khách hàng, gắn nhãn "Kết thúc 03/12/2026". 0/12 việc xong, chưa báo giá, chưa cọc. Thẻ hiện "Thẻ đã kết thúc, còn 12 việc chưa xong". Deal biến khỏi Kanban (Lead 0 / Deal 0). | Bấm vào bước cuối (thắng) phải hỏi lại, liệt kê việc bắt buộc chưa xong, chưa báo giá / chưa cọc. Hoặc không cho nhảy cóc qua cột có việc bắt buộc. | **CHẶN** (bấm nhầm là thắng deal và mở đường bàn giao xưởng) | #277 lúc ở "Deal mới" → bấm ô 7 "Đã ký hợp đồng". Nhật ký: "Chuyển cột: Deal mới → Đã ký hợp đồng" rồi "Đã ký hợp đồng → Sản xuất" cùng 09:34 |
| B4 | Trang dự án ngay sau khi thắng, trước khi bàn giao | "Đang ở đâu: **Xong 0%**", "Ai đang giữ: **Dự án đã xong**", "Có trễ không: **Đã xong**", trong khi Sản xuất / Lắp đặt "Chưa bàn giao". Dải giai đoạn CRM tích xanh cả "4. Chốt – cọc" dù chưa cọc. | Deal đã thắng mà chưa bàn giao: "Chờ bàn giao Sản xuất". Giai đoạn "Chốt – cọc" chỉ xanh khi có cọc. | NÊN SỬA | Mở `/du-an/888bbdf4…` ngay sau B3 |
| B5 | Trang dự án: "Việc tiếp theo" | Sau bàn giao vẫn ghi "Việc tiếp theo: **Báo giá** — Chưa giao · CRM #277", trong khi trang Tổng quan cùng dự án ghi "Tiếp: Nhắc xưởng tiếp nhận". | Một nguồn chung cho "việc tiếp theo". Deal đã thắng không gợi ý Báo giá. | NÊN SỬA | So `/du-an` (cột Việc tiếp theo) với `/du-an/888bbdf4…` |
| B6 | Trang dự án: "Ai đang giữ" / "Người giữ" | Chi tiết ghi "Chưa giao phụ trách"; Tổng quan ghi "Người giữ: Thử Sale". | Cùng một câu trả lời ở hai màn. | NÊN SỬA | Như B5 |
| B7 | Hai hạn của cùng thẻ Sản xuất | Ô thẻ Sản xuất ghi "**Hạn 05/12/2026**" (chép hạn deal lúc bàn giao); ô "Có trễ không" ghi "**Hạn SX 18/12/2026**". Xem trước dời ngày lắp ghi "Hạn cột: 05/12/2026 · Hoàn thiện 10/12 → 18/12": hạn cột **không đổi theo**, nằm trước ngày hoàn thiện. | Hạn thẻ Sản xuất lấy theo ngày hoàn thiện, đổi theo khi dời ngày lắp. | **NÊN SỬA** (gần CHẶN: hạn cột 05/12 sẽ báo quá hạn sai cho xưởng sau 2 ngày) | `/du-an/888bbdf4…`; hộp Dời ngày lắp |
| B8 | Dải giai đoạn ngay sau bàn giao | Bàn giao xong, dải chỉ có hàng CRM. Hàng Sản xuất cùng nút Nhắc / Đề nghị đổi hạn **chỉ hiện sau khi tải lại trang**. | Bàn giao xong thì tải lại dải giai đoạn. | NÊN SỬA | Bàn giao trong hộp Kế hoạch → cuộn xuống dải. `DaiGiaiDoan.jsx` chỉ gọi `/giai-doan` một lần theo `deal` |
| B9 | Ô "Ngày lắp hẹn khách" trên thẻ deal: chọn ngày đã qua rồi **Huỷ** | Hộp "Lắp sớm hơn" chặn đúng ("Ngày lắp 01/12/2026 đã qua", nút khoá). Bấm Huỷ: ô vẫn hiện **01/12/2026**, máy chủ vẫn 20/12. Sale đọc sai ngày lắp đến khi tải lại. | Huỷ thì trả ô về ngày đã lưu. | NÊN SỬA | Thẻ #277 → ô Ngày lắp hẹn khách → gõ 01122026 → Tab → Huỷ |
| B10 | Hộp "Lắp sớm hơn" | Vẫn gợi ý lý do "Khách chốt trễ: Chốt màu cánh", không hợp khi kéo **sớm** hơn. | Gợi ý "Khách chốt trễ" chỉ khi dời muộn. | GHI CHÚ | Như B9 |
| B11 | Phát sinh "Ảnh hưởng hạn +3 ngày" | Lưu xong hiện hộp "Gia hạn theo phát sinh (+3 ngày)": "**Không có thẻ nào đang mở và có hạn để gia hạn**", nút "Gia hạn 0 thẻ". Thẻ Sản xuất ở Hucabi (Sale không xem được) không được tính; không gợi ý gửi đề nghị cho xưởng hay dời ngày lắp. | Hộp gợi ý: gửi **đề nghị đổi hạn** cho thẻ Sản xuất / Lắp đặt, và dời ngày lắp có xem trước. | NÊN SỬA (phát sinh ảnh hưởng hạn hiện không ảnh hưởng gì với Sale) | #277 → Phát sinh → Không phí + Ảnh hưởng hạn 3 → Lưu |
| B12 | Phát sinh: loại "Kính có phí" + chọn "Không phí" | Lưu được; dòng hiện "Kính có phí · **Không phí** · Ảnh hưởng hạn +3 ngày". | Loại có cờ "có phí" thì chọn sẵn Có phí, đổi sang Không phí phải hỏi. Hoặc đặt tên loại không chứa "có phí". | GHI CHÚ | Như B11 |
| B13 | Tab Phát sinh trên thẻ deal | Hai khối gần trùng tên: "Phân công phát sinh" (Thêm phân công) và "Phát sinh (0)" (Ghi phát sinh). Sale không rõ khối nào để ghi khách thêm hạng mục. | Gộp hoặc đặt tên khác hẳn: "Giao việc sửa / làm thêm" và "Khách thêm / bớt hạng mục". | NÊN SỬA | #277 → tab Phát sinh |
| B14 | Tab **Điều khiển** → "Lịch sử đổi hạn" | Không có lần dời ngày lắp 12/12 → 20/12 vừa làm. Trang Hạn → Lịch sử gia hạn thì có ("Dời ngày lắp 12/12 → 20/12 +8 ngày · Khách"). Nhật ký gần đây chỉ ghi "Sửa thông tin thẻ". | Tab Điều khiển lấy cùng nguồn với trang Hạn. Nhật ký ghi rõ "Dời ngày lắp 12/12 → 20/12 (khách)". | NÊN SỬA | So `/du-an/888bbdf4…?tab=dieu_khien` với `/du-an/han?tab=lich_su` |
| B15 | Hai chuông | Chuông chung: "Tóm tắt sáng 03/12 — các dự án của bạn: 1 thẻ chờ tiếp nhận". Chuông của dự án #277: "Không có thông báo mới". Chuông ở `/du-an`: chỉ nhóm "**Khác** — 1 thông báo". Tin tóm tắt nói về dự án của mình nhưng không gắn dự án. | Tin tóm tắt tách theo dự án, hoặc có nhóm "Tóm tắt" riêng thay vì "Khác". | GHI CHÚ | Mở cả hai chuông trên `/du-an/888bbdf4…` và `/du-an` |
| B16 | "Cần xử lý hôm nay" (Tổng quan dự án) | Trống ("chưa dự án nào trễ…") trong khi deal có **hạn chốt của khách quá 2 ngày** và thẻ Sản xuất **chưa có người phụ trách**. | Đưa hai việc này vào "Cần xử lý hôm nay". | NÊN SỬA | `/du-an` |
| B17 | Trang Việc theo vai → Của tôi | "Bạn không có việc nào đang mở", trong khi thẻ #277 còn 12 việc "Giao cho bạn" chưa xong (thẻ đã kết thúc). | Hoặc tính cả việc trên thẻ đã kết thúc, hoặc thẻ kết thúc thì đóng việc (đã có nút "Đóng việc còn mở"). Hai chỗ phải khớp. | GHI CHÚ | `/du-an/viec` so với thẻ #277 |
| B18 | Hộp Kế hoạch SX & VC/LĐ: phần Lắp đặt | "Chưa có đội lắp." Không nói phải làm gì. Hệ sinh thái này chưa có công ty nào bật Lắp đặt (`cong_ty_ld: []`), nên **không thử được** luồng đội lắp, ngày lấy hàng (lỗ #2 cũ), đổi đơn vị lắp. | "Chưa có công ty nào dùng phần Lắp đặt — nhờ quản trị bật cho đội lắp". | GHI CHÚ (chặn việc thử) | `GET /api/hanh-trinh/888bbdf4…/xuong` |
| B19 | Hộp "Chuyển Lead sang Deal" | Bắt nhập lại SĐT dù lead đã có ô SĐT lúc tạo; form "Tạo khách mới" không điền sẵn SĐT của lead. | Điền sẵn SĐT của lead vào khách mới. | GHI CHÚ | Lead mới có SĐT → Gắn khách → Tạo khách mới |
| B20 | Đề nghị đổi hạn | Tiêu đề hộp hiện "05/12/2026 → 05/12/2026" khi chưa chọn ngày. Câu "Gửi phụ trách Sản xuất #1" trong khi thẻ chưa có ai phụ trách; gửi vẫn thành công, có thể không ai nhận tin. | Thẻ chưa có phụ trách: báo rõ "chưa có người nhận — gửi cho quản lý xưởng". | NÊN SỬA | Dải giai đoạn → Sản xuất → Đề nghị đổi hạn |
| B21 | Nút xám không nói lý do | Hộp Dời ngày lắp: lý do 1 ký tự thì nút "Đổi ngày lắp" xám, không có chữ "cần ít nhất 3 ký tự". | Ghi điều kiện dưới ô. | GHI CHÚ | Hộp Dời ngày lắp → gõ "a" |

### 5.2 Lỗ cũ: xác nhận / bác bỏ

| Lỗ đợt 1 | Kết quả bấm thật |
|---|---|
| #1 Trang Hạn thiếu ngày lắp / hạn Sản xuất | **Xác nhận.** Chọn 30 ngày: chỉ có "Khách chốt: Chốt màu cánh". Không có ngày lắp 20/12, ngày hoàn thiện 18/12, hạn thẻ Sản xuất. |
| #2 Ngày lấy hàng lưu ngay | **Chưa kiểm được**: không có công ty Lắp đặt (B18). |
| #3 Không duyệt đề nghị ở chuông dự án / tab Điều khiển | **Xác nhận một phần.** Tab Điều khiển chỉ hiện "Đổi hạn · Sản xuất #1 · 05/12 → 15/12 · Chờ duyệt", không có nút. Chiều xưởng → Sale chưa thử (cần phiên xưởng gửi). |
| #4 Không có lối "Dời ngày lắp" trong menu Thao tác | **Xác nhận** (menu: Giao việc, Gia hạn deal, Kế hoạch SX & VC/LĐ, Làm mới). Bổ sung: lối nhanh nhất là ô "Ngày lắp hẹn khách" ở **cột trái của thẻ deal trong CRM**, không ở trang dự án. |
| #5 Nhắc bấm nhiều lần | Chưa kiểm được: thẻ Sản xuất không có phụ trách nên Nhắc lỗi ngay. |
| #6 Nhắc ở thẻ chưa có phụ trách | **Xác nhận.** Gõ lời nhắn, bấm Gửi mới báo "Thẻ chưa có người phụ trách — nhờ quản lý đơn vị đó giao người". Không nói ai là quản lý. |
| #7 Đề nghị đổi "hạn cột" thay vì ngày hoàn thiện | **Xác nhận**, nặng hơn: hạn cột 05/12 chép từ hạn deal, không đổi khi dời ngày lắp (B7). |
| #9 Hạn chốt của khách nhận ngày đã qua | **Xác nhận.** Thêm "Chốt màu cánh" hạn 01/12 → nhận, hiện đỏ. Sau đó hộp Dời ngày lắp gợi ý "Khách chốt trễ: Chốt màu cánh (hạn 01/12/2026)", tôi bấm gợi ý → trang Hạn ghi "Khách: 1 lần, 8 ngày bị dời". Đổ lỗi cho khách bằng mốc ghi lùi, đi trọn đường. |
| #10 Ngày lắp tự điền hôm nay + 9 | **Xác nhận.** Deal chưa có ngày lắp → ô Ngày lắp hiện sẵn **12/12/2026** chữ to đậm, ghi "còn 9 ngày · 8 LV". |
| #16 Điện thoại | **Xác nhận.** 375 px: hộp chuông dự án tràn mép trái, chữ bị cắt ("dự án này", "hông có thông báo mới"). Dải 5 giai đoạn ép thành "1. Ti…", "2. C…", không đọc được. Nút chat nổi che nội dung. |
| Bấm hai lần (nút Bàn giao Sản xuất) | **Bác bỏ (tốt).** Nháy đúp chỉ tạo **một** thẻ Sản xuất. |
| Đổi ngày lắp về quá khứ | **Bác bỏ (tốt).** Bị chặn trong hộp xem trước, nút khoá. Còn lỗi phụ B9, B10. |
| Lý do trống khi dời ngày lắp | **Bác bỏ (tốt).** Nút khoá đến khi đủ 3 ký tự (thiếu chữ giải thích: B21). |

### 5.3 Vướng khi bàn giao hai deal cho vai xưởng (#279, #280 → Sản xuất #4, #5 ở cùng công ty Phúc Đạt)

| # | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|
| C1 | Bàn giao cho xưởng **cùng công ty**: thẻ Sản xuất #4 và #5 nhận **"Thử Sale" làm người phụ trách**, không phải quản đốc xưởng. Hệ quả: tin "Lệnh sản xuất mới… Bấm Tiếp nhận khi xưởng nhận lệnh" đi về **Sale**; trang dự án ghi "Ai đang giữ: Thử Sale · Phụ trách Sản xuất #4". (Bàn giao sang Hucabi thì phụ trách để trống.) | Phụ trách thẻ Sản xuất lấy theo người mặc định của bước đầu Sản xuất ở công ty xưởng, không lấy người bấm bàn giao. | **CHẶN** (lệnh sản xuất không tới xưởng, Sale "giữ" luôn việc của xưởng) | `GET /api/du-an/54dc5b93…`: `san_xuat #4 phu_trach "Thử Sale"`; chuông dự án #279 có tin "Lệnh sản xuất mới [Sản xuất #4]…" |
| C2 | Thẻ Sản xuất chép **nguyên mô tả deal**: "Khách đã cọc 30 triệu tiền mặt, còn nợ 50 triệu…" nằm trong `mo_ta` thẻ #4, "Cọc 50% = 60 triệu chuyển khoản…" trong thẻ #5. Hộp Kế hoạch không có ô "ghi chú cho xưởng" riêng, Sale không được hỏi có chép mô tả không. | Ô "Ghi chú cho xưởng" riêng trong hộp Kế hoạch; không chép mô tả deal. | **CHẶN** (xác nhận lỗ xưởng #1 từ phía Sale) | `GET /api/ban-ghi/360cac52…` và `/b5bd277d…` → `mo_ta` |
| C3 | Hạn thẻ Sản xuất #5 = **05/12** (chép hạn deal) dù hoàn thiện 13/12, lắp 15/12. (Như B7.) | Hạn = ngày hoàn thiện. | NÊN SỬA | `GET /api/du-an/2ee2c96d…` |
| C4 | Lịch lùi 7 ngày rơi vào **Chủ nhật** mà không cảnh báo: deal #279 "Giao 13/12" (CN); deal #280 "Hoàn thiện 13/12" (CN, ô lịch tô đỏ nhưng vẫn nhận). Hôm nay + 10 = 13/12 cũng là CN, Sale phải tự né. | Lịch lùi bỏ qua ngày nghỉ theo lịch công ty; ô ngày lắp cảnh báo khi chọn ngày nghỉ. | NÊN SỬA | Hộp Kế hoạch của #279, #280 |
| C5 | Xưởng gia hạn thẻ #4 tới **16/12, sau ngày lắp 14/12** ("Làm sai kích thước"), lưu được; Sale **không có tin gia hạn nào**, chỉ nhận đề nghị dời ngày lắp xưởng gửi riêng. | Hạn mới sau ngày lắp thì bắt buộc thành đề nghị dời ngày lắp, hoặc báo Sale. | **NÊN SỬA** (xác nhận lỗ xưởng #5 trên dev) | Dòng thời gian thẻ #4: "Gia hạn (nội bộ): [THỬ-XUONG] Làm sai kích thước…"; chuông Sale không có tin gia hạn |
| C6 | Duyệt đề nghị dời ngày lắp từ **chuông chung**: hộp "Duyệt dời ngày lắp" mở **bên trong khung chuông**, phần đầu bị đẩy khỏi mép trên (mất tiêu đề, lý do, người gửi), danh sách thông báo đè lên hộp. Chỉ còn thấy "Sẽ thay đổi" và nút "Đồng ý dời". | Mở hộp duyệt ra giữa màn (portal), đủ tiêu đề + lý do. | NÊN SỬA | Chuông chung → "Xem & duyệt" (ảnh chụp lúc 09:56) |
| C7 | Sau khi duyệt, tin "Thử Sản Xuất đề nghị dời ngày lắp… Duyệt ở chuông thông báo" vẫn ở trạng thái chưa đọc, vẫn đánh dấu "Gấp" trong chuông dự án. | Duyệt xong thì tin đề nghị tự đánh dấu đã xử lý. | GHI CHÚ | Chuông dự án #279 sau khi duyệt |
| C8 | Lỗ #3 xác nhận đủ: chuông dự án #279 có tin gấp "đề nghị dời ngày lắp… Duyệt ở chuông thông báo" nhưng **không có nút duyệt**; phải mở chuông chung trên thanh đầu. Nhãn "Gấp" đè lên chữ của tin. | Như lỗ #3. | NÊN SỬA | Chuông dự án `/du-an/54dc5b93…` |
| C9 | Một lần bấm ô cuối "Đã ký hợp đồng" làm thắng cả #279 và #280 (B3) — không có báo giá, không cọc thật; vẫn bàn giao xưởng được. | Như B3. | CHẶN (đã ghi B3) | — |

Chưa thử được ở đợt 2: mạng chậm; dự án nhiều thẻ Sản xuất con; từ chối đề nghị (chỉ thử Đồng ý, mục 5.3); toàn bộ phần Lắp đặt (B18); báo giá / cọc thật (deal nhảy qua ở B3).

## 6. Sai lầm và tranh cãi (vòng 3, tài khoản "Thử Sale")

Cách làm: cố tình làm sai rồi tìm đường sửa, chỉ trên thẻ `[THỬ-…]` của mình. Ca 1 và ca 2 bấm trên giao diện.
Từ lúc xoá thẻ trở đi, khung trình duyệt ngừng vẽ (khung bị ẩn, ảnh chụp đứng yên), nên tôi gọi **đúng API mà nút giao diện gọi**
(`/ban-ghi/:id/xoa`, `/hanh-trinh/:deal/phat-sinh`, `/du-an/:deal/so`…) bằng chính token "Thử Sale".
Quyền vẫn là quyền Sale thật; chỉ chữ và bố cục của các hộp đó là chưa nhìn bằng mắt.

| Ca | Làm gì sai | Hệ thống chặn / cảnh báo? | Sửa được không, bằng đường nào | Ai được báo | Nhật ký ghi gì | Sau khi sửa còn dấu vết / số lệch? |
|---|---|---|---|---|---|---|
| 1a | Bàn giao nhầm xưởng (deal #277 → Hucabi), xưởng **chưa** tiếp nhận | Không cảnh báo lúc bàn giao, không hỏi lại tên xưởng. | **Được.** Thao tác → Kế hoạch SX → "Đổi xưởng / loại" (khung vàng "Xưởng chưa tiếp nhận — đổi được"). Chọn Metalla, ghi lý do ≥ 3 ký tự → "Đã đổi — xưởng được báo". Thẻ giữ số #1. | Theo chữ trên màn: xưởng. Sale không thấy ai đã nhận tin. | Dòng đổi xưởng nằm trên **thẻ Sản xuất**, Sale không xem được. Lịch sử deal Sale xem được (`/du-an/:deal`) **không có dòng nào**. | **Còn lệch.** Đề nghị đổi hạn Sale đã gửi Hucabi (05/12 → 15/12) **vẫn "chờ"** và nay nằm ở Metalla: xưởng mới nhận một đề nghị không rõ đầu đuôi. Hạn cột vẫn 05/12 (chép hạn deal). |
| 1b | Như 1a nhưng xưởng **đã** tiếp nhận (deal #279 / Sản xuất #4) | Nút "Đổi xưởng / loại" **biến mất**, không một chữ giải thích. | **Không** có đường nào trên giao diện của Sale. Không biết phải nhờ ai (quản đốc? quản trị?). | — | — | — |
| 2a | Ngày lắp về quá khứ (ô "Ngày lắp hẹn khách" của #277) | **Chặn đúng.** Hộp xem trước báo đỏ "Ngày lắp 01/12/2026 đã qua", nút khoá. | Bấm Huỷ là xong. | — | Không ghi (không lưu). | **Còn lệch trên màn.** Sau Huỷ ô vẫn hiện 01/12/2026, máy chủ vẫn 20/12 (B9). |
| 2b | Ngày lắp trước ngày lấy hàng | Không thử được trên dev (không công ty nào bật Lắp đặt). PGlite: **chặn** "đổi ngày lấy hàng trước". | — | — | — | — |
| 2c | Kéo ngày lắp **sớm hơn ngày xưởng xong**, khi xưởng đã gia hạn (deal #279: 17/12 → 10/12; xưởng đã gia hạn thẻ tới 16/12) | **Không cảnh báo.** Xem trước chỉ ghi "Hoàn thiện 15/12 → 08/12": máy tự ép xưởng xong sớm 7 ngày. Hạn cột 16/12 giữ nguyên, nằm **sau** ngày lắp. Không hỏi xưởng. | Lưu được ngay, chỉ cần lý do. | Xưởng (người phụ trách và người tham gia thẻ Sản xuất), theo chữ trên màn. Thẻ #4 có phụ trách là "Thử Sale" (C1), nên tin có thể về chính Sale. | Thẻ Sản xuất: "Lắp sớm hơn: [lý do]", cột đổi `ngay_lap, ngay_xong_kh`. | **Lệch.** Hạn cột 16/12 > ngày lắp 10/12 > ngày hoàn thiện 08/12. Ngày hoàn thiện do máy tính, không phải xưởng cam kết. Xác nhận lỗ xưởng #3: **CHẶN**. |
| 3a | Tạo lead trùng SĐT với khách đã có (0900000101) | **Không cảnh báo.** Tạo thẻ và tạo khách mới cùng SĐT đều thành công (`/khach-hang` trả 2 khách cùng số, `so_trung: 1`). | Gộp khách ở trang Khách hàng (có lọc "Chỉ khách trùng số điện thoại"). Chưa thử. | Không ai. | — | **Còn** 2 hồ sơ khách cùng SĐT. |
| 3b | Xoá nhầm lead đó | Hộp Xoá thẻ bắt lý do (mã `HopThaoTacThe.jsx`). | **Sale không tự khôi phục được.** `GET /ban-ghi/thung-rac` trả "Chỉ quản trị hệ sinh thái xem được thùng rác"; `khoi_phuc_the` cũng chỉ cho quản trị (`244_thao_tac_the.sql:211`). Sale phải nhờ quản trị, mà không có nút "nhờ khôi phục". | Không ai được báo có thẻ vừa bị xoá. | `ly_do_xoa` trên thẻ. | Thẻ nằm trong Thùng rác; Sale không thấy, không biết mã thẻ để nhờ. **NÊN SỬA:** Sale xem và khôi phục được thẻ mình đã xoá trong N ngày. |
| 4a | Phát sinh có phí nhập nhầm thừa một số 0 (30.000.001 thay vì 3.000.001; số tròn không nhập được vì B1) | **Không cảnh báo** số tiền gấp 10 lần thường lệ, không hỏi lại. Tạo luôn hoá đơn HD-00005 "chưa thu"; doanh thu dự án nhảy lên 30.000.001. | **Không có nút sửa**, chỉ **xoá rồi ghi lại**. Xoá → HD-00005 chuyển "huỷ". Ghi lại 3.000.001 → HD-00006. | Không ai. Kế toán không được báo có hoá đơn bị huỷ. | Hoá đơn huỷ giữ nguyên ghi chú; phát sinh biến khỏi danh sách. | **Còn.** HD-00005 "huỷ" làm số hoá đơn nhảy (05 huỷ, 06, 07). Không có chỗ ghi "huỷ vì nhập nhầm". |
| 4b | Khách cãi không trả 1 tấm kính → ghi **phát sinh giảm** 1.000.001 | Chặn đúng khi giảm vượt số còn phải thu: "Giảm vượt số còn phải thu của thẻ (còn **2,000,000 đ**)…" (dấu phẩy kiểu Anh). | Được. Tiền dự án: doanh thu và còn phải thu đi từ 3.000.001 về 2.000.000. | Không ai. Sale tự giảm, không cần duyệt (lỗ #13). | Hoá đơn **âm** HD-00007, trạng thái **"đã thu"**. | Hoá đơn giảm mang trạng thái "đã thu", dễ đọc nhầm là khách đã trả tiền. Hoá đơn gốc HD-00006 vẫn ghi "chưa thu 3.000.001" (nợ phiên pm-phat-sinh đã ghi). |
| 5 | Đổi đơn vị lắp khi đội đã tiếp nhận | Không thử được trên dev (B18). Theo PGlite và phiên đội lắp: bị chặn "nhờ điều phối", nhưng điều phối cũng không đổi được (cần quyền Bàn giao của deal). | **Ngõ cụt**: không ai đổi được. | — | — | — |
| 6 | Khách huỷ hợp đồng **sau khi đã bàn giao Sản xuất** (deal #280; Sản xuất #5 đã tiếp nhận, cùng ngày lắp 10/12 với #279) | Menu Thao tác của deal đã thắng **không có "Thua / huỷ"**. Pipeline Khách hàng (Sản xuất → Vận chuyển/lắp đặt → Hoá đơn → Hoàn thành) không có cột huỷ. Đường duy nhất là **Xoá thẻ**, và không cảnh báo "đang có thẻ Sản xuất đã tiếp nhận". | Xoá được (Sale có quyền Chốt). Không khôi phục được (như 3b). | Tin "Deal gốc #280 đã bị xoá — tạm dừng lệnh…" đi về **người phụ trách thẻ Sản xuất, tức "Thử Sale"** (C1), nên quản đốc có thể **không** nhận. | Deal: `ly_do_xoa`. Thẻ Sản xuất: **không có dòng nào**. | **Lệch lớn.** Thẻ Sản xuất #5 **vẫn mở, chưa kết thúc, không bị khoá**, vẫn lắp 10/12. `/du-an/2ee2c96d…` trả 403 "Không có quyền xem dự án này": Sale mất luôn trang dự án và lịch sử của deal mình vừa xoá. Các tin của #280 rơi vào nhóm "Khác" trong chuông. **CHẶN.** |

### 6.1 Tranh cãi đã gửi / nhận

| Với ai | Điểm | Lập trường Sale | Ghi được vào đâu trên giao diện |
|---|---|---|---|
| Xưởng | Cắt sai kích thước cánh Sản xuất #4; xưởng nói "số đo Sale gửi sai" | Không nhận: số đo đúng bản vẽ khách ký, lỗi cắt do xưởng, xưởng chịu chi phí làm lại. | **Không có ô "lỗi do Sale / đo sai".** Bên gây trễ chỉ có khách / nội bộ / bên thứ ba, và "nội bộ" gộp cả Sale lẫn xưởng. Tôi ghi vào **Sổ quyết định – rủi ro** của deal #279, nhưng xưởng **không xem được** sổ này (422: chỉ người xem được deal), nên tranh cãi chỉ ghi được một phía. |
| Xưởng | Nhờ từ chối đề nghị dời ngày lắp | Tôi đã đồng ý trước khi nhận lời nhờ, và không có đường "rút lại đồng ý". | — |
| Đội lắp | Mở cổng giao hàng khi khách chưa cọc | Quyền mở thuộc bên bán (kế toán duyệt, Sale đề nghị); mở thì phải báo Sale và kế toán. | — |
| Đội lắp | Lắp sai, ghi phát sinh 500k ở công ty lắp | Khách không trả cho lỗi lắp. Cần cột "bên chịu phí"; Sale phải thấy dòng này. | Không có cột bên chịu phí (phiên đội lắp xác nhận). |
| Đội lắp | Đổi đơn vị lắp khi đội đã nhận | Đội có nút "trả lệnh" kèm lý do, rồi Sale mới đổi. | — |
| Đội lắp | Sự cố thiếu hàng không báo Sale, lại xoá được | Bắt buộc báo Sale. Sự cố chỉ được "đóng", không được xoá. | — |
| Kế toán | Sale tự xoá khoản thu | Chịu không xoá; kế toán đảo bút. Đổi lại kế toán xác nhận khoản thu trong 24h. | — |
| Kế toán | Đổi đơn vị lắp / đổi xưởng không báo kế toán, phí cũ đi theo | Phải báo kế toán; đơn vị mới báo giá lại. | Trên dev, đổi xưởng chỉ báo "xưởng được báo". |
| Kế toán | Ai duyệt mở cổng giao hàng | Kế toán duyệt, Sale đề nghị. | — |

**Phía xưởng xác nhận (phiên vai xưởng, 10:08):**
- Ca 2c (kéo ngày lắp #279 về 10/12): quản đốc **không nhận tin nào**, vì tin đi tới người phụ trách thẻ Sản xuất là "Thử Sale".
- Ca 6 (xoá deal #280): chuông của quản đốc **không có tin**. Mở thẻ #5 mới thấy dải đỏ "Deal gốc đã bị xoá · tạm dừng, hỏi Sale". Kanban không đánh dấu gì. Nút "Yêu cầu vật tư" và "Xin dời ngày lắp" vẫn bấm được. Yêu cầu "kính × 4" vẫn ở "Chờ mua", thu mua không được báo. Xưởng gọi đây là **thẻ Sản xuất mồ côi**.
- Chỗ duy nhất xưởng ghi tranh cãi được là **bình luận trên thẻ Sản xuất** (đã ghi trên #4). Sale là người phụ trách #4 nhưng **không nhận tin nào về bình luận đó** (chuông dự án #279 chỉ có 3 tin cũ). Nếu thẻ Sản xuất ở công ty khác thì Sale không mở được thẻ. Vậy là Sale ghi ở Sổ rủi ro, xưởng ghi ở bình luận, không ai đọc được chỗ của bên kia.
- Xưởng đề xuất: ô "bên gây ra" trên phát sinh có thêm "Sale (đo sai)"; bên bị ghi tên được báo và trả lời ngay trên phát sinh đó. **Sale đồng ý**, khớp với ô "bên chịu phí" đội lắp đề xuất.

**Ba vai đã thống nhất (sau trao đổi, chờ anh Hùng duyệt):**
- Ô "bên chịu phí" cho phát sinh: khách / xưởng / đội lắp / bên bán (Sale đo sai). Chỉ "khách" mới vào công nợ khách. Sale thấy mọi dòng phát sinh của dự án.
- Đội lắp có nút "Trả lệnh" kèm lý do, rồi Sale đổi đơn vị lắp. Sự cố: báo Sale, không xoá, chỉ đóng kèm cách xử lý.
- Xưởng được tự sửa đơn vị lắp bàn giao nhầm khi đơn vị đó **chưa** tiếp nhận, với bốn điều kiện: có lý do; báo Sale, hai đơn vị và kế toán; giữ ngày Sale đã hẹn khách; Sale đổi lại được.
- Sale ghi thu nhưng không xoá, kế toán đảo bút. Khoản thu chưa xác nhận hiện nhãn "chờ kế toán xác nhận". Cổng giao hàng chỉ tính tiền mặt khi kế toán đã xác nhận (kế toán đề xuất).
- Đổi xưởng / đổi đơn vị lắp phải báo kế toán; đơn vị mới báo giá lại.
- Hoá đơn giảm nên có trạng thái riêng "Điều chỉnh", trỏ tới hoá đơn gốc. Kế toán thấy trên dev (deal #278) rằng hoá đơn gốc không trừ phần giảm: khách bị thu dư mà Công nợ vẫn báo còn nợ.

**Chưa thống nhất, để anh Hùng chốt:** ai duyệt mở cổng giao hàng khi khách chưa đủ cọc. Kế toán muốn tự duyệt, giám đốc công ty bán duyệt thay khi kế toán vắng. Đội lắp muốn "Sale hoặc kế toán duyệt". Sale nghiêng về kế toán duyệt.

### 6.2 Lỗ mới từ vòng 3 (tóm tắt)

- **CHẶN:** Huỷ deal sau bàn giao chỉ có đường **xoá thẻ**. Thẻ Sản xuất vẫn chạy, Sale mất trang dự án, xưởng có thể không nhận tin (ca 6).
- **CHẶN:** Kéo ngày lắp sớm hơn ngày xưởng xong không cảnh báo; máy tự ép ngày hoàn thiện (ca 2c, xác nhận xưởng #3).
- **NÊN SỬA:** Sale không tự khôi phục được thẻ xoá nhầm, không thấy Thùng rác (ca 3b).
- **NÊN SỬA:** Đổi xưởng để lại đề nghị đổi hạn cũ đang chờ; lịch sử deal không ghi việc đổi xưởng (ca 1a). Thẻ đã tiếp nhận thì nút đổi biến mất, không lời giải thích (ca 1b).
- **NÊN SỬA:** Không cảnh báo trùng SĐT khi tạo lead hay khách (ca 3a).
- **NÊN SỬA:** Phát sinh không sửa được, chỉ xoá rồi ghi lại; không hỏi lại khi số tiền bất thường (ca 4a). Hoá đơn giảm mang trạng thái "đã thu" (ca 4b).
- **NÊN SỬA:** Không có chỗ ghi tranh cãi mà hai bên cùng thấy; "nội bộ" không tách Sale / xưởng / đội lắp (6.1).
- **GHI CHÚ:** Số tiền trong câu báo lỗi dùng dấu phẩy kiểu Anh ("2,000,000 đ"). Ô "Đã chốt tháng này" của CRM tính cả 3 deal thử (250 tr đ, tỷ lệ chốt 100%), vì một lần bấm là thắng (B3).
