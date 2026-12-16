# Vòng 10: mọi vai cùng làm một dự án, chạy tới khi hết tình huống mới

Lập 10/12/2026. Người dùng pkmax-bit yêu cầu: "cho chạy chrome tất cả các vai trò cùng làm 1 dự án với nhiều tình huống cho từng vai trò khác nhau và chạy thật nhiều cho đến khi không còn tình huống nào".

**Câu hỏi chính:** một dự án mới, đi từ lead tới thu đủ tiền, gặp khách đổi ý và người làm sai ở mọi khâu — các vai có tự giải quyết được bằng hệ thống hiện có (tới 564) không, và chỗ nào còn kẹt?

Khác các vòng trước: **một dự án duy nhất** đi trọn luồng chuẩn 14 bước (tài liệu "Luồng chuẩn một dự án QLCV-2"), mọi tình huống đều xảy ra trên chính dự án đó, nên vai này làm sai thì vai sau gánh hậu quả thật.

## Phiên và vai

| Vai | Tài khoản | Địa chỉ | Mã |
|---|---|---|---|
| PM – điều phối | quản trị HST "Nội thất Mẫu" (người dùng đã đăng nhập) | `pm.localhost:5174` | P |
| Sale | Thử Sale | `sale.localhost:5174` | S |
| Quản đốc xưởng | Thử Sản Xuất | `xuong.localhost:5174` | X |
| Điều phối / đội lắp | Thử Lắp Đặt | `lapdat.localhost:5174` | L |
| Kế toán (công nợ + kho, mua hàng) | Thử Kế Toán | `ketoan.localhost:5174` | K |

Mã phiên của từng vai ghi ở `ghi-chu-pm.md` khi khởi động.

## Dự án chung

Sale dựng ở bước S1, xong ghi mã thẻ vào bình luận deal và đánh thức mọi vai:
- **Deal** `[THỬ-V10] Bếp chữ U + tủ áo — anh Thử Mười`, khách giả, SĐT `0900000110`, công ty Nhôm Kính Phúc Đạt.
- Báo giá ~150 tr, 3 đợt: cọc 30% · trước giao 50% · sau nghiệm thu 20%. Có hạng mục phụ kiện và đá (để máy tự sinh yêu cầu mua).
- Đi trọn: Lead → Deal → chốt → hoá đơn, cọc → bàn giao Sản xuất → xưởng → vật tư → bàn giao Lắp đặt → cổng giao hàng → lắp → nghiệm thu → thu đủ.
- Bước cần **ảnh / tệp** (bắt ảnh hiện trạng, minh chứng nghiệm thu): phiên không chọn được tệp → ghi "cần người dùng", nhắn PM; PM báo người dùng gắn ảnh rồi chạy tiếp. Không lách bằng cách xoá việc.

## Tình huống

Ký hiệu: **KH** = khách gây ra · **LỖI** = chính vai đó làm sai · **LUỒNG** = bước chuẩn. Mỗi vai làm theo thứ tự, chờ vai trước khi tình huống cần.

### PM (P)
| # | Loại | Tình huống | Kiểm gì |
|---|---|---|---|
| P0 | LUỒNG | Cấp quyền tạm cho Thử Kế Toán như vòng 9 (xem tiền · toàn công ty, Thu mua – Kho đủ bộ) qua hồ sơ → Quyền truy cập. Ghi giờ, quyền | Như vòng 9; **thu hồi cuối vòng** |
| P1 | LUỒNG | Mỗi khi một vai báo xong một bước: mở `/projects` → Cần xử lý hôm nay, chặng của dự án, tab Điều khiển | Dự án hiện đúng chặng; việc gấp đúng |
| P2 | LỖI | Sale giao nhầm phụ trách (S4): PM đổi lại | Đổi phụ trách cần quản lý (549) |
| P3 | KH | Xưởng xin dời ngày lắp (X5): PM duyệt / từ chối ở chuông hoặc `/projects/deadlines` | Ai thấy đề nghị, bên gây trễ |
| P4 | — | Theo dõi chuông dự án: tin có gom đúng dự án, tin gấp có lên đầu không | Chuông PM bị trôi tin (vòng 9) còn không |

### Sale (S)
| # | Loại | Tình huống | Phối hợp |
|---|---|---|---|
| S1 | LUỒNG | Tạo lead → tư vấn (lịch hẹn, địa chỉ lắp) → sang Deal → báo giá có hạng mục theo quy cách (563) → đợt TT → lập đơn → chốt | K, P |
| S2 | LUỒNG | Bàn giao Sản xuất: chọn xưởng, ngày lắp hẹn khách | X |
| S3 | KH | Khách xin **bớt tủ áo** sau khi đã cọc: phát sinh giảm tiền | K, X |
| S4 | LỖI | Giao nhầm phụ trách một việc cho người khác, rồi muốn sửa | P |
| S5 | KH | Khách **hoãn 10 ngày** khi xưởng đang làm: tạm dừng lệnh, rồi mở lại | X, L |
| S6 | LỖI | Dùng lệnh `/giao` trong bình luận giao việc cho xưởng; gõ sai người | X |
| S7 | KH | Khách gọi hỏi "khi nào lắp?": tìm câu trả lời trên hệ thống, trả lời khách | X, L |

### Xưởng (X)
| # | Loại | Tình huống | Phối hợp |
|---|---|---|---|
| X1 | LUỒNG | Tiếp nhận lệnh, xếp vào Kế hoạch sản xuất, nhập sức làm | S |
| X2 | LUỒNG | Yêu cầu vật tư (thêm vào phần máy tự sinh từ báo giá) | K |
| X3 | LỖI | **Kéo nhầm cột** (bỏ qua Kiểm tra chất lượng), rồi lùi lại | S |
| X4 | KH | Khách đổi màu cánh (qua Sale) khi đã cắt: ô phát sinh của xưởng, đơn phát sinh SX | S |
| X5 | — | Không kịp ngày: **xin dời ngày lắp** | S, P |
| X6 | LUỒNG | Bàn giao Lắp đặt: đơn vị lắp, ngày giao, giờ lấy hàng | L |

### Điều phối / đội lắp (L)
| # | Loại | Tình huống | Phối hợp |
|---|---|---|---|
| L1 | LUỒNG | Tiếp nhận, giao đội, xem Lịch lắp tuần / Bảng điều phối | X |
| L2 | — | Kéo sang cột Vận chuyển khi **đợt 2 chưa thu đủ**: cổng chặn; nhờ kế toán | K, S |
| L3 | KH | Tới nơi **khách vắng nhà**: giao không thành, hẹn lại | S |
| L4 | KH | Lắp thấy **thiếu 1 tấm đá**: báo sự cố "Thiếu / sai hàng", đơn làm lại, ngày lắp lần 2 | X, S |
| L5 | LỖI | Kéo sang Nghiệm thu khi **sự cố còn mở** | S, X |
| L6 | LUỒNG | Nghiệm thu (ảnh, biên bản: cần người dùng) | S |

### Kế toán (K)
| # | Loại | Tình huống | Phối hợp |
|---|---|---|---|
| K1 | LUỒNG | Lập hoá đơn, ghi thu cọc 30% | S |
| K2 | KH | Khách chuyển **thiếu 3 tr** đợt 2 trước ngày giao | S, L |
| K3 | LỖI | Ghi thu **sai số** (gõ thừa một số 0) → đảo, ghi lại | S |
| K4 | LUỒNG | Mua hàng: yêu cầu chờ mua → lập đơn mua → gửi NCC → phiếu nhận **thiếu + 1 lỗi** | X |
| K5 | KH | Thu tiền phát sinh giảm (S3): hoá đơn âm, công nợ đúng không | S |
| K6 | LUỒNG | Thu đợt cuối; xem Lãi gộp dự án | P |

## Cách chạy nhiều lượt

- **Lượt 1:** chạy hết bảng trên theo thứ tự luồng.
- **Lượt 2, 3…:** PM đọc biên bản lượt trước, rút ra **tình huống mới** từ chỗ kẹt (ví dụ: kẹt ở cổng → thử khách trả đủ nhưng ghi vào sai đợt), giao lại cho đúng vai, ghi vào `ghi-chu-pm.md`.
- **Dừng khi:** một lượt không sinh thêm chỗ kẹt mới nào (chỉ lặp lại cái đã ghi), **hoặc** hết 3 lượt. PM ghi lý do dừng.
- Trong vòng **không sửa code**. Chỗ kẹt ghi lại, sửa sau khi người dùng chọn.

## Luật trao đổi (như vòng 8–9)

- Mọi nội dung giữa các vai đi qua **tab Bình luận** của thẻ, @nhắc đúng người.
- SendMessage giữa phiên **chỉ để đánh thức**, đúng một câu: `Có bình luận mới ở <thẻ>, xem chuông.` Không thấy tin thì ghi "tin không tới".
- Mỗi lần nhận tin ghi: tới bằng gì (chuông / thấy khi mở thẻ / không tới), sau bao lâu, bấm chuông có mở đúng chỗ không.

## Luật chung

- **Chỉ thao tác trên giao diện như người dùng thật**: bấm, gõ, kéo. Không gọi API, không SQL / PGlite, không `fetch` hay JavaScript trong trang, không đọc mã thay cho bấm. Giao diện không làm được thì ghi "giao diện không có cách" kèm mức.
- **Trình duyệt: Claude in Chrome.** Nạp công cụ Chrome một lần (ToolSearch), `list_connected_browsers`, chọn "Browser 1", rồi `tabs_context_mcp` (createIfEmpty) và làm trong **tab mới của mình**. Không đóng tab của phiên khác. Chrome lỗi 2–3 lần liền: dừng, báo PM.
- Mỗi vai đúng địa chỉ của mình. Không mở `localhost:5174` trần.
- **Đăng nhập:** bị đá ra trang đăng nhập thì được tự đăng nhập lại bằng tài khoản vai mình trong `TAI-KHOAN-THU.local.md` ở gốc repo, chỉ trên `<vai>.localhost:5174` (pkmax-bit cho 08/12). Luật an toàn của phiên không cho thì dừng, báo PM. Không chép mật khẩu vào biên bản, bình luận, tin nhắn; không tạo tài khoản, không đổi mật khẩu.
- Máy chủ dev: web **5174**, API **4001**. Tắt hoặc quá tải lâu: dừng, báo PM.
- **Không sửa code, không migration, không commit, không áp gì lên CSDL.** Chỉ ghi biên bản của mình.
- Chỉ ghi lên thẻ `[THỬ-V10]…` của vòng này. Không đổi deal khác. Không gửi tin cho người thật; @nhắc chỉ các tài khoản Thử và quản trị.
- Tránh hộp thoại `alert/confirm` của trình duyệt; nút huỷ / đảo / xoá có hỏi lại thì đọc kỹ trước khi bấm.
- Lưu ý dev: CSDL dev **chưa áp 049, 050, 267, 350** (soát quyền 10/12). Không ảnh hưởng luồng thử, nhưng đừng kết luận về lương / cho nghỉ việc / ẩn danh hoá trên dev.

## Biên bản

Mỗi vai một file trong thư mục này: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`; PM ghi `ghi-chu-pm.md` và cuối vòng `bao-cao-tong-hop.md`.
Mỗi tình huống một mục, 7 điểm: diễn biến (bấm ở đâu, theo thứ tự) · kết cục · chức năng dùng tới · hướng dẫn "?" có giúp không · chỗ chưa giải được, mức (**chặn việc / gây phiền / nhỏ**) · đề xuất (đổi hiển thị thì kèm phương án giữ như cũ) · trao đổi (bình luận viết / nhận, @ai, tới bằng gì).
Ghi rõ **lượt** (L1, L2…) ở đầu mỗi mục.

Xong phần mình trong một lượt: đánh thức PM một câu (số tình huống xong, số chặn việc).
