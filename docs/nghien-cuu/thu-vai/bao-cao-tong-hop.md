# Báo cáo tổng hợp: thử bốn vai trên giao diện QLCV-2

Ngày 03/12/2026 · nhánh `viec/pkmax-bit`, commit `8972969`. Báo cáo cho người dùng (pkmax-bit). Phiên viết báo cáo chỉ đọc và viết: không sửa mã, không migration, không chạm CSDL, không commit.
Chi tiết từng vai: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`. Tranh luận và phán quyết từng điểm: `tranh-luan.md` (mục 7 là vòng cuối).

**Tóm tắt một đoạn.** Bốn vai thử bằng đọc mã, PGlite, bấm thật trên dev và cố tình làm sai. Có **14 lỗ CHẶN**. Nặng nhất xoay quanh **tiền** (xoá cứng khoản thu, giảm tiền rồi thu dư, cổng giao hàng bị qua mặt ba đường) và **lộ dữ liệu giữa công ty** (mô tả deal, SĐT trong tiêu đề, giá lắp). Sửa sai thì phần lớn **im lặng**: xoá được nhưng mất dấu, hoặc kẹt không đường ra. **Lắp đặt – Vận chuyển chưa bấm thật lần nào** vì dev không có công ty nào bật phần này.

---

## 1. Quá trình

| Vòng | Việc | Ai làm |
|---|---|---|
| 0 | Mỗi vai đọc mã giao diện + chạy PGlite với người giả (182–183 migration, 0 lỗi); viết báo cáo đầu: Sale 16 lỗ, xưởng 19 lỗ, đội lắp 17 lỗ | ba phiên vai Sale, quản đốc xưởng, điều phối đội lắp |
| 1 | Gộp, kiểm lại trong mã, tranh luận ba vai, xếp mức, viết `tranh-luan.md` (5 CHẶN) | phiên này |
| Thêm vai | Vai **kế toán** thử bằng PGlite rồi bấm thật; thêm 17 lỗ tiền | phiên kế toán |
| Bấm thật | Người dùng đăng nhập sẵn tài khoản thử cho từng vai; các phiên bấm trên dev, một số bước gọi API (đúng API nút giao diện gọi) vì khung trình duyệt bị ẩn ngừng vẽ | các phiên vai |
| Sai lầm và tranh cãi | Mỗi vai cố tình làm sai, tìm đường sửa, nhắn tranh cãi sang vai khác, đối thoại qua lại | các phiên vai |
| Cuối | Kiểm lại từng khẳng định chính trong mã, cập nhật `tranh-luan.md` (mục 7), viết báo cáo này | phiên này |

**Tài khoản đã dùng trên dev** (`http://localhost:4002`, máy chủ người dùng chạy sẵn; chưa kiểm nó chạy đúng commit `8972969`):

| Vai | Tài khoản thử | Ghi chú |
|---|---|---|
| Sale | "Thử Sale" | Vai Nhân viên, phụ trách các deal thử |
| Quản đốc xưởng | "Thử Sản Xuất" | Quản đốc xưởng, không phải quản trị |
| Đội lắp | "Thử Lắp Đặt" | Vai Đội lắp đặt; hệ sinh thái không có công ty nào bật Lắp đặt – Vận chuyển nên **không dựng được chuỗi, không bấm được tình huống nào** |
| Kế toán | "Thử Kế Toán" | Vai **Nhân viên**, là người phụ trách deal thử nên có quyền tiền như Sale. Chưa có vai mẫu Kế toán |

Không có phiên nào dùng tài khoản quản trị để kết luận "ai thấy gì". Phiên tôi **không bấm, không chạy PGlite, không đăng nhập**: chỉ đọc báo cáo và mã.

**Thẻ / chứng từ thử đã tạo:** xem mục 5.

## 2. Phương thức và giới hạn

| Cách | Làm gì | Mạnh | Giới hạn |
|---|---|---|---|
| **Đọc mã** | Đọc SQL (hàm, migration) và giao diện (.jsx), trích tên file và hàm | Nhanh; thấy cả chỗ chưa chạy; chắc về logic máy chủ | Không thấy chữ, bố cục, số lần bấm, điện thoại; mã có thể không phải bản đang chạy trên dev |
| **PGlite với tài khoản giả** | Postgres tạm trong bộ nhớ, áp 183 migration, dựng 3–4 công ty, gọi hàm SQL bằng đúng người giả | Quyền **thật** của từng vai trong cơ sở dữ liệu; cô lập công ty; không chạm dev; ROLLBACK | Không có PostgREST, giao diện, Realtime; đồng thời hai người cần Postgres thật; số liệu là dữ liệu dựng |
| **Bấm thật trên dev** | Tài khoản thử, tạo lead → deal → thắng → bàn giao, ghi thu, phát sinh… | Thấy đúng chữ, số, lỗi, màn tràn, điện thoại 375 px | Ghi vào CSDL dev thật (có dữ liệu thử cần dọn); khung trình duyệt chậm / ngừng vẽ; không có công ty Lắp đặt; một số bước phải gọi API thay nút |
| **Gọi API của giao diện** (cùng token) | Thay cho nút khi khung ngừng vẽ | Quyền vẫn là quyền thật của tài khoản | Chữ và bố cục hộp thoại chưa nhìn bằng mắt |
| **Cố tình làm sai + tranh cãi giữa vai** | Mỗi vai làm sai (thu nhầm, xoá nhầm, bàn giao nhầm…) rồi tìm đường sửa; nhắn điểm giằng co sang vai khác | Lộ ra chỗ sửa sai kẹt, mất dấu, lệch số, và các thoả thuận giữa vai | Là người đóng vai, không phải người dùng thật; thoả thuận chỉ là **[đề xuất]**, không phải luật |

Giới hạn chung:
- **Chưa kiểm chứng:** toàn bộ phần Lắp đặt – Vận chuyển trên giao diện (cổng giao hàng, ghi đè cổng, bảng điều phối, lịch lắp, nghiệm thu); thẻ ở **công ty khác** trên giao diện (cả hai thẻ từ deal đều cùng công ty); đồng thời hai người; mạng chậm; Sale từ chối đề nghị dời ngày lắp.
- Tài khoản kế toán là người phụ trách deal: **chưa bấm** góc nhìn "kế toán xem deal của người khác".
- Báo cáo này không chạy lại PGlite; dòng ghi "PGlite" là từ báo cáo các vai. Tôi đọc lại mã cho các điểm chính (xem cột "Cách xác nhận" ở mục 3).

## 3. Kết quả

**Định nghĩa mức.** CHẶN = lộ tiền / dữ liệu khách, hỏng dữ liệu, vòng quyền, hoặc chặn hẳn một chức năng tiền. NÊN SỬA = gây sai việc hoặc lệch số nhưng có đường qua. GHI CHÚ = chữ, tiện, hiếm.

**Cách xác nhận:** BẤM = bấm trên giao diện dev · API = gọi API giao diện · PGlite = báo cáo vai chạy · MÃ = tôi đọc lại mã.
**Chưa có lỗ nào về Lắp đặt – Vận chuyển được xác nhận bằng bấm thật.**

### 3.1 CHẶN (14)

| ID (trong `tranh-luan.md`) | Lỗ | Cách xác nhận | Mã nơi sai |
|---|---|---|---|
| C1 | Kéo thẻ Lắp đặt **nhảy qua** cột có cổng giao hàng: cổng chỉ kiểm cột **đích**, thẻ kết thúc dù chưa thu cọc | MÃ + PGlite. **Chưa bấm** | `269_gop_ham_048.sql` `chuyen_buoc` (`d.cong_giao_hang`) |
| C2 / K17 | **Ghi đè cổng** xuyên công ty (chỉ cần lý do ≥ 10 ký tự); Sale, kế toán, quản trị đều 0 tin; kế toán không mở được thẻ Lắp đặt | MÃ + PGlite (ba phiên). **Chưa bấm** | `275_quyen_erp.sql` `ghi_de_cong_giao` (không `gui_thong_bao`) |
| C3 | Thẻ Sản xuất ở xưởng công ty khác **chép nguyên mô tả deal** (tiền cọc, ghi chú nội bộ) | MÃ + PGlite + **BẤM / API** (cùng công ty; mô tả đọc được trên thẻ #4, #5) | `293_thanh_vien_du_an_sx.sql` `tao_the_san_xuat` |
| C4 | Tiêu đề deal (có SĐT, do **mẫu tên deal tự ghép**) chép sang thẻ Sản xuất, rồi Lắp đặt; `Kanban.jsx` dựng link gọi, né nhật ký "Xem SĐT" | MÃ + **BẤM / API** (thẻ ở công ty xưởng khác mang SĐT) | `293`, `298_lap_dat_dot_0.sql`, `Kanban.jsx` dòng 65–96 |
| C5 | Sale kéo ngày lắp **sớm hơn ngày xưởng xong**: xem trước không đỏ, lưu được; xưởng có thể không nhận tin | MÃ + PGlite + **BẤM / API** (deal #279: lắp 17/12 → 10/12) | `416_doi_ngay_lap_ly_do.sql` `dat_ngay_lap` |
| K1 | **Cổng mở khi đợt thanh toán không có hạn** (kể cả đợt tạo từ Excel báo giá) | MÃ + PGlite. Chưa bấm cổng | `262` `thieu_thanh_toan` (`han <= v_hom`); `lib/dotCoc.js` dòng 14 |
| K2 | **Giảm tiền rồi thu đủ hoá đơn gốc**: khách trả dư, tab Tiền −10 tr, Công nợ báo còn nợ 10 tr (ngược dấu) | MÃ + PGlite + **BẤM** | `086_chung_tu_ban_hang.sql` `ghi_khoan_thu` dòng 250 (kiểm theo một hoá đơn) |
| K3 | **Xoá cứng khoản thu**; nhật ký chỉ ghi `{hoa_don}`, mất số tiền, ngày, hình thức; Sale vai nhân viên có quyền xoá | MÃ + PGlite. Chưa bấm xoá | `086` `xoa_khoan_thu` |
| K4 | **Lịch thanh toán** sửa không nhật ký, không kiểm tổng đợt với tổng hoá đơn; đợt hạn đã qua lưu không cảnh báo | MÃ + PGlite + **BẤM** (đợt hạn 02/12 lưu được, không "quá hạn") | `086` `luu_dot_tt` |
| K5 | Ô số tiền **phát sinh có phí / giảm tiền** không nhận số tròn nghìn | **BẤM** (hai vai) + MÃ | `frontend/.../khoi/KhoiHanhTrinh.jsx` dòng 137 |
| K6 | **Đổi đơn vị lắp** mang giá của bên cũ sang bên mới (Lắp B thấy giá Lắp A); hoá đơn của Lắp A mắc lại | MÃ + PGlite (đội lắp tự chạy lại). **Chưa bấm** | `402_sale_dieu_khien_lap_dat.sql` `doi_don_vi_lap` |
| K7 | **Deal huỷ sau bàn giao chỉ có đường xoá thẻ**; thẻ Sản xuất mồ côi, vẫn mua vật tư; tin dừng chỉ tới `phu_trach_id`, thẻ không có phụ trách thì không ai biết | **BẤM / API** + MÃ | `298` dòng 258–270; `264_thu_mua_kho.sql` `tao_yeu_cau_vat_tu` |
| K8 | **Sự cố xưởng bị ghi "bên gây trễ = Khách"**, không đổi được; trang Hạn đếm sai bên | **BẤM** + MÃ | `HopGiaHanPhatSinh.jsx` dòng 27 |
| K12 | **Một lần bấm "Đã ký hợp đồng"** thắng deal khi chưa báo giá, chưa cọc | **BẤM** (Sale). Chưa đọc lại mã | thanh tiến trình deal (`DuAnChiTiet` / `chuyen_buoc`) |

(C2 và K17 là cùng một lỗ nên chỉ đếm một lần: 14 = C1–C5, K1–K8, K12.)

### 3.2 NÊN SỬA (tóm tắt, xem `tranh-luan.md` 1 và 7.1)

- **Thông báo thiếu:** gia hạn thẻ qua ngày lắp không báo Sale (N2); sự cố công trình không báo ai (N3); đổi ngày lấy hàng không báo người trong đội (N5); chuông quản đốc trống (K20).
- **Tiền / sổ:** ba số "đã thu" của đợt (K10); phát sinh lệch hoá đơn (K16); phát sinh trên xưởng / lắp thành hoá đơn bán không khách (K14); kế toán không có chỗ tra dấu vết (K9); thu nhầm deal, ghi trùng, ô điền sẵn số còn nợ (K18); Công nợ / Tổng quan thiếu deal chưa bàn giao.
- **Thẻ và lệnh:** thẻ Sản xuất nhận Sale làm phụ trách (K13, **hai vai tính CHẶN**); hạn cột chép hạn deal (K19); ngày lùi rơi Chủ nhật; thẻ xoá nhầm Sale không khôi phục được (K11); phát sinh không sửa được, xoá làm hạn không quay lại (K15).
- **Giao diện:** Sale thấy trang Hạn thiếu ngày lắp (N7); ngày lấy hàng lưu ngay (N6); duyệt đề nghị chỉ ở chuông chung (N14); `window.prompt`; điện thoại (kéo thả không chạy cảm ứng, nút ẩn, ô tích 16 px, chuông tràn); bên gây trễ mặc định Khách (N15); bàn giao Lắp đặt báo lỗi sai người đọc.

### 3.3 GHI CHÚ (tóm tắt)

Hai tên cho một ngày; lịch lắp cắt 200 thẻ; `ChiTietBanGhi.jsx` 802 dòng (vượt 400); số tiền báo lỗi dấu phẩy kiểu Anh; ô "Đã chốt tháng này" tính cả deal thử; chữ "module", "Lead / Deal" trong màn xưởng; Sale nghỉ phép không ai thay; chữ "Hoá đơn" dễ nhầm với hoá đơn thuế (tờ in đã ghi "chứng từ nội bộ").

### 3.4 Khả năng sửa sai của hệ thống

**Sửa được, còn dấu vết:**
- Bàn giao nhầm xưởng khi xưởng **chưa** tiếp nhận (Thao tác → Kế hoạch SX → "Đổi xưởng / loại", bắt lý do). *Còn lệch:* đề nghị đổi hạn đã gửi vẫn "chờ" và nay nằm ở xưởng mới; lịch sử deal Sale xem được **không ghi** việc đổi xưởng.
- Ngày lắp về quá khứ: chặn đúng (còn lỗi phụ: sau Huỷ ô vẫn hiện ngày sai đến khi tải lại).
- Phát sinh nhập nhầm: xoá rồi ghi lại (hoá đơn chuyển "huỷ", **số hoá đơn nhảy**, không ghi lý do huỷ).
- Nhảy cóc cột: lùi được (hỏi, **không hỏi lý do**), lịch sử có cả hai dòng.
- Kéo nhầm ngày lấy hàng rồi kéo lại: được, nhưng **hai tin tới đội, Sale, xưởng trong vài giây, không lý do** (PGlite).

**Kẹt, không có đường ra cho người đúng vai:**
- Bàn giao xưởng sai khi xưởng **đã** tiếp nhận: nút "Đổi xưởng" biến mất, không giải thích; không biết nhờ ai.
- Đổi đơn vị lắp khi đội đã tiếp nhận: Sale và điều phối đều bị chặn; không có "Trả lệnh" (PGlite; dev không thử được).
- Sale xoá lead / deal nhầm: không khôi phục được; chỉ quản trị.
- Bên gây trễ ghi sai: không có đường đổi, trang Hạn đếm sai vĩnh viễn.
- Ghi đè cổng giao hàng: không có "huỷ ghi đè", hàng có thể đã đi.
- Hoá đơn phát sinh của đơn vị cũ sau khi đổi: đơn vị cũ không mở được thẻ để thu hay huỷ.

**Mất dấu vết:**
- Xoá khoản thu: chỉ còn "ai xoá", không biết bao nhiêu tiền (PGlite + mã).
- Xoá sự cố của đội lắp (không bắt lý do, mất nội dung); xoá phát sinh (hạn đã gia hạn không quay lại, việc xoá không vào lịch sử thẻ).
- Bỏ tích việc đã xong, tích checklist: không vào lịch sử thẻ.
- Nghiệm thu rồi kéo về: không còn dấu "đã nghiệm thu".
- Sửa lịch thanh toán: không nhật ký.

**Lệch số giữa các màn:**
- Giảm rồi thu đủ: tab Tiền −10 tr, Công nợ +10 tr, đợt "20 / 0 / 0" dù đã thu 100 tr.
- Tab Tiền "Cọc 20 tr" dù thu 30 tr; Tổng quan và cổng coi đã đủ.
- Hoá đơn phát sinh sửa 1 → 10 tr, sổ phát sinh vẫn 1 tr.
- Sale kéo ngày lắp sớm: hạn cột 16/12 > ngày lắp 10/12 > hoàn thiện 08/12.
- Đổi xưởng: chi phí dự án vẫn tính, hoá đơn đứng tên xưởng cũ; lãi gộp không đổi.
- Lãi gộp "tạm tính" 105,5 tr trên doanh thu 110 tr khi thiếu giá đặt xưởng (quản trị thấy).
- Tab Điều khiển không có lần dời ngày lắp, không có dòng tiền; trang Hạn có.

## 4. Chức năng cần thay đổi

Mọi thoả thuận giữa các vai ghi **[đề xuất]**, **không phải luật đã duyệt**. "TRÌNH ANH HÙNG" = nới / siết quyền xem dữ liệu giữa công ty, tiền, hoặc cách ghi sổ (CLAUDE.md 2.5, 2.7, 2.8). Migration mới theo dải số `docs/15-chia-vung.md`; hàm `chuyen_buoc` thuộc 5 hàm cần pkmax-bit xác nhận và chạy chung PR #22 (2.3).

| # | Chức năng | Thay đổi đề xuất nhỏ nhất | Sửa | Nhóm |
|---|---|---|---|---|
| 1 | Cổng giao hàng (`chuyen_buoc`, `thieu_thanh_toan`) | Kiểm cổng cho mọi cột trong khoảng từ cột hiện tại tới cột đích; đợt không hạn tính theo ngày giao đã hẹn; so hạn với `max(hôm nay, ngày giao)` | MG | **Làm được ngay** phần chỉ siết (C1, N1); phần "đợt không hạn" tính theo ngày giao: **TRÌNH** (luật tiền) |
| 2 | Ghi đè cổng | Báo Sale + kế toán bên bán mỗi lần ghi đè, ghi dòng vào dòng thời gian deal | MG | **Làm được ngay** |
| 3 | Quyền mở cổng [đề xuất] | Điều phối chỉ xin mở; bên bán duyệt; hạn duyệt 2 giờ trước giờ lấy hàng, hết hạn thì xe không chạy; nhãn "chưa qua cổng" từ hôm trước | MG+GD | **TRÌNH** (chưa thống nhất ai duyệt: Sale / kế toán / ai trước) |
| 4 | Khoản thu | Nhật ký giữ đủ số, ngày, hình thức, đợt; Sale không xoá, kế toán **đảo bút** có lý do [đề xuất]; nhãn "chờ kế toán xác nhận" [đề xuất] | MG+GD | Nhật ký đủ dòng: **làm được ngay**. Đảo bút, xác nhận, cổng tiền mặt: **TRÌNH** (cách ghi sổ) |
| 5 | Lịch thanh toán | Nhật ký trước / sau; cảnh báo tổng đợt ≠ tổng hoá đơn; hạn đã qua tô đỏ; đợt đã tới hạn muốn đổi cần chốt + lý do | MG+GD | Nhật ký + cảnh báo: **làm được ngay**. Ai sửa đợt tới hạn: **TRÌNH** |
| 6 | Hoá đơn giảm (âm) | Thu không vượt tổng hoá đơn của deal; Công nợ cộng cả hoá đơn âm; phương án (b) hoá đơn "Điều chỉnh" trỏ hoá đơn gốc [đề xuất] | MG | Phần siết: **làm được ngay**. Phương án (b): **TRÌNH** |
| 7 | Phát sinh trên thẻ xưởng / lắp | Chi phí nội bộ + ô "bên gây ra / bên chịu" (khách / xưởng / đội lắp / bên bán-Sale đo sai); chỉ "khách" vào công nợ; không sinh hoá đơn bán [đề xuất] | MG+GD | **TRÌNH** (cách ghi sổ, ai thấy số giữa công ty) |
| 8 | Ô số tiền phát sinh | Bỏ `step` hoặc `min=0`; báo lỗi tiếng Việt | GD | **Làm được ngay** (K5) |
| 9 | Gia hạn theo phát sinh | Bên gây trễ theo "bên gây ra", không mặc định Khách; chốt một lần gia hạn cho một phát sinh | GD (+MG nhỏ) | **Làm được ngay** (K8, N15) |
| 10 | Thẻ Sản xuất ở công ty khác | Không chép `mo_ta` deal; thêm ô "Ghi chú cho xưởng" [đề xuất] | MG+GD | **TRÌNH** (đổi nội dung xưởng thấy) |
| 11 | Tiêu đề thẻ Sản xuất / Lắp đặt | Tự sinh "Phân loại + tên viết tắt khách"; giao diện không dựng link gọi từ SĐT trong tiêu đề ở thẻ công ty khác; mẫu tên deal bỏ SĐT [đề xuất] | MG+GD | **TRÌNH** (siết hiển thị giữa công ty) |
| 12 | Đổi xưởng / đổi đơn vị lắp | Không đổi tại chỗ: kết thúc thẻ cũ, lập thẻ mới giá trống; chặn khi còn phát sinh có phí chưa huỷ; báo kế toán [đề xuất]. Tối thiểu: xoá giá trị thẻ khi đổi | MG | **TRÌNH** (giá lộ sang công ty khác; ghi sổ). Xưởng tự sửa bàn giao nhầm (4 điều kiện): **TRÌNH** vì ngược "PM là Sale" |
| 13 | Huỷ deal sau bàn giao | Thêm đường "Huỷ deal"; xoá / huỷ thì khoá thẻ con, báo quản lý khi thẻ chưa có phụ trách, đánh dấu yêu cầu mua chưa mua "tạm dừng", báo thu mua | MG+GD | Thẻ cùng công ty: **làm được ngay**. Động tới thẻ công ty khác: **TRÌNH** |
| 14 | Ngày lắp so với ngày xưởng xong | Xem trước đỏ; kéo sớm hơn ngày xong thì thành đề nghị cho xưởng duyệt | MG+GD | Cảnh báo đỏ: **làm được ngay**. Đề nghị bắt buộc: **TRÌNH** |
| 15 | Ngày lấy hàng | Gom vào "Lưu"; bắt lý do khi đã hẹn; báo người trong đội; gộp tin; trong 1 ngày trước ngày lấy là đề nghị [đề xuất] | MG+GD | Lưu / báo: **làm được ngay**. Đề nghị: **TRÌNH** |
| 16 | Xưởng gia hạn qua ngày lắp | Báo Sale ngay; bắt thành đề nghị dời ngày lắp | MG | Báo Sale: **làm được ngay**. Bắt buộc đề nghị: **TRÌNH** |
| 17 | Sự cố công trình | Báo điều phối (luôn) và Sale (khi ảnh hưởng ngày / tiền); thiếu hàng báo Sale + xưởng; **không xoá, chỉ đóng** kèm cách xử lý [đề xuất] | MG+GD | **Làm được ngay** |
| 18 | Biên bản giao nhận lúc bốc xe [đề xuất] | Màn chung xưởng + đội: tick hạng mục + ảnh, ký nhận; hạn ghi thiếu 2 giờ; nút "Tạo đơn làm lại" | MG+GD | **TRÌNH** (gán trách nhiệm hàng giữa hai công ty) |
| 19 | Phụ trách thẻ Sản xuất | Theo người mặc định của cột đầu; chưa có thì báo quản đốc | MG | **Làm được ngay** (K13) |
| 20 | Hạn thẻ Sản xuất | Hạn cột = ngày hoàn thiện, đổi theo khi dời ngày lắp; lịch lùi bỏ ngày nghỉ | MG | **Làm được ngay** |
| 21 | Trang Hạn / Dự án cho Sale và xưởng | Thêm dòng ngày lắp, lấy hàng, hoàn thiện (chỉ ngày + tên); menu xưởng dẫn về Sản xuất | MG+GD | **TRÌNH** (Sale thấy ngày thẻ công ty khác; xưởng thấy tên dự án) |
| 22 | Sổ tiền của deal cho kế toán | Một màn đọc dấu vết tiền: thu, hoá đơn, đợt, ghi đè cổng, đổi đơn vị | MG+GD | **TRÌNH** (ai đọc dấu vết tiền) |
| 23 | Thắng deal bằng một lần bấm | Hỏi lại, liệt kê việc bắt buộc chưa xong | GD (+MG ở `chuyen_buoc`) | **Làm được ngay** (qua cổng 2.3 nếu sửa hàm) |
| 24 | Thùng rác của Sale | Sale xem và khôi phục thẻ mình xoá trong N ngày | MG+GD | **TRÌNH** (quyền khôi phục) |
| 25 | Chỗ ghi tranh cãi chung | Một chỗ hai bên cùng thấy; "bên bị ghi tên được báo và trả lời" [đề xuất] | MG+GD | **TRÌNH** |
| 26 | Tên dự án / tên viết tắt trong chuông của xưởng, đội lắp | "Phân loại + tên viết tắt khách", không SĐT, không tiền | MG+GD | **TRÌNH** |
| 27 | Hạn chốt của khách có hiện cho xưởng | Mặc định không hiện | — | **TRÌNH** |
| 28 | Giao diện thuần | `window.prompt` → hộp thoại; chữ theo vai; chuông / hộp duyệt; điện thoại (nút "Chuyển sang…", ô tích 44 px, ô nhập ảnh có `capture`, bảng điều phối dạng danh sách) | GD | **Làm được ngay** |
| 29 | Lãi gộp khi thiếu giá đặt xưởng | Ẩn số "tạm tính", ghi "Chưa có giá đặt xưởng" | GD | **Làm được ngay**; hiện hay ẩn là việc của anh nếu muốn khác: **TRÌNH** |

**Còn lại cần anh Hùng quyết (không có hàng riêng):** Sale tự giảm tiền có cần duyệt không (2.8); Sale nghỉ phép ai thay; chữ "Hoá đơn" có đổi không; cọc theo đơn hàng hay hoá đơn nội bộ.

## 5. Thẻ / chứng từ `[THỬ-…]` đã tạo trên dev để dọn

Dev là CSDL thử (CLAUDE.md mục 4: dữ liệu test thêm, xoá thoải mái). Mã uuid và chi tiết nằm ở mục dữ liệu của từng báo cáo (`sale.md` mục 4, `xuong.md` mục 5, `ke-toan.md` mục 6.3). **Chưa ai dọn.**
Thẻ nằm ở công ty khác (xưởng khác) có thể cần quản trị hệ sinh thái mới dọn được.

| Vai | Loại | Tên / số | Ghi chú dọn |
|---|---|---|---|
| Sale | Thẻ CRM | #277 `[THỬ-SALE] Chị Thử A…` | Đã thắng, nhiều phát sinh |
| Sale | Khách | `[THỬ-SALE] Chị Thử A`; `[THỬ-SALE] Chị Thử A (nhập lại)` | Hai hồ sơ cùng SĐT thử |
| Sale | Thẻ Sản xuất | #1 ở công ty xưởng khác (đổi xưởng 1 → 2) | Quản trị công ty đó dọn |
| Sale | Hạn chốt khách, đề nghị đổi hạn (đang chờ), lần dời ngày lắp | trên #277 và SX #1 | Dọn cùng thẻ |
| Sale | Phát sinh | HD-00005 (huỷ), HD-00006 (chưa thu), HD-00007 (giảm, "đã thu") | Dọn cùng #277 |
| Sale | Lead trùng SĐT | đang trong **Thùng rác** | Chỉ quản trị khôi phục / xoá hẳn |
| Sale | Sổ quyết định – rủi ro | một dòng trên #279 | Dọn cùng #279 |
| Sale / xưởng | Thẻ CRM #279, #280 (`[THỬ-XUONG] Khách A / B`) và khách A, B | #280 **đã xoá** (trong Thùng rác) | Sale dọn; ghi chú có câu tiền cọc giả |
| Xưởng | Thẻ Sản xuất | #2 (tự tạo; yêu cầu vật tư MDF × 3 "Chờ mua"; việc đã bỏ tích; hạn xếp CN 13/12), #3 (đơn làm lại), #4 (từ #279; có bình luận tranh cãi), #5 (từ #280, mồ côi; yêu cầu kính × 4 "Chờ mua") | Yêu cầu mua đã báo người mua hàng: dọn kèm |
| Xưởng | Không đụng | thẻ "ZZTEST chứng từ bán hàng" có sẵn | Không phải của phiên thử |
| Kế toán | Thẻ CRM | #278 `[THỬ-KETOAN] Khách thử…` + khách | Đã thành Deal |
| Kế toán | Chứng từ | BG-00003 v1, DH-00002, HD-00002 (đã thu đủ 3 khoản: 20 tr + 10 tr + 70 tr), HD-00003 (phát sinh +10 tr, chưa thu), một hoá đơn điều chỉnh −20 tr; 3 đợt thanh toán; dòng hàng `[THỬ-KETOAN] Tủ bếp` | **Xoá khoản thu là xoá cứng**: xoá cả thẻ #278 một lượt |
| Đội lắp | Không có | — | Không tạo gì (không có công ty Lắp đặt) |

Thông báo đã sinh ra (tin "Lệnh sản xuất mới", đổi ngày lắp, đề nghị dời ngày lắp, tạm dừng lệnh…) nằm trong chuông của tài khoản thử; không gửi Zalo / Facebook cho khách.

---

**Giới hạn cuối.** Lắp đặt – Vận chuyển và thẻ ở công ty khác chưa bấm thật; phần "bấm thật" là trên dev, không phải production; thoả thuận giữa vai là **[đề xuất]**; mọi mục TRÌNH ANH HÙNG chưa có lời duyệt. Không sửa mã, không migration, không commit.
