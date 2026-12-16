# Vòng 13 — Đối tác (D) · quản trị công ty Đối Tác A, HST "Đối tác"

Claude in Chrome ("Browser 1", tab riêng), chỉ bấm giao diện. Ngày 12/12/2026, giờ theo máy. Địa chỉ `doitac.localhost:5174`.
Tài khoản: dòng "Quản trị công ty — HST Đối tác" trong `TAI-KHOAN-THU.local.md` (không chép mật khẩu).

## D0 — Đăng nhập · L1 · vai Quản trị công ty Đối Tác A

**Diễn biến**
1. Mở `http://doitac.localhost:5174` → tự chuyển `/login?next=/dashboard` (địa chỉ mới, chưa đăng nhập, đúng như dự kiến).
2. Gõ email + mật khẩu của tài khoản Đối tác → Enter.
3. Hộp đỏ trên form: **"Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị"**. Ở lại trang đăng nhập.
   Câu báo cho thấy email/mật khẩu đúng (qua được bước xác thực), nhưng tài khoản không có hồ sơ nhân viên nào.

**Kết cục:** Không thử được — **chặn việc** (môi trường / dữ liệu thử): cả D1–D6 phụ thuộc đăng nhập.
**Chức năng dùng tới:** trang Đăng nhập.
**Hướng dẫn "?":** không có ở trang đăng nhập.
**Chỗ chưa giải được:** tài khoản thử HST Đối tác mất (hoặc chưa từng có) liên kết hồ sơ nhân viên trên CSDL dev — *chặn việc*. Vai không tự gỡ được (không được tạo tài khoản, không đổi quyền).
**Đề xuất:** PM / người dùng gắn lại hồ sơ nhân viên Đối Tác A cho tài khoản này (Nhân sự → hồ sơ → Tài khoản đăng nhập ở HST Đối tác), hoặc cho biết tài khoản khác. Câu báo đúng ý, dễ hiểu; có thể thêm "liên hệ quản trị **công ty của bạn**".
**Trao đổi:** đánh thức PM bằng tin nhắn (một câu hỏi, luật phiên con khi bị chặn).

**Bổ sung (sau tin PM):** PM không gắn được hồ sơ, vì việc đó cần quản trị HST Đối tác hoặc sửa CSDL, cả hai đều ngoài luật vòng. PM đổi hướng: dùng tài khoản "Nhân viên — Nội Thất Mẫu" trên `doitac.localhost:5174`, chỉ chạy D1 và D6.

## D0b — Đăng nhập bằng tài khoản "Nhân viên — Nội Thất Mẫu" · L1

**Diễn biến**
1. Ở trang đăng nhập, gõ email và mật khẩu tài khoản Nhân viên rồi bấm Đăng nhập. Câu báo đỏ vẫn hiện nguyên.
2. Nghi câu báo cũ còn sót lại, nên tải lại `/login` và gõ lại. Lần này báo "Email hoặc mật khẩu không đúng", vì email bị dính chữ "a" ở đầu (phím Ctrl+A gõ thành chữ, lỗi thao tác của vai). Sửa lại ô email cho đúng rồi bấm Đăng nhập.
3. Lại báo **"Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị"**, giống tài khoản Đối tác.
4. Phiên Nhân sự (`nhan-su.md`, dòng 8–11) cũng ghi cả hai tài khoản HST "Nội thất Mẫu" bị câu báo này. Như vậy **không còn tài khoản thử nào ngoài HST Phúc Đạt đăng nhập được** trên CSDL dev.

**Kết cục:** Không thử được, **chặn việc** (dữ liệu dev). Không sửa gì trên hồ sơ của tài khoản này.
**Chức năng dùng tới:** trang Đăng nhập.
**Hướng dẫn "?":** không có.
**Chỗ chưa giải được:** cả ba tài khoản thử ngoài Phúc Đạt (Quản trị Đối tác, Nhân sự Mẫu, Nhân viên Mẫu) đều mất liên kết hồ sơ nhân viên. Vòng 13 vì thế không kiểm được cách ly giữa các hệ sinh thái (D1, D6, H8). Mức: **chặn việc** với câu hỏi cách ly.
**Đề xuất:**
- **Cấp lại một tài khoản thử ở HST khác để thử cách ly** (đề xuất chung PM chốt).
- Người dùng (pkmax-bit), bằng tài khoản quản trị có quyền ở HST Đối tác và HST Mẫu, gắn lại hồ sơ nhân viên cho ba tài khoản này, rồi chạy lại D1–D6 và H8 thành một lượt riêng.
- Cũng nên xem vì sao cả ba cùng mất liên kết một lúc (có thể do dọn dữ liệu hoặc một migration gần đây). Đây là việc dev, ngoài vòng.
**Trao đổi:** tin của PM tới bằng tin nhắn giữa phiên. Trả lời PM bằng một tin nhắn.

## D1 — Dò dữ liệu HST Phúc Đạt · L1
**Diễn biến:** không vào được hệ thống (D0, D0b). **Kết cục:** Không thử được, **chặn việc**. Chỗ chưa giải được: không có tài khoản HST khác đăng nhập được, nên chưa biết có lộ dữ liệu hay không. Kết luận "cách ly" của vòng này **để trống**, không được hiểu là đạt.

## D2 — Cấu hình công ty, mẫu in báo giá · L1
**Không thử được**, mức **gây phiền** (thiếu dữ liệu dev). Tài khoản quản trị Đối tác chưa gắn hồ sơ nhân viên. Nguyên văn câu báo khi đăng nhập: "Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị".

## D3 — Pipeline, bộ nhiệm vụ ngành Rèm cửa · L1
**Không thử được**, mức **gây phiền**, cùng lý do D2.

## D4 — Vai trò `[THỬ-V13-D] Sale rèm` · L1
**Không thử được**, mức **gây phiền**, cùng lý do D2. Không có vai trò nào được tạo.

## D5 — Đơn ngành Rèm, từ lead tới chốt · L1
**Không thử được**, mức **gây phiền**, cùng lý do D2. Không có thẻ nào được tạo.

## D6 — Mở URL thẻ V13 của Phúc Đạt · L1
**Không thử được**, **chặn việc**: không có phiên đăng nhập ở HST khác để dán URL. Nếu PM vẫn gửi URL thì chỉ thấy trang đăng nhập, và điều đó không chứng minh được gì về cách ly.

## Bảng tổng

| # | Tình huống | Kết cục | Mức |
|---|---|---|---|
| D0 | Đăng nhập Quản trị Đối tác | Không thử được | chặn việc (dữ liệu dev) |
| D0b | Đăng nhập Nhân viên Mẫu (PM đổi hướng) | Không thử được | chặn việc (dữ liệu dev) |
| D1 | Dò dữ liệu Phúc Đạt | Không thử được | chặn việc |
| D2 | Cấu hình công ty | Không thử được | gây phiền |
| D3 | Pipeline, bộ việc Rèm | Không thử được | gây phiền |
| D4 | Vai trò Sale rèm | Không thử được | gây phiền |
| D5 | Đơn Rèm tới chốt | Không thử được | gây phiền |
| D6 | Mở URL thẻ Phúc Đạt | Không thử được | chặn việc |

Tổng: 8 mục; 0 Đạt, 0 Lỗi, 8 Không thử được; 4 chặn việc, 4 gây phiền. Không tạo hay sửa gì trên hệ thống.

## 3 chỗ nặng nhất
1. Không còn tài khoản thử nào ngoài HST Phúc Đạt đăng nhập được. Cả ba báo "chưa được gắn hồ sơ nhân viên", nên vòng 13 **không kiểm được cách ly dữ liệu giữa hệ sinh thái**.
2. Muốn gỡ thì cần quản trị của chính HST đó hoặc sửa CSDL. PM (quản trị HST Phúc Đạt) không tự gỡ được, nên vòng thử bị kẹt đến khi người dùng ra tay.
3. Câu báo đúng ý nhưng không nói ai là "quản trị" cần liên hệ. Người dùng thật ở HST khác sẽ không biết hỏi ai (nhỏ).
