# ADR-0003: Sản xuất — xưởng bán cho công ty lắp, lịch tính lùi từ ngày lắp, công suất và nhịp đều

- **Trạng thái:** kiến trúc đội AI đề xuất 22–23/11/2026; một số câu anh Hùng đã trả lời (mục 2). **Phần Sản xuất CHƯA xây.** ADR này là chuẩn
  để sửa đặc tả; không cấp quyền xây, chạy migration hay deploy. Phần hai xưởng (mục 10) chưa soát; ví dụ số chưa chạy test máy.
- **Đặc tả:** `docs/modules/san-xuat.md` v0.2 (anh gửi 23/11; **chưa có trên `main`**; "bản nháp, chưa duyệt"). Việc tiếp: sửa thành **v0.3** cho khớp
  ADR này, giải chỗ lệch ở mục 9, rồi trình anh duyệt. **[ANH 23/11] Trước khi duyệt: không xây thêm phần Sản xuất ở QLCV-2; số "còn N chỗ" không tới PM thật.**
- **Nguồn:** sổ đội AI (không có trong repo): ADR-QLCV2-03 bản 2, mục K bản 3.3, mục K.15 bản 3.4; sổ quyết định của anh. Trong repo:
  `docs/adr/0001-nen-xay-qlcv2.md`, `docs/adr/0002-xuong-main1-tu-tuong-main2.md` (Móng → Phòng → Nội quy), `docs/14-mong.md` (K15, K17, K18).
- **Nhãn:** **[ANH ngày]** lời anh · **[PM]** PM chọn theo tứ hợp, anh đổi được · **[ĐỀ XUẤT]** duyệt cùng đặc tả · **[CHỜ ANH]** chưa chốt · **thay cho** = cũ hết hiệu lực.
- **Từ ngữ:** ĐĐX = Đơn đặt xưởng. Công ty lắp = công ty tư vấn–lắp đặt (bên mua); công ty xưởng = công ty sản xuất (bên bán). Quản đốc = người điều hành
  một xưởng (v0.2 gọi "quản lý sản xuất"). Buổi = nửa ngày làm việc. Công = một người làm một ngày làm việc đủ. Khâu nghẽn = công đoạn chậm nhất.

## 1. Lời anh (rút gọn)

- **22/11:** "công ty sản xuất bán cho công ty tư vấn và lắp đặt. nên giá bán của sản xuát là giá vốn của công ty tư vấn, lắp đặt." PM biết tiến độ
  xưởng; xưởng thấy bản vẽ, bản đặt hàng, mô tả, ảnh công trình; quản lý xưởng thấy tổng quan đơn, công đoạn, việc phát sinh; mỗi người thấy việc của mình;
  đo để biết chậm ở vị trí nào, việc nào mà chấm KPI; đơn nhiều thì "báo lên cho các PM để gia hạn"; PM đặt hay đổi ngày lắp thì lịch tự tính lại.
- **22/11:** "về bản chất công xuất của xưởng nó có giới hạn cung như ăn cơm mỗi ngày ăn 3 chén cố gắng ăn được 4 chén. vậy làm sao nhịp độ sản xuất đều việc mới là gốc."
  Anh hỏi thêm: làm sao để PM biết công suất xưởng mà hẹn khách dài hay ngắn ngày, để đều việc.
- **23/11:** hệ sinh thái có 2 xưởng, một làm tủ bếp nhôm, một làm tủ bếp inox; hai xưởng là "Hai công ty riêng".

## 2. Câu anh đã trả lời

| Việc | Anh trả lời | Hệ quả |
|---|---|---|
| Giá nội bộ ai đặt | [PM theo tứ hợp, anh giao 22/11] → giữ mặc định | Mỗi công ty xưởng giữ bảng giá; không thêm người duyệt (3.2) |
| Ví dụ 7 ngày: thùng có chờ chuẩn bị vật tư? | [PM theo tứ hợp, anh giao 22/11] → không chờ | Tổng 7 ngày (chờ thì 9); xưởng sửa mẫu nếu thực tế khác |
| Bỏ nút tự gia hạn lệnh của quản đốc | [PM theo tứ hợp, anh giao 22/11] → bỏ, theo lời anh "báo lên cho các PM để gia hạn" | Đơn nhiều thì "Báo PM" (mục 6). Thay cho phần xưởng của luật "PM chốt 22/11 13:15" |
| Thứ Bảy | [PM theo tứ hợp, anh giao 22/11] → theo bảng công (Thứ Bảy nửa ngày). **[ANH 23/11] xưởng nhôm làm cả thứ Bảy** | Lịch theo từng công ty xưởng: nhôm T2–T7 cả ngày; inox theo bảng công. Ví dụ số dùng lịch thử T2–T7 cả ngày |
| Hai xưởng: một hay hai công ty | [ANH 23/11] "Hai công ty riêng" | Mục 10. Thay cho "xưởng là đơn vị thuộc một công ty sản xuất" |
| Bên vận chuyển | [ANH 23/11] đơn vị ngoài; hàng hư khi vận chuyển tính cho bên vận chuyển | Không tính cho xưởng hay công ty lắp. v0.2 đề xuất lệnh giao không ghi SĐT khách (phần Vận chuyển – Lắp đặt) |
| Nền xây | [ANH 23/11] QLCV-2 | `docs/adr/0001-nen-xay-qlcv2.md` |

Bốn dòng đầu: anh trả lời "theo tứ hợp nhé" (22/11), tức giao PM chấm tứ hợp rồi tự quyết. Đó là quyết định của PM, anh đổi được.

Bảng "Anh đã chốt ngày 23/11" trong v0.2 còn ghi: mục tiêu "giữ đúng ngày đã hứa"; "xưởng lập lịch 7 ngày, hứa với PM 8 ngày"; mỗi xưởng tự điều chỉnh
thời gian theo thời điểm; giữ chỗ "từ lúc khách cọc; ai trước giữ trước"; KPI "chỉ tính phần vượt thời lượng có lý do thuộc chính vị trí đó"; ngưỡng ba mức
từng xưởng tự đặt; mẫu tủ nhôm 9 công đoạn; tổ trưởng chịu trách nhiệm công đoạn; quản lý sản xuất phê duyệt lệnh; **bản đầu chỉ làm xưởng tủ nhôm**. Lệch: mục 9.

## 3. Bán nội bộ: Đơn đặt xưởng, giá, lãi gộp

### 3.1 Một tờ ĐĐX là chứng từ giữa hai công ty [ĐỀ XUẤT; "một tờ = một dòng = một lần giao = một hoá đơn" và "ngày lắp ghi một chỗ, trên ĐĐX" là PM 22/11]
- PM công ty lắp lập ĐĐX từ thẻ Dự án (nút **"Đặt xưởng"**). Bên mua = công ty lắp; bên bán = công ty xưởng của dòng tủ (máy tự điền).
- **Một tờ = một dòng sản phẩm = một xưởng = một lần giao = một hoá đơn = một lệnh sản xuất = một thẻ Giao lắp.** Giao hai đợt hay hai dòng → hai tờ
  (nút "Nhân bản"). Dự án có cả tủ nhôm và inox → hai tờ, mỗi tờ ngày lắp và ngày hứa riêng.
- Tờ có: hạng mục (thông số, kích thước, số lượng, **đơn giá trước thuế** chép từ bảng giá; dòng "vật tư bên mua cấp" không giá), mẫu lịch (cỡ đơn),
  bản vẽ đã chốt (lần sửa), mô tả, ảnh PM chọn gửi xưởng, **ngày lắp (chỗ ghi duy nhất)**. Trạng thái: Nháp → Đã gửi → Đã giao đủ → Đã xuất hoá đơn;
  nhánh Huỷ. "Đang sản xuất", "Sẵn sàng giao" do máy suy từ việc.
- PM gửi = máy sinh lệnh và việc ngay. Công đoạn đầu **"Tiếp nhận"** xong = xưởng đã nhận đơn (không có trạng thái "đã nhận" riêng).
- Sau khi gửi: thêm hàng = **ĐĐX bổ sung**; giảm, trả lại = **ĐĐX điều chỉnh**. Huỷ khi xưởng đã làm: xưởng ghi "giá trị dở dang", PM nhận; hoá đơn hay
  bồi thường do kế toán xác nhận. Dự án đóng cuối → không lập, sửa ĐĐX.
- **Vì sao một tờ:** hai tờ chép qua lại là gốc lệch số của phần mềm cũ. Một tờ thì giá bán của xưởng và giá vốn của công ty lắp là **cùng một con số**.

### 3.2 Giá nội bộ [PM theo tứ hợp, anh giao 22/11: giữ mặc định]
- Mỗi công ty xưởng giữ **bảng giá** (hàng/kiểu, đơn vị, đơn giá trước thuế, ngày hiệu lực; sửa có nhật ký). Dòng ĐĐX **chép giá lúc PM gửi**.
- Hàng ngoài bảng: xưởng ghi giá + **căn cứ bắt buộc**; PM nhận. Không người thứ ba duyệt giá: hai bên có lợi ích ngược nhau, máy đo (giá nội bộ ÷ giá
  khách ngoài cùng loại, tỷ lệ dòng ngoài bảng, nhật ký đổi giá). Căn cứ giá mặc định: giá xưởng bán đại lý, khách ngoài.
- **Cổng hợp pháp:** cờ "kế toán đã xác nhận giao dịch liên kết" trên **từng cặp công ty** (công ty lắp ↔ xưởng nhôm; công ty lắp ↔ xưởng inox), kế toán
  hai bên cùng bấm, một lần. Chưa bật: ĐĐX, giá, lịch vẫn chạy; **không lập hoá đơn nội bộ**; lãi xưởng, lãi nhóm nhãn "thử – chưa kê khai";
  **không vào KPI hay thưởng**. Đây là bước xác nhận duy nhất của phần giá. Phụ phí đơn gấp: không nút riêng, dùng dòng ngoài bảng [PM].

### 3.3 Lãi gộp ba cửa, không đếm đôi [ĐỀ XUẤT; lãi nhóm chỉ dự án lắp xong là PM 22/11]
| | Xưởng (theo ĐĐX) | Công ty lắp (theo dự án) |
|---|---|---|
| Doanh thu | Giá ĐĐX (+ bổ sung, − điều chỉnh) | Hợp đồng + phát sinh đã chốt |
| Giá vốn | X1 vật tư xuất kho cho lệnh · X2 đơn mua giao thẳng cho lệnh · X3 làm lại không qua kho | L1 giá các ĐĐX · L2 đơn mua gắn dự án · L3 chi phí nhập tay (lắp thuê, vận chuyển…) |
- Lãi xưởng mang nhãn "lãi gộp trước công và chi phí chung". **Một mốc ghi:** doanh thu xưởng và L1 cùng vào **ngày giao**; trước đó vật tư đã xuất là
  "dở dang". Vật tư dùng chung (sơn, vít, keo) → chi phí kỳ của xưởng.
- **Lãi nhóm (hội sở, chỉ xem):** chỉ dự án đã lắp xong = lãi công ty lắp + lãi các xưởng (hai xưởng → cộng **3 công ty**). L1 và doanh thu xưởng đọc
  cùng dòng ĐĐX nên triệt tiêu; doanh thu nhóm chỉ cộng tiền khách. Dự án đang chạy: nhãn "tạm".
- **Ví dụ kiểm (số giả):** hợp đồng 100 + phát sinh 10; ĐĐX 60. Xưởng: vật tư 35, kính ngoài 5, làm lại 2 → **18**. Công ty lắp: thiết bị 15,
  lắp + chở 5 → 110 − 80 = **30**. Nhóm = 110 − 62 = **48 = 18 + 30**. Cộng doanh thu 170 là đếm đôi; test phải bắt.
- **Ai chịu lỗi:** lỗi gia công → lệnh bù, xưởng chịu. Lỗi bên lắp (bản vẽ đổi sau khi xưởng làm, đo sai, lắp hỏng) → ĐĐX bổ sung theo bảng giá, kèm
  tham chiếu máy ghi hoặc ảnh; PM không nhận → nhãn "chưa thống nhất bên chịu". Hư khi vận chuyển → bên vận chuyển [ANH 23/11].
- **Kế toán kiểm:** hoá đơn GTGT khi giao, ngày hoá đơn = ngày giao; giá theo giao dịch độc lập; đơn giá trước thuế; hoá đơn không xoá, sai thì điều chỉnh.

### 3.4 Ai thấy giá nào [ĐỀ XUẤT; hội sở xem hai cửa lãi mới là PM 22/11, ghi là NỚI xem]
| Ai | Giá HĐ khách | Bảng giá, giá ĐĐX | Giá vốn, lãi xưởng | Lãi công ty lắp | Tên, SĐT, địa chỉ khách |
|---|---|---|---|---|---|
| Thợ, tổ trưởng xưởng | không | không | không (cả giá nhập kho) | không | không |
| Quản đốc, kế toán, quản trị công ty xưởng | không | có | có | không | không |
| PM (dự án mình); kế toán, quản trị công ty lắp | có | có | **không** | có | theo phần Dự án |
| Sale | báo giá | không | không | không | có |
| Hội sở (chỉ xem, có nhật ký) | có | có | có | có + lãi nhóm | theo phần Dự án |
| Đội lắp | không | không | không | không | tên viết tắt, địa chỉ lắp, SĐT che (bấm xem có ghi) |
- PM không thấy giá vốn xưởng: thấy thì mặc cả theo giá vốn, hỏng căn cứ "giá thị trường". Lãi dự kiến công ty lắp < 0 → cảnh báo, **không chặn**.

## 4. Xưởng thấy gì của khách [ĐỀ XUẤT]
- **Thấy:** mã ĐĐX, mã dự án (không tên khách), công ty đặt, PM phụ trách; hạng mục, thông số; **bản vẽ đã chốt**; mô tả; **ảnh PM chọn gửi xưởng**
  (máy bỏ toạ độ GPS); ngày lắp, hạn giao xưởng.
- **Không thấy:** tên, SĐT, địa chỉ, email khách; giá hợp đồng, tiền thu, công nợ; bản vẽ nháp; ảnh khác. Cửa ghi chặn SĐT, email trong ô chữ.
  Căn cứ: xưởng là pháp nhân khác; gửi dữ liệu khách mà sản xuất không cần là trái NĐ 13/2023.
- **Bản vẽ đổi:** PM bấm "Đang sửa bản vẽ" (thông báo, không khoá); PM chốt bản mới → máy ghi lúc người xưởng mở xem. Sau chuông mà còn làm theo bản cũ → xưởng chịu.

## 5. Lịch theo mẫu, tính lùi từ ngày lắp [ĐỀ XUẤT; ví dụ 7 ngày theo ANH 22/11]
- **Mẫu thuộc (xưởng × dòng tủ)**; vài mẫu theo cỡ đơn, một mẫu mặc định; sao được từ mẫu khác (sang xưởng khác không chép tổ, định mức).
- **Mỗi công đoạn 5 thứ:** tên; số buổi; làm sau công đoạn nào; bên làm (tổ / nhà cung cấp / công ty mua — PM hay khách duyệt / chờ); cờ kiểm (KCS).
  Công đoạn của tổ thêm **định mức** (bắt buộc ở khâu nghẽn, mục 7). **Tổng = đường dài nhất, máy tính**, không nhập tay.
- **Quản đốc tự sửa mẫu, không ai duyệt,** có nhật ký; máy kiểm không vòng lặp, có công đoạn kiểm, số buổi > 0. Lúc sinh lệnh, máy **chép công đoạn và
  số buổi vào từng việc**: sửa mẫu sau không đổi đơn đã gửi. Lúc tiếp nhận được bỏ tick công đoạn không cần. Sửa riêng một đơn phải chọn lý do.
- **Một cách đếm: ngày làm việc của từng công ty xưởng** (ngày làm trong tuần, buổi, Thứ Bảy, lễ, ngày hoán đổi), lấy từ lịch K15 của Móng.
- **Ví dụ tủ nhôm 7 ngày của anh** (cộng nối tiếp ra 15; ra 7 nhờ ba nhánh song song, không nhánh nào dư):

| # | Công đoạn | Ngày | Làm sau | Bên làm |
|---|---|---|---|---|
| 1 | Tiếp nhận, kế hoạch sản xuất, vật tư | 0,5 | — | tổ kế hoạch |
| 2 | Phê duyệt (bản vẽ sản xuất, kế hoạch) | 0,5 | 1 | quản đốc |
| 3 | Gia công thùng | 3 | 2 | tổ thùng |
| 4 | Chuẩn bị vật tư (phụ kiện cho hoàn thiện) | 2 | 2 | tổ vật tư / kho |
| 5 | Cắt kính (bỏ được lúc tiếp nhận) | 1 | 2 | tổ kính |
| 6 | Sơn kính (bỏ được) | 2 | 5 | tổ sơn |
| 7 | Đặt kính ngoài (bỏ được) | 3 | 2 | nhà cung cấp |
| 8 | Hoàn thiện | 2 | 3, 4, 6, 7 | tổ hoàn thiện |
| 9 | KCS và đóng gói (công đoạn kiểm) | 1 | 8 | tổ KCS |

- Cách hiểu: "sơn 2 ngày sau ngày cắt kính" = sơn kéo dài 2 ngày, bắt đầu khi cắt xong; hoàn thiện cũng vậy. [ĐỀ XUẤT, quản đốc xác nhận] mẫu khởi đầu
  tách "Lắp cánh kính" (0,5 ngày, sau Hoàn thiện và sau khi kính về) khỏi "Hoàn thiện" (1,5 ngày); tổng vẫn 7; khâu nghẽn = Hoàn thiện.
- **Kính ngoài:** gắn đơn mua kính của xưởng; có ngày hẹn thì theo ngày hẹn. Hẹn dài hơn mẫu, về muộn → nhà cung cấp; đặt muộn → người đặt.

## 6. Ngày lắp, ba hạn, phần thiếu, Báo PM [ĐỀ XUẤT; bỏ nút gia hạn quản đốc là PM theo tứ hợp, anh giao 22/11; đổi lịch ghi lý do và bên gây ra, phần thiếu do đặt ngày quá gần ghi cho bên đặt ngày, chờ tới lượt tính cho người xếp lịch là PM 22/11]
- **Ngày lắp ghi một chỗ: trên ĐĐX;** thẻ Giao lắp đọc ngày này. **Hạn giao xưởng** = cuối ngày làm việc thứ (đệm + 1) trước ngày lắp.
- **Ba hạn mỗi việc, máy tính:** **hạn muộn nhất** (để xếp thứ tự; neo vào chỗ ở khâu nghẽn); **hạn chấm** (để đo; tính lùi từ hạn giao chấm theo số buổi
  chuẩn); **hạn lúc nhận** (ghi một lần). **Hạn giao chấm** = hạn giao lúc PM gửi, chỉ dời theo đổi ngày lắp hay phần thiếu **do bên khác xưởng**.
- **Phần thiếu "sau trừ trước":** mỗi lần đổi lịch, phần thiếu = độ trễ dự kiến **sau** thay đổi − **trước** thay đổi, nếu > 0; ghi **một lần cho bên gây ra**,
  không chia vào việc nào. Phần xưởng đang trễ sẵn không đổ sang bên vừa đổi.
  Dời ngày lắp vì xưởng Báo PM (bên `xuong`) → hạn chấm **giữ**, dấu vết tổ chậm còn nguyên. Lệnh bù do lỗi xưởng → phần thiếu ghi cho công đoạn
  gây lỗi; việc bù có hạn chấm riêng nên tổ làm bù không chịu. Nén, sửa số buổi vì lý do của xưởng → hạn chấm không đổi; phần chênh tính cho người sửa.
- **Không kịp:** máy báo ngay thiếu bao nhiêu buổi và **ngày lắp sớm nhất**. **Không chặn PM.** Bên mặc định: công ty lắp (PM chọn được "khách").
- **Ai đổi ngày lắp:** PM, bằng thao tác **"Gia hạn"** có sẵn (ngày mới, bên gây trễ, lý do); vượt hạn dự án thì gia hạn dự án cùng thao tác. [PM 22/11]
  **Trước khi xưởng giao hàng chỉ PM đổi**; **sau khi xưởng giao**, đội trưởng lắp tự gia hạn lệnh lắp (thay cho: "đội trưởng lắp đổi ô ngày lắp bất kỳ lúc nào").
- **Quá tải — Báo PM:** quản đốc **không còn nút "Gia hạn lệnh"**; xếp trong hạn giao (đổi thứ tự, sửa riêng đơn, nén). Cần quá hạn → **"Báo PM"** (một,
  nhiều đơn, hoặc "Báo quá tải" cho mọi đơn mở) kèm ngày làm được và lý do. Là thông báo, không phải hàng chờ duyệt. PM quyết: gia hạn (bên `xuong`)
  hoặc giữ (nhãn "đã báo PM"). Đèn đỏ thì máy gợi ý Báo PM, điền sẵn ngày làm được; không tự gửi.

## 7. Công suất và nhịp đều [ĐỀ XUẤT, theo lời anh 22/11]
- **Đơn vị "công";** một buổi = 0,5 công; máy tính theo bội 1/4 công. **Định mức** = công cố định mỗi đơn + công mỗi mét dài quy đổi. Quản đốc khai bằng
  lời quen ("tổ hoàn thiện đủ 4 người, mỗi ngày làm 10 mét"), máy quy ra. **Bắt buộc khai ở khâu nghẽn** trước khi bật xưởng thật, kèm **đơn chuẩn**
  (một bộ thường bao nhiêu mét). Tổ khác khai dần, ghi "chưa khai" (không ghi 0).
- **Mức thường (3 chén)** = người đi làm × 0,5 công mỗi buổi − vắng đã biết ± chỉnh (lý do chọn sẵn, không ô chữ tự do; không lưu lý do vắng).
  **Mức tối đa (4 chén)** = mức thường + giờ tăng ca còn xếp được (trong trần, chỉ người đã đồng ý). "Cố" chỉ đến từ thêm giờ hay thêm người.
  Ví dụ số giả: tổ 4 người, 0,4 công/m → 10 m/ngày; thêm 2 giờ/người/ngày → 12,5. Trần 40 giờ/tháng hết sau 20 ngày làm việc: 4 chén không ăn mãi được.
- **Lượng của đơn** = Σ dòng × hệ số quy đổi (xưởng khai, mặc định 1). Lượng việc chép vào việc lúc sinh lệnh. Số buổi chuẩn ở tổ có định mức =
  max(số buổi mẫu, lượng ÷ mức thường cả tổ). Đơn chiếm khâu nghẽn quá 5 ngày → gợi ý "chia đợt theo nhịp lắp".
- **Khâu nghẽn:** mỗi xưởng (theo dòng chính) **một** khâu nghẽn, quản đốc chọn; mỗi tổ nhiều nhất một sổ. Tổ thiếu người (< 70% công thường có) → nhãn "có thể thành khâu nghẽn".
- **Bốn nguyên tắc:** (1) **Hứa bằng 3 chén:** sức hứa = mức thường − phần chừa việc gấp + tăng sức đã có người đồng ý; không bao giờ hứa bằng mức tối đa.
  (2) **Đơn trước giữ ngày đã hứa, không giữ ô;** đơn mới chỉ lấy được ngày nếu không đơn nhận trước nào trễ hơn; đơn trước được cứu trước.
  (3) **Khâu nghẽn quyết nhịp:** tổ khác làm theo thứ tự khâu nghẽn cần; tổ nhạt việc cho mượn người. (4) **Đo và cảnh báo, không chặn PM;**
  máy chỉ từ chối ghi kế hoạch tăng ca vi phạm cổng luật (mục 8).
- **Một hàm xếp thuần:** không đọc bảng, không đọc giờ hệ thống; cùng đầu vào cùng kết quả; kết quả không lưu (chỉ lưu sự kiện, hạn xếp từng đơn, ảnh chụp
  mỗi ngày của từng tổ). Chân trời 6 tuần lịch. Ba lần chạy: **hứa** (sức hứa → ngày dự kiến xong, ngày lắp sớm nhất, phần thiếu, số hứa cho PM, Sale);
  **đèn** (tự thêm tăng ca tới mức tối đa → đèn tải, đường (a), (c)); **tối đa** (mức tối đa từ ngày làm việc kế tiếp → "ngày làm được" của Báo PM).
- **Lúc PM gửi hoặc đổi ngày lắp:** không sớm hơn ngày lắp sớm nhất → xanh. Sớm hơn → đỏ, máy chỉ ba đường: (a) **tăng sức** (giờ tăng ca theo ngày, còn trong
  trần không, tổ nhạt để mượn, cần thợ đồng ý; gửi kèm đề nghị tới quản đốc); (b) **đơn khác dời** (cùng công ty lắp: mã ĐĐX + tên PM; công ty khác: chỉ số đơn;
  PM tự nói với PM kia, PM kia dùng Gia hạn lý do "nhường chỗ"); (c) **không thể** + ngày sớm nhất có thể. Gửi khi đỏ = sự kiện **"nhận khi đỏ"**, đếm theo PM.
- **Phần thiếu khi có công suất:** = thiếu theo mẫu + thiếu theo tải; **phần do xưởng đang chậm** không ghi cho PM. Đổi ngày lắp không làm ngày dự kiến xong
  xấu đi. **Dời muộn** giữ thứ tự (trừ khi nhường chỗ hay quản đốc bấm "trả chỗ"). **Đổi sớm** giữ ngày cũ làm sàn, chỉ phần sớm hơn xin chỗ. **Đổi về** sau lần
  đổi sớm chưa được cứu → trừ lại phần thiếu. Cứu được bằng (a), (b) → phần thiếu đã ghi không gỡ.
- [PM] **Phần chừa việc gấp** 10% mức thường mỗi ngày ở khâu nghẽn, chỉ lần hứa trừ; lệnh bù, bảo hành dùng trước; đơn gấp phải ghi lý do.
- **Đèn tải cho quản đốc:** điện thoại = khâu nghẽn × 6 ngày; máy tính = mọi tổ × 15 ngày. Xanh / vàng (trên mức thường) / đỏ (không kịp). Ô ghi việc phải
  làm ("thiếu x công (+y giờ)", "không kịp z công"); lên tăng sức ngay trên ô. **Chuỗi vàng** (≥ 5 ngày liền, hoặc ≥ 40% số ngày trong 4 tuần, trên mức thường)
  → báo quản đốc, giám đốc, hội sở: thêm người hay nhận ít lại. Thợ chỉ thấy màu ngày của tổ mình, kèm câu "đỏ = xưởng nhận quá sức, không phải lỗi của tổ".
- **PM và Sale thấy sức xưởng** (câu anh hỏi 22/11; hướng [PM 22/11]): số **"hứa được N ngày"** theo xưởng của dòng tủ, lúc báo giá và lúc gửi ĐĐX (cùng hàm, cùng số);
  **lịch 6 tuần** số "chỗ" ở khâu nghẽn (chỗ = đơn chuẩn), màu xám (quá gần theo mẫu) / đỏ / vàng / xanh; **mức gấp**: không gấp → gợi ý tuần còn xanh để
  lấp tuần trũng; bình thường → ngày lắp sớm nhất; gấp → máy hiện **cái giá** (dùng phần chừa / tăng ca x giờ / n đơn khác dời / không thể).
  Ở báo giá máy chỉ hiện, không gửi gì. PM, Sale **chỉ thấy số chỗ**: không mã đơn khác, tên khách, giá, PM khác, công ty khác, tên thợ.
- [PM 22/11] **Báo giá đang chờ:** không tính vào N, không giữ chỗ, chỉ hiện nhạt; quá 30 ngày thôi hiện; ngày lấy từ ô "Hạn hứa giao" có sẵn trên báo giá.
  Phần nhạt chỉ hiện số tổng khi có từ 3 công ty lắp cùng có báo giá chờ; ít hơn thì chỉ phần của công ty mình.
- **Số đo nhịp:** tải ÷ mức thường; hàng chờ khâu nghẽn; ngày xanh/vàng/đỏ; giờ tăng ca; độ đều đầu ra; nhận khi đỏ theo PM (giám đốc công ty lắp nhận tóm tắt tuần).

## 8. Tăng ca — cổng hợp pháp [ĐỀ XUẤT; đội ghi theo hiểu biết về BLLĐ 2019 Điều 98, 107, 111 và NĐ 145/2020, nhân sự kiểm]
- Làm thêm cần **người lao động đồng ý** (từng lần hoặc từng đợt). Từ chối không ghi lỗi, không sinh dòng KPI.
- **Trần:** ngày thường không quá một nửa giờ thường; ngày nghỉ hằng tuần, lễ: trần riêng do nhân sự nhập (chưa nhập → không nhận); tháng 40 giờ; năm 200 giờ
  (300 chỉ khi đúng ngành được phép và đã thông báo). Mọi trần là **dữ liệu có phiên bản**, không viết cứng.
- **Nghỉ hằng tuần:** mỗi người mỗi tuần còn ít nhất **một ngày trọn không làm**; kiểm lại mỗi khi lịch người đó đổi; mất → giờ tăng ca tuần đó
  "bị cổng gỡ" (không chặn đổi lịch, nghỉ phép). Ngày hoán đổi theo lịch là giờ thường, không phải tăng ca.
- **Cửa ghi sổ tăng ca từ chối khi:** vượt trần; mất ngày nghỉ trọn; ngày nghỉ, lễ chưa có trần; cờ "cấm"; cờ "chỉ khi đồng ý" mà chưa đồng ý (cờ do nhân sự giữ, không lưu lý do).
- **Công tắc lương:** tăng ca chỉ bật khi nhân sự **xác nhận bằng văn bản** lương làm thêm đang trả đúng; chưa có → tăng ca tắt. Nối vào lương là PR riêng.
- **Dữ liệu cá nhân (NĐ 13/2023):** giờ tăng ca, nghỉ, vắng từng người chỉ chính người đó, tổ trưởng, quản đốc, nhân sự thấy; PM, Sale, hội sở chỉ thấy số
  tổng theo tổ; số đo vắng theo tổ chỉ hiện khi tổ ≥ 5 người.

## 9. Chỗ lệch giữa ADR này và v0.2, phải giải khi viết v0.3

| # | ADR này | v0.2 (anh gửi 23/11; dòng 1, 2, 6 nằm trong bảng "Anh đã chốt ngày 23/11") | Cách khớp |
|---|---|---|---|
| 1 | Đệm giao mặc định 0 (xưởng xong cuối ngày làm việc liền trước ngày lắp) | "Xưởng lập lịch 7 ngày, hứa với PM 8 ngày" | Theo anh: đệm 1 ngày. v0.3 ghi rõ đệm nằm giữa "xưởng xong" và "ngày lắp" hay giữa lịch nội bộ và hạn hứa PM. Ví dụ số giữ đệm 0 làm tiêu chí hàm |
| 2 | Thứ tự giữ chỗ = lúc PM gửi ĐĐX; báo giá không giữ chỗ | "Giữ chỗ từ lúc khách cọc; ai trước giữ trước" | Lời anh mới hơn. v0.3 ghi cách nối mốc cọc vào thứ tự của hàm xếp |
| 3 | Nhận khi khâu nghẽn đỏ: PM quyết; quản đốc lên tăng sức, thợ đồng ý; giám đốc xem số tuần (đề xuất thay luật 04/11) | "Nhận vượt cần hai vai" (v0.2 ghi theo luật anh duyệt 04/11: giám đốc công ty thi công + quản đốc cùng đồng ý); "hai vai nào" còn mở | **[CHỜ ANH]**. Luật 04/11 còn hiệu lực tới khi anh đổi. Chưa xây nên chưa phải chọn |
| 4 | Ngày giao = đội lắp bên mua ký nhận đủ kiện tại xưởng | Bàn giao kiện cho bên vận chuyển ngoài, xác nhận hai bên | v0.3 ghi mốc doanh thu, hoá đơn và cách xác nhận khi bên vận chuyển không có tài khoản; kế toán kiểm |
| 5 | Xưởng giữ bảng giá; giá chép vào ĐĐX | "Giá nội bộ, công nợ giữa hai công ty: phần Sản xuất không giữ gì" (để bước B10) | Theo câu giá nội bộ 22/11 (mục 2): bảng giá ở công ty xưởng, giá trên ĐĐX; v0.3 ghi bảng giá nằm ở phần nào |
| 6 | Vai: quản đốc, tổ trưởng | "Quản lý sản xuất = giám đốc công ty sản xuất"; "vị trí" | v0.3 ánh xạ vị trí → vai |

## 10. Hai xưởng là hai công ty riêng [ANH 23/11]
- **Cấp:** công ty xưởng → xưởng → tổ → người. Hiện có công ty xưởng tủ nhôm và công ty xưởng tủ inox, mỗi công ty một xưởng.
- **Theo công ty:** mã số thuế, hoá đơn, cờ kế toán từng cặp, nhân sự, trần tăng ca, xác nhận lương, lịch làm việc, sổ tăng ca, kho, bảng giá, lãi gộp.
  **Theo xưởng:** dòng tủ nhận làm, quản đốc, mẫu lịch, sổ, đèn, sức, tham số mục 7 (mỗi xưởng một bộ), một kho mặc định.
- **Dòng tủ quyết xưởng:** bảng xưởng × dòng tủ, mỗi dòng **đúng một** xưởng nhận; PM không chọn. Dòng chưa gắn xưởng → chưa gửi được ĐĐX dòng đó.
- **Hàm xếp chạy riêng từng xưởng;** đơn inox không vào sổ nhôm; không bảng nào trộn tổ hai xưởng. **Không mượn người chéo hai xưởng:** chuyển người giữa
  hai pháp nhân có thể thành cho thuê lại lao động.
- **Kho** gắn xưởng; giá vốn bình quân di động mặc định theo kho (kế toán xác nhận). Chuyển vật tư giữa hai xưởng = mua bán có hoá đơn (để sau).
- **Quyền:** quản đốc chỉ xưởng mình; giám đốc, kế toán công ty xưởng thấy xưởng của công ty mình; hội sở mọi xưởng, chỉ xem. Lọc theo xưởng ở **mọi** cửa
  đọc phần Sản xuất. Bật xưởng thật xét riêng từng xưởng. Thay cho: "xưởng là đơn vị thuộc một công ty sản xuất" (bản 3.4).

## 11. Việc, đo và KPI [ĐỀ XUẤT; KPI chạy bóng, không trừ lương, tổ trưởng bấm hộ chọn "lúc thật" là PM 22/11]
- **Việc theo người, theo tổ:** mỗi công đoạn của mỗi lệnh = một việc trong sổ việc chung. Thợ, tổ trưởng (điện thoại) thấy việc đã làm được, gấp lên trước;
  ba nút Bắt đầu – Xong – Tạm dừng; tổ trưởng bấm hộ, chọn "lúc thật". **Bảng công đoạn** thay 20 cột kéo tay của phần mềm cũ. PM không thấy tên thợ.
- **Hai số tiến độ:** % khối lượng (theo buổi, chỉ việc của tổ xưởng); lệch lịch = ngày dự kiến xong − hạn giao xưởng.
- **Sổ sự kiện chỉ ghi thêm** (ai, lúc thật + lúc bấm, từ → đến, lý do, bên) cho mọi việc, lần xếp, đổi lịch, Báo PM, KCS. Phần mềm chỉ hiện **số thô**.
- **Luật chia phần trễ thuộc Nội quy:** chấm theo hạn chấm (chậm trong phần dư không tính); chờ tới lượt → người xếp lịch, không tính thợ; tạm dừng vì bên
  khác → bên đó (vật tư → người phụ trách vật tư; kính → nhà cung cấp; bản vẽ → công ty lắp; khách đổi → khách; máy hỏng → không ai); không bấm tạm dừng →
  tổ làm việc đó chịu; ngày tổ đỏ, vắng đột xuất → không tính tổ, thợ. Cấp chấm chính là tổ/công đoạn và việc; cấp người chỉ khi gán đích danh.
- **KPI chạy bóng một kỳ** (chỉ hiện số). **Không trừ lương** (BLLĐ cấm phạt tiền); dùng cho thưởng theo quy chế công khai; anh xem số rồi mới gắn thưởng.
- **Chống khai mẫu dài, khai sức thấp:** "chuẩn so với thật" và "định mức khai ÷ năng suất thật" hiện cho PM (cạnh ngày lắp sớm nhất) và hội sở.

## 12. Thứ tự làm, khi đặc tả v0.3 được duyệt [ĐỀ XUẤT]
- **Móng, làm đầu phần Sản xuất** (không thuộc "xong khi" K1–K13; `docs/14-mong.md`): K15 lịch làm việc theo công ty + hàm cộng/trừ buổi; K17 hẹp (bản ghi
  có công ty mua, công ty bán + xưởng, chặn theo công ty cho cả hai bên); K18 hẹp (tổ, thành viên có ngày vào/ra, sổ tăng ca, trần trong bảng luật). K17, K18
  cần lập trình viên backend nhận; đường lùi ở `docs/14-mong.md` (không dùng hai bản ghi chép nhau; thiếu K18 thì tăng ca tắt).
- **Phòng Sản xuất:** (1) ĐĐX có giá, bảng giá, cờ kế toán, cửa đọc phía PM và xưởng; (2) mẫu, hàm tính lịch thuần, lệnh, việc, đổi ngày lắp, không kịp;
  (2b) công suất: khai sức khâu nghẽn, hàm xếp, số hứa, lịch 6 tuần, đếm tăng ca; sau đó màn đèn và cái giá mức gấp; (3) sổ sự kiện, ba hạn, màn quản đốc,
  màn PM, Báo PM; (4) KCS + lệnh bù; (5) nối Kho, Đơn mua; lãi gộp xưởng và nhóm. Thứ tự miền giữ ADR-0002: Sản xuất sau thu tiền.
- **Nội quy:** luật chia phần trễ, KPI chạy bóng, hoá đơn nội bộ (sau cờ kế toán), ma trận quyền đầy đủ. **Bật xưởng thật (từng xưởng):** khi có (1), (2),
  (2b), (3) và khâu nghẽn đã khai sức; trước đó số hiện "theo mẫu, chưa tính tải".
- **Đợt 2** (sau 1–2 tháng có số thật): dây nạp theo khâu nghẽn, kéo đổi thứ tự trên đèn, đề xuất định mức hằng tháng. **Để sau:** máy tự xếp tối ưu, giờ công.

## 13. Câu còn chờ (mặc định trong lúc chờ)
- **Anh:** chỗ lệch số 3 ở mục 9; câu còn mở của v0.2 (biên quản đốc tự chỉnh; ai giữ vị trí tiếp nhận; ai phê duyệt lệnh khi quản đốc vắng; nhả chỗ khi quá hạn bản vẽ).
- **Nhân sự (qua anh):** xác nhận lương làm thêm; 200 hay 300 giờ; ngày nghỉ hằng tuần; chiều Thứ Bảy là loại ngày nào; trần ngày nghỉ, lễ; mẫu đồng ý;
  nhóm không được làm thêm. Mặc định: tăng ca tắt; 200 giờ; tuần T2–CN, Chủ nhật nghỉ; ngày đủ 8 giờ; chưa có trần ngày nghỉ, lễ thì không xếp.
- **Kế toán (qua anh):** hồ sơ giao dịch liên kết rồi bật cờ; khấu trừ VAT đầu vào; căn cứ giá khi chưa có giá khách ngoài; dự án cũ; hàng chờ giao lâu; huỷ khi
  xưởng đã làm. Mặc định: cờ chưa bật; giá vốn trước thuế; giá vốn cộng tỷ lệ; dự án cũ không tính lãi nội bộ; chưa giao chưa hoá đơn; ĐĐX điều chỉnh theo dở dang.

## 14. Đã thay (để đọc tài liệu cũ)
- "Xưởng và công ty bán là một công ty" → hai công ty, ĐĐX có giá. "Quản đốc tự gia hạn lệnh" (PM 22/11 13:15, phần xưởng) → Báo PM [PM theo tứ hợp, anh giao 22/11].
- "Không sức chứa; máy tự xếp để sau" → công suất, khâu nghẽn, hàm xếp, đèn vào Phòng lần đầu. "Đơn trước giữ ô" → giữ ngày. "Chặn gửi khi chưa khai sức" → bỏ.
  "Mẫu có phiên bản ở Móng (K16)" → bỏ. Ý cũ main2 "không chấm điểm người" → chấm, chạy bóng, không trừ lương; "mỗi việc đếm 1" → % theo buổi.

## 15. Tiêu chí kiểm bắt buộc khi xây
- **Ba ví dụ lịch** (lịch thử T2–T7 cả ngày; đệm 0; lắp T2 07/12/2026 → hạn giao xưởng cuối T7 05/12): (a) **kịp vừa khít**: tiếp nhận sáng T7 28/11 …
  KCS 05/12; (b) **không kịp**: gửi trước giờ làm sáng T2 30/11 → "không kịp 2 buổi, ngày lắp sớm nhất T3 08/12"; PM giữ ngày → 2 buổi ghi công ty lắp, tổ
  tiếp nhận trễ **0**; (c) **có dư**: gửi sáng T2 23/11 → Tiếp nhận hiện ngay ở "làm trước được". Xưởng rỗng thì hàm xếp ra đúng ba kết quả này.
- Dời ngày lắp do xưởng → hạn chấm giữ. Đổi sớm khi xưởng đang trễ → chỉ "sau trừ trước". Lệnh bù → tổ làm bù không chịu. Lãi 18 + 30 = 48; cờ chưa bật → không hoá đơn.
- Gửi đơn đỏ không làm đơn đã nhận nào xong muộn hơn; dời muộn giữ thứ tự; đổi sớm rồi đổi về → trừ lại. Chung cư 105 m → hoàn thiện ít nhất 21 buổi,
  báo không kịp kể cả khi xưởng rỗng. Chạy hai lần cùng đầu vào → cùng kết quả; mọi số là bội của 1/4 công.
- Tăng ca vượt trần, mất ngày nghỉ trọn, cờ "cấm" → lỗi; chưa xác nhận lương → mức tối đa = mức thường.
- Hai xưởng: đơn inox không vào sổ nhôm; quản đốc không thấy xưởng kia trên mọi cửa đọc; một dòng không gắn hai xưởng. Test chéo công ty mọi cửa đọc.
- Bộ số đầy đủ (ví dụ 6 đơn, phần chừa, số hứa, lịch 6 tuần) và giả mã hàm xếp nằm ở sổ đội AI; **phải chép nguyên vào v0.3** trước khi xây.

## 16. Tứ hợp và rủi ro
- **Tứ hợp:** một tờ ĐĐX (PM, xưởng cùng nhìn một tờ; một con số một chỗ; hoá đơn giữa hai pháp nhân). Ghi bên gây trễ, không trừ lương. Hứa bằng mức
  thường: thợ không bị kéo tăng ca ngầm. Không thêm bước duyệt ngoài cờ kế toán và cổng tăng ca (đúng "ít luật" anh chốt 21/11).
- **Rủi ro:** thợ không bấm (giảm bằng màn 3 nút, bấm hộ, hiện "thiếu dữ liệu"); định mức khai sai (so thật hằng tháng); hàm xếp là logic mới (hàm thuần,
  test số cố định, soát riêng); giá nội bộ lệch thị trường (căn cứ giá, cờ kế toán); tăng ca chạm lương (cổng cứng, nhân sự kiểm); quên lọc xưởng ở một cửa đọc.
