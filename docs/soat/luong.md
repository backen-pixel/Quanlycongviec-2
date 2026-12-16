# Soát nhóm LUỒNG / HẠN / NHẮC / CRM — nhánh `viec/pkmax-bit`

- Commit soát: `13e116d` (thư mục có sẵn một thay đổi chưa commit ở `database/130_hanh_trinh_phat_sinh.sql` — ngoài phạm vi, không đụng).
- Phiên soát: phiên mới, chỉ đọc. Không sửa code, không migration, không commit, không chạm CSDL dev.
- Phạm vi: migration 400, 401, 403, 405, 410, 415, 416, 417, 420, 421, 422, 465, 485, 486, 488, 489 (file chính, `_rollback.sql`, test);
  đọc thêm 487 (leo thang đề nghị — cùng nhóm nhắc) và các đường gọi liên quan (269 `chuyen_buoc`, 110 `chuyen_lead_noi_bo`, 191/481 chứng từ, 253 sinh việc mẫu).
  Backend: `backend/src/luong/thoChayNen.js`, `routes/hanThe.js`, `routes/duAn.js` (sổ, quyền), `routes/banGhi.js` (chuyển cột, không người giữ).
  Frontend: `lib/thangDeal.js` (`canLyDoLui`), `ChiTietBanGhi.jsx`, `ModulePage.jsx`, `ThanhHangLoat.jsx`, `KhoiChungTu.jsx`.

## Bằng chứng đã chạy (PGlite 0.5.16)

| Lần chạy | Kết quả |
|---|---|
| Toàn bộ test SQL trên `13e116d` | `208 đạt / 0 lỗi / 208 test; 0 migration lỗi` |
| `zz_soat_luong_1` (488 + 489) | đạt = **tái hiện** cả hai lỗi (assert viết theo hướng "lỗi có thật") |
| `zz_soat_luong_2` (485) | đạt = **tái hiện** Lead nhảy thẳng vào giữa Deal lọt chặn |
| Chạy từng `_rollback.sql` trong phạm vi ở trạng thái HEAD (mỗi bản một giao dịch rồi ROLLBACK) | 15/16 chạy được; 465 lỗi khi chạy một mình (xem G5), chạy sau 493 rollback thì được |

Các file `database/tests/zz_soat_luong*.test.sql` đã **xoá** sau khi chạy.

## 5 hàm chung (CLAUDE.md 2.3)

Không migration nào trong phạm vi `create or replace` / `drop` / `alter` 5 hàm `ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`
(thân mới nhất vẫn ở 269 / 110). 485, 486 dùng trigger đúng như ghi chú. → **Không CHẶN theo 2.3.**
Lưu ý: trigger 485 / 486 có đổi **hành vi** của `chuyen_buoc` và `chuyen_lead_noi_bo` (chặn thêm) mà không đổi thân — xem C2, G1.

---

## CHẶN

### C1. **CHẶN** — 489: lách "bắt lý do khi chuyển báo giá hết hạn" bằng bước "Chấp nhận" thường ngày
- File: `database/489_bao_gia_het_han.sql:38` (chỉ kiểm `bao_gia_het_han(c.loai, c.trang_thai, c.han)`), `database/191_chung_tu_du.sql:44-47`
  (`bao_gia_het_han` chỉ đúng khi trạng thái `nhap` / `da_gui`), `database/086_chung_tu_ban_hang.sql` `doi_trang_thai_chung_tu` (báo giá chỉ cần quyền `sua`).
- Kịch bản hỏng: báo giá đã gửi, hết hạn hôm qua. Khách gọi "đồng ý". Sale chọn trạng thái **Chấp nhận** ở khối Chứng từ
  (`frontend/src/components/module/khoi/KhoiChungTu.jsx:31` cho chọn `chap_nhan`) — chỉ cần quyền sửa, không cần quyền chốt, không bị hỏi gì.
  Sau đó người chốt bấm "Lập đơn": `bao_gia_het_han(...)` = false vì trạng thái đã là `chap_nhan` → **không bắt lý do, không ghi nhật ký,
  không dòng thời gian**, giao diện cũng không hiện nhãn "Hết hạn" nữa. Đây là luồng thường gặp nhất (khách chấp nhận → lập đơn), nên siết của 489 gần như không bao giờ kích.
  Dính tiền: đơn lập theo giá cũ đã hết hiệu lực mà không ai biết.
- Bằng chứng: `zz_soat_luong_1` — NV (không có `crm.chot`) `doi_trang_thai_chung_tu(bg, 'chap_nhan')` trên báo giá hạn `current_date - 3` → thành công;
  QT `chuyen_chung_tu(bg)` **không lý do** → trả id đơn; không có dòng bình luận "Chuyển báo giá …". Test 488 hiện có không phủ đường này.
- Đề xuất sửa nhỏ nhất: trigger `before update of trang_thai on chung_tu`: khi `new.loai = 'bao_gia' and new.trang_thai = 'chap_nhan'
  and public.bao_gia_het_han(old.loai, old.trang_thai, old.han)` mà chưa có cờ `app.bg_het_han` (do `chuyen_chung_tu` đặt sau khi đã kiểm lý do)
  → lỗi "Báo giá đã hết hạn — lập đơn (ghi lý do) hoặc lập phiên bản mới". Thêm một ca vào test 488 cho đường này.

### C2. **CHẶN** — 485: Lead kéo thẳng vào giữa Deal lọt chặn nhảy cột (lỗ H6 chưa đóng)
- File: `database/485_viec_chan_nhay_cot.sql:30-33` (chỉ tìm việc **đã có** trên thẻ), `database/253_up_bao_gia_an_viec_lead.sql:342-380`
  (bộ việc Deal chỉ được gắn + sinh việc ở trigger **after** khi thẻ vào cột Deal).
- Kịch bản hỏng: bộ Deal mặc định có việc chặn ở cột "Khảo sát chi tiết". Sale (có quyền chuyển cột) kéo một **Lead** thẳng sang "Ký hợp đồng".
  Trigger before thấy cột bị bỏ qua nhưng thẻ chưa có việc nào của bộ Deal → cho qua. Sau đó trigger after mới gắn bộ Deal và sinh việc của
  "Khảo sát chi tiết" ở trạng thái **chờ giai đoạn** cho một giai đoạn đã đi qua → việc kẹt mãi, không ai làm. Đi đúng đường (Lead → Deal đầu → nhảy) thì bị chặn.
  Đây đúng là dạng ca 1 của H6 (kéo thẳng tới "Đã ký hợp đồng"), chỉ khác điểm xuất phát là Lead.
- Bằng chứng: `zz_soat_luong_2` — đối chứng `lead2`: Lead → d1 → d3 bị chặn "cần làm xong việc "Khảo sát đo đạc (mẫu)""; `lead`: Lead → d3 **lọt**,
  sau đó việc mẫu tồn tại với `xong_luc is null and cho_giai_doan`. Test 485 hiện có chèn việc tay vào deal sẵn ở d1 nên không thấy.
- Đề xuất sửa nhỏ nhất: trong `chan_nhay_viec`, ngoài việc đã có, kiểm thêm mẫu chặn của bộ sẽ gắn:
  `exists (select 1 from module_viec_mau m where m.bo_id in (select x from bo_tu_dong(new.id, 'deal') x) and m.chan_chuyen and m.ma_chuan = any(v_ma))`
  khi `cu.nhom = 'lead'` và cột đích thuộc Deal / Khách (hoặc đơn giản hơn: Lead chỉ được vào cột Deal đầu tiên khi bộ Deal có mẫu chặn ở cột bị bỏ qua).
  Nếu không sửa: thân PR phải ghi rõ ở mục "PR này KHÔNG xử lý" rằng H6 chỉ đóng cho thẻ đã ở Deal.

---

## NÊN SỬA

### N1. NÊN SỬA — 488: tự xong cả việc KHÔNG phải việc báo giá hiện tại (kể cả việc chờ giai đoạn sau)
- File: `database/488_bao_gia_xong_viec.sql:17` — điều kiện `v.up_bao_gia or v.tieu_de ilike '%báo giá%'`, không lọc `cho_giai_doan`, `cho_luot`, giai đoạn.
- Kịch bản hỏng: bộ việc có "Chốt báo giá cuối với khách sau khảo sát" (chặn, giai đoạn sau). Sale gửi báo giá đầu → việc đó **tự xong** ngay,
  `xong_boi` = Sale; tới giai đoạn sau cổng việc chặn đã mở sẵn. Mọi việc tên có "báo giá" ("Theo dõi phản hồi báo giá", "Duyệt báo giá với khách"…) đều bị đánh xong.
- Bằng chứng: `zz_soat_luong_1` — việc `cho_giai_doan = true`, `ma_chuan` giai đoạn khác, sau `doi_trang_thai_chung_tu(bg, 'da_gui')` có `xong_luc` khác null.
  (Mẫu mặc định trong repo không có tên chứa "báo giá" → phụ thuộc cấu hình, nên không xếp CHẶN.)
- Đề xuất: thêm `and not v.cho_giai_doan and not v.cho_luot` và chỉ việc của giai đoạn đang đứng (`public.viec_dung_bo(...)` + cùng `ma_chuan` cột hiện tại),
  hoặc chỉ dựa vào cờ `up_bao_gia` (bỏ so tên).

### N2. NÊN SỬA — 417: mốc "hạn chốt của khách" sửa / xoá không để dấu, được đặt hạn lùi về quá khứ
- File: `database/417_han_chot_khach.sql:46-56` (thêm với `p_han` bất kỳ, sửa `han` / `noi_dung` / bỏ `xong_luc`), `:60-67` (xoá cứng), bảng không có trigger nhật ký.
- Kịch bản hỏng: mốc này dùng làm căn cứ chọn bên gây trễ **"Khách"** khi gia hạn / dời ngày lắp. Người sửa được deal có thể tạo mốc hạn hôm qua,
  hoặc lùi hạn mốc cũ, rồi gia hạn deal ghi "Khách" — không còn dấu ai sửa gì, lúc nào. Đúng loại "hạn / lý do đổi hạn mất dấu".
- Đề xuất: ghi `nhat_ky` (trước / sau) ở `luu_han_chot_khach` khi đổi `han` / `xong_luc`, và ở `xoa_han_chot_khach`; chặn `p_han < hôm nay` khi thêm mới.

### N3. NÊN SỬA — 415: đề nghị cũ kẹt khi hạn đã đổi sau lúc gửi
- File: `database/415_de_nghi_doi_han.sql:69` (bên gây trễ chỉ lưu khi `han_moi > han_cu` **lúc gửi**), `:106-112` (duyệt áp thẳng `han_moi`).
- Kịch bản hỏng: đề nghị "kéo sớm" (không bên gây trễ) gửi ngày 1; ngày 2 chủ thẻ tự kéo hạn sớm hơn nữa; ngày 3 duyệt → `sua_ban_ghi` coi là gia hạn,
  thiếu bên → lỗi "Gia hạn cần chọn bên gây trễ" — đề nghị không duyệt được, chỉ còn từ chối. Người duyệt cũng thấy `han_cu` cũ (không phải hạn hiện tại).
  Tương tự: thẻ đã kết thúc sau khi gửi → duyệt lỗi "Thẻ đã kết thúc". Suy từ mã, chưa chạy PGlite.
- Đề xuất: ở `duyet_de_nghi_doi_han`, nếu hạn hiện tại ≠ `han_cu` → báo "Hạn đã đổi từ lúc gửi — từ chối và gửi lại"; `ds_de_nghi_doi_han` trả thêm hạn hiện tại.

### N4. NÊN SỬA — 410: leo thang thẻ CRM gửi tên thẻ (thường là tên khách) cho quản lý có thể không có quyền xem CRM
- File: `database/410_pm_nhac_nhac_nho.sql:78-89` — tin "Báo quản lý: thẻ của … : [CRM #n] <tiêu đề>" + link thẻ, chỉ kiểm quản lý cùng công ty.
- Kịch bản: quản lý trực tiếp (thanh_vien.quan_ly_id) là trưởng phòng khác, không có `crm.xem` → nhận tên khách qua chuông. Cùng công ty nên không phải chéo công ty;
  KHÔNG CHẮC quản lý thực tế có thiếu quyền xem CRM hay không.
- Đề xuất: với thẻ CRM chỉ ghi "[CRM #n]" (bỏ tiêu đề), hoặc lọc quản lý có quyền `crm.xem` ở công ty đó.

---

## GHI CHÚ

- **G1.** 485 áp cả `chuyen_lead_cong_ty` (người Marketing chung chia lead tay, `037:119-131` → `110:299` đổi thẳng `buoc_id` sang cột thắng ở độ sâu 1, có `toi()`).
  Chỉ chặn khi lead đã có việc chặn của cột Deal bị bỏ qua (lead từng là Deal rồi bị trả về) — hiếm. Đường webhook (`ghi_tin_khach`, service_role) không bị chặn.
  Đáng ghi vào thân PR vì là hành vi mới trên đường của một trong 5 hàm chung.
- **G2.** 485 có đường vòng cho người có quyền chốt: d1 → cột huỷ (lý do) → mở lại thẳng d3 (486 bắt lý do mở lại, 485 không thấy cột bị bỏ qua vì đi lùi theo thứ tự cột).
  Có dấu vết (hai lý do + tin báo) — chấp nhận được.
- **G3.** 486: chuyển hàng loạt (`ThanhHangLoat.jsx:25-28`) chỉ hỏi lý do khi sang cột huỷ → lùi hàng loạt thẻ SX / LĐ / Khách sẽ lỗi "Ghi lý do…" từng thẻ (đóng an toàn, không mất dữ liệu).
  Các đường bàn giao / kế hoạch gọi `chuyen_buoc(…, null)` (466, 477, 490, 497) sẽ lỗi nếu cột đích lùi so với cột thẻ đang đứng ở thẻ đã kết thúc / SX / LĐ — KHÔNG CHẮC có xảy ra trong thực tế (thường đi tiếp).
- **G4.** Thứ tự trigger `before update of buoc_id` trên `ban_ghi` (chạy theo tên): `bat_ly_do_lui_cot` (gửi tin) → `chan_nghiem_thu_mo` → `chan_nhay_cong_giao`
  → `chan_nhay_viec` → `chan_the_khoa_chuyen_cot` → `dung_pipeline` → `ldvc_cho_xuong`. 486 gửi tin **trước** khi các trigger sau có thể chặn; vì
  `gui_thong_bao` chỉ ghi bảng + `realtime.send` (đều trong giao dịch) nên bị chặn thì tin cũng mất theo — không gửi oan. 485 / 486 so `new.buoc_id` trước khi
  `dung_pipeline` đổi pipeline; đổi pipeline thì cả hai bỏ qua → không lệch. Nếu sau này có trigger gửi ra ngoài (pg_net) thì phải đặt tên đứng sau các trigger chặn.
- **G5.** Hoàn tác 465 chạy một mình ở HEAD lỗi `cannot drop column gia_han_luc … other objects depend on it` (trigger `chan_gia_han_phat_sinh_da_dao` của 493).
  Chạy 493_rollback trước thì được. Ghi thứ tự hoàn tác trong đầu file 465_rollback. Tương tự 416_rollback trả `dat_ngay_lap` 2 tham số thân 280 — phải hoàn tác 475 → 466 trước,
  và 415 (`duyet_de_nghi_doi_han` gọi 4 tham số) phải hoàn tác cùng đợt.
- **G6.** 465: phát sinh khoá "đã gia hạn" khi **một** thẻ thành công; thẻ khác lỗi (ví dụ chưa có quyền sửa) không còn đường gia hạn theo phát sinh này. Đúng chủ đích "mỗi phát sinh một lần", nên ghi rõ trên giao diện.
- **G7.** 410 `tom_tat_pm`: một PM có deal ở hai hệ sinh thái → hai dòng cùng khoá `(PM, tom_tat_pm, ngày)` trong một lần chạy; `insert … on conflict do nothing` chỉ ghi một
  nhưng phép `join moi using (...)` trả cả hai → gửi hai tin. Hiếm (nhân viên thuộc một HST).
- **G8.** 410 / 417 / 487 chống trùng đúng khi nhiều tiến trình thợ chạy nền cùng chạy: 410 dùng khoá chính `nhac_da_gui`, 417 `update … da_nhac` (khoá dòng),
  487 `for update skip locked`. Lần chạy đầu không dội: 410 giới hạn 7 / 14 ngày; 417 nhắc mỗi mốc quá hạn một lần.
- **G9.** `nhac_han_crm` thân mới nhất là 410 (không file nào sau 410 viết lại); `410_rollback` trả đúng thân 404 (so `diff` khớp). Ràng buộc `nhac_da_gui_loai_check`
  không file nào sau 410 đổi. 417 / 482 / 487 dùng hàm riêng, không đụng.
- **G10.** Quyền gọi hàm: mọi hàm mới `security definer` đều `revoke … from public, anon` (hàm trigger / thợ chạy nền revoke cả `authenticated`, grant `service_role`).
  `ten_gd_tt`, `gd_tt_pipeline`, `ten_ben_tre` không definer. Bảng mới (`de_nghi_doi_han`, `han_chot_khach`, `du_an_nhat_ky`) bật RLS, không policy, revoke.
  `ban_ghi` không cho authenticated ghi thẳng (chỉ select) → không lách `sua_ban_ghi` / trigger được.
- **G11.** Test: các file trong phạm vi có ca hỏng (thiếu lý do, sai quyền, HST khác) và ca chéo công ty (403, 405, 410, 415, 417, 420, 465); 485 / 488 chỉ có HST khác,
  không có công ty khác cùng HST — 485 / 486 / 488 không nới quyền nên không bắt buộc theo luật 25/11. Thiếu ca cho C1, C2, N1.
- **G12.** 400 chỉ đổi chữ mô tả (test xác nhận ma trận quyền không đổi). 401 vá đúng ba lỗi ghi trong đầu file. 420–422 chỉ đọc lại dữ liệu đã xem được, sổ quyết định chỉ thêm.

---

## Tổng kết

| Mức | Số | Mục |
|---|---|---|
| **CHẶN** | **2** | C1 (489 lách lý do qua "Chấp nhận"), C2 (485 Lead nhảy vào giữa Deal lọt chặn) |
| NÊN SỬA | 4 | N1 (488 tự xong việc khác), N2 (417 mốc khách mất dấu), N3 (415 đề nghị kẹt), N4 (410 leo thang lộ tên thẻ CRM — KHÔNG CHẮC) |
| GHI CHÚ | 12 | G1–G12 |

**Kết luận: chưa đạt 0 CHẶN.** Không vi phạm luật 5 hàm chung (2.3). Hai CHẶN đều là siết chưa kín ở thao tác thường ngày; sửa nhỏ, mỗi chỗ một trigger / một điều kiện,
kèm một ca test. Sửa xong phải soát lại vòng 2 trên commit mới (chỉ phần đã sửa). 489 dính tiền (giá cũ) → thêm cổng Codex theo 2.5.

---

## Vòng 2 — commit `ac39a41` (chỉ kiểm phần đã sửa: 515, 516, rollback, test 515 / 516, test 180)

Phiên soát: cùng phiên vòng 1 (không phải phiên viết bản sửa). Chỉ đọc; test tạm `zz_soat_luong_v2*` đã xoá.

### Bằng chứng

| Lần chạy | Kết quả |
|---|---|
| Toàn bộ test SQL trên `ac39a41` (thư mục còn thay đổi chưa commit ở `130_…sql` và file tạm của phiên khác) | test thật **217 đạt / 0 lỗi**, **0 migration lỗi** (223 migration). 3 dòng FAIL là file `zz_soat_ld_v2*` của phiên soát khác bị xoá giữa lúc chạy (ENOENT) — không phải lỗi mã |
| 180, 485, 488, 515, 516 | đạt |
| `zz_soat_luong_v2_b` — chạy lại kịch bản C1 + biến thể | đạt (C1 đã đóng, xem dưới) |
| `zz_soat_luong_v2_c` — chạy lại kịch bản C2 + thẻ Sản xuất | C2 đã đóng; Sản xuất vẫn lọt (V2-N1) |
| Hoàn tác 515, 516 riêng từng bản và chuỗi 516 → 515 → 489 → 485 ở HEAD | chạy được. `516_rollback` trả đúng thân 485 của `chan_nhay_viec`, `515_rollback` trả đúng thân 489 của `chuyen_chung_tu` (so `diff`, chỉ khác dòng `create` / phần cuối file) |

### C1 — **ĐÃ ĐÓNG**
- `515_bao_gia_het_han_chap_nhan.sql:10-21`: trigger `chan_chap_nhan_het_han` chặn mọi đường đưa báo giá có hạn đã qua sang `chap_nhan`, trừ khi `chuyen_chung_tu` đã kiểm lý do và đặt cờ đúng id.
- PGlite: NV đổi tay "đã gửi → chấp nhận", "từ chối → chấp nhận", "đã gửi → nháp → chấp nhận" đều bị chặn; QT "Lập đơn" không lý do bị chặn; có lý do thì chuyển, có dòng thời gian.
- Không chặn sai: báo giá **chấp nhận khi còn hạn**, sau đó mới hết hạn → lập đơn như cũ, không hỏi lý do. Không có đường hệ thống nào khác đặt báo giá `chap_nhan`
  (chỉ 086 / 191 / 489 / 515, đều là `doi_trang_thai_chung_tu` / `chuyen_chung_tu`) nên trigger không cần miễn đường hệ thống.
- Quyền: hàm trigger revoke `public, anon, authenticated`; `chuyen_chung_tu` dùng `create or replace` nên giữ grant của 489. Không file nào sau 515 viết lại `chuyen_chung_tu`.

### C2 — **ĐÃ ĐÓNG** (cho đúng ca đã nêu: Lead CRM → giữa Deal)
- `516_nhay_cot_viec_mau.sql:27-41`: thẻ chưa gắn bộ việc của loại cột đích → xét mẫu việc chặn của bộ sẽ gắn (`bo_tu_dong`) ở cột bị bỏ qua.
- PGlite: kịch bản vòng 1 (Lead → "Ký hợp đồng", bỏ qua "Khảo sát chi tiết" có mẫu chặn) nay lỗi `Chưa chuyển được sang "Ký hợp đồng": đi qua giai đoạn "Khảo sát chi tiết" trước…`;
  thẻ đứng yên, không sinh việc kẹt. Đi đúng đường vẫn được; đường hệ thống (không đăng nhập) vẫn qua (test 516).
- Không chặn sai đường hệ thống: giữ nguyên các miễn của 485 (`toi()` null, `pg_trigger_depth() > 1`, bước tự chuyển cột cờ). Đã thử lại chia lead tay Marketing chung
  (`chuyen_lead_cong_ty`, người bấm, độ sâu 1) khi bật Việc và có bộ "chung" mặc định có mẫu chặn ở cột giữa → **vẫn chuyển được** (bộ đã gắn, việc của cột sau không sinh trước).
  Sửa lại G1 vòng 1: rủi ro chặn đường chia lead tay thấp hơn đã ghi.
- Hành vi mới cần biết (không lỗi): deal tạo **trước** khi có bộ Deal mặc định (dữ liệu dev hiện có) chưa gắn bộ Deal → khi nhảy qua cột có mẫu chặn sẽ bị bảo đi qua cột đó trước,
  kể cả bàn giao Sản xuất từ deal (`tao_the_san_xuat` với `buoc_id` cột chốt). Đúng luật nhảy cột, nhưng nên báo người dùng.
- Test 180 sửa đúng: kiểm lỗi hàng loạt theo id thẻ (thứ tự dòng lỗi không cố định), thêm kỳ vọng thẻ Lead c2 bị 516 chặn.

### Phát hiện mới

**V2-N1. NÊN SỬA (phát hiện mới, vòng 1 bỏ sót — cùng lỗ H6, ở phần Sản xuất / Lắp đặt / mọi phần không có nhóm cột)**
- File: `516_nhay_cot_viec_mau.sql:29-30` (chỉ xét mẫu khi bộ **chưa gắn**), `235_bo_nhiem_vu_lead_deal.sql:20-28` (`ma_bo_viec`: chỉ CRM có nhóm cột mới sinh trước việc của cả nhóm;
  phần khác chỉ sinh việc của cột đang vào).
- Kịch bản: Sản xuất bật Việc, bộ "chung" mặc định có mẫu "Kiểm vật tư" chặn ở cột giữa. Thẻ SX tạo ra là gắn bộ ngay nhưng chưa có việc của cột giữa.
  Quản đốc kéo thẻ từ cột đầu sang "Hoàn thành" → 485 không thấy việc nào, 516 bỏ qua vì bộ đã gắn → **lọt**.
- Bằng chứng: `zz_soat_luong_v2_c` — `bo=1 viec=- nhay(sx_dau → sx_xong)=QUA`.
- Vì sao không xếp CHẶN: vòng 2 chỉ kiểm phần đã sửa (2.5); lỗ có từ 485 (không do 515 / 516 gây ra); C2 nêu ở vòng 1 là ca CRM và đã đóng.
  Nhưng đây là thao tác thường ngày → PM quyết: sửa cùng đợt, hoặc ghi vào "PR này KHÔNG xử lý" + nợ.
- Đề xuất sửa nhỏ nhất: trong nhánh 516, bỏ điều kiện "bộ chưa gắn"; xét mẫu chặn của (bộ đã gắn ∪ `bo_tu_dong`) ở cột bị bỏ qua **mà thẻ chưa có việc sinh từ mẫu đó**:
  `… where m.bo_id in (<bộ đã gắn cùng loại> union select bo_tu_dong(new.id, v_loai)) and m.chan_chuyen and m.ma_chuan = any (v_ma)
  and not exists (select 1 from ban_ghi_viec v where v.ban_ghi_id = new.id and v.mau_id = m.id)`. Thêm một ca Sản xuất vào test 516.

**V2-G1. GHI CHÚ** — `KhoiChungTu.jsx:31` vẫn cho chọn "Chấp nhận" ở báo giá hết hạn; máy chủ báo lỗi đúng câu ("bấm Lập đơn và ghi lý do…"). Có thể ẩn lựa chọn khi `het_han`.

### Kết luận vòng 2

| Mức | Số | Mục |
|---|---|---|
| **CHẶN** | **0** | C1, C2 đã đóng trên `ac39a41` |
| NÊN SỬA | 1 | V2-N1 (nhảy cột ở Sản xuất / Lắp đặt — phát hiện mới, ngoài phần sửa) |
| GHI CHÚ | 1 | V2-G1 |

**Đạt 0 CHẶN trên `ac39a41`** cho phạm vi luồng / hạn / nhắc / CRM. Không sửa thân 5 hàm chung; không trùng hàm; hoàn tác chạy được.
515 đụng tiền (báo giá, giá cũ) → còn cổng Codex 0 CHẶN trên đúng commit cuối (2.5). V2-N1 cần PM chọn: sửa cùng đợt hay ghi nợ.

---

## Kiểm lại 517 — commit `3f3ee61` (bản sửa V2-N1)

Chỉ kiểm phần đã sửa: `517_nhay_cot_bo_da_gan.sql`, `_rollback`, `tests/517_nhay_cot_bo_da_gan.test.sql`. Chỉ đọc; test tạm `zz_soat_luong_517*` đã xoá.

### Bằng chứng

| Lần chạy | Kết quả |
|---|---|
| Toàn bộ test SQL trên `3f3ee61` (228 migration, tới 530) | test thật **221 đạt / 0 lỗi**, **0 migration lỗi** (kèm 2 test tạm hoàn tác: 223/0) |
| Kịch bản V2-N1 của vòng 2 (thẻ SX gắn bộ "chung", mẫu "Kiểm vật tư" chặn ở cột giữa, quản đốc kéo cột đầu → "Hoàn thành") | nay **bị chặn**: `Chưa chuyển được sang "…": đi qua giai đoạn "…" trước — còn việc "Kiểm vật tư (mẫu)"…` |
| Hoàn tác 517 riêng, và chuỗi 517 → 516 → 485 ở HEAD | chạy được; `517_rollback` trả đúng thân 516 của `chan_nhay_viec` (so `diff`) |
| Chia lead tay Marketing chung khi phần Marketing bật Việc + bộ "chung" có mẫu chặn ở cột giữa | **bị chặn** (xem K1) — ở vòng 2 (thân 516) ca này đi qua |

### V2-N1 — **ĐÃ ĐÓNG**
- `517:26-42`: xét mẫu việc chặn ở cột bị bỏ qua của bộ **đã gắn** cùng loại cột đích (chưa gắn thì bộ sẽ gắn), bỏ mẫu đã có việc sinh từ nó.
- Không chặn sai các đường đã có: thẻ CRM Lead / Deal sinh trước việc cả nhóm nên mẫu nào cũng đã có việc → chỉ 485 xét như cũ; việc mẫu đã xong thì nhảy được (test 517 dòng 88).
- Giữ nguyên miễn đường hệ thống (`toi()` null, `pg_trigger_depth() > 1`, bước tự chuyển cột cờ). Test 517 có ca hệ thống nhảy cột được, ca HST khác.
- Quyền: `create or replace` + revoke `public, anon, authenticated` như cũ. Không file nào sau 517 viết lại `chan_nhay_viec`.

### Phát hiện mới

**K1. NÊN SỬA — 517 chặn "chia lead tay" của Marketing chung khi phần Marketing bật Việc và có mẫu việc chặn ở cột giữa**
- File: `517_nhay_cot_bo_da_gan.sql:27-41`; đường bị ảnh hưởng `037_trang_khu_vuc_tu_chuyen_lead.sql:119-131` (`chuyen_lead_cong_ty`, người bấm, độ sâu 1)
  → `110_pipeline_khu_vuc.sql:299` (`chuyen_lead_noi_bo` — một trong 5 hàm chung — đổi thẳng `buoc_id` sang cột thắng).
- Kịch bản: quản trị bật Việc cho phần Marketing, đặt bộ "chung" mặc định có việc chặn ở cột "Đang tư vấn". Lead mới vào ở cột "Mới".
  Người Marketing bấm chia lead cho công ty → lỗi `Chưa chuyển được sang "Đủ điều kiện – chuyển CRM": đi qua giai đoạn "Đang tư vấn" trước — còn việc "Gọi xác nhận nhu cầu" phải làm xong`.
  Cùng lúc, đường tự chuyển (`ghi_tin_khach`, service_role) vẫn chuyển được, và `chuyen_lead_noi_bo` không hề xét việc chặn của **cột đang đứng** → luật không nhất quán.
- Bằng chứng: PGlite trên `3f3ee61` (test tạm dựng từ test 037). Ở thân 516 cùng kịch bản trả `QUA`.
- Mức: NÊN SỬA, không CHẶN — chỉ xảy ra khi quản trị bật Việc cho Marketing (mặc định 029 là `{"doi_tac": true, "hoi_thoai": true}`, không bật Việc), và lỗi đóng an toàn (không mất dữ liệu).
  Không sửa thân 5 hàm chung nên không vi phạm 2.3; nhưng đổi **hành vi** trên đường của `chuyen_lead_noi_bo` → nên báo pkmax-bit khi chạy chung PR #22.
- Đề xuất nhỏ nhất (chọn một): (a) `chuyen_lead_cong_ty` (không thuộc 5 hàm) đặt cờ `app.chuyen_lead = id thẻ` trước khi gọi `chuyen_lead_noi_bo`, `chan_nhay_viec` miễn khi cờ khớp;
  hoặc (b) giữ chặn nhưng ghi rõ là luật (chia lead phải xong việc chặn các cột giữa) và cho đường tự chuyển xét giống vậy. Đây là chọn luật nghiệp vụ → PM / anh quyết.

**K2. GHI CHÚ — hành vi mới trên các đường người bấm có nhảy cột**: ghi đè cổng giao (460 / 500), nghiệm thu có lý do (495), lập kế hoạch / bàn giao Lắp đặt từ thẻ SX
(271 / 279 / 282 / 298 / 497: `chuyen_buoc(p_sx, buoc_id, null)`) nay bị chặn nếu bỏ qua cột SX / LĐ có mẫu việc chặn chưa sinh. Đúng luật nhảy cột, nhưng câu lỗi mới
("đi qua giai đoạn … trước") không mở hộp việc chặn ở giao diện (`ChiTietBanGhi.jsx:340` chỉ bắt chữ "cần làm xong việc"). KHÔNG CHẮC thực tế có bàn giao khi thẻ SX còn ở cột sớm.

**K3. GHI CHÚ** — việc sinh từ mẫu mà người dùng đã xoá: nhảy qua cột đó bị chặn mãi (không còn việc mang `mau_id`); đi từng cột thì vào cột sẽ sinh lại việc. Chấp nhận được.

### Kết luận kiểm lại 517

| Mức | Số | Mục |
|---|---|---|
| **CHẶN** | **0** | V2-N1 đã đóng |
| NÊN SỬA | 1 | K1 (chia lead tay Marketing bị chặn khi bật Việc — cần chọn luật) |
| GHI CHÚ | 2 | K2, K3 |

**Đạt 0 CHẶN trên `3f3ee61`** cho phạm vi luồng / hạn / nhắc / CRM. Không sửa thân 5 hàm chung; không trùng hàm; hoàn tác chạy được.
K1 là lựa chọn luật nghiệp vụ (chặn hay miễn chia lead tay) → PM quyết; nếu giữ chặn thì ghi vào thân PR mục SIẾT.
