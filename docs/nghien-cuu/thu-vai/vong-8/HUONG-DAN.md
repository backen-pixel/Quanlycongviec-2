# Vòng 8: năm vai trao đổi qua Bình luận của dự án

Lập 08/12/2026. Người dùng pkmax-bit yêu cầu: "tạo 5 phiên 5 vai trò và tương tác với nhau qua trao đổi của dự án",
để test lại giao diện và chức năng có kết hợp đúng chưa (sau 540–544 và đổi đường dẫn sang tiếng Anh, commit `ba4226c`).

**Câu hỏi chính của vòng:** chỉ dùng tab **Bình luận** của thẻ (deal / Sản xuất / Lắp đặt), **@nhắc tên** và **chuông thông báo**,
năm vai có phối hợp xong 16 tình huống không? Ai bị bỏ sót, tin nào không tới, ai không thấy bình luận của ai?

## Tình huống

Giữ nguyên 16 tình huống của vòng 7: bảng ở `docs/nghien-cuu/thu-vai/vong-7/HUONG-DAN.md` mục "Tình huống" (S1–S4, X1–X4, L1–L4, K1–K4).
Kết quả vòng 7 và các chỗ đã sửa: `vong-7/bao-cao-tong-hop.md`. Vòng này **kiểm lại** từng chỗ đã sửa (542–544) và ghi chỗ nào vẫn hở.

Dữ liệu: dùng chuỗi thẻ có sẵn **deal #305**, **SX #23 / #26 / #27 / #28 / #29**, **LĐ #1**; deal **#368** (S3, K4), **#369** (K3).
Thẻ mới đặt tên `[THỬ-V8-<vai>] …`, khách giả, SĐT 0900000xxx.

## Luật trao đổi (điểm mới của vòng)

- **Mọi nội dung trao đổi giữa các vai đi qua tab Bình luận của thẻ**, có @nhắc đúng người. Không nhắn nội dung qua SendMessage.
- SendMessage giữa các phiên **chỉ dùng để đánh thức**, đúng một câu: `Có bình luận mới ở <thẻ>, xem chuông.`
  Lý do: phiên không tự thức khi có chuông. Phiên được đánh thức phải **tự tìm tin bằng chuông / tab Bình luận** như người thật;
  không thấy tin thì đó là kết quả (ghi "tin không tới").
- Nhờ vai khác: viết bình luận trên thẻ đúng chỗ, @nhắc người đó, rồi đánh thức phiên của họ.
  Trả lời: trả lời trong luồng bình luận đó (nút Trả lời), không mở luồng mới.
- Mỗi lần nhận tin ghi: tin tới bằng gì (chuông / thấy khi mở thẻ / không tới), sau bao lâu, mở chuông có đưa thẳng tới bình luận không.

## Luật chung (như vòng 7)

- **Chỉ thao tác trên giao diện, như người dùng thật**: bấm, gõ, kéo. Không gọi API, không SQL / PGlite, không `fetch` hay JavaScript
  trong trang, không đọc mã để thay cho việc bấm. Giao diện không làm được thì ghi "giao diện không có cách" và mức chặn.
- **Trình duyệt: Claude in Chrome, "Browser 1"** (deviceId `8c5e6c4a-ee31-42b9-b5a3-b82eca865690`). Trước tiên gọi
  `select_browser` với deviceId đó, rồi `tabs_context_mcp` (createIfEmpty), làm trong tab của mình. "Browser 2" đang lỗi nhóm tab.
- **Mỗi vai một địa chỉ:** PM `http://pm.localhost:5174` · Sale `http://sale.localhost:5174` · Xưởng `http://xuong.localhost:5174` ·
  Đội lắp `http://lapdat.localhost:5174` · Kế toán `http://ketoan.localhost:5174`. Không mở `localhost:5174` trần.
- Đăng nhập [pkmax-bit 08/12]: phiên chính đã đăng nhập sẵn cả 5 địa chỉ. Bị đá ra trang đăng nhập thì **tự đăng nhập lại**
  bằng tài khoản của vai mình trong `TAI-KHOAN-THU.local.md` ở gốc repo (PM dùng tài khoản quản trị hệ sinh thái "Nội thất Mẫu").
  Chỉ trên `<vai>.localhost:5174`. Không chép mật khẩu vào biên bản, bình luận hay tin nhắn; không tạo tài khoản, không đổi mật khẩu.
- Máy chủ dev: web cổng 5174, API cổng 4001 (phiên chính đã bật). Máy chủ tắt: dừng, báo PM.
- **Không sửa code, không migration, không commit, không áp gì lên CSDL.** Chỉ ghi biên bản của mình.
- Bắt ảnh / tệp: phiên không chọn được tệp → ghi "cần người dùng", làm tiếp phần khác.
- Không hộp thoại `alert/confirm` của trình duyệt nếu tránh được; nút xoá có hỏi lại thì cẩn thận.

## Biên bản

Mỗi vai ghi `docs/nghien-cuu/thu-vai/vong-8/<vai>.md` (`sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`); PM ghi `ghi-chu-pm.md`
và cuối vòng `bao-cao-tong-hop.md`. Mỗi tình huống một mục, theo 7 điểm của vòng 7 (diễn biến, kết cục, chức năng, hướng dẫn "?",
chỗ chưa giải được kèm vì sao và mức, đề xuất, đã bấm ở đâu), **thêm điểm 8: trao đổi** — bình luận đã viết / nhận, ở thẻ nào,
@nhắc ai, tin tới bằng gì, có ai không thấy.

Xong phần mình: đánh thức PM một câu (số tình huống, số chặn việc).

## Phiên

Đánh thức bằng SendMessage, `to` = mã phiên. Đọc lại mục này trước khi đánh thức ai.

| Vai | Tài khoản | Địa chỉ | Mã phiên |
|---|---|---|---|
| PM | (người dùng đăng nhập) | `pm.localhost:5174` | `local_e8be17b6-f0c8-4653-9fff-e4a8e1db9df5` |
| Sale | Thử Sale | `sale.localhost:5174` | `local_8f02b2a0-e5a9-4bb1-baee-222e3d3e08bf` |
| Quản đốc xưởng | Thử Sản Xuất | `xuong.localhost:5174` | `local_7d0a6045-6831-4050-9f4a-c253a51d5956` (phiên cũ `local_dad8b63e…` hỏng, đừng dùng) |
| Điều phối / đội lắp | Thử Lắp Đặt | `lapdat.localhost:5174` | `local_1c439a91-6341-4520-a586-4a33fd0e0c9a` |
| Kế toán | Thử Kế Toán | `ketoan.localhost:5174` | `local_cd3d0f0a-d64d-46ef-8ac6-075822e0825d` (phiên cũ `local_7c7e5798…` hỏng, đừng dùng) |
