# ADR-0001: Nền xây phần mềm mới là QLCV-2, lấy lõi tư tưởng và xương sống của main2

> **ADR đầu tiên của repo này.** Trước đây repo chưa có thư mục `docs/adr`. ADR này cùng nội dung quyết định với **ADR-0033** của repo cũ `backen-pixel/Quanlycongviec` (file `docs/adr/0033-nen-xay-qlcv2.md`).

- **Trạng thái:** Đã chốt 23/11/2026 (anh Hùng). ADR này ghi lại quyết định anh đã nói và cách hiểu anh đã duyệt. Nó không cấp quyền xây, chạy migration hay deploy.
- **Ngày:** 2026-11-23 · **Phiếu:** T-466 (ghi DR-1 của T-464) · **Người soạn:** đội AI, theo phiếu của PM.
- **Số ADR:** 0001 ở repo này. Bản ở repo cũ là 0033 (bỏ 0031, 0032 vì nhánh `main2` của repo cũ đã dùng).
- **Ký hiệu:** Q1: = repo cũ `Quanlycongviec`, nhánh `main` @`71e70349`. A29 = Q1:`docs/adr/0029-kien-truc-dich-module-du-an.md`; A30 = Q1:`docs/adr/0030-kien-truc-bat-thuc.md`; KTĐ = Q1:`docs/architecture/target-architecture-v2-module-du-an.md`; gap = Q1:`docs/modules/san-xuat-gap.md` (T-464); ADR-02 = `.team/quyet-dinh/ADR-QLCV2-02-xuong-main1-tu-tuong-main2.md`; T-452 = `.team/quyet-dinh/T-452-tu-tuong-cot-loi-qlcv2.md`; CNN = `.team/can-con-nguoi.md`. Đường dẫn không có tiền tố là của repo này.
- **Lưu ý khi đọc trong repo:** `docs/modules/san-xuat.md` (đặc tả Sản xuất v0.2) **chưa có trong repo này** — chỉ đưa vào khi anh duyệt đặc tả. Các tham chiếu Q1:, CNN, board, gap và link Claude Docs là nguồn ngoài repo (sổ đội AI, tài liệu riêng của anh), giữ để đối chiếu.
- **Tham chiếu ngoài repo:** `.team/...` là sổ của đội AI trên máy PM, không nằm trong repo nào.

---

## 0. Bối cảnh

### 0.1 Hai nguồn đang lệch nhau

T-464 đã chỉ ra chỗ lệch này (gap:64, 573, 583, 650).

- **Repo cũ** cho xây phần mềm mới trên CSDL mới (A29:64), và cấm thêm tính năng ở nền cũ (A29:77). Nhưng repo cũ không nói phần mềm mới nằm ở repo nào.
  - Các chỗ nhắc main2 chỉ coi main2 là **nguồn của quyết định D2 sửa** (main2 `docs/architecture/toan-bo/README.md` mục 8.0): A29:62; Q1:`docs/architecture/lo-trinh-xay-moi-cach-lai.md:3`; Q1:`AGENTS.md:146`; Q1:`CLAUDE.md:32`; A30:434.
  - Tài liệu luật main 1 coi **main 2 là đích chuyển dữ liệu ngày X**: Q1:`docs/ai-handoff/luat-db-main1/LUAT-main1-tong-hop-chuyen-db.md:76,90-91` ("phần còn lại ghi thành khóa luật của main 2 … và chờ ngày X"); Q1:`docs/ai-handoff/luat-db-main1/LUAT-main1-nhiem-vu-dev.md:32,43,265-267` (nhãn "[HOÃN → main 2]", "Đối soát với main 2").
  - Repo cũ không nhắc QLCV-2 (gap:574).
- **Sổ đội (`.team`)** trỏ QLCV-2. ADR-02 viết: "QLCV-2 là phần mềm chạy thật duy nhất. main 1 chạy tới ngày chuyển dữ liệu. main 2 dừng viết mới, là kho luật đã nghĩ xong" (ADR-02:18-19). File này chưa nằm trong repo nào.

### 0.2 Quyết định 20/11/2026 (ADR-02)

- 20/11 16:00 anh nói: "QLCV-2 LÀ ĐÍCH = xương main 1 + tư tưởng main 2" (`.team/board.md:718`). 16:20 anh chọn "Dừng, dồn sức QLCV-2" (`.team/board.md:720-721`).
- Lời anh nguyên văn ghi ở ADR-02:37-39: "kiến trúc phải biết rằng làm ở qlcv 2 là bao gồm xương từ main 1 và tư tưởng từ main 2 vào qlcv 2 …".
- ADR-02 chọn phương án C: **Móng QLCV-2 → Phòng theo main 1 → Nội quy của main 2** (ADR-02:74, 212-214).
  - Móng = khung chung của QLCV-2 (ADR-02:49).
  - Phòng = "xương từ main 1": đối tượng, luồng, tên gọi, dữ liệu như main 1 (ADR-02:50).
  - Nội quy = "tư tưởng từ main 2": luật, quyền, an toàn tiền, bài học lỗi (ADR-02:51).
- ADR-02 đã ghi rằng chữ "xương" trong lời anh dùng cho hai thứ (ADR-02:45).

### 0.3 Lời anh ngày 23/11/2026

Anh gửi đặc tả Sản xuất v0.2 (https://claude.ai/artifact/Pu1C3QUuENLd69FWNdBvYf). Bảng "Anh đã chốt ngày 23/11" ghi:

> Nền xây | QLCV-2, lấy lõi tư tưởng và xương sống của main2

(bản chép `docs/modules/san-xuat.md:380`; sổ đội CNN:4007). Phần việc cho Claude Code trong cùng đặc tả viết: anh Hùng chốt 23/11 "xây ở QLCV-2, lấy lõi tư tưởng và xương sống của main2" (`docs/modules/san-xuat.md:429-430`).

Sổ đội ghi điểm cần làm rõ: câu này khác chữ với ADR-02 ("xương từ main 1 + tư tưởng từ main 2") (CNN:4009).

### 0.4 Cách hiểu anh đã duyệt

PM trình cách hiểu trong kế hoạch T-466. Anh trả lời "Duyệt, chạy đi" lúc 13:35 ngày 23/11 (`.team/board.md:810`).

---

## 1. Quyết định

**D1. Phần mềm mới xây ở QLCV-2** (repo này, `backen-pixel/Quanlycongviec-2`). Mọi tính năng mới, kể cả phân hệ Sản xuất, đặt ở đây. Không xây tính năng mới ở repo cũ (nhánh `main`) hay ở nhánh `main2`.

**D2. Hai câu của anh (20/11 và 23/11) không mâu thuẫn.** Chữ "xương" chỉ hai thứ khác nhau:

| Lời anh | Nghĩa | Đặt ở đâu trong QLCV-2 |
|---|---|---|
| "xương sống của main2" (23/11) | Tư tưởng **DỰ ÁN LÀ XƯƠNG SỐNG**, chạy từ lúc nhận cọc tới hết bảo hành (KTĐ:10; A29:111). Kèm **điểm chốt**, **sổ quyết định**, **luật có phiên bản**, tức kiến trúc 4 tầng của A30 (A30:16-21; sổ điểm chốt A30:103; luật có phiên bản A30:145; sổ quyết định A30:161) | Cơ chế vào **Móng**: cửa ghi chuẩn, nhật ký không xoá, bảng luật có phiên bản, chỗ cắm gốc Dự án (ADR-02:231-233, 327). Luật cụ thể vào **Nội quy** (ADR-02:283) |
| "xương từ main 1" (20/11) | **CẤU TRÚC DỮ LIỆU VÀ LUỒNG NGƯỜI DÙNG** đã quen của main 1 | **Phòng** (ADR-02:50, 265). Giữ để chuyển dữ liệu cũ sang cho khớp |
| "lõi tư tưởng … của main2" (23/11), "tư tưởng từ main 2" (20/11) | Luật main2 đã nghĩ xong: 7 tư tưởng của T-452 (T-452:50-278), ma trận quyền 18 miền, quyết định A1–A17, luật chuyển dữ liệu D1–D9 (ADR-02:63-66) | **Nội quy**; một phần cơ chế vào Móng như hàng đầu |

Hàng thứ ba do đội ghi thêm cho đủ ba cụm chữ. Nó không thêm nghĩa mới: dùng đúng nghĩa "tư tưởng từ main 2" của ADR-02:51.

**D3. Giữ nguyên hướng và thứ tự của ADR-02** (Móng → Phòng → Nội quy; luật một chiều ở ADR-02 mục 6). ADR này không đổi hướng. Nó chỉ đưa quyết định vào repo và làm rõ chữ. Vì vậy không cần ra bản mới của ADR-02 theo luật 6.3 (ADR-02:316).

**D4. Tài liệu "Tư tưởng cốt lõi QLCV-2" (T-452, 20/11) được hiểu theo ADR này.** Bản trong repo: `docs/13-bay-tu-tuong-cot-loi.md`.
- **Giữ:** 7 tư tưởng TT1–TT7 (T-452:50-278). Đây là "lõi tư tưởng" của main2. TT1 "Bốn tầng: cửa vào → điểm chốt → quyền → sổ" (T-452:50) và TT3 "Dự án là xương sống, từ cọc tới hết bảo hành" (T-452:171) chính là "xương sống của main2" ở D2.
- **Không còn áp dụng:** câu "phần mềm mới làm trên main2" (T-452:8) và phụ lục "main2 làm nền" (T-452:413). Hai chỗ này ADR-02 đã thay (ADR-02:7-8). ADR này xác nhận lại.
- Thứ tự ở T-452 mục 5 đã được ADR-02 thay (ADR-02:8).
- Khi đưa T-452 vào repo này, sửa đoạn đầu cho khớp D1 và trỏ về ADR này.

**D5. Thay các chỗ trong repo cũ đang trỏ main2 làm nền mới:**
- A29:62, Q1:`docs/architecture/lo-trinh-xay-moi-cach-lai.md:3`, Q1:`AGENTS.md:146`, Q1:`CLAUDE.md:32`, A30:434: phần "main2 là nguồn của quyết định D2 sửa" giữ nguyên, vì đó là lịch sử ngày 06/11. Còn "phần mềm mới" mà D2 sửa nói tới (A29:64; Q1:`docs/architecture/lo-trinh-xay-moi-cach-lai.md:6`) **từ nay là QLCV-2**, theo ADR này.
- Q1:`LUAT-main1-tong-hop-chuyen-db.md:76,90-91` và Q1:`LUAT-main1-nhiem-vu-dev.md:32,43,265-267`: đích chuyển ngày X **đổi từ main 2 sang QLCV-2**. Luật main 2 vẫn là kho để tra.
  - **Chưa chắc:** tên khoá luật đích ở QLCV-2 có trùng `rule_keys` của main 2 không. Lý do: bảng luật có phiên bản của QLCV-2 thuộc Móng, chưa gộp (`.team/phat-trien/T-454-mong-san-sang.md:3` ghi nhánh "CHƯA push").
- Phiếu này không sửa các file trên (phạm vi chỉ có hai file ADR). Khi thấy lệch, theo ADR này.

---

## 2. Phương án đã xét

Theo DR-1 của T-464 (gap:650):

| Phương án | Kết luận | Lý do |
|---|---|---|
| (a) QLCV-2 | **Chọn** | Lời anh 20/11 và 23/11 |
| (b) main2 | Không chọn | main2 nằm trên CSDL cũ 354 bảng của main 1, bảng cũ phải sống chung (ADR-02:211). Anh đã chọn "Dừng, dồn sức QLCV-2" (`.team/board.md:720-721`) |
| (c) Phần mềm cũ | Không chọn | D2 sửa cấm tính năng mới ở nền cũ (A29:77) |

---

## 3. Hệ quả

1. **Phần mềm cũ chỉ sửa lỗi, không thêm tính năng.** Đây là D2 sửa của ADR-0029: "Nền cũ trong thời gian xây: CHỈ sửa lỗi + chặn mất dữ liệu, không tính năng mới" (A29:77; cũng ở Q1:`AGENTS.md:146`, Q1:`CLAUDE.md:32`; ADR-02:333). Việc vá lộ dữ liệu khách vẫn làm ở repo cũ (gap:664 DR-12; CNN:4002-4004).
2. **Phân hệ Sản xuất xây ở repo này, chỉ sau khi anh duyệt đặc tả.**
   - v0.2 đang là "bản nháp, chưa duyệt" (`docs/modules/san-xuat.md:1`).
   - Trước khi duyệt thì không xây thêm phần Sản xuất ở QLCV-2 (anh chốt 23/11: CNN:3998, 4000; gap:566).
   - Hiện repo này chưa có bảng, hàm, API hay màn riêng nào của Sản xuất (gap:183, đo ở `main` @`1eeb378`).
   - Thứ tự gợi ý sau khi duyệt: Móng K1–K12 → K15 (lịch), K17 (hai công ty) → chốt DR-8 (gap:585-589; `.team/quyet-dinh/ADR-QLCV2-03-san-xuat.md:541-556`).
3. **Nhánh `main2` chỉ đọc, làm kho luật.** Không mở việc mới ở đó (ADR-02:18-19, 322).
4. **Đặc tả mới viết cho QLCV-2 và có mục "Nền xây".** Mẫu: `docs/modules/san-xuat.md:11`. Điểm lệch số 2 của T-464 cũng đòi điều này (gap:705).
5. **Chuyển dữ liệu:** dữ liệu của main 1 chuyển sang QLCV-2. Phòng giữ cấu trúc và luồng của main 1 để dữ liệu cũ khớp (D2).
6. **Không đổi các luật quy trình:** production chỉ đọc; migration theo quy trình; mỗi lần chuyển thật anh duyệt (A29:64, 77).

---

## 4. Liên quan

- **DR-1** trong Q1:`docs/modules/san-xuat-gap.md:650` (T-464). Xem thêm gap:64 (tóm tắt), gap:568-589 (mục 6.0 "Xây ở repo nào"), gap:705 (điểm lệch 2). File này đang ở nhánh `phap/T-464-doi-chieu-san-xuat` của repo cũ, **chưa commit**, nên số dòng có thể đổi.
- **Đặc tả Sản xuất v0.2:** https://claude.ai/artifact/Pu1C3QUuENLd69FWNdBvYf. Bản chép: `docs/modules/san-xuat.md` (dòng 1 "v0.2 - bản nháp, chưa duyệt"). Cùng bảng 23/11 còn DR-11 "Xưởng nhôm làm cả thứ Bảy" (`docs/modules/san-xuat.md:383`) và DR-17 "Đơn vị ngoài; hàng hư khi vận chuyển tính cho bên vận chuyển" (`docs/modules/san-xuat.md:391`). Hai câu này thuộc đặc tả Sản xuất, không thuộc ADR này.
- Repo cũ: ADR-0029 (D2 sửa), ADR-0030 (4 tầng), KTĐ.
- Sổ đội: ADR-02 (20/11); T-452 (20/11); `.team/yeu-cau/QLCV2-thu-tu-3-buoc.md`; `.team/phat-trien/T-454-mong-san-sang.md`; `.team/quyet-dinh/ADR-QLCV2-03-san-xuat.md`; CNN:4006-4011.
- **Bản cùng nội dung:** Q1:`docs/adr/0033-nen-xay-qlcv2.md`.

## 5. Phần chưa chắc

- **Số ADR ở repo cũ** đã chốt 0033 (PM, 23/11).
- **Nguồn `.team`, bảng 23/11 và câu "Duyệt, chạy đi"** nằm ngoài repo. Người ngoài đội AI không mở được.
- Đội chưa kiểm tên khoá luật ở QLCV-2 (D5).
