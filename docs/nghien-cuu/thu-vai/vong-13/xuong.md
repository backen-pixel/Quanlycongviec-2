# Vòng 13 — Biên bản vai Xưởng (X)

Tài khoản **Thử Sản Xuất** (Quản đốc xưởng), công ty Nhôm Kính Phúc Đạt, dev, 12/12/2026, `http://xuong.localhost:5174`
(Claude in Chrome "Browser 1", tab riêng). Đã đăng nhập sẵn. Chỉ bấm, gõ, chọn trên giao diện.

## Trước khi có thẻ (21:50–21:56)

- **Kế hoạch sản xuất** (`Sản xuất › Kế hoạch sản xuất`): tuần 07–20/12, "32 đơn đã xếp · 5 chưa xếp", sức làm **3 đơn / ngày**.
  Cột trái "Chưa xếp lịch" 5 thẻ; mỗi ngày một cột có đếm `x/3` (16/12 = 5/3, 19/12 = 9/3 — quá sức làm, chỉ hiện số, không tô cảnh báo rõ).
  Dòng cuối: "ngày lắp hẹn khách do Sale giữ — muốn dời, bấm "Xin dời ngày lắp" trên thẻ Sản xuất".
  Mọi thẻ đang có chỉ mang phân loại **Tủ bếp** hoặc **Cửa**.
- **Cài đặt Sản xuất** (nhãn "Chỉ xem"):
  - Phân loại có sẵn: Tủ bếp · Cửa · Cánh kính · Khác. **Không có "Tủ áo / nội thất rời", không có "Cơ khí".**
  - Pipeline: chỉ một pipeline "Mặc định", 6 giai đoạn (Tiếp nhận lệnh → Bóc tách kỹ thuật → Gia công → Kiểm tra chất lượng → Hoàn thành – đóng gói; Huỷ lệnh), mọi giai đoạn "Không hạn".
  - **Bộ nhiệm vụ: "Chưa có bộ."** ở cả Dùng chung, Phúc Đạt · Cả công ty × Mọi loại / Tủ bếp / Cửa / Cánh kính / Khác.
    → **Thiếu cấu hình ngành cho cả 4 ngành** (kể cả Tủ bếp). Ô Công ty chỉ có "Dùng chung" và Phúc Đạt (không thấy Metalla).

## Nhật ký thô (ghi trong lúc chạy)

- 22:29 PM đánh thức: có SX #43 (N2). Chuông xưởng: nhóm "Xưởng cần xử lý (18)", #43 đứng đầu "Chưa tiếp nhận lệnh · chưa giao"; bấm tin → mở đúng thẻ #43.
- #43 N2: Sale bình luận "[S0] … Sale không @ được hai anh ở đây (danh sách @ chỉ có Tất cả)". Phân loại Cửa. Hạng mục theo m² (1,98 / 1,68 / 2 m², khoá 2 bộ).
  Vật tư "Chờ mua" tự sinh từ báo giá: 3 dòng Kính + 1 Phụ kiện, người yêu cầu Thử Sale, cần 19/12. Không thấy giá; "Cọc: Đã thu" (chỉ trạng thái, không số tiền).
- 22:30 Tiếp nhận #43 → "Đã tiếp nhận · Thử Sản Xuất 22:30", phụ trách tự thành Thử Sản Xuất. Bộ nhiệm vụ: "Chưa có việc nào"; hộp Bộ nhiệm vụ mở ra mặc định "Mọi loại" (không theo phân loại Cửa của thẻ), "Chưa có bộ", "Chỉ quản trị hệ sinh thái sửa được".
- Thêm việc tay "[THỬ-V13-X] Cắt nhôm khung cửa đi + cửa sổ", giao Thử Sản Xuất, hạn 15/12 → "Giao cho bạn · Hạn 15/12/2026".
  Danh sách "Người làm" = 26 người **cả công ty** (Sale, Kế toán, Nhân sự…), không lọc người xưởng.
  Sau khi chọn người, ô nhập nhảy con trỏ xuống "Checklist" → chữ đang gõ rơi vào checklist thành mục rác "ử Sản" (đã xoá; nút xoá ăn nhưng khung không cập nhật tới khi tải lại).
- 22:32 #44 N3 tới (không thấy trong nhóm chuông "Xưởng cần xử lý" lúc 22:35, có thể vì đã tiếp nhận). Phân loại **Khác** (không có Tủ áo). Hạng mục theo bộ (tủ áo 3 cánh 1 bộ, kệ tivi 1 bộ). "Chưa yêu cầu vật tư".
  Trước tiếp nhận: Hạn cột "Chưa có · thẻ ghi 19/12", Xưởng xong "Chưa xếp", Lấy hàng "Chưa đặt"; sau tiếp nhận tự thành 19/12.
- 22:34 Tiếp nhận #44 (lần bấm đầu khung thẻ tự đóng, mở lại thì đã tiếp nhận). Thêm việc "[THỬ-V13-X] Cắt ván tủ áo + kệ tivi", giao Thử Sản Xuất, hạn 16/12.
- 22:36 #43 bấm chấm "Bóc tách kỹ thuật": quay ~25 giây rồi dải đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." (CSDL dev nghẽn). Chờ 3 phút.
- 22:40 thử lại sau 3 phút: #43 bấm chấm Bóc tách → ăn ngay. Chuyển giai đoạn **không hỏi** việc còn mở của cột trước (việc cắt nhôm vẫn mở ở nhóm Tiếp nhận lệnh). Tick việc → Gia công → KTCL → **Hoàn thành – đóng gói 22:41**, nhãn "Kết thúc 12/12/2026". Không cảnh báo dù vật tư lúc đó còn "Chờ mua" (sau đó thấy đã "Đã đặt", DM-00007 NCC hẹn giao 16/12).
  Sau khi kết thúc, nút "Yêu cầu vật tư" biến mất khỏi thẻ.
- X5 #43: nút Bàn giao Lắp đặt **không ở** menu Thao tác (Đơn phát sinh, Đổi phụ trách, Lịch hẹn, Đặt xưởng khác, Chuyển công ty, Huỷ lệnh, Xoá thẻ) mà ở tab **Phát sinh → Hành trình deal → ô Lắp đặt "+ Bàn giao Lắp đặt"** (khó tìm; phải nhớ từ vòng 12).
  Hộp có ô **"Người lắp nhận lệnh \*"** (573 có trong giao diện) nhưng **trống**, chữ đỏ: "Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước khi bàn giao." Nút Bàn giao mờ. Đơn vị lắp đặt chỉ có Phúc Đạt.
  → Theo hướng dẫn: lỗi môi trường. Bình luận @Thử Sale trên #43 (22:43) nhờ lập Lắp đặt từ deal #474 (hộp Kế hoạch SX & VC/LĐ). Gợi ý @ trên thẻ SX **chỉ có Thử Sale**, không có Thử Lắp Đặt. Đánh thức Sale một câu.
- 22:43 #45 N1 tới (deal #473). Phân loại Tủ bếp. Hạng mục: "Tủ bếp dưới (thử chứng từ)" **3,2 m** (đơn vị "m", không phải "md" như tủ trên 2,4 md), đá 3,2 md, "Bản lề giảm chấn (tặng)(tặng)" (chữ "(tặng)" lặp hai lần), 10 cái. Không giá.
  Vật tư tự sinh: chỉ **Đá mặt bếp 3,2 md "Chờ mua"** cần 21/12 — trong khi hạng mục ghi "đo sau khi lắp tủ" (mua đá trước khi đo là sai thứ tự).
- 22:45 Tiếp nhận #45, thêm việc cắt ván giao Thử Sản Xuất hạn 17/12 (form_input giữ được, không rơi chữ).
- X7 #45 22:47–22:50: Phát sinh → Thêm phân công → Nguồn "Lỗi từ nhân viên" → Khối gây lỗi Xưởng, Khối phân công Xưởng, Loại "Sự cố xưởng", Bộ phận Sản xuất, hạn 18/12, người chính (danh sách lọc theo bộ phận: chỉ "Thử Sản Xuất · Sản xuất") → Tạo → nhãn "Chờ · Xưởng · Lỗi NV · Xưởng · Sự cố xưởng · hạn 18/12".
  Sửa Thông tin → Hạn chót 21/12 → 22/12 → hộp **"Gia hạn"** bắt chọn Bên gây trễ (Khách / Nội bộ / Bên thứ ba) + Lý do → Lịch sử ghi "Hạn chót 21/12 → 22/12 · Lý do: Gia hạn (nội bộ): …".
  Sau gia hạn: ô Hạn cột "Chưa có · thẻ ghi 22/12" nhưng **Xưởng xong vẫn 21/12** (hai mốc lệch nhau). Bình luận @Thử Sale nhờ xác nhận chuông.
- X8 22:52: Kế hoạch SX (tuần 07–20/12): #43, #44 cùng nằm ở **19/12** (ngày "11/3", ô ngày quá sức **tô đỏ** — sửa lại ghi chú đầu: có tô đỏ). #43 đã "Xong" vẫn được đếm vào 11/3.
  Kéo #44 từ 19/12 sang **18/12** (0/3) bằng chuột → ăn, 18/12 thành 1/3 (lần này kéo thả qua công cụ ăn, khác vòng 10–12).
  Bấm ">" sang 14–27/12: **#45 ở 22/12** (theo hạn mới sau gia hạn), "Lắp 24/12". Nút giữa vẫn ghi "Tuần này" dù đang xem tuần sau (nhỏ).
- Chuông 22:52 (cuộn qua nhóm "Xưởng cần xử lý (17)" mới thấy mục "Thông báo"):
  - 22:51 "Ngày lắp của [SX #45] … đổi: 23/12/2026 → 24/12/2026 — Dời ngày lắp (khách): [THỬ-V13] S7: khách bận ngày 23/12, xin lắp 24/12" → xưởng **được báo** khi Sale dời (S7). Hạn xưởng 22/12 không tự dời theo (đúng: xưởng vẫn kịp).
  - 22:25 / 22:32 / 22:43 "Lệnh sản xuất mới [SX #43/#44/#45] … chưa có người phụ trách: cột đầu chưa cài người mặc định. Giao người phụ trách để xưởng nhận lệnh."
  - 22:41 "Vật tư của [SX #43] đã đặt mua — đơn DM-00007, hẹn giao 16/12"; 22:42 "… đã đặt mua — đơn DM-00008"; 22:43 "Đơn mua DM-00008 đã huỷ: ab — vật tư … chuyển "Tạm dừng". Vẫn cần thì bấm "Mua tiếp"…" (lý do huỷ chỉ "ab").
  - Chưa có tin bình luận nào của Sale trả lời.
- 22:53 #43: Phụ kiện khoá "Tạm dừng" + nút **"Mua tiếp"** hiện cho xưởng; 3 dòng kính "Đã đặt · DM-00007 NCC xác nhận hẹn giao 16/12".
- 22:54 #44 → Bóc tách → **Gia công** (mỗi bước ~10 giây). Ô "Hạn cột · Gia công: Chưa có · thẻ ghi 19/12" trong khi "Xưởng xong 18/12" (sau kéo ở Kế hoạch) — ba mốc khác nhau trên cùng thẻ.
- N4: PM ghi Sale đã bàn giao N4 (#476) sang **SX #2 ở Metalla**. Ô công ty trên cùng của Thử Sản Xuất chỉ có "Công ty Nhôm Kính Phúc Đạt" → **xưởng Phúc Đạt không thấy thẻ Metalla** (đúng cách ly công ty). X1–X5 cho N4: Không thử được ở vai này (cần tài khoản xưởng Metalla).
  Ô tìm trên cùng ở Trang chủ gõ "V13-N4" + Enter → nhảy sang **Quản lý Hồ sơ Nhân sự** (`/employees?q=V13-N4`): ô tìm trang chủ là tìm nhân viên, và tài khoản Quản đốc xưởng **mở được trang Nhân sự** (bảng đang tải, chưa xem có lộ gì).
- 22:56 #44 hộp Bàn giao Lắp đặt: y như #43 (người lắp trống, chữ đỏ, nút mờ). Hộp mở được khi thẻ SX còn ở Gia công.
- 22:55 Sale trả lời ở #43 (@Thử Sản Xuất — @ của Sale trên thẻ SX ăn): đã lập Lắp đặt **#6** từ deal #474 (Kế hoạch SX & VC/LĐ), lấy hàng 21/12 08:00, lắp 21/12, "Tiếp nhận, Chưa giao". Tin tới xưởng: bằng SendMessage của Sale; khi mở thẻ thấy "Bình luận (3) · 1 mới". Bình luận Sale có ghi **số tiền đợt "Trước giao" 14.262.480** → xưởng đọc được tiền qua bình luận (do người viết, không phải hệ thống).
- 22:58 #43 (máy chủ lại báo bận ~22:56–22:58): ô Lấy hàng thành "21/12 08:00"; Hành trình deal có **Lắp đặt #6 "Tiếp nhận · Hạn 21/12 · Chưa giao"**. Bấm vào #6 từ thẻ SX: **không mở được** (lặp vòng 11–12: xưởng không xem được thẻ Lắp đặt).
  Lấy hàng 21/12 08:00 trùng ngày lắp 21/12 (Sale lùi vì 20/12 là Chủ nhật).
- 23:00 #45 → Bóc tách → **Gia công** (mỗi bước ~10 giây). Sau tải lại, ba mốc khớp: Hạn cột 22/12, **Xưởng xong 22/12** (lệch 21/12 lúc trước chỉ là khung chưa làm mới), Lắp đặt 24/12. Phân công phát sinh "cắt sai" hiện trong tab Công việc thành nhóm **"Phát sinh 0/1"** riêng, nhãn "Phát sinh · Giao cho bạn · Hạn 18/12". Đánh thức Sale một câu cho bình luận #45 (chưa có trả lời).
- 23:02 Sale đánh thức: SX **#46 "Phát sinh — [THỬ-V13-N3]…"** (đổi màu). Chuông: #46 đứng đầu nhóm "Xưởng cần xử lý (18)" → bấm mở đúng thẻ. #46 đã có phụ trách Thử Sản Xuất; mô tả "[THỬ-V13] S6: khách đổi màu từ vân gỗ sáng sang trắng mờ…"; hạng mục "Đổi màu cánh tủ áo + mặt kệ tivi · Màu / mã: Trắng mờ · 1 bộ"; **không thấy tiền phí**. Ô Lệnh sản xuất ghi "Chưa tiếp nhận **#44**" (số thẻ gốc, khác thẻ khác ghi số đơn bán).
  23:03 Tiếp nhận (~15 giây mới đổi). Thêm việc "[THỬ-V13-X] X6 Làm lại 3 cánh tủ áo + mặt kệ màu trắng mờ", giao Thử Sản Xuất, hạn 17/12.
  Thẻ gốc #44: có dòng "Đơn con: Phát sinh #46 … Tiếp nhận lệnh", nhưng **hạng mục #44 vẫn "màu vân gỗ sáng"**, không nhãn / cảnh báo "đã đổi màu" → thợ nhìn #44 vẫn làm màu cũ.

## Lượt 1 — vai Quản đốc xưởng (Thử Sản Xuất), 22:29–23:06

Thẻ: N1 **SX #45** (deal #473), N2 **SX #43** (#474), N3 **SX #44** (#475) + phát sinh **#46**, N4 **SX #2 ở Metalla** (#476, không thấy).

### X1 — Tiếp nhận 4 thẻ SX, giao việc (N1, N2, N3, N4 · L1 · Quản đốc)
1. **Diễn biến.** Chuông "Xưởng cần xử lý" → #43; Danh sách Sản xuất → #44, #45. Mỗi thẻ: nút **Tiếp nhận** trong ô Lệnh sản xuất → phụ trách tự thành Thử Sản Xuất. Tab Công việc "Chưa có việc nào" → gõ việc → mở việc → chọn Người làm, Hạn.
2. **Kết cục: Đạt một phần.** Tiếp nhận và giao việc được cả 3 thẻ Phúc Đạt. **Không ngành nào có bộ việc** ("Chưa có bộ" ở mọi phân loại) → thiếu cấu hình ngành cho cả 4 ngành. Phân loại không có Tủ áo, Cơ khí: N3 phải để "Khác". N4 ở Metalla: không thấy (xem X3).
3. **Chức năng.** Lệnh sản xuất / Tiếp nhận; Công việc; Bộ nhiệm vụ (chỉ quản trị HST sửa).
4. **Hướng dẫn "?".** Không cần mở.
5. **Chưa giải được.** Gây phiền: ô "Người làm" liệt kê 26 người **cả công ty** (Sale, Kế toán, Nhân sự…), không lọc theo xưởng (hộp phân công phát sinh thì có lọc theo bộ phận). Gây phiền: chọn người xong con trỏ nhảy xuống ô Checklist, chữ đang gõ rơi vào thành mục rác. Nhỏ: hộp Bộ nhiệm vụ mở ra mặc định "Mọi loại" thay vì phân loại của thẻ. Nhỏ: lần bấm Tiếp nhận #44 thì khung thẻ tự đóng. Nhỏ: tin "Lệnh sản xuất mới … chưa có người phụ trách: cột đầu chưa cài người mặc định" ở mỗi thẻ.
6. **Đề xuất.** Thêm phân loại Tủ áo / Nội thất rời, Cơ khí và một bộ việc tối thiểu mỗi ngành; lọc "Người làm" theo bộ phận của thẻ (giữ như cũ: thêm nút "Hiện cả công ty").
7. **Trao đổi.** PM đánh thức (SendMessage) 22:29 cho #43; Sale ghi ở bình luận #43 rằng không @ được xưởng (chỉ có "Tất cả").

### X2 — Xem thẻ SX 4 ngành, không thấy tiền (N1, N2, N3 · L1)
1. **Diễn biến.** Mở #43, #44, #45, #46: hạng mục, số lượng (m² cho N2, bộ cho N3, md cho N1), địa chỉ lắp, vật tư.
2. **Kết cục: Đạt.** Không thấy giá bán, tiền cọc, phí phát sinh; chỉ có chữ "Cọc: Đã thu".
3. **Chức năng.** Thẻ SX, cột Thông tin, Hạng mục.
4. **"?"** Không cần.
5. **Chưa giải được.** Nhỏ: Sale tự ghi số tiền đợt "Trước giao" vào bình luận thẻ SX → xưởng đọc được (do người). Nhỏ: N1 "Tủ bếp dưới 3,2 **m**" (tủ trên "md"); "Bản lề giảm chấn (tặng)(tặng)" lặp chữ.
6. **Đề xuất.** Nhắc nhẹ ở ô bình luận thẻ SX "thẻ này xưởng xem — tránh ghi tiền" (giữ như cũ: không nhắc).
7. **Trao đổi.** —

### X3 — Yêu cầu vật tư N4 (thép), N2 (kính) (N2, N4, N1 · L1)
1. **Diễn biến.** #43 N2: 3 dòng Kính + 1 Phụ kiện **tự sinh từ báo giá** "Chờ mua" → 22:41 "Đã đặt · DM-00007 NCC xác nhận hẹn giao 16/12"; Phụ kiện khoá: DM-00008 bị huỷ → "Tạm dừng" + nút "Mua tiếp". Chuông báo cả ba lần. N4: thẻ ở Metalla, Thử Sản Xuất chỉ có công ty Phúc Đạt → không mở được để yêu cầu thép.
2. **Kết cục: Đạt một phần.** N2 đạt (tới Mua hàng, trạng thái hiện trên thẻ SX). N4 **Không thử được** ở vai này.
3. **Chức năng.** Vật tư cần mua, Yêu cầu vật tư, chuông.
4. **"?"** —
5. **Chưa giải được.** Gây phiền: N1 tự sinh yêu cầu mua **đá 3,2 md** ngay khi bàn giao, trong khi hạng mục ghi "đo sau khi lắp tủ" (mua trước khi đo). Nhỏ: lý do huỷ đơn mua chỉ "ab" vẫn được nhận. Nhỏ: sau khi thẻ SX kết thúc, nút "Yêu cầu vật tư" mất.
6. **Đề xuất.** Hạng mục có ghi "đo sau" thì để vật tư ở trạng thái "Chờ đo" thay vì "Chờ mua".
7. **Trao đổi.** Tin vật tư tới chuông xưởng (22:41, 22:42, 22:43).

### X4 — Qua các cột tới đóng gói, đánh xong việc (N2, N3, N1 · L1)
1. **Diễn biến.** #43: bấm chấm Bóc tách lần 1 (22:36) quay ~25 giây → dải đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." Chờ 3 phút, bấm lại → ăn; tick việc → Gia công → KTCL → **Hoàn thành – đóng gói 22:41**, "Kết thúc 12/12/2026". #44, #45 → Gia công (mỗi bước ~10 giây).
2. **Kết cục: Đạt một phần.** Không lỗi máy chủ ngoài lúc CSDL nghẽn. Hạn, việc đúng.
3. **Chức năng.** Chấm Tiến trình, Công việc.
4. **"?"** —
5. **Chưa giải được.** Gây phiền (lặp vòng 11–12): chuyển giai đoạn / tới Hoàn thành **không hỏi** việc còn mở của cột trước và **không cảnh báo vật tư còn "Chờ mua"** (#43 vào đóng gói khi kính chưa đặt). Nhỏ: #44 cùng lúc ghi "Hạn cột: Chưa có · thẻ ghi 19/12" và "Xưởng xong 18/12".
6. **Đề xuất.** Vào cột cuối khi còn vật tư chưa về: hỏi một câu "còn N vật tư chưa nhận — vẫn đóng gói?" (giữ như cũ: không hỏi).
7. **Trao đổi.** —

### X5 — Bàn giao Lắp đặt cả 4 đơn (N2, N3 · L1) — xem lưu ý 573
1. **Diễn biến.** Nút **không** ở menu Thao tác mà ở tab Phát sinh → Hành trình deal → ô Lắp đặt "+ Bàn giao Lắp đặt". Hộp có ô **"Người lắp nhận lệnh \*"** nhưng trống, chữ đỏ "Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước khi bàn giao.", nút Bàn giao mờ (#43 22:42, #44 22:56). Theo hướng dẫn: bình luận @Thử Sale ở #43 (22:43), đánh thức Sale. Sale lập **Lắp đặt #6** từ deal #474 (22:55): lấy hàng 21/12 08:00, lắp 21/12, "Tiếp nhận · Chưa giao". Từ #43 bấm #6: không mở được.
2. **Kết cục: Không thử được — lỗi môi trường** (theo lưu ý 573). Ghi chú: giao diện 573 **đã có**; danh sách trống vì CSDL dev không có ai mang quyền Lắp đặt (hoặc hàm 573 chưa áp) → PM nên kiểm quyền "Lắp đặt" của Thử Lắp Đặt. Đường Sale (Kế hoạch SX & VC/LĐ) chạy được nhưng thẻ #6 **chưa có người**.
3. **Chức năng.** Hành trình deal, hộp Bàn giao Lắp đặt, bình luận.
4. **"?"** Không thấy chỉ dẫn chỗ nút bàn giao.
5. **Chưa giải được.** Gây phiền: nút bàn giao giấu trong tab "Phát sinh". Gây phiền (lặp vòng 11–12): xưởng không mở được thẻ Lắp đặt; gợi ý @ trên thẻ SX chỉ có Thử Sale, không có Thử Lắp Đặt. N1 (#45) chưa bàn giao (đang Gia công); N4 không thấy.
6. **Đề xuất.** Đưa "Bàn giao Lắp đặt" thành nút ngay ở ô "Lấy hàng: Chưa có đơn vị" trên đầu thẻ (giữ như cũ: để trong Hành trình deal).
7. **Trao đổi.** Bình luận #43 @Thử Sale → Sale trả lời 22:55 bằng bình luận @Thử Sản Xuất (tin tới xưởng qua SendMessage của Sale; mở thẻ thấy "1 mới").

### X6 — N3 đổi màu, xưởng nhận việc phát sinh (N3 · L1)
1. **Diễn biến.** 23:02 Sale tạo **SX #46 "Phát sinh — [THỬ-V13-N3]…"**; chuông "Xưởng cần xử lý" có #46 đứng đầu → mở đúng. Tiếp nhận 23:03, thêm việc "Làm lại 3 cánh tủ áo + mặt kệ màu trắng mờ", giao Thử Sản Xuất, hạn 17/12.
2. **Kết cục: Đạt.** Việc mới có hạn, có người; không thấy tiền phí.
3. **Chức năng.** Thẻ phát sinh, Đơn con, Công việc.
4. **"?"** —
5. **Chưa giải được.** Gây phiền: thẻ gốc #44 chỉ thêm dòng "Đơn con: Phát sinh #46"; **hạng mục #44 vẫn "màu vân gỗ sáng"**, không nhãn "đã đổi màu" → thợ làm theo #44 dễ làm màu cũ. Nhỏ: ô Lệnh sản xuất #46 ghi "Chưa tiếp nhận #44" (số thẻ gốc).
6. **Đề xuất.** Thẻ gốc hiện dải vàng "Khách đổi màu → xem #46" ở đầu Hạng mục (giữ như cũ: chỉ dòng Đơn con).
7. **Trao đổi.** Sale đánh thức (SendMessage) 23:02; bình luận Sale ở deal #475 xưởng không mở được (vai xưởng không vào deal).

### X7 — Sự cố xưởng N1 (cắt sai) → phát sinh, gia hạn (N1 · L1)
1. **Diễn biến.** #45 → Phát sinh → **Thêm phân công** → Nguồn "Lỗi từ nhân viên", Khối gây lỗi Xưởng, Loại "Sự cố xưởng", Bộ phận Sản xuất, hạn 18/12, người chính "Thử Sản Xuất · Sản xuất" → Tạo. Sửa Thông tin → Hạn chót 21/12 → 22/12 → hộp **"Gia hạn"** bắt Bên gây trễ (Khách / Nội bộ / Bên thứ ba) + Lý do → Lịch sử "Hạn chót 21/12 → 22/12 · Lý do: Gia hạn (nội bộ): …". Bình luận @Thử Sale nhờ xác nhận chuông, đánh thức Sale.
2. **Kết cục: Đạt một phần.** Hạn dời có lý do, có bên gây trễ, lịch sử rõ; phân công phát sinh hiện ở Công việc nhóm "Phát sinh". "Sale được báo": **chưa xác nhận** (tới 23:06 Sale chưa trả lời).
3. **Chức năng.** Phân công phát sinh, hộp Gia hạn, Lịch sử.
4. **"?"** —
5. **Chưa giải được.** Nhỏ: ngay sau gia hạn khung ghi "Hạn cột: Chưa có", "Xưởng xong 21/12" (tải lại mới thành 22/12).
6. **Đề xuất.** —
7. **Trao đổi.** Bình luận #45 @Thử Sale 22:50; chưa có trả lời.

### X8 — Kế hoạch sản xuất (N1, N2, N3 · L1)
1. **Diễn biến.** Sản xuất › Kế hoạch sản xuất: #43, #44 ở 19/12 (ô "11/3" tô đỏ); kéo #44 sang 18/12 → ăn, thẻ #44 "Xưởng xong 18/12". Bấm ">" sang 14–27/12: #45 ở 22/12 (sau gia hạn), "Lắp 24/12" (Sale dời S7, chuông xưởng có tin 22:51).
2. **Kết cục: Đạt.** Xếp được ngày xong; 3 đơn Phúc Đạt hiện đúng ngày.
3. **Chức năng.** Kế hoạch SX, sức làm 3 đơn/ngày.
4. **"?"** Dòng chân trang giải thích ngày xong / ngày lắp.
5. **Chưa giải được.** Nhỏ: thẻ đã "Xong" (#43) vẫn đếm vào sức làm (11/3). Nhỏ: nút giữa vẫn ghi "Tuần này" khi đang xem tuần sau. Kéo thả lần này ăn (vòng 10–12 công cụ không kéo được).
6. **Đề xuất.** Không đếm thẻ đã kết thúc vào sức làm ngày.
7. **Trao đổi.** Tin "Ngày lắp … đổi 23/12 → 24/12 — Dời ngày lắp (khách)" tới chuông xưởng.

**Đếm lượt 1:** 8 tình huống · Đạt 3 (X2, X6, X8) · Đạt một phần 4 (X1, X3, X4, X7) · Lỗi 0 · Không thử được 1 (X5, lỗi môi trường). Chặn việc 0 (X5 không tính); gây phiền 9; nhỏ ~12. CSDL nghẽn: 22:36–22:40, 22:56–22:58 ("Máy chủ đang bận").
Báo PM xong lượt 1 lúc ~23:07.

## Lượt 2 — vai Thợ xưởng (cùng tài khoản Thử Sản Xuất), 23:10–23:16

PM đổi vai lúc ~23:10. Tải lại trang (không cần đăng nhập lại) → nhãn dưới tên thành **"Thợ xưởng"**. Trang chủ còn 8 phân hệ: Nhân sự, Dự án, Sản xuất, Không gian chung, Sự kiện – Lịch lắp đặt, Kế hoạch phòng ban, **Hệ thống**, Kho (sắp có); mất Thu mua – Kho.

### X9 — Thẻ mình tham gia / không tham gia (N1, N2, N3 · L2 · Thợ xưởng)
1. **Diễn biến.** Sản xuất → Danh sách: **19 thẻ** (Quản đốc thấy 30), toàn thẻ phụ trách Thử Sản Xuất (#44, #45, #46…); thẻ của Thử Sale (#5, #7, #8…), thẻ "Chưa giao" (#17), thẻ của quản trị (#1) **không hiện**. Ô đếm: Chưa nhận 0, Quá hạn 0. Ô tìm trên cùng gõ "Ca Ba" (thẻ #7, #8 của Sale) → "Không thấy thẻ nào khớp". Kế hoạch SX: "22 đơn đã xếp · 3 chưa xếp", chỉ thẻ của mình.
2. **Kết cục: Đạt.**
3. **Chức năng.** Danh sách SX, ô tìm thẻ, Kế hoạch SX.
4. **"?"** —
5. **Chưa giải được.** Nhỏ: ô Quá hạn ghi 0 nhưng dòng dưới vẫn "2 thẻ đến hạn hôm nay". Chưa thử được trường hợp "là thành viên nhưng không phụ trách" (không có thẻ V13 như vậy).
6. **Đề xuất.** —
7. **Trao đổi.** —

### X10 — Đánh dấu việc, chuyển giai đoạn thẻ mình (N3 · L2)
1. **Diễn biến.** #44 (Gia công) → tick việc "Cắt ván tủ áo + kệ tivi" → 1/1, 100% → bấm chấm **Kiểm tra chất lượng** → chuyển được (~10 giây).
2. **Kết cục: Đạt.**
3. **Chức năng.** Công việc, chấm Tiến trình.
4. **"?"** —
5. **Chưa giải được.** —
6. **Đề xuất.** —
7. **Trao đổi.** —

### X11 — Thử tạo thẻ, chốt, huỷ, xem tiền (N3 · L2)
1. **Diễn biến.** Sản xuất: nút **"Tạo thẻ" không còn** (đúng). #44: menu Thao tác còn **4 mục**: Lịch hẹn, **Đổi phụ trách, Chuyển công ty, Huỷ lệnh** (Quản đốc 7). Bấm Huỷ lệnh → hộp "Lý do chuyển sang 'Huỷ lệnh'" chỉ đòi Lý do, nút "Xác nhận chuyển" — **không bấm xác nhận** (để khỏi huỷ đơn N3 chung), nên chưa biết máy chủ có chặn không. Thẻ còn nút "Đổi xưởng / loại", tab Phát sinh còn "Thêm phân công" và "+ Bàn giao Lắp đặt". Bấm thẻ CRM #475 trong Hành trình deal → **không mở, không câu báo** (im lặng). Thẻ SX không hiện tiền (như X2).
   Ngoài Sản xuất: phân hệ **Hệ thống → "Phân quyền & Vai trò"** mở được, dải "Chỉ quản trị hệ sinh thái mới sửa được ma trận quyền — bạn đang xem ở chế độ chỉ đọc", thấy 14 nhóm vai trò, 27 người được gán, ma trận quyền từng vai. **Nhân sự → Quản lý Hồ sơ Nhân sự**: danh sách 26 hồ sơ toàn công ty kèm **email**, nút "Thao tác hàng loạt", "Xuất báo cáo" (không mở hồ sơ nào, không chép tên).
2. **Kết cục: Lỗi — gây phiền.** Tạo thẻ bị ẩn, deal không mở được, không thấy tiền. Nhưng "bị chặn, câu báo rõ" **không đạt**: thợ còn mở được hộp Huỷ lệnh, Đổi phụ trách, Chuyển công ty, Đổi xưởng / loại, Bàn giao Lắp đặt; bấm deal thì im lặng không báo.
3. **Chức năng.** Thao tác, Hành trình deal, Hệ thống / Phân quyền, Nhân sự.
4. **"?"** —
5. **Chưa giải được.** Gây phiền: thợ thấy nút Huỷ lệnh / Chuyển công ty / Đổi phụ trách / Bàn giao Lắp đặt (chưa thử tới cùng; nếu máy chủ cho làm thì thành **chặn việc**). Gây phiền: thợ xem được ma trận phân quyền và danh sách nhân sự toàn công ty có email, nút Xuất báo cáo. Nhỏ: bấm deal không có câu "không có quyền xem".
6. **Đề xuất.** Ẩn Huỷ lệnh, Chuyển công ty, Đổi phụ trách, Đổi xưởng, Bàn giao Lắp đặt với vai Thợ xưởng; ẩn phân hệ Hệ thống với vai không quản trị; bấm deal không có quyền thì hiện "Bạn không có quyền xem đơn bán" (giữ như cũ: để nút, máy chủ chặn khi bấm).
7. **Trao đổi.** —

**Đếm lượt 2:** 3 tình huống · Đạt 2 (X9, X10) · Lỗi 1 (X11, gây phiền).

## Bảng tổng (cả hai lượt)

| # | Lượt / vai | Ngành | Tình huống | Kết cục | Mức lỗi chính |
|---|---|---|---|---|---|
| X1 | L1 Quản đốc | N1–N4 | Tiếp nhận, giao việc | Đạt một phần | thiếu cấu hình ngành (không bộ việc, không phân loại Tủ áo / Cơ khí); gây phiền: người làm cả công ty, con trỏ nhảy checklist |
| X2 | L1 Quản đốc | N1–N3 | Không thấy tiền | Đạt | nhỏ: tiền lọt qua bình luận Sale |
| X3 | L1 Quản đốc | N2, N4 | Yêu cầu vật tư | Đạt một phần | N4 không thử được (Metalla); gây phiền: N1 tự mua đá trước khi đo |
| X4 | L1 Quản đốc | N1–N3 | Qua các cột | Đạt một phần | gây phiền: không hỏi việc mở / vật tư chưa về khi đóng gói |
| X5 | L1 Quản đốc | N2, N3 | Bàn giao Lắp đặt | Không thử được (môi trường) | ô người lắp trống "chưa ai có quyền Lắp đặt"; gây phiền: nút giấu trong tab Phát sinh, xưởng không mở được thẻ LĐ |
| X6 | L1 Quản đốc | N3 | Đổi màu → việc phát sinh | Đạt | gây phiền: thẻ gốc #44 vẫn ghi màu cũ |
| X7 | L1 Quản đốc | N1 | Cắt sai → phát sinh, gia hạn | Đạt một phần | chưa xác nhận Sale nhận chuông |
| X8 | L1 Quản đốc | N1–N3 | Kế hoạch SX | Đạt | nhỏ: thẻ Xong vẫn đếm sức làm |
| X9 | L2 Thợ xưởng | N1–N3 | Thẻ mình / thẻ khác | Đạt | — |
| X10 | L2 Thợ xưởng | N3 | Tick việc, chuyển cột | Đạt | — |
| X11 | L2 Thợ xưởng | N3 | Tạo / huỷ / xem tiền | Lỗi | gây phiền: còn nút Huỷ lệnh, Chuyển công ty, Đổi phụ trách; xem được Phân quyền, Nhân sự toàn công ty |

**Tổng:** 11 tình huống · **Đạt 5** (X2, X6, X8, X9, X10) · **Đạt một phần 4** (X1, X3, X4, X7) · **Lỗi 1** (X11) · **Không thử được 1** (X5, lỗi môi trường). **Chặn việc 0**; gây phiền ~12; nhỏ ~14.
N4 (Metalla): cả X1–X5 với N4 không thử được từ tài khoản xưởng Phúc Đạt (cách ly công ty đúng).

## Ba chỗ nặng nhất

1. **Bàn giao Lắp đặt kẹt cả chuỗi (X5).** Ô "Người lắp nhận lệnh" trống "Đơn vị này chưa có ai có quyền Lắp đặt", nút mờ → Sale phải lập thay từ deal, thẻ Lắp đặt #6 ra **không có người**. Thêm: nút bàn giao giấu ở tab Phát sinh; xưởng không mở được thẻ Lắp đặt và không @ được đội lắp (lặp vòng 11–12). PM kiểm quyền Lắp đặt của Thử Lắp Đặt trên dev.
2. **Thợ xưởng có nút quá quyền (X11).** Còn Huỷ lệnh, Chuyển công ty, Đổi phụ trách, Đổi xưởng / loại, Bàn giao Lắp đặt; xem được ma trận Phân quyền và danh sách nhân sự toàn công ty có email + Xuất báo cáo. Chưa bấm xác nhận huỷ nên chưa biết máy chủ có chặn.
3. **Thiếu cấu hình ngành và thẻ không tự nhắc thay đổi (X1, X6, X4).** Không ngành nào có bộ việc; không có phân loại Tủ áo, Cơ khí. Khách đổi màu: thẻ gốc #44 vẫn ghi "vân gỗ sáng". Vào đóng gói không hỏi vật tư còn "Chờ mua", N1 lại tự đặt mua đá trước khi đo.
