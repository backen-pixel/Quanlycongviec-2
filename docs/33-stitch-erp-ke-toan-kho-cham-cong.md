# 33 — Bản vẽ Stitch: Kế toán, Thu mua – Kho, Chấm công

Lập 04/12/2026. **Trạng thái: [đề xuất].** Bản vẽ để xem hình khi duyệt ba đặc tả ERP đợt đầu. Không có code, không có migration.
Người duyệt giao diện QLCV-2 vẫn [CHỜ ANH CHỐT] (CLAUDE.md 2.9).

**Đặc tả được vẽ** (đều [đề xuất], chưa duyệt):
- `modules/tai-chinh-ke-toan.md` (KT), mục 4;
- `modules/thu-mua-kho.md` (TM), mục 4;
- `modules/cham-cong.md` (CC), mục 4.

Bản Đợt 2–3 (kế toán v2, hợp đồng, chi phí, giao nhận, quyền) ở `docs/32-stitch-dot2-3.md`.

## 1. Project Stitch

- **Project:** `5181823981514437755`, tên "QLCV2 · ERP Kế toán, Thu mua – Kho, Chấm công".
  Mở: https://stitch.withgoogle.com/projects/5181823981514437755
- **Design system:** `assets/b11aec4b30fd4397bf298aeab634a559`. Stitch tự lập từ prompt nền của `docs/13-prompt-stitch-chung.md`: nền #f5f7fb, navy #0f172a, nhấn #2563eb, chữ Inter.
- **Cách vẽ:** mỗi màn = prompt nền A rút gọn + mô tả màn theo mẫu B, có danh sách "KHÔNG có". Dùng mẫu `GEMINI_3_5_FLASH_LITE`.
- Xem một màn: `get_screen` với `projects/5181823981514437755/screens/<id>`. `list_screens` của project này trả rỗng, như ở docs/28, docs/30, docs/32.
- **Cách lấy id khi Stitch không trả màn:** đặt tên màn mới (vd. "… – bản 2") và mở đầu prompt bằng "TẠO MỘT MÀN HÌNH MỚI …, không sửa màn có sẵn". Không có câu đó Stitch hay hiểu là sửa màn cùng tên và không trả id.
- **Chưa xem ảnh từng màn.** Ghi chú dưới đây lấy từ chữ Stitch trả về. Trước khi đưa anh Hùng, mở từng màn xem lại.

## 2. Danh sách màn

Vai: KT = kế toán · QĐ = quản đốc xưởng · TK = thủ kho · TM = người thu mua · NV = mọi nhân viên · QL = quản lý duyệt · ĐL = đội lắp.

### 2.1 Kế toán (`/ke-toan`, thay mục "Sắp có")

| Mã | Màn | Vai | Thiết bị | Id màn | Luật đặc tả | Cần sửa khi dùng |
|---|---|---|---|---|---|---|
| KT1 | Việc cần làm: hoá đơn quá hạn, lắp xong chưa thu, đơn mua đã nhận chưa ghi chi, thu chuyển khoản chưa đối soát, dự án chưa có hoá đơn | KT | Máy tính | `7b88eccf9a7a4eb98c275f67fe9af125` | KT4, KT6, KT9, KT14 | — |
| KT2 | Phải thu: 4 khoảng tuổi nợ, theo khách / theo deal | KT | Máy tính | `b68c9de14c7244839c497b1b325e0c43` | KT4 | Có thêm khung minh hoạ trạng thái rỗng dưới bảng (cố ý) |
| KT3 | Phải trả + ngăn "Ghi chi" | KT | Máy tính | `6f08caf86c384e959cb4a781ebea47e8` | KT5, KT6, KT11 | Tên đối tác do Stitch bịa; ngăn "Ghi chi" điền sẵn số |
| KT4 | Sổ quỹ: số dư từng quỹ, dòng đảo, "Kiểm quỹ", không nút Xoá | KT | Máy tính | `ed8bc9d692b8462ba0aac17ea8e81705` | KT2, KT7, KT8 | Thanh bên Stitch tự đặt (tên app, mục menu, đáy là "cài đặt" thay vì người đăng nhập) |
| KT5 | Đối soát: nhập sao kê, gợi ý cặp, "Khớp" / "Bỏ khớp" | KT | Máy tính | `a64f5d19d190480fb24a727c3b5e3ac0` | KT9 | Tab đang chọn có thể tô nền thay vì gạch chân; lỗi chính tả trong dữ liệu mẫu |
| KT6 | Lãi gộp dự án: "Đủ nguồn" / "Tạm tính", ô thiếu hiện "—" không hiện 0 | KT, giám đốc | Máy tính | `f8db561435774a2f96a89e10d190a035` | KT13 | Vẽ lại 04/12: 5 dòng số đã tính sẵn, tỷ lệ lãi âm -4,9%. Bản cũ `6fcc77b2…` bỏ |

Chưa vẽ: tab **Dòng tiền**, **Xuất tệp**, **Cài đặt** (quỹ, nhóm chi, chốt kỳ); hộp **"Đảo" khoản thu** trên thẻ deal (mục 4.3). Hộp đảo đã có bản Đợt 2–3 ở TC1 (`docs/32`).

### 2.2 Thu mua – Kho (`/mua-hang`, `/kho`, thẻ Sản xuất)

| Mã | Màn | Vai | Thiết bị | Id màn | Luật đặc tả | Cần sửa khi dùng |
|---|---|---|---|---|---|---|
| TM1 | Mua hàng – Yêu cầu chờ mua: sắp theo ngày cần, chip "Sắp trễ" / "Trễ", chọn nhiều → "Hỏi giá" / "Lập đơn" | TM | Máy tính | `b5f988c18248499ebc64fa7d5ce59d93` | TM9 | Stitch có thể thêm thanh đầu trang; thanh bên tự đặt |
| TM2 | Hỏi giá – so sánh 3 nhà cung cấp, "Rẻ nhất", "Giao sớm nhất", cảnh báo cần ≥ 2 báo giá | TM | Máy tính (hộp thoại) | `30348011a18543499e87283ff5cf587b` | TM1 | — |
| TM3 | Đơn mua – chi tiết: về một phần, vượt hạn mức chờ duyệt, "Điều chỉnh đơn", "Đóng đơn còn thiếu", lịch sử; không nút Xoá | TM | Máy tính | `bb3fa2b6d35a4911b639d872f7447f5e` | TM2, TM3, TM5, TM15 | Vẽ lại 04/12: thành tiền đúng (27.600.000), tổng 48.500.000. Bản cũ `e807c40d…` bỏ |
| TM4 | Kho – Nhận hàng: phiếu nhận, số đạt / số lỗi riêng, không giá | TK | Máy tính (hộp thoại) | `e15b1ad997cb4570b0519e5ac9351d9b` | TM4 | Ô số đạt điền sẵn; đường dẫn nền lệch nhẹ |
| TM5 | Kho – Dưới mức tồn + đợt kiểm kê đang mở | TK, TM | Máy tính | `2c7ae2d853da4244987ba1fca77830a3` | TM8, TM10 | Vẽ lại 04/12: bỏ thanh đầu trang, thanh bên "Thu mua – Kho"; cột nút Stitch tự đặt tên "Thao tác". Bản cũ `ae165312…` bỏ |
| TM6 | Thẻ Sản xuất – khối Vật tư: ngày cần, chip trạng thái, mã đơn + hẹn giao; **không giá** | QĐ | Điện thoại | `9475da8f77524193997c20263262a7a8` | TM9, TM12 | — |

Chưa vẽ: tab **Nhà cung cấp** (cảnh báo trùng, điểm giao đúng hẹn), **Trả hàng NCC**, **Xuất kho** theo thẻ Sản xuất, tab **Chờ tôi duyệt**, khối Vật tư trên Tổng quan dự án.

### 2.3 Chấm công (`/attendance`, thay mục "Sắp có")

| Mã | Màn | Vai | Thiết bị | Id màn | Luật đặc tả | Cần sửa khi dùng |
|---|---|---|---|---|---|---|
| CC1 | Vào ca: giờ máy chủ, kết quả kiểm mạng / vị trí, khi không đạt vẫn ghi + "Gửi đơn sửa công" | NV | Điện thoại | `ab022a363e1f45b18a5d8fae4559c0b9` | L1, L2 | — |
| CC2 | Công của tôi: lịch tháng theo trạng thái, tổng tạm tính, hạn xác nhận | NV | Máy tính | `a5b642a34f6841728e9c97b435360c6e` | L4, L5, L7, L10 | Vẽ lại 04/12 tên "Công của tôi tháng 11 – bản 2": người đăng nhập "Người dùng thử", công ty "Công ty Thử A". Bản cũ `05fc0104…` bỏ |
| CC3 | Bảng công: người × ngày, ngày "Chưa rõ" nổi đầu, "Chốt công tháng" chỉ bật khi đủ điều kiện, xuất CSV | QL | Máy tính | `af46a65d734646e4a6dd51d4e7e0ad66` | L7, L10 | Vẽ 04/12 tên "Bảng công tháng 11 – bản 2". Hai lần trước Stitch không trả id, có thể còn bản rác trên project |
| CC4 | Đơn chờ duyệt: 4 loại đơn, lượt chấm gốc giữ nguyên, trần tăng ca 40 giờ/tháng, không tự duyệt | QL | Máy tính | `ccb74b97ed154d1b9370bb387ebcf461` | L6, L9 | Vẽ lại 04/12: 4 đơn tên giả, không nhắc máy vân tay, trần tăng ca 38/40 → vượt. Bản cũ `e6b95d39…` bỏ |
| CC5 | Chấm công ở công trình: chụp ảnh, tích người tham gia thẻ, giờ máy chủ | ĐL | Điện thoại | `ba47f732347e434ab072f2ad5472df37` | L2c, L8 | — |

Chưa vẽ: **nhập file máy chấm** (nối mã máy với nhân viên, L11); **Cài đặt** chấm công (điểm chấm, bán kính, ngưỡng, ca); **mở chốt** kỳ công có lý do.

## 3. Đối chiếu với nhu cầu bốn vai

| Vai | Màn dùng hằng ngày | Nhu cầu trong ca thử được trả lời |
|---|---|---|
| Kế toán | KT1–KT6 | Ca 9, 10, 19 (thu chưa xác nhận, nợ treo): KT1, KT2, KT5. Ca 27, 28 (đủ loại chi phí, lãi gộp thật): KT3, KT6 |
| Quản đốc xưởng | TM6, CC1 | Ca 16, 20, 22, 23 (vật tư mua ngoài, trễ, hỏng): TM6 chỉ trạng thái, không giá |
| Đội lắp | CC1, CC5 | Chấm công ở công trình theo thẻ Lắp đặt (L8) |
| Sale | (không có màn riêng) | Sale chỉ thấy tổng chi phí dự án trong Tiền dự án (TM12, [CHỜ ANH CHỐT] Q-TM) |

## 4. Việc tiếp theo

- Mở từng màn trên Stitch, đối chiếu mô tả. Màn lệch thì sinh lại, không dùng `edit_screens` (`docs/13-prompt-stitch-chung.md`).
- Sửa các mục ở cột "Cần sửa khi dùng" trước khi đưa anh Hùng xem.
- Khi anh duyệt đặc tả: vẽ nốt các màn "Chưa vẽ" theo câu trả lời (ngưỡng, ai duyệt, cách lấy sao kê).
