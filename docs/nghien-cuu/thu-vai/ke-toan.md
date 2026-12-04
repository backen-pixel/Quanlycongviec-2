# Thử vai Kế toán: lỗ hổng ở các luồng tiền của dự án

Ngày 03/12/2026. Mã ở nhánh `viec/pkmax-bit`, commit `8972969`. Đây là phiên THỬ: không sửa code, không chạy migration, không chạm CSDL dev, không commit.

## 0. Cách thử và giới hạn

- Mục 1–5 làm **trước khi bấm thật**: mọi câu "màn hiện …" ở đó là suy từ mã giao diện.
  Sau đó người dùng đăng nhập sẵn tài khoản "Thử Kế Toán" (vai Nhân viên) và phiên thử bấm thật một phần: xem **mục 6**.
  Lỗ 2 và lỗ 5 đã thấy tận mắt. Cổng giao hàng chưa xem được trên giao diện.
- **PGlite** (Postgres tạm trong bộ nhớ): áp 183 migration (001…450, bỏ 111), **0 migration lỗi**. Kịch bản tạm
  `database/tests/zz_thu_ke_toan.test.sql` đã chạy rồi **xoá khỏi repo**. Toàn bộ chạy trong một giao dịch và ROLLBACK.
  Bản lưu để chạy lại nằm ngoài repo (thư mục nháp của phiên).
- Tài khoản giả, một hệ sinh thái, ba công ty: **Bán** (quản trị; Sale vai `nhan_vien` phụ trách deal; một nhân viên tham gia deal, không có quyền tiền;
  **kế toán** = vai tự tạo `ke_toan_thu` có `crm.xem`, `crm.xem_nhay_cam`, `crm.chot` toàn công ty, vì chưa có vai mẫu Kế toán),
  **Xưởng** (quản đốc), **Lắp A** (điều phối).
- Deal 100.000.000 đ (thuế 0 cho dễ đọc). Báo giá → đơn → hoá đơn `HD` 100 tr. Lịch thanh toán: **Cọc** 30 tr hạn hôm qua, **Đợt 2** 40 tr hạn +10 ngày,
  **Còn lại** 30 tr không hạn. Sale bàn giao xưởng (thẻ Sản xuất ở Xưởng) và lập kế hoạch lắp (thẻ Lắp đặt ở Lắp A).
- Cột Bằng chứng ghi mã bước kịch bản: **G** lịch thanh toán và cổng, **K** khoản thu, **P** phát sinh trên deal, **X** thẻ xưởng / lắp ở công ty khác, **V** ai thấy số.
- Đã đọc: `086_chung_tu_ban_hang.sql`, `254_sua_chung_tu.sql`, `262_lap_dat_ban_giao.sql` (`thieu_thanh_toan`, `trang_thai_cong`, `ghi_de_cong_giao`),
  `130` (`xoa_phat_sinh`), `425` (`ghi_phat_sinh`, `ds_phat_sinh_ban_ghi`), `299` (`tien_du_an`, thân mới nhất), `290` (`tien_cac_du_an`), `450`, `192`;
  giao diện `TabErp.jsx` (tab Tiền), `TabDieuKhien.jsx`, `KhoiTien.jsx`, `KhoiChungTu.jsx`, `ChungTuChiTiet.jsx`, `lib/duAnChiTiet.js`, `lib/dotCoc.js`;
  `backend/src/ai/congCu.js`. Đối chiếu `docs/modules/tai-chinh-ke-toan.md` (nháp, chưa duyệt).
- Không lặp lại các lỗ đã có ở báo cáo khác: nhảy qua cột có cổng (C1), ghi đè cổng không báo Sale (C2), cổng so hạn đợt với hôm nay thay vì ngày giao (L6)
  ở `tranh-luan.md` / `doi-lap.md`. Kế toán đồng ý các lỗ đó và chỉ thêm ý ở mục 2.

## 1. Kết quả PGlite tóm tắt

| Bước | Làm gì | Kết quả |
|---|---|---|
| G1 | Chưa thu đồng nào, Cọc quá hạn: hỏi cổng giao hàng | Chặn: `đợt "Cọc" (hạn 02/12/2026) chưa thu đủ` (đúng) |
| G2 | Sale lưu lại lịch, **bỏ trống hạn** đợt Cọc | Lưu được. Cổng **ĐẠT** dù chưa thu đồng nào. Nhật ký: **0 dòng** về đợt thanh toán |
| G3 | Sale đặt tổng các đợt 120 tr, hoá đơn chỉ 100 tr | Lưu được, không cảnh báo |
| G4 | Nhân viên không quyền tiền sửa lịch | Chặn (đúng) |
| K0 | Kế toán xem danh sách hoá đơn công ty | Thấy (đúng) |
| K1–K2 | Thu 20 tr chọn đợt Cọc, thu 10 tr **không chọn đợt** | Cổng ĐẠT. Tổng quan: 0 đợt quá hạn. **Tab Tiền: "Cọc 20.000.000 / 30.000.000"** (trông như chưa đủ) |
| K3 | Thu 45 tr chọn đợt Cọc (đợt chỉ 30 tr) | Ghi được. Tab Tiền: **"Cọc 65.000.000 / 30.000.000"** |
| K4 | Thu 30 tr khi hoá đơn còn nợ 25 tr | Chặn "Thu vượt số còn nợ" |
| K5 | Thu 1 đ ngày **01/01/2030** | Ghi được |
| K6 | Huỷ hoá đơn đã có khoản thu | Chặn "xoá khoản thu trước khi huỷ" |
| K7 | **Sale** (vai nhân viên) xoá khoản thu 1 đ | Xoá được, dòng mất hẳn. Nhật ký chỉ giữ `{"hoa_don": …}`: **không số tiền, không ngày, không hình thức** |
| P1 | Sale ghi phát sinh có phí +10 tr | Hoá đơn phát sinh 10 tr. Tổng các đợt vẫn 100 tr; cổng không đòi 10 tr này |
| P2 | Sale ghi phát sinh giảm 20 tr | Hoá đơn −20 tr. `tien_du_an`: doanh thu 90 / đã thu 75 / còn 15 |
| P3 | Kế toán thu nốt 25 tr vào **hoá đơn gốc**, rồi 10 tr vào hoá đơn phát sinh | Cả hai ghi được. `tien_du_an`: 90 / **110** / **−20 tr**. Danh sách "còn nợ": 0 hoá đơn. Tổng quan: còn phải thu **−20 tr**. Không cảnh báo nào |
| P4 | Sale ghi giảm 1 tr sau khi đã thu đủ | Chặn "Giảm vượt số còn phải thu … hoàn tiền — trình duyệt" (đúng theo 425) |
| P5 | Kế toán **huỷ thẳng** hoá đơn giảm (nút Huỷ ở trang hoá đơn) | Huỷ được. Phát sinh giảm vẫn nằm trong sổ, hiện −20 tr kèm hoá đơn "huỷ". Doanh thu về 110 |
| X1 | Quản đốc xưởng ghi phát sinh có phí trên thẻ Sản xuất | Chặn "Cần quyền Xem giá trị tiền" |
| X1b–c | Quản trị ghi phát sinh có phí 5 tr, rồi giảm 2 tr trên thẻ Sản xuất | Sinh **2 hoá đơn của công ty Xưởng**, khách = **trống** (5 tr và −2 tr) |
| X2 | Kế toán bên Bán xem chi phí dự án | Nguồn phát sinh: `bi_an` (công ty khác), không số |
| X3 | Quản trị huỷ thẳng hoá đơn 5 tr của thẻ Sản xuất | Chi phí phát sinh của dự án **vẫn 3 tr** trước và sau khi huỷ |
| X5 | Điều phối Lắp A đặt giá trị thẻ Lắp đặt 1,5 tr | Kế toán Bán: phí VC-LĐ `bi_an`; lãi gộp **null**, thiếu cả 4 nguồn |
| X6 | Quản trị xem lãi gộp | **105.500.000** trên doanh thu 110 tr ("tạm tính", thiếu đặt xưởng, mua hàng) |
| V1 | Nhân viên tham gia, không quyền tiền | Chặn `tien_du_an`, 0 hoá đơn, `tien_cac_du_an` không có số dự án. `chi_tiet_ban_ghi` không có số tiền. **Thấy ghi chú phát sinh** "… báo giá 10tr" |
| V2–V3 | Quản đốc xưởng, điều phối Lắp A | Chặn `tien_du_an`; không thấy hoá đơn. Cổng trả lý do không số tiền. Thông báo của hai người này: 0 tin có số tiền |
| V4 | Thông báo cho kế toán và Sale về thu tiền | Kế toán: 0 tin. Sale: 0 tin về thu / hoá đơn |

## 2. Bảng lỗ hổng

Mức: **CHẶN** (phải sửa trước khi dùng thật với tiền khách) · **NÊN SỬA** · **GHI CHÚ**.

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|---|
| 1 | **Cổng giao hàng** khi đợt thanh toán **không có hạn** | Cổng chỉ đếm đợt có `han <= hôm nay`. Đợt không hạn không bao giờ tính. Sale bỏ trống hạn đợt Cọc là cổng mở, dù chưa thu đồng nào. Không cần gian: nút "nhập cọc từ Excel báo giá" tạo đợt **không hạn** sẵn, nên deal nhập kiểu này mà Sale không điền hạn sau đó thì **không có cổng**. | Đợt không hạn = hạn là ngày giao (hoặc chặn: "đợt X chưa có hạn"). Đúng tinh thần "fail-closed" ghi ở 262. | **CHẶN** (thao tác bình thường làm mất cổng tiền) | G1, G2. `262_lap_dat_ban_giao.sql` `thieu_thanh_toan` (`where … han <= v_hom`); `frontend/src/lib/dotCoc.js` (`han: null`) |
| 2 | **Phát sinh giảm**, sau đó thu tiếp theo hoá đơn gốc | Giảm 20 tr ghi thành hoá đơn −20 tr riêng. Hoá đơn gốc vẫn "còn nợ" đủ số cũ, nên kế toán thu đủ hoá đơn gốc như bình thường. Kết quả: khách **trả dư 20 tr**, "còn phải thu" **−20 tr** ở tab Tiền và Tổng quan. Màn Công nợ (lọc còn nợ) **trống**, không ai được báo. Chặn "giảm vượt" của 425 chỉ kiểm lúc ghi giảm, không kiểm lúc thu sau đó. | Thu vào một hoá đơn thì không được làm tổng đã thu của **deal** vượt tổng hoá đơn của deal. Còn phải thu âm thì hiện dòng đỏ "Khách trả dư — cần hoàn hoặc cấn trừ". | **CHẶN** (nợ hoàn tiền cho khách mà không ai thấy) | P2, P3. `086` `ghi_khoan_thu` (`v_con` tính trên **một** hoá đơn); `425` `ghi_phat_sinh` (kiểm `v_con` của thẻ chỉ lúc ghi giảm) |
| 3 | **Xoá khoản thu** | Xoá cứng. Người có quyền "chốt" của deal xoá được, gồm **Sale vai nhân viên**. Nhật ký chỉ còn mã hoá đơn, mất số tiền, ngày, hình thức. Huỷ hoá đơn lại bắt xoá khoản thu trước, nên huỷ một hoá đơn đã thu = xoá dấu tiền. | Đảo khoản thu (bút âm, lý do, trỏ dòng gốc) như đặc tả Kế toán V1; chỉ kế toán / giám đốc được đảo. Trước khi có V1: ít nhất nhật ký giữ đủ dòng thu (`truoc`). | **CHẶN** (trái luật đã duyệt "không xoá cứng tiền"; đặc tả đã nêu, PGlite xác nhận thêm nhật ký không giữ số) | K6, K7. `086` `xoa_khoan_thu` (`sau = {hoa_don}`), `doi_trang_thai_chung_tu`; `ChungTuChiTiet.jsx` dòng 111 (nút Xoá chỉ hỏi `window.confirm`) |
| 4 | **Lịch thanh toán**: ai sửa, có dấu vết không | `luu_dot_tt` chỉ cần quyền "sửa" (không cần "chốt"), **không ghi nhật ký**, không kiểm tổng đợt với tổng hoá đơn. Sale đổi số tiền / hạn đợt lúc nào cũng được, không ai biết. Tổng đợt 120 tr trên hoá đơn 100 tr lưu được: đợt cuối không bao giờ thu đủ, cổng không bao giờ qua. | Ghi nhật ký trước / sau mỗi lần sửa lịch. Cảnh báo khi tổng đợt ≠ tổng hoá đơn chưa huỷ. Đổi lịch của đợt đã tới hạn thì cần quyền "chốt" và lý do. | **CHẶN** (là đường dễ nhất để mở cổng ở lỗ 1, không để lại dấu) | G2 (0 dòng nhật ký), G3. `086` `luu_dot_tt` (`kiem_quyen_tien(…, 'sua')`, không `insert into nhat_ky`) |
| 5 | **Ba màn, ba con số "đã thu" của đợt** | Cổng và Tổng quan trừ dần tổng đã thu theo thứ tự hạn (khoản thu không cần chọn đợt). Tab Tiền và khối Chứng từ chỉ cộng khoản thu **có chọn đợt**. Thu 10 tr không chọn đợt: tab Tiền "Cọc 20/30" (màu xám, như chưa đủ), cổng và Tổng quan coi Cọc đã đủ. Thu 45 tr chọn Cọc: "Cọc 65/30". | Một cách tính cho cả ba chỗ: dùng cách trừ dần của 262 / 290 để hiện "đã đủ / còn thiếu" từng đợt; khoản thu có chọn đợt chỉ là ghi chú. Hoặc bắt chọn đợt và chặn thu vượt đợt. | **NÊN SỬA** (gần CHẶN: kế toán và Sale gọi điện đòi khách số đã thu) | K2, K3. `299` `tien_du_an` (`'da_thu'` của đợt = `k.dot_id = d.id`); `290` CTE `dot`; `262` `thieu_thanh_toan`; `TabErp.jsx` dòng 102, `KhoiChungTu.jsx` dòng 389 |
| 6 | **Phát sinh có phí** trên deal và lịch thanh toán | Phát sinh +10 tr sinh hoá đơn riêng nhưng không vào đợt nào. Cổng giao hàng không đòi khoản này; đợt "Còn lại" vẫn 30 tr. | Ghi phát sinh có phí thì hỏi: "Cộng vào đợt nào?" (mặc định đợt cuối, theo KT14 đặc tả "phát sinh sau lắp cộng vào nợ đợt 2"). Giảm thì trừ đợt cuối chưa thu. | NÊN SỬA | P1 (tổng đợt vẫn 100 tr). `425` `ghi_phat_sinh` không đụng `ban_ghi_dot_tt` |
| 7 | **Huỷ thẳng hoá đơn của phát sinh** (nút Huỷ ở trang hoá đơn, không qua nút xoá phát sinh) | Được. Phát sinh vẫn nằm trong sổ, hiện số tiền kèm hoá đơn "huỷ". Trên thẻ Sản xuất: chi phí phát sinh của dự án **vẫn tính** sau khi huỷ, trong khi tổng phát sinh của thẻ (`tong_co_phi`) đã trừ. Hai số lệch. | Hoá đơn sinh từ phát sinh chỉ huỷ qua "xoá phát sinh" (chặn ở `doi_trang_thai_chung_tu`). `tien_du_an` lọc hoá đơn huỷ như `ds_phat_sinh_ban_ghi`. | NÊN SỬA | P5, X3. `299` `tien_du_an` (nguồn `phat_sinh` không xét `chung_tu.trang_thai`); `425` `ds_phat_sinh_ban_ghi` (`c.trang_thai is distinct from 'huy'`) |
| 8 | **Phát sinh có phí trên thẻ Sản xuất** ở công ty xưởng | Sinh **hoá đơn bán của công ty Xưởng**, không có khách, rồi nằm trong công nợ phải thu của Xưởng (một khoản phải thu không có người nợ). Cùng số đó lại được `tien_du_an` coi là **chi phí** của bên Bán. Một số tiền, hai bản chất. Quản đốc xưởng không tự ghi được (cần quyền xem tiền thẻ Sản xuất), nên thực tế chỉ quản trị ghi. Giảm trên thẻ Sản xuất chỉ ghi được khi thẻ đã có hoá đơn phát sinh. | Phát sinh trên thẻ Sản xuất / Lắp đặt là **chi phí**: không sinh hoá đơn bán; ghi vào sổ chi khi có (đặc tả Đợt 2), hoặc tạm thời chỉ lưu số tiền. Phải hỏi anh (mục 4, câu 3). | NÊN SỬA (cách ghi sổ cần anh chốt) | X1, X1b–c. `425` `ghi_phat_sinh` (luôn `insert into chung_tu … 'hoa_don'` khi có phí, theo `b.cong_ty_id`) |
| 9 | **Lãi gộp** ở tab Tiền | Kế toán bên Bán không xem được chi phí ở công ty khác (phí VC-LĐ, phát sinh xưởng: `bi_an`), nên lãi gộp **trống** dù số có trong hệ thống. Người xem được tất cả (quản trị) thì thấy lãi gộp **105,5 tr / 110 tr** "tạm tính", vì nguồn Đặt xưởng **luôn trống**: con số to, dễ đọc nhầm. Mua hàng của công ty Xưởng cũng bị tính vào chi phí bên Bán: khi có giá đặt xưởng sẽ **tính hai lần**. | Chưa có giá đặt xưởng thì **không hiện số lãi gộp**, chỉ hiện "Chưa có giá đặt xưởng". Kế toán bên Bán được xem tổng chi phí theo nguồn ở công ty khác (không xem chi tiết dòng). Chốt: chi phí bên Bán = giá đặt xưởng + phí VC-LĐ; mua hàng của xưởng là chi phí của xưởng. | NÊN SỬA | X5, X6. `299` `tien_du_an` (`values ('dat_xuong', 1)` không có dòng nào nối vào; `co_quyen_ban_ghi(…, 'xem_nhay_cam')` theo từng thẻ); `lib/duAnChiTiet.js` `laiGop` |
| 10 | **Tổng quan** khối Tiền so với màn Công nợ | Chỉ gộp deal **đã có thẻ Sản xuất / Lắp đặt** và không ở cột huỷ. Deal đã lập hoá đơn, đã thu cọc nhưng chưa bàn giao xưởng: không nằm trong "Còn phải thu" của Tổng quan. Deal huỷ mà đã thu cọc: biến khỏi Tổng quan. Màn Công nợ (`ds_chung_tu`) thì có. | Ghi rõ dưới số: "Chỉ dự án đã bàn giao xưởng". Thêm dòng "Deal huỷ còn tiền cọc chưa xử lý". | NÊN SỬA (chỉ đọc mã, chưa PGlite) | `290_tien_cac_du_an.sql` (`k.so_the > 0`, `coalesce(g.loai, '') <> 'huy'`) |
| 11 | **Ngày khoản thu** | Nhận ngày bất kỳ: 01/01/2030 ghi được. Không chặn ngày trước ngày hoá đơn. Khi có chốt kỳ, khoản thu ngày tương lai sẽ rơi vào kỳ chưa mở. | Chặn ngày sau hôm nay; cảnh báo ngày trước ngày hoá đơn. | NÊN SỬA | K5. `086` `ghi_khoan_thu` (`coalesce((p_du_lieu ->> 'ngay')::date, …)`) |
| 12 | **Khách chuyển dư** thật | Thu vượt số còn nợ bị chặn. Khách chuyển 31 tr cho đợt 30 tr thì kế toán chỉ ghi được 30 tr; 1 tr còn lại không có chỗ ghi. Ngược với lỗ 2: đi đường phát sinh giảm thì lại dư được mà không báo. | Một chỗ ghi "tiền khách gửi / trả dư" có lý do, hiện ở công nợ khách để cấn trừ hoặc hoàn. | NÊN SỬA (cần anh chốt cách ghi, mục 4 câu 2) | K4. `086` `ghi_khoan_thu` |
| 13 | **Không ai được báo về tiền** | Kế toán nhận 0 tin. Sale không nhận tin khi đợt quá hạn hay khi kế toán ghi thu. Đợt quá hạn chỉ hiện ở khối Tổng quan (`can_xu_ly`). Ghi đè cổng (C2 ở tranh luận) cũng không báo kế toán. | Đợt quá hạn N ngày: báo Sale phụ trách và người có quyền kế toán của công ty. Ghi đè cổng: báo cả kế toán. Không ghi số tiền trong tin gửi sang công ty khác. | NÊN SỬA | V4. Không thấy `gui_thong_bao` trong `086`, `290`, `262` (`ghi_de_cong_giao`) |
| 14 | **Hoá đơn đã thu vẫn sửa được** | `sua_chung_tu` cho sửa ngày, dòng hàng, chiết khấu của hoá đơn đã thu (chỉ chặn tổng mới < đã thu). Có nhật ký trước / sau. Chưa thử: hoá đơn giảm (âm) có sửa thành dương được không. | Hoá đơn đã có khoản thu: khoá sửa; sai thì huỷ và lập lại (hoặc hoá đơn điều chỉnh). | GHI CHÚ (chỉ đọc mã) | `254_sua_chung_tu.sql` dòng 10–30 |
| 15 | **Ghi chú phát sinh** người không quyền tiền đọc được | Ô ghi chú tự do. Sale gõ "báo giá 10tr" thì nhân viên tham gia (không quyền tiền) đọc được. Hàm che số tiền đúng, nhưng chữ tự do lọt. | Chữ mờ dưới ô: "Không ghi số tiền ở đây — người không có quyền tiền cũng đọc được". | GHI CHÚ | V1. `425` `ds_phat_sinh_ban_ghi` (`ghi_chu` trả cho mọi người xem thẻ) |
| 16 | **Kế toán không ghi được điều chỉnh giảm** | Vai kế toán có "xem tiền" + "chốt" nhưng không có "sửa thẻ" thì không ghi phát sinh giảm (cần cả hai). Giảm tiền thành việc của Sale. Kế toán chỉ huỷ được hoá đơn giảm (lỗ 7). Chưa có vai mẫu Kế toán. | Chốt ai được giảm tiền (mục 4 câu 1). Có vai mẫu Kế toán. | GHI CHÚ | P4 lần đầu chạy bằng kế toán: "Cần quyền sửa thẻ để ghi phát sinh". `425` `ghi_phat_sinh` |
| 17 | **Phải lập hoá đơn toàn bộ trước khi thu cọc** | Khoản thu chỉ gắn hoá đơn. Muốn ghi cọc thì phải chuyển báo giá → đơn → hoá đơn đủ 100%. "Hoá đơn" ở đây là chứng từ nội bộ, không phải hoá đơn GTGT, nhưng cùng tên dễ nhầm khi đối chiếu với phần mềm thuế. | Đổi chữ trên giao diện thành "Phiếu đề nghị thanh toán" hoặc ghi rõ "nội bộ". Hoặc cho thu cọc theo đơn hàng. Cần kế toán xác nhận. | GHI CHÚ | `086` (`khoan_thu.chung_tu_id` → hoá đơn); đặc tả KT16 |

**Đã kiểm, không thấy lỗ:**
- Người không quyền tiền, quản đốc xưởng, điều phối lắp: không lấy được số qua `tien_du_an`, `ds_chung_tu`, `ds_chung_tu_ban_ghi`, `tien_cac_du_an`, `chi_tiet_ban_ghi` (V1–V3).
  Lý do cổng ("đợt Cọc chưa thu đủ") không có số tiền. Thông báo của xưởng / lắp không có số tiền.
- Trợ lý AI: `congCu.js` gọi `chi_tiet_ban_ghi(…, p_khong_tien: true)` và `ds_phat_sinh` (không có số tiền). Không gọi hàm tiền nào. Còn đường chữ tự do (lỗ 15).
- Xuất CSV báo cáo: cột "Giá trị" chỉ có khi `xem_tien` (`BaoCaoToChuc.jsx` dòng 76, `BangNhom.jsx` dòng 15). Chỉ đọc mã.
- Giảm vượt số còn phải thu, giảm sau khi đã thu đủ: bị chặn đúng (P4).
- Thu vượt số còn nợ của một hoá đơn; huỷ hoá đơn đã thu: bị chặn (K4, K6).

## 3. Kế toán cần mà chưa có (đối chiếu `docs/modules/tai-chinh-ke-toan.md`)

| Cần | Hôm nay | Đặc tả nháp |
|---|---|---|
| Đối soát khoản thu chuyển khoản với sao kê | Không có cờ "đã khớp", không có mã giao dịch ngân hàng. Khoản thu không gắn quỹ / tài khoản | KT7, KT9 (Đợt 2) |
| Công nợ theo khách, tuổi nợ | Có số "còn nợ" theo khách (`192`), chưa có tuổi nợ, chưa thấy số **âm** (trả dư) được xử lý | KT4 |
| Xuất cho phần mềm kế toán thuế | Không có | KT15, Q-KT8 |
| Chốt kỳ | Không có; khoản thu ghi ngày bất kỳ (lỗ 11), hoá đơn sửa được sau khi thu (lỗ 14) | KT12 |
| Hoàn tiền / trả dư | Không có luồng (lỗ 2, 12) | KT3 |
| Sổ chi, phải trả xưởng / đơn vị lắp | Không có; phát sinh xưởng đang thành hoá đơn bán (lỗ 8) | KT5, KT6, Q-KT11 |
| Đảo khoản thu | Xoá cứng (lỗ 3) | KT2, Đợt 0 V1–V2 |
| Nhật ký đổi lịch thanh toán | Không có (lỗ 4) | **Chưa có trong đặc tả** — đề nghị thêm vào Đợt 0 |
| Một cách tính "đợt đã thu đủ" | Ba cách (lỗ 5) | **Chưa có trong đặc tả** |
| Phát sinh vào lịch thanh toán | Không (lỗ 6) | KT14 nói "phát sinh sau lắp cộng vào nợ đợt 2", chưa nói cách làm |

Đề nghị đặc tả thêm vào **Đợt 0** (vá cho đúng luật, không chờ duyệt đặc tả): lỗ 1 (đợt không hạn), lỗ 2 (thu vượt tổng deal), lỗ 4 (nhật ký lịch thanh toán).
Ba việc này nhỏ, chỉ siết, không đổi ai thấy gì.

## 4. Điểm muốn tranh luận với Sale, xưởng, đội lắp

1. **Với Sale — lịch thanh toán là của ai?** Kế toán: "Sale đổi hạn, đổi số đợt mà không để lại dấu là mở được cổng." Sale chắc sẽ nói: "Khách xin dời cọc thì tôi phải sửa ngay."
   Đề xuất: Sale vẫn sửa được, nhưng đợt đã tới hạn thì phải ghi lý do và báo kế toán; mọi lần sửa vào nhật ký.
2. **Với Sale — ai ghi khoản thu?** Hôm nay Sale vai nhân viên ghi và **xoá** được khoản thu (K7). Kế toán muốn: Sale ghi được (nhanh), chỉ kế toán đảo được, kế toán đánh dấu "đã khớp sao kê".
3. **Với Sale — phát sinh giảm.** Sale tự giảm không ai duyệt (G2 ở tranh luận). Kế toán thêm: giảm mà khách đã trả đủ hoặc sắp trả đủ thì thành tiền phải hoàn (lỗ 2). Giảm trên deal đã thu quá nửa nên cần kế toán xác nhận.
4. **Với xưởng — phát sinh trên thẻ Sản xuất là gì?** Xưởng ghi "làm lại cánh 5 tr" nghĩa là xưởng đòi bên Bán trả thêm, hay xưởng tự chịu? Hôm nay hệ thống lập thành **hoá đơn bán của xưởng không có khách** (lỗ 8).
   Kế toán cần biết ai trả ai để ghi phải trả xưởng. Xưởng cũng không tự ghi được vì không có quyền xem tiền thẻ của mình.
5. **Với đội lắp — cổng giao hàng.** Kế toán đồng ý C1, C2, L6. Thêm: deal nhập cọc từ Excel không có hạn đợt nên **không có cổng** (lỗ 1). Đội lắp sẽ thấy cổng "đạt" ở hầu hết đơn và tin rằng đã thu.
   Ghi đè cổng phải báo cả kế toán, không chỉ Sale.
6. **Với Sale và đội lắp — phí VC-LĐ.** Đội lắp đặt giá trị thẻ Lắp đặt là thành chi phí của dự án, nhưng kế toán bên Bán không xem được (X5). Ai chốt giá này, bên Bán có được xem tổng không?

## 5. Câu hỏi cho anh Hùng về cách ghi sổ

1. **Hoá đơn âm của 425 (phát sinh giảm).** Hôm nay: khách bớt hạng mục → một "hoá đơn" tổng âm riêng, hoá đơn cũ giữ nguyên. Ba cách:
   - (a) **Giữ hoá đơn âm** (như hôm nay) nhưng siết: thu vào hoá đơn gốc không được vượt tổng còn phải thu của cả deal (lỗ 2); chỉ huỷ qua xoá phát sinh (lỗ 7).
   - (b) **Hoá đơn điều chỉnh trỏ hoá đơn gốc**: hoá đơn âm có cột "điều chỉnh cho HD-…", và "còn nợ" của hoá đơn gốc trừ luôn phần điều chỉnh. Gần cách làm hoá đơn điều chỉnh giảm của hoá đơn điện tử (cần kế toán xác nhận thủ tục).
   - (c) **Sửa thẳng hoá đơn gốc** khi chưa thu đủ (đã có `sua_chung_tu`). Đơn giản nhưng mất dấu "khách bớt gì, lúc nào".
   Đề xuất: (b). Phương án giữ như cũ: (a) kèm hai vá siết.
   Kèm câu phụ: giảm tiền có cần người thứ hai duyệt không (Sale tự giảm, đang không ai duyệt)?
2. **Khách trả dư hoặc giảm sau khi đã thu đủ** (hoàn tiền): ghi khoản thu âm (KT3 đặc tả), hay giữ làm "tiền khách gửi" để cấn trừ đơn sau? Ai duyệt hoàn?
3. **Phát sinh trên thẻ Sản xuất / Lắp đặt** (xưởng, đội lắp là công ty khác): là **chi phí** của bên Bán (phải trả xưởng) hay **doanh thu** của xưởng? Hôm nay hệ thống ghi cả hai (lỗ 8).
   Đề xuất: chi phí bên Bán, ghi vào sổ chi khi có; không sinh hoá đơn bán. Đi cùng câu Q-KT11 (giá đặt xưởng).
4. **Lịch thanh toán**: có bắt mỗi đợt phải có hạn không? Đợt không hạn thì cổng coi hạn là ngày giao? Sửa đợt đã tới hạn cần ai?
5. **Cọc trước hoá đơn**: kế toán muốn ghi cọc vào **đơn hàng** hay vẫn lập "hoá đơn" nội bộ đủ 100% rồi thu dần? Chữ "Hoá đơn" có nên đổi để không nhầm với hoá đơn GTGT?
6. **Lãi gộp khi chưa có giá đặt xưởng**: hiện số "tạm tính" (hôm nay, dễ hiểu nhầm là lãi 96%) hay ẩn hẳn cho đến khi có giá đặt xưởng?

## 6. Bấm thật trên giao diện (03/12/2026, sau phần PGlite)

- **Ở đâu:** `http://localhost:4002`, máy chủ người dùng đã chạy sẵn. Địa chỉ 5174 và 5175 chỉ có trang đăng nhập.
  Phiên thử không tự chạy máy chủ và không nhập mật khẩu. Chưa kiểm 4002 chạy đúng commit `8972969` hay không.
  Dữ liệu ghi vào CSDL dev mà máy chủ đó nối tới.
- **Tài khoản:** "Thử Kế Toán", vai **Nhân viên**, công ty "Công ty Nhôm Kính Phúc Đạt". Không phải quản trị.
  Tài khoản này là **người phụ trách** deal thử, nên có quyền xem tiền và quyền chốt trên deal đó, giống một Sale.
  Kết quả dưới đây là góc nhìn "người phụ trách giữ tiền", chưa phải góc nhìn một kế toán xem deal của người khác.
- **Cách làm:** bấm tay các bước: tạo lead, gắn khách, chuyển Deal, đặt đợt, ghi hai khoản thu đầu, ghi khoản thu 70 tr, mở các màn để xem.
  **Gọi thẳng API** (đúng đường mà nút trên giao diện gọi, bằng phiên đăng nhập của tài khoản này) ở hai chỗ.
  Thứ nhất: dòng hàng → báo giá → đơn → hoá đơn, cho nhanh. Thứ hai: hai phát sinh, vì ô số tiền trên giao diện không nhận số tròn (lỗ G1 dưới đây).
- **Không làm:** không bàn giao Sản xuất, không lập kế hoạch lắp (các bước đó gửi tin cho người công ty khác). Vì vậy **chưa xem được cổng giao hàng** trên giao diện.
  Không đụng thẻ hay chứng từ nào có sẵn.

### 6.1 Thấy gì

| Bước | Màn | Thấy |
|---|---|---|
| Mở CRM | Kanban | Lead 0 · Deal 0 · Khách 0: vai Nhân viên không thấy deal của người khác. Kế toán thật cần vai riêng (Q-KT2) |
| Đặt 3 đợt | Khối Báo giá · Hoá đơn → Đợt thanh toán | Lưu được Cọc 30 tr hạn **02/12 (đã qua)**, Đợt 2 40 tr hạn 13/12, Còn lại 30 tr **không hạn**. Không hỏi gì, không cảnh báo hạn đã qua. Sau khi lưu: "Đặt cọc · hạn 02/12/2026 — 0 đ / 30.000.000 đ", **không có dấu quá hạn** |
| Thu 20 tr chọn Đặt cọc, rồi 10 tr không chọn đợt | Trang hoá đơn HD-00002 | Ô số tiền **điền sẵn toàn bộ số còn nợ** (100 tr, rồi 80 tr): bấm "Ghi khoản thu" ngay là ghi đủ. Dòng thu chỉ hiện "Chuyển khoản · ghi chú", **không hiện đợt** |
| Sau 30 tr | Tab **Vật tư – Tiền** | 100 / 30 / 70 (khớp). Bảng đợt: **"Đặt cọc — đã thu 20.000.000 đ"** dù đã thu 30 tr (lỗ 5, xác nhận) |
| Sau 30 tr | Tab **Điều khiển** | Tiền 100 / 30 / 70 (khớp). "Nhật ký gần đây": chỉ có tạo thẻ, sửa thẻ, chuyển cột. **Không có dòng nào** về báo giá, đơn, hoá đơn, đợt, khoản thu |
| Ghi phát sinh có phí 10.000.000 | Tab Phát sinh → "Ghi phát sinh" | **Không lưu được.** Trình duyệt báo "giá trị hợp lệ gần nhất là 9.999.001 và 10.000.001" (lỗ G1) |
| Phát sinh +10 tr, giảm 20 tr (qua API) | — | Ghi được. Tiền: doanh thu 90 / đã thu 30 / còn 60 |
| Mở lại HD-00002 | Trang hoá đơn | "**còn nợ 70.000.000 đ**", ô số tiền điền sẵn 70 tr. Không nhắc gì về khoản giảm 20 tr của deal. Bấm ghi: được |
| Sau đó | Tab **Vật tư – Tiền** | Doanh thu **90 tr**, đã thu **100 tr**, còn phải thu **−10.000.000 đ**, chữ đen thường, không cảnh báo. Đợt vẫn **20 / 0 / 0** dù đã thu 100 tr (lỗ 2 và lỗ 5, xác nhận) |
| Sau đó | **Công nợ** (`/modules/crm/debts`) | "Tổng phải thu **10.000.000 đ** · 1 hoá đơn còn nợ: HD-00003" (hoá đơn phát sinh). Thực tế khách đã **trả dư** 10 tr. Kế toán nhìn màn này sẽ **đòi thêm khách 10 tr** |
| Sau đó | **Tổng quan dự án** (`/du-an`) | 0 dự án, "Kế toán — Chờ thu tiền 0". Deal đã có hoá đơn và khoản thu nhưng chưa bàn giao xưởng thì không vào đây (lỗ 10, xác nhận) |
| — | Tờ in hoá đơn | Có dòng "Chứng từ nội bộ — không thay hoá đơn điện tử theo quy định thuế". Lỗ 17 nhẹ hơn: tờ in đã nói rõ, chỉ chữ "Hoá đơn" ở menu và danh sách còn dễ nhầm |
| — | Chi tiết thẻ CRM ở khung 1280 px | Khung chi tiết rộng hơn màn, phải cuộn ngang mới thấy nút "Chuyển Deal" và các tab bên phải. Chỉ ghi lại, chưa soi nguyên nhân |

### 6.2 Lỗ mới hoặc nặng hơn sau khi bấm thật

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|---|
| G1 | **Ô số tiền phát sinh** (có phí và giảm tiền) | `min="1" step="1000"` nên chỉ nhận 1, 1.001, 2.001…: **mọi số tròn nghìn bị trình duyệt chặn** (10.000.000 không lưu được). Người dùng phải gõ 10.000.001 hoặc bỏ cuộc. | `min="0"` hoặc bỏ `step` (như ô đợt thanh toán `min="0" step="1000"`). | **CHẶN** (thao tác bình thường không ghi được phát sinh có phí / giảm tiền) | Bấm thật. Mã `frontend/src/components/module/khoi/KhoiHanhTrinh.jsx` dòng 137 |
| G2 | Lỗ 2 trên **màn Công nợ** | Sau khi giảm 20 tr và thu đủ hoá đơn gốc, màn Công nợ vẫn báo khách **nợ 10 tr** (hoá đơn phát sinh). Thực tế khách **trả dư 10 tr**. Tab Tiền hiện −10 tr. Hai màn ngược dấu nhau. | Như lỗ 2. Thêm: Công nợ theo khách phải cộng cả hoá đơn giảm và khoản đã thu dư, không chỉ liệt kê hoá đơn dương còn nợ. | **CHẶN** (nâng từ lỗ 2: đòi nhầm tiền khách) | Bấm thật (bảng 6.1) |
| G3 | **Ô số tiền khoản thu điền sẵn** toàn bộ số còn nợ của hoá đơn | Một lần bấm là ghi đủ 100% hoá đơn. Ô này lấy số còn nợ của **một hoá đơn**, nên sau khi giảm tiền nó vẫn điền 70 tr thay vì 60 tr. | Để trống, hoặc điền số đợt kế tiếp chưa thu, và không vượt "còn phải thu" của deal. | NÊN SỬA | Bấm thật. Mã `pages/ChungTuChiTiet.jsx` dòng 90 (`so_tien: conNo`) |
| G4 | **Nhật ký gần đây** ở tab Điều khiển | Không có dòng nào về tiền: lập hoá đơn, ghi thu, sửa đợt. Bảng `nhat_ky` có ghi chứng từ và khoản thu (086), nhưng màn này không lấy. Sửa đợt thì không ghi ở đâu (lỗ 4). | Hiện dòng tiền cho người có quyền xem tiền (không kèm số cho người khác). | NÊN SỬA | Bấm thật (bảng 6.1) |
| G5 | **Đợt quá hạn** ngay khi đặt | Đặt hạn đã qua không cảnh báo. Sau khi lưu cũng không có chữ "quá hạn" ở khối Đợt thanh toán và tab Tiền. | Tô đỏ đợt quá hạn chưa thu đủ (theo cách trừ dần của 290). | GHI CHÚ | Bấm thật |

### 6.3 Thẻ và chứng từ [THỬ-KETOAN] đã tạo trên CSDL dev

Tất cả do tài khoản "Thử Kế Toán" tạo ngày 03/12/2026, công ty "Công ty Nhôm Kính Phúc Đạt". **Chưa xoá.** Dữ liệu thử được xoá thoải mái (CLAUDE.md mục 4).
Lưu ý: xoá khoản thu là xoá cứng (lỗ 3). Nên xoá cả thẻ #278 cùng lúc để không còn dữ liệu lẻ.

| Loại | Tên / số | Ghi chú |
|---|---|---|
| Khách | `[THỬ-KETOAN] Khách thử`, SĐT `0900000987` | Nguồn "Nhập tay" |
| Thẻ CRM | **#278** `[THỬ-KETOAN] Khách thử - 0900000987` | Tạo là lead, đã chuyển sang Deal, đang ở cột "Deal mới". Phụ trách: Thử Kế Toán. Khu vực TP.HCM. Giá trị 100 tr |
| Dòng hàng | `[THỬ-KETOAN] Tủ bếp`, 1 bộ × 100.000.000 | |
| Báo giá | **BG-00003 v1** | Chấp nhận |
| Đơn hàng | **DH-00002** | Mới |
| Hoá đơn | **HD-00002** 100.000.000 đ | Đã thu đủ (3 khoản thu) |
| Đợt thanh toán | Đặt cọc 30 tr (hạn 02/12/2026) · Đợt 2 40 tr (hạn 13/12/2026) · Còn lại 30 tr (không hạn) | |
| Khoản thu trên HD-00002 | 20 tr (đợt Đặt cọc) · 10 tr (không đợt) · 70 tr (không đợt) | Ghi chú đều bắt đầu bằng `[THỬ-KETOAN]` |
| Phát sinh có phí | +10.000.000 đ, loại "Kính có phí" → hoá đơn **HD-00003** (chưa thu) | Ghi chú `[THỬ-KETOAN] thêm kính, báo giá 10tr` |
| Phát sinh giảm | −20.000.000 đ → một hoá đơn điều chỉnh −20 tr (số kế tiếp sau HD-00003) | Lý do `[THỬ-KETOAN] khách bớt tủ kho` |

## 7. Sai lầm và tranh cãi (cố tình làm sai, 03/12/2026)

**Làm bằng PGlite, chưa bấm thật.** Kịch bản tạm `database/tests/zz_thu_ke_toan.test.sql` đã chạy rồi xoá; 183 migration, 0 lỗi, 51 bước.
Dựng như mục 0, thêm: **Xưởng 2** (quản đốc riêng), **Lắp B** (điều phối riêng), **Sale B** phụ trách **deal 2** (hoá đơn 50 tr).
Cột thứ hai của Lắp đặt bật cờ cổng giao hàng.
Ca 5 có một bước **đi tắt ở phần dựng dữ liệu**: đặt thẳng thẻ Sản xuất vào cột có cờ "Bàn giao Lắp đặt" (sửa thẳng bảng). Không đi tắt thì ghi đè cổng bị chặn "Lắp đặt tạm — xưởng chưa bàn giao".
Đếm tin báo và nhật ký bằng cách so danh sách id trước và sau mỗi ca. Không đếm theo giờ, vì `luc` và `tao_luc` lấy giờ bắt đầu giao dịch.

### 7.1 Từng ca

| Ca | Làm gì sai | Có chặn / cảnh báo? | Sửa được không, đường nào | Ai được báo | Nhật ký ghi gì | Sau khi sửa, các màn còn lệch? |
|---|---|---|---|---|---|---|
| **1a. Thu nhầm deal** | Kế toán ghi cọc 30 tr của khách A vào hoá đơn deal 2 (khách khác, Sale khác) | Không. Không so tên khách hay ghi chú. Deal 2 thành "đã thu 30 tr" | Chỉ có **xoá khoản thu** rồi ghi lại vào đúng hoá đơn. Không có hàm sửa hay chuyển khoản thu sang hoá đơn khác | **Không ai**: Sale A 0 tin, Sale B 0 tin | `INSERT {hoa_don}`, rồi `DELETE {hoa_don}`. **Không số tiền, không ngày, không hình thức** | Sau khi xoá và ghi lại: khớp. Nhưng trong lúc chờ phát hiện, cổng giao hàng của deal 2 có thể đã mở nhờ tiền của khách A |
| **1b. Thu nhầm số** | Ghi 3 tr thay vì 30 tr (chọn đợt Cọc) | Không | Xoá rồi ghi lại 30 tr. Không sửa tại chỗ | Không ai | Như 1a: hai dòng INSERT, một dòng DELETE, không số | Khớp sau khi sửa |
| **1c. Ghi trùng** | Ghi hai lần y hệt: 10 tr, chuyển khoản, cùng ngày, cùng ghi chú | **Không chặn, không cảnh báo trùng** | Xoá một dòng (xoá cứng) | Không ai | Hai dòng INSERT giống nhau | Trước khi phát hiện: đã thu tăng thêm 10 tr ở tab Tiền, Công nợ và cổng. Cổng có thể mở nhờ tiền ảo |
| **2a. Phát sinh có phí nhập nhầm** | Sale ghi 1 tr (đúng là 10 tr). Kế toán thu luôn 1 tr | Không | Không có hàm sửa phát sinh. **Kế toán không xoá được** ("Cần quyền sửa thẻ"). Sale xoá thì bị chặn "xoá khoản thu trước". Kế toán đi đường tắt **sửa hoá đơn 1 tr → 10 tr** (`sua_chung_tu`): **được** | Không ai | Hoá đơn: UPDATE có trước / sau, kể cả tổng tiền (tốt). Phát sinh: INSERT `{loai, co_phi}`, **không số tiền** | **Lệch**: hoá đơn 10 tr, sổ phát sinh vẫn **1 tr**. Tab Phát sinh và nguồn chi phí "phát sinh" đọc sổ, Công nợ đọc hoá đơn |
| **2b. Giảm vượt còn phải thu** | Sale giảm 999 tr | **Chặn**: "Giảm vượt số còn phải thu (còn 59.000.000 đ)… hoàn tiền — trình duyệt" | — | — | — | Không lệch. Nhưng lời báo bảo "trình duyệt" mà chưa có luồng nào để trình |
| **2c. Giảm sau khi đã thu đủ** | (đã thử ở P4, mục 1) | **Chặn** như 2b | Không có đường ghi hoàn tiền | — | — | Đi đường ngược (giảm trước, rồi thu đủ hoá đơn gốc) thì **lọt**: lỗ 2 và G2 |
| **3. Khách cãi đã đóng cọc** | Sale B ghi thu tiền mặt 20 tr, ghi chú "Khách đưa tiền mặt tại nhà", rồi **tự xoá** | Không. Sale vai nhân viên xoá được khoản thu do chính mình ghi | Kế toán tra danh sách khoản thu: **trống**. Dòng thời gian deal: **không có dòng nào** về thu tiền. Kế toán **không đọc được bảng nhật ký** (0 dòng, RLS). Chỉ quản trị đọc được | **Không ai** (kế toán, quản trị: 0 tin) | Quản trị thấy: `INSERT nguoi=Sale B {hoa_don}` và `DELETE nguoi=Sale B {hoa_don}`. Biết **ai** ghi rồi xoá, **không biết bao nhiêu tiền**, hình thức gì, ngày nào | Không còn dấu số tiền. Khách nói đúng hay sai, hệ thống đều không chứng minh được. Ai sửa: người có quyền "chốt" ghi lại, chỉ dựa vào lời khách / biên nhận giấy |
| **4a. Đổi đơn vị lắp sau khi có chi phí** | Lắp A đặt giá trị thẻ 1,5 tr. Quản trị ghi phát sinh 2 tr trên thẻ Lắp đặt. Sale đổi sang Lắp B | Không. Chỉ chặn khi đơn vị đã tiếp nhận hoặc đã có việc xong | Đổi được. **Thẻ chuyển nguyên sang Lắp B**, giữ giá trị 1,5 tr do Lắp A đặt | Điều phối Lắp A và Lắp B nhận tin. **Kế toán, quản trị: không** | Lý do đổi vào nhật ký thẻ (`app.ly_do`) | **Lệch**: phí VC-LĐ 1,5 tr vẫn tính, mà đó là giá của Lắp A. **Lắp B thấy giá của Lắp A**. Hoá đơn phát sinh 2 tr **vẫn đứng tên Lắp A**, gắn với thẻ nay thuộc Lắp B. **Lắp A không mở được thẻ nữa** để đòi tiền |
| **4b. Đổi xưởng sau khi có chi phí** | Quản trị ghi phát sinh 5 tr trên thẻ Sản xuất ở Xưởng 1. Sale đổi sang Xưởng 2 | Không | Đổi được, thẻ chuyển nguyên | Quản đốc Xưởng 1 và Xưởng 2 nhận tin. Kế toán: không | Như 4a | **Lệch**: chi phí phát sinh 5 tr vẫn tính vào dự án. Hoá đơn 5 tr **đứng tên Xưởng 1**, thẻ ở Xưởng 2. Lãi gộp không đổi (91,5 tr trước và sau), dù người phải trả tiền đã khác |
| **5. Ghi đè cổng giao hàng** | Cọc quá hạn chưa thu. Điều phối Lắp A kéo thẻ vào cột có cổng | **Chặn**: "Chưa qua cổng giao hàng… đợt Cọc chưa thu đủ. Người có quyền chốt ghi đè được". Ghi đè với lý do "Khách hứa chuyển khoản tối nay": **được** | — | **Sale 0 tin, kế toán 0 tin, quản trị 0 tin** | `ban_ghi UPDATE ly_do = "Ghi đè cổng giao hàng: Khách hứa chuyển khoản tối nay"` trên **thẻ Lắp đặt** | Kế toán **không mở được thẻ Lắp đặt** (công ty khác), không đọc được bảng nhật ký. Dòng thời gian của deal **không có** dòng ghi đè. Kế toán không có đường nào biết hàng đã đi khi chưa thu cọc |

### 7.2 Lỗ hổng mới từ vòng này

| # | Màn / tình huống | Thấy gì | Mong gì | Mức | Bằng chứng |
|---|---|---|---|---|---|
| S1 | **Nhật ký khoản thu không giữ số** (cả khi ghi, không chỉ khi xoá) | Dòng `INSERT` của khoản thu chỉ có `{hoa_don}`. Ghi thì không ghi số tiền, xoá thì mất dòng. Khách cãi đã đóng tiền: không tra được (ca 3) | Nhật ký giữ đủ: số tiền, ngày, hình thức, đợt, ghi chú, người ghi. Cùng việc với Đợt 0 V1–V2 của đặc tả (đảo thay xoá) | **CHẶN** (gộp vào lỗ 3, nặng hơn: ngay cả dòng ghi cũng không có số) | Ca 3, 1a. `086` `ghi_khoan_thu` (`sau = {hoa_don}`) |
| S2 | **Kế toán không có chỗ tra** | Kế toán (vai có xem tiền + chốt) không đọc được bảng nhật ký. Dòng thời gian của deal không có dòng nào về thu tiền, hoá đơn hay ghi đè cổng | Một màn "Sổ tiền của deal" cho người có quyền xem tiền: mọi lần lập / huỷ / sửa hoá đơn, ghi / xoá thu, sửa đợt, ghi đè cổng | NÊN SỬA (gần CHẶN với ca 3) | Ca 3, 5. C1.11, C3.4, C5.5, C5.7 |
| S3 | **Ghi trùng khoản thu** | Hai lần y hệt (số, ngày, hình thức, ghi chú) vẫn lưu cả hai | Cảnh báo "đã có khoản thu giống hệt hôm nay — vẫn ghi?" | NÊN SỬA | Ca 1c |
| S4 | **Sửa hoá đơn phát sinh lệch sổ phát sinh** | Kế toán sửa hoá đơn phát sinh 1 tr → 10 tr được. Sổ phát sinh vẫn 1 tr. Kế toán không xoá được phát sinh. Sale xoá thì bị chặn vì đã thu | Hoá đơn sinh từ phát sinh: khoá sửa ở `sua_chung_tu` (như đề nghị huỷ ở lỗ 7), hoặc sửa thì cập nhật sổ phát sinh theo. Có "sửa phát sinh" (số tiền, ghi chú) có lý do | NÊN SỬA | Ca 2a. `254` `sua_chung_tu` không kiểm `ban_ghi_phat_sinh.hoa_don_id` |
| S5 | **Đổi đơn vị lắp / đổi xưởng mang theo giá và hoá đơn của bên cũ** | Thẻ chuyển nguyên. Giá trị thẻ Lắp đặt (giá Lắp A) giữ nguyên, Lắp B thấy được. Hoá đơn phát sinh đứng tên bên cũ, bên cũ không mở được thẻ. Chi phí dự án không đổi. Kế toán không được báo | Khi đổi: xoá giá trị thẻ (bên mới báo giá lại); thẻ có phát sinh có phí thì bắt xử lý trước (hoặc giữ phát sinh ở bên cũ, ghi phải trả bên cũ); báo kế toán bên bán | **CHẶN** cho phần Lắp B thấy giá của Lắp A (giá giữa bên bán và Lắp A lộ sang công ty khác; nâng sau khi đội lắp phản biện, mục 7.3). NÊN SỬA cho phần hoá đơn mắc lại (cần anh chốt ai trả phát sinh của bên cũ) | Ca 4a, 4b. `402` `doi_don_vi_lap`, `295` `doi_ban_giao_sx` (không đụng `ban_ghi_nhay_cam`, `chung_tu`) |
| S6 | **Thu nhầm deal không có gì cảnh báo** | Không so khách, Sale hay ghi chú. Deal sai được tính "đã thu" ngay, có thể mở cổng giao hàng của deal sai | Trang hoá đơn hiện to tên khách, SĐT bốn số cuối ngay cạnh nút "Ghi khoản thu". Khoản thu lớn hơn đợt kế tiếp thì hỏi lại | NÊN SỬA | Ca 1a |
| S8 | **Xoá deal đã có hoá đơn và khoản thu** | Sale (vai nhân viên, quyền chốt) xoá deal được, chỉ cần lý do. Sau khi xoá, Sale mất quyền xem chứng từ của deal (403 "Cần quyền Xem giá trị tiền"). Khoản cọc khách đã trả **chỉ quản trị còn thấy**, kế toán và Sale đều không. Hàm chuyển công ty thì chặn thẻ có chứng từ, còn hàm xoá thì không | Chặn xoá thẻ khi còn hoá đơn chưa huỷ hoặc khoản thu; muốn bỏ deal thì đi đường huỷ / "đóng deal bỏ dở" (ca-10). Cùng ý Đợt 0 V3 của đặc tả Kế toán | **CHẶN** (thao tác bình thường làm khuất tiền khách) | Sale bấm thật trên dev: deal #286 (ca 2), cọc 40 tr. Mã `244_thao_tac_the.sql` `xoa_the` (không kiểm `chung_tu`), so với `chuyen_cong_ty_the` dòng 128 |
| S7 | **Ghi đè cổng: kế toán mù hoàn toàn** | Đã có ở C2 (Sale không được báo). Thêm: kế toán và quản trị cũng 0 tin; lý do chỉ nằm ở thẻ Lắp đặt mà kế toán không mở được | Báo Sale + người có quyền kế toán của công ty bán; dòng ghi đè hiện trên dòng thời gian của deal | **CHẶN** (giữ mức C2) | Ca 5. `262` `ghi_de_cong_giao` |

### 7.3 Tranh cãi đã gửi cho các vai (03/12/2026)

Đã nhắn ba phiên. **Cả ba đã trả lời** (ghi bên dưới).

- **Sale**:
  1. Sale ghi rồi tự xoá được khoản thu, nhật ký không giữ số. Kế toán đề nghị Sale không được xoá, chỉ kế toán đảo bút.
  2. Đổi xưởng / đơn vị lắp không báo kế toán; giá cũ đi theo.
  3. Kế toán có nên duyệt ghi đè cổng thay Sale không.
- **Xưởng**:
  1. Phát sinh 5 tr của Xưởng 1 đứng tên Xưởng 1 khi thẻ đã sang Xưởng 2: đòi ở đâu?
  2. Quản đốc không tự ghi được phát sinh có phí trên thẻ của mình.
  3. Phát sinh của xưởng là đòi thêm tiền bên bán hay xưởng tự chịu?
- **Đội lắp**:
  1. Ghi đè cổng không ai bên bán biết. Có chịu chờ kế toán duyệt lúc xe sắp chạy không?
  2. Lắp B thấy giá của Lắp A; hoá đơn 2 tr của Lắp A mắc lại ở thẻ Lắp A không còn mở được.

**Đội lắp trả lời** (họ cũng ghi vào `doi-lap.md`, bằng chứng lấy từ PGlite của phiên này):
- **Ghi đè cổng:** đội lắp **chịu chờ duyệt**, với hai điều kiện.
  (a) Cổng phải hiện sớm: bảng điều phối và lịch lắp gắn nhãn "chưa qua cổng" từ hôm trước (lỗ 7 của đội lắp, N17 ở tranh luận).
  (b) Có hạn trả lời, ví dụ trước giờ lấy hàng 2 tiếng. Hết hạn mà không ai duyệt thì **xe không chạy**.
  Đề xuất của đội lắp: điều phối chỉ "xin mở cổng" kèm lý do; Sale **hoặc** kế toán bên bán duyệt; mỗi lần mở báo cả hai.
- **Đổi đơn vị lắp:** Lắp B **không nên thấy** giá 1,5 tr của Lắp A. Đội lắp xếp CHẶN; kế toán đồng ý và đã nâng S5.
  Đổi đơn vị thì giá trị thẻ phải về trống. Hoá đơn 2 tr của Lắp A thì Lắp A không thu, không huỷ được nữa. Hai cách:
  - chặn đổi đơn vị khi còn phát sinh có phí chưa huỷ;
  - **không đổi tại chỗ**: kết thúc thẻ của Lắp A với lý do "chuyển đơn vị" (Lắp A giữ thẻ và hoá đơn của mình), lập thẻ mới cho Lắp B.
- **Đội lắp hỏi thêm:** phát sinh có phí trên thẻ Lắp đặt tạo hoá đơn ở công ty lắp, "chưa thu", không gắn khách, không tính vào cổng. "Kế toán thu hoá đơn này của ai?"

**Kế toán đáp:**
- **Quyền mở cổng ở bên bán.** Điều phối xin mở. Sale **hoặc** kế toán bên bán duyệt, ai bấm trước cũng được, để không tắc khi một người vắng. Mỗi lần mở báo cả hai.
  Đồng ý cả hai điều kiện của đội lắp: nhãn "chưa qua cổng" từ hôm trước, và hết hạn duyệt thì xe không chạy.
  Không cần kế toán xác nhận lại sau khi Sale đã duyệt. Nhưng lần mở phải hiện trên sổ tiền của deal (S2), để kế toán theo dõi khoản hứa trả.
- **Hoá đơn phát sinh trên thẻ Lắp đặt:** theo kế toán, đây là khoản Lắp A **đòi bên bán**, không phải đòi khách. Vì vậy không nên là "hoá đơn bán" không gắn khách như hôm nay (lỗ 8).
  Nó phải là phải trả của bên bán cho Lắp A (sổ chi, Đợt 2 của đặc tả). Nếu bên bán tính lại cho khách thì Sale ghi một phát sinh có phí riêng trên deal.
  Cần anh chốt (mục 5 câu 3).
- **Đổi đơn vị:** kế toán chọn cách **không đổi tại chỗ** (kết thúc thẻ cũ, lập thẻ mới). Mỗi đơn vị giữ thẻ, giá và hoá đơn của mình, sổ chi phí dự án không bị trộn.

**Xưởng trả lời:**
- **(a) Phát sinh 5 tr của Xưởng 1 sau khi đổi xưởng.** Xưởng 1 đòi bên bán nếu đã làm hoặc đã mua vật tư cho thẻ đó. Nhưng Xưởng 1 mất quyền mở thẻ ngay khi bị đổi, nên không còn chỗ để đòi hay xem lại.
  Muốn: đổi xưởng thì thẻ cũ **kết thúc** (cột "Huỷ lệnh", lý do "Sale đổi xưởng"), không chuyển, và Xưởng 1 vẫn xem được. Phát sinh và vật tư đã có ở thẻ cũ thành dòng "chi phí dở dang" để kế toán đối soát với bên bán.
  Đã có phát sinh có phí thì **chặn đổi**, hoặc bắt Sale xác nhận ai chịu.
- **(b) Quản đốc không muốn ghi số tiền** (không nên thấy giá bán). Xưởng muốn ghi "phát sinh có chi phí" bằng **chi phí nội bộ** (công + vật tư); bên bán quyết có tính khách hay không.
  Form của quản đốc đang hiện "Có phí" và "Giảm tiền" nhưng bị khoá. Xưởng muốn ẩn hẳn hai lựa chọn đó, thay bằng ô "chi phí xưởng ước tính".
- **(c) Ai chịu phát sinh: tuỳ bên gây ra.**
  - Khách đổi ý: bên bán đòi khách, xưởng đòi bên bán.
  - Sale đo sai: bên bán chịu, xưởng đòi bên bán.
  - Xưởng làm sai: xưởng tự chịu.
  Vì vậy phát sinh cần ô **"bên gây ra / bên chịu"**. Thêm một lỗi xưởng thấy trên dev: gia hạn theo phát sinh "Sự cố xưởng" thì hệ thống **tự ghi bên gây trễ = Khách**.
  **Kế toán đã kiểm mã: đúng.** `frontend/src/components/module/khoi/HopGiaHanPhatSinh.jsx` dòng 27 luôn gửi `ben_tre: 'khach'`. Mức NÊN SỬA: đổ lỗi sai cho khách, và làm lệch lý do gia hạn khi đòi tiền.

**Kế toán đáp xưởng:**
- Đồng ý cả ba ý. Cách "kết thúc thẻ cũ, lập thẻ mới" giống với cách kế toán đã chọn cho đổi đơn vị lắp, nên dùng chung một luật cho cả hai.
- Phát sinh trên thẻ Sản xuất / Lắp đặt nên ghi **chi phí nội bộ** (không phải giá bán, không sinh hoá đơn bán), kèm **bên gây ra / bên chịu**. Bên bán dùng ô này để quyết:
  - ghi phải trả xưởng;
  - và / hoặc ghi phát sinh có phí trên deal để tính khách.
- Chi phí nội bộ của xưởng là số nhạy cảm của công ty xưởng. Bên bán chỉ cần thấy **số xưởng đòi bên bán**, không cần thấy công và vật tư chi tiết. Hai số này nên tách.
  Đi cùng câu hỏi anh ở mục 5 câu 3 và Q-KT11 (giá đặt xưởng).

**Sale trả lời:**
1. **Chịu:** Sale ghi thu nhưng không xoá; sửa bằng đảo bút do kế toán làm.
   Đổi lại, kế toán **xác nhận khoản thu trong 24 giờ** để Sale báo khách. Sale thấy trạng thái "chờ kế toán xác nhận".
2. **Có:** đổi đơn vị lắp / đổi xưởng phải báo kế toán. Phí VC-LĐ cũ không tự đi theo; đơn vị mới báo giá lại, Sale duyệt.
   Sale thấy thêm trên dev: đổi xưởng thì chỉ xưởng được báo, và **nhật ký deal mà Sale xem được không có dòng đổi xưởng**.
3. **Có:** mở cổng giao hàng khi chưa đủ cọc nên do **kế toán duyệt**; Sale chỉ đề nghị.
- Sale thấy thêm trên dev:
  - Ghi phát sinh nhầm rồi xoá: hoá đơn chuyển "huỷ" (giữ dấu vết), số hoá đơn nhảy.
  - Phát sinh giảm lập hoá đơn **âm** ở trạng thái **"đã thu"**.
  - Ô số tiền phát sinh không nhận số tròn nghìn: trùng G1 ở mục 6.2.
- Sale hỏi: hoá đơn giảm "đã thu" có làm lệch sổ thu không?

**Kế toán đáp Sale:**
- **Đồng ý điểm 1.** "Xác nhận khoản thu" của kế toán chính là cờ "khớp sao kê" (KT9 đặc tả). Khoản thu chưa xác nhận thì vẫn tính đã thu, nhưng hiện nhãn "chờ kế toán xác nhận".
  Kế toán đề nghị thêm: cổng giao hàng chỉ tính khoản thu **tiền mặt** khi kế toán đã xác nhận. Lý do là ca 3: Sale ghi tiền mặt rồi xoá, không còn dấu.
- **Điểm 3 thay đổi so với đề xuất của đội lắp.** Kế toán duyệt, Sale đề nghị. Kế toán nhận, với điều kiện có **người thay khi kế toán vắng** (giám đốc công ty bán). Nếu không thì sẽ rơi vào trường hợp "hết hạn, xe không chạy" mà đội lắp đặt ra.
  Ba vai chưa thống nhất ai bấm duyệt (Sale hay kế toán): **cần anh chốt**, cùng câu D6 ở `tranh-luan.md`.
- **Hoá đơn giảm "đã thu":**
  - **Sổ thu (bảng khoản thu) không lệch.** Hoá đơn giảm không có khoản thu nào, nên tổng đã thu của deal, Công nợ và cổng đều không bị cộng sai.
  - **Lệch chỗ khác.** Lọc danh sách hoá đơn theo trạng thái "Đã thu" thì hoá đơn âm nằm chung với hoá đơn khách đã trả thật, và cộng tổng của nhóm đó bị trừ đi. Người đọc dễ hiểu là đã thu tiền.
  - Lỗi tiền thật của hoá đơn giảm là lỗ 2 / G2: hoá đơn gốc không trừ phần giảm, nên khách bị thu dư mà Công nợ vẫn báo còn nợ.
  - Đề nghị: hoá đơn giảm có trạng thái riêng "Điều chỉnh" và **trỏ hoá đơn gốc** (phương án (b), mục 5 câu 1). Số "còn nợ" của hoá đơn gốc trừ luôn phần giảm.

Lập trường kế toán:
- Tiền đã vào thì **không ai xoá**, chỉ đảo, và đảo phải có lý do.
- Mọi việc làm thay đổi tiền phải hiện ở một chỗ kế toán đọc được: thu, hoá đơn, đợt, ghi đè cổng, đổi đơn vị.
- Kế toán **không cần** quyền sửa thẻ, nhưng cần quyền **đọc** dấu vết tiền của mọi deal trong công ty.

## 8. Việc cần làm tiếp

- Bấm thật các ca ở mục 7 (thu nhầm deal, ghi trùng, sửa hoá đơn phát sinh, ghi đè cổng) khi có chuỗi deal → Sản xuất → Lắp đặt thử.
- Bấm lại bằng tài khoản **kế toán không phụ trách deal** (khi có vai Kế toán), bằng Sale, và một người không có quyền tiền, để chốt ai thấy gì.
- Xem cổng giao hàng trên giao diện: cần một chuỗi deal → Sản xuất → Lắp đặt thử ở công ty thử, để không gửi tin cho người thật.
- Thử bằng PGlite: sửa hoá đơn giảm (âm) thành dương bằng `sua_chung_tu` (lỗ 14); deal huỷ có cọc trong Tổng quan (lỗ 10).
- Đồng thời (hai người cùng thu một hoá đơn): `ghi_khoan_thu` có `for update` trên hoá đơn, nhưng thu vào hai hoá đơn khác nhau của cùng deal thì không khoá chung. Cần Postgres thật.
