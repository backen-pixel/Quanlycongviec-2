# Vòng 11: ghi chú PM – điều phối

PM: tài khoản quản trị HST "Nội thất Mẫu", `pm.localhost:5174`, Claude in Chrome "Browser 1". Ngày 10/12/2026, giờ theo máy.
Chỉ bấm giao diện. Không API / SQL / JavaScript trong trang, không sửa code, không commit.

## Bảng mã phiên

Nhận ~14:19 (07:19 UTC) từ phiên gốc `local_c453b724…` ("Kiểm tra đổi loại đổi xưởng").

| Vai | Tên phiên | Mã phiên |
|---|---|---|
| PM | V11 PM (530864) | (phiên này) |
| Sale (S) | v11-sale | local_1c747852-a66e-4977-8d85-6db81d106fbd |
| Quản đốc xưởng (X) | v11-xuong | local_f378c7d1-e179-4bf8-be04-9313a0516d32 |
| Điều phối / đội lắp (L) | v11-lapdat | local_0bd04dc5-193e-4088-b695-f3cb9f30f42e |
| Kế toán (K) | v11-ketoan | local_b3d92a0e-e926-47bb-ba97-14a4884fd171 |
| Phiên gốc (báo cần người dùng / xong vòng) | Kiểm tra đổi loại đổi xưởng | local_c453b724-a870-4fc3-9223-3144d29453ef |

## Nhật ký

- Đọc `HUONG-DAN.md` vòng 11 và vòng 10, đầu `vong-10/ghi-chu-pm.md`.
- ~14:19 **Máy chủ dev tắt** (5174, 4001 không nghe). Kế toán và Đội lắp cũng báo. PM nhắn phiên gốc, rồi tự bật bằng `preview_start` (backend 4001, frontend 5174 theo `.claude/launch.json`) ~14:20. **Máy chủ chạy dưới phiên PM**: phiên PM tắt thì máy chủ tắt theo. Đánh thức 4 vai ~14:21.
  - SendMessage bằng tên ngắn (`v11-sale`…) **không tới**; phải gửi bằng tên đầy đủ + mã `[0ff3cb]`.
- `pm.localhost:5174/crm` → tự đẩy về `/dashboard` (đường cũ). CRM thật ở `/modules/crm`.

## P0 (thêm, theo lời nhờ của Kế toán): cấp quyền tạm cho Thử Kế Toán (~14:22)

**Giả định của vòng thử, như P0 vòng 10. Thu hồi cuối vòng.** Lúc mở: "Không có — đúng theo vai trò" (vòng 10 đã thu hồi).
Đường đi như vòng 10: ô tìm trên cùng → Enter → Danh sách NV → hồ sơ NV08293 → Quyền truy cập → Thêm / bớt quyền.

| Nhóm | Quyền | Cấp tạm |
|---|---|---|
| Thu mua – Kho | 6 quyền | "Bật cả nhóm" |
| CRM — Kinh doanh | Xem | Toàn công ty (vai: Mình tham gia + nhóm mình) |
| CRM — Kinh doanh | Xem giá trị tiền | Toàn công ty (vai: Mình phụ trách) |

Sau lưu: 8 nhãn "+ Xem, + Xem giá trị tiền, + Kiểm kê…, + Nhập / xuất kho, + Xem kho, + Duyệt đơn mua, + Lập đơn mua, + Xem thu mua". Đã báo Kế toán.

## P1: thẻ tạo nhầm hẳn — xoá rồi khôi phục (14:24–14:31, lượt 1)

**Diễn biến**
1. 14:24 CRM → "Tạo thẻ" → **#420** `[THỬ-V11-P] P1 thẻ tạo nhầm — xoá rồi khôi phục`, SĐT 0900000119. Hệ thống tự gắn " — 0900000119" vào tiêu đề.
2. Thẻ → nút "Thao tác" (vòng tròn) → **"Xoá thẻ"**. Hộp xoá: bắt **lý do** (bắt buộc), ô "Chặn SĐT" (tuỳ chọn). Câu giải thích: "Thẻ bị ẩn khỏi Kanban, danh sách, tìm kiếm và báo cáo; dữ liệu vẫn giữ. **Quản trị hệ sinh thái mở lại bằng link và khôi phục được.**" Xoá lúc 14:25.
3. Tìm thùng rác:
   - Danh sách → Bộ lọc → Trạng thái: Đang mở, Của tôi, Quá hạn, Đến hạn hôm nay, Chưa có hạn, Chưa giao, Đã kết thúc. **Không có "Đã xoá".**
   - Ô tìm trên cùng `#420`: "Không thấy lead / deal nào khớp". Thẻ xoá **không tìm lại được**.
   - Cài đặt CRM (10 tab: Pipeline, Nguồn lead, Hạn xử lý, Người mặc định, Lý do thua, Trường, Nhãn, KPI, Số chặn, Phát sinh): **không có mục thẻ đã xoá**.
   - Tab "Hoạt động" của CRM: máy chủ quá tải, không tải được (chưa kiểm có ghi việc xoá không).
4. Mở lại bằng link đã chép trước (`/modules/crm?record=<mã>`): dải đỏ "Đã xoá 14:25 · Nguyễn Quản Trị · Lý do …" + nút **"Khôi phục thẻ"**. Bấm 14:30 → thẻ về nguyên: chặng Mới, 12 việc, thông tin cũ.
5. Tab Lịch sử: 3 dòng — Tạo bản ghi · 14:25 "Sửa thông tin khác — Lý do: Xoá thẻ: …" · 14:30 "Sửa thông tin khác — Lý do: Khôi phục thẻ đã xoá".

**Mức kết cục: Chỉ quản trị** — và quản trị cũng chỉ khôi phục được **nếu còn giữ link** của thẻ. Không link thì **Bế tắc** trên giao diện.
- Dấu vết: có (lý do bắt buộc, ai, giờ trong Lịch sử). Nhãn "Sửa thông tin khác" thay vì "Xoá thẻ" / "Khôi phục thẻ" (nhỏ).
- Ai được báo: không có tin chuông cho người phụ trách / người tham gia khi thẻ bị xoá hay được khôi phục (thẻ của PM nên chưa kiểm phía người khác; ghi theo những gì thấy).
- Dữ liệu đi kèm: việc, thông tin giữ nguyên sau khôi phục.
- Ai xoá được: quản trị có nút. Sale có nút không: đã nhờ Sale ghi ở S1.
- **Chỗ chưa giải: không có thùng rác.** Người xoá nhầm (hoặc người khác xoá) mà không chép link thì không ai tìm lại được trên giao diện. Mức **chặn việc** (mất thẻ thật). Đề xuất: thêm lọc "Đã xoá" (chỉ quản trị thấy) ở Danh sách CRM, hoặc trang "Thẻ đã xoá" trong Cài đặt CRM, có nút Khôi phục; giữ như cũ là hộp xoá hiện sẵn link để chép.

**Máy chủ dev quá tải** (~14:26–14:30): log API có `canceling statement due to statement timeout` (57014), `POST /api/ban-ghi 503`, nhiều GET 8–17 giây. Hệ quả thấy trên giao diện:
- Dải "Máy chủ đang bận, chưa tải xong" ở Danh sách, Hoạt động (gây phiền, do 5 phiên cùng chạy).
- Mở link thẻ lúc quá tải: báo **sai** "Công ty đang chọn chưa dùng mục CRM. Nhờ quản trị bật…" (nhỏ, nhưng dễ làm người dùng hiểu lầm là mất quyền). Đề xuất: lỗi tải danh mục thì báo "máy chủ bận", không báo "chưa dùng mục".

## Tạm bỏ bắt buộc ảnh ở cổng chốt (14:43, theo lời nhờ của Sale)

- Sale báo: chốt deal kẹt ở việc "Hình ảnh thực tế" (Phiếu khảo sát, "Ảnh hiện trạng" bắt buộc, Chrome không chọn được tệp; tệp gắn vào việc không được tính). Cần cho 4 deal: #421 (Sale), deal Đội lắp, 2 deal Kế toán.
- Gốc chặn này **đã ghi ở vòng 10** (chặn việc, không có nút "bỏ chặn có lý do" cho quản trị). Không chấm lại trong vòng 11; chỉ gỡ để các vai đi tới chỗ cần thử.
- **14:43:30 đổi cài đặt chung**: Cài đặt CRM → Pipeline & nhiệm vụ → Bộ nhiệm vụ → Phúc Đạt → Bộ Deal & Khách hàng → "Phúc Đạt — Deal" → "Hình ảnh thực tế" → Sửa → trường 6 "Ảnh hiện trạng" bỏ "Bắt buộc" → Lưu mẫu ("Đã lưu mẫu việc.").
- Báo Sale cách gỡ như vòng 10: xoá việc cũ có lý do → đi lại vào "Đã Khảo sát" để sinh việc mới → điền lại phiếu → xong việc. Chờ Sale báo đủ 4 deal qua cổng thì **bật lại "Bắt buộc"**.

## 14:44 Phiên gốc báo: migration 567 đã áp lên CSDL dev

- 567: xưởng tự đổi xưởng / loại sau khi tiếp nhận; "Chuyển công ty" của quản trị **bị chặn** với thẻ Sản xuất nối deal.
- Phiên gốc đã báo Sale và Xưởng thử lại S6, X2, X3 sau 567.
- PM: ở P2 ghi "Chuyển công ty bị chặn" là hành vi mới của 567, chỉ vai về nút "Đổi xưởng / loại" trên thẻ Sản xuất. Báo cáo tổng hợp tách "trước 567" / "sau 567".

## 15:12 Giao phụ trách thẻ Lắp đặt #3 (theo lời nhờ của Đội lắp)

- Đội lắp báo: thẻ Lắp đặt **#3** `[THỬ-V11-L] Bếp thử đội lắp — anh Thử L` (xưởng đã bàn giao, lệnh lắp #37 chưa tiếp nhận) không hiện ở Kanban / Danh sách của Thử Lắp Đặt, chuông không có tin. **Lặp lỗi vòng 10**: thẻ Lắp đặt sinh ra **chưa có phụ trách** ("Chưa giao"), Thành viên (0).
- PM (quản trị): Lắp đặt – Vận chuyển → Danh sách → #3 → Thông tin "Sửa" → Người phụ trách = Thử Lắp Đặt → lưu. Tab Thành viên → Thêm thành viên → Thử Sale, Thử Sản Xuất (Tham gia) → Thành viên (3). Lịch sử 2 → 4.
  - Lúc máy chủ chậm, chọn người phụ trách lần đầu bị trang tải lại xoá mất (gây phiền); lần sau mới giữ.
- Mức cho vai L: **Chỉ quản trị** (đội lắp không thấy thẻ để tự nhận). Đã báo Đội lắp.

## 15:19–15:21 Làm thay L1 cho Đội lắp: đổi phụ trách #3 rồi đổi lại

- Đội lắp báo: Thử Lắp Đặt **không tự đổi phụ trách** #3 sang người khác (Đổi phụ trách → Thử Kế Toán / Thử Sản Xuất, hay kéo "Chưa giao đội" ở Bảng điều phối đều báo "Vị trí mới nằm ngoài phạm vi của bạn"). Nhờ PM làm thay vai điều phối.
- PM (quản trị): thẻ #3 → Thao tác → **Đổi phụ trách** (hộp "Chuyển người phụ trách": người + khu vực, **không hỏi lý do**) → Thử Kế Toán → Chuyển **15:19**. Chờ ~1 phút. Đổi lại → Thử Lắp Đặt **15:20**.
- **Phát hiện mới:** đổi phụ trách **xoá hết thành viên cũ** (Thử Sale, Thử Sản Xuất Tham gia) — Thành viên 3 → 1, chỉ còn người mới. Lịch sử chỉ ghi "Phụ trách: Thử Lắp Đặt → Thử Kế Toán", **không ghi việc gỡ thành viên**. Đổi lại cũng không trả họ về. PM thêm lại 2 người 15:21 (Lịch sử 8).
  - Hệ quả: giao nhầm rồi sửa lại thì Sale và xưởng **mất theo dõi thẻ** (không còn nhận tin) mà không ai biết. Mức **gây phiền → chặn việc nếu không ai để ý**. Đề xuất: đổi phụ trách giữ nguyên người Tham gia / Giám sát (người phụ trách cũ chuyển thành Tham gia), Lịch sử ghi rõ ai bị gỡ.
- Lệnh lắp đặt vẫn ghi "Đã tiếp nhận · Thử Lắp Đặt · 15:14" khi phụ trách đã sang Thử Kế Toán (không đổi theo).
- Đã báo Đội lắp giờ hai lần đổi để xem chuông.

## P2: quản trị chuyển thẻ Sản xuất đã tiếp nhận sang xưởng khác (15:23–15:26, lượt 1, **sau 567**)

Bối cảnh: Sale báo S6 xong (deal #421, Sale không đổi được xưởng sau khi xưởng tiếp nhận SX **#38** lúc 15:06). Bình luận của xưởng trên #38 (15:09): chờ Sale xong rồi thử X3, X2 trên thẻ này. Đúng lúc 567 vừa áp.

**Diễn biến**
1. Sản xuất → ô tìm "THỬ-V11" (gợi ý ra 4 thẻ: #38, #37, #35, #36) → #38. Thẻ hiện "TX đang xem" (xưởng cùng mở).
2. Thao tác (vòng tròn): Đơn phát sinh · Đổi phụ trách · Lịch hẹn · Đặt xưởng khác · **Chuyển công ty** · Huỷ lệnh · Xoá thẻ. Trong menu **không có** "Đổi xưởng / loại"; nút đó nằm ở khối **"Lệnh sản xuất"** cột trái (dưới "Đã tiếp nhận · Thử Sản Xuất 15:06").
3. Chuyển công ty → hộp "Chuyển thẻ sang công ty khác": Công ty nhận (Hucabi, Metalla…), Khu vực, Người phụ trách (mặc định "Chưa giao (báo quản lý)"), Lý do *. Chọn Metalla, lý do `[THỬ-V11-P] P2…` → bấm Chuyển công ty.
4. ~10 giây sau hộp hiện dải đỏ: **"Thẻ Sản xuất của deal — đổi xưởng bằng nút "Đổi xưởng / loại" trên thẻ để vật tư, việc và người nhận đi theo"**. Không chuyển. PM bấm Huỷ. Không bấm "Đổi xưởng / loại" (để Xưởng thử X2 / X3).

**Mức kết cục (sau 567): quản trị bị chặn đúng chỗ, chỉ đường về "Đổi xưởng / loại"** → mức thật của tình huống phụ thuộc X2 (xưởng tự đổi được thì **Tự sửa** phía xưởng).
- Trước 567 (theo phiên gốc kiểm PGlite): quản trị chuyển được nhưng yêu cầu vật tư ở lại xưởng cũ, thẻ vẫn ghi đã tiếp nhận, Sale không được báo → dữ liệu đi lệch.
- Dấu vết / báo: không sinh gì (bị chặn trước khi ghi).
- Chỗ còn lại (nhỏ): chặn chỉ hiện **sau khi** điền form và bấm, không báo ngay khi mở hộp; menu Thao tác vẫn hiện "Chuyển công ty" cho thẻ SX nối deal. Đề xuất: ẩn / làm mờ "Chuyển công ty" với thẻ SX nối deal, kèm câu chỉ sang "Đổi xưởng / loại"; hoặc giữ như cũ nhưng hiện dải đỏ ngay khi mở hộp.
- Đã báo Xưởng dùng nút "Đổi xưởng / loại".

## 15:33–15:37 P2 (tiếp): kiểm thẻ SX sau khi Xưởng tự đổi sang Metalla (X2, sau 567)

Xưởng báo đã đổi SX #38 sang Metalla bằng "Đổi xưởng / loại" lúc 15:31, xưởng cũ hết quyền xem; nhờ PM kiểm phía Metalla.
Mở bằng link cũ (cùng mã bản ghi): thẻ thành **#2** ở Metalla.

| Kiểm | Kết quả |
|---|---|
| Tiếp nhận | **Đặt lại**: "Chưa tiếp nhận #421" + nút Tiếp nhận (xưởng mới phải nhận lại — hợp lý) |
| Phụ trách / thành viên | "Chưa giao", Thành viên 0 (Thử Sản Xuất bị gỡ) |
| Việc "Đo đạc lại tại xưởng" (đã xong) | **Giữ** Xong 10/12 · Thử Sản Xuất (1/1, 100%) |
| Vật tư "Đá bếp thử" (Chờ mua) | **Đi theo**: Thu mua Metalla có dòng "#2 [THỬ-V11-S]"; Thu mua Phúc Đạt hết dòng này |
| Thẻ Lắp đặt #4 | **Ở lại Phúc Đạt** ("Lắp đặt: #4 … Công ty Nhôm Kính Phúc Đạt · Tiếp nhận"). Đúng hay sai tuỳ luật: đội lắp của công ty bán, hay của xưởng? Ghi để hỏi. |
| Lịch sử | 15:31 "Phụ trách: Thử Sản Xuất → chưa giao · Lý do: Đổi bàn giao Sản xuất: [THỬ-V11-X] X2…"; 15:29 X3 đổi loại có lý do |
| Đơn bán / Sale | Vẫn "Đơn bán #421 · Phúc Đạt · Sale phụ trách: Thử Sale" |

Lặt vặt (nhỏ): thẻ ở Metalla vẫn hiện "TX đang xem" (Thử Sản Xuất đã mất quyền xem) — dấu "đang xem" cũ.
Kết luận P2 sau 567: **Tự sửa** phía xưởng, dữ liệu đi theo đúng (vật tư, việc, lý do). Chỗ cần chốt: Lắp đặt ở lại công ty bán; xưởng mới không có ai phụ trách → ai ở Metalla được báo? (chưa kiểm được, không có tài khoản thử ở Metalla).

**Lượt 2 giao (15:37):** S9 cho Sale — coi X2 là xưởng đổi nhầm, Sale thử đổi ngược về Phúc Đạt bằng "Đổi xưởng / loại"; ghi tiếp nhận, vật tư, Lắp đặt #4, ai được báo.
- 15:36 Xưởng báo xong lượt 1 X1–X6 (7 tình huống Tự sửa; X2 trước 567 Chỉ quản trị; 0 bế tắc, 0 chặn việc, 8 gây phiền, 8 nhỏ).

## 15:45 Cấp quyền tạm cho Thử Lắp Đặt (theo lời nhờ của Đội lắp, L3)

- Đội lắp: thẻ #3 tới cột Lắp đặt, bấm "Nghiệm thu – bàn giao" bị chặn "Cần quyền 'Chốt / thắng'…" (quyền tạm vòng 10 đã thu).
- **Giả định của vòng thử. Thu hồi cuối vòng.** Hồ sơ NV08294 → Quyền truy cập → Thêm / bớt quyền → Lắp đặt – Vận chuyển → **Chốt / thắng · Mình phụ trách** (vai: không có) → Lưu.
- Ngay sau Lưu, khối "Quyền riêng của người này" vẫn ghi "Không có — đúng theo vai trò"; tải lại trang mới hiện "+ Chốt / thắng · Chỉ bản thân" (gây phiền: dễ tưởng lưu hỏng, bấm lại).
- Nhãn trong hộp là "Mình phụ trách", ngoài hồ sơ là "Chỉ bản thân" (nhỏ, hai chữ cho một nghĩa).
- 15:45 Kế toán báo xong lượt 1 K1–K4: Tự sửa 1 (K3), Nhờ vai khác 1 (K1 qua Sale), Chỉ quản trị 0, **Bế tắc 2** (K2 không đảo phiếu nhận, K4 không mở lại đơn); 2 chặn việc.

## 15:49 Bật lại bắt buộc ảnh; S2 (lead nhầm công ty) phía quản trị

- Sale báo xong lượt 1 + S9: Tự sửa 6 · Nhờ vai khác 2 · Chỉ quản trị 2 · Bế tắc 1 (S7b đơn vị lắp). 3/4 deal qua cổng chốt (#421, #422, #424); #425 kẹt việc "Báo giá" đòi tệp Excel (không liên quan ảnh).
- **15:49 bật lại "Bắt buộc"** ở "Ảnh hiện trạng" (mẫu "Hình ảnh thực tế", bộ "Phúc Đạt — Deal") → "Đã lưu mẫu việc." Cài đặt chung tạm đổi **14:43 → 15:49**.
- **S2 phía quản trị:** #418 → Thao tác → Chuyển công ty. Với quản trị, "Công ty nhận" chỉ có **Công ty TNHH Bếp Vạn Phú Thành** (không có Hucabi / Metalla vì chưa dùng CRM). Khu vực "Theo người phụ trách"; Người phụ trách chỉ có **"Chưa giao (báo quản lý công ty nhận)"**. Lý do bắt buộc. Chú thích: khách — công ty nhận có khách cùng SĐT thì gắn, chưa có thì chép tên / SĐT / email / địa chỉ (không chép ghi chú), khách cũ ở lại công ty cũ; thẻ đã có báo giá / đơn / hoá đơn **không chuyển được**.
  - PM **không bấm Chuyển**: bấm thì hệ thống báo quản lý Vạn Phú Thành (có thể là người thật trên CSDL dev), trái luật vòng thử. Kết luận theo hộp: **Chỉ quản trị**, khách được chép sang (không di chuyển), thẻ có chứng từ thì **Bế tắc** (không chuyển được, phải huỷ làm lại).
  - Chỗ chưa giải (gây phiền): quản trị không chọn được người phụ trách ở công ty nhận ngay trong hộp; Sale bị báo "Không có công ty nào nhận được thẻ này" mà không nói "nhờ quản trị".

## 15:52–15:54 S9 kẹt vòng: quản trị đưa SX từ Metalla về Phúc Đạt (sau 567)

Sale báo: SX của #421 nay là #2 ở Metalla "Chờ tiếp nhận". Sale bấm "Đổi xưởng / loại" → chặn "Thẻ Sản xuất đã có việc xong — nhờ phụ trách / quản lý xưởng đổi trên thẻ Sản xuất". Xưởng Phúc Đạt mở thẻ → "Không có quyền xem" từ 15:31. Metalla **không có ai phụ trách** → **vòng kẹt**: không vai thường nào gỡ được.

PM (quản trị):
1. Thẻ #2 → khối Lệnh sản xuất → "Đổi xưởng / loại" → khung vàng **"Xưởng chưa tiếp nhận — đổi được"** (Xưởng: Giữ Metalla / Hucabi / Phúc Đạt · Phân loại · Lý do *) → Phúc Đạt + lý do → Đổi → **cũng bị chặn** y như Sale. Quản trị HST không được miễn.
2. Thôi → bấm **"Tiếp nhận"** (15:53, không hỏi gì) → "Đã tiếp nhận · Nguyễn Quản Trị".
3. "Đổi xưởng / loại" lại → khung đổi thành **"Đổi xưởng: xưởng mới phải tiếp nhận lại; việc đã xong giữ lại"** (dải đỏ cũ còn sót trên khung) → Đổi → **"Đã đổi — xưởng và Sale được báo."** 15:54. Thẻ về **#38** Phúc Đạt.
4. Sau đổi: Phụ trách "Chưa giao", chờ tiếp nhận, việc "Đo đạc lại" vẫn Xong, "Đá bếp thử" Chờ mua (đi về theo), Lắp đặt #4 Phúc Đạt (khớp lại).

**Mức: Chỉ quản trị — và phải "lách"**: tiếp nhận hộ thay xưởng mới rồi mới đổi được. Người không biết mẹo này thì **Bế tắc**.
- Gốc: luật 567 "SX đã có việc xong thì chỉ phụ trách / quản lý xưởng đổi" + xưởng mới chưa ai nhận + xưởng cũ mất quyền → không ai là "phụ trách / quản lý xưởng" có thể thấy thẻ.
- Dấu vết: Lịch sử 12 → 13 (tiếp nhận + đổi có lý do). Tin: "xưởng và Sale được báo" (Sale kiểm chuông).
- Phụ: khung "Xưởng chưa tiếp nhận — **đổi được**" nói được rồi bấm mới chặn (Sale cũng ghi, gây phiền); dải đỏ không tự xoá khi khung đổi chế độ (nhỏ).
- Đề xuất: quản trị HST (hoặc quản lý xưởng của công ty bán) được đổi thẳng khi xưởng mới chưa tiếp nhận; hoặc xưởng cũ giữ quyền "rút lại" trong lúc xưởng mới chưa nhận. Ẩn nút với người bị chặn, nói ngay ai làm được.

## 15:58 Đội lắp xong; thu hồi quyền tạm

- Đội lắp báo xong lượt 1: Tự sửa 3 (L2, L3, L4 một phần), Chỉ quản trị 1 (L1), Nhờ vai khác 0, Bế tắc 0; chặn việc 3 (đổi phụ trách xoá thành viên; đội lắp không có đường nhắn xưởng; thẻ Lắp đặt sinh ra chưa có phụ trách).
- **Thu hồi** Thử Lắp Đặt: tắt "Lắp đặt · Chốt / thắng" → Lưu → tải lại: "Không có — đúng theo vai trò".
- **Thu hồi** Thử Kế Toán: Thu mua – Kho "Tắt cả nhóm"; CRM Xem → "Mình tham gia + nhóm mình", Xem giá trị tiền → "Mình phụ trách" (đúng vai) → Lưu → tải lại: "Không có — đúng theo vai trò".
- Cài đặt chung đã trả lại: mẫu "Hình ảnh thực tế" bật lại bắt buộc ảnh.
- Còn để lại trên dev: thẻ thử [THỬ-V11-*]; SX #38 đã về Phúc Đạt nhưng "Chưa giao" (chờ xưởng nhận lại). Máy chủ dev vẫn chạy dưới phiên PM.

## 16:00 Xong vòng

- Viết `bao-cao-tong-hop.md`: 26 tình huống — Tự sửa 17 · Nhờ vai khác 2 · Chỉ quản trị 4 · Bế tắc 3. Dừng ở lượt 2 (S9).
- Đóng tab Chrome của PM. Máy chủ dev (4001, 5174) **vẫn chạy dưới phiên PM**.
