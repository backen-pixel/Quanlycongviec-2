# Soát nhóm Sản xuất + thu mua — nhánh `viec/pkmax-bit`

- Commit soát: `13e116d` (thư mục làm việc có sửa chưa commit ở `database/130_hanh_trinh_phat_sinh.sql`, không thuộc phạm vi; PGlite đọc file trên đĩa nên đã áp cả bản sửa đó).
- Phạm vi: migration 291, 292, 294, 295, 296, 466, 467, 468, 475, 490, 491, 492, 493 (file chính, `_rollback.sql`, test) và phần backend / frontend đi kèm
  (`backend/src/routes/hanhTrinh.js`, `banGhi.js`, `thuMua.js`; `HopKeHoachSx.jsx`, `KhoiSanXuat.jsx`, `HopSxCon.jsx`, `HangMucSx.jsx`, `HopGiaHanPhatSinh.jsx`).
- Phiên chỉ đọc. Không sửa mã, không chạm CSDL dev. Chỉ dùng PGlite (`C:\Projects\pglite-qlcv`, bản 0.5.16).

## Cách kiểm

1. Test có sẵn trong phạm vi (291–296, 262, 264, 268, 400, 415, 460, 465, 475, 477, 490, 505):
   **17 đạt / 0 lỗi / 17 test; 215 migration (001…507), 0 migration lỗi.**
2. Một file test tạm `database/tests/zz_soat_sx1.test.sql` (đã xoá) chạy 6 ca hỏng trên một hệ sinh thái thử: công ty bán A (có CRM + Sản xuất),
   xưởng B, xưởng C. Kết quả in nguyên văn ở từng phát hiện bên dưới (đánh dấu "PGlite").
3. Chuỗi "trùng hàm": tách thân từng hàm ở mọi migration, so thân mới với thân liền trước (diff) và so thân trong `_rollback.sql` với thân của
   migration số nhỏ hơn gần nhất.

## Kết quả kiểm "trùng hàm", bản hoàn tác, quyền hàm (không có lỗi)

- `tao_the_san_xuat`: 293 → 466 → 477 → 490. Mỗi bước chép đúng thân liền trước rồi thêm phần của mình (diff sạch: 466 bỏ Sale làm phụ trách + hạn theo
  ngày hoàn thiện; 477 thêm Sale vai "theo dõi"; 490 thêm cọc + hạng mục theo hoá đơn + ngày cần). Không mất phần nào. Không file nào sau 490 viết lại.
- `dat_ngay_lap` / `xem_truoc_ngay_lap`: 416 → 466 → 475, diff sạch. `tao_sx_con`: 275 → 296 → 491, diff sạch. `ds_yeu_cau_vat_tu`: 268 → 492 (đã gộp `loai_mua`).
  `doi_trang_thai_don_mua`, `nhan_hang_don_mua`: 264 → 492. `huy_yeu_cau_vat_tu`: 282 → 468. `sua_ban_ghi`: 296 → 405 (405 ghi "thân 296", đúng).
  `the_khoa_do_deal` và 3 hàm trigger của 468: 505 viết lại (ngoài phạm vi), có ghi "chép từ 468".
- 24 thân hàm trong 13 file `_rollback.sql` đều **khớp từng chữ** với thân của migration trước đó. Thứ tự hoàn tác ghi đúng trong đầu file
  (468 trước 466; 490 sau 491–493). Chưa chạy thử chuỗi hoàn tác 493 → 490 trên PGlite (bên phiên 465–468 đã chạy 468 → 465).
  Chú thích đầu `492_..._rollback.sql` ghi "về thân 268" cho cả `doi_trang_thai_don_mua` / `nhan_hang_don_mua` — thật ra là thân 264 (thân trả về vẫn đúng).
- Không file nào trong phạm vi viết lại 5 hàm chung (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`) hay `gop_doi_tac`.
  `tao_the_san_xuat` chỉ GỌI `luong_den` và `chuyen_buoc`.
- `security definer`: mọi hàm nội bộ / hàm trigger mới đều `revoke ... from public, anon, authenticated`; hàm cho giao diện `revoke from public, anon` +
  `grant authenticated`. PGlite: không hàm SECURITY DEFINER nào trong phạm vi mà `anon` gọi được. `authenticated` gọi được `luu_viec_bo`,
  `sao_chep_pipeline` — hai API có sẵn từ 236 / 238, có kiểm quyền bên trong.
- Xưởng không thấy giá: hạng mục chép giá 0 ở cả `tao_the_san_xuat`, `tao_sx_con` (dòng mới bỏ qua giá gửi lên, test 490 kiểm); `ds_yeu_cau_vat_tu` không trả giá,
  không nhà cung cấp; tin cọc (490) và tin phát sinh giảm (493) không có số tiền.

## Phát hiện

### CHẶN-1 · Đơn làm lại có "ngày lắp riêng" bị dời theo ngày lắp deal; hạn xưởng thành SAU ngày lắp

- File: `database/491_don_con_hang_muc.sql:96`, `:113`, `:139`, `:147` (nhận và lưu ngày lắp riêng) × `database/475_dat_ngay_lap_3_buoc.sql:53-59`
  (dời mọi thẻ Sản xuất / Lắp đặt cách deal 1–3 bước) × `database/466_phu_trach_han_the_sx.sql:219-224` (`moc_the_theo_lap` giữ ngày hoàn thiện / hạn
  khi chúng không theo "lắp cũ − 2").
- Kịch bản: deal lắp 15/06. Sale tạo đơn làm lại, ngày lắp lần 2 = 20/07 (tính năng mới của 491, có ô trong `HopSxCon.jsx`); hạn tự tính 17/07.
  Sau đó khách xin dời lần lắp ĐẦU sang 18/06 — Sale đổi ngày lắp deal. `dat_ngay_lap` ghi đè ngày lắp của đơn làm lại thành 18/06, giữ hạn 17/07.
  Kết quả: ngày lắp lần 2 mất, đơn làm lại có hạn xưởng sau ngày lắp; đội lắp của đơn làm lại (thẻ Lắp đặt cách 3 bước) cũng bị dời về 18/06.
  Tin gửi xưởng ghi sai: "20/07/2027 → 18/06/2027 — **Dời** ngày lắp (khách)" (thật ra là kéo sớm 1 tháng, và 20/07 không phải ngày lắp cũ của deal).
- Bằng chứng (PGlite):
  ```
  c1_truoc     => ll1 ngay_lap=2027-07-20 han=2027-07-17 xong=2027-07-17
  c1_xem_truoc => 1:2027-06-16/false, 2:2027-07-17/true      (xem trước có tô đỏ đơn làm lại, nhưng vẫn lưu được)
  c1_sau       => ll1 ngay_lap=2027-06-18 han=2027-07-17 xong=2027-07-17 | tin ll1: Ngày lắp của [Sản xuất #2] Làm lại cánh đổi: 20/07/2027 → 18/06/2027 — Dời ngày lắp (khách): Khách xin dời. ...
  ```
  Đầu file 491 có ghi "LƯU Ý: … Sale đổi ngày lắp deal thì dat_ngay_lap (475) dời cả đơn này theo … TRÌNH". Đã biết nhưng chưa chặn: tính năng 491 đưa ra
  một ngày lắp mà thao tác bình thường (dời ngày lắp deal) xoá mất không báo. Theo `CLAUDE.md` 2.5 đây là lỗ thật.
- Đề xuất nhỏ nhất (chọn một):
  (a) Trong khi chờ anh duyệt mô hình nhiều lần lắp: 491 **không nhận `ngay_lap` riêng** (bỏ ô ở `HopSxCon.jsx` + `banGhi.js:414`), chỉ giữ `han_chot` riêng.
  (b) Hoặc `dat_ngay_lap` / `xem_truoc_ngay_lap` bỏ qua thẻ Sản xuất có `ngay_lap` khác ngày lắp cũ của deal và **không phải** thẻ đi theo deal
  (cần một cờ phân biệt "ngày lắp riêng" với "thẻ kẹt ngày cũ" mà 475 muốn kéo theo — vd. lưu `truong.ngay_lap_rieng` lúc `tao_sx_con`).
  Kèm test: dời ngày lắp deal không đổi ngày lắp đơn làm lại có ngày riêng.

### CHẶN-2 · Đơn mua nháp chứa vật tư "tạm dừng" (deal huỷ / xoá / tạm dừng lệnh) vẫn gửi được cho nhà cung cấp

- File: `database/492_thu_mua_bao_xuong.sql:35-46` (nhánh `da_gui` của `doi_trang_thai_don_mua`) × `database/468_khoa_the_khi_deal_dung.sql:96`
  (deal dừng: yêu cầu "chờ mua" → "tạm dừng", kể cả yêu cầu đã nằm trong đơn NHÁP).
- Kịch bản: người mua lập đơn nháp gồm đá thạch anh của thẻ Sản xuất X. Khách huỷ, Sale chuyển deal sang Thua / huỷ (hoặc bấm "Tạm dừng lệnh" 505).
  Yêu cầu chuyển "tạm dừng". Người mua mở đơn nháp, bấm Gửi: đơn đi, trạng thái `da_gui`, tiền đặt hàng phát sinh cho một deal đã huỷ.
  468 / 505 hứa "không thêm / mua vật tư" khi thẻ khoá; `chan_vat_tu_the_khoa` chỉ chặn THÊM yêu cầu, không chặn GỬI đơn.
  Mở lại deal sau đó thì yêu cầu về "chờ mua" trong khi đơn đã gửi (trạng thái lệch: yêu cầu "chờ mua" nằm trong đơn đã gửi).
- Bằng chứng (PGlite):
  ```
  c3_deal_huy           => Bản lề giảm chấn=tam_dung, Đá thạch anh=tam_dung
  c3_gui_nhap_khi_dung  => GỬI ĐƯỢC
  c3_sau_gui            => đơn=da_gui; Bản lề giảm chấn=tam_dung, Đá thạch anh=tam_dung
  c3_mo_lai             => Bản lề giảm chấn=cho_mua, Đá thạch anh=cho_mua
  ```
- Đề xuất nhỏ nhất: trong nhánh `da_gui` của `doi_trang_thai_don_mua`, trước khi đổi trạng thái:
  `if exists (select 1 from don_mua_dong l join yeu_cau_vat_tu y on y.id = l.yeu_cau_id where l.don_mua_id = d.id and y.trang_thai <> 'cho_mua') then raise 'Đơn có vật tư đang tạm dừng / đã huỷ — bỏ dòng đó trước khi gửi'`.
  Hàm này là của 492 (cùng phạm vi), không đụng 5 hàm chung. Thêm ca vào test 490 / 465.

### CHẶN-3 · Sale đổi xưởng (295): yêu cầu vật tư ở lại công ty xưởng cũ; xưởng mới không ai được báo

- File: `database/295_doi_ban_giao_sx.sql:69-91` (cập nhật thẻ, không đụng `yeu_cau_vat_tu`), `:56` (`v_pt := v_nguoi[1]` — xưởng mới chưa có người mặc định thì
  phụ trách trống), `:109-112` (chỉ báo người cũ + người mặc định mới).
- Kịch bản: Sale bàn giao nhầm sang xưởng B; lúc bàn giao `yc_mua_tu_hang_muc` (268/299) tự tạo yêu cầu mua đá / phụ kiện với `cong_ty_id` = B.
  Sale đổi sang xưởng C (đúng việc 295 sinh ra để làm). Thẻ sang C nhưng yêu cầu vẫn thuộc B: người mua của B thấy và lập đơn (`luu_don_mua` kiểm
  `y.cong_ty_id = p_cong_ty`), hàng nhập kho B cho lệnh của C; người mua của C không thấy. Nếu C chưa cài người mặc định cột đầu, thẻ không phụ trách và
  **không ai ở C nhận tin** (luật 466 "báo quản đốc khi chưa có phụ trách" chưa áp vào 295). Quản đốc B cũng không nhận tin khi B không có người mặc định.
- Bằng chứng (PGlite):
  ```
  c4_doi => ĐỔI ĐƯỢC
  c4_sau => thẻ ở Xưởng C (C=t); yc cong_ty=Xưởng B; tin tới qdc=0; phụ trách=; tin tới qdb=0
  ```
- Đề xuất nhỏ nhất (thân mới của `doi_ban_giao_sx`, file số mới):
  khi `v_ct <> s.cong_ty_id`: chặn nếu thẻ có yêu cầu `da_dat` / `da_ve` hoặc nằm trong đơn mua chưa huỷ ("Xưởng cũ đã đặt mua — nhờ xưởng chuyển");
  còn lại `update yeu_cau_vat_tu set cong_ty_id = v_ct, hang_hoa_id = case when hang_cua_ct(hang_hoa_id, v_ct) then hang_hoa_id end where ban_ghi_id = v_sx and trang_thai in ('cho_mua','tam_dung')`
  (cách 299 đã làm với hàng hoá khác công ty); và khi `v_pt is null` báo `nguoi_quan_ly_module(v_ct, 'san_xuat')` như 466. Thêm ca vào test 295.

### NÊN SỬA-1 · Tạo đơn phát sinh / đặt xưởng khác khi lệnh đang tạm dừng hoặc deal đã huỷ / xoá

- File: `database/491_don_con_hang_muc.sql:79-80` (`tao_sx_con` chỉ kiểm thẻ Sản xuất ở cột Huỷ, không kiểm `the_khoa_do_deal`).
- Kịch bản: Sale bấm "Tạm dừng lệnh" (505) rồi tạo đơn phát sinh từ deal. Đơn mới sinh ra đã khoá (không chuyển cột được), nhưng quản đốc vẫn nhận
  "Lệnh sản xuất mới … Bấm Tiếp nhận". Cùng lỗ với deal Thua / huỷ (468): `tao_the_san_xuat` chặn "Deal đã huỷ", `tao_sx_con` thì không.
- Bằng chứng (PGlite): `c2_tao_con_khi_dung => TẠO ĐƯỢC`; `c2_con => ps3 khoa=tam_dung, tin lệnh mới tới qda=1`.
- Đề xuất: đầu `tao_sx_con`, sau khi có `p_sx`: `if public.the_khoa_do_deal(p_sx) is not null then raise 'Lệnh đang tạm dừng / deal đã dừng — mở lại trước'`.
  (Thẻ xưởng công ty khác không khoá — đúng thiết kế 468, TRÌNH.)

### NÊN SỬA-2 · Deal mở lại trả cả yêu cầu "tạm dừng do huỷ đơn mua" về "chờ mua"

- File: `database/492_thu_mua_bao_xuong.sql:55` dùng lại trạng thái `tam_dung` của 468 cho nghĩa khác ("đơn mua bị huỷ, chờ người mua quyết");
  `database/468_khoa_the_khi_deal_dung.sql:101` (thân hiện hành ở 505) mở lại deal thì đổi MỌI `tam_dung` → `cho_mua`.
- Kịch bản: NCC hết hàng, người mua huỷ đơn → bản lề "tạm dừng" (chủ ý chưa mua lại). Deal bị huỷ rồi mở lại → bản lề tự về "chờ mua", người mua nhận
  tin "chờ mua lại" — quyết định của người mua bị xoá.
- Bằng chứng (PGlite): `c3_truoc => Bản lề giảm chấn=tam_dung` → `c3_mo_lai => Bản lề giảm chấn=cho_mua`.
- Đề xuất: ghi lý do tạm dừng (cột `tam_dung_vi text check in ('deal','don_huy')`, file số mới), trigger mở lại chỉ trả `tam_dung_vi = 'deal'`.
  Không có cột thì tối thiểu: ghi chú vào đầu 492 / 505 là đã biết.

### NÊN SỬA-3 · Rút hạn theo phát sinh (493) trừ cả thẻ chưa từng được gia hạn; giao diện chọn sẵn mọi thẻ

- File: `database/493_dao_phat_sinh.sql:103-115` (chỉ kiểm thẻ thuộc chuỗi, không kiểm thẻ đã được gia hạn bởi phát sinh này);
  `frontend/src/components/module/khoi/HopGiaHanPhatSinh.jsx:23,25` (liệt kê mọi thẻ trong chuỗi, mặc định chọn hết).
- Kịch bản: phát sinh tăng +3 ngày, chỉ gia hạn thẻ Sản xuất chính (hoặc đơn phát sinh tạo SAU lúc gia hạn). Khách bớt → đảo → bấm "Rút hạn":
  đơn phát sinh chưa từng +3 cũng bị −3. Ngoài ra rút thành công một thẻ thì `rut_han_luc` khoá luôn, thẻ còn lại không rút được nữa.
- Bằng chứng (PGlite): `c5_truoc => sx6 han=2027-06-12 ps6 han=2027-06-12` → `c5_sau => sx6 han=2027-06-12 ps6 han=2027-06-09` (ps6 chưa từng gia hạn).
- Đề xuất: 465 lưu danh sách thẻ đã gia hạn (`ban_ghi_phat_sinh.gia_han_the uuid[]`, file số mới), 493 chỉ rút thẻ trong danh sách đó và giao diện chỉ liệt kê
  các thẻ đó. Tạm thời: tra nhật ký `sua_ban_ghi` có lý do "Phát sinh: <loại>" trên từng thẻ.

### NÊN SỬA-4 · Đặt ngày lắp lần đầu sau bàn giao, hoặc "Bỏ ngày lắp" rồi đặt lại: ngày hoàn thiện trống / kẹt, hạn xưởng = hạn deal

- File: `database/466_phu_trach_han_the_sx.sql:219-224` (`moc_the_theo_lap`: `p_cu` null thì `x.ngay_xong_kh in (null…)` → giữ nguyên; hạn giữ nguyên).
- Kịch bản: (a) thẻ Sản xuất sinh không ngày lắp (API `BanGiao.ngay_lap` cho null; đường quy trình `luong_den`), sau đó Sale đặt ngày lắp 15/06 →
  thẻ Sản xuất không có ngày hoàn thiện, hạn vẫn là hạn deal 20/08 (sau ngày lắp). (b) Sale "Bỏ ngày lắp" (có lý do) rồi đặt ngày mới → ngày hoàn thiện
  giữ theo ngày lắp đầu tiên (suy từ mã, cùng nhánh `p_cu` null với (a)).
- Bằng chứng (PGlite): `c1b_bg => bàn giao được không ngày lắp`; `c1b_sau => sx2 ngay_lap=2027-06-15 han=2027-08-20 ngay_xong=` (trống).
  Giao diện bàn giao bắt ngày lắp (`HopKeHoachSx.jsx:198`, `KhoiSanXuat.jsx:64`) nên (a) chủ yếu qua API / quy trình; (b) đi được từ `HopKeHoachSx.jsx:168`.
- Đề xuất: trong `moc_the_theo_lap`, khi `p_cu is null and p_moi is not null and x.ngay_xong_kh is null` → `ngay_xong := lui_ve_ngay_lam(x.cong_ty_id, p_moi - 2)`;
  khi `p_moi is null` thì xoá `ngay_xong_kh` đang theo quy định. `xem_truoc_ngay_lap` dùng cùng hàm nên tự khớp.

### NÊN SỬA-5 · Hạng mục xưởng lấy hoá đơn chính mới nhất kể cả khi có đơn hàng MỚI HƠN (KHÔNG CHẮC về luật)

- File: `database/490_ban_giao_sx_coc_hang_muc.sql:239-245`.
- Kịch bản: DH1 → HD1. Khách đổi hạng mục, Sale lập báo giá v2 → DH2 (086 cho phép vì BG v2 chưa có đơn). Chưa lập HD2 thì bàn giao:
  xưởng nhận hạng mục của HD1 (bản cũ). Trước 490 xưởng nhận DH2. 490 giải ca 29 (sửa dòng ở hoá đơn) nhưng mở ca ngược lại.
- Đề xuất: chọn chứng từ (hoá đơn chính hoặc đơn hàng, chưa huỷ) có `cap_nhat_luc` / `tao_luc` mới nhất; hoặc hỏi anh "bản nào là bản hiệu lực cho xưởng".
  Chưa chạy thử trên PGlite.

### GHI CHÚ

- G1 · `database/295_doi_ban_giao_sx.sql:84` đổi xưởng: hạn cột = `ngay_lap − số ngày` hoặc giữ hạn cũ; ngày hoàn thiện giữ theo lịch nghỉ của xưởng cũ
  (466 tính theo lịch công ty xưởng). Chỉ lệch khi hai xưởng khác lịch nghỉ.
- G2 · `database/492_thu_mua_bao_xuong.sql:120-121` `ds_yeu_cau_vat_tu` lấy đơn mua bằng `limit 1` không `order by` — một yêu cầu chỉ nằm trong một đơn chưa huỷ
  (`luu_don_mua` chặn) nên hiện chưa sai.
- G3 · `database/492_thu_mua_bao_xuong.sql:96` `nhan_hang_don_mua` đặt `da_ve` cả khi yêu cầu đang `tam_dung` / `huy` (hệ quả của CHẶN-2; sửa CHẶN-2 thì hết).
- G4 · Xưởng CÙNG công ty với deal vẫn nhận `doi_tac_id` + mô tả deal (có thể có SĐT) — đã ghi TRÌNH ở 466 / 490. Xưởng KHÁC công ty chỉ nhận tên + địa chỉ
  (`tao_the_san_xuat`, `tao_sx_con`, `doi_ban_giao_sx` đều đúng).
- G5 · Khoá thẻ khi deal dừng chỉ áp thẻ cùng công ty (468 / 505) — đúng thiết kế, TRÌNH anh.
- G6 · `ghi_phat_sinh_dao` (493) đảo được cả phát sinh tăng đang "chờ khách đồng ý" (483, chưa có hoá đơn) → sinh hoá đơn giảm cho khoản chưa từng lập hoá đơn.
  Thuộc vùng tiền — chuyển phiên soát tiền xem. KHÔNG CHẮC (chưa chạy thử).
- G7 · Test: 490 có ca chéo công ty (xưởng khác công ty, thành viên chéo không thấy trạng thái đơn mua, người ngoài không gọi được) và ca hỏng quyền / độ dài.
  Thiếu ca cho CHẶN-1, CHẶN-2, CHẶN-3, NÊN SỬA-1…4. Test 295 không có ca yêu cầu vật tư.
- G8 · 467 (báo Sale khi xưởng gia hạn qua ngày lắp) không kêu khi hạn đã sẵn sau ngày lắp do CHẶN-1 / NÊN SỬA-4 (trigger chỉ bắt hạn TĂNG).

## Tổng kết

| Mức | Số | Mục |
|---|---|---|
| **CHẶN** | **3** | CHẶN-1 (491 × 475 ngày lắp riêng bị ghi đè), CHẶN-2 (492 gửi đơn nháp có vật tư tạm dừng), CHẶN-3 (295 đổi xưởng: vật tư ở công ty cũ, xưởng mới không ai biết) |
| NÊN SỬA | 5 | tạo đơn con khi lệnh dừng; mở lại deal trả cả tạm dừng do huỷ đơn; rút hạn thẻ chưa gia hạn; ngày hoàn thiện khi đặt ngày lắp lần đầu; nguồn hạng mục |
| GHI CHÚ | 8 | |

**Kết luận: CHƯA ĐẠT — 3 CHẶN.** Chuỗi thân hàm (293 → 466 → 477 → 490; 416 → 466 → 475; 296 → 491; 264/268 → 492) chép đủ, bản hoàn tác khớp,
quyền hàm đúng, không đụng 5 hàm chung. Ba CHẶN đều là thao tác bình thường (dời ngày lắp, gửi đơn nháp, đổi xưởng), đều sửa được bằng một thân hàm mới
trong vùng Sản xuất / thu mua, không cần đụng 5 hàm chung. Sửa xong thì soát lại phần đã sửa trên commit mới.

---

## Vòng 2 — commit `ac39a41` (bản sửa: migration 520, 521, 522 + rollback + test; commit `d9fe287`)

Theo `CLAUDE.md` 2.5 vòng 2 chỉ kiểm phần đã sửa. Thư mục làm việc vẫn có sửa chưa commit ở `database/130_hanh_trinh_phat_sinh.sql` (không thuộc phạm vi;
PGlite đọc file trên đĩa nên có áp bản sửa đó).

### Cách kiểm

1. Test có sẵn (520, 521, 522 + các test chạm cùng hàm: 262, 264, 268, 295, 296, 415, 460, 465, 470, 475, 477, 490, 495, 505, 526):
   **18 đạt / 0 lỗi / 18 test; 223 migration (001…526), 0 migration lỗi.**
2. Chạy lại 3 kịch bản CHẶN của vòng 1 và thêm ca mới trong file tạm `database/tests/zz_soat_sx2.test.sql` (đã xoá).
3. Trùng hàm: thân mới so với thân liền trước bằng diff; thân trong `_rollback.sql` so với thân trước đó.

### Trùng hàm, bản hoàn tác, quyền (không có lỗi)

- 520 `tao_sx_con` chép thân 491, chỉ thêm `lap_rieng` (2 chỗ). 520 `dat_ngay_lap` / `xem_truoc_ngay_lap` chép thân 475, chỉ thêm `not the_lap_rieng(x.id)` ở 4 tập thẻ.
  521 `doi_trang_thai_don_mua` chép thân 492, chỉ thêm khối kiểm ở nhánh gửi. 522 `doi_ban_giao_sx` chép thân 295, thêm 3 khối "522".
  Không file nào sau 520–522 (gồm 525, 526) viết lại 5 hàm này. Không đụng 5 hàm chung, không đụng `gop_doi_tac`.
- 5 thân hàm trong 3 file `_rollback.sql` **khớp từng chữ** với thân 491 / 475 / 492 / 295. `520_..._rollback.sql` bỏ `the_lap_rieng` và cột `lap_rieng`.
- `the_lap_rieng` không phải SECURITY DEFINER, đã `revoke` khỏi `public, anon, authenticated`. Cột `ban_ghi.lap_rieng`: `authenticated` không có quyền
  insert / update (PGlite `has_column_privilege` = f) — chỉ ghi qua hàm. Không hàm nào trong 520–522 mà `anon` gọi được.
- Quyền giữa công ty (522): người mua xưởng cũ không còn xem được thẻ đã chuyển (`Không có quyền xem thẻ này`), không nhận tin. Quản đốc xưởng cũ nhận tin
  "Sale đổi bàn giao…" (tên thẻ, hai tên xưởng, lý do, số yêu cầu chuyển) — không giá, không SĐT; trước đó họ đã thấy thẻ này. Không mở kênh mới ra ngoài.

### Kết quả từng CHẶN

**CHẶN-2 — ĐÃ ĐÓNG.** PGlite:
```
c2_gui_khi_dung   => Đơn có vật tư không còn chờ mua (tạm dừng / đã huỷ): Đá thạch anh — bỏ dòng đó khỏi đơn nháp rồi gửi
c2_gui_sau_mo_lai => GỬI ĐƯỢC          (deal mở lại → yêu cầu về "chờ mua" → gửi được, yêu cầu = da_dat)
```
Dòng không gắn yêu cầu không bị chặn. Có khoá `for update` các yêu cầu trước khi kiểm.

**CHẶN-3 — ĐÃ ĐÓNG.** PGlite:
```
c3_doi5             => ĐỔI ĐƯỢC
c3_sau              => thẻ ở Xưởng C; yc ở Xưởng C; tin qdc=1; tin qdb=2; tin muab=0
c3_doi6_co_don_nhap => Xưởng cũ đã đặt mua / nhận vật tư cho thẻ này — nhờ xưởng cũ huỷ đơn mua (hoặc bỏ dòng khỏi đơn nháp) trước khi đổi xưởng
c3_muab_xem_the     => Không có quyền xem thẻ này
```

**CHẶN-1 — ĐÓNG MỘT NỬA.** Thẻ Sản xuất của đơn làm lại đã giữ ngày lắp riêng; thẻ đi theo deal vẫn dời đúng:
```
c1_sau       => ll1 lap=2027-07-20 han=2027-07-17 rieng=t | ps1 lap=2027-06-18 rieng= | sx1 lap=2027-06-18 | tin dời tới ll1=0
c1_xem_truoc => 1,3          (xem trước bỏ đơn làm lại #2)
```
Nhưng **thẻ Lắp đặt của đơn làm lại** — phần "đội lắp của đơn làm lại" trong CHẶN-1 — vẫn sai, và 520 còn làm nó không sửa được nữa. Xem CHẶN-V2-1.

### CHẶN-V2-1 · Thẻ Lắp đặt của đơn làm lại nhận ngày lắp của DEAL, không lấy hàng sát lần lắp 2 được, và nay bị đóng băng ở ngày sai

- File: `database/526_doi_doi_lap_go_deal.sql` — thân hiện hành của `tao_the_ldvc`: kiểm `v_giao > coalesce(dl.ngay_lap, s.ngay_lap)` và ghi
  `ngay_lap = coalesce(dl.ngay_lap, s.ngay_lap)` (`dl` = deal gốc) — không biết `s.lap_rieng`.
  × `database/520_ngay_lap_rieng.sql:26-30` (`the_lap_rieng` = con trực tiếp của thẻ có ngày riêng → `dat_ngay_lap` bỏ qua)
  × `database/470_lich_lay_hang.sql:35` (`dat_ngay_giao` chặn ngày lấy hàng sau `ngay_lap` của chính thẻ Lắp đặt).
- Kịch bản: deal lắp 18/06; đơn làm lại có ngày lắp riêng 20/07. Bàn giao Lắp đặt cho đơn làm lại, lấy hàng 18/07 → **bị chặn**
  ("sau ngày lắp 18/06"). Chỉ tạo được khi lấy hàng ≤ 18/06; thẻ Lắp đặt ghi ngày lắp 18/06 (phải là 20/07). Vì thẻ này là con của thẻ có ngày riêng,
  520 bỏ nó khỏi `dat_ngay_lap`: Sale dời deal sang 25/06, thẻ Lắp đặt vẫn 18/06. Đội lắp thấy sai ngày lắp mãi, và `dat_ngay_giao` không cho dời ngày lấy
  hàng qua 18/06 — ngõ cụt (chính loại lỗi 475 đã sửa). Trước 520 thẻ này cũng nhận ngày deal (lỗi có từ 491), nhưng ít nhất còn dời theo deal.
- Bằng chứng (PGlite):
  ```
  c1_ld_lay_1807 => Ngày lấy hàng 18/07/2027 sau ngày lắp 18/06/2027 — chọn ngày từ ngày lắp trở về trước
  c1_ld_lay_1006 => TẠO ĐƯỢC
  c1_ld          => ld1 lap=2027-06-18 giao=2027-06-10 the_lap_rieng=t
  c1_ld_sau      => ld1 lap=2027-06-18 | ll1 lap=2027-07-20      (sau khi Sale dời deal sang 25/06)
  ```
- Đề xuất nhỏ nhất: trong `tao_the_ldvc`, ngày lắp nguồn =
  `case when s.lap_rieng then s.ngay_lap else coalesce(dl.ngay_lap, s.ngay_lap) end` cho cả câu kiểm ngày lấy hàng và cột `ngay_lap`
  (giờ / số ngày lắp: lấy của `s` khi `s.lap_rieng`). **Trùng hàm:** thân mới nhất là 526 (phiên Lắp đặt) — file số mới phải chép thân 526, không chép 298.
  Kèm ca test: bàn giao Lắp đặt cho đơn làm lại có ngày riêng, lấy hàng sau ngày lắp deal và trước ngày lắp riêng.

### Ghi chú vòng 2

- GV2-1 (NÊN SỬA, đã ghi "Không làm" ở 520): chưa có đường nào đổi ngày lắp riêng sau khi tạo. Khách dời lần lắp 2 thì đơn làm lại (và thẻ Lắp đặt của nó)
  kẹt ngày cũ. Trước 520 đường duy nhất là dời deal (chính là lỗi CHẶN-1). Cần một hàm đổi ngày lắp riêng (bắt lý do như `dat_ngay_lap`) hoặc anh chốt mô hình nhiều lần lắp.
- GV2-2: phần đánh dấu dữ liệu cũ của 520 (`update … set lap_rieng = true` cho đơn con mà ngày lắp khác deal) cũng bắt cả đơn con mở lại sau khi đã kết thúc
  (thời gian đó `dat_ngay_lap` bỏ qua nên lệch ngày) — hiếm, chỉ ảnh hưởng thẻ thôi dời theo deal. Chưa chạy trên dữ liệu thật (đúng luật).
- GV2-3: test 520–522 không có ca thẻ Lắp đặt của đơn làm lại (CHẶN-V2-1).

### Kết luận vòng 2

| | |
|---|---|
| CHẶN-1 | Đóng phần thẻ Sản xuất; **còn CHẶN-V2-1** (thẻ Lắp đặt của đơn làm lại) |
| CHẶN-2 | Đã đóng |
| CHẶN-3 | Đã đóng |
| Lỗ mới về quyền giữa công ty / revoke / trùng hàm / rollback | Không thấy |

**Kết luận: CHƯA ĐẠT — 1 CHẶN (CHẶN-V2-1).** Theo luật 2.5 đây là vòng 2 (tối đa 2 vòng). CHẶN-V2-1 là lỗ thật (bàn giao Lắp đặt cho đơn làm lại là thao tác
bình thường), nên phải sửa xong mới gộp. Nếu sửa không gọn (vì `tao_the_ldvc` là hàm của phiên Lắp đặt), có hai cách: thu hẹp 520 hoặc tách PR — ví dụ tạm
chặn bàn giao Lắp đặt cho thẻ có `lap_rieng`, hoặc tạm không nhận ngày lắp riêng (đề xuất (a) của vòng 1). Sửa xong thì soát lại phần đã sửa trên commit mới.

---

## Kiểm lại 530 — commit `3f3ee61` (sửa CHẶN-V2-1)

Chỉ kiểm phần đã sửa: `database/530_ldvc_ngay_lap_rieng.sql`, `_rollback.sql`, `database/tests/530_ldvc_ngay_lap_rieng.test.sql`.
Thư mục làm việc vẫn có sửa chưa commit ở `database/130_hanh_trinh_phat_sinh.sql` (không thuộc phạm vi).

### Trùng hàm, bản hoàn tác, quyền

- `tao_the_ldvc` được định nghĩa ở 262, 271, 279, 282, 298, 497, 526, 530. 530 chép **thân 526**: diff 526 → 530 chỉ có biến `v_lap / v_gio_lap /
  v_so_ngay_lap`, khối chọn nguồn (thẻ có `lap_rieng` thì lấy lịch lắp của chính thẻ, còn lại `coalesce(dl.…, s.…)` như 526) và dòng ghi `ngay_lap, gio_lap,
  so_ngay_lap`. Phần còn lại của 526 (đổi đội / gỡ deal, địa chỉ lắp 497, không gắn khách 298, quyền `app.ldvc_tu_deal` 271 / thành viên chéo 282) giữ nguyên
  từng chữ. 525 (che SĐT tiêu đề) không viết `tao_the_ldvc` nên 530 không làm mất phần đó (test 525 vẫn đạt). Chưa file nào sau 530 viết lại hàm này.
- Thân trong `530_..._rollback.sql` **khớp từng chữ** với thân 526.
- `revoke … from public, anon` + `grant authenticated` như 497. PGlite: `anon` = f, `authenticated` = t. Không có hàm / cột / kênh mới. Không đụng 5 hàm chung.
- Đường Sale (`ke_hoach_ldvc`, thân 281) gọi `tao_the_ldvc` với thẻ Sản xuất chính của deal — không có ngày riêng, vẫn theo deal. `dat_lich_giao` (470) kiểm
  ngày lấy hàng theo `ngay_lap` của chính thẻ Lắp đặt → nay đúng ngày riêng.

### Chạy lại kịch bản (PGlite, file tạm `zz_soat_sx3.test.sql`, đã xoá)

Deal lắp 15/06, dời 18/06; đơn làm lại `ll1` có ngày riêng 20/07; đơn phát sinh `ps1` theo deal.
```
a_ld_ll_1807       => TẠO ĐƯỢC        (trước 530: "Ngày lấy hàng 18/07 sau ngày lắp 18/06")
c_ld_ps_1807       => Ngày lấy hàng 18/07/2027 sau ngày lắp 18/06/2027 …   (thẻ theo deal: vẫn chặn đúng)
f_cac_the          => ld_ll lap=2027-07-20 giao=2027-07-18; ld_ps lap=2027-06-18 gio=08:00 songay=2; ld_sx lap=2027-06-18 gio=08:00 songay=2
g_sau_doi (25/06)  => ld_ll lap=2027-07-20; ll1 lap=2027-07-20; ld_ps lap=2027-06-25; ps1 lap=2027-06-25; ld_sx lap=2027-06-25; sx1 lap=2027-06-25
h_doi_giao_ll_1907 => ĐỔI ĐƯỢC        (dời lấy hàng thẻ Lắp đặt đơn làm lại sang 19/07 — hết ngõ cụt)
i_quyen            => anon=f auth=t
```
Test có sẵn: **20 đạt / 0 lỗi / 20 test; 228 migration (001…530), 0 migration lỗi** (530, 520, 521, 522, 525, 526, 262, 271, 279, 281, 282, 298, 402, 470, 475,
490, 495, 496, 497, 505). Test 530 có ca trước 530 hỏng (lấy hàng trước ngày lắp riêng), ca thẻ chính vẫn theo deal, ca dời deal, ca `anon`.

**CHẶN-V2-1 — ĐÃ ĐÓNG.**

### Ghi chú

- GK-1: đơn làm lại không có giờ lắp / số ngày lắp riêng (`tao_sx_con` không nhận) → thẻ Lắp đặt của nó để trống hai ô này (trước 530 chép của deal). Không sai dữ liệu,
  đội lắp tự hẹn giờ. Muốn chép giờ của deal thì `coalesce(s.gio_lap, dl.gio_lap)` — tuỳ anh.
- GK-2: 530 ghi rõ không sửa dữ liệu cũ (thẻ Lắp đặt đơn làm lại đã tạo bằng ngày deal, chỉ có trên CSDL dev). Đơn nào còn thì sửa tay hoặc xoá rồi bàn giao lại (294).
- Vẫn còn từ vòng 1 / 2 (không chặn): NÊN SỬA-1…5 và GV2-1 (chưa có đường đổi ngày lắp riêng sau khi tạo).

### Kết luận nhóm Sản xuất + thu mua

| CHẶN | Trạng thái |
|---|---|
| CHẶN-1 (ngày lắp riêng bị ghi đè) | Đã đóng (520 + 530) |
| CHẶN-2 (gửi đơn nháp có vật tư tạm dừng) | Đã đóng (521) |
| CHẶN-3 (đổi xưởng: vật tư ở xưởng cũ, không ai được báo) | Đã đóng (522) |
| CHẶN-V2-1 (thẻ Lắp đặt đơn làm lại theo ngày deal) | Đã đóng (530) |

**Kết luận: ĐẠT — 0 CHẶN trên commit `3f3ee61`** cho phạm vi Sản xuất + thu mua. Còn 5 NÊN SỬA + GV2-1 ghi thành nợ. Cổng gộp khác (Codex nếu PR đụng tiền /
dữ liệu khách, số test trong thân PR, tứ hợp) không thuộc phiên này. Nếu có sửa thêm sau commit này thì kết luận trên hết dùng (`CLAUDE.md` 2.5).
