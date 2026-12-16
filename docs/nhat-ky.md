# Nhật ký dự án QLCV-2

Sổ để mọi thành viên (người và phiên AI) biết dự án đang làm gì, vì sao, còn dở gì. Luật ghi: `CLAUDE.md` mục 4.
Mục mới nhất ở trên cùng. Mỗi mục ngắn, đọc một lần là hiểu; chi tiết để ở tài liệu hay PR và trỏ tới.

Mẫu một mục:

```
## DD/MM/YYYY — <việc, một dòng> (<người hoặc phiên>)
- Việc: <nhiệm vụ nào, trỏ docs/… hoặc PR>
- Đã đổi: <file, màn hình, migration số …>
- Vì sao / quyết định: <lý do, ai quyết, nhãn [duyệt] [PM] [đề xuất] …>
- Biết thêm: <bẫy, bài học, chỗ dễ hiểu sai; bỏ dòng nếu không có>
- Còn dở / tiếp theo: <việc chưa xong, ai làm; bỏ dòng nếu không có>
```

---

## 16/12/2026 — Thử chèn mã ở đăng nhập và tìm kiếm; sửa hai chỗ báo 500 (pkmax-bit, phiên Claude)
- Việc: pkmax-bit nhờ kiểm SQL injection / XSS ở ô đăng nhập và ô tìm kiếm, thử cả trên Chrome (web dev 5174, CSDL dev).
- Đã đổi: test `backend/tests/chenMa.test.js` (client supabase-js thật + fetch giả, đọc đúng chuỗi `or=` gửi PostgREST; khoảng 40 ca đăng nhập; máy chủ thật với JSON hỏng), `database/tests/zz_chen_ma_tim_kiem.test.sql` (tim_doi_tac / ds_doi_tac với chuỗi độc, không lộ khách ngoài quyền). Sửa `helpers/loiSupabase.js`: trang chặn Cloudflare ("Attention Required!") → 400 câu rõ thay vì 500. Sửa bộ bắt lỗi chung `server.js`: lỗi body-parser (JSON hỏng 400, quá lớn 413) không còn thành 500.
- Vì sao / quyết định: không thấy lỗ chèn mã — đăng nhập qua Supabase Auth; 3 chỗ ghép từ khoá vào `.or()` (tìm nhân viên, tìm thẻ, trợ lý AI) đã bỏ `, ( ) * % \`; các ô khác gọi hàm SQL có tham số; giao diện không render HTML. Hai chỗ 500 là lỗi hiển thị, sửa theo yêu cầu pkmax-bit.
- Biết thêm: tường lửa Cloudflare trước Supabase dev chặn chuỗi như `' OR 1=1 --`, `'; drop table … --`, `../../etc/passwd` trong URL và cả trong mật khẩu gửi Supabase Auth → người đặt mật khẩu như vậy luôn thấy "sai mật khẩu". Chưa sửa (đổi câu báo chạm luật không lộ sai email hay sai mật khẩu). Gõ `%` hoặc `_` vào ô tìm khách ra cả danh sách, nhưng chỉ trong phạm vi được xem. Thử đăng nhập sai trên Chrome có ghi vài dòng nhật ký đăng nhập sai trên CSDL dev.
- Còn dở / tiếp theo: chưa thử ô tìm trong chat và cách ly hai công ty trên trình duyệt; chưa thử PostgREST thật ngoài dev.

## 16/12/2026 — Lô 1 docs/37 (hợp pháp, dữ liệu khách): AI xong, ba việc chờ chốt (pkmax-bit, phiên Claude)
- Việc: `docs/37-keo-ve-dung-tu-tuong.md` lô 1.
- Đã đổi: nhánh máy `lo1/hop-phap` (worktree `.claude/worktrees/lo1`, từ main `d22ec1b`), commit `13be954`: `backend/src/ai/congCu.js` — 6 công cụ đọc nhiều công ty (sản xuất, lịch lắp, kế hoạch xưởng, tồn kho, vật tư chờ, phát sinh) chỉ giữ dòng của công ty bật AI mà người hỏi đọc được công tắc; tên khách trả cho AI viết tắt ("N. T. Lan"); `che()` che thêm email. Test backend 294/294 trên commit đó. Chưa PR.
- Vì sao / quyết định: NG-14, `docs/13` TT7 luật 2–3. Đóng 1.3, 1.4 (thông báo, chat chỉ tới người đang có quyền đọc) [PM 16/12, tứ hợp].
- Biết thêm: lô 1 dùng số migration từ 620 vì phiên trục chính đang thêm 607+.
- pkmax-bit chốt 16/12: 1.2 giữ như cũ (ngoại lệ, phải trình anh Hùng vì vượt `docs/13` T3 luật 6); 1.6 bỏ ghi chú khách; 1.5 làm ở phiên này.
- Đã đổi thêm: 620 (commit `0639000`) chuyển lead không chép ghi chú khách; 621 (commit `8cdee4f`) ẩn danh khách hai người + route đề nghị / duyệt / rút.
- Biết thêm: 621 không sửa thân `an_danh_khach` của đội AI. Viết lại hàm đó trong file của pkmax-bit làm đỏ test luật chủ hàm (584, 587 bị coi là đè hàm của pkmax-bit). Nên chặn bằng trigger trên `doi_tac.an_danh_luc` + cờ phiên của hàm duyệt. Test cũ 584, 587 thêm một dòng đặt cờ; 589 thêm bảng mới vào danh mục "chỉ quản trị HST đọc". Đã thử tắt từng chỗ chặn: test 620, 621 đều đỏ.
- Test trên commit cuối `5115eba` (nhánh `lo1/hop-phap`): SQL PGlite 294 đạt / 0 lỗi / 1 xfail (597, có sẵn) / 0 migration lỗi; backend 295/295. Test 586 của đội AI thêm dòng đặt cờ khi dựng khách đã ẩn danh.
- Còn dở / tiếp theo: gộp nhánh `lo1/hop-phap` vào `viec/pkmax-bit` rồi mở PR (soát phiên mới + Codex vì đụng dữ liệu khách); trình anh Hùng ngoại lệ 1.2 và tắt xoá nhật ký trên CSDL thật (1.7).

## 16/12/2026 — Trục chính dự án: trang một dự án, việc kế toán tự sinh, Hạn theo cột thời gian (pkmax-bit, phiên Claude)
- Việc: `docs/36-nhiem-vu-truc-chinh-du-an.md` A1, B1–B6, C1–C4, D1–D3 (15–16/12). Chưa commit; dev đã áp 579–587.
- Đã đổi:
  - Migration 582 (lịch Kế hoạch: bấm ngày thấy các đơn cùng ngày), 583 (lưới trục chính × 4 luồng), 584 (xưởng đổi ngày xong phải ghi lý do, báo Sale; thu quyền gọi thẳng `dat_ngay_xong_kh`), 585 (việc kế toán tự sinh: "Xác nhận phiếu thu cọc" khi deal vào chặng Cọc, "Lập hoá đơn đợt cuối" khi Lắp đặt xong mà còn phải thu), 586 (việc kế toán giao người chốt tiền có vai Kế toán trước).
  - Trang một dự án theo bản Stitch `design/stitch-erp/chi-tiet-du-an-trung-tam-dieu-khien.png`: thanh nút điều khiển nhanh, 4 thẻ Tình trạng, cột trái Thông tin, Công nợ, chuỗi thẻ (nút "Điều khiển" mở ngăn thẻ ngay tại trang), cột phải dòng thời gian 10 chặng × 4 rãnh.
  - % hoàn thành theo số chặng: mỗi chặng 10% (`phanTramHoanThanh`).
  - Trang Hạn: tab Sắp tới thành cột thời gian, thêm ô tìm và lọc loại mốc, người phụ trách. Kéo thẻ "Hạn thẻ" / "Ngày hoàn thiện" sang cột khác để đổi ngày (hỏi lý do; mốc khác đổi trong thẻ).
  - Dev: tạo vai "Kế toán" (phân hệ Kế toán, chốt CRM cấp công ty) cho HST Phúc Đạt, chuyển "Thử Kế Toán" sang vai này (16/12).
  - 587: cờ "còn phải thu" cho trang một dự án → chặng Chờ thu tiền khớp danh sách (trước: lắp xong là ghi Hoàn thành). Bộ hình E1 ở `docs/hinh/truc-chinh-du-an/`.
  - Thẻ và dòng dự án ở Tổng quan (Kanban, Hạn, Danh sách) chỉ hiện dự án chính (deal CRM): tên deal, khách, chặng trục chính "n/10", dự báo + hạn, %, Sale phụ trách. Bỏ chip phần / cột thẻ con, dòng "xưởng → đội lắp", cột "Người giữ" và nút mở chuỗi thẻ; hành trình xưởng, lắp chỉ xem trong trang dự án (pkmax-bit "Bỏ bớt", 16/12). Danh sách: ô Dự báo mỗi mốc một dòng; cột "Việc tiếp theo" ghi tên việc theo chặng (phát sinh quá hạn thì tên việc phát sinh), độ gấp chỉ còn là màu chữ (`viecTiepTheo`).
  - Trang một dự án, khung việc của đoạn trên trục chính có nút: vòng tròn = đánh dấu xong / mở lại (PATCH việc của thẻ, CSDL chặn quyền), biểu tượng mở = mở thẻ ở tab Công việc; đầu khung "Mở thẻ #số" cho từng thẻ của đoạn, luồng Công nợ / Mua hàng có nút sang tab Vật tư – Tiền. Vật tư: migration 607 cho `luoi_truc_du_an` trả thẻ của mỗi vật tư; khung đoạn có nút mở thẻ (deal: tab Thu mua) và nút sang trang Mua hàng (chờ mua → Yêu cầu, đã đặt / đã về → Đơn mua). 607 đã áp dev 16/12. Nút mở thẻ của một việc đi thẳng tới việc đó: `ChiTietBanGhi`/`KhoiViec` nhận `viecDau` — nhóm chứa việc tự mở, việc mở sẵn chi tiết, cuộn tên việc lên đầu, viền vàng 5 giây.
  - Thanh điều khiển nhanh thêm "Yêu cầu vật tư": mở thẻ Sản xuất, tự mở rộng cột Thông tin nếu đang thu gọn, bấm sẵn nút và cuộn tới khối Vật tư cần mua (`NganThe` nhận `bam` / `toi` = data-huong-dan). docs/36 D2 thành 13/13 (P9–P11 đủ).
  - A2 (điều kiện qua từng chặng): soạn bảng đề xuất ở `docs/36` mục A2 — 10 chặng, ba mức Chặn / Nhắc / Công ty tự bật, đối chiếu cổng SQL đang có. Phát hiện lệch: docs/13 ghi cổng giao không xét tiền (mặc định 21/11) nhưng phần mềm có cổng giao hàng xét tiền (460, bật theo cột). Chưa viết mã; chờ anh Hùng chốt 3 câu. Đánh giá ảnh hưởng (dữ liệu dev chỉ đọc) ghi ở cuối mục A2: cổng giao xét tiền chưa bật cột nào; chặn Cọc / Hợp đồng chạm 0 deal đang mở; vênh định nghĩa "cọc" giữa 490 và chặng Cọc; đề xuất làm hai đợt (Nhắc trước, chặn sau).
  - D4 (16/12): bộ câu hỏi quản lý "trang dự án điều khiển mọi phần" ở `docs/36` mục D4 — 8 phần (Bán hàng, Bản vẽ, Mua, Kho, Sản xuất, Lắp đặt, Tiền, dùng chung), mỗi thao tác ghi đang Có / Ngăn thẻ / Chưa, kèm phương án đề xuất. Chỉ tài liệu. Bốn câu phải anh Hùng chốt: ranh giới công ty, huỷ khi xưởng đã làm, bảo hành, ai xem lãi gộp.
  - D4 Q0.1–Q0.4 chốt theo đề xuất (pkmax-bit 16/12). Q0.2 hiểu là không cấp thêm quyền chéo công ty (làm thẳng chỉ khi đã có quyền; đổi ngày, đổi người đi đường đề nghị), nên không cần trình anh Hùng. Còn chờ anh: Q1.5, Q6.4, Q7.3. Thiếu cho Q0.4: duyệt hai bước khi đổi ngày lắp đã hẹn, đổi giá sau hợp đồng, huỷ đơn, hoàn tiền.
  - D4 Q1–Q8 chốt (pkmax-bit 16/12): theo đề xuất, trừ Q5.4 — Sale tự đổi xưởng sau tiếp nhận, bắt lý do. Đây là nới quyền chéo công ty (567 chỉ cho quản lý thẻ Sản xuất), ngoại lệ của Q0.2: PR cần test chéo công ty + Codex; nếu coi là luật nghiệp vụ thì trình anh Hùng.
  - A2 đợt 1 (16/12, pkmax-bit chọn): migration 608 `dieu_kien_chang(deal)` chỉ đọc — đạt / thiếu cho 11 điều kiện chưa có cổng; route `GET /api/du-an/:deal/dieu-kien`; trục chính trang dự án hiện "Để qua chặng … còn thiếu" (`ConThieu.jsx`). Chỉ nhắc, không chặn. Điều kiện tiền chỉ người xem được tiền thấy; có test chéo công ty (đã thử bỏ chặn tiền thì test đỏ). Đã áp dev 16/12 (pkmax-bit "Áp lên dev"); thử trên 40 dự án dev thấy deal chưa có hoá đơn bị báo "thu đủ" → sửa thành "đã lập hoá đơn, thu đủ" (phải có hoá đơn còn hiệu lực), thêm test, áp lại dev bằng bỏ hàm + tạo lại trong một giao dịch.
  - Thanh điều khiển nhanh theo phần (16/12, pkmax-bit "chưa đủ các điều khiển"): nhóm Bán hàng / Sản xuất / Lắp đặt / Mua hàng – Kho / Tiền / Khác; thêm nút Chuyển cột – đổi người giữ, Nhắn khách, Ghi đã báo khách, Bình luận, cả nhóm Lắp đặt (Nhắc, Đề nghị đổi hạn, Nghiệm thu, Báo sự cố, Lịch lắp tuần) và Mua hàng – Kho. Chỉ giao diện, dùng lại hành động có sẵn. Ngăn thẻ dựng lại khi đổi tab (khoá NganThe thêm tab). Phần cần máy chủ: docs/36 D4 "Đã làm".
  - Ngày hàng về (16/12, Q3.2): migration 609 — `luoi_truc_du_an` (thân 607) trả thêm ve_ngay (ngày hẹn giao của đơn mua không huỷ), can_ngay + can_theo (ngày cần trên yêu cầu → ngày xưởng xong → ngày lắp); không thêm dòng, không tiền, không nhà cung cấp. Giao diện: `vatTuTre` ở lib/trucChinh.js (có test), trục chính ghi về / cần, chữ đỏ khi trễ. Test SQL 609 (đỏ khi bỏ 609). Đã áp dev 16/12 (pkmax-bit "Áp lên dev"); thử đơn #… THỬ-CA22 / V9 trên dev: hiện đúng "về / cần", 2 vật tư chờ mua quá ngày cần báo đỏ. Vật tư "tạm dừng" (lệnh dừng, 505) có nhãn riêng, không báo trễ.
  - Kho của đơn (16/12, Q4.1): migration 610 `kho_cua_du_an(deal)` chỉ đọc — gom sổ kho theo (thẻ, hàng, kho): nhận vào (dòng đơn mua có yêu cầu của thẻ), xuất cho thẻ; không giá. Route `GET /api/du-an/:deal/kho`; bảng "Kho của đơn này" ở tab Vật tư – Tiền (`KhoDon.jsx`). NỚI nhỏ chỉ xem (người xem thẻ thấy nhận / xuất kho của thẻ đó dù không có kho.xem) → cần soát kỹ ở PR; test chéo công ty 610 (đỏ khi bỏ kiểm quyền thẻ). Đã áp dev 16/12 (pkmax-bit "Áp lên dev"); thử 15 dự án dev: chỉ đơn THỬ-V9 có một dòng xuất kho, hiện đúng. Biết thêm: vật tư mua theo tên tự do (dòng đơn mua không có mã hàng hoá) khi nhận hàng KHÔNG vào sổ kho (562) nên không hiện ở bảng này — chỉ hàng có trong danh mục mới có nhận / xuất.
  - Giao diện chi tiết dự án theo Stitch (16/12): bản vẽ mới ở `design/stitch-erp/chi-tiet-du-an-dieu-khien-theo-phan.png` (pkmax-bit sửa 3 lần: chuỗi thẻ thân thiện hơn, trải ngang 3 cột). Mã: `ThanhDieuKhien.jsx` thành tab theo phần; mới `AiDangLam.jsx` thay chuỗi thẻ cột trái; `DuAnChiTiet.jsx` đổi thứ tự (Tình trạng → Trung tâm điều khiển → Ai đang làm gì → Thông tin + Công nợ | Trục chính → tab); `NutNhac` thêm chữ tuỳ chọn và cỡ gọn. Chỉ giao diện, không quyền mới. "Chưa nhận lệnh" chỉ cho Sản xuất / Lắp đặt (thẻ Sự kiện không có bước tiếp nhận). Đã kiểm trên dev đơn #473, #279.
  - Tổng quan dự án, kiểu xem Hạn: kéo dự án đang ở Sản xuất / Lắp đặt sang cột khác để đổi hạn đang chạy (`HopDoiHanDuAn.jsx`): có quyền thì đổi thẳng (584 ngày xong xưởng, 416 ngày lắp), không có quyền thì tự gửi đề nghị (581 / 415).
  - Tổng quan dự án: thêm 3 lọc (Cần xử lý, Hạn đang chạy, Có phát sinh mở).
- Vì sao / quyết định: pkmax-bit chốt 15–16/12: "PM đề nghị, xưởng duyệt" (D1); % theo số chặng (C3); duyệt đề xuất B2–B5 sau khi đối chiếu QLCV1 (B6: QLCV1 không tự sinh việc kế toán); "ưu tiên vai kế toán"; Vạn Phú Thành tự gắn chặng; pipeline Mặc định gắn Thiết kế + Hợp đồng.
- Biết thêm: việc kế toán gắn bằng trigger trên `ban_ghi`, không sửa thân `chuyen_buoc` và 5 hàm chung. Người nhận phải có quyền chốt CRM thì mới ghi được khoản thu. MCP Stitch không đọc được màn của dự án Stitch kiểu mới (PROJECT_DESIGN), nên sinh màn vào dự án kiểu cũ "Hệ Thống ERP Quản Trị" và đặt `MCP_TOOL_TIMEOUT` 10 phút.
- Còn dở / tiếp theo: commit + PR (đụng quyền và tiền: soát phiên mới + Codex); áp 586 lên dev; danh sách "khoản thu thiếu mã giao dịch" (B2) cần chốt thêm trường và luật sổ thu; điều kiện qua chặng (A2) chờ chốt; luật "đủ tiền mới giao" chờ anh Hùng (K1).

## 16/12/2026 — Bảng việc kéo mã về đúng bảy tư tưởng (pkmax-bit, phiên Claude)
- Việc: đọc lại bản "Đồng bộ từ main2 sang QLCV-2" (20/11), đối chiếu 18 chỗ ngược NG-01…18 với mã tới migration 585, lập bảng việc.
- Đã đổi: thêm `docs/37-keo-ve-dung-tu-tuong.md` (chỉ tài liệu, không đổi mã).
- Vì sao / quyết định: pkmax-bit giao 16/12. Bảng là [đề xuất], chưa ai duyệt.
- Biết thêm: hôm nay 1 xong, 7 một phần, 10 còn nguyên. Phần lớn bản vá nằm ở chuỗi Móng 351–369 (PR #26) chưa gộp; 3xx chạy trước 400–585 nên gộp nguyên sẽ bị đè thân hàm âm thầm.
- Quyết định thêm (pkmax-bit 16/12): chuỗi Móng tách, viết lại. Khi bắt đầu làm thì thấy đội AI đã gộp PR #26 vào `main` lúc 10:22 cùng ngày, Móng đổi số thành 579–597. Không cần viết lại; docs/37 mục 0, 7 đã ghi.
- Biết thêm: 9 file migration chưa commit ở thư mục chính (579–587: trục chính dự án, kế toán theo chặng) **trùng số** với Móng trên `main`. Phải đổi sang 598 trở đi trước khi commit. Hai bên không cùng viết lại hàm nào (đã kiểm).
- Đã đổi số (16/12): 9 file đó thành **598–606** (số cũ + 19: 579→598 … 587→606), kèm file lui, test, chú thích trong mã và docs/36. Mục nhật ký "Trục chính dự án" bên dưới còn ghi số cũ. CSDL dev đã áp chúng dưới tên cũ: không áp lại.
- Gộp main (16/12): `viec/pkmax-bit` tua nhanh từ `c9a29dc` lên `d22ec1b`, giữ nguyên 90 file đang sửa dở. 4 file hai bên cùng đổi (`CLAUDE.md`, `backend/src/ai/congCu.js`, `backend/src/routes/banGhi.js`, `backend/tests/duAn.test.js`) áp lại bản sửa ở máy, không xung đột. Test sau gộp: backend 293/293, frontend 112/112 (`node --test`), SQL PGlite 301 đạt / 0 lỗi / 1 xfail (597, chờ pkmax-bit quyết `chuyen_buoc`) / 0 migration lỗi.
- Đối chiếu lần 2 trên main mới, ghi ở docs/37: 4 xong, 12 một phần, 2 còn nguyên (NG-03 mở lại kỳ lương, NG-05 lead từ kênh tự sang "thắng").
- Còn dở / tiếp theo: commit + PR trục chính (598–606); lô 1 docs/37 (NG-14 AI, NG-08 thẻ xưởng, NG-06 chuyển lead); trình anh Hùng tắt xoá nhật ký trên CSDL thật, đặc tả trục chính.

## 16/12/2026 — Thêm luật ghi nhật ký kiến thức (pkmax-bit)
- Việc: lập sổ này để thành viên dự án hiểu đang làm gì.
- Đã đổi: thêm `docs/nhat-ky.md`; thêm luật ở `CLAUDE.md` mục 4 và mục 5.
- Vì sao / quyết định: pkmax-bit giao 16/12 (phụ trách giai đoạn phát triển).
- Còn dở / tiếp theo: các việc trước 16/12 chưa ghi lại; tra `git log` và `docs/36-nhiem-vu-truc-chinh-du-an.md`.
