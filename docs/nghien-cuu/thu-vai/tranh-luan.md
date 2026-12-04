# Tranh luận bốn vai: Sale, xưởng, đội lắp, kế toán

Ngày 03/12/2026 · nhánh `viec/pkmax-bit`, commit `8972969`. Phiên chỉ đọc và viết: không sửa mã, không migration, không chạm CSDL, không commit.
Nguồn: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md` cùng thư mục.
**Mục 1–6 là vòng 1 (ba vai, chỉ đọc mã). Mục 7 là vòng 2: thêm vai kế toán, kết quả bấm thật trên dev, các thoả thuận giữa vai. Lệch nhau thì mục 7 thắng.**
Báo cáo cho người dùng: `bao-cao-tong-hop.md`.

> **Vòng 1 (mục 1–6): chưa bấm thật**, "XÁC NHẬN" = đọc lại mã khớp.
> **Vòng 2 (mục 7):** các phiên vai đã bấm thật trên dev bằng tài khoản thử. Mỗi dòng ghi rõ xác nhận bằng bấm thật, bằng API của giao diện, bằng PGlite hay chỉ bằng mã.

## 0. Cách kiểm lại

- Đọc lại từng chỗ trong mã (tên file, dòng ghi ở bảng). **Không chạy lại PGlite**: các dòng "PGlite" lấy từ báo cáo gốc.
- Nhãn:
  - **XÁC NHẬN**: mã khớp với báo cáo.
  - **XÁC NHẬN (mã + PGlite báo cáo)**: mã khớp, và báo cáo có chạy PGlite cho đúng tình huống đó.
  - **KHÔNG CHẮC**: chưa đọc lại mã hoặc phụ thuộc cách hiển thị, cần bấm. Không có lỗ nào bị đánh **SAI**.
- Mức: **CHẶN** (lộ tiền / dữ liệu khách, hỏng dữ liệu, vòng quyền) · **NÊN SỬA** · **GHI CHÚ**.
- Mức đã chỉnh so với báo cáo gốc: S1 và S2 từ CHẶN xuống NÊN SỬA (không lộ tiền, không hỏng dữ liệu; S1 còn đụng quyền xem nên phải trình). L2 giữ CHẶN.

## 1. Bảng gộp (đã bỏ trùng)

Cột "Sửa" ghi: **GD** = chỉ giao diện · **MG** = cần migration · **MG+GD** = cả hai. Cột "Anh" ghi **TRÌNH** khi đổi ai thấy gì / ai làm gì giữa công ty.

### CHẶN

| ID gộp | Vai gốc | Lỗ hổng | Kiểm lại | Sửa nhỏ nhất | Sửa | Anh |
|---|---|---|---|---|---|---|
| **C1** | L1 | Kéo thẻ Lắp đặt **nhảy qua** cột có cổng giao hàng: cổng chỉ kiểm khi **đích** là cột có cổng, nên nhảy thẳng sang cột cuối thì đợt cọc chưa thu vẫn qua, thẻ kết thúc, Sale không biết. | XÁC NHẬN (mã + PGlite báo cáo): `database/269_gop_ham_048.sql`, hàm `chuyen_buoc`, khối "262: cổng giao hàng" dùng `d.cong_giao_hang` với `d` = cột đích. | Trong `chuyen_buoc`: nếu trong khoảng (cột hiện tại, cột đích] có cột nào `cong_giao_hang` thì kiểm `thieu_thanh_toan`. | MG | Không. Siết đúng ý luật cổng đã duyệt. **Lưu ý:** `chuyen_buoc` thuộc 5 hàm của CLAUDE.md 2.3, phải gộp thân, đòi số pass/fail chung PR #22. |
| **C2** | L2 | Điều phối công ty lắp (có thể khác công ty bán) **ghi đè cổng thu tiền** của deal, chỉ cần lý do ≥ 10 ký tự. Sale và người giữ tiền **không được báo**. | XÁC NHẬN: `275_quyen_erp.sql`, hàm `ghi_de_cong_giao`: kiểm quyền `ghi_de_cong`, kiểm độ dài lý do, gọi `chuyen_buoc`, **không có `gui_thong_bao`**. | Thêm một dòng báo tin gấp cho Sale phụ trách deal gốc (nội dung: tên thẻ + lý do, không số tiền). | MG | Báo thêm: không. **Ai giữ quyền ghi đè** (bên lắp hay bên bán) là việc đổi quyền giữa công ty: **TRÌNH** (xem D6). |
| **C3** | X1, X11, X17 | Thẻ Sản xuất ở xưởng công ty khác **chép nguyên mô tả deal**, gồm ghi chú nội bộ và tiền cọc. Quản đốc và thợ đều thấy dù vai không có quyền xem tiền. | XÁC NHẬN: `293_thanh_vien_du_an_sx.sql`, hàm `tao_the_san_xuat`, nhánh `v_ct <> b.cong_ty_id` vẫn `concat_ws(... b.mo_ta)`. Hàm này là bản mới nhất (293). | Công ty khác: chỉ ghi "Khách (tên viết tắt) + địa chỉ lắp", **bỏ `b.mo_ta`**. Ô "Ghi chú cho xưởng" riêng làm sau (NÊN SỬA). | MG | **TRÌNH** vì đổi nội dung xưởng thấy (xem D1). Bản vá tối thiểu chỉ siết. |
| **C4** | X2, L15 | Tiêu đề thẻ Sản xuất = tiêu đề deal; tiêu đề thẻ Lắp đặt = tiêu đề thẻ Sản xuất. Nếu Sale ghi SĐT hay họ tên đầy đủ vào tên deal thì xưởng thấy SĐT (dù `xem_sdt_lenh_lap` chặn xưởng), và `Kanban.jsx` **tách SĐT từ tiêu đề thành link gọi**, đội lắp gọi được mà **không ghi nhật ký**. | XÁC NHẬN: `293` dòng chép `b.tieu_de`; `298_lap_dat_dot_0.sql` chép `s.tieu_de` (tự ghi "còn hở"); `Kanban.jsx` dòng 65, 68, 94–96 (`tachSdt`, `tel:`). | Tiêu đề thẻ Sản xuất / Lắp đặt tự sinh: "Phân loại + tên viết tắt khách" (đã có `ten_viet_tat` ở 298). Giao diện: **không** dựng link gọi từ SĐT trong tiêu đề ở thẻ công ty khác. | MG+GD | **TRÌNH** (xem D2). Mặc định: coi đây là lỗ lộ SĐT, đề xuất làm. |
| **C5** | X3 | Sale đổi ngày lắp **sớm hơn ngày xưởng dự kiến xong** thì xem trước không đỏ, lưu được. Thẻ Sản xuất có ngày xong sau ngày lắp; xưởng chỉ nhận tin thường. | XÁC NHẬN: `416_doi_ngay_lap_ly_do.sql`, hàm `dat_ngay_lap`: các `raise` chỉ kiểm quyền, ngày đã qua, trước ngày lấy hàng, lý do, bên gây trễ. **Không có so với `ngay_xong_kh`.** `xem_truoc_ngay_lap` cũng chỉ báo "đã qua". | Xem trước đỏ khi `ngày lắp < ngày xưởng xong (+2)`. Máy chủ: kéo sớm hơn ngày xong thì **tạo đề nghị cho xưởng**, không đổi thẳng (xem D3). | MG+GD | Cách phán quyết (chặn / hỏi / chỉ đỏ) là luật vận hành giữa hai công ty: **TRÌNH** (D3). Cảnh báo đỏ ở xem trước làm ngay được. |

(Hỏng dữ liệu hoặc vòng quyền: không thấy lỗ nào.)

### NÊN SỬA

| ID gộp | Vai gốc | Lỗ hổng | Kiểm lại | Sửa nhỏ nhất | Sửa | Anh |
|---|---|---|---|---|---|---|
| N1 | L6 | Cổng giao hàng chỉ so hạn đợt với **hôm nay**: chuyển thẻ sớm một ngày thì đợt "trước giao" chưa tới hạn, cổng đạt. | XÁC NHẬN: `262_lap_dat_ban_giao.sql`, `thieu_thanh_toan`: `han <= v_hom`. | So với `max(hôm nay, ngày giao đã hẹn)`. Sửa cùng lúc với C1. | MG | Không |
| N2 | X5 | Xưởng gia hạn thẻ Sản xuất **qua ngày lắp** vẫn lưu, Sale không được báo. | KHÔNG CHẮC (chưa đọc hàm gia hạn; PGlite báo cáo 24, 70). | Hạn mới > ngày lắp: báo Sale (tin gấp). Biến thành đề nghị dời ngày lắp là D4. | MG | Báo: không. Bắt buộc đề nghị: **TRÌNH** |
| N3 | L3, X12 | Ghi **Sự cố** (phát sinh) trên thẻ Lắp đặt không báo ai. Đơn làm lại từ thẻ SX không báo Sale. | XÁC NHẬN: `425_phat_sinh_giam_va_han.sql`, `ghi_phat_sinh`: 0 chỗ gọi `gui_thong_bao`. | Loại "Sự cố" và loại "ảnh hưởng hạn": báo điều phối + Sale. Làm lại: báo Sale chỉ khi đổi ngày. | MG | Không (D7) |
| N4 | X7 | Deal huỷ: xưởng vẫn tạo được yêu cầu mua vật tư, yêu cầu đã gửi giữ `cho_mua`, thu mua không được báo. | XÁC NHẬN: `264_thu_mua_kho.sql` `tao_yeu_cau_vat_tu` chỉ kiểm `b.ket_thuc_luc` của **thẻ**, không kiểm deal gốc. | Khoá tạo yêu cầu khi deal gốc huỷ; yêu cầu chưa mua chuyển "tạm dừng", báo thu mua. | MG | Không (D12) |
| N5 | L4 | Đổi **ngày lấy hàng** chỉ báo người phụ trách thẻ Lắp đặt, không báo người trong đội đi lắp. Đổi ngày lắp thì có (416). | XÁC NHẬN: `402_sale_dieu_khien_lap_dat.sql` chỉ `b.phu_trach_id`. | Báo cả `ban_ghi_nguoi` của thẻ. | MG | Không |
| N6 | S2 | Hộp Kế hoạch: ô ngày lấy hàng và giờ lấy hàng **lưu ngay** khi đổi, báo đội lắp; phần còn lại phải bấm Lưu. Sửa nhầm = 2 tin sang công ty khác. | XÁC NHẬN: `HopKeHoachSx.jsx` dòng 71–72, 74 (`onChange` → `api.put`). | Gom vào "Lưu kế hoạch", hoặc hỏi lý do khi đã hẹn. | GD | Không |
| N7 | S1, X9 | Trang **Hạn** của Sale không có ngày lắp, lấy hàng, hạn xưởng của deal mình; trang Hạn của quản đốc thiếu ngày lắp. | XÁC NHẬN: `445_trang_han.sql` lọc `b.cong_ty_id = p_cong_ty` và `co_quyen_ban_ghi(b.id,'xem')`. | Thêm dòng **chỉ ngày + tên** cho chuỗi deal mình phụ trách, theo kiểu tóm tắt của `chi_tiet_du_an`. | MG | **TRÌNH**: Sale (công ty bán) thấy ngày của thẻ công ty khác = đổi ai thấy gì (D8) |
| N8 | S7, S8 | Sale đề nghị đổi hạn thẻ Sản xuất: hộp hỏi "hạn cột", thứ Sale quan tâm là ngày hoàn thiện. Đề nghị đổi hạn thẻ Lắp đặt được chọn sớm hơn ngày lấy hàng. | XÁC NHẬN (một phần): `DaiGiaiDoan.jsx` dòng 48 `cu={x.han_chot}`. Phần 415: PGlite báo cáo. | Gọi đúng tên "Xin xưởng xong trước…", hiện ngày hoàn thiện; cảnh báo khi sớm hơn ngày lấy hàng. | GD (+ MG nhỏ cho cảnh báo) | Không |
| N9 | S9 | **Hạn chốt khách**: thêm được ngày đã qua; xoá không hỏi, kể cả mốc quá hạn. | XÁC NHẬN: `HanChotKhach.jsx` dòng 57 (`ONgay` không `min`). Máy chủ nhận ngày quá khứ: PGlite báo cáo 18–19. | `min = hôm nay` ở giao diện, kiểm ở máy chủ; mốc quá hạn thì xoá phải ghi lý do. | MG+GD | Không |
| N10 | S10 | Deal chưa có ngày lắp: ô tự điền **hôm nay + 9**, chữ to như ngày đã hẹn. | XÁC NHẬN: `HopKeHoachSx.jsx` dòng 122, 232. | Để trống hoặc ghi rõ "gợi ý sớm nhất". | GD | Không |
| N11 | S11 | **Từ chối** đề nghị đổi hạn dùng `window.prompt`; **Đồng ý** đổi hạn thẻ là một lần bấm, không hỏi lại. | XÁC NHẬN: `DeNghiHan.jsx` dòng 46, 67. | Dùng hộp thoại có ô lý do; hiện ngày cũ → mới trước khi đồng ý. | GD | Không |
| N12 | S6 | Nút Nhắc / Đề nghị hiện ở thẻ chưa có phụ trách; bấm mới báo lỗi. | KHÔNG CHẮC (chưa đọc `DuAnChiTiet.jsx`; thấy `DaiGiaiDoan.jsx` hiện nút theo `!g.ket_thuc`). | Ẩn nút hoặc ghi "Chưa có người nhận". | GD | Không |
| N13 | S5 | Nút **Nhắc** không giới hạn số lần; mất "Đã nhắc" khi tải lại. | KHÔNG CHẮC (chưa đọc `HopNhac.jsx`; PGlite báo cáo 15–16). | Hiện lần nhắc gần nhất; khoá ngắn hoặc hỏi lại. | GD (+ MG nếu khoá ở máy chủ) | Không |
| N14 | S3, S4, S15 | Duyệt đề nghị dời ngày: chuông **dự án** không có nút Duyệt; tab Điều khiển chỉ liệt kê; tin trỏ sang `/modules/crm`. Không thấy lối "Dời ngày lắp" ở menu Thao tác. | KHÔNG CHẮC (chưa đọc lại `ChuongDuAn.jsx`, `ThaoTacDuAn.jsx`; mô tả khớp cấu trúc đã thấy). | Thêm nút Duyệt / Từ chối ở chuông dự án và tab Điều khiển; thêm mục "Dời ngày lắp". | GD | Không |
| N15 | X6 | Hộp Gia hạn: "Bên gây trễ" **mặc định Khách**. | XÁC NHẬN: `HopGiaHan.jsx` dòng 14 `useState('khach')`. | Không chọn sẵn, bắt chọn. | GD | Không (D9) |
| N16 | X4 | Có thẻ Lắp đặt rồi thì ngày lắp chỉ bị chặn theo ngày lấy hàng, không theo ngày xưởng xong. | XÁC NHẬN: 416 như C5. | Cùng luật với C5. | MG | **TRÌNH** cùng D3 |
| N17 | L7 | Bảng điều phối và lịch tuần **không hiện** thẻ đang bị cổng chặn. | KHÔNG CHẮC (suy từ `tra_lap_dat` 298 không có cờ cổng; chưa soi). | Thêm cờ "Chưa qua cổng" (không tiền) vào `tra_lap_dat`. | MG+GD | Không |
| N18 | L8, L10, X15 | Đội lắp **không có địa chỉ** ở lịch và bảng, **không có nút chỉ đường**, ảnh không mở thẳng máy ảnh. Thợ xưởng cũng bị hướng dẫn "Ctrl+V". | XÁC NHẬN: không có `google.com/maps` / `geo:` / `capture=` nào trong `frontend/src`; `KhoiViec.jsx` dòng 138 nói "Ctrl+V". | Nút "Chỉ đường" (link bản đồ từ địa chỉ lắp), `<input accept="image/*" capture>`. | GD (+ MG nhỏ để trả địa chỉ ở lịch) | Địa chỉ lắp đã thuộc thẻ Lắp đặt: không đổi quyền |
| N19 | L9 | **Chưa có màn nghiệm thu.** Đội lắp không tự báo xong được (đúng luật) nhưng không có nút "Báo lắp xong, chờ nghiệm thu". | KHÔNG CHẮC (PGlite báo cáo; chưa tìm màn nghiệm thu trong mã). | Nút "Báo lắp xong" bắt ≥ 1 ảnh, rồi điều phối / Sale bấm Nghiệm thu. | MG+GD | Ai nghiệm thu: **TRÌNH** (D13) |
| N20 | X8 | `/du-an` trống với quản đốc ở công ty xưởng. | KHÔNG CHẮC (PGlite báo cáo 18). | Menu quản đốc dẫn về Sản xuất / Kế hoạch SX. | GD | Không |
| N21 | X13, X14, L11 | Kéo thả HTML5 không chạy trên cảm ứng (Kanban SX, Kế hoạch SX, bảng điều phối); nút bút chì 14 px. | XÁC NHẬN: `Kanban.jsx` dòng 77 `draggable`. Các file kia chưa đọc lại. | Trên điện thoại hiện nút "Chuyển sang…" ngay trên thẻ; vùng bấm ≥ 44 px. | GD | Không |
| N22 | X16 | Thẻ Sản xuất không cảnh báo khi ngày xong sau ngày lắp (chỉ trang Kế hoạch SX viền đỏ). | KHÔNG CHẮC (báo cáo đọc `ThongTinLenh.jsx`; chưa soi lại). | Dải đỏ cạnh hai ngày. | GD | Không |
| N23 | L12 | Ô chọn "đội" liệt kê **mọi nhân viên** công ty; mỗi hàng một người. | XÁC NHẬN (theo báo cáo, `lib/dieuPhoiLap.js` tự ghi shortcut). Chưa soi lại. | Lọc người có vai Đội lắp / Điều phối. | GD | Không |

### GHI CHÚ

| ID | Vai gốc | Nội dung | Kiểm lại | Sửa | Anh |
|---|---|---|---|---|---|
| G1 | S12 | Sale nghỉ phép: người cùng công ty không thay được (không thấy deal). | KHÔNG CHẮC (cấu hình phạm vi; PGlite 60–63) | Cấu hình hoặc "người theo dõi" | **TRÌNH** |
| G2 | S13 | Sale vai nhân viên tự ghi phát sinh **giảm tiền**, không ai duyệt (có chặn vượt số còn phải thu). | KHÔNG CHẮC (chưa đọc lại 425) | Hỏi anh có cần quản lý duyệt không | **TRÌNH** (CLAUDE.md 2.8: áp giá, chiết khấu) |
| G3 | L5 | Đội lắp tự đổi ngày lấy hàng (vai mẫu cho phép). | KHÔNG CHẮC (400_mo_ta_quyen: chủ ý) | Đề nghị thay vì đổi thẳng | **TRÌNH** (D5) |
| G4 | S14 | Bỏ ngày lắp (để trống) hợp lệ; chưa rõ xưởng / đội lắp thấy gì. | KHÔNG CHẮC | Cần bấm | Không |
| G5 | X10 | Thợ mới chưa được giao việc: màn trống chưa nói rõ. | KHÔNG CHẮC | Câu giải thích ở màn trống | Không |
| G6 | S16 | Điện thoại 375 px: dải 5 cột bị cắt. | XÁC NHẬN (mã): `DaiGiaiDoan.jsx` dòng 51 `grid-cols-5` | Dưới 640 px xếp dọc / cuộn ngang | Không |
| G7 | L13 | Hộp "Đổi lịch" gửi ba lệnh nối tiếp, lỗi giữa chừng thì lưu dở. | KHÔNG CHẮC | Một lệnh gộp | Không |
| G8 | L14 | Một ngày có hai tên ("giao hàng" / "lấy hàng"). | XÁC NHẬN (402 dòng 41, 47 vừa "giao" vừa "lấy hàng") | Thống nhất "lấy hàng" | Không |
| G9 | L16 | Lịch lắp cắt 200 thẻ không báo. | XÁC NHẬN: `298` dòng 229 `limit 200`. Loại hiếm, ghi nợ | Báo "còn thẻ chưa hiện" | Không |
| G10 | L17 | Kéo thẻ Lắp sang ngày khác chỉ báo chữ, không mở thẳng hộp đề nghị. | KHÔNG CHẮC | Mở hộp đề nghị | Không |
| G11 | X17 | Mô tả thẻ Sản xuất là bản chụp lúc bàn giao. | XÁC NHẬN (một lần khi tạo, 293) | Kênh "ghi chú cho xưởng" sống | Không |
| G12 | X18 | Quá sức làm chỉ đỏ, không chặn. | Đúng tinh thần | Giữ | Không |
| G13 | X19 | `ChiTietBanGhi.jsx` 802 dòng, vượt luật ≤ 400. | XÁC NHẬN (`wc -l`) | Tách (ngoài phạm vi vai) | Không |

## 2. Tranh luận và phán quyết

Cách phán: **hợp pháp** là cổng cứng (CLAUDE.md 2.7), rồi tình → lý → lệ. Điểm đụng ai thấy gì / ai làm gì giữa công ty: ghi **TRÌNH ANH HÙNG**, đưa phương án nhưng không tự quyết. Lỗ lộ tiền / SĐT khách sang công ty khác tính là chưa hợp lệ với luật công ty-cách-ly (2.5), nên bản vá chỉ **siết** vẫn gọi là việc cần anh biết.

### D1. Mô tả deal chép sang xưởng (C3)
- **Xưởng:** "Tôi cần kích thước, màu, vật liệu. Không cần biết khách đã cọc bao nhiêu hay khó tính cỡ nào."
- **Sale:** "Ghi chú cọc là để tôi nhớ. Tôi chịu viết ô riêng cho xưởng, nhưng đừng bắt tôi viết hai lần mỗi deal."
- **Đội lắp:** "Tôi cũng không cần tiền. Tôi cần địa chỉ và lưu ý lắp."
- **Phán:** Hợp pháp: dữ liệu tiền không được sang công ty không có quyền xem tiền. Tình: Sale không phải viết hai lần nếu ô "Ghi chú cho xưởng" mặc định để trống và có thể chép tay phần mình chọn. Lý: tách ô là cách duy nhất không lộ. Lệ: khớp `tien_du_an` chặn xưởng.
  Bản vá tối thiểu: bỏ `b.mo_ta` khi công ty khác. Ô "Ghi chú cho xưởng" làm sau.
- **TRÌNH ANH HÙNG** (đổi nội dung xưởng thấy). Mặc định trong lúc chờ: soạn migration, không áp.

### D2. Tên deal có SĐT (C4)
- **Sale:** "Tôi hay gõ tên khách kèm số cho dễ gọi."
- **Xưởng:** "Số đó hiện cho cả xưởng. Nút Xem SĐT lại chặn chúng tôi."
- **Đội lắp:** "Chúng tôi chỉ gọi được qua nút có ghi nhật ký. Link gọi trong tiêu đề né nhật ký."
- **Phán:** Hợp pháp: SĐT khách chỉ lộ qua đường có nhật ký (`xem_sdt_lenh_lap`). Tiêu đề thẻ ở công ty khác tự sinh "phân loại + tên viết tắt". Sale vẫn tự do đặt tên deal của mình.
- **TRÌNH ANH HÙNG** (siết hiển thị giữa công ty). Mặc định: chưa đổi, ghi vào nợ cho đến khi anh trả lời.

### D3. Ngày lắp kéo sớm hơn ngày xưởng xong (C5, N16)
- **Sale:** "Khách gấp. Tôi phải kéo được."
- **Xưởng:** "Kéo mà không hỏi thì hàng chưa xong, khách đến lắp. Chiều ngược lại xưởng đã phải gửi đề nghị."
- **Đội lắp:** "Chúng tôi theo ngày lắp. Đừng để ngày nhảy không báo."
- **Phán:** Hai phương án hợp pháp: (a) chỉ cảnh báo đỏ; (b) kéo sớm hơn ngày xưởng xong thì thành đề nghị cho xưởng duyệt. Tình: nghiêng (b) vì khách mất lòng nếu hàng chưa xong. Lý: một luật hai chiều. Lệ: khớp cơ chế đề nghị 415 đã có.
  Cảnh báo đỏ ở xem trước (a) làm ngay vì không đổi quyền. Chọn (b) là đổi ai quyết ngày: **TRÌNH ANH HÙNG**.

### D4. Xưởng gia hạn qua ngày lắp (N2)
- **Xưởng:** "Trễ thì gia hạn cho nhanh."
- **Sale:** "Qua ngày lắp là tôi phải báo khách. Tôi cần biết ngay."
- **Phán:** Tối thiểu: báo Sale ngay (làm được, không đổi quyền). Bắt buộc thành đề nghị dời ngày lắp là đổi quyền xưởng: **TRÌNH ANH HÙNG**.

### D5. Ngày lấy hàng do ai quyết (G3, N5, N6)
- **Đội lắp:** "Xe đã xếp theo giờ cũ. Sale đổi không hỏi thì tôi chịu."
- **Sale:** "Khách đổi thì tôi đổi."
- **Xưởng:** "Ngày đó là ngày tôi đóng gói xong. Đừng để nó nhảy ngược."
- **Phán:** Hợp pháp cả ba. Tối thiểu cần làm: người đổi phải thấy nút Lưu (N6), người trong đội được báo (N5). Việc đổi thành "đề nghị" khi thẻ đã tiếp nhận đổi quyền Sale và đội lắp: **TRÌNH ANH HÙNG**.

### D6. Ai mở cổng giao hàng (C2)
- **Đội lắp:** "Xe sắp chạy mà chưa thu đủ, tôi cần mở được."
- **Sale:** "Cổng là tiền của tôi. Ghi đè thì tôi phải biết ngay."
- **Phán:** Hợp pháp: tiền thuộc công ty bán; không có người nào của công ty bán biết là chưa đạt. Báo Sale làm ngay. Đổi chủ quyền ghi đè (đề nghị → Sale duyệt) là đổi quyền: **TRÌNH ANH HÙNG**, kèm câu hỏi Sale có trực để duyệt không.

### D7. Sự cố tại công trình (N3)
- **Sale:** "Tôi là PM, phải biết mọi sự cố."
- **Đội lắp:** "Vỡ ốc, thiếu nẹp tôi tự xử, đừng làm Sale hoảng."
- **Xưởng:** "Lỗi hàng thì phải về tôi."
- **Phán:** Báo điều phối luôn; báo Sale khi sự cố ảnh hưởng ngày hoặc tiền (loại "Sự cố" có cờ ảnh hưởng). Không đổi quyền xem. Làm ngay. Nối sang đơn làm lại của xưởng là việc sau.

### D8. Tên dự án cho xưởng / đội lắp, và Sale thấy mốc của thẻ công ty khác (N7)
- **Sale:** "Xưởng và đội lắp thấy tên dự án dạng viết tắt là được; tôi cũng cần thấy ngày xưởng xong và ngày lắp trên trang Hạn."
- **Xưởng / đội lắp:** "Chuông gom hết vào 'Khác' nên chúng tôi mất tên dự án."
- **Phán:** Hai chiều đều là **nới** quyền thấy dữ liệu giữa công ty (tên viết tắt sang xưởng; ngày thẻ xưởng sang Sale). Ít nhạy cảm (không SĐT, không tiền) nhưng vẫn là việc 2.5. **TRÌNH ANH HÙNG.** Mặc định: giữ như hiện nay.

### D9. Bên gây trễ mặc định (N15)
- **Sale, xưởng:** đều có lợi khi đổ cho "Khách".
- **Phán:** Số trễ theo bên dùng để nói chuyện với khách, mặc định lệch làm hỏng số liệu. Không chọn sẵn, bắt chọn. Chỉ giao diện, làm ngay.

### D10. Nhắc không giới hạn (N13)
- **Sale:** "Tôi muốn nhắc tuỳ ý." **Xưởng, đội lắp:** "Bị nhắc dồn dập."
- **Phán:** Giữ quyền nhắc, hiện lần nhắc gần nhất và hỏi lại nếu < 1 giờ. Không đổi quyền. Làm ngay.

### D11. Hạn chốt của khách có hiện cho xưởng
- **Sale:** "Xưởng cần biết vì sao chưa đủ thông tin." **Xưởng:** "Không nhất thiết."
- **Phán:** Là dữ liệu khách chuyển ra ngoài công ty: **TRÌNH ANH HÙNG**. Mặc định: không hiện.

### D12. Deal huỷ, dừng mua vật tư (N4)
- **Xưởng:** "Tôi mua rồi thì mất tiền." **Thu mua:** "Chúng tôi không biết đơn đã huỷ."
- **Phán:** Hợp lý cả hai: khoá tạo mới và đánh dấu "tạm dừng" cho yêu cầu chưa mua, báo thu mua. Không đổi quyền xem. Làm ngay (MG).

### D13. Nghiệm thu là của ai (N19)
- **Đội lắp:** "Tôi báo xong, kèm ảnh." **Điều phối:** "Tôi nghiệm thu." **Sale:** "Nghiệm thu gắn với đợt thu cuối, nên là tôi."
- **Phán:** Nút "Báo lắp xong + ảnh" cho đội làm được ngay (không đổi quyền chốt). Người bấm Nghiệm thu: **TRÌNH ANH HÙNG**.

### D14. Sale tự giảm tiền, nghỉ phép (G1, G2)
Không phải điểm giằng co giữa ba vai; là luật nội bộ công ty bán. **TRÌNH ANH HÙNG** (CLAUDE.md 2.8; phạm vi quyền).

## 3. Năm lỗ nặng nhất

1. **C1** — Nhảy qua cổng giao hàng: thẻ kết thúc dù chưa thu cọc (`269_gop_ham_048.sql`, `chuyen_buoc`).
2. **C2** — Ghi đè cổng xuyên công ty, Sale không biết (`275_quyen_erp.sql`, `ghi_de_cong_giao`).
3. **C3** — Mô tả deal (tiền cọc, ghi chú nội bộ) chép sang xưởng (`293_thanh_vien_du_an_sx.sql`, `tao_the_san_xuat`).
4. **C4** — SĐT / tên khách trong tiêu đề deal chảy sang xưởng và đội lắp, link gọi né nhật ký (`293`, `298`, `Kanban.jsx`).
5. **C5** — Ngày lắp kéo sớm hơn ngày xưởng xong vẫn lưu (`416_doi_ngay_lap_ly_do.sql`, `dat_ngay_lap`).

## 4. Việc nên làm ngay (không cần anh Hùng duyệt)

Chỉ thêm thông báo, cảnh báo, sửa giao diện, **không đổi ai thấy gì**:
- C2 (phần báo Sale khi ghi đè cổng), N1 (hạn đợt theo ngày giao) cùng C1 (ghi chú: C1 phải gộp thân `chuyen_buoc`, cổng 2.3).
- C5 (phần xem trước báo đỏ, chưa chặn), N2 (báo Sale khi gia hạn qua ngày lắp), N3 (báo sự cố), N4 (khoá yêu cầu mua khi deal huỷ), N5 (báo cả người tham gia).
- Giao diện thuần: N6, N8, N9, N10, N11, N12, N13, N14, N15, N18 (nút chỉ đường, chụp ảnh), N20, N21, N22, N23, G6.
- Mọi migration mới theo dải số trong `docs/15-chia-vung.md`; không áp lên CSDL dev khi chưa hỏi lại (xem ghi nhớ CSDL dev).

## 5. Việc phải trình anh Hùng

1. **D1 / C3**: xưởng có thấy mô tả deal không; ô "Ghi chú cho xưởng".
2. **D2 / C4**: tiêu đề thẻ ở công ty khác tự sinh.
3. **D3 / C5, N16**: kéo ngày lắp sớm hơn ngày xưởng xong: cảnh báo, hỏi, hay chặn.
4. **D4 / N2**: xưởng gia hạn qua ngày lắp có phải thành đề nghị.
5. **D5 / G3**: ngày lấy hàng đổi thẳng hay thành đề nghị.
6. **D6 / C2**: ai có quyền ghi đè cổng giao hàng.
7. **D8 / N7**: tên dự án viết tắt cho xưởng, ngày xưởng / lắp cho Sale trên trang Hạn.
8. **D11**: hạn chốt của khách có hiện cho xưởng.
9. **D13 / N19**: ai nghiệm thu.
10. **D14 / G1, G2**: Sale nghỉ phép; Sale tự giảm tiền.
11. Mọi migration trên CSDL thật, và bất kỳ thay đổi nào ở các mục trên.

## 6. Giới hạn (vòng 1; mục 7 cập nhật)

- Ở vòng 1 chưa lỗ nào được xác nhận bằng bấm thật.
- Không chạy lại PGlite; các dòng "PGlite" là từ báo cáo gốc.
- Các dòng KHÔNG CHẮC chưa đọc lại mã giao diện hoặc hàm tương ứng.
- Không tạo dữ liệu nào, không có file test tạm để xoá.

## 7. Vòng 2: bốn vai, bấm thật, sai lầm và tranh cãi

Nguồn mới: `ke-toan.md` (cả file), `sale.md` mục 5–6, `xuong.md` mục 3–4, `doi-lap.md` mục 2b–2c.
Đã đọc lại trong mã (vòng này): `086_chung_tu_ban_hang.sql` (`xoa_khoan_thu`, `ghi_khoan_thu`, `luu_dot_tt`), `262` (`thieu_thanh_toan`), `293` (`tao_the_san_xuat`),
`298` (tin "tạm dừng lệnh"), `299` (`tien_du_an`), `402` (`doi_don_vi_lap`), `130` (`xoa_phat_sinh`), `264` (`tao_yeu_cau_vat_tu`), `frontend/.../KhoiHanhTrinh.jsx`, `HopGiaHanPhatSinh.jsx`, `lib/dotCoc.js`.
Chưa đọc lại: các màn thuần giao diện ngoài danh sách trên (ghi "BẤM" hoặc "báo cáo gốc").

Nhãn nguồn: **BẤM** = bấm trên giao diện dev · **API** = gọi đúng API mà nút giao diện gọi, cùng token tài khoản thử · **PGlite** = báo cáo gốc chạy · **MÃ** = tôi đọc lại mã.

### 7.1 Lỗ mới của vòng 2 (kiểm lại)

| ID | Lỗ | Nguồn xác nhận | Mức | Sửa nhỏ nhất | Sửa | Anh |
|---|---|---|---|---|---|---|
| **K1** | **Cổng giao hàng mở khi đợt không có hạn.** `thieu_thanh_toan` chỉ đếm đợt `han <= hôm nay`; hạn trống không bao giờ tính. Nút "nhập cọc từ Excel báo giá" tạo đợt hạn trống sẵn. | MÃ (`262` có `han <= v_hom`; `dotCoc.js` dòng 14 `han: null`) + PGlite | **CHẶN** | Đợt không hạn = hạn là ngày giao đã hẹn; hoặc chặn lưu đợt không hạn. Sửa chung với C1, N1. | MG | Hạn của đợt (luật tiền): **TRÌNH** |
| **K2** | **Giảm tiền rồi thu đủ hoá đơn gốc → khách trả dư, Công nợ ngược dấu.** Thu kiểm "còn nợ" theo **một hoá đơn**; hoá đơn giảm (âm) là chứng từ riêng. Tab Tiền ra −10 tr, màn Công nợ báo khách còn nợ 10 tr. | MÃ (`086` dòng 250: `v_con := c.tong_tien - sum(khoản thu của hoá đơn đó)`) + PGlite + **BẤM** (`ke-toan.md` 6.1) | **CHẶN** (đòi nhầm tiền khách) | Thu vào hoá đơn không được làm tổng đã thu của **deal** vượt tổng hoá đơn của deal. Công nợ phải cộng cả hoá đơn âm. | MG | Cách ghi hoá đơn âm: **TRÌNH** (xem 7.3) |
| **K3** | **Xoá khoản thu là xoá cứng, nhật ký không giữ số.** Người có quyền "chốt" của deal (gồm Sale vai nhân viên) xoá được; nhật ký chỉ có `{hoa_don}`. Ghi cũng chỉ ghi `{hoa_don}`. Khách cãi đã đóng tiền: không tra được. | MÃ (`086` `xoa_khoan_thu`: `kiem_quyen_tien(…,'chot')` rồi `delete`, `sau = jsonb_build_object('hoa_don', …)`) + PGlite | **CHẶN** | Trước mắt: nhật ký giữ đủ dòng (số, ngày, hình thức, đợt). Về sau: đảo bút thay xoá. | MG | Đảo bút / ai được đảo: **TRÌNH** |
| **K4** | **Sửa lịch thanh toán không để lại dấu, không kiểm tổng.** `luu_dot_tt` chỉ cần quyền "sửa", không ghi nhật ký; tổng đợt 120 tr trên hoá đơn 100 tr vẫn lưu. Đặt hạn đã qua không cảnh báo, không tô "quá hạn". | MÃ (`086` `luu_dot_tt`: `kiem_quyen_tien(…,'sua')`, không có `nhat_ky` trong 25 dòng đầu hàm) + PGlite + **BẤM** (đợt hạn 02/12 lưu được) | **CHẶN** (đường dễ nhất để mở cổng, không để lại dấu) | Ghi nhật ký trước / sau; cảnh báo khi tổng đợt ≠ tổng hoá đơn; đợt đã tới hạn muốn đổi thì cần quyền chốt + lý do. | MG | Ai sửa đợt đã tới hạn: **TRÌNH** |
| **K5** | **Ô số tiền phát sinh có phí / giảm tiền không nhận số tròn nghìn** (`min="1" step="1000"` nên chỉ nhận 1, 1.001, 2.001…). Sale không ghi được 3.000.000. | **BẤM** (hai vai) + MÃ (`KhoiHanhTrinh.jsx` dòng 137) | **CHẶN** (chặn hẳn một chức năng tiền; sửa một dòng) | `min="0"` hoặc bỏ `step`; báo lỗi tiếng Việt. | GD | Không |
| **K6** | **Đổi đơn vị lắp mang giá của bên cũ sang bên mới.** Thẻ chuyển nguyên; `ban_ghi_nhay_cam` không bị đụng; Lắp B đọc được giá do Lắp A đặt. Hoá đơn phát sinh vẫn đứng tên Lắp A, Lắp A không mở được thẻ nữa. Đổi xưởng thì chi phí / hoá đơn đứng tên xưởng cũ. | MÃ (`402` `doi_don_vi_lap`: `update ban_ghi set cong_ty_id…`, không xoá giá trị, không đụng chứng từ) + PGlite (đội lắp **tự chạy lại**, kế toán chạy) | **CHẶN** (giá giữa bên bán và Lắp A lộ sang công ty khác: CLAUDE.md 2.5) | Không đổi tại chỗ: kết thúc thẻ cũ (lý do "chuyển đơn vị"), lập thẻ mới giá trống. Tối thiểu: xoá giá trị thẻ khi đổi; chặn đổi khi còn phát sinh có phí chưa huỷ. | MG | **TRÌNH** (đổi cách ghi sổ + ai thấy giá) |
| **K7** | **Deal huỷ sau khi đã bàn giao Sản xuất chỉ có đường "xoá thẻ".** Deal thắng không còn "Thua / huỷ" trong menu. Xoá xong thẻ Sản xuất vẫn mở, vẫn lắp; Sale mất trang dự án (403). Tin "tạm dừng lệnh" chỉ đi tới `phu_trach_id`; thẻ không có phụ trách thì **không ai** được báo. Xưởng vẫn tạo được yêu cầu vật tư. | **BẤM / API** (Sale và xưởng cùng thấy) + MÃ (`298` dòng 258–270: vòng gửi có `x.phu_trach_id is not null`; `264` `tao_yeu_cau_vat_tu` chỉ kiểm `b.ket_thuc_luc` của thẻ) | **CHẶN** (nâng từ N4: mua vật tư tiền thật cho đơn huỷ, thẻ mồ côi) | Có đường "Huỷ deal" cho deal đã thắng (cảnh báo còn thẻ Sản xuất). Huỷ / xoá deal thì tự khoá thẻ con, báo quản lý đơn vị khi thẻ chưa có phụ trách, đánh dấu yêu cầu mua chưa mua là "tạm dừng". | MG+GD | **TRÌNH** vì động tới thẻ ở công ty khác |
| **K8** | **Sự cố xưởng bị ghi "bên gây trễ = Khách"** và không đổi được. Hộp "Gia hạn theo phát sinh" luôn gửi `ben_tre: 'khach'`. Trang Hạn đếm "Khách 1 lần, 3 ngày". Bấm lại thì mời cộng thêm lần nữa. | **BẤM** + MÃ (`HopGiaHanPhatSinh.jsx` dòng 27) | **CHẶN** (số liệu sai bên vĩnh viễn, không có đường sửa) | Bên gây trễ lấy theo ô "bên gây ra" của phát sinh, không mặc định khách. Chốt một lần gia hạn cho một phát sinh. | GD (+ MG nhỏ cho ô "bên gây ra") | Không |
| K9 | Kế toán **không có chỗ tra dấu vết tiền**; tab Điều khiển và dòng thời gian deal không có dòng nào về thu, hoá đơn, đợt, ghi đè cổng. | **BẤM** (tab Điều khiển) + PGlite (kế toán 0 dòng nhật ký, RLS) | NÊN SỬA (gần CHẶN) | Màn "Sổ tiền của deal" cho người có quyền xem tiền. | MG+GD | Ai đọc dấu vết tiền: **TRÌNH** |
| K10 | Ba màn ba số "đã thu" của một đợt (cổng trừ dần; tab Tiền chỉ cộng khoản có chọn đợt). Tab Tiền ghi "Cọc 20 tr" dù đã thu 30 tr. | **BẤM** + MÃ (`299`: `'da_thu'` của đợt theo `k.dot_id`) | NÊN SỬA | Một cách tính (trừ dần) cho cả ba nơi. | MG+GD | Không |
| K11 | **Sale xoá lead nhầm / deal không khôi phục được.** Thùng rác chỉ quản trị xem; Sale không biết mã thẻ để nhờ. | **API** (chưa đọc lại `244`) | NÊN SỬA | Sale xem và khôi phục thẻ mình xoá trong N ngày. | MG+GD | **TRÌNH** (quyền khôi phục) |
| K12 | **Một lần bấm ô "Đã ký hợp đồng" thắng deal** khi chưa báo giá, chưa cọc, 12 việc chưa xong; deal biến khỏi Kanban; số "Đã chốt tháng này" thổi lên. | **BẤM** (Sale; chưa đọc lại mã) | **CHẶN** (hỏng số liệu chốt; mở đường bàn giao xưởng) | Bấm bước cuối phải hỏi lại, liệt kê việc bắt buộc chưa xong. | GD (+ MG nếu chặn ở `chuyen_buoc`, thuộc 5 hàm, cổng 2.3) | Không |
| K13 | **Thẻ Sản xuất cùng công ty bán nhận Sale (người bấm bàn giao) làm phụ trách**; tin "Lệnh sản xuất mới" đi về Sale, quản đốc không biết. Dây chuyền: tin kéo ngày lắp sớm, tin xoá deal, bình luận tranh cãi cũng không tới xưởng. | **BẤM** (hai vai) + MÃ (`293`: nếu `b.phu_trach_id` thuộc xưởng thì giữ làm phụ trách) | NÊN SỬA (cao) | Phụ trách thẻ Sản xuất lấy theo người mặc định của cột đầu; chưa có thì báo quản đốc. | MG | Không |
| K14 | **Phát sinh có phí trên thẻ Sản xuất / Lắp đặt thành "hoá đơn bán" của công ty xưởng / lắp, không có khách**, nằm trong công nợ phải thu của họ; cùng số đó lại là chi phí của bên bán. Quản đốc không ghi được (cần quyền xem tiền). | PGlite (MÃ `425` chưa đọc lại) | NÊN SỬA (cách ghi sổ) | Chi phí nội bộ + ô "bên gây ra / bên chịu"; không sinh hoá đơn bán. | MG | **TRÌNH** |
| K15 | Phát sinh **không sửa được, chỉ xoá rồi ghi lại**; không hỏi khi số bất thường (30.000.001 thay 3.000.001); xoá phát sinh làm hoá đơn "huỷ", số hoá đơn nhảy, hạn đã gia hạn **không quay lại**, việc xoá **không ghi vào lịch sử thẻ**. | **BẤM / API** + MÃ (`130` `xoa_phat_sinh`: huỷ hoá đơn rồi `delete`) | NÊN SỬA | Sửa phát sinh có lý do; xoá thì ghi nhật ký thẻ; cảnh báo số bất thường. | MG+GD | Không |
| K16 | **Sửa hoá đơn phát sinh lệch sổ phát sinh** (hoá đơn 10 tr, sổ 1 tr); huỷ thẳng hoá đơn phát sinh nhưng `tien_du_an` vẫn tính. | MÃ (`299` dòng 179–180: nguồn `phat_sinh` đọc `ban_ghi_phat_sinh`, không xét `chung_tu.trang_thai`) + PGlite | NÊN SỬA | Khoá sửa / huỷ hoá đơn sinh từ phát sinh ngoài đường phát sinh. | MG | Không |
| K17 | **Ghi đè cổng: kế toán, quản trị, Sale đều 0 tin; kế toán không mở được thẻ Lắp đặt, không đọc được nhật ký.** Gộp với C2. | PGlite (ba phiên) + MÃ (C2) | **CHẶN** (giữ mức C2) | Như C2 + báo kế toán + dòng trên sổ tiền. | MG | **TRÌNH** (D6) |
| K18 | Thu nhầm deal / ghi trùng không cảnh báo; ô số tiền khoản thu **điền sẵn toàn bộ số còn nợ** (một lần bấm là đủ 100%). | **BẤM** (ô điền sẵn) + PGlite | NÊN SỬA | Hiện tên khách cạnh nút Ghi; cảnh báo ghi trùng; không điền sẵn. | GD (+ MG cho cảnh báo trùng) | Không |
| K19 | Lệnh Sản xuất **hạn cột chép từ hạn deal** (05/12) trong khi hoàn thiện 18/12; ngày lùi rơi Chủ nhật không cảnh báo; hạn cột không đổi khi dời ngày lắp. | **BẤM** (hai vai) | NÊN SỬA | Hạn cột = ngày hoàn thiện; lịch lùi bỏ ngày nghỉ. | MG | Không |
| K20 | Quản đốc ở **cùng** công ty bán vẫn thấy `/du-an` rỗng; chuông quản đốc trống dù có thẻ chờ 5 ngày; trang Hạn thiếu ngày lắp. | **BẤM** (xưởng) | NÊN SỬA | Menu / trang dự án cho người xưởng (không tiền, không SĐT). | GD (+ MG) | **TRÌNH** nếu thẻ ở công ty khác |
| K21 | Giao diện: thanh "Chuyển giai đoạn" opacity 0 trên cảm ứng; nút "Tiếp nhận" nằm trong tab bị ẩn < 1024 px; checklist mất chữ khi gõ liên tiếp; ô tích 16 px; chuông tràn trái ở 375 px; hộp duyệt trong khung chuông bị cắt; tin duyệt xong vẫn "Gấp". | **BẤM** (xưởng, Sale) | NÊN SỬA | Xem `xuong.md` 3.2, `sale.md` 5.1, C6–C8. | GD | Không |
| K22 | Tin dùng **số deal** cho xưởng không mở được; Lắp B không thấy tên dự án; chữ "module", "Lead / Deal" trong màn xưởng. | **BẤM** (xưởng) | GHI CHÚ | Tên viết tắt (đã có `ten_viet_tat`) + chữ theo vai. | MG+GD | Tên dự án sang công ty khác: **TRÌNH** (D8) |

### 7.2 Kết quả kiểm lại của vòng này

- **Nâng mức:** N4 (deal huỷ) lên CHẶN (K7); sự cố xưởng tính cho khách lên CHẶN (K8); K5 và K12 là CHẶN do chặn hẳn một chức năng / hỏng số liệu chốt.
- **Giữ:** K13 (phụ trách thẻ Sản xuất là Sale) giữ NÊN SỬA (cao): không lộ tiền, nhưng lệnh không tới xưởng. Hai vai báo cáo CHẶN; người dùng quyết.
- **Bác bỏ khi bấm (tốt):** bấm đúp "Bàn giao Sản xuất" chỉ tạo một thẻ; ngày lắp quá khứ bị chặn; lý do dời ngày lắp trống khoá nút; thẻ Sản xuất xem được trên điện thoại 375 px.
- **Chưa bấm được:** toàn bộ phần Lắp đặt – Vận chuyển (dev không công ty nào bật). **C1 (nhảy cổng), C2 / K17 (ghi đè cổng), K6 chỉ có bằng chứng MÃ + PGlite**, chưa nhìn trên giao diện. Cổng giao hàng chưa xem trên giao diện lần nào.
- **Kế toán bấm bằng tài khoản vai Nhân viên phụ trách deal**: có quyền tiền như Sale. Góc nhìn "kế toán xem deal của người khác" chưa bấm.

### 7.3 Tranh luận mới và thoả thuận (tất cả là **[đề xuất]**, chưa ai có quyền duyệt)

**Khoản thu: ai ghi, ai xoá, ai xác nhận (K3)**
- **Kế toán:** "Tiền đã vào thì không ai xoá, chỉ đảo, có lý do."
- **Sale:** "Tôi chịu không xoá. Đổi lại kế toán xác nhận trong 24 giờ để tôi báo khách."
- **Phán:** Hợp pháp: không xoá cứng tiền, nhật ký giữ đủ dòng. Tình: Sale vẫn ghi nhanh, nhãn "chờ kế toán xác nhận". Lý: cờ xác nhận khớp KT9 đặc tả nháp. Lệ: không trái luật nào đã duyệt.
- Thoả thuận [đề xuất]: Sale ghi, kế toán đảo bút. Kế toán đề nghị thêm: cổng chỉ tính tiền mặt khi đã xác nhận (Sale chưa đồng ý rõ).
- **TRÌNH ANH HÙNG** (cách ghi sổ, ai đảo, cổng tiền mặt).

**D6 cập nhật: ai mở cổng giao hàng (C2 / K17)**
- Thoả thuận [đề xuất]: điều phối bên lắp chỉ **xin mở**; mỗi lần mở báo Sale + kế toán và hiện trên sổ tiền; cổng hiện nhãn "chưa qua cổng" từ hôm trước; **hạn duyệt 2 giờ trước giờ lấy hàng, hết hạn chưa duyệt thì xe không chạy**.
- **Chưa thống nhất:** ai bấm duyệt. Kế toán muốn kế toán duyệt (giám đốc công ty bán thay khi vắng); đội lắp muốn "Sale hoặc kế toán, ai trước cũng được"; Sale nghiêng về kế toán.
- Phán: cả hai hợp pháp; chọn người duyệt là đổi quyền: **TRÌNH ANH HÙNG**.

**Hoá đơn âm của phát sinh giảm (K2)**
- Ba phương án trong `ke-toan.md` mục 5: (a) giữ hoá đơn âm + hai vá siết; (b) hoá đơn điều chỉnh trỏ hoá đơn gốc, trạng thái "Điều chỉnh"; (c) sửa thẳng hoá đơn gốc. Ba vai nghiêng (b). Phương án giữ như cũ: (a).
- Phán: (a) làm ngay được (chỉ siết). (b) đổi cách ghi sổ và cần kế toán xác nhận thủ tục: **TRÌNH ANH HÙNG**.

**Phát sinh trên thẻ xưởng / lắp: doanh thu hay chi phí, ai chịu (K14)**
- **Xưởng:** "Ai chịu tuỳ bên gây ra. Khách đổi ý: bên bán đòi khách, xưởng đòi bên bán. Sale đo sai: bên bán chịu. Xưởng làm sai: xưởng tự chịu."
- **Đội lắp:** "Lắp sai do đội thì đội chịu, không tính khách." **Sale, kế toán:** đồng ý.
- Thoả thuận [đề xuất]: ô **"bên gây ra / bên chịu"** gồm khách / xưởng / đội lắp / bên bán (Sale đo sai). Chỉ "khách" vào công nợ khách. Bên bị ghi tên được báo và trả lời ngay trên phát sinh. Phát sinh trên thẻ xưởng / lắp là **chi phí nội bộ**, không sinh hoá đơn bán; bên bán chỉ thấy **số xưởng đòi bên bán**, không thấy công và vật tư chi tiết. Quản đốc không phải nhập giá bán.
- Phán: đổi cách ghi sổ **và** ai thấy số tiền giữa công ty: **TRÌNH ANH HÙNG** (CLAUDE.md 2.8).

**Đổi xưởng / đổi đơn vị lắp (K6)**
- Thoả thuận [đề xuất]: không đổi tại chỗ; kết thúc thẻ cũ, lập thẻ mới giá trống; bên cũ vẫn xem được thẻ cũ; còn phát sinh có phí chưa huỷ thì chặn đổi hoặc bắt Sale xác nhận ai chịu; báo kế toán.
- Điểm mở: xưởng **tự sửa bàn giao nhầm đơn vị lắp khi đơn vị đó chưa tiếp nhận**, với 4 điều kiện: (a) có lý do; (b) báo Sale, hai đơn vị lắp, kế toán; (c) giữ nguyên ngày lắp và ngày lấy hàng Sale đã hẹn; (d) Sale đổi lại được. Đã tiếp nhận: đội bấm "Trả lệnh", rồi Sale đổi. Sale đồng ý có điều kiện, **nhưng thoả thuận này đi ngược nguyên tắc "PM là Sale điều khiển từ deal"**.
- **TRÌNH ANH HÙNG** (đổi ai làm gì giữa công ty).

**Giao nhận hàng lúc bốc xe**
- Thoả thuận [đề xuất] giữa xưởng và đội lắp: một **Biên bản giao nhận** chung, xưởng tick hạng mục + ảnh, đội đối chiếu và ký nhận trên cùng màn; chưa ký thì thẻ Lắp đặt không sang cột vận chuyển. **Hạn ghi thiếu / trầy 2 giờ sau giờ lấy hàng**, nhắc đội 30 phút trước hạn; quá hạn không ghi coi như đủ, trừ "kiện nguyên". Thiếu / trầy tự báo quản đốc + phụ trách thẻ SX kèm ảnh; xưởng xác nhận rồi mới bấm "Tạo đơn làm lại". Rơi / vỡ do đội thì đội chịu.
- Phán: màn mới + gán trách nhiệm hàng giữa hai công ty: **TRÌNH ANH HÙNG**. Phần "thiếu / sai hàng báo Sale và xưởng" làm được ngay (D7).

**Sự cố và tranh cãi hai chiều**
- Thoả thuận [đề xuất]: sự cố **không xoá, chỉ "đóng" kèm cách xử lý**; thiếu hàng bắt buộc báo Sale. Tranh cãi cần chỗ **cả hai bên cùng thấy** (hiện Sale ghi ở Sổ rủi ro mà xưởng không xem được; xưởng ghi bình luận thẻ mà Sale không nhận tin). Ô "Sale đo sai" nằm trong "bên gây ra".
- Phán: sự cố không xoá + báo Sale: làm ngay. Chỗ ghi chung cho hai công ty: **TRÌNH ANH HÙNG**.

**Ngày lấy hàng (cập nhật D5)**
- Thoả thuận [đề xuất]: bắt lý do khi đổi ngày lấy hàng đã có; gộp các lần đổi trong vài phút thành một tin; trong 1 ngày trước ngày lấy hàng thì là **đề nghị** cho xưởng duyệt. Vẫn **TRÌNH ANH HÙNG**.

**Tên deal có SĐT (D2 cập nhật)**
- Sale thấy trên dev: lỗi do **mẫu tên deal của phần mềm** tự ghép SĐT (hộp tạo thẻ và hộp "Chuyển Lead sang Deal"), không phải thói quen. Sale đồng ý bỏ SĐT khỏi mẫu tên; đổi lại cần thấy SĐT ngay trên thẻ. Mẫu đề nghị "Tên khách – hạng mục – khu vực". Phần thẻ ở công ty khác vẫn **TRÌNH ANH HÙNG**.

**Điểm chưa đồng ý hoặc chưa hỏi**
- K13: hai vai tính CHẶN, tôi giữ NÊN SỬA (cao). Người dùng nên quyết sớm vì nó cắt tin của cả chuỗi.
- Cổng tiền mặt chỉ tính khi kế toán xác nhận: mới một vai đề xuất.
- "Sale từ chối đề nghị dời ngày lắp" và thẻ ở **công ty khác** chưa dựng được trên dev.

### 7.4 Việc nên làm ngay thêm (không đổi ai thấy gì)

K5, K8, K12 (hỏi lại khi thắng), K13, K15, K18, K19, K21; K1 và K4 phần chỉ siết (cảnh báo tổng đợt, nhật ký lịch thanh toán); K3 phần "nhật ký giữ đủ số" (chưa đảo bút); K7 phần "thẻ con dừng + báo quản lý khi xoá deal". Các mục ghi **TRÌNH** ở 7.1 chờ anh Hùng.
