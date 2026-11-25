# 14 — Kế hoạch chuyển đủ CRM từ QLCV1 sang QLCV2

Lập 21/11/2026. Kiểm kê từ mã QLCV1 (`C:\Projects\Quanlycongviec`) và QLCV2 tới migration 056.

## Nguyên tắc

- CRM ở QLCV2 là **module chung**: một thẻ `ban_ghi` đi ba pipeline Lead → Deal → Khách (056). Không tạo lại bộ bảng `crm_*` như QLCV1.
- Chức năng gắn vào thẻ làm thành **khối dùng chung** (bảng con `ban_ghi_id`, quyền theo `co_quyen_ban_ghi`, khoá bật trong `module.chuc_nang`, component `Khoi…`) theo docs/10. Module khác (Sản xuất, Marketing) dùng lại được.
- Màn hình theo docs/05: bộ lọc là nút + hộp thoại kéo được (HopLoc).
- Mỗi phiên giữ **dải số migration riêng** để không đụng số. Migration chỉ áp lên DB dev khi người dùng duyệt.
- Mỗi phiên làm trong worktree riêng, commit trên nhánh riêng; người dùng quyết định gộp.

## Đã có (không làm lại)

Kanban / Danh sách / Hoạt động, ba pipeline có cờ chuyển đổi, thẻ đủ thông tin, chi tiết thẻ (giai đoạn, tiền, người tham gia, bình luận + lịch sử, luồng, khách, hội thoại, chia lead), Tổng quan, Báo cáo (nhân viên / khu vực / nguồn, CSV), Cài đặt (pipeline, nguồn lead, hạn theo giai đoạn), lead từ Facebook/Zalo tự tạo thẻ, hộp thư.

## Bản đồ QLCV1 → QLCV2

| # | Nhóm QLCV1 | Cách làm ở QLCV2 | Đợt |
|---|---|---|---|
| 1 | Tệp, tài liệu của lead | Khối Tệp `ban_ghi_tep` + bucket | 1 |
| 2 | Nhiệm vụ, checklist của lead | Khối Việc `ban_ghi_viec` (người làm, hạn, checklist) | 1 |
| 3 | Sản phẩm / danh mục | Bảng `hang_hoa`, nhóm hàng, nhập/xuất Excel | 1 |
| 4 | Khách hàng | Trang Khách trên `doi_tac`: danh sách, chi tiết kèm các thẻ, tìm & gắn khách có sẵn, gộp trùng SĐT | 1 |
| 5 | Trường tự thêm, nhãn, loại lead, người giới thiệu | `module_truong` + cột `ban_ghi.truong`, `module_nhan` | 1 |
| 6 | SLA, quá hạn, chăm sóc sau bán, ghim | Trang Theo dõi hạn + Chăm sóc (dùng hạn 054), ghim thẻ | 1 |
| 7 | Số điện thoại chặn | Bảng chặn, kiểm trong `tao_the_khach` | 1 (gộp #4) |
| 8 | Báo giá → Đơn hàng → Hoá đơn, thu tiền, công nợ | Khối Dòng hàng `ban_ghi_dong` ← `hang_hoa`; chứng từ báo giá/đơn/hoá đơn, đợt thanh toán, in PDF | 2 (cần #3) |
| 9 | Mẫu nhiệm vụ theo giai đoạn | Mẫu việc gắn `module_buoc`, tự sinh khi thẻ vào cột | 2 (cần #2) |
| 10 | Phân công hàng loạt, người mặc định theo giai đoạn | Chọn nhiều thẻ trên Danh sách; cấu hình người mặc định | 2 |
| 11 | Pipeline theo công ty / khu vực | Làm theo ADR 0001, khớp với `nhom` của 056 | 2 |
| 12 | Báo cáo ngày, lịch sử việc trong ngày | Báo cáo ngày của nhân viên CRM | 3 |
| 13 | KPI (định nghĩa, điểm, xếp hạng) | Sổ điểm theo lịch sử giai đoạn | 3 |
| 14 | Báo cáo quản trị sâu (drill nhân viên, rủi ro, tổng quan tổ chức) | Mở rộng `bao_cao_module` | 3 |
| 15 | Deal → dự án sản xuất, phát sinh | Liên kết thẻ CRM ↔ thẻ Sản xuất (`ban_ghi_lien_ket`) | 3 (cần module SX) |
| 16 | Không gian chung, kế hoạch phòng ban, sự kiện lắp đặt | Xem lại sau đợt 3 | Sau |

**Ngoài phạm vi CRM:** Xưởng, Mua hàng, app di động, MISA, WordPress, SketchUp, P1/quảng cáo, trang Hành trình lead (chỉ minh hoạ).

## Đợt 1 — năm phiên chạy song song

| Phiên | Việc | Migration | File chạm chính |
|---|---|---|---|
| A. Khối Tệp + Việc | #1, #2 | 060–064 | `components/module/khoi/KhoiTep.jsx`, `KhoiViec.jsx`, route `banGhiKhoi.js` |
| B. Hàng hoá | #3 | 065–069 | trang `HangHoa.jsx`, route `hangHoa.js` |
| C. Khách hàng | #4, #7 | 070–074 | trang `KhachHang.jsx`, route `khachHang.js`, `KhoiKhach.jsx` |
| D. Trường tự thêm + nhãn | #5 | 075–079 | `caiDat/TabTruong.jsx`, `TabNhan.jsx`, ô trường trong chi tiết thẻ |
| E. Theo dõi hạn + chăm sóc | #6 | 080–084 | trang `ModuleTheoDoi.jsx`, route `theoDoiModule.js` |

Chỗ dễ đụng nhau: `ChiTietBanGhi.jsx` (mỗi phiên chỉ thêm một dòng gắn khối), `App.jsx` / menu (mỗi phiên thêm một route), `ds_ban_ghi` (chỉ phiên D và E được sửa; D thêm `truong`, `nhan`; E thêm ghim). Khi gộp, gộp theo thứ tự A → B → C → D → E và chạy lại test SQL.

## Đợt 2 — sau khi đợt 1 gộp

- F. Chứng từ bán hàng (#8): dòng hàng, báo giá, đơn, hoá đơn, thu tiền. Lớn nhất, có thể tách hai phiên (báo giá + đơn / hoá đơn + thu tiền).
- G. Mẫu việc theo giai đoạn + phân công (#9, #10).
- H. Pipeline theo khu vực (#11), cần kiến trúc soát trước.

## Đợt 3

Báo cáo ngày, KPI, báo cáo quản trị sâu, liên kết Sản xuất (#12–#15).

## Điều kiện chung cho mọi phiên

- Mỗi migration có test tự rollback (`database/tests/NNN_*.test.sql`) và file `_rollback.sql`; chạy lại test cũ liên quan.
- Backend: route mới đi qua `req.db` (RLS), zod ở cửa vào, test backend xanh.
- Frontend: `npm run build` xanh, kiểm trên trình duyệt với CRM dev.
- Không áp migration lên DB dev, không push, khi chưa được người dùng duyệt.

## Trạng thái 25/11/2026 — đã gộp vào `viec/pkmax-bit`, đã áp DB dev

| # | Phần | Migration | Ghi chú còn hở |
|---|---|---|---|
| 1, 2 | Khối Tệp, khối Việc + checklist | 060, 061 | 061 cho bật/tắt thêm `chung_tu`, `hanh_trinh`, `phat_sinh` |
| 3 | Hàng hoá | 065 | |
| 4, 7 | Khách hàng, gộp trùng SĐT, số chặn | 070–072 | |
| 5 | Trường tự thêm, nhãn | 075–077 | chưa gắn nhãn hàng loạt |
| 6 | Theo dõi hạn, chăm sóc sau bán, ghim | 080–082 | 080 dựng lại từ `ds_ban_ghi` 077; chưa nhắc tự động |
| 8 | Dòng hàng, báo giá, đơn, hoá đơn, thu tiền, công nợ | 085, 086 | chưa MISA, email, nhập Excel báo giá |
| 9 | Mẫu việc theo giai đoạn | 140 | qua cột có cờ sinh việc cả hai cột; hạn khi Bù tính từ hôm bấm |
| 10 | Phân công hàng loạt, người mặc định theo giai đoạn | 120 | |
| 11 | Pipeline theo công ty / khu vực (ADR 0001) | 110, 111 | chưa tắt/xoá pipeline, xem trước khi đổi khu vực |
| 12 | Báo cáo ngày CRM | 150 | quản lý thấy tiêu đề thẻ, bình luận của nhân viên trong phạm vi — cần anh Hùng duyệt |
| 13 | KPI | 100 | bỏ giờ làm / ngày lễ riêng KPI, KPI B, executive |
| 14 | Báo cáo quản trị: nhân viên Lead/Deal + drill, rủi ro, tổng quan tổ chức, theo giai đoạn (`ma_chuan`) | 160 | "người" = người đang phụ trách; "chưa liên hệ" chưa tính tin nhắn kênh; chưa drill ở bảng tổ chức |
| 15 | Hành trình deal CRM → SX → Lắp đặt, phát sinh | 130 | khối Chứng từ chưa tự làm mới sau khi ghi phát sinh có phí |
| 16 | Không gian chung (việc giao chéo), Sự kiện – lịch lắp đặt, Kế hoạch phòng ban — ba module mẫu trên khung chung, kiểu xem Lịch, khối Việc giao chéo trên thẻ | 170 | chưa nhập Excel kế hoạch; chưa giờ bắt đầu/kết thúc thật cho sự kiện (trường chữ); việc giao chéo hiện cả trong Quy trình / Hành trình deal |
| — | Giao diện Stitch (docs/15) | — | đã áp mọi màn CRM; số liệu API chưa trả thì chưa vẽ |

Còn lại: chỉ các mục ngoài phạm vi (Xưởng, Mua hàng, app di động, MISA, WordPress, SketchUp, P1) và các chỗ hở ghi ở cột cuối bảng trên.
