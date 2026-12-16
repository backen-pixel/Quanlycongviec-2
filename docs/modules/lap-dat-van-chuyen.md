# Lắp đặt – Vận chuyển: đặc tả và kế hoạch

Lập 01/12/2026. **Trạng thái: [đề xuất]**, chưa ai duyệt.
Theo CLAUDE.md 2.1 và docs/13 TT5: phần mới phải có đặc tả 6 mục và được anh duyệt trước khi viết code. Đợt 0 (mục 8) chỉ vá code cho đúng luật đã có, nên làm được ngay. Từ Đợt 1 trở đi phải chờ anh duyệt đặc tả này.

**Nền xây** (ADR-0001):
- Xây ở QLCV-2, trên module `ldvc` đã có (migration 009, 260–297).
- Luồng người dùng lấy từ QLCV1 (`/vc`).
- Luật lấy từ docs/13: TT2 luật 5, TT4 mục 3, TT6 luật 6; ADR-0003 mục 1.
- Chỗ lệch giữa các nguồn thì docs/13 và ADR thắng (CLAUDE.md mục 5).

**Nguồn đã đọc (01/12):**
- QLCV1 `origin/main`: `LogisticsDashboard`, `ProductionDetail` (moduleKey vc), `vcHandover*`, `deliveryGate`, `workshop_teams`, `vc-mobile`.
- QLCV-2: các hàm ldvc (262–296), giao diện `KhoiSanXuat`, `LichLapTuan`, `HopKeHoachSx`, `docs/huong-dan/lap-dat-*.md`.
- Chạy lại một đơn thật trên PGlite: docs/24, docs/25 mục 6.

---

## 0. Hiện trạng: QLCV-2 đã có gì, QLCV1 có gì

| Việc | QLCV-2 hôm nay | QLCV1 |
|---|---|---|
| Lệnh lắp từ xưởng / Sale lập kế hoạch trước | Có (`tao_the_ldvc` 282, `ke_hoach_ldvc` 281). Thẻ "Lắp đặt tạm" khoá ở cột đầu (279) | Có, qua bình luận `vc_handover` trên deal và cột tạm |
| Xác nhận hai bên (xưởng + VC) | Chỉ "Tiếp nhận" (`tiep_nhan_the`) | Có, tạo 3 sự kiện lịch |
| Ngày lấy hàng, giờ lấy, ngày lắp, giờ lắp, số ngày lắp | Có. Chặn ngày đã qua (296); lấy hàng ≤ lắp | Có, thêm mốc "tới nơi" |
| Lịch hẹn Lấy hàng / Lắp đặt | Tự tạo và dời (281) | Có |
| Cổng giao hàng | **Chặn theo tiền** (262), ghi đè có lý do | Cổng theo tiền + mặt bằng, mặc định chỉ cảnh báo, không có giao diện |
| Kanban, Lịch lắp tuần, xuất CSV | Có | Kanban 5 kiểu xem; lịch 45 ngày; xuất Excel |
| Đội giao / đội lắp, trưởng đội | **Chưa có**. Chỉ có vai `doi_lap` | `/vc/teams`: đội giao, đội lắp, trưởng đội, gán đội cho dự án |
| Nghiệm thu, biên bản, ngày lắp thực tế | **Chưa có**. Cột Nghiệm thu cần quyền chốt, đội lắp không có quyền này | Không có (chỉ checklist trong việc) |
| Sự cố | Loại phát sinh "Sự cố" (263) | Có API, giao diện bỏ dở |
| Phí VC–LĐ | Ghi vào giá trị thẻ LĐ, nhưng Tiền dự án **không đọc** (286 trả null) | Một ô do kế toán nhập, tự đẩy vào sổ chi phí |
| Che dữ liệu khách với đội lắp | **Chưa che**: mô tả thẻ có đủ tên, SĐT, địa chỉ (282:440) | Không che |
| Đồng bộ deal | Nghiệm thu → deal sang giai đoạn CRM đã chọn (`dong_bo_crm`) | Đồng bộ nhiều cột: Vận chuyển, Lắp đặt, Hoá đơn |
| App điện thoại đội lắp | Chưa có, dùng web | `vc-mobile`: Kanban, xác nhận, ảnh; không định vị |

---

## 1. Tư tưởng hoá

**Mục tiêu:** giữ lời ngày lắp đã hứa với khách (TT3 "điểm giữ lời", TT4).

**KPI:**
1. **Lắp đúng hẹn:** tỉ lệ thẻ có ngày lắp thực tế ≤ ngày lắp đã hứa. Tính bằng hạn gốc khi có (TT4 mục 5), chưa có thì tạm tính bằng ngày lắp lúc bàn giao.
2. **Lắp xong → nghiệm thu:** số ngày từ ngày lắp tới lúc khách ký.
3. **Sự cố trên 100 đơn**, chia theo bên gây ra.

**Ranh giới:**
- Đội lắp không thấy giá bán, tiền cọc, SĐT khách (TT6 luật 6).
- AI chỉ đọc và đề xuất (TT7).
- Phần này không ghi sổ tiền. Phí VC–LĐ chỉ là một con số để Tiền dự án đọc.

**Chủ dữ liệu:** Điều phối VC–LĐ của công ty lắp. Đội trưởng lắp ghi mốc lắp xong / nghiệm thu.

**Quyết định cần người (nặng về tình):** gia hạn lệnh lắp, ghi đè cổng, nhận lỗi sự cố.

## 2. Công thức hoá (luật "nếu … thì …")

| # | Luật | Nhãn | Hôm nay |
|---|---|---|---|
| L1 | Lệnh lắp sinh khi xưởng bàn giao, hoặc khi Sale lập kế hoạch từ deal. Một thẻ SX có một thẻ LĐ | [PM, theo code 262/281] | Có |
| L2 | Ngày lấy hàng ≤ ngày lắp; không đặt ngày đã qua | [PM] | Có (279, 296) |
| L3 | **Cổng giao** = QC đạt + mặt bằng sẵn sàng + an toàn. **Không xét tiền**: thiếu tiền chỉ hiện cảnh báo và báo kế toán | docs/13 TT2 luật 5 [mặc định 21/11] | **Trái**: 262 chặn theo tiền → xem Q-LĐ1 |
| L4 | Đội lắp chỉ thấy tên viết tắt, địa chỉ lắp, SĐT bị che (bấm xem thì ghi người xem), và chỉ của lệnh mình làm | docs/13 TT6 luật 6 [mặc định 21/11] | **Trái**: mô tả ghi đủ, `ds_ban_ghi` không che với ldvc |
| L5 | Nghiệm thu: đội trưởng lắp ghi "khách ký biên bản" tại nhà khách, kèm ảnh biên bản (điều phối ghi thay được), không ai duyệt. Ngày lắp thực tế = lúc ghi. Đợt tiền 2 vào công nợ ngay | docs/13 TT2 luật 5 [mặc định 21/11] | Chưa có |
| L6 | Trước khi xưởng giao hàng: chỉ PM / Sale đổi ngày lắp (ở deal). Sau khi giao: đội trưởng tự gia hạn lệnh lắp của đội, ghi lý do + bên gây trễ, không vượt hạn dự án | docs/13 TT4 mục 3 [mặc định 22/11] | Chưa có (chỉ đổi được ở deal) |
| L7 | Sự cố ghi bên gây ra (xưởng / vận chuyển / lắp / khách). Hàng hư khi vận chuyển tính cho bên vận chuyển | ADR-0003 [ANH 23/11] | Có loại "Sự cố", chưa có bên gây |
| L8 | Phí VC–LĐ = giá trị thẻ LĐ, chỉ người xem được tiền mới thấy; Tiền dự án đọc con số này | [PM, docs/22a] | Ghi được, không được đọc |
| L9 | Deal Thua hoặc bị xoá → thẻ LĐ đang mở dừng lại, điều phối được báo | [đề xuất, docs/25 C5] | Chưa có |
| L10 | Nhắc: lệnh chưa tiếp nhận sau N giờ; tới ngày lấy hàng mà chưa qua cổng; qua ngày lắp mà chưa nghiệm thu. N nằm trong cài đặt, không nằm trong code | [đề xuất] | Chưa có |
| L11 | Đổi đơn vị lắp khi thẻ LĐ chưa tiếp nhận: Sale đổi tại chỗ (như 295 cho xưởng) | [đề xuất] | Chưa có (phải xoá rồi bàn giao lại) |

## 3. Số hoá (dữ liệu, quyền)

**Dữ liệu cần thêm** (mỗi bảng có `cong_ty_id`, RLS, khoá ngoại theo công ty):
- `doi_ldvc` (công ty, tên, loại `giao` | `lap`, đang dùng) và `doi_ldvc_nguoi` (đội, nhân viên, `truong_doi`). Học từ `workshop_teams` của QLCV1, bỏ phần không ai dùng (xe, biển số).
- Thẻ LĐ thêm:
  - `doi_giao_id`, `doi_lap_id`;
  - `lap_xong_luc` (ngày lắp thực tế);
  - `nghiem_thu_luc`, `nghiem_thu_boi`, `mat_bang_san_luc`.
  - Ảnh biên bản là tệp nhóm "Biên bản" gắn việc nghiệm thu, không thêm bảng.
- Phát sinh loại Sự cố thêm trường `ben_gay` (xưởng | vận chuyển | lắp | khách).
- Ngưỡng nhắc (L10) để trong cài đặt module, có nhật ký. Khi Móng K8 (bảng luật có phiên bản) xong thì chuyển sang đó.

**Ai được gì:**

| Việc | Sale | Quản đốc | Điều phối VC–LĐ | Đội trưởng lắp | Thợ |
|---|---|---|---|---|---|
| Lập kế hoạch / đổi đơn vị lắp (chưa tiếp nhận) | ✔ | — | — | — | — |
| Tiếp nhận, giao đội, đặt ngày giờ lấy hàng | — | — | ✔ | — | — |
| Ghi mặt bằng sẵn sàng | ✔ | — | ✔ | ✔ | — |
| Ghi đè cổng (có lý do) | — | — | ✔ (`ldvc.ghi_de_cong`) | — | — |
| Gia hạn lệnh lắp sau khi giao (L6) | — | — | ✔ | ✔ | — |
| Ghi lắp xong / nghiệm thu (L5) | — | — | ✔ | ✔ | — |
| Ghi sự cố | ✔ | ✔ | ✔ | ✔ | ✔ |
| Xem SĐT khách (có ghi người xem) | ✔ | — | ✔ | ✔ | — |
| Xem phí VC–LĐ | (deal) | — | ✔ | — | — |

## 4. Hiện thực hoá (màn hình, luồng)

1. **Kanban LĐ:** chip mốc Lấy / Lắp / Quá hạn, đội, nhãn "Tạm". Khối "Cổng giao hàng" chỉ hiện khi pipeline có cột cổng.
2. **Chi tiết thẻ LĐ, khối Lệnh lắp đặt:**
   - sửa giờ lấy hàng; gán đội giao / đội lắp;
   - nút "Mặt bằng sẵn sàng", nút "Gia hạn lệnh lắp" (L6), nút "Lắp xong & nghiệm thu" (L5: ảnh biên bản, ghi chú).
3. **Thông tin khách cho đội:** tên viết tắt + địa chỉ; SĐT che, nút "Xem SĐT" ghi nhật ký (L4).
4. **Hộp Kế hoạch SX & VC/LĐ (Sale):** đổi đơn vị lắp khi chưa tiếp nhận (L11). Hộp bàn giao của xưởng thêm giờ lấy hàng và ghi chú.
5. **Trang Đội VC–LĐ** (`/modules/ldvc/doi`): đội, người, trưởng đội.
6. **Lịch lấy hàng – lắp:**
   - mở rộng Lịch lắp tuần: 7 / 14 / 45 ngày;
   - cột xưởng, đơn vị, đội, địa chỉ;
   - lắp nhiều ngày hiện đủ các ngày; lọc theo người tham gia;
   - xuất CSV.
7. **AI:**
   - `lich_lap` đã có;
   - thêm đọc "lệnh chờ tiếp nhận, chờ nghiệm thu, sự cố tuần" (chỉ đọc, không SĐT).
   - Tắt AI thì mọi việc vẫn chạy bằng người.
8. **Điện thoại:** đội dùng web trên điện thoại. App và định vị chờ Q-E2 (docs/18).

## 5. Báo cáo hoá

- **Khối Giao – lắp ở Tổng quan dự án:** "chờ nghiệm thu" tính từ `lap_xong_luc` / `nghiem_thu_luc` thật, bỏ cách suy ra ở 288:85. Thêm 3 KPI ở mục 1, xem theo đội và theo tháng.
- **Nhật ký đủ các việc sau:** tiếp nhận, đổi ngày, gia hạn (lý do + bên), ghi đè cổng, mặt bằng, xem SĐT, nghiệm thu, sự cố.
- **Cảnh báo khi hỏng âm thầm:** lịch hẹn không tạo được (281:205 đang nuốt lỗi) thì hiện nhãn trên thẻ.

## 6. Sửa chữa hoá

- Mỗi lần ghi đè cổng và mỗi lần gia hạn là một dòng nhật ký có lý do. Hằng tháng PM xem lại, để thấy luật nào cần đổi.
- Kịch bản chạy lại đơn thật (docs/25 E1) chạy mỗi khi đổi luồng.

## 7. Kiểm chứng (xong khi)

- Mỗi luật L1–L11 có test SQL: đỏ trước khi làm, xanh sau khi làm.
- L4 có **test chéo công ty**: đội lắp công ty khác không thấy SĐT, giá, thẻ của lệnh khác (CLAUDE.md 2.5).
- Việc đụng dữ liệu khách (L4) và tiền (L3, L8): thêm Codex 0 CHẶN.

---

## 8. Kế hoạch theo đợt

**Đợt 0. Vá code cho đúng luật đã có. Làm được ngay, khoảng 1 migration (298):**

| # | Việc | Luật | Rủi ro / cổng soát |
|---|---|---|---|
| V1 | Che dữ liệu khách với đội lắp: mô tả thẻ LĐ chỉ ghi tên viết tắt + địa chỉ; `ds_ban_ghi` / chi tiết che SĐT với ldvc; nút Xem SĐT có nhật ký | L4 | Dữ liệu khách → test chéo công ty + Codex |
| V2 | Tiền dự án đọc phí VC–LĐ từ giá trị thẻ LĐ | L8 | Tiền → Codex |
| V3 | Thống nhất quyền ghi đè: `ModulePage` dùng `ldvc.ghi_de_cong`; sửa nhãn "quyền chốt" ở TabErp, KhoiSanXuat và kho hướng dẫn | L3 | Thấp |
| V4 | Khối Cổng giao chỉ hiện khi pipeline có cột cổng | L3 | Thấp |
| V5 | Lịch lắp tuần: lọc theo người tham gia; lắp nhiều ngày hiện đủ | — | Thấp |
| V6 | Sửa giờ lấy hàng trên thẻ LĐ; hộp bàn giao của xưởng có giờ + ghi chú | L2 | Thấp |
| V7 | Deal Thua / xoá → thẻ SX, LĐ đang mở được báo và dừng (C5) | L9 | Không sửa thân `chuyen_buoc` (5 hàm chờ pkmax-bit): dùng trigger trên `ban_ghi` |

**Đợt 1. Lõi giữ lời (chờ anh duyệt đặc tả):**
- Đội VC–LĐ (bảng, trang, gán đội).
- Nghiệm thu L5 (đội trưởng, ảnh biên bản, ngày lắp thực tế).
- Gia hạn lệnh lắp L6.
- Mặt bằng sẵn sàng.
- Đổi đơn vị lắp L11.
- Sự cố có bên gây L7.

**Đợt 2. Nhìn và nhắc:**
- Kanban có chip mốc.
- Lịch lấy hàng – lắp 45 ngày.
- Nhắc theo ngưỡng L10.
- 3 KPI và khối Giao – lắp dùng số thật.
- Công cụ AI đọc lệnh chờ / sự cố.

**Đợt 3. Để sau:**
- Bảo hành (TT3).
- Đơn giá và công nợ đơn vị lắp ngoài.
- App điện thoại, định vị (Q-E2).
- Đồng bộ nhiều cột deal như QLCV1 (nếu anh muốn giữ cột "Vận chuyển / Lắp đặt / Hoá đơn" ở CRM).

**Rủi ro chung:** thân `chuyen_buoc` hiện ở 269, đang mang cổng giao và chặn bàn giao lắp. Bản nối 357/369 của đội AI nếu ghi đè hàm này mà không gộp thân thì hai chặn đó mất mà không báo lỗi (docs/15:35). Phải báo trước cho người gộp.

## 9. Cần anh chốt

| # | Câu hỏi | Đề xuất | Ảnh hưởng |
|---|---|---|---|
| Q-LĐ1 | Cổng giao có xét tiền không? (docs/13 ghi không; code 262 chặn) | Theo docs/13: không chặn, chỉ cảnh báo đỏ + báo kế toán; vẫn chặn theo QC + mặt bằng | L3, V3, V4 |
| Q-LĐ2 | Đội trưởng là vai mới, hay cờ "trưởng đội" trong bảng đội? | Cờ trong bảng đội (ít vai, đổi người dễ) | L5, L6 |
| Q-LĐ3 | Nghiệm thu không ai duyệt, đợt 2 vào công nợ ngay: giữ như docs/13? | Giữ | L5 |
| Q-LĐ4 | Đơn vị vận chuyển / lắp ngoài: có tài khoản trong QLCV-2 không, hay chỉ ghi tên? | Chỉ ghi tên + điều phối nội bộ ghi thay (như "công ty lắp ngoài" của QLCV1) | Đội, quyền |
| Q-LĐ5 | Có cần "xác nhận hai bên" (xưởng + VC) như QLCV1, hay "Tiếp nhận" là đủ? | Tiếp nhận là đủ; mốc "tới nơi" bỏ | L1 |
| Q-LĐ6 | Có giữ cột "Vận chuyển / Lắp đặt / Hoá đơn" ở CRM như QLCV1 không? | Không: deal sang Khách khi thắng, theo dõi bằng hành trình | Đợt 3 |
