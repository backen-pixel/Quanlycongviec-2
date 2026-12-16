# Thử vai điều phối vận chuyển – lắp đặt và đội lắp: lỗ hổng giao diện và quyền

Ngày 03/12/2026 · nhánh `viec/pkmax-bit`, commit `8972969` · phiên thử, không sửa mã, không chạy migration, không commit.

## 0. Cách thử và giới hạn

- **Chưa bấm thật trên giao diện.** Khung trình duyệt của phiên này không đăng nhập được (đăng nhập qua Supabase bên ngoài, không ai tự nhập mật khẩu).
  Mọi kết luận về màn hình lấy từ **đọc mã giao diện** (`DieuPhoiLap.jsx`, `LichLapTuan.jsx`, `KhoiSanXuat.jsx`, `ThongTinLenh.jsx`, `Kanban.jsx`, `lib/dieuPhoiLap.js`).
  Các mục cần nhìn bằng mắt (kéo thả, màn điện thoại, chuông) để ở mục 4.
- **Quyền thật** của điều phối / đội lắp ở công ty khác: chạy **PGlite** (183 migration 001…450, 0 lỗi) với người giả:
  Bán (Sale), Xưởng (quản đốc), Lắp A (điều phối `dieu_phoi_vc` + đội `doi_lap` có tham gia thẻ + đội `doi_lap` không tham gia), Lắp B (điều phối).
  Hai chuỗi deal → Sản xuất → Lắp đặt ở Lắp A; cột thứ hai của Lắp đặt có **cổng giao hàng**; deal có đợt "Cọc" hạn hôm qua **chưa thu**.
  File tạm `database/tests/zz_thu_lap.test.sql` đã xoá. Mã kết quả (PGlite: …) ở cột bằng chứng là khoá trong lần chạy đó.
- Không tạo tài khoản, không tạo dữ liệu nào trên dev (theo lựa chọn của người dùng).
- **Nếu sau này bấm bằng tài khoản quản trị:** quản trị thấy cả tiền, SĐT, deal và có mọi quyền chốt / ghi đè. Kết luận "đội lắp thấy gì / làm được gì"
  không lấy từ lần bấm đó; lấy từ phần PGlite ở đây.

## 1. Bảng lỗ hổng

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|---|
| 1 | Kanban Lắp đặt: kéo thẻ **nhảy qua** cột có cổng giao hàng | Điều phối kéo thẻ từ cột đầu thẳng sang cột cuối (nghiệm thu). Đợt Cọc chưa thu, thẻ vẫn **kết thúc**. Cổng chỉ kiểm khi vào **đúng** cột có cổng. Sale không nhận tin nào. | Cổng chặn mọi lần chuyển **qua hoặc vượt** cột có cổng (so thứ tự cột), không chỉ cột đích. | **CHẶN** (thao tác bình thường, mất tiền) | PGlite: `DP_nhay_qua_cong=OK`, `ld2_ket_thuc_sau_DP=true`, `TB_sale_deal2=-`. Mã: `269_gop_ham_048.sql` dòng 75 (`if d.cong_giao_hang …`, d = cột đích) |
| 2 | Ghi đè cổng giao hàng **xuyên công ty** | Điều phối công ty Lắp A ghi đè cổng thu tiền của deal thuộc công ty Bán (chỉ cần lý do ≥ 10 ký tự). **Sale và người giữ tiền không được báo**; chỉ có dòng nhật ký trên thẻ Lắp đặt. | Ghi đè thì báo ngay Sale phụ trách deal (tin gấp, kèm lý do). Cần chốt: quyền ghi đè nằm ở bên lắp hay bên bán (mục 2). | **CHẶN** (tiền; có thể hạ NÊN SỬA nếu anh chốt bên lắp được ghi đè, nhưng vẫn phải báo Sale) | PGlite: `DP_ghi_de=OK`, `TB_sale` không có tin ghi đè. Mã: `275_quyen_erp.sql` dòng 446–457 (không `gui_thong_bao`) |
| 3 | Tại công trình: báo **Sự cố** (phát sinh loại "Sự cố" trên thẻ Lắp đặt) | Đội lắp ghi được. **Không ai nhận thông báo**: Sale, điều phối, xưởng đều không. | Sự cố báo ngay điều phối + Sale (PM) + xưởng nếu là lỗi hàng; hiện trong chuông dự án. | **NÊN SỬA** (gần CHẶN: Sale là PM điều khiển, mà không biết có sự cố) | PGlite: `DOI_su_co=OK`; `TB_sale`, `TB_dp`, `TB_qd` không có tin sự cố. Mã: `425_phat_sinh_giam_va_han.sql` hàm `ghi_phat_sinh` không gọi `gui_thong_bao` |
| 4 | Sale / điều phối đổi **ngày lấy hàng** | Chỉ **người phụ trách** thẻ Lắp đặt (điều phối) được báo. Người trong đội đi lắp (tham gia thẻ) không nhận tin. Đổi **ngày lắp** thì có báo người tham gia (416), hai luật lệch nhau. | Báo cả người tham gia thẻ, như đổi ngày lắp. | **NÊN SỬA** | PGlite: `TB_doi` chỉ có "Xưởng đã tới …", không có "Ngày lấy hàng … đổi". Mã: `402_sale_dieu_khien_lap_dat.sql` dòng 45–48 (chỉ `b.phu_trach_id`) |
| 5 | Đội lắp (`doi_lap`) tự **đổi ngày lấy hàng** | Đổi được, không cần điều phối duyệt. Vai trò mẫu mô tả "đổi ngày giờ lấy hàng" nên đây là chủ ý, nhưng ngày lấy hàng là mốc xưởng giao hàng. | Cần chốt (mục 2): đội chỉ **đề nghị**, điều phối hoặc xưởng duyệt. | GHI CHÚ (tranh luận) | PGlite: `DOI_doi_ngay_giao=OK`. Mã: `400_mo_ta_quyen_291_299.sql` dòng 28 |
| 6 | Cổng giao hàng tính đợt **tới hạn theo hôm nay** | Đợt "Trước giao" hạn đúng ngày giao. Chuyển thẻ sang cột có cổng **sớm một ngày** thì đợt chưa tới hạn → cổng đạt, hàng đi khi chưa thu. | So hạn đợt với **ngày giao đã hẹn** (hoặc max(hôm nay, ngày giao)), không chỉ hôm nay. | NÊN SỬA | Mã: `262_lap_dat_ban_giao.sql` dòng 45 (`han <= v_hom`) |
| 7 | Bảng điều phối / Lịch lắp tuần: thẻ nào đang **bị cổng chặn** | Không hiện. Điều phối xếp xe, giờ lấy hàng cho đơn chưa thu đủ, tới lúc kéo cột mới bị chặn. Trạng thái cổng chỉ ở trong chi tiết thẻ và khối Giao – lắp của Tổng quan dự án. | Nhãn "Chưa qua cổng" (không tiền) trên thẻ ở bảng điều phối và lịch tuần. | NÊN SỬA | Mã: `tra_lap_dat` (`298_lap_dat_dot_0.sql` V5) không trả cờ cổng; `DieuPhoiLap.jsx` dòng 101–114 |
| 8 | Ngoài công trình: đội lắp **thiếu thông tin** | Lịch tuần và bảng điều phối chỉ có số thẻ, tiêu đề, giờ; **không có địa chỉ**. Trong thẻ: địa chỉ nằm trong mô tả ("Khách: N. T. Lan — Địa chỉ lắp: …"), **không có nút chỉ đường / bản đồ**, không có người liên hệ tại công trình (chỉ SĐT khách của deal), không có bản vẽ riêng cho đội (phải tìm trong tệp). | Dòng địa chỉ + nút "Chỉ đường" trên thẻ và trên lịch; ô "Người nhận tại công trình"; khối "Bản vẽ lắp" lấy từ tệp xưởng chia sẻ. | NÊN SỬA | Mã: `tra_lap_dat` không có địa chỉ / mô tả; không có chỗ nào tạo link bản đồ trong `frontend/src` |
| 9 | Lắp xong / **nghiệm thu** | **Chưa có màn nghiệm thu.** Lắp xong = kéo thẻ sang cột cuối; cần quyền chốt nên đội lắp **không tự báo xong được** (đúng luật "đội không chốt"), nhưng cũng không có nút "Báo lắp xong, chờ nghiệm thu". Không bắt ảnh hoàn thiện, không chữ ký / xác nhận khách. | Nút "Báo lắp xong" cho đội (bắt ≥ 1 ảnh) → điều phối / Sale bấm "Nghiệm thu". | NÊN SỬA | PGlite: `DOI_nhay_qua_cong` = "Cần quyền Chốt / thắng…". Khối Tổng quan có số "Chờ nghiệm thu" (`KhoiGiaoLap.jsx` dòng 19) nhưng không có màn tương ứng |
| 10 | Chụp ảnh tại công trình | Đính kèm ảnh qua nút tệp chung (bình luận / việc). Không có `capture` nên điện thoại mở bộ chọn tệp, không mở thẳng máy ảnh; ảnh không gắn với "sự cố" hay "nghiệm thu". | Nút "Chụp ảnh" (`accept="image/*" capture`) trong khối Lệnh lắp đặt, ảnh gắn vào sự cố / nghiệm thu. | NÊN SỬA | Mã: `KhoiViec.jsx` dòng 135, 265; không có `capture` ở đâu |
| 11 | Bảng điều phối trên **điện thoại** | Bảng rộng tối thiểu 60rem → cuộn ngang. Kéo thả HTML5 không chạy trên cảm ứng; thay bằng nút bút chì 14 px (vùng bấm quá nhỏ ngoài trời). | Trên điện thoại đổi sang danh sách theo ngày; nút Đổi ≥ 44 px. | NÊN SỬA (chưa nhìn bằng mắt) | Mã: `DieuPhoiLap.jsx` dòng 89 (`min-w-[60rem]`), 110–111 |
| 12 | "Đội" trên bảng điều phối | Một hàng = **một người phụ trách**, không có khái niệm đội nhiều người. Ô chọn đội liệt kê **mọi nhân viên** công ty. Hai người trùng tên thì kéo không được. | Danh sách đội lắp (nhóm người) hoặc ít nhất lọc người có vai Đội lắp / Điều phối. | NÊN SỬA | Mã: `lib/dieuPhoiLap.js` dòng 22, 47–57 (shortcut đã ghi); `DieuPhoiLap.jsx` dòng 40 |
| 13 | Hộp "Đổi lịch" trên bảng điều phối | Đổi ngày + giờ + đội gửi **ba lệnh nối tiếp**. Lệnh sau lỗi (vd. đổi đội bị chặn) thì ngày đã lưu → lưu dở, thông báo đã gửi. | Một lệnh gộp, hoặc báo rõ "đã lưu ngày, chưa lưu đội". | GHI CHÚ | Mã: `DieuPhoiLap.jsx` dòng 45–53 |
| 14 | Tên gọi một ngày | Thẻ ghi "Ngày giao hàng", bảng điều phối và lịch ghi "Ngày lấy hàng", thông báo ghi "Ngày giao của …" và "Ngày lấy hàng của …". | Một tên: "Ngày lấy hàng". | GHI CHÚ | Mã: `KhoiSanXuat.jsx` dòng 309; `DieuPhoiLap.jsx` dòng 142; `402_…sql` dòng 41, 47 |
| 15 | Tiêu đề thẻ Lắp đặt chép từ deal | Nếu Sale đặt tên deal có SĐT / họ tên đầy đủ, Kanban Lắp đặt tách SĐT từ tiêu đề và hiện **link gọi** → đội lắp thấy SĐT **không ghi nhật ký**, vượt qua nút "Xem SĐT". | Tiêu đề thẻ Lắp đặt tự sinh (hạng mục + tên viết tắt), không chép tên deal. Trùng lỗ 2 của vai xưởng. | NÊN SỬA (CHẶN nếu Sale hay ghi SĐT vào tên deal) | Mã: `Kanban.jsx` dòng 65–68, 94–96; `298_lap_dat_dot_0.sql` dòng 8 (tự ghi "còn hở") |
| 16 | Lịch lắp tuần / bảng điều phối: nhiều thẻ | Hàm lấy lịch trả tối đa 200 thẻ, **không báo** khi bị cắt. | Báo "còn thẻ chưa hiện" hoặc phân trang. | GHI CHÚ (hiếm: > 200 thẻ / tuần) | Mã: `298_lap_dat_dot_0.sql` V5 (`limit 200`) |
| 17 | Đội không tới được → xin đổi lịch | Ngày lắp không đổi ở bảng điều phối (đúng: ngày lắp ở deal). Đội / điều phối bấm "Đề nghị dời ngày lắp" trên thẻ; Sale nhận tin, duyệt thì cả chuỗi đổi. Chạy đúng. Nhưng bảng điều phối chỉ báo lỗi chữ khi kéo thẻ "Lắp" sang ngày khác, **không có nút mở đề nghị** ngay đó. | Kéo thẻ Lắp sang ngày khác → mở luôn hộp Đề nghị dời ngày lắp. | GHI CHÚ | PGlite: `DOI_de_nghi=OK`, `TB_sale` có "… đề nghị dời ngày lắp". Mã: `lib/dieuPhoiLap.js` dòng 38 |

### Phần chạy đúng (PGlite, đội lắp và điều phối ở công ty khác)
- Đội lắp **không thấy** deal (0 thẻ CRM), khách (0 dòng `doi_tac`), tiền dự án (`tien_du_an` chặn). Điều phối cũng không xem được tiền dự án.
- Đội lắp có tham gia thẻ thì xem SĐT khách được qua nút "Xem SĐT", **mỗi lần ghi nhật ký**. Đội không tham gia và điều phối Lắp B: "Không có quyền xem thẻ này".
- Lịch lắp: đội tham gia thấy đúng 2 thẻ của mình; đội không tham gia và đơn vị lắp khác thấy 0.
- Đội lắp không ghi đè cổng, không tự kết thúc thẻ (cần quyền chốt).
- Đề nghị dời ngày lắp từ đội lắp đến đúng Sale.
- Thẻ Lắp đặt ở "Lắp đặt tạm" (xưởng chưa bàn giao) thì khoá, kể cả ghi đè cổng.

## 2. Điểm muốn tranh luận

**Với vai Sale**
1. **Ai giữ quyền mở cổng giao hàng?** (lỗ 2) Cổng là tiền của bên bán, nhưng quyền ghi đè nằm ở điều phối bên lắp (có thể công ty khác). Đề xuất: bên lắp chỉ "xin mở cổng", Sale (hoặc kế toán bên bán) duyệt. Sale có chịu trực điện thoại để duyệt lúc xe sắp chạy không?
2. **Cổng tính theo ngày nào?** (lỗ 6) Đợt "trước giao" có hạn đúng ngày giao không, hay Sale đặt hạn tự do? Nếu tự do thì cổng nên so với ngày giao đã hẹn.
3. **Sự cố tại công trình báo ai trước?** (lỗ 3) Sale là PM nên muốn biết mọi sự cố. Đội lắp muốn báo điều phối trước để tự xử lý việc nhỏ (vỡ ốc, thiếu nẹp). Cần chốt: mọi sự cố báo Sale, hay chỉ sự cố ảnh hưởng ngày / tiền?
4. **Tên deal** (lỗ 15): Sale có hay đặt tên deal kèm SĐT / họ tên đầy đủ không? Nếu có, tiêu đề thẻ Lắp đặt phải tự sinh.
5. **Sale đổi ngày lấy hàng trực tiếp** (402): đội lắp đã xếp xe theo giờ cũ. Sale đổi được mà không hỏi điều phối; đội đi lắp không được báo (lỗ 4). Sale có chấp nhận đổi thành "đề nghị" khi thẻ đã tiếp nhận không?
6. **Nghiệm thu là của ai?** (lỗ 9) Đội báo xong + ảnh, điều phối nghiệm thu, hay Sale nghiệm thu với khách (vì gắn với đợt thu cuối)?

**Với vai xưởng**
1. **Ngày lấy hàng do ai quyết?** (lỗ 5) Đội lắp đang tự đổi được ngày lấy hàng. Xưởng cần ngày đó ổn định để xếp đóng gói. Đề xuất: đội / điều phối đổi thì xưởng phải được báo **và** đồng ý nếu sớm hơn ngày xưởng dự kiến xong.
2. **Ngày lấy hàng tự lùi theo ngày xưởng xong?** (câu 8 của vai xưởng) Đội lắp muốn **có cảnh báo** chứ không tự lùi, vì xe và người đã xếp.
3. **Ai gọi khách khi xưởng giao tận nơi?** (câu 9 của vai xưởng) Đội lắp đồng ý xưởng không thấy SĐT; nếu xưởng tự giao thì cần một thẻ Lắp đặt "chỉ giao" cho xưởng, không mở SĐT cho cả xưởng.
4. **Sự cố do lỗi hàng** (lỗ 3): sự cố "sai kích thước / trầy" phải quay về xưởng thành đơn làm lại. Hiện sự cố chỉ là một dòng phát sinh, không nối sang xưởng, không báo xưởng.
5. **Bản vẽ lắp** (lỗ 8): xưởng có sẵn bản vẽ / ảnh hàng thành phẩm; nên có một nút "chia sẻ cho đội lắp" thay vì đội tự tìm trong tệp.

## 2b. Sai lầm và tranh cãi (vòng 2: cố tình làm sai)

Làm bằng **PGlite** (cùng bộ người giả ở mục 0; thêm người 08 là quản trị công ty Bán, đứng thay kế toán vì **chưa có vai trò mẫu "Kế toán"**).
Chưa bấm trên giao diện (mục 2c). File tạm `zz_thu_lap2.test.sql` đã xoá. "Tin" = bảng `thong_bao` mới phát sinh trong ca đó.

| Ca | Làm gì sai | Hệ thống chặn / cảnh báo? | Sửa được không, đường nào | Ai được báo | Nhật ký ghi gì | Còn dấu vết sai? |
|---|---|---|---|---|---|---|
| 1a. Tới công trình **thiếu hàng** | Đội ghi phát sinh "Sự cố: Thiếu 2 cánh tủ trên", rồi **tự xoá** sự cố đó (muốn giấu) | Không chặn cả ghi lẫn xoá. Xoá không bắt lý do. | Có: `xoa_phat_sinh`, ai có quyền sửa thẻ (cả đội lắp) | **Không ai**: Sale, điều phối, xưởng đều 0 tin | `ban_ghi_phat_sinh INSERT` rồi `DELETE` chỉ với tên loại "Sự cố" | **Mất nội dung**: không còn "thiếu gì", ai xoá thì có, vì sao xoá thì không. Xưởng không biết để làm bù. |
| 1b. **Khách không có nhà** | Đội gửi "Đề nghị dời ngày lắp" +3 ngày, bên gây trễ = khách | Không cần chặn | Sale duyệt / từ chối trên trang Hạn | Sale (1 tin, đúng) | đề nghị lưu ở bảng riêng; duyệt thì nhật ký deal có lý do | Có: lý do + bên gây trễ = khách. **Đúng luật.** Nhưng ngày lấy hàng không tự dời, hàng có thể đã lên xe. |
| 2. **Lắp sai** (khoan nhầm mặt đá) | Đội muốn ghi phí 500k; điều phối ghi phát sinh có phí 500k | Đội bị chặn (cần quyền xem tiền) — đúng. Điều phối ghi được. | Xoá phát sinh (huỷ hoá đơn nếu chưa có khoản thu) | **Không ai**: Sale 0 tin, kế toán 0 tin | `chung_tu INSERT` + `ban_ghi_phat_sinh INSERT` | Hoá đơn **ở công ty Lắp**, gắn thẻ Lắp đặt, "chưa thu", **không gắn khách** → không ai biết thu của ai. Trên tiền dự án của Sale, dòng phát sinh và phí lắp **bị ẩn** (`bi_an: true`). Không có ô "bên chịu phí" (khách / xưởng / đội). Không tính vào cổng giao hàng. |
| 3. **Ghi đè cổng** khi khách chưa trả cọc | Điều phối ghi đè "Khách hứa chuyển khoản tối nay", rồi hối hận kéo thẻ lùi về cột đầu | Ghi đè: chỉ bắt lý do ≥ 10 ký tự. Kéo lùi: không chặn, không hỏi lý do. Vào lại cột cổng: **cổng chặn lại** (đúng, không có "vé" vĩnh viễn). | Kéo lùi được. Không có nút "huỷ ghi đè". | **Không ai**: Sale 0 tin, kế toán 0 tin | `ban_ghi UPDATE` có lý do "Ghi đè cổng giao hàng: …"; lần kéo lùi chỉ `UPDATE`, không lý do | Còn: dòng ghi đè có lý do. Nhưng **hàng có thể đã đi** trong lúc ghi đè; tiền chưa thu không ai theo. Kết hợp lỗ 1 (nhảy qua cột cổng) thì khỏi cần ghi đè. |
| 4a. **Đổi đội** làm trùng lịch | Điều phối đổi phụ trách thẻ sang người đã có lịch cùng ngày; thử đổi sang người công ty khác | Trùng lịch: **SQL không chặn**, chỉ bảng điều phối tô vàng **sau khi** lưu. Người công ty khác: chặn "Người phụ trách không thuộc công ty này". | Đổi lại phụ trách | Người được giao **không nhận tin "bạn được giao thẻ"** (chỉ nhận tin đổi ngày về sau) | `ban_ghi UPDATE`, không lý do | Chỉ còn trong nhật ký sửa thẻ. |
| 4b. **Kéo nhầm ngày** trên bảng điều phối rồi kéo lại | Ngày lấy hàng +15 → +3 → +15 | Không hỏi lại, không bắt lý do (chỉ cảnh báo khi ngày lấy hàng **sau** ngày lắp) | Kéo lại | Đội 2 tin, Sale 2 tin, xưởng 2 tin, **trong vài giây**, tin đầu sai | 2 dòng `ban_ghi UPDATE`, không lý do | Người nhận tin đầu có thể đã hành động (xưởng đẩy đóng gói lên +3). Không có tin "huỷ thay đổi vừa rồi". |
| 5. **Sale đổi đơn vị lắp** sau khi đội đã tiếp nhận | Sale đổi Lắp A → Lắp B | Chặn: "Đơn vị lắp đã tiếp nhận lệnh — nhờ điều phối" | **Ngõ cụt**: điều phối Lắp A gọi `doi_don_vi_lap` cũng bị chặn (cần quyền Bàn giao của deal). Không có nút "trả lệnh" / "huỷ tiếp nhận". Chỉ quản trị sửa tay. | — | — | — |
| 6. **Nghiệm thu nhầm** | Điều phối kéo thẻ sang cột cuối (kết thúc) rồi kéo về cột đầu | Không hỏi lại | Kéo về được, thẻ mở lại | Không ai | 2 dòng `ban_ghi UPDATE`, không lý do | Không còn dấu "đã từng nghiệm thu". **Chưa thử**: nếu cột cuối có "đồng bộ CRM" thì deal đã tự sang giai đoạn Khách; kéo thẻ về có kéo deal về không (nghi là không). |

**Ý chính:** hệ thống **chặn đúng chỗ quyền** (đội không ghi phí, không ghi đè, không đổi người sang công ty khác), nhưng **sửa sai thì im lặng**:
xoá sự cố, kéo lùi, mở lại nghiệm thu, đổi đội đều không bắt lý do và không báo ai. Chỗ đụng tiền (ghi đè cổng, phát sinh có phí) cũng không báo Sale / kế toán.

### Tranh cãi đã gửi (tin nhắn sang các phiên vai khác, chờ trả lời)
- **Sale:** ai giữ quyền mở cổng; ai trả phí lắp sai; ngõ cụt đổi đơn vị sau tiếp nhận ("trả lệnh" hay Sale đổi kèm lý do); đội tự xoá sự cố.
- **Xưởng:** sự cố thiếu / sai hàng có thành đơn làm lại không; ô "bên chịu phí"; kéo nhầm ngày lấy hàng gửi 2 tin không lý do.
- **Kế toán:** ghi đè cổng không báo kế toán (và chưa có vai "Kế toán" để báo); hoá đơn phát sinh ở công ty Lắp không gắn khách thì thu của ai.

### Trả lời từ vai kế toán (PGlite của phiên kế toán, em chưa tự chạy lại)
- Ghi đè cổng: Sale, kế toán, quản trị bên bán đều 0 tin; lý do chỉ ở nhật ký thẻ Lắp đặt mà kế toán **không mở được**. Kế toán muốn được báo, nếu được thì duyệt trước.
  → Đội lắp **chịu chờ duyệt** nếu: cổng hiện sớm trên bảng điều phối / lịch (lỗ 7) để xin từ hôm trước; có hạn trả lời (vd. trước giờ lấy hàng 2 tiếng);
  hết hạn không ai duyệt thì xe **không chạy** (tiền của bên bán, đội không gánh).
- **Lỗ mới (CHẶN, cách ly công ty):** Sale đổi đơn vị Lắp A → Lắp B (khi chưa tiếp nhận) thì Lắp B **thấy giá trị thẻ 1,5 tr do Lắp A đặt** — giá giữa bên bán
  và Lắp A lộ sang công ty khác. Mong: đổi đơn vị thì xoá giá trị thẻ về trống, Lắp B báo giá lại.
  **Đã tự chạy lại bằng PGlite:** giá trị thẻ 2.000.000 đặt khi ở Lắp A; Sale `doi_don_vi_lap` sang Lắp B → điều phối Lắp B đọc `chi_tiet_ban_ghi` thấy `"gia_tri": 2000000`
  (và `ds_ban_ghi` của Lắp B có số đó). Nguồn: `402_sale_dieu_khien_lap_dat.sql` đổi tại chỗ, không đụng `ban_ghi_nhay_cam`.
- **Lỗ mới (NÊN SỬA, tiền):** hoá đơn phát sinh 2 tr của Lắp A vẫn đứng tên Lắp A, nhưng Lắp A **không còn mở được thẻ** → không thu, không huỷ được.
  Mong: còn hoá đơn / phát sinh có phí chưa huỷ thì chặn đổi đơn vị; hoặc không đổi tại chỗ: kết thúc thẻ của Lắp A với lý do "chuyển đơn vị", lập thẻ mới cho Lắp B.

### Đã thống nhất với vai kế toán (ke-toan.md mục 7.3) — đề xuất, chưa ai có quyền duyệt
1. Quyền mở cổng ở **bên bán**: điều phối chỉ **xin mở**; Sale **hoặc** kế toán bên bán duyệt (ai bấm trước cũng được); mỗi lần mở báo cả hai và hiện trên sổ tiền của deal.
   Kèm hai điều kiện của đội lắp: nhãn "chưa qua cổng" hiện từ hôm trước; hết hạn duyệt thì xe không chạy.
2. Phí lắp sai trên thẻ Lắp đặt là khoản **Lắp A đòi bên bán** (phải trả của bên bán), không phải hoá đơn bán không gắn khách. Bên bán muốn tính lại cho khách thì Sale ghi
   phát sinh riêng trên deal. **[CHỜ ANH CHỐT]** vì đổi cách hạch toán.
3. Đổi đơn vị lắp: **không đổi tại chỗ** — kết thúc thẻ Lắp A (lý do "chuyển đơn vị", Lắp A giữ thẻ + hoá đơn), lập thẻ mới cho Lắp B (giá trị trống).
4. Kéo nhảy qua cột có cổng: **CHẶN** (trùng C1 ở `tranh-luan.md`).

### Tranh cãi với vai xưởng (bàn giao Lắp đặt)
- Trên dev, quản đốc "Thử Sản Xuất" (HST Nhôm Kính Phúc Đạt) bấm "Bàn giao Lắp đặt" thì danh sách đơn vị trống: "Chưa có công ty nào trong hệ sinh thái dùng module
  Lắp đặt – Vận chuyển". Khớp với tài khoản `lapdat@qlcv2.test`: cùng HST, không có module ldvc. Cần quản trị bật ldvc cho một công ty trong HST đó.
- Xưởng muốn "bàn giao xong là hết trách nhiệm hàng". Đội lắp **không đồng ý**: "Tiếp nhận" hiện chỉ là nhận **lệnh**, chưa có bước nhận **hàng**.
  Đề xuất bước **"Nhận hàng"** lúc lấy hàng: đối chiếu hạng mục (đã có trên thẻ) + ≥ 1 ảnh kiện; thiếu / trầy ghi ngay, trả xưởng. Trước bước đó là xưởng, sau là đội.
  (NÊN SỬA — thiếu bước này thì mọi sự cố "thiếu hàng" ở ca 1a không phân xử được.)
- Xưởng **bàn giao nhầm đơn vị**: theo mã, xưởng không tự sửa (`doi_don_vi_lap` cần quyền Bàn giao của deal = Sale), đơn vị nhận nhầm cũng không có nút trả.
  Đề xuất nút "Trả lệnh — không phải của chúng tôi" (trước tiếp nhận) → báo Sale + xưởng, Sale sửa theo cách đã thống nhất (kết thúc thẻ cũ, lập thẻ mới).

**Đã thống nhất với vai xưởng** (đề xuất, chưa ai có quyền duyệt):
1. Sự cố loại "thiếu / sai hàng" trên thẻ Lắp đặt **báo quản đốc + phụ trách thẻ SX kèm ảnh**; xưởng xác nhận rồi mới bấm "Tạo đơn làm lại" trên thẻ SX (không tự tạo).
   Rơi / vỡ do đội lắp thì đội chịu.
2. Ô **"bên chịu"** có 4 lựa chọn: khách / xưởng / đội lắp / Sale (đo sai). Bên bị ghi được báo và **phản bác** được. Phí chỉ vào công nợ khách khi bên chịu = khách.
   (Vai xưởng thấy trên dev: phát sinh "Sự cố xưởng" khi gia hạn vẫn tự ghi bên gây trễ = Khách.)
3. Đổi ngày lấy hàng đã có: **bắt lý do**; gộp các lần đổi trong vài phút thành một tin; trong vòng 1 ngày trước ngày lấy hàng phải là **đề nghị** cho xưởng duyệt.
4. **"Biên bản giao nhận"** lúc bốc xe, một bước chung: xưởng tick đủ hạng mục + ảnh, đội lắp đối chiếu và ký nhận trên cùng màn. Chưa ký thì thẻ Lắp đặt không sang cột
   vận chuyển. Ký rồi thì thiếu hàng ở công trình là đội chịu, trừ kiện đóng kín ghi "kiện nguyên". (Thay cho bước "Nhận hàng" một phía ở trên.)
   Vai xưởng thêm: bước này có **hạn 2 giờ sau giờ lấy hàng**; quá hạn không ghi thiếu / trầy thì coi như đủ. Đội lắp đồng ý nếu hệ thống **nhắc 30 phút trước hạn**
   và vẫn trừ kiện "kiện nguyên". Thiếu / trầy ghi ở bước này tự báo quản đốc + nút "Tạo đơn làm lại" trên thẻ SX.
5. Bàn giao nhầm đơn vị: **xưởng tự sửa được khi đơn vị đó chưa tiếp nhận** (có lý do, báo Sale + cả hai đơn vị lắp); đã tiếp nhận thì đơn vị bấm "Trả lệnh".
   Cả hai cách đều kết thúc thẻ cũ, lập thẻ mới. **Cần hỏi vai Sale**: điểm này đi ngược "Sale điều khiển mọi tiến trình từ deal" (pm-la-sale).

### Vai Sale trả lời (Sale cũng chưa bấm được thẻ Lắp đặt thật: dev không có công ty nào bật Lắp đặt)
Đồng ý với đội lắp, kế toán và xưởng ở cả 4 điểm:
1. Quyền mở cổng ở **bên bán** (Sale đề nghị / kế toán duyệt); tối thiểu mở cổng phải báo Sale + kế toán kèm lý do.
2. Ô "bên chịu phí": khách / xưởng / đội lắp / bên bán (Sale đo sai). Lỗi nội bộ **không tạo hoá đơn gắn khách**. Sale phải **thấy** dòng phát sinh (hiện bị ẩn) để trả lời khách.
3. Đổi đơn vị sau tiếp nhận: đội chủ động bấm **"Trả lệnh"** kèm lý do, rồi Sale đổi. Sale không đổi thẳng khi đội đã nhận (tránh giành việc).
4. Sự cố thiếu hàng **bắt buộc báo Sale**. Sự cố không xoá cứng, chỉ **"đóng" kèm cách xử lý**, giữ nội dung.

**Đã chốt (Sale đồng ý có điều kiện):** xưởng tự sửa bàn giao nhầm khi đơn vị **chưa tiếp nhận**, nếu: (a) bắt lý do; (b) báo Sale + hai đơn vị lắp + kế toán;
giá trị thẻ (phí VC-LĐ) **không đi theo**, đơn vị mới báo giá lại; (c) giữ nguyên ngày lắp / ngày lấy hàng Sale đã hẹn khách — xưởng muốn đổi ngày vẫn gửi đề nghị cho Sale;
(d) Sale đổi lại được nếu không đồng ý. Đã tiếp nhận: đội "Trả lệnh" rồi Sale đổi. → Hết điểm mở giữa ba vai; mọi mục trên vẫn là **[đề xuất]**, chờ anh Hùng duyệt.

Lập trường của đội lắp: (1) sự cố **không được xoá**, chỉ "đóng" kèm cách xử lý; (2) mọi phí lắp sai phải chọn **bên chịu**; phí do đội thì không tính cho khách;
(3) cần nút **"Trả lệnh"** cho điều phối (kèm lý do, báo Sale) để gỡ ngõ cụt ca 5; (4) ghi đè cổng nên là **đề nghị** gửi Sale / kế toán, đội không tự quyết tiền.

## 2c. Bấm thật trên giao diện

- Khung trình duyệt của phiên này đăng nhập được bằng tài khoản **`lapdat@qlcv2.test`** ("Thử Lắp Đặt", vai Đội lắp đặt) — **không phải quản trị**.
  Tài khoản này ở hệ sinh thái **Nhôm Kính Phúc Đạt**, 1 công ty, **không có CRM / Sản xuất / Lắp đặt – Vận chuyển** (lúc đầu 7 phần gồm "Sự kiện – Lịch lắp đặt",
  lần đăng nhập sau còn 4 phần: có người đang sửa cấu hình). `/modules/ldvc/dieu-phoi` báo "Công ty đang chọn chưa dùng module Lắp đặt – Vận chuyển".
  → **Không dựng được chuỗi `[THỬ-LAP]`**, không bấm được tình huống nào của brief. Đã đăng xuất theo yêu cầu người dùng; lần đăng nhập lại vẫn là tài khoản này.
- Thấy được một điểm: trang "Sự kiện – Lịch lắp đặt" hiện ô tiền "Giá trị đang theo" và "Đã chốt tháng này" (đang 0 đ) với tài khoản đội lắp. Nếu module đó chứa
  giá trị thẻ thì đội lắp thấy tiền. GHI CHÚ, cần kiểm khi có dữ liệu.
- Để bấm được: đăng nhập quản trị "Nội thất Mẫu", hoặc gắn `lapdat@qlcv2.test` vào một công ty có Lắp đặt – Vận chuyển **cùng hệ sinh thái** với bên bán và xưởng.

## 3. Thẻ `[THỬ-LAP]` đã tạo trên dev

**Không có.** Chưa đăng nhập được bằng tài khoản có phần Lắp đặt; không tạo tài khoản, thẻ hay dữ liệu nào trên dev. Không có gì phải dọn.

## 4. Việc còn lại khi bấm được trên dev
- Nhìn bằng mắt: bảng điều phối (kéo thả, ô trùng lịch, hộp Đổi), lịch lắp tuần (lắp nhiều ngày), chi tiết thẻ Lắp đặt (khối Lệnh lắp đặt, Xem SĐT, cổng).
- Màn điện thoại 375 px cho đội lắp: thẻ Lắp đặt, Xem SĐT, đính kèm ảnh, lỗ 10–11.
- Chuông thông báo và trang Hạn của điều phối: tin "Lệnh lắp đặt mới", "Ngày lấy hàng … đổi", nhắc chưa tiếp nhận (410) có tới đúng người, đúng lúc không.
- Chạy lại lỗ 1 trên Kanban thật: kéo thẻ từ cột đầu sang cột cuối khi deal chưa thu cọc.
