# Soát nhóm QUYỀN GIỮA CÔNG TY — nhánh `viec/pkmax-bit` @ `13e116d`

Phiên soát mới, chỉ đọc (04/12/2026). Không thay Codex: các PR này đụng quyền, vẫn cần Codex 0 CHẶN (CLAUDE.md 2.5).

**Phạm vi:** migration 293, 402, 404, 440, 445, 450, 477, 487, 505, 506 (file chính, `_rollback.sql`, test) và phần backend/frontend
gọi các hàm đó: `routes/hanThe.js` (trang Hạn), `routes/duAn.js` (`/:deal/dieu-khien`), `routes/luong.js` (chuông dự án),
`routes/banGhi.js` (`nhac-chuoi`, `canh-bao`, `tam-dung`, `mo-lai`, `deal_khong_nguoi_giu`), `routes/hanhTrinh.js` (`doi-lap-dat`),
`routes/caiDatModule.js` (đội xưởng), `TamDungLenh.jsx`.

## Cách kiểm và số liệu

- PGlite 0.5.16, `--tests 293_,402_,404_,440_,445_,450_,477_,487_,505_,506_` trên cây làm việc ở `13e116d`:
  **`KẾT QUẢ: 10 đạt / 0 lỗi / 10 test; 0 migration lỗi`** (áp 215 migration 001…507).
  Cây làm việc lúc chạy còn thay đổi chưa commit ở `database/130_hanh_trinh_phat_sinh.sql` (của phiên khác, ngoài phạm vi).
- Test chứng minh tạm `database/tests/zz_soat_quyen_1.test.sql`: `1 đạt / 0 lỗi; 0 migration lỗi`. Đã xoá file sau khi chạy.
- Trùng hàm: so thân hàm (định nghĩa cuối, `diff -w`) giữa mỗi file và file số lớn nhất trước nó, rồi với file sau nó:
  - `tao_the_san_xuat` 281 → 293 (chỉ thêm 18 dòng) → 466 → 477 (chỉ thêm khối 477) → 490 (giữ khối 477, thêm 490). Không mất phần nào.
  - `ds_cong_ty_xuong` 279 → 293 · `nhac_han_crm` 253 → 404 → 410 · `dat_ngay_giao`/`dat_gio_giao` 279/298 → 402 → 470 (470 tách sang
    `dat_lich_giao`, vẫn giữ `sale_dieu_khien_ld` và chặn "thẻ đã kết thúc") · `ds_han_sap_toi` 445 → 482 (giữ lọc `co_quyen_ban_ghi 'xem'`,
    phần tiền thêm `xem_nhay_cam`) · `tra_lap_dat` 298 → 506 · `the_khoa_do_deal` / `chan_*` / `khoa_the_khi_deal_dung` 468 → 505. Đều chép từ bản mới nhất.
- Bản hoàn tác: thân trả về khớp 0 dòng khác với bản gốc (293→281/279, 404→253, 477→466, 505→468 ×4, 506→298). 402 rollback trả 279/298.
- `security definer`: mọi hàm mới đều revoke `anon` (cả `public`); hàm nội bộ (`sale_dieu_khien_ld`, `nhom_thong_bao`, `the_khoa_do_deal`,
  `the_lenh_cua_deal`, `bao_tam_dung_lenh`, `deal_cho_tam_dung`, `canh_bao_the`, `nhac_han_crm`, `nhac_de_nghi_cho`) revoke cả `authenticated`.
  Hàm trigger `thong_bao_dat_gap`, `chan_the_khoa_chuyen_cot`, `chan_vat_tu_the_khoa`, `khoa_the_khi_deal_dung` revoke `public, anon, authenticated`.
- 5 hàm chung (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`) và `gop_doi_tac`: **không file nào trong
  phạm vi định nghĩa lại**. `tao_the_san_xuat` chỉ GỌI `luong_den`, `chuyen_buoc` như trước.
- Backend: mọi route gọi `req.db.rpc` bằng token người dùng (không service-role), có `zod` kiểm uuid/độ dài. Quyền do hàm SQL quyết.

## Đối chiếu từng chỗ NỚI với test chéo công ty

| Migration | NỚI gì | Test chéo công ty |
|---|---|---|
| 402 | Sale (quyền Bàn giao deal, không phải thành viên chéo) đổi ngày/giờ lấy hàng thẻ Lắp đặt công ty khác; đổi đơn vị lắp | Có: Sale khác, quản đốc xưởng (công ty khác) bị chặn; Lắp B nhận thẻ, người Lắp A ra |
| 404 | Sale gửi Nhắc tới thẻ SX/LĐ công ty khác trong chuỗi deal | Có: Sale khác, điều phối công ty lắp khác bị chặn |
| 477 | Sale vai "Xem" trên thẻ SX cùng công ty | Có: thẻ xưởng công ty khác không thêm Sale, kể cả khi Sale làm ở đó |
| 293 | Trả tên + id đội xưởng công ty khác cho Sale (xem phát hiện 1) | Test 293 có dựng hai công ty và khẳng định hàm trả đội; nhưng đầu file ghi "Không nới quyền" |
| 440, 445, 450, 487, 505, 506 | Không nới (chỉ đọc theo `co_quyen_ban_ghi 'xem'`, hoặc siết) | 445, 487, 505, 506 có ca chéo; 440 có ca "không thấy tin của B" |

## Phát hiện

### 1. NÊN SỬA — 293 ghi "Không nới quyền" nhưng lộ danh sách nhân viên xưởng công ty khác cho Sale
- **File:** `database/293_thanh_vien_du_an_sx.sql:219-223` (`ds_cong_ty_xuong` → `thanh_vien`), đầu file dòng 6.
- **Kịch bản:** Sale công ty bán (chỉ cần quyền Bàn giao của một deal của mình) gọi `ds_cong_ty_xuong(deal)` → nhận `id` + `ho_ten`
  của đội thành viên dự án của **mọi xưởng trong hệ sinh thái**, kể cả công ty khác. RLS `nhan_vien` (008: `co_quyen_tren_nv`) không cho Sale thấy những người này.
- **Bằng chứng:** PGlite, test tạm `zz_soat_quyen_1`: đăng nhập Sale công ty bán → `select count(*) from nhan_vien where id = THỢ xưởng` = **0**,
  nhưng `ds_cong_ty_xuong(...) -> 'cong_ty' -> xưởng -> 'thanh_vien'` chứa `{"ho_ten": "NV 993-03"}`. Cả hai assert đạt.
- **Mức:** dữ liệu là tên nhân viên (không phải dữ liệu khách, tiền, SĐT), cần cho hộp "CRM bỏ bớt người". Tên xưởng và tên phụ trách thẻ
  công ty khác cũng đã hiện ở chỗ khác (`tra_lap_dat`, `chi_tiet_du_an`). Nên không xếp CHẶN. **KHÔNG CHẮC** về phân loại: nếu PM coi tên
  nhân viên công ty khác là "kênh đưa dữ liệu ra ngoài một công ty" (2.5) thì phần test đã có (test 293 dựng hai công ty) nhưng phải sửa đầu file.
- **Sửa nhỏ nhất:** sửa câu ở đầu file 293 thành "NỚI: Sale thấy tên đội xưởng (cả công ty khác) khi lập kế hoạch". Thêm một assert vào test 293:
  người không có quyền Bàn giao bị chặn khi gọi. Nếu muốn siết: chỉ trả `thanh_vien` khi `c.id = b.cong_ty_id`
  hoặc người gọi là thành viên công ty `c`. Với xưởng công ty khác thì chỉ trả số người.

### 2. NÊN SỬA — Tạm dừng lệnh (505) không dừng và không báo xưởng / đội lắp công ty khác, Sale không được nhắc
- **File:** `database/505_tam_dung_lenh.sql:46,143` (`the_khoa_do_deal`, `the_lenh_cua_deal` chỉ lấy thẻ cùng công ty);
  `frontend/src/components/module/khoi/TamDungLenh.jsx:37-41`.
- **Kịch bản:** deal ở công ty A, xưởng là công ty B. Sale bấm "Tạm dừng lệnh · Chờ cọc". Thẻ SX ở B vẫn chạy, quản đốc B **không nhận tin**.
  Màn chỉ ghi "Thẻ … cùng công ty không chuyển cột". Sale dễ hiểu là đã dừng hết → xưởng B vẫn cắt ván, vẫn mua vật tư.
  Đây là chuyện tiền và vận hành, không phải lộ dữ liệu. Khoá thẻ công ty khác thì phải TRÌNH (phiếu 1.5). Đầu file 505 đã ghi rõ chỗ này.
- **Bằng chứng:** `database/tests/505_tam_dung_lenh.test.sql:135` và `506_…test.sql:123-124` khẳng định thẻ công ty khác không khoá, không có tin.
- **Sửa nhỏ nhất (không nới quyền):** khi đang dừng, nếu deal còn thẻ SX/LĐ ở công ty khác thì `TamDungLenh.jsx` hiện thêm một dòng:
  "Xưởng / đội lắp công ty khác KHÔNG dừng theo, chưa được báo — dùng nút Nhắc". Nút Nhắc đã có (`nhac_chuoi`, 404).

### 3. GHI CHÚ — Quyền tạm dừng là `sua` deal, còn các nút "Sale điều khiển" khác dùng `ban_giao`
- **File:** `database/505_tam_dung_lenh.sql:189` so với `402_sale_dieu_khien_lap_dat.sql:14,78`.
- **Kịch bản:** người cùng công ty sửa được deal (ví dụ được thêm vào deal, vai trò có `crm.sua` phạm vi "tham gia") nhưng không có quyền Bàn giao
  vẫn dừng / mở lại được lệnh sản xuất. Thành viên chéo công ty bị chặn đúng. Không lộ dữ liệu sang công ty khác.
- **Đề xuất:** nếu ý anh là "chỉ người bàn giao mới dừng/mở" thì đổi điều kiện sang `co_quyen_ban_ghi(p_deal, 'ban_giao')`. Giữ như hiện tại cũng hợp lệ. KHÔNG CHẮC ý định.

### 4. GHI CHÚ — Đổi đơn vị lắp (402) chuyển cả bình luận / tệp / lịch sử của thẻ sang công ty lắp mới
- **File:** `database/402_sale_dieu_khien_lap_dat.sql:104-112`. Hàm chỉ xoá việc, bộ việc, người. `ban_ghi_binh_luan`, `ban_ghi_tep`, `nhat_ky` vẫn gắn thẻ.
- **Kịch bản:** Lắp A đã bình luận hoặc tải tệp trên thẻ (trước khi tiếp nhận) → sau khi Sale đổi sang Lắp B, người Lắp B đọc được.
  RLS bình luận là `co_quyen_ban_ghi(ban_ghi_id,'xem')`, mà thẻ giờ thuộc B. Rủi ro thấp: hàm chỉ chạy khi chưa tiếp nhận, chưa việc nào xong.
  Mô tả thẻ đã không có SĐT (497). **KHÔNG CHẮC** tệp trong Storage có đổi theo không, vì đường dẫn tệp có thể gắn công ty cũ. Chưa kiểm Storage (PGlite không có).
- **Đề xuất:** ghi rõ trong đầu file 402. Hoặc chặn đổi đơn vị khi thẻ đã có bình luận/tệp của người công ty lắp cũ.

### 5. GHI CHÚ — Tiêu đề deal (có thể chứa SĐT) đi sang công ty khác qua tin nhắc / tin đội xưởng
- **File:** `404_pm_nhac_chuoi.sql:31` ("dự án <tên deal>" gửi phụ trách thẻ công ty khác); `293_…sql:177` ("Bạn được thêm vào dự án <tên deal>").
- Không phải lỗ mới: thẻ SX/LĐ vốn mang `tieu_de` của deal (đặc tả quyền giữa công ty đã ghi). Nêu để phiên sửa tiêu đề chuỗi (`tieu_de_chuoi`)
  gom cả hai chỗ tin nhắn này.

### 6. GHI CHÚ — Nhắc (404) không giới hạn số lần
- **File:** `404_pm_nhac_chuoi.sql:14` (đã ghi `shortcut`). Người xem được thẻ, hoặc Sale của deal, bấm liên tục được → làm phiền phụ trách thẻ công ty khác.
  Không lộ dữ liệu. Thêm giới hạn (ví dụ một lần mỗi 10 phút cho mỗi người gửi + thẻ) khi có phản ánh.

### 7. GHI CHÚ — Nhãn "Chưa qua cổng" (506) cho đội lắp công ty khác biết deal chưa thu đủ
- **File:** `506_nhan_canh_bao_lenh.sql:28-31`. Cờ tính cả cho thẻ Lắp đặt khác công ty với deal. Chỉ là cờ đúng/sai, không số tiền.
  Đầu file đã ghi lý do: cùng thông tin đã lộ trong câu chặn khi kéo thẻ qua cổng. Đồng ý không chặn.

### 8. GHI CHÚ — Hoàn tác 402 xoá `sale_dieu_khien_ld` mà 404, 415, 470 còn gọi
- **File:** `402_sale_dieu_khien_lap_dat_rollback.sql:42`. Hàm plpgsql không giữ phụ thuộc nên `drop` vẫn chạy. Nếu hoàn tác 402 mà chưa
  hoàn tác 404/415/470 thì các hàm đó lỗi lúc chạy. Hoàn tác đúng thứ tự (lùi từ số lớn) thì không sao. Nên ghi câu "chạy sau 470, 415, 404 rollback"
  như 505/506 đã ghi.

## Đã kiểm, không thấy lỗi
- `thong_bao_du_an` / `danh_dau_thong_bao_du_an` (440): chỉ tin của chính mình; tên nhóm chỉ hiện khi xem được deal (`nhom_thong_bao`), còn lại vào "Khác".
- `ds_han_sap_toi`, `lich_su_gia_han` (445): `p_cong_ty` nào cũng được, nhưng từng dòng lọc `co_quyen_ban_ghi 'xem'`. `ds_de_nghi_toi_gui` chỉ đề nghị mình gửi.
- `dieu_khien_du_an` (450): đi qua `chi_tiet_du_an` (cùng câu lỗi khi không có quyền). Đề nghị đổi hạn chỉ hiện khi xem đủ thẻ đích, xem đủ thẻ gửi,
  hoặc mình là người gửi. `ps_han` chỉ lấy thẻ xem đủ. Không có tiền.
- `sale_dieu_khien_ld` / `doi_don_vi_lap` (402): đòi Bàn giao của deal gốc và loại thành viên chéo; công ty đích phải cùng hệ sinh thái, có phần Lắp đặt.
- `tao_the_san_xuat` (477): chỉ thêm Sale khi thẻ cùng công ty deal và Sale đang làm ở đó. Không bật cờ `cheo`.
- `nhac_de_nghi_cho` / `deal_khong_nguoi_giu` (487): chỉ báo quản lý cùng công ty chủ thẻ; danh sách chỉ quản trị hệ sinh thái.
- `canh_bao_lenh` (506): tối đa 500 id, từng id kiểm `co_quyen_ban_ghi 'xem'`. Nhãn tạm dừng không hiện trên thẻ công ty khác.

## Kết luận

**Số CHẶN: 0.** NÊN SỬA: 2 (phát hiện 1, 2). GHI CHÚ: 6.

Nhóm quyền giữa công ty đạt 0 CHẶN trên commit `13e116d` theo phiên soát này. Chưa đủ cổng gộp:
- vẫn cần **Codex 0 CHẶN** (PR đụng quyền);
- PM xem lại cách xếp phát hiện 1 (KHÔNG CHẮC: tên nhân viên công ty khác có tính là "kênh ra ngoài một công ty" không);
- phát hiện 2 là việc giao diện; khoá thẻ công ty khác vẫn chờ anh Hùng (phiếu 1.5).

Chưa kiểm: Storage (đường dẫn tệp khi thẻ đổi công ty), trợ lý AI (phần AI đổi ở 287, ngoài 10 migration này;
mọi công cụ đều gọi `ctx.db` bằng token người dùng), ghi đồng thời (PGlite một phiên).
