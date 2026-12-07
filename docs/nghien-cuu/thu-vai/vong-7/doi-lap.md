# Vòng 7 — Điều phối / đội lắp: tình huống L1–L4

Ngày 07/12/2026 · tài khoản "Thử Lắp Đặt" (vai Đội lắp đặt), công ty Nhôm Kính Phúc Đạt (đã bật Lắp đặt) · web `http://localhost:5174`.
**Cách làm: chỉ bấm / gõ trên giao diện** (luật vòng 7 của người dùng 07/12): không gọi API, không SQL / PGlite, không chạy lệnh trong trang, không đọc mã thay bấm.
Đọc chữ trên trang bằng công cụ đọc trang của trình duyệt (như người nhìn màn hình). Không sửa code, không commit.

Lúc bắt đầu khung trình duyệt ở trang đăng nhập → đã báo PM; người dùng đăng nhập lại, rồi bấm tiếp.

## Trang thẻ dùng chung
LĐ #1 "[THỬ-V6-XUONG] Làm lại 2 tấm tủ dưới (cắt sai)" — deal #305, thẻ SX #26. Cột "Tiếp nhận", lấy hàng 18/12 08:00, lắp 19/12.
Thẻ ghi **"Lắp đặt tạm · chờ xưởng bàn giao"** (SX #26 còn ở "Tiếp nhận lệnh").

---

## L3 — LỖI: đội khoan hỏng ống nước nhà khách

1. **Diễn biến**
   - Mở nút "?" → "Hướng dẫn trang này" (trang Lắp đặt – Vận chuyển). Mục "Báo sự cố tại công trình" chỉ đúng đường: mở thẻ → khối Phát sinh → Ghi phát sinh → loại Sự cố → chọn mức → mô tả → ảnh → Lưu.
     (Khi khung chi tiết thẻ đang mở, nút "?" bị che — phải đóng thẻ mới bấm được.)
   - Thẻ #1 → tab **Phát sinh** → **Ghi phát sinh** → loại **Sự cố** → mức **"Ảnh hưởng ngày hoặc tiền"** (báo điều phối và Sale) → "Sự cố gì": "[THỬ-V7-LAP] Thợ khoan trúng ống nước âm tường bếp, nước rò, đã khoá van tổng" → **Lưu phát sinh**.
     → Không lưu. Câu báo **"Chụp ít nhất một ảnh sự cố"** nằm ở ô Ảnh phía trên, xa nút Lưu; màn đang cuộn ở nút Lưu nên lần đầu không thấy câu báo, tưởng bấm không ăn.
     Trình duyệt thử của phiên không chọn được tệp ảnh → **sự cố chưa lưu được trong vòng này**. Đã bấm Huỷ.
   - Tab Phát sinh → **Thêm phân công** (lần bấm đầu hộp mở chậm ~1 giây) → Tiêu đề "[THỬ-V7-LAP] Sửa ống nước khoan hỏng nhà khách" →
     Nguồn **"Lỗi từ nhân viên"** → hiện thêm ô **Khối gây lỗi** → chọn Lắp đặt; Khối phân công Lắp đặt; Loại phát sinh "Sự cố";
     **Bộ phận** chỉ hiện "Kế toán", "Vận chuyển - Lắp đặt" (theo người trong dự án, 539) → chọn "Vận chuyển - Lắp đặt" → ô **Người chịu trách nhiệm chính** chỉ còn "Thử Lắp Đặt" ✅ →
     hạn 09/12/2026 → **Tạo phân công**.
     → Lần 1: **"Lỗi máy chủ"**. Bấm lại lần 2: "Đã tạo phân công. Tải ảnh / tệp ở cuối hộp nếu cần." Danh sách "Phân công phát sinh" thành 2 việc, **không bị trùng**; dòng mới có nhãn "Lỗi NV · Lắp đặt".
   - Ô "Thêm người vào dự án (cùng bộ phận đã chọn)" liệt kê người ngoài dự án cùng bộ phận lắp (một nhân viên dev có tên thật — **không thêm**, không ghi tên).
   - Nhắn Sale và kế toán hỏi có thấy gì trên giao diện (chuông, Dự án deal #305, công nợ) — xem mục cuối.
   - **Đi tiếp không có ảnh** (người dùng chọn 07/12 "bỏ việc ảnh trên giao diện"; như thợ ngoài công trình không chụp được ảnh): mở lại form, **hạ mức xuống "Xử lý tại chỗ"** (mức không bắt ảnh), giữ nguyên mô tả → **Lưu** ✅.
     Phát sinh (2): "Sự cố · Không phí · **Xử lý tại chỗ** · Đang mở — [THỬ-V7-LAP] Thợ khoan trúng ống nước…". Không có ô phiếu nào tự mở (mức tại chỗ).
     **Hệ quả của việc hạ mức:** mức "tại chỗ" chỉ báo **điều phối**; **Sale không được báo** vụ khoan hỏng ống nước nhà khách — đúng là chuyện Sale phải biết để nói với khách.
2. **Kết cục:** **tự giải trong hệ thống một phần, sai mức.** Ghi được việc phải làm ("Lỗi từ nhân viên", khối Lắp đặt, người giữ, hạn) và ghi được sự cố — nhưng chỉ ở mức "tại chỗ" vì không có ảnh, nên Sale không biết.
   **Ai chịu tiền: giao diện không có cách ghi** (đúng: TRÌNH anh Hùng).
3. **Chức năng đã dùng:** báo sự cố theo mức (471, 507 — ô "Cần xưởng xử lý"), bắt ảnh khi ảnh hưởng (mới), phân công phát sinh nguồn "Lỗi từ nhân viên" + khối gây lỗi (538 PS13), người theo thành viên dự án + bộ phận (539).
4. **Hướng dẫn "?":** **có**, chỉ đúng các bước báo sự cố. Thiếu: không nói rằng mức "Ảnh hưởng" **bắt buộc ảnh** (chỉ nói "Ảnh sự cố: bấm Chụp / chọn ảnh…"); không có mục cho "Thêm phân công phát sinh / Lỗi từ nhân viên" trên trang Lắp đặt.
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Câu "Chụp ít nhất một ảnh sự cố" hiện xa nút Lưu, không cuộn tới | lỗi giao diện (thông báo) | gây phiền |
   | Không có ảnh thì không ghi được mức "Ảnh hưởng" → người dùng **hạ mức** để lưu → Sale không được báo. Luật bắt ảnh đẩy người ta ghi sai mức | thiếu đường "ghi trước, bổ sung ảnh sau" | **gây phiền (gần chặn việc)** |
   | Phiên thử không chọn được tệp ảnh (giới hạn công cụ, không phải hệ thống) | — | — |
   | Tạo phân công lần đầu "Lỗi máy chủ", lần hai được | lỗi (không lặp lại được để biết nguyên nhân) | gây phiền |
   | Không ghi được ai chịu tiền sửa ống nước, không có ô số tiền ước tính | thiếu chức năng (TRÌNH) | gây phiền |
   | Nút "?" bị che khi khung chi tiết thẻ mở | giao diện | nhỏ |
6. **Đề xuất:** [đề xuất] cho lưu sự cố mức "Ảnh hưởng" **chưa có ảnh** với nhãn "Thiếu ảnh" + nhắc bổ sung trong N giờ (vẫn báo Sale ngay); lỗi "thiếu ảnh" cuộn tới ô Ảnh và hiện ngay cạnh nút Lưu; hướng dẫn ghi rõ "mức Ảnh hưởng / Thiếu hàng bắt ảnh". Ô "bên chịu" + số ước tính: **TRÌNH ANH HÙNG** (đã thống nhất 4 vai vòng 5).
7. **Cách xác nhận:** bấm thật.
8. **Vai khác trả lời (bấm thật của họ):**
   - **Kế toán:** chuông **không có tin nào** về sửa ống nước / deal #305 / khoản tiền (chỉ có "Thử Lắp Đặt thêm bạn vào [Lắp đặt #1] — vai Tham gia").
     Menu "Thử Kế Toán" không có CRM / Dự án; gõ đường dẫn thì Hoá đơn báo "Lỗi máy chủ", Công nợ báo "Chưa đăng nhập" (phiên kế toán bị đè — xem dưới).
     Ghi chi phí sửa ống nước: **giao diện không có cách** (không ô tiền, không "bên chịu", không sổ chi).
   - **Sale** (bấm thật, chuông + trang Dự án #305): **không có tin / dòng nào** về khoan hỏng ống nước; phân công phát sinh "Lỗi từ nhân viên" cũng không hiện ở khối việc tiếp theo của Dự án.
     → Xác nhận hệ quả của việc hạ mức: Sale không biết đội làm hỏng ống nước nhà khách.
   - Ghi chú môi trường: bốn phiên cùng mở `localhost:5174` dùng chung chỗ lưu đăng nhập → vai này đăng nhập đè mất phiên vai kia. PM đổi: đội lắp dùng `lapdat.localhost:5174`.

---

## L1 — KH: tới nơi khách vắng nhà

1. **Diễn biến**
   - Thẻ #1 bị khoá: bấm bước "Lên lịch giao" → *"Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất #26 … đang ở 'Tiếp nhận lệnh'). Chờ xưởng tới cột 'Bàn giao Lắp đặt' rồi mới chuyển cột"*.
     Nhắn xưởng. Xưởng trả lời: thẻ SX **không có cột nào tên "Bàn giao Lắp đặt"** (chỉ 5 bước tới "Hoàn thành – đóng gói"); xưởng đưa SX #26 tới cột cuối → thẻ #1 hết khoá.
   - Kéo thẻ trên Kanban không ăn (kéo thả); dùng nút **"Chuyển giai đoạn"** trên thẻ → Lên lịch giao ✅ → mở thẻ, bấm bước **Vận chuyển** trên tiến trình ✅ (công ty này chưa đặt cổng giao hàng ở cột nào, nên không bị chặn tiền).
   - Trong khối Lệnh lắp đặt thấy **"Đơn làm lại đang chờ (1): #27 … xưởng dự kiến xong 19/12/2026 — Chưa nên nghiệm thu: hàng này chưa có thẻ Lắp đặt riêng"** ✅ (495).
   - Bấm **"Giao không thành…"** → hộp: Hàng về đâu (Về xưởng / Về kho đội lắp), Lý do, Ngày lấy hàng mới (gợi ý *"Không sau ngày lắp 19/12/2026"*).
     Chọn "Về kho đội lắp", lý do "[THỬ-V7-LAP] Khách vắng nhà, gọi 3 lần không nghe; hàng giữ ở kho đội", ngày mới 19/12/2026 → **Ghi** →
     **báo lỗi "Ngày lấy hàng 19/12/2026 sau ngày lắp 14/12/2026 — xin Sale dời ngày lắp trước, hoặc để trống ngày lấy hàng"**.
     Hộp nói ngày lắp 19/12 (ngày lắp riêng của thẻ làm lại) nhưng máy chủ so với **14/12** (ngày lắp của deal) → **lệch**.
   - Để trống ngày mới → Ghi: ✅ "Giao không thành: 1 lần — lấy hàng 18/12/2026 · hàng về kho đội · [lý do] — Thử Lắp Đặt"; ô "Lấy hàng" ở đầu thẻ thành "Chưa đặt"; thẻ vẫn ở cột Vận chuyển.
   - Hẹn lần 2: ô **Ngày lấy hàng** trên thẻ → 19/12/2026 → **Lưu lịch lấy hàng** → quay ~15 giây rồi **"Lỗi máy chủ"**; bấm lại: hết lỗi. Đóng / mở thẻ: "Lấy hàng 19/12", Kanban "Giao 19/12 · Lắp 19/12" ✅ (lưu được — không rõ lần nào lưu).
   - **Tác dụng phụ:** sau khi đặt ngày lấy hàng, hai ô phiếu phát sinh **"Xếp lịch lắp cho phát sinh: Sự cố…" tự đóng** (Việc 2/3, cột Vận chuyển 2/2 — 538 PS4 "thẻ Lắp đặt có ngày lấy hàng mới → đóng").
     Nhưng ô đó là để xếp lịch cho **lần lắp 2 của đơn làm lại SX #27**, mà SX #27 **chưa có thẻ Lắp đặt** → việc nhắc biến mất, lần 2 không còn ai được nhắc.
2. **Kết cục:** **tự giải trong hệ thống** (ghi giao không thành, hẹn lại), sau khi **nhờ xưởng** mở khoá; phải đi vòng (để trống ngày trong hộp, đặt ngày ở ô riêng).
3. **Chức năng đã dùng:** khoá "Lắp đặt tạm" (279), giao không thành (495), đơn làm lại trên thẻ Lắp đặt (495), lịch lấy hàng một nút Lưu (470), ô phiếu phát sinh tự đóng (538).
4. **Hướng dẫn "?":** có mục "Ghi giao hàng không thành (khách không nhận, xe hỏng)" (chưa mở chi tiết vì bước trên màn đã rõ). Câu khoá trên thẻ nói cột **"Bàn giao Lắp đặt"** — tên này không có trên thẻ SX → sai chữ.
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Hộp "Giao không thành" chặn ngày mới theo **ngày lắp của deal (14/12)**, trong khi thẻ có ngày lắp riêng 19/12 (đơn làm lại) | lỗi (cùng loại 520/530: chỗ này chưa theo ngày lắp riêng) | gây phiền (đi vòng được) |
   | Ô phiếu "Xếp lịch lắp…" cho lần 2 **tự đóng** khi đặt ngày lấy hàng trên thẻ lần 1; SX #27 chưa có thẻ Lắp đặt | lỗi luật tự đóng / thiếu thẻ lần 2 | **gây phiền** (lần 2 dễ bị quên) |
   | Câu khoá "chờ xưởng tới cột 'Bàn giao Lắp đặt'" — thẻ SX không có cột tên đó | chữ sai | gây phiền |
   | "Lưu lịch lấy hàng" quay 15 giây rồi "Lỗi máy chủ", lần sau được | lỗi / chậm | gây phiền |
   | Kéo thả thẻ trên Kanban không ăn trong trình duyệt thử (nút "Chuyển giai đoạn" thay được) | có thể do trình duyệt thử | nhỏ |
6. **Đề xuất:** [đề xuất] `giao_khong_thanh` so với ngày lắp của **thẻ** (như 520/530); câu khoá ghi đúng tên cột bàn giao của pipeline SX; ô "Xếp lịch lắp cho phát sinh" chỉ tự đóng khi **thẻ Lắp đặt của đơn làm lại** có ngày lấy hàng.
7. **Cách xác nhận:** bấm thật.
8. **Sale trả lời (bấm thật, chuông dự án nhóm #305 + trang Dự án #305):** **có** cả hai tin — 09:23 "Giao không thành lần 1 ở [Lắp đặt – Vận chuyển #1] …: [lý do]. Hàng về kho đội lắp.
   Chưa có ngày lấy hàng mới — điều phối đặt lại." và 09:24 "Ngày lấy hàng của [Lắp đặt #1] … đổi: chưa có → 19/12/2026". Cả hai **không gắn "Gấp"**.
   Trang Dự án hiện "Lấy hàng 19/12/2026", "Hạn lắp 19/12/2026" ✅. Ghi chú: tin giao không thành là tin Sale phải báo khách ngay — nên gấp (nhỏ).

## L2 — KH: lắp xong khách thấy cánh bị trầy, đòi thay
PM đổi (07/12): Deal A / B không chốt được bằng giao diện (phiếu khảo sát bắt ảnh) → dùng chuỗi có sẵn deal #305 / SX #26 / **LĐ #1**.

1. **Diễn biến**
   - Thẻ #1 → bấm bước **Lắp đặt** trên tiến trình ✅ (thẻ sang cột Lắp đặt).
   - Tab Phát sinh → Ghi phát sinh → Sự cố → mức **"Thiếu / sai hàng"** (báo điều phối, Sale và xưởng) + tích **"Cần xưởng xử lý"** → "[THỬ-V7-LAP] Lắp xong khách thấy cánh tủ dưới số 1 bị trầy 5cm, đòi thay cánh" → Lưu.
     → Lần 1: cảnh báo trùng **"Đã có phát sinh 'Sự cố' cùng ngày (Thử Lắp Đặt ghi). Nếu đúng là thêm một lần nữa, bấm Lưu phát sinh"** ✅ (tốt, nhưng câu này cũng nằm xa nút Lưu, không thấy trên màn).
     → Lần 2: **"Chụp ít nhất một ảnh sự cố"** — mức Thiếu / sai hàng cũng bắt ảnh.
   - Theo người dùng ("bỏ việc ảnh"): **hạ mức xuống "Xử lý tại chỗ"**, giữ "Cần xưởng xử lý" → Lưu ✅ (không bắt ảnh).
     Phát sinh (3): "Sự cố · Không phí · Xử lý tại chỗ · **Cần xưởng** · Đang mở". Khối Lệnh lắp đặt: "Sự cố chưa đóng (3)".
   - Không thấy ô phiếu nào tự mở trên thẻ Lắp đặt cho sự cố này (ô của xưởng, nếu có, nằm ở thẻ SX). Đã nhắn xưởng xem chuông + nút "Tạo đơn làm lại" trên SX #26.
   - Sau đó trang báo "Không kết nối được máy chủ", tải lại được; rồi **hết phiên đăng nhập** (trang chuyển về đăng nhập) → dừng, báo PM.
   - **Xưởng trả lời (bấm thật, SX #26):** (1) **có** tin chuông 09:56 "Sự cố cần xưởng xử lý ở [Lắp đặt #1] … cánh tủ dưới số 1 bị trầy 5cm…" ✅;
     (2) **có** khối "Đội lắp báo thiếu / sai hàng (2)" với nút **"Tạo đơn làm lại"** riêng cho sự cố này ✅ — nhưng sự cố mức "Xử lý tại chỗ" lại nằm dưới tiêu đề "thiếu / sai hàng" (chữ không khớp);
     (3) **không** có ô phiếu phát sinh nào tự mở cho xưởng (chỉ có ô cũ "Xử lý sự cố: Sự cố"). Xưởng chưa bấm "Tạo đơn làm lại" (em nhờ bấm để xem chuỗi đơn làm lại → ô của đội).
2. **Kết cục:** **tự giải một phần, sai mức** — ghi được sự cố và xưởng **được báo + có nút tạo đơn làm lại** (nhờ "Cần xưởng xử lý", 507); Sale **không** được báo (mức tại chỗ), trong khi khách đòi thay cánh là việc Sale phải biết.
   Không có ô phiếu tự mở nhắc xưởng (chỉ có tin chuông) → nếu xưởng bỏ qua tin thì không có việc nào treo nhắc.
   - **Xưởng bấm "Tạo đơn làm lại"** (hộp chỉ hỏi tên + ngày lắp lần 2) → **SX #28**, lắp lần 2 **22/12/2026**, hạn xưởng 19/12, "Chưa có đơn vị lắp đặt", "Chưa có hạng mục".
     Phía đội (bấm thật): chuông 10:09 **"Đã tạo đơn làm lại [Sản xuất #28] … Ngày lắp lần 2: 22/12/2026"** ✅; thẻ LĐ #1 hiện "Đơn làm lại đang chờ (1): #28 … xưởng dự kiến xong 19/12" và sự cố ghi "· đơn làm lại #28" ✅.
     **Nhưng:** không có ô việc nào mới cho đội ("Xếp lịch lắp…"), và **#27 đã biến khỏi danh sách "đang chờ"** (xưởng đưa #27 sang Hoàn thành mà không bàn giao Lắp đặt) — đội không còn thấy lần lắp 2 của #27 ở đâu.
     Đơn #28 cũng **chưa có hạng mục** → đội không biết lần 2 mang gì.
3. **Chức năng đã dùng:** sự cố + "Cần xưởng" (507), cảnh báo phát sinh trùng cùng ngày (mới), bắt ảnh theo mức (mới).
4. **Hướng dẫn "?":** mục "Báo sự cố" nói "Lỗi do xưởng (trầy, lỗi gia công, cần làm lại…): tích Cần xưởng xử lý" — đúng. Không nói mức nào bắt ảnh.
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Như L3: không ảnh thì phải hạ mức → Sale không được báo | thiếu đường "ghi trước, ảnh sau" | gây phiền (gần chặn việc) |
   | Cảnh báo trùng và câu "thiếu ảnh" hiện xa nút Lưu | giao diện | gây phiền |
   | Hết phiên đăng nhập giữa chừng; "Không kết nối được máy chủ" | môi trường dev | — |
6. **Đề xuất:** như L3 (ghi trước, bổ sung ảnh sau, vẫn báo đủ người theo mức).
7. **Cách xác nhận:** bấm thật; bước chọn ảnh không làm được (giới hạn phiên thử).

## L4 — LỖI: điều phối giao 2 đơn cùng giờ cho một đội

1. **Diễn biến** (sau khi người dùng đăng nhập lại; lần đầu menu tải chậm, chỉ hiện "Nhân sự, Hệ thống", tải lại thì đủ)
   - **Dựng 2 đơn cùng giờ: giao diện không có cách.** Kanban và bảng điều phối chỉ có **một** thẻ Lắp đặt (#1); đội lắp không có nút tạo thẻ Lắp đặt (thẻ chỉ sinh khi xưởng bàn giao);
     đơn làm lại SX #27 chưa được bàn giao Lắp đặt. Không có thẻ thứ hai để đặt trùng giờ.
   - Vẫn thử phần "đổi đội": Bảng điều phối → tuần 14–20/12 → nút bút "Đổi ngày lấy hàng hoặc đội của #1" → hộp **"Đổi lịch #1"**: Ngày lấy hàng 19/12, Giờ lấy hàng, **Đội (phụ trách)**, Giờ lắp (chia sáng / chiều).
     Tiêu đề hộp ghi "ngày lắp 19/12/2026 **(đổi ở deal)**" — sai cho thẻ làm lại có ngày lắp riêng (deal ghi 14/12).
   - Ô **Đội** liệt kê **toàn bộ 27 người của công ty** (cả kế toán, Sale, xưởng, quản trị; nhiều người tên thật) — không lọc người làm lắp đặt, không có "đội" nhóm người.
     Chọn một người → hộp hiện giải thích *"Đổi đội: người tham gia của đội cũ được gỡ khỏi thẻ, đội cũ và đội mới được báo"* ✅ (496).
     (Không gán người có tên thật: chọn tài khoản thử "Thử Kế Toán".) → **Lưu** → chặn **"#1: Vị trí mới nằm ngoài phạm vi của bạn"**.
     Tài khoản "Thử Lắp Đặt" là **vai Đội lắp đặt** (phạm vi người tham gia) nên **không đổi được đội** — đúng quyền: đổi đội là việc của điều phối.
     Câu lỗi **hiện phía sau hộp thoại** (ở đầu trang), hộp vẫn mở, chữ "vị trí mới nằm ngoài phạm vi" khó hiểu với thợ. Đã Huỷ.
   - Đầu trang bảng điều phối vẫn ghi "kéo thẻ để đổi ngày lấy hàng **hoặc đội**" với vai đội lắp — đổi ngày lấy hàng được, đổi đội thì không.
   - **Đội cũ còn thấy thẻ / SĐT không:** **không kiểm được** — không đổi được đội bằng tài khoản này; không có tài khoản điều phối để đăng nhập.
2. **Kết cục:** **bế tắc với tài khoản đang có** (không phải lỗi hệ thống): tình huống là việc của **điều phối**, mà vai thử chỉ là đội lắp; và không có thẻ thứ hai.
3. **Chức năng đã dùng:** hộp Đổi lịch (470, 496 giờ lắp chia buổi, đổi đội gỡ đội cũ), chặn đổi phụ trách ngoài phạm vi (048 `sua_ban_ghi`).
4. **Hướng dẫn "?":** có mục "Giao việc / chuyển giai đoạn / đặt hạn cho nhiều thẻ" và "Đổi ngày / giờ lấy hàng"; **không nói** đổi đội cần vai điều phối.
5. **Chỗ chưa giải được**
   | Chỗ | Vì sao | Mức |
   |---|---|---|
   | Không dựng được 2 đơn để thử trùng giờ: chỉ một thẻ Lắp đặt, đội không tạo thẻ | dữ liệu thử + đúng luật | — (ghi nhận) |
   | Ô "Đội" liệt kê mọi nhân viên công ty, không lọc người lắp, không có đội nhóm | thiếu chức năng (đã nêu vòng 2, 6) | gây phiền |
   | Đội lắp mở được hộp đổi đội, chọn xong mới bị chặn; câu lỗi khó hiểu và nằm sau hộp thoại | giao diện | gây phiền |
   | "ngày lắp … (đổi ở deal)" sai cho thẻ có ngày lắp riêng | chữ sai | nhỏ |
   | Đầu trang "kéo thẻ để đổi … đội" cho vai không đổi được đội | chữ sai | nhỏ |
   | Không có tài khoản Điều phối để thử đúng vai | môi trường thử | — |
6. **Đề xuất:** [đề xuất] ô Đội chỉ hiện khi người dùng có quyền đổi phụ trách cả công ty, và chỉ liệt kê người vai Đội lắp / Điều phối; câu lỗi "Bạn chỉ đổi được ngày lấy hàng; đổi đội nhờ điều phối"; tạo tài khoản thử vai Điều phối VC – LĐ cho vòng sau.
7. **Cách xác nhận:** bấm thật.

---

## Chấm cuối vòng 7 (vai đội lắp)

| Tình huống | Kết cục | Chặn việc? |
|---|---|---|
| L1 khách vắng | Tự giải (nhờ xưởng mở khoá; đi vòng ở hộp giao không thành) | Không |
| L2 cánh trầy | Tự giải một phần — phải hạ mức vì bắt ảnh → Sale không được báo | Không (gần) |
| L3 khoan hỏng ống nước | Tự giải một phần — hạ mức → Sale không được báo (Sale xác nhận); ai chịu tiền không có chỗ ghi | Không (gần) |
| L4 giao trùng giờ, đổi đội | Bế tắc với tài khoản thử (vai đội lắp không đổi đội; chỉ một thẻ) | Không phải lỗi hệ thống |

**Liên vai — lần lắp 2 của đơn làm lại SX #27 (xưởng bấm thật, 07/12):** xưởng **không tạo được thẻ Lắp đặt** cho #27 trên giao diện:
không có nút chọn / bàn giao đơn vị lắp trên thẻ, menu Thao tác cũng không. Hướng dẫn "?" bảo kéo thẻ vào cột có cờ "Bàn giao Lắp đặt" để hiện hộp; cột đó ở xa bên phải, không kéo tới được ở bề rộng khung,
nên xưởng dùng nút **"Chuyển giai đoạn"** → #27 vào "Hoàn thành – đóng gói" **mà hộp bàn giao không hiện**, thẻ vẫn "Chưa có đơn vị lắp đặt".
Cộng với L1 (ô nhắc "Xếp lịch lắp…" cho lần 2 đã tự đóng): **lần lắp 2 không có lệnh lắp, không còn việc nhắc ai** → đội lắp không biết phải đi lần 2. **Chặn việc (liên vai, phía xưởng gây ra, đội lắp chịu)**.
[đề xuất] nút "Chuyển giai đoạn" sang cột có cờ bàn giao phải mở hộp bàn giao (hoặc chặn như kéo thả); thẻ SX đơn làm lại có nút "Bàn giao Lắp đặt" ngay trên thẻ.

**Số chỗ chặn việc của hệ thống trong việc của đội lắp: 0; liên vai: 1** (lần lắp 2 không có thẻ Lắp đặt — xem trên). Gần chặn việc: **1** (sự cố mức Ảnh hưởng / Thiếu hàng bắt ảnh → không có ảnh thì ghi sai mức → Sale không biết; lặp ở L2, L3).
Lỗi mới đáng sửa: hộp "Giao không thành" so ngày lắp của deal thay vì của thẻ (L1); ô phiếu "Xếp lịch lắp…" cho lần 2 tự đóng khi đặt lịch lần 1 (L1); câu khoá nói cột "Bàn giao Lắp đặt" không có thật (L1).
- **L2**: Sale báo Deal A = #367 "[THỬ-V7] Bếp chữ L — anh Thử A" **chưa chốt được** (phiếu khảo sát bắt buộc tải ảnh, chờ người dùng tải) → chưa có thẻ SX / Lắp đặt. Chờ.
- **L4** (2 đơn cùng giờ một đội): cần thẻ Lắp đặt thứ hai (Deal A).
- **540** (đổi đơn vị lắp thì xoá giá công ty cũ — PM báo đã áp dev 07/12): muốn kiểm trên giao diện cần (a) một công ty lắp **thứ hai** trong hệ sinh thái để Sale đổi sang,
  và (b) một tài khoản ở công ty mới **có quyền xem giá trị thẻ**. Tài khoản "Thử Lắp Đặt" là vai Đội lắp đặt (không xem phí) và hệ sinh thái chỉ có một công ty
  → nhiều khả năng **giao diện không có cách** kiểm 540 trong vòng này; sẽ ghi lại nếu gặp.

- **Xưởng báo (07/12):** đã tạo đơn làm lại **SX #27**, lắp lần 2 ngày 21/12, **chưa gắn đơn vị lắp**. Ô phiếu "Xếp lịch lắp cho phát sinh: Sự cố xưởng" (hạn 09/12)
  giao cho đội lắp lại **trỏ về Lắp đặt #1** (lần 1). Tức là đội được giao "xếp lịch lần 2" nhưng chưa có thẻ Lắp đặt lần 2 để xếp; nếu đội đặt ngày lấy hàng mới
  trên LĐ #1 thì ô tự đóng (538 PS4) mà lần lắp 2 vẫn chưa có thẻ. Sẽ kiểm khi bấm được (cần xưởng bàn giao Lắp đặt cho SX #27).

## Tham gia S4 của Sale (Sale ghi sai địa chỉ lắp, sửa khi đã có lịch) — bấm thật phía đội
- Chuông đội **10:17**: "Địa chỉ lắp của [Lắp đặt #1] … đổi: [cũ] → [mới]. Lý do: … **Kiểm lại phí vận chuyển.**" ✅ (497).
- Thẻ LĐ #1: mô tả + ô "Địa chỉ lắp" là địa chỉ mới; **Lịch lắp tuần** (19/12, Giao + Lắp) hiện địa chỉ mới (537) ✅; Lịch sử thẻ có dòng lý do.
- Ghi chú: lịch lắp liệt kê người của thẻ "Thử Lắp Đặt · Thử Kế Toán" — kế toán đang là người tham gia thẻ lắp (từ vòng 6), không phải đội.

## Kiểm bản sửa 542–543 (bấm thật, 07/12 ~10:45)
1. **542 — đơn làm lại đã xong ở xưởng vẫn hiện:** thẻ LĐ #1 → "Đơn làm lại đang chờ **(2)**":
   - "#27 Phát sinh — … · **xưởng đã xong · lắp lần 2 19/12/2026**" ✅ (trước 542: #27 biến mất khỏi danh sách).
   - "#28 Làm lại — … · Tiếp nhận lệnh · xưởng dự kiến xong 19/12/2026 · **lắp lần 2 22/12/2026**" ✅.
   - Câu dưới đổi thành "Chưa nên nghiệm thu: hàng này đi theo thẻ Lắp đặt này — xếp ngày lấy hàng / lắp cho lần 2." ✅
   - **Còn vướng:** thẻ #1 chỉ có **một** ô ngày lắp (19/12) và ngày lấy hàng không được sau ngày lắp → lần 2 của #28 (22/12) **không xếp được trên thẻ này** (cần thẻ Lắp đặt lần 2 hoặc ô ngày lần 2). Chưa bấm thử đặt 22/12 (sẽ bị chặn theo luật đã thấy ở L1).
2. **543 — "Hướng dẫn trang này" khi đang mở thẻ:** có thêm nút **"Hướng dẫn trang này"** cố định ở góc trái dưới, bấm khi thẻ đang mở → bảng hướng dẫn **mở đè lên thẻ** ✅ (hiện chậm ~1 giây); **Esc chỉ đóng hướng dẫn**, thẻ vẫn mở ✅.
   Nút "?" ở đầu trang: lúc thẻ còn đang mở dần thì bấm được, nhưng khi thẻ đã mở hẳn thì khung thẻ **đè lên đầu trang** — bấm vào chỗ "?" lại trúng nút "Thao tác" của thẻ (mở nhầm menu Thao tác). Dùng nút góc trái dưới thì ổn.

## Ghi chép môi trường
- Lần bị đá ra trang đăng nhập trong L2 (khoảng 10:00, trang Bảng điều phối, ngay sau "Không kết nối được máy chủ") khớp lỗi PM báo đã sửa: web cũ xoá đăng nhập khi tải trang gặp lỗi máy chủ.
- Tải lại sau khi PM sửa (07/12): **không bị đá ra**; nhưng vài giây đầu menu chỉ có "Nhân sự, Hệ thống" và vùng chính trắng (danh sách phần chưa tải xong) — người dùng dễ tưởng mất phần Lắp đặt (nhỏ).

## Ghi chép thêm khi bấm
- **Bảng điều phối**: tuần 14–20/12 có thẻ #1 (Lấy 18/12 08:00, Lắp 19/12) kèm **địa chỉ lắp** dưới tên thẻ (537 ✅, bị cắt ngắn trong ô). Nút "Tuần sau" phản hồi chậm: bấm một lần không đổi, bấm lần hai nhảy 2 tuần.
- **Mô tả thẻ**: "Khách: [. K. c. sai" — tên viết tắt khách lấy từ tiêu đề deal "[THỬ-CA22] Khách cắt sai" nên ra chữ vô nghĩa (nhỏ).
- **Chuông** (4 tin): ô phiếu phát sinh 538 "Bạn có việc mới: Xếp lịch lắp cho phát sinh: Sự cố…", "Phát sinh cần bạn xử lý — … Sự cố xưởng · hạn 09/12", "Việc đến hạn ngày mai…", "Bạn được giao [Lắp đặt #1]…" — tin tới đúng đội lắp.

## Dữ liệu thử đã tạo trên dev
- Phân công phát sinh "[THỬ-V7-LAP] Sửa ống nước khoan hỏng nhà khách" trên LĐ #1 (deal #305).
- Sự cố "[THỬ-V7-LAP] Thợ khoan trúng ống nước…" mức Xử lý tại chỗ, đang mở, trên LĐ #1.
- LĐ #1: chuyển Tiếp nhận → Lên lịch giao → Vận chuyển → **Lắp đặt**; 1 lần "Giao không thành" (hàng về kho đội); ngày lấy hàng 18/12 → xoá → 19/12.
- Sự cố "[THỬ-V7-LAP] Lắp xong khách thấy cánh tủ dưới số 1 bị trầy 5cm…" mức Xử lý tại chỗ + Cần xưởng, đang mở, trên LĐ #1.
- Không đổi đội (bị chặn), không gán ai.
- (Xưởng tạo, liên quan) SX #28 đơn làm lại cho sự cố cánh trầy; SX #27 đã sang Hoàn thành không có thẻ Lắp đặt.
