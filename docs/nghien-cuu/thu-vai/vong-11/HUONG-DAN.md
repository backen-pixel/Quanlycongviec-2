# Vòng 11: làm nhầm thì sửa lại được không

Lập 10/12/2026. Người dùng pkmax-bit yêu cầu: "tạo các phiên vai trò với các trường hợp tạo nhầm và xem hệ thống có cách khắc phục không".

**Câu hỏi chính:** mỗi vai tạo nhầm, nhập nhầm, bấm nhầm ở khâu của mình. Có tự sửa lại được trên giao diện không? Nếu không thì phải nhờ ai? Sửa xong có để lại dấu vết (lý do, nhật ký) không, và người liên quan có được báo không?

Thiết lập giống vòng 10 (`../vong-10/HUONG-DAN.md`): cùng vai, tài khoản, địa chỉ, cách trao đổi qua Bình luận, luật chung. Phần dưới đây chỉ ghi chỗ **khác**.

## Phiên và vai

| Vai | Tài khoản | Địa chỉ | Mã |
|---|---|---|---|
| PM – điều phối | quản trị HST "Nội thất Mẫu" (người dùng đã đăng nhập) | `pm.localhost:5174` | P |
| Sale | Thử Sale | `sale.localhost:5174` | S |
| Quản đốc xưởng | Thử Sản Xuất | `xuong.localhost:5174` | X |
| Điều phối / đội lắp | Thử Lắp Đặt | `lapdat.localhost:5174` | L |
| Kế toán (công nợ + kho, mua hàng) | Thử Kế Toán | `ketoan.localhost:5174` | K |

Mã phiên từng vai: PM ghi ở `ghi-chu-pm.md` khi khởi động.

## Dữ liệu

- Mỗi vai dựng thẻ riêng tên `[THỬ-V11-<mã vai>] …`, khách giả, SĐT `0900000111`–`0900000119`. Không đụng thẻ vòng trước, không đụng thẻ thật.
- Tình huống cần thẻ của vai khác (ví dụ xưởng cần thẻ Sale đã bàn giao): nhờ vai đó qua Bình luận, chờ.

## Kết cục — chấm mỗi tình huống một mức

| Mức | Nghĩa |
|---|---|
| **Tự sửa** | Chính vai đó sửa được trên giao diện |
| **Nhờ vai khác** | Vai khác sửa được (ghi vai nào, mất mấy bước) |
| **Chỉ quản trị** | Chỉ quản trị HST làm được |
| **Bế tắc** | Không ai sửa được trên giao diện; phải xoá làm lại hoặc sửa CSDL |

Thêm 3 câu cho mỗi tình huống: dấu vết (lý do, nhật ký, ai sửa)? người liên quan có được báo? dữ liệu đi kèm (vật tư, giá, việc, khách) có đi theo đúng không?

## Tình huống

### Sale (S)
| # | Tình huống nhầm | Kiểm gì |
|---|---|---|
| S1 | Tạo lead trùng khách đã có (cùng SĐT) | Có cảnh báo trùng? gộp được? |
| S2 | Tạo lead nhầm công ty / nhầm khu vực | Chuyển công ty thẻ; khách đi theo thế nào |
| S3 | Giao nhầm người phụ trách deal | Sale tự đổi được không, hay cần quản lý (549) |
| S4 | Báo giá nhầm đơn giá / thiếu hạng mục, đã gửi khách | Sửa, huỷ, lập lại; số báo giá |
| S5 | Bàn giao Sản xuất nhầm xưởng / nhầm phân loại, **xưởng chưa tiếp nhận** | Nút "Đổi xưởng / loại" (295, 522) |
| S6 | Như S5 nhưng **xưởng đã tiếp nhận** | Sale làm gì được; câu nhắc "nhờ xưởng" có đúng không |
| S7 | Nhập nhầm ngày lắp, nhầm đơn vị lắp | Đổi ngày lắp có lý do (416); đổi đơn vị lắp (402) |
| S8 | Hoá đơn lập nhầm số tiền / nhầm đợt | Huỷ hoá đơn (511), lập lại |

### PM (P)
| # | Tình huống nhầm | Kiểm gì |
|---|---|---|
| P1 | Thẻ tạo nhầm hẳn: xoá rồi khôi phục | Ai xoá được, thùng rác ở đâu |
| P2 | Xưởng nhờ chuyển thẻ Sản xuất đã tiếp nhận sang xưởng khác (S6 / X2) | Quản trị chuyển công ty thẻ: vật tư, người phụ trách, trạng thái tiếp nhận sau khi chuyển |
| P3 | Gom các chỗ "Bế tắc" và "Chỉ quản trị" của các vai, xếp theo mức | Viết `bao-cao-tong-hop.md` |

### Xưởng (X)
| # | Tình huống nhầm | Kiểm gì |
|---|---|---|
| X1 | Tiếp nhận nhầm thẻ không phải của xưởng mình | Bỏ tiếp nhận / trả lại Sale được không |
| X2 | Đã tiếp nhận, Sale báo nhầm xưởng | Xưởng tự chuyển sang xưởng khác được không |
| X3 | Đã tiếp nhận, Sale báo nhầm phân loại | Sửa trường "Phân loại": cột, bộ việc, thẻ Lắp đặt có theo? Sale có được báo? |
| X4 | Tạo yêu cầu vật tư nhầm / trùng | Sửa, huỷ yêu cầu |
| X5 | Đánh xong việc nhầm; kéo thẻ nhầm cột | Mở lại việc, lùi cột |
| X6 | Tạo đơn làm lại nhầm | Huỷ đơn làm lại |

### Điều phối / đội lắp (L)
| # | Tình huống nhầm | Kiểm gì |
|---|---|---|
| L1 | Giao nhầm đội lắp | Đổi đội; đội cũ / mới được báo |
| L2 | Đặt nhầm ngày / giờ lấy hàng | Đổi lịch đã hẹn cần lý do (470) |
| L3 | Bấm "giao xong" / nghiệm thu nhầm | Mở lại được không, tiền có bị tính sai |
| L4 | Ghi sự cố nhầm thẻ | Sửa, xoá sự cố |

### Kế toán (K)
| # | Tình huống nhầm | Kiểm gì |
|---|---|---|
| K1 | Ghi phiếu thu nhầm số tiền / nhầm deal / nhầm đợt | Huỷ, đảo phiếu; công nợ về đúng |
| K2 | Phiếu nhận hàng nhầm số lượng | Sửa, đảo phiếu nhận; tồn kho về đúng |
| K3 | Đơn mua nhầm nhà cung cấp / nhầm giá | Sửa, huỷ đơn mua |
| K4 | Đóng đơn mua còn thiếu nhầm (562) | Mở lại đơn |

## Biên bản

Như vòng 10: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`, PM ghi `ghi-chu-pm.md` và `bao-cao-tong-hop.md`. Mỗi tình huống: diễn biến · **mức kết cục** · dấu vết · ai được báo · dữ liệu đi kèm · chỗ chưa giải được và mức (chặn việc / gây phiền / nhỏ) · đề xuất.

Chạy một lượt là đủ. Nếu lượt 1 sinh chỗ nhầm mới đáng thử thì PM giao thêm một lượt, tối đa 2 lượt.

## Lưu ý trong lúc chạy

Một phiên khác đang sửa S6 / X2 / X3 (xưởng đã tiếp nhận thì không tự đổi xưởng hay loại được). Bản sửa **chưa áp lên CSDL dev**, nên các vai cứ ghi theo hành vi hiện tại. Nếu thấy thêm nút "Đổi xưởng / loại" trên thẻ Sản xuất thì ghi lại là bản sửa đang làm dở, đừng tính vào kết quả.
