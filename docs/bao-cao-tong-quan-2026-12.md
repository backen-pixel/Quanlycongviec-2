# Báo cáo tổng quan QLCV-2 và kế hoạch tiếp theo

Lập 14/12/2026. **Bản nháp [đề xuất]**, chưa ai duyệt. Người đọc: anh Hùng (duyệt cuối) và pkmax-bit (lập trình viên).
Cách đọc: mỗi câu có nguồn trong ngoặc (file, số migration, mã commit). Chỗ không kiểm được ghi "chưa rõ".
Báo cáo chỉ đọc repo trên máy, nhánh `viec/pkmax-bit`. Không gọi GitHub, nên trạng thái PR trên GitHub ghi "chưa rõ".

---

## 1. Tóm tắt một trang

**Dự án là gì.** QLCV-2 là phần mềm quản trị nội bộ mới: nhân sự, quyền, CRM, sản xuất, lắp đặt, mua hàng, kế toán.
Dùng chung cho nhiều hệ sinh thái công ty. Nó sẽ thay phần mềm cũ TuBep Pro (`CLAUDE.md` mục 1; `README.md` "Phân cấp").

**Đang ở đâu.**
- **Chưa chạy thật.** Chưa có người dùng thật, chưa có CI (`CLAUDE.md` mục 1; thư mục `.github/` không có).
- `main` dừng ở commit `6e7554a` ngày 30/11, có 149 migration (đếm `git ls-tree main database/`).
- Nhánh `viec/pkmax-bit` đi trước `main` **129 commit**, chưa gộp (`git log main..HEAD`). Nhánh này đã đẩy lên GitHub (trùng `origin/viec/pkmax-bit`).
- Trên máy còn **8 migration chưa commit** (565–568, 572–575) và **18 file sửa** ở frontend, backend, test (`git status`).
- Thử vai trên CSDL dev đã chạy 10 vòng (vòng 6–15). Vòng 13: **chưa đơn nào đi trọn từ lead tới nghiệm thu và thu đủ tiền**
  (`docs/nghien-cuu/thu-vai/vong-13/bao-cao-tong-hop.md` mục "Trả lời câu hỏi chính").
- Vòng 15 (14/12) đã ghi được **87 đường thao tác** bấm thật trên giao diện cho 10 mục (`vong-15/DUONG-THAO-TAC.md`).
  Đơn mới vẫn kẹt ở bước lập Lắp đặt: ô "Người lắp nhận lệnh" trống (`vong-15/bao-cao-tong-hop.md`).

**Ba việc lớn nhất đã xong.**
1. CRM và Dự án đã có trên `main`: lead → deal → khách, báo giá, đơn, hoá đơn, công nợ, KPI, báo cáo, tổng quan dự án
   (migration 046–202, 265–266 trên `main`; mục menu ở `frontend/src/lib/phanHe.js` dòng 98–176).
2. Chuỗi Sale → Sản xuất → Lắp đặt → thu tiền bấm được trên giao diện. Vòng 10: deal #413 tới Hoàn thành, thu đủ 116 tr,
   dù nhiều chỗ phải nhờ PM gỡ (`vong-10/bao-cao-tong-hop.md` mục "Trả lời câu hỏi chính").
3. Lỗi cũ của phần mềm cũ phần lớn không lặp lại. Vòng 12 chấm 45 ca: 15 khỏi hẳn, 23 khỏi một phần, 3 còn lỗi
   (`vong-12/bao-cao-tong-hop.md` bảng "Vai"). Soát 5 nhóm tiền, luồng, Sản xuất, Lắp đặt, quyền: 0 CHẶN (commit `3d9a47b`).

**Ba rủi ro lớn nhất.**
1. **Gần hết việc từ 30/11 chưa vào `main`.** 129 commit chưa gộp, 8 migration chưa commit. Móng 351–369 chỉ nằm ở `origin/viec/backen-pixel`.
2. **Chưa kiểm được cách ly giữa hai hệ sinh thái**, Móng K6 (chặn theo công ty) chưa gộp, chưa có CI
   (`vong-13/bao-cao-tong-hop.md` chỗ nặng 2; `docs/14-mong.md` mục 1).
3. **Lệch luật đã chốt.** `CLAUDE.md` mục 2.1 [duyệt 23/11]: chưa duyệt Sản xuất v0.3 thì không xây thêm Sản xuất.
   Nhưng nhánh đã có nhiều migration Sản xuất (270–281 trên `main`; 490–491, 505–507, 520–522, 567–568 trên nhánh).
   Dải số 400+ chưa được anh xác nhận (`docs/15-chia-vung.md` mục 2).

**Ba việc cần anh quyết.**
1. Sản xuất: xác nhận hướng phần đã xây (`docs/22-ke-hoach-module-du-an.md` câu Q7) và chốt cách làm v0.3 (`docs/25-con-thieu-crm-sx-ld-ai.md` Q-25.5).
2. Trả lời 7 câu đầu của phiếu trình 04/12 (cổng giao hàng có xét tiền, ai ghi tiền, xưởng thấy gì của khách…).
   Bảng trả lời còn trống (`docs/nghien-cuu/phieu-trinh-anh-hung.md` mục "Bảy câu" và "Lời anh trả lời").
3. CSDL thử của QLCV-2 [CHỜ ANH CHỐT] (`CLAUDE.md` mục 2.8) và dải số 400+ (`docs/15-chia-vung.md` mục 2).

---

## 2. Phạm vi và các phần đã có

Mức xong: **Đã dùng thử được** = vai thật bấm được luồng chính trên CSDL dev · **Một phần** = có giao diện, còn chỗ chặn hoặc thiếu ·
**Chưa có** = chưa có trên giao diện. Danh sách phần lấy từ `frontend/src/lib/phanHe.js`.

| Phần | Làm được gì | Mức xong | Migration chính | Lỗi còn mở từ thử vai |
|---|---|---|---|---|
| Nhân sự | Hồ sơ, thêm mới, chức danh, sơ đồ tổ chức, nghỉ phép, lịch và ngày lễ, báo cáo hằng ngày, bảng lương, thuế (`phanHe.js` dòng 16–37) | Một phần. Lương chưa thử vì dev chưa áp 049, 050, 267, 350 (`vong-15/HUONG-DAN.md`) | 001, 009, 011, 022, 023, 025, 050, 350 | Chuyển phòng ban chỉ 1 lần/ngày; công ty 0 chức danh, chưa có mẫu báo cáo ngày (vòng 13 H1, H5) |
| Chấm công | — | **Chưa có** (mục "Chấm công" gắn `sapCo`, `phanHe.js` dòng 30). Đặc tả `docs/modules/cham-cong.md` chờ duyệt | — | — |
| CRM | Lead, Deal, Khách, Tổng quan, Giao việc, Sự kiện, Báo giá, Đơn, Hoá đơn, Công nợ, Hàng hoá, Báo cáo, KPI, Theo dõi hạn (`phanHe.js` dòng 148–176) | Đã dùng thử được | 046–202, 241–259, 480–489, 515, 560, 572 | Không @ được Xưởng / Lắp đặt; tìm theo SĐT không ra (S9); sửa tăng hoá đơn đã thu không hỏi lý do (K3); Công nợ quá hạn 778,75 tr so với 196,3 tr (K2) — vòng 13 |
| Sản xuất | Nhận bàn giao, kế hoạch xưởng 14 ngày, lệnh con, đổi xưởng / loại, tạm dừng lệnh, sự cố xưởng | Một phần. Mọi phân loại "Chưa có bộ" việc (vòng 13 X1). Đặc tả v0.3 chưa có | 260–261, 270–281, 490–491, 505–507, 520–522, 567–568 | Thợ xưởng còn nút Huỷ lệnh, Chuyển công ty (X11); thiếu phân loại Tủ áo, Cơ khí; nút Bàn giao Lắp đặt giấu trong tab Phát sinh (X5) |
| Lắp đặt – Vận chuyển | Thẻ lắp, lịch lắp tuần, bảng điều phối đội, lịch lấy hàng, sự cố công trình, nghiệm thu | Một phần | 262–263, 298, 470–471, 495–497, 525–531, 573–574 | **L1** thẻ sinh ra không người phụ trách (lặp 6 lần, vòng 12–13); vòng 14: ô người lắp trống, Sale không lập được thẻ; câu chặn nêu cột không có (vòng 14 L2) |
| Thu mua – Kho | Yêu cầu vật tư từ báo giá, đơn mua, phiếu nhận, đóng đơn còn thiếu, kho, kiểm kê | Một phần | 264, 268, 299, 492, 521–522, 562 | Huỷ đơn mua làm mất yêu cầu (K6); yêu cầu mất hệ số (K5); vật tư ngoài danh mục không vào tồn (K7) — vòng 13 |
| Kế toán | Phải thu, lãi gộp, đảo khoản thu (không xoá) | Một phần | 560, 561, 562, 565, 566 | Kế toán chưa tự ghi thu, phải nhờ Sale (vòng 9–11; chờ anh câu 2.2); tổng hoá đơn lệch 10 tr giữa Công nợ và Phải thu (vòng 12–13 K1) |
| Dự án | Tổng quan dự án, Quản lý phát sinh, Việc theo vai, Hạn (`phanHe.js` dòng 98–118) | Đã dùng thử được (vòng 10 P1: "Chặng đúng ở mọi bước") | 265–266, 284–290, 420–450, 538–550 | % việc không theo; chuông PM còn trôi (vòng 10 P1, P4) |
| Hệ thống | Phân quyền & vai trò, nhật ký truy cập, thùng rác, cấu hình công ty, quy trình (`phanHe.js` dòng 52–70) | Một phần | 008, 020, 022, 275–276, 297, 545, 549 | Vai "Nhân viên" bật 54/72 quyền (H1); nhiều vai xem được ma trận quyền, danh bạ có email (X11, S14, H7, K10) — vòng 13 |
| Marketing | Nối Facebook / Zalo lấy lead, hộp thư (`phanHe.js` dòng 181) | Chưa rõ: chưa vòng thử vai nào thử (vòng 15 P7 chỉ xem đường vào). Kênh đã nối thật (`CLAUDE.md` mục 1) | 030, 031, 033, 035, 036, 038, 044 | Chưa có dữ liệu thử vai |
| Không gian chung, Sự kiện, Kế hoạch phòng ban | Nhắn nhóm, sự kiện và lịch lắp, kế hoạch phòng ban, bảng tuần | Một phần. Vòng 15 H6 đang chờ kết quả | 170, 230, 256, 257 | Lịch hẹn tạo ở Sự kiện không lên Lịch lắp tuần (vòng 12 L6) |

Ghi chú: "Kho & Chuỗi cung ứng" còn ở danh sách "sắp có" (`phanHe.js` dòng 76–78).

---

## 3. Móng (K1–K18)

Nguồn chính: `docs/14-mong.md` mục 1 và 6. **Tài liệu này cập nhật lần cuối 26/11**, nên cột "Bây giờ" kiểm lại bằng git.

| K | Tên | Theo `docs/14-mong.md` (26/11) | Bây giờ (kiểm git 14/12) |
|---|---|---|---|
| K1 | Vá đã viết | 050, 350 đã gộp; 351–358 chưa gộp | 050, 350 có trên `main`. 351–358 chỉ ở `origin/viec/backen-pixel` |
| K2 | CI | Chưa có, việc của pkmax-bit | Vẫn chưa có (không có `.github/`) |
| K3 | Quyền (503, bỏ vai gõ cứng) | 360 chưa gộp | Chỉ ở `origin/viec/backen-pixel` |
| K4 | Ma trận có phiên bản | 366 chưa gộp | Như trên |
| K5 | Nhật ký không xoá | 359 chưa gộp | Như trên |
| K6 | Chặn theo công ty | 361 chưa gộp | Như trên. Cách ly hai hệ sinh thái chưa thử được trên giao diện (vòng 13) |
| K7, K7b | Cửa ghi chuẩn | 367 chưa gộp | Như trên |
| K8 | Luật có phiên bản | 368 chưa gộp | Như trên |
| K9 | Gốc Dự án | 365 chưa gộp | Như trên |
| K10 | Chặn dữ liệu cá nhân | 364 chưa gộp | Như trên. Nhánh pkmax-bit có vá che SĐT riêng (525, 527, 529) |
| K11 | Danh sách có trần 5.000 | 362 chưa gộp | Như trên |
| K12 | Khoá tài khoản hai người | 363 chưa gộp; khoá khẩn một mình là mặc định, chờ anh xác nhận | Như trên |
| K13 | Giao diện lát 1–3 | Viết xong trên máy, chưa gộp | Chưa rõ |
| K14 | Đợt A (trường tự thêm, tệp, checklist, nhãn) | Việc của pkmax-bit | Chưa rõ phần nào đã xong |
| K15 | Lịch làm việc | Đề xuất, chưa duyệt | Chưa xây |
| K16 | (bỏ) | Đã bỏ | — |
| K17, K18 | Hai công ty / tổ và tăng ca | Đề xuất, chưa duyệt | Chưa xây |

**Móng chưa "xong khi"** (`docs/14-mong.md` mục 3): K1–K13 chưa gộp vào `main`, chưa có CI, anh chưa tự thử 4 ca trên bản giả.
PR #26 (351–353) theo tài liệu "đang mở, chờ pkmax-bit xác nhận"; trạng thái trên GitHub hôm nay: chưa rõ.

**Cần kiểm khi gộp Móng.** 369 v2 lấy nền `main` commit `17a3d6b` (28/11) (đầu file `database/369_noi_pr22_nam_ham.sql` ở `origin/viec/backen-pixel`).
Nhánh pkmax-bit sau đó không viết lại 5 hàm chung (tìm `function` trong `database/*.sql`: bản cuối là 264, 269, 110, 072, 071).
Nhưng các vá che SĐT 525–529 và 356 của đội AI cùng đụng thông báo: phải chạy thử chung trước khi gộp. Chưa ai chạy.

---

## 4. Chất lượng

### 4.1 Số test

| Bộ test | Kết quả | Lần chạy | Nguồn |
|---|---|---|---|
| SQL (PGlite) | 248/248 đạt, 0 migration lỗi | 12/12, bản chưa commit | `vong-12/bao-cao-tong-hop.md` mục "Đã sửa sau vòng" |
| Backend | 204/204 | như trên | như trên |
| Frontend | 107/107, build được | như trên | như trên |

- Lần chạy này **không ghi SHA**, vì chạy trên bản chưa commit. Chưa dùng được làm số cho thân PR (`CLAUDE.md` mục 2.4).
- Sau lần chạy đó thư mục có thêm test `140_sinh_viec_chuyen_lead_deal.test.sql` và migration 574, 575. Đã chạy lại chưa: chưa rõ.
- Hiện có 249 file test SQL (243 đã commit, 6 chưa commit).
- Báo cáo này không chạy lại test.

### 4.2 Kết quả thử vai theo vòng

| Vòng | Ngày | Câu hỏi chính | Kết quả | Nguồn |
|---|---|---|---|---|
| 9 | 09/12 | Kế toán sau 560–562 | 15 tình huống: tự làm 9, nhờ Sale 3, chặn 3 | `vong-9-ke-toan/bao-cao-tong-hop.md` dòng 32 |
| 10 | 10/12 | Một dự án, mọi vai | Đi trọn tới thu đủ 116 tr. 7 tình huống xong nhờ PM / vai khác; 9 chặn không ai gỡ | `vong-10/bao-cao-tong-hop.md` |
| 11 | 10/12 | Làm nhầm thì sửa được không | 26: tự sửa 17, nhờ 2, chỉ quản trị 4, bế tắc 3 | `vong-11/bao-cao-tong-hop.md` |
| 12 | 11/12 | Lỗi cũ có lặp không | 45: khỏi 15, khỏi một phần 23, còn lỗi 3, không thử được 4; chặn 2 | `vong-12/bao-cao-tong-hop.md` |
| 13 | 12/12 | Hết hệ thống, 4 ngành | 63: Đạt 17, Đạt một phần 23, Lỗi 8, Không thử được 15; chặn 6 | `vong-13/bao-cao-tong-hop.md` bảng tổng |
| 14 | 13/12 | Thử lại 573 + 574 | 9 mục: Đạt 1, Lỗi 2, Không thử được 6. Câu hỏi chính chưa trả lời được | `vong-14/sale.md`, `xuong.md`, `lap-dat.md` |
| 15 | 14/12 | Thử lại từng mục, viết "đường thao tác" | 38: Đạt 14, Đạt một phần 15, Lỗi 6, Không thử được 3. 87 đường thao tác bấm thật ở `vong-15/DUONG-THAO-TAC.md` | `vong-15/bao-cao-tong-hop.md` |

Vòng 6–8 có báo cáo riêng (`vong-6/`, `vong-7/`, `vong-8/`), không đếm cùng thang, nên không đưa vào bảng.
Vòng 14 đếm từ ba biên bản: S1 Lỗi, S2–S3 Không thử được; X1–X3 Không thử được; L1 Không thử được, L2 Lỗi, L3 Đạt.

**Lỗi cũ của phần mềm cũ đã khỏi hẳn** (vòng 12, `vong-12/bao-cao-tong-hop.md` mục "Trả lời câu hỏi chính"):
- bấm đúp ghi thu ra hai khoản; thu số 0, số âm, chữ;
- nhà cung cấp công ty khác lẫn vào đơn mua;
- thẻ chờ tiếp nhận bị đếm vào "đang lắp"; chuông việc Sản xuất mở sai thẻ;
- thẻ nhảy về cột cũ sau khi tải lại; dời lịch lắp lưu lỗi ngầm, lệch giờ;
- xoá việc có việc con; việc thường lọt vào Phát sinh.

**Chỗ đã chạy đúng đáng ghi:** bàn giao Sản xuất chéo công ty sang Metalla được; xưởng Phúc Đạt không thấy thẻ của Metalla
(vòng 13, mục "Bốn ngành"). Không thấy lộ lương, CCCD cho nhân viên thường (vòng 13 H3, H7, S11).

### 4.3 Lỗi lặp lại qua nhiều vòng

| Lỗi | Lặp ở | Tình trạng |
|---|---|---|
| **L1 người lắp:** thẻ Lắp đặt sinh ra "Chưa giao", đội lắp không thấy | Vòng 10, 11, 12, 13 (lần 4–6), 14 | 573, 574 viết xong, chưa commit. Vòng 14: ô "Người lắp nhận lệnh" trống, Sale bị chặn hẳn (trước 574 còn lập được thẻ). Áp lại 10:14 14/12, vòng 15 đang thử lại |
| **@ nhắc Xưởng / Lắp đặt** trên deal | Vòng 11 (S6), 12 (X11, L7, P5), 13 (S0, S4, K3), 14 (S2) | Chưa sửa |
| **Tệp đính kèm trong Chrome:** phiên thử không chọn được tệp, kẹt cổng ảnh / tệp Excel | Vòng 12 (S0), 13 (L7), 14 (#495 kẹt việc "Báo giá") | Lỗi môi trường thử. Vòng 15 tạm bỏ "Cần tệp" (P0b) |
| Câu chặn Lắp đặt nêu cột "Bàn giao Lắp đặt" không có | Vòng 12 (L3), 14 (L2) | 573 sửa câu, chưa có hiệu lực trên dev |
| Kế toán không tự ghi thu, phải nhờ Sale | Vòng 9, 10, 11 | Chờ anh câu 2.2 phiếu trình |
| Cổng giao hàng tắt sẵn, giao hàng khi khách còn nợ | Vòng 10 (L2), 13 (L3, S5) | Cấu hình dev; luật chờ anh (Q-25.2, phiếu câu 2.1) |
| Sửa tăng hoá đơn đã thu không hỏi lý do | Vòng 12 (K3), 13 (K3) | Chưa sửa |
| Vai thấy nhiều hơn mức cần | Vòng 13 (X11, S14, H1, H7, K10), 14 (Sale xem Phân quyền) | Chờ chốt quyền |

---

## 5. Rủi ro và nợ

| # | Rủi ro / nợ | Vì sao đáng lo | Nguồn |
|---|---|---|---|
| R1 | **573, 574: lần áp đầu không có hiệu lực trên CSDL dev** | Lỗi L1 vẫn chặn việc ở vòng 14. pkmax-bit áp lại lúc 10:14 14/12; vòng 15 lượt 2 đang thử lại. Chưa rõ vì sao lần áp đầu không vào | `vong-14/*.md`; `vong-15/ghi-chu-pm.md` nhật ký |
| R2 | **Dev chưa áp 049, 050, 267, 350** | Không kết luận được về lương, cho nghỉ việc, ẩn danh hoá | `vong-15/HUONG-DAN.md` |
| R3 | **Chưa có CI** | Số test phụ thuộc lần chạy tay; lần 12/12 không có SHA | `CLAUDE.md` mục 1; `docs/14-mong.md` K2 |
| R4 | **Chưa kiểm được cách ly giữa hai hệ sinh thái** | Ba tài khoản ngoài HST Phúc Đạt mất liên kết hồ sơ; 8/8 mục Đối tác không thử được. Cách ly hai công ty trong cùng HST thì đúng (N4) | `vong-13/bao-cao-tong-hop.md` chỗ nặng 2 |
| R5 | **5 hàm trùng với PR #22** (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`, thêm `gop_doi_tac`) | PR sửa thân các hàm này chỉ gộp khi pkmax-bit xác nhận và chạy chung có số pass/fail. Chủ thân hàm: đề xuất, chưa xác nhận | `CLAUDE.md` mục 2.3; `docs/15-chia-vung.md` mục 3.1 |
| R6 | **CSDL thử [CHỜ ANH CHỐT]** | `CLAUDE.md` 2.8 ghi "trong lúc chờ chỉ test trên PGlite và mock". Thực tế thử vai vòng 10–15 chạy trên một CSDL dev riêng của QLCV-2 (trong `.env`), pkmax-bit xác nhận là CSDL dev ngày 30/11 và phụ trách luật quy trình giai đoạn phát triển từ 04/12. Cần anh chốt lại ô này cho khớp | `CLAUDE.md` mục 2.8; các `vong-*/bao-cao-tong-hop.md` |
| R7 | **Phần lớn việc chưa commit hoặc chưa gộp** | 129 commit chưa vào `main` (đã đẩy lên `origin/viec/pkmax-bit`). 8 migration + 18 file sửa chưa commit, chỉ nằm trên một máy. PR càng để lâu càng to, càng khó soát | `git log main..HEAD`; `git status` |
| R8 | Lệch luật Sản xuất | Xây Sản xuất trước khi duyệt v0.3, trái `CLAUDE.md` 2.1. `docs/22` câu Q7 đã hỏi anh, chưa có trả lời | `docs/22-ke-hoach-module-du-an.md` dòng 161 |
| R9 | Dải số 400+ chưa xác nhận, `main` có hai file số 050 | 400+ chạy sau mọi file 3xx: viết lại hàm đội AI cũng sửa thì thắng mà không báo. `050_ds_ban_ghi_nguon_trang.sql` và `050_tach_nhiem_luong.sql` cùng số trên `main` | `docs/15-chia-vung.md` mục 2; `git ls-tree main database/` |
| R10 | Tài liệu luật cũ | `docs/14-mong.md`, `docs/15-chia-vung.md` cập nhật 26/11, không phản ánh 129 commit sau | đầu hai file |
| R11 | CSDL dev nghẽn | `statement timeout`, 503, mở thẻ 10–30 giây ở mọi vòng 10–13. Vòng 15 (14/12, 10:15–10:30): khi 6 phiên chạy cùng lúc, mọi câu mất 15–37 giây. Sau khi giảm tải, các trang Tổng quan dự án (`/api/du-an-erp`, `/api/theo-doi-module/du-an`, `/api/du-an-gop/tien`) và sơ đồ tổ chức vẫn quá giờ sau 9–13 giây. Trên Supabase thật có thể gặp | `vong-12/…` "Môi trường"; `docs/14-mong.md` mục 5.1 (trần 8 giây) |

**Nợ đã ghi từ trước** (`docs/14-mong.md` mục 6): `gop_doi_tac` chưa giữ ánh xạ nguồn (có thể tạo khách trùng);
test hai phiên cho khoá kỳ lương cần Postgres thật; mốc giờ lương dùng `now()`; test 361 chưa phủ hàm DEFINER.

---

## 6. Kế hoạch tiếp theo

Ai làm: **pkmax-bit** · **Đội AI** (phiên Claude, tài khoản `backen-pixel`) · **PM** (phiên điều phối) · **Anh**.
Cột "Cần anh duyệt" theo `CLAUDE.md` mục 2.7–2.8. Ngày là đề xuất.

### Giai đoạn 1 — hai tuần tới (15/12 – 28/12)

| # | Việc | Ai làm | Xong khi | Cần anh duyệt |
|---|---|---|---|---|
| 1.1 | Kiểm 573, 574 sau lần áp lại 14/12 (ô "Người lắp nhận lệnh" có tên, câu chặn nêu cột thật) | PM (vòng 15) | Vòng 15 chạy lại S5, X4, L5 ra Đạt | Không (CSDL dev). Migration mới hỏi pkmax-bit trước khi áp |
| 1.2 | Áp 049, 050, 267, 350 lên dev nếu dev thiếu thật | pkmax-bit | Thử lương ở vòng sau không còn ghi "chưa áp" | Không (CSDL dev) |
| 1.3 | Commit việc đang dở thành từng nhóm nhỏ: tiền (565, 566), Sản xuất (567, 568), CRM (572), Lắp đặt (573, 574), việc (575) | pkmax-bit | `git status` sạch; mỗi commit có test xanh | Không |
| 1.4 | Mở PR từ `viec/pkmax-bit` vào `main`, chia nhiều PR theo nhóm. Thân PR đủ 6 mục (`CLAUDE.md` 2.4), số test + SHA trên đúng commit cuối | pkmax-bit | Mỗi PR có thân đủ mục | Không |
| 1.5 | Soát mỗi PR ở phiên mới, 0 CHẶN; thêm Codex cho PR đụng tiền, quyền, dữ liệu khách; test chéo công ty khi nới quyền | Đội AI, Codex | Biên bản soát ghi commit cuối | Codex không chạy được thì hỏi anh |
| 1.6 | Gộp khi đủ cổng (`CLAUDE.md` 2.6). Người viết PR không tự gộp | PM | PR vào `main` | Không |
| 1.7 | Sửa lỗi nặng vòng 13–15: L1; @ nhắc Xưởng / Lắp đặt; câu chặn L3; chuỗi mua K5–K8; sửa tăng hoá đơn hỏi lý do; Công nợ quá hạn đếm theo đợt | pkmax-bit | Vòng thử sau, các mục này ra Đạt | Không, trừ phần quyền và tiền dưới đây |
| 1.8 | Chốt quyền vai: Thợ xưởng, vai "Nhân viên" 54/72, ai xem Phân quyền | pkmax-bit đề xuất | Có quyết định ghi lại | **Có** (đổi quyền) |
| 1.9 | Gắn lại hồ sơ ba tài khoản ngoài HST Phúc Đạt; chạy lượt riêng D1–D6, H8 | pkmax-bit (tài khoản quản trị HST đó) | Có kết luận cách ly hai HST, Đạt hoặc Lỗi | Không |
| 1.10 | Xong vòng 15, gom báo cáo tổng hợp và "đường thao tác" | PM | Có `vong-15/bao-cao-tong-hop.md` | Không |
| 1.11 | Cập nhật `docs/14-mong.md`, `docs/15-chia-vung.md` theo tình hình 14/12 | Đội AI | Hai file ghi ngày mới, khớp git | Không |

### Giai đoạn 2 — tới lần deploy đầu

| # | Việc | Ai làm | Xong khi | Cần anh duyệt |
|---|---|---|---|---|
| 2.1 | CI (K2): mỗi PR chạy test SQL PGlite + backend + build frontend | pkmax-bit | CI xanh trên `main` | Không |
| 2.2 | Gộp chuỗi Móng 351–369 (PR #26 và sau). Chạy chung với nhánh pkmax-bit, có số pass/fail | Đội AI viết, pkmax-bit xác nhận | K1–K13 trên `main`, đúng cổng `CLAUDE.md` 2.3 | Không, trừ cổng Codex |
| 2.3 | Móng "xong khi" mục 3: anh tự thử 4 ca trên bản giả (xoá nhật ký bị từ chối, nhân viên thường bị chặn, Lưu hai lần ra một bản ghi, công ty A không thấy công ty B) | PM chuẩn bị, anh thử | PM và pkmax-bit cùng ký | **Có** |
| 2.4 | Viết đặc tả Sản xuất v0.3 theo `docs/adr/0003-san-xuat.md`, giải chỗ lệch mục 9, đối chiếu phần đã xây | Đội AI | Có file v0.3 trong repo | **Có** (duyệt v0.3) |
| 2.5 | Kiểm kỹ thuật trên Postgres thật (`docs/14-mong.md` mục 5.1): ghi đồng thời hai phiên, PostgREST thật, `statement_timeout` khi tính kỳ lương, phát hành luật đồng thời | Đội AI | Có số đo, ghi vào kịch bản kiểm | Cần CSDL thử (việc 7.1). Nâng trần `statement_timeout`: **có** |
| 2.6 | Diễn tập chuyển dữ liệu từ phần mềm cũ: 2 vòng, đối soát 100%. Chỉ đọc bản sao CSDL cũ, chạy vào CSDL thử, không xoá | Đội AI + pkmax-bit | Hai biên bản đối soát 100% | **Có** (mặc định 25/11; phạm vi nhập 11.001 khách, ADR-0002 câu 9.9) |
| 2.7 | Đóng lỗ dữ liệu khách trước chạy thật: phiếu trình câu 1.2 (xưởng công ty khác thấy gì) | pkmax-bit | Test chéo công ty xanh | **Có** (câu 1.2) |
| 2.8 | Trình anh các bước chạy trên CSDL thật (`docs/14-mong.md` mục 5.2): 351/356 chuyển nhật ký, 359 tắt xoá nhật ký 30 ngày, 361 khoá ngoại, 354/355 biến môi trường Render, 050/350 tính lại kỳ lương, 369 sau #22 | PM soạn phiếu | Anh duyệt từng mục | **Có** |
| 2.9 | Lần deploy đầu | PM chuẩn bị | Anh duyệt bằng quyết định riêng | **Có** |

### Giai đoạn 3 — sau deploy

| # | Việc | Ai làm | Xong khi | Cần anh duyệt |
|---|---|---|---|---|
| 3.1 | Chuyển dữ liệu thật từng lần | Đội AI + pkmax-bit | Mỗi lần có đối soát 100% | **Có**, từng lần |
| 3.2 | Phần mềm cũ chỉ đọc ít nhất 12 tháng | Anh, pkmax-bit | Có ngày bắt đầu chỉ đọc | **Có** |
| 3.3 | Xây Sản xuất theo v0.3 đã duyệt (K15 lịch làm việc, K17, K18 nếu được duyệt) | Theo phân vùng anh chốt | Đúng thứ tự `docs/adr/0003-san-xuat.md` mục 12 | Có (đặc tả) |
| 3.4 | Đặc tả còn chờ: Kế toán, Thu mua – Kho, Chấm công, Lắp đặt – Vận chuyển (phiếu trình nhóm 5) | Đội AI | Anh duyệt từng đặc tả trước khi viết mã đợt 1 | **Có** |
| 3.5 | Trả nợ: `gop_doi_tac` giữ ánh xạ nguồn; test hai phiên khoá kỳ lương; test 361 phủ hàm DEFINER | Đội AI | Test mới xanh trên CI | Không |
| 3.6 | Theo dõi tốc độ trên Supabase thật (dev từng 10–30 giây mỗi thẻ) | pkmax-bit | Mở thẻ dưới 2 giây ở công ty đông nhất (đề xuất) | Không |

---

## 7. Việc cần anh Hùng quyết

### 7.1 Các ô [CHỜ ANH CHỐT] trong `CLAUDE.md`

| Câu | Đang dùng trong lúc chờ | Nguồn |
|---|---|---|
| CSDL thử của QLCV-2: dùng chung với repo cũ hay riêng | Chỉ PGlite và mock (thực tế thử vai chạy trên một CSDL dev, xem R6) | `CLAUDE.md` 2.8; `docs/15-chia-vung.md` mục 6 |
| Chia màn giữa đội AI và pkmax-bit | Chưa có | `CLAUDE.md` 2.9; `docs/15-chia-vung.md` mục 1 |
| Người duyệt giao diện QLCV-2 | Chưa có. Nhiều đặc tả giao diện đang chờ vì câu này (`docs/26`, `29`, `30`, `32`, `33`) | như trên |
| Vai MinDuc ở repo này | Chưa có | như trên |

### 7.2 Câu khác đang chờ anh

| Câu | Mặc định đang dùng | Nguồn |
|---|---|---|
| Xác nhận hướng phần Sản xuất đã xây (260–282) | Chưa có | `docs/22-ke-hoach-module-du-an.md` Q7 |
| Duyệt Sản xuất v0.3 (chưa có bản) | Không xây thêm | `docs/25-con-thieu-crm-sx-ld-ai.md` Q-25.5; phiếu trình 5.4 |
| Dải số migration 400+ cho pkmax-bit | Đang dùng 400–575 | `docs/15-chia-vung.md` mục 2 |
| Cổng giao hàng có xét tiền không (`docs/13` ghi không, 262 chặn) | Mã đang chặn | `docs/24-bai-hoc-hanh-trinh-khach-qlcv1.md` dòng 105; Q-25.2; phiếu 2.1 |
| Hạn gốc: tên cột, chụp lúc nào, ai gia hạn | Chưa có | Q-25.1; phiếu 6.1 |
| AI có được đọc số tiền không | Chưa có | Q-25.3; phiếu 7.1 |
| Luật KPI tủ bếp | Chưa có | Q-25.4; phiếu 6.4 |
| K12: quản trị HST khoá khẩn một mình | Mặc định, chờ anh xác nhận | `docs/14-mong.md` mục 2 |
| Phiếu trình 04/12: 35 dòng câu hỏi, 7 câu nên trả lời trước (1.2, 2.1, 2.2, 2.3, 3.1, 1.1, 6.1) | Bảng trả lời còn trống | `docs/nghien-cuu/phieu-trinh-anh-hung.md` |
| Ô [CHỜ ANH CHỐT] trong các đặc tả: quyền giữa công ty (19 ô), Kế toán v2 (12), chi phí bên chịu (10), hợp đồng – báo giá (7), thu mua – kho (6), giao nhận – lắp – bảo hành (4) | Theo từng file | `docs/modules/*.md` (đếm bằng `grep -c "CHỜ ANH CHỐT"`) |

**Nhắc lại luật duyệt.** Lời duyệt phải là lời anh nói trực tiếp cho đúng việc đó. Tin chuyển qua phiên khác, bình luận PR hay tài liệu
không phải lời duyệt (`CLAUDE.md` mục 2.7). Duyệt hướng không phải duyệt chạy thật: migration trên CSDL thật, đổi biến môi trường,
gửi tin khách vẫn trình riêng (`CLAUDE.md` mục 2.8).
