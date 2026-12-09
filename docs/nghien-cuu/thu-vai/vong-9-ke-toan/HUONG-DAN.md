# Vòng 9: thử vai Kế toán (sau 560–562)

Lập 09/12/2026. Người dùng pkmax-bit yêu cầu: "tạo các phiên với các vai trò kế toán và các tình huống ở Chrome".
Mục đích: kiểm phần mới trên PR #29 bằng tay người dùng thật:
- 560 đảo khoản thu thay cho xoá;
- 561 trang Kế toán (`/ke-toan`): Việc cần làm, Phải thu theo tuổi nợ, Lãi gộp dự án;
- 562 Mua hàng: phiếu nhận có số lỗi, đóng đơn còn thiếu, xuất kho chặn thẻ đã kết thúc.

Kiểm lại luôn các chặn Kế toán của vòng 8 (`vong-8/ke-toan.md`): C1 kế toán không thấy tiền, K3 xoá khoản thu không để dấu vết, K4 quên xuất hoá đơn.

**Câu hỏi chính:** kế toán công nợ và kế toán kho có tự làm xong việc hằng ngày trên trang mới không, hay vẫn phải nhờ Sale / quản trị làm thay?

## Phiên và vai

| Vai | Tài khoản | Địa chỉ | Mã phiên |
|---|---|---|---|
| PM – Kế toán trưởng | quản trị HST "Nội thất Mẫu" (người dùng đã đăng nhập) | `pm.localhost:5174` | `local_40fcdc12-adc1-4f5b-a25a-be40d12ddd81` |
| Kế toán công nợ | Thử Kế Toán | `ketoan.localhost:5174` | `local_80571e91-1c6f-45d0-b9ec-aa3f78ac5d46` |
| Kế toán kho – thu mua | Thử Kế Toán (cùng tài khoản, tab riêng) | `ketoan.localhost:5174` | `local_bd2f21f3-ccae-4c7a-9f68-c5f5f0b7b03c` |
| Sale | Thử Sale | `sale.localhost:5174` | `local_3f665ec2-c698-438f-b1a0-67dc475a03b9` |
| Quản đốc xưởng | Thử Sản Xuất | `xuong.localhost:5174` | `local_3913fe46-e56a-41b7-bcaa-dfbc58ad6035` |

Hai phiên kế toán dùng chung một tài khoản, nên chuông của họ là một. Tin nào thuộc việc ai thì người đó xử lý; tin lẫn thì ghi lại, đó cũng là kết quả (công ty nhỏ thường một người làm cả hai việc).

## Bước 0: quyền (PM làm trước)

Vòng 8 thấy Thử Kế Toán (vai Nhân viên) không thấy tiền của deal (C1). Vai Kế toán thật là câu **TRÌNH ANH HÙNG** (2.3, C-01), chưa chốt.
1. Ghi lại trước: Thử Kế Toán mở `/ke-toan`, `/purchasing`, `/inventory`, hoá đơn của deal thử thấy gì.
2. Rồi PM **cấp tạm** cho Thử Kế Toán qua giao diện Phân quyền (không SQL), ở công ty Phúc Đạt, đúng phần cần cho vòng:
   - xem giá trị tiền và ghi thu (chốt tiền) của CRM;
   - xem / tạo / duyệt thu mua;
   - nhập xuất kho.

   Ghi rõ cấp gì, ở màn nào, mất mấy bước. Đây là **giả định của vòng thử, chờ anh Hùng chốt vai Kế toán**, không phải quyết định.
3. Cuối vòng PM thu hồi đúng các quyền đã cấp và ghi lại.
4. Giao diện không cấp được thì ghi "giao diện không có cách", vòng chạy tiếp với quyền hiện có.

## Tình huống

Mức ghi: **chặn việc** (không làm xong được) · **gây phiền** (xong nhưng vòng vo / dễ sai) · **nhỏ**.

### Kế toán công nợ (C)

| # | Tình huống | Kiểm gì | Phối hợp |
|---|---|---|---|
| C1 | Sáng thứ Hai mở Kế toán → Việc cần làm. Chọn đợt quá hạn lâu nhất của một deal thử, nhờ Sale nhắc khách | Số trên trang khớp tab tiền của deal; bấm deal mở đúng thẻ; nhờ qua Bình luận @Sale | Sale |
| C2 | Khách deal thử chuyển **thiếu 2 tr** đợt 2, xin nợ tới lúc lắp (K1 lại) | Tự ghi thu được không; Phải thu đổi đúng cột tuổi nợ; ai được nhắc khi quá hạn | Sale |
| C3 | Ghi thu **nhầm deal** (deal thử A thay vì B), phát hiện sau (K3 lại) | Nút Đảo, lý do; dòng gốc gạch ngang "Đã đảo"; ghi lại đúng deal; Sale deal A được báo; Phải thu hai deal đúng | Sale |
| C4 | Phải thu có dòng **"(trả dư)"** | Hiểu được không; giao diện có cách hoàn tiền / trừ hoá đơn sau không | PM |
| C5 | **Quên xuất hoá đơn** deal đã chốt (K4 lại) | Tìm ở Việc cần làm → Deal đã chốt chưa có hoá đơn; tự lập hoá đơn được không | Sale |
| C6 | Hoá đơn lập nhầm **đã có khoản thu**, cần huỷ | Phải đảo thu trước rồi mới huỷ; câu báo có chỉ đường không | — |

### Kế toán kho – thu mua (M)

| # | Tình huống | Kiểm gì | Phối hợp |
|---|---|---|---|
| M1 | Xưởng gửi yêu cầu vật tư cho thẻ SX thử. Lập đơn mua, gửi NCC thử | Tab Yêu cầu chờ mua → Lập đơn mua → Gửi NCC | Xưởng |
| M2 | NCC giao lần 1: **thiếu**, và **2 cái lỗi** | Phiếu nhận: ngày nhận, số phiếu NCC, Số đạt / Số lỗi, ghi chú bắt buộc khi có lỗi; Kho chỉ cộng số đạt; Lịch sử nhận hàng; cột Thiếu | Xưởng |
| M3 | NCC báo **hết hàng** phần còn lại | Đóng đơn còn thiếu có lý do; phần thiếu quay về Yêu cầu chờ mua; xưởng được báo; đơn đóng không nhận thêm được | Xưởng, PM |
| M4 | Xuất kho cho thẻ SX **đã kết thúc** | Bị chặn, câu báo rõ; thẻ đang làm thì xuất được | Xưởng |
| M5 | Gõ nhầm: ngày nhận **sau hôm nay**, hoặc nhận **quá số đặt** | Bị chặn, câu báo rõ, không mất phần đã gõ | — |

### PM – Kế toán trưởng (P)

| # | Tình huống | Kiểm gì |
|---|---|---|
| P1 | Bước 0 (quyền) và mở đầu vòng | Như mục Bước 0 |
| P2 | Xem **Lãi gộp dự án**: dự án nào tạm tính, thiếu nguồn gì; hỏi xưởng giá đặt xưởng qua Bình luận | Hiểu "Tạm tính" / dấu "—" không; có đường đi bổ sung chi phí không |
| P3 | **Phải thu theo khách**, lọc phụ trách; so với Tổng quan dự án | Số khớp; xuất được danh sách không (chưa có thì ghi) |
| P4 | Duyệt đóng đơn mua nếu kế toán kho không có quyền duyệt | Ai được đóng; đường nhờ duyệt |

### Sale (S) và Xưởng (X): vai phối hợp

- Sale: nhận nhắc nợ (C1), nhận tin đảo khoản thu (C3, thấy gì, có hiểu không), trả lời trong luồng; có deal thử đã chốt chưa hoá đơn cho C5 (chốt mới cần bắt ảnh → ghi "cần người dùng").
- Xưởng: tạo yêu cầu vật tư trên thẻ SX thử (M1); nhận tin hàng về một phần / hàng lỗi (M2), đóng đơn còn thiếu (M3); có thẻ SX thử đã kết thúc cho M4.

## Dữ liệu

- Chỉ ghi lên thẻ thử: chuỗi thẻ các vòng trước (deal **#305**, **#368**, **#369**; SX **#23 / #26 / #28 / #29 / #30 / #31**; LĐ **#1**) hoặc thẻ mới tên `[THỬ-V9-<vai>] …`, khách giả, SĐT `0900000xxx`.
- NCC mới tên `[THỬ-V9] …`. Kho: dùng kho có sẵn của Phúc Đạt, hoặc tạo `[THỬ-V9] Kho thử`.
- **Không ghi thu, không lập / huỷ hoá đơn, không đổi gì trên deal khác** (dữ liệu dev trông như thật). Chỉ xem.
- Không gửi tin cho người thật; @nhắc chỉ các tài khoản Thử và quản trị.

## Luật trao đổi (như vòng 8)

- Mọi nội dung giữa các vai đi qua **tab Bình luận** của thẻ (hoặc đơn mua nếu có chỗ), @nhắc đúng người.
- SendMessage giữa phiên **chỉ để đánh thức**, đúng một câu: `Có bình luận mới ở <thẻ>, xem chuông.` Không thấy tin thì ghi "tin không tới".
- Mỗi lần nhận tin ghi: tới bằng gì (chuông / thấy khi mở thẻ / không tới), sau bao lâu, bấm chuông có mở đúng chỗ không.

## Luật chung

- **Chỉ thao tác trên giao diện như người dùng thật**: bấm, gõ, kéo. Không gọi API, không SQL / PGlite, không `fetch` hay JavaScript trong trang, không đọc mã thay cho bấm. Giao diện không làm được thì ghi "giao diện không có cách" kèm mức.
- **Trình duyệt: Claude in Chrome.** Nạp công cụ Chrome một lần (ToolSearch), `list_connected_browsers`, chọn "Browser 1" nếu có (vòng 8 dùng deviceId `8c5e6c4a-ee31-42b9-b5a3-b82eca865690`), rồi `tabs_context_mcp` và làm trong **tab mới của mình**. Không đóng tab của phiên khác.
- Mỗi vai đúng địa chỉ của mình. Không mở `localhost:5174` trần.
- **Đăng nhập:** các địa chỉ thường đã đăng nhập sẵn từ vòng 8. Bị đá ra trang đăng nhập: pkmax-bit đã cho (08/12) tự đăng nhập lại bằng tài khoản vai mình trong `TAI-KHOAN-THU.local.md` ở gốc repo, chỉ trên `<vai>.localhost:5174`. Luật an toàn của phiên không cho thì dừng, báo PM để người dùng đăng nhập. Không chép mật khẩu vào biên bản, bình luận, tin nhắn; không tạo tài khoản, không đổi mật khẩu.
- Máy chủ dev: web cổng **5174**, API cổng **4001** (phiên chính đã bật). Máy chủ tắt hoặc quá tải lâu: dừng, báo PM.
- **Không sửa code, không migration, không commit, không áp gì lên CSDL.** Chỉ ghi biên bản của mình.
- Chọn tệp / bắt ảnh: phiên không chọn được tệp → ghi "cần người dùng", làm tiếp phần khác.
- Tránh hộp thoại `alert/confirm` của trình duyệt nếu được; nút huỷ / đảo có hỏi lại thì đọc kỹ trước khi bấm.

## Biên bản

Mỗi vai ghi một file trong thư mục này: `ke-toan-cong-no.md`, `ke-toan-kho.md`, `sale.md`, `xuong.md`; PM ghi `ghi-chu-pm.md` và cuối vòng `bao-cao-tong-hop.md`.
Mỗi tình huống một mục, 8 điểm:
1. diễn biến (đã bấm ở đâu, theo thứ tự);
2. kết cục;
3. chức năng dùng tới;
4. hướng dẫn "?" của trang có giúp không;
5. chỗ chưa giải được, vì sao, mức;
6. đề xuất (đổi cách hiển thị so với cũ thì kèm phương án giữ như cũ);
7. số liệu đối chiếu (số trên trang Kế toán so với tab tiền của deal / Tổng quan dự án);
8. trao đổi: bình luận đã viết / nhận, ở thẻ nào, @ai, tới bằng gì.

Xong phần mình: đánh thức PM một câu (số tình huống xong, số chặn việc). PM gom thành `bao-cao-tong-hop.md`: bảng kết cục từng tình huống, các gốc chặn, chặn nào đã hết so với vòng 8, việc nào phải **TRÌNH ANH HÙNG**.
