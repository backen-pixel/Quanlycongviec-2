# Quy cách sản phẩm: đặc tả

Lập 09/12/2026. **Trạng thái: [pkmax-bit 09/12]** duyệt Đợt 1 với mặc định mục 9 (giai đoạn phát triển). Đợt 1: migration 563. Mục 9 còn mở.

**Việc:** thay ô chữ quy cách tự do bằng **mẫu quy cách theo nhóm hàng**. Mỗi nhóm hàng khai danh sách trường
(vd. Tủ bếp: Ngang, Cao, Sâu, Thùng, Cánh, Màu, Tay nắm). Dòng báo giá điền theo mẫu; phần mềm tự ghép thành chữ quy cách
và tự tính hệ số (m², m dài). Xưởng, lắp đặt, thu mua, bản in vẫn đọc chữ quy cách như hôm nay, nên thấy đủ trường.

**Nền xây** (ADR-0001):
- Xây tiếp trên phần đã có ở QLCV-2: `065_hang_hoa.sql` (nhóm hàng, hàng hoá, quyền), `250_dong_hang_quy_cach.sql` (quy cách, hệ số trên dòng),
  `252_hang_hoa_thue_quy_cach.sql` (quy cách trên hàng hoá), `258_gia_von.sql` (thân hàm đang chạy).
- Luồng QLCV1 (`origin/main` b6ff5708, chỉ đọc): dòng báo giá / đơn / hoá đơn có cột cứng `height`, `width`, `length`, `weight`
  (`database/22_quotation_excel_columns.sql`, `24_item_full_columns.sql`). QLCV-2 không chép cột cứng: mỗi ngành hàng cần trường khác nhau.
- Luật lấy từ docs/13: TT5 (đặc tả trước, cửa đọc danh sách), TT1 (chứng từ là bản chụp, không hồi tố).

---

## 0. Kiểm kê: QLCV-2 đã có gì

| Chỗ | Có gì | Thân / file |
|---|---|---|
| `hang_hoa_nhom` | `id, he_sinh_thai_id, cong_ty_id, ten`. `cong_ty_id` null = nhóm dùng chung cả HST | 065:17 |
| `hang_hoa.quy_cach` | Chữ ≤ 200 ký tự. Chọn hàng vào dòng báo giá thì chép sang | 252:8; `KhoiChungTu.jsx:217` |
| `ban_ghi_dong.quy_cach`, `he_so` | Chữ ≤ 200; hệ số > 0, thành tiền = SL × hệ số × ĐG × (100 − CK%) | 250:12 |
| `chung_tu_dong.quy_cach`, `he_so` | Chép từ dòng thẻ khi lập báo giá / đơn / hoá đơn | 250:24; `tao_chung_tu` thân 258 |
| `ban_ghi_dong.mau_vat_lieu` | Màu / mã vật liệu của hạng mục Sản xuất (≤ 100) | 491 |
| Quyền ghi hàng hoá | `quan_ly_hang_hoa(hst, cong_ty)`: nhóm chung → quản trị HST; nhóm riêng → `hang_hoa.quan_ly` ở công ty đó | 065:52 |
| Quyền đọc | RLS `thay_hang_hoa`: thành viên HST thấy hàng chung, thành viên công ty thấy hàng riêng | 065:44 |
| Hàm đang chạy | `luu_hang_hoa`, `luu_dong_ban_ghi`, `ds_dong_ban_ghi`, `tao_chung_tu`: thân ở 258 | 258 |
| Chỗ đọc chữ quy cách | Hạng mục SX (`HangMucSx.jsx`), đơn con (`HopSxCon.jsx`), lắp đặt (`KhoiLapDat.jsx`), thu mua (`KhoiThuMua.jsx`), chứng từ + bản in (`ChungTuChiTiet.jsx`, 251), nhập Excel báo giá (`HopNhapExcel.jsx`) | — |

**Lỗ thấy khi đọc:** quy cách là chữ tự do nên mỗi Sale ghi một kiểu ("N3650xC720", "Ngang 3650 × Cao 720"), hay thiếu số đo;
hệ số m² phải tính tay; xưởng phải hỏi lại. `KhoiChungTu.jsx` đã 565 dòng (quá 400): phần mới phải ở file riêng.

---

## 1. Tư tưởng hoá

- **Mục tiêu:** dòng hàng tới xưởng có đủ số đo và vật liệu theo một cách ghi chung, không phải hỏi lại Sale.
- **Một chỉ số:** tỉ lệ dòng hàng của đơn hàng đã chốt **đủ trường bắt buộc** theo mẫu (mục tiêu ≥ 95%).
- **Ranh giới không vượt:**
  - Không đổi tiền: không cộng chênh giá theo lựa chọn (đó là phương án "danh mục lựa chọn có giá", không chọn).
  - Không đổi chứng từ đã lập: báo giá, đơn, hoá đơn giữ chữ quy cách và hệ số lúc lập.
  - Không đổi cách xưởng / lắp / thu mua đọc: họ vẫn đọc chữ quy cách.
- **Chủ dữ liệu:** mẫu thuộc nhóm hàng; người giữ quyền Quản lý hàng hoá (nhóm riêng) hoặc quản trị HST (nhóm chung).
  Giá trị trên dòng thuộc người sửa được thẻ.
- **Quyết định để người:** đổi hệ số sau khi tự tính (vd. làm tròn theo thoả thuận với khách) vẫn sửa tay được.

---

## 2. Công thức hoá (luật "nếu … thì …")

| # | Luật | Tứ hợp |
|---|---|---|
| L1 | Nếu nhóm hàng **không có mẫu** thì ô quy cách là ô chữ như hôm nay (phương án giữ như cũ). | lệ: không phá luồng đang dùng |
| L2 | Nếu nhóm có mẫu thì dòng hàng điền theo mẫu; chữ quy cách = các trường có giá trị, theo thứ tự mẫu, dạng `Nhãn giá_trị đơn_vị`, nối bằng ` × ` cho trường số và ` · ` cho trường còn lại. Vd. `Ngang 3650 × Cao 720 × Sâu 560 · Thùng MDF chống ẩm · Màu Trắng sứ`. | lý: một cách ghi, hai người ra cùng chữ |
| L3 | Chọn hàng có giá trị mặc định (vd. Tủ bếp trên: Cao 810, Sâu 350) thì dòng nhận sẵn các giá trị đó; người dùng sửa được. | tình: Sale đỡ gõ |
| L4 | Cách tính hệ số của mẫu: **cái** (không đổi hệ số) · **m dài** = trường A ÷ 1000 · **m²** = A × B ÷ 1 000 000. Đơn vị số đo là mm. Làm tròn 6 số lẻ (khớp `numeric(14,6)`). Thiếu A hoặc B thì không tính, giữ hệ số đang có. | lý: hết tính tay |
| L5 | Người dùng sửa tay hệ số sau khi tự tính thì giữ số tay; điền lại số đo thì tính lại và báo "hệ số đã tính lại". | tình: không ghi đè im lặng |
| L6 | Trường **bắt buộc** còn trống: dòng hiện viền vàng và "Thiếu: Cao, Màu". **Không chặn** lưu báo giá (lúc tư vấn chưa đo). Chặn ở đâu: xem câu Q1 mục 9. | tình: không chặn Sale khi chưa đo |
| L7 | Sửa mẫu (thêm, bớt, đổi nhãn trường) **không** đổi dòng và chứng từ cũ: chữ quy cách đã lưu giữ nguyên. Mở lại dòng cũ: trường còn mã thì hiện giá trị cũ, trường đã bỏ thì mất khỏi ô nhưng chữ cũ vẫn còn đến khi người dùng lưu lại. | lệ: TT1 bản chụp, không hồi tố |
| L8 | Trường lựa chọn chỉ nhận giá trị trong danh sách; có thể bật "cho gõ khác" từng trường. | lý: ghi chung một cách |

Không có con số nghiệp vụ mới (thuế, chiết khấu, ngưỡng). Mẫu là cấu hình biểu mẫu, không phải luật có phiên bản; L7 giữ lịch sử bằng bản chụp trên dòng.
Nếu sau này cần m² tối thiểu (vd. tính tối thiểu 1 m²) thì đó là con số luật, phải vào bảng luật có phiên bản (TT5 luật 3): câu Q2.

---

## 3. Số hoá (dữ liệu, quyền)

### 3.1 Dữ liệu (một migration, số trống tiếp theo `docs/15-chia-vung.md` mục 2; hiện cao nhất 562)

| Cột mới | Kiểu | Ý nghĩa |
|---|---|---|
| `hang_hoa_nhom.quy_cach_mau` | jsonb, null = không có mẫu | `{ "truong": [...], "he_so": { "kieu": "cai" \| "m_dai" \| "m2", "a": "<mã>", "b": "<mã>" } }` |
| `hang_hoa.quy_cach_ct` | jsonb, null | Giá trị mặc định của hàng: `{ "<mã>": giá_trị }` |
| `ban_ghi_dong.quy_cach_ct` | jsonb, null | Giá trị đã điền: `{ "nhom_id": "...", "gt": { "<mã>": giá_trị } }` |

Một trường trong `truong`: `{ ma, nhan, kieu: "so" | "chon" | "chu", don_vi?, lua_chon?: [...], cho_go_khac?: bool, bat_buoc?: bool }`.

Kiểm ở CSDL (CHECK hoặc trong hàm lưu): ≤ 20 trường; `ma` khớp `^[a-z0-9_]{1,30}$`, không trùng; `nhan` ≤ 50 ký tự; ≤ 50 lựa chọn,
mỗi lựa chọn ≤ 100 ký tự; `he_so.a`/`b` phải là mã của trường kiểu `so`. Giá trị điền: ≤ 20 khoá, mỗi giá trị ≤ 100 ký tự.

`chung_tu_dong` **không** thêm cột: chứng từ chỉ cần chữ quy cách và hệ số (đã có). `tao_chung_tu` không sửa.

**Chữ quy cách vẫn là bản chính** (in, xưởng, lắp, thu mua đọc). `quy_cach_ct` chỉ để mở lại ô theo mẫu. Màn ghép chữ theo L2 và gửi cả hai;
hàm lưu kiểm cỡ, không ghép lại. Đánh đổi: gọi API thẳng có thể gửi chữ lệch với `quy_cach_ct`; chấp nhận vì chữ là thứ được in và hiện,
không có quyết định tiền nào đọc `quy_cach_ct`.

### 3.2 Ai được gì

| Việc | Ai | So với hôm nay |
|---|---|---|
| Xem mẫu | Ai thấy nhóm hàng (RLS `thay_hang_hoa`, không đổi) | như cũ |
| Sửa mẫu nhóm chung | Quản trị HST | như cũ (cùng quyền sửa hàng chung) |
| Sửa mẫu nhóm riêng | `hang_hoa.quan_ly` ở công ty đó | như cũ |
| Điền quy cách trên dòng | Người sửa được thẻ và xem được giá trị tiền (`luu_dong_ban_ghi` không đổi cổng) | như cũ |

**SIẾT / NỚI:** không nới, không siết. Không thêm quyền mới, không thêm kênh đưa dữ liệu ra ngoài công ty.

### 3.3 Hàm

| Hàm | Thay đổi |
|---|---|
| `luu_mau_quy_cach(p_nhom uuid, p_mau jsonb)` **mới** | Kiểm `quan_ly_hang_hoa(nhóm.hst, nhóm.cong_ty)`, kiểm khuôn (3.1), lưu, ghi `nhat_ky` (UPDATE, `cot_doi: quy_cach_mau`). `p_mau` null = bỏ mẫu |
| `luu_hang_hoa` | Thân 258 + nhận khoá `quy_cach_ct` (thiếu khoá thì giữ cũ, như 252) |
| `luu_dong_ban_ghi` | Thân 258 + nhận và lưu `quy_cach_ct` |
| `ds_dong_ban_ghi` | Thân 258 + trả `quy_cach_ct` |

Không đụng 5 hàm chung (CLAUDE.md 2.3) và `gop_doi_tac`.

**Cửa đọc danh sách (TT5 luật 2):** `GET /hang-hoa` đã đọc nhóm (`nhom:hang_hoa_nhom(id, ten)`); thêm `quy_cach_mau` vào select, và
thêm `GET /hang-hoa/nhom` (mới) trả danh sách nhóm kèm mẫu cho màn Mẫu quy cách và cho dòng không gắn hàng.
Ghi mẫu: `PUT /hang-hoa/nhom/:id/mau` (mới, zod) → `luu_mau_quy_cach`.

---

## 4. Hiện thực hoá (màn hình, luồng)

1. **Trang Hàng hoá → nút "Mẫu quy cách"** (hộp thoại kéo được, theo docs/05): chọn nhóm → danh sách trường (thêm, xoá, lên / xuống,
   nhãn, kiểu, đơn vị, lựa chọn, bắt buộc) → cách tính hệ số → **xem trước** chữ quy cách với số mẫu. Nút Lưu. Component riêng
   `components/hangHoa/HopMauQuyCach.jsx`.
2. **Form hàng hoá:** nhóm có mẫu thì hiện các ô theo mẫu để nhập giá trị mặc định (chữ quy cách tự ghép); có link "Gõ tự do" để quay về ô chữ.
3. **Dòng hàng trên thẻ (KhoiChungTu):** cạnh ô quy cách thêm nút ✎ "Điền theo mẫu" mở ô nổi `components/module/khoi/OQuyCach.jsx`:
   các trường của mẫu; dòng không gắn hàng thì chọn nhóm trước. Đóng ô: ghép chữ (L2), tính hệ số (L4–L5). Thiếu trường bắt buộc: viền vàng (L6).
   Ô chữ vẫn sửa tay được như cũ.
4. Hàm thuần `frontend/src/lib/quyCach.js`: `ghepQuyCach(mau, gt)`, `tinhHeSo(mau, gt)`, `thieuBatBuoc(mau, gt)` (có test).
5. Không đổi: Sản xuất, Lắp đặt, Thu mua, chứng từ, bản in, nhập Excel báo giá (vẫn chữ).
6. AI: không thêm công cụ. Cập nhật mô tả trang Hàng hoá trong `backend/src/ai/kien-thuc/huong-dan.json` và "Cách dùng trang này".

**Tắt phần mới thì việc vẫn chạy bằng người:** bỏ mẫu của nhóm (L1) là về ô chữ như cũ.

---

## 5. Báo cáo hoá

- Nhật ký: sửa mẫu ghi `nhat_ky` (ai, nhóm, lúc nào); sửa hàng hoá đã có trigger `ghi_nhat_ky`; sửa dòng hàng như cũ.
- Chỉ số (mục 1): đếm dòng `ban_ghi_dong` của thẻ đã chốt đơn có mẫu mà thiếu trường bắt buộc. Đợt 1 chỉ có cảnh báo trên dòng;
  ô số trên Tổng quan để Đợt 2.
- Hỏng âm thầm: mẫu lỗi khuôn bị hàm lưu chặn ngay; chữ quy cách luôn còn, nên lỗi ở ô theo mẫu không làm mất số đo.

## 6. Sửa chữa hoá

- Người sửa tay hệ số sau khi tự tính (L5) và người bấm "Gõ tự do" trên nhóm có mẫu là dấu hiệu mẫu chưa hợp. Đợt 1 chưa đếm;
  xem lại mẫu sau 1 tháng dùng thử bằng cách hỏi Sale và xưởng.

## 7. Kiểm chứng (xong khi)

- Test SQL (PGlite) `database/tests/<số>_quy_cach_mau.test.sql`:
  lưu mẫu đúng khuôn; chặn mẫu sai khuôn (mã trùng, > 20 trường, `he_so.a` không phải trường số);
  **chéo công ty**: người có `hang_hoa.quan_ly` ở công ty A không sửa được mẫu nhóm riêng của công ty B, không sửa được nhóm chung;
  `luu_dong_ban_ghi` lưu và `ds_dong_ban_ghi` trả `quy_cach_ct`; lập báo giá sau đó vẫn chép chữ quy cách + hệ số, không lỗi;
  `luu_hang_hoa` thiếu khoá `quy_cach_ct` thì giữ giá trị cũ.
- Test JS `frontend/src/lib/quyCach.test.js`: ghép chữ, m², m dài, thiếu A/B, trường bắt buộc.
- Test backend: route nhóm kiểm đầu vào (zod).
- `npm --prefix frontend run build` đạt. Dòng `KẾT QUẢ` PGlite có 0 lỗi và 0 migration lỗi.
- Thử vai Sale (chỉ bấm giao diện): tạo mẫu Tủ bếp, thêm dòng, điền theo mẫu, lập báo giá, mở thẻ Sản xuất thấy đủ chữ quy cách.

## 8. Đề xuất chia đợt

- **Đợt 1 (một PR):** mục 3 + mục 4. Rollback: bỏ 3 cột, bỏ `luu_mau_quy_cach`, trả thân 258 cho 3 hàm.
- **Đợt 2 (sau khi chốt mục 9):** chặn ở bàn giao Sản xuất khi thiếu trường bắt buộc (Q1); nối trường "Màu" sang `mau_vat_lieu` (491);
  ô số chỉ số trên Tổng quan; nhập Excel báo giá tách quy cách theo mẫu; dòng phát sinh (`hanhTrinh.js`) điền theo mẫu.

## 9. Cần chốt

| # | Câu hỏi | Mặc định trong lúc chờ |
|---|---|---|
| Q1 | Thiếu trường bắt buộc thì chặn ở đâu: không chặn / chặn chốt đơn / chặn bàn giao Sản xuất? | Không chặn, chỉ cảnh báo vàng (L6) |
| Q2 | Có cần m² tối thiểu hoặc làm tròn (vd. tối thiểu 1 m², làm tròn 0,1 m²) không? Nếu có thì là luật có phiên bản. | Không: tính đúng số đo |
| Q3 | Công ty có cần mẫu riêng cho nhóm dùng chung (ghi đè mẫu của HST) không? | Không: nhóm chung một mẫu, quản trị HST sửa |
| Q4 | Có cần mẫu ở mức hàng (một hàng khác mẫu nhóm) không? | Không: mẫu theo nhóm; hàng khác hẳn thì cho vào nhóm khác |
