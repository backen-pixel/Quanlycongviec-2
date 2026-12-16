# Ca 4: Lắp xong khách chê sai màu cánh, xưởng và Sale cãi ai chịu phí

Chủ ca: quản đốc xưởng ("Thử Sản Xuất", Nhôm Kính Phúc Đạt). Tham gia: Sale, đội lắp, kế toán. Ngày 03/12/2026, dev, mã `viec/pkmax-bit` 8972969.
Dữ liệu: deal #289 `[THỬ-CA4] Khách màu - 0900000401` (`b2f269c6-93eb-4e48-9701-61fcc24715e5`) → thẻ Sản xuất #10 (`f8fd6d85-a7cc-4c06-8230-753eaec4741e`), lắp 12/12.

## 1. Diễn biến

| Lúc | Ai | Làm gì, trên màn nào | Thấy gì |
|---|---|---|---|
| 10:50 | Sale | Tạo deal, thắng, bàn giao Sản xuất. Ghi chú deal: "Cánh tủ màu TRẮNG SỨ (mã W01), khách chọn tại showroom". Dòng hàng: "Cánh tủ acrylic trắng sứ W01 – 6 cánh". | Thẻ SX #10, phụ trách = Thử Sale (không phải người xưởng). |
| ~10:55 | Xưởng | Mở thẻ SX #10. | Màu **chỉ có trong Mô tả** (chép từ ghi chú deal). Mục "Hạng mục" chỉ có "[THỬ-CA4] Khách màu — hạng mục chính · 1 bộ": **dòng "Cánh tủ acrylic trắng sứ W01" của deal không sang thẻ SX**. Không có ô "màu / mã vật liệu" riêng. |
| ~10:56 | Xưởng | Tiếp nhận; thêm việc "Cắt 6 cánh acrylic theo mẫu Sale gửi (KEM W02)" có checklist "Đối chiếu mã màu với lệnh"; bình luận "Xưởng làm cánh KEM W02 theo ảnh mẫu Sale gửi qua Zalo (ảnh không lưu trên hệ thống)". Chuyển lần lượt tới "Hoàn thành – đóng gói". | Không có gì chặn. Việc cắt cánh **chưa tích xong** mà thẻ vẫn kết thúc được. Mục checklist "đối chiếu mã màu" tích xong mà không có chỗ ghi mã thật đã dùng. |
| (giả định 12/12) | Đội lắp | Lắp xong. Khách chê màu kem. | Dev không có công ty bật Lắp đặt: phần lắp chạy bằng đọc mã / PGlite của vai đội lắp. |
| ~10:58 | Xưởng | Tab Phát sinh → **Phân công phát sinh**: nguồn "Lỗi NV", khối phân công Xưởng, **khối gây lỗi = CRM**, "Làm lại 6 cánh trắng sứ W01 (khách chê màu kem)", mô tả "Xưởng làm theo mẫu Sale gửi Zalo (W02). Lệnh ghi W01. Xưởng cho rằng Sale chốt sai mẫu." | Hiện "Xưởng · Lỗi NV · CRM · Chưa giao người". **Không gắn tiền, không báo ai**, không có chỗ để Sale phản bác trên chính dòng này. |
| ~11:15 | Sale | (Tài khoản "Thử Sale", cùng lệnh của nút giao diện.) Phản bác bằng bình luận @Tất cả trên SX #10 và ghi "Sổ rủi ro" trên deal #289. Ghi phát sinh trên deal: "Không phí" + ảnh hưởng hạn 5 ngày, ghi chú "không tính khách; bên chịu đang tranh cãi". | (1) Sale **không nhận tin nào** khi xưởng ghi "Lỗi NV · CRM"; chỉ thấy vì đang (nhầm) là phụ trách SX #10. (2) Sổ rủi ro của deal **xưởng không xem được**; bình luận @Tất cả của Sale **không tới chuông quản đốc** (quản đốc không phải phụ trách / người tham gia thẻ). (3) Phát sinh trên deal chỉ có Có phí (= hoá đơn cho khách) / Không phí / Giảm tiền: **không có "nội bộ chịu" hay "bên chịu"**; số 3 tr không ghi được ở đâu. (4) Sale có nút "Đơn phát sinh" trên deal nhưng để xưởng tự làm lại vì cho là lỗi thi công. |
| ~11:20 | Xưởng | Tạo đơn làm lại SX #16 `[THỬ-CA4] Làm lại 6 cánh trắng sứ W01` từ thẻ #10 (Thao tác → Đơn phát sinh), ghi chú "Xưởng làm trước, chưa chốt bên chịu". | Đơn #16 mang **ngày lắp cũ 12/12** (đã qua trong kịch bản), không hạn, phụ trách = Thử Sale, chờ tiếp nhận. Không chọn được hạng mục "6 cánh". |
| ~11:10 | Kế toán | Không bấm được trên dev (phiên "Thử Kế Toán" mất; vai Nhân viên không thấy deal #289). Trả lời bằng đọc mã + PGlite. | (1) **Không có chỗ đúng để ghi 3 tr làm lại:** phát sinh có phí trên deal → hoá đơn bán, vào công nợ KHÁCH (sai); phát sinh không phí → không có ô tiền; phát sinh có phí trên thẻ SX → vào chi phí dự án (gần đúng) nhưng sinh "hoá đơn bán" của công ty xưởng không có khách, và quản đốc không tự ghi được (thiếu quyền xem tiền); "Đơn phát sinh" làm lại → không có tiền. (2) "Lỗi NV · CRM" **không vào số liệu tiền nào** (chỉ là nhãn `ps_khoi_loi` trên việc, migration 245; chỉ trang Quản lý phát sinh hiện). (3) **Không có trạng thái "đang tranh chấp", không ai được giao quyền chốt "ai chịu".** Kế toán tạm: không ghi khoản có phí nào, chỉ ghi phát sinh không phí "chờ chốt bên chịu, ước 3 tr". |
| ~11:12 | Đội lắp | Đọc mã + PGlite (dev không có Lắp đặt). | (1) Thẻ Lắp đặt chỉ chép **hạng mục** của thẻ SX, không chép mô tả hay trường của SX; mô tả chỉ có "Khách: tên viết tắt — Địa chỉ lắp" + ghi chú VC. Không ảnh mẫu, không bước "đối chiếu màu trước khi lắp" → đội lắp cánh kem mà không có gì để so. (2) Đơn làm lại bàn giao Lắp đặt **riêng** được (thẻ Lắp đặt thứ 3 của deal) nhưng **ngày lắp là một ô của deal**: hẹn ngày thay cánh phải đổi ngày lắp deal, kéo theo thẻ Lắp đặt lần 1 nếu chưa kết thúc. Công lắp lần 2 chỉ ghi được "phát sinh có phí" trên thẻ Lắp đặt mới (hoá đơn ở công ty lắp, không gắn khách, **không có ô bên chịu**). (3) **Không có trạng thái "khách không nghiệm thu"**: chỉ ghi Sự cố (không ai nhận tin, đội tự xoá được); thẻ kẹt ở cột đang lắp; Tổng quan dự án đếm vào "chờ nghiệm thu", không phân biệt với "khách từ chối". |

## 2. Kết cục thật

**Cự lộn CHƯA giải** (Sale, kế toán, đội lắp đều ghi nhận kết cục này và đồng ý trình anh Hùng người chốt bên chịu). Khách được làm lại (xưởng tự tạo đơn #16, làm trước để khách không chờ), nhưng:
- Ai chịu 3 tr vật tư + công lắp lần 2: **không ai chốt được**. Xưởng ghi "lỗi CRM", Sale ghi "lỗi xưởng" ở hai nơi bên kia không đọc được.
- Số tiền **không ghi được ở đâu** mà không đụng công nợ khách; kế toán để trống, chỉ ghi chú "chờ chốt bên chịu, ước 3 tr".
- Bằng chứng quyết định (ảnh mẫu Zalo) **nằm ngoài hệ thống**.
- Ngoài đời, kết cục sẽ là: người có quyền lớn hơn (giám đốc / anh Hùng) phân xử miệng; hệ thống không lưu được phán quyết đó gắn với phí.

## 3. Chỗ hệ thống giúp được

- Có nơi ghi **khối gây lỗi** (CRM / Xưởng / Lắp đặt) ở "Phân công phát sinh", nguồn "Lỗi NV". Báo cáo vòng trước ghi "không có ô bên gây lỗi" là **chưa đúng**: ô có, nhưng nằm ở khối khác với "Ghi phát sinh" và không gắn tiền.
- Mô tả thẻ SX mang theo ghi chú màu của Sale, nên xưởng có thể đọc được nếu để ý.

## 4. Chỗ không giải quyết được

- **Thiếu thông tin trên lệnh:** dòng hàng của deal (có mã màu) không sang thẻ SX; màu chỉ nằm trong mô tả tự do. Không có trường "màu / mã vật liệu" để xưởng đối chiếu, không có ảnh mẫu đính kèm bắt buộc.
- **Bằng chứng nằm ngoài hệ thống:** ảnh mẫu Sale gửi qua Zalo không có trên thẻ. Ai giữ ảnh người đó thắng.
- **Không chặn kết thúc:** thẻ SX kết thúc được khi việc "cắt cánh" chưa xong; checklist "đối chiếu mã màu" chỉ là tích, không ghi giá trị.
- **Ghi lỗi một chiều:** "Lỗi NV · CRM" không báo Sale, không có ô phản bác, không gắn chi phí, không ai chốt.
- **Thông tin màu không đi tới người cuối:** dòng hàng deal không sang thẻ SX; mô tả thẻ SX không sang thẻ Lắp đặt. Đội lắp chỉ thấy màu nếu ai đó ghi vào quy cách hạng mục. Ba khâu, không khâu nào có bước đối chiếu.
- **Không có trạng thái "khách không nghiệm thu"**; thẻ Lắp đặt kẹt, Tổng quan đếm nhầm vào "chờ nghiệm thu".
- **Ngày lắp là một ô của deal:** không hẹn riêng được ngày thay cánh mà không kéo cả chuỗi.
- **Không có chỗ ghi chi phí làm lại** mà không đụng công nợ khách (kế toán); công lắp lần 2 cũng không có ô bên chịu (đội lắp). Nhãn khối gây lỗi không vào số liệu tiền nào.
- **Không có người phân xử:** không trạng thái "đang tranh chấp", luật chưa nói ai chốt "ai chịu" khi Sale và xưởng cãi nhau.
- Nếu ghi phát sinh có "ảnh hưởng hạn" rồi gia hạn theo phát sinh, hệ thống còn tự ghi bên gây trễ = **Khách** (`HopGiaHanPhatSinh.jsx` dòng 27), tức đổ lỗi cho người duy nhất không có lỗi.

- **Hai bên ghi hai nơi, không ai đọc của ai:** xưởng ghi phân công phát sinh trên thẻ SX; Sale ghi Sổ rủi ro trên deal (xưởng không xem) và bình luận @Tất cả (không tới quản đốc). Không có thông báo nào giữa hai phía về tranh chấp.
- **Đơn làm lại sai ngày:** mang ngày lắp cũ của đơn gốc, không có ngày lắp lần 2 riêng (ngày lắp là một ô của deal).
- **Người phụ trách sai từ đầu:** cả chuỗi tin về thẻ SX đi tới Sale (phụ trách thẻ SX), không tới xưởng.

## 5. Đề xuất

Tất cả là [đề xuất].
1. **Trường "màu / mã vật liệu" và ảnh mẫu** trên dòng hàng deal, đi xuyên deal → thẻ SX → thẻ Lắp đặt. Checklist "đối chiếu mã màu" bắt nhập mã thật đã dùng; khác mã lệnh thì cảnh báo.
2. **Dòng hàng deal sang Hạng mục thẻ SX** (không giá), thay cho "hạng mục chính 1 bộ".
3. **"Tranh chấp" trên phát sinh:** một bản ghi có bên gây ra (khách / xưởng / đội lắp / Sale), số tiền chi phí nội bộ ước tính, trạng thái Đang tranh chấp → Đã chốt; bên bị ghi được báo và trả lời ngay trên đó; cả hai phía cùng xem.
4. **Chi phí nội bộ không sinh hoá đơn bán** (khớp đề xuất của kế toán, ke-toan.md mục 7.3).
5. **Người chốt "ai chịu"**: TRÌNH ANH HÙNG (ví dụ giám đốc công ty bán chốt, có lý do, rồi kế toán ghi theo). Đụng tiền và quyền giữa công ty.
6. **Nút "Khách chưa nghiệm thu"** trên thẻ Lắp đặt: lý do + ảnh, báo Sale + xưởng, thẻ sang "Chờ xử lý" (đề xuất của đội lắp).
7. Đơn làm lại có **ngày lắp lần 2 riêng** và chọn được hạng mục cần làm lại.

## 6. Cách xác nhận

- Xưởng: bấm thật trên dev bằng tài khoản quản đốc (cùng lệnh mà nút giao diện gọi: tiếp nhận, chuyển cột, thêm việc, bình luận, phân công phát sinh, đơn phát sinh). Chuông quản đốc kiểm trên giao diện.
- Sale: bấm thật bằng tài khoản "Thử Sale" (vai Sale kể lại).
- Đội lắp, kế toán: đọc mã + PGlite (dev không có công ty bật Lắp đặt; phiên kế toán mất đăng nhập).

Dữ liệu ca 4 trên dev: deal #289; thẻ SX #10 (kết thúc, có 1 việc, 1 bình luận xưởng, 1 phân công phát sinh "Lỗi NV · CRM"); đơn làm lại SX #16 (`41a8f4f8-4bc9-4162-8bd7-7a05107eb8ce`).
