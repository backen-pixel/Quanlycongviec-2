# Đơn của công ty khác vào CRM của xưởng trước: đặc tả

Lập 18/12/2026, nhánh `viec/pkmax-bit` trên commit `65385f7`. **Phiên bản: v0.6.**
**Trạng thái: [pkmax-bit 18/12] chọn "Sửa mã luôn", nêu nút "Lệnh sản xuất", rồi "Bỏ công tắc" (DX1, DX4, DX7); chi tiết do phiên chọn, [đề xuất]. Anh Hùng chưa duyệt.**
Mã viết cùng đặc tả (migration 645; DX8 ở 646; DX9 ở 647; DX11, DX12 ở 648 — 648 chưa áp dev vì dev chưa có 604). Cả hai đã ở CSDL dev 18/12; chưa áp CSDL thật. Viết theo đoạn nguyên tắc pkmax-bit dán ngày 18/12 ("CRM hứa, ERP thực hiện").

**Phạm vi:** deal của công ty bán bàn giao Sản xuất sang xưởng là **công ty khác** thì đơn vào CRM của xưởng trước; người CRM của xưởng bấm nút **"Lệnh sản xuất"** mới sinh thẻ Sản xuất.
**Không làm:** giá sỉ tự động, ngày giao xưởng hứa (cột riêng), cảnh báo trễ, bản vẽ sang thẻ đơn, đổi cách thẻ Sản xuất chép mô tả deal (mục 10).
**Nền xây:** hàm bàn giao `tao_the_san_xuat` (thân 490), `the_sx_cua_deal` (294), thẻ CRM và pipeline sẵn có, hộp "Bàn giao Sản xuất" sẵn có.
**Cổng:** đụng quyền và dữ liệu khách giữa hai công ty: Claude phiên mới + Codex 0 CHẶN, có test chéo công ty (`CLAUDE.md` 2.5).
**Ranh giới:** không sửa 5 hàm chung (`chuyen_buoc`, `luong_den` chỉ được gọi). Phần Sản xuất chờ v0.3 (`docs/adr/0003-san-xuat.md`): bản này không thêm
nghiệp vụ trong xưởng, chỉ đổi **lúc** thẻ Sản xuất sinh ra. Lệch với ADR-0003 mục 3.1 ("PM gửi = máy sinh lệnh ngay"): giải khi viết v0.3.
**Nguồn đã đọc:** 260, 262, 269, 279, 294, 466, 477, 490, 567; `docs/modules/quyen-giua-cong-ty.md` mục 0. Test chỉ chạy trên PGlite; chưa bấm thử trên web.

---

## 0. Hiện trạng trước 645

| Thứ | Ở đâu | Ghi chú |
|---|---|---|
| Bàn giao sang xưởng công ty khác | `tao_the_san_xuat` (490) | Thẻ Sản xuất sinh ngay ở xưởng. Giá sỉ, ngày giao xưởng hứa không ghi ở đâu |
| Deal vào cột "Bàn giao Sản xuất" | `chuyen_buoc` (269) | Đòi deal đã có thẻ Sản xuất |
| Mọi công ty mặc định có mục CRM | `cong_ty_module_moi` (020) | Nên xưởng công ty khác nào cũng có nơi nhận đơn. 65 test cũ dựng thẻ Sản xuất bằng bàn giao thẳng phải sửa (mục 10) |

## 1. Tư tưởng hoá

Xưởng nhận đơn là xưởng đang hứa với bên đặt (giá, hàng gì, ngày giao). Lời hứa đó phải nằm ở CRM của xưởng trước khi xưởng làm.
Bên đặt không nhập hai lần: một lần bấm "Bàn giao Sản xuất" như cũ. Xưởng coi công ty chị em như khách ngoài.
**Một chỉ số:** số lệnh sản xuất sinh ra ở xưởng công ty khác mà không đi qua thẻ đơn (đích = 0).
**Ranh giới không vượt:** thẻ đơn không mang tên, SĐT, địa chỉ, mô tả của khách lẻ. Hai bên không đọc thẻ CRM của nhau.

## 2. Công thức hoá

| Mã | Nếu | Thì | Tứ hợp | Trạng thái |
|---|---|---|---|---|
| DX1 | Xưởng là **công ty khác** với deal (công ty nào cũng có CRM; không có công tắc) | Bàn giao sinh **thẻ đơn** ở CRM xưởng, chưa sinh thẻ Sản xuất. Deal chưa vào cột bàn giao | Lý, Lệ | [pkmax-bit 18/12] "Bỏ công tắc" |
| DX2 | Sinh thẻ đơn | Tiêu đề = mã đơn chung `<mã công ty đặt>-<số deal>` + tên công ty đặt. Khách của thẻ = công ty đặt. Hạng mục chép sang, **giá 0** | Pháp (không chuyển dữ liệu khách lẻ) | [đề xuất] |
| DX3 | Bên đặt bàn giao lại khi đơn còn chờ | Cập nhật đơn (ngày lắp, trường). Không chép lại hạng mục. Không gửi được xưởng khác | Lý | [đề xuất] |
| DX4 | Người có quyền Bàn giao trên thẻ đơn bấm nút **"Lệnh sản xuất"** (một lần bấm = xác nhận đơn; không đòi thẻ đơn tới cột chốt) | Thẻ Sản xuất sinh ở xưởng, **vẫn nối từ deal của bên đặt**. Hạng mục chép từ thẻ đơn. Ngày lắp theo deal bên đặt. Người giữ deal được báo | Tình (bên đặt vẫn điều khiển chuỗi như cũ) | Nút: [pkmax-bit 18/12]; còn lại [đề xuất] |
| DX5 | Xưởng đưa thẻ đơn vào cột huỷ | Bên đặt thấy "đã từ chối" kèm lý do khi mở hộp bàn giao. Bàn giao lại là đơn mới | Lý | [đề xuất] |
| DX6 | Lệnh đã sinh từ đơn | Không đổi xưởng tại chỗ (nút "Đổi xưởng / loại") | Lý | [đề xuất] |
| DX7 | Xưởng cùng công ty với deal; hoặc công ty xưởng đã bị quản trị bỏ mục CRM (không có nơi nhận đơn) | Như cũ, thẻ Sản xuất sinh ngay | Lệ | Cùng công ty: [pkmax-bit 18/12]; bỏ mục CRM: [đề xuất] |
| DX8 | Sale **kéo deal vào một cột** rồi gửi đơn (hộp bàn giao mở từ thao tác kéo) | Các kiểm chuyển cột (quyền chuyển / chốt, việc chặn chưa xong, trả về, bắt đặt hạn) chạy **trước** khi đơn sang xưởng; không qua thì báo lỗi, không có đơn. Qua thì đơn đi, deal vẫn ở cột cũ chờ lệnh | Lệ (giữ đúng cổng đã có trước 645) | [pkmax-bit 18/12] "Sửa lỗ này" |
| DX9 | Thẻ đơn đã ở cột huỷ (xưởng từ chối) hoặc đã xoá | Không hiện nút "Lệnh sản xuất"; khung ghi "Đơn đã huỷ" (migration 647) | Lý | [pkmax-bit 19/12] "Sửa hai lỗi" |
| DX10 | Sale mở hộp "Kế hoạch SX & VC/LĐ" của deal chưa có thẻ Sản xuất | Hộp hiện câu trạng thái đơn: đang chờ công ty nào tạo lệnh, hoặc công ty nào đã từ chối kèm lý do (cùng câu của hộp "Bàn giao Sản xuất") | Tình (Sale biết đơn đang ở đâu) | [pkmax-bit 19/12] "Sửa hai lỗi" |
| DX11 | Deal của bên đặt có đơn đang chờ ở CRM công ty sản xuất (chưa có lệnh) | Trang Dự án ghi chặng "Chờ xưởng nhận" (không ghi "Chốt bản vẽ"), tính chờ từ lúc gửi đơn, cột Xưởng ghi công ty nhận đơn, việc tiếp theo "Chờ xưởng tạo lệnh sản xuất"; trang chi tiết ghi "Đơn ở CRM …, chờ tạo lệnh"; lưới trục chính, Gantt và điều kiện qua chặng vẫn đứng ở cột của deal [pkmax-bit 19/12]. Không nhắc "chốt chưa bàn giao" (migration 648) | Tình (không nhắc Sale bàn giao lần nữa) | [pkmax-bit 19/12] "Sửa chỗ này" |
| DX12 | Thẻ đơn ở CRM công ty sản xuất, kể cả khi bị kéo sang cột chốt | Không thành dự án ở trang Dự án của công ty sản xuất (chuỗi thẻ nối từ deal bên đặt) (648) | Lý | [đề xuất] |
| DX13 | Dự án bên đặt có đơn ở CRM công ty sản xuất (đang chờ, đã tạo lệnh, hoặc bị từ chối) | Lưới trục chính hiện thẻ tóm tắt ở ô **Thực hiện hứa × Sản xuất**: công ty, trạng thái (chờ tạo lệnh / đã tạo lệnh / từ chối kèm lý do), lúc gửi, ngày hẹn lắp. Không hiện giá xưởng ghi, việc nội bộ của xưởng, người của xưởng | Tình (Sale thấy đơn ở đâu ngay trên lưới), Pháp (không lộ dữ liệu nội bộ xưởng) | [pkmax-bit 19/12] chọn "Hiện tóm tắt đơn ở luồng"; chi tiết [đề xuất], chưa có mã |

## 3. Số hoá

- Bảng `don_dat_xuong` (deal bên đặt, thẻ đơn, dữ liệu hộp bàn giao, lệnh đã sinh). RLS bật, không policy: chỉ đọc, ghi qua hàm.
- Hàm nội bộ: `gui_don_dat_xuong`, `don_dang_cho`, `chep_hang_muc_khong_gia`. Hàm cho giao diện: `don_cho_xuong(thẻ)` trả một câu chữ, không tiền; `don_cua_the(thẻ)` cho biết thẻ CRM có phải đơn của công ty khác không (để hiện nút).
- Thay thân: `tao_the_san_xuat`, `the_sx_cua_deal` (thẻ đơn cũng trỏ tới lệnh sinh từ nó).

| Vai | Thấy thêm | Làm thêm |
|---|---|---|
| Sale bên đặt | Câu "đơn đang chờ / xưởng đã từ chối" ở hộp bàn giao | Không. **SIẾT:** thẻ Sản xuất chỉ có khi xưởng chốt |
| Người giữ thẻ đơn ở CRM xưởng (quyền Bàn giao) | Thẻ đơn: mã đơn, công ty đặt, hạng mục, ngày lắp | **NỚI:** sinh lệnh ở chính công ty mình; dùng hộp kế hoạch của lệnh đó |
| Người khác ở xưởng, người công ty khác | Không | Không |

## 4. Hiện thực hoá

1. Không phải cài gì: xưởng là công ty khác thì đơn tự đi qua CRM của xưởng.
2. Sale bên đặt bấm "Bàn giao Sản xuất" hoặc lưu hộp "Kế hoạch SX & VC/LĐ" như cũ, chọn xưởng. Máy báo "Đơn đã gửi sang CRM của …, đang chờ xưởng tạo lệnh sản xuất".
   Phần kế hoạch lắp đặt trong hộp đó chưa đi theo đơn: lập sau khi đã có thẻ Sản xuất (mục 10).
3. CRM xưởng nhận thẻ "Đơn …" ở cột Deal đầu tiên. Mở thẻ, ghi giá, bấm nút **"Lệnh sản xuất"** ở cột Thông tin của thẻ.
   (Hộp "Bàn giao Sản xuất" cũ, nếu mở trên thẻ đơn, cũng đi cùng đường và báo rõ ngày lắp theo bên đặt.)
4. Thẻ Sản xuất sinh ra. Sale bên đặt nhận tin, kéo deal vào cột bàn giao (lúc này đã có thẻ nên không hỏi lại).
Không có AI trong luồng này.

## 5. Báo cáo hoá

Tin báo: xưởng nhận "Đơn đặt mới", bên đặt nhận "đã xác nhận đơn". Chưa có số đo đơn chờ quá lâu (mục 10).

## 6. Sửa chữa hoá

Không có công tắc. Muốn về cách cũ cho mọi công ty thì lui mã: `645_don_qua_crm_xuong_rollback.sql` (thẻ đơn và lệnh đã sinh giữ nguyên).

## 7. Kiểm chứng (xong khi)

| Mã | Xong khi | Kiểm bằng | Test |
|---|---|---|---|
| DX-X1 | Xưởng là công ty khác: bàn giao trả null, có thẻ đơn, chưa có thẻ Sản xuất | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 1 |
| DX-X2 | Thẻ đơn và hồ sơ khách ở xưởng không có tên, SĐT, địa chỉ, mô tả khách lẻ; giá 0 | Test SQL chéo công ty | `database/tests/645_don_qua_crm_xuong.test.sql` mục 1 |
| DX-X3 | Hai bên không đọc thẻ CRM của nhau; bảng đơn và hàm nội bộ không gọi thẳng được | Test SQL chéo công ty | `database/tests/645_don_qua_crm_xuong.test.sql` mục 1, 2, 6 |
| DX-X4 | Gửi lại = cập nhật; đơn còn chờ thì không bàn giao xưởng khác | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 3 |
| DX-X5 | Xưởng chốt: lệnh nối từ deal bên đặt, ngày lắp theo bên đặt, hạng mục theo thẻ đơn, không sinh lần hai, không đổi xưởng | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 4 |
| DX-X6 | Công ty xưởng đã bỏ mục CRM: thẻ Sản xuất sinh ngay như cũ | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 5 |
| DX-X7 | Xưởng từ chối: bên đặt thấy lý do, gửi lại là đơn mới | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 6 |
| DX-X8 | Route bàn giao trả câu báo khi đơn vào CRM xưởng; route `/don` trả dữ liệu cho nút "Lệnh sản xuất" | Test backend | `backend/tests/hanhTrinh.test.js` |
| DX-X9 | Nút chỉ hiện với người bàn giao được thẻ đơn; bấm khi thẻ còn ở cột Deal đầu vẫn sinh lệnh; có lệnh rồi thì nút ẩn | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 1, 2, 4 |
| DX-X10 | (646) Kéo vào cột không hợp lệ: báo lỗi chuyển cột, không có đơn. Kéo vào cột có cờ: có đơn, deal vẫn ở cột cũ | Test SQL | `database/tests/645_don_qua_crm_xuong.test.sql` mục 7 |
| DX-X11 | (647) Thẻ đơn đã huỷ: `da_huy` = true, nút ẩn; thẻ đơn mới: `da_huy` = false | Test SQL; bấm thử trên web | `database/tests/645_don_qua_crm_xuong.test.sql` mục 6 |
| DX-X12 | (648) Đơn đang chờ: dự án bên đặt chặng `cho_xuong_nhan`, `don_cho`, cột Xưởng = công ty nhận đơn, không có dòng "chốt chưa bàn giao"; thẻ đơn ở cột chốt không có trong dự án của xưởng; có lệnh thì `don_cho` = false | Test SQL; test giao diện | `database/tests/645_don_qua_crm_xuong.test.sql` mục 3b, 4 |

## 8. Chia đợt

| Đợt | Gồm | Cần chốt trước | Hợp đồng đổi | Migration | Trạng thái |
|---|---|---|---|---|---|
| 1 | DX1–DX7 | — | `POST /hanh-trinh/:id/san-xuat` trả thêm `don` khi `id` null; `GET /hanh-trinh/:id/coc` trả thêm `don`; `GET /hanh-trinh/:id/don` (mới, cho nút "Lệnh sản xuất") | 645, 646 (DX8), 647 (DX9), 648 (DX11, DX12) | Mã xong, chờ soát; 648 chưa áp dev; đã áp dev 18/12 |
| 2 | Mục 10 | Câu 1–3 mục 9 | Chưa định | — | Chưa làm |

## 9. Cần chốt

| # | Câu | Phương án | Đề xuất | Trong lúc chờ [mặc định] | Ai chốt |
|---|---|---|---|---|---|
| 1 | Đã chốt 18/12: không có công tắc, xưởng công ty khác luôn nhận đơn qua CRM | — | — | — | pkmax-bit: "Bỏ công tắc" |
| 2 | Thẻ Sản xuất sinh từ đơn có còn chép tiêu đề deal, tên khách, mô tả deal | Giữ như 490 / chỉ mã đơn | Chỉ mã đơn (trùng QC-1 của `quyen-giua-cong-ty.md`) | Giữ như 490 | Anh Hùng (dữ liệu khách) |
| 3 | Ngày giao xưởng hứa: cột riêng trên thẻ đơn, phải trước ngày lắp | Thêm cột + chặn / chỉ cảnh báo | Thêm cột, cảnh báo | Chỉ có quy định 7 ngày lúc gửi và lúc chốt | Anh Hùng |

## 10. Giới hạn

- Đơn đang chờ lâu ở CRM công ty sản xuất: chưa có dòng nhắc ở "Cần xử lý" (dòng "xưởng chưa nhận" cần thẻ Sản xuất). Chưa có luật mấy ngày thì nhắc ai.
- Mở trang chi tiết dự án của chính thẻ đơn (ở công ty sản xuất) vẫn thấy chuỗi trống và chặng "Chốt bản vẽ": 648 chỉ bỏ thẻ đơn khỏi danh sách.
- **Trên dev (18/12) chỉ Nhôm Kính Phúc Đạt có cả CRM và Sản xuất; Hucabi và Metalla có Sản xuất nhưng không có mục CRM.** Bàn giao sang hai công ty này vẫn sinh thẻ Sản xuất ngay (DX7) cho tới khi quản trị bật mục CRM cho chúng. Cùng ngày pkmax-bit cho bật ("Bật CRM hai xưởng": thêm vào Khối Kinh doanh trên dev); hai công ty đang có 0 người nên chưa ai nhận đơn, chưa ai bấm được "Lệnh sản xuất". **Công ty sản xuất không có người giữ CRM thì đơn nằm chờ, máy chưa báo ai** (chưa có luật). Câu "công ty nào cũng có CRM" đúng với công ty mới tạo (020), chưa đúng với công ty đã bị cài theo khối.
- **65 test SQL cũ** dựng thẻ Sản xuất bằng bàn giao thẳng sang xưởng công ty khác. Mỗi test thêm một câu cho công ty xưởng của test bỏ mục CRM (đi đường DX7), nên các test đó **không kiểm đường qua thẻ đơn**; đường mới chỉ có test 645. Test 604 tạm bỏ rồi trả mục CRM của một công ty quanh đúng một lần bàn giao.
- **Thẻ Sản xuất vẫn mang tiêu đề deal, "Khách: tên — địa chỉ lắp" và mô tả deal** (cách cũ của 477 / 490). Nên "nhà máy chỉ thấy mã công trình" mới đúng ở thẻ đơn, chưa đúng ở thẻ Sản xuất (câu 2).
- Chưa có: đối chiếu giá báo với giá hoá đơn; ngày giao xưởng hứa; cảnh báo trước khi trễ; bản vẽ, tệp sang thẻ đơn; số đo đơn chờ lâu.
- Hạng mục bên đặt đổi sau khi gửi không tự sang thẻ đơn. Xưởng từ chối thì bên đặt không nhận tin, chỉ thấy khi mở hộp bàn giao.
- Kế hoạch lắp đặt nhập trong hộp "Kế hoạch SX & VC/LĐ" lúc gửi đơn không được lưu: lập lại sau khi xưởng tạo lệnh.
- Kéo deal vào cột có cờ (DX8): hai kiểm đứng **sau** câu "Cần bàn giao Sản xuất" trong `chuyen_buoc` (cổng giao hàng của cột, điều kiện Lead → Deal) chưa chạy lúc gửi đơn; chúng chạy khi Sale kéo deal lần nữa lúc đã có lệnh. Cách làm dựa vào chữ đầu của câu lỗi đó: ai đổi câu trong `chuyen_buoc` thì test 645 mục 7 đỏ.
- Thẻ đơn không tự chuyển cột khi bấm "Lệnh sản xuất"; xưởng tự kéo.
- Sau khi xưởng tạo lệnh, deal bên đặt không tự vào cột bàn giao (không sửa `chuyen_buoc`): Sale kéo thêm một lần.
- Khách "công ty đặt" ở xưởng nhận ra theo **tên công ty**; đổi tên công ty thì sinh hồ sơ mới.
- Deal bên đặt đổi công ty khi đơn còn chờ: chưa xử lý.
- Chỉ chạy PGlite (một phiên). Chưa thử ghi đồng thời, chưa thử qua PostgREST, chưa bấm trên web.

## Lịch sử phiên bản

| Phiên bản | Ngày | Đổi gì | Ai duyệt (nguyên văn) |
|---|---|---|---|
| v0.1 | 18/12/2026 | Bản đầu, viết cùng migration 645 | pkmax-bit: "Sửa mã luôn" (phạm vi DX1, DX7); phần còn lại chưa ai duyệt |
| v0.2 | 18/12/2026 | Nút "Lệnh sản xuất" riêng trên thẻ đơn, bấm là xác nhận đơn (bỏ điều kiện thẻ đơn phải tới cột chốt) | pkmax-bit: "chức năng của công ty sản xuất mới thêm 1 nút ( lệnh sản xuất mới đưa dự án từ crm xuống sản xuất" |
| v0.3 | 18/12/2026 | Bỏ công tắc theo công ty (cột `cong_ty.don_qua_crm`, thẻ ở Cấu hình công ty, hai route): xưởng công ty khác luôn nhận đơn qua CRM. Sửa 65 test cũ | pkmax-bit: "Bỏ công tắc" |
| v0.4 | 18/12/2026 | DX8: kéo deal vào cột rồi gửi đơn phải qua các kiểm chuyển cột trước (lỗ thấy khi thử trên web). Nằm ở migration 646, vì 645 đã chạy trên dev | pkmax-bit: "Sửa lỗ này", "ok sửa" |
| v0.5 | 19/12/2026 | DX9 (647): ẩn nút trên thẻ đơn đã huỷ; DX10: hộp Kế hoạch SX hiện trạng thái đơn. Hai lỗi thấy khi thử vai trên Chrome 19/12 | pkmax-bit: "Sửa hai lỗi" |
| v0.6 | 19/12/2026 | DX11, DX12 (648): trang Dự án nhận ra đơn đang chờ ở CRM công ty sản xuất | pkmax-bit: "Sửa chỗ này" |
