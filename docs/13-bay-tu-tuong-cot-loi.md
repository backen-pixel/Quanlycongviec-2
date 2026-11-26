# 13 — Bảy tư tưởng cốt lõi

Luật nền mà mọi phần của QLCV-2 phải giữ. Chuyển vào repo ngày 26/11/2026 từ tài liệu "Tư tưởng cốt lõi" T-452 của đội AI (sổ đội AI, không có trong repo). Chỉ giữ quyết định và luật. Không chép: đối chiếu mã, chỗ mã đang lệch, câu hỏi cũ, bản đồ 18 miền (luật từng miền tra ở `M2:docs/modules/`, xem dòng "Nguồn" dưới).

**Trạng thái chung.** Bảy tư tưởng TT1–TT7 là "lõi tư tưởng" của main2 mà QLCV-2 lấy về: **đã chốt** ở [ADR-0001](adr/0001-nen-xay-qlcv2.md) mục D2, D4 (anh Hùng, 23/11/2026). Phần mềm mới xây ở repo này (ADR-0001 D1); main2 chỉ là kho luật để tra. Tên bảng, cột **mới** nhắc dưới đây (vd. `han_goc`, `tu_hop`) là **đề xuất**, chưa chốt.

**Nhãn:** **[duyệt]** anh Hùng đã nói hoặc đã duyệt văn bản nguồn · **[mặc định]** đang áp, anh đổi được · **[đề xuất]** đội AI đề xuất, chưa duyệt · **[chờ anh]** còn mở. Dòng **Thay cho** ghi bản cũ đã bị thay.

**Nguồn ngoài repo này:** `Q1:` = repo cũ `backen-pixel/Quanlycongviec`, nhánh `main`. `M2:` = nhánh `main2` của repo cũ (dừng code mới, chỉ đọc). **A30** = `Q1:docs/adr/0030-kien-truc-bat-thuc.md` (bốn tầng; anh duyệt hướng 04/11/2026).

## 0. Cách áp chung

- **Ít luật, đo kết quả** [duyệt 21/11]: không thêm bước duyệt hay luật khi chưa cần. Ưu tiên nhật ký và đo (lãi gộp từng dự án) hơn duyệt trước. Các luật "hai người" dưới đây chỉ áp ở chỗ đã chốt là cần hai người.
- **Luật là tính chất phải giữ, không phải cấu trúc bảng.** QLCV-2 giữ mô hình thẻ `ban_ghi` mà vẫn đúng tư tưởng. Vd. dự án không bắt buộc bảng riêng; tiền không bắt buộc bảng riêng nhưng bắt buộc sổ chỉ ghi thêm.
- Muốn làm khác một luật nền: ghi lý do tứ hợp (TT6) và hỏi anh Hùng. Không âm thầm sửa.
- **Thứ tự kéo mã về đúng luật** (mục 5 của bản T-452): **đã bị thay** bởi `docs/adr/0002-xuong-main1-tu-tuong-main2.md` (Móng → Phòng → Nội quy).

## TT1 — Bốn tầng: cửa vào → điểm chốt → quyền → sổ

**Trạng thái:** [duyệt] theo A30. ADR-0001 D2 gọi TT1 cùng TT3 là "xương sống của main2". \
**Nội dung.** Mỗi tầng làm một việc, có một luật không được phá, chỉ nói với tầng khác qua một cửa (A30). Vòng anh nêu "lấy dữ liệu → xử lý → sắp xếp lưu trữ → rút kinh nghiệm" (`docs/09-de-xuat-he-thong-erp.md:12`) chính là bốn tầng: lấy dữ liệu = T1, xử lý có người chốt = T2, sắp xếp lưu trữ = T4, rút kinh nghiệm = T3 đọc từ T4 (KPI, sửa luật).

| Từ → Tới | Được | Không được |
|---|---|---|
| T1 → T4 | Ghi **bản ghi nhận** (`tin_vao`, tin hội thoại, ảnh, phiếu nhập tay chưa duyệt) kèm nguồn, giờ, kênh | Đổi trạng thái có hệ quả |
| T1 → T2 | Tạo **việc chờ chốt** ("có lead mới, chờ người chia") | Tự chốt thay người |
| T2 → T3 | Hỏi **một hàm** (`co_quyen`, `co_quyen_ban_ghi`) | Tự viết kiểm quyền riêng trong route |
| T2 → T4 | Ghi trạng thái **và** dòng sổ (+ lý do tứ hợp) **cùng một giao dịch** | Đổi trạng thái không để dòng sổ; xoá cứng |
| T3 → T4 | Đọc sổ để tính KPI; luật lưu có phiên bản | KPI nhập tay; đổi luật không qua điểm chốt |
| T4 → ra ngoài | Báo cáo, KPI, AI **chỉ đọc** | Ghi ngược vào sổ |
| Luật tự động tất định đã duyệt | Chạy thay người (vd. `luong` đã phát hành, chia lead xoay vòng); ghi mã luật + phiên bản | AI không phải "luật tất định đã duyệt" |

**T1 — Cửa vào: chỉ ghi nhận, không quyết** (webhook Facebook/Zalo, nhập tay, job nền, kéo thẻ Kanban).
1. Chỉ ghi điều thấy được + nguồn + giờ + kênh + người/thiết bị. Không suy đoán, không chấm điểm người.
2. Một tín hiệu đến hai lần chỉ có một bản (khoá duy nhất theo mã ngoài).
3. Chưa chắc thì **không tự gắn** vào khách hay thẻ có sẵn. Trùng SĐT chỉ đánh dấu "có thể trùng", người quyết.
4. Không tự chuyển `buoc`, không tự đổi tiền, hạn. Kéo thẻ là ghi nhận; hệ quả của nó (sinh việc, đổi hạn) đi qua T2.
5. Chỉ thu dữ liệu cá nhân cần cho việc (NĐ 13/2023). Kênh mới phải khai cột PII **trước** khi bật.

**T2 — Điểm chốt: người chốt, có lý do** (`chuyen_buoc`, nút duyệt trong `luong`, huỷ/thua thẻ, chốt kỳ lương, cho nghỉ việc, ẩn danh khách, sửa ma trận quyền, phát hành luồng).
1. Mọi thay đổi có hệ quả có **người chốt**. Server xác lập người chốt, không lấy từ body.
2. Trạng thái + `nhat_ky` (+ sự kiện, nếu có) trong **một giao dịch**.
3. **Chưa chốt thì chờ.** Không có "tự chốt khi quá hạn".
4. Điểm chốt nặng phải có lý do tứ hợp (TT6); thiếu thì từ chối (400).
5. Chỗ cần hai người: người duyệt khác người đề nghị; ngoại lệ ghi sổ có lý do. Đã chốt cần hai người: phát hành luật nhạy (T3), ẩn danh khách (T4). **Không** cần người thứ hai: phát sinh do PM lập giá và chốt [duyệt 21/11]; gia hạn do PM (TT4). Thay cho: "người chốt tiền phát sinh phải khác người giao" (cũng ngày 21/11, đã bị thay).
6. Cổng an toàn (phần hợp pháp: dữ liệu cá nhân, chứng từ, an toàn lao động) **không có nút ngoại lệ**, kể cả quản trị HST.
7. [đề xuất] Danh mục điểm chốt khai báo: mã, phần, vai được chốt, mức `tu_dong`/`bat_buoc`, cần người thứ hai?, AI soạn được?

**T3 — Quyền + KPI: luật khai báo, mặc định chặn** (`co_quyen`, mã quyền `<phần>.xem/.sua…`, `quyen_rieng`, ma trận vai, `xem_nhay_cam`).
1. **Một nơi quyết**, luật là dữ liệu, **mặc định chặn**. Lỗi đọc quyền → **503** (không 500, không cho qua). Không thấy → 404; thấy mà không được làm → 403.
2. Luật (ma trận, mẫu quy trình, tham số, KPI) **có phiên bản, ngày hiệu lực, không hồi tố**.
3. Đổi luật là một điểm chốt, có lý do tứ hợp. **Luật nhạy** chỉ chủ (anh Hùng hoặc người anh uỷ quyền) phát hành, hai người. Danh sách nhạy: tiền, KPI, quyền [anh duyệt "Theo mặc định" 20/11]; thuế, lương/bảo hiểm [mặc định, chờ anh đổi]; mọi ô NỚI quyền hay lộ thêm dữ liệu khách (main2 A13). Phát hành luật là hành động trình anh Hùng. Thiết lập thường (số ngày nhắc, nguồn khách, loại việc) quản trị công ty tự đổi, có nhật ký, lui được.
4. CRM và ERP **dùng chung một luật quyền**.
5. Quyền trên một người tính theo **công ty hiện tại** của người đó.
6. Xưởng và vai ngoài **không thấy giá bán cho khách, tiền cọc, thông tin khách**. Vai dự án không tự mở quyền dữ liệu. Đội lắp chỉ thấy tên viết tắt, địa chỉ lắp, SĐT bị che (bấm xem thì ghi lại người xem), chỉ của lệnh lắp đang làm [mặc định 21/11].
7. Nhân sự/lương là vùng chặt nhất: AI không đọc được, có test chứng minh.
8. **KPI chỉ tính từ sổ**, không ô nhập tay. Trễ ghi đúng bên gây ra. Huỷ không tính nhưng đếm số lần huỷ.
9. Chặn ở CSDL: RLS bật; hạn chế dùng `service_role` ở route. **Không bật FORCE RLS** [mặc định: PM duyệt có điều kiện 20/11, Móng K6]: FORCE làm hỏng các hàm SECURITY DEFINER do `postgres` sở hữu; bù bằng test quét mọi bảng, khoá ngoại ghép theo công ty. Chi tiết: `docs/14-mong.md` mục 2. Thay cho: "RLS bật và FORCE" (bản T-452).
10. **Hội sở tổng chỉ xem vòng đơn hàng** (CRM, báo giá, dự án, sản xuất, giao lắp, thu tiền, kho, bảo hành, đơn mua) [mặc định 21/11]. Hội sở tổng vẫn ghi phần dựng khung: lập công ty, phòng ban, chức danh, cấp quyền, cấu hình, đặt cột CRM. Người hội sở muốn bán hàng thì được gán vai ở công ty con, để doanh số và lãi gộp ghi đúng công ty.

**T4 — Kho + sổ: chỉ ghi thêm, bút đảo, ẩn danh** (sổ = `nhat_ky`, `tu_dong_nhat_ky`, `luong_nhat_ky`, sau này sổ tiền; kho trạng thái = `ban_ghi`, `doi_tac`, `nhan_vien`, `ky_luong`…).
1. **Sổ chỉ ghi thêm:** trigger chặn UPDATE/DELETE/TRUNCATE. Xoá sổ theo hạn lưu là xoá không khôi phục → trình anh Hùng.
2. **Không xoá cứng** việc, khách, tiền, chứng từ (kể cả bản nháp): **huỷ có lý do**.
3. **Tiền sai thì ghi bút đảo:** dòng mới `so_tien = -gốc`, trỏ dòng gốc (đề xuất `reverses_id`), lý do bắt buộc, mỗi dòng đảo một lần, ngày đảo = ngày làm (không viết lại kỳ đã chốt). Sửa số = đảo toàn phần rồi ghi dòng đúng. Hoàn một phần = hai bút trong một giao dịch.
4. **Khách xin xoá thì ẩn danh hoá:** thay PII, giữ mã, số tiền, ngày. Người đề nghị khác người duyệt; với khách, anh duyệt từng lần và chạy thật là hành động trình anh. Còn đơn chưa giao hoặc còn nợ thì **chặn**. Hoá đơn đã xuất giữ tên/MST người mua. Khôi phục bản sao lưu thì chạy lại ẩn danh theo danh sách.
5. **Sổ chỉ chứa mã:** không PII, không chữ tự do (chữ để ở bảng phụ xoá được).
6. Từ một con số lần ngược được về việc gốc (mã sự kiện, mã quyết định, dòng đảo, nguồn).
7. Số dẫn xuất (đã thu, công nợ, tồn kho, lương) do CSDL tự tính, không nhận số từ client. Thiếu luật thì chặn, không mặc định 0.
8. Bảng mới: `he_sinh_thai_id` + `cong_ty_id` NOT NULL, khoá ngoại ghép theo công ty, RLS ENABLE (không FORCE, xem T3 luật 9), `revoke` public/anon. Bảng không thể có công ty (vd. nhật ký cấp hệ sinh thái) vào danh sách ngoại lệ của test kèm lý do (`docs/14-mong.md` K5, K6). PR nới quyền dữ liệu khách hoặc thêm kênh đưa dữ liệu ra ngoài một công ty mà thiếu test chéo công ty là CHẶN [duyệt 25/11].

**Ví dụ.** Tin Zalo đến từ số máy trùng một khách cũ: ghi `tin_vao` một lần (T1), tạo thẻ mới có cờ "có thể trùng" và việc "chờ người chia". Sale bấm gộp (T2) qua một hàm có kiểm `co_quyen` (T3); trạng thái và dòng `nhat_ky` chỉ chứa mã, ghi cùng giao dịch (T4). Không đường nào tự gắn tin vào khách cũ.

## TT2 — CRM là lời HỨA, ERP là việc GIỮ LỜI

**Trạng thái:** [duyệt] theo A30. `docs/09-de-xuat-he-thong-erp.md` mục 2.2–2.3 cùng hướng. \
**Nội dung.** "CRM là lời HỨA, ERP là việc GIỮ LỜI. Hai bên dùng chung một kho (T4) và một luật quyền (T3). Hai bên nối thành một vòng: hứa → cọc → giữ lời → bảo hành → bảo trì → giới thiệu → lead mới." (A30) **Luật rút ra:**
1. Lời hứa là **dữ liệu**, không nằm trong ô mô tả: hàng gì, bao nhiêu, giá nào, giao ngày nào (đề xuất `ban_ghi_dong`, docs/09 mục 2.2).
2. Ba mốc: **điểm hứa** = gửi báo giá có phiên bản (đã gửi thì không sửa, đổi là phiên bản mới) · **điểm cọc** = kế toán ghi phiếu thu đợt cọc, không phải kéo thẻ sang "Chốt hợp đồng" hay "thắng" · **điểm giữ lời** = đặt xưởng → QC → cổng giao → lắp → nghiệm thu → bàn giao.
3. Trước điểm cọc là CRM, sau là ERP. **"Thắng" không phải "đã cọc".** Không đẩy việc sang xưởng trước điểm cọc (trừ ngoại lệ có người chốt và lý do).
4. CRM là **một bảng liền** [duyệt 20/11]: thẻ đi từ cột lead sang cột deal; nút "Chuyển thành deal" do người có quyền chốt CRM bấm [duyệt theo mặc định 20/11]. Bắt buộc có lịch khảo sát trước khi chuyển deal [duyệt theo mặc định 20/11; 21/11 anh hỏi lại, đang giữ, chờ anh quyết].
5. Thu tiền **hai đợt** [duyệt 21/11]: đợt 1 là cọc (mở dự án); đợt 2 là phần còn lại khi lắp xong (nghiệm thu). Không có đợt 3: tiền phát sinh cộng vào đợt 2, phát sinh sau khi lắp xong cộng vào công nợ đợt 2 [mặc định 21/11]. Mốc "khách ký biên bản lắp xong" do đội trưởng lắp ghi tại nhà khách kèm ảnh biên bản (PM ghi thay được), không ai duyệt; đợt 2 vào công nợ ngay [mặc định 21/11]. Cổng giao chỉ xét QC đạt + mặt bằng + an toàn, không xét tiền. Thay cho: "cổng giao chặn cứng khi chưa thu đủ tiền đợt" (anh duyệt theo mặc định 20/11).
6. Chiết khấu: sale tự cho tới 5%; vượt 5% mới cần duyệt [duyệt 21/11; mức 5% là luật tiền anh phát hành]. Người duyệt phần vượt: giám đốc công ty con, không phải hội sở tổng [mặc định 21/11].
7. Giá vốn chảy ngược về đơn CRM bằng view chỉ đọc. CRM không ghi vào sổ ERP.
8. Bàn giao giữa các phần chỉ chép **mã + thông số kỹ thuật**, không chép tên, SĐT khách. Xưởng là công ty riêng [duyệt 23/11]: chỉ thấy giá trên Đơn đặt xưởng, không thấy giá bán cho khách (chi tiết: `docs/adr/0003-san-xuat.md`).

**Ví dụ.** Thẻ deal đã "thắng" nhưng kế toán chưa ghi phiếu thu cọc: chưa có dự án, chưa đặt xưởng được. Kế toán ghi phiếu thu cọc → dự án mở, hạn hứa khoá lại.

## TT3 — Dự án là xương sống, từ cọc tới hết bảo hành

**Trạng thái:** [duyệt] kiến trúc đích Module Dự án (Q1, anh duyệt 02/11/2026) và ADR-0001 D2. Dự án mở khi phiếu thu cọc đạt [duyệt 20/11]. \
**Nội dung.** "PROJECT là xương sống từ nhận cọc đến thu đủ tiền và hết bảo hành; một deal tối đa một PROJECT, nhiều lệnh SX dưới PROJECT." (`M2:docs/modules/du-an.md`). Mỗi đơn khách sau cọc có **một gốc duy nhất**; thẻ nối thẻ ngang hàng không làm xương sống được. **Luật rút ra** (không bắt buộc bảng riêng, có thể là một phần "Dự án" trên `ban_ghi`, nhưng phải đủ các tính chất):
1. Gốc chỉ mở bởi **điểm cọc**, qua một hàm. Công ty chưa có sổ tiền thì mở bằng nút tay, cùng hàm đó.
2. Một thẻ deal sinh **tối đa một** gốc (ràng buộc duy nhất).
3. Gốc giữ **hạn hứa gốc** bất biến (TT4), người chịu trách nhiệm (PM), sale.
4. Mọi thẻ đặt xưởng/SX, mua hàng, giao lắp, bảo hành **trỏ về gốc**. Tên cột chưa chốt (`goc_id` hoặc `nguon_id`; lưu ý `ban_ghi_lien_ket.nguon_id` đã dùng với nghĩa khác).
5. Gốc **không chép tiền** làm nguồn thứ hai. Phần chuyên môn giữ chứng từ của mình.
6. Đơn xưởng nhận thẳng (không qua bán hàng) là lệnh SX có nguồn đơn, **không** sinh gốc.
7. Đóng hai lần: đóng thi công (bàn giao) và đóng cuối (hết bảo hành, thu đủ). Chưa thu đủ thì không đóng cuối [duyệt 21/11]. Đã đóng cuối thì không nhận ghi. Bảo trì hay làm bếp lần sau là **gốc mới** trỏ về gốc cũ.
8. Vai dự án (PM, sale, thiết kế) tách khỏi quyền hệ thống: được gán vai không có nghĩa tự thấy thêm dữ liệu.
9. **Không được:** mở dự án vì "thắng"; một deal hơn một dự án; mất dấu từ bảo hành về lead gốc.

**Ví dụ.** Khách làm bếp năm 2027, năm 2029 gọi bảo trì: tạo gốc mới trỏ gốc 2027. Từ phiếu bảo trì lần ngược được về lead đầu tiên.

## TT4 — Hạn gốc bất biến

**Trạng thái:** [duyệt] nguyên tắc vàng 4 của main2 (`M2:docs/architecture/toan-bo/README.md`). Cách gia hạn [duyệt 21/11]. \
**Nội dung.** "Hạn đã hứa không sửa được. Trễ thì ghi trễ, ghi rõ bên gây trễ, để KPI công bằng." **Luật rút ra:**
1. Hai cột: hạn gốc (đề xuất `han_goc`: chụp khi mở dự án, ghi một lần, trigger chặn sửa) và hạn hiện tại (`han_chot`).
2. **PM tự gia hạn** [duyệt 21/11]: hạn mới + bên gây trễ (khách / nội bộ / bên thứ ba) + lý do ngắn; hiệu lực ngay; ghi nhật ký. Thay cho: "đề nghị gia hạn → người khác duyệt" (bản T-452).
3. Quản đốc xưởng không tự gia hạn; đơn nhiều thì báo PM để PM gia hạn [PM chốt theo tứ hợp, anh giao 22/11]. Ngày lắp: trước khi xưởng giao hàng chỉ PM đổi (qua "Gia hạn"); sau khi xưởng đã giao, đội trưởng lắp tự gia hạn lệnh lắp của đội, có lý do và bên gây trễ, không vượt hạn dự án [mặc định 22/11]. Dùng một chữ "Gia hạn" ở mọi chỗ [mặc định 21/11].
4. `sua_ban_ghi` và `luong` tự động không được ghi đè hạn gốc.
5. Đo "giữ lời" bằng hạn gốc so với ngày xong thật, **không** bằng `han_chot` (dời hạn thì thành "đúng hạn").
6. KPI hai số [đề xuất của main2, chờ anh]: công ty đếm thô; người làm trừ phần chờ khách/bên thứ ba có ghi bên gây trễ. Anh chưa quyết thì KPI này chưa tính, chưa gắn lương thưởng.

**Ví dụ.** Hứa lắp 10/12. Khách duyệt bản vẽ muộn 5 ngày: PM dời hạn hiện tại sang 15/12, ghi bên gây trễ = khách. Hạn gốc vẫn 10/12; báo cáo thấy trễ 5 ngày, do khách.

## TT5 — Khung 6 bước trước khi code một phần mới

**Trạng thái:** [duyệt]. `CLAUDE.md`: phần mới phải có đặc tả 6 mục, anh duyệt trước khi viết code. \
**Nội dung.** "Thứ tự không đảo được. Không số hóa thứ chưa công thức hóa. Không giao AI hiện thực hóa khi chưa có báo cáo hóa." (khung 6 bước của main2; `docs/01-ke-hoach-nhan-vien.md:122` cũng nhắc).

| Bước | Đầu ra bắt buộc | Câu hỏi kiểm |
|---|---|---|
| 1. Tư tưởng hoá | Mục tiêu, 1–3 KPI; ranh giới không vượt; chủ dữ liệu; quyết định nặng về tình để người | Chỉ được chọn 1 chỉ số, đó là gì? |
| 2. Công thức hoá | Luật "nếu… thì…", ngưỡng, thời gian chuẩn; mỗi luật gắn nhãn tứ hợp | Hai người áp có ra cùng kết quả? |
| 3. Số hoá | Bảng có `cong_ty_id`, nối chuỗi đơn; luật có phiên bản + ngày hiệu lực; bảng "ai được gì" | Đổi một con số có phải sửa code? (phải: không) |
| 4. Hiện thực hoá | Luồng có điểm dừng duyệt; AI làm gì ở cấp nào; người dự phòng | Tắt AI việc có chạy bằng người? |
| 5. Báo cáo hoá | Nhật ký đủ trường; KPI tự tính; cảnh báo khi lỗi/lệch | Hỏng âm thầm bao lâu thì có người biết? |
| 6. Sửa chữa hoá | Ghi mỗi lần người sửa AI, mỗi ngoại lệ; lịch xem lại luật | Lần sửa gần nhất đã thành luật chưa? |
| (7. Kiểm chứng) | Tiêu chí "xong" + bằng chứng | Có test đỏ trước, xanh sau? |

**Luật rút ra:**
1. Viết `docs/modules/<miền>.md` theo khuôn trên **trước** migration đầu tiên của miền, có mục "Nền xây" (ADR-0001 hệ quả 4).
2. Đặc tả có **cửa đọc danh sách** ngay PR đầu (bài học main2: thiếu cửa đọc thì giao diện bị khoá).
3. Con số (thuế, ngưỡng nhắc, hạn mẫu, chiết khấu) để trong **bảng luật có phiên bản** (Móng K8, `docs/14-mong.md`), không trong code hay prompt AI.
4. Không có số liệu thì để trống và **chặn an toàn**, không bịa số.

**Ví dụ.** Mức chiết khấu 5% anh phát hành ngày 21/11 là một dòng luật có phiên bản. Đổi thành 7% là phát hành phiên bản mới có ngày hiệu lực: không sửa code, không đổi báo giá đã gửi.

## TT6 — Tứ hợp

**Trạng thái:** [duyệt] lời anh Hùng 05/11/2026. Trường `tu_hop` trong sản phẩm: [đề xuất]. \
**Nội dung.** Nguyên văn: "em tự quyết khi theo tứ lực, 1 hợp tình nhất có thể, 2 hợp lý nhất có thể, 3 hợp lệ nhất có thể, hợp pháp đạt là được. ngoại lệ mới nhờ anh duyệt". Trong mã gọi là **tứ hợp** ("tứ lực" đã dùng cho bảng đo 4 lực của người).
- **Cổng:** hợp pháp không đạt → không làm, không ai cho ngoại lệ. Vượt luật đã chốt → dừng, trình người có quyền. Dưới **sàn hợp tình** → loại. Sàn (chốt 22/10): không bên nào thiệt mà không được báo trước; đã hứa thì giữ; khiếu nại có người thật trả lời.
- **Tối ưu:** trong các phương án còn lại chọn hợp tình nhất → hợp lý nhất → hợp lệ nhất. Tình và lý mâu thuẫn không tự giải được → trình người.
- **Bốn hợp:** **pháp** = luật nhà nước (NĐ 13/2023 ẩn danh và thu tối thiểu PII, lưu chứng từ kế toán, thuế TNCN/BHXH, an toàn lao động) · **tình** = giữ quan hệ với khách, nhân viên, đối tác (giữ hạn đã hứa, không chặn oan người làm đúng, trễ ghi đúng bên) · **lý** = số liệu, chi phí, rủi ro (lộ dữ liệu, sai tiền, không lui được, đội phải làm tay) · **lệ** = luật nội bộ đã chốt (`docs/`, `CLAUDE.md`, ma trận quyền, luồng đã phát hành).

**Luật rút ra:**
1. Khi làm phần mềm: thân mỗi PR có bản chấm tứ hợp + SIẾT/NỚI (vai nào thấy/làm thêm-bớt gì). Cổng gộp: xem `CLAUDE.md`.
2. Trong sản phẩm [đề xuất]: điểm chốt nặng lưu trường `tu_hop` (jsonb, cùng giao dịch) gồm `phien_ban`; `phap` = `dat` | `khong_ap_dung` (không có `khong_dat`: không đạt thì không ghi được); `phap_can_cu`; `le` = `dung_luat` | `ngoai_le` kèm `le_can_cu` (mã luật + phiên bản); `ngoai_le_duyet_boi` (khác người chốt); `ly`, `tinh` (≤ 300 ký tự, không PII); `san_tinh` = `dat`; `de_xuat_boi` = `nguoi` | `ai`.
3. Áp trước cho: huỷ/thua thẻ, điều chỉnh lương đã chốt, ẩn danh khách, sửa ma trận quyền, phát hành luồng, ngoại lệ tự duyệt.

**Ví dụ.** Lương: tháng có đủ 14 ngày không làm việc thì tháng đó không đóng bảo hiểm. Khi đếm 14 ngày này, đơn nghỉ nửa ngày tính 0,5 ngày [mặc định 26/11].
Lý do hợp pháp: chưa chắc thì nghiêng về đóng bảo hiểm, vì đóng thừa không vi phạm, đóng thiếu thì vi phạm.

## TT7 — AI chỉ đề xuất, người chốt

**Trạng thái:** [duyệt] theo A30 mục 4. \
**Nội dung.** AI được: nhắc hạn, soạn báo giá, gợi ý lịch, dự báo vật tư, tóm tắt, chấm thử tứ hợp cho một đề xuất. AI không được: gửi giá, cam kết với khách, chi tiền, ghi thu tiền, chốt bất kỳ điểm chốt nào, cho ngoại lệ. "Phần mềm không có thức, AI cũng vậy, nên người chốt." **Luật rút ra:**
1. Công cụ AI/MCP (`backend/src/ai/congCu.js`, `backend/src/mcp/`) chỉ đọc, chạy bằng token của người dùng.
2. Trước khi đọc, kiểm **công ty của chính bản ghi** và công tắc AI của công ty đó.
3. Che PII đủ loại (SĐT, email, tên khách). Không đọc nhân sự, lương, CCCD; có test chứng minh.
4. Đề xuất của AI vào **hàng đợi đề nghị**, kèm bản chấm tứ hợp. **Người** chốt qua đúng hàm nghiệp vụ. Người sửa kết quả AI thì ghi lại.
5. Tắt AI thì mọi việc vẫn chạy bằng người.
6. Gửi tin tự động cho khách **tắt**. AI chỉ soạn nháp, người bấm gửi. Bật tự gửi là hành động trình anh Hùng.
7. AI không ghi nghiệp vụ, không gửi khách, không cho ngoại lệ, kể cả khi bản chấm tứ hợp của nó đạt đủ bốn hợp.

**Ví dụ.** Khách hỏi giá qua Zalo: AI soạn nháp trả lời kèm báo giá gợi ý. Sale đọc, sửa, tự bấm gửi; nhật ký ghi sale đã sửa bản nháp.

## Tài liệu trong repo đang lệch các luật trên

[đề xuất] Đánh giá của đội AI, chưa sửa. Khi lệch thì theo luật ở tài liệu này.
- `docs/10-khung-module-dot-a.md:41` "xoá thẻ thì xoá theo (cascade)": trái TT1-T4 luật 2. Thẻ chỉ huỷ có lý do; bảng con nên FK RESTRICT.
- `docs/09-de-xuat-he-thong-erp.md:91` đo giữ hẹn bằng `han_chot`: trái TT4 luật 5.
- `docs/07-ke-hoach-ai.md` mục 3.6 (nút "AI phân loại": Claude chọn nhánh): theo TT7 phải là AI đề xuất, người chốt.
- `docs/01-ke-hoach-nhan-vien.md:121` "DB mới đã có `rules`, `rule_keys`…": không nói về CSDL của repo này. `database/` chưa có bảng luật có phiên bản.

## Câu hỏi đối chiếu khi soát PR

[đề xuất] Thân PR có mục "Đối chiếu tư tưởng": với mỗi TT mà PR đụng tới, ghi cách giữ luật; phá luật thì ghi là ngoại lệ kèm lý do tứ hợp. Đây không phải cổng gộp (cổng gộp ở `CLAUDE.md`). Hỏi nhanh 11 câu, câu nào "có" thì đọc lại luật ở mục tương ứng: đổi trạng thái có hệ quả mà không qua một hàm, người chốt, `nhat_ky` cùng giao dịch (TT1-T2)? · kênh vào tự gắn khách, tự chuyển `buoc`, tự đổi tiền/hạn (T1)? · kiểm quyền ngoài `co_quyen`/`co_quyen_ban_ghi`, `if vai = …` gõ cứng, lỗi quyền không ra 503 (T3)? · đổi luật không phiên bản, không ngày hiệu lực, hồi tố (T3, TT6)? · xoá cứng hay sửa số đã chốt (T4)? · chép PII vào `nhat_ky`, thông báo, tiêu đề thẻ bàn giao, payload realtime, ô lý do (T1, T4)? · ghi đè hạn gốc (TT4)? · AI thêm công cụ ghi, gửi tin khách, đọc nhân sự/lương (TT7)? · miền mới chưa có đặc tả 6 mục, bảng "ai được gì", cửa đọc danh sách (TT5)? · bảng mới thiếu NOT NULL, khoá ngoại ghép công ty, RLS, `revoke`, test chéo công ty (T4)? · thân PR thiếu SIẾT/NỚI hay bản chấm tứ hợp (TT6)?
