# Soát nhóm TIỀN — nhánh `viec/pkmax-bit` @ `13e116d`

Phiên soát mới, chỉ đọc (CLAUDE.md 2.5). Không thay Codex: nhóm này đụng tiền nên vẫn cần **Codex 0 CHẶN** trên commit cuối.
Ngày soát: 04/12/2026.

## Phạm vi đã soát

- Migration (file chính + `_rollback.sql` + test): 299, 425, 460, 461, 480, 481, 482, 483, 500.
- Backend: `routes/chungTu.js` (đợt, sửa chứng từ, khoản thu), `routes/hanhTrinh.js` (phát sinh, đồng ý, đảo), `routes/banGhi.js`
  (xoá thẻ, dự kiến mua, gửi mua sớm, ghi đè cổng), `luong/thoChayNen.js` (nhắc đợt quá hạn), `ai/congCu.js` (chỉ xem có gọi hàm tiền không).
- Frontend: `KhoiHanhTrinh.jsx` (phát sinh), `KhoiChungTu.jsx`, `ChungTuChiTiet.jsx`, `lib/tienDeal.js`, `lib/duAnChiTiet.js` (chỉ phần lý do / hiện số).
- Chỗ giao với nhóm khác mà đụng tiền: `493_dao_phat_sinh.sql` (đảo phát sinh), `086` (`doi_trang_thai_chung_tu`, `kiem_quyen_tien`), `130` (`xoa_phat_sinh`).

## Kiểm cơ học (đạt)

| Kiểm | Kết quả | Bằng chứng |
|---|---|---|
| Trùng hàm: mỗi `create or replace` chép đúng thân file số lớn nhất trước đó | Đạt. Diff chỉ có phần thêm: `tien_du_an` 298→299, `yc_mua_tu_hang_muc` 282→299, `loai_mua_ngoai` 268→299, `ghi_phat_sinh` / `ds_phat_sinh_ban_ghi` 130→425→483, `thieu_thanh_toan` 262→460, `ghi_de_cong_giao` 275→460→500, `ghi_khoan_thu` / `xoa_khoan_thu` 086→461, `luu_dot_tt` 086→461→481, `ds_chung_tu` 191→461, `xoa_the` 244→480, `sua_chung_tu` 258→481, `tien_cac_du_an` 290→482, `ds_han_sap_toi` 445→482 | So thân bằng script (bỏ khoảng trắng) |
| Không file nào sau nhóm (tới 507, kể cả `350` trên `main`) viết lại các hàm trên | Đạt | grep toàn `database/`; `origin/main` đã nằm trong HEAD |
| Bản hoàn tác trả đúng thân cũ | Đạt cả 9 file (mọi hàm thay thân đều trả đúng bản trước; hàm mới thì drop) | So thân tự động |
| `security definer` thiếu revoke `anon`; trigger thiếu revoke `authenticated`; hàm nội bộ gọi được từ client; thiếu `search_path` | Đạt (25 hàm) | PGlite test tạm `zz_soat_tien3` (đã xoá) |
| `luu_dot_tt` chỉ còn một chữ ký sau 481 | Đạt | như trên |
| Đụng 5 hàm chung / `gop_doi_tac` | Không đụng. 460 / 500 chỉ **gọi** `chuyen_buoc` | grep |
| Test của nhóm + test liên quan | **16 đạt / 0 lỗi; 0 migration lỗi** (086, 130, 254, 262, 286, 290, 299, 425, 445, 460, 461, 480, 481, 482, 483, 493, 500) trên `13e116d` (+ thay đổi chưa commit ở `130` không thuộc phạm vi, `--skip 111`) | `node scripts/test-sql-pglite.mjs --skip 111 --tests …` |

## Phát hiện

### 1. CHẶN — Cổng giao hàng bị qua mặt bằng cách đi vòng qua cột huỷ (460)

- **File:** `database/460_cong_giao_moi_cot.sql:21-23` (`cong_tren_duong`).
- **Kịch bản:** deal chưa thu đủ đợt tới hạn. Điều phối (không có quyền ghi đè) kéo thẻ Lắp đặt sang cột **Huỷ** (không kiểm, đúng thiết kế),
  rồi kéo từ Huỷ sang cột **sau cổng** (hệ thống hỏi lý do lùi cột 486, gõ gì cũng được). `cong_tren_duong` chỉ xét cột cổng có
  `thu_tu > thu_tu cột cũ`; cột huỷ đứng sau cột cổng nên không còn cổng nào "trên đường" → lọt. Không ai được báo, không có lý do ghi đè.
  Đây đúng là lỗ C1 mà 460 nói đã đóng ("mọi đường đổi cột đều qua").
- **Bằng chứng (PGlite, `zz_soat_tien1`, dựng lại từ fixture test 460):** `chuyen_buoc(ld, ld_huy)` → OK; `chuyen_buoc(ld, ld_sau, 'Mở lại thẻ lắp đặt')` → OK,
  thẻ ở `ld_sau` trong khi `thieu_thanh_toan(ld)` vẫn khác null; không có tin "Ghi đè cổng" nào.
- **Sửa nhỏ nhất:** migration mới thay thân `cong_tren_duong`: đi ra từ cột huỷ coi như chưa qua cột nào
  (`left join public.module_buoc c on c.id = p_cu and c.pipeline_id = d.pipeline_id and c.loai <> 'huy'`). Thêm ca này vào test.

### 2. CHẶN — "Đảo" một phát sinh đang chờ khách đồng ý làm mất tiền nợ thật (483 × 493)

- **File:** `database/493_dao_phat_sinh.sql:70-74` (`ghi_phat_sinh_dao` không loại dòng `cho_khach`); `database/483_phat_sinh_cho_khach.sql:91-99`
  (`dong_y_phat_sinh` không chặn dòng đã bị đảo); `frontend/src/components/module/khoi/KhoiHanhTrinh.jsx:165-167` (ô "Đảo phát sinh nào" liệt kê
  mọi dòng `co_phi && so_tien > 0`, gồm cả dòng chờ khách).
- **Kịch bản:** Sale ghi phát sinh 3 tr "chờ khách đồng ý" (chưa có hoá đơn). Khách từ chối; Sale chọn "Giảm tiền → đảo phát sinh Thêm kệ"
  (màn hình gợi ý đúng việc này: "khách bớt đúng phần đã thêm"). Hệ thống lập **hoá đơn giảm −3 tr** trừ vào hoá đơn thật, dù 3 tr chưa
  từng vào sổ → còn phải thu thiếu 3 tr. Nếu sau đó khách lại đồng ý, "Khách đồng ý" vẫn bấm được → +3 tr, sổ về 11 tr trong khi đúng phải 14 tr.
- **Bằng chứng (PGlite, `zz_soat_tien2`, fixture test 483):** deal 11 tr; chờ khách 3 tr; `ghi_phat_sinh_dao(…, 3 tr, dòng chờ)` → OK;
  `tien_du_an`: doanh thu = còn phải thu = **8.000.000**; `dong_y_phat_sinh` → OK, doanh thu **11.000.000**.
- **Sửa nhỏ nhất:** `ghi_phat_sinh_dao` thêm `if t.cho_khach then raise exception 'Phát sinh đang chờ khách — khách không đồng ý thì xoá';`;
  `dong_y_phat_sinh` chặn khi `exists (… where dao_id = p_id)`; giao diện lọc `!p.cho_khach` trong ô đảo. Một migration mới thay thân hai hàm
  (chép thân 493 / 483). File 493 thuộc nhóm Sản xuất + thu mua — báo phiên soát nhóm đó.

### 3. CHẶN — Xoá phát sinh tăng đã bị đảo → trừ tiền hai lần (493; giao với 425)

- **File:** `database/130_hanh_trinh_phat_sinh.sql:233-252` (`xoa_phat_sinh` không xét `dao_id`); `493` chỉ chặn gia hạn cho dòng đã bị đảo;
  `KhoiHanhTrinh.jsx:205` hiện nút xoá cho mọi dòng không phải sự cố.
- **Kịch bản:** phát sinh tăng 3 tr (hoá đơn +3 tr) → khách bớt, đảo 3 tr (hoá đơn −3 tr) → đúng 11 tr. Người dùng "dọn" dòng tăng bằng nút xoá:
  hoá đơn +3 tr bị huỷ, hoá đơn −3 tr vẫn còn → doanh thu / còn phải thu 8 tr.
- **Bằng chứng (PGlite, `zz_soat_tien4`):** 14 tr → đảo → 11 tr → `xoa_phat_sinh(dòng tăng)` OK → **8.000.000**.
- **Sửa nhỏ nhất:** `xoa_phat_sinh` chặn dòng đã bị đảo (`exists … where dao_id = p_id`: "xoá phát sinh giảm đảo nó trước"); giao diện ẩn nút xoá
  cho dòng đó. Thuộc file 493 / 130 (nhóm Sản xuất + thu mua) — ghi ở đây vì sai số tiền.

### 4. NÊN SỬA — Hạ số tiền đợt đã tới hạn mở cổng mà không cần lý do, không báo (481)

- **File:** `database/481_sua_tien_bat_ly_do.sql:169-180` (`luu_dot_tt`, `v_doi` chỉ xét dời / bỏ hạn / xoá đợt).
- **Kịch bản:** cổng chặn vì đợt "Trước giao" 2 tr chưa thu. Người có quyền sửa thẻ đổi Cọc 1 tr → 0,5 tr, Trước giao 2 tr → 0,5 tr, Còn lại 7 tr → 9 tr
  (hạn giữ nguyên) → cổng mở. Không lý do, không tin cho người chốt tiền; nhật ký chỉ có trước / sau.
- **Bằng chứng (PGlite, `zz_soat_tien1`):** sau `luu_dot_tt` không lý do, `thieu_thanh_toan(ld)` = null; không có tin "Dời hạn đợt…".
- **Vì sao không CHẶN:** đầu file 481 ghi rõ "Đổi SỐ TIỀN đợt tới hạn: chỉ nhật ký như 461 (không thuộc việc này)" và có nhật ký. Nhưng kết quả
  giống hệt việc 481 muốn chặn (cổng mở không ai ghi đè). PM thấy thuộc mục tiêu 481 thì nâng thành CHẶN.
- **Sửa nhỏ nhất:** coi là "dời" khi tổng tiền các đợt tới hạn (theo `v_moc`) sau sửa < trước sửa và trước sửa chưa thu đủ; dùng chung câu lỗi lý do + tin.

### 5. NÊN SỬA — Giảm tiền rồi huỷ hoá đơn gốc → doanh thu, còn phải thu, Công nợ âm (425 + 086)

- **File:** `database/086_chung_tu_ban_hang.sql:191-201` (`doi_trang_thai_chung_tu` chỉ chặn huỷ khi có khoản thu); `425` để hoá đơn giảm âm đứng riêng.
- **Kịch bản:** hoá đơn 11 tr chưa thu, ghi giảm 1 tr, rồi huỷ hoá đơn gốc (để lập lại, hoặc deal dừng). Còn lại hoá đơn −1 tr: tab Tiền và
  Công nợ (461 lấy cả hoá đơn âm) hiện −1 tr. Deal dừng hẳn thì số âm treo mãi.
- **Bằng chứng (PGlite, `zz_soat_tien2`):** `tien_du_an` → doanh thu = còn phải thu = **−1.000.000**.
- **Sửa nhỏ nhất:** chặn huỷ hoá đơn khi tổng hoá đơn chưa huỷ của thẻ sau huỷ < 0 ("xoá phát sinh giảm trước"), hoặc huỷ kèm hoá đơn giảm.

### 6. NÊN SỬA — Gửi mua sớm một dòng làm mất các dòng cùng tên khi bàn giao xưởng (299)

- **File:** `database/299_thu_mua_tu_bao_gia.sql:137-139` (`yc_mua_tu_hang_muc` chống trùng theo tên + loại); `:55` (`du_kien_mua` khớp theo tên).
- **Kịch bản:** báo giá có hai dòng cùng tên (vd. "Bản lề giảm chấn" cho tủ trên và tủ dưới). Gửi mua sớm một dòng. Khi bàn giao xưởng, dòng kia
  bị bỏ vì trùng tên → thiếu hàng; tab Thu mua hiện cả hai dòng là "đã gửi".
- **Bằng chứng:** đọc mã, **KHÔNG CHẮC** dòng của thẻ Sản xuất có giữ id dòng deal để khớp chính xác hơn (chưa chạy PGlite).
- **Sửa nhỏ nhất:** khớp theo tên + loại nhưng trừ theo số lượng (tổng số lượng đã gửi sớm cùng tên), không bỏ cả dòng.

### 7. GHI CHÚ — Thu tiền và ghi giảm cùng lúc có thể vượt (461 / 425)

- `ghi_khoan_thu` khoá tư vấn `khoan_thu:<thẻ>` (`461:28`); `ghi_phat_sinh` giảm khoá dòng `ban_ghi` (`483:24`). Hai khoá khác nhau → thu 11 tr và giảm 1 tr
  cùng lúc đều qua kiểm → khách trả dư. Loại đồng thời (CLAUDE.md 2.5) → ghi nợ. Sửa: `ghi_khoan_thu` thêm `select … from ban_ghi where id = c.ban_ghi_id for update`.
  Chưa chứng minh (PGlite một phiên).

### 8. GHI CHÚ — Trạng thái thu tiền và lý do tự gõ đi vào dòng thời gian deal (460 / 500 / 481)

- `ghi_de_cong_giao` (`500:25-27`) và `luu_dot_tt` (`481:190-193`) ghi bình luận lên deal: tên đợt, hạn, "chưa thu đủ", lý do người dùng gõ. Ai xem được deal
  (kể cả thành viên chéo công ty, người không có "Xem giá trị tiền") đều đọc được. Hệ thống không chèn số tiền (test 460 / 500 kiểm), nhưng lý do
  tự do có thể chứa số. Đề xuất: chữ gợi ý dưới ô lý do "không ghi số tiền", hoặc chỉ gửi tin, không ghi bình luận.

### 9. GHI CHÚ — Nhật ký chứa số tiền (461 / 481)

- `xoa_khoan_thu` ghi `truoc.so_tien`; `luu_dot_tt` ghi số tiền từng đợt. Ai có `nhat_ky.xem` mà không có "Xem giá trị tiền" đọc được.
  Cùng cách với 254 (đã ghi tổng tiền). **KHÔNG CHẮC** phạm vi RLS 004 có giới hạn theo công ty hay không.

### 10. GHI CHÚ — Lần chạy đầu của thợ nhắc đợt quá hạn (482)

- `nhac_dot_qua_han` không giới hạn tuổi đợt. Khi chuyển dữ liệu phần mềm cũ sang (CLAUDE.md 2.8), lượt đầu sẽ gửi một loạt tin "quá hạn" cho mọi đợt cũ.
  Trước lần chuyển thật: đặt `da_nhac = han, da_bao_ql = han` cho đợt cũ, hoặc chỉ nhắc đợt quá hạn ≤ N ngày.

### 11. GHI CHÚ — Nhỏ

- `299:129`: yêu cầu mua tự tạo ghi "Phụ kiện" cho cả loại kính / thiết bị (chỉ chữ ghi chú).
- `480`: chỉ chặn xoá thẻ CRM; thẻ Sản xuất / Lắp đặt có hoá đơn phát sinh có phí vẫn xoá được → hoá đơn rời Công nợ. Đã ghi rõ trong phạm vi 480.
- Hoá đơn giảm (âm) sửa được qua `sua_chung_tu` với dòng giá ≥ 0 → lệch với `ban_ghi_phat_sinh.so_tien`. **KHÔNG CHẮC** giao diện cho sửa hoá đơn giảm.
- Test 299 không có ca hệ sinh thái khác và không có ca người thiếu `thu_mua.xem` cho nguồn chi phí mới (`bi_an`); quyền gọi hàm đã kiểm bằng test tạm.

## Không làm

- Không chạy trên Postgres thật (khoá, đồng thời, PostgREST). Không soát Codex. Không đọc hết `huong-dan.json` / trợ lý AI (chỉ xác nhận trợ lý gọi hàm bằng token người dùng).
- Không xem giao diện chạy thật; chỉ đọc mã phần tiền.

## Kết luận

- **Số CHẶN: 3** (#1 trong 460; #2 do 483 × 493; #3 trong 493 / 130 — #2 và #3 cũng cần báo phiên soát nhóm Sản xuất + thu mua).
- NÊN SỬA: 3 (#4, #5, #6). GHI CHÚ: 5 nhóm (#7–#11).
- **Chưa đạt 0 CHẶN.** Sửa xong phải soát lại trên commit mới (vòng 2 chỉ kiểm phần sửa), rồi thêm Codex 0 CHẶN vì đụng tiền.

---

## Vòng 2 — `viec/pkmax-bit` @ `ac39a41` (bản sửa: migration 510, commit `2d3c7a7`)

Chỉ kiểm phần đã sửa (CLAUDE.md 2.5): `database/510_chan_tien_huy_dao.sql`, `_rollback.sql`, `tests/510_chan_tien_dao_phat_sinh.test.sql`,
`tests/510_chan_tien_huy_cong.test.sql`, `KhoiHanhTrinh.jsx` (lọc dòng chờ khách khỏi ô đảo). Ngày 04/12/2026.

### Kiểm cơ học (đạt)

| Kiểm | Kết quả |
|---|---|
| Trùng hàm: thân 510 = thân trước + đúng phần vá | Đạt. `cong_tren_duong` 460 (+ `c.loai <> 'huy'`), `ghi_phat_sinh_dao` 493 (+ chặn `cho_khach`), `dong_y_phat_sinh` 483 (+ chặn đã bị đảo), `xoa_phat_sinh` 130 (+ chặn đã bị đảo). Không file nào sau 510 (tới 526) viết lại 4 hàm này |
| Hoàn tác trả đúng thân cũ | Đạt cả 4 hàm (460 / 493 / 483 / 130); quyền gọi đặt lại như cũ |
| Quyền gọi | Đạt: `cong_tren_duong` không ai gọi được từ client; 3 hàm còn lại không `anon`, có `authenticated`; đều `security definer` + `search_path = ''`, mỗi hàm một chữ ký |
| Không đụng 5 hàm chung, `gop_doi_tac` | Đạt |
| Test | 510 ×2, 130, 262, 425, 460, 465, 471, 476, 483, 500: **11 đạt / 0 lỗi; 222 migration (001…526), 0 migration lỗi** (`--skip 111`) |

### Chạy lại kịch bản PGlite của vòng 1 (file tạm `zz_soat_tien_v2*`, đã xoá)

| CHẶN | Kết quả |
|---|---|
| #1 kéo Lắp đặt sang Huỷ rồi sang cột sau cổng | **Đã đóng.** Bước 2 bị chặn "Chưa qua cổng giao hàng…", thẻ đứng ở Huỷ. Từ Huỷ về cột trước cổng vẫn được. Ghi đè từ Huỷ vẫn qua và **có** báo Sale (trước 510 ghi đè từ Huỷ không báo) |
| #2 đảo phát sinh chờ khách | **Đã đóng.** `ghi_phat_sinh_dao` báo "Phát sinh đang chờ khách…", doanh thu giữ 11 tr; khách đồng ý sau đó → 14 tr đúng. Giao diện không còn liệt kê dòng chờ khách |
| #3 xoá phát sinh tăng đã bị đảo (`xoa_phat_sinh`) | **Đường này đã đóng**: bị chặn, doanh thu giữ 11 tr. Lối ra hợp lệ chạy đúng: xoá giảm → 14 tr, rồi xoá tăng → 11 tr |

(Ghi chú cách test: lần chạy đầu có vài assert hỏng giả vì tôi gộp lệnh gọi hàm và kiểm số trong cùng một biểu thức `and` — Postgres không bảo đảm thứ tự. Tách ra thì đạt. Không phải lỗi của 510.)

### Phát hiện vòng 2

#### V2-1. CHẶN — #3 chưa đóng hết: huỷ thẳng hoá đơn của phát sinh tăng đã bị đảo vẫn trừ hai lần

- **File:** `database/086_chung_tu_ban_hang.sql:191-201` (`doi_trang_thai_chung_tu` — bản duy nhất, chưa ai thay thân) chỉ chặn huỷ khi hoá đơn có khoản thu;
  nút "Huỷ hoá đơn" ở `frontend/src/pages/ChungTuChiTiet.jsx:184-186` hiện cho mọi hoá đơn chưa thu, kể cả hoá đơn của phát sinh.
- **Kịch bản:** phát sinh tăng 3 tr (hoá đơn +3 tr) → đảo 3 tr (hoá đơn −3 tr) → 11 tr đúng. 510 chặn nút xoá phát sinh, người dùng mở hoá đơn +3 tr
  và bấm "Huỷ hoá đơn": hoá đơn +3 tr huỷ, hoá đơn −3 tr còn → **8 tr**. Cùng hậu quả với #3, chỉ khác đường đi; thao tác bình thường.
- **Bằng chứng (PGlite, `zz_soat_tien_v2d`, fixture test 483):** `doi_trang_thai_chung_tu(hoá đơn tăng, 'huy')` → OK; `tien_du_an` doanh thu = **8.000.000**.
- **Đường này có từ trước 510** (vòng 1 bỏ sót), nhưng nó làm #3 chưa đóng thật nên tính CHẶN.
- **Sửa nhỏ nhất:** migration mới thay thân `doi_trang_thai_chung_tu` (chép thân 086): hoá đơn là hoá đơn của phát sinh đã bị đảo
  (`exists (select 1 from ban_ghi_phat_sinh p where p.hoa_don_id = p_id and exists (select 1 from ban_ghi_phat_sinh g where g.dao_id = p.id))`)
  thì báo "Phát sinh của hoá đơn này đã bị đảo — xoá phát sinh giảm trước". Thêm ca vào test 510. (Gộp luôn được NÊN SỬA #5 vòng 1 — chặn huỷ khi tổng hoá đơn của thẻ sau huỷ < 0 — vì cùng hàm, cùng chỗ.)

#### V2-2. GHI CHÚ — Nút xoá vẫn hiện trên dòng tăng đã bị đảo

- `KhoiHanhTrinh.jsx:205`: bấm thì máy chủ báo lỗi rõ ("xoá phát sinh giảm đảo nó trước"), không sai số. Có thể ẩn nút hoặc thêm chữ gợi ý; không bắt buộc.

### Kết luận vòng 2

- #1, #2: **đã đóng**. #3: đóng đường `xoa_phat_sinh`, **còn đường "Huỷ hoá đơn"** (V2-1).
- Bản sửa 510 không mở lỗ mới: quyền gọi, trùng hàm, hoàn tác đều đạt.
- **Số CHẶN vòng 2: 1 (V2-1). Chưa đạt 0 CHẶN.** Đây là vòng 2, vòng tối đa theo CLAUDE.md 2.5. Lỗ này là lỗ thật (thao tác bình thường),
  không phải loại hiếm nên không ghi nợ được: phải sửa rồi soát lại trên commit mới, chỉ kiểm phần sửa. Sau đó vẫn cần Codex 0 CHẶN vì đụng tiền.

---

## Kiểm lại 511 — `viec/pkmax-bit` @ `3f3ee61` (bản sửa V2-1: commit `9d92d78`)

Chỉ kiểm phần sửa: `database/511_chan_huy_hoa_don_da_dao.sql`, `_rollback.sql`, ca mới trong `tests/510_chan_tien_dao_phat_sinh.test.sql`. Ngày 04/12/2026.

| Kiểm | Kết quả |
|---|---|
| Trùng hàm | Đạt. `doi_trang_thai_chung_tu` = thân 086 (bản duy nhất trước đó) + đúng đoạn chặn hoá đơn của phát sinh đã bị đảo. Không file nào sau 511 (tới 530) viết lại hàm |
| Hoàn tác | Đạt: trả đúng thân 086 |
| Quyền gọi | Đạt: không `anon`, có `authenticated`, `security definer` + `search_path = ''`, một chữ ký |
| Đường huỷ hoá đơn khác | Chỉ `xoa_phat_sinh` (130 / 510) còn đặt `trang_thai = 'huy'` thẳng, và 510 đã chặn dòng đã bị đảo. Không còn đường thứ ba (grep `database/`) |
| 5 hàm chung, `gop_doi_tac` | Không đụng |
| Test | 086, 130, 254, 425, 460, 461, 483, 490, 500, 510 ×2 + kịch bản tạm: **12 đạt / 0 lỗi; 227 migration (001…530), 0 migration lỗi** (`--skip 111`) |

**Kịch bản "Huỷ hoá đơn" chạy lại (PGlite, file tạm `zz_soat_tien_511`, đã xoá):**

- Tăng 3 tr → đảo 3 tr → huỷ thẳng hoá đơn tăng: **bị chặn** ("Phát sinh của hoá đơn này đã bị đảo…"), doanh thu giữ **11 tr**. **V2-1 đã đóng.**
- Không mở lỗ mới:
  - Huỷ thẳng hoá đơn **giảm** vẫn được, số về 14 tr. Đúng: bỏ việc giảm.
  - Lối ra hợp lệ chạy: xoá dòng giảm, rồi huỷ hoá đơn tăng → 11 tr.
  - Hoá đơn thường vẫn huỷ được.

GHI CHÚ nhỏ: nút "Huỷ hoá đơn" (`ChungTuChiTiet.jsx:184`) vẫn hiện cho hoá đơn tăng đã bị đảo. Bấm thì máy chủ báo lỗi rõ, không sai số. Giống V2-2.

### Kết luận nhóm tiền sau 511

- 3 CHẶN vòng 1 (#1–#3) và V2-1: **đã đóng**, đều chứng minh bằng PGlite.
- Bản sửa 510 + 511 không mở lỗ mới.
- **Số CHẶN: 0. Nhóm tiền đạt 0 CHẶN trên `3f3ee61`.**
- Còn mở, không chặn gộp: NÊN SỬA #4 (481, hạ tiền đợt tới hạn), #5 (giảm rồi huỷ hoá đơn gốc ra số âm), #6 (299, dòng cùng tên); GHI CHÚ #7–#11, V2-2.
- Vẫn cần **Codex 0 CHẶN** trên commit cuối vì nhóm này đụng tiền (CLAUDE.md 2.5). Kết luận này hết dùng nếu có thêm sửa sau `3f3ee61`.
