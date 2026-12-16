# 15 — Chia vùng: ai viết gì, dải số migration, ai sửa hàm nào

Cập nhật 26/11/2026. QLCV-2 **chưa chạy thật**. "Anh" = anh Hùng, chủ doanh nghiệp, người duyệt cuối. pkmax-bit = lập trình viên làm QLCV-2 từ 18/11 (CRM ở PR #22, CI).
Tài liệu này chỉ ghi quyết định và luật. Ý nghĩa từng phần Móng (K1–K18, K16 đã bỏ): `docs/14-mong.md`. Luật nhánh: `docs/06-quy-tac-nhanh-git.md`.
"Sổ tay đội mục 9" là luật QLCV-2 trong sổ của đội AI (không có trong repo); anh duyệt áp ngày 25/11.

**Trạng thái:** **Đã duyệt** = anh nói trực tiếp. **PM quyết** = người điều phối của đội AI (PM) quyết theo tứ hợp; anh đổi được.
**Mặc định** = dùng trong lúc chờ người có quyền trả lời. **Đề xuất** = đã gửi, chưa ai duyệt. **[CHỜ ANH CHỐT]** = để trống, không tự điền.
**Hiện trạng** = tình hình ngày cập nhật, không phải quyết định.
Còn trống (26/11): vai MinDuc, người duyệt giao diện, chia màn với pkmax-bit, CSDL thử (anh); chủ thân 5 hàm (chờ pkmax-bit).

## 1. Ai viết vùng nào

| Vùng | Người viết / giữ | Trạng thái | Nguồn |
|---|---|---|---|
| Backend `backend/`, `database/`: Móng, vá bảo mật, lương | Đội AI (tài khoản GitHub `backen-pixel`) | Đã duyệt | anh 20/11: "Cho, đội AI viết" |
| Frontend `frontend/`: giữ phong cách Stitch, màn của Móng | Đội AI | Đã duyệt. Thay câu sáng 20/11 "đội AI chỉ làm backend" | anh 20/11: "em làm" (giao diện), rồi "Cho, đội AI viết" |
| CRM: backend + màn Stitch CRM, Tổng quan (migration 046–202) | pkmax-bit, PR #22 (đang mở) | Mặc định: đặc tả CRM bước 2 lấy #22 làm nền, không làm lại | `docs/adr/0002-xuong-main1-tu-tuong-main2.md` câu 9.3 |
| Đợt A khung module (K14): trường tự thêm, tệp, checklist, nhãn | pkmax-bit | Hiện trạng: việc của pkmax-bit | `docs/10-khung-module-dot-a.md`; `docs/adr/0002-…` mục 5.1 |
| Kiểm tự động CI (K2) | pkmax-bit | Chưa có CI. Trong lúc chờ: lối thoát ở mục 5 | sổ tay đội mục 9 |
| Chia màn giữa đội AI và pkmax-bit (không để hai bên cùng sửa một màn) | [CHỜ ANH CHỐT] | Chưa có quyết định | sổ đội 20/11: cần anh báo pkmax-bit |
| Vai của MinDuc ở QLCV-2 | [CHỜ ANH CHỐT] | Chưa có quyết định cho repo này | — |
| Người duyệt giao diện QLCV-2 | [CHỜ ANH CHỐT] | Chưa có. Luật "MinDuc soát giao diện" của nhánh `main2` repo cũ không tự áp sang đây | — |
| Soát và gộp PR vào `main` | Soát: Claude phiên mới, thêm Codex cho PR nhạy; pkmax-bit soát nếu kịp. Gộp: PM đội AI khi đủ cổng (mục 5) | Đã duyệt. Thay "pkmax-bit soát và gộp" (20/11) | anh 25/11, 26/11 |

## 2. Dải số migration

| Luật | Trạng thái | Nguồn |
|---|---|---|
| `main` đã gộp 001–045, 048–050 và 350. Số 046, 047 thuộc PR #22, chưa gộp | Hiện trạng 26/11 | `database/` |
| ~~pkmax-bit dùng số ≤ 299. Đội AI dùng 300–399~~ — **HẾT HIỆU LỰC 15/12/2026**: bỏ chia dải; PR vào sau lấy số lớn hơn số lớn nhất trên `main`; Móng đổi thành 579–597 | Anh quyết | anh 26/11: "Giữ P1 về dải số"; anh 15/12: bỏ chia dải |
| Trùng số với file đã gộp: bên gộp sau đổi sang số trống. Ví dụ: PR #22 phải đổi `050_ds_ban_ghi_nguon_trang` vì PR #25 (050) gộp trước | PM quyết; anh cho báo pkmax-bit. Tới 26/11 #22 chưa đổi | anh 26/11: "Bình luận đi" (cho báo pkmax-bit trên #22) |
| Trước mỗi lần đẩy: lấy `main` mới, kiểm số không trùng, chạy lại test trên đúng commit. Migration đã chạy thì không sửa, thêm số mới (`README.md`) | Đã duyệt | sổ tay đội mục 9 |

- **Vì sao đổi số không đủ:** thứ tự chạy theo tên file (`scripts/test-sql-pglite.mjs` sắp theo tên). Hai bên cùng
  `create or replace` một hàm thì file số lớn hơn thắng. Thân của bên kia mất mà **không báo lỗi**. Trùng hàm phải gộp thân (mục 3).
- **Đội AI đã giữ** (PM quyết 26/11): 350 = sửa lương (PR #27, đã gộp); 579–596 = chuỗi Móng (579–581 là PR #26); 597 = nối 5 hàm với #22. Số trống tiếp: 598 (từ 15/12 hết chia dải: lấy số lớn hơn số lớn nhất trên `main`).
- **pkmax-bit hết dải ≤ 299** (01/12: 291–299 trên nhánh `viec/pkmax-bit`, chưa gộp). Dùng tiếp **400 trở đi** [đề xuất 01/12, pkmax-bit chọn;
  chờ anh xác nhận]. Đã dùng: 400 = mô tả quyền theo 291–299 (chỉ dữ liệu). Lưu ý: 400+ chạy SAU mọi file 3xx của đội AI —
  migration 400+ mà `create or replace` hàm đội AI cũng sửa thì thắng thân bên kia (mục 3): phải gộp thân trước.

## 3. Ai sửa hàm nào

### 3.1 Năm hàm hai bên cùng viết lại, và `gop_doi_tac`

| Hàm | PR #22 (pkmax-bit) thêm gì | Đội AI giữ gì (vá + test) | Migration đội AI |
|---|---|---|---|
| `ds_ban_ghi` | 13 trường CRM; 3 tham số (`p_chi_mo`); trả `{ds, so_an}` | Trần 5.000 dòng + cờ "đã cắt"; không cắt âm thầm | 590, 597 |
| `chuyen_lead_noi_bo` | Cột bắt đầu, cột thắng theo pipeline của công ty | Chữ ký 5 tham số (`p_chuyen_tay`); không tự ghép khách theo SĐT lấy từ tin nhắn; thông báo chỉ mang mã thẻ | 580, 584, 597 |
| `chuyen_buoc` | Hạn theo giai đoạn; tự chuyển Lead → Deal → Khách; ghi ngày cho KPI; lý do kết thúc | Khoá thẻ đã kết thúc (048); huỷ yêu cầu duyệt đang chờ khi thẻ kết thúc, dọn khi mở lại | 585, 597 |
| `luong_den` | Cột bắt đầu theo pipeline | 4 câu thông báo theo vai trò chỉ mang mã thẻ | 584, 597 |
| `tao_the_khach` | Chặn SĐT trong danh sách chặn (072); cột theo pipeline | Báo lead mới chỉ mang mã thẻ | 584, 597 |
| `gop_doi_tac` (071 của #22) | Gộp khách trùng | Chạy được với nhật ký không xoá (587): lối riêng chỉ quanh 2 câu cập nhật, chỉ đổi cột trỏ, ghi dòng nhật ký mới | 597 |

| Luật | Trạng thái | Nguồn |
|---|---|---|
| **Chủ thân 5 hàm: pkmax-bit. Đội AI giữ vá bảo mật và test của mình** | Đề xuất. Đã gửi anh và pkmax-bit; chưa có xác nhận | anh 26/11 yêu cầu lập bảng "đề xuất ai là chủ" |
| **PR sửa thân một trong 5 hàm, kể cả bản nối 597: chỉ gộp khi pkmax-bit xác nhận và đã chạy thử chung với PR #22, có số pass/fail.** PR không đụng 5 hàm: cổng thường | Đã duyệt | anh 26/11 |
| PR đụng 5 hàm: 579–581 (#26), 582–586, 590–594, 597. Không đụng: 587–588, 589, 595–596 | Hiện trạng | — |
| `gop_doi_tac` vào cùng danh sách chờ pkmax-bit xác nhận (597 sửa thân hàm của #22) | PM quyết | 26/11 |
| Thân gộp đặt ở một migration nối, số lớn hơn cả hai dải (597): thân #22 làm nền, chèn vá đội AI, xoá bản chữ ký cũ, test kiểm mỗi tên hàm chỉ còn một bản; kèm thu quyền `anon` của 3 hàm #22. Có file lui. Chỉ áp khi migration của #22 đã áp | PM quyết (phương án P1; anh giữ P1) | 26/11 |

### 3.2 Hàm Móng (đội AI dựng)

Người viết: đội AI (`docs/adr/0002-xuong-main1-tu-tuong-main2.md` mục 5.1; anh 20/11). Móng "xong" khi PM đội AI và pkmax-bit cùng ký (`docs/14-mong.md` mục 3). Trừ 050, mọi số dưới đây **chưa gộp** (26/11); tên hàm lấy từ nhánh đội AI, có thể đổi khi gộp.

| K | Migration | Hàm chính |
|---|---|---|
| K1 (vá) | 050 (đã gộp); 579–586 | `chuyen_han_cong_ty`, `kiem_the_mo`, `chan_doi_email_dang_nhap`, `an_danh_khach`… |
| K5 nhật ký không xoá | 587 | `chan_sua_nhat_ky`, `bat_cong_ty_nhat_ky` |
| K3 quyền | 588 | `pham_vi_hieu_luc`, `chep_vai_tro_mau`; cột `vai_tro.toan_quyen` |
| K6 chặn theo công ty | 589 | `duoc_vao_kenh`, `hop_thu_bao_doi`; chính sách RLS mọi bảng |
| K11 danh sách có trần | 590 | `ds_ban_ghi` (trùng #22, xem 3.1), `hop_thu` |
| K12 khoá tài khoản | 591 | `de_nghi_khoa_tai_khoan`, `duyet_khoa_tai_khoan`, `huy_de_nghi_khoa_tai_khoan`, `khoa_khan_tai_khoan` |
| K10 dữ liệu cá nhân | 592 | `chan_du_lieu_ca_nhan_o_tu_do`, `che_cot_ca_nhan`, `chua_du_lieu_ca_nhan`, `ghi_nhat_ky` |
| K9 gốc Dự án | 593 | `gan_goc_ban_ghi`, `go_goc_ban_ghi`, `kiem_goc_ban_ghi` |
| K4 ma trận có phiên bản | 594 | `ghi_ma_tran_phien_ban`, `chup_ma_tran`, `xem_ma_tran_phien_ban`, `lich_su_ma_tran` |
| K7, K7b cửa ghi chuẩn | 595 | `yeu_cau_bat_dau`, `yeu_cau_xong`, `giu_version`, `nem_lech_phien_ban`; cửa ghi của 4 hàm lương và 4 hàm ma trận |
| K8 luật có phiên bản | 596 | `luat_doc`, `luat_nhap`, `luat_de_nghi`, `luat_phat_hanh`, `luat_hieu_luc`, `chan_doi_ghi_mot_lan`… |

K13 (giao diện) cũng do đội AI viết. K2 (CI) và K14 (Đợt A) là của pkmax-bit (mục 1).

### 3.3 Hàm lương

| Migration | Hàm | Trạng thái |
|---|---|---|
| 050 | `tinh_lai_phieu`, `tinh_ky_luong`, `chot_ky_luong`, `sua_phieu_luong`, `duyet_don_nghi`, `huy_don_nghi`, `cong_trong_khoang`… | Đã gộp (PR #25; anh 26/11: "Kiểm và gộp #25") |
| 350 | Sửa 6 lỗi CHẶN của 050: `tinh_lai_phieu`, `tinh_ky_luong`, `chot_ky_luong`, `cho_nghi_viec`, `huy_don_nghi`; trigger `nhat_ky_ngay_le` | Đã gộp (PR #27, 26/11) |
| 581, 594, 595 | Chuỗi Móng định nghĩa lại `tinh_lai_phieu` (581), `cho_nghi_viec` (594), `tinh_ky_luong`, `chot_ky_luong`, `sua_phieu_luong` (595) | Chưa gộp |

- Người viết hàm lương: đội AI. PR lương đụng tiền nên cần thêm Codex (mục 5).
- 350 gộp **trước** PR #26; chuỗi 579–596 đặt lại lên `main` và **mang phần sửa của 350** vào 581, 594, 595 (PM quyết 26/11). Lý do: `create or replace` thay cả thân hàm.

## 4. Nhánh

| Luật | Trạng thái | Nguồn |
|---|---|---|
| Mỗi tài khoản đúng một nhánh `viec/<tai-khoan>`. Nhánh chung duy nhất là `main` | Luật repo | `docs/06-quy-tac-nhanh-git.md` |
| pkmax-bit dùng `viec/pkmax-bit`. Đội AI dùng `viec/backen-pixel`; PR của đội AI đi lần lượt | Đã duyệt | sổ tay đội mục 9; `docs/adr/0002-…` câu 9.4 |
| **Không ngoại lệ:** mỗi tài khoản đúng một nhánh trên GitHub. Bỏ các ngoại lệ 26/11 (`-luong`, `-tailieu`, `-noi369`); việc song song làm ở nhánh trong máy | Hiệu lực 04/12 | pkmax-bit 04/12 (phụ trách giai đoạn phát triển) |
| Dọn 04/12: `-luong` xoá (đã gộp hết, PR #27); `-tailieu` xoá trước đó. `viec/backen-pixel` tua tới `-noi369-v2` (chứa trọn PR #26) rồi gộp `-noi369` bằng `-s ours` (giữ nội dung v2, bản 1 chỉ vào lịch sử vì v2 đã làm lại trọn 597), commit `12dff7e`; xoá cả hai nhánh 597. **PR #26 vì thế mang thêm toàn bộ 597 v2** (5 hàm chung → cổng mục 3). Trên `12dff7e` (giống hệt v2): SQL `--skip 111` 185 đạt / 6 lỗi / 1 xfail / 192, backend 235 / 1 lỗi — lỗi có sẵn từ v2 | Xong | pkmax-bit 04/12 |

## 5. Soát và gộp PR

| Cổng | Áp cho | Trạng thái, nguồn |
|---|---|---|
| Soát bằng Claude ở phiên mới (không phải phiên viết), 0 CHẶN trên đúng commit cuối, tối đa 2 vòng; vòng 2 chỉ kiểm phần đã sửa | Mọi PR | Đã duyệt (sổ tay đội mục 9) |
| Thêm **Codex 0 CHẶN trên đúng commit cuối** | PR đụng tiền, quyền hoặc dữ liệu khách; gồm PR #26 và các PR Móng đang chờ | Đã duyệt (anh 26/11). Thay câu 25/11 "QLCV-2 chưa dùng Codex" |
| Test chéo công ty; thiếu test = CHẶN | PR nới quyền dữ liệu khách, hoặc thêm kênh đưa dữ liệu ra ngoài một công ty | Đã duyệt (anh 25/11) |
| pkmax-bit xác nhận + chạy thử chung với PR #22, có số pass/fail | PR sửa thân 5 hàm (mục 3.1) | Đã duyệt (anh 26/11) |
| Số test: CI khi có. Chưa có CI thì ghi số pass/fail + SHA lần chạy test trên đúng commit cuối | Mọi PR | Đã duyệt (sổ tay đội mục 9) |
| Thân PR đủ mục: phạm vi; cách kiểm kèm số pass/fail; cách lui; phần KHÔNG xử lý; SIẾT/NỚI kèm vai nào thấy hoặc làm thêm–bớt gì; chấm tứ hợp | Mọi PR | Đã duyệt (sổ tay đội mục 9) |

- Sau vòng 2: CHẶN loại hiếm (đồng thời, dữ liệu trên 1.000 dòng, cấu hình bất thường) ghi thành nợ, PR vẫn gộp.
  Lỗ thật (thao tác bình thường cũng gặp; không chắc thì coi là lỗ thật) phải sửa xong mới gộp.
- Codex không chạy được (hết lượt dùng): hỏi anh, không tự thay bằng cách soát khác (PM; anh duyệt 25/11 cho repo cũ, áp sang đây vì Codex thành cổng từ 26/11).
- Sửa thêm sau khi đã đạt 0 CHẶN: kết luận cũ hết dùng, soát lại trên commit mới. **Người gộp:** PM đội AI, khi đủ mọi cổng (anh 25/11).
  Người hoặc phiên viết PR không tự gộp. Thiếu một cổng thì không gộp.

## 6. CSDL thử và môi trường

| Việc | Trạng thái | Nguồn |
|---|---|---|
| CSDL thử của QLCV-2: dùng chung CSDL thử của repo cũ hay có CSDL riêng | [CHỜ ANH CHỐT]. Mặc định trong lúc chờ: chỉ test trên Postgres tạm (PGlite, CI) và mock | sổ tay đội mục 9 (25/11) |
| Không dùng khoá hay CSDL production để chạy thử, test hay migration | Đã duyệt | sổ tay đội mục 9 |
| Lần deploy đầu; migration trên CSDL thật; chuyển dữ liệu; đổi biến môi trường | Trình anh | sổ tay đội mục 9; chi tiết `docs/14-mong.md` mục 5 |
