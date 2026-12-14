# Vòng 15: thử lại từng mục, tình huống mới, và viết "đường thao tác"

Lập 14/12/2026. Người dùng pkmax-bit yêu cầu: "tạo các phiên mới với trường hợp mới, test đi test lại rồi viết cho tôi đường để tôi báo cáo thực hiện trên giao diện cho từng module".

Luật chung, cách đăng nhập lại, biên bản 7 điểm: như vòng 10 (`../vong-10/HUONG-DAN.md`, mục "Luật chung" và "Biên bản"). Phần dưới chỉ ghi chỗ **khác**.

**Hai đầu ra của mỗi phiên:**
1. **Biên bản** `vong-15/<phiên>.md`: mỗi tình huống ghi Đạt / Đạt một phần / Lỗi / Không thử được, theo 7 điểm.
2. **Đường thao tác** `vong-15/duong/<mục>.md`: mỗi chức năng chạy được ghi theo mẫu dưới. Người dùng dùng file này để báo cáo, nên **chỉ ghi đường đã bấm thật và ra đúng kết quả**.

## Mẫu "đường thao tác"

```
### <Tên chức năng, tiếng Việt thường ngày, vd. "Tạo lead mới">
- Ai làm: <vai> · Địa chỉ thử: <vai>.localhost:5174
- Đường: Trang chủ → <ô phân hệ> → <mục menu trái> → nút "<chữ trên nút>" → <hộp / ô> → nút "<…>"
- Điền gì: <ô bắt buộc, giá trị mẫu (dữ liệu giả)>
- Thấy gì khi xong: <thông báo nguyên văn, thẻ / dòng mới ở đâu, số hiệu>
- Chặn / lưu ý: <câu chặn nguyên văn nếu có, điều kiện trước>
- Đã thử: lượt 1 <Đạt/…> · lượt 2 <Đạt/…> (mã thẻ)
```

Chữ trong ngoặc kép phải **chép đúng chữ trên màn hình**. Không có thì ghi "(không có nhãn)" và tả vị trí.

## Lượt 1, lượt 2 ("test đi test lại")

- **Lượt 1:** chạy hết tình huống của mình, ghi biên bản, viết đường thao tác.
- **Lượt 2:** chạy lại **mọi** đường thao tác đã viết, đi đúng theo chữ trong file (như người mới đọc lần đầu). Sửa chỗ ghi sai. Chạy lại tình huống Lỗi / Không thử được nếu điều kiện đã có.
- Ghi kết quả cả hai lượt vào dòng "Đã thử".

## Phiên và vai (vai đã trả về từ 13/12)

| Phiên | Mã | Tài khoản | Địa chỉ | Mục phụ trách (đường thao tác) |
|---|---|---|---|---|
| PM – Hệ thống | P | quản trị HST (Nguyễn Quản Trị) | `pm.localhost:5174` | Hệ thống (Phân quyền & vai trò, Nhật ký, Thùng rác, Cài đặt, Quy trình), Dự án (tổng quan), cài đặt CRM / SX / Lắp đặt; điều phối |
| Sale | S | Thử Sale (Kinh doanh) | `sale.localhost:5174` | CRM (Lead → Deal → Khách, báo giá, đợt thu, bàn giao SX, kế hoạch LĐ, phát sinh, báo cáo) |
| Xưởng | X | Thử Sản Xuất (Quản đốc xưởng) | `xuong.localhost:5174` | Sản xuất, Sự kiện – Lịch lắp đặt (phần xưởng thấy) |
| Lắp đặt | L | Thử Lắp Đặt (Đội lắp đặt) | `lapdat.localhost:5174` | Lắp đặt – Vận chuyển |
| Kế toán – Kho | K | Thử Kế Toán (Nhân viên + quyền riêng tạm do P cấp) | `ketoan.localhost:5174` | Kế toán, Thu mua, Kho |
| Nhân sự – Chung | H | quản trị HST, **tab riêng** | `pm.localhost:5174` | Nhân sự (hồ sơ, chức danh, tổ chức, nghỉ phép, lịch, báo cáo ngày, lương & thuế: chỉ xem), Không gian chung, Kế hoạch phòng ban |

- Vai không đúng bảng: ghi lại, thử tiếp, báo P.
- **H** dùng tài khoản quản trị nên thấy mọi nút. Ghi rõ trong đường thao tác: "quản trị thấy; vai thường cần quyền …" nếu biết.
- **K**: chờ P cấp quyền riêng (như P0 vòng 13) rồi mới bắt đầu. P đánh thức K khi xong.

## Việc P làm trước (điều phối)

- P0: cấp quyền riêng tạm cho Thử Kế Toán: Thu mua – Kho "Bật cả nhóm"; CRM "Xem" + "Xem giá trị tiền" = Toàn công ty. Ghi vào `ghi-chu-pm.md` bảng "Trả lại cuối vòng".
- P0b: **tạm bỏ "Cần tệp"** ở việc "Báo giá" (bộ nhiệm vụ Deal Phúc Đạt), và bỏ "Bắt buộc" ở trường ảnh nếu còn chặn. Lý do: Chrome của phiên thử **không chọn được tệp**, nên deal mới kẹt ở bước chốt (vòng 14). Ghi vào bảng trả lại, tick lại cuối vòng.
- Đánh thức S, K sau P0 / P0b. Cuối vòng: trả mọi thay đổi tạm, ghi "Đã trả".

## Lưu ý về mã đang chạy

- **573 + 574 chưa có hiệu lực trên CSDL dev** (vòng 14: câu chặn ở thẻ Lắp đặt vẫn là câu cũ). Vì vậy:
  - ô "Người lắp nhận lệnh" (hộp Kế hoạch của deal, hộp Bàn giao Lắp đặt của xưởng) sẽ **trống**, nút lưu mờ;
  - ghi "Không thử được — 573/574 chưa áp" rồi **đi tiếp tình huống khác**. Đừng đứng chờ.
  - Người dùng áp lại xong, PM nhắn từng phiên; khi đó chạy lại các tình huống này ở lượt 2.
- Dev chưa áp 049, 050, 267, 350: đừng kết luận về lương, cho nghỉ việc, ẩn danh hoá.
- Không chọn được tệp (ảnh, Excel): ghi "Không thử được — cần tệp", nhắn P.

## Đơn thử mới (ngành và trường hợp **chưa thử** ở vòng 13–14)

Khách giả `[THỬ-V15] …`, SĐT `0900000151`–`0900000159`, mã số thuế giả `0100000151`. Không chép tên, SĐT, địa chỉ khách thật.

| Đơn | Deal | Điểm mới cần thử |
|---|---|---|
| M1 Bếp + thiết bị | `[THỬ-V15-M1] Bếp + máy hút mùi — chị Thử Mười Lăm Một` (`0900000151`) | báo giá nhiều dòng, **chiết khấu 5%**; khách **trả một lần 100%** |
| M2 Khách quay lại | dùng lại khách `[THỬ-V13-N1]` (`0900000131`) mua thêm `[THỬ-V15-M2] Tủ giày — anh Thử Mười Ba Một` | tạo lead **trùng SĐT** khách cũ: hệ thống có báo trùng / gộp vào thẻ khách không |
| M3 Deal thua rồi mở lại | `[THỬ-V15-M3] Vách kính văn phòng — Công ty Thử Mười Lăm Ba` (`0900000153`) | chuyển **thua kèm lý do**, rồi **mở lại**; lịch sử có ghi không |
| M4 Bảo hành sau bàn giao | dùng thẻ Lắp đặt `#6` (N2, đã nghiệm thu) | khách báo lỗi bản lề: tạo **phát sinh / bảo hành** từ thẻ đã xong |
| M5 Đổi người phụ trách | `[THỬ-V15-M5] Tủ áo cánh lùa — anh Thử Mười Lăm Năm` (`0900000155`) | Sale giao lại deal cho người khác giữa chừng; người cũ còn thấy không |

## Tình huống theo phiên

**S – Sale (CRM)**
- S1 M1: tạo lead → sang deal → báo giá nhiều dòng có chiết khấu 5% → một đợt thu 100% → chốt → bàn giao SX.
- S2 M2: tạo lead trùng SĐT `0900000131`. Ghi hệ thống báo gì.
- S3 M3: deal thua kèm lý do → mở lại → xem lịch sử.
- S4 M5: đổi người phụ trách deal sang Nguyễn Quản Trị → còn thấy / sửa được không (rồi nhờ P trả lại).
- S5: hộp Kế hoạch SX & VC/LĐ trên M1 (574). Ô người trống thì ghi "chưa áp", đi tiếp.
- S6: Báo cáo CRM: lọc theo tháng, theo người; xuất CSV có không.
- S7: @Xưởng / @Lắp đặt trong bình luận deal (lặp vòng 12–14).

**X – Xưởng (Sản xuất)**
- X1: nhận lệnh M1 từ S1 → Bóc tách kỹ thuật → Gia công.
- X2: KTCL **không đạt** → quay lại Gia công. Có hỏi lý do, có ghi lịch sử không.
- X3: yêu cầu vật tư cho lệnh → xem bên Thu mua có thấy không (nhờ K).
- X4: hộp Bàn giao Lắp đặt (573) trên M1: ghi danh sách người.
- X5: lịch xưởng / lịch lắp đặt: xem lệnh M1 ở đâu.
- X6: thẻ Sản xuất có hiện **hạn gốc** và hạn hiện tại không; đổi hạn có đòi lý do không.

**L – Lắp đặt**
- L1: danh sách "Của tôi", bảng điều phối: thẻ mới hôm nay (nếu có).
- L2: thẻ `#8` (N3): lên lịch giao → giao → nghiệm thu (bị chặn thì chép câu chặn).
- L3 M4: từ thẻ `#6` đã nghiệm thu, báo lỗi bản lề → phát sinh / bảo hành.
- L4: giao nhiều chuyến (giao một phần) trên một thẻ, nếu có nút.
- L5: câu chặn khi xưởng chưa bàn giao: chép nguyên văn (kiểm L3 cũ).

**K – Kế toán – Kho**
- K1: Kế toán → Phải thu: tìm M1, ghi nhận thu 100%. Số trên deal có cập nhật không.
- K2: Công nợ quá hạn: số tổng so với tổng từng dòng (vòng 13: 778 tr so với 196 tr).
- K3: Lãi gộp của deal M1.
- K4: Mua hàng: lập đơn mua từ yêu cầu vật tư X3 → duyệt → nhận hàng **thiếu** → đóng đơn còn thiếu.
- K5: Kho: nhập kho từ đơn mua, xuất kho cho lệnh M1, kiểm kê.
- K6: huỷ một đơn mua thử: yêu cầu vật tư có bị mất không (lỗi vòng 13).

**H – Nhân sự – Chung**
- H1: thêm nhân viên thử `[THỬ-V15] Nhân Viên Mười Lăm` (không tạo tài khoản đăng nhập).
- H2: chức danh, sơ đồ tổ chức: xem nhân viên vừa thêm ở đâu.
- H3: đơn nghỉ phép cho nhân viên thử → duyệt / từ chối. Lịch có hiện không.
- H4: báo cáo ngày: mẫu, nộp, xem của người khác.
- H5: Lương & thuế: **chỉ xem** đường vào, không chạy lương.
- H6: Không gian chung: nhắn trong nhóm chỉ có tài khoản thử; Kế hoạch phòng ban: tạo một kế hoạch thử.
- H7: Chuyển phòng ban cho nhân viên thử (không đụng 4 tài khoản thử vai).

**P – PM – Hệ thống**
- P1: Phân quyền & Vai trò: xem ma trận; tìm cách cấp một quyền cho một vai (chỉ tả đường, **không lưu** trừ P0).
- P2: Nhật ký kiểm toán: tìm thao tác của Thử Sale hôm nay.
- P3: Thùng rác: xoá rồi khôi phục một thẻ thử `[THỬ-V15]`.
- P4: Cài đặt CRM / Sản xuất / Lắp đặt: tả đường tới bộ nhiệm vụ, pipeline, người mặc định cột (chỉ xem, trừ P0b).
- P5: Quy trình (workflows): xem, không bật / tắt.
- P6: Dự án → Tổng quan dự án: tìm M1, đọc hành trình.
- P7: Marketing / Mạng xã hội: **chỉ xem** đường vào; không kết nối, không gửi.

## Luật thêm của vòng này

- Chỉ đụng thẻ `[THỬ-V13]`, `[THỬ-V14]`, `[THỬ-V15]`. Không đổi cấu hình ngoài P0 / P0b. Không đổi vai 4 tài khoản thử.
- Không tạo tài khoản đăng nhập, không đổi mật khẩu, không gửi tin cho người thật, không kết nối Facebook / Zalo.
- Nhắn nhau qua SendMessage (mã phiên ở `ghi-chu-pm.md`) và Bình luận trên thẻ.
- Xong lượt 2 thì dừng, trả lời: tóm tắt 3–5 dòng, đếm Đạt / Đạt một phần / Lỗi / Không thử được, liệt kê file đường thao tác đã viết.
