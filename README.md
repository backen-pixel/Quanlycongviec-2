# Quanlycongviec-2

Hệ thống quản trị nội bộ dùng chung cho **nhiều hệ sinh thái**. Bản viết lại từ `Quanlycongviec`, giữ
nguyên công nghệ, sửa các lỗi cấu trúc đã đo được (xem `docs/01-ke-hoach-nhan-vien.md`).

## Phân cấp

```
Hệ sinh thái (he_sinh_thai)              ← mỗi khách dùng hệ thống là một hệ sinh thái; cách ly tuyệt đối
 └─ Công ty (cong_ty)
     ├─ Phòng ban (phong_ban)            ← trục chức năng
     ├─ Khu vực  (khu_vuc)               ← trục địa điểm, ngang hàng phòng ban (một khu vực có nhiều phòng ban)
     └─ Chức danh (chuc_danh)
Nhân viên (nhan_vien) thuộc đúng 1 hệ sinh thái
 └─ Thành viên (thanh_vien): công ty + phòng ban + khu vực + chức danh + vai trò, có từ ngày / đến ngày
```

- **Cách ly hệ sinh thái nằm trong DB**, bằng khoá ngoại ghép `(…, he_sinh_thai_id)`: không dòng nào nối được
  nhân viên / công ty / khu vực của hai hệ sinh thái khác nhau, kể cả khi chạy bằng quyền cao nhất.
- **Quyền**: một hàm duy nhất `co_quyen(cong_ty, quyen)`; quyết định trên một người cụ thể đi qua `co_quyen_tren_nv()` → `trong_pham_vi()`.
  Mỗi ô ma trận có **phạm vi = cấp quản lý**: bản thân (Nhân viên) / nhóm mình quản lý / khu vực trong phòng ban / cả phòng ban / toàn công ty
  (migration 008, 020); quản trị HST trên cùng. Công ty dùng module nào (thay "khối" của QLCV1) ghi ở `cong_ty_module` (020).
  **Quyền riêng từng người** (022, `quyen_rieng`): thêm / bớt quyền so với vai trò theo (nhân viên, công ty) — chỉ quản lý HST đặt,
  ở bước 3 khi tạo nhân viên hoặc trong hồ sơ; vai Quản lý công ty không bị bớt. Mọi kiểm quyền đi qua `pham_vi_hieu_luc()`. Vai trò và ma trận quyền là dữ liệu **riêng cho từng hệ sinh
  thái** (`vai_tro`, `vai_tro_quyen`; HST mới tự chép bộ mẫu `vai_tro_mau`). **Quản trị hệ sinh thái** có toàn quyền mọi
  công ty trong hệ sinh thái của mình, là người duy nhất mở công ty mới và sửa ma trận quyền. Vai Quản trị không bị tước quyền.
- **Tài khoản**: nhân sự chỉ cấp / đặt lại mật khẩu / khoá được tài khoản của người không cao quyền hơn mình
  (`co_the_quan_ly_tai_khoan`) — chặn leo thang quyền. Mật khẩu tạm → `toi()` = null tới khi tự đổi (DB chặn, không chỉ ẩn màn).
- **Ẩn danh hoá** (NĐ 13/2023): `an_danh_hoa()` xoá dữ liệu định danh + lọc nhật ký cũ, giữ mã NV / lịch sử / lương.
- Lương, hợp đồng, CCCD, BHXH, mã số thuế, ngân hàng, địa chỉ, liên hệ khẩn cấp ở bảng riêng `nhan_vien_rieng_tu`,
  chỉ đọc / ghi qua `xem_rieng_tu()` / `ghi_rieng_tu()` — mỗi lần xem ghi nhật ký, nhật ký không chứa giá trị.

## Công nghệ (giống dự án cũ)

| | |
|---|---|
| Backend | Node ≥ 18, Express 5 (CommonJS), `@supabase/supabase-js`, zod, helmet, cors, morgan |
| Frontend | React 19 + Vite 6 + Tailwind v4, react-router-dom 7, axios, lucide-react — JavaScript (.jsx) |
| DB | Supabase PostgreSQL, RLS bật mọi bảng; migration SQL đánh số trong `database/` |
| Giao diện | Design system "Executive Precision" từ Stitch project `18388676327001986276` — `design/stitch-erp/DESIGN.md` + 10 màn tham chiếu. Token nằm ở `frontend/src/index.css` (`nut-chinh`, `o-nhap`, `the`…). Bám sát từng màn; khác bản Stitch: CCCD / ngân hàng / lương luôn bị che và ghi nhật ký khi xem, không có số liệu bịa (SLA, lời khen). Bản Stitch đầu (`design/stitch/`) chỉ còn để tham khảo |
| Tải lại thiết kế | `python -I scripts/stitch_tai.py 18388676327001986276 design/stitch-erp` |

**Khác dự án cũ một điểm cố ý:** API không dùng khoá service-role. Mỗi request mang token của người dùng xuống
Supabase, nên RLS + `co_quyen()` luôn chặn kể cả khi backend có lỗi. Khoá secret chỉ dùng ở 4 chỗ: `backend/scripts/`,
`routes/nhanVienTaiKhoan.js` + xoá tài khoản khi ẩn danh (Supabase Auth admin — kiểm quyền trước bằng token người gọi),
đăng ký workspace (`tao_workspace`) và ghi đăng nhập sai (`ghi_dang_nhap_sai`) — hai hàm này chỉ service_role gọi được.

## Chạy ở máy

```bash
cp .env.example .env            # điền SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, SUPABASE_SECRET_KEY, SUPABASE_DB_PASSWORD
npm --prefix backend install && npm --prefix frontend install
npm --prefix backend run dev    # API  http://localhost:4000
npm --prefix frontend run dev   # Web  http://localhost:5173  (proxy /api → 4000)
```

DB trống: chạy lần lượt `database/001…` → `028…` bằng psql, rồi `npm --prefix backend run seed:dev`
(tạo 2 hệ sinh thái thử; tài khoản ghi vào `TAI-KHOAN-THU.local.md`, không vào git).

## Kiểm

```bash
npm --prefix backend test                                              # đổi lỗi DB → HTTP
for t in database/tests/*.test.sql; do psql "<chuỗi kết nối>" -v ON_ERROR_STOP=1 -f $t; done   # 26 file, mỗi file tự ROLLBACK
# máy không có IPv6: host=aws-0-ap-southeast-2.pooler.supabase.com user=postgres.<project-ref>
# không cần CSDL: PGlite trong bộ nhớ áp database/0*.sql (bỏ *_rollback.sql) rồi chạy hết tests — cài một lần ngoài repo: npm i @electric-sql/pglite
PGLITE_DIR=<thư mục có node_modules> node scripts/test-sql-pglite.mjs [--max NNN] [--tests 008,048] [--fresh]
```

## Màn hình (bám Stitch "Hệ Thống ERP Quản Trị")

Đăng nhập · Quên / đặt lại mật khẩu · Đăng ký Workspace · App Hub & Tổng quan · Danh sách nhân viên (thống kê, lọc, sắp xếp,
xem nhanh, nhập / xuất CSV, thao tác hàng loạt) · Hồ sơ 360° (thông tin, hợp đồng & lương bị che + ghi nhật ký khi xem,
phân quyền, quá trình công tác, chuyển phòng ban, cấp / đặt lại / khoá tài khoản, xuất PDF) · Thêm mới nhân sự (wizard 4 bước)
· Danh mục chức danh · Sơ đồ tổ chức · Phân quyền & Vai trò (ma trận) · Nhật ký truy cập · Cấu hình công ty.
· **Quy trình liên module** (canvas kéo thả kiểu Dify, `@xyflow/react`): danh mục module theo HST (CRM, Sản xuất, LĐVC có sẵn + module tự tạo,
mỗi module có giai đoạn), nối giai đoạn của module này sang module khác qua nút Điều kiện / Duyệt / Thông báo (kèm email) / Chờ – hẹn giờ /
Cập nhật việc / Ghi chú, tự lưu nháp, kiểm tra luật trong DB (`kiem_tra_luong`), phát hành thành phiên bản bất biến (migration 009).
Bản ghi chạy theo luồng (023); nút Chờ và email đi qua hàng đợi `luong_viec`, backend có **thợ chạy nền** (`backend/src/luong/thoChayNen.js`,
~15 giây / lượt, cần `SUPABASE_SECRET_KEY`; email cần `SMTP_URL`). Mọi bước chạy ghi `luong_nhat_ky`: xem ở chi tiết việc
("Nhật ký quy trình") và nút "Lần chạy" trên canvas (migration 025, kế hoạch các nút kết nối ở docs/08).
· **Thuế TNCN & lương vùng** (migration 010): biểu thuế, giảm trừ gia cảnh, lương tối thiểu vùng là dữ liệu có ngày hiệu lực
(2020: 7 bậc, 11tr/4,4tr · từ 2026: 5 bậc, 15,5tr/6,2tr · NĐ 74/2024 và NĐ 293/2025); gán vùng cho công ty / khu vực;
hồ sơ thuế + người phụ thuộc trong hồ sơ nhân viên (quyền `nhan_vien.xem_rieng_tu`, chỉ qua hàm, mỗi lần xem ghi nhật ký,
một người phụ thuộc không giảm trừ cho hai người cùng lúc); `tinh_thue_tncn()` tính thử một tháng. Luật đổi → thêm dòng `tu_ngay` mới bằng migration.
· **Nghỉ phép & bảng lương** (migration 011): lịch làm việc theo công ty (DB chặn > 10 giờ/ngày, > 48 giờ/tuần), ngày lễ theo công ty
(công ty mới tự có lễ 2026, gồm 24/11), nhân viên tự gửi đơn nghỉ — DB đếm ngày theo lịch, bỏ cuối tuần / lễ, giữ quỹ phép năm (Điều 113–114),
người có `nghi_phep.duyet` trong phạm vi duyệt (không tự duyệt). Bảng lương tháng: lương theo công − nghỉ không lương → BH NLĐ
(trần 20 × lương cơ sở / 20 × lương tối thiểu vùng, không đóng khi nghỉ không lương ≥ 14 ngày) → thuế TNCN → thực lĩnh; chốt kỳ để khoá,
nhân viên xem phiếu của mình; bảng lương chỉ qua hàm, mở bảng ghi nhật ký. Chưa có chấm công / tăng ca.
· **Cập nhật pháp lý lương** (migration 012, tra ngày 16/11/2026): NĐ 253/2026 — khấu trừ 10% khi trả từ 5 triệu/lần, ăn giữa ca miễn thuế
đến 1,2 triệu, hưu trí tự nguyện trừ đến 3 triệu (từ 1/7/2026); tách quỹ TNLĐ-BNN 0,5% (công ty được duyệt 0,3% thì chọn ở trang Thuế, BH & Lương vùng);
đoàn phí 0,5% cho đoàn viên (tối đa 10% lương cơ sở); lao động nước ngoài không đóng BHTN. Dự thảo TNLĐ 0,3% chung từ 1/1/2027 chưa ban hành nên chưa đưa vào.
· **Lịch nghỉ** (migration 013–014): trang Nghỉ phép có lịch tháng + lịch nhỏ chọn khoảng ngày (đếm công dự kiến theo lịch làm việc, lễ);
mọi thành viên công ty thấy đồng nghiệp vắng ngày nào (hàm `lich_vang`: chỉ tên + ngày, không loại nghỉ / lý do). Ngày lễ mẫu 2027 theo TB 11483/TB-BNV
(Tết 04–10/02/2027), chép cho công ty chưa có lễ 2027.
· **Khung module** (migration 015, bước Q2): bảng bản ghi chung `ban_ghi` cho CRM / Sản xuất / LĐVC (và module tự tạo sau này);
mỗi module 7 quyền `<module>.xem|xem_nhay_cam|tao|sua|chuyen_buoc|chot|huy` có phạm vi (mình phụ trách / tham gia / phòng ban / khu vực / công ty).
Trang `/m/<mã module>`: Kanban (kéo thả, tạo nhanh, vùng Thắng/Huỷ khi kéo), Danh sách, Hoạt động (theo hạn); thẻ chi tiết có thanh giai đoạn,
dòng thời gian (bình luận, đổi giai đoạn, sửa). Giá trị tiền chỉ qua hàm, xem là ghi nhật ký. Chưa có: bàn giao theo luồng, trường tuỳ chỉnh, xuất Excel.
· **Chat realtime** (migration 017): bong bóng chat góc phải (điện thoại: toàn màn hình) — 1-1, nhóm, phòng ban (thành viên = người đang thuộc phòng);
gửi qua hàm SQL, nhận tức thì qua Supabase Realtime kênh riêng `nv:<id>` (quyền vào kênh kiểm trong DB), đang soạn, online, chưa đọc, đã xem.
Quản trị không đọc được chat người khác. Lưu ý: client Realtime phải truyền `accessToken` (xem `frontend/src/lib/chat.jsx`).
  Migration 018–019 bổ sung như QLCV cũ: gửi tệp / ảnh (bucket riêng tư `chat`, chỉ thành viên đọc / tải lên, tối đa 20 MB, 10 tệp / tin),
  trả lời trích dẫn, cảm xúc, thu hồi, @nhắc tên, ghim (5 tin), chuyển tiếp (chép tệp sang cuộc trò chuyện đích), thêm / mời ra / rời / đổi tên nhóm
  (tin hệ thống), tìm trong cuộc trò chuyện, thông báo trình duyệt + tiếng báo. Chưa có: gọi thoại / video, thông báo đẩy điện thoại.
· **Phân hệ** (`frontend/src/lib/phanHe.js`): Nhân sự · CRM / Sản xuất / Lắp đặt (module nghiệp vụ) · Hệ thống — mỗi phân hệ có thanh bên,
nút dưới đáy điện thoại và bảng "Thêm" riêng; phân hệ đang mở suy ra từ URL (mỗi phân hệ sở hữu một nhóm đường dẫn), không lưu trạng thái.
Thêm trang mới: khai báo đường dẫn + mục menu trong `phanHe.js`, và mô tả màn trong `backend/src/ai/kien-thuc/huong-dan.json`
(thiếu thì `npm test` ở backend đỏ).
Mục chưa có phân hệ (Chấm công, SSO, 2FA, tài sản) hiện đúng chỗ như Stitch nhưng ghi "Sắp có" / "Chưa bật".
· **Báo cáo hằng ngày** (migration 027, `routes/baoCaoNgay.js`, trang `/bao-cao-ngay`, chuyển từ QLCV cũ): mỗi người mỗi ngày làm việc một phiếu theo
mẫu của vai trò (mẫu đặt theo công ty, người có "Sửa cơ cấu tổ chức" soạn; gợi ý mục từ giai đoạn module). I–II Công việc: dòng gắn module do hệ thống
đếm — kế hoạch = việc mình phụ trách chưa xong đã tới hạn, kết quả = việc mình chuyển vào giai đoạn / tạo mới / tương tác trong ngày — tạm tính khi
xem, **chốt** theo giờ của mẫu (mặc định 08:00 / 16:45) bởi thợ chạy nền; dòng khác tự điền. III Mài dao, IV Đề xuất tự điền. Sửa được hôm nay và
hôm qua. Bỏ qua ngày nghỉ tuần, ngày lễ, nghỉ phép cả ngày đã duyệt. Quản lý (quyền mới `bao_cao_ngay.xem`, theo phạm vi 6 cấp) xem cả nhóm,
% đạt, nhận xét (báo qua chuông).
· **Trợ lý AI — giai đoạn 1–2, chỉ đọc** (migration 024, `backend/src/ai/`, `routes/ai.js`): mục "Trợ lý AI" trong bong bóng chat.
Claude (mặc định `claude-opus-5-5`, đổi bằng `AI_MO_HINH`) gọi 9 công cụ đọc — tìm nhân viên, việc của tôi, tìm việc, lịch nghỉ,
phép của tôi, việc chờ duyệt, cơ cấu tổ chức, hướng dẫn "làm X ở đâu" (thẻ "Dẫn tôi tới" chiếu sáng nút `data-huong-dan`),
việc đang mở — **bằng token của người hỏi** (RLS + phân quyền áp như web; không lương / tiền / CCCD / SĐT).
Trong chi tiết việc: nút ✨ Tóm tắt và nút soạn bình luận (`POST /api/ai/viet`) — chỉ điền vào ô, người dùng tự gửi.
· **Cổng MCP — hỏi QLCV2 từ Claude** (`backend/src/mcp/congMcp.js`): `POST /mcp` (Streamable HTTP, không giữ phiên), cùng bộ công cụ chỉ đọc
của Trợ lý AI + `ds_cong_ty`, `chi_tiet_viec`; mỗi lượt gọi ghi `ai_su_dung` (mo_hinh `mcp`). Đăng nhập OAuth 2.1 với **Supabase Auth làm máy chủ
uỷ quyền**: token là JWT của chính người dùng → RLS + phân quyền áp như web. Token OAuth (có `client_id`) bị chặn ở mọi `/api` (có ghi), và **ngay trong DB** (migration 026: hàm `kiem_token_ung_dung` chạy trước mọi request PostgREST, chỉ cho qua khi có khoá cổng MCP mà chỉ backend biết) — cầm token gọi thẳng Supabase cũng không đọc / ghi được; token đó cũng không vào được kênh realtime (028 — kênh `nv:` mang tin nhắn chat). AI / MCP đọc việc qua `chi_tiet_ban_ghi(id, p_khong_tien => true)`: không đọc tiền, không ghi nhật ký xem giá trị.
Web: trang đồng ý `/oauth/consent`, trang `/ket-noi` (địa chỉ MCP, cách thêm vào Claude, thu hồi ứng dụng — menu tài khoản → Kết nối Claude).
**Bật một lần trên Supabase** (Authentication → OAuth Server): bật OAuth 2.1 server, *Authorization Path* = `/oauth/consent`, bật dynamic client
registration; *Site URL* (URL Configuration) = địa chỉ web. claude.ai cần địa chỉ HTTPS công khai (reverse proxy chuyển `/mcp`, `/.well-known/*`
sang API như `vite.config.js`); Claude Code thử được ngay ở máy: `claude mcp add --transport http qlcv2 http://localhost:5173/mcp`.
Bật / tắt và hạn mức token tháng theo công ty ở Cấu hình công ty; mỗi lượt ghi sổ `ai_su_dung`; mỗi người tối đa 20 lượt / phút.
Cần `ANTHROPIC_API_KEY` trong `.env` máy chủ (trống = AI tắt). Kiểm chất lượng (tốn tiền thật):
`node backend/scripts/ai-danh-gia.js <email thử> <mật khẩu> "<tên công ty>"` — bộ câu hỏi ở `backend/scripts/ai-cau-hoi.json`.

**Cần cấu hình Supabase trước khi dùng thật:** SMTP riêng (thư xác nhận đăng ký, quên mật khẩu — SMTP mặc định chỉ gửi
tới thành viên team) và thêm `http://localhost:5173/**` (hoặc tên miền thật) vào Auth → URL Configuration → Redirect URLs.

## Quy ước

- Migration đã chạy thì không sửa — thêm file số mới.
- Tên bảng, cột, hàm, biến: tiếng Việt không dấu. Chữ trên giao diện: tiếng Việt có dấu.
- Một file màn hình ≤ 400 dòng.
- Không commit `.env`, `*.local.*`, `backup/`.
- Nhánh git: `main` + nhánh của cộng tác viên, tên luôn bắt đầu bằng tài khoản GitHub (`viec/<tai-khoan>`, thêm `viec/<tai-khoan>-<viec>` khi cần chạy song song); gộp PR xong xoá nhánh phụ ngay — xem `docs/06-quy-tac-nhanh-git.md`.
- CI GitHub: **tạm tắt trong giai đoạn dev** (chạy test SQL / backend / build ở máy, ghi kết quả vào PR); bật lại khi gần xong dự án — xem `docs/06-quy-tac-nhanh-git.md`.
