# Bài học từ 10 ca làm việc của 4 vai

Ngày 03/12/2026 · nhánh `viec/pkmax-bit`, commit `8972969`. Báo cáo cho người dùng (pkmax-bit).
Nguồn: `DANH-SACH.md`, `ca-1.md` … `ca-10.md` (cùng thư mục), `../bao-cao-tong-hop.md` mục 4, bốn nhánh sửa chưa gộp.
Phiên viết báo cáo này chỉ đọc và viết: không sửa mã, không migration, không chạm CSDL, không commit. Không tên / SĐT người thật (SĐT thử bỏ hết).

**Tóm tắt.** Trong 10 ca, chỉ ca 1 hoàn thành, và hoàn thành vì Sale làm thay ba vai khác. Năm ca kết thúc bằng cự lộn **chưa giải** hoặc bỏ dở. Các ca còn lại gỡ được, nhưng gỡ **ngoài hệ thống** (gọi điện, trí nhớ). Mười lỗ hệ thống lặp lại. Bốn nhánh sửa đang chờ gộp vá được khoảng một phần ba, gần hết là phần "chỉ siết". Phần còn lại là **thiếu hẳn chức năng** và phần lớn đụng quyền, tiền, dữ liệu giữa công ty.

**Giới hạn cần đọc trước:**
- Dev không có công ty nào bật Lắp đặt – Vận chuyển. Ca 6, 7, 8 và nửa lắp của ca 4, 5 chỉ có **PGlite + đọc mã**, chưa thấy trên giao diện.
- "Sale nghỉ việc" (ca 3) không giả lập được; Sale chỉ **ngừng thao tác**.
- **Ca 9 và ca 10 thiếu phần kế toán bấm thật**: tài khoản "Thử Kế Toán" mất đăng nhập, chưa đăng nhập lại. Mục 7 của hai ca chỉ có phần Sale dựng thật (deal #292, #293) và lời của xưởng (ca 9). Phần kế toán là PGlite + mã. Vai Nhân viên cũng không thấy deal của Sale, nên dù đăng nhập lại cũng bấm được rất ít.
- Nhiều bước "bấm thật" của Sale là **gọi đúng API mà nút giao diện gọi** (khung trình duyệt ngừng vẽ). Quyền là quyền thật; chữ và bố cục hộp thoại chưa nhìn.
- Tôi **không bấm, không chạy lại PGlite**. Tôi đọc lại mã cho các khẳng định chính (mục 6).

---

## 1. Bảng 10 ca

Cách xác nhận: **BẤM** = bấm giao diện dev · **API** = gọi API của giao diện, cùng token · **PGlite** = người giả trong Postgres tạm · **MÃ** = đọc mã.

| Ca | Tình huống | Kết cục dự kiến | Kết cục THẬT | Cách xác nhận |
|---|---|---|---|---|
| 1 | Đơn tủ bếp chuẩn, lead → thu đủ | Hoàn thành | **Hoàn thành về giấy tờ và tiền**, nhưng Sale ghi thu thay kế toán, không có chỗ ghi lắp / nghiệm thu, vào "Hoàn thành" trước ngày lắp | API (Sale), BẤM (xưởng); đội lắp, kế toán: không thử được |
| 2 | Khách huỷ sau khi cọc, xưởng làm nửa chừng | Thất bại | **Thất bại, chưa khép**: chỉ có đường xoá deal; thẻ Sản xuất vẫn chạy; hoàn cọc không ghi được; ba con số tiền lệch | API (Sale), BẤM (xưởng), MÃ + PGlite (kế toán) |
| 3 | Sale nghỉ đột ngột, 2 deal treo | Bỏ dở → có người nhận lại? | **Bỏ dở, không ai nhận lại** bằng quyền của họ; đề nghị đổi hạn treo | API + BẤM (xưởng); "nghỉ việc" chỉ giả định |
| 4 | Lắp xong khách chê màu; xưởng và Sale cãi | Cự lộn → giải | **Cự lộn CHƯA giải** (ai chịu 3 tr không ai chốt được) | BẤM (xưởng, Sale); PGlite + MÃ (lắp, kế toán) |
| 5 | Hai đơn tráo hàng khi bốc xe | Sửa sai dây chuyền | **Sửa được nhưng gần hết ngoài hệ thống** (gọi điện); bên chịu không ghi được | BẤM (xưởng, Sale); PGlite + MÃ (lắp) |
| 6 | Xe tới, khách không nhận vì chưa đủ tiền, cổng đã bị ghi đè | Thất bại giao hàng | **Thất bại, rồi gỡ nhờ khách tự trả cọc**; Sale và kế toán không biết cổng bị ghi đè | PGlite + MÃ (lắp); Sale, kế toán trả lời, chưa bấm |
| 7 | Lắp thiếu hạng mục → làm lại, dời lắp lần 2, khách đòi bồi thường | Cự lộn → giải | **Giải trên giấy, chưa giải thật** (hàng làm lại, nhưng ai chịu bị treo; thẻ Lắp đặt kết thúc sớm) | PGlite + MÃ (lắp); BẤM (xưởng); API (Sale) |
| 8 | Hai đơn cùng ngày lắp, một đội | Giải xung đột lịch | **Giải được bằng đổi đội**, để lại rác (đội cũ vẫn trong thẻ, đội mới không biết) | PGlite + chạy thư viện giao diện bằng node; chưa nhìn bảng |
| 9 | Khách nói đã chuyển cọc, kế toán không thấy; xưởng đã làm | Cự lộn tiền → giải | **Giải được nhưng ngoài hệ thống** (gọi điện, mở ngân hàng); không giữ được trạng thái "đang tranh cãi" | PGlite + MÃ; **Sale dựng thật #292 trên dev**; kế toán chưa bấm |
| 10 | Khách cọc rồi im lặng 30 ngày | Bỏ dở kéo dài | **Bỏ dở, đóng bằng tay**; sổ tiền không đóng đúng được (xoá cọc hoặc viết lại doanh thu) | PGlite + MÃ; **Sale dựng thật #293 trên dev**; kế toán chưa bấm |

Đếm: hoàn thành 1 (có điều kiện) · thất bại 2 (ca 2, 6) · bỏ dở 2 (ca 3, 10) · cự lộn chưa giải 2 (ca 4, 7) · giải được nhưng ngoài hệ thống 3 (ca 5, 8, 9).

## 2. Vì sao họ không tự giải quyết được

Loại: **chức năng** · **thông tin** · **quyền** · **thông báo** · **nơi ghi** · **người phân xử**.

| Ca | Điểm kẹt chính | Loại |
|---|---|---|
| 1 | Kế toán không ghi thu được (vai Nhân viên không thấy deal) nên Sale ghi thay, không ai đối soát. Đội lắp, nghiệm thu không có chỗ ghi. Nhảy cột qua cổng việc. Việc "Báo giá" đòi tệp Excel dù báo giá ngay trên thẻ | quyền · nơi ghi · chức năng |
| 2 | Không có "huỷ hợp đồng" cho deal đã thắng, chỉ có xoá; xoá thì Sale mất quyền xem, thẻ con không dừng; không có khoản thu âm / hoàn tiền; không có chỗ ghi "đã làm %", "vật tư đã mua" | chức năng · nơi ghi · thông báo |
| 3 | Không ai biết deal mồ côi; đồng nghiệp không thấy deal; đề nghị chỉ báo phụ trách nên treo; không có người dự phòng, không chuyển hàng loạt khi nghỉ; danh sách "Đổi phụ trách" không có vai | thông báo · quyền · chức năng · nơi ghi |
| 4 | Dòng hàng / màu không sang thẻ SX; bằng chứng (ảnh Zalo) ngoài hệ thống; "Lỗi NV · CRM" không báo Sale, không có chỗ phản bác; không có chỗ ghi 3 tr mà không đụng công nợ khách; không ai chốt "ai chịu" | thông tin · nơi ghi · **người phân xử** |
| 5 | Không tem / mã kiện, hạng mục hai đơn giống hệt; không biên bản giao nhận; sự cố không báo, đội tự xoá được; không có "chuyến xe"; bồi thường không có bên chịu | thông tin · chức năng · thông báo · nơi ghi |
| 6 | Ghi đè cổng không báo bên bán (quyền ở bên lắp); sự cố không báo; không có trạng thái "hàng chở về"; ngày lấy hàng không dời theo lần giao lại; phí chuyến hỏng nằm ở hoá đơn không ai nợ; không có sổ phải trả giữa công ty | thông báo · quyền · nơi ghi · chức năng |
| 7 | Sự cố không báo xưởng, không nối đơn làm lại; đội không thấy đơn làm lại; nghiệm thu không chặn khi còn đơn làm lại; một ô "ngày lắp" cho nhiều lần lắp; không có bên chịu; hoàn tiền không có đường | thông báo · thông tin · chức năng · nơi ghi |
| 8 | Sale hẹn khách không thấy lịch đội; trùng lịch không xét giờ; đổi đội không gỡ đội cũ, không báo đội mới; Sale từ chối dời thì không ai chốt thứ tự | thông tin · chức năng · thông báo · **người phân xử** |
| 9 | Không có nơi ghi "khách báo đã chuyển, chờ đối soát" (ghi thì mở cổng, không ghi thì mất dấu); không kiểm cọc lúc bàn giao; không có "tạm dừng chờ tiền"; xưởng tin mô tả deal "đã cọc"; không có sao kê; kế toán không báo được xưởng | nơi ghi · chức năng · thông tin · thông báo · quyền |
| 10 | Không thợ nào nhắc đợt thanh toán quá hạn; Tổng quan không thấy deal chưa bàn giao (đúng loại deal bỏ dở); không có "đóng deal bỏ dở"; huỷ hoá đơn bắt xoá cọc, sửa hoá đơn thì viết lại doanh thu; phát sinh "chờ khách đồng ý" vào công nợ ngay | thông báo · thông tin · chức năng |

## 3. Mười lỗ hệ thống lặp lại

| # | Lỗ hệ thống | Ca chứng minh | Biểu hiện |
|---|---|---|---|
| **H1** | **Không có người phân xử và không có chỗ ghi chung cho tranh cãi.** Không ô "bên gây ra / bên chịu", không trạng thái "đang tranh chấp", hai bên ghi hai nơi không đọc được của nhau | 4, 5, 6, 7, 9, 2 | Ai gõ trước thì "thắng"; số tiền chịu không có chỗ; phán quyết của người có quyền lớn hơn không lưu được |
| **H2** | **Không có "huỷ / tạm dừng / đóng deal bỏ dở" và không có quyết toán.** Deal đã thắng chỉ có đường xoá; không hoàn tiền; không ghi phần xưởng đã làm | 2, 9, 10, 6 | Thẻ con mồ côi, vật tư chờ mua, hoá đơn treo, ba số tiền lệch |
| **H3** | **Không có biên bản giao nhận, tem kiện, chuyến giao.** Hàng không gắn với đơn; không có "hàng chở về"; một ô ngày lắp cho nhiều lần giao | 5, 7, 4, 6, 8 | Không phân xử được thiếu / tráo / trầy; lịch sử lần lắp bị ghi đè |
| **H4** | **Không có người thay khi vắng, không leo thang.** Đề nghị chỉ báo một người; đồng nghiệp và kế toán không thấy deal; thẻ không có phụ trách thì không ai được báo | 3, 9, 10, 1, 2 | Đề nghị treo; tin về người nghỉ hoặc về Sale thay vì quản đốc |
| **H5** | **Kế toán thiếu vai, thiếu quyền, thiếu sổ.** Vai Nhân viên không thấy deal; không xác nhận khoản thu / sao kê; không hoàn tiền; hoá đơn âm không trừ hoá đơn gốc; không sổ phải trả giữa công ty | 1, 2, 3, 6, 7, 9, 10 | Sale ghi thay; "khách báo chuyển" mở cổng hoặc mất dấu; công nợ ngược dấu |
| **H6** | **Cổng và việc bắt buộc chỉ chặn người đi từng bước.** Nhảy cột qua mặt cổng việc; bàn giao không kiểm cọc; "Hoàn thành" không kiểm ngày lắp; nghiệm thu không kiểm đơn làm lại | 1, 2, 3, 7, 9 | Làm đúng bị phạt, nhảy cóc được thưởng |
| **H7** | **Thông báo sai người hoặc không có.** Sự cố, ghi đè cổng, giảm tiền, lùi cột, huỷ deal, đợt quá hạn đều không báo đúng người; thẻ Sản xuất cùng công ty nhận Sale làm phụ trách | 2, 3, 4, 5, 6, 7, 9, 10 | Xưởng, kế toán, Sale mỗi bên biết một nửa |
| **H8** | **Thông tin không đi hết chuỗi deal → xưởng → lắp.** Dòng hàng, màu, kích thước, ảnh mẫu không sang thẻ SX; mô tả không sang thẻ Lắp đặt; Sale hẹn khách không thấy lịch đội | 4, 5, 8, 1 | Lắp cánh kem trong khi lệnh ghi trắng; hai đơn "hạng mục chính 1 bộ" |
| **H9** | **Sửa sai mất dấu hoặc để lại rác.** Xoá khoản thu, xoá sự cố, bỏ tích, lùi cột, nghiệm thu rồi kéo về, đổi đội không gỡ đội cũ | 5, 6, 7, 8, 9, 10 | Biết "ai làm", không biết "làm gì / bao nhiêu / vì sao" |
| **H10** | **Tiền vô hình với deal chưa bàn giao xưởng.** Tổng quan, "Cần xử lý hôm nay", Hạn đều bỏ qua; không thợ nhắc đợt thanh toán | 10, 9, 2 | Đúng loại deal bỏ dở cần theo dõi nhất thì không ai thấy |

## 4. Đối chiếu với báo cáo tổng hợp và bốn nhánh sửa

Bốn nhánh (chưa gộp): `claude/sua-cong-tien-030cc2` (460–461), `claude/sua-sx-han-e43651` (465–468), `claude/sua-lap-dat-06951e` (470–471), `claude/sua-giao-dien-729a5e` (giao diện). Tôi đọc phần đầu migration và danh sách file của từng nhánh. **Không chạy test của các nhánh, không đọc hết thân hàm.** "Đã sửa" ở đây = nhánh có ghi và có file tương ứng, chưa kiểm hiệu quả.

### 4.1 Từng hàng của `bao-cao-tong-hop.md` mục 4

| # | Chức năng | Nhánh | Tình trạng |
|---|---|---|---|
| 1 | Cổng giao hàng (nhảy cột, hạn đợt) | 460 | **Đã sửa** C1 (trigger `chan_nhay_cong_giao`) và N1. **Chưa:** đợt không hạn (K1, nhánh ghi rõ để TRÌNH) |
| 2 | Ghi đè cổng báo Sale | 460 | **Đã sửa** (báo Sale + dòng thời gian). **Chưa:** báo kế toán (ca 6, 9); vai Nhân viên kế toán vẫn không thấy |
| 3 | Quyền mở cổng (xin / duyệt, hạn 2 giờ) | — | Chưa (TRÌNH) |
| 4 | Khoản thu | 461 | **Đã sửa** phần nhật ký giữ đủ dòng. **Chưa:** đảo bút, nhãn "chờ xác nhận", "khách báo chuyển" (ca 9) |
| 5 | Lịch thanh toán | 461 | **Đã sửa** nhật ký + cảnh báo tổng đợt, tô đỏ quá hạn (giao diện). **Chưa:** ai sửa đợt tới hạn |
| 6 | Hoá đơn giảm (âm) | 461 | **Đã sửa** thu không vượt deal; Công nợ cộng hoá đơn âm. **Chưa:** hoá đơn "Điều chỉnh" trỏ hoá đơn gốc; hoàn tiền (ca 2, 7) |
| 7 | Phát sinh chi phí / bên chịu | — | **Chưa** (H1) |
| 8 | Ô số tiền phát sinh | 460–461 | **Đã sửa** (`KhoiHanhTrinh.jsx`: ô `OSo`, báo lỗi tiếng Việt, K5) |
| 9 | Gia hạn theo phát sinh | 465 | **Đã sửa** (mỗi phát sinh một lần, bên gây trễ do người gia hạn chọn). **Chưa:** ô "bên gây ra" trên phát sinh |
| 10–11 | Mô tả deal, tiêu đề thẻ ở công ty khác | — | **Chưa** (TRÌNH). Ca 4, 9 lại cho thấy mô tả "khách đã cọc" làm xưởng tin sai |
| 12 | Đổi xưởng / đổi đơn vị lắp | — | **Chưa** (TRÌNH) |
| 13 | Huỷ deal sau bàn giao | 468 | **Đã sửa một phần**: thẻ **cùng công ty** khoá, báo quản lý khi chưa có phụ trách, yêu cầu mua "tạm dừng". **Chưa:** đường "Huỷ deal" cho deal đã thắng; thẻ **công ty khác** (nhánh ghi rõ TRÌNH); quyết toán, hoàn cọc |
| 14 | Ngày lắp so với ngày xưởng xong | 466 | **Đã sửa** phần báo đỏ ở xem trước (`som_hon_xuong`). **Chưa:** đề nghị bắt buộc |
| 15 | Ngày lấy hàng | 470 | **Đã sửa** (một lần Lưu, bắt lý do, báo cả đội, gộp tin). **Chưa:** trong 1 ngày trước thì là đề nghị |
| 16 | Xưởng gia hạn qua ngày lắp | 467 | **Đã sửa** phần báo Sale. **Chưa:** bắt thành đề nghị |
| 17 | Sự cố công trình | 471 | **Đã sửa** (mức, báo theo mức, **không xoá chỉ đóng**). **Chưa:** nối sang đơn làm lại, sang thẻ Sản xuất (ca 5, 7) |
| 18 | Biên bản giao nhận | — | **Chưa** (H3) |
| 19 | Phụ trách thẻ Sản xuất | 466 | **Đã sửa** (người mặc định cột đầu, không lấy Sale; báo quản đốc) |
| 20 | Hạn thẻ Sản xuất, ngày nghỉ | 466 | **Đã sửa** (hạn cột = ngày hoàn thiện; lùi Chủ nhật / lễ) |
| 21 | Trang Hạn / Dự án cho Sale, xưởng | — | Chưa (TRÌNH) |
| 22 | Sổ tiền của deal cho kế toán | — | Chưa (TRÌNH) |
| 23 | Thắng deal một lần bấm | giao diện | **Đã sửa** (`HopThangDeal.jsx`, hỏi lại; chỉ nhắc, máy chủ vẫn quyết). **Chưa:** chặn ở máy chủ; ca 1 cho thấy nhảy cột vẫn qua việc bắt buộc |
| 24–27 | Thùng rác, chỗ tranh cãi chung, tên dự án, hạn chốt khách | — | Chưa (TRÌNH) |
| 28 | Giao diện thuần | giao diện + 470–471 | **Đã sửa một phần**: hộp lý do chung, chữ theo vai; điều phối trên điện thoại (nhánh 470–471) |
| 29 | Lãi gộp khi thiếu giá đặt xưởng | — | Chưa rõ (nhánh giao diện không liệt kê) |

### 4.2 Lỗ mới của vòng ca, không có trong báo cáo tổng hợp, chưa nhánh nào sửa

- **Xoá deal không kiểm hoá đơn / khoản thu** (ca 2): `xoa_the` chỉ kiểm quyền và lý do, trong khi `chuyen_cong_ty_the` cùng file chặn thẻ có chứng từ. (Kế toán ghi là S8.)
- **Bàn giao Sản xuất không kiểm cọc** (ca 2, 3, 9): `tao_the_san_xuat` không đọc đợt / khoản thu.
- **Cổng việc và nhảy cột cho Sản xuất / CRM** (ca 1, 7 xưởng): `chuyen_buoc` chỉ kiểm việc chặn của cột **đang đứng**, không kiểm các cột bị bỏ qua. Nhánh 460 chỉ chặn nhảy qua **cổng giao hàng**, không phải việc chặn.
- **Nghiệm thu không chặn khi còn đơn làm lại / sự cố mở** (ca 7).
- **Không nhắc đợt thanh toán quá hạn**, **Tổng quan bỏ deal chưa bàn giao** (ca 10).
- **Sửa hoá đơn hạ tổng xuống bằng số đã thu** = viết lại doanh thu (ca 10).
- **Phát sinh "chờ khách đồng ý" vào công nợ ngay** (ca 10).
- **Trùng lịch không xét giờ lắp**; điều phối không đặt giờ lắp; Sale không thấy lịch đội (ca 8).
- **Đổi đội không gỡ đội cũ, không báo đội mới** (ca 8).
- **Đơn làm lại mang ngày lắp cũ, không chọn hạng mục** (ca 4, 7).
- **Không có nơi ghi "khách báo đã chuyển, chờ đối soát"** (ca 9).
- **Không có người dự phòng, không chuyển hàng loạt khi nghỉ** (ca 3).

## 5. Đề xuất chức năng, xếp ưu tiên

Mọi thoả thuận giữa vai là **[đề xuất]**, không phải luật đã duyệt. "TRÌNH ANH HÙNG" = quyền, tiền, cách ghi sổ, dữ liệu giữa công ty, người phân xử (CLAUDE.md 2.5, 2.7, 2.8).

### 5.1 Làm được ngay (siết, báo, cảnh báo; không đổi ai thấy gì)

| Ưu tiên | Chức năng | Gốc | Sửa |
|---|---|---|---|
| 1 | Chặn xoá deal khi còn hoá đơn / khoản thu / thẻ con đang mở; gợi ý "huỷ" thay vì xoá | ca 2 | MG |
| 2 | Bàn giao Sản xuất: nếu đợt Cọc tới hạn chưa có khoản thu, hiện cảnh báo đỏ + bắt lý do, báo kế toán (mềm, không chặn) | ca 2, 3, 9 | MG+GD |
| 3 | Nhảy cột phải qua cùng cổng việc như đi từng cột (kiểm mọi cột bị bỏ qua); `chuyen_buoc` thuộc 5 hàm: cổng 2.3 | ca 1, 7 | MG |
| 4 | Thợ chạy nền nhắc **đợt thanh toán quá hạn** (Sale; quá N ngày thì kế toán), tin chỉ ghi tên deal + tên đợt, không số tiền; Tổng quan / Công nợ / Hạn tính **mọi deal có hoá đơn** | ca 10 | MG |
| 5 | Nghiệm thu thẻ Lắp đặt: cảnh báo / chặn khi còn đơn làm lại hoặc sự cố mở; thẻ Lắp đặt hiện "đơn làm lại đang chờ" | ca 7 | MG+GD |
| 6 | Lùi cột / mở lại thẻ đã kết thúc: bắt lý do, báo Sale + điều phối | ca 5, 6 | MG+GD |
| 7 | Đổi đội lắp: gỡ người tham gia cũ, thêm người mới, báo cả hai | ca 8 | MG |
| 8 | Xem trước đặt ngày lắp hiện "Đội X đã có N đơn ngày này" (chỉ số, không tên khách khác); trùng lịch xét buổi sáng / chiều; điều phối đặt được giờ lắp | ca 8 | MG+GD |
| 9 | Kéo thẻ "Lắp" sang ngày khác trên bảng → mở thẳng hộp đề nghị dời ngày lắp | ca 8 | GD |
| 10 | Đề nghị đổi hạn chờ quá N giờ thì báo trưởng nhóm; danh sách "Đổi phụ trách" hiện vai / phòng; màn "deal không người giữ" cho quản trị | ca 3 | MG+GD |
| 11 | Sự cố loại "thiếu / sai hàng" nối sang thẻ Sản xuất và tạo sẵn đơn làm lại (nhánh 471 đã báo; thêm nối) | ca 5, 7 | MG+GD |
| 12 | Hạn ghi thiếu / trầy, nút "Giao không thành" (hàng về đâu, xoá ngày lấy cũ, đếm lần giao) | ca 6 | MG+GD |
| 13 | Việc "Báo giá" tự xong khi trên thẻ có báo giá đã gửi / chấp nhận; minh chứng không chỉ kiểm đuôi tệp | ca 1 | MG+GD |
| 14 | Đơn làm lại mang hạng mục chọn được, hạn và ngày lắp lần 2 riêng; dòng hàng deal sang Hạng mục thẻ SX (không giá); trường "màu / mã vật liệu" | ca 4, 5 | MG+GD |
| 15 | Phát sinh có phí "chờ khách đồng ý": chưa lập hoá đơn, chưa vào công nợ | ca 10 | MG+GD |
| 16 | `sua_chung_tu` không cho hạ tổng hoá đơn đã có khoản thu nếu thiếu lý do, và báo kế toán | ca 10 | MG |
| 17 | Mẫu tin "dời lịch" cho Sale; ghi lần đã báo khách | ca 5 | GD |

### 5.2 TRÌNH ANH HÙNG

| Ưu tiên | Chức năng | Vì sao phải trình | Ca |
|---|---|---|---|
| A | **Người phân xử "ai chịu" + ô "bên gây ra / bên chịu"** (khách / xưởng / đội lắp / bên bán-Sale đo sai), trạng thái "đang tranh chấp", chỗ ghi chung hai công ty cùng thấy [đề xuất của bốn vai] | Quyền + tiền + dữ liệu giữa công ty; anh phải chọn **ai** phân xử (giám đốc công ty bán?) | 4, 5, 6, 7, 9 |
| B | **Huỷ hợp đồng cho deal đã thắng + quyết toán huỷ** (đã làm %, vật tư đã mua, giữ lại, hoàn lại, người duyệt) và đường **hoàn tiền** | Tiền, cách ghi sổ, thẻ ở công ty khác | 2, 7, 10 |
| C | **Biên bản giao nhận lúc bốc xe + tem kiện**; hạn ghi thiếu 2 giờ [đề xuất xưởng + đội lắp]; thẻ Lắp đặt không sang vận chuyển khi chưa ký | Gán trách nhiệm hàng giữa hai công ty | 5, 7 |
| D | **Vai Kế toán**: xem tiền + chốt toàn công ty, không sửa thẻ; khoản thu hai trạng thái "khách báo" / "đã xác nhận" (không tính vào cổng khi chưa xác nhận); Sale ghi, kế toán đảo bút, không xoá [đề xuất] | Quyền + tiền | 1, 3, 9, 10 |
| E | **Chủ quyền mở cổng giao hàng**: điều phối xin, bên bán duyệt, hạn 2 giờ trước giờ lấy hàng, hết hạn thì xe không chạy; **chưa thống nhất ai bấm** (Sale / kế toán / ai trước) | Đổi quyền giữa công ty | 6 |
| F | **Chi phí / phát sinh trên thẻ xưởng và lắp là chi phí nội bộ**, không sinh hoá đơn bán; sổ phải trả giữa các công ty; bên bán chỉ thấy số xưởng đòi | Cách ghi sổ + ai thấy số | 4, 5, 6, 7 |
| G | **Người dự phòng và chuyển hàng loạt khi Sale nghỉ**; deal chưa bàn giao thấy được bởi trưởng nhóm | Người + quyền | 3 |
| H | **Cọc tới hạn chưa có thì chặn bàn giao Sản xuất** (có ngoại lệ có người duyệt); "Tạm dừng chờ tiền" báo xưởng; dòng "Cọc: đã xác nhận / chưa" (không số) trên thẻ Sản xuất | Mở thêm cổng tiền; xưởng thấy trạng thái cọc | 2, 9 |
| I | **Đổi đơn vị / đổi xưởng không đổi tại chỗ** (kết thúc thẻ cũ, lập thẻ mới giá trống); xưởng tự sửa bàn giao nhầm (4 điều kiện); đội lắp "Trả lệnh" | Ngược "PM là Sale"; giá lộ sang công ty khác | 5, 6, 8 (liên quan `bao-cao-tong-hop` K6) |
| J | **"Đóng deal bỏ dở"** cho kế toán (giữ cọc, phần còn lại "khách bỏ, không thu", người duyệt khác người đề nghị) và ngưỡng nhắc nợ | Xoá nợ + luật tiền | 10 |
| K | **Hoá đơn Điều chỉnh trỏ hoá đơn gốc** (phương án b) | Cách ghi sổ | 2, 7 |
| L | **Thẻ ở công ty khác**: khoá / dừng mua vật tư khi deal huỷ; tên viết tắt dự án cho xưởng và đội lắp | Dữ liệu và thẻ giữa công ty | 2, 8 |

## 6. Kiểm lại trong mã

| Khẳng định trong ca | Kết quả | Chỗ xem |
|---|---|---|
| `xoa_the` không kiểm hoá đơn / khoản thu (ca 2) | **XÁC NHẬN**: chỉ kiểm quyền Chốt và lý do; `chuyen_cong_ty_the` cùng file có `exists (… chung_tu …)` (dòng 128) | `database/244_thao_tac_the.sql` |
| Bàn giao Sản xuất không kiểm cọc (ca 2, 3, 9) | **XÁC NHẬN**: `293` không có `dot_tt` / `khoan_thu` | `293_thanh_vien_du_an_sx.sql` |
| `chuyen_buoc` chỉ kiểm việc chặn của cột đang đứng (ca 1, 7) | **XÁC NHẬN**: điều kiện `coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan` với `cu` = cột hiện tại | `269_gop_ham_048.sql` dòng 38–44 |
| Nghiệm thu không chặn khi còn đơn làm lại (ca 7) | **XÁC NHẬN**: `chuyen_buoc` không nhắc `sx_con` / đơn con | `269`, `274_lenh_san_xuat_con.sql` |
| Thợ nhắc không đọc đợt thanh toán (ca 10) | **XÁC NHẬN** cho `410`, `417` (0 chỗ đọc `dot_tt` / `khoan_thu`); `248` chưa đọc lại | `410_pm_nhac_nhac_nho.sql`, `417_han_chot_khach.sql` |
| Trùng lịch không xét giờ lắp (ca 8) | **XÁC NHẬN**: `trungLich` đếm `lap >= 2`; giờ chỉ xét cho thẻ **lấy hàng** | `frontend/src/lib/dieuPhoiLap.js` dòng 7–16 |
| Hoá đơn gốc không trừ phần giảm; thu theo một hoá đơn (ca 2, 7) | **XÁC NHẬN** ở bản hiện tại (`086` dòng 250); nhánh 461 sửa | `086_chung_tu_ban_hang.sql`, `461_khoan_thu_dau_vet.sql` |
| Xoá khoản thu: nhật ký không giữ số (ca 9, 10) | **XÁC NHẬN** ở bản hiện tại; nhánh 461 giữ `truoc` | `086` `xoa_khoan_thu`, `461` |
| "Gửi thông báo bỏ qua người đã nghỉ" (ca 3, theo phiên xưởng) | **SAI ở hàm**: `gui_thong_bao` chỉ bỏ khi `p_nv is null`, vẫn ghi thông báo cho người đã nghỉ. Hậu quả giữ nguyên (không ai đọc), nhưng lý do là **không có người đọc**, không phải bị bỏ | `023_chay_luong.sql` dòng 59–70 |
| Tin "tạm dừng lệnh" chỉ đi tới `phu_trach_id` (ca 2, 4, 9) | **XÁC NHẬN**: vòng gửi có `x.phu_trach_id is not null` | `298_lap_dat_dot_0.sql` dòng 258–270 |
| Ghi đè cổng không báo ai (ca 6) | **XÁC NHẬN** ở bản hiện tại; nhánh 460 thêm báo Sale | `275_quyen_erp.sql`, `460` |
| Sự cố ghi được, xoá được, không báo (ca 5, 6, 7) | **XÁC NHẬN** ở bản hiện tại (`ghi_phat_sinh`, `xoa_phat_sinh` không gọi `gui_thong_bao`); nhánh 471 sửa | `130`, `425`, `471` |
| Các điểm giao diện (minh chứng chỉ kiểm đuôi, "Hoàn thành" trước ngày lắp, kế toán Nhân viên 0 deal, tải tệp, bình luận không tới quản đốc) | **Chưa đọc lại mã**: giữ theo biên bản ca (API / BẤM của vai) | — |

Một chỗ báo cáo trước cần sửa: ca 4 cho biết ô "khối gây lỗi" **có** ở "Phân công phát sinh" (nguồn "Lỗi NV"), nên câu "không có ô bên gây lỗi" trong báo cáo cũ chưa đúng. Ô có nhưng không gắn tiền, không báo, không có chỗ phản bác.

## 7. Bài học chung

1. Hệ thống **chặn đúng chỗ quyền** nhưng **im lặng khi sửa sai**: không báo, không lý do, không giữ dấu.
2. **Mọi ca dính tiền đều kẹt ở kế toán**: không vai, không sổ, không xác nhận. Đây là lỗ lớn nhất chưa có nhánh nào chạm tới.
3. **Tranh cãi giữa hai công ty không có nơi ghi chung.** Mọi ca cự lộn kết thúc ở "người có quyền lớn hơn phân xử miệng".
4. Nhánh sửa hiện tại làm đúng phần **siết và báo**. Phần còn lại cần anh Hùng chọn **người** (ai phân xử, ai duyệt mở cổng, ai thay khi nghỉ) và **cách ghi sổ** (chi phí hay doanh thu, hoá đơn điều chỉnh, hoàn tiền).
5. Chưa kiểm chứng trên giao diện: Lắp đặt – Vận chuyển, thẻ ở công ty khác, góc nhìn kế toán xem deal của người khác, Sale nghỉ thật.
