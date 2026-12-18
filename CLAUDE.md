# CLAUDE.md — QLCV-2

Hướng dẫn cho Claude Code làm việc trong repo `backen-pixel/Quanlycongviec-2`. Đọc hết trước khi sửa gì.
Cập nhật 26/11/2026. Luật dưới đây lấy từ quyết định của anh Hùng. Bản gốc và lịch sử nằm ở sổ đội AI (không có trong repo).

## 1. Dự án là gì

- QLCV-2 là phần mềm quản trị nội bộ mới (nhân sự, quyền, CRM, quy trình, lương…), dùng chung cho nhiều hệ sinh thái công ty.
  Nó sẽ thay phần mềm cũ `backen-pixel/Quanlycongviec` (TuBep Pro). Phân cấp, công nghệ, màn hình: `README.md`.
- **Chưa chạy thật.** Chưa có người dùng thật, chưa có CI. Nhưng đã có hai thứ thật: một bản sao CSDL phần mềm cũ chứa dữ liệu
  khách thật (`docs/01-ke-hoach-nhan-vien.md` mục Supabase, câu Q5) và kênh Meta/Zalo đã nối thật (`docs/adr/0002-xuong-main1-tu-tuong-main2.md` mục 7).
- Stack: Node ≥ 18 + Express 5 (CommonJS) ở `backend/`; React 19 + Vite 6 + Tailwind v4 (.jsx) ở `frontend/`;
  Supabase PostgreSQL, RLS bật mọi bảng; migration SQL đánh số ở `database/`, test SQL ở `database/tests/`.
- Người: **anh** = anh Hùng, chủ doanh nghiệp, người duyệt cuối. **pkmax-bit** = lập trình viên của repo.
  **Đội AI** = các phiên Claude Code dùng tài khoản GitHub `backen-pixel`. **PM** = phiên điều phối của đội AI.

**Nhãn trạng thái:** **[duyệt]** anh nói trực tiếp · **[PM]** PM quyết theo tứ hợp, anh đổi được ·
**[mặc định]** dùng trong lúc chờ người có quyền trả lời · **[đề xuất]** đã gửi, chưa ai duyệt · **[CHỜ ANH CHỐT]** để trống, không tự điền.
Luật không ghi ngày lấy từ mục 9 sổ tay đội AI, anh duyệt áp ngày 25/11/2026.

## 2. Luật đang hiệu lực

### 2.1 Nền xây và phạm vi
- Phần mềm mới xây ở repo này. Mọi tính năng mới làm ở đây [duyệt 23/11]. Phần mềm cũ (repo `Quanlycongviec`, nhánh `main`)
  chỉ sửa lỗi và chặn mất dữ liệu. Nhánh `main2` của repo cũ dừng code mới, chỉ đọc, là kho tư tưởng (đặc tả, luật, bài học) để tra.
- Nền: "QLCV-2, lấy lõi tư tưởng và xương sống của main2" [duyệt 23/11]. Cách hiểu anh duyệt cùng ngày: xương sống main2 =
  dự án là xương sống + điểm chốt, sổ quyết định, luật có phiên bản. Từ phần mềm cũ (main 1) lấy cấu trúc dữ liệu và luồng người dùng.
- Thứ tự dựng: **Móng → Phòng → Nội quy** [duyệt 20/11]. Không lòng vòng: xem luật một chiều ở `docs/adr/0002-xuong-main1-tu-tuong-main2.md` mục 6.
- Phần (module) mới: **đặc tả 6 mục, anh duyệt trước khi viết code** [duyệt]. Khung 6 bước: `docs/13-bay-tu-tuong-cot-loi.md` TT5.
- **Sản xuất: chưa xây.** Đặc tả v0.2 phải sửa thành v0.3 rồi anh duyệt [duyệt]. Trước khi duyệt: không xây thêm phần Sản xuất [duyệt 23/11].
  Bản v0.2 chưa có trong repo. Đội AI đề xuất v0.3 theo `docs/adr/0003-san-xuat.md` và giải các chỗ lệch ở mục 9 của ADR đó [đề xuất].
- Luật nghiệp vụ nền (bốn tầng, dự án là xương sống, hạn gốc bất biến, ít luật đo lãi gộp, AI chỉ đề xuất…): `docs/13-bay-tu-tuong-cot-loi.md`.

### 2.2 Nhánh và số migration
- Nhánh chung duy nhất là `main`. Mỗi tài khoản đúng một nhánh `viec/<tài khoản>` (`docs/06-quy-tac-nhanh-git.md`).
  Không đẩy thẳng `main`; mọi thay đổi qua PR. Không đẩy nhánh tạm, thử, backup lên remote.
- Đội AI dùng `viec/backen-pixel`, PR đi lần lượt [duyệt]. **Một tài khoản đúng một nhánh trên GitHub, không ngoại lệ**
  [pkmax-bit 04/12, phụ trách giai đoạn phát triển; bỏ các ngoại lệ luong / tailieu / noi369 duyệt 26/11]. Việc song song làm ở nhánh trong máy.
  Đã dọn 04/12: GitHub chỉ còn `main`, `viec/pkmax-bit`, `viec/backen-pixel` (đã gộp `-noi369-v2` và `-noi369`; xoá `-luong`, `-noi369`, `-noi369-v2`).
- Trước mỗi lần đẩy: lấy `main` mới, kiểm số migration không trùng, chạy lại test trên đúng commit sẽ đẩy [duyệt].
- Số migration: **hết chia dải** (anh 15/12/2026): PR vào sau lấy số lớn hơn số lớn nhất trên `main`. Móng đội AI = 579–597. Chi tiết: `docs/15-chia-vung.md` mục 2.
- Migration đã chạy thì không sửa, thêm file số mới. Trùng số với file đã gộp: bên gộp sau đổi sang số trống.
- **Trùng hàm nguy hiểm hơn trùng số.** Migration áp theo thứ tự tên file. `create or replace` ở file số lớn hơn thay cả thân hàm,
  thân của bên kia mất mà không báo lỗi. Hai bên cùng sửa một hàm thì phải gộp thân.

### 2.3 Năm hàm trùng với PR #22 (chờ pkmax-bit)
- `ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`: cả PR #22 (CRM, pkmax-bit) và chuỗi Móng của đội AI cùng viết lại.
- PR sửa thân một trong 5 hàm, kể cả migration nối 597: **chỉ gộp khi pkmax-bit xác nhận và đã chạy thử chung với PR #22,
  có số pass/fail**. Anh duyệt 26/11 cho bản gộp 5 hàm; mở ra mọi PR sửa thân 5 hàm và đòi số pass/fail là cách hiểu của PM.
  `gop_doi_tac` cùng danh sách chờ [PM 26/11]. PR không đụng 5 hàm: cổng thường [duyệt 26/11].
- Chủ thân 5 hàm là pkmax-bit; đội AI giữ vá bảo mật và test của mình [đề xuất, chưa xác nhận]. Bảng chi tiết: `docs/15-chia-vung.md` mục 3.

### 2.4 Thân PR bắt buộc (là cổng gộp)
(1) phạm vi; (2) cách kiểm kèm số pass/fail (chưa có CI: ghi số và SHA của lần chạy test trên đúng commit cuối);
(3) cách lui lại; (4) phần PR này KHÔNG xử lý; (5) SIẾT hay NỚI, kèm vai trò nào thấy hoặc làm thêm, bớt gì; (6) chấm tứ hợp (mục 2.7).
Phải ghi thêm (bắt buộc, nhưng không phải cổng gộp): việc nào, thay đổi gì, rủi ro.

### 2.5 Soát
- Mọi PR: Claude soát ở **phiên mới** (không phải phiên viết PR), **0 CHẶN trên đúng commit cuối**, tối đa 2 vòng.
  Vòng 2 chỉ kiểm phần đã sửa [duyệt].
- PR đụng **tiền, quyền hoặc dữ liệu khách**: thêm **Codex 0 CHẶN trên đúng commit cuối** [duyệt 26/11].
  Thay cho câu 25/11 "QLCV-2 chưa dùng Codex". Codex không chạy được: hỏi anh, không tự thay bằng cách soát khác
  [PM; luật này anh duyệt 25/11 cho repo cũ, áp sang đây vì Codex thành cổng từ 26/11].
- Sau vòng 2: CHẶN loại hiếm (đồng thời, dữ liệu trên 1.000 dòng, cấu hình bất thường) ghi thành nợ, PR vẫn gộp.
  Lỗ thật (thao tác bình thường cũng gặp; không chắc thì coi là lỗ thật) phải sửa xong mới gộp. Sửa không gọn thì thu hẹp hoặc tách PR.
- Sửa thêm sau khi đã đạt 0 CHẶN: kết luận cũ hết dùng, soát lại trên commit mới.
- PR nới quyền dữ liệu khách, hoặc thêm kênh đưa dữ liệu ra ngoài một công ty (socket, API cho đối tác, bên vận chuyển):
  **phải kèm test chéo công ty; thiếu test = CHẶN** [duyệt 25/11].
- Câu hỏi đối chiếu khi soát: `docs/13-bay-tu-tuong-cot-loi.md` mục cuối.

### 2.6 Gộp
- **PM gộp khi đủ cổng** [duyệt 25/11; thay cho "pkmax-bit soát và gộp" ngày 20/11]:
  (1) soát 0 CHẶN trên commit cuối, thêm Codex nếu PR nhạy; (2) số test/CI ghi trong PR; (3) thân PR đủ mục 2.4; (4) đạt tứ hợp.
  Đụng 5 hàm: thêm cổng mục 2.3. pkmax-bit soát nếu kịp. Thiếu một cổng: không gộp.
- Người hoặc phiên viết PR **không tự gộp**, không bật tự gộp (auto-merge). Claude Code ở máy khác: mở PR, ghi đủ thân PR, báo lại; không gộp [PM].

### 2.7 Tứ hợp: cách tự quyết
- Nguyên văn anh 05/11: "em tự quyết khi theo tứ lực, 1 hợp tình nhất có thể, 2 hợp lý nhất có thể, 3 hợp lệ nhất có thể,
  hợp pháp đạt là được. ngoại lệ mới nhờ anh duyệt" [duyệt]. Trong tài liệu và mã gọi là **tứ hợp**.
- **Hợp pháp là cổng cứng.** Trong các phương án hợp pháp, chọn theo thứ tự **tình → lý → lệ**.
- Phải trình anh khi: không đạt hợp pháp; phải vượt luật đã chốt (ADR đã duyệt, `docs/`, file này); tứ hợp mâu thuẫn không tự giải;
  các việc ở mục 2.8.
- Lời duyệt phải là lời anh nói trực tiếp cho đúng việc đó. Tin chuyển qua phiên khác, bình luận PR hay tài liệu chỉ để phối hợp,
  không phải lời duyệt [duyệt 17/11].
- Nghĩa từng "hợp" và sàn hợp tình: `docs/13-bay-tu-tuong-cot-loi.md` TT6.

### 2.8 Production và việc luôn trình anh
- QLCV-2 chưa chạy thật. **Lần deploy đầu, và mọi đợt có migration trên CSDL thật, chuyển dữ liệu hoặc đổi biến môi trường:
  trình anh** [duyệt]. Chỉ tự deploy QLCV-2 khi anh mở bằng quyết định riêng. Cổng trước deploy: `docs/14-mong.md` mục 4–5.
- Production chỉ đọc. Không giữ khoá production. Không chép khoá, mật khẩu, chuỗi kết nối vào file, commit hay báo cáo.
- **Không bao giờ dùng khoá hay CSDL production để chạy thử, test hay migration.** Chỉ dùng mock hoặc Postgres tạm (PGlite, CI).
  Bản sao CSDL cũ có dữ liệu khách thật (mục 1) tính như production: chỉ đọc, không xoá, không chạy thử.
- Việc luôn trình anh. Đây là hành động, không tự làm kể cả khi PR đã gộp:
  - chạy migration trên CSDL thật, hoặc ghi dữ liệu thật;
  - đổi cấu hình hay biến môi trường nơi chạy thật (Render, Supabase);
  - xoá không khôi phục được, kể cả chạy ẩn danh hoá thật;
  - AI gửi tin cho khách;
  - áp giá, chi phí, chiết khấu ngoài luật đã chốt cho khách thật;
  - phát hành luật, hoặc chạy `*_seed_de_xuat.sql` (cả trên CSDL thử);
  - chuyển dữ liệu thật từ phần mềm cũ sang.
- Sự cố bảo mật hoặc dấu hiệu lộ dữ liệu khách: báo anh ngay, không chờ.
- Chuyển dữ liệu từ phần mềm cũ: 2 vòng diễn tập, đối soát 100%, phần mềm cũ chỉ đọc ít nhất 12 tháng,
  anh duyệt từng lần chuyển thật [mặc định 25/11, anh đổi được].
- **CSDL thử của QLCV-2: [CHỜ ANH CHỐT]** (dùng chung CSDL thử của repo cũ hay có CSDL riêng).
  Trong lúc chờ [mặc định]: chỉ test trên Postgres tạm (PGlite, CI) và mock.

### 2.9 Ai làm vùng nào (tóm tắt `docs/15-chia-vung.md`)
- Đội AI: backend (`backend/`, `database/`: Móng, vá bảo mật, lương) và frontend (`frontend/`) [duyệt 20/11].
- pkmax-bit: CRM + Tổng quan (PR #22, migration 046–202) [mặc định]; Đợt A khung module (K14) và CI (K2).
- [CHỜ ANH CHỐT]: chia màn giữa đội AI và pkmax-bit; người duyệt giao diện QLCV-2; vai MinDuc ở repo này.

## 3. Lệnh

```bash
npm --prefix backend install && npm --prefix frontend install
npm --prefix backend run dev       # API http://localhost:4000 — cần .env ở gốc repo (mẫu .env.example), không commit .env
npm --prefix frontend run dev      # Web http://localhost:5173, proxy /api → 4000
npm --prefix frontend run build    # kiểm giao diện build được
```

**Test backend** (`node --test`, file `backend/tests/*.test.js`). Config đòi `SUPABASE_URL` và `SUPABASE_PUBLISHABLE_KEY`.
Đặt giá trị giả để test không gọi Supabase nào (biến đặt ở shell thắng `.env`):

```bash
cd backend && SUPABASE_URL=http://127.0.0.1:9 SUPABASE_PUBLISHABLE_KEY=khoa-gia node --test
```

**Test SQL** bằng PGlite (Postgres chạy trong bộ nhớ, không cần CSDL, không chạm CSDL thật):

```bash
# Cài MỘT lần, ở thư mục NGOÀI repo; không thêm vào package.json. Đội AI dùng bản 0.5.16.
mkdir <thu-muc> && cd <thu-muc> && npm init -y && npm i @electric-sql/pglite@0.5.16
# Áp database/NNN_*.sql theo thứ tự tên (bỏ *_rollback.sql), rồi chạy database/tests/*.test.sql
PGLITE_DIR=<đường dẫn tuyệt đối tới thu-muc> node scripts/test-sql-pglite.mjs   # chạy ở gốc repo
#   --max NNN        chỉ áp migration số ≤ NNN (vd. --max 047 = trạng thái trước 048)
#   --tests 008,048  chỉ chạy test có tên chứa chuỗi
#   --skip NNN,NNN   bỏ qua các migration này
#   --fresh          mỗi test một PGlite mới (chậm, cô lập); mặc định dùng chung, mỗi test tự ROLLBACK
#   --list           chỉ in danh sách migration và test
```

- **Phải đọc số migration lỗi.** Gặp migration lỗi, runner in `MIGRATION LỖI …` rồi áp tiếp file sau, nên test vẫn có thể "pass"
  trên schema thiếu. Dòng cuối `KẾT QUẢ: x đạt / y lỗi / z test; N migration lỗi` phải có y = 0 **và** N = 0 (khác thì mã thoát 1).
- PGlite chỉ có một phiên, không có PostgREST, Realtime, Storage thật. Ghi đồng thời và thử qua PostgREST phải chạy trên Postgres thật
  (chặn deploy, không chặn gộp: `docs/14-mong.md` mục 5.1).
- `README.md` có lệnh chạy test SQL bằng `psql` lên một CSDL: chỉ dùng khi đã có CSDL thử được cấp (mục 2.8). Không bao giờ lên production.
- Thân PR ghi số pass/fail của cả hai bộ test và SHA commit đã chạy.

## 4. Quy ước

- Tên bảng, cột, hàm, biến: tiếng Việt không dấu. Chữ trên giao diện: tiếng Việt có dấu.
- Một file màn hình ≤ 400 dòng. Giao diện theo `docs/05-quy-tac-giao-dien.md` và `design/stitch-erp/DESIGN.md`; token ở `frontend/src/index.css`.
- API không dùng khoá service-role: mỗi request mang token của người dùng xuống Supabase, để RLS + `co_quyen()` chặn cả khi backend lỗi.
  Khoá secret chỉ dùng ở các chỗ `README.md` liệt kê.
- Quyền: một hàm `co_quyen(cong_ty, quyen)`; quyết định trên một người đi qua `co_quyen_tren_nv()` → `trong_pham_vi()`;
  mọi kiểm quyền qua `pham_vi_hieu_luc()`.
- Dữ liệu riêng tư nhân viên (lương, CCCD, ngân hàng…) ở `nhan_vien_rieng_tu`, chỉ đọc và ghi qua `xem_rieng_tu()` / `ghi_rieng_tu()`;
  mỗi lần xem ghi nhật ký. Giá trị tiền của thẻ chỉ đọc qua hàm.
- Thêm trang: khai báo đường dẫn + mục menu trong `frontend/src/lib/phanHe.js`, và mô tả màn trong
  `backend/src/ai/kien-thuc/huong-dan.json` (thiếu thì test backend đỏ).
- Không commit `.env`, `*.local.*`, `backup/`. Dữ liệu test (seed, hệ sinh thái thử) thêm, xoá thoải mái; không đụng dữ liệu thật.
- Viết cho anh Hùng: tiếng Việt, câu ngắn; tránh chữ "module", nói "bảng", "mục", "cột", "nút". Đề xuất đổi cách hiển thị so với
  phần mềm cũ thì kèm phương án giữ như cũ [PM 20/11, rút từ câu anh hỏi khi đọc chữ "module"].
- **Ghi nhật ký kiến thức** [pkmax-bit 16/12]: xong một việc (trước khi commit hoặc mở PR), thêm một mục vào `docs/nhat-ky.md`,
  mới nhất ở trên, theo mẫu đầu file: việc gì, đã đổi gì, vì sao (ai quyết), điều cần biết thêm, còn dở gì.
  Viết cho người không ở trong phiên đọc là hiểu; không dán log, không ghi khoá, mật khẩu, dữ liệu khách.
  Luật hay cách làm dùng lâu thì ghi vào đúng tài liệu ở `docs/`, nhật ký chỉ trỏ tới.

## 5. Tài liệu

Quyết định và luật (đọc trước):
- `docs/adr/0001-nen-xay-qlcv2.md`: nền xây ở QLCV-2; nghĩa hai chữ "xương" [duyệt 23/11].
- `docs/adr/0002-xuong-main1-tu-tuong-main2.md`: Móng → Phòng → Nội quy; luật một chiều; câu hỏi mở và mặc định (mục 9).
- `docs/adr/0003-san-xuat.md`: kiến trúc Sản xuất [phần lớn đề xuất; chưa xây].
- `docs/13-bay-tu-tuong-cot-loi.md`: bảy tư tưởng TT1–TT7, câu hỏi soát PR, tài liệu cũ đang lệch.
- `docs/14-mong.md`: Móng K1–K18: luật từng phần, "xong khi", cổng trước lần deploy đầu.
- `docs/15-chia-vung.md`: ai viết vùng nào, dải số migration, ai sửa hàm nào, cổng soát và gộp.
- `docs/modules/README.md`: mục lục đặc tả từng phần, việc cỡ nào thì cần đặc tả; khuôn ở `docs/modules/_mau.md` [pkmax-bit 18/12].
- `docs/06-quy-tac-nhanh-git.md`: nhánh.
- `docs/nhat-ky.md`: nhật ký dự án, ai đang làm gì, vì sao, còn dở gì. Đọc vài mục đầu khi bắt đầu phiên.

Thiết kế cũ hơn (đọc khi cần; chỗ lệch thì ADR và docs/13–15 thắng):
- 01–03: phần Nhân viên (kế hoạch, brief Stitch, đối chiếu cũ – mới). 04: phân quyền nhiều phần + luồng kéo thả.
- 05: quy tắc giao diện. 07: kế hoạch AI. 08: nút kết nối trong quy trình (Zalo, Facebook, AI, email).
- 09: phản biện "6 hệ", đường tới ERP. 10: khung module Đợt A. 11: Marketing (Facebook, Zalo). 12: khối và Marketing chung.
