# 20 — Báo cáo hằng ngày (CRM): hiện trạng và kế hoạch cải tiến

Lập 28/11/2026. Khảo sát mã QLCV2 tới 264 (chỉ đọc): `pages/BaoCaoNgay.jsx`, `components/BaoCaoNgayCrm.jsx`, `routes/baoCaoNgay.js`, migration 027 + 150, `luong/thoChayNen.js`. Số migration: docs/19 đã giữ 265–266, kế hoạch này lấy **267–268**.

## 1. Hiện trạng

Trang `/daily-reports` (phân hệ Nhân sự), bốn tab:

| Tab | Ai thấy | Làm gì | Nguồn |
|---|---|---|---|
| Phiếu của tôi | mọi người có mẫu | Phiếu I–II công việc (số tự động từ module, tạm tính → chốt theo giờ mẫu), III mài dao, IV đề xuất; khối **Số liệu CRM trong ngày** (7 chỉ số + thẻ đã đụng) với người làm CRM; lưu nháp / nộp; sửa được hôm nay và hôm qua | `bcn_cua_toi`, `bcn_luu` (027, 150) |
| Nhóm | `bao_cao_ngay.xem` | Một ngày: ai đã nộp, tổng kế hoạch / kết quả / % đạt; bấm xem phiếu + nhận xét (một nhận xét, ghi đè, báo chuông) | `bcn_nhom`, `bcn_xem`, `bcn_nhan_xet` |
| CRM theo ngày | `bao_cao_ngay.xem` | Ma trận người × 7 ngày (đã nộp? + lead mới · chuyển Deal · chốt · khách trả lời); bấm ô → dòng thời gian việc trong ngày (nhật ký thẻ, bình luận, việc, tin gửi khách) | `bcn_crm_ma_tran`, `bcn_crm_lich_su` (150) |
| Mẫu báo cáo | `to_chuc.sua` | Mẫu theo vai trò, giờ chốt, mục gắn module / giai đoạn, gợi ý mục từ module | `bcn_ds_mau`, `bcn_luu_mau` |

Thợ chạy nền gọi `bcn_chot_den_han` mỗi lượt: tới giờ mẫu thì điền số tự động phần kế hoạch / kết quả. Số CRM chỉ chốt vào `bcn.crm` **khi nộp**. Hướng dẫn: `huong-dan.json` đã có 3 mục cho `/daily-reports`. AI / MCP: **chưa có** công cụ nào đọc báo cáo ngày. Test: `027`, `150` (SQL).

## 2. Điểm yếu tìm thấy khi đọc mã

| # | Vấn đề | Ở đâu | Hệ quả |
|---|---|---|---|
| V1 | **Không ai được nhắc khi chưa nộp.** Thông báo duy nhất là khi quản lý nhận xét | 027 `bcn_nhan_xet`, thợ chạy nền | Quản lý mở ma trận mới thấy ô đỏ "Chưa nộp"; nhân viên quên là mất ngày |
| V2 | **Ma trận tính sống mọi ô chưa nộp**: mỗi ô gọi `bcn_crm_so` quét `nhat_ky`, `ban_ghi_viec`, `kh_tin_nhan` | `bcn_crm_ma_tran` | 30 người × 7 ngày = 210 lượt quét mỗi lần mở tab; ngày đã qua không bao giờ đổi nhưng vẫn tính lại |
| V3 | Ma trận cố định 7 ngày, **không tổng theo người**, không xuất | `MaTranCrm` | Quản lý muốn "tuần này Lan chốt mấy deal" phải cộng tay |
| V4 | Tab Nhóm / CRM **không có bộ lọc** (phòng ban, trạng thái, chỉ người chưa nộp) | `Nhom`, `MaTranCrm` | Trái quy tắc giao diện §9; công ty 40 người phải cuộn |
| V5 | Tab chỉ ở state, **không lên URL** | `BaoCaoNgay` | Hướng dẫn / AI / thông báo không link thẳng được tới tab CRM; menu CRM (docs/15 §1) không thể trỏ "Báo cáo ngày" |
| V6 | Nhân viên **không tự xem tuần của mình** (ma trận chỉ cho người có quyền xem) | `bcn_crm_ma_tran` lọc `bcn_xem_duoc` | Người làm CRM không thấy xu hướng của chính mình |
| V7 | **AI / MCP không có công cụ** báo cáo ngày — thiếu tiêu chí docs/18 §5 | `ai/congCu.js` | Không hỏi được "hôm nay ai chưa nộp", "tuần này nhóm chốt bao nhiêu" |
| V8 | Chưa có `docs/huong-dan/` cho nhân viên CRM và quản lý về báo cáo ngày | `docs/huong-dan/` | Chỉ có 3 mục ngắn trong `huong-dan.json` |
| V9 | Nợ giao diện: cỡ chữ lẻ (10.5 / 11.5 / 12.5 / 13.5), thông báo thành công tự viết `bg-emerald-50`, màu tím `violet` ngoài token cho nhận xét | `BaoCaoNgay.jsx`, `BaoCaoNgayCrm.jsx` | Quy tắc §2, §16 |
| V10 | Dòng thời gian hiện **nguyên văn bình luận** (300 ký tự) của nhân viên cho quản lý | `bcn_crm_lich_su` | docs/14 #12 ghi "cần anh Hùng duyệt" — chưa thấy ghi duyệt |
| V11 | Xem phiếu người khác từ tab Nhóm không có đường sang dòng thời gian trong ngày; ngược lại có | `XemPhieu`, `LichSuNgay` | Hai cửa sổ cùng một người một ngày không nối nhau |

Không phải lỗi: `cong()` dùng `toLocaleDateString('sv-SE')` chỉ để tính ISO, không hiển thị; bảng rộng đã bọc `overflow-x-auto` + cột đầu dính trái đúng §11.

## 3. Lộ trình — ba đợt, đợt nào xong cũng dùng được

### Đợt B1 — Nhắc nộp, chốt cuối ngày, tuần của tôi (migration 267, ≈ 1 ngày)

| # | Việc | Cách làm |
|---|---|---|
| B1.1 | **Nhắc chưa nộp** | Hàm `bcn_nhac_chua_nop()` (khoá service) gọi trong `chayMotLuot` ngay sau `bcn_chot_den_han`: với mỗi mẫu đang dùng, quá `gio_ket_qua` + 15 phút, người phải báo cáo hôm nay mà phiếu chưa `da_nop` → `gui_thong_bao` "Bạn chưa nộp báo cáo ngày dd/mm — nộp trước khi khoá" kèm link `/daily-reports`. Chống gửi trùng bằng dòng `bcn_chot (mau_id, ngay, phan = 'nhac')` (bảng đã có, `on conflict do nothing`). Test: gửi đúng một lần, ngày nghỉ không gửi, đã nộp không gửi |
| B1.2 | **Chốt số CRM cuối ngày** (sửa V2) | Trong `bcn_chot_den_han` thêm bước: sau 00:05, phiếu ngày hôm qua của người CRM (`bcn_la_crm`) có `crm is null` → ghi `crm = bcn_crm_so(nv, ct, ngay, hết ngày)`; người chưa có phiếu nhưng là CRM → `bcn_lay` rồi ghi. Nộp lại sau đó vẫn chốt lại như 150 (giữ `bcn_luu`). Ma trận chỉ còn tính sống **hôm nay**. Rollback: bỏ bước, `crm` ghi sẵn vô hại |
| B1.3 | **Tuần của tôi** (V6) | `bcn_crm_ma_tran` thêm tham số `p_nv uuid default null`: có `p_nv` = chính mình thì bỏ kiểm `bcn_xem_duoc` (chỉ trả một dòng). Route `/crm/ma-tran` nhận `nhan_vien_id` tuỳ chọn. Tab "Phiếu của tôi" với người CRM: thêm khối nhỏ "7 ngày qua" dùng lại `MaTranCrm` một dòng, bấm ô mở `LichSuNgay` của mình |
| B1.4 | **Phân quyền** | Không quyền mới. Nhắc chỉ gửi cho chính chủ phiếu; chốt cuối ngày chạy khoá service; tuần của tôi chỉ với `p_nv = toi()`. Test bẫy: gọi `bcn_crm_ma_tran` với `p_nv` người khác ngoài phạm vi → 42501 |

### Đợt B2 — Giao diện quản lý (không migration, ≈ 1 ngày)

| # | Việc | Cách làm |
|---|---|---|
| B2.1 | **Tab lên URL** (V5) | `?tab=crm` qua `useSearchParams`; menu CRM trong `lib/phanHe.js` thêm mục "Báo cáo ngày" → `/daily-reports?tab=crm` (chỉ khi có `bao_cao_ngay.xem`); thông báo nhắc (B1.1) và `huong-dan.json` trỏ thẳng tab |
| B2.2 | **Bộ lọc** (V4) | Một `HopLoc khoa="bao-cao-ngay"` dùng chung cho Nhóm và CRM: phòng ban, trạng thái (đã nộp / nháp / chưa nộp), "chỉ người chưa nhận xét". Lọc phía client trên dữ liệu đã tải (hai RPC trả cả danh sách); chip cạnh nút. Chọn ngày không tính là bộ lọc (§9) |
| B2.3 | **Tổng và xuất** (V3) | Ma trận: cột cuối "Tổng 7 ngày" (cộng client-side 4 số), hàng cuối tổng theo ngày; nút "Xuất CSV" dùng `baoCao/xuatCsv` cho Nhóm và Ma trận; khoảng ngày của ma trận cho chọn 7 / 14 / 30 (RPC đã cho tới 31 ngày) qua `ChonKy` |
| B2.4 | **Nối hai cửa sổ** (V11) | `XemPhieu` thêm nút phụ "Việc trong ngày" mở `LichSuNgay` (cần `nhan_vien_id`, `ngay` — `bcn_json` đã trả) |
| B2.5 | **Trả nợ giao diện** (V9) | Gộp cỡ chữ về thang §2; thông báo thành công và khung nhận xét dùng `Nhan` / token (hoặc `ThongBao` nếu đã có lúc làm); kiểm 375 / 768 / 1440 |

### Đợt B3 — AI, MCP, hướng dẫn (migration 268 nếu cần hàm đọc, ≈ ½ ngày)

| # | Việc | Cách làm |
|---|---|---|
| B3.1 | **Công cụ `bao_cao_ngay`** (V7) | Trong `ai/congCu.js` (tự có ở Trợ lý và MCP): tham số `ngay?`, `tu?/den?`, `nguoi?`. Gọi `bcn_nhom` (ai chưa nộp, tổng KH / KQ) và `bcn_crm_ma_tran` (số CRM theo người); người không có quyền xem chỉ nhận phiếu của mình (`bcn_cua_toi`, ma trận `p_nv = toi()`). **Không trả nội dung bình luận, không trả tiền**. Bộ kiểm: "Hôm nay ai chưa nộp báo cáo?", "Tuần này Lan chốt mấy deal?", "Báo cáo của tôi hôm nay nộp chưa?" + câu bẫy (nhân viên hỏi phiếu người khác) |
| B3.2 | **Hướng dẫn** (V8) | `docs/huong-dan/bao-cao-ngay-nhan-vien.md` (sáng xem kế hoạch, chiều nộp, số tự động nghĩa là gì) và `bao-cao-ngay-quan-ly.md` (ma trận, nhận xét, mẫu); `huong-dan.json` thêm việc "xem tuần của tôi", "lọc người chưa nộp", "xuất CSV"; `data-huong-dan` trên nút Nộp và Bộ lọc; test `aiHuongDan` xanh |

**Không làm:** nhận xét dạng hội thoại nhiều lượt; email / Zalo nhắc nộp (chuông đủ, xem Q2); giá trị tiền trên phiếu; app di động; trang báo cáo ngày riêng trong phân hệ CRM (dùng lại trang Nhân sự qua `?tab=`).

## 4. Chia phiên

| Đợt | Migration | Phiên | Điểm chạm |
|---|---|---|---|
| B1 | 267 | một phiên | `database/267_*.sql` + rollback + test, `luong/thoChayNen.js`, `routes/baoCaoNgay.js`, `BaoCaoNgay.jsx` (khối 7 ngày), `BaoCaoNgayCrm.jsx` |
| B2 | — | một phiên, song song được với B1 nếu tránh `BaoCaoNgayCrm.jsx` (làm B1.3 sau) | `BaoCaoNgay.jsx`, `BaoCaoNgayCrm.jsx`, `lib/phanHe.js`, `components/HopLoc` (dùng, không sửa) |
| B3 | 268 (chỉ nếu cần hàm gộp) | sau B1 | `ai/congCu.js`, `kien-thuc/huong-dan.json`, `docs/huong-dan/`, test AI |

Mỗi phiên xong: test SQL + backend, `aiHuongDan` xanh, thử dev bằng **hai tài khoản** (nhân viên CRM / quản lý phòng), commit; không push.

## 5. Cần anh quyết

| # | Câu hỏi | Mặc định nếu chưa trả lời |
|---|---|---|
| Q1 | Dòng thời gian cho quản lý thấy **nguyên văn bình luận** của nhân viên (docs/14 #12 chờ duyệt) — giữ hay chỉ "đã bình luận trên thẻ #…"? | Giữ như đang chạy; AI / MCP không trả nội dung |
| Q2 | Nhắc chưa nộp chỉ qua **chuông**, hay thêm email? | Chuông, 15 phút sau giờ chốt kết quả, một lần mỗi ngày |
| Q3 | Nhắc cả **quản lý** khi nhóm còn người chưa nộp sau 1 giờ? | Không — quản lý xem ma trận |
| Q4 | Phiếu có hiện **giá trị tiền** deal chốt trong ngày không? | Không, chỉ số đếm (giống AI che tiền) |
| Q5 | Ma trận mặc định **7 ngày** hay cả tháng? | 7 ngày, chọn được 14 / 30 |
