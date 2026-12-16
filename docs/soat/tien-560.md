# Soát 560 — khoản thu sai thì đảo, không xoá (Kế toán Lô 0)

- Nhánh `viec/pkmax-bit`, commit **`3385119`** (`33851194e6acad0a5fe8b6928998ebcf9efe1e88`).
- Phiên soát mới, chỉ đọc (CLAUDE.md 2.5). Không sửa mã, không commit, không áp migration lên CSDL nào.
- PR đụng tiền: sau lượt này vẫn cần **Codex 0 CHẶN trên đúng commit cuối**.
- Ngày soát: 09/12/2026.

## Phạm vi đã soát

- `database/560_dao_khoan_thu.sql`, `_rollback.sql`, test 560 (đổi tên từ 532), sửa test 086, 130, 461.
- `backend/src/routes/chungTu.js`, `backend/tests/chungTu.test.js`, `backend/tests/aiHuongDan.test.js`, `backend/src/ai/kien-thuc/huong-dan.json`.
- `frontend/src/pages/ChungTuChiTiet.jsx`, `frontend/src/lib/tienDeal.js` + test.
- Ngoài diff nhưng chịu ảnh hưởng: **23 hàm** đọc `khoan_thu` (lấy thân mới nhất từ PGlite đã áp đủ migration ≤ 560, không đọc tay từng file);
  `KhoiChungTu.jsx`, `TabErp.jsx` (hai chỗ khác hiện danh sách khoản thu).
- Luật đối chiếu: CLAUDE.md 2.2, 2.3, 2.5; docs/13 TT1-T4; docs/35 Lô 0; đặc tả T0 ở `docs/modules/tai-chinh-ke-toan-v2.md` (đề xuất).

## Test trên bản sạch `3385119`

Worktree tách rời ở thư mục nháp, `node_modules` nối bằng junction. Đã gỡ sau khi chạy.

| Bộ | Kết quả |
|---|---|
| SQL (PGlite 0.5.16, `scripts/test-sql-pglite.mjs`) | **239 đạt / 0 lỗi / 239 test; 0 migration lỗi** |
| Backend (`node --test`, khoá giả) | **196 / 196 đạt**, 0 lỗi |
| `frontend/src/lib/tienDeal.test.js` (`node --test`) | **5 / 5 đạt** |
| Build giao diện | Qua |

Khớp số người viết ghi.

## Kiểm cơ học (đạt)

| Kiểm | Kết quả | Cách kiểm |
|---|---|---|
| Thân hàm chép lại khớp bản mới nhất | Đạt. So toàn bộ hàm `public` trước 560 (`--max 550`) với sau 560: chỉ 7 hàm khác — 4 hàm chép lại (`ds_chung_tu_ban_ghi` 191, `chi_tiet_chung_tu` 258, `doi_trang_thai_chung_tu` 511, `xoa_phat_sinh` 510) khác **đúng** chỗ định đổi; `xoa_khoan_thu` bỏ; `dao_khoan_thu`, `chan_sua_khoan_thu` mới | Dump `pg_get_functiondef` hai bản, diff theo từ |
| Có hàm số lớn hơn bị 560 đè mất | Không. Không migration nào > 191 / 258 / 510 / 511 viết lại 4 hàm trên; commit sau (`ee3759a`, `12b9d9f`) không đụng `database/` | `git grep`, `git diff --stat` |
| Hàm còn đọc `khoan_thu` kiểu "có dòng" | Chỉ còn `xoa_the` (480) đếm dòng — cố ý, có ghi ở đầu 560 và test. 22 hàm còn lại đều **cộng** `so_tien` | Grep thân mới nhất của 23 hàm |
| Dòng âm qua các hàm cộng tiền | Đúng số. Sau khi đảo 6 tr (còn thu 3 tr, đợt Cọc 4 tr quá hạn): `tien_du_an` còn 6 tr; `tien_cac_du_an` còn 6 tr, quá hạn 1 tr, 1 đợt; `ds_chung_tu` công nợ 6 tr; `coc_chua_thu` = `thieu_thanh_toan` = "đợt Cọc chưa thu đủ"; `dot_qua_han_chua_thu` có đợt Cọc; hoá đơn `thu_mot_phan`. Ghi lại 6 tr thì mọi số về như cũ | PGlite, dựng từ fixture test 560 |
| Phân bổ theo đợt | Dòng đảo mang `dot_id` của dòng gốc lúc đảo → đợt về đúng. Bỏ đợt: khoá ngoại đặt null cả hai dòng (test 560 có) | Đọc + PGlite |
| Quyền đảo | `kiem_quyen_tien(…, 'chot')` — giống hệt `xoa_khoan_thu` 532. NV không chốt, N2 không xem tiền, X hệ sinh thái khác: bị chặn (42501) | Test 560 + PGlite |
| Đọc `dao_cua_id` / `ly_do` | Chỉ qua `ds_chung_tu_ban_ghi`, `chi_tiet_chung_tu` (cổng `kiem_quyen_tien(…, null)`). Bảng `khoan_thu` không có grant cho `anon` / `authenticated`, không có policy | PGlite: N2 / X gọi → 42501; đọc bảng → 42501 |
| Tin báo | Không chứa số tiền (như 532); test 560 kiểm bằng regex | Đọc + test |
| Trigger chặn sửa / xoá | Chặn cả `postgres` và `service_role`. Không hàm nào `update public.khoan_thu`; không có `truncate` / `session_replication_role` trong hàm | PGlite + grep `pg_proc` |
| Khoá ngoại restrict | Không có đường xoá cứng `ban_ghi` nào (hàm, backend, scripts). Xoá `chung_tu` chỉ có `xoa_bao_gia_nhap` (báo giá, không có thu vì `ghi_khoan_thu` đòi `loai = 'hoa_don'`). Khoá ngoại cha của `ban_ghi` đều no action | `pg_constraint`, grep repo |
| Đồng thời | `dao_khoan_thu` và `ghi_khoan_thu` cùng thứ tự khoá: `chung_tu for update` → advisory `khoan_thu:<deal>`. Không thấy vòng khoá. Hai người cùng đảo: khoá hoá đơn + advisory + chỉ mục duy nhất `dao_cua_id` | Đọc thân |
| File hoàn tác | Trả **đúng** trạng thái trước 560: hàm (chỉ khác khoảng trắng / chú thích), ràng buộc, cột, chỉ mục, trigger, quyền `xoa_khoan_thu`, `schema_migrations` | PGlite: áp 560 rồi rollback, so với `--max 550` |
| Số migration | 560 nằm trong dải docs/35 giữ cho Kế toán (560–579). `origin/main`, `origin/viec/backen-pixel` không có 56x | `git ls-tree` |
| 5 hàm chung + `gop_doi_tac` (2.3) | Không đụng | Diff thân hàm |
| File màn ≤ 400 dòng | `ChungTuChiTiet.jsx` 299 dòng | `wc -l` |
| Route cũ | Không còn nơi gọi `DELETE /chung-tu/thu/:id`; test backend kiểm 404 | grep |

## CHẶN

Không có.

## NÊN SỬA

### N1. Hai màn khác hiện dòng đảo như một khoản thu âm, không nhãn

- **File:**
  `database/299_thu_mua_tu_bao_gia.sql:202` (`tien_du_an`, mảng `thu`: không có `dao_cua_id` / `da_dao` / `ly_do`);
  `frontend/src/components/duAn/chiTiet/TabErp.jsx:112-114` (Dự án → tab Tiền → Khoản thu);
  `frontend/src/components/module/khoi/KhoiChungTu.jsx:498-499` (khối chứng từ của deal, 5 khoản gần nhất).
- **Tái hiện (PGlite):** thu 6 tr chuyển khoản, đảo. `tien_du_an.thu` trả hai dòng `+6.000.000` và `−6.000.000`, cùng ngày, cùng "Chuyển khoản",
  không có lý do. Màn Dự án và khối chứng từ hiện y như vậy; dòng gốc không gạch, không chữ "Đã đảo". Tổng tiền vẫn đúng.
- **Vì sao nên sửa:** Sale / kế toán đọc dễ hiểu nhầm là khách được hoàn 6 tr. Chỉ `ChungTuChiTiet` được sửa cách hiện.
- **Đề xuất:** migration mới chép thân `tien_du_an` 299, thêm `'dao_cua_id', 'da_dao', 'ly_do'` vào mảng `thu`;
  `TabErp` và `KhoiChungTu` hiện như `ChungTuChiTiet` (gốc gạch ngang "Đã đảo", dòng đảo "Đảo · lý do").
  `ds_chung_tu_ban_ghi` đã trả đủ trường cho `KhoiChungTu`, chỉ cần sửa giao diện. Làm được ở Lô 0 hoặc ghi vào "KHÔNG xử lý" của thân PR.

### N2. Trigger cho đổi `dot_id` sang đợt khác, không chỉ về null

- **File:** `database/560_dao_khoan_thu.sql:31`.
- **Tái hiện (PGlite, vai `postgres`):** `update public.khoan_thu set dot_id = <đợt "Còn lại"> where id = <khoản thuộc đợt Cọc>` → **qua**.
  Chú thích dòng 7 và thông điệp commit nói "chỉ cho đặt dot_id null".
- **Mức:** hôm nay không có đường nào gọi được (không grant, không hàm nào update `khoan_thu`). Nhưng đây là lớp chặn cuối của sổ tiền:
  chuyển tiền giữa các đợt làm đổi cổng giao hàng / nhắc quá hạn mà không có dòng nào ghi lại.
- **Đề xuất:** `if tg_op = 'UPDATE' and new.dot_id is null and (to_jsonb(new) - 'dot_id') = (to_jsonb(old) - 'dot_id') then return new; end if;`
  Thêm một assert vào test 560.

### N3. Thiếu test dòng đảo cho các hàm cọc / nhắc / công nợ khách

- **File:** `database/tests/560_dao_khoan_thu.test.sql`.
- **Thiếu:** docs/35 dòng 115 đòi "mỗi hàm cần một test có dòng đảo". Test 560 có `tien_du_an`, `ds_chung_tu`, `ds_chung_tu_ban_ghi`,
  `chi_tiet_chung_tu`, `cap_nhat_tt_hoa_don`. Chưa có: `thieu_thanh_toan`, `coc_chua_thu`, `coc_the_sx`, `tien_cac_du_an`,
  `chung_tu_doi_tac`, `dot_qua_han_chua_thu` (482).
- **Mức:** phiên soát đã chạy tay và ra đúng số (bảng trên), trừ `coc_the_sx`, `chung_tu_doi_tac` (cùng một phép cộng). Rủi ro thấp, nhưng thiếu thì lần sửa sau không ai giữ.
- **Đề xuất:** sau bước đảo `k6` trong test 560 (còn thu 3 tr < Cọc 4 tr quá hạn): assert `coc_chua_thu` và `thieu_thanh_toan` khác null,
  `dot_qua_han_chua_thu()` có đợt Cọc, `tien_cac_du_an` `tien_qua_han` = 1 tr; ghi lại 6 tr thì về null / 0.

### N4. Hai câu báo còn nói "xoá" / "còn" khoản thu

- `database/481_sua_tien_bat_ly_do.sql:109` (`sua_chung_tu`): "Tổng mới … nhỏ hơn số đã thu … — **xoá bớt khoản thu** trước". Nay không xoá được nữa.
  Sửa: "— đảo bớt khoản thu trước".
- `database/480_chan_xoa_deal_con_tien.sql:24,30` (`xoa_the`): deal đã đảo hết, hoá đơn đã huỷ → "Không xoá được deal **còn 2 khoản thu**".
  Số đúng (đếm cả dòng đảo), nhưng chữ "còn" làm người dùng đi tìm khoản thu không có. Sửa: "đã có 1 khoản thu (kể cả đã đảo)" — đếm `dao_cua_id is null`.
- Chỉ đổi chữ; cần migration mới chép thân 481 / 480. Không gấp, gộp được vào lô sau.

## GHI CHÚ

1. **Hoàn tác chỉ chạy được trước lần đảo đầu tiên** (`560_dao_khoan_thu_rollback.sql:4-8`). Sau đó lui lại phải bằng migration mới.
   Đặc tả T0 (`tai-chinh-ke-toan-v2.md` mục Lui lại) đề xuất cách khác: giữ cột + dòng âm, nới `so_tien <> 0`. Cách của 560 chặt hơn và có báo rõ. Thân PR mục 3 nên ghi giới hạn này.
2. **Khác đặc tả T0 [đề xuất, chưa duyệt]:** chưa thêm cột `loai`, `ngay_ghi`; chưa đổi `chung_tu.ban_ghi_id` cascade → restrict;
   `ghi_khoan_thu` nhật ký `sau` vẫn chỉ `{hoa_don}` (S1). docs/35 Lô 0 không đòi các việc này, không vượt luật đã duyệt.
   Ghi vào mục 4 "KHÔNG xử lý" của thân PR. `chung_tu.ban_ghi_id` cascade hiện vô hại vì không có đường xoá cứng `ban_ghi`.
3. **"Không ai thấy thêm gì" (đầu 560, dòng 14) chưa đúng hẳn.** Người xem tiền của deal mà không chốt (vd. NV phụ trách) nay thấy dòng gốc đã đảo
   và **lý do đảo** trong `ds_chung_tu_ban_ghi` / `chi_tiet_chung_tu`. Trước đây dòng bị xoá biến mất, lý do chỉ ở nhật ký.
   Không ra ngoài nhóm xem tiền, nhưng thân PR mục 5 (SIẾT / NỚI) nên ghi: "người xem tiền thấy thêm lý do đảo".
4. **Đồng thời, có từ trước (510):** `xoa_phat_sinh` đọc tổng thu mà không khoá hoá đơn trước. Cùng lúc có người `ghi_khoan_thu` vào đúng hoá đơn đó
   → hoá đơn bị huỷ mà còn tiền. 560 đổi `exists` → `sum` nhưng không làm hở thêm. Loại hiếm, ghi nợ. Sửa: `select … from chung_tu where id = p.hoa_don_id for update` trước khi cộng.
5. Tin báo nhúng lý do gõ tay: ai gõ số tiền vào lý do thì tin có số. Như 532.
6. `dao_khoan_thu` báo "Không có khoản thu này" trước khi kiểm quyền → dò được id có tồn tại. id là uuid ngẫu nhiên, như 532. Bỏ qua.
7. `TRUNCATE` không qua trigger hàng; chỉ `postgres` / `service_role` có quyền. Bỏ qua.
8. Dòng đảo ngày = hôm nay, dòng gốc giữ ngày khách trả. Đúng kiểu bút toán đảo; chốt kỳ (Lô 7) cần nhớ điều này.
9. `docs/35-ke-hoach-ke-toan.md` dòng 33, 40, 97 còn viết "vẫn xoá cứng", "vẫn cascade", "`xoa_khoan_thu`: 532". Cập nhật khi gộp.
10. Giao diện `ChungTuChiTiet`: nút Đảo chỉ hiện ở dòng gốc chưa đảo, hoá đơn chưa huỷ, có quyền chốt; nút Huỷ hoá đơn theo `da_thu = 0` khớp điều kiện SQL;
    `trungKhoanThu` bỏ dòng đã đảo, dòng đảo số âm không bao giờ trùng. Không thấy trường hợp sai. Dòng đảo xếp theo ngày nên nằm cuối danh sách, không cạnh dòng gốc (chỉ là thứ tự).

## Kết luận

**0 CHẶN trên `3385119`.** Có 4 NÊN SỬA (N1 hiện dòng đảo ở hai màn khác; N2 trigger cho đổi đợt; N3 thiếu test dòng đảo cho 6 hàm; N4 hai câu báo) và 10 ghi chú.
Vẫn cần Codex 0 CHẶN trên đúng commit cuối trước khi gộp. Sửa thêm sau mốc này thì phải soát lại trên commit mới.
