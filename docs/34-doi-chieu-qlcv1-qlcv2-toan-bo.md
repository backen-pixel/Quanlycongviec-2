# 34 — Đối chiếu từng chức năng QLCV1 ↔ QLCV-2 (toàn bộ các phần)

Lập 09/12/2026. **Trạng thái: [đề xuất]**, chưa ai duyệt. Chỉ là bảng đối chiếu, không phải lệnh làm.

**Nguồn:**
- QLCV1: repo `Quanlycongviec`, nhánh `origin/main` (commit `b6ff5708`, 04/12). Đường dẫn lấy từ `frontend/src/App.jsx`. Tên nút lấy từ `backend/data/guide-knowledge/screens.json` (230 màn, sinh tự động nên có thể lệch nhẹ so với mã).
- QLCV-2: nhánh `viec/pkmax-bit` (commit `f1aa7a1`, gồm cả phần chưa commit). Menu lấy từ `frontend/src/lib/phanHe.js`. Mô tả màn lấy từ `backend/src/ai/kien-thuc/huong-dan.json`.
- Kế thừa tài liệu cũ: [docs/03](03-doi-chieu-module-nhan-vien.md) (Nhân viên, 15/11), [docs/16](16-doi-chieu-crm-qlcv1.md) (CRM), [docs/25](25-con-thieu-crm-sx-ld-ai.md) (CRM, Sản xuất, Lắp đặt, AI, 01/12). Bảng dưới cập nhật thêm phần làm từ 01/12 đến 09/12 (migration 297–550).

**Ký hiệu:** ✅ có · 🟡 có một phần · ❌ chưa có · ⛔ cố ý không làm · — bên đó không có.

---

## 0. Tóm tắt

| Phần | QLCV1 | QLCV-2 | Đánh giá ngắn |
|---|---|---|---|
| Nhân sự | 🟡 | ✅ | QLCV-2 hơn: hồ sơ 360°, lương, thuế, nhật ký xem lương. QLCV1 hơn: đội (team), ảnh đại diện, ai đang online |
| CRM | ✅ | ✅ | Gần ngang. QLCV-2 còn thiếu Facebook quảng cáo / bình luận, KPI riêng tủ bếp, MISA |
| Dự án (deal → SX → lắp) | ✅ | ✅ | QLCV-2 hơn: trang Hạn, đề nghị đổi hạn có duyệt, Gantt, điều phối đội. Thiếu tab Kế toán, Nghiệm thu |
| Sản xuất | ✅ | 🟡 | Chờ anh duyệt đặc tả v0.3. Thiếu gửi duyệt bản vẽ, theo dõi đặt xưởng ngoài |
| Lắp đặt – Vận chuyển | ✅ | ✅ | Ngang. Thiếu nghiệm thu có ảnh / biên bản |
| Mua hàng – Kho | 🟡 | ✅ | QLCV-2 hơn: có Kho (QLCV1 không có). Thiếu thương hiệu, danh mục nhiều cấp, ảnh vật tư |
| Kế toán | ✅ | ❌ | Lớn nhất còn thiếu. QLCV-2 mới có công nợ, khoản thu, lãi gộp trong CRM |
| Quy trình, việc | ✅ | ✅ | Ngang. QLCV-2 gọn hơn (một canvas thay 4 màn) |
| Hệ sinh thái, phần tự tạo | ✅ | ✅ | Ngang. QLCV-2 chưa có bán gói / thanh toán |
| Marketing, mạng xã hội | ✅ | 🟡 | Có hộp thư FB / Zalo. Thiếu website bán hàng, quảng cáo, bình luận, bảng tin nội bộ |
| Báo cáo điều hành | ✅ | 🟡 | Có Tổng quan dự án, báo cáo CRM. Thiếu tổng quan mua hàng / báo giá, phân tích hành vi (cố ý) |
| Tài liệu, đào tạo | ✅ | ❌ | Chưa có Drive, Đào tạo, trang hướng dẫn |
| Tiện ích (tính giá, ghi âm…) | ✅ | ❌ | Chưa có |
| AI, MCP | ✅ | ✅ | QLCV-2 an toàn hơn (đăng nhập từng người, đi qua RLS). Thiếu bot gửi tin theo lịch |
| App điện thoại | ✅ | 🟡 | QLCV-2 chưa có app riêng; web có thanh nút dưới đáy cho điện thoại |

---

## 1. Nhân sự

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Danh sách nhân viên, tìm, lọc | ✅ `/users` | ✅ `/employees` | QLCV-2 có xuất / nhập CSV |
| Thêm nhân viên | ✅ một form, AI điền form | ✅ 3 bước (thông tin, vị trí, tài khoản & quyền) | QLCV-2 không có AI điền form |
| Tạo nhiều nhân viên một lượt | ✅ `/workspace/org-setup` | 🟡 nhập CSV | |
| Hồ sơ 360° (hợp đồng, lịch sử công tác có ngày) | 🟡 | ✅ | |
| Lương, CCCD, ngân hàng ở vùng riêng, xem là ghi nhật ký | ⛔ | ✅ | QLCV1 để chung bảng |
| Xoá vĩnh viễn nhân viên | ✅ xoá cứng | ⛔ thay bằng nghỉ việc có ngày + ẩn danh hoá | Đã đo xoá cứng là lỗi (docs/03) |
| Mật khẩu mặc định `tubep123` | ✅ | ⛔ mật khẩu tạm ngẫu nhiên, bắt đổi | |
| Tự đổi mật khẩu | ✅ | ✅ | |
| Ảnh đại diện | ✅ | ❌ | Chỉ chữ cái |
| Chức danh, cấp bậc | 🟡 | ✅ `/job-titles` | |
| Sơ đồ tổ chức, phòng ban | ✅ `/departments`, `/ecosystem` (cây kéo / zoom) | ✅ `/organization` (công ty, phòng ban, khu vực, quản lý 6 cấp) | |
| Đội (team) dưới phòng ban | ✅ `/teams` | ❌ | docs/03 đề nghị dùng phòng ban cha – con thay team |
| Chat phòng ban | ✅ | ✅ bong bóng chat chung | |
| Nghỉ phép: gửi, duyệt, lịch | ✅ `/crm/leaves` | ✅ `/leave` (có số ngày phép còn lại) | |
| Lịch làm việc, ngày lễ | ❌ | ✅ `/calendar` | |
| Báo cáo hằng ngày | ✅ `/crm/daily-reports` (nháp, nộp, PDF) | ✅ `/daily-reports` (mẫu theo vai, quản lý nhận xét, số liệu CRM trong ngày) | |
| Kế hoạch tuần phòng ban | ✅ `/crm/dept-plan` | ✅ `/modules/ke_hoach/week` | QLCV1 nhập được từ file bảng |
| Bảng lương, phiếu lương | ❌ | ✅ `/payroll` | |
| Thuế TNCN, bảo hiểm, lương vùng | ❌ | ✅ `/tax` | |
| Chấm công | ❌ | ❌ ("Sắp có") | Cả hai chưa có |
| Phân quyền: vai trò + tick quyền | ✅ `/permissions` | ✅ `/roles` (ma trận, nhân bản vai trò) | |
| Ghi đè quyền từng người | ✅ | ⛔ | Nguồn rối quyền (docs/03) |
| Phạm vi xem theo khu vực / phòng / cá nhân | ✅ | ✅ | |
| Nhật ký đăng nhập, ai sửa gì, ai xem lương | 🟡 đăng nhập | ✅ `/audit-log` | |
| Ai đang online | ✅ `/crm/activity` | ❌ | |
| Vị trí nhân viên trên bản đồ | ✅ `/settings/location` | ⛔ | Dữ liệu cá nhân nhạy cảm |
| Thiết bị đăng nhập, đăng xuất từ xa, push | ✅ `/settings/devices` | ❌ | |

## 2. CRM

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Một thẻ đi Lead → Deal → Khách | 🟡 | ✅ | |
| Kanban, Danh sách | ✅ | ✅ | |
| Xem Lịch, Hoạt động | 🟡 | ✅ | |
| Xem Planner / Deadline / Bình luận | ✅ | ❌ | docs/25 C13, P3 |
| Tổng quan CRM (phễu, nguồn, quá hạn) | ✅ `/crm/dashboard` | ✅ `/modules/crm/dashboard` | |
| Chi tiết thẻ nhiều tab | ✅ | ✅ | |
| Pipeline theo công ty / khu vực / loại | 🟡 | ✅ (546: chọn công ty → khu vực → loại) | |
| Bộ việc mẫu theo giai đoạn | ✅ `/crm/task-templates` | ✅ (thẻ cũ bấm Bù việc còn thiếu) | |
| Người mặc định theo giai đoạn | ✅ `/crm/assignments` | ✅ | |
| Hạn giai đoạn, nhắc hạn | ✅ `/crm/deadline-settings` | ✅ Theo dõi hạn & chăm sóc | |
| Gia hạn phải có lý do, ai gây trễ | 🟡 | ✅ | |
| Nguồn lead, Nhóm ngành | ✅ | 🟡 có nguồn, chưa có Nhóm ngành | |
| Số điện thoại bị chặn | ✅ | ✅ | |
| Lý do thua | 🟡 | ✅ | |
| Trường, nhãn tự thêm | 🟡 | ✅ | |
| Giao việc | ✅ `/crm/tasks` | ✅ `/modules/crm/tasks` (xem theo Hạn, Trạng thái, Người, Thẻ, Lịch) | |
| Khách hàng, gộp trùng SĐT, mã số thuế | ✅ | ✅ | |
| Báo giá → Đơn → Hoá đơn, in PDF | ✅ | ✅ | |
| Nhập Excel vào báo giá | ✅ | ✅ | |
| Công nợ | ✅ | ✅ theo deal | QLCV1 có chia tuổi nợ (ở Kế toán) |
| Giá vốn, lãi gộp trên chứng từ | 🟡 | ✅ | |
| Hàng hoá | ✅ `/crm/products` | ✅ `/modules/crm/products` (dùng chung HST hoặc riêng công ty) | |
| Báo cáo (nhân viên, rủi ro, tổ chức) | ✅ | ✅ (kỳ tuỳ chọn, so kỳ trước, xuất CSV) | |
| KPI chung theo quy tắc, khoá tháng | 🟡 | ✅ | |
| KPI tủ bếp: Sales Admin, Deal, 15 KPI × nhân viên, soát nhóm B, target | ✅ `/crm/kpi/*` | ❌ | Chờ anh chốt luật KPI (docs/25 Q-25.4) |
| Hành trình lead dạng sơ đồ | ✅ `/crm/lead-journey` | ❌ | P3 |
| Deal không người giữ | — | ✅ | |
| Sự kiện (khảo sát, lắp, bàn giao, bảo hành) | ✅ `/crm/events` | ✅ `/modules/crm/events` | |
| Thùng rác, khôi phục thẻ | ✅ `/admin/trash` | ✅ `/trash` (297) | QLCV-2 chỉ quản trị HST, không xoá hẳn |
| Khoá API cho hệ thống ngoài đẩy lead vào | ✅ `/settings/api-keys` | ❌ | |
| Hoá đơn điện tử MISA | ✅ `/settings/misa` | ❌ | docs/25 C11 |
| Mẫu in PDF (công ty, ngân hàng, chữ ký) | ✅ `/settings/pdf` | 🟡 in bằng trình duyệt | |
| Theo dõi SLA cho giám đốc | ✅ `/crm/admin/sla-watchlist` | 🟡 Theo dõi hạn + ngưỡng tự báo quản lý | |
| Tự tạo dự án khi thắng deal | ✅ `/crm/auto-project-config` | ✅ bàn giao Sản xuất | |

## 3. Dự án (deal → Sản xuất → Lắp đặt)

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Tổng quan nhiều dự án | ✅ `/management/work-unified` | ✅ `/projects` (Cần xử lý hôm nay, 4 ô số, dải 7 chặng) | |
| Trang một dự án | ✅ 9 tab | ✅ dải Tình trạng, nút Thao tác, chuông riêng | |
| Tab Kế toán trong dự án | ✅ | ❌ | |
| Tab Nghiệm thu | ✅ | ❌ | docs/25 L1, P1 |
| Nhắc Sale / xưởng / đội lắp | ✅ | ✅ (547–548 báo Sale khi sắp trễ) | |
| Việc gộp CRM / SX / Lắp | ✅ `/management/project-tasks` | ✅ `/projects/tasks` (Của tôi / Tôi giao / Tôi giám sát) | |
| Trang Hạn | 🟡 `/management/project-deadlines` | ✅ `/projects/deadlines` (sắp tới, đề nghị đổi hạn, lịch sử gia hạn) | |
| Đề nghị đổi hạn có duyệt hai chiều | ❌ | ✅ (415–417) | |
| Cảnh báo hạn tự gửi Zalo | ✅ | ❌ | QLCV-2 báo trong app |
| Gantt toàn dự án | ❌ | ✅ | |
| Quản lý phát sinh (có phí / không phí) | ✅ `/crm/phat-sinh`, báo cáo phát sinh | ✅ `/projects/changes` (phiếu liên vai, giảm tiền, ảnh hưởng hạn) | |
| Nhật ký công trình | ✅ `/management/project-logs` | 🟡 lịch sử trên thẻ | |
| Tạo dự án tay 3 bước | ✅ `/projects/create` | ⛔ dự án = deal gốc | |
| Huỷ deal thì thẻ SX / Lắp được báo và khoá | ❌ (lỗ) | ✅ (468) | |

## 4. Sản xuất

**Lưu ý:** chưa xây thêm khi anh chưa duyệt đặc tả v0.3 (CLAUDE.md 2.1).

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Kanban xưởng | ✅ | ✅ | |
| Xem Danh sách / Bình luận / Lịch, ghim thẻ | ✅ | 🟡 | |
| Tổng quan xưởng | ✅ | ✅ | |
| Kế hoạch 14 ngày theo sức làm | ❌ | ✅ `/modules/san_xuat/plan` | |
| Tiếp nhận, hạng mục, vật tư | 🟡 | ✅ | |
| Gửi duyệt bản vẽ | ✅ `/sx/approvals` | ❌ | docs/25 S3 |
| Đặt xưởng khác | ✅ `/sx/dat-xuong` (theo dõi tiến độ) | 🟡 đặt được, chưa theo dõi bước / ngày đứng yên | docs/25 S4 |
| Đơn làm lại | 🟡 | ✅ (490–493, 530) | |
| Cài đặt pipeline, công đoạn mẫu, bàn giao | ✅ | ✅ | |
| Khu vực xưởng | ✅ `/sx/regions` | 🟡 dùng khu vực chung | |
| Tài liệu theo loại (bản vẽ, số đo, hợp đồng) | ✅ | 🟡 khối tệp, chia sẻ tệp cho xưởng (273) | |
| Tính vật tư từ kích thước / cutlist 3D | ✅ `/calc/import-3d` | ❌ | |

## 5. Lắp đặt – Vận chuyển

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Kanban lắp đặt | ✅ | ✅ | |
| Đội lắp: tạo đội, trưởng nhóm, thành viên | ✅ `/vc/teams` | 🟡 đổi đội trên thẻ (496, 526), chưa có màn quản lý đội | |
| Lịch lắp tuần | ✅ (45 ngày, xuất Excel) | ✅ (7 ngày, xuất CSV) + lịch tổng ở Dự án | |
| Bảng điều phối đội (kéo thẻ, báo trùng) | ❌ | ✅ `/modules/ldvc/dispatch` | |
| Cổng giao hàng, ghi đè có lý do | 🟡 | ✅ | Có xét tiền không: chờ anh chốt (Q-25.2) |
| Nghiệm thu (ảnh, biên bản, khách ký) | ✅ tab Nghiệm thu | ❌ | |
| Lắp lần 2 | 🟡 | ✅ (540–544) | |
| Che SĐT khách trong thông báo | ❌ | ✅ (529) | |
| Bảo hành sau lắp | ❌ | ❌ | |

## 6. Mua hàng – Kho

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Lệnh mua, gắn deal, nhà cung cấp | ✅ `/mua-hang/orders` | ✅ `/purchasing` | |
| Yêu cầu vật tư từ thẻ Sản xuất, từ báo giá | 🟡 | ✅ (264, 299, 492) | |
| Tổng quan mua hàng (chờ duyệt, trễ giao) | ✅ `/management/purchasing-overview` | ❌ | |
| Catalog vật tư có ảnh, SKU, thương hiệu | ✅ | 🟡 dùng Hàng hoá chung, không ảnh, không thương hiệu | |
| Danh mục nhiều cấp | ✅ | ❌ | |
| Tồn kho, nhận hàng, sổ kho, xuất cho thẻ SX, kiểm kê | ❌ | ✅ `/inventory` | QLCV1 không có Kho |

## 7. Kế toán

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Bảng đối chiếu deal (chưa BG / chưa ĐH / chưa HĐ / lắp xong…) | ✅ `/ketoan/dashboard` | ❌ | |
| Chi tiết kế toán một deal: lịch thanh toán, cọc, lịch sử thu | ✅ | 🟡 khoản thu trên chứng từ (461, 532) | |
| Sổ chi phí dự án: doanh thu, xưởng, mua hàng, giá vốn, lợi nhuận | ✅ `/ketoan/chi-phi` | ❌ | |
| Công thức chi phí | ✅ `/ketoan/chi-phi/setup` | ❌ | |
| Công nợ theo tuổi nợ 0–30 / 31–60 / 61–90 / >90 | ✅ | 🟡 công nợ theo deal, chưa chia tuổi | |
| Tài khoản ngân hàng công ty | ✅ | ❌ | |
| Hoá đơn điện tử MISA | ✅ | ❌ | |

Đụng tiền: mọi việc ở đây cần Codex 0 CHẶN (CLAUDE.md 2.5).

## 8. Quy trình, việc, phần tự tạo, hệ sinh thái

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Quy trình nội bộ, bộ mẫu, quản lý luồng | ✅ 4 màn `/workflow-hub` | ✅ `/workflows` + canvas kéo thả (nút phần, duyệt, thông báo, rẽ nhánh, phát hành) | |
| Luật duyệt (tay / tự động theo điều kiện) | ✅ `/approval-rules` | 🟡 nút duyệt trong canvas | |
| Nhóm giai đoạn theo khối | ✅ `/stage-groups` | ✅ khối (031) | |
| Việc cá nhân | ✅ `/personal-tasks` | ✅ Việc theo vai | |
| Kanban mọi việc (admin) | ✅ `/tasks` | 🟡 Giao việc theo từng phần | |
| Cấp bậc cây hệ sinh thái, quyền theo nút cây | ✅ `/ecosystem-levels`, `/ecosystem-permissions` | 🟡 sơ đồ tổ chức + phạm vi quyền | |
| Phần tự tạo (Kanban, giai đoạn, bộ việc) | ✅ `/m/:moduleKey` | ✅ `/modules/:ma` (Kanban, Danh sách, Hoạt động, Lịch) | |
| Bật / tắt phần theo khối | ✅ | ✅ | |
| Đăng ký workspace mới | ✅ | ✅ `/signup` | |
| Bán gói (Free / Standard / Pro / Ultra), thanh toán VNPay / MoMo / VietQR | ✅ `/modules` | ❌ | |
| Quản trị nền tảng (tenant, gói, thanh toán, thống kê) | ✅ `/platform` | ❌ | |

## 9. Marketing, mạng xã hội, nhắn tin

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Hộp thư Trang Facebook | ✅ | ✅ | |
| Hộp thư Zalo OA | ✅ | ✅ | |
| Danh bạ, tự động, cài đặt kênh | ✅ | ✅ | |
| Bình luận Facebook | ✅ | ❌ | docs/25 C8 |
| Phân tích quảng cáo Facebook, Lead Ads | ✅ | ❌ | docs/25 C8 |
| Dọn SĐT lấy nhầm từ link | ✅ | ❌ | |
| Website bán hàng (sản phẩm, danh mục, thư viện ảnh, khách từ web) | ✅ `/marketing/*` | ❌ | |
| Nhóm chat nội bộ | ✅ `/crm/messenger` | ✅ bong bóng chat | |
| Bảng tin nội bộ, trang cá nhân | ✅ `/social` | ❌ | |
| Bot gửi báo cáo / nhắc việc vào chat theo lịch | ✅ `/settings/ai-chat-bot` | ❌ | Chờ anh (docs/07 Q4) |

## 10. Báo cáo điều hành

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Màn tổng hợp CRM / SX / Lắp, "Cần xử lý ngay" | ✅ `/management` | ✅ Tổng quan dự án | |
| Tổng quan CRM | ✅ | ✅ | |
| Tổng quan sản xuất (đúng tiến độ, chờ vật tư, trễ) | ✅ | ✅ Tổng quan xưởng | |
| Tổng quan báo giá (nháp, đã gửi, hết hạn) | ✅ | 🟡 danh sách báo giá có lọc, chưa có màn tổng | |
| Doanh thu 6 tháng | ✅ `/management/work-overview` | ❌ | |
| Phân tích hành vi nhân viên, bản 3D | ✅ | ⛔ | Nặng riêng tư (docs/03) |
| Giám sát CSDL chính / dự phòng, chuyển CSDL | ✅ `/management/backup-sync` | ❌ | Việc vận hành, không phải màn nghiệp vụ |
| Theo dõi request, lỗi 5xx | ✅ `/settings/request-monitor` | ❌ | |
| Báo lỗi nổi + trang quản lý lỗi | ✅ `/management/bao-loi` | ❌ | |

## 11. Tài liệu, đào tạo, hướng dẫn

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Drive (của tôi, chung, chia sẻ, thùng rác) | ✅ `/drive` | ❌ | QLCV-2 chỉ có tệp trên từng thẻ |
| Link chia sẻ công khai cho khách | ✅ `/s/:token` | ❌ | Kênh ra ngoài: phải có test chéo công ty |
| Đào tạo: bài học, bài tập, chứng nhận, bảng điểm | ✅ `/knowledge/*` | ❌ | |
| Hướng dẫn sử dụng | 🟡 `/guide` (chỉ admin) | 🟡 nút "?" theo trang + trợ lý AI tra kho | Chưa có trang hướng dẫn đọc riêng |
| "Có gì mới?" (ghi chú phát hành) | ✅ `/updates` | ❌ | |

## 12. Tiện ích khác

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Tính giá theo công thức, lịch sử tính | ✅ `/calc/*` | ❌ | Cần đặc tả riêng |
| Nhập file SketchUp / OpenCutList, xuất bảng cắt | ✅ | ❌ | |
| Thiết kế, tính giá hộp cứng | ✅ `/calc/hop-cung` | ❌ | |
| Ghi âm cuộc gọi, chuyển thành chữ, tạo khách từ bản ghi | ✅ `/tools/voice-recordings` | ❌ | Giọng khách là dữ liệu khách: trình anh |
| Đổi giao diện, hình nền | ✅ | ❌ | |
| QR đăng nhập app | ✅ | ❌ | |

## 13. AI và MCP

| Chức năng | QLCV1 | QLCV-2 | Ghi chú |
|---|---|---|---|
| Trợ lý hướng dẫn trong app | ✅ CopilotKit (Tinh chỉnh / Kiến thức / Kinh nghiệm) | ✅ dẫn đường, chiếu sáng nút, biết màn đang xem | QLCV-2 chưa ghi sổ câu hỏi không khớp |
| Công cụ đọc cho trợ lý | — | ✅ 22 công cụ (việc, nhân viên, xưởng, lịch lắp, kho, dự án, phát sinh…) | |
| Hỏi phần mềm từ Claude (MCP) | ✅ một khoá API mỗi công ty, khoảng 40 công cụ báo cáo CRM | ✅ đăng nhập từng người, chỉ đọc, qua RLS | |
| Công cụ CRM cho MCP / trợ lý | ✅ | 🟡 có công cụ dự án; chưa có phễu, nguồn lead, lead kẹt | docs/25 M1 |
| MCP đọc tiền | ✅ | ⛔ hiện cấm | Chờ anh quyết (Q-25.3) |
| AI soạn tóm tắt / bình luận, người bấm gửi | 🟡 | ✅ | |
| AI ghi dữ liệu có xác nhận | ❌ | ❌ | Chờ anh (docs/07 Q2) |

## 14. App điện thoại

| App QLCV1 | Dành cho | QLCV-2 |
|---|---|---|
| crm-mobile, crm-mobile-v2 | Kinh doanh, quản lý: lead / deal, báo giá, đơn, deadline, sự kiện, nghỉ phép, Drive, ghi âm, chat | ❌ chưa có app; web chạy trên điện thoại, thanh nút dưới đáy theo phân hệ |
| sx-mobile | Xưởng: Kanban, dự án, việc quá hạn, planner, chat, OTA | 🟡 web: thanh đáy Sản xuất · Kế hoạch · Việc |
| vc-mobile | Đội lắp: Kanban, dự án, việc, sự kiện | 🟡 web: điều phối đội có dạng danh sách cho điện thoại |
| voice-sync-android | Đẩy file ghi cuộc gọi lên máy chủ | ❌ |

---

## 15. Việc lớn còn thiếu ở QLCV-2 (để bỏ được QLCV1)

Xếp theo mức ảnh hưởng tới việc hằng ngày. Đây là đề xuất, chưa phải thứ tự làm.

1. **Kế toán** (mục 7): bảng đối chiếu deal, sổ chi phí, công nợ theo tuổi, MISA. Đụng tiền.
2. **Nghiệm thu lắp đặt** (mục 5): ảnh, biên bản, ngày lắp thực tế.
3. **App điện thoại hoặc web đủ dùng cho xưởng / đội lắp** (mục 14).
4. **Sản xuất còn lại** (mục 4): gửi duyệt bản vẽ, theo dõi đặt xưởng ngoài. Chờ đặc tả v0.3.
5. **KPI tủ bếp** (mục 2): chờ anh chốt luật.
6. **Facebook bình luận, quảng cáo; khoá API đẩy lead** (mục 2, 9).
7. **Drive, link chia sẻ cho khách** (mục 11).
8. Để sau: Đào tạo, tính giá / cutlist, ghi âm, website bán hàng, bán gói SaaS, bảng tin nội bộ.

## 16. Giới hạn của lần đọc này

- QLCV1: mục 4–10 dựa chủ yếu vào `screens.json` sinh tự động. Chưa mở hết chi tiết trang dự án xưởng / lắp đặt, trang nhân viên, trang phân quyền, các màn của app điện thoại.
- QLCV-2: dựa vào menu và kho mô tả màn. Không chạy giao diện để kiểm từng nút.
- Đánh dấu ✅ nghĩa là có màn và có chức năng. Không có nghĩa là đã chạy thật hay đã qua soát.
