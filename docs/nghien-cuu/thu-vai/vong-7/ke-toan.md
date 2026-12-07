# Vòng 7 — Kế toán: K1–K4

Ngày 07/12/2026. Vai: kế toán. Không sửa code, không migration, không commit, không áp gì lên CSDL.

## Luật mới 07/12 và trạng thái

- Người dùng (pkmax-bit, 07/12), nguyên văn qua PM: "cách bên 4 vai trò hoạt động là tương tác trên giao diện không dùng qua lệnh".
  Từ đó, mọi kết luận của vai phải bấm / gõ / kéo trên `http://localhost:5174`. Giao diện không làm được thì ghi "giao diện không có cách".
- **Kết luận K1–K4 dưới đây lấy từ bấm thật** trên `ketoan.localhost:5174` (lần 2, lần 3) và từ Sale bấm báo lại.
  Phần "ghi chú PGlite" trong mỗi tình huống chỉ để tham khảo, không phải kết luận.
- **541 đã áp dev (07/12, người dùng cho áp):** deal đã thắng vẫn mở ô phiếu Sale / Kế toán và được nhắc. Khi bấm lại K2: kiểm ô Kế toán có hiện trên Deal A sau khi chốt hợp đồng không, và ai giữ ô đó.
- Lỗi "sửa hoá đơn của phát sinh đã đảo" (K2) **chưa sửa**; PM gom vào báo cáo.

## Bấm thật 07/12, lần 1 (giao diện, `localhost:5174`, "Thử Kế Toán" vai Nhân viên)

Người dùng đăng nhập cho phiên này. Kế toán chỉ bấm / gõ đường dẫn trên giao diện.

| Bước | Thấy gì | Mức |
|---|---|---|
| Trang chủ | Chỉ **4 phân hệ**: Nhân sự, Hệ thống, "Tài chính & Kế toán" (Sắp có), "Kho & Chuỗi cung ứng" (Sắp có). Nút chọn phân hệ chỉ có Trang chủ, Nhân sự, Hệ thống. **Không có CRM, không có Dự án** (vòng 6 tài khoản này còn thấy CRM, Dự án) | **chặn việc**: kế toán không có lối nào vào Hoá đơn, Công nợ, Dự án từ menu |
| Chuông | 3 tin: "Thẻ quá hạn 05/12: [CRM] #278…", "Thử Lắp Đặt thêm bạn vào [Lắp đặt #1] … Làm lại 2 tấm tủ dưới (cắt sai) — vai Tham gia", "Thẻ đến hạn ngày mai #278". **Không tin tiền nào** | — |
| Bấm tin #278 | Sang `/modules/crm?record=…`, trang **trắng** (chỉ khung chờ), đợi hơn 8 giây không hiện gì, không câu báo | gây phiền |
| Gõ đường dẫn `/modules/crm/invoices` | Trang "Chứng từ bán hàng" mở (có tab Báo giá / Đơn hàng / Hoá đơn / Công nợ), bảng Hoá đơn báo **"Lỗi máy chủ"** | **chặn việc** |
| Tab **Công nợ** | Báo **"Chưa đăng nhập"** (góc phải vẫn hiện "Thử Kế Toán"). Khối **"Deal đã chốt chưa có hoá đơn"** (533) hiện, nhưng vừa báo "Chưa đăng nhập" vừa ghi **"Deal đã chốt nào cũng đã có hoá đơn."**: lỗi mà vẫn hiện câu trống như thể không có gì | gây phiền (câu trống sai khi lỗi: người đọc tưởng không quên hoá đơn nào) |
| Tải lại trang | Về **trang đăng nhập**: phiên hết khoảng **2 phút** sau khi người dùng đăng nhập | **dừng**, đã báo PM |

**Lưu ý của PM (07/12):** bốn vai cùng mở `localhost:5174` nên dùng chung chỗ lưu đăng nhập. Vai khác đăng nhập là đè mất phiên kế toán, khớp với "hết phiên sau 2 phút". Ba điều trên (chỉ 4 phân hệ, trang CRM trắng, "Lỗi máy chủ" / "Chưa đăng nhập") **rất có thể do phiên bị đè giữa chừng**, thậm chí đang dùng phiên của tài khoản khác. **Chưa coi là lỗi hệ thống.** Kế toán chuyển sang `http://ketoan.localhost:5174` (cùng máy chủ, chỗ lưu đăng nhập riêng) và sẽ bấm lại.

**Kết luận lần 1 (tạm, chờ bấm lại):** chưa bấm được K1–K4. Tài khoản kế toán không thấy CRM / Dự án trong menu. Trang Hoá đơn lỗi máy chủ, rồi phiên hết. Kết quả K1–K4 vẫn là ghi chú PGlite ở dưới.

## Bấm thật 07/12, lần 2 (`ketoan.localhost:5174`, chỗ lưu đăng nhập riêng)

| Bước | Thấy gì | Mức |
|---|---|---|
| Trang chủ | **11 phân hệ** (Nhân sự, Dự án, CRM — Kinh doanh, Sản xuất, Lắp đặt – Vận chuyển, Không gian chung, Sự kiện, Kế hoạch phòng ban, Hệ thống + 2 "Sắp có"). Chuông 4 tin | — |
| Kết luận về lần 1 | "Chỉ 4 phân hệ", "CRM trắng", "Lỗi máy chủ", "Chưa đăng nhập" ở lần 1 **là do phiên bị vai khác đè**, không phải lỗi hệ thống. **Gỡ hai mức "chặn việc" của lần 1.** Câu trống sai khi lỗi ở khối "Deal đã chốt chưa có hoá đơn" vẫn giữ mức gây phiền (giao diện nên báo lỗi, không ghi "đã có hoá đơn hết") | — |
| CRM, Kanban | Lead 1 / Deal 1 / Khách 0, chỉ thẻ của mình (#336 vòng 6). **Không thấy Deal A #367, Deal B #368 của Sale**: vai Nhân viên chỉ thấy thẻ mình phụ trách | **chặn việc** cho K1, K2, K4: kế toán không có quyền xem deal của Sale. Cấp vai Kế toán = K-01, TRÌNH ANH HÙNG |
| K3 — tạo thẻ | "Tạo thẻ" → **#369 "[THỬ-V7-KETOAN] Deal C — ghi nhầm"**, SĐT 0900000771, 20 tr. Thẻ mở ngay, có khối "Báo giá · Hoá đơn" | — |
| K3 — dòng hàng, báo giá, đơn | "Mở" → "Dòng tự nhập" "Tủ bếp thử K3" 20 tr → "Lưu dòng hàng" → "Tạo báo giá" **BG-00030** → "Lập đơn" **DH-00030**. Hộp "Tạo báo giá" bấm xong không đóng ngay, khối vẫn ghi "Chưa có chứng từ" vài giây rồi mới hiện BG | gây phiền (không có dấu đang lưu) |
| K3 — lập hoá đơn | "Lập hoá đơn" (hạn 14/12) → báo **"Không kết nối được máy chủ"**. Bấm lại → **"Chứng từ này đã có hoá đơn — huỷ cái đó trước nếu muốn lập lại"**. Nghĩa là lần đầu **đã lập được** nhưng giao diện báo lỗi. Đóng hộp: khối vẫn ghi Hoá đơn 0 đ, không hiện hoá đơn | gây phiền: báo lỗi giả dễ làm người ta bấm lại hoặc lập thêm. Chặn trùng thì có, tốt |
| Tải lại trang | Lần 1: "Không kết nối được máy chủ" (góc trên vẫn "Máy chủ hoạt động 19ms"). Lần 2 (sau 8 giây): **về trang đăng nhập** | **dừng**, đã báo PM. Không tự nhập mật khẩu |

**Chưa bấm được:** ghi thu nhầm, xoá có lý do, ghi lại, xem chuông (K3); K1, K2, K4 (không thấy deal của Sale).

**PM 07/12 sau lần 2:**
- Bị đăng xuất là vì tải lại trang lúc máy chủ chậm thì web xoá luôn đăng nhập. PM đã sửa trên dev: web chỉ bỏ phiên khi máy chủ báo rõ là hết hạn.
- Lỗi "Lập hoá đơn báo không kết nối nhưng đã lập" xếp mức gây phiền (máy chủ chậm), PM gom.
- #367 và #368 không chốt được trên giao diện vì bắt tải ảnh. Đổi cách bấm:
  - K1 và K2 dùng deal **#305** (đã chốt, có SX #26 và LĐ #1). Không thấy #305 thì ghi "giao diện không có cách: thiếu quyền".
  - K4 dùng #368 hoặc một deal [THỬ] đã chốt mà chưa có hoá đơn. Không có thì ghi "không dựng được".
  - K3 dùng #369.

## Bấm thật 07/12, lần 3 (`ketoan.localhost:5174`, sau khi người dùng đăng nhập lại, đã tải lại trang một lần)

| Bước | Thấy gì | Mức |
|---|---|---|
| Phiên | Giữ được suốt lần bấm (khoảng 15 phút, nhiều lần tải trang). Cách sửa của PM có tác dụng | — |
| CRM, ô tìm, gõ `#305` | "Không có thẻ nào khớp "#305"" | K1, K2: **giao diện không có cách: thiếu quyền** |
| Hoá đơn | Chỉ 7 hoá đơn của chính mình (#278, #336, #369). **HD-00045** của #369 có, 20 tr, Chưa thu: xác nhận lần 2 đã lập được dù báo lỗi. Không thấy HD-00043 / 46 / 47 của Sale | — |
| K3: HD-00038 (#336), "Ghi khoản thu" | Ô số tiền **điền sẵn 35 tr** (cả số còn nợ). Sửa thành 5 tr, ghi chú "K3 khách #369 chuyển khoản" → ghi được, **không hỏi lại**, không hiện tên khách cạnh ô tiền | gây phiền (G3) |
| K3: thùng rác cạnh khoản 5 tr | Hộp "Xoá khoản thu 5.000.000 đ — Lý do ghi vào nhật ký; người chốt tiền và Sale phụ trách được báo". Gõ "nhầm" → chữ đỏ "Ghi ít nhất 10 ký tự", nút mờ. Gõ đủ → xoá được, HD-00038 về 35 tr còn nợ | — (tốt) |
| K3: sau khi xoá | Trên hoá đơn **không còn dòng nào** cho biết từng có khoản bị xoá. Tab "Lịch sử (2)" của thẻ #336 chỉ có "Tạo bản ghi", "Cập nhật giá trị tiền": **không có dòng ghi thu, không có dòng xoá** | gây phiền: kế toán không tự soát lại được việc mình đã xoá |
| K3: HD-00045 (#369), ghi lại 5 tr | Ghi được. HD-00045 "Thu một phần", còn 15 tr | — |
| K3: chuông | 5 tin, **không tin nào về khoản thu bị xoá**. Thử Kế Toán vừa là người xoá vừa là Sale phụ trách #336. Ai là "người chốt tiền" và người đó có nhận tin không: **giao diện không có cách** xem từ tài khoản này | — |
| Công nợ | 3 deal của mình. #278 "Tổng tiền −10.000.000 đ, Còn phải thu −10.000.000 đ": số âm, không ghi là phải trả lại khách. Ô số to ở đầu trang bị cắt chữ ("40.000.00₫" đè lên biểu tượng) | nhỏ |
| K4: khối "Deal đã chốt chưa có hoá đơn" | "Deal đã chốt nào cũng đã có hoá đơn." Hướng dẫn "?" ghi bước 4 "Chỉ hiện deal bạn được xem giá trị tiền": câu trống đúng với quyền của tài khoản, nhưng người đọc tưởng **cả công ty** không quên hoá đơn nào | gây phiền |
| Hướng dẫn "?" trang hoá đơn | Có mục "Xoá khoản thu ghi nhầm (phải ghi lý do)" 4 bước, ghi "Nhật ký giữ nguyên khoản đã xoá" và "người chốt tiền và Sale phụ trách được báo (tin không có số tiền)". Khớp hộp xoá. Nhưng **nhân viên không có chỗ nào xem nhật ký đó** | — |

## Dữ liệu chung Sale đã dựng (bấm thật, 07/12)

- **Deal A** = #367 "[THỬ-V7] Bếp chữ L — anh Thử A": BG-00028 → DH-00028 → **HD-00043** 120 tr.
  Đợt "Cọc 30%" 36 tr hạn 08/12 (**đã thu 36 tr**); "Đợt 2 — 70% khi bàn giao" 84 tr hạn 25/12.
- **Deal B** = #368 "[THỬ-V7] Tủ áo 3 cánh — chị Thử B": BG-00029 → DH-00029 45 tr, **chưa có hoá đơn**.
- Cả hai đang ở cột **"Deal mới"**, chưa thắng. Chốt "Đã ký hợp đồng" bị chặn vì phiếu khảo sát bắt buộc tải ảnh, đang chờ người dùng tải. Chưa có thẻ Sản xuất / Lắp đặt.
- **Sale bấm nhầm khi dựng:** form "Ghi khoản thu" mở sẵn, số mặc định = **cả hoá đơn 120 tr**, không theo đợt. Sale lỡ ghi 120 tr, rồi xoá có lý do (532) và ghi lại 36 tr theo đợt Cọc.
  Đây là bằng chứng bấm thật cho lỗi "ô số tiền điền sẵn toàn bộ số còn nợ" (G3 vòng 2; vòng 6 mục 6.1). Mức: **gây phiền** (đã sửa được nhờ 532; không có thì tiền sai).

## Cách làm chung (ghi chú PGlite)

- **Lúc làm PGlite (sáng 07/12) chưa bấm thật được.** Các kết luận đã thay bằng mục "Bấm thật" ở từng tình huống.
  - `http://localhost:5174` mở ra trang đăng nhập (phiên "Thử Kế Toán" không còn). `localhost:4002` (bộ dev thứ hai) đã tắt.
  - Kế toán không tự nhập mật khẩu và đã báo PM.
  - Kể cả đăng nhập được, tài khoản dev vai **Nhân viên** không thấy Deal A / B của Sale (vòng 6), nên K1, K2, K4 chỉ làm được qua Sale.
- **PGlite + đọc mã**:
  - nhánh `viec/pkmax-bit` `158986a`, áp 001…539, bỏ 111 và **540** (dev chưa áp);
  - **0 migration lỗi**; kịch bản tạm đã xoá khỏi repo.
- Tài khoản giả:
  - **KT riêng**: vai có xem tiền + chốt CRM cả công ty, tức là một "người chốt tiền";
  - **KT nhân viên**: vai `nhan_vien`, giống "Thử Kế Toán" trên dev;
  - Sale; quản trị (cũng là người chốt tiền).
- Dữ liệu PGlite:
  - **Deal A**: 100 tr, ở cột thắng; Cọc 30, Đợt 2 40, Còn lại 30; đã bàn giao Sản xuất + Lắp đặt.
  - **Deal B** `[THỬ-V7] Tủ áo 3 cánh — chị Thử B`: 45 tr, chốt cách đây 10 ngày, chưa có hoá đơn.
  - **Deal C** `[THỬ-V7-KETOAN] Deal C`: 20 tr, có hoá đơn, dùng cho K3.
- **Hướng dẫn "?"**: không mở được (chưa đăng nhập), nên mục 4 ở mỗi tình huống ghi "chưa xem".

## K1 — Khách chuyển thiếu 2 tr đợt 2, xin nợ tới lúc lắp (KH)

### Bấm thật (kết luận)

1. **Diễn biến:** PM đổi sang deal #305 (đã chốt, có Sản xuất #26, Lắp đặt #1). Kế toán gõ `#305` ở ô tìm CRM: "Không có thẻ nào khớp". Trang Hoá đơn và Công nợ chỉ có hoá đơn của chính mình, không có hoá đơn nào của #305.
2. **Kết cục:** **bế tắc.** Kế toán không mở được deal, không ghi được khoản thu thiếu, không xem được đợt, không thấy cổng giao hàng.
3. **Chức năng đã dùng:** ô tìm CRM, trang Hoá đơn, trang Công nợ.
4. **Hướng dẫn "?":** trang Công nợ có mục "Xem công nợ theo từng deal". Không có mục nào nói khi không thấy deal của người khác thì làm gì.
5. **Chỗ chưa giải:**

| Chỗ | Mức |
|---|---|
| Tài khoản kế toán (vai Nhân viên) không thấy deal của Sale: **giao diện không có cách: thiếu quyền** | **chặn việc** |
| "Sale hạ số tiền đợt tới hạn không lý do, không báo": chưa bấm được trên giao diện, chỉ có ghi chú PGlite ở dưới | chưa xác nhận |

6. **Đề xuất:** có vai Kế toán (xem và ghi tiền mọi deal của công ty, không sửa deal): **TRÌNH ANH HÙNG** (K-01).
   Trong lúc chờ: Sale ghi khoản thu thay, kế toán chỉ đối soát sao kê [đề xuất, thoả thuận giữa vai].
7. **Cách xác nhận:** đăng nhập một tài khoản có quyền xem tiền cả công ty, mở #305, ghi 38 tr vào Đợt 2, sửa đợt cho nợ 2 tr, xem cổng giao hàng và chuông.

### Ghi chú PGlite (tham khảo, không phải kết luận)

1. **Diễn biến:**
   - Đợt 2 (40 tr) hạn hôm qua. KT riêng ghi thu cọc 30 tr và 38 tr vào Đợt 2 (ghi chú "Khách CK thiếu 2tr"): được.
   - Công nợ (533): HĐ còn 32 tr, **hạn đợt 06/12, quá hạn 2.000.000**. Cổng giao hàng: "đợt 'Đợt 2' (hạn 06/12) chưa thu đủ".
   - Thợ nhắc đợt quá hạn (482): **Sale** nhận "Đợt 2 … quá hạn 06/12, chưa thu đủ". Kế toán chưa nhận vì chưa quá 7 ngày.
   - Sale "cho nợ tới lúc lắp" bằng cách **sửa lịch thanh toán**: Đợt 2 còn 38 tr (giữ hạn cũ), thêm đợt "Đợt 2 — phần nợ tới lúc lắp" 2 tr hạn sau ngày lắp. Lưu **không cần lý do**, **không ai được báo**. Cổng lập tức **ĐẠT**. Công nợ hết quá hạn.
2. **Kết cục:** giải được trong hệ thống. Nhưng cách giải là Sale tự cho nợ: cổng mở lặng lẽ, kế toán không biết.
3. **Chức năng đã dùng:** 086 / 461 `ghi_khoan_thu`; 533 `ds_chung_tu` (`dot_han`, `dot_qua_han`); 482 `nhac_dot_qua_han`; 481 `luu_dot_tt`.
4. **Hướng dẫn "?":** chưa xem.
5. **Chỗ chưa giải được:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Sale **hạ số tiền đợt đã tới hạn** và dồn phần thiếu sang đợt mới hạn sau: không lý do, không báo, cổng mở | 481 chỉ bắt lý do khi **dời hạn / bỏ hạn / xoá** đợt tới hạn; đổi **số tiền** chỉ ghi nhật ký (481 tự ghi "không thuộc việc này"). Đây vẫn là đường "cho nợ lặng lẽ" của ca 19 | **chặn việc** (tiền: hàng có thể đi khi chưa thu; kế toán không biết) |
| Tài khoản kế toán trên dev (vai Nhân viên) không thấy Công nợ Deal A | Không có vai Kế toán (K-01) | **chặn việc** |
| Kế toán chỉ được nhắc khi quá hạn hơn 7 ngày | Ngưỡng cố định trong 482 | nhỏ |

6. **Đề xuất:**
   - [đề xuất] Giảm số tiền một đợt đã tới hạn (theo ngày giao) cũng tính như dời hạn: bắt lý do, báo người chốt tiền. Làm ngay được, chỉ siết.
   - [đề xuất] Có kiểu đợt "cho nợ tới ngày …" phải có người duyệt. Ai duyệt: **TRÌNH ANH HÙNG** (bai-hoc-2 5.2 I).
7. **Cách xác nhận:** PGlite, đọc mã 481.

## K2 — Sau phát sinh S1 khách bớt một phần, đòi hoá đơn đúng số cuối (KH)

**Sale bấm trên giao diện (07/12, Sale báo lại, Deal A #367 chưa thắng):**
- Sale ghi phát sinh "Kính có phí" 10 tr, chờ khách. Giao diện mở ô "Lấy ý khách" cho Sale.
- Sale bấm "Khách đã đồng ý" (có hộp hỏi lại). Giao diện lập **HD-00046** 10 tr, ô của Sale tự chuyển Xong.
- Giao diện mở ô **"Thu tiền phát sinh"** hạn 12/12, **giao cho một tài khoản quản trị, không phải Thử Kế Toán**, trạng thái "Chưa xem".
- Không có ô Xưởng, vì deal chưa có thẻ Sản xuất.

Kết quả **khớp ghi chú PGlite** ở dưới: ô kế toán rơi vào người quản lý CRM đầu tiên. Người làm kế toán thật không nhận việc, nên tiền phát sinh không ai thu (chặn việc, dính K-01).
Phần "khách bớt 4 tr" và "đảo" chưa bấm trên giao diện, chờ bấm trên #305.

**Sale bấm trên deal đã kết thúc #305 (07/12, pipeline Khách hàng):**
- Sale ghi phát sinh "Kính có phí" 8 tr "[THỬ-V7-SALE] S1 Khách đã cọc xin thêm tủ trên 1 md", chờ khách.
- Khách đồng ý → giao diện lập **HD-00047** 8 tr, "Chưa thu". Deal còn nợ 62.160.000 đ.
- **541 có tác dụng trên giao diện:** deal đã kết thúc vẫn mở ô phiếu.
- Ô "Thu tiền phát sinh" vẫn **giao cho tài khoản quản trị**, "Chưa xem", hạn 12/12.
- Nút "Thêm ô" chỉ cho chọn Xưởng / Lịch lắp / Sale – báo khách, **không có Kế toán**. Sale không chuyển ô cho kế toán được: **giao diện không có cách**. Mức: **chặn việc** (tiền phát sinh không tới tay người thu; K-01, TRÌNH ANH HÙNG).
- Bước tiếp của kế toán: đảo một phần HD-00047 (khách bớt), rồi kiểm số cuối và ô kế toán.

### Bấm thật (kết luận)

1. **Diễn biến:**
   - Sale bấm hai lần (ở trên): trên #367 ra HD-00046 10 tr, trên #305 ra HD-00047 8 tr.
   - Cả hai lần, ô "Thu tiền phát sinh" giao cho tài khoản quản trị.
   - Kế toán gõ `#305`: không thấy. Trang Hoá đơn không có HD-00046 / 47.
   - Bước "khách bớt, đảo một phần, ra số cuối" kế toán **không bấm được**.
2. **Kết cục:** **bế tắc.**
   - Tiền phát sinh có hoá đơn, nhưng việc thu nằm ở tài khoản quản trị.
   - Người làm kế toán không thấy deal, không thấy hoá đơn, không nhận ô.
3. **Chức năng đã dùng:**
   - phiếu phát sinh, "Khách đã đồng ý", ô phiếu (538, 541): Sale bấm;
   - ô tìm CRM, trang Hoá đơn: kế toán bấm.
4. **Hướng dẫn "?":** trang hoá đơn có mục "Sửa hoá đơn đã có khoản thu làm giảm tổng tiền" và "Huỷ hoá đơn (hoá đơn sai, hoá đơn của phát sinh đã đảo)". Không có mục nào nói gộp phát sinh và phần bớt thành một hoá đơn số cuối.
5. **Chỗ chưa giải:**

| Chỗ | Mức |
|---|---|
| Kế toán không thấy deal / hoá đơn phát sinh của Sale: **giao diện không có cách: thiếu quyền** | **chặn việc** |
| Ô "Thu tiền phát sinh" giao cho quản trị. "Thêm ô" không có lựa chọn Kế toán, nên Sale không chuyển được: **giao diện không có cách** | **chặn việc** |
| Deal đã chốt không có ô (lỗi tìm ra trong PGlite) | **đã hết**: 541 đã áp, Sale bấm thấy ô trên #305 |
| "Sửa hoá đơn đã đảo, khách được trừ hai lần" (PGlite) | chưa xác nhận trên giao diện: kế toán không tới được hoá đơn |

6. **Đề xuất:**
   - [đề xuất] Ô "Thu tiền phát sinh" giao cho người giữ vai Kế toán. Trong lúc chưa có vai: "Thêm ô" có lựa chọn "Kế toán – thu tiền" để Sale chọn người. Ai được giao tiền: **TRÌNH ANH HÙNG** (K-01).
   - Hai đề xuất PGlite ở dưới (chặn sửa hoá đơn đã đảo; giữ ô khi đảo một phần) vẫn giữ, chờ bấm xác nhận.
7. **Cách xác nhận:**
   - Tài khoản quản trị (đang giữ ô) mở #305, đảo 3 tr trên HD-00047.
   - Xem ô kế toán có tự đóng khi còn 5 tr không.
   - Thử "Sửa hoá đơn" HD-00047.

### Ghi chú PGlite (tham khảo, không phải kết luận)

1. **Diễn biến** (phát sinh 10 tr "chờ khách đồng ý" → đồng ý → khách bớt 4 tr):
   - **Lần 1, Deal A ở cột thắng (đã kết thúc, như deal đã ký hợp đồng):** Sale ghi phát sinh chờ khách, khách đồng ý → HD 10 tr. **Phiếu không sinh ô nào** (không ô "Lấy ý khách", không ô "Thu tiền phát sinh"). Khối "Phát sinh đang mở" của deal: trống. Không ai nhận tin.
   - **Lần 2, cùng dữ liệu nhưng deal chưa kết thúc:**
     - đủ ô: "Lấy ý khách" của Sale tự đóng khi đồng ý;
     - ô **"Thu tiền phát sinh"** mở, **người giữ là quản trị** (người chốt tiền đầu tiên theo mã), không phải KT riêng;
     - quản trị nhận "Bạn có việc mới: Thu tiền phát sinh … hạn 15/12".
   - Khách bớt 4 tr: Sale **đảo một phần** (`ghi_phat_sinh_dao` 4 tr) → HD −4 tr (nhãn "dao"), HD 10 tr nhãn "bi_dao" (533). Ô "Thu tiền phát sinh" **tự đóng** ("Phát sinh đã bị đảo") **dù còn 6 tr phải thu**.
   - Khách đòi **một** hoá đơn đúng số cuối. KT riêng sửa HD phát sinh 10 → 6 tr (có lý do): **được**. Thu 6 tr: được, HD "đã thu".
   - **Tiền deal sau đó:** doanh thu **102 tr** (100 + 6 − 4), đáng lẽ **106 tr** (100 + 10 − 4). **Khách được trừ 4 tr hai lần.** Hệ thống không chặn, không cảnh báo.
   - KT riêng thử đóng ô kế toán có lý do: **bị chặn** "Chỉ người giữ ô hoặc người ghi phát sinh đóng được".
2. **Kết cục:** **bế tắc / sai tiền.** Theo đường bình thường (đảo một phần) thì có hai hoá đơn, không ra một hoá đơn đúng số cuối. Theo đường "sửa hoá đơn cho đúng số cuối" thì sai doanh thu 4 tr. Với deal đã chốt, phiếu không có ô nào để ai theo dõi.
3. **Chức năng đã dùng:** 483 (chờ khách, `dong_y_phat_sinh`), 493 / 510 (đảo), 533 (nhãn đảo), 538 (phiếu, ô), 481 (`sua_chung_tu` có lý do).
4. **Hướng dẫn "?":** chưa xem.
5. **Chỗ chưa giải được:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| **Sửa hoá đơn của phát sinh đã bị đảo** được, gây trừ hai lần | 511 chặn **huỷ** hoá đơn đã đảo, nhưng `sua_chung_tu` (481) không kiểm nhãn đảo. Lỗi | **chặn việc** (sai tiền) |
| **Deal đã chốt (cột thắng) thì phiếu phát sinh không có ô nào** | `ps_the_dich` (538) trả rỗng khi thẻ đích `ket_thuc_luc` có giá trị; deal vào cột thắng thì `chuyen_buoc` đặt `ket_thuc_luc`. Test 538 chỉ dùng deal **đang mở**. Phát sinh thường đến **sau** khi đã ký, nên gần như mọi phiếu thật sẽ rơi vào trường hợp này. Đã nhờ Sale xác nhận trên dev (Deal A); **07/12: chưa xác nhận được**, Deal A / B chưa dựng vì phiên Sale cũng đang ở trang đăng nhập | **chặn việc** (phiếu mất tác dụng) |
| Ô "Thu tiền phát sinh" giao cho **quản trị**, không phải kế toán | Người giữ = "người chốt tiền" đầu tiên theo mã (`nguoi_quan_ly_module(... 'crm')`); không có vai Kế toán. KT riêng thấy ô nhưng không đóng được | gây phiền |
| Đảo **một phần** làm ô kế toán **tự đóng** dù còn tiền phải thu | `ps_sau_them` / `ps_sau_sua` đóng mọi ô của phiếu khi có `dao_id`, không xét đảo hết hay một phần | gây phiền |
| Không có "một hoá đơn đúng số cuối" | Hoá đơn giảm là hoá đơn riêng; không có hoá đơn điều chỉnh trỏ gốc (K-07, phương án (b)) | gây phiền (cách ghi sổ) |

6. **Đề xuất:**
   - [đề xuất] Chặn `sua_chung_tu` trên hoá đơn có nhãn đảo (`bi_dao` / `dao`), cùng câu như 511 ("xoá phát sinh giảm trước"). Làm ngay, siết.
   - [đề xuất] Ô phiếu phát sinh trên deal: cho phép deal **đã thắng** (đã ký hợp đồng) nhận ô Sale / Kế toán; chỉ bỏ qua deal huỷ hoặc xoá. Làm ngay.
   - [đề xuất] Đảo **một phần** thì giữ ô kế toán, sửa nội dung "Thu tiền phát sinh còn lại".
   - [đề xuất] Người giữ ô kế toán = người có vai Kế toán (K-01), không lấy người chốt tiền đầu tiên. **TRÌNH ANH HÙNG**.
   - [đề xuất] Hoá đơn điều chỉnh trỏ hoá đơn gốc / gộp in một hoá đơn số cuối: **TRÌNH ANH HÙNG** (cách ghi sổ, `../ke-toan.md` mục 5 câu 1).
7. **Cách xác nhận:** PGlite (hai lượt: deal kết thúc / chưa kết thúc), đọc mã 538 `ps_the_dich`, `tao_o_phat_sinh`, `ps_sau_them`.

## K3 — Kế toán ghi thu nhầm vào deal khác (LỖI)

### Bấm thật (kết luận)

1. **Diễn biến:**
   - Tạo thẻ #369, rồi "Dòng tự nhập" 20 tr, BG-00030, DH-00030, HD-00045.
   - Ghi 5 tr vào **HD-00038 của #336** (đáng lẽ của #369). Ô tiền điền sẵn 35 tr; giao diện không hỏi lại.
   - Bấm thùng rác: hộp bắt lý do. "nhầm" bị chặn ("Ghi ít nhất 10 ký tự"). Gõ đủ thì xoá được.
   - Ghi lại 5 tr vào HD-00045. Số còn nợ hai bên đúng: 35 tr và 15 tr.
2. **Kết cục:** **tự giải được trên giao diện.** Nhưng sau khi xoá, kế toán không thấy dấu vết gì: hoá đơn và Lịch sử thẻ đều không có dòng xoá; chuông không có tin.
3. **Chức năng đã dùng:**
   - "Tạo thẻ", "Dòng tự nhập", "Tạo báo giá", "Lập đơn", "Lập hoá đơn";
   - "Ghi khoản thu", thùng rác "Xoá khoản thu" (532);
   - tab Lịch sử của thẻ, chuông.
4. **Hướng dẫn "?":** trang hoá đơn có mục "Xoá khoản thu ghi nhầm (phải ghi lý do)". Bốn bước đúng với hộp xoá. Mục này nói "nhật ký giữ nguyên khoản đã xoá", nhưng không nói xem nhật ký ở đâu.
5. **Chỗ chưa giải:**

| Chỗ | Mức |
|---|---|
| Lập hoá đơn báo "Không kết nối được máy chủ" nhưng thật ra đã lập. Bấm lại thì báo "đã có hoá đơn". Khối trên thẻ không tự hiện hoá đơn | gây phiền (máy chủ chậm, PM gom) |
| Ô số tiền điền sẵn cả số còn nợ (35 tr). Không hiện tên khách cạnh ô tiền, nên dễ ghi nhầm deal | gây phiền (G3) |
| Sau khi xoá, nhân viên **không thấy dòng nào** về khoản đã xoá: không trên hoá đơn, không ở Lịch sử thẻ | gây phiền |
| Ai nhận tin xoá (người chốt tiền): **giao diện không có cách** xem từ tài khoản kế toán | chưa xác nhận |
| Không có "chuyển khoản thu sang hoá đơn khác"; phải xoá rồi ghi lại (khoản mới mang ngày hôm nay) | nhỏ (K-05) |

6. **Đề xuất:**
   - [đề xuất] Hoá đơn hiện dòng mờ "Đã xoá 5.000.000 đ, 07/12, lý do …, người xoá". Tab Lịch sử của thẻ có dòng ghi thu / xoá thu. Chỉ thêm chỗ xem, không nới quyền: người xem được hoá đơn thì xem được dòng xoá.
   - [đề xuất] Hiện tên khách và số thẻ to cạnh ô số tiền. Ô số tiền để trống hoặc lấy số của đợt gần nhất.
   - Nút "Chuyển sang hoá đơn khác": **TRÌNH ANH HÙNG** (cách ghi sổ).
7. **Cách xác nhận:**
   - Mở HD-00038: khoản 5 tr không còn, còn nợ 35 tr.
   - Mở HD-00045: có khoản 5 tr "K3 ghi lại đúng deal".
   - Tài khoản quản trị xem chuông có tin "Xoá một khoản thu của hoá đơn HD-00038" không.

### Ghi chú PGlite (tham khảo, không phải kết luận)

1. **Diễn biến:**
   - KT riêng ghi 10 tr ("CK khách A") vào hoá đơn **Deal C**: được (không có gì so tên khách).
   - Xoá không lý do: không còn đường (532 bỏ hàm một tham số).
   - Xoá với lý do "nhầm": chặn "Xoá khoản thu cần ghi lý do (từ 10 ký tự)".
   - Xoá với lý do đủ: được. Ghi lại 10 tr đúng Deal A (đợt Còn lại): được.
   - **Tin:** Sale (phụ trách Deal C) và quản trị nhận "Xoá một khoản thu của hoá đơn HD-00002 — [#30] [THỬ-V7-KETOAN] Deal C. Lý do: …" (không số tiền). Người tự xoá không nhận.
   - **Nhật ký:** "sau" giữ lý do, "trước" giữ đủ dòng đã xoá (số 10 tr, ngày, ghi chú…).
2. **Kết cục:** **tự giải được trong hệ thống**, có dấu vết và có người được báo.
3. **Chức năng đã dùng:** 532 (xoá có lý do + báo), 461 (nhật ký đủ dòng).
4. **Hướng dẫn "?":** chưa xem.
5. **Chỗ chưa giải được:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Không có "chuyển khoản thu sang deal / hoá đơn khác"; phải xoá rồi ghi lại (mất ngày ghi gốc, khoản mới mang ngày hôm nay nếu không sửa ngày) | Thiếu chức năng (K-05) | nhỏ |
| Ghi nhầm deal không có gì cảnh báo (tên khách không hiện cạnh ô số tiền trên màn ghi thu) | Thiếu thông tin (S6 vòng 4) | nhỏ |
| Sale của Deal A (deal đúng) không được báo có khoản thu mới | Không có tin khi ghi thu | nhỏ |
| Trên dev, tài khoản kế toán vai Nhân viên không ghi được vào deal của Sale | K-01 | **chặn việc** (chung với K1) |

6. **Đề xuất:** [đề xuất] Nút "Chuyển sang hoá đơn khác" (giữ ngày, số, hình thức; lý do; báo hai Sale). **TRÌNH ANH HÙNG** (cách ghi sổ).
7. **Cách xác nhận:** PGlite, đọc mã 532.

## K4 — Kế toán quên xuất hoá đơn Deal B 10 ngày (LỖI)

### Bấm thật (kết luận)

1. **Diễn biến:**
   - Deal B #368 chưa chốt được: phiếu khảo sát bắt ảnh, Sale báo lại.
   - Kế toán không tự chốt được deal [THỬ] nào (cùng phiếu bắt ảnh), và không thấy deal của người khác.
   - Trang Công nợ, khối "Deal đã chốt chưa có hoá đơn" ghi "Deal đã chốt nào cũng đã có hoá đơn."
   - Hướng dẫn "?" mục "Xem deal đã chốt mà chưa lập hoá đơn", bước 4: "Chỉ hiện deal bạn được xem giá trị tiền".
2. **Kết cục:** **không dựng được** tình huống trên giao diện. Có chỗ để tìm (khối trên trang Công nợ). Với tài khoản kế toán, khối luôn trống, nên kế toán không bao giờ thấy deal quên hoá đơn.
3. **Chức năng đã dùng:** trang Công nợ, khối "Deal đã chốt chưa có hoá đơn" (533), hướng dẫn "?".
4. **Hướng dẫn "?":** có, 4 bước, đường dẫn "CRM → Chứng từ → Công nợ → Deal đã chốt chưa có hoá đơn". Bước 4 nói rõ giới hạn quyền.
5. **Chỗ chưa giải:**

| Chỗ | Mức |
|---|---|
| Khối trống với kế toán vì thiếu quyền: **giao diện không có cách: thiếu quyền** | **chặn việc** (chung K-01) |
| Câu trống "Deal đã chốt nào cũng đã có hoá đơn" làm người có quyền hẹp tưởng cả công ty đã xong | gây phiền |
| Không ai được nhắc deal chốt lâu chưa có hoá đơn: chưa bấm được (không chốt được deal), chỉ có ghi chú PGlite | chưa xác nhận |

6. **Đề xuất:**
   - [đề xuất] Câu trống đổi thành "Trong các deal bạn được xem tiền, deal đã chốt nào cũng đã có hoá đơn". Chỉ đổi chữ.
   - [đề xuất] Thợ nhắc deal chốt N ngày chưa có hoá đơn (giữ đề xuất PGlite ở dưới).
7. **Cách xác nhận:**
   - Người dùng tải ảnh để chốt #368.
   - Tài khoản quản trị mở Công nợ: #368 phải hiện trong khối.
   - Tài khoản kế toán mở Công nợ: khối trống, câu chữ theo đề xuất.

### Ghi chú PGlite (tham khảo, không phải kết luận)

1. **Diễn biến:**
   - KT riêng gọi `ds_deal_chua_hoa_don` (533): Deal B hiện ra (số, tên, cột "Chốt hợp đồng", ngày chốt, Sale phụ trách; không số tiền).
   - Giao diện có khối **"Deal chưa có hoá đơn"** (`DealChuaHoaDon.jsx`).
   - **KT vai Nhân viên:** danh sách trống.
   - **Không có thợ nào nhắc** deal chốt chưa có hoá đơn; 10 ngày trôi qua không ai nhận tin.
2. **Kết cục:** người có quyền chốt cả công ty **tìm được nếu tự mở danh sách**. Không ai nhắc. Tài khoản kế toán trên dev không thấy.
3. **Chức năng đã dùng:** 533 `ds_deal_chua_hoa_don`.
4. **Hướng dẫn "?":** chưa xem (khối có `data-huong-dan="deal-chua-hoa-don"`, nên có câu hướng dẫn riêng).
5. **Chỗ chưa giải được:**

| Chỗ | Vì sao | Mức |
|---|---|---|
| Không có nhắc "deal chốt N ngày chưa có hoá đơn" | Thiếu thông báo | gây phiền |
| Tài khoản kế toán vai Nhân viên thấy danh sách trống | K-01 | **chặn việc** (chung) |

6. **Đề xuất:** [đề xuất] Thợ nhắc: deal chốt quá N ngày chưa có hoá đơn → báo Sale, quá 2N → người chốt tiền / kế toán. Không số tiền. Làm ngay; ngưỡng N: TRÌNH (cùng ngưỡng nhắc nợ).
7. **Cách xác nhận:** PGlite, đọc mã 533 và `DealChuaHoaDon.jsx`.

## Tổng

Theo bấm thật (kết luận):

| Tình huống | Kết cục | Chặn việc |
|---|---|---|
| K1 | Bế tắc: kế toán không thấy #305 | C1 |
| K2 | Bế tắc: không thấy deal; ô thu tiền ở quản trị, không chuyển được | C1, C2 |
| K3 | Tự giải được; không thấy dấu vết xoá | — |
| K4 | Không dựng được (không chốt được deal); khối luôn trống với kế toán | C1 |

- **C1:** tài khoản kế toán (vai Nhân viên) không thấy deal / hoá đơn của Sale. Gốc là chưa có vai Kế toán (K-01): **TRÌNH ANH HÙNG**.
- **C2:** ô "Thu tiền phát sinh" giao cho quản trị; "Thêm ô" không có lựa chọn Kế toán.

**4 tình huống, 2 chỗ chặn việc** (C1 chặn ba tình huống).

So với ghi chú PGlite:
- "Deal đã chốt thì phiếu không có ô" **đã hết**: 541 đã áp, Sale bấm thấy ô trên #305.
- Hai lỗi chưa xác nhận trên giao diện, vì kế toán không tới được chỗ đó:
  - "sửa hoá đơn đã đảo, trừ hai lần" (K2);
  - "Sale hạ số tiền đợt tới hạn không lý do" (K1).
- PM vẫn gom hai lỗi này như ghi chú PGlite.

## Phụ: Sale giao việc phát sinh S3 cho kế toán (bấm thật 07/12)

- Sale tạo phân công phát sinh "[THỬ-V7-SALE] S3 Báo giá thiếu hạng mục tay nắm + ray giảm chấn" trên #368: người thực hiện = Thử Kế Toán, hạn 10/12.
  Sale báo: phải "Thêm vào dự án" trước, và để trống bộ phận mới thêm được kế toán.
- **Chuông:** có tin "Bạn được thêm cùng làm việc: …". Bấm tin thì mở thẳng thẻ #368, việc có nhãn "Phát sinh", "Bạn cùng làm".
- **Giao việc → Của tôi:** có, cột "Tuần này", Chờ, hạn 10/12.
  Lần đầu trang báo "Máy chủ đang bận, chưa tải xong"; bấm "Tải lại" thì hiện (gây phiền, máy chủ chậm).
  Đầu trang ghi "9 việc · 4 thẻ" nhưng ô "Việc chưa xong" ghi 11 (nhỏ).
- **Ghi chú cho C1:** được thêm làm thành viên thì kế toán mở được deal của Sale. Đây là cách tạm để kế toán tới một deal cụ thể, nhưng phải thêm tay từng deal; không thay được vai Kế toán.

## Dữ liệu thử đã tạo

Trên dev (bấm giao diện, tài khoản Thử Kế Toán, 07/12):
- Thẻ **#369** "[THỬ-V7-KETOAN] Deal C — ghi nhầm", SĐT 0900000771, 20 tr.
  - Dòng hàng "Tủ bếp thử K3", BG-00030, DH-00030, **HD-00045** 20 tr.
  - Khoản thu 5 tr ghi chú "[THỬ-V7-KETOAN] K3 ghi lại đúng deal".
- HD-00038 (#336, vòng 6): khoản 5 tr "[THỬ-V7-KETOAN] K3 khách #369 chuyển khoản", **đã xoá có lý do**. Nhật ký còn giữ.

Dữ liệu PGlite nằm trong giao dịch đã ROLLBACK.
Dữ liệu cũ của vòng 6 trên dev chưa dọn: lead #336 `[THỬ-V6-KT]`, HD-00038 / 00039 / 00040 (`../vong-6/ke-toan.md` mục 6.3).
