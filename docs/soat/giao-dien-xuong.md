# Soát giao diện: Sản xuất, Lắp đặt, Thu mua – Kho (18/12/2026)

Phiên kiểm riêng, chỉ kiểm và báo. Không sửa mã, không commit, không ghi CSDL.

- Nhánh `viec/pkmax-bit`, commit `65385f7`, giao diện chạy ở localhost:5174 (backend 4001, CSDL dev, chỉ đọc).
- Trình duyệt: Chrome của người dùng (đã đăng nhập sẵn). Công ty đang chọn là "Nhôm Kính Phúc Đạt", giữ nguyên, không đổi.
- Cách đo 3 khổ: nhúng trang vào iframe cùng nguồn rộng 375×812, 768×1024 và 1280×800, rồi đo DOM bên trong.
  Không dùng `resize_window`, nên **chưa giả lập được cảm ứng** (`pointer: coarse`). Các mục chỉ hiện trên máy cảm ứng
  (lớp `cham-rong`, nút "Xếp ngày…", "Chuyển sang…" trên thẻ Kanban) kiểm bằng đọc mã, cộng ép hiện nút để mở hộp.
- Chỉ mở rồi đóng (Huỷ / Đóng / bấm nền). Không bấm Lưu, Tiếp, Xếp, Gửi, Nhận hàng (bước lưu), Xuất kho, Ghi điều chỉnh.
  Không kéo thả, không sửa ô Sức làm.
- Bảng điều khiển không có lỗi. Mọi lời gọi `/api/` đều trả 200, không có 4xx/5xx.
- Máy chủ dev chậm (5–12 giây mỗi trang) vì 5 phiên cùng chạy. Không tính là lỗi giao diện.
- Dữ liệu dev không có thẻ nào mang nhãn "Tạm dừng" / "Chưa qua cổng" (lời gọi `canh-bao` trả 200). Phần này chỉ kiểm bằng đọc mã (dòng 31).
- Đường dẫn file tính từ `frontend/src/`. "Chung CRM" = thành phần dùng chung với CRM, có thể phiên kiểm CRM cũng báo.

## Bảng lỗi

| # | Màn | Khổ | Lỗi | Mức | file:dòng | Cách sửa đề xuất |
|---|---|---|---|---|---|---|
| 1 | Sản xuất / Lắp đặt, kiểu xem Tổng quan | 375, 768, 1280 | Khối "Hoạt động gần đây" rộng khoảng 1.180px. Vùng nội dung cuộn ngang, nửa phải bị cắt (đo: 1198/358 ở 375px, 1214/999 ở 1280px). Nguyên nhân: lưới 1 cột ngầm co theo dòng chữ `truncate` dài nhất. | Nặng | `components/module/TongQuan.jsx:225` (dòng 137 cùng kiểu) | Thêm `grid-cols-1` (cột `minmax(0,1fr)`), hoặc `min-w-0` cho ô con. Chung CRM. |
| 2 | Lịch lắp tuần | 375 | Mỗi ô ngày rộng 399px trong khung 326px. Trang cuộn ngang, thẻ bị cắt mép phải. Cùng nguyên nhân dòng 1. | Nặng | `pages/LichLapTuan.jsx:73` | Thêm `grid-cols-1` cho khổ nhỏ. |
| 3 | Mọi hộp dùng `HopThoai`: Đơn mua, Nhà cung cấp, Xuất kho, Kiểm kê, Thêm kho, Đổi lịch (Điều phối), Xếp ngày (Kế hoạch SX) | mọi khổ | Phím Esc không đóng hộp (đã thử). Không có nút X. Chỉ đóng được bằng Huỷ hoặc bấm nền. Trái docs/05 mục 13. | Vừa | `components/HuyHieu.jsx:122` | Thêm bắt phím Esc gọi `dong`, thêm nút X có `aria-label`. Một chỗ sửa cho cả hệ thống. |
| 4 | Thẻ chi tiết Sản xuất / Lắp đặt | 375 | Tiêu đề bị ép còn khoảng 90px vì nút "Thao tác", ghim, X nằm cùng hàng. Mỗi chữ một dòng; đầu thẻ chiếm hơn nửa màn (thẻ Lắp đặt: khoảng 470/812px). | Vừa | `components/module/ChiTietBanGhi.jsx:478` | Trên `max-sm`: cho cụm nút xuống hàng riêng (`flex-wrap`), hoặc đặt tiêu đề dưới cụm nút. Chung CRM. |
| 5 | Thẻ chi tiết Sản xuất / Lắp đặt | 375 | Nút nổi "Hướng dẫn trang này" (góc dưới trái) che hàng tab Thành viên / Bình luận / Lịch sử / Quy trình & KPI và nội dung cuối thẻ. | Vừa | `layouts/AppLayout.jsx:84` | Ẩn trên màn hẹp và đưa vào menu Thao tác, hoặc đặt trong đầu thẻ. Chung CRM. |
| 6 | Kế hoạch SX, Điều phối lắp, Kanban | 768, 1280 | Mũi tên cuộn là một dải bấm rộng 64px, phủ suốt chiều cao vùng cuộn (Kế hoạch SX: cao 2.431px). Dải này che link thẻ và nút bút chì ở cột sát mép phải (đo `elementFromPoint`: bấm trúng mũi tên chứ không trúng thẻ). Rê chuột qua là tự cuộn mất. | Vừa | `components/MuiTenCuon.jsx:44` | Cho `button` `pointer-events-none`, chỉ vòng tròn 56px nhận bấm; hoặc thu dải chỉ còn vòng tròn. |
| 7 | Kế hoạch sản xuất | 375, 768 | Cột "Chưa xếp lịch" nằm trên, cao 70vh, có thanh cuộn riêng. Lịch 14 ngày bị đẩy khỏi màn đầu; cuộn lồng trong cuộn. | Vừa | `pages/KeHoachXuong.jsx:116`, `:121` | Dưới `lg`: bỏ `max-h-[70vh]` hoặc cho cột thu gọn / mở ra; hoặc đặt lịch lên trước. |
| 8 | Mua hàng, Kho | 375 | Hàng tab cuộn ngang, lộ cả thanh cuộn ngang và dọc dưới chữ. Tab cuối ("Nhà cung cấp", "Sổ kho", "Kho") khuất mép phải. | Vừa | `pages/MuaHang.jsx:74`, `pages/Kho.jsx:156` | Ẩn thanh cuộn, `overflow-y-hidden`; hoặc tab chỉ biểu tượng / chữ ngắn trên điện thoại. |
| 9 | Mua hàng (3 tab), Kho (Tồn, Chờ nhận, Sổ) | 375 | Bảng rộng 600–760px cuộn trong khung riêng (đúng), nhưng cột đầu không dính trái. Cột chính (Cần ngày, Cho thẻ, Tồn, Trạng thái) khuất, phải cuộn mới thấy. | Vừa | `pages/MuaHang.jsx:88,107,121`, `pages/Kho.jsx:170,185,198` | Cột đầu `sticky left-0 bg-white`, hoặc đổi thành danh sách thẻ trên điện thoại (như màn Khách hàng). |
| 10 | Mua hàng (Đơn mua, Nhà cung cấp), Kho (Chờ nhận hàng) | mọi khổ | Hàng bấm mở hộp nhưng là `tr onClick`, `tabIndex = -1`. Bàn phím không tới được, trình đọc màn hình không biết bấm được. | Vừa | `pages/MuaHang.jsx:111,125`, `pages/Kho.jsx:189` | Đặt `<button>` ở ô mã đơn / tên NCC, giữ bấm cả hàng cho chuột. |
| 11 | Mua hàng, tab Yêu cầu chờ mua | 375 | Ô chọn yêu cầu chỉ 16×16px, khó chạm. Nút "Lập đơn mua" cao 36px. | Vừa | `pages/MuaHang.jsx:93`, `:86` | Bọc `label` cả ô (vùng chạm ≥ 40px) hoặc `cham-rong`; bỏ `!h-9` trên điện thoại. |
| 12 | Hộp Đơn mua mới | 375 | Ô "+ Thêm hàng từ danh mục…" giãn theo tên hàng dài nhất (`!w-auto`). Thân hộp cuộn ngang (397/326). | Vừa | `components/thuMua/HopDonMua.jsx:162` | Thay bằng `w-full` hoặc `max-w-full`. |
| 13 | Hộp Đơn mua (xem / nhận hàng) | 375 | Bảng dòng hàng rộng 640–677px trong khung 276–291px. Chỉ thấy cột Hàng và ĐVT; SL, Đã nhận, Thiếu và ô nhập Số đạt / Số lỗi phải cuộn ngang mới thấy, mới gõ được. | Vừa | `components/thuMua/HopDonMua.jsx:130`, `:150` | Trên điện thoại mỗi dòng hàng thành một thẻ (tên ở trên, số ở dưới). |
| 14 | Điều phối lắp, hộp Đổi lịch | mọi khổ | Giờ lấy hàng và giờ lắp dùng `<input type="time">` trần. Chrome đang thử hiện "--:-- --" (kiểu SA/CH 12 giờ), trái luật giờ HH:mm 24h (docs/05 mục 7). | Vừa | `pages/DieuPhoiLap.jsx:168`, `:176` | Ô giờ 24h riêng (giống `ONgay`), hoặc ô chọn HH:mm. |
| 15 | Điều phối lắp | 375 | Danh sách theo ngày không đánh dấu thẻ trùng lịch. Máy tính có khung vàng "Trùng: …" từng ô; điện thoại chỉ có tổng "1 ô trùng lịch" ở đầu trang. | Vừa | `pages/DieuPhoiLap.jsx:186–210` | Truyền `bang.trung` vào `DanhSachNgay`, hiện nhãn "Trùng" ở thẻ hoặc ngày đó. |
| 16 | Sản xuất / Lắp đặt, nút đổi kiểu xem | 375 | Bốn nút Tổng quan / Kanban / Danh sách / Hoạt động chỉ cao 28px, không có `cham-rong`. | Vừa | `pages/ModulePage.jsx:404–406` | Cao 40px trên điện thoại hoặc thêm `relative cham-rong`. Chung CRM. |
| 17 | Thẻ Sản xuất, tab Thông tin | 375 | Nút chữ nhỏ, không có `cham-rong`: "Xin dời ngày lắp" (cao 16px), "Yêu cầu vật tư" và "Phụ kiện & đá từ báo giá" (cao 20px), "Ghi màu / mã vật liệu" (22×22), "Đổi xưởng / loại" (cao 32px). Thẻ Lắp đặt thêm "Xem SĐT" (cao 16px). | Vừa | `components/module/DeNghiHan.jsx:77`, `khoi/KhoiSanXuat.jsx:202–205`, `khoi/HangMucSx.jsx:38`, `khoi/DoiXuongSx.jsx:36` | Thêm `relative cham-rong`; nút `!h-8` thì để 40px trên điện thoại. |
| 18 | Hộp Đơn mua | 375 | Nút nhỏ: "Đổi" ngày hẹn (19×20), thùng rác bỏ dòng (28px), nút X "Thôi" (32px), "Đóng đơn còn thiếu…" và "Huỷ đơn mua…" (cao 20px). Biểu tượng X và Thùng rác thiếu `aria-hidden`. | Vừa | `components/thuMua/HopDonMua.jsx:106,113,154,177,181,184,188` | Thêm `relative cham-rong`; biểu tượng thêm `aria-hidden`. |
| 19 | Sản xuất: dải số liệu và Tổng quan xưởng | mọi khổ | Hai chỗ cùng nhãn "Xong tháng này" nhưng ra 17 và 15. Dải đếm mọi thẻ đã kết thúc (cả huỷ); Tổng quan xưởng chỉ đếm cột "thắng". Bên cạnh đó "Chưa nhận 1" (chưa có phụ trách) đứng gần "Chờ tiếp nhận 12" (chưa bấm Tiếp nhận) rất dễ nhầm. | Vừa | `components/module/DaiSoLieuModule.jsx:29,45,47`, `lib/tongQuanXuong.js:8` | Thống nhất cách đếm, hoặc đổi nhãn dải thành "Đóng tháng này" và "Chưa giao". |
| 20 | Lắp đặt: thanh đáy | 375 | Phân hệ có 1 mục chính, nên thanh đáy chỉ có Trang chủ + Lắp đặt và nút tròn "Thêm" bị đẩy ra mép phải. Luật nói "Thêm" ở giữa. | Nhẹ | `layouts/AppLayout.jsx:489` | Khi ít mục thì vẫn đặt "Thêm" ở giữa (chèn ô trống), hoặc khai thêm mục `chinh` (Lịch lắp tuần) trong `lib/phanHe.js`. |
| 21 | Bảng điều phối đội (máy tính) | 1280 | Cột ngày khoảng 85px, tiêu đề thẻ cắt còn "[THỬ-V…". Chỉ đọc được bằng `title` khi rê chuột. | Nhẹ | `pages/DieuPhoiLap.jsx:107`, `:131` | Cho tiêu đề 2 dòng (`line-clamp-2`), hoặc nới `min-w` bảng. |
| 22 | Bảng điều phối đội | 1280 | Nút bút chì "Đổi" 18×18px khi dùng chuột (cảm ứng đã nới 44px). | Nhẹ | `pages/DieuPhoiLap.jsx:129` | Nới lên khoảng 28px. |
| 23 | Điều phối lắp, hộp Đổi lịch | mọi khổ | Nút "Lưu" bật cả khi chưa đổi gì. Nhãn ô dùng `text-[13px] font-medium` thay `nhan-truong`, khác các hộp khác. | Nhẹ | `pages/DieuPhoiLap.jsx:165`, `:167–176` | Tắt Lưu khi không đổi gì; đổi nhãn sang `nhan-truong`. |
| 24 | Điều phối lắp | 375 | Dòng "Lắp" có nút "Chuyển sang…" nhưng mở hộp đổi **ngày lấy hàng**. Trên máy tính, kéo thẻ Lắp thì mở hộp xin Sale dời ngày lắp. Cùng chữ, hai việc khác nhau. | Nhẹ | `pages/DieuPhoiLap.jsx:205` | Dòng "Lắp" ghi "Đổi đội / giờ…", thêm nút "Xin dời ngày lắp". |
| 25 | Thẻ chi tiết Sản xuất / Lắp đặt | 375 | 8 tab xuống 4 hàng, dính trên đầu khi cuộn, chiếm khoảng 150px; vùng nội dung còn ít. | Nhẹ | `components/module/ChiTietBanGhi.jsx:710` | Trên điện thoại cho tab một hàng cuộn ngang (ẩn thanh cuộn), hoặc bỏ dính. |
| 26 | Sản xuất, dải số liệu | 375 | Ghi chú dưới số bị cắt: "chưa có thẻ mới hô…", "0 thẻ đến hạn hôm …". | Nhẹ | `components/module/DaiSoLieuModule.jsx` (dạng mở rộng) | Cho ghi chú xuống dòng trên điện thoại. |
| 27 | Kế hoạch SX, Lịch lắp, Điều phối, Mua hàng, hộp Đơn mua | mọi khổ | Chữ nhỏ màu `slate-400` (tương phản < 4,5:1): "#số" trên thẻ, "Đơn nào cũng đã có ngày xong.", "Không có lịch", "Không có thẻ", "lắp dd/mm" ở cột Cần ngày, NCC ngừng, số Thiếu = 0. | Nhẹ | `pages/KeHoachXuong.jsx:34,123`, `pages/LichLapTuan.jsx:93`, `pages/DieuPhoiLap.jsx:192`, `pages/MuaHang.jsx:99,125`, `components/thuMua/HopDonMua.jsx:149` | Đổi sang `slate-500`. |
| 28 | Kế hoạch SX; thẻ Sản xuất | mọi khổ | Ngày rút còn dd/mm: "Lắp 09/12", "Trễ kế hoạch 08/12", "thẻ ghi 28/11". Luật chỉ cho rút ở nhãn trục biểu đồ. | Nhẹ | `pages/KeHoachXuong.jsx:37,39` | Dùng đủ `ngayVN()` hoặc xin ngoại lệ cho thẻ hẹp trong docs/05. |
| 29 | Lịch lắp tuần, Kho | mọi khổ | Ô lọc đặt thẳng trên trang ("Mọi người", "Tất cả kho") thay vì nút Bộ lọc + `HopLoc`. Trái docs/05 mục 9. | Nhẹ | `pages/LichLapTuan.jsx:63`, `pages/Kho.jsx:162` | Chuyển vào `HopLoc`, hiện chip khi đang lọc. |
| 30 | Lịch lắp, Điều phối, Mua hàng, Kho | 375 | Nút phụ vẫn giữ chữ trên điện thoại: "Xuất CSV", "Bảng điều phối đội", "Lịch lắp tuần", "In", "In sổ", "Thêm kho". | Nhẹ | `pages/LichLapTuan.jsx:52,66`, `pages/DieuPhoiLap.jsx:88`, `pages/Kho.jsx:152–153`, `components/thuMua/HopDonMua.jsx:79` | Bọc chữ trong `<span className="max-sm:sr-only">`. |
| 31 | Nhãn "Tạm dừng" / "Chưa qua cổng" (Kanban, Lịch lắp, Điều phối) | mọi khổ | **Đọc mã, chưa thấy trên màn** (dữ liệu dev không có thẻ mang nhãn). Lý do dừng, người dừng và giờ dừng chỉ nằm trong `title`: điện thoại và trình đọc màn hình không xem được. | Nhẹ | `components/module/NhanCanhBao.jsx:14,16` | Đưa lý do vào `aria-label` / `sr-only`; ở thẻ chi tiết hiện lý do thành chữ. |
| 32 | Kế hoạch sản xuất | mọi khổ | **Đọc mã:** tải lỗi thì `d` vẫn `null`, khung chờ nhấp nháy mãi bên dưới câu báo lỗi; không có nút Tải lại. | Nhẹ | `pages/KeHoachXuong.jsx:67`, `:115` | Khi lỗi thì thôi vẽ khung chờ; `BaoLoi thuLai={tai}`. |
| 33 | Kho: hộp Kiểm kê, hộp Thêm kho | mọi khổ | "Lý do" bắt buộc (≥ 3 ký tự) và "Tên kho" bắt buộc nhưng nhãn không có dấu `*`; nút lưu chỉ tắt mà không nói vì sao. | Nhẹ | `pages/Kho.jsx:92`, `:110` | Thêm `*` và câu nhắc ngay dưới ô. |
| 34 | Kho: hộp Xuất kho | mọi khổ | Bấm "Thêm dòng" rồi không bỏ được dòng thừa. | Nhẹ | `pages/Kho.jsx:55–66` | Thêm nút bỏ dòng (như hộp Đơn mua). |
| 35 | Hộp Đơn mua | mọi khổ | Bấm "Nhận hàng" mở phần nhập phiếu, nhưng không có nút thôi nhận; chỉ có "Đóng" cả hộp. | Nhẹ | `components/thuMua/HopDonMua.jsx:86–90` | Thêm nút "Thôi" đặt `nhan` về `null`. |
| 36 | Hộp Đơn mua mới | mọi khổ | Bảng dòng hàng trống chỉ còn hàng tiêu đề, không có câu hướng dẫn (docs/05 mục 8). | Nhẹ | `components/thuMua/HopDonMua.jsx:138–156` | Thêm dòng "Chưa có hàng. Chọn từ danh mục hoặc thêm dòng ngoài danh mục." |
| 37 | Mua hàng, Kho (Sổ kho) | 768 | Bảng 720/760px trong khung 717px: hiện thanh cuộn ngang chỉ vì 3–43px. | Nhẹ | `pages/MuaHang.jsx:88`, `pages/Kho.jsx:198` | Hạ `min-w` hoặc để bảng co từ `md`. |
| 38 | Kho, tab Kho | mọi khổ | Kho ngừng dùng chỉ báo bằng chữ xám, không có chữ "Ngừng" (docs/05 mục 13: không truyền nghĩa chỉ bằng màu). | Nhẹ | `pages/Kho.jsx:212` | Thêm `<Nhan mau="xam">Ngừng</Nhan>` như bảng NCC. |
| 39 | Kho | mọi khổ | **Đọc mã:** danh sách kho và dữ liệu tab là hai lời gọi riêng. Nếu bảng về trước thì câu vàng "Công ty chưa có kho" nháy lên rồi tắt. Tab Tồn kho còn gọi `/thu-mua/ton` hai lần mỗi lần tải. | Nhẹ | `pages/Kho.jsx:134–137`, `:166` | Chỉ hiện câu khi danh sách kho đã tải xong; tab Tồn dùng lại `ton`. |
| 40 | Kanban Sản xuất / Lắp đặt | cảm ứng | **Đọc mã:** nút bút chì "Sửa giá trị" chỉ hiện khi rê chuột (`opacity-0`, không có `pointer-coarse:opacity-100`). Trên cảm ứng không thấy. | Nhẹ | `components/module/Kanban.jsx:129–131` | Thêm `pointer-coarse:opacity-100`. Chung CRM. |

## Đã kiểm, không thấy lỗi

- Kanban, Danh sách, Hoạt động của Sản xuất và Lắp đặt: không cuộn ngang trang ở cả 3 khổ. Cột Kanban / Hoạt động cuộn trong khung riêng, có dừng theo cột trên điện thoại.
- Danh sách Sản xuất ở 1280: bảng cuộn trong khung riêng.
- Thẻ chi tiết Sản xuất / Lắp đặt: đủ 8 tab, bấm qua từng tab không lỗi, không tràn; dải Tiến trình cuộn trong khung riêng.
- Kế hoạch SX: cột Chưa xếp lịch, 14 ngày, số "n/sức làm" và màu quá tải hiện đúng. Mũi tên cuộn ẩn trên điện thoại (cố ý, vuốt thay).
  Hộp "Xếp ngày…" (ép hiện nút để mở): nằm gọn trong màn 375px, bấm nền thì đóng, ô ngày dùng `ONgay`.
- Điều phối lắp ở 375: danh sách theo ngày, nút "Chuyển sang…" cao 44px, hộp Đổi lịch vừa màn, Huỷ đóng được. Ở 768 và 1280: bảng đội × ngày cuộn trong khung riêng.
- Lịch lắp tuần ở 768 và 1280: lưới 2 cột không tràn.
- Mua hàng và Kho ở 1280: bảng vừa khung. Hộp Xuất kho, Kiểm kê, Thêm NCC nằm gọn trong màn 375px, chân hộp không tràn.

## Chưa kiểm

- Cảm ứng thật (`pointer: coarse`): vùng nới `cham-rong`, nút "Chuyển sang…" trên thẻ Kanban, bút chì 44px ở bảng điều phối.
  Cần chạy lại trên máy hoặc khung giả lập điện thoại khi không còn phiên khác dùng chung cửa sổ.
- Nhãn "Tạm dừng" / "Chưa qua cổng" trên màn thật (dữ liệu dev không có thẻ mang nhãn).
- Mọi bước ghi CSDL: kéo thả, Lưu, Tiếp, Gửi, Nhận hàng, Xuất / Nhập kho, Sức làm.
- Thông báo thành công sau khi lưu (vì không lưu gì).
