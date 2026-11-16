# Kế hoạch module Quản lý nhân viên — Quanlycongviec-2

Ngày 14/11/2026. Soạn sau khi đo ba nơi: dự án cũ `C:\Projects\Quanlycongviec`,
Supabase mới `pipjbnnlfzkqvvdxmncx`, và repo này (đang rỗng, chỉ có README).

---

## 1. Hiện trạng đo được

### Dự án cũ — `C:\Projects\Quanlycongviec`

| Đo | Số |
|---|---|
| Bảng DB | ~284 (45 bảng chỉ cho Tổ chức / Phân quyền) |
| File migration | 797 |
| Backend | 132.417 dòng, 94 file route |
| Frontend | 210.442 dòng, 541 file `.jsx` |
| File màn hình lớn nhất | `CRMDashboard.jsx` 12.765 dòng |
| Màn hình nhân viên | `UsersPage.jsx` 2.490 dòng |
| Commit | 1.570 |

### Supabase mới — `pipjbnnlfzkqvvdxmncx` **KHÔNG rỗng**

| Đo | Số |
|---|---|
| Bảng / view | 181 |
| Hàm RPC | 778 |
| RPC riêng cho tổ chức & quyền (`to_chuc_*`, `quyen__*`) | **72** |
| Dữ liệu đếm được | 1 tenant, 10 công ty, 1 project_root |
| Quyền bảng | `service_role` **bị chặn** `SELECT` thẳng — mọi đường vào đi qua RPC |

Kiến trúc của nó nhất quán:

- RPC đọc: `(u uuid, obj uuid, d jsonb)`
- RPC ghi: `(p_actor uuid, p_id uuid, p_data jsonb)`
- Cổng quyền duy nhất: `quyen__xet(u, c, mien, hanh_dong, p_quan_he[])`

**Không tìm thấy nguồn SQL của 778 hàm này trên máy** (đã quét các thư mục trong
`C:\Projects`). Nếu nó chỉ nằm trong DB thì xóa DB = mất hẳn, không có git để lấy lại.

### Supabase `wlgpcrykuemptxmmgkfu` (anh bảo "chuyển qua") — **bản sao hệ cũ, có dữ liệu thật**

| Đo | Số |
|---|---|
| Bảng / RPC | 366 / 83 — đúng schema dự án cũ (`zalo_contacts`, `crm_*`, `backup_741_vpt_lead_owner`…) |
| `users` | 145 |
| `customers` | **11.001** |
| `crm_leads` | 948 (mới nhất 04/11/2026) |
| `zalo_contacts` | 359 |
| `tasks` | 4.656 |
| `schema_migrations` | 13 dòng (727, 729, 730… chạy tháng 10/2026) |
| Supabase Auth | 0 người dùng (hệ cũ tự giữ mật khẩu trong `users.password`) |

Đây là dữ liệu khách thật (tên, số điện thoại). Hệ quả cho kế hoạch:

- **Không xóa, không chạy thử trên project này.** Luật cũ vẫn đúng: không dùng CSDL
  có dữ liệu thật để làm thử.
- Nó là **nguồn để nhập nhân viên** (145 người) vào hệ mới — không phải nơi viết code thử.
- Dev cần một project Supabase **trắng** thứ tư (gói Free cho 2 project mỗi tổ chức).

`.env` ở máy hiện trỏ vào project này, đã nằm trong `.gitignore`.

---

## 2. Phản biện yêu cầu "xóa hết database làm lại"

### 2.1. Thứ anh định xây đã nằm sẵn trong đó

| Việc của module nhân viên | RPC đã có |
|---|---|
| Danh sách nhân viên | `to_chuc_nguoi_dung_danh_sach(u, obj, d)` |
| Thêm nhân viên | `to_chuc_nguoi_dung_tao(p_actor, p_id, p_data)` |
| Hồ sơ: xem / sửa | `to_chuc_ho_so_doc`, `to_chuc_ho_so_sua` |
| Khóa / mở khóa / khóa khẩn | `to_chuc_nguoi_dung_khoa`, `_mo_khoa`, `_khoa_khan` |
| Đề nghị khóa, hủy, từ chối | `to_chuc_khoa_de_nghi`, `_huy_de_nghi`, `_tu_choi` |
| Quyền của một người | `to_chuc_nguoi_dung_quyen(p_actor, p_company, p_id)` |
| Cấp / thu vai trò | `to_chuc_vai_cap`, `to_chuc_vai_thu` |
| Phòng ban | `to_chuc_phong_ban_them / sua / ngung / danh_sach` |
| Chức danh | `to_chuc_chuc_danh_them / sua / ngung / doc` |
| Thành viên công ty (có vòng đời) | `to_chuc_thanh_vien_them / ngung / danh_sach` |
| Khu vực | `to_chuc_khu_vuc_*`, `to_chuc_xep_khu_vuc` |
| Sinh mã nhân viên | `to_chuc__ma_nv_moi(t)` |
| Việc chờ của tổ chức | `to_chuc_viec_cho(p_actor)` |

Backend của module nhân viên **đã có**. Phần thiếu là **giao diện** — đúng phần anh
định làm bằng Stitch. Xóa rồi viết lại 72 hàm này là làm lại việc đã làm.

### 2.2. Xóa là không lui lại được

Nếu không có file `.sql` nguồn, sau `DROP SCHEMA public CASCADE` thì 778 hàm biến mất
vĩnh viễn. Bản backup point-in-time của Supabase chỉ có ở gói trả phí và phải bật trước.

### 2.3. Nhưng lý do muốn xóa có thể chính đáng — chữa rẻ hơn

| Nếu anh bực vì | Cách chữa đúng |
|---|---|
| Logic nằm trong DB, không có trong git, không ai đọc được | `pg_dump --schema-only` ra file, commit vào repo này. ~1 giờ, không mất gì |
| Schema làm dở, tên lộn xộn | Dump ra, đọc, bỏ dần bảng chết. Xóa có chọn lọc |
| Dữ liệu thử lẫn lộn | `TRUNCATE` dữ liệu, **giữ** bảng và hàm |
| Muốn đổi hẳn kiến trúc (bỏ RPC, đưa logic lên Node) | Quyết định lớn, đáng bàn — nhưng dump trước rồi mới xóa |

**Đề nghị:** chưa xóa gì. Dump schema vào repo trước. Lúc đó xóa hay giữ vẫn kịp,
và xóa trở thành việc lui lại được.

### 2.4. Khóa bí mật đã lộ

Khóa `sb_secret_…` (toàn quyền, bỏ qua RLS), khóa publishable và một chuỗi trông như
mật khẩu CSDL đã được dán vào khung chat. Việc cần làm, bất kể giữ hay xóa DB:

1. Supabase → Settings → API Keys → thu hồi khóa secret cũ, tạo khóa mới.
2. Settings → Database → đổi mật khẩu CSDL.
3. Khóa mới chỉ để trong `.env` ở máy; `.env` nằm trong `.gitignore` ngay từ commit đầu.

---

## 3. Cốt lõi lấy từ dự án cũ (giữ)

1. **`company_id` trên mọi bảng + cách ly tenant.** Hướng đúng, chỉ cần gọn hơn.
2. **Audit 9 trường** — mỗi thao tác để lại dấu vết.
3. **Bảng `rules` có phiên bản và ngày hiệu lực** — đổi một con số không phải sửa code.
   DB mới đã có `rules`, `rule_keys`, `luat_*`, `permission_rules`.
4. **Khung 6 bước**: tư tưởng → công thức → số hóa → hiện thực → báo cáo → sửa chữa.
5. **Mã nhân viên sinh theo bộ đếm** (`code_sequences` cũ → `ma_nv_dem` mới).
6. **Sổ migration** (`schema_migrations`) — DB mới đã có.

---

## 4. Bài học từ dự án cũ (tránh)

Mỗi bài học đo được trên code cũ.

**B1 — Bảng `users` 30 cột trộn bốn thứ.** Đăng nhập (`email`, `password`,
`google_id`) + hồ sơ nhân sự (`salary`, `date_of_birth`, `emergency_contact`) + hồ sơ
mạng xã hội (`bio`, `cover_url`) + chỗ ngồi trong tổ chức. Ai đọc được danh sách nhân
viên là đọc được lương.
→ Tách: tài khoản / hồ sơ nhân sự / thành viên tổ chức / quyền.

**B2 — Năm khái niệm "thuộc về" song song.** `company_id`, `tenant_id`,
`department_id`, `team_id`, `primary_division_id`, cộng `user_companies`,
`user_company_regions`, `ecosystem_unit_members`, `division_members`. Bàn giao 10/11
ghi rõ: ba nhân viên `company_id` rỗng nhưng vẫn thuộc phòng sản xuất HCB, nên luật
suy công ty phải đi qua ba nhánh dự phòng.
→ Một bảng thành viên duy nhất, có ngày bắt đầu và kết thúc.

**B3 — Hai bộ middleware quyền chạy cùng lúc.** `permission.js` (05/03/2026) và
`newPermission.js` (07/03/2026). Ghi chú trong code: truy vấn sai cột khiến RBAC
**luôn trả về rỗng** một thời gian.
→ Một đường quyết định quyền. DB mới làm đúng: `quyen__xet`.

**B4 — Quyền mặc định mở khi không phải production.**
`permissionFailOpen()` trả `true` khi `NODE_ENV !== 'production'`. Quên đặt biến một
lần là mở toang.
→ Fail-closed, không có công tắc mở.

**B5 — Vai trò đóng cứng trong code.** `isProductionStaff`, `isAccountingUser`,
`WORKSHOP_MODULE_RESOURCES`, `isAdminLike` rải trong middleware. Thêm chức danh mới
phải sửa code và deploy.
→ Vai trò và quyền là dữ liệu.

**B6 — 797 file migration, không ai dựng lại DB từ số 0 được.**
→ Mỗi lần đổi schema một file, có sổ, dựng lại được từ đầu.

**B7 — File màn hình 2.490–12.765 dòng.**
→ Trần mềm 400 dòng một file màn hình.

**B8 — Nghỉ việc chỉ là `is_active = false`.** Không ngày nghỉ, không người nhận
bàn giao, việc cũ mồ côi.
→ Vòng đời thử việc → chính thức → nghỉ, có ngày, dữ liệu cũ vẫn truy được.

---

## 5. Kế hoạch (giả định: GIỮ schema hiện có)

### Giai đoạn 0 — Chặn, phải xong trước (nửa ngày)

| # | Việc | Vì sao |
|---|---|---|
| 0.1 | Thu hồi khóa secret, đổi mật khẩu CSDL | Đã lộ trong chat |
| 0.2 | `pg_dump --schema-only` → `database/baseline.sql`, commit | Biến mọi thay đổi sau thành lui lại được |
| 0.3 | `.gitignore` chặn `.env`, `*.local.*` | Từ commit đầu |
| 0.4 | Anh chốt giữ hay xóa (mục 6) | Đổi toàn bộ phần dưới |

### Giai đoạn 1 — Đăng nhập và danh tính (1–2 ngày)

Mọi RPC đều cần `p_actor` / `u`. Chưa biết ai đang đăng nhập thì không gọi được hàm
nào, nên đây là việc đầu tiên — không phải màn hình danh sách.

- Supabase Auth (email + mật khẩu) → JWT.
- Nối `auth.uid()` ↔ `users.id`.
- Màn đăng nhập + giữ phiên.
- **Kiểm:** đăng nhập xong gọi `to_chuc_quyen_cua_toi` ra được quyền. Không ra → dừng, chưa làm giao diện.

### Giai đoạn 2 — Bốn màn hình nhân viên (2–3 ngày)

| Màn hình | RPC |
|---|---|
| Danh sách (lọc công ty / phòng ban / trạng thái) | `to_chuc_nguoi_dung_danh_sach` |
| Hồ sơ một người | `to_chuc_ho_so_doc`, `to_chuc_nguoi_dung_quyen` |
| Thêm / sửa | `to_chuc_nguoi_dung_tao`, `to_chuc_ho_so_sua`, `to_chuc__ma_nv_moi` |
| Khóa / mở khóa | `to_chuc_nguoi_dung_khoa`, `_mo_khoa`, `to_chuc_khoa_de_nghi` |

Quy ước từ màn hình đầu:

- Một file `rpc.js` duy nhất bọc lời gọi RPC.
- Nút không có quyền thì ẩn; backend vẫn chặn lần nữa.
- Mỗi file màn hình ≤ 400 dòng.
- Lương và thông tin cá nhân chỉ hiện khi `quyen__xet` cho phép.

### Giai đoạn 3 — Phòng ban, chức danh, vai trò (2 ngày)

`to_chuc_phong_ban_*`, `to_chuc_chuc_danh_*`, `to_chuc_vai_cap` / `vai_thu`,
`to_chuc_ma_tran_doc`.

### Stitch nằm ở đâu

Stitch làm **bố cục lần đầu** cho 4 màn hình giai đoạn 2: sinh HTML + Tailwind, rồi
chuyển thành component React.

Phản biện về Stitch:

- Nó sinh HTML rời, **không phải design system** — mỗi màn hình lệch màu/khoảng cách
  một chút. Chốt token màu, chữ, khoảng cách trước, rồi ép đầu ra về bộ token đó.
- Nó không biết quyền, trạng thái rỗng, lỗi mạng, phân trang — hơn nửa công việc thật
  của một màn hình danh sách.
- Sau 4 màn hình đầu, chép component đã có nhanh hơn sinh mới.
- Stitch MCP **chưa cắm vào phiên làm việc này**. Cách rẻ nhất: anh dựng trên
  stitch.withgoogle.com rồi đưa file HTML xuất ra.

---

## 6. Việc cần anh chốt

| # | Câu hỏi | Mặc định nếu chưa trả lời |
|---|---|---|
| Q1 | Giữ 181 bảng + 778 RPC, hay xóa làm lại? | **Giữ.** Dump ra file trước |
| Q2 | Nếu xóa: xóa cả cấu trúc, hay chỉ dữ liệu thử? | Chỉ dữ liệu (`TRUNCATE`) |
| Q3 | Web gọi thẳng RPC Supabase, hay có backend Node đứng giữa? | Gọi thẳng — DB thiết kế theo hướng đó |
| Q4 | Tôi được chạy lệnh ghi lên `pipjbnnlfzkqvvdxmncx` không? | **Không.** Tôi soạn SQL, anh chạy |
| Q5 | `wlgpcrykuemptxmmgkfu` (11.001 khách thật) dùng làm gì? | **Chỉ đọc**, làm nguồn nhập nhân viên. Dev chạy trên project trắng riêng |
| Q6 | Gói `@supabase/server` (anh dán hướng dẫn) → có backend Node đứng giữa | Hợp với Q3 = "có backend". Chờ anh chốt Q3 mới cài |

---

## 7. Đã làm — 14/11/2026

Anh chốt: bỏ hệ cũ, dùng `wlgpcrykuemptxmmgkfu`, xoá sạch làm lại.

1. **Sao lưu trước khi xoá:** `backup/wlgpcrykuemptxmmgkfu-public-20261114.dump` (44 MB,
   `pg_dump -Fc` schema `public`, nằm ngoài git). Đã đọc lại: 361 bảng, khớp từng số
   dòng (customers 11.001, crm_leads 948, users 145, tasks 4.656, zalo_contacts 359).
   Khôi phục: `pg_restore --no-owner -d "<chuỗi kết nối>" <file>`.
2. **Xoá schema `public`**, dựng lại với grant fail-closed (anon / authenticated không có
   quyền mặc định trên bảng hay hàm).
3. **`database/001_nhan_vien.sql`** — 10 bảng: `cong_ty`, `phong_ban`, `chuc_danh`,
   `vai_tro`, `vai_tro_quyen`, `nhan_vien`, `nhan_vien_rieng_tu`, `thanh_vien`, `nhat_ky`,
   `schema_migrations`. Một hàm quyền `co_quyen()`. Thao tác: `tao_nhan_vien`,
   `cho_nghi_viec`, `xem_rieng_tu` (ghi nhật ký mỗi lần xem), `ghi_rieng_tu`.
4. **`database/tests/001_nhan_vien.test.sql`** — chạy rồi ROLLBACK, đạt hết: cách ly
   công ty A/B, nhân viên thường không xem được lương người khác, không đọc thẳng được
   bảng lương, người nghỉ việc mất quyền nhưng vẫn tra được, nhật ký không chứa số lương,
   anon bị chặn. Gọi API thật bằng khoá publishable → `permission denied`.

**Chưa làm:** tạo tài khoản quản trị đầu tiên (giai đoạn 1), giao diện, Stitch, nhập
145 nhân viên từ bản sao lưu.
