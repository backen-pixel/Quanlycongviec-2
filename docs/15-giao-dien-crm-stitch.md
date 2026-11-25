# 15 — Bản thiết kế giao diện CRM (Stitch)

Vẽ 25/11/2026 trên dự án Stitch CRM (`design/stitch-crm/ids.json`: project `7724459392567524340`,
design system `assets/12019258000370328294`). Giữ phong cách QLCV2 (docs/05), chức năng theo docs/14.

- Ảnh + HTML từng màn: `design/stitch-crm/<tên>.png|.html`. Prompt đã dùng: `design/stitch-crm/prompts.md`.
- Sinh lại một màn: sửa khối trong `prompts.md` rồi `python -I scripts/stitch_crm.py gen <tên>`; tải về: `python -I scripts/stitch_crm.py tai <tên>`.
- **Ảnh là bản vẽ tham khảo, không phải mã để chép.** Code thật dùng component có sẵn (docs/05 mục 5).
  Stitch hay bịa thêm (số liệu, nút, chữ lệch dấu) — chỗ nào ảnh khác bảng dưới đây thì bảng thắng.
- Ảnh cũ (`1-…` đến `6-…`) giữ lại để so; các màn mới đánh số `01`–`12` và `m1`–`m3`.

## Bảng màn → file → nơi áp

| # | Màn | File thiết kế | Trang / component QLCV2 sẽ áp |
|---|---|---|---|
| 1 | Kanban 3 pipeline (tab Lead / Deal / Khách) | `01-kanban`, `m1-kanban-375` | `pages/ModulePage.jsx` (view kanban) + `components/module/Kanban.jsx` |
| 2 | Chi tiết thẻ | `02-chi-tiet-the`, `m2-chi-tiet-375` | `components/module/ChiTietBanGhi.jsx` + các khối `KhoiKhach`, `KhoiHoiThoai`, `khoi/KhoiTep`, `khoi/KhoiViec`, `KhoiTruong`, khối Dòng hàng (đợt 2) |
| 3 | Danh sách + HopLoc + chọn nhiều | `03-danh-sach`, `m3-danh-sach-375` | `pages/ModulePage.jsx` (view list), `components/HopLoc.jsx` |
| 4 | Tổng quan | `04-tong-quan` | `pages/ModuleTongQuan.jsx` + `components/module/TongQuan.jsx`, `ChonKy.jsx` |
| 5 | Báo cáo | `05-bao-cao` | `pages/ModuleBaoCao.jsx` + `module/baoCao/BangNhom.jsx` |
| 6 | Cài đặt (Pipeline & cờ, Nguồn, Hạn, Trường, Nhãn, Số chặn, Mẫu việc) | `06-cai-dat`, `06b-cai-dat-tab-khac` | `pages/ModuleCaiDat.jsx` + `module/caiDat/*` (`SuaPipeline`, `TabCaiDat`, tab `fields`/`tags`/`blocked` của phiên D, C) |
| 7 | Khách hàng: danh sách + chi tiết | `07-khach-hang`, `07b-chi-tiet-khach` | `pages/KhachHang.jsx` (route `/modules/:ma/customers(/:id)`, phiên C) |
| 8 | Hàng hoá | `08-hang-hoa` | `pages/HangHoa.jsx` (`/modules/crm/products`, phiên B) |
| 9 | Theo dõi hạn + Chăm sóc sau bán | `09-theo-doi-han`, `09b-cham-soc` | `pages/ModuleTheoDoi.jsx` (phiên E) |
| 10 | Báo giá (danh sách + soạn), Đơn hàng, Hoá đơn + thu tiền / công nợ | `10-bao-gia`, `10b-soan-bao-gia`, `10c-don-hang`, `10d-hoa-don-cong-no` | Trang Chứng từ (đợt 2, phiên F) — đề xuất `pages/ChungTu.jsx` 4 tab + `pages/ChiTietChungTu.jsx` |
| 11 | Báo cáo ngày của nhân viên | `11-bao-cao-ngay` | Đợt 3 — đề xuất `pages/ModuleBaoCaoNgay.jsx`; QLCV2 đã có `pages/BaoCaoNgay.jsx` (nhân sự) → xem có dùng lại khung không |
| 12 | KPI: bảng xếp hạng + phiếu điểm tháng | `12-kpi` | Đợt 3 — đề xuất `pages/ModuleKpi.jsx` |

Tham khảo chức năng QLCV1 (`C:\Projects\Quanlycongviec\frontend\src\pages`): `CRMDashboard`, `LeadDetail`, `CRMCustomersPage`/`CustomerDetail`,
`CRMProductsPage`, `CrmSlaWatchlistPage`, `CrmFollowUpCarePage`, `QuotationsPage`/`InvoicesPage`/`InvoiceForm`, `CrmDailyReportPage`,
`KpiMonthlyScorecard`/`KpiSalesAdminDashboard`, `CrmBlockedPhonesPage`, `CRMTemplatesPage`.

## Thành phần dùng lại

| Trên bản vẽ | Dùng | Ghi chú |
|---|---|---|
| Đầu trang (đường dẫn, H1, mô tả, ≤ 3 nút) | `DauTrang` | `phu` nằm trong H1 → nhãn ngắn dùng `<Nhan>`, không câu dài (bài học phiên Tổng quan/Cài đặt). |
| Ô số liệu hàng 4 | `TheSo` | Chỉ Tổng quan, Chi tiết khách, Theo dõi hạn, Công nợ có. |
| Chip trạng thái / giai đoạn / nhãn / "MỚI" / "→ Deal" | `Nhan` (`xanh` `vang` `do` `lam` `xam`) | Hạn: `vang` = hôm nay, `do` = quá hạn, `xam` = còn xa. |
| Nút "Bộ lọc N" + chip + hộp kéo được | `HopLoc` | Bản vẽ 03 là mẫu chuẩn: hộp nổi không nền mờ. Kỳ, tab pipeline, kiểu xem **không** phải bộ lọc. |
| Hộp ghi lần gọi, ghi thu tiền | `HopThoai` | Chân `[Huỷ] [nút navy]`. |
| Avatar chữ cái | `ChuCai` | |
| Thẻ, nút, ô nhập | class `the`, `the-noi`, `nut nut-chinh|nut-phu|nut-nhan|nut-huy`, `o-nhap`, `nhan-truong` | "Chuyển sang Deal" là nút gradient duy nhất của màn chi tiết. |
| Biểu đồ thanh / cột ngày | `CotNgang`, `CotNgay` | Một màu `accent-600`. |
| Phân trang | `PhanTrang` | |
| Kanban | `Kanban` | Thêm: huy hiệu cờ ở đầu cột, ghi chú "Thả thẻ vào đây…". |
| Ngày, tháng | `ONgay`, `ChonKy` | |

Thành phần mới nên tách (dùng ≥ 2 nơi): **thanh hành động hàng loạt** (Danh sách CRM, sau này Sản xuất), **thanh giai đoạn chevron**
(chi tiết thẻ, đơn hàng — `ThanhGiaiDoan` đang nằm trong `ChiTietBanGhi.jsx`, nên đưa ra `components/module/`), **bảng dòng hàng sửa trực tiếp**
(khối Dòng hàng trên thẻ và màn soạn báo giá).

## Chỗ thiết kế khác code hiện tại

1. **Menu.** Bản vẽ đặt các trang CRM thành mục con dưới "CRM" ở thanh bên (Kanban, Khách hàng, Hàng hoá, Chứng từ, Theo dõi hạn, Báo cáo ngày, KPI, Báo cáo, Cài đặt).
   Code hiện dùng `lib/phanHe.js` theo nhóm (Công việc / Danh mục / Báo cáo / Cài đặt) — giữ cơ chế nhóm, chỉ thêm mục; thứ tự lấy theo bản vẽ.
2. **Tab pipeline Lead / Deal / Khách** ở hàng hai trên Kanban và Danh sách, kèm số thẻ. Code 056 hiện chọn pipeline thế nào cần đối chiếu; bản vẽ coi đây là tab, không phải bộ lọc.
3. **Chi tiết thẻ là trang đầy đủ 2 cột** trên bản vẽ; code là ngăn trượt phải `max-w-5xl` (`truot-phai`). Đề xuất giữ ngăn trượt (không mất ngữ cảnh Kanban) nhưng dựng bên trong theo bố cục 2 cột của bản vẽ; trên điện thoại ngăn chiếm toàn màn, dùng tab như `m2`.
4. **Thẻ Kanban** thêm: ghim (góc phải trên), nhãn "MỚI", chip nhãn, khu vực, chấm số tin chưa đọc trên biểu tượng kênh. Phần đã có (tên, SĐT, Trang nguồn, tiền, hạn, bình luận, avatar) giữ nguyên vị trí như ảnh `6-kanban-lead-marketing`.
5. **Thanh hành động hàng loạt** (chọn nhiều → Phân công / Đổi giai đoạn / Gắn nhãn) chưa có trong code; thuộc đợt 2 (#10).
6. **Cài đặt** có 7 tab; code đang có 3 (+ tab của phiên C, D). Tab "Pipeline & cờ" gộp sửa giai đoạn + cờ chuyển đổi + người mặc định vào hộp sửa ngay dưới dòng giai đoạn — code hiện sửa ở `SuaPipeline`.
7. **Chứng từ, Báo cáo ngày, KPI** chưa có trang; bản vẽ là đề xuất bố cục, tên file/route trong bảng trên là gợi ý, phiên code quyết định.
8. **Báo cáo** có thêm tab "Rủi ro" (QLCV1 `get_lead_deal_risk_report`) — đợt 3 (#14); trước đó ẩn tab.
9. **Điện thoại**: bản vẽ `m1`–`m3` dùng thanh đáy (Trang chủ, CRM, nút tròn Thêm, Thông báo, Thêm) theo docs/05 mục 11; Kanban điện thoại một cột vuốt ngang.

## Lưu ý khi đọc ảnh

- Tên người, số tiền, số đếm trên ảnh là dữ liệu mẫu, không phải số thật.
- Nếu ảnh có thứ ngoài mô tả (biểu đồ thừa, nút "Xuất", số % bịa) — bỏ, theo docs/05 mục 0.3.
- Lỗi bản vẽ đã thấy, **không** làm theo khi code:
  - `01-kanban`: Stitch thêm thanh trên (đường dẫn công ty, tìm nhanh, chuông) — AppLayout đã có, bỏ; cột 4 cột ép hẹp làm gãy tiêu đề cột → cột Kanban giữ rộng cố định như code hiện tại, cuộn ngang; SĐT hiện font mono → dùng Inter `so`.
  - `03-danh-sach`: cột "Tên thẻ" quá hẹp làm tên xuống 4–5 dòng → cho cột tên rộng nhất, SĐT một dòng.
  - `m1-kanban-375`: ghim vẽ bằng emoji 📌 → dùng `Pin` của lucide (docs/05 mục 14).
- Đã xem tận mắt `01`, `03`, `m1`; các màn khác mới kiểm tiêu đề và tệp tải về, chưa soát từng chi tiết.
