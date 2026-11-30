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

## 6. Kiểm

`database/tests/286_tien_du_an.test.sql`: số cộng đúng; Sale không thấy chi phí xưởng; quản đốc (kể cả là thành viên chéo trên deal), mua hàng xưởng, nhân viên không phụ trách, người hệ sinh thái khác đều bị chặn; deal chưa có hoá đơn trả null + `thieu_nguon`.
