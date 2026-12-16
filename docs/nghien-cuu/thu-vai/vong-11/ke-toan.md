# Vòng 11 — Kế toán (Thử Kế Toán, `ketoan.localhost:5174`)

Lượt 1, 10/12/2026, giờ theo máy. Chỉ bấm giao diện (Claude in Chrome, tab riêng).

## Khởi động

- ~14:19 máy chủ dev tắt (5174, 4001 không trả lời). Báo PM; PM bật lại ~14:20.
- Mở trang lần đầu: thanh bên chỉ có Nhân sự, Kế toán, Hệ thống (quyền tạm vòng 10 đã thu hồi). Nhờ PM cấp lại như vòng 9/10 (P0 thêm, ~14:22). Sau tải lại có CRM, Thu mua – Kho.
- Tải trang chậm lúc 5 vai cùng dùng: màn "Đang mở QLCV2…" 8–10 giây.
- Dữ liệu thử của Kế toán (tạo mới, tên có `[THỬ-V11-K]`): NCC `[THỬ-V11-K] NCC Gỗ A`, `[THỬ-V11-K] NCC Gỗ B`; đơn mua DM-00004, DM-00005, DM-00006. Hàng dùng mã thử có sẵn `ZZTEST-CT01` (danh mục chỉ có mã này), kho `[THỬ-V9] Kho thử`.
- Tồn gốc ZZTEST-CT01 trước khi thử: **2 m**, giá BQ 100.000 đ, giá trị 200.000 đ.

## K3 — Đơn mua nhầm nhà cung cấp, nhầm giá

**Diễn biến.** Mua hàng → Đơn mua → "Đơn mua mới". Chọn nhầm NCC Gỗ A (đúng là B), ZZTEST-CT01 10 m, đơn giá gõ thừa số 0: 15.000.000 (đúng 1.500.000) → tổng 150 tr. "Lưu nháp" → DM-00004 Nháp.
- Ở **Nháp**: mở lại thì mọi ô sửa được (NCC, kho, dòng, giá, ghi chú) và có "Huỷ đơn mua…". Sửa ở bước này là đủ.
- Cố ý bấm "Gửi NCC" khi chưa phát hiện nhầm: **không hỏi lại**, không cảnh báo 150 tr. Đơn thành "Đã gửi NCC".
- Mở lại: NCC, dòng, giá **khoá**. Chỉ còn "Đổi" hẹn giao, "NCC đã xác nhận", "Nhận hàng", "Huỷ đơn mua…".
- "Huỷ đơn mua…" mở ô "Lý do huỷ" (bắt buộc, nút mờ khi trống). Ghi lý do → "Huỷ đơn" → DM-00004 "Huỷ".
- Lập lại đơn đúng bằng tay (NCC B, 1.500.000, 15 tr) → DM-00005.

**Mức kết cục: Tự sửa** (huỷ + lập lại). Nháp thì sửa thẳng.

- Dấu vết: đầu đơn ghi đỏ "Lý do huỷ: …"; đơn huỷ vẫn ở danh sách, đọc lại được. **Không ghi ai huỷ, lúc nào** (chỉ "Lập bởi Thử Kế Toán · 10/12/2026").
- Ai được báo: không thấy báo ai (đơn đặt thẳng, không gắn yêu cầu / thẻ). NCC thật không có kênh báo trên hệ thống; Kế toán phải tự gọi NCC A rút đơn.
- Dữ liệu đi kèm: đơn huỷ không ảnh hưởng tồn kho (chưa nhận). Danh sách vẫn hiện tổng 150.000.000 đ ở dòng "Huỷ", không gạch ngang.
- Chỗ chưa giải được:
  - **Gây phiền:** sau "Gửi NCC" không sửa được giá / NCC, kể cả khi NCC chưa xác nhận. Phải huỷ và gõ lại toàn bộ đơn; không có nút "Lập lại từ đơn này" (nhân bản).
  - **Gây phiền:** ô đơn giá không có dấu chấm nghìn khi gõ (15000000), khó thấy thừa số 0; không cảnh báo khi đơn giá lệch xa giá BQ trong kho (100.000 đ) hoặc tổng tăng vọt. "Gửi NCC" không hỏi lại.
  - **Nhỏ:** đơn huỷ không ghi người huỷ / giờ huỷ; dòng "Huỷ" ở danh sách vẫn hiện tổng tiền như đơn sống.
  - Tín hiệu tốt: huỷ bắt lý do, đơn huỷ còn lưu; Nháp sửa thoải mái. Ô đơn giá vòng 10 bị dính số 0 — lần này bấm ba lần (bôi đen) rồi gõ thì đúng; chưa thử bấm một lần.
- Đề xuất: (1) ô tiền hiện dấu chấm nghìn khi gõ; (2) "Gửi NCC" hỏi lại kèm tổng tiền, cảnh báo khi đơn giá gấp ≥ 5 lần giá BQ; (3) nút "Lập lại từ đơn này" ở đơn huỷ; (4) ghi "Huỷ bởi … lúc …". Phương án giữ như cũ: giữ khoá sau gửi, chỉ thêm hỏi lại khi gửi.

## K2 — Phiếu nhận hàng nhầm số lượng

**Diễn biến.** DM-00005 "Gửi NCC" → "Nhận hàng". Hộp tự điền Số đạt = 10. NCC giao thật 6 m, Kế toán **gõ nhầm 9**, số phiếu PG-V11-K-01, ghi chú → "Lưu phiếu nhận". DM-00005 "Về một phần", đã nhận 9 / thiếu 1. Tồn kho 2 → **11 m**, giá BQ 1.245.455 đ, giá trị 13,7 tr. Sổ kho: "Nhập 9 m DM-00005".

Tìm cách sửa:
1. Mở lại DM-00005: lịch sử "Nhận lần 1 … đạt 9" **không có nút sửa / đảo / xoá**. "Huỷ đơn mua…" **biến mất** khi đã nhận. Còn: Đổi hẹn giao, "Đóng đơn còn thiếu…", "Nhận hàng".
2. "Nhận hàng" lần 2 với Số đạt **−3**: bị chặn, báo **"Array must contain at least 1 element(s)"** (lỗi kỹ thuật tiếng Anh, người dùng không hiểu).
3. Kho → Tồn kho → "Kiểm kê": số đang ghi 11, nhập số thực 8, lý do (bắt buộc), ghi chú "Sổ kho không sửa được — chênh lệch ghi thành một dòng điều chỉnh" → "Ghi điều chỉnh". Tồn **8 m** (đúng 2 + 6). Giá BQ giữ 1.245.455 → giá trị 9.963.636 đ (đúng ra 200.000 + 9.000.000 = 9,2 tr).
4. NCC giao bù 4 m: "Nhận hàng" 4 trên DM-00005 bị chặn **"Nhận quá số lượng đặt ở dòng 'Tủ bếp dưới (thử chứng từ)'"** (đơn tin đã nhận 9, chỉ cho thêm 1). Đi vòng: đóng DM-00005 (xem K4), lập đơn mới DM-00006 4 m · 1.500.000 → gửi → nhận 4 → "Đã về đủ". Tồn **12 m** (đúng 2 + 10), giá trị 15.963.636 đ (đúng 15,2 tr).

**Mức kết cục:**
- Tồn kho (số lượng): **Tự sửa** bằng Kiểm kê, có lý do.
- Phiếu nhận / đơn mua: **Bế tắc** — không ai sửa được trên giao diện (không có nút đảo phiếu nhận; huỷ đơn mất sau khi nhận). Đơn DM-00005 mãi ghi "đã nhận 9", giá trị thực nhận 13,5 tr.

- Dấu vết: phiếu nhận có người, giờ, số phiếu NCC, ghi chú; dòng kiểm kê có người, giờ, lý do. Nhưng:
  - Sổ kho dòng kiểm kê ghi **"Điều chỉnh 3 m"** không dấu trừ, dù là giảm 3 (dòng xuất ghi "−1 m"). Đọc sổ dễ hiểu là tăng 3.
  - Dòng kiểm kê **không gắn đơn DM-00005** (cột "Cho thẻ / đơn mua" trống); chỉ nối được nhờ chữ trong lý do.
- Ai được báo: không ai. Đơn đặt thẳng không có thẻ; nếu đơn sinh từ yêu cầu vật tư, xưởng sẽ thấy "đã nhận 9" (sai) trên thẻ SX.
- Dữ liệu đi kèm (tiền):
  - Giá trị kho lệch **+763.636 đ** (Kiểm kê trừ theo giá BQ đã bị kéo bởi phiếu nhầm, không theo giá phiếu nhầm).
  - Tiền phải trả NCC theo sổ: DM-00005 13,5 tr + DM-00006 6 tr = **19,5 tr**, thực nhận 10 m = **15 tr** → nếu trả NCC theo "giá trị thực nhận", **trả thừa 4,5 tr**.
- Chỗ chưa giải được:
  - **Chặn việc:** không đảo / sửa được phiếu nhận nhầm. Đơn mua sai vĩnh viễn; nhận bù bị chặn vì "quá số đặt"; tiền NCC theo đơn sai.
  - **Gây phiền:** lỗi "Array must contain at least 1 element(s)" khi nhập số âm (nên báo "Số đạt phải lớn hơn 0; nhận nhầm thì dùng …").
  - **Gây phiền:** Sổ kho dòng điều chỉnh giảm không có dấu trừ.
  - **Nhỏ:** kiểm kê không chọn được đơn / phiếu liên quan; giá trị kho lệch nhỏ sau kiểm kê.
- Đề xuất: nút "Đảo phiếu nhận" trên từng lần nhận (bắt lý do, ghi dòng âm vào Sổ kho có gắn đơn, trả "đã nhận" về đúng, giá BQ tính lại) — giống "Đảo khoản thu" bên hoá đơn. Phương án giữ như cũ: giữ Kiểm kê làm đường vòng, nhưng thêm ô "Liên quan đơn mua" và hiện dấu ± ở Sổ kho; đơn mua có ô "Ghi chú điều chỉnh" để Kế toán ghi số thật.

## K4 — Đóng đơn mua còn thiếu nhầm (562)

**Diễn biến.** DM-00005 (đã nhận 9 / thiếu 1, NCC vẫn còn giao) → "Đóng đơn còn thiếu…" → ô lý do (bắt buộc) + dòng nhắc "Phần chưa về của từng vật tư trở lại Chờ mua; xưởng và người yêu cầu được báo." → ghi "K4: bấm nhầm, NCC vẫn còn giao" → "Đóng đơn". DM-00005 "Đã đóng (thiếu)".
- Mở lại: đầu đơn ghi "Đóng còn thiếu lúc 14:34 10/12/2026: K4: bấm nhầm…", thêm "Giá trị thực nhận: 13.500.000 đ (phần thiếu đã đóng)". Nút chỉ còn **In, Đóng**. **Không có "Mở lại đơn"**, không nhận hàng được nữa.
- Tab "Yêu cầu chờ mua": **không có dòng nào quay về** cho DM-00005 (đơn đặt thẳng, không từ yêu cầu). Đơn sinh từ yêu cầu thì có quay về: danh sách đang có "Phần còn thiếu của đơn DM-00001" (vòng 9), lập đơn mới từ đó được.
- Đường vòng: lập đơn mới cho phần NCC giao tiếp (DM-00006, xem K2).

**Mức kết cục: Bế tắc** cho việc mở lại đơn (không ai mở lại được trên giao diện). Việc nhận phần giao sau: **Tự sửa bằng đường vòng** (đơn mới; với đơn từ yêu cầu thì lập từ dòng "Phần còn thiếu").

- Dấu vết: tốt — giờ đóng + lý do ở đầu đơn. Không ghi người đóng (chỉ suy ra).
- Ai được báo: theo dòng nhắc, xưởng và người yêu cầu được báo khi đơn có yêu cầu; đơn đặt thẳng thì không ai. Kế toán không thấy tin nào ở chuông của mình.
- Dữ liệu đi kèm: hàng giao sau phải ghi ở đơn khác → một lần giao của NCC nằm ở hai đơn (DM-00005 + DM-00006); đối chiếu công nợ NCC khó. Đơn đặt thẳng: phần thiếu mất khỏi mọi danh sách theo dõi (không vào Chờ mua, không còn ở "Chờ nhận hàng").
- Chỗ chưa giải được:
  - **Gây phiền:** không "Mở lại đơn" sau khi đóng thiếu nhầm; phải lập đơn mới, gõ lại giá.
  - **Gây phiền:** đơn đặt thẳng đóng thiếu thì phần thiếu biến mất, không có chỗ nhắc "còn 1 m chưa về".
  - **Nhỏ:** không ghi người đóng.
- Đề xuất: nút "Mở lại đơn" trong vài ngày sau khi đóng (bắt lý do, chỉ khi phần thiếu chưa được lập đơn khác); đơn đặt thẳng đóng thiếu thì tạo dòng Chờ mua "Phần còn thiếu của đơn …" như đơn từ yêu cầu. Phương án giữ như cũ: không mở lại, nhưng hộp đóng đơn hỏi lại "NCC còn giao không?" và nói rõ "đóng rồi không mở lại được".

## K1 — Phiếu thu nhầm số tiền / nhầm deal / nhầm đợt

**Chuẩn bị.** Nhờ Sale dựng 2 deal (SendMessage, vì Kế toán chưa có thẻ nào để bình luận): #424 `[THỬ-V11-K] Tủ bếp — anh Thử K1` (HD-00054 20 tr, đợt Đặt cọc 10 · Sau lắp 10) và #425 `[THỬ-V11-K] Tủ áo — chị Thử K1b` (HD-00055 20 tr; deal còn ở cột "Deal mới" nhưng đã có hoá đơn). Mốc Phải thu: mỗi deal 20 / 0 / 20 tr.

**Diễn biến.**
1. Kế toán mở HD-00054 (từ khối "Báo giá · Hoá đơn" → "Mở" → số HD): trang in + mục "Khoản thu" chỉ đọc. **Vẫn không có nút ghi thu / đảo** cho Kế toán (như vòng 9, 10). Khối trên thẻ ghi "Ghi khoản thu: mở hoá đơn" — nhưng mở ra không ghi được.
2. Viết bình luận #424 (15:19, @ Thử Sale chọn từ danh sách) nhờ Sale bấm hộ 3 kiểu nhầm. Sale làm, báo lại 15:39 (bình luận + SendMessage):
   - **Nhầm số:** gõ 100 tr vào đợt cọc → **chặn ngay** ở ô số tiền: "Không thu quá số còn nợ 20.000.000 đ" (mới so với vòng 10). Gõ 15 tr vào đợt cọc 10 tr → **ghi được, không cảnh báo vượt đợt**. Đảo (nút ↶, hộp "Đảo khoản thu", lý do bắt buộc) → dòng gốc gạch ngang "Đã đảo" + dòng −15 tr. Ghi lại 10 tr.
   - **Nhầm deal:** ghi 10 tr "Sau lắp của K1" lên HD-00055 → **không có nút chuyển khoản thu sang hoá đơn / deal khác**; chỉ đảo bên #425 rồi ghi lại bên HD-00054. Khi ghi lại, máy hỏi "Deal đã có khoản thu 10 tr… vẫn ghi thêm?" (chặn trùng nhẹ, tốt).
   - **Nhầm đợt:** ghi 10 tr vào "Sau lắp" thay "Đặt cọc" trên HD-00055 → **không có nút đổi đợt**; đảo + ghi lại.
   - Sale: mỗi lần ghi màn không tự làm mới, phải tải lại.
3. Kế toán đối chiếu (15:4x):
   - HD-00054: Khoản thu 15 tr (gạch, "Đã đảo") · −15 tr "Đảo · …lý do" · 10 tr cọc · 10 tr "Sau lắp (chuyển từ HD-00055 đã đảo)". **Đã thu 20 tr, còn 0**, nhãn "Đã thu đủ".
   - HD-00055: 10 tr (gạch) · −10 tr · 10 tr (gạch) · −10 tr · 10 tr. **Đã thu 10 tr, còn 10 tr**, nhãn "Thu một phần".
   - Thẻ #425, khối Đợt thanh toán: Đặt cọc **10/10**, Sau lắp **0/10** → đợt về đúng sau đảo. Danh sách thu trên thẻ có ghi đợt từng dòng ("HD-00055 · Đặt cọc", "· Sau lắp").
   - Kế toán → Phải thu: **#424 biến khỏi danh sách** (nợ 0), **#425 20 / 10 / 10 tr**. Khớp. Cả hai vẫn ở cột "Chưa có hạn" dù HD có hạn 17/12 (lặp vòng 10).

**Mức kết cục: Nhờ vai khác** — Sale (người phụ trách deal) sửa được: mỗi lần nhầm = 2 bước (Đảo có lý do + ghi lại). Kế toán không tự sửa được.

- Dấu vết: sổ khoản thu giữ dòng gốc (gạch ngang) + dòng âm có lý do; không xoá. Nhưng:
  - **Không ghi ai ghi / ai đảo, không ghi giờ** (chỉ ngày 10/12/2026). Tab Lịch sử của thẻ không có dòng nào về thu tiền / đảo (chỉ chuyển cột, sửa thông tin).
  - Trang hoá đơn **không hiện đợt** của từng khoản thu; phải sang khối trên thẻ mới thấy.
- Ai được báo: không ai tự động. Kế toán chỉ biết nhờ bình luận + SendMessage của Sale. Chuông lần này **có tin @ ở đầu danh sách** (15:04, 15:15), bấm mở đúng thẻ — tốt hơn vòng 10.
- Dữ liệu đi kèm: công nợ, đợt, Phải thu đều về đúng sau đảo. Không thấy lệch.
- Chỗ chưa giải được:
  - **Chặn việc (lặp vòng 9, 10):** Kế toán — người giữ sổ thu — không ghi thu, không đảo được; mọi lần sửa nhầm phải nhờ Sale phụ trách deal. Sale nghỉ / bận thì kẹt.
  - **Gây phiền:** ghi thu vượt đợt (15 tr vào đợt 10 tr) không cảnh báo; chỉ chặn khi vượt tổng nợ hoá đơn.
  - **Gây phiền:** nhầm deal / nhầm đợt không có nút "chuyển" hay "đổi đợt"; luôn phải đảo + gõ lại (2 dòng rác mỗi lần nhầm; HD-00055 có 5 dòng cho 1 khoản thu thật).
  - **Gây phiền:** sổ khoản thu không ghi người và giờ; không có nhật ký ở thẻ.
  - **Nhỏ:** màn không tự làm mới sau ghi (Sale ghi).
  - Tín hiệu tốt: chặn thu quá tổng nợ; hỏi lại khi ghi thêm lúc deal đã có khoản thu; đảo bắt lý do, giữ dòng gốc; đợt và công nợ tự về đúng.
- Đề xuất: (1) mở "Ghi khoản thu" và "Đảo" cho vai Kế toán (trình anh Hùng, như đề xuất vòng 9–10); (2) cảnh báo khi số thu > phần còn thiếu của đợt; (3) nút "Chuyển sang đợt khác" / "Chuyển sang hoá đơn khác" (bên trong vẫn ghi đảo + ghi mới, có lý do); (4) mỗi dòng thu ghi "bởi … lúc hh:mm" và đổ vào tab Lịch sử thẻ. Phương án giữ như cũ: giữ đảo + ghi lại, chỉ thêm người / giờ trên dòng.
- Trao đổi: bình luận #424 15:04 (Sale → K, @, tới bằng chuông + SendMessage), 15:19 (K → S, @ chọn từ danh sách, SendMessage đánh thức), 15:39 (S → K, chuông + SendMessage).

## Phối hợp L3 — Đội lắp nghiệm thu nhầm #422 rồi mở lại: tiền có bị tính sai không

**Diễn biến.** Đội lắp nhắn (SendMessage, không qua bình luận): Lắp đặt #3 của deal #422 `[THỬ-V11-L]` nghiệm thu nhầm 15:47, mở lại 15:48. Kế toán xem lúc ~16:0x:
- CRM tìm "#422" / "THỬ-V11-L" ở ô tìm trên cùng: **không ra gì**, danh sách CRM báo "Máy chủ đang bận, chưa tải xong". Vào được thẻ qua Kế toán → Việc cần làm → "Deal đã chốt chưa có hoá đơn" → #422.
- Thẻ #422: cột Sản xuất (pipeline Khách hàng), BG-00034, DH-00034 20 tr, **chưa có hoá đơn**. Đợt: Đặt cọc 0/10 tr, Sau lắp 0/10 tr (không có đợt "sau nghiệm thu"; đợt không hiện hạn). Công nợ 0.
- Phải thu: không có #422. Việc cần làm "Lắp xong chưa thu đủ" = 0.

**Kết cục:** tiền không bị tính sai, vì deal chưa có hoá đơn. Kế toán không thấy được trạng thái trong một phút 15:47–15:48 nên không kiểm được có tin nhắc thu nào bắn ra lúc đó không.
- Chỗ chưa giải được:
  - **Gây phiền:** deal lắp xong nhưng chưa có hoá đơn thì khối "Lắp xong chưa thu đủ" có báo không — chưa kiểm được (cần thẻ nghiệm thu thật mà chưa lập hoá đơn). Nếu không báo thì đợt "Sau lắp" 10 tr dễ bị quên.
  - **Nhỏ:** ô tìm trên cùng không ra kết quả khi máy chủ bận, không báo lỗi.
- Trao đổi: trả lời Đội lắp bằng SendMessage một câu.

## Tổng kết Kế toán vòng 11 (lượt 1)

| # | Tình huống | Mức | Chỗ kẹt chính |
|---|---|---|---|
| K1 | Phiếu thu nhầm số / deal / đợt | **Nhờ vai khác** (Sale, 2 bước mỗi lần) | Kế toán không có nút ghi thu / đảo (chặn việc, lặp) |
| K2 | Phiếu nhận nhầm số lượng | **Bế tắc** (phiếu nhận, đơn mua) · Tự sửa tồn bằng Kiểm kê | Không đảo phiếu nhận; nhận bù bị chặn "quá số đặt"; sổ mua 19,5 tr / thực 15 tr |
| K3 | Đơn mua nhầm NCC / giá | **Tự sửa** (huỷ có lý do + lập lại) | Sau "Gửi NCC" không sửa được; không có "lập lại từ đơn này" |
| K4 | Đóng đơn còn thiếu nhầm | **Bế tắc** (mở lại đơn) · Tự sửa bằng đơn mới | Không có "Mở lại đơn"; đơn đặt thẳng thì phần thiếu biến mất |

Theo mức: Tự sửa 1 (K3) · Nhờ vai khác 1 (K1) · Chỉ quản trị 0 · Bế tắc 2 (K2, K4).
Chặn việc: 2 (K1 không ghi thu / đảo; K2 không đảo phiếu nhận). Rủi ro tiền: K2 có thể trả thừa NCC 4,5 tr nếu trả theo sổ đơn mua.

Lỗi hiển thị gặp thêm: "Array must contain at least 1 element(s)" (K2), Sổ kho dòng điều chỉnh giảm không có dấu trừ (K2), cột "Chưa có hạn" bỏ qua hạn hoá đơn (K1, lặp vòng 10), trang tải 20–30 giây lúc 5 vai cùng chạy.

Dữ liệu thử Kế toán để lại: NCC `[THỬ-V11-K] NCC Gỗ A / B`; DM-00004 (Huỷ), DM-00005 (Đã đóng thiếu), DM-00006 (Đã về đủ); tồn ZZTEST-CT01 từ 2 → 12 m (+ một dòng kiểm kê −3). Quyền tạm P0: PM thu hồi cuối vòng.
