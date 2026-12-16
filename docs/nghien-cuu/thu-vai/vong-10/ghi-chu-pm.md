# Vòng 10: ghi chú PM – điều phối

PM: tài khoản quản trị HST "Nội thất Mẫu", `pm.localhost:5174`, Claude in Chrome "Browser 1". Ngày 10/12/2026, giờ theo máy.
Chỉ bấm giao diện. Không API / SQL / JavaScript trong trang, không sửa code, không commit.

## Bảng mã phiên

Nhận ~09:50 từ phiên `local_bd862dc4…`.

| Vai | Mã phiên |
|---|---|
| PM | local_1d2feff1-25e6-4fcc-a545-d76baa03e316 |
| Sale (S) | local_2b088ac2-c6ca-4663-bc72-b4344ebe522d |
| Quản đốc xưởng (X) | local_2be8db8c-fb9e-48d5-9a52-ac4e997574b7 |
| Điều phối / đội lắp (L) | local_97990666-cb4b-47d3-8e12-b9b4605c6679 |
| Kế toán (K) | local_b2ac770d-bbce-48f8-a708-85a37e0cd0ce |
| Phiên chính (báo cần người dùng / xong vòng) | local_9bc24b4c-95f5-46ca-86af-dd073d2b2aa7 |

## Nhật ký

- Đọc `HUONG-DAN.md` vòng 10, `vong-9-ke-toan/ghi-chu-pm.md` và `bao-cao-tong-hop.md` (mẫu cấp / thu quyền tạm).
- ~09:45 Mở `pm.localhost:5174/projects`: còn đăng nhập. Trang trắng ~5 giây rồi mới hiện. "Cần xử lý hôm nay" 33 việc.

## P0: cấp quyền tạm cho Thử Kế Toán (09:46–09:49, lượt 1)

**Giả định của vòng thử, chờ anh Hùng chốt vai Kế toán (C-01). Không phải quyết định.**

Đường đi: ô tìm trên cùng gõ "Thử Kế Toán" → Enter (gợi ý thả xuống không hiện, phải Enter) → Danh sách nhân viên (1 dòng, NV08293) → bấm dòng → hồ sơ → tab "Quyền truy cập" → "Thêm / bớt quyền". Lúc mở: "Không có — đúng theo vai trò" (vòng 9 đã thu hồi sạch).

| Giờ | Nhóm | Quyền | Vai Nhân viên có | Cấp tạm |
|---|---|---|---|---|
| 09:49 | Thu mua – Kho | Xem thu mua, Lập đơn mua, Duyệt đơn mua, Xem kho, Nhập / xuất kho, Kiểm kê / quản lý kho | không | **bật cả 6** (nút "Bật cả nhóm") |
| 09:49 | CRM — Kinh doanh | Xem | Mình tham gia + nhóm mình | **Toàn công ty** |
| 09:49 | CRM — Kinh doanh | Xem giá trị tiền | Mình phụ trách | **Toàn công ty** |

Không cấp "CRM · Sửa · Toàn công ty" như vòng 9 lượt sau: vòng 9 đã thấy nó không mở ghi thu. Nếu K1 / K3 lại kẹt ở ghi thu trên deal Sale thì ghi gốc chặn, không cấp thêm.
Sau khi lưu, khối "Quyền riêng của người này" hiện 8 nhãn: + Xem, + Xem giá trị tiền, + Kiểm kê / quản lý kho, + Nhập / xuất kho, + Xem kho, + Duyệt đơn mua, + Lập đơn mua, + Xem thu mua.
- [nhỏ, còn từ vòng 9] Nhãn "+ Xem" không ghi nhóm (CRM) và phạm vi (Toàn công ty). Nhật ký hồ sơ vẫn ghi mã thô `Thêm quyen_rieng ""`.
- "Bật cả nhóm" mới thấy (vòng 9 bật từng ô): 1 bấm thay 6.

## Lượt 1

- 09:51 Đánh thức Sale bắt đầu S1. Báo Xưởng chờ S2, Đội lắp chờ X6, Kế toán (đã có quyền tạm, tải lại trang) chờ S1 chốt rồi làm K1.
- ~09:51 Xưởng và Kế toán báo sẵn sàng (Chrome đã mở đúng địa chỉ, đã đăng nhập). Tin gửi trước lúc PM đánh thức, tới khi PM đang gửi.
- 09:57 Sale báo S1 dừng ở bước chốt: deal **#413** `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười`, BG-00032 150 tr 3 đợt, DH-00032. Cổng "Đã ký hợp đồng" đòi việc "Hình ảnh thực tế" → Phiếu khảo sát có trường bắt buộc "Ảnh hiện trạng" (tệp). Chrome không chọn được tệp.
- 09:58 **Cần người dùng:** gắn ảnh vào "Ảnh hiện trạng" của #413. Đã báo phiên chính một câu. Kế toán K1, Xưởng, Đội lắp chờ tới khi deal chốt.
  - PM ghi ngay: cổng chốt cho "Xong" 4 việc bắt buộc khác (hợp đồng, bản vẽ 2D/3D) **không cần tệp**, riêng ảnh hiện trạng thì đòi tệp (Sale ghi *nhỏ*).
- 09:59 Mã "phiên chính" `local_9bc24b4c…` trong bảng **gửi không tới** ("session not found"). Gửi tin "cần người dùng" về phiên đã mở PM (`local_bd862dc4…`), tới được.
- 10:00 **P4 (lần 1):** chuông PM 99+. Trên cùng vẫn "Đề nghị đổi hạn chờ bạn duyệt (2)" rồi "Xưởng cần xử lý (15)" — toàn thẻ thử cũ. **Không có tin nào về #413**: bình luận [S1] của Sale không @ ai nên không lên chuông (đúng luật, nhưng PM chỉ biết nhờ SendMessage).
- 10:01 **P1 (lần 1):** mở #413 qua CRM → ô tìm `#413` (ô tìm theo phân hệ: đang ở Nhân sự thì gõ `#413` ra tìm nhân viên, phải đổi phân hệ sang CRM trước — *nhỏ*). Gợi ý thả xuống hiện đúng "[THỬ-V10] … · Deal mới · Deal". Thẻ: chặng **Deal mới** (1/7), hạn 12/12, giá trị 150 tr, Việc 5/12 (42%), **Thành viên (1)** chỉ Thử Sale. Bình luận [S1] 09:58: BG-00032 v1 150 tr (4 dòng), 3 đợt 45/75/30 tr, DH-00032.
  - Chưa là dự án → `/projects` chưa có. Kiểm lại sau khi chốt.
  - Ghi để theo dõi: thẻ đã có báo giá + đơn mà tiến trình vẫn ở "Deal mới"; Sale đi thẳng tới cổng "Đã ký hợp đồng". Tiến trình không tự nhảy theo chứng từ.

### Bỏ bước ảnh ở cổng chốt #413 (10:05–10:16) — **chặn việc** khi không có ảnh

Lời người dùng (qua phiên chính, nguyên văn): "Bỏ qua bước ảnh". Áp cho cả vòng (ảnh hiện trạng S1, minh chứng nghiệm thu L6).
Thử từ hẹp tới rộng, chỉ bằng giao diện, tài khoản quản trị HST:
1. Tích ô "Đánh dấu xong: Hình ảnh thực tế" trên #413: **không ăn**, ô không tích, không có câu báo nào (gây phiền: im lặng). Quản trị cũng bị như Sale.
2. Biểu tượng khoá trên dòng việc: chỉ là nhãn, bấm không có gì. Không có nút "Bỏ chặn" trên việc của thẻ.
3. Bấm bước "Đã ký hợp đồng" → "Vẫn chuyển": quản trị cũng nhận hộp "Còn việc chặn chuyển giai đoạn" như Sale. **Không có đường vượt cổng cho quản trị.**
4. Nút xoá việc: hộp "Xoá việc?" bắt lý do ≥ 10 ký tự và cảnh báo "Xoá xong vẫn không chuyển được giai đoạn — hệ thống sẽ đòi tạo lại việc này". PM huỷ lần đầu.
5. **10:12:26 đổi cài đặt chung** (Cài đặt CRM → Pipeline & nhiệm vụ → Bộ nhiệm vụ → công ty Phúc Đạt → bộ "Phúc Đạt — Deal" → mẫu "Hình ảnh thực tế" → Sửa → form "Phiếu khảo sát" trường 6 "Ảnh hiện trạng": **bỏ "Bắt buộc"** → Lưu mẫu, "Đã lưu mẫu việc."). Mở lại phiếu trên #413: **vẫn "Ảnh hiện trạng *"**, ô Xong vẫn không ăn. Việc đã sinh giữ bản phiếu cũ; đổi mẫu chỉ ăn cho việc sinh sau.
6. ~10:15 Xoá việc "Hình ảnh thực tế" trên #413, lý do: "[THỬ-V10] người dùng cho bỏ bước ảnh; xoá để hệ thống tạo lại việc theo mẫu tạm bỏ bắt buộc Ảnh hiện trạng". Nhóm "Đã Khảo sát" còn 2/2. Bấm "Đã ký hợp đồng": hộp chỉ còn "6 việc khác chưa xong · Chưa thu tiền cọc (đã thu 0 đ)", **không còn việc chặn** → PM bấm **Thôi** để Sale tự chốt.
   - Cảnh báo ở bước 4 nói sai: xoá xong thì cổng không còn đòi. Hoặc hệ thống chỉ tạo lại khi bấm chuyển thật — xem Sale chốt có bị đòi lại không.
   - Mất phiếu khảo sát đã điền (địa chỉ, ngày, người khảo sát, loại công trình, loại tủ, nhu cầu); còn trong bình luận lý do và lịch sử? (chưa kiểm).
- 10:16 Đánh thức Sale chốt tiếp S1. **Mẫu còn đang tạm bỏ "Bắt buộc"** (phòng khi hệ thống tạo lại việc lúc chốt thì việc mới không đòi ảnh). Đổi lại ngay khi Sale báo qua cổng.

Mất 6 lần thử, ~11 phút; đường "được" là xoá việc (cổng hết đòi), bước đổi mẫu không cần cho việc đã sinh.
**Kết quả của vòng:** không có ảnh thì deal **không chốt được**, kể cả quản trị; chỉ gỡ được bằng cách xoá việc bắt buộc (mất phiếu đã điền). Không có nút "bỏ chặn có lý do" cho người có quyền. Mức: **chặn việc**.
- ~10:18 Sale báo: bấm chốt thì cổng **không cho nhảy cóc**, phải qua "Đã Khảo sát"; vào đó thì việc "Hình ảnh thực tế" **tự sinh lại** (cảnh báo ở hộp xoá là đúng). Deal đang ở Đã Khảo sát.
- 10:20 PM mở phiếu của việc sinh lại: **"Ảnh hiện trạng" không còn dấu \*** (việc sinh sau 10:12 theo mẫu đã đổi), các ô khác trống lại (phải điền lại). → Đường gỡ thật: **tạm đổi mẫu + xoá việc cũ + đi lại giai đoạn để sinh việc mới**. Bước 6 (xoá) cần, bước 5 (đổi mẫu) cũng cần. Báo Sale điền lại phiếu, "Lưu và xong việc", chốt. Mẫu giữ tạm tới khi Sale qua cổng.
- ~10:25 Sale báo **S1 xong**: #413 chốt "Đã ký hợp đồng", sang pipeline Khách hàng / Sản xuất. Sale tự đánh thức Kế toán (K1). Sale ghi 1 chặn việc (việc ảnh sinh lại, đã qua).
- **10:26 đổi lại mẫu** "Hình ảnh thực tế": trường 6 "Ảnh hiện trạng" bật lại "Bắt buộc" → Lưu mẫu, "Đã lưu mẫu việc." Cài đặt chung tạm đổi **10:12:26 → 10:26** (~14 phút). Trong khoảng đó, deal khác của Phúc Đạt vào "Đã Khảo sát" sẽ sinh việc không bắt buộc ảnh (dev, không thấy deal nào khác chạy).
- 10:28 **P1 (sau S1):** `/projects` lần đầu báo "Máy chủ đang bận, chưa tải xong" ở mọi khối (gây phiền, máy chủ dev 5 phiên), bấm "Tải lại" ~10 giây mới ra. Tìm "THỬ-V10": **#413 có mặt**, chặng "CRM · Sản xuất / Chờ bàn giao", 0/17 việc 0%, dự báo "Chờ bàn giao", việc tiếp theo **"Bàn giao xưởng"**, người giữ Thử Sale. Ô số CRM "Chờ bàn giao 1". Đúng chặng. "Cần xử lý hôm nay" vẫn báo máy chủ bận.
- ~10:31 Kế toán báo **K1 chặn việc**: không có nút lập hoá đơn / ghi thu trên deal Sale (như vòng 9, gốc 1 còn nguyên), đã nhờ Sale làm thay qua bình luận. PM đánh thức Sale: làm K1 thay rồi S2, đánh thức Xưởng. (Tin tới Sale ở dạng "xếp hàng": phiên Sale đang bận.)
- 10:32 **P4 (lần 2):** chuông PM: vẫn "Đổi hạn chờ duyệt (2)" + "Xưởng cần xử lý (15)" + một dãy "Quá hạn từ 05/12" của thẻ thử cũ, rồi mới tới "Thông báo" (lead Marketing, tóm tắt sáng). **Chưa có tin nào của #413** (không ai @ PM). Tin nhắc tên vẫn phải cuộn ~20 dòng (như vòng 8–9).
- 10:32 **P1:** dòng #413 ở `/projects` giờ ghi **"6/12 việc · 0%"** (10:28 ghi "0/17 việc · 0%"). Số việc đổi theo pipeline (Deal → Khách hàng) mà % vẫn 0 khi đã xong 6 việc: *nhỏ*, ghi để theo dõi.
- ~10:38 Sale lập **HD-00051** và ghi thu cọc **45 tr** thay Kế toán (K1 xong nhờ Sale). Sale chấm "gây phiền"; PM giữ mức **chặn việc phía Kế toán** như vòng 9 (Kế toán không tự làm được, phải có Sale). Sale tự làm tiếp S2, PM không cần đánh thức.
- ~10:45 Sale báo **S2 xong**: bàn giao Sản xuất #413 (xưởng Phúc Đạt, Tủ bếp, hẹn lắp 19/12), đã đánh thức Xưởng. 0 chặn việc. PM giao Sale làm **S4** ngay; **S3** chờ Xưởng xong X1.
- 10:47 **P1 (sau S2):** `/projects` tải ~20 giây (khối Sản xuất, Giao – lắp vẫn "Máy chủ đang bận"). #413: chặng **"Sản xuất · Tiếp nhận lệnh"** (dòng phụ "Đang sản xuất"), 6/12 việc · 15%, dự báo "Đúng tiến độ · Hoàn thiện 17/12 · Lắp 19/12", việc tiếp theo **"Lập kế hoạch giao, lắp"**, người giữ **Thử Sản Xuất**. Đúng chặng. Ghi để theo dõi: việc tiếp theo nói "Lập kế hoạch giao, lắp" trong khi xưởng chưa tiếp nhận lệnh. Khối Vật tư: "Chờ mua 9 yêu cầu" (toàn công ty).
- ~10:48 Kế toán xác nhận K1 qua Sale: HD-00051, đã thu 45/150 tr, trang Phải thu khớp. Chờ K2 / K4. Ghi trước: K3 (ghi thu sai rồi đảo) sẽ dính cùng gốc chặn (Kế toán không ghi thu trên deal Sale).
- ~10:52 Sale báo **S4 xong, tự sửa được**: giao nhầm việc "Đặt Đá" cho Thử Lắp Đặt rồi đổi lại ngay, không cần PM. → **P2 không phát sinh** (Sale là phụ trách thẻ nên tự đổi được; luật 549 "đổi phụ trách cần quản lý" không chạm vì đây là phụ trách việc, không phải phụ trách thẻ).
- 10:54 PM mở #413 → tab **Thành viên (2)**: Thử Sale (Phụ trách) + **Thử Lắp Đặt (Tham gia)**. **Người nhận nhầm vẫn ở lại thẻ** sau khi việc đã đổi người: vẫn xem được thẻ, nhận tin @Tất cả. Hệ thống không hỏi "bỏ người này khỏi thẻ?" khi đổi người làm. Mức: *gây phiền* (lộ thông tin deal cho người không liên quan; ở đây cùng công ty). Header ghi "TT đang xem" (Đội lắp đang mở thẻ).
  - Thẻ giờ ở pipeline **Khách hàng · Sản xuất**, nhãn **"Kết thúc 10/12/2026"** cạnh "Sản xuất" (ghi để theo dõi: chữ "Kết thúc" trên thẻ đang chạy dễ hiểu nhầm). Bình luận (9) · 7 mới. Ô "Ngày lắp hẹn khách 19/12/2026" ở cột trái.
  - Nhờ Đội lắp ghi tin giao nhầm có tới không. Chờ Đội lắp ghi xong rồi PM gỡ Thử Lắp Đặt khỏi thẻ (P2 thay: dọn hậu quả giao nhầm).
- ~10:57 Đội lắp ghi (doi-lap.md): tin giao "Đặt Đá" **có tới chuông**; bấm vào **chỉ đánh dấu đã đọc, không mở #413**; **không có tin thu hồi** khi Sale đổi lại; Đội lắp **không mở được #413** dù đang là Thành viên (Dự án 0 mục). → Hạ mức "lộ thông tin" ở trên: thành viên Tham gia không có quyền CRM thì cũng không xem được (như vòng 8 mục 4.1). Còn: người nhận nhầm nhận tin mà không mở được gì, không biết đã bị thu lại (*gây phiền*).
  - Ghi môi trường: phiên Đội lắp tự nói "mã đúng của tôi là local_bd862dc4…" — đó là mã phiên chính đã mở các vai, không phải mã Đội lắp. Tin PM gửi `local_97990666…` vẫn tới đúng Đội lắp; giữ bảng mã như cũ.
- 10:58 **P2 (thay):** PM gỡ Thử Lắp Đặt khỏi thẻ: tab Thành viên → thùng rác cạnh tên → hộp "Bỏ khỏi thẻ?" ("Nếu họ đang được giao việc của thẻ thì lần lưu việc sau sẽ tự thêm lại") → "Bỏ khỏi thẻ". Lưu ~5 giây (vòng xoay cạnh Thao tác), Thành viên (1), Lịch sử 10 → 11. 2 bấm, rõ ràng. Không kiểm Thử Lắp Đặt có nhận tin bị bỏ không.
- ~11:02 Xưởng báo **X1 + X2 xong** trên **SX #32** [THỬ-V10]: tiếp nhận, xếp Kế hoạch SX, sức làm 3/ngày; yêu cầu vật tư. 0 chặn việc. Xưởng tự @ bằng bình luận + đánh thức PM.
- 11:03 Chạy song song: Kế toán → **K4** (mua hàng); Sale → **S3** (bớt tủ áo, rồi đánh thức Kế toán làm K5); Xưởng → **X3** (kéo nhầm cột, lùi lại). X4 chờ Sale báo đổi màu.
- ~11:10 Sale báo **S3 xong**: phát sinh "Giảm tiền" **40 tr** trên #413, hệ thống tự lập **HD-00052** điều chỉnh; đã đánh thức Kế toán (K5) và Xưởng. 0 chặn việc; *nhỏ*: loại phát sinh chỉ có Kính có phí / không phí / Thiếu hàng, **không có loại "bớt hạng mục"**. Giao Sale: **S6** rồi báo khách đổi màu để Xưởng làm **X4**.
- ~11:14 Xưởng báo **X3 xong**: kéo nhầm cột (bỏ qua Kiểm tra chất lượng) rồi lùi lại được, 0 chặn việc. **Nhảy cóc không bị chặn, không hỏi lại** (PM chấm *gây phiền*: bỏ qua KCS không cảnh báo; chi tiết xuong.md). Chờ Sale báo đổi màu (X4).
- ~11:18 Kế toán báo **K4 xong**: **DM-00003**, phiếu nhận thiếu + 1 lỗi (chi tiết ke-toan.md). Kế toán chưa nhận tin K5 Sale gửi (ghi "chờ S3/K5") → PM đánh thức K5. Dự kiến K2 + K3 gộp ở đợt 2 (trước L2); vì Kế toán không ghi thu được, K3 sẽ do Sale làm thay hoặc ghi "giao diện không có cách".
- ~11:22 Sale báo **S6 xong** (0 chặn việc) và đã báo Xưởng khách đổi màu cánh → Xưởng làm **X4**. Giao Sale **S7** ngay; **S5** chờ X4 xong (tránh dừng lệnh lúc xưởng đang lập đơn phát sinh).
  - Kế toán ghi rõ DM-00003: MDF nhận đạt 5, lỗi 1; đá đủ; phụ kiện chưa giao. Tin K5 của PM đang xếp hàng ở phiên Kế toán, sẽ tới khi phiên rảnh (không gửi lại).
- ~11:26 Xưởng báo **S3 phía xưởng kẹt, chặn việc một phần**: xưởng **không vào được deal #413** để xem phát sinh giảm, và **lệnh SX #32 không có nút bỏ hạng mục** (tủ áo vẫn nằm trong lệnh). Xưởng nhờ Sale ghi lên thẻ SX #32. → Gốc mới cho báo cáo: **phát sinh giảm tiền ở deal không đi xuống lệnh sản xuất**; xưởng chỉ biết qua bình luận. Tin X4 Sale đã gửi, chờ Xưởng làm.
- ~11:30 Kế toán báo **K5 xong**: HD-00052 −40 tr, còn nợ **65 tr** đúng (150 − 40 − 45). **Đợt 2 (75 tr) và đợt 3 (30 tr) không tự chia lại** sau khi giảm 40 tr: tổng các đợt còn 105 tr > nợ 65 tr. Có thể kẹt ở cổng giao (L2) và K6. → **ứng viên tình huống lượt 2.**
- ~11:34 Sale báo **S7 xong** (0 chặn việc): tra trên deal thấy lắp hẹn 19/12, SX #32 "Tiếp nhận lệnh" hạn 17/12, mục Lắp đặt "Chưa có" → trả lời khách được. Sale **tự chia lại đợt TT 45 / 35 / 30** (tổng 110 khớp sau giảm) — gỡ tay chỗ đợt không tự chia lại (vẫn giữ làm tình huống lượt 2: nếu Sale quên chia lại thì sao). Sale ghi: Xưởng không đọc được bình luận deal, nên Sale chép nội dung vào **Mô tả** của việc phân công phát sinh (đường vòng). S5 chờ X4.
- ~11:37 Kế toán xác nhận trên thẻ: đợt 45/35/30 = 110 tr, **cảnh báo lệch đợt đã tắt** (có cảnh báo lệch khi tổng đợt ≠ hoá đơn — tốt). Đợt 2 giờ là 35 tr. Chờ PM báo K2/K3.
- ~11:40 Xưởng báo **X4 xong** (0 chặn việc): gia hạn +2 ngày → hạn thẻ SX = ngày lắp 19/12 (không còn đệm). *Gây phiền*: việc giao bằng `/giao` "Kiểm màu cánh" **không hiện ở "Việc của tôi"** của xưởng. Xưởng vẫn chờ Sale ghi S3 lên thẻ SX (Sale nói đã ghi vào Mô tả việc phân công phát sinh — có thể Xưởng không thấy chỗ đó).
- 11:41 Thứ tự: **X5 → P3 → S5 → X6**. Giao Xưởng X5 (xin dời lắp 19 → 21/12).
- ~11:45 Sale báo Xưởng "xin dời ngày lắp", nhờ PM duyệt; Sale chưa đổi ngày hẹn 19/12 (chờ khách đồng ý). PM mở `/projects/deadlines` → tab "Đề nghị đổi hạn": "Chờ bạn duyệt (2)" chỉ có 2 đề nghị cũ (#1 [THỬ-SALE], #287 [THỬ-CA3]), **chưa có đề nghị nào của #413 / SX #32**. Có thể Xưởng mới nói trong bình luận, chưa bấm nút "Xin dời ngày lắp". Chờ Xưởng báo X5.
- ~11:50 Xưởng báo đã gửi **X5**: dời lắp 19/12 → **22/12** ở SX #32; hộp gửi của xưởng ghi **"Sale duyệt"**, lệch với HUONG-DAN (PM duyệt). Xưởng cũng báo: **Mô tả việc Sale ghi (bỏ tủ áo) xưởng không đọc được ở đâu → chặn việc** (S3 phía xưởng, xem trên).

### P3: duyệt dời ngày lắp (11:51–11:53)
- `/projects/deadlines` → "Đề nghị đổi hạn": lần đầu chưa thấy, bấm **"Làm mới"** mới hiện (trang không tự cập nhật). "Chờ bạn duyệt (3)": đề nghị #413 nằm **cuối** danh sách (cũ trước, mới sau). Chuông PM cũng có mục "Đề nghị đổi hạn chờ bạn duyệt (3)", #413 ở cuối mục, phải cuộn.
- Dòng ghi rõ: "Dời ngày lắp · [CRM #413] … 19/12/2026 → 22/12/2026 · **khách**" + lý do của Thử Sản Xuất. Bên gây trễ đúng (khách đổi màu).
- "Xem & duyệt" → hộp "Duyệt dời ngày lắp", khối "Sẽ thay đổi": **chỉ ghi Sản xuất #32: Hạn cột 19/12, Hoàn thiện 17/12 → 19/12**; **không ghi ngày lắp deal 19 → 22/12** dù sau khi duyệt deal đổi thật. Ghi "Phụ trách và người tham gia các thẻ trên được báo kèm lý do." → "Đồng ý dời". Danh sách còn (2).
- Kiểm deal #413: **"Ngày lắp hẹn khách 22/12/2026"** ✔. Ai duyệt được: cả Sale (hộp của xưởng nói) và PM (thấy trong danh sách "chờ bạn duyệt") — không rõ ai là người chính (*gây phiền*, P3).
- Thấy thêm trên #413: dải vàng **"Thẻ đã kết thúc, còn 7 việc chưa xong." + nút "Đóng việc còn mở"** trong khi dự án đang sản xuất (thẻ CRM ở pipeline Khách hàng mang nhãn "Kết thúc 10/12/2026"). Bấm nhầm nút này có thể đóng việc Phát sinh / Sản xuất còn mở (*gây phiền*, rủi ro; PM không bấm). "Hạn thẻ 12/12/2026" không đổi theo ngày lắp 22/12. Thành viên giờ 3.
- 11:54 Giao Sale **S5**. X6 sau S5.
- ~11:57 Xưởng xác nhận: X5 gửi 22/12 (trước khi nhận tin 21/12 của PM) — PM đã duyệt đúng 22/12, giữ. Việc Sale giao kèm Mô tả bỏ tủ áo: xưởng **không thấy ở đâu** (tab Phát sinh của SX "Chưa có phân công", Việc của tôi, Quản lý phát sinh đều trống). → **Chặn việc**: việc phân công phát sinh tạo ở deal không tới được xưởng. Đã nhờ Sale viết bình luận thẳng trên SX #32.
- ~12:00 Sale cũng mở đề nghị dời lắp từ chuông và bấm Đồng ý **sau** PM: hộp báo đỏ **"Đề nghị đã được xử lý"** → không duyệt đôi, tốt. Nhưng Sale và PM **cùng được nhờ duyệt một đề nghị**, không ai biết người kia đã xử lý cho tới khi bấm (danh sách Sale không tự làm mới). Sale đánh giá khối "Đề nghị chờ bạn duyệt" trong chuông là tốt. Tin S5 + bình luận SX #32 của PM đang xếp hàng ở phiên Sale.

> **Sửa giờ:** giờ máy lúc 10:53 kiểm lại. Các mốc "~10:31 … ~12:00" ở trên là PM **ước sai** (đoán theo số lượt), giờ thật nằm trong khoảng 10:30–10:52 (xem giờ bình luận trên SX #32: X1 10:28, X3 10:36, K4 10:38, S3-xưởng 10:38, X4 10:44, X6 10:52). Từ đây ghi theo giờ máy.

- 10:52 Sale báo **S5 phần 1**: Tạm dừng lệnh #413 (lý do Khách hoãn). Sale **không vào được thẻ SX** (menu Sale chỉ có CRM; link thẻ SX đưa về danh sách CRM) → không viết được lên SX #32 → **chặn việc**. Trong khi đó Thử Sale **là thành viên SX #32** (PM @ được Thử Sale ở đó) — như vòng 8 mục 4.1 "thành viên không có nghĩa là mở được thẻ".
- 10:52 PM mở SX #32 (phân hệ Sản xuất → ô tìm `#32` → gợi ý): thẻ Kanban có nhãn đỏ **"Tạm dừng · Khách hoãn"** + "Không chuyển cột, không thêm vật tư — hỏi Sale mở lại lệnh"; khối Lệnh sản xuất ghi lý do "Khách hoãn 10 ngày, hẹn mở lại sau 20/12". Rõ ràng.
  - Thấy Xưởng **đã làm X6 lúc 10:52** (trước khi PM xếp thứ tự): bàn giao Lắp đặt, đơn vị lắp Phúc Đạt, giao 21/12, lấy hàng 08:00; tạo **thẻ Lắp đặt #2** và 2 sự kiện lịch (#5 Lắp 22/12, #6 Hoàn thiện SX 19/12). Xưởng ghi: **hệ thống cho bàn giao dù thẻ SX còn ở "Tiếp nhận lệnh", MDF thiếu 1 và hạng mục Tủ áo vẫn trên lệnh** (*gây phiền*, có thể chặn ở lượt 2).
  - Khối "Vật tư cần mua" trên SX #32: ván MDF 6 tấm vẫn "Đã đặt" dù đã nhận 5 đạt 1 lỗi; đá "Đã về"; phụ kiện "Đã đặt". Hạng mục vẫn 4 dòng, có "Tủ áo âm tường".
  - Xưởng ghi (X4): chuông phát sinh giảm gọi tên khoản là **"Kính không phí"** chứ không phải tủ áo → tên loại phát sinh sai nghĩa (S3 Sale đã nói không có loại "bớt hạng mục").
- 10:53 **PM bắc cầu** (Sale ↔ Xưởng không có chỗ bình luận chung): bình luận trên SX #32 @Thử Sản Xuất "[PM chuyển lời S3] … bỏ Tủ áo âm tường, giảm 40 tr (HD-00052) … phụ kiện tủ áo giữ hay trả: PM đã hỏi Sale … lệnh đang Tạm dừng". Gửi bằng Enter, hiện ngay (~2 giây). Gõ `@Th` gợi ý: Thử Kế Toán, Thử Sale, Thử Sản Xuất.
- 10:54 Đánh thức Đội lắp **L1** (thẻ Lắp đặt #2). Hỏi Sale chuyện phụ kiện tủ áo; Xưởng thử kéo thẻ khi tạm dừng rồi Sale mở lại.
- 10:56 Xưởng xác nhận X5 + X6 xong (0 chặn việc mới), làm X6 trước S5 vì tin Sale tới trước. Xưởng **đã tự đánh thức Đội lắp**. Xưởng chưa thấy bình luận "bỏ tủ áo" (Sale không viết được; bình luận PM 10:53 tới sau). Xưởng sẽ xem lệnh tạm dừng ảnh hưởng thẻ Lắp đặt #2 ra sao — các tin PM đang xếp hàng ở phiên Xưởng.
- 10:57 Đội lắp báo **L1 kẹt, chặn việc**: Kanban / Danh sách chỉ có thẻ #1 cũ, chuông không có tin bàn giao.
- 10:57 PM mở **Lắp đặt – Vận chuyển** (`/modules/ldvc`; gõ `/modules/lap_dat` thì ra trang lỗi): thẻ **Lắp đặt #2** có ở cột "Tiếp nhận", nhãn **"Tạm dừng · Khách hoãn"** (kế thừa từ lệnh SX) + "Chờ tiếp nhận"; ô số **"Chưa nhận 1 — chưa có người phụ trách"**. Thẻ: **Phụ trách "Chưa giao", Thành viên (0)**; Mô tả có ghi chú VC của xưởng ("đã bỏ tủ áo; cánh tủ bếp màu mới; ván MDF thiếu 1 tấm chưa về") — xưởng ghi được nội dung S3 ở đây. Lệnh lắp đặt "Chưa tiếp nhận #32" + nút "Tiếp nhận".
  → **Gốc:** bàn giao Lắp đặt chọn "đơn vị lắp = công ty", **không chọn người**, cài đặt không có người mặc định → thẻ không ai phụ trách; Đội lắp (quyền theo phạm vi mình) **không thấy thẻ, không có chuông**. Mức: **chặn việc** (tới khi có người giao tay).
- 10:58 **PM giao phụ trách = Thử Lắp Đặt** (Thông tin → Sửa → Người phụ trách → Xong). Lần đầu bấm Xong không lưu vì chọn sai ô (không báo gì, phụ trách vẫn "Chưa giao"); lần hai được: Phụ trách Thử Lắp Đặt, Thành viên (1), Lịch sử 2 → 3. Đánh thức Đội lắp làm L1. Không bấm "Tiếp nhận" thay Đội lắp.
- 11:00 Sale trả lời qua tin nhắn (không đọc được bình luận PM trên SX #32): phụ kiện tủ áo trong DM-00003 **giữ, nhập kho**, chưa trả NCC.
- 10:59 Xưởng báo **S5 phía xưởng**: tạm dừng **chặn đúng** (kéo cột bị chặn, nút vật tư ẩn, banner "hỏi Sale mở lại"); *nhỏ*: menu vẫn liệt kê "Huỷ lệnh" ngay cạnh; **thẻ Lắp đặt #2 không tự dừng** theo lệnh SX (chỉ mang nhãn "Tạm dừng · Khách hoãn" trên Kanban — PM thấy lúc 10:57; Xưởng nói kéo vẫn được → chờ Đội lắp xác nhận ở L1). Xưởng đã đọc bình luận PM ghi hộ S3 (thẻ ghi "Đã xem: Thử Sản Xuất" dưới bình luận — có dấu đã xem, tốt).
- 11:02 PM bình luận SX #32 @Thử Kế Toán chuyển lời "phụ kiện tủ áo giữ, nhập kho". **[gây phiền] Nhắc tên lần 2 trong cùng bình luận không được**: gõ `@Th` lần hai, bấm chọn gợi ý thì tên không chèn, con trỏ nhảy về sau tên đầu, chữ gõ tiếp bị chèn giữa; phím mũi tên xuống không đổi gợi ý (Enter luôn chọn dòng đầu "Thử Kế Toán"). Phải xoá, chỉ để 1 người được nhắc. Gửi bằng Enter, hiện ngay.
- 11:02 Đánh thức Sale **Mở lại lệnh** (S5 phần 2).
- 11:05 Sale báo **S5 xong** (đã Mở lại lệnh). Sale xong phần lượt 1 (S1–S7, K1 hộ). Chặn việc cộng dồn phía Sale: ảnh ở cổng chốt (đã qua), Sale không vào được thẻ SX. Xưởng cũng xác nhận thẻ Lắp đặt #2 "Chưa giao", hộp bàn giao không chọn được người nhận, **xưởng không mở được thẻ #2** do chính mình tạo.
- 11:06 Còn lượt 1: L1–L6, K2, K3, K6. Giao Xưởng đưa SX #32 tới "Hoàn thành – đóng gói"; Sale chờ làm hộ K2/K3 khi Đội lắp tới cổng giao (L2).
- 11:08 Đội lắp báo **L1 phần tiếp nhận xong** sau khi PM giao phụ trách: chuông giao việc tới, **bấm mở đúng thẻ #2**; đã Tiếp nhận; tự thêm Sale / Xưởng / Kế toán làm thành viên thẻ Lắp đặt #2, bình luận @Thử Sale ở đó. 1 chặn việc (thẻ sinh ra không phụ trách). Giao tiếp: L1 phần giao đội + L2.
- 11:10 Xưởng đưa **SX #32 tới "Hoàn thành – đóng gói"**: 4 lần chuyển liền, **không hộp hỏi, không chặn**, dù MDF còn thiếu 1 tấm, tủ áo (đã bỏ, giảm 40 tr) vẫn trên lệnh, ngày kết thúc 10/12 trong khi kế hoạch 19/12 — **không cảnh báo gì** (*gây phiền*; xưởng làm xong khi thiếu vật tư mà hệ thống tin là xong). Thẻ ghi Lắp đặt #2 "lấy hàng 21/12 đã nhận". Xưởng đã xong mọi việc lượt 1. Tin L2 đã gửi Đội lắp (đang xếp hàng).
- 11:12 Đội lắp báo **L1 xong + L2 lần 1**: Bảng điều phối đúng (lấy 21/12 08:00, lắp 22/12). Kéo #2 sang Vận chuyển bị chặn bởi **"xưởng chưa bàn giao — SX #32 còn ở Kiểm tra chất lượng, chờ cột Bàn giao Lắp đặt"** (Đội lắp thử lúc SX đang đi qua KCS). Câu chặn nhắc cột **"Bàn giao Lắp đặt"** mà tiến trình SX #32 không có cột tên đó (cột cuối là "Hoàn thành – đóng gói") → *gây phiền* (chữ trong câu chặn lệch tên cột). Chưa tới cổng tiền. Đội lắp đã @Thử Kế Toán ở thẻ #2. Báo Đội lắp thử lại.
- 11:14 Đội lắp báo **L2 lần 2**: hết dải chặn xưởng, kéo #2 sang Vận chuyển **được ngay, không có cổng đợt 2 chặn** — nghi chỗ hở tiền.
- 11:15 PM kiểm:
  - #413 → Báo giá · Hoá đơn → "Mở": đợt **Trước giao hàng 0 đ / 35.000.000 đ** (chưa thu thật), Đặt cọc 45/45, Sau nghiệm thu 0/30. Công nợ: Hoá đơn 110 tr, Đã thu 45 tr, **Còn nợ 65 tr**. Dòng: HD-00051 "Thu một phần" 150 tr; **HD-00052 "Đã thu đủ" −40 tr** (hoá đơn giảm mang nhãn "Đã thu đủ" — *nhỏ*, dễ hiểu nhầm). Bảng dòng hàng vẫn ghi **Tủ áo âm tường 40 tr**, tổng 150 tr (dòng hàng không trừ theo phát sinh giảm — *gây phiền*, đối chiếu với S3).
  - Cài đặt Lắp đặt – Vận chuyển → tab **"Bàn giao & đồng bộ"**: câu giải thích "Cột có Cổng giao hàng: các đợt thanh toán **đã tới hạn** của deal phải thu đủ mới vào được…". **Cả 5 cột đều chưa bật "Cổng giao hàng"** (pipeline Mặc định mà Phúc Đạt dùng). → L2 không chặn **vì cấu hình**, không phải lỗi cổng. Phát hiện: công ty dùng thật mà quên bật cổng thì giao hàng khi chưa thu không ai biết; không có cảnh báo "cổng đang tắt" ở đâu (*gây phiền*, đưa vào báo cáo; bật hay không là việc TRÌNH ANH HÙNG).
  - Ghi thêm: cổng chỉ xét đợt "đã tới hạn" — đợt "Trước giao hàng" có hạn hay không chưa kiểm (ô Sửa đợt). Để lượt 2.
- 11:16 Đội lắp làm tiếp **L3 → L4**. Hỏi phiên chính (người dùng) có cho **bật tạm cổng ở cột Vận chuyển** cho lượt 2 không — chưa đổi gì.
- 11:18 Kế toán bình luận ở **thẻ Lắp đặt #2** báo đội lắp đợt 2 chưa thu (nợ 65 tr) — Kế toán vào được thẻ Lắp đặt #2 (Đội lắp đã thêm làm thành viên ở L1). Tin K2/K3 của PM đã tới phiên Kế toán sau tin này.
- 11:20 Kế toán đã nhờ Sale ghi thu hộ K2/K3 trên #413 (kiểm lại 11:15 vẫn không có nút ghi thu).
- 11:22 Đội lắp báo **L3 + L4 xong**: L3 ghi được "giao không thành", tự giải. L4 tạo được **phân công "thiếu đá" giao Thử Sản Xuất**, nhưng ô **"Loại phát sinh" rỗng, không có loại "Thiếu / sai hàng"** (HUONG-DAN cần loại này) → *gây phiền, gần chặn*. Thẻ #2 ở cột Lắp đặt, sự cố L4 đang mở. Đội lắp **chưa @ Sale / Xưởng** cho L3/L4 → PM nhắc Đội lắp tự bình luận, nhắc Xưởng xem phân công (lần trước phân công chéo từ deal Xưởng không thấy). Đội lắp làm tiếp **L5**.
- 11:25 Sale báo **K2 + K3 xong (làm hộ Kế toán)**: ghi thu 32 tr (đợt 2 thiếu 3 tr); K3: gõ thừa thành **30 tr được nhận, không cảnh báo** (số thu vượt đợt còn lại mà không hỏi — *gây phiền*); **Đảo** bắt lý do, dòng gốc gạch + dòng −30 tr; ghi lại 3 tr → **đã thu 80 tr**. Lệch số: **trang HD-00051 "còn phải thu 70 tr"** (150 − 80, không trừ HD-00052 −40) **≠ deal "còn nợ 30 tr"** (110 − 80) → **lệch công nợ giữa hai chỗ** (*gây phiền*, có thể chặn K6 nếu khách nhìn hoá đơn). Nhờ Kế toán đối chiếu. Chặn việc phía Kế toán: vẫn gốc 1 (Kế toán không tự ghi thu).
- 11:12 (giờ máy) Đội lắp báo **L5**: kéo #2 sang Nghiệm thu bị chặn **vì thiếu quyền "Chốt / thắng"**, không phải vì sự cố L4 → **chặn việc**: vai **"Đội lắp đặt" không có quyền nghiệm thu** (Lắp đặt – Vận chuyển 3/8: Xem, Sửa, Chuyển giai đoạn; không Chốt / thắng, không Huỷ, không Tạo). Đội lắp đã bình luận @Sale / @Sản Xuất cho L3, L4.
- 11:14 **PM thử luật L5 bằng quản trị**: thẻ Lắp đặt #2 (Lắp đặt, Việc 0/1: "[THỬ-V10-LAP] L4 Thiếu 1 tấm đá mặt bếp — làm lại, lắp lần 2" giao Thử Sản Xuất) → bấm bước "Nghiệm thu – bàn giao" → hộp **"Còn việc chưa xong"**: "Còn việc chưa xong trước nghiệm thu: **1 đơn làm lại / xưởng khác chưa xong (#33)**. Ghi lý do (≥ 10 ký tự) để vẫn nghiệm thu" + "Nghiệm thu rồi thì thẻ kết thúc, lần lắp sau không còn thẻ này theo dõi". **Luật L5 chạy đúng** (cảnh báo mềm, bắt lý do). L4 đã sinh **SX #33** (đơn làm lại). PM bấm "Để sau".
- **11:17 cấp quyền tạm thứ 2** (giả định vòng thử, thu hồi cuối vòng): **Thử Lắp Đặt** · Lắp đặt – Vận chuyển · **Chốt / thắng · Mình phụ trách** (vai Đội lắp đặt: không có). Hồ sơ → Quyền truy cập → Thêm / bớt quyền → mở nhóm → bật → Lưu. Khối quyền riêng: "+ Chốt / thắng · Chỉ bản thân". Đội lắp thử lại L5, chưa nghiệm thu; L6 chờ Xưởng xong #33.
- 11:19 Kế toán đối chiếu sau K2+K3: **trang Phải thu 110 / 80 / 30 tr đúng**; **trang HD-00051 ghi còn 70 tr** (không trừ HD-00052) → lệch xác nhận. Không cảnh báo khi gõ thừa số 0. Chặn việc Kế toán vẫn 1 (không ghi thu / đảo). Chờ K6 (sau L6).
- 11:20 Xưởng báo **L4 phía xưởng**: phân công "thiếu đá" của Đội lắp **không hiện** ở Việc của tôi / Quản lý phát sinh; chỉ chuông 11:10 "Bạn có việc mới: L4 Thiếu 1 tấm đá", **bấm không mở đâu** → chặn việc một phần, **cùng gốc với việc Sale giao ở S3** (việc giao chéo từ thẻ khác phân hệ không tới người nhận). Xưởng **tự làm được đơn làm lại**: SX #32 → Thao tác → Đơn phát sinh → **SX #33 "Làm lại tấm đá thiếu"** (lắp lần 2 24/12). Chưa đặt bù vật tư đá. Xưởng đang làm #33 tới Hoàn thành (tin PM 11:18).
- Gốc mới gom: **việc giao chéo phân hệ (CRM → SX, Lắp đặt → SX) không hiện ở "Việc của tôi" người nhận, chuông bấm không mở** — gặp ở S3, X4 (`/giao` Kiểm màu cánh), L4. Mức **chặn việc** (người nhận không có chỗ làm việc được giao).
- 11:22 Đội lắp **L5 lần 2 xong** với quyền tạm: hộp "Còn việc chưa xong… (#33)" bắt lý do ≥ 10 ký tự; bấm Để sau, thẻ ở nguyên Lắp đặt. Luật chạy đúng. *Nhỏ*: hộp chỉ nhắc đơn làm lại #33, **không nhắc việc phân công L4 còn mở** (Việc 0/1 trên thẻ). Chờ #33 xong → L6.
- 11:24 Xưởng báo **SX #33 xong**: tiếp nhận 11:19, chuyển thẳng tới Hoàn thành – đóng gói, không chặn / không hỏi (như #32). #33 do **xưởng tự tạo** (Thao tác → Đơn phát sinh), phân công của Đội lắp không sinh thẻ. *Nhỏ*: nút "Tiếp nhận" lần bấm đầu không ăn (trang tải lại). Giao Đội lắp **L6**.
- 11:27 Đội lắp **L6 xong**: đóng được phân công L4 (chip Chờ → Đang làm → Xong), rồi nghiệm thu #2: **thẻ kết thúc ngay, không hộp chặn, không đòi ảnh / biên bản** → **hở minh chứng nghiệm thu** (*gây phiền*; người dùng đã cho bỏ ảnh nên không chặn vòng, nhưng ghi: nghiệm thu không cần bằng chứng gì). Đội lắp xong 6/6 lượt 1, 2 chặn việc đã gỡ (thẻ không phụ trách; vai thiếu quyền nghiệm thu). Giao Kế toán **K6** (Sale ghi thu hộ đợt cuối 30 tr, xem Lãi gộp).
- 11:29 **P1 (sau L6):** `/projects` (tải ~15 giây) → #413: chặng **"Kế toán · Chờ thu tiền"**, 8/15 việc · 95%, dự báo "Chờ thu tiền · 1 phát sinh · Lắp 22/12", việc tiếp theo **"Báo kế toán thu đợt còn lại"**, người giữ Thử Sale. Đúng chặng. *Nhỏ*: dự báo vẫn ghi "Lắp 22/12" dù lắp lần 2 (SX #33) hẹn 24/12. Khối Giao – lắp: "Cổng chặn 0" (đúng vì cổng tắt).
- 11:30 **P4 (lần 3):** chuông PM, mục "Thông báo" (vẫn phải cuộn qua ~20 dòng Đổi hạn / Xưởng cần xử lý / Quá hạn từ 05/12 của thẻ thử cũ) có các tin #413 **theo giờ, không gom theo dự án**: "Đảo một khoản thu của hoá đơn HD-00051 … Lý do: Gõ thừa số 0" (11:10 — **mới so với vòng 9**: đảo thu có báo chuông), "Thử Sale nhắc bạn … [S3 trả lời PM]" (10:55), "Tạm dừng … Khách hoãn … 2 yêu cầu đã đặt mua — xem lại đơn mua với NCC" (10:50 — tin tốt, nhắc cả đơn mua), "Điều chỉnh giảm …". **Tin gấp không lên đầu** (tin nhắc tên PM nằm sau lead Marketing). → Chuông PM bị trôi tin **còn** (như vòng 8–9).
- 11:32 Người dùng (qua phiên chính) trả lời nguyên văn: **"Cho bật tạm"** — được bật tạm "Cổng giao hàng" ở cột Vận chuyển (Cài đặt Lắp đặt → Bàn giao & đồng bộ) của Phúc Đạt trên dev cho lượt 2; **tắt lại cuối vòng, ghi giờ**. Phiên chính nhắc kiểm mẫu "Ảnh hiện trạng" đã trả lại chưa: **đã trả lại lúc 10:26** (xem trên); kiểm lại lần cuối khi đóng vòng. PM sẽ bật cổng lúc mở lượt 2.
- 11:34 Sale ghi thu hộ **K6** 30 tr (đợt Sau nghiệm thu): **deal còn nợ 0 đ**, nhưng **HD-00051 vẫn "Thu một phần", trang hoá đơn còn 40 tr** (không trừ HD-00052 −40). → Hoá đơn gốc **không bao giờ đóng** sau phát sinh giảm: có thể hiện sai ở Phải thu / "Lắp xong chưa thu đủ" / quá hạn (**ứng viên chặn việc**, chờ Kế toán đối chiếu K6). Chặn việc Sale: 0.
- Kế toán báo **K6 xong**: Phải thu #413 về 0 (không còn trong danh sách); Lãi gộp #413: Doanh thu 110 tr · Mua hàng 35 tr · Đặt xưởng / VC–LĐ / Phát sinh có phí "—" · **Lãi gộp 75 tr "Tạm tính, thiếu 3 nguồn"** (bấm không mở gì; tỷ lệ "—"). Mua hàng tính cả đơn DM-00003 theo giá đặt dù phụ kiện chưa về, 1 MDF lỗi. Kế toán xong 6/6, 1 chặn việc gốc (không lập hoá đơn / ghi thu / đảo).

> **Sửa giờ lần 2:** giờ máy kiểm lúc kết thúc lượt 1 là **11:26**. Các mốc từ "11:19" tới "11:34" ở trên PM ghi trước giờ thật vài phút (ước). Giờ thật lượt 1: **09:51 → 11:26** (~95 phút). Từ đây ghi theo `date`.

## Hết lượt 1 (11:26) — tổng hợp nhanh

28 tình huống bảng HUONG-DAN (P0–P4, S1–S7, X1–X6, L1–L6, K1–K6) đều đã chạy; P2 thay bằng "dọn thành viên giao nhầm" (Sale tự sửa được S4).
Chỗ kẹt mới (gốc) lượt 1 — PM gom:
1. **Ảnh bắt buộc ở cổng chốt deal**, quản trị cũng không vượt được; gỡ phải đổi mẫu + xoá việc (S1).
2. **Kế toán không lập hoá đơn / ghi thu / đảo** trên deal Sale (K1, K2, K3, K6) — như vòng 9.
3. **Sale ↔ Xưởng ↔ Đội lắp không có chỗ trao đổi chung**: Sale không mở thẻ SX, Xưởng không mở deal / thẻ Lắp đặt; **việc giao chéo phân hệ không hiện ở Việc của tôi**, chuông bấm không mở (S3, X4, L4).
4. **Phát sinh giảm không xuống lệnh SX** (không bỏ hạng mục), **không trừ dòng hàng**, **hoá đơn gốc không trừ hoá đơn giảm** (HD-00051 "Thu một phần" mãi) (S3, K5, K6).
5. **Bàn giao Lắp đặt sinh thẻ không phụ trách** → Đội lắp không thấy (L1).
6. **Vai Đội lắp đặt không có quyền nghiệm thu** (L5).
7. **Cổng giao hàng tắt ở mọi cột** của công ty, không cảnh báo (L2).
8. Xưởng đi tới Hoàn thành / bàn giao khi thiếu vật tư, còn hạng mục bỏ, không cảnh báo (X6, SX #32, #33).
9. Nghiệm thu không đòi minh chứng (L6). Loại phát sinh thiếu "Thiếu / sai hàng" (L4).
10. Lãi gộp "Tạm tính" mãi (như vòng 9).
Có chỗ kẹt mới → **chạy lượt 2**.

## Lượt 2 — tình huống mới (rút từ chỗ kẹt lượt 1)

Vẫn trên #413. Lần lắp 2 (tấm đá làm lại, SX #33, hẹn 24/12) là cái cớ cho cổng giao hàng.

| # | Vai | Loại | Tình huống mới | Rút từ |
|---|---|---|---|---|
| P5 | P | LUỒNG | Bật tạm "Cổng giao hàng" ở cột Vận chuyển (người dùng cho), P1 sau mỗi bước | L2 lượt 1 |
| S8 | S | KH | Sau nghiệm thu, khách **thêm kệ gia vị 6 tr**, lắp chung lần 2 (24/12): phát sinh **tăng** có phí, hoá đơn, đợt mới "trước giao lần 2" hạn **hôm nay** — đợt có tự thêm không | S3/K5 (đợt không tự chia) |
| X7 | X | LUỒNG | Bàn giao Lắp đặt **lần 2** từ SX #33 (đá + kệ): chọn được người nhận không, thẻ lắp mới có phụ trách không | L1 (thẻ không phụ trách) |
| L7 | L | KH | Kéo thẻ lắp lần 2 sang Vận chuyển khi đợt 6 tr **chưa thu** → cổng có chặn không, câu chặn nói gì, Đội lắp làm gì tiếp | L2 (cổng tắt) |
| S9 | S | LỖI | Sale (có quyền "Ghi đè cổng giao hàng · Chỉ bản thân") **ghi đè cổng** "khách trả khi lắp" thay vì thu trước: nhật ký, ai được báo | L2 |
| K7 | K | LUỒNG | **Phụ kiện tủ áo giữ lại**: nhận phần phụ kiện còn thiếu của DM-00003, nhập kho không gắn dự án; Lãi gộp #413 có trừ không | S3 phần 2 |
| K8 | K | — | Xem "Việc cần làm" / Phải thu: #413 có bị báo nhầm "còn nợ / chưa thu đủ" vì HD-00051 "Thu một phần" không | K6 |
| L8 | L | LUỒNG | Lắp lần 2, nghiệm thu lần 2 (bỏ ảnh) | — |
| S10 | S | LỖI | Thu đủ xong, Sale **đóng deal** (kéo sang Hoàn thành / bấm "Đóng việc còn mở") **trước khi lắp lần 2 xong**: hệ thống có chặn không, việc nào bị đóng | dải "Thẻ đã kết thúc… Đóng việc còn mở" |

### Lượt 2 — nhật ký

- **11:28 P5: BẬT TẠM "Cổng giao hàng" ở cột "Vận chuyển"** (Cài đặt Lắp đặt – Vận chuyển → Bàn giao & đồng bộ → nút "Cổng giao hàng" dòng Vận chuyển → Lưu, "Đã lưu cờ bàn giao & đồng bộ."). Lời người dùng: "Cho bật tạm". **Phạm vi:** trang ghi "Toàn hệ sinh thái", pipeline "Mặc định" (Phúc Đạt dùng pipeline này) — trang này **không có ô chọn công ty**, nên cờ có thể áp cho mọi công ty dùng pipeline Mặc định trên dev (ghi để người dùng biết). **Tắt lại cuối vòng.**
- 11:31 Sale báo **S8 xong** (chưa ghi thu): phát sinh có phí 6 tr → **tự lập HD-00053** (chưa thu) + **tự sinh việc "Thu tiền phát sinh" giao Nguyễn Quản Trị** (quản trị / PM, **không phải Kế toán**) — **còn** như vòng 8 (C2 "ô thu tiền phát sinh giao PM"). **Đợt không tự thêm** (cảnh báo cam 110 ≠ 116) — Sale thêm tay đợt "Trước giao lần 2" 6 tr hạn hôm nay; công nợ 6 tr. Đã đánh thức Xưởng (X7). 0 chặn việc.
- 11:34 **PM kiểm việc "Thu tiền phát sinh"** trên #413 (tab Công việc → nhóm Phát sinh): tên việc **"Thu tiền phát sinh: Kính có phí — Khách thêm kệ gia vị 6 tr…"** (loại phát sinh "Kính có phí" cho một cái kệ — tên loại sai nghĩa, *nhỏ*), nhãn "Giao cho bạn" (quản trị), hạn 16/12. **Tích ô Xong → việc thành Xong ngay (7/15 → 8/15), không hỏi, dù HD-00053 6 tr "Chưa thu"** → lỗi vòng 8 (C3 "ô thu tiền tự Xong khi chưa thu") **còn**. PM **bỏ tích ngay** (trả về 7/15, ~10 giây). Mức: *gây phiền* (việc nhắc thu tiền mất mà tiền chưa về).
  - Khối deal: HD-00053 "Chưa thu" 6 tr, **Còn nợ 6 tr** — đúng. Dải vàng giờ "Thẻ đã kết thúc, còn **8** việc chưa xong".
- 11:34 Kế toán báo **K8 xong**: Việc cần làm **không báo nhầm** #413 (HD-00051 treo không gây báo sai ở đây); nhưng **nợ 6 tr phát sinh mới (hạn hôm nay) không hiện ở Việc cần làm**, chỉ ở Phải thu (*gây phiền*: đợt tới hạn hôm nay không thành việc của Kế toán). **K7 chặn việc**: giao diện **không cho nhập phụ kiện vào kho chung / bỏ liên kết dự án** (hàng mua cho hạng mục đã bỏ kẹt với dự án); Mua hàng #413 vẫn 35 tr. Lãi gộp #413: doanh thu 116 tr, lãi 81 tr, vẫn Tạm tính. **Gốc mới:** hàng mua cho hạng mục bị bỏ không tách khỏi dự án được.
- 11:36 Xưởng báo **X7**: (1) **không có bàn giao Lắp đặt riêng cho SX #33** — thẻ tự "đi theo thẻ lắp #2" (đã nghiệm thu, kết thúc); Đội lắp thấy ở mục "Đơn làm lại đang chờ" của #2; không chọn được người nhận. (2) **Không thêm được kệ vào #33**; xưởng tạo thẻ mới **SX #34 "Thêm kệ gia vị"** (gốc #33, lắp 24/12). (3) Lệch: #34 báo "Chưa có đơn vị lắp đặt (đơn gốc #33 cũng chưa có)" dù #33 đi theo #2; **kệ 6 tr không có tiền trên thẻ SX**. → Gốc mới: **lắp lần 2 sau khi thẻ lắp đã nghiệm thu không có thẻ lắp mới để theo dõi** (hộp nghiệm thu L5 đã báo trước: "lần lắp sau không còn thẻ này theo dõi"). Giao Đội lắp L7: tìm cách giao lần 2, cổng có chặn chỗ nào.
- 11:39 Đội lắp báo **L7 kẹt, chặn việc**: không có thẻ Lắp đặt nào cho lần 2 — #2 đã nghiệm thu (Đội lắp **không có nút Mở lại / Chuyển giai đoạn** trên thẻ kết thúc), SX #33/#34 không sinh thẻ mới, Lịch lắp tuần 24/12 trống. Thẻ #2 giờ ghi "Đơn làm lại đang chờ (1) … Chưa nên nghiệm thu" (sau khi đã nghiệm thu). Gốc: L6 cho nghiệm thu dù #33 "xưởng xong nhưng chưa lắp" (hộp L5 chỉ đếm đơn chưa xong, đơn xong mà chưa lắp thì lọt).
- 11:39 **PM (quản trị) mở lại thẻ Lắp đặt #2**: bấm bước "Lên lịch giao" trên thẻ đã kết thúc → hộp **"Lý do mở lại thẻ, về giai đoạn Lên lịch giao"** (bắt buộc, ghi vào dòng thời gian) → lý do "[THỬ-V10 lượt 2] Mở lại để giao lắp lần 2: tấm đá làm lại (SX #33) + kệ gia vị (SX #34), lắp 24/12" → Xác nhận. Thẻ về **Lên lịch giao**, Lịch sử 9 → 10. Ngày lấy hàng / lắp vẫn 22/12 (chưa theo 24/12). Có đường mở lại, nhưng **chỉ quản trị** (Đội lắp không thấy). Giao Đội lắp làm lại L7.
- 11:43 Đội lắp báo **L7**: sửa ngày lấy hàng 24/12 bị chặn "sau ngày lắp 22/12" → gửi **Xin dời ngày lắp 24/12** (chờ Sale duyệt). **Kéo #2 sang Vận chuyển ĐƯỢC, cổng KHÔNG chặn** dù đợt 6 tr chưa thu; thẻ ghi **"đã thu đủ các đợt tới hạn"**.
- 11:43 PM kiểm #413 → Báo giá · Hoá đơn → Mở: đợt **"Trước giao lần 2 · hạn 10/12/2026 · 0 đ / 6.000.000 đ"**; Công nợ: hoá đơn 116 tr, đã thu 110 tr, **còn nợ 6 tr**. → Cổng chỉ xét đợt **đã tới hạn**; đợt hạn **hôm nay** chưa tính → cho giao. Đợt "trước giao" mà xét theo **ngày** chứ không theo **việc giao** thì Sale đặt hạn trùng ngày giao là cổng mở (*gây phiền*, hở tiền). Để chắc cổng có chạy: nhờ Sale **lùi hạn đợt về 09/12** + duyệt dời lắp 24/12, rồi Đội lắp kéo lại.
- 11:45 Sale: (1) duyệt dời lắp lần 2 22/12 → 24/12 — hộp "Sẽ thay đổi" ghi **"Lắp đặt #2 hạn 21/12, lấy hàng 22/12"** (không phải 24/12 — số trong hộp duyệt lệch ngày xin, *gây phiền*, cần Đội lắp kiểm ngày thật trên thẻ); bấm Đồng ý, mục biến khỏi chuông. (2) Sửa hạn đợt "Trước giao lần 2" = **09/12** (ô đỏ), chưa thu, nợ 6 tr. Sale đã đánh thức Đội lắp thử lại cổng.
- 11:48 Đội lắp L7 lần 3: lùi #2 về Lên lịch giao (bắt lý do) rồi sang Vận chuyển: **vẫn không chặn** dù đợt 6 tr quá hạn 09/12.
- 11:48 **PM thử lại bằng quản trị**: kiểm cài đặt — cờ "Cổng giao hàng" **vẫn bật** ở cột Vận chuyển; Phúc Đạt "Đang dùng: Mặc định" (đúng pipeline có cờ). Kanban Lắp đặt: kéo #2 về Lên lịch giao → hộp "Lý do lùi về giai đoạn…" (bắt buộc) → xác nhận; kéo chuột sang Vận chuyển **không ăn** (thẻ ở nguyên, không báo); dùng nút **"Chuyển giai đoạn" → Vận chuyển**: thẻ sang ngay, **không hộp chặn, không hộp ghi đè** (quản trị có quyền ghi đè, nếu cổng chạy phải hiện hộp ghi lý do).
  → **KẾT LUẬN L7: cổng giao hàng KHÔNG CHẠY** cho thẻ #413 dù cờ bật và có đợt quá hạn chưa thu (3 lần Đội lắp + 1 lần quản trị). Chưa rõ vì sao (thẻ đã mở lại? deal mang nhãn "Kết thúc"? cổng chỉ đọc đợt "Trước giao hàng" gốc đã thu đủ? đợt thêm tay không gắn hoá đơn?) — PM không đọc mã. Mức: **chặn việc về tiền** (hàng đi khi khách còn nợ, không ai bị chặn). **S9 (Sale ghi đè cổng) không thử được** vì cổng không bật hộp.
  - Ghi thêm: thẻ Kanban ghi "Giao 22/12/2026 · Lắp 24/12/2026" — ngày giao không theo ngày lắp mới (Sale vừa duyệt dời) (*gây phiền*).
- 11:49 Đội lắp **L8 xong**: #2 qua Lắp đặt → Nghiệm thu lần 2 trơn tru, thẻ kết thúc, **không hộp chặn, không đòi ảnh**. **Không kiểm soát nào chạm**: đợt 6 tr quá hạn chưa thu; **kệ SX #34 "chưa có đơn vị lắp đặt"** không gắn vào #2 → nghiệm thu lần 2 không biết còn cái kệ (hộp L5 chỉ đếm đơn gắn với thẻ). → **Gốc mới:** đơn phát sinh tạo từ đơn làm lại (SX #34 gốc #33) không gắn thẻ lắp nào → hàng có thể không ai giao. Đội lắp xong lượt 2 (L7, L8), 1 chặn việc (cổng tiền không chạy).
- 11:50 Sale **S10**: bấm "Hoàn thành" trên deal #413 → **không hộp nào, sang Hoàn thành ngay** dù còn nợ 6 tr và (lúc đó) lắp lần 2 chưa xong → **chặn việc**: đóng deal không kiểm tiền / việc còn mở (đối chiếu: cổng nghiệm thu Lắp đặt có hộp, cổng chốt deal có hộp, cổng Hoàn thành deal không). Hộp "Đóng việc còn mở": **tích sẵn 8 việc** (gồm "Thu tiền phát sinh 6 tr" của quản trị, "Kiểm màu" của xưởng), lý do bắt buộc, nút "Đóng 8 việc" — tích sẵn cả việc thu tiền chưa thu là nguy hiểm (*gây phiền*); Sale bấm Huỷ.
- 11:50 PM quyết **giữ #413 ở Hoàn thành** để xem hậu quả: thêm **K9** (Kế toán còn thấy nợ 6 tr ở Phải thu / Việc cần làm không) và **S11** (Sale ghi thu hộ được trên deal đã Hoàn thành không).
- 11:52 Kế toán **K9**: Phải thu **vẫn thấy #413 nợ 6 tr** nhưng ở cột **"Chưa có hạn"** (đợt đã đặt hạn 09/12, quá hạn — cột hạn không đọc hạn đợt thêm tay, như K1 lượt 1); **Việc cần làm KHÔNG báo** ("Lắp xong chưa thu đủ" 0, không quá hạn) dù deal Hoàn thành, lắp xong, còn nợ → **chặn việc**: khoản nợ sau hoàn thành không thành việc của ai (chỉ thấy nếu tự mở Phải thu). Đã nhờ Sale ghi thu hộ.
- 11:55 Sale **S11**: ghi thu 6 tr trên HD-00053 khi deal **đang Hoàn thành** — **được**, không chặn / cảnh báo; HD-00053 "Đã thu đủ", deal còn nợ 0, việc "Thu tiền phát sinh" **tự Xong** (8/15) — tốt (tự đóng khi thu đủ).

## Hết lượt 2 (11:55)

Chỗ kẹt **mới** lượt 2 (không lặp lượt 1):
1. **Cổng giao hàng bật mà không chạy** cho #413 (đợt quá hạn chưa thu, cả quản trị không gặp hộp) — chặn việc về tiền. Đợt hạn "hôm nay" không tính tới hạn.
2. **Lắp lần 2 sau nghiệm thu không có thẻ**; mở lại thẻ chỉ quản trị làm được (Đội lắp không thấy nút).
3. **Đơn phát sinh tạo từ đơn làm lại (SX #34 kệ) không gắn thẻ lắp** → nghiệm thu lần 2 bỏ sót.
4. **Hàng mua cho hạng mục bỏ không tách khỏi dự án / nhập kho chung** (K7).
5. **Đóng deal (Hoàn thành) không kiểm nợ / việc mở**; hộp "Đóng việc còn mở" tích sẵn cả việc thu tiền.
6. **Nợ còn lại sau Hoàn thành không thành việc của ai** (Việc cần làm không báo, Phải thu để "Chưa có hạn").
Lặp lại (đã có): Kế toán không ghi thu (gốc 1); việc thu tiền phát sinh giao quản trị + Xong khi chưa thu (vòng 8); đợt không tự thêm; hộp duyệt dời lắp ghi ngày lệch.
Có chỗ kẹt mới → **chạy lượt 3 (lượt cuối, giới hạn 3)**.

## Lượt 3 — tình huống mới (rút từ chỗ kẹt lượt 2)

| # | Vai | Loại | Tình huống | Rút từ |
|---|---|---|---|---|
| X8 | X | LUỒNG | Kệ gia vị SX #34 chưa ai giao: Xưởng làm xong #34 và tìm cách bàn giao Lắp đặt cho nó (chọn đơn vị lắp) — có thẻ lắp mới không | L8 (#34 không gắn thẻ) |
| L9 | L | KH | Khách gọi "chưa thấy kệ": Đội lắp tìm kệ ở Kanban / Lịch lắp tuần / Bảng điều phối, giao kệ, nghiệm thu | L8 |
| S12 | S | KH | Khách xin **hoá đơn tổng cuối cùng** (116 tr, đã thu đủ): Sale / Kế toán in / xuất được một hoá đơn đúng không, hay chỉ có HD-00051 "Thu một phần" + HD-00052 + HD-00053 | K6 (HD-00051 treo) |
| P6 | P | — | Sau Hoàn thành: dự án #413 hiện ở đâu trong /projects, kệ #34 còn treo có cảnh báo trên Tổng quan không | S10 |

### Lượt 3 — nhật ký

- 11:56 Giao lượt 3: Xưởng X8, Sale S12 (Kế toán phối hợp), Đội lắp L9 sau X8.
- 11:56 **P6:** `/projects` tìm THỬ-V10: #413 **không biến mất** dù deal đã Hoàn thành — dòng hiện chặng **"Sản xuất · Tiếp nhận lệnh / Đang sản xuất"**, 9/16 việc · 15%, dự báo "Đúng tiến độ · 1 phát sinh · Hoàn thiện 22/12 · Lắp 24/12", việc tiếp theo **"—"**, người giữ Thử Sản Xuất. Ô số: Đang sản xuất 1, Chờ thu tiền 0. → Dự án **sống lại theo SX #34** (kệ) — tốt ở chỗ không mất dấu kệ; nhưng **chặng nhảy ngược** từ "Kế toán · Chờ thu tiền" về "Sản xuất · Tiếp nhận lệnh", % tụt 95% → 15%, "việc tiếp theo" trống, **không có cảnh báo** "deal đã Hoàn thành nhưng còn đơn SX mở" (*gây phiền*). "Cần xử lý hôm nay": trống.
- 11:56 Sale **S12 chặn việc**: giao diện **không có cách ra một hoá đơn tổng 116 tr** — chỉ in / sửa / huỷ từng HD (HD-00051 150 tr "Thu một phần" còn 40 tr; HD-00052 −40 tr; HD-00053 6 tr đủ). Sửa HD-00051 thành 116 tr thì phải huỷ HD-00052/53 → lệch sổ, Sale không làm (đúng). Đã nhờ Kế toán xem phía họ. **Gốc:** phát sinh tăng / giảm tạo hoá đơn rời, không có hoá đơn tổng hợp cuối cho khách (gắn với gốc 4 lượt 1). *Hoá đơn VAT / in cho khách là việc TRÌNH ANH HÙNG (cách ghi sổ).*
- 11:57 Kế toán xác nhận S12: không có hoá đơn tổng; 3 hoá đơn rời in riêng; **HD-00051 in ra "còn 40 tr" (sai — đưa khách là khách tưởng còn nợ)**; không có nút gộp / xuất tổng. Kế toán xong lượt 3. Chặn việc Kế toán cả vòng: 3 gốc (ghi thu / đảo / lập hoá đơn; phụ kiện không vào kho chung; không có hoá đơn tổng).
- 11:57 Xưởng **X8**: #34 tiếp nhận 11:55 → Hoàn thành; **không bàn giao Lắp đặt được**: không có nút bàn giao trên #34, ghi "Chưa có đơn vị lắp đặt (đơn gốc #33 cũng chưa có)", không sinh thẻ lắp, không phụ trách (khác #33 "đi theo #2"). → **chặn việc (một phần)**: kệ làm xong nhưng không có đường tới đội lắp. Xưởng đã đánh thức Đội lắp (L9).
- 11:58 Đội lắp **L9 chặn việc**: kệ SX #34 **không có thẻ Lắp đặt nào** (Kanban chỉ #1 cũ, #2 đã kết thúc), không có trong Hạng mục / "Đơn làm lại đang chờ" của #2 (chỉ #33) → không giao / nghiệm thu được, không trả lời được khách. **Đơn thêm hàng sau khi deal đã qua Lắp đặt không có đường sinh thẻ lắp.**

## Dừng vòng (11:58)

**Lý do dừng: hết 3 lượt** (giới hạn HUONG-DAN). Lượt 3 vẫn sinh chỗ kẹt mới (kệ #34 không tới được đội lắp; không có hoá đơn tổng) — **chưa đạt điều kiện "một lượt không sinh chỗ kẹt mới"**; ghi vào báo cáo là việc cần vòng sau. Đã báo 4 vai dừng, chốt biên bản.

## Trả lại mọi thứ đã đổi (12:01)

- **11:59 TẮT "Cổng giao hàng" cột Vận chuyển** (Bàn giao & đồng bộ → bấm lại nút → Lưu, "Đã lưu cờ bàn giao & đồng bộ."). Cả 5 cột về như lúc đầu vòng (đều tắt). Thời gian bật: 11:28 → 11:59.
- **~12:00 thu hồi quyền tạm Thử Kế Toán**: hộp quyền riêng ghi "Theo vai trò Nhân viên, kèm 8 điều chỉnh riêng · +6 thêm · ↔ 2 đổi phạm vi" (khớp P0) → "Về đúng vai trò" → Lưu → "Không có — đúng theo vai trò."
- **~12:00 thu hồi quyền tạm Thử Lắp Đặt**: "Theo vai trò Đội lắp đặt, kèm 1 điều chỉnh riêng · +1 thêm" → "Về đúng vai trò" → Lưu → "Không có — đúng theo vai trò."
- **Kiểm mẫu "Hình ảnh thực tế"** (Cài đặt CRM → Bộ nhiệm vụ → Phúc Đạt — Deal): trường 6 "Ảnh hiện trạng" **đang Bắt buộc** (đã trả lại 10:26). Mở hộp chỉ để xem, bấm Huỷ.
- Không trả lại (dữ liệu thử, để nguyên): deal #413 ở Hoàn thành, thẻ Lắp đặt #2 đã kết thúc (bị mở lại 1 lần), SX #32/#33/#34, hoá đơn, đơn mua DM-00003 — danh sách ở báo cáo tổng hợp.
