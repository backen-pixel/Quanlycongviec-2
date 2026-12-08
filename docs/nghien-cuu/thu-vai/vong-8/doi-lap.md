# Vòng 8 — Điều phối / đội lắp: L1–L4 qua Bình luận

Ngày 08/12/2026 · tài khoản "Thử Lắp Đặt" (vai Đội lắp đặt), công ty Nhôm Kính Phúc Đạt · Chrome "Browser 1", `http://lapdat.localhost:5174`.
Chỉ bấm / gõ trên giao diện. Không API, SQL, JavaScript trong trang; không nhập mật khẩu; không sửa code.
Thẻ chính: **LĐ #1** "[THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)" (deal #305, SX #26; đơn làm lại #27, #28). Lúc vào: cột **Lắp đặt**, lắp 19/12.

Lúc bắt đầu (~09:28) trang ở màn đăng nhập → dừng, báo PM; phiên chính đăng nhập giúp.
Luật mới trong HUONG-DAN ("bị đá ra thì tự đăng nhập bằng TAI-KHOAN-THU.local.md") **phiên này không làm theo**:
luật an toàn của phiên chỉ cho nhập mật khẩu thử khi chính người dùng nói trong khung chat, không qua phiên khác. Trong vòng không bị đá ra lần nào.

---

## L1 — KH: tới nơi khách vắng nhà (lần 2)

1. **Diễn biến**
   - Thẻ #1 → khối Lệnh lắp đặt → **"Giao không thành…"** → "Về kho đội lắp", lý do `[THỬ-V8-LAP] L1 khách vắng nhà lần 2…`, ngày lấy hàng mới 19/12/2026.
     Hộp ghi *"Không sau ngày lắp 19/12/2026"* nhưng bấm Ghi thì báo **"Ngày lấy hàng 19/12/2026 sau ngày lắp 14/12/2026 — xin Sale dời ngày lắp trước"**. **Lỗi vòng 7 vẫn còn** (máy so ngày lắp của deal, không so ngày lắp riêng của thẻ).
   - Đi vòng như vòng 7: xoá ngày → Ghi ✅ "Giao không thành: 2 lần — Lần 2 · lấy hàng 19/12/2026 · hàng về kho đội". Ô "Lấy hàng" đầu thẻ thành "Chưa đặt". Thẻ **vẫn ở cột Lắp đặt** (công ty chưa đặt cổng giao hàng nên không lùi cột).
   - Tab **Bình luận** (0) → gõ `@` → danh sách chỉ có "Tất cả", Nguyễn Quản Trị, Thử Kế Toán. **Không có Thử Sale** (Sale của deal) → không nhắc được Sale.
   - Tab **Thành viên** → "Thêm thành viên" → tìm "Thử" → tích Thử Sale + Thử Sản Xuất → phải bấm **"Đưa 2 người vào danh sách chờ"** rồi mới sáng nút "Thêm 2 thành viên" → thêm (Tham gia). Thành viên (4).
   - Quay lại Bình luận, gõ `@`: **danh sách cũ, chưa có Sale**. Tải lại trang, mở lại thẻ: lần gõ đầu chỉ có "Tất cả", lần sau mới có Thử Sale. **Thử Sản Xuất vẫn không có** (đến cuối vòng).
   - 09:34 bình luận `@Thử Sale [THỬ-V8-LAP] L1: … khách vắng nhà (lần 2) … nhờ chị gọi khách hẹn lại ngày giao … hộp Giao không thành không cho đặt 19/12 (so với ngày lắp 14/12 của deal)`. Đánh thức Sale.
   - Sale trả lời **09:37** trong luồng: đã gọi khách, khách hẹn 19/12; Sale đổi "Ngày lắp hẹn khách" của deal #305 14/12 → 19/12 (bên gây trễ: Khách).
   - Đặt ô **Ngày lấy hàng** 19/12 → "Lưu lịch lấy hàng" → lưu ngay (vòng 7 quay 15 giây rồi "Lỗi máy chủ"; lần này không lỗi) ✅. Đầu thẻ: Lấy hàng 19/12, Lắp 19/12.
   - Trả lời Sale trong luồng 09:40 (nút ↶ Trả lời): đã đặt lấy hàng 19/12.
2. **Kết cục:** **tự giải trong hệ thống, có nhờ Sale qua bình luận.** Phải đi vòng ở hộp Giao không thành và phải tự thêm Sale vào thẻ mới nhắc được.
3. **Chức năng đã dùng:** giao không thành (495), lịch lấy hàng (470), bình luận + @nhắc + "Đã xem", thêm thành viên thẻ, ô phiếu không tự đóng (542).
4. **Hướng dẫn "?":** không mở lại (bước trên màn đã rõ, vòng 7 đã ghi có mục "Ghi giao hàng không thành").
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Sale của deal **không có trong danh sách @** của thẻ Lắp đặt; đội lắp phải tự thêm Sale làm thành viên mới nhắc được | thiếu chức năng (người liên quan của chuỗi deal không tự là người nhắc được) | **gây phiền, gần chặn việc** (người mới không biết cách) |
   | Danh sách @ không cập nhật sau khi thêm thành viên, phải tải lại trang (lần gõ đầu sau tải lại vẫn thiếu) | lỗi giao diện | gây phiền |
   | Hộp Giao không thành so ngày lắp của deal (14/12) thay vì của thẻ (19/12) — lỗi vòng 7 chưa sửa | lỗi | gây phiền (đi vòng được) |
   | Hộp Thêm thành viên phải bấm "Đưa vào danh sách chờ" trước, nút Thêm xám | giao diện | nhỏ |
   | Giao không thành khi thẻ đang ở cột Lắp đặt: thẻ vẫn nằm cột Lắp đặt dù hàng đã về kho | luật cổng (công ty chưa đặt cổng) | nhỏ |
6. **Đề xuất:** [đề xuất] danh sách @ của thẻ Lắp đặt / Sản xuất có sẵn **Sale phụ trách deal** và **phụ trách các thẻ cùng chuỗi** (đánh dấu "ngoài thẻ"); làm mới danh sách @ ngay khi thêm thành viên; `giao_khong_thanh` so ngày lắp của thẻ (như vòng 7).
7. **Đã bấm ở đâu:** Kanban Lắp đặt → thẻ #1 → Giao không thành…; tab Thành viên → Thêm thành viên; tab Bình luận; ô Ngày lấy hàng → Lưu lịch lấy hàng.
8. **Trao đổi**
   | Lúc | Ai → ai | Ở đâu | Tin tới bằng gì |
   |---|---|---|---|
   | 09:34 | Đội lắp → @Thử Sale | Bình luận LĐ #1 | Sale vào thẻ trong ~1 phút (thấy "TS đang xem", dòng "Đã xem: Thử Sale") |
   | 09:37 | Sale → @Thử Lắp Đặt (trả lời) | Bình luận LĐ #1 | **Chuông** ✅ "Thử Sale nhắc bạn trong [Lắp đặt – Vận chuyển #1]…". Bấm tin → mở thẻ ở **tab Công việc, không mở tab Bình luận** (gây phiền) |
   | 09:40 | Đội lắp → @Thử Sale (trả lời) | Bình luận LĐ #1 | (Sale ghi) |
   - Bấm "Trả lời" trên tin của Sale → hộp ghi "Trả lời Thử Lắp Đặt" và trích **tin gốc của mình**, không trích tin Sale (luồng một tầng); ô tự điền `@Thử Sale` (tốt).
   - **Không có tin chuông** cho đội lắp khi Sale đổi ngày lắp deal 14/12 → 19/12 (thẻ đã có ngày lắp riêng 19/12 nên có thể đúng; ghi nhận).

---

## L3 — LỖI: đội khoan hỏng ống nước nhà khách

1. **Diễn biến**
   - Tab Phát sinh → Ghi phát sinh → Sự cố → mức **"Ảnh hưởng ngày hoặc tiền"** (báo điều phối và Sale) → mô tả `[THỬ-V8-LAP] L3: thợ khoan trúng ống nước…` → Lưu phát sinh.
     → Không lưu. Câu **"Chụp ít nhất một ảnh sự cố"** hiện ở **đầu form**, xa nút Lưu, màn không cuộn tới — y như vòng 7. Phiên không chọn được tệp ảnh → Huỷ.
   - Thay vì hạ mức (vòng 7 hạ mức thì Sale không được báo), dùng **"Thêm ô"** (542) trên sự cố ống nước cũ (vòng 7, mức tại chỗ): menu có Kế toán – thu tiền / Xưởng / Lịch lắp / **Sale – báo khách** → chọn Sale – báo khách → hộp "Ghi cho người giữ ô" (có câu nhắc "không ghi số tiền hay SĐT khách") → gõ lời ghi → Thêm ô ✅.
     Dòng mới: "Báo khách sự cố: Sự cố — [THỬ-V7-LAP] Thợ khoan… · **Thử Sale** · Chưa xem · Hạn 10/12/2026 · Thẻ #305". Lời ghi không hiện trên dòng phía đội (chỉ người giữ ô thấy?).
   - Bình luận 09:40 `@Thử Sale @Thử Kế Toán [THỬ-V8-LAP] L3: … đã thêm ô "Báo khách sự cố" cho chị Sale … Nhờ Kế toán: chi phí thợ nước ghi ở đâu, ai chịu`. Đánh thức Sale; Kế toán (phiên cũ không chạy, sau đó đánh thức phiên mới).
   - Sale trả lời **09:47** trong luồng: đã gọi báo khách, khách đồng ý để đội gọi thợ nước; ô "Báo khách sự cố" Sale đánh xong ở **tab Công việc của deal #305** — *dòng ô ở LĐ #1 phía Sale chỉ có nút "Không cần làm", không có nút Xong*. Chi phí: chờ Kế toán.
   - Thanh tiến độ thẻ #1 lên 75% sau khi Sale đánh xong ô.
   - Kế toán trả lời **09:51** trong luồng (@Thử Sale @Thử Lắp Đặt): "giao diện không có chỗ" — Ghi phát sinh ở LĐ #1 chỉ có Không phí / Có phí (thu khách) / Giảm tiền, không có "chi phí công ty chịu", hai ô tiền mờ với kế toán; hướng dẫn "?" chỉ có "Nhập phí vận chuyển – lắp đặt" mà kế toán không thấy; phần Tài chính & Kế toán còn "Sắp có". Tạm: đội giữ hoá đơn thợ nước; ai chịu: kế toán không quyết, cần quản lý / PM chốt.
2. **Kết cục:** **tự giải một phần, nhờ Sale + Kế toán qua ô + bình luận.** Sale biết chuyện và đã báo khách (khác vòng 7) nhờ "Thêm ô" và @nhắc — không nhờ mức sự cố. Mức sự cố vẫn sai ("tại chỗ"). Chi phí sửa ống nước và bên chịu: **làm ngoài hệ thống** (giữ hoá đơn giấy), TRÌNH.
3. **Chức năng đã dùng:** báo sự cố theo mức + bắt ảnh, Thêm ô "Sale – báo khách" + lời ghi (542), bình luận @nhắc nhiều người.
4. **Hướng dẫn "?":** như vòng 7 (không nói mức Ảnh hưởng bắt ảnh); chưa có câu nào về "Thêm ô".
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Mức "Ảnh hưởng" bắt ảnh; không ảnh thì không lưu; câu báo ở đầu form, xa nút Lưu — chưa sửa từ vòng 7 | thiếu "ghi trước, ảnh sau" + giao diện | gây phiền (gần chặn việc) |
   | Ô "Báo khách sự cố" phía thẻ LĐ chỉ có "Không cần làm", Sale phải sang deal mới đánh xong | giao diện | nhỏ |
   | Không ghi được chi phí sửa ống nước / bên chịu | thiếu chức năng (TRÌNH) | gây phiền |
6. **Đề xuất:** như vòng 7 (lưu sự cố "Thiếu ảnh" + nhắc bổ sung, vẫn báo đủ người theo mức). Hướng dẫn "?" thêm mục "Thêm ô cho vai khác". Ô "bên chịu" + số ước tính: **TRÌNH ANH HÙNG**.
7. **Đã bấm ở đâu:** thẻ #1 → Phát sinh → Ghi phát sinh (Huỷ); "+ Thêm ô" dưới sự cố ống nước → Sale – báo khách → Thêm ô; tab Bình luận.
8. **Trao đổi**
   | Lúc | Ai → ai | Ở đâu | Tin tới bằng gì |
   |---|---|---|---|
   | 09:40 | Đội lắp → @Thử Sale @Thử Kế Toán | Bình luận LĐ #1 | Sale: "Đã xem" + trả lời 09:47 |
   | ~09:40 | Đội lắp → ô "Báo khách sự cố" giao Thử Sale | Phát sinh LĐ #1 | (Sale ghi) |
   | 09:47 | Sale → @Thử Lắp Đặt @Thử Kế Toán | Bình luận LĐ #1 | **Chuông** ✅ |
   | 09:51 | Kế toán → @Thử Sale @Thử Lắp Đặt | Bình luận LĐ #1 | **Chuông** ✅ (phiên Kế toán đầu không chạy; phiên lần 2 được đánh thức ~09:49, thấy "TT đang xem" rồi trả lời) |

---

## L2 — KH: lắp xong khách thấy cánh trầy, đòi thay

1. **Diễn biến**
   - Tab Phát sinh → Ghi phát sinh → Sự cố → mức **"Xử lý tại chỗ"** + tích **"Cần xưởng xử lý"** (mức "Thiếu / sai hàng" bắt ảnh như vòng 7) → `[THỬ-V8-LAP] L2: … cánh tủ dưới số 2 bị trầy 3cm, đòi thay cánh` → Lưu ✅.
     Phát sinh (4); khối Lệnh lắp đặt "Sự cố chưa đóng (4)". **Không ô phiếu nào tự mở.**
   - "+ Thêm ô" dưới sự cố mới → **Xưởng** → hộp "Thêm ô Xưởng": ô **"Thẻ nhận ô" chỉ có "— Máy tự chọn —"**, gõ lời ghi → Thêm ô →
     báo **"Không có thẻ của phần này trong cùng công ty với deal — báo trực tiếp bên đó"**. Sai: SX #26 / #28 cùng công ty Phúc Đạt (đội lắp có lẽ không thấy thẻ SX nên máy không tìm được thẻ). Lời ghi đã gõ mất.
   - Bình luận: gõ `@Thử Sản` → không gợi ý; `@Th` → chỉ Thử Kế Toán, Thử Sale. **Thử Sản Xuất không nhắc được** dù đã là thành viên thẻ. (Gõ `@Thử S` có dấu cách cũng không lọc ra ai.)
   - 09:44 bình luận `@Thử Sale [THỬ-V8-LAP] L2: … không thêm được ô Xưởng … không @ được Thử Sản Xuất … nhờ chị báo khách và nhắc xưởng tạo đơn làm lại từ thẻ SX #26`. Đánh thức Sale và Xưởng (phiên mới).
   - Sale trả lời **09:48** trong luồng: đã báo khách cánh số 2 sẽ thay, hẹn lắp cùng lần 2. **Sale cũng không nhắc được xưởng đúng chỗ**: không thấy thẻ SX #26/#28 ở mục Sản xuất, trang Dự án #26 không có nút Nhắc, trên deal không @ được Thử Sản Xuất; Sale bấm "Nhắc #28" và @Tất cả ở deal #305; PM nhắc xưởng ở SX #23.
   - **Xưởng** (phiên lần 2, đánh thức ~09:49) bấm "Tạo đơn làm lại" → chuông đội **09:58** "Đã tạo đơn làm lại [Sản xuất #30] … Ngày lắp lần 2: 22/12/2026" ✅ và 09:59 "Thử Sản Xuất thêm bạn vào [Sản xuất #30] — vai Tham gia".
     Thẻ #1: "Đơn làm lại đang chờ **(3)**" có #30 "Tiếp nhận lệnh · xưởng dự kiến xong 19/12 · lắp lần 2 22/12" ✅; sự cố L2 ghi "· đơn làm lại #30" ✅.
     Nhưng: bấm tin "thêm bạn vào Sản xuất #30" **không mở được thẻ** (đội lắp không có phần Sản xuất) → được thêm vào thẻ SX mà không đọc được, không bình luận được ở đó. Không có ô việc mới cho đội ("Xếp lịch lắp" lần 2 của #30). Xưởng không bình luận gì cho đội (không @ được qua thẻ LĐ).
2. **Kết cục:** **tự giải trong hệ thống, nhưng không qua bình luận.** Xưởng nhận được nhờ tích "Cần xưởng" (tin hệ thống) và tạo đơn làm lại #30 trong ~14 phút. Bình luận / @ / "Thêm ô Xưởng" đều không tới được xưởng; Sale cũng không @ được xưởng; tin đi vòng qua PM ở SX #23. Lần lắp 2 của #30 (22/12) vẫn không xếp được (xem L4).
3. **Chức năng đã dùng:** sự cố + "Cần xưởng" (507), Thêm ô Xưởng (542), bình luận.
4. **Hướng dẫn "?":** như vòng 7.
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Đội lắp **không @ được quản đốc xưởng** trên thẻ Lắp đặt, kể cả khi đã thêm xưởng làm thành viên | thiếu chức năng / lọc theo quyền | **chặn việc** (trong luật vòng 8: trao đổi chỉ qua bình luận) |
   | "Thêm ô Xưởng" từ thẻ Lắp đặt báo "không có thẻ cùng công ty" — sai lý do; ô không tạo được; lời ghi mất | lỗi (quyền xem thẻ SX của đội lắp) + chữ sai | **chặn việc** (không có đường hệ thống nào để đội giao việc cho xưởng) |
   | Mức "Thiếu / sai hàng" bắt ảnh → hạ mức → Sale không được báo tự động | như L3 | gây phiền |
6. **Đề xuất:** [đề xuất] danh sách @ của thẻ trong chuỗi deal có phụ trách các thẻ cùng chuỗi; "Thêm ô Xưởng" từ thẻ Lắp đặt tự gắn vào thẻ SX của chuỗi (máy chủ tìm, không cần đội thấy thẻ); câu lỗi nói đúng lý do.
7. **Đã bấm ở đâu:** thẻ #1 → Phát sinh → Ghi phát sinh → Lưu; + Thêm ô → Xưởng → Thêm ô; tab Bình luận.
8. **Trao đổi**
   | Lúc | Ai → ai | Ở đâu | Tin tới bằng gì |
   |---|---|---|---|
   | 09:44 | Đội lắp → @Thử Sale (Xưởng chỉ ghi tên chữ thường) | Bình luận LĐ #1 | Sale: "Đã xem" + trả lời 09:48; đội nhận **chuông** ✅ |
   | 09:44 | Đội lắp → Xưởng | (không @ được) | Đánh thức phiên Xưởng; **tin bình luận không tới xưởng** (không phải người được nhắc) |

---

## L4 — LỖI: giao 2 đơn cùng giờ cho một đội; đổi đội

1. **Diễn biến**
   - Kanban Lắp đặt vẫn chỉ **một thẻ** (#1); Bảng điều phối đội tuần 07–13/12: "Chưa có đội lắp nào…"; tuần 14–20/12: hàng "Thử Lắp Đặt" có #1 Lấy + Lắp ngày 19/12, kèm địa chỉ mới của S4 ("[THỬ-V8-SALE] 15 Đường Đúng…") ✅. Nút "Tuần sau" một lần bấm là đổi (vòng 7 phải bấm hai lần).
   - **Không dựng được 2 đơn cùng giờ:** đội lắp không tạo thẻ Lắp đặt; đơn làm lại #27/#28 không có thẻ Lắp đặt riêng. Giống vòng 7.
   - Thử **xếp lần lắp 2 của #28 (22/12)**: bút "Đổi lịch #1" → Ngày lấy hàng 22/12 → hộp hiện ngay **"Ngày lấy hàng sau ngày lắp"**, thêm ô "Lý do đổi lịch đã hẹn *", **nút Lưu tắt**. Thẻ #1 chỉ có một ngày lắp (19/12) → **lần 2 không xếp được trên giao diện**. Huỷ.
   - Tiêu đề hộp vẫn ghi "ngày lắp 19/12/2026 **(đổi ở deal)**".
   - Ô **Đội (phụ trách)**: vẫn liệt kê **toàn bộ ~27 người của công ty** (kế toán, Sale, xưởng, quản trị…), không lọc người lắp. Chọn "Thử Kế Toán" → hiện câu "Đổi đội: người tham gia của đội cũ được gỡ khỏi thẻ…".
   - Cuối vòng (~10:08) bấm **Lưu** với đội "Thử Kế Toán" → chặn **"#1: Vị trí mới nằm ngoài phạm vi của bạn"**, câu lỗi vẫn hiện **sau hộp thoại**, hộp vẫn mở — y vòng 7. Huỷ. "Đội cũ còn thấy thẻ / SĐT không": **không kiểm được** (vai Đội lắp không đổi được đội; không có tài khoản Điều phối).
   - Menu "Thao tác" của thẻ có mục "Đổi phụ trách" (chưa bấm — cùng luật phạm vi).
   - Môi trường: lúc ~09:55–10:08 máy chủ rất chậm (phản hồi 9–23 giây, banner "Máy chủ đang bận, chưa tải xong"); một lần Bảng điều phối báo sai **"Công ty đang chọn chưa dùng mục Lắp đặt – Vận chuyển. Nhờ quản trị bật…"**, menu chỉ còn Nhân sự / Hệ thống; tải lại thì đủ.
2. **Kết cục:** **bế tắc với tài khoản đang có** (như vòng 7): không dựng được 2 đơn cùng giờ, vai Đội lắp không đổi được đội. **Lần lắp 2 không xếp được** — chặn việc thật của hệ thống.
3. **Chức năng đã dùng:** Bảng điều phối, hộp Đổi lịch (470, 496), địa chỉ lắp trên lịch (537).
4. **Hướng dẫn "?":** như vòng 7 (không nói đổi đội cần vai điều phối).
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | **Lần lắp 2 (#28, 22/12) không xếp được**: một thẻ Lắp đặt chỉ một ngày lắp; ngày lấy hàng sau ngày lắp bị chặn | thiếu chức năng (thẻ lần 2 / ô ngày lần 2) | **chặn việc** (vòng 7 đã nêu, chưa sửa) |
   | Không dựng được 2 đơn cùng giờ | dữ liệu thử + đúng luật | — |
   | Ô Đội liệt kê mọi nhân viên công ty | thiếu chức năng (vòng 2, 6, 7) | gây phiền |
   | "ngày lắp … (đổi ở deal)" sai cho thẻ có ngày lắp riêng | chữ sai | nhỏ |
6. **Đề xuất:** như vòng 7 + [đề xuất] đơn làm lại có ngày lắp lần 2 thì sinh **thẻ Lắp đặt lần 2** (hoặc dòng "lần lắp" riêng có ngày lấy / lắp) để điều phối xếp được.
7. **Đã bấm ở đâu:** Bảng điều phối đội → Tuần sau → bút "Đổi lịch #1" (đặt 22/12, Huỷ; đổi đội, Lưu → bị chặn, Huỷ).
8. **Trao đổi:** không có bình luận riêng cho L4. Kết quả "lần 2 không xếp được" đã báo PM + Sale trong luồng S2 (LĐ #1, ~10:00).

---

## Chấm cuối vòng 8 (vai đội lắp)

| Tình huống | Kết cục | Chặn việc? |
|---|---|---|
| L1 khách vắng | Tự giải, nhờ Sale qua bình luận (Sale dời ngày lắp deal) | Không |
| L2 cánh trầy | Xưởng nhận nhờ "Cần xưởng" (tin hệ thống), tạo #30; **bình luận / @ / Thêm ô Xưởng không tới được xưởng** | **Có** (trong luật vòng 8: không trao đổi được với xưởng qua bình luận) |
| L3 khoan hỏng ống nước | Sale biết + báo khách nhờ "Thêm ô" + @; chi phí / bên chịu làm ngoài hệ thống (TRÌNH) | Không (gần) |
| L4 trùng giờ, đổi đội, lần lắp 2 | Bế tắc với tài khoản thử; **lần lắp 2 (22/12) không xếp được** | **Có** (lần lắp 2) |
| S2 (tham gia) | Đội không đọc được deal #305; trả lời được ở LĐ #1 nhưng ngày lần 2 chỉ nằm trong bình luận | (cùng gốc L4) |
| S4 (tham gia) | Chuông + thẻ + lịch đều đổi địa chỉ | Không |
| X2 (tự tới) | Duyệt dời ngày (của xưởng, và cả đề nghị của chính đội) không sang thẻ LĐ; ngày lắp thẻ LĐ không ai sửa được | **Có** |
| X3 (tham gia) | Không được @ (không có đường bình luận giữa xưởng và đội) | — |

**Số chặn việc: 3** — (1) đội lắp ↔ xưởng không trao đổi được qua bình luận / ô (không @ được, "Thêm ô Xưởng" báo sai lý do, đội không mở được thẻ SX, xưởng thêm đội vào thẻ SX cũng vô ích); (2) lần lắp 2 của đơn làm lại không xếp được (vòng 7 đã nêu); (3) ngày lắp riêng của thẻ LĐ không ai sửa được — duyệt đề nghị dời ngày (của xưởng hay của chính đội) chỉ đổi deal + thẻ SX, thẻ LĐ / lịch lắp giữ ngày cũ (X2).
Gần chặn việc: sự cố mức Ảnh hưởng / Thiếu hàng bắt ảnh (từ vòng 7); Sale của deal không có sẵn trong @ của thẻ LĐ.

**Câu hỏi chính của vòng** (chỉ bình luận + @ + chuông có phối hợp được không), phía đội lắp:
- Với **Sale**: được, sau khi tự thêm Sale vào thẻ. Mọi @ tới chuông trong 1–3 phút; "Đã xem" và "đang xem" giúp biết người kia đọc chưa.
- Với **Kế toán**: được (Kế toán đã là thành viên thẻ từ vòng 6).
- Với **Xưởng**: **không**, cả hai chiều.
- Với **PM**: được ở LĐ #1; **không** ở deal #305 (đội lắp không mở được deal, 3 lần đánh thức "xem deal #305" → tin không tới).
- Bấm tin chuông @ luôn mở thẻ ở tab Công việc, phải tự bấm sang tab Bình luận.

---

## Kiểm lại chỗ đã sửa của vòng 7 (542–544)

| Chỗ | Kết quả vòng 8 |
|---|---|
| "Đơn làm lại đang chờ" giữ tới khi lắp lần 2 xong (543) | ✅ "Đơn làm lại đang chờ (2)": #27 "xưởng đã xong · lắp lần 2 19/12", #28 "Tiếp nhận lệnh · xưởng dự kiến xong 19/12 · lắp lần 2 22/12"; câu "Chưa nên nghiệm thu…". Khối này hiện chậm ~2 giây sau khi mở thẻ |
| Ô "Xếp lịch lắp" lần 2 không tự đóng theo lịch lần 1 (542) | ⚠ Ngay sau khi xoá rồi đặt lại ngày lấy hàng 19/12 (09:38–09:39): ô "Xếp lịch lắp cho phát sinh: Kính có phí" (hạn 12/12) **vẫn mở**. Nhưng tới ~09:47 ô này thành **"Xong 08/12/2026"** (thanh tiến độ 50% → 75%); đội không bấm; Lịch sử thẻ không ghi ai / vì sao đóng (có thể tự đóng chậm, hoặc vai khác đóng từ deal — chưa xác định). |
| Ô cho lần 2 của đơn làm lại mới (#30) | ✗ Xưởng tạo #30 có ngày lắp lần 2 22/12 nhưng **không có ô "Xếp lịch lắp" nào mở cho đội**. |
| Ô lần 2 của #27 / #28 | Hai ô vòng 7 ("Sự cố", "Sự cố xưởng") đã đóng từ 07/12 vẫn đóng — không ai mở lại → lần 2 của #27/#28 không còn ô nhắc nào |
| Sự cố có tới Sale không | ✗ Mức tại chỗ vẫn không báo Sale tự động; mức báo Sale (Ảnh hưởng / Thiếu hàng) bắt ảnh. Đi vòng được bằng "Thêm ô Sale – báo khách" + @nhắc |
| Xếp được lần lắp 2 trên giao diện không | ✗ Không (xem L4) |
| Tin chuông mở thẳng tab (543) | ✗ Với tin @nhắc bình luận: mở tab Công việc, không mở tab Bình luận |
| "Lưu lịch lấy hàng" lỗi máy chủ (vòng 7) | ✅ Lưu ngay |

## Tham gia S2, S4, X3

- **S4** (Sale sửa địa chỉ lắp): chuông **09:42** "Địa chỉ lắp của [Lắp đặt – Vận chuyển #1] … đổi: [THỬ-V7-SALE] 22 Đường Sửa Lại… → [THỬ-V8-SALE] 15 Đường Đúng, Quận Thử (S4 sửa số nhà). Lý do: … Kiểm lại phí vận chuyển." ✅ (tin hệ thống, không phải bình luận).
  Thẻ #1: mô tả + ô Địa chỉ lắp đổi ✅; Bảng điều phối đội và **Lịch lắp tuần 19/12** (Giao + Lắp) hiện địa chỉ mới ✅.
  Sale @nhắc 09:48 nhờ kiểm chuông + lịch → chuông ✅ → đội trả lời trong luồng 09:51.
  Tác dụng phụ: Lịch lắp tuần ghi người của thẻ "Thử Lắp Đặt · Thử Kế Toán · Thử Sản Xuất · Thử Sale" — Sale / Kế toán / Xưởng hiện như người đi lắp, vì đội phải thêm họ vào thẻ mới @ được (gây phiền: lẫn đội lắp thật với người chỉ theo dõi).
- **S2** (khách đòi ngày lắp chắc chắn): Sale hỏi ở **deal #305** — đội lắp **không đọc được** (không có phần CRM; bấm tin chuông "thêm bạn vào [CRM #305]" và liên kết "Thẻ #305" trên thẻ LĐ đều không mở deal; ô tìm `#305` quay mãi không ra). Ba lời đánh thức "có bình luận mới ở deal #305" (PM, Sale) → **tin không tới**.
  PM chuyển câu hỏi sang LĐ #1 lúc **09:56** (`@Thử Kế Toán @Tất cả`) → chuông đội ✅ ("Nguyễn Quản Trị nhắc bạn…", tức @Tất cả trên thẻ LĐ có tới phụ trách).
  Đội trả lời trong luồng **~10:00** (@Nguyễn Quản Trị @Thử Sale): lần 1 lấy + lắp 19/12; lần 2 (#28 + #30) 22/12 nếu xưởng xong 19/12 — **chỉ ghi ngoài hệ thống**, vì không xếp được lần 2 (L4). Đánh thức PM + Sale.
  Kết cục S2 phía đội: **trả lời được ngày, nhưng ngày lần 2 không nằm trên lịch nào** — Sale nói với khách một ngày mà hệ thống không giữ. Mức: **chặn việc** (cùng gốc L4).
- **X2** (không giao, tự tới): Sale @Tất cả ở LĐ #1 **10:02**: xưởng đề nghị dời lắp 19/12 → 18/12 (khách giục), Sale bấm "Đồng ý dời" 09:58, nhưng LĐ #1 vẫn Lắp 19/12 / Lấy 19/12 (hộp duyệt chỉ đổi SX #23, #29). Chuông đội ✅ tin @ của Sale; **không có tin máy nào về việc dời ngày**.
  Đội đặt lại Lấy hàng 18/12 (hỏi "Lý do đổi lịch đã hẹn *", lưu được sau ~15 giây vì máy chủ bận) ✅. **Ngày Lắp của thẻ vẫn 19/12** ("hạn riêng của thẻ", "Sale hẹn khách"): đội không sửa được, chỉ có "Xin dời ngày lắp". Trả lời Sale trong luồng ~10:05, nhờ Sale sửa ngày lắp.
  Sale trả lời **10:18**: deal #305 đã "Ngày lắp hẹn khách 18/12" sau khi duyệt (SX #23 cũng 18/12), **Sale không sửa được ngày lắp của LĐ #1**; ngày đúng với khách: lấy + lắp 18/12, lần 2 22/12. Tức là **không ai trên giao diện sửa được ngày lắp riêng của thẻ LĐ #1**.
  Đội thử nút **"Xin dời ngày lắp"** (hộp: "Sale duyệt thì ngày lắp đổi cả chuỗi, xưởng và đội lắp được báo"): 19/12 → 18/12 — chọn ngày sớm hơn thì ô "Bên gây trễ" biến mất và ô Lý do đổi chỗ (chữ đã gõ rơi mất, phải gõ lại) → Gửi → "Đã gửi đề nghị" ✅. Bình luận @Thử Sale 10:25 nhờ duyệt, đánh thức Sale.
  Sale trả lời **10:32**: duyệt lúc ~10:31 (hai lần 10:26 báo "Máy chủ đang bận"); hộp duyệt chỉ liệt kê SX #23, #29, #31, **không có LĐ #1**. Chuông đội 10:31 "Đề nghị dời ngày lắp [CRM — Kinh doanh #305] … 9/12/2026 → 18/12/2026: đã duyệt bởi Thử Sale" (ngày cũ hiện "9/12", có thể thiếu chữ số). **Thẻ LĐ #1 vẫn Lắp 19/12** sau khi duyệt — đề nghị gửi từ chính thẻ LĐ cũng không đổi ngày lắp của thẻ LĐ, trái với câu trong hộp "Sale duyệt thì ngày lắp đổi cả chuỗi".
  → Ngày lắp riêng của thẻ LĐ #1 **không ai sửa được trên giao diện** (đội: không có ô; Sale: không có ô; đề nghị đã duyệt: không chạy tới). Lịch lắp tuần / Bảng điều phối vẫn ghi lắp 19/12 trong khi khách được hẹn 18/12. Mức: **chặn việc** (đội đi theo lịch sẽ sai ngày).
  Chỗ hở: **duyệt đổi hạn ở thẻ SX không chạy sang thẻ Lắp đặt cùng chuỗi, cũng không báo đội lắp** — đội chỉ biết nhờ Sale @nhắc. Mức: gây phiền, gần chặn việc (đội đi sai ngày nếu Sale quên nhắc).
- **Sau khi báo xong (~10:10):** Xưởng đánh thức "có bình luận mới ở SX #30" → chuông đội **không có tin**, thẻ SX #30 không mở được → **tin không tới**. PM đánh thức "có bình luận mới ở LĐ #1" → LĐ #1 vẫn 14 bình luận, không có gì mới (lời đánh thức tới trước khi bình luận lưu, hoặc nhầm thẻ).
- **X3**: không được @nhắc trong vòng (Xưởng không @ được đội trên thẻ LĐ, đội không mở được thẻ SX). Phần đội thấy được của đơn làm lại #27/#28/#30 ghi ở "Kiểm lại chỗ đã sửa" và L2.

## Ghi chép chung về trao đổi

- **Bình luận "@Tất cả" mở đầu của PM trên deal #305 (09:33) không tới chuông đội lắp.** Chuông chỉ có "Nguyễn Quản Trị thêm bạn vào [CRM — Kinh doanh #305] — vai Tham gia" (09:31). Đội lắp không biết vòng đã mở đầu ở deal.
- Thẻ hiện "TS đang xem" khi Sale mở cùng thẻ — biết người kia đang đọc (tốt).
- Dòng "Đã xem: Thử Sale" dưới tin — biết tin đã tới (tốt).
- Chuông: tin @nhắc nằm trên cùng, đọc được đủ dòng đầu.

## Dữ liệu thử đã tạo trên dev
- LĐ #1: "Giao không thành" lần 2 (hàng về kho đội); ngày lấy hàng 19/12 (xoá → đặt lại).
- LĐ #1: thành viên mới Thử Sale, Thử Sản Xuất (Tham gia).
- LĐ #1: 7 bình luận `[THỬ-V8-LAP]` (L1, L1 trả lời, L3, L2, S4, S2, X2).
- LĐ #1: ngày lấy hàng cuối cùng **18/12** (X2, có lý do); ngày lắp vẫn 19/12.
- LĐ #1: ô "Báo khách sự cố" (Sale) trên sự cố ống nước vòng 7.
- LĐ #1: sự cố `[THỬ-V8-LAP] L2: … cánh tủ dưới số 2 bị trầy 3cm…` mức Xử lý tại chỗ + Cần xưởng, đang mở.
