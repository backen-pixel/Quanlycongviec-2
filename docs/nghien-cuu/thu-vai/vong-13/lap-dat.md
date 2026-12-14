# Vòng 13 — Lắp đặt (Thử Lắp Đặt)

12/12/2026 · Claude in Chrome "Browser 1", `http://lapdat.localhost:5174`. Chỉ bấm / gõ trên giao diện.
Lượt 1: vai **Đội lắp đặt** (L1–L7). Lượt 2: vai **Điều phối VC – LĐ** (L8–L11, PM đổi vai tạm).

## Trước khi có thẻ V13 (số nền)

- Đăng nhập sẵn: "Thử Lắp Đặt · Đội lắp đặt", công ty Nhôm Kính Phúc Đạt, chuông 35 tin (tin mới nhất 23:15 11/12, đều của V12).
- Tổng quan Lắp đặt (kỳ 01–31/12/2026): Mới trong kỳ **4** · Đang xử lý **3** · Hoàn thành **1** · Huỷ **0** · Tỉ lệ hoàn thành 96% (lần tải sau hiện 100%) · Quá hạn 0 · Đến hạn hôm nay 0 · Chưa giao phụ trách **0**. Phễu: Lắp đặt 3; kết thúc: Nghiệm thu 1.
- Lịch lắp tuần (07–13/12): 0 lượt. Bảng điều phối đội (07–13/12): "Chưa có đội lắp nào"; hàng "Chưa giao đội" trống.

## Lượt 1 · vai Đội lắp đặt — L1 Tìm thẻ Lắp đặt (N2, chờ N1, N3, N4)

**Ngành:** N2 (thẻ #6 do Sale lập từ deal #474).

1. **Diễn biến:**
   - Nhận tin đánh thức từ Sale: "Có thẻ Lắp đặt #6 [THỬ-V13-N2] mới (Sale lập từ deal #474), xem chuông".
   - Tải lại trang Lắp đặt: lần đầu "Đang mở QLCV2…" ~10 giây, menu bên trái chỉ tải được Nhân sự + Hệ thống (nghẽn); ô tìm trong Danh sách hiện dải đỏ "Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút." (~22:56). Chờ ~40 giây thì tải lại được.
   - Chuông: vẫn **35**, tin mới nhất 23:15 11/12 (V12). **Không có tin về #6.**
   - Danh sách (cập nhật 22:56) và Kanban (22:57): vẫn 3 thẻ cũ; cột Tiếp nhận 0; "Chưa nhận" 0. Ô tìm trong Danh sách gõ "V13" → "Không có thẻ nào khớp 'V13'". Ô tìm trên cùng gõ "#6", rồi "THỬ-V13-N2" + Enter → không ra gì.
2. **Kết cục:** **Lỗi — chặn việc.** Đội lắp không thấy thẻ #6 ở bất kỳ đâu; không mở được thẻ nên cũng không bình luận được. Đã nhắn Sale một câu (SendMessage) nhờ đổi phụ trách / thêm thành viên. Giống lỗi vòng 10 (L1) và vòng 12: thẻ Lắp đặt sinh ra không gán đội lắp.
3. **Chức năng:** chuông, Kanban, Danh sách, ô tìm thẻ, ô tìm trên cùng.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Thẻ Lắp đặt Sale lập từ deal không tới đội lắp: không chuông, không hiện, không tìm ra | **chặn việc** |
   | Đội lắp không có cách nào tự xin vào thẻ hay biết thẻ tồn tại (ô "Chưa nhận" chỉ đếm thẻ mình thấy) | gây phiền |
   | CSDL dev nghẽn ~1 phút khi 6 phiên cùng chạy (22:56) | nhỏ (môi trường) |
6. **Đề xuất:** khi lập Lắp đặt (từ deal hay từ xưởng) bắt chọn người lắp nhận lệnh (573 làm việc này ở hộp của xưởng; cần cả ở hộp "Kế hoạch SX & VC/LĐ" của Sale), hoặc báo chuông cho mọi người có vai Đội lắp / Điều phối của công ty. Phương án giữ như cũ: thẻ chưa giao hiện cho vai Điều phối ở hàng "Chưa giao đội".
7. **Trao đổi:** nhận Sale bằng SendMessage; chuông **không tới**; gửi lại Sale một câu bằng SendMessage (không bình luận được vì không mở được thẻ).

- Sale trả lời (SendMessage, tới sau khi PM đã giao): Sale **không mở / không đổi phụ trách được** thẻ Lắp đặt #6 do chính mình lập (chỉ xem tóm tắt), phải nhờ PM ở bình luận deal #474 → chỉ quản trị gỡ được kẹt này (**gây phiền**, nối với chặn việc ở trên).

### L1 (tiếp) — sau khi PM giao phụ trách (23:07)
- Nhận tin PM bằng SendMessage. Tải lại Kanban: chuông **36** (tăng 1), tin đầu "Bạn được giao [Lắp đặt – Vận chuyển #6] [THỬ-V13-N2] … — bởi Nguyễn Quản Trị" 23:07. Bấm tin → **mở đúng thẻ #6** ✅.
- Kanban: cột Tiếp nhận 1, thẻ #6 nhãn "MỚI · Chờ tiếp nhận", "Giao 21/12 · Lắp 21/12", phân loại **Cửa** ✅. Lịch sử: "Phụ trách: chưa giao → Thử Lắp Đặt" (Nguyễn Quản Trị 23:07) — xác nhận thẻ do Sale tạo 22:54 không có phụ trách.
- Thẻ có: Đơn bán #474, Sale phụ trách Thử Sale, Thẻ SX #43 (đang "Hoàn thành – đóng gói"), lấy hàng 21/12 08:00, ngày lắp 21/12 (Sale hẹn khách), hạng mục m² (cửa đi 1,98 m², cửa sổ 2 bộ, vách 2 m², khoá 2 bộ). "Hạn cột: Chưa có", "Cột chưa cài số ngày trước lắp". Bộ nhiệm vụ trống ("Chưa có việc nào").
- 23:08 bấm **Tiếp nhận** trong khối Lệnh lắp đặt ✅ ("Đã tiếp nhận · Thử Lắp Đặt 23:08").
- **Kết cục L1 (N2):** Đạt một phần — tới được sau khi PM gỡ (~13 phút từ lúc Sale lập thẻ 22:54 tới 23:07). Lịch tuần / Danh sách xem ở L8.
- Chỗ chưa giải thêm:
  | Chỗ | Mức |
  |---|---|
  | Hạng mục "Cửa sổ nhôm kính (2 bộ) · 1,2 x 1,4 m / bộ · **1,68 m2**": cột số lượng ghi diện tích một bộ, không phải tổng 3,36 m² → đội lắp dễ hiểu sai khối lượng | gây phiền |
  | Thẻ Lắp đặt ngành Cửa không có bộ việc nào (Bộ nhiệm vụ trống) — "thiếu cấu hình ngành" | nhỏ |

## Lượt 1 · vai Đội lắp đặt — L2 Xem thông tin khách (N2)

1. **Diễn biến:** mở thẻ #6, cột Thông tin: Mô tả "Khách: [. C. T. M. B. Hai — Địa chỉ lắp: Số 132 đường Thử V13, phường Thử". Khối Lệnh lắp đặt: "SĐT khách: **Xem SĐT**" (rê chuột: "Mỗi lần xem được ghi nhật ký"). Bấm → hiện số (số giả của đơn thử). Mở tab Lịch sử của thẻ: **không có dòng "xem SĐT"**.
2. **Kết cục:** **Đạt một phần.** SĐT ẩn sau nút Xem, có câu "ghi nhật ký". Nhưng:
   - **Tên đầy đủ của khách lộ ngay ở tiêu đề thẻ** ("… — chị Thử Mười Ba Hai"), vì thẻ lấy tên deal. Tên viết tắt ở Mô tả vô nghĩa.
   - Tên viết tắt sai dạng: "[. C. T. M. B. Hai" (lấy cả chữ "[THỬ-V13-N2]" làm chữ đầu).
   - Đội lắp không kiểm được nhật ký xem SĐT (không có trong Lịch sử thẻ) → để L9 vai Điều phối hoặc PM xác nhận.
3. **Chức năng:** cột Thông tin, khối Lệnh lắp đặt, nút Xem SĐT, Lịch sử.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Tiêu đề thẻ Lắp đặt mang tên đầy đủ khách (từ tên deal) — luật "chỉ tên viết tắt" không giữ được | gây phiền (riêng tư) |
   | Tên viết tắt lấy cả tiền tố trong ngoặc vuông | nhỏ |
   | Người xem không thấy lần xem SĐT của mình được ghi ở đâu | nhỏ |
6. **Đề xuất:** khi sinh thẻ Lắp đặt, tiêu đề dùng "#đơn + loại hàng + tên viết tắt"; viết tắt bỏ phần trong ngoặc vuông. Giữ như cũ: tiêu đề như deal, chỉ ẩn SĐT.
7. **Trao đổi:** không.

## Lượt 1 · vai Đội lắp đặt — L3 Đi qua các cột, cổng giao hàng (N2)

1. **Diễn biến:** trong thẻ #6, bấm từng bước trên thanh Tiến trình (23:09): Tiếp nhận → **Lên lịch giao** → **Vận chuyển** → **Lắp đặt**. Mỗi bước đi ngay, không hộp hỏi, không cảnh báo tiền. Lịch sử ghi 3 dòng "Chuyển …".
   - Bình luận: gõ "@Th" → **không gợi ý ai** (thẻ chỉ 1 thành viên là đội lắp; **Sale tạo thẻ cũng không phải thành viên**). Tab Thành viên → Thêm thành viên → lọc "Thử" → chọn tất cả (Thử Kế Toán, Thử Sale, Thử Sản Xuất) → Đưa vào danh sách chờ → Thêm 3 thành viên ✅ (4). Gõ "@" lại: chỉ có "Tất cả" + Nguyễn Quản Trị (**3 người vừa thêm chưa vào danh sách @**). Chọn @Tất cả, gửi bình luận `[THỬ-V13-L] L3 N2: 23:09 …KHÔNG có cổng giao hàng nào chặn… đợt "trước giao" 60% của deal #474 đã thu chưa?…` ✅ (Bình luận 1).
   - Mở Cài đặt Lắp đặt – Vận chuyển (đội lắp: "Chỉ xem") → tab **Bàn giao & đồng bộ**: cả 5 cột **không bật "Cổng giao hàng"**; "Deal sang" đều "— không —".
2. **Kết cục (lần 1):** **thiếu cấu hình cổng** (PM xếp loại) — cổng giao hàng không chặn vì công ty chưa bật ở cột nào (giống vòng 10); vẫn là chỗ hở về tiền vì mặc định tắt. Đội lắp có thể giao + lắp khi khách còn nợ đợt trước giao. Chưa xác nhận đợt 60% đã thu hay chưa (đã hỏi Sale, Kế toán). Đã báo PM: nếu bật cổng thì thử lại (cần kéo lùi #6).
3. **Chức năng:** thanh Tiến trình (bấm bước để chuyển cột), Thêm thành viên, bình luận @, Cài đặt → Bàn giao & đồng bộ.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Cổng giao hàng tắt mặc định ở mọi cột; deal N2 có đợt "trước giao" mà không cột nào chặn | **chặn việc** (tiền) |
   | "Deal sang" trống ở mọi cột → deal không đồng bộ khi thẻ Lắp đặt đi (ảnh hưởng L6, L11) | gây phiền |
   | Bấm bước trên Tiến trình là chuyển cột ngay, không hỏi lại — dễ bấm nhầm nhảy 2–3 cột | gây phiền |
   | Thẻ sinh ra chỉ có đội lắp; Sale (người tạo) không là thành viên; người vừa thêm chưa có trong danh sách @ (lặp vòng 8, 10) | gây phiền |
6. **Đề xuất:** bật sẵn cổng ở cột Vận chuyển khi deal có đợt "trước giao"; hoặc cảnh báo vàng "khách còn nợ đợt …" khi cổng tắt. Người tạo thẻ tự là thành viên. Bấm bước xa hơn 1 cột thì hỏi lại. Giữ như cũ: cổng tuỳ chọn, chỉ thêm cảnh báo.
7. **Trao đổi:** bình luận 1 @Tất cả (nhắc Thử Sale, Thử Kế Toán bằng chữ); đánh thức Sale + PM bằng SendMessage.

### L3 (tiếp) — Sale trả lời (23:13)
- Tin tới bằng **chuông** (23:13, ~3 phút sau bình luận của đội lắp) + SendMessage đánh thức. Bấm tin → mở đúng thẻ #6 nhưng ở tab **Công việc**, không nhảy tới Bình luận (tab ghi "Bình luận (2) · 1 mới") — nhỏ.
- Nội dung: đợt "Trước giao hàng" của HD-00062 (deal #474) **chưa thu đồng nào**; mới thu cọc; đợt trước giao **hạn 20/12**.
- ~~Phát hiện thêm: cổng chỉ xét đợt đã tới hạn nên giao sớm lọt~~ — **sai, đã kiểm lại 23:16**: khi bật cổng, đợt "Trước giao hàng" hạn 20/12 (chưa tới hạn) vẫn chặn. Chỉ còn câu chữ ở Cài đặt ("các đợt đã tới hạn") gây hiểu lầm — nhỏ.

### L3 (tiếp) — thử lại sau khi PM bật cổng ở Vận chuyển (23:16)
- PM báo (SendMessage) đã bật tạm "Cổng giao hàng" ở cột Vận chuyển.
- Trong thẻ #6 bấm bước "Lên lịch giao" để lùi → hộp **"Lý do lùi về giai đoạn 'Lên lịch giao'"** (bắt buộc) → ghi lý do → Xác nhận chuyển ✅. (Đi tới không hỏi, đi lùi có hỏi lý do — tốt.)
- Bấm "Vận chuyển" → **bị chặn**, dải đỏ: *"Chưa qua cổng giao hàng 'Vận chuyển': đợt 'Trước giao hàng' (hạn 20/12/2026) chưa thu đủ. Người có quyền chốt ghi đè được (nhập lý do)"*. Thẻ ở nguyên Lên lịch giao. ✅ Câu chặn nói rõ đợt nào, hạn nào.
- Đội lắp **không mở được deal #474** (không có CRM) nên báo Sale qua bình luận thẻ #6: lúc này danh sách @ đã có **Thử Sale** (sau khi Sale bình luận; Thử Kế Toán, Thử Sản Xuất vẫn chưa có). Bình luận 3 @Thử Sale mời ghi thu S5; đánh thức Sale bằng SendMessage.
- **Kết cục lần 2:** cổng chặn **Đạt**; chờ S5 để thử qua cổng.

### L3 (tiếp) — sau S5 (23:27)
- Sale bình luận 23:27 (chuông + SendMessage): đã ghi thu đợt "Trước giao hàng" 14.262.480 vào HD-00062 (đã thu 21.393.720, còn 2.377.080 là đợt sau nghiệm thu); thẻ hiện "Cổng giao hàng: đã thu đủ các đợt tới hạn". Bình luận của đội lắp có dấu "Đã xem: Thử Sale" (tốt).
- Tải lại thẻ, bấm "Vận chuyển" → **sang ngay**, không cần ghi đè ✅.
- **Kết cục L3 (N2):** **Đạt** (sau khi PM bật cổng). Lần đầu: thiếu cấu hình cổng.

## Lượt 1 · vai Đội lắp đặt — L6 Nghiệm thu (N2)

1. **Diễn biến:** thẻ #6 bấm "Lắp đặt" → sang ✅. Bấm "Nghiệm thu – bàn giao" → dải đỏ *"Cần quyền 'Chốt / thắng' để đưa vào giai đoạn Nghiệm thu – bàn giao"*, thẻ ở nguyên. Tìm nút biên bản / chữ ký / ảnh: khối Lệnh lắp đặt không có; tab Tài liệu chỉ có "Tài lên" tệp (Chrome không chọn được tệp → **cần người dùng**). Ghi chú nghiệm thu bằng bình luận 5 @Thử Sale.
2. **Kết cục:** **Không thử được** ở vai Đội lắp — đội lắp không có quyền chốt nghiệm thu; dời sang L11 (Điều phối). Chưa kiểm được "deal sang bước sau / đợt nghiệm thu thành tới hạn".
3. **Chức năng:** Tiến trình, tab Tài liệu, bình luận.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Đội lắp (người ở tại nhà khách) không ghi được nghiệm thu; không có ô "biên bản nghiệm thu" (ảnh + chữ ký + ghi chú) để đội lắp nộp cho người chốt | gây phiền |
   | Không có chữ ký khách trên giao diện | gây phiền |
   | Ảnh nghiệm thu: cần người dùng tải (giới hạn Chrome) | nhỏ (môi trường) |
6. **Đề xuất:** đội lắp có nút "Gửi nghiệm thu" (ảnh, chữ ký, ghi chú) → người có quyền chốt duyệt một bấm. Giữ như cũ: đội lắp ghi bình luận + tải ảnh, điều phối kéo cột.
7. **Trao đổi:** bình luận 5 @Thử Sale.

## Lượt 1 · vai Đội lắp đặt — L4 Giao hai chuyến (N4)
- **Không thử được.** Không có thẻ Lắp đặt N4 (Metalla) — PM báo N4 không có. Ghi thêm từ thẻ N1/N2/N3: khối Lệnh lắp đặt chỉ có "Giao không thành…", **không có cách ghi giao từng phần** (giao diện không có) — gây phiền cho ngành Cơ khí / đơn nhiều chuyến.

## Lượt 1 · vai Đội lắp đặt — L5, L7
- Thẻ N1 #7 chỉ tới sau khi đã đổi vai → chạy ở lượt 2 (mục dưới).

---

# Lượt 2 · vai Điều phối VC – LĐ (PM đổi vai tạm ~23:30)

Tải lại trang: góc phải ghi "Điều phối VC – LĐ". Khác vai Đội lắp: thấy cả thẻ **Chưa giao** (Chưa nhận 1→2), có nút **Tạo thẻ**, cột **Giá trị**, dòng **Phí VC – LĐ** trên thẻ.

## Lượt 2 · Điều phối — L11 Chốt nghiệm thu (N2)

1. **Diễn biến:** mở #6 (đang Lắp đặt), bấm "Nghiệm thu – bàn giao" trên Tiến trình → sang ngay, nhãn "Kết thúc 12/12/2026". Không hỏi lại, không đòi ảnh / biên bản / chữ ký.
2. **Kết cục:** **Đạt một phần.** Chốt được. **Deal không đồng bộ cột** vì "Deal sang" ở Cài đặt → Bàn giao & đồng bộ để trống mọi cột (đã ghi ở L3); đợt "sau nghiệm thu" 10% có thành "tới hạn" không thì vai này không xem được CRM → nhờ Sale / Kế toán xác nhận.
   - Sau khi chốt, bấm Sửa nhập phí VC: form vẫn mở cho gõ, bấm Xong mới báo *"Thẻ đã kết thúc (thắng / huỷ) — người có quyền 'Chốt / thắng' mở lại giai đoạn trước khi sửa"* → phí VC không ghi được sau nghiệm thu.
3. **Chức năng:** Tiến trình, Sửa thông tin.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Nghiệm thu một bấm, không bắt buộc ảnh / biên bản / chữ ký khách (trong khi báo sự cố lại bắt ảnh) | gây phiền |
   | Deal không sang bước sau khi nghiệm thu (Deal sang trống) | gây phiền |
   | Thẻ đã kết thúc vẫn mở form Sửa, gõ xong mới báo khoá; phí VC thường biết sau khi giao xong mà không nhập được | gây phiền |
6. **Đề xuất:** nghiệm thu cần ít nhất ghi chú hoặc ảnh; thẻ kết thúc thì nút Sửa mờ, riêng "Phí VC – LĐ" vẫn cho nhập. Giữ như cũ: chỉ làm mờ nút Sửa.
7. **Trao đổi:** không (đã ghi ở bình luận 5 lượt 1).

## Lượt 2 · Điều phối — L8 Xếp đội, Lịch tuần (N1, N3)

1. **Diễn biến:**
   - Danh sách: #7 N1 (Sale lập 23:31) và #8 N3 (23:33) **"Chưa giao"**. Bảng điều phối mở ở tuần này (trống) → bấm "›" 2 lần → tuần 21–27/12: #7 ở hàng **"Chưa giao đội"** (Lấy 23/12 08:00, Lắp 24/12).
   - **Kéo** ô "Lấy #7" lên hàng "Thử Lắp Đặt" → "Đã cập nhật #7", cả ô Lấy và Lắp sang hàng đội ✅ (không hỏi lại).
   - #8: mở thẻ → Sửa → "Người phụ trách": danh sách **27 người — toàn bộ nhân viên công ty** (Kinh doanh, Kế toán, CSKH, người thật…), không lọc đội lắp → chọn Thử Lắp Đặt → Xong ✅.
   - Lịch lắp tuần 21–27/12: "9 lượt giao / lắp", đủ #6 (xong), #7, #8 đúng ngày, có tên thành viên từng thẻ, lọc "Mọi người" theo từng người ✅.
   - **Đổi đội cho N3:** **không thử được** — chỉ có một tài khoản thử đội lắp (Thử Lắp Đặt); người lắp khác trong danh sách là người thật (không được giao).
   - Tự giao cho mình thì chuông không báo (hợp lý).
2. **Kết cục:** **Đạt một phần** (xếp đội được; đổi đội không thử được).
3. **Chức năng:** Danh sách, Bảng điều phối (kéo thả), Sửa thông tin, Lịch lắp tuần.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Bảng điều phối và Lịch tuần luôn mở ở tuần hiện tại; thẻ ở tuần sau phải bấm "›" mới thấy, không có dấu "tuần sau có N thẻ chưa giao" | gây phiền |
   | Ô "Người phụ trách" liệt kê mọi nhân viên, không lọc phòng Vận chuyển – Lắp đặt → dễ giao nhầm | gây phiền |
   | Bảng điều phối ghi "Chưa có đội lắp nào" ở tuần trống dù có đội | nhỏ |
   | Danh sách người (và hộp Thêm thành viên) có "[THỬ-V13-H] Nhân viên mới — Hành chính - Nhân sự" (NV08295) trong công ty Phúc Đạt, trong khi phiên Nhân sự thử ở HST "Nội thất Mẫu" → cần PM / H xác nhận tạo nhầm HST hay lộ chéo | **cần xác nhận** |
6. **Đề xuất:** Bảng điều phối có ô "Thẻ chưa giao (mọi tuần)"; ô Người phụ trách lọc sẵn phòng VC–LĐ, có nút "xem tất cả". Giữ như cũ: thêm số đếm chưa giao ở nút "›".
7. **Trao đổi:** không.

## Lượt 2 · Điều phối — L5 Đổi ngày giờ lấy hàng (N1)

1. **Diễn biến:** Bảng điều phối, kéo ô "Lấy #7" sang hàng "Chưa giao đội" ngày 22/12 → không ăn (không báo). Bấm bút chì trên ô → hộp **"Đổi lịch #7"** (Ngày lấy hàng, Giờ, Đội, Giờ lắp; ghi "ngày lắp 24/12/2026 (đổi ở deal)"). Đổi 23/12 08:00 → **22/12 14:30** → hiện thêm ô **"Lý do đổi lịch đã hẹn \*"** → ghi lý do → Lưu ✅. Lịch sử thẻ: "Sửa giờ giao, ngày giao · Lý do: …" ✅.
   - Bình luận #7 @Tất cả hỏi Sale, Xưởng chuông có tin không (chờ trả lời). Câu dưới ô ngày trên thẻ ghi "xưởng, Sale, phụ trách và người trong đội được báo".
   - Lịch hẹn: chuỗi ở tab Phát sinh có sự kiện #19 "Lắp đặt" hạn 24/12 và #20 "Hoàn thiện SX" 22/12 — ngày lắp không đổi nên #19 giữ 24/12 (đúng).
2. **Kết cục:** **Đạt một phần** — đổi được, bắt lý do; chưa xác nhận chuông bên Sale / Xưởng.
3. **Chức năng:** Bảng điều phối (bút chì), Đổi lịch, Lịch sử.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Kéo ô sang ô không hợp lệ không báo gì | nhỏ |
6. **Đề xuất:** thả sai chỗ thì hiện "Không đổi được: …".
7. **Trao đổi:** bình luận 1 trên #7 @Tất cả.

## Lượt 2 · Điều phối — L9 Phí vận chuyển, xem SĐT (N1)

1. **Diễn biến:** #7 → Tiếp nhận ✅ (23:33) → Sửa → "Phí vận chuyển – lắp đặt (đ)" = 800000 → Xong → thẻ hiện "Phí VC – LĐ **800.000 đ**", cột **Giá trị** ở Danh sách cũng hiện 800.000 đ. Lịch sử: "Cập nhật giá trị tiền". Bấm "Xem SĐT" → hiện số giả. Lịch sử thẻ **không có dòng xem SĐT** (vai Điều phối cũng không thấy nhật ký).
2. **Kết cục:** **Đạt một phần** — nhập phí được, xem SĐT được; **không thấy nhật ký xem SĐT** ở đâu từ vai này.
3. **Chức năng:** Sửa thông tin, Xem SĐT, Lịch sử, Danh sách.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Cột "Giá trị" ở Danh sách Lắp đặt thực ra là phí VC – LĐ (dễ hiểu là giá trị đơn) | nhỏ |
   | Nhật ký xem SĐT không thấy được từ thẻ | nhỏ (cần PM kiểm ở nhật ký hệ thống) |
6. **Đề xuất:** đổi tên cột thành "Phí VC–LĐ". Giữ như cũ: thêm chú thích khi rê chuột.
7. **Trao đổi:** bình luận 1 trên #7 hỏi Kế toán phí có vào lãi gộp #473 không.

## Lượt 2 · Điều phối — L7 Phát sinh khi lắp N1 (đá nứt → làm lại)

1. **Diễn biến:** #7 → tab Phát sinh → thấy chuỗi deal #473 → SX #45 (Gia công) → LĐ #7 → sự kiện. "Ghi phát sinh" → Loại chỉ có **"Sự cố"** → form hiện mức: Xử lý tại chỗ / Ảnh hưởng ngày hoặc tiền / **Thiếu / sai hàng** (báo điều phối, Sale, xưởng) + ô **"Cần xưởng xử lý"** (báo quản đốc thẻ SX: trầy, lỗi gia công, cần làm lại…) + Ảnh sự cố + Tính phí + "Sự cố gì \*". Chọn Thiếu / sai hàng + tích Cần xưởng xử lý, ghi `[THỬ-V13-L] L7 N1: … đá mặt bếp nứt 1 tấm … làm lại` → Lưu phát sinh → **không lưu**, câu báo "**Chụp ít nhất một ảnh sự cố**" (nằm phía trên form, ngoài vùng đang nhìn). Chrome không chọn được ảnh → Huỷ.
2. **Kết cục:** **Không thử được — cần người dùng** gắn ảnh. Luồng có sẵn (sự cố → báo xưởng làm lại). Ở N3 #8 thấy khối "**Đơn làm lại đang chờ (1)**: #46 Phát sinh … xưởng dự kiến xong 19/12 — Chưa nên nghiệm thu: hàng này đi theo thẻ Lắp đặt này" → liên kết đơn làm lại ↔ thẻ Lắp đặt **có hoạt động** (S6 / X6).
3. **Chức năng:** tab Phát sinh, Ghi phát sinh (Sự cố).
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Ảnh sự cố bắt buộc, không có đường "chưa chụp được, bổ sung sau" | gây phiền |
   | Câu báo thiếu ảnh nằm ngoài vùng nhìn; bấm Lưu tưởng như không có gì | gây phiền |
   | Thẻ N1 đang "Tiếp nhận" (chưa lắp) vẫn ghi được sự cố lắp | nhỏ |
6. **Đề xuất:** cho lưu sự cố không ảnh với dấu "thiếu ảnh", nhắc bổ sung; câu báo đặt cạnh nút Lưu. Giữ như cũ: chỉ dời câu báo.
7. **Trao đổi:** không.

## Lượt 2 · Điều phối — L10 Ghi đè cổng giao hàng (N4)

1. **Diễn biến:** không có thẻ N4. Thử trên N3 #8 (đợt "giao 50%"): Tiếp nhận ✅ (23:39), bấm "Lên lịch giao" → dải đỏ *"Lắp đặt tạm — xưởng chưa bàn giao (thẻ SX #44 … đang ở 'Kiểm tra chất lượng'). Chờ xưởng tới cột 'Bàn giao Lắp đặt' rồi mới chuyển cột"* — thẻ không rời Tiếp nhận. N1 #7 cũng "Lắp đặt tạm · chờ xưởng bàn giao" (SX #45 Gia công). Không có thẻ nào bị cổng **tiền** chặn để thử ghi đè.
2. **Kết cục:** **Không thử được.** (Câu chặn cổng ở N2 có ghi "Người có quyền chốt ghi đè được (nhập lý do)" — có đường, chưa bấm.)
3. **Chức năng:** Tiến trình, cổng bàn giao SX → LĐ.
4. **Hướng dẫn "?":** không mở.
5. **Chỗ chưa giải được**
   | Chỗ | Mức |
   |---|---|
   | Khi Lắp đặt "tạm" chờ xưởng thì chặn cả cột "Lên lịch giao" — điều phối không xếp lịch trước được trên Kanban (chỉ xếp được qua Bảng điều phối) | gây phiền |
6. **Đề xuất:** chặn từ cột Vận chuyển, cho đi "Lên lịch giao" khi xưởng chưa xong.
7. **Trao đổi:** không.

---

## Bảng tổng (cập nhật 23:45 12/12)

| # | Lượt / vai | Ngành | Kết cục | Mức nặng nhất |
|---|---|---|---|---|
| L1 | 1 · Đội lắp | N2 | **Lỗi** (tới được sau khi PM giao tay) | **chặn việc** |
| L2 | 1 · Đội lắp | N2 | Đạt một phần | gây phiền (tên khách đầy đủ ở tiêu đề) |
| L3 | 1 · Đội lắp | N2 | Đạt (lần 1: thiếu cấu hình cổng) | chặn việc về tiền nếu không bật cổng |
| L4 | 1 · Đội lắp | N4 | Không thử được (không có N4) | gây phiền (không có giao từng phần) |
| L5 | 2 · Điều phối | N1 | Đạt một phần (chưa xác nhận chuông Sale / Xưởng) | nhỏ |
| L6 | 1 · Đội lắp | N2 | Không thử được (đội lắp không có quyền chốt) | gây phiền |
| L7 | 2 · Điều phối | N1 | Không thử được (bắt ảnh sự cố — cần người dùng) | gây phiền |
| L8 | 2 · Điều phối | N1, N3 | Đạt một phần (đổi đội không thử được) | gây phiền |
| L9 | 2 · Điều phối | N1 | Đạt một phần (không thấy nhật ký xem SĐT) | nhỏ |
| L10 | 2 · Điều phối | N4 / N3 | Không thử được (không có thẻ bị cổng tiền chặn) | gây phiền |
| L11 | 2 · Điều phối | N2 | Đạt một phần (deal không đồng bộ) | gây phiền |

**Tổng: 11 tình huống — Đạt 1 · Đạt một phần 5 · Lỗi 1 · Không thử được 4. Chặn việc: 2** (L1; cổng giao hàng tắt mặc định ở L3 lần 1).
Thẻ V13 đã chạm: #6 N2 (đã nghiệm thu), #7 N1 (Tiếp nhận, chờ xưởng), #8 N3 (Tiếp nhận, chờ xưởng). N4 không có thẻ.

## 3 chỗ nặng nhất

1. **Thẻ Lắp đặt sinh ra không tới đội lắp** (L1; lặp vòng 10, 12). Sale lập từ deal → thẻ "Chưa giao", 0 thành viên (Sale tạo cũng không phải thành viên); đội lắp không chuông, không thấy, không tìm ra; Sale không mở / đổi phụ trách được; chỉ PM gỡ (~13 phút). Vai Điều phối thì thấy được thẻ chưa giao, nhưng ô chọn người là cả 27 nhân viên. → Lập Lắp đặt phải chọn người lắp (như 573 ở hộp xưởng), người tạo tự là thành viên, @ có sẵn Sale + Xưởng.
2. **Tiền và đồng bộ ở cổng giao hàng** (L3, L11). Cổng giao hàng và "Deal sang" mặc định tắt ở mọi cột → giao + lắp khi khách còn nợ đợt trước giao mà không ai biết; nghiệm thu xong deal đứng yên. Khi PM bật cổng thì chặn đúng, câu báo rõ, qua ngay sau khi Sale ghi thu. → Bật sẵn cổng ở Vận chuyển khi deal có đợt "trước giao", hoặc cảnh báo vàng khi cổng tắt.
3. **Nghiệm thu và sự cố lệch nhau** (L6, L7, L11). Đội lắp tại nhà khách không ghi được nghiệm thu (cần quyền chốt), không có biên bản / chữ ký; điều phối chốt một bấm không cần gì. Ngược lại báo sự cố bắt ảnh, không cho bổ sung sau, câu báo nằm ngoài vùng nhìn. Phí VC không nhập được sau khi thẻ kết thúc. → Đội lắp "gửi nghiệm thu" (ảnh / chữ ký / ghi chú) để điều phối duyệt; sự cố cho lưu "thiếu ảnh"; Phí VC vẫn sửa được sau kết thúc.

**Cần PM xác nhận:** hồ sơ "[THỬ-V13-H] Nhân viên mới" (NV08295) hiện trong danh sách nhân viên công ty Phúc Đạt (ô Người phụ trách, hộp Thêm thành viên) — tạo nhầm HST hay lộ chéo từ HST "Nội thất Mẫu"?
