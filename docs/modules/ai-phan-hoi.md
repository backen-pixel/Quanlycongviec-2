# Phản hồi về trợ lý AI: đặc tả

Lập 18/12/2026, nhánh `viec/pkmax-bit`. **Trạng thái: [pkmax-bit 18/12, "Làm Đợt 2"] cho phạm vi Đợt 2 của `docs/38`; các lựa chọn chi tiết dưới đây do phiên viết chọn, chưa ai duyệt riêng, chưa soát.** **Phiên bản: v0.1.**
Theo `CLAUDE.md` 2.1 và `docs/13-bay-tu-tuong-cot-loi.md` TT5. Viết cùng lúc với mã (cỡ 2: đổi cách chạy ở phần đã có `docs/07`).

**Phạm vi:** người dùng khen / chê một câu trả lời của trợ lý; web tự báo khi "Dẫn tôi tới" không thấy nút; quản trị công ty xem lại ở Cấu hình công ty.
**Không làm:** lưu câu trả lời của AI; lưu hội thoại (`docs/07` 3.4); hàng đợi đề xuất (`ai-de-xuat.md`); tự sửa lời nhắc hay kho hướng dẫn theo phản hồi; đánh dấu "đã xử lý".
**Nền xây** (ADR-0001): sổ `ai_su_dung` và luật đọc của nó (024, 583); `che()` trong `backend/src/ai/congCu.js`; khung `TroLyAI.jsx`; thẻ Trợ lý AI ở `CauHinhCongTy.jsx`. Migration **644**.
**Cổng:** đụng **quyền đọc** (chép luật của `ai_su_dung`, không quyền mới) và lưu **chữ người dùng tự gõ** (có thể có tên khách): Claude phiên mới + Codex 0 CHẶN; có test chéo công ty (PH-X3, PH-X4).
**Ranh giới với đặc tả khác:** không đụng `ai_su_dung`, `ai_ghi_su_dung`, `ai_bat_dau` (đội AI, 583). `ai-de-xuat.md` có số đếm đề xuất riêng, không dùng bảng này.
**Nguồn đã đọc:** 024, 583, `ghiSo.js`, `routes/ai.js`, test 589 (luật chung cho bảng mới), `docs/05` mục 6, 8, 13, 14. **Chưa bấm thử trên web** (máy dev chưa có khoá API; 644 đã áp CSDL dev 18/12).

---

## 0. Hiện trạng

| Thứ | Ở đâu | Ghi chú |
|---|---|---|
| Sổ mỗi lượt hỏi (token, công cụ, câu hỏi 300 ký tự, lỗi) | `ai_su_dung` (024) | Không biết câu trả lời đúng hay sai |
| Đếm lượt lỗi | `GET /api/ai/su-dung` | Chỉ số đếm, không xem được câu nào lỗi |
| "Dẫn tôi tới" không thấy nút | `TroLyAI.jsx` | Chỉ báo cho người dùng, không ghi lại (`docs/07` 2.3) |

## 1. Tư tưởng hoá

**Mục tiêu:** biết câu nào trợ lý trả lời tệ để sửa lời nhắc, mô tả công cụ, kho hướng dẫn. **Một chỉ số:** tỉ lệ chê = số chê / (số khen + số chê) trong 30 ngày.
**Ranh giới:** phản hồi không đổi dữ liệu nghiệp vụ nào; không lưu câu trả lời; người gửi luôn là người đang đăng nhập.
**Chủ dữ liệu:** người gửi và công ty của họ. **Để người quyết:** sửa gì sau khi đọc phản hồi.

## 2. Công thức hoá

| Mã | Nếu | Thì | Tứ hợp | Trạng thái |
|---|---|---|---|---|
| PH1 | Người dùng bấm hữu ích / chưa đúng dưới một câu trả lời | Ghi một dòng: loại, câu hỏi của họ (cắt 300 ký tự), lý do nếu có, công cụ AI đã gọi | lý | [đề xuất] |
| PH2 | Bấm "chưa đúng" | Hỏi "Sai ở đâu?" (không bắt buộc) và nói rõ câu hỏi sẽ gửi cho quản trị công ty, rồi mới gửi | tình: không ai bị xem mà không được báo | [đề xuất] |
| PH3 | "Dẫn tôi tới" mở màn mà không thấy nút | Web tự ghi một dòng "không thấy nút": tên việc, mã nút, đường dẫn | lý | [đề xuất] |
| PH4 | Ghi phản hồi | Chỉ người thuộc công ty đó, cho chính mình; người và hệ sinh thái lấy từ phiên đăng nhập | lệ (Móng: người lấy từ token) | [đề xuất] |
| PH5 | Câu hỏi hoặc lý do có số điện thoại, số giấy tờ | Máy chủ che trước khi lưu | pháp (NĐ 13/2023) | [đề xuất] |
| PH6 | Đọc phản hồi | Mình thấy dòng của mình; người có quyền Sửa cơ cấu tổ chức thấy cả công ty. Như sổ `ai_su_dung` | lệ | [đề xuất] |
| PH7 | Đã ghi | Không sửa, không xoá | lệ | [đề xuất] |
| PH8 | Một người gửi quá 100 dòng trong 24 giờ | Từ chối | lý (chống phình bảng) | [đề xuất] |

Con số 100 và 30 ngày là số kỹ thuật viết trong mã (như trần token của 583), không phải luật nghiệp vụ.

## 3. Số hoá

**Bảng `ai_phan_hoi`** (644): `he_sinh_thai_id`, `cong_ty_id` (khoá ngoại ghép về `cong_ty`), `nhan_vien_id`, `luc`, `loai` (`khen` | `che` | `khong_thay_nut`), `cau_hoi` (1–300), `ly_do` (≤ 300), `cong_cu` (mảng tên).
RLS bật; `authenticated` chỉ có SELECT theo PH6; không ai có INSERT / UPDATE / DELETE trực tiếp.
**Hàm** `ai_phan_hoi_ghi(công ty, loại, câu hỏi, lý do, công cụ)`: DEFINER, `authenticated` gọi; làm PH4, PH7, PH8.
**Cửa ghi:** `POST /api/ai/phan-hoi` (che theo PH5 rồi gọi hàm bằng token người dùng).
**Cửa đọc danh sách:** `GET /api/ai/phan-hoi?cong_ty_id=`: 30 ngày, số đếm theo loại, 30 dòng chê / không thấy nút mới nhất, 20 lượt lỗi mới nhất từ `ai_su_dung`; trần 500 dòng, có cờ `da_cat`. Không trả tên người.

| Vai | Xem | Làm |
|---|---|---|
| Người dùng trợ lý | Phản hồi của mình | Gửi khen / chê cho câu trả lời mình nhận |
| Người có quyền Sửa cơ cấu tổ chức | Phản hồi và lượt lỗi của cả công ty (không tên người) | Như người dùng |
| Người công ty khác, chưa đăng nhập | Không | Không |
| AI | Không đọc bảng này | Không ghi |

**SIẾT hay NỚI:** không nới. Người có quyền Sửa cơ cấu tổ chức vốn đã đọc được câu hỏi trong `ai_su_dung` (024); nay có thêm màn để xem các câu bị chê.

## 4. Hiện thực hoá

1. Dưới mỗi câu trả lời của trợ lý có hai nút: hữu ích, chưa đúng (`DanhGiaAi.jsx`). Bấm hữu ích: gửi ngay. Bấm chưa đúng: hiện ô lý do và câu báo trước (PH2), bấm Gửi.
2. Gửi xong hiện "Đã ghi nhận"; trạng thái giữ theo phiên trình duyệt nên không gửi hai lần cho một câu.
3. Cấu hình công ty → thẻ Trợ lý AI → khối "Phản hồi về trợ lý" (`PhanHoiAi.jsx`).

**Tắt AI việc có chạy bằng người?** Có: phần này không nằm trên đường nghiệp vụ nào. Bảng mất thì chỉ mất phản hồi.
**Phương án giữ như cũ:** không có nút khen / chê; chỉ đọc sổ `ai_su_dung`.

## 5. Báo cáo hoá

Số tự tính ở cửa đọc: số khen, chê, không thấy nút trong 30 ngày. Lượt lỗi lấy từ sổ.
**Hỏng âm thầm bao lâu thì có người biết?** Chưa có cảnh báo tự động: phải có người mở Cấu hình công ty. Xem mục 6 và câu 2 mục 9.

## 6. Sửa chữa hoá

Lịch [đề xuất, chưa ai nhận]: mỗi tuần một lần, người giữ trợ lý AI mở khối phản hồi. Với mỗi câu chê:
tìm nguyên nhân (thiếu việc trong `huong-dan.json`, mô tả công cụ mơ hồ, lời nhắc thiếu) → sửa → **thêm đúng câu đó vào `backend/scripts/ai-cau-hoi.json`** để lần sau bộ kiểm bắt được.
"Không thấy nút" lặp lại ở người có quyền: mã `data-huong-dan` đã đổi, hoặc việc trỏ sai màn.

## 7. Kiểm chứng (xong khi)

| Mã | Xong khi | Kiểm bằng | Test |
|---|---|---|---|
| PH-X1 | `anon` không gọi được hàm, không đọc được bảng; `authenticated` không ghi thẳng được bảng | test SQL | `database/tests/644_ai_phan_hoi.test.sql` |
| PH-X2 | Ghi cho chính mình: người và hệ sinh thái lấy từ phiên; cắt 300; lý do rỗng thành trống; loại lạ, câu rỗng bị chặn; không sửa, không xoá | test SQL | `database/tests/644_ai_phan_hoi.test.sql` |
| PH-X3 | Chéo công ty: không ghi được vào công ty mình không thuộc | test SQL | `database/tests/644_ai_phan_hoi.test.sql` |
| PH-X4 | Đọc: mình thấy của mình; nhân viên khác không thấy; quản trị công ty thấy; quản trị công ty khác không thấy | test SQL | `database/tests/644_ai_phan_hoi.test.sql` |
| PH-X5 | Quá 100 dòng trong 24 giờ thì bị chặn; dòng cũ hơn không tính; người khác không bị ảnh hưởng | test SQL | `database/tests/644_ai_phan_hoi.test.sql` |
| PH-X6 | Cửa ghi che số điện thoại, không nhận người từ dữ liệu gửi lên, đầu vào sai không tới CSDL | test backend | `backend/tests/aiPhanHoi.test.js` |
| PH-X7 | Cửa đọc lọc công ty đang chọn, đếm đúng, không trả tên người, quá trần thì báo đã cắt | test backend | `backend/tests/aiPhanHoi.test.js` |
| PH-X8 | Bấm thử: chê một câu thì quản trị thấy ở Cấu hình công ty | bấm giao diện | **chưa làm** (chờ khoá API; 644 đã có trên CSDL dev) |

## 8. Chia đợt

| Đợt | Gồm | Cần chốt trước | Hợp đồng đổi | Migration | Trạng thái |
|---|---|---|---|---|---|
| 1 | PH1–PH8, PH-X1…X7 | — | Thêm `POST` và `GET /api/ai/phan-hoi`; thêm hàm `ai_phan_hoi_ghi`. Không đổi route hay hàm nào đang có | 644 | Có mã 18/12, chưa soát; đã áp CSDL dev 18/12 |
| 2 | PH-X8; cảnh báo khi tỉ lệ chê cao | Câu 1, 2 | — | — | Chưa |

**Phải áp 644 trước khi chạy backend này:** chưa áp thì khối phản hồi ở Cấu hình công ty báo lỗi và nút khen / chê không gửi được. Các phần khác của trợ lý chạy như cũ.

## 9. Cần chốt

| # | Câu | Phương án | Đề xuất | Trong lúc chờ [mặc định] | Ai chốt |
|---|---|---|---|---|---|
| 1 | Ai giữ việc xem phản hồi hằng tuần? | A: pkmax-bit · B: quản trị từng công ty · C: phiên AI theo lịch | A trong giai đoạn phát triển | Chưa ai xem định kỳ | pkmax-bit |
| 2 | Có báo tự động khi tỉ lệ chê vượt ngưỡng không, ngưỡng bao nhiêu? | A: không · B: báo quản trị hệ sinh thái | Chờ có số thật rồi đặt ngưỡng | Không báo | pkmax-bit |
| 3 | Giữ phản hồi bao lâu? | A: giữ mãi · B: xoá sau 12 tháng | B, nhưng xoá dữ liệu là việc trình anh | Giữ, không xoá | Anh Hùng |

## 10. Giới hạn

- `che()` chỉ bắt số điện thoại và số giấy tờ dạng phổ biến; tên khách người dùng tự gõ vào câu hỏi vẫn được lưu (cũng như `ai_su_dung.cau_hoi` hôm nay). Gọi thẳng hàm SQL thì không qua `che()`: người đó chỉ tự lưu chữ của chính mình.
- Chưa có test cho hai thành phần giao diện (`DanhGiaAi.jsx`, `PhanHoiAi.jsx`); mới có build đạt.
- Chưa đo trên CSDL có nhiều dòng. PGlite không thử được ghi đồng thời (trần 100 có thể vượt vài dòng khi gửi cùng lúc).

## Lịch sử phiên bản

| Phiên bản | Ngày | Đổi gì | Ai duyệt (nguyên văn) |
|---|---|---|---|
| v0.1 | 18/12/2026 | Bản đầu, viết cùng mã | pkmax-bit: "Làm Đợt 2" (cho phạm vi ở `docs/38`) |
