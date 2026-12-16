# Danh mục chức năng đã gộp (vòng tranh luận 5, bước 3)

Ngày 04/12/2026 · nhánh `viec/pkmax-bit` commit `f624363`. Phiên chốt chỉ đọc và viết: không code, không migration, không commit, không tạo dữ liệu dev. Không tên / SĐT người thật.
Nguồn: `HUONG-DAN.md`; bốn file vai cùng thư mục (`sale.md` S-01…S-22, `xuong.md` X-01…X-21, `doi-lap.md` L-01…L-15, `ke-toan.md` K-01…K-22, mỗi file có mục Phản biện); `../ca/bai-hoc.md`, `bai-hoc-2.md`; `../../phieu-trinh-anh-hung.md`.
Mọi thoả thuận giữa vai là **[đề xuất]**, không phải luật đã duyệt.

**Tóm tắt.** 80 chức năng bốn vai đề xuất (S 22, X 21, L 15, K 22) gộp thành **38 chức năng C-01…C-38**. Bốn vai đã hết giằng co: người phân xử "ai chịu tiền" và người duyệt mở cổng đều đã thống nhất. Phiếu trình anh Hùng còn **lệch hai chỗ** với thoả thuận (mục 3.2) và **thiếu sáu câu** (mục 3.3).

**Cách tôi kiểm "đã có / đang làm":**
- **Có**: đã đọc tên file và đầu migration trên `viec/pkmax-bit`: 460, 461, 465–468, 470, 471, 475, 476, 477 (đều có trong `database/`). Hiệu quả từng bản sửa: xem `../ca/bai-hoc-2.md` mục 2; tôi không chạy lại test.
- **Đang**: bốn thư mục làm việc `not-tien` (480–483), `not-crm` (485–489), `not-sx` (490–493), `not-lap-dat` (495–497) **chưa commit** (cùng gốc `f624363`); tôi chỉ đọc mấy dòng đầu mỗi migration, **chưa đọc thân hàm, chưa chạy test**. Chưa thấy file 484, 494, 498, 499.
- **Chưa**: không thấy bảng / cột / hàm tương ứng trong `database/` (đã grep: không có `phu_luc`, bản hiệu lực, cột xác nhận trên `khoan_thu`, `ben_chiu`, `tranh_chap`, biên bản giao nhận, bảo hành; vai mẫu "Kế toán" chưa có, chỉ có giá trị `ke_toan` trong ràng buộc `phan_he` ở `276_phan_he_vai_tro.sql`).

Nhãn "làm được ngay" = chỉ siết, báo, cảnh báo, sửa lỗi, không đổi ai thấy gì / ai quyết gì giữa công ty. **TRÌNH ANH HÙNG** = tiền, cách ghi sổ, quyền, dữ liệu giữa công ty, người phân xử, giá cho khách (CLAUDE.md 2.5, 2.7, 2.8).

---

## 1. Danh mục C-01…C-38

Cột "Mã gốc": S / X / L / K theo file từng vai. "Sửa": MG = cần migration, GD = chỉ giao diện.

### 1.1 Tiền và sổ

| Mã | Chức năng | Làm gì · ai dùng | Mã gốc | Ca | Trạng thái | Nhóm |
|---|---|---|---|---|---|---|
| C-01 | **Vai mẫu Kế toán** | Gán vai cho một người: thấy hoá đơn, khoản thu, công nợ, đợt của **mọi deal trong công ty**; ghi / xác nhận / đảo thu; không sửa thẻ, không đổi cột; mỗi lần xem có nhật ký. Kế toán dùng; Sale thôi "ghi thay" | K-01 | 1, 2, 3, 9, 10 | **Chưa** | **TRÌNH** (quyền; phiếu 2.3) |
| C-02 | **Sổ tiền của deal** | Một tab cho người có quyền xem tiền: lập / sửa / huỷ hoá đơn, ghi / xoá / đảo thu, sửa và dời đợt, ghi đè cổng, phát sinh có phí / giảm; người, giờ, lý do, trước / sau. Kế toán, giám đốc | K-02 | 3, 6, 9, 19, 29 | **Một phần**: 460 ghi dòng ghi đè lên deal, 461 ghi nhật ký thu / đợt, nhưng nhật ký chỉ người có `nhat_ky.xem` đọc được | **TRÌNH** (ai đọc nhật ký tiền) |
| C-03 | **Khoản thu hai trạng thái** "khách báo" / "đã xác nhận" | Sale ghi "khách báo đã chuyển" kèm ảnh UNC: hiện trên deal, **không tính vào cổng**. Kế toán đối chiếu rồi bấm "Xác nhận" trong **1 ngày làm việc** (quá hạn báo giám đốc). Sale thấy trạng thái | K-03, X-20 (phần xác nhận) | 9, 1, 6, 19 | **Chưa** (`khoan_thu` không có cột trạng thái) | **TRÌNH** (cách ghi sổ; phiếu 2.2) |
| C-04 | **Đảo bút thay xoá** | Khoản thu sai thì ghi bút âm có lý do, trỏ dòng gốc; chỉ kế toán / giám đốc đảo; Sale có nút "Đề nghị đảo"; bỏ nút Xoá | K-04 | 3, 9, 10 | **Một phần**: 461 nhật ký giữ đủ dòng bị xoá; **vẫn xoá cứng**, Sale vẫn xoá được | **TRÌNH** (luật "không xoá cứng tiền"; phiếu 2.2) |
| C-05 | **Chuyển khoản thu sang hoá đơn khác** | Khi đổi bản hợp đồng hoặc ghi nhầm deal: **Sale đề nghị, kế toán bấm**, giữ ngày / số / hình thức, nhật ký, báo hai bên | K-05, S-01 (phần chuyển thu) | 11, 29, 1a | **Chưa** | **TRÌNH** (cách ghi sổ) |
| C-06 | **Chi / hoàn tiền / đền khách** | "Hoàn cọc", "đền khách" là **khoản chi**: Sale đề nghị, giám đốc duyệt (khác người đề nghị), kế toán ghi. Không qua phát sinh có phí trên thẻ Lắp đặt | K-06, S-06 (hoàn), L-12 (đền) | 2, 7, 17, 24, 26 | **Chưa** (giảm bị chặn khi đã thu đủ; không có thu âm) | **TRÌNH** (tiền, người duyệt) |
| C-07 | **Hoá đơn "Điều chỉnh" + Công nợ theo deal + cảnh báo trùng tiền** | Hoá đơn giảm có trạng thái "Điều chỉnh", trỏ hoá đơn gốc; Công nợ một dòng mỗi deal; cảnh báo thu giống hệt, phát sinh trùng, deal có hơn một hoá đơn chưa huỷ, tổng đợt ≠ hoá đơn | K-07, K-19, S-07 (phần trừ hoá đơn) | 17, 2, 7, 11, 13, 27, 28 | **Một phần**: 461 thu không vượt deal, Công nợ cộng hoá đơn âm; cảnh báo tổng đợt có (`lechTongDot`). **Chưa**: trỏ gốc, gộp theo deal, cảnh báo trùng | Gộp theo deal + cảnh báo: **làm được ngay** (GD+MG). Trỏ gốc: **TRÌNH** |
| C-08 | **Bản hiệu lực, phụ lục, phương án** | Chốt một bản báo giá làm hiệu lực, bản khác "thay thế"; ký lại = phụ lục, giữ bản cũ; hoá đơn có thu không sửa đè (điều chỉnh hoặc C-05); đợt đi theo bản hiệu lực; một báo giá có nhiều **phương án**; giá trị deal = bản hiệu lực ± phát sinh đã đồng ý. Sale, kế toán | S-01, S-02, S-03, S-22, K-08 | 11, 12, 13, 29, 30 | **Chưa** (có phiên bản v1/v2/v3, chưa có "hiệu lực"; `chuyen_chung_tu` chỉ đặt `chap_nhan` cho bản vừa chuyển). Phần siết: **đang** 488, 489 | **TRÌNH** (cách ghi sổ, dữ liệu sang xưởng; phiếu 2.6) |
| C-09 | **Hạng mục thẻ Sản xuất theo bản hiệu lực** | Thẻ SX đọc hạng mục của đơn / hoá đơn đang hiệu lực; đổi sau bàn giao: gạch dòng bỏ, đánh dấu dòng mới, báo quản đốc; xưởng bấm "Đã nhận" trong **1 ngày làm việc** | X-03, S-04 | 29, 13, 20, 4 | **Đang**: 490 (hạng mục theo hoá đơn). **Chưa**: xác nhận của xưởng, phụ lục | Phần đọc đơn mới nhất: **làm được ngay**. Phần "bản hiệu lực": **TRÌNH** (C-08) |
| C-10 | **Hoá đơn: người mua riêng, tách hoá đơn, số hoá đơn điện tử** | Từ một đơn lập nhiều hoá đơn theo dòng; mỗi hoá đơn có tên / MST / địa chỉ; thuế đúng từng dòng; ô số hoá đơn điện tử. Kế toán lập, Sale ghi người mua lúc chốt | K-09, S-17 | 18 | **Chưa** (`chuyen_chung_tu`: "đã có hoá đơn"; người mua lấy theo khách deal) | **TRÌNH** (thuế; phiếu 2.8, Q-KT7) |
| C-11 | **Nhắc tiền, tuổi nợ, Tổng quan / Hạn tính mọi deal có hoá đơn** | Thợ chạy nền nhắc đợt quá hạn: Sale trước, quá N ngày báo kế toán; tin không số tiền; Công nợ có cột "quá hạn bao nhiêu ngày"; Tổng quan không chỉ deal đã bàn giao | K-10, S-21 | 10, 19, 9 | **Đang**: 482 (nhắc Sale, Tổng quan + Hạn mọi deal có hoá đơn). **Chưa**: báo kế toán sau N ngày, tuổi nợ | Nhắc: **làm được ngay**. Ngưỡng N: **TRÌNH** (Q-KT4) |
| C-12 | **Cổng tiền không bị qua mặt** | Cổng không nhảy cột; ghi đè báo Sale **và kế toán**; **dời hạn đợt đã tới hạn = ghi đè** (lý do, báo kế toán); bàn giao Sản xuất khi cọc tới hạn chưa có thu "đã xác nhận": cảnh báo đỏ + lý do + báo kế toán + nhãn "Chưa xác nhận cọc", hạn thẻ SX lùi theo số ngày chờ | K-11 (a–c), S-16, X-20 (nhãn), K-12 (nhãn) | 1, 2, 3, 6, 9, 19 | **Có một phần**: 460 (không nhảy cột, hạn đợt so ngày giao, ghi đè báo Sale). **Đang**: 490 (cọc chưa thu bắt lý do, không chặn). **Chưa**: báo kế toán, dời hạn = ghi đè, nhãn | Cảnh báo + lý do + báo: **làm được ngay**. Chặn cứng bàn giao và ngoại lệ khi chưa xác nhận cọc: **TRÌNH** (phiếu 2.9) |
| C-13 | **Xin mở cổng + người duyệt** | Điều phối bấm "Xin mở cổng" (lý do); **kế toán bên bán duyệt trước; Sale chỉ duyệt khi kế toán vắng, có lý do**; tin gửi cả hai; hạn **2 giờ trước giờ lấy hàng**, hết hạn thì xe không chạy; "khách báo + ảnh UNC" làm căn cứ, tính là ghi đè, kế toán xác nhận sau 1 ngày làm việc; nhãn **"Chưa qua cổng"** trên bảng điều phối và lịch | L-04, K-11 (d) | 6, 19 | **Chưa**. Nhãn: chưa (`tra_lap_dat` không trả cờ cổng) | Nhãn: **làm được ngay**. Xin – duyệt, người trực ngoài giờ: **TRÌNH** (phiếu 3.2) |
| C-14 | **Tạm dừng lệnh** (chờ cọc, khách hoãn, bớt, huỷ) | Sale / kế toán bấm "Tạm dừng" kèm lý do; thẻ SX và thẻ Lắp đặt hiện dải đỏ, **Kanban có nhãn "Dừng"**, không chuyển cột tới, không tạo yêu cầu vật tư; yêu cầu chờ mua thành "tạm dừng"; báo quản đốc + phụ trách + điều phối. "Chờ cọc" chỉ gỡ khi kế toán xác nhận hoặc có duyệt ngoại lệ; lý do "khách" chỉ Sale / quản lý bán bấm "Chạy lại"; dừng quá 7 ngày nhắc Sale | X-05, K-12 | 2, 9, 13 | **Một phần**: 468 khoá khi deal xoá / huỷ, thẻ **cùng công ty**. **Chưa**: lý do khác, thẻ công ty khác, nhãn Kanban | Cùng công ty: **làm được ngay**. Thẻ công ty khác: **TRÌNH** (phiếu 1.5) |
| C-15 | **Huỷ hợp đồng, quyết toán, phần đã làm, chặn xoá deal có tiền** | Nút "Huỷ hợp đồng" cho deal đã thắng (lý do). Quản đốc ghi "phần đã làm" (công đoạn, vật tư, công, chi phí ước) trong **2 ngày làm việc** kể từ lúc tin tới quản đốc, nhắc trước 4 giờ, quá hạn tính 0; bên bán nhận / phản bác trong 48 giờ (quá hạn lên người phân xử). Sale đề nghị giữ / hoàn, giám đốc duyệt, kế toán ghi; "khách bỏ, không thu" cho deal bỏ dở. Không xoá deal có hoá đơn / thu / thẻ con | S-06, K-13, X-06 | 2, 10, 13, 20, 9 | **Đang**: 480 (chặn xoá deal còn tiền / thẻ con). **Chưa**: nút huỷ, quyết toán, phần đã làm | Chặn xoá: **làm được ngay**. Phần còn lại: **TRÌNH** (phiếu 2.7) |
| C-16 | **Sổ chi, đối tác, loại chi phí, lãi gộp thật** | Khoản chi / phải trả theo đối tác (xưởng = giá đặt xưởng trọn gói, đội lắp, NCC, nhà xe); loại: vật tư, công, vận chuyển, lắp, cẩu, gửi xe, hoa hồng. Phát sinh trên thẻ SX / Lắp đặt thành **dòng phải trả của bên bán**, không sinh hoá đơn bán. Đối tác thấy **trạng thái** khoản đòi của mình, bên bán thấy tổng theo nguồn, không dòng chi tiết. Giá đặt xưởng hai bên chốt lúc bàn giao. Lãi gộp: giá đặt xưởng **hoặc** giá vốn (một trong hai); thiếu thì không hiện số | K-14, K-16, X-13, L-12, S-19 | 4, 5, 6, 7, 16, 17, 20–24, 26–28 | **Chưa** (`tien_du_an`: nguồn `dat_xuong` luôn trống, không đọc `gia_von`) | Không hiện số khi thiếu giá vốn: **làm được ngay**. Phần còn lại: **TRÌNH** (tiền giữa công ty, thuế hoa hồng; phiếu 2.4, 2.5) |
| C-17 | **Bên gây ra, bên chịu, tranh chấp, người phân xử** | Một ô dùng chung cho phát sinh, sự cố, gia hạn, dời ngày lắp: khách / bên bán (Sale đo sai) / xưởng / đội lắp / NCC / nhà xe / **chưa rõ**; thêm **nguyên nhân** (vật tư / lắp / khách dùng sai). "Đội chịu" chỉ khi có biên bản giao nhận hoặc ảnh. Trạng thái "đang tranh chấp", chỗ ghi **cả hai công ty cùng đọc**, bên bị ghi trả lời trong 48 giờ. **Người phân xử: cùng công ty = giám đốc công ty; khác công ty = hai giám đốc cùng chốt; bế tắc hoặc trên ngưỡng = anh Hùng** | S-08, X-07, X-19, K-15, K-18 (phân xử), L-02 (ô bên) | 4, 5, 6, 7, 9, 17, 21, 22, 24, 26, 28 | **Một phần**: 465 chọn khách / nội bộ / bên thứ ba khi gia hạn; "nội bộ" gộp Sale, xưởng, đội. **Chưa**: tách bên, phản bác, người chốt | **TRÌNH** (phiếu 3.1, 6.3) |
| C-18 | **Người duyệt giá** | Giữ giá báo giá hết hạn, chiết khấu khi ký lại, giảm / bồi thường vượt ngưỡng: Sale xin, người duyệt bấm; bồi thường phải chọn bên chịu (C-17) trước khi trình | S-05, K-18 (duyệt giá) | 30, 29, 11, 17 | **Đang**: 489 (không lập báo giá hạn đã qua; báo giá hết hạn muốn chuyển đơn thì bắt lý do). **Chưa**: người duyệt | **TRÌNH** (giá cho khách thật, CLAUDE.md 2.8; phiếu 4.1) |
| C-19 | **Phát sinh chờ khách đồng ý, chọn đợt, phí tại công trình** | Phát sinh có phí mới ghi ở "chờ khách đồng ý": chưa lập hoá đơn, chưa vào công nợ; Sale bấm "khách đã đồng ý" và chọn đợt cộng vào. Tại công trình: Sale trả lời trong **1 giờ khi xe chờ** (4 giờ khi không chờ); dưới ngưỡng và có **bảng giá phí đã duyệt** thì khách ký tại chỗ | S-09, K-17, L-13 | 10, 13, 16, 28 | **Đang**: 483 (cho_khach, deal). **Chưa**: chọn đợt, bảng giá phí, tại công trình | Phần deal: **làm được ngay**. Ngưỡng + bảng giá phí: **TRÌNH** |
| C-20 | **Phát sinh giảm "đảo phát sinh nào"** | Giảm chọn dòng hàng / đơn con bị bỏ: trừ đúng hoá đơn phát sinh, rút hạn +N ngày, báo xưởng (không số tiền), yêu cầu vật tư dòng đó "tạm dừng" | S-07, X-04 | 13, 20 | **Đang**: 493 | **Làm được ngay** (phần đòi chi phí: C-15) |
| C-21 | **Đối soát, quỹ, chốt kỳ, xuất thuế** | Nhập sao kê, đánh dấu "khớp"; quỹ tiền mặt / tài khoản; chốt kỳ tháng; xuất tệp cho phần mềm thuế | K-20 | 9 | **Chưa** | **TRÌNH** (đặc tả KT: Q-KT6, Q-KT8, Q-KT9; phiếu 5.1) |

### 1.2 Giao hàng và lắp

| Mã | Chức năng | Làm gì · ai dùng | Mã gốc | Ca | Trạng thái | Nhóm |
|---|---|---|---|---|---|---|
| C-22 | **Biên bản giao nhận + tem kiện + biên bản ngược** | Xưởng in tem (số thẻ Lắp đặt + tên viết tắt + kiện x/y); lúc bốc xe một màn chung: xưởng tick hạng mục + ảnh, đội đối chiếu và ký; chưa ký thì thẻ không sang vận chuyển; ghi thiếu / trầy trong 2 giờ (nhắc 30 phút trước); "kiện nguyên" do **xưởng** đánh dấu (ảnh niêm phong); hàng chở về qua biên bản ngược | L-01, X-14, L-05 (phần ngược) | 5, 7, 24, 4 | **Chưa** | **TRÌNH** (trách nhiệm hàng giữa hai công ty; phiếu 3.3) |
| C-23 | **Sự cố công trình tách ba ô** | Mức (tại chỗ / ảnh hưởng) · **"cần xưởng xử lý"** · bên gây ra (C-17); hư hại tài sản bắt ≥ 1 ảnh; "cần xưởng" báo quản đốc + nút "Tạo đơn làm lại" lấy sẵn nội dung, đơn **nối** sự cố; xưởng xác nhận / phản bác trong 4 giờ làm việc | L-02, X-07 (ô "cần xưởng") | 6, 7, 21, 24, 26, 28 | **Một phần**: 471 (mức, báo, không xoá, đóng có cách xử lý), 476 (không tự nâng phát sinh tiền). **Đang**: 495 (sự cố → đơn làm lại). **Chưa**: ảnh bắt buộc, ô "cần xưởng" tách | Phần ô, ảnh, nối đơn: **làm được ngay**. Ô bên gây ra: **TRÌNH** (C-17) |
| C-24 | **Trả lệnh + đổi đơn vị không tại chỗ** | Điều phối bấm "Trả lệnh" (lý do) khi đã tiếp nhận; mọi lần đổi đơn vị = **kết thúc thẻ cũ + lập thẻ mới giá trống**; **xưởng tự sửa bàn giao nhầm khi đơn vị chưa tiếp nhận** với 4 điều kiện (lý do; báo Sale, hai đơn vị, kế toán; giữ ngày Sale hẹn; Sale đổi lại được) | L-03 | 15, 8, 6 | **Chưa** (`doi_don_vi_lap` đổi tại chỗ, lộ giá sang đơn vị mới) | **TRÌNH** (giá lộ giữa công ty; ngược "PM là Sale"; phiếu 1.4) |
| C-25 | **Giao không thành** | Nút trên thẻ Lắp đặt: lý do, hàng về đâu, kéo thẻ về trước cổng, xoá ngày lấy cũ, bắt ngày mới, đếm lần giao; báo Sale + xưởng | L-05 | 6, 5, 15 | **Đang**: 495 | **Làm được ngay** (phần biên bản ngược: C-22) |
| C-26 | **Nhiều lần lắp, bảo hành, đơn làm lại có loại** | Mỗi lần lắp một thẻ Lắp đặt có ngày riêng; **Sale lập lần giao, điều phối chọn đội / buổi / ngày lấy hàng**; đợt thanh toán gắn lần lắp; đơn con có loại (phát sinh / làm lại / bảo hành), hạng mục, bên gây ra, đợt lắp riêng; bảo hành không ghi đè ngày gốc, không tính khách | S-11, L-06, L-07, X-08, K-22 | 14, 19, 23, 25, 7, 21 | **Một phần**: 475 (dời thẻ cách 3 bước). **Đang**: 491 (đơn con có hạng mục). **Chưa**: mô hình nhiều ngày lắp, gắn đợt, bảo hành | **TRÌNH** (đổi mô hình + tiền; phiếu 4.2, 6.2) |
| C-27 | **Nghiệm thu có điều kiện** | Đội bấm "Báo lắp xong" (≥ 1 ảnh) → thẻ sang "Chờ Sale nghiệm thu"; **Sale nghiệm thu** (ngày, người, ảnh), quá N ngày nhắc Sale; chặn khi còn đơn làm lại / sự cố mở (hoặc nghiệm thu một phần có lý do); "Khách chưa nghiệm thu" (lý do + ảnh) | L-08 | 4, 7, 25 | **Đang**: 495 (chặn mềm, có lý do). **Chưa**: "Báo lắp xong", nghiệm thu của Sale | Chặn mềm: **làm được ngay**. Ai nghiệm thu: **TRÌNH** (chưa trong phiếu) |
| C-28 | **Bảng điều phối theo đội, buổi, giờ + lịch đội cho Sale** | "Đội" = nhóm có sức chứa; điều phối đặt buổi / giờ; trùng lịch xét buổi; đổi đội gỡ đội cũ, báo hai bên; Sale hẹn ngày thấy "Đội X đã có N đơn" (chỉ số); kéo thẻ "Lắp" sang ngày khác mở thẳng hộp đề nghị | L-09, S-12 | 8 | **Đang**: 496 (đổi đội sạch, lịch đội khi hẹn ngày, giờ lắp). **Chưa**: đội nhóm / sức chứa | **Làm được ngay** |
| C-29 | **Địa chỉ lắp, số đo, màu, phiếu khảo sát, lệnh lắp đủ thông tin** | Địa chỉ lắp, số đo (người đo), mã màu là **trường**; thẻ SX và Lắp đặt đọc, không chép chữ; đổi địa chỉ khi có lịch bắt lý do, báo điều phối + đội, hỏi phí; chỉ đường; ảnh mẫu / bản vẽ xưởng "chia sẻ cho đội"; phiếu khảo sát thêm tầng, thang máy, cẩu, chỗ đỗ, giờ thi công (hiện trên thẻ Lắp đặt); xưởng bấm "đã đọc số đo" khi Tiếp nhận | S-13, L-10, L-11, X-02, S-18 | 15, 21, 4, 5, 28 | **Đang**: 497 (địa chỉ lắp, số đo, mã màu), 491 (ô màu hạng mục). **Chưa**: phiếu khảo sát, ảnh / bản vẽ cho đội | **Làm được ngay** (không mở thêm dữ liệu khách) |
| C-30 | **Chặn nhảy cóc việc, lùi cột có lý do, sửa sai có dấu** | Nhảy cột phải qua việc bắt buộc của cột bị bỏ qua; vào "Hoàn thành" liệt kê việc chưa xong, vật tư chưa về; lùi cột / mở lại / sửa mô tả thẻ / đổi đội bắt lý do, báo Sale + người của thẻ; việc tạo tay đặt được "chặn chuyển cột"; việc "Báo giá" tự xong khi có báo giá trong hệ thống | S-16 (phần việc), X-16, L-14 | 1, 4, 5, 6, 7 | **Đang**: 485 (nhảy cột), 486 (lùi cột), 488 (việc Báo giá). **Chưa**: việc tạo tay có cờ chặn | **Làm được ngay** (`chuyen_buoc` thuộc 5 hàm: cổng 2.3; nhánh dùng trigger) |
| C-31 | **Dời lịch sát ngày thành đề nghị cho xưởng** | Ngày lắp mới sớm hơn ngày xưởng xong, xưởng gia hạn qua ngày lắp, đổi lịch lấy hàng trong 1 ngày trước: thành **đề nghị** cho quản đốc (xưởng trả lời 2 giờ với lịch lấy hàng, **4 giờ làm việc** với ngày lắp); quá hạn: Sale quyết và ghi "xưởng không trả lời" (ngày lắp) / **giữ lịch cũ** (lịch lấy hàng); ngoại lệ: "khách hoãn" đã Sale xác nhận thì đổi ngay, xưởng được báo | X-09, X-10, L-15, S-12 (phần đỏ) | 4, 22, 8 | **Một phần**: 466 báo đỏ xem trước; 467 báo Sale khi gia hạn qua ngày lắp. **Chưa**: thành đề nghị | **TRÌNH** (đổi ai quyết ngày; chưa trong phiếu) |

### 1.3 Thông tin, quyền, người

| Mã | Chức năng | Làm gì · ai dùng | Mã gốc | Ca | Trạng thái | Nhóm |
|---|---|---|---|---|---|---|
| C-32 | **Ghi chú cho xưởng + tiêu đề tự sinh** | Sale viết ô "Ghi chú cho xưởng" lúc bàn giao (gợi ý từ trường kỹ thuật dòng hàng); thẻ SX chỉ nhận ô đó + tên viết tắt + địa chỉ lắp; tiêu đề = phân loại + tên viết tắt (không SĐT); mẫu tên deal bỏ SĐT, Sale vẫn thấy SĐT trên thẻ | X-01 | 9, 13, 4 | **Chưa** (`tao_the_san_xuat` chép mô tả deal sang công ty khác) | **TRÌNH** (siết nhưng đổi nội dung xưởng thấy; phiếu 1.2) |
| C-33 | **Ai thấy gì giữa công ty** | Sale **xem chỉ-đọc + bình luận** thẻ SX và đơn con, yêu cầu mua (không giá), thẻ Lắp đặt (ngày, đội, sự cố, cổng; không thợ / chi phí xe); đổi gì qua đề nghị; trang Hạn của Sale đủ mốc chuỗi (chỉ ngày + tên); xưởng thấy tên viết tắt dự án, dòng "Cọc: đã / chưa xác nhận" (không số); kênh hai phía cho tranh chấp; người tham gia thẻ bảo hành đang mở xem SĐT (có nhật ký) | S-10, S-21 (phần công ty khác), X-17 (phần), X-19, X-20 (dòng), L-07 (SĐT) | 13, 16, 29, 4, 25, 9 | **Một phần**: 477 cho Sale theo dõi thẻ SX **cùng công ty**, hiện **xem + sửa** (xưởng phản đối phần sửa). **Đang**: 482 (Hạn). **Chưa**: chỉ-đọc thật, công ty khác | **TRÌNH** (đổi phạm vi 477; phiếu 1.1, 1.3) |
| C-34 | **Tin đúng người, đúng mức gấp** | Thẻ SX chưa có phụ trách: **mọi tin** (đổi ngày, đổi hạng mục, bớt, dừng) gửi người nhận lệnh mặc định (quản đốc); tin 467 gấp; lùi cột báo Sale; không báo người vừa tự bấm; kế toán nhận tin "có điều chỉnh giảm" / "sự cố ảnh hưởng tiền" (không số tiền) | S-15, X-15 | 29, 5, 13, 22, 17, 28 | **Một phần**: 466, 467. **Đang**: 481 (tin tiền cho người chốt tiền), 482, 486, 490 (người nhận thẻ). **Chưa**: tin đổi hạng mục khi thẻ trống | **Làm được ngay** |
| C-35 | **Thu mua cho xưởng** | Quản đốc xem trạng thái đơn mua của thẻ (NCC, ngày hẹn, đã về; không giá); tin đặt / về / huỷ gửi phụ trách thẻ; huỷ đơn mua → yêu cầu **"tạm dừng"**, không về "chờ mua"; sửa ngày hẹn giao; "đề nghị huỷ" yêu cầu đã đặt; NCC đổi hàng; trả NCC / kho dư; thiết bị **giao thẳng công trình** (người mua hoặc khách ký nhận, đội không ký) | X-11, X-12, X-21, K-21 | 16, 20, 23, 22 | **Đang**: 492 (tin tới xưởng, huỷ → tạm dừng, đổi ngày hẹn, xưởng xem trạng thái). **Chưa**: đổi hàng, trả NCC, kho dư, giao thẳng, vai người mua | Phần trạng thái + báo: **làm được ngay**. Trả NCC / kho dư / giao thẳng / quyền thu mua: **TRÌNH** (phiếu 5.2) |
| C-36 | **Người dự phòng, leo thang, chuyển khi nghỉ** | Deal có người dự phòng; đề nghị / tin chờ quá N giờ báo trưởng nhóm; kết thúc thành viên bắt chọn người nhận lại deal; danh sách "Đổi phụ trách" hiện vai / phòng; màn "deal không người giữ" | S-14 | 3, 9, 10 | **Đang**: 487 (đề nghị chờ quá 24 giờ báo quản lý, danh sách deal không người giữ). **Chưa**: người dự phòng, chuyển hàng loạt | Leo thang + danh sách: **làm được ngay**. Người dự phòng: **TRÌNH** (phiếu 3.4) |
| C-37 | **Màn xưởng và điện thoại** | Trang Dự án / Hạn / Kanban cho quản đốc (ngày xong, ngày lắp, nhãn "Dừng", "Chờ cọc", "Sau ngày lắp"); "Tiếp nhận" ở đầu thẻ; ô tích ≥ 44 px; nút chụp ảnh; nút chuyển cột sẵn trên thẻ; chữ theo vai | X-17, X-18 | thử vai | **Chưa** | **Làm được ngay** |
| C-38 | **Báo khách trong hệ thống** | Mẫu tin "dời lịch / đổi ngày / phí phát sinh" Sale chọn gửi qua kênh đã nối; không có kênh thì ghi "đã báo lúc …, qua …" | S-20 | 5, 15, 23, 28 | **Chưa** | Ghi "đã báo": **làm được ngay**. Gửi tự động tới khách: **TRÌNH** (CLAUDE.md 2.8, phiếu 7.2) |

**Số liệu:** 38 chức năng. Làm được ngay hoàn toàn: C-20, C-25, C-28, C-29, C-30, C-34, C-37 (7). Hỗn hợp (một phần làm ngay, một phần trình): C-07, C-09, C-11, C-12, C-13, C-14, C-15, C-16, C-18, C-19, C-23, C-27, C-35, C-36, C-38 (15). Chỉ trình: C-01–C-06, C-08, C-10, C-17, C-21, C-22, C-24, C-26, C-31, C-32, C-33 (16).

---

## 2. Ca × chức năng

"Cần" = chức năng phải có để ca kết thúc **trong hệ thống**. "Kết thúc?": **Có** = có đủ thì hết phải gọi điện / nhớ trong đầu; **Có, cần người** = vẫn cần người quyết (phân xử, duyệt), nhưng hệ thống ghi và giữ được; **Một phần** = còn việc ngoài hệ thống. Đây là **đánh giá của tôi từ biên bản ca**, chưa thử trên hệ thống.

| Ca | Cần | Kết thúc? | Phần còn ngoài hệ thống |
|---|---|---|---|
| 1 | C-01, C-03, C-12, C-27, C-30 | Có | — |
| 2 | C-14, C-15, C-06, C-16, C-12, C-20 | Có, cần người (giám đốc duyệt hoàn) | — |
| 3 | C-36, C-01, C-34, C-02 | Có | Người thật vẫn phải nhận deal |
| 4 | C-17, C-29, C-23, C-16, C-22 | Có, cần người (phân xử) | Nếu ảnh mẫu vẫn nằm ngoài (Zalo), người phân xử phải dựa lời |
| 5 | C-22, C-25, C-23, C-17, C-29 | Có | Chở kiện về đúng nhà là việc vật lý |
| 6 | C-13, C-12, C-25, C-16, C-34 | Có | — |
| 7 | C-23, C-27, C-26, C-17, C-06 | Có, cần người | — |
| 8 | C-28, C-31 | Có | — |
| 9 | C-03, C-12, C-14, C-21 | **Một phần** | Đối chiếu sao kê ngân hàng: tải tệp / khớp tay (Q-KT6) |
| 10 | C-11, C-15, C-19 | Có, cần người (giám đốc duyệt đóng) | — |
| 11 | C-08, C-05, C-07 | Có | — |
| 12 | C-08 | Có | — |
| 13 | C-20, C-19, C-15, C-09, C-34 | Có, cần người (nhận / phản bác phần đã làm) | — |
| 14 | C-26, C-12, C-28 | Có (cần mô hình mới C-26) | — |
| 15 | C-29, C-34, C-24 | Có | — |
| 16 | C-35, C-29, C-34, C-16 | Có (cần vai người mua) | — |
| 17 | C-06, C-17, C-07, C-16, C-34 | Có, cần người | — |
| 18 | C-10 | **Một phần** | Phát hành hoá đơn điện tử thật vẫn ở phần mềm thuế (Q-KT7); hệ thống chỉ ghi số |
| 19 | C-12, C-13, C-03, C-26 | Có, cần người (kế toán / Sale duyệt) | — |
| 20 | C-20, C-35, C-15, C-09 | Có | Vật tư dư trả NCC cần C-35 phần trình |
| 21 | C-29, C-17, C-23, C-26 | Có | — |
| 22 | C-17, C-16, C-31, C-34, C-23 | Có | — |
| 23 | C-35, C-16, C-26, C-17, C-31 | Có (cần vai người mua) | — |
| 24 | C-23, C-16, C-17, C-22, C-06 | Có, cần người | Nhà xe là đối tác ngoài, đòi tiền ngoài hệ thống |
| 25 | C-26, C-23, C-33 (SĐT bảo hành) | Có | — |
| 26 | C-06, C-17, C-23, C-16 | Có, cần người | Thợ chịu hay không (lương) chưa có trong đặc tả |
| 27 | C-16, C-20 | **Một phần** | Giá đặt xưởng phải do xưởng báo; hoa hồng người ngoài cần khấu trừ thuế (chưa có spec) |
| 28 | C-19, C-17, C-29, C-23, C-16 | Có, cần người | — |
| 29 | C-08, C-09, C-34, C-18 | Có, cần người (duyệt chiết khấu) | — |
| 30 | C-18, C-08 | Có, cần người (duyệt giữ giá) | — |

**Ca vẫn không giải hết dù có đủ chức năng:** ca **9** (sao kê), **18** (hoá đơn điện tử thật), **27** (giá đặt xưởng và thuế hoa hồng). Ca **4, 24, 26** luôn cần một người phân xử; hệ thống chỉ giúp ghi và bắt đúng hạn. Ca **3** vẫn cần người thật nhận khách.
Chức năng xuất hiện ở nhiều ca nhất trong bảng trên: **C-16**, **C-17**, **C-23**, **C-34**, **C-26**, **C-12** (đếm từ cột "Cần", không phải đếm chính thức).

---

## 3. Thoả thuận giữa vai và điểm cần anh Hùng chốt

### 3.1 Thoả thuận [đề xuất] giữa bốn vai (đã hết giằng co)

1. **Người phân xử "ai chịu tiền":** cùng công ty = giám đốc công ty; khác công ty = hai giám đốc cùng chốt; bế tắc hoặc trên ngưỡng = anh Hùng (hoặc quản trị hệ sinh thái được anh giao). Sale nhận bản của xưởng và kế toán. Bên bị ghi tên trả lời trong 48 giờ, quá hạn tự lên người phân xử. (C-17)
2. **Mở cổng giao hàng:** kế toán bên bán duyệt trước; Sale chỉ duyệt khi kế toán vắng, có lý do; tin gửi cả hai; hạn 2 giờ trước giờ lấy hàng, hết hạn thì xe không chạy; "khách báo + ảnh UNC" làm căn cứ, tính là ghi đè, kế toán xác nhận sau 1 ngày làm việc. Điều phối không tự ghi đè. (C-13)
3. **Khoản thu:** Sale ghi, kế toán xác nhận trong 1 ngày làm việc; không xoá, kế toán / giám đốc đảo bút, Sale "đề nghị đảo"; **Sale đề nghị chuyển khoản thu, kế toán bấm**. (C-03, C-04, C-05)
4. **Đổi đơn vị / xưởng:** không đổi tại chỗ (kết thúc thẻ cũ, lập thẻ mới giá trống); đã tiếp nhận thì đơn vị "Trả lệnh"; xưởng tự sửa bàn giao nhầm khi đơn vị chưa tiếp nhận với 4 điều kiện. (C-24)
5. **Phần đã làm khi dừng / huỷ:** xưởng nộp trong 2 ngày làm việc kể từ lúc tin tới quản đốc, nhắc trước 4 giờ, quá hạn = 0; bên bán nhận / phản bác 48 giờ. (C-15)
6. **Dời lịch sát ngày:** xưởng 4 giờ làm việc (ngày lắp) và 2 giờ (lịch lấy hàng); ngày lắp quá hạn thì Sale quyết, lịch lấy hàng quá hạn thì giữ lịch cũ; ngoại lệ "khách hoãn". (C-31)
7. **Nghiệm thu:** đội báo xong + ảnh, **Sale nghiệm thu** với khách; chặn khi còn đơn làm lại / sự cố mở. (C-27)
8. **Phí tại công trình:** Sale trả lời trong 1 giờ khi xe chờ; dưới ngưỡng có bảng giá thì khách ký tại chỗ; khách không đồng ý thì bên bán chịu. (C-19)
9. **Ai chịu khi phiếu khảo sát:** phiếu thiếu ô → bên bán; phiếu ghi đúng và hiện trên thẻ Lắp đặt mà đội không chuẩn bị → đội; khách khai sai → khách. (C-29)
10. **Chi phí:** phát sinh trên thẻ xưởng / lắp là chi phí đòi bên bán, không phải hoá đơn bán; đối tác thấy trạng thái khoản đòi của mình; điều phối không thấy giá bán, đợt, đã thu; cổng chỉ "đạt / chưa đạt" + tên đợt. (C-16)
11. **Sale xem thẻ công ty khác:** chỉ đọc + bình luận; đổi qua đề nghị. (C-33)
12. **Ba ô cho sự cố:** mức · cần xưởng · bên gây ra; "đội chịu" chỉ khi có biên bản / ảnh. (C-23)
13. **Lần lắp:** Sale lập lần giao và hẹn ngày; điều phối chọn đội, buổi, ngày lấy hàng. (C-26)

### 3.2 Chỗ thoả thuận **lệch** với phiếu trình anh Hùng (cần sửa phiếu)

Phiếu: `docs/nghien-cuu/phieu-trinh-anh-hung.md` (lập 04/12, đề xuất mặc định mỗi câu). Tôi đã đọc các câu 1.1, 2.2, 2.7, 2.9, 3.1–3.4, 4.1, 6.3; các câu khác chỉ đọc dòng "Đề xuất".

| Câu phiếu | Phiếu đề xuất | Thoả thuận bốn vai | Cần làm |
|---|---|---|---|
| **3.1** Người phân xử | **B**: giám đốc công ty bán chốt (C là phương án phụ) | **Cùng công ty = giám đốc; khác công ty = hai giám đốc cùng chốt** (phiếu C); bế tắc hoặc trên ngưỡng = anh | Đổi đề xuất thành "B cùng công ty, C khác công ty"; thêm hạn 48 giờ và **ngưỡng tiền** (phiếu chưa có số) |
| **3.2** Mở cổng | **B**: kế toán duyệt, **vắng thì giám đốc công ty bán** | Kế toán trước, **Sale chỉ khi kế toán vắng + lý do**, tin gửi cả hai | Chọn một: Sale hay giám đốc làm người thay. Hai vai đã thoả thuận Sale; phiếu ghi giám đốc |
| **2.9** Bàn giao khi chưa cọc | **B**: chặn khi chưa xác nhận, ngoại lệ do **giám đốc** chốt | Cảnh báo đỏ + lý do + báo kế toán; kế toán quá 1 ngày chưa xác nhận thì **Sale** bàn giao theo ngoại lệ có lý do, thẻ SX mang nhãn "Chưa xác nhận cọc", hạn thẻ lùi theo ngày chờ | Ghi hai phương án người cho ngoại lệ (giám đốc / Sale sau hạn); đội đang làm C mềm |
| **1.1** Sale xem thẻ xưởng | **A ngay, B sau**: tóm tắt + đề nghị | Sale **chỉ đọc + bình luận** thẻ SX / đơn con / yêu cầu mua / thẻ Lắp đặt (phạm vi hẹp); 477 hiện cho **xem + sửa** cùng công ty, xưởng phản đối phần sửa | Thêm: đổi phạm vi 477 thành chỉ-đọc + bình luận; liệt kê dữ liệu đội lắp không lộ (thợ, chi phí xe) |
| **2.2** Khoản thu | **B**: Sale ghi, kế toán xác nhận, đảo bút | Đồng ý, thêm **hạn 1 ngày làm việc**, Sale "đề nghị đảo", **Sale đề nghị chuyển khoản thu**, "khách báo + ảnh UNC" làm căn cứ mở cổng | Bổ sung chi tiết vào câu 2.2 |
| **1.4** Đổi đơn vị | **B** (thẻ mới); C có "xưởng tự sửa" | Chọn B **và** xưởng tự sửa khi chưa tiếp nhận (4 điều kiện) + "Trả lệnh" | Ghi: các vai nghiêng B + một phần C |
| **6.3** Bên gây trễ | **B**: khách / bên bán / xưởng / đội / bên thứ ba | Thêm "chưa rõ", **nguyên nhân**, ô riêng "cần xưởng xử lý", NCC / nhà xe; "đội chịu" cần biên bản / ảnh | Bổ sung |
| **2.7** Huỷ sau ký | **B**, giám đốc công ty bán duyệt | Đồng ý; thêm hạn xưởng 2 ngày làm việc, bên bán 48 giờ, quá hạn = 0 | Bổ sung hạn |
| **2.5 / 2.4** Sổ chi, lãi gộp | **B** | Đồng ý; thêm: đối tác thấy trạng thái khoản đòi của mình; giá đặt xưởng hai bên chốt lúc bàn giao; cùng công ty có cờ "lỗi xưởng" | Bổ sung |
| **2.6** Bản hiệu lực | **B** | Đồng ý; thêm: xưởng xác nhận hạng mục đổi (1 ngày làm việc), hoá đơn có thu không sửa đè, Sale đề nghị / kế toán chuyển thu | Bổ sung |
| **3.3** Biên bản | **B** | Đồng ý; thêm hạn 2 giờ, nhắc 30 phút, "kiện nguyên" do xưởng đánh dấu, biên bản ngược khi hàng chở về | Bổ sung |
| **3.4**, **1.5**, **2.8**, **4.1** | **B** | Đồng ý (4.1: vai thêm "ngưỡng phí tại công trình") | Giữ |

### 3.3 Câu **chưa có** trong phiếu, nên thêm

1. **Người trực ngoài giờ** duyệt mở cổng (xe chạy 6–7 giờ sáng). Phiếu 3.2 không nhắc.
2. **Ai nghiệm thu với khách** (Sale hay điều phối) và quá N ngày thì nhắc ai. Phiếu chỉ có Q-KT4 về hạn đợt 2.
3. **Dời / kéo ngày lắp sớm hơn ngày xưởng xong thành đề nghị cho xưởng** (xưởng 4 giờ, quá hạn Sale quyết) và **gia hạn qua ngày lắp thành đề nghị**. Phiếu không có (grep "sớm hơn ngày xưởng": 0 chỗ).
4. **Bảng giá phí tại công trình** và ngưỡng khách ký tại chỗ (cẩu, gửi xe…). Phiếu không có.
5. **Thiết bị giao thẳng công trình, ai ký nhận với NCC** (người mua hoặc khách; đội không ký). Phiếu 5.2 chỉ duyệt đặc tả Thu mua.
6. **Ngưỡng tiền cụ thể** cho người phân xử và người duyệt (vai nói "ngưỡng anh đặt", không ai đưa số). Phiếu chỉ có hạn mức Q-KT5, Q-TM1.
7. (Nhỏ) **Xưởng được thấy dòng "Cọc: đã / chưa xác nhận" và tên viết tắt dự án**: có trong 2.9 và 1.3, nhưng nên nối với thoả thuận "xưởng không thấy giá bán".

### 3.4 Tổng hợp câu còn cần anh chốt (sau khi sửa phiếu)

Người phân xử + ngưỡng · người duyệt mở cổng, người trực ngoài giờ · vai Kế toán + quyền đọc nhật ký tiền · cách ghi khoản thu (hai trạng thái, đảo bút, chuyển) · bản hiệu lực / phụ lục · sổ chi, đối tác, giá đặt xưởng, lãi gộp, thuế hoa hồng · hoàn tiền, huỷ hợp đồng, quyết toán · người duyệt giá · đổi phạm vi 477 (Sale chỉ đọc) · xưởng thấy dữ liệu deal (ghi chú, tên, cọc) · đổi đơn vị lắp / xưởng tự sửa · biên bản giao nhận · nhiều lần lắp, bảo hành · hoá đơn tách, người mua, HĐĐT · thu mua (người mua, trả NCC, giao thẳng) · người dự phòng.

---

## 4. Thứ tự làm đề xuất

### Đợt 1: làm ngay (không cần anh duyệt; phần lớn đã có nhánh 480–497)

Chỉ siết, báo, cảnh báo, sửa lỗi. Gồm:
- C-15 (chặn xoá deal có tiền, 480), C-11 (nhắc đợt quá hạn, 482), C-19 phần deal (483), C-20 (493), C-30 (485, 486, 488), C-18 phần siết (489), C-12 phần cảnh báo cọc (490), C-09 phần đọc hạng mục (490), C-26 phần đơn con có hạng mục (491), C-35 phần trạng thái + báo + huỷ → tạm dừng (492), C-25, C-27 chặn mềm (495), C-28 (496), C-29 (497), C-36 phần leo thang (487), C-34 (481, 466, 467, 486).
- **Chưa có nhánh, nên giao tiếp:** C-07 gộp Công nợ theo deal + cảnh báo trùng; C-12 báo kế toán + dời hạn = ghi đè; C-13 nhãn "Chưa qua cổng"; C-14 cùng công ty (nhãn Kanban, "tạm dừng" cho lý do chờ cọc); C-16 ẩn lãi gộp khi thiếu giá vốn; C-23 ô "cần xưởng" + ảnh; C-37 màn xưởng và điện thoại; C-38 ghi "đã báo khách".
- Lưu ý cổng: `chuyen_buoc` thuộc 5 hàm (CLAUDE.md 2.3); các nhánh đang dùng trigger như 460 để tránh sửa thân. Mọi PR vẫn cần soát phiên mới, và PR đụng tiền / quyền cần Codex theo 2.5. **Tôi chưa soát code các nhánh.**

### Đợt 2: sau khi anh trả lời "bảy câu trước" của phiếu và sửa phiếu theo mục 3.2

- **C-01, C-02** (vai Kế toán, sổ tiền), **C-03, C-04, C-05** (khoản thu), **C-13** (xin mở cổng), **C-17** (bên chịu + người phân xử), **C-32** (ghi chú cho xưởng), **C-33** (phạm vi 477, chỉ-đọc), **C-12** phần chặn cứng + ngoại lệ, **C-18** (người duyệt giá), **C-31** (đề nghị cho xưởng).
- Lý do đứng đầu: C-17 và C-16 giải nhiều ca nhất; C-01 là điều kiện để mọi ca có tiền bắt đầu được trên dev.

### Đợt 3: mô hình lớn và đặc tả

- **C-08, C-09** (bản hiệu lực, phụ lục) · **C-16** (sổ chi, đối tác, giá đặt xưởng, lãi gộp thật; gắn đặc tả Kế toán Đợt 2 và Sản xuất v0.3) · **C-06, C-15** phần quyết toán / hoàn tiền · **C-22, C-24, C-26** (biên bản, đổi đơn vị, nhiều lần lắp, bảo hành) · **C-10** (hoá đơn tách, Q-KT7) · **C-21** (đối soát, chốt kỳ) · **C-35** phần trả NCC / kho dư / giao thẳng / vai người mua · **C-36** người dự phòng · **C-38** gửi khách tự động.

---

## 5. Giới hạn

- Danh mục dựa trên bốn file vai và biên bản ca; tôi **không bấm, không chạy test, không chạy PGlite** vòng này.
- Phần "đã có" đã đối chiếu tên file và đầu migration; phần "đang" chỉ đọc vài dòng đầu của 480–483, 485–489, 490–493, 495–497 trong bốn thư mục làm việc chưa commit. Chưa kiểm hiệu quả, chưa soát.
- Đánh giá ở mục 2 ("Kết thúc?") là suy luận của tôi từ biên bản ca, chưa thử trên hệ thống; Lắp đặt – Vận chuyển vẫn chưa bấm thật lần nào.
- Phiếu trình: đọc đầy đủ các câu liên quan, đọc dòng "Đề xuất" cho các câu còn lại; có thể còn chỗ lệch tôi chưa thấy ở các câu chưa đọc kỹ (2.3, 2.4, 2.5, 2.6, 2.8, 5.x, 6.x).
