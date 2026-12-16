# Chấm công: đặc tả và kế hoạch

Lập 02/12/2026. **Trạng thái: [đề xuất]**, bản nháp, chưa ai duyệt.
Theo CLAUDE.md 2.1 và docs/13 TT5: phần mới phải có đặc tả 6 mục và được anh duyệt trước khi viết code. Tài liệu này chưa sinh migration, chưa có code.

**Nền xây** (ADR-0001):
- Xây ở QLCV-2. Mục "Chấm công" đang là "Sắp có" trong nhóm "Nghỉ phép & lịch" (`frontend/src/lib/phanHe.js:30`).
- Dựa trên phần đã có: lịch làm việc, ngày lễ, đơn nghỉ, bảng lương (011, 050, 350), báo cáo ngày (027), lịch lắp (262, 271).
- QLCV1 **không có** chấm công giờ vào/ra (mục 0.2). Luồng người dùng không có gì để chép, phải làm mới.
- Luật lấy từ docs/13: TT1 (bản ghi nhận, điểm chốt, sổ chỉ ghi thêm), TT3 luật 7 (nhân sự là vùng chặt nhất), TT5, TT6, TT7.
- **Lương do đội AI giữ** (CLAUDE.md 2.9, docs/15 mục 3.3). Chấm công chỉ đưa **số công** sang. Không sửa thân hàm lương (mục 3.4).

**Nguồn đã đọc (02/12):**
- QLCV-2: `database/011_nghi_phep_bang_luong.sql`, `050_tach_nhiem_luong.sql`, `350_sua_luong_codex.sql`, `027_bao_cao_ngay.sql`, `013_lich_vang_dong_nghiep.sql`, `060_khoi_tep.sql`, `262_lap_dat_ban_giao.sql`, `263_lap_dat_quyen_cau_hinh.sql`, `271_ke_hoach_vc_ld.sql`; `frontend/src/lib/phanHe.js`, `pages/NghiPhep.jsx`, `LichLamViec.jsx`, `BangLuong.jsx`, `LichLapTuan.jsx`; `README.md:90,111`; `docs/09:122`, `docs/18:138,213`, `docs/adr/0003-san-xuat.md:90`.
- QLCV1 `origin/main` (chỉ đọc): `database/509_crm_daily_reports.sql`, `backend/src/routes/crmDailyReports.js`, `docs/ai-team/quyet-dinh/ADR-002-phap-os-trong-tubep.md:18,224`. `origin/main2`: `docs/ai-handoff/main2-quyen-luat-nhan-su/KE-HOACH-2-GIAI-DOAN-va-NHAN-SU.md:109,244`.

---

## 0. Hiện trạng

### 0.1 QLCV-2 đã có gì (kiểm kê có bằng chứng)

| Việc | Có gì | Ở đâu |
|---|---|---|
| Lịch làm việc theo công ty | Bảng `lich_lam_viec`: công từng thứ (0 / 0,5 / 1), `gio_vao`, `gio_ra`, `nghi_trua_phut`. Chặn > 10 giờ/ngày, > 48 giờ/tuần (Điều 105 BLLĐ). Sửa cần `to_chuc.sua`, có nhật ký. Mặc định T2–T7 đủ công (anh chốt L4) | `011:31`, `050:40–55` |
| Ngày lễ | `ngay_le_mau`, `ngay_le` theo công ty; công ty mới tự chép | `011:55–80` |
| Đếm công theo lịch | `cong_trong_khoang(cong_ty, tu, den, tru_le)`; `ngay_lam_viec_trong_khoang(...)` (đếm ngày cho ngưỡng 14 ngày BH) | `050:57`, `050:67` |
| Đơn nghỉ | Bảng `don_nghi` (5 loại, nửa ngày, chờ duyệt / đã duyệt / từ chối / đã huỷ). Gửi qua `gui_don_nghi`; duyệt qua `duyet_don_nghi` (quyền `nghi_phep.duyet` theo phạm vi, không tự duyệt); huỷ qua `huy_don_nghi`. Quỹ phép: `phep_nam_quy`, `so_du_phep` | `011:103–160, 430–500`; `050:520, 542`; `350:313` |
| Lịch vắng đồng nghiệp | `lich_vang(cong_ty, tu, den)` | `013:6` |
| Bảng lương | `ky_luong` (cột `cong_chuan`), `phieu_luong` (cột `cong_lam_viec`, `nghi_co_luong`, `nghi_khong_luong`, `cong_huong_luong`, `luong_theo_cong`, `phu_cap_*`, `thuong`, `khau_tru_khac`). Hàm `tinh_lai_phieu`, `tinh_ky_luong`, `chot_ky_luong`, `mo_chot_ky_luong`, `thang_da_chot` | `011:176–420`; thân mới nhất ở `350:21, 182, 224` |
| **Lương lấy công từ đâu hôm nay** | Từ **lịch**, không từ chấm công: `v_lv := cong_trong_khoang(...)` rồi trừ nghỉ không lương đã duyệt. Chú thích gốc: "chưa có chấm công → coi như đủ công" | `350:67, 93, 99`; `011:5`; giao diện `BangLuong.jsx:146` |
| Chặn chốt lương khi nguồn đổi | `chot_ky_luong` từ chối nếu đơn nghỉ, hồ sơ, vị trí đổi sau `ky_luong.tinh_luc` (LUONG-3) | `050:1–30` chú thích; `350:224–260` |
| Báo cáo hằng ngày | Phiếu kế hoạch / kết quả theo mẫu vai trò (`bcn_*`). Tự ghi rõ: "chấm công kiểu phiếu kế hoạch / kết quả, **không phải giờ vào ra**". Không bắt báo cáo ngày nghỉ tuần, lễ, nghỉ phép cả ngày | `027:1–11` |
| Dữ liệu riêng tư nhân viên | `nhan_vien_rieng_tu`, chỉ qua `xem_rieng_tu()` / `ghi_rieng_tu()`, quyền `nhan_vien.xem_rieng_tu` | `001:93, 256, 269`; `050:181` |
| Tệp đính kèm | Kho tệp có giới hạn cỡ và loại tệp | `060:30` |
| Đội lắp và lịch lắp | Vai `doi_lap` (quyền ldvc theo phạm vi `tham_gia`); người tham gia thẻ ở `ban_ghi_nguoi`; ngày lắp, số ngày lắp trên thẻ LĐ; trang Lịch lắp tuần | `263:19–35`; `262:439, 503`; `271:37, 80–91`; `pages/LichLapTuan.jsx` |
| Ca làm | **Chưa có.** Chỉ có một giờ vào/ra chung cho cả công ty trong `lich_lam_viec` | — |
| Lượt chấm, máy chấm, định vị, Wi-Fi | **Chưa có.** Không bảng, không cột toạ độ nào trong `database/` | grep `toa_do|vi_do|kinh_do|geolocation|wifi` không ra bảng nào |
| Tăng ca | **Chưa có.** Phiếu lương không có cột tăng ca; README ghi "Chưa có chấm công / tăng ca" | `README.md:90` |
| Trang | `/leave` (Nghỉ phép), `/calendar` (Lịch làm việc & Ngày lễ), `/daily-reports`, `/payroll`. Route backend: `nghiPhep.js`, `lich.js`, `bangLuong.js`, `luong.js`, `baoCaoNgay.js` | `phanHe.js:26–35`; `backend/src/routes/` |
| Nhập Excel | Hộp nhập Excel dùng lại được | `frontend/src/components/module/khoi/HopNhapExcel.jsx` |

### 0.2 QLCV1 có gì

- **Không có chấm công giờ vào/ra.** Chữ "chấm công" ở QLCV1 là **báo cáo ngày** theo mẫu Excel (`database/509_crm_daily_reports.sql:2`, `crmDailyReports.js:2`). QLCV-2 đã chuyển phần này thành 027.
- Tài liệu của chính QLCV1 xác nhận: "TuBep không có dữ liệu về lương, chấm công…" (`ADR-002-phap-os-trong-tubep.md:18`); "`task_time_logs` không phải chấm công" (dòng 224).
- `main2` để chấm công máy và ca làm ra ngoài kế hoạch nhân sự (`KE-HOACH-2-GIAI-DOAN-va-NHAN-SU.md:109, 244`).
- `vc-mobile` của QLCV1 có chụp ảnh nhưng **không định vị** (docs/modules/lap-dat-van-chuyen.md mục 0).
- Câu hỏi cũ còn mở: "Giờ công lấy từ đâu: người tự khai trong báo cáo ngày, hay chờ chấm công?" (`docs/09:122`, Q4).

---

## 1. Tư tưởng hoá

**Mục tiêu:** bảng công tháng **đúng và được người làm đồng ý** trước khi tính lương. Không ai bị trừ công mà không biết và không được khiếu nại (sàn hợp tình, docs/13 TT6).

**KPI** (chỉ được chọn một thì chọn số 1):
1. **Chốt công đúng hạn và sạch:** kỳ công chốt trước ngày hạn của tháng sau, với 0 ngày "chưa rõ" (mục 2, L7).
2. **Tỉ lệ ngày phải sửa tay:** số ngày có đơn sửa công / tổng ngày công. Đo độ tin của từng cách chấm. Cao thì cách chấm đó có vấn đề, không phải người.
3. **Thời gian duyệt đơn sửa công:** giờ từ lúc gửi tới lúc duyệt.

Số lần đi muộn **chỉ đếm**, chưa gắn lương thưởng (docs/13 TT4 luật 6 cùng tinh thần: anh chưa quyết thì chưa gắn).

**Ranh giới:**
- Chấm công **không tính tiền**. Chỉ ra số công, số giờ. Tiền do lương tính (đội AI).
- **Không phạt tiền** (Điều 127 BLLĐ 2019 cấm phạt tiền, cắt lương thay kỷ luật). Xem Q-CC3.
- **Không theo dõi vị trí liên tục.** Chỉ kiểm vị trí đúng lúc người bấm chấm. Không nhận diện khuôn mặt (dữ liệu sinh trắc).
- AI **không đọc** dữ liệu chấm công (TT3 luật 7: nhân sự là vùng chặt nhất). Có test chứng minh.
- Ảnh chấm ở công trình **không ra khỏi công ty**: không gửi xưởng, không vào bình luận thẻ.

**Chủ dữ liệu:**
- Lượt chấm: chính nhân viên (tự chấm), hoặc máy chấm (nhập file), hoặc đội trưởng lắp (chấm cho đội ở công trình).
- Bảng công: nhân sự công ty.

**Quyết định cần người (nặng về tình):** duyệt đơn sửa công, xác nhận ngày "chưa rõ", duyệt tăng ca, chốt và mở chốt kỳ công.

## 2. Công thức hoá (luật "nếu … thì …")

| # | Luật | Nhãn |
|---|---|---|
| L1 | Mỗi lần chấm là một **lượt chấm**: giờ lấy theo **máy chủ** (không nhận giờ từ điện thoại), kèm cách chấm, kết quả kiểm (đạt / không đạt), thiết bị. Lượt chấm chỉ ghi thêm, không sửa, không xoá (T1, T4) | [đề xuất, theo docs/13 TT1] |
| L2 | **Bốn cách chấm**, công ty bật cách nào thì dùng cách đó: (a) app/web ở văn phòng, kiểm **mạng văn phòng**; (b) app/web ngoài văn phòng, kiểm **vị trí trong bán kính** điểm chấm; (c) **ảnh tại công trình** gắn thẻ Lắp đặt; (d) **máy chấm công**, nhập file. Lượt "không đạt" vẫn ghi, hiện cờ cho người duyệt | [đề xuất] |
| L3 | **Ca làm:** chưa khai ca thì dùng giờ vào/ra của `lich_lam_viec` (một ca chung). Khai ca rồi thì mỗi người mỗi ngày một ca (xếp ca theo tuần mẫu). Ca qua đêm tính cho ngày bắt đầu ca | [đề xuất] |
| L4 | **Công một ngày** = công của ngày đó theo lịch (`cong_ngay`: 0 / 0,5 / 1) nếu có lượt vào và lượt ra hợp lệ. Thiếu một lượt → "thiếu lượt", chờ người. Nghỉ phép đã duyệt, ngày lễ, ngày nghỉ tuần lấy từ bảng đã có, không chấm | [đề xuất] |
| L5 | **Đi muộn / về sớm:** tính số phút so với giờ ca, trừ số phút cho phép (mặc định 0, công ty đặt). Chỉ **đếm** và hiện. Có trừ công hay không: Q-CC3 | [CHỜ ANH CHỐT] |
| L6 | **Tăng ca:** phải có **đơn tăng ca** duyệt trước (hoặc duyệt bù trong 2 ngày). Giờ tăng ca = phần giao giữa giờ đã duyệt và giờ chấm thực. Chia theo loại ngày: thường / nghỉ tuần / lễ, và giờ đêm 22h–6h. Chặn vượt trần luật: 40 giờ/tháng, 200 giờ/năm (Điều 107 BLLĐ 2019; một số ngành 300) | Hợp pháp [đề xuất cách làm] |
| L7 | Ngày làm việc **không có lượt chấm, không có đơn** → "chưa rõ". Không tự trừ công. Người quản lý xác nhận (vắng không phép / quên chấm / công tác) hoặc nhân viên gửi đơn sửa | [đề xuất, theo T2 luật 3 "chưa chốt thì chờ"] |
| L8 | **Công tác / ở công trình:** ngày có thẻ Lắp đặt mà nhân viên là người tham gia, trong khoảng ngày lắp → mặc định "ở công trình". Không tính đi muộn theo giờ văn phòng. Công tính khi có ảnh chấm ở công trình (L2c) hoặc đội trưởng xác nhận | [đề xuất] |
| L9 | **Đơn sửa công:** loại quên chấm / chấm sai / công tác / tăng ca. Người duyệt khác người gửi (như `duyet_don_nghi`). Duyệt xong thì công ngày tính lại; lượt chấm gốc giữ nguyên, đơn là một dòng mới | [đề xuất] |
| L10 | **Bảng công tháng:** từ ngày 1 tới hạn xác nhận (mặc định ngày 3 tháng sau), nhân viên xem bảng công tạm của mình và gửi đơn sửa. Hết hạn và 0 ngày "chưa rõ" thì người có quyền **chốt**. Chốt rồi không sửa; muốn sửa phải **mở chốt có lý do**, ghi nhật ký | [đề xuất] |
| L11 | **Nhập file máy chấm:** mỗi dòng (mã máy + mã chấm công + giờ) chỉ ghi một lần (khoá duy nhất, T1 luật 2). Mã chấm công chưa nối với nhân viên → dòng chờ, không tự đoán | [đề xuất, theo T1 luật 3] |
| L12 | **Điểm nối lương:** lương chỉ đọc số công của **kỳ công đã chốt**. Công ty chưa bật chấm công thì lương giữ cách cũ (đủ công theo lịch). Mở chốt kỳ công sau khi lương đã tính → lương phải tính lại trước khi chốt (như LUONG-3) | [đề xuất; lương do đội AI làm] |
| L13 | Ngưỡng (phút cho phép muộn, bán kính, hạn xác nhận, số ngày duyệt bù tăng ca) là **thiết lập công ty có nhật ký**. Khi Móng K8 (luật có phiên bản, 596) gộp thì chuyển sang đó | [đề xuất, theo TT5 luật 3] |

## 3. Số hoá (dữ liệu, quyền)

### 3.1 Dữ liệu cần thêm

Mỗi bảng có `he_sinh_thai_id`, `cong_ty_id` NOT NULL, khoá ngoại ghép theo công ty, RLS bật, `revoke` anon (T4 luật 8). Ghi chỉ qua hàm.

| Bảng | Cột chính | Ghi chú |
|---|---|---|
| `cham_cong_cai_dat` | công ty, cách được bật (a/b/c/d), phút cho phép muộn, hạn xác nhận, số ngày duyệt bù tăng ca, bật/tắt chấm công | Một dòng mỗi công ty. Tắt = lương giữ cách cũ (L12) |
| `diem_cham` | công ty, tên, loại `mang` \| `vi_tri`, dải IP công khai của văn phòng, toạ độ + bán kính (m) | Toạ độ ở đây là của **văn phòng**, không phải của người |
| `ca_lam` | công ty, tên, giờ vào, giờ ra, nghỉ giữa ca, qua đêm | Đợt 2. Đợt 1 dùng `lich_lam_viec` |
| `xep_ca` | nhân viên, ca, từ ngày, thứ trong tuần | Đợt 2 |
| `cham_cong_lan` (lượt chấm) | nhân viên, `luc` (giờ máy chủ), `kieu` vào/ra, `cach` (mang / vi_tri / cong_trinh / may / ho), `dat` (đạt / không), `ly_do_khong_dat`, `ban_ghi_id` (thẻ LĐ, nếu ở công trình), `tep_id` (ảnh), `nguoi_ghi` (khác nhân viên khi đội trưởng chấm hộ), `ma_ngoai` (khoá duy nhất cho máy chấm) | **Chỉ ghi thêm**: trigger chặn UPDATE/DELETE như sổ (K5). **Không lưu toạ độ của người**: chỉ lưu `dat` và khoảng cách làm tròn tới 50 m (Q-CC1) |
| `cham_cong_ma_may` | nhân viên, mã máy, mã chấm công | Nối mã trên máy chấm với nhân viên |
| `don_cong` | nhân viên, ngày, loại (`quen_cham`, `sai_gio`, `cong_tac`, `tang_ca`), giờ đề nghị, lý do (≤ 500 ký tự), tệp, trạng thái, người duyệt, lúc duyệt | Theo đúng mẫu `don_nghi` (011:103) |
| `cong_ngay` (công từng ngày) | nhân viên, ngày, ca, giờ vào/ra lấy từ lượt, phút muộn, phút về sớm, công, giờ tăng ca theo loại, trạng thái (`du`, `thieu_luot`, `chua_ro`, `vang_khong_phep`, `nghi_phep`, `le`, `cong_trinh`, `cong_tac`) | **CSDL tự tính** từ lượt + đơn + lịch (T4 luật 7), không nhận số từ client. Khoá khi kỳ chốt |
| `ky_cong` | công ty, tháng, trạng thái (`mo` / `da_chot`), chốt bởi, lúc chốt, lần chốt đầu | Như `ky_luong` (011:176). Mở chốt ghi nhật ký có lý do |

- Ảnh chấm công là tệp nhóm "Chấm công", **riêng tư**: chỉ chính người, người duyệt trong phạm vi và nhân sự xem được. Máy bỏ dữ liệu GPS trong ảnh trước khi lưu (như ảnh gửi xưởng, ADR-0003:90).
- Bảng công là **chứng từ lao động tiền lương**: giữ lượt chấm và công ngày ít nhất 5 năm (Luật Kế toán; kế toán xác nhận). Ảnh giữ ngắn hơn: Q-CC2.

### 3.2 Ai được gì

| Việc | Nhân viên | Quản lý trực tiếp | Đội trưởng lắp | Nhân sự | Quản trị công ty |
|---|---|---|---|---|---|
| Tự chấm vào/ra | ✔ | ✔ | ✔ | ✔ | ✔ |
| Chấm hộ đội ở công trình (ảnh, chọn người) | — | — | ✔ (người trong thẻ LĐ của mình) | — | — |
| Xem công của mình, gửi đơn sửa công / tăng ca | ✔ | ✔ | ✔ | ✔ | ✔ |
| Xem công người khác | — | ✔ (phạm vi) | ✔ (đội, chỉ ngày ở công trình) | ✔ | ✔ |
| Duyệt đơn sửa công, tăng ca; xác nhận "chưa rõ" | — | ✔ (phạm vi, không tự duyệt) | — | ✔ | ✔ |
| Nhập file máy chấm, nối mã máy | — | — | — | ✔ | ✔ |
| Chốt / mở chốt kỳ công | — | — | — | ✔ | ✔ |
| Cài đặt: cách chấm, điểm chấm, ca, ngưỡng | — | — | — | — | ✔ (`to_chuc.sua`, như lịch làm việc) |

**Quyền mới** [đề xuất, ít nhất có thể]:
- `cham_cong.xem` (theo phạm vi 6 cấp, như `bao_cao_ngay.xem`).
- `cham_cong.duyet`: hoặc **dùng lại** `nghi_phep.duyet` để cùng một người duyệt đơn nghỉ và đơn công. Xem Q-CC4.
- `cham_cong.chot` (phạm vi công ty), giao mặc định cho vai `nhan_su`, `quan_tri`.
- Cài đặt dùng lại `to_chuc.sua`.
- Mọi kiểm quyền qua `co_quyen()` / `co_quyen_tren_nv()` (CLAUDE.md mục 4). Không `if vai = …`.

### 3.3 Hàm (cửa ghi, cửa đọc)

- Cửa ghi: `cham_cong(p_kieu, p_cach, p_ban_ghi, p_tep)` (server tự lấy giờ, tự kiểm IP / khoảng cách); `cham_ho_cong_trinh(p_ban_ghi, p_nguoi[], p_tep)`; `gui_don_cong`, `duyet_don_cong`, `huy_don_cong`; `xac_nhan_ngay(p_nv, p_ngay, p_trang_thai, p_ly_do)`; `nhap_may_cham(p_dong jsonb)`; `chot_ky_cong`, `mo_chot_ky_cong(p_ky, p_ly_do)`.
- Cửa đọc ngay từ đợt đầu (TT5 luật 2): `cong_cua_toi(thang)`, `bang_cong(cong_ty, thang)` (danh sách có trần, theo phạm vi), `don_cong_cho_duyet(cong_ty)`.
- Tính lại: `tinh_cong_ngay(p_nv, p_ngay)` chạy khi có lượt mới, đơn duyệt, đơn nghỉ duyệt/huỷ, đổi lịch. Không chạy khi kỳ đã chốt.

### 3.4 Điểm nối sang lương (đội AI làm, phần này chỉ cấp số)

- Chấm công cấp **một hàm chỉ đọc**: `cong_thang(p_cong_ty, p_thang)` → mỗi nhân viên: công làm việc thực, công công tác / công trình, nghỉ có lương, nghỉ không lương, ngày vắng không phép, giờ tăng ca theo 4 loại (ngày thường, nghỉ tuần, lễ, đêm), tổng phút muộn / về sớm. Chỉ trả số khi `ky_cong` đã chốt; chưa chốt thì báo lỗi rõ.
- Chỗ lương sẽ phải đổi (để đội AI quyết, **phần này không sửa**):
  - `tinh_lai_phieu` (thân mới nhất `350:21`): dòng `v_lv := cong_trong_khoang(...)` (350:67) thay bằng số từ `cong_thang` khi công ty bật chấm công.
  - `phieu_luong` chưa có cột tăng ca: đội AI thêm cột và cách tính hệ số (150% / 200% / 300%, đêm +30%, Điều 98 BLLĐ 2019).
  - `chot_ky_luong` (350:224): thêm điều kiện "kỳ công mở lại sau `tinh_luc`" vào kiểm LUONG-3.
  - `tinh_ky_luong`: từ chối khi công ty bật chấm công mà kỳ công chưa chốt.
- Chuỗi Móng 581, 594, 595 của đội AI cũng định nghĩa lại các hàm lương này (docs/15 mục 3.3). Mọi thay đổi lương phải gộp thân với chuỗi đó, không viết đè.

## 4. Hiện thực hoá (màn hình, luồng)

1. **Nút Chấm công** trên đầu trang (web chạy trên điện thoại, docs/18 Q-E2): một nút "Vào ca" / "Ra ca". Hiện cách đang dùng và kết quả kiểm. Không đạt thì vẫn ghi, hiện "Gửi đơn sửa công" ngay đó.
   - **Mạng văn phòng (a):** trình duyệt **không đọc được tên Wi-Fi**. Cách làm trên web: máy chủ kiểm **IP công khai** của mạng văn phòng. Muốn kiểm đúng tên Wi-Fi thì cần app riêng (Q-E2).
   - **Vị trí (b):** trình duyệt hỏi quyền vị trí đúng lúc bấm. Máy chủ chỉ giữ "trong / ngoài bán kính" (Q-CC1).
2. **Trang Chấm công** (`/attendance`, thay mục "Sắp có" ở `phanHe.js:30`). Ba thẻ:
   - **Công của tôi:** lịch tháng, mỗi ngày một ô màu theo trạng thái; bấm ô xem lượt chấm, gửi đơn.
   - **Bảng công:** người × ngày, theo phạm vi. Bộ lọc là nút + hộp thoại kéo được (`HopLoc`, docs/05). Ô "chưa rõ" và "thiếu lượt" nổi lên đầu. Xuất CSV.
   - **Đơn chờ duyệt:** duyệt / từ chối có ghi chú, như trang Nghỉ phép.
3. **Đội lắp ở công trình:** trên thẻ Lắp đặt (khối Lệnh lắp đặt) thêm nút "Chấm công ở công trình": chụp ảnh, chọn người có mặt (chỉ người tham gia thẻ). Ảnh không hiện trong bình luận thẻ.
4. **Nhập máy chấm:** dùng lại `HopNhapExcel.jsx`. Bước nối mã máy với nhân viên; dòng chưa nối để riêng.
5. **Chốt kỳ công:** nút "Chốt công tháng" chỉ bật khi hết hạn xác nhận và 0 ngày "chưa rõ". Sau chốt, trang Bảng lương hiện "Công lấy từ kỳ công đã chốt".
6. **Cài đặt** (trong `/calendar`, cạnh lịch làm việc): bật cách chấm, điểm chấm, ngưỡng; đợt 2 thêm ca và xếp ca.
7. **AI:** không có công cụ AI nào cho chấm công. Tắt AI không ảnh hưởng.
8. **Dùng chung với phần khác:** `lich_vang` (013) thêm trạng thái "ở công trình"; báo cáo ngày (027) không bắt báo cáo ngày đã xác nhận vắng.
9. **Trang mới phải khai** đường dẫn + mục menu ở `phanHe.js` và mô tả màn ở `backend/src/ai/kien-thuc/huong-dan.json` (CLAUDE.md mục 4). File màn ≤ 400 dòng.

## 5. Báo cáo hoá

- **Nhật ký** (chỉ mã, không chữ tự do, T4 luật 5): chấm hộ, duyệt / từ chối đơn, xác nhận ngày, nhập file, nối mã máy, chốt, mở chốt (lý do ở bảng phụ), đổi cài đặt.
- **KPI tự tính** (mục 1) theo công ty, phòng ban, tháng.
- **Cảnh báo khi hỏng âm thầm:**
  - Một cách chấm có tỉ lệ "không đạt" tăng vọt trong ngày (vd. văn phòng đổi nhà mạng, IP đổi) → báo quản trị công ty, không phạt người.
  - Ngày làm việc trôi qua mà cả công ty 0 lượt chấm → báo nhân sự (máy chấm hỏng, chưa nhập file).
  - Còn ngày "chưa rõ" khi sắp tới hạn chốt → nhắc quản lý.
  - Tăng ca của một người sắp chạm trần tháng / năm → nhắc người duyệt.

## 6. Sửa chữa hoá

- Mỗi đơn sửa công là một lần "người sửa hệ thống". Hằng tháng nhân sự xem tỉ lệ sửa theo cách chấm (KPI 2): cách nào sai nhiều thì sửa cài đặt (IP, bán kính) trước khi nghi người.
- Mỗi lần mở chốt kỳ công có lý do. Xem lại hằng quý xem luật nào cần đổi (hạn xác nhận quá ngắn, ngưỡng quá chặt).

## 7. Kiểm chứng (xong khi)

- Mỗi luật L1–L13 có test SQL: đỏ trước khi làm, xanh sau khi làm.
- Test bắt buộc:
  - lượt chấm không sửa, không xoá được (kể cả quản trị);
  - giờ chấm do máy chủ đặt, client gửi giờ thì bỏ qua;
  - không tự duyệt đơn của mình;
  - **test chéo công ty**: nhân viên, quản lý, đội trưởng lắp của công ty khác không thấy lượt, ảnh, bảng công (CLAUDE.md 2.5);
  - đội trưởng chỉ chấm hộ được người tham gia thẻ LĐ của mình;
  - AI không đọc được bảng chấm công (TT3 luật 7);
  - kỳ công đã chốt thì không ghi được; `cong_thang` không trả số khi chưa chốt;
  - tăng ca vượt 40 giờ/tháng bị chặn.
- Đụng dữ liệu nhân viên và là nguồn của tiền lương → thêm **Codex 0 CHẶN** (CLAUDE.md 2.5).

---

## 8. Ba danh sách

### 8.1 Dùng lại được gì

| Thứ có sẵn | Dùng cho |
|---|---|
| `lich_lam_viec`, `ngay_le`, `cong_trong_khoang`, `ngay_lam_viec_trong_khoang` (011, 050) | Công chuẩn từng ngày, ca mặc định, ngày lễ |
| `don_nghi` + `gui_don_nghi` / `duyet_don_nghi` / `huy_don_nghi` | Ngày nghỉ phép không cần chấm; **mẫu** cho `don_cong` |
| Quyền `nghi_phep.duyet`, `to_chuc.sua`, phạm vi 6 cấp, `co_quyen_tren_nv_tai` (008:71) | Người duyệt, người cài đặt |
| `ky_luong` + `thang_da_chot` + LUONG-3 | **Mẫu** cho `ky_cong`, chốt / mở chốt |
| Thẻ LĐ, `ban_ghi_nguoi` (người tham gia), ngày lắp, số ngày lắp (262, 271), vai `doi_lap` (263) | Chấm ở công trình, mặc định "ở công trình" |
| Kho tệp (060), luật bỏ GPS khỏi ảnh (ADR-0003:90) | Ảnh chấm công |
| `HopNhapExcel.jsx`, `HopLoc`, trang `NghiPhep.jsx` (147 dòng) | Nhập máy chấm, bộ lọc, khuôn trang duyệt đơn |
| `lich_vang` (013), báo cáo ngày (027) | Hiện "ở công trình"; không bắt báo cáo ngày vắng |
| Nhật ký không xoá (Móng K5, 587), luật có phiên bản (K8, 596) khi gộp | Sổ chấm công, ngưỡng |

### 8.2 Phải trình anh Hùng

| # | Câu hỏi | Đề xuất | Ảnh hưởng |
|---|---|---|---|
| Q-CC1 | **Dữ liệu vị trí** khi chấm ngoài văn phòng: có thu không, giữ gì? (NĐ 13/2023 xếp vị trí cá nhân là dữ liệu nhạy cảm; phải báo và có đồng ý của người lao động) | Chỉ hỏi vị trí đúng lúc bấm; máy chủ chỉ giữ "trong / ngoài bán kính" + khoảng cách làm tròn 50 m; **không** giữ toạ độ; nhân viên ký đồng ý một lần trong hồ sơ. Phương án giữ như cũ: không dùng vị trí, chỉ mạng văn phòng + đơn sửa | L2b, `cham_cong_lan` |
| Q-CC2 | **Ảnh chấm công** (công trình): ai xem, giữ bao lâu? Xoá ảnh là xoá không khôi phục | Chỉ người trong ảnh, người duyệt, nhân sự xem; giữ 3 tháng sau khi chốt kỳ công rồi xoá tự động; lượt chấm (giờ) giữ ≥ 5 năm. Lịch xoá tự động là luật anh phát hành một lần | L2c, lưu trữ |
| Q-CC3 | **Đi muộn / về sớm có trừ tiền không?** Điều 127 BLLĐ 2019 cấm phạt tiền, cắt lương thay kỷ luật | **Không trừ tiền.** Chỉ đếm, hiện trên bảng công và báo quản lý. Phương án B: chỉ không trả cho đúng số phút thực vắng (quy ra giờ công), không làm tròn bất lợi cho người làm. Phương án C (trừ cố định, vd. muộn 30 phút trừ nửa công): **không đạt hợp pháp**, không đề xuất | L5, điểm nối lương |
| Q-CC4 | **Ai duyệt** đơn sửa công và tăng ca? | Cùng người duyệt đơn nghỉ (dùng lại `nghi_phep.duyet`, theo phạm vi, không tự duyệt). Tăng ca của chính quản lý thì cấp trên duyệt | Quyền |
| Q-CC5 | **Ai chốt** kỳ công, hạn xác nhận bao nhiêu ngày? | Nhân sự chốt; nhân viên có tới ngày 3 tháng sau để gửi đơn sửa | L10 |
| Q-CC6 | Công ty dùng **cách chấm nào** (mạng văn phòng, vị trí, ảnh công trình, máy chấm)? Có máy chấm thật không, hãng gì, xuất file dạng gì? | Văn phòng: mạng văn phòng. Đội lắp: ảnh công trình. Xưởng: máy chấm nếu đã có, nhập file | L2, Đợt |
| Q-CC7 | Tăng ca: có cần **đăng ký trước** không, hay duyệt bù được? Ngành nào được trần 300 giờ/năm? | Đăng ký trước; duyệt bù trong 2 ngày; trần 200 giờ/năm trừ khi anh xác nhận ngành được 300 | L6 |
| Q-CC8 | **Ai viết** phần này? Nhân sự / lương là vùng đội AI (docs/15 mục 1); yêu cầu đặc tả này đến từ phía pkmax-bit | Anh chia vùng trước khi viết code; nếu pkmax-bit viết thì số migration theo dải 400+ (docs/15 mục 2) và mọi chỗ chạm lương do đội AI làm | Ai làm |
| Q-CC9 | Đội lắp ở công trình nhiều ngày: tính đủ công theo **lịch lắp** hay theo **ảnh từng ngày**? | Theo ảnh từng ngày (hoặc đội trưởng xác nhận); lịch lắp chỉ là mặc định "ở công trình", không tự ra công | L8 |

### 8.3 Đề xuất chia đợt

**Đợt 1. Chấm và bảng công (chờ anh duyệt đặc tả + Q-CC1, 2, 3, 4, 5, 8):**
- `cham_cong_cai_dat`, `diem_cham` (chỉ loại mạng văn phòng), `cham_cong_lan`, `don_cong`, `cong_ngay`, `ky_cong`.
- Nút Chấm công; trang Chấm công 3 thẻ; đơn sửa công; xác nhận "chưa rõ"; chốt / mở chốt.
- Ca: một ca theo `lich_lam_viec`. Đi muộn chỉ đếm.
- Hàm `cong_thang` (chỉ đọc). **Chưa nối lương**: lương vẫn coi đủ công.
- Test chéo công ty, test lượt chấm không sửa được, test AI không đọc. Codex.

**Đợt 2. Công trình, máy chấm, ca:**
- Ảnh chấm ở công trình trên thẻ LĐ, chấm hộ của đội trưởng (cần Q-CC2, Q-CC9).
- Nhập file máy chấm, nối mã máy (cần Q-CC6).
- `ca_lam`, `xep_ca`.
- Vị trí trong bán kính (nếu anh chọn ở Q-CC1).

**Đợt 3. Tăng ca và nối lương (đội AI cùng làm):**
- Đơn tăng ca, chia loại ngày, chặn trần (cần Q-CC7).
- Đội AI đổi `tinh_lai_phieu`, `chot_ky_luong`, thêm cột tăng ca ở `phieu_luong` (mục 3.4). PR này đụng tiền → Codex, và phải gộp thân với chuỗi Móng 581/594/595.
- Bật theo từng công ty; công ty chưa bật thì lương giữ cách cũ.

**Để sau:** app riêng đọc tên Wi-Fi (Q-E2), nối thẳng máy chấm qua mạng (thay nhập file), giờ công vào giá thành dự án (docs/09 Q4: giờ công thợ trên từng đơn).

**Rủi ro chung:**
- Chấm công là nguồn của tiền lương: sai một ngày là sai tiền thật. Vì vậy Đợt 1 **không** nối lương; chạy song song ít nhất một tháng, so bảng công với lương "đủ công", rồi mới nối.
- Web không đọc được Wi-Fi: cách (a) dựa vào IP văn phòng, đổi nhà mạng là hỏng cả loạt → cảnh báo ở mục 5.
- Ảnh công trình có thể chụp cả nhà khách và người khác: giữ riêng tư, giữ ngắn (Q-CC2).
