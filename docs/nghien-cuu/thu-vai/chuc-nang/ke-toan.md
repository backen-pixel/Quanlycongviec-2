# Chức năng vai Kế toán cần (vòng 5)

Ngày 04/12/2026. Vai: kế toán. Không code, không commit, không tạo dữ liệu dev.

Nguồn:
- ca làm chủ: 9, 10, 17, 18, 19, 27, 28;
- ca tham gia: 1, 2, 3, 4, 6, 7, 11, 12, 13, 16, 20, 22, 23, 24, 26, 29, 30;
- `../ke-toan.md` (lỗ 1–17, G1–G5, S1–S8);
- `../ca/bai-hoc.md`, `../ca/bai-hoc-2.md`;
- đặc tả nháp `docs/modules/tai-chinh-ke-toan.md` (mã KT, Q-KT).

Cột "Đã có / đang làm / chưa có":
- đối chiếu mã trên `viec/pkmax-bit` tới 477;
- "làm ngay #n" là số thứ tự trong danh sách "làm được ngay" ở `bai-hoc.md` / `bai-hoc-2.md` mục 5.1;
- "đang làm (480–484)" lấy theo `sale.md`, `xuong.md`, `doi-lap.md` của vòng này (nhánh tiền / CRM: `480_chan_xoa_deal_con_tien`, thợ nhắc đợt quá hạn, tin tiền gấp). Kế toán **chưa đọc mã** các nhánh đó: trên `viec/pkmax-bit` chưa có file 480+.

Mọi thứ dưới đây là **[đề xuất]**.

## 1. Bảng chức năng

| Mã | Tên chức năng | Làm gì | Giải ca nào | Đã có / đang làm / chưa có | Đụng gì | Vai khác phải làm gì |
|---|---|---|---|---|---|---|
| K-01 | **Vai mẫu Kế toán** | Quản trị gán vai "Kế toán" cho một người. Vai này thấy hoá đơn, khoản thu, công nợ, đợt thanh toán của **mọi deal trong công ty mình**; ghi / xác nhận / đảo khoản thu. **Không** sửa thẻ, không đổi cột. Mỗi lần xem ghi nhật ký | 1, 2, 3, 9, 10 và mọi ca có tiền. Ca 9, 10 hôm nay **không bắt đầu được** vì kế toán vai Nhân viên không thấy deal (403) | Chưa có. Cột `phan_he = 'ke_toan'` (276) có sẵn, chưa có vai mẫu | Quyền · **TRÌNH ANH HÙNG** (Q-KT2) | Sale: thôi "ghi thay kế toán" |
| K-02 | **Sổ tiền của deal** | Một tab trên deal, cho người có quyền xem tiền: mọi lần lập / sửa / huỷ hoá đơn, ghi / xoá / đảo thu, sửa đợt, dời hạn đợt, ghi đè cổng, phát sinh có phí / giảm. Có người, giờ, lý do, trước / sau | 3, 6, 9, 19, 29; S2 ở `../ke-toan.md` | Một phần: 461 ghi nhật ký thu / đợt, 460 ghi dòng ghi đè lên deal. Nhưng nhật ký chỉ người có "nhat_ky.xem" đọc được; dòng thời gian deal không có tiền | Quyền xem nhật ký · **TRÌNH ANH HÙNG** | Không |
| K-03 | **Khoản thu hai trạng thái: "khách báo" / "đã xác nhận"** | Sale ghi "khách báo đã chuyển" kèm ảnh UNC: hiện trên deal, **không tính vào cổng**. Kế toán đối chiếu sao kê rồi bấm "Xác nhận" (mã giao dịch); lúc đó mới tính đã thu. Kế toán xác nhận trong 24 giờ; quá hạn thì báo kế toán | 9 (gốc cự lộn), 1, 6; KT9 | Chưa có (`khoan_thu` không có cột trạng thái) | Cách ghi sổ · **TRÌNH ANH HÙNG** | Sale: đính ảnh UNC, chờ xác nhận mới báo khách (Sale đã đồng ý, `../ke-toan.md` 7.3) |
| K-04 | **Đảo khoản thu thay cho xoá** | Khoản thu sai thì ghi một bút âm có lý do, trỏ dòng gốc, mỗi dòng đảo một lần. **Chỉ kế toán / giám đốc** đảo. Bỏ nút "Xoá" khoản thu | 3 (Sale ghi rồi tự xoá thu tiền mặt), 1a, 1b ở `../ke-toan.md` mục 7; KT2 | Một phần: 461 giữ đủ dòng đã xoá trong nhật ký. **Vẫn xoá cứng**, Sale vẫn xoá được | Cách ghi sổ, quyền · **TRÌNH ANH HÙNG** (luật "không xoá cứng tiền" đã duyệt; ai đảo thì trình) | Sale: mất quyền xoá thu (Sale đã đồng ý) |
| K-05 | **Chuyển khoản thu sang hoá đơn khác** | Kế toán chuyển một khoản thu (giữ ngày, số, hình thức) sang hoá đơn khác **cùng deal** (khi đổi bản hợp đồng), hoặc sang deal khác khi ghi nhầm (bắt lý do). Có nhật ký, báo Sale hai deal | 11, 29 (cọc theo bản cũ), 1a ở `../ke-toan.md` mục 7 (thu nhầm deal) | Chưa có | Cách ghi sổ · **TRÌNH ANH HÙNG** | Không |
| K-06 | **Chi trả / hoàn tiền cho khách** | "Hoàn cọc", "đền khách" là **khoản chi cho khách**: Sale đề nghị (số, lý do), giám đốc duyệt (khác người đề nghị), kế toán ghi lúc chi. Không đi qua phát sinh có phí trên thẻ Lắp đặt (sai chiều) | 2 (hoàn 25 tr), 7, 17 (đòi sau khi trả đủ), 26 (đền sàn), 24; KT3 | Chưa có. Phát sinh giảm bị chặn khi đã thu đủ; không có thu âm | Tiền, người duyệt · **TRÌNH ANH HÙNG** | Sale: lập đề nghị. Giám đốc: duyệt |
| K-07 | **Hoá đơn "Điều chỉnh" trỏ hoá đơn gốc + Công nợ gộp theo deal** | Phát sinh giảm sinh hoá đơn trạng thái "Điều chỉnh" (không phải "Đã thu"), trỏ hoá đơn gốc; "còn nợ" của hoá đơn gốc trừ luôn phần giảm. Màn Công nợ một dòng mỗi deal, bấm mới thấy từng hoá đơn | 17 (cặp −5 / +5 trên deal đã xong), 2, 13; lỗ 2 / G2 | Một phần: 461 chặn thu vượt deal, Công nợ cộng hoá đơn âm. Gộp theo deal: làm ngay #13 (bài học 2). Trỏ gốc: chưa | Cách ghi sổ (phần trỏ gốc) · **TRÌNH ANH HÙNG**; gộp hiển thị thì không | Không |
| K-08 | **Bản hợp đồng hiệu lực / phụ lục** | Đơn hàng và hoá đơn có số phiên bản. Ký lại thì lập **phụ lục**: bản mới hiệu lực, bản cũ "thay thế". Đợt thanh toán đi theo bản hiệu lực; khoản thu tự chuyển (K-05). Một deal chỉ một báo giá "chấp nhận" | 11, 12, 13, 29, 30 | Chưa có. Báo giá có phiên bản; đơn / hoá đơn sửa đè (254); hai báo giá cùng "chấp nhận" được | Cách ghi sổ · **TRÌNH ANH HÙNG** | Sale: ký lại = lập phụ lục, không sửa đè. Xưởng: nhận hạng mục theo bản hiệu lực |
| K-09 | **Hoá đơn: người mua riêng, tách hoá đơn, số hoá đơn điện tử** | Lúc lập hoá đơn chọn người mua (mặc định khách của deal; đổi tên / MST / địa chỉ). Từ một đơn lập nhiều hoá đơn theo dòng; có thuế đúng từng dòng. Ô ghi số hoá đơn điện tử thật | 18 | Chưa có. Một đơn một hoá đơn; đường vòng qua phát sinh làm mất VAT | Thuế, cách ghi sổ · **TRÌNH ANH HÙNG** (Q-KT7) | Sale: hỏi khách người mua lúc chốt |
| K-10 | **Nhắc tiền + tuổi nợ** | Thợ chạy nền: đợt thanh toán quá hạn báo Sale; quá N ngày báo kế toán. Tin chỉ có tên deal + tên đợt, không số tiền. Tổng quan, Công nợ, trang Hạn tính **mọi deal có hoá đơn**, không chỉ deal đã bàn giao xưởng. Công nợ có cột "quá hạn bao nhiêu ngày" | 10 (nợ 45 tr vô hình), 19, 9; KT4 | **Đang làm (480–484)**: thợ nhắc đợt quá hạn, `ds_han_sap_toi` có đợt. Chưa: báo kế toán sau N ngày, Tổng quan / Công nợ cho deal chưa bàn giao, tuổi nợ | Ngưỡng N là luật tiền · **TRÌNH ANH HÙNG** (Q-KT4); phần nhắc làm ngay | Sale: nhận thêm tin nhắc đợt |
| K-11 | **Cổng tiền đủ chỗ, mọi lần mở cổng đều báo kế toán** | (a) Bàn giao Sản xuất khi Cọc tới hạn chưa có thu "đã xác nhận": cảnh báo đỏ, bắt lý do, báo kế toán. (b) Dời hạn đợt đã tới hạn (theo ngày giao) = ghi đè: bắt lý do, báo kế toán. (c) Ghi đè cổng báo cả kế toán. (d) Điều phối "xin mở cổng", Sale hoặc kế toán duyệt, hết hạn thì xe không chạy | 2, 3, 6, 9, 19 | Một phần: 460 (chặn nhảy cột, hạn đợt theo ngày giao, ghi đè báo Sale). (a), (b), báo kế toán: làm ngay #2 (bài học 1), #3 (bài học 2). (d) chưa | Ai duyệt mở cổng, ai được dời hạn · **TRÌNH ANH HÙNG** (D6, mục I) | Đội lắp: xin trước, chờ duyệt. Sale / kế toán: trực duyệt |
| K-12 | **Tạm dừng chờ tiền** | Nút trên deal (Sale hoặc kế toán): thẻ Sản xuất / Lắp đặt hiện dải "tạm dừng — chờ cọc" và báo quản đốc + phụ trách thẻ (không số tiền). Bỏ tạm dừng cũng báo. Thẻ Sản xuất có dòng "Cọc: đã xác nhận / chưa" (không số) | 9, 2 | Chưa có. Chỉ có tin "tạm dừng" khi deal **huỷ** (298, 468 cho thẻ cùng công ty) | Dòng trạng thái sang công ty khác · **TRÌNH ANH HÙNG** | Xưởng: dừng khi thấy dải, ghi phần đã làm (K-14) |
| K-13 | **Đóng deal bỏ dở / huỷ sau chốt** | Deal đã thắng có nút "Huỷ sau chốt" (lý do). Dẫn sang bước kế toán: giữ cọc đã thu; phần còn lại ghi "khách bỏ, không thu" trỏ hoá đơn; doanh thu = đã thu; hoàn một phần thì đi K-06. Người duyệt khác người đề nghị. **Chặn xoá deal** khi còn hoá đơn chưa huỷ / khoản thu / thẻ con đang mở. Huỷ deal báo kế toán | 2, 10 (xoá thẻ làm 45 tr nợ + 18 tr cọc biến mất); S8, 10-8 | **Đang làm (480)**: `480_chan_xoa_deal_con_tien`. Chưa: nút huỷ sau chốt, đóng sổ, hoàn | Cách ghi sổ, xoá nợ · **TRÌNH ANH HÙNG** (Q-KT15) | Sale: không xoá deal có tiền nữa, đi đường huỷ |
| K-14 | **Sổ chi và đối tác** | Khoản chi / phải trả theo đối tác: xưởng (giá đặt xưởng), đội lắp, nhà cung cấp, nhà xe. Loại chi phí: vật tư, nhân công, vận chuyển, lắp, cẩu, gửi xe, hoa hồng. Phát sinh trên thẻ Sản xuất / Lắp đặt thành **dòng phải trả của bên bán cho đối tác**, không sinh hoá đơn bán. "Chi phí dở dang" khi lệnh dừng | 4, 5, 6, 7, 20, 22, 23, 24, 26, 27, 28; lỗ 8; KT5, KT6 | Chưa có | Tiền giữa công ty · **TRÌNH ANH HÙNG** (mục B) | Xưởng / đội lắp: ghi số đòi bên bán (không thấy giá bán). Sale: duyệt khoản đòi |
| K-15 | **Ô "bên chịu" trên phát sinh, sự cố, giảm tiền** | Mỗi phát sinh có phí / giảm / sự cố có ô **bên chịu**: khách / bên bán / Sale (đo sai) / xưởng / đội lắp / nhà cung cấp. Trỏ được lần gia hạn có bên gây trễ. Bên chịu là đối tác thì sinh dòng "trừ phải trả" (K-14). Chưa thống nhất thì để "đang tranh chấp", người chốt ghi ở K-18 | 4, 7, 17, 21, 22, 24, 26, 28 | Chưa có. 465 có `gia_han_ben` (bên gây trễ khi gia hạn); "nội bộ" gộp Sale / xưởng / đội lắp | Người phân xử, tiền giữa công ty · **TRÌNH ANH HÙNG** | Mọi vai: chọn bên chịu khi ghi. Người phân xử: chốt khi cãi |
| K-16 | **Lãi gộp thật** | Nguồn chi phí bên bán = **giá đặt xưởng trọn gói** (hoặc giá vốn dòng hàng nếu chưa có, chọn một) + phí VC-LĐ + phát sinh có bên chịu là bên bán + hoa hồng. Thiếu giá vốn / giá đặt xưởng thì **không hiện số**. Kế toán bên bán thấy **tổng** chi phí ở công ty khác (không dòng chi tiết). Lãi từng hạng mục khi đơn mua trỏ dòng hàng | 27 (95% so với thật khoảng 37%), 16, 22 | Chưa có. Hiển thị "không hiện số": làm ngay #14 (bài học 2). `tien_du_an` không đọc giá vốn, `dat_xuong` luôn trống | Giá đặt xưởng, nới quyền xem · **TRÌNH ANH HÙNG** (H, J, Q-KT11) | Xưởng: báo giá đặt xưởng trọn gói. Sale: ghi hoa hồng |
| K-17 | **Phát sinh "chờ khách đồng ý" + cộng vào đợt nào** | Phát sinh có phí trên deal mới tạo thì ở "chờ khách đồng ý": chưa lập hoá đơn, chưa vào công nợ. Sale bấm "khách đồng ý" mới lập hoá đơn, và chọn **đợt** cộng vào (mặc định đợt cuối). Giảm thì trừ đợt cuối chưa thu | 10, 13, 28; lỗ 6 | Chưa có. Làm ngay #11 (bài học 2) | Không đổi quyền; đợt thanh toán là luật tiền nhẹ | Sale: bấm "khách đồng ý" |
| K-18 | **Người duyệt giá và người phân xử tiền** | Giữ giá báo giá hết hạn, chiết khấu khi ký lại, giảm tiền / bồi thường trên ngưỡng: Sale xin, người duyệt bấm. Cãi "ai chịu" (K-15): người phân xử chốt, có lý do; kế toán ghi theo | 30, 29, 11, 17, 4, 7, 28 | Chưa có. Chuyển báo giá hết hạn không hỏi (086) | Giá cho khách thật, người phân xử · **TRÌNH ANH HÙNG** (CLAUDE.md 2.8; mục C) | Sale: xin duyệt. Giám đốc / người được giao: duyệt, phân xử |
| K-19 | **Cảnh báo trùng tiền** | Cảnh báo khi: khoản thu giống hệt (số, ngày, hình thức) trên cùng deal; phát sinh có phí trùng (cùng thẻ, loại, số, ngày); deal có hơn một hoá đơn chưa huỷ; tổng đợt ≠ tổng hoá đơn | 1c ở `../ke-toan.md` mục 7, 11, 27, 28 | Một phần: cảnh báo tổng đợt có ở giao diện (`lechTongDot`). Còn lại: làm ngay #5 (bài học 2) | Không | Không |
| K-20 | **Đối soát, quỹ, chốt kỳ, xuất phần mềm thuế** | Kế toán nhập sao kê, đánh dấu khoản thu "khớp sao kê" (dùng cho K-03). Mỗi khoản thu / chi gắn một quỹ (tiền mặt / tài khoản). Chốt kỳ tháng. Xuất tệp thu, chi, hoá đơn, công nợ cho phần mềm thuế | 9; đặc tả KT7, KT9, KT12, KT15 | Chưa có | Cách ghi sổ, khoá ngoài · **TRÌNH ANH HÙNG** (Q-KT6, Q-KT8, Q-KT9) | Không |
| K-21 | **Trả nhà cung cấp, kho dư, NCC chịu** | Huỷ đơn mua: yêu cầu vào "tạm dừng", báo phụ trách (không về "chờ mua"). Hàng đã về mà khách bỏ: "trả về kho dư" (chi phí dự án giảm) hoặc "trả NCC" (giảm phải trả). NCC giao sai / trễ: "đổi hàng", hoặc điều chỉnh giảm phải trả trỏ đơn mua | 20, 23, 16 | Chưa có. Phần huỷ đơn mua: làm ngay #9 (bài học 2) | Phần trả NCC / kho dư · **TRÌNH ANH HÙNG** (mục G) | Thu mua: ghi trả hàng / đổi hàng. Xưởng: báo vật tư dư |
| K-22 | **Nhiều lần giao, đợt gắn lần giao** | Deal có nhiều lần giao / lắp (nhiều thẻ Lắp đặt hoặc nhiều đợt giao). Mỗi đợt thanh toán gắn một lần giao, cổng của lần đó chỉ đòi các đợt của nó | 14, 19 (giao một phần) | Chưa có. Mỗi thẻ Sản xuất một thẻ Lắp đặt; 475 sửa dời 3 bước | Đổi mô hình + tiền · **TRÌNH ANH HÙNG** (mục D) | Sale: lập lần giao và chia đợt theo lần giao (sửa sau phản biện của đội lắp). Điều phối: chọn đội, buổi, ngày lấy hàng cho từng lần |

## 2. Ca nào kết thúc được khi có đủ

| Ca | Chức năng cần | Kết cục khi có |
|---|---|---|
| 1 | K-01, K-03 | Kế toán tự ghi / xác nhận thu, Sale không ghi thay |
| 2 | K-06, K-13, K-14 | Huỷ sau chốt, hoàn 25 tr có người duyệt, xưởng ghi chi phí dở dang, sổ khép |
| 3 | K-01, K-02, K-04 | Kế toán thấy deal mồ côi và tiền của nó; thu không bị xoá mất |
| 6 | K-11, K-14, K-15 | Mở cổng có người duyệt; phí chuyến hỏng có bên chịu |
| 9 | K-01, K-03, K-11, K-12, K-20 | "Khách báo" không mở cổng; kế toán đối soát; xưởng dừng chờ tiền |
| 10 | K-10, K-13, K-17 | Được nhắc từ ngày đầu; đóng deal bỏ dở đúng sổ |
| 11, 12, 29, 30 | K-05, K-08, K-18 | Bản hợp đồng hiệu lực; cọc chuyển theo; giữ giá có người duyệt |
| 13 | K-08, K-17 | Phát sinh chờ khách đồng ý, cộng vào đợt |
| 17 | K-06, K-07, K-15 | Bồi thường trừ đúng bên gây trễ; Công nợ không hiện ±5 |
| 18 | K-09 | Hai hoá đơn, hai người mua, thuế đúng |
| 19 | K-11 | Dời hạn đợt = ghi đè, có duyệt, kế toán biết |
| 4, 7, 21, 22, 24, 26, 28 | K-14, K-15, K-18 | Ai chịu có chỗ ghi, có người chốt, có dòng phải trả / trừ đối tác |
| 16, 20, 23 | K-16, K-21 | Lãi từng hạng mục; vật tư dư / NCC chịu có đường ghi |
| 27 | K-14, K-16 | Lãi gộp thật |
| 14 | K-22 | Hai lần giao, hai cổng |

## 3. Thứ tự kế toán muốn

1. **K-01** (không có thì kế toán không làm được gì trên dev), **K-13 phần chặn xoá deal có tiền**, **K-10 phần nhắc** (làm ngay).
2. **K-03, K-04, K-11**: tiền vào đúng, không mất dấu, cổng không mở lặng lẽ.
3. **K-07, K-17, K-19**: hiển thị, cảnh báo.
4. **K-14, K-15, K-18**: sổ chi, bên chịu, người phân xử. Gốc của gần một nửa số ca, cần anh chốt trước.
5. **K-05, K-06, K-08, K-09, K-16, K-20, K-21, K-22**.

## 4. Phản biện

Đã đọc `sale.md` (S-01…S-22), `xuong.md` (X-01…X-21), `doi-lap.md` (L-01…L-15) lúc 04/12 sáng, và nhắn từng vai. Cột "Trả lời / chốt" điền khi vai trả lời.

### 4.1 Với Sale

| Chức năng | Kế toán nói | Loại | Trả lời / chốt |
|---|---|---|---|
| S-01 Bản báo giá hiệu lực | Khoản thu không chuyển lặng lẽ: kế toán bấm chuyển (K-05), có nhật ký, báo hai bên. Không sửa đè hoá đơn đã có thu | đồng ý có điều kiện · trùng K-08 | Đồng ý; gộp K-08 + K-05; không sửa đè hoá đơn đã có thu. **Chốt** |
| S-03 Hợp đồng / phụ lục có phiên bản | Hoá đơn theo phụ lục: hoá đơn cũ có thu thì không sửa đè, lập hoá đơn điều chỉnh (K-07) hoặc chuyển khoản thu (K-05). Đợt cũ đã thu giữ nguyên, đợt mới chỉ cho phần chênh | trùng K-08 · có điều kiện | Đồng ý; thêm hạng mục thẻ Sản xuất đi theo phụ lục (X-03, xưởng đã đồng ý). **Chốt** |
| S-05 Giảm / giữ giá có người duyệt | Giảm vì bồi thường phải có bên chịu (K-15) trước khi trình duyệt | đồng ý · trùng K-18 | Đồng ý: bồi thường phải chọn bên chịu trước khi trình. **Chốt** |
| S-06 Huỷ hợp đồng + quyết toán | Sale đề nghị số giữ / hoàn; giám đốc duyệt; kế toán ghi. Hoàn đi K-06, không qua phát sinh giảm | trùng K-13 + K-06 | Đồng ý: Sale đề nghị, giám đốc duyệt, kế toán ghi; hoàn là khoản chi. **Chốt** |
| S-07 Phát sinh giảm trừ đúng hoá đơn phát sinh | Chưa có thu thì trừ thẳng; đã có thu thì phải hoá đơn điều chỉnh trỏ gốc (K-07) | đồng ý có điều kiện | Đồng ý. **Chốt** |
| S-09 Phát sinh chờ khách đồng ý | — | trùng K-17, đồng ý | Đồng ý, gộp K-17 + L-13. **Chốt** |
| S-16 Cổng bàn giao cảnh báo cọc | Chỉ tính thu "đã xác nhận" (K-03) | đồng ý có điều kiện | Đồng ý; điều kiện: kế toán quá 1 ngày làm việc chưa xác nhận thì Sale bàn giao theo ngoại lệ có lý do, thẻ Sản xuất mang nhãn "Chưa xác nhận cọc" (X-20). Kế toán đồng ý. **Chốt** |
| S-17 Tách hoá đơn | Kế toán nhận lập / duyệt; Sale ghi người mua lúc chốt | trùng K-09 | Đồng ý gộp K-09. **Chốt** |
| S-19 Hoa hồng | Chi qua sổ chi (K-14), có người duyệt; người nhận ngoài công ty thì có việc thuế, cần anh chốt | trùng K-16 | Đồng ý gộp K-16 / K-14; khấu trừ thuế: TRÌNH. **Chốt** |
| S-22 Giá trị deal = hợp đồng hiệu lực ± phát sinh đã đồng ý | Kế toán cần cho báo cáo doanh số | đồng ý | Đồng ý. **Chốt** |

Câu giằng co gửi Sale: **ai được chuyển khoản thu** (S-01, S-06). Kế toán nói chỉ kế toán.
**Sale chịu:** Sale không tự chuyển; Sale bấm "đề nghị chuyển", kế toán bấm chuyển (K-05), có nhật ký, báo hai bên. **Chốt.**

### 4.2 Với xưởng

| Chức năng | Kế toán nói | Loại | Trả lời / chốt |
|---|---|---|---|
| X-05 Tạm dừng lệnh | "Chờ cọc" chỉ gỡ khi kế toán xác nhận (K-03) hoặc có duyệt ngoại lệ; Sale không tự gỡ | trùng K-12 · có điều kiện | Đồng ý gộp; "chờ cọc" chỉ gỡ khi kế toán xác nhận hoặc có duyệt ngoại lệ. **Chốt** |
| X-06 Phần đã làm → chi phí dở dang | Số xưởng điền là đề nghị. Bên bán nhận → phải trả (K-14); phản bác → tranh chấp, người phân xử (K-18) | đồng ý có điều kiện | Đồng ý là đề nghị; thêm: bên bán trả lời trong 48 giờ, quá hạn tự lên người phân xử. **Chốt**, cộng hạn nộp 2 ngày của Sale (4.5); "quá hạn = 0" chờ xưởng |
| X-07 Bên chịu có phản bác | Phản bác có hạn (ví dụ 48 giờ), quá hạn tự lên người phân xử | trùng K-15 · có điều kiện | Đồng ý hạn 48 giờ. **Chốt** |
| X-13 Chi phí lỗi xưởng tách khỏi bên bán | Cùng công ty thì vẫn vào lãi gộp dự án, có cờ "lỗi xưởng" | đồng ý · trùng K-16 | Đồng ý cờ "lỗi xưởng" khi cùng công ty. **Chốt** |
| X-20 Dòng "Cọc: đã / chưa xác nhận" | Kế toán nhận việc xác nhận trong 24 giờ | đồng ý · trùng K-03 + K-12 | Ghi nhận. Hạn xác nhận đổi thành **1 ngày làm việc** (theo Sale, 4.5) |
| X-12 Đơn mua sửa được khi có biến | Thêm: NCC chịu thì giảm phải trả NCC, trỏ đơn mua | trùng K-21 | Đồng ý, thêm giảm phải trả NCC. **Chốt**; thêm "đề nghị huỷ yêu cầu đã đặt" (4.6) |

Câu giằng co gửi xưởng: **ai là người phân xử "ai chịu"**. Kế toán đề nghị: giám đốc công ty bán chốt dưới ngưỡng, trên ngưỡng trình anh.
**Xưởng trả lời:**
- Cùng công ty: giám đốc chốt dưới ngưỡng, trên ngưỡng trình anh.
- **Khác công ty:** không để giám đốc bên bán chốt một mình (vừa là bên bị đòi vừa phân xử). **Hai giám đốc cùng chốt**; không thống nhất hoặc trên ngưỡng thì anh Hùng (hoặc quản trị hệ sinh thái được anh giao).

**Kế toán đồng ý bản của xưởng.** Bản này chặt hơn bản Sale ghi ("khác công ty → quản trị hệ sinh thái"), dù Sale nói đã thống nhất với xưởng: hai bản **chưa khớp**, để phiên tranh luận chốt. TRÌNH.

### 4.3 Với đội lắp

| Chức năng | Kế toán nói | Loại | Trả lời / chốt |
|---|---|---|---|
| L-04 Xin mở cổng + nhãn | Kế toán duyệt cùng Sale, ai trước cũng được; cổng chỉ tính thu đã xác nhận; hết hạn 2 giờ thì xe không chạy | đồng ý · trùng K-11(d) | Đồng ý; điều kiện: người duyệt được dùng "khách báo + ảnh UNC" làm căn cứ khi kế toán chưa kịp xác nhận. Kế toán đồng ý: vẫn tính là **ghi đè**, kế toán xác nhận sau trong 1 ngày làm việc. **Chốt** |
| L-05 Giao không thành | Phí chuyến hỏng đi L-12, không sinh hoá đơn bán của công ty Lắp | đồng ý có điều kiện | Đồng ý. **Chốt** |
| L-12 Chi phí lắp có dòng, chiều, bên chịu | "Đền khách" của điều phối là đề nghị; chi thật đi K-06. Nhà xe là nhà cung cấp, đi sổ chi | trùng K-14 + K-15 + K-06 | Đồng ý. **Chốt** |
| L-13 Phí tại công trình chờ khách đồng ý | Khách không đồng ý thì về L-12, bên chịu do người phân xử chốt | trùng K-17, đồng ý | Đồng ý. **Chốt** |
| L-08 Nghiệm thu có điều kiện | Nghiệm thu làm đợt cuối tới hạn (KT14); nghiệm thu một phần thì chỉ đợt của phần đó tới hạn (cần K-22) | đồng ý có điều kiện | Đồng ý: ghi ngày, người, ảnh; một phần thì chỉ đợt của phần đó tới hạn. **Chốt** |
| L-06 Nhiều lần lắp | Đợt gắn lần lắp, cổng mỗi lần chỉ đòi đợt của lần đó | trùng K-22 | Đồng ý gộp. **Chốt** |

Câu giằng co gửi đội lắp: **điều phối thấy số tiền nào** (L-12). Kế toán đề nghị: điều phối thấy số mình đề nghị, không thấy giá bán.
**Đội lắp đồng ý.** Điều phối thấy:
- số mình đề nghị (đền khách, thu thêm tại công trình);
- trạng thái "khách đồng ý / từ chối / đã chi".

Điều phối **không** thấy giá bán, hợp đồng, đợt thanh toán, đã thu bao nhiêu. Cổng: chỉ "đạt / chưa đạt" + tên đợt, không số. **Chốt.**

### 4.5 Sale phản biện kế toán (04/12) và chốt

| Chức năng kế toán | Sale nói | Kế toán đáp | Chốt [đề xuất] |
|---|---|---|---|
| K-01 Vai Kế toán | Đồng ý | — | **Chốt**, TRÌNH (Q-KT2) |
| K-03 Thu hai trạng thái | Đồng ý có điều kiện: kế toán xác nhận trong **1 ngày làm việc**; quá hạn báo giám đốc; Sale thấy trạng thái để trả lời khách | Đồng ý (thay "24 giờ" bằng "1 ngày làm việc") | **Chốt** |
| K-04 Đảo thay xoá | Đồng ý có điều kiện: Sale có nút **"Đề nghị đảo"** (lý do) trên khoản mình ghi nhầm; kế toán bấm đảo | Đồng ý | **Chốt:** Sale đề nghị, kế toán đảo |
| K-05 Chuyển khoản thu | Trùng S-01, gộp | Đồng ý gộp. Câu "ai chuyển" Sale chưa trả lời thẳng. Kế toán đề nghị giống K-04: Sale đề nghị, kế toán bấm | **Gộp K-05 + S-01**; Sale đề nghị, kế toán bấm (Sale đã xác nhận) |
| K-08 Hợp đồng hiệu lực / phụ lục | Trùng S-03 + S-01. Điều kiện: hạng mục thẻ Sản xuất đi theo phụ lục (X-03), không chỉ hoá đơn | Đồng ý | **Gộp K-08 + S-01 + S-03 + X-03** |
| K-09 Tách hoá đơn | Trùng S-17 | Đồng ý | **Gộp** |
| K-11(b) Dời hạn đợt tới hạn = ghi đè | Đồng ý: Sale không tự dời để mở cổng | — | **Chốt** |
| K-12 Tạm dừng chờ tiền | Đồng ý có điều kiện: kế toán bấm thì **báo Sale trước** (Sale báo khách); Sale ghi được "khách hẹn trả ngày …" trên dải dừng. Gộp X-05 | Đồng ý | **Gộp K-12 + X-05**, thêm phạm vi Lắp đặt (4.4) và điều kiện của Sale |
| K-13 Huỷ sau chốt | Trùng S-06. Điều kiện: quyết toán chờ "phần đã làm" của xưởng (X-06), hạn 2 ngày, quá hạn = 0 | Đồng ý gộp. Riêng "quá hạn = 0": xưởng mất quyền đòi nếu chậm. Kế toán đồng ý có hạn, nhưng **xưởng phải đồng ý mức này** | **Gộp K-13 + S-06 + X-06**; hạn 2 ngày làm việc từ lúc quản đốc nhận tin, nhắc trước 4 giờ, quá hạn = 0 (xưởng đồng ý) |
| K-17 Phát sinh chờ khách đồng ý | Trùng S-09 | — | **Gộp** |
| K-18 Người duyệt giá / phân xử | Trùng S-05 + S-08. Người phân xử: cùng công ty → giám đốc công ty; khác công ty → quản trị hệ sinh thái (đã thống nhất với xưởng). TRÌNH | Đồng ý. Thêm: khoản trên ngưỡng (anh đặt) thì trình anh | **Gộp K-18 + S-05 + S-08**; người phân xử như Sale nêu, có ngưỡng trình anh. TRÌNH |

### 4.4 Đội lắp phản biện kế toán (04/12) và chốt

| Chức năng kế toán | Đội lắp nói | Kế toán đáp | Chốt [đề xuất] |
|---|---|---|---|
| K-11(d) xin mở cổng | Trùng L-04. Đồng ý có điều kiện: xe chạy 6–7 giờ sáng, ngoài giờ kế toán. Hạn duyệt = 2 giờ trước giờ lấy hàng; người trực (Sale hoặc kế toán) phải được báo; không ai duyệt thì xe không chạy. Nhãn "chưa qua cổng" làm ngay được | Đồng ý. Tin xin mở cổng gửi **cả** Sale và kế toán; ai bấm trước cũng được | **Gộp K-11(d) + L-04.** Nhãn: làm ngay. Ai trực / ai duyệt: TRÌNH |
| K-14 sổ chi + K-15 bên chịu | Trùng L-12, L-02. "Trừ phải trả đội lắp" chỉ sinh khi bên chịu **đã chốt** và có căn cứ (biên bản giao nhận L-01 hoặc ảnh). Công ty lắp phản bác được trước khi trừ, và **thấy** dòng phải thu của mình từ bên bán | Đồng ý cả ba. Khớp điều kiện kế toán đã đặt cho xưởng (X-06, X-07): không ghi phải trả / trừ khi chưa chốt | **Gộp K-14 + K-15 + L-12 + L-02.** Đối tác thấy dòng phải thu của mình từ bên bán (không thấy giá bán) |
| K-06 chi / đền cho khách | Đồng ý; đền sàn (ca 26) đi đường này. Điều phối / đội chỉ báo sự cố + số ước tính, **không** lập phát sinh có phí trên thẻ Lắp đặt cho khoản đền | Đồng ý | **Chốt:** đền khách = đề nghị chi (K-06); thẻ Lắp đặt chỉ có sự cố + số ước |
| K-22 nhiều lần giao | Trùng L-06, S-11. **Phản đối** "điều phối lập lần giao": số lần và ngày lắp là lời hứa với khách, Sale lập; điều phối chỉ chọn đội, buổi, ngày lấy hàng | **Đồng ý, đã sửa** cột "Vai khác" của K-22 | **Gộp K-22 + L-06 + S-11.** Sale lập lần giao, điều phối xếp |
| K-12 tạm dừng chờ tiền | Đồng ý có điều kiện: dải "tạm dừng" hiện cả trên thẻ Lắp đặt, bảng điều phối, lịch lắp; báo điều phối; thẻ không sang cột vận chuyển khi đang dừng | Đồng ý | **Gộp K-12 + X-05**, thêm phạm vi Lắp đặt như đội lắp nêu |
| K-16 lãi gộp | Đồng ý kế toán bên bán thấy **tổng** chi phí lắp (giá trị thẻ + phát sinh đã chốt). **Phản đối** thấy dòng chi tiết nội bộ công ty lắp | Đồng ý: K-16 vốn chỉ đòi tổng | **Chốt:** bên bán thấy tổng theo nguồn, không thấy chi tiết nội bộ đối tác (giống xưởng, J). Nới quyền xem tổng: TRÌNH |

### 4.6 Xưởng phản biện kế toán (04/12) và chốt

| Chức năng kế toán | Xưởng nói | Kế toán đáp | Chốt [đề xuất] |
|---|---|---|---|
| K-14 Sổ chi | Đồng ý có điều kiện: xưởng ghi số đòi (không thấy giá bán), nhưng **thấy trạng thái khoản đòi của mình**: chờ nhận / đã nhận / tranh chấp / đã trả / đã trừ bao nhiêu | Đồng ý; trùng điều kiện của đội lắp (4.4) | **Chốt:** đối tác thấy trạng thái và số các khoản đòi / bị trừ của mình |
| K-16 Lãi gộp | Đồng ý có điều kiện: **giá đặt xưởng** do xưởng báo, hai bên chốt lúc bàn giao. Bên bán không sửa đơn phương; đổi sau bàn giao phải là phụ lục hai bên (K-08 / S-04) | Đồng ý | **Chốt.** Gắn K-08: phụ lục đổi giá đặt xưởng cần xưởng xác nhận |
| K-11(a) Bàn giao khi chưa xác nhận cọc | Đồng ý có điều kiện: khi thẻ Sản xuất "tạm dừng — chờ cọc", ngày hoàn thiện dời theo số ngày chờ (bên trễ = khách / bên bán), xưởng không bị tính trễ, và được quyền chưa đặt mua vật tư | Đồng ý. Khớp ý K-15 về bên gây trễ | **Chốt** |
| K-08 Phụ lục | Đồng ý có điều kiện: phụ lục đổi hạng mục sau bàn giao phải qua xưởng xác nhận (S-04, X-03); phần đã làm theo bản cũ thành đề nghị "phần đã làm" (X-06) | Đồng ý | **Gộp K-08 + S-01 + S-03 + S-04 + X-03**, nối X-06 |
| K-21 Trả NCC, kho dư | Đồng ý; thêm "đề nghị huỷ yêu cầu đã đặt" từ xưởng tới người mua (X-12), vì xưởng không tự huỷ được | Đồng ý | **Gộp K-21 + X-12** |
| K-12 Tạm dừng | Trùng X-05, đã gộp | — | **Gộp** (4.5) |

**Còn mở, để phiên tranh luận chốt:**
1. **Người phân xử khi xưởng / đội lắp khác công ty** (mục 4.2). Có hai bản:
   - bản Sale: quản trị hệ sinh thái;
   - bản xưởng: hai giám đốc cùng chốt, bế tắc hoặc trên ngưỡng thì anh Hùng.

   Kế toán chọn bản xưởng. Theo xưởng, Sale đã trả lời xưởng là "quản trị hệ sinh thái **hoặc** hai giám đốc cùng ký": hai bản **chỉ khác thứ tự**. Xưởng và kế toán muốn hai giám đốc trước. **Cập nhật:** Sale theo bản xưởng, nên **ba vai thống nhất**: cùng công ty thì giám đốc công ty; khác công ty thì hai giám đốc cùng chốt; bế tắc hoặc trên ngưỡng thì anh Hùng (hoặc quản trị hệ sinh thái được anh giao). Vẫn **TRÌNH ANH HÙNG** vì là người phân xử.
2. ~~"Quá hạn nộp phần đã làm = 0"~~: **đã chốt**. Xưởng chịu, với điều kiện: 2 ngày **làm việc**, tính từ lúc tin "tạm dừng / huỷ" tới quản đốc (không phải lúc Sale bấm), nhắc trước khi hết hạn 4 giờ.
3. ~~Ai bấm chuyển khoản thu~~: **đã chốt**. Sale đề nghị, kế toán bấm.

**Cập nhật 04/12, ai duyệt mở cổng (K-11(d) / L-04):**
- Sale đề nghị (qua đội lắp): **kế toán duyệt trước**; Sale chỉ duyệt khi kế toán vắng, có lý do. Lý do: Sale là người muốn giao hàng, nên không nên là người duyệt chính.
- **Kế toán đồng ý bản này**, thay cho "ai trước cũng được" ở 4.4. Điều kiện: tin xin mở vẫn gửi cả hai; người trực ngoài giờ (xe chạy 6–7 giờ sáng) do anh chốt.
- Hết giằng co Sale – kế toán. Việc ai trực ngoài giờ và việc ghi vào quyền: **TRÌNH ANH HÙNG**.
- "Khách báo + ảnh UNC" làm căn cứ khi kế toán chưa kịp xác nhận: **đồng ý** (đã ghi ở 4.3).
