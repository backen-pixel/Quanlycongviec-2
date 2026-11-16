# Đối chiếu module Nhân viên: Quanlycongviec (cũ) ↔ Quanlycongviec-2

Ngày 15/11/2026. Đọc code thật của bản cũ:
- backend `routes/users.js` (1.398 dòng, 21 endpoint), `permissions.js` (20), `departments.js` (18), `teams.js` (8),
  `divisions.js`, `userActivityLog.js`, `devices.js`, `authEventLog.js`
- frontend `UsersPage.jsx` (2.490 dòng), `UserPermissionsTab`, `UserRolesModal`, `EmployeePicker` (dùng ở 12 chỗ),
  `DepartmentsPage`, `TeamsPage`, `OrganizationQuickSetupPage`, `CompanyCrmRegionsPage`, `ActiveUsersPage`, `PermissionsPage`

## 1. Bản mới đã có, bản cũ không có (giữ)

Cách ly hệ sinh thái bằng khoá ngoại trong DB · một hàm quyền duy nhất · RLS chạy bằng token người dùng ·
lương/CCCD/ngân hàng ở vùng riêng, xem là ghi nhật ký · nghỉ việc có ngày, không xoá · lịch sử công tác có ngày ·
chặn nhân sự đụng tài khoản quản trị · mật khẩu tạm ngẫu nhiên (bản cũ mặc định `tubep123` / `123456`).

## 2. Bản cũ có, bản mới CHƯA có

### P0 — an toàn / pháp lý — ✅ ĐÃ LÀM 15/11/2026 (migration 007)

| # | Việc | Bản cũ | Ghi chú |
|---|---|---|---|
| 1 ✅ | **Tự đổi mật khẩu** + bắt đổi sau mật khẩu tạm (DB chặn mọi dữ liệu tới khi đổi) | có sự kiện "Đổi mật khẩu" | Bản mới chỉ có quản trị đặt lại / khôi phục qua email. Mật khẩu tạm hiện đang dùng mãi được |
| 2 ✅ | **Ghi đăng nhập sai** (và đăng xuất — thu hồi phiên) | `auth_event_log`: Đăng nhập sai, Hết phiên | Bản mới chỉ ghi đăng nhập thành công → không phát hiện dò mật khẩu |
| 3 ✅ | **Ẩn danh hoá** người đã nghỉ khi có yêu cầu (NĐ 13/2023) | `DELETE /:id/permanent` (xoá cứng, cascade) | KHÔNG chép xoá cứng: mất dấu vết, bỏ trống người phụ trách. Làm hàm ẩn danh: xoá CCCD/ngân hàng/địa chỉ/liên hệ, đổi tên thành "Nhân viên đã ẩn danh", giữ mã NV + lịch sử |

### P1 — hoàn thiện tổ chức & hồ sơ

| # | Việc | Bản cũ | Ghi chú |
|---|---|---|---|
| 4 | **Trưởng phòng** (`manager`) + mô tả + màu phòng ban | `DepartmentsPage` | Cần cho "báo cáo trực tiếp" tự suy và cho phạm vi xem theo phòng |
| 5 | **Phòng ban cha – con** (`parent_id`) | có | Ví dụ Khối Kinh doanh → Phòng KD Hà Nội |
| 6 | **Sửa / ngừng phòng ban, khu vực** trên giao diện | có | API `PATCH /to-chuc/phong-ban|khu-vuc/:id` đã có, thiếu màn |
| 7 | Khu vực: **link bản đồ, thứ tự**, ẩn/hiện | `CompanyCrmRegionsPage` | Bản mới có mã + địa chỉ |
| 8 | **Đội nhóm (team)** dưới phòng ban, trưởng nhóm, thêm/bớt thành viên | `TeamsPage`, 8 endpoint | Quyết định: có cần tầng này không (xem §4) |
| 9 | **Ảnh đại diện** (tải lên Storage) | có | Bản mới chỉ có chữ cái |
| 10 | **EmployeePicker** — ô chọn nhân viên dùng lại | dùng ở 12 màn | Cần ngay khi làm module kế tiếp (giao việc, CRM…) |
| 11 | Màn **thêm/bớt thành viên từ trang phòng ban** | `POST /departments/:id/members` | Bản mới phải vào từng hồ sơ để chuyển công tác |

### P2 — phạm vi dữ liệu (cần trước khi có CRM / giao việc)

| # | Việc | Bản cũ | Ghi chú |
|---|---|---|---|
| 12 ✅ | **Phạm vi xem theo khu vực / phòng ban / cá nhân** — xong 15/11/2026 (migration 008) | "Cả công ty / Chỉ khu vực chỉ định", phạm vi Tập đoàn→Công ty→Phòng ban→Đội | Màn Phân quyền mới đang để "Sắp có". Thêm cột `pham_vi` vào `vai_tro_quyen` + mở rộng `co_quyen()` — vẫn MỘT hàm |
| 13 | **Vai trò theo module** (CRM, Sản xuất, Vận chuyển, Lắp đặt, Tài xế, Kế toán…) | `user_module_roles` | Chỉ làm khi có module đó; mô hình vai trò theo HST hiện tại chứa được |

### P3 — giám sát & tiện ích (làm sau, cân nhắc riêng tư)

| # | Việc | Bản cũ | Ghi chú |
|---|---|---|---|
| 14 | Ai đang online (presence) | `POST /users/presence`, `ActiveUsersPage` | Cần realtime (Supabase Realtime) |
| 15 | Vị trí nhân viên trên bản đồ | `user_current_location`, geocode | **Dữ liệu vị trí là dữ liệu cá nhân nhạy cảm** — chỉ làm khi có đồng ý rõ ràng |
| 16 | Nhật ký xem trang / hành vi | `user_activity_log`, `BehaviorGalaxyPage` | Nặng riêng tư, lợi ích thấp — đề nghị bỏ |
| 17 | Thiết bị & thông báo đẩy | `devices.js`, web-push | Khi có module cần thông báo |
| 18 | AI điền form từ mô tả | `POST /users/ai-fill-form` | Tiện, không gấp |
| 19 | UID Zalo để bot @mention | có | Khi tích hợp Zalo |
| 20 | Giới hạn số người theo gói | `checkUserLimit` | Khi bán theo gói |
| 21 | Thống kê việc theo người (được giao / đang làm / xong) | có | Phụ thuộc module Công việc |
| 22 | Chat phòng ban | `DepartmentChat`, 9 endpoint | Module riêng |

## 3. KHÔNG chép từ bản cũ (đã đo là lỗi)

- **Quyền ghi đè từng người** (`user_permission_overrides`, bulk overrides) — nguồn gốc rối quyền (bài học B3/B5).
  Thay bằng: tạo vai trò riêng (đã có "Nhân bản quyền").
- **Hai bộ middleware quyền** (`permission.js` + `newPermission.js`) và các `isProductionStaff()`… viết cứng.
- **Xoá cứng nhân viên** — thay bằng ẩn danh hoá (#3).
- **Mật khẩu mặc định** `tubep123` / `123456`.
- `users.role` + `user_roles` + `user_module_roles` song song — một người một vai trò mỗi công ty, có lịch sử.

## 4. Cần anh quyết

| Câu hỏi | Đề nghị |
|---|---|
| Có cần tầng **Team** dưới phòng ban không? | Dùng **phòng ban cha – con** (#5) thay team: một khái niệm thay vì hai |
| Có cần tầng **Khối** (bản cũ: Hệ sinh thái → Khối → Công ty) không? | Chưa — 2 HST thử đều phẳng. Thêm khi có HST > 10 công ty |
| Theo dõi **vị trí** nhân viên? | Không, trừ khi có quy trình xin đồng ý bằng văn bản |

## 5. Việc còn treo của chính bản mới

- Project Supabase đặt ở **Sydney (ap-southeast-2)** → mỗi truy vấn ~0,3 s từ Việt Nam. Dựng lại project ở Singapore khi lên thật.
- Máy dev có lúc mất IPv6 → dùng pooler IPv4 `aws-0-ap-southeast-2.pooler.supabase.com`, user `postgres.<ref>`.

- Thu hồi khoá secret + đổi mật khẩu DB (đã lộ trong chat) — chưa làm.
- Cấu hình SMTP + Redirect URLs trong Supabase để đăng ký / quên mật khẩu chạy thật.
- Chặn hai dòng công tác chồng ngày cùng công ty (`btree_gist`).
- Kiểm token bằng JWKS tại chỗ thay cho gọi `getUser` (đang đệm 60 giây).
- Chưa commit lần nào.
