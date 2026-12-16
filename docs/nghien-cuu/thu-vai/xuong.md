# Thử vai xưởng (quản đốc xưởng / thợ xưởng): lỗ hổng giao diện và quyền

Ngày 03/12/2026. Mã ở nhánh `viec/pkmax-bit`, commit `8972969`. Phiên THỬ, không sửa code, không chạy migration.

## 0. Cách thử và giới hạn

- **PGlite** (Postgres tạm, không chạm CSDL dev): áp 183 migration (001…450, bỏ 111), 0 migration lỗi. Dựng 3 công ty trong một hệ sinh thái:
  Bán (Sale), Xưởng (quản đốc + thợ), Lắp (điều phối). Deal có khách giả (SĐT `0900000999`) và ghi chú Sale có số tiền cọc.
  Sale bàn giao xưởng, lập kế hoạch lắp. Sau đó gọi hàm SQL bằng đúng người quản đốc / thợ / Sale. File test tạm đã xoá.
- **Đọc mã giao diện**: `KhoiSanXuat.jsx`, `ThongTinLenh.jsx`, `KhoiViec.jsx`, `Kanban.jsx`, `KeHoachXuong.jsx`, `TongQuanXuong.jsx`, `HopGiaHan.jsx`, `ChiTietBanGhi.jsx`.
- **Bấm thật trên dev: đã làm một phần (mục 4).** Đăng nhập bằng tài khoản thử **"Thử Sản Xuất", vai Quản đốc xưởng**, công ty
  Nhôm Kính Phúc Đạt (KHÔNG phải quản trị). Vai này không vào được CRM, nên không tự tạo được deal; Sale chưa bàn giao thẻ thử nào
  trong lúc thử. Các tình huống cần deal (lệnh từ deal, đề nghị dời ngày lắp, Sale đổi ngày lắp, deal huỷ, bàn giao Lắp đặt, cổng giao hàng)
  vẫn chỉ có kết quả PGlite.
  - Dòng ghi "PGlite": quyền **thật** của quản đốc / thợ ở công ty khác, kết luận đứng được.
  - Dòng ghi "mã": suy ra từ mã giao diện. Dòng ghi "bấm": đã thấy trên màn dev bằng tài khoản quản đốc.
  - Thợ xưởng chưa bấm được (không có tài khoản thợ); kết luận về thợ chỉ từ PGlite.

## 1. Bảng lỗ hổng

Mức: **CHẶN** (phải sửa trước khi xưởng dùng thật) · **NÊN SỬA** · **GHI CHÚ**.

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|---|
| 1 | Thẻ Sản xuất ở xưởng công ty khác: phần mô tả | Thẻ SX chép **nguyên mô tả deal**. Ghi chú thử "khách khó tính, đã cọc 50tr" hiện cho quản đốc **và thợ**, dù vai của họ không có quyền "Xem giá trị tiền". Kèm tên đầy đủ + địa chỉ khách. | Xưởng chỉ nhận "Ghi chú cho xưởng" do Sale viết riêng lúc bàn giao. Không chép mô tả deal. | **CHẶN** (lộ thông tin tiền và ghi chú nội bộ của khách sang công ty khác) | PGlite: kết quả 00, 45. Mã: `database/293_thanh_vien_du_an_sx.sql` dòng 136–138 (`b.mo_ta` chép thẳng) |
| 2 | Thẻ SX: tiêu đề | Tiêu đề thẻ SX = tiêu đề deal. Deal thử đặt tên kèm SĐT, nên quản đốc / thợ thấy SĐT, mà `xem_sdt_lenh_lap` lại chặn xưởng xem SĐT. Thông báo "Lệnh sản xuất mới…", "Bạn có việc mới…" cũng mang SĐT đó. | Tiêu đề thẻ SX tự đặt: "Phân loại + tên viết tắt khách" (như thẻ Lắp đặt dùng `ten_viet_tat`), hoặc lọc SĐT khỏi tiêu đề. | **CHẶN** nếu Sale có thói quen ghi SĐT vào tên deal (cần hỏi vai Sale); không thì NÊN SỬA | PGlite: 00, 01, 44. `298_lap_dat_dot_0.sql` dòng 8 tự ghi "Còn hở: tiêu đề chép từ deal" |
| 3 | Sale kéo ngày lắp **sớm hơn** ngày xưởng dự kiến xong (đơn chưa có Lắp đặt) | Lắp 08/12, xưởng xong 22/12: xem trước không báo lỗi (`loi: null`), lưu được. Ngày xong giữ 22/12, nên thẻ SX có ngày xong **sau** ngày lắp. Xưởng chỉ nhận một tin thường. | Xem trước phải đỏ "Xưởng dự kiến xong 22/12, sau ngày lắp mới". Hoặc bắt Sale gửi **đề nghị** cho xưởng duyệt (như chiều xưởng → Sale). Thẻ SX hiện cảnh báo "Ngày xong sau ngày lắp". | **CHẶN** (thao tác bình thường; khách đến lắp mà hàng chưa xong) | PGlite: 55, 56, 57, 58 |
| 4 | Cùng tình huống 3 nhưng đã có thẻ Lắp đặt | Bị chặn theo **ngày lấy hàng** của Lắp đặt ("đổi ngày lấy hàng trước"), không theo ngày xong của xưởng. | Một luật chung: ngày lắp ≥ ngày xưởng xong (+ ngày lấy hàng nếu có). | NÊN SỬA | PGlite: 51, 52 |
| 5 | Xưởng tự gia hạn thẻ SX **qua cả ngày lắp** | Có bắt lý do + bên gây trễ, nhưng không chặn khi hạn mới > ngày lắp, và **Sale không được báo**. Trang Hạn của Sale không thấy gì. | Hạn mới > ngày lắp thì bắt chuyển thành **đề nghị dời ngày lắp** gửi Sale, hoặc ít nhất báo Sale. | **NÊN SỬA** (gần CHẶN) | PGlite: 24 (lưu được), 70 (thông báo của Sale chỉ có "đã tiếp nhận" và "đề nghị") |
| 6 | Hộp Gia hạn: bên gây trễ | Ô "Bên gây trễ" mặc định chọn **Khách**. Xưởng trễ vì thiếu ván mà bấm nhanh là đổ lỗi cho khách, số đo trễ theo bên sai. | Không chọn sẵn, bắt người dùng chọn. Hoặc mặc định "Nội bộ" khi người gia hạn là xưởng. | NÊN SỬA | Mã: `HopGiaHan.jsx` dòng 14 `useState('khach')` |
| 7 | Deal bị huỷ giữa chừng | Xưởng nhận tin "tạm dừng lệnh, hỏi Sale" và thẻ hiện dải đỏ. Nhưng vẫn **tạo được yêu cầu mua vật tư mới** và **chuyển cột** bình thường. Yêu cầu mua đã gửi vẫn ở trạng thái `cho_mua`, bên thu mua không được báo. | Thẻ của deal đã huỷ: khoá tạo yêu cầu mua (hoặc bắt xác nhận). Yêu cầu mua chưa mua chuyển "tạm dừng" và báo thu mua. | **NÊN SỬA** (tốn tiền mua vật tư cho đơn đã huỷ) | PGlite: 60, 61, 62, 71 |
| 8 | Trang Dự án `/du-an` với quản đốc ở công ty xưởng | Trống (`ds_du_an(xưởng) = []`), vì deal nằm ở công ty bán. Chuông thông báo gom theo dự án đặt ở trang này. | Hoặc trang Dự án liệt kê dự án có thẻ của mình, hoặc menu của quản đốc dẫn thẳng về Sản xuất / Kế hoạch SX, không dẫn vào trang trống. | NÊN SỬA | PGlite: 18 |
| 9 | Trang Hạn `/du-an/han` của quản đốc | Chỉ có "hạn thẻ". Không có **ngày xưởng dự kiến xong**, không có **ngày lắp**, hai ngày xưởng sợ trễ nhất. | Thêm hai loại mốc đó cho người Sản xuất. | NÊN SỬA | PGlite: 30 |
| 10 | Thợ xưởng mới vào, chưa được giao việc | Danh sách Sản xuất trống, mở thẻ thì "Không có quyền xem". Đúng thiết kế (thợ chỉ thấy thẻ mình tham gia). | Màn trống phải nói rõ "Bạn chưa được giao lệnh nào, hỏi quản đốc", không để thợ tưởng lỗi. | GHI CHÚ (cần bấm để xem chữ màn trống) | PGlite: 40, 41 |
| 11 | Quản đốc giao việc cho thợ | Giao một việc là thợ tự thành người tham gia thẻ, thấy thẻ, nhận tin "Bạn có việc mới". Tốt. Nhưng thợ thấy luôn mô tả thẻ (lỗ 1). | Như lỗ 1. | GHI CHÚ | PGlite: 42–47 |
| 12 | Quản đốc tự tạo **đơn làm lại** (đơn phát sinh từ thẻ SX) | Tạo được. Sale **không được báo** gì. | Làm lại mà ảnh hưởng ngày lắp thì báo Sale. Nếu không ảnh hưởng thì giữ nội bộ (cần tranh luận). | GHI CHÚ | PGlite: 27, 70 |
| 13 | Kanban Sản xuất trên điện thoại | Kéo thả dùng HTML5 `draggable`: trên màn cảm ứng không kéo được. Thợ phải mở thẻ rồi bấm thanh tiến trình. | Trên điện thoại ẩn chữ "kéo thẻ", hiện nút "Chuyển sang …" ngay trên thẻ. | NÊN SỬA (mã, chưa bấm) | Mã: `Kanban.jsx` dòng 77 |
| 14 | Kế hoạch sản xuất trên điện thoại | Lưới 7 cột `min-w-[68rem]` cuộn ngang, kéo thả không chạy trên cảm ứng. Thợ dưới xưởng không xếp lịch được bằng điện thoại. | Điện thoại: dạng danh sách theo ngày, đổi ngày bằng ô chọn ngày. | GHI CHÚ (quản đốc thường dùng máy tính) | Mã: `KeHoachXuong.jsx` dòng 114 |
| 15 | Minh chứng việc trên điện thoại | Chữ hướng dẫn "bấm vào việc rồi dán ảnh (Ctrl+V)": thợ dùng điện thoại không có Ctrl+V. Ô tải tệp không có `capture` nên phải chọn thêm bước "Máy ảnh". | Trên điện thoại hiện nút "Chụp ảnh" (`accept="image/*" capture`). | NÊN SỬA | Mã: `KhoiViec.jsx` dòng 135–138 |
| 16 | Thẻ SX: ngày xưởng dự kiến xong và ngày lắp | Hai ngày nằm hai chỗ (khối Thông tin lệnh và dòng "Ngày lắp (theo deal)"). Ngày xong sau ngày lắp thì thẻ **không cảnh báo**; chỉ trang Kế hoạch SX viền đỏ. | Thẻ hiện cảnh báo đỏ ngay cạnh hai ngày. | NÊN SỬA | Mã: `ThongTinLenh.jsx` dòng 69–70, `KhoiSanXuat.jsx` dòng 321–323 |
| 17 | Mô tả thẻ SX là bản chụp lúc bàn giao | Sale sửa ghi chú deal sau đó, xưởng không thấy. | Kênh "ghi chú cho xưởng" sống, sửa là báo xưởng. | GHI CHÚ | Mã: `293` chép một lần khi tạo thẻ |
| 18 | Hai lệnh trùng ngày xong | Kế hoạch SX đếm `n/sức làm`, quá thì nền đỏ, **không chặn**. Đúng tinh thần "báo, không chặn". | Giữ. Tổng quan xưởng nên có ô "Ngày quá sức làm". | GHI CHÚ | Mã: `KeHoachXuong.jsx` dòng 120–125 |
| 19 | `ChiTietBanGhi.jsx` dài 802 dòng | Vượt luật một file màn ≤ 400 dòng. | Tách. | GHI CHÚ (không thuộc vai xưởng) | `wc -l` |

### Phần chạy đúng (PGlite, quản đốc ở công ty khác)

- Không mở được deal ("Không có quyền xem bản ghi này"), không đọc được hồ sơ khách (`doi_tac` = 0 dòng).
- Không xem được SĐT qua `xem_sdt_lenh_lap` (chỉ thẻ Lắp đặt), không xem được tiền dự án (`tien_du_an` chặn), `quyen.xem_tien = false`.
- Không mở được thẻ Lắp đặt; chỉ thấy tóm tắt (công ty, cột, ngày lấy hàng) qua Thông tin lệnh, `mo_duoc: false`.
- Không tự đổi được ngày lắp của deal; phải gửi đề nghị. Đề nghị đến đúng Sale, có lý do + bên gây trễ, Sale thấy trong danh sách chờ duyệt.
- Tiếp nhận lệnh, xếp ngày xong, yêu cầu vật tư, giao việc cho thợ, chuyển cột: đều chạy với quyền quản đốc.
- Thông báo cho xưởng: "Lệnh sản xuất mới… Bấm Tiếp nhận", "Ngày lắp … đổi: cũ → mới — lý do", "Deal gốc … Thua / huỷ — tạm dừng". Chữ dễ hiểu, số lượng vừa phải trong chuỗi thử (quản đốc 5 tin cho 3 thẻ).

## 2. Điểm muốn tranh luận với vai Sale và đội lắp

1. **Ghi chú cho xưởng** (lỗ 1, 17): Sale có chịu viết một ô riêng "Ghi chú cho xưởng" lúc bàn giao không, thay cho việc chép cả mô tả deal? Xưởng cần: kích thước, màu, vật liệu, lưu ý lắp. Không cần: tiền cọc, tính cách khách.
2. **Tên deal có SĐT không?** (lỗ 2): Sale thường đặt tên deal thế nào? Nếu có SĐT thì tên thẻ SX / thẻ lắp phải tự sinh.
3. **Ai được kéo ngày lắp sớm hơn ngày xưởng xong?** (lỗ 3): Xưởng muốn Sale phải hỏi (đề nghị, xưởng duyệt), giống chiều ngược lại. Sale sẽ nói "khách là trên hết". Cần chốt: chặn, hỏi, hay chỉ cảnh báo đỏ?
4. **Xưởng gia hạn thẻ qua ngày lắp** (lỗ 5): xưởng có được tự gia hạn không, hay mọi lần trễ qua ngày lắp phải thành đề nghị gửi Sale?
5. **Bên gây trễ mặc định** (lỗ 6): Sale và xưởng đều có lợi khi đổ cho "Khách". Ai kiểm số liệu bên gây trễ?
6. **Deal huỷ thì ai dừng mua vật tư?** (lỗ 7): Sale huỷ deal thì thu mua có tự dừng không, hay chờ xưởng hỏi lại?
7. **Đơn làm lại có báo Sale không?** (lỗ 12): làm lại do lỗi nội bộ thì có cần Sale biết không, nếu không ảnh hưởng ngày lắp?
8. **Với đội lắp:** ngày lấy hàng đang là "khoá" duy nhất chặn Sale kéo lắp sớm (lỗ 4). Đội lắp có muốn ngày lấy hàng tự lùi theo ngày xưởng xong không?
9. **Với đội lắp:** xưởng không thấy SĐT khách nhưng đội lắp thấy (có ghi nhật ký). Khi xưởng giao hàng tận nơi (không qua đội lắp) thì ai gọi khách?

10. **Với Sale:** quản đốc ở cùng công ty bán vẫn thấy trang Dự án trống (không có quyền xem deal). Sale có chịu để xưởng thấy "dự án có thẻ của mình" (không tiền, không SĐT) không?

## 3. Bấm thật trên giao diện (dev, 03/12/2026, tài khoản quản đốc "Thử Sản Xuất")

### 3.1 Lỗ cũ: xác nhận / bác bỏ

| Lỗ | Kết quả khi bấm | Bước lặp lại |
|---|---|---|
| 6 Bên gây trễ mặc định "Khách" | **Xác nhận.** Đổi hạn thẻ 10/12 → 15/12: hộp "Gia hạn" chọn sẵn "Khách", chữ gợi ý "Vd: khách chưa duyệt bản vẽ". | Mở thẻ SX → Thông tin → Sửa → đổi Hạn chót |
| 8 Trang Dự án trống | **Xác nhận, nặng hơn PGlite.** Quản đốc ở **cùng** công ty bán (Phúc Đạt) vẫn thấy 0 dự án, dù xưởng đang có lệnh từ deal #109. Trang vẫn hiện khối CRM "Chờ bàn giao", Kế toán "Chờ thu tiền" cho người không có quyền đó. | `/du-an` |
| 9 Trang Hạn thiếu ngày lắp / ngày xong | **Xác nhận.** Tab "Sắp tới 7 ngày" chỉ có 1 dòng "Hạn thẻ – quá 5 ngày". Ngày lắp 09/12 (còn 6 ngày) và ngày xưởng xong 07/12 của cùng thẻ không có. | `/du-an/han` |
| 13 Kanban trên điện thoại | **Xác nhận.** Thanh "Chuyển giai đoạn / Bình luận" trên thẻ Kanban có `opacity: 0` và chỉ hiện khi rê chuột; trên cảm ứng không thấy. Thẻ đầu tiên nằm dưới khoảng 1.000 px (khối số liệu chiếm hết màn đầu). | Kanban SX, khung 375×812 |
| 15 Minh chứng "Ctrl+V" | **Xác nhận** chữ "hoặc bấm vào việc này rồi dán ảnh (Ctrl+V)" ngay cả ở khung điện thoại. | Mở chi tiết một việc |
| 16 Ngày xong và ngày lắp không cảnh báo | **Bác bỏ một nửa.** Đầu thẻ có dải 4 ô "Hạn cột · Xưởng xong · Lấy hàng · Lắp đặt" đặt cạnh nhau, dễ so. Vẫn chưa có cảnh báo đỏ khi xưởng xong sau ngày lắp (chưa dựng được ca này trên dev). | Mở thẻ SX bất kỳ |
| 12 Đơn làm lại không báo Sale | **Xác nhận thêm:** hộp "Tạo đơn phát sinh" chỉ có Tên + "Ghi chú cho xưởng" (gợi ý "Thêm kệ gia vị, khách đổi màu cánh"). Không chọn được "làm lại do lỗi nội bộ", không có bên gây lỗi. | Thẻ SX → Thao tác → Đơn phát sinh |
| 1, 2, 3, 4, 5, 7 | **Chưa bấm được** (cần deal do Sale bàn giao). Giữ kết luận PGlite. | — |

### 3.2 Lỗ mới

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng (bấm) |
|---|---|---|---|---|---|
| 20 | Thẻ SX trên điện thoại / máy tính bảng (< 1024 px) | Nút **"Tiếp nhận"**, "Xin dời ngày lắp", "Yêu cầu vật tư", ngày xưởng xong nằm trong tab **Thông tin** (bị ẩn `max-lg:hidden`); thẻ mở ở tab Công việc. Thông báo bảo "Bấm Tiếp nhận" mà màn đầu không có nút. | Dải "Chưa tiếp nhận · [Tiếp nhận]" đặt trên đầu thẻ, ngoài tab. | **NÊN SỬA** | Thẻ ZZTEST ở khung 375×812: nút Tiếp nhận có kích thước 0×0 |
| 21 | Checklist trong việc | Thêm một mục bằng Enter xong, con trỏ rời ô nhập (về `BODY`). Gõ tiếp mục thứ hai: **mất chữ, không báo**. | Giữ con trỏ ở ô "Thêm mục…" sau khi lưu. | **NÊN SỬA** | Thẻ #2: gõ "Cắt theo bản vẽ" ↵ "Dán cạnh" ↵ → chỉ có mục 1 |
| 22 | Bấm nhanh hai mục checklist | Tích mục 1, đợi, tích mục 2: mục 2 không lưu (vị trí nhảy sau lần tải lại). Phải bấm lại. | Ô tích không dịch chỗ khi đang lưu; khoá ô khác trong lúc lưu. | NÊN SỬA | Thẻ #2: sau 2 lần tích còn "1/2" |
| 23 | Chuyển cột | Bấm một lần là nhảy cóc từ "Bóc tách" sang "Kiểm tra chất lượng" (bỏ qua "Gia công"), không hỏi, dù vật tư còn "Chờ mua". | Nhảy quá một cột thì hỏi lại; vật tư chưa về thì cảnh báo khi vào "Gia công". | **NÊN SỬA** | Thẻ #2: bấm bước 4 trên thanh Tiến trình |
| 24 | Việc tạo tay | Không có ô "Chặn chuyển cột" hay "Cần minh chứng" cho việc tạo trên thẻ; chỉ việc mẫu ở Cài đặt mới đặt được. Quản đốc không tự đặt được "phải xong việc này mới qua cột". | Thêm hai ô này vào chi tiết việc (người có quyền sửa thẻ). | GHI CHÚ | Chi tiết việc "Cắt ván thùng"; mã `TabViecMau.jsx` dòng 238 |
| 25 | Đơn phát sinh / làm lại | Đơn mới **không mang hạn** của thẻ gốc (thẻ gốc 15/12, đơn mới "Chưa có"). Đơn do chính quản đốc tạo vẫn hiện "Chờ tiếp nhận" và được đếm vào ô "Chờ tiếp nhận – lệnh từ deal" của Tổng quan. | Đơn làm lại mang hạn thẻ gốc; người tạo cùng xưởng thì tự tiếp nhận. | NÊN SỬA | Thẻ #3; Tổng quan "Chờ tiếp nhận 2" |
| 26 | Thời gian lưu | Mỗi lần lưu 4–8 giây (tạo thẻ ~8 s, thêm việc ~8 s, tích ~5 s). Báo xong 1 việc có 2 mục = **5 lần bấm, ~25 giây** (mở thẻ, mở việc, 2 mục, việc). Trong phiên, tab ghi nhận hơn 3.600 lượt gọi API (nhiều lần lặp `GET /api/ban-ghi`). | Kiểm lại trên máy chủ thật; xem có gọi lặp thừa không. | GHI CHÚ (dev, chưa đo kỹ) | Bộ đọc mạng của trình duyệt |
| 27 | Ô tích việc trên điện thoại | Ô tích 16×16 px, không bọc nhãn (bấm vào chữ không tích). Nút chat nổi góc phải che nút cuối dòng việc. | Vùng bấm ≥ 44 px; nút chat không che nội dung thẻ. | NÊN SỬA | Thẻ #3 khung 375×812 |
| 28 | Thanh điều hướng dưới (điện thoại) | Ở trang Kanban SX: Trang chủ · Nhân sự · Thêm · Thu mua · Hệ thống (không có Sản xuất). Ở trang thẻ: Trang chủ · Sản xuất · Thêm. Không cố định. | Người xưởng: luôn có Sản xuất, Kế hoạch SX, Việc của tôi. | NÊN SỬA | So hai ảnh khung 375×812 |
| 29 | Tổng quan Sản xuất | Ba khối cùng đếm quá hạn ("Trễ hạn", "Quá hạn xử lý", "Cần xử lý ngay"); khối "Nguồn" (kênh khách) không có nghĩa với xưởng. Ô "Chờ tiếp nhận" không bấm được để lọc. | Gọn lại: một khối quá hạn; bỏ "Nguồn"; ô số bấm được. | GHI CHÚ | `/modules/san_xuat?view=overview` |
| 30 | Hạn mâu thuẫn trên một thẻ | Thẻ ZZTEST: dải đầu thẻ "Hạn cột: Chưa có (hạn cũ 28/11)", Thông tin "28/11/2026 · hạn cũ", Tổng quan "Trễ hạn, quá 5 ngày". Thợ không biết có đang trễ không. | Một cách gọi duy nhất. | GHI CHÚ | Thẻ ZZTEST (chỉ xem, không sửa) |
| 31 | Chuông của quản đốc | "Chưa có thông báo", dù xưởng có thẻ chờ tiếp nhận 5 ngày và quá hạn (phụ trách là người khác). Quản đốc không được nhắc về thẻ của xưởng mình. | Leo thang / tóm tắt ngày cho quản đốc. Cần kiểm bộ chạy nền có chạy trên dev không. | NÊN SỬA (chưa chắc) | Chuông, cả phiên |
| 32 | Chữ không hợp vai | Ô tìm đầu trang "Tìm lead / deal theo tên, SĐT"; ô tìm Kanban "tên khách, SĐT, lead / deal"; trang CRM báo "chưa được cấp quyền xem module CRM" (chữ "module"); nút "Bộ nhiệm vụ" trên thẻ SX ghi "Bộ nhiệm vụ Lead / Deal"; thẻ SX không có deal vẫn ghi "Ngày lắp (theo deal)", "Phụ kiện & đá từ báo giá"; Kế hoạch SX bảo "đổi ở Kế hoạch SX & VC/LĐ trên deal" (quản đốc không mở được deal). | Chữ theo vai; ẩn mục không dùng được. | GHI CHÚ | Các màn nêu |
| 33 | Chọn người phụ trách / người làm | Danh sách liệt kê mọi nhân viên công ty (Sale, kế toán, nhân sự, lắp đặt…), không lọc người xưởng. | Ưu tiên thành viên Sản xuất, nhóm theo vai. | GHI CHÚ | Hộp "Tạo mới · Sản xuất" |
| 34 | Menu "Thao tác" của thẻ | Là vòng tròn SVG (`<g role=menuitem>`), mục có `opacity: 0` lúc đầu; bấm bằng công cụ khó, cần kiểm bàn phím và đầu đọc màn hình. | Menu danh sách thường, hoặc kiểm truy cập. | GHI CHÚ | Thẻ #2 |
| 35 | Kế hoạch SX ở 800 px | Chỉ thấy 3 ngày, phải cuộn ngang lưới 14 ngày. | Như lỗ 14. | GHI CHÚ | `/modules/san_xuat/ke-hoach` |

### 3.3 Chạy tốt (bấm)

- Tổng quan xưởng: 6 ô (Chờ tiếp nhận, Trễ hạn, Sắp tới hạn, Đúng tiến độ, Chờ vật tư, Xong tháng này) và danh sách thẻ trễ dễ đọc. "Chờ vật tư" tăng ngay sau khi gửi yêu cầu.
- Đầu thẻ SX có thanh Tiến trình và dải 4 mốc, đọc nhanh. Hạng mục hiện **không có giá**. "Lịch công đoạn – quy định 7 ngày" rõ.
- Yêu cầu vật tư ngay trên thẻ, trạng thái "Chờ mua" hiện liền.
- Gia hạn bắt lý do + bên gây trễ, lưu được.
- Trên điện thoại, thẻ SX vừa khung 375 px (không cuộn ngang), báo xong việc được.


### 3.4 Lỗ được xác nhận khi có lệnh thật từ deal của Sale (thẻ SX #4, deal #279, cùng công ty Phúc Đạt)

| Lỗ | Kết quả |
|---|---|
| 1 Ghi chú tiền lộ sang xưởng | **Xác nhận trên màn.** Mô tả thẻ SX #4: "Khách đã cọc 30 triệu tiền mặt, còn nợ 50 triệu. Tủ bếp chữ L." Quản đốc (không có quyền xem tiền) đọc được. |
| 2 SĐT trong tiêu đề | **Xác nhận.** Kanban xưởng hiện "[THỬ-XUONG] Khách A - 0900000201". Cùng công ty nên thẻ còn gắn hồ sơ khách (dòng tên khách dưới tiêu đề). Hộp "Đặt xưởng khác" **điền sẵn tên thẻ mới có SĐT**, nên SĐT đi sang công ty xưởng khác nếu không ai sửa. |
| 5 Gia hạn qua ngày lắp | **Xác nhận.** Gia hạn thẻ #4 tới 16/12, ngày lắp 14/12: không cảnh báo, lưu được. |
| 36 (mới) Người phụ trách thẻ SX là Sale | Thẻ SX #4 tạo ra có phụ trách "Thử Sale" (công ty chưa đặt người mặc định cho cột đầu Sản xuất). Hệ quả: chuông của quản đốc **không có tin "Lệnh sản xuất mới"**; xưởng chỉ biết khi tự mở Kanban. Tiếp nhận xong, phụ trách vẫn là Sale. **NÊN SỬA (cao):** bàn giao phải bắt chọn người nhận ở xưởng, hoặc báo quản đốc khi xưởng chưa có người mặc định. |

## 4. Sai lầm và tranh cãi (cố tình làm sai, chỉ trên thẻ `[THỬ-…]`)

Mỗi ca: làm gì sai · có chặn / cảnh báo không · sửa được không, bằng đường nào · ai được báo · nhật ký ghi gì · sau khi sửa còn dấu vết không.

### Ca 1. Làm sai kích thước → phát sinh lỗi nội bộ, đơn làm lại; cãi "do Sale đo sai"

- **Làm:** thẻ #2 → tab Phát sinh → "Ghi phát sinh": loại "Sự cố xưởng", không phí, ghi chú "Cắt sai kích thước cánh. Xưởng cho rằng số đo Sale gửi sai.", ảnh hưởng hạn +3 ngày. Đơn làm lại #3 tạo trước đó qua Thao tác → Đơn phát sinh.
- **Chặn / cảnh báo:** không. Lựa chọn "Có phí" và "Giảm tiền" hiện ra nhưng bị khoá, kèm chữ "cần quyền Xem giá trị tiền và Chốt / thắng" (đúng, nhưng người xưởng không cần thấy hai lựa chọn này).
- **Lỗi nặng (CHẶN):** lưu xong, hộp "Gia hạn theo phát sinh" tự ghi **"Sự cố xưởng · bên gây trễ: Khách"**, không có chỗ đổi. Nhật ký thẻ: "Gia hạn (khách): Phát sinh: Sự cố xưởng…". Trang Hạn → Lịch sử gia hạn đếm **Khách: 1 lần, 3 ngày bị dời**. Lỗi của xưởng bị tính cho khách. Nguyên nhân trong mã: `frontend/src/components/module/khoi/HopGiaHanPhatSinh.jsx` dòng 27 luôn gửi `ben_tre: 'khach'` (vai kế toán kiểm cùng kết quả). Vai kế toán đồng ý: phát sinh trên thẻ SX ghi chi phí nội bộ, không sinh hoá đơn bán, kèm ô "bên gây ra / bên chịu"; tách số xưởng đòi bên bán (bên bán thấy) với chi phí nội bộ chi tiết (chỉ xưởng thấy).
- **Gia hạn trùng:** bấm lại "Gia hạn theo phát sinh" trên cùng phát sinh thì hệ thống mời cộng thêm +3 ngày nữa (18/12 → 21/12). Không có chốt "đã gia hạn theo phát sinh này". NÊN SỬA.
- **Sửa được không:**
  - Xoá phát sinh: được (hỏi "không khôi phục được"). Nhưng **hạn giữ nguyên 18/12**, dòng nhật ký "Gia hạn (khách)" vẫn còn, trỏ tới phát sinh đã mất; **việc xoá không ghi vào Lịch sử thẻ**.
  - Kéo sớm hạn về 15/12 (chỉ hỏi lý do): được, nhật ký thêm dòng "Kéo sớm hạn: Sửa nhầm…", bên gây trễ "—". Trang Hạn vẫn đếm "Khách 1 lần, 3 ngày"; lần kéo sớm không trừ lại.
  - Không có đường nào đổi bên gây trễ của một lần gia hạn đã ghi.
- **Ai được báo:** không ai (thẻ #2 do quản đốc phụ trách, không có deal). Sale không biết xưởng đổ lỗi cho mình.
- **Còn dấu vết sai:** có, vĩnh viễn, và sai bên.
- **Tranh cãi "do Sale đo sai":** form "Ghi phát sinh" không có ô "bên gây lỗi". **Đính chính (vòng 3, ca 4):** khối "Phân công phát sinh" CÓ nguồn "Lỗi NV" kèm **"khối gây lỗi"** (CRM / Xưởng / Lắp đặt), hiện "Lỗi NV · CRM". Nhưng nhãn này không gắn tiền, không báo bên bị ghi, không có chỗ phản bác, không vào số liệu tiền nào (xem `ca/ca-4.md`). Thực tế vẫn là **ai ghi trước thì "thắng"**.
- **Đơn làm lại #3:** không mang hạn thẻ gốc, không có loại "làm lại", không có bên gây lỗi; được đếm vào "Chờ tiếp nhận – lệnh từ deal".

### Ca 2. Tự gia hạn thẻ qua ngày lắp; xin dời ngày lắp để Sale từ chối

- **Làm:** thẻ #4 (lệnh từ deal, lắp 14/12): gia hạn 05/12 → 16/12, bên "Nội bộ". Sau đó "Xin dời ngày lắp" 14/12 → 17/12, bên "Nội bộ", lý do "làm sai kích thước cánh".
- **Chặn / cảnh báo:** gia hạn qua ngày lắp **không cảnh báo**. Hộp "Xin dời ngày lắp" chọn sẵn "Khách" (như hộp Gia hạn), tiêu đề hộp hiện "14/12/2026 → 14/12/2026" trước khi chọn ngày.
- **Sau khi gửi:** thẻ đổi nút thành "Đã gửi đề nghị". Nhật ký thẻ ghi lần gia hạn (có bên).
- **Hiển thị lạ:** sau gia hạn, thẻ ghi "Hạn chót 16/12/2026 · **hạn cũ**" và dải đầu thẻ "Hạn cột: Chưa có, hạn cũ 16/12", trong khi hạn còn 13 ngày.
- **Kết quả:** vai Sale **đồng ý** (họ duyệt trước khi nhận tin nhờ từ chối), nên ca "Sale từ chối" chưa thử được. Sau duyệt: ngày lắp 17/12 cả deal và thẻ SX, ngày hoàn thiện tự lùi 15/12, hạn cột giữ 16/12.
- **Xưởng được báo:** đúng một tin trong chuông: "Đề nghị dời ngày lắp [CRM — Kinh doanh #279] … 14/12 → 17/12: đã duyệt bởi Thử Sale". Tin ghi **số deal** (#279) mà xưởng không mở được, không ghi thẻ SX #4 xưởng đang làm. GHI CHÚ.
- **Tranh cãi còn lại:** xưởng tự gia hạn thẻ tới 16/12 (qua ngày lắp cũ 14/12) **trước** khi xin dời. Nếu Sale từ chối, thẻ vẫn mang hạn 16/12 > ngày lắp, không ai bị nhắc. Lần gia hạn của xưởng không gửi gì cho Sale.
- **Phía Sale (vai Sale kể):** thấy đề nghị ở chuông chung, 3 lần bấm để duyệt. Chuông Dự án có tin gấp nhưng không có nút duyệt; hộp duyệt đẩy tiêu đề và lý do khỏi màn; duyệt xong tin vẫn "chưa đọc · Gấp".
- **Sale kéo ngày lắp SỚM hơn sau khi xưởng đã nhận lệnh (lỗ 3 trên dev, CHẶN):** Sale kéo #279 từ 17/12 về **10/12**. Màn xem trước của Sale không cảnh báo, chỉ ghi "Hoàn thiện 15/12 → 08/12" (máy tự ép xưởng xong sớm 7 ngày). **Quản đốc không nhận tin nào**, vì tin đi về phụ trách thẻ SX là Sale (lỗ 36). Thẻ #4 phía xưởng: xưởng xong 08/12, ngày lắp 10/12, hạn thẻ 16/12 (sau ngày lắp), không có cảnh báo nào.

### Ca 2b. Deal bị huỷ giữa chừng (deal #280, thẻ SX #5)

- **Làm:** quản đốc tiếp nhận #5 và gửi yêu cầu vật tư "[THỬ-XUONG] Kính cường lực 8 ly" × 4. Sale đặt B cùng ngày lắp 10/12 với A, rồi muốn huỷ.
- **Sale không huỷ được đúng cách:** deal đã thắng không còn "Thua / huỷ" trong menu, chỉ có "Xoá thẻ". Sale xoá deal; Sale không khôi phục được (Thùng rác chỉ quản trị). (Vai Sale kể.)
- **Xưởng thấy gì:**
  - Chuông quản đốc: **không có tin**. Tin "Deal gốc … đã bị xoá — tạm dừng lệnh" đi về phụ trách thẻ SX = Sale.
  - Kanban: thẻ #5 **không có dấu "dừng"**, chỉ "Chờ vật tư 1", vẫn nằm cột "Tiếp nhận lệnh".
  - Mở thẻ: có dải đỏ "Deal gốc đã bị xoá · tạm dừng, hỏi Sale trước khi làm tiếp". Nhưng nút "Yêu cầu vật tư" và "Xin dời ngày lắp" (cho deal đã xoá) **vẫn bấm được**; yêu cầu kính × 4 **vẫn "Chờ mua"**, thu mua không được báo.
- **Sửa được không:** xưởng chỉ có "Huỷ lệnh" (tự kết thúc thẻ) hoặc chờ Sale. Sale không khôi phục được deal.
- **Mức:** NÊN SỬA (cao). Deal huỷ phải dừng thẻ trên Kanban, báo quản đốc, khoá yêu cầu vật tư mới, báo thu mua các yêu cầu chưa mua.

### Chỗ ghi phía xưởng trong tranh cãi

- Sale ghi phía mình vào "Sổ quyết định – rủi ro" của deal; **xưởng không xem được sổ này**.
- Xưởng chỉ có **bình luận trên thẻ SX** (đã ghi trên #4 lúc 10:08). **Sale không nhận tin nào về bình luận này**, dù Sale đang là người phụ trách thẻ SX #4 (vai Sale kiểm: chuông dự án #279 chỉ có 3 tin cũ). Khác công ty thì Sale còn không mở được thẻ SX. Hai bên mỗi người ghi một nơi, không ai đọc của ai.
- Bên gây trễ chỉ có khách / nội bộ / bên thứ ba: "nội bộ" gộp cả Sale lẫn xưởng.
- Đề xuất (xưởng, kế toán, đội lắp, Sale cùng ý): ô "bên gây ra / bên chịu" trên phát sinh, gồm khách / xưởng / đội lắp / Sale; bên bị ghi được báo và trả lời ngay trên phát sinh đó.

### Ca 3. Tích xong nhầm rồi bỏ tích; việc chặn chuyển cột; chuyển nhầm cột rồi lùi lại

- **Bỏ tích việc đã xong:** thẻ #2 đang ở "Kiểm tra chất lượng", bỏ tích việc "Cắt ván thùng" của cột "Tiếp nhận lệnh": được ngay, không hỏi, thẻ vẫn ở cột sau. Việc của cột đã qua bị **thu gọn**, phải mở nhóm mới thấy.
- **Nhật ký:** tích xong / bỏ tích việc, tích checklist **không ghi vào Lịch sử thẻ**. Chỉ dòng việc có "Xong 03/12/2026 · người". Bỏ tích thì mất luôn dòng đó. Không truy được ai đã báo xong rồi bỏ.
- **Việc chặn chuyển cột:** không thử được, vì việc tạo tay không đặt được cờ chặn (lỗ 24). Chỉ việc mẫu ở Cài đặt có cờ này.
- **Chuyển nhầm cột:** tiến (kể cả nhảy cóc 2 cột) không hỏi; lùi về "Gia công" thì hỏi "Đưa thẻ lùi giai đoạn?" nhưng **không hỏi lý do**. Lịch sử ghi "Chuyển Kiểm tra chất lượng → Gia công". Dấu vết lần nhảy cóc vẫn còn ("Bóc tách → Kiểm tra chất lượng"): tốt cho truy vết.
- **Ai được báo:** không ai (thẻ không có deal).

### Ca 4. Bàn giao Lắp đặt nhầm đơn vị

- **Không làm được:** thẻ #4 → Phát sinh → Hành trình → "Bàn giao Lắp đặt": hộp báo "Chưa có công ty nào trong hệ sinh thái dùng module Lắp đặt – Vận chuyển — bật ở trang Công ty / Khối trước"; danh sách đơn vị trống (`co_ldvc: false`). Quản đốc không có cách nào bàn giao, và chữ báo lỗi bảo họ làm việc của quản trị.
- Theo mã (`doi_don_vi_lap`, test 402): đổi đơn vị lắp là quyền của **Sale**, chỉ khi đội lắp chưa tiếp nhận; xưởng không đổi được.
- **Vai đội lắp xác nhận:** cả hệ sinh thái Phúc Đạt trên dev chưa công ty nào bật Lắp đặt – Vận chuyển; tài khoản "Thử Lắp Đặt" cũng không thấy phần này. Trống là đúng dữ liệu, nhưng chữ báo lỗi vẫn sai người đọc (quản đốc không bật được).
- **Thống nhất qua tranh luận (đề xuất, chưa ai duyệt):**
  - Ranh giới trách nhiệm hàng là **một "Biên bản giao nhận" chung lúc bốc xe** (đội lắp không chịu hai cổng riêng vì xe đứng chờ): xưởng tick đủ hạng mục + ảnh, đội lắp đối chiếu và ký nhận trên cùng màn. Chưa ký thì thẻ Lắp đặt không sang cột vận chuyển. Ký rồi thì thiếu hàng ở công trình là đội chịu, trừ kiện đóng kín ghi "kiện nguyên".
  - Hạn ghi thiếu / trầy: 2 giờ sau giờ lấy hàng, hệ thống nhắc đội 30 phút trước hạn; quá hạn không ghi thì coi như đủ (trừ "kiện nguyên"). Thiếu / trầy tự báo quản đốc + phụ trách thẻ SX kèm ảnh; xưởng xác nhận rồi mới bấm "Tạo đơn làm lại". Rơi / vỡ do đội thì đội chịu.
  - Bàn giao nhầm: xưởng tự sửa khi đơn vị **chưa tiếp nhận**, có lý do, báo Sale + cả hai đơn vị; đã tiếp nhận thì đơn vị bấm "Trả lệnh". Đổi đơn vị thì kết thúc thẻ cũ, lập thẻ mới (đội lắp + kế toán đã đồng ý). **Điểm "xưởng tự sửa" đi ngược "Sale điều khiển mọi tiến trình từ deal": cần hỏi vai Sale.**
  - Sự cố "thiếu / sai hàng" trên thẻ Lắp đặt hiện **không báo xưởng, không nối sang thẻ SX** (PGlite của vai đội lắp).
  - Lắp sai do hàng: cần ô "bên chịu" gồm **khách / xưởng / đội lắp / Sale (đo sai)**, bên bị ghi phải được báo và có quyền phản bác. Phí không tự cộng công nợ khách khi bên chịu khác "khách".
  - Đổi ngày lấy hàng nhầm rồi đổi lại: xưởng nhận 2 tin liền, không lý do. Xưởng muốn bắt lý do, gộp các lần đổi trong vài phút, và trong 1 ngày trước ngày lấy hàng thì phải gửi đề nghị cho xưởng duyệt.

### Ca 5. Hai lệnh cùng ngày, xưởng không kịp: xin đổi xưởng?

- **Ngày xong tự rơi Chủ nhật:** lệnh B (lắp 15/12) được tự xếp ngày hoàn thiện **CN 13/12** (= lắp − 2), không né ngày nghỉ. Phía Sale (vai Sale kể): hộp Kế hoạch SX vẽ ô "Hoàn thiện 13/12" trên lịch, cột CN tô đỏ nhạt, nhưng không có chữ cảnh báo và nút Bàn giao vẫn bấm được. Sale và xưởng đồng ý: lịch lùi phải bỏ qua ngày nghỉ. NÊN SỬA.
- **Hai lệnh cùng ngày:** xếp thẻ #2 vào CN 13/12 cạnh lệnh B (cùng thao tác kéo thả của trang): ô ngày hiện "2", **không cảnh báo**, vì công ty chưa đặt "sức làm". Có đặt thì chỉ tô đỏ, không chặn (lỗ 18). Không đặt "sức làm" trên dev để khỏi đổi cấu hình công ty.
- Trên Kế hoạch, thẻ #2 (tự tạo, không có lệnh nguồn) vẫn mang nhãn "Chờ tiếp nhận". GHI CHÚ.
- **Không có nút "xin Sale đổi xưởng".** Xưởng chỉ có:
  - "Đặt xưởng khác": tự tách một phần đơn sang xưởng khác (danh sách: hai công ty xưởng khác trên dev). Tên thẻ mới **điền sẵn kèm SĐT khách**. Không hỏi Sale. (Không bấm gửi, để tránh tạo thẻ ở công ty khác.)
  - "Chuyển công ty": chuyển cả thẻ, có lý do, không qua Sale.
- Tranh cãi: theo luật "Sale điều khiển mọi tiến trình khách từ deal", xưởng tự chuyển việc sang xưởng khác mà Sale không duyệt là ngược luật. Cần đề nghị đổi xưởng có duyệt, như đề nghị dời ngày lắp.
- **Tranh luận với vai kế toán** (họ thử bằng PGlite: phát sinh có phí 5 tr ở Xưởng 1, Sale đổi sang Xưởng 2 → hoá đơn vẫn đứng tên Xưởng 1, quản đốc Xưởng 1 mất quyền mở thẻ). Ý xưởng:
  - Xưởng 1 có đòi nếu đã làm / đã mua vật tư, nhưng hiện mất chỗ để đòi. Muốn: đổi xưởng thì **kết thúc** thẻ cũ (lý do "Sale đổi xưởng"), Xưởng 1 vẫn xem được, chi phí đã phát sinh thành "chi phí dở dang" để đối soát. Đã có phát sinh có phí thì chặn đổi, hoặc bắt Sale xác nhận ai chịu.
  - Xưởng không muốn tự ghi tiền bán; muốn ô "chi phí xưởng ước tính", bên bán quyết có tính khách không. Ẩn hẳn "Có phí / Giảm tiền" khỏi form của quản đốc.
  - Ai chịu tuỳ bên gây ra (khách đổi ý, Sale đo sai, xưởng làm sai), nên cần ô "bên gây ra / bên chịu" trên phát sinh.

### Tóm tắt khả năng sửa sai

| Sai | Chặn? | Sửa được? | Dấu vết sau khi sửa |
|---|---|---|---|
| Sự cố xưởng tính cho khách | Không | Không đổi được bên | Còn, sai bên, vào số liệu |
| Gia hạn theo phát sinh hai lần | Không | Kéo sớm tay | Còn hai dòng |
| Xoá phát sinh | Hỏi xác nhận | — | Hạn không quay lại; không ghi việc xoá |
| Bỏ tích việc đã xong | Không | Tích lại | Không có trong Lịch sử |
| Nhảy cóc cột | Không | Lùi (hỏi, không lý do) | Có trong Lịch sử |
| Gia hạn qua ngày lắp | Không | Kéo sớm | Có, Sale không được báo |
| Bàn giao Lắp đặt | Không bàn giao được | — | — |
| Sale kéo ngày lắp sớm hơn ngày xưởng xong | Không | Xưởng chỉ xin dời lại | Xưởng không được báo |
| Deal huỷ (Sale buộc phải xoá) | Không | Không khôi phục được (trừ quản trị) | Thẻ SX mồ côi, vật tư vẫn chờ mua |

## 5. Dữ liệu thử trên dev (để dọn)

Công ty Nhôm Kính Phúc Đạt, module Sản xuất:

| Thẻ | Mã thẻ | Ai tạo | Trạng thái để lại |
|---|---|---|---|
| #2 `[THỬ-XUONG] Tủ bếp nội bộ A` | `137f4877-dba1-4215-a05e-002e57561164` | quản đốc (vai xưởng) | Cột "Gia công", hạn 15/12. Nhật ký có 3 lần đổi hạn (một lần ghi sai "khách"). Việc "Cắt ván thùng" đã bỏ tích. **Yêu cầu vật tư `[THỬ-XUONG] Ván MDF` × 3 "Chờ mua"** (người mua hàng đã được báo). Phát sinh "Sự cố xưởng" đã xoá. |
| #3 `[THỬ-XUONG] Làm lại cánh tủ hỏng` | `df3028a0-eb0a-4987-91a9-ed8f57683bfd` | quản đốc | Đơn phát sinh của #2, chưa tiếp nhận, việc "Cắt lại cánh" xong |
| #4 `[THỬ-XUONG] Khách A - 0900000201` | `360cac52-09e2-4571-90e5-52b5c7be8de5` | vai Sale (deal #279) | Quản đốc đã tiếp nhận, gia hạn tới 16/12 (nội bộ); đề nghị dời 14/12 → 17/12 đã duyệt; Sale kéo lắp về 10/12. Có 1 bình luận tranh cãi của xưởng |
| #5 `[THỬ-XUONG] Khách B - 0900000202` | `b5bd277d-4515-42cd-9e64-8812415d0a82` | vai Sale (deal #280, **deal đã bị xoá**) | Quản đốc đã tiếp nhận; **yêu cầu vật tư `[THỬ-XUONG] Kính cường lực 8 ly` × 4 "Chờ mua"** |

Thẻ #2 còn được xếp ngày xong CN 13/12 (thử hai lệnh cùng ngày).
Deal #279, #280 và khách "[THỬ-XUONG] Khách A / B" do vai Sale tạo: Sale dọn.
Không đụng thẻ "ZZTEST chứng từ bán hàng" (chỉ mở xem). Không tạo thẻ ở công ty khác. Không gửi tin cho khách.
Dữ liệu PGlite nằm trong bộ nhớ và đã ROLLBACK.

## 6. Còn lại

- Ca "Sale từ chối đề nghị dời ngày lắp" chưa thử được (Sale duyệt trước). Deal #280 đã bị xoá: chỉ quản trị khôi phục được từ Thùng rác.
- Bàn giao Lắp đặt / cổng giao hàng: cần quản trị bật Lắp đặt – Vận chuyển cho một công ty trong hệ sinh thái.
- Chưa thử: cổng giao hàng, cột "Bàn giao Lắp đặt" (bị chặn bởi ca 4), thẻ ở **công ty khác** (cả hai thẻ từ deal đều cùng công ty Phúc Đạt), tài khoản vai "Thợ xưởng".
