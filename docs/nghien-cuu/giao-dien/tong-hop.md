# Soát giao diện màn hình lớn — tổng hợp 07/12/2026

Bốn phiên chụp bằng Chrome (viewport ~1904×929), tài khoản "Nguyễn Quản Trị", công ty Nhôm Kính Phúc Đạt, web dev `localhost:5174`. Chỉ xem, không ghi dữ liệu.

| Nhóm | Báo cáo | Mục trang | Ảnh | Nặng | Vừa | Nhẹ |
|---|---|---|---|---|---|---|
| Nhân sự, App Hub, Hệ thống | [nhan-su-he-thong.md](nhan-su-he-thong.md) | 18 | 52 | 4 | 27 | 37 |
| CRM — Kinh doanh | [crm.md](crm.md) | 23 | 68 | 11 | 47 | 28 |
| Dự án, Sản xuất, Lắp đặt, Kho | [du-an-erp.md](du-an-erp.md) | 27 | 96 | 6 | 61 | 36 |
| Marketing, Sự kiện, Kế hoạch, thành phần chung | [marketing-chung.md](marketing-chung.md) | 24 | 51 | 4 | 50 | 36 |
| **Cộng** | | **92** | **267** | **25** | **185** | **137** |

Trang điểm 1: Nhật ký truy cập (`/audit-log`), CRM kiểu Tổng quan (`?view=overview`), Mạng xã hội – Nhắn tin Facebook.

## Lỗi lặp ở nhiều nhóm (sửa một chỗ, đỡ nhiều trang)

1. **Lỗi tải trông như "không có gì", và banner "Lỗi máy chủ" kẹt lại.** Khi API lỗi, trang vẫn hiện số 0 và câu "Chưa có…". Tải lại thành công thì banner lỗi vẫn còn. Cả 4 nhóm đều gặp.
   - Giao diện: `setLoi('')` khi tải thành công ở `frontend/src/pages/ModulePage.jsx:262-266`; khi lỗi thì ẩn số và câu trống, thêm nút "Tải lại" (`DuAnTongQuan.jsx`, `useTongQuanErp.js`, `LichSuGiaHan.jsx`, `NhatKy.jsx`, `components/mxh/HopThu.jsx`, trang Giao việc).
   - API trả 500 cần xem log: `/api/nhat-ky`, `/api/bao-cao-ngay/crm/ma-tran`, `/api/hop-thu`, `/api/du-an-erp`, `/api/theo-doi-module/du-an*`, `/api/han/lich-su`.
2. **Mã thô và chữ kỹ thuật hiện trên màn.** Tab Lịch sử của thẻ (`dia_chi_lap`, `tiep_nhan_boi`, `gio_lap`, `ngay_giao`…): thêm tên vào `TEN_COT` ở `components/module/KhoiBinhLuan.jsx:23`. Nguồn `nhap_tay`, `loi_nv` (`TongQuan.jsx:18`). Nhật ký ở App Hub có giờ ISO. Các chữ "module", "RBAC", "Clone", "MODE: CREATE", "Wizard", "token", "biến môi trường".
3. **Chữ của CRM xuất hiện ở các phân hệ khác.** Dải số liệu tiền ("Giá trị đang theo", "tỷ lệ chốt"), ô tìm "Tìm tên khách, SĐT" và các chữ KPI, "Huỷ / thua", "loại lead" hiện cả ở Sản xuất, Lắp đặt, Không gian chung, Sự kiện, Kế hoạch. Cần cấu hình riêng cho từng phân hệ ở `ModulePage.jsx:~615-625`, `kpi.js`, `mau.js:39`. Phím tắt "/ Tìm nhân viên" ghi sai ở trang phân hệ.
4. **Cùng một số đo nhưng mỗi chỗ ra một kết quả.** "Chưa giao" là 200 ở chỗ này, 316 ở chỗ khác. "Số chốt" là 20 ở KPI, 17 ở Báo cáo. Một dự án ghi "Sản xuất 15%" dù đã tick đủ 5 giai đoạn. "Phát sinh đang mở: 1" nhưng khối bên dưới ghi (0). Hoá đơn âm vẫn ghi "Đã thu đủ". Báo giá còn hạn lại ghi "Hết hạn". Phần này cần thống nhất cách đếm, không chỉ sửa giao diện.
5. **Chưa dùng hết màn rộng, và nút chat nổi che nội dung.** Bảng Hạn ở Phát sinh tràn ngang. Thanh tab trong thẻ tràn. Số tiền bị cắt (`OSo` ở `KhoiDieuKhien.jsx:29`). Kanban Marketing chỉ dùng 1/3 bề ngang. Nút chat che số tiền dòng cuối và các nút "Ghi vào sổ", "Sửa". Cần thêm đệm đáy chung.
6. **Thao tác bị hỏng hoặc bị giấu.** Nút "Thao tác" trong ngăn chi tiết thẻ bấm không mở (`MenuTron`, `ChiTietBanGhi.jsx:141/173`). Kiểu xem "Lịch" không có nút chọn, chỉ vào được bằng cách gõ URL. Trang không cuộn về đầu khi chuyển trang (`App.jsx`).
7. **Ngày giờ chưa theo kiểu Việt Nam.** Ô ngày hiện mm/dd/yyyy ở Bảng tuần (`KeHoachTuan.jsx:214-215` và 4 chỗ khác): đổi sang `ONgay`. Lịch làm việc hiện giờ 12h AM/PM. Lịch Sự kiện bắt đầu tuần từ Chủ nhật, Lịch CRM lại từ Thứ 2.

## Đề xuất thứ tự sửa

1. Mục 1 (lỗi tải + các API 500): an toàn nhất, ảnh hưởng mọi trang.
2. Mục 2 + 7 (mã thô, chữ kỹ thuật, ngày giờ): việc dịch chữ, ít rủi ro.
3. Mục 6 (nút Thao tác, nút Lịch, cuộn về đầu trang).
4. Mục 3 (tách chữ CRM khỏi các phân hệ khác): đụng `ModulePage.jsx`, nên làm trong một PR riêng.
5. Mục 4 (thống nhất cách đếm): đụng số liệu tiền và báo cáo, phải soát kỹ theo luật đội.

Ảnh: `anh/<nhóm>/` (~18 MB, chưa commit; nên giữ ngoài repo hoặc chỉ commit vài ảnh minh hoạ).
