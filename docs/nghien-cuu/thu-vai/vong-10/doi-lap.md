# Vòng 10 — Điều phối / đội lắp (Thử Lắp Đặt)

10/12/2026 · Chrome "Browser 1", `http://lapdat.localhost:5174`. Chỉ bấm / gõ trên giao diện.
Dự án chung: `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười` (deal #413). Chờ X6 để bắt đầu L1.

## Lượt 1 — Việc phụ PM nhờ (trước X6): Sale giao nhầm "Đặt Đá" #413 rồi đổi lại

1. **Diễn biến:** mở chuông (20 mục mới). Mục đầu: "Bạn có việc mới: Đặt Đá — [CRM — Kinh doanh #413] [THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười", 10:29 10/12. Bấm vào mục đó.
2. **Kết cục:**
   - Tin giao việc **có tới bằng chuông** (khi mở trang đã có sẵn, không biết chính xác sau bao lâu).
   - **Không thấy tin "đã đổi người / thu hồi"** trong chuông sau đó (danh sách đầu vẫn là tin giao).
   - Bấm mục: chuông đóng, mục chuyển xám (đã đọc), số 20 → 19, **URL vẫn `/dashboard`, không mở trang nào** (không tới thẻ #413).
   - Thử mở #413 qua phân hệ Dự án (`/projects`): "Tổng quan dự án" 0 dự án, #413 không có (Đội lắp không thấy deal ở khâu Kinh doanh). Kanban Lắp đặt chỉ có thẻ cũ #1 vòng 6. Không có đường nào mở lại #413 từ phía Đội lắp.
3. **Chức năng:** chuông thông báo, Tổng quan dự án, Kanban Lắp đặt.
4. **Hướng dẫn "?":** không dùng.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Bấm tin giao việc từ CRM không mở thẻ #413 (chỉ đánh dấu đã đọc, ở nguyên Trang chủ) | **gây phiền** |
   | Việc giao nhầm đã bị đổi lại mà người bị giao vẫn không được báo thu hồi; tin cũ vẫn trông như việc của mình | gây phiền |
   | Đội lắp không mở được deal #413 từ chuông hay Dự án (chưa là dự án, chưa có quyền xem CRM) | nhỏ (đúng phân quyền; chưa tới khâu lắp) |
6. **Đề xuất:** tin "Bạn có việc mới" mở đúng thẻ nếu người nhận có quyền xem, nếu không có thì ghi rõ "không có quyền xem". Khi đổi phụ trách, báo người cũ "việc … đã chuyển cho …". Phương án giữ nguyên: chỉ thêm dòng trạng thái trên tin cũ.
7. **Trao đổi:** nhận từ PM bằng SendMessage (tin tới ngay). Chưa viết bình luận nào trên thẻ.

## Lượt 1 — L1 Tiếp nhận (đang kẹt ở bước đầu)

1. **Diễn biến:** ~10:53 nhận tin SendMessage từ Xưởng: đã bàn giao, thẻ Lắp đặt #2 (giao 21/12, lấy 08:00, lắp 22/12). Mở Chuông (tải lại trang): tin mới nhất là "Bạn có việc mới: Kiểm màu cánh tủ … #413" 10:36; **không có tin về bình luận SX #32 hay bàn giao Lắp đặt**. Mở /modules/ldvc: Kanban và Danh sách chỉ có thẻ cũ #1 (vòng 6); **không có thẻ #2** ở bất kỳ cột nào. Tải lại trang 2 lần vẫn vậy.
2. **Kết cục:** chưa tiếp nhận được, **chặn việc**. Không biết do thẻ chưa sinh, sinh ở công ty/chuỗi khác, hay Thử Lắp Đặt chưa được thấy.
3. **Chức năng:** chuông, Kanban Lắp đặt, Danh sách.
5. **Chỗ chưa giải được:** thẻ Lắp đặt #2 không hiện cho Đội lắp; chuông không báo bàn giao — **chặn việc**. Tin "tin không tới" cho cả bình luận SX #32 (chỉ nhận qua SendMessage).
7. **Trao đổi:** nhận từ Xưởng bằng SendMessage; bình luận trên SX #32 chưa thấy được (chưa mở được thẻ).
Đã hỏi lại Xưởng/PM xác nhận số thẻ và công ty.
   - ~10:55 PM nhắc lại đã bàn giao (Lắp đặt #2, SX #32 đang Tạm dừng). Tải lại Danh sách (cập nhật 10:54) vẫn 1 thẻ (#1 cũ); ô tìm thẻ "THỬ-V10" → "Không thấy thẻ nào khớp". **Thẻ #2 vẫn không hiện cho Đội lắp.** Đã báo PM.

### L1 — kết quả sau khi PM giao phụ trách (10:58)
1. **Diễn biến:** nguyên nhân kẹt: thẻ Lắp đặt #2 có từ 10:52 nhưng "Chưa giao" phụ trách nên Đội lắp không thấy (Danh sách chỉ hiện thẻ của người phụ trách). Sau khi PM giao: chuông có 2 tin 10:56 — "Bạn được giao [Lắp đặt #2]… bởi Nguyễn Quản Trị" và "Mở lại … (đã dừng: Khách hoãn) — Khách báo làm lại, hết hoãn; lắp 22/12 — lệnh lắp #2: làm tiếp được". Bấm tin "Bạn được giao" → **mở đúng thẻ #2** (khác tin CRM "Đặt Đá" ở trên, bấm không mở). Thẻ: cột Tiếp nhận, lấy hàng 21/12 08:00, lắp 22/12, kế hoạch Đơn bán #413, banner "Chưa tiếp nhận lệnh" → bấm **Tiếp nhận** ✅ (Lịch sử 4 → 5). Thành viên chỉ (1) và danh sách @ chỉ có "Tất cả" + Nguyễn Quản Trị → tab Thành viên → Thêm thành viên → tích Thử Kế Toán, Thử Sale, Thử Sản Xuất → "Đưa vào danh sách chờ" → Thêm 3 thành viên ✅ (4). Gõ @Thử: lúc này thấy Thử Kế Toán, Thử Sale (**Thử Sản Xuất không thấy trong gợi ý**, giống vòng 8). Bình luận `@Thử Sale [THỬ-V10] L1: đã tiếp nhận…` ✅ (Bình luận 1).
2. **Kết cục:** tiếp nhận xong, tự giải sau khi PM giao phụ trách; nhắc Sale phải thêm thành viên trước. Chưa giao đội / xem Lịch lắp tuần / Bảng điều phối (làm tiếp).
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Xưởng bàn giao nhưng thẻ Lắp đặt sinh ra **không có phụ trách**: đội lắp không thấy, chuông không báo (mất ~6 phút, 2 phiên phải đợi PM) | **chặn việc** |
   | Danh sách @ của thẻ Lắp đặt chỉ có "Tất cả" + admin; Sale / Xưởng / Kế toán phải thêm làm thành viên thủ công (lặp lại lỗi vòng 8) | gây phiền |
   | @ chưa thấy Thử Sản Xuất dù đã thêm | gây phiền |
   | Gõ tiếng Việt qua ô @ bị lỗi dấu lần đầu ("@Thủ") | nhỏ |
   | Esc trong khung bình luận đóng cả thẻ | nhỏ |
   - Xưởng xác nhận (tin 11:0x): hộp bàn giao của xưởng chỉ có ô "Đơn vị lắp đặt" (mặc định công ty Phúc Đạt), không chọn được người như Thử Lắp Đặt → thẻ sinh ra "Chưa giao"; Xưởng cũng không mở được thẻ #2 và chuông xưởng không báo gì. Có thêm 2 sự kiện lịch #5 (lắp 22/12), #6 (hoàn thiện SX 19/12). Đây là gốc lỗi: bàn giao chưa có cách đặt người phụ trách.
6. **Đề xuất:** thẻ Lắp đặt tạo từ bàn giao tự gán phụ trách = đơn vị lắp được chọn ở X6 (hoặc báo chuông cho đội lắp ngay khi bàn giao); @ có sẵn Sale + Xưởng cùng chuỗi.
7. **Trao đổi:** nhận Xưởng/PM bằng SendMessage; chuông giao việc tới ~2 phút sau PM giao, bấm mở đúng thẻ; viết 1 bình luận @Thử Sale.

### L1 (tiếp) — xem Lịch / Bảng điều phối
- Thao tác radial của thẻ chỉ có: Lịch hẹn · Đổi phụ trách · Chuyển công ty · Huỷ. "Giao đội" thực chất = người phụ trách thẻ (không có bước riêng).
- **Bảng điều phối đội** (tuần 21–27/12, phải bấm "›" 2 lần từ tuần này): hàng "Thử Lắp Đặt" có 2 ô: T2 21/12 **Lấy 08:00 #2** và T3 22/12 **Lắp #2**, kèm địa chỉ. Hàng "Chưa giao đội" trống. ✅ Hiển thị đúng ngày xưởng nhập. Mặc định mở tuần này (07–13/12) nên không thấy gì → gây phiền nhỏ.
- Chưa mở Lịch lắp tuần riêng.

## Lượt 1 — L2 Kéo sang Vận chuyển (cổng chặn)

1. **Diễn biến:** Kanban → kéo thẻ #2 sang cột Vận chuyển: **kéo thả không ăn** (thẻ ở nguyên). Bấm thẻ → hiện nút **"Chuyển giai đoạn"** → menu (Lên lịch giao, Vận chuyển, Lắp đặt, Nghiệm thu – bàn giao, Huỷ) → "Vận chuyển". Kết quả: thẻ **không chuyển**, hiện dải đỏ đầu trang: *"Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất [Sản xuất #32] … đang ở 'Kiểm tra chất lượng'). Chờ xưởng tới cột 'Bàn giao Lắp đặt' rồi mới chuyển cột"*. Gửi bình luận (Bình luận 2) @Thử Kế Toán nhờ báo đợt 2 (35 tr) đã thu chưa khi tới cổng giao hàng.
2. **Kết cục:** bị chặn **vì xưởng chưa tới cột "Bàn giao Lắp đặt"**, chưa chạm cổng tiền (đợt 2). **Cổng đợt 2 chưa thử được** ở lượt này — xin PM lượt sau: khi SX #32 tới "Bàn giao Lắp đặt" thì thử lại.
3. **Chức năng:** nút Chuyển giai đoạn, cổng bàn giao Sản xuất → Lắp đặt, bình luận @.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Xưởng "bàn giao Lắp đặt" bằng hộp bàn giao (đã tạo thẻ #2) nhưng cột SX #32 vẫn ở Kiểm tra chất lượng → hai trạng thái bàn giao lệch, Đội lắp bị chặn mà Xưởng tưởng đã giao | gây phiền (có thể chặn việc ở lượt sau) |
   | Dải đỏ thông báo rõ nguyên nhân nhưng không có nút "Nhắn xưởng" / @ xưởng ngay tại đó | nhỏ |
   | Kéo thả sang cột khác không có phản hồi (không báo lỗi, không chuyển) | gây phiền nhỏ |
6. **Đề xuất:** dải đỏ kèm nút "Nhắc xưởng" (mở bình luận @ Quản đốc); kéo thả không được thì hiện toast cùng nội dung dải đỏ. Giữ như cũ: chỉ cần toast.
7. **Trao đổi:** bình luận 1 (L1) @Thử Sale và bình luận 2 (L2) @Thử Kế Toán trên Lắp đặt #2.

### L2 — thử lại ~11:05 (sau khi Xưởng đưa SX #32 tới "Hoàn thành – đóng gói" 11:10 theo PM)
- Tải lại Kanban: **dải đỏ "xưởng chưa bàn giao" biến mất**. Rê chuột vào thẻ → Chuyển giai đoạn → Vận chuyển → **thẻ #2 sang cột Vận chuyển ngay, không hộp chặn, không cảnh báo tiền** (cột Tiếp nhận 0 → Vận chuyển 1, "Vừa xong"). Bỏ qua cả Lên lịch giao.
- **Kết cục: cổng đợt 2 (35 tr chưa thu) KHÔNG chặn.** Theo PM đợt 2 chưa thu. Không rõ công ty có bật cổng giao hàng hay không (vòng 8 từng ghi "công ty chưa đặt cổng"). → **chỗ hở: giao hàng khi chưa thu đủ đợt 2 mà hệ thống không báo gì** — mức **gây phiền, nghiêm trọng về tiền** (đội lắp có thể giao nhầm khi khách còn nợ). Cần kế toán/PM xác nhận đợt 2 đang thật sự "chưa thu" và cổng đã bật ở Cài đặt Lắp đặt.
- **Nguyên nhân (PM kiểm 11:1x):** đợt 2 "Trước giao hàng" 0/35 tr đúng là chưa thu, nhưng Cài đặt Lắp đặt → "Bàn giao & đồng bộ" **chưa bật "Cổng giao hàng"** ở cột nào → không chặn. Tức cổng là tuỳ chọn, mặc định tắt; công ty mới không biết phải bật. Đề xuất: bật sẵn cổng khi công ty có đợt thu "trước giao", hoặc dải cảnh báo vàng "khách còn nợ đợt 2" khi chuyển sang Vận chuyển dù cổng tắt.
- Phụ: nút "Chuyển giai đoạn" chỉ hiện khi rê chuột vào thẻ; bấm vào thân thẻ mở thẻ (dễ nhầm).
- **Kế toán xác nhận (qua SendMessage, ~11:10):** đợt 2 (35 tr) CHƯA thu, mới thu cọc 45 tr, còn nợ 65 tr; chưa chốt ngày giao 21/12 → **cổng đợt 2 hở được xác nhận**: thẻ vẫn sang Vận chuyển khi còn nợ. Kế toán trả lời chậm hơn ~5 phút so với lúc tôi chuyển cột, tức hệ thống không chờ kế toán.
- Thấy Thử Kế Toán "đang xem" thẻ #2 (~11:04) — nhắc tới đúng.

## Lượt 1 — L3 KH: tới nơi khách vắng nhà

1. **Diễn biến:** mở thẻ #2 (đang ở Vận chuyển) → bấm biểu tượng mở cột thông tin bên trái (cột thu gọn sẵn) → cuộn tới khối Lệnh lắp đặt → **"Giao không thành…"** → hộp: Hàng về (Về xưởng / **Về kho đội lắp**), Lý do (bắt buộc), Ngày lấy hàng mới. Chọn Về kho đội lắp, lý do `[THỬ-V10-LAP] L3 khách vắng nhà, gọi không bắt máy`, ngày 22/12/2026 (= ngày lắp; hộp ghi "Không sau ngày lắp 22/12/2026") → Ghi ✅ ngay, **không lỗi so sánh ngày như vòng 8**.
2. **Kết cục:** tự giải được. Khối ghi "Giao không thành: 1 lần — Lần 1 · lấy hàng 21/12/2026 · hàng về kho đội · lý do — Thử Lắp Đặt"; ô Lấy hàng đầu thẻ đổi 21/12 → 22/12, Lịch sử 7. Thẻ **vẫn ở Vận chuyển**.
3. **Chức năng:** giao không thành (495), lịch lấy hàng (470).
4. **"?":** không dùng.
5. **Chỗ chưa giải được:** (a) cột thông tin bên trái thu gọn mặc định → "Giao không thành" khó thấy, phải bấm icon mở cột (người mới không biết) — **gây phiền**; (b) dòng log ghi "lấy hàng 21/12" (ngày CŨ) còn ô đầu thẻ 22/12 (ngày mới) → dễ hiểu nhầm — nhỏ; (c) tôi không nhờ Sale hẹn lại khách qua bình luận (vì Sale đã được báo ở L1/L2), chưa thử @ Sale cho giao không thành → chưa kết luận Sale có biết không — nhỏ; (d) sau giao không thành hàng "về kho đội" nhưng thẻ vẫn chuyển được sang Lắp đặt bình thường, không nhắc "hàng chưa lấy lại" — gây phiền.
6. **Đề xuất:** mở sẵn khối Lệnh lắp đặt khi thẻ ở Vận chuyển / Lắp đặt; khi giao không thành tự đăng bình luận @Sale "khách vắng, nhờ hẹn lại"; chặn / cảnh báo chuyển sang Lắp đặt khi hàng đang "về kho đội". Giữ như cũ: chỉ thêm cảnh báo vàng.
7. **Trao đổi:** chưa viết bình luận cho L3.

## Lượt 1 — L4 KH: lắp thấy thiếu 1 tấm đá

1. **Diễn biến:** chuyển thẻ sang **Lắp đặt** (Chuyển giai đoạn → Lắp đặt; **không bị chặn** dù hàng đang "về kho đội" và đợt 2 chưa thu). Mở thẻ → tab **Phát sinh** → **Thêm phân công**. Hộp có: Tiêu đề, Mô tả, Nguồn (Phát sinh từ khách / Lỗi từ nhân viên), Khối gây lỗi, Khối phân công, **Loại phát sinh = "Chưa có loại — thêm ở Cài đặt → Phát sinh"** (rỗng), Bộ phận, Ưu tiên, Hạn, Người chịu trách nhiệm, Người giám sát, Người thực hiện. Điền: tiêu đề `[THỬ-V10-LAP] L4 Thiếu 1 tấm đá mặt bếp — làm lại, lắp lần 2`, Nguồn **Lỗi từ nhân viên**, khối gây lỗi Xưởng, khối phân công Xưởng, người chịu trách nhiệm Thử Sản Xuất → Tạo phân công ✅ (hộp tự đổi sang "Sửa phân công", đóng bằng Đóng). Danh sách: "Phân công phát sinh (1 việc · 1 người)" nhãn Xưởng · Lỗi NV · Xưởng.
2. **Kết cục:** **làm được một phần.** Tạo được việc giao xưởng, nhưng **không có loại "Thiếu / sai hàng"** (HUONG-DAN nêu "báo sự cố"): công ty chưa có loại phát sinh nào, nên không phân loại / đo được sự cố thiếu hàng; **không có "đơn làm lại" tự sinh, không có ngày lắp lần 2 gắn sự cố** (phải tự dùng Lịch hẹn / Xin dời ngày lắp). Chưa làm các bước đó (đơn làm lại, ngày lắp lần 2) — cần xưởng/Sale phản hồi.
3. **Chức năng:** phân công phát sinh (tab Phát sinh).
4. **"?":** không dùng.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Danh sách "Loại phát sinh" rỗng (Cài đặt → Phát sinh chưa tạo "Thiếu / sai hàng"): người lắp không phân loại được sự cố, không có chuyển tiếp (đơn làm lại / mua đá) tự động | **gây phiền, gần chặn việc** |
   | Hộp có 2 ô gần nhau "Khối gây lỗi" + "Khối phân công" khó hiểu; "Khối gây lỗi" chỉ hiện sau khi đổi Nguồn sang Lỗi NV nên lần Tạo đầu có thể báo thiếu | nhỏ |
   | Thử Sản Xuất không có trong danh sách @ bình luận của thẻ Lắp đặt → muốn nhắc xưởng phải qua phân công | gây phiền (lặp vòng 8) |
6. **Đề xuất:** tạo sẵn loại "Thiếu / sai hàng", "Vỡ / hỏng khi vận chuyển", "Khách đổi ý" khi tạo công ty; chọn loại "Thiếu / sai hàng" thì gợi ý tạo đơn làm lại SX + đặt ngày lắp lần 2. Giữ như cũ: chỉ thêm loại mặc định.
7. **Trao đổi:** phân công giao Thử Sản Xuất (chuông xưởng — chưa xác nhận tới); chưa viết bình luận.

- **Bổ sung trao đổi L3/L4 (~11:12):** theo lệnh PM, viết 1 bình luận ở thẻ Lắp đặt #2: `@Thử Sale … L3 … nhờ chị gọi khách hẹn lại … L4 … @Thử Sản Xuất (không chọn được trong danh sách @) xem phân công thiếu đá giúp`. Gõ `@Thử` chỉ gợi ý Thử Kế Toán, Thử Sale (**vẫn không có Thử Sản Xuất**); gõ tay "@Thử Sản Xuất" thì khung vẫn tô sáng như mention (chưa rõ xưởng có nhận chuông không). Bình luận (4). Tin Kế toán 11:06 tới đúng khung bình luận.
- Phát hiện khi đọc thẻ: mô tả thẻ có "đã bỏ tủ áo … ván MDF thiếu 1 tấm chưa về" — Sale/Xưởng đã tự ghi thay đổi S3 vào ghi chú VC, hạng mục vẫn còn "Tủ áo âm tường 1 cái" (không khớp ghi chú) — nhỏ.

## Lượt 1 — L5 LỖI: kéo sang Nghiệm thu khi sự cố còn mở

1. **Diễn biến:** Kanban (thẻ #2 ở Lắp đặt, phân công L4 còn mở) → hover thẻ → Chuyển giai đoạn → "Nghiệm thu – bàn giao". Thẻ **không chuyển**, dải đỏ: *"Cần quyền 'Chốt / thắng' để đưa vào giai đoạn Nghiệm thu – bàn giao"*.
2. **Kết cục:** bị chặn **nhưng vì thiếu quyền** của tài khoản Thử Lắp Đặt, **không phải vì sự cố còn mở**. → **Không kiểm được luật "sự cố mở thì không nghiệm thu"**: có thể hệ thống chưa có luật đó, hoặc luật quyền đứng trước.
3. **Chức năng:** cổng quyền Chốt/thắng ở giai đoạn cuối.
4. **"?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Đội lắp (người làm nghiệm thu tại nhà khách) không có quyền đưa thẻ sang Nghiệm thu – bàn giao; chỉ Sale/quản lý làm được? Không biết ai → luồng chuẩn 14 bước ở khâu nghiệm thu phải nhờ người khác kéo | **chặn việc** (đội lắp không tự đóng được việc của mình) |
   | Dải đỏ nêu tên quyền nhưng không nói ai có quyền / cách xin | gây phiền |
6. **Đề xuất:** cho vai Đội lắp quyền đưa vào Nghiệm thu khi đã có biên bản/ảnh; nếu giữ cho Sale thì dải đỏ nên có nút "Nhờ Sale nghiệm thu" (gửi bình luận @Sale). Cần thử lại sau khi PM cấp quyền hoặc Sale kéo; vẫn cần thử "sự cố mở" riêng sau đó.
7. **Trao đổi:** chưa viết (PM nhắn gọn).

- **Phản hồi Xưởng (~11:2x, SendMessage):** Xưởng đã tạo đơn làm lại **SX #33 "[THỬ-V10] Làm lại tấm đá thiếu", lắp lần 2 24/12** (hoàn tất phần "đơn làm lại" của L4, do xưởng tự làm). Phân công L4 do Đội lắp giao **không thấy ở "Việc của tôi" hay "Quản lý phát sinh" của Xưởng, chỉ có chuông** → phân công phát sinh giao xưởng khó theo dõi, gây phiền. Ngày lắp lần 2 (24/12) chưa thấy gắn trên thẻ Lắp đặt #2 (vẫn 22/12) → cần Sale/Xưởng sửa.

### L5 — thử lại sau khi PM cấp tạm quyền "Lắp đặt · Chốt / thắng · Mình phụ trách" (11:17)
1. **Diễn biến:** tải lại Kanban → hover thẻ #2 → Chuyển giai đoạn → Nghiệm thu – bàn giao → hiện hộp **"Còn việc chưa xong"**: *"Còn việc chưa xong trước nghiệm thu: 1 đơn làm lại / xưởng khác chưa xong (#33). Ghi lý do (ít nhất 10 ký tự) để vẫn nghiệm thu. Nghiệm thu rồi thì thẻ kết thúc, lần lắp sau không còn thẻ này theo dõi. Sale, xưởng và điều phối được báo kèm lý do."* Hai nút: **Để sau** · Vẫn nghiệm thu (xám tới khi có lý do). Bấm **Để sau** (theo PM, không nghiệm thu).
2. **Kết cục: LUẬT CÓ VÀ HOẠT ĐỘNG ĐÚNG** — kéo vào Nghiệm thu khi còn đơn làm lại #33 chưa xong bị hộp cảnh báo, có đường vượt (lý do ≥10 ký tự, ghi nhật ký, báo Sale/xưởng/điều phối); thẻ ở nguyên cột Lắp đặt. Câu chữ rõ, nói luôn hậu quả ("thẻ kết thúc, lần lắp sau không còn thẻ").
3. **Chức năng:** cổng nghiệm thu khi còn việc chưa xong (đơn làm lại SX #33), quyền Chốt/thắng.
4. **"?":** không dùng.
5. **Chỗ chưa giải được:** (a) hộp nhận ra đơn làm lại #33 của xưởng nhưng **không nhận phân công phát sinh L4** (Đội lắp tạo ở tab Phát sinh còn mở) — chỉ đếm "đơn làm lại / xưởng khác" → việc phát sinh giao tay không chặn nghiệm thu — nhỏ-gây phiền (chưa chắc, không thử tách riêng); (b) quyền Chốt/thắng phải cấp thủ công cho đội lắp (đã nêu).
6. **Đề xuất:** hộp liệt kê tên từng việc chưa xong (#33, phân công L4) kèm link mở; giữ như cũ: chỉ cần ghi số.
7. **Trao đổi:** nhận tin PM bằng SendMessage; không viết bình luận.

## Lượt 1 — L6 LUỒNG: nghiệm thu (11:20)

1. **Diễn biến:** theo PM (Xưởng xong SX #33). Thẻ #2 → tab Phát sinh → phân công L4 có chip trạng thái bấm xoay vòng **Chờ → Đang làm → Xong** (bấm 2 lần) → gạch ngang, "Xong". Đóng thẻ → Kanban → hover thẻ → Chuyển giai đoạn → Nghiệm thu – bàn giao. **Không còn hộp "Còn việc chưa xong"**, **không đòi ảnh / biên bản** — thẻ kết thúc ngay: cột Lắp đặt còn #1, "Xong tháng này 1", dòng "Xem 1 bản ghi đã kết thúc".
2. **Kết cục:** nghiệm thu được, **không bị chặn ảnh/biên bản** (hệ thống không bắt minh chứng ở bước này).
3. **Chức năng:** trạng thái phân công phát sinh, cổng nghiệm thu, thẻ kết thúc.
4. **"?":** không dùng.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Nghiệm thu không yêu cầu ảnh / biên bản / chữ ký khách → thẻ đóng được mà không có bằng chứng (luồng chuẩn mong có "minh chứng nghiệm thu") | gây phiền (hở kiểm soát), không chặn |
   | Đóng thẻ **không hỏi lại** ("thẻ kết thúc, lần lắp sau không còn thẻ này theo dõi") dù lúc có sự cố hộp hiện câu đó; khi hết sự cố chỉ một cú bấm → dễ kéo nhầm | nhỏ |
   | Chip trạng thái phân công là nút bấm xoay vòng không nhãn "bấm để đổi" → người mới không biết | nhỏ |
   | Không thấy đợt 3 (30 tr, sau nghiệm thu) nhắc Kế toán/Sale trên thẻ khi nghiệm thu — chưa kiểm | chưa rõ |
6. **Đề xuất:** thêm bước tuỳ chọn "Đính ảnh/biên bản" khi nghiệm thu (bật được ở Cài đặt Lắp đặt); khi nghiệm thu tự báo @Kế toán "đợt 3 đến hạn thu". Giữ như cũ: chỉ cần thông báo.
7. **Trao đổi:** nhận tin PM bằng SendMessage; chưa viết bình luận nghiệm thu (xem dưới).

## Tổng kết lượt 1 (Đội lắp)
6 tình huống (L1–L6) đã chạy. Chặn việc: (1) thẻ Lắp đặt sinh ra không có phụ trách → Đội lắp không thấy / không có chuông (đã gỡ bằng PM giao); (2) Đội lắp không có quyền Chốt/thắng nghiệm thu (PM cấp tạm). Gây phiền: cổng đợt 2 tắt mặc định (giao hàng khi còn nợ 35 tr); Loại phát sinh rỗng; danh sách @ thiếu Sale/Xưởng; chuông CRM "Đặt Đá" bấm không mở thẻ; không thu hồi tin giao nhầm; nghiệm thu không đòi minh chứng. Chạy tốt: Bảng điều phối, giao không thành, hộp chặn nghiệm thu khi còn đơn làm lại, chuông "Bạn được giao" mở đúng thẻ.

## Lượt 2 — L7 KH: giao / lắp lần 2 cho tấm đá bù (11:40)

1. **Diễn biến:** Kanban Lắp đặt → **không có thẻ nào mới** (Tiếp nhận / Lên lịch giao / Vận chuyển / Lắp đặt đều 0 trừ #1 cũ). Bật "Xem 1 bản ghi đã kết thúc" → thẻ #2 nằm ở **Nghiệm thu – bàn giao** (100%, đã kết thúc). Mở #2: khối Lệnh lắp đặt có **"Cổng giao hàng: đã thu đủ các đợt tới hạn"** và mục **"Đơn làm lại đang chờ (1): #33 … xưởng đã xong · lắp lần 2 24/12/2026 — Chưa nên nghiệm thu: hàng này đi theo thẻ Lắp đặt này — xếp ngày lấy hàng / lắp cho lần 2"** (chỉ là dòng chữ, **không có nút**). Menu Thao tác của thẻ đã kết thúc: chỉ Chuyển công ty · Đổi phụ trách · Lịch hẹn · Huỷ · Xoá thẻ — **không có "Mở lại" hay "Chuyển giai đoạn"**; thẻ ở cột Nghiệm thu không có nút Chuyển giai đoạn khi hover. **Lịch lắp tuần 21–27/12:** thứ Ba 22/12 có #2 (Giao + Lắp, trạng thái Nghiệm thu – bàn giao); **24/12 trống** — lắp lần 2 của #33 không lên lịch. Bảng điều phối: chưa thấy dòng nào cho lần 2.
2. **Kết cục: KẸT — không giao / lắp lần 2 được trên giao diện.** Không có thẻ để kéo sang Vận chuyển → **không kiểm được cổng đợt 6 tr**. Nguyên nhân gốc: ở L6 hệ thống **cho nghiệm thu #2 dù còn đơn làm lại #33 đang chờ lắp lần 2** (hộp chặn chỉ bắt khi xưởng chưa xong); khi #33 xong rồi mới nghiệm thu thì thẻ kết thúc và hàng đi kèm mất chỗ theo dõi, còn Xưởng báo SX #34 "chưa có đơn vị lắp đặt" nên cũng không sinh thẻ mới.
3. **Chức năng:** thẻ đã kết thúc, đơn làm lại đang chờ, Lịch lắp tuần, cổng giao hàng.
4. **"?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Dòng "Chưa nên nghiệm thu… xếp ngày lấy hàng / lắp cho lần 2" chỉ hiện **sau khi** đã nghiệm thu (thẻ đã khoá), lúc kéo nghiệm thu hộp chặn không nhắc vì #33 "xưởng đã xong" nhưng **chưa lắp** → Đội lắp nghiệm thu nhầm | **chặn việc** (lần 2 không còn thẻ để giao/lắp) |
   | Thẻ đã nghiệm thu không mở lại được (không "Mở lại"/kéo lùi); xoá thẻ không giúp (mất lịch sử) | **chặn việc** |
   | Đơn làm lại / SX #34 không tự sinh thẻ Lắp đặt mới khi xưởng xong ("chưa có đơn vị lắp đặt"); Lịch lắp tuần 24/12 trống | **chặn việc** |
   | Dòng "Đơn làm lại đang chờ" không có nút hành động (Tạo thẻ lắp lần 2 / Mở lại thẻ) | gây phiền |
6. **Đề xuất:** (a) hộp nghiệm thu đếm cả đơn làm lại "xưởng đã xong nhưng chưa lắp" như việc chưa xong; (b) nút **"Tạo thẻ lắp lần 2"** trên dòng "Đơn làm lại đang chờ" (sinh thẻ Lắp đặt mới ở Tiếp nhận, giữ phụ trách + địa chỉ); (c) cho Quản lý "Mở lại" thẻ đã nghiệm thu kèm lý do. Giữ như cũ: chỉ làm (a).
7. **Trao đổi:** nhận Xưởng/PM bằng SendMessage; chưa viết bình luận trên thẻ (thẻ đã khoá để bình luận? chưa thử).

### L7 — thử lại sau khi PM mở lại thẻ #2 về "Lên lịch giao" (~11:38)
1. **Diễn biến:** mở #2 (nay ở **Lên lịch giao**, tiến độ 100%) → mở cột thông tin → ô **Ngày lấy hàng** sửa 22/12 → 24/12, bắt buộc **Lý do đổi lịch đã hẹn** → Lưu: **báo lỗi đỏ "Ngày lấy hàng 24/12/2026 sau ngày lắp 22/12/2026 — chọn ngày từ ngày lắp trở về trước"** (lỗi lặp vòng 7/8: lấy hàng không được sau ngày lắp của deal). → "Xin dời ngày lắp" (Xin Sale dời ngày lắp của deal): hộp Ngày lắp mới 24/12/2026, Bên gây trễ (Khách / Nội bộ / Bên thứ ba) = Nội bộ, Lý do → Gửi đề nghị ✅ ("Đã gửi đề nghị", ngày lắp vẫn 22/12 chờ Sale duyệt). Khối Lệnh lắp đặt còn "Cổng giao hàng: đã thu đủ các đợt tới hạn" và "Đơn làm lại đang chờ (1) #33 … xưởng đã xong · lắp lần 2 24/12/2026".
   Rồi Kanban → hover → Chuyển giai đoạn → **Vận chuyển**: lần bấm đầu thẻ chưa đổi cột (không có dải đỏ), lần bấm thứ hai thẻ **sang cột Vận chuyển**, không hộp chặn, không cảnh báo tiền.
2. **Kết cục:** **cổng giao hàng KHÔNG chặn** — thẻ sang Vận chuyển dù PM nói đợt 6 tr (hạn hôm nay) chưa thu và PM đã bật "Cổng giao hàng" ở cột Vận chuyển (11:28). Dòng trạng thái của thẻ vẫn ghi "đã thu đủ các đợt tới hạn" → **hoặc đợt 6 tr chưa được tính là "tới hạn", hoặc cổng không so đúng đợt** (chưa phân biệt được; cần Kế toán xác nhận đợt 6 tr thật sự chưa thu và hạn hôm nay). Chưa viết @Thử Kế Toán ở lượt này.
3. **Chức năng:** lịch lấy hàng (470), Xin dời ngày lắp, cổng giao hàng, mở lại thẻ (PM).
4. **"?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Cổng giao hàng không chặn khi còn đợt 6 tr (hoặc không tính đợt đó); câu trạng thái "đã thu đủ các đợt tới hạn" có thể sai → **lặp lỗi hở cổng tiền** | **gây phiền, nghiêm trọng về tiền** |
   | Ngày lấy hàng không được sau ngày lắp của deal → muốn lắp lần 2 phải xin Sale dời ngày lắp cả deal (đi vòng, đợi Sale), trong khi lần 1 đã xong | gây phiền |
   | Lần bấm đầu "Vận chuyển" không phản hồi (thẻ không đổi, không báo), phải bấm lần hai | nhỏ |
   | Thẻ phải nhờ **quản trị mở lại** mới có chỗ làm lần 2 (Đội lắp không tự mở lại / tạo thẻ lần 2) — đã ghi ở L7 lượt trước | **chặn việc** (đã gỡ nhờ PM) |
6. **Đề xuất:** cổng giao hàng hiển thị rõ "đợt nào đang tính / còn nợ N tr"; cho lấy hàng lần 2 theo ngày lắp lần 2 của đơn làm lại (#33 24/12) thay vì ngày lắp của deal; nút "Tạo thẻ lắp lần 2" (đã nêu).
7. **Trao đổi:** nhận PM bằng SendMessage; đề nghị dời lắp 24/12 gửi cho Sale qua chuông Sale (chưa xác nhận).

### L7 — thử lần 3 (~11:46): sau khi Sale duyệt dời lắp 24/12 và đặt hạn đợt "Trước giao lần 2" 6 tr = 09/12 (quá hạn), chưa thu
- Thẻ #2 đang ở Vận chuyển (lắp 24/12 đã đổi). Tải lại → Chuyển giai đoạn → **Lên lịch giao**: hiện hộp **"Lý do lùi về giai đoạn…"** bắt buộc nhập lý do (ghi vào dòng thời gian) → xác nhận ✅ (lùi cột đòi lý do, kéo tới thì không — hợp lý).
- Chuyển giai đoạn → **Vận chuyển** lần nữa: **thẻ sang Vận chuyển ngay, KHÔNG hộp chặn, KHÔNG dải đỏ** dù đợt 6 tr **đã quá hạn từ 09/12 và chưa thu**, và PM đã bật "Cổng giao hàng" ở cột Vận chuyển.
- **Kết luận L7: cổng giao hàng không chặn trong cả 3 lần thử** (đợt 2 35 tr chưa thu lúc cổng tắt; đợt 6 tr quá hạn lúc cổng bật). Ghi nhận mức **gây phiền, nghiêm trọng về tiền**; cần xem cài đặt cổng (cột nào, dùng "tới hạn" hay "đủ đợt trước giao") — ngoài tầm giao diện Đội lắp. Chưa kiểm xem dòng "Cổng giao hàng: …" trên thẻ có đổi chữ (không mở lại thẻ lần này).
- Đề xuất bổ sung: nút "Xem cổng giao hàng tính thế nào" hoặc hiển thị danh sách đợt đang tính ngay trên dòng cổng.

## Lượt 2 — L8 LUỒNG: lắp lần 2 (đá + kệ) và nghiệm thu lần 2 (~11:49)

1. **Diễn biến:** thẻ #2 đang ở Vận chuyển (lắp 24/12). Kanban → hover thẻ → Chuyển giai đoạn → **Lắp đặt** ✅ (không hộp, không dải đỏ, ngay) → Chuyển giai đoạn → **Nghiệm thu – bàn giao** ✅: thẻ **kết thúc ngay** (cột Lắp đặt chỉ còn #1; "Xong tháng này 1"; "Xem 1 bản ghi đã kết thúc"). **Không hộp "Còn việc chưa xong", không đòi ảnh / biên bản** (đúng như L6, người dùng cho bỏ bước ảnh). Tôi không mở lại thẻ để xem trạng thái SX #34 (kệ gia vị) nên chưa biết kệ đã "đi theo thẻ" hay vẫn chờ.
2. **Kết cục:** làm được trơn tru **nhưng không có kiểm soát nào** ở cả ba cột (Vận chuyển / Lắp đặt / Nghiệm thu): đợt 6 tr quá hạn chưa thu, đơn làm lại, kệ (SX #34) — không cái nào làm hệ thống dừng. Chức năng đúng như mô tả (thẻ chạy hết luồng) nhưng cổng tiền không hoạt động (đã ghi L7).
3. **Chức năng:** Chuyển giai đoạn, nghiệm thu, thẻ kết thúc.
4. **"?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Cổng giao hàng/nghiệm thu không còn chặn gì ở lần 2: tiền quá hạn 6 tr, đợt 3 sau nghiệm thu không nhắc | **gây phiền, nghiêm trọng về tiền** |
   | SX #34 (kệ gia vị, lắp 24/12) báo "chưa có đơn vị lắp đặt" — chưa rõ có gắn vào thẻ #2 khi nghiệm thu không → kệ có thể bị "nghiệm thu" mà chưa lắp | chưa rõ — cần Xưởng/PM kiểm |
   | Không có minh chứng nghiệm thu (đã ghi L6) | gây phiền |
6. **Đề xuất:** nghiệm thu lần 2 nên liệt kê đơn làm lại/đơn kèm thẻ (#33, #34) với tình trạng "đã lắp?" trước khi cho kết thúc; cổng tiền hiển thị đợt đang nợ. Giữ như cũ: chỉ nhắc bằng chữ.
7. **Trao đổi:** nhận PM bằng SendMessage; chưa viết bình luận trên thẻ (thẻ đã kết thúc).

## Lượt 3 — L9 KH: khách gọi "chưa thấy kệ gia vị" (SX #34) (~11:57)

1. **Diễn biến:** theo X8 của Xưởng: SX #34 "Thêm kệ gia vị" (1 cái, lắp 24/12) đã Hoàn thành, không bàn giao được cho Lắp đặt ("chưa có đơn vị lắp đặt"), không tự đi theo #2 như #33. Đội lắp tìm: (1) **Kanban Lắp đặt**: chỉ thẻ #1 cũ và #2 đã kết thúc → **không có thẻ kệ**; (2) mở #2 (đã kết thúc): khối Lệnh lắp đặt → **Hạng mục: Tủ bếp chữ U, Tủ áo âm tường, Đá mặt bếp, Phụ kiện** — **không có kệ gia vị**; mục "Đơn làm lại đang chờ (1)" chỉ có **#33**, **không có #34**; vẫn ghi "Chưa nên nghiệm thu: hàng này đi theo thẻ Lắp đặt này — xếp ngày…" dù #2 đã nghiệm thu lần 2 (dòng chữ cũ không cập nhật); "Thẻ Sản xuất" chỉ nhắc #32; (3) Lịch lắp tuần 21–27/12 (lần trước) 24/12 trống; Bảng điều phối không có dòng kệ. Chưa đọc "Hành trình deal" bằng chữ (không lấy được từ trang).
2. **Kết cục: KẸT — không giao / nghiệm thu được kệ**: không có thẻ Lắp đặt nào mang kệ, đường duy nhất là nhờ quản trị tạo/gán đơn vị lắp cho SX #34 hoặc mở lại #2 lần nữa (không có "Mở lại" cho Đội lắp). Trả lời khách trên hệ thống: Đội lắp chỉ thấy "đã nghiệm thu #2" (không thấy kệ) → khách gọi mà người lắp **không có câu trả lời** trên hệ thống.
3. **Chức năng:** Kanban Lắp đặt, thẻ đã kết thúc, "Đơn làm lại đang chờ", Lịch lắp tuần, Bảng điều phối.
4. **"?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Đơn **thêm hàng** (kệ gia vị, đơn không phải "làm lại") của một deal đã sang Lắp đặt không có đường sinh thẻ Lắp đặt / gắn vào thẻ cũ; xưởng "không có nút", Đội lắp không thấy gì | **chặn việc** |
   | "Đơn làm lại đang chờ" chỉ nhận đơn làm lại (#33), bỏ sót đơn thêm hàng (#34) và không tự mất dòng "Chưa nên nghiệm thu" sau khi đã nghiệm thu | gây phiền |
   | Thẻ đã kết thúc không có nút "Mở lại / Thêm hạng mục" cho Đội lắp | gây phiền |
6. **Đề xuất:** khi SX xong mà deal đã có thẻ Lắp đặt (kể cả đã kết thúc), tự gắn vào "Đơn đang chờ" của thẻ đó + hiện nút "Tạo thẻ lắp lần N" / "Mở lại"; hộp bàn giao của xưởng cho chọn "Gắn vào thẻ lắp #2". Giữ như cũ: chỉ cần nút của xưởng "Bàn giao Lắp đặt" xuất hiện khi deal đã có thẻ lắp.
7. **Trao đổi:** nhận Xưởng bằng SendMessage; không viết bình luận (thẻ đã kết thúc).

## Tổng kết lượt 2–3 (Đội lắp)
L7: cổng giao hàng không chặn (đợt 6 tr quá hạn) — **chặn việc về tiền**. L8: lắp + nghiệm thu lần 2 trơn tru, không kiểm soát nào. L9: **không giao được kệ gia vị** — không có thẻ Lắp đặt cho đơn thêm hàng (chặn việc). Lượt 3 chỉ sinh thêm 1 chỗ kẹt mới thật (đơn thêm hàng không có đường sang Lắp đặt).

## (cũ) L6
Chưa làm — chờ PM: cần cấp quyền "Chốt / thắng" cho Thử Lắp Đặt hoặc Sale kéo thẻ sang Nghiệm thu; ảnh/biên bản cần người dùng.
