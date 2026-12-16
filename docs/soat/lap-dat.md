# Soát nhóm Lắp đặt + sự cố — nhánh `viec/pkmax-bit`

Soát ở phiên mới, chỉ đọc (CLAUDE.md 2.5). Commit soát: **`13e116d`**. Cây làm việc có một thay đổi chưa commit ở `database/130_hanh_trinh_phat_sinh.sql`,
không thuộc phạm vi; runner PGlite đọc file trên đĩa nên mọi số dưới đây chạy trên `13e116d` cộng thay đổi đó.
Không sửa code, không migration, không commit, không chạm CSDL dev. File thử tạm `database/tests/zz_soat_ld1…4.test.sql` đã xoá sau khi chạy.

**Phạm vi:** migration 297, 298, 470, 471, 476, 495, 496, 497, 507 (file chính, `_rollback.sql`, test; 507 được test trong `506_chua_qua_cong_can_xuong.test.sql`).
Backend `backend/src/routes/banGhi.js` (lịch lắp, thùng rác, lịch giao, nghiệm thu, giao không thành, giờ lắp, thông tin lắp, SĐT khách),
`backend/src/routes/hanhTrinh.js` (sự cố, đóng sự cố, đơn làm lại). Frontend `DieuPhoiLap.jsx`, `lib/dieuPhoiLap.js`, `LichLapTuan.jsx`,
`khoi/KhoiLapDat.jsx`, `khoi/SuCo.jsx`, `khoi/OLichGiao.jsx`, `ThungRac.jsx`, chỗ bắt lỗi nghiệm thu ở `ModulePage.jsx` / `ChiTietBanGhi.jsx`.

## Đã kiểm, đạt

| Mục | Kết quả | Cách kiểm |
|---|---|---|
| Test của nhóm | **9 đạt / 0 lỗi; 0 migration lỗi** (297, 298, 470, 471, 476, 495, 496, 497, 506) — áp 215 migration 001…507 | `PGLITE_DIR=… node scripts/test-sql-pglite.mjs --tests 297_,298_,470_,471_,476_,495_,496_,497_,506_` |
| Test có ca hỏng và ca chéo công ty | Có ở cả 9 file (Lắp B, Sale khác, quản đốc xưởng bị chặn; bắt lý do, bắt mức, chặn xoá sự cố…) | đọc test |
| Trùng hàm: `create or replace` chép thân mới nhất | Đạt. `tao_the_ldvc` 298→497 chỉ khác dòng "Địa chỉ lắp" (diff); `bao_su_co` / `dong_su_co` / `trang_thai_su_co` 471→507, `su_co_cho_xuong` 495→507, `su_co_truoc_them` 471→476: chỉ thêm; `dat_lich_giao` (470) giữ đủ kiểm của `dat_ngay_giao` / `dat_gio_giao` 402 (quyền Sale, thẻ kết thúc, quá khứ, sau ngày lắp, báo, đồng bộ lịch hẹn); thân mới nhất của hàm 298 sửa: `tien_du_an` ở 299 còn nhánh `phi_vc_ld`, `tra_lap_dat` ở 506 còn phần 298, `thong_tin_lenh` và `chi_tiet_ban_ghi` (297) chưa ai sửa sau | grep mọi `function public.<tên>(`, diff thân |
| 5 hàm chung + `gop_doi_tac` | Không file nào trong phạm vi viết lại thân (`chuyen_buoc` chỉ được gọi ở 298, 495, 497). Xem G5 về trigger | grep |
| `security definer` / trigger thiếu revoke | Đạt. 16 hàm nội bộ / trigger (`bao_tin_su_co`, `su_co_truoc_them`, `su_co_khong_xoa`, `the_sx_cua_ld`, `viec_mo_lap(_chu)`, `chan_nghiem_thu_mo`, `su_co_xet_han_nhan`, `ld_cua_deal`, `lich_the_lap`, `doi_doi_lap`, `doi_dia_chi_the_lap`, `dia_chi_khach_doi`, `bao_xuong_su_co`, `nhat_ky_xoa_con`, `bao_lenh_khi_deal_dung`) không còn EXECUTE cho `authenticated` / `anon`; 23 hàm mở không còn EXECUTE cho `anon` | PGlite, `has_function_privilege` (ca S3) |
| Sự cố không xoá trực tiếp | Đạt: bảng `ban_ghi_phat_sinh` không cấp quyền ghi cho client (130); xoá qua `xoa_phat_sinh` bị trigger 471 chặn | grep quyền bảng |
| Đội lắp thấy tiền | Đạt với vai mặc định: `doi_lap` không có `ldvc.xem_nhay_cam` (phí VC chỉ điều phối thấy); dòng hàng chép sang thẻ Lắp đặt `don_gia = 0`; tin sự cố, giao không thành không có số tiền | PGlite (`pham_vi_hieu_luc`), đọc mã |
| Xem SĐT qua nút | Đạt: `xem_sdt_lenh_lap` ghi `nhat_ky` XEM mỗi lần; thẻ xong thì cần quyền chốt | test 298 |
| Ngày / giờ lấy hàng, lắp nhiều ngày | Đạt: lấy hàng không quá khứ (giờ VN), không sau ngày lắp đầu; đổi lịch đã hẹn bắt lý do; `dat_ngay_lap` (466) chặn dời lắp trước ngày lấy hàng; `tra_lap_dat`, `doi_lap_ngay`, `trungLich` tính cả khoảng lắp nhiều ngày; hạn nhận hàng `sau_han_nhan` đổi đúng múi giờ | đọc mã + test 470, 495, 496 |
| Hoàn tác | 507, 497, 496, 495, 476, 470 chạy được (507 cần chạy trước 506/505); áp lại đủ 7 file rồi 9 test vẫn đạt. **471 lỗi** — xem N1 | script PGlite tạm (rollback rồi áp lại) |

## Phát hiện

### C1. **CHẶN** — SĐT khách trong tiêu đề deal tới đội lắp công ty khác, không qua nhật ký (298 V1 chưa đạt)

- **File:** `database/497_dia_chi_lap.sql:173` (`tao_the_ldvc` lấy `s.tieu_de` của thẻ SX = tiêu đề deal); `database/298_lap_dat_dot_0.sql:298`
  (`thong_tin_lenh` trả `deal.tieu_de`); `database/506_nhan_canh_bao_lenh.sql:55` (`tra_lap_dat` trả `tieu_de`); `database/297_thung_rac_vet_xoa.sql:117`
  (`chi_tiet_ban_ghi.lien_ket` trả tiêu đề thẻ SX nguồn). Nguồn SĐT: `frontend/src/pages/ModulePage.jsx:175` ghép "Tên — SĐT" vào tiêu đề khi tạo thẻ.
- **Kịch bản hỏng:** Sale tạo lead có SĐT như bình thường → tiêu đề "Nguyễn Thị Lan — 0903298298" → deal → bàn giao SX → bàn giao Lắp đặt cho công ty lắp khác.
  Đội lắp mở thẻ, Lịch lắp tuần, bảng điều phối: thấy **tên đầy đủ + SĐT**, không bấm nút, không có dòng nhật ký. Trái 298 V1 và TT6 luật 6 [mặc định 21/11]
  ("đội lắp chỉ thấy tên viết tắt + địa chỉ lắp, SĐT che; xem SĐT có nhật ký"). 298 tự ghi "còn hở: tiêu đề có thể có tên đầy đủ" nhưng không nói SĐT.
- **Bằng chứng (PGlite, `zz_soat_ld1`, fixture test 298, chỉ đổi tiêu đề deal):** đăng nhập đội lắp (công ty lắp, vai `doi_lap`):
  S1a `select tieu_de from ban_ghi` (RLS) = `Nguyễn Thị Lan — 0903298298`; S1b `thong_tin_lenh.deal.tieu_de` = như trên; S1c `thong_tin_lenh.goc.tieu_de` = như trên;
  S1d `tra_lap_dat` = như trên; S1e `chi_tiet_ban_ghi(ld).lien_ket` = như trên; S1f số dòng nhật ký XEM SĐT của đội = **0**.
- **Liên quan:** phiên soát quyền (`docs/soat/quyen.md` mục 5) ghi đường này là GHI CHÚ ("không phải lỗ mới"). Phiên này xếp CHẶN vì 298 tuyên bố đã che SĐT
  cho đội lắp, PGlite chứng minh còn 5 đường, và đây là thao tác bình thường (CLAUDE.md 2.5: lỗ thật phải sửa trước khi gộp). **PM chốt mức.**
  Phần "tên khách tới đâu" là [CHỜ ANH CHỐT] QC-1a; riêng bỏ SĐT không cần chờ vì luật TT6 luật 6 đã có.
- **Đề xuất sửa nhỏ nhất (migration mới, SIẾT):** viết một hàm `bo_sdt(text)` (bỏ đoạn ` — <chữ số>` như regex 298 dùng cho mô tả); `tao_the_ldvc` dùng
  `bo_sdt(s.tieu_de)`; `thong_tin_lenh` và `tra_lap_dat` trả `bo_sdt(tieu_de)` khi người xem không có quyền xem deal; sửa dữ liệu cũ của thẻ Lắp đặt như 298 đã làm với mô tả.
  Thêm test: đội lắp công ty khác đọc 4 đường trên không thấy SĐT.

### C2. **CHẶN** — Đổi đội lắp: người đội cũ vẫn ở thành viên deal, còn xem deal và SĐT khách (cùng công ty)

- **File:** `database/496_doi_doi_lap.sql:42` (chỉ xoá `ban_ghi_nguoi` của thẻ Lắp đặt); `database/497_dia_chi_lap.sql:189–195` (`tao_the_ldvc`, từ 279:
  thêm phụ trách + người mặc định của cột Lắp đặt vào **thành viên deal** khi họ thuộc công ty của deal).
- **Kịch bản hỏng:** công ty vừa bán vừa lắp. Người mặc định của cột Lắp đặt có vai `nhan_vien` (`crm.xem` phạm vi `tham_gia`). Bàn giao Lắp đặt → họ thành
  thành viên deal → xem được deal và bảng khách (SĐT) trực tiếp, không qua `xem_sdt_lenh_lap`, không nhật ký. Điều phối đổi đội → 496 gỡ họ khỏi thẻ Lắp đặt,
  báo "Bạn không còn đi…", nhưng họ **vẫn ở deal, vẫn đọc SĐT**. Đội mới không được thêm vào deal (hai đội bị đối xử khác nhau).
- **Bằng chứng (PGlite, `zz_soat_ld2` / `zz_soat_ld3`):** sau bàn giao, thành viên deal = `NV-07 (điều phối):tham_gia, NV-08 (đội 1):tham_gia`.
  Đội 1 vai `nhan_vien`: trước đổi `co_quyen(deal,'xem')` = true, đọc `doi_tac.sdt` = `0903298298`. Điều phối `sua_ban_ghi(ld, phu_trach = đội 2)` = ok.
  Sau đổi: thành viên deal **không đổi**; đội 1: xem thẻ LĐ = false, **xem deal = true, SĐT = 0903298298**; đội 2: xem LĐ = true, xem deal = false.
  Với vai `doi_lap` mặc định (không có `crm.xem`) thì không lộ, nhưng dòng thành viên deal vẫn sót.
- **Đề xuất sửa nhỏ nhất:** trong `doi_doi_lap`, cùng lúc gỡ khỏi thẻ Lắp đặt thì gỡ `v_go` khỏi thành viên `tham_gia` của deal gốc (`the_deal_goc`), trừ người là
  phụ trách deal hoặc còn ở thẻ SX / Lắp đặt khác đang mở của chuỗi; có thêm đội mới vào deal hay không thì theo đúng 279. Thêm test cùng công ty, vai `nhan_vien`.
  Câu hỏi gốc (đội lắp cùng công ty có nên là thành viên deal không, khi 298 nói chỉ thấy tên viết tắt) nên đưa PM / anh; sửa trên không cần chờ.

### N1. NÊN SỬA — Hoàn tác 471 không chạy được khi 481 đã có

- **File:** `database/471_su_co_cong_trinh_rollback.sql:12–14`; nguyên nhân `database/481_sua_tien_bat_ly_do.sql:223` (trigger `bao_tien_phat_sinh`, điều kiện `new.su_co is not null`).
- **Kịch bản hỏng:** hoàn tác nhóm sự cố (507 → 497 → 496 → 495 → 476 → 471) mà chưa hoàn tác 481 → `cannot drop column su_co of table ban_ghi_phat_sinh because
  other objects depend on it`. Chạy trong giao dịch nên không hỏng nửa chừng, nhưng không hoàn tác được 471.
- **Bằng chứng:** script PGlite tạm: 6 file khác hoàn tác ok, 471 báo lỗi trên.
- **Đề xuất:** ghi trong đầu 471_rollback "chạy sau 481_rollback", hoặc 471_rollback `drop trigger if exists bao_tien_phat_sinh` trước khi bỏ cột (nói rõ là tắt tin của 481).

### N2. NÊN SỬA — Xoá mềm thẻ Lắp đặt khi còn sự cố mở: xưởng mất dấu sự cố, không ai được báo

- **File:** `database/480_chan_xoa_deal_con_tien.sql:11` (`xoa_the` chỉ chặn deal còn tiền, không xét sự cố); `database/507_su_co_can_xuong.sql:111`
  (`su_co_cho_xuong` bỏ thẻ Lắp đặt đã xoá).
- **Kịch bản hỏng:** đội báo sự cố "thiếu / sai hàng"; điều phối (quyền chốt) xoá thẻ Lắp đặt kèm lý do → danh sách "sự cố chờ xưởng" ở thẻ SX trống, thẻ biến mất khỏi mọi
  màn (244). Sự cố còn trong bảng, chỉ quản trị HST khôi phục từ Thùng rác. Có lý do + nhật ký + khôi phục được nên không xếp CHẶN.
- **Bằng chứng (PGlite, `zz_soat_ld4`):** X1 sự cố chờ xưởng trước xoá = 1; X2 `xoa_the(ld, 'Tạo nhầm thẻ')` của điều phối = ok; X3 sau xoá = **0**; X4 dòng sự cố còn, chưa đóng = 1.
- **Đề xuất:** trigger trước khi đặt `da_xoa_luc` trên thẻ Lắp đặt còn sự cố chưa đóng → lỗi "Đóng sự cố trước khi xoá thẻ" (không sửa `xoa_the`, hàm của nhóm tiền).

### N3. NÊN SỬA — Nghiệm thu khi còn việc (khối Việc) chưa xong không bị chặn

- **File:** `database/495_lap_dat_viec_mo.sql:49–61` (`viec_mo_lap` chỉ xét đơn làm lại / xưởng khác và sự cố mở).
- **Kịch bản hỏng:** thẻ Lắp đặt còn việc "Lắp cánh tủ trên — chưa làm" (việc thường, không phải việc chặn cột 180). Điều phối kéo vào cột nghiệm thu → qua, thẻ kết thúc,
  việc vẫn mở; chỉ dọn sau bằng `dong_viec_con_mo` (297 C3).
- **Bằng chứng (PGlite, `zz_soat_ld1` S2):** `chuyen_buoc(ld, cột thắng)` không lỗi; thẻ kết thúc = true, việc mở = 1.
- **Đề xuất:** thêm "N việc chưa xong" vào `viec_mo_lap` / `viec_mo_lap_chu` (cùng chặn mềm, vẫn vượt bằng lý do ≥ 10 ký tự). Nếu cố ý chỉ dựa việc chặn cột (180) thì ghi rõ trong 495.

### N4. NÊN SỬA (KHÔNG CHẮC ý định) — Lần giao đội đầu tiên cũng bị coi là "đổi đội"

- **File:** `database/496_doi_doi_lap.sql:38–45`.
- **Kịch bản:** `tao_the_ldvc` đặt phụ trách = người mặc định thứ nhất của cột (thường là điều phối), người mặc định khác vào "tham gia". Điều phối giao thẻ cho đội lần đầu
  → trigger gỡ **mọi** người tham gia mặc định và gửi họ "Bạn không còn đi …"; thẻ không còn thành viên nào (PGlite `zz_soat_ld2` A3b = trống). Nếu người mặc định là
  thủ kho / giám sát chứ không phải "đội cũ" thì họ mất thẻ và nhận tin sai.
- **Đề xuất:** chỉ gỡ khi `old.phu_trach_id` không phải người mặc định thứ nhất của cột, hoặc chỉ gỡ người do đội cũ thêm; hoặc ghi rõ trong 496 là cố ý.

### Ghi chú

- **G1. Trùng lịch ở bảng điều phối** (`frontend/src/lib/dieuPhoiLap.js`): chỉ xét người phụ trách, không xét người tham gia (một thợ đi cùng hai đội cùng ngày không báo);
  lấy hàng chỉ trùng khi **đúng cùng giờ** (08:00 và 08:30 không báo); lấy hàng đụng buổi lắp của cùng đội không báo; gom theo **tên** người (hai người trùng tên gộp một hàng).
  `tra_lap_dat` có `limit 200` không `order by` (`database/506_nhan_canh_bao_lenh.sql:73`): quá 200 thẻ trong khoảng thì thiếu thẻ ngẫu nhiên (hiếm).
- **G2.** `DieuPhoiLap.jsx:56–58` ghi lịch, giờ lắp, đội bằng 3 lệnh nối tiếp: lệnh sau lỗi thì lệnh trước đã lưu (có báo lỗi, không mất dữ liệu).
- **G3.** Route `PUT /:id/ngay-giao` (`backend/src/routes/banGhi.js:299`) và `PUT /:id/gio-giao` (`:376`) gọi 2 tham số, không gửi lý do → đổi lịch đã hẹn luôn lỗi. Giao diện không còn dùng; nên bỏ hoặc nhận `ly_do`.
- **G4.** 495, 496, 497 tự ghi `schema_migrations`; 470, 471, 476, 507 không. Không đồng nhất (không ảnh hưởng PGlite).
- **G5.** Trigger mới chạy trong đường của hàm chung: `chan_nghiem_thu_mo` (495) trong mọi đổi cột (`chuyen_buoc`, luồng tự động), `doi_doi_lap` (496) trong `sua_ban_ghi`.
  Không sửa thân 5 hàm nên theo cổng thường (CLAUDE.md 2.3), nhưng **KHÔNG CHẮC** `luong_den` có tự đưa thẻ Lắp đặt vào cột thắng không — nếu có, cả giao dịch luồng sẽ lỗi khi còn việc mở. Nên chạy thử chung với PR #22.
- **G6.** `tao_the_ldvc` (497:176–179): deal không gắn khách mà có `dia_chi_lap` → mô tả thẻ không có dòng "Địa chỉ lắp" (truy vấn con đọc từ `doi_tac` trả rỗng).
- **G7.** `tao_don_lam_lai` không kiểm thẻ Lắp đặt đã xoá; tin gửi đội lắp có tên thẻ SX con mà đội có thể không mở được (không lộ tiền / SĐT).
- **G8.** Hoàn tác 470 xong thì test 262 / 298 / 402 (đã sửa theo chữ ký 3 tham số) đỏ, giao diện `OLichGiao.jsx` gọi `/lich-giao` hỏng: dự kiến, nhớ lui code cùng lúc.
- **G9.** `doi_lap_ngay` đếm đơn của đội ở mọi công ty (chỉ số, chia buổi, không tên khách): chấp nhận được.
- **G10.** Đội lắp tự đóng được sự cố "thiếu hàng" / "cần xưởng" (xưởng chỉ nhận tin); bước xưởng xác nhận / phản bác thuộc C-23, 507 đã ghi là TRÌNH.

## Kết luận

**Số CHẶN: 2** — C1 (SĐT trong tiêu đề tới đội lắp công ty khác, 5 đường, không nhật ký), C2 (đổi đội để người cũ ở deal, còn đọc SĐT khi cùng công ty).
NÊN SỬA: 4 (N1 hoàn tác 471, N2 xoá thẻ làm mất dấu sự cố, N3 nghiệm thu khi còn việc, N4 lần giao đội đầu bị coi là đổi đội). Ghi chú: 10.

Chưa đạt 0 CHẶN nên nhóm Lắp đặt + sự cố **chưa gộp được**. Sửa C1, C2 (kèm test chéo công ty và test cùng công ty) rồi soát vòng 2 chỉ phần sửa.
Nhóm đụng dữ liệu khách nên sau 0 CHẶN còn cần Codex 0 CHẶN trên commit cuối (CLAUDE.md 2.5).
Chưa kiểm: ghi đồng thời, PostgREST / Storage thật (PGlite không có), bấm thật trên dev (không công ty nào bật Lắp đặt).

---

## Vòng 2 — commit `ac39a41` (chỉ kiểm phần sửa: migration 525, 526, rollback, test 525, 526)

Phiên soát vòng 1, chỉ đọc. Cây làm việc vẫn có thay đổi chưa commit ở `130` (không thuộc phạm vi) và file thử tạm của phiên soát khác
(`zz_soat_luong_*`, không đụng). File thử của phiên này `zz_soat_ld_v2a/b/c.test.sql` đã xoá.

### Đã kiểm, đạt

| Mục | Kết quả |
|---|---|
| Toàn bộ test SQL (`--skip 111`) | Áp 222 migration 001…526: **0 lỗi**. **217 đạt / 2 lỗi / 219 test**; 2 lỗi đều là file thử tạm của phiên khác (`zz_soat_luong_v2_a` cố ý raise kết quả; `zz_soat_sx2` bị xoá giữa lúc chạy). Test thật: 217 đạt / 0 lỗi, có 525, 526 |
| Trùng hàm | Đạt. So thân: `tom_tat_the` 281→525, `thong_tin_lenh` 298→525, `chi_tiet_ban_ghi` 297→525 chỉ khác chỗ `tieu_de` → `bo_sdt` khi không xem được; `tao_the_ldvc` 497→526 chỉ thêm cột `do_lap_dat`; `doi_doi_lap` 496→526 chỉ thêm khối gỡ khỏi deal. Không có bản nào khác của các hàm này ở 498–524 |
| 5 hàm chung, `gop_doi_tac` | Không đụng |
| Revoke | `che_sdt_tieu_de` (trigger, `security definer`) thu của `public`, `anon`, `authenticated`; `bo_sdt` không `security definer`, chỉ xử lý chuỗi |
| Hoàn tác | 526 → 525 chạy được; sau hoàn tác test 130, 298, 496, 497 đạt; áp lại 525, 526 rồi test 525, 526, 298, 496 đạt |
| **C1 (5 đường cũ)** | **Đóng.** Chạy lại kịch bản vòng 1 (đội lắp công ty khác): tiêu đề thẻ LĐ, `thong_tin_lenh.deal`, `thong_tin_lenh.goc`, `tra_lap_dat`, `chi_tiet_ban_ghi.lien_ket` đều = `Nguyễn Thị Lan` |
| Tiêu đề sửa sau | Đạt. Đội lắp sửa tiêu đề thẻ LĐ thành "Gọi 0903 298 298 trước" → lưu "Gọi trước". Sale đổi tiêu đề deal sang SĐT mới → `thong_tin_lenh.deal` vẫn chỉ có tên |
| **C2 (đổi đội trong cùng công ty)** | **Đóng.** Chạy lại kịch bản vòng 1 (vai `nhan_vien`): trước đổi, đội 1 xem deal + `0903298298`; sau đổi, dòng thành viên deal do bàn giao thêm được gỡ, đội 1 = `false/-`. Test 526 có ca người đã ở deal từ trước thì giữ nguyên, Lắp B (chéo công ty) không xem được |
| Gỡ nhầm | Không thấy khi chạy thử. Chỉ gỡ dòng `tham_gia` có `do_lap_dat`, trừ người còn ở thẻ Lắp đặt đang mở khác của deal (đọc mã; ca hai thẻ Lắp đặt cùng deal **chưa chạy thử**) |

### Phát hiện vòng 2

#### V2-1. **CHẶN** — SĐT trong tiêu đề deal vẫn tới công ty khác qua **thông báo** (C1 chưa đóng hết)

- **File:** `database/298_lap_dat_dot_0.sql:267` (`bao_lenh_khi_deal_dung`: `'Deal gốc ' || nhan_ban_ghi(new)` gửi phụ trách thẻ SX / Lắp đặt, **không lọc công ty**);
  `database/490_ban_giao_sx_coc_hang_muc.sql:188` và `:195` (`tao_the_san_xuat`: `'… — từ ' || nhan_ban_ghi(b)` với b là deal, gửi xưởng công ty khác).
  `nhan_ban_ghi` = `[module #số] tieu_de` (`database/023_chay_luong.sql:80`) nên kéo theo nguyên tiêu đề deal.
- **Kịch bản hỏng:** lead "Nguyễn Thị Lan — 0903298298" → deal → bàn giao xưởng công ty khác → quản đốc nhận tin có SĐT. Deal sang Thua / huỷ → điều phối
  công ty lắp và quản đốc xưởng nhận "Deal gốc … — <SĐT> đã chuyển Thua / huỷ". Không có nhật ký xem. 525 nói SĐT "không tới đội lắp / xưởng công ty khác".
- **Bằng chứng (PGlite, `zz_soat_ld_v2a`):** thông báo có SĐT của 3 người công ty khác:
  QĐ xưởng `Lệnh sản xuất mới [Sản xuất #1] Nguyễn Thị Lan — từ [CRM — Kinh doanh #1] Nguyễn Thị Lan — 0903298298 (Bán 298)…`;
  ĐP công ty lắp và QĐ xưởng `Deal gốc [CRM — Kinh doanh #1] Nguyễn Thị Lan — 0912 345 678 đã chuyển Thua / huỷ…`.
- **Đề xuất sửa nhỏ nhất:** ở 3 chỗ trên dùng `public.bo_sdt(public.nhan_ban_ghi(…))` cho nhãn deal (người nhận ở công ty khác không mở được deal).
  `bao_lenh_khi_deal_dung` chưa ai viết lại sau 298; `tao_the_san_xuat` thân mới nhất là 490 (vùng Sản xuất, báo phiên soát Sản xuất).
  Thêm assert vào test 525: không `thong_bao` nào của người công ty khác chứa SĐT.
- Cùng loại, mức thấp hơn (**GHI CHÚ**): `khoa_the_khi_deal_dung` và `bao_tam_dung_lenh` (505:88, :207, :223) gửi nhãn deal cho xưởng / điều phối **cùng công ty**
  (có thể không xem được deal); `tao_sx_con` (520:146) gửi `nhan_ban_ghi(s)` của thẻ SX nguồn: nếu thẻ đó gắn khách (cùng công ty deal) thì tiêu đề còn SĐT
  và đi tới xưởng khác (**KHÔNG CHẮC**, chưa chạy thử).

#### V2-2. **CHẶN** — Đổi đơn vị lắp (402 `doi_don_vi_lap`) vẫn để đội cũ ở deal (C2 chưa đóng hết)

- **File:** `database/526_doi_doi_lap_go_deal.sql:117` (`doi_doi_lap` thoát sớm khi `cong_ty_id` đổi, nên khối gỡ khỏi deal ở dòng 125–133 không chạy);
  `database/402_sale_dieu_khien_lap_dat.sql:106` (`doi_don_vi_lap` chỉ xoá người của thẻ Lắp đặt).
- **Kịch bản hỏng:** công ty vừa bán vừa lắp, đội nhà (vai `nhan_vien`) được thêm vào deal lúc bàn giao. Sale bấm đổi đơn vị lắp sang công ty lắp khác
  (thao tác bình thường của 402) → đội nhà không còn ở thẻ Lắp đặt nhưng **vẫn ở deal, vẫn đọc SĐT**.
- **Bằng chứng (PGlite, `zz_soat_ld_v2c`):** trước: thành viên deal `07:tham_gia:do_lap_dat, 08:tham_gia:do_lap_dat`, đội 1 `true/0903298298`.
  `doi_don_vi_lap(deal, Lắp đặt 298, 'Đội nhà bận, thuê ngoài')` = ok. Sau: thành viên deal **không đổi**, đội 1 vẫn `true/0903298298`.
- **Đề xuất sửa nhỏ nhất:** trong `doi_doi_lap`, chạy khối gỡ khỏi deal **trước** câu thoát sớm, theo điều kiện `n.do_lap_dat = new.id` và người đó không còn là
  phụ trách / thành viên thẻ Lắp đặt đang mở nào của deal (không cần `v_go`). Cách này bắt được cả đổi đội lẫn đổi đơn vị lắp. Thêm ca 402 vào test 526.

#### V2-3. NÊN SỬA — `bo_sdt` sót vài cách ghi SĐT hay gặp

- **File:** `database/525_che_sdt_tieu_de.sql:21`. Tiêu đề lấy nguyên chữ người dùng gõ ở ô SĐT (`frontend/src/pages/ModulePage.jsx:175`).
- **Bằng chứng (PGlite):** `Chị Hoa (0903) 298 298` → giữ nguyên SĐT; `Chị Hoa 903 298 298` (bỏ số 0 đầu) → giữ nguyên.
  Bắt đúng: `84903298298`, `0903-298-298 / 0912.345.678`, `zalo 0903298298`, `ĐT 0903 298298`. Che thừa: `Tủ 1840x600 mã 0123456789` → `Tủ 1840x600 mã`.
- **Đề xuất:** cho phép dấu ngoặc trong mẫu (`\(?` / `\)?`); hoặc gọn hơn, `ModulePage.jsx` ghép `chuan_sdt` (bỏ ngoặc, cách) thay chữ thô.

#### Ghi chú vòng 2

- **G2-1.** Dữ liệu cũ của 526 không điền `do_lap_dat`: đổi đội trên thẻ Lắp đặt tạo trước 526 vẫn để đội cũ ở deal (526 có ghi). Dev chưa có người dùng thật, chấp nhận được; nhớ trước lần chuyển dữ liệu thật.
- **G2-2.** Thông báo và `nhat_ky` cũ không được che: tin đã gửi trước 525 còn SĐT; dòng `nhat_ky` (INSERT thẻ cũ, UPDATE sửa dữ liệu của 525) còn tiêu đề cũ trong `truoc`.
  Đội lắp không có `nhat_ky.xem` (đã kiểm); điều phối / quản trị có quyền này thì đọc được. Dev, chấp nhận được.
- **G2-3.** Thẻ Lắp đặt xong, huỷ hoặc xoá thì đội vẫn ở deal (thiết kế 279, 526 không đổi). Câu hỏi "đội lắp cùng công ty có nên là thành viên deal không" vẫn để PM / anh.
- **G2-4.** Người được bàn giao thêm vào deal (`do_lap_dat` có giá trị) mà sau đó Sale thêm lại bằng tay thì dòng vẫn mang `do_lap_dat` (`on conflict do nothing`), đổi đội sẽ gỡ họ. Hiếm.
- **G2-5.** Tìm thẻ theo SĐT (`banGhi.js` `/tim` dò trong tiêu đề) không còn ra thẻ SX / Lắp đặt không gắn khách. Đúng mục đích, Sale vẫn tìm ra deal.

### Kết luận vòng 2

Hai CHẶN vòng 1 **đã đóng ở các đường đã nêu**. C1: 5 đường đọc tiêu đề + sửa tiêu đề sau. C2: đổi đội trong cùng công ty.
Còn **2 CHẶN cùng loại** ở đường kề bên: **V2-1** (SĐT qua thông báo tới xưởng / đội công ty khác), **V2-2** (đổi đơn vị lắp để đội cũ ở deal).
Cả hai là thao tác bình thường nên là lỗ thật, chưa gộp được. Bản sửa đề xuất đều nhỏ (bọc `bo_sdt` 3 chỗ; dời khối gỡ khỏi deal lên trước câu thoát sớm).
Sau khi sửa: theo CLAUDE.md 2.5 đã hết 2 vòng, nên PM quyết định soát lại trên commit mới; rồi Codex 0 CHẶN vì PR đụng dữ liệu khách.

---

## Kiểm lại 527–528 — commit `3f3ee61`

Phiên soát vòng 1, chỉ đọc. Phạm vi: 527 (`bo_sdt` thân 525 + trigger `che_sdt_thong_bao`), 528 (`doi_doi_lap` thân 526), rollback, test 527, 528;
và `tao_the_ldvc` do 530 viết lại. File thử `zz_soat_ld_v3a/b/c.test.sql` đã xoá. Cây làm việc vẫn có thay đổi chưa commit ở `130` (không thuộc phạm vi).

### Đã kiểm, đạt

| Mục | Kết quả |
|---|---|
| Toàn bộ test SQL (`--skip 111`) | Áp 227 migration 001…530: **0 lỗi**. **221 đạt / 0 lỗi / 221 test** (có 525, 526, 527, 528, 530) |
| Trùng hàm | `doi_doi_lap` 526→528: chỉ khác phần đổi công ty và điều kiện gỡ khỏi deal. `bo_sdt` 525→527: chỉ mẫu regex. `tao_the_ldvc` 526→530: chỉ thêm `v_lap / v_gio_lap / v_so_ngay_lap` (đơn có ngày lắp riêng); **vẫn ghi `do_lap_dat`, vẫn không gắn khách** nên trigger 525 vẫn che tiêu đề |
| 5 hàm chung, `gop_doi_tac`, `gui_thong_bao` | Không đụng. `che_sdt_thong_bao` (`security definer`) đã thu quyền của `public`, `anon`, `authenticated` |
| Hoàn tác | 528 → 527 chạy được (khi có 530); sau hoàn tác test 402, 525, 526, 530 đạt; áp lại xong test 525–528, 530 đạt |
| C1 sau 530 | Đạt. Đội lắp công ty khác: tiêu đề thẻ LĐ, `thong_tin_lenh.deal/goc`, `tra_lap_dat`, `chi_tiet_ban_ghi.lien_ket` = `Nguyễn Thị Lan`. Đội sửa tiêu đề thành "Gọi (0903) 298 298 trước" thì lưu "Gọi trước" |
| **V2-1 ở bảng `thong_bao`** | **Đóng.** Tạo SX + Lắp đặt, Sale đổi tiêu đề deal sang SĐT mới rồi chuyển deal sang huỷ: 4 tin của QĐ xưởng + ĐP công ty lắp, **0 tin còn SĐT**. Sale (xem được deal) vẫn nhận đủ (1 tin có SĐT) |
| `bo_sdt` (V2-3) | Bắt được `(0903) 298 298` và `(+84) 903 298 298`. Giữ đúng `Tủ bếp 150.000.000 đ, 2 cánh` |
| **V2-2 (đổi đơn vị lắp)** | **Đóng.** Công ty vừa bán vừa lắp, đội 1 vai `nhan_vien`: trước `true/0903298298`; Sale `doi_don_vi_lap` sang công ty lắp khác → thành viên deal chỉ còn người ở deal từ trước (`do_lap_dat` trống), đội 1 `false/-` |
| C2 (đổi đội cùng công ty) | Vẫn đạt: sau đổi đội, deal không còn dòng do bàn giao thêm, đội 1 `false/-` |
| Màn "Thông báo dự án" (440) | Nhãn deal chỉ hiện khi người xem mở được deal (`nhom_thong_bao` kiểm `co_quyen_ban_ghi`), nên không lộ |

### Phát hiện

#### K-1. **CHẶN** — Gói realtime của thông báo vẫn mang SĐT gốc tới máy người nhận công ty khác

- **File:** `database/023_chay_luong.sql:67`. `gui_thong_bao` ghi bảng xong thì `realtime.send(… 'noi_dung', left(p_noi_dung, 500) …)` bằng **tham số gốc**,
  không phải nội dung đã che. Trigger 527 (`before insert on thong_bao`) chỉ đổi dòng trong bảng.
- **Kịch bản hỏng:** như V2-1 (tạo lệnh SX cho xưởng công ty khác; deal sang huỷ). Màn chuông tải lại từ bảng nên **giao diện không hiện SĐT**,
  nhưng gói broadcast `thong_bao` trên kênh `nv:<người nhận>` vẫn chở nguyên "… Nguyễn Thị Lan — 0912 345 678 …" tới trình duyệt người nhận
  (xem được bằng công cụ dev), và nằm trong `realtime.messages`. Xảy ra ở mọi tin loại này, không có nhật ký. Đầu file 527 nói đây là
  "một chỗ chặn cho mọi đường gửi tin", nhưng thực tế còn đường này.
- **Bằng chứng (PGlite, `zz_soat_ld_v3a`):** `thong_bao` của QĐ / ĐP có SĐT = **0**; `realtime.messages` (event `thong_bao`, topic `nv:` của QĐ / ĐP) có SĐT = **3**,
  ví dụ `Deal gốc [CRM — Kinh doanh #1] Nguyễn Thị Lan — 0912 345 678 đã chuyển Thua / huỷ — tạm dừng lệnh lắp #1, …`.
- **Đề xuất sửa nhỏ nhất:** migration mới viết lại `gui_thong_bao` (thân 023), `insert … returning id, noi_dung into v_id, v_nd` rồi gửi `v_nd` trong `realtime.send`.
  Thêm assert vào test 527: `realtime.messages` của người công ty khác không chứa SĐT.

#### Ghi chú

- **K-G1.** `bo_sdt` che thừa ngày giờ ghi bằng dấu chấm: `Lấy hàng 08.12.2026 08:30` → `Lấy hàng :30` (mẫu `[ .()-]{0,2}` đếm được 9 chữ số qua ngày + giờ;
  mẫu 525 cũng dính). Chỉ ảnh hưởng tiêu đề thẻ SX / Lắp đặt không gắn khách và tin gửi người không xem được deal; tin hệ thống ghi ngày bằng `DD/MM/YYYY` nên không dính. Không lộ gì, chỉ mất chữ.
- **K-G2.** `bo_sdt` vẫn không bắt SĐT bỏ số 0 đầu (`903 298 298`). Hiếm vì ô SĐT ở `ModulePage` thường gõ đủ số.
- **K-G3.** Trigger 527 chỉ xét tin gắn thẻ có deal gốc. Thẻ không có deal (SX tạo tay) thì tin không bị che. 527 đã rà: không lời gọi nào gửi tiêu đề thẻ mà không gắn thẻ.
- **K-G4.** 528 ghi còn hở: đổi công ty mà thẻ không có phụ trách cả trước lẫn sau thì trigger không chạy (hiếm, đồng ý ghi nợ).
- **K-G5.** Các ghi chú vòng 2 (G2-1 … G2-5) vẫn như cũ.

### Kết luận kiểm lại 527–528

V2-1 đóng ở bảng thông báo, V2-2 đóng (cả đổi đội lẫn đổi đơn vị lắp). Tiêu đề vẫn được che sau khi 530 viết lại `tao_the_ldvc`.
Còn **1 CHẶN: K-1** (gói realtime của thông báo chở SĐT gốc). Nên nhóm Lắp đặt + sự cố **chưa đạt 0 CHẶN**.
Bản sửa là 1 dòng trong `gui_thong_bao` (gửi nội dung đã lưu), kèm 1 assert. Sửa xong thì soát lại phần sửa trên commit mới.
Sau 0 CHẶN vẫn cần Codex 0 CHẶN vì nhóm đụng dữ liệu khách (CLAUDE.md 2.5).

---

## Kiểm lại 529 — commit `c678776`

Chỉ kiểm phần sửa K-1: `database/529_che_sdt_realtime.sql`, `_rollback.sql`, `database/tests/529_che_sdt_realtime.test.sql`. Chỉ đọc.
File thử `zz_soat_ld_v4.test.sql` đã xoá. Cây làm việc sạch (ngoài `docs/soat/`).

| Mục | Kết quả |
|---|---|
| Trùng hàm | Đạt. `gui_thong_bao` chỉ định nghĩa ở 023 và 529. Thân 529 = thân 023, chỉ khác: `returning id, noi_dung into v_id, v_nd`, gói realtime gửi `v_nd`. Giữ chữ ký, bỏ qua người nhận null, cắt 500 ký tự, realtime lỗi không chặn. Quyền thu ở 023 giữ nguyên (`create or replace`) |
| Rollback | Trả đúng thân 023, xoá dòng `schema_migrations`. Chạy thử (`--skip 111`): hoàn tác ok → test 023, 527 đạt; áp lại ok → test 527, 529 đạt |
| Test | `--skip 111 --tests` 298, 470, 471, 495, 496, 497, 525–530: **12 đạt / 0 lỗi**. Toàn bộ: áp 228 migration 001…530, **0 lỗi**, **222 đạt / 0 lỗi / 222 test** |
| **K-1 (kịch bản cũ)** | **Đóng.** Tạo SX cho xưởng công ty khác + Lắp đặt, Sale đổi tiêu đề deal sang SĐT mới rồi chuyển deal sang huỷ: bảng `thong_bao` của QĐ / ĐP có SĐT = 0; `realtime.messages` gửi QĐ / ĐP = **4 gói, 0 gói có SĐT**; mọi gói `thong_bao` **khớp đúng** dòng trong bảng (0 gói lệch); Sale (xem được deal) vẫn nhận gói đủ SĐT (1). Ví dụ gói gửi QĐ: `Deal gốc [CRM — Kinh doanh #1] Nguyễn Thị Lan đã chuyển Thua / huỷ — tạm dừng lệnh sản xuất #1, …` |
| Đường realtime khác | Rà mọi `realtime.send`: 017 / 018 (chat), 035 (hộp thư, chỉ id hội thoại), 246 (bình luận, chỉ id), 283 (bảng, chỉ id thẻ + người đổi). Không gói nào chèn tiêu đề thẻ. Đồng ý với rà soát ở đầu 529 |
| Lỗ mới | Không thấy. Trigger `before insert` trên `thong_bao` (440, 481, 527) đều trả `new`, nên `returning` luôn có dòng. Nếu sau này có trigger bỏ dòng thì `v_id` / `v_nd` null, gói vẫn gửi nhưng rỗng (không lộ gì) |

Ghi chú: chạy runner **không** có `--skip 111` trên commit này thì báo 15 migration lỗi dây chuyền từ 111 (ngoài phạm vi; mọi số ở trên đều chạy với `--skip 111` như các phiên khác).

### Kết luận kiểm lại 529

**Số CHẶN còn lại trên `c678776`: 0.** C1, C2 (vòng 1), V2-1, V2-2 (vòng 2) và K-1 đều đã đóng, có kịch bản PGlite chạy lại trên commit này hoặc commit trước mà phần đó không đổi.
Còn NÊN SỬA vòng 1 (N1 hoàn tác 471 cần chạy sau 481; N2 xoá thẻ làm mất dấu sự cố; N3 nghiệm thu khi còn việc; N4 lần giao đội đầu) và các ghi chú (G, G2, K-G).
Theo CLAUDE.md 2.5, các mục này không chặn gộp; PM chọn sửa hay ghi nợ.
Cổng còn lại trước khi gộp: **Codex 0 CHẶN trên commit cuối**, vì nhóm đụng dữ liệu khách. Phiên này không thay Codex.
