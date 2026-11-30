# 22a — Tiền của một dự án (đợt P5, phần SQL)

Lập 30/11/2026. **[đề xuất]** — đi cùng `docs/22` (chưa ai duyệt). Đụng **tiền** → theo CLAUDE.md 2.5 phải soát rủi ro cao + Codex trước khi gộp.
Mã: `database/286_tien_du_an.sql` — một hàm đọc `tien_du_an(deal)`. Không bảng mới, không chép tiền (TT3 luật 5). Chưa có route, chưa có giao diện.

## 1. Nguồn nào đã có số

Khảo sát mã tới 285 và CSDL dev (chỉ SELECT) ngày 30/11.

| Nguồn | Giữ ở đâu | Tình trạng | Dev có dữ liệu? |
|---|---|---|---|
| Doanh thu, đã thu, còn phải thu | Hoá đơn chưa huỷ của deal (`chung_tu`), `khoan_thu`, `ban_ghi_dot_tt` (086, 191) | **Đã có** | Có (1 hoá đơn, 1 khoản thu, 2 đợt) |
| Mua hàng | `don_mua_dong` gắn `yeu_cau_vat_tu` của thẻ Sản xuất (264, 268) | **Đã có** cột giá | Chưa có dòng nào |
| Phát sinh có phí | `ban_ghi_phat_sinh` (130) | **Đã có** | Chưa có dòng nào |
| Đặt xưởng (giá giao xưởng) | — | **Chưa có.** Thẻ Sản xuất chụp hạng mục với giá = 0 (260); phần Sản xuất không bật chứng từ | — |
| Phí vận chuyển – lắp đặt | — | **Chưa có** cột nào | — |
| Giá vốn dòng hàng (258), xuất kho (264) | `ban_ghi_dong.gia_von`, `kho_phat_sinh` | Có cột, **chưa đưa vào hàm**: cộng cùng đơn mua sẽ đếm một vật tư hai lần. Chờ sổ chi phí `docs/18` 4.3 | — |

## 2. Công thức

- `doanh_thu` = tổng `tong_tien` các hoá đơn chưa huỷ của deal (gồm thuế, khớp công nợ 086). `tien_thue`, `doanh_thu_truoc_thue` trả kèm.
- `da_thu` = tổng khoản thu của các hoá đơn đó. `con_phai_thu` = `doanh_thu` − `da_thu`.
- Chuỗi thẻ = thẻ Sản xuất / Lắp đặt đi ra từ deal qua `ban_ghi_lien_ket`, tối đa 4 cấp, chỉ đi qua thẻ hai phần này (deal nối sang deal khác không tính).
- `chi_phi[]` — mỗi nguồn `{ nguon, so_tien, so_dong, co_du_lieu, bi_an }`, theo thứ tự `dat_xuong`, `mua_hang`, `phi_vc_ld`, `phat_sinh`:
  - `mua_hang` = số lượng × đơn giá các dòng đơn mua gắn yêu cầu vật tư của thẻ trong chuỗi; chỉ đơn đã gửi (bỏ nháp, huỷ).
  - `phat_sinh` = phát sinh có phí trên thẻ Sản xuất / Lắp đặt. Phát sinh có phí **trên chính deal** đã sinh hoá đơn cho khách → nằm trong doanh thu, không cộng vào chi phí.
  - `dat_xuong`, `phi_vc_ld`: luôn `so_tien = null`.
- `tong_chi_phi` = cộng các nguồn có số (null nếu chưa nguồn nào có). `lai_gop` = `doanh_thu_truoc_thue` − `tong_chi_phi`; null khi chưa có hoá đơn hoặc chưa có chi phí nào.
- `thieu_nguon[]` = nguồn không có dòng xem được hoặc có dòng bị ẩn (`bi_an`), thêm `hoa_don` khi deal chưa có hoá đơn. **Còn phần tử = lãi gộp chỉ là tạm tính.** Hôm nay luôn có `dat_xuong`, `phi_vc_ld`.
- Không bịa số (TT5 luật 4): không có thì null, không phải 0.

## 3. Ai xem được

- Cổng vào: đúng hàm `kiem_quyen_tien` của 086 — quyền "Xem giá trị tiền" (`crm.xem_nhay_cam`) **trên deal đó**. Không có → lỗi 42501, không trả số nào.
- Xưởng, đội lắp, mua hàng của xưởng, thành viên chéo công ty (282, chỉ xem / sửa): không qua được cổng → không bao giờ thấy doanh thu, khoản thu.
- Chi phí ở công ty khác chỉ cộng dòng người xem được xem tiền: đơn mua cần `thu_mua.xem` của công ty lập đơn (như 264); phát sinh cần `xem_nhay_cam` của thẻ đó (như 130). Dòng không được xem: không cộng, không đếm, `bi_an = true`.
  → Sale phụ trách deal thường thấy doanh thu nhưng chi phí xưởng là null; người có quyền ở cả hai công ty mới thấy lãi gộp.
- Hàm `stable`, không ghi gì — **không ghi nhật ký XEM** (khác 086). Nếu anh muốn có dấu vết xem tiền dự án thì ghi ở route, hoặc bỏ `stable`.

## 4. Tab "Tiền" nên hiện gì (cho phiên P2)

- Chỉ hiện tab khi gọi hàm không lỗi 42501. Lỗi khác: báo lỗi, không hiện số 0.
- Ba ô: **Doanh thu** (ghi chú "gồm thuế …") · **Đã thu** · **Còn phải thu**. Chưa có hoá đơn (`doanh_thu = null`): hiện "Chưa lập hoá đơn", không hiện 0.
- Bảng **Đợt thanh toán** (tên, số tiền, hạn, đã thu) và **Khoản thu** theo ngày (ngày, số tiền, hình thức, hoá đơn, đợt). Sửa, ghi thu vẫn ở khối Chứng từ của deal.
- Bảng **Chi phí theo nguồn**, bốn dòng cố định. `so_tien = null` → "Chưa có số"; `bi_an = true` → "Không có quyền xem ở công ty khác". Không hiện 0.
- **Lãi gộp**: `thieu_nguon` rỗng → "Lãi gộp"; còn phần tử → "Lãi gộp tạm tính — chưa có: …" (đọc tên từ `thieu_nguon`); `lai_gop = null` → "Chưa đủ số để tính".
- Tên nguồn: `dat_xuong` Đặt xưởng · `mua_hang` Mua hàng · `phi_vc_ld` Phí vận chuyển – lắp đặt · `phat_sinh` Phát sinh có phí · `hoa_don` Hoá đơn.

## 5. Cần anh quyết

| # | Câu hỏi | Mặc định trong mã |
|---|---|---|
| T1 | Giá giao xưởng và phí vận chuyển – lắp đặt ghi ở đâu (cột trên thẻ, hay sổ chi phí `docs/18` 4.3)? | Chưa có → null |
| T2 | Phát sinh có phí trên thẻ xưởng / lắp đặt là chi phí của dự án, đúng không? | Có |
| T3 | Lãi gộp tính trên doanh thu trước thuế? | Có |
| T4 | Xem tiền dự án có cần ghi nhật ký XEM như chứng từ không? | Chưa ghi |
| T5 | Có cộng giá vốn dòng hàng / xuất kho không, và tránh đếm trùng với đơn mua thế nào? | Chưa cộng |

## 5a. Hai hàm gộp cho Tổng quan dự án (docs/23 đợt T3, migration 289, 290)

Route: `GET /api/du-an-gop/vat-tu?cong_ty_id=` và `/tien?cong_ty_id=`. Khối: `components/duAn/tongQuan/KhoiVatTu.jsx`, `KhoiTien.jsx` (props `{ congTyId }`, chưa gắn vào trang).
Hàm trả **null** = người xem không có quyền với khối → khối ẩn. Mỗi hàm có khoá `can_xu_ly[]` — dòng cho hàng đợi "Cần xử lý", hình dạng `{ loai, deal_id, tieu_de, phan, the_id, mo_duoc, nguoi, so_ngay }`.

**`tong_quan_vat_tu(công ty)`** — vật tư của các dự án (deal gốc) thuộc công ty, dù thẻ Sản xuất ở xưởng công ty khác.
- `cho_mua`, `don_mua_tre` (+ `ds_don_mua_tre`), `thieu_vat_tu` (+ `ds_thieu_vat_tu`): dự án còn vật tư chưa về mà hạn hoàn thiện Sản xuất ≤ 3 ngày tới.
- `duoi_muc_ton` luôn null: kho chưa có mức tồn tối thiểu (`chua_co = ["muc_ton"]`).
- Quyền xét từng dòng, không cấp thêm: yêu cầu vật tư cần `thu_mua.xem` của công ty giữ yêu cầu hoặc quyền xem thẻ Sản xuất; đơn mua cần `thu_mua.xem` / `kho.xem` của công ty lập đơn. `bi_an = true` khi còn dòng không được xem.
- **Hệ quả:** người chỉ thuộc công ty bán (không có quyền gì ở xưởng) thấy số 0 + `bi_an`, hoặc khối ẩn. Muốn họ thấy cờ "thiếu vật tư" của xưởng là NỚI quyền — cần anh quyết (T6).
- Dòng `vat_tu_chua_ve`: `so_ngay` = số ngày còn tới hạn hoàn thiện (âm = đã quá).

**`tien_cac_du_an(công ty)`** — gộp các dự án đang chạy mà người xem được xem tiền (quyền `xem_nhay_cam` trên từng deal, như `tien_du_an`).
- Dự án = deal chưa xoá, không huỷ, đã có thẻ Sản xuất / Lắp đặt; đang chạy = còn thẻ mở hoặc còn phải thu.
- `so_du_an`, `so_chua_hoa_don`, `doanh_thu`, `da_thu`, `con_phai_thu`, `dot_qua_han`, `tien_qua_han`, `lap_xong_chua_thu`, `ds_dot_sap_han` (7 ngày tới, ≤ 20).
- Đợt "chưa thu đủ" tính như cổng giao hàng (262): tổng đã thu của deal trừ dần cho các đợt theo thứ tự hạn. Đợt không có hạn không tính.
- Dòng `dot_qua_han` (`so_ngay` = số ngày quá hạn, `ghi_chu` = tên đợt) và `lap_xong_chua_thu` (lắp xong quá 3 ngày; `so_ngay` = số ngày từ lúc lắp xong).
- Không có lãi gộp: chưa đủ nguồn chi phí (mục 1). Không ghi nhật ký XEM (như 286, câu T4).
- Ngưỡng 3 ngày, 7 ngày đang ghi trong hàm; chuyển sang bảng cấu hình khi có (docs/23 mục 4).

Thêm câu cần anh quyết — **T6:** công ty bán có được thấy số vật tư chờ mua / thiếu của xưởng (công ty khác) cho dự án của mình không? Mặc định: không.

## 6. Kiểm

`database/tests/286_tien_du_an.test.sql`: số cộng đúng; Sale không thấy chi phí xưởng; quản đốc (kể cả là thành viên chéo trên deal), mua hàng xưởng, nhân viên không phụ trách, người hệ sinh thái khác đều bị chặn; deal chưa có hoá đơn trả null + `thieu_nguon`.
