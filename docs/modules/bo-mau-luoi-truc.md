# Bộ mẫu theo ô luồng × chặng của trục chính: đặc tả

Lập 19/12/2026, nhánh `viec/pkmax-bit` trên commit `afeea24`. **Phiên bản: v0.3.**
**Trạng thái: [pkmax-bit 19/12] "Duyệt đề xuất" — duyệt luật BM1–BM9 và đề xuất ở 4 câu mục 9 (giai đoạn phát triển; anh Hùng chưa duyệt).** Đợt 1 có mã: migration 649 (đã áp dev 19/12). v0.3: BM10–BM11 [pkmax-bit 19/12 "làm theo đề xuất, cho thêm việc ở chặng chưa tới, thêm ô ở các trục để thẻ dự án"], migration 650 (đã áp dev 19/12).

**Phạm vi:** một bộ mẫu cho cả dự án, mỗi việc mẫu gắn một **ô** của lưới trục chính (luồng × chặng). Dự án tới chặng nào thì việc của các ô ở chặng đó tự có hạn, người làm.
**Không làm:** tự gửi đơn / lệnh khi tới chặng; tạo thẻ mới từ ô lưới; đổi trục 10 chặng; sửa bộ nhiệm vụ của thẻ Sản xuất, Lắp đặt.
**Nền xây:** bộ nhiệm vụ 140 / 235 / 236 (`module_viec_mau`, `module_viec_bo`, `ban_ghi_viec_bo`, việc chờ giai đoạn `cho_giai_doan`); trục chính 610 (`module_buoc.chang_truc`), lưới 619 / 621 (`luoi_truc_du_an`); phiếu phát sinh liên vai 538 (gửi việc sang vai / công ty khác).
**Cổng:** việc của luồng "Thực hiện hứa" đi sang công ty sản xuất, lắp đặt → đụng quyền giữa hai công ty: Claude phiên mới + Codex 0 CHẶN, test chéo công ty (`CLAUDE.md` 2.5).
**Ranh giới:** `don-qua-crm-xuong.md` (đơn sang CRM công ty sản xuất); `quyen-giua-cong-ty.md` (QC-8 PM giao việc trên thẻ công ty khác: chưa duyệt); phần Sản xuất chờ v0.3 (`CLAUDE.md` 2.1) — bản này không thêm nghiệp vụ trong xưởng.
**Nguồn đã đọc:** 140, 235, 236, 610, 621 (`luoi_truc_du_an`), `frontend/src/lib/trucChinh.js`. Chưa đọc: 538 chi tiết, `docs/36`, `du-an-truc-chinh.md` (ở nhánh máy khác).

---

## 0. Hiện trạng

| Thứ | Ở đâu | Ghi chú |
|---|---|---|
| Bộ nhiệm vụ | `module_viec_bo` (236), `module_viec_mau` (140) | Mẫu gắn **cột** (`ma_chuan`) của một mục (CRM, Sản xuất, Lắp đặt). Thẻ vào bộ giai đoạn → sinh cả bộ, việc của cột chưa tới là "chờ giai đoạn" (235) |
| Lưới trục chính | `luoi_truc_du_an` (621), `trucChinh.js` | Luồng suy từ thẻ: việc thẻ CRM → Hứa; thẻ Sản xuất / Lắp đặt → Thực hiện hứa; việc kế toán → Công nợ; yêu cầu vật tư → Mua hàng. Chặng của việc CRM = cột có cờ `chang_truc` gần nhất phía trước cột của việc |
| Chặng trục | `module_buoc.chang_truc` (610) | Chỉ cột CRM gắn được, chỉ 5 chặng đầu (Cọc … Chốt bản vẽ). Chặng 6–10 suy từ thẻ Sản xuất / Lắp đặt / tiền |

Hệ quả: ô Thực hiện hứa, Công nợ, Mua hàng **không có mẫu nào**; chỉ ô Hứa có việc mẫu, và chỉ qua cột CRM.

## 1. Tư tưởng hoá

Sale (PM) nhìn một lưới mà biết ở mỗi chặng **ai phải làm gì**, không phải nhớ. Mẫu đặt một lần cho cả công ty; dự án tới đâu việc tới đó.
**Một chỉ số:** số dự án có ô "trống việc" ở chặng đang làm (đích = 0 với ô có mẫu).
**Ranh giới không vượt:** không tạo thẳng việc trên thẻ của **công ty khác**; không mở dữ liệu khách lẻ cho công ty khác qua việc mẫu.

## 2. Công thức hoá

| Mã | Nếu | Thì | Tứ hợp | Trạng thái |
|---|---|---|---|---|
| BM1 | Quản trị công ty bán soạn "Bộ mẫu dự án" | Mỗi việc mẫu có: luồng (Hứa / Thực hiện hứa / Công nợ / Mua hàng), chặng (1 trong 10), tên, hạn = N ngày kể từ lúc dự án vào chặng, vai làm (Sale, kế toán, phụ trách thẻ Sản xuất, phụ trách thẻ Lắp đặt, người cụ thể) | Lý | [đề xuất] |
| BM2 | Deal thành dự án (đã chốt hoặc có thẻ nối) | Gắn bộ mẫu dự án mặc định của công ty; sinh mọi việc dạng "chờ chặng" như 235 | Lý | [đề xuất] |
| BM3 | Dự án vào một chặng (chặng tính như `changLuoi`) | Việc chờ của các ô ở chặng đó được kích hoạt: hạn, người làm, báo người làm | Tình | [đề xuất] |
| BM4 | Việc mẫu luồng **Hứa / Công nợ** | Nằm trên deal (công ty bán). Công nợ giao vai kế toán của công ty bán | Lệ | [đề xuất] |
| BM5 | Việc mẫu luồng **Thực hiện hứa**, thẻ Sản xuất / Lắp đặt **cùng công ty** với deal | Nằm trên thẻ đó, người làm = phụ trách thẻ | Lý | [đề xuất] |
| BM6 | Việc mẫu luồng **Thực hiện hứa**, thẻ ở **công ty khác** (hoặc mới là đơn chờ ở CRM xưởng) | **Không tạo thẳng.** Ô hiện việc dạng "đề nghị" của Sale; bên kia nhận thì việc sinh trên thẻ của họ (như đề nghị đổi hạn 415 / phiếu liên vai 538) | Pháp, Lệ (công ty khác tự quyết việc của mình) | [đề xuất], cần chốt câu 2 |
| BM7 | Việc mẫu luồng **Mua hàng** | Không sinh việc; ô ghi "cần yêu cầu vật tư …" để Sale bấm tạo yêu cầu (chưa tự tạo yêu cầu vật tư) | Lý | [đề xuất] |
| BM8 | Dự án đi lùi chặng, hoặc dừng / huỷ | Việc đã kích hoạt giữ nguyên; việc chờ của dự án huỷ đóng theo luật dừng hiện có | Lệ | [đề xuất] |
| BM9 | Thẻ đã có bộ nhiệm vụ cũ (theo cột) | Giữ nguyên, chạy song song; một mẫu chỉ sinh một việc mỗi dự án | Lệ | [đề xuất], cần chốt câu 1 |
| BM10 | Người có quyền sửa thẻ bấm một ô của lưới (cả chặng chưa tới) | Thêm việc vào ô đó: luồng phải hợp thẻ (deal ↔ Hứa / Công nợ; thẻ Sản xuất / Lắp đặt ↔ Thực hiện hứa); người làm trống = phụ trách thẻ. Chặng sau chặng hiện tại → việc chờ, dự án tới chặng thì tự mở (giữ hạn, người làm). Sửa tên / hạn, xoá ngay trên ô. Quyền = quyền sửa thẻ hiện có (`luu_viec_ban_ghi`, `xoa_viec_ban_ghi`) | Tình, Pháp (công ty khác không có quyền sửa thẻ thì không thêm được) | [pkmax-bit 19/12] |
| BM11 | Dự án có deal, thẻ Sản xuất, Lắp đặt, đơn chờ ở CRM xưởng | Mỗi thẻ hiện thành chip ở ô của chặng nó đang đứng (deal ở Hứa; Sản xuất ở Thực hiện hứa × Sản xuất; Lắp đặt ở Chờ giao / Đang lắp; đơn chờ ở Thực hiện hứa × Sản xuất, nét đứt). Bấm chip mở thẻ nếu có quyền xem | Tình | [pkmax-bit 19/12] |

## 3. Số hoá

- Bảng mới `du_an_viec_mau` (công ty, bộ, luồng, chặng, tên, mô tả, hạn ngày, vai, người cụ thể, thứ tự) hoặc mở rộng `module_viec_mau` thêm `luong`, `chang` — chọn ở đợt 1 (mục 8).
- Việc sinh ra là `ban_ghi_viec` thường (có `mau_id`), thêm `chang_truc` để lưới xếp đúng ô không cần suy từ cột.
- Đề nghị sang công ty khác (BM6): dùng lại cơ chế đề nghị có người nhận / từ chối; không bảng mới nếu 538 đủ.

| Vai | Thấy thêm | Làm thêm |
|---|---|---|
| Quản trị công ty bán | Trang soạn bộ mẫu dự án | Soạn, sửa, đặt mặc định |
| Sale | Việc mẫu ở mọi ô của dự án mình | Gửi đề nghị việc sang công ty khác |
| Người công ty sản xuất / lắp đặt | Đề nghị việc từ Sale (tên việc, hạn; không tiền, không khách lẻ) | Nhận / từ chối |

## 4. Hiện thực hoá

- Cài đặt → "Bộ mẫu dự án": bảng lưới 4 luồng × 10 chặng, mỗi ô một danh sách việc mẫu (kéo thả, sửa tại ô).
- Chi tiết dự án: ô của chặng chưa tới hiện việc mờ ("chờ chặng"); tới chặng thì sáng lên.
- Không có AI trong luồng này.

## 5. Báo cáo hoá

Đếm việc mẫu quá hạn theo ô; ô có mẫu mà dự án đang ở chặng đó chưa có việc (bù thiếu như `bu_viec_mau`).

## 6. Sửa chữa hoá

Sửa bộ mẫu không đổi việc đã sinh. Có nút "Bù việc mẫu" cho dự án đang chạy (như 140).

## 7. Kiểm chứng (xong khi)

| Mã | Xong khi | Kiểm bằng | Test |
|---|---|---|---|
| BM-X1 | Chỉ quản trị hệ sinh thái lưu / xoá mẫu; luồng chỉ Hứa, Công nợ; chặng thuộc 10 chặng | Test SQL; test backend | `database/tests/649_bo_mau_du_an.test.sql` mục 1, 5 |
| BM-X2 | Deal vào pipeline Deal → sinh mọi việc mẫu của công ty dạng chờ; chặng đã tới mở ngay (hạn, người) | Test SQL | `database/tests/649_bo_mau_du_an.test.sql` mục 2 |
| BM-X3 | Đổi cột / có thẻ Sản xuất → mở tiếp việc các chặng đã tới, đúng vai (Sale, kế toán), người làm được báo; đi lùi không thu hồi | Test SQL | `database/tests/649_bo_mau_du_an.test.sql` mục 3 |
| BM-X4 | Lưới xếp việc mẫu đúng ô, cờ `cho` chỉ khi đang chờ; việc chờ không tính vào xong / tổng | Test SQL; test giao diện | `database/tests/649_bo_mau_du_an.test.sql` mục 4 |
| BM-X5 | Lead, công ty khác, mẫu đã xoá: không sinh / không đọc / việc đã sinh giữ nguyên | Test SQL | `database/tests/649_bo_mau_du_an.test.sql` mục 5 |
| BM-X6 | Thêm việc vào ô: chặng chưa tới thành việc chờ, tới chặng thì mở; sai luồng / sai chặng / tên trống bị chặn; người công ty khác bị chặn; hàm mở việc là nội bộ; lưới xếp đúng ô kèm cờ `cho`. Chip thẻ đúng ô | Test SQL; test backend; test giao diện | `database/tests/649_bo_mau_du_an.test.sql` mục 6; `backend/tests/viecMau.test.js` (650); `frontend/src/lib/trucChinh.test.js` (`viTriThe`) |

## 8. Chia đợt

| Đợt | Gồm | Cần chốt trước | Hợp đồng đổi | Migration | Trạng thái |
|---|---|---|---|---|---|
| 1 | BM1–BM4, BM8, BM9: mẫu ô **Hứa / Công nợ** (việc nằm trên deal). **BM5 dời sang đợt 2**: việc trên thẻ Sản xuất là thêm nghiệp vụ trong phần Sản xuất, đang dừng xây chờ v0.3 (`CLAUDE.md` 2.1). Vai "người cụ thể" chưa làm | Đã chốt | `luoi_truc_du_an` trả thêm cờ `cho` cho việc đang chờ (chỉ khi chờ); route `/cai-dat-module/du-an-viec-mau` (GET, POST, PUT, DELETE); tab "Bộ mẫu dự án" ở Cài đặt CRM | 649 | Mã xong, chưa soát, chưa áp dev |
| 2 | BM5 (thẻ Sản xuất / Lắp đặt cùng công ty), BM6 (đề nghị việc sang công ty khác) | Sản xuất v0.3 được duyệt | Chưa định | — | Chưa làm |
| 3 | BM7: mẫu vật tư | Câu 4 | Chưa định | — | Chưa làm |
| 1b | BM10, BM11: thêm / sửa / xoá việc trên ô lưới; chip thẻ trong ô | Đã chốt | `ban_ghi_viec.luong` nhận thêm `lam`; hàm `them_viec_o`; route `POST /ban-ghi/:id/viec-o` | 650 | Mã xong, đã áp dev, chưa soát |

## 9. Cần chốt

| # | Câu | Phương án | Đề xuất | Trong lúc chờ | Ai chốt |
|---|---|---|---|---|---|
| 1 | Bộ mẫu dự án thay bộ nhiệm vụ theo cột CRM, hay chạy song song | Thay / song song | Song song, đợt sau gộp | — | **Đã chốt: song song** [pkmax-bit 19/12] |
| 2 | Việc luồng Thực hiện hứa ở công ty khác: đề nghị có người nhận, hay chỉ hiện để Sale nhắc | Đề nghị / chỉ hiện | Đề nghị (giữ "công ty khác tự quyết") | — | **Đã chốt: đề nghị** [pkmax-bit 19/12]; anh Hùng nếu đụng quyền thật |
| 3 | Bộ mẫu theo công ty bán, hay theo loại sản phẩm (Phân loại) | Công ty / công ty + loại | Công ty + loại | — | **Đã chốt: công ty + Phân loại** [pkmax-bit 19/12]. Làm: có mẫu đúng Phân loại của deal thì chỉ dùng các mẫu đó, không thì mẫu "mọi loại"; Phân loại đọc lúc sinh (`phan_loai_the`) |
| 4 | Mẫu Mua hàng có tự tạo yêu cầu vật tư không | Có / không | Không (chỉ nhắc) | — | **Đã chốt: không** [pkmax-bit 19/12] |

## 10. Giới hạn

- Quyền soạn mẫu: **quản trị hệ sinh thái** (như bộ nhiệm vụ 140), không phải quản trị công ty như bảng mục 3 ghi.
- Phân loại của deal đọc lúc sinh việc. Deal được gắn Phân loại sau đó thì bộ việc đã sinh không đổi.
- Chặng "Chờ thu tiền" / "Hoàn thành" tính theo hoá đơn chưa huỷ trừ khoản thu (như `ds_du_an`), chỉ khi Lắp đặt đã xong.
- Xoá mẫu: việc chờ đã sinh giữ lại nhưng không còn tự mở.
- 649 viết lại `luoi_truc_du_an` (thân 621); CSDL dev chưa kiểm có bản 621 chưa.
- Chưa đọc 538 đủ để biết dùng lại được cho BM6 hay không.
- Chặng 6–10 hiện suy từ thẻ, không gắn cờ cột được; BM3 dựa vào cách tính chặng của trang dự án (`changLuoi`), nên chặng "Sản xuất" chỉ tới khi có thẻ Sản xuất.
- Phần Sản xuất chờ v0.3: mẫu việc trên thẻ Sản xuất cùng công ty (BM5) có thể phải chờ.
- BM10 ở luồng Thực hiện hứa chỉ thêm việc tay lên thẻ Sản xuất / Lắp đặt mà người bấm đã có quyền sửa (như thêm việc ở thẻ hôm nay); không thêm nghiệp vụ xưởng. Thẻ công ty khác: ô không có nút thêm, chờ BM6.
- Từ 649, việc "chờ giai đoạn" của bộ nhiệm vụ cũ (235) hiện mờ trên lưới và không tính vào số xong / tổng.

## Lịch sử phiên bản

| Phiên bản | Ngày | Đổi gì | Ai duyệt (nguyên văn) |
|---|---|---|---|
| v0.1 | 19/12/2026 | Bản đầu | pkmax-bit chọn hướng: "Mẫu theo ô luồng × chặng"; luật chi tiết chưa duyệt |
| v0.2 | 19/12/2026 | Duyệt; chốt 4 câu mục 9; đợt 1 thu về Hứa + Công nợ (BM5 sang đợt 2); thêm mã tiêu chí BM-X1…X5; mã 649 | pkmax-bit: "Duyệt đề xuất" |
| v0.3 | 19/12/2026 | Thêm BM10 (thêm / sửa / xoá việc trên ô, cả chặng chưa tới), BM11 (chip thẻ trong ô), BM-X6; bỏ "nút + trên ô" khỏi "Không làm"; mã 650 | pkmax-bit: "làm theo đề xuất, cho thêm việc ở chặng chưa tới, thêm ô ở các trục để thẻ dự án" |
