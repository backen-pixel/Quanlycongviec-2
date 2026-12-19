# <Tên phần>: đặc tả

Lập DD/MM/YYYY, nhánh `<nhánh>` commit `<sha>`. **Trạng thái: [đề xuất]**, chưa ai duyệt. **Phiên bản: v0.1.**
Theo `CLAUDE.md` 2.1 và `docs/13-bay-tu-tuong-cot-loi.md` TT5. Chép file này thành `docs/modules/<miền>.md`, thêm một dòng vào `README.md` cùng thư mục.

**Phạm vi:** <làm gì, mã chức năng nếu có>. **Không làm:** <thứ dễ bị hiểu là có>.
**Nền xây** (ADR-0001): <xây trên bảng, hàm, màn nào đã có; số migration>.
**Cổng:** <đụng tiền / quyền / dữ liệu khách thì ghi: Codex 0 CHẶN, test chéo công ty (`CLAUDE.md` 2.5); không đụng thì ghi "cổng thường">.
**Ranh giới với đặc tả khác:** <phần nào chỉ gọi, không đặc tả lại>.
**Nguồn đã đọc:** <file, migration, ca>. Ghi rõ thứ chưa chạy, chưa bấm thử.

---

## 0. Hiện trạng: đã có, đang làm, chưa có

Đối chiếu mã, không đoán. Bảng: thứ | ở đâu (file, migration) | ghi chú.

## 1. Tư tưởng hoá

Mục tiêu, 1–3 chỉ số; ranh giới không vượt; chủ dữ liệu; quyết định nặng về tình để người. *Chỉ được chọn một chỉ số, đó là gì?*

## 2. Công thức hoá (luật "nếu … thì …")

| Mã | Nếu | Thì | Tứ hợp | Trạng thái |
|---|---|---|---|---|

Con số (ngưỡng, hạn, tỉ lệ) nằm ở bảng luật có phiên bản (Móng K8), không viết vào code. Chưa có số thì để trống và chặn an toàn.

## 3. Số hoá (dữ liệu, quyền)

Bảng, cột (có `cong_ty_id`), hàm, **cửa đọc danh sách**. Bảng "ai được gì": vai | xem | làm. Ghi SIẾT hay NỚI so với hôm nay.

## 4. Hiện thực hoá (màn hình, luồng)

Luồng có điểm dừng duyệt; AI làm gì, ở cấp nào; người dự phòng. *Tắt AI việc có chạy bằng người?*

## 5. Báo cáo hoá

Nhật ký ghi gì; chỉ số tự tính; cảnh báo khi lỗi, lệch. *Hỏng âm thầm bao lâu thì có người biết?*

## 6. Sửa chữa hoá

Ghi mỗi lần người sửa AI, mỗi ngoại lệ; lịch xem lại luật.

## 7. Kiểm chứng (xong khi)

Mỗi tiêu chí một mã `<TẮT>-X<số>`, không đổi mã sau khi đã có test. Test ghi mã này trong tên hoặc chú thích.

| Mã | Xong khi | Kiểm bằng (test SQL / backend / bấm giao diện) | Test |
|---|---|---|---|

## 8. Chia đợt

Mỗi đợt một PR. Điền cột "Hợp đồng đổi" **trước khi** tách phiên làm song song.

| Đợt | Gồm (mã luật, mã tiêu chí) | Cần chốt trước (câu mục 9) | Hợp đồng đổi (route, hàm, chữ ký, ai gọi) | Migration | Trạng thái |
|---|---|---|---|---|---|

## 9. Cần chốt

| # | Câu | Phương án A / B / C | Đề xuất (tứ hợp) | Trong lúc chờ [mặc định] | Ai chốt |
|---|---|---|---|---|---|

## 10. Giới hạn

Thứ bản này chưa đọc, chưa kiểm, chưa tính tới.

## Lịch sử phiên bản

| Phiên bản | Ngày | Đổi gì | Ai duyệt (nguyên văn) |
|---|---|---|---|
| v0.1 | DD/MM/YYYY | Bản đầu | — |
