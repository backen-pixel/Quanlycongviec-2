# ADR 0001 — Pipeline theo công ty và khu vực

- **Trạng thái:** ĐÃ CHỐT HƯỚNG (20/11/2026, cả 4 điểm mục 6 theo nháp) — bước 1–3 đã làm ở migration 110 (xem mục 7)
- **Ngày:** 20/11/2026
- **Phạm vi:** khung module (mọi module, không riêng CRM) — `module`, `module_buoc`, `ban_ghi`, luồng (canvas)

## 1. Bối cảnh

Yêu cầu: mỗi công ty có nhiều khu vực, **mỗi khu vực một pipeline với bộ giai đoạn riêng**
(khu vực A có bước mà khu vực B không có).

Hiện nay pipeline treo ở cấp **hệ sinh thái**:

```
he_sinh_thai → module → module_buoc        ← một bộ giai đoạn, mọi công ty trong HST dùng chung
cong_ty      → khu_vuc                     ← nhánh khác, không chạm module_buoc
ban_ghi (cong_ty_id, khu_vuc_id, buoc_id)  ← chỗ duy nhất hai nhánh gặp nhau
```

Nên hôm nay không làm được giai đoạn riêng cho một khu vực, và cũng không làm được cho riêng một công ty.

### QLCV1 đã giải bài này thế nào (`C:\Projects\Quanlycongviec`)

- `crm_pipelines (company_id, region_id NULL = chung cả công ty)` → `crm_pipeline_stages (pipeline_id, …, canonical_slug)`;
  `crm_leads (region_id, pipeline_id, stage_id)`. Migration 21 (theo công ty), 428 (thêm `region_id`, tách VPT ra HCM / Q2 / CT).
- Chọn pipeline cho thẻ: `region_id` trùng → đoán theo tên pipeline ↔ tên khu vực → pipeline hay dùng nhất → mặc định công ty
  (`helpers/crmTaxonomyCache.js` `getPipelineIdForCompanyRegion`).
- Thẻ đổi khu vực / công ty: ánh xạ giai đoạn theo `canonical_slug` → `order_index` gần nhất → cột đầu
  (`helpers/crmLeadCompanyTransfer.js` `resolveTargetPipelineAndStage`).

Chỗ QLCV1 từng hỏng, bên mình phải tránh:

1. Đoán pipeline **theo tên**, khoá thật `region_id` có sau. → Bên mình: khoá thật ngay từ đầu, không đoán.
2. Kanban từng nhận **140 giai đoạn trộn từ 10 pipeline** vì gọi khi chưa có `pipeline_id` (`CRMDashboard.jsx` ~4155).
   → Bên mình: không có API nào trả giai đoạn "của cả module"; luôn theo một pipeline.
3. Tách khu vực bằng **migration riêng cho từng công ty** (428 chỉ VPT). → Bên mình: tạo pipeline trên màn hình.

## 2. Quyết định

Thêm **một tầng pipeline** giữa module và giai đoạn. Không gắn thẳng `khu_vuc_id` vào `module_buoc`
(khu vực thuộc công ty, module thuộc HST — gắn thẳng thì thiếu `cong_ty_id` và kiểm chéo công ty rất dễ thủng).

```
module (HST)
  └─ module_pipeline (id, module_id, he_sinh_thai_id, cong_ty_id NULL, khu_vuc_id NULL, ten, dang_hoat_dong)
       └─ module_buoc (… + pipeline_id NOT NULL, ma_chuan NOT NULL)
ban_ghi.buoc_id   ← giữ nguyên; pipeline của thẻ = pipeline của bước. KHÔNG thêm ban_ghi.pipeline_id
```

### 2.1 Bảng

- `module_pipeline`
  - `unique (module_id, cong_ty_id, khu_vuc_id)` với `nulls not distinct` (PG15+) — mỗi chỗ đúng một pipeline.
  - `khu_vuc_id` có giá trị thì `cong_ty_id` phải có: `check (khu_vuc_id is null or cong_ty_id is not null)`.
  - FK `(khu_vuc_id, cong_ty_id) → khu_vuc(id, cong_ty_id)` (khu_vuc đã có `unique (id, cong_ty_id)`),
    và công ty phải cùng HST với module (kiểm trong hàm ghi, như các bảng khác).
- `module_buoc`
  - `pipeline_id not null`, giữ `module_id` (nhiều truy vấn đang lọc theo nó).
  - `ma_chuan text not null`, `unique (pipeline_id, ma_chuan)` — mã ổn định của một bước, dùng để ánh xạ giữa các pipeline
    và cho KPI. Tương đương `canonical_slug` của QLCV1, nhưng do quản trị tự đặt, không phải danh sách cố định.

### 2.2 Chọn pipeline — một hàm duy nhất

`pipeline_cua(module, cong_ty, khu_vuc)` trả pipeline đang dùng theo thứ tự:

1. (công ty, khu vực)
2. (công ty, NULL) — chung cả công ty
3. (NULL, NULL) — mặc định của HST, **chính là bộ giai đoạn đang có hôm nay**

`buoc_bat_dau(module, cong_ty, khu_vuc)` = bước `bat_dau` của pipeline trên. Thay mọi chỗ đang tự viết
`where module_id = … and loai = 'bat_dau' … limit 1` (14 lần xuất hiện trong `database/*.sql`, gồm `tao_ban_ghi`,
`luong_ban_giao` 023, chia lead 031/032, hội thoại 030/033/034/037/039). Bỏ sót một chỗ = thẻ rơi vào pipeline sai, không báo lỗi.

### 2.3 Chuyển giai đoạn và đổi khu vực

- `chuyen_buoc`: bước đích phải **cùng pipeline** với bước hiện tại (thêm vào điều kiện đang có `module_id = b.module_id`).
- Đổi `khu_vuc_id` / `cong_ty_id` của thẻ: nếu pipeline mới khác pipeline cũ thì ánh xạ bước
  theo `ma_chuan` → không có thì về `bat_dau` của pipeline mới; ghi `nhat_ky` cả bước cũ lẫn bước mới.
  Bước đích ánh xạ ra là `thang` / `huy` mà người đổi không có quyền `chot` / `huy` → chặn, không lách quyền qua đường đổi khu vực.

### 2.4 Luồng (canvas) — rủi ro lớn nhất

Hiện cạnh của canvas có `tu_cong = module_buoc.id` (009, `kiem_luong`) và trigger `luong_khi_vao_buoc` (023) so
`c ->> 'tu_cong' = new.buoc_id::text`. Có pipeline riêng thì mỗi khu vực có **id bước khác**:
thẻ khu vực Q2 vào "Chốt hợp đồng (Q2)" không khớp cạnh nào → **bàn giao sang Sản xuất lặng lẽ không chạy**.

Quyết định: **so theo `ma_chuan`, không theo id.** Cạnh vẫn lưu id bước (không phải sửa đồ thị đã phát hành);
lúc chạy, trigger lấy `ma_chuan` của bước trên cạnh và so với `ma_chuan` của `new.buoc_id`, cùng module.
Hệ quả phải chấp nhận: pipeline riêng **muốn đi tiếp theo luồng thì phải có bước cùng `ma_chuan`** với cổng ra.
Màn sửa pipeline cảnh báo khi bỏ một `ma_chuan` đang là cổng ra của luồng đang chạy.

Module đích của bàn giao: thẻ mới lấy `buoc_bat_dau(module_dich, cong_ty_dich, khu_vuc của người nhận)`.

### 2.5 Giao diện

| Màn | Thay đổi |
|---|---|
| Quy trình › module | Danh sách pipeline của module; "Tạo pipeline cho công ty / khu vực" = **chép từ pipeline đang áp** (giữ `ma_chuan`), rồi sửa |
| `SuaModule` | Sửa giai đoạn **của một pipeline**; thêm ô `ma_chuan` (tự sinh, sửa được) |
| `ModulePage` Kanban | Vẫn **một mục CRM** ở thanh bên; công ty chọn ở ô công ty trên thanh đầu như hôm nay (`?company=`). Cột = giai đoạn của **một** pipeline. Công ty có ≥ 2 pipeline thì hiện thêm **dải tab khu vực** cạnh nhóm Tổng quan / Kanban / Danh sách (`?khu_vuc=`), bắt chọn một. Tab khu vực đổi cột chứ không lọc thẻ nên không nằm trong `HopLoc` (docs/05 §9: tab, kiểu xem không tính là bộ lọc); công ty chỉ một pipeline thì không hiện dải này |
| `ModulePage` Danh sách / Tổng quan | Xem được nhiều khu vực; cột giai đoạn hiện tên bước, nhóm số liệu theo `ma_chuan` |
| API `GET /luong/module`, `banGhi.js` | Thôi nhúng `buoc:module_buoc(...)` theo module; trả theo pipeline |

## 3. Phương án đã loại

| Phương án | Lý do loại |
|---|---|
| `module_buoc.khu_vuc_id` (đề xuất đầu) | Thiếu tầng công ty; module là cấp HST nên kiểm khu vực ↔ HST phải tự làm ở mọi hàm |
| Mỗi khu vực một module riêng (`crm_hcm`, `crm_q2`) | Nổ quyền `<module>.*` theo khu vực; báo cáo, canvas, khối phải nhân bản; module là cấp HST nên công ty khác cũng thấy |
| Thêm `ban_ghi.pipeline_id` như QLCV1 | Hai nguồn sự thật (`pipeline_id` và pipeline của `buoc_id`) — QLCV1 phải viết code giữ hai thứ khớp nhau |
| Đoán pipeline theo tên như QLCV1 lúc đầu | Đã hỏng ở QLCV1 |

## 4. Chuyển dữ liệu

Mỗi module hiện có → một `module_pipeline (cong_ty NULL, khu_vuc NULL)`; mọi `module_buoc` hiện có gắn vào đó,
`ma_chuan = 'b' || thu_tu`. Không đụng `ban_ghi`, không đụng đồ thị luồng. Sau migration, hành vi **giống hệt hôm nay**
cho tới khi có người tạo pipeline riêng.

`module_buoc_mau` thêm `ma_chuan`; CRM mẫu đặt mã dễ đọc: `tiep_nhan`, `tu_van`, `bao_gia`, `chot`, `huy`.

**Hoàn tác:** chỉ an toàn khi **chưa có pipeline riêng nào**. Có rồi thì rollback phải ánh xạ thẻ về pipeline mặc định
theo `ma_chuan` trước khi xoá — file rollback làm việc đó và từ chối chạy nếu có thẻ không ánh xạ được.

## 5. Thứ tự làm

1. Migration: bảng + chuyển dữ liệu + `pipeline_cua` / `buoc_bat_dau` + thay 14 chỗ chọn `bat_dau` + `chuyen_buoc` + trigger luồng.
   Test SQL: thẻ khu vực A không kéo sang bước khu vực B; đổi khu vực ánh xạ đúng; luồng đi tiếp từ pipeline riêng; khu vực công ty khác bị chặn.
2. Backend: API giai đoạn theo pipeline.
3. Frontend: Quy trình (tạo / chép pipeline), `SuaModule`, Kanban chọn khu vực.
4. Màn đổi khu vực của thẻ hiện trước bước sẽ rơi vào.

Bước 1 áp lên DB thật trước khi deploy bước 2–3. Riêng bước 1 giữ được hành vi cũ nên deploy độc lập được.

## 6. Đã chốt (20/11/2026)

1. **Tạo / sửa pipeline:** chỉ quản trị HST (như sửa module hôm nay). Quản trị công ty chưa được tự sửa.
2. **Kanban:** công ty có ≥ 2 pipeline thì **bắt chọn một khu vực**, không có "tất cả khu vực" (gộp cột là nguồn lỗi của QLCV1).
   Danh sách và Tổng quan vẫn xem gộp.
3. **`ma_chuan`:** tự do theo module, quản trị đặt. Chưa có danh sách cố định kiểu 16 mã tủ bếp của QLCV1 —
   khi KPI cần so giữa các HST thì mở ADR mới.
4. **Đổi khu vực của thẻ đã kết thúc** (`thang` / `huy`): ánh xạ theo `ma_chuan` như thẻ đang mở, giữ nguyên `ket_thuc_luc`;
   pipeline mới không có bước kết thúc cùng mã thì **chặn đổi** — không mở lại thẻ đã đóng, cũng không để thẻ nằm ở bước của pipeline khác.

## 7. Đã làm — migration 110 (25/11/2026)

- Bảng, chuyển dữ liệu, `pipeline_cua` / `buoc_bat_dau`, thay chỗ chọn `bat_dau` (trên DB lúc làm chỉ còn 4 hàm: `tao_ban_ghi`,
  `tao_the_khach`, `chuyen_lead_noi_bo`, `luong_den`), `chuyen_buoc`, trigger luồng, KPI `vao_buoc` theo `ma_chuan`.
- Thêm **trigger `ban_ghi_dung_pipeline`** làm lưới an toàn: hàm nào còn tự chọn `bat_dau` theo module (vd 130 `tao_the_san_xuat`)
  thẻ vẫn vào đúng pipeline; đổi công ty / khu vực ánh xạ theo `ma_chuan` ngay trong trigger.
- Khác nháp mục 2.3: thẻ **đang mở** không bao giờ bị ánh xạ vào bước kết thúc — rơi về cột bắt đầu (không cần kiểm quyền chốt / huỷ).
- `tao_pipeline` chép pipeline đang áp và **chuyển luôn thẻ đang ở chỗ đó** sang bước cùng mã (cùng mã → luồng không chạy lại, KPI không tính lại).
- Giao diện: Cài đặt module › Giai đoạn chọn / tạo pipeline, ô mã chuẩn trong `SuaPipeline`; Kanban có dải tab khu vực khi công ty có ≥ 2 pipeline.
- Chưa làm: cảnh báo khi bỏ `ma_chuan` đang là cổng ra của luồng; tắt / xoá pipeline; `module_buoc_mau.ma_chuan` (mẫu vẫn `b1…`);
  Tổng quan / báo cáo nhóm theo `ma_chuan`; tab Hạn xử lý chỉ sửa pipeline mặc định (pipeline riêng chép hạn lúc tạo);
  màn đổi khu vực của thẻ hiện trước bước sẽ rơi vào (bước 4).
