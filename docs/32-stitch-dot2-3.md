# 32 — Bản vẽ Stitch cho 5 đặc tả Đợt 2–3

Lập 04/12/2026. **Trạng thái: [đề xuất].** Bản vẽ để anh Hùng xem hình khi duyệt đặc tả và trả lời phiếu. Chưa ai duyệt giao diện.
Không có code, không có migration. Người duyệt giao diện QLCV-2 vẫn [CHỜ ANH CHỐT] (CLAUDE.md 2.9).

**Đặc tả được vẽ** (đều [đề xuất], chưa duyệt):
`modules/tai-chinh-ke-toan-v2.md` (TC) · `modules/hop-dong-bao-gia.md` (HĐ) · `modules/chi-phi-ben-chiu.md` (CP) ·
`modules/giao-nhan-lap-bao-hanh.md` (GN) · `modules/quyen-giua-cong-ty.md` (QC). Phiếu câu hỏi: `nghien-cuu/phieu-trinh-anh-hung.md`.

## 1. Project Stitch

- **Project:** `8369636615145157416` — "QLCV2 · Đ2-3 Tiền, hợp đồng, giao nhận, quyền".
  Mở: https://stitch.withgoogle.com/projects/8369636615145157416
- **Design system:** `assets/bfeef2713a214835b45b03365f2e164c` (Stitch tự lập từ prompt nền của `docs/13-prompt-stitch-chung.md`: nền #f5f7fb, navy #0f172a, nhấn #2563eb, Inter).
- **Vì sao không vẽ trong project "QLCV2 · Dự án" (`7685479773920170069`):** ở project đó `list_screens` trả rỗng và lệnh sinh không trả mã màn,
  nên không ghi được id (phiên trước cũng gặp: ghi chú `ui-chi-tiet-450`, `ui-tong-quan-gon`). Project riêng còn tách khỏi các màn Đợt 1 của phiên khác.
- **Rác còn lại ở project cũ:** lần thử đầu sinh 1 màn "Đ2-3 · TC4 Tách hoá đơn, người mua riêng" (và có thể thêm tới 4 màn TC1–TC4 từ các lệnh bị hết giờ)
  trong project `7685479773920170069`, không có mã. Không dùng các màn đó; xoá tay trên Stitch nếu muốn.
- **Cách vẽ:** mỗi màn = prompt nền A + mô tả màn (mẫu B) của `docs/13-prompt-stitch-chung.md`, có danh sách "KHÔNG có".
  Mẫu sinh nhanh `GEMINI_3_5_FLASH_LITE` (mẫu mặc định hết giờ cả 4 lần thử).
- **Chưa xem ảnh từng màn.** Chỉ kiểm mã HTML của QC1. Stitch có thể vẽ lệch mô tả (thêm nút, đổi chữ). Trước khi đưa anh, mở từng màn xem lại.
- `list_screens` của project mới cũng trả rỗng; mã màn dưới đây lấy từ kết quả lệnh sinh. Xem một màn: `get_screen` với `projects/8369636615145157416/screens/<id>`.

## 2. Danh sách màn theo đặc tả (19 màn)

Ghi chú vai: Sale · KT = kế toán · GĐ = giám đốc công ty · QĐ = quản đốc xưởng · ĐP = điều phối / đội lắp · QL = quản lý nhóm.

### 2.1 Tài chính – Kế toán v2 (TC)

| Mã | Tên màn | Vai | Id màn | Chức năng | Câu phiếu |
|---|---|---|---|---|---|
| TC1 | Tiền của deal (sổ tiền, khoản "khách báo / đã xác nhận") | Sale | `83cc7aff7e284098915c4ac1a1127c8b` | C-02, C-03, C-04 | 2.2, 2.3, N-1 |
| TC2 | Kế toán – Việc cần làm (xác nhận khoản báo, đảo / chuyển, số HĐĐT) | KT | `ba969e090a194227b112828c0a74fe08` | C-01, C-03, C-04, C-05, C-10 | 2.2, 2.3, 5.1 |
| TC3 | Đề nghị hoàn tiền / đền khách (hộp thoại) | Sale → GĐ | `6c1ae89c1f4749588f4ed2b6ccad1c7c` | C-06 | 2.5, 2.7, 3.7 |
| TC4 | Tách hoá đơn, người mua riêng (hộp thoại) | KT, Sale | `a3fd87e6cb99419ab57c1c0e0798326f` | C-10 | 2.8 |

### 2.2 Hợp đồng, báo giá và giá (HĐ)

| Mã | Tên màn | Vai | Id màn | Chức năng | Câu phiếu |
|---|---|---|---|---|---|
| HĐ1 | Báo giá và hợp đồng của deal (bản hiệu lực, bản đã thay, phương án) | Sale | `bdc6dc20dff7436d8f0872bdd1e997fd` | HĐ-A, HĐ-B, HĐ-C, HĐ-D (C-08) | 2.6, HĐ-Q1 |
| HĐ2 | Chốt phụ lục và đợt tính sẵn (hộp thoại) | Sale | `1be7cd31b2ca4e91b0fff9686f3b602d` | HĐ-D, HĐ-E | 2.6, HĐ-Q1, HĐ-Q5 |
| HĐ3 | Duyệt giá | GĐ | `fb4f7f87ee984b2a88ac50569b1d06ce` | HĐ-G (C-18) | 4.1, 3.7, HĐ-Q3, HĐ-Q4 |
| HĐ4 | Thẻ Sản xuất – hạng mục đổi theo phụ lục (không giá) | QĐ | `2f202dc967a14bfebd5cefc4956a9c8b` | HĐ-F (C-09) | 2.6, 1.2, 2.9, HĐ-Q2 |

### 2.3 Chi phí, bên chịu, người phân xử (CP)

| Mã | Tên màn | Vai | Id màn | Chức năng | Câu phiếu |
|---|---|---|---|---|---|
| CP1 | Chi phí dự án và lãi gộp (khoản đòi chờ nhận, "chưa có số") | GĐ, KT | `208f95553ba644868f57d4628d4174e5` | CP-A, CP-B, CP-C, CP-D (C-16) | 2.4, 2.5 |
| CP2 | Tranh chấp – chỗ ghi chung và phân xử, **phương án C** (hai giám đốc cùng chốt) [đề xuất] | GĐ, Sale, ĐP | `04435a14f9134261aa56f1a96484f467` | BC-A…BC-D (C-17) | 3.1 C, 3.7, 6.3 |
| CP2b | Tranh chấp – **phương án B** (giám đốc công ty bán chốt một mình) | GĐ | `3853072dd3de42eb845776b23f976790` | BC-C | 3.1 B |

### 2.4 Giao nhận, nhiều lần lắp, bảo hành (GN)

| Mã | Tên màn | Vai | Id màn | Chức năng | Câu phiếu |
|---|---|---|---|---|---|
| GN1 | Bốc xe – biên bản giao nhận, **phương án B** (tích hai bên + ký) [đề xuất], điện thoại | QĐ, ĐP | `ab53fa6052934d5b8614f0cb91acf965` | Phần E (C-22) | 3.3 B, Q-GN7, Q-GN9 |
| GN1b | Bốc xe – **phương án C** (chỉ ảnh, không ký), điện thoại | QĐ | `ccbd328d684f41da874ce978c83e22c9` | Phần E | 3.3 C |
| GN2 | Lần lắp của deal (nhiều lần lắp, đơn vị đã trả lệnh, bảo hành, đợt gắn lần lắp) | Sale | `c1799d898c114a57b8fd394f7924ecc2` | Phần D (C-26), Phần B (C-24) | 6.2, 4.2, 1.4, 2.1, Q-GN4…Q-GN6 |
| GN3 | Quản đốc – cần trả lời (ngày lắp sớm, dừng lệnh, hạng mục đổi, lịch lấy hàng sát ngày), điện thoại | QĐ | `c9f0c786cf2048939996012a9def04b7` | Phần C (C-31); nối QC-5, HĐ-F | 6.5, 1.5, 2.6, Q-GN3 |

### 2.5 Quyền giữa công ty và người dự phòng (QC)

| Mã | Tên màn | Vai | Id màn | Chức năng | Câu phiếu |
|---|---|---|---|---|---|
| QC1 | Chờ tôi duyệt (xin mở cổng, bàn giao trước cọc, hoàn tiền), điện thoại | KT, GĐ | `f163a1f6c08544ed873643247cf5e229` | QC-6 (C-12); GN Phần A (C-13); TC C-06 | 2.1, 2.9, 3.2, 3.5, 2.7, Q-GN1 |
| QC2 | Sale xem thẻ xưởng công ty khác (bản hẹp, chỉ đọc, trao đổi với xưởng) | Sale | `77cc2b12884745619f4ba016c8aa7016` | QC-2 (C-33) | 1.1, 1.3, QC-2b |
| QC3 | Ai thấy gì giữa các công ty (bảng để anh duyệt) | anh Hùng | `46fe4d2e99f645aaa38e5bd682570894` | QC-1…QC-4; CP mục 3.5 | 1.1, 1.2, 1.3, 2.4, 2.9, QC-4b |
| QC4 | Deal chưa có người giữ và người dự phòng | QL | `61d02efb02b2480b87adb63f40d98480` | QC-7 (C-36) | 3.4, QC-7b, QC-7c |

**QC1 gộp ba loại duyệt vào một danh sách trên điện thoại.** Đây là chọn của bản vẽ: các đặc tả vẫn có trang riêng
("Ngoại lệ tiền chờ duyệt", Kế toán, Duyệt giá). Giữ như đặc tả thì mỗi loại một trang; bản vẽ chỉ là cửa vào từ chuông.

## 3. Theo câu phiếu trình

| Câu phiếu | Màn minh hoạ |
|---|---|
| 1.1 Sale xem / giao việc thẻ công ty khác | QC2, QC3 |
| 1.2 Xưởng công ty khác thấy gì từ deal | HĐ4 (dòng "Cọc: đã xác nhận", không giá), QC3 |
| 1.3 Sale thấy trạng thái thẻ xưởng; xưởng thấy tên dự án | QC2, QC3 |
| 1.4 Đổi đơn vị lắp: tại chỗ hay thẻ mới | GN2 (dòng "Đã trả lệnh" + "Chọn đơn vị mới") |
| 1.5 Deal huỷ / dừng: khoá thẻ công ty khác | GN3 (thẻ "Đề nghị dừng lệnh") |
| 2.1 Cổng giao chặn khi chưa trả đủ | QC1, GN2 (đợt gắn lần lắp) |
| 2.2 Ai ghi tiền, có xoá được không | TC1, TC2 |
| 2.3 Kế toán xem tiền cả công ty | TC2, TC1 |
| 2.4 Ai thấy giá vốn, lãi gộp | CP1, QC3 |
| 2.5 Tách tiền chi ra khỏi thu thêm | TC3, CP1 |
| 2.6 Bản hiệu lực và phụ lục | HĐ1, HĐ2, HĐ4, GN3 |
| 2.7 Hoàn tiền, người duyệt | TC3, QC1 |
| 2.8 Tách hoá đơn, hoá đơn điện tử | TC4, TC2 |
| 2.9 Bàn giao khi chưa có cọc | QC1, HĐ4, QC3 |
| 3.1 Ai chốt tranh chấp | CP2 (phương án C), CP2b (phương án B) |
| 3.2 Ai cho xe chạy khi chưa qua cổng | QC1 |
| 3.3 Biên bản giao nhận lúc bốc xe | GN1 (phương án B), GN1b (phương án C) |
| 3.4 Sale vắng / nghỉ: ai nhận deal | QC4 |
| 3.5 Xe chạy sớm: ai duyệt mở cổng | QC1 (hạn "cuối giờ làm hôm trước") |
| 3.7 Ngưỡng lên anh | TC3, HĐ3, CP2 |
| 4.1 Sale tự giảm giá tới đâu | HĐ3 (thanh cộng dồn 5%) |
| 4.2 Bảo hành | GN2 (dòng BH1 "Miễn phí – còn bảo hành tới …") |
| 5.1 Duyệt đặc tả Kế toán | TC2 |
| 6.2 Hạn gốc khi phụ lục / lắp nhiều lần | GN2, HĐ2 |
| 6.3 Tách bên gây trễ | CP2 (bộ chọn bên) |
| 6.5 Dời lịch sát ngày: hỏi xưởng trước | GN3 |

Câu phiếu **không có màn**: 4.3 (bảng phí công trình), 5.2–5.5, 6.1, 6.4, nhóm 7. Những câu này không đổi giao diện đủ rõ để cần hình,
hoặc thuộc đặc tả khác.

## 4. Chưa vẽ (chức năng có màn trong đặc tả nhưng chưa có bản vẽ)

- TC: **C-21** đối soát sao kê, sổ quỹ, chốt kỳ, xuất tệp thuế (chờ phiếu 5.1; nên vẽ khi anh chọn 5.1 B/C).
- HĐ: bảng "So sánh phương án" (HĐ-B bước 3); hộp "Xin duyệt giá" phía Sale (HĐ-G bước 1; HĐ3 đã có phía giám đốc).
- CP: hộp "Ghi chi phí / báo sự cố" có bộ chọn bên (BC-A); trang danh sách Tranh chấp; CP-E hoa hồng (đặc tả để sau).
- GN: phía điều phối "Xin mở cổng" và "Trả lệnh" (Phần A, B: chỉ vẽ phía người duyệt và Sale); khối "Đóng gói" + in tem (Phần E); hộp "Yêu cầu bảo hành" (Phần D: chỉ có nút); biên bản ngược.
- QC: hộp bàn giao có "Ghi chú cho xưởng" (QC-1); dải đề nghị dừng trên thẻ desktop (QC-5, đã có bản điện thoại trong GN3); QC-8 … QC-12.

## 5. Việc tiếp theo (không làm trong phiên này)

- Mở từng màn trên Stitch, đối chiếu mô tả; màn lệch thì sinh lại (không dùng `edit_screens`, theo `docs/13-prompt-stitch-chung.md`).
- Khi anh trả lời phiếu: xoá phương án không chọn (CP2/CP2b, GN1/GN1b), cập nhật bảng này.
