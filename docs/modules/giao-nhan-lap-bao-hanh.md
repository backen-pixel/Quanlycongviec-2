# Giao nhận, nhiều lần lắp, bảo hành: đặc tả Đợt 2–3

Lập 04/12/2026 trên nhánh `viec/pkmax-bit` (`f9d056d`). **Trạng thái: [đề xuất], chưa ai duyệt.**
Theo CLAUDE.md 2.1 và docs/13 TT5: thay đổi lớn phải có đặc tả 6 mục, anh Hùng duyệt trước khi viết code.
Tài liệu này **không** viết code, không migration. Tên bảng / cột / hàm dưới đây là **dự kiến**.

**Phủ 5 chức năng** của `docs/nghien-cuu/thu-vai/chuc-nang/danh-muc.md`:

| Mã | Chức năng | Phần | Ca giải |
|---|---|---|---|
| C-13 | Xin mở cổng + người duyệt | A | 6, 19 |
| C-24 | "Trả lệnh" + đổi đơn vị lắp không tại chỗ | B | 15, 8, 6 |
| C-31 | Dời lịch sát ngày thành đề nghị cho xưởng | C | 4, 8 (22 ngoài bộ ca này) |
| C-26 | Nhiều lần lắp, đợt tiền gắn lần lắp, đơn con có loại, bảo hành | D | 14, 19, 23, 25, 7, 21, 4 |
| C-22 | Biên bản giao nhận + tem kiện + biên bản ngược | E | 5, 7, 24, 4, 6 |

**Không phủ, chỉ nối** (nhóm khác soạn): C-12 dời hạn đợt = ghi đè · C-16 sổ chi, chi phí lắp · C-17 bên gây ra, người phân xử ·
C-23 sự cố ba ô · C-25 giao không thành · C-27 nghiệm thu · C-28 bảng điều phối · C-29 địa chỉ lắp · C-33 ai thấy gì giữa công ty.

**Nguồn đã đọc:** ca 4–8, 14, 15, 19, 21, 23–26 (`docs/nghien-cuu/thu-vai/ca/`); `danh-muc.md`; `doi-lap.md` (L-01…L-15 và phản biện);
`phieu-trinh-anh-hung.md` (gọi tắt **phiếu**); đặc tả cũ `lap-dat-van-chuyen.md` (gọi tắt **LĐ**).
Mã: `database/` trên nhánh này, cùng đầu file 491 (`not-sx`) và 495–497 (`not-lap-dat`) ở hai thư mục làm việc chưa gộp.

**Quan hệ với đặc tả LĐ.** Bản này bổ sung, không thay. Chỗ đổi luật của LĐ:
- LĐ L1 "một thẻ SX một thẻ LĐ" → thay bằng **lần lắp** (phần D).
- LĐ L11 "đổi đơn vị lắp tại chỗ" → thay bằng **kết thúc thẻ cũ, lập thẻ mới** (phần B).
- LĐ Đợt 3 "Bảo hành" → kéo lên phần D.
- LĐ Q-LĐ5 "xác nhận hai bên" → biên bản giao nhận thay (phần E), nếu anh chọn phiếu 3.3 B.

**Cách đọc theo 6 mục TT5.** Mục 1 (Tư tưởng hoá), 5 (Báo cáo hoá), 6 (Sửa chữa hoá) viết chung. Mục 2–4 viết riêng trong từng phần A–E:
X.2 = Công thức hoá (luật), X.3 = Số hoá (bảng, hàm, quyền), X.4 = Hiện thực hoá (màn hình, điện thoại). X.5 = kiểm thử, X.6 = lui lại.
Mục 7 kiểm chứng chung, mục 8 chia đợt, mục 9–10 câu cần anh chốt.

---

## 0. Hiện trạng mã (đối chiếu 04/12)

| Việc | Đang có (file) | Chỗ hở liên quan |
|---|---|---|
| Cổng giao hàng | `thieu_thanh_toan` (thân 460): tổng đã thu của **cả deal** ≥ các đợt hạn ≤ max(hôm nay, ngày giao). Trigger `chan_nhay_cong_giao` (460) | Đợt không hạn không tính. Cổng tính theo cả deal, không theo lần giao (ca 14, 19-4) |
| Ghi đè cổng | `ghi_de_cong_giao` (460), quyền `ldvc.ghi_de_cong` ở **công ty lắp**, lý do ≥ 10 ký tự, báo Sale + dòng trên deal | Điều phối tự mở cổng thay bên bán. Kế toán 0 tin (ca 6, 19) |
| Nhãn cổng trên lịch | — | `tra_lap_dat` (298) không trả cờ cổng; `DieuPhoiLap.jsx`, `LichLapTuan.jsx` không đọc |
| Đổi đơn vị lắp | `doi_don_vi_lap` (402): chỉ khi chưa tiếp nhận; **đổi tại chỗ** (giữ mã thẻ, giữ giá trị, giữ phát sinh) | Lộ giá đơn vị cũ sang đơn vị mới. Đã tiếp nhận thì kẹt (ca 15) |
| Tìm thẻ LĐ của thẻ SX | `the_ldvc_cua` (262): thẻ **đầu tiên** theo `tao_luc`, không lọc kết thúc / huỷ. Khoảng 30 chỗ gọi trong `database/` | Có thẻ thứ hai (đổi đơn vị, lần lắp 2) là trả sai thẻ |
| Ngày lắp | Cột `ban_ghi.ngay_lap` trên deal, thẻ SX, thẻ LĐ (260); `gio_lap`, `so_ngay_lap` (279). `dat_ngay_lap` (475) chỉ đặt ở deal, dời mọi thẻ SX / LĐ cách deal 1–3 bước | Một ngày lắp cho cả deal (ca 14, 23, 25). `ngay_lap` được đọc ở 35 file SQL, 32 file giao diện, 4 file backend |
| Đơn con | `tao_sx_con` (296): kiểu `phat_sinh` / `xuong_khac`. **Đang** 491: chọn hạng mục, ngày lắp riêng, hạn | Không có loại "làm lại / bảo hành". Ngày lắp riêng của 491 vẫn bị `dat_ngay_lap` dời theo deal |
| Đề nghị dời ngày | `de_nghi_doi_han` (415): loại `han_chot` / `ngay_lap`, bên trễ khách / nội bộ / bên thứ ba, một đề nghị chờ mỗi thẻ mỗi loại | Chỉ chiều xưởng / đội → Sale. Không có chiều Sale → xưởng, không có hạn trả lời |
| Gia hạn qua ngày lắp | Trigger 467: báo Sale, **vẫn lưu** | Không thành đề nghị (C-31) |
| Lịch lấy hàng | `dat_lich_giao` (470): một lệnh ngày + giờ, đổi lịch đã hẹn bắt lý do, báo cả đội | Không hỏi xưởng khi đổi sát ngày (L-15) |
| Sự cố | 471 (`bao_su_co`, mức, không xoá, đóng có cách xử lý), 476. **Đang** 495: `giao_khong_thanh`, `chan_nghiem_thu_mo`, `tao_don_lam_lai`, cột `sau_han_nhan` (ghi thiếu sau 2 giờ) | Chưa có biên bản để biết thiếu ở khâu nào |
| Đợt thanh toán | `ban_ghi_dot_tt` (086): tên, số tiền, hạn | Không gắn lần lắp |
| SĐT cho đội | `xem_sdt_lenh_lap` (298): thẻ đang mở, có nhật ký; thẻ kết thúc cần quyền chốt | Ca 25: đội mở thẻ cũ đã đóng |
| Tệp sang xưởng | `chia_se_tep` (275): chỉ tệp của deal, cờ `chia_se_xuong` | Chưa có ảnh biên bản đi giữa hai công ty |
| Thợ chạy nền | `backend/src/luong/thoChayNen.js` | Chưa có việc "hết hạn duyệt / nhắc hạn" cho giao lắp |
| Tem kiện, biên bản, lần lắp, bảo hành | **Không có** (grep `bien_ban`, `kien`, `bao_hanh`, `lan_lap`: 0 chỗ) | — |

Dev không có công ty nào bật Lắp đặt. Mọi kết luận về thẻ LĐ ở các ca là PGlite + đọc mã, chưa bấm thật.

---

## 1. Tư tưởng hoá (chung cho 5 chức năng)

**Mục tiêu.** Mỗi lần giao, mỗi lần lắp là một sự việc có ngày riêng, người riêng, dấu vết riêng. Không ghi đè lên nhau.
Hàng đi đúng đơn, đúng lúc đã thu đủ tiền của lần đó.

**Một chỉ số (nếu chỉ chọn một):** tỉ lệ **lần lắp đúng hẹn** theo hạn gốc của từng lần (LĐ KPI 1, nay tính theo lần lắp).
Hai chỉ số phụ: tỉ lệ chuyến có biên bản ký trước khi xe chạy; số lần mở cổng khi chưa thu đủ trên 100 chuyến, chia theo người duyệt.

**Ranh giới không vượt:**
- Đội lắp không thấy giá bán, số tiền đợt, tiền đã thu (TT6 luật 6). Cổng chỉ hiện "đạt / chưa đạt" + tên đợt.
- Xưởng không thấy giá bán (TT2 luật 8).
- Điều phối không tự mở cổng nữa (thoả thuận 4 vai, danh mục 3.1 mục 2).
- Không gửi tin cho khách (CLAUDE.md 2.8). AI chỉ đọc.
- Phần này **không ghi sổ tiền**. Bên chịu, chi phí, đền khách thuộc C-16, C-17, C-06.

**Chủ dữ liệu:**

| Dữ liệu | Chủ | Lý do |
|---|---|---|
| Lần lắp (có bao nhiêu lần, ngày hẹn khách) | Sale bên bán | Lời hứa với khách (thoả thuận 13) |
| Đội, buổi, ngày giờ lấy hàng của từng lần | Điều phối bên lắp | Như nay (470, 496) |
| Duyệt mở cổng | Kế toán bên bán; Sale thay khi kế toán vắng | Thoả thuận 2 |
| Tem, kiện, "kiện nguyên" | Xưởng | Xưởng đóng gói |
| Ký nhận biên bản | Đội lắp | Bên nhận hàng |
| Yêu cầu bảo hành | Sale bên bán | Người hứa với khách |
| Trả lời đề nghị dời lịch sát ngày | Quản đốc | Người biết xưởng kịp hay không |

**Quyết định nặng về tình, để người:** mở cổng khi chưa thu đủ; trả lệnh; chốt ai chịu khi thiếu hàng (người phân xử, C-17);
miễn phí bảo hành khi nguyên nhân chưa rõ; Sale quyết ngày khi xưởng không trả lời.

---

## Phần A. C-13 Xin mở cổng + người duyệt

**Giải ca:** 6 (điều phối ghi đè, khách không nhận, bên bán không biết), 19 (đợt 2 trễ, khách đòi giao trước).
Ca 14 (cổng lần 2) giải ở phần D.

**Điều kiện:** chỉ cần khi anh chọn phiếu **2.1 A hoặc C** (cổng có xét tiền). Anh chọn 2.1 B thì cổng chỉ cảnh báo, bỏ phần A, giữ nhãn.

### A.2 Luật

| # | Luật | Nhãn |
|---|---|---|
| A1 | Thẻ LĐ có lịch lấy hàng mà cổng chưa đạt → nhãn **"Chưa qua cổng"** trên bảng điều phối, lịch lắp tuần, thẻ. Không số tiền | [đề xuất], làm được ngay (danh mục Đợt 1) |
| A2 | Điều phối **không ghi đè**. Điều phối bấm **"Xin mở cổng"**, lý do ≥ 10 ký tự. Bắt có giờ lấy hàng trước khi xin | [đề xuất 4 vai] → phiếu 3.2 |
| A3 | Tin gửi **cả** kế toán bên bán và Sale của deal. Kế toán duyệt trước. Sale chỉ duyệt khi kế toán vắng, ghi lý do | [đề xuất 4 vai] → phiếu 3.2 B; "vắng" là gì → Q-GN1 |
| A4 | Hạn duyệt = **2 giờ trước giờ lấy hàng**. Giờ lấy hàng trước giờ làm việc → hạn = cuối giờ làm hôm trước | [đề xuất] → phiếu 3.5 A |
| A5 | Hết hạn chưa ai duyệt → đề nghị "hết hạn", thẻ không qua cổng, xe không chạy. Điều phối được báo | [đề xuất 4 vai] |
| A6 | Người duyệt được dùng "khách báo đã chuyển + ảnh UNC" làm căn cứ. Lần mở đó **tính là ghi đè**. Kế toán xác nhận lại trong **1 ngày làm việc**; quá hạn báo giám đốc công ty bán | [đề xuất 4 vai] → phiếu 2.2 B |
| A7 | Duyệt = cổng mở **một lần** cho đúng thẻ đó, đúng lần giao đó. Thẻ lùi về trước cổng rồi đi lại thì kiểm lại (như 460) | [PM, giữ hành vi 460] |
| A8 | Mỗi lần mở: một dòng trên dòng thời gian deal (người xin, người duyệt, vai duyệt, căn cứ, lý do) | [đề xuất] |
| A9 | Người duyệt khác người xin. Sale đồng thời là điều phối của thẻ thì không tự duyệt | Lệ: hai người (D13) |

### A.3 Dữ liệu, hàm, quyền

**Bảng mới `xin_mo_cong`** (`cong_ty_id` = công ty bán, RLS bật, không policy, chỉ qua hàm):
`id`, `he_sinh_thai_id`, `cong_ty_id`, `the_ld_id` → `ban_ghi`, `deal_id` → `ban_ghi`, `buoc_dich` (cột sẽ sang), `ly_do`,
`nguoi_xin`, `xin_luc`, `han_duyet timestamptz`, `trang_thai` (`cho` / `duyet` / `tu_choi` / `het_han` / `huy`),
`nguoi_duyet`, `vai_duyet` (`ke_toan` / `sale`), `ly_do_thay` (khi Sale duyệt thay), `can_cu` (`da_xac_nhan` / `khach_bao_unc`),
`tep_unc_id` → `ban_ghi_tep` (tệp của deal), `xac_nhan_luc`, `xac_nhan_boi` (kế toán xác nhận sau, A6), `tra_loi`.
Chỉ một đề nghị `cho` mỗi thẻ LĐ.

**Hàm dự kiến:**
- `xin_mo_cong(the_ld, buoc, ly_do)`: điều phối (quyền `ldvc.sua` của thẻ). Tính `han_duyet`. Báo kế toán + Sale.
- `duyet_mo_cong(id, dong_y, can_cu, tep, ly_do_thay)`: kiểm vai (A3, A9), chưa hết hạn. Đồng ý → đặt `app.ghi_de_cong` rồi chuyển cột như `ghi_de_cong_giao` (460); không sửa `chuyen_buoc`.
- `xac_nhan_mo_cong(id)`: kế toán, cho căn cứ `khach_bao_unc` (A6).
- `het_han_mo_cong()`: thợ chạy nền gọi mỗi 5 phút; chuyển `het_han`, báo điều phối; quá 1 ngày làm việc chưa xác nhận → báo giám đốc.
- `tra_lap_dat` (298): trả thêm `cong: {dat, ten_dot, dang_xin}` (A1). Không số tiền.
- `ghi_de_cong_giao` (460): **thu hẹp** — chỉ còn quản trị dùng, hoặc bỏ quyền `ldvc.ghi_de_cong` khỏi vai Điều phối VC.

**Quyền mới:** `crm.duyet_mo_cong` (công ty bán). Trước khi có vai Kế toán (C-01, phiếu 2.3): gán riêng cho người làm kế toán.
Sale duyệt thay bằng quyền sẵn có `crm.ban_giao` của deal + điều kiện A3.

| Việc | Sale bên bán | Kế toán bên bán | Quản đốc | Điều phối | Đội |
|---|---|---|---|---|---|
| Thấy nhãn "Chưa qua cổng" | ✔ (trên deal) | ✔ | — | ✔ | ✔ |
| Xin mở cổng | — | — | — | ✔ | — |
| Duyệt | Chỉ khi kế toán vắng + lý do | ✔ | — | — | — |
| Xác nhận "khách báo + UNC" | — | ✔ | — | — | — |
| Ghi đè thẳng (`ghi_de_cong_giao`) | — | — | — | **bỏ** (nay ✔) | — |
| Thấy số tiền thiếu | ✔ | ✔ | — | — | — |

**SIẾT / NỚI:** SIẾT điều phối (mất ghi đè). NỚI kế toán bên bán: được quyết trên thẻ LĐ của công ty khác, nhưng chỉ đúng việc mở cổng,
không thấy thêm dữ liệu nào của công ty lắp. Ảnh UNC nằm ở deal, **không** sang công ty lắp.

### A.4 Màn hình

- **Bảng điều phối, lịch lắp tuần** (`DieuPhoiLap.jsx`, `LichLapTuan.jsx`): chip đỏ "Chưa qua cổng", chip vàng "Đang xin mở cổng — hạn 05:00".
- **Thẻ LĐ, khối Cổng giao hàng:** nút "Xin mở cổng" thay nút "Ghi đè". Kéo thẻ qua cổng khi chưa đạt → mở hộp xin (dùng lại câu lỗi "Chưa qua cổng giao hàng" như 460).
- **Deal của Sale và trang của kế toán:** thẻ "Đề nghị mở cổng" ở đầu deal và trong chuông: tên đợt thiếu, số thiếu, giờ lấy hàng, đếm ngược.
  Hai nút "Cho giao" (chọn căn cứ; căn cứ UNC bắt chọn ảnh) và "Không cho". Sale thấy thêm ô "Lý do duyệt thay kế toán".
- **Điện thoại (điều phối):** web màn hẹp. Nút "Xin mở cổng" nằm ngay trên thẻ ở danh sách hẹp của `DieuPhoiLap.jsx` (470 đã có danh sách màn hẹp).
- Kế toán có danh sách "Chờ xác nhận UNC" (thuộc sổ tiền C-02 khi có; trước đó là một khối ở trang Công nợ).

### A.5 Kiểm thử

- SQL (PGlite): điều phối gọi `ghi_de_cong_giao` → bị chặn; xin → kế toán duyệt → thẻ qua đúng một lần; lùi rồi đi lại → chặn lại.
- Sale duyệt khi kế toán không vắng → chặn; vắng + lý do → được. Sale là điều phối của thẻ → không tự duyệt.
- Hết hạn → `het_han`, thẻ không qua. Giờ lấy hàng 06:00 → hạn = cuối giờ làm hôm trước.
- Căn cứ UNC → dòng ghi đè trên deal; quá 1 ngày làm việc không xác nhận → giám đốc nhận tin.
- **Chéo công ty** (bắt buộc, CLAUDE.md 2.5): kế toán công ty bán khác **không** duyệt được; công ty lắp đọc `xin_mo_cong` không thấy số tiền, không thấy tệp UNC;
  `tra_lap_dat` của công ty lắp không có số tiền; kế toán bên bán không đọc được việc, thợ, phát sinh của thẻ LĐ.
- Cổng soát: đụng tiền + quyền → soát phiên mới **và Codex** 0 CHẶN.

### A.6 Lui lại

Rollback trả quyền `ldvc.ghi_de_cong` cho vai Điều phối VC, xoá hàm mới, giữ bảng `xin_mo_cong` (đổi tên `_cu`) để không mất dấu vết đã duyệt.
Nhãn A1 lui riêng được (chỉ hàm đọc).

---

## Phần B. C-24 Trả lệnh + đổi đơn vị lắp không tại chỗ

**Giải ca:** 15 (nhà mới ở vùng khác, Sale bị chặn "nhờ điều phối"), 8 (đội kín lịch, cần đơn vị khác), 6 vòng 2 (ngõ cụt đổi đơn vị sau tiếp nhận),
lỗ "Lắp B thấy giá Lắp A" (PGlite, `doi-lap.md` L-03).

### B.2 Luật

| # | Luật | Nhãn |
|---|---|---|
| B1 | **Không đổi tại chỗ.** Mọi lần đổi đơn vị: thẻ cũ **kết thúc** (cột huỷ, lý do "chuyển đơn vị"), lập **thẻ mới** giá trị trống ở đơn vị mới | [đề xuất 4 vai] → phiếu 1.4 B |
| B2 | Thẻ mới giữ: lần lắp, ngày lắp, giờ lắp Sale đã hẹn, hạng mục. Thẻ mới **không** giữ: giá trị, phát sinh, việc, người tham gia, ngày lấy hàng | [đề xuất] |
| B3 | Phát sinh có phí của đơn vị cũ ở lại thẻ cũ; báo kế toán bên bán | [CHỜ ANH CHỐT] Q-GN2 (phiếu 1.4 B ghi "chặn") |
| B4 | Đơn vị đã tiếp nhận thì **"Trả lệnh"** (điều phối, lý do). Thẻ kết thúc như B1. Báo Sale + quản đốc + kế toán. Deal hiện "Lần lắp X chưa có đơn vị" | [đề xuất 4 vai] |
| B5 | Không trả lệnh khi biên bản giao nhận đã ký (hàng đã lên xe). Lúc đó đi "Giao không thành" (C-25, 495) | [đề xuất] |
| B6 | Trả lệnh trong 24 giờ trước giờ lấy hàng: tin gấp. Không chặn. Đếm số lần trả lệnh theo đơn vị (báo cáo) | [đề xuất] |
| B7 | **Sale** chọn đơn vị mới (`doi_don_vi_lap`), lúc nào cũng được khi thẻ chưa có biên bản ký | [đề xuất 4 vai] |
| B8 | **Xưởng tự sửa bàn giao nhầm** khi đơn vị chưa tiếp nhận, với 4 điều kiện: (1) lý do; (2) báo Sale, hai đơn vị, kế toán; (3) giữ ngày Sale hẹn; (4) Sale đổi lại được | [đề xuất 4 vai] → phiếu 1.4 C |
| B9 | Thẻ cũ trỏ thẻ mới (`thay_the_boi`). Dòng thời gian deal ghi "Lần lắp X: Lắp A → Lắp B, lý do" | [đề xuất] |

### B.3 Dữ liệu, hàm, quyền

- Cột mới `ban_ghi.thay_the_boi uuid` (thẻ LĐ cũ → thẻ mới), `ban_ghi.ly_do_ket_thuc text` (hoặc dùng nhật ký sẵn có qua `app.ly_do`).
- `doi_don_vi_lap(deal, lần_lắp, công_ty_mới, lý_do)` (thân mới, thay 402): kết thúc thẻ cũ → `tao_the_ldvc` cho đơn vị mới (giá trị trống) →
  chép lần lắp, ngày lắp, giờ lắp, hạng mục → báo hai đơn vị + quản đốc + kế toán → `dong_bo_lich_hen_ke_hoach`.
- `tra_lenh_lap(the_ld, ly_do)`: quyền mới `ldvc.tra_lenh` (chép vai từ `ldvc.sua` của Điều phối VC). Kiểm B5.
- `sua_ban_giao_lap(the_ld, cong_ty_moi, ly_do)`: người có quyền bàn giao Lắp đặt của **thẻ SX nguồn** (xưởng). Kiểm chưa tiếp nhận, chưa việc nào xong. Gọi cùng lõi với `doi_don_vi_lap`.
- **`the_ldvc_cua` (262) phải đổi:** chỉ trả thẻ chưa kết thúc, chưa huỷ; khi có lần lắp thì trả theo lần lắp (phần D). Rà ~30 chỗ gọi trước khi đổi.

| Việc | Sale bên bán | Kế toán bán | Quản đốc | Điều phối cũ | Điều phối mới |
|---|---|---|---|---|---|
| Đổi đơn vị (chưa có biên bản ký) | ✔ | — | — | — | — |
| Sửa bàn giao nhầm (chưa tiếp nhận) | — | — | ✔ | — | — |
| Trả lệnh | — | — | — | ✔ | — |
| Xem thẻ cũ sau khi đổi | tóm tắt | — | tóm tắt | ✔ (thẻ mình) | — |
| Xem thẻ mới | tóm tắt | — | tóm tắt | — | ✔ |
| Thấy giá trị / phát sinh thẻ của đơn vị kia | — | — | — | — | — |

**SIẾT / NỚI:** SIẾT (đơn vị mới không còn thấy giá đơn vị cũ). NỚI nhỏ: quản đốc được đổi đơn vị lắp khi chưa tiếp nhận (B8); điều phối được kết thúc thẻ của mình (B4).

### B.4 Màn hình

- **Thẻ LĐ (điều phối):** menu Thao tác → "Trả lệnh" (hộp lý do, cảnh báo gấp khi < 24 giờ). Ẩn khi biên bản đã ký.
- **Deal (Sale):** khối Lần lắp hiện "Lắp A đã trả lệnh: lý do" + nút "Chọn đơn vị mới" (hộp chọn công ty có Lắp đặt, lý do).
  Hộp nhắc: "Đơn vị mới đặt lại ngày lấy hàng và phí".
- **Thẻ SX (quản đốc):** khối Bàn giao Lắp đặt có nút "Sửa đơn vị (bàn giao nhầm)" chỉ khi đơn vị chưa tiếp nhận.
- **Điện thoại (điều phối):** "Trả lệnh" trong menu thẻ của danh sách hẹp.

### B.5 Kiểm thử

- Đổi đơn vị: thẻ cũ kết thúc, thẻ mới giá trị null, không phát sinh, không việc cũ; ngày lắp giữ; ngày lấy hàng trống.
- `the_ldvc_cua` trả thẻ mới; mọi hàm gọi nó (cổng, lịch hẹn, `dat_ngay_lap`, tổng quan) đọc đúng thẻ mới.
- Trả lệnh khi biên bản đã ký → chặn. Trả lệnh rồi Sale chọn đơn vị → thẻ mới; chưa chọn → deal hiện nhãn.
- Quản đốc sửa bàn giao khi đơn vị đã tiếp nhận → chặn.
- **Chéo công ty:** Lắp B không đọc được giá trị, phát sinh, nhật ký, việc, tệp của thẻ cũ Lắp A; Lắp A không đọc được thẻ mới;
  quản đốc không thấy giá trị cả hai thẻ. (Đây là test của lỗ "lộ giá".)
- Cổng soát: đụng quyền + tiền (giá giữa công ty) → Codex.

### B.6 Lui lại

Rollback trả thân `doi_don_vi_lap` của 402, xoá `tra_lenh_lap`, `sua_ban_giao_lap`, quyền `ldvc.tra_lenh`. Cột `thay_the_boi` giữ (chỉ trỏ).
`the_ldvc_cua` trả thân 262 **chỉ khi** chưa có deal nào có hai thẻ LĐ; có rồi thì giữ bản lọc kết thúc (bản cũ trả sai thẻ).

---

## Phần C. C-31 Dời lịch sát ngày thành đề nghị cho xưởng

**Giải ca:** 4 (Sale kéo ngày lắp sớm hơn, xưởng không được hỏi), 8 (lịch đội), vòng 2 (kéo nhầm ngày lấy hàng, xưởng làm theo tin đầu).
Ca 22 (gia hạn qua ngày lắp) ngoài bộ ca được giao, chỉ dẫn.

### C.2 Luật (ba trường hợp)

| # | Khi nào | Gửi ai | Hạn trả lời | Quá hạn | Nhãn |
|---|---|---|---|---|---|
| C1 | Sale đặt ngày lắp mới **sớm hơn** ngày xưởng xong + số ngày giao (thẻ SX chưa kết thúc) | Quản đốc (phụ trách thẻ SX; trống thì người nhận lệnh mặc định, 466) | **4 giờ làm việc** | Sale bấm "Quyết, xưởng không trả lời" → ngày đổi, dòng thời gian ghi rõ | [đề xuất 4 vai] → phiếu 6.5 B |
| C2 | Xưởng gia hạn thẻ SX làm ngày xong + số ngày giao **qua** ngày lắp | Sale (đề nghị dời ngày lắp, đường 415 sẵn có, bắt bên trễ) | Theo leo thang 487 (24 giờ báo quản lý) | Hạn thẻ SX **giữ cũ** tới khi Sale trả lời | [đề xuất, X-09] → phiếu 6.5 B (xem ghi chú cuối file) |
| C3 | Đổi lịch lấy hàng **trong vòng 1 ngày** trước ngày lấy (ai đổi cũng vậy) | Quản đốc | **2 giờ** | **Giữ lịch cũ** | [đề xuất 4 vai] → phiếu 6.5 B |

- C4. Ngoại lệ: lý do "khách hoãn" đã được Sale xác nhận → đổi ngay, xưởng chỉ được báo. Áp cho C3; C1 không gặp (khách hoãn là dời muộn).
- C5. Xe đã rời xưởng (biên bản đã ký) → không đổi lịch lấy hàng; đi "Giao không thành" (495).
- C6. Quản đốc từ chối C1 phải ghi "ngày sớm nhất làm được". Sale thấy ngày đó ngay trong hộp.
- C7. Dời muộn (ngày lắp sau ngày xưởng xong) vẫn như nay: Sale đổi thẳng, xưởng được báo (416, 475).
- C8. "Giờ làm việc" đếm theo giờ làm của công ty xưởng → Q-GN3 đã chốt B [pkmax-bit 18/12, "Theo đề xuất cả 7"].

### C.3 Dữ liệu, hàm, quyền

- `de_nghi_doi_han` (415) thêm:
  - giá trị `loai`: `ngay_lap_som` (C1), `lich_lay_hang` (C3); C2 dùng `ngay_lap` sẵn có;
  - cột `nguoi_nhan` (người phải trả lời), `han_tra_loi timestamptz`, `gio_moi time` (C3), `ngay_som_nhat date` (C6),
    `xu_ly_qua_han` (`sale_quyet` / `giu_cu`), `ngoai_le` (`khach_hoan`).
- `dat_ngay_lap` / `dat_ngay_lan_lap` (phần D): gặp C1 thì không lưu, tạo đề nghị, trả `{cho_xuong: true, han}`.
  Đã có đề nghị `ngay_lap_som` quá hạn → hàm nhận thêm cờ `p_qua_han_xuong` để Sale quyết.
- `duyet_de_nghi_doi_han` (415): nhánh mới cho `ngay_lap_som` (đồng ý → gọi `dat_ngay_lap`) và `lich_lay_hang` (đồng ý → gọi `dat_lich_giao` 470).
- Trigger 467 đổi thành chặn: gia hạn qua ngày lắp → lỗi "Hạn mới qua ngày lắp — gửi đề nghị dời ngày lắp cho Sale" (giao diện mở sẵn hộp đề nghị, cùng kiểu 460).
  Mọi đường gia hạn vẫn đi qua (sửa thẻ, 465, duyệt 415). Đường duyệt của Sale đặt cờ bỏ qua.
- `dat_lich_giao` (470): trong vòng 1 ngày trước ngày lấy → tạo đề nghị `lich_lay_hang`, không lưu (trừ C4).
- `het_han_de_nghi()` (thợ chạy nền): C3 quá hạn → `tu_choi`, ghi "giữ lịch cũ"; C1 quá hạn → báo Sale "được quyết".

| Việc | Sale | Quản đốc | Điều phối | Đội |
|---|---|---|---|---|
| Gửi C1 (tự động khi đặt ngày) | ✔ | — | — | — |
| Trả lời C1, C3 | — | ✔ | — | — |
| Quyết C1 khi quá hạn | ✔ | — | — | — |
| Gửi C2 (tự động khi gia hạn) | — | ✔ | — | — |
| Trả lời C2 | ✔ | — | — | — |
| Gửi C3 | ✔ | — | ✔ | ✔ (đề nghị) |
| Xác nhận "khách hoãn" (C4) | ✔ | — | — | — |

**SIẾT / NỚI:** SIẾT (thêm bước hỏi). Không ai thấy thêm dữ liệu: quản đốc thấy ngày, lý do; không thấy tên khách hơn mức đang thấy.

### C.4 Màn hình

- **Hộp xem trước ngày lắp** (`XemTruocNgayLap.jsx`): dòng đỏ 466 thành "Sớm hơn xưởng xong — sẽ gửi quản đốc hỏi (hạn 4 giờ làm việc)". Nút "Gửi" thay "Lưu".
- **Deal:** nhãn "Chờ xưởng trả lời ngày lắp — còn 2 giờ 15". Quá hạn: nút "Quyết, xưởng không trả lời".
- **Quản đốc:** hộp đề nghị (`DeNghiDoiHan.jsx`, trang Hạn) thêm hai loại; nút "Đồng ý" / "Không kịp — sớm nhất ngày …".
- **Điện thoại (quản đốc, điều phối):** chuông → mở thẳng hộp trả lời; đếm ngược hạn; nút ≥ 44 px.

### C.5 Kiểm thử

- C1: ngày sớm hơn → không lưu, có đề nghị; đồng ý → chuỗi dời; từ chối → ngày giữ, Sale thấy ngày sớm nhất; quá hạn → Sale quyết được, trước hạn thì không.
- C2: gia hạn qua ngày lắp ở cả ba đường (sửa thẻ, 465, 415) → bị chặn, có đề nghị; Sale từ chối → hạn giữ.
- C3: đổi lịch còn 20 giờ → đề nghị; quá 2 giờ → giữ cũ; "khách hoãn" đã xác nhận → đổi ngay; biên bản đã ký → chặn.
- Hạn 4 giờ làm việc vắt qua đêm, qua Chủ nhật đúng giờ làm của công ty xưởng.
- **Chéo công ty:** quản đốc công ty khác (không phải xưởng của chuỗi) không trả lời được; đề nghị không lộ tên khách, tiền.
- Không đụng 5 hàm. `dat_ngay_lap` không thuộc 5 hàm, nhưng 491 (đang) không sửa nó; gộp sau 491.

### C.6 Lui lại

Rollback trả thân `dat_ngay_lap` (475), `dat_lich_giao` (470), trigger 467; đề nghị loại mới còn `cho` thì đóng `tu_choi` với ghi chú "lui lại", rồi bỏ giá trị khỏi ràng buộc.

---

## Phần D. C-26 Nhiều lần lắp, đợt tiền gắn lần lắp, đơn con có loại, bảo hành

**Giải ca:** 14 (bếp trước, phòng khách sau 1 tháng: ngõ cụt), 23 (đá lắp đợt 2 không có lịch), 25 (bảo hành đi đường vòng 7 bước, mất ngày gốc),
7 và 21 (lắp lần 2 sau làm lại; thẻ lần 1 đóng khi chưa lắp đủ), 4 (đơn làm lại mang ngày lắp cũ), 19 mục 19-4 (giao một phần).

**Hướng chọn.** Ba phương án cho mô hình:

| | Cách làm | Được | Mất |
|---|---|---|---|
| **A** | Bảng **lần lắp** của deal; thẻ SX / đơn con / thẻ LĐ trỏ lần lắp; ngày lắp ở lần lắp. Cột `ngay_lap` của deal giữ = ngày của **lần chính** | Lần lắp có trước thẻ (Sale hẹn trước khi xưởng bàn giao); đợt tiền gắn được; 70+ chỗ đọc `ngay_lap` cũ vẫn chạy | Thêm một bảng, một bước chuyển dữ liệu |
| B | Không bảng mới: ngày lắp riêng trên từng thẻ LĐ; deal suy danh sách từ thẻ | Ít dữ liệu mới | Chưa có thẻ thì không có lần lắp; đợt tiền không có chỗ gắn |
| C | Giữ một ngày lắp; chỉ đơn con có ngày riêng (491) | Không đổi mô hình | 475 dời đơn con theo deal; ca 14, 23, 25 vẫn kẹt |

**Đề xuất: A.** Pháp: đạt. Tình: khách tự xin lắp hai lần không bị ghi "trễ". Lý: đợt tiền và hạn gốc cần chỗ gắn trước khi có thẻ. Lệ: phiếu 6.2 B.

### D.2 Luật

| # | Luật | Nhãn |
|---|---|---|
| D1 | Deal có danh sách **lần lắp**. Mỗi lần: tên, loại (`chinh` / `bo_sung` / `lam_lai` / `bao_hanh`), ngày lắp, giờ, số ngày, hạng mục (trống = phần còn lại) | [đề xuất 4 vai] → phiếu 6.2 B |
| D2 | **Sale lập** lần lắp và hẹn ngày. **Điều phối** chọn đội, buổi, ngày lấy hàng của thẻ LĐ thuộc lần đó | [đề xuất 4 vai, thoả thuận 13] |
| D3 | Lần đầu tiên của deal = lần `chinh`. Ngày lắp của deal = ngày lần chính (giữ cột cũ). Dời lần chính như nay (475) | [PM: giữ chỗ đọc cũ] |
| D4 | Dời một lần lắp chỉ dời thẻ SX / đơn con / thẻ LĐ thuộc lần đó. Không dời lần khác | [đề xuất] |
| D5 | Mỗi lần lắp có **thẻ LĐ riêng**. Đơn con / thẻ SX bàn giao Lắp đặt cho lần nào thì thẻ LĐ mang lần đó | [đề xuất 4 vai] |
| D6 | Hạn gốc theo **từng lần lắp**, chụp theo mốc phiếu 6.1; hạn gốc cũ không đổi khi thêm lần | phiếu 6.1, 6.2 B |
| D7 | Lần `lam_lai` và `bao_hanh`: không hạn gốc riêng, không bắt bên gây trễ, không ghi đè ngày lần gốc | [CHỜ ANH CHỐT] Q-GN6 |
| D8 | Lịch sử: lần lắp không xoá; huỷ có lý do. Mỗi lần ghi ngày lắp thực tế, đội, kết quả (nối C-27) | [đề xuất] |
| D9 | **Đợt thanh toán gắn lần lắp** (tuỳ chọn). Đợt gắn lần L có mốc `truoc_giao` (hạn = ngày giao lần L) hoặc `sau_nghiem_thu` (hạn = nghiệm thu lần L + N ngày, Q-KT4) hoặc ngày cố định | [đề xuất 4 vai] → phiếu 6.2 B, 2.1 |
| D10 | Cổng của thẻ LĐ lần L đòi: đợt chưa gắn lần nào có hạn ≤ max(hôm nay, ngày giao) (như 460) **cộng** đợt gắn lần ≤ L đã tới hạn. Đợt gắn lần sau L **không** bị đòi | [đề xuất] → phiếu 2.1 |
| D11 | Nghiệm thu lần cuối của deal mới đẩy deal sang giai đoạn đồng bộ CRM (ca 14 mục 4.5) | [đề xuất] |
| D12 | Đơn con có **loại**: `phat_sinh` (khách thêm), `lam_lai` (lỗi), `bao_hanh`, `xuong_khac`. Đơn làm lại / bảo hành có hạng mục (491), bên gây ra (khi C-17 có), nối sự cố (495) | [đề xuất 4 vai] |
| D13 | Đơn `lam_lai` và `bao_hanh` giá 0, không sinh hoá đơn bán, không vào công nợ khách | [đề xuất] → phiếu 4.2 B, 2.5 |
| D14 | **Hạn bảo hành theo phân loại** (tủ bếp, nhôm kính…), anh đặt số tháng, luật có phiên bản và ngày hiệu lực | phiếu 4.2 B |
| D15 | Hạn bảo hành tính từ ngày **nghiệm thu của lần lắp chứa hạng mục đó** | [CHỜ ANH CHỐT] Q-GN4 |
| D16 | Yêu cầu bảo hành: Sale tạo trên deal (giai đoạn Khách), hoặc từ sự cố đội báo trên thẻ đã kết thúc (471). Bắt mô tả + ≥ 1 ảnh + **nguyên nhân** (vật tư / lắp / khách dùng sai / chưa rõ) | [đề xuất 4 vai, L-07] |
| D17 | Còn hạn + nguyên nhân vật tư / lắp / chưa rõ → **miễn phí cho khách**. Khách dùng sai hoặc hết hạn → có phí, đi phát sinh chờ khách đồng ý (C-19). Sale muốn miễn phí ngoài luật = giảm giá → người duyệt giá (phiếu 4.1) | [đề xuất] → Q-GN5 |
| D18 | Ai chịu chi phí bảo hành trong nội bộ: theo C-17 (người phân xử). "Lỗi lắp" thành "đội chịu" chỉ khi có biên bản / ảnh | phiếu 3.1, 6.3 |
| D19 | Bảo hành sinh **đơn SX loại `bao_hanh`** + **lần lắp loại `bao_hanh`** có ngày riêng → thẻ LĐ mới **đang mở** → đội xem SĐT theo luật 298 sẵn có. Không nới quyền xem SĐT trên thẻ đã kết thúc | [đề xuất] → Q-GN8 |

### D.3 Dữ liệu, hàm, quyền

**Bảng mới (đều có `cong_ty_id`, RLS bật, chỉ qua hàm):**
- `lan_lap`: `id`, `he_sinh_thai_id`, `cong_ty_id` (công ty bán), `deal_id`, `thu_tu`, `ten`, `loai`, `ngay_lap`, `gio_lap`, `so_ngay_lap`,
  `han_goc date` (D6, không sửa được sau khi chụp), `trang_thai` (`cho` / `dang` / `xong` / `huy`), `ly_do_huy`, `nghiem_thu_luc` (C-27 ghi),
  `lan_goc_id` (lần làm lại / bảo hành trỏ lần gốc), `tao_boi`, `tao_luc`. Duy nhất một lần `chinh` mỗi deal.
- `lan_lap_dong`: `lan_lap_id`, `dong_id` → `ban_ghi_dong` (dòng hàng của deal), `so_luong`. Trống = phần còn lại.
- `luat_bao_hanh`: `cong_ty_id`, `phan_loai`, `so_thang`, `hieu_luc_tu`, `phien_ban`, `tao_boi`. Chuyển sang bảng luật có phiên bản của Móng (K8) khi có.
- `yeu_cau_bao_hanh`: `id`, `cong_ty_id` (bán), `deal_id`, `lan_lap_goc_id`, `mo_ta`, `nguyen_nhan`, `het_han_ngay` (chụp lúc tạo), `con_han`,
  `mien_phi`, `ly_do`, `su_co_id` (nếu từ sự cố), `don_sx_id`, `lan_lap_id`, `trang_thai` (`mo` / `dang_xu_ly` / `dong` / `tu_choi`), `tao_boi`, `tao_luc`, `dong_luc`.
  Ảnh: tệp của deal, nhóm "Bảo hành", chia sẻ xưởng bằng `chia_se_tep` (275) sẵn có.

**Cột mới:** `ban_ghi.lan_lap_id` (thẻ SX, đơn con, thẻ LĐ); `ban_ghi.loai_don` (đơn con: D12);
`ban_ghi_dot_tt.lan_lap_id`, `ban_ghi_dot_tt.moc` (D9).

**Hàm dự kiến:**
- `tao_lan_lap(deal, du_lieu)`, `sua_lan_lap`, `huy_lan_lap(id, ly_do)` (Sale, quyền `crm.ban_giao`). Huỷ khi đã có thẻ LĐ qua cổng → chặn.
- `dat_ngay_lan_lap(lan_lap, ngay, ly_do, ben_tre)`: như `dat_ngay_lap` 475 nhưng chỉ dời thẻ có `lan_lap_id` đó. Áp C1 (phần C).
- `dat_ngay_lap` (475): giữ chữ ký, đổi thân: dời lần chính, chỉ dời thẻ của lần chính (D4). `xem_truoc_ngay_lap`: thêm tham số lần lắp.
- `tao_sx_con` (296; 491 đang sửa): nhận `loai_don`, `lan_lap_id` hoặc tạo lần lắp mới. **Gộp thân với 491** (cùng hàm).
- `tao_the_ldvc` (298; 497 đang sửa): nhận lần lắp từ thẻ nguồn, ngày lắp từ lần lắp. **Gộp thân với 497**.
- `thieu_thanh_toan` (460): thêm luật D9, D10.
- `the_ldvc_cua` (262): theo lần lắp (cùng thay đổi phần B).
- `tao_yeu_cau_bao_hanh(deal, du_lieu)`: tính còn hạn từ `luat_bao_hanh` + nghiệm thu lần gốc; tạo đơn SX `bao_hanh` (qua `tao_sx_con`) + lần lắp `bao_hanh`; báo quản đốc + điều phối.
- `tinh_hinh_lan_lap(deal)`: danh sách lần lắp cho deal / thẻ (ngày, đội, kết quả, cổng đạt / chưa); chỉ ngày + trạng thái cho xưởng và đội.
- Chuyển dữ liệu (chỉ dev / PGlite): mỗi deal có ngày lắp → một lần `chinh`; mọi thẻ SX / LĐ của chuỗi trỏ lần đó. Trên CSDL thật: trình anh (CLAUDE.md 2.8).

| Việc | Sale bên bán | Kế toán bán | Quản đốc | Điều phối | Đội |
|---|---|---|---|---|---|
| Lập, sửa, huỷ lần lắp; hẹn ngày | ✔ | — | — | — | — |
| Gắn đợt thanh toán với lần lắp | ✔ | ✔ | — | — | — |
| Xem danh sách lần lắp (ngày, trạng thái) | ✔ | ✔ | ✔ (lần có thẻ của xưởng) | ✔ (lần có thẻ của mình) | ✔ (thẻ mình) |
| Xem hạng mục lần lắp | ✔ | — | ✔ | ✔ | ✔ |
| Tạo đơn con có loại | ✔ (từ deal, 296) | — | ✔ | — | — |
| Đặt luật bảo hành | Phát hành luật: **trình anh** (CLAUDE.md 2.8) | | | | |
| Tạo yêu cầu bảo hành | ✔ | — | — | gợi ý từ sự cố | gợi ý từ sự cố |
| Quyết "miễn phí" ngoài luật | theo phiếu 4.1 | — | — | — | — |

**SIẾT / NỚI:** không ai thấy thêm dữ liệu khách. Xưởng và đội thấy thêm "lần lắp" của chuỗi mình (ngày, tên lần, hạng mục, không giá).
Đổi luật tiền ở cổng (D10) và bảo hành miễn phí (D13, D17): **trình anh**.

### D.4 Màn hình

- **Deal, khối "Lần lắp"** (thay ô ngày lắp đơn): bảng lần lắp (tên, loại, ngày, đơn vị, đội, cổng, kết quả). Nút "Thêm lần lắp", "Dời", "Huỷ".
  Lần chính hiện như ô ngày lắp cũ để người quen cách cũ không lạc.
- **Lịch thanh toán của deal:** cột "Gắn lần lắp" (chọn lần) và "Mốc" (ngày / trước giao / sau nghiệm thu).
- **Hộp "Đơn phát sinh" trên thẻ SX:** chọn loại (Phát sinh khách / Làm lại / Bảo hành), hạng mục (491), lần lắp (có sẵn hoặc "lần mới, ngày …").
- **Thẻ LĐ:** đầu thẻ ghi "Lần 2/3 — Phòng khách" hoặc "Bảo hành — bản lề cánh 2". Khối "Các lần khác của đơn này" chỉ ngày + trạng thái.
- **Lịch lắp tuần, bảng điều phối:** mỗi thẻ có nhãn lần ("L2", "BH"). Thẻ hai lần lắp không còn nằm chồng ngày.
- **Deal giai đoạn Khách:** nút "Yêu cầu bảo hành" → hộp: chọn lần lắp gốc / hạng mục, mô tả, ảnh (bắt), nguyên nhân. Hộp hiện ngay "Còn bảo hành tới 20/05/2027 — miễn phí" hoặc "Hết hạn — có phí".
- **Điện thoại (đội):** báo sự cố trên thẻ đã kết thúc có nút "Đề nghị bảo hành" (gửi Sale). Thẻ bảo hành mới hiện trong danh sách việc hôm nay như thẻ thường.

### D.5 Kiểm thử

- Ca 14 dựng lại: deal hai lần lắp cách 33 ngày; lần 2 đặt ngày lấy hàng 05/01 được; dời lần 2 không đụng lần 1; nghiệm thu lần 1 không đẩy deal sang Khách.
- Ca 23: lần `bo_sung` "Đá" ngày riêng khi lần chính giữ 15/12.
- Ca 25: bảo hành → đơn `bao_hanh` + lần `bao_hanh`; ngày lắp lần chính không đổi; không bắt bên gây trễ; đội xem SĐT trên thẻ bảo hành đang mở, có nhật ký.
- Cổng D10: đợt gắn lần 2 không chặn lần 1; đợt "sau nghiệm thu lần 1" chưa tới hạn khi lần 1 chưa nghiệm thu; đợt không gắn tính như 460.
- Đơn `lam_lai` / `bao_hanh` không sinh hoá đơn bán (đọc `chung_tu`).
- Hạn bảo hành: luật đổi phiên bản sau ngày nghiệm thu → yêu cầu dùng phiên bản hiệu lực lúc nghiệm thu.
- Chuyển dữ liệu: chạy trên PGlite với 194 test hiện có, 0 đỏ; `ngay_lap` của deal = ngày lần chính sau chuyển.
- **Chéo công ty:** đội công ty khác không đọc `lan_lap` của chuỗi khác; xưởng không đọc `ban_ghi_dot_tt` (đợt, số tiền) qua `tinh_hinh_lan_lap`;
  `yeu_cau_bao_hanh` không lộ sang công ty không trong chuỗi.
- Cổng soát: đổi mô hình + tiền → Codex. Không đụng 5 hàm; đụng `thieu_thanh_toan`, `dat_ngay_lap`, `tao_sx_con`, `tao_the_ldvc` → gộp thân với 491, 495, 497 trước.

### D.6 Lui lại

Chia lui theo bước (mục 8): mỗi bước một rollback.
- Lùi bước "đợt gắn lần lắp": bỏ hai cột ở `ban_ghi_dot_tt`, `thieu_thanh_toan` về thân 460.
- Lùi bước "lần lắp": thẻ lấy lại `ngay_lap` từ lần lắp của mình (cột cũ vẫn còn, D3 giữ nó đồng bộ), rồi bỏ `lan_lap_id`. Deal có > 1 lần thì **không lui được mà không mất lịch lần 2** → trước khi lui phải xuất danh sách lần lắp.
- Bảo hành: tắt nút, giữ bảng (chứng từ lời hứa với khách, không xoá).

---

## Phần E. C-22 Biên bản giao nhận + tem kiện + biên bản ngược

**Giải ca:** 5 (hai đơn tráo hàng, không biết tráo ở khâu nào), 7 (thiếu cánh: xưởng không nhận lỗi khi không có biên bản),
24 (vỡ kính: rõ vỡ sau khi đội ký), 4 (đối chiếu màu lúc nhận), 6 (hàng chở về không ai biết đang ở đâu → biên bản ngược).

**Điều kiện:** phiếu **3.3 B**. Anh chọn 3.3 C (chỉ ảnh) thì bỏ phần ký, giữ tem + ảnh.

### E.2 Luật

| # | Luật | Nhãn |
|---|---|---|
| E1 | Xưởng lập **kiện** lúc "Hoàn thành – đóng gói": mỗi kiện gắn hạng mục; in **tem**: mã thẻ SX, số thẻ LĐ (nếu đã có), lần lắp, tên viết tắt khách (`ten_viet_tat` 298), "kiện x/y" | [đề xuất 4 vai] |
| E2 | "**Kiện nguyên**" do **xưởng** đánh dấu, kèm ảnh niêm phong. Đội không tự khai | [đề xuất 4 vai] |
| E3 | Lúc bốc xe: **một màn chung**. Xưởng tick từng kiện / hạng mục + ảnh kiện có tem; đội đối chiếu, tick, bấm **"Ký nhận"** | [đề xuất 4 vai] → phiếu 3.3 B; cách ký → Q-GN7 |
| E4 | Chưa ký thì thẻ LĐ **không sang cột vận chuyển** (cột có cờ "cần biên bản", chặn mọi đường đổi cột như 460) | [đề xuất 4 vai] |
| E5 | Đội ghi thiếu / trầy trong **2 giờ** sau giờ lấy hàng (lấy mốc muộn hơn giữa giờ lấy hàng và lúc ký). Nhắc 30 phút trước hạn. Kiện nguyên được ghi thiếu lúc mở ở công trình, không tính hạn | [đề xuất 4 vai]; mốc "muộn hơn" → Q-GN9 |
| E6 | Ghi thiếu → tạo sự cố "thiếu / sai hàng" (471) nối dòng biên bản, báo quản đốc, gợi ý "Tạo đơn làm lại" (495) | [đề xuất] |
| E7 | Biên bản là **căn cứ** cho người phân xử (C-17). Biên bản không tự quyết ai chịu tiền | [đề xuất] → phiếu 3.1 |
| E8 | Hàng chở về xưởng (giao không thành, 495, chọn "về xưởng") → **biên bản ngược**: đội giao, xưởng kiểm, ký, ảnh. Thẻ SX hiện "Hàng chở về". Về kho đội thì không cần biên bản ngược, thẻ LĐ ghi "hàng ở kho đội" | [đề xuất 4 vai] |
| E9 | Biên bản đã ký không sửa, không xoá. Sai thì ghi dòng bổ sung có lý do | Lệ: chứng từ không xoá (TT2) |
| E10 | Đơn vị lắp thuê ngoài chỉ ghi tên (Q-LĐ4): điều phối nội bộ ký thay, ghi tên người nhận ngoài | [đề xuất] → phiếu Q-LĐ4 |
| E11 | Biên bản thay "xác nhận hai bên" của phần mềm cũ | phiếu Q-LĐ5 |

### E.3 Dữ liệu, hàm, quyền

**Bảng mới (RLS bật, chỉ qua hàm):**
- `kien_hang`: `id`, `cong_ty_id` (xưởng), `the_sx_id`, `lan_lap_id`, `so_thu_tu`, `tong_kien`, `dong_ids uuid[]` (hạng mục thẻ SX), `kien_nguyen`, `anh_niem_phong` → `ban_ghi_tep`, `tao_boi`, `tao_luc`.
- `bien_ban_giao_nhan`: `id`, `he_sinh_thai_id`, `the_ld_id`, `the_sx_id`, `chieu` (`xuat` / `nguoc`), `cong_ty_giao`, `cong_ty_nhan`,
  `trang_thai` (`nhap` / `cho_ky` / `da_ky` / `huy`), `nguoi_giao`, `giao_luc`, `nguoi_nhan`, `ten_nguoi_nhan_ngoai` (E10), `ky_luc`, `han_ghi_thieu timestamptz`.
  Một biên bản `xuat` còn hiệu lực mỗi thẻ LĐ.
- `bien_ban_dong`: `bien_ban_id`, `kien_id`, `dong_id`, `giao_tick`, `nhan_tick`, `tinh_trang` (`du` / `thieu` / `tray` / `vo` / `sai`), `ghi_chu`,
  `ghi_boi`, `ghi_luc`, `sau_ky boolean`, `sau_han boolean`, `su_co_id`.
- Ảnh: `ban_ghi_tep` nhóm "Biên bản" gắn **thẻ SX** (ảnh xưởng chụp) và **thẻ LĐ** (ảnh đội chụp). Hai bên đọc ảnh của nhau **chỉ qua** hàm `anh_bien_ban(bien_ban)`.
- Cột mới `module_buoc.can_bien_ban boolean` (cấu hình cột, như `cong_giao_hang`). Trigger `chan_di_khi_chua_ky` (before update of buoc_id), không sửa `chuyen_buoc`.

**Hàm dự kiến:** `tao_kien(the_sx, ds)`, `danh_dau_kien_nguyen(kien, tep)`, `in_tem(the_sx)` (dữ liệu cho trang in),
`mo_bien_ban(the_ld)` (xưởng hoặc đội), `tick_bien_ban(dong, ben, tinh_trang)`, `ky_bien_ban(id)`, `ghi_thieu(bien_ban, dong, tinh_trang, ghi_chu)`,
`mo_bien_ban_nguoc(giao_khong_thanh_id)`, `xem_bien_ban(id)` (cho cả hai công ty, Sale chỉ trạng thái), thợ chạy nền nhắc 30 phút.

| Việc | Sale bên bán | Quản đốc / thợ xưởng | Điều phối | Đội |
|---|---|---|---|---|
| Tạo kiện, in tem, đánh dấu kiện nguyên | — | ✔ | — | — |
| Tick phía giao (biên bản xuất) | — | ✔ | — | — |
| Tick phía nhận, ký | — | — | ✔ (ký thay đơn vị ngoài) | ✔ |
| Ghi thiếu / trầy sau ký | — | — | ✔ | ✔ |
| Biên bản ngược: giao / nhận | — | nhận | giao | giao |
| Xem biên bản đầy đủ (dòng, ảnh) | trạng thái + dòng thiếu (chờ phiếu 1.1) | ✔ | ✔ | ✔ |

**SIẾT / NỚI:** NỚI có kiểm soát giữa hai công ty: xưởng và đội lắp thấy ảnh, dòng biên bản của nhau, **chỉ** của thẻ trong chuỗi mình.
Ảnh kiện, tem: không giá, không SĐT; tên viết tắt theo phiếu 1.2. Đây là **kênh dữ liệu giữa công ty** → test chéo bắt buộc (CLAUDE.md 2.5).

### E.4 Màn hình

- **Thẻ SX, khối "Đóng gói":** nhập số kiện, kéo hạng mục vào từng kiện, đánh dấu kiện nguyên (bắt ảnh), nút "In tem" (trang in khổ tem, một tem mỗi kiện).
- **Màn "Bốc xe"** (mở từ thẻ LĐ hoặc thẻ SX, cùng một biên bản): danh sách kiện, mỗi dòng hai ô tích (Xưởng / Đội), nút chụp ảnh, ô tình trạng.
  Nút "Ký nhận" sáng khi mọi kiện có hai dấu tích. Hai người dùng hai máy của mình, thấy nhau tích theo thời gian thực (bảng realtime 283).
- **Thẻ LĐ:** khối "Biên bản giao nhận": đã ký lúc nào, ai ký, đếm ngược hạn ghi thiếu, nút "Ghi thiếu / trầy".
- **Deal (Sale):** dòng "Đã giao cho đội lúc 07:40 — đủ" hoặc "Thiếu 1 kiện, đang xử lý".
- **Điện thoại (xưởng và đội — màn chính của phần này):** web màn hẹp, ô tích ≥ 44 px, nút "Chụp" mở máy ảnh (471 đã làm cho `KhoiViec.jsx`),
  chữ to, một kiện một dòng. Mất mạng: không lưu nháp ngoài máy ở bước đầu (không làm chạy ngoại tuyến); báo "Chưa gửi được, thử lại".

### E.5 Kiểm thử

- Ca 5 dựng lại: hai đơn, tem khác nhau (số thẻ LĐ, tên viết tắt); tráo kiện → biên bản cho thấy đúng / sai ở khâu nào.
- Chưa ký → kéo thẻ LĐ sang cột vận chuyển bị chặn ở mọi đường (kéo, hàng loạt, nhảy cột). Ký rồi → qua.
- Ghi thiếu trong 2 giờ → sự cố "thiếu / sai hàng", quản đốc nhận tin; sau 2 giờ → dòng `sau_han`; kiện nguyên → không có `sau_han`.
- Biên bản đã ký: sửa / xoá bị chặn; dòng bổ sung có lý do.
- Biên bản ngược: giao không thành "về xưởng" → biên bản ngược mở, thẻ SX hiện "Hàng chở về".
- **Chéo công ty:** xưởng X không đọc biên bản của chuỗi xưởng Y; đội công ty lắp khác không đọc ảnh; `anh_bien_ban` không trả tệp của deal;
  không trường nào có SĐT, giá. Người không trong chuỗi gọi `xem_bien_ban` → 42501.
- Cổng soát: dữ liệu giữa công ty → Codex.

### E.6 Lui lại

Rollback bỏ trigger chặn cột trước (thẻ đi lại như cũ), rồi bỏ hàm. Bảng biên bản **giữ** (chứng cứ cho tranh chấp), chỉ thu quyền ghi.
Cờ `can_bien_ban` về false cho mọi cột là cách tắt nhanh không cần rollback.

---

## 5. Báo cáo hoá (chung)

- **Nhật ký đủ trường** cho: xin / duyệt / hết hạn mở cổng; trả lệnh; đổi đơn vị; tạo, dời, huỷ lần lắp; gắn đợt; yêu cầu bảo hành; ký, ghi thiếu biên bản; đề nghị sát ngày và cách xử lý quá hạn.
- **KPI tự tính** (khối Giao – lắp ở Tổng quan dự án, `KhoiGiaoLap.jsx`):
  lần lắp đúng hẹn (theo hạn gốc từng lần); chuyến có biên bản ký trước khi xe chạy; mở cổng khi chưa thu đủ / 100 chuyến theo người duyệt;
  trả lệnh theo đơn vị; đề nghị sát ngày xưởng không trả lời; số yêu cầu bảo hành theo phân loại và nguyên nhân.
- **Cảnh báo khi hỏng âm thầm:** lần lắp có ngày mà chưa có thẻ LĐ sau N ngày; thẻ LĐ qua cột vận chuyển mà không có biên bản (chỉ có thể do lui lại / sửa tay);
  đề nghị mở cổng còn `cho` sau hạn (thợ chạy nền không chạy); đợt gắn lần lắp đã huỷ.

## 6. Sửa chữa hoá (chung)

- Mỗi lần mở cổng (cả căn cứ UNC), mỗi lần Sale quyết khi xưởng không trả lời, mỗi lần miễn phí bảo hành ngoài luật là một **ngoại lệ có lý do**.
- Hằng tháng PM xem lại: người duyệt nào mở cổng nhiều; xưởng nào hay không trả lời; nguyên nhân bảo hành nào lặp → sửa luật hoặc báo xưởng.
- Kịch bản dựng lại ca 5, 6, 7, 14, 15, 19, 23, 24, 25 trên PGlite chạy mỗi khi đổi luồng giao lắp.

## 7. Kiểm chứng chung (xong khi)

- Mỗi luật A1–A9, B1–B9, C1–C8, D1–D19, E1–E11 có test SQL đỏ trước, xanh sau.
- Mỗi phần có **test chéo công ty** (đã ghi ở A.5, B.5, C.5, D.5, E.5). Thiếu = CHẶN (CLAUDE.md 2.5).
- Dòng cuối PGlite: `y = 0` lỗi **và** `N = 0` migration lỗi. Test backend xanh.
- Phần A, B, D, E đụng tiền / quyền / dữ liệu khách: soát phiên mới **và Codex** 0 CHẶN trên commit cuối. Phần C: soát phiên mới.
- Bấm thật trên dev cần **một công ty bật Lắp đặt** (hiện không có). Tạo công ty thử là dữ liệu test, làm được; áp migration mới lên CSDL dev thì hỏi pkmax-bit trước.

---

## 8. Chia đợt

Không gán số migration ở đây. Lấy số trống theo `docs/15-chia-vung.md` mục 2 lúc viết (498–499 đang trống; 491, 495–497 chưa gộp).
Không bước nào sửa 5 hàm chung hay `chuyen_buoc`: chặn đều bằng trigger như 460.

**Trước tiên (Đợt 1, làm được ngay, không chờ anh):** nhãn "Chưa qua cổng" (A1); `the_ldvc_cua` chỉ trả thẻ chưa kết thúc (sửa lỗi, cần cho B và D).

### Đợt 2 — sau khi anh trả lời 2.1, 2.2, 3.2, 3.5, 1.4, 6.5 và Q-GN1–3

| Bước | Nội dung | Cần trước | Ước lượng | Cổng soát |
|---|---|---|---|---|
| 2.1 | C-13 xin – duyệt mở cổng (A2–A9), bỏ ghi đè của điều phối | phiếu 2.1, 3.2, 3.5; quyền `crm.duyet_mo_cong` hoặc vai Kế toán (2.3) | 1 migration + 2 màn | Codex |
| 2.2 | C-13 căn cứ "khách báo + UNC" (A6) | C-03 (khoản thu hai trạng thái, phiếu 2.2) | nhỏ | Codex |
| 2.3 | C-24 trả lệnh + đổi đơn vị không tại chỗ (B1–B7, B9) | phiếu 1.4, Q-GN2; bước Đợt 1 `the_ldvc_cua` | 1 migration + 2 màn | Codex |
| 2.4 | C-24 xưởng tự sửa bàn giao nhầm (B8) | 2.3 | nhỏ | soát thường |
| 2.5 | C-31 trường hợp C1 (Sale kéo sớm) | phiếu 6.5, Q-GN3 (giờ làm) | 1 migration | soát thường |
| 2.6 | C-31 trường hợp C2 (gia hạn qua ngày lắp) | 2.5 | nhỏ | soát thường |
| 2.7 | C-31 trường hợp C3 (lịch lấy hàng sát ngày) + ngoại lệ | 2.5 | nhỏ | soát thường |

### Đợt 3 — sau khi anh trả lời 6.1, 6.2, 4.2, 3.3, 3.6, 3.1 và Q-GN4–9

| Bước | Nội dung | Cần trước | Ước lượng | Cổng soát |
|---|---|---|---|---|
| 3.1 | Lần lắp lõi (D1–D8): bảng, `dat_ngay_lan_lap`, chuyển dữ liệu dev, khối "Lần lắp" | phiếu 6.1, 6.2; 491 + 497 đã gộp (gộp thân `tao_sx_con`, `tao_the_ldvc`) | 2 migration + 3 màn | Codex |
| 3.2 | Đợt tiền gắn lần lắp + cổng theo lần (D9–D11) | 3.1; phiếu 2.1 | 1 migration | Codex |
| 3.3 | Đơn con có loại (D12–D13) | 3.1; C-17 cho ô bên gây ra (có thể để trống tới khi có) | 1 migration | Codex (tiền: không hoá đơn) |
| 3.4 | Bảo hành (D14–D19) | 3.3; phiếu 4.2; luật bảo hành do anh phát hành | 1 migration + 1 màn | Codex |
| 3.5 | Tem kiện + kiện nguyên (E1–E2) | 3.1 (tem ghi lần lắp) | 1 migration + trang in | soát thường |
| 3.6 | Biên bản xuất + chặn cột + ghi thiếu (E3–E7, E9–E11) | 3.5; phiếu 3.3; màn điện thoại X-18 / C-37 | 1–2 migration + màn "Bốc xe" | Codex |
| 3.7 | Biên bản ngược (E8) | 3.6; 495 đã gộp | nhỏ | Codex |

**Rủi ro chung:**
- Trùng hàm: `tao_sx_con` (491), `tao_the_ldvc` (497), `thieu_thanh_toan` (460), `dat_ngay_lap` (475). Bản sau phải gộp thân bản trước (CLAUDE.md 2.2).
- `the_ldvc_cua` có ~30 chỗ gọi; `ngay_lap` đọc ở ~70 file. D3 giữ cột cũ để không phải sửa hết một lần.
- Lắp đặt chưa bấm thật lần nào. Bước 3.1 nên đi kèm một công ty thử bật Lắp đặt trên dev (dữ liệu test).

---

## 9. Cần anh chốt — câu đã có trong phiếu

| Phần | Câu | Phiếu đề xuất | Đặc tả này cần gì | Nếu chưa trả lời |
|---|---|---|---|---|
| A | **2.1** Cổng có xét tiền? | C | A, D10 chỉ cần khi A hoặc C | Không làm phần A, chỉ nhãn A1 |
| A | **3.2** Ai duyệt mở cổng | B (kế toán trước, Sale khi vắng) | Như B. "Vắng" → Q-GN1 | Điều phối tự ghi đè như nay |
| A | **3.5** Người trực ngoài giờ | A (không trực, duyệt từ hôm trước) | Đặc tả theo A (luật A4). Anh chọn C thì A4 bỏ, Sale duyệt ngoài giờ | Như nay |
| A | **2.2** Khoản thu hai trạng thái | B | Căn cứ "khách báo + UNC" (A6) cần trạng thái "khách báo" | Bỏ bước 2.2 |
| A | **2.3** Vai Kế toán | B | Người duyệt bên bán | Gán quyền riêng `crm.duyet_mo_cong` |
| B | **1.4** Đổi đơn vị | B, thêm phần C (xưởng tự sửa) | Như B + C với 4 điều kiện. Phát sinh của đơn vị cũ → Q-GN2 | `doi_don_vi_lap` 402 như nay |
| C | **6.5** Dời sát ngày | B | Như B, tách người duyệt từng trường hợp (ghi chú cuối file) | Như nay (466, 467, 470 chỉ báo) |
| D | **6.2** Hạn gốc nhiều lần lắp | B | Lần lắp có hạn gốc riêng. Làm lại / bảo hành → Q-GN6 | Một ngày lắp; 475 mở lối tạm |
| D | **6.1** Hạn gốc chụp lúc nào | A (kế toán xác nhận cọc) | Mốc chụp `lan_lap.han_goc` | Không chụp hạn gốc |
| D | **4.2** Bảo hành | B, anh đặt số tháng | Số tháng từng phân loại. Mốc tính → Q-GN4 | Không có bảo hành |
| D | **3.6** Ai nghiệm thu | B (Sale) | Mốc hạn bảo hành, đợt "sau nghiệm thu" | Đợt `sau_nghiem_thu` chưa dùng được |
| D, E | **3.1** Người phân xử; **6.3** bên gây trễ | C; B | Bên chịu bảo hành, thiếu hàng | Biên bản chỉ là chứng cứ, không ai chốt |
| E | **3.3** Biên bản | B | Như B | Không biên bản |
| E | **Q-LĐ4** Đơn vị ngoài; **Q-LĐ5** xác nhận hai bên | Chỉ ghi tên; "Tiếp nhận" là đủ | E10, E11 | — |
| D, E | **1.2** Xưởng thấy gì | C (tên viết tắt) | Tem in tên viết tắt; anh chọn B thì tem chỉ ghi mã | Tem ghi mã |

## 10. Cần anh chốt — câu **chưa có** trong phiếu (đề nghị thêm)

**Q-GN1. "Kế toán vắng" xác định thế nào để Sale được duyệt mở cổng thay?** (phần A, luật A3)
- A. Sale tự khai lý do, không kiểm gì.
- B. Kế toán có đơn nghỉ đã duyệt hôm đó, **hoặc** đã qua nửa thời hạn duyệt mà kế toán chưa trả lời. Sale vẫn ghi lý do.
- C. Chỉ khi kế toán có đơn nghỉ đã duyệt.
- **Đề xuất: B.** Pháp: đạt. Tình: xe không chờ khi kế toán bận. Lý: hệ thống kiểm được, Sale không tự cho mình quyền. Lệ: khớp "Sale chỉ khi kế toán vắng" của 4 vai.

**Q-GN2. Đổi đơn vị lắp: phát sinh có phí của đơn vị cũ xử lý thế nào?** (phần B, luật B3)
- A. Chặn đổi khi còn phát sinh có phí chưa huỷ (như phiếu 1.4 B).
- B. Không chặn. Phát sinh ở lại thẻ cũ của đơn vị cũ; báo kế toán bên bán.
- **Đề xuất: B.** Pháp: không xoá chứng từ. Tình: đơn vị cũ đã chạy chuyến thì không mất khoản đòi; Sale không bị kẹt. Lý: khoản đó về sau đi sổ chi (C-16).
  Lệ: lệch chữ phiếu 1.4 B, nên cần anh chọn.

**Q-GN3. "Giờ làm việc" để đếm hạn 4 giờ làm việc, 1 ngày làm việc?** (phần A, C) — **Đã chốt B [pkmax-bit 18/12, "Theo đề xuất cả 7"]**; giờ cụ thể do từng công ty khai.
- A. Một giờ chung: 8:00–17:00, Thứ Hai – Thứ Bảy, cho mọi công ty.
- B. Mỗi công ty cài giờ làm (mặc định như A), có nhật ký khi đổi.
- C. Đếm giờ đồng hồ (4 giờ liền, kể cả đêm).
- **Đề xuất: B.** Pháp: đạt. Tình: xưởng làm Thứ Bảy, văn phòng có thể không. Lý: hạn đêm không công bằng. Lệ: ngưỡng là cấu hình, không nằm trong code (TT5 bước 3).

**Q-GN4. Hạn bảo hành tính từ ngày nào?** (phần D, luật D15)
- A. Ngày nghiệm thu của **lần lắp chứa hạng mục đó**.
- B. Ngày nghiệm thu lần lắp cuối của deal.
- C. Ngày giao hàng.
- **Đề xuất: A.** Tình: bếp lắp trước được bảo hành từ ngày lắp bếp. Lý: khớp mô hình lần lắp. Phụ thuộc phiếu 3.6.

**Q-GN5. Ai quyết miễn phí bảo hành ngoài luật** (khách dùng sai, hoặc đã hết hạn)? (phần D, luật D17)
- A. Sale tự quyết, ghi lý do.
- B. Coi là **giảm giá**, đi người duyệt giá theo phiếu 4.1 (Sale tới 5%, vượt thì giám đốc).
- C. Luôn giám đốc công ty bán duyệt.
- **Đề xuất: B.** Lệ: dùng lại luật anh đã duyệt (TT2 luật 6), không đặt luật mới. Tình: Sale vẫn linh hoạt với khách quen.

**Q-GN6. Lần lắp làm lại / bảo hành có hạn gốc riêng không?** (phần D, luật D7; phiếu 6.2 chỉ nói phụ lục)
- A. Không. Làm lại đo trễ theo hạn gốc của lần gốc; bảo hành đo riêng "số ngày xử lý bảo hành".
- B. Có, mỗi lần lắp kể cả làm lại có hạn gốc.
- **Đề xuất: A.** Tình: lỗi của mình không được "làm mới" lời hứa. Lý: KPI đúng hẹn không bị làm đẹp bằng lần làm lại.

**Q-GN7. Ký biên bản bằng gì?** (phần E, luật E3) — **Đã chốt A cho biên bản giữa các công ty trong hệ sinh thái [pkmax-bit 18/12, "Theo đề xuất cả 7"]**; đơn vị thuê ngoài cần giá trị pháp lý vẫn trình anh.
- A. Bấm "Ký nhận" bằng tài khoản đăng nhập của đội, kèm ảnh kiện có tem.
- B. Vẽ chữ ký trên điện thoại.
- C. Ký giấy, chụp ảnh tờ biên bản.
- **Đề xuất: A.** Pháp: biên bản nội bộ giữa hai công ty trong hệ sinh thái; tài khoản riêng + giờ ký + ảnh đủ làm chứng cứ nội bộ. Tình: nhanh lúc bốc xe. Lý: chữ ký vẽ không thêm thông tin.
  Nếu anh cần giá trị pháp lý với bên ngoài (đơn vị thuê ngoài), chọn C cho đơn vị ngoài.

**Q-GN8. Đội có được xem SĐT trên thẻ đã kết thúc khi có sự cố / bảo hành mở không?** (phần D, luật D19; danh mục C-33 ghi TRÌNH, phiếu chưa có câu)
- A. Không nới. Bảo hành tạo thẻ LĐ mới đang mở; luật 298 sẵn có đã cho đội xem SĐT, có nhật ký.
- B. Nới: thẻ đã kết thúc có sự cố mở thì người tham gia xem được, có nhật ký.
- **Đề xuất: A.** Pháp: không mở thêm dữ liệu khách. Tình: đội vẫn gọi được khách khi đi bảo hành. Lý: ca 25 kẹt vì đội mở thẻ cũ; có thẻ bảo hành thì hết kẹt.

**Q-GN9. Hạn ghi thiếu 2 giờ tính từ đâu khi xe bốc muộn?** (phần E, luật E5)
- A. Từ giờ lấy hàng đã hẹn (như 4 vai thoả thuận, như 495 đang đánh dấu).
- B. Từ mốc muộn hơn giữa giờ lấy hàng và lúc ký biên bản.
- **Đề xuất: B.** Tình: xe trễ không làm đội mất quyền ghi thiếu. Lý: lúc ký là lúc đội thật sự nhận hàng. Cần báo 495 đổi mốc khi gộp.

**Sửa phiếu đề nghị (không phải câu mới):**
- Phiếu **6.5 B** ghi "ba trường hợp thành đề nghị cho quản đốc". Theo X-09, trường hợp "xưởng gia hạn qua ngày lắp" là đề nghị **gửi Sale** (Sale là người giữ ngày lắp). Nên sửa chữ trong phiếu.
- Phiếu **1.4 B** ghi "chặn khi còn phát sinh có phí chưa huỷ"; 4 vai đề xuất giữ lại thẻ cũ. Đã đưa thành Q-GN2.

---

## 11. Ca × phần đặc tả này

| Ca | Phần giải | Còn phụ thuộc nhóm khác |
|---|---|---|
| 4 | D (đơn làm lại có lần lắp riêng), C1 (Sale kéo sớm), E (đối chiếu lúc nhận) | C-17 phân xử, C-29 màu là trường |
| 5 | E (tem, biên bản) | C-17 (ai chịu chuyến thêm), C-38 báo khách |
| 6 | A (xin mở cổng), E8 (biên bản ngược) | C-25 (495), C-16 phí chuyến hỏng |
| 7 | D (lần lắp 2 có thẻ riêng), E (biên bản phân xử thiếu cánh) | C-27 chặn nghiệm thu (495), C-06 hoàn tiền |
| 8 | B (đổi đơn vị khi đội kín), C3 | C-28 đội nhóm, buổi (496) |
| 14 | D (hai lần lắp, đợt tiền gắn lần) | — |
| 15 | B (trả lệnh, đổi đơn vị) | C-29 địa chỉ lắp (497), phí vận chuyển C-16 |
| 19 | A (dời hạn qua người duyệt), D10 (giao một phần bằng lần lắp riêng) | C-12 dời hạn đợt = ghi đè, C-02 sổ tiền |
| 21 | D (đơn làm lại có loại, lần 2) | C-17 "Sale đo sai", C-23 ô "cần xưởng" |
| 23 | D (lần `bo_sung` cho đá) | C-35 thu mua (đổi NCC) |
| 24 | E (vỡ sau ký → rõ khâu) | C-16 nhà xe, cước xe |
| 25 | D (bảo hành, thẻ mới đang mở, SĐT) | C-17 ai chịu bảo hành |
| 26 | Chỉ gián tiếp: lần lắp ghi rõ đội nào làm | C-06 đền khách, C-16, C-17, C-23 ảnh bắt buộc |

## 12. Giới hạn

- Tôi **không** chạy test, không chạy PGlite, không bấm dev. Hiện trạng ở mục 0 là đọc mã và đầu file.
- 491, 495–497 chỉ đọc phần mô tả đầu file, chưa đọc thân hàm.
- Ước lượng số migration và màn ở mục 8 là ước đoán, chưa tính thời gian soát.
- Số "~30 chỗ gọi `the_ldvc_cua`" và "~70 file đọc `ngay_lap`" là đếm bằng grep, gồm cả các bản thay thân cũ.

---

## Bản vẽ Stitch

Project Stitch `8369636615145157416` ("QLCV2 · Đ2-3 Tiền, hợp đồng, giao nhận, quyền"). Danh sách đủ và lý do dùng project riêng: [`../32-stitch-dot2-3.md`](../32-stitch-dot2-3.md). Bản vẽ [đề xuất], chưa ai duyệt giao diện; chưa xem ảnh từng màn.

| Mã | Màn | Id màn | Minh hoạ | Câu phiếu |
|---|---|---|---|---|
| GN1 | Bốc xe – biên bản giao nhận, **phương án B** (tích hai bên + ký), điện thoại [đề xuất] | `ab53fa6052934d5b8614f0cb91acf965` | Phần E (C-22) | 3.3 B, Q-GN7, Q-GN9 |
| GN1b | Bốc xe, **phương án C** (chỉ ảnh, không ký), điện thoại | `ccbd328d684f41da874ce978c83e22c9` | Phần E | 3.3 C |
| GN2 | Lần lắp của deal: nhiều lần lắp, đơn vị đã trả lệnh + "Chọn đơn vị mới", bảo hành, đợt gắn lần lắp | `c1799d898c114a57b8fd394f7924ecc2` | Phần D (C-26), Phần B (C-24) | 6.2, 4.2, 1.4, 2.1, Q-GN4…Q-GN6 |
| GN3 | Quản đốc – cần trả lời: ngày lắp sớm hơn xưởng xong, lịch lấy hàng sát ngày (kèm dừng lệnh, hạng mục đổi), điện thoại | `c9f0c786cf2048939996012a9def04b7` | Phần C (C-31) | 6.5, Q-GN3 |

Phần A (xin mở cổng) phía người duyệt: màn QC1 (`quyen-giua-cong-ty.md`). **Chưa vẽ:** phía điều phối "Xin mở cổng", "Trả lệnh"; khối Đóng gói + in tem; hộp "Yêu cầu bảo hành"; biên bản ngược.
