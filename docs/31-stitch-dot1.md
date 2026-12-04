# 31. Giao diện Đợt 1 theo Stitch (04/12/2026) [đề xuất]

Làm gọn giao diện các chức năng Đợt 1 vừa code (danh mục `docs/nghien-cuu/thu-vai/chuc-nang/danh-muc.md` mục 4).
Chỉ đổi giao diện: không đổi API, không sửa SQL / migration, không bỏ chức năng nào (chỉ gom, chuyển chỗ, đổi chữ).

## 1. Màn Stitch

Dự án Stitch **"QLCV2 · Dự án"** `7685479773920170069`, design system `assets/7108408844541908259`.

| Màn (ưu tiên theo số người dùng hằng ngày) | Thiết bị | Mã màn Stitch | Ghi chú |
|---|---|---|---|
| 1. Thẻ Sản xuất trên Kanban (màn xưởng) — nhãn Tạm dừng / Chờ tiếp nhận / Chờ vật tư / Sau ngày lắp | Điện thoại 375 | `2ab28f6f187246ef9c20063a016d55b8` | Flash-Lite. Bản Gemini 3.8 Flash hết giờ chờ, không lấy được mã |
| 2. Hộp Ghi sự cố công trình (đội lắp) | Điện thoại 375 | `ef47cac186c74d1ba116c1740dcf8703` | |
| 3. Khối deal: dải Tạm dừng + hộp Tạm dừng lệnh (Sale) | Máy tính 1440 | `197de1b926164710b0c51fcb8ebdf353` | Flash-Lite |
| 4. Khung Ghi đã báo khách (Sale) | Điện thoại 375 | `2bbd697816fc42b694ebecf6a984f8c7` | Flash-Lite |
| 5. Công nợ theo deal (kế toán) | Máy tính 1440 | `6df668b9ec1b4c4189c9ae45375c0563` | Flash-Lite |
| 6. Bảng điều phối lắp trên điện thoại | Điện thoại 375 | **chưa lấy được** | Lần đầu hết giờ chờ; lần hai Stitch báo "đã cập nhật" nhưng không trả mã màn, `list_screens` trả rỗng (như docs/28, docs/30). Mở dự án Stitch bằng tài khoản chủ để xem |

Bản gốc ở Stitch, chưa chép ảnh / HTML vào repo.

## 2. Nút giữ / gom / bỏ

Mọi nút "bỏ" phải còn đường khác. Lần này **không bỏ nút nào**.

| Màn | Giữ | Gom / chuyển chỗ | Bỏ (đường khác) |
|---|---|---|---|
| 1. Thẻ Sản xuất / Lắp đặt (`Kanban.jsx` TheBanGhi) | Mở thẻ, gọi khách, ghim, sửa giá, thao tác nhanh | Nhãn "Tạm dừng · lý do" / "Chưa qua cổng" chuyển từ hàng nhãn giữa thẻ lên **đầu thẻ** (trước Chờ tiếp nhận, Chờ vật tư). Thẻ tạm dừng: viền + nền đỏ nhạt và dòng "Không chuyển cột, không thêm vật tư — hỏi Sale mở lại lệnh" | — |
| 2. Hộp sự cố (`SuCo.jsx` ChonMucSuCo, trong Ghi phát sinh) | Mức sự cố, Cần xưởng xử lý, ảnh, Lưu / Huỷ của form | Mức thành 3 thẻ chọn cao 56 px (dòng đậm + dòng báo ai); Cần xưởng thành hàng có khung; ô chọn tệp thành nút lớn viền đứt **"Chụp / chọn ảnh"** + ảnh nhỏ có × để bỏ từng ảnh; chọn thêm lần nữa thì cộng dồn (tối đa 10) | — |
| 3. Khối deal (`KhoiSanXuat.jsx`, `TamDungLenh.jsx`) | Ghi đã báo khách, Tạm dừng lệnh / Mở lại lệnh | Hai nút đứng **cùng một hàng**, dưới dải "Lệnh đang tạm dừng"; khung báo khách mở ngay dưới hàng nút. Lý do tạm dừng: 4 chip cao 44 px lưới 2 cột | — |
| 4. Khung báo khách (`BaoKhachDoiLich.jsx`) | Việc, nội dung, Chép, Qua (kênh), Lúc, Đã báo khách, Để sau | Ô Việc / Qua / Lúc có **nhãn thấy được** (trước chỉ có aria-label); Qua và Lúc 2 cột; Chép cạnh ô tin; "Để sau" thành liên kết chữ bên trái, "Đã báo khách" nút chính bên phải (44 px trên cảm ứng) | — |
| 5. Công nợ theo deal (`CongNoTheoDeal.jsx`) | Bấm dòng mở hoá đơn, bấm mã mở hoá đơn, phân trang | Cột "Hoá đơn" gộp vào ô Deal ("N hoá đơn" dưới tên deal): 6 → 5 cột, bảng hẹp 760 → 640 px | — |
| 6. Điều phối điện thoại (`DieuPhoiLap.jsx` DanhSachNgay) | Chuyển sang…, mở thẻ | Nhãn Tạm dừng / Chưa qua cổng xuống **hàng riêng** dưới tên thẻ (trước chen cùng dòng đội nên bị cắt chữ) | — |

## 3. Stitch vẽ mà code KHÔNG làm

- Màn 1: nút "Tiếp nhận" ngay trên thẻ. Giữ ở chi tiết thẻ (khối Lệnh sản xuất) để thẻ ít nút; thêm sau nếu xưởng xin.
- Màn 1: thẻ tạm dừng mờ 60%. Đổi thành viền + nền đỏ nhạt: mờ 60% làm chữ phụ dưới tương phản 4,5:1 (docs/05 mục 13).
- Màn 1: tab cột "Chờ làm / Đang làm…" — Kanban điện thoại đã có cách xem cột riêng (C-37), không đổi.
- Màn 2: công tắc gạt cho "Cần xưởng xử lý" — giữ ô tích (đã có khung 56 px, dễ bấm).
- Màn 5: tab "Hoá đơn / Công nợ" và ô tìm — trang Chứng từ đã có sẵn, không đổi.

## 4. Phương án giữ như cũ (CLAUDE.md mục 4)

Mỗi đổi trên là đổi chỗ / kiểu hiện, không đổi dữ liệu. Muốn giữ như cũ: hoàn tác commit của tài liệu này (chỉ đụng 7 file giao diện + 3 câu trong `huong-dan.json`).

## 5. Hướng dẫn AI (`backend/src/ai/kien-thuc/huong-dan.json`)

Sửa 3 câu: bao_su_co (nút Chụp / chọn ảnh, × bỏ ảnh), bao_khach_doi_lich (ô Qua / Lúc), cong_no_theo_deal (số hoá đơn dưới tên deal).
Giữ mọi `data-huong-dan`: tam-dung-lenh, ghi-da-bao-khach, bao-khach-doi-lich, bao-su-co, cong-no-theo-deal, chuyen-sang-dieu-phoi.
