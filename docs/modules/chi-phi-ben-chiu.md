# Chi phí, bên chịu, người phân xử: đặc tả nháp (Đợt 2–3)

Lập 04/12/2026 trên nhánh `viec/pkmax-bit` (gốc `f9d056d`). **Trạng thái: [đề xuất], bản nháp. Chưa ai duyệt.**
Theo CLAUDE.md 2.1 và docs/13 TT5: đặc tả 6 mục, anh Hùng duyệt rồi mới viết code. Tài liệu này **không** kèm migration, không code.
Phần này đụng **tiền, quyền giữa công ty, người phân xử**: mọi PR của nó cần soát phiên mới + **Codex 0 CHẶN** và **test chéo công ty** (CLAUDE.md 2.5).

**Phủ chức năng** (`docs/nghien-cuu/thu-vai/chuc-nang/danh-muc.md`):
- **C-16** Sổ chi, đối tác, loại chi phí, lãi gộp thật.
- **C-17** Bên gây ra, bên chịu, tranh chấp, người phân xử, ngưỡng tiền.
- Thêm: tách chiều "chi / đền ra" khỏi "thu thêm" (phiếu 2.5); chi phí nội bộ của xưởng và bên bán thấy gì (BH2 5.2 J).

**Không phủ** (đặc tả khác giữ, ở đây chỉ nối vào):
- Đề nghị hoàn tiền / đền khách và người duyệt (`de_nghi_tien` loại `hoan` / `den`), vai Kế toán, quỹ (`quy_tien`): đặc tả tiền (`modules/tai-chinh-ke-toan.md` và bản Đợt 2–3 đang soạn `tai-chinh-ke-toan-v2.md`; C-01…C-06, C-21).
  Riêng **sổ chi `khoan_chi`**: KT v2 (mục nối C-16) giao cho đặc tả này. Đặc tả này nhận, giữ đúng cột KT v1 (`tai-chinh-ke-toan.md` mục 3), xem mục 3.1.
- Người duyệt giá, bồi thường trên deal (`de_nghi_gia`): đặc tả hợp đồng (`modules/hop-dong-bao-gia.md`, HĐ22: bồi thường phải có bên chịu, chưa có C-17 thì "chưa rõ").
- Biên bản giao nhận (C-22), ô "cần xưởng xử lý" của sự cố (C-23), bảo hành (C-26): đặc tả Lắp đặt.
- Giá trên Đơn đặt xưởng (ĐĐX), bảng giá xưởng: đặc tả Sản xuất v0.3 (`docs/adr/0003-san-xuat.md` mục 3; phiếu 5.4).
- Bảng giá phí tại công trình (C-19, phiếu 4.3): chỉ dùng kết quả "khách chịu" của đặc tả này.

**Cách đọc.** Mục 1–6 là sáu bước TT5 (tư tưởng → công thức → số → hiện thực → báo cáo → sửa chữa); mục 7 là kiểm chứng.
Mục 8 ghi từng chức năng (ca giải, dữ liệu, quyền, luồng phân xử, kiểm thử, lui lại). Mục 9 chia đợt. Mục 10 là các ô [CHỜ ANH CHỐT].

**Nền xây** (ADR-0001): dựng trên cái đã có (phát sinh 130 / 425 / 465 / 471 / 476, tiền dự án 286 / 298 / 299, giá vốn 258, thu mua 264, phân công phát sinh 245).
Luật nền: docs/13 TT1-T4 (sổ chỉ ghi thêm, bút đảo), TT2 luật 7–8 (giá vốn về deal bằng đọc; xưởng chỉ thấy giá ĐĐX), TT4 (bên gây trễ), TT5 luật 3–4 (con số ở bảng luật; thiếu số thì chặn an toàn), TT7 (AI không chốt).
ADR-0003 mục 3.3 đã có: "lỗi gia công → xưởng chịu; lỗi bên lắp → ĐĐX bổ sung; hư khi vận chuyển → bên vận chuyển" (dòng này ghi **[ANH 23/11]**). Đặc tả này giữ đúng ba mặc định đó.

**Nguồn đã đọc (04/12):** danh-muc C-16, C-17, mục 3; `phieu-trinh-anh-hung.md` câu 2.4, 2.5, 2.7, 3.1, 3.7, 4.3, 5.1, 5.4, 6.3; ca 4, 5, 6, 7, 16, 17, 20–28 (mục kết cục, thiếu, đề xuất, chi phí);
`ca/bai-hoc-2.md` mục 1, 3, 4, 5, 6; `modules/tai-chinh-ke-toan.md`; `adr/0003-san-xuat.md` mục 3; `docs/15-chia-vung.md` mục 2.
Mã: `database/` 029, 130, 245, 258, 264, 296, 299, 405, 415, 425, 465, 466, 471, 476 (đầu file, bảng, các đoạn liên quan). Ghi chú phiên `not-tien` (480–483, chưa gộp).
**Chưa** chạy test, chưa bấm giao diện vòng này.

---

## 0. Hiện trạng (đối chiếu mã)

| Thứ | Có gì hôm nay | Chỗ xem | Vấn đề (ca) |
|---|---|---|---|
| Lãi gộp dự án | `tien_du_an` cộng 4 nguồn: `dat_xuong`, `mua_hang`, `phi_vc_ld`, `phat_sinh`. Nguồn nào thiếu hoặc bị ẩn thì "tạm tính" | `299_thu_mua_tu_bao_gia.sql` dòng 160–210 | `dat_xuong` **luôn trống** (chỉ có trong danh sách `values`); **không đọc `gia_von`**. Ca 27: 95% thay vì khoảng 37% |
| Giá vốn dòng hàng | Cột `gia_von` ở `hang_hoa`, `ban_ghi_dong`, `chung_tu_dong` | `258_gia_von.sql` dòng 9–11 | Chụp sang chứng từ rồi dừng (ca 27) |
| Phát sinh | `ban_ghi_phat_sinh` (loại, `co_phi`, `so_tien`, `hoa_don_id`). Có phí → `ghi_phat_sinh` lập **hoá đơn bán** ở công ty **của thẻ** | `130` dòng 170–200 | Trên thẻ SX / Lắp đặt thành hoá đơn bán không người nợ, **sai chiều** (ca 4–7, 24, 26, 28) |
| Phát sinh giảm | Hoá đơn âm, `so_tien` âm, trạng thái "đã thu" | `425_phat_sinh_giam_va_han.sql` | Đền khách = giảm doanh thu bên bán, **không bên chịu** (ca 5, 7, 17, 26) |
| Chờ khách đồng ý | Cột `cho_khach` + `dong_y_phat_sinh` | nhánh `not-tien` 483, **chưa gộp** | Dùng cho kết quả "khách chịu" |
| Sự cố | Cột `su_co`, `dong_luc`, `cach_xu_ly`; không xoá; báo đúng người; 476 không tự nâng dòng có phí | `471`, `476` | Không ô bên chịu (ca 24, 26, 28) |
| Bên gây trễ | Tập `khach` / `noi_bo` / `ben_thu_ba`. `sua_ban_ghi` chỉ ghi vào **chữ nhật ký**; cột thật ở `de_nghi_doi_han.ben_tre` (415), `ban_ghi_phat_sinh.gia_han_ben` (465) | `296`, `405` dòng 44–51, `415` dòng 20, `465` dòng 16, `416` / `475` (`dat_ngay_lap`) | "Nội bộ" gộp Sale, xưởng, đội (ca 17, 21, 22, 26) |
| Khối gây lỗi | `ban_ghi_viec.ps_nguon` (`khach` / `loi_nv`), `ps_khoi_loi` (`crm` / `san_xuat` / `lap_dat`) | `245_phan_cong_phat_sinh.sql` dòng 17–23 | Không gắn tiền, không báo bên bị ghi, không phản bác, không người chốt (ca 4) |
| Đối tác chi | `nha_cung_cap` (theo công ty); `doi_tac.loai` = `khach` / `ncc` | `264` dòng 18–31; `029` dòng 42–57 | Không có nhà xe, lắp thuê ngoài, người giới thiệu (ca 24, 27) |
| Sổ chi | **Chưa có.** Đặc tả Kế toán đề xuất `khoan_chi` (tiền ra quỹ) ở Đợt 2 | `modules/tai-chinh-ke-toan.md` mục 3, 8.3 | Không có chỗ cho "khoản đòi" chưa trả |
| "Giám đốc công ty" | **Không có** trong CSDL. Gần nhất: `nguoi_quan_ly_module(công ty, mã)` = người có phạm vi công ty với quyền `<mã>.chot` | `466` dòng 34–39 | Người phân xử chưa xác định được bằng dữ liệu |
| Bảng luật có phiên bản (K8) | **Chưa có** trên nhánh này (chỉ có 350 trong dải 3xx) | `database/` | Ngưỡng tiền phải chặn an toàn (TT5 luật 4) |

---

## 1. Tư tưởng hoá

**Mục tiêu.** Mỗi đồng chi phí có **một chỗ ghi, một chiều, một bên chịu**. Mỗi khoản cãi nhau có **người chốt và hạn**. Lãi gộp dự án là số thật hoặc ghi "chưa có số".

**Một chỉ số chính:** số khoản tiền "chưa rõ bên chịu" quá 7 ngày, theo công ty. Mục tiêu 0.
Hai chỉ số phụ: tỷ lệ dự án đóng thi công có lãi gộp **đủ nguồn**; số dòng chi phí bị cảnh báo trùng.

**Ranh giới không vượt:**
- Không làm sổ cái thuế. Khoản giữa hai công ty là **chi phí quản trị** cho tới khi kế toán hai bên bật cờ "giao dịch liên kết" (ADR-0003 mục 3.2).
- Không trừ lương / tiền công từng thợ (lương là vùng riêng, dữ liệu riêng tư). Dừng ở "công ty lắp chịu" (câu N4).
- Không mở thêm dữ liệu khách (SĐT, giá bán) cho xưởng, đội lắp. Không gửi tin cho khách.
- Không đổi giá cho khách. "Khách chịu" chỉ **gợi ý** Sale lập phát sinh chờ khách đồng ý.
- AI không chốt bên chịu, không đọc số tiền (phiếu 7.1 chưa trả lời).

**Chủ dữ liệu:**
- Dòng chi phí: công ty **ghi sổ** (bên trả tiền). Khoản đòi do công ty đối tác lập, công ty bên bán **nhận** mới thành phải trả.
- Tranh chấp: công ty **bên bán** (công ty của deal) là chủ bản ghi; các công ty bị ghi tên cùng đọc, cùng ghi thêm.
- Giá đặt xưởng: ĐĐX (đặc tả Sản xuất v0.3). Sổ vật tư, công thợ của xưởng: **sổ riêng của xưởng**.

**Quyết định nặng về tình để người:** chốt bên chịu; đền khách bao nhiêu; có mở lại phán quyết không.

**Từ ngữ dùng trong tài liệu này:**
- **Chi phí dự án:** tiền một công ty bỏ ra cho một dự án (đã trả hoặc phải trả).
- **Khoản đòi:** công ty đối tác (xưởng, đội lắp) ghi "bên bán nợ tôi khoản này", chờ bên bán nhận.
- **Bên gây ra:** sự thật ai làm sai. **Bên chịu:** quyết định ai mất tiền. Hai ô khác nhau (vd. lỗi quy trình: không tem → bên bán chịu dù đội giao nhầm; ca 5).
- **Tranh chấp:** khoản có bên chịu chưa thống nhất. **Người phân xử:** người chốt bên chịu.

---

## 2. Công thức hoá (luật "nếu … thì …")

Nhãn: **[duyệt]** / **[ANH ngày]** lời anh · **[đề xuất 4 vai]** bốn vai thử đã thống nhất, chưa duyệt · **[đề xuất]** của tài liệu này · **[CHỜ ANH CHỐT]** xem mục 10.

### 2.1 Chiều tiền và sổ chi phí (C-16)

| # | Luật | Nhãn | Hôm nay |
|---|---|---|---|
| CP1 | **Thu thêm của khách chỉ ghi trên deal** (phát sinh có phí → hoá đơn bán, qua "chờ khách đồng ý" 483). Trên thẻ Sản xuất / Lắp đặt **không lập hoá đơn bán** | [đề xuất 4 vai]; phiếu 2.5 B | Trái: lập hoá đơn ở công ty của thẻ |
| CP2 | Phát sinh có tiền trên thẻ Sản xuất / Lắp đặt = **một dòng chi phí dự án** có bên gây ra, bên chịu. Khác công ty bên bán = **khoản đòi** chờ bên bán nhận | [đề xuất 4 vai], DM 3.1 thoả thuận 10 | Chưa có |
| CP3 | Đền khách, hoàn tiền: đề nghị và duyệt qua `de_nghi_tien` (KT v2, C-06); đền thiệt hại khi trả là một dòng **`khoan_chi`**. Luôn kèm **bên chịu**; bên chịu khác bên bán thì phán quyết sinh dòng đòi lại (bảng 2.3) | [đề xuất 4 vai]; phiếu 2.5 B, 2.7 | Chỉ có giảm doanh thu (425) |
| CP4 | Mỗi dòng chi phí có: **loại** (bảng 2.4), **đối tác** (bên nhận tiền), số tiền, nguồn (thẻ / phát sinh / sự cố / đơn mua / tay), bên gây ra, bên chịu, trạng thái, người ghi | [đề xuất] | Chưa có |
| CP5 | **Một việc một dòng.** Cùng chuỗi deal, cùng loại, cùng số tiền, ngày lệch ≤ 1 → cảnh báo trùng, vẫn ghi phải có lý do. Sự cố có phí và dòng chi phí của cùng sự cố là **một** dòng (nối bằng `phat_sinh_id`) | [đề xuất]; BH2 5.1 #5 | Không cảnh báo (ca 27, 28) |
| CP6 | **Lãi gộp bên bán, từng dòng hàng lấy một nguồn giá vốn:** dòng đã đặt xưởng riêng → giá ĐĐX; dòng xưởng cùng công ty → chi phí thật khi thẻ SX đóng, trước đó `gia_von` nhãn "ước"; còn lại → `gia_von`. Cộng thêm: đơn mua gắn deal (không gồm vật tư trong xưởng riêng), phí VC–LĐ, chi phí dự án **bên bán chịu**. Không cộng hai lần một dòng | [đề xuất]; ADR-0003 3.3 (L1–L3); phiếu 2.4 / 2.5 B | Không đọc `gia_von`; `dat_xuong` trống |
| CP7 | Thiếu nguồn giá vốn của bất kỳ dòng hàng nào → **không hiện số lãi gộp**, ghi "chưa có giá vốn / giá đặt xưởng" và liệt kê dòng thiếu | docs/13 TT5 luật 4 [duyệt]; DM C-16 phần làm ngay | Hiện "tạm tính" có số |
| CP8 | **Chênh giá NCC** không là dòng chi riêng (tránh đếm đôi): báo cáo = đơn mua − `gia_von` ước của cùng dòng hàng | [đề xuất] | Không có (ca 30) |
| CP9 | Dòng chi phí không xoá khi đã gửi / đã nhận. Sai thì **đảo** (dòng âm trỏ dòng gốc, lý do). Nháp thì xoá được | docs/13 TT1-T4 [duyệt] | — |
| CP10 | Khoản giữa hai công ty khi **chưa** bật cờ "giao dịch liên kết" (ADR-0003 3.2): ghi được, vào lãi gộp quản trị, **không lập hoá đơn nội bộ**, nhãn "chưa kê khai" | ADR-0003 3.2 [PM 22/11] | — |
| CP11 | Hoa hồng giới thiệu: dòng chi phí bán hàng của bên bán, đối tác là cá nhân ngoài. **Chưa làm** tới khi kế toán xác nhận cách khấu trừ thuế (hợp pháp là cổng cứng) | Hợp pháp; câu N5 | Không có chỗ (ca 27) |

### 2.2 Bên gây ra, bên chịu, tranh chấp (C-17)

| # | Luật | Nhãn | Hôm nay |
|---|---|---|---|
| BC1 | **Một tập bên dùng chung** cho phát sinh, sự cố, dòng chi phí, gia hạn, dời ngày lắp: `khach` · `ben_ban` (Sale, đo sai, khảo sát thiếu) · `xuong` · `doi_lap` · `ncc` · `nha_xe` · `ben_thu_ba` (khác) · `chua_ro` | [CHỜ ANH CHỐT] phiếu 6.3 (đề xuất B + thêm `chua_ro`, `ncc`, `nha_xe`) | 3 giá trị |
| BC2 | Thêm ô **nguyên nhân**: vật tư · gia công · đo / khảo sát · thiết kế · vận chuyển · lắp · khách dùng sai · khác | [đề xuất 4 vai] DM C-17 | Không có |
| BC3 | **Mặc định bên chịu theo bên gây ra**, người ghi sửa được: gia công → `xuong`; hư khi vận chuyển → `nha_xe` / bên vận chuyển; đo sai → `ben_ban`; phiếu khảo sát thiếu ô → `ben_ban`; phiếu ghi đúng mà đội không chuẩn bị → `doi_lap`; khách khai sai → `khach` | ADR-0003 3.3 [ANH 23/11] cho dòng vận chuyển; còn lại [đề xuất 4 vai] DM 3.1 thoả thuận 9 | — |
| BC4 | Ghi bên chịu là **công ty khác** công ty người ghi (xưởng, đội lắp) chỉ được khi có **bằng chứng**: ≥ 1 ảnh, hoặc biên bản giao nhận khi C-22 có. Thiếu → lưu là `chua_ro` | [đề xuất 4 vai] ("đội chịu chỉ khi có biên bản / ảnh"); câu N3 | — |
| BC5 | Bên chịu ≠ công ty người ghi, hoặc `chua_ro`, hoặc số tiền ≥ ngưỡng → tự mở **tranh chấp** | [đề xuất] | — |
| BC6 | Bên bị ghi tên được báo ngay, có **48 giờ** để **Nhận** hoặc **Phản bác** (lý do bắt buộc, ảnh tuỳ chọn). Nhận → chốt luôn, không cần phân xử. Phản bác hoặc im lặng quá hạn → **lên người phân xử** (im lặng không tính là nhận) | [đề xuất 4 vai]; giờ đồng hồ hay giờ làm việc: câu N1 | — |
| BC7 | **Chỗ ghi chung:** mỗi tranh chấp có một dòng thời gian **chỉ ghi thêm**; công ty bên bán và mọi công ty bị ghi tên đọc và ghi được; công ty khác trong hệ sinh thái **không** đọc | [đề xuất 4 vai] | Hai bên ghi hai nơi (ca 4) |
| BC8 | **Người phân xử:** hai bên cùng công ty → giám đốc công ty đó; khác công ty → **hai giám đốc cùng chốt** (mỗi người bấm "Đồng ý phán quyết"); bế tắc hoặc trên ngưỡng → anh Hùng hoặc quản trị hệ sinh thái được anh giao | [CHỜ ANH CHỐT] phiếu 3.1 (đề xuất C) | Không có |
| BC9 | Người phân xử **không** là người ghi, cũng không là người bị ghi tên trong khoản đó. Trùng → bỏ qua người đó; còn một mình → lên anh | docs/13 "người duyệt khác người đề nghị" | — |
| BC10 | **Bế tắc** = hai giám đốc chọn khác nhau, hoặc quá **3 ngày làm việc** ở "chờ phân xử" không ai bấm | [đề xuất]; số ngày là luật có phiên bản | — |
| BC11 | **Ngưỡng tiền** lên anh: luật tiền có phiên bản (K8). Trong lúc chưa có ngưỡng: không khoản nào tự lên anh vì tiền; chỉ bế tắc mới lên | [CHỜ ANH CHỐT] phiếu 3.7; mặc định = phiếu 3.7 A | — |
| BC12 | Phán quyết có **bên chịu, số tiền, lý do**. Chia cho hai bên: câu N2 (mặc định: một bên chịu cả) | [đề xuất] | — |
| BC13 | Đã chốt thì **không sửa**. Mở lại chỉ người phân xử cấp trên (anh / quản trị hệ sinh thái), có lý do; phán quyết mới **đảo** các dòng tiền của phán quyết cũ | docs/13 TT1-T4 [duyệt] | — |
| BC14 | Dự án **không đóng cuối** khi còn tranh chấp mở | [đề xuất] mở rộng TT3 luật 7; câu N9 | — |
| BC15 | Tin về tranh chấp **không có số tiền** với người không có quyền xem tiền khoản đó; không SĐT, không tên đầy đủ khách (dùng tên viết tắt dự án) | docs/13 TT1-T4 (PII) [duyệt] | — |

### 2.3 Phán quyết sinh dòng tiền (nối C-17 về C-16)

| Bên chịu được chốt | Sinh gì (tự động, cùng giao dịch với phán quyết) |
|---|---|
| `khach` | **Gợi ý** Sale lập phát sinh có phí trên deal ở "chờ khách đồng ý" (483). Khách không đồng ý → Sale bấm "khách không chịu" → bên bán chịu (DM 3.1 thoả thuận 8) |
| `ben_ban` | Dòng chi phí của bên bán. Đối tác đã bỏ tiền (vd. đội lắp thuê cẩu) → khoản đòi chuyển thành **phải trả** đối tác |
| `xuong` / `doi_lap` (công ty khác bên bán) | Khoản đòi của đối tác bị **từ chối**. Bên bán đã bỏ tiền (đền khách, mua lại) → dòng **giảm phải trả** đối tác đó (âm); chưa có gì để trừ thì là **phải thu** từ đối tác |
| `xuong` cùng công ty bên bán | Dòng chi phí nội bộ, **cờ lỗi xưởng**. Không chuyển tiền; vào báo cáo chất lượng |
| `ncc` / `nha_xe` | Dòng **giảm phải trả** NCC / nhà xe đó (hoặc phải thu khi đã trả hết) |
| `chua_ro` | Không chốt được bằng `chua_ro`. Người phân xử phải chọn một bên |

### 2.4 Loại chi phí và mặc định

| Loại (`loai`) | Ví dụ (ca) | Thường ghi ở | Đối tác thường | Bên chịu mặc định |
|---|---|---|---|---|
| `vat_tu` | ván, đá, thiết bị (16, 22, 23) | đơn mua (264), không ghi tay | NCC | bên bán (đã tính trong giá) |
| `gia_dat_xuong` | ĐĐX trọn gói (27) | ĐĐX (Sản xuất v0.3) | công ty xưởng | bên bán |
| `cong_xuong` | công thợ thêm, công đã làm khi bớt (13, 20, 27) | thẻ SX | công ty xưởng | theo bên gây ra |
| `van_chuyen` | cước xe thuê ngoài, chuyến giao lại (6, 14, 24) | thẻ Lắp đặt | nhà xe / công ty lắp | bên bán; giao không thành do khách → khách |
| `lap_dat` | công lắp, công đi lại lần 2 (21, 27) | thẻ Lắp đặt | công ty lắp | theo bên gây ra |
| `cau` | cẩu tầng cao (28) | thẻ Lắp đặt | nhà cẩu / công ty lắp | theo phiếu khảo sát (BC3) |
| `gui_xe` | gửi xe công trình (27) | thẻ Lắp đặt | công ty lắp | bên bán (theo bảng phí 4.3 thì khách) |
| `hoa_hong` | giới thiệu khách (27) | deal | cá nhân ngoài | bên bán (CP11: chưa làm) |
| `vat_tu_hong` | ván cắt sai, tủ bỏ đi (21, 22) | thẻ SX | — (nội bộ) | theo bên gây ra |
| `den_khach` | trầy sàn, trễ hạn, tráo hàng (5, 7, 17, 26) | deal (chứng từ chi: đặc tả tiền) | khách | theo bên gây ra |
| `boi_thuong_vao` | nhà xe đền, NCC bồi thường (23, 24) | thẻ / đơn mua | NCC / nhà xe | — (tiền vào, số âm ở phải trả) |
| `khac` | công làm báo giá nhiều bản (11, 12) | tay | — | bên bán |

Danh mục loại là **tập cố định trong mã** (để báo cáo cộng được giữa công ty). Công ty muốn tên riêng thì dùng `module_phat_sinh_loai` (130) và gắn mỗi tên vào một loại.

---

## 3. Số hoá (dữ liệu, quyền)

Tên dưới đây là **đề xuất**. Mỗi bảng mới: `he_sinh_thai_id`, `cong_ty_id` NOT NULL; khoá ngoại ghép theo công ty; RLS bật, **không policy** (chỉ qua hàm, như 130 và 264); `revoke` anon / authenticated (docs/13 TT1-T4 luật 8).
Dải số migration dự kiến **540–559** (đã ghi ở thư mục ghi chú chung; 500–519 là của đặc tả tiền). Số thật lấy theo `docs/15-chia-vung.md` mục 2 lúc viết.

### 3.1 Bảng mới

**`chi_phi_du_an`** (dòng chi phí / khoản đòi; **không** phải sổ tiền mặt):
- `cong_ty_id` = công ty ghi sổ (bên trả, thường bên bán); `cong_ty_lap_id` = công ty người lập (đối tác lập khoản đòi thì khác `cong_ty_id`).
- `deal_id` (deal gốc, NOT NULL), `the_id` (thẻ SX / Lắp đặt nguồn, có thể trống), `phat_sinh_id` (duy nhất khi có), `don_mua_id`.
- `loai` (tập 2.4), `nguyen_nhan` (tập BC2), `doi_tuong` (`cong_ty` | `ncc` | `ca_nhan` | `noi_bo`), `doi_tac_cong_ty_id`, `nha_cung_cap_id`.
- `so_tien` numeric(16,0) khác 0 (âm = giảm phải trả / đảo), `ben_gay_ra`, `ben_chiu` (tập BC1), `bang_chung` (danh sách tệp), `ghi_chu`.
- `trang_thai`: `nhap` → `cho_nhan` → `da_nhan` | `tranh_chap` → `da_chot`; `dao_cua_id` (duy nhất). `tranh_chap_id`.
- `nguoi_tao`, `tao_luc`, `nhan_boi`, `nhan_luc`. Trigger chặn sửa số / xoá khi khác `nhap` (mẫu `chan_sua_so_kho`, 264).
- Phải trả đối tác = tổng `chi_phi_du_an` `da_nhan` / `da_chot` của đối tác − `khoan_chi` đã trả (KT6). Tính lúc đọc, không lưu.

**`khoan_chi`** (sổ tiền ra quỹ; chủ: đặc tả này theo lời giao của KT v2): cột như KT v1 mục 3 (quỹ, ngày, số tiền âm khi đảo, nhóm chi, đối tượng, nguồn, `nguon_id`, deal gốc, `dao_cua_id`, lý do, người tạo, người duyệt), thêm:
- `chi_phi_ids` hoặc bảng nối `khoan_chi_dong` (một lần trả cho nhiều dòng chi phí của cùng đối tác); `de_nghi_tien_id` khi là tiền đền / hoàn khách đã duyệt (KT v2).
- Ghi thêm, không sửa (trigger như `chan_sua_so_kho`); khoá duy nhất (nguồn, `nguon_id`) cho dòng tự động. Cần `quy_tien` (KT v2, C-21) có trước.
- Quyền ghi: nhóm `ke_toan.*` (KT v2 để ngỏ, sổ chi thêm quyền `ke_toan.ghi_chi`). Duyệt chi trên ngưỡng: Q-KT5.

**`tranh_chap`**:
- `cong_ty_id` = công ty bên bán (chủ bản ghi); `deal_id`; `nguon_loai` (`phat_sinh` | `su_co` | `chi_phi` | `gia_han` | `ngay_lap` | `den_khach`) + `nguon_id`.
- `ben_ghi` (người, công ty), `ben_bi_ghi` (tập BC1), `cong_ty_bi_ghi_id`, `so_tien_uoc`.
- `trang_thai`: `cho_tra_loi` → `da_nhan` (chốt) | `cho_phan_xu` → `cho_dong_y_2` → `da_chot` | `len_tren` → `da_chot`; `mo_lai`.
- `han_tra_loi` (= mở + 48 giờ, luật phiên bản), `han_phan_xu`, `phan_xu_1`, `phan_xu_2`, `phan_quyet` (bên chịu, số tiền, lý do), `chot_luc`, `mo_lai_cua_id`.

**`tranh_chap_dong`** (chỗ ghi chung, chỉ ghi thêm): `tranh_chap_id`, `cong_ty_id` của người viết, `nguoi`, `loai` (`ghi` | `nhan` | `phan_bac` | `y_kien` | `phan_quyet` | `dong_y` | `len_tren` | `mo_lai`), `noi_dung` (≤ 2000), `tep`, `tao_luc`. Không sửa, không xoá.

### 3.2 Thêm vào cái đã có

- `ban_ghi_phat_sinh`: `ben_gay_ra`, `ben_chiu`, `nguyen_nhan`, `tranh_chap_id`. `gia_han_ben` (465) đổi sang tập BC1.
- `de_nghi_doi_han.ben_tre` (415), tham số `ben_tre` của `sua_ban_ghi` (405) và `dat_ngay_lap` (475): đổi sang tập BC1; `sua_ban_ghi` **lưu cột** thay vì chỉ ghi chữ vào nhật ký (cột trên bảng lịch sử hạn; tên chốt khi viết).
- `nha_cung_cap` (264): thêm `loai` (`vat_tu` | `van_chuyen` | `lap_ngoai` | `cau` | `khac`). Nhà xe, nhà cẩu là NCC loại vận chuyển / cẩu. Không thêm bảng đối tác mới.
- `ban_ghi_viec.ps_khoi_loi` (245): giữ để tương thích; giao diện mới đọc `ben_gay_ra`. Ánh xạ: `crm` → `ben_ban`, `san_xuat` → `xuong`, `lap_dat` → `doi_lap`.
- Bảng luật có phiên bản (Móng K8, chưa có): `nguong_phan_xu_len_anh` (VND), `han_tra_loi_gio` (48), `han_phan_xu_ngay_lam` (3). Chưa có K8 → dùng mặc định trong lúc chờ ở mục 10, ghi rõ trên màn "chưa có luật phát hành".

### 3.3 Hàm (đề xuất)

| Hàm | Làm gì | Ghi chú gộp thân |
|---|---|---|
| `ghi_chi_phi(thẻ hoặc deal, dữ liệu)` | Lập dòng chi phí / khoản đòi; kiểm bằng chứng (BC4), trùng (CP5); mở tranh chấp khi BC5 | Mới |
| `nhan_chi_phi(id)` · `phan_bac_chi_phi(id, lý do)` | Bên bán nhận / phản bác khoản đòi | Mới |
| `dao_chi_phi(id, lý do)` | Bút đảo | Mới |
| `ghi_phat_sinh` | Trên thẻ SX / Lắp đặt: **không** lập hoá đơn; có tiền thì gọi `ghi_chi_phi`. Trên deal: như cũ (chờ khách đồng ý) | Thân mới nhất: 483 nếu đã gộp, không thì 425. **Trùng đặc tả hợp đồng** (cũng thay thân 483: giảm vượt ngưỡng cần `de_nghi_gia`): gộp thân |
| `bao_su_co`, `dong_su_co`, `su_co_truoc_them` | Nhận thêm bên gây ra / bên chịu; đóng sự cố có tiền thì bắt đã có bên chịu hoặc tranh chấp | Thân 471 / 476 |
| `mo_tranh_chap`, `tra_loi_tranh_chap(id, loại, nội dung, tệp)` | Mở; nhận / phản bác / ý kiến | Mới |
| `phan_xu_tranh_chap(id, bên chịu, số tiền, lý do)` · `dong_y_phan_quyet(id)` | Giám đốc thứ nhất chốt; giám đốc thứ hai đồng ý hoặc chọn khác (= bế tắc) | Mới |
| `len_tren_tranh_chap(id, lý do)` · `mo_lai_tranh_chap(id, lý do)` | Lên anh / quản trị hệ sinh thái; mở lại | Mới |
| `ds_chi_phi_du_an(deal)` · `ds_tranh_chap(lọc)` · `xem_tranh_chap(id)` | **Cửa đọc danh sách** ngay PR đầu (TT5 luật 2); che số tiền theo quyền | Mới |
| `nhac_tranh_chap` (thợ chạy nền) | Quá 48 giờ → `cho_phan_xu`; quá hạn phân xử → `len_tren`; nhắc trước 4 giờ | Gọi từ `thoChayNen` như 482 |
| `nguoi_phan_xu(công ty)` | Trả người giữ quyền phân xử của công ty (câu N8) | Mới |
| `tien_du_an` · `tien_cac_du_an` | Đọc `gia_von`, ĐĐX, `chi_phi_du_an` theo CP6–CP7 | **Trùng đặc tả tiền** (cũng thay 299 / 482): viết **một** migration gộp thân |
| `gia_han_theo_phat_sinh`, `gui_de_nghi_doi_han`, `dat_ngay_lap`, `sua_ban_ghi` | Chỉ đổi tập bên (BC1) và lưu cột | Thân 465, 415, 475, 405 |

Không sửa thân 5 hàm chờ pkmax-bit (`ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`, `tao_the_khach`; CLAUDE.md 2.3) và `gop_doi_tac`.

### 3.4 Quyền mới (theo công ty, cách làm như 264)

- `chi_phi.xem` (dòng chi phí công ty mình), `chi_phi.ghi` (lập trên thẻ mình được sửa), `chi_phi.nhan` (nhận / phản bác khoản đòi gửi tới công ty mình).
- `phan_xu.chot` (giám đốc công ty; ai giữ: câu N8). Quản trị hệ sinh thái: xử lý `len_tren` khi anh giao.
- Kế toán: `ke_toan.xem` (đặc tả tiền) đọc được chi phí và tranh chấp có tiền của công ty mình.
- Tiền một thẻ vẫn qua `kiem_quyen_tien` / `xem_nhay_cam` (015, 086). Mọi kiểm quyền qua `co_quyen` / `pham_vi_hieu_luc` (CLAUDE.md 4).

### 3.5 Ai thấy số nào

Công ty A = bên bán (deal). B = xưởng riêng. L = công ty lắp. "Tổng" = một số theo nguồn, không dòng chi tiết.

| Số / việc | Sale A | Giám đốc A | Kế toán A | Quản đốc / người B | Giám đốc B | Điều phối / đội L | Giám đốc L | Kế toán B / L |
|---|---|---|---|---|---|---|---|---|
| Giá bán, đã thu, công nợ khách | ✔ deal mình | ✔ | ✔ | — | — | — (chỉ "cổng đạt / chưa") | — | — |
| Giá vốn dòng hàng, lãi gộp bên bán | phiếu 2.4 (đề xuất: —) | ✔ | ✔ | — | — | — | — | — |
| Giá ĐĐX (tổng mỗi tờ) | phiếu 2.4 | ✔ | ✔ | ✔ | ✔ | — | — | ✔ (B) |
| Sổ vật tư, công thợ trong B | — | — | — | ✔ | ✔ | — | — | ✔ (B) |
| Phí VC–LĐ (giá trị thẻ Lắp đặt) | phiếu 2.4 | ✔ | ✔ (câu N6) | — | — | ✔ | ✔ | ✔ (L) |
| Khoản đòi B gửi A: loại, số, bên chịu, trạng thái | trạng thái, không số | ✔ | ✔ | ✔ | ✔ | — | — | ✔ (B) |
| Khoản đòi L gửi A | trạng thái, không số | ✔ | ✔ | — | — | ✔ | ✔ | ✔ (L) |
| Chi phí L tự chịu (cước xe, công thợ L) | — | — | — | — | — | ✔ | ✔ | ✔ (L) |
| Tranh chấp có tên B: chỗ ghi chung | đọc + ghi | ✔ + phân xử | đọc | đọc + ghi | ✔ + phân xử | — | — | đọc (B) |
| Tranh chấp có tên L | đọc + ghi | ✔ + phân xử | đọc | — | — | đọc + ghi | ✔ + phân xử | đọc (L) |

Luật kèm theo:
- Người không có quyền tiền thấy **trạng thái** ("chờ nhận", "đang tranh chấp", "đã chốt: xưởng chịu"), không thấy số.
- B không thấy khoản đòi, tranh chấp của L và ngược lại, dù cùng một deal.
- Công ty thứ ba cùng hệ sinh thái không thấy gì.
- Kế toán A thấy **tổng** phí VC–LĐ và tổng khoản đòi đã nhận của B, L (để lãi gộp không trống như ca 27). Đây là **nới quyền giữa công ty**: câu N6, bắt buộc test chéo.

### 3.6 Chi phí nội bộ của xưởng: bên bán thấy gì

| Loại chi phí ở xưởng B | Thuộc sổ nào | Bên bán A thấy | Khi nào thành tiền của A |
|---|---|---|---|
| Vật tư xuất kho, đơn mua giao thẳng cho lệnh (ADR-0003 X1, X2) | Sổ riêng B | Không | Không bao giờ (đã trong giá ĐĐX) |
| Công thợ theo lệnh | Sổ riêng B | Không | Không |
| Làm lại do lỗi gia công (X3), vật tư hỏng do B | Sổ riêng B, cờ lỗi xưởng | Trạng thái đơn làm lại (không giá) | Không (B chịu, BC3) |
| Công đã làm khi A bớt / huỷ hạng mục (ca 13, 20) | Khoản đòi B → A | Số + bằng chứng | Khi A nhận hoặc phán quyết `ben_ban` (C-15 quyết toán dùng lại khoản đòi này) |
| Làm lại do A đo sai, đổi bản vẽ sau khi B làm (ca 21) | ĐĐX bổ sung (v0.3) hoặc khoản đòi B → A | Số + căn cứ | Khi A nhận (ADR-0003 3.3) |
| Phí phát sinh trên thẻ SX do khách (khách đổi màu sau khi duyệt) | Khoản đòi B → A, bên chịu `khach` | Số | A nhận rồi tự lập phát sinh thu khách |

Xưởng **cùng công ty** với bên bán: không có khoản đòi; mọi chi phí là chi phí của chính công ty, dòng do lỗi xưởng có cờ `xuong` (BH2 ca 22).

---

## 4. Hiện thực hoá (màn hình, luồng)

1. **Thẻ Sản xuất / Lắp đặt:** khối "Chi phí và khoản đòi" thay phần "phát sinh có phí" (khối Phát sinh ở `KhoiHanhTrinh.jsx`). Báo sự cố thêm bộ chọn bên (BC-A).
2. **Deal, tab Tiền** (người có quyền tiền): khối "Chi phí dự án" theo nguồn và theo loại; "Khoản đòi chờ nhận" với nút Nhận / Không đồng ý; lãi gộp hoặc "chưa có số" (dùng `KhoiTien.jsx`).
3. **Hộp phát sinh trên deal:** hai nút tách: "Thu thêm của khách" · "Giảm / đền khách".
4. **Trang "Tranh chấp"** (một mục menu, khai báo trong `frontend/src/lib/phanHe.js` và `backend/src/ai/kien-thuc/huong-dan.json`; CLAUDE.md 4): danh sách theo trạng thái, hạn còn lại, vai của tôi (bị ghi / phân xử / theo dõi); bộ lọc là nút + hộp `HopLoc`. Chi tiết: dòng thời gian chung + nút đúng vai. Mỗi file màn ≤ 400 dòng.
5. **Trang Hạn / chuông:** tranh chấp tới hạn trả lời, tới hạn phân xử (dùng `ds_han_sap_toi` 445 thêm loại `tranh_chap`).
6. **Người dự phòng:** giám đốc vắng thì hạn 3 ngày tự đẩy lên trên (BC10); không chờ người.
7. **AI:** chỉ chỉ đường tới trang Tranh chấp; không đọc số tiền, không đề xuất bên chịu ở các đợt này. Tắt AI mọi việc vẫn chạy.
8. **Luồng mẫu (kiểm bằng ca):**
   - Ca 28: điều phối báo sự cố "cẩu tầng 15" + ghi chi phí 2 tr, bên gây ra `ben_ban` (phiếu khảo sát không có ô tầng) → khoản đòi L → A, tranh chấp mở (bên chịu khác L) → Sale A nhận trong 48 giờ (hoặc chọn `khach` nếu phiếu ghi đúng và khách đổi ý) → xong; kế toán A thấy một dòng 2 tr.
   - Ca 26: đội báo sự cố + ảnh; Sale ghi "đền khách" 2 tr (C-06) bên chịu `doi_lap` → L nhận hoặc phản bác → giám đốc A và giám đốc L cùng chốt → −2 tr phải trả L.
   - Ca 22: xưởng cùng công ty: chi phí mua lại có cờ `xuong`, không tranh chấp. Xưởng riêng: chi phí ở sổ B, A không thấy, lãi A không đổi.
   - Ca 4: Sale ghi bên gây ra `xuong` (màu), xưởng phản bác kèm ảnh mẫu → hai giám đốc; không thống nhất → anh.

---

## 5. Báo cáo hoá

- **Nhật ký** (cùng giao dịch, TT1-T2): lập / nhận / phản bác / đảo chi phí; mở / trả lời / phân xử / đồng ý / lên trên / mở lại tranh chấp. Ai, lúc nào, trước / sau.
- **Chi phí theo loại và theo bên chịu**, theo tháng, theo công ty (người có quyền).
- **Báo cáo chất lượng:** chi phí lỗi theo bên gây ra (xưởng / đội lắp / bên bán đo sai / NCC / nhà xe), số lần, số tiền. Đầu vào cho KPI hai số (phiếu 6.4).
- **Tranh chấp:** đang mở, quá hạn trả lời, quá hạn phân xử, đã lên anh, thời gian chốt trung bình.
- **Cảnh báo khi hỏng âm thầm:**
  - khoản đòi `cho_nhan` quá 7 ngày;
  - tranh chấp quá hạn mà thợ chạy nền không đẩy lên (thợ hỏng);
  - dự án đóng thi công còn dòng `chua_ro` hoặc tranh chấp mở;
  - lãi gộp âm; dòng chi phí cảnh báo trùng mà vẫn ghi;
  - còn hoá đơn bán gắn thẻ Sản xuất / Lắp đặt (dữ liệu trước bản sửa).

## 6. Sửa chữa hoá

- Mỗi phán quyết là một "án lệ". Mỗi quý xem các phán quyết lặp lại; cái lặp ≥ 3 lần thì đề xuất thành **mặc định bên chịu** mới (BC3). Đổi mặc định là phát hành luật có phiên bản, không sửa mã.
- Mỗi lần mở lại phán quyết, mỗi bút đảo: dòng nhật ký có lý do; kế toán xem hằng tháng.
- Dữ liệu cũ: hoá đơn bán đã sinh từ phát sinh trên thẻ SX / Lắp đặt → danh sách cho kế toán; kế toán huỷ hoá đơn và ghi lại thành chi phí, **bằng tay, có lý do**. Không chạy chuyển dữ liệu tự động. Trên CSDL thật là việc trình anh (CLAUDE.md 2.8).

## 7. Kiểm chứng (xong khi)

- Mỗi luật CP1–CP11, BC1–BC15 có test SQL ở `database/tests/`: đỏ trước, xanh sau. Chạy PGlite theo CLAUDE.md 3; dòng cuối phải 0 lỗi **và** 0 migration lỗi.
- Ca dựng lại thành test: 17, 22, 24, 26, 27, 28 (số kỳ vọng ở mục 8). Ca 4, 5, 7, 21 thành test luồng tranh chấp.
- **Test chéo công ty (thiếu là CHẶN, CLAUDE.md 2.5):**
  - **T1** kế toán công ty C (ngoài chuỗi, cùng hệ sinh thái) không thấy chi phí, khoản đòi, tranh chấp của deal công ty A.
  - **T2** người B thấy khoản đòi của B trên deal A; không thấy giá bán, đã thu, lãi gộp A, khoản đòi của L.
  - **T3** người L không thấy khoản đòi, tranh chấp của B.
  - **T4** người A không đọc được sổ vật tư, công thợ, đơn mua của B (kể cả qua `tien_du_an`).
  - **T5** chỗ ghi chung: chỉ A và công ty bị ghi tên đọc / ghi; C đọc rỗng, ghi bị chặn.
  - **T6** giám đốc B không phân xử tranh chấp giữa A và L; giám đốc C không phân xử gì của A.
  - **T7** tin (thông báo) gửi người B, L không chứa số tiền, SĐT, tên đầy đủ khách.
- Không sửa thân 5 hàm chờ pkmax-bit. Hàm thay thân lấy **thân mới nhất** (ghi ở mục 3.3); `tien_du_an` gộp với đặc tả tiền thành một migration.
- Mọi PR: Claude soát phiên mới **và** Codex 0 CHẶN trên commit cuối; thân PR đủ 6 mục (CLAUDE.md 2.4), ghi SIẾT / NỚI như mục 8.

---

## 8. Từng chức năng

Mỗi chức năng: ca giải được · dữ liệu · quyền · luồng · kiểm thử · lui lại · SIẾT / NỚI.

### 8.1 CP-A. Tách chiều: thu thêm ↔ chi phí / đền ra (C-16)
- **Giải ca:** 4, 5, 6, 7, 24, 26, 28 (hoá đơn bán sai chiều); 18 một phần (không đi đường vòng phát sinh để tách hoá đơn).
- **Dữ liệu:** `ghi_phat_sinh` rẽ nhánh theo phần của thẻ; `chi_phi_du_an.phat_sinh_id`. Dữ liệu cũ (hoá đơn bán đã sinh từ thẻ SX / Lắp đặt): **không tự chuyển**; danh sách cho kế toán xử lý tay (mục 6).
- **Quyền:** ghi như phát sinh hôm nay (sửa thẻ; có tiền thì `kiem_quyen_tien(thẻ, 'chot')`). Đền khách: theo đặc tả tiền C-06.
- **Luồng:** người trên thẻ SX / Lắp đặt bấm "Ghi chi phí" (không còn chữ "có phí" ở đây) → chọn loại, số, bên gây ra, bên chịu (mặc định BC3), ảnh → dòng `cho_nhan` gửi bên bán; cùng công ty thì `da_nhan` ngay.
  Trên deal, hộp phát sinh có hai nút tách hẳn: "Thu thêm của khách" (như 483) và "Giảm / đền khách" (C-06, bắt bên chịu).
- **Kiểm thử:** ca 28 trên PGlite: một lần cẩu 2 tr → 0 hoá đơn ở công ty L, 1 dòng chi phí 2 tr; chi phí phát sinh dự án = 2 tr (hôm nay 4 tr). Ca 26: đền sàn → 0 hoá đơn "chưa thu" ở L. Ca 24: "nhà xe đền" → dòng `boi_thuong_vao` âm, không hoá đơn bán.
- **Lui lại:** migration hoàn tác trả thân `ghi_phat_sinh` cũ; dòng `chi_phi_du_an` đã có **giữ lại** (không xoá sổ), chỉ ẩn khối trên giao diện. Chưa chạy thật nên trên dev thả bảng được.
- **SIẾT** (thẻ SX / Lắp đặt không lập hoá đơn bán được nữa). Không ai thấy thêm.

### 8.2 CP-B. Sổ chi phí dự án, loại, đối tác, khoản đòi (C-16)
- **Giải ca:** 6 (phí chuyến hỏng), 13, 20 (công đã làm), 16 (thiết bị thấy riêng), 21, 22 (vật tư hỏng, cờ lỗi), 23 (NCC bồi thường), 24 (cước xe, nhà xe), 27, 28.
- **Dữ liệu:** `chi_phi_du_an`, `nha_cung_cap.loai`; `ghi_chi_phi`, `nhan_chi_phi`, `phan_bac_chi_phi`, `dao_chi_phi`, `ds_chi_phi_du_an`.
- **Quyền:** bảng 3.5. Ghi: người sửa được thẻ nguồn + `chi_phi.ghi`. Nhận: `chi_phi.nhan` của công ty bên bán (mặc định giám đốc + kế toán A; Sale chỉ xem trạng thái).
- **Luồng:** lập → `cho_nhan` → A nhận (thành phải trả) hoặc phản bác (thành tranh chấp, luồng 8.7). Quá 7 ngày chưa nhận → nhắc A, báo kế toán L / B. Trả tiền: kế toán A ghi `khoan_chi` (đặc tả tiền) trỏ các dòng.
- **Kiểm thử:** ghi trùng → cảnh báo + bắt lý do; sửa / xoá dòng `cho_nhan` → chặn; đảo hai lần → chặn; đơn mua đã có thì không ghi `vat_tu` tay cho cùng dòng; test chéo T1–T4 (mục 7).
- **Lui lại:** hoàn tác thả hàm mới, giữ bảng nếu có dữ liệu; tắt nút bằng cờ luật (K8) khi đã có dữ liệu thật.
- **NỚI** (L, B lập được khoản đòi vào sổ của A; A thấy số của khoản đòi). Kèm test chéo.

### 8.3 CP-C. Lãi gộp thật (C-16)
- **Giải ca:** 27 (95% → khoảng 37%), 16 (lãi từng thiết bị), 22 (lãi bên bán không giảm sai vì lỗi xưởng).
- **Dữ liệu:** thân mới `tien_du_an` / `tien_cac_du_an` theo CP6–CP7; nguồn mới `gia_von`, `gia_dat_xuong`, `chi_phi_khac`; nguồn `phat_sinh` cũ bỏ (đã vào `chi_phi_du_an`).
- **Quyền:** phiếu 2.4 B: tách quyền "xem giá vốn / lãi gộp" (giám đốc, quản lý bán, kế toán). Sale thấy doanh thu, đã thu, còn nợ.
- **Luồng:** chỉ đọc. Thiếu nguồn → "chưa có số" + danh sách dòng hàng thiếu giá vốn, bấm vào sửa được (người có quyền).
- **Kiểm thử:** ca 27 dựng lại: doanh thu trước thuế 95, giá vốn 55, phí VC–LĐ 3, gửi xe 0,2 (dòng trùng bị cảnh báo, chỉ tính một), công thợ 1 → lãi gộp **35,8 tr**; bỏ giá vốn một dòng → không hiện số.
  Ví dụ ADR-0003 3.3 (hợp đồng 100 + 10, ĐĐX 60, thiết bị 15, lắp 5) → bên bán 30, không đếm đôi vật tư trong xưởng. Có xưởng riêng: đơn mua trên thẻ SX của B **không** vào lãi gộp A.
- **Lui lại:** hoàn tác trả thân 299 / 482 (hoặc thân của đặc tả tiền nếu gộp sau). Chỉ là hàm đọc, không dữ liệu.
- **SIẾT** (ẩn số khi thiếu). Phần tách quyền xem là đổi ai thấy gì: chờ phiếu 2.4.

### 8.4 CP-D. Chi phí nội bộ xưởng và phải trả giữa công ty (C-16, BH2 5.2 J)
- **Giải ca:** 13, 20, 21, 22, 27.
- **Dữ liệu:** bảng 3.6; giá ĐĐX đọc từ đặc tả Sản xuất v0.3 (chưa có). Trong lúc chờ: kế toán A ghi tay dòng `gia_dat_xuong` gắn thẻ SX (Q-KT11 mặc định).
- **Quyền:** A không đọc sổ vật tư / công thợ của B. B thấy khoản đòi của mình + trạng thái + phán quyết.
- **Luồng:** cuối tháng, màn "Phải trả giữa công ty" (A nợ B, A nợ L, B / L nợ A) — chỉ xem, đối trừ để sau (phiếu 2.5 C).
- **Kiểm thử:** T4 (A không thấy vật tư của B); hai bên cùng ghi một khoản ĐĐX bổ sung và khoản đòi → cảnh báo trùng.
- **Lui lại:** như CP-B.
- **NỚI nhẹ** (A thấy tổng ĐĐX). Chờ v0.3 và phiếu 2.5 C.

### 8.5 CP-E. Hoa hồng giới thiệu (C-16)
- **Giải ca:** 27 (phần hoa hồng).
- **Dữ liệu:** `chi_phi_du_an` loại `hoa_hong`, `doi_tuong = ca_nhan` (tên, MST cá nhân nếu có; **không** lưu số CCCD ở đây).
- **Quyền:** Sale đề nghị, giám đốc A duyệt mức, kế toán A ghi khi trả. **Chặn** tới khi kế toán xác nhận cách khấu trừ thuế (CP11).
- **Kiểm thử:** không có cấu hình thuế → không ghi được (chặn an toàn).
- **Lui lại:** tắt loại.
- **Chưa làm ở Đợt 3** trừ khi anh chọn N5 B / C và kế toán xác nhận.

### 8.6 BC-A. Ô bên gây ra / bên chịu / nguyên nhân dùng chung (C-17)
- **Giải ca:** 4, 5, 7, 17, 21, 22, 26, 28 (không còn "nội bộ" gộp ba bên); 25 một phần (bảo hành không bắt "bên gây trễ" — cần C-26).
- **Dữ liệu:** cột 3.2 trên `ban_ghi_phat_sinh`, `de_nghi_doi_han`, lịch sử hạn; tập BC1, BC2.
- **Quyền:** không đổi ai thấy gì. Ô hiện cho người đang ghi.
- **Luồng:** mọi hộp "Gia hạn", "Dời ngày lắp", "Phát sinh", "Báo sự cố", "Ghi chi phí" dùng **một** bộ chọn bên: mở rộng `BEN` ở `frontend/src/components/module/HopGiaHan.jsx` (đã dùng chung với `khoi/HopGiaHanPhatSinh.jsx`; mặc định "Khách" ca 4 đã bỏ ở nhánh 465–468). Không có giá trị mặc định.
- **Kiểm thử:** mỗi đường ghi chấp nhận đủ 8 giá trị, từ chối giá trị lạ; dữ liệu cũ `noi_bo` vẫn đọc được (hiện "Nội bộ (cũ)"); KPI hai số (6.4) đọc cột, không đọc chữ nhật ký.
- **Lui lại:** hoàn tác giữ cột, trả ràng buộc về 3 giá trị **chỉ khi** chưa có dòng giá trị mới (không thì chặn hoàn tác, báo số dòng).
- **Không SIẾT / NỚI quyền.** Đổi luật TT4 luật 2: chờ phiếu 6.3.

### 8.7 BC-B. Tranh chấp và chỗ ghi chung (C-17)
- **Giải ca:** 4 (hai bên ghi hai nơi), 5, 7, 17, 21, 22, 24, 26, 28.
- **Dữ liệu:** `tranh_chap`, `tranh_chap_dong`; `mo_tranh_chap`, `tra_loi_tranh_chap`, `ds_tranh_chap`, `xem_tranh_chap`, thợ `nhac_tranh_chap`.
- **Quyền:** bảng 3.5 (hàng tranh chấp). Ghi vào chỗ ghi chung: người của công ty A hoặc công ty bị ghi tên **và** có quyền xem thẻ nguồn.
- **Luồng phân xử, từng bước:**
  1. Mở: tự (BC5) hoặc bấm "Không đồng ý" trên khoản đòi / phát sinh / sự cố / lần gia hạn. Bắt: bên bị ghi, lý do, số tiền ước (có thể trống), ảnh nếu bên bị ghi khác công ty (BC4).
  2. Báo: người bị ghi tên (phụ trách thẻ phía họ + quản lý phần đó), Sale A, kế toán A (tin không số tiền, BC15). Hạn trả lời 48 giờ hiện trên tin.
  3. Bên bị ghi **Nhận** → `da_chot`, sinh dòng tiền (2.3). Hết.
  4. Bên bị ghi **Phản bác** (lý do bắt buộc) hoặc im lặng quá hạn (nhắc trước 4 giờ) → `cho_phan_xu`. Báo người phân xử.
  5. Hai bên ghi thêm ý kiến, ảnh trong chỗ ghi chung bất cứ lúc nào trước khi chốt.
  6. Phân xử theo 8.8. Chốt → `da_chot`, sinh dòng tiền, báo mọi người đã được báo.
  7. Mở lại (hiếm): anh / quản trị hệ sinh thái, lý do; phán quyết mới đảo dòng cũ.
- **Kiểm thử:** quá 48 giờ (đặt giờ giả) → `cho_phan_xu`; người công ty thứ ba đọc → rỗng; sửa / xoá `tranh_chap_dong` → chặn; tin không chứa số tiền với người không quyền; T5 (mục 7).
- **Lui lại:** hoàn tác thả hàm + thợ chạy nền; giữ bảng nếu có dữ liệu.
- **NỚI** (B, L đọc chỗ ghi chung gắn deal của A, chỉ phần có tên mình). Thiếu test chéo = CHẶN.

### 8.8 BC-C. Người phân xử và ngưỡng (C-17)
- **Giải ca:** 4, 24, 26 (luôn cần người chốt); 7, 17, 21, 22, 28.
- **Dữ liệu:** `phan_xu_1`, `phan_xu_2`, `phan_quyet`; quyền `phan_xu.chot`; luật phiên bản `nguong_phan_xu_len_anh`, `han_phan_xu_ngay_lam`.
- **Quyền:** theo BC8, BC9. Hàm `nguoi_phan_xu(công ty)` trả người giữ `phan_xu.chot` phạm vi công ty.
- **Luồng (theo phương án đề xuất phiếu 3.1 C):**
  - Cùng công ty: giám đốc công ty đó bấm "Chốt" (bên chịu, số, lý do) → xong.
  - Khác công ty: giám đốc A **hoặc** giám đốc bên kia chốt trước → `cho_dong_y_2` → người còn lại "Đồng ý" (xong) hoặc "Chọn khác" (bế tắc → `len_tren`).
  - Quá `han_phan_xu_ngay_lam` (3 ngày làm việc) không ai bấm → `len_tren`.
  - Số tiền ≥ ngưỡng (khi anh đã phát hành ngưỡng) → bỏ qua bước giám đốc, lên thẳng anh / quản trị hệ sinh thái được giao; giám đốc vẫn ghi ý kiến được.
  - Không ai giữ `phan_xu.chot` ở một công ty → coi như vắng → `len_tren` (không treo).
- **Kiểm thử:** người ghi không phân xử được khoản mình ghi; giám đốc công ty B không phân xử tranh chấp giữa A và L (T6); hai giám đốc chọn khác → `len_tren`; không có ngưỡng → không khoản nào tự lên vì tiền.
- **Lui lại:** hoàn tác thả quyền và hàm; tranh chấp đã chốt giữ nguyên.
- **NỚI** (giám đốc công ty khác có tiếng nói trên khoản gắn deal của A). Chọn người: chờ phiếu 3.1, 3.7 và câu N8.

### 8.9 BC-D. Phán quyết sinh dòng tiền (C-17 → C-16)
- **Giải ca:** 7, 17, 26 (đòi lại xưởng / đội); 23, 24 (giảm phải trả NCC, nhà xe); 28 (khách chịu → phát sinh chờ khách).
- **Dữ liệu:** bảng 2.3; dòng sinh ra trỏ `tranh_chap_id`.
- **Quyền:** sinh tự động cùng giao dịch với phán quyết; không ai ghi tay thay.
- **Kiểm thử:** ca 17: giảm 5 tr, chốt `xuong` (B khác công ty) → một dòng −5 tr phải trả B; ca 26: đền 2 tr, chốt `doi_lap` → −2 tr phải trả L; ca 28: chốt `khach` → một phát sinh `cho_khach` trên deal, chưa có hoá đơn; mở lại → dòng đảo, tổng về 0 rồi theo phán quyết mới.
- **Lui lại:** đảo các dòng sinh ra (không xoá).
- **NỚI** theo CP-B.

---

## 9. Chia đợt

Đợt nhỏ, mỗi đợt một PR, đi lần lượt. Danh mục gọi C-17 là Đợt 2, C-16 là Đợt 3; trong đó chia nhỏ như dưới.

| Đợt | Gồm | Cần anh trả lời trước | Rủi ro / gộp thân |
|---|---|---|---|
| **0** (không chờ duyệt, theo danh mục mục 4 Đợt 1) | Lãi gộp không hiện số khi thiếu giá vốn (CP7, chỉ giao diện); cảnh báo phát sinh trùng (CP5 phần cảnh báo); kế toán nhận tin "sự cố ảnh hưởng tiền" (không số) | — | Chỉ siết, báo. Nhánh 481 đã có tin tiền: kiểm trùng trước |
| **2a** | BC-A: tập bên chung, nguyên nhân, lưu cột | 6.3 | Đụng 405, 415, 465, 475: gộp thân mới nhất |
| **2b** | BC-B + BC-C: tranh chấp, chỗ ghi chung, 48 giờ, người phân xử; chưa sinh tiền (phán quyết chỉ ghi) | 3.1, 3.7, N1, N3, N8 | NỚI quyền giữa công ty: test chéo T1, T5, T6, T7 |
| **3a** | CP-A + CP-B phần khoản đòi: thẻ SX / Lắp đặt không lập hoá đơn bán, `chi_phi_du_an`, nhận / phản bác | 2.5 | Thay thân `ghi_phat_sinh` (483 / 425), `su_co_truoc_them` (476) |
| **3b** | BC-D + CP-C: phán quyết sinh dòng tiền; lãi gộp đọc `gia_von` + `chi_phi_du_an`; tách quyền xem lãi gộp | 2.4, N2, N6 | **Gộp `tien_du_an` với đặc tả tiền**; `khoan_chi` (mục 3.1) cho phần "đã trả", cần `quy_tien` của đặc tả tiền có trước |
| **3c** | CP-D: giá ĐĐX, phải trả giữa công ty; CP-E hoa hồng | Sản xuất v0.3 (5.4), 2.5 C, N5 + kế toán xác nhận thuế | Chờ hai đặc tả khác |

Thứ tự 2a trước 3a vì khoản đòi cần ô bên chịu. 2b chạy được trước 3a: tranh chấp ghi được trên phát sinh / sự cố đã có.

**Hành động luôn trình anh** (CLAUDE.md 2.8), kể cả sau khi PR gộp: chạy migration trên CSDL thật; phát hành ngưỡng, hạn (luật tiền); chuyển hay sửa hoá đơn cũ trên CSDL thật.

---

## 10. Chỗ cần anh chốt

### 10.1 Câu đã có trong phiếu trình (`docs/nghien-cuu/phieu-trinh-anh-hung.md`)

| Ô | Câu phiếu | A / B / C (tóm tắt) | Đề xuất (tứ hợp) | Trong lúc chờ |
|---|---|---|---|---|
| **[CHỜ ANH CHỐT]** BC8 người phân xử | **3.1** | A không ai chốt · B giám đốc công ty bán chốt mọi khoản · C theo phạm vi: cùng công ty giám đốc, khác công ty hai giám đốc, bế tắc / trên ngưỡng anh | **C.** Pháp đạt. Tình: bên công ty khác có tiếng nói ngang. Lý: khoản nhỏ chốt ở công ty. Lệ: hai người, khác người đề nghị | Không người chốt; Đợt 2b không làm |
| **[CHỜ ANH CHỐT]** BC11 ngưỡng | **3.7** | A không ngưỡng · B một số tiền chung (mẫu 20 tr, anh điền) · C % giá trị deal | **B**, anh điền số | Như A: chỉ bế tắc mới lên anh |
| **[CHỜ ANH CHỐT]** CP1–CP3 tách chiều | **2.5** | A một loại phát sinh · B tách hai chiều, chi phí nội bộ có bên chịu · C như B + sổ phải trả giữa công ty ngay | **B** (Đợt 3a–3b); **C** ở Đợt 3c khi có Sản xuất v0.3 | Như A; chỉ cảnh báo trùng |
| **[CHỜ ANH CHỐT]** CP6, bảng 3.5 ai thấy lãi gộp | **2.4** | A ai xem tiền deal là thấy · B tách quyền xem giá vốn / lãi gộp; bên bán chỉ thấy giá ĐĐX trọn gói · C như B, Sale thấy tổng chi phí | **B** | Như A |
| **[CHỜ ANH CHỐT]** BC1 tập bên | **6.3** | A khách / nội bộ / bên thứ ba · B khách / bên bán / xưởng / đội lắp / bên thứ ba | **B, thêm `chua_ro`, `ncc`, `nha_xe` và ô nguyên nhân** (phiếu chưa ghi phần thêm; DM 3.2 đã chỉ ra) | Như A |
| Liên quan: hoàn / đền khách, người duyệt | **2.7**, Q-KT5 | (đặc tả tiền giữ) | Theo đặc tả tiền; đặc tả này chỉ thêm "bắt bên chịu" | — |
| Liên quan: khách chịu phí tại công trình | **4.3** | A không bảng giá · B bảng giá phí có phiên bản | B; kết quả "khách chịu" dùng 2.3 | — |
| Liên quan: giá ĐĐX | **5.4**, Q-KT11 | (đặc tả Sản xuất v0.3) | Kế toán ghi tay `gia_dat_xuong` tới khi có v0.3 | Ghi tay |

### 10.2 Câu **chưa có** trong phiếu (đề nghị thêm)

| # | Câu hỏi | A | B | C | Đề xuất (tứ hợp) | Trong lúc chờ |
|---|---|---|---|---|---|---|
| **N1** | Hạn 48 giờ cho bên bị ghi tên trả lời: tính thế nào, và im lặng thì sao? | 48 giờ đồng hồ; im lặng → lên người phân xử | 2 ngày làm việc; im lặng → lên người phân xử | 48 giờ; im lặng = coi như nhận | **B.** Tình: không phạt người nghỉ cuối tuần. Lý: khớp các hạn "giờ làm việc" khác của bốn vai. Lệ: im lặng không phải lời nhận (khác C) | Chưa có tranh chấp |
| **N2** | Phán quyết có được chia tiền cho hai bên (vd. bên bán 1 tr, xưởng 2 tr)? | Không; một bên chịu cả | Có; tối đa hai bên, chia theo số tiền | Có; chia theo % | **B.** Tình: lỗi hai phía là chuyện thường (ca 5: không tem). Lý: số tiền dễ kiểm hơn %. | Một bên |
| **N3** | Bằng chứng tối thiểu để ghi "xưởng chịu" / "đội lắp chịu" khi khác công ty, lúc chưa có biên bản giao nhận (C-22)? | ≥ 1 ảnh là đủ | Chỉ biên bản (chưa có thì luôn "chưa rõ") | Không cần bằng chứng | **A**, chuyển sang "ảnh hoặc biên bản" khi C-22 có. Tình: không treo mọi khoản tới khi có biên bản. Lý: ảnh là chứng cứ người phân xử xem được | — |
| **N4** | Đội lắp chịu tiền (ca 26): có trừ vào tiền công / lương thợ không? | Không; dừng ở "công ty lắp chịu", công ty lắp tự xử lý nội bộ ngoài hệ thống | Công ty lắp ghi "đã chuyển cho tổ / người" (không số trên lương) | Nối phiếu lương (cần đặc tả lương, vùng riêng tư) | **A.** Pháp: trừ lương có luật lao động riêng. Tình: không đưa lỗi cá nhân ra công ty khác thấy. Lý: ít dữ liệu riêng tư | A |
| **N5** | Hoa hồng giới thiệu: ghi ở đâu, ai duyệt, thuế? | Chưa làm | Dòng chi phí `hoa_hong` gắn deal, người nhận cá nhân ngoài; kế toán ghi khi trả; khấu trừ thuế theo xác nhận của kế toán | Như B, thêm Sale đề nghị lúc chốt deal, giám đốc duyệt mức | **C**, chỉ bật sau khi kế toán xác nhận cách khấu trừ thuế (hợp pháp là cổng cứng) | A |
| **N6** | Kế toán bên bán có thấy **tổng** chi phí ở công ty khác trong chuỗi (phí VC–LĐ, khoản đòi đã nhận), không dòng chi tiết? (BH2 5.2 H; phiếu 2.4 chỉ nói "bên bán thấy giá ĐĐX") | Không | Có, chỉ tổng theo nguồn | Có, cả dòng chi tiết | **B.** Lý: lãi gộp không trống với đúng người cần (ca 27). Tình: sổ trong của công ty khác vẫn kín. NỚI quyền giữa công ty: phải có test chéo | A (kế toán bên bán thấy trống) |
| **N7** | Ai **nhận** khoản đòi của xưởng / đội lắp thay bên bán? | Giám đốc bên bán | Kế toán bên bán | Sale của deal | **B, giám đốc thay khi kế toán vắng.** Tình: kế toán là người trả tiền. Lý: Sale không nên tự nhận chi phí làm giảm lãi deal mình | Chưa có khoản đòi |
| **N8** | "Giám đốc công ty" trong hệ thống là ai? | Vai mẫu mới "Giám đốc công ty", giữ quyền `phan_xu.chot` | Người quản lý phần (`nguoi_quan_ly_module`: phạm vi công ty với quyền `crm.chot`, `san_xuat.chot`…) | Chủ sở hữu công ty ghi trong hồ sơ | **A.** Lý: một quyền rõ ràng, đổi người không sửa mã. Tình: người quản lý phần là một bên của tranh chấp, không nên tự phân xử | Không người phân xử |
| **N9** | Dự án còn tranh chấp mở thì có đóng cuối được không? | Chặn đóng cuối | Cho đóng; tranh chấp sống riêng | — | **A.** Lý: giống luật "chưa thu đủ thì không đóng cuối" (TT3 luật 7). Lệ: mở rộng luật đã duyệt, không đặt luật mới | Chưa có đóng cuối |
| **N10** | Hạn phân xử trước khi tự lên anh / quản trị hệ sinh thái? | 3 ngày làm việc | 5 ngày làm việc | Không hạn | **A.** Tình: khách và đối tác không chờ lâu. Lý: khoản nhỏ thường chốt trong ngày | — |

### 10.3 Lệch phiếu cần báo phiên soạn phiếu

- Câu **6.3** phương án B thiếu `chua_ro`, NCC, nhà xe, ô nguyên nhân (DM 3.2 đã nêu; phiếu sửa lần 2 chưa thêm).
- Câu **2.4** chưa tách "kế toán bên bán thấy tổng chi phí công ty khác" (N6).
- Câu **3.1** đã đổi đề xuất sang C (sửa lần 2): khớp đặc tả này.

---

## 11. Giới hạn

- Đối chiếu mã bằng đọc file trên nhánh `viec/pkmax-bit`; **không** chạy test, không PGlite, không bấm giao diện vòng này.
- Phần "đang làm" (483 `cho_khach`, 481 tin tiền) chỉ biết qua ghi chú phiên `not-tien`; chưa đọc thân hàm.
- Hai đặc tả soạn song song (`tai-chinh-ke-toan-v2.md`, `hop-dong-bao-gia.md`) tôi chỉ đọc các dòng nối (grep `ben_chiu`, `khoan_chi`, `C-16`, `C-17`), chưa đọc hết.
  Chỗ phải gộp thân trước khi viết migration: `tien_du_an` (với đặc tả tiền), `ghi_phat_sinh` (với đặc tả hợp đồng). Tập bên chịu dùng chung với `de_nghi_tien.ben_chiu` và `de_nghi_gia.ben_chiu`.
- Số tiền, hạn (48 giờ, 3 ngày, 7 ngày) là **đề xuất**; khi anh duyệt thì thành luật có phiên bản (K8), không ghi cứng trong mã.

---

## Bản vẽ Stitch

Project Stitch `8369636615145157416` ("QLCV2 · Đ2-3 Tiền, hợp đồng, giao nhận, quyền"). Danh sách đủ và lý do dùng project riêng: [`../32-stitch-dot2-3.md`](../32-stitch-dot2-3.md). Bản vẽ [đề xuất], chưa ai duyệt giao diện; chưa xem ảnh từng màn.

| Mã | Màn | Id màn | Minh hoạ | Câu phiếu |
|---|---|---|---|---|
| CP1 | Chi phí dự án và lãi gộp: khoản đòi chờ nhận, lãi gộp "chưa có số" khi thiếu giá vốn | `208f95553ba644868f57d4628d4174e5` | CP-A, CP-B, CP-C, CP-D | 2.4, 2.5 |
| CP2 | Tranh chấp: chỗ ghi chung + phân xử, **phương án C** (hai giám đốc cùng chốt) [đề xuất] | `04435a14f9134261aa56f1a96484f467` | BC-A, BC-B, BC-C, BC-D | 3.1 C, 3.7, 6.3 |
| CP2b | Tranh chấp, **phương án B** (giám đốc công ty bán chốt một mình) | `3853072dd3de42eb845776b23f976790` | BC-C | 3.1 B |

Bảng "ai thấy số nào" (mục 3.5) vẽ chung ở màn QC3 (`quyen-giua-cong-ty.md`). **Chưa vẽ:** hộp ghi chi phí / báo sự cố có bộ chọn bên, trang danh sách Tranh chấp, CP-E.
