# 14 — Móng QLCV-2

Móng là khung chung mà mọi phần của QLCV-2 dùng: đăng nhập, công ty, quyền, nhật ký, cửa ghi, kiểm tự động.
Phòng (đối tượng và luồng theo phần mềm cũ) đặt trên Móng. Nội quy (luật của main2) treo lên Phòng.
Vì sao làm theo thứ tự này: xem `docs/adr/0001-nen-xay-qlcv2.md` và `docs/adr/0002-xuong-main1-tu-tuong-main2.md` (Móng → Phòng → Nội quy).

Cập nhật: 16/12/2026 (trạng thái sau PR #26, #30–#33 và đo lại T-451). QLCV-2 **chưa chạy thật**.
Nguồn: `docs/adr/0002-xuong-main1-tu-tuong-main2.md` mục 5.1 (sổ đội gọi là ADR-QLCV2-02); `docs/adr/0003-san-xuat.md` mục 12
cho K15, K17, K18 (sổ đội gọi là ADR-QLCV2-03).

**Trạng thái quyết định:**
- Hướng Móng → Phòng → Nội quy: **đã duyệt** (anh Hùng 20/11).
- Danh sách K1–K14: đội AI đề xuất. Anh cho đội AI viết (20/11). **Đang làm.**
- K15, K17, K18: **đề xuất, chưa duyệt.** Không xây trước khi anh duyệt đặc tả Sản xuất (anh 23/11). K16: **đã bỏ**.
- Tên bảng, hàm, cột dưới đây khớp backend Móng K1–K12 **đã gộp** vào `main` (migration 579–604).

## 1. Các phần của Móng

| K | Tên | Mục đích | Migration | Tình trạng |
|---|---|---|---|---|
| K1 | Vá đã viết | Gộp các bản vá bảo mật, dữ liệu cá nhân, lương viết trước Móng | 050, 350 (sửa 050); 579–586 | **Đã gộp:** 050, 350 (PR #27); 579–597 qua PR #26 |
| K2 | Kiểm tự động (CI) | Mỗi PR chạy test SQL (PGlite) và test backend | — | Chưa có CI (việc của pkmax-bit); dùng lối thoát ghi số pass/fail + SHA ở mục 3 |
| K3 | Quyền | Lỗi đọc quyền trả 503; kiểm quyền `/cau-hinh`; bỏ vai gõ cứng | 588 | **Đã gộp** (PR #26) |
| K4 | Ma trận có phiên bản | Đổi ma trận quyền thì tạo phiên bản mới, giữ dòng cũ, kèm lý do | 594 | **Đã gộp** (PR #26) |
| K5 | Nhật ký không xoá | Chặn sửa, xoá, làm rỗng nhật ký; bỏ việc xoá nhật ký sau 30 ngày | 587 | **Đã gộp** (PR #26) |
| K6 | Chặn theo công ty | Người công ty A không đọc, không ghi được dữ liệu công ty B | 589 | **Đã gộp** (PR #26) |
| K7 | Cửa ghi chuẩn | Chống ghi trùng (`request_id`), chống ghi đè (`version`); áp cho 4 hàm lương | 595 | **Đã gộp** (PR #26) |
| K7b | Cửa ghi chuẩn (ma trận) | Như K7, cho 4 hàm ma trận quyền và quyền riêng | 595 | **Đã gộp** (PR #26) |
| K8 | Bảng luật có phiên bản | Luật có phiên bản và ngày hiệu lực; thiếu luật thì chặn; cột ghi một lần; cột tứ hợp | 596 | **Đã gộp** (PR #26) |
| K9 | Chỗ cắm gốc Dự án | `nguon_id`, `goc_id` trên `ban_ghi`; một deal có tối đa một gốc | 593 | **Đã gộp** (PR #26) |
| K10 | Chặn dữ liệu cá nhân | Danh mục cột cá nhân; chặn SĐT, email, CCCD ở ô gõ tự do | 592 | **Đã gộp** (PR #26) |
| K11 | Danh sách có trần | Trần 5.000 dòng và cờ "đã cắt"; không cắt âm thầm | 590 | **Đã gộp** (PR #26) |
| K12 | Khoá tài khoản hai người | Một người đề nghị khoá, người khác duyệt | 591 | **Đã gộp** (PR #26) |
| K13 | Giao diện | Giao diện lát 1–3 khớp các thay đổi của Móng | — | Lát 1 trong PR này; lát 2 (K6 hộp thư, K11 `da_cat`/CSV, K12 màn đề nghị/duyệt khoá) sau |
| K14 | Đợt A | Trường tự thêm, tệp, checklist, nhãn (`docs/10-khung-module-dot-a.md`) | — | Việc của pkmax-bit; không thuộc "xong khi" |
| K15 | Lịch làm việc | Lịch theo công ty: ngày làm, buổi, thứ Bảy, lễ, ngày hoán đổi; hàm cộng/trừ buổi làm việc | — | Đề xuất chưa duyệt; làm đầu miền Sản xuất |
| K16 | (bỏ) | "Mẫu có phiên bản" dùng chung | — | Đã bỏ: chép công đoạn vào việc + nhật ký K5 là đủ |
| K17 hẹp | Bản ghi hai công ty | Một bản ghi có công ty mua và công ty bán; chặn theo công ty cho cả hai bên | — | Đề xuất chưa duyệt; cần pkmax-bit nhận |
| K18 hẹp | Tổ và tăng ca | Tổ + thành viên có ngày vào/ra; sổ tăng ca; trần luật trong K8; chặn vượt trần | — | Đề xuất chưa duyệt; cần pkmax-bit nhận |

Sửa CHẶN sau soát K1, K3–K12 (đã gộp): PR #30 (598, 599), #31 (602), #32 (603), #33 (604).

## 2. Luật của từng phần

**Chung**
- Mã mới viết theo chuẩn Móng. Mã cũ sửa khi đụng tới. Ba loại phải sửa ngay: (1) phần tự áp cho mọi bảng
  (nhật ký không xoá, chặn theo công ty); (2) hàm ghi lương và hàm đổi ma trận quyền; (3) danh sách đang cắt âm thầm.
- Mã cũ chưa theo chuẩn ghi ở `docs/no-chuan-danh-sach.md` và `docs/no-chuan-cua-ghi.md` (có trong repo khi PR Móng gộp).
- Khi Móng chưa "xong khi", đội AI không mở migration cho miền nghiệp vụ mới. Ngoại lệ: vá hợp pháp, vá bảo mật. Đặc tả trên giấy vẫn viết được.
- Mỗi PR Móng ghi "Bước 1 — Móng — Kx" và có test đỏ trên mã trước, xanh sau khi sửa.

**Từng phần**
- **K3:** lỗi đọc quyền trả 503, không trả 500. Giao diện báo "thử lại", không đăng xuất.
  Mã mới không so chuỗi `'quan_tri'`; dùng cột `vai_tro.toan_quyen`.
- **K4:** lưu ma trận, vai trò, quyền riêng bắt buộc có `ly_do` (thiếu thì 400).
- **K5:** nhật ký không sửa, không xoá. Xoá dòng cha có khoá ngoại tới nhật ký sẽ lỗi.
  `nhat_ky.cong_ty_id` không đặt NOT NULL; trigger buộc có công ty khi bảng nguồn có công ty
  (nhật ký cấp hệ sinh thái và đăng nhập sai không có công ty). PM duyệt lệch ADR theo tứ hợp.
- **K6:** **không bật FORCE RLS.** Lý do: FORCE áp RLS lên chủ bảng, làm hỏng các hàm SECURITY DEFINER do `postgres` sở hữu.
  Bù bằng: test quét mọi bảng (2 tầng × 2 vai, có đối chứng dương), khoá ngoại ghép `(…, cong_ty_id, he_sinh_thai_id)`,
  hộp thư realtime nghe kênh theo công ty (`hop_thu:<công ty>`). PM duyệt có điều kiện: lý do phải đúng như trên.
  Bảng mới phải có cột công ty và khoá ghép, hoặc vào danh sách ngoại lệ của test kèm lý do.
- **K7, K7b:** cửa ghi nhận `request_id` và `version`. Thiếu thì 400. Lệch phiên bản thì 409. Lỗi trả dạng `{loi, ma}`.
- **K8:** luật "nhạy" chỉ chủ (anh hoặc người anh uỷ quyền) phát hành, và người phát hành phải khác người đề nghị;
  luật thường quản trị công ty tự đổi.
  Danh sách nhạy: tiền, thuế, lương–bảo hiểm, quyền, KPI — **mặc định**. Anh trả lời "Theo mặc định" (20/11) cho 8 câu bước 2,
  trong đó có câu này; anh vẫn đổi được. Phát hành luật thật hoặc chạy file seed đề xuất luật: trình anh.
- **K9:** một deal có tối đa một gốc. Đang chạy theo mặc định vì pkmax-bit chưa trả lời câu "gốc Dự án"
  (câu 9.7 ở `docs/adr/0002-xuong-main1-tu-tuong-main2.md`).
- **K10:** không ghi SĐT, email, CCCD vào ô gõ tự do. Thông báo theo vai trò chỉ mang mã thẻ, không mang tên hay SĐT khách.
- **K11:** SQL trả tối đa 5.001 dòng; route cắt ở 5.000 và báo bằng header `X-Da-Cat` / trường `da_cat`.
  Giao diện phải báo "chưa đầy đủ" (cả tổng và CSV). Xuất CSV phải xử lý 503.
- **K12:** quản trị hệ sinh thái được khoá khẩn một mình, nhưng không khoá được quản trị hệ sinh thái khác.
  Mở khoá vẫn cần hai người. PM duyệt; **mặc định, chờ anh xác nhận**.
- **K14:** nhận Đợt A vào Móng, trừ hai chỗ: không "xoá thẻ thì xoá theo"; tiền không lấy `ban_ghi_nhay_cam` làm nguồn.
- **K17 (nếu pkmax-bit không nhận):** dùng một bản ghi ở công ty mua + cửa riêng cho xưởng chỉ đọc, ghi cột được phép.
  Không làm hai bản ghi nối nhau.
- **K18 (nếu pkmax-bit chưa nhận):** Phòng Sản xuất giữ danh sách tổ–người, chạy mức thường, **tắt tăng ca**.
  Không đưa vào Móng: công có mặt, định mức, khâu nghẽn, hàm xếp lịch (thuộc Phòng Sản xuất).

## 3. Móng "xong khi"

1. K1–K13 đã gộp vào `main`. Mỗi mục có test đỏ trước, xanh sau, ghi trong thân PR.
   **Tiến độ (16/12):** K1, K3–K12 đã gộp; K2 chưa có CI; **thiếu K13 lát 2** (K6 hộp thư, K11 `da_cat`/CSV, K12 màn đề nghị/duyệt khoá); K13 lát 1 nằm trong PR này.
2. Các lỗ đã đo về vai gõ cứng, ma trận ghi đè, nhật ký xoá được, chặn công ty chuyển thành "đã vá".
   **Tiến độ (16/12), đo lại T-451 trên `014c1f19`:**
   - **T3-02 (vai gõ cứng, lỗi đọc quyền): ĐÃ VÁ.** `loiSupabase.js:41-48` (lỗi kết nối → 503), `:65-70` `traLoiQuyen` (42501 → 403, lỗi khác → 503);
     `ketNoi.js:81-86` `/cau-hinh` đòi `cong_ty_id` + `quan_ly_ket_noi`; `auth.js:164-166`, `nhanVien.js:144` đọc quyền lỗi → 503;
     `588_quyen_503_cau_hinh.sql:8-31` bỏ so chuỗi `'quan_tri'`. Test `quyen503CauHinh.test.js` 5/5 (env giả, db mock); `588_quyen_toan_quyen_theo_cot.test.sql` đạt.
     Còn lẻ: `nhatKy.js:95-96` dùng `traLoi` nên lỗi lạ (vd XX000) khi đọc quyền `nhat_ky.xem` ra 500 thay vì 503 (vẫn đóng cửa, không lộ dữ liệu);
     giao diện `main` (`lib/auth.jsx:33-39`) không đăng xuất khi 503 nhưng chưa báo "thử lại" (K13 lát 1). Đề xuất: đổi `nhatKy.js:96` sang `traLoiQuyen` khi đụng file.
   - **T3-03 (ma trận ghi đè): ĐÃ VÁ.** `594_ma_tran_co_phien_ban.sql:15-24` bảng `ma_tran_phien_ban` (phiên bản theo HST, `ly_do` ≥ 5 ký tự, ảnh chụp vai trò + quyền + quyền riêng);
     `:26-35` trigger chặn sửa/xoá/truncate; `:58-70` thiếu lý do → 22023, hoàn tác; `:501-507` chụp phiên bản 1. `595_cua_ghi_chuan.sql:447-450` bỏ chữ ký cũ, 4 hàm mới vẫn ghi phiên bản.
     Client chỉ có policy SELECT trên `vai_tro`/`vai_tro_quyen`/`quyen_rieng`. Backend bắt `ly_do`: `phanQuyen.js:42,98-99,110-111,121`; `nhanVien.js:186-192`.
     Test 594 + 595 đạt trên PGlite (288 migration, 0 lỗi). Ghi chú: hiệu lực ngay, chưa có hàm khôi phục; SQL thẳng bằng khoá service không tạo phiên bản (594:8);
     `dat_phan_he_vai_tro` (276:31-40) chỉ đổi nhóm hiển thị. Giao diện `main` chưa gửi `ly_do` (`PhanQuyen.jsx:102`) nên lưu ma trận báo 400: việc K13 lát 1. T3-04 (lý do tứ hợp + bước phát hành) để phiếu riêng.
   - **T4-01 (nhật ký xoá được): ĐÃ VÁ.** `587_nhat_ky_khong_xoa.sql:39-51` bảng dấu giao dịch + `chan_sua_nhat_ky`; `:69-80` trigger BEFORE UPDATE/DELETE/TRUNCATE trên 6 bảng
     (`nhat_ky`, `luong_nhat_ky`, `tu_dong_nhat_ky`, `nhat_ky_tien`, `nhat_ky_ca_nhan`, `nhat_ky_ban_ghi_noi_dung`), chặn cả `service_role` và chủ bảng;
     `:305-311` `ghi_nk_tu_dong` bỏ xoá 30 ngày (thăm dò: 0 hàm còn `'30 days'` + nhật ký). Xoá dòng cha có khoá ngoại tới nhật ký sẽ lỗi (test `587_dau_giao_dich.test.sql:28-31`).
     Test 587 (4 file), 041, 042, 587_chuoi_lui đạt.
     **Mới phát hiện, ngoài phạm vi T-451:** sổ `du_an_nhat_ky` (`422_nhat_ky_du_an.sql:11-21`, vùng pkmax-bit) không có trigger chặn; `service_role` có DELETE/UPDATE/TRUNCATE và FK `ON DELETE CASCADE` từ `ban_ghi`;
     khoá service xoá được sổ này không để dấu vết (người dùng thường không làm được). Đề xuất: phiếu nhỏ thêm `chan_sua_nhat_ky` cho `du_an_nhat_ky` (báo chủ vùng).
     Chưa kiểm được 587 đã áp và lịch xoá 30 ngày đã tắt trên CSDL thật/trang thử (cấm chạm): anh / pkmax-bit kiểm ngoài mã trước deploy (mục 5.2).
   - **T4-10 (chặn công ty): NGOẠI LỆ CÓ LÝ DO.** Thăm dò PGlite (134 bảng `public`): 0 bảng FORCE, 0 bảng chưa bật RLS, `nhat_ky.cong_ty_id` vẫn nullable.
     Lý do không FORCE: `589_chan_cong_ty_force_rls.sql:3-9`, mục 2 K6 ở trên, `.team/phat-trien/T-454-K6.md:25-44` (FORCE làm hàm DEFINER thấy 0 dòng mà không báo lỗi, thử PGlite 2→0; có `BYPASSRLS` thì FORCE vô tác dụng).
     PM T-334 duyệt phương án B. Bù bằng: test quét `589_chan_cong_ty.test.sql:103-125` (RLS, `security_invoker`, cấm policy `true`/`anon`, `anon` không quyền bảng) + quét chéo A/B;
     khoá ngoại ghép `589:29-86`; hộp thư theo công ty `589:91-130`. Không NOT NULL `nhat_ky.cong_ty_id`: mục 2 K5, thay bằng trigger `bat_cong_ty` `587:54-65,82`. Test 589 đạt.
     Còn treo: chạy câu kiểm chỉ đọc `rolbypassrls` của `postgres` trên Supabase thật trước deploy đầu (mục 5.2); nợ test hàm DEFINER khi gọi với công ty B (`T-454-K6.md:94`); nợ #22/T-475; sửa Phụ lục B ADR bỏ chữ "FORCE RLS".
3. CI chạy mỗi PR và xanh trên `main`. **Lối thoát** khi chưa có CI: chạy test SQL và test backend trên đúng commit cuối,
   ghi số pass/fail và SHA vào thân PR.
   **Tiến độ (16/12): đạt bằng lối thoát** (chưa có CI).
4. Anh tự thấy trên bản thử dữ liệu giả: xoá nhật ký bị từ chối; nhân viên thường sửa phân quyền hoặc mở kỳ lương đã chốt
   bị chặn, có thông báo rõ; bấm Lưu hai lần chỉ ra một bản ghi; người công ty A không thấy gì của công ty B.
   **Tiến độ (16/12): chưa làm 4 phép thử** (cần giao diện K13 và bản thử dữ liệu giả).

Không thuộc "xong khi": việc anh làm trên CSDL thật (mục 5), K14, K15, K17, K18. Người ký: PM đội AI cùng pkmax-bit.

## 4. Phải deploy cùng giao diện

Backend Móng deploy một mình thì giao diện cũ báo lỗi. Các phần sau phải đi cùng giao diện lát 1–3:

| K | Vì sao |
|---|---|
| K3 | Gặp 503 khi đọc quyền: giao diện phải báo "thử lại", không đăng xuất |
| K4 | Lưu ma trận, vai, quyền riêng bắt buộc `ly_do` |
| K6 | Hộp thư nghe kênh `hop_thu:<công ty>` thay kênh cũ |
| K7, K7b | Nút lương, nút ma trận, quyền riêng gửi `request_id` + `version`; đọc quyền trước rồi mới đọc hồ sơ nhân viên |
| K11 | Đọc cờ "đã cắt"; xử lý 503 khi xuất CSV |
| K12 | Khoá tài khoản bắt buộc `ly_do`, trả 202 (tạo đề nghị); cần màn đề nghị và duyệt |

Lui K4, K7, K7b thì phải lui cả backend và giao diện.

## 5. Cổng trước lần deploy đầu

**Luật (mục 9 sổ đội, anh duyệt):** lần deploy đầu, mọi đợt có migration trên CSDL thật, chuyển dữ liệu hoặc đổi biến
môi trường: **trình anh**. PM chỉ tự deploy QLCV-2 khi anh mở bằng quyết định riêng. Production chỉ đọc; không giữ khoá;
không dùng CSDL production để thử hay test.

**5.1 Kiểm kỹ thuật** (không chặn gộp, chặn deploy). Kịch bản: `docs/kiem-truoc-deploy-367.md` (có khi PR Móng-4 gộp).
- K7: ghi đồng thời từ hai phiên trên Postgres thật (PGlite chỉ có một phiên).
- K7: thử qua PostgREST thật.
- K7: `statement_timeout` của role `authenticated` (Supabase khoảng 8 giây) có thể cắt việc tính kỳ lương trước hạn 60 giây.
  Đo thời gian tính kỳ của công ty đông người nhất. Nâng trần là đổi cấu hình role: **trình anh**.
- K8: phát hành luật đồng thời.

**5.2 Trình anh khi chạy trên CSDL thật hoặc đổi môi trường**
- **579, 584:** chuyển nhật ký cũ (5 cột cá nhân sang `nhat_ky_ca_nhan`; tiêu đề thẻ sang `nhat_ky_ban_ghi_noi_dung`). Chuyển giá trị, không mất.
- **587:** từ đây nhật ký không xoá được. Tắt việc xoá nhật ký 30 ngày. Kiểm không còn lịch xoá nhật ký nào ngoài mã.
- **589:** pkmax-bit chạy 17 câu kiểm chỉ đọc trước (danh sách ở sổ đội AI, không có trong repo). Áp ngoài giờ cao điểm vì thêm khoá ngoại sẽ khoá bảng.
  Kiểm `rolbypassrls` của role `postgres`.
- **582:** xác nhận `TRUST_PROXY_HOPS` đúng số proxy thật trên Render. **583:** backend phải có `SUPABASE_SECRET_KEY` (thiếu thì tính năng AI trả 503).
- **050, 350:** sau khi áp, bấm Tính lại các kỳ lương chưa chốt.
- **597:** chỉ áp khi migration của PR #22 đã áp trước.

## 6. Tình trạng hiện tại (16/12/2026)

- `main` (`014c1f19`) có migration 001–045, 048–050, 350 và dải Móng **579–597 (PR #26, đã gộp)**; sửa CHẶN **598, 599 (#30), 602 (#31), 603 (#32), 604 (#33)** đã gộp.
- Số migration: **Anh bỏ chia dải số (15/12/2026):** PR vào sau lấy số lớn hơn số lớn nhất trên `main`. Chuỗi Móng đã đổi từ 351–369 thành 579–597 (cộng 228, giữ thứ tự; T-454 sau #29); số tiếp theo là 598 trở lên (hoặc lớn hơn số cao nhất trên `main` lúc mở PR). (Trước đó: pkmax-bit ≤ 299, đội AI 300–399, anh giữ 26/11.)
- **Bản sửa lương 350** (6 lỗi chặn về tiền, quyền trong nhóm lương) **đã gộp** (PR #27, 26/11), trước #26. Nó đi nhánh riêng
  `viec/backen-pixel-luong`: ngoại lệ của `docs/06-quy-tac-nhanh-git.md` (một nhánh mỗi tài khoản), anh cho 26/11, chỉ cho bản sửa lương. Nhánh đã xoá 04/12; từ 04/12 không còn ngoại lệ một nhánh mỗi tài khoản.
- **PR #26** (579–597) **đã gộp**. Phần đụng hàm trùng với #22 vẫn cần pkmax-bit chạy thử chung với #22 trước deploy.
- **Hệ quả đang có trên `main`:** backend Móng đòi `request_id` / `version` / `ly_do` mà giao diện `main` chưa gửi, nên tính lương, sửa phiếu, chốt/mở chốt kỳ, lưu ma trận, lưu vai, quyền riêng, khoá tài khoản báo 400; hộp thư mất realtime.
  K13 lát 1 (PR này) sửa các nút ghi; lát 2 sửa hộp thư, `da_cat`/CSV, màn đề nghị/duyệt khoá.
- **5 hàm hai bên cùng viết lại** (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`) và bản nối 597:
  luật gộp (anh 26/11), PR nào đụng, chủ thân hàm (đề xuất) ở `docs/15-chia-vung.md` mục 3.1.
- **Cổng soát:** PR Móng đụng tiền, quyền hoặc dữ liệu khách cần thêm Codex 0 CHẶN trên đúng commit cuối (anh 26/11).
  Đủ các cổng: `docs/15-chia-vung.md` mục 5.
- **CSDL thử của QLCV-2:** chờ anh chốt. Trong lúc chờ chỉ test trên Postgres tạm (PGlite, CI) và mock.

**Đổi khu vực của thẻ đã đóng:** giữ luật của 048 — thẻ đã kết thúc phải mở lại mới sửa (PM quyết 26/11; #22 cho đổi thẳng).
pkmax-bit hoặc anh đổi được.

**Nợ còn mở:** cửa đọc nhật ký theo khuôn; cửa gộp luật cho mọi công ty; test 589 chưa phủ hàm DEFINER;
mỗi lần mở hồ sơ nhân viên sinh một dòng nhật ký XEM; gộp khách (`gop_doi_tac`) chưa giữ ánh xạ nguồn của khách bị gộp,
nên lần nhận tin sau có thể tạo khách trùng. Lỗ của #22 tìm thấy khi chạy chung (pkmax-bit sửa) ghi trong danh sách nợ của test 589;
trên CSDL dựng mới, lỗi migration 130 của #22 (111 đã tạo hàm trùng) **đã sửa ở PR #29**; điều "195 đè 183" là ghi nhận cũ, chưa kiểm lại.
Nợ lương phải xong trước khi chạy thật (PM quyết 26/11): mốc giờ dùng `now()` là giờ bắt đầu giao dịch; test hai phiên cho khoá kỳ lương
(cần Postgres thật).
