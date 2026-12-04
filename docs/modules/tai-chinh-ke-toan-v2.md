# Tài chính – Kế toán v2: đặc tả Đợt 2–3 nhóm tiền

Lập 04/12/2026, nhánh `viec/pkmax-bit` (gốc `f9d056d`). **Trạng thái: [đề xuất], bản nháp. Chưa ai duyệt.**
Chỉ tài liệu: chưa có code, chưa có file migration. Số migration dưới đây là **dự kiến**.

**Phủ 8 chức năng** của `../nghien-cuu/thu-vai/chuc-nang/danh-muc.md`:
C-01 vai mẫu Kế toán · C-02 sổ tiền của deal · C-03 khoản thu hai trạng thái · C-04 đảo bút thay xoá ·
C-05 chuyển khoản thu · C-06 hoàn tiền / đền khách · C-10 hoá đơn người mua riêng, tách, số hoá đơn điện tử · C-21 đối soát, quỹ, chốt kỳ, xuất thuế.

**Quan hệ với bản cũ.** `tai-chinh-ke-toan.md` (02/12, gọi tắt **KT v1**) giữ nguyên. Bản này:
- dùng lại luật KT1–KT18, bảng "ai được gì" và câu Q-KT của KT v1; chỉ ghi lại chỗ đổi;
- thay mục 8.3 "Chia đợt" của KT v1 cho 8 chức năng trên bằng mục 7 ở đây (lô T0–T7);
- **định nghĩa sổ chi `khoan_chi`** (tiền thật ra khỏi quỹ): đặc tả chi phí – bên chịu (`chi-phi-ben-chiu.md` dòng 13) để phần này cho đặc tả tiền;
- không phủ: khoản phải trả đối tác, lãi gộp thật (C-16), bên chịu / người phân xử (C-17), hoá đơn "Điều chỉnh" (C-07), bản hiệu lực (C-08).
  Bốn phiên khác đang soạn đặc tả cho các phần đó. Chỗ nối ghi ở mục 8. **C-07 chưa phiên nào nhận** (mục 8).

**Cổng.** Mọi lô đụng **tiền**: soát phiên mới + **Codex 0 CHẶN** trên commit cuối (CLAUDE.md 2.5).
Lô T1, T2, T6, T7 **nới** quyền xem tiền hoặc mở kênh xuất tệp: **thiếu test chéo công ty = CHẶN** (CLAUDE.md 2.5).
Không lô nào sửa thân 5 hàm chung (CLAUDE.md 2.3).

**Nguồn đã đọc (04/12):**
- `danh-muc.md` (C-01…C-38, mục 3 thoả thuận bốn vai); `chuc-nang/ke-toan.md` (K-01…K-22, phản biện 4.1–4.6);
- `../nghien-cuu/thu-vai/ke-toan.md` mục 7 (sai lầm 1a–1c, S1–S8); biên bản `ca/ca-1, 2, 3, 9, 10, 11, 17, 18, 19, 24, 26, 29.md`;
- `../nghien-cuu/phieu-trinh-anh-hung.md` (bản 04/12; đang có phiên khác sửa, tôi chỉ đọc);
- mã: `database/086`, `191`, `254`, `264`, `275`, `276`, `415`, `425`, `460`, `461` trên `viec/pkmax-bit`;
  `480`–`483` trên nhánh `claude/not-tien-4972a6` commit `5db9984` (**chưa gộp** vào `viec/pkmax-bit`; chỉ đọc phần đầu và danh sách hàm).

---

## 0. Đối chiếu mã: đã có gì, không đặc tả lại

| Việc | Đã có ở đâu | Còn thiếu (bản này làm) |
|---|---|---|
| Hoá đơn, khoản thu gắn một hoá đơn, đợt thanh toán | `086` (`chung_tu`, `khoan_thu`, `ban_ghi_dot_tt`) | Trạng thái xác nhận, đảo, chuyển, hoàn (C-03…C-06) |
| Thu không vượt số còn nợ của hoá đơn **và** của deal | `461` `ghi_khoan_thu` | Tính cả khoản "khách báo" đang chờ (C-03) |
| Nhật ký khoản thu khi xoá giữ đủ dòng | `461` `xoa_khoan_thu` | Vẫn **xoá cứng**; dòng ghi thu chỉ có `{hoa_don}`, không số (S1). C-04 bỏ xoá cứng |
| Nhật ký sửa đợt, sửa hoá đơn có lý do | `461` `luu_dot_tt`; `481` `sua_chung_tu`, `luu_dot_tt(…, p_ly_do)` | Chỉ người có `nhat_ky.xem` đọc được. C-02 cho người có quyền tiền đọc |
| Tin tiền gửi "người chốt tiền" | `481` `bao_nguoi_chot_tien` = người có `crm.chot` phạm vi cả công ty | Đổi sang người có quyền Kế toán khi C-01 có (mục 8) |
| Nhắc đợt quá hạn | `482` `nhac_dot_qua_han` (Sale; quá 7 ngày báo người chốt tiền) | Không làm lại. Chỉ đổi người nhận như dòng trên |
| Chặn xoá deal còn tiền | `480` `xoa_the` | Không làm lại. C-04 thêm chặn ở mức khoá ngoại |
| Phát sinh chờ khách đồng ý | `483` | Không làm lại |
| Phát sinh giảm thành hoá đơn âm; chặn giảm vượt số còn phải thu | `425` | C-06 dùng đường này, mở đúng một chỗ: giảm đi kèm đề nghị hoàn đã duyệt |
| Đề nghị – duyệt có bảng riêng, báo hai bên | `415` `de_nghi_doi_han` | Mẫu cho bảng `de_nghi_tien` (C-04, C-05, C-06) |
| Quyền theo công ty, vai mẫu, người có quyền | `264` (`kiem_quyen_ct`, `nguoi_co_quyen`, vai `mua_hang`), `276` (`phan_he = 'ke_toan'`) | Quyền `ke_toan.*`, vai mẫu Kế toán (C-01) |
| Tờ in hoá đơn ghi "Chứng từ nội bộ — không thay hoá đơn điện tử" | `251` | In người mua của hoá đơn, số hoá đơn điện tử (C-10) |
| Quỹ, sao kê, chốt kỳ, xuất tệp | **Chưa có** (grep `quy_tien`, `khoan_chi`, `ky_ke_toan`: 0 file) | C-21 |

**Hàm bản này sẽ thay thân, lấy thân mới nhất ở đâu** (CLAUDE.md 2.2: trùng hàm nguy hiểm hơn trùng số):

| Hàm | Thân mới nhất | Lô |
|---|---|---|
| `kiem_quyen_tien` | `086` | T1 |
| `ds_chung_tu` | `461` | T1 |
| `ghi_khoan_thu`, `xoa_khoan_thu` | `461` | T0, T3 |
| `doi_trang_thai_chung_tu`, `cap_nhat_tt_hoa_don` | `086` | T0 (chỉ kiểm, có thể không cần sửa) |
| `chuyen_chung_tu` | `191` | T6 |
| `sua_chung_tu` | `481` nếu nhánh `not-tien` gộp trước, không thì `258` | T6 |
| `ghi_phat_sinh` | `483` nếu gộp trước, không thì `425` | T5 |
| `bao_nguoi_chot_tien` | `481` | T1 |
| Mẫu in hoá đơn | `251` | T6 |

Không sửa: `thieu_thanh_toan` (460), `tien_du_an` (299), `tien_cac_du_an` (482), `chung_tu_doi_tac` (192). Lý do ở C-03, C-04: dòng âm cộng thẳng là đúng, và khoản "khách báo" nằm ở bảng riêng nên các hàm cộng tiền không phải đổi. Vẫn phải có test cho từng hàm (mục 6).

---

## 1. Tư tưởng hoá

**Mục tiêu.** Tiền khách trả vào sổ **đúng, có người xác nhận, không mất dấu**; tiền trả lại khách có người duyệt; kế toán làm được việc của mình mà không phải nhờ Sale.

**KPI** (chọn một: số 1):
1. **Khoản "khách báo" chờ xác nhận quá 1 ngày làm việc**: số dòng, theo công ty. Bằng 0 nghĩa là cổng và cọc chỉ dựa trên tiền thật.
2. Tiền phải thu quá hạn (KPI 1 của KT v1; đã có số từ 482).
3. Số bút đảo mỗi tháng theo người ghi (chỗ hay nhập sai).

**Ranh giới.**
- Kế toán thấy **tiền** của mọi deal trong công ty mình. Không mở thẻ, không sửa thẻ, không đổi cột, không thấy SĐT khách.
- Không xoá chứng từ tiền. Sai thì đảo bút (docs/13 TT1-T4 luật 2, 3 [duyệt]).
- Không chuyển tiền giữa hai công ty (hai pháp nhân). Khách chuyển nhầm công ty thì hoàn rồi thu lại.
- QLCV-2 không phát hành hoá đơn điện tử, không nối API ngân hàng ở các lô này (Q-KT6, Q-KT7).
- Xưởng, đội lắp, vai ngoài không thấy khoản thu, hoàn tiền, người mua (TT1-T3 luật 6).
- AI không đọc số tiền (phiếu 7.1 A).

**Chủ dữ liệu.** Kế toán của từng công ty bán. Sale là người báo, không phải người xác nhận.

**Quyết định nặng về tình (để người):** xác nhận khoản khách báo, đảo bút, chuyển thu sang deal khác, duyệt hoàn / đền, chốt và mở lại kỳ.

## 2. Công thức hoá

Luật mới của bản này. Luật KT1–KT18 của KT v1 vẫn dùng. Nhãn theo CLAUDE.md mục 1.

| # | Luật | Nhãn | Chức năng |
|---|---|---|---|
| T1 | Người có quyền **Kế toán – xem** của công ty thấy hoá đơn, khoản thu, đợt, công nợ, sổ tiền của **mọi deal** công ty đó. Không thấy thẻ, SĐT. Mỗi lần xem tiền một deal ghi nhật ký XEM; mỗi lần mở danh sách ghi một dòng | [đề xuất]; phiếu 2.3 B | C-01 |
| T2 | Ai có "Xem giá trị tiền" của deal thì đọc được sổ tiền của deal đó (người, giờ, lý do, trước / sau). Không cần `nhat_ky.xem` | [CHỜ ANH CHỐT] N-1 | C-02 |
| T3 | Sale ghi tiền khách báo = **"khách báo"**: không tính đã thu, không mở cổng, không tính cọc. Chỉ người có **Kế toán – ghi** xác nhận; xác nhận mới thành khoản thu | [đề xuất]; phiếu 2.2 B | C-03 |
| T4 | Kế toán xác nhận trong **1 ngày làm việc** (bỏ Chủ nhật như 466; chưa có lịch nghỉ lễ). Quá hạn: báo giám đốc công ty | [đề xuất, thoả thuận Sale – kế toán]; thời hạn là luật tiền: anh phát hành | C-03 |
| T5 | Khoản thu không sửa, không xoá (trigger chặn). Sai thì **đảo**: dòng âm bằng đúng số gốc, trỏ dòng gốc, lý do ≥ 10 ký tự, mỗi dòng đảo một lần, ngày đảo = hôm nay | docs/13 TT1-T4 luật 2, 3 [duyệt] | C-04 |
| T6 | Chỉ người có Kế toán – ghi được đảo. Sale bấm **"Đề nghị đảo"** | [đề xuất]; phiếu 2.2 B | C-04 |
| T7 | Chuyển khoản thu = **đảo dòng gốc + ghi dòng mới** ở hoá đơn đích, cùng số, ngày khách trả, hình thức, mã giao dịch; hai dòng trỏ nhau. Chỉ trong **cùng công ty**. Khác deal: bắt lý do, báo Sale hai deal | [đề xuất]; thoả thuận "Sale đề nghị, kế toán bấm" | C-05 |
| T8 | **Hoàn tiền** cho khách = đề nghị có người duyệt; khi chi thật, kế toán ghi **dòng hoàn** (số âm, loại "hoàn") trên sổ thu, trỏ hoá đơn. Hoàn không vượt số đã thu | [CHỜ ANH CHỐT] C-06; docs/13 TT1-T4 luật 3 | C-06 |
| T9 | Người duyệt hoàn / đền **khác người đề nghị**. Dưới ngưỡng: giám đốc công ty bán. Trên ngưỡng (phiếu 3.7): anh hoặc người anh giao. Chưa có ngưỡng thì mọi khoản lên giám đốc | [CHỜ ANH CHỐT] phiếu 2.7, 3.7 | C-06 |
| T10 | Mỗi hoá đơn có **người mua** riêng (mặc định khách của deal). Một đơn lập được nhiều hoá đơn; mỗi dòng của đơn nằm trong đúng một hoá đơn còn hiệu lực. Thuế theo dòng | [CHỜ ANH CHỐT] phiếu 2.8 | C-10 |
| T11 | Hoá đơn đã ghi số hoá đơn điện tử thì **không sửa, không huỷ** trong QLCV-2; muốn đổi thì lập điều chỉnh. Số hoá đơn điện tử không trùng trong một công ty | [đề xuất]; N-6 | C-10 |
| T12 | Khoản thu chuyển khoản **đã khớp sao kê** thì không đảo, không chuyển được nếu chưa bỏ khớp | KT v1 KT9 [đề xuất] | C-21 |
| T13 | Kỳ tháng đã chốt: không ghi, đảo, xác nhận, hoá đơn nào có ngày trong kỳ đó. Sai thì đảo ở kỳ đang mở | docs/13 TT1-T4 luật 3 [duyệt]; ai chốt: Q-KT9 | C-21 |
| T14 | Xuất tệp chỉ dữ liệu **một công ty**, chỉ người có Kế toán – xuất; ghi nhật ký (ai, kỳ, loại, số dòng, tổng tiền) | [đề xuất]; KT v1 KT15 | C-21 |

**Hai người áp có ra cùng kết quả?** T3–T7 có: điều kiện là trạng thái và quyền, không phải ý kiến. T8–T9 cần người duyệt: đó là chỗ để người quyết (mục 1).

---

## 3. Số hoá: từng chức năng

Quy ước chung cho mọi bảng mới: `he_sinh_thai_id`, `cong_ty_id` NOT NULL; khoá ngoại ghép theo công ty; RLS bật, **không policy**; `revoke all` anon / authenticated; chỉ đọc ghi qua hàm `security definer` (như 086, 264).
Mọi hàm ghi tiền: khoá tư vấn theo deal như `461` (`pg_advisory_xact_lock(hashtext('khoan_thu:' || deal))`) để hai thao tác cùng lúc không cùng lọt.
Mỗi lô một migration + `_rollback.sql` + test `database/tests/<số>_*.test.sql`.

**Bộ dữ liệu thử dùng chung cho test chéo công ty** (PGlite): một hệ sinh thái; công ty **A** (bán), **B** (bán khác), **X** (xưởng). Người: Sale A, Sale A2 (cùng công ty, khác deal), Kế toán A, Kế toán B, Giám đốc A, Quản đốc X. Deal D1 của Sale A ở công ty A, có thẻ Sản xuất ở X.

### C-01. Vai mẫu Kế toán

**Giải ca.**
- Ca 1: "Vai Nhân viên không thấy deal / hoá đơn của Sale; Sale phải ghi thay, không ai đối soát" (`ca-1.md:56`).
- Ca 9 bước 3: kế toán vai Nhân viên tìm hoá đơn còn nợ của công ty, ra **0 hoá đơn** (`ca-9.md`).
- Ca 2: sau khi Sale xoá deal, "kế toán vốn không thấy. Chỉ quản trị còn thấy 40 tr cọc" (`ca-2.md`).
- Ca 3: khách gọi, "kế toán không tra được" (`ca-3.md`). Ca 10: tiền 30 ngày không ai nhắc.

**Đã có:** `phan_he = 'ke_toan'` (276); mẫu vai `mua_hang` (264). Quyền tiền hôm nay đi theo **thẻ** (`<phần>.xem_nhay_cam`, `chot`).

**Vì sao không dùng quyền thẻ có sẵn:** cho kế toán `crm.xem` + `crm.xem_nhay_cam` phạm vi công ty thì kế toán **mở được cả thẻ**, thấy SĐT, bình luận, tệp: rộng hơn phiếu 2.3 B. `crm.chot` thì kéo được thẻ sang "thắng". Nên cần quyền riêng theo công ty.

**Dữ liệu (lô T1, migration dự kiến 501):**
- Quyền mới (`quyen`, nhóm "Kế toán", `ap_pham_vi = false`, như 264):
  `ke_toan.xem` (xem tiền mọi deal của công ty) · `ke_toan.ghi` (xác nhận thu, ghi thu, đảo, chuyển, ghi hoàn, lập / tách hoá đơn, ghi số hoá đơn điện tử) ·
  `ke_toan.duyet` (duyệt hoàn / đền) · `ke_toan.doi_soat` · `ke_toan.chot_ky` · `ke_toan.xuat`.
  Sáu quyền. `ke_toan.duyet` thay `ke_toan.duyet_chi` của KT v1, dùng cho hoàn, đền và chi trên ngưỡng.
- Vai mẫu `ke_toan` "Kế toán", `phan_he = 'ke_toan'`: quyền của vai Nhân viên **trừ** quyền phần CRM, Marketing, Sản xuất, Lắp đặt (như 264 làm với `mua_hang`)
  + `ke_toan.xem`, `ke_toan.ghi`, `ke_toan.doi_soat`, `ke_toan.xuat` phạm vi công ty. Không có `ke_toan.duyet`, `ke_toan.chot_ky` (của giám đốc, Q-KT9).
- Vai `quan_tri` nhận đủ sáu quyền. Không vai nào khác tự nhận.
- Hàm:
  - `kiem_quyen_tien(thẻ, p_them)` (thân 086): thêm nhánh **hoặc**: đọc → `co_quyen(b.cong_ty_id, 'ke_toan.xem')`; `'chot'` → `co_quyen(b.cong_ty_id, 'ke_toan.ghi')`. Nhánh `'sua'` (báo giá, đợt) **không** mở cho kế toán.
    Khi đi nhánh kế toán: ghi `nhat_ky` hành động XEM (bảng `chung_tu`, thẻ).
  - `ds_chung_tu` (thân 461): điều kiện quyền thêm `or co_quyen(c.cong_ty_id, 'ke_toan.xem')`. Với người đi nhánh này, cột tiêu đề **ẩn chuỗi ≥ 8 chữ số** (tiêu đề deal hôm nay có thể ghép SĐT, phiếu 1.2) và không trả SĐT khách. Một dòng nhật ký XEM mỗi lần gọi.
  - `bao_nguoi_chot_tien` (thân 481): người nhận = người có `ke_toan.ghi` của công ty; công ty chưa ai có thì giữ người `crm.chot` cả công ty như 481.
- Không bảng mới.

**Quyền ai làm gì.**

| Việc | Sale | Kế toán | Giám đốc công ty | Quản trị HST | Xưởng / đội lắp |
|---|---|---|---|---|---|
| Xem tiền deal mình | ✔ (như nay) | — | — | — | — |
| Xem tiền mọi deal công ty | — | ✔ (`ke_toan.xem`) | ✔ nếu được gán | ✔ | — |
| Mở thẻ deal, SĐT khách | deal mình | **—** | như nay | ✔ | — |
| Lập hoá đơn, ghi / xác nhận thu | đề nghị (C-03) | ✔ (`ke_toan.ghi`) | nếu được gán | ✔ | — |
| Gán vai Kế toán | — | — | — | ✔ | — |

**[CHỜ ANH CHỐT] Kế toán xem tiền theo công ty?** → **phiếu 2.3**.
- A. Như nay: kế toán chỉ thấy deal được giao. Ca 1, 9, 10 không bắt đầu được.
- B. Theo công ty, chỉ công ty mình; tên khách + MST, không SĐT; mỗi lần xem có nhật ký; không sửa thẻ.
- C. Như B, thêm hội sở xem gộp các công ty (chỉ đọc).
- **Đề xuất: B ngay, C khi có báo cáo gộp (Q-KT12).** Pháp: không SĐT, có nhật ký. Tình: kế toán làm được việc, Sale thôi ghi thay. Lý: mở đúng phần tiền, không mở thẻ.

**Kiểm thử (`501_vai_ke_toan.test.sql`).**
- Kế toán A gọi `ds_chung_tu(A, 'hoa_don', {con_no})`: thấy hoá đơn của Sale A **và** Sale A2. Tiêu đề không còn chuỗi số ≥ 8 chữ số.
- Kế toán A `select` bảng `ban_ghi` (RLS): **không** thấy D1. `sua_ban_ghi`, đổi cột D1: lỗi 42501.
- Kế toán A `kiem_quyen_tien(D1, 'sua')`: lỗi (không sửa báo giá, đợt).
- **Chéo công ty:** Kế toán B gọi `ds_chung_tu(A, …)` → rỗng hoặc lỗi; `ghi_khoan_thu` trên hoá đơn D1 → 42501; mọi hàm đọc tiền D1 → 42501.
- Quản đốc X: không thấy gì thêm so với trước lô (so kết quả các hàm đọc tiền trước / sau).
- Sale A2: vẫn không thấy tiền D1 (lô không nới quyền Sale).
- Nhật ký: mỗi lần kế toán đọc tiền D1 có một dòng XEM.
- Vai mẫu: HST mới chép vai `ke_toan` qua `chep_vai_tro_mau` (không sửa hàm đó), quyền đúng sáu dòng mong đợi.

**Lui lại.** `501_..._rollback.sql`: trả thân `kiem_quyen_tien` (086), `ds_chung_tu` (461), `bao_nguoi_chot_tien` (481); xoá dòng `vai_tro_quyen*` và `quyen` `ke_toan.*`.
Người đã gán vai `ke_toan` phải chuyển về vai Nhân viên **trước** khi chạy (script dừng và báo nếu còn người giữ vai). Không có dữ liệu tiền mới nên không mất gì.

**Làm được ngay khi anh trả lời 2.3 B:** cả lô T1.

### C-02. Sổ tiền của deal

**Giải ca.**
- Ca 19: "Hệ thống có dấu vết (nhật ký), nhưng người cần biết (kế toán) không đọc được và không được báo" (`ca-19.md`).
- Ca 3 / S1: khách cãi đã đóng tiền, nhật ký khoản thu "không số tiền", không tra được (`ke-toan.md` dòng S1).
- Ca 6: bên bán không biết cổng bị ghi đè. Ca 9, 29: cọc 30% trôi thành 38%, không ai thấy đợt bị sửa.

**Đã có:** 461 ghi nhật ký xoá thu (đủ dòng), sửa đợt; 481 nhật ký sửa hoá đơn + lý do, dời đợt tới hạn vào dòng thời gian deal; 460 ghi đè cổng thành bình luận deal; 425 sổ phát sinh.
Thiếu: một chỗ đọc chung; nhật ký **ghi** thu không có số; chỉ người `nhat_ky.xem` đọc được.

**Dữ liệu (lô T2, migration dự kiến 502):**
- Không bảng mới. Sau T0 và T3, `khoan_thu` và `bao_thu` tự là sổ (không xoá được), không cần chép số vào nhật ký.
- `ghi_khoan_thu` (thân 461) ghi `sau` đủ số, ngày, hình thức, đợt (đóng lỗ S1 cho dòng ghi; làm trong T0).
- Hàm đọc `so_tien_deal(p_deal) returns jsonb`: gộp theo thời gian các việc của deal và thẻ con:
  khoản thu (cả dòng đảo, chuyển, hoàn), khoản khách báo và kết quả xác nhận, tạo / huỷ / sửa hoá đơn (nhật ký `chung_tu`), sửa đợt (nhật ký `ban_ghi_dot_tt`),
  ghi đè cổng (460), phát sinh có phí / giảm / chờ khách (425, 483), đề nghị tiền (C-04…C-06).
  Mỗi dòng: lúc, người, việc, số tiền, trước / sau, lý do. Quyền: `kiem_quyen_tien(deal, null)` (người có xem tiền của deal hoặc `ke_toan.xem` của công ty). Mỗi lần gọi một dòng XEM.
- Không trả dòng của thẻ Sản xuất / Lắp đặt ở **công ty khác** ngoài số tiền phát sinh đã tính vào deal (không lộ sổ nội bộ đối tác, thoả thuận C-16).

**Hiện thực.** Tab "Sổ tiền" trong khối chứng từ của deal; cùng nội dung ở trang Kế toán khi bấm một deal.

**[CHỜ ANH CHỐT] Ai đọc sổ tiền của deal?** → **chưa có trong phiếu** (N-1, cuối file). Phần kế toán nằm trong phiếu 2.3 B ("thấy … ghi đè cổng, đổi đơn vị").
- A. Như nay: chỉ người có `nhat_ky.xem` (quản trị).
- B. Người có "Xem giá trị tiền" của deal (Sale phụ trách, quản lý của Sale) + kế toán công ty.
- C. Chỉ kế toán và giám đốc công ty.
- **Đề xuất: B.** Pháp: không ai thấy số tiền mới, chỉ thấy lịch sử của số họ đã thấy. Tình: Sale trả lời khách "anh đã chuyển ngày nào" được ngay. Lý: ca 19, ca 3.

**Kiểm thử (`502_so_tien_deal.test.sql`).**
- Sale A thấy đủ các loại dòng của D1 sau một chuỗi: ghi thu → đảo → chuyển → sửa đợt → ghi đè cổng.
- Sale A2 (không có xem tiền D1): lỗi 42501. Quản đốc X: lỗi.
- **Chéo công ty:** Kế toán B: lỗi. Kế toán A: thấy, có dòng XEM.
- Phát sinh trên thẻ Sản xuất ở X: sổ của D1 chỉ có số đã tính vào deal, không có ghi chú nội bộ của X.

**Lui lại.** Xoá hàm `so_tien_deal`, trả thân `ghi_khoan_thu` trước lô. Không có dữ liệu.

**Làm được ngay khi:** anh trả lời 2.3 B (phần kế toán) **và** N-1 (phần Sale). Chỉ có 2.3 thì làm với quyền kế toán + quản trị.

### C-03. Khoản thu hai trạng thái: "khách báo" / "đã xác nhận"

**Giải ca.**
- Ca 9 bước 6: "ghi khoản thu thì tính ngay là đã thu và **mở cổng**; không ghi thì không có dấu nào" (`ca-9.md`).
- Ca 1: "Toàn bộ tiền do Sale ghi, kế toán chưa xác nhận" (`ca-1.md`).
- Ca 11, 29: thu cọc ghi chú "Sale ghi thay kế toán" (`ca-11.md:16`, `ca-29.md:15`).
- Ca 6, 19: cổng mở dựa trên số không ai kiểm.
- `ke-toan.md` 1c: ghi trùng hai lần y hệt, "Cổng có thể mở nhờ tiền ảo".

**Cách làm (quyết định kỹ thuật, không cần anh).** Khoản "khách báo" nằm ở **bảng riêng** `bao_thu`, không phải dòng `khoan_thu` có cột trạng thái.
Lý do: hôm nay ít nhất 10 hàm cộng thẳng `khoan_thu.so_tien` (086, 130, 191, 192, 250, 251, 254, 262/460, 286–299, 425, 482). Thêm cột trạng thái thì phải sửa thân **tất cả**, sót một chỗ là cổng mở nhờ tiền chưa xác nhận.
Bảng riêng giữ luật KT1 ("một sổ thu duy nhất"): `khoan_thu` vẫn chỉ là tiền đã xác nhận.

**Dữ liệu (lô T3, migration dự kiến 503):**
- Bảng `bao_thu`: `id`, `he_sinh_thai_id`, `cong_ty_id`, `hoa_don_id` (→ `chung_tu`, cùng công ty), `dot_id`, `so_tien > 0`, `ngay_khach_tra`, `hinh_thuc` (`tien_mat` / `chuyen_khoan` / `khac`),
  `tep_id` (ảnh UNC; dùng bảng tệp hiện có của thẻ, kiểm tên bảng khi viết), `ghi_chu`, `nguoi_bao`, `bao_luc`,
  `trang_thai` (`cho` / `xac_nhan` / `tu_choi`), `nguoi_xu_ly`, `xu_ly_luc`, `ly_do_tu_choi`, `khoan_thu_id` (khi xác nhận), `da_nhac` (ngày đã nhắc quá hạn).
  Trigger chặn xoá; chỉ đổi `trang_thai` từ `cho` sang trạng thái khác, một lần.
- `khoan_thu` thêm cột `bao_thu_id` (trỏ khoản báo gốc, có thể trống khi kế toán ghi thẳng), `ma_giao_dich`.
- Hàm:
  - `bao_khach_tra(p_hoa_don, p_du_lieu)`: quyền `kiem_quyen_tien(deal, 'chot')` (Sale như hôm nay). Kiểm: số ≤ còn nợ của hoá đơn **trừ các khoản báo đang chờ**; báo y hệt (số, ngày, hình thức) đang chờ trên cùng deal → hỏi lại (cờ `van_ghi`). Báo người có `ke_toan.ghi` (tin không số tiền).
  - `xac_nhan_bao_thu(p_id, p_ma_giao_dich, p_ngay?)`: quyền `co_quyen(ct, 'ke_toan.ghi')`. Tạo `khoan_thu` với ngày khách trả, mã giao dịch, `bao_thu_id`; chạy đủ kiểm của `ghi_khoan_thu`. Báo Sale.
  - `tu_choi_bao_thu(p_id, p_ly_do)`: quyền như trên; lý do ≥ 10 ký tự; báo Sale.
  - `ghi_khoan_thu` (thân 461): sau khi anh duyệt 2.2 B, chỉ người có `ke_toan.ghi` gọi được (Sale gọi thì báo "Dùng nút Khách báo đã trả"). Trước đó giữ như nay.
  - Thợ nền `nhac_bao_thu_qua_han()` (gọi cùng lượt `nhac_dot_qua_han` 482): khoản chờ quá 1 ngày làm việc → báo giám đốc công ty (người có `ke_toan.duyet`; chưa ai thì `crm.chot` cả công ty), một lần.
  - Các hàm đọc tiền trả thêm `cho_xac_nhan` (tổng khoản báo đang chờ) để màn hiện "Khách báo 30 tr, chờ kế toán". Không cộng vào `da_thu`.

**Quyền ai làm gì.** Sale báo, thấy trạng thái khoản mình báo. Kế toán xác nhận / từ chối. Giám đốc nhận tin quá hạn. Xưởng thấy dòng "Cọc: đã / chưa xác nhận" (không số) **chỉ khi** anh chọn phiếu 2.9 hoặc 1.2 C (thuộc đặc tả quyền giữa công ty, không làm ở đây).

**[CHỜ ANH CHỐT] Ai ghi tiền khách trả?** → **phiếu 2.2**.
- A. Như nay: Sale ghi, Sale xoá được. **Không đề xuất** (trái luật lưu chứng từ).
- B. Sale báo "khách đã chuyển", kế toán xác nhận; chỉ khoản đã xác nhận tính vào cổng, cọc, công nợ.
- C. Chỉ kế toán ghi; Sale không có nút. Chậm khi kế toán vắng.
- **Đề xuất: B**, thêm ba chi tiết bốn vai đã thoả thuận mà phiếu 2.2 chưa ghi: hạn **1 ngày làm việc**, quá hạn báo giám đốc; Sale thấy trạng thái; ảnh UNC đính kèm.
  Pháp: có người xác nhận chứng từ. Tình: Sale không phải chờ để ghi, kế toán không bị qua mặt. Lý: sửa đúng ca 1, 9. Lệ: khớp TT2 luật 2 ("điểm cọc = kế toán ghi phiếu thu").
- **Lệch chữ với phiếu 2.2 B:** phiếu viết "cho tới khi kế toán đánh dấu **khớp sao kê**". Tiền mặt không có sao kê, và đối soát sao kê là C-21 (để sau). Đề nghị sửa phiếu thành "cho tới khi kế toán **xác nhận**". Ghi ở cuối file.

**Kiểm thử (`503_bao_thu.test.sql`).**
- Sale A báo 30 tr cọc: `cap_nhat_tt_hoa_don` không đổi; `thieu_thanh_toan` vẫn thiếu đợt Cọc; `tien_du_an.da_thu`, `tien_cac_du_an`, `chung_tu_doi_tac` không đổi.
- Kế toán A xác nhận: một dòng `khoan_thu` mới, ngày = ngày khách trả; các hàm trên đổi đúng 30 tr; Sale nhận tin.
- Từ chối: không có khoản thu; Sale nhận tin có lý do.
- Báo vượt (còn nợ 30, đang chờ 30, báo thêm 10) → chặn. Báo y hệt → hỏi lại.
- Sale A tự xác nhận khoản mình báo → 42501.
- **Chéo công ty:** Kế toán B xác nhận khoản báo của D1 → 42501; không thấy khoản báo trong danh sách chờ.
- Thợ nhắc: khoản báo thứ Sáu, chạy thứ Hai → nhắc một lần; chạy lại không nhắc nữa.

**Lui lại.** Rollback: chạy được khi **không còn khoản báo đang chờ** (script dừng và liệt kê nếu còn). Xoá hàm, bảng `bao_thu`; cột `khoan_thu.bao_thu_id` bỏ khoá ngoại rồi xoá cột; `ma_giao_dich` giữ lại (C-21 dùng). Trả thân `ghi_khoan_thu`.
Khoản thu đã xác nhận giữ nguyên: chúng là khoản thu bình thường.

**Làm được ngay khi anh trả lời 2.2 B:** cả lô T3. Hạn 1 ngày làm việc ghi trong hàm, có dòng `shortcut:` chuyển sang luật có phiên bản khi Móng K8 (368) gộp.

### C-04. Đảo bút thay xoá

**Giải ca.**
- Ca 10 bước 9: muốn huỷ hoá đơn "phải **xoá cọc 18 tr khách đã trả**, tức là mất dấu tiền" (`ca-10.md:28`).
- `ke-toan.md` 1a, 1b: thu nhầm deal / nhầm số chỉ sửa được bằng xoá rồi ghi lại; nhật ký "không số tiền, không ngày".
- Ca 3: Sale ghi rồi tự xoá, khách cãi thì không tra được (S1).

**Đã có:** 461 nhật ký giữ đủ dòng bị xoá; 480 chặn xoá deal còn tiền. **Còn:** `xoa_khoan_thu` xoá cứng; Sale xoá được; `khoan_thu.chung_tu_id` và `chung_tu.ban_ghi_id` là `on delete cascade` (`086:19`, `:71`).

**Chia hai phần.** Phần đầu là luật đã duyệt, làm không chờ anh. Phần sau đổi người được đảo, chờ anh.

**Lô T0 (migration dự kiến 500), không chờ anh** (KT v1 mục 8.3 Đợt 0, phiếu 5.1 A ghi "đội coi đây là vá, không chờ duyệt"):
- `khoan_thu` thêm `loai` (`thu` / `dao` / `hoan`, mặc định `thu`), `dao_cua_id` (→ `khoan_thu`, **duy nhất**), `ly_do`,
  `ngay_ghi` (ngày ghi sổ, mặc định hôm nay; `ngay` giữ nghĩa ngày khách trả — cần cho C-05 và chốt kỳ C-21).
  Ràng buộc thay `so_tien > 0`: `thu` thì > 0 và không trỏ; `dao` thì < 0, có `dao_cua_id`, có lý do; `hoan` thì < 0, có lý do (dùng ở C-06).
- Trigger `chan_sua_khoan_thu`: chặn UPDATE và DELETE trên `khoan_thu` (mẫu `chan_sua_so_kho` 264).
- Khoá ngoại `khoan_thu.chung_tu_id` và `chung_tu.ban_ghi_id`: `cascade` → `restrict`. Trước khi đổi, kiểm mọi đường xoá cứng `ban_ghi` / `chung_tu` (KT v1 V3); đường xoá báo giá nháp (191) không có thu nên không bị chặn.
- Hàm `dao_khoan_thu(p_id, p_ly_do)`: dòng âm đúng số gốc, cùng hoá đơn, cùng đợt, ngày = hôm nay; chặn đảo dòng đã đảo, đảo dòng `dao`. Gọi `cap_nhat_tt_hoa_don`. Nhật ký đủ số.
  Quyền **như `xoa_khoan_thu` hôm nay** (`kiem_quyen_tien(…, 'chot')`): không đổi ai làm được gì.
- `xoa_khoan_thu` bị bỏ (DROP); route `DELETE /chung-tu/thu/:id` thay bằng `POST /chung-tu/thu/:id/dao`. Nút "Xoá" trên giao diện thành "Đảo" (hỏi lý do).
- `doi_trang_thai_chung_tu` (086): huỷ hoá đơn khi **tổng** khoản thu (cả dòng âm) = 0 thì cho; câu lỗi đổi thành "Đảo hoặc chuyển khoản thu trước khi huỷ".
- `ghi_khoan_thu`: nhật ký `sau` đủ số, ngày, hình thức, đợt, ghi chú (S1).

**Lô T4 (migration dự kiến 504), chờ phiếu 2.2:**
- `dao_khoan_thu` đổi quyền: chỉ `co_quyen(ct, 'ke_toan.ghi')`.
- Bảng `de_nghi_tien` (mẫu 415), dùng chung cho C-04, C-05, C-06:
  `id`, `he_sinh_thai_id`, `cong_ty_id`, `deal_id`, `loai` (`dao` / `chuyen` / `hoan` / `den`), `khoan_thu_id`, `hoa_don_dich` (chuyển), `so_tien`, `so_giam_hoa_don` (hoàn),
  `ben_chiu` (trống tới khi C-17 có), `ly_do` (≥ 10 ký tự), `nguoi_gui`, `trang_thai` (`cho` / `duyet` / `tu_choi` / `da_lam` / `huy`),
  `nguoi_duyet` (≠ `nguoi_gui`), `tra_loi`, `nguoi_lam`, `khoan_thu_lam` (dòng sinh ra), các mốc giờ. Một đề nghị đang chờ cho mỗi (khoản thu, loại).
- Hàm `gui_de_nghi_tien`, `duyet_de_nghi_tien`, `tu_choi_de_nghi_tien`, `ds_de_nghi_tien(cong_ty)`. Loại `dao` / `chuyen`: kế toán bấm "Làm" là duyệt luôn (thoả thuận "Sale đề nghị, kế toán bấm"). Loại `hoan` / `den`: C-06.
- Báo: gửi → người có `ke_toan.ghi`; xử lý → người gửi. Tin không số tiền.

**Quyền ai làm gì (sau T4).** Sale: "Đề nghị đảo" trên khoản mình báo / ghi. Kế toán: đảo. Giám đốc: đảo nếu được gán `ke_toan.ghi`. Không ai xoá.

**[CHỜ ANH CHỐT] Ai được đảo?** → **phiếu 2.2** (phần "Không ai xoá; sai thì kế toán hoặc giám đốc đảo bút").
- A. Như T0: người có quyền chốt deal (Sale) đảo được, có lý do.
- B. Chỉ kế toán / giám đốc đảo; Sale có nút "Đề nghị đảo".
- C. Như B, đảo trên một ngưỡng cần hai người.
- **Đề xuất: B.** Pháp: người ghi sổ khác người bán. Tình: Sale vẫn sửa được sai của mình qua một nút. Lý: ca 3, 1a. C để sau khi có ngưỡng (phiếu 3.7).

**Kiểm thử.**
- `500_dao_but.test.sql` (T0): UPDATE / DELETE `khoan_thu` bị chặn (kể cả hàm `security definer`); đảo hai lần chặn; đảo dòng đảo chặn;
  sau đảo: `cap_nhat_tt_hoa_don` về `chua_thu` / `thu_mot_phan` đúng; `thieu_thanh_toan`, `tien_du_an`, `tien_cac_du_an`, `chung_tu_doi_tac`, `ds_chung_tu` (cột đã thu, còn nợ), `dot_qua_han_chua_thu` (482) đều trừ đúng;
  huỷ hoá đơn có thu đã đảo hết → được; còn thu → chặn; xoá cứng `chung_tu` có thu → lỗi khoá ngoại.
  **Chéo công ty:** người có quyền chốt ở công ty B không đảo được khoản của D1.
- `504_de_nghi_tien.test.sql` (T4): Sale A gọi `dao_khoan_thu` → 42501; Sale A gửi đề nghị, Kế toán A làm → có dòng đảo, đề nghị `da_lam`; Kế toán B không thấy, không làm được (**chéo công ty**); Sale A2 không gửi được đề nghị trên D1.

**Lui lại.**
- T0: rollback tạo lại `xoa_khoan_thu` (thân 461), bỏ trigger, trả khoá ngoại `cascade`. **Giữ** cột `loai`, `dao_cua_id`, `ly_do` và các dòng âm đã có (chúng vẫn cộng đúng; xoá cột sẽ mất nối đảo). Ràng buộc nới thành `so_tien <> 0`.
- T4: xoá hàm, bảng `de_nghi_tien` (chỉ khi không còn đề nghị `cho`; script liệt kê nếu còn), trả quyền `dao_khoan_thu` như T0.

**Làm được ngay:** T0 làm ngay, không chờ. T4 khi anh trả lời 2.2 B **và** đã có T1 (cần quyền `ke_toan.ghi`).

### C-05. Chuyển khoản thu sang hoá đơn khác

**Giải ca.**
- Ca 11: cọc 21 tr ghi theo v1; khách chốt v3 thì đơn mới 78 tr, cọc vẫn nằm ở hoá đơn v1; "BG-00014 v1 và v3 cùng 'chấp nhận'" (`ca-11.md`).
- Ca 29: ký lại 3 lần, "đã thu 30 tr (38%, không còn 30%)" (`ca-29.md:26`).
- `ke-toan.md` 1a: thu nhầm deal; "trong lúc chờ phát hiện, cổng giao hàng của deal 2 có thể đã mở nhờ tiền của khách A".

**Đã có:** không. Hôm nay chỉ có xoá rồi ghi lại.

**Dữ liệu (lô T4, migration dự kiến 505, sau 504):**
- `khoan_thu` thêm `chuyen_tu_id` (→ `khoan_thu`): dòng mới trỏ dòng gốc. Dòng đảo của gốc ghi lý do "Chuyển sang HD-…".
- Hàm `chuyen_khoan_thu(p_khoan_thu, p_hoa_don_dich, p_ly_do)`, trong một giao dịch:
  1. đảo dòng gốc (như `dao_khoan_thu`);
  2. ghi dòng mới ở hoá đơn đích: cùng số, **ngày khách trả gốc**, hình thức, `ma_giao_dich`, `bao_thu_id`; đợt chọn lại theo hoá đơn đích (mặc định đợt sớm nhất chưa thu đủ);
  3. kiểm: hoá đơn đích chưa huỷ, **cùng công ty**, còn nợ đủ (luật 461); khoá tư vấn cả hai deal theo thứ tự id;
  4. khác deal: lý do bắt buộc, báo Sale hai deal; cùng deal: lý do tự điền.
  Quyền: `ke_toan.ghi`. Đã khớp sao kê thì vẫn chuyển được (cùng một giao dịch ngân hàng), dòng mới mang luôn dấu khớp. Kỳ đã chốt: dòng đảo và dòng mới ghi ngày hôm nay, giữ `ngay_khach_tra` ở cột riêng để không viết lại kỳ.
  Dùng cột `ngay_ghi` thêm ở T0: `ngay` là ngày khách trả, `ngay_ghi` là ngày ghi sổ; chốt kỳ (C-21) xét `ngay_ghi`.
- Đề nghị chuyển: `de_nghi_tien` loại `chuyen` (T4).
- Nối C-08 (bản hiệu lực, đặc tả khác): khi bản mới thành hiệu lực, màn gợi ý "Chuyển N khoản thu sang HD mới" và gọi hàm này cho từng khoản. Không tự chuyển lặng lẽ (thoả thuận S-01).

**[CHỜ ANH CHỐT] Ai chuyển khoản thu, chuyển sang deal khác thế nào?** → phiếu **2.2** (bổ sung theo `danh-muc.md` 3.2) và **2.6 B** ("khoản đã thu chuyển sang hoá đơn mới").
- A. Tự chuyển khi đổi bản hợp đồng, không ai bấm.
- B. Sale đề nghị, kế toán bấm; khác deal bắt lý do, báo hai Sale.
- C. Chỉ kế toán tự làm, không có nút đề nghị.
- **Đề xuất: B** (bốn vai đã thống nhất). Pháp: có người chịu trách nhiệm mỗi lần chuyển. Tình: Sale không phải gọi kế toán. Lý: tiền không đổi chỗ lặng lẽ.
- Câu phụ chưa có trong phiếu: **chuyển sang deal của khách khác** có cần giám đốc không (N-3); **giữa hai công ty** thì cấm (N-8, đề xuất cấm).

**Kiểm thử (`505_chuyen_khoan_thu.test.sql`).**
- Cùng deal (v1 → v3): tổng đã thu của deal không đổi; hoá đơn cũ về 0 thu, huỷ được; hoá đơn mới đúng trạng thái.
- Khác deal (D1 → D2 của Sale A2): D1 giảm, D2 tăng; hai Sale nhận tin; cổng D1 tính lại (`thieu_thanh_toan`).
- Chuyển vượt còn nợ của đích → chặn; chuyển dòng đã đảo → chặn; chuyển dòng đảo → chặn.
- **Chéo công ty:** hoá đơn đích ở công ty B → chặn; Kế toán B chuyển khoản của D1 → 42501.

**Lui lại.** Xoá hàm. Các cặp dòng đã chuyển giữ nguyên (đảo + thu, cộng đúng). Cột `chuyen_tu_id` giữ.

**Làm được ngay khi:** anh trả lời 2.2 B (đã gồm chi tiết "Sale đề nghị chuyển") và có T1. Không chờ C-08: chuyển tay dùng được ngay cho ca 11, 29, 1a.

### C-06. Hoàn tiền, đền khách

**Giải ca.**
- Ca 2: "Cọc 40 tr đã ghi; số định giữ 15 tr, hoàn 25 tr **không có chỗ ghi**"; phát sinh giảm bị chặn "Khách đã trả thì phần giảm là hoàn tiền" (`ca-2.md:22, 29`).
- Ca 17: "Đòi sau khi đã trả đủ thì không giải được: không có đường hoàn tiền" (`ca-17.md`).
- Ca 26: "khách được đền …, nhưng hệ thống đồng thời có một hoá đơn 2 tr 'chưa thu' ở công ty lắp" (`ca-26.md`).
- Ca 24: "khoản nhà xe đền không có chủ nợ". Ca 7: giảm 500k, không ai ghi ai chịu.

**Đã có:** 425 phát sinh giảm (hoá đơn âm), chặn giảm vượt số còn phải thu; 481 báo người chốt tiền khi có giảm. Không có dòng tiền ra cho khách.

**Phân biệt ba việc** (để kế toán và thuế không lẫn):

| Việc | Bản chất | Đường ghi đề xuất |
|---|---|---|
| Hoàn cọc khi huỷ, khách trả thừa | Trả lại tiền khách đã đóng; doanh thu giảm | Giảm hoá đơn (425) + **dòng hoàn** trên sổ thu |
| Giảm giá vì trễ (ca 17) | Giảm doanh thu | Giảm hoá đơn (425); khách đã trả đủ thì thêm dòng hoàn |
| Đền thiệt hại tài sản (ca 26 trầy sàn) | Chi phí bồi thường; doanh thu giữ nguyên | **Khoản chi** trên sổ chi `khoan_chi` (lô T5); bên chịu ghi ở chi phí dự án (C-16, C-17) |

**Dữ liệu (lô T5, migration dự kiến 506–507):**
- Dùng `de_nghi_tien` (T4), loại `hoan` / `den`: số hoàn, số giảm hoá đơn (có thể 0), lý do, `ben_chiu` (bắt buộc khi C-17 có, thoả thuận S-05: "bồi thường phải chọn bên chịu trước khi trình").
- `duyet_de_nghi_tien` cho `hoan` / `den`: người có `ke_toan.duyet`, khác người gửi. Khi duyệt `hoan`:
  nếu `so_giam_hoa_don > 0` thì tạo hoá đơn giảm như 425, **được phép vượt số còn phải thu** đúng bằng số hoàn đã duyệt (chỗ mở duy nhất của 425; thân `ghi_phat_sinh` lấy từ 483).
  Lúc đó công ty "nợ khách": công nợ âm, màn Công nợ hiện "Phải trả lại khách".
- `ghi_hoan_tien(p_de_nghi, p_ngay, p_hinh_thuc, p_ma_giao_dich?, p_tep?)`: người có `ke_toan.ghi`, khi tiền ra thật. Dòng `khoan_thu` loại `hoan`, số âm, trỏ hoá đơn, `de_nghi_id`. Chặn hoàn vượt số đã thu của deal. Đề nghị thành `da_lam`.
- **Sổ chi `khoan_chi`** (migration 507; luật KT5, KT7 của KT v1): `id`, `he_sinh_thai_id`, `cong_ty_id`, `quy_id` (trống tới khi có T7), `ngay` (ngày chi), `ngay_ghi`,
  `so_tien` (> 0; âm chỉ khi đảo), `doi_tuong` (`khach` / `doi_tac` / `ncc` / `khac`), `doi_tuong_id`, `nguon` (`de_nghi_tien` / `chi_phi_du_an` / `don_mua` / `tay`), `nguon_id`,
  `deal_id`, `dao_cua_id` (duy nhất), `ly_do`, `ma_giao_dich`, `tep_id`, `nguoi_tao`. Duy nhất (`nguon`, `nguon_id`) cho dòng không phải đảo. Trigger chặn sửa / xoá như `khoan_thu`.
  Hàm `ghi_khoan_chi`, `dao_khoan_chi`: `ke_toan.ghi`. Đặc tả chi phí trỏ `khoan_chi` khi trả đối tác (`nguon = chi_phi_du_an`); bản này chỉ dùng cho `den` và chi tay.
- Loại `den`: duyệt xong, kế toán ghi `khoan_chi` (`doi_tuong = khach`, `nguon = de_nghi_tien`) khi tiền ra thật; đề nghị thành `da_lam`. Không sinh hoá đơn bán ở thẻ Lắp đặt (thoả thuận L-12, K-06).
- Tờ in "Phiếu chi hoàn tiền" từ dòng hoàn (mẫu 251).
- Không lưu số tài khoản ngân hàng của khách (N-4).

**[CHỜ ANH CHỐT] Hoàn, đền ghi thế nào?** → **phiếu 2.5** (cách ghi), **2.7** (huỷ sau ký, người duyệt), **3.7** (ngưỡng lên anh).
- A. Hoàn và đền đều "giảm hoá đơn + dòng hoàn" trên sổ thu. Một đường, làm ngay được; đền bị tính như giảm doanh thu (sai bản chất bồi thường).
- B. Hoàn và giảm giá đi sổ thu (giảm hoá đơn + dòng hoàn); **đền thiệt hại là khoản chi** (`khoan_chi`, đối tượng khách).
- C. Cả hoàn và đền là khoản chi, đối tượng khách (đúng chữ phiếu 2.5 B). Công nợ khách phải đọc thêm sổ chi; mọi hàm tính "đã thu" phải trừ thêm sổ chi.
- **Đề xuất: B.** Pháp: đúng bản chất cho kế toán thuế (bồi thường không phải giảm giá); cần kế toán xác nhận. Tình: ca 2, 17 làm được ngay, khách được hoàn đúng. Lý: một sổ thu (KT1), công nợ tự đúng. Lệ: khớp docs/13 TT1-T4 luật 3 ("hoàn một phần = hai bút").
- **Lệch chữ với phiếu 2.5 B** ("Đền khách, hoàn tiền là khoản chi"): B ở đây giữ hoàn trên sổ thu (giấy in vẫn là "phiếu chi"). Đề nghị sửa phiếu 2.5 hoặc anh chọn C.
- Người duyệt (phiếu 2.7): **giám đốc công ty bán, khác người đề nghị** (đề xuất của phiếu, đồng ý). Ngưỡng lên anh: phiếu 3.7 B, anh điền số. Chưa có số thì mọi khoản dừng ở giám đốc.

**Kiểm thử (`506_hoan_tien.test.sql`).**
- Ca 2 dựng lại: hoá đơn 100, đã thu 40; đề nghị giảm 85 + hoàn 25; Sale A tự duyệt → chặn; Giám đốc A duyệt → hoá đơn giảm −85, công nợ −25; Kế toán A ghi hoàn 25 → công nợ 0; `tien_du_an`: doanh thu 15, đã thu 15.
- Ca 17 sau trả đủ: giảm 5 + hoàn 5 → công nợ 0.
- Hoàn vượt đã thu → chặn. Hoàn không có đề nghị đã duyệt → chặn. Giám đốc tự gửi rồi tự duyệt → chặn.
- Đền: duyệt xong không có dòng `khoan_thu`, không có hoá đơn ở công ty lắp; ghi chi → một dòng `khoan_chi`; ghi chi lần hai cùng đề nghị → chặn (khoá duy nhất).
- `khoan_chi`: UPDATE / DELETE bị chặn; đảo hai lần chặn.
- **Chéo công ty:** Giám đốc B duyệt đề nghị của D1 → 42501; Quản đốc X, điều phối công ty lắp không thấy đề nghị và số hoàn.

**Lui lại.** Chạy được khi không còn đề nghị `hoan` / `den` ở `cho` hoặc `duyet` chưa làm (script liệt kê). Xoá hàm; trả thân `ghi_phat_sinh`. Dòng hoàn và hoá đơn giảm đã ghi giữ nguyên.
`khoan_chi` (507): rollback chỉ chạy khi bảng **rỗng**; có dòng thì không xoá bảng (là chứng từ tiền), chỉ xoá hàm ghi.

**Làm được ngay khi:** anh trả lời 2.5, 2.7 (người duyệt) và có T1, T4. Ngưỡng (3.7) không chặn lô: chưa có số thì mọi khoản lên giám đốc.
Đặc tả chi phí (trả đối tác) chờ 507 có rồi mới trỏ `khoan_chi`.

### C-10. Hoá đơn: người mua riêng, tách hoá đơn, số hoá đơn điện tử

**Giải ca.**
- Ca 18: "Bảng `chung_tu` không có cột người mua; tờ in lấy khách và MST của **deal**" (`ca-18.md:18`).
- Đường vòng qua phát sinh: "**Thuế chỉ còn 6 tr thay vì 10 tr**; doanh thu trước thuế bị đội lên 4 tr" (`ca-18.md:23`).
- "Ngoài đời, kế toán sẽ xuất hoá đơn điện tử ở phần mềm khác; QLCV-2 không khớp với hoá đơn thật" (`ca-18.md:28`).

**Đã có:** dòng chứng từ mang thuế từng dòng (`chung_tu_dong.thue`); tờ in ghi "Chứng từ nội bộ" (251). `chuyen_chung_tu` (191): mỗi đơn chỉ một hoá đơn còn hiệu lực.

**Dữ liệu (lô T6, migration dự kiến 508–509):**
- `chung_tu` thêm: `mua_ten`, `mua_mst`, `mua_dia_chi`, `mua_email` (trống = lấy khách của deal như nay); `so_hddt`, `ky_hieu_hddt`, `ngay_hddt`.
  Duy nhất (`cong_ty_id`, `ky_hieu_hddt`, `so_hddt`) khi có số.
- `chung_tu_dong` thêm `dong_goc_id` (dòng của đơn mà dòng hoá đơn chép từ) để kiểm "mỗi dòng đơn nằm trong đúng một hoá đơn còn hiệu lực".
- Đơn hàng cũng có bốn cột người mua: Sale ghi lúc chốt; hoá đơn chép từ đơn.
- Hàm:
  - `tach_hoa_don(p_don, p_nhom jsonb)`: mỗi nhóm = danh sách dòng + người mua (+ hạn); tạo một hoá đơn mỗi nhóm; dòng chép đúng thuế, chiết khấu; mọi dòng phải có mặt đúng một lần. Quyền `ke_toan.ghi` (hoặc `kiem_quyen_tien(…,'chot')` trước khi có T1).
  - `chuyen_chung_tu` (thân 191): đơn → hoá đơn vẫn một hoá đơn như nay; nếu đơn đã có hoá đơn tách thì báo "Đơn đã tách hoá đơn".
  - `ghi_nguoi_mua(p_chung_tu, p_du_lieu)`: Sale (quyền chốt deal) khi hoá đơn chưa có số hoá đơn điện tử; kế toán luôn được.
  - `ghi_so_hddt(p_hoa_don, p_so, p_ky_hieu, p_ngay)`: `ke_toan.ghi`. Sau khi có số: `sua_chung_tu`, huỷ, đổi người mua bị chặn (T11); muốn đổi thì lập điều chỉnh (C-07, đặc tả khác).
  - Mẫu in (251): in người mua của hoá đơn, số và ký hiệu hoá đơn điện tử nếu có.
  - Đợt thanh toán vẫn theo deal; cổng không đổi (tính theo deal).

**[CHỜ ANH CHỐT] Hoá đơn tách, tên công ty khác, hoá đơn điện tử** → **phiếu 2.8** và Q-KT7.
- A. Như nay: một đơn một hoá đơn, người mua = khách deal.
- B. Người mua + MST riêng từng hoá đơn, tách được; QLCV-2 **không** phát hành hoá đơn điện tử, kế toán ghi tay số vào.
- C. Như B, và phát hành hoá đơn điện tử từ QLCV-2 (cần khoá dịch vụ ngoài, đổi biến môi trường: trình riêng).
- **Đề xuất: B** (như phiếu). Pháp: thuế đúng trên từng hoá đơn. Tình: khách có hoá đơn đúng tên. Lý: phần mềm hoá đơn đã có. Phiếu 2.8 B còn đề nghị đổi chữ "Hoá đơn" thành "Chứng từ bán hàng"; giữ chữ cũ vẫn được.
- Câu phụ chưa có trong phiếu: **khoá hoá đơn đã có số hoá đơn điện tử** (N-6); **người mua là cá nhân khác khách** có lưu địa chỉ, email không (N-7, dữ liệu cá nhân).

**Kiểm thử (`508_tach_hoa_don.test.sql`).**
- Ca 18 dựng lại: đơn 2 dòng (60 + 40, VAT 10%) tách hai hoá đơn, người mua khác nhau: tổng thuế = 10 tr, tổng = 110 tr; tờ in mỗi hoá đơn đúng người mua.
- Bỏ sót một dòng / một dòng ở hai hoá đơn → chặn. Huỷ một hoá đơn tách (chưa thu) rồi tách lại dòng đó → được.
- Số hoá đơn điện tử trùng trong công ty A → chặn; trùng ở công ty B → được. Sau khi có số: sửa, huỷ → chặn.
- Khoản thu, công nợ, cổng của deal không đổi khi tách (tổng như trước).
- **Chéo công ty:** Kế toán B ghi số, đổi người mua hoá đơn D1 → 42501; Quản đốc X không đọc được người mua, MST (mọi hàm thẻ Sản xuất không trả các cột mới).

**Lui lại.** Trả thân `chuyen_chung_tu`, `sua_chung_tu`, mẫu in; xoá hàm mới.
**Mất dữ liệu nếu xoá cột** (người mua, số hoá đơn điện tử): rollback xuất các cột này ra một bảng lưu `chung_tu_hddt_luu` trước khi xoá, không xoá thẳng. Hoá đơn đã tách giữ nguyên (nhiều hoá đơn một đơn vẫn đọc được).

**Làm được ngay khi anh trả lời 2.8 B:** phần người mua + số hoá đơn điện tử (508) làm trước, tách hoá đơn (509) sau. Không cần chờ T1 nếu tạm cho người có quyền chốt deal làm.

### C-21. Đối soát, quỹ, chốt kỳ, xuất thuế

**Giải ca.**
- Ca 9 bước 5: "Không có quỹ, không có tài khoản ngân hàng, không nhập được sao kê. Kế toán phải mở ngân hàng bên ngoài" (`ca-9.md`).
- `danh-muc.md` mục 2: ca 9 vẫn **một phần** dù có đủ chức năng (sao kê); ca 18 một phần (hoá đơn điện tử thật ở phần mềm thuế).

**Đã có:** không. KT v1 đã thiết kế (KT7, KT8, KT9, KT12, KT15; bảng `quy_tien`, `ky_ke_toan`). Bản này chỉ chia nhỏ và nối với C-03, C-05.

**Dữ liệu (lô T7, migration dự kiến 510–513):**
- **510 Quỹ:** `quy_tien` như KT v1 (tiền mặt / ngân hàng, mặc định một mỗi công ty, số dư đầu, ngày số dư đầu). `khoan_thu.quy_id` (dòng cũ trống = "chưa gắn quỹ"); `bao_thu` chọn quỹ khi xác nhận.
  `so_quy(quy, tu, den)`: số dư đầu + thu (+ hoàn âm) − `khoan_chi` (507). Quỹ tiền mặt âm → cảnh báo. Kiểm quỹ: dòng điều chỉnh có lý do (KT8).
- **511 Đối soát sao kê:** bảng `sao_ke_dong` (quỹ, ngày, số tiền, nội dung, mã giao dịch ngân hàng, tệp nguồn, người nhập, `khoan_thu_id` khi khớp, người khớp, lúc khớp).
  Nhập tệp CSV / Excel (tải lên, xử lý ở backend, không giữ tệp gốc). Gợi ý cặp: cùng số tiền, ngày lệch ≤ 3, khoản "khách báo" đang chờ ưu tiên.
  Bấm "Khớp" với khoản báo đang chờ = xác nhận C-03 luôn. Bỏ khớp: lý do. Đã khớp thì không đảo (T12).
- **512 Chốt kỳ:** `ky_ke_toan` (công ty, tháng, `chot_luc`, `chot_boi`, `mo_lai_luc`, `mo_lai_boi`, `ly_do_mo`). Trigger: ghi `khoan_thu`, xác nhận `bao_thu`, tạo / huỷ hoá đơn có **ngày ghi sổ** trong kỳ đã chốt → chặn (T13). Chốt: `ke_toan.chot_ky`; mở lại: giám đốc (Q-KT9), lý do.
- **513 Xuất tệp:** `xuat_ke_toan(cong_ty, ky, loai)` trả dòng thu, hoá đơn (cả người mua, MST, số hoá đơn điện tử), công nợ; backend chuyển thành CSV theo mẫu phần mềm thuế (Q-KT8). Danh sách bị cắt thì báo "chưa đầy đủ" (Móng K11). Nhật ký XUAT (T14).
- Không nối API ngân hàng, không giữ khoá ngoài (CLAUDE.md 2.8).

**[CHỜ ANH CHỐT]** (đều đã có trong phiếu):
- **Phiếu 5.1**: duyệt Đợt nào của KT v1. Đề xuất của phiếu là **B** (Đợt 0 + Đợt 1). Bản này đề nghị gộp vào câu 5.1: B phủ 510 (quỹ) và 513 (xuất tệp thu + công nợ); 511, 512 thuộc C (Đợt 2 KT v1).
- **Q-KT6** sao kê: A tải tệp [đề xuất] · B API ngân hàng (trình riêng: khoá ngoài, biến môi trường).
- **Q-KT8** phần mềm thuế, mẫu tệp: cần một tệp mẫu từ kế toán thật. Chưa có thì xuất CSV cột chuẩn (ngày, số, người mua, MST, trước thuế, thuế, tổng, đã thu).
- **Q-KT9** chốt kỳ: kế toán chốt trước ngày 10 tháng sau, mở lại cần giám đốc [đề xuất phiếu].
- **Q-KT13** số dư đầu quỹ: nhập tay [đề xuất phiếu]. **Q-KT14** giữ chứng từ: không có nút xoá.

**Kiểm thử (`510`–`513_*.test.sql`).**
- Số dư quỹ = đầu + thu − hoàn; tiền mặt âm → cảnh báo.
- Nhập sao kê, gợi ý đúng cặp; khớp với khoản báo đang chờ → khoản thu được tạo; đã khớp đảo → chặn; bỏ khớp rồi đảo → được.
- Chốt tháng 11: ghi thu ngày ghi sổ trong tháng 11 → chặn; đảo hôm nay (tháng 12) khoản của tháng 11 → được; mở lại không phải giám đốc → chặn.
- Tổng tiền trong tệp xuất = tổng sổ thu cùng kỳ.
- **Chéo công ty (bắt buộc, kênh xuất dữ liệu):** Kế toán B xuất kỳ của công ty A → 42501; tệp công ty A không có dòng công ty B dù cùng hệ sinh thái; Kế toán B không thấy `sao_ke_dong`, quỹ của A; không khớp được dòng sao kê A với khoản thu B.
- Backend: route xuất tệp kiểm token người dùng (không khoá service-role), trả 403 khi hàm trả 42501.

**Lui lại.** 510: bỏ cột `quy_id`, xoá `quy_tien` (số dư đầu nhập lại được). 511: xoá `sao_ke_dong` (nhập lại được từ tệp ngân hàng); khoản thu đã tạo do khớp giữ nguyên. 512: xoá trigger và `ky_ke_toan` (= mở mọi kỳ; ghi rõ trong PR). 513: xoá hàm, route.

**Làm được ngay khi:** anh trả lời 5.1 B → 510, 513 (phần thu + công nợ). 5.1 C + Q-KT6 → 511. 5.1 C + Q-KT9 → 512. Q-KT8 chỉ đổi mẫu cột, không chặn 513.

---

## 4. Hiện thực hoá (màn hình, luồng)

- **Trang Kế toán** `/ke-toan` thay mục "Sắp có" (`frontend/src/lib/phanHe.js:72`, `:108`); khai báo đường dẫn + mục menu trong `phanHe.js` và mô tả màn trong `backend/src/ai/kien-thuc/huong-dan.json` (thiếu thì test backend đỏ, CLAUDE.md 4).
  Thẻ trang, thêm dần theo lô: **Việc cần làm** (khoản khách báo chờ, đề nghị đảo / chuyển / hoàn chờ, hoá đơn chưa có số hoá đơn điện tử) · **Công nợ** (dùng lại `ChungTuDs` kiểu `cong_no`) · **Sổ tiền deal** · **Sổ quỹ** · **Đối soát** · **Chốt kỳ** · **Xuất tệp**.
  Mỗi file màn ≤ 400 dòng; bộ lọc là nút + hộp thoại `HopLoc` (`docs/05-quy-tac-giao-dien.md`).
- **Trên deal** (khối chứng từ, `KhoiChungTu.jsx`): nút "Khách báo đã trả" (Sale) thay "Ghi khoản thu" sau 2.2 B; dòng khoản chờ có nhãn "Chờ kế toán"; "Xoá" thành "Đảo" / "Đề nghị đảo"; "Đề nghị chuyển", "Đề nghị hoàn"; tab "Sổ tiền".
- **Hoá đơn:** ô người mua, nút "Tách hoá đơn", ô số hoá đơn điện tử (kế toán).
- **Điểm dừng duyệt:** xác nhận thu (kế toán), đảo / chuyển (kế toán), hoàn / đền (giám đốc ≠ người đề nghị), mở lại kỳ (giám đốc).
- **Người dự phòng:** quản trị gán `ke_toan.ghi` cho người thứ hai (thường giám đốc) khi kế toán nghỉ. Không có đường tự động (người dự phòng chung là C-36, phiếu 3.4).
- **AI:** chỉ dẫn tới trang Kế toán, không đọc số (phiếu 7.1 A). Tắt AI thì mọi việc vẫn chạy.

## 5. Báo cáo hoá

- **Nhật ký đủ trường** cho: báo thu, xác nhận, từ chối, ghi thu, đảo, chuyển, đề nghị (gửi / duyệt / từ chối / làm), hoàn, ghi người mua, ghi số hoá đơn điện tử, tách hoá đơn, khớp / bỏ khớp, chốt / mở kỳ, xuất tệp, mỗi lần kế toán xem tiền.
- **KPI tự tính:** khoản báo quá hạn xác nhận (KPI 1); số đảo mỗi tháng theo người ghi; số hoàn và tổng hoàn theo tháng (chỉ kế toán, giám đốc thấy).
- **Cảnh báo khi hỏng âm thầm:**
  - khoản báo chờ quá 1 ngày làm việc (thợ nền, báo giám đốc);
  - công nợ âm (phải trả lại khách) quá 7 ngày chưa ghi hoàn;
  - deal có tổng thu ≠ tổng khoản thu gốc − đảo + chuyển (kiểm hằng đêm, chỉ báo quản trị);
  - quỹ tiền mặt âm; tổng tệp xuất ≠ tổng sổ; hoá đơn đã thu đủ quá 30 ngày chưa có số hoá đơn điện tử.
- **Hỏng âm thầm bao lâu thì có người biết?** Khoản báo: 1 ngày làm việc. Công nợ âm: 7 ngày. Lệch sổ: 1 đêm.

## 6. Sửa chữa hoá

- Hằng tháng kế toán xem danh sách đảo và từ chối theo người ghi: người hay nhập sai thì sửa hướng dẫn, không phạt.
- Mỗi lần giám đốc duyệt hoàn / đền vượt ngưỡng, hoặc ngoại lệ, ghi lý do; quý xem lại ngưỡng (phiếu 3.7), đổi là phát hành luật mới (Móng K8), không sửa code.
- Hạn 1 ngày làm việc (T4), ngưỡng 7 ngày công nợ âm: hôm nay ghi trong hàm (dòng `shortcut:`); khi K8 (368) gộp thì chuyển thành luật có phiên bản.
- Mỗi kỳ đối chiếu tổng thu, hoá đơn với phần mềm kế toán thuế; lệch thì ghi lý do, sửa mẫu xuất.

## 7. Chia lô, thứ tự, điều kiện bắt đầu

Mỗi lô một PR. PR đi lần lượt (CLAUDE.md 2.2). Số dự kiến **500–519**, đã ghi vào ghi chú chung của nhóm phiên để phiên khác tránh.

| Lô | Chức năng | Migration dự kiến | Bắt đầu khi | SIẾT / NỚI | Cổng thêm |
|---|---|---|---|---|---|
| **T0** | C-04 phần 1 (đảo thay xoá, chặn sửa / xoá, khoá ngoại), C-02 phần nhật ký đủ số | 500 | **Ngay**, không chờ anh (luật TT1-T4 [duyệt]; phiếu 5.1 A) | SIẾT: không ai xoá được thu | Codex |
| **T1** | C-01 | 501 | Anh trả lời **2.3 B** | **NỚI**: kế toán thấy tiền cả công ty | Codex + test chéo công ty |
| **T2** | C-02 | 502 | **2.3 B** + **N-1** | NỚI (đọc lịch sử tiền) | Codex + test chéo công ty |
| **T3** | C-03 | 503 | **2.2 B** (+ T1 để có người xác nhận) | SIẾT: Sale không ghi thẳng | Codex |
| **T4** | C-04 phần 2, C-05, bảng `de_nghi_tien` | 504, 505 | **2.2 B** + T1 | SIẾT (Sale mất nút đảo) | Codex + chéo công ty (chuyển) |
| **T5** | C-06 + sổ chi `khoan_chi` | 506, 507 | **2.5**, **2.7** + T4 | Thêm đường tiền ra | Codex |
| **T6** | C-10 | 508, 509 | **2.8 B** | NỚI nhẹ (người mua, MST trên hoá đơn) | Codex + chéo công ty |
| **T7** | C-21 | 510–513 | **5.1 B** (510, 513); **5.1 C** + Q-KT6 / Q-KT9 (511, 512) | Kênh xuất tệp | Codex + chéo công ty (bắt buộc) |
| — | dự phòng | 514–519 | | | |

**Anh trả lời câu nào thì mở lô nào:**
- Không cần câu nào: **T0**.
- 2.3 B → T1. Thêm N-1 → T2.
- 2.2 B (đã có 2.3 B) → T3, T4.
- 2.5 + 2.7 (đã có 2.2 B) → T5. Thêm 3.7 → ngưỡng lên anh trong T5.
- 2.8 B → T6 (độc lập, làm song song được với T3–T5 vì khác hàm; vẫn PR lần lượt).
- 5.1 B → T7 phần 510, 513. 5.1 C + Q-KT6 → 511. Q-KT9 → 512.

**Thứ tự đề xuất:** T0 → T1 → T3 → T4 → T2 → T6 → T5 → T7.
Lý do: T1 là điều kiện cho mọi việc của kế toán (ca 1, 9, 10 không bắt đầu được nếu thiếu); T3 chặn tiền ảo mở cổng (ca 6, 9, 19); T5 chờ thêm câu và sổ chi.

**Trước mỗi lô:** lấy nhánh mới, kiểm số migration chưa ai dùng (`ls database | grep '^5'` ở mọi nhánh đang mở), lấy thân hàm mới nhất theo bảng ở mục 0, chạy PGlite đủ (0 test lỗi, 0 migration lỗi), ghi SHA vào thân PR (CLAUDE.md 2.4, 3).
**Không chạy trên CSDL thật.** Áp migration lên CSDL dev / thật là việc trình anh từng lần (CLAUDE.md 2.8; memory: migration mới hỏi lại trước khi áp).

## 8. Chỗ nối với đặc tả khác

| Đặc tả khác | Nối ở đâu | Ai làm |
|---|---|---|
| Hợp đồng – báo giá – giá (`hop-dong-bao-gia.md`; C-08, C-18) | C-05 cung cấp `chuyen_khoan_thu`; C-08 gọi khi đổi bản hiệu lực | Đặc tả hợp đồng gọi hàm, không tự chuyển thu |
| **C-07 hoá đơn "Điều chỉnh" trỏ gốc** | `hop-dong-bao-gia.md` dòng 21 ghi C-07 thuộc đặc tả tiền; danh sách việc của bản này **không có** C-07. T11 (đổi hoá đơn đã có số) và C-06 (giảm hoá đơn) cần nó | **Phiên chủ chọn người nhận.** Đề xuất: thêm vào bản này một lô sau T4 (hàm nhỏ trên 425: hoá đơn giảm có `goc_id` + trạng thái "Điều chỉnh") |
| Chi phí – bên chịu – phân xử (`chi-phi-ben-chiu.md`; C-16, C-17) | `de_nghi_tien.ben_chiu` dùng tập bên BC1 của đặc tả đó. **Bản này định nghĩa `khoan_chi`** (507); đặc tả chi phí giữ `chi_phi_du_an` (khoản phải trả) và trỏ `khoan_chi` khi trả. Họ dùng `ke_toan.xem` của C-01 | Hai đặc tả khớp chữ ký `khoan_chi` trước khi viết migration |
| Quyền giữa công ty – dự phòng (C-33, C-36, 1.2) | Dòng "Cọc: đã / chưa xác nhận" cho xưởng đọc trạng thái từ C-03. Tiêu đề deal bỏ SĐT (C-32) thì bỏ được bước ẩn số ở `ds_chung_tu` | Đặc tả quyền |
| Giao nhận – lắp – bảo hành (C-13, C-26) | "Khách báo + ảnh UNC" làm căn cứ xin mở cổng (C-13) đọc `bao_thu`. Đợt gắn lần lắp (C-26) không đổi khoản thu | Đặc tả giao nhận |
| Nhánh `not-tien` 480–483 (chưa gộp) | Thân `sua_chung_tu`, `luu_dot_tt`, `bao_nguoi_chot_tien`, `ghi_phat_sinh` lấy từ đó nếu gộp trước | Người viết lô T1, T5, T6 |

## 9. Kiểm chứng (xong khi)

- Mỗi luật T1–T14 có test SQL đỏ trước, xanh sau. Mỗi hàm đọc tiền có sẵn (mục 0) có test lại sau T0 (dòng âm) và T3 (khoản báo không lọt).
- Test chéo công ty cho T1, T2, T4 (chuyển), T6, T7. Thiếu là CHẶN.
- Test backend: route đảo, báo thu, xác nhận, xuất tệp trả 403 khi hàm trả 42501; `huong-dan.json` có mô tả trang Kế toán.
- `npm --prefix frontend run build` qua; màn mới ≤ 400 dòng.
- Thân PR đủ 6 mục CLAUDE.md 2.4; soát phiên mới + Codex 0 CHẶN trên commit cuối.

---

## 10. Câu cần anh chốt

### 10.1 Đã có trong phiếu (`../nghien-cuu/phieu-trinh-anh-hung.md`)

| Câu phiếu | Chức năng | Đề xuất của bản này | Lệch với phiếu? |
|---|---|---|---|
| **2.3** Kế toán xem tiền cả công ty | C-01, C-02 | B | Không |
| **2.2** Ai ghi tiền, có xoá không | C-03, C-04, C-05 | B + hạn 1 ngày làm việc, Sale "đề nghị đảo", "đề nghị chuyển" | **Có:** phiếu viết "khớp sao kê", nên là "kế toán xác nhận" (tiền mặt không có sao kê) |
| **2.6** Bản hiệu lực | C-05 | B (thu chuyển qua kế toán bấm, không tự động) | Không |
| **2.5** Tách tiền ra / vào | C-06 | B của bản này: hoàn trên sổ thu, đền là khoản chi | **Có:** phiếu 2.5 B gộp hoàn và đền thành "khoản chi" |
| **2.7** Huỷ sau ký, người duyệt | C-06 | Giám đốc công ty bán, khác người đề nghị | Không |
| **3.7** Ngưỡng lên anh | C-06 | B, anh điền số | Không |
| **2.8** Hoá đơn tách, người mua, HĐĐT | C-10 | B | Không |
| **5.1** + Q-KT6, Q-KT8, Q-KT9, Q-KT13, Q-KT14 | C-21 | 5.1 B (510, 513); 511, 512 theo 5.1 C | Không |

### 10.2 Chưa có trong phiếu (đề nghị thêm)

| # | Câu | Phương án | Đề xuất |
|---|---|---|---|
| **N-1** | Ai đọc **sổ tiền của deal** (lịch sử thu, đảo, sửa đợt, ghi đè cổng)? | A chỉ quản trị (`nhat_ky.xem`) · B người có "Xem giá trị tiền" của deal + kế toán · C chỉ kế toán, giám đốc | **B.** Không lộ số mới; Sale trả lời khách được (ca 19, 3) |
| **N-2** | Công ty **chưa có kế toán** hoặc kế toán vắng: ai xác nhận khoản khách báo? | A quản trị gán `ke_toan.ghi` cho giám đốc · B tự rơi về người chốt tiền (481) · C không ai, chờ | **A.** Một quyền, không đường vòng; giám đốc đã là người nhận tin quá hạn |
| **N-3** | Chuyển khoản thu sang **deal của khách khác** (ghi nhầm): kế toán tự làm hay cần giám đốc? | A kế toán, có lý do, báo hai Sale · B cần giám đốc duyệt | **A.** Sửa nhầm cần nhanh; có nhật ký và hai Sale cùng biết |
| **N-4** | Hoàn tiền: có lưu **số tài khoản khách** trong QLCV-2 không? | A không lưu; đính ảnh UNC chi · B lưu số tài khoản | **A.** Giữ tối thiểu dữ liệu tài chính của khách |
| **N-5** | **Tiền mặt** Sale cầm về: ghi "khách báo" như chuyển khoản, kế toán xác nhận khi nhận tiền nộp quỹ? | A có · B Sale ghi thẳng là đã thu | **A.** Cùng một luật cho mọi hình thức |
| **N-6** | Hoá đơn **đã ghi số hoá đơn điện tử**: khoá sửa / huỷ trong QLCV-2? | A khoá, chỉ điều chỉnh · B vẫn sửa được, có nhật ký | **A.** QLCV-2 phải khớp hoá đơn thật |
| **N-7** | Người mua là **cá nhân khác khách** (người nhà): lưu tên, địa chỉ, email? | A chỉ tên + MST (nếu có) · B đủ tên, địa chỉ, email | **A** trừ khi kế toán cần địa chỉ cho hoá đơn (NĐ 13: giữ tối thiểu) |
| **N-8** | Khách chuyển nhầm vào tài khoản **công ty khác trong hệ sinh thái**: chuyển khoản thu giữa hai công ty? | A cấm; công ty nhận hoàn, công ty đúng thu lại · B cho chuyển có hai kế toán bấm | **A.** Hai pháp nhân, hai sổ |

### 10.3 Việc của phiên chủ (không phải câu cho anh)

- Phiếu 2.2: sửa chữ "khớp sao kê" thành "kế toán xác nhận"; thêm hạn 1 ngày làm việc (đã ghi ở `danh-muc.md` 3.2).
- Phiếu 2.5 B: ghi rõ hoàn đi sổ thu, đền là khoản chi; hoặc để anh chọn giữa hai cách.
- Thêm N-1…N-8 vào phiếu (nhóm 2), hoặc gộp N-2, N-5 vào câu 2.2.

## 11. Giới hạn của bản này

- Không chạy test, không chạy PGlite, không bấm trên dev. Mọi "đã có" dựa trên đọc phần đầu và thân hàm của 086, 191, 461, phần đầu 264, 275, 415, 480–483.
- 480–483 nằm trên nhánh `claude/not-tien-4972a6`, chưa gộp; nếu nhánh đó đổi trước khi gộp thì bảng "thân mới nhất" ở mục 0 phải xem lại.
- Chưa kiểm tên bảng tệp để đính ảnh UNC (C-03), và chưa kiểm hết đường xoá cứng `ban_ghi` (T0 phải kiểm trước khi đổi khoá ngoại).
- Hạn "1 ngày làm việc" chưa có lịch nghỉ lễ; chỉ bỏ Chủ nhật.
- Ngưỡng, hạn, mẫu tệp thuế: đều chờ anh hoặc kế toán thật; số trong bản này là đề xuất.

---

## Bản vẽ Stitch

Project Stitch `8369636615145157416` ("QLCV2 · Đ2-3 Tiền, hợp đồng, giao nhận, quyền"). Danh sách đủ và lý do dùng project riêng: [`../32-stitch-dot2-3.md`](../32-stitch-dot2-3.md). Bản vẽ [đề xuất], chưa ai duyệt giao diện; chưa xem ảnh từng màn.

| Mã | Màn | Id màn | Minh hoạ | Câu phiếu |
|---|---|---|---|---|
| TC1 | Tiền của deal (Sale): sổ tiền, khoản "khách báo / đã xác nhận", "Đề nghị đảo / chuyển" | `83cc7aff7e284098915c4ac1a1127c8b` | C-02, C-03, C-04 | 2.2, 2.3, N-1 |
| TC2 | Kế toán – Việc cần làm: xác nhận khoản báo, đề nghị đảo / chuyển, hoá đơn chưa có số HĐĐT | `ba969e090a194227b112828c0a74fe08` | C-01, C-03, C-04, C-05, C-10 | 2.2, 2.3, 5.1 |
| TC3 | Đề nghị hoàn tiền / đền khách (ba loại, bên chịu, người duyệt ≠ người gửi) | `6c1ae89c1f4749588f4ed2b6ccad1c7c` | C-06 | 2.5, 2.7, 3.7 |
| TC4 | Tách hoá đơn, người mua riêng | `a3fd87e6cb99419ab57c1c0e0798326f` | C-10 | 2.8 |

Hộp duyệt hoàn tiền của giám đốc: màn QC1 (`quyen-giua-cong-ty.md`). **Chưa vẽ:** C-21 (đối soát, quỹ, chốt kỳ, xuất tệp).
