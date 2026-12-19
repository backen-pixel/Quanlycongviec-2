# Soát 642 + sửa C1 — mẫu quy cách, vòng 2

- Nhánh `viec/pkmax-bit`, chưa có PR. Soát trên commit cuối **`40df7a6`** (đổi số 634 → 642). Gồm `2eae6fc` (sửa mã).
  Gốc so sánh `47cf7c1`.
- **`HEAD` đã đổi giữa lúc soát.** Lúc bắt đầu `HEAD` = `40df7a6`. Lúc 09:33 phiên khác fast-forward `gop-main` vào nhánh
  (`90bb55f`, rồi `9b34747`, `16f65bc`). Lần chạy SQL đầu trên thư mục làm việc vì thế hỏng giữa chừng (file test 598 đổi tên), bỏ kết quả đó.
  **Mọi số test dưới đây chạy lại trên bản tách riêng** (`git archive 40df7a6`, thư mục tạm, `node_modules` nối sang repo), nên đúng là `40df7a6`.
- Sau `40df7a6`, nhánh có thêm thay đổi ở `hangHoa.js` và `KhoiChungTu.jsx` (giá vốn 602, từ `main`). Đã liếc: không đụng `apQc`, `he_so`,
  khoá thành tiền, zod mẫu. Nhưng PR sẽ mở trên commit khác `40df7a6`, nên theo mục 2.5 phải xác nhận lại trên commit cuối của PR.
- Giữa hai commit có `19f88c2` (tài liệu đặc tả, `backend/tests/dacTa.test.js`): ngoài phạm vi, chỉ chạy chung trong bộ test.
- Phiên soát: phiên mới, chỉ đọc. Không sửa mã, không commit, không chạm CSDL thật hay CSDL dev.
- Đây là **vòng 2** cho C1 và N1 của `docs/soat/quy-cach-563.md`, cộng toàn bộ thay đổi mới trong phạm vi.
- Ngày 18/12/2026.

**Kết luận: 0 CHẶN, 1 NÊN SỬA, 5 GHI CHÚ.** C1 và N1 cũ đã đóng.

## Phạm vi đã đọc

- `database/642_quy_cach_he_so_thieu_truong.sql`, `_rollback.sql`, `database/tests/642_quy_cach_he_so_thieu_truong.test.sql`
- `frontend/src/lib/quyCach.js` (`apQuyCach`), `frontend/src/lib/quyCach.test.js`
- `frontend/src/components/module/khoi/KhoiChungTu.jsx` (`apQc`, `dat`, `tinhDong`, `luu`), `frontend/src/components/module/khoi/OQuyCach.jsx`
- `backend/src/routes/hangHoa.js` (zod `he_so`), `backend/tests/hangHoa.test.js`
- `database/tests/563_quy_cach_mau.test.sql`, `564_…test.sql`: chỉ thêm chú thích mã tiêu chí, không đổi lệnh.
- Đối chiếu: `docs/modules/quy-cach-san-pham.md` (L1–L8, mục 5, mục 7, 7.1), thân 563 của `quy_cach_mau_hop_le`.

## Test đã chạy lại trên `40df7a6`

| Bộ | Kết quả |
|---|---|
| SQL (PGlite 0.5.16, `scripts/test-sql-pglite.mjs`, cả bộ) | `KẾT QUẢ: 314 đạt / 0 lỗi / 1 xfail (chờ chủ hàm) / 315 test; 0 migration lỗi` (306 migration 001…642). Xfail là `597_chuyen_buoc_khach` có từ trước. 563, 564, 642 đạt |
| Backend (`node --test`, khoá giả; bản tách riêng không có `.env` nên đặt thêm `SUPABASE_SECRET_KEY=khoa-gia`) | 325/325 |
| Frontend (`node --test "frontend/src/**/*.test.js"`) | 127/127 |
| `npm --prefix frontend run build` | đạt (chỉ cảnh báo cỡ gói > 500 kB, có từ trước) |
| Dò riêng (script ở thư mục tạm, không có trong repo) | xem dưới |

Dò riêng trên PGlite (áp 305 migration trước 642, 0 lỗi):
- **642 = thân 563 + chỉ bọc `coalesce`.** So bằng `diff`: khác đúng 2 dòng (nhánh `m_dai`, `m2`). Rollback trùng thân 563 nguyên văn.
- Kết quả `quy_cach_mau_hop_le` trước / sau 642:

  | Mẫu | 563 | 642 |
  |---|---|---|
  | `m_dai` thiếu `a` | NULL (lọt CHECK) | false |
  | `m_dai`, `a: null` | NULL | false |
  | `m2` thiếu `b` | NULL | false |
  | `m_dai`, `a` là số `5` | false | false |
  | `m_dai` đúng, `cai`, không khai `he_so` | true | true |

- Rollback 642: md5 thân hàm trùng bản 563; ACL giữ nguyên (`postgres`, `service_role`, như 564); sổ `schema_migrations` xoá đúng dòng 642.
  Áp lại 642 chạy được, md5 trùng lần áp đầu. Áp 642 hai lần liền (không lui) báo trùng khoá sổ: đúng như các migration khác.
- 642 không đổi quyền: ACL trước và sau `create or replace` như nhau.
- Không hàm nào khác định nghĩa `quy_cach_mau_hop_le` (`git grep` trên `40df7a6`, `origin/main`, `gop-main`).
- Số 642 lớn hơn số lớn nhất ở mọi nhánh trong máy (`gop-main` 641, `origin/main` 609). Không trùng.

---

## Vòng 2: hai chỗ cũ

### C1 (CHẶN cũ): đã đóng

- `frontend/src/lib/quyCach.js:53-55`. `apQuyCach` chỉ bỏ khoá thành tiền khi `Number(x.he_so) !== (Number(d.he_so) || 1)`.
- `KhoiChungTu.jsx:216` gọi `apQuyCach`. `OQuyCach.jsx:50` báo "thành tiền đang khoá sẽ bỏ khoá" theo **đúng cùng điều kiện**
  (`heSo !== heSoCu`, `heSoCu = Number(d.he_so) || 1`). Có bỏ khoá thì luôn có lời báo trước khi bấm.
- Đã thử làm hỏng từng đường; không đường nào làm thành tiền khoá đổi im lặng:

  | Đường | Kết quả |
  |---|---|
  | Hệ số bằng nhau, dạng số (dòng tải từ máy chủ, `numeric(14,6)`) | giữ khoá. Số tính ra là `số nguyên / 1e6`, cùng một số thực với số đọc từ chuỗi thập phân 6 số lẻ, nên so `!==` không lệch vì làm tròn |
  | Hệ số dạng chuỗi `'2.628'` | giữ khoá (có test) |
  | Hệ số rỗng / null, mẫu ra 1 | giữ khoá (có test); khớp `tinhDong` (`so(he_so) || 1`) |
  | Hệ số dạng chuỗi có dấu phẩy (`'2,5'` gõ ở ô Hệ số) | `Number` ra NaN nên coi là đổi. Không hại: gõ ô Hệ số đi qua `dat`, đã bỏ khoá từ trước |
  | Dòng nhập Excel | `HopNhapExcel` lưu thẳng rồi `tai()` nạp lại, nên dòng luôn mang số của máy chủ; rơi vào hàng đầu bảng |
  | Sửa chỉ chữ quy cách (gõ tay) | `dat('quy_cach')` không bỏ khoá |
  | Hộp Theo mẫu chỉ đổi chữ (mẫu "cái", thiếu A/B) | không gửi `he_so`, giữ khoá (có test) |
  | Dòng tặng | `tinhDong` trả 0 khi `tang`, khoá không tính |
  | Bảng của đơn / hoá đơn (`ngoai`) | không hiện nút Theo mẫu (`KhoiChungTu.jsx:273`) |

- Máy chủ không tự tính lại hệ số hay thành tiền từ `quy_cach_ct`; `ban_ghi_nhay_cam.gia_tri` chỉ đổi theo dòng người dùng bấm Lưu.
- Test QC-X11 (`quyCach.test.js:46-56`) phủ: hệ số bằng, không gửi hệ số, hệ số chuỗi, hệ số rỗng, hệ số đổi.
  Chưa bấm thử trên trình duyệt (đặc tả cũng ghi vậy).

### N1 (NÊN SỬA cũ): đã đóng cho mẫu mới

- `database/642_quy_cach_he_so_thieu_truong.sql:39-40` bọc `coalesce(…, false)`. Test 642 kiểm 8 khuôn sai bị chặn và 4 khuôn đúng vẫn lưu.
- Zod `backend/src/routes/hangHoa.js:56-57` đòi `a` khi `m_dai`, đòi `a` và `b` khi `m2`. Test backend kiểm 3 khuôn sai, 2 khuôn đúng.
- **Zod và CHECK không lệch theo hướng nguy hiểm.** Zod chỉ kiểm có mặt; CSDL kiểm thêm `a` / `b` phải là trường số và `a ≠ b`.
  Gửi qua zod mà sai các điểm đó thì CSDL chặn, giao diện hiện lỗi (`HopMauQuyCach.jsx:62,122`). Không có khuôn nào zod chặn mà CSDL cho
  (cả hai cùng chặn `he_so: null`).
- Mẫu sai đã lưu từ trước 642: xem N1 mới.

---

## CHẶN

Không có.

## NÊN SỬA

### N1. 642 đổi thân hàm dùng trong CHECK mà không kiểm lại dòng cũ; mẫu sai lưu trước 642 làm hỏng mọi lần ghi dòng nhóm đó và có thể làm hỏng khôi phục bản sao lưu

- `database/642_quy_cach_he_so_thieu_truong.sql:6,10`. 642 dùng `create or replace function` cho hàm trong CHECK `hang_hoa_nhom_quy_cach_mau_check` (563:62).
  Dòng đã lưu không được kiểm lại.
- Chú thích dòng 6 viết "CHECK chỉ chạy khi ghi: lần sửa mẫu tới sẽ bị đòi chọn đủ trường". Đúng hơn: CHECK chạy khi ghi **bất kỳ cột nào** của dòng.
- Tái hiện (PGlite):
  1. Áp tới 641. Chèn nhóm có `quy_cach_mau = {"truong":[{"ma":"x","nhan":"X","kieu":"so"}],"he_so":{"kieu":"m_dai"}}`. 563 cho lưu.
  2. Áp 642. Đọc nhóm vẫn được; chèn hàng hoá trỏ nhóm đó vẫn được.
  3. `update hang_hoa_nhom set ten = 'Đổi tên' where id = …` → `violates check constraint "hang_hoa_nhom_quy_cach_mau_check"`.
- Hôm nay chưa có đường ghi nào chạm: chỉ `luu_mau_quy_cach` sửa dòng nhóm, và nó ghi mẫu mới (mẫu mới đúng thì qua).
  Đọc mẫu sai không hỏng gì (`tinhHeSo` trả null, giữ hệ số).
- Rủi ro về sau:
  - Migration sau này `update hang_hoa_nhom` cả bảng (đổi tên, gộp nhóm, thêm cột rồi điền) sẽ hỏng, lỗi chỉ tên ràng buộc quy cách nên khó đoán.
  - Tài liệu Postgres (mục Check Constraints) nói rõ: đổi hàm dùng trong CHECK mà dòng cũ không còn đạt thì **dump rồi khôi phục có thể hỏng**
    (dữ liệu nạp lại bị CHECK chặn). Cách được khuyên: bỏ ràng buộc, sửa hàm, thêm lại ràng buộc để kiểm lại mọi dòng.
- Chỉ xảy ra khi CSDL đã có mẫu sai. QLCV-2 chưa chạy thật; CSDL dev có 563 và có thể có. Không mất tiền, không mất dữ liệu ở thao tác thường,
  nên không CHẶN.
- Sửa gọn (chọn một):
  - Trong 642, sau `create or replace`: `alter table … drop constraint hang_hoa_nhom_quy_cach_mau_check, add constraint … check (…)`.
    Có dòng sai thì migration dừng, người áp phải sửa dữ liệu trước. Hoặc `add … not valid` rồi `validate constraint` riêng.
  - Ít nhất: thân PR ghi câu đếm phải chạy trước khi áp lên CSDL nào:
    `select id, ten from public.hang_hoa_nhom where quy_cach_mau is not null and not public.quy_cach_mau_hop_le(quy_cach_mau);`
    và sửa chú thích dòng 6 cho đúng.

---

## GHI CHÚ

1. **Đặc tả 7.1 và mục 8 cũ chữ.** `docs/modules/quy-cach-san-pham.md` 7.1 viết "Cả ba đã sửa ở cây làm việc…, chưa commit, chưa soát";
   mục 8 viết "642 và sửa LỆCH-2 ở cây làm việc". Nay đã commit (`2eae6fc`, `40df7a6`). Nên sửa chữ khi mở PR.

2. **Lời báo trong hộp Theo mẫu không xét dòng tặng.** `OQuyCach.jsx:50` báo "thành tiền đang khoá sẽ bỏ khoá" cả khi dòng là hàng tặng
   (thành tiền 0, khoá không tính). Chỉ thừa chữ, không sai tiền.

3. **Hộp Theo mẫu hiện "đang là 1" khi ô Hệ số đang là chuỗi có dấu phẩy.** `heSoCu = Number('2,5') || 1`. Chỉ ở dòng đã gõ tay hệ số và chưa lưu;
   khoá khi đó đã bỏ. Chỉ sai chữ hiển thị.

4. **N2–N5 của lần soát 563 chưa sửa** (ngoài phạm vi lần sửa này, vòng 2 không kiểm lại):
   CHECK nhận `{}` (dò lại: `quy_cach_mau_hop_le('{}')` vẫn true); Áp dụng khi chưa điền xoá chữ cũ; form hàng hoá ghi đè chữ từ CSV;
   nhập Excel (thêm vào) xoá `quy_cach_ct` dòng cũ. Nên ghi vào phần "KHÔNG xử lý" của thân PR.

5. **Zod nhận `a` là mã không có trong `truong`, hay `a = b`.** CSDL chặn (test 642 có cả hai). Người dùng thấy lời chung
   "Mẫu quy cách không hợp lệ…" thay vì lời cụ thể của zod. Không lệch dữ liệu.

## Cổng còn lại theo CLAUDE.md

- PR đụng tiền (khoá thành tiền, giá trị deal) nên **cần Codex 0 CHẶN trên commit cuối** (mục 2.5). Phiên soát này không thay Codex.
- Không đụng 5 hàm của mục 2.3 và `gop_doi_tac`. Không nới, không siết quyền (ACL 642 giữ như 564).
- Sửa N1 (hay bất cứ gì) sau lần soát này thì kết luận hết dùng; soát lại phần sửa trên commit mới.
- Thân PR ghi số test của hai bộ kèm SHA. Áp 642 lên CSDL dev: theo bộ nhớ dự án là hỏi lại trước; chạy câu đếm ở N1 trước khi áp.
- QC-X11 và QC-X9 chưa bấm thử trên trình duyệt.
