# 35 — Kế hoạch làm phần Kế toán

Lập 09/12/2026, nhánh `viec/pkmax-bit` (commit `f1aa7a1`). **Trạng thái: [đề xuất]**, chưa ai duyệt.

**Tài liệu này không phải đặc tả mới.** Hai bản đặc tả đã có, cả hai chưa duyệt:
- **KT v1:** [`modules/tai-chinh-ke-toan.md`](modules/tai-chinh-ke-toan.md) (02/12). Có luật KT1–KT18, bảng "ai được gì", câu hỏi Q-KT1…Q-KT15.
- **KT v2:** [`modules/tai-chinh-ke-toan-v2.md`](modules/tai-chinh-ke-toan-v2.md) (04/12). Có 8 chức năng C-01…C-21, chia lô T0–T7, câu hỏi N-1…N-8.

Tài liệu này làm ba việc:
1. cập nhật hiện trạng tới 09/12;
2. gộp hai cách chia đợt (KT v1 mục 8.3, KT v2 mục 7) thành một thứ tự;
3. nêu những câu tối thiểu anh cần trả lời để bắt đầu.

Vì sao cần làm: theo [docs/34](34-doi-chieu-qlcv1-qlcv2-toan-bo.md) mục 15, Kế toán là phần lớn nhất còn thiếu trước khi bỏ được QLCV1.

---

## 1. Luật phải theo (đã có, không bàn lại)

- **Phần mới:** đặc tả 6 mục, anh duyệt rồi mới viết code (CLAUDE.md 2.1).
- **Kế toán quản trị, không làm sổ cái pháp lý.** Sổ thuế, tờ khai, hoá đơn điện tử để phần mềm kế toán thuế làm (docs/09 mục 2.6).
- **Sổ tiền chỉ ghi thêm.** Sai thì ghi bút đảo, không xoá, không sửa (docs/13 TT1-T4 [duyệt]).
- **Đụng tiền:** mọi PR cần soát phiên mới và Codex 0 CHẶN trên commit cuối (CLAUDE.md 2.5).
- **Nới quyền xem tiền, hoặc mở kênh xuất tệp:** phải có test chéo công ty, thiếu là CHẶN.
- **Không làm khi chưa trình anh:** chạy migration trên CSDL thật, phát hành ngưỡng tiền, chuyển dữ liệu thu chi từ QLCV1 (CLAUDE.md 2.8).
- **AI chỉ đọc**, và chưa được đọc số tiền (Q-E5 docs/18, Q-25.3).

## 2. Hiện trạng 09/12: đổi gì so với hai bản đặc tả

| Việc | Lúc viết đặc tả | Nay | Ảnh hưởng tới kế hoạch |
|---|---|---|---|
| Nhánh `not-tien` (480–483: chặn xoá deal còn tiền, sửa tiền phải có lý do, nhắc đợt quá hạn, phát sinh cho khách) | Chưa gộp | **Đã có** trên `viec/pkmax-bit` | Lô sau lấy thân hàm từ 480–483 |
| Xoá khoản thu | Xoá cứng, không lý do (461) | **Vẫn xoá cứng**, nhưng phải có lý do và báo người chốt tiền (532) | Lô 0 vẫn phải làm: đổi "Xoá" thành "Đảo" |
| Công nợ | Danh sách hoá đơn còn nợ | Thêm hạn đợt, số quá hạn theo đợt, nhãn "đã đảo"; có `ds_deal_chua_hoa_don` (533) | Tab Phải thu, Việc cần làm dùng lại được, ít phải viết mới |
| Huỷ, đảo hoá đơn phát sinh | — | Đã chặn đi vòng (510, 511) | Lô 5 (hoàn tiền) phải đọc thân 511 |
| Cọc trên thẻ Sản xuất, hạng mục theo hoá đơn | — | 490, 536 | Lô 1, mục Việc cần làm có thêm "cọc chưa thu" |
| Số migration KT v2 dự kiến (500–519) | Còn trống | **Đã bị việc khác dùng** (500–550) | Đổi dải số, xem mục 5 |
| Phiếu trình anh (`nghien-cuu/phieu-trinh-anh-hung.md`) | Chưa có lời duyệt | **Vẫn chưa có lời duyệt nào** | Chỉ Lô 0 làm được ngay |

Khoá ngoại `khoan_thu.chung_tu_id` và `chung_tu_dong.chung_tu_id` vẫn là `on delete cascade` (`database/086_chung_tu_ban_hang.sql:45`, `:71`). Xoá một chứng từ sẽ kéo theo xoá khoản thu. Lô 0 đổi sang RESTRICT.

## 3. Thứ tự làm (gộp KT v1 và KT v2)

Nguyên tắc xếp:
1. Vá đúng luật đã duyệt trước.
2. Rồi cho kế toán **nhìn được tiền** (chủ yếu là đọc, rủi ro thấp, giống bảng đối chiếu deal của QLCV1).
3. Sau đó mới đổi cách ghi tiền.
4. Cuối cùng mới đến sổ chi, chốt kỳ, xuất tệp.

Mỗi lô là một PR, các PR đi lần lượt.

| Lô | Làm gì | Lấy từ | Giống QLCV1 | Bắt đầu khi | SIẾT / NỚI | Cỡ |
|---|---|---|---|---|---|---|
| **0** | Đảo khoản thu thay cho xoá: dòng âm trỏ dòng gốc, có lý do, mỗi dòng chỉ đảo một lần. Trigger chặn sửa / xoá `khoan_thu`. Khoá ngoại cascade đổi sang RESTRICT. Nút "Xoá" ở `ChungTuChiTiet.jsx:110` đổi thành "Đảo"; route `DELETE /chung-tu/thu/:id` đổi thành `POST …/dao` | KT v1 V1–V3, KT v2 T0 | — | **Ngay**: luật TT1-T4 đã duyệt, là phần hợp pháp (lưu chứng từ) | SIẾT | Nhỏ |
| **1** | Vai mẫu **Kế toán**, quyền `ke_toan.xem`. Trang `/ke-toan` thay mục "Sắp có", gồm 3 tab: **Việc cần làm** (deal chốt chưa có hoá đơn, đợt quá hạn, lắp xong chưa thu, cọc chưa thu), **Phải thu** theo tuổi nợ 0–30 / 31–60 / 61–90 / > 90, theo khách và theo deal, **Lãi gộp dự án** (`tien_du_an`, nhãn "tạm tính") | KT v1 Đợt 1, KT v2 C-01 | `/ketoan/dashboard`, `/ketoan/cong-no` | Anh duyệt đặc tả + trả lời **2.3** + **Q-KT3** | **NỚI**: kế toán thấy tiền cả công ty | Vừa |
| **2** | Khoản thu hai trạng thái: Sale ghi "khách báo đã trả", kế toán bấm "xác nhận". Sale mất nút đảo, thay bằng "đề nghị đảo" / "đề nghị chuyển". Thêm tab **Sổ tiền deal** | KT v2 C-02…C-05 | `/ketoan/deals/:id` (Ghi nhận thu, Đánh dấu đã nhận) | **2.2** + **N-1** | SIẾT với Sale, NỚI phần đọc sổ | Lớn |
| **3** | **Quỹ**: tiền mặt và tài khoản ngân hàng. Khoản thu gắn quỹ, tab **Sổ quỹ** (mới có phần thu), tờ in hiện tài khoản mặc định. Nhập tay số dư đầu | KT v1 KT7 | `/ketoan/bank-accounts` | **Q-KT13** | Không nới | Nhỏ |
| **4** | **Sổ chi** `khoan_chi` và nhóm chi. Ghi chi tự động từ đơn mua đã nhận, phí lắp đặt, phát sinh có phí; thêm được dòng chi tay. Tab **Phải trả** (nhà cung cấp, đơn vị lắp). `tien_du_an` đọc sổ chi nên lãi gộp có thêm nguồn | KT v1 KT5, KT6; KT v2 `khoan_chi`; khớp `chi-phi-ben-chiu.md` | `/ketoan/chi-phi`, `/ketoan/chi-phi/setup` | **2.5** + đặc tả chi phí – bên chịu khớp chữ ký `khoan_chi` | Thêm đường tiền ra | Lớn |
| **5** | Hoàn tiền cho khách (đi sổ thu), đền khách (đi sổ chi). Giám đốc duyệt, khác người đề nghị | KT v2 C-06 | — | **2.7** + **3.7** + Lô 4 | Thêm đường tiền ra | Vừa |
| **6** | Hoá đơn: người mua riêng, tách hoá đơn, ô **số hoá đơn điện tử** ghi tay | KT v2 C-10, KT v1 KT16 | Thay một phần MISA | **2.8** | NỚI nhẹ | Vừa |
| **7** | Đối soát với sao kê (tải tệp lên), kiểm quỹ tiền mặt, **chốt kỳ tháng**, **xuất tệp** cho phần mềm thuế, dòng tiền thực và dự kiến | KT v1 KT8–KT15, KT v2 C-21 | — | **5.1** + **Q-KT6**, **Q-KT8**, **Q-KT9** | Kênh xuất tệp | Lớn |

**Để sau (không nằm trong 8 lô):**
- phát hành hoá đơn điện tử qua API MISA;
- nối API ngân hàng;
- duyệt chi theo ngưỡng (cần Móng K8 và anh phát hành ngưỡng);
- AI đọc số tiền;
- xoá nợ khó đòi;
- chuyển số dư và lịch sử thu chi từ QLCV1.

**Lô 2 và Lô 3** không đụng cùng hàm, đổi chỗ cho nhau được nếu anh trả lời Q-KT13 trước 2.2.
**Lô 6** độc lập với Lô 4 và Lô 5, chen vào sớm được khi có câu 2.8.

## 4. Câu cần anh trả lời (tối thiểu để chạy)

Câu đầy đủ, kèm phương án và lý do, ở phiếu `nghien-cuu/phieu-trinh-anh-hung.md` và mục 10 của hai bản đặc tả. Bảng dưới chỉ xếp theo **mở được lô nào**.

| Thứ tự hỏi | Câu | Đề xuất của đội | Mở lô |
|---|---|---|---|
| 1 | **Duyệt đặc tả** KT v1 + KT v2 (hoặc duyệt riêng phần của Lô 1) | Duyệt theo lô, bắt đầu từ Lô 1 | 1–7 |
| 2 | **2.3** Kế toán xem tiền cả công ty hay từng thẻ? | B: cả công ty mình, thấy tên khách và MST, không thấy SĐT, mỗi lần xem ghi nhật ký | 1 |
| 3 | **Q-KT3** Sale có thấy giá vốn và lãi gộp không? | Không. Tách quyền "xem giá vốn / lãi gộp" | 1 |
| 4 | **2.2** + **N-1** Ai ghi khoản thu, ai đọc sổ tiền deal? | Sale ghi "khách báo", kế toán xác nhận, hạn 1 ngày làm việc. Sổ tiền: người xem được tiền của deal và kế toán | 2 |
| 5 | **Q-KT13** Số dư đầu quỹ và công nợ cũ ở QLCV1 | Nhập tay số dư đầu. Công nợ cũ ở lại QLCV1 | 3 |
| 6 | **2.5**, **2.7**, **3.7** Hoàn / đền, ai duyệt, ngưỡng | Hoàn đi sổ thu, đền là khoản chi. Giám đốc duyệt. Anh điền ngưỡng | 4, 5 |
| 7 | **2.8** Hoá đơn tách, người mua, số HĐĐT | B | 6 |
| 8 | **5.1**, **Q-KT6**, **Q-KT8**, **Q-KT9** Đối soát, phần mềm thuế đang dùng, chốt kỳ | Tải tệp sao kê. Cần một tệp mẫu của phần mềm thuế. Kế toán chốt trước ngày 10 | 7 |

Câu 1–3 đủ để làm Lô 1. Câu 4 trở đi hỏi dần, không cần chờ hết.

## 5. Cách làm mỗi lô

- **Số migration:** dải 500–519 của KT v2 đã bị dùng. Đề nghị giữ **560–579** cho Kế toán: Lô 0 = 560, Lô 1 = 561–562… Trước mỗi lô, chạy `ls database | grep '^5[6-7]'` trên mọi nhánh đang mở để chắc số còn trống.
- **Thân hàm:** lấy thân mới nhất của các hàm tiền trước khi sửa:
  - `tien_du_an`: 299;
  - `ds_chung_tu`: 533;
  - `xoa_khoan_thu`: 532;
  - `ghi_khoan_thu`, `luu_dot_tt`: 461 / 481;
  - huỷ hoá đơn: 511.

  Dùng `create or replace` mà lấy nhầm thân cũ thì thân mới mất mà không báo lỗi (CLAUDE.md 2.2).
- **Không sửa thân 5 hàm chung** (CLAUDE.md 2.3). Kế hoạch này không lô nào cần sửa.
- **Mỗi lô phải có:**
  - test SQL đỏ trước, xanh sau, ở `database/tests/`;
  - test chéo công ty cho lô NỚI (1, 2, 6, 7);
  - test xưởng / đội lắp không thấy công nợ khách;
  - mô tả màn ở `huong-dan.json`, mục menu ở `phanHe.js`;
  - mỗi file màn ≤ 400 dòng, bộ lọc là nút + `HopLoc`.
- **Kiểm trước khi đẩy:** PGlite đủ bộ (0 test lỗi, 0 migration lỗi), test backend, `npm --prefix frontend run build`. Ghi số pass / fail và SHA vào thân PR.
- **Cổng gộp:** thân PR đủ 6 mục (CLAUDE.md 2.4), soát phiên mới 0 CHẶN, Codex 0 CHẶN.
- **Áp lên CSDL dev:** hỏi lại từng lần. Lên CSDL thật: trình anh.

## 6. Rủi ro

- **Lô 0 đổi cách cộng tiền:** dòng âm chảy qua `cap_nhat_tt_hoa_don`, `tien_du_an`, `tien_cac_du_an`, `thieu_thanh_toan`, `chung_tu_doi_tac`, `ds_chung_tu`, nhắc đợt 482. Mỗi hàm cần một test có dòng đảo.
- **Lô 2 đổi thói quen Sale:** hôm nay Sale ghi thẳng là đã thu. Nếu không ai xác nhận, cổng giao hàng (đang xét tiền) sẽ chặn. Câu Q-25.2 (cổng có xét tiền không) vẫn chờ anh, nên phải trả lời trước Lô 2.
- **Lô 4 phụ thuộc đặc tả Sản xuất v0.3:** chưa có giá đặt xưởng, nên phải trả xưởng chỉ ghi được bằng khoản chi tay (Q-KT11).
- **Chưa có CSDL thử riêng:** chỉ test được trên PGlite. Phần ghi đồng thời (hai người bấm "Ghi thu" cùng lúc) phải thử trên Postgres thật trước khi deploy (docs/14 mục 5.1).

## 7. Việc tiếp theo

1. **Lô 0:** đã viết ở migration 560 (09/12). Chờ soát phiên mới và Codex 0 CHẶN.
   **Lô 1 (bản không nới):** đã viết ở migration 561 (09/12). Trang `/ke-toan` có 3 tab: Việc cần làm, Phải thu, Lãi gộp dự án; giao diện theo bản vẽ Stitch KT1, KT2, KT6.
   Trang chỉ hiện deal mà người xem đã có quyền "Xem giá trị tiền", nên chưa cần câu 2.3, Q-KT3 và vai mẫu Kế toán (C-01). Khi anh trả lời 2.3 thì mới làm phần nới quyền.
   Người dùng pkmax-bit cho làm trong giai đoạn phát triển, trước khi anh Hùng duyệt đặc tả (như 538).
2. Song song: đưa câu 1–3 ở mục 4 lên anh (có thể trích thành phiếu ngắn bằng skill `founder-decision`).
3. Anh trả lời xong câu 1–3 thì làm Lô 1.
