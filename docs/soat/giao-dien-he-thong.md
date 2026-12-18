# Soát giao diện: Hệ thống, Marketing, phần dùng chung

Ngày 18/12/2026. Phiên `kiem-he-thong`. Chỉ kiểm và báo, không sửa mã.

## Cách kiểm

- **Đăng nhập, đăng ký, quên mật khẩu:** khung trình duyệt của ứng dụng, giả lập điện thoại thật (cảm ứng) ở 375px, 768px và 1280px.
- **Các màn còn lại:** Chrome của người dùng (đã đăng nhập), trong một tab riêng. Mỗi màn chạy trong khung `iframe` cùng nguồn, cỡ cố định 375×700, 768×700 và 1280×700.
  Không đổi cỡ cửa sổ Chrome, vì 4 phiên khác dùng chung Chrome.
  Cách này **không giả lập cảm ứng**, nên lớp `cham-rong` (chỉ bật khi `pointer: coarse`) phải đối chiếu bằng mã.
- Mỗi màn được đo bằng đoạn mã: cuộn ngang, phần tử tràn mép, chữ bị cắt, nút nhỏ hơn 36px, nút không có nhãn, H1.
  Cạnh đó: chụp màn hình, bấm mở rồi đóng hộp thoại, menu, bảng trượt, thử phím Esc, xem lớp chồng bằng `elementFromPoint`,
  bắt lỗi console và mã lỗi HTTP qua `performance.getEntriesByType('resource')`.
- **Không ghi gì:** không bật / tắt quyền, không lưu, không gửi tin, không khôi phục, không đánh dấu đã đọc, không đổi công ty, không đăng xuất.
  Có thu gọn rồi mở lại thanh bên một lần (khoá `menu-trai-thu-gon` trong trình duyệt), đã trả về như cũ.
- Cột "Nguồn": `xem` = đã thấy tận mắt hoặc đo được trên trình duyệt; `mã` = chỉ đọc mã.

Mức: **Nặng** = không bấm được một chức năng, hoặc dễ thao tác nhầm · **Vừa** = sai quy tắc `docs/05`, gặp thường xuyên · **Nhẹ** = thẩm mỹ, vùng chạm hơi nhỏ.

## Bảng lỗi

| # | Màn | Khổ | Lỗi | Mức | Nguồn | File:dòng | Đề xuất sửa |
|---|---|---|---|---|---|---|---|
| 1 | Marketing `/modules/marketing` | 768px (và 375px) | Nút "Mạng xã hội" **đè lên nhóm nút kiểu xem**. Ở 768px, nút "Hoạt động" bị che hết, "Danh sách" bị che một nửa: không bấm được kiểu xem Hoạt động. Ở 375px, biểu tượng "Hoạt động" bị che một nửa. Lý do: khối chứa nút là `flex-1 min-w-0 justify-end`, hẹp hơn nút bên trong nên nút tràn sang trái. | Nặng | xem | `pages/ModulePage.jsx:408`, `:410` | Bỏ `min-w-0` ở khối nút (hoặc thêm `shrink-0`) để hàng tự xuống dòng nhờ `flex-wrap` của hàng cha. Có thể chỉ hiện chữ "Mạng xã hội" từ `lg` trở lên. |
| 2 | Mọi màn có `HopThoai` (66 file; đã thử ở `/workflows`, hộp "Tạo quy trình mới") | mọi khổ | Hộp thoại dùng chung **không đóng bằng Esc và không có nút X**. Đã thử: bấm Esc thì hộp vẫn mở. Chỉ đóng được bằng nút Huỷ hoặc bấm nền. Trái `docs/05` mục 13. | Vừa | xem | `components/HuyHieu.jsx:122` | Thêm `useEffect` nghe Esc gọi `dong()` và nút X ở đầu hộp. Sửa một chỗ là đủ cho cả 66 file. |
| 3 | Mọi màn (máy tính) | 1280px | Cửa sổ chat đang mở thì **hộp thoại mới mở nằm dưới cửa sổ chat**: hai bên cùng `z-50`, chat nằm sau trong DOM. Đã thử: mở chat rồi mở "Tạo quy trình", chat che phần phải hộp. Bấm Esc lúc đó thì đóng cửa sổ chat (nằm dưới) chứ không đóng hộp thoại (đang dùng). | Vừa | xem | `components/chat/BongBongChat.jsx:142`, `components/HuyHieu.jsx:124` | Hạ cửa sổ chat xuống `md:z-40`, hoặc đóng chat khi mở hộp thoại. |
| 4 | Thùng rác `/trash` | 375px | Bảng rộng 631px trong khung 326px, không cột nào dính trái. Nút **"Khôi phục" ở cột cuối, phải cuộn ngang mới thấy**. Chữ trong cột "Mục · công ty" xuống dòng từng chữ. | Vừa | xem | `pages/ThungRac.jsx:53` | Điện thoại đổi sang danh sách thẻ (như Khách hàng), nút Khôi phục nằm trong thẻ. |
| 5 | Kế hoạch tuần `/modules/ke_hoach/week` | 375px | Bảng rộng 1180px trong khung 326px. Cột STT và "Đầu công việc" không dính trái, cuộn sang phải là mất tên việc. | Vừa | xem | `pages/KeHoachTuan.jsx:132` | Cột STT và "Đầu công việc" dính trái (`sticky left-0 bg-white`), theo `docs/05` mục 11. |
| 6 | Kiến thức `/kien-thuc` | 375px | Bấm một bài học thì video **tự phát nhưng nằm ngoài màn** (đỉnh video ở 944px, màn cao 700px). Trang không tự cuộn tới video, người dùng nghe tiếng mà không thấy hình. | Vừa | xem | `pages/KienThuc.jsx:71`, `:34` | Khi chọn bài trên màn hẹp, cuộn tới khung video (`scrollIntoView`); hoặc bỏ `autoPlay` trên điện thoại. |
| 7 | Chuông thông báo | 375px | Nút chat tròn (`z-30`, ở gốc trang) **nằm đè lên danh sách thông báo**, vì thanh đầu là `z-20` nên tấm thông báo bị giữ dưới `z-20`. Đã đo: điểm giữa nút chat thuộc về nút chat, không thuộc tấm thông báo. | Vừa | xem | `components/ChuongThongBao.jsx:69`, `layouts/AppLayout.jsx:529`, `components/chat/BongBongChat.jsx:155` | Ẩn nút chat khi tấm thông báo mở, hoặc trên `max-sm` cho tấm thông báo ra `createPortal` với `z-40`. |
| 8 | Chuông: "Chờ bạn duyệt" | 375px | Nút "Xem & duyệt" / "Từ chối" (hoặc Đồng ý / Từ chối) cao 28px, đứng sát nhau, dễ bấm nhầm Từ chối. "Đánh dấu đã đọc" cao 20px. | Vừa | xem | `components/ChuongThongBao.jsx:82`, `:83`, `:95` | Trên điện thoại dùng `max-sm:!h-10` và `gap-3`. Nút "Đánh dấu đã đọc" thêm `relative cham-rong`. |
| 9 | Thiết kế quy trình `/workflows/:id` | 375px | Chiều cao khung chỉ trừ thanh đầu và chân trang, quên thanh nút đáy (64px). Bản đồ nhỏ và nút phóng to / thu nhỏ bị nút chat và thanh đáy che. Bản đồ nhỏ chiếm gần nửa khung. Trên điện thoại không có bảng thêm nút, nhưng vẫn hiện nút "Phát hành". | Vừa | xem | `pages/ThietKeLuong.jsx:165`, `:198`, `:199` | Trừ thêm 4rem trên `max-md`, ẩn bản đồ nhỏ trên `max-md`, và ghi một dòng "Sửa sơ đồ trên máy tính". |
| 10 | Menu Trợ giúp, menu Tài khoản (và Chuyển phân hệ) | mọi khổ | Không đóng bằng Esc. Đã thử: bấm Esc thì menu vẫn mở. Chuông và bảng Thêm thì đóng bằng Esc được. | Nhẹ | xem | `layouts/AppLayout.jsx:21` (`useDong`) | Thêm nghe Esc vào `useDong`, một chỗ cho cả ba menu (giống `ChuongThongBao.jsx:40`). |
| 11 | Nút Tài khoản ở thanh đầu | < 768px | Không có `aria-label`. Tên đọc được chỉ là chữ cái đầu tên người dùng. | Nhẹ | xem | `layouts/AppLayout.jsx:109` | Thêm `aria-label="Tài khoản"`. |
| 12 | Thanh nút đáy (Marketing, Kế hoạch, Kiến thức) | 375px | Phân hệ chỉ có 1 mục chính thì thanh đáy là "Trang chủ · [mục] · Thêm": nút tròn "Thêm" **lệch sang phải**, không ở giữa như `docs/05` mục 11. | Nhẹ | xem | `layouts/AppLayout.jsx:489` (`nut.slice(0, 2)`) | Chèn "Thêm" ở vị trí `Math.ceil(nut.length / 2)` thay cho số 2 cố định. |
| 13 | Mạng xã hội `/modules/marketing/social` | 375px | Thanh tab (Nhắn tin · Danh bạ · Tự động · Cài đặt) cuộn ngang và hiện thanh cuộn trình duyệt. Tab "Cài đặt" chỉ thấy nửa biểu tượng, không có dấu hiệu còn tab bên phải. | Nhẹ | xem | `pages/MangXaHoi.jsx:24` | Ở `max-sm`, chỉ hiện biểu tượng cho tab không được chọn, hoặc dùng `MuiTenCuon` như các bảng kéo thả. |
| 14 | Mạng xã hội: hộp thư | 375–1280px | Liên kết "Lead #… · công ty" trong danh sách hội thoại cao 16px. Nút "Về danh sách" khoảng 32px. | Nhẹ | xem + mã | `components/mxh/HopThu.jsx:261`, `:78` | Thêm `relative cham-rong` cho cả hai. |
| 15 | Marketing: nút kiểu xem | 375px | Bốn nút kiểu xem cao 28px (`py-1.5`). Nút "Sửa giá trị" trên thẻ khoảng 28px, "Ghim lên đầu" 24px. | Nhẹ | xem | `pages/ModulePage.jsx:405` | Thêm `max-sm:py-2.5`. Nút trong thẻ Kanban: thêm `cham-rong` (phiên CRM có thể đã báo). |
| 16 | Kế hoạch tuần | mọi khổ | Ô chọn Trạng thái và Tiến độ trong bảng cao 25px. Nút chính "Thêm" cao 32px (`!h-8`). | Nhẹ | xem + mã | `pages/KeHoachTuan.jsx:218` | Trên điện thoại cho ô chọn và nút cao ít nhất 36–40px. |
| 17 | Phân quyền `/roles` | < 768px | Thanh "N thay đổi chưa lưu" là `fixed bottom-0 z-30` nên đè lên thanh nút đáy (`z-10`). Nút chat `z-30` nằm sau trong DOM nên có thể che nút "Lưu". **Chưa thấy tận mắt**, vì muốn thanh hiện phải bật / tắt một quyền. | Vừa | mã | `pages/PhanQuyen.jsx:297` | Trên điện thoại thêm `max-md:bottom-16` và `max-md:pr-16`, hoặc ẩn nút chat khi có thay đổi chưa lưu. |
| 18 | Phân quyền `/roles` | ≥ 1024px | Thanh "chưa lưu" lùi trái cố định 260px. Thanh bên thật rộng 264px, khi thu gọn chỉ rộng 76px (đã đo), nên thanh hở 184px. | Nhẹ | mã + đo thanh bên | `pages/PhanQuyen.jsx:297` | Đặt thanh trong khung nội dung (`sticky bottom-0`) thay cho `fixed` + số cố định. |
| 19 | Phân quyền: nút lọc phân hệ | 375px | 17 nút lọc ("Tất cả 15", "Chung 5"…) cao 32px. Ô chọn "Phân hệ của …" cao 32px (`!h-8`). | Nhẹ | xem | `pages/PhanQuyen.jsx:20` (`ChipPhanHe`) | Cao 36px trên điện thoại, hoặc thêm `cham-rong`. |
| 20 | Phân quyền | 375px | Ba nút đầu trang ("Nhân bản quyền", "Tạo nhóm vai trò mới", "Lưu ma trận") xếp thành 3 dòng, chiếm gần nửa màn đầu. `docs/05` mục 6: trên điện thoại nút phụ chỉ hiện biểu tượng. | Nhẹ | xem | `pages/PhanQuyen.jsx:189` (hàng nút đầu trang) | Hai nút phụ dùng `max-sm:sr-only` cho chữ, đứng một hàng. |
| 21 | Nhật ký `/audit-log` | 375px | Bảng rộng 470px trong khung 326px, không cột dính trái. Nút lọc cao 32px. | Nhẹ | xem | `pages/NhatKy.jsx:41` | Cột "Thời điểm" dính trái, hoặc dạng thẻ trên điện thoại. |
| 22 | Quy trình `/workflows` | mọi khổ | 11 nút "Sửa khối …" chỉ có biểu tượng, 32×32px. | Nhẹ | xem | `components/luong/QuanLyKhoi.jsx` | Thêm `cham-rong`. |
| 23 | Thiết kế quy trình | mọi khổ | Màn không có H1: tên quy trình là thẻ `div`. Nút phóng to / thu nhỏ / vừa khung chỉ 26px. Nút "Về danh sách" 32px. | Nhẹ | xem | `pages/ThietKeLuong.jsx:169`, `:167` | Tên quy trình dùng `h1`. Nút điều khiển của React Flow: CSS `.react-flow__controls-button` 36px trên điện thoại. |
| 24 | Bảng "Thêm" | 375px | Nút X đóng bảng 28×28px. Nút chọn công ty cao 34px. | Nhẹ | xem | `layouts/AppLayout.jsx:390`, `:400` | X thêm `relative cham-rong`; nút công ty `py-2.5`. |
| 25 | Hướng dẫn trang | 375px | Hai tab "Trang này / Sổ tay" cao 32px. Nút "Đóng hướng dẫn" 32px. | Nhẹ | xem | `components/HuongDanTrang.jsx:59`, `:80` | Tab `h-10` trên điện thoại; nút X thêm `cham-rong`. |
| 26 | Thanh đầu: Trợ giúp, chuông, nút thu gọn menu | 375–1280px | Nút biểu tượng 36×36px. Chưa có `cham-rong`. | Nhẹ | xem | `layouts/AppLayout.jsx:80`, `:313`; `components/ChuongThongBao.jsx:62` | Thêm `cham-rong` (các nút đã đứng riêng). |
| 27 | Cửa sổ chat | < 768px | Phủ toàn màn hình, có `role="dialog"` nhưng thiếu `aria-modal="true"` (đã đo). Nút đóng và nút "Tin nhắn mới" 35×35px. | Nhẹ | xem | `components/chat/BongBongChat.jsx:142` | Thêm `aria-modal="true"`; nút đầu cửa sổ cao 40px. |
| 28 | Cửa sổ chat: ô soạn tin, hộp Chuyển tiếp | mọi khổ | Esc để bỏ gợi ý / bỏ trích dẫn trong ô soạn tin lại lan lên `window`, nên đóng luôn cả cửa sổ chat. Hộp Chuyển tiếp không tự nghe Esc, Esc cũng đóng cả cửa sổ chat. | Nhẹ | mã | `components/chat/CuocTroChuyen.jsx:274`, `components/chat/ChuyenTiep.jsx:27`, `BongBongChat.jsx:133` | Gọi `e.stopPropagation()` khi Esc đã xử lý trong ô soạn; hộp Chuyển tiếp nghe Esc riêng. |
| 29 | Thanh đầu trang module | 768px | Ô tìm thẻ chỉ còn khoảng 150px, chữ gợi ý bị cắt ("Tìm thẻ theo tên, SĐ"). | Nhẹ | xem | `layouts/AppLayout.jsx:183` | Ở `md` đến `lg` dùng gợi ý ngắn "Tìm thẻ…". |
| 30 | Đăng nhập `/login` | mọi khổ | Hai nút SSO đang tắt dùng chữ `slate-400` trên nền `slate-100`, tương phản khoảng 2,4:1. Nhãn "Chưa bật" xuống hai dòng ở 375px. | Nhẹ | xem | `pages/DangNhap.jsx:19`, `:20` | Chữ `slate-500`; nhãn thêm `whitespace-nowrap shrink-0`. |
| 31 | Đăng nhập, Quên mật khẩu, Đăng ký | 375px | Liên kết chữ thấp: "Quên mật khẩu?" 20px, "Về trang đăng nhập" 20px, "Đăng nhập ngay" 17px, "Chính sách bảo mật" và "Xoá dữ liệu" 16px. | Nhẹ | xem | `pages/DangNhap.jsx:109`, `:136`; `DangKyWorkspace.jsx`; `KhoiPhucMatKhau.jsx` | Thêm `relative cham-rong` cho liên kết đứng riêng. |

## Ghi chú môi trường (không phải lỗi giao diện)

- Máy chủ dev rất chậm lúc kiểm, vì 5 phiên chạy cùng lúc: `/api/auth/toi` mất 13–22 giây, `/api/ban-ghi/tong-quan` mất 4–10 giây.
  Khi tải lại trang, "Đang tải…" hiện hơn 10 giây. Hai lần gặp mã **503** (`/api/ban-ghi/tong-quan`, `/api/hop-thu`) khi chuyển trang nhanh; thử lại thì được 200.
  Cần xem nhật ký backend để biết 503 đến từ backend hay từ Supabase.
- Không có lỗi console trên 14 màn đã mở (đo trong iframe, có bắt `console.error`, `error`, `unhandledrejection`).
- Kết nối Claude `/integrations/claude` hiện báo "Supabase chưa bật OAuth Server". Đây là cấu hình CSDL dev; trang hiện lỗi đúng chỗ.
- Thẻ số "Đã chốt tháng này" ở Marketing hiện "0 đ" nhưng dòng dưới ghi "416 thẻ · tỷ lệ chốt 100%". Dễ hiểu sai, nên để phiên CRM / Marketing xem số liệu.

## Đã kiểm, không thấy lỗi

- Cả 13 màn (kể cả Marketing ở kiểu xem Tổng quan, Danh sách, Hoạt động) ở 375px, 768px, 1280px: **không cuộn ngang trang**, không phần tử tràn mép, không chữ bị cắt, không nút thiếu nhãn.
- Bảng "Thêm": mở trượt lên, đóng bằng Esc được, có `aria-modal`, nằm trên nút chat. Có tìm chức năng, có chọn công ty (không bấm thử chọn).
- Chuông: tấm thông báo trên 375px chiếm ngang màn, không tràn; đóng bằng Esc và bấm ngoài.
- Hướng dẫn trang: phủ toàn màn trên điện thoại, nằm trên nút chat, đóng bằng Esc.
- Cửa sổ chat trên điện thoại: toàn màn hình, ô nhập chữ 16px (iPhone không tự phóng to). Trợ lý AI hiện "chưa sẵn sàng" đúng chỗ.
- Thanh bên máy tính: thu gọn còn 76px, mọi mục có `title`, không tràn; mở lại bình thường.
- Phân quyền: công tắc quyền 36×20px nhưng có `cham-rong`. Ô chọn phạm vi 176×36px. Đầu nhóm "Phân hệ: …" dính khi cuộn.
- Cấu hình công ty `/settings`: một biểu mẫu dài, không có tab, nhãn rõ, không tràn.
- Đăng ký: các ô đánh dấu 16px nằm trong nhãn cao 52–132px, bấm vào nhãn được.

## Chưa kiểm

- Cảm ứng thật cho các màn cần đăng nhập: vuốt đóng bảng "Thêm", vùng nới `cham-rong`. Lý do: kiểm trong iframe, không giả lập `pointer: coarse`.
- Thanh "chưa lưu" ở Phân quyền (lỗi 17): muốn thanh hiện phải bật / tắt một quyền, mà brief cấm.
- Mở một cuộc hội thoại trong hộp thư Mạng xã hội và trong chat: có thể đánh dấu đã đọc (ghi CSDL), nên không mở.
- Hộp thoại xác nhận Khôi phục ở Thùng rác: không bấm.
