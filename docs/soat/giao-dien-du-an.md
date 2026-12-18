# Soát giao diện — Dự án + Kế toán (18/12/2026)

Phiên kiểm: chỉ kiểm và báo, không sửa mã, không lưu gì vào CSDL.
Công ty đang chọn: Nhôm Kính Phúc Đạt (giữ nguyên, không đổi). Dữ liệu là dữ liệu thử trên CSDL dev.

## Cách kiểm

- Chrome thật của người dùng (đã đăng nhập), một tab riêng. Không đổi cỡ cửa sổ.
- Đo ở 375px, 768px, 1280px bằng khung con (iframe) cùng nguồn; đo cuộn ngang của khung cuộn chính, phần tử tràn mép, vùng chạm, chữ bị cắt.
- Chỉ mở rồi đóng hộp thoại (Huỷ, X, Esc, bấm nền). Không bấm Lưu, Gửi, Duyệt, Từ chối, Nhắc, nút đổi trạng thái, Xuất CSV. Không kéo thả.
- **Chưa kiểm cảm ứng**: khung con không giả lập `pointer: coarse`. Lớp `cham-rong` và nút "Đổi ngày… / Đổi hạn…" chỉ kiểm bằng đọc mã.
- Lỗi console và yêu cầu API 4xx/5xx: tải lại cả 10 màn (`/projects`, chi tiết dự án 3 tab, `/projects/changes`, `/tasks`, `/deadlines`, `/ke-toan` 3 tab) → **0 lỗi, 0 yêu cầu hỏng**.
- Kiểu xem đã bấm thử được trả về như cũ (Tổng quan dự án: Kanban; Quản lý phát sinh: Trạng thái).

## Bảng lỗi

Mức: **Nặng** = không dùng được hoặc mất nút thao tác · **Vừa** = dùng được nhưng khó, trái luật `docs/05` · **Nhẹ** = thẩm mỹ, nhất quán.

| # | Màn | Khổ | Lỗi | Mức | Chỗ trong mã | Cách sửa đề xuất |
|---|---|---|---|---|---|---|
| 1 | Chi tiết dự án `/projects/:deal` | 375, 768, 1024 (mọi khổ < 1280) | Cả trang cuộn ngang: khung cuộn chính rộng 884px trên màn 360px (908px trên 768). Lưới 2 cột chỉ khai cột ở `xl`; dưới `xl` cột ngầm định giãn theo chữ dài nhất trong ô `truncate` của "Thông tin dự án". Mọi phần dưới (trục chính, tab) cũng bị đẩy rộng. | Nặng | `pages/DuAnChiTiet.jsx:95`, ô gây giãn `components/duAn/chiTiet/ThongTinDuAn.jsx:50` | Thêm `grid-cols-1` (hoặc `grid-cols-[minmax(0,1fr)]`) cho lưới ở dòng 95; hoặc `min-w-0` cho hai con của lưới. |
| 2 | Tổng quan dự án `/projects` | 375 | Menu "Thao tác" mở tràn ra mép trái (từ −155px đến 69px): hai mục "Làm mới số liệu", "Quản lý phát sinh" gần như không thấy. Nút nằm sát trái nhưng menu neo `right-0`. | Nặng | `pages/DuAnTongQuan.jsx:68` | Đổi sang `left-0` (nút ở bên trái), hoặc `max-sm:left-0 max-sm:right-auto`. |
| 3 | Chi tiết dự án | 375 | Menu "Thao tác" cũng tràn mép trái (từ −60px): mục "Giao việc trên deal" bị cắt đầu chữ. | Nặng | `components/duAn/chiTiet/ThaoTacDuAn.jsx:57` | Như #2: `max-sm:left-0 max-sm:right-auto`. |
| 4 | Quản lý phát sinh, kiểu xem "Theo thẻ" | 375 | Thẻ việc rộng 545px trong khung 328px, bị khung `overflow-hidden` cắt: mất nửa phải tiêu đề, nhãn, nút "Dời hạn" và "Nhắc". Lưới không khai cột ở khổ nhỏ. | Nặng | `pages/QuanLyPhatSinh.jsx:426` | Thêm `grid-cols-1` vào `grid gap-2 p-3 sm:grid-cols-2 …`. |
| 5 | Mọi hộp thoại dùng `HopThoai` (Giao việc, Gia hạn deal, Kế hoạch SX & VC/LĐ, Tạo phát sinh, Dời hạn…) | mọi khổ | Esc không đóng (đã thử phím Esc thật), không có nút X; chỉ đóng bằng Huỷ hoặc bấm nền. Trái `docs/05` mục 13. | Vừa | `components/HuyHieu.jsx:122` (dùng chung) | Thêm `useEffect` nghe `keydown` Escape → `dong()`, và nút X có `aria-label="Đóng"` ở đầu hộp. |
| 6 | Quản lý phát sinh (mọi kiểu xem) | 375 | Nút trạng thái trên thẻ việc (Chờ / Đang làm / Xong) chỉ cao 26px, **bấm một chạm là đổi trạng thái ngay** (ghi CSDL). Trên điện thoại dễ bấm nhầm khi cuộn. | Vừa | `pages/QuanLyPhatSinh.jsx:282` | Nới vùng chạm ≥ 40px (`cham-rong` hoặc `pointer-coarse:min-h-10`); cân nhắc mở danh sách chọn trạng thái thay vì đổi vòng tròn. |
| 7 | Quản lý phát sinh | 375 | Nút biểu tượng "Dời hạn", "Nhắc người làm" 28×28px, không có `cham-rong`. | Vừa | `pages/QuanLyPhatSinh.jsx:291` | Thêm `relative cham-rong` vào lớp `nut`, hoặc `p-2.5` trên điện thoại. |
| 8 | Chi tiết dự án, tab Tiến độ (Gantt) | 375, 768 | Gantt cuộn trong khung riêng (tốt), nhưng cột tên (11rem) **không dính trái**: cuộn ngang là mất tên dòng. Ở 375px cột tên chiếm 176px, phần ngày chỉ còn ~80px. | Vừa | `components/duAn/chiTiet/GanttDuAn.jsx:30` | Ô đầu mỗi dòng `sticky left-0 z-10 bg-white`; dưới `sm` thu cột tên còn 7–8rem. |
| 9 | Kế toán, bảng Phải thu (11 cột, rộng 1433px), Lãi gộp (10 cột, 1177px) | 375, 768 | Bảng cuộn trong khung riêng nhưng cột đầu (Deal / Dự án) không dính trái; cuộn sang là không biết dòng nào của deal nào. Trái `docs/05` mục 11. | Vừa | `components/keToan/TabPhaiThu.jsx:66`, `components/keToan/TabLaiGop.jsx:57` | Cột đầu `sticky left-0 bg-white`; hoặc trên điện thoại đổi sang danh sách thẻ. |
| 10 | Hạn, tab Lịch sử gia hạn (7 cột, `min-w-[820px]`) | 375 | Như #9: cột "Lúc"/"Thẻ" không dính trái. | Vừa | `components/duAn/han/LichSuGiaHan.jsx:54` | Như #9. |
| 11 | Kế toán (cả 3 tab) | mọi khổ | Thanh tab có **thêm thanh cuộn dọc** (mũi tên lên/xuống ở mép phải): khung cao 45px, nội dung 46px vì gạch chân tab `-mb-px`; `overflow-x-auto` kéo theo cuộn dọc. | Vừa | `pages/KeToan.jsx:36` (tab ở dòng 39) | Thêm `overflow-y-hidden` cho khung tab, hoặc bỏ `-mb-px` ở tab. |
| 12 | Bộ lọc (`HopLoc`) — Kế toán / Phải thu | 375 | Hộp mở ngay dưới nút, nút nằm thấp (y ≈ 560) nên đáy hộp ở 818px trên màn 720px: nút "Xong" ra ngoài màn, nằm dưới thanh đáy. Hàm kẹp chỉ giữ 120px đầu hộp trong màn. | Vừa | `components/HopLoc.jsx:21` (dùng chung) | Kẹp `y ≤ innerHeight − cao hộp − 72` (chừa thanh đáy); hộp cao hơn màn thì cuộn trong hộp. |
| 13 | Kế toán (thanh đáy điện thoại) | 375 | Phân hệ chỉ có 2 mục chính nên nút tròn "Thêm" nằm lệch phải, không ở giữa (trái `docs/05` mục 11). Nút chat tròn chồng lên góc nút "Thêm". | Vừa | `layouts/AppLayout.jsx:489` (dùng chung) | Chèn nút giữa ở vị trí `Math.ceil(nut.length / 2)`; hoặc thêm ô trống cho cân. Kiểm lại vị trí nút chat khi thanh đáy ít mục. |
| 14 | Tổng quan dự án, kiểu Danh sách / Kanban | 375 | Trang rất dài: kiểu Danh sách cao ~18.000px (49 dự án, không chia trang); Kanban ~7.400px vì cột không có cuộn dọc riêng. Các khối Sản xuất, Giao – lắp, Tiền, Lịch tổng bị đẩy xuống tận cuối. | Vừa | `pages/DuAnTongQuan.jsx:207`, `components/duAn/XemNhom.jsx:18` | Danh sách: dùng `PhanTrang` hoặc "Xem thêm"; Kanban: giới hạn chiều cao cột (`max-h-[70vh] overflow-y-auto`) trên điện thoại. |
| 15 | Tổng quan dự án, khối Lịch tổng | 375 | 7 cột ngày chỉ rộng ~39px: "Hôm nay", "Lấy 1", "Lắp 2" xuống dòng vỡ chữ. Ngày "dồn việc" chỉ báo bằng nền vàng (chữ chỉ có cho trình đọc màn hình) — truyền nghĩa bằng màu (trái mục 13). | Vừa | `components/duAn/tongQuan/LichTong.jsx:36`, `:52` | Trên điện thoại cho cuộn ngang (`min-w` mỗi ô ~56px) hoặc xếp dọc theo ngày; thêm chấm/biểu tượng có chữ "Dồn" thấy được. |
| 16 | Tổng quan dự án, "Cần xử lý hôm nay" | 375 | Tên dự án bị cắt còn ~15 ký tự (vùng chữ 127px) vì "Nhắc" + "Mở thẻ" chiếm chỗ; dòng phụ cũng bị cắt. | Vừa | `components/duAn/CanXuLy.jsx:32–36` | Trên điện thoại đưa hai nút xuống dòng dưới tên, hoặc cho tên xuống 2 dòng (`line-clamp-2`). |
| 17 | Toàn nhóm màn này | 375 (cảm ứng, đọc mã) | Không file nào trong `DuAn*`, `QuanLyPhatSinh`, `ViecTheoVai`, `KeToan`, `components/duAn`, `components/keToan` dùng `cham-rong`. Các nút 32–36px vẫn nhỏ trên máy cảm ứng: tab thanh điều khiển (32px), "Nhắc"/"Mở thẻ"/"Mở để xử lý" (32–36px), nút kiểu xem (36px), liên kết tiêu đề khối (16–20px). | Vừa | ví dụ `components/duAn/chiTiet/ThanhDieuKhien.jsx:86`, `components/duAn/CanXuLy.jsx:36` | Thêm `pointer-coarse:min-h-10` cho nút chữ; `relative cham-rong` cho nút đứng riêng. Cần thử lại trên máy cảm ứng thật. |
| 18 | Tổng quan dự án, Lịch tổng · Hạn (kỳ 7/30 ngày, 30/90 ngày/1 năm) | 375 | Nút chọn kỳ cao 24–28px. | Nhẹ | `components/duAn/tongQuan/LichTong.jsx:34`, `pages/DuAnHan.jsx:59` | `py-2` hoặc `pointer-coarse:min-h-10`. |
| 19 | Hạn, tab Đề nghị đổi hạn | 375 | "Xem & duyệt", "Từ chối" cao 28px (Từ chối có hỏi lý do trước nên không mất dữ liệu). | Nhẹ | `components/ChuongThongBao.jsx:83` | `pointer-coarse:!h-10`. |
| 20 | Hạn · Việc theo vai · Quản lý phát sinh (thanh kiểu xem) | 375 | Thanh 3 tab (hoặc 5 kiểu xem) phải cuộn ngang mới thấy tab cuối, hiện thanh cuộn xám thô dưới tab. Ba tab ngắn ("Sắp tới / Đề nghị đổi hạn / Lịch sử gia hạn", "Của tôi / Tôi giao / Tôi giám sát") có thể vừa nếu thu chữ/khoảng cách. | Nhẹ | `pages/DuAnHan.jsx`, `pages/ViecTheoVai.jsx`, `pages/QuanLyPhatSinh.jsx` | Ẩn thanh cuộn (`[scrollbar-width:none]`) và thêm mép mờ; hoặc cho tab xuống dòng như đã làm với tab thẻ CRM. |
| 21 | Chi tiết dự án | mọi khổ | Hai tab cùng tên "Tiền" trên một trang (thanh điều khiển và hàng tab dưới), dễ lẫn. | Nhẹ | `components/duAn/chiTiet/ThanhDieuKhien.jsx:68`, `pages/DuAnChiTiet.jsx:105` | Đổi một bên thành "Thu chi" hoặc "Hoá đơn, đợt thu". |
| 22 | Chi tiết dự án vs Tổng quan | mọi khổ | Nút "Thao tác" ở chi tiết là nút chính (navy), ở tổng quan là nút phụ. Không nhất quán; nút chính nên dành cho hành động lưu (`docs/05` mục 6). | Nhẹ | `components/duAn/chiTiet/ThaoTacDuAn.jsx:54` | Dùng `nut nut-phu` như trang tổng quan. |
| 23 | Thẻ dự án (Kanban, Hạn) | mọi khổ | Dòng "6/12 việc · 40%": % là theo chặng, không theo việc, nhưng đặt sát nên dễ hiểu là 40% việc. Giải thích chỉ nằm trong `title` (không thấy trên cảm ứng). | Nhẹ | `components/duAn/TheDuAn.jsx:39` | Ghi rõ "chặng 40%" hoặc tách hai dòng. |
| 24 | Tổng quan dự án, Kanban dự án | 768, 1280 | Bảng 7 cột cuộn ngang (937/1752px ở 1280) nhưng chưa có mũi tên cuộn `MuiTenCuon` như các bảng khác. | Nhẹ | `components/duAn/XemNhom.jsx:18` | Bọc `relative` và thêm `<MuiTenCuon>` như `XemHan`. |
| 25 | Chi tiết dự án, "Trục chính và bốn luồng" | 1280 | Tên chặng bị cắt ("2 · THIẾ…", "3 · ĐÀM…"). | Nhẹ | `components/duAn/chiTiet/LuoiTrucChinh.jsx:95` | Cho xuống 2 dòng hoặc nới `min-w` cột chặng. |
| 26 | Quản lý phát sinh, hộp "Tạo phát sinh" | mọi khổ | Chữ trên giao diện có từ "module" ("Chọn module rồi thẻ…") — `CLAUDE.md` mục 4 dặn tránh. | Nhẹ | `pages/QuanLyPhatSinh.jsx:265` | "Chọn phần (CRM, Sản xuất, Lắp đặt) rồi chọn thẻ…". |
| 27 | Quản lý phát sinh | — | File 494 dòng, quá giới hạn 400 dòng/màn (`CLAUDE.md` mục 4). | Nhẹ | `pages/QuanLyPhatSinh.jsx` | Tách `TheViec`, `HopDoiHan`, `HopChonThe` ra `components/`. |
| 28 | Quản lý phát sinh | 375 | Dòng phụ dưới tiêu đề trang giãn dòng rất rộng (hai dòng cách nhau ~1 dòng trống). | Nhẹ | đầu trang `DauTrang` (dùng chung) | Kiểm `leading` của mô tả trong `DauTrang`. |
| 29 | Bộ lọc (`HopLoc`) | 375 | Hộp không có nền mờ (đúng thiết kế mục 9) nhưng trên 375px hộp phủ gần hết màn (cao 704/720px), nên "không che kín trang" không còn đúng. | Nhẹ | `components/HopLoc.jsx` (dùng chung) | Trên điện thoại cân nhắc dạng tấm trượt từ dưới lên, giới hạn `max-h-[70vh]`. |

## Đã kiểm, không thấy lỗi

- `/projects` ở 768, 1280: không cuộn ngang; dải hành trình, Kanban, kiểu Hạn cuộn trong khung riêng; menu Thao tác nằm trong màn.
- `/projects/changes` ở 768, 1280: cả 5 kiểu xem không cuộn ngang, không thẻ nào bị cắt. Kiểu Lịch ở 375 gọn.
- `/projects/tasks` ở 3 khổ: không cuộn ngang; có khung chờ khi tải; có câu báo khi trống.
- `/projects/deadlines` ở 3 khổ: không cuộn ngang. Mũi tên cuộn hiện ở 768/1280, ẩn ở 375 (đúng thiết kế, vuốt trên điện thoại).
- `/ke-toan` ở 3 khổ: không cuộn ngang trang; bảng nằm trong khung cuộn riêng.
- Bộ lọc (`HopLoc`): Esc và nút X đóng được ở mọi màn đã thử.
- Ngăn thẻ (Chi tiết bản ghi) mở từ "Chuyển cột…", "Nhắn khách", "Ghi phát sinh": phủ cả màn ở 375, Esc và X đóng được, có `aria-modal`.
- Chuông "Thông báo dự án": nằm trong màn ở 375, có cuộn trong, Esc và bấm ra ngoài đóng được.
- Không có lỗi console; không yêu cầu API nào trả 4xx/5xx.

## Chưa kiểm

- Cảm ứng thật (`pointer: coarse`): nút "Đổi ngày…" (Hạn sắp tới, kiểu Hạn của dự án), vùng chạm nới bằng `cham-rong`. Cần thử bằng giả lập thiết bị (DevTools) hoặc điện thoại.
- Kéo thả, và các nút ghi CSDL (Nhắc, Lưu, Duyệt, Từ chối, đổi trạng thái, Xuất CSV) — theo yêu cầu, không bấm.
- Trạng thái lỗi tải (chỉ thấy đường đi tốt; mã có `BaoLoi` ở các màn đã đọc).
- Chỉ xem một dự án chi tiết (dự án thử đang ở chặng sản xuất); dự án ở chặng khác có thể hiện tab/nút khác.
