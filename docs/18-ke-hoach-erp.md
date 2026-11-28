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

Đi đúng chiều dòng việc: deal chốt → xưởng làm → giao lắp → mua vật tư → tính lãi lỗ. Mỗi đợt chia phiên theo §5.

### Đợt 1 — Sản xuất chạy được từ deal chốt (≈ 1 tuần)

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 1.1 | **Bàn giao CRM → SX** | Cờ cột mới `tao_san_xuat` ở giai đoạn Deal (thường là Thắng): thẻ tới cột thì hỏi công ty xưởng + phân loại (trường của module SX) rồi gọi `tao_the_san_xuat`. Thẻ SX chụp dòng hàng của **đơn hàng** đã chốt (086) — xưởng thấy làm gì, bao nhiêu, quy cách; không thấy giá |
| 1.2 | **Tiếp nhận** | Thẻ SX mới nằm ở cột bắt đầu, báo cho người mặc định của cột (đã có TabNguoiMacDinh); nút "Xác nhận tiếp nhận" ghi người + giờ nhận, chưa nhận thì thẻ nổi bật |
| 1.3 | **Cờ cột cho SX** | Thêm ở `module_buoc`: `dong_bo_crm` (giai đoạn deal đích khi thẻ SX tới cột), `dong_het_viec`, `ban_giao` (module đích, dùng cho đợt 2). Dùng lại `bat_han`, `doanh_thu`, `mau` |
| 1.4 | **Hạn lùi từ ngày lắp** | Trường "Ngày lắp" trên deal; mỗi giai đoạn SX có `so_ngay_truoc_lap`; hạn thẻ SX ở cột = ngày lắp − số ngày. Đổi ngày lắp → tính lại + báo xưởng. Nhắc trễ dùng lại `nhac_han_crm` (185). **Không** làm job tự dồn lịch như QLCV1 ở đợt này |
| 1.5 | **Việc + tiến độ** | Bật khối Việc / Tệp / Phát sinh cho `san_xuat`; bộ mẫu việc SX theo giai đoạn; **% tiến độ = việc đã xong / tổng việc** (không theo vị trí cột) |
| 1.6 | **Tổng quan xưởng** | ModuleTongQuan cho SX: đúng tiến độ / trễ / chờ vật tư (sau đợt 3) / xong trong kỳ; theo phân loại xưởng |

Để sau: duyệt chặng, đặt xưởng khác (liên công ty), app di động.

### Đợt 2 — Vận chuyển – Lắp đặt (≈ 1 tuần)

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 2.1 | **Bàn giao SX → LĐVC là một thao tác rõ ràng**, không qua bình luận | Thẻ SX tới cột có cờ `ban_giao = 'ldvc'` → hộp chọn đội / công ty VC + ngày giao + ngày lắp → tạo thẻ LĐVC liên kết (như 1.1). Đổi ngày thì cả hai bên được báo |
| 2.2 | **Cổng giao hàng** | Cờ cột `cong_giao_hang`: chỉ cho vào khi đã thu đủ đợt thanh toán đến hạn (dữ liệu 086) và việc "mặt bằng sẵn sàng" đã xong; quản lý ghi đè phải nhập lý do ≥ 10 ký tự, ghi nhật ký. Lỗi kiểm = chặn |
| 2.3 | **Lịch lắp tuần** | Trang lịch theo tuần: ngày lấy hàng / ngày lắp từng thẻ LĐVC, lọc đội, xuất Excel. Tạo sự kiện vào module Sự kiện (đã có) để hiện trên lịch chung |
| 2.4 | **Phí VC, sự cố, nghiệm thu** | Phí VC ghi vào thẻ (tiền nhạy cảm) → vào sổ chi phí ở đợt 4. Sự cố = phát sinh loại "Sự cố" (khối đã có). Nghiệm thu: ảnh + tệp biên bản bắt buộc trước cột Thắng (việc chặn 180) |
| 2.5 | **Đồng bộ CRM** | Thẻ LĐVC tới Nghiệm thu → deal sang pipeline Khách (cờ `dong_bo_crm` của 1.3) → bắt đầu chăm sóc sau bán (081) |

### Đợt 3 — Thu mua + kho (≈ 1–1,5 tuần)

Một module duy nhất (QLCV1 có hai module trùng nhau — bỏ cách đó).

| # | Việc | Cách làm ở QLCV2 |
|---|---|---|
| 3.1 | **Nhà cung cấp** | `doi_tac.loai = 'ncc'`; trang Nhà cung cấp dùng lại trang Khách (danh sách, chi tiết, MST, công nợ phải trả ở đợt 4) |
| 3.2 | **Yêu cầu vật tư từ thẻ SX** | Trên thẻ SX: chọn hàng hoá / vật tư + số lượng → yêu cầu mua (trạng thái chờ mua → đã đặt → đã về → đạt / không đạt QC). Thẻ SX có yêu cầu chưa về = "chờ vật tư" trên Tổng quan |
| 3.3 | **Đơn mua (PO)** | `chung_tu` thêm loại `don_mua` gắn NCC, số DM-00001; dòng chụp từ yêu cầu; trạng thái nháp → đã gửi → NCC xác nhận → về một phần → đã về / huỷ (có lý do). **Có thông báo** cho người yêu cầu khi đặt / về hàng |
| 3.4 | **Kho** | Bảng `kho` (theo công ty) + sổ `kho_phat_sinh` ghi thêm-không-sửa: nhập (từ nhận hàng PO), xuất (cho thẻ SX), điều chỉnh kiểm kê. Tồn = cộng sổ. Phiếu nhập / xuất in được |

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

## 5. Chia phiên

Mỗi đợt làm trên nhánh phiên, dải số migration riêng để không đụng nhau:

| Đợt | Migration | Phiên song song được |
|---|---|---|
| 1 | 260–269 | 1.1 + 1.2 (bàn giao) · 1.3 + 1.4 (cờ cột, hạn) · 1.5 + 1.6 (việc, tổng quan) — 1.3 làm trước vì 1.1 / 2.x cần cờ |
| 2 | 270–279 | 2.1 + 2.5 · 2.2 · 2.3 + 2.4 |
| 3 | 280–289 | 3.1 + 3.2 · 3.3 · 3.4 (cần 3.3 phần nhận hàng) |
| 4 | 290–299 | 4.1 + 4.2 · 4.3 (cần đợt 2 + 3) · 4.4 + 4.5 |

Mỗi phiên xong: test SQL + backend, thử trên trình duyệt dev, dọn dữ liệu thử, commit; push / production chờ anh duyệt.

## 6. Cần anh quyết

| # | Câu hỏi | Chặn việc gì | Mặc định nếu chưa trả lời |
|---|---|---|---|
| Q-E1 | Có chuyển các đơn SX / VC **đang chạy** ở QLCV1 sang không, hay chỉ đơn mới chốt từ ngày dùng QLCV2? | Đợt 1–2 lúc lên thật | Chỉ đơn mới |
| Q-E2 | Thợ / đội lắp dùng web trên điện thoại hay cần app riêng như sx-mobile, vc-mobile? | Sau đợt 2 | Web trên điện thoại |
| Q-E3 | Có cần phát hành hoá đơn điện tử (MISA meInvoice) từ QLCV2 không? | Đợt 4 | Không — chỉ xuất tệp |
| Q-E4 | Cần **duyệt chặng** SX và **đặt xưởng khác** (giao cho công ty xưởng khác trong hệ sinh thái) không? | Đợt 1 mở rộng | Để sau |
| Q2 (docs/09) | Phần mềm kế toán đang dùng (MISA / Fast / khác), nối bằng tệp hay API? | 4.5 | Xuất Excel |
| Q3 (docs/09) | Giá vốn xuất kho: bình quân gia quyền hay nhập trước xuất trước? | 3.4, 4.3 | Bình quân gia quyền |
| Q4 (docs/09) | Giờ công lấy từ đâu? | Ngoài phạm vi các đợt trên | Chưa làm |

## 7. Một câu tóm

QLCV1 đã chứng minh nghiệp vụ (xưởng và lắp đặt dùng thật, thu mua và kho còn mỏng, kế toán mới có phần thu);
QLCV2 làm lại bằng **chuỗi thẻ liên kết + cờ cột + sổ ghi thêm**, theo thứ tự SX → LĐVC → Thu mua – kho → Kế toán, khoảng 4–5 tuần.
