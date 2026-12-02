# 24 — Bài học hành trình khách hàng ở QLCV1

Lập 01/12/2026. Mục đích: xem một khách đi từ lead tới lắp xong ở phần mềm cũ (QLCV1, TuBep Pro) như thế nào, chỗ nào đi đúng, chỗ nào đi sai, để QLCV-2 không lặp lại.

Nguồn (chỉ đọc, không ghi gì vào QLCV1):

- **Mã QLCV1**, nhánh `main` (repo `Quanlycongviec`, `origin/main` ngày 28/11). Viết tắt: LL = `backend/src/routes/crm/routes/leadLifecycle.js`, PR = `backend/src/routes/production.js`, LG = `backend/src/routes/logistics.js`, VH = `backend/src/routes/vcHandover.js`.
- **Sổ bài học** nhánh `main2` (`docs/ai-handoff/CURRENT.md`, `WORKLOG.md`, `DECISIONS.md`, `.claude/skills/kien-truc-crm-erp/references/bai-hoc.md`) và `docs/` của QLCV-2.
- **Số liệu thật** qua cổng MCP chỉ đọc của TuBep Pro, phạm vi khoá: VPT (Bếp) và PĐ (Nhôm kính), mốc 01/12/2026. Chỉ ghi mã thẻ; không có tên, SĐT, địa chỉ khách hay tên nhân viên.

Nhãn: **[duyệt]** anh nói trực tiếp · **[mặc định]** · **[đề xuất]** — như CLAUDE.md.

## 1. Đường đi đúng (theo mã QLCV1)

1. **Lead vào.** Nhập tay (LL:75, bắt chọn công ty), Facebook (tự gộp trùng SĐT cùng công ty), Zalo, API ngoài, ghi âm cuộc gọi, trợ lý AI. Tự chia người theo cột, tự tạo việc mẫu, báo `lead_created`.
2. **Chăm lead qua các cột** (`PATCH /leads/:id/stage`, LL:2535). Cột có việc chặn hoặc bắt deadline thì phải đủ mới qua.
3. **Chuyển sang Deal** bằng nút riêng (LL:1846), không kéo vào cột Thắng của lead được (LL:2711). Bắt: đã gắn khách, có tên deal, có khu vực.
4. **Deal Thắng.** Phải chọn **xưởng + phân loại** từng dòng SX (LL:2679–2705). Tự tạo dự án Sản xuất (autoDealWonProject.js). Đã có kế hoạch VC/LĐ thì thẻ LĐ đặt sẵn ở cột "LĐ tạm".
5. **Sale bàn giao SX** (`sx-handover`, LL:4618): tick xác nhận, xong 100% việc `sx_*`, có ngày thi công và ngày SX.
6. **Kanban xưởng** (PR:3820): việc chặn, deadline (tự tính lùi từ ngày lắp), cột CRM tự đồng bộ theo cột xưởng.
7. **Bàn giao VC/LĐ** (VH:885 → 2232): Sale chọn đơn vị + ngày (lấy hàng ≤ tới ≤ lắp). Xưởng và VC cùng xác nhận mới tạo lịch.
8. **Lắp xong → Hoàn thành → chăm sóc.** Cổng giao hàng xét tiền và mặt bằng, **mặc định chỉ cảnh báo** (`deliveryGate.js:32`).

Ví dụ đi đúng nhưng dài — **#DEAL-2026-296** (PĐ): tạo 29/05 → báo giá → cọc thiết kế → Thắng 07/08 → giao lắp 19/08 → Hoàn thành 21/10. Đủ chặng, nhưng hạn **dời 6 lần**, lắp thiếu và sai màu kính, tay nắm; từ lắp tới xong 63 ngày.

## 2. Bức tranh số liệu

- Năm 2026 (01/01–01/12): VPT 3.281 lead → 346 deal → 281 thắng, 142 thua. PĐ 5.595 lead → 325 deal → 283 thắng, 298 thua.
- 90 ngày gần nhất: VPT 1.205 lead → 175 deal → 127 thắng. PĐ 1.596 lead → 143 deal → 110 thắng.
- Lead PĐ: 71% nằm ở "Mất". Lead VPT: nhiều nhất "Không còn nhu cầu", "Xây thô", "Chuẩn bị xây".
- Cột đọng nhiều nhất: VPT "Chờ sale xác nhận" 23 thẻ / trung bình 81 ngày; PĐ "VC/lắp đặt" 20 thẻ / 24 ngày; PĐ "Hóa đơn" 21 / 23 ngày; PĐ "Đã khảo sát" 17 / 27 ngày.
- Lead chưa ai mở quá 7 ngày: PĐ 2.053 (1.927 ở một tài khoản admin), VPT 113. Hơn 95% lead tiếp nhận sau quá 60 phút.

Nguồn: `get_crm_stage_counts`, `get_org_overview_report_full`, `get_pipeline_breakdown`, `get_stuck_leads_report`.

## 3. Đi sai — QLCV1 xử lý thế nào, thực tế ra sao

| Đi sai | QLCV1 xử lý | Thực tế |
|---|---|---|
| Lead không ai mở | Không chặn, chỉ báo cáo | PĐ 2.053 lead > 7 ngày chưa mở |
| Admin chuyển deal, Sale không nhận | Không chặn | VPT 23 thẻ "Chờ sale xác nhận" ~81 ngày; #LEAD-2026-374 nằm 173 ngày |
| Nhảy thẳng tới Thắng / Thua / Hoàn thành | Cổng việc **bỏ qua** (crmTaskStageAdvanceGate.js:76) | #1682 tạo và Thắng cùng ngày; #306 Hoàn thành không có SX |
| Lead có việc chặn bấm "Chuyển sang Deal" | Không chặn (convert-to-deal không gọi cổng) | — |
| Xưởng chạy khi chưa cọc | **Không có cổng**; checklist kế toán chỉ ghi chữ (accountingChecklist.js:54) | #1682: cọc chưa nhận, hạn thu quá, ba bảng ba cột |
| Giao / lắp khi chưa thu đủ, mặt bằng chưa sẵn | Mặc định chỉ cảnh báo | Sổ main2: lúc đầu định chặn, sau hạ thành cảnh báo |
| Kéo lùi cột CRM | Chỉ hỏi ở giao diện; máy chủ cho qua | Chưa đếm được (thiếu nhật ký chuyển cột) |
| CRM kéo tay sang SX / Lắp khi xưởng chưa tới | Không chặn: `CRM_PRODUCTION_LINK_STAGE_GATE = false` ở cả hai đầu | Ba bảng lệch: #1682, #850, #1960 |
| Khách huỷ (CRM sang Thua) | Chỉ tắt hạn CRM; **dự án SX không huỷ, xưởng không được báo** | Sổ main2: dự án Huỷ vẫn tính "đang SX", vẫn bị nhắc hạn, vẫn tô "Giao trễ" |
| Xưởng kéo cột đồng bộ CRM khi deal đã Thua | Không chặn (PR:4086) — đường VC thì có chặn | — |
| Đổi thiết kế sau khi đã bàn giao xưởng | Không chặn | #1682 giục xưởng làm gấp; #1960 kính vỡ cắt lại; #296 khách làm thêm tủ |
| Một deal mở 2 dự án SX | Cố ý bỏ chặn (commit b6dfd193) | #1960, #2260: thông báo đặt xưởng trùng 2 lần |
| Đơn con / thẻ trùng treo ở cột tính Thắng | Không chặn | #336 giá trị 0, 176 ngày; #850 / #851 trùng tiền → sai doanh thu |
| Thua thiếu dữ liệu | Giao diện bắt lý do; máy chủ cho rỗng (LL:2778) | 5/5 thẻ Thua mới nhất của PĐ có giá trị 0, không hoạt động |
| Dời hạn liên tục | Cho dời; báo cáo theo hạn mới | Báo cáo "trễ 0–1 trên 488–623 lần giao" → đẹp giả |
| SX trễ lấn ngày lắp | `installCollision` có tính nhưng không ai dùng (sxScheduleSlip.js:77) | — |
| Trùng SĐT khi nhập tay / API | Không chặn lúc tạo, gộp sau | DEAL-2026-1518 trùng khách; khách form trùng SĐT bị giữ, không hiện ở màn nào |
| Đổi xưởng khi đang làm dở | Chỉ admin, không kiểm tiến độ, xoá việc mẫu cũ (reassignDealSx.js:156) | — |
| Cổng lỗi đọc CSDL | Cổng việc CRM, việc SX, khoá LĐ tạm **cho qua** (workshopStageAdvanceGate.js:195); cổng giao hàng thì đóng | — |
| Thẻ thử lẫn trong pipeline thật | Không chặn | Thẻ "test thông báo…" ở cột Sản xuất của PĐ |

## 4. Sự cố thật đã ghi ở sổ main2

- Bấm xong ba trạng thái: xưởng tick "xong" mà dòng vẫn đỏ trễ (TB-2026-1068). CURRENT.md:3627
- 874/874 việc VC/LĐ mang nhãn SX; đã sửa bằng SQL 715, rồi đóng 132 việc SX của đơn đã giao. Bài học: không tin một cột, soi tiêu đề trước khi đóng. CURRENT.md:3908–3922
- Hai sổ việc `tasks` / `crm_tasks` lệch: 40/149 việc quá hạn là giả. CURRENT.md:3729
- Tiền cọc nằm ở 4 bảng, giao diện và máy chủ tính khác nhau. adr/0002:39
- Ba quy tắc nhận diện cột "Hủy" cho kết quả ngược nhau; thống nhất 23/10. WORKLOG.md:3501–3540
- Đã tích "Tắt hạn" vẫn bị nhắc (3 chỗ đọc thiếu cờ). WORKLOG.md:3113
- `convert-to-project` ghi đè dự án đã có của deal (đã sửa, T-265); `create-with-flow` vẫn hở. WORKLOG.md:2638
- Xưởng thấy giá bán, tiền cọc của công ty khác (đã vá lúc đọc, T-240). WORKLOG.md:2811
- Đổi lịch lắp / giao không ghi nhật ký; bảng `audit_log` chưa từng tồn tại. WORKLOG.md:3054
- MCP từng kéo được thẻ vào Thắng / Thua / Hủy (đã chặn, T-117). WORKLOG.md:2505
- Lịch việc kẹt ở kế hoạch cũ vì không lưu lịch sử ngày lắp; 09/10 dồn hạn 15 dự án / 206 việc. CURRENT.md:3899

## 5. Mười bài học cho QLCV-2

1. **Chặn ở máy chủ (SQL), không chỉ ở giao diện.** Lý do thua, kéo lùi ở QLCV1 chỉ chặn ở giao diện.
2. **Cột kết thúc không được là lối tắt.** Cổng phải xét cả khi nhảy thẳng tới Thắng / Hoàn thành.
3. **Điểm cọc là mốc cứng.** Dự án mở khi kế toán ghi phiếu cọc, chưa cọc không đẩy việc sang xưởng [duyệt — docs/13:78–79, 90].
4. **Một nguồn sự thật cho tiền và cho việc.** Không chép tiền cọc qua nhiều bảng, không hai sổ việc.
5. **Huỷ phải lan xuống.** Khách huỷ thì SX, LĐ dừng và được báo.
6. **Hạn gốc bất biến**, đo giữ lời bằng hạn gốc [duyệt — docs/13:104–112].
7. **Đổi thiết kế sau bàn giao đi đường phát sinh** (phí + hạn mới), không giục xưởng qua bình luận.
8. **Không ai ôm lead.** Có hạn tiếp nhận; quá hạn thì tự chia lại.
9. **Cổng lỗi thì đóng** (fail-closed).
10. **Ghi nhật ký mọi lần chuyển cột và đổi hạn**, để đếm được đi lùi, nhảy cột, dời hạn.

## 6. Đối chiếu nhanh với QLCV-2 (nhánh `viec/pkmax-bit`, 01/12)

Đã làm tốt hơn QLCV1:

- Cổng giao hàng đóng khi thiếu dữ liệu (262, `thieu_thanh_toan`).
- Deal vào cột có cờ phải bàn giao Sản xuất trước (260); Lắp đặt tạm khoá cột (279).
- Đổi ngày lắp tự dời hạn cột và hạn việc (277, 280).
- Một bảng việc `ban_ghi_viec`; quyền và luật nằm trong SQL.

Còn hở giống QLCV1 [đề xuất xử lý]:

- Đường tự chuyển sang "thắng" (037/110) không kiểm việc chặn (docs/16:32).
- Thắng → mở lại → Thắng: KPI chốt cộng hai lần (docs/16:17).
- Chưa có "huỷ lan xuống" Sản xuất / Lắp đặt.
- Chưa nhắc hạn thẻ Sản xuất / Lắp đặt (`nhac_han_crm` chỉ xét thẻ CRM, 240:438).
- Chưa có hạn tiếp nhận lead và tự chia lại.

**Chỗ lệch cần anh chốt [CHỜ ANH CHỐT]:** docs/13:81 ghi "cổng giao chỉ xét QC, mặt bằng, an toàn, **không xét tiền**" [mặc định 21/11], còn migration 262 **chặn giao khi các đợt thanh toán tới hạn chưa thu đủ**. Hai luật trái nhau.

## 7. Giới hạn của lần đọc này

- QLCV1 không có nhật ký chuyển cột đầy đủ, nên chưa đếm được tổng số lần đi lùi / nhảy cột. Các mẫu ở mục 3 lấy từ 11 thẻ tiêu biểu, không phải thống kê toàn bộ.
- Sổ main2 rất dài (`CURRENT.md` hơn 6.000 dòng, `WORKLOG.md` hơn 7.000 dòng), mới lọc theo từ khoá; có thể sót sự cố bảo hành và thu tiền.
- Tình trạng deploy của các bản vá lấy theo ghi chú lúc viết, có thể đã đổi.
- Chưa đọc cổng MCP riêng của Sản xuất / Vận chuyển; phần SX/VC chỉ đọc qua chi tiết thẻ.
