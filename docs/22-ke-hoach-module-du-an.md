# 22 — Kế hoạch phân hệ Dự án: nơi gom và quản lý dự án xuyên các phần

Lập 30/11/2026. **Trạng thái: [đề xuất] — chưa ai duyệt.** Theo CLAUDE.md, phần mới phải có đặc tả 6 mục và anh Hùng duyệt trước khi viết code; tài liệu này là bản để trình.
Nối tiếp `docs/19` (phân hệ Dự án đợt D1–D2 đã xong) và `docs/18` (ERP). Căn cứ luật: `docs/13` TT3 (dự án là xương sống), TT4 (hạn gốc bất biến), TT5 (khung 6 bước).
Khảo sát: mã QLCV2 tới migration 283; QLCV1 chỉ đọc (Work Unified và các trang dự án).

## 1. Một câu

Một dự án = **một đơn của khách từ lúc chốt tới lúc bàn giao** (deal → sản xuất → vận chuyển, lắp đặt → mua hàng → tiền).
Phân hệ Dự án là **một chỗ duy nhất** để người điều phối thấy mọi dự án đang ở đâu, cái nào sắp trễ, ai đang giữ việc, và mở một dự án ra là thấy hết việc, hạn, tài liệu, phát sinh, vật tư, tiền của cả chuỗi — không phải nhảy qua từng phần.

## 1a. Định hướng của pkmax-bit (30/11/2026): Dự án bao trùm phần sau CRM

Nguyên văn: "trang dự án là nơi tổng hợp cả phần erp lại giống như nó bao trùm lên phần sau crm". Đây là lời người làm repo, chưa phải lời duyệt của anh Hùng; nó khớp với TT2 ("trước điểm cọc là CRM, sau là ERP") và TT3 ("dự án là xương sống").

Hệ quả cho thiết kế:
- **CRM lo tới lúc chốt. Từ đó trở đi mọi thứ thuộc Dự án**: sản xuất, giao – lắp, mua hàng, kho, tiền, bảo hành. Dự án không phải "thêm một trang tổng hợp" mà là **cửa vào của cả ERP**.
- **Thanh bên:** phân hệ Dự án gom lối vào mọi phần ERP (Sản xuất, Lắp đặt – Vận chuyển, Thu mua – Kho, Kế toán). Các phần đó vẫn là phân hệ riêng cho người chỉ làm một khâu (xưởng, đội lắp, kho là công ty hoặc vai khác — họ không thấy Dự án của công ty bán).
- **Trang chi tiết dự án phải đủ mọi mảng ERP của một đơn**, không chỉ sản xuất và lắp đặt: thêm tab **Vật tư – Mua hàng** (264, 268) và **Tiền** (286) ngay trong đợt P2, không chờ P5.
- **Danh sách dự án là màn điều hành ERP**: chặng của dự án đi hết vòng sau CRM (Chốt → Sản xuất → Giao, lắp → Thu tiền → Xong).
- **Từ thẻ CRM đã bàn giao có lối "Mở dự án"**; người điều phối làm việc ở trang dự án, chỉ quay lại thẻ khi cần sửa chi tiết của khâu đó.
- Quyền không đổi: Dự án gom thứ người xem đã được xem; thẻ công ty khác chỉ hiện tóm tắt.

## 2. Đang có gì, còn thiếu gì

| Đã có (không làm lại) | Ở đâu |
|---|---|
| Phân hệ **Dự án** trên thanh bên, hiện khi công ty có CRM / Sản xuất / Lắp đặt | `lib/phanHe.js` (265) |
| **Tổng quan dự án**: mỗi deal đã bàn giao một dòng, ba cột CRM → Sản xuất → Lắp đặt | `pages/DuAnTongQuan.jsx`, hàm `ds_du_an` (266) |
| **Quản lý phát sinh** toàn chuỗi | `/du-an/phat-sinh`, `ds_phat_sinh` (265) |
| Hành trình của một thẻ, nối thẻ 4 cấp, tóm tắt thẻ công ty khác | `hanh_trinh_ban_ghi`, `tom_tat_the`, `ban_ghi_lien_ket` |
| Kế hoạch SX & VC/LĐ, quy định 7 ngày, ngày hoàn thiện, lịch hẹn | 270–281 |
| Kế hoạch xưởng, Lịch lắp tuần, Thu mua – Kho, chứng từ và công nợ | 272, 262, 264/268, 086/191/192 |
| Chi tiết thẻ dùng chung (việc, tệp, thành viên, bình luận, lịch sử, KPI) | `docs/21` |

| Còn thiếu | Hệ quả hôm nay |
|---|---|
| **Trang chi tiết một dự án** gom cả chuỗi | Muốn biết một đơn tới đâu phải mở 3 thẻ ở 3 phần |
| **Dự báo trễ** và thẻ số Đúng tiến độ / Nguy cơ / Trễ | Tổng quan chỉ có cờ "trễ", không biết cái nào sắp trễ |
| **% tiến độ** của cả dự án | Chỉ có % từng thẻ |
| Các kiểu xem: Kanban theo chặng, theo hạn, theo người, lịch | Chỉ có danh sách |
| **Gốc dự án** theo luật đã duyệt (TT3, TT4): mở khi cọc, hạn gốc không sửa, PM, đóng hai lần | "Dự án" hiện chỉ là deal có thẻ liên kết; dời hạn là mất dấu hạn đã hứa |
| Nhắc tiến độ, cảnh báo hạn | Người điều phối phải tự dò |
| **Tiền của dự án** (doanh thu, đã thu, chi phí theo nguồn, lãi gộp) | Chưa đo được lãi gộp từng dự án (`docs/13`: "ít luật, đo lãi gộp") |

## 3. Lấy gì từ QLCV1, bỏ gì

**Mang sang** (xếp theo giá trị cho người điều phối):
1. Hồ sơ một dự án xuyên các phần: ba ô trạng thái CRM / Sản xuất / Lắp đặt kèm người phụ trách, bấm sang đúng thẻ.
2. Dự báo trễ theo hạn của chặng đang chạy: Trễ N ngày / Nguy cơ (còn ≤ 3 ngày) / Đúng tiến độ; bốn thẻ số bấm để lọc.
3. Danh sách dự án nhiều kiểu xem: Danh sách, Kanban theo chặng, Hạn, Theo người, Lịch.
4. Tab Tiến độ: thanh bước từng thẻ, chuyển cột ngay tại chỗ, giữ đủ luật chặn đang có.
5. Tab Công việc gom theo khối (Deal / Sản xuất / Lắp đặt), đếm xong / tổng; việc đáng lo nhất lên đầu (đang chặn chuyển cột, quá hạn, sắp hạn).
6. Nhắc tiến độ dự án trễ (mỗi dự án một lần một ngày, nhắc tên người chịu trách nhiệm) và nhắc theo khối.
7. Tài liệu gom một chỗ, tách ảnh và tệp.
8. Tiền dự án: doanh thu, đã thu, còn phải thu, chi phí theo nguồn, lãi gộp.
9. Nhật ký dự án: gom lịch sử của cả chuỗi, lọc theo loại, xuất Excel.
10. Tổng kết khi đóng dự án: tổng thời gian, các chặng đã qua, trễ do ai.

**Không mang sang** (QLCV1 rối ở đây):
- Hai công thức % tiến độ khác nhau giữa danh sách và chi tiết → QLCV2 dùng **một** công thức (mục 5).
- "Chưa có hạn" bị đếm vào "Đúng tiến độ" → tách thành nhóm riêng.
- Sáu trang tổng quan chồng nhau → chỉ một danh sách + một chi tiết.
- Bảng `projects` trộn sản xuất với vận chuyển, hai cách nối deal – dự án → QLCV2 giữ "một chuỗi thẻ".
- Luật riêng của từng khách ghi cứng trong mã (mã GCCK, Hucabi…) → là cấu hình, không là mã.
- Tab Nghiệm thu là khung trống → dùng việc chặn + ảnh biên bản đã có (180, `docs/18` 2.4).
- "Dự án mẫu" → đã có bộ nhiệm vụ theo giai đoạn (`module_viec_bo`).
- Cảnh báo hạn qua Zalo bằng cấu hình JSON, địa chỉ máy chủ ghi cứng → đợt đầu chỉ thông báo trong phần mềm.

## 4. Đặc tả theo khung 6 bước (TT5)

### 4.1 Tư tưởng hoá
- **Mục tiêu:** người điều phối nhìn một màn biết dự án nào cần can thiệp hôm nay.
- **Một chỉ số:** tỷ lệ dự án **giữ đúng hạn gốc** (ngày lắp đã hứa so với ngày lắp xong thật).
- **Hai chỉ số phụ:** số dự án đang trễ; lãi gộp từng dự án (khi có tiền, đợt P5).
- **Ranh giới không vượt:**
  - Phân hệ Dự án **không cấp thêm quyền xem**. Nó chỉ gom thứ người xem đã có quyền. Thẻ công ty khác chỉ hiện tóm tắt (quy tắc Hành trình).
  - Xưởng và đội lắp không thấy giá bán, tiền cọc, thông tin khách (`docs/13` TT2 luật 8, mục quyền luật 6).
  - Gốc dự án không chép tiền làm nguồn thứ hai (TT3 luật 5).
- **Chủ dữ liệu:** mỗi thẻ vẫn thuộc phần của nó (deal thuộc CRM, lệnh thuộc xưởng). Dự án chỉ giữ: ai điều phối, hạn gốc, mốc mở / đóng.
- **Để người quyết:** gia hạn, đóng dự án, ghi bên gây trễ.

### 4.2 Công thức hoá
| Luật | Nội dung | Nguồn |
|---|---|---|
| L1 Mở dự án | Một deal tối đa một dự án. Mở bằng **một hàm**: tự mở khi thu cọc; công ty chưa có sổ tiền thì mở bằng nút tay | TT3 luật 1, 2 [duyệt] |
| L2 Hạn gốc | Chụp ngày lắp đã hứa lúc mở dự án, **không sửa được**. Trễ thì ghi trễ | TT4 [duyệt] |
| L3 Gia hạn | PM tự gia hạn: hạn mới + bên gây trễ (khách / nội bộ / bên thứ ba) + lý do; hiệu lực ngay; ghi nhật ký | TT4 luật 2 [duyệt 21/11] |
| L4 Hạn đang chạy | Hạn của dự án lúc này = hạn của chặng đang chạy: đang sản xuất → ngày hoàn thiện (lắp − 2); đang giao, lắp → ngày lắp | 280 + QLCV1 [đề xuất] |
| L5 Dự báo | Trễ = đã qua hạn đang chạy. Nguy cơ = còn ≤ 3 ngày. Chưa có hạn = nhóm riêng, không tính là đúng tiến độ | [đề xuất] |
| L6 % tiến độ | Việc đã xong / tổng việc của **mọi thẻ trong chuỗi mà người xem được xem**; không theo vị trí cột | `docs/18` 1.5 mở rộng [đề xuất] |
| L7 Nhắc | Mỗi dự án trễ nhắc tối đa một lần một ngày; nhắc người phụ trách thẻ của chặng đang chạy | [đề xuất] |
| L8 Đóng | Đóng thi công khi lắp xong, có biên bản. Đóng cuối khi thu đủ và hết bảo hành; đã đóng cuối thì không nhận ghi | TT3 luật 7 [duyệt 21/11] |

Ngưỡng (3 ngày nguy cơ, số lần nhắc) để trong bảng cấu hình, không ghi cứng trong mã (TT5 luật 3).

### 4.3 Số hoá
- **Gốc dự án — hai phương án, chờ anh chọn (Q2):**
  - **A (khuyên dùng): thêm cột trên thẻ deal** — `du_an_mo_luc`, `du_an_mo_boi`, `han_goc`, `pm_id`, `dong_thi_cong_luc`, `dong_cuoi_luc`. Giữ đúng "dự án = deal gốc + chuỗi thẻ" của `docs/19`; quyền đi theo quyền deal sẵn có, không thêm chính sách RLS.
  - **B: bảng mỏng `du_an`** (một dòng một deal, khoá duy nhất theo deal). Tách bạch hơn, nhưng phải viết RLS và test chéo công ty riêng.
- Cả hai: trigger chặn sửa `han_goc`; `sua_ban_ghi` và luồng tự động không ghi đè được (TT4 luật 4).
- **Sổ gia hạn:** bảng chỉ ghi thêm `du_an_gia_han` (deal, hạn cũ, hạn mới, bên gây trễ, lý do, người, lúc).
- **Hàm đọc (không sửa 5 hàm chung):**
  - `ds_du_an` mở rộng: thêm % tiến độ, hạn đang chạy, dự báo, chặng, PM; lọc theo người, xưởng, đội lắp, khoảng hạn.
  - `chi_tiet_du_an(deal)` mới: gom deal + chuỗi thẻ + việc + tệp + phát sinh + thành viên + lịch sử. Từng phần kiểm `co_quyen_ban_ghi` của từng thẻ; không xem được thì chỉ trả tóm tắt.
- **Quyền:** không thêm quyền xem. Đề xuất một quyền làm: `du_an.dieu_phoi` (gia hạn, nhắc, đóng dự án, đổi PM), chép mặc định từ `crm.chot`.

### 4.4 Hiện thực hoá
- **Màn 1 — Danh sách dự án `/du-an`** (thay Tổng quan hiện tại):
  - Bốn thẻ số bấm để lọc: Đang chạy · Đúng tiến độ · Nguy cơ trễ · Trễ hạn (+ nhãn "Chưa có hạn").
  - Kiểu xem: Danh sách · Kanban theo chặng (Chốt → Sản xuất → Giao, lắp → Xong) · Hạn (Quá hạn / Hôm nay / Tuần này / Tuần sau / Sau đó) · Theo người · Lịch.
  - Mỗi dòng: tên, khách, chặng (ba chấm), % tiến độ, trạng thái dự báo, PM, hạn đang chạy, số phát sinh mở.
  - Bộ lọc là nút + hộp thoại kéo được (`docs/05`).
- **Màn 2 — Chi tiết dự án `/du-an/:deal`:**
  - Đầu trang: tên, khách, nhãn chặng, cảnh báo trễ / nguy cơ, ba ô CRM · Sản xuất · Lắp đặt (cột đang đứng, người phụ trách, bấm mở thẻ).
  - Tab: **Tổng quan** (tiến độ, hạn gốc và hạn hiện tại, các mốc 7 ngày, hồ sơ liên thông) · **Công việc** (gom theo khối) · **Tiến độ** (thanh bước từng thẻ, chuyển cột tại chỗ qua `chuyen_buoc` sẵn có) · **Phát sinh** · **Tài liệu** · **Vật tư** · **Thành viên** · **Bình luận** (của deal) · **Nhật ký** · **Tiền** (P5, theo quyền).
  - Nút: Gia hạn · Nhắc tiến độ · Kế hoạch SX & VC/LĐ (hộp đã có) · Đóng thi công · Đóng cuối.
- **AI:** chỉ đề xuất (tóm tắt dự án, chỉ ra việc đang chặn); không tự gia hạn, không tự đóng, không nhắn khách.
- **Tắt AI vẫn chạy:** mọi thao tác đều có nút cho người.

### 4.5 Báo cáo hoá
- Nhật ký đủ: mở dự án, mỗi lần gia hạn, nhắc, đóng — ai, lúc nào, lý do.
- Chỉ số tự tính: giữ đúng hạn gốc (%), số ngày trễ theo bên gây trễ, lãi gộp (P5).
- Cảnh báo: dự án trễ hiện ngay trên thẻ số và chuông thông báo; hàm gom lỗi thì trang báo lỗi, không hiện danh sách rỗng.

### 4.6 Sửa chữa hoá
- Mỗi lần gia hạn và mỗi lần ghi đè (đóng khi chưa đủ điều kiện) đều có lý do và người làm.
- Xem lại ngưỡng "nguy cơ 3 ngày" và công thức % sau 4 tuần dùng thật.

### 4.7 Kiểm chứng
- Test SQL đỏ trước, xanh sau cho từng luật L1–L8.
- **Bắt buộc có test chéo công ty:** người công ty bán không thấy việc, tệp, tiền trên thẻ xưởng nếu không có quyền; xưởng không thấy giá bán và thông tin khách qua trang Dự án.
- Thử trên dev bằng hai tài khoản (điều phối công ty bán / quản đốc xưởng).

## 5. Lộ trình — đợt nào xong cũng dùng được

| Đợt | Làm gì | Migration | Ước lượng |
|---|---|---|---|
| **P1** Danh sách dự án đủ dùng | Mở rộng `ds_du_an` (L4, L5, L6), bốn thẻ số, kiểu xem Danh sách + Kanban theo chặng + Hạn | 1 | 2–3 ngày |
| **P2** Chi tiết dự án | `chi_tiet_du_an`, trang `/du-an/:deal` với các tab Tổng quan, Công việc, Tiến độ, Phát sinh, Tài liệu, Thành viên, Bình luận, Nhật ký | 1 | 3–4 ngày |
| **P3** Gốc dự án | L1, L2, L3, L8: mở dự án, hạn gốc, Gia hạn, PM, đóng hai lần; chỉ số giữ đúng hạn gốc | 1–2 | 2–3 ngày |
| **P4** Nhắc và cảnh báo | L7: nhắc dự án trễ, nhắc theo khối, thông báo trong phần mềm; kiểu xem Theo người + Lịch | 1 | 1–2 ngày |
| **P5** Tiền dự án | Doanh thu, đã thu, còn phải thu (086/192), chi phí theo nguồn (đặt xưởng, mua hàng 264, phí vận chuyển, phát sinh có phí), lãi gộp | 1–2 | 3–4 ngày |
| **P6** AI, MCP, hướng dẫn, realtime | Công cụ AI `du_an` trả cả chi tiết; kho hướng dẫn; trang tự cập nhật qua kênh realtime (283) | 0–1 | 1–2 ngày |

- Thứ tự P1 → P2 không cần gốc dự án, làm được ngay trên định nghĩa hiện tại (deal có thẻ liên kết).
- P3 đổi định nghĩa "dự án bắt đầu khi nào" nên phải có trả lời Q1, Q2 trước.
- P5 đụng tiền: thêm cổng Codex và test quyền xem tiền.
- Số migration: dải của pkmax-bit là ≤ 299, đã dùng tới 283 → còn 16 số; kế hoạch này cần 5–8. Sắp hết dải, cần anh cấp dải mới sớm.

## 6. Cần anh quyết

| # | Câu hỏi | Mặc định nếu chưa trả lời |
|---|---|---|
| Q1 | Dự án **bắt đầu khi nào**: khi thu cọc (TT3 đã duyệt) hay khi deal đã bàn giao sản xuất (cách trang Tổng quan đang làm)? | P1–P2 giữ cách hiện tại; P3 chuyển sang "thu cọc hoặc nút mở tay" |
| Q2 | Gốc dự án: **cột trên thẻ deal** (A) hay **bảng riêng mỏng** (B)? | A |
| Q3 | **PM** mặc định là ai: người phụ trách deal, hay phải chỉ định riêng? | Người phụ trách deal; đổi được bằng quyền điều phối |
| Q4 | Người điều phối công ty bán có được xem **việc và tệp trên thẻ xưởng** (công ty khác) trong trang dự án không? | Không — chỉ tóm tắt, trừ khi có quyền ở xưởng hoặc được quản trị hệ sinh thái thêm vào thẻ (282) |
| Q5 | Ai xem được **tiền dự án** (lãi gộp)? | Người có quyền xem tiền nhạy cảm của deal; xưởng và đội lắp không bao giờ |
| Q6 | Có nhắc trễ qua **Zalo nội bộ** không? | Chưa — chỉ thông báo trong phần mềm |
| Q7 | CLAUDE.md ghi "Sản xuất: chưa xây thêm trước khi duyệt đặc tả v0.3". Phân hệ Dự án dựa trên phần Sản xuất pkmax-bit đã làm (260–282). Anh xác nhận hướng này? | Chờ anh; P1–P2 chỉ đọc dữ liệu đã có, không xây thêm Sản xuất |
| Q8 | Tên: "Dự án", "Đơn hàng" hay "Công trình"? | "Dự án" |

## 7. Chấm tứ hợp (sơ bộ)
- **Pháp:** không thu thêm dữ liệu cá nhân; không đưa dữ liệu ra ngoài công ty. Đạt.
- **Tình:** giữ hạn đã hứa với khách (hạn gốc), trễ ghi đúng bên gây trễ để không ai bị chấm oan.
- **Lý:** một màn thay ba màn; rủi ro chính là lộ dữ liệu chéo công ty → chặn bằng "không cấp thêm quyền xem" + test chéo công ty.
- **Lệ:** theo TT3, TT4, TT5; không sửa 5 hàm chung; chờ Q7 về luật "chưa xây Sản xuất".
- **SIẾT hay NỚI:** P1, P2, P4 không đổi quyền. P3 thêm một quyền làm (`du_an.dieu_phoi`). P5 không nới quyền xem tiền.
