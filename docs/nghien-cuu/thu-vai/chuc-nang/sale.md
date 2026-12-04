# Chức năng vai Sale cần (vòng tranh luận 5)

Ngày 04/12/2026. Vai: Sale (PM của khách), tài khoản thử "Thử Sale", vai kinh doanh, Công ty Nhôm Kính Phúc Đạt.
Nguồn: các ca Sale làm chủ (1, 2, 3, 11, 12, 13, 29, 30) và tham gia (4–10, 14–28), `../ca/bai-hoc.md` (H1–H10), `../ca/bai-hoc-2.md` (M1–M12), `../sale.md`.
Đối chiếu mã: `viec/pkmax-bit` đã có 460–471 và 475–477 (commit `dd61e4e`); phiên 480–484 đang làm phần tiền.
Mọi thoả thuận giữa vai là **[đề xuất]**. Không code, không commit, không dữ liệu dev ở vòng này.

Ký hiệu cột "Đã có / đang làm / chưa có": **có** = mã trên `viec/pkmax-bit` · **đang** = nhánh 480–499 đang làm · **chưa** = chưa ai làm.

## 1. Danh mục

| Mã | Tên chức năng | Làm gì | Giải ca nào | Đã có / đang làm / chưa có | Đụng gì | Vai khác phải làm gì |
|---|---|---|---|---|---|---|
| S-01 | **Bản báo giá hiệu lực** | Sale bấm "Chốt bản này" trên một phiên bản báo giá. Các bản "chấp nhận" khác của deal tự thành "đã thay thế". Đơn hàng / hoá đơn của bản cũ được hỏi "chuyển sang bản mới?" (giữ khoản thu). Giá trị deal = bản hiệu lực. Kế toán được báo khi bản hiệu lực đổi | 11 (không còn 148 tr ảo, không còn DH v1 70 tr), 12, 30 | **chưa** (có phiên bản v1/v2/v3, chưa có "hiệu lực") | cách ghi sổ (chuyển khoản thu sang hoá đơn mới) → **TRÌNH ANH HÙNG** | Kế toán: xác nhận chuyển khoản thu khi bản hiệu lực đổi sau khi đã thu |
| S-02 | **Phương án trong một báo giá** | Một báo giá có nhiều phương án đặt tên (A gỗ / B nhôm kính / C laminate), xem cạnh nhau, gửi khách một lần. Khách chọn một → các phương án khác "không chọn"; dòng hàng thẻ lấy theo phương án chọn | 12 | **chưa** (dòng hàng thẻ chỉ một bộ, phải ghi đè) | không | Không |
| S-03 | **Hợp đồng / phụ lục có phiên bản** | Ký lại = lập phụ lục mới (giá / hạng mục / ngày lắp / đợt), giữ bản cũ xem được. Hoá đơn, đợt thanh toán, dòng hàng thẻ, Hạng mục thẻ Sản xuất đi theo phụ lục hiệu lực. Điều khoản không còn sót chữ bản cũ | 29 (xưởng không còn đóng tủ áo khách đã bỏ), 11, 13, 20 | **chưa** (hoá đơn sửa đè, `phien_ban` không tăng; đơn đã lập hoá đơn không sửa được) | tiền + cách ghi sổ + dữ liệu sang công ty xưởng → **TRÌNH ANH HÙNG** | Xưởng: xác nhận phụ lục đổi hạng mục (S-04). Kế toán: hoá đơn theo phụ lục, không sửa đè |
| S-04 | **Đổi hạng mục sau bàn giao phải qua xưởng** | Phụ lục / phát sinh đổi hạng mục khi đã có thẻ Sản xuất → tin gấp tới quản đốc kèm "thêm / bớt gì"; thẻ hiện dải "Hạng mục đổi, chờ xưởng xác nhận"; xưởng bấm "Đã nhận" hoặc "Đã làm phần cũ X" (sang S-07) | 29, 13, 20, 4 | **chưa** | dữ liệu sang công ty xưởng → **TRÌNH ANH HÙNG** nếu xưởng khác công ty | Xưởng: một nút xác nhận mỗi lần đổi |
| S-05 | **Giảm giá / giữ giá / chiết khấu có người duyệt** | Chuyển báo giá hết hạn thành đơn, chiết khấu trên hoá đơn, phát sinh giảm "bồi thường" vượt ngưỡng → bắt lý do + gửi người duyệt (trưởng nhóm / giám đốc bán). Chưa duyệt thì chưa lập đơn / hoá đơn. Không cho lập báo giá có hạn đã qua | 30, 29 (chiết khấu 5%), 17, 5, 7 | **chưa** | giá cho khách thật, người duyệt (CLAUDE.md 2.8) → **TRÌNH ANH HÙNG** | Trưởng nhóm / giám đốc: duyệt. Kế toán: chỉ thấy kết quả |
| S-06 | **Huỷ hợp đồng + quyết toán huỷ** | Deal đã thắng có nút "Huỷ hợp đồng" (thay cho xoá): bắt lý do; thẻ Sản xuất / Lắp đặt / yêu cầu mua chuyển "tạm dừng – chờ quyết toán"; hộp quyết toán ghi đã làm %, vật tư đã mua, giữ lại, hoàn lại, người duyệt. Không cho xoá deal có hoá đơn / khoản thu / thẻ con | 2, 10, 13, 20 | **có một phần**: 468 khoá thẻ cùng công ty. **đang**: 480–484 thay thân `xoa_the`. **chưa**: nút huỷ, quyết toán, hoàn tiền, thẻ công ty khác | tiền + thẻ công ty khác → **TRÌNH ANH HÙNG** | Xưởng: ghi phần đã làm. Kế toán: duyệt quyết toán, lập khoản hoàn |
| S-07 | **Phát sinh hai chiều có nối** | Phát sinh giảm chọn "đảo phát sinh nào": trừ đúng hoá đơn phát sinh đó (không sinh hoá đơn âm riêng), rút hạn tương ứng, báo + tạm dừng đơn Sản xuất con liên quan. Xưởng ghi "phần đã làm" trên đơn con thành chi phí đòi bên bán | 13, 20 | **đang một phần**: 480–484 báo người chốt tiền khi giảm. **chưa**: nối, tạm dừng đơn con, rút hạn | tiền giữa bộ phận / công ty → **TRÌNH ANH HÙNG** (phần đòi chi phí) | Xưởng: ghi phần đã làm. Kế toán: duyệt khoản xưởng đòi |
| S-08 | **Bên gây ra / bên chịu + tranh chấp có nơi ghi chung** | Trên phát sinh, gia hạn, dời ngày lắp, sự cố: chọn bên gây ra (khách / Sale đo-chốt sai / xưởng / đội lắp / NCC / nhà xe) và bên chịu. Trạng thái "đang tranh chấp" có một chỗ ghi mà cả hai công ty cùng đọc + trả lời; người phân xử chốt, lưu lại | 4, 5, 7, 17, 21, 22, 24, 26, 28 | **chưa** (465 chọn khách / nội bộ / bên thứ ba khi gia hạn; "nội bộ" gộp Sale, xưởng, đội) | người phân xử + tiền + dữ liệu giữa công ty → **TRÌNH ANH HÙNG** | Mọi vai: chọn bên khi ghi. Người phân xử: chốt |
| S-09 | **Phát sinh "chờ khách đồng ý" và chọn đợt** | Phát sinh có phí mới ghi ở trạng thái chờ: chưa lập hoá đơn, chưa vào công nợ. Khách đồng ý → Sale bấm "Khách đã đồng ý", chọn cộng vào đợt nào (hoặc đợt mới). Từ chối → huỷ, không để rác | 10, 13, 28, 16 | **chưa** | cách ghi công nợ → **TRÌNH ANH HÙNG** (nhẹ) | Kế toán: thấy phát sinh chờ, không đòi tiền |
| S-10 | **Sale xem chuỗi của deal mình** | Sale (phụ trách deal) xem **chỉ-đọc + bình luận** thẻ Sản xuất, đơn con, yêu cầu mua / thiết bị (không giá), thẻ Lắp đặt của deal, kể cả công ty khác. Muốn đổi gì thì qua đề nghị (S-04, X-10). Tin "đặt mua / hàng về" của yêu cầu Sale tạo đi cả quản đốc | 13, 16, 29, 4 | **có một phần**: 477 thêm Sale "theo dõi" thẻ **cùng công ty**, nhưng hiện là **xem + sửa** (xưởng phản đối phần sửa). **chưa**: chỉ-đọc thật, công ty khác, thu mua | ai thấy gì giữa công ty + đổi phạm vi 477 → **TRÌNH ANH HÙNG** | Không thêm việc |
| S-11 | **Nhiều lần lắp / lịch bảo hành riêng** | Deal có danh sách "lần lắp" (bếp trước, phòng khách sau; đá lắp bù; bảo hành), mỗi lần có ngày, đội, hạng mục, đợt thanh toán gắn kèm. Bảo hành không ghi đè ngày lắp gốc | 14, 23, 25, 7 | **có một phần**: 475 dời được thẻ cách deal 3 bước. **chưa**: danh sách lần lắp, gắn đợt | đợt thanh toán theo lần lắp → **TRÌNH ANH HÙNG** (nhẹ) | Đội lắp: lịch theo lần. Kế toán: cổng theo đợt của lần đó |
| S-12 | **Xem trước ngày lắp đủ thông tin** | Hộp dời / đặt ngày lắp hiện: xưởng xong kịp không (đỏ nếu sớm hơn), "đội X đã có N đơn ngày này" (không tên khách khác), ngày nghỉ (lịch lùi bỏ Chủ nhật / lễ), đơn đang làm lại; gợi ý lý do đúng chiều (không "khách chốt trễ" khi kéo sớm) | 2, 8, 21, 5, 29 | **có một phần**: 466 báo đỏ sớm hơn xưởng, hạn bỏ ngày nghỉ. **chưa**: số đơn của đội, đơn làm lại, gợi ý đúng chiều | không | Điều phối: giữ lịch đội đúng để số đếm đúng |
| S-13 | **Địa chỉ công trình riêng** | Deal có "địa chỉ công trình" (khác địa chỉ khách); đổi sau khi đã có lịch → cảnh báo + báo xưởng, điều phối; thẻ Lắp đặt nhận theo | 15, 28 | **chưa** | không (đội lắp đã thấy địa chỉ trong mô tả thẻ) → làm ngay; đổi sau lịch hỏi "phí vận chuyển có đổi không" | Điều phối: xác nhận địa chỉ mới |
| S-14 | **Người dự phòng, leo thang, chuyển khi nghỉ** | Deal có "người dự phòng"; đề nghị đổi hạn / tin nhắc chờ quá N giờ thì báo trưởng nhóm; kết thúc thành viên bắt chọn người nhận lại các deal đang mở; danh sách "Đổi phụ trách" hiện vai / phòng | 3, 9, 10 | **chưa** | người + quyền → **TRÌNH ANH HÙNG** | Trưởng nhóm: nhận leo thang. Quản trị: chọn người nhận lại |
| S-15 | **Tin đúng người, đúng mức gấp** | Tin đổi ngày lắp / hạng mục / huỷ khi thẻ Sản xuất chưa có phụ trách → người nhận lệnh mặc định (quản đốc). Lùi cột / mở lại thẻ đã xong báo Sale. Gia hạn qua ngày lắp (467) là tin gấp. Không báo người vừa tự bấm | 29, 5, 22, 13, 2 | **có một phần**: 466 báo quản đốc lệnh mới, 467 báo Sale. **đang**: 480–484 bật gấp tin 467 + tin tiền. **chưa**: tin đổi khi thẻ không phụ trách, tin lùi cột | không | Không |
| S-16 | **Cổng bàn giao và cổng việc không nhảy cóc** | Nhảy cột phải qua đủ việc bắt buộc của các cột bị bỏ qua. Bàn giao Sản xuất khi đợt Cọc tới hạn chưa có khoản thu: cảnh báo đỏ + lý do + báo kế toán (mềm); chặn cứng có người duyệt ngoại lệ. Việc "Báo giá" tự xong khi trên thẻ có báo giá đã gửi | 1, 2, 3, 9 | **có một phần**: 460 chặn nhảy qua cổng giao hàng; giao diện hỏi lại khi thắng. **chưa**: nhảy cột qua việc, cọc khi bàn giao, việc Báo giá | chặn bàn giao theo tiền + `chuyen_buoc` thuộc 5 hàm (CLAUDE.md 2.3) → **TRÌNH ANH HÙNG** (phần chặn cứng) | Kế toán: duyệt ngoại lệ |
| S-17 | **Tách hoá đơn, người mua theo hoá đơn** | Từ một đơn hàng lập nhiều hoá đơn (60 + 40), mỗi hoá đơn có người mua / MST / địa chỉ riêng, tổng không vượt đơn | 18 | **chưa** ("Chứng từ này đã có hoá đơn"; người mua lấy theo khách deal) | thuế + cách ghi sổ → **TRÌNH ANH HÙNG** | Kế toán: lập / duyệt hoá đơn tách |
| S-18 | **Phiếu khảo sát đủ cho giao lắp** | Phiếu khảo sát thêm: tầng, thang máy, cần cẩu, chỗ đỗ xe, giờ được thi công; thiết bị "giao thẳng công trình". Dữ liệu này sang thẻ Lắp đặt và báo phí dự kiến cho khách trước | 28, 16, 15 | **chưa** | không | Điều phối: đọc phiếu trước khi xếp xe |
| S-19 | **Người giới thiệu và hoa hồng** | Khách / deal có "người giới thiệu"; hoa hồng ghi là chi phí của deal, có người duyệt, vào lãi gộp | 27 | **chưa** | chi phí + người duyệt → **TRÌNH ANH HÙNG** | Kế toán: chi hoa hồng |
| S-20 | **Báo khách trong hệ thống** | Mẫu tin "dời lịch / đổi ngày / phí phát sinh" Sale chọn và gửi qua kênh đã nối; không có kênh thì ghi "đã báo khách lúc …, qua …". Lịch sử báo khách nằm trên deal | 5, 15, 23, 28 | **chưa** (tab Hội thoại chỉ khi khách nối Zalo / FB) | AI / hệ thống gửi tin khách → **TRÌNH ANH HÙNG** (CLAUDE.md 2.8) nếu gửi tự động | Không |
| S-21 | **Trang Hạn đủ mốc chuỗi của Sale** | Trang Hạn của Sale hiện ngày lắp, ngày lấy hàng, hạn xưởng xong, đợt thanh toán quá hạn của deal mình phụ trách, kể cả thẻ ở công ty khác (chỉ ngày + tên) | 10, 3, 2, đợt 1 lỗ #1 | **đang**: 480–484 thay thân `ds_han_sap_toi` + thợ nhắc đợt quá hạn | thẻ công ty khác → **TRÌNH ANH HÙNG** (phần đó) | Không |
| S-22 | **Hiển thị ít lệch giữa các màn** | "Việc tiếp theo", "Ai đang giữ", "Có trễ không", lịch sử đổi hạn: một nguồn cho Tổng quan, chi tiết, tab Điều khiển, trang Hạn. Giá trị deal = hợp đồng hiệu lực ± phát sinh đã đồng ý | 1, đợt 2 B4–B6, B14, 12, 13, 29, 30 | **chưa** | báo cáo doanh số (giá trị deal) → kế toán cần đồng ý cách tính | Kế toán: chốt "doanh số tính theo gì" |

## 2. Thứ tự Sale muốn

1. **S-16, S-15, S-12, S-21**: siết và báo. Phần lớn không đụng quyền; một phần đã có hoặc đang làm.
2. **S-01, S-02, S-09, S-22**: báo giá / phát sinh không còn tạo số ảo.
3. **S-06, S-07, S-08**: huỷ, bớt, tranh chấp. Đụng tiền, cần anh Hùng chọn người phân xử và cách ghi sổ.
4. **S-03, S-04, S-11, S-13**: hợp đồng và lịch nhiều lần. Việc lớn, đụng dữ liệu sang xưởng / đội lắp.
5. **S-05, S-10, S-14, S-17, S-19, S-20**: quyền, người, thuế, gửi tin khách. Trình anh Hùng theo từng việc.

## 3. Phản biện

### 3.1 Với xưởng (`xuong.md`, X-01…X-21)

**Xưởng phản biện Sale → Sale trả lời → chốt [đề xuất]:**

| Mục | Xưởng nói | Sale trả lời | Chốt |
|---|---|---|---|
| S-04 | Trùng X-03 / X-04. Điều kiện: "Đã nhận" có hạn 1 ngày làm việc; chọn "Đã làm phần cũ" thì sinh dòng "phần đã làm" (X-06), bên bán nhận / phản bác trong N ngày, quá hạn coi như nhận | Đồng ý, gộp X-03. N = 2 ngày làm việc, và dòng phải có minh chứng (ảnh / số tấm / công đoạn) mới tự nhận | Gộp vào X-03; hạn xưởng 1 ngày, bên bán 2 ngày, cần minh chứng |
| S-07 | Trùng X-04 + X-06; giảm chọn dòng hàng / đơn con; yêu cầu vật tư dòng đó tự "tạm dừng" | Đồng ý | Gộp X-04 + X-06 + S-07 |
| S-08 | Trùng X-07. Người phân xử không phải Sale, không phải quản đốc; khác công ty không để giám đốc bên bán chốt một mình | Đồng ý: cùng công ty → giám đốc công ty; khác công ty → (ban đầu Sale ghi quản trị hệ sinh thái) **hai giám đốc cùng chốt, bế tắc thì anh Hùng** (bản xưởng, kế toán chọn; Sale nhận) | Gộp X-07 + S-08 + K-15 + K-18 (phần phân xử). **TRÌNH ANH HÙNG** |
| S-10 | Phản đối nửa: chỉ-đọc thì đồng ý; 477 cho Sale xem + sửa thẻ SX cùng công ty → phản đối phần sửa | Đồng ý: "theo dõi" = chỉ đọc + bình luận; đổi qua đề nghị | Đã sửa S-10. Đổi phạm vi 477 → **TRÌNH ANH HÙNG** |
| S-12 | Báo đỏ "sớm hơn xưởng xong" phải thành đề nghị gửi quản đốc (X-10); Sale quyết nếu xưởng không trả lời trong hạn | Đồng ý có điều kiện: hạn xưởng 4 giờ làm việc; quá hạn Sale quyết, ghi "xưởng không trả lời" | Gộp S-12 (phần này) + X-10 |
| S-16 | Bàn giao khi chưa cọc → thẻ SX nhãn "Chưa xác nhận cọc" (X-20), xưởng được chưa đặt vật tư mà không bị tính trễ | Đồng ý; điều kiện: hạn thẻ SX tự lùi theo số ngày chờ cọc, Sale được báo để báo khách | Gộp S-16 (a) + X-20 + K-11 (a) |
| S-06 | Quyết toán không chốt khi xưởng chưa ghi "phần đã làm" (hạn 2 ngày, quá hạn = 0) | Đồng ý | Gộp S-06 + K-13 + X-06 |
| S-11 | Trùng X-08 | Đồng ý | Gộp S-11 + X-08 + L-06 + K-22 |

**Sale phản biện xưởng → xưởng trả lời → chốt [đề xuất]:**

| Mục | Loại | Sale nói | Xưởng trả lời / chốt |
|---|---|---|---|
| X-01 | đồng ý có điều kiện | Sale không gõ hai lần: ô "Ghi chú cho xưởng" gợi ý từ trường kỹ thuật của dòng hàng (X-02), không từ mô tả deal. Tiêu đề tự sinh: đồng ý | Đồng ý |
| X-02 | đồng ý có điều kiện | Sale nhận trách nhiệm số đo có tên; xưởng bấm "đã đọc số đo" trước khi cắt | Đồng ý; gộp nút "đã đọc số đo" vào bước "Tiếp nhận" (một lần bấm, ghi người + giờ) |
| X-04, X-06 | trùng (S-07, S-04) | Gộp như bảng trên; "phần đã làm" cần minh chứng, bên bán 2 ngày làm việc | Đồng ý |
| X-05 | trùng (S-06, K-12) | Gộp. Lý do "khách" thì chỉ Sale / quản lý bán bấm "Chạy lại"; kế toán bấm "chờ cọc" phải báo Sale; dừng quá 7 ngày nhắc Sale | Đồng ý cả ba điều kiện |
| X-09 | đồng ý có điều kiện | Sale trả lời trong 4 giờ làm việc; không trả lời thì leo thang trưởng nhóm (S-14), không tự duyệt | Đồng ý |
| X-10 | trùng (S-12) | Xưởng trả lời trong 4 giờ làm việc; quá hạn Sale quyết, ghi "xưởng không trả lời" | Đồng ý |
| X-19 | trùng (S-08) | Gộp vào nơi ghi chung; hiện ở cả deal và thẻ SX | Đồng ý |
| X-21 | trùng (S-18) | Gộp; Sale chọn "giao thẳng" ở dòng hàng | Đồng ý; người ký nhận với NCC là người mua hoặc khách (đội lắp không ký) |

**Phần Sale – xưởng: đã chốt xong.**

### 3.2 Với đội lắp (`doi-lap.md`, L-01…L-15)

**Đội lắp phản biện Sale → Sale trả lời → chốt [đề xuất]:**

| Mục | Đội lắp nói | Sale trả lời | Chốt |
|---|---|---|---|
| S-08 | Trùng L-02, X-07. (a) "Đội lắp chịu" chỉ khi có biên bản giao nhận đã ký (L-01) hoặc ảnh, không có thì "chưa rõ". (b) Người phân xử không phải Sale | Đồng ý cả hai | Gộp; người phân xử như mục 3.1. **TRÌNH ANH HÙNG** |
| S-11 | Trùng L-06; mỗi lần lắp một thẻ Lắp đặt; Sale hẹn ngày, điều phối chọn đội và buổi | Đồng ý | Gộp S-11 + L-06 + X-08 + K-22 |
| S-12 | "Đội đã có N đơn": đội là nhóm có sức chứa (L-09) | Đồng ý | Phụ thuộc L-09 |
| S-13 | Trùng L-10; **phản đối** "TRÌNH nếu khác công ty" vì đội đã thấy địa chỉ; thêm hỏi phí vận chuyển | Đồng ý | Bỏ TRÌNH, làm ngay (đã sửa S-13) |
| S-18 | Đồng ý; khảo sát thiếu cẩu / tầng / chỗ đỗ mà phát sinh tại chỗ thì bên bán chịu | Đồng ý có điều kiện: phiếu **thiếu ô** → bên bán chịu; phiếu đã ghi đúng mà đội không chuẩn bị → đội chịu; khách khai sai → khách chịu | Chốt ba trường hợp; đội lắp thêm: "đội chịu" chỉ khi dữ liệu phiếu (tầng / thang / cẩu / chỗ đỗ) **hiện trên thẻ Lắp đặt**, chỉ nằm trong phiếu ở deal thì không tính cho đội |
| S-09 | Trùng L-13; tại công trình Sale trả lời trong 1 giờ, quá hạn điều phối làm nếu ≤ ngưỡng anh Hùng chốt, khách không đồng ý sau thì bên bán chịu | Đồng ý; 1 giờ khi xe chờ, 4 giờ khi không có xe chờ | Gộp S-09 + L-13 + K-17; ngưỡng → **TRÌNH ANH HÙNG** |
| S-10 | Xem thẻ Lắp đặt chỉ đọc (ngày, đội, sự cố, trạng thái cổng), không thấy dữ liệu nội bộ (thợ, chi phí xe, phân công) | Đồng ý | Chốt phạm vi xem |

**Sale phản biện đội lắp → đội lắp trả lời → chốt [đề xuất]:**

| Mục | Loại | Sale nói | Đội lắp trả lời / chốt |
|---|---|---|---|
| L-03 | đồng ý | Sale chọn đơn vị mới sau "Trả lệnh"; thẻ mới giá trị trống | Chốt |
| L-04 | đồng ý có điều kiện | Người duyệt mở cổng ưu tiên **kế toán**; Sale chỉ duyệt khi kế toán vắng, có lý do (Sale là người muốn giao nên không tự mở cổng tiền). Hạn 2 giờ: đồng ý | Đội đồng ý; đội chỉ cần một câu trả lời trong 2 giờ. Kế toán sau đó **đồng ý bản Sale**: kế toán duyệt trước, Sale chỉ khi kế toán vắng + lý do, tin gửi cả hai; "khách báo + ảnh UNC" được làm căn cứ, lần đó tính là ghi đè, kế toán xác nhận sau 1 ngày làm việc. **Hết giằng co.** Người trực ngoài giờ (6–7 giờ sáng) → **TRÌNH ANH HÙNG** |
| L-06 | trùng (S-11) | Gộp với X-08, K-22 | Chốt gộp |
| L-07 | đồng ý có điều kiện | Không bắt "bên gây trễ" nhưng bắt "nguyên nhân" (vật tư / lắp / khách dùng sai) để nối bên chịu (S-08); hạn bảo hành ghi trên hợp đồng (S-03) | Đồng ý; thêm lựa chọn "chưa rõ"; "lỗi lắp" chỉ thành đội chịu khi có căn cứ và qua người phân xử. Sale nhận |
| L-08 | đồng ý có điều kiện | Chặn nghiệm thu khi còn đơn làm lại / sự cố mở. Người nghiệm thu với khách = **Sale** (gắn đợt thu cuối); đội bấm "Báo lắp xong" có ảnh | Đồng ý; sau "Báo lắp xong" thẻ sang "Chờ Sale nghiệm thu", việc đội coi là xong; Sale quá N ngày thì nhắc Sale (không treo đội). Sale nhận |
| L-10 | trùng (S-13) | Gộp; Sale nhập địa chỉ lắp + người nhận | Chốt gộp |
| L-13 | trùng (S-09, S-18) + điều kiện | Bảng giá phí tại chỗ đã duyệt; dưới ngưỡng thì khách ký trên máy đội, không chờ Sale; trên ngưỡng mới chờ Sale | Đồng ý mạnh; bảng giá là giá cho khách → **TRÌNH ANH HÙNG**; đội chỉ thấy số theo bảng giá |

**Phần Sale – đội lắp: đã chốt xong.**

### 3.3 Với kế toán (`ke-toan.md`, K-01…K-22)

**Kế toán phản biện Sale → Sale trả lời → chốt [đề xuất]:**

| Mục | Kế toán nói | Sale trả lời | Chốt |
|---|---|---|---|
| Ai chuyển khoản thu (S-01, S-06) | Chỉ kế toán, không để Sale tự chuyển | **Chịu.** Sale bấm "đề nghị chuyển", kế toán chuyển (K-05), có nhật ký, báo hai bên | Chốt |
| S-01 | Trùng K-08; không chuyển lặng lẽ, không sửa đè hoá đơn đã có thu | Đồng ý | Gộp S-01 + K-08 + K-05. **TRÌNH ANH HÙNG** (cách ghi sổ) |
| S-03 | Trùng K-08; hoá đơn đã thu không sửa đè (điều chỉnh K-07 hoặc chuyển thu K-05); đợt đã thu giữ, đợt mới cho phần chênh | Đồng ý; thêm: Hạng mục thẻ SX theo phụ lục (X-03) | Gộp S-03 + K-08 + X-03 |
| S-05 | Trùng K-18; giảm "bồi thường" phải chọn bên chịu (K-15) trước khi trình | Đồng ý | Gộp S-05 + K-18 |
| S-06 | Trùng K-13 + K-06; Sale chỉ đề nghị số giữ / hoàn, giám đốc duyệt, kế toán ghi; hoàn là khoản chi, không dùng phát sinh giảm | Đồng ý | Gộp S-06 + K-13 + K-06 + X-06 |
| S-07 | Hoá đơn phát sinh chưa thu thì trừ thẳng; đã thu thì hoá đơn điều chỉnh trỏ gốc (K-07) | Đồng ý | Chốt |
| S-09 | Trùng K-17 | Đồng ý | Gộp S-09 + K-17 + L-13 |
| S-16 | "Có khoản thu" phải là thu **đã xác nhận** (K-03) | Đồng ý có điều kiện: kế toán xác nhận trong 1 ngày làm việc; quá hạn Sale bàn giao theo ngoại lệ có lý do + nhãn "Chưa xác nhận cọc" (X-20) | Chốt; ngoại lệ → **TRÌNH ANH HÙNG** |
| S-17 | Trùng K-09; kế toán lập / duyệt hoá đơn tách; Sale ghi người mua lúc chốt | Đồng ý | Gộp S-17 + K-09. **TRÌNH ANH HÙNG** (thuế) |
| S-19 | Trùng K-16 / K-14; chi hoa hồng qua sổ chi, có người duyệt; người nhận ngoài công ty cần khấu trừ thuế | Đồng ý | Gộp. **TRÌNH ANH HÙNG** (thuế) |
| S-22 | Đồng ý; kế toán cần đúng số này cho báo cáo doanh số | — | Chốt |

**Sale phản biện kế toán → kế toán trả lời → chốt [đề xuất]:**

| Mục | Loại | Sale nói | Kế toán trả lời / chốt |
|---|---|---|---|
| K-01 | đồng ý | Hết cảnh "Sale ghi thay kế toán" | Chốt. **TRÌNH ANH HÙNG** (quyền) |
| K-03 | đồng ý có điều kiện | Kế toán xác nhận trong 1 ngày làm việc; quá hạn báo giám đốc; Sale thấy trạng thái | Đồng ý ("24 giờ" đổi thành "1 ngày làm việc") |
| K-04 | đồng ý có điều kiện | Sale có nút "Đề nghị đảo" (lý do) trên khoản mình ghi nhầm | Đồng ý; kế toán bấm đảo |
| K-05 | trùng (S-01) | Gộp phần chuyển khoản thu khi đổi bản hiệu lực | Gộp; Sale đề nghị, kế toán bấm (Sale đã xác nhận) |
| K-08 | trùng (S-03, S-01) + điều kiện | Hạng mục thẻ SX phải đi theo phụ lục (X-03), không chỉ hoá đơn | Gộp K-08 + S-01 + S-03 + X-03; đồng ý |
| K-09 | trùng (S-17) | Gộp | Gộp |
| K-11 (b) | đồng ý | Dời hạn đợt đã tới hạn = ghi đè; Sale không tự dời để mở cổng | Chốt |
| K-12 | đồng ý có điều kiện | Kế toán bấm thì báo Sale trước; Sale ghi "khách hẹn trả ngày …"; gộp X-05 | Đồng ý cả hai; gộp X-05, thêm phạm vi thẻ Lắp đặt (theo đội lắp) |
| K-13 | trùng (S-06) + điều kiện | Quyết toán chờ "phần đã làm" của xưởng (hạn 2 ngày) | Gộp K-13 + S-06 + X-06. "Quá hạn 2 ngày = 0" cần xưởng đồng ý — **xưởng đã đồng ý** (mục 3.1, S-06) |
| K-17 | trùng (S-09) | Gộp | Gộp |
| K-18 | trùng (S-05, S-08) | Gộp; người phân xử như đã chốt với xưởng | Gộp K-18 + S-05 + S-08; thêm: khoản trên ngưỡng (anh đặt) thì trình anh. Người phân xử khác công ty: **hai giám đốc cùng chốt, bế tắc thì anh Hùng** (kế toán chọn bản xưởng, Sale nhận). **TRÌNH ANH HÙNG** |

**Phần Sale – kế toán: đã chốt xong.**

### 3.4 Điểm còn giằng co (cho phiên chốt)

Không còn điểm giằng co giữa Sale và ba vai. Hai điểm đã gỡ:
- **Ai duyệt "xin mở cổng"**: kế toán đồng ý bản Sale (kế toán trước, Sale khi kế toán vắng + lý do).
- **Người phân xử khác công ty**: Sale nhận bản xưởng (hai giám đốc cùng chốt, bế tắc thì anh Hùng).

### 3.5 Các việc phải TRÌNH ANH HÙNG sau phản biện

Người phân xử "ai chịu tiền" (cùng công ty: giám đốc; khác công ty: hai giám đốc, bế tắc thì anh; trên ngưỡng: anh) · đổi phạm vi 477 (Sale chỉ đọc) · vai Kế toán · ngưỡng phí tại công trình và bảng giá · ngoại lệ bàn giao khi chưa xác nhận cọc · chuyển khoản thu khi đổi bản hiệu lực · huỷ hợp đồng, quyết toán, hoàn tiền · thuế (tách hoá đơn, hoa hồng) · người trực duyệt mở cổng ngoài giờ.
