# Kế hoạch sửa lỗi giao diện — 07/12/2026

**Trạng thái 07/12:** A, B, C, D, E, H đã sửa (một commit trên `viec/pkmax-bit`, chưa push). Còn lại: F (cần duyệt bảng định nghĩa, đụng tiền), G (cần quyết định 3), quyết định 2 và 4; phễu CRM mới gộp theo tên (dữ liệu chưa trả `ma_chuan`); `ModulePage.jsx` còn 645 dòng; chưa có màn tạo đội lắp.

Nguồn: [tong-hop.md](tong-hop.md) và 4 báo cáo nhóm (25 Nặng · 185 Vừa · 137 Nhẹ). Kế hoạch chia thành 8 đợt. Mỗi đợt là một commit hoặc một PR, gồm các lỗi cùng gốc, sửa một chỗ mà nhiều trang cùng hết lỗi.

## Cần anh/chị quyết trước

1. **Đưa commit lên đâu.** PR [#29](https://github.com/backen-pixel/Quanlycongviec-2/pull/29) (282–538) đang mở trên `viec/pkmax-bit`. Commit thêm vào nhánh này sẽ vào thẳng #29, và kết quả soát cũ của #29 hết hiệu lực (luật 2.5). Có hai cách:
   - (a) Chờ #29 gộp xong rồi mở PR mới cho các đợt dưới đây. *Đề xuất cách này.*
   - (b) Commit dần vào #29 và chấp nhận soát lại #29.
2. **Áp migration 267 lên CSDL dev.** Hiện tab "tuần của tôi" ở Báo cáo ngày CRM vẫn lỗi. Nên so cả sổ `schema_migrations` của dev với thư mục `database/` để tìm các migration khác còn thiếu.
3. **Đo hiệu năng trên CSDL dev** (đợt G): chạy `EXPLAIN ANALYZE` chỉ đọc, với vai `authenticated`. Có được chạy không?
4. **Kiểu xem "Lịch".** Nút này chỉ hiện khi phân hệ bật `chuc_nang.lich`, nhưng gõ `?view=lich` vẫn vào được. Chọn một trong hai: bật cho phân hệ có ngày (CRM, Sản xuất, Lắp đặt, Sự kiện), hoặc chặn `?view=lich` khi chưa bật.

## Các đợt

| Đợt | Nội dung | Rủi ro | Cổng thêm |
|---|---|---|---|
| A | Lỗi tải (mục 1): **đã sửa, chờ commit** | Thấp | Soát phiên mới |
| B | Mã thô, chữ kỹ thuật, ngày giờ | Thấp | — |
| C | Nút hỏng / bị giấu, cuộn trang | Thấp | — |
| D | Dùng hết màn rộng, nút chat che nội dung | Thấp | — |
| E | Tách chữ CRM khỏi các phân hệ khác | Vừa | — |
| G | Tăng tốc các API mất 3–7 giây | Vừa–cao (migration) | Đụng `ds_ban_ghi` → cổng mục 2.3 |
| F | Thống nhất cách đếm số liệu, tiền | Cao | **Codex** (tiền) + duyệt định nghĩa trước |
| H | Lắp đặt dùng được cho người thật | Vừa | — |

Thứ tự: A → B → C → D → E. Đo G chạy song song từ đầu (chỉ đọc). F chờ duyệt bảng định nghĩa. H làm sau D.
B, C và D cùng sửa `KhoiBinhLuan.jsx`, `QuanLyPhatSinh.jsx`, `ChiTietBanGhi.jsx`, nên làm lần lượt, không chạy song song.

### A — Lỗi tải (đã xong ở máy, chưa commit)
- 16 file: `HuyHieu.jsx` (`BaoLoi thuLai`), `ModulePage`, `NhatKy`, `DuAnTongQuan`, `LichSuGiaHan`, `HopThu`, `KhoiKhach`, `BaoCaoNgayCrm`, `QuanLyPhatSinh`, `KhachHang`, `useTongQuanErp`. Backend: `nhatKy.js` (đếm ước tính), `baoCaoNgay.js` (`p_nv`), `loiSupabase.js` (57014 → 503, câu lỗi chung), `server.js`, test.
- Đã kiểm: backend 196/196, build được, thử lỗi giả trên Chrome.
- Khi commit chỉ lấy 16 file này. Các file `api.js`, `auth.jsx`, `middleware/auth.js`, `routes/auth.js`, `database/130_…` là của phiên khác.

### B — Mã thô, chữ kỹ thuật, ngày giờ
- `components/module/khoi/KhoiBinhLuan.jsx:23` (`TEN_COT`): thêm `dia_chi_lap`, `gio_lap`, `ngay_lap`, `so_ngay_lap`, `co_ngay_lap`, `doi_tac_id`, `khu_vuc`, `tiep_nhan_boi`, `tiep_nhan_luc`, `ngay_xong_kh`, `ngay_giao`, `gio_giao`, `buoc_id`, `cap_nhat_luc`. Cột chưa có tên thì ghi "thông tin khác", không in mã.
- Nguồn `nhap_tay`, `loi_nv`: `components/module/TongQuan.jsx:18`, `baoCao/tenNguon`.
- Nhật ký ở App Hub: dùng `moTaNhatKy` + `gioNgayVN` như trang Nhật ký; bỏ giờ ISO và cột `cap_nhat_luc`.
- Chữ trên giao diện: "module" (`DaiGiaiDoan.jsx:30`, `/workflows`, `/thung-rac`), "RBAC", "Clone", "MODE: CREATE", "(Wizard)", "Workspace", "token", "máy chủ còn thiếu 3 biến", "chưa cấu hình khoá AI" → viết lại cho chủ doanh nghiệp đọc được.
- 6 ô `<input type="date">` đổi sang `ONgay`: `KhoiBinhLuan.jsx:636`, `DieuPhoiLap.jsx:161`, `KeHoachTuan.jsx:214-215`, `LichHen.jsx:216-217`, `QuanLyPhatSinh.jsx:436`.
- Giờ 24h ở `LichLamViec.jsx`. Lịch Sự kiện bắt đầu tuần từ Thứ 2 như Lịch CRM.
- Kiểm: build, mở lại 6 trang có ô ngày, tab Lịch sử của một thẻ SX và một thẻ LĐ.

### C — Nút hỏng, bị giấu
- `MenuTron` (`ChiTietBanGhi.jsx:138`): bấm thì mở và đóng được, không chỉ mở khi rê chuột; mục Huỷ / Xoá tách xuống cuối.
- Cuộn về đầu trang khi đổi trang: làm một chỗ ở khung `App.jsx`.
- Kanban đổi pipeline thì cuộn ngang về cột đầu.
- Quản lý phát sinh: bấm thẻ mở được phiếu. Việc theo vai: dòng việc mở được thẻ.
- Kiểu xem Lịch: làm theo quyết định 4.
- Kiểm: bấm thử trên Chrome từng chỗ.

### D — Màn rộng
- Đệm đáy chung cho nút chat nổi (đang che số tiền dòng cuối, nút "Ghi vào sổ", "Sửa").
- Ngăn chi tiết thẻ: ở màn từ 1600px cho ngăn rộng hơn, hoặc gom tab ít dùng vào "Thêm", để thanh 9 tab không tràn.
- `OSo` (`KhoiDieuKhien.jsx:29`): số tiền không bị cắt.
- Bảng Hạn (Quản lý phát sinh, Giao việc): co cột cho vừa 1904px, đưa "Chưa có hạn" lên đầu. Hiện 685 việc nằm khuất bên phải.
- Kanban Marketing chỉ dùng 1/3 bề ngang. Bảng chuông cao hơn màn, có 3 vùng cuộn lồng nhau.
- Kiểm: chụp lại các trang này ở 1904px, so với ảnh trong `anh/`.

### E — Tách chữ CRM khỏi các phân hệ khác
- Dải số liệu ở `ModulePage.jsx:~615` (`DaiSoLieu`) cấu hình theo từng phân hệ: Sản xuất, Lắp đặt, Không gian chung, Sự kiện, Kế hoạch không hiện ô tiền / tỷ lệ chốt. Tách `DaiSoLieu` ra file riêng luôn, vì `ModulePage.jsx` đã 759 dòng (luật ≤400).
- Chữ trong ô tìm theo phân hệ (bỏ "Tìm tên khách, SĐT" ở trang không có khách). Phím tắt "/" ghi đúng việc nó làm.
- Cài đặt SX / LĐ: bỏ "Chuyển Deal", "Thành khách", "Huỷ / thua", "loại lead" (`kpi.js`, `mau.js:39`).
- Phễu Tổng quan CRM: gộp theo mã giai đoạn chuẩn như Báo cáo → Giai đoạn, ẩn bước 0 (`TongQuan.jsx:70-72`).
- Kiểm: mở Kanban của 5 phân hệ không phải CRM.

### G — Hiệu năng API
- Đo trước (cần quyết định 3): `ds_du_an`, `du_an_can_xu_ly`, hàm sau `/api/du-an-erp`, hàm sau `/api/han/lich-su`, `/api/ban-ghi`. Lúc máy rảnh mỗi cái mất 3–7 giây, quá 8 giây là lỗi.
- Có thể phải thêm index hoặc viết lại hàm: migration số trống mới (`docs/15-chia-vung.md`), test PGlite, áp dev khi được duyệt.
- `ds_ban_ghi` nằm trong danh sách 5 hàm (mục 2.3), nên phải có pkmax-bit xác nhận và chạy chung với PR #22.

### F — Thống nhất số liệu (đụng tiền)
- Bước 1, chỉ đọc: viết một bảng định nghĩa cho "Chưa giao", "Đã chốt", "Quá hạn" (việc hay thẻ), "Phát sinh đang mở", "% Sản xuất". Ghi rõ mỗi định nghĩa đang được tính ở đâu trong mã. Duyệt bảng này trước khi sửa.
- Bước 2, sửa: Tổng quan, Kanban, Báo cáo, KPI, Giao việc cùng đếm một kiểu, hoặc ghi rõ phạm vi. Hoá đơn âm không ghi "Đã thu đủ / Còn nợ −8.000.000 đ". Báo giá còn hạn không ghi "Hết hạn". Công nợ chỉ tô đỏ khi đã quá hạn. "Đã thu 0 đ" không tô xanh.
- Cổng: soát phiên mới + Codex (tiền).

### H — Lắp đặt
- Bảng điều phối đội: thêm câu báo trống và chỉ chỗ tạo đội. Hiện chưa có tab đội lắp trong Cài đặt Lắp đặt.
- Lịch lắp tuần: dải 7 ngày, nói rõ vì sao trống.
- Kiểu Lịch của Lắp đặt: đặt thẻ theo ngày lắp, không theo hạn.
- Thêm chỗ tạo đội có thể là tính năng mới. Nếu vậy cần đặc tả 6 mục trước khi làm.

## Mỗi đợt khi xong
- Test backend + build frontend. Ghi số pass/fail và SHA vào thân PR (mục 2.4).
- Chụp lại các trang đã sửa bằng Chrome ở 1904px.
- Soát ở phiên mới, 0 CHẶN trên đúng commit cuối.
