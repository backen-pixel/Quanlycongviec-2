# QLCV-2 hiện có gì cho PM (Sale chủ deal)

Ghi chú nghiên cứu, chỉ đọc mã, lập 02/12/2026 trên nhánh `viec/pkmax-bit` (gồm phần chưa commit).
Nguồn là đường dẫn file trong repo `C:\Projects\Quanlycongviec-2`. Hàm SQL lấy thân ở file số lớn nhất (`create or replace` file sau đè file trước).

**Lưu ý chung về độ tin cậy:**
- Migration 291–299 và 400–404 đang là file **chưa commit** (`git status`: `??`). Chưa rõ đã áp lên CSDL dev hay chưa; ghi chú này không kiểm CSDL. — [git status database/](../../../../database/)
- "PM" trong ghi chú = người phụ trách deal CRM có quyền `crm.ban_giao` ở công ty của deal. Trong mã, nhiều chỗ chỉ xét quyền (`co_quyen_ban_ghi(deal, 'ban_giao')`), không xét "là phụ trách deal". — [402_sale_dieu_khien_lap_dat.sql](../../../../database/402_sale_dieu_khien_lap_dat.sql)
- Không ghi tên khách, SĐT, tên nhân viên từ dữ liệu dev.

---

## 1. Giao việc (việc mẫu, bộ việc, checklist, giám sát, cùng làm, việc chặn, Việc của tôi, giao việc nhóm, giao chéo)

### Takeaway
Khối việc trên thẻ rất đầy đủ (mẫu theo giai đoạn, bộ Lead/Deal, tuần tự, checklist, form, minh chứng, giám sát, cùng làm, việc chặn chuyển cột) và PM dùng trọn trên **deal**. Trên thẻ Sản xuất / Lắp đặt của công ty khác, PM **không** giao / sửa việc được (cần quyền sửa thẻ đó), trừ khi quản trị hệ sinh thái thêm PM làm thành viên chéo (282).

### Cited Findings
- **Lưu việc trên thẻ** `luu_viec_ban_ghi` (thân mới nhất ở 253; các đợt 061 → 180 → 215 → 240 → 241 → 242 → 245 → 253). Quyền: **sửa thẻ** (`co_quyen_ban_ghi(thẻ,'sua')`); 245 mở thêm: người làm / cùng làm được đổi trạng thái việc của mình (bắt đầu / xong / kết quả) dù không có quyền sửa thẻ. API: `POST /ban-ghi/:id/viec` và các route việc trong `banGhiKhoi.js` (`luu_viec_ban_ghi`, `ds_viec_ban_ghi`, `xoa_viec_ban_ghi`, `xep_viec`, `viec_chan`, `gan_bo_viec`, `bu_viec_mau`, `dem_viec_mau_thieu`). Giao diện: `frontend/src/components/module/khoi/KhoiViec.jsx`. — [245_phan_cong_phat_sinh.sql](../../../../database/245_phan_cong_phat_sinh.sql); [253_up_bao_gia_an_viec_lead.sql](../../../../database/253_up_bao_gia_an_viec_lead.sql); [banGhiKhoi.js](../../../../backend/src/routes/banGhiKhoi.js)
- **Việc mẫu / bộ việc theo giai đoạn**: `luu_viec_mau`, `luu_viec_bo`, `xoa_viec_mau`, `xoa_viec_bo` ở Cài đặt module (quản trị). 235: tạo thẻ hoặc thẻ thành Deal thì sinh **cả bộ** của mọi giai đoạn cùng loại (Lead hoặc Deal); việc của giai đoạn chưa tới ở trạng thái "chờ giai đoạn" (không hạn, không người, không báo, không vào Việc của tôi), tới giai đoạn thì kích hoạt: hạn = hôm nay + `han_ngay`, người làm = người đã đặt hoặc phụ trách. 253: thẻ sang Deal thì việc của Lead ẩn (không xoá). 291: bộ việc theo phân loại. Giao diện: `frontend/src/components/module/caiDat/TabViecMau.jsx`. — [235_bo_nhiem_vu_lead_deal.sql](../../../../database/235_bo_nhiem_vu_lead_deal.sql); [caiDatModule.js](../../../../backend/src/routes/caiDatModule.js)
- **Bộ tuần tự** (`module_viec_bo.tuan_tu`): trong mỗi giai đoạn chỉ việc đầu tiên chưa xong có hạn; việc sau "chờ lượt" tới khi việc trước xong (`mo_luot_viec`). — [240_viec_day_du.sql](../../../../database/240_viec_day_du.sql)
- **Checklist** trong việc (jsonb `{ten, xong}` + `nguoi_id`, `ghi_chu`, 242 thêm `uu_tien`, `tep`); `khoi_phuc_checklist`. **Form điền trên việc** (242): ≤ 60 trường, tích xong khi còn trường bắt buộc trống thì lỗi. **Minh chứng** (240 `can_minh_chung`, 241 `loai_tep`): phải có tệp / ghi kết quả mới tích xong. **Đánh giá** đủ / chưa đủ do phụ trách thẻ hoặc giám sát. — [240_viec_day_du.sql](../../../../database/240_viec_day_du.sql); [241_co_giai_doan_nhiem_vu.sql](../../../../database/241_co_giai_doan_nhiem_vu.sql); [242_form_viec.sql](../../../../database/242_form_viec.sql)
- **Người giám sát** (`giam_sat_id`, vào "tham gia", nhận thông báo khi việc xong) và **nhiều người cùng làm** (`ban_ghi_viec_nguoi`; cùng làm thấy ở Việc của tôi, được báo và nhắc hạn). — [240_viec_day_du.sql](../../../../database/240_viec_day_du.sql)
- **Việc chặn chuyển cột** (`chan_chuyen`, 180): việc phải xong thì thẻ mới tiến cột / sang thắng; lùi cột và sang huỷ không bị chặn. `chuyen_buoc` kiểm, lỗi liệt kê tên việc; `viec_chan(thẻ, giai đoạn đích)` cho giao diện hiện hộp việc chặn (240). — [180_viec_chan_giai_doan.sql](../../../../database/180_viec_chan_giai_doan.sql); [240_viec_day_du.sql](../../../../database/240_viec_day_du.sql)
- **Việc của tôi** `viec_cua_toi(p_cong_ty)` (thân mới nhất 253): việc chưa xong mà tôi là người làm / cùng làm, trên thẻ còn mở mọi module tôi xem được; bỏ việc chờ giai đoạn / chờ lượt. API `GET /theo-doi/viec-cua-toi`. Trợ lý AI có công cụ `viec_cua_toi`. — [189_viec_cua_toi.sql](../../../../database/189_viec_cua_toi.sql); [theoDoiModule.js](../../../../backend/src/routes/theoDoiModule.js); [congCu.js](../../../../backend/src/ai/congCu.js)
- **Giao việc nhóm** `ds_viec_nhom(p_cong_ty, p_module)` (255): mọi việc trên các thẻ của **một module ở một công ty**, quyền theo từng thẻ (chỉ thẻ người xem được). API `GET /theo-doi/viec-nhom`. Giao diện: `QuanLyPhatSinh.jsx` chế độ `che="viec"` (trang Giao việc: chọn thẻ → tên, người làm, hạn; xem theo người). — [255_giao_viec_crm.sql](../../../../database/255_giao_viec_crm.sql); [QuanLyPhatSinh.jsx](../../../../frontend/src/pages/QuanLyPhatSinh.jsx)
- **Giao việc chéo** `tao_viec_giao_cheo(thẻ nguồn, dữ liệu)` (170): tạo thẻ module "Không gian chung" **cùng công ty** + liên kết nguồn → thẻ mới. Quyền: xem được thẻ nguồn + `khong_gian_chung.tao`. Không phải giao việc sang công ty xưởng / lắp. API: route chung `POST /hanh-trinh/:id/<duong>` gọi hàm với `p_nguon`, `p_du_lieu`. — [170_module_kgc_su_kien_ke_hoach.sql](../../../../database/170_module_kgc_su_kien_ke_hoach.sql); [hanhTrinh.js](../../../../backend/src/routes/hanhTrinh.js)
- **Thành viên chéo công ty** (282): chỉ **quản trị hệ sinh thái** thêm được người công ty khác vào thẻ CRM / Sản xuất. Vai Tham gia / Chịu trách nhiệm = xem + sửa (việc, tệp, trường, nhãn, phát sinh); không tiền, không xoá / chốt / chuyển giai đoạn, không quyền riêng (`crm.ban_giao`…). Thẻ Lắp đặt **không** nằm trong 282. — [282_thanh_vien_cheo_cong_ty.sql](../../../../database/282_thanh_vien_cheo_cong_ty.sql)
- **Thành viên dự án của Sản xuất** (293): mỗi xưởng cài sẵn đội; khi CRM bàn giao, đội vào "tham gia" thẻ SX (CRM bỏ bớt được). Không thêm người xưởng vào deal. — [293_thanh_vien_du_an_sx.sql](../../../../database/293_thanh_vien_du_an_sx.sql)
- Kết quả chạy thử PGlite trong phiên (do người giao việc cung cấp, ghi chú này không chạy lại): PM giao việc và đổi hạn việc được trên deal; không giao / sửa việc trên thẻ SX / LĐ.

### Inferences
- PM chỉ giao việc trên thẻ SX / LĐ được khi quản trị HST thêm PM làm thành viên chéo thẻ SX; thẻ Lắp đặt không có đường này. Cách hiện tại phụ thuộc người khác, không theo vai "PM của deal".
- `ds_viec_nhom` gom theo một công ty + một module, nên PM không có một danh sách "mọi việc của mọi dự án của tôi qua các công ty".

### Gaps
- Chưa đọc thân `dat_han_buoc`, `luu_viec_mau` để ghi chính xác quyền quản trị (giả định là quản trị HST như các hàm cài đặt khác).
- Chưa kiểm giao diện nút "Giao việc" trên trang Dự án (tab Công việc ghi rõ "Chỉ đọc — thêm / sửa việc làm trong thẻ").

---

## 2. Phát sinh (ghi_phat_sinh, phân công phát sinh, trang quản lý, đơn phát sinh SX, phí → hoá đơn)

### Takeaway
Có hai loại "phát sinh": **sổ phát sinh** (có phí / không phí, có phí sinh hoá đơn) và **phân công phát sinh** (là một việc). PM làm cả hai trên deal; tạo **đơn phát sinh Sản xuất** từ deal được (296). Trang Quản lý phát sinh có cả chế độ Dự án (mọi module trong chuỗi), nhưng chỉ thấy việc trên thẻ mình xem được.

### Cited Findings
- **Sổ phát sinh** `ban_ghi_phat_sinh` + hàm ghi (130; người giao việc gọi là `ghi_phat_sinh`): loại, có phí / không phí, số tiền, ngày, ghi chú. Ghi cần "sửa"; **có phí** thêm `xem_nhay_cam` + `chot` → tự sinh **hoá đơn** (chứng từ 086, dòng "Phát sinh: …") vào công nợ deal. Đọc số tiền cần `xem_nhay_cam` (ghi nhật ký XEM). Xoá có phí: hoá đơn chưa thu → huỷ; đã thu → chặn. API: `GET/POST /hanh-trinh/:id/phat-sinh` (`ds_phat_sinh_ban_ghi`), `DELETE /hanh-trinh/phat-sinh/:id` (`xoa_phat_sinh`). — [130_hanh_trinh_phat_sinh.sql](../../../../database/130_hanh_trinh_phat_sinh.sql); [hanhTrinh.js](../../../../backend/src/routes/hanhTrinh.js)
- **Phân công phát sinh** (245): mỗi phân công là một `ban_ghi_viec` có `ps_nguon` (khach / loi_nv), `ps_khoi` (crm / san_xuat / lap_dat), `ps_khoi_loi`, `ps_loai_id`, `phong_ban_id`, trạng thái Chờ / Đang làm / Xong. Dùng lại người làm, cùng làm, giám sát, hạn giờ, minh chứng, nhắc hạn. Loại phát sinh có `han_ngay` gợi ý. Giao diện: `KhoiPhanCong.jsx`. — [245_phan_cong_phat_sinh.sql](../../../../database/245_phan_cong_phat_sinh.sql)
- **Trang Quản lý phát sinh** `ds_phat_sinh(p_cong_ty, p_module)` (248): mọi việc phát sinh trên thẻ người xem được, tối đa 1000; `duoc_doi` (sửa thẻ hoặc là người làm / cùng làm), `duoc_sua` (dời hạn = sửa thẻ). API `GET /theo-doi/phat-sinh`. Trang `QuanLyPhatSinh.jsx`: xem theo Hạn (kéo thả dời hạn), Trạng thái, Theo thẻ, Lịch, Theo người; chế độ `che="du_an"` (265) gom phát sinh mọi module trong chuỗi deal → SX → LĐ. — [248_quan_ly_phat_sinh.sql](../../../../database/248_quan_ly_phat_sinh.sql); [QuanLyPhatSinh.jsx](../../../../frontend/src/pages/QuanLyPhatSinh.jsx)
- **Đơn phát sinh Sản xuất** `tao_sx_con` (thân mới nhất 296): 274 tạo đơn con kiểu `phat_sinh` (cùng xưởng) hoặc `xuong_khac`; 275 đổi quyền sang `san_xuat.dat_xuong`; **296 nhận id deal**: Sale có `crm.ban_giao` của deal tạo được đơn **kiểu phat_sinh** cho thẻ SX của deal mà không cần quyền ở xưởng (NỚI đúng một việc); ngày lắp lấy theo deal. API trong `banGhi.js` (`tao_sx_con`); giao diện `HopSxCon.jsx`. — [274_lenh_san_xuat_con.sql](../../../../database/274_lenh_san_xuat_con.sql); [296_lo_don_that_qlcv1.sql](../../../../database/296_lo_don_that_qlcv1.sql); [banGhi.js](../../../../backend/src/routes/banGhi.js)
- **Tổng quan dự án — khối Phát sinh** (`tong_quan_erp.phat_sinh`: mo, qua_han, co_phi, loai[]) đếm trên cùng bộ việc của `ds_phat_sinh`. Giao diện `tongQuan/KhoiPhatSinh.jsx`. — [288_tong_quan_erp.sql](../../../../database/288_tong_quan_erp.sql)
- Trợ lý AI có công cụ đọc `phat_sinh_du_an` (gọi `ds_phat_sinh`, cả thẻ xưởng liên kết với deal). — [congCu.js](../../../../backend/src/ai/congCu.js)
- Còn thiếu (doc 25, đề xuất): C10 sự cố sau bán làm giảm tiền (trừ tiền, giảm giá); S6 đổi ngày lắp không tới thẻ Lắp đặt của đơn phát sinh (xa 3 bậc). — [docs/25](../../../../docs/25-con-thieu-crm-sx-ld-ai.md)

### Inferences
- PM tạo được đơn phát sinh SX nhưng **không** đặt xưởng khác (`xuong_khac`) từ deal; việc đó vẫn cần `san_xuat.dat_xuong` ở xưởng.
- Phát sinh có phí cần thêm `xem_nhay_cam` + `chot`; Sale không có hai quyền này thì chỉ ghi được phát sinh không phí.

### Gaps
- Chưa xác định tên chính xác hàm ghi sổ phát sinh (người giao việc gọi `ghi_phat_sinh`; script tìm hàm đã thấy tên này ở 130 nhưng không đọc thân).

---

## 3. Hạn / deadline (hạn cột, han_chot + gia hạn, hạn lùi từ ngày lắp, quy định 7 ngày, theo dõi hạn, hạn gốc)

### Takeaway
Có nhiều lớp hạn: hạn thẻ (`han_chot` + giờ), hạn giai đoạn (`han_ngay`), hạn lùi từ ngày lắp (`so_ngay_truoc_lap`), hạn việc kéo theo hạn cột (277), quy định 7 ngày (280). Gia hạn có lý do + bên gây trễ chỉ bắt nhập ở hộp sửa hạn chi tiết thẻ. **Hạn gốc bất biến chưa làm.** PM không gia hạn được thẻ SX / LĐ và không sửa hạn deal sau khi thắng.

### Cited Findings
- **Hạn giai đoạn** `module_buoc.han_ngay` (054) và **hạn lùi từ ngày lắp** `module_buoc.so_ngay_truoc_lap` (260): hạn thẻ ở giai đoạn = ngày lắp − số ngày; `dat_han_buoc` lưu (Cài đặt → Hạn xử lý; API `caiDatModule.js`). — [260_san_xuat_ban_giao.sql](../../../../database/260_san_xuat_ban_giao.sql); [caiDatModule.js](../../../../backend/src/routes/caiDatModule.js)
- **Hạn việc theo công đoạn** (277, chỉ trigger): việc bắt đầu chạy mà hạn sau hạn cột → kéo về hạn cột; đổi ngày lắp thì việc có hạn đúng bằng hạn cột cũ dời theo, hạn sửa tay giữ. — [277_han_viec_theo_cot.sql](../../../../database/277_han_viec_theo_cot.sql)
- **Cờ "Bắt đặt hạn khi vào"** (`bat_han`, 241): `chuyen_buoc` từ chối vào giai đoạn khi thẻ chưa có hạn. Hạn thẻ có giờ `han_gio`. — [241_co_giai_doan_nhiem_vu.sql](../../../../database/241_co_giai_doan_nhiem_vu.sql)
- **Gia hạn kèm lý do** (296): `sua_ban_ghi` nhận `ly_do` + `ben_tre` (khach / noi_bo / ben_thu_ba) khi `han_chot` đổi; nhật ký ghi "Gia hạn (bên): lý do". **Không bắt buộc ở SQL** (kéo thẻ / sửa hàng loạt vẫn chạy); chỉ hộp sửa hạn ở chi tiết thẻ bắt nhập. — [296_lo_don_that_qlcv1.sql](../../../../database/296_lo_don_that_qlcv1.sql)
- **Hạn gốc bất biến (cột `han_goc`) CHƯA làm**: 296 ghi rõ "thuộc bước Nội quy, tên cột còn đề xuất"; tìm `han_goc` trong `database/` chỉ thấy câu chú thích ở 296. Doc 25 C4 (P1) và câu Q-25.1 chờ anh quyết. — [296_lo_don_that_qlcv1.sql](../../../../database/296_lo_don_that_qlcv1.sql); [docs/25](../../../../docs/25-con-thieu-crm-sx-ld-ai.md)
- **Sửa thẻ đã kết thúc bị chặn**: `sua_ban_ghi` (296) báo "Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa" (luật B7 từ 048). Khớp kết quả PGlite: PM không sửa hạn deal sau khi thắng. — [296_lo_don_that_qlcv1.sql](../../../../database/296_lo_don_that_qlcv1.sql); [048_chuyen_cong_ty_va_khoa_the.sql](../../../../database/048_chuyen_cong_ty_va_khoa_the.sql)
- **Gia hạn thẻ SX / LĐ** đi qua `sua_ban_ghi` → cần quyền sửa thẻ đó; PM (khác công ty) không có. Không có nhánh `sale_dieu_khien_ld` trong `sua_ban_ghi`.
- **Ngày lắp** `dat_ngay_lap` (thân mới nhất 280): quyền `crm.ban_giao` trên deal (275); không ở quá khứ, không trước ngày lấy hàng (279); dời `ngay_xong_kh` của thẻ SX nếu đang đúng lắp cũ − 2 (280). **Ngày / giờ lấy hàng** `dat_ngay_giao`, `dat_gio_giao` (402): thêm Sale của deal gốc (`sale_dieu_khien_ld` = `crm.ban_giao` trên deal và không phải thành viên chéo); thẻ Lắp đặt đã kết thúc thì chặn; ngày lấy hàng không sau ngày lắp; 296 chặn ngày đã qua. API trong `banGhi.js`; giao diện `HopKeHoachSx.jsx`, `KhoiSanXuat.jsx`. — [280_quy_dinh_7_ngay.sql](../../../../database/280_quy_dinh_7_ngay.sql); [402_sale_dieu_khien_lap_dat.sql](../../../../database/402_sale_dieu_khien_lap_dat.sql)
- **Quy định 7 ngày** (280): lắp D, giao D−1, hoàn thiện D−3…D−2, gia công D−5…D−4 ⇒ ngày lắp sớm nhất = hôm nay + 6 khi bàn giao; ngày hoàn thành SX = ngày lắp − 2. Đổi ngày lắp **sau** bàn giao không chặn 7 ngày (chỉ giao diện báo). `tong_quan_erp.can_xu_ly` có dòng `chua_du_7_ngay`. — [280_quy_dinh_7_ngay.sql](../../../../database/280_quy_dinh_7_ngay.sql); [288_tong_quan_erp.sql](../../../../database/288_tong_quan_erp.sql)
- **Theo dõi hạn** `theo_doi_han(p_cong_ty, p_module, p_sap)` (082): thẻ đang mở người xem thấy, mốc = sớm hơn giữa `han_chot` và hạn giai đoạn. API `GET /theo-doi/han`; trang `ModuleTheoDoi.jsx` (tab Hạn nhóm theo phụ trách, tab Chăm sóc). Theo **một module một công ty**. — [082_theo_doi_han.sql](../../../../database/082_theo_doi_han.sql); [ModuleTheoDoi.jsx](../../../../frontend/src/pages/ModuleTheoDoi.jsx)
- **Đổi đơn vị lắp** `doi_don_vi_lap(deal, công ty mới, lý do)` (402): quyền `crm.ban_giao` của deal, không phải thành viên chéo; chỉ khi đơn vị lắp **chưa tiếp nhận**, chưa việc nào xong; đổi tại chỗ, báo hai bên, lịch hẹn dời theo. API `POST /hanh-trinh/:id/doi-lap-dat`. **Đổi xưởng / loại** `doi_ban_giao_sx` (295) khi chưa tiếp nhận: `POST /hanh-trinh/:id/doi-san-xuat`, giao diện `DoiXuongSx.jsx`. — [402_sale_dieu_khien_lap_dat.sql](../../../../database/402_sale_dieu_khien_lap_dat.sql); [hanhTrinh.js](../../../../backend/src/routes/hanhTrinh.js)

### Inferences
- Vì gia hạn không bắt lý do ở SQL và chưa có hạn gốc, chưa đo được "giữ lời" (hạn cam kết ban đầu so với thực tế).
- PM điều khiển được ngày (lắp, lấy hàng, giờ) từ deal, nhưng không điều khiển được hạn từng thẻ SX / LĐ; muốn dời hạn xưởng phải nhờ người của xưởng.

### Gaps
- Chưa đọc thân `dat_han_buoc` để biết ai được đặt hạn cột (giả định quản trị).
- Doc 25 S2: cột bắt đầu chưa đặt "số ngày trước lắp" thì hạn SX = hạn deal, chưa có cảnh báo ở Cài đặt.

---

## 4. Nhắc (nhac_han_crm, nhac_the, nhac_viec_phat_sinh, nhac_chuoi, @nhắc tên, báo cáo ngày)

### Takeaway
Nhắc tự động và nhắc tay đều có. Sau 404, PM **nhắc được thẻ SX / LĐ công ty khác** trong chuỗi deal của mình và **được báo** khi thẻ SX / LĐ quá hạn. Không có nhắc theo lịch tuỳ chỉnh, không có tóm tắt định kỳ.

### Cited Findings
- **Tự nhắc hạn** `nhac_han_crm()` (thân 404; thợ chạy nền gọi): thẻ đang mở có hạn hôm nay / ngày mai / quá hạn (trong 7 ngày) → phụ trách; việc chưa xong → người làm (+ cùng làm, 240); thẻ cần chăm sóc. 404 mở rộng sang thẻ **Sản xuất / Lắp đặt**, và thẻ SX / LĐ quá hạn thì báo thêm **phụ trách deal gốc** (loại `pm_the_qua_han`, mỗi thẻ một lần mỗi hạn, chỉ tên thẻ + ngày). Chống trùng bằng `nhac_da_gui`. — [185_nhac_han_crm.sql](../../../../database/185_nhac_han_crm.sql); [404_pm_nhac_chuoi.sql](../../../../database/404_pm_nhac_chuoi.sql)
- **Nhắc tay nhiều thẻ** `nhac_the(p_ids)` (186): phải xem được mọi thẻ đã chọn, tối đa 100, bỏ thẻ chưa giao / thẻ mình phụ trách. API `POST /theo-doi/nhac`; nút ở `ModuleTheoDoi.jsx`. — [186_nhac_the_thu_cong.sql](../../../../database/186_nhac_the_thu_cong.sql); [theoDoiModule.js](../../../../backend/src/routes/theoDoiModule.js)
- **Nhắc việc** `nhac_viec_phat_sinh(p_viec)` (248, thân 255): báo người làm + cùng làm, mỗi người tối đa 1 lần / 10 phút cho cùng việc; 255 mở cho mọi việc (không chỉ phát sinh). API `POST /theo-doi/phat-sinh/:viec/nhac`; nút ở `QuanLyPhatSinh.jsx`. — [248_quan_ly_phat_sinh.sql](../../../../database/248_quan_ly_phat_sinh.sql); [255_giao_viec_crm.sql](../../../../database/255_giao_viec_crm.sql)
- **Nhắc chuỗi** `nhac_chuoi(thẻ, lời nhắn)` (404): người xem được thẻ, **hoặc** Sale của deal gốc (`sale_dieu_khien_ld`: `crm.ban_giao`, không phải thành viên chéo) gửi thông báo cho phụ trách thẻ SX / LĐ / deal; lời nhắn ≤ 300 ký tự; tin chỉ có tên người nhắc, tên dự án, tên thẻ, hạn, lời nhắn. Thẻ chưa có phụ trách thì báo lỗi. Không chặn bấm liên tục (ghi `shortcut`). API trong `banGhi.js`; giao diện `components/duAn/HopNhac.jsx` (nút `NutNhac` dùng ở `CanXuLy.jsx` và `chiTiet/DaiGiaiDoan.jsx`). — [404_pm_nhac_chuoi.sql](../../../../database/404_pm_nhac_chuoi.sql); [banGhi.js](../../../../backend/src/routes/banGhi.js)
- **@nhắc tên trong bình luận** (188): `binh_luan_ban_ghi(p_id, p_noi_dung, p_nhac)`; gợi ý `nguoi_nhac_ban_ghi` = người **trong công ty của thẻ** xem được thẻ; ≤ 20 người, mỗi người một thông báo. — [188_nhac_ten_binh_luan.sql](../../../../database/188_nhac_ten_binh_luan.sql)
- **Báo cáo ngày** (267): nhắc chưa nộp 15 phút sau giờ chốt (`bcn_nhac_chua_nop`), chốt số CRM cuối ngày, khối "7 ngày qua". API `baoCaoNgay.js`; trang `BaoCaoNgay.jsx`. Đây là báo cáo cá nhân, không theo dự án. — [267_bao_cao_ngay_nhac_chot.sql](../../../../database/267_bao_cao_ngay_nhac_chot.sql); [baoCaoNgay.js](../../../../backend/src/routes/baoCaoNgay.js)

### Inferences
- @nhắc tên chỉ gợi ý người trong công ty của thẻ, nên PM bình luận trên deal không @ được người xưởng (khác công ty); muốn gọi người xưởng phải dùng `nhac_chuoi`.
- Báo PM khi thẻ SX / LĐ quá hạn có; báo PM **trước** hạn (sắp hạn) cho thẻ SX / LĐ thì chưa thấy (404 chỉ thêm nhánh quá hạn cho PM).

### Gaps
- Doc 25 L3: thẻ Lắp đặt chưa ai tiếp nhận lâu → chưa nhắc. A7: tóm tắt định kỳ cho quản lý chưa có.

---

## 5. Theo dõi (Tổng quan dự án, Cần xử lý hôm nay, Dự án của tôi, chi tiết dự án, lịch lắp tuần, KPI, báo cáo)

### Takeaway
PM có trang **Tổng quan dự án** (7 chặng, dự báo trễ, Cần xử lý hôm nay, lọc "Của tôi") và **Chi tiết dự án** gom chuỗi deal → SX → LĐ, cộng 5 giai đoạn tóm tắt (403). Các trang này **chỉ đọc**; mọi thao tác vẫn phải mở thẻ, trừ hộp Kế hoạch SX & VC/LĐ và nút Nhắc. Việc / tệp / nhật ký của thẻ công ty khác không hiện.

### Cited Findings
- **Danh sách dự án** `ds_du_an(p_cong_ty)` (thân 287; 266 → 284 → 287): deal xem được có thẻ liên kết, hoặc deal đã chốt chưa bàn giao (287); mỗi dự án có `tien_do`, `chang`, `han_dang_chay`, `du_bao` (tre / nguy_co / dung / chua_han) (284), `chang7` (cho_ban_giao → cho_xuong_nhan → san_xuat → cho_giao → giao_lap → cho_thu_tien → xong), `cho_tu_luc`, tên xưởng / đội lắp (287). Ngưỡng theo công ty `nguong_du_an`, ghi bằng `dat_cau_hinh_du_an` (chỉ quản trị HST). Tiền: không số nào; `cho_thu_tien` chỉ người có `xem_nhay_cam` thấy. API `GET /theo-doi/du-an`; trang `DuAnTongQuan.jsx`. — [287_tong_quan_du_an_moi.sql](../../../../database/287_tong_quan_du_an_moi.sql); [284_du_an_du_bao.sql](../../../../database/284_du_an_du_bao.sql); [DuAnTongQuan.jsx](../../../../frontend/src/pages/DuAnTongQuan.jsx)
- **Cần xử lý hôm nay** `du_an_can_xu_ly(p_cong_ty)` (287): tối đa 100 dòng, 6 loại: tre · phat_sinh_qua_han · chot_chua_ban_giao · xuong_chua_nhan · sx_xong_chua_co_doi_lap · nguy_co. API `GET /theo-doi/du-an/can-xu-ly`; giao diện `components/duAn/CanXuLy.jsx` (có nút Nhắc 404). `tong_quan_erp` thêm dòng `cong_giao_chan`, `chua_du_7_ngay`. — [287_tong_quan_du_an_moi.sql](../../../../database/287_tong_quan_du_an_moi.sql); [288_tong_quan_erp.sql](../../../../database/288_tong_quan_erp.sql)
- **Dự án của tôi**: nút "Của tôi" và `/du-an?cua_toi=1` lọc **phụ trách deal = mình** — lọc ở giao diện theo **họ tên** (`toi.nhan_vien.ho_ten`), không phải hàm SQL riêng; dòng dự án hiện "việc tiếp theo của Sale" (docs/26 M3, `lib/duAn.js`). — [DuAnTongQuan.jsx](../../../../frontend/src/pages/DuAnTongQuan.jsx); [lib/duAn.js](../../../../frontend/src/lib/duAn.js)
- **Số ERP theo dự án** `tong_quan_erp(p_cong_ty)` (288): Sản xuất (chờ nhận, đang làm, trễ, xong tuần, đơn con mở, từng xưởng tải 14 ngày), Giao – lắp (lấy hôm nay / mai, lắp tuần, cổng chặn, chờ xưởng, chờ nghiệm thu, từng đội), Phát sinh, lịch 35 ngày. API `duAnErp.js`; khối `components/duAn/tongQuan/*` (KhoiSanXuat, KhoiGiaoLap, KhoiVatTu, KhoiTien, KhoiPhatSinh, LichTong). — [288_tong_quan_erp.sql](../../../../database/288_tong_quan_erp.sql); [duAnErp.js](../../../../backend/src/routes/duAnErp.js)
- **Chi tiết dự án** `chi_tiet_du_an(p_deal)` (285): gọi được khi xem được deal hoặc một thẻ trong chuỗi; `viec[]`, `tep[]`, `phat_sinh[]`, `thanh_vien[]`, `lich_su[]` **chỉ** từ thẻ `co_quyen_ban_ghi(thẻ,'xem')`; thẻ khác chỉ tóm tắt (`mo_duoc = false`). Không tiền (tiền ở `tien_du_an` 286, tab Tiền theo quyền xem tiền). API `GET /du-an/:deal`, `/du-an/:deal/tien`, `/du-an/:deal/giai-doan`. Trang `DuAnChiTiet.jsx`: các tab Tổng quan, Tiến độ, Công việc, Phát sinh, ERP (Vật tư – Mua hàng), Tiền, Khác; "Chỉ đọc: mọi thao tác làm trong thẻ; riêng Kế hoạch SX & VC/LĐ mở hộp sẵn có". — [285_chi_tiet_du_an.sql](../../../../database/285_chi_tiet_du_an.sql); [duAn.js](../../../../backend/src/routes/duAn.js); [DuAnChiTiet.jsx](../../../../frontend/src/pages/DuAnChiTiet.jsx); [TabCongViec.jsx](../../../../frontend/src/components/duAn/chiTiet/TabCongViec.jsx)
- **5 giai đoạn tóm tắt** (403): `module.ten_giai_doan_tt` (5 tên, mặc định theo loại: CRM Tiếp nhận / Tư vấn / Thiết kế – báo giá / Chốt – cọc / Khách; SX Tiếp nhận / Chuẩn bị / Gia công / Kiểm tra – đóng gói / Xong; LĐ Tiếp nhận / Lên lịch / Vận chuyển / Lắp / Nghiệm thu), cờ `module_buoc.giai_doan_tt`; `luu_giai_doan_tt` chỉ quản trị HST; `giai_doan_du_an(deal)` trả giai đoạn của mỗi thẻ trong chuỗi, cột thật chỉ khi xem được thẻ. Giao diện `chiTiet/DaiGiaiDoan.jsx`, Cài đặt `TabGiaiDoanTt.jsx`. — [403_giai_doan_tom_tat.sql](../../../../database/403_giai_doan_tom_tat.sql)
- **Hành trình thẻ** `hanh_trinh_ban_ghi(id)` (thân 294): các thẻ đi ra từ deal qua liên kết (≤ 4 bước), giai đoạn, hạn, phụ trách; không tiền. `tom_tat_the` (thân 281) thêm công ty, ngày lắp, ngày giao, đã tiếp nhận. API `GET /hanh-trinh/:id`. — [130_hanh_trinh_phat_sinh.sql](../../../../database/130_hanh_trinh_phat_sinh.sql); [270_ke_hoach_sx_ld.sql](../../../../database/270_ke_hoach_sx_ld.sql)
- **Kế hoạch SX & VC/LĐ** (hộp trên deal, `HopKeHoachSx.jsx`): `tao_the_san_xuat` (bàn giao xưởng, 7 ngày, đội xưởng 293), `ke_hoach_ldvc` (chọn đơn vị lắp + ngày lấy hàng), `lich_ke_hoach` (chỉ số đếm lịch kín xưởng / đội, ≤ 62 ngày), `ds_cong_ty_xuong`; quyền `crm.ban_giao`. Chỉ bàn giao khi deal đã chốt (279). — [hanhTrinh.js](../../../../backend/src/routes/hanhTrinh.js); [278_lich_ke_hoach.sql](../../../../database/278_lich_ke_hoach.sql); [279_dieu_kien_ke_hoach.sql](../../../../database/279_dieu_kien_ke_hoach.sql)
- **Lịch lắp tuần** `LichLapTuan.jsx` (262, 298): module Lắp đặt **của công ty đang chọn**, 7 ngày, lọc người, xuất CSV, dữ liệu `tra_lap_dat` (quyền như Kanban). — [LichLapTuan.jsx](../../../../frontend/src/pages/LichLapTuan.jsx)
- **KPI** (`kpiModule.js`, migration 100): quy tắc điểm, xếp hạng người / khu vực theo tháng, scorecard. **Báo cáo module** (`baoCaoModule.js`, 053 + 160): tổng, theo người / khu vực / nguồn / giai đoạn; doanh thu theo cờ giai đoạn (241). Đây là báo cáo bán hàng, không phải báo cáo tiến độ dự án. — [kpiModule.js](../../../../backend/src/routes/kpiModule.js); [baoCaoModule.js](../../../../backend/src/routes/baoCaoModule.js)
- **Kế hoạch tuần phòng ban** `KeHoachTuan.jsx` (module ke_hoach 170): bảng tuần + Gantt theo ngày cho đầu việc phòng ban; không gắn dự án / deal. — [KeHoachTuan.jsx](../../../../frontend/src/pages/KeHoachTuan.jsx)

### Inferences
- "Dự án của tôi" lọc theo họ tên ở giao diện nên hai người trùng tên sẽ lẫn; không có hàm SQL "dự án tôi phụ trách" (nhưng không lộ thêm dữ liệu vì danh sách gốc đã lọc quyền).
- Không có Gantt / biểu đồ đường găng cho dự án; lịch tổng 35 ngày chỉ là số đếm theo ngày.
- PM không thấy danh sách việc của xưởng trên trang Dự án (đúng với kết quả PGlite), vì `chi_tiet_du_an` chỉ trả việc của thẻ mình xem được; chỉ thấy tiến độ tóm tắt (giai đoạn, hạn, đã tiếp nhận).

### Gaps
- Chưa có trang "Hành trình khách" qua nhiều dự án (docs/26 M1, mới có bản vẽ Stitch). Bảng điều khiển của Sale gom một chỗ (M2, M4) mới là kế hoạch giao diện.
- Doc 25 L1: ngày lắp thực tế và kết quả nghiệm thu (ảnh, biên bản, khách ký) chưa có.

---

## 6. Đa công ty (thành viên chéo, tóm tắt thẻ, PM thấy / không thấy gì)

### Takeaway
Nguyên tắc: PM thấy thẻ SX / LĐ công ty khác **ở mức tóm tắt** (giai đoạn, hạn, phụ trách, công ty, ngày lắp / giao, đã tiếp nhận). Quyền thao tác chéo của PM được mở **từng việc một** qua `crm.ban_giao` trên deal: ngày lắp, ngày / giờ lấy hàng, đổi đơn vị lắp, đổi xưởng (chưa tiếp nhận), đơn phát sinh SX, nhắc chuỗi.

### Cited Findings
- `tom_tat_the` (thân 281) và cạnh liên kết `nguon_duoc_xem = 'tom_tat'`: thẻ đích công ty khác hiện tóm tắt, không tiền, không SĐT. — [270_ke_hoach_sx_ld.sql](../../../../database/270_ke_hoach_sx_ld.sql); [130_hanh_trinh_phat_sinh.sql](../../../../database/130_hanh_trinh_phat_sinh.sql)
- `sale_dieu_khien_ld(thẻ LĐ)` (402) = `co_quyen_ban_ghi(deal gốc,'ban_giao')` và không phải thành viên chéo của deal; dùng ở `dat_ngay_giao`, `dat_gio_giao` (402), `nhac_chuoi` (404). `the_deal_goc` (262) tìm deal gốc. — [402_sale_dieu_khien_lap_dat.sql](../../../../database/402_sale_dieu_khien_lap_dat.sql); [404_pm_nhac_chuoi.sql](../../../../database/404_pm_nhac_chuoi.sql)
- Quyền `crm.ban_giao` "Bàn giao Sản xuất / Lắp đặt" (275) chép vai trò + phạm vi từ `crm.sua` lúc tạo; mô tả (400): lập kế hoạch SX & VC/LĐ, bàn giao xưởng, đổi ngày lắp, chọn đơn vị lắp + ngày giờ lấy hàng, chia sẻ tài liệu deal cho xưởng. — [275_quyen_erp.sql](../../../../database/275_quyen_erp.sql); [400_mo_ta_quyen_291_299.sql](../../../../database/400_mo_ta_quyen_291_299.sql)
- Thành viên chéo (282): chỉ quản trị HST thêm; chỉ thẻ CRM / Sản xuất; `.sua` của thành viên chéo không gồm nhắn khách, sửa khách, yêu cầu vật tư, bàn giao Lắp đặt. — [282_thanh_vien_cheo_cong_ty.sql](../../../../database/282_thanh_vien_cheo_cong_ty.sql)
- `lich_ke_hoach` (278) cho xem **số đếm** lịch kín của xưởng / đội công ty khác (không tên, không khách). — [278_lich_ke_hoach.sql](../../../../database/278_lich_ke_hoach.sql)
- `thong_tin_lenh` (274) cho thẻ SX / LĐ thấy deal gốc (số, tên, Sale phụ trách, công ty), không tiền, không SĐT — chiều ngược lại (xưởng thấy PM là ai). — [274_lenh_san_xuat_con.sql](../../../../database/274_lenh_san_xuat_con.sql)

### Inferences
- Bảng "PM làm được / không làm được trên thẻ công ty khác" (tổng hợp từ các hàm trên + kết quả PGlite do người giao việc cung cấp):
  - Làm được (cần `crm.ban_giao` trên deal): bàn giao xưởng, đổi xưởng / loại khi chưa tiếp nhận, đổi ngày lắp, đổi ngày / giờ lấy hàng (thẻ LĐ chưa kết thúc), đổi đơn vị lắp khi chưa tiếp nhận, tạo đơn phát sinh SX, nhắc phụ trách thẻ SX / LĐ, được báo khi thẻ SX / LĐ quá hạn.
  - Không làm được: giao / sửa việc trên thẻ SX / LĐ; gia hạn thẻ SX / LĐ; chuyển cột thẻ SX / LĐ; xem việc / tệp / nhật ký thẻ SX / LĐ; đặt xưởng khác; @nhắc người xưởng trong bình luận.

### Gaps
- Chưa kiểm test chéo công ty của 402 / 404 trong `database/tests/` (có hay không, đạt hay không).

---

## 7. Trợ lý AI / MCP

### Takeaway
Trợ lý AI và MCP dùng chung bộ công cụ **chỉ đọc**, đi qua quyền người dùng (RLS). Có công cụ dự án / phát sinh / sản xuất / lắp đặt, nhưng **chưa có công cụ CRM** và **không có công cụ ghi** (không giao việc, không nhắc thay PM).

### Cited Findings
- Công cụ trong `backend/src/ai/congCu.js`: `tim_nhan_vien`, `viec_cua_toi`, `tim_viec`, `lich_vang`, `phep_cua_toi`, `viec_cho_toi_duyet`, `co_cau_to_chuc`, `huong_dan`, `viec_dang_mo` (chi tiết thẻ đang mở trên màn hình), `the_san_xuat`, `xuong_tre_han` (thẻ SX quá hạn / tới hạn 2 ngày + việc đang chặn), `lich_lap` (`tra_lap_dat`), `ke_hoach_xuong`, `ton_kho`, `vat_tu_cho`, `phat_sinh_du_an` (`ds_phat_sinh`), `du_an` (`ds_du_an`, lọc trễ / đã xong). — [congCu.js](../../../../backend/src/ai/congCu.js)
- Doc 25: MCP QLCV-2 đăng nhập OAuth theo người, chỉ đọc, 19 công cụ dùng chung trợ lý; không lương, tiền, SĐT, CCCD; **chưa có công cụ CRM** (M1, M2 P1). Trợ lý: nút tóm tắt / soạn bình luận chỉ điền ô. Công cụ ghi có xác nhận (A4) chờ quyết Q2; gợi ý ngày lắp khả thi / việc nên làm / deal nguy cơ (A5) để sau. — [docs/25](../../../../docs/25-con-thieu-crm-sx-ld-ai.md)

### Inferences
- PM hỏi được trợ lý "dự án nào trễ", "xưởng nào trễ hạn", "lịch lắp tuần này", "phát sinh quá hạn", nhưng không hỏi được về deal / phễu CRM và không nhờ trợ lý làm thay việc nào.

### Gaps
- Doc 25 ghi "19 công cụ" (MCP) và "17 công cụ đọc" (trợ lý); danh sách `name:` trong `congCu.js` đếm được 17 — chưa đối chiếu hai con số này.
- Chưa đọc `backend/src/ai/huongDan.js` và đường MCP (`oauth.js`) chi tiết.

---

## 8. Danh sách khoảng trống cho PM (tổng hợp)

### Takeaway
Khoảng trống lớn nhất: PM không giao việc / gia hạn trên thẻ SX / LĐ, chưa có hạn gốc, gia hạn không bắt lý do ở mọi đường, trang Dự án chỉ đọc, không có công cụ AI cho CRM.

### Cited Findings
- C4 hạn gốc + gia hạn mọi chỗ (P1, chờ Q-25.1); C3 việc CRM còn mở khi deal xong (P1); C5 deal thua / xoá không "huỷ lan xuống" thẻ SX / LĐ (P1); L1 ngày lắp thực tế + nghiệm thu (P1); L3 thẻ LĐ chưa tiếp nhận lâu chưa nhắc (P2); S6 đổi ngày lắp không tới thẻ LĐ của đơn phát sinh (P3); M1 / M2 / A1 công cụ CRM và hành trình deal cho AI / MCP (P1). — [docs/25](../../../../docs/25-con-thieu-crm-sx-ld-ai.md)
- Màn "Hành trình khách", bảng điều khiển của Sale (M1, M2, M4) mới có bản vẽ Stitch 02/12; Q-26.3 "PM = Sale" chưa ghi vào docs/13 (docs/13 đang tách hai vai). — [docs/26](../../../../docs/26-giao-dien-hanh-trinh-khach-stitch.md)

### Inferences
- Khoảng trống rút ra từ mã (chưa có trong doc 25):
  1. Không có quyền "PM của deal" trên thẻ SX / LĐ để giao việc, đổi hạn việc, gia hạn thẻ (chỉ có đường thành viên chéo do quản trị HST thêm, và không áp cho Lắp đặt).
  2. Không sửa hạn deal sau khi thắng nếu không có quyền chốt (phải mở lại giai đoạn).
  3. Trang Dự án chỉ đọc: không giao việc / ghi phát sinh / gia hạn ngay trên trang; phải mở từng thẻ.
  4. "Dự án của tôi" lọc theo họ tên ở giao diện, không theo id.
  5. PM không được báo "sắp hạn" của thẻ SX / LĐ (chỉ quá hạn); @nhắc tên không gọi được người công ty khác.
  6. Giao việc nhóm, theo dõi hạn, lịch lắp tuần đều theo một công ty + một module; chưa có màn "mọi việc của mọi dự án của tôi" qua các công ty.
  7. Không có Gantt / đường găng / phụ thuộc giữa việc khác thẻ cho cả dự án.
  8. Không có rủi ro dự án, nhật ký quyết định, biên bản họp theo dự án (chưa thấy hàm hay trang nào).
  9. Thay đổi 291–404 chưa commit, chưa qua soát / Codex; các quyền NỚI ở 296, 402, 404 cần cổng soát CLAUDE.md 2.5 trước khi coi là "đã có".

### Gaps
- Không chạy test và không mở CSDL nên không xác nhận được hành vi thật; mục "không làm được" dựa vào đọc thân hàm và kết quả PGlite do người giao việc cung cấp.
- Mục 8.8 là "chưa thấy" sau khi lướt danh sách migration / route / trang, chưa tìm kỹ.
