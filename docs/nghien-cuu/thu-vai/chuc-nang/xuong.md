# Chức năng vai xưởng cần (quản đốc xưởng / thợ xưởng)

Vòng tranh luận 5, ngày 04/12/2026. Vai: quản đốc xưởng ("Thử Sản Xuất"). Không code, không commit, không tạo dữ liệu dev.
Nguồn: ca xưởng làm chủ (4, 5, 16, 20, 21, 22, 23), ca xưởng tham gia (1, 2, 3, 7, 9, 13, 14, 17, 24, 25, 27, 29), báo cáo thử vai xưởng
`../xuong.md`, `../ca/bai-hoc.md` (H1–H10), `../ca/bai-hoc-2.md` (M1–M12, mục 5).
Đối chiếu mã: `viec/pkmax-bit` f624363 (đã có 460–471, 475–477); nhánh `not-tien` đang làm 480–484 (tiền, công nợ, tin gấp cho tin tiền + 467).
Mọi thoả thuận là **[đề xuất]**.

Chữ viết tắt cột "Đã có": **Có** · **Một phần** (nêu phần còn thiếu) · **Đang làm** (nhánh) · **Chưa**.

## 1. Danh mục

| Mã | Tên chức năng | Làm gì | Giải ca nào | Đã có / đang làm / chưa có | Đụng gì | Vai khác phải làm gì |
|---|---|---|---|---|---|---|
| X-01 | **Ghi chú cho xưởng** riêng, không chép mô tả deal; tiêu đề thẻ SX tự sinh | Lúc bàn giao, Sale viết ô "Ghi chú cho xưởng" (kỹ thuật, lưu ý lắp). Thẻ SX chỉ nhận ô đó + tên viết tắt khách + địa chỉ lắp; tiêu đề thẻ SX = phân loại + tên viết tắt (không SĐT). Mô tả deal không chép sang | 9, 13 (lộ "đã ghi phát sinh 12 tr"), 4, thử vai lỗ 1–2 ("đã cọc 30 tr", SĐT trong tiêu đề) → xưởng không còn đọc tiền / SĐT, không tin nhầm "đã cọc" | **Chưa** (bai-hoc-2 5.1 #8 "không chép ghi chú có tiền": làm được ngay) | Dữ liệu khách sang công ty khác — là **siết** (bớt cái xưởng thấy), không cần trình | **Sale**: thêm một ô phải viết khi bàn giao |
| X-02 | **Hạng mục kỹ thuật đi xuyên chuỗi** | Dòng hàng có trường: kích thước / số đo (người đo, ngày đo), màu / mã vật liệu, ảnh mẫu. Thẻ SX và thẻ Lắp đặt hiện các trường này (không giá). Checklist "đối chiếu mã" bắt nhập mã thật đã dùng; khác mã lệnh thì cảnh báo | 4 (sai màu), 5 (hai đơn giống hệt nhau), 21 (Sale đo sai), 29 | **Chưa** (bai-hoc-2 5.1 #10 số đo / mã màu là trường) | Không | **Sale**: nhập số đo, màu, ảnh mẫu khi lập dòng hàng; **đội lắp**: đối chiếu trước khi lắp |
| X-03 | **Hạng mục thẻ SX theo đơn hàng đang hiệu lực** | Thẻ SX luôn đọc hạng mục của đơn / hoá đơn đang hiệu lực. Đổi hạng mục sau bàn giao → dòng bị bỏ hiện gạch ngang, dòng thêm hiện "mới", báo phụ trách thẻ + quản đốc | 29 (xưởng cầm tủ áo đã bỏ), 20, 13 | **Chưa** (5.1 #8; "bản hiệu lực" cần A: TRÌNH) | Cách ghi sổ hợp đồng (A) → **TRÌNH ANH HÙNG** phần "bản hiệu lực"; phần đọc đơn mới nhất làm được ngay | **Sale**: chốt bản hiệu lực; **kế toán**: hoá đơn điều chỉnh |
| X-04 | **Bớt / bỏ hạng mục lan xuống xưởng** | Sale ghi phát sinh giảm thì chọn **dòng hàng / đơn SX con** bị bỏ. Hệ thống: gạch hạng mục, báo xưởng (không số tiền), yêu cầu vật tư của dòng đó → "tạm dừng", đơn SX con → "tạm dừng chờ xưởng ghi phần đã làm", rút hạn +N ngày của phát sinh tăng tương ứng | 13 (bớt tủ trên), 20 (bỏ tủ áo) | **Chưa** (5.1 #7) | Không (báo + tạm dừng) | **Sale**: chọn dòng khi ghi giảm |
| X-05 | **Tạm dừng lệnh** (một trạng thái cho mọi lý do) | Sale / kế toán / quản trị bấm "Tạm dừng" trên deal kèm lý do (chờ cọc, khách hoãn, bớt, huỷ). Thẻ SX hiện dải đỏ, **Kanban có nhãn "Dừng"**, không chuyển cột tới, không tạo yêu cầu vật tư; yêu cầu chờ mua → "tạm dừng", báo người mua. Báo quản đốc + phụ trách thẻ. Mở lại thì tự hết | 2, 9, 13, thử vai (deal xoá) | **Một phần**: 468 khoá khi deal **xoá / huỷ** và **cùng công ty**. Chưa: lý do khác (chờ cọc, hoãn, bớt), thẻ **công ty khác**, nhãn trên Kanban | Chặn bàn giao khi chưa cọc = cổng tiền (vòng 3 H) → **TRÌNH ANH HÙNG**; tạm dừng thẻ công ty khác = dữ liệu giữa công ty → **TRÌNH** | **Kế toán**: bấm tạm dừng khi chưa thấy cọc; **Sale**: mở lại |
| X-06 | **Ghi "phần đã làm" khi dừng / huỷ / bớt** (chi phí dở dang) | Khi thẻ SX bị tạm dừng / huỷ, quản đốc điền: công đoạn đã qua, vật tư đã dùng (chọn từ yêu cầu đã về), số công, chi phí ước tính. Gửi bên bán; bên bán **nhận / phản bác**; kế toán thấy thành dòng "chi phí dở dang" của dự án | 2 (làm 50% rồi khách huỷ), 13 (cắt 4/6 tấm), 20, 9 | **Chưa** | Tiền giữa công ty, cách ghi sổ (B, J) → **TRÌNH ANH HÙNG** | **Sale / bên bán**: nhận hoặc phản bác trong N ngày; **kế toán**: đối soát |
| X-07 | **Bên gây ra / bên chịu** tách riêng, có phản bác | Một ô dùng chung cho phát sinh, sự cố, gia hạn, đề nghị đổi hạn: khách / Sale (bên bán) / xưởng / đội lắp / nhà cung cấp / nhà xe. Bên bị ghi được báo, **trả lời ngay trên dòng đó**; trạng thái "Đang tranh chấp → Đã chốt" do người chốt bấm | 4, 17, 21, 22, 24, 26, thử vai (sự cố xưởng bị ghi "khách") | **Một phần**: 465 bắt chọn bên khi gia hạn theo phát sinh (khách / nội bộ / bên thứ ba). Chưa: tách xưởng / Sale / đội lắp; phản bác; người chốt | Người phân xử, tiền (B, F) → **TRÌNH ANH HÙNG** | **Mọi vai**: chọn bên khi ghi; bên bị ghi trả lời; **người chốt** (chưa có) |
| X-08 | **Đơn làm lại / bảo hành có loại** | Từ thẻ SX (kể cả đã kết thúc): chọn loại **Phát sinh khách / Làm lại / Bảo hành**, chọn **hạng mục** cần làm, bên gây ra (X-07), hạn; đơn có **đợt lắp riêng** (ngày lắp + hạng mục), không mang ngày lắp cũ. Bảo hành không tính tiền khách | 4, 7, 21, 22, 24, 25, 14 | **Một phần**: 475 dời đủ thẻ cách 3 bước (đơn con không kẹt ngày). Chưa: loại, hạng mục, bên, đợt lắp riêng | Bảo hành miễn phí, mô hình nhiều lần lắp (D, F) → **TRÌNH ANH HÙNG** | **Đội lắp**: lên lịch đợt; **Sale**: duyệt bên chịu |
| X-09 | **Gia hạn qua ngày lắp thành đề nghị** | Xưởng gia hạn thẻ SX mà hạn mới sau (ngày lắp − ngày giao) thì không lưu thẳng: thành **đề nghị dời ngày lắp** gửi Sale, tin gấp. Sale duyệt → cả chuỗi đổi; từ chối → xưởng phải giữ hạn | 22, 4, thử vai lỗ 5 | **Một phần**: 467 báo Sale; **Đang làm** (480–484): tin 467 thành gấp. Chưa: biến thành đề nghị | Đổi luật ai quyết ngày lắp (D4) → **TRÌNH ANH HÙNG** | **Sale**: phải trả lời trong hạn |
| X-10 | **Sale kéo ngày lắp sớm hơn ngày xưởng xong cần xưởng đồng ý** | Ngày lắp mới < ngày hoàn thiện + ngày giao → thành **đề nghị** gửi quản đốc (tin gấp); quản đốc đồng ý (cam kết xong sớm) hoặc từ chối kèm ngày sớm nhất làm được | 4 (Sale kéo 17/12 → 10/12, xưởng không được hỏi), thử vai lỗ 3 | **Một phần**: 466 báo đỏ ở màn xem trước của Sale. Chưa: thành đề nghị, xưởng không được báo khi thẻ chưa phụ trách | Đổi luật ai quyết ngày lắp → **TRÌNH ANH HÙNG** | **Sale**: chờ xưởng trả lời (có hạn trả lời) |
| X-11 | **Quản đốc thấy đơn mua của thẻ mình** | Trên thẻ SX, mỗi yêu cầu vật tư hiện: đơn mua, nhà cung cấp, ngày hẹn giao, đã về bao nhiêu (**không giá**). Tin đặt / về / huỷ / đổi ngày hẹn gửi **phụ trách thẻ** (không chỉ người tạo yêu cầu). Yêu cầu tự tạo lúc bàn giao có **ngày cần** = ngày hoàn thiện | 16, 20, 23 | **Chưa** (5.1 #6, #9; quyền `kho.xem` đã có, thiếu màn) | Không (không giá) | **Người mua**: cập nhật ngày hẹn giao |
| X-12 | **Đơn mua sửa được khi có biến** | Huỷ đơn mua → yêu cầu về **"tạm dừng"** (không về "chờ mua") + báo phụ trách thẻ. Đơn đã gửi sửa được ngày hẹn giao (bắt lý do, báo xưởng). NCC giao sai: "đổi hàng / giao lại" giữ đơn. Xưởng không huỷ được yêu cầu đã đặt thì gửi **đề nghị huỷ** cho người mua | 20, 23 | **Chưa** (5.1 #9) | "Trả NCC / kho dư / NCC bồi thường" (G) → **TRÌNH ANH HÙNG**; phần trạng thái + báo làm được ngay | **Người mua** (vai chưa có — G) |
| X-13 | **Chi phí lỗi xưởng tách khỏi chi phí bên bán** | Yêu cầu mua lại gắn sự cố (cờ "lỗi nội bộ"); ghi hao hụt vật tư hỏng. Xưởng là công ty riêng: chi phí lỗi vào sổ xưởng, không vào lãi gộp bên bán; bên bán chỉ thấy **giá đặt xưởng trọn gói** + phát sinh có bên chịu | 22, 27, 17 | **Chưa** | Tiền, ai thấy số giữa công ty (B, J) → **TRÌNH ANH HÙNG** | **Kế toán**: hai sổ; **Sale**: nhập giá đặt xưởng |
| X-14 | **Tem kiện + biên bản giao nhận lúc bốc xe** | Vào "Hoàn thành – đóng gói", xưởng in tem (số thẻ Lắp đặt + tên viết tắt khách + kiện x/y). Lúc bốc xe một màn chung: xưởng tick hạng mục + ảnh, đội lắp đối chiếu và ký. Chưa ký thì thẻ Lắp đặt không sang cột vận chuyển. Ký rồi: thiếu hàng ở công trình là đội chịu (trừ "kiện nguyên"); hạn 2 giờ ghi thiếu / trầy, nhắc trước 30 phút | 5 (tráo hàng), 7, 24 | **Chưa**. Có liên quan: 471 sự cố "thiếu / sai hàng" báo quản đốc (chưa bấm thật) | Ranh giới trách nhiệm tiền xưởng ↔ đội lắp → **TRÌNH ANH HÙNG** | **Đội lắp**: ký nhận, có hạn ghi thiếu |
| X-15 | **Người nhận lệnh và tin không rơi vào khoảng trống** | Bàn giao bắt chọn người nhận ở xưởng hoặc dùng người mặc định; thẻ chưa có phụ trách thì **mọi tin** của thẻ (đổi ngày lắp, đổi hạng mục, bớt, deal dừng) gửi quản đốc. Bỏ tin "đã tiếp nhận" gửi chính người vừa bấm | 4, 5, 13, 16, 29, thử vai (quản đốc 1 tin cả buổi) | **Một phần**: 466 báo quản đốc khi lệnh mới chưa phụ trách; 477 Sale theo dõi thẻ cùng công ty. Chưa: các tin sau đó khi thẻ vẫn trống (5.1 #6) | Không | Không |
| X-16 | **Chặn nhảy cóc và kết thúc vội** | Chuyển cột nhảy > 1 cột: hỏi lại. Vào cột "Hoàn thành": liệt kê việc chưa xong + vật tư chưa về, hỏi lại (không chặn cứng). Việc tạo tay đặt được "chặn chuyển cột" và "cần minh chứng". Lùi cột bắt lý do, báo Sale khi thẻ đã kết thúc được mở lại | 1, 4, 5, 7, thử vai (1 bấm từ cột đầu tới kết thúc) | **Chưa** | Không | Không |
| X-17 | **Màn của xưởng: Dự án, Hạn, Kanban** | Trang Dự án / Hạn cho quản đốc: liệt kê dự án có thẻ của mình; Hạn có **ngày xưởng xong** và **ngày lắp**. Kanban có nhãn "Dừng", "Chờ cọc", "Sau ngày lắp" | thử vai lỗ 8, 9; 2, 13 | **Chưa** | Không (chỉ thẻ mình xem được) | Không |
| X-18 | **Màn điện thoại cho thợ** | Nút "Tiếp nhận" và ngày lắp ở đầu thẻ (ngoài tab); ô tích ≥ 44 px; checklist giữ con trỏ sau khi thêm; nút "Chụp ảnh" minh chứng; nút chuyển cột hiện sẵn trên thẻ Kanban (không cần rê chuột); chữ theo vai (không "lead / deal / SĐT") | thử vai (mục 3.2 lỗ 20–28, 32) | **Chưa** (nhánh giao diện 460–471 làm "chữ theo vai" một phần, chưa thấy trên thẻ SX) | Không | Không |
| X-19 | **Kênh hai phía cho tranh chấp** | Bình luận trên thẻ SX có ô "gửi phía bán": báo phụ trách deal; Sale trả lời thì báo phụ trách thẻ SX. Phần "Sổ rủi ro" của deal gắn thẻ SX thì xưởng xem được phần đó | 4, 9, 13, thử vai (mỗi bên ghi một nơi) | **Chưa** | Xưởng xem một phần sổ deal = dữ liệu giữa công ty → **TRÌNH ANH HÙNG** | **Sale**: đọc và trả lời |
| X-20 | **Dòng "Cọc: đã / chưa xác nhận"** trên thẻ SX | Không số tiền. Kế toán xác nhận cọc → thẻ SX đổi dòng; bàn giao khi chưa xác nhận thì thẻ mang nhãn "Chưa xác nhận cọc" | 9, 2 | **Chưa** (vòng 3 TRÌNH H) | Xưởng thấy trạng thái tiền của bên bán → **TRÌNH ANH HÙNG** | **Kế toán**: xác nhận cọc đúng hạn |
| X-21 | **Thiết bị giao thẳng công trình** | Dòng "thiết bị / mua ngoài" chọn "giao thẳng": nhận hàng gắn thẻ Lắp đặt, không về kho xưởng; xưởng chỉ thấy trạng thái. **Người ký nhận với NCC là người mua hoặc khách (có ảnh)**; đội chỉ lắp; đội nhận thay thì dùng chung biên bản L-01 (sửa sau phản biện của đội lắp) | 16 | **Chưa** (G) | Quyền thu mua, nhận hàng ngoài kho → **TRÌNH ANH HÙNG** | **Người mua** hoặc **khách**: ký nhận ở công trình |

## 2. Thứ tự xưởng muốn (không trình trước, trình sau)

1. Làm được ngay, xưởng thấy ngay: **X-01, X-15, X-11** (phần không giá), **X-04** (báo + tạm dừng), **X-16**, **X-17**, **X-18**, X-03 (đọc đơn mới nhất).
2. Cần trình nhưng giải nhiều ca nhất: **X-07** (bên chịu, 7 ca), **X-05 + X-06** (dừng và phần đã làm, 4 ca), **X-08** (làm lại / bảo hành, 7 ca).
3. Còn lại: X-09, X-10 (đổi luật ai quyết ngày lắp), X-12, X-13, X-14, X-19, X-20, X-21.

## 3. Phản biện

### 3.1 Với đội lắp (`doi-lap.md`, L-01…L-15)

**Đội lắp phản biện xưởng → xưởng trả lời:**

| Chức năng xưởng | Đội lắp nói | Xưởng trả lời | Chốt |
|---|---|---|---|
| X-14 | Trùng L-01 | Đồng ý gộp, L-01 là mã chính | **Gộp vào L-01** |
| X-07 | Trùng L-02, S-08; điều kiện: tách "cần xưởng xử lý" khỏi "bên gây ra" | Có, xưởng muốn ô riêng (ca 21: Sale đo sai nhưng xưởng làm lại) | **Gộp X-07 + L-02 + S-08**, ba ô: mức · cần xưởng · bên gây ra |
| X-08 | Trùng một phần L-06, L-07; điều kiện: đợt có thẻ Lắp đặt ngày riêng; thẻ bảo hành đang mở xem được SĐT | Đồng ý cả hai; SĐT là dữ liệu khách → TRÌNH | **Đồng ý có điều kiện** |
| X-16 | Đồng ý, áp cả thẻ Lắp đặt (L-08) | Đồng ý gộp phần chặn kết thúc khi còn làm lại / sự cố mở | **Gộp X-16 + L-08** (phần chặn) |
| X-02 | Đồng ý có điều kiện: đội chỉ đối chiếu ở giao nhận, không đo lại | Đồng ý: đo là việc Sale / khảo sát | **Đồng ý có điều kiện** |
| X-21 | **Phản đối**: ai ký nhận hàng NCC tại công trình? | Chấp nhận: người mua hoặc khách ký (có ảnh), đội chỉ lắp; đội nhận thay thì dùng biên bản L-01 | **Sửa X-21** (đã sửa bảng trên) |
| X-10 | Đồng ý, cùng tinh thần L-15 | — | **Đồng ý** |

**Xưởng phản biện đội lắp:**

| Chức năng đội lắp | Xưởng nói | Đội lắp trả lời | Chốt |
|---|---|---|---|
| L-01 | Đồng ý có điều kiện: tem in tự động; "kiện nguyên" do **xưởng** đánh dấu lúc đóng gói (ảnh niêm phong), đội không tự khai | Đồng ý cả ba (chụp ảnh cần màn điện thoại X-18) | **Đồng ý có điều kiện** |
| L-02 | Đồng ý có điều kiện: xưởng xác nhận / phản bác "cần xưởng" trong hạn (vd. 4 giờ làm việc); nút "Tạo đơn làm lại" do xưởng bấm; bên gây ra = đội thì đơn làm lại ghi bên chịu = đội | Đồng ý 4 giờ làm việc, nút do xưởng bấm; quá hạn thì báo quản đốc + Sale, **không** tự coi là xưởng nhận lỗi; bên chịu = đội chỉ khi có căn cứ (biên bản L-01 hoặc ảnh) | **Đồng ý có điều kiện** |
| L-05 | Đồng ý có điều kiện: hàng chở về xưởng qua **biên bản ngược** (đội giao, xưởng kiểm, ký, ảnh); thẻ SX có trạng thái "hàng chở về" | Đồng ý, thêm vào L-05 | **Đồng ý có điều kiện** |
| L-12 | Đồng ý có điều kiện: bên chịu = xưởng thì thành khoản trừ phải trả xưởng, xưởng được báo và phản bác (X-07), không trừ thẳng | Đồng ý (đối xứng: đội lắp cũng vậy) | **Đồng ý có điều kiện** |
| L-15 | Đồng ý có điều kiện: xưởng duyệt trong 2 giờ; **quá hạn giữ lịch cũ**, không coi như đồng ý | Đồng ý, một ngoại lệ: lý do "khách hoãn" đã được Sale xác nhận thì lịch đổi ngay, xưởng chỉ được báo | **Đồng ý có điều kiện**; xưởng nhận ngoại lệ, thêm: xe đã rời xưởng thì đi "Giao không thành" (L-05) |
| L-03 | Đồng ý (xưởng tự sửa bàn giao nhầm khi đơn vị chưa tiếp nhận) | — | **Đồng ý** |

### 3.2 Với Sale (`sale.md`, S-01…S-22)

**Xưởng phản biện Sale:**

| Chức năng Sale | Xưởng nói | Sale trả lời | Chốt |
|---|---|---|---|
| S-04 | Đồng ý có điều kiện + trùng X-03 / X-04: nút xác nhận của xưởng có hạn trả lời; "Đã làm phần cũ" tự sinh dòng "phần đã làm" (X-06) mà bên bán nhận / phản bác trong N ngày, quá hạn coi như nhận | Đồng ý, gộp vào X-03; hạn "Đã nhận" 1 ngày làm việc; "phần đã làm" quá hạn coi như bên bán nhận **có điều kiện**: hạn bên bán 2 ngày làm việc và dòng phải có minh chứng (ảnh / số tấm / công đoạn) | **Gộp vào X-03**; đồng ý điều kiện minh chứng + 2 ngày |
| S-07 | Trùng X-04 + X-06, gộp; thêm: giảm chọn được dòng hàng / đơn con, yêu cầu vật tư của dòng đó tự "tạm dừng" | Đồng ý gộp X-04 + X-06; giảm chọn dòng / đơn con; vật tư tự "tạm dừng" | **Gộp vào X-04 + X-06** |
| S-08 | Trùng X-07, đồng ý; điều kiện về **người phân xử**: không phải Sale, không phải quản đốc; xưởng khác công ty thì không để giám đốc bên bán chốt một mình | Đồng ý; người phân xử: cùng công ty → giám đốc công ty; khác công ty → quản trị hệ sinh thái hoặc hai giám đốc cùng ký; TRÌNH | **Gộp X-07 + L-02 + S-08 + K-15**; người phân xử **TRÌNH ANH HÙNG** |
| S-10 | **Phản đối một nửa**: xem chỉ-đọc thì đồng ý; 477 đang cho Sale **xem + sửa** thẻ SX cùng công ty — xưởng phản đối phần sửa; phương án: "theo dõi" chỉ đọc + bình luận, muốn đổi thì qua đề nghị | Đồng ý phương án xưởng: "theo dõi" = chỉ đọc + bình luận; muốn đổi thì qua đề nghị; ghi rằng 477 hiện cho xem + sửa → cần đổi phạm vi, TRÌNH | **Đồng ý**: Sale chỉ đọc; đổi phạm vi của 477 **TRÌNH ANH HÙNG** |
| S-12 | Đồng ý có điều kiện: báo đỏ "sớm hơn xưởng xong" thì thành đề nghị cho quản đốc (X-10); Sale giữ quyền quyết khi xưởng không trả lời trong hạn | Đồng ý có điều kiện: xưởng trả lời trong **4 giờ làm việc** (khách đang chờ chốt ngày); quá hạn Sale quyết, hệ thống ghi "xưởng không trả lời" | **Gộp S-12 (phần đỏ) + X-10**; xưởng nhận hạn 4 giờ |
| S-16 | Đồng ý có điều kiện: bàn giao khi chưa có cọc thì thẻ SX mang nhãn "Chưa xác nhận cọc" (X-20), xưởng được chưa đặt mua vật tư mà không bị tính trễ | Đồng ý; điều kiện: hạn thẻ SX tự lùi theo số ngày chờ cọc, Sale được báo để báo khách | **Đồng ý có điều kiện**; gộp X-20 + K-03 + K-12 |
| S-06 | Đồng ý; điều kiện: quyết toán không chốt khi xưởng chưa ghi "phần đã làm" (hạn 2 ngày, quá hạn chốt theo số 0) | Đồng ý, hạn 2 ngày cho "phần đã làm", quá hạn chốt theo số 0 | **Đồng ý** |
| S-11 | Trùng X-08 (đợt lắp riêng), gộp | Đồng ý gộp X-08 (và L-06, K-22) | **Gộp X-08 + S-11 + L-06 + K-22** |

**Sale phản biện xưởng → xưởng trả lời:**

| Chức năng xưởng | Sale nói | Xưởng trả lời | Chốt |
|---|---|---|---|
| X-01 | Đồng ý có điều kiện: Sale không gõ hai lần — ô gợi ý sẵn từ trường kỹ thuật của dòng hàng (X-02), không từ mô tả deal; tiêu đề tự sinh đồng ý | Đồng ý | **Đồng ý có điều kiện** |
| X-02 | Đồng ý (Sale nhận số đo có tên); điều kiện: xưởng bấm "đã đọc số đo" trước khi cắt | Đồng ý; gộp nút này vào bước "Tiếp nhận" (một lần bấm, ghi người + giờ) | **Đồng ý có điều kiện** |
| X-05 | Trùng S-06 (phần tạm dừng) + K-12; điều kiện: lý do "khách" chỉ Sale / quản lý bán bấm "Chạy lại"; "chờ cọc" của kế toán báo Sale; dừng quá 7 ngày nhắc Sale | Đồng ý cả ba | **Gộp X-05 + S-06 (tạm dừng) + K-12** |
| X-09 | Đồng ý có điều kiện: Sale trả lời trong 4 giờ làm việc; không trả lời thì leo thang trưởng nhóm (S-14), không tự duyệt | Đồng ý | **Đồng ý có điều kiện**, TRÌNH (D4) |
| X-19 | Trùng S-08 (nơi ghi chung), gộp; hiện ở cả deal lẫn thẻ SX | Đồng ý | **Gộp vào S-08 / X-07** |
| X-21 | Trùng S-18; Sale chọn "giao thẳng" ngay ở dòng hàng | Đồng ý; người ký nhận là người mua hoặc khách (đội lắp phản đối đội ký) | **Gộp X-21 + S-18** |

### 3.3 Với kế toán (`ke-toan.md`, K-01…K-22)

**Kế toán phản biện xưởng → xưởng trả lời:**

| Chức năng xưởng | Kế toán nói | Xưởng trả lời | Chốt |
|---|---|---|---|
| X-05 | Trùng K-12, gộp; "chờ cọc" chỉ gỡ khi kế toán xác nhận cọc (K-03) hoặc người duyệt ngoại lệ, Sale không tự gỡ | Đồng ý | **Gộp X-05 + K-12** |
| X-06 | Đồng ý có điều kiện: số xưởng là **đề nghị**; bên bán nhận → dòng phải trả xưởng (K-14); phản bác → "đang tranh chấp", người phân xử chốt (K-18); chưa chốt thì không ghi phải trả | Đồng ý; thêm: bên bán trả lời trong **48 giờ**, quá hạn tự lên người phân xử | **Đồng ý có điều kiện** |
| X-07 | Trùng K-15; phản bác có hạn (vd. 48 giờ), quá hạn tự lên người phân xử | Đồng ý | **Gộp X-07 + L-02 + S-08 + K-15** |
| X-13 | Trùng K-16; cùng công ty thì vẫn vào lãi gộp dự án nhưng có cờ "lỗi xưởng" | Đồng ý | **Gộp vào K-16** |
| X-20 | Trùng K-03 + K-12; kế toán nhận xác nhận cọc trong 24 giờ (sau đổi thành **1 ngày làm việc**, quá hạn báo giám đốc) | Đồng ý | **Gộp X-20 + K-03 + K-12** |
| X-12 | Trùng phần huỷ đơn của K-21; thêm giảm phải trả NCC trỏ đơn mua | Đồng ý | **Gộp X-12 + K-21** |

**Người phân xử "ai chịu"** (giằng co): kế toán đề nghị giám đốc công ty bán chốt dưới ngưỡng, trên ngưỡng trình anh Hùng. Xưởng: **cùng công ty** thì đồng ý; **xưởng khác công ty** thì không để giám đốc bên bán chốt một mình (vừa là bên bị đòi vừa phân xử) → hai giám đốc cùng chốt; không thống nhất hoặc trên ngưỡng → anh Hùng (hoặc quản trị hệ sinh thái được anh giao). **Chưa chốt → TRÌNH ANH HÙNG**, hai phương án.

**Xưởng phản biện kế toán:**

| Chức năng kế toán | Xưởng nói | Kế toán trả lời | Chốt |
|---|---|---|---|
| K-14 | Đồng ý có điều kiện: xưởng thấy **trạng thái** khoản đòi của mình (chờ nhận / đã nhận / tranh chấp / đã trả, đã trừ bao nhiêu) | Đồng ý: xưởng thấy trạng thái và số khoản đòi / bị trừ của mình | **Đồng ý có điều kiện** |
| K-16 | Đồng ý có điều kiện: giá đặt xưởng do xưởng báo, hai bên chốt lúc bàn giao; bên bán không sửa đơn phương; đổi sau bàn giao là phụ lục hai bên | Đồng ý: giá đặt xưởng hai bên chốt lúc bàn giao; đổi sau đó qua phụ lục, xưởng xác nhận | **Đồng ý có điều kiện** |
| K-11 (a) | Đồng ý có điều kiện: thẻ "tạm dừng — chờ cọc" thì ngày hoàn thiện dời theo số ngày chờ (bên trễ = khách / bên bán), xưởng không bị tính trễ, được chưa đặt mua vật tư | Đồng ý: thẻ "chờ cọc" thì ngày hoàn thiện dời theo số ngày chờ (bên trễ = khách / bên bán), xưởng được chưa đặt mua | **Đồng ý có điều kiện** |
| K-08 | Đồng ý có điều kiện: phụ lục đổi hạng mục sau bàn giao qua xưởng xác nhận (S-04, X-03); phần đã làm theo bản cũ thành đề nghị X-06 | Đồng ý; gộp K-08 + S-01 + S-03 + S-04 + X-03, nối X-06 | **Gộp K-08 + S-01 + S-03 + S-04 + X-03** |
| K-21 | Đồng ý; thêm "đề nghị huỷ yêu cầu đã đặt" từ xưởng tới người mua (X-12) | Đồng ý thêm "đề nghị huỷ yêu cầu đã đặt"; gộp với X-12 | **Gộp X-12 + K-21** |


**Hạn "phần đã làm"** (kế toán hỏi lại đề xuất S-06 của Sale): xưởng **chịu** nộp trong 2 ngày, quá hạn tính = 0, với điều kiện 2 ngày **làm việc**, tính từ lúc tin "tạm dừng / huỷ" tới quản đốc, nhắc trước khi hết hạn 4 giờ. **Chốt.**

### 3.4 Còn giằng co (để phiên tranh luận chốt)

| Điểm | Các bản | Ghi |
|---|---|---|
| Người phân xử "ai chịu" khi xưởng khác công ty | Xưởng + kế toán: hai giám đốc cùng chốt; bế tắc / trên ngưỡng → anh Hùng hoặc quản trị hệ sinh thái được anh giao. Sale: quản trị hệ sinh thái (hoặc hai giám đốc cùng ký) | Chỉ khác thứ tự; xưởng ưu tiên hai giám đốc trước. **TRÌNH ANH HÙNG** |
| Ngưỡng tiền cho người phân xử / người duyệt | Chưa ai đưa số | **TRÌNH ANH HÙNG** |

### 3.5 Tổng kết gộp (chức năng xưởng sau phản biện)

| Mã xưởng | Gộp vào / còn riêng |
|---|---|
| X-01, X-02, X-04, X-06, X-09, X-10, X-11, X-15, X-16, X-17, X-18 | Còn riêng (X-04 nhận S-07; X-06 nhận S-07 phần đòi; X-10 nhận S-12 phần đỏ; X-16 nhận L-08 phần chặn) |
| X-03 | Gộp K-08 + S-01 + S-03 + S-04 |
| X-05 | Gộp S-06 (phần tạm dừng) + K-12 |
| X-07 | Gộp L-02 + S-08 + K-15 (+ X-19) |
| X-08 | Gộp S-11 + L-06 + K-22 (+ L-07 phần bảo hành) |
| X-12 | Gộp K-21 |
| X-13 | Gộp K-16 |
| X-14 | Gộp vào L-01 |
| X-19 | Gộp vào S-08 / X-07 |
| X-20 | Gộp K-03 + K-12 |
| X-21 | Gộp S-18 |
