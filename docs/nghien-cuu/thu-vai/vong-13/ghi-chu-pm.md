# Vòng 13: ghi chú PM – điều phối

PM: tài khoản quản trị HST (Nguyễn Quản Trị), `pm.localhost:5174`, Claude in Chrome. Ngày 12/12/2026, giờ theo máy.
Máy chủ dev chạy dưới phiên PM (preview_start: backend 4001, frontend 5174).

## Bảng mã phiên

| Vai | Tên phiên | Mã phiên |
|---|---|---|
| PM | phiên gốc | `local_3f83d0ba-cce7-49cc-901e-9ab001784ace` |
| Sale (S) | v13-sale | `local_43ddb2fe-312f-4b13-81e1-8b6c3726aad9` |
| Xưởng (X) | v13-xuong | `local_318d0535-7569-4e14-9f80-4acb05b17042` |
| Lắp đặt (L) | v13-lapdat | `local_6b316bc9-e1a2-4070-a16c-a737b83926c6` |
| Kế toán – Kho (K) | v13-ketoan-kho | `local_df4f4443-5617-482a-83b1-0ea52182178c` |
| Nhân sự (H) | v13-nhansu | `local_34e094e9-2e78-4e84-98f7-360f81a43942` |
| Đối tác (D) | v13-doitac | `local_33864ac2-84c5-43db-945d-63008a7d0d51` |

## Thay đổi tạm phải trả lại cuối vòng

| Lúc | Thay đổi | Trả về | Đã trả |
|---|---|---|---|
| (trước vòng, 12/12) | Vai Kinh doanh được cấp 6 quyền Sự kiện (sửa S12 vòng 12) | **Giữ** — đây là sửa cấu hình, không phải tạm | — |
| đầu vòng | P0: quyền riêng tạm Thử Kế Toán (NV08293) — Thu mua – Kho "Bật cả nhóm"; CRM Xem + Xem giá trị tiền = Toàn công ty. Đường đi: Nhân sự → hồ sơ → Quyền truy cập → Thêm / bớt quyền | "Không có — đúng theo vai trò" | đã trả 12/12 |
| sau K lượt 1 | Thử Kế Toán: vai Nhân viên → **Mua hàng** (Chuyển phòng ban, giữ phòng Kế toán, hiệu lực 12/12, lý do "[THỬ-V13] Đổi vai tạm…") | Chuyển phòng ban → vai Nhân viên. **Chỉ đặt được hiệu lực từ 13/12** (xem nhật ký) | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| sau K5–K6 | Đổi sang Thủ kho **bị chặn** ("Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại"). Thay bằng quyền riêng trên vai Mua hàng: − Xem thu mua, − Lập đơn mua, − Duyệt đơn mua, + Nhập / xuất kho, + Kiểm kê / quản lý kho (giữ Xem kho). Gần giống Thủ kho ở nhóm Thu mua – Kho; các nhóm khác vẫn theo vai Mua hàng | "Về đúng vai trò" | đã trả 12/12 |
| sau K xong K1–K10 | Thử Kế Toán (vai Mua hàng): "Về đúng vai trò" rồi **quyền riêng kiểu Nhân sự** toàn công ty: + Thêm mới nhân sự, + Chỉnh sửa hồ sơ, + Xem lương & thông tin riêng, + Duyệt đơn nghỉ, + Xem báo cáo ngày của người khác. Giao cho phiên H | "Về đúng vai trò" | đã trả 12/12 |
| sau X lượt 1 | Thử Sản Xuất (NV08292): vai Quản đốc xưởng → **Thợ xưởng** (Chuyển phòng ban, giữ phòng Sản xuất, hiệu lực 12/12) | Chuyển phòng ban → Quản đốc xưởng, hiệu lực **13/12** | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| sau S lượt 1 | Thử Sale (NV08291): vai Kinh doanh → **Admin kinh doanh** (Chuyển phòng ban, hiệu lực 12/12) | Chuyển phòng ban → Kinh doanh, hiệu lực **13/12** | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| L dừng lượt 1 (chờ thẻ N1, N4) | Thử Lắp Đặt: vai Đội lắp đặt → **Điều phối VC – LĐ** (Chuyển phòng ban, hiệu lực 12/12) | Chuyển phòng ban → Đội lắp đặt, hiệu lực **13/12** | đã lên lịch: Chuyển phòng ban hiệu lực 13/12 (lưu 12/12) |
| khi L báo L3 | Cài đặt Lắp đặt (**toàn HST**) → Bàn giao & đồng bộ: **bật "Cổng giao hàng" ở cột Vận chuyển** (trước đó không cột nào có cổng) | Tắt lại | đã trả 12/12 |
| khi Sale kẹt #473 | Cài đặt CRM → Pipeline & nhiệm vụ → Bộ nhiệm vụ → Phúc Đạt → Bộ Deal & Khách hàng → "Phúc Đạt — Deal" → "Hình ảnh thực tế" → trường 6 "Ảnh hiện trạng" **bỏ "Bắt buộc"** | Tick lại "Bắt buộc" | đã trả 12/12 |

## Nhật ký

- Trước vòng: 573 chưa chắc đã áp lên CSDL dev (hộp Bàn giao Lắp đặt trống người lắp ở thẻ #35). Người dùng chọn "chạy luôn".
- Đầu vòng: ba tài khoản ngoài HST Phúc Đạt (quản trị Đối tác, Nhân sự và Nhân viên HST Mẫu) đều báo "Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị".
  - Tài khoản PM chỉ thấy HST Phúc Đạt (5 công ty: Hucabi, Metalla, Phúc Đạt, Bếp Vạn Phú Thành, Marketing chung), nên không gắn được.
  - Hệ quả: **không thử được cách ly giữa hai hệ sinh thái** trên dev. Phiên D ghi Không thử được rồi dừng.
  - Phiên H chờ: PM sẽ đổi vai tạm sang Nhân sự cho một tài khoản Phúc Đạt khi tài khoản đó xong lượt 2.
- Sale báo: N2 (deal #474) đã bàn giao SX → thẻ SX #43; Sale **không @ được Xưởng / Lắp đặt** (lặp vòng 12). PM đánh thức Xưởng thay.
- Sale xong S0: N1 #473 → SX #45, N2 #474 → SX #43, N3 #475 → SX #44, N4 #476 → SX #2 **ở Metalla** (bàn giao chéo công ty được). PM báo Xưởng thay Sale.
- K lượt 1 (Kế toán): 4 tình huống, 0 Lỗi; Công nợ đếm quá hạn 778 tr so với 196 tr. K Mua hàng: 1 Lỗi (huỷ đơn mua làm mất yêu cầu vật tư).
- **Phát hiện của PM (Nhân sự, gây phiền):** "Chuyển phòng ban" lần hai trong cùng ngày bị chặn ("Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại"). Đổi nhầm vai thì phải chờ hôm sau mới sửa được; không có cách sửa vị trí vừa tạo.
- **L1 lặp lần 4, qua đường khác:** thẻ Lắp đặt #6 (N2) Sale lập từ hộp Kế hoạch của deal (ghi chú VC: "hộp Bàn giao LĐ trống người lắp") ra "Chưa giao", 0 thành viên.
  - 573 chỉ thêm ô người lắp cho hộp bàn giao của Xưởng; **hộp Kế hoạch SX & VC/LĐ (ke_hoach_ldvc) vẫn chưa có ô chọn người lắp**. Hộp Xưởng vẫn trống, tức 573 chưa vào CSDL dev.
  - PM giao #6 cho Thử Lắp Đặt (Sửa → Người phụ trách → Xong), đánh thức Lắp đặt.
- K xong K1–K10 (Thủ kho giả lập): Đạt 5, Đạt một phần 2, Lỗi 3, chặn việc 0.
- X xong lượt 1: Đạt 3, Đạt một phần 4, Lỗi 0, Không thử được 1 (X5: ô người lắp trống, lỗi môi trường 573), chặn việc 0. PM đổi vai Thợ xưởng.
- S xong lượt 1: 11 tình huống, 2 Lỗi, 0 chặn việc; S5 chờ cổng. PM đổi vai Admin kinh doanh.
- **Phát hiện cấu hình:** HST Phúc Đạt trên dev không có cột Lắp đặt nào bật "Cổng giao hàng", "Deal sang" đều trống → thẻ #6 (N2, chưa thu đợt trước giao) đi thẳng tới cột Lắp đặt. PM bật tạm cổng ở Vận chuyển để thử L3 / S5 / L10.
- X xong cả hai lượt: 11 tình huống, Đạt 5, Đạt một phần 4, Lỗi 1 (X11: Thợ xưởng còn thấy nút Huỷ lệnh / Chuyển công ty, xem được trang Phân quyền), Không thử được 1 (X5), chặn việc 0.
- H xong: 8 tình huống, Đạt 1, Đạt một phần 5, Không thử được 2 (H5 chưa có mẫu báo cáo ngày, H8), Lỗi 0. Đơn nghỉ thử của Thử Kế Toán (21/12 sáng) **tới "Cần duyệt (1)" của quản trị** (Thử Kế Toán không có quản lý trực tiếp); PM từ chối kèm lý do "[THỬ-V13]…", báo "Đã từ chối đơn".
- S xong cả hai lượt: 15 tình huống, Đạt 4, Đạt một phần 7, Lỗi 4 (S4, S5, S9, S14), chặn việc 0. S5 thử lại sau khi bật cổng: chặn đúng, thu đủ đợt trước giao thì mở → Đạt một phần. **Tổng S sửa lại: Đạt 4, Đạt một phần 8, Lỗi 3 (S4, S9, S14).**
- Sale (Admin kinh doanh) lập Lắp đặt từ deal: #7 (N1) và #8 (N3), **cả hai "Chưa giao"** (L1 qua hộp Kế hoạch, lần 5–6). N4 Metalla: hộp Kế hoạch chỉ cho "Xưởng chọn sau" / Phúc Đạt, chưa lưu. PM để Điều phối tự giao (L8).
- Đối tác (D) xong: 8/8 Không thử được (phiên tự xếp 4 chặn việc, 4 gây phiền), biên bản `doi-tac.md`. Không gửi URL D6.
