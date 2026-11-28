# 18 — Kế hoạch nhóm module ERP: Sản xuất · Vận chuyển – Lắp đặt · Thu mua · Kế toán

Lập 28/11/2026. Kiểm kê từ mã QLCV1 (`C:\Projects\Quanlycongviec`, chỉ đọc file) và QLCV2 tới migration 259.
Nối tiếp docs/09 (đề xuất ERP) và docs/10 (khung module) — không làm lại phần đã chốt ở đó.

## 1. Nguyên tắc

- **Một chuỗi thẻ, không trộn bảng.** Deal CRM → thẻ Sản xuất → thẻ Lắp đặt – Vận chuyển, nối bằng `ban_ghi_lien_ket` (đã có, Hành trình 130).
  QLCV1 nhét SX và VC vào chung bảng `projects` với ba cột vị trí; ở đây mỗi khâu là một thẻ `ban_ghi` của module mình, vị trí cột lưu **một chỗ** (`ban_ghi.buoc_id`).
- **Một sổ việc.** Việc của SX / VC dùng khối Việc `ban_ghi_viec` (061/240) + mẫu việc theo giai đoạn (140/235) + việc chặn chuyển cột (180).
  QLCV1 có hai sổ việc (`tasks` + `crm_tasks`) khớp nhau bằng tên, 18% lệch trạng thái.
- **Hành vi đặt bằng cờ ở cột, không đoán theo tên cột.** Như `chuyen_sang`, `bat_han`, `doanh_thu`, `mau` đã có. Không viết cứng UUID / tên công ty.
- **Cổng chặn đóng khi lỗi (fail-closed).** Thiếu cấu hình thì chặn và báo, không lặng lẽ cho qua (QLCV1 fail-open, nuốt lỗi thiếu cột).
- **Tiền là dữ liệu nhạy cảm**: bảng không policy, chỉ qua hàm, quyền `xem_nhay_cam` / `chot`, ghi nhật ký XEM — như chứng từ 086.
- **Sổ ghi thêm, không sửa** cho kho và chi phí: sai thì ghi dòng đảo. Tồn kho, giá thành = cộng sổ (docs/09 §3 bảng D).
- **Kế toán quản trị, không sổ cái pháp lý** (docs/09 §2.6). QLCV1 cũng chỉ làm quản trị + phát hành hoá đơn điện tử MISA meInvoice.
- Màn hình theo docs/05 (bộ lọc = nút + HopLoc). Mỗi migration có rollback + test, áp dev theo uỷ quyền, production phải duyệt.

## 2. Đã có ở QLCV2 (không làm lại)

| Có | Ở đâu |
|---|---|
| Module `san_xuat`: Tiếp nhận lệnh → Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng → Hoàn thành – đóng gói → Huỷ lệnh (0 thẻ) | module_buoc, pipeline theo công ty (110) |
| Module `ldvc`: Tiếp nhận → Lên lịch giao → Vận chuyển → Lắp đặt → Nghiệm thu – bàn giao → Huỷ (0 thẻ) | như trên |
| Tạo thẻ Sản xuất từ deal (đi đúng đường quy trình nếu có), Hành trình deal → SX → LĐ | `tao_the_san_xuat` 111/130, KhoiHanhTrinh |
| Kanban / Danh sách / Hoạt động / Tổng quan / Báo cáo / Cài đặt pipeline / màu cột / mũi tên cuộn — dùng chung mọi module | ModulePage, ModuleTongQuan, ModuleCaiDat |
| Khối Việc, mẫu việc, việc chặn, Tệp, Bình luận, Người tham gia, Phát sinh (có phí → hoá đơn) | 060–061, 140, 180, 130, 248 |
| Hàng hoá có giá vốn; dòng hàng thẻ; báo giá → đơn → hoá đơn; đợt thanh toán; khoản thu; công nợ khách | 065, 085, 086, 192, 258 |
| Module Sự kiện – Lịch lắp đặt (lịch tháng, phản hồi tham gia) | 170, 256, 257 |
| Đối tác `doi_tac` (hiện chỉ loại `khach`, 980 bản ghi) | 029, 070 |

**Chưa có:** nhà cung cấp, đơn mua, kho / tồn, sổ chi phí theo đơn, phải trả, cổng giao hàng, lịch lắp tuần, trang Kế toán.

## 3. QLCV1 có gì (tóm tắt khảo sát)

| Nhóm | QLCV1 | Mức dùng | Điểm đau cần tránh |
|---|---|---|---|
| **Sản xuất** | Kanban xưởng 6 chế độ xem; chi tiết đơn 7 tab; deal Thắng → popup chọn công ty SX + phân loại → tự tạo đơn + việc mẫu; nút "Xác nhận tiếp nhận"; ~20 cờ ở cột (bàn giao VC, đồng bộ CRM, bắt hạn, đóng hết việc, tính doanh thu, SLA, % tiến độ); hạn lùi từ ngày lắp + job dồn lịch khi trễ; duyệt chặng; đặt xưởng khác; tổng quan lãnh đạo; app sx-mobile 1.1.120 | Dùng thật, nặng | Hai sổ việc; vị trí cột 3 nơi; % theo cột không theo việc; cổng fail-open; UUID công ty viết cứng; file 7.000 dòng. **Không có** BOM / định mức / giờ công / QC / QR |
| **VC – LĐ** | Kanban VC + KPI; chi tiết dùng chung màn SX; bàn giao SX → VC qua "bình luận tương tác" (Sale chọn công ty VC + ngày, VC xác nhận, tạo 3 sự kiện lịch); cột lắp tạm khoá thẻ; cổng giao hàng (thanh toán + mặt bằng, quản lý ghi đè có lý do); lịch lấy hàng / lắp theo tuần xuất Excel; sự cố; phí VC → sổ chi phí; app vc-mobile 1.1.89 | Dùng thật, nặng | Trộn vào `projects`; bàn giao qua bình luận thay vì thực thể rõ |
| **Thu mua** | Hai module chồng nhau: yêu cầu mua theo dự án (`purchase_requests`) và đơn đặt hàng NCC theo deal (`purchase_orders`, LDH-YYYY-NNN); danh mục thương hiệu; PO → sổ chi phí | Khung / dùng nhẹ | Hai module trùng; **không thông báo**; **không có kho** — nhận hàng không tăng tồn |
| **Kế toán** | Bảng deal theo trạng thái tài chính + việc cần làm ("đã bàn giao VC chưa nhập phí"); chi tiết tiền của deal; phải thu theo tuổi nợ; tài khoản ngân hàng; sổ chi phí gom tự động (giá trị SX, chi phí dự án, PO, phí VC, giá vốn) + công thức; hoá đơn điện tử MISA meInvoice | Thu tiền: dùng thật. Sổ chi phí: mới, gần như trống | Hai sổ thu lệch nhau; số dẫn xuất chép nhiều bảng; không có phải trả; cấu hình MISA nằm trong tệp JSON |

## 4. Lộ trình — bốn đợt, đợt nào xong cũng dùng được ngay

Đi đúng chiều dòng việc: deal chốt → xưởng làm → giao lắp → mua vật tư → tính lãi lỗ. Mỗi đợt chia phiên theo §6 và phải đạt bốn tiêu chí §5.

### Đợt 1 — Sản xuất chạy được từ deal chốt (≈ 1 tuần)

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 1.1 | **Bàn giao CRM → SX** | Cờ cột mới `tao_san_xuat` ở giai đoạn Deal (thường là Thắng): thẻ tới cột thì hỏi công ty xưởng + phân loại (trường của module SX) rồi gọi `tao_the_san_xuat`. Thẻ SX chụp dòng hàng của **đơn hàng** đã chốt (086) — xưởng thấy làm gì, bao nhiêu, quy cách; không thấy giá |
| 1.2 | **Tiếp nhận** | Thẻ SX mới nằm ở cột bắt đầu, báo cho người mặc định của cột (đã có TabNguoiMacDinh); nút "Xác nhận tiếp nhận" ghi người + giờ nhận, chưa nhận thì thẻ nổi bật |
| 1.3 | **Cờ cột cho SX** | Thêm ở `module_buoc`: `dong_bo_crm` (giai đoạn deal đích khi thẻ SX tới cột), `dong_het_viec`, `ban_giao` (module đích, dùng cho đợt 2). Dùng lại `bat_han`, `doanh_thu`, `mau` |
| 1.4 | **Hạn lùi từ ngày lắp** | Trường "Ngày lắp" trên deal; mỗi giai đoạn SX có `so_ngay_truoc_lap`; hạn thẻ SX ở cột = ngày lắp − số ngày. Đổi ngày lắp → tính lại + báo xưởng. Nhắc trễ dùng lại `nhac_han_crm` (185). **Không** làm job tự dồn lịch như QLCV1 ở đợt này |
| 1.5 | **Việc + tiến độ** | Bật khối Việc / Tệp / Phát sinh cho `san_xuat`; bộ mẫu việc SX theo giai đoạn; **% tiến độ = việc đã xong / tổng việc** (không theo vị trí cột) |
| 1.6 | **Tổng quan xưởng** | ModuleTongQuan cho SX: đúng tiến độ / trễ / chờ vật tư (sau đợt 3) / xong trong kỳ; theo phân loại xưởng |

Để sau: duyệt chặng, app di động.

**Đã làm (28/11/2026, migration 260–261, áp dev):**
- 1.1 Cờ cột **Bàn giao Sản xuất** (giai đoạn Deal, không ở cột huỷ) — deal chưa có thẻ SX thì không vào được cột, giao diện mở hộp Bàn giao
  (Kanban, chi tiết thẻ, khối Hành trình). **Xưởng là công ty khác trong HST** (Hucabi, Metalla) — làm ngay ở đợt này vì dữ liệu thật đã như vậy:
  Vạn Phú Thành bán nhưng không có xưởng. Thẻ SX thuộc công ty xưởng; khách thuộc công ty bán nên thẻ xưởng không gắn hồ sơ khách, chỉ ghi
  "Khách — Địa chỉ lắp" vào mô tả (không SĐT). Hạng mục chụp từ đơn hàng mới nhất (chưa có đơn thì dòng hàng deal), giá = 0, đọc bằng quyền "xem".
- 1.2 Tiếp nhận: nút + nhãn "Chờ tiếp nhận"; báo người phụ trách deal. Người mặc định cột bắt đầu ở xưởng được giao + báo khi có lệnh.
- 1.4 Ngày lắp đặt ở deal (một nơi ghi), thẻ SX nhận theo; cột "Trước lắp" ở Cài đặt → Hạn xử lý; đổi ngày → hạn tính lại + báo xưởng.
- 1.5 Bật Việc / Tệp / Phát sinh / Hành trình cho Sản xuất; % tiến độ trên thẻ Kanban = việc xong / tổng việc. Trường **Phân loại** (bắt buộc).
- 1.6 Tổng quan xưởng: chờ tiếp nhận, trễ, sắp hạn, đúng tiến độ, xong tháng, theo phân loại, danh sách thẻ trễ.
- §5: vai trò mẫu **Quản đốc xưởng**, **Thợ xưởng** (261); công cụ AI / MCP `the_san_xuat`, `xuong_tre_han` + 5 câu bộ kiểm;
  7 mục hướng dẫn mới trong kho AI; hướng dẫn vai trò `docs/huong-dan/san-xuat-quan-doc.md`, `san-xuat-tho.md`.
- **Dời sang đợt 2:** cờ `dong_bo_crm` (thẻ SX tới cột → deal tự sang giai đoạn tương ứng) và `dong_het_viec` — đợt 1 deal xem tiến độ xưởng
  qua khối Hành trình. Chưa có bộ việc mẫu Sản xuất soạn sẵn — quản trị tự soạn ở Cài đặt → Việc mẫu.

### Đợt 2 — Vận chuyển – Lắp đặt (≈ 1 tuần)

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 2.1 | **Bàn giao SX → LĐVC là một thao tác rõ ràng**, không qua bình luận | Thẻ SX tới cột có cờ `ban_giao = 'ldvc'` → hộp chọn đội / công ty VC + ngày giao + ngày lắp → tạo thẻ LĐVC liên kết (như 1.1). Đổi ngày thì cả hai bên được báo |
| 2.2 | **Cổng giao hàng** | Cờ cột `cong_giao_hang`: chỉ cho vào khi đã thu đủ đợt thanh toán đến hạn (dữ liệu 086) và việc "mặt bằng sẵn sàng" đã xong; quản lý ghi đè phải nhập lý do ≥ 10 ký tự, ghi nhật ký. Lỗi kiểm = chặn |
| 2.3 | **Lịch lắp tuần** | Trang lịch theo tuần: ngày lấy hàng / ngày lắp từng thẻ LĐVC, lọc đội, xuất Excel. Tạo sự kiện vào module Sự kiện (đã có) để hiện trên lịch chung |
| 2.4 | **Phí VC, sự cố, nghiệm thu** | Phí VC ghi vào thẻ (tiền nhạy cảm) → vào sổ chi phí ở đợt 4. Sự cố = phát sinh loại "Sự cố" (khối đã có). Nghiệm thu: ảnh + tệp biên bản bắt buộc trước cột Thắng (việc chặn 180) |
| 2.5 | **Đồng bộ CRM** | Thẻ LĐVC tới Nghiệm thu → deal sang pipeline Khách (cờ `dong_bo_crm` của 1.3) → bắt đầu chăm sóc sau bán (081) |

**Đã làm (28/11/2026, migration 262–263, áp dev):**
- 2.1 Cờ **Bàn giao Lắp đặt** ở giai đoạn Sản xuất → hộp chọn đơn vị lắp đặt (công ty có module Lắp đặt, khác công ty được) + ngày giao.
  Thẻ Lắp đặt chép hạng mục; khách cùng công ty thì gắn hồ sơ, khác công ty thì mô tả có tên + SĐT + địa chỉ lắp (đội cần gọi khách).
  Tiếp nhận như Sản xuất; ngày giao sửa ở thẻ Lắp đặt (báo xưởng + sale); ngày lắp ở deal đẩy tới cả thẻ Lắp đặt.
- 2.2 **Cổng giao hàng**: tổng đã thu trên hoá đơn của deal ≥ tổng các đợt đã tới hạn; không có deal / lịch thanh toán thì chặn.
  Ghi đè: quyền chốt + lý do ≥ 10 ký tự, lý do vào nhật ký. "Mặt bằng sẵn sàng" dùng việc chặn (180), không thêm mã riêng.
- 2.3 Trang **Lịch lắp tuần** (`/modules/ldvc/lich-lap`): 7 ngày từ thứ Hai, Giao / Lắp, lọc phụ trách, xuất CSV.
  **Chưa** tự tạo sự kiện ở module Sự kiện — lịch tuần đủ dùng; làm khi cần lịch chung.
- 2.4 Giá trị thẻ Lắp đặt hiển thị là **Phí vận chuyển – lắp đặt**; loại phát sinh **Sự cố**; nghiệm thu bắt minh chứng bằng việc chặn có "cần minh chứng".
- 2.5 + hai cờ dời từ đợt 1: **Deal sang giai đoạn** (`dong_bo_crm`, chỉ đi tiếp) và **Đóng hết việc** — trigger chạy với mọi đường đổi giai đoạn.
  Cài ở tab mới **Bàn giao & đồng bộ** (Cài đặt Sản xuất / Lắp đặt); menu có thêm Cài đặt cho hai module này và Lịch lắp tuần.
- §5: vai trò **Điều phối VC – LĐ**, **Đội lắp đặt** (263); công cụ AI / MCP `lich_lap` + 3 câu bộ kiểm; 9 mục hướng dẫn + màn Lịch lắp tuần
  trong kho AI; `docs/huong-dan/lap-dat-dieu-phoi.md`, `lap-dat-doi.md`. Hành trình của thẻ Sản xuất / Lắp đặt giờ xem từ deal gốc.
- Trên dev **chưa công ty nào bật module Lắp đặt – Vận chuyển** — cần gán công ty vào Khối Vận chuyển – Lắp đặt trước khi dùng.

### Đợt 3 — Thu mua + kho (≈ 1–1,5 tuần)

Một module duy nhất (QLCV1 có hai module trùng nhau — bỏ cách đó).

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 3.1 | **Nhà cung cấp** | `doi_tac.loai = 'ncc'`; trang Nhà cung cấp dùng lại trang Khách (danh sách, chi tiết, MST, công nợ phải trả ở đợt 4) |
| 3.2 | **Yêu cầu vật tư từ thẻ SX** | Trên thẻ SX: chọn hàng hoá / vật tư + số lượng → yêu cầu mua (trạng thái chờ mua → đã đặt → đã về → đạt / không đạt QC). Thẻ SX có yêu cầu chưa về = "chờ vật tư" trên Tổng quan |
| 3.3 | **Đơn mua (PO)** | `chung_tu` thêm loại `don_mua` gắn NCC, số DM-00001; dòng chụp từ yêu cầu; trạng thái nháp → đã gửi → NCC xác nhận → về một phần → đã về / huỷ (có lý do). **Có thông báo** cho người yêu cầu khi đặt / về hàng |
| 3.4 | **Kho** | Bảng `kho` (theo công ty) + sổ `kho_phat_sinh` ghi thêm-không-sửa: nhập (từ nhận hàng PO), xuất (cho thẻ SX), điều chỉnh kiểm kê. Tồn = cộng sổ. Phiếu nhập / xuất in được |

**Đã làm (28/11/2026, migration 264, áp dev):**
- **Khác kế hoạch:** NCC là bảng riêng `nha_cung_cap` (không dùng `doi_tac.loai = 'ncc'`: nhiều hàm khách hàng đọc `doi_tac` không lọc loại → NCC lẫn
  vào danh sách khách) và đơn mua là `don_mua` + `don_mua_dong` (không dùng `chung_tu`: chứng từ bắt buộc gắn một thẻ CRM, quyền theo thẻ).
- 3.2 **Yêu cầu vật tư** trên thẻ Sản xuất (khối Lệnh sản xuất): chọn hàng danh mục hoặc gõ tên, số lượng, ngày cần; chờ mua → đã đặt → đã về | huỷ.
  Mua hàng được báo khi có yêu cầu; người yêu cầu được báo khi đặt / về. Kanban + Tổng quan xưởng có **Chờ vật tư**.
- 3.3 **Đơn mua** DM-00001 theo công ty: lập từ yêu cầu (một yêu cầu một đơn), nháp → gửi NCC (quyền duyệt) → NCC xác nhận → về một phần → đã về;
  huỷ khi chưa nhận (lý do, yêu cầu trở lại chờ mua). In đơn. Thủ kho thấy đơn để nhận nhưng không thấy giá.
- 3.4 **Kho**: nhận hàng từng phần (dòng có mã hàng vào kho), xuất cho thẻ Sản xuất (không quá tồn), kiểm kê điều chỉnh; giá xuất = bình quân di động
  (docs/09 Q3 mặc định); trigger chặn sửa / xoá sổ. Tồn kho (giá trị chỉ người có thu_mua.xem), sổ kho in được, danh sách kho.
- Trang mới **Mua hàng** (`/mua-hang`) và **Kho** (`/kho`) trong phân hệ **Thu mua – Kho** (hiện khi có quyền).
- §5: quyền `thu_mua.xem / tao / duyet`, `kho.xem / nhap_xuat / kiem_ke`; vai trò **Mua hàng**, **Thủ kho**; Quản lý công ty đủ quyền, Quản đốc xem tồn.
  Công cụ AI / MCP `ton_kho`, `vat_tu_cho` (không giá) + 3 câu bộ kiểm; 9 mục hướng dẫn + 2 màn; `docs/huong-dan/thu-mua-mua-hang.md`, `thu-mua-thu-kho.md`.
- Chưa làm: thông báo khi đơn quá hẹn giao, nhận hàng kiểm chất lượng (đạt / không đạt), nhập tồn đầu kỳ hàng loạt (đang dùng Kiểm kê từng mặt hàng).

### Đợt 4 — Kế toán quản trị (≈ 1–1,5 tuần)

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 4.1 | **Trang Kế toán** | Danh sách deal theo trạng thái tiền (chưa báo giá / có đơn / đã hoá đơn / SX xong chưa xuất hoá đơn) + việc cần làm (bàn giao VC chưa nhập phí, hoá đơn quá hạn) |
| 4.2 | **Phải thu theo tuổi nợ** | Mở rộng 192: chia 0–30 / 31–60 / 61–90 / > 90 ngày, theo khách, xuất Excel. **Một sổ thu duy nhất** (`khoan_thu`) |
| 4.3 | **Sổ chi phí theo đơn** | Sổ `chi_phi` ghi thêm-không-sửa, khoá (nguồn, dòng nguồn) để ghi lặp không nhân đôi; nguồn tự động: giá vốn dòng hàng (258), đơn mua, xuất kho, phí VC, phát sinh có phí; thêm dòng tay. **Lãi gộp theo đơn** = doanh thu hoá đơn − chi phí |
| 4.4 | **Phải trả NCC** | Từ đơn mua đã nhận − đã chi (khoản chi gắn đơn mua), theo NCC và tuổi nợ |
| 4.5 | **Tài khoản ngân hàng + xuất tệp** | Danh mục tài khoản (hiện trên mẫu in báo giá / hoá đơn); xuất Excel thu / chi / công nợ cho phần mềm kế toán đang dùng (chờ Q2) |

Hoá đơn điện tử (MISA meInvoice): để sau, cần anh quyết (Q-E3).

### Song song / để sau

- **App di động** cho thợ và đội lắp (QLCV1 có sx-mobile, vc-mobile): trước mắt giao diện web chạy được trên điện thoại (Kanban vuốt cột đã có); app riêng chờ Q-E2.
- **AI**: mỗi đợt xong thì thêm công cụ đọc (thẻ SX trễ, lịch lắp tuần, tồn kho, lãi đơn) như docs/09 §4.
- **Không làm**: sổ cái pháp lý, BOM / định mức, QR, giờ công (chờ Q4 docs/09), job tự dồn lịch.

## 5. Bốn tiêu chí bắt buộc — phân quyền · AI · MCP · hướng dẫn

Một việc (1.1, 2.3…) **chưa xong** khi còn thiếu một trong bốn tiêu chí dưới đây. Mỗi tiêu chí dựa vào thứ đã có, không dựng hệ mới.

### 5.1 Phân quyền

Nền đã có: mỗi module có 7 quyền `<module>.xem / xem_nhay_cam / tao / sua / chuyen_buoc / chot / huy`, mỗi quyền có phạm vi
(của mình → phòng ban → khu vực → công ty…, 008/015); quyền riêng từng người (022); ma trận quyền (MaTranQuyen).

| Yêu cầu | Cách làm |
|---|---|
| **Mọi kiểm quyền nằm ở hàm SQL** (`co_quyen_ban_ghi`, `pham_vi_ban_ghi`), không ở Node, không theo tên vai trò | Bài học QLCV1: backend chạy service_role, RLS `USING (true)`, chặn công ty trong code → từng lộ dữ liệu chéo công ty |
| **Xưởng, đội lắp không thấy giá** | Dòng hàng chụp sang thẻ SX / LĐVC **không có cột giá**; giá trị đơn chỉ đọc qua `xem_nhay_cam` của CRM, có nhật ký XEM |
| **Xem chéo khâu chỉ tóm tắt** | Thẻ SX thấy deal nguồn qua `ban_ghi_lien_ket.nguon_duoc_xem` (023): tên khách, địa chỉ lắp, ngày lắp — không tiền, không SĐT nếu không có quyền khách |
| **Quyền mới cho phần không phải thẻ** | `kho.xem`, `kho.nhap_xuat`, `kho.kiem_ke` · `thu_mua.xem`, `thu_mua.tao`, `thu_mua.duyet` · `ke_toan.xem`, `ke_toan.ghi_chi`, `ke_toan.xuat` — cùng khung phạm vi, hiện trong ma trận quyền |
| **Ghi đè cổng giao hàng, huỷ đơn mua, điều chỉnh kho** | Cần quyền riêng (`ldvc.ghi_de_cong` — 275, trước đó `ldvc.chot`; `thu_mua.duyet`, `kho.kiem_ke`) + lý do + nhật ký; không ai tự ghi đè cho mình mà không để lại dấu |
| **Quyền riêng của module (275)** | `crm.ban_giao` Bàn giao Sản xuất / Lắp đặt (kế hoạch SX & VC/LĐ, bàn giao xưởng, đổi ngày lắp, chia sẻ tài liệu cho xưởng) · `san_xuat.ke_hoach` Xếp kế hoạch sản xuất (ngày xong; cả công ty thì đặt sức làm) · `san_xuat.dat_xuong` Đơn phát sinh / Đặt xưởng khác · `ldvc.ghi_de_cong`. Lúc thêm chép vai trò + phạm vi từ `crm.sua`, `san_xuat.chot`, `san_xuat.tao`, `ldvc.chot` — siết thợ xưởng (trước "Sửa" thẻ tham gia là xếp lịch / tạo đơn con được) |
| **Vai trò mẫu** | Quản đốc xưởng, Thợ, Điều phối VC, Đội lắp, Mua hàng, Thủ kho, Kế toán, Giám đốc — thêm vào bảng vai trò mẫu (`vai_tro` / `vai_tro_quyen`, 004): HST mới tự chép, HST đang có thêm bằng migration; quản trị chỉnh tiếp ở trang Phân quyền |
| **Test quyền trong mỗi migration** | Mỗi hàm mới có test: thiếu quyền → lỗi 42501; công ty khác → không thấy; thiếu `xem_nhay_cam` → không có cột tiền |

### 5.2 AI (Trợ lý trong QLCV2) và 5.3 MCP (hỏi QLCV2 từ Claude)

Nền đã có: **một bộ công cụ** `backend/src/ai/congCu.js` dùng chung cho Trợ lý AI (`routes/ai.js`) và cổng MCP (`backend/src/mcp/congMcp.js`, đăng nhập OAuth
bằng tài khoản thật). Công cụ chạy **bằng token người hỏi** nên quyền ở 5.1 tự áp — thêm một công cụ là có ở cả hai nơi.
`viec_dang_mo` đọc được **mọi thẻ** qua `chi_tiet_ban_ghi()` → thẻ SX / LĐVC hỏi được ngay ("thẻ này kẹt ở đâu") khi đợt 1 xong.

| Đợt | Công cụ đọc thêm (AI + MCP) | Câu hỏi mẫu đưa vào bộ kiểm |
|---|---|---|
| 1 | `the_san_xuat` (tra theo khách / mã / deal: giai đoạn, hạn, % tiến độ, việc đang chặn) · `xuong_tre_han` (thẻ SX trễ / sắp trễ theo xưởng, phân loại) | "Đơn tủ bếp chị Lan tới đâu rồi?", "Xưởng tuần này trễ mấy đơn?" |
| 2 | `lich_lap` (giao / lắp theo ngày, tuần, đội) | "Thứ năm đội A lắp những đâu?" |
| 3 | `ton_kho` (tồn theo hàng, kho) · `vat_tu_cho` (yêu cầu mua chưa về, theo thẻ SX / NCC) | "Còn bao nhiêu tấm MDF chống ẩm?", "Đơn nào đang chờ vật tư?" |
| 4 | `cong_no`, `lai_don` — **chỉ khi anh duyệt Q-E5** | "Khách nào nợ quá 60 ngày?", "Đơn #183 lãi bao nhiêu?" |

Giữ đúng nguyên tắc docs/07: chỉ đọc (công cụ ghi như chuyển giai đoạn SX đợi GĐ3 của docs/07, đi qua thẻ xác nhận); che SĐT / CCCD (`che()`);
không trả tiền khi chưa có Q-E5. Mỗi đợt thêm vào bộ kiểm **câu bẫy quyền** (thợ hỏi giá đơn, công ty A hỏi đơn công ty B → từ chối)
và **câu lệnh cài cắm** trong tiêu đề thẻ SX. MCP không có khoá "mọi công ty" — người hỏi chỉ thấy công ty mình thuộc.

### 5.4 Hướng dẫn

Nền đã có: kho `backend/src/ai/kien-thuc/huong-dan.json` (`man_hinh` + `viec`: việc → màn, menu, nút, các bước), công cụ `huong_dan` lọc theo quyền,
nút "Dẫn tôi tới" chiếu sáng nút có `data-huong-dan`, và test `backend/tests/aiHuongDan.test.js` **đỏ** khi màn mới thiếu mô tả hoặc nút mất `data-huong-dan`.

| Yêu cầu | Đợt 1 | Đợt 2 | Đợt 3 | Đợt 4 |
|---|---|---|---|---|
| Mục `viec` mới trong kho (AI tra + dẫn đường) | nhận lệnh SX, xác nhận tiếp nhận, đổi ngày lắp, đánh dấu việc xưởng | bàn giao sang lắp đặt, ghi đè cổng giao hàng, nghiệm thu, xem lịch lắp tuần | thêm NCC, yêu cầu vật tư, tạo đơn mua, nhận hàng, nhập / xuất kho, kiểm kê | xem công nợ, ghi khoản chi, xem lãi đơn, xuất Excel |
| `data-huong-dan` trên nút chính | nút tiếp nhận, ô ngày lắp | nút bàn giao, nút ghi đè | nút tạo đơn mua, nhận hàng | nút xuất Excel |
| Trạng thái trống có chỉ dẫn | Kanban SX trống: "Thẻ SX sinh khi deal tới cột …, cài ở Cài đặt" | Lịch lắp trống | Kho trống: "Nhập tồn đầu kỳ ở …" | Chưa có chi phí |
| Hướng dẫn theo vai trò (1 trang / vai trò, `docs/huong-dan/`) | Quản đốc, Thợ | Điều phối VC, Đội lắp | Mua hàng, Thủ kho | Kế toán, Giám đốc |

Hướng dẫn vai trò viết theo **việc hằng ngày** ("sáng mở … xem đơn mới, bấm Tiếp nhận…"), có ảnh chụp màn dev, và nạp các bước vào `huong-dan.json`
để AI trả lời cùng một nội dung — một nguồn, không hai bản lệch nhau.

## 6. Chia phiên

Mỗi đợt làm trên nhánh phiên, dải số migration riêng để không đụng nhau:

| Đợt | Migration | Phiên song song được |
|---|---|---|
| 1 | 260–269 | 1.1 + 1.2 (bàn giao) · 1.3 + 1.4 (cờ cột, hạn) · 1.5 + 1.6 (việc, tổng quan) — 1.3 làm trước vì 1.1 / 2.x cần cờ |
| 2 | 270–279 | 2.1 + 2.5 · 2.2 · 2.3 + 2.4 |
| 3 | 280–289 | 3.1 + 3.2 · 3.3 · 3.4 (cần 3.3 phần nhận hàng) |
| 4 | 290–299 | 4.1 + 4.2 · 4.3 (cần đợt 2 + 3) · 4.4 + 4.5 |

Mỗi phiên xong: test SQL + backend (gồm test quyền), test `aiHuongDan` xanh, công cụ AI mới có câu trong bộ kiểm,
thử trên trình duyệt dev bằng **hai tài khoản** (có quyền / thiếu quyền), dọn dữ liệu thử, commit; push / production chờ anh duyệt.

## 7. Cần anh quyết

| # | Câu hỏi | Chặn việc gì | Mặc định nếu chưa trả lời |
|---|---|---|---|
| Q-E1 | Có chuyển các đơn SX / VC **đang chạy** ở QLCV1 sang không, hay chỉ đơn mới chốt từ ngày dùng QLCV2? | Đợt 1–2 lúc lên thật | Chỉ đơn mới |
| Q-E2 | Thợ / đội lắp dùng web trên điện thoại hay cần app riêng như sx-mobile, vc-mobile? | Sau đợt 2 | Web trên điện thoại |
| Q-E3 | Có cần phát hành hoá đơn điện tử (MISA meInvoice) từ QLCV2 không? | Đợt 4 | Không — chỉ xuất tệp |
| Q-E4 | Cần **duyệt chặng** SX không? (Giao cho xưởng công ty khác đã làm ở đợt 1 — dữ liệu thật cần.) | Đợt 1 mở rộng | Để sau |
| Q-E5 | AI / MCP có được đọc **số tiền** (công nợ, lãi đơn) cho người đã có quyền xem tiền không? Hiện mọi công cụ bỏ tiền | Công cụ đợt 4 | Không — AI chỉ dẫn tới trang Kế toán |
| Q-E6 | 8 vai trò mẫu ở 5.1 có đúng cách phân việc ở xưởng / đội lắp thật không? | Đợt 1 trở đi | Dùng 8 vai trò đó, quản trị chỉnh |
| Q2 (docs/09) | Phần mềm kế toán đang dùng (MISA / Fast / khác), nối bằng tệp hay API? | 4.5 | Xuất Excel |
| Q3 (docs/09) | Giá vốn xuất kho: bình quân gia quyền hay nhập trước xuất trước? | 3.4, 4.3 | Bình quân gia quyền |
| Q4 (docs/09) | Giờ công lấy từ đâu? | Ngoài phạm vi các đợt trên | Chưa làm |

## 8. Một câu tóm

QLCV1 đã chứng minh nghiệp vụ (xưởng và lắp đặt dùng thật, thu mua và kho còn mỏng, kế toán mới có phần thu);
QLCV2 làm lại bằng **chuỗi thẻ liên kết + cờ cột + sổ ghi thêm**, mỗi việc đủ **phân quyền · AI · MCP · hướng dẫn**, theo thứ tự SX → LĐVC → Thu mua – kho → Kế toán, khoảng 4–5 tuần.
