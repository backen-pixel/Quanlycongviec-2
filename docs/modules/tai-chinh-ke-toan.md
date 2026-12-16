# Tài chính – Kế toán: đặc tả nháp

Lập 02/12/2026. **Trạng thái: [đề xuất], bản nháp.** Chưa ai duyệt.
Theo CLAUDE.md 2.1 và docs/13 TT5: phần mới phải có đặc tả 6 mục, anh Hùng duyệt rồi mới viết code.
Phần này đụng **tiền**: mọi PR của nó cần thêm Codex 0 CHẶN (CLAUDE.md 2.5). Mọi con số về tiền (ngưỡng, hạn, tỉ lệ) là **luật tiền**: anh phát hành (docs/13 TT1-T3 luật 3).

**Nền xây** (ADR-0001):
- Xây ở QLCV-2, trên những gì đã có: chứng từ bán hàng (086), tiền dự án (286, 298, 299), thu mua – kho (264).
- Làm **kế toán quản trị**, không làm sổ cái pháp lý. Sổ thuế, tờ khai, hoá đơn điện tử để phần mềm kế toán thuế làm (docs/09 mục 2.6; docs/18 dòng 16).
- Luồng người dùng học từ QLCV1 (trang Kế toán). Luật lấy từ docs/13: TT1-T4 (sổ chỉ ghi thêm, bút đảo), TT2 luật 2 và 5 (điểm cọc, thu hai đợt), TT3 luật 5 (dự án không chép tiền), TT7 (AI chỉ đọc).
- Kế hoạch có sẵn: docs/18 "Đợt 4 — Kế toán quản trị" (mục 4.1–4.5). Đặc tả này viết tiếp từ đó.
- Chỗ lệch giữa các nguồn: docs/13 và ADR thắng (CLAUDE.md mục 5).

**Nguồn đã đọc (02/12):**
- QLCV-2: `database/` 011, 015, 050, 086, 130, 191, 192, 251, 254, 258, 262, 264, 276, 286, 290, 298, 299; `backend/src/routes/chungTu.js`; `frontend/src/lib/phanHe.js`, `frontend/src/App.jsx`, `frontend/src/pages/ChungTuDs.jsx`.
- QLCV1 `origin/main` (chỉ đọc): `backend/src/routes/accounting.js`, `backend/src/helpers/accounting*.js`, `backend/src/services/misaService.js`; migration 71, 114, 423, 473, 622, 626, `20261014022731_money_ledger_doi_soat.sql`; trang `frontend/src/pages/Accounting*.jsx`.

---

## 0. Hiện trạng

### 0.1 QLCV-2 đã có gì về tiền (có bằng chứng)

| Việc | Đang có | Bằng chứng |
|---|---|---|
| Báo giá → đơn hàng → hoá đơn, dòng hàng là bản chụp | Một bảng `chung_tu` cho ba loại; `chung_tu_dong`. Số BG/DH/HD đếm theo công ty | `database/086_chung_tu_ban_hang.sql:15`, `:43`; `tao_chung_tu`, `chuyen_chung_tu`, `doi_trang_thai_chung_tu` |
| Chiết khấu tổng, điều khoản, tính tổng | `tinh_tong_chung_tu`; báo giá hết hạn tính lúc đọc | `191_chung_tu_du.sql:28`, `:44` |
| Sửa đơn / hoá đơn sau khi tạo | `sua_chung_tu`: chặn hoá đơn có tổng mới nhỏ hơn số đã thu | `254_sua_chung_tu.sql:10` |
| Đợt thanh toán của deal | `ban_ghi_dot_tt` (tên, số tiền, hạn); `luu_dot_tt` | `086:59`, `:214` |
| Khoản thu | `khoan_thu` gắn **một hoá đơn**, chọn đợt nếu có; hình thức `tien_mat` / `chuyen_khoan` / `khac`. `ghi_khoan_thu` chặn thu vượt số còn nợ, ghi `nhat_ky`. Hoá đơn tự sang `chua_thu` → `thu_mot_phan` → `da_thu` (`cap_nhat_tt_hoa_don`) | `086:69`, `:240`, `:151` |
| Xoá khoản thu | `xoa_khoan_thu` **xoá cứng** dòng thu, ghi `nhat_ky` DELETE. API `DELETE /chung-tu/thu/:id` | `086:268`; `backend/src/routes/chungTu.js:132` |
| Công nợ phải thu | Công nợ = tổng hoá đơn − đã thu. Màn "Công nợ" là danh sách hoá đơn còn nợ (`/modules/crm/debts`). Theo khách: `chung_tu_doi_tac`, cột "Còn nợ" ở `ds_doi_tac` | `frontend/src/App.jsx:110`; `frontend/src/pages/ChungTuDs.jsx:21`; `192_khach_cong_no.sql:9`, `:53` |
| Phát sinh có phí | Sinh một hoá đơn riêng, vào công nợ deal | `130_hanh_trinh_phat_sinh.sql:10–13` |
| Kiểm đợt đã thu đủ | `thieu_thanh_toan`: đã thu trừ dần theo đợt đến hạn. Cổng giao (262) đang **chặn** theo tiền | `262_lap_dat_ban_giao.sql:36`; xem Q-LĐ1 ở `docs/modules/lap-dat-van-chuyen.md` |
| Giá vốn | `gia_von` trên `hang_hoa`, `ban_ghi_dong`, `chung_tu_dong`. Lãi gộp dòng hàng tính ở giao diện | `258_gia_von.sql:9–11` |
| Thu mua, phải trả gốc | `nha_cung_cap`, `don_mua`, `don_mua_dong`, `nhan_hang_don_mua`. Chưa có "đã chi" cho đơn mua | `264_thu_mua_kho.sql:18`, `:44`, `:82`, `:424` |
| Kho | Sổ `kho_phat_sinh` ghi thêm, trigger `chan_sua_so_kho` chặn sửa / xoá. Giá xuất bình quân gia quyền di động | `264:97`, `:117–119` |
| Tiền một dự án | `tien_du_an(deal)`: doanh thu, đã thu, còn phải thu, chi phí theo 4 nguồn, lãi gộp tạm tính, `thieu_nguon`. Không chép tiền, không bảng mới | `286_tien_du_an.sql:17`; thân mới nhất `299_thu_mua_tu_bao_gia.sql:153` |
| Nguồn chi phí dự án | `mua_hang` (đơn mua đã gửi), `phat_sinh` (có phí, trên thẻ SX / LĐ), `phi_vc_ld` (= giá trị thẻ Lắp đặt, từ 298). **`dat_xuong` luôn null** (chưa có cột giữ giá giao xưởng) | `299:173–189`; `docs/22a-tien-du-an.md:15`, `:27` |
| Tiền nhiều dự án | `tien_cac_du_an(công ty)`: doanh thu, đã thu, còn phải thu, đợt quá hạn, đợt sắp hạn 7 ngày, "lắp xong chưa thu". Không có lãi gộp | `290_tien_cac_du_an.sql:18`; khối `frontend/src/components/duAn/tongQuan/KhoiTien.jsx` |
| Mẫu in có khoản thu | Tờ in hoá đơn có danh sách khoản thu, đã thu | `251_mau_in_cong_ty.sql:42–43` |
| Quyền xem tiền | Quyền thẻ `<phần>.xem_nhay_cam` "Xem giá trị tiền", ghi nhật ký mỗi lần xem. `kiem_quyen_tien(thẻ, 'sua' / 'chot')`: đọc cần `xem_nhay_cam`; đơn, hoá đơn, khoản thu cần thêm `chot` | `015_ban_ghi_module.sql:22`; `086:98` |
| Quyền theo công ty | Mẫu `kiem_quyen_ct`, `nguoi_co_quyen` (thu mua, kho) | `264:159`, `:165` |
| Vai trò nhóm Kế toán | Cột `phan_he` của vai trò đã nhận giá trị `ke_toan` | `276_phan_he_vai_tro.sql:9–11` |
| Lương | `ky_luong`, `phieu_luong` (011); tách nhiệm, `nhat_ky_tien` ghi giá trị cũ / mới (050); sửa 6 lỗi (350) | `011_nghi_phep_bang_luong.sql:1–8`; `050_tach_nhiem_luong.sql:84` |
| Trang Kế toán | **Chưa có.** Trang chủ ghi "Sắp có" | `frontend/src/lib/phanHe.js:71–72`, `:108` |
| AI đọc tiền | **Không.** Công cụ AI không đọc khoản thu, công nợ, tiền dự án | không có kết quả khi tìm `khoan_thu`, `tien_du_an`, `con_no` trong `backend/src/ai/` |

**Chưa có:** sổ chi, quỹ tiền mặt / tài khoản ngân hàng, phải trả (NCC, xưởng, đơn vị lắp), đối soát sao kê, chốt kỳ, dòng tiền, xuất tệp cho phần mềm thuế, hoá đơn điện tử.

**Lệch luật đã thấy:**
- `xoa_khoan_thu` xoá cứng. Trái docs/13 TT1-T4 luật 2 ("không xoá cứng tiền") và luật 3 ("tiền sai thì ghi bút đảo") [duyệt].
- `khoan_thu` không có trigger chặn sửa / xoá (khác `kho_phat_sinh` ở 264).
- `chung_tu.ban_ghi_id` và `khoan_thu.chung_tu_id` là `on delete cascade` (`086:19`, `:71`). Nếu có đường xoá cứng thẻ thì mất luôn tiền. Cần kiểm (Đợt 0, V3).
- Ai ghi khoản thu: hôm nay là người có quyền "chốt" của deal. docs/13 TT2 luật 2 viết "kế toán ghi phiếu thu đợt cọc". Xem Q-KT1.

### 0.2 QLCV1 có gì (người dùng đang quen)

| Việc | QLCV1 | Bằng chứng (`Q1:` = repo cũ, `origin/main`) |
|---|---|---|
| Trang Kế toán | Bảng deal theo trạng thái tiền, chi tiết tiền một deal, việc cần làm | `Q1:frontend/src/pages/AccountingDashboard.jsx`, `AccountingDealDetail.jsx`; `Q1:backend/src/helpers/accountingChecklist.js` |
| Phải thu theo tuổi nợ | 4 khoảng: 0–30, 31–60, 61–90, trên 90 ngày; "chưa rõ ngày" | `Q1:backend/src/helpers/accountingChecklist.js`; `AccountingReceivablesPage.jsx` |
| Tài khoản ngân hàng | Nhiều tài khoản mỗi công ty, một tài khoản mặc định | `Q1:database/423_accounting_bank_accounts_payment_stages.sql` |
| Ghi thu | Đợt thanh toán + lịch sử thực thu; chống ghi trùng (khoá theo deal, chặn trùng 60 giây) | `Q1:backend/src/routes/accounting.js:820`; `Q1:backend/src/helpers/paymentIdempotency.js` |
| Sổ chi phí | `cost_entries` + nhóm + công thức; nguồn tự động / tay; huỷ bằng cờ `is_void`. Gần như trống (docs/18 dòng 41) | `Q1:database/622_cost_hub.sql` |
| Giá vốn tách khỏi vật tư | Nhóm "Giá vốn" riêng, không gộp nguyên vật liệu | `Q1:database/626_cost_nhom_gia_von.sql` |
| Hoá đơn điện tử | Phát hành qua MISA meInvoice. Khoá API nằm trong tệp cấu hình | `Q1:backend/src/services/misaService.js`; `Q1:database/71_misa_integration.sql` |
| Vai Kế toán | Xem CRM, SX, VC; sửa phần Kế toán | `Q1:database/473_accounting_role.sql` |
| Xuất tệp | Xuất CSV danh sách deal kế toán | `Q1:backend/src/routes/accounting.js:160` |

**Bài học từ QLCV1:**
- **Hai sổ thu lệch nhau** (`payment_records` và `crm_deal_payments`). Phải viết hàm đối soát 6 loại lệch (A–F) để tìm dòng trùng (`Q1:database/20261014022731_money_ledger_doi_soat.sql`). → QLCV-2 giữ **một sổ thu**.
- Số dẫn xuất (đã thu, còn nợ) chép ở nhiều bảng, lệch nhau (docs/18 dòng 41). → Tính lúc đọc.
- Sổ chi phí làm xong nhưng không ai ghi. → Ghi tự động từ nguồn có sẵn trước, dòng tay sau.
- Khoá MISA nằm trong tệp. → Không giữ khoá ngoài trong tệp hay commit (CLAUDE.md 2.8).

---

## 1. Tư tưởng hoá

**Mục tiêu:** biết đúng **tiền đang ở đâu**: khách còn nợ bao nhiêu, mình còn nợ ai, mỗi dự án lãi thật bao nhiêu. Không thay phần mềm kế toán thuế.

**KPI** (chỉ chọn một: số 1):
1. **Tiền phải thu quá hạn**: tổng số tiền và số ngày quá hạn bình quân, theo công ty.
2. **Dự án có lãi gộp đủ nguồn**: tỉ lệ dự án đã đóng thi công mà `thieu_nguon` rỗng.
3. **Khoản thu chưa đối soát quá 7 ngày**: số dòng (chuyển khoản chưa khớp sao kê).

**Ranh giới (không vượt):**
- Không sổ cái, không tờ khai thuế, không tự phát hành hoá đơn điện tử ở các đợt này.
- Xưởng, đội lắp, vai ngoài không thấy giá bán, tiền cọc, công nợ khách (TT1-T3 luật 6).
- Lương ở phần Lương. Kế toán chỉ thấy tổng chi lương của kỳ đã chốt, không thấy phiếu từng người (TT1-T3 luật 7). Xem Q-KT10.
- AI chỉ đọc, không ghi thu chi, không gửi nhắc nợ cho khách (TT7).
- Không chuyển dữ liệu thu chi cũ từ QLCV1 trong các đợt này (CLAUDE.md 2.8).

**Chủ dữ liệu:** Kế toán của từng công ty. Hội sở tổng chỉ xem (TT1-T3 luật 10).

**Quyết định cần người (nặng về tình):** đảo một khoản thu, duyệt chi trên ngưỡng, chốt kỳ, mở lại kỳ, xoá nợ khó đòi.

## 2. Công thức hoá (luật "nếu … thì …")

| # | Luật | Nhãn | Hôm nay |
|---|---|---|---|
| KT1 | **Một sổ thu duy nhất** là `khoan_thu`. Không thêm bảng thu thứ hai | [đề xuất, docs/18 4.2] | Đúng |
| KT2 | Khoản thu sai thì **ghi bút đảo** (số âm, trỏ dòng gốc, lý do bắt buộc, mỗi dòng đảo một lần, ngày đảo = ngày làm). Không xoá, không sửa | docs/13 TT1-T4 luật 2, 3 [duyệt] | **Trái**: `xoa_khoan_thu` xoá cứng |
| KT3 | Hoàn tiền cho khách = một khoản thu âm có lý do, trỏ hoá đơn | docs/13 TT1-T4 luật 3 [duyệt] | Chưa có |
| KT4 | Công nợ phải thu = hoá đơn chưa huỷ − đã thu. **Tính lúc đọc**, không lưu. Tuổi nợ tính từ hạn hoá đơn (không có hạn thì từ ngày hoá đơn), 4 khoảng như QLCV1 | docs/13 TT1-T4 luật 7 [duyệt]; khoảng: [đề xuất] | Có số nợ (086, 192); chưa có tuổi nợ |
| KT5 | **Sổ chi** ghi thêm, không sửa (trigger như `chan_sua_so_kho`). Mỗi dòng có nguồn; khoá (nguồn, dòng nguồn) để ghi lặp không nhân đôi | [đề xuất, docs/18 4.3] | Chưa có |
| KT6 | Phải trả = giá trị đã nhận − đã chi. NCC: đơn mua đã nhận hàng. Xưởng: giá giao xưởng (chờ đặc tả Sản xuất v0.3). Đơn vị lắp: phí VC–LĐ | [đề xuất, docs/18 4.4] | Chưa có |
| KT7 | Mỗi khoản thu / chi gắn **một quỹ** (tiền mặt hoặc một tài khoản ngân hàng). Số dư quỹ = số dư đầu + thu − chi, tính lúc đọc | [đề xuất] | Chưa có |
| KT8 | Kiểm quỹ tiền mặt lệch thì ghi dòng điều chỉnh có lý do (như `kiem_ke_kho`). Quỹ tiền mặt không được âm | [đề xuất] | Chưa có |
| KT9 | **Đối soát**: khoản thu chuyển khoản được kế toán đánh dấu "khớp sao kê" (người, giờ, mã giao dịch ngân hàng). Đã khớp thì không đảo được nếu không bỏ khớp trước | [đề xuất]; cách lấy sao kê: Q-KT6 | Chưa có |
| KT10 | Một khoản thu chỉ gắn một hoá đơn; không thu vượt số còn nợ | [PM, theo code 086] | Có (`ghi_khoan_thu`) |
| KT11 | Chi trên ngưỡng cần người duyệt khác người đề nghị. Ngưỡng là luật tiền có phiên bản (K8) | [CHỜ ANH CHỐT] Q-KT5 | Chưa có |
| KT12 | **Chốt kỳ tháng**: sau khi chốt, không ghi vào kỳ đó; sai thì đảo ở kỳ đang mở | docs/13 TT1-T4 luật 3 [duyệt]; ai chốt: Q-KT9 | Chưa có |
| KT13 | Lãi gộp dự án = doanh thu trước thuế − chi phí các nguồn. Còn nguồn thiếu thì ghi "tạm tính", không coi là 0 | docs/13 TT5 luật 4; [PM, theo code 286] | Có (`tien_du_an`) |
| KT14 | Đợt 2 vào công nợ ngay khi nghiệm thu; không có đợt 3, phát sinh sau lắp cộng vào nợ đợt 2 | docs/13 TT2 luật 5 [mặc định 21/11] | Một phần: 290 báo "lắp xong chưa thu" |
| KT15 | Xuất tệp cho phần mềm thuế theo kỳ: thu, chi, hoá đơn, công nợ. Chỉ xuất, **không nhận ghi ngược** | docs/09 mục 2.6; định dạng: Q-KT8 | Chưa có |
| KT16 | Hoá đơn điện tử không phát hành từ QLCV-2. Kế toán ghi tay số hoá đơn điện tử vào hoá đơn đã có | [CHỜ ANH CHỐT] Q-KT7 (= Q-E3 docs/18) | Chưa có |
| KT17 | Nhắc nợ gửi **nội bộ** (Sale, kế toán). AI chỉ soạn nháp tin cho khách, người bấm gửi | docs/13 TT7 luật 6 [duyệt] | Chưa có |
| KT18 | Chứng từ tiền lưu đủ thời hạn luật định (Luật Kế toán 2015, NĐ 174/2016: 5–10 năm tuỳ loại; **cần kế toán xác nhận**). Không có nút xoá | Hợp pháp | Một phần (thiếu KT2) |

## 3. Số hoá (dữ liệu, quyền)

Tên bảng, cột dưới đây là **đề xuất**. Mỗi bảng mới: `he_sinh_thai_id`, `cong_ty_id` NOT NULL, khoá ngoại ghép theo công ty, RLS bật, không policy (chỉ qua hàm, như 086 và 264), `revoke` anon / authenticated (docs/13 TT1-T4 luật 8).

**Thêm vào cái đã có:**
- `khoan_thu` thêm: `quy_id`; `dao_cua_id` (trỏ dòng gốc, duy nhất); `ly_do`; `doi_soat_luc`, `doi_soat_boi`, `ma_giao_dich`. Đổi check `so_tien > 0` thành "khác 0, âm chỉ khi có `dao_cua_id` hoặc là hoàn tiền". Trigger chặn sửa / xoá.
- `chung_tu` (hoá đơn) thêm `so_hddt` (số hoá đơn điện tử ghi tay, KT16).

**Bảng mới:**
- `quy_tien`: loại `tien_mat` | `ngan_hang`, tên, ngân hàng, số tài khoản, mặc định (một mỗi công ty), đang dùng, số dư đầu, ngày số dư đầu. Học từ QLCV1 423.
- `nhom_chi`: danh mục nhóm chi của công ty. Tách "Giá vốn" khỏi "Nguyên vật liệu" (bài học QLCV1 626).
- `khoan_chi` (sổ chi, ghi thêm): quỹ, ngày, số tiền (âm khi đảo), nhóm, đối tượng (`ncc` / `cong_ty` xưởng / `don_vi_lap` / `luong_ky` / `khac`), nguồn (`don_mua` / `the_sx` / `the_ldvc` / `phat_sinh` / `ky_luong` / `tay`), `nguon_id`, deal gốc nếu có, `dao_cua_id`, lý do, người tạo, người duyệt (KT11). Khoá duy nhất (nguồn, `nguon_id`, phần) cho dòng tự động.
- `ky_ke_toan`: công ty, tháng, `chot_luc`, `chot_boi`.
- Ngưỡng duyệt chi, hạn thanh toán mặc định, mốc nhắc nợ: để trong **bảng luật có phiên bản** (Móng K8, 596). K8 chưa gộp thì chặn an toàn: chưa có luật thì không bật duyệt chi tự động (docs/13 TT5 luật 4).

**Hàm (đề xuất):** `dao_khoan_thu`, `ghi_khoan_chi`, `dao_khoan_chi`, `doi_soat_khoan_thu`, `bo_doi_soat`, `kiem_quy`, `chot_ky_ke_toan`, `phai_thu_tuoi_no(công ty)`, `phai_tra(công ty)`, `so_quy(quỹ, từ, đến)`, `dong_tien(công ty, từ, đến)`, `xuat_ke_toan(công ty, kỳ, loại)`. `tien_du_an` đọc thêm sổ chi cho nguồn `dat_xuong` và dòng chi tay.

**Quyền mới (theo công ty, cách làm như 264):** `ke_toan.xem`, `ke_toan.ghi` (thu, chi, đảo), `ke_toan.doi_soat`, `ke_toan.duyet_chi`, `ke_toan.chot_ky`, `ke_toan.xuat`. Vai mẫu "Kế toán" (nhóm `ke_toan`, đã có ở 276). Giữ quyền thẻ `xem_nhay_cam` cho tiền một deal. Cách hai loại quyền gặp nhau: Q-KT2.

**Ai được gì** (đề xuất; Q-KT1, Q-KT2, Q-KT3 có thể đổi bảng này):

| Việc | Sale (PM) | Kế toán | Giám đốc công ty | Hội sở tổng | Mua hàng | Xưởng / đội lắp |
|---|---|---|---|---|---|---|
| Lập hoá đơn, đợt thanh toán | ✔ (đã có) | ✔ | ✔ | — | — | — |
| Ghi khoản thu | ✔ (đã có) | ✔ | ✔ | — | — | — |
| Đảo khoản thu (lý do) | — | ✔ | ✔ | — | — | — |
| Đối soát sao kê | — | ✔ | — | — | — | — |
| Ghi khoản chi | — | ✔ | ✔ | — | đề nghị chi đơn mua | — |
| Duyệt chi trên ngưỡng | — | — | ✔ | — | — | — |
| Chốt kỳ / mở lại kỳ | — | chốt | mở lại | — | — | — |
| Xem phải thu | deal mình | cả công ty | cả công ty | xem gộp | — | — |
| Xem phải trả, sổ quỹ | — | ✔ | ✔ | xem gộp | NCC (đã có giá đơn mua) | — |
| Xem lãi gộp dự án | Q-KT3 | ✔ | ✔ | xem gộp | — | — |
| Xuất tệp | — | ✔ | ✔ | — | — | — |

## 4. Hiện thực hoá (màn hình, luồng)

1. **Trang Kế toán** `/ke-toan`, thay mục "Sắp có" ở `frontend/src/lib/phanHe.js:72`, `:108`. Khai báo trang trong `phanHe.js` và mô tả màn trong `backend/src/ai/kien-thuc/huong-dan.json` (CLAUDE.md mục 4). Mỗi file màn ≤ 400 dòng; bộ lọc là nút + hộp thoại `HopLoc`.
2. Các thẻ (tab) của trang:
   - **Việc cần làm:** hoá đơn quá hạn; lắp xong chưa thu (290); đơn mua đã nhận chưa ghi chi; thu chuyển khoản chưa đối soát; dự án chưa có hoá đơn.
   - **Phải thu:** theo khách / theo deal, 4 khoảng tuổi nợ, bấm vào ra chi tiết tiền deal. Dùng lại màn Công nợ (`ChungTuDs` kiểu `cong_no`).
   - **Phải trả:** theo NCC / xưởng / đơn vị lắp, tuổi nợ, nút "Ghi chi".
   - **Sổ quỹ:** chọn quỹ, thu chi theo ngày, số dư; nút "Kiểm quỹ".
   - **Đối soát:** danh sách thu chuyển khoản chưa khớp; nhập tệp sao kê (Q-KT6) để gợi ý cặp khớp; người bấm "Khớp".
   - **Lãi gộp dự án:** dùng `tien_du_an` từng dự án; nhãn "tạm tính" khi còn thiếu nguồn.
   - **Dòng tiền:** xem mục 5.
   - **Xuất tệp:** chọn kỳ, loại; báo "chưa đầy đủ" khi danh sách bị cắt (Móng K11).
   - **Cài đặt:** quỹ, nhóm chi, chốt kỳ.
3. **Trên thẻ deal** (khối "Báo giá · Đơn · Hoá đơn" đã có): nút "Xoá khoản thu" đổi thành "Đảo" (hỏi lý do).
4. **Luồng chi đơn mua:** Mua hàng nhận hàng (264) → đơn hiện ở Phải trả → kế toán ghi chi → đơn mua có "đã trả / còn nợ".
5. **AI:** chỉ dẫn tới trang Kế toán, không đọc số tiền (mặc định của Q-E5, docs/18). Tắt AI mọi việc vẫn chạy.

## 5. Báo cáo hoá

- **Dòng tiền thực:** thu − chi theo tuần / tháng, theo quỹ, từ sổ thu và sổ chi.
- **Dòng tiền dự kiến:** tiền vào = đợt thanh toán có hạn chưa thu (cách trừ dần như `thieu_thanh_toan`); tiền ra = phải trả có hạn. 4 tuần tới.
- **Lãi gộp theo tháng:** gộp các dự án đóng thi công trong tháng, tách "đủ nguồn" và "tạm tính".
- **Nhật ký đủ các việc:** ghi thu, đảo thu, ghi chi, đảo chi, đối soát, bỏ đối soát, kiểm quỹ, chốt kỳ, mở lại kỳ, xuất tệp (ai, kỳ nào).
- **Cảnh báo khi hỏng âm thầm:**
  - quỹ tiền mặt âm;
  - tổng thu trong tệp xuất khác tổng sổ thu cùng kỳ;
  - dự án lãi gộp âm;
  - đơn mua đã nhận quá 30 ngày chưa ghi chi.

## 6. Sửa chữa hoá

- Mỗi bút đảo, mỗi lần mở lại kỳ là một dòng nhật ký có lý do. Hằng tháng kế toán xem lại danh sách đảo để thấy chỗ hay nhập sai.
- Mỗi kỳ đối chiếu tổng thu, chi, công nợ với phần mềm kế toán thuế. Lệch thì ghi lý do, sửa luật xuất nếu cần.
- Ngưỡng duyệt chi, hạn thanh toán, mốc nhắc: xem lại mỗi quý; đổi là phát hành phiên bản luật mới (K8), không sửa code.

## 7. Kiểm chứng (xong khi)

- Mỗi luật KT1–KT18 có test SQL ở `database/tests/`: đỏ trước, xanh sau.
- Test sổ không sửa được: sửa / xoá `khoan_thu`, `khoan_chi` bị chặn; đảo hai lần bị chặn.
- **Test chéo công ty** (thiếu là CHẶN, CLAUDE.md 2.5): kế toán công ty A không thấy thu chi, công nợ, quỹ, tệp xuất của công ty B. Xuất tệp là kênh đưa dữ liệu ra ngoài một công ty.
- Test xưởng / đội lắp không thấy công nợ khách, lãi gộp.
- Mọi PR: Claude soát phiên mới + **Codex 0 CHẶN** trên commit cuối.
- Không sửa thân 5 hàm chờ pkmax-bit (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`; CLAUDE.md 2.3).

---

## 8. Ba danh sách

### 8.1 Dùng lại được (không viết lại)

| Cái có sẵn | Dùng cho |
|---|---|
| `chung_tu`, `chung_tu_dong`, `tinh_tong_chung_tu`, `sua_chung_tu` (086, 191, 254) | Hoá đơn là gốc của phải thu |
| `khoan_thu`, `ghi_khoan_thu`, `cap_nhat_tt_hoa_don` (086) | Sổ thu duy nhất (KT1), thêm cột quỹ, đảo, đối soát |
| `ban_ghi_dot_tt`, `luu_dot_tt` (086); cách trừ dần của `thieu_thanh_toan` (262) | Dòng tiền dự kiến, tuổi nợ theo đợt |
| `ds_chung_tu` + màn Công nợ `/modules/crm/debts` (`ChungTuDs.jsx`) | Tab Phải thu |
| `chung_tu_doi_tac`, cột "Còn nợ" ở `ds_doi_tac` (192) | Phải thu theo khách |
| `ban_ghi_phat_sinh` có phí → hoá đơn (130) | Phát sinh vào công nợ, không cần đường riêng |
| `gia_von` (258) | Nguồn giá vốn của lãi gộp |
| `nha_cung_cap`, `don_mua`, `don_mua_dong`, `nhan_hang_don_mua` (264) | Gốc của phải trả NCC |
| `chan_sua_so_kho` (264) | Mẫu trigger chặn sửa sổ thu, sổ chi |
| `kiem_quyen_ct`, `nguoi_co_quyen` (264) | Mẫu quyền theo công ty `ke_toan.*`, báo người có quyền |
| `kiem_quyen_tien`, quyền `xem_nhay_cam` (015, 086) | Cổng tiền theo thẻ |
| `tien_du_an` (286 → 298 → 299), `tien_cac_du_an` (290), `KhoiTien.jsx` | Lãi gộp dự án, việc cần làm "lắp xong chưa thu" |
| Mẫu in hoá đơn có khoản thu (251) | Thêm số tài khoản quỹ mặc định lên tờ in |
| `ky_luong`, `phieu_luong` (011, 050, 350) | Tổng chi lương theo kỳ đã chốt (nguồn `ky_luong`) |
| `phan_he = 'ke_toan'` của vai trò (276) | Vai mẫu "Kế toán" |
| Móng K5 (587), K7 (595), K8 (596), K11 (590) — **chưa gộp** | Nhật ký không xoá, chống ghi trùng khi bấm "Ghi thu" hai lần, luật có phiên bản, danh sách có trần |

### 8.2 Phải trình anh Hùng

Xem bảng câu hỏi ở mục 10. Thêm các **hành động** luôn trình anh (CLAUDE.md 2.8), kể cả khi PR đã gộp:
- chạy migration của phần này trên CSDL thật;
- phát hành luật tiền: ngưỡng duyệt chi, hạn thanh toán mặc định, mốc nhắc nợ;
- giữ khoá API ngân hàng hoặc hoá đơn điện tử ở nơi chạy thật (đổi biến môi trường);
- chuyển số dư hoặc lịch sử thu chi từ QLCV1 sang;
- bật gửi nhắc nợ tự động cho khách.

### 8.3 Chia đợt

**Đợt 0. Vá cho đúng luật đã duyệt (không chờ duyệt đặc tả).** Lý do làm ngay: lưu chứng từ tiền là phần hợp pháp; docs/14 mục 2 cho phép vá hợp pháp khi Móng chưa xong. Một migration, số trống tiếp của dải người làm (docs/15 mục 2). Cổng: Codex.

| # | Việc | Luật |
|---|---|---|
| V1 | `xoa_khoan_thu` thay bằng `dao_khoan_thu`: ghi dòng âm trỏ dòng gốc, lý do bắt buộc, mỗi dòng đảo một lần. Nút "Xoá" trên giao diện đổi thành "Đảo". Route `DELETE /chung-tu/thu/:id` bỏ | KT2 |
| V2 | Trigger chặn sửa / xoá `khoan_thu` (như `chan_sua_so_kho`) | KT2, KT18 |
| V3 | Kiểm mọi đường xoá cứng `ban_ghi`, `chung_tu`. Có thì chặn khi thẻ có hoá đơn hoặc khoản thu; đổi `on delete cascade` sang RESTRICT | KT18; docs/13 TT1-T4 luật 2 |

Lưu ý V1: `cap_nhat_tt_hoa_don`, `tien_du_an`, `tien_cac_du_an`, `thieu_thanh_toan`, `chung_tu_doi_tac` đang cộng `so_tien`. Dòng âm cộng thẳng là đúng, nhưng phải có test cho từng hàm.

**Đợt 1. Nhìn được tiền (sau khi anh duyệt đặc tả).** Chủ yếu đọc, rủi ro thấp; có cửa đọc danh sách ngay PR đầu (docs/13 TT5 luật 2).
- Quyền `ke_toan.*`, vai mẫu Kế toán.
- `quy_tien`; khoản thu gắn quỹ; tờ in hiện tài khoản mặc định.
- Trang Kế toán: Việc cần làm, Phải thu (tuổi nợ), Lãi gộp dự án, Sổ quỹ (chỉ thu).
- Xuất tệp thu + công nợ (CSV) cho phần mềm thuế.
- Ghi tay số hoá đơn điện tử (nếu anh chọn KT16).

**Đợt 2. Sổ chi và đối soát.**
- `nhom_chi`, `khoan_chi`; ghi chi tự động từ đơn mua đã nhận, phí VC–LĐ, phát sinh có phí; dòng chi tay.
- Phải trả theo NCC / đơn vị lắp; phải trả xưởng khi đặc tả Sản xuất v0.3 được duyệt.
- `tien_du_an` đọc sổ chi (lấp nguồn `dat_xuong`).
- Đối soát sao kê (nhập tệp); kiểm quỹ tiền mặt.
- Dòng tiền thực + dự kiến; chốt kỳ tháng; xuất tệp chi.

**Để sau:** duyệt chi theo ngưỡng (cần K8 gộp + anh phát hành ngưỡng); hoá đơn điện tử qua API; kết nối API ngân hàng; AI đọc số tiền (Q-E5); bảo hành và hoàn tiền nhiều bút.

**Rủi ro chung:**
- `tien_du_an` đã bị định nghĩa lại 3 lần (286, 298, 299). Ai sửa tiếp phải lấy thân mới nhất (299), không thì mất nguồn mà không báo lỗi (docs/15 mục 2).
- Phần mềm chưa chạy thật, chưa có CSDL thử riêng (CLAUDE.md 2.8): chỉ test trên PGlite.

## 9. Nhãn câu hỏi liên quan ở tài liệu khác

- Q-LĐ1 (`docs/modules/lap-dat-van-chuyen.md`): cổng giao có xét tiền không. Ảnh hưởng `thieu_thanh_toan`.
- Q2 (docs/09), Q-E3, Q-E5 (docs/18): phần mềm thuế, hoá đơn điện tử, AI đọc tiền. Gộp vào Q-KT7, Q-KT8 dưới đây.
- Q3 (docs/09): cách tính giá vốn kho. 264 đang dùng bình quân gia quyền di động (mặc định).

## 10. Câu hỏi cho anh Hùng

| # | Câu hỏi | Đề xuất | Ảnh hưởng |
|---|---|---|---|
| Q-KT1 | Ai ghi khoản thu? docs/13 TT2 viết "kế toán ghi phiếu thu cọc"; hôm nay người có quyền chốt deal (Sale) ghi được | Giữ như hôm nay để không chậm việc. Kế toán đối soát với sao kê (KT9). Chỉ kế toán, giám đốc được đảo | KT2, KT9, bảng ai được gì |
| Q-KT2 | Kế toán xem tiền theo **công ty** (mọi deal của công ty mình) hay theo **từng thẻ** như hôm nay? | Theo công ty, chỉ công ty mình; thấy tên khách và MST, không thấy SĐT; mỗi lần xem ghi nhật ký | Quyền `ke_toan.xem` |
| Q-KT3 | Sale có thấy **giá vốn và lãi gộp** không? Hôm nay ai có "Xem giá trị tiền" của deal là thấy (258, 286) | Tách quyền "Xem giá vốn / lãi gộp" riêng. Sale chỉ thấy doanh thu, đã thu, còn nợ | Lãi gộp, giá vốn |
| Q-KT4 | Chính sách công nợ: hạn trả đợt 2 sau nghiệm thu bao nhiêu ngày? Nhắc nội bộ lúc nào? Có tính lãi trả chậm không? | Hạn = ngày nghiệm thu + N ngày (anh đặt N). Nhắc Sale và kế toán lúc quá 3, 7, 15 ngày. Không tính lãi. AI chỉ soạn nháp nhắc khách | KT4, KT14, KT17 |
| Q-KT5 | Chi bao nhiêu thì cần người duyệt? Ai duyệt? | Dưới ngưỡng kế toán tự ghi. Trên ngưỡng giám đốc công ty con duyệt, khác người đề nghị. Ngưỡng do anh phát hành | KT11 |
| Q-KT6 | Lấy sao kê ngân hàng thế nào: kế toán tải tệp lên, hay nối API ngân hàng? | Tải tệp trước. API là đổi môi trường và giữ khoá ngoài, trình riêng | KT9, Đợt 2 |
| Q-KT7 | QLCV-2 có phát hành **hoá đơn điện tử** (như MISA meInvoice ở QLCV1) không? | Không ở các đợt này. Phát hành ở phần mềm hoá đơn, kế toán ghi tay số hoá đơn điện tử vào QLCV-2 | KT16 |
| Q-KT8 | Công ty đang dùng phần mềm kế toán thuế nào (MISA, Fast…)? Nhận tệp dạng gì? | Xuất CSV / Excel theo mẫu nhập của phần mềm đó. Cần một tệp mẫu từ kế toán | KT15 |
| Q-KT9 | Ai chốt kỳ tháng, chốt sau ngày bao nhiêu? Mở lại kỳ cần ai? | Kế toán chốt trước ngày 10 tháng sau. Mở lại cần giám đốc công ty, có lý do | KT12 |
| Q-KT10 | Lương vào sổ chi thế nào? | Một dòng tổng chi lương mỗi kỳ đã chốt, không tên từng người. Kế toán muốn xem phiếu từng người thì cần quyền riêng tư nhân viên (đã có) | Ranh giới, nguồn `ky_luong` |
| Q-KT11 | Giá giao xưởng (xưởng là công ty riêng, ADR-0003) ghi ở đâu? Đang chờ đặc tả Sản xuất v0.3 | Trong lúc chờ: kế toán ghi khoản chi tay gắn thẻ Sản xuất. Khi v0.3 duyệt thì sổ chi lấy tự động | KT6, nguồn `dat_xuong` |
| Q-KT12 | Hội sở tổng có xem gộp tiền các công ty con không? | Có, chỉ đọc (theo TT1-T3 luật 10 "thu tiền" thuộc vòng đơn hàng hội sở được xem) | Quyền xem gộp |
| Q-KT13 | Số dư đầu kỳ của quỹ và công nợ cũ ở QLCV1: nhập tay hay chuyển dữ liệu? | Nhập tay số dư đầu từng quỹ. Công nợ cũ ở lại QLCV1 tới khi có kế hoạch chuyển dữ liệu riêng (2 vòng diễn tập, anh duyệt) | Đợt 1 |
| Q-KT14 | Thời hạn lưu chứng từ tiền: theo luật nào, bao lâu? | Kế toán xác nhận mốc (5 hoặc 10 năm tuỳ loại). Trong lúc chờ: không có nút xoá | KT18 |
| Q-KT15 | Xoá nợ khó đòi: có cho không, ai duyệt? | Có, ghi bút giảm nợ có lý do, giám đốc công ty duyệt, hai người | Để sau |
