# Soát 563 + 564 — mẫu quy cách theo nhóm hàng

- PR: backen-pixel/Quanlycongviec-2#29, nhánh `viec/pkmax-bit`.
- Soát trên commit cuối **`7ff71f9`** (564, đóng quyền 4 hàm kiểm khuôn). Gồm cả `e410cae` (563). Frontend và backend không đổi giữa hai commit.
- Phiên soát: phiên mới, chỉ đọc. Không sửa code, không commit, không chạm CSDL thật hay CSDL dev.
- Ngày 10/12/2026.

**Kết luận: 1 CHẶN, 5 NÊN SỬA, 7 GHI CHÚ.**

## Test đã chạy lại trên `7ff71f9`

| Bộ | Kết quả |
|---|---|
| SQL (PGlite 0.5.16, `scripts/test-sql-pglite.mjs`) | `KẾT QUẢ: 243 đạt / 0 lỗi / 243 test; 0 migration lỗi` (253 migration 001…564) |
| Backend (`node --test`, khoá giả) | 202/202 |
| `frontend/src/lib/quyCach.test.js` | 6/6 (bộ JS đầy đủ 107/107 và build: không chạy lại, lấy số của phiên viết) |
| Dò riêng (script trong thư mục tạm, không có trong repo) | áp 001…564 → chạy rollback 564 rồi 563 → so thân hàm với bản `--max 562` → áp lại 563 + 564 |

Kết quả dò riêng:
- Rollback 564 rồi 563 chạy được. Thân `luu_hang_hoa`, `luu_dong_ban_ghi`, `ds_dong_ban_ghi` sau rollback **trùng md5** với bản dựng `--max 562`.
  Không còn sót cột, hàm, trigger nào; sổ `schema_migrations` xoá đúng. Áp lại 563 + 564 chạy được, thân hàm trùng bản trước rollback.
- Thân 3 hàm ở 563 đúng là thân 258 cộng `quy_cach_ct`, không mất dòng nào. So bằng diff: chỉ thêm cột `quy_cach_ct` vào select, insert và
  on-conflict, thêm một câu vào lời báo lỗi. 258 là lần định nghĩa cuối trước 563 (`git grep` cả `database/`).

---

## CHẶN

### C1. Bấm "Áp dụng" trong hộp Theo mẫu bỏ khoá thành tiền cả khi hệ số không đổi, thành tiền đổi mà không có cảnh báo

- `frontend/src/components/module/khoi/KhoiChungTu.jsx:216`. `apQc` xoá `thanh_tien_khoa` mỗi khi `x` có khoá `he_so`.
- `frontend/src/components/module/khoi/OQuyCach.jsx:40`. `he_so` được gửi mỗi khi tính được (`heSo != null`), kể cả khi bằng hệ số đang có.
- Lời báo "(đang là …, sẽ tính lại)" (dòng 50) chỉ hiện khi hệ số **khác**. Hệ số bằng nhau thì không có lời báo nào, mà khoá vẫn bị bỏ.
  Hộp không nói gì về thành tiền khoá.
- Cách tái hiện (thao tác thường):
  1. Nhóm "Tủ bếp" có mẫu m² (Ngang × Cao).
  2. Nhập Excel báo giá vào thẻ. Dòng có hệ số 2,628 và thành tiền khoá 9.000.000 theo file (`HopNhapExcel` luôn đặt `thanh_tien_khoa` từ file).
  3. Bấm "Theo mẫu", điền Ngang 3650, Cao 720, chọn Thùng, rồi bấm Áp dụng. Hệ số tính ra vẫn là 2,628, nên hộp không báo gì.
  4. Thành tiền về `SL × 2,628 × đơn giá` (khác 9.000.000). Bấm Lưu thì `ban_ghi_nhay_cam.gia_tri` (giá trị deal) đổi theo.
  - Cũng xảy ra khi chỉ sửa Màu trên một dòng đã khoá thành tiền bằng tay.
- Vì sao CHẶN: đụng tiền, gặp ở thao tác thường, thành tiền đổi mà không có lời báo. Trái L5 của đặc tả ("không ghi đè im lặng").
- Sửa gọn: chỉ bỏ khoá khi hệ số thật sự đổi.
  Ví dụ ở `apQc`: `...('he_so' in x && Number(x.he_so) !== Number(d.he_so) && { thanh_tien_khoa: null })`.
  Hoặc `OQuyCach` không gửi `he_so` khi bằng `heSoCu`. Nên báo thêm "thành tiền khoá sẽ bỏ" khi dòng đang khoá.

---

## NÊN SỬA

### N1. CHECK mẫu để lọt hệ số m dài / m² thiếu trường A, B (hàm trả NULL nên CHECK coi là đạt)

- `database/563_quy_cach_mau.sql:46-50`. `(h ->> 'a') = any(v_so)` cho kết quả NULL khi thiếu `a` mà mẫu có trường số.
  CHECK coi NULL là đạt.
- Dò trên PGlite: `{"kieu":"m_dai"}` thiếu a → NULL. m² thiếu b → NULL. `a`/`b` là null → NULL. Ghi thật vào `hang_hoa_nhom` được.
- Đường thường vẫn gặp:
  - `HopMauQuyCach.jsx:52` gửi `a: heSo.a || null` khi người dùng chọn "m dài" mà để trống ô "Trường A".
  - `backend/src/routes/hangHoa.js:56` cho `a`/`b` là `nullish`.
  - Kết quả: mẫu lưu được, nhưng không bao giờ tính hệ số (`tinhHeSo` trả null). Không ai được báo.
- Đặc tả mục 5 hứa "mẫu lỗi khuôn bị hàm lưu chặn ngay". Không mất tiền (hệ số giữ nguyên), nên không CHẶN.
- Sửa: bọc `coalesce(…, false)` cho nhánh `m_dai` / `m2`. Zod đòi `a` khi `kieu` là `m_dai`, đòi `a`, `b` khi là `m2`.

### N2. CHECK mẫu nhận `{}` (không có khoá `truong`)

- `database/563_quy_cach_mau.sql:23-24`. `jsonb_typeof(p -> 'truong') <> 'array'` cho NULL khi thiếu khoá, nên `if` bỏ qua và hàm trả `true`.
  Dò: `quy_cach_mau_hop_le('{}')` = true. Ghi `quy_cach_mau = '{}'` vào bảng được.
- API chặn (zod `.min(1)`). Nhưng người có quyền gọi thẳng `/rpc/luu_mau_quy_cach` thì lưu được mẫu rỗng. Giao diện chịu được (`mau?.truong || []`).
  Nhóm hiện "✓ có mẫu" nhưng không có ô nào.
- Sửa: `coalesce(jsonb_typeof(p -> 'truong'), '') <> 'array'`.

### N3. "Áp dụng" khi chưa điền ô nào xoá chữ quy cách cũ của dòng

- `OQuyCach.jsx:40`: `quy_cach: chu || null`.
- Tái hiện:
  1. Dòng nhập tay hoặc từ Excel có quy cách "N3650 x C720, cánh kính".
  2. Bấm Theo mẫu. Hộp mở trống vì dòng chưa có `quy_cach_ct`.
  3. Bấm Áp dụng. Ô quy cách thành rỗng.
  - Điền một phần thì chữ cũ bị thay hẳn bằng chữ ghép. Hộp không hiện chữ cũ để so.
- Chưa Lưu thì tải lại trang là còn. Nhưng đặc tả mục 5 nói "chữ quy cách luôn còn".
- Sửa: `chu || d.quy_cach || null`. Hiện chữ đang có trong hộp, cạnh chữ ghép.

### N4. Form hàng hoá ghi đè chữ quy cách khi chữ đã đổi ngoài form (nhập CSV)

- `frontend/src/pages/HangHoa.jsx:182,191`. `tuDo` chỉ mở ở chế độ "gõ tự do" khi hàng **chưa** có `quy_cach_ct`.
  Hàng đã có `quy_cach_ct` thì khi lưu, `quy_cach` luôn được ghép lại từ `gt`.
- Tái hiện:
  1. Hàng TB-TREN lưu theo mẫu (`quy_cach_ct = {cao: 810}`).
  2. Nhập CSV đổi quy cách thành "Cao 810 × Sâu 350, cánh kính". CSV không gửi `quy_cach_ct`, nên CSDL giữ giá trị cũ.
  3. Mở form sửa giá rồi Lưu. Chữ thành "Cao 810 mm" và mất phần CSV. Form không hiện chữ cũ.
- Sửa: chỉ mở theo mẫu khi `hang.quy_cach === ghepQuyCach(mau, hang.quy_cach_ct)`. Hoặc khi chữ đang lưu khác chữ ghép thì hiện cả hai và hỏi.

### N5. Nhập Excel (chế độ thêm vào) xoá `quy_cach_ct` của mọi dòng đang có

- `frontend/src/components/module/khoi/HopNhapExcel.jsx:82-86`. Lấy dòng cũ rồi map lại từng trường, không có `quy_cach_ct`.
  `luu_dong_ban_ghi` xoá hết rồi chèn lại, nên `quy_cach_ct` về null.
- Tái hiện:
  1. Thẻ có dòng đã điền theo mẫu.
  2. Nhập Excel, không chọn "Thay dòng hàng hiện có".
  3. Mở lại "Theo mẫu" trên dòng cũ: hộp trống. Cảnh báo "Thiếu: …" cũng biến mất.
  - Chữ quy cách và hệ số còn nguyên. Không mất tiền.
- Sửa: thêm `quy_cach_ct: d.quy_cach_ct || null` vào map dòng cũ.

---

## GHI CHÚ

1. **564: ghi đúng điều cần.**
   - Sau 564, ACL của 4 hàm chỉ còn `postgres` và `service_role`. anon và authenticated gọi `/rpc` bị 42501, có test 564.
   - Hiện không có đường ghi nào dưới quyền authenticated chạm 3 bảng. Dò trên PGlite:
     - authenticated chỉ có `SELECT` trên `hang_hoa`, `hang_hoa_nhom` (không có `ban_ghi_dong`);
     - không có quyền cột ghi;
     - không có policy ghi;
     - **0** hàm security invoker ghi `ban_ghi_dong` / `hang_hoa` / `hang_hoa_nhom`;
     - 7 hàm definer ghi 3 bảng, cả 7 do `postgres` làm chủ;
     - trigger `ghi_nhat_ky` là definer.
   - Ghi qua `luu_hang_hoa`, `luu_dong_ban_ghi`, `luu_mau_quy_cach` và các hàm chép dòng (260…530) vẫn chạy CHECK được.

2. **564: một rủi ro về sau, cần ghi rõ.** Postgres kiểm quyền EXECUTE của hàm trong CHECK khi chạy **mọi** INSERT/UPDATE có dòng,
   **kể cả khi cột mới là null**.
   - Dò: một role có `UPDATE` trên `hang_hoa_nhom` nhưng không có EXECUTE, sửa cột `ten`, gặp `permission denied for function quy_cach_mau_hop_le`.
   - Vậy về sau, nếu ai cấp `insert/update` trên 3 bảng cho authenticated hoặc viết hàm `security invoker` ghi 3 bảng, mọi lần ghi sẽ hỏng.
     Lỗi không liên quan quy cách nên khó đoán ra.
   - Nên thêm một câu vào chú thích 564 hoặc `docs/modules/quy-cach-san-pham.md`.
   - Supabase thật: service_role còn quyền; Studio chạy bằng postgres. Không hỏng gì hôm nay.

3. **Quyền `luu_mau_quy_cach`: đạt.**
   - Khoá dòng nhóm (`for update`), rồi kiểm `quan_ly_hang_hoa(n.he_sinh_thai_id, n.cong_ty_id)` lấy từ chính dòng.
   - Chéo công ty và nhóm chung bị chặn (test 563 có cả hai chiều). Nhóm không có hoặc nhóm ở HST khác cùng báo 42501, không lộ có hay không.
   - Không nới quyền đọc: `quy_cach_mau` đọc theo RLS `doc` cũ của `hang_hoa_nhom`.

4. **`ban_ghi_dong.quy_cach_ct.nhom_id` không kiểm nhóm thuộc HST hay công ty của thẻ.** Chỉ kiểm dạng uuid (`563:57`).
   Người sửa được thẻ có thể ghi uuid nhóm bất kỳ. Không lộ gì: giao diện chỉ tra trong danh sách nhóm đọc được theo RLS.
   Ghi lại để Đợt 2 không dùng `nhom_id` này làm khoá tin cậy.

5. **Mẫu nhận khoá lạ và `nhan` là số.** Dò: `{"truong":[{…,"rac":"x"}],"khac":1}` đạt; `"nhan": 5` đạt. API (zod `.strict()`) chặn.
   Gọi thẳng RPC thì lưu được. Không có trần dung lượng cho cả mẫu. Ai gọi được hàm này cũng đã có quyền quản lý hàng, nên rủi ro thấp.

6. **Hàm chép dòng không mang `quy_cach_ct` sang thẻ khác.** Các hàm 260…530 (thẻ Sản xuất, Lắp đặt, đơn con…) chép dòng bằng danh sách cột cố định.
   Đúng ý đặc tả: chữ là bản chính. Thẻ con không mở lại được ô theo mẫu.

7. **Cảnh báo phụ.**
   - `HangHoa.jsx:180` tìm mẫu theo **tên** nhóm qua danh sách hàng đã tải. Nhóm riêng và nhóm chung trùng tên thì có thể hiện mẫu của nhóm kia
     (`luu_hang_hoa` ưu tiên nhóm riêng). Đã có ghi chú `shortcut` cho trường hợp nhóm chưa có hàng.
   - Có từ trước, không do 563: `luu_dong_ban_ghi` (thân 258) không ghi `mau_vat_lieu` (491). Dòng có màu vật liệu mà sửa qua bảng báo giá
     sẽ mất màu. Ngoài phạm vi PR này.

## Cổng còn lại theo CLAUDE.md

- PR có cột mới trên dòng hàng có giá trị tiền và sửa thân `luu_dong_ban_ghi` (hàm ghi tiền), nên **cần Codex 0 CHẶN trên commit cuối** (mục 2.5).
- Không đụng 5 hàm của mục 2.3.
- Sửa C1 thì kết luận này hết dùng; phải soát lại trên commit mới (vòng 2 chỉ kiểm phần đã sửa).
