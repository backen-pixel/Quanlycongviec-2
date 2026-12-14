# Vòng 16 — Kế toán – Kho (Thử Kế Toán, `ketoan.localhost:5174`)

15/12/2026, giờ theo máy (01:47–01:55). Chỉ bấm giao diện, Claude in Chrome, tab riêng.

## Tổng kết (lượt 1)

| Tình huống | Kết cục | Ý chính |
|---|---|---|
| K1 Công nợ quá hạn: trang Công nợ so với trang Kế toán | **Lỗi** (gây phiền, gần chặn) | Công nợ 778.750.000 đ, Kế toán 196.300.000 đ, như vòng 15. **Mới:** trong trang Công nợ, cộng chữ "… đ quá hạn" ở từng dòng ra **874.750.000 đ**, lệch ô tổng 96 tr (#367 84 tr + #369 12 tr, hạn hoá đơn 14/12). |
| K2 Deal #518 (S3) đổi công ty rồi khôi phục: Kế toán thấy gì | **Đạt một phần** | BG-00047 v1 về "Nháp" 20.000.000 đ, đúng. Deal chưa có hoá đơn nên Phải thu / Lãi gộp không có dòng; **chưa kiểm được hoá đơn** bị huỷ / trả lại. Lịch sử thẻ không có dòng nào về báo giá bị huỷ / trả lại. |
| K3 Chạy lại "Không thử được" vòng 15: ghi thu HD-00066 (#506) | **Không thử được** (chặn việc với vai Kế toán) | Vẫn không có nút ghi thu. Quyền tạm P0 chỉ có CRM "Xem" + "Xem giá trị tiền". |

**Đếm: 3 tình huống · 0 Đạt · 1 Đạt một phần · 1 Lỗi · 1 Không thử được. 1 chặn việc (K3, lặp vòng 15).**

## Khởi động

- Chrome "Browser 1" báo lỗi nhóm tab 4 lần liền ("No group with id …"). Chuyển sang "Browser 2" (Chrome khác trên cùng máy), mở tab mới → `ketoan.localhost:5174` đã đăng nhập sẵn Thử Kế Toán, góc phải "Nhân viên", công ty "Công ty Nhôm Kính Phúc Đạt". Không phải gõ mật khẩu.
- Trang chủ có ô "Thu mua – Kho" (Đang kích hoạt) → quyền tạm P0 đã có.
- Không gặp nghẽn CSDL (không có lỗi 57014 / 503). Thanh trên ghi "Máy chủ hoạt động · 8–31ms".
- **Lưu ý giờ:** chạy lúc 01:48 ngày 15/12 giờ máy (+07:00). Theo giờ quốc tế lúc đó vẫn là 14/12. Xem K1.

## K1 — Công nợ quá hạn: trang Công nợ so với trang Kế toán (L1 · 01:48–01:50)

**Diễn biến.**
1. Thanh bên "Kế toán" → tab "Việc cần làm": **9** đợt quá hạn (#336 20 tr, #292 24 tr, #287 25 tr, #290 25 tr, #291 24 tr, #289 22,5 tr, #288 20 tr, #294 15 tr, #298 20,8 tr) → tự cộng **196.300.000 đ**. #336 ghi "quá 20 ngày" (hạn 25/11) → trang này đếm ngày theo 15/12.
2. Tab "Phải thu": CÒN NỢ 1,2 tỷ · ĐÃ QUÁ HẠN **196,3 tr** · QUÁ HẠN TRÊN 90 NGÀY 0 · DEAL CÒN NỢ 34. Dòng "Tổng cộng": 1.740.657.400 / 557.896.520 / 1.182.760.880; Chưa tới hạn 634.659.000; 1–30 ngày 196.300.000; Chưa có hạn 361.801.880.
   - #367: Còn nợ 94 tr = **Chưa tới hạn 84 tr** + Chưa có hạn 10 tr.
   - #369: Còn nợ 12 tr = **Chưa có hạn 12 tr**.
3. Chọn phân hệ "CRM — Kinh doanh" (nút "Phân hệ" trên thanh bên; thanh bên Kế toán chỉ có một mục) → "Công nợ" (nhóm Bán hàng): TỔNG TIỀN HOÁ ĐƠN 1.750.657.400 đ · CÒN NỢ 1.182.760.880 đ · **QUÁ HẠN 778.750.000 đ** · HOÁ ĐƠN CÒN NỢ 44. Dòng cuối "Cộng **37 deal · 55 hoá đơn**" (vòng 15: 35 · 53).
4. Tự cộng chữ "… đ quá hạn" ở từng dòng:
   - trang 1 (20 dòng): 795.750.000 đ;
   - trang 2 (#304 25,2 tr, #307 25 tr, #303 16,8 tr, #369 12 tr): 79.000.000 đ;
   - **cộng 874.750.000 đ, ô tổng ghi 778.750.000 đ → lệch 96.000.000 đ.**
5. Hai dòng làm lệch đều có hạn hoá đơn 14/12/2026:
   - #367: "Quá hạn 14/12/2026 · 84.000.000 đ quá hạn". Mở dòng: HD-00043 "Thu một phần", hạn 14/12/2026, còn 84.000.000; HD-00046 "Chưa thu", hạn "—", 10.000.000.
   - #369: "Quá hạn 14/12/2026 · 12.000.000 đ quá hạn" (vòng 15 đã đoán trước: từ 15/12 sẽ lệch).
   → Dòng coi 14/12 là "đã qua" (theo 15/12 giờ máy); ô tổng chưa tính (có lẽ theo ngày 14/12 giờ quốc tế). Chỉ thấy khi chạy giữa 00:00 và 07:00; sau 07:00 hai số có thể khớp lại.
6. Thử lại lượt 2: tải lại trang Công nợ → ô vẫn 778.750.000 đ, dòng #367 vẫn "84.000.000 đ quá hạn". Y nguyên.

**Kết cục: Lỗi · gây phiền (gần chặn việc).**
- Lệch giữa hai trang **chưa sửa**: Công nợ 778,75 tr (ô) / 874,75 tr (dòng) so với Kế toán 196,3 tr. Công nợ theo hạn hoá đơn, Kế toán theo hạn đợt. 566 áp lại không đổi kết quả này.
- Lỗi mới, trong một trang: ô QUÁ HẠN của Công nợ khác tổng các dòng khi chạy sau nửa đêm.
- Còn nợ hai trang khớp tới đồng (1.182.760.880). Tổng hoá đơn vẫn lệch 10.000.000 đ (#278 trả dư), như vòng 12–15.

- Chức năng: Kế toán (Việc cần làm, Phải thu); nút "Phân hệ"; CRM → Chứng từ → Công nợ (mở dòng, phân trang).
- "?": không mở (vòng 13 đã ghi).
- Chưa giải được:
  - Hai trang hai số quá hạn — **gây phiền, gần chặn**: Sale nhìn Công nợ sẽ đòi tiền đợt chưa tới hạn (ví dụ #367: Kế toán "Chưa tới hạn 84 tr", Công nợ "84 tr quá hạn").
  - Ô tổng khác cộng dòng trong cùng trang Công nợ (sau nửa đêm) — **gây phiền**: người cộng tay sẽ không tin số.
- Đề xuất: Công nợ tính quá hạn theo đợt như Phải thu, và ô tổng với dòng dùng cùng một ngày (giờ Việt Nam). Phương án giữ như cũ: đổi chữ ô thành "Hoá đơn quá hạn" + dòng nhỏ "theo đợt: xem Kế toán → Phải thu"; chỉ sửa ô tổng cho cùng ngày với dòng.
- Trao đổi: không.

## K2 — Deal #518 (S3) đổi công ty rồi khôi phục: Kế toán thấy gì (L1 · 01:51–01:54)

Mã deal lấy từ `sale.md` mục S3: #518 (khi ở Vạn Phú Thành là #240), BG-00047 v1 Nháp 20.000.000 đ; không lập đơn, không hoá đơn, không thu. S đổi và khôi phục 2 lượt (17:29–17:34 ngày 14/12). Lúc K xem, thẻ đã khôi phục về Phúc Đạt.

**Diễn biến.**
1. CRM → "Báo giá": dòng **BG-00047 v1** · 14/12/2026 · "[THỬ-V16] Chị Thử Mười Sáu Ba / #518 [THỬ-V16] S3 Tủ bếp đổi công ty…" · Thử Sale · **Nháp** · Hết hạn 29/12/2026 · 20.000.000 đ. Không có dòng trùng, không có bản "Đã huỷ".
2. Bấm BG-00047 → trang báo giá: tiêu đề "CÔNG TY NHÔM KÍNH PHÚC ĐẠT", 1 dòng Tủ bếp dưới · MDF chống ẩm · md · 4 · 5.000.000 = 20.000.000 đ, nhãn "Nháp" cạnh nút "Thẻ #518". Không có dấu vết từng huỷ.
3. Kế toán → "Phải thu" và "Lãi gộp dự án": **không có #518** (chưa có hoá đơn, chưa có doanh thu). Việc cần làm → "Deal đã chốt chưa có hoá đơn (20)": không có #518 (chưa chốt) — đúng.
4. Bấm "Thẻ #518": Deal mới · Phụ trách Thử Sale · Khu vực TP.Hồ Chí Minh · Giá trị 20.000.000 đ · khối "BÁO GIÁ · HOÁ ĐƠN" có BG-00047 v1 Nháp. Không còn dải "Đã đổi công ty" (đã khôi phục).
5. Tab "Lịch sử (45)": cuộn hết. Có dòng chuyển giai đoạn và "Xoá việc …" kèm "Lý do: Đổi công ty … → …", hai dòng "Khôi phục đổi công ty …". **Không có dòng nào về báo giá BG-00047** (huỷ khi đổi, trả lại khi khôi phục), cũng không có dòng "Tạo báo giá".
6. Phụ: Thử Kế Toán (CRM chỉ "Xem") thấy nút "Thao tác 4" trên thẻ: Mở dự án, Lịch hẹn, Kế hoạch SX & VC/LĐ, Đơn phát sinh. Không có "Chuyển công ty". Chỉ xem, không bấm.

**Kết cục: Đạt một phần.**
- Báo giá về đúng trạng thái cũ ("Nháp", đủ dòng, đúng tiền) sau khi khôi phục; Kế toán không thấy số lạ.
- Chưa kiểm được phần quan trọng với Kế toán: **hoá đơn** (và đơn hàng) bị huỷ rồi trả lại có làm đổi Phải thu / Công nợ / Lãi gộp không, vì S3 chỉ có báo giá Nháp.

- Chức năng: CRM → Báo giá, trang báo giá; Kế toán → Phải thu, Lãi gộp, Việc cần làm; thẻ deal (khối Báo giá · Hoá đơn, Lịch sử, Thao tác).
- "?": không mở.
- Chưa giải được:
  - Lịch sử thẻ không ghi báo giá bị huỷ / trả lại khi đổi công ty — **nhỏ** (với báo giá Nháp); sẽ thành **gây phiền** khi có hoá đơn: Kế toán không biết vì sao số Phải thu đổi.
  - Chưa thử hoá đơn — **chưa đủ dữ liệu**, cần vòng sau.
- Đề xuất: (1) vòng sau làm S3 với deal **đã có hoá đơn chưa thu** (và một deal đã thu một phần, xem có câu chặn không), K so Phải thu / Công nợ trước – trong – sau khi đổi. (2) Khi đổi / khôi phục công ty, ghi vào Lịch sử thẻ một dòng cho mỗi chứng từ bị huỷ / trả lại (số, trạng thái cũ → mới). Phương án giữ như cũ: không thêm dòng, chỉ để khung vàng của hộp đổi công ty nói rõ số chứng từ.
- Trao đổi: không (đọc `sale.md`).

## K3 — Chạy lại "Không thử được" vòng 15: ghi thu HD-00066 (#506) (L1 · 01:50–01:51)

Vòng 15 có 2 mục Lỗi / Không thử được: K2 (Công nợ quá hạn — đã chạy lại ở K1 trên) và K1 (ghi thu 100% M1). Mục này chạy lại K1 vòng 15.

**Diễn biến.**
1. CRM → "Hoá đơn": dòng HD-00066 · 14/12/2026 · #506 [THỬ-V15-M1] · Thử Sale · "Chưa thu" · Hạn TT 21/12/2026 · 28.975.000 đ.
2. Bấm HD-00066 → trang hoá đơn: 3 dòng, Tổng cộng 28.975.000 đ, Đã thu 0 đ, Còn phải thu 28.975.000 đ, "Điều khoản thanh toán: Thanh toán 100% khi ký hợp đồng." Mục "Khoản thu" cuối trang: "Đã thu 0 đ · còn nợ 28.975.000 đ", "Chưa thu khoản nào." **Không có nút ghi thu.**
3. Thử lại lượt 2: tải lại trang hoá đơn → y vậy, không có nút.
4. Phải thu (xem ở K1): #506 vẫn "Đã thu —", Chưa tới hạn 28.975.000 đ. Công nợ: #506 hạn 16/12/2026 (theo đợt?), còn 28.975.000 đ — trong khi hoá đơn ghi hạn 21/12 (lệch hạn đợt / hạn hoá đơn như vòng 15).

**Kết cục: Không thử được — thiếu quyền ghi thu** (lặp vòng 15). Xem đúng, không ghi được.

- Chức năng: CRM → Hoá đơn, trang hoá đơn.
- "?": không mở.
- Chưa giải được: **chặn việc (với vai Kế toán)** — ghi thu cần quyền sửa CRM, rộng hơn việc Kế toán cần. Chưa có ai ghi thu HD-00066 nên chưa kiểm được "thu xong thì Phải thu / Công nợ / thẻ đổi đúng không".
- Đề xuất (như vòng 15): thêm quyền riêng "Ghi khoản thu" (không kèm sửa báo giá / deal) cho vai Kế toán; nút "Ghi thu" trên dòng Phải thu. Phương án giữ như cũ: ghi thu vẫn ở trang hoá đơn, chỉ thêm quyền riêng. Hoặc vòng sau P cấp tạm CRM "Sửa" cho Thử Kế Toán để thử hết luồng thu.
- Trao đổi: không.

## Việc để lại

- Thẻ thử: không ghi gì lên thẻ nào (chỉ xem).
- Quyền tạm P0 của Thử Kế Toán vẫn đang bật — P trả cuối vòng.
- Nên xem lại K1 sau 07:00 sáng 15/12: ô tổng Công nợ có lên 874.750.000 đ (khớp dòng) không.
