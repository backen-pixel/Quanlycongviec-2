# 14 — Móng QLCV-2

Móng là khung chung mà mọi phần của QLCV-2 dùng: đăng nhập, công ty, quyền, nhật ký, cửa ghi, kiểm tự động.
Phòng (đối tượng và luồng theo phần mềm cũ) đặt trên Móng. Nội quy (luật của main2) treo lên Phòng.
Vì sao làm theo thứ tự này: xem `docs/adr/0001-nen-xay-qlcv2.md` và `docs/adr/0002-xuong-main1-tu-tuong-main2.md` (Móng → Phòng → Nội quy).

Cập nhật: 26/11/2026. QLCV-2 **chưa chạy thật**.
Nguồn: `docs/adr/0002-xuong-main1-tu-tuong-main2.md` mục 5.1 (sổ đội gọi là ADR-QLCV2-02); `docs/adr/0003-san-xuat.md` mục 12
cho K15, K17, K18 (sổ đội gọi là ADR-QLCV2-03).

**Trạng thái quyết định:**
- Hướng Móng → Phòng → Nội quy: **đã duyệt** (anh Hùng 20/11).
- Danh sách K1–K14: đội AI đề xuất. Anh cho đội AI viết (20/11). **Đang làm.**
- K15, K17, K18: **đề xuất, chưa duyệt.** Không xây trước khi anh duyệt đặc tả Sản xuất (anh 23/11). K16: **đã bỏ**.
- Tên bảng, hàm, cột dưới đây lấy từ nhánh đội AI **chưa gộp**. Có thể đổi khi gộp.

## 1. Các phần của Móng

| K | Tên | Mục đích | Migration | Tình trạng |
|---|---|---|---|---|
| K1 | Vá đã viết | Gộp các bản vá bảo mật, dữ liệu cá nhân, lương viết trước Móng | 050, 350 (sửa 050); 579–586 | 050, 350 đã gộp; 579–586 chưa gộp (579–581 là PR #26) |
| K2 | Kiểm tự động (CI) | Mỗi PR chạy test SQL (PGlite) và test backend | — | Việc của pkmax-bit; chưa có. Lối thoát ở mục 3 |
| K3 | Quyền | Lỗi đọc quyền trả 503; kiểm quyền `/cau-hinh`; bỏ vai gõ cứng | 588 | Chưa gộp |
| K4 | Ma trận có phiên bản | Đổi ma trận quyền thì tạo phiên bản mới, giữ dòng cũ, kèm lý do | 594 | Chưa gộp |
| K5 | Nhật ký không xoá | Chặn sửa, xoá, làm rỗng nhật ký; bỏ việc xoá nhật ký sau 30 ngày | 587 | Chưa gộp |
| K6 | Chặn theo công ty | Người công ty A không đọc, không ghi được dữ liệu công ty B | 589 | Chưa gộp |
| K7 | Cửa ghi chuẩn | Chống ghi trùng (`request_id`), chống ghi đè (`version`); áp cho 4 hàm lương | 595 | Chưa gộp |
| K7b | Cửa ghi chuẩn (ma trận) | Như K7, cho 4 hàm ma trận quyền và quyền riêng | 595 | Chưa gộp |
| K8 | Bảng luật có phiên bản | Luật có phiên bản và ngày hiệu lực; thiếu luật thì chặn; cột ghi một lần; cột tứ hợp | 596 | Chưa gộp |
| K9 | Chỗ cắm gốc Dự án | `nguon_id`, `goc_id` trên `ban_ghi`; một deal có tối đa một gốc | 593 | Chưa gộp |
| K10 | Chặn dữ liệu cá nhân | Danh mục cột cá nhân; chặn SĐT, email, CCCD ở ô gõ tự do | 592 | Chưa gộp |
| K11 | Danh sách có trần | Trần 5.000 dòng và cờ "đã cắt"; không cắt âm thầm | 590 | Chưa gộp |
| K12 | Khoá tài khoản hai người | Một người đề nghị khoá, người khác duyệt | 591 | Chưa gộp |
| K13 | Giao diện | Giao diện lát 1–3 khớp các thay đổi của Móng | — | Viết xong trên máy, chưa gộp |
| K14 | Đợt A | Trường tự thêm, tệp, checklist, nhãn (`docs/10-khung-module-dot-a.md`) | — | Việc của pkmax-bit; không thuộc "xong khi" |
| K15 | Lịch làm việc | Lịch theo công ty: ngày làm, buổi, thứ Bảy, lễ, ngày hoán đổi; hàm cộng/trừ buổi làm việc | — | Đề xuất chưa duyệt; làm đầu miền Sản xuất |
| K16 | (bỏ) | "Mẫu có phiên bản" dùng chung | — | Đã bỏ: chép công đoạn vào việc + nhật ký K5 là đủ |
| K17 hẹp | Bản ghi hai công ty | Một bản ghi có công ty mua và công ty bán; chặn theo công ty cho cả hai bên | — | Đề xuất chưa duyệt; cần pkmax-bit nhận |
| K18 hẹp | Tổ và tăng ca | Tổ + thành viên có ngày vào/ra; sổ tăng ca; trần luật trong K8; chặn vượt trần | — | Đề xuất chưa duyệt; cần pkmax-bit nhận |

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
2. Các lỗ đã đo về vai gõ cứng, ma trận ghi đè, nhật ký xoá được, chặn công ty chuyển thành "đã vá".
3. CI chạy mỗi PR và xanh trên `main`. **Lối thoát** khi chưa có CI: chạy test SQL và test backend trên đúng commit cuối,
   ghi số pass/fail và SHA vào thân PR.
4. Anh tự thấy trên bản thử dữ liệu giả: xoá nhật ký bị từ chối; nhân viên thường sửa phân quyền hoặc mở kỳ lương đã chốt
   bị chặn, có thông báo rõ; bấm Lưu hai lần chỉ ra một bản ghi; người công ty A không thấy gì của công ty B.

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

## 6. Tình trạng hiện tại (26/11/2026)

- `main` có migration 001–045, 048–050 và 350. Dải Móng của đội AI **579–597 chưa gộp**.
- Số migration: **Anh bỏ chia dải số (15/12/2026):** PR vào sau lấy số lớn hơn số lớn nhất trên `main`. Chuỗi Móng đã đổi từ 351–369 thành 579–597 (cộng 228, giữ thứ tự; T-454 sau #29); số tiếp theo là 598 trở lên (hoặc lớn hơn số cao nhất trên `main` lúc mở PR). (Trước đó: pkmax-bit ≤ 299, đội AI 300–399, anh giữ 26/11.)
- **Bản sửa lương 350** (6 lỗi chặn về tiền, quyền trong nhóm lương) **đã gộp** (PR #27, 26/11), trước #26. Nó đi nhánh riêng
  `viec/backen-pixel-luong`: ngoại lệ của `docs/06-quy-tac-nhanh-git.md` (một nhánh mỗi tài khoản), anh cho 26/11, chỉ cho bản sửa lương. Nhánh đã xoá 04/12; từ 04/12 không còn ngoại lệ một nhánh mỗi tài khoản.
- **PR #26** (579–581) đã mở. **Chờ pkmax-bit xác nhận và chạy thử chung với PR #22**, vì đụng hàm trùng với #22.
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
trên CSDL dựng mới, migration 130 của #22 lỗi vì 111 đã tạo hàm trùng, và 195 đè 183.
Nợ lương phải xong trước khi chạy thật (PM quyết 26/11): mốc giờ dùng `now()` là giờ bắt đầu giao dịch; test hai phiên cho khoá kỳ lương
(cần Postgres thật).
