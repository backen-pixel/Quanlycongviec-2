# Thiết kế phân quyền đa module (CRM · Sản xuất · LĐVC · module tự tạo) và luồng kéo thả

Ngày 15/11/2026. Bản đề xuất, **chưa làm**. Đọc từ code thật:

- **Bản cũ (main 1)** `C:\Projects\Quanlycongviec`: 79 file helper quyền / phạm vi (16.641 dòng) trong `backend/src/helpers/`,
  `congGhi/` (988 dòng), `routes/appModules.js` (1.736), `routes/flows.js` (975), `helpers/flowGraph.js`,
  `helpers/stageFlow.js`, `frontend/src/pages/ModuleFlowSetupPage.jsx` (3.241 dòng, `@xyflow/react`).
- **Bản viết lại dở (main 2)** `Quanlycongviec-main2/docs/ai-handoff/main2-quyen-luat-nhan-su/MA-TRAN-PHAN-QUYEN-main2.md`:
  ma trận vai × miền × hành động → phạm vi.
- **Bản mới hiện tại**: `co_quyen(cong_ty, quyen)`, `vai_tro_quyen` theo HST, RLS bằng token người dùng.

---

## 1. Bản cũ làm thế nào, và sai ở đâu (đã đo)

| # | Bản cũ làm | Hậu quả đo được | Bài học |
|---|---|---|---|
| L1 | Tên vai viết cứng trong `Set` (`crmAccessRoles.js`: `'admin'`, `'superadmin'`, `'super_admin'`, `'administrator'`…) | `admin` **không** có `company_id` = admin toàn hệ thống. Quên gán công ty là leo quyền | Code chỉ hỏi **mã quyền**, không bao giờ hỏi tên vai |
| L2 | Mỗi module một bộ vai (`user_module_roles`: crm 9 vai, production 5, logistics 3), `users.role` "suy ra" để JWT cũ không vỡ | 3 nguồn vai song song; `crm_production_admin` nằm ở 2 module | Một người một vai mỗi công ty; vai chứa quyền của **nhiều** module |
| L3 | Phạm vi khu vực đọc từ JWT (`crm_region_ids`) | Đổi khu vực phải chờ token hết hạn; người đã chuyển vẫn thấy | Phạm vi đọc từ DB mỗi lần (bản mới đã thế) |
| L4 | "Người liên quan" = hợp của **9 cột người** trên `projects` + `lead_members` + `project_production_staff` + người được giao việc (`staffProjectScope.js`) | Thêm 1 vai trên dự án = sửa ~6 file; có cột thiếu ở bản DB cũ phải `select` thử 2 lần | **Một bảng** người-trên-bản-ghi cho mọi module |
| L5 | Nhận diện giai đoạn bằng **tên cột tiếng Việt** (`classifyCrmPostWonManagedKind`: regex "san xuat", "lap dat"…) và tên Khối (`stageFlow.js`: `'Khối Kinh Doanh'`) | Đổi tên cột = mất cổng chặn | Giai đoạn mang **cờ** (`la_ban_giao`, `la_thang`, `la_huy`), không đoán từ tên |
| L6 | Công tắc trong hằng số (`CRM_PRODUCTION_LINK_STAGE_GATE = false`, "phải đổi ở CẢ hai file") và biến môi trường (`SX_STAFF_OWN_PROJECTS_ONLY`) | Cấu hình khác nhau giữa web và app; đổi phải deploy | Cấu hình là **dữ liệu theo công ty** |
| L7 | Backend chạy service_role → "quyền thật nằm ở đây" (JS). 79 file cổng, mỗi route tự gọi | Quên gọi 1 cổng = lộ (các phiếu T-250x "P0" đều là vá chỗ quên) | Quyền nằm ở **RLS + 1 hàm DB**; bản mới đã chọn đường này |
| L8 | Giấu tiền khách khỏi xưởng bằng **lọc response** (`customerFinanceVisibility.js`, 832 dòng, xoá key lúc phát) | Mỗi endpoint mới phải nhớ gắn guard; cache phải tính riêng | Cột nhạy cảm nằm **bảng riêng** có RLS riêng (như `nhan_vien_rieng_tu`) |
| L9 | Module tự tạo (`appModules.js`): quản lý chỉ `isAdminLike`, nhân viên vào được hay không theo `userHasEcosystemModuleAccess`, **không có** quyền theo hành động / phạm vi trên bản ghi | Ai vào module là thấy hết bản ghi của module | Module tự tạo dùng **cùng** ma trận với module có sẵn |
| L10 | Luồng (`flowGraph.js`): 11 loại nút (`module, condition, fork, join, wait, approve, end, report, ai_report, ai_deadline, notify`), lưu thêm `order_index` topo để "runtime cũ đọc `steps[idx+1]`" | Hai mô hình chạy song song (chuỗi + đồ thị); sửa luồng ảnh hưởng ngay bản ghi đang chạy (`projects.flow_id`, không có phiên bản) | Ít loại nút; luồng có **phiên bản**, bản ghi gắn phiên bản lúc bắt đầu |

**Main 2 làm đúng hướng** (giữ): ma trận `vai × miền × hành động → phạm vi`, vắng dòng = không quyền, `xem_pii` ghi nhật ký,
tách nhiệm vụ tiền (kế toán tạo, quản trị chốt). **Main 2 vướng**: miền nở ra ~60 (`giao_lap_*` 12 miền con, `e5_*` 6), 14 loại
quan hệ định nghĩa rải rác, ma trận phát hành bằng migration (bất biến theo PR) → **không chứa được module tự tạo**, HST không tự chỉnh.

---

## 2. Mô hình đề xuất

```
Quyền  =  vai trò  ×  module.đối tượng  ×  hành động   →   phạm vi
          (theo HST)  (có sẵn hoặc tự tạo)  (8 cố định)      (6 mức)
```

### 2.1 Hành động (8, cố định — code chỉ biết 8 chữ này)

| Mã | Nghĩa | Ghi chú |
|---|---|---|
| `xem` | Thấy bản ghi trong danh sách / chi tiết | |
| `xem_nhay_cam` | Thấy tiền khách, SĐT, địa chỉ… | Đọc qua hàm, **ghi nhật ký** mỗi lần (như lương) |
| `tao` | Tạo bản ghi | |
| `sua` | Sửa trường thường | |
| `chuyen_buoc` | Kéo sang giai đoạn khác trong module | Có thể bị **cổng giai đoạn** chặn thêm (§2.5) |
| `chot` | Duyệt / chốt (thắng deal, QC đạt, nghiệm thu) | Nút "duyệt" trên luồng dùng hành động này |
| `huy` | Huỷ / thua (không xoá) | Không có hành động "xoá cứng" |
| `quan_tri` | Sửa cấu hình module: giai đoạn, trường, mẫu việc | |

### 2.2 Phạm vi = cấp quản lý (6 mức, mức sau chứa mức trước — migration 020)

| Cấp | Mã | Thấy bản ghi / người nào | Lấy từ |
|---|---|---|---|
| Nhân viên | `ca_nhan` | Mình là **người phụ trách** | `ban_ghi.phu_trach_id` |
| Quản lý nhóm | `tham_gia` | Mình có tên trên bản ghi, **hoặc** người phụ trách là người mình quản lý trực tiếp. Trên hồ sơ nhân sự: người mình quản lý trực tiếp | `ban_ghi_nguoi`, `thanh_vien.quan_ly_id` |
| Quản lý khu vực | `khu_vuc` | Cùng khu vực **và cùng phòng ban** với mình (người quản lý khu vực không gắn phòng ban thì thấy cả khu vực) | `thanh_vien.khu_vuc_id`, `phong_ban_id` |
| Quản lý phòng ban | `phong_ban` | Cả phòng ban mình (mọi khu vực trong phòng) | `thanh_vien.phong_ban_id` |
| Quản lý công ty | `cong_ty` | Mọi bản ghi của công ty | |
| Quản lý HST | — | Mọi công ty trong HST | Chỉ quản trị HST, qua `hst_toi_quan_tri()` |

Từ 020, khu vực nằm **trong** phòng ban (trước đó là hai trục ngang hàng). Vai trò mẫu có sẵn một vai cho mỗi cấp:
`quan_tri` (Quản lý công ty), `quan_ly_phong_ban`, `quan_ly_khu_vuc`, `quan_ly_nhom`, `nhan_vien`; thêm `nhan_su` là vai theo chức năng.
Vai quản lý mặc định có mọi quyền module + duyệt nghỉ phép ở đúng cấp của mình, **không** có lương / CCCD, tài khoản, sửa hồ sơ.

**Khối (QLCV1) = module.** Không có cấp "khối": công ty tham gia module nào ghi ở `cong_ty_module` (quản trị HST chọn ở màn
Quy trình liên module). Công ty bỏ chọn không thấy module, không tạo được bản ghi mới; bản ghi cũ vẫn xem được.

**Quyền riêng từng người (022).** Ngoài vai trò, quản lý HST thêm / bớt từng quyền cho một người ở một công ty (`quyen_rieng`:
phạm vi = thêm hoặc đổi phạm vi, null = bớt). Quyền riêng thắng vai trò, trừ vai Quản lý công ty (luôn toàn quyền).
`co_quyen`, `trong_pham_vi`, `pham_vi_ban_ghi` cùng đọc qua `pham_vi_hieu_luc()` nên không có đường kiểm quyền nào bỏ sót.
Mỗi ô (vai trò × quyền) giữ **một** phạm vi — đủ cho mọi ca đã gặp, màn quyền chỉ là một ô chọn. Bản thân luôn nằm trong phạm vi.
`he_sinh_thai` không phải giá trị của ô: chỉ quản trị HST có, qua `hst_toi_quan_tri()`.

### 2.3 Module và đối tượng

| Module | Đối tượng (`module.doi_tuong`) | Ví dụ quyền |
|---|---|---|
| `crm` | `khach`, `co_hoi` (lead/deal một bảng, khác giai đoạn), `bao_gia` | `crm.co_hoi.chuyen_buoc` |
| `san_xuat` | `lenh_sx` | `san_xuat.lenh_sx.chot` (QC đạt) |
| `ldvc` | `lenh_giao_lap`, `doi` | `ldvc.lenh_giao_lap.xem_nhay_cam` (SĐT, địa chỉ khách) |
| `nhan_vien` (đã có) | `ho_so` | giữ mã cũ `nhan_vien.sua`… (đổi tên sau, không gấp) |
| module tự tạo | mỗi module **một** đối tượng `ban_ghi` | `m_bao_hanh.ban_ghi.sua` |

Giữ **một đối tượng chính mỗi module** khi được. Không tách miền con như main 2 (`giao_lap_lien_he`, `giao_lap_dia_chi`…):
dữ liệu nhạy cảm gộp vào **một** hành động `xem_nhay_cam`.

### 2.4 Khung bản ghi chung — điểm then chốt

**Mọi** module (có sẵn và tự tạo) đặt bản ghi lên **một bảng khung** `ban_ghi`. Quyền, Kanban, giai đoạn, người phụ trách,
bàn giao, luồng, nhật ký chỉ viết **một lần** trên bảng này.

```
ban_ghi              id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, ma, tieu_de,
                     phu_trach_id, phong_ban_id, khu_vuc_id, luong_phien_ban_id, trang_thai, tao_luc…
ban_ghi_nguoi        ban_ghi_id, nhan_vien_id, vai_tren_ban_ghi (phu_trach|tham_gia|theo_doi|truong_doi|…)
ban_ghi_lien_ket     tu_ban_ghi_id, den_ban_ghi_id, canh_id      ← sinh ra khi bàn giao
ban_ghi_nhay_cam     ban_ghi_id, du_lieu jsonb                   ← tiền khách, SĐT, địa chỉ; RLS riêng
─ phần riêng từng module (1-1 với ban_ghi, RLS = "thấy ban_ghi thì thấy dòng này") ─
co_hoi               ban_ghi_id, gia_tri, nguon, …               (CRM — cột có kiểu, có khoá ngoại)
lenh_sx              ban_ghi_id, …                               (Sản xuất)
lenh_giao_lap        ban_ghi_id, doi_id, ngay_hen, …             (LĐVC)
module tự tạo        ban_ghi.du_lieu jsonb, kiểm theo module_truong (định nghĩa trường)
```

Khoá ngoại ghép `(…, he_sinh_thai_id)` như hiện nay → bàn giao không bao giờ đi ra ngoài HST, kể cả có lỗi.

### 2.5 Giai đoạn và cổng chặn (dữ liệu, không code)

```
module_buoc   id, module_id, cong_ty_id, ten, thu_tu, mau,
              la_bat_dau, la_thang, la_huy, la_ban_giao,        ← cờ, thay cho đoán theo tên (L5)
              vai_duoc_chuyen_ra text[] null,                   ← null = ai có chuyen_buoc; có giá trị = chỉ các vai này (VD: chỉ QC rời bước QC)
              chan_khi_con_viec boolean                          ← còn việc "bắt buộc" chưa xong thì không kéo đi (cổng cũ của SX)
```

Kéo lùi luôn được (giống bản cũ). Cổng "thu đủ tiền mới giao" (`deliveryGate.js`) là một cổng trên bước `la_ban_giao` của CRM,
cấu hình `tat | canh_bao | chan` theo công ty — để sau khi có module tiền.

### 2.6 Một cửa cho mọi thay đổi giai đoạn

```sql
chuyen_buoc(p_ban_ghi uuid, p_buoc_moi uuid, p_ly_do text) returns jsonb   -- security definer
  1. co_quyen_ban_ghi(p_ban_ghi, 'chuyen_buoc')            -- quyền + phạm vi
  2. vai_duoc_chuyen_ra / chan_khi_con_viec               -- cổng giai đoạn
  3. cập nhật buoc_id, ghi nhật ký (app.ly_do)
  4. nếu luồng có cạnh rời bước này → bàn giao (§3.3) trong CÙNG giao dịch
```

Frontend và backend **không** tự đổi `buoc_id` (cột không cấp `update`). Không còn chuyện "kéo trên web khác kéo trên app".

---

## 3. Luồng kéo thả (canvas kiểu ghi chú)

### 3.1 Màn hình

Canvas `@xyflow/react` (bản cũ đã dùng, giữ). Mỗi nút là **một tấm thẻ như giấy note**: màu theo module, kéo tự do, phóng to /
thu nhỏ, mini-map. Thanh trái là "hộp module" (CRM, Sản xuất, LĐVC, các module tự tạo) — kéo ra canvas thành nút. Nối hai nút
bằng cách kéo từ cổng **một giai đoạn cụ thể** của nút này sang nút kia → đó là một **bàn giao**.

### 3.2 Loại nút (5, thay cho 11)

| Nút | Làm gì | Bản cũ tương ứng |
|---|---|---|
| **Module** | Một module, hiện danh sách giai đoạn làm các cổng ra | `module` |
| **Rẽ nhánh** | Chọn cạnh theo điều kiện trường (VD: `co_hoi.loai = 'tu_bep'` → xưởng A, còn lại → xưởng B) | `condition`, `fork` |
| **Duyệt** | Chờ người có quyền `chot` ở module đích bấm duyệt | `approve`, `wait` |
| **Thông báo** | Báo người / vai / phòng ban | `notify` |
| **Ghi chú** | Thẻ note thuần để chú thích, **không chạy** | (mới) |

Song song = một bước có nhiều cạnh ra (tự song song). Gộp = cờ `cho_du_tat_ca` trên nút nhận. Bỏ `report`, `ai_report`,
`ai_deadline`, `end` (kết thúc = bước `la_thang` / `la_huy` của module cuối).

### 3.3 Cạnh = bàn giao

```
luong_canh   tu_nut, tu_buoc_id, den_nut,
             cong_ty_dich       (cùng công ty | công ty cố định | "chọn lúc bàn giao")
             giao_cho           (người phụ trách nguồn | vai X ở công ty đích | phòng ban Y | người cụ thể)
             chep_truong jsonb  ({ "tieu_de": "tieu_de", "gia_tri": null … } — tiền KHÔNG chép mặc định)
             nguon_duoc_xem     (khong | tom_tat)        ← người bên nguồn thấy gì của bản ghi đích
```

Khi bản ghi chạm `tu_buoc_id`: `chuyen_buoc()` tạo `ban_ghi` mới ở module đích (bước `la_bat_dau`), gắn `ban_ghi_lien_ket`,
thêm người vào `ban_ghi_nguoi`, ghi nhật ký cả hai bên.

**Quyền sau bàn giao:** người bên đích thấy bản ghi theo **vai của họ ở công ty đích** (không thừa hưởng gì từ nguồn). Người bên
nguồn chỉ thấy **tóm tắt** (bước hiện tại, ngày hẹn) qua liên kết, không bao giờ thấy `ban_ghi_nhay_cam` của bên kia — thay cho
832 dòng lọc response ở L8.

### 3.4 Phiên bản

`luong` → `luong_phien_ban` (nháp | phát hành, phát hành thì bất biến). Bản ghi bắt đầu luồng gắn `luong_phien_ban_id`, chạy
hết đời theo bản đó. Sửa luồng = tạo bản nháp mới → phát hành; bản ghi đang chạy không bị ảnh hưởng (sửa L10).

Quyền: `luong.quan_tri` — mặc định chỉ quản trị HST (luồng thường đi qua nhiều công ty, VD công ty bán → xưởng → đội lắp).

---

## 4. Trong DB: vẫn một đường quyền

```sql
-- quyen: thêm module / đối tượng / hành động, và he_sinh_thai_id (null = module có sẵn; có giá trị = module tự tạo của HST đó)
-- vai_tro_quyen: thêm pham_vi (mặc định 'cong_ty' → các quyền nhân viên hiện có giữ nguyên nghĩa)

co_quyen(cong_ty, quyen)                 -- giữ, = "có quyền ở BẤT KỲ phạm vi nào trong công ty" (dùng cho nút "Thêm", menu)
co_quyen_ban_ghi(ban_ghi, hanh_dong)     -- mới, một hàm, mọi module
pham_vi_cua_toi(module, hanh_dong)       -- mới, trả tập (cong_ty, pham_vi, phong_ban[], khu_vuc[]) → policy RLS dùng dạng
                                         --   (select …) để Postgres tính MỘT lần mỗi câu lệnh, không mỗi dòng
```

Module tự tạo: khi tạo, sinh sẵn 8 dòng `quyen` cho nó; **chỉ quản trị HST** có quyền tới khi cấp cho vai khác (mặc định đóng).

Hiệu năng cần đo trước khi chốt: danh sách 50 dòng trên 100.000 bản ghi, phạm vi `tham_gia`, mục tiêu < 100 ms. Chỉ mục:
`ban_ghi (cong_ty_id, module_id, buoc_id)`, `ban_ghi (phu_trach_id)`, `ban_ghi_nguoi (nhan_vien_id, ban_ghi_id)`.

---

## 5. Phản biện chính đề xuất này

| Rủi ro | Mức | Cách giảm |
|---|---|---|
| **Khung chung quá tham** — dồn CRM/SX/LĐVC vào `ban_ghi` + `jsonb` thành EAV, báo cáo tiền khó, mất khoá ngoại | Cao | Chỉ **khung** (người, bước, phạm vi) là chung; dữ liệu nghiệp vụ module có sẵn ở **bảng có kiểu**. `jsonb` chỉ cho module tự tạo |
| **Canvas trước module** — bản cũ dựng trang luồng 3.241 dòng khi các module còn đi theo đường riêng nên phải giữ 2 runtime | Cao | Thứ tự làm: phạm vi → khung + CRM → SX → LĐVC → **rồi mới** canvas. Canvas không có ≥ 2 module thật thì không có gì để nối |
| Ma trận phình — 4 module × ~6 đối tượng × 8 hành động × 6 phạm vi × N vai: màn quyền khó dùng | Trung bình | Màn quyền nhóm theo module, mỗi ô là ô chọn phạm vi (trống = không); có **vai mẫu** (Sale, Trưởng phòng KD, Quản đốc, QC, Đội lắp, Kế toán) để chép |
| `chuyen_buoc` trong DB làm luôn bàn giao → hàm lớn, khó test | Trung bình | Bàn giao là hàm riêng `ban_giao(canh, ban_ghi)` gọi từ `chuyen_buoc`; test SQL theo bảng chân trị như các file `database/tests/` hiện có |
| Rẽ nhánh theo điều kiện là "mini ngôn ngữ" | Trung bình | Chỉ so sánh `trường = / ≠ / > / < giá trị` và `trong danh sách`; không biểu thức tự do |
| Không có quyền ghi đè từng người — sẽ có người xin "cho riêng anh A xem thêm" | Thấp | Đã chốt ở docs/03: tạo vai riêng. Quan hệ `tham_gia` (thêm A vào bản ghi) giải quyết phần lớn ca thật |
| Quyền theo **trường** (ẩn từng cột với từng vai) | Thấp | Không làm. Chỉ 2 lớp: thường / nhạy cảm |

**Không chép từ bản cũ:** tên vai viết cứng, `user_module_roles`, phạm vi trong JWT, nhận giai đoạn theo tên, công tắc trong
hằng số / biến môi trường, lọc tiền ở response, 2 runtime luồng, 6 loại nút luồng thừa, `order_index` topo.

---

## 6. Thứ tự làm đề xuất

| Bước | Việc | Phụ thuộc |
|---|---|---|
| Q1 ✅ | `pham_vi` vào `vai_tro_quyen`, `trong_pham_vi()` / `co_quyen_tren_nv_tai()`, quyền `nhan_vien.xem`, màn Phân quyền chọn phạm vi — **xong 15/11/2026, migration 008**. `co_quyen_ban_ghi` dời sang Q2 (cần bảng `ban_ghi`) | — |
| Q2 | Khung `ban_ghi`, `ban_ghi_nguoi`, `module`, `module_buoc`, `chuyen_buoc()` + test chân trị | Q1 |
| Q3 | **CRM** trên khung: khách, cơ hội (Kanban), người phụ trách, khu vực, phòng ban | Q2, EmployeePicker (docs/03 #10) |
| Q4 | Sản xuất (lệnh SX, cổng QC) | Q2 |
| Q5 | LĐVC (lệnh giao lắp, đội, SĐT/địa chỉ nhạy cảm) | Q2 |
| Q6a ✅ | **Thiết kế** luồng: danh mục module + giai đoạn (`module`, `module_buoc`), canvas kéo thả, kiểm tra luật, phát hành phiên bản — **xong 16/11/2026, migration 009** (anh chọn làm canvas trước) | Q1 |
| Q6b ✅ | **Chạy** luồng — **xong 17/11/2026, migration 023**: trigger `luong_khi_vao_buoc` khi bản ghi vào giai đoạn → bàn giao sang module đích (giao theo người phụ trách nguồn / vai trò, ít việc mở nhất), nút Duyệt (`luong_cho_duyet`, chuông + chi tiết việc), Thông báo (`thong_bao`, realtime), Rẽ nhánh theo trường. Chưa có: "người bàn giao chọn công ty lúc chuyển" (tạm cùng công ty), gộp `cho_du_tat_ca` | Q2–Q5 |
| Q7 | Module tự tạo: định nghĩa trường, giai đoạn, quyền tự sinh, xuất hiện trong hộp module của canvas | Q2, Q6 |

## 7. Cần anh quyết

| Câu hỏi | Đề nghị |
|---|---|
| Khung chung `ban_ghi` cho **mọi** module (có sẵn + tự tạo)? | **Có**, kèm bảng có kiểu cho module có sẵn (§2.4) |
| 6 mức phạm vi đủ chưa (thiếu "đội / nhóm"?) | Đủ; đội lắp = quan hệ `truong_doi` / `tham_gia` trên lệnh, không thêm tầng tổ chức |
| Bàn giao sang **công ty khác** trong HST (bán → xưởng) có cần ngay không? | Có ở thiết kế (khoá ghép đã cho phép), bật ở Q6 |
| Ai sửa luồng? | Chỉ quản trị HST; quản trị công ty sửa giai đoạn module của công ty mình |
| Làm Q1 ngay? | Có — cần trước mọi module nghiệp vụ |
