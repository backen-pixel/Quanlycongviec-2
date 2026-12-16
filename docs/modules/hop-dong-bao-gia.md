# Hợp đồng, báo giá và giá: đặc tả nháp (Đợt 2–3)

Lập 04/12/2026, nhánh `viec/pkmax-bit` commit `f9d056d`. **Trạng thái: [đề xuất], bản nháp. Chưa ai duyệt.**
Theo CLAUDE.md 2.1 và docs/13 TT5: thay đổi lớn phải có đặc tả 6 mục, anh Hùng duyệt rồi mới viết code. Tài liệu này không có code, không có migration.

**Phạm vi** (mã theo `docs/nghien-cuu/thu-vai/chuc-nang/danh-muc.md`):
- **C-08**: bản hiệu lực, phụ lục, phương án báo giá.
- **C-09**: hạng mục thẻ Sản xuất theo bản hiệu lực (phần còn lại sau bản 490).
- **C-18**: người duyệt giá: giữ giá báo giá hết hạn, chiết khấu khi ký lại, giảm tiền, ngưỡng Sale tự quyết.
- **Đổi hợp đồng liên tục**: đợt thanh toán đi theo phụ lục; giá trị deal theo bản hiệu lực.

**Ca giải:** 11, 12, 13, 17, 29, 30 (`docs/nghien-cuu/thu-vai/ca/`).

**Cổng:** phần này đụng **tiền**, **giá cho khách thật** và **dữ liệu đi sang xưởng công ty khác**.
Mọi PR cần soát phiên mới 0 CHẶN **và Codex 0 CHẶN** (CLAUDE.md 2.5); PR nào đổi thứ xưởng thấy phải kèm **test chéo công ty** (thiếu = CHẶN).
Con số (5%, ngưỡng, hạn duyệt) là **luật tiền anh phát hành**, để trong bảng luật có phiên bản (Móng K8), không viết vào code (TT5 luật 3).

**Nền xây** (ADR-0001): xây trên chuỗi chứng từ đã có (086, 191, 254), không làm lại. Không làm hợp đồng pháp lý, không ký số, không phát hành hoá đơn điện tử.

**Ranh giới với các đặc tả khác đang soạn cùng lúc:**
- **Tiền – kế toán** (phiên khác): khoản thu hai trạng thái, đảo bút, **chuyển khoản thu sang hoá đơn khác (C-05)**, **hoá đơn "Điều chỉnh" trỏ hoá đơn gốc (C-07)**. Ở đây chỉ **gọi** hai thứ đó, không đặc tả lại.
- **Chi phí – bên chịu** (phiên khác): ô "bên chịu" (C-17), phần xưởng đã làm khi bớt (C-15). Ở đây chỉ **đòi** có bên chịu trước khi trình duyệt bồi thường.
- **Quyền giữa công ty** (phiên khác): Sale xem thẻ xưởng (C-33), ghi chú cho xưởng (C-32). Ở đây chỉ quy định **hạng mục** đi xuống xưởng.

**Nguồn đã đọc:** `database/` 085, 086, 130, 191, 254, 260; đầu và thân liên quan của 488, 489 (worktree `not-crm`), 490 (worktree `not-sx`); ghi chú phiên `not-crm`, `not-sx`, `not-tien`;
`backend/src/routes/chungTu.js`; `frontend/src/components/module/khoi/KhoiChungTu.jsx`, `frontend/src/lib/dotCoc.js`; docs/13 TT2, TT5; docs/14 K8; danh mục C-08, C-09, C-18; phiếu trình 2.6, 4.1, 3.7, 1.5.
Tôi **chưa chạy test**, chưa bấm trên dev.

---

## 0. Hiện trạng: đã có, đang làm, chưa có

### 0.1 Đã có trên `viec/pkmax-bit` (không đặc tả lại)

| Thứ | Ở đâu | Ghi chú |
|---|---|---|
| Ba loại chứng từ báo giá → đơn hàng → hoá đơn, nối bằng `goc_id` | `chung_tu` (086) | Trạng thái báo giá `nhap / da_gui / chap_nhan / tu_choi`; đơn `moi / dang_lam / hoan_thanh / huy`; hoá đơn `chua_thu / thu_mot_phan / da_thu / huy` |
| Phiên bản báo giá | `tao_chung_tu` (191): báo giá mới của cùng thẻ lấy lại số cũ, `phien_ban + 1`; mã "BG-00014 v3" | Phiên bản **nối tiếp**, không có tên, không có "phương án" |
| Báo giá không sửa trực tiếp | `sua_chung_tu` (254) báo lỗi với mọi báo giá, kể cả nháp | Đúng TT2 luật 2 cho bản **đã gửi**; với bản **nháp** thì chặn thừa (ca 12 phải ghi đè dòng hàng thẻ) |
| Chuyển chứng từ | `chuyen_chung_tu` (191): đặt `chap_nhan` cho báo giá vừa chuyển, **không đụng bản khác** | Gốc của lỗi "hai bản cùng chấp nhận" (ca 11, 12) |
| Đơn đã có hoá đơn thì không sửa dòng | `sua_chung_tu` (254) | Ca 11: đơn v1 kẹt mãi 70 tr |
| Hoá đơn sửa đè được, có nhật ký trước / sau | `sua_chung_tu` (254) | Ca 29: hợp đồng lần 1, lần 2 mất, chỉ còn nhật ký |
| Chiết khấu từng dòng (%) và chiết khấu tổng (tiền / %) | `chung_tu_dong.chiet_khau` (086), `chung_tu.chiet_khau_kieu / chiet_khau` (191) | **Không kiểm ngưỡng 5%**, không người duyệt |
| Nhãn "HẾT HẠN" | `bao_gia_het_han` (191) | Chỉ nhãn |
| Đợt thanh toán theo **deal**, không theo chứng từ | `ban_ghi_dot_tt` (086): `ten, so_tien, han` | Không có cột %; không gắn bản nào |
| Cảnh báo tổng đợt ≠ hoá đơn | `lechTongDot` (`frontend/src/lib/dotCoc.js`), dùng ở `KhoiChungTu.jsx:377` | Ca 29 báo "trên dev chưa thấy": cần kiểm lại khi làm |
| Giá trị deal | `ban_ghi_nhay_cam.gia_tri` = tổng dòng hàng **thẻ** lúc lưu (085) | Theo bản **lưu sau cùng**, không theo bản khách chọn (ca 12, 30) |
| Hạng mục thẻ Sản xuất | `tao_the_san_xuat` (260) chép dòng của **đơn hàng mới nhất** vào `ban_ghi_dong` của thẻ SX, **giá = 0** | Chụp một lần lúc bàn giao |
| Phát sinh tăng / giảm sinh hoá đơn riêng | `ban_ghi_phat_sinh.hoa_don_id` (130, 425) | Không vào giá trị deal, không vào đợt (ca 13) |
| Luật chiết khấu 5% | docs/13 TT2 luật 6 [duyệt 21/11]; người duyệt phần vượt = giám đốc công ty con [mặc định 21/11] | **Hệ thống chưa áp** |

### 0.2 Đang làm (thư mục làm việc, chưa gộp, chưa soát)

| Bản | Làm gì | Ảnh hưởng tới đặc tả này |
|---|---|---|
| 488 (`not-crm`) | Việc "Báo giá" tự xong khi báo giá đã gửi / chấp nhận (trigger trên `chung_tu`) | Trạng thái mới phải không làm hỏng trigger này |
| 489 (`not-crm`) | `tao_bao_gia`: chặn hạn đã qua. `chuyen_chung_tu` **đổi chữ ký**, thêm `p_ly_do`: báo giá hết hạn muốn chuyển thì bắt lý do ≥ 10 ký tự, ghi nhật ký | Phần siết của C-18. Đặc tả này **viết tiếp từ thân 489** |
| 490 (`not-sx`) | Hạng mục thẻ SX chụp từ **hoá đơn chính mới nhất** chưa huỷ (bỏ hoá đơn phát sinh), rồi đơn hàng, rồi dòng thẻ. Giá vẫn 0. Hàm `nguoi_nhan_the_sx` | Phần đọc của C-09. Còn thiếu: theo **bản hiệu lực**, đổi sau bàn giao, xưởng xác nhận |
| 491 (`not-sx`) | Đơn SX con có hạng mục; `ban_ghi_dong.mau_vat_lieu` | Hạng mục phụ lục dùng cùng cột |
| 492 (`not-sx`) | Trigger: đổi ngày lắp khi thẻ SX chưa phụ trách → báo quản đốc | Ca 29 phần ngày lắp: đã có hướng |
| 481 (`not-tien`) | `sua_chung_tu` bắt lý do; `luu_dot_tt` **đổi chữ ký** `(uuid, jsonb, text)` | Đặc tả viết tiếp từ thân 481 |
| 483 (`not-tien`) | Phát sinh có phí ở "chờ khách đồng ý" (`cho_khach`), `dong_y_phat_sinh` | Giá trị deal chỉ cộng phát sinh **đã đồng ý** |
| 493 (`not-sx`) | Phát sinh giảm trỏ phát sinh bị đảo (`dao_id`), báo xưởng | Giữ nguyên |

**Thứ tự gộp thân hàm** (CLAUDE.md 2.2: trùng hàm nguy hiểm hơn trùng số): `chuyen_chung_tu` lấy thân 489; `sua_chung_tu`, `luu_dot_tt` lấy thân 481; `tao_the_san_xuat` lấy thân 490; `ghi_phat_sinh` lấy thân 483.
Không hàm nào trong đặc tả này thuộc **5 hàm trùng PR #22** (CLAUDE.md 2.3). `luong_den` (5 hàm) tạo thẻ SX qua quy trình mà **không** qua `tao_the_san_xuat`: phần hạng mục phải đặt ở trigger hoặc hàm chung gọi được từ cả hai đường, **không sửa thân `luong_den`**.

### 0.3 Chưa có

Không có: cờ "bản hiệu lực", trạng thái "đã thay", tên phương án, đối tượng phụ lục, đợt theo %, cập nhật hạng mục SX sau bàn giao, xác nhận của xưởng, người duyệt giá, đề nghị duyệt giá, bảng luật có phiên bản (Móng K8 = 368, **chưa gộp**).
"Bản hợp đồng" hôm nay chỉ là một **việc kèm tệp** (ca 29).

---

## 1. Tư tưởng hoá

**Mục tiêu.** Một deal có **đúng một bản hiệu lực** tại mỗi lúc. Sale, kế toán, xưởng đọc cùng một nội dung. Giá cho khách không đổi mà không có người chịu trách nhiệm.

**Chỉ số chính (chọn 1):** số deal **lệch**: giá trị deal ≠ tổng bản hiệu lực + phát sinh đã đồng ý, **hoặc** có hơn một bản hiệu lực. Mục tiêu = 0.
Hai chỉ số phụ:
- Tỉ lệ khoản giảm vượt ngưỡng **có người duyệt** = 100%.
- Thời gian từ lúc chốt phụ lục tới lúc xưởng bấm "Đã nhận" hạng mục mới: ≤ 1 ngày làm việc.

**Ranh giới, không vượt:**
- Không đổi luật tiền đã duyệt (5%, người duyệt là giám đốc công ty con). Chỉ áp và hỏi phần còn mở.
- Xưởng **không bao giờ** thấy đơn giá, chiết khấu, thuế, tổng tiền, lý do giảm giá (TT2 luật 8).
- Không xoá, không sửa đè bản đã gửi khách hay hoá đơn đã có thu. Đổi = bản mới.
- Không gửi tin cho khách (CLAUDE.md 2.8). Báo giá, phụ lục vẫn do Sale in và gửi tay.
- AI không duyệt giá, không tự chọn bản hiệu lực (TT7).

**Chủ dữ liệu:**

| Dữ liệu | Chủ | Ghi chú |
|---|---|---|
| Báo giá, phương án, phụ lục (nội dung) | Sale của deal | Người có quyền "Chốt / thắng" của thẻ |
| Chọn bản hiệu lực | Sale của deal | Khách chọn, Sale bấm |
| Hoá đơn, khoản thu, hoá đơn điều chỉnh | Kế toán (đặc tả tiền) | Sale đề nghị |
| Quyết định duyệt giá | Người duyệt giá (giám đốc công ty bán) | Khác người xin |
| Xác nhận hạng mục mới | Người nhận thẻ SX (phụ trách, hoặc quản đốc khi thẻ trống) | Công ty xưởng |

**Quyết định nặng về tình, để người:** giữ giá cho khách quen; chiết khấu khi ký lại; bồi thường cho khách vì trễ.

---

## 2. Công thức hoá (luật "nếu … thì …")

Nhãn: **[có]** đã có trong mã · **[đề xuất]** chưa ai duyệt · **[duyệt]** luật anh đã duyệt · **[CHỜ ANH CHỐT]** xem mục 9.

| Mã | Luật | Nhãn | Tứ hợp |
|---|---|---|---|
| HĐ1 | Báo giá **đã gửi** không sửa; đổi là phiên bản mới | [có] TT2 luật 2 | Pháp: giữ lời đã gửi |
| HĐ2 | Báo giá **nháp** sửa được dòng ngay trên báo giá (không phải ghi đè dòng hàng thẻ) | [đề xuất] | Lý: ca 12. Lệ: TT2 luật 2 chỉ khoá bản đã gửi |
| HĐ3 | Mỗi deal có **tối đa một bản hiệu lực**. Bản hiệu lực là một báo giá, hoặc một đơn hàng (hợp đồng / phụ lục) | [đề xuất] | Lý: ca 11, 12 |
| HĐ4 | Chốt bản mới thì bản hiệu lực cũ thành **"đã thay"**, trỏ bản mới. Không xoá, không sửa | [đề xuất] | Pháp: giữ chứng từ |
| HĐ5 | Một báo giá có nhiều **phương án** (A, B, C…), mỗi phương án là một phiên bản có tên. Khách chọn một: phương án đó thành bản hiệu lực; phương án khác còn mở thành **"không chọn"** | [đề xuất] | Tình: khách so sánh được. Lý: ca 12 |
| HĐ6 | Ký lại sau khi đã có đơn hàng = **phụ lục**: đơn hàng phiên bản mới (PL1, PL2…), mang **toàn bộ dòng sau khi đổi**. Đơn cũ "đã thay" | [đề xuất] | Pháp: giữ bản cũ. Lý: ca 29 |
| HĐ7 | Hoá đơn **chưa có thu** của bản cũ: huỷ, lập lại từ bản hiệu lực. Hoá đơn **đã có thu**: không sửa đè; xử lý theo câu HĐ-Q1 | [CHỜ ANH CHỐT] HĐ-Q1 | Pháp: không viết lại doanh thu |
| HĐ8 | **Giá trị deal** = tổng bản hiệu lực + phát sinh có phí **đã đồng ý** − phát sinh giảm. Dòng hàng thẻ chỉ là bản nháp để soạn báo giá; khi đã có bản hiệu lực, lưu dòng thẻ **không** đổi giá trị deal | [đề xuất] | Lý: ca 12, 13, 29, 30 |
| HĐ9 | Đợt thanh toán đi theo bản hiệu lực. Chốt bản mới: hệ thống **tính sẵn** đợt mới, Sale xem rồi bấm lưu. Đợt (hoặc phần đợt) đã thu không đổi. Phần chênh vào **đợt cuối chưa thu** | [đề xuất]; "phần chênh vào đợt cuối" theo TT2 luật 5 [mặc định 21/11] | Tình: khách không bị đòi thêm cọc bất ngờ |
| HĐ10 | Sau khi có bản hiệu lực: **tổng đợt phải bằng giá trị deal**. Lệch thì không chốt được phụ lục; màn đợt hiện đỏ | [đề xuất] | Lý: ca 29 (93 tr ≠ 78 tr vẫn lưu) |
| HĐ11 | Cọc trôi khỏi tỉ lệ (vd. 30% thành 27%): hiện "Cọc nay 27%" cho Sale và kế toán. **Không** tự đòi thêm cọc | [đề xuất]; xem HĐ-Q5 | Tình |
| HĐ12 | Hạng mục thẻ SX đi theo **bản hiệu lực**, không theo "chứng từ mới nhất" | [đề xuất] | Lý: ca 29 |
| HĐ13 | Chốt phụ lục **sau khi đã bàn giao**: xưởng nhận **đề nghị đổi hạng mục** (dòng bỏ, dòng thêm, dòng đổi số lượng); không số tiền. Cách áp: câu HĐ-Q2 | [CHỜ ANH CHỐT] HĐ-Q2 | Tình: xưởng biết trước khi làm sai |
| HĐ14 | Đề nghị đổi hạng mục: người nhận thẻ bấm **"Đã nhận"** trong **1 ngày làm việc**; quá hạn nhắc người nhận + Sale; quá 2 ngày báo quản lý xưởng. Không tự coi là đã nhận | [đề xuất] (thoả thuận bốn vai) | Tình. Hạn là luật có phiên bản |
| HĐ15 | Mọi khoản giảm (chiết khấu, giữ giá, giảm sau ký, bồi thường) **luôn ghi lý do**, kể cả dưới ngưỡng | [đề xuất] | Lệ: TT6 |
| HĐ16 | Sale tự cho giảm **tới 5%**; vượt thì **giám đốc công ty con** duyệt | [duyệt 21/11] TT2 luật 6 (người duyệt [mặc định]) | — |
| HĐ17 | 5% tính **cộng dồn** mọi kiểu giảm trên một deal, so với **giá tham chiếu** | [CHỜ ANH CHỐT] phiếu 4.1, HĐ-Q3 | Lý: chặn chia nhỏ để lách |
| HĐ18 | **Giữ giá báo giá hết hạn** là một khoản giảm = giá tham chiếu − giá giữ | [CHỜ ANH CHỐT] phiếu 4.1, HĐ-Q3 | Pháp (CLAUDE.md 2.8) |
| HĐ19 | Người duyệt **khác** người xin. Người xin không tự duyệt kể cả khi có quyền duyệt | [đề xuất] (TT6, D13) | Lệ |
| HĐ20 | Duyệt áp cho **đúng một con số** và một chứng từ. Đổi số sau khi duyệt = xin lại | [đề xuất] | Lý |
| HĐ21 | Đề nghị có hạn duyệt; quá hạn thì nhắc người duyệt và Sale; **không tự duyệt**. Người duyệt thay khi vắng: câu HĐ-Q4 | [CHỜ ANH CHỐT] HĐ-Q4 | Tình |
| HĐ22 | Giảm vì **bồi thường** phải có **bên chịu** (C-17) trước khi trình duyệt. Chưa có C-17 thì chọn "chưa rõ" | [đề xuất] | Lý: ca 17 |
| HĐ23 | Khoản giảm trên ngưỡng tranh chấp (phiếu 3.7) thì lên anh | [CHỜ ANH CHỐT] phiếu 3.7 | — |
| HĐ24 | Thiếu luật (chưa phát hành 5% trong bảng luật) thì **chặn an toàn**: mọi khoản giảm cần người duyệt | [đề xuất] TT5 luật 4 | Lệ |

---

## 3. Số hoá (dữ liệu, quyền)

Chỉ là **dự kiến** để anh và người soát thấy độ lớn. Không có file migration nào. Tên tiếng Việt không dấu. Mọi bảng mới có `cong_ty_id`, `he_sinh_thai_id`, RLS bật, `revoke` khỏi `anon, authenticated`, chỉ đọc / ghi qua hàm `security definer` (như 086).

### 3.1 Cột thêm vào bảng có sẵn

| Bảng | Cột | Kiểu | Dùng cho |
|---|---|---|---|
| `chung_tu` | `hieu_luc` | boolean not null default false; chỉ mục duy nhất một phần `(ban_ghi_id) where hieu_luc` | HĐ3 |
| `chung_tu` | `thay_boi_id` | uuid → `chung_tu(id)` | HĐ4 (bản cũ trỏ bản mới) |
| `chung_tu` | `ten_phuong_an` | text ≤ 60 ký tự, chỉ cho báo giá | HĐ5 |
| `chung_tu` | trạng thái báo giá thêm `da_thay`, `khong_chon`; đơn hàng thêm `da_thay` | sửa ràng buộc `check` | HĐ4, HĐ5 |
| `chung_tu` | mã: đơn hàng phiên bản > 1 hiện "DH-00018 PL2" | sửa `ma_chung_tu` | HĐ6 |
| `ban_ghi_dot_tt` | `ty_le` | numeric(5,2) null (đợt theo %) | HĐ9, HĐ11 |
| `ban_ghi_dot_tt` | `theo_chung_tu_id` | uuid → `chung_tu(id)` (bản hiệu lực lúc lưu) | HĐ9 |
| `ban_ghi_dong` (của thẻ SX) | `doi_trang_thai` | text null: `them` / `bo` / `doi_sl` | HĐ13 |
| `ban_ghi_dong` (của thẻ SX) | `de_nghi_id` | uuid → `de_nghi_hang_muc(id)` | HĐ13 |

Ghi chú: `da_thay` và `khong_chon` không phải "đã gửi / chấp nhận" nên trigger 488 không kích. Phải có test cho điều này.

### 3.2 Bảng mới

**`de_nghi_hang_muc`** (C-09): một lần phụ lục đổi hạng mục của một thẻ SX.
`id, he_sinh_thai_id, cong_ty_id` (= công ty **của thẻ SX**), `the_sx_id`, `deal_id`, `chung_tu_id` (phụ lục), `so_phu_luc` (số, không tiền),
`dong` jsonb (danh sách dòng bỏ / thêm / đổi số lượng: tên, đơn vị, số lượng cũ, số lượng mới, quy cách, màu; **không có cột giá**),
`gui_luc, han_nhan, nhan_luc, nhan_boi, phan_hoi` (≤ 500 ký tự), `trang_thai` (`cho / da_nhan / thay_the` khi có phụ lục mới hơn).
Lý do tách khỏi `deal`: thẻ SX có thể ở công ty khác; bảng thuộc công ty xưởng để xưởng đọc bằng quyền của mình, không phải mở quyền đọc deal.

**`de_nghi_gia`** (C-18): một lần Sale xin giảm.
`id, he_sinh_thai_id, cong_ty_id` (công ty bán), `ban_ghi_id` (deal), `loai` (`chiet_khau / giu_gia / giam_sau_ky / boi_thuong`),
`chung_tu_id` (báo giá / đơn / phụ lục được áp), `phat_sinh_id` null, `gia_tham_chieu`, `gia_xin`, `so_tien_giam`, `ty_le_cong_don` (tính lúc xin),
`ly_do` (≥ 10 ký tự, ≤ 500, chặn SĐT theo K10 khi K10 gộp), `ben_chiu` null (C-17), `trang_thai` (`cho / duyet / tu_choi / het_han / rut / da_dung`),
`nguoi_xin, xin_luc, nguoi_duyet, duyet_luc, y_kien_duyet, han_duyet`, `luat_ma, luat_phien_ban` (bản 5% đang hiệu lực), `tu_hop` jsonb (theo TT6 luật 2).
Một dòng `duyet` chỉ dùng được **một lần** (`da_dung`) cho đúng `chung_tu_id` và `gia_xin` (HĐ20).

**Luật trong bảng luật có phiên bản (Móng K8, 368):** `nguong_giam_sale` (5%), `han_duyet_gia` (giờ làm việc), `han_nhan_hang_muc` (1 ngày làm việc), `cach_tinh_gia_tham_chieu`.
K8 chưa gộp: đợt C-18 **chờ K8** (mục 8).

### 3.3 Hàm dự kiến

| Hàm | Mới / thay thân | Làm gì |
|---|---|---|
| `chot_hieu_luc(p_chung_tu, p_ly_do)` | mới | Đặt bản hiệu lực; bản cũ `da_thay` + `thay_boi_id`; phương án khác cùng số `khong_chon`; tính lại giá trị deal; tính sẵn đợt; nếu đã bàn giao thì gọi `gui_de_nghi_hang_muc`. Ghi `nhat_ky` cùng giao dịch |
| `chuyen_chung_tu` | thay thân (lấy **thân 489**) | Chuyển báo giá thành đơn = gọi `chot_hieu_luc`. Báo giá hết hạn: cần `de_nghi_gia` loại `giu_gia` đã duyệt, hoặc mức giảm ≤ ngưỡng (vẫn bắt lý do như 489) |
| `lap_phu_luc(p_don_hang, p_dong jsonb, p_ly_do)` | mới | Tạo đơn hàng phiên bản mới từ đơn hiệu lực + dòng đã sửa; chưa hiệu lực cho tới khi `chot_hieu_luc` |
| `sua_chung_tu` | thay thân (lấy **thân 481**) | Cho sửa dòng báo giá **nháp** (HĐ2); chặn sửa đè hoá đơn đã có thu khi deal đã có bản hiệu lực (HĐ7) |
| `tao_chung_tu` | thay thân (lấy thân 191) | Báo giá mới nhận `ten_phuong_an`; "Tạo phương án từ bản này" chép dòng của bản đó, không đụng dòng thẻ |
| `tinh_gia_tri_deal(p_deal)` | mới, nội bộ | HĐ8. Gọi từ `chot_hieu_luc`, `dong_y_phat_sinh` (483), phát sinh giảm |
| `luu_dong_ban_ghi` | thay thân (085 / 250) | Deal đã có bản hiệu lực: lưu dòng **không** đổi `gia_tri` |
| `de_xuat_dot(p_deal)` | mới, chỉ đọc | Trả danh sách đợt tính sẵn theo HĐ9 cho màn đợt |
| `luu_dot_tt` | thay thân (lấy **thân 481**) | Ghi `ty_le`, `theo_chung_tu_id`; chặn lệch tổng khi có bản hiệu lực (HĐ10) |
| `gui_de_nghi_hang_muc(p_deal, p_chung_tu)` | mới, nội bộ | So dòng bản hiệu lực với hạng mục từng thẻ SX chính của deal; tạo `de_nghi_hang_muc`; báo `nguoi_nhan_the_sx` (490) |
| `nhan_hang_muc(p_de_nghi, p_phan_hoi)` | mới | Người nhận thẻ SX bấm "Đã nhận"; áp theo HĐ-Q2 |
| `ds_de_nghi_hang_muc(p_the)` | mới, chỉ đọc | Cửa đọc cho thẻ SX (TT5 luật 2) |
| `muc_giam_deal(p_deal)` | mới, chỉ đọc | Cộng dồn giảm đã duyệt + đã dùng; trả tỉ lệ so với giá tham chiếu |
| `xin_duyet_gia(p_du_lieu)` / `rut_de_nghi_gia(p_id)` | mới | Sale xin / rút |
| `duyet_gia(p_id, p_y_kien)` / `tu_choi_gia(p_id, p_y_kien)` | mới | Người duyệt; kiểm HĐ19 |
| `ds_de_nghi_gia(p_cong_ty, p_loc)` | mới, chỉ đọc | Cửa đọc danh sách cho người duyệt (TT5 luật 2) |
| `nhac_de_nghi_gia()` | mới, thợ chạy nền (service_role) | HĐ21: quá hạn thì nhắc; hết hạn thì `het_han` |
| `nhac_hang_muc_cho()` | mới, thợ chạy nền | HĐ14 |
| `tao_the_san_xuat` | thay thân (lấy **thân 490**) | Hạng mục lấy từ **bản hiệu lực**; chưa có bản hiệu lực thì giữ thứ tự 490 |
| `ghi_phat_sinh` | thay thân (lấy **thân 483**) | Phát sinh giảm vượt ngưỡng cần `de_nghi_gia` đã duyệt; bồi thường cần bên chịu |

### 3.4 Quyền: ai được gì

Một quyền mới: **`crm.duyet_gia`** (mô tả: "Duyệt giảm giá vượt mức Sale tự quyết"). Kiểm qua `co_quyen(cong_ty, 'crm.duyet_gia')`, không gõ cứng tên vai (TT1-T3).
Vai mẫu Giám đốc công ty có sẵn quyền này. Ai khác có quyền: anh gán tay (theo người).

| Việc | Sale của deal | Kế toán (vai C-01) | Người có `crm.duyet_gia` | Người nhận thẻ SX (công ty xưởng) | Xưởng ở công ty khác |
|---|---|---|---|---|---|
| Lập báo giá, phương án, phụ lục | Có ("Chốt / thắng") | Không | Không (trừ khi cũng là Sale của deal) | Không | Không |
| Chọn bản hiệu lực | Có | Không | Không | Không | Không |
| Xem giá trị deal, đợt | Có ("Xem giá trị tiền") | Có (C-01) | Có, chỉ deal có đề nghị gửi mình | Không | Không |
| Lưu đợt | Có | Có (C-01) | Không | Không | Không |
| Xin duyệt giá | Có | Không | — | Không | Không |
| Duyệt / từ chối | **Không** (HĐ19) | Không | Có, trong công ty bán; không phải người xin | Không | Không |
| Đọc danh sách đề nghị giá | Của mình | Có, chỉ đọc | Cả công ty | Không | Không |
| Thấy đề nghị đổi hạng mục | Có, trạng thái (đã nhận / chưa) | Không | Không | Có, đủ dòng, **không giá** | Có, thẻ của mình, **không giá** |
| Bấm "Đã nhận" hạng mục | Không | Không | Không | Có | Có (thẻ của mình) |

**SIẾT / NỚI:**
- **SIẾT:** Sale không còn tự giữ giá báo giá hết hạn, tự chiết khấu vượt 5%, tự lưu đợt lệch tổng.
- **NỚI:** người có `crm.duyet_gia` thấy **giá trị và đề nghị** của deal có đề nghị gửi mình (kể cả deal không do mình phụ trách). Sale thấy **trạng thái** "xưởng đã nhận hạng mục / chưa" của thẻ SX con của deal mình (không thấy nội dung thẻ).
- **Xưởng:** không thấy thêm tiền. Thấy thêm danh sách dòng đổi (vốn đã thấy hạng mục lúc bàn giao).

---

## 4. Hiện thực hoá (từng chức năng)

Mỗi chức năng ghi: giải ca nào · bảng / cột / hàm · luồng màn hình · quyền · dữ liệu xuống xưởng · kiểm thử · cách lui lại.
Màn chính là khối Chứng từ trên deal (`KhoiChungTu.jsx`). File này **đã 542 dòng, quá trần 400** (CLAUDE.md mục 4): việc đầu tiên của Đợt 3.1 là tách khối (báo giá / đơn – phụ lục / đợt) trước khi thêm nút.

### HĐ-A. Một bản hiệu lực, bản cũ "đã thay" (C-08 lõi)

- **Giải ca:** 11 (v1, v3 cùng chấp nhận; doanh thu 148 tr cho deal 78 tr), 12 (hai đơn "mới"), 30 (v2 nháp bị bỏ qua mà không dấu).
- **Dữ liệu:** `chung_tu.hieu_luc`, `thay_boi_id`, trạng thái `da_thay`; hàm `chot_hieu_luc`; `chuyen_chung_tu` gọi nó.
- **Màn:**
  1. Khối Chứng từ: bản hiệu lực có nhãn xanh "Hiệu lực"; bản đã thay mờ, nhãn "Đã thay bởi BG-00014 v3".
  2. Bấm "Lập đơn" trên một báo giá khi deal đã có bản hiệu lực khác: hộp hỏi **"Thay bản hiệu lực BG-00014 v1 bằng v3?"**, ô lý do bắt buộc. Hộp liệt kê việc sẽ xảy ra: đơn cũ chưa có hoá đơn sẽ huỷ; hoá đơn cũ chưa thu sẽ huỷ; hoá đơn đã thu thì đi theo HĐ-Q1.
  3. Sau khi chốt: mở thẳng màn đợt với đợt tính sẵn (HĐ-E).
  4. Danh sách Chứng từ (`ChungTuDs.jsx`): mặc định ẩn bản "đã thay", "không chọn"; có bộ lọc (nút + hộp thoại kéo được `HopLoc`, theo docs/05).
- **Quyền:** "Chốt / thắng" của thẻ (như `chuyen_chung_tu` hôm nay). Không nới.
- **Xuống xưởng:** chưa bàn giao thì không có gì. Đã bàn giao thì qua HĐ-F.
- **Kiểm thử (SQL, PGlite):**
  - Chuyển v1 → đơn; chuyển v3 → đơn: v1 `da_thay`, `thay_boi_id` = v3; đúng một `hieu_luc` trên deal.
  - Hai giao dịch chốt cùng lúc (chỉ mục duy nhất một phần): chạy trên Postgres thật trước deploy (docs/14 mục 5.1).
  - Đơn của v1 chưa có hoá đơn: `huy`. Có hoá đơn chưa thu: hoá đơn `huy`. Có thu: không huỷ, theo HĐ-Q1.
  - Trigger 488 không kích khi chuyển sang `da_thay`.
  - **Chéo công ty:** người công ty B có quyền "Chốt" ở công ty B gọi `chot_hieu_luc` lên chứng từ công ty A: lỗi quyền 42501, không đổi dòng nào.
- **Lui lại:** rollback bỏ cột, trả `check` cũ, trả thân `chuyen_chung_tu` 489. Dữ liệu `da_thay` đổi về `chap_nhan` / `huy` trong rollback (ghi rõ trong file). Chỉ có dữ liệu thử trên dev.

### HĐ-B. Phương án báo giá (C-08)

- **Giải ca:** 12 (ba phương án phải làm ba phiên bản nối tiếp, ghi đè dòng thẻ; giá trị deal theo laminate trong khi khách chọn nhôm kính).
- **Dữ liệu:** `chung_tu.ten_phuong_an`, trạng thái `khong_chon`; `tao_chung_tu` nhận tên phương án; `sua_chung_tu` cho sửa dòng báo giá **nháp** (HĐ2).
- **Màn:**
  1. Nút "Thêm phương án" trên một báo giá: chép dòng của báo giá đó thành phiên bản mới cùng số, hỏi tên ("Nhôm kính"). Dòng hàng thẻ **không bị đụng**.
  2. Báo giá nháp: sửa dòng ngay trên báo giá. Đã gửi: khoá (như nay).
  3. Nút "So sánh phương án": bảng cạnh nhau, mỗi cột một phương án, dòng cuối là tổng.
  4. In: một tờ gồm các phương án đang mở của cùng số (mẫu in 251). Có thể để đợt sau.
  5. Khách chọn: "Lập đơn" trên phương án đó → HĐ-A. Phương án khác còn `nhap` / `da_gui` thành `khong_chon`.
- **Quyền:** "Sửa" + "Xem giá trị tiền" để lập / sửa nháp (như `tao_bao_gia`); "Chốt / thắng" để chọn.
- **Xuống xưởng:** không. Chỉ phương án được chọn mới thành hạng mục (HĐ-F).
- **Kiểm thử:** tạo 3 phương án; dòng thẻ không đổi; sửa dòng nháp được, đã gửi bị chặn; chọn PA2 thì PA1, PA3 `khong_chon`; giá trị deal = PA2. **Chéo công ty:** người công ty B không thêm phương án vào báo giá công ty A.
- **Lui lại:** bỏ cột; `khong_chon` về `tu_choi`; trả thân `sua_chung_tu` 481 (chặn mọi báo giá như cũ).

### HĐ-C. Giá trị deal theo bản hiệu lực (C-08)

- **Giải ca:** 12 (45 tr ≠ 52 tr), 13 (70 tr ≠ doanh thu 82 tr trong tuần có tủ trên), 29 (100 tr ≠ 78 tr), 30 (54 tr ≠ đơn 50 tr).
- **Dữ liệu:** hàm `tinh_gia_tri_deal`; thay thân `luu_dong_ban_ghi`; gọi từ `chot_hieu_luc`, `dong_y_phat_sinh` (483), phát sinh giảm (425 / 493). Không đổi chỗ đọc `gia_tri` (kể cả `ds_ban_ghi` thuộc 5 hàm): chỉ đổi **giá trị được ghi**.
- **Màn:** ô "Giá trị" trên deal có chú thích nhỏ "Theo DH-00018 PL2 + 1 phát sinh". Deal chưa có bản hiệu lực: như nay (theo dòng thẻ). Khi lưu dòng thẻ mà deal đã có bản hiệu lực: báo "Giá trị deal đi theo bản hiệu lực; muốn đổi thì lập phụ lục".
- **Quyền:** không đổi (đọc qua "Xem giá trị tiền").
- **Xuống xưởng:** không bao giờ.
- **Kiểm thử:** bốn ca trên thành bốn test số (giá trị = 52, 82 rồi 70, 78, 50). Phát sinh `cho_khach` chưa đồng ý: không cộng. **Chéo công ty:** người công ty B đọc deal công ty A (qua `ds_ban_ghi`) không thấy `gia_tri`.
- **Lui lại:** trả thân `luu_dong_ban_ghi`; bỏ hàm. Giá trị cũ không tự khôi phục: chạy lại "lưu dòng" từng deal thử (dev).
- **Ảnh hưởng báo cáo:** doanh số theo giá trị deal sẽ đổi nghĩa (đúng hơn). Báo cáo 160, 290 phải kiểm lại số.

### HĐ-D. Phụ lục hợp đồng (C-08, đổi hợp đồng liên tục)

- **Giải ca:** 29 (ba lần ký lại sửa đè một hoá đơn; hợp đồng lần 1, lần 2 mất; điều khoản sót "HĐ lần 2: 95 tr"), 11 (đơn v1 không sửa được).
- **Dữ liệu:** đơn hàng phiên bản mới (PL1, PL2…) dùng sẵn `unique (cong_ty_id, loai, so, phien_ban)` của 086; `lap_phu_luc`; `chot_hieu_luc`. Điều khoản của phụ lục là ô riêng, **không chép** điều khoản bản cũ (ca 29 sót chữ).
- **Màn:**
  1. Trên đơn hiệu lực: nút "Lập phụ lục". Mở bản nháp mang đủ dòng hiện tại; Sale sửa dòng, chiết khấu, điều khoản; ô lý do bắt buộc.
  2. Thanh trên cùng hiện phần chênh: "+ Kệ tivi 18 tr · − Tủ áo 40 tr · chênh −22 tr". Giảm vượt ngưỡng: nút "Chốt" đổi thành "Xin duyệt" (HĐ-G).
  3. "Chốt phụ lục": đi qua hộp HĐ-A, rồi màn đợt (HĐ-E), rồi hộp hạng mục (HĐ-F) nếu đã bàn giao.
  4. Lịch sử: danh sách PL1, PL2… mở xem từng bản; in lại được bản cũ.
- **Hoá đơn khi đã có thu:** theo HĐ-Q1. Đề xuất A: kế toán lập **hoá đơn điều chỉnh** cho phần chênh, trỏ hoá đơn gốc (C-07, đặc tả tiền). Khoản thu giữ nguyên chỗ.
- **Quyền:** Sale "Chốt / thắng". Kế toán (C-01) lập hoá đơn điều chỉnh.
- **Xuống xưởng:** qua HĐ-F. Không gửi số phụ lục kèm tiền, không gửi lý do.
- **Kiểm thử:** ca 29 thành chuỗi test: 100 tr → PL1 95 tr (chiết khấu 5%, trong ngưỡng) → PL2 78 tr (bỏ tủ áo, thêm kệ tivi). Kiểm: DH PL0 và PL1 `da_thay`, xem lại được; hoá đơn gốc không bị sửa đè; giá trị deal 78 tr; điều khoản PL2 không chứa chữ PL1. **Chéo công ty:** người công ty B không lập phụ lục trên đơn công ty A; không đọc được dòng phụ lục.
- **Lui lại:** bỏ hàm; mã `ma_chung_tu` trả như cũ. Đơn phiên bản > 1 vẫn hợp lệ với `unique` cũ nên không phải xoá dữ liệu.

### HĐ-E. Đợt thanh toán theo bản hiệu lực

- **Giải ca:** 11 (cọc 21 tr thành 27%, không ai được báo; đợt không đổi theo v3), 13 (12 tr phát sinh không vào đợt), 29 (đợt lệch 93 / 78 vẫn lưu; cọc 30% thành 38%).
- **Dữ liệu:** `ban_ghi_dot_tt.ty_le`, `theo_chung_tu_id`; `de_xuat_dot`; thay thân `luu_dot_tt` (481).
- **Màn:**
  1. Lưu đợt: mỗi đợt chọn "số tiền" hoặc "%"; đợt % tự tính theo giá trị deal.
  2. Sau khi chốt bản mới: màn đợt mở với **bản tính sẵn** cạnh bản cũ. Dòng đợt đã thu khoá số. Phần chênh nằm ở đợt cuối chưa thu (HĐ9). Sale sửa được trước khi lưu.
  3. Lệch tổng: dải đỏ "Tổng đợt 93 tr ≠ giá trị deal 78 tr", nút Lưu tắt (HĐ10). Dùng lại `lechTongDot`.
  4. Dòng nhỏ "Cọc nay 27% (đợt đặt 30%)" khi tỉ lệ trôi (HĐ11).
  5. Phát sinh có phí được khách đồng ý (483): hỏi "Cộng vào đợt nào?" (mặc định đợt cuối chưa thu).
- **Quyền:** như `luu_dot_tt` hôm nay, thêm kế toán (C-01) khi có vai.
- **Xuống xưởng:** không. Xưởng chỉ có dòng "Cọc: đã / chưa xác nhận" (C-12, đặc tả khác).
- **Kiểm thử:** đổi 70 → 78 tr, cọc 21 tr đã thu: đợt cọc giữ 21, đợt cuối 57; lưu 93 tr khi deal 78 tr bị chặn; đợt % tính lại đúng. **Chéo công ty:** người công ty B không đọc / lưu đợt deal công ty A.
- **Lui lại:** bỏ hai cột, trả thân `luu_dot_tt` 481. Đợt đã lưu vẫn còn số tiền nên không mất dữ liệu.
- **Lưu ý luật:** TT2 luật 5 [duyệt 21/11] ghi thu **hai đợt**, "không có đợt 3". Ca 29 dùng ba đợt. Đặc tả không chặn số đợt; chỉ giữ "phần chênh vào đợt cuối".

### HĐ-F. Hạng mục thẻ Sản xuất theo bản hiệu lực + xưởng xác nhận (C-09, phần còn lại sau 490)

- **Giải ca:** 29 (xưởng cầm tủ áo khách đã bỏ, thiếu kệ tivi, không ai báo), 13 (đơn con trống hạng mục; bớt không báo xưởng: phần báo đã có ở 493).
- **490 đã làm:** lúc bàn giao, chụp từ hoá đơn chính mới nhất; giá 0. **Còn lại ở đây:**
  1. Lúc bàn giao, chụp từ **bản hiệu lực** (nếu có), không phải "mới nhất". Thay thân `tao_the_san_xuat` (thân 490). Đường `luong_den` gọi cùng hàm chung, không sửa thân `luong_den`.
  2. Phụ lục **sau** bàn giao: `gui_de_nghi_hang_muc` so dòng, tạo một `de_nghi_hang_muc` mỗi thẻ SX chính của deal (không gồm đơn SX con phát sinh: chúng có hạng mục riêng, 491).
  3. Tin gửi `nguoi_nhan_the_sx` (490: phụ trách, thẻ trống thì quản đốc). Tin: "Deal [tên viết tắt]: phụ lục đổi hạng mục: bỏ 1, thêm 1. Xem và bấm Đã nhận." Không tiền.
  4. Xưởng bấm "Đã nhận" (HĐ14). Cách áp dòng: HĐ-Q2.
- **Màn (thẻ SX):** dải vàng đầu thẻ "Hạng mục đổi theo phụ lục, chưa nhận". Tab Hạng mục: dòng bỏ gạch ngang đỏ, dòng mới nền xanh, dòng đổi số lượng hiện "1 → 2". Nút "Đã nhận" + ô phản hồi ("đã cắt 4/6 tấm" → nối sang C-15 phần đã làm). Kanban: nhãn "Hạng mục đổi" tới khi nhận.
- **Màn (deal):** khối Sản xuất hiện "Xưởng đã nhận hạng mục PL2 lúc …" hoặc "chưa nhận, còn 3 giờ".
- **Quyền:** xem như quyền xem thẻ SX hiện nay; bấm "Đã nhận": người có quyền sửa thẻ SX. Sale chỉ thấy trạng thái.
- **Dữ liệu xuống xưởng (luật):**
  - **Đi:** tên dòng, đơn vị, số lượng, quy cách (250), mô tả kỹ thuật dòng (`mo_ta`), màu / vật liệu (491), số phụ lục ("PL2"), ngày chốt.
  - **Không đi:** đơn giá, chiết khấu, thuế, thành tiền, tổng, lý do phụ lục, lý do giảm, điều khoản, tên khách đầy đủ, SĐT.
  - `de_nghi_hang_muc.dong` **không có** cột giá: không lộ được dù RLS sai.
  - Rủi ro còn lại: Sale gõ tiền vào `mo_ta` dòng. Chặn SĐT có ở K10 (chưa gộp); chặn tiền trong chữ tự do thì không làm được chắc chắn. Ghi nhận rủi ro, nhắc ở màn soạn dòng: "Mô tả dòng đi xuống xưởng".
- **Kiểm thử:**
  - Ca 29: bàn giao 100 tr (tủ bếp + tủ áo) → PL2 (bỏ tủ áo, thêm kệ tivi) → thẻ SX có `de_nghi_hang_muc` với 2 dòng; nhận thì hạng mục khớp PL2.
  - Thẻ SX chưa phụ trách: tin tới quản đốc (`nguoi_nhan_the_sx`).
  - **Chéo công ty (bắt buộc, thiếu = CHẶN):** xưởng ở công ty B đọc `ds_de_nghi_hang_muc` thẻ của mình: không có khoá nào chứa giá (kiểm tên khoá json: không có `don_gia`, `thanh_tien`, `tong`, `chiet_khau`, `thue`). Xưởng công ty B không đọc được `de_nghi_hang_muc` của thẻ công ty C. Xưởng không gọi được `chi_tiet_chung_tu` của phụ lục (42501). Sale công ty A không bấm "Đã nhận" thay xưởng.
  - Thợ chạy nền: quá 1 ngày làm việc thì nhắc; quá 2 ngày báo quản lý xưởng; không tự đổi trạng thái.
- **Lui lại:** bỏ bảng và hai cột; trả thân `tao_the_san_xuat` 490. Hạng mục đã áp vẫn ở `ban_ghi_dong` của thẻ SX (dữ liệu thử).

### HĐ-G. Người duyệt giá (C-18)

- **Giải ca:** 30 (giữ giá hết hạn, chênh 4 tr, không ai duyệt), 29 (chiết khấu 5% ở lần ký lại, không lý do), 17 (giảm 5 tr bồi thường, không bên chịu, không ai được báo), 11 (ký lại).
- **489 đã làm (đang):** không lập báo giá hạn đã qua; chuyển báo giá hết hạn bắt lý do. **Còn lại ở đây:** người duyệt, ngưỡng, cộng dồn.
- **Dữ liệu:** `de_nghi_gia`; quyền `crm.duyet_gia`; hàm `xin_duyet_gia`, `duyet_gia`, `tu_choi_gia`, `rut_de_nghi_gia`, `ds_de_nghi_gia`, `muc_giam_deal`, `nhac_de_nghi_gia`; luật `nguong_giam_sale` trong K8.
- **Bốn chỗ kiểm (đều gọi `muc_giam_deal` rồi so ngưỡng):**

  | Chỗ | Khoản giảm tính thế nào | Hàm có kiểm |
  |---|---|---|
  | Báo giá chuyển "đã gửi" / chốt có chiết khấu | Chiết khấu dòng + tổng so với giá tham chiếu | `doi_trang_thai_chung_tu`, `chot_hieu_luc` |
  | Chuyển báo giá **hết hạn** thành đơn (giữ giá) | Giá tham chiếu − giá báo giá cũ (HĐ-Q3) | `chuyen_chung_tu` (thân 489) |
  | Phụ lục giảm tiền (ký lại có chiết khấu) | Giảm so với bản hiệu lực trước, cộng dồn | `chot_hieu_luc` |
  | Phát sinh giảm, bồi thường | Số tiền giảm; bồi thường bắt `ben_chiu` | `ghi_phat_sinh` (thân 483) |

  Dưới ngưỡng: đi tiếp, vẫn ghi lý do (HĐ15) và một dòng `de_nghi_gia` trạng thái `da_dung` (tự duyệt trong mức) để cộng dồn đúng.
  Vượt ngưỡng: báo lỗi bắt đầu "Cần duyệt giá:" để giao diện mở hộp xin duyệt.
- **Màn:**
  1. Sale: hộp "Xin duyệt giá": loại, số giảm, % cộng dồn sau khoản này ("đã giảm 3%, thêm 4% = 7%, mức tự quyết 5%"), lý do, bên chịu (bồi thường). Gửi.
  2. Người duyệt: chuông + trang **Duyệt giá** (cửa đọc `ds_de_nghi_gia`): mỗi dòng có deal (tên), Sale, loại, giá tham chiếu, giá xin, %, lý do, hạn. Nút Duyệt / Từ chối, ô ý kiến. Lọc bằng `HopLoc`.
  3. Sale nhận tin; đề nghị `duyet` hiện nút "Áp" ngay trên chứng từ. Áp đúng số đã duyệt; đổi số thì xin lại (HĐ20).
  4. Dòng thời gian deal: "Giữ giá BG-00016 v1 (−8%), anh X duyệt lúc …". Không số tiền trong tin gửi người ngoài phòng bán.
- **Quyền:** xem bảng 3.4. Kế toán đọc danh sách, không duyệt.
- **Xuống xưởng:** không. Bồi thường có bên chịu là xưởng: chỉ dòng "trừ phải trả" (đặc tả chi phí – bên chịu), không giá bán.
- **Kiểm thử:**
  - Ca 30: báo giá 50 tr hết hạn, giá tham chiếu 54 tr: chuyển bị chặn "Cần duyệt giá"; xin → duyệt → chuyển được; dùng lại lần hai bị chặn (`da_dung`).
  - Cộng dồn: 3% lúc ký + 3% ở phụ lục = 6% → phụ lục cần duyệt.
  - Người xin có `crm.duyet_gia` tự duyệt: bị chặn (HĐ19).
  - Thiếu luật K8: mọi giảm cần duyệt (HĐ24).
  - **Chéo công ty:** giám đốc công ty B (có `crm.duyet_gia` ở B) không đọc / duyệt đề nghị công ty A; xưởng công ty B không đọc `de_nghi_gia`; Sale công ty A chỉ thấy đề nghị của mình.
- **Lui lại:** bỏ bảng, quyền, hàm; trả thân `chuyen_chung_tu` 489, `ghi_phat_sinh` 483. Luật trong K8 giữ (có phiên bản, không xoá); đánh dấu hết hiệu lực nếu cần.

---

## 5. Báo cáo hoá

- **Nhật ký** (`nhat_ky`, cùng giao dịch): chốt hiệu lực (bản cũ, bản mới, lý do), lập / chốt phụ lục, lưu đợt (trước / sau), mọi đề nghị giá (xin, duyệt, từ chối, áp), xưởng nhận hạng mục. Không ghi SĐT; tiền chỉ trong nhật ký, không trong tin gửi xưởng.
- **Chỉ số chính** (mục 1): truy vấn "deal lệch" chạy được bằng một hàm chỉ đọc `deal_lech_hieu_luc(cong_ty)` cho quản trị; hiện ở trang Duyệt giá dưới dạng số đếm.
- **Cảnh báo:** deal có > 1 bản hiệu lực (không thể xảy ra nhờ chỉ mục, vẫn kiểm); tổng đợt ≠ giá trị deal; hạng mục chưa nhận quá hạn; đề nghị giá quá hạn.
- **Hỏng âm thầm bao lâu thì có người biết?** Đề nghị treo: tới hạn duyệt. Hạng mục chưa nhận: 1 ngày làm việc. Deal lệch: lần kế toán mở Công nợ.

## 6. Sửa chữa hoá

- Mỗi khoản giảm vượt ngưỡng có dòng `de_nghi_gia` với người duyệt và `tu_hop`: đó là sổ ngoại lệ.
- Lịch xem lại luật: sau 3 tháng chạy thật, đếm đề nghị giá theo loại. Nếu "giữ giá" chiếm phần lớn thì xem lại hạn báo giá mặc định.
- Ngưỡng 5%, hạn duyệt, hạn nhận hạng mục đổi bằng phát hành phiên bản luật mới (K8), không sửa code.

## 7. Kiểm chứng (xong khi)

- Test SQL đỏ trước, xanh sau cho sáu ca (11, 12, 13, 17, 29, 30) như mô tả ở mục 4. `KẾT QUẢ: y = 0 lỗi, N = 0 migration lỗi`.
- Test chéo công ty cho HĐ-A, HĐ-F, HĐ-G (bắt buộc), HĐ-B, HĐ-D, HĐ-E.
- Test backend: route mới có kiểm `sai(req)`; `huong-dan.json` có mô tả trang Duyệt giá (thiếu thì test backend đỏ).
- Bấm lại ca 11, 12, 29, 30 trên dev bằng tài khoản thử; ghi số deal lệch = 0.
- Chỉ mục duy nhất `hieu_luc` và duyệt đồng thời: thử trên Postgres thật trước deploy (không chặn gộp).

---

## 8. Chia đợt

Mỗi đợt một PR, đi lần lượt. Mọi đợt đụng tiền: soát phiên mới + Codex. Số migration: lấy số trống lúc làm (`docs/15-chia-vung.md` mục 2), không đặt trước ở đây.

| Đợt | Gồm | Cần anh chốt trước | Phụ thuộc | Cỡ |
|---|---|---|---|---|
| **2.1 Người duyệt giá lõi** | HĐ-G cho báo giá: chiết khấu khi gửi / chốt, giữ giá báo giá hết hạn; trang Duyệt giá; thợ nhắc | Phiếu 4.1, HĐ-Q3, HĐ-Q4 | Móng **K8** gộp; 489 gộp | 1 migration, 1 trang, 1 hộp |
| **2.2 Giảm sau ký, bồi thường** | HĐ-G cho phát sinh giảm và phụ lục giảm | Như 2.1; phiếu 3.1, 6.3 (bên chịu), 3.7 | 2.1; ô bên chịu C-17 (đặc tả khác); 483, 493 gộp | 1 migration nhỏ |
| **3.1 Bản hiệu lực + phương án** | Tách `KhoiChungTu.jsx`; HĐ-A, HĐ-B, HĐ-C | Phiếu 2.6 | 489, 488, 481 gộp | 1 migration, sửa khối Chứng từ |
| **3.2 Phụ lục + đợt** | HĐ-D, HĐ-E | Phiếu 2.6, HĐ-Q1, HĐ-Q5 | 3.1; hoá đơn điều chỉnh C-07 (đặc tả tiền) nếu chọn HĐ-Q1 A | 1 migration, màn phụ lục, màn đợt |
| **3.3 Hạng mục xuống xưởng** | HĐ-F | HĐ-Q2; phiếu 1.2 (tên viết tắt trong tin) | 3.2; 490, 491 gộp | 1 migration, tab Hạng mục thẻ SX |

Trong lúc chờ anh: không làm phần nào ở bảng trên. Phần siết đã có nhánh (488, 489, 490, 493) đi theo đường của nó.

---

## 9. Chỗ cần anh chốt

### 9.1 Câu đã có trong phiếu trình (`docs/nghien-cuu/phieu-trinh-anh-hung.md`)

| Câu phiếu | Nội dung | Phiếu đề xuất | Đặc tả này cần thêm |
|---|---|---|---|
| **2.6** | Có bản hiệu lực và phụ lục không | B | Đặc tả theo B. Phiếu chưa chọn giữa "hoá đơn điều chỉnh" và "chuyển khoản thu": tách thành HĐ-Q1. Thêm "xưởng xác nhận": HĐ-Q2 |
| **4.1** | Sale tự giảm tới đâu thì cần duyệt | B: 5% cho mọi kiểu giảm, cộng dồn, giám đốc công ty con duyệt | Thêm "giá tham chiếu là gì": HĐ-Q3. Thêm người duyệt thay và hạn: HĐ-Q4 |
| **3.7** | Từ bao nhiêu tiền thì lên anh | B: một ngưỡng chung, anh điền số | Áp cho bồi thường (HĐ23) |
| **3.1, 6.3** | Người phân xử; tách bên gây ra | C; B | Bồi thường cần bên chịu (HĐ22) |
| **1.2** | Xưởng thấy gì từ deal | C (tên viết tắt) | Tin hạng mục đổi dùng tên viết tắt nếu anh chọn C; chọn B thì dùng mã dự án |
| **1.5** | Tự đổi thẻ công ty khác | B (đề nghị, bên kia bấm) | HĐ-Q2 đề xuất cùng tinh thần |

### 9.2 Câu **chưa có** trong phiếu (đề nghị thêm)

**HĐ-Q1. Khách ký lại khi hoá đơn đã có tiền thu: ghi sổ thế nào?**
- **Vì sao hỏi anh:** cách ghi sổ tiền. Ca 11, 29: Sale sửa đè hoá đơn đã thu; hợp đồng cũ mất. Phiếu 2.6 B nêu cả hai cách, chưa chọn.
- **A. Hoá đơn điều chỉnh cho phần chênh** (âm hoặc dương), trỏ hoá đơn gốc. Khoản thu giữ nguyên chỗ. Kế toán lập.
- **B. Huỷ hoá đơn cũ, lập hoá đơn mới từ phụ lục, chuyển khoản thu sang** (C-05: Sale đề nghị, kế toán bấm).
- **C. Giữ như nay:** sửa đè hoá đơn, có nhật ký trước / sau. Không đề xuất.
- **Đề xuất: A.** Pháp: không viết lại doanh thu đã ghi; hoá đơn gốc giữ nguyên. Tình: kế toán không phải chuyển tiền qua lại. Lý: một bút, không động khoản thu; thuế đúng từng dòng chênh. B dùng khi ghi nhầm deal hoặc huỷ hẳn.
- **Trong lúc chờ:** như C (sửa đè + nhật ký 254, lý do 481).

**HĐ-Q2. Phụ lục đổi hạng mục sau khi đã bàn giao: thẻ xưởng đổi thế nào?**
- **Vì sao hỏi anh:** đổi dữ liệu trên thẻ của công ty khác (giống phiếu 1.5). Ca 29: xưởng làm theo hạng mục cũ.
- **A. Tự đè hạng mục** trên thẻ SX ngay lúc chốt, gửi tin. Nhanh; xưởng có thể đang cắt theo bản cũ mà không biết dòng đã đổi.
- **B. Gửi đề nghị đổi hạng mục;** dòng đổi hiện trên thẻ (gạch / xanh), xưởng bấm "Đã nhận" trong 1 ngày làm việc thì áp; quá hạn nhắc, không tự áp.
- **C. Chỉ gửi tin,** xưởng tự sửa hạng mục tay.
- **Đề xuất: B** (bốn vai đã thoả thuận, danh mục mục 3.2 dòng 2.6). Pháp: đạt. Tình: xưởng làm chủ thẻ mình, có chỗ ghi "đã cắt 4/6 tấm". Lý: không nới quyền ghi sang công ty khác. Lệ: cùng tinh thần phiếu 1.5 B.
- **Trong lúc chờ:** 490 chụp hạng mục lúc bàn giao; đổi sau thì xưởng không được cập nhật.

**HĐ-Q3. "Giá tham chiếu" để tính % giảm là giá nào?**
- **Vì sao hỏi anh:** luật tiền. Luật 5% [duyệt] chưa nói 5% của cái gì. Ca 30: giữ giá 50 tr khi bản mới 54 tr.
- **A. Bản báo giá / phụ lục đầu tiên khách chấp nhận** (trước mọi chiết khấu); giữ giá thì so với báo giá mới nhất còn hạn, không có thì giá danh mục hàng hoá hiện tại (`hang_hoa.gia_ban`).
- **B. Luôn so với giá danh mục hàng hoá hiện tại.** Dòng nhập tay không có trong danh mục thì không tính được, phải duyệt.
- **C. Chỉ so với bản ngay trước** (không cộng dồn qua các lần ký lại).
- **Đề xuất: A.** Pháp: đạt. Tình: Sale báo giá nhập tay vẫn dùng được. Lý: cộng dồn từ một mốc cố định nên không chia nhỏ để lách. C để lọt: ba lần 4% = 12% không ai duyệt.
- **Trong lúc chờ:** Sale tự quyết (phiếu 4.1 A); 489 chỉ bắt lý do khi giữ giá hết hạn.

**HĐ-Q4. Người duyệt giá vắng thì sao? Hạn duyệt bao lâu?**
- **Vì sao hỏi anh:** người và quyền tiền. Luật 6 chỉ ghi giám đốc công ty con.
- **A. Chỉ giám đốc;** hạn 4 giờ làm việc; quá hạn nhắc lại và báo Sale, đề nghị chờ tiếp.
- **B. Giám đốc, hoặc người anh gán thêm quyền "Duyệt giá"** (trưởng phòng bán…); hạn như A. Ai duyệt trước thì xong.
- **C. Quá hạn thì tự lên anh.**
- **Đề xuất: B.** Pháp: đạt. Tình: khách không phải chờ khi giám đốc đi vắng. Lý: quyền gán theo người, không mở cho cả phòng. Lệ: người duyệt vẫn khác người xin.
- **Trong lúc chờ:** không có người duyệt.

**HĐ-Q5. Khách tăng giá trị hợp đồng sau khi đã cọc: có đòi thêm cọc cho đủ tỉ lệ không?**
- **Vì sao hỏi anh:** lời hứa với khách về tiền. Ca 11: cọc 30% thành 27%. Ca 29: 30% thành 38% (khi giảm).
- **A. Không đòi thêm cọc.** Phần chênh vào đợt cuối chưa thu; màn hiện "Cọc nay 27%".
- **B. Đòi thêm cọc** cho đủ tỉ lệ cọc ban đầu, thành đợt mới hạn = ngày ký phụ lục.
- **Đề xuất: A.** Pháp: đạt. Tình: khách không bị đòi tiền bất ngờ khi chỉ đổi hạng mục. Lý: khớp TT2 luật 5 ("phát sinh cộng vào đợt 2"). Lệ: không thêm đợt 3.
- **Trong lúc chờ:** Sale sửa đợt tay.

### 9.3 Mặc định đội tự chọn trong đặc tả (anh đổi được, không cần trả lời)

- Phụ lục = đơn hàng phiên bản mới (dùng sẵn ràng buộc 086), không thêm loại chứng từ.
- Giá trị deal theo bản hiệu lực (HĐ8) là hệ quả của phiếu 2.6 B, không hỏi riêng.
- Tổng đợt phải bằng giá trị deal khi đã có bản hiệu lực (HĐ10): siết, không đổi ai thấy gì.
- Bảng `de_nghi_hang_muc` thuộc công ty xưởng, không có cột giá.

---

## 10. Giới hạn

- Đọc mã trên `f9d056d` và đầu / thân liên quan của 488, 489, 490 ở thư mục làm việc chưa gộp. Các nhánh đó có thể đổi trước khi gộp: khi làm phải đọc lại thân mới nhất.
- Chưa chạy test, chưa bấm dev. Cảnh báo `lechTongDot` có trong mã nhưng ca 29 báo không thấy trên dev: chưa kiểm vì sao.
- Không đọc đặc tả tiền – kế toán và chi phí – bên chịu đang soạn cùng lúc. Chỗ nối (C-05, C-07, C-17) cần đối chiếu khi cả ba đặc tả xong.
- Tên quyền `crm.duyet_gia`, tên bảng, tên hàm là dự kiến; người làm có thể đổi khi viết migration.

---

## Bản vẽ Stitch

Project Stitch `8369636615145157416` ("QLCV2 · Đ2-3 Tiền, hợp đồng, giao nhận, quyền"). Danh sách đủ và lý do dùng project riêng: [`../32-stitch-dot2-3.md`](../32-stitch-dot2-3.md). Bản vẽ [đề xuất], chưa ai duyệt giao diện; chưa xem ảnh từng màn.

| Mã | Màn | Id màn | Minh hoạ | Câu phiếu |
|---|---|---|---|---|
| HĐ1 | Báo giá và hợp đồng của deal: bản hiệu lực, bản "đã thay", phương án A/B/C, hoá đơn đã thu giữ nguyên | `bdc6dc20dff7436d8f0872bdd1e997fd` | HĐ-A, HĐ-B, HĐ-C, HĐ-D | 2.6, HĐ-Q1 |
| HĐ2 | Chốt phụ lục: phần chênh, việc sẽ xảy ra, đợt tính sẵn, "Cọc nay 27%" | `1be7cd31b2ca4e91b0fff9686f3b602d` | HĐ-D, HĐ-E | 2.6, HĐ-Q1, HĐ-Q5 |
| HĐ3 | Duyệt giá (giám đốc): thanh cộng dồn so mức 5% | `fb4f7f87ee984b2a88ac50569b1d06ce` | HĐ-G | 4.1, 3.7, HĐ-Q3, HĐ-Q4 |
| HĐ4 | Thẻ Sản xuất: hạng mục đổi theo phụ lục (không giá), nút "Đã nhận" | `2f202dc967a14bfebd5cefc4956a9c8b` | HĐ-F | 2.6, 1.2, HĐ-Q2 |

Bản điện thoại của "Đã nhận" hạng mục: màn GN3 (`giao-nhan-lap-bao-hanh.md`). **Chưa vẽ:** bảng "So sánh phương án", hộp "Xin duyệt giá" phía Sale.
