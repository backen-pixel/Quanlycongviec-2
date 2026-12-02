# 25 — Còn thiếu để hoàn thành CRM, Sản xuất, Lắp đặt – VC, MCP, AI, Hướng dẫn

Lập 01/12/2026. **Trạng thái: [đề xuất]**, chưa ai duyệt. Thứ tự ở mục 7 cũng là đề xuất.

**Nguồn:**
- Đối chiếu QLCV1 (`origin/main`, khoảng 199 trang, 247 đường dẫn) với QLCV-2. QLCV-2 tính cả phần chưa commit trên nhánh `viec/pkmax-bit`, tức migration 291–296: 38 đường dẫn, 7 module.
- Chạy lại một đơn thật đã hoàn thành của QLCV1 (tủ bếp, 43 sự kiện) trên PGlite: [docs/24](24-bai-hoc-hanh-trinh-khach-qlcv1.md) và mục 6 dưới đây.

**Phạm vi:** chỉ 6 mảng. Kế toán, Drive, Đào tạo, Platform SaaS và app di động để tài liệu khác.

**Lưu ý:**
- **Sản xuất: chưa xây thêm** khi anh chưa duyệt đặc tả v0.3 (CLAUDE.md 2.1). Mục 2 chỉ là danh sách việc, chưa phải lệnh làm.
- Việc đụng tiền, quyền hoặc dữ liệu khách: thêm Codex 0 CHẶN (CLAUDE.md 2.5).
- Việc thêm kênh đưa dữ liệu ra ngoài một công ty: phải kèm test chéo công ty.

Mức: **P1** = chặn chạy thật hoặc dùng hằng ngày · **P2** = nên có trước khi bỏ QLCV1 · **P3** = để sau.

---

## 1. CRM

**Đã có:**
- 3 pipeline Lead / Deal / Khách: Kanban, Danh sách, Lịch, Hoạt động.
- Chi tiết thẻ có 8 tab.
- Giao việc, Khách hàng (gộp trùng, mã số thuế, công nợ).
- Báo giá → Đơn → Hoá đơn, thu tiền, in PDF, nhập Excel.
- Hàng hoá, Báo cáo (tổng hợp, theo nhân viên, rủi ro, tổ chức), KPI trong module, Theo dõi hạn & chăm sóc, Báo cáo ngày CRM.
- Hộp thư Facebook / Zalo.
- Cài đặt: pipeline theo công ty / khu vực / phân loại, bộ việc, hạn, người mặc định, lý do thua, trường, nhãn, số chặn.

| # | Việc còn thiếu | QLCV1 có ở | Mức | Ghi chú |
|---|---|---|---|---|
| C1 | Thùng rác: xem thẻ đã xoá, khôi phục (CRM, Sản xuất, Lắp đặt) | /admin/trash | P1 | Hiện xoá có lý do nhưng không có chỗ xem lại |
| C2 | Xoá việc, xoá tệp phải để vết trong nhật ký | — | P1 | Gặp khi chạy lại đơn thật (bước 14) |
| C3 | Việc CRM còn mở khi deal đã xong: nhắc, hoặc đóng hàng loạt có xác nhận | Đóng tay hàng loạt | P1 | Đơn thật: 19 việc còn mở lúc Hoàn thành |
| C4 | Hạn gốc bất biến; "Gia hạn" (bên gây trễ + lý do) ở mọi chỗ đổi hạn, kể cả kéo thẻ và sửa hàng loạt | Lý do dời hạn | P1 | 296 mới làm ở chi tiết thẻ. Cột `han_goc` còn là đề xuất (docs/13 TT4) |
| C5 | Deal sang Thua hoặc bị xoá thì thẻ Sản xuất / Lắp đặt được báo và dừng ("huỷ lan xuống") | Không có (lỗ) | P1 | docs/24 mục 6 |
| C6 | Đường tự chuyển sang "thắng" phải kiểm việc chặn; Thắng → mở lại → Thắng không cộng KPI hai lần | — | P1 | docs/16:17, docs/16:32 |
| C7 | Hạn tiếp nhận lead và tự chia lại khi quá hạn | — | P2 | docs/24 mục 6 |
| C8 | Facebook: Lead Ads, bình luận, phân tích, hiệu quả chiến dịch quảng cáo | /crm/facebook (các tab) | P2 | Có cả trong MCP của QLCV1 |
| C9 | Link chia sẻ ảnh / tệp cho khách (có hạn, thu hồi được) | /s/:token | P2 | Kênh ra ngoài → test chéo công ty bắt buộc |
| C10 | Sự cố sau bán làm giảm tiền (trừ tiền, giảm giá) | Bình luận tay | P2 | Đơn thật dòng 39. Đụng tiền |
| C11 | Hoá đơn điện tử MISA, gửi email hoá đơn | /settings/misa | P2 | Đụng tiền |
| C12 | KPI riêng tủ bếp: Sales Admin, Deal, target nhân viên, soát lead nhảy cóc, KPI giám đốc theo đơn | /crm/kpi/* | P2 | Luật KPI hai số chờ anh (TT4 mục 6) |
| C13 | Kiểu xem Planner / Deadline / Bình luận trên Kanban | /crm/dashboard | P3 | Giao việc đã có xem theo hạn |
| C14 | Hành trình lead dạng sơ đồ; Nhóm ngành; gom cột cho báo cáo deal | /crm/lead-journey, /crm/categories | P3 | |
| C15 | Ghi âm cuộc gọi, chuyển văn bản, gắn deal | /tools/voice-recordings | P3 | Giọng khách là dữ liệu khách → trình anh |

## 2. Sản xuất (chưa xây khi chưa duyệt v0.3)

**Đã có:**
- Kanban, Tổng quan xưởng, Kế hoạch sản xuất 14 ngày theo sức làm.
- Chi tiết thẻ: tiếp nhận, hạng mục, vật tư, lịch công đoạn, dải mốc hạn.
- Đơn phát sinh (Sale tạo từ deal, 296), đặt xưởng khác, đổi xưởng / loại khi chưa tiếp nhận (295).
- Cài đặt: pipeline và bộ việc theo phân loại, bàn giao, thành viên dự án.

| # | Việc còn thiếu | QLCV1 có ở | Mức | Ghi chú |
|---|---|---|---|---|
| S1 | Nhắc hạn thẻ Sản xuất / Lắp đặt theo lịch lùi từ ngày lắp | Nhắc theo cột | P1 | **Đã làm (404):** `nhac_han_crm` nhắc cả thẻ Sản xuất / Lắp đặt, quá hạn thì báo thêm Sale phụ trách deal; Sale nhắc tay được thẻ công ty khác (`nhac_chuoi`) |
| S2 | Cột bắt đầu chưa đặt "số ngày trước lắp" thì hạn SX = hạn deal → cảnh báo ở Cài đặt | — | P2 | Thấy khi chạy lại đơn thật |
| S3 | Gửi duyệt bản vẽ trước khi sản xuất (Sale / thiết kế duyệt) | /sx/approvals, tab Gửi duyệt | P2 | Cần quyết: dùng quy trình chung hay nút riêng |
| S4 | Tiến độ đặt xưởng ngoài: bước hiện tại, số ngày đứng yên | /sx/dat-xuong | P2 | |
| S5 | Chuyển công ty thẻ SX còn sót việc của xưởng cũ; khôi phục thẻ SX cũ sau khi bàn giao lại thì không nối | — | P2 | Lỗ đã biết khi thử bàn giao nhầm |
| S6 | Đổi ngày lắp không tới thẻ Lắp đặt của đơn phát sinh (xa 3 bậc) | — | P3 | |
| S7 | Tính vật tư / giá từ kích thước hoặc cutlist 3D | /calc, /calc/import-3d | P3 | Lớn, cần đặc tả riêng |

## 3. Lắp đặt – Vận chuyển

**Đã có:**
- Kanban: tiếp nhận, ngày giao (296 chặn ngày đã qua), cổng giao hàng (ghi đè có lý do), nghiệm thu, sự cố.
- Lịch lắp tuần.
- Kế hoạch VC/LĐ lập từ deal.

| # | Việc còn thiếu | QLCV1 có ở | Mức | Ghi chú |
|---|---|---|---|---|
| L1 | Ngày lắp thực tế và kết quả nghiệm thu (ảnh, biên bản, khách ký) | Trống ở đơn thật | P1 | Cần để đo "giữ lời" (TT4 mục 5) |
| L2 | Quản lý đội lắp: đội, người, chọn đội khi xếp lịch | /vc/teams | P2 | Hiện chỉ có vai "đội lắp" |
| L3 | Thẻ Lắp đặt chưa ai xác nhận / tiếp nhận lâu → nhắc | — | P2 | Đơn thật: đơn vị lắp không bao giờ xác nhận |
| L4 | Lịch lấy hàng – lắp dài ngày, theo xưởng và đơn vị lắp | /vc/events/schedule (45 ngày) | P2 | Đã có lịch tuần và lịch tổng 35 ngày ở Dự án |
| L5 | Luật cổng giao hàng: docs/13 ghi "không xét tiền", migration 262 lại chặn khi chưa thu đủ | — | P1 | **[CHỜ ANH CHỐT]** (docs/24 mục 6) |
| L6 | Bảo hành sau lắp (gốc dự án tới hết bảo hành) | — | P3 | TT3; B6 đang "Sắp có" |

## 4. MCP (hỏi QLCV-2 từ Claude)

**QLCV1:**
- Mỗi công ty một khoá API.
- Khoảng 40 công cụ báo cáo CRM: tổng quan tổ chức, phễu theo cột, nguồn lead, lead kẹt, rủi ro, hoạt động nhân viên, chi tiết lead / báo giá / đơn / hoá đơn.
- Cổng `<module>_api_get` cho các module khác.

**QLCV-2:**
- Đăng nhập OAuth theo từng người, chỉ đọc, đi qua RLS.
- 19 công cụ, dùng chung với Trợ lý AI.
- Không có lương, tiền, SĐT, CCCD.
- **Chưa có công cụ CRM nào.**

| # | Việc còn thiếu | Mức | Ghi chú |
|---|---|---|---|
| M1 | Công cụ CRM đọc: tìm thẻ (không SĐT), số thẻ theo cột / phễu, nguồn lead, thẻ kẹt / quá hạn, rủi ro, hoạt động nhân viên theo kỳ | P1 | Lấy ý từ QLCV1; viết trong `ai/congCu.js` để trợ lý dùng chung |
| M2 | Hành trình một deal: CRM → Sản xuất → Lắp đặt, kèm phát sinh | P1 | Dùng `hanh_trinh_ban_ghi` |
| M3 | Báo cáo tổng quan tổ chức theo kỳ, cho người có quyền báo cáo | P2 | |
| M4 | Có cho MCP đọc tiền không (doanh thu, công nợ, báo giá / đơn / hoá đơn)? | — | **Cần anh quyết.** Hiện cấm. Nếu mở: Codex + test chéo công ty |
| M5 | Mỗi công cụ mới có test chéo công ty và test "không thấy hơn web" | P1 | Bắt buộc theo CLAUDE.md 2.5 |
| M6 | MCP Apps: câu trả lời là thẻ tương tác, nút đi qua mẫu xác nhận | P3 | docs/07 mục 4.4 |

## 5. Trợ lý AI

**Đã có:**
- Giai đoạn 1–2 của docs/07, trừ 2.6.
- 17 công cụ đọc.
- Dẫn đường và chiếu sáng nút.
- Ngữ cảnh màn đang xem.
- Nút ✨ tóm tắt / soạn bình luận: chỉ điền vào ô, người dùng tự gửi.

| # | Việc còn thiếu | Mức | Ghi chú |
|---|---|---|---|
| A1 | Công cụ CRM cho trợ lý | P1 | Dùng chung M1, M2 |
| A2 | Chạy bộ kiểm 19 câu bằng mô hình thật | P1 | Chờ khoá API và ngân sách (docs/07 Q1) |
| A3 | Soạn tin nhắn trả lời khách Facebook / Zalo: chỉ điền ô, người bấm gửi | P2 | Đã có kênh nhắn khách. AI tự gửi cho khách = luôn trình anh (CLAUDE.md 2.8) |
| A4 | Giai đoạn 3: công cụ ghi có xác nhận (tạo việc, chuyển giai đoạn, bình luận, duyệt) + kiểm bẫy lệnh cài cắm | P2 | Chờ Q2. Theo TT7: AI đề xuất, người chốt |
| A5 | Gợi ý cho người chốt: ngày lắp khả thi theo sức làm xưởng, việc nên làm tiếp, deal có nguy cơ | P3 | TT7 |
| A6 | Tạo lead / việc từ tin nhắn hoặc ảnh bản vẽ | P3 | Chờ Q3 (ảnh có dữ liệu khách) |
| A7 | Tóm tắt định kỳ cho quản lý (QLCV1 có bot tự đăng tin vào chat theo lịch) | P3 | Chờ Q4 |

## 6. Hướng dẫn

**Đã có:**
- Kho `backend/src/ai/kien-thuc/huong-dan.json`: 66 việc + mô tả mọi màn.
- Test đỏ khi màn mới thiếu mô tả hoặc nút `data-huong-dan` bị đổi tên.
- Trợ lý tra kho theo từ khoá và lọc theo quyền.

| # | Việc còn thiếu | Mức | Ghi chú |
|---|---|---|---|
| H1 | Thêm việc CRM còn thiếu trong kho | P1 | Báo giá → đơn → hoá đơn, thu tiền, khách hàng / gộp trùng, hộp thư Facebook / Zalo, KPI, báo cáo, theo dõi hạn, cài đặt pipeline / bộ việc theo loại, gia hạn có lý do (296), đổi xưởng / loại (295), xoá thẻ / chặn SĐT |
| H2 | Trang "Hướng dẫn sử dụng" cho người đọc: theo phân hệ, lọc theo quyền, dùng chung kho với AI | P2 | QLCV1 có /guide (chỉ admin) |
| H3 | Ghi sổ câu hỏi không khớp và nút không tìm thấy, để vá kho | P2 | Tab "Kinh nghiệm" của trợ lý QLCV1; docs/07 mục 2.3 chưa ghi sổ |
| H4 | Lộ trình theo vai (Sale, quản đốc, điều phối, kế toán): một đơn từ lead tới nghiệm thu, từng bước bấm gì | P2 | Lấy từ kịch bản chạy lại đơn thật |
| H5 | Bài học, video, bài tập | P3 | QLCV1 có /knowledge — để tài liệu Đào tạo |

### Kết quả chạy lại đơn thật (01/12, PGlite)

**Đi trọn được.** Ba lỗ đã vá ở 296 (đã áp dev, chưa commit):
1. Lý do dời hạn.
2. Ngày lấy hàng đã qua.
3. Sale tạo đơn phát sinh, ngày lắp theo deal.

**Còn lại:** C2, C3, C10, S2, S6 ở các bảng trên.

**Kịch bản:** nằm ở thư mục nháp của phiên. Nên chép thành `database/tests/` để chạy lại mỗi lần đổi luồng (việc E1 dưới đây).

---

## 7. Thứ tự đề xuất

**Đợt 1** (vá lỗ khi chạy thật, không chờ quyết):
- C1, C2, C3, C5, C6.
- S1 (nếu anh cho làm Sản xuất), L1.
- M1, M2, M5, A1.
- H1.
- **E1:** đưa kịch bản đơn thật vào `database/tests/`.

**Đợt 2:**
- C4 (sau khi chốt hạn gốc), C7, C8, C9, C10.
- L2, L3, L4.
- S2–S5 (sau v0.3).
- M3, A3, H2, H3, H4.

**Đợt 3:** phần còn lại.

## 8. Cần anh quyết

| # | Câu hỏi | Ảnh hưởng |
|---|---|---|
| Q-25.1 | Hạn gốc: tên cột, chụp lúc nào, ai được gia hạn (TT4) | C4 |
| Q-25.2 | Cổng giao hàng có xét tiền không (docs/13 và 262 trái nhau) | L5 |
| Q-25.3 | MCP / AI có được đọc tiền không, ai được đọc | M4 |
| Q-25.4 | Luật KPI tủ bếp (KPI hai số, target) | C12 |
| Q-25.5 | Duyệt đặc tả Sản xuất v0.3 | Mục 2 |
| — | docs/07 Q1–Q4: khoá API và ngân sách, công cụ ghi, ảnh khách, tóm tắt định kỳ | A2, A4, A6, A7 |
