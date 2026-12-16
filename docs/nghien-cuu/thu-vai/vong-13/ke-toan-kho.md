# Vòng 13 — Kế toán – Kho (Thử Kế Toán, `ketoan.localhost:5174`)

12/12/2026, giờ theo máy. Chỉ bấm giao diện (Claude in Chrome "Browser 1", tab riêng).
Lượt 1 vai Kế toán (quyền tạm P0) · lượt 2 vai Mua hàng, rồi Thủ kho.

## Khởi động

- Mở `ketoan.localhost:5174`: đã đăng nhập sẵn (Thử Kế Toán, chức danh "Nhân viên"). Ô công ty chỉ có "Công ty Nhôm Kính Phúc Đạt".
- Trang chủ: thẻ "Kho & Chuỗi cung ứng" ghi **Sắp có**, bấm không được.
- **Số trước** (trước khi PM báo đã cấp quyền tạm, trước 4 đơn V13):
  - Kế toán → Việc cần làm: 1 đợt quá hạn (#336 `[THỬ-V6-KT]`, 20.000.000 đ, quá 17 ngày); Lắp xong chưa thu đủ 0; Deal chốt chưa có hoá đơn 0.
  - Phải thu: Còn nợ 37 tr · Đã quá hạn 20 tr · Trên 90 ngày 0 · Deal còn nợ 2. Ba dòng: #336, #369, #278 (trả dư -10 tr). Cả ba đều do **Thử Kế Toán phụ trách**; không thấy deal V12 (#451) hay deal của Sale → đang ở phạm vi "của tôi", quyền tạm chưa có hiệu lực.
  - Lãi gộp dự án: cùng 3 deal, cột Đặt xưởng / Mua hàng / Phí VC – LĐ / Phát sinh đều "—", Trạng thái "Tạm tính · Thiếu 4 nguồn".
  - CRM → Chứng từ → **Công nợ** (cùng lúc, cùng tài khoản): Tổng hoá đơn 1.575.928.000 đ · Còn nợ 1.070.178.000 đ · Quá hạn 778.750.000 đ · 37 hoá đơn còn nợ · 31 deal / 48 hoá đơn; "Deal đã chốt chưa có hoá đơn (19)". Thấy cả deal của Thử Sale (vd. #451 V12 còn 50.000.000 đ).
  - → **Hai trang tiền cùng tài khoản, hai phạm vi**: Công nợ thấy cả công ty (31 deal, 19 deal chưa có hoá đơn); Kế toán → Phải thu / Việc cần làm chỉ thấy 3 deal mình phụ trách (0 deal chưa có hoá đơn). Ghi để so lại sau khi PM cấp quyền tạm.
- PM báo đã cấp quyền tạm (P0). Tải lại trang Kế toán (mất ~7 giây mới hiện số, lần đầu trang trống chỉ có tiêu đề):
  - Việc cần làm: **9** đợt quá hạn (cộng 196.300.000 đ), Lắp xong chưa thu đủ 0, Deal đã chốt chưa có hoá đơn **19** (giờ khớp Công nợ).
  - Phải thu: Còn nợ 1,1 tỷ (1.070.178.000 đ, **khớp** Công nợ) · Đã quá hạn **196,3 tr** · 28 deal còn nợ · Tổng hoá đơn 1.565.928.000 đ · Đã thu 495.750.000 đ.
  - So với Công nợ: Tổng hoá đơn lệch 10.000.000 đ (1.575.928.000 vs 1.565.928.000 — như vòng 12, đoán do #278 trả dư); **Quá hạn lệch lớn: Công nợ 778.750.000 đ, Phải thu 196.300.000 đ** (xem K2).

## Ghi số giữa chừng (lượt 1, ~22:20)

| Đơn | Thẻ | Hoá đơn | Tổng (gồm VAT) | Đã thu | Còn nợ | Phải thu chia tuổi | Lãi gộp: DT trước thuế |
|---|---|---|---|---|---|---|---|
| N1 Tủ bếp | #473 | HD-00061 | 27.993.600 | 13.996.800 (50%) | 13.996.800 | toàn bộ "Chưa có hạn" | 25.920.000 |
| N2 Cửa nhôm | #474 | HD-00062 | 23.770.800 | 7.131.240 (30%) | 16.639.560 | 14.262.480 chưa tới hạn + 2.377.080 chưa có hạn | 22.010.000 |
| N3 Tủ áo | #475 | (chưa mở) | 25.000.000 | 12.500.000 (50%) | 12.500.000 | 12.500.000 chưa tới hạn | 25.000.000 |

- Tự cộng lại: N1 3,2×2,6 tr + 2,4×4 tr + 3,2×2,5 tr = 25,92 tr; VAT 8% = 2.073.600 đ; bản lề "Tặng" không tính tiền — **đúng**. N2 1,98 m²×3,5 tr + 1,68 m²×2×3 tr + 2 m²×2 tr + 2 bộ khoá×0,5 tr = 22,01 tr; VAT 1.760.800 đ — **đúng**. Các đợt 30/60/10 của N2 chia đúng tới đồng.
- Phải thu (Kế toán) và Công nợ (CRM) lọc "V13": cùng 76.764.400 đ tổng, 43.136.360 đ còn nợ — **khớp**. Giá trị trên thẻ #473 = 27.993.600 đ, khớp hoá đơn.
- Lặt vặt: dòng 1 hoá đơn N1 ĐVT "m", ba dòng kia "md"; tên hàng dòng 1 còn đuôi mã `ZZTEST-CT01` "(thử chứng từ)" (hàng mẫu cũ). Công nợ bấm "Quay lại" từ hoá đơn thì **mất chữ đang tìm** (nhỏ).

## K1 — Phải thu, đã thu của 4 đơn (N1–N4 · lượt 1 · Kế toán)

**Diễn biến.**
- 22:10–22:35 chờ Sale dựng. Mỗi lần: Kế toán → Phải thu → ô "Tìm khách, deal" gõ `V13`; CRM → Chứng từ → Công nợ → ô "Tìm chứng từ" gõ `V13`; mở hoá đơn để tự cộng.
- 22:35 đủ 4 đơn:

| Đơn | Thẻ | HĐ | Tổng | Đã thu | Còn nợ | Đợt (theo khối Báo giá · Hoá đơn trên thẻ) |
|---|---|---|---|---|---|---|
| N1 | #473 | HD-00061 | 27.993.600 | 13.996.800 | 13.996.800 | cọc 50% · nghiệm thu 50% (không hạn) |
| N2 | #474 | HD-00062 | 23.770.800 | 7.131.240 | 16.639.560 | 30 / 60 / 10 |
| N3 | #475 | HD-00063 | 25.000.000 | 12.500.000 | 12.500.000 | 50 / 50 (không VAT) |
| N4 | #476 | HD-00064 | 35.640.000 | 14.256.000 | 21.384.000 | cọc 40% hạn 14/12 · giao 60% hạn 22/12 |
| **Cộng** | | | **112.404.400** | 47.884.040 | **64.520.360** | |

- Công nợ lọc V13: Tổng hoá đơn 112.404.400 đ · Còn nợ 64.520.360 đ · 4 hoá đơn. Phải thu lọc V13 (trước N4): 76.764.400 / 43.136.360, cộng N4 ra đúng số trên.
- Tự cộng lại từng hoá đơn: N1, N2 như mục giữa chừng; N4 12 md × 1,5 tr + 1 bộ × 15 tr = 33 tr, VAT 8% 2.640.000, cọc 40% 14.256.000 — **đúng**.
- Giá trị trên thẻ (#473 27.993.600, #476 35.640.000) khớp hoá đơn.

**Mức kết cục: Đạt.** Ba nơi (thẻ, Công nợ, Kế toán → Phải thu) cùng số cho 4 đơn.

- Chức năng: Kế toán (Phải thu, Lãi gộp), CRM Chứng từ (Công nợ, xem hoá đơn), khối Báo giá · Hoá đơn trên thẻ.
- "?": "Hướng dẫn trang này" của Kế toán nói rõ "Chỉ xem, không ghi tiền ở đây", tuổi nợ tính theo đợt — **giúp**.
- Chỗ chưa giải được:
  - **Gây phiền:** trước khi PM cấp quyền tạm, cùng một tài khoản: Công nợ thấy cả công ty (31 deal) còn Kế toán → Phải thu chỉ thấy 3 deal mình phụ trách. Hai trang tiền dùng hai cách lọc phạm vi.
  - **Nhỏ:** Tổng hoá đơn toàn công ty lệch 10.000.000 đ giữa Công nợ (1.575.928.000) và Phải thu (1.565.928.000), như vòng 12.
  - **Nhỏ:** trang Kế toán tải lần đầu ~7–12 giây, phần "Đợt quá hạn" hiện sau cùng; ô tìm trên cùng ở trang Kế toán là "Tìm nhân viên", gõ `V13` + Enter nhảy sang Nhân sự.
  - **Nhỏ:** ô "Hoá đơn còn nợ" ở Công nợ lần tải đầu ra 26 rồi tải lại ra 37 (cùng tổng tiền).
- Đề xuất: Công nợ và Phải thu dùng chung một phạm vi (theo quyền "xem tiền"). Phương án giữ như cũ: ghi dưới tiêu đề mỗi trang "Đang xem: deal của tôi / cả công ty".
- Trao đổi: không cần.

## K2 — Đợt quá hạn, nhắc nợ (dữ liệu cũ + 4 đơn V13 · lượt 1 · Kế toán)

**Diễn biến.**
- Kế toán → Việc cần làm: 9 đợt quá hạn, cộng 196.300.000 đ; Phải thu ô "Đã quá hạn" 196,3 tr — **khớp nhau**.
- CRM → Công nợ: ô "Quá hạn" **778.750.000 đ**. So từng dòng: #292 Công nợ ghi "Quá hạn 02/12/2026 · 80.000.000 đ quá hạn"; mở dòng ra thì hoá đơn HD-00015 hạn 04/12/2026; còn Phải thu chia #292 thành 24.000.000 đ (1–30 ngày) + 56.000.000 đ "Chưa có hạn"; Việc cần làm ghi #292 quá hạn 24.000.000 đ.
  - → Công nợ lấy **hạn của cả hoá đơn** nên đếm luôn đợt chưa có hạn là quá hạn; Kế toán lấy **hạn từng đợt** nên không đếm.
- 4 đơn V13 (lập hôm nay, chưa quá hạn): Công nợ cột "Hạn TT sớm nhất" cả 4 đều **19/12/2026** (hạn mặc định của hoá đơn), trong khi:
  - N1 đợt còn lại (nghiệm thu) **không có hạn** — Phải thu xếp 13.996.800 đ vào "Chưa có hạn" (đúng);
  - N4 đợt giao hàng hạn **22/12/2026**.
  - → Từ 20/12 Công nợ sẽ báo N1 quá hạn 13.996.800 đ và N4 quá hạn 21.384.000 đ, Kế toán thì không (N4 tới 23/12 mới quá).
- Nhắc nợ: trang Kế toán không có nút nhắc nợ / giao việc thu ở dòng quá hạn; chỉ có link tên deal mở thẻ.

**Mức kết cục: Đạt một phần.** Trang Kế toán đếm đúng (đợt không hạn không bị đếm quá hạn); trang Công nợ đếm sai và hai trang lệch 582 tr.

- Chức năng: Kế toán → Việc cần làm / Phải thu; CRM → Công nợ (mở rộng dòng).
- "?": hướng dẫn Kế toán ghi "Nợ không thuộc đợt có hạn nằm ở cột Chưa có hạn" — giúp hiểu Kế toán, nhưng không nói vì sao Công nợ khác.
- Chỗ chưa giải được:
  - **Gây phiền (gần chặn):** ô "Quá hạn" và cột "Hạn TT sớm nhất" ở Công nợ dùng hạn hoá đơn, không theo đợt → Sale / quản lý nhìn Công nợ sẽ đòi tiền đợt chưa tới hạn (vd. N1 đợt nghiệm thu khi chưa lắp). Có thể là việc 565 "cổng giao đợt không hạn" đang sửa dở — chưa áp lên dev nên không kết luận.
  - **Gây phiền:** không có nút nhắc nợ / giao việc thu từ dòng quá hạn.
- Đề xuất: Công nợ dùng chung cách tính theo đợt của Phải thu (Quá hạn = tổng các đợt có hạn đã qua). Phương án giữ như cũ: đổi chữ ô thành "Hoá đơn quá hạn" và thêm dòng nhỏ "theo đợt: xem Kế toán → Phải thu".
- Trao đổi: không.

## K4 — Lãi gộp từng đơn (N1–N4 · lượt 1 · Kế toán)

**Diễn biến.** Kế toán → Lãi gộp dự án (22:30): N1 doanh thu trước thuế 25.920.000 · N2 22.010.000 · N3 25.000.000 · (N4 thêm sau, 33.000.000). Các cột Đặt xưởng / Mua hàng / Phí VC – LĐ / Phát sinh có phí / Lãi gộp / Tỷ lệ đều "—"; Trạng thái "Tạm tính · Thiếu 4 nguồn".

**Mức kết cục: Đạt** theo tiêu chí ("có số, hoặc ghi chưa có"): doanh thu trước thuế đúng; chi phí ghi rõ "Thiếu 4 nguồn", không hiện 0.

- Hướng dẫn trang ghi "nguồn chưa có dữ liệu ghi dấu gạch, không phải 0" — giúp.
- Chưa kiểm được: số tiền khi xưởng / mua hàng / phí VC có thật (các vai chưa làm tới). Xem lại cuối lượt 3.

## K3 — Hoá đơn N4 có MST; hoá đơn đã thu thử sửa tăng (N4 · lượt 1 · Kế toán)

**Diễn biến.**
- Công nợ → lọc V13 → mở dòng N4 → HD-00064: có dòng "Đơn vị: [THỬ-V13] Công ty TNHH Thử Mười Ba Bốn" và "Mã số thuế: 0100000134"; hai dòng hàng md / bộ, VAT 8%. **Đúng.**
- Trang xem hoá đơn: chỉ có "← Thẻ #476" và "In / Lưu PDF", không có nút sửa.
- Thẻ #476 → khối Báo giá · Hoá đơn → "Mở" → hộp "Dòng hàng & báo giá": bảng báo giá (BG-00043 đã chấp nhận) hiện các ô Tên / SL / Đơn giá, nhưng bấm vào ô SL "12" rồi gõ "13" / gõ thêm "5": **không nhận phím**, tổng giữ 35.640.000 đ. Không có câu nào nói vì sao bị khoá.
- 22:28 bình luận trên #476 @Thử Sale nhờ thử sửa tăng bằng tài khoản Sale (huỷ nếu bị hỏi, trả về 12 nếu lưu được). Tới 22:40 chưa có trả lời (thẻ hiện "TS đang xem").
- Phụ: phím Esc trong hộp "Dòng hàng & báo giá" đóng luôn cả thẻ, về Kanban (nhỏ). Ô bình luận: gõ "@Thử Sa" không hiện danh sách gợi ý, phải gõ riêng "@" rồi chọn (nhỏ).

- Kết quả phía Sale (đọc ở `sale.md` dòng K3, vì tin không tới chuông Kế toán — xem lượt 2): Sale "Sửa" HD-00064 (đã thu cọc), SL lan can 12 → 13 → **lưu luôn, không hỏi lý do** (35,64 → 37,26 tr). Trả về 12 thì hiện hộp "Lý do sửa giảm hoá đơn đã thu tiền" (≥ 10 ký tự) → về 35,64 tr. Sale trả lời ở #476 lúc 22:47 nhưng **không @ được Thử Kế Toán** (không có trong danh sách @ của N4).

**Mức kết cục: Lỗi · gây phiền.** Hoá đơn N4 đúng MST; Kế toán bị khoá (đạt), nhưng Sale **sửa tăng** hoá đơn đã thu được ngay, không hỏi lý do (như vòng 12 — chưa sửa). Chỉ sửa giảm mới hỏi.

- Chỗ chưa giải được: **nhỏ:** ô bị khoá không có dấu hiệu (xám / ổ khoá / câu "Hoá đơn đã thu — muốn đổi thì lập phát sinh").
- Đề xuất: hiện dòng "Đã có hoá đơn thu tiền — sửa bằng Phát sinh" phía trên bảng. Phương án giữ như cũ: chỉ làm xám các ô.
- Trao đổi: bình luận 22:28 @Thử Sale trên #476; tin của Sale tới Kế toán bằng **chuông** (N2 22:27, N3 22:33, thấy lúc 22:40, bấm vào chưa thử).

---

# Lượt 2 — vai Mua hàng

- ~22:45 PM báo đã đổi sang vai Mua hàng và thu quyền tạm. **Chỉ tải lại trang** (không cần đăng xuất): góc phải ghi "Mua hàng"; thanh bên còn Nhân sự, Không gian chung, Sự kiện – Lịch lắp đặt, Kế hoạch phòng ban, Thu mua – Kho, Hệ thống. **Không còn CRM, Kế toán.**
- Thu mua – Kho → Mua hàng: 3 tab Yêu cầu chờ mua / Đơn mua / Nhà cung cấp; menu Kho có.
- Mở `/modules/san_xuat` bằng tay: "Bạn chưa được cấp quyền xem mục Sản xuất" → Mua hàng **không mở được thẻ SX**, dù danh sách yêu cầu có link "Cho thẻ #43 …" (bấm vào cũng ra trang báo không có quyền).

## K5 — Nhận yêu cầu vật tư, lập đơn mua, chọn NCC (N2, N1; N4 chờ X3 · lượt 2 · Mua hàng)

**Diễn biến.**
- 22:47 Yêu cầu chờ mua: 4 dòng **tự sinh từ báo giá** N2 (SX #43, người yêu cầu Thử Sale, cần 19/12): Phụ kiện khoá 2 bộ · Cửa đi nhôm kính 1,98 m² · **Cửa sổ nhôm kính (2 bộ) 1,68 m²** · Vách kính tắm 2 m². Chưa có yêu cầu nào do **Xưởng** gửi (X3 chưa tới), chưa có thép N4.
  - Báo giá N2 dòng cửa sổ là 1,68 m² **× 2** = 3,36 m²; yêu cầu mua chỉ lấy 1,68 → **mất hệ số**, mua thiếu một nửa kính cửa sổ.
- 22:55 chuông "1 phụ kiện / đá cần mua (từ báo giá) cho [SX #45] N1" (tin lúc 22:43): thêm dòng "Đá mặt bếp 3,2 md, cần 21/12". **Bản lề giảm chấn (tặng) 10 cái không sinh yêu cầu mua** dù xưởng vẫn phải có bản lề để lắp.
- Tab Nhà cung cấp: chỉ 3 NCC của Phúc Đạt (`[THỬ-V11-K] NCC Gỗ A/B`, `[THỬ-V9] NCC Phụ kiện Thử`); không có NCC kính / thép. Thêm `[THỬ-V13-K] NCC Kính Thử` (0900000135) và `[THỬ-V13-K] NCC Thép Thử` (0900000136): hộp chỉ đòi Tên, lưu ngay.
- Tick 3 dòng kính N2 → "Lập đơn mua (3)" → hộp Đơn mua mới: ô NCC chỉ liệt kê 5 NCC của Phúc Đạt (có 2 NCC vừa thêm); Kho nhận: chỉ "[THỬ-V9] Kho thử"; Hẹn giao 16/12/2026. Sửa SL cửa sổ 1,68 → **3,36** (ô SL sửa được); giá 1.200.000 / 1.000.000 / 900.000 đ/m² → Thành tiền 2.376.000 / 3.360.000 / 1.800.000, Tổng **7.536.000 đ** (tự cộng đúng). Lưu nháp → **DM-00007**. Ba dòng kính rời khỏi "Yêu cầu chờ mua".

**Mức kết cục: Đạt một phần.** Lập được đơn có giá, NCC chỉ của công ty mình. Nhưng yêu cầu tự sinh sai số lượng (mất "× 2"), hàng tặng không sinh yêu cầu, và yêu cầu của Xưởng (X3) chưa thử được lúc này.

- Chức năng: Thu mua – Kho → Mua hàng (Yêu cầu chờ mua, Đơn mua mới, Nhà cung cấp).
- Chỗ chưa giải được:
  - **Lỗi · gây phiền:** yêu cầu mua sinh từ dòng báo giá có Hệ số (× 2 bộ) chỉ lấy SL một bộ → Mua hàng không để ý sẽ mua thiếu. N2 thử vai phát hiện vì tự so báo giá.
  - **Gây phiền:** hàng tặng (bản lề N1, 0 đ) không sinh yêu cầu mua.
  - **Nhỏ:** link "Cho thẻ #43 …" ở bảng yêu cầu dẫn tới trang "chưa được cấp quyền xem Sản xuất" với vai Mua hàng.
- Đề xuất: yêu cầu mua lấy SL × Hệ số; hàng tặng vẫn sinh yêu cầu (ghi "tặng khách"). Phương án giữ như cũ: hiện cột "Hệ số" cạnh SL ở bảng yêu cầu để Mua hàng tự nhân.
- Trao đổi: không (Mua hàng không mở được thẻ SX để bình luận với xưởng — xem K6).

## K6 — Gửi đơn, NCC xác nhận, huỷ một đơn (N2 · lượt 2 · Mua hàng)

**Diễn biến.**
- 22:50 DM-00007 → "Gửi NCC" (không hỏi lại) → trạng thái **Đã gửi NCC** → mở lại → "NCC đã xác nhận" → **NCC xác nhận**. Hộp đơn có cột Đã nhận / Thiếu (0 / 1,98 · 3,36 · 2).
- 22:52 Lập DM-00008 cho dòng "Phụ kiện khoá 2 bộ" (NCC Phụ kiện Thử, 350.000 đ/bộ, 700.000 đ) → Gửi đơn cho NCC → mở lại → "Huỷ đơn mua…" → ô **lý do**: gõ "ab" thì nút "Huỷ đơn" vẫn mờ; gõ đủ "… NCC hết khoá đa điểm, đổi NCC khác" mới bấm được → DM-00008 **Huỷ**.
- Sau khi huỷ, tab Yêu cầu chờ mua: **dòng "Phụ kiện khoá 2 bộ" của N2 không quay lại**. Không có chỗ nào hiện yêu cầu này nữa.
- "Xưởng thấy đang mua": vai Mua hàng không mở được thẻ SX #43 ("Bạn chưa được cấp quyền xem mục Sản xuất") → không tự kiểm được; xem biên bản Xưởng (`xuong.md`).

**Mức kết cục: Lỗi · gây phiền (gần chặn việc).** Trạng thái gửi / xác nhận / huỷ đúng, huỷ bắt lý do. Nhưng huỷ đơn làm **mất yêu cầu vật tư** — khoá cửa N2 sẽ không ai mua nếu xưởng không tự để ý.

- Chỗ chưa giải được:
  - **Lỗi · gây phiền:** huỷ đơn mua không trả các dòng về "Yêu cầu chờ mua".
  - **Gây phiền:** Mua hàng không có đường trao đổi với xưởng trên thẻ SX (không xem được thẻ, không bình luận được); luật "trao đổi qua Bình luận" không làm được với vai này.
  - **Nhỏ:** "Gửi NCC" không hỏi lại, không nói gửi bằng gì (chỉ đổi trạng thái).
- Đề xuất: huỷ đơn → các dòng quay về "Chờ mua" (ghi "đơn DM-… đã huỷ: lý do …"); cho Mua hàng xem tab Thu mua / Bình luận của thẻ SX (không xem tiền bán). Phương án giữ như cũ: khi huỷ, hỏi "Trả các dòng về Chờ mua?" có / không.
- Bổ sung K5 (23:10): theo biên bản Xưởng, N4 (#476) được bàn giao sang **SX ở công ty Metalla**. Thử Kế Toán chỉ thuộc Phúc Đạt → yêu cầu thép N4 (nếu Metalla có) **không tới** Mua hàng Phúc Đạt; tới 23:10 bảng chờ mua vẫn không có dòng N4. Phần N4 của K5: **Không thử được** (cần tài khoản Mua hàng Metalla). Đây đúng cách ly công ty, nhưng nghĩa là khi bàn giao chéo công ty, việc mua vật tư thuộc hẳn công ty nhận.
- Tin trả lời K3 của Sale (Sale đánh thức ~22:57): **không tới chuông** của Thử Kế Toán (vai Mua hàng, không còn quyền CRM); không mở được thẻ CRM để đọc. Ghi "tin không tới".

## K10 (phần Mua hàng) — thử mở CRM (lượt 2 · Mua hàng)

- 23:12 gõ `/modules/crm`: tải ~14 giây rồi báo "Bạn chưa được cấp quyền xem mục CRM — Kinh doanh". **Chặn đúng.**
- Ô tìm trên cùng (trang CRM bị chặn vẫn hiện "Tìm lead / deal theo tên, SĐT, #số…") gõ `0900000131` → "Không thấy lead / deal nào khớp". **Không lộ.**
- Ghi thêm: vai Mua hàng **thấy mục Hệ thống** → "Phân quyền & Vai trò" mở được, ma trận quyền 14 nhóm vai trò ở chế độ chỉ đọc (dòng "Chỉ quản trị hệ sinh thái mới sửa được…"); menu còn Cấu hình công ty, Quy trình liên module, Thùng rác, Đăng ký Workspace mới. Thấy cả mục Nhân sự. Không bấm sâu. **Nhỏ / cần PM xem**: Mua hàng có cần thấy ma trận quyền và Cấu hình công ty không.

---

# Lượt 3 — Thủ kho **giả lập bằng quyền riêng**

- ~23:15 PM báo: không đổi được sang vai Thủ kho trong hôm nay (hệ thống chặn đổi vị trí lần hai cùng ngày). Thay bằng **quyền riêng**: vẫn vai Mua hàng, tắt Xem thu mua / Lập đơn mua / Duyệt đơn mua, bật Nhập-xuất kho + Kiểm kê. Kết quả K7–K10 dưới đây là **Thủ kho giả lập**, không phải vai Thủ kho thật.
- Tải lại trang: Thu mua – Kho mở thẳng trang Mua hàng → báo "Bạn chưa có quyền xem thu mua ở Công ty Nhôm Kính Phúc Đạt" (thanh bên chỉ còn "Kho"); phải bấm Kho mới vào (**nhỏ**: nên mở thẳng trang Kho).
- Kho có 4 tab: Tồn kho · Chờ nhận hàng · Sổ kho · Kho; nút Xuất kho.

## K7 — Nhận hàng đơn mua thiếu một phần (N2 · lượt 3 · Thủ kho giả lập)

**Diễn biến.**
- Chờ nhận hàng: DM-00007 (NCC Kính Thử, "NCC xác nhận", hẹn 16/12), DM-00003, DM-00002. **Không có cột giá / tổng.**
- Mở DM-00007 → Nhận hàng: Ngày nhận 12/12, Số phiếu giao `PG-THU-V13-01`, Nhận vào kho "[THỬ-V9] Kho thử", ghi chú; bảng Số đạt / Số lỗi từng dòng (mặc định điền đủ). Dòng chữ cam: **"3 dòng ngoài danh mục (không có mã hàng): ghi là đã nhận nhưng không vào kho."**
- Nhập: Cửa đi 1,98 đạt · Cửa sổ 2 đạt (của 3,36) · Vách 0 → Lưu phiếu nhận → đơn **"Về một phần"**, vẫn ở Chờ nhận hàng. Mở lại: Đã nhận / Thiếu = 1,98 / 0 · 2 / **1,36** · 0 / **2**; "Lịch sử nhận hàng · Nhận lần 1 … phiếu NCC PG-THU-V13-01" kèm ghi chú.
- Sổ kho và Tồn kho **không có dòng kính nào** (vì hàng ngoài danh mục).

**Mức kết cục: Đạt.** Nhận phần, phần thiếu còn mở, có lịch sử và số phiếu NCC; không thấy giá.

- Chỗ chưa giải được: **gây phiền:** vật tư tự sinh từ báo giá (kính, đá, phụ kiện) đều là "ngoài danh mục" → nhận xong không vào tồn kho, không xuất được cho xưởng qua Kho (K8), sổ kho không có dấu vết nhập.
- Đề xuất: khi lập đơn mua cho dòng ngoài danh mục, hỏi "Tạo mã hàng để theo dõi tồn?". Phương án giữ như cũ: ghi một dòng "Nhập thẳng cho thẻ #43 (không qua tồn)" vào Sổ kho để còn dấu vết.

## K8 — Xuất vật tư cho thẻ SX N4 (N4 · lượt 3 · Thủ kho giả lập)

**Diễn biến.**
- Xuất kho → hộp: Kho "[THỬ-V9] Kho thử"; **"Cho thẻ Sản xuất" chỉ có "— Không gắn thẻ —"**, không có thẻ nào (kể cả #43 N2, #45 N1 của Phúc Đạt); câu dưới "Chỉ hiện thẻ đang làm. Thẻ đã kết thúc không xuất kho được." Hàng: chỉ "Tủ bếp dưới (thử chứng từ) (còn 12 m)" — kính vừa nhận không có (K7).
- N4 ở Metalla (công ty khác) → không thể xuất từ kho Phúc Đạt (đúng cách ly).
- Xuất thử 1 m "Tủ bếp dưới (thử chứng từ)" không gắn thẻ, ghi chú `[THỬ-V13-K] K8 …` → Sổ kho có dòng "Xuất −1 m · Thử Kế Toán", Tồn 12 → **11 m**.

**Mức kết cục: Lỗi · gây phiền** (có thể do quyền giả lập thiếu "xem Sản xuất"). Tồn giảm đúng, nhưng không gắn được thẻ SX nào → "thẻ SX thấy đã xuất" không làm được; phần N4: không thử được (Metalla).

- Đề xuất: ô "Cho thẻ" lấy danh sách thẻ SX đang làm theo quyền Nhập-xuất kho, không theo quyền xem Sản xuất. Phương án giữ như cũ: khi ô trống, hiện câu "Bạn không xem được thẻ Sản xuất — nhờ quản trị cấp quyền xem".
- PM cần xác nhận: vai Thủ kho thật có thấy thẻ ở ô này không (vòng 9 Kế toán đủ quyền đã xuất được cho #30).

## K9 — Kiểm kê lệch, ghi điều chỉnh; không thấy giá mua (lượt 3 · Thủ kho giả lập)

**Diễn biến.**
- Tồn kho → dòng "ZZTEST-CT01 · 11 m" → Kiểm kê → hộp: "sổ đang ghi 11 m", ô Số thực tế, ô Lý do, câu "Sổ kho không sửa được — chênh lệch ghi thành một dòng điều chỉnh." Gõ 10 + lý do `[THỬ-V13-K] K9 đếm thiếu 1 m, nghi hỏng khi bốc` → Ghi điều chỉnh.
- Sổ kho: dòng mới "Điều chỉnh · **1 m** · Thử Kế Toán · Kiểm kê: …"; Tồn kho **10 m** (đúng).
- Không thấy giá mua ở Tồn kho, Sổ kho, Chờ nhận hàng, hộp nhận hàng.

**Mức kết cục: Đạt.**

- Chỗ chưa giải được: **nhỏ:** dòng điều chỉnh **giảm** hiện "1 m" (không dấu trừ), trong khi dòng Xuất hiện "−1 m"; dòng điều chỉnh cũ của vòng 11 (9 → 6) cũng hiện "3 m". Đọc sổ dễ tưởng là tăng.
- Đề xuất: điều chỉnh giảm hiện "−1 m". Phương án giữ như cũ: thêm chữ "giảm / tăng" vào cột Loại.

## K10 — Thủ kho / Mua hàng thử mở CRM (lượt 2–3)

- Mua hàng (23:12): xem mục K10 phần Mua hàng ở trên — CRM bị chặn, tìm SĐT không ra.
- Thủ kho giả lập (23:20): gõ `/modules/crm/debts` → **không** hiện câu chặn mà hiện khung "Chứng từ bán hàng" (Báo giá / Đơn hàng / Hoá đơn / Công nợ) **trống**: "Không có hoá đơn nào còn nợ … Chỉ hiện chứng từ của thẻ bạn được xem giá trị tiền." Tab Báo giá, Hoá đơn cũng trống. `/ke-toan` → "Bạn chưa có quyền xem giá trị tiền ở Công ty Nhôm Kính Phúc Đạt".

**Mức kết cục: Đạt.** Không thấy dữ liệu CRM / tiền nào.

- **Nhỏ:** `/modules/crm/debts` vẫn mở được khung trang (trống) thay vì câu "chưa được cấp quyền" như `/modules/crm`; vai Mua hàng thấy mục Hệ thống → ma trận quyền (chỉ đọc).

---

## Bảng tổng

| # | Ngành | Lượt / vai | Kết cục | Nặng nhất |
|---|---|---|---|---|
| K1 | N1–N4 | L1 Kế toán | **Đạt** | gây phiền (Công nợ và Phải thu khác phạm vi trước khi có quyền tạm) |
| K2 | cũ + N1, N4 | L1 Kế toán | **Đạt một phần** | gây phiền (Công nợ đếm quá hạn theo hạn hoá đơn: 778,75 tr vs 196,3 tr) |
| K3 | N4 | L1 Kế toán (+ Sale bấm hộ) | **Lỗi** | gây phiền (Sale sửa tăng hoá đơn đã thu không hỏi lý do) |
| K4 | N1–N4 | L1 Kế toán | **Đạt** | — (chi phí "Thiếu 4 nguồn", chưa có số) |
| K5 | N2, N1 (N4 không thử được) | L2 Mua hàng | **Đạt một phần** | Lỗi gây phiền (yêu cầu tự sinh mất hệ số × 2; hàng tặng không sinh yêu cầu) |
| K6 | N2 | L2 Mua hàng | **Lỗi** | gây phiền gần chặn (huỷ đơn mua làm mất yêu cầu vật tư) |
| K7 | N2 | L3 Thủ kho giả lập | **Đạt** | gây phiền (hàng ngoài danh mục nhận xong không vào tồn) |
| K8 | N4 (Metalla) → hàng thử | L3 Thủ kho giả lập | **Lỗi** | gây phiền (không gắn được thẻ SX nào khi xuất) |
| K9 | — | L3 Thủ kho giả lập | **Đạt** | nhỏ (điều chỉnh giảm không có dấu trừ) |
| K10 | — | L2 Mua hàng, L3 Thủ kho | **Đạt** | nhỏ |

10 tình huống · **Đạt 5** · Đạt một phần 2 · **Lỗi 3** · Không thử được 0 (phần N4 của K5, K8 không thử được vì N4 ở Metalla) · **chặn việc 0**.
Không gặp lỗi "không tìm thấy hàm …".

Tin nhắn giữa vai: tin Sale @ Kế toán ở N2, N3 tới chuông (~8 phút sau mới mở chuông thấy). Tin trả lời K3 ở N4 **không tới** (Sale không @ được Thử Kế Toán ở N4; sau khi đổi sang Mua hàng thì Kế toán cũng không còn mở được thẻ CRM). Mua hàng / Thủ kho **không có cách bình luận với xưởng** (không mở được thẻ SX).

## Ba chỗ nặng nhất

1. **Huỷ đơn mua làm mất yêu cầu vật tư (K6).** Huỷ DM-00008 xong, dòng "Phụ kiện khoá 2 bộ" của N2 không quay về Chờ mua, không còn ở đâu. Không ai biết khoá cửa N2 chưa mua cho tới ngày lắp.
2. **Vật tư tự sinh từ báo giá sai và "ngoài danh mục" (K5, K7, K8).** Mất hệ số (cửa sổ × 2 → chỉ 1,68 m²), hàng tặng không sinh yêu cầu; nhận về không vào tồn kho; Thủ kho không gắn được thẻ SX khi xuất. Chuỗi mua → nhận → xuất cho thẻ đứt ở nhiều chỗ.
3. **Hai trang tiền tính khác nhau (K2, K1).** Công nợ (CRM) lấy hạn hoá đơn nên đếm cả đợt chưa có hạn là quá hạn (778,75 tr so với 196,3 tr ở Kế toán); từ 20/12 sẽ báo N1, N4 quá hạn sai. Kèm: Sale sửa tăng hoá đơn đã thu không bị hỏi lý do (K3).

## Phụ lục — tin Sale nhờ xem (S12 / S13 của Sale, deal #478 `[THỬ-V13-S12]`, ~23:25)

- Sale đánh thức: "Có bình luận mới ở deal #478 [THỬ-V13-S12] (anh là phụ trách; nhờ xem chuông có báo việc Thua không)".
- Lúc mở (vai Mua hàng, không có CRM), chuông có: "Bạn được giao [CRM — Kinh doanh #478] [THỬ-V13-S12] Deal của người khác — chị Thử Mười Ba Sáu — bởi Thử Sale" và 5 tin "Bạn có việc mới: Thông tin khách hàng / Nhu cầu / Tư vấn lần 1–3 — #478" (23:16–23:17). **Không có tin nào báo deal Thua / bị huỷ**, không có tin bình luận mới.
- Bấm tin "Bạn được giao …": số chuông giảm 74 → 73, **trang không chuyển, không báo gì** (Mua hàng không có quyền CRM).
- → Người được giao deal **không có quyền CRM** vẫn được Sale chọn làm phụ trách và nhận việc; bấm tin thì im lặng (**gây phiền**). Không kết luận được tin "Thua" có gửi phụ trách hay không, vì tài khoản này giờ không xem được CRM.
- Cũng thấy trong chuông: tin Lắp đặt #6 N2 "lùi Lắp đặt về Lên lịch giao" gửi tới Thử Kế Toán.
- Ghi chú quyền lúc ~23:25: thanh bên lại có "Mua hàng"; Tồn kho hiện thêm cột **Giá BQ 1.330.303 đ · Giá trị 13.303.030 đ** (lúc Thủ kho giả lập 23:05–23:20 không có hai cột này). Có vẻ PM đã trả quyền riêng → kết luận "không thấy giá" ở K9 chỉ đúng với quyền Thủ kho giả lập.
