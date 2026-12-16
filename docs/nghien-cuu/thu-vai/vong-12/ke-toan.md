# Vòng 12 — Kế toán (Thử Kế Toán, `ketoan.localhost:5174`)

Lượt 1, 11/12/2026, giờ theo máy. Chỉ bấm giao diện (Claude in Chrome "Browser 1", tab riêng).

## Tóm tắt

| # | Tình huống | Ai bấm | Mức | Nặng nhất còn lại |
|---|---|---|---|---|
| K1 | Ghi thu bấm đúp; hai lần thu thật cùng số | Sale | **Đã khỏi** | nhỏ |
| K2 | Thu 0 / âm / chữ; thu vượt | Sale | **Khỏi một phần** | gây phiền (vượt bị chặn hẳn, khách trả thừa không ghi được) |
| K3 | Sửa dòng hàng đơn / hoá đơn đã thu | Sale | **Khỏi một phần** | gây phiền (sửa tăng không hỏi lý do; lý do sửa giảm không hiện ở đâu) |
| K4 | So "Đã thu" giữa các trang | Kế toán | **Khỏi một phần** | gây phiền (ô tổng hoá đơn Công nợ và Phải thu lệch 10 tr) |
| K5 | Thu đủ / cột Hoá đơn thì tắt quá hạn | Sale dựng + thu, Kế toán kiểm | **Đã khỏi** | nhỏ |
| K6 | Đổi người phụ trách cột / việc thu tiền | Kế toán xem, quản trị thử | **Còn lỗi** (lỗi khác cùng chỗ) | gây phiền (không có chỗ gán người cho cột Hoá đơn) |
| K7 | NCC công ty khác lẫn vào đơn mua | Kế toán | **Đã khỏi** | nhỏ |

7 tình huống · Đã khỏi 3 · Khỏi một phần 3 · Còn lỗi 1 · Không thử được 0 · **chặn việc 0**.
Không gặp lỗi kiểu "không tìm thấy hàm …" (bản chưa áp 565–572).

## Khởi động

- ~22:03 mở `ketoan.localhost:5174`: đã đăng nhập sẵn, thanh bên có CRM, Thu mua – Kho, Kế toán (quyền tạm P0 đã cấp).
- Kế toán chỉ thuộc một công ty: ô chọn công ty trên cùng chỉ có "Công ty Nhôm Kính Phúc Đạt".
- Dự án chung: `[THỬ-V12] Bếp + tủ áo — anh Thử Mười Hai` (#451). ~22:05 còn là Lead, ~22:07 đã sang Deal mới.
- ~22:09 bình luận trên #451, @Thử Sale @Nguyễn Quản Trị: nhờ Sale bấm K1, K2 khi có hoá đơn; nhờ quản trị tạo một NCC ở công ty khác cho K7. Đánh thức Sale và PM bằng SendMessage.
- Ghi nhận phụ (của Sale, S2a): ô tìm trên cùng gõ `0900000120` báo "Không thấy lead / deal nào khớp" sau khi thẻ sang Deal (tiêu đề bỏ đuôi SĐT); gõ `THỬ-V12` thì ra. Lúc còn Lead (tiêu đề có SĐT) thì tìm được.

## K1 — Ghi thu bấm đúp; khách trả hai lần cùng số tiền (L1)

**Ai bấm:** Thử Sale (Kế toán không có nút ghi thu, vẫn như vòng 9–11). Kế toán kiểm số ở trang mình.

**Diễn biến.**
- 22:09 Kế toán bình luận trên #451 nhờ Sale. HD-00058 lúc đó: 100.000.000 đ, Đã thu 0, "Chưa thu".
- Sale (bình luận 22:19): ghi 25.000.000 đợt Đặt cọc, **bấm đúp** nút "Ghi khoản thu" → ra **một** khoản. Ghi thêm 25.000.000 đợt Đặt cọc (khách trả lần hai thật) → trình duyệt hỏi "Deal đã có khoản thu 25.000.000 đ ngày 11/12/2026 (Chuyển khoản) ở HD-00058. Vẫn ghi thêm khoản này?" → OK → ra khoản thứ hai.
- Kế toán mở khối "Báo giá · Hoá đơn" trên thẻ → "Mở": HD-00058 "Thu một phần"; Đợt thanh toán: Đặt cọc 50.000.000 / 50.000.000, Sau nghiệm thu 0 / 50.000.000; Công nợ: Đã thu 50.000.000, Còn nợ 50.000.000; hai dòng "11/12/2026 · 25.000.000 đ · HD-00058 · Đặt cọc".

**Mức kết cục: Đã khỏi.** Bấm đúp ra một khoản; hai lần thu thật ra hai khoản, có hỏi lại khi trùng số tiền cùng ngày.

- So với QLCV1: lỗi ghi trùng khi bấm đúp (`4949f8285`) **không lặp lại**; đúng quyết định N-23 (cho ghi khoản thứ hai, chỉ cảnh báo).
- Chỗ còn lỗi:
  - **Nhỏ:** câu hỏi trùng dùng hộp `confirm` của trình duyệt (không phải hộp của phần mềm), không nói rõ cách huỷ khoản nếu bấm nhầm OK.
  - **Nhỏ:** trang xem hoá đơn HD-00058 (của Kế toán) chỉ có tổng "Đã thu 50.000.000 đ", không liệt kê từng khoản; muốn thấy hai dòng 25 tr phải vào thẻ → "Mở" khối Báo giá · Hoá đơn.
- Đề xuất: hộp hỏi trùng làm bằng hộp của phần mềm, kèm dòng "Bấm nhầm thì dùng Đảo khoản thu". Phương án giữ như cũ: giữ `confirm`, chỉ thêm câu đó.
- Trao đổi: bình luận 22:09 (@Thử Sale @Nguyễn Quản Trị) → Sale trả lời 22:19 @Thử Kế Toán. Tin tới Kế toán bằng **chuông** (thấy lúc ~22:25, tin ghi 22:19). Bấm tin chuông mở đúng thẻ #451 nhưng ở tab Công việc, phải tự bấm sang Bình luận (nhỏ).

## K2 — Ghi thu 0 đ, số âm, chữ; ghi vượt số còn phải thu (L1)

**Ai bấm:** Thử Sale (bình luận 22:19 và 22:32). Kế toán kiểm số.

**Diễn biến.**
- Trên HD-00058, trước K1: gõ **0** → báo "Số tiền thu phải lớn hơn 0", không ghi. Gõ **-5000000** → cùng câu, không ghi. Gõ **abc** → ô số không nhận chữ, báo "Nhập số tiền thu", không ghi.
- 22:24 Kế toán nhờ ghi vượt. Sale: ghi **60.000.000** đợt Sau nghiệm thu khi còn phải thu 50.000.000 → **bị chặn**, báo "Không thu quá số còn nợ 50.000.000 đ", không ghi (không cần Đảo).
- Kế toán kiểm sau đó: HD-00058 vẫn Đã thu 50.000.000, Còn phải thu 50.000.000; khối Công nợ trên thẻ vẫn 2 khoản.

**Mức kết cục: Khỏi một phần.**

- So với QLCV1: số 0 / âm / chữ lọt vào (`3655f6db`, `42ced0386`) **không lặp lại**. Ghi vượt: QLCV1 cần "cảnh báo, có ghi vết" (`aecf7fb1`); QLCV-2 **chặn hẳn**.
- Chỗ còn lỗi:
  - **Gây phiền:** khách chuyển khoản thừa thật (vd. trả 60 tr cho đợt 50 tr) thì không ghi được đúng số tiền đã nhận; phải ghi 50 tr và theo dõi 10 tr thừa ngoài phần mềm. Dữ liệu cũ đã có deal trả dư (#278 `[THỬ-KETOAN]`, trang Phải thu ghi "-10.000.000 đ (trả dư)" và dòng nhắc "cần hoàn tiền hoặc trừ vào hoá đơn sau"), tức là phần mềm có chỗ hiển thị trả dư nhưng giờ không còn đường ghi.
- Đề xuất: khi vượt, hỏi lại "Khách trả dư 10.000.000 đ — ghi phần dư thành tiền trả trước / chờ hoàn?" bắt lý do, ghi vết người + giờ; Kế toán thấy ở Phải thu như #278. Phương án giữ như cũ: giữ chặn, nhưng câu báo nói thêm "Khách trả thừa thì ghi đủ số còn nợ, phần dư ghi chú ở …".

## K3 — Sửa dòng hàng của đơn / hoá đơn; sửa hoá đơn đã có khoản thu (L1)

**Ai bấm:** Thử Sale (bình luận 22:32). Kế toán xem: khối "Báo giá · Hoá đơn" → "Mở" trên thẻ hiện bảng dòng hàng **chỉ xem** (bấm ô SL không sửa được); trang HD-00058 của Kế toán chỉ có nút "In / Lưu PDF". Kế toán không có nút sửa hoá đơn.

**Diễn biến (Sale bấm).**
- HD-00058 (đã thu 50 tr) → "Sửa hoá đơn": hộp mở thẳng, **không khoá, không hỏi lý do** khi sửa **tăng**: SL tủ áo 1 → 2 → tổng **tự tính** 140.000.000, đã thu 50, còn 90. Lưu lần đầu báo "Máy chủ đang bận", không lưu; lần hai lưu được sau ~45 giây.
- Đổi lại 2 → 1 (sửa **giảm**): hộp "Lý do sửa giảm hoá đơn đã thu tiền" **bắt buộc ≥ 10 ký tự** → về 100.000.000.
- Đơn DH-00037 → "Sửa đơn": báo "Đơn đã lập hoá đơn — chỉ sửa ngày, hạn, điều khoản, ghi chú. Sửa dòng hàng ở hoá đơn" (dòng hàng khoá).
- Bảng dòng hàng trên thẻ vẫn sửa được (bản nháp cho báo giá sau; BG-00037 không đổi) — Sale không lưu.

Kế toán kiểm sau đó (~22:35): HD-00058 100.000.000, Đã thu 50.000.000, Còn phải thu 50.000.000 — đúng như trước khi sửa. **Lịch sử thẻ (10 dòng) không có dòng nào về hai lần sửa hoá đơn** (cũng không có dòng về hai khoản thu K1); trang HD-00058 không hiện lý do sửa giảm, người sửa, giờ sửa.

**Mức kết cục: Khỏi một phần.** Tổng tự tính lại từ dòng; đơn đã lập hoá đơn khoá dòng hàng; sửa giảm hoá đơn đã thu bắt lý do. Nhưng sửa **tăng** hoá đơn đã thu không hỏi gì, và Kế toán không thấy dấu vết sửa ở đâu.

- So với QLCV1: tổng không tự tính (`c7bd1064`) **không lặp lại**; hoá đơn đã thu sửa không kiểm soát (`2a14e0cc5`) **khỏi một phần**.
- Chỗ còn lỗi:
  - **Gây phiền:** sửa tăng hoá đơn đã có khoản thu (100 → 140 tr) không hỏi lý do, không báo Kế toán. Tăng nợ khách 40 tr là thay đổi tiền, Kế toán cần biết.
  - **Gây phiền:** lý do sửa giảm (bắt buộc) không hiện ở đâu Kế toán đọc được: Lịch sử thẻ, trang hoá đơn đều không có. Bắt nhập lý do mà không ai đọc được thì dấu vết mất tác dụng.
  - **Nhỏ:** lưu lần đầu báo "Máy chủ đang bận" (có thể do 5 vai cùng dùng máy dev).
- Đề xuất: (1) sửa hoá đơn đã thu — cả tăng lẫn giảm — đều bắt lý do; (2) ghi dòng vào Lịch sử thẻ "Sửa HD-00058: 100 tr → 140 tr, lý do …" và hiện mục "Lịch sử sửa" ở trang hoá đơn; (3) @ Kế toán khi hoá đơn đã thu bị sửa. Phương án giữ như cũ: giữ hộp sửa như hiện tại, chỉ thêm dòng Lịch sử.

## K4 — So "Đã thu" ở các trang (L1)

Sau K1 (đã thu 50.000.000), Kế toán xem lần lượt ~22:24–22:27:

| Chỗ xem | Số thấy | Khớp tổng hai khoản (50 tr)? |
|---|---|---|
| Thẻ #451 → khối Báo giá · Hoá đơn → Mở | Đã thu 50.000.000, Còn nợ 50.000.000, 2 dòng 25 tr | Có |
| Trang hoá đơn HD-00058 | Đã thu 50.000.000 đ, Còn phải thu 50.000.000 đ | Có |
| CRM › Công nợ (tìm `THỬ-V12`) | Tổng 100.000.000, Còn phải thu 50.000.000 (không có cột Đã thu) | Có (suy ra) |
| Kế toán › Phải thu (tìm `THỬ-V12`) | Tổng HĐ 100.000.000, Đã thu 50.000.000, Còn nợ 50.000.000 | Có |
| Kế toán › Lãi gộp dự án | Doanh thu trước thuế 100.000.000; **không có cột Đã thu** | Không so được |

**Mức kết cục: Khỏi một phần.** Bốn chỗ có số đều cùng 50 tr; Lãi gộp không hiện đã thu nên không so được.

- So với QLCV1: lỗi "Đã thu" mỗi trang một số (`3655f6db`) **không lặp lại** ở mức một deal.
- Chỗ còn lỗi:
  - **Gây phiền:** tổng toàn công ty lệch giữa hai trang: CRM › Công nợ "Tổng tiền hoá đơn **1.563.054.400 đ**", Kế toán › Phải thu "Tổng hoá đơn **1.553.054.400 đ**" (lệch 10.000.000), dù "Còn nợ" hai trang cùng 1.057.304.400 đ. Chưa rõ lệch ở deal nào (đoán: deal trả dư #278 hoặc hoá đơn đã thu đủ). Kế toán nhìn hai ô "tổng hoá đơn" khác nhau sẽ không tin số.
  - **Nhỏ:** cùng một nợ, Công nợ ghi "Hạn TT sớm nhất 18/12/2026" còn Phải thu xếp 50 tr vào cột "**Chưa có hạn**" (đợt Sau nghiệm thu không có ngày). Hai trang chia tuổi nợ theo hai mốc khác nhau.
  - **Nhỏ:** Công nợ không có cột "Đã thu"; Lãi gộp không có cột "Đã thu".
- Đề xuất: (1) hai ô tổng dùng cùng một cách tính, hoặc ghi rõ "chỉ hoá đơn còn nợ" / "mọi hoá đơn"; (2) thêm cột Đã thu ở Công nợ và Lãi gộp. Phương án giữ như cũ: giữ cột, chỉ đổi nhãn ô tổng cho rõ phạm vi.

## K7 — Mua hàng: chọn nhà cung cấp khi lập đơn mua (L1)

**Diễn biến.**
- Kế toán chỉ thuộc Công ty Nhôm Kính Phúc Đạt (ô công ty trên cùng chỉ có một công ty).
- 22:09 nhờ quản trị tạo một NCC ở công ty khác. PM trả lời 22:17: đã tạo `[THỬ-V12-K] NCC công ty khác` ở **Công ty Metalla** (HST không có "Tủ Bếp Phúc Đạt").
- ~22:27 Thu mua – Kho › Mua hàng › Đơn mua › "Đơn mua mới" → ô "Nhà cung cấp" có đúng 3 lựa chọn: `[THỬ-V11-K] NCC Gỗ A`, `[THỬ-V11-K] NCC Gỗ B`, `[THỬ-V9] NCC Phụ kiện Thử` (cả ba của Phúc Đạt). **Không có NCC Metalla.**
- Tab "Nhà cung cấp": cùng 3 dòng. Đóng hộp, không lưu đơn nào.

**Mức kết cục: Đã khỏi.**

- So với QLCV1: lỗi lẫn NCC công ty khác (`5c2e26373`) **không lặp lại** (thử với người dùng một công ty; người thuộc nhiều công ty chưa thử).
- Chỗ còn lỗi: **nhỏ** — hộp "Đơn mua mới" không đóng bằng phím Esc (phải bấm "Đóng").
- Trao đổi: bình luận 22:09 @Nguyễn Quản Trị → PM trả lời 22:17 (bình luận, không @Thử Kế Toán nên không có chuông; thấy khi mở thẻ).

## K5 — Deal thu đủ / sang cột chốt công nợ thì tắt quá hạn (L1)

**Dữ liệu:** deal chung #451 không có hạn nào quá, nên 22:38 Kế toán nhờ dựng thẻ riêng; PM giao Sale (22:39). Sale dựng **#453 `[THỬ-V12-K] K5 thu đủ — chị Thử K`** (SĐT 0900000129, 10 tr; BG-00039 / DH-00039 / **HD-00060** 10.000.000 một đợt; hạn thẻ và hạn đợt **09/12/2026** — ô ngày cho lùi về quá khứ), kéo tới cột **Hoá đơn** (pipeline Khách hàng), thêm Thử Kế Toán vai Tham gia (chuông 23:01).

**Trước khi thu (Kế toán xem ~22:55–23:03):**
- Lúc #453 còn ở Deal mới: CRM › Hoạt động, cột "Quá hạn" **13**, có #453 (nhãn đỏ 09/12); thẻ ghi đỏ "Hạn thẻ: 09/12/2026 · quá 2 ngày".
- Sau khi Sale kéo tới cột Hoá đơn (chưa thu): đầu thẻ "Hạn thẻ: 09/12/2026" **màu xám**, không còn chữ "quá"; tab Công việc "Không có việc quá hạn"; dải vàng "Thẻ đã kết thúc, còn 6 việc chưa xong" + nút "Đóng việc còn mở".
- Kế toán › Việc cần làm › "Đợt thanh toán quá hạn" **10** dòng, có #453 (hạn 09/12, quá 2 ngày, 10.000.000). Phải thu: #453 10.000.000 ở cột **1–30 ngày**; ô "Đã quá hạn" (lọc THỬ-V12) 10 tr.
- "Lắp xong chưa thu đủ": **0** (#453 đã qua cột Vận chuyển/lắp đặt nhưng không vào danh sách này).

**Thu đủ:** Sale ghi 10.000.000 vào HD-00060 lúc ~23:09 (bình luận 23:10 @Thử Kế Toán, chuông tới).

**Sau khi thu (Kế toán xem ~23:11–23:13):**
- "Đợt thanh toán quá hạn" còn **9**, **không còn #453**.
- Phải thu (lọc THỬ-V12): #453 **biến mất**; "Đã quá hạn" 0.
- CRM › Hoạt động: cột "Quá hạn" **12**, không còn #453.
- Thẻ #453: hạn thẻ xám, "Không có việc quá hạn"; thẻ vẫn ở cột Hoá đơn (Sale không kéo, theo lời nhờ).

**Mức kết cục: Đã khỏi.** Thu đủ thì ra khỏi mọi danh sách quá hạn / phải thu; thẻ ở cột Hoá đơn không còn báo quá hạn.

- So với QLCV1: lỗi "thu đủ / đã chốt công nợ mà vẫn báo quá hạn" (phiên 23eed084, 842dacbf) **không lặp lại**.
- Ghi chú (không tính lỗi):
  - Quá hạn **trên thẻ** tắt ngay khi thẻ vào cột Hoá đơn, trước khi thu đồng nào; nợ quá hạn lúc đó chỉ còn thấy ở trang Kế toán. Đúng ý "sang cột chốt công nợ thì tắt quá hạn thẻ", nhưng Sale nhìn thẻ sẽ không thấy khách đang nợ quá hạn.
  - **Nhỏ:** "Lắp xong chưa thu đủ" không có #453 dù thẻ đã qua cột Vận chuyển/lắp đặt và còn nợ 10 tr. Sale cho biết (bình luận 23:03 trên #451) #453 được bấm thẳng từ Sản xuất sang Hoá đơn, **không qua bàn giao SX / Lắp đặt**, nên nhiều khả năng danh sách này đọc theo thẻ Lắp đặt thật — không tính là lỗi. Muốn thử đúng phải đi hết đường bàn giao Lắp đặt.
  - **Nhỏ:** thu đủ rồi thẻ vẫn nằm cột Hoá đơn, không gợi ý chuyển Hoàn thành.
- Trao đổi: bình luận 22:38 (#451, @Nguyễn Quản Trị) → PM 22:39 giao Sale → Sale 23:03 (#451, @Thử Kế Toán, chuông tới) → Kế toán 23:03 (#453, @Thử Sale) → Sale 23:10 (#453, @Thử Kế Toán, chuông tới). Bấm chuông đều mở đúng thẻ.

## K6 — Đổi người phụ trách cột / việc Công nợ, Thu tiền (L1)

**Diễn biến.**
- Pipeline Khách hàng của Phúc Đạt: Sản xuất → Vận chuyển/lắp đặt → **Hoá đơn** → Hoàn thành. Cột "Hoá đơn" là cột thu tiền / công nợ.
- ~22:12 Kế toán mở CRM › Cài đặt CRM (nhãn "Chỉ xem"):
  - Tab "Người mặc định": "Người mặc định theo giai đoạn — Áp dụng cho Công ty Nhôm Kính Phúc Đạt", nhưng danh sách là **9 giai đoạn mẫu** (Tiếp nhận, Tư vấn – khảo sát, Chuyển Deal, Lead không phù hợp, Thiết kế – báo giá, Chốt hợp đồng, Thua / huỷ, Khách mới, Chăm sóc sau bán), tất cả "Không có". **Không có cột Hoá đơn / Vận chuyển-lắp đặt / Sản xuất** của pipeline Phúc Đạt.
  - Tab Pipeline & nhiệm vụ › Bộ nhiệm vụ, chọn Phúc Đạt: bộ "Phúc Đạt — Deal" có mẫu việc cho Sản xuất (Đặt kính ốp, Đặt Đá…); **Hoá đơn: "Chưa có mẫu việc"**; mẫu việc chỉ ghi vai "Người phụ trách".
- 22:24 nhờ quản trị thử. PM trả lời 22:30: "không có chỗ"; quản trị cũng chỉ thấy 9 giai đoạn mẫu, không có cột Hoá đơn; mẫu việc chỉ chọn vai, không chọn đích danh người. PM thêm: lần tải chậm, tiêu đề Bộ nhiệm vụ hiện mã thô "Giai đoạn mã bao_gia (pipeline khu vực)".

**Mức kết cục: Còn lỗi (lỗi khác cùng chỗ) — gây phiền.** Hành vi chính (việc đang làm đổi sang người mới, việc đã xong giữ nguyên) **không thử được** vì không đặt được người cho cột Hoá đơn ở đâu cả.

- So với QLCV1: lỗi cũ (đổi người cột Công nợ mà việc đang mở không đổi, phiên 8da35c99) không tái tạo được; thay vào đó QLCV-2 chưa có chỗ gán người cho cột thu tiền của pipeline thật.
- Chỗ còn lỗi:
  - **Gây phiền:** tab "Người mặc định" hiện giai đoạn mẫu, không theo pipeline đang dùng của công ty; cột Hoá đơn (thu tiền) không có người mặc định → thẻ vào cột Hoá đơn không tự giao Kế toán.
  - **Nhỏ:** cột Hoá đơn không có mẫu việc (vd. "Thu đợt cuối", "Đối chiếu công nợ"), nên Kế toán không có việc trên thẻ để nhận.
- Đề xuất: tab "Người mặc định" đọc giai đoạn từ pipeline của công ty / khu vực đang chọn (giống tab Bộ nhiệm vụ); khi đổi người của một cột, hỏi "Đổi luôn người ở các việc đang mở?" và giữ việc đã xong. Phương án giữ như cũ: giữ 9 giai đoạn mẫu nhưng ghi rõ "chỉ áp dụng cho pipeline mặc định".
- Trao đổi: bình luận 22:24 @Nguyễn Quản Trị → PM trả lời 22:30 (không @, thấy khi mở thẻ).

## Ghi nhận chung (ngoài K1–K7)

- **Gây phiền:** từ ~22:20, CRM › Kanban và CRM › Hoạt động của Kế toán nhiều lần báo đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." (bấm "Tải lại" vẫn vậy), trong khi góc trên cùng ghi "Máy chủ hoạt động · 8–16 ms". Hai tín hiệu ngược nhau. Có thể do 5 vai cùng dùng máy dev; mở thẻ bằng đường dẫn vẫn được.
- **Nhỏ:** tải trang đầy đủ (màn "Đang mở QLCV2…") 10–20 giây; lúc đang tải, thanh bên hiện thiếu phân hệ (chỉ Nhân sự, Thu mua – Kho, Kế toán, Hệ thống — mất CRM) vài giây rồi mới đủ. Người dùng dễ tưởng mất quyền.
- **Nhỏ:** ô tìm trên cùng của CRM tìm theo SĐT `0900000120` không ra deal #451 sau khi thẻ sang Deal (lúc còn Lead thì ra, vì tiêu đề lead có SĐT). Chuyển cho Sale (S2a).
