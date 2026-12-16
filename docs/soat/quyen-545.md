# Soát 545 (ai quản lý thành viên thẻ) + sửa 130 — nhánh `viec/pkmax-bit` @ `8363721`

Đây là phiên soát mới, chỉ đọc (08/12/2026), không phải phiên viết PR. PR backen-pixel/Quanlycongviec-2#29, commit cuối
`8363721007c929c88f9f2dcaf2517ba6db8daa59`. Phiên này soát hai commit:

- `67e3256`: `database/545_quan_ly_thanh_vien_the.sql` (+ `_rollback.sql`, test), `backend/src/routes/banGhi.js` (GET /:id trả
  `quyen.thanh_vien`), `backend/tests/thaoTacThe.test.js`, một dòng trong `ChiTietBanGhi.jsx`.
- `8363721`: `database/130_hanh_trinh_phat_sinh.sql` (`create function tao_the_san_xuat` thành `create or replace`).

Phiên này không thay Codex. PR đụng quyền dữ liệu khách nên vẫn cần Codex 0 CHẶN trên commit cuối (CLAUDE.md 2.5).

**Kết luận: 1 CHẶN · 3 NÊN SỬA · 6 GHI CHÚ.** Chưa đạt 0 CHẶN.

## Cách kiểm và số liệu

- Cây mã lấy đúng commit: `git archive 8363721` ra thư mục tạm. Cây làm việc của repo còn thay đổi chưa commit của phiên khác, nên không chạy test trên đó.
- **Test SQL** (PGlite 0.5.16, đủ 236 test): `KẾT QUẢ: 236 đạt / 0 lỗi / 236 test; 0 migration lỗi`.
- **Test backend**: `tests 196 · pass 196 · fail 0`.
- Test frontend: không chạy (chỉ đổi một prop).
- Đọc thân hàm cuối cùng sau khi áp mọi migration. Tìm trong `pg_proc` mọi hàm có lệnh ghi `public.ban_ghi_nguoi`.
  Bảng này không cho `authenticated` insert / update / delete trực tiếp. RLS chỉ có policy đọc. Chỉ có một trigger, `giu_vai_thanh_vien`.
  Hàm ghi mà người dùng gọi được: `luu_thanh_vien_the`, `dat_nguoi_ban_ghi`, `luu_viec_ban_ghi`, `tao_ban_ghi`, `tao_the_san_xuat`,
  `tao_the_ldvc`, `tao_sx_con`, `doi_ban_giao_sx`, `doi_don_vi_lap`. Hàm trigger: `giao_nguoi_mac_dinh`, `sinh_viec_tu_mau`, `doi_doi_lap`, `bo_cheo_khi_doi_cong_ty`.
- Thử phá bằng PGlite. Script tạm ở thư mục ngoài repo, không thêm vào repo. Dựng giống test 545
  (QT = quản trị HST, SALE = phụ trách, TG = Tham gia, CTN = Chịu trách nhiệm, KHAC = vai Xem, N7 = nhân viên cùng công ty, không ở thẻ).
  Mọi lệnh dưới đây chạy với vai TG:

  | # | Thao tác của TG | Kết quả |
  |---|---|---|
  | E1 | `luu_viec_ban_ghi(thẻ, null, {tieu_de, nguoi_lam_id: N7})` | **OK** → N7 thành Tham gia của thẻ |
  | E2 | `luu_viec_ban_ghi(..., nguoi_cung: [KHAC])` | **OK** → KHAC từ Xem thành Tham gia |
  | E3 | `luu_viec_ban_ghi(..., nguoi_lam_id: CTN)` | OK, CTN giữ vai (trigger `giu_vai_thanh_vien`) |
  | E4 | `sua_ban_ghi(thẻ, {phu_trach_id: TG})` | **OK** → TG thành phụ trách |
  | E5 | sau E4: `quan_ly_thanh_vien_the(thẻ)` | **true** |
  | E6 | sau E4: `luu_thanh_vien_the(thẻ, [], [CTN])` | **OK** → CTN bị bỏ khỏi thẻ. SALE (phụ trách cũ) không còn trên thẻ |

## CHẶN

### C1. Thành viên Tham gia tự đổi Phụ trách về mình rồi quản lý thành viên. 545 bị vượt bằng thao tác thường
- `sua_ban_ghi` cho đổi `phu_trach_id` khi `pham_vi_ban_ghi(cong_ty, ma.sua, p_id, phụ_trách_MỚI, ...)` đúng.
  Với phạm vi `tham_gia`, điều kiện này luôn đúng với người có tên trên thẻ (nhánh `ban_ghi_nguoi`). Đặt phụ trách mới là chính mình cũng đúng (`p_phu_trach = toi`).
  Vậy TG (cả Giám sát / Xem cùng công ty, vì vai không xét ở nhánh này) đặt được mình hoặc bất kỳ ai làm phụ trách. Sau đó TG qua cửa
  `quan_ly_thanh_vien_the` và thêm / bỏ / đổi vai tuỳ ý (E4–E6). Người phụ trách cũ mất thẻ.
- Đây là thao tác bình thường trên giao diện. Ô "Phụ trách" ở đầu thẻ, form "Thông tin → Sửa" và hộp "Chuyển người phụ trách" đều hiện khi có `q.sua`
  (`ChiTietBanGhi.jsx` dòng 557–560, 618–623, 760–772). Báo cáo vòng 8 mục 7 cũng ghi: "Kế toán (Tham gia) mở được form Sửa thông tin LĐ #1
  (phụ trách, hạn, mô tả)". Thao tác hàng loạt `phu_trach` đi qua `sua_ban_ghi` nên cũng mở.
- Vì sao CHẶN: mục đích duy nhất của PR là ranh giới quyền "Tham gia không quản lý thành viên". Test 545 và thân PR khẳng định điều này,
  nhưng nó không đứng được qua hai lần bấm. Theo 2.5 đây là lỗ thật (thao tác thường cũng gặp), không phải loại hiếm.
- Cách gỡ gọn (gợi ý, người viết PR quyết): thêm một migration mới cho `sua_ban_ghi`. Khi `phu_trach_id` đổi thì đòi thêm
  `quan_ly_thanh_vien_the(p_id)`. Ai được giao lại người phụ trách cũng là ai quản lý thành viên, khớp ý (b).
  Thêm test: TG đổi phụ trách bị chặn; SALE / QL / QT vẫn đổi được; `thao_tac_hang_loat 'phu_trach'` của TG bị từ chối.
  `chuyen_cong_ty_the` (dòng kiểm 37 dùng `pham_vi_ban_ghi(..., p_the, v_nv, ...)` ở công ty đích) cùng gốc: xem N3.
  Cách khác theo 2.5: thu hẹp lời khẳng định trong thân PR, ghi rõ ở mục (4), và PM quyết có gộp kèm nợ hay không.
  Nhưng khi đó test 545 đang khẳng định một điều sai.

## NÊN SỬA

### N1. Giao việc vẫn thêm được bất kỳ ai cùng công ty làm Tham gia. Kịch bản "thêm cả công ty vào deal" (7.3) còn đường
- `luu_viec_ban_ghi` chỉ đòi `co_quyen_ban_ghi(sua)`. `nguoi_lam_id`, `giam_sat_id`, `nguoi_cung` (20 người một lần, 200 việc mỗi thẻ) nhận
  mọi người đang ở công ty và chèn họ vào `ban_ghi_nguoi` vai `tham_gia` (E1). Người mới được xem và sửa thẻ, tức là thấy tên / SĐT / địa chỉ khách.
- Commit có ghi "hàm giao việc vẫn tự thêm người được giao". Nhưng giao diện `KhoiPhanCong` cố ý chỉ cho chọn thành viên dự án và đòi
  "Thêm vào dự án" trước. API thì không đòi, nên chặn ở 545 chỉ là chặn trên giao diện cho đường này.
- Ít nhất: ghi rõ ở mục (4) của thân PR và ghi nợ. Tốt hơn: `luu_viec_ban_ghi` chỉ nhận người mới chưa ở thẻ khi `quan_ly_thanh_vien_the`
  đúng, hoặc khi người đó ở chuỗi dự án (`thanh_vien_du_an_the`, 539). Việc này không gọn bằng C1 nên tách PR được.
- E2 (Xem → Tham gia qua giao việc): theo 7.3, vai không cho thêm quyền với người cùng công ty, nên không leo quyền. Không xếp riêng.

### N2. Trùng hàm `dat_nguoi_ban_ghi` với 580 của đội AI (PR backen-pixel/Quanlycongviec-2#26, `origin/viec/backen-pixel` @ `12dff7e`)
- 580 viết lại `dat_nguoi_ban_ghi` từ thân 015 và thêm `perform public.kiem_the_mo(p_id)` (B7-R: thẻ đã thắng / huỷ không đổi người).
  Nhưng 580 **không có** kiểm thành viên chéo của 282 và kiểm của 545.
- Áp theo tên file thì 545 thắng 580: dựng CSDL mới, hoặc gộp #26 trước #29, thì mất `kiem_the_mo` mà không báo lỗi.
  Ngược lại, CSDL dev đã có 545, nếu sau này áp 580 lên dev thì 580 thắng: mất cả kiểm 282 lẫn 545 trên dev.
- PR nào gộp sau phải gộp thân: kiểm 282 + kiểm 545 + `kiem_the_mo`. Báo PM và đội AI trước khi gộp PR thứ hai. Không phải 5 hàm của mục 2.3.
- Đã kiểm `luu_thanh_vien_the`, `quan_ly_thanh_vien_the`, `sua_ban_ghi`, `luu_viec_ban_ghi` trên `origin/main` và `origin/viec/backen-pixel`
  (file 3xx–5xx): không có định nghĩa khác.

### N3. Giao diện còn mở nút quản lý thành viên ở chỗ khác ngoài tab Thành viên
- `KhoiPhanCong` "Thêm vào dự án" vẫn hiện theo `duocSua={q.sua}`. TG bấm thì chỉ thấy lỗi 42501 sau khi xác nhận.
- `LichHen.jsx` (sửa sự kiện, dòng 655–665): `PATCH` lưu trước, sau đó `PUT /thanh-vien` mới bị chặn. TG đổi danh sách tham gia thì sự kiện
  lưu một nửa rồi báo lỗi.
- Nên ẩn hoặc khoá theo `quyen.thanh_vien`, như tab Thành viên. Hàm SQL vẫn là chỗ chặn, nên đây không phải lỗ quyền.
- Cùng gốc với C1: `chuyen_cong_ty_the` cho người có quyền sửa (kể cả TG) chọn phụ trách mới ở công ty đích. Lúc kiểm, dòng `ban_ghi_nguoi`
  của TG còn trên thẻ, nên TG có phạm vi `tham_gia` ở công ty đích thì cũng qua. Sửa C1 nên xem cả hàm này.

## GHI CHÚ

- **G1 `pham_vi_ban_ghi` với mã thẻ null** (đã đọc thân cuối, 282): quản trị HST → đúng. `p_phu_trach = toi` → đúng.
  `cong_ty` / `phong_ban` / `khu_vuc` xét theo cột của thẻ, không đổi. `tham_gia`: bỏ nhánh "có tên trong danh sách", giữ "quản lý trực tiếp
  của phụ trách". Đúng ý. Nhánh chéo công ty: mã thẻ null nên luôn sai. Kiểm "thẻ đã xoá" trong `pham_vi_ban_ghi` bị bỏ qua khi mã null,
  nhưng `co_quyen_ban_ghi(b.id, 'sua')` đứng trước đã chặn. Test 545 có ca thẻ đã xoá. Không thấy phạm vi nào trả sai.
- **G2 thành viên chéo (282):** điều kiện `vai_thanh_vien_cheo(b.id, toi()) is null` khiến thành viên chéo (kể cả vai Chịu trách nhiệm) luôn
  không quản lý được, khớp 282. Test 545 không có ca chéo riêng. Test 282 vẫn đạt. PR này SIẾT nên luật "nới phải kèm test chéo" của 2.5 không áp,
  nhưng thêm một dòng assert CTN chéo → false sẽ rẻ.
- **G3 rollback:** áp đủ migration, sau đó áp `545_..._rollback.sql`. Thân `luu_thanh_vien_the` và `dat_nguoi_ban_ghi` khớp từng ký tự với bản
  `--skip 545` (thân 282). Quyền execute giữ nguyên. `quan_ly_thanh_vien_the` bị drop. Backend gặp CSDL chưa có hoặc đã lui 545 thì lùi về `quyen.sua`.
- **G4 backend:** GET /:id gọi thêm một RPC mỗi lần mở thẻ, kể cả khi thẻ 403 / đã xoá. Lỗi bất kỳ của RPC này (không chỉ "không có hàm")
  đều lùi về `quyen.sua`, nên nút hiện mà bấm bị chặn. Chấp nhận được vì SQL là chỗ chặn.
- **G5 hành vi mới cần nói trong thân PR:** TG không tự rời thẻ được nữa (bỏ chính mình cũng qua `luu_thanh_vien_the`).
  `tiep_nhan_the` vẫn cho người có quyền sửa nhận thẻ Sản xuất / Lắp đặt **chưa có phụ trách**, rồi thành phụ trách và quản lý được thành viên.
  Đây là đúng nghĩa "tiếp nhận".
- **G6 sửa 130 (`8363721`):** diff chỉ đổi `create function` thành `create or replace` và thêm một dòng chú thích. Thân hàm không đổi.
  - CSDL đã áp 130: không chạy lại. Repo không có sổ checksum migration. Nên CSDL dev không bị ảnh hưởng.
  - CSDL dựng mới: thứ tự là 111 (`create or replace tao_the_san_xuat(uuid)`) rồi 130. Vì vậy thân 1 tham số ở giữa là **thân 130 (cũ hơn)**,
    còn trên dev là thân 111 (130 áp trước 111). 260 drop bản `(uuid)` và tạo bản `(uuid, uuid, jsonb)`. Mọi bản sau (268…490) đều là 3 tham số,
    nên schema cuối như nhau. Chỉ chạy `--max` trong khoảng 130–259 mới thấy thân khác dev. Vô hại.
  - Trước sửa, CSDL mới lỗi dây chuyền. Sau sửa: 0 migration lỗi (số ở trên). Ngoại lệ "migration đã chạy không sửa" hợp lý vì chỉ đổi cách tạo.

## Phần đã kiểm, không có vấn đề

- `quan_ly_thanh_vien_the`: `security definer`, `search_path = ''`, revoke `public, anon`, grant `authenticated`. Test 545 có assert.
- `luu_thanh_vien_the`, `dat_nguoi_ban_ghi`: chỉ thêm một khối kiểm sau kiểm 282. Phần thân còn lại giống 282.
  `thao_tac_hang_loat 'tham_gia'` đi qua `dat_nguoi_ban_ghi` nên bị chặn (test 545 có).
- Các hàm ghi `ban_ghi_nguoi` khác: tạo thẻ (`tao_ban_ghi`, `tao_the_san_xuat`, `tao_the_ldvc`, `tao_sx_con`), đổi đội / xưởng
  (`doi_ban_giao_sx`, `doi_don_vi_lap`) có cửa quyền riêng. Trigger lấy người theo cấu hình (người mặc định của giai đoạn, mẫu việc),
  không theo lựa chọn của TG. Không dùng được để vượt 545, trừ đường giao việc (N1).
- 5 hàm của mục 2.3 (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`) và `gop_doi_tac`: hai commit không định nghĩa lại.

## Chưa kiểm

- Không chạy test frontend. Không bấm thử giao diện.
- Không kiểm trên Postgres thật hay PostgREST. Không đụng CSDL dev.
