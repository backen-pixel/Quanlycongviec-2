# Đặc tả các phần: mục lục và cách làm

Lập 18/12/2026. Thư mục này giữ đặc tả từng phần của QLCV-2. Khuôn: `_mau.md`. Luật gốc: `CLAUDE.md` 2.1, `docs/13-bay-tu-tuong-cot-loi.md` TT5.
Đặc tả là nguồn sự thật của **cách phần mềm phải chạy**. Mã lệch đặc tả thì một trong hai phải sửa, trong cùng PR.

## 1. Thứ tự làm

1. **Đặc tả** (`docs/modules/<miền>.md` theo `_mau.md`): làm gì, luật nào, ai được gì, xong khi nào.
2. **Duyệt**: người có quyền nói trực tiếp cho đúng đặc tả đó (`CLAUDE.md` 2.7). Ghi nguyên văn vào dòng "Trạng thái" và bảng lịch sử phiên bản.
   Câu nào anh Hùng chốt, câu nào pkmax-bit chốt, câu nào đang chặn việc: `cho-chot.md`.
3. **Chia đợt** (mục 8 của đặc tả): mỗi đợt một PR; ghi route, hàm nào đổi chữ ký trước khi tách phiên song song.
4. **Viết mã và test** theo mã tiêu chí ở mục 7 của đặc tả.
5. **PR**: ghi đặc tả, mục và đợt đang làm. Đổi cách chạy thì sửa đặc tả trong cùng PR, tăng phiên bản.

## 2. Việc cỡ nào thì cần đặc tả

[pkmax-bit 18/12, "Làm Giai đoạn 0"; giai đoạn phát triển. Cỡ 3 là luật sẵn có ở `CLAUDE.md` 2.1.]

| Cỡ | Việc | Cần gì |
|---|---|---|
| 1 | Sửa lỗi, tối ưu, dọn mã: **không đổi** thứ người dùng thấy hay làm được | Không cần đặc tả. Thân PR ghi "không đổi cách chạy" và test chứng minh kết quả như cũ |
| 2 | Đổi cách chạy ở phần **đã có** đặc tả | Sửa đặc tả trong cùng PR, tăng phiên bản. Đổi luật đã duyệt thì phải duyệt lại trước |
| 3 | Phần mới; hoặc đổi cách chạy đụng **tiền, quyền, dữ liệu khách** | Đặc tả được duyệt **trước** migration đầu tiên |

Đổi cách chạy ở phần **chưa có** đặc tả (CRM, Dự án, Nhân viên, Lương…): viết đặc tả cho đúng chỗ đang đụng trong cùng PR, không viết lại cả phần.
Không chắc cỡ nào thì lấy cỡ lớn hơn.

**Kéo mã về đúng luật đã duyệt** (`docs/13`, ADR đã duyệt, Móng `docs/14`; các dòng NG của `docs/37`) [pkmax-bit 18/12, "Áp luật này"]:
luật đã duyệt chính là đặc tả. PR trích luật (file, mục) và dòng `docs/37`, kèm test đỏ trước xanh sau; không cần file đặc tả mới.
Luật không nói cách sửa nào và phải chọn giữa nhiều cách (vd. hạn gốc chụp lúc nào) thì đó là luật mới: thành cỡ 3.
Sửa làm lệch chữ của một đặc tả đã có thì vẫn phải sửa đặc tả đó trong cùng PR (cỡ 2).

## 3. Mục lục

Cột "Mã đã có" chép theo lời đầu file, **chưa đối chiếu lại với `database/`** (18/12). Sửa trạng thái ở file nào thì sửa dòng tương ứng ở đây.

| File | Phần | Lập | Trạng thái | Mã đã có | Chia đợt | Cần chốt |
|---|---|---|---|---|---|---|
| `cham-cong.md` | Chấm công | 02/12 | [đề xuất] | Chưa | mục 8.3 | mục 8.2 |
| `chi-phi-ben-chiu.md` | Chi phí, bên chịu, người phân xử | 04/12 | [đề xuất] | Chưa | mục 9 | mục 10 |
| `giao-nhan-lap-bao-hanh.md` | Giao nhận, nhiều lần lắp, bảo hành | 04/12 | [đề xuất] | Chưa | mục 8 | mục 9, 10 |
| `hop-dong-bao-gia.md` | Hợp đồng, báo giá, giá | 04/12 | [đề xuất] | Chưa; viết tiếp từ 488–490 | mục 8 | mục 9 |
| `lap-dat-van-chuyen.md` | Lắp đặt – Vận chuyển | 01/12 | [đề xuất] | Đợt 0 không chờ duyệt (vá theo luật đã có) | mục 8 | mục 9 |
| `phat-sinh-lien-vai.md` | Phát sinh liên vai | 05/12 | [đề xuất]; Đợt 1 và phần Đợt 2 không tiền làm trước duyệt [pkmax-bit 05/12] | 538 (đã áp dev) | mục 9 | mục 10 |
| `quy-cach-san-pham.md` | Quy cách sản phẩm | 09/12 | **[pkmax-bit 09/12] duyệt Đợt 1**, v1.2 | 563, 564; 642 chờ soát | mục 8 | mục 9 |
| `quyen-giua-cong-ty.md` | Quyền giữa công ty, người dự phòng | 04/12 | [đề xuất] | Chưa | mục 8 | mục 9 |
| `tai-chinh-ke-toan.md` | Tài chính – Kế toán | 02/12 | [đề xuất] | 560 (Đợt 0), 561 (Lô 1, làm trước duyệt; `docs/35`) | mục 8.3 | mục 8.2, 10 |
| `tai-chinh-ke-toan-v2.md` | Tài chính – Kế toán, Đợt 2–3 nhóm tiền | 04/12 | [đề xuất] | Chưa | mục 7 | mục 10 |
| `thu-mua-kho.md` | Thu mua – Kho | 02/12 | [đề xuất] | Đợt 0 không chờ duyệt | mục 9 | mục 10 |
| `du-an-truc-chinh.md` ¹ | Trục chính dự án | 17/12 | [đề xuất] | 598–611 làm trước đặc tả (`docs/36`) | — | — |
| `goc-du-an.md` ¹ | Gốc dự án (TT3) | 17/12 | [đề xuất] | Chỗ cắm 593 | — | — |
| `ai-de-xuat.md` ¹ | Hàng đợi đề xuất của AI (TT7) | 17/12 | [đề xuất] | Chưa | — | — |
| `ai-phan-hoi.md` | Phản hồi về trợ lý AI (khen / chê, không thấy nút) | 18/12 | [pkmax-bit 18/12] phạm vi; chi tiết chưa duyệt riêng, v0.1 | 644 chờ soát; đã áp dev 18/12 | mục 8 | mục 9 |
| `don-qua-crm-xuong.md` | Đơn của công ty khác vào CRM của xưởng trước rồi mới sinh thẻ Sản xuất | 18/12 | [pkmax-bit 18/12] phạm vi ("Sửa mã luôn", nút "Lệnh sản xuất", "Bỏ công tắc", "Sửa lỗ này", "Sửa hai lỗi", "Sửa chỗ này"); chi tiết [đề xuất], v0.6 | 645–648 chờ soát; 648 chưa áp dev; đã áp dev 18/12 | mục 8 | mục 9 |
| `bo-mau-luoi-truc.md` | Bộ mẫu theo ô luồng × chặng của trục chính | 19/12 | **[pkmax-bit 19/12] "Duyệt đề xuất"**, v0.3 | 649 đợt 1 (đã áp dev), 650 việc trên ô lưới (đã áp dev); chưa soát | mục 8 | mục 9 (đã chốt) |
| `dieu-chinh-ky-luong.md` ¹ | Sửa kỳ lương đã chốt (NG-03) | 17/12 | Hai phương án trình anh; chưa phải đặc tả 6 mục | 595 (cách cũ) | — | — |

¹ Ở nhánh máy `claude/lo4-dac-ta-49b7fe` (`627ae5e`), chưa về nhánh này; cột "Chia đợt", "Cần chốt" chưa đọc.

## 4. Phần đã có mã: tài liệu nào đang làm đặc tả

Đọc 18/12 theo tên file và đầu tài liệu, chưa đối chiếu từng luật với mã. Khi PR đụng một phần, đọc tài liệu ở cột 2 trước;
phần ghi "Không có" thì viết đặc tả cho đúng chỗ đang đụng (mục 2).

| Phần | Tài liệu đang dùng | Đủ làm đặc tả? |
|---|---|---|
| Móng: quyền, chặn theo công ty, nhật ký, cửa ghi, bảng luật | `docs/14-mong.md` mục 2 (luật từng K), mục 3 ("xong khi") | Gần đủ: có luật và "xong khi"; thiếu mã tiêu chí. PR đụng quyền trích số K |
| CRM: thẻ, Kanban, 5 hàm trùng (`CLAUDE.md` 2.3) | `docs/14-ke-hoach-crm-day-du.md`, 16, 17, 20, 21 | Không: kế hoạch và đối chiếu, không có luật "nếu … thì" |
| Chứng từ, hàng hoá | `hop-dong-bao-gia.md` (đợt sau), `quy-cach-san-pham.md` | Một phần |
| Dự án: trục chính, tổng quan, hạn, thông báo | `docs/36`, 22, 23, 27–30; `du-an-truc-chinh.md`, `goc-du-an.md` ¹ | Có bản [đề xuất] ở nhánh lô 4 |
| Phát sinh | `phat-sinh-lien-vai.md`, `docs/19` | Có |
| Sản xuất | `docs/adr/0003-san-xuat.md`, `docs/25` | Không: chờ v0.3 |
| Lắp đặt, giao nhận | `lap-dat-van-chuyen.md`, `giao-nhan-lap-bao-hanh.md` | Có [đề xuất] |
| Thu mua – Kho, Kế toán | đặc tả ở mục 3; `docs/35` | Có [đề xuất] |
| Nhân sự: hồ sơ, tổ chức, nghỉ, lịch, báo cáo ngày | `docs/01`–`03` | Không |
| Lương – Thuế | `dieu-chinh-ky-luong.md` ¹ (chỉ phần sửa kỳ đã chốt) | Không: chưa thấy tài liệu thiết kế riêng |
| Marketing, kênh Meta / Zalo | `docs/08`, 11, 12 | Không |
| Trợ lý AI | `docs/07`; `ai-de-xuat.md` ¹; `ai-phan-hoi.md`; kế hoạch chia đợt `docs/38` [đề xuất] | Một phần |
| Kiến thức | `docs/nhat-ky.md` 17/12 | Không: coi là trang hướng dẫn |

**Sản xuất**: chưa duyệt v0.3 thì không xây thêm (`CLAUDE.md` 2.1).

## 5. Nhánh đang chờ PR: phải trích đặc tả nào

Theo mục 2. Nhánh và số test: `docs/37` mục 8 và `docs/nhat-ky.md` 17/12.

| Nhánh (máy) | Đụng gì | Cỡ | PR trích / phải sửa |
|---|---|---|---|
| `lo1/hop-phap` (620, 621) | `chuyen_lead_noi_bo` (1 trong 5 hàm), ẩn danh khách, công cụ AI đọc nhiều công ty | Kéo về luật | `docs/37` 1.1, 1.5, 1.6; cổng 5 hàm (`CLAUDE.md` 2.3) |
| `claude/lo2a-lead-khach-874118` (622, 623) | KPI chốt của Marketing, chép khách khi đổi công ty | Kéo về luật | `docs/37` 2.2, 2.3. Trùng số 622, 623 với nhánh này |
| `claude/lo2b-han-duyet-36c350` (626, 627) | Hạn gốc, cấm tự duyệt | 627 kéo về luật; **626 cỡ 3** | 626 chờ phiếu 6.1 và `goc-du-an.md` ¹ (`cho-chot.md` mục 3) |
| `claude/lo3a-so-xoa-48089c` (631–633) | Sổ giá trị thẻ, huỷ phát sinh có lý do, chặn xoá dây chuyền | Kéo về luật + **cỡ 2** | `docs/37` 3.4, 3.5. **Phải sửa `phat-sinh-lien-vai.md` PS4** (đang ghi "xoá phát sinh", 632 đổi thành huỷ có lý do) |
| `claude/lo3b-tran-3fa2dd` | Báo "đã cắt" ở 6 route | Kéo về luật | `docs/14` K11, `docs/37` NG-15 |
| `viec/pkmax-bit`: 610–623 (số cũ 598–611) | Trục chính dự án | Cỡ 3, làm trước đặc tả | `du-an-truc-chinh.md` ¹ phải duyệt; nợ ở `cho-chot.md` mục 6 |
| `viec/pkmax-bit`: 635 hàm quyền sang plpgsql, tối ưu 634, 636–641 (số cũ 622–629) | Không đổi kết quả | Cỡ 1 | Test bản mới = bản cũ; 635 trích `docs/14` K3 |
| `viec/pkmax-bit`: 642, `apQuyCach` | Quy cách | Cỡ 2 | `quy-cach-san-pham.md` v1.2 |

## 6. Còn dở của cách làm này

- Tiêu chí "xong khi" mới có mã ở `quy-cach-san-pham.md` (QC-X1…X11, 18/12); 10 đặc tả còn lại chưa có mã, và chưa có mã nào để nối.
  Cách tìm test của một tiêu chí: tìm chuỗi `QC-X3` trong `database/tests/`, `backend/tests/`, `frontend/src/`.
- Thân PR (`CLAUDE.md` 2.4) chưa có dòng "đặc tả nào, mục nào" [đề xuất, chưa ai quyết].
- Test gác: `backend/tests/dacTa.test.js` (18/12) đỏ khi đặc tả chưa có trong mục lục hay thiếu dòng "Trạng thái"; mục lục trỏ file không có (trừ dòng ¹);
  mã tiêu chí trùng hay trỏ file test không có; test ghi `[XX-Xn]` mà không đặc tả nào có mã đó. Chưa kiểm: đủ 6 mục, trạng thái ở mục lục khớp file, bảng mục 5.
- Mục 4, 5 là bản đồ, chưa viết đặc tả ngược nào: mỗi phần "Không" sẽ có đặc tả khi một PR đụng tới. Bảng mục 5 phải sửa khi nhánh gộp hay nhánh mới mở.
