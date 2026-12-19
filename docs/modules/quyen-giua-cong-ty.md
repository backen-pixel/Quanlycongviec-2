# Quyền giữa công ty và người dự phòng: đặc tả Đợt 2–3

Lập 04/12/2026 · nhánh `viec/pkmax-bit` commit `f9d056d` · **Trạng thái: [đề xuất], chưa có lời duyệt nào.**
Chỉ tài liệu: không code, không migration, không commit. Không tên / SĐT người thật.

**Phủ:** danh mục `docs/nghien-cuu/thu-vai/chuc-nang/danh-muc.md` (viết tắt **DM**) các mục C-12 (phần chặn cứng + ngoại lệ), C-14 (thẻ ở công ty khác),
C-32, C-33, C-36; báo cáo `docs/nghien-cuu/reports/Chức năng quản lý dự án ERP.md` (viết tắt **ERP**) các mục 1.5, 1.7, 1.8, 3.6, 4.7, 5.7, 6.4–6.7.
**Dựa trên ca:** 2, 3, 4, 9, 13, 16, 25, 29 (`docs/nghien-cuu/thu-vai/ca/`). **Câu hỏi:** trỏ về `docs/nghien-cuu/phieu-trinh-anh-hung.md` (viết tắt **phiếu**).

**Đọc nhanh.** Có 12 chức năng, mã **QC-1 … QC-12** (mục 3). Hướng chung: **không mở quyền "xem thẻ" chung giữa công ty**.
Bên bán thấy thẻ công ty khác qua **một hàm đọc riêng, có danh sách trường được phép** (không tiền, không SĐT, không tên thợ).
Muốn đổi gì trên thẻ công ty khác thì **gửi đề nghị**, người bên kia bấm. Mọi chỗ đổi ai thấy gì đều là **[CHỜ ANH CHỐT]**.
Mọi PR của đặc tả này đụng quyền và dữ liệu khách: **phải có test chéo công ty (thiếu là CHẶN) và Codex 0 CHẶN** (CLAUDE.md 2.5).

**Vai dùng trong bảng:**
- **Sale A**: Sale phụ trách deal, công ty bán A (cũng là PM của dự án).
- **KT A**: kế toán công ty A. **QL A**: quản lý trực tiếp của Sale A. **DP A**: người dự phòng của Sale A.
- **QĐ B**: quản đốc xưởng, công ty B (công ty khác). **ĐL C**: điều phối / đội lắp, công ty C.
- **Ngoài chuỗi**: Sale khác của A không giữ deal; xưởng / đội của công ty D không ở trong chuỗi deal.
- **QT**: quản trị hệ sinh thái.

---

## 0. Hiện trạng: mã đang làm gì (đã đọc)

| Chỗ | Đang làm | Liên quan |
|---|---|---|
| `pham_vi_ban_ghi` (thân mới nhất `282`) | Phạm vi "tham gia" = có dòng `ban_ghi_nguoi` **mọi vai**, hoặc là quản lý trực tiếp của phụ trách (**chỉ khi dòng thành viên của phụ trách còn hiệu lực**). Nhánh chéo công ty: chỉ thẻ CRM / Sản xuất, chỉ `.xem` / `.sua`, chỉ QT thêm | QC-2, QC-3, QC-7 |
| `nv_xem_ban_ghi` (`188`) | Chép đúng luật `pham_vi_ban_ghi` cho một người bất kỳ (dùng cho @nhắc, báo tin). **Sửa một hàm thì phải sửa cả hai** (test 188 so hai hàm) | QC-3, QC-7 |
| Vai thẻ (`249`) | Chịu trách nhiệm / Tham gia / Giám sát / Xem. Với người **cùng công ty**, vai chỉ là nhãn: "Xem" **vẫn sửa được** | QC-3 |
| `tom_tat_the` (`281`) | Trả tiêu đề, cột, hạn, phụ trách, ngày lắp / giao, đã tiếp nhận, `mo_duoc`. **Trả nguyên `tieu_de`** cả khi người gọi không xem được thẻ | QC-1, QC-4 |
| `chi_tiet_du_an` (`285`), `giai_doan_du_an` (`403`), `dieu_khien_du_an` (`450`) | Chỉ đọc. Việc, tệp, nhật ký chỉ của thẻ người gọi xem được; thẻ khác chỉ tóm tắt. Không nới | QC-2 |
| `thong_tin_lenh` (`298`) | Xưởng / đội thấy `deal.tieu_de`, tên công ty bán, **tên Sale** | QC-4 |
| `sale_dieu_khien_ld` (`402`) | Người có quyền "Bàn giao" trên deal gốc, không phải thành viên chéo → đổi ngày / giờ giao trên thẻ Lắp đặt công ty khác. Mẫu cho mọi quyền "PM của chuỗi" | QC-2, QC-5, QC-8 |
| `de_nghi_doi_han` (`415`) | Đề nghị đổi hạn giữa các thẻ; người phụ trách bên kia duyệt | QC-5, QC-8 |
| `487` (nhánh `not-crm`, **chưa gộp**) | Đề nghị chờ quá 24 giờ → báo quản lý (cùng công ty chủ thẻ). `deal_khong_nguoi_giu(công ty)`: **chỉ QT** | QC-7 |
| `460` | Cổng giao không nhảy cột; ghi đè cổng báo Sale. Đợt không hạn vẫn không tính (K1) | QC-6 |
| `490` (nhánh `not-sx`, **chưa gộp**) | Bàn giao SX khi cọc chưa thu: bắt lý do + báo người xem tiền, **không chặn**. Thay thân `tao_the_san_xuat` | QC-1, QC-6 |
| `468` | Deal xoá / ở cột huỷ → thẻ SX / Lắp đặt **cùng công ty** khoá (`the_khoa_do_deal`), yêu cầu vật tư "chờ mua" → "tạm dừng". **Không đụng công ty khác** | QC-5 |
| `477` | Sale (phụ trách deal) có dòng vai "Xem" (`theo_doi`) trên thẻ SX **cùng công ty** → xem **và sửa** (vai chỉ là nhãn). Thẻ công ty khác: không | QC-3 |
| `tao_the_san_xuat` (thân `477`; `490` sẽ thay) | Tiêu đề thẻ SX = **tiêu đề deal nguyên văn**. Mô tả: cùng công ty chép nguyên mô tả deal; công ty khác = "Khách: **tên đầy đủ** — Địa chỉ lắp" + **mô tả deal** | QC-1 |
| `tao_the_ldvc` (`298`) | Tiêu đề = tiêu đề thẻ SX (tức tiêu đề deal). Mô tả: "Khách: tên viết tắt — Địa chỉ lắp" | QC-1 |
| `frontend/src/pages/ModulePage.jsx:174` | Tạo thẻ có SĐT thì **ghép SĐT vào tiêu đề** ("Tên — 09…") | QC-1 |
| `backend/src/routes/banGhi.js:88` | Tìm thẻ theo SĐT bằng cách dò trong tiêu đề | QC-1 |
| `xem_sdt_lenh_lap` (`298`) | Thẻ Lắp đặt đã kết thúc: chỉ người có quyền chốt xem SĐT; có nhật ký | QC-4 |
| `binh_luan_ban_ghi` (`243`), `nguoi_nhac_ban_ghi` (`188`) | Bình luận cần quyền **xem** thẻ. Gợi ý @ chỉ người trong công ty của thẻ | QC-2, QC-11 |
| `cho_nghi_viec` (thân `350`, vùng lương của đội AI) | Đóng vị trí. **Không chuyển thẻ.** Sau khi nghỉ, nhánh "quản lý trực tiếp" của `pham_vi_ban_ghi` mất (dòng thành viên đã đóng) → quản lý **không còn thấy** deal của người đã nghỉ | QC-7 |

**Chưa đọc thân, chỉ dựa vào báo cáo ca:** `gui_thong_bao` (023) bỏ người đã nghỉ (ca 3); `luong_den` (5 hàm chung) có chép mô tả deal sang thẻ SX hay không.
**Nhận xét mới khi đối chiếu:** tiêu đề deal (có thể chứa SĐT do `ModulePage.jsx:174`) đi sang công ty khác theo **ba đường**: tiêu đề thẻ SX / Lắp đặt, `tom_tat_the` của deal, `thong_tin_lenh`. Phiếu 1.2 mới nói đường thứ nhất.

---

## 1. Tư tưởng hoá

**Nền xây.** QLCV-2, lõi tư tưởng main2: **dự án là xương sống**, deal điều khiển chuỗi deal → Sản xuất → Lắp đặt (ADR-0001, ADR-0002).
Cấu trúc dữ liệu lấy từ phần mềm cũ: thẻ, liên kết thẻ, thành viên thẻ. Phần mềm cũ không có quyền chéo công ty nên không có gì để chép ở phần này.

**Mục tiêu.** Sale điều khiển được cả chuỗi khi xưởng, đội lắp ở công ty khác, mà **không mở thêm dữ liệu** ngoài thứ cần để làm việc.
Khi người giữ deal vắng hoặc nghỉ, deal **luôn có người nhận** trong một ngày làm việc.

**Một chỉ số (nếu chỉ được chọn một):** số việc chéo công ty **treo quá hạn trả lời** (đề nghị dừng, đề nghị đổi hạn, xin ngoại lệ tiền, deal không người giữ).
Hai chỉ số phụ: số trường dữ liệu khách lộ sang công ty khác (đo bằng test, đích = 0); số deal không người giữ quá 1 ngày làm việc.

**Ranh giới không vượt:**
1. Không cho người công ty này **sửa thẳng** thẻ công ty khác (trừ hai việc 402 đã có). Đổi gì thì qua đề nghị.
2. Không mở **tiền** của công ty này cho công ty kia (giá bán, giá vốn, đã thu, số tiền cọc). Chỉ trạng thái "đạt / chưa".
3. Không chép **SĐT, tên đầy đủ khách** sang công ty khác (D13 TT2 luật 8 [duyệt]). SĐT chỉ qua hàm có nhật ký.
4. Không mở **danh sách nhân sự** của công ty này cho công ty kia.
5. Không mở kênh ra ngoài hệ sinh thái (cổng khách, form người ngoài) trong đặc tả này.

**Chủ dữ liệu:** công ty chủ thẻ. Thẻ SX là của xưởng; deal là của công ty bán. Bên kia chỉ thấy bản đọc hẹp.
**Quyết định để người:** ngoại lệ cổng tiền, nhận hay từ chối lệnh dừng, chọn người nhận deal khi có người nghỉ.

---

## 2. Công thức hoá (luật "nếu … thì …")

Nhãn tứ hợp: **P** hợp pháp · **T** hợp tình · **L** hợp lý · **Le** hợp lệ. Mọi con số (giờ, ngày) đặt trong **bảng luật có phiên bản** (Móng K8), không gõ cứng.

| # | Luật | Chức năng | Tứ hợp |
|---|---|---|---|
| L1 | Nếu bàn giao thẻ sang công ty khác thì tiêu đề thẻ = **phân loại + tên viết tắt khách + số dự án**; không SĐT, không tên đầy đủ | QC-1 | P (giữ tối thiểu dữ liệu cá nhân), Le (TT2 luật 8) |
| L2 | Nếu bàn giao thì xưởng chỉ nhận **ô "Ghi chú cho xưởng"** Sale tự viết; không chép mô tả deal | QC-1 | T (xưởng không làm theo chữ cũ, ca 4, 9), Le |
| L3 | Nếu người gọi **không xem được** một thẻ thì mọi chỗ trả tiêu đề thẻ đó (tóm tắt, thông tin lệnh) trả **tiêu đề an toàn** | QC-1, QC-4 | P |
| L4 | Nếu là **PM của chuỗi** (quyền "Bàn giao" trên deal gốc, không phải thành viên chéo) thì đọc được **bản hẹp** của mọi thẻ SX / Lắp đặt trong chuỗi deal đó | QC-2 | T (Sale trả lời khách được, ca 13, 16), L |
| L5 | Nếu không phải PM của chuỗi thì bản hẹp trả **cùng câu lỗi** như "không có thẻ" (không lộ thẻ có tồn tại) | QC-2 | P |
| L6 | Nếu PM của chuỗi bình luận thì bình luận nằm ở **luồng chuỗi** của thẻ: bên kia đọc, bên kia trả lời, **phụ trách + quản đốc** bên kia nhận tin. Bình luận nội bộ của xưởng không lộ | QC-2, QC-11 | T, L |
| L7 | Nếu deal dừng (chờ cọc, khách hoãn, bớt, huỷ) thì thẻ **cùng công ty** khoá ngay (như 468); thẻ **công ty khác** nhận **đề nghị dừng**, người bên kia bấm Nhận / Từ chối | QC-5 | T (xưởng tự quyết phần đã làm), Le (không đổi thẻ công ty khác khi chưa có duyệt) |
| L8 | Nếu đề nghị dừng chưa trả lời quá **N giờ làm việc** (mẫu 4) thì báo quản lý bên xưởng (như 487) | QC-5 | L |
| L9 | Nếu dừng vì **chờ cọc** thì chỉ gỡ khi kế toán xác nhận cọc (C-03) hoặc có ngoại lệ đã duyệt (L11). Lý do "khách" chỉ Sale / quản lý bán gỡ. Dừng quá **7 ngày** nhắc Sale | QC-5 | L |
| L10 | Nếu bàn giao SX khi đợt cọc tới hạn chưa có khoản thu **đã xác nhận** thì **chặn** (theo phiếu 2.9 B) | QC-6 | T (xưởng không làm không công), Le (TT2 luật 3 [duyệt]) |
| L11 | Ngoại lệ tiền (bàn giao trước cọc, dời hạn đợt đã tới hạn; mở cổng giao theo C-13) đi qua **phiếu xin – duyệt**, cùng một quyền duyệt; **người duyệt khác người xin**; tin cho công ty khác không có số tiền | QC-6 | Le (hai người), P |
| L12 | Nếu Sale vắng (đơn nghỉ đã duyệt phủ hôm nay) thì **người dự phòng** cùng công ty nhận tin + đề nghị của deal và làm được như thành viên "Tham gia" | QC-7 | T (khách không bị bỏ, ca 3) |
| L13 | Nếu cho một người nghỉ việc mà họ còn thẻ đang mở thì **phải chọn người nhận** trước; không chọn thì thẻ hiện ở "Deal không người giữ" của **quản lý trực tiếp cũ** và QT | QC-7 | T, L |

---

## 3. Số hoá: từng chức năng

Mỗi chức năng có: ai thấy / làm được gì (trước → sau), bảng / cột / hàm dự kiến, test chéo công ty bắt buộc, cách lui lại, chỗ cần anh chốt.
**Không có file migration nào trong đặc tả này.** Số migration do phiên viết code chọn số trống (`docs/15-chia-vung.md` mục 2).
Không chức năng nào sửa **5 hàm chung** (CLAUDE.md 2.3). Chỗ nào buộc phải đụng thì ghi rõ.

### QC-1. Ghi chú cho xưởng, tiêu đề tự sinh, không chép mô tả / SĐT (C-32)

**Ca:** 4 (màu chỉ nằm trong mô tả), 9 (xưởng tin chữ "khách đã cọc"), 13 (mô tả lộ "đã ghi phát sinh 12 tr").

| Ai | Trước | Sau |
|---|---|---|
| QĐ B (xưởng công ty khác) | Tiêu đề = tiêu đề deal (có thể có SĐT). Mô tả = tên **đầy đủ** khách + địa chỉ + **toàn bộ mô tả deal** (tiền cọc, ghi chú nội bộ) | Tiêu đề = "Tủ bếp · A.T. · DA-301". Mô tả = "Khách: A.T. — Địa chỉ lắp: …" + **Ghi chú cho xưởng**. Không SĐT, không tiền |
| ĐL C | Tiêu đề = tiêu đề thẻ SX (= tiêu đề deal) | Như QĐ B (đi theo thẻ SX) |
| QĐ B, ĐL C xem tóm tắt deal (`tom_tat_the`, `thong_tin_lenh`) | Tiêu đề deal nguyên văn | Tiêu đề an toàn (L3) |
| Sale A | Viết mô tả deal, biết là xưởng đọc được (thường không biết) | Viết ô "Ghi chú cho xưởng" lúc bàn giao, có gợi ý từ trường kỹ thuật dòng hàng (mã màu…). Vẫn thấy SĐT trên deal |
| Xưởng **cùng công ty** | Như trước (chép nguyên mô tả) | Theo câu QC-1c |

**Bảng / cột / hàm dự kiến:**
- `ban_ghi.ghi_chu_xuong text` trên **deal** (Sale sửa trước và lúc bàn giao). Hộp bàn giao hiện ô này, có dòng "Xưởng đọc được ô này".
- `ban_ghi.tieu_de_chuoi text` trên **deal**: đặt một lần ở lần bàn giao đầu = `tieu_de_lenh(deal, phân loại)`. Trống thì dùng "Dự án #<số>".
- Hàm `tieu_de_lenh(deal, phan_loai)`: phân loại + `ten_viet_tat` (đã có ở 298) + "DA-" + số deal.
- `tao_the_san_xuat` (**gộp thân với 490**, phiên not-sx giữ thân), `tao_sx_con` (**gộp thân với 491**), `tao_the_ldvc` (**gộp thân với nhánh not-lap-dat 495–497**, chưa rõ file nào):
  tiêu đề = `tieu_de_chuoi`; mô tả = "Khách: tên viết tắt — Địa chỉ lắp" + `ghi_chu_xuong` (đơn con: ghi chú Sale gõ cho đơn đó).
- Đường tạo thẻ qua quy trình (`luong_den`, 5 hàm chung): **chưa đọc thân**. Nếu nó chép mô tả / tiêu đề deal thì cần cổng 2.3.
  Phương án không đụng 5 hàm: trigger sau khi thêm `ban_ghi_lien_ket` (thẻ đích SX / Lắp đặt, công ty khác với deal) đặt lại **tiêu đề** theo `tieu_de_chuoi`. Mô tả vẫn cần sửa trong hàm.
- `tom_tat_the`, `thong_tin_lenh`: `tieu_de` = tiêu đề thật nếu `co_quyen_ban_ghi(thẻ, 'xem')`, ngược lại `tieu_de_chuoi` của deal gốc.
- `ModulePage.jsx:174` và tìm theo SĐT ở `banGhi.js:88`: theo câu QC-1b.

**Test chéo công ty bắt buộc:**
- T1-1 Deal công ty A có tiêu đề "Tên — 0900…" và mô tả có "cọc 30 tr": bàn giao xưởng B → thẻ SX B: tiêu đề, mô tả **không chứa chuỗi số điện thoại**, không chứa "tr" / số tiền của mô tả deal.
- T1-2 Thẻ Lắp đặt công ty C từ thẻ SX B: tiêu đề, mô tả như T1-1.
- T1-3 QĐ B gọi `tom_tat_the(deal)`, `thong_tin_lenh(thẻ B)`, `chi_tiet_du_an(deal)`: không thấy tiêu đề deal thật.
- T1-4 Sale A gọi `tom_tat_the(deal)`: vẫn thấy tiêu đề thật (không hồi quy).
- T1-5 Đơn con `tao_sx_con` sang xưởng B: không mang mô tả deal.
- T1-6 Đường quy trình (nếu dùng trigger): thẻ SX tạo qua `luong_den` sang công ty khác cũng có tiêu đề an toàn.
- T1-7 Ngoài chuỗi (xưởng D): `tom_tat_the(deal)` bị chặn như cũ.

**Lui lại:** rollback bỏ hai cột, trả thân cũ của 3 hàm tạo + `tom_tat_the` + `thong_tin_lenh`. Thẻ đã tạo giữ tiêu đề an toàn (không xấu đi). Không sửa dữ liệu thẻ cũ.
**SIẾT / NỚI:** SIẾT (xưởng, đội thấy ít đi). Không ai thấy thêm.

**[CHỜ ANH CHỐT] QC-1a — xưởng công ty khác thấy tên khách đến đâu?** → **phiếu 1.2**.
- A. Giữ như nay: thấy mọi chữ Sale ghi, kể cả tiền, SĐT. Trái TT2 luật 8. **Không đề xuất.**
- B. Không tên khách; tiêu đề = phân loại + số dự án.
- C. Như B, thêm tên viết tắt khách ("A.T.").
- **Đề xuất: C** (giống phiếu). P: tên viết tắt không đủ để tìm ra khách. T: xưởng, đội gọi tên đơn quen miệng, đỡ nhầm hai đơn (ca 5). Nếu anh coi tên viết tắt là "tên khách" theo TT2 thì chọn B.

**[CHỜ ANH CHỐT] QC-1b — tên deal có còn ghép SĐT không?** (chưa có trong phiếu: câu N3 cuối file)
- A. Giữ như nay: tạo thẻ có SĐT thì tiêu đề deal "Tên — SĐT". Sale tìm theo SĐT được. Đường lộ chặn ở L3.
- B. Bỏ ghép SĐT vào tiêu đề; tìm theo SĐT chuyển sang dò `doi_tac.sdt` của khách gắn thẻ.
- **Đề xuất: A** trong đợt này. L: L3 đã chặn đường ra công ty khác; đổi cách tìm là việc riêng. T: Sale quen tìm theo SĐT.

**[CHỜ ANH CHỐT] QC-1c — có áp cho xưởng CÙNG công ty không?** (chưa có trong phiếu: câu N2)
- A. Giữ như nay: xưởng cùng công ty đọc nguyên mô tả deal.
- B. Áp L2 cho cả xưởng cùng công ty (chỉ ghi chú cho xưởng); tiêu đề giữ nguyên.
- **Đề xuất: B.** T: ca 9, 13 xảy ra **cùng công ty**: xưởng tin chữ cũ, thấy tiền. L: một luật cho mọi xưởng, dễ nhớ. Pháp không đổi (cùng công ty).

### QC-2. Sale xem chỉ-đọc + bình luận thẻ SX / Lắp đặt ở công ty khác (C-33 phần Sale; ERP 5.7, 6.4 phần xem)

**Ca:** 13 (Sale 403 khi muốn dừng đơn con), 16 (Sale không thấy yêu cầu thiết bị), 29 (Sale không biết xưởng cầm hạng mục cũ), 3 (khách gọi, không ai tra được).

| Ai | Trước | Sau |
|---|---|---|
| Sale A trên thẻ SX B | Tóm tắt: cột, hạn, phụ trách, ngày lắp / giao, đã tiếp nhận. Nhắc được (`nhac_chuoi` 404); đề nghị đổi hạn (415) | Thêm bản hẹp (chỉ đọc): **danh sách việc** (tên, xong / chưa, hạn; không tên người làm), **hạng mục** (không giá), **yêu cầu vật tư** (tên, số lượng, trạng thái, ngày hẹn; không giá, không nhà cung cấp), **tệp được chia sẻ** (QC-2b), **mốc**: tiếp nhận, chuyển cột, đổi hạn (ngày + cột; không nội dung bình luận nội bộ). Bình luận ở **luồng chuỗi** |
| Sale A trên thẻ Lắp đặt C | Tóm tắt; đổi ngày / giờ giao (402) | Thêm: ngày lấy hàng, ngày lắp, **tên đội** (không tên thợ), sự cố (mức, mô tả, đã đóng chưa), cổng "đạt / chưa". Không chi phí xe, không phát sinh có phí của C |
| QĐ B, ĐL C | Không thấy gì Sale ghi trên thẻ của mình (Sale không bình luận được) | Thấy luồng chuỗi trên thẻ mình; phụ trách + quản đốc nhận tin khi Sale viết |
| Sale khác của A (không giữ deal), xưởng D | Không thấy | **Không thấy** (L5) |
| QT | Thấy hết | Không đổi |
| Thành viên chéo (282) | Theo vai trên thẻ | Không dùng được bản hẹp (như 402) |

**Bảng / cột / hàm dự kiến:**
- `pm_cua_chuoi(thẻ) → boolean`: tổng quát hoá `sale_dieu_khien_ld` (402) cho thẻ SX và Lắp đặt: `co_quyen_ban_ghi(the_deal_goc(thẻ), 'ban_giao')` và không phải thành viên chéo. Nội bộ, thu quyền gọi.
- `xem_the_chuoi(thẻ) → jsonb` (SECURITY DEFINER): kiểm `pm_cua_chuoi`; trả đúng danh sách trường ở bảng trên (**danh sách trắng**, viết tay từng trường). Không gọi `chi_tiet_du_an`.
  Giao diện: trang dự án gọi hàm này khi `mo_duoc = false` và người xem là PM của chuỗi.
- `ban_ghi_binh_luan.chuoi boolean default false`: bình luận của luồng chuỗi.
  `binh_luan_chuoi(thẻ, nội dung)`: PM của chuỗi **hoặc** người xem được thẻ viết; tin tới phụ trách + quản đốc (`nguoi_quan_ly_module` 466) bên chủ thẻ và Sale A.
  Đọc: `ds_binh_luan_chuoi(thẻ)`: PM của chuỗi chỉ thấy dòng `chuoi = true`. Người trong công ty chủ thẻ thấy cả hai loại (đã có).
- `ban_ghi_tep.chia_se_chuoi boolean default false` (nếu anh chọn QC-2b B).
- **Không sửa** `pham_vi_ban_ghi`, `co_quyen_ban_ghi`, `nv_xem_ban_ghi`, RLS bảng việc / tệp / nhật ký. Sale vẫn **không** có `xem` trên thẻ B qua đường thường.

**Test chéo công ty bắt buộc:**
- T2-1 Sale A gọi `xem_the_chuoi(thẻ SX B)` trong chuỗi deal mình → có các khoá được phép; **không có** khoá giá, `don_gia`, nhà cung cấp, tên người làm việc, SĐT.
- T2-2 Sale A2 cùng công ty A, không có quyền Bàn giao trên deal → lỗi, **cùng câu** với thẻ không tồn tại.
- T2-3 Sale A gọi thẻ SX B của **deal khác** (không trong chuỗi) → lỗi cùng câu.
- T2-4 Thành viên chéo (282) của deal → lỗi.
- T2-5 Sau khi đổi phụ trách deal sang người khác (mất quyền Bàn giao) → Sale A lỗi ngay.
- T2-6 Deal bị xoá → lỗi.
- T2-7 Đường cũ không đổi: `co_quyen_ban_ghi(thẻ B, 'xem')` của Sale A = false; `chi_tiet_du_an` vẫn `mo_duoc = false`; select thẳng `ban_ghi_viec`, `ban_ghi_tep`, `ban_ghi_binh_luan` của thẻ B: 0 dòng.
- T2-8 Bình luận: Sale A viết luồng chuỗi trên thẻ B → QĐ B và phụ trách B nhận tin; ĐL C (thẻ khác của chuỗi) **không** nhận; xưởng D không đọc được.
- T2-9 Sale A không đọc được bình luận nội bộ (`chuoi = false`) của xưởng B.
- T2-10 Thẻ Lắp đặt C: không có tên thợ, không chi phí xe, không phát sinh có phí.
- T2-11 Tệp: chỉ tệp đúng luật QC-2b; tệp nội bộ B: 0.

**Lui lại:** rollback bỏ hai hàm đọc, hai hàm bình luận, hai cột. Bình luận chuỗi đã ghi còn lại ở thẻ chủ, hiện như bình luận thường (người công ty chủ thẻ vẫn đọc được). Không ai mất dữ liệu.
**SIẾT / NỚI:** **NỚI** — Sale A thấy thêm việc, hạng mục, yêu cầu vật tư, tệp được chia sẻ, mốc của thẻ công ty khác; QĐ B, ĐL C nhận thêm bình luận. Không ai sửa thêm được gì.

**[CHỜ ANH CHỐT] QC-2a — Sale xem thẻ công ty khác đến đâu?** → **phiếu 1.1** (và **1.3** cho phần ngày + trạng thái).
- A. Giữ như nay: tóm tắt + nhắc + đề nghị đổi hạn.
- B. Bản hẹp chỉ đọc + bình luận luồng chuỗi (như bảng trên). Đổi gì vẫn qua đề nghị.
- C. Như B, thêm sửa thẳng (xem QC-8).
- **Đề xuất: B.** P: không tiền, không SĐT, không tên thợ, có test chéo công ty. T: Sale trả lời khách được, xưởng vẫn làm chủ thẻ (bốn vai đã thống nhất, DM 3.1 thoả thuận 11). L: danh sách trắng, không mở "xem" chung nên một thay đổi bảng sau này không tự lộ thêm.
  Lệch phiếu: phiếu 1.1 đề xuất "A ngay, B sau khi 402–404 qua soát". Đặc tả này giữ thứ tự đó: QC-2 nằm ở Đợt 2b, sau khi 402–404 gộp.

**[CHỜ ANH CHỐT] QC-2b — tệp nào của xưởng Sale được xem?** (chưa có trong phiếu: câu N9)
- A. Không tệp nào.
- B. Chỉ tệp xưởng / đội **đánh dấu "chia sẻ với bên bán"** và tệp chính bên bán đưa sang.
- C. Mọi tệp của thẻ.
- **Đề xuất: B.** T: bản vẽ xưởng, ảnh lắp xong cần cho Sale nói với khách (ca 4). P: tệp nội bộ (bảng giá thợ, ảnh chấm công) không lộ. L: xưởng tự chọn.

### QC-3. Phạm vi 477 và vai "chỉ xem" thật (C-33 phần 477)

**Ca:** 13, 16 (lý do có 477); xưởng phản đối phần "sửa" (DM C-33).

| Ai | Trước (477) | Sau |
|---|---|---|
| Sale A trên thẻ SX **cùng công ty** A | Dòng vai "Xem" → **xem + sửa** (việc, tệp, trường, phát sinh). Không bàn giao, không xoá | Theo câu QC-3 |
| Quản đốc A | Thấy Sale sửa thẻ mình | Theo câu QC-3 |
| Người tạo thẻ tự theo dõi (vai `theo_doi`) | Xem + sửa | **Không đổi** ở phương án B, C |

**Bảng / cột / hàm dự kiến (theo phương án):**
- B: thêm giá trị vai `chi_xem` vào ràng buộc `ban_ghi_nguoi_vai_check`. `pham_vi_ban_ghi` nhánh "tham gia": quyền `.sua` / `.ban_giao` / `.chot` **bỏ qua** dòng `chi_xem`.
  `nv_xem_ban_ghi` không đổi (chỉ xét xem). `tao_the_san_xuat` (thân 490) thêm Sale với `chi_xem` thay `theo_doi`.
  Rủi ro: `pham_vi_ban_ghi` chạy trên mọi dòng RLS; phải đo lại thời gian Kanban.
- C: bỏ dòng 477 khỏi `tao_the_san_xuat`; Sale cùng công ty dùng **chung** `xem_the_chuoi` (QC-2). Không sửa `pham_vi_ban_ghi`.

**Test chéo công ty bắt buộc** (phương án B hoặc C):
- T3-1 Sale A (vai Nhân viên) trên thẻ SX cùng công ty: đọc được; `sua_ban_ghi`, thêm việc, ghi phát sinh → 42501.
- T3-2 Người tạo thẻ (vai `theo_doi`) cùng công ty vẫn sửa được (không hồi quy).
- T3-3 Sale A làm ở **cả A và B**, thẻ SX ở B: không thêm dòng (giữ 477).
- T3-4 `nv_xem_ban_ghi` và `pham_vi_ban_ghi` cho cùng kết quả "xem" trên bộ dữ liệu test 188.
- T3-5 Thành viên chéo (282) có vai Tham gia: vẫn sửa được (không đổi).

**Lui lại:** B: rollback trả `pham_vi_ban_ghi` thân 282, đổi dòng `chi_xem` về `theo_doi` rồi bỏ giá trị khỏi ràng buộc. C: rollback trả thân `tao_the_san_xuat` có dòng 477.
**SIẾT / NỚI:** SIẾT (Sale cùng công ty mất quyền sửa thẻ SX). Không ai thấy thêm.

**[CHỜ ANH CHỐT] QC-3 — Sale trên thẻ xưởng cùng công ty: xem + sửa hay chỉ xem?** (chưa có câu riêng trong phiếu; DM 3.2 đề nghị ghép vào 1.1: câu N1)
- A. Giữ như 477: xem + sửa.
- B. Vai mới "Chỉ xem" có hiệu lực thật; Sale vẫn thấy đủ thẻ cùng công ty, không sửa.
- C. Bỏ dòng 477; Sale cùng công ty xem **bản hẹp** như với công ty khác (QC-2).
- **Đề xuất: B.** T: xưởng làm chủ thẻ (xưởng phản đối phần sửa), Sale cùng công ty vẫn thấy đủ như trước 466. L: vai "Xem" trên giao diện đúng nghĩa chữ.
  Nếu anh muốn ít đụng hàm quyền chung nhất, chọn C (đổi lại: Sale cùng công ty thấy ít hơn hôm nay).

### QC-4. Xưởng / đội thấy gì từ deal (C-33 phần xưởng; DM 3.3 câu 7)

**Ca:** 9 (xưởng không biết cọc), 25 (đội không gọi được khách khi bảo hành).

| Ai | Trước | Sau |
|---|---|---|
| QĐ B, ĐL C: tên dự án trên trang Hạn / Dự án | Tiêu đề deal nguyên văn (qua `tom_tat_the`) | Tiêu đề an toàn (QC-1, L3) |
| QĐ B, ĐL C: `thong_tin_lenh` | Tiêu đề deal, công ty bán, **tên Sale** | Tiêu đề an toàn, công ty bán, tên Sale (giữ: cần biết hỏi ai) |
| QĐ B: tiền cọc | Chỉ biết qua chữ Sale gõ trong mô tả (sai, ca 9) | Một dòng **"Cọc: đã xác nhận / chưa xác nhận"**, không số tiền. Nhãn "Chưa xác nhận cọc" nếu bàn giao theo ngoại lệ (QC-6) |
| ĐL C: SĐT khách khi thẻ đã kết thúc | Chặn, trừ người có quyền chốt | Theo câu QC-4b |

**Bảng / cột / hàm dự kiến:**
- `trang_thai_coc(deal) → text` ('da_xac_nhan' / 'chua' / 'khong_co_dot_coc'): nội bộ. Đọc đợt cọc (`ban_ghi_dot_tt`) và `khoan_thu` của đợt.
  Sau C-03 (`tai-chinh-ke-toan-v2.md`) mọi `khoan_thu` do kế toán xác nhận; khoản Sale báo nằm ở `bao_thu` và **không** tính.
  `thong_tin_lenh` thêm khoá `coc` (chỉ chuỗi trạng thái).
- `xem_sdt_lenh_lap` (nếu chọn QC-4b B): thẻ đã kết thúc vẫn cho **người tham gia thẻ đó** xem khi thẻ có sự cố chưa đóng hoặc đơn bảo hành mở; vẫn ghi nhật ký.

**Test chéo công ty bắt buộc:**
- T4-1 QĐ B: `thong_tin_lenh(thẻ B).coc` là một trong ba chuỗi; không có khoá số tiền, tên đợt có số tiền.
- T4-2 QĐ B không gọi được `trang_thai_coc` trực tiếp.
- T4-3 Xưởng D ngoài chuỗi: `thong_tin_lenh` chặn như cũ.
- T4-4 (QC-4b B) ĐL C thành viên thẻ đã kết thúc có sự cố mở → xem SĐT được, nhật ký có dòng; sự cố đã đóng → chặn; ĐL D không thành viên → chặn.

**Lui lại:** bỏ hàm `trang_thai_coc`, trả thân `thong_tin_lenh` / `xem_sdt_lenh_lap`. Nhật ký xem SĐT giữ nguyên.
**SIẾT / NỚI:** **NỚI nhỏ** — xưởng, đội thấy thêm trạng thái cọc (không số); đội thấy SĐT thêm trong trường hợp bảo hành / sự cố.

**[CHỜ ANH CHỐT] QC-4a — xưởng thấy dòng "Cọc: đã / chưa xác nhận"?** → **phiếu 2.9** (dòng này nằm trong phương án B).
- A. Giữ như nay: xưởng không thấy gì về cọc.
- B. Thấy dòng trạng thái, không số tiền.
- **Đề xuất: B.** T: xưởng không làm không công (ca 2, 9). P: không số tiền. Lệ: TT2 luật 3 [duyệt].
- **Trước khi có C-03** (khoản thu hai trạng thái): "đã xác nhận" chưa có nghĩa. Câu N10: hiện "đã ghi thu / chưa" (dễ hiểu nhầm như ca 9) hay **chờ C-03 mới bật**. **Đề xuất: chờ C-03.**

**[CHỜ ANH CHỐT] QC-4b — đội lắp xem SĐT khi bảo hành / sự cố trên thẻ đã kết thúc?** (chưa có trong phiếu: câu N4)
- A. Giữ như nay: chỉ người có quyền chốt (điều phối) đọc giúp.
- B. Người tham gia thẻ xem được khi thẻ còn sự cố mở hoặc đơn bảo hành mở; có nhật ký.
- **Đề xuất: B.** T: đội đi bảo hành gọi được khách (ca 25). P: chỉ đúng người, đúng lúc, có nhật ký. Phụ thuộc C-26 (bảo hành) nếu muốn xét "đơn bảo hành"; trước đó chỉ xét sự cố mở.

### QC-5. Tạm dừng / khoá thẻ ở công ty khác khi deal dừng (C-14; ERP 6.5)

**Ca:** 2 (thẻ xưởng mồ côi vẫn mua vật tư), 9 (không có "tạm dừng chờ tiền"), 13 (bớt hàng, xưởng không được báo).

| Ai | Trước | Sau |
|---|---|---|
| Sale A | Xoá / huỷ deal → thẻ cùng công ty khoá (468); thẻ công ty khác chỉ có tin "tạm dừng, hỏi Sale" tới phụ trách (thường không có) | Nút **"Tạm dừng lệnh"** trên deal: lý do (chờ cọc / khách hoãn / khách bớt / khách huỷ / khác) + chữ. Cùng công ty khoá ngay; công ty khác gửi **đề nghị dừng**. Nút **"Chạy lại"** theo L9 |
| KT A | Không làm được gì | Bấm được "Tạm dừng" lý do **chờ cọc** (sau C-01) |
| QĐ B | Tự đọc tin, tự huỷ yêu cầu vật tư | Thấy dải đỏ "Bên bán đề nghị dừng: <lý do>"; bấm **Nhận** (thẻ khoá như 468) hoặc **Từ chối** (bắt lý do, ví dụ "đã giao hàng"); quá N giờ thì quản lý của QĐ B được báo |
| Thu mua B | Không biết | Theo câu QC-5 (B2: yêu cầu "chờ mua" → "tạm dừng" ngay khi gửi) |
| ĐL C | Như QĐ B | Như QĐ B, trên thẻ Lắp đặt |
| Xưởng D ngoài chuỗi | — | Không thấy gì |

**Bảng / cột / hàm dự kiến:**
- Bảng `de_nghi_dung_lenh`: `id`, `he_sinh_thai_id`, `cong_ty_id` (= công ty **thẻ đích**, khoá ngoại ghép công ty), `ban_ghi_id` (thẻ đích), `deal_id`, `ly_do_ma` (check 5 giá trị), `ly_do` (≥ 3 ký tự),
  `nguoi_gui`, `gui_luc`, `trang_thai` ('cho' / 'da_nhan' / 'tu_choi' / 'da_go'), `nguoi_tra_loi`, `tra_loi_luc`, `ly_do_tra_loi`, `leo_thang_luc`. RLS bật; chỉ đọc qua hàm.
- Hàm `tam_dung_lenh(deal, ly_do_ma, ly_do)`: quyền "Bàn giao" trên deal (hoặc KT A với lý do chờ cọc, khi có C-01). Thẻ **cùng công ty**: ghi dòng `da_nhan` ngay (khoá). Thẻ **công ty khác**: ghi dòng `cho`.
  Không gửi số tiền. Báo phụ trách + quản đốc (`nguoi_quan_ly_module`) bên thẻ đích.
- Hàm `tra_loi_dung_lenh(id, nhan boolean, ly_do)`: quyền sửa thẻ đích (người công ty chủ thẻ).
- Hàm `chay_lai_lenh(deal, ly_do)`: theo L9; mọi dòng `cho` / `da_nhan` → `da_go`; yêu cầu "tạm dừng" do lệnh này → "chờ mua"; báo bên kia.
- `the_khoa_do_deal` (468): thêm giá trị `'dung'` khi thẻ có dòng `da_nhan` chưa gỡ (mọi công ty). Trigger khoá đổi cột và chặn thêm yêu cầu vật tư của 468 dùng lại, **không sửa `chuyen_buoc`**.
- Thợ chạy nền `nhac_dung_lenh_cho()`: dòng `cho` quá N giờ làm việc → báo quản lý (cùng công ty chủ thẻ, như 487); dừng quá 7 ngày → nhắc Sale.
- Kanban: nhãn "Dừng" (giao diện, đọc `the_khoa_do_deal`).

**Test chéo công ty bắt buộc:**
- T5-1 Sale A dừng deal: thẻ SX cùng công ty A khoá ngay; thẻ SX B có dòng `cho`, **chưa** khoá.
- T5-2 QĐ B bấm Nhận → thẻ B không chuyển cột được (trừ sang cột Huỷ), không thêm yêu cầu vật tư.
- T5-3 QĐ B bấm Từ chối không lý do → lỗi; có lý do → Sale A nhận tin.
- T5-4 Sale A gọi `tra_loi_dung_lenh` trên thẻ B → 42501 (không tự nhận thay xưởng).
- T5-5 Sale A gửi đề nghị tới thẻ của **deal khác** / thẻ xưởng D ngoài chuỗi → lỗi.
- T5-6 Thành viên chéo (282) của deal không gửi được.
- T5-7 Người công ty B không có quyền sửa thẻ B không trả lời được.
- T5-8 Tin gửi sang B, C: không có chữ số tiền (so mẫu).
- T5-9 Xưởng D: select `de_nghi_dung_lenh` = 0 dòng.
- T5-10 Sale A vẫn không có `xem` trên thẻ B sau khi gửi (không nới qua đường này).
- T5-11 (B2) Yêu cầu vật tư "chờ mua" của **đúng** thẻ B → "tạm dừng"; yêu cầu của thẻ khác ở B không đổi; "đã đặt" không đổi, chỉ báo người mua.
- T5-12 Chạy lại: lý do "chờ cọc" bị chặn khi chưa có cọc đã xác nhận / ngoại lệ; lý do "khách hoãn" do Sale A gỡ được, KT A không.

**Lui lại:** rollback bỏ bảng, hàm, nhánh `'dung'` của `the_khoa_do_deal`, thợ nền. Trước khi rollback: đưa yêu cầu "tạm dừng" do lệnh dừng về "chờ mua" (rollback tự làm, như 468). Thẻ hết khoá.
**SIẾT / NỚI:** **NỚI** — công ty A gửi được trạng thái "đề nghị dừng" và (B2) đổi trạng thái yêu cầu vật tư của công ty B. Không ai thấy thêm tiền / SĐT.

**[CHỜ ANH CHỐT] QC-5 — deal dừng: thẻ công ty khác thì sao?** → **phiếu 1.5**.
- A. Giữ như nay: khoá thẻ cùng công ty (468); công ty khác chỉ nhận tin.
- B1. Đề nghị dừng; xưởng bấm Nhận thì mới khoá và tạm dừng vật tư.
- B2. Như B1, nhưng yêu cầu vật tư "chờ mua" **tạm dừng ngay khi gửi** (đúng chữ phiếu 1.5 B).
- C. Tự khoá thẻ công ty khác ngay.
- **Đề xuất: B2.** T: xưởng không mua thêm tiền oan (ca 2), mà vẫn tự quyết phần đã làm. L: tạm dừng vật tư là chặn chi tiền, đảo lại được, không mất dữ liệu. Le: không đổi cột thẻ công ty khác khi chưa có người bên đó bấm.
  Nếu anh không trả lời câu 1.5, phiếu ghi đội làm B; đặc tả này hiểu là **B1** (không đổi dữ liệu công ty khác) cho tới khi anh nói B2.

**[CHỜ ANH CHỐT] QC-5b — hạn trả lời đề nghị dừng và quá hạn làm gì?** (chưa có trong phiếu: câu N7)
- A. Không hạn; chỉ nhắc.
- B. **4 giờ làm việc**, quá hạn báo quản lý bên xưởng; không tự khoá.
- C. Như B, quá thêm 4 giờ thì tự khoá.
- **Đề xuất: B.** T: xưởng có thời gian xem phần đã làm. L: giống mức 4 giờ làm việc bốn vai dùng cho đề nghị ngày lắp (DM C-31). Le: không tự đổi thẻ công ty khác.

### QC-6. Chặn cứng cổng tiền + ngoại lệ có người duyệt (C-12 phần trình)

**Ca:** 2, 9 (xưởng làm khi chưa cọc), 6, 19 (dời hạn đợt là qua cổng; ghi đè không ai biết).
**Phụ thuộc:** C-01 (vai Kế toán), C-03 (khoản thu "đã xác nhận": `tai-chinh-ke-toan-v2.md`, khoản Sale báo nằm ở bảng `bao_thu`, chỉ kế toán tạo `khoan_thu`),
C-13 (xin mở cổng: `giao-nhan-lap-bao-hanh.md` phần A, bảng `xin_mo_cong`, quyền `crm.duyet_mo_cong`).
Đặc tả này **không làm lại C-13**; chỉ phủ hai ngoại lệ còn lại (bàn giao trước cọc, dời hạn đợt đã tới hạn) và dùng **cùng quyền duyệt** `crm.duyet_mo_cong` để một người duyệt mọi ngoại lệ tiền.

| Ai | Trước | Sau |
|---|---|---|
| Sale A bàn giao SX khi cọc tới hạn chưa thu | Bàn giao được; 490 (chưa gộp) bắt lý do + báo | **Chặn.** Nút "Xin bàn giao trước cọc" (lý do) → phiếu ngoại lệ |
| Sale A dời hạn đợt đã tới hạn | Dời tự do → cổng tự mở (ca 19) | Thành phiếu ngoại lệ loại "dời hạn đợt" |
| Điều phối C ghi đè cổng giao | Tự ghi đè, lý do ≥ 10 ký tự; báo Sale (460) | Theo C-13 (`xin_mo_cong`, đặc tả giao nhận). Không thuộc đặc tả này |
| KT A | Không thấy deal (vai Nhân viên) | Duyệt / từ chối phiếu (theo câu QC-6) |
| Giám đốc A | — | Duyệt khi kế toán vắng / quá hạn (theo câu QC-6) |
| QĐ B | Không biết | Nhãn "Chưa xác nhận cọc" trên thẻ SX khi bàn giao theo ngoại lệ (QC-4a) |
| Cổng giao, đợt **không hạn** | Không tính (K1) | Hạn = ngày giao (phiếu 2.1 C) |

**Bảng / cột / hàm dự kiến:**
- Bảng `ngoai_le_tien`: `id`, `he_sinh_thai_id`, `cong_ty_id` (= **công ty bán**), `deal_id`, `dot_id` (đợt liên quan), `loai` ('ban_giao_chua_coc' / 'doi_han_dot'),
  `ly_do`, `tep_id` (ảnh UNC nếu có), `nguoi_xin`, `xin_luc`, `han_duyet`, `trang_thai` ('cho' / 'duyet' / 'tu_choi' / 'het_han'), `nguoi_duyet`, `duyet_luc`, `ly_do_duyet`.
  Ràng buộc: `nguoi_duyet <> nguoi_xin`. RLS bật; đọc qua hàm. (Giữ riêng với `xin_mo_cong` vì bảng đó gắn thẻ Lắp đặt và cột đích.)
- `xin_ngoai_le_tien(...)`, `duyet_ngoai_le_tien(id, duyet, ly_do)`: người duyệt theo câu QC-6b; kiểm bằng `co_quyen(công ty bán, 'crm.duyet_mo_cong')` (quyền của đặc tả giao nhận), không gõ cứng tên vai.
- Chặn bàn giao: trong `tao_the_san_xuat` (gộp thân với **490**, thay "bắt lý do" bằng "chặn trừ khi có phiếu `duyet` còn hiệu lực cho deal này").
- Chặn dời hạn đợt: trong `luu_dot_tt` (thân **481**, chữ ký mới của phiên not-tien): đợt đã tới hạn chưa thu đủ mà đổi hạn → cần phiếu `doi_han_dot` đã duyệt.
- `thieu_thanh_toan` (thân 460): đợt không hạn → hạn = ngày giao (nếu anh chọn 2.1 C).
- Ghi đè cổng giao: theo C-13 của đặc tả giao nhận (`duyet_mo_cong`), không sửa ở đây.

**Test chéo công ty bắt buộc:**
- T6-1 Sale A bàn giao sang xưởng B khi cọc tới hạn chưa xác nhận → lỗi; có phiếu đã duyệt → được; thẻ B có nhãn, không số tiền.
- T6-2 Sale A tự duyệt phiếu mình xin → lỗi (người duyệt khác người xin).
- T6-3 QĐ B đọc nhãn "Chưa xác nhận cọc" trên thẻ B: không số tiền; không gọi được `ds_ngoai_le_tien` (0 dòng).
- T6-4 Kế toán công ty B (công ty xưởng) duyệt phiếu của deal A → lỗi (quyền xét ở công ty bán).
- T6-5 KT A duyệt → được; phiếu hết hạn (`han_duyet` qua) → không dùng được.
- T6-6 Xưởng D ngoài chuỗi: 0 dòng phiếu.
- T6-7 Dời hạn đợt chưa tới hạn → không cần phiếu (không hồi quy).
- T6-8 Đợt không hạn: cổng xét theo ngày giao (nếu 2.1 C).

**Lui lại:** rollback bỏ bảng + hàm, trả thân 490 / 481 / 460. Phiếu đã duyệt mất hiệu lực, chặn trở về "bắt lý do" của 490.
**SIẾT / NỚI:** **SIẾT** chính (chặn bàn giao, chặn dời hạn đợt). **NỚI nhỏ:** người có `crm.duyet_mo_cong` ở A thấy phiếu; xưởng B thấy nhãn (không số).

**[CHỜ ANH CHỐT] QC-6a — có chặn cứng bàn giao khi chưa xác nhận cọc?** → **phiếu 2.9**.
- A. Giữ như nay (và 490): cảnh báo + lý do, không chặn. Trái TT2 luật 3. **Không đề xuất.**
- B. Chặn; ngoại lệ qua phiếu có người duyệt.
- C. Chỉ cảnh báo đỏ + lý do + báo kế toán.
- **Đề xuất: B** (giống phiếu). Le: đúng TT2 luật 3 [duyệt]. T: xưởng không làm không công. Nếu anh thấy B làm chậm đơn gấp thì chọn C.

**[CHỜ ANH CHỐT] QC-6b — ai duyệt ngoại lệ bàn giao trước cọc?** → phiếu 2.9 B ghi **giám đốc**; bốn vai thoả thuận **Sale sau hạn 1 ngày** (DM 3.2). Câu N8 cuối file.
- A. Giám đốc công ty bán (phiếu 2.9 B).
- B. Kế toán bên bán duyệt trước; kế toán vắng hoặc quá 1 ngày làm việc thì giám đốc.
- C. Kế toán trước; quá 1 ngày làm việc thì **Sale** tự bàn giao theo ngoại lệ có lý do (bốn vai).
- **Đề xuất: B.** Le: Sale là người xin bàn giao, nên không tự duyệt (người duyệt khác người đề nghị, D13). T: kế toán là người biết tiền về chưa; giám đốc chỉ khi kế toán vắng. L: cùng khung với phiếu 3.2.

**Câu khác của QC-6 đã có trong phiếu:** cổng giao chặn theo tiền, đợt không hạn → **phiếu 2.1** (đề xuất C).
Người duyệt mở cổng (**phiếu 3.2**) và người trực ngoài giờ (**phiếu 3.5**) thuộc C-13, đặc tả giao nhận. QC-6b dùng cùng quyền duyệt với 3.2. Khác một chỗ: nếu anh chọn 3.2 B (kế toán vắng thì Sale duyệt), ngoại lệ **bàn giao** vẫn không cho Sale của deal duyệt, vì chính Sale là người xin.

### QC-7. Người dự phòng, chuyển hàng loạt khi nghỉ, trưởng nhóm thấy deal chưa bàn giao (C-36)

**Ca:** 3 (Sale nghỉ, 2 deal treo, đề nghị treo, khách gọi không ai trả lời).

| Ai | Trước | Sau |
|---|---|---|
| DP A (người dự phòng, cùng công ty) | Không có khái niệm | Khi Sale A **vắng** (đơn nghỉ đã duyệt phủ hôm nay): tự thành thành viên "Tham gia" trên deal đang chạy của Sale A; nhận tin + đề nghị. Sale A về: tự gỡ |
| QL A (quản lý trực tiếp) | Thấy deal của Sale A nếu vai có phạm vi "tham gia" **và Sale A còn làm**. Sale A nghỉ → **mất** | Thấy danh sách "Deal chưa có người giữ" **của nhóm mình**, kể cả của người đã nghỉ; chuyển hàng loạt sang người cùng công ty |
| Người cho nghỉ việc (nhân sự) | Cho nghỉ, thẻ ở lại tên người cũ | Màn cho nghỉ hiện "còn N thẻ đang mở"; chọn người nhận → chuyển rồi mới cho nghỉ (không chặn nếu không chọn: thẻ hiện ở danh sách của QL A) |
| QT | `deal_khong_nguoi_giu` (487, chưa gộp) | Không đổi |
| Danh sách "Đổi phụ trách" | Chỉ tên | Thêm vai / phòng (giao diện, làm ngay) |
| Người công ty khác | — | Không thấy gì thêm |

**Bảng / cột / hàm dự kiến:**
- `thanh_vien.du_phong_id uuid` (người dự phòng **cùng công ty**, ràng buộc kiểm trong hàm lưu). Đặt trong hồ sơ (theo phiếu 3.4 B).
- `ban_ghi_nguoi.du_phong_cho uuid` (null = dòng thường): đánh dấu dòng thêm do dự phòng, để gỡ đúng dòng.
- Thợ chạy nền `dat_du_phong()`: mỗi sáng; Sale vắng → thêm dòng "Tham gia" cho DP trên deal / khách đang chạy Sale phụ trách; hết vắng → gỡ dòng có `du_phong_cho`. Báo DP danh sách deal.
  Dùng phạm vi "tham gia" sẵn có, **không sửa `pham_vi_ban_ghi`**. Nếu vai của DP không có phạm vi "tham gia" thì DP không thấy: hàm lưu dự phòng báo trước.
- `deal_khong_nguoi_giu(công ty)` (487): mở thêm cho **quản lý trực tiếp** (dòng thành viên gần nhất của phụ trách có `quan_ly_id` = người gọi, cùng công ty) — chỉ thấy deal của nhóm mình. Sửa thân 487 (gộp với phiên not-crm).
- `chuyen_the_hang_loat(ds thẻ, người nhận, lý do)`: người gọi là QL trực tiếp như trên, hoặc có `crm.chot` phạm vi công ty, hoặc QT. Người nhận đang làm ở công ty của thẻ.
  Chuyển phụ trách + đề nghị chờ duyệt (`de_nghi_doi_han`) sang người nhận; nhật ký từng thẻ; báo người nhận. Chỉ thẻ CRM của công ty người gọi.
- **Không sửa `cho_nghi_viec`** (thân 350, vùng lương đội AI) và `gui_thong_bao` (023). Màn cho nghỉ (`ChoNghiViec.jsx`) gọi `chuyen_the_hang_loat` trước.

**Test chéo công ty bắt buộc:**
- T7-1 Đặt DP ở công ty khác → lỗi.
- T7-2 Sale A vắng: DP A thấy deal của Sale A; **không** thấy deal của Sale khác; hết vắng → mất.
- T7-3 DP A không thấy thẻ SX / Lắp đặt ở công ty B (dòng chỉ thêm trên deal).
- T7-4 Sale A nghỉ: QL A thấy deal của Sale A trong `deal_khong_nguoi_giu`; QL của nhóm khác → không thấy; QL A kiêm nhiệm ở công ty B → không thấy deal của B.
- T7-5 `chuyen_the_hang_loat` sang người công ty khác → lỗi; thẻ của công ty khác trong danh sách → lỗi cả lô (không chuyển nửa chừng).
- T7-6 Đề nghị đổi hạn chờ Sale A → chuyển sang người nhận; xưởng B vẫn thấy đề nghị như cũ (không thấy thêm).
- T7-7 `nv_xem_ban_ghi` và `pham_vi_ban_ghi` cùng kết quả cho DP (test 188).

**Lui lại:** rollback chạy gỡ mọi dòng `du_phong_cho` trước, rồi bỏ cột, thợ nền, hàm; trả thân 487. Phụ trách đã chuyển giữ nguyên (đúng ý người bấm, có nhật ký).
**SIẾT / NỚI:** **NỚI** — DP thấy và sửa deal của Sale A khi vắng; QL A thấy deal của người đã nghỉ. Trong một công ty; không mở chéo công ty.

**[CHỜ ANH CHỐT] QC-7a — Sale vắng / nghỉ thì ai nhận deal?** → **phiếu 3.4**.
- A. Giữ như nay: chỉ QT đổi phụ trách từng thẻ.
- B. Người dự phòng (hồ sơ) + QL trực tiếp thấy deal chưa có người giữ và chuyển hàng loạt; đề nghị treo báo trưởng nhóm (487).
- C. Trưởng nhóm tự động thấy mọi deal của nhóm.
- **Đề xuất: B** (giống phiếu). T: khách không bị bỏ (ca 3). L: chỉ mở cho DP khi vắng và QL trực tiếp, không mở cả nhóm.

**[CHỜ ANH CHỐT] QC-7b — người dự phòng làm được gì khi Sale vắng?** (chưa có trong phiếu: câu N5)
- A. Chỉ xem + nhận tin.
- B. Như thành viên "Tham gia": xem, sửa, duyệt đề nghị đổi hạn; **không** bàn giao, không chốt, không xem tiền (theo vai của DP).
- C. Như phụ trách (thêm bàn giao, chốt).
- **Đề xuất: B.** T: DP trả lời được xưởng và khách. L: dùng phạm vi sẵn có, không đổi hàm quyền chung. P: tiền vẫn theo quyền vai của DP. "Vắng" = đơn nghỉ đã duyệt phủ hôm nay (câu N5 kèm hỏi định nghĩa này).

**[CHỜ ANH CHỐT] QC-7c — quản lý trực tiếp cũ thấy deal của người đã nghỉ?** (chưa có trong phiếu: câu N6)
- A. Không; chỉ QT (487).
- B. QL trực tiếp cũ thấy danh sách và chuyển được (không xem tiền thêm).
- **Đề xuất: B.** T: QL biết khách của nhóm mình. Le: hôm nay QL đã thấy deal đó khi người kia còn làm; B chỉ giữ lại quyền đó sau khi nghỉ, cho đúng việc chuyển.

### QC-8. PM giao / sửa việc và hạn trên thẻ công ty khác: vai "PM của deal" (ERP 1.8, 3.6, 6.4 phần sửa)

| Ai | Trước | Sau (phương án đề xuất) |
|---|---|---|
| Sale A trên thẻ SX B / Lắp đặt C | Không giao việc, không sửa hạn; gửi đề nghị đổi hạn (415); đổi ngày / giờ giao Lắp đặt (402) | Thêm **"Đề nghị việc"**: Sale ghi tên việc + hạn mong muốn + lý do; QĐ B bấm Nhận (việc được tạo trên thẻ B, người giao = QĐ B) hoặc Từ chối. Không sửa thẳng |
| QĐ B | — | Nhận / từ chối đề nghị việc |

**Bảng / cột / hàm dự kiến (nếu anh chọn B):**
- Dùng lại `de_nghi_doi_han` thêm `loai = 'viec'`? Không hợp (cột hạn cũ / mới). Đề xuất bảng nhỏ `de_nghi_viec` (`cong_ty_id` = công ty thẻ đích, `ban_ghi_id`, `ten`, `han`, `ly_do`, `nguoi_gui`, `trang_thai`, `viec_id`, …), cùng khung với `de_nghi_dung_lenh`.
- `gui_de_nghi_viec(thẻ, ten, han, ly_do)`: `pm_cua_chuoi`. `tra_loi_de_nghi_viec(id, nhan, ly_do)`: quyền sửa thẻ đích; Nhận thì gọi hàm tạo việc sẵn có (`luu_viec_ban_ghi`).
- Hạn thẻ (ERP 3.6): **không mở** sửa thẳng; 415 đã đủ (ERP tự ghi "nếu anh không mở, 3.5 đủ dùng").
- Nếu anh chọn C (sửa thẳng): hàm riêng `pm_giao_viec`, không qua `pham_vi_ban_ghi`; chỉ thêm việc, không sửa việc của xưởng.

**Test chéo công ty bắt buộc:** T8-1 Sale A gửi đề nghị việc cho thẻ B trong chuỗi: được; thẻ ngoài chuỗi: lỗi. T8-2 Sale A tự Nhận: 42501. T8-3 QĐ B Nhận → việc nằm trên thẻ B, Sale A **vẫn không** select được việc đó trực tiếp (chỉ qua bản hẹp QC-2). T8-4 Xưởng D: 0 dòng. T8-5 thành viên chéo không gửi được.
**Lui lại:** bỏ bảng + hàm; việc đã tạo giữ trên thẻ B (là việc của xưởng).
**SIẾT / NỚI:** NỚI nhỏ (gửi đề nghị sang công ty khác). Nếu C: NỚI lớn (sửa thẻ công ty khác).

**[CHỜ ANH CHỐT] QC-8 — PM có được giao việc / sửa trên thẻ công ty khác?** → **phiếu 1.1** (phương án C của phiếu là sửa thẳng).
- A. Giữ như nay: nhắc + đề nghị đổi hạn.
- B. Đề nghị việc, xưởng bấm Nhận.
- C. PM thêm việc thẳng trên thẻ công ty khác.
- **Đề xuất: B, ở Đợt 3**, sau QC-2. Le: giữ xưởng là chủ thẻ. L: ERP kết luận đề nghị – duyệt giải phần lớn nhu cầu mà không đổi quyền. T: PM vẫn đẩy được việc.

### QC-9. Bảng việc của mọi dự án của tôi (ERP 1.7)

- **Phần công ty mình:** không đổi quyền; gom `ds_viec_nhom` (255) theo mọi deal Sale phụ trách. **Không cần trình.**
- **Phần thẻ công ty khác:** chỉ các dòng việc lấy từ bản hẹp QC-2 (tên, xong / chưa, hạn). Chỉ làm **sau khi anh chốt QC-2a = B**.
- Hàm dự kiến: `viec_cac_du_an_cua_toi()` gọi `xem_the_chuoi` cho từng thẻ (giới hạn số deal, ví dụ 50, có phân trang).
- **Test chéo công ty:** T9-1 Sale A chỉ thấy việc của thẻ trong chuỗi deal mình; T9-2 không có tên người làm của công ty khác; T9-3 Sale A2 cùng công ty không thấy việc chuỗi của Sale A.
- **Lui lại:** bỏ hàm. **SIẾT / NỚI:** không nới thêm ngoài QC-2.

### QC-10. Phụ thuộc việc giữa các thẻ trong chuỗi (ERP 1.5)

- ERP xếp **P3**: cổng giai đoạn và quy định 7 ngày đã giữ thứ tự lớn.
- Nếu làm: cột `ban_ghi_viec.cho_viec_id` (việc trên deal) → việc ở thẻ xưởng hiện "Chờ bên bán: <tên việc> — chưa xong". Xưởng thấy **trạng thái một việc của deal** (nới nhỏ chiều ngược).
- **[CHỜ ANH CHỐT] QC-10** (chưa có trong phiếu; ERP 1.5 ghi "cần anh duyệt"): A. Để sau (không làm). B. Làm sau QC-2.
  **Đề xuất: A** (để sau). L: chưa ca nào trong 30 ca kẹt vì thiếu phụ thuộc chéo thẻ.
- Khi làm: test chéo công ty xưởng chỉ thấy tên + trạng thái việc được nối, không thấy việc khác của deal; lui lại = bỏ cột.

### QC-11. @nhắc người công ty khác trong bình luận (ERP 4.7)

- Hiện nay: `nguoi_nhac_ban_ghi` chỉ gợi ý người công ty của thẻ; `nhac_chuoi` (404) nhắc phụ trách thẻ bên kia.
- Bình luận luồng chuỗi (QC-2) đã báo **phụ trách + quản đốc** bên chủ thẻ. Phần lớn nhu cầu @nhắc được phủ.
- **[CHỜ ANH CHỐT] QC-11** (chưa có trong phiếu; ERP 4.7 ghi "cần anh duyệt"):
  A. Giữ như nay + luồng chuỗi QC-2. B. @ theo **vai** ("@Phụ trách", "@Quản đốc") không lộ danh sách tên. C. Mở danh sách người công ty bên kia.
  **Đề xuất: A.** P: không lộ danh sách nhân sự (ranh giới 4). L: QC-2 đã báo đúng người.
- Nếu chọn B: test chéo công ty — gợi ý @ cho Sale A không chứa tên người công ty B; tin tới đúng phụ trách / quản đốc B.

### QC-12. Kênh ra ngoài: đội lắp thuê ngoài báo qua form, cổng khách (ERP 6.6, 6.7)

- Đây là **kênh đưa dữ liệu ra ngoài hệ sinh thái**. Đã có câu: **phiếu 7.2** (đề xuất A: chưa mở kênh nào) và **Q-LĐ4** ở phiếu 5.5 (đơn vị lắp ngoài chỉ ghi tên, điều phối ghi thay).
- Đặc tả này **không thiết kế bảng**. Khi anh mở một kênh: mỗi kênh một đặc tả riêng, có test chéo công ty và test "người ngoài không thấy hơn bản hẹp QC-2".
- **Đề xuất:** giữ A của phiếu 7.2.

---

## 4. Hiện thực hoá (màn, luồng, người dự phòng)

- **Trang dự án** (`/du-an/:deal`): thẻ công ty khác có nút "Xem chi tiết (chỉ đọc)" khi người xem là PM của chuỗi → mở bản hẹp QC-2, có ô bình luận luồng chuỗi. Không nút sửa nào.
- **Hộp bàn giao SX:** ô "Ghi chú cho xưởng" (gợi ý từ trường kỹ thuật dòng hàng, dòng chữ "Xưởng đọc được ô này"); xem trước tiêu đề thẻ xưởng sẽ thấy.
  Cọc chưa xác nhận: nút "Bàn giao" thành "Xin bàn giao trước cọc" (QC-6).
- **Deal:** nút "Tạm dừng lệnh" / "Chạy lại" (QC-5); dải trạng thái từng thẻ con "chờ xưởng nhận / đã dừng / bị từ chối".
- **Thẻ SX / Lắp đặt:** dải đỏ đề nghị dừng với hai nút Nhận / Từ chối; nhãn "Dừng", "Chưa xác nhận cọc" trên Kanban (C-37 dùng chung).
- **Hồ sơ nhân viên:** ô "Người dự phòng". **Màn cho nghỉ việc:** bước "Chuyển N thẻ đang mở cho …".
- **Màn "Deal chưa có người giữ"** cho QL trực tiếp và QT; **màn "Ngoại lệ tiền chờ duyệt"** cho kế toán / giám đốc.
  Mỗi trang mới: khai báo trong `frontend/src/lib/phanHe.js` và mô tả trong `backend/src/ai/kien-thuc/huong-dan.json` (CLAUDE.md 4).
- **Bộ lọc** các danh sách mới: nút + hộp thoại kéo được (`HopLoc`), theo `docs/05-quy-tac-giao-dien.md`.
- **AI:** không đọc bản hẹp, không gửi đề nghị thay người (phiếu 7.1 A). Tắt AI việc vẫn chạy bằng người.
- **Người dự phòng của chính luồng:** đề nghị dừng không ai trả lời → quản lý bên xưởng (L8); phiếu ngoại lệ kế toán vắng → giám đốc (QC-6b); Sale vắng → DP (QC-7).
- **Cửa đọc danh sách ngay PR đầu** (TT5 luật 2): `ds_de_nghi_dung_lenh`, `ds_ngoai_le_tien`, `deal_khong_nguoi_giu` có trong cùng PR với bảng.

## 5. Báo cáo hoá

- Nhật ký (`nhat_ky`, cùng giao dịch): gửi / nhận / từ chối / gỡ đề nghị dừng; xin / duyệt / từ chối ngoại lệ tiền; chuyển thẻ hàng loạt (từng thẻ); đặt / gỡ dự phòng; xem SĐT (đã có).
  Không ghi SĐT, số tiền vào nhật ký hay tin.
- Đếm tự động: đề nghị dừng chờ quá hạn; ngoại lệ tiền theo người duyệt và theo loại mỗi tháng; deal không người giữ quá 1 ngày làm việc.
- Cảnh báo: đề nghị dừng quá N giờ; ngoại lệ hết hạn chưa duyệt; dừng quá 7 ngày; Sale nghỉ còn thẻ mở.
- "Hỏng âm thầm bao lâu thì có người biết?": tối đa N giờ (đề nghị dừng) / 1 ngày làm việc (deal không người giữ).

## 6. Sửa chữa hoá

- Mỗi lần từ chối đề nghị dừng, mỗi ngoại lệ tiền được duyệt: ghi lý do. Ba tháng một lần đọc lại: ngoại lệ lặp nhiều ở một Sale / một lý do → đề xuất sửa luật (bảng luật có phiên bản).
- Mỗi lần QT phải đổi phụ trách tay vì không có DP: ghi, để xem có cần bắt buộc người dự phòng không.
- Con số N giờ, 7 ngày, 1 ngày làm việc: dòng luật có phiên bản, đổi không sửa code.

## 7. Kiểm chứng (xong khi)

- Mỗi PR: test SQL mới **đỏ trên migration trước đó, xanh sau**; `node scripts/test-sql-pglite.mjs` dòng cuối **y = 0 và N = 0**; backend `node --test` đạt; số và SHA ghi trong thân PR.
- Mọi ca test T*-* ở mục 3 có mặt trong `database/tests/`; thiếu test chéo công ty = CHẶN (CLAUDE.md 2.5).
- Soát phiên mới 0 CHẶN + **Codex 0 CHẶN** (quyền, dữ liệu khách, tiền).
- PGlite không thử được đồng thời và PostgREST thật: ghi đề nghị dừng hai người cùng bấm, thợ nền dự phòng chạy song song → kiểm trên Postgres thật trước deploy (`docs/14-mong.md` mục 5.1).
- Chạy lại ca 2, 3, 9, 13 trên dev sau Đợt 2b: ca kết thúc trong hệ thống, không gọi điện ngoài.

---

## 8. Chia đợt

Mỗi dòng là **một PR nhỏ**, đi lần lượt. Đợt sau chỉ bắt đầu khi anh đã chốt câu ghi ở cột "Chờ".

| Đợt | PR | Gồm | Chờ | SIẾT / NỚI |
|---|---|---|---|---|
| 2a | — | (Không thuộc đặc tả này, làm ngay theo DM Đợt 1) C-14 cùng công ty: lý do dừng khác 468, nhãn Kanban; C-36 danh sách "Đổi phụ trách" có vai / phòng; gộp 487, 490 | Không | SIẾT |
| 2b-1 | QC-1 | Ghi chú cho xưởng, tiêu đề tự sinh, L3 cho `tom_tat_the` / `thong_tin_lenh` | Phiếu 1.2; N2, N3 | SIẾT |
| 2b-2 | QC-3 | Vai chỉ xem / phạm vi 477 | N1 | SIẾT |
| 2b-3 | QC-2 | Bản hẹp + luồng chuỗi | Phiếu 1.1, 1.3; N9; 402–404 đã gộp | NỚI |
| 2b-4 | QC-5 | Đề nghị dừng thẻ công ty khác | Phiếu 1.5; N7 | NỚI |
| 2b-5 | QC-7 | Người dự phòng, chuyển hàng loạt, QL thấy deal không người giữ | Phiếu 3.4; N5, N6; 487 đã gộp | NỚI |
| 2c-1 | QC-4 | Dòng "Cọc", SĐT bảo hành | Phiếu 2.9; N4, N10; C-03 | NỚI nhỏ |
| 2c-2 | QC-6 | Phiếu ngoại lệ tiền, chặn cứng bàn giao trước cọc / dời hạn đợt; đợt không hạn tính theo ngày giao | Phiếu 2.1, 2.9; N8; C-01, C-03, C-13 (quyền `crm.duyet_mo_cong`) | SIẾT (+ NỚI nhỏ) |
| 3-1 | QC-8 | Đề nghị việc | Phiếu 1.1 | NỚI nhỏ |
| 3-2 | QC-9 | Bảng việc mọi dự án | QC-2 xong | Không thêm |
| 3-3 | QC-10, QC-11 | Chỉ khi anh chọn làm | QC-10, QC-11 | NỚI nhỏ |
| — | QC-12 | Không làm | Phiếu 7.2 | — |

**Va chạm với phiên khác (gộp thân, số lớn thắng):** `tao_the_san_xuat` (490), `tao_sx_con` (491), `tao_the_ldvc` (495–497), `luu_dot_tt` (481), `deal_khong_nguoi_giu` (487), `thieu_thanh_toan` / `ghi_de_cong_giao` (460), `the_khoa_do_deal` (468).
Không đụng 5 hàm chung; nếu `luong_den` chép mô tả deal thì phần đó qua cổng CLAUDE.md 2.3.

---

## 9. Câu cần anh chốt

### 9.1 Câu đã có trong phiếu (đặc tả này dùng)

| Câu phiếu | Chức năng | Đề xuất của đặc tả | Khác phiếu? |
|---|---|---|---|
| 1.1 | QC-2, QC-8 | B (xem chỉ đọc + bình luận); sửa thẳng không làm, thay bằng đề nghị việc | Khớp "A ngay, B sau" |
| 1.2 | QC-1 | C (tên viết tắt) | Khớp; thêm hai đường lộ `tom_tat_the`, `thong_tin_lenh` |
| 1.3 | QC-2, QC-4 | B | Khớp |
| 1.5 | QC-5 | B2 | Khớp chữ phiếu; nêu rõ B1 / B2 |
| 2.1 | QC-6 | C | Khớp |
| 2.9 | QC-4a, QC-6a | B | Khớp phần chặn; **khác người duyệt** (N8) |
| 3.2 | (C-13, đặc tả giao nhận) | — | Chỉ nhắc: QC-6b dùng cùng quyền duyệt; Sale không tự duyệt bàn giao của mình |
| 3.4 | QC-7 | B | Khớp; thêm N5, N6 |
| 7.2 | QC-12 | A | Khớp |

### 9.2 Câu **chưa có** trong phiếu (nên thêm khi sửa phiếu)

| Mã | Câu hỏi | Phương án | Đề xuất |
|---|---|---|---|
| N1 | Sale trên thẻ xưởng **cùng công ty** (477): xem + sửa hay chỉ xem? | A giữ 477 · B vai "Chỉ xem" thật · C bỏ 477, dùng bản hẹp | B |
| N2 | "Ghi chú cho xưởng" (không chép mô tả deal) áp cho cả xưởng **cùng công ty**? | A giữ · B áp | B |
| N3 | Tên deal còn ghép SĐT ("Tên — 09…") không? | A giữ (chặn ở đường ra) · B bỏ, tìm theo SĐT khách | A |
| N4 | Đội lắp xem SĐT trên thẻ đã kết thúc khi còn sự cố / bảo hành mở? | A giữ · B cho người tham gia, có nhật ký | B |
| N5 | Người dự phòng làm được gì khi Sale vắng; "vắng" tính thế nào? | A chỉ xem · B như "Tham gia" · C như phụ trách | B; vắng = đơn nghỉ đã duyệt |
| N6 | Quản lý trực tiếp cũ thấy và chuyển deal của người **đã nghỉ**? | A chỉ QT · B QL cũ | B |
| N7 | Hạn xưởng trả lời đề nghị dừng; quá hạn làm gì? | A không hạn · B 4 giờ làm việc, báo QL · C quá thêm thì tự khoá | B |
| N8 | Ai duyệt ngoại lệ bàn giao trước cọc? (phiếu 2.9 B: giám đốc; bốn vai: Sale sau hạn) | A giám đốc · B kế toán rồi giám đốc · C kế toán rồi Sale | B |
| N9 | Sale xem tệp nào của thẻ xưởng / đội? | A không · B tệp đánh dấu chia sẻ · C mọi tệp | B |
| N10 | Dòng "Cọc" cho xưởng trước khi có khoản thu "đã xác nhận" (C-03)? | A hiện "đã ghi thu / chưa" · B chờ C-03 | B |
| N11 | Phụ thuộc việc giữa thẻ (ERP 1.5) | A để sau · B làm sau QC-2 | A. **Đã chốt [pkmax-bit 18/12, "Theo đề xuất cả 7"]** |
| N12 | @nhắc người công ty khác (ERP 4.7) | A giữ + luồng chuỗi · B @ theo vai · C mở danh sách | A |

---

## 10. Giới hạn

- Đặc tả dựa trên đọc mã: `282`, `249`, `281`, `285` (đầu file), `298`, `402`, `460` (đầu), `468`, `477`, `487` (nhánh not-crm, đầu file), `350` (đầu `cho_nghi_viec`), `188`, `243`; ghi chú bàn giao của các phiên 465–468, 475–477, 480–497.
  **Chưa đọc thân:** `luong_den`, `gui_thong_bao`, `luu_viec_ban_ghi`, `co_quyen_ban_ghi` (015), các hàm của 480–497 ngoài phần đầu. Chưa chạy test nào.
- Tên bảng / cột / hàm ở mục 3 là **dự kiến**; phiên viết code kiểm trùng tên và chọn số migration.
- C-01, C-03 ở `tai-chinh-ke-toan-v2.md`; C-13 ở `giao-nhan-lap-bao-hanh.md` (cả hai do phiên khác soạn cùng ngày, tôi chỉ đọc phần bảng / quyền). QC-4a, QC-6 dựa vào đó; hai đặc tả kia đổi thì QC-4a, QC-6 sửa theo.
- Các câu chờ anh: phương án ghi "Đề xuất" chỉ là đề xuất của đội; lời duyệt phải là lời anh nói trực tiếp cho đúng câu (CLAUDE.md 2.7).

---

## Bản vẽ Stitch

Project Stitch `8369636615145157416` ("QLCV2 · Đ2-3 Tiền, hợp đồng, giao nhận, quyền"). Danh sách đủ và lý do dùng project riêng: [`../32-stitch-dot2-3.md`](../32-stitch-dot2-3.md). Bản vẽ [đề xuất], chưa ai duyệt giao diện; chưa xem ảnh từng màn.

| Mã | Màn | Id màn | Minh hoạ | Câu phiếu |
|---|---|---|---|---|
| QC1 | Chờ tôi duyệt (kế toán / giám đốc, điện thoại): xin mở cổng, bàn giao trước cọc, hoàn tiền | `f163a1f6c08544ed873643247cf5e229` | QC-6; C-13; C-06 | 2.1, 2.9, 3.2, 3.5, 2.7 |
| QC2 | Sale xem thẻ xưởng công ty khác: bản hẹp, chỉ đọc, trao đổi với xưởng | `77cc2b12884745619f4ba016c8aa7016` | QC-2 | 1.1, 1.3, QC-2b |
| QC3 | Ai thấy gì giữa các công ty (bảng để anh duyệt) | `46fe4d2e99f645aaa38e5bd682570894` | QC-1…QC-4 | 1.1, 1.2, 1.3, 2.4, 2.9, QC-4b |
| QC4 | Deal chưa có người giữ + người dự phòng (quản lý nhóm) | `61d02efb02b2480b87adb63f40d98480` | QC-7 | 3.4, QC-7b, QC-7c |

QC1 gộp ba loại duyệt vào một danh sách trên điện thoại (chọn của bản vẽ; đặc tả vẫn có trang riêng). Đề nghị dừng (QC-5) bản điện thoại: màn GN3.
**Chưa vẽ:** hộp bàn giao có "Ghi chú cho xưởng" (QC-1), dải đề nghị dừng trên thẻ desktop (QC-5), QC-8…QC-12.
