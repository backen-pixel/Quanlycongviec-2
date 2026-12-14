# Vòng 11: báo cáo tổng hợp — làm nhầm thì sửa lại được không

Ngày 10/12/2026, 14:19–16:00. PM gom từ 5 biên bản: [ghi-chu-pm.md](ghi-chu-pm.md), [sale.md](sale.md), [xuong.md](xuong.md), [doi-lap.md](doi-lap.md), [ke-toan.md](ke-toan.md).
Mọi vai chỉ bấm giao diện trên CSDL dev (Claude in Chrome), không SQL / API / sửa code. Thẻ thử `[THỬ-V11-*]`: deal #418, #421, #422, #424, #425; SX #35–#38; Lắp đặt #3, #4; đơn mua DM-00004–06.

**Môi trường.** Máy chủ dev tắt lúc bắt đầu; PM bật lại 14:20 (chạy dưới phiên PM). CSDL dev quá tải suốt vòng (log có `statement timeout`, 503; mở trang 10–30 giây; nhiều lần "Máy chủ đang bận"). Vài chỗ "lưu không ăn" có thể do tải, đã ghi riêng.
**Migration 567** áp lên dev giữa vòng (phiên gốc báo lúc 14:44). Phần đổi xưởng / loại tách **trước 567 / sau 567** ở mục riêng.

## Trả lời câu hỏi chính

**Phần lớn nhầm lẫn tự sửa được, nhưng 3 chỗ không ai sửa được và 4 chỗ chỉ quản trị gỡ được.**
26 tình huống: **Tự sửa 17 · Nhờ vai khác 2 · Chỉ quản trị 4 · Bế tắc 3** (đếm sau 567; P2 gộp vào X2, S1b gộp vào P1).

- **Xưởng** tự sửa được cả 7 tình huống sau 567. Chỗ yếu: không có "Trả lại Sale", đổi xưởng xong thì xưởng cũ mất thẻ, không đổi ngược được.
- **Sale** tự sửa 6/11. Kẹt ở: lập nhầm đơn vị lắp (bế tắc), thẻ nhầm công ty, xưởng đổi nhầm sang công ty khác.
- **Đội lắp** tự sửa 3/4, nhưng cần quản trị để được giao thẻ và để giao lại. Sự cố ghi nhầm chỉ đóng được, không sửa, không xoá.
- **Kế toán** yếu nhất: 2 bế tắc ở kho / mua hàng (phiếu nhận nhầm, đóng đơn nhầm). Ghi thu nhầm vẫn phải nhờ Sale (lặp vòng 9–10).
- **Dấu vết** khá tốt ở chỗ có hộp lý do (xoá thẻ, đảo thu, huỷ đơn, lùi cột, đổi xưởng). Yếu ở: huỷ / sửa hoá đơn, đổi phụ trách, bỏ tick việc, sửa trường Phân loại — **không lý do, không vào Lịch sử**.
- **Báo người liên quan** chưa đều: màn hình hứa "Sale được báo" nhưng Sale không nhận tin đổi lịch lấy hàng (L2), đổi xưởng ở S5. Đổi phụ trách **xoá luôn thành viên** nên Sale / xưởng mất tin mà không ai biết.

## Kết cục mọi tình huống (Bế tắc và Chặn việc lên đầu)

Mức: **BT** = Bế tắc · **QT** = Chỉ quản trị · **Nhờ** = Nhờ vai khác · **Tự** = Tự sửa. Cột "Chỗ nặng nhất": **chặn** = chặn việc · phiền = gây phiền · nhỏ.

| # | Tình huống | Mức | Chỗ nặng nhất | Đề xuất ngắn |
|---|---|---|---|---|
| K2 | Phiếu nhận hàng nhầm số lượng | **BT** (phiếu, đơn mua) · tồn kho Tự bằng Kiểm kê | **chặn**: không đảo phiếu nhận; nhận bù bị chặn "quá số đặt"; sổ mua 19,5 tr / thực nhận 15 tr → có thể trả thừa NCC 4,5 tr | Nút "Đảo phiếu nhận" (lý do, dòng âm vào Sổ kho có gắn đơn, tính lại giá BQ), như "Đảo khoản thu" |
| S7b | Lập nhầm đơn vị lắp / lập Lắp đặt quá sớm | **BT** | **chặn**: Lắp đặt #4 sinh ngay, ô Đội lắp biến mất, không đổi / huỷ; Đội lắp không thấy #4 (chưa phụ trách) | Khối Lắp đặt có "Đổi đơn vị lắp" như "Đổi xưởng / loại"; hỏi "Lập thẻ Lắp đặt ngay?" |
| K4 | Đóng nhầm đơn mua còn thiếu | **BT** (mở lại đơn) · Tự bằng đơn mới | phiền: không "Mở lại đơn"; đơn đặt thẳng thì phần thiếu biến mất khỏi mọi danh sách | "Mở lại đơn" khi phần thiếu chưa lập đơn khác; đơn đặt thẳng cũng sinh dòng "Phần còn thiếu" |
| S9 | Xưởng đổi nhầm sang công ty khác, đưa về (sau 567) | **QT, phải lách** | **chặn**: kẹt vòng — xưởng cũ mất quyền, xưởng mới chưa ai nhận, Sale và quản trị đều bị chặn "đã có việc xong". PM phải bấm "Tiếp nhận" ở Metalla (ghi sai sự thật) rồi mới đổi về | Xưởng cũ "Hoàn tác" tới khi xưởng mới nhận; hoặc Sale / quản trị đổi được khi thẻ "Chờ tiếp nhận" |
| P1 / S1b | Thẻ tạo nhầm: xoá rồi khôi phục | **QT** (có link) · **BT** nếu mất link | **chặn**: không có thùng rác; tìm `#420` "Không thấy"; Sale mở link cũ "Không có quyền xem" | Lọc "Đã xoá" ở Danh sách CRM (chỉ quản trị), có nút Khôi phục; giữ như cũ thì hộp xoá hiện sẵn link để chép |
| S2 | Lead nhầm công ty | **QT** · **BT** nếu deal đã có báo giá / đơn / hoá đơn | phiền: Sale chỉ thấy "Không có công ty nào nhận được"; quản trị chỉ chọn công ty có dùng CRM, phụ trách mặc định "Chưa giao (báo quản lý)"; khách được chép (sinh khách trùng) | Câu báo của Sale chỉ "nhờ quản trị"; quản trị chọn được người nhận ở công ty đích |
| L1 | Giao nhầm đội lắp | **QT** | **chặn**: đổi phụ trách **xoá hết thành viên** (Sale, xưởng), Lịch sử không ghi, đổi lại không trả về | Đổi phụ trách giữ thành viên cũ (người cũ thành Tham gia); ghi Lịch sử khi thêm / bỏ thành viên |
| K1 | Phiếu thu nhầm số / deal / đợt | **Nhờ** (Sale, 2 bước / lần) | **chặn** (lặp 9–10): Kế toán không có nút ghi thu / đảo. Vượt đợt không cảnh báo; không "chuyển đợt / chuyển hoá đơn" | Mở ghi thu + đảo cho Kế toán (trình anh Hùng); cảnh báo vượt đợt; dòng thu ghi người + giờ |
| S6 | Nhầm xưởng, xưởng đã tiếp nhận | **Nhờ** (Xưởng, 1 bước) | phiền: không @ được Thử Sản Xuất trên deal; bình luận SX không hiện trên deal | @ cho chọn người xưởng / đội lắp gắn với deal |
| L4 | Ghi sự cố nhầm thẻ | **Tự** (một phần: chỉ đóng) | phiền: không sửa, không xoá, không chuyển thẻ; sự cố nhầm vẫn đếm | Trong hộp Đóng sự cố thêm "Ghi nhầm — huỷ" (không đếm, báo người đã nhận) |
| X2 | Đã tiếp nhận, nhầm xưởng | **Tự** (sau 567) · **QT** (trước 567) | phiền: xưởng cũ mất hẳn thẻ, không kiểm được dữ liệu đi theo; Lắp đặt ở lại công ty cũ | Kanban xưởng cũ giữ dòng mờ "Đã chuyển sang … · lý do"; đổi xưởng hỏi Lắp đặt đi theo hay giữ |
| X3 | Đã tiếp nhận, nhầm phân loại | **Tự** (sau 567) | phiền: sửa thẳng trường Phân loại không lý do, không báo Sale — lách 567 | Khoá trường Phân loại trên thẻ SX nối deal; Lịch sử ghi "Cửa → Tủ bếp" |
| X1 | Tiếp nhận nhầm thẻ | **Tự** (gián tiếp) | phiền: không có "Bỏ tiếp nhận / Trả lại Sale" | "Trả lại Sale" khi thẻ ở cột đầu, chưa có việc xong |
| X4 | Yêu cầu vật tư nhầm / trùng | **Tự** (huỷ + tạo lại) | phiền: không sửa số tại chỗ; không cảnh báo trùng; lý do huỷ không xem lại được | Cho sửa khi còn "Chờ mua"; hỏi lại khi trùng tên |
| X5a | Đánh xong việc nhầm | **Tự** | nhỏ: bỏ tick không lý do, không vào Lịch sử | Ghi tick / bỏ tick vào Lịch sử |
| X5b | Chuyển nhầm cột | **Tự** | phiền (lặp 10): nhảy cóc không cảnh báo | Hỏi lại khi bỏ qua bước / còn việc mở |
| X6 | Tạo đơn làm lại nhầm | **Tự** (Huỷ lệnh, có "Mở lại") | phiền: lần đầu "máy chủ bận" mà hộp đã đóng | Lưu lỗi thì giữ hộp, nói "chưa huỷ" |
| L2 | Đặt nhầm ngày / giờ lấy hàng | **Tự** | phiền (gần chặn): **Sale không nhận tin** đổi lịch dù màn hình hứa báo | Sửa đường báo Sale; Lịch sử ghi ngày cũ → mới |
| L3 | Bấm nghiệm thu nhầm | **Tự** (cần Chốt / thắng) | phiền: nghiệm thu một cú bấm, kể cả trước ngày lắp; "Mở lại" giấu ở thanh tiến trình. Tiền chưa kiểm được (deal chưa có hoá đơn) | Hỏi lại khi nghiệm thu trước ngày lắp; thêm "Mở lại" vào Thao tác |
| S1 | Lead trùng SĐT | **Tự** (xoá thẻ trùng; gộp khách) | phiền: không có gộp thẻ; thẻ mới không tự gắn khách trùng SĐT | "Gộp vào thẻ #…"; cảnh báo vàng có nút "Gắn khách này" |
| S3 | Giao nhầm phụ trách deal | **Tự** (Sale không giao ra ngoài phạm vi được) | phiền: lỗi phạm vi hiện **sau** lớp mờ của hộp | Báo lỗi trong hộp; chỉ liệt kê người trong phạm vi |
| S4 | Báo giá nhầm, đã gửi khách | **Tự** (v2 cùng số, v1 "Từ chối") | phiền: v1 sai vẫn "→ Lập đơn" tới khi Sale tự đánh Từ chối; không cảnh báo giá lệch danh mục | Tạo v2 thì v1 tự "Đã thay thế"; cảnh báo lệch > 50% |
| S5 | Nhầm xưởng / loại, chưa tiếp nhận | **Tự** | phiền: Lịch sử deal không ghi lần đổi; chuông Sale không có tin | Ghi "Đổi xưởng A → B, lý do" vào Lịch sử deal |
| S7a | Nhầm ngày lắp | **Tự** | nhỏ: gõ nhầm rồi sửa vẫn tính "dời ngày (nội bộ)" | Lựa chọn "Nhập nhầm, không tính trễ" |
| S8 | Hoá đơn nhầm số tiền | **Tự** (sửa, hoặc huỷ + lập lại) | phiền (tiền): sửa vượt đơn không cảnh báo; huỷ dùng `confirm` trình duyệt, không lý do, không nhật ký, Kế toán không được báo; ghi chú nội bộ báo giá in ra hoá đơn | Hộp huỷ có lý do, ghi Lịch sử, báo Kế toán; tách ghi chú nội bộ / in |
| K3 | Đơn mua nhầm NCC / giá | **Tự** (huỷ có lý do + lập lại) | phiền: sau "Gửi NCC" khoá hết; "Gửi NCC" không hỏi lại 150 tr | Hỏi lại khi gửi kèm tổng; "Lập lại từ đơn này" |

P2 (quản trị chuyển thẻ SX đã tiếp nhận sang xưởng khác) không đếm riêng: sau 567 quản trị **bị chặn đúng chỗ** và được chỉ về nút "Đổi xưởng / loại" của xưởng (X2).

## Chặn việc ngoài bảng (sinh ra khi dựng thẻ, phối hợp)

| Chỗ | Ai gặp | Ghi chú |
|---|---|---|
| Thẻ Lắp đặt sinh từ bàn giao **chưa có phụ trách** → đội lắp không thấy, chuông không báo | L (lặp vòng 10) | PM phải giao tay #3; #4 vẫn không ai thấy |
| Đội lắp **không có đường nào nhắn xưởng**: @Thử Sản Xuất trên thẻ Lắp đặt không tới chuông dù là thành viên; không mở được thẻ SX | L, X | Phối hợp lắp ↔ xưởng chỉ đi được qua tin nhắn ngoài hệ thống |
| Cổng chốt đòi **tệp** (ảnh hiện trạng; "Báo giá" đòi Excel) | S | Lặp vòng 10. PM tạm bỏ "Bắt buộc" ảnh 14:43–15:49; **#425 vẫn không chốt được** (việc "Báo giá" không tự xong khi báo giá lập lúc còn Lead) |
| Đổi xưởng **không kéo theo / không cảnh báo** thẻ Lắp đặt đã lập | S, X | SX sang Metalla, Lắp đặt #4 ở lại Phúc Đạt, không ai được báo |

## Trước 567 / sau 567 (đổi xưởng, đổi loại sau khi xưởng đã tiếp nhận)

| | Trước 567 (phiên gốc kiểm PGlite + xưởng thử ~14:31) | Sau 567 (dev, báo áp lúc 14:44) |
|---|---|---|
| Sale đổi sau khi xưởng nhận (S6) | Không đổi được | Không đổi được, nhưng câu nhắc **đúng**: "nhờ phụ trách xưởng bấm Đổi xưởng / loại" |
| Xưởng đổi xưởng (X2) | Không tự chuyển được ("Không có công ty nào nhận…") → **QT** | **Tự**, 1 bước, lý do bắt buộc; vật tư, việc đã xong đi theo; tiếp nhận đặt lại; Sale nhận tin có lý do |
| Xưởng đổi loại (X3) | Sửa trường Phân loại, không lý do, không báo | Nút 567 có lý do, báo Sale; **nhưng** sửa thẳng trường vẫn được (lách) |
| Quản trị "Chuyển công ty" thẻ SX nối deal (P2) | Chuyển được; vật tư ở lại xưởng cũ, thẻ vẫn ghi đã tiếp nhận, Sale không được báo | **Bị chặn** (chỉ sau khi điền form và bấm), câu chỉ sang "Đổi xưởng / loại" |
| Đổi ngược khi xưởng đổi nhầm (S9) | — | **Kẹt vòng**, chỉ quản trị gỡ bằng mẹo tiếp nhận hộ |
| Thẻ Lắp đặt đã lập | — | Ở lại công ty cũ, không cảnh báo |

Chỗ cần chốt về luật (không phải lỗi giao diện): đổi xưởng sang công ty khác thì Lắp đặt do đội của công ty bán hay của xưởng mới làm?

## Ba chỗ Bế tắc nặng nhất

1. **K2 — phiếu nhận hàng nhầm không đảo được.** Đơn mua sai vĩnh viễn, nhận bù bị chặn, sổ mua lệch thực nhận 4,5 tr (rủi ro trả thừa NCC). Tồn kho chỉ về đúng bằng Kiểm kê, giá trị kho vẫn lệch.
2. **S7b — lập nhầm đơn vị lắp / lập Lắp đặt quá sớm.** Thẻ Lắp đặt sinh ngay, không đổi, không huỷ; đội lắp không thấy thẻ vì chưa có phụ trách. Không vai nào gỡ trên giao diện.
3. **S9 — xưởng đổi nhầm sang công ty khác (sau 567).** Không vai thường nào đổi ngược được. Quản trị chỉ gỡ được bằng cách "tiếp nhận hộ" ở xưởng không phải của mình, để lại dòng "Metalla đã tiếp nhận" sai sự thật. Người không biết mẹo thì bế tắc.

Kề sau: **P1 — không có thùng rác**; xoá nhầm mà không giữ link thì quản trị cũng không tìm lại được.

## Lượt 2

Một lượt thêm: **S9** (PM giao 15:37) — từ X2 sinh ra "xưởng đổi nhầm thì đổi ngược thế nào". Đã thử, ra bế tắc / lách ở trên. Dừng ở 2 lượt.
Chỗ đáng thử ở vòng sau (chưa chạy vì máy chủ quá tải và các vai đã xong):
- Nghiệm thu nhầm rồi mở lại trên deal **đã có hoá đơn** và đợt "sau lắp" — tiền có bị tính sai không (L3 chưa kiểm được).
- Huỷ yêu cầu vật tư khi Kế toán **đã đặt mua** (X4).
- Đổi xưởng khi thẻ SX **đã ở cột sau** (Gia công) — cột, bộ việc có giữ không (X3).
- Người **không** có Chốt / thắng có mở lại thẻ đã nghiệm thu được không (L3).

## Việc PM đã làm thay / thay đổi tạm trên dev

| Giờ | Việc | Trả lại |
|---|---|---|
| 14:20 | Bật máy chủ dev (backend 4001, web 5174) dưới phiên PM | Còn chạy |
| 14:22 | Quyền tạm Thử Kế Toán: Thu mua – Kho 6 quyền, CRM Xem + Xem tiền toàn công ty | Thu hồi ~15:58, "Không có — đúng theo vai trò" |
| 14:43 | Tạm bỏ "Bắt buộc" ảnh ở mẫu "Hình ảnh thực tế" (Phúc Đạt — Deal) | Bật lại 15:49 |
| 15:10 | Giao phụ trách Lắp đặt #3 cho Thử Lắp Đặt, thêm Sale + Xưởng làm thành viên | — |
| 15:19–15:21 | Làm thay L1: đổi phụ trách #3 sang Thử Kế Toán rồi đổi lại; thêm lại 2 thành viên bị xoá | — |
| ~15:45 | Quyền tạm Thử Lắp Đặt: Lắp đặt · Chốt / thắng · Mình phụ trách | Thu hồi ~15:57 |
| 15:53–15:54 | S9: tiếp nhận hộ SX #2 ở Metalla, đổi về Phúc Đạt (#38) | Xưởng nhận lại 15:58 |

Không bấm "Chuyển công ty" #418 sang Bếp Vạn Phú Thành: bấm thì báo quản lý thật của công ty đó.

## Lặt vặt đáng sửa (nhỏ, gom)

- Lưu xong mà màn không tự làm mới: xoá thẻ, gộp khách, ghi / đảo thu, quyền riêng. Dễ bấm hai lần.
- Lỗi hiện sau lớp mờ của hộp ("Vị trí mới nằm ngoài phạm vi") — S3, L1.
- Lỗi kỹ thuật tiếng Anh "Array must contain at least 1 element(s)" (K2).
- Sổ kho dòng điều chỉnh giảm không có dấu trừ (K2).
- Lịch sử ghi "Sửa thông tin khác" / "Sửa trường thông tin" mà không nói trường nào, cũ → mới (P1, X3, L2).
- Lúc quá tải, mở link thẻ báo sai "Công ty đang chọn chưa dùng mục CRM" (P1).
- Tin "Bạn không còn đi [Lắp đặt #3]" gửi cả Sale khi Sale bị gỡ khỏi thẻ (L1).
- Tin đổi xưởng ghi "Xưởng đổi" dù người bấm là quản trị (S9).
