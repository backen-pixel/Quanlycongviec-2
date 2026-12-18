# Phát sinh liên vai: đặc tả

Lập 05/12/2026; cập nhật cùng ngày: đối chiếu QLCV1 (0.4), góc nhìn bốn vai (0.5), phiếu ba chiều (mục 1), PS12–PS14, mục "Không làm".
**Trạng thái: [đề xuất]**, chưa ai duyệt. **Đợt 1 và phần Đợt 2 không tiền đã làm trên nhánh, 538 đã áp CSDL dev 05/12**
[pkmax-bit 05/12: làm trên dev trước khi anh Hùng duyệt đặc tả, số dùng [mặc định]]: migration 538, route `hanhTrinh.js`, thợ chạy nền.
Đợt 3 (chiều Tiền, chéo công ty) và "sửa phát sinh có phí" vẫn chờ anh Hùng.
Theo CLAUDE.md 2.1 và docs/13 TT5: cách chạy mới phải có đặc tả 6 mục, anh Hùng duyệt trước khi viết code.

**Việc cần giải:** một phát sinh của dự án (khách thêm, khách bớt, sự cố, đổi thiết kế) kéo theo việc của nhiều người:
Sale, kế toán, xưởng, đội lắp. Hôm nay hệ thống ghi phát sinh trên **một thẻ** và gửi **một tin một lần**. Sau đó không còn gì
theo dõi ai đã làm phần của mình. Qua 6 vòng thử vai, lỗi lặp nhiều nhất là "thông báo sai người / không có" (10 / 30 ca,
`docs/nghien-cuu/thu-vai/ca/bai-hoc-2.md` H7). Bốn vai đều kể cùng một chuyện: biết có phát sinh qua tin, rồi quên.

**Nền xây** (ADR-0001):
- Xây trên phần đã có ở QLCV-2: phát sinh (130, 425, 465, 471, 476, 483, 493, 495, 507, 510, 511, 535), phân công phát sinh
  là việc của thẻ (245, 248, 265), nhắc và leo thang (410, 487), báo người chốt tiền (481).
- Luồng người dùng tham khảo QLCV1: tab "Phát sinh" của deal (`LeadMemberAssignmentsPanel`, đã dựng lại ở 245).
- Luật lấy từ docs/13: TT1 (một hàm, một nhật ký cùng giao dịch), TT2 (giữ lời đã hứa với khách), TT3 (dự án là xương sống),
  TT5 luật 3 (con số để trong cấu hình, không trong code), TT7 (AI chỉ đề xuất).

**Nguồn đã đọc:** `database/130, 245, 248, 265, 425, 465, 471, 481, 483, 487, 493, 495, 507, 535`; `frontend/src/pages/QuanLyPhatSinh.jsx`,
`components/module/khoi/KhoiHanhTrinh.jsx`, `KhoiPhanCong.jsx`, `KhoiLapDat.jsx`; `docs/nghien-cuu/thu-vai/` (tranh-luan, ca/bai-hoc,
ca/bai-hoc-2, vong-6); `docs/modules/chi-phi-ben-chiu.md`, `quyen-giua-cong-ty.md`.

**Ngoài phạm vi** (đã có đặc tả riêng, đang chờ anh):
- Phát sinh là doanh thu hay chi phí, bên gây ra / bên chịu, sổ phải trả giữa công ty: `docs/modules/chi-phi-ben-chiu.md`.
- Ai thấy gì khi xưởng, đội lắp ở công ty khác: `docs/modules/quyen-giua-cong-ty.md`.
- Hoàn cọc, sổ chi: `docs/modules/tai-chinh-ke-toan-v2.md`.

Tài liệu này chỉ lo **không ai quên, không ai mất thông tin**. Không đổi cách tính tiền, không đổi ai thấy tiền.

---

## 0. Kiểm kê: QLCV-2 đã có gì

### 0.1 Hai thứ cùng tên "phát sinh"

| | Phát sinh (`ban_ghi_phat_sinh`) | Việc phát sinh (`ban_ghi_viec` có `ps_nguon`, 245) |
|---|---|---|
| Là gì | Một dòng ghi trên một thẻ: có phí / không phí / giảm / sự cố / ảnh hưởng hạn | Một việc của thẻ: người làm, cùng làm, giám sát, hạn, trạng thái Chờ / Đang làm / Xong |
| Ai biết | Tin một lần (425, 471, 481, 493, 507) | Việc của tôi, Quản lý phát sinh, nhắc hạn (410) |
| Có người giữ | Không | Có |
| Có hạn, có nhắc | Không | Có |
| Nối với nhau | **Không** | **Không** |

Hai thứ này không trỏ tới nhau. Đây là gốc của chuyện quên.

### 0.2 Từng loại phát sinh hôm nay báo ai

| Loại | Báo ai (một tin) | Sau đó ai phải làm gì, hệ thống có theo không |
|---|---|---|
| Có phí, chờ khách (483) | — | Sale lấy ý khách: **không theo**. Khách đồng ý → hoá đơn → kế toán thu: **không theo** |
| Có phí (130) | Người chốt tiền khi có tiền (481) | Kế toán thu: theo qua công nợ, không ai giữ. Xưởng làm thêm: **không theo** |
| Giảm / đảo (425, 493) | Xưởng (tin không số tiền), người chốt tiền | Xưởng bỏ phần đã bớt: **không theo** |
| Ảnh hưởng hạn (425, 465) | Hộp gợi ý gia hạn ngay lúc ghi | Bấm "Bỏ qua" thì không ai nhắc lại |
| Sự cố (471, 507) | Theo mức: điều phối, Sale, xưởng | Đóng sự cố: có `dong_luc`. Xưởng tạo đơn làm lại: có danh sách `su_co_cho_xuong`, không hạn, không nhắc |

### 0.3 Lỗ thấy khi thử vai (nguồn: `thu-vai/`)

1. Phát sinh tăng hạng mục không lan xuống xưởng (bai-hoc-2 M8). Xưởng chỉ biết qua mô tả hoặc tin.
2. Khách bớt: xưởng nhận tin, nhưng không có việc "bỏ phần đã bớt"; đơn phát sinh SX đã tạo vẫn chạy (ca 13, 20).
3. Sự cố có phí trước 476 tự thành sự cố; sau 476 tách ra nhưng không ai giữ phần tiền của sự cố (ca 24, 26, 28).
4. Hộp gia hạn theo phát sinh bấm "Bỏ qua" là mất (ca 22).
5. Kế toán không nhận tin tiền vì chưa có vai Kế toán (vòng 6, chỗ chặn việc số 4 của kế toán); người chốt tiền mặc định là quản lý CRM (481).
6. Đội lắp báo sự cố cần xưởng; xưởng thấy trong danh sách nhưng không có hạn, không ai nhắc (vòng 6 L4).

### 0.4 Đối chiếu QLCV1 và QLCV-2: mỗi bên 5 đường

Đọc QLCV1 ở `origin/main` (commit `b6ff5708`, chỉ đọc) ngày 05/12/2026.

| QLCV1 | QLCV-2 | Ghi |
|---|---|---|
| 1. Việc phát sinh ở Không gian chung (form, `/task`, app; `crm_assignments` + `crm_tasks`). Hạn theo loại (cùng ngày / chốt trước giờ / N ngày làm việc); nhắc 9h–14h **chỉ người phụ trách loại** | 1. Việc phát sinh (245, 247, 248, 265): hộp Phân công, `/task`, Quản lý phát sinh. Hạn gợi ý `han_ngay` theo loại; quá hạn nhắc **người làm** rồi quản lý (410) | QLCV-2 nhắc đúng người hơn; QLCV1 có kiểu hạn "chốt trước giờ" |
| 1b. Kế toán ghi chi phí phát sinh vào `cost_entries` | Chưa có | Chờ `chi-phi-ben-chiu.md` |
| 2. Đơn phát sinh SX: dự án con **không có deal** | 3. Đơn phát sinh / đơn làm lại / đặt xưởng khác: thẻ SX con **nối deal gốc**, có hạng mục, ngày lắp riêng (491, 520, 531) | QLCV-2 gộp đường 2 và 3 của QLCV1 |
| 3. Deal "đơn hàng phát sinh": deal mới giá 0, Sale tự làm báo giá | 2. Phát sinh tiền / hạng mục trên thẻ: có phí → hoá đơn, chờ khách, giảm, đảo, ảnh hưởng hạn (130, 425, 465, 483, 493) | QLCV1 "có phí" chỉ là nhãn lọc |
| 4. Chuyển thẻ lắp đặt sang cột "Phát sinh" (`/Phát sinh`) | 5. Lùi cột / mở lại thẻ có lý do (486) | |
| 5. Sự cố / Quản lý lỗi (`project_incidents`), bảng riêng, không nối | 4. Sự cố công trình là một loại phát sinh, cần xưởng → đơn làm lại (471, 495, 507, 535) | QLCV-2 nối được |

**Chỗ cả hai còn đứt:** việc phát sinh (đường 1) không nối với phát sinh tiền / hạng mục, đơn SX, sự cố. Ghi phát sinh không tạo việc cho ai;
làm xong đơn phát sinh cũng không đóng việc nào. QLCV-2 thêm một chỗ: phát sinh tiền (đường 2) không trỏ tới đơn SX con (đường 3),
nên khách bớt thì hệ thống không biết đơn SX nào phải bỏ. Đặc tả này giải đúng các chỗ đứt đó.

**Học lại từ QLCV1:** kiểu hạn theo loại có "chốt trước giờ" (PS12); nguồn "lỗi nhân viên" kèm khối gây lỗi (đã có ở 245, nối vào phiếu, PS13).
**Không lặp lại:** 5 đường rời nhau; "có phí" chỉ là nhãn; nhắc người phụ trách loại thay vì người làm; việc thiếu loại thì mất hạn, mất nhắc.

### 0.5 Góc nhìn bốn vai (rút từ biên bản 6 vòng thử)

| Vai | Cần | Sợ / đang kêu |
|---|---|---|
| Sale (giữ khách) | Ghi nhanh; chờ khách đồng ý rồi mới ra tiền; biết ai đã nhận, ai chưa; sửa được phát sinh | Đã hứa khách mà xưởng không biết; khách bớt mà xưởng vẫn làm; phải gọi điện hỏi; ghi sai phải xoá ghi lại (tranh-luan K15) |
| Xưởng | Hạng mục rõ (kích thước, màu), ngày cần, cọc chưa; tin dừng khi khách bớt | Thay đổi tới muộn (bai-hoc-2 M8); không có chỗ ghi phát sinh nội bộ (thêm công, ván hỏng); bị ghi "do khách" khi trễ nội bộ |
| Đội lắp | Báo sự cố nhanh bằng điện thoại, có ảnh; biết hàng làm lại khi nào về, ngày lắp lần 2 | Phí cẩu, gửi xe, đền khách không rõ ai trả (bai-hoc-2 M4); lỗi xưởng tính cho đội |
| Kế toán | Đúng chứng từ, không trừ hai lần; tách "thu thêm" và "đền ra"; nhận tin tiền; chi phí phát sinh vào lãi gộp | Đền ra thành hoá đơn "chưa thu" (tranh-luan K14); gỡ cặp phát sinh phải nhờ Sale; hoá đơn phát sinh thuế = 0 |

**Chung:** biết có phát sinh qua một tin rồi không còn gì theo tới khi xong; chưa ai trả lời được "ai chịu tiền".

---

## 1. Tư tưởng hoá

**Mục tiêu:** mỗi phát sinh của dự án đi tới nơi: **ai phải làm phần của mình đều biết, có hạn, và hệ thống theo tới khi xong**.
Giữ lời với khách (TT2): ngày lắp, số tiền đã báo khách không đổi mà không ai hay.

**Phiếu ba chiều.** Mỗi phát sinh là một phiếu có ba chiều; chiều nào không có thì bỏ trống:

| Chiều | Trả lời câu | Ai giữ | Ở đâu hôm nay | Đặc tả này |
|---|---|---|---|---|
| **Ý khách** | Khách xin gì, đã đồng ý chưa, đã báo khách chưa | Sale | `cho_khach` (483), ghi "đã báo khách" | Thành ô Sale có hạn (PS2, PS4) |
| **Việc** | Ai phải làm gì, hạn bao giờ | Từng vai giữ ô của mình | Việc phát sinh (245) nhưng không nối | **Trọng tâm Đợt 1** (PS1–PS8) |
| **Tiền** | Ai trả, ai được trả: khách, xưởng, đội lắp, bên mình | Kế toán | Có phí / giảm → hoá đơn (130, 425, 493) | Chỉ thêm ô Kế toán. Bên chịu, chi phí nội bộ: **Đợt 3, chờ anh** (`chi-phi-ben-chiu.md`) |

**KPI** (tự tính từ sổ, không nhập tay):
1. **Phiếu đóng đủ đúng hạn:** tỉ lệ phát sinh mà mọi ô đóng trước hạn của ô.
2. **Chưa xem quá 24 giờ:** số ô người giữ chưa mở sau 24 giờ.
3. **Thời gian tới xưởng:** từ lúc ghi phát sinh có phần xưởng tới lúc xưởng có đơn phát sinh / đơn làm lại.

Nếu chỉ được chọn một: **KPI 1**, vì nó trả lời thẳng câu "có ai quên không".

**Ranh giới:**
- Không đổi cách tính tiền, không đổi ai thấy tiền (tiền vẫn qua `xem_nhay_cam`, 461, 481).
- Không thêm loại phát sinh mới, không đổi luật chặn đã có (480, 510, 511, 515).
- Không gửi tin cho khách. Việc "báo khách" vẫn do Sale làm và ghi lại (đã có).
- AI chỉ gợi ý ô nào cần tạo; người ghi phát sinh xác nhận (TT7).
- Ô của thẻ ở **công ty khác** với deal: Đợt 1 không tạo, giữ tin như hôm nay. Chờ anh chốt `quyen-giua-cong-ty.md`.

**Chủ dữ liệu:**
- Người ghi phát sinh: chính dòng phát sinh và việc chọn ô.
- Người giữ ô: trạng thái ô của mình (đã xem, xong, không cần làm có lý do).
- Hệ thống: tự đóng ô khi bước thật đã xảy ra.

**Quyết định cần người:** đóng ô "không cần làm"; dời hạn ô; huỷ cả phiếu khi khách đổi ý.

---

## 2. Công thức hoá (luật "nếu … thì …")

**Phiếu** = một dòng `ban_ghi_phat_sinh` (không bảng mới). **Ô** = một việc `ban_ghi_viec` nối với phiếu, nằm trên thẻ của vai đó.

| # | Luật | Nhãn | Hôm nay |
|---|---|---|---|
| PS1 | **Ghi phát sinh thì hỏi "đụng ai".** Hộp ghi phát sinh có thêm ba ô tích, máy tích sẵn theo loại (PS2), người ghi sửa được: *Kế toán thu* · *Xưởng làm / bỏ phần này* · *Đổi lịch lắp*. Mỗi ô tích tạo một việc | [đề xuất] | Không có |
| PS2 | **Tích sẵn theo loại.** Có phí → Kế toán. Có phí chờ khách → thêm ô Sale "Lấy ý khách". Giảm / đảo phát sinh đã có đơn SX → Xưởng. Ảnh hưởng hạn → ô Sale "Gia hạn theo phát sinh". Sự cố cần xưởng → Xưởng. Sự cố "ảnh hưởng ngày hoặc tiền" → ô Sale "Báo khách" | [đề xuất] | Một phần: tin theo loại (471, 493) |
| PS3 | **Mỗi ô có người giữ và hạn.** Người giữ = phụ trách thẻ của vai đó (deal → Sale; thẻ SX → phụ trách SX, chưa có thì quản lý Sản xuất 466; thẻ LĐ → phụ trách LĐ; kế toán = người chốt tiền 481). Hạn = `han_ngay` của loại phát sinh (245) nếu có, không thì số mặc định của vai (PS9) | [đề xuất] | Chỉ việc phát sinh tạo tay |
| PS4 | **Tự đóng khi bước thật xảy ra** (người không phải nhớ đóng): Sale "Lấy ý khách" đóng khi bấm *Khách đồng ý* (483) hoặc xoá phát sinh; Kế toán đóng khi hoá đơn của phát sinh thu đủ hoặc huỷ; Xưởng đóng khi tạo đơn phát sinh / đơn làm lại nối phiếu (491, 495), hoặc đơn SX của phần bị đảo đã huỷ; Lịch lắp đóng khi thẻ LĐ liên quan có ngày lấy hàng mới hoặc nghiệm thu; Sale "Gia hạn" đóng khi gia hạn theo phát sinh xong (465); Sale "Báo khách" đóng khi ghi "Đã báo khách" | [đề xuất] | Không có |
| PS5 | **Đóng tay phải có lý do.** Người giữ bấm "Không cần làm" → lý do ≥ 10 ký tự, nhật ký ghi, người ghi phát sinh được báo | [đề xuất], cùng kiểu 481 | Không có |
| PS6 | **"Đã xem".** Ô ghi lúc người giữ mở lần đầu. Chưa xem sau `gio_chua_xem` giờ → nhắc lại người giữ một lần; thêm `gio_chua_xem` giờ nữa → báo quản lý của người giữ (cùng cách 487) | [đề xuất] | Không có |
| PS7 | **Quá hạn** → báo người giữ và Sale của deal; quá `ngay_leo_thang` ngày → báo quản lý người giữ. Tin không số tiền | [đề xuất], cùng cách 410 | Chỉ việc thường |
| PS8 | **Khách đổi ý.** Xoá phát sinh, hoặc đảo phát sinh (493): mọi ô đang mở của phiếu tự đóng với lý do "phát sinh đã bị xoá / đảo"; người giữ được báo. Ô đã xong giữ nguyên | [đề xuất] | Không có |
| PS9 | **Số để trong cấu hình công ty**, không trong code (TT5 luật 3): hạn mặc định từng vai (ngày làm việc), `gio_chua_xem`, `ngay_leo_thang` | Số **[CHỜ ANH CHỐT]**, Q-PS1 | — |
| PS10 | **Thẻ ở công ty khác** với deal: không tạo ô (Đợt 1), giữ tin như hôm nay. Phiếu ghi "Xưởng / đội lắp ở công ty khác: chưa theo dõi" để Sale biết phải tự hỏi | [đề xuất] | — |
| PS11 | **Một luồng trao đổi gắn phiếu**: bình luận trên deal có gắn phiếu, ai giữ ô của phiếu đều thấy và được báo khi có trả lời | [đề xuất], Đợt 2 | Bình luận theo thẻ |
| PS12 | **Kiểu hạn theo loại phát sinh** (học QLCV1): *trong ngày* · *chốt trước giờ X* (ghi trước X thì hạn hôm nay, sau X thì ngày làm việc kế tiếp) · *N ngày làm việc*. Lưu trên loại phát sinh, cạnh `han_ngay` (245); không có thì dùng hạn mặc định của vai (PS9) | [đề xuất], Q-PS1 | Chỉ có `han_ngay` (số ngày) |
| PS13 | **Nguồn và khối gây lỗi trên phiếu**: phiếu mang nguồn *khách* / *lỗi nhân viên* và khối gây lỗi (crm / san_xuat / lap_dat), dùng lại ô của 245; các ô của phiếu chép theo để lọc, đếm. Chỉ để thống kê; **không** quyết ai chịu tiền (việc đó ở Đợt 3) | [đề xuất] | Có trên việc phát sinh (245), không có trên phát sinh |
| PS14 | **Khách bớt thì biết đơn SX nào phải bỏ**: đơn phát sinh SX tạo từ phiếu mang `phat_sinh_id` (mục 3.1). Đảo phiếu (493) → ô Xưởng "Bỏ phần đã bớt" ghi rõ đơn SX nối phiếu gốc | [đề xuất] | Không có liên kết |

**Ví dụ.** Khách thêm 2 tấm kính, 5.000.000 đ, chờ khách đồng ý.
Sale ghi phát sinh → máy tích sẵn Sale "Lấy ý khách", Kế toán, Xưởng → tạo 3 ô.
Sale bấm *Khách đồng ý* → ô Sale tự đóng, hoá đơn được lập.
Quản đốc chưa mở sau 24 giờ → nhắc lại. Quản đốc tạo đơn phát sinh nối phiếu → ô Xưởng tự đóng.
Kế toán ghi thu đủ → ô Kế toán tự đóng. Phiếu xong.
Tuần sau khách bớt kính → Sale đảo phát sinh → ô Xưởng mới "Bỏ phần đã bớt" mở cho quản đốc.

---

## 3. Số hoá (dữ liệu, quyền)

### 3.1 Dữ liệu cần thêm (không bảng mới)

| Chỗ | Thêm | Ghi chú |
|---|---|---|
| `ban_ghi_viec` | `phat_sinh_id` (nối phiếu), `ps_vai` (`sale_y_khach` \| `ke_toan` \| `xuong` \| `lich_lap` \| `sale_gia_han` \| `sale_bao_khach`), `xem_luc`, `da_nhac_xem`, `dong_ly_do` | Ô = việc. Dùng lại người làm, hạn, trạng thái, Việc của tôi, nhắc hạn có sẵn |
| `ban_ghi` (thẻ SX con) | `phat_sinh_id` khi đơn phát sinh / đơn làm lại tạo từ phiếu | Để PS4 đóng ô Xưởng, PS14 biết đơn nào phải bỏ |
| `ban_ghi_phat_sinh` | `ps_nguon`, `ps_khoi_loi` (cùng tập giá trị với 245) | PS13 |
| `module_phat_sinh_loai` | `kieu_han` (`trong_ngay` \| `chot_gio` \| `ngay_lam_viec`), `gio_chot` | PS12; `han_ngay` (245) giữ nguyên cho kiểu `ngay_lam_viec` |
| Cấu hình công ty | `ps_han_sale`, `ps_han_ke_toan`, `ps_han_xuong`, `ps_han_lich_lap` (ngày làm việc), `ps_gio_chua_xem`, `ps_ngay_leo_thang` | Cùng chỗ với ngưỡng tự nhắc của 410; quản trị hệ sinh thái sửa, có nhật ký |

Khoá ngoại ghép công ty như các bảng khác; `ban_ghi_viec` đã có RLS theo thẻ.

### 3.2 Ai được gì

| Việc | Ai | Ghi chú |
|---|---|---|
| Ghi phát sinh, chọn ô | Như hôm nay (quyền ghi phát sinh của thẻ) | Không nới |
| Xem ô và trạng thái phiếu | Ai xem được thẻ chứa ô | Ô của thẻ khác cùng công ty: thấy tóm tắt (vai, người giữ, trạng thái, hạn), **không** thấy tiền, không thấy nội dung việc |
| Bấm Đã xem, Xong, Không cần làm | Người giữ ô và người cùng làm | Như việc phát sinh 245 |
| Dời hạn ô | Người giữ (bắt lý do) hoặc người ghi phát sinh | Như việc thường |
| Đổi cấu hình số | Quản trị hệ sinh thái | Như ngưỡng 410 |

**SIẾT hay NỚI:** người cùng công ty thấy thêm **tóm tắt ô** trên thẻ khác của cùng dự án. Họ vốn đã thấy dự án ở trang Dự án,
nên đây là nới nhỏ. Không thêm quyền xem tiền. Cần test chéo công ty (PS10: công ty khác không thấy gì mới).

### 3.3 Hàm (đề xuất)

- `tao_o_phat_sinh(phiếu, danh_sach_vai)`: gọi trong `ghi_phat_sinh` và `ghi_phat_sinh_dao` **qua trigger sau khi thêm phát sinh**
  (không sửa thân `ghi_phat_sinh`, cùng cách 481). Tạo việc, đặt người giữ, hạn.
- Trigger tự đóng (PS4) trên: `chung_tu` (thu đủ / huỷ), `ban_ghi_phat_sinh` (`cho_khach` → false, xoá, `dao_id`), `ban_ghi` (thẻ SX con có `phat_sinh_id`; thẻ LĐ đổi `ngay_giao`, vào cột thắng), `ban_ghi_phat_sinh.gia_han_luc`, bảng "đã báo khách".
- `dong_o_phat_sinh(ô, lý do)`: đóng tay (PS5).
- `xem_o_phat_sinh(ô)`: ghi `xem_luc`.
- `nhac_phat_sinh()`: thợ chạy nền, cùng lượt `nhac_han_crm` (PS6, PS7).
- `phieu_phat_sinh(deal)`: đọc mọi phiếu của dự án kèm ô, theo quyền (cửa đọc danh sách, TT5 luật 2).

Không sửa 5 hàm chung, `gop_doi_tac`, `gui_thong_bao`.

---

## 4. Hiện thực hoá (màn hình, luồng)

| Chỗ | Thay đổi |
|---|---|
| Hộp ghi phát sinh (`KhoiHanhTrinh`) | Thêm dòng "Phát sinh này đụng ai": ba ô tích, máy tích sẵn theo PS2, kèm tên người sẽ giữ từng ô |
| Dòng phát sinh trên thẻ | Dải 4 ô nhỏ: vai · người giữ · trạng thái (Chưa xem / Đang làm / Xong / Không cần làm) · hạn |
| Trang Dự án, tab Điều khiển | Khối "Phát sinh đang mở": mỗi phiếu một dòng, ô nào đang chậm tô đỏ |
| Tổng quan dự án, "Cần xử lý hôm nay" | Thêm dòng ô quá hạn / chưa xem quá 24 giờ của dự án mình theo dõi |
| Quản lý phát sinh | Lọc "Ô của phiếu", cột Phiếu (mở phiếu gốc) |
| Việc của tôi, chuông | Ô hiện như việc thường, có nhãn "Phát sinh" và tên dự án |
| Thẻ SX, nút Đơn phát sinh / Tạo đơn làm lại | Chọn phiếu đang mở để nối (PS4) |

**Điểm dừng duyệt:** không thêm bước duyệt mới. Đóng tay phải có lý do (PS5).
**AI:** chỉ gợi ý ô cần tích khi đọc ghi chú phát sinh; người ghi xác nhận. Tắt AI thì máy vẫn tích theo PS2.
**Người dự phòng:** người giữ nghỉ việc hoặc rời công ty → ô sang quản lý của vai đó (cùng cách "Deal không người giữ", 487).

---

## 5. Báo cáo hoá

- Nhật ký mỗi lần tạo ô, xem, đóng (tự đóng ghi sự kiện gây đóng; đóng tay ghi lý do), dời hạn, nhắc, leo thang.
- KPI 1–3 tự tính, xem theo công ty, theo vai, theo người giữ, theo tháng.
- Cảnh báo lệch: phiếu có tiền mà không có ô Kế toán; phiếu "cần xưởng" mà không có ô Xưởng; ô mở trên thẻ đã kết thúc.
- Hỏng âm thầm bao lâu thì có người biết: tối đa `gio_chua_xem` × 2 giờ (PS6).

## 6. Sửa chữa hoá

- Mỗi lần người đóng tay "Không cần làm" hoặc sửa ô máy tích sẵn (PS1) đều ghi lại. Cuối tháng xem: loại phát sinh nào hay bị
  sửa ô → sửa bảng tích sẵn (PS2) trong cấu hình, không sửa code.
- Mỗi lần leo thang tới quản lý là một ngoại lệ, xem lại hằng tháng cùng KPI 2.

## 7. Kiểm chứng (xong khi)

- Test SQL (PGlite) đỏ trước, xanh sau cho từng luật PS1–PS8, PS10:
  - tạo đúng ô theo loại;
  - tự đóng khi khách đồng ý, thu đủ, tạo đơn phát sinh, gia hạn, báo khách;
  - đảo / xoá thì ô mở tự đóng;
  - nhắc chưa xem, leo thang quá hạn (tin không số tiền);
  - đóng tay bắt lý do;
  - công ty khác không thấy ô, không nhận tin mới;
  - hạn theo ba kiểu PS12 (gồm ghi đúng giờ chốt, qua ngày nghỉ);
  - đảo phiếu thì ô Xưởng chỉ đúng đơn SX nối phiếu gốc (PS14).
- Bấm thật bốn vai trên dev: ca "khách thêm kính → đồng ý → xưởng làm → thu tiền → khách bớt".
- KPI 1 tính ra số trên dữ liệu thử.

## 8. Dùng lại được gì

| Cần | Đã có |
|---|---|
| Ô có người giữ, hạn, trạng thái, Việc của tôi | Việc phát sinh 245, 248 |
| Nhắc hạn, leo thang | 410, 487, thợ chạy nền |
| Người chốt tiền | 481 `bao_nguoi_chot_tien` |
| Người giữ thẻ SX khi chưa giao | 466 `nguoi_quan_ly_module` |
| Đơn phát sinh, đơn làm lại | 491, 495, 520, 535 |
| Báo khách đã ghi | bảng "đã báo khách" của luồng dời ngày lắp |

## 9. Đề xuất chia đợt

| Đợt | Nội dung | Cần gì |
|---|---|---|
| 1 | Chiều **Việc** trong **một công ty**: PS1–PS8, PS12–PS14; dải ô trên dòng phát sinh; Việc của tôi; nhắc và leo thang. Không chạm tiền, không chạm quyền xem tiền | Anh duyệt đặc tả + số Q-PS1 |
| 2 | Khối "Phát sinh đang mở" ở Dự án; "Cần xử lý hôm nay"; luồng trao đổi gắn phiếu (PS11); KPI. **Sửa được phát sinh có lịch sử** thay vì xoá ghi lại (tranh-luan K15). **Báo sự cố trên điện thoại bắt ảnh** khi có hư hại | Sau Đợt 1 chạy thử một vòng bốn vai |
| 3 | Chiều **Tiền**: bên gây ra / bên chịu; tách "thu thêm" và "đền ra"; chi phí phát sinh nội bộ vào lãi gộp; thuế trên hoá đơn phát sinh. Ô cho thẻ ở công ty khác | Sau khi anh chốt `chi-phi-ben-chiu.md`, `quyen-giua-cong-ty.md`, `tai-chinh-ke-toan-v2.md` |

**Không làm** (cả ba đợt):
- Không bắt duyệt mọi phát sinh: chậm, Sale sẽ ghi ngoài hệ thống. Chỉ đóng tay mới cần lý do (PS5).
- Không cho xưởng, đội lắp ở công ty khác thấy tiền của khách.
- Không để "có phí" chỉ là nhãn lọc như QLCV1: có phí luôn ra chứng từ (đã có).
- Không thêm đường giải quyết thứ sáu: mọi thứ mới đi qua phiếu.
- Không để việc thiếu loại mất hạn, mất nhắc: ô luôn có hạn từ vai (PS9) khi loại không có hạn.

## 10. Cần anh Hùng chốt

| # | Câu hỏi | Đề xuất | Ảnh hưởng |
|---|---|---|---|
| Q-PS1 | Hạn mặc định từng ô, giờ "chưa xem", ngày leo thang, kiểu hạn theo loại | Sale lấy ý khách 2 ngày làm việc; Kế toán theo hạn hoá đơn hoặc đợt, không có thì 7 ngày; Xưởng 1 ngày; Lịch lắp 2 ngày; chưa xem 24 giờ; leo thang sau 2 ngày quá hạn. Sự cố công trình: kiểu "chốt trước 12 giờ" (số mẫu, anh điền) | PS3, PS6, PS7, PS9, PS12 |
| Q-PS2 | Kế toán là ai khi chưa có vai Kế toán? | Tạm dùng người chốt tiền (481: quản lý CRM của công ty bán) như hôm nay; khi có vai Kế toán thì chuyển | PS3. Liên quan phiếu trình mục D |
| Q-PS3 | Người cùng công ty thấy tóm tắt ô trên thẻ khác của cùng dự án (không tiền) | Cho thấy (mục 3.2) | NỚI nhỏ → test chéo công ty, Codex |
| Q-PS4 | Có cho người giữ ô đóng "Không cần làm" không, hay chỉ người ghi phát sinh? | Cho người giữ, bắt lý do, báo người ghi. **Đã chốt [pkmax-bit 18/12, "Theo đề xuất cả 7"]** | PS5 |
| Q-PS5 | Phát sinh của xưởng / đội lắp ở công ty khác: chờ đặc tả quyền giữa công ty, hay làm trước bản chỉ báo "đã xem / xong" không nội dung? | Chờ (Đợt 3) | PS10 |

Phần thuộc 5 loại phải trình anh: Q-PS1, Q-PS2 (tiền và người nhận tin tiền), Q-PS3 (người và quyền), Q-PS5 (dữ liệu giữa công ty).
