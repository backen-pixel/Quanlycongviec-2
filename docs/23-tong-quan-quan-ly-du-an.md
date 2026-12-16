# 23 — Làm lại Tổng quan dự án: chức năng cho người quản lý tổng

Lập 30/11/2026. **Trạng thái: [đề xuất].** Nối tiếp `docs/22` (mục 1a: Dự án bao trùm phần sau CRM).
Tài liệu này chỉ nói về **một trang**: Tổng quan dự án `/du-an` — màn làm việc hằng ngày của người quản lý tổng mọi dự án đang chạy qua hành trình ERP (chốt → sản xuất → giao, lắp → thu tiền) và qua từng phần của ERP (Sản xuất, Lắp đặt – Vận chuyển, Thu mua – Kho, Tiền).

## 1. Người dùng và năm câu hỏi mỗi sáng

Người dùng: **quản lý tổng dự án** (điều phối / giám đốc công ty bán). Không làm thay xưởng hay đội lắp; việc của họ là **thấy sớm chỗ sắp hỏng và đẩy đúng người**.

Trang phải trả lời được, không cần bấm:
1. Hôm nay **việc gì cần tôi xử lý**, của dự án nào, ai đang giữ?
2. Các dự án đang **dồn ở chặng nào** của hành trình?
3. Dự án nào **trễ hoặc sắp trễ**, trễ ở phần nào?
4. Từng phần ERP có **quá tải hay kẹt** không (xưởng, đội lắp, vật tư, tiền)?
5. Tuần này **phải giao, lắp, thu** những gì?

Trang hiện tại (P1, migration 284) mới trả lời được câu 3 và một phần câu 2.

## 2. Bố cục trang mới (từ trên xuống)

```
┌ Tổng quan dự án · [Công ty ▾] ················ [Bộ lọc] [Làm mới] [Xuất Excel] ┐
│ A1  DẢI HÀNH TRÌNH                                                          │
│  Chờ bàn giao → Chờ xưởng nhận → Đang sản xuất → Chờ giao → Giao, lắp →      │
│       3 (1 trễ)      2             14 (3 trễ)        4        6 (1 trễ)       │
│                                              → Chờ thu tiền → Xong tháng này  │
│                                                    5              9           │
├──────────────────────────────────────────────────────────────────────────────┤
│ A2  SỨC KHOẺ: Đang chạy 34 · Đúng tiến độ 26 · Nguy cơ 3 · Trễ 5 · Chưa hạn 0 │
├───────────────────────────────┬──────────────────────────────────────────────┤
│ A3  CẦN XỬ LÝ HÔM NAY (12)     │ B  TỪNG PHẦN ERP                             │
│  ● Trễ 3 ngày · Bếp chị Hà    │  [Sản xuất]  chờ nhận 2 · trễ 3 · tải 85%    │
│    Sản xuất · anh Bình [Nhắc] │  [Giao, lắp] tuần này 6 · cổng chặn 1        │
│  ● Chờ xưởng nhận 2 ngày …    │  [Vật tư]    chờ mua 4 · trễ hẹn 2           │
│  ● Vật tư chưa về, lắp 05/12  │  [Tiền]      còn phải thu 412 tr · quá hạn 3 │
│  …                            │  [Phát sinh] mở 7 · quá hạn 2                │
├───────────────────────────────┴──────────────────────────────────────────────┤
│ A4  DỰ ÁN   [Danh sách] [Kanban] [Hạn] [Lịch] [Theo người]                    │
└──────────────────────────────────────────────────────────────────────────────┘
```

Điện thoại: A1 cuộn ngang, A3 lên trước B, A4 mặc định kiểu Hạn.

## 3. Chức năng chi tiết

Cột "Số liệu": **Có** = hàm đang có trả đủ · **Thêm** = cần hàm hoặc trường mới.

### Nhóm A — Toàn hành trình ERP

| Mã | Chức năng | Hiện gì, làm được gì | Số liệu | Đợt |
|---|---|---|---|---|
| A1 | **Dải hành trình** | Bảy chặng nối nhau, mỗi chặng: số dự án + số trễ (đỏ). Bấm một chặng = lọc danh sách bên dưới. Chặng: *Chờ bàn giao* (deal đã chốt, chưa có thẻ Sản xuất) → *Chờ xưởng nhận* (có thẻ SX, chưa tiếp nhận) → *Đang sản xuất* → *Chờ giao* (SX xong, chưa lấy hàng) → *Giao, lắp* → *Chờ thu tiền* (lắp xong, còn phải thu) → *Xong tháng này* | **Thêm**: `ds_du_an` hiện có 4 chặng (crm / san_xuat / ldvc / xong) và chỉ gồm deal đã bàn giao | T1 |
| A2 | **Thẻ sức khoẻ** | Đang chạy · Đúng tiến độ · Nguy cơ (≤ 3 ngày) · Trễ · Chưa có hạn. Bấm để lọc | **Có** (284) | xong |
| A3 | **Cần xử lý hôm nay** | Hàng đợi xếp theo mức gấp. Mỗi dòng: việc gì · dự án · phần nào · ai giữ · trễ / chờ mấy ngày · nút **Mở** và **Nhắc**. Các loại dòng ở mục 3.1 | **Thêm**: hàm `du_an_can_xu_ly` | T1 |
| A4 | **Danh sách dự án** | Đã có ba kiểu: Danh sách, Kanban theo chặng, Hạn. Thêm cột: xưởng, đội lắp, vật tư (đủ / thiếu), còn phải thu (theo quyền). Sắp xếp theo cột. Kanban dùng 7 chặng của A1 | **Có** + thêm trường | T1 |
| A5 | **Lịch tổng** | Kiểu xem tuần / tháng: mỗi ngày số dự án *hoàn thiện SX*, *lấy hàng*, *lắp*; bấm ngày ra danh sách. Ngày quá tải tô cam | **Có** một phần (`lich_ke_hoach` theo từng xưởng) · **Thêm** bản gộp theo công ty | T2 |
| A6 | **Theo người** | Mỗi người phụ trách (sale / PM, quản đốc, đội trưởng lắp): đang giữ bao nhiêu dự án, bao nhiêu trễ, việc quá hạn. Bấm tên = lọc | **Có** (tính từ `ds_du_an`) | T4 |
| A7 | **Xu hướng** | Bốn tuần gần nhất: dự án mở mới, dự án xong, tỷ lệ lắp đúng ngày đã hẹn | **Thêm** (đúng nghĩa "giữ hạn gốc" cần đợt P3 của docs/22; trước đó so ngày lắp hẹn với ngày lắp xong) | T4 |

#### 3.1 Các loại dòng trong "Cần xử lý hôm nay" (A3)

| Loại | Điều kiện | Ngưỡng mặc định | Nguồn |
|---|---|---|---|
| Chốt chưa bàn giao | Deal ở cột thắng / có cờ Bàn giao mà chưa có thẻ Sản xuất | quá 2 ngày | `da_chot_de_ban_giao`, `the_sx_cua_deal` |
| Xưởng chưa nhận | Thẻ SX chưa tiếp nhận | quá 1 ngày làm việc | `tiep_nhan_luc` |
| Dự án trễ / nguy cơ | Theo luật L4, L5 của docs/22 | trễ; còn ≤ 3 ngày | `ds_du_an.du_bao` |
| Chưa đủ 7 ngày | Ngày lắp sớm hơn quy định 7 ngày sau khi đổi lịch | — | 280 |
| Sản xuất xong chưa có đội lắp | Thẻ SX ở cột bàn giao lắp mà chưa có thẻ Lắp đặt | quá 1 ngày | `the_ldvc_cua` |
| Cổng giao hàng đang chặn | Thẻ lắp đặt bị cổng chặn | ngày lấy hàng ≤ 2 ngày tới | `trang_thai_cong` |
| Vật tư chưa về | Yêu cầu vật tư chưa nhận đủ, ngày hoàn thiện SX gần | ≤ 3 ngày tới | `yeu_cau_vat_tu`, `don_mua` |
| Phát sinh quá hạn | Việc phát sinh chưa xong đã quá hạn | — | `ds_phat_sinh` |
| Đợt thanh toán quá hạn | Đợt đến hạn chưa thu đủ (chỉ người xem được tiền) | — | 086 |
| Lắp xong chưa thu đủ | Thẻ lắp đặt đã xong, còn phải thu | quá 3 ngày | 086 + chuỗi thẻ |
| Chờ duyệt | Yêu cầu duyệt quy trình của các thẻ trong dự án | — | `luong_cho_duyet` |

Ngưỡng nằm trong bảng cấu hình theo công ty, không ghi cứng (TT5 luật 3). Mỗi dòng chỉ hiện khi người xem **có quyền xem thẻ gây ra dòng đó**; thẻ công ty khác chỉ hiện tóm tắt ("Xưởng chưa nhận 2 ngày"), không lộ việc, tệp, tiền.

### Nhóm B — Từng phần ERP (mỗi phần một khối, bấm tiêu đề sang phần đó)

| Mã | Phần | Số chính (bấm để lọc) | Chi tiết khi mở khối | Số liệu | Đợt |
|---|---|---|---|---|---|
| B1 | **Sản xuất** | Chờ nhận · Đang làm · Trễ · Xong tuần này | Theo từng xưởng (deal một công ty có thể đặt nhiều xưởng). Số thẻ theo cột. **Tải xưởng 14 ngày tới** so với sức làm mỗi ngày (thanh %, ngày vượt tô đỏ). Đơn phát sinh và đơn đặt xưởng khác đang mở | **Có**: `tong_quan_module`, `ke_hoach_xuong`, `suc_lam_ngay` · **Thêm** bản gộp theo deal của công ty bán | T2 |
| B2 | **Giao, lắp** | Lấy hàng hôm nay / mai · Lắp tuần này · Cổng chặn · Chờ xưởng ("Lắp đặt tạm") · Lắp xong chờ nghiệm thu | Theo từng đội lắp; lịch 7 ngày tới (giờ lắp, số ngày lắp) | **Có**: lịch lắp tuần, `ke_hoach_ldvc`, `trang_thai_cong` · **Thêm** bản gộp | T2 |
| B3 | **Vật tư – Mua hàng – Kho** | Yêu cầu chờ mua · Đơn mua trễ hẹn giao · Dự án thiếu vật tư sát ngày · Mặt hàng dưới mức tồn | Danh sách đơn mua trễ (nhà cung cấp, hẹn giao, dự án); vật tư của dự án lắp trong 7 ngày | **Có**: `ds_yeu_cau_cho_mua`, `ds_don_mua`, `ton_kho` · **Thêm** nối về dự án | T3 |
| B4 | **Tiền** (chỉ người có quyền xem tiền) | Doanh thu dự án đang chạy · Đã thu · Còn phải thu · Đợt quá hạn · Lắp xong chưa thu đủ | Danh sách đợt thanh toán đến hạn 7 ngày tới; lãi gộp chỉ hiện khi đủ nguồn chi phí | **Có** từng dự án: `tien_du_an` (286) · **Thêm** bản gộp nhiều dự án | T3 |
| B5 | **Phát sinh và sự cố** | Đang mở · Quá hạn · Có phí chưa thu | Theo loại (phát sinh khách, sự cố xưởng, sự cố lắp) | **Có**: `ds_phat_sinh` | T2 |
| B6 | **Bảo hành** | — | Chưa có phần này ở QLCV2; để chỗ "Sắp có" | — | sau |

Khối nào người xem không có quyền thì **không hiện** (không hiện khối rỗng, không hiện số 0).

### Nhóm C — Công cụ điều hành

| Mã | Chức năng | Mô tả | Đợt |
|---|---|---|---|
| C1 | **Bộ lọc chung** | Nút + hộp thoại kéo được (`docs/05`): xưởng, đội lắp, người phụ trách, khu vực, khoảng ngày lắp, "gồm đã xong". Áp cho cả A và B. Nhớ bộ lọc lần trước trên máy | T1 |
| C2 | **Nhắc** | Nút Nhắc trên từng dòng A3 và nút "Nhắc các dự án trễ" (hàng loạt). Nhắc = thông báo trong phần mềm + một bình luận nhắc tên người đang giữ chặng. Mỗi dự án tối đa một lần một ngày (L7 docs/22) | T4 |
| C3 | **Mở nhanh** | Từ mọi dòng: mở trang dự án, mở đúng thẻ, mở hộp Kế hoạch SX & VC/LĐ | T1 |
| C4 | **Gia hạn có lý do** | Hạn mới + bên gây trễ + lý do; giữ hạn gốc (đợt P3 docs/22) | P3 |
| C5 | **Xuất Excel / báo cáo tuần** | Xuất danh sách đang lọc; bản tuần: dự án mở mới, xong, trễ theo phần | T4 |
| C6 | **Tự cập nhật** | Trang nghe kênh realtime (283), gom tín hiệu 2 giây rồi tải lại; mất kênh thì tải lại mỗi 2 phút | T5 |
| C7 | **Trợ lý AI** | Nút "Tóm tắt hôm nay": đọc A3 và B, viết 5 dòng; chỉ đọc, không tự nhắc, không tự gia hạn | T5 |
| C8 | **Nhiều công ty** | Quản trị hệ sinh thái chọn "Tất cả công ty" để xem gộp (mỗi dự án ghi tên công ty) | T4 (chờ Q1) |

## 4. Số liệu: cần thêm gì

| Việc | Cách làm | Ghi chú quyền |
|---|---|---|
| `ds_du_an` gồm cả deal **đã chốt chưa bàn giao**, chặng chia 7 bậc, thêm xưởng, đội lắp, cờ vật tư | `create or replace`, giữ khoá cũ (công cụ AI `du_an` và trang chi tiết đang đọc) | Như cũ: thẻ không xem được chỉ có tóm tắt |
| `du_an_can_xu_ly(p_cong_ty)` — hàng đợi A3 | Hàm mới, chỉ đọc, trả tối đa 100 dòng đã xếp mức gấp | Từng dòng kiểm quyền xem thẻ gây ra nó; dòng tiền kiểm quyền xem tiền |
| `tong_quan_erp(p_cong_ty)` — số của các khối B1, B2, B3, B5 | Hàm mới, chỉ đọc, gom theo deal của công ty | Khối nào thiếu quyền thì trả null → giao diện ẩn |
| `tien_cac_du_an(p_cong_ty)` — khối B4 | Hàm mới, dùng lại đúng điều kiện quyền của `tien_du_an` | Đụng tiền: soát rủi ro cao + Codex |
| Bảng ngưỡng `du_an_cau_hinh` (theo công ty) | Bảng nhỏ + hàm đặt, chỉ quản trị đổi | — |

Không sửa 5 hàm chung, không đụng `pham_vi_ban_ghi`. Mỗi hàm có test chéo công ty (thiếu là CHẶN, CLAUDE.md 2.5).
Dự kiến dùng migration 287–290 (dải ≤ 299 còn 287–299).

## 5. Lộ trình

| Đợt | Nội dung | Migration | Ước lượng | Chạy song song được với |
|---|---|---|---|---|
| **T1** Khung mới | A1 dải hành trình 7 chặng · A3 hàng đợi (6 loại đầu: chốt chưa bàn giao, xưởng chưa nhận, trễ, nguy cơ, SX xong chưa có đội lắp, phát sinh quá hạn) · A4 thêm cột · C1 · C3 · bố cục mới | 287 | 2–3 ngày | T2, T3 |
| **T2** Sản xuất + Giao, lắp | B1 · B2 · B5 · A5 lịch tổng · các loại A3 còn lại của hai phần này | 288 | 2–3 ngày | T1, T3 |
| **T3** Vật tư + Tiền | B3 · B4 · loại A3 về vật tư và tiền | 289, 290 | 2–3 ngày | T1, T2 |
| **T4** Theo người, xu hướng, nhắc, xuất | A6 · A7 · C2 · C5 · C8 | 1 | 2 ngày | sau T1 |
| **T5** Realtime + AI | C6 · C7 · kho hướng dẫn | 0 | 1 ngày | sau T1–T3 |

Chia file để ba phiên không giẫm nhau: T1 giữ `pages/DuAnTongQuan.jsx` và gắn các khối; T2, T3 mỗi phiên làm hàm SQL + test + khối giao diện riêng trong `components/duAn/tongQuan/` (T2: `KhoiSanXuat`, `KhoiGiaoLap`, `KhoiPhatSinh`, `LichTong`; T3: `KhoiVatTu`, `KhoiTien`) rồi T1 gắn vào.

**Xong khi (mỗi đợt):** test SQL đạt, có ca chéo công ty; build và test backend xanh; xem trên trình duyệt bằng thẻ thử; với T3 thêm soát rủi ro cao + Codex.

## 6. Cần quyết

| # | Câu hỏi | Mặc định nếu chưa trả lời |
|---|---|---|
| Q1 | Quản lý tổng xem **gộp nhiều công ty** (cả hệ sinh thái) hay từng công ty? | Từng công ty; quản trị hệ sinh thái có thêm "Tất cả công ty" ở T4 |
| Q2 | Các **ngưỡng** ở mục 3.1 (2 ngày chờ bàn giao, 1 ngày chờ nhận, 3 ngày nguy cơ…) | Như bảng; sửa được trong cấu hình |
| Q3 | Quản lý tổng có **xem tiền** (khối B4) không? | Chỉ khi vai trò có quyền xem tiền của deal |
| Q4 | Deal **đã chốt chưa bàn giao** có tính là dự án không (chặng "Chờ bàn giao")? | Có — đúng "Dự án bao trùm phần sau CRM" |
| Q5 | "Nhắc" có ghi **bình luận công khai** trên thẻ không, hay chỉ thông báo riêng? | Cả hai, như QLCV1 |
| Q6 | Chặng **Chờ thu tiền**: tính từ lúc lắp xong hay từ lúc nghiệm thu? | Lắp xong (thẻ lắp đặt kết thúc thắng) |

## 7. Không làm trong tài liệu này
- Kéo thả đổi chặng ngay trên Kanban dự án (chặng là kết quả của các thẻ, không sửa tay).
- Sửa dữ liệu của xưởng / đội lắp từ trang tổng quan (chỉ mở thẻ).
- Biểu đồ doanh thu, KPI nhân viên (đã có ở Báo cáo và KPI).
- Gửi nhắc ra Zalo, email (chờ quyết định riêng).
