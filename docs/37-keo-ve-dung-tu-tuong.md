# 37 — Kéo mã về đúng bảy tư tưởng: bảng việc

Lập 16/12/2026 (pkmax-bit giao trong ngày). **Trạng thái: [đề xuất]**, chưa ai duyệt.
Nguồn: bản "Đồng bộ từ main2 sang QLCV-2" ngày 20/11 (18 chỗ ngược NG-01…NG-18). Luật nền nay ở `docs/13-bay-tu-tuong-cot-loi.md`.
**Đối chiếu lần 2 (16/12, chiều):** trên `main` `d22ec1b` (đã có chuỗi Móng 579–597) cộng việc chưa commit 598–606 của nhánh `viec/pkmax-bit`.
Lần này đối chiếu bằng tìm trong mã, chưa đọc kỹ từng hàm. Số migration ghi dưới đây là số trên `main` mới.

Cột "Hôm nay": **Xong** · **Một phần** · **Còn nguyên**. Thứ tự lô theo tứ hợp: pháp → tình → lý → lệ (`CLAUDE.md` 2.7).

**Tóm tắt 18 chỗ ngược:** 4 xong (NG-02, NG-07, NG-11 trong mã, NG-16 phần luật) · 12 một phần · 2 còn nguyên (NG-03, NG-05).
Thêm: nền bảng luật + `tu_hop` (TT5, TT6) đã có; sửa tài liệu lệch (3.6) chưa làm. Xem mục 1–3.

## 0. Việc đã quyết

| # | Việc | Kết quả | Ai quyết |
|---|---|---|---|
| Q-A | Số phận chuỗi Móng 351–369 | **Đã xong (đội AI, 16/12 10:22):** PR #26 gộp vào `main`, Móng đổi số thành **579–597** (số cũ + 228), gộp thân `gui_thong_bao` (529), `dat_nguoi_ban_ghi` (545). pkmax-bit cũng chốt "tách, viết lại" cùng ngày, nay không cần làm thêm | đội AI; pkmax-bit |
| Q-B | Số migration chưa commit trùng với `main` | **Đã đổi (16/12):** 9 file trục chính dự án, kế toán theo chặng 579–587 → **598–606** (số cũ + 19), cả file lui, test, chú thích trong mã, docs/36. Hai bên không cùng viết lại hàm nào. CSDL dev đã áp các file này dưới tên cũ (579_chang_truc_chinh …): không áp lại | pkmax-bit |
| Q-C | Ai viết lô nào | Chưa chốt. Lô chạm `chuyen_lead_noi_bo`, `tao_the_khach` thuộc 5 hàm trùng (`CLAUDE.md` 2.3) | pkmax-bit |

## 1. Lô 1 — Hợp pháp (dữ liệu khách, NĐ 13/2023)

PR đụng dữ liệu khách: thêm Codex 0 CHẶN; nới hay đưa dữ liệu ra ngoài công ty thì phải có test chéo công ty (`CLAUDE.md` 2.5).

| # | Mã | Hôm nay | Đã có trên `main` | Còn sai (nguồn) | Làm gì tiếp | Trình anh? |
|---|---|---|---|---|---|---|
| 1.1 | NG-14 | **Xong (nhánh `lo1/hop-phap`, chưa PR)** | 583 + commit `13be954`: 6 công cụ đọc nhiều công ty chỉ giữ dòng của công ty bật AI mà người hỏi đọc được công tắc; tên khách trả về viết tắt; `che()` che email. Test backend 294/294 | Tên khách lọt trong tiêu đề thẻ, chữ tự do vẫn chưa che (shortcut ghi trong mã) | Mở PR (soát phiên mới + Codex: dữ liệu khách) | Không |
| 1.2 | NG-08 | **Ngoại lệ (pkmax-bit 16/12): giữ như cũ** | 525 che SĐT khi chưa gắn khách | Thẻ Sản xuất vẫn ghi "Khách: <tên đầy đủ> — Địa chỉ lắp" (`tao_the_san_xuat` 490, `tao_sx_con` 520, `doi_ban_giao_sx` 568) để xưởng nhận ra đơn | Vượt luật đã chốt `docs/13` T3 luật 6 (A30, anh duyệt) → **trình anh Hùng xác nhận ngoại lệ** (`CLAUDE.md` 2.7) | Có |
| 1.3 | NG-09 | **Đóng (chấp nhận)** | 584: người không còn quyền xem thẻ nhận bản chỉ mã; thông báo theo vai trò chỉ mang mã | Người còn quyền xem nhận tiêu đề thẻ: họ đọc được thẻ đó nên không lộ thêm. Nợ: thông báo đã lưu giữ tiêu đề cả khi người nhận mất quyền sau này | — [PM 16/12, tứ hợp: lý] | Không |
| 1.4 | NG-18 | **Đóng (chấp nhận)** | 584 áp cho thông báo realtime như 1.3. Chat (`phat_hoi_thoai`, 018) gửi kênh riêng `nv:<id>` chỉ cho thành viên hiện tại của hội thoại, tính lúc gửi | Người nhận là người đọc được tin đó qua API | — [PM 16/12, tứ hợp: lý] | Không |
| 1.5 | NG-13 | **Xong (nhánh `lo1/hop-phap`, chưa PR)** | 591: khoá tài khoản hai người. 621 (commit `8cdee4f`): ẩn danh khách = quản trị HST đề nghị → quản trị HST **khác** duyệt; còn thẻ đang mở hoặc còn nợ hoá đơn thì chặn; căn cứ không chứa tên / SĐT / email / CCCD. `an_danh_khach` (587) giữ nguyên thân, trigger trên `doi_tac` chặn ẩn danh không qua duyệt. Route: `POST /api/hop-thu/khach/:id/an-danh` tạo đề nghị; `GET /khach/an-danh/de-nghi`, `POST /khach/an-danh/:id/duyet`, `/huy` | Chưa có giao diện (trước đây cũng chưa có). Ẩn danh nhân viên (`an_danh_hoa`) vẫn một người: luật chỉ bắt hai người với khách. Shortcut: căn cứ chỉ so tên của chính khách đó lúc đề nghị (bản chép kiểm lại lúc duyệt) | Mở PR (soát phiên mới + Codex) | Chạy ẩn danh thật: có |
| 1.6 | NG-06 | **Xong (nhánh `lo1/hop-phap`, chưa PR)** | 580: kiểm công ty đích của kết nối. 620 (commit `0639000`, pkmax-bit chốt 16/12): chuyển lead từ Marketing chung không chép ghi chú khách; vẫn chép tên, SĐT, email, địa chỉ để Sale liên hệ; mô tả thẻ lead vẫn sang | — | Mở PR; sửa thân 1 trong 5 hàm chung (`CLAUDE.md` 2.3): pkmax-bit là chủ thân, đã chạy đủ test | Cặp công ty mới: có |
| 1.7 | NG-11 | **Xong (mã)** | 587: bỏ xoá nhật ký 30 ngày; chặn sửa, xoá, làm rỗng 6 bảng nhật ký | — | Tắt việc xoá trên CSDL thật | **Có** (587 dòng 20) |

## 2. Lô 2 — Hợp tình (giữ lời với khách và người làm)

| # | Mã | Hôm nay | Đã có trên `main` | Còn sai (nguồn) | Làm gì tiếp | Trình anh? |
|---|---|---|---|---|---|---|
| 2.1 | NG-04 | Một phần | Gia hạn kèm lý do + bên gây trễ (415, 600, lịch sử 445); hàm chốt "ghi một lần" dùng chung (596) | Chưa có hạn gốc; người có quyền sửa thẻ vẫn ghi đè `han_chot` (`database/549_doi_phu_trach_can_quan_ly.sql:44`) | Thêm hạn gốc ghi một lần (dùng chốt của 596); `han_chot` chỉ đổi qua gia hạn; "giữ lời" đo bằng hạn gốc | Không |
| 2.2 | NG-05 | Còn nguyên | — | Lead từ kênh vẫn đưa thẻ Marketing vào cột "thắng" (`database/597_noi_pr22_nam_ham.sql:168`) | Đổi thành "đã bàn giao", không tính thắng | Không |
| 2.3 | NG-01 | Một phần | 580, 597: lead từ kênh không ghép khách theo SĐT, có cờ `trung_voi_doi_tac_id`; hộp thư hiện cờ (586) | Hai đường đổi công ty vẫn tự gắn khách trùng SĐT: `chuyen_cong_ty_the` (549), `doi_cong_ty_crm` (578) | Áp cách của 580 cho hai đường này | Không |
| 2.4 | NG-10 | Một phần | 585: cấm tự duyệt đơn nghỉ; 591: cấm tự duyệt khoá tài khoản | `duyet_luong` (585) và `duyet_de_nghi_doi_han` (600) không kiểm người duyệt ≠ người gửi | Cấm tự duyệt; ngoại lệ ghi lý do tứ hợp. Test: tự duyệt → 403 | Không |
| 2.5 | NG-03 | Còn nguyên | 595: mở chốt đi qua cửa ghi chuẩn (chống ghi trùng, ghi đè) | `mo_chot_ky_luong` (595) vẫn đưa kỳ về nháp rồi sửa tại chỗ | Phiếu điều chỉnh có bút đảo ở kỳ sau; hoặc hai người + lý do | Có (luật lương) |

## 3. Lô 3 — Hợp lý (khung luật, sổ)

| # | Mã | Hôm nay | Đã có trên `main` | Còn sai (nguồn) | Làm gì tiếp | Trình anh? |
|---|---|---|---|---|---|---|
| 3.1 | TT5, TT6 | **Xong (nền)** | 596: bảng luật có phiên bản, ngày hiệu lực, thiếu luật thì chặn; cột `tu_hop` có kiểm dạng | Chưa miền nào đọc luật từ bảng này | Chuyển con số đầu tiên vào bảng luật (vd. chiết khấu 5%, `docs/13` TT5) | Phát hành luật nhạy: có |
| 3.2 | NG-02 | **Xong** | 594, 595: ma trận quyền có phiên bản, lý do khi đổi, giữ bản cũ | — | — | Danh sách "chỉ chủ phát hành": có |
| 3.3 | NG-15 | Một phần | 590: `ds_ban_ghi`, hộp thư có trần + cờ; 6 route báo "đã cắt" | Còn 20 chỗ `.limit()` trong `backend/src/routes` chưa báo cắt | Thêm cờ cho các route còn lại | Không |
| 3.4 | NG-17 | Một phần | 560: sổ thu chỉ ghi thêm + bút đảo | Giá trị thẻ là số sửa được (`database/549_doi_phu_trach_can_quan_ly.sql:64`); `xoa_phat_sinh` xoá cứng | Nguồn tiền là sổ; phát sinh huỷ có lý do thay xoá | Không |
| 3.5 | NG-12 | Một phần | 480: không còn đường xoá cứng thẻ; 589, 593: khoá ngoại mới ghép công ty, không cascade | ~25 khoá ngoại cũ vẫn `on delete cascade` (vd. `database/015_ban_ghi_module.sql:83`); `docs/10-khung-module-dot-a.md:41` ghi sai | Đổi sang chặn xoá; sửa docs/10 | Không |
| 3.6 | Tài liệu | Còn nguyên | — | `docs/09-de-xuat-he-thong-erp.md:91` đo giữ hẹn bằng `han_chot`; `:104` đề xuất nhập hết 11.001 khách (NG-16); `docs/07-ke-hoach-ai.md` mục 3.6 AI tự chọn nhánh | Sửa ba chỗ cho khớp `docs/13` | Không |

## 4. Lô 4 — Hợp lệ (phần mới, cần đặc tả trước)

| # | Việc | Hôm nay | Làm gì | Xong khi | Trình anh? |
|---|---|---|---|---|---|
| 4.1 | Gốc dự án (TT3) | Có chỗ cắm `goc_id`, `nguon_id`, một deal tối đa một gốc (593); chưa có hàm mở gốc | Nối với trục chính `docs/36`: nút "Xác nhận phiếu thu cọc" (604) là **điểm cọc** → một hàm mở gốc + chụp hạn gốc (2.1) cùng giao dịch | Test: mở gốc hai lần → lỗi; thẻ SX, lắp trỏ về gốc | **Có**: đặc tả 6 mục |
| 4.2 | Đặc tả trục chính | `docs/36` là danh sách việc, đã có mã (598–606) nhưng chưa có đặc tả duyệt | Viết `docs/modules/du-an-truc-chinh.md` 6 mục, gồm điều kiện qua chặng (A2) | Anh Hùng duyệt | **Có** |
| 4.3 | Hàng đợi đề xuất AI (TT7) | Chưa có | Bảng `ai_de_xuat` (`docs/07-ke-hoach-ai.md:71`); người chốt qua đúng hàm nghiệp vụ | Tắt AI việc vẫn chạy | Có: đặc tả |

## 5. Đã xong, không cần làm

| Mã | Vì sao xong | Nguồn |
|---|---|---|
| NG-02 | Ma trận quyền có phiên bản, lý do | `database/594_ma_tran_co_phien_ban.sql` |
| NG-07 | Không có AI tự trả lời khách; chỉ có mẫu trả lời tin đầu cố định | `database/043_lead_du_ten_sdt.sql:315` |
| NG-11 (mã) | Bỏ xoá nhật ký 30 ngày, chặn sửa xoá nhật ký. Tắt trên CSDL thật: trình anh | `database/587_nhat_ky_khong_xoa.sql` |
| NG-16 (luật) | ADR đã chốt chỉ nhập khách còn đơn / lead mở + 24 tháng, anh duyệt từng lần; chưa có script nhập. Còn sửa docs/09 (3.6) | `docs/adr/0002-xuong-main1-tu-tuong-main2.md:202` |

## 6. Bảy câu hỏi cũ (Q1–Q7 bản 20/11) — trạng thái

| Câu | Hỏi | Hôm nay |
|---|---|---|
| Q1 | Tiền để đâu | Đã trả lời bằng mã: sổ thu `khoan_thu` chỉ ghi thêm, bút đảo (560). Còn giá trị thẻ, phát sinh (3.4) |
| Q2 | Gốc dự án hay thẻ nối thẻ | Có chỗ cắm gốc (593). Cách mở gốc chưa chốt (4.1) |
| Q3 | Hạn gốc, tên cột | Cách gia hạn đã duyệt 21/11 (PM tự gia hạn, `docs/13` TT4). Tên cột chưa chốt (2.1) |
| Q4 | Ma trận có phiên bản; bỏ tự duyệt | Ma trận xong (594). Tự duyệt còn ở lương, đổi hạn (2.4) |
| Q5 | Phiếu điều chỉnh lương | Chưa chốt (2.5) |
| Q6 | Webhook "đã bàn giao"; chuyển lead chỉ chép cột cho phép | Chưa chốt (2.2, 1.6) |
| Q7 | Nhận bản vá đội AI | Đã gộp vào `main` 16/12 (579–597) |

## 7. Tra số Móng cũ → mới

Chuỗi Móng viết với số 351–369, gộp vào `main` với số **579–597** (số mới = số cũ + 228). Tài liệu cũ, bình luận PR #26 và sổ đội AI còn dùng số cũ.

| Cũ | Mới | Vá gì | Việc ở bảng này |
|---|---|---|---|
| 351 | 579 | Hồ sơ người kiêm nhiệm hai công ty; nhật ký thông tin cá nhân tách riêng | — |
| 352 | 580 | Lead từ kênh không ghép khách theo SĐT; công ty đích của kết nối; không đổi khách của thẻ đã kết thúc | 1.6, 2.3 |
| 353 | 581 | Chuyển hẳn công ty trong một giao dịch; công lương theo từng đoạn vị trí | — |
| 354 | 582 | Chặn đổi email đăng nhập (lỗ chiếm tài khoản) | — |
| 355 | 583 | Sổ AI chỉ khoá service ghi; công tắc, hạn mức AI | 1.1 |
| 356 | 584 | Nhật ký thẻ không chép tiêu đề; thông báo chỉ mã khi mất quyền; ẩn danh khách | 1.3, 1.4 |
| 357 | 585 | Đơn nghỉ song song, cấm tự duyệt đơn nghỉ; yêu cầu duyệt của thẻ kết thúc tự huỷ | 2.4 |
| 358 | 586 | Hộp thư hiện cờ "trùng SĐT", "đã ẩn danh" | 2.3 |
| 359 | 587 | Nhật ký không sửa, xoá; bỏ xoá 30 ngày | 1.7 |
| 360 | 588 | Bỏ vai `quan_tri` gõ cứng; lỗi đọc quyền ra 503 | — |
| 361 | 589 | Chặn theo công ty: khoá ngoại ghép, test quét mọi bảng | 3.5 |
| 362 | 590 | Danh sách có trần + cờ "đã cắt" | 3.3 |
| 363 | 591 | Khoá tài khoản hai người | 1.5, 2.4 |
| 364 | 592 | Danh mục cột cá nhân; chặn SĐT, email, CCCD ở ô gõ tự do | — |
| 365 | 593 | Chỗ cắm gốc dự án | 4.1 |
| 366 | 594 | Ma trận quyền có phiên bản | 3.2 |
| 367 | 595 | Cửa ghi chuẩn: chống ghi trùng, ghi đè | 2.5, 3.2 |
| 368 | 596 | Bảng luật có phiên bản; cột ghi một lần; `tu_hop` | 3.1, 2.1 |
| 369 | 597 | Nối 5 hàm với PR #22 | 1.6, 2.2 |
