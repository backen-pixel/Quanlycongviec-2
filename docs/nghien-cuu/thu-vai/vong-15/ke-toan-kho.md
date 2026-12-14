# Vòng 15 — Kế toán – Kho (Thử Kế Toán, `ketoan.localhost:5174`)

14/12/2026, giờ theo máy. Chỉ bấm giao diện (Claude in Chrome "Browser 1", tab riêng).

## Tổng kết (hai lượt, 11:50)

| Tình huống | Kết cục | Ý chính |
|---|---|---|
| K1 Ghi thu 100% M1 (#506, HD-00066) | **Không thử được** | Quyền tạm P0 chỉ có CRM "Xem": xem đúng hoá đơn 28.975.000 đ, không có nút ghi thu. Chưa có vai Kế toán ghi thu được. |
| K2 Công nợ quá hạn | **Lỗi** (gây phiền, gần chặn) | Công nợ 778.750.000 đ so với Kế toán 196.300.000 đ; sau 565→574 vẫn y nguyên. Công nợ theo hạn hoá đơn, Kế toán theo hạn đợt. |
| K3 Lãi gộp M1 | **Đạt một phần** | Doanh thu đúng 28.975.000; Mua hàng lấy giá đặt 2.700.000 dù đơn đã đóng thiếu (thực nhận 1.800.000). |
| K4 Đơn mua từ yêu cầu X3 → nhận thiếu → đóng đơn | **Đạt** | DM-00012; phần thiếu 2 tấm quay về chờ mua; Xưởng thấy trên thẻ #47. (Đơn độc lập DM-00010 cũng Đạt.) |
| K5 Nhập kho, xuất kho, kiểm kê | **Đạt một phần** | Nhập + giá BQ + kiểm kê đúng; không xuất được cho M1 (ô thẻ chỉ có #30; vật tư M1 không mã nên không vào kho); điều chỉnh giảm thiếu dấu "−". |
| K6 Huỷ đơn mua | **Đạt một phần** (sửa sau tin X 11:55) | Huỷ đơn **nháp**: yêu cầu quay lại chờ mua. Huỷ đơn **đã gửi NCC**: yêu cầu chuyển "Tạm dừng" trên thẻ SX, chuông báo xưởng, xưởng bấm "Mua tiếp" thì về chờ mua — **đúng thiết kế**, nhưng bên Thu mua không thấy dòng Tạm dừng và hộp huỷ không nói gì. |

**Đếm: 1 Đạt · 3 Đạt một phần · 1 Lỗi · 1 Không thử được.**
Đơn thử của K (để P biết khi trả quyền): DM-00009 (huỷ), DM-00010 (đóng thiếu), DM-00011 (về đủ), DM-00012 (đóng thiếu, cho #47), DM-00013, DM-00014, DM-00015 (huỷ). Kho thử: ZZTEST-CT01 nhập 2, kiểm kê −1 rồi +1 (tồn 12 m).
Đường thao tác: `duong/ke-toan.md` (5 đường), `duong/thu-mua-kho.md` (8 đường).

## Khởi động

- Mở `http://ketoan.localhost:5174`: trang lỗi, không tải được. Máy không có tiến trình nghe cổng 5174 (web) và 4001 (API).
  → **Máy chủ dev đang tắt.** Đã nhắn phiên gốc (giữ máy chủ). Chưa ghi được vai Nhân viên thấy gì; chưa có tin P0.
- Phiên gốc báo máy chủ đã chạy lại. Mở lại `ketoan.localhost:5174`: đã đăng nhập sẵn (Thử Kế Toán, góc phải "Nhân viên"), công ty "Công ty Nhôm Kính Phúc Đạt". Màn "Đang mở QLCV2…" ~5 giây rồi vào Trang chủ.

### Vai Nhân viên thấy gì (trước P0)

- Trang chủ, ô phân hệ "Đang kích hoạt": Nhân sự, Dự án, CRM — Kinh doanh, Sản xuất, Lắp đặt – Vận chuyển, Không gian chung, Sự kiện – Lịch lắp đặt, Kế hoạch phòng ban, Kế toán, Hệ thống. Ô **"Kho & Chuỗi cung ứng" ghi "Sắp có"**, xám (như vòng 13). Thanh bên có cùng danh sách, "Kho & Chuỗi cu…" kèm nhãn "Sắp có".
- Kế toán → Việc cần làm (tải ~8 giây): **1** đợt quá hạn — #336 `[THỬ-V6-KT]`, phụ trách Thử Kế Toán, hạn 25/11/2026, quá 19 ngày, 20.000.000 đ. Lắp xong chưa thu đủ 0. Deal đã chốt chưa có hoá đơn: "Deal đã chốt nào cũng đã có hoá đơn."
  → Phạm vi vẫn là "deal của tôi" (như vòng 13 trước P0). Chờ P0 rồi so lại.
- Kế toán → Phải thu: CÒN NỢ 37 tr · ĐÃ QUÁ HẠN 20 tr · QUÁ HẠN TRÊN 90 NGÀY 0 · DEAL CÒN NỢ 2. Ba dòng, cả ba do Thử Kế Toán phụ trách: #336 (35 tr còn nợ), #369 (12 tr, "Chưa có hạn"), #278 (trả dư -10 tr). Tổng cộng 160.000.000 / 123.000.000 / 37.000.000 đ. Có nút "Bộ lọc", "Xuất CSV", "Theo khách / Theo deal". Số y hệt vòng 13 trước P0.
- Dừng, chờ P báo P0.

### Sau P0 (P nhắn 10:06; tải lại trang)

- Không cần đăng xuất, chỉ tải lại. Thanh bên có thêm **"Thu mua – Kho"**; Trang chủ có ô "Thu mua – Kho" (Đang kích hoạt). Ô "Kho & Chuỗi cung ứng" vẫn "Sắp có" (ô riêng, không phải Thu mua – Kho). Góc phải vẫn ghi "Nhân viên".
- Kế toán → Việc cần làm: **9** đợt quá hạn (#336, #292, #287, #290, #291, #289, #288, #294, #298; tự cộng = 196.300.000 đ). Deal đã chốt chưa có hoá đơn **(19)**.
- Phải thu: CÒN NỢ 1,1 tỷ · ĐÃ QUÁ HẠN 196,3 tr · DEAL CÒN NỢ 32. Tổng cộng: Tổng hoá đơn 1.680.332.400 · Đã thu 557.896.520 · Còn nợ 1.122.435.880 · Chưa tới hạn 574.334.000 · 1–30 ngày 196.300.000 · Chưa có hạn 361.801.880 đ. Chưa có deal `[THỬ-V15]` nào.

## K2 — Công nợ quá hạn: số tổng so với từng dòng (L1 · 10:10)

**Diễn biến.**
1. Kế toán → tab "Phải thu": ô ĐÃ QUÁ HẠN **196,3 tr**; cột 1–30 ngày cộng 196.300.000 đ; tab Việc cần làm 9 đợt cộng đúng 196.300.000 đ.
2. Thanh bên CRM — Kinh doanh → menu trái "Công nợ" (nhóm Bán hàng): ô TỔNG TIỀN HOÁ ĐƠN 1.690.332.400 đ · CÒN NỢ 1.122.435.880 đ · **QUÁ HẠN 778.750.000 đ** · HOÁ ĐƠN CÒN NỢ 42. Dòng cuối "Cộng 35 deal · 53 hoá đơn".
3. Tự cộng chữ "… đ quá hạn" ở từng dòng Công nợ: trang 1 = 736.950.000, trang 2 (#307 25 tr, #303 16,8 tr) = 41.800.000 → **778.750.000 đ, khớp ô tổng**. Vậy trong trang Công nợ, tổng = cộng từng dòng (không còn lệch kiểu "tổng ≠ dòng").
4. Lệch nằm **giữa hai trang**: Công nợ đếm cả phần còn nợ của hoá đơn có hạn đã qua; Phải thu đếm theo đợt. Ví dụ cùng lúc:
   - #292: Công nợ "Quá hạn 02/12/2026 · 80.000.000 đ quá hạn"; Phải thu 24.000.000 (1–30 ngày) + 56.000.000 "Chưa có hạn".
   - #308: Công nợ 60.000.000 đ quá hạn; Phải thu 60.000.000 đ "Chưa có hạn".
   - #297, #302, #300, #301, #306, #304, #303: Công nợ ghi quá hạn 05/12; Phải thu xếp **toàn bộ** vào "Chưa tới hạn".
5. Phụ: Còn nợ khớp tới đồng (1.122.435.880). Tổng hoá đơn lệch 10.000.000 đ (1.690.332.400 vs 1.680.332.400), như vòng 12–13 (#278 trả dư). Phải thu "Deal còn nợ 32", Công nợ "35 deal" (Công nợ đếm thêm #413 0 đ, #335 0 đ, #278 -10 tr) — giải thích được.

**Kết cục: Lỗi · gây phiền (gần chặn việc)** — như vòng 13, chưa sửa: hai trang tiền cùng tài khoản báo quá hạn 778,75 tr và 196,3 tr (lệch 582,45 tr). Trang Kế toán đúng theo đợt; trang Công nợ lấy hạn hoá đơn.

- Chức năng: Kế toán (Việc cần làm, Phải thu); CRM → Chứng từ → Công nợ (phân trang 20 dòng).
- "?": không mở thêm (vòng 13 đã ghi: hướng dẫn Kế toán nói tuổi nợ theo đợt, không nói vì sao Công nợ khác).
- Chưa giải được: ô "QUÁ HẠN" và cột "Hạn TT sớm nhất" ở Công nợ — **gây phiền, gần chặn**: Sale nhìn Công nợ sẽ đòi tiền đợt chưa tới hạn.
- Đề xuất: Công nợ tính quá hạn theo đợt như Phải thu. Phương án giữ như cũ: đổi chữ ô thành "Hoá đơn quá hạn" + dòng nhỏ "theo đợt: xem Kế toán → Phải thu".
- Trao đổi: không.

## K6 — Huỷ đơn mua: yêu cầu vật tư có mất không (L1 · 10:12)

**Diễn biến.**
1. Thu mua – Kho → Mua hàng → tab "Yêu cầu chờ mua": 15 dòng, chưa có yêu cầu nào của `[THỬ-V15]` (X3 chưa gửi). Dòng "Phụ kiện khoá 2 bộ" của N2 (bị mất ở vòng 13 khi huỷ DM-00008) **vẫn không có** trong danh sách.
2. Tick ô "Chọn [THỬ-CA2] Nhôm hệ 2 thanh" (20 cây, cần 21/12/2026, cho thẻ #9, người yêu cầu Thử Sản Xuất) → nút "Lập đơn mua (1)".
3. Hộp "Đơn mua mới": chọn Nhà cung cấp `[THỬ-V13-K] NCC Thép Thử`, Kho nhận `[THỬ-V9] Kho thử`, Đơn giá 150000 → Thành tiền 3.000.000, Tổng 3.000.000 đ. Ghi chú `[THỬ-V15-K6] …` → "Lưu nháp" → về danh sách, dòng nhôm rời khỏi Yêu cầu chờ mua. Tab "Đơn mua": **DM-00009** "Nháp".
4. Mở DM-00009 (đầu hộp: "Nháp · Lập bởi Thử Kế Toán · 14/12/2026") → "Gửi NCC" → hộp đóng, danh sách **vẫn ghi "Nháp"**; tải lại trang mới thấy "Đã gửi NCC".
5. Mở lại DM-00009 → "Huỷ đơn mua…" → hiện ô "Lý do huỷ", nút "Huỷ đơn" mờ khi ô trống → gõ lý do → "Huỷ đơn" → danh sách: DM-00009 "Huỷ".
6. Tải lại tab "Yêu cầu chờ mua": **dòng "[THỬ-CA2] Nhôm hệ 2 thanh" không quay lại** (danh sách còn 14 dòng).

**Kết cục: Lỗi · gây phiền (gần chặn việc)** — lỗi vòng 13 **chưa sửa**: huỷ đơn mua làm mất yêu cầu vật tư. Không có chỗ nào trên trang Mua hàng hiện lại yêu cầu này.

- Chức năng: Mua hàng (Yêu cầu chờ mua, Đơn mua mới, Gửi NCC, Huỷ đơn mua).
- "?": không cần.
- Chưa giải được:
  - **Lỗi · gây phiền:** huỷ đơn không trả dòng về "Yêu cầu chờ mua" (đã mất thêm dòng nhôm `[THỬ-CA2]` #9; dữ liệu thử).
  - **Nhỏ:** sau "Gửi NCC" danh sách đơn không cập nhật trạng thái, phải tải lại trang.
- Đề xuất: huỷ đơn thì các dòng có "Cho thẻ" quay về Yêu cầu chờ mua (ghi "từ đơn DM-… đã huỷ"). Phương án giữ như cũ: hộp huỷ hỏi thêm "Trả yêu cầu về danh sách chờ mua?" (mặc định có).
- Trao đổi: sẽ báo X (yêu cầu của xưởng bị mất khi huỷ đơn) khi có yêu cầu X3.

## Lưu ý tải trang (L1, ~10:13–10:18)

- CRM → "Danh sách" và "Kanban" (ô tìm `V15`): báo **"Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút."**, bấm "Tải lại" vẫn vậy. Tải lại cả trang: màn "Đang mở QLCV2…" **~60 giây** mới vào (cả trang Kế toán, Mua hàng). Sau đó trở lại bình thường. PM gốc xác nhận CSDL dev nghẽn 10:15–10:45 (câu 15–37 giây, lỗi statement timeout) → **gây phiền – môi trường**, không tính Lỗi. Treo tab khi bấm "Xuất kho" (K5) cũng xếp vào đây. K tạm dừng theo PM.

## K4a — Đơn mua độc lập: lập → gửi → NCC xác nhận → nhận thiếu → đóng đơn còn thiếu (L1 · 10:19–10:22)

(Chưa có yêu cầu vật tư của X3 nên làm đơn độc lập trước; K4 từ yêu cầu X3 làm sau.)

**Diễn biến.**
1. Thu mua – Kho → Mua hàng → tab "Đơn mua" → nút "Đơn mua mới".
2. Hộp "Đơn mua mới": Nhà cung cấp `[THỬ-V9] NCC Phụ kiện Thử`, Kho nhận `[THỬ-V9] Kho thử`. Ô "+ Thêm hàng từ danh mục…" chỉ có **một** hàng (`ZZTEST-CT01 · Tủ bếp dưới (thử chứng từ)`), nên bấm "Dòng ngoài danh mục" hai lần:
   - `[THỬ-V15] Bản lề giảm chấn` · cái · 20 · 25000 → 500.000
   - `[THỬ-V15] Ray trượt giảm chấn 45cm` · bộ · 10 · 120000 → 1.200.000
   - Tổng **1.700.000 đ** (tự cộng đúng). Ghi chú `[THỬ-V15-K4] …` → "Lưu nháp" → **DM-00010** "Nháp".
3. Mở DM-00010 → "Gửi NCC" → (danh sách vẫn "Nháp" tới khi mở lại) → "Đã gửi NCC" → "NCC đã xác nhận" → "NCC xác nhận". Không có bước "duyệt" riêng; "Gửi NCC" không hỏi lại.
4. "Nhận hàng" → hộp nhận: Ngày nhận 14/12/2026, Số phiếu giao của NCC `PG-THU-V15-01`, Nhận vào kho `[THỬ-V9] Kho thử`. Dòng chữ cam: "2 dòng ngoài danh mục (không có mã hàng): ghi là đã nhận nhưng không vào kho." Gõ Số đạt / Số lỗi: bản lề 18 / 2, ray 6 / 0 → nút "Lưu phiếu nhận" **mờ**, ô "Ghi chú" đổi thành "Ghi chú *" (chữ mờ "Tình trạng hàng lỗi") → gõ "2 bản lề gãy chốt, NCC giao bù" → "Lưu phiếu nhận" (quay ~5–8 giây).
5. Mở lại: "Về một phần"; Đã nhận / Thiếu: bản lề 18 / 2, ray 6 / 4. Mục "LỊCH SỬ NHẬN HÀNG": "Nhận lần 1 · 14/12/2026 · Thử Kế Toán · [THỬ-V9] Kho thử · phiếu NCC PG-THU-V15-01 … đạt 18, lỗi 2 … đạt 6" + ghi chú.
6. "Đóng đơn còn thiếu…" → ô "Lý do (NCC hết hàng, giao thiếu...)", nút "Đóng đơn" mờ khi trống; dòng nhỏ "Phần chưa về của từng vật tư trở lại Chờ mua; xưởng và người yêu cầu được báo." → gõ lý do → "Đóng đơn".
7. Mở lại (lần đầu hộp quay trống ~8 giây): **"Đã đóng (thiếu)"** · "Đóng còn thiếu lúc 10:22 14/12/2026: [THỬ-V15] NCC hết ray 45cm, phần thiếu đặt nơi khác" · "Giá trị thực nhận: **1.170.000 đ** (phần thiếu đã đóng)" — tự tính 18×25.000 + 6×120.000 = 1.170.000, **đúng**.
8. Tab "Yêu cầu chờ mua": phần thiếu (2 bản lề, 4 ray) **không** hiện — đúng vì dòng không gắn yêu cầu / thẻ nào. (Dòng "Phần còn thiếu của đơn DM-00001" từ vòng 9 cho thấy dòng có yêu cầu thì có quay lại.)

**Kết cục: Đạt** (với đơn độc lập). Trạng thái, số thiếu, giá trị thực nhận đúng; nhận có lỗi thì bắt ghi chú; đóng đơn bắt lý do và ghi giờ.

- Chức năng: Mua hàng (Đơn mua mới, Dòng ngoài danh mục, Gửi NCC, NCC đã xác nhận, Nhận hàng, Đóng đơn còn thiếu).
- Chưa giải được:
  - **Gây phiền:** danh mục hàng chỉ có 1 hàng thử → mọi đơn mua phải dùng "Dòng ngoài danh mục" → hàng **không vào kho** (chữ cam báo). Kho không theo dõi được vật tư mua về.
  - **Nhỏ:** sau "Gửi NCC" / "Lưu phiếu nhận" danh sách đơn không đổi trạng thái tới khi mở lại / tải lại.
  - **Nhỏ:** hai lỗi nhận (2 bản lề) ghi riêng, nhưng cột "Thiếu" gộp lỗi vào thiếu (2) — chỗ khác không thấy "chờ NCC giao bù 2 cái".
- Đề xuất: khi lưu "Dòng ngoài danh mục" hỏi "Thêm vào danh mục hàng?" để vào kho được. Phương án giữ như cũ: giữ chữ cam như hiện nay.
- Trao đổi: không.

## K5 — Kho: nhập kho từ đơn mua, kiểm kê, xuất kho (L1 · 10:25–10:33)

**Diễn biến — nhập kho.**
1. Thu mua – Kho → Kho → tab "Tồn kho": chỉ **một** dòng `ZZTEST-CT01 · Tủ bếp dưới (thử chứng từ)` · `[THỬ-V9] Kho thử` · Tồn 10 m · Giá BQ 1.330.303 đ · Giá trị 13.303.030 đ · nút "Kiểm kê". Tab "Chờ nhận hàng": DM-00007, DM-00003, DM-00002 (Về một phần).
2. Vì hàng "ngoài danh mục" không vào kho (K4a), lập đơn có mã: Mua hàng → tab "Đơn mua" → "Đơn mua mới" (nút chỉ có ở tab Đơn mua) → NCC `[THỬ-V11-K] NCC Gỗ B`, Kho `[THỬ-V9] Kho thử`, ô "+ Thêm hàng từ danh mục…" chọn `ZZTEST-CT01 · Tủ bếp dưới (thử chứng từ)` → SL 2, Đơn giá 1500000 → 3.000.000 đ → "Lưu nháp" → **DM-00011** → mở → "Gửi NCC".
3. Kho → tab "Chờ nhận hàng" → DM-00011 (Đã gửi NCC) → "Nhận hàng" → Số phiếu giao `PG-THU-V15-02`, Số đạt 2 → "Lưu phiếu nhận" → DM-00011 rời khỏi Chờ nhận hàng.
4. Tab "Tồn kho": **12 m** · Giá BQ **1.358.586 đ** · Giá trị **16.303.030 đ**. Tự tính: 13.303.030 + 3.000.000 = 16.303.030; ÷ 12 = 1.358.586 — **đúng**. Sổ kho: "10:29 14/12/2026 · Nhập · 2 m · DM-00011 · Nhận hàng DM-00011 · PG-THU-V15-02".

**Diễn biến — kiểm kê.**
5. Tồn kho → "Kiểm kê" (dòng ZZTEST-CT01) → hộp "Kiểm kê": "… số đang ghi 12 m", ô "Số thực tế đếm được" (sẵn 12), ô "Lý do (vd. hỏng, thất lạc, đếm nhầm)", dòng nhỏ "Số kho không sửa được — chênh lệch ghi thành một dòng điều chỉnh." Nút "Ghi điều chỉnh" mờ tới khi có lý do → gõ 11 + lý do → "Ghi điều chỉnh".
6. Bảng chưa đổi ngay (vẫn 12 m) ~8 giây rồi thành **11 m**, giá trị 14.944.444 đ. Sổ kho: "10:30 14/12/2026 · Điều chỉnh · **1 m** · Kiểm kê: [THỬ-V15-K5] đếm thiếu 1 m, móp cạnh".
   - Dòng điều chỉnh **giảm** ghi "1 m" (không dấu trừ), trong khi dòng Xuất ghi "−1 m". Cũng vậy với hai lần kiểm kê cũ (vòng 11 "3 m", vòng 13 "1 m" đều là giảm). Tự cộng sổ: 3 −1 +9 −3 +4 −1 −1 +2 −1 = 11 → khớp tồn, nên chỉ là **hiển thị** thiếu dấu.

**Diễn biến — xuất kho.**
7. Bấm "Xuất kho" (góc phải) → **tab treo**: không chụp màn được, không bấm được trong > 40 giây ("renderer may be frozen"). Đóng tab, mở tab mới, trang Kho tải lại bình thường (11 m).
8. Tab mới → Kho → "Xuất kho": lần này hộp mở ngay. Ô: Kho (`[THỬ-V9] Kho thử`), "Cho thẻ Sản xuất" (mặc định "— Không gắn thẻ —", dòng nhỏ "Chỉ hiện thẻ đang làm. Thẻ đã kết thúc không xuất kho được."), Hàng ("— Chọn hàng còn tồn —"), Số lượng, "Thêm dòng", Ghi chú; nút "Xuất kho" mờ.
   - Ô "Cho thẻ Sản xuất" chỉ có **một** thẻ: `#30 Làm lại — [THỬ-V8-LAP] …`. Không có thẻ SX của V13 (N1–N4 đang làm ở xưởng) — **như vòng 13**. Chưa có M1 để thử; bấm "Huỷ", chưa xuất.

## K3 — Lãi gộp deal M1 (#506 · L1 · 10:54)

**Diễn biến.**
1. Kế toán → tab "Lãi gộp dự án" (tải ~20 giây). Dòng đầu: "#506 [THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một" · Sale "Thử Sale" · Doanh thu trước thuế **28.975.000 đ** · Đặt xưởng / Mua hàng / Phí vận chuyển – lắp đặt / Phát sinh có phí / Lãi gộp / Tỷ lệ đều "—" · Trạng thái "Tạm tính", "Thiếu 4 nguồn".
2. Tự tính doanh thu từ HD-00066: 3,5 md × 3.000.000 × 95% = 9.975.000; 8.000.000 × 95% = 7.600.000; 12.000.000 × 95% = 11.400.000; VAT 0 → 28.975.000 — **đúng**, chiết khấu 5% từng dòng đã trừ.
3. So thêm: #474 (V13-N2) cột Mua hàng **7.536.000 đ** (= tổng DM-00007), Lãi gộp *14.474.000 đ* (chữ nghiêng), "Thiếu 3 nguồn" → 22.010.000 − 7.536.000 = 14.474.000, đúng phép trừ. Nhưng DM-00007 mới "Về một phần" → cột Mua hàng lấy **giá trị đặt**, không phải giá trị đã nhận.

**Kết cục: Đạt** (theo tiêu chí "có số hoặc ghi chưa có"): doanh thu M1 đúng, chi phí chưa có thì ghi "—" và "Thiếu 4 nguồn", không hiện 0.

- Chức năng: Kế toán → Lãi gộp dự án; hoá đơn HD-00066.
- Chưa giải được: **nhỏ:** cột Mua hàng tính theo giá trị đơn đặt (đơn về một phần / đơn sẽ đóng thiếu vẫn tính đủ). Với DM-00010 đóng thiếu, trang đơn ghi "Giá trị thực nhận 1.170.000 đ" — lãi gộp nên dùng số này. Chưa kiểm được vì DM-00010 không gắn deal.
- Đề xuất: Mua hàng = giá trị thực nhận (đơn đã đóng) hoặc giá trị đặt (đơn đang mở), ghi chú bên cạnh. Phương án giữ như cũ: thêm dấu "đặt" cạnh số.
- Trao đổi: không.

## K1 — Ghi thu 100% M1 (#506 · L1 · 10:50, dở)

**Diễn biến.**
1. Kế toán → "Phải thu" → ô "Tìm khách, deal…" gõ `V15` → một dòng "#506 [THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một" · Thử Sale · Tổng hoá đơn 28.975.000 đ · Đã thu "—" · Còn nợ 28.975.000 đ · **Chưa tới hạn** 28.975.000 đ.
2. Bấm tên deal → thẻ #506 (pipeline Khách hàng, đang ở "Sản xuất", "Kết thúc 14/12/2026", Hạn thẻ 16/12/2026). Cột trái kéo xuống khối "BÁO GIÁ · HOÁ ĐƠN": BG-00045 v1 Chấp nhận · DH-00044 Mới · HD-00066 **Chưa thu** · Còn nợ 28.975.000 đ → "Mở" → hộp "Dòng hàng & báo giá": "Đợt thanh toán — Thanh toán 100% khi ký · hạn 16/12/2026 · 0 đ / 28.975.000 đ"; dòng chữ "Ghi khoản thu: mở hoá đơn."
3. Bấm "HD-00066" → trang hoá đơn: 3 dòng (Tủ bếp dưới 3,5 md × 3.000.000, CK 5% = 9.975.000; Máy hút mùi 8.000.000, CK 5% = 7.600.000; Bếp từ đôi 12.000.000, CK 5% = 11.400.000), Tổng 28.975.000 đ, Thuế 0 — tự tính **đúng**. "Hạn thanh toán: **21/12/2026**" (đợt hạn 16/12). Cuối trang mục "Khoản thu": "Chưa thu khoản nào." — **không có nút ghi thu** cho Thử Kế Toán (P0 chỉ cấp CRM "Xem").
4. 10:52 nhắn S nhờ ghi khoản thu 28.975.000 đ trên HD-00066 để K kiểm số chạy sang Phải thu / Công nợ / thẻ.

5. L2 (11:47) đi lại đúng đường "Xem hoá đơn và khoản đã thu của một deal" (Phải thu → gõ `V15-M1` → #506 → khối "BÁO GIÁ · HOÁ ĐƠN" → "Mở" → "HD-00066"): vẫn "Đã thu 0 đ · còn nợ 28.975.000 đ", "Chưa thu khoản nào.", vẫn không có nút ghi thu. Phải thu #506 vẫn "Đã thu —". Tới 11:48 S chưa ghi thu (S đang làm việc khác).

**Kết cục: Không thử được — thiếu quyền ghi thu.** Với quyền tạm P0 (CRM "Xem" + "Xem giá trị tiền"), Kế toán **xem được** đủ: hoá đơn đúng tiền, đợt 100%, Phải thu đúng (Chưa tới hạn 28.975.000). Nhưng **không ghi được khoản thu** — việc chính của Kế toán. Chưa kiểm được "số trên deal có cập nhật không".

- Chức năng: Kế toán → Phải thu; thẻ deal (khối Báo giá · Hoá đơn, hộp Dòng hàng & báo giá); trang hoá đơn.
- Chưa giải được:
  - **Chặn việc (với vai Kế toán):** ghi thu nằm ở trang hoá đơn trong CRM, cần quyền sửa CRM; trang Kế toán thì "Chỉ xem, không ghi tiền ở đây". Không có vai "Kế toán" mặc định (P cũng ghi ở `pm.md`). Kế toán muốn ghi thu phải được cấp quyền sửa CRM — rộng hơn cần.
  - **Nhỏ:** hạn hoá đơn (21/12) khác hạn đợt (16/12) — xem K2 L2.
- Đề xuất: thêm quyền riêng "Ghi khoản thu" (không kèm sửa báo giá / deal), gắn vào vai Kế toán; nút "Ghi thu" ngay trên dòng Phải thu. Phương án giữ như cũ: giữ ghi thu ở trang hoá đơn, chỉ thêm quyền riêng "Ghi khoản thu".
- Trao đổi: SendMessage S 10:52 (nhờ ghi thu); S báo hoá đơn lúc ~10:2x.

## K4 — Đơn mua từ yêu cầu vật tư X3 (M1 · L1 · 11:00, dở)

1. Mua hàng → "Yêu cầu chờ mua": có dòng **"[THỬ-V15-X] Ván MDF chống ẩm 17 mm · 6 tấm · 16/12/2026 · #47 [THỬ-V15-M1] … · Thử Sản Xuất"** (X3). Cũng có 2 dòng tự sinh từ báo giá M1: "Máy hút mùi (thử V15) — Thiết bị · Từ báo giá · Phụ kiện · Kính cong 70 cm · 1 cái · 21/12" và "Bếp từ đôi (thử V15) … 1 cái · 21/12" (#47, Thử Sale). Tủ bếp dưới (xưởng làm) không sinh yêu cầu — đúng.
2. Tick ván MDF → "Lập đơn mua (1)" → NCC `[THỬ-V11-K] NCC Gỗ A`, Kho `[THỬ-V9] Kho thử`, Đơn giá 450000 → Thành tiền 2.700.000 đ; dòng dưới tên hàng "Cho #47 [THỬ-V15-M1] …" → "Lưu nháp" → **DM-00012** Nháp.
3. Mở → "Gửi NCC" → mở lại "Đã gửi NCC" → "NCC đã xác nhận" → "NCC xác nhận".
4. 11:08 PM gốc nhắn chờ 15 phút (vừa áp lại 565→574). Dừng ở đây, chưa nhận hàng.
5. X báo (trao đổi qua SendMessage): thẻ SX #47 hiện Ván MDF **"Đã đặt · DM-00012 · NCC xác nhận"** → Xưởng thấy trạng thái mua. X thêm yêu cầu "[THỬ-V15-X] Nẹp nhôm chân tủ · 2 cây · cần 17/12/2026" cho lượt 2.
6. (11:25, hết giờ chờ) Mở DM-00012 → "Nhận hàng": hộp có chữ cam "1 dòng ngoài danh mục (không có mã hàng): ghi là đã nhận nhưng không vào kho." (yêu cầu của Xưởng là hàng gõ tay). Số phiếu giao `PG-THU-V15-03`, Số đạt **4** → "Lưu phiếu nhận" → mở lại: "Về một phần", Đã nhận 4 / Thiếu 2, "Nhận lần 1 · 14/12/2026 · Thử Kế Toán · [THỬ-V9] Kho thử · phiếu NCC PG-THU-V15-03 · … đạt 4".
7. "Đóng đơn còn thiếu…" → lý do `[THỬ-V15-K4] NCC Gỗ A hết ván 17 mm, 2 tấm còn lại mua nơi khác` → "Đóng đơn".
8. Tab "Yêu cầu chờ mua": dòng mới **"[THỬ-V15-X] Ván MDF chống ẩm 17 mm · Phần còn thiếu của đơn DM-00012 · 2 tấm · 16/12/2026 · #47 [THỬ-V15-M1] … · Thử Sản Xuất"** — đúng như câu hướng dẫn trong hộp đóng đơn. Yêu cầu thứ hai của X (`[THỬ-V15-X] Nẹp nhôm chân tủ · 2 cây · 17/12/2026 · #47`) cũng đã có.

**Kết cục: Đạt.** Lập đơn từ yêu cầu Xưởng, gửi, NCC xác nhận, nhận thiếu, đóng đơn còn thiếu; phần thiếu quay về chờ mua với đúng số và thẻ; Xưởng thấy "Đã đặt · DM-00012 · NCC xác nhận" trên thẻ SX #47.

- Chức năng: Mua hàng (Yêu cầu chờ mua → Lập đơn mua, Gửi NCC, NCC đã xác nhận, Nhận hàng, Đóng đơn còn thiếu); thẻ SX (phía X).
- Chưa giải được: **gây phiền:** yêu cầu vật tư của Xưởng là hàng gõ tay (không mã) → nhận về **không vào kho** → không xuất kho cho lệnh M1 được (nối với K5).
- Đề xuất: ô yêu cầu vật tư của Xưởng cho chọn hàng trong danh mục. Phương án giữ như cũ: khi nhận, cho Mua hàng "gắn mã hàng" cho dòng gõ tay.
- Trao đổi: X nhắn K (SendMessage) xác nhận thấy DM-00012 trên thẻ #47.

---

# Lượt 2 (sau khi người dùng áp lại 565→574, PM gốc báo 11:08)

## K2 — L2 (11:28)

- Kế toán → "Phải thu": CÒN NỢ 1,2 tỷ · ĐÃ QUÁ HẠN **196,3 tr** · DEAL CÒN NỢ 34 (thêm #506 M1 28.975.000 và #508 M5 31.350.000, cả hai "Chưa tới hạn"). Tổng cộng 1.740.657.400 / 557.896.520 / 1.182.760.880; 1–30 ngày 196.300.000; Chưa có hạn 361.801.880 — các dòng cũ **không đổi** (#292 vẫn 24 tr + 56 tr "Chưa có hạn", #308 60 tr "Chưa có hạn").
- CRM → "Công nợ": TỔNG TIỀN HOÁ ĐƠN 1.750.657.400 đ · CÒN NỢ 1.182.760.880 đ · **QUÁ HẠN 778.750.000 đ** · HOÁ ĐƠN CÒN NỢ 44. #292 vẫn "Quá hạn 02/12/2026 · 80.000.000 đ quá hạn".
- → Sau 565/566, **lệch vẫn y nguyên** (778,75 tr so với 196,3 tr). Còn nợ khớp; tổng hoá đơn vẫn lệch 10 tr.
- Thêm một chiều lệch mới với M1: đợt "Thanh toán 100% khi ký" hạn **16/12**, còn hoá đơn HD-00066 "Hạn thanh toán: **21/12/2026**". Từ 17/12 Kế toán sẽ báo #506 quá hạn, Công nợ thì tới 22/12 mới báo (chiều ngược với #292).

**Kết cục L2: Lỗi · gây phiền (gần chặn việc)** — giữ như L1.

## K6 — L2 (11:32–11:40): huỷ đơn nháp so với huỷ đơn đã gửi NCC

(Đi đúng đường "Lập đơn mua từ yêu cầu vật tư" và "Huỷ đơn mua" trong `duong/thu-mua-kho.md`. Dùng yêu cầu V15: "[THỬ-V15-X] Ván MDF chống ẩm 17 mm · Phần còn thiếu của đơn DM-00012 · 2 tấm · #47".)

1. Trang chủ → ô "Thu mua – Kho" → "Vào phân hệ" → "Mua hàng" mở sẵn tab "Yêu cầu chờ mua" → tick dòng ván 2 tấm → "Lập đơn mua (1)" (trang tự cuộn khi tick, nút ở đầu trang) → NCC `[THỬ-V11-K] NCC Gỗ B`, Kho `[THỬ-V9] Kho thử`, Đơn giá 460000 → 920.000 đ → "Lưu nháp" → **DM-00013** Nháp.
2. Mở DM-00013 (**Nháp**) → "Huỷ đơn mua…" → lý do → "Huỷ đơn" → DM-00013 "Huỷ". Tab "Yêu cầu chờ mua": dòng ván 2 tấm **quay lại** (vẫn "Phần còn thiếu của đơn DM-00012 · 2 tấm · 16/12/2026 · #47").
3. Lập lại đơn cho dòng đó → **DM-00014** → "Gửi NCC" → mở lại "Đã gửi NCC" → "Huỷ đơn mua…" → lý do → "Huỷ đơn". Tab "Yêu cầu chờ mua": dòng ván 2 tấm **mất** (không còn chỗ nào hiện).
4. 11:40 nhắn X (SendMessage) để gửi lại yêu cầu 2 tấm nếu M1 còn cần.

**Kết cục L2: Lỗi · gây phiền (gần chặn việc)** — sau 565→574 vẫn còn, nhưng **khoanh được**: chỉ huỷ đơn **đã gửi NCC** mới làm mất yêu cầu; huỷ đơn **nháp** thì yêu cầu quay lại đúng.

- Ghi chú: ở L1 K đã làm mất yêu cầu `[THỬ-CA2] Nhôm hệ 2 thanh` (#9, dữ liệu thử vòng cũ, ngoài nhóm V13–V15). Ở L2 làm mất 2 tấm ván V15 của M1 (đã báo X).
- Đề xuất: giữ như L1 (huỷ đơn đã gửi cũng trả dòng về chờ mua). Phương án giữ như cũ: hộp huỷ đơn đã gửi ghi rõ "Yêu cầu vật tư sẽ không quay lại — báo xưởng".

## K5 — L2 (11:36): tồn kho, kiểm kê tăng, sổ kho

1. Thanh trái Thu mua – Kho → "Kho" → tab "Tồn kho": ZZTEST-CT01 · 11 m · 1.358.586 đ · 14.944.444 đ.
2. "Kiểm kê" → Số thực tế 12, lý do `[THỬ-V15-K5-L2] đếm lại thấy đủ 12 m, lần trước đếm nhầm` → "Ghi điều chỉnh" → ~10 giây sau Tồn **12 m**, Giá trị 16.303.030 đ (giá BQ giữ nguyên — đúng).
3. Tab "Sổ kho": dòng mới "11:36 14/12/2026 · Điều chỉnh · **+1 m** · Kiểm kê: …". Dòng giảm lúc 10:30 vẫn ghi "**1 m**". → Điều chỉnh tăng có dấu "+", điều chỉnh giảm **không có dấu "−"** — xác nhận lỗi hiển thị (nhỏ, dễ đọc nhầm thành tăng).
4. Xuất kho cho M1: chưa làm được — hàng mua cho M1 (ván MDF) là hàng gõ tay, không vào kho; ô "Cho thẻ Sản xuất" lần thử L1 chỉ có #30.

**Kết cục K5 (cả hai lượt): Đạt một phần.** Nhập kho từ đơn mua, giá bình quân, kiểm kê tăng / giảm đúng số. Chưa xuất kho được cho lệnh M1 (thẻ SX M1 không có trong ô chọn; vật tư M1 không có mã nên không vào kho); dòng điều chỉnh giảm thiếu dấu trừ.

- Chưa giải được:
  - **Gây phiền:** ô "Cho thẻ Sản xuất" của hộp Xuất kho chỉ có #30 — không chọn được thẻ đang làm của V13 / V15 (như vòng 13).
  - **Gây phiền:** vật tư mua theo yêu cầu Xưởng không vào kho (hàng gõ tay).
  - **Nhỏ:** sổ kho: điều chỉnh giảm ghi "1 m" thay vì "−1 m".
  - **Môi trường:** lần đầu bấm "Xuất kho" tab treo > 40 giây (lúc CSDL nghẽn).
- Đề xuất: ô "Cho thẻ Sản xuất" liệt kê mọi thẻ SX chưa kết thúc của công ty (có ô tìm). Phương án giữ như cũ: ghi dưới ô "Chỉ hiện thẻ đã có vật tư trong kho" nếu đó là luật lọc.

## K3 — L2 (11:45): lãi gộp M1 sau khi có đơn mua

1. Kế toán → tab "Lãi gộp dự án" → ô "Tìm dự án, khách, sale…" gõ `V15` → hai dòng: #508 M5 (31.350.000 đ, Thiếu 4 nguồn) và **#506 M1: Doanh thu trước thuế 28.975.000 · Đặt xưởng — · Mua hàng 2.700.000 · Lãi gộp 26.275.000 · Tỷ lệ — · Tạm tính · Thiếu 3 nguồn**.
2. Mua hàng 2.700.000 = **tổng đặt** DM-00012 (6 tấm × 450.000). Nhưng DM-00012 đã "Đã đóng (thiếu)", mở đơn ghi "Giá trị thực nhận: **1.800.000 đ** (phần thiếu đã đóng)". → Lãi gộp M1 bị trừ thừa **900.000 đ** (đúng phải là 27.175.000).
3. Cột "Tỷ lệ" để "—" dù đã có số lãi gộp (26.275.000 / 28.975.000 ≈ 90,7%) — có lẽ cố ý khi còn "Tạm tính"; không có chữ giải thích.

**Kết cục K3 (gộp hai lượt): Đạt một phần.** Doanh thu đúng; mua hàng chạy sang lãi gộp ngay khi có đơn (tốt); nhưng lấy giá trị đặt chứ không lấy giá trị thực nhận của đơn đã đóng thiếu.

- Chưa giải được: **gây phiền:** lãi gộp trừ theo giá trị đặt của đơn đã đóng thiếu (lệch 900.000 đ ở M1). **Nhỏ:** "Tỷ lệ" trống khi tạm tính, không có chú thích.
- Đề xuất: đơn "Đã đóng (thiếu)" thì Mua hàng = Giá trị thực nhận; đơn đang mở thì giá trị đặt, kèm chữ nhỏ "đặt". Phương án giữ như cũ: rê chuột vào số Mua hàng hiện "đặt 2.700.000 · đã nhận 1.800.000".


## K6 — sửa kết luận sau tin của X (11:55)

X nhắn (SendMessage): 2 tấm ván **không mất phía xưởng**. Thẻ SX #47 giữ dòng "2 tấm · Tạm dừng" kèm nút "Mua tiếp". Chuông xưởng: 11:26 "Đơn mua DM-00012 đã đóng còn thiếu … phần chưa về … trở lại "Chờ mua""; 11:33 "… đã đặt mua — đơn DM-00014"; 11:34 "Đơn mua DM-00014 đã huỷ … chuyển "Tạm dừng". Vẫn cần thì bấm "Mua tiếp", không cần thì huỷ yêu cầu." Không có tin nào về DM-00013 (huỷ nháp). 11:35 X bấm "Mua tiếp".
K kiểm lại (11:57): Mua hàng → "Yêu cầu chờ mua" có lại dòng "[THỬ-V15-X] Ván MDF chống ẩm 17 mm · 2 tấm".

**Kết cục K6 sửa thành: Đạt một phần.** Huỷ đơn đã gửi NCC không làm mất yêu cầu mà đẩy về xưởng quyết ("Tạm dừng" + chuông) — hợp lý vì NCC đã biết đơn. Yêu cầu `[THỬ-CA2] Nhôm hệ 2 thanh` (#9) ở L1 chắc cũng đang "Tạm dừng" trên thẻ #9, không mất.
- Chưa giải được:
  - **Gây phiền:** bên Thu mua không có chỗ nào thấy dòng "Tạm dừng"; hộp "Huỷ đơn mua…" không báo trước "yêu cầu sẽ chuyển Tạm dừng, xưởng quyết mua tiếp". Mua hàng tưởng yêu cầu đã mất (K đã tưởng vậy ở L1 và vòng 13).
  - **Nhỏ (phía X):** dòng gốc trên thẻ #47 ghi "6 tấm · Đã về · DM-00012 Đã đóng (thiếu)" dù chỉ về 4 tấm.
- Đề xuất: hộp huỷ đơn đã gửi thêm câu "Các yêu cầu vật tư sẽ chuyển Tạm dừng, xưởng được báo để mua tiếp hoặc huỷ"; tab "Yêu cầu chờ mua" có bộ lọc / nhóm "Tạm dừng (chờ xưởng)". Phương án giữ như cũ: chỉ thêm câu báo trong hộp huỷ.

---

# Lượt 3 (sau khi áp lại 566, PM gốc nhắn)

Quyền tạm P0 **đã trả**: Thử Kế Toán chỉ còn quyền theo vai "Nhân viên". Không xin thêm quyền.

## K2 — L3

1. Kế toán → tab "Phải thu": CÒN NỢ **37 tr** · ĐÃ QUÁ HẠN **20 tr** · QUÁ HẠN TRÊN 90 NGÀY 0 · DEAL CÒN NỢ 2. Ba dòng, đều do Thử Kế Toán phụ trách:
   - #336: Tổng HĐ 50.000.000 · Đã thu 15.000.000 · Còn nợ 35.000.000 = Chưa tới hạn 15.000.000 + **1–30 ngày 20.000.000**.
   - #369: 20.000.000 · 8.000.000 · 12.000.000 = **Chưa có hạn 12.000.000**.
   - #278: 90.000.000 · 100.000.000 · -10.000.000 (trả dư).
   - Tổng cộng 160.000.000 / 123.000.000 / 37.000.000. Tab "Việc cần làm" (1): đợt quá hạn #336 20.000.000 đ.
2. CRM → "Công nợ": TỔNG TIỀN HOÁ ĐƠN **60.000.000 đ** · CÒN NỢ **37.000.000 đ** · QUÁ HẠN **20.000.000 đ** · HOÁ ĐƠN CÒN NỢ 4 · "Cộng 3 deal · 6 hoá đơn". Cùng 3 deal:
   - #336: "Quá hạn 25/11/2026 · 20.000.000 đ quá hạn".
   - #369: Hạn TT sớm nhất **14/12/2026** (hôm nay); mở dòng: HD-00045 · 07/12/2026 · "Thu một phần" · hạn 14/12/2026 · còn 12.000.000.
   - #278: Tổng tiền -10.000.000 (mở dòng: HD-00004 -20.000.000 "Đã thu đủ", HD-00003 10.000.000 "Chưa thu", cả hai hạn "—").

**Hai số mới: Công nợ 20.000.000 đ — Kế toán 20.000.000 đ → khớp** (trên phạm vi 3 deal mình phụ trách).

- Hai trang giờ **cùng phạm vi** "deal của tôi" (vòng 13 trước P0: Công nợ thấy cả công ty, Kế toán chỉ thấy 3 deal) — tốt hơn.
- **Không kết luận được cho cả công ty**: các đợt từng lệch (#292 80 tr so với 24 tr; #308 60 tr so với 0; #297, #302, #300… "quá hạn 05/12" so với "Chưa tới hạn") không còn nằm trong phạm vi xem.
- Còn một chỗ sẽ lệch, thấy được ngay trong 3 deal: **#369** — đợt còn lại "Chưa có hạn" (Kế toán) nhưng hoá đơn HD-00045 hạn 14/12. Từ **15/12**, nếu Công nợ vẫn theo hạn hoá đơn, Công nợ sẽ báo 32 tr quá hạn còn Kế toán 20 tr. Cần xem lại sáng 15/12.
- Phụ: TỔNG TIỀN HOÁ ĐƠN lệch **100.000.000 đ** (Công nợ 60 tr — Phải thu 160 tr): ở #278 Công nợ cộng cả hoá đơn âm HD-00004 (-20 tr) thành -10 tr, Phải thu ghi 90 tr tổng / 100 tr đã thu. Còn nợ hai trang khớp (37 tr).

**Kết cục L3: Đạt một phần** — trên phạm vi xem được, quá hạn hai trang khớp (20 tr); chưa chứng minh được đã hết lệch cho cả công ty (cần một tài khoản xem tiền toàn công ty, hoặc thử lại #369 ngày 15/12). Kết cục chung của K2 vẫn để **Lỗi** tới khi so lại được toàn công ty.
