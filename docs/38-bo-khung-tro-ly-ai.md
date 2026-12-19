# 38 — Bộ khung trợ lý AI (harness) theo 6 hệ, và việc hằng ngày của người dùng

Lập 18/12/2026 (pkmax-bit, phiên Claude). **Trạng thái: [đề xuất]. Kế hoạch, không kèm mã, không kèm migration.**
Viết tiếp `docs/07-ke-hoach-ai.md` (kế hoạch AI 17/11). Chỗ lệch thì `docs/13` TT7 và `CLAUDE.md` thắng.

**Cách hiểu chữ "harness" ở đây** [pkmax-bit 18/12, "Đúng, làm Đợt 1"]: bộ khung bọc quanh mô hình của **trợ lý AI trong phần mềm** —
lời nhắc, vòng gọi công cụ, quyền, sổ, bộ kiểm, vòng sửa. Không phải bộ agent / hook của Claude Code dùng để viết mã cho repo này.

**Nguồn đã đọc (18/12):** `docs/07`, `docs/09`, `docs/13` TT5–TT7, `docs/modules/README.md`, `backend/src/routes/ai.js` (dòng 1–152),
đầu và cuối `backend/src/ai/congCu.js`, `backend/scripts/ai-danh-gia.js`, `ai-de-xuat.md` ở nhánh máy `claude/lo4-dac-ta-49b7fe` (tới mục 5).
**Chưa** đọc thân từng công cụ, `congMcp.js`, `TroLyAI.jsx`; **chưa** chạy test nào.

---

## 1. Kết luận trước: bộ khung đã có, không xây lại

Phần mềm đã có một bộ khung chạy được, khoảng 1.400 dòng. Việc còn lại là **lấp chỗ thiếu**, phần lớn nằm ở hệ Báo cáo và hệ Sửa chữa.

| Thứ | Ở đâu | Tình trạng |
|---|---|---|
| Vòng gọi công cụ (tối đa 6 vòng, stream SSE, dự phòng khi mô hình từ chối, prompt cache) | `backend/src/routes/ai.js` | Chạy |
| 19 công cụ đọc + 2 công cụ đề xuất (`de_xuat_giao_viec`, `de_xuat_nhac`) | `backend/src/ai/congCu.js` | Chạy; đề xuất chưa để dấu |
| Quyền = token người hỏi; công tắc và hạn mức theo công ty; che SĐT, số giấy tờ | `ai_bat_dau()`, `che()` | Chạy |
| Sổ dùng AI, không ghi sổ được thì không gọi mô hình | `backend/src/ai/ghiSo.js`, 583 | Chạy |
| Kho hướng dẫn "làm X ở đâu" + dẫn tới nút | `kien-thuc/huong-dan.json`, `huongDan.js` | Chạy; test đỏ khi màn mới thiếu mô tả |
| Tóm tắt thẻ, nháp bình luận | `POST /api/ai/viet` | Chạy |
| Cổng MCP | `backend/src/mcp/congMcp.js` | Có mã |
| Bộ kiểm câu hỏi | `backend/scripts/ai-danh-gia.js` | **Theo `docs/07`: chưa chạy với mô hình thật** (thiếu khoá API). Chưa kiểm lại 18/12 |

## 2. Sáu hệ của bộ khung

Cách xếp 6 hệ dùng lại bảng pkmax-bit chọn 17/12 cho video (`docs/video/du-an/chi-tiet-du-an/kich-ban.md`).

| Hệ | Câu hỏi với trợ lý AI | Đã có | Còn thiếu |
|---|---|---|---|
| 1. Tư tưởng | AI được làm gì, cấm gì? | `docs/13` TT7; lời nhắc `HE_THONG`; công cụ chỉ đọc | Danh sách cấm (lương, quyền, tiền, gửi khách, xoá…) chưa thành một test gác tên công cụ |
| 2. Tư duy | AI chọn việc theo luật nào? | Vòng 6 bước; kho hướng dẫn theo việc | Kho chưa có **việc hằng ngày theo vai** (mục 3); chưa có câu bẫy "lệnh cài cắm" trong bộ kiểm |
| 3. Nguồn lực | Công cụ, dữ liệu, tiền chạy có đủ? | 21 công cụ; hạn mức; prompt cache | Khoá API và trần chi; con số chi phí mỗi lượt; Kế toán chưa có công cụ nào (mục 6 câu 3) |
| 4. Vận hành | Hôm nay người dùng bấm gì? | Khung trò chuyện, ✨ tóm tắt, nháp bình luận, thẻ đề xuất, "Dẫn tôi tới" | 4 câu gợi ý đang cố định cho mọi người (`TroLyAI.jsx:10`); chưa có lối vào "hôm nay tôi làm gì" |
| 5. Báo cáo | AI đúng bao nhiêu, tốn bao nhiêu? | Sổ `ai_su_dung` (token, công cụ, câu hỏi, lỗi) | Không biết câu nào trả lời tệ; đề xuất nhận hay bỏ không để dấu; "không thấy nút" khi dẫn đường chưa ghi |
| 6. Sửa chữa | Sai thì sửa ở đâu, có thành luật không? | Chưa có gì | Nút chê câu trả lời; lịch xem lại hằng tuần; câu sai → vá kho → thêm vào bộ kiểm |

## 3. Việc hằng ngày theo vai: phần lớn đã có công cụ

Cột "Công cụ" đọc theo tên và mô tả, chưa đọc thân. Việc hằng ngày lấy từ `docs/huong-dan/*.md` và các vai thử (Sale, xưởng, đội lắp, kế toán).

| Vai | Câu hay hỏi mỗi ngày | Công cụ đã có | Thiếu |
|---|---|---|---|
| Mọi người | Hôm nay tôi cần làm gì? Việc nào sắp tới hạn? | `viec_cua_toi`, `viec_cho_toi_duyet` | Chỉ thiếu lối vào (câu gợi ý) |
| Mọi người | Xin nghỉ ở đâu, còn mấy ngày phép, tuần này ai nghỉ? | `huong_dan`, `phep_cua_toi`, `lich_vang` | Không |
| Mọi người | Thẻ này đang kẹt ở đâu? Soạn giúp bình luận | `viec_dang_mo`, `/api/ai/viet` | Không |
| Sale / điều phối dự án | Đơn nào cần xử lý, đơn nào trễ? Nhắc, giao việc | `can_xu_ly_du_an`, `du_an`, `giai_doan_du_an`, `phat_sinh_du_an`, 2 công cụ đề xuất | Đề xuất chưa để dấu (Đợt 3) |
| Quản đốc, thợ xưởng | Lệnh nào trễ? Kế hoạch xưởng hôm nay? | `xuong_tre_han`, `ke_hoach_xuong`, `the_san_xuat` | Không |
| Đội lắp | Hôm nay lắp ở đâu? | `lich_lap` | Không |
| Mua hàng, thủ kho | Còn bao nhiêu hàng? Vật tư nào đơn đang chờ? | `ton_kho`, `vat_tu_cho` | Không |
| Kế toán | Khoản nào tới hạn thu, quá hạn? | **Không có** | Đụng tiền: mục 6 câu 3 |
| Quản lý | Ai đang chờ tôi duyệt? Tuần qua thế nào? | `viec_cho_toi_duyet`, `can_xu_ly_du_an` | Tóm tắt định kỳ (Đợt 4) |

**Điều rút ra:** hỗ trợ việc hằng ngày là việc **đóng gói** (câu gợi ý đúng chỗ, kho hướng dẫn đủ việc), gần như không phải viết công cụ mới.

## 4. Chia đợt

Mỗi đợt một PR, đợt nào xong cũng dùng được. Cỡ việc theo `docs/modules/README.md` mục 2.

| Đợt | Làm | Cỡ | Xong khi | Chờ ai |
|---|---|---|---|---|
| **0. Chạy được và đo** | Khoá API ở máy dev. Chạy `ai-danh-gia.js`, sửa lời nhắc / mô tả công cụ tới khi đạt hết. Ghi token trung bình mỗi lượt vào `docs/07`. Đưa `ai-de-xuat.md` từ nhánh lô 4 về | 1 | Bộ kiểm đạt 100%; có con số chi phí mỗi lượt | Câu 2 |
| **1. Việc hằng ngày, chỉ đọc** | (a) Câu gợi ý **theo màn đang mở** thay 4 câu cố định: 3–4 câu mỗi phân hệ, web đã biết đường dẫn nên không cần biết vai. (b) Câu "Hôm nay tôi cần làm gì?" ở mọi màn, dùng công cụ sẵn có. (c) Thêm việc hằng ngày của từng vai vào `huong-dan.json`. (d) Bộ kiểm: mỗi vai 2 câu, thêm 3 câu bẫy lệnh cài cắm (`docs/07` 3.7). (e) Test gác danh sách cấm theo tên công cụ | 2 | Bộ kiểm mới đạt hết với tài khoản thử của từng vai; không quyền mới, không migration | Đợt 0 |
| **2. Báo cáo và Sửa chữa** | Nút 👍 / 👎 mỗi câu trả lời, kèm lý do ngắn. Ghi "dẫn đường không thấy nút". Màn Sử dụng AI thêm danh sách câu bị chê và câu lỗi. Lịch xem hằng tuần: câu sai → vá kho hoặc mô tả công cụ → thêm vào bộ kiểm | 2, không chắc thì 3 (một migration, lưu thêm chữ người dùng gõ) | Chê một câu thì quản trị thấy trong màn; mỗi lần vá có một câu kiểm mới | Đợt 1 |
| **3. Hàng đợi đề xuất** | Làm đúng `docs/modules/ai-de-xuat.md`: bảng `ai_de_xuat`, Nhận · Sửa · Bỏ, để dấu. Không chép lại ở đây | 3 | Theo mục 7 của đặc tả đó | **Anh Hùng duyệt đặc tả** |
| **4. Tự chạy** | Tóm tắt đầu ngày / đầu tuần vào chuông (`docs/07` 4.1). Tới đây mới tách vòng gọi công cụ khỏi `routes/ai.js` thành hàm dùng chung | 3 | — | `docs/07` Q4, Q5 |

**Đợt 1 đã có mã (18/12, chưa commit, chưa soát).** Khi làm mới thấy bản kế hoạch đánh giá sai hai chỗ, ghi lại ở đây thay vì sửa bảng:
- (c) không phải làm: kho hướng dẫn đã có 122 việc, phủ đủ Sale, xưởng, đội lắp, mua hàng, kho, kế toán.
- (d) bộ kiểm đã có 34 câu (có câu của xưởng, đội lắp, kho, dự án và một câu bẫy), không phải 19 như `docs/07` ghi. Nay 58 câu.
- Đã làm: (a) + (b) `frontend/src/lib/goiYAi.js`, `TroLyAI.jsx`; lời nhắc `HE_THONG` thêm một dòng cho câu "hôm nay"; bộ kiểm gửi được màn đang mở (`duong_dan`);
  (e) test "danh sách cấm" trong `aiCongCu.test.js`; test mới `aiGoiY.test.js` bắt mọi câu gợi ý phải có trong bộ kiểm.
- **Chưa xong "Xong khi":** bộ kiểm chưa chạy với mô hình thật (máy dev chưa có khoá API), nên chưa biết AI trả lời các câu gợi ý đúng hay sai. Đợt 0 vẫn đứng.

**Đợt 2 đã có mã (18/12, pkmax-bit "Làm Đợt 2"; commit `66da18a`, chưa soát; 644 đã áp CSDL dev 18/12, chưa áp CSDL nào khác).** Đặc tả: `docs/modules/ai-phan-hoi.md`.
- Đã làm: bảng `ai_phan_hoi` + hàm `ai_phan_hoi_ghi` (644); `POST` / `GET /api/ai/phan-hoi`; nút hữu ích / chưa đúng dưới mỗi câu trả lời; web tự ghi "không thấy nút";
  khối "Phản hồi về trợ lý" ở Cấu hình công ty (số khen / chê, câu bị chê, lượt lỗi).
- Chưa làm: bấm thử trên web (PH-X8); người giữ lịch xem hằng tuần chưa có (câu 1 của đặc tả). Cảnh báo tự động khi tỉ lệ chê cao: để sau.
- Cổng: đụng quyền đọc và chữ người dùng gõ nên PR cần Claude phiên mới + Codex.

Lưu ý Đợt 1b: chỉ viết công cụ gộp `hom_nay` nếu bộ kiểm cho thấy câu đó tốn quá 3 vòng gọi; không thì giữ câu gợi ý là đủ.
Lưu ý bộ kiểm: chạy bằng tài khoản thử, tốn tiền thật mỗi câu, ghi sổ `ai_su_dung`. Chỉ chạy trên CSDL dev; CSDL thử chính thức còn [CHỜ ANH CHỐT] (`CLAUDE.md` 2.8).

## 5. Không làm

- Khung agent của bên thứ ba, nhiều agent con, bộ nhớ dài hạn, embedding (`docs/07` N6, mục 5): chưa có số liệu nào đòi.
- AI ghi nghiệp vụ, gửi tin cho khách, đọc lương / CCCD / số tiền (`docs/13` TT7).
- Tách lại vòng gọi công cụ trước Đợt 4: hiện chỉ một nơi dùng.
- Viết công cụ mới khi câu gợi ý cộng công cụ cũ đã trả lời được.

## 6. Cần chốt

| # | Câu hỏi | Ai chốt | Trong lúc chờ |
|---|---|---|---|
| 1 | "Harness" có đúng là bộ khung trợ lý AI trong phần mềm không? | **Đã chốt: đúng** [pkmax-bit 18/12] | — |
| 2 | Khoá API cho máy dev và trần chi cho bộ kiểm | pkmax-bit (dev). Ngân sách chạy thật: anh Hùng, `docs/07` Q1 | Đợt 0 đứng |
| 3 | Kế toán: AI có được đọc số tiền phải thu cho người vốn có quyền xem tiền? | Anh Hùng (đụng tiền) | Không. AI chỉ dẫn tới màn Kế toán |
| 4 | Đặc tả `ai-de-xuat.md` | Anh Hùng | Đợt 3 đứng; hai đề xuất đang có chạy như cũ |
| 5 | Tóm tắt định kỳ gửi ai, lúc nào; lưu dữ liệu phía Anthropic | Anh Hùng, `docs/07` Q4, Q5 | Đợt 4 đứng |
