# Vòng 12: lỗi cũ của QLCV1 có tái diễn trên QLCV-2 không

Lập 11/12/2026. Người dùng pkmax-bit yêu cầu: "tạo tất cả vai trò ở các phiên bằng chrome rồi đọc các dự án qlcv 1, log làm việc với claude, tái tạo lỗi và trường hợp rồi chạy kiểm tra hệ thống qlcv2".

**Câu hỏi chính:** những lỗi người dùng thật đã gặp ở phần mềm cũ (QLCV1 / TuBep Pro) có lặp lại trên QLCV-2 không?
Mỗi tình huống dưới đây lấy từ một lỗi đã xảy ra ở QLCV1 (nguồn ghi ở cột cuối). Vai bấm lại đúng tình huống đó trên QLCV-2 và chấm kết quả.

Nguồn đã gom (chỉ đọc, ngày 11/12):
- Repo cũ `C:\Projects\Quanlycongviec`: `docs/ai-handoff/WORKLOG.md` (WL), `CURRENT.md` (CUR), `git log --grep=fix` (SHA).
- Log các phiên Claude Code của repo cũ (195 file, chỉ tin nhắn người dùng). Ghi nguồn bằng 8 ký tự đầu tên phiên hoặc tên worktree.
- Không chép tên, SĐT, địa chỉ khách thật.

Thiết lập giống vòng 10 (`../vong-10/HUONG-DAN.md`): cùng vai, tài khoản, địa chỉ, cách trao đổi qua Bình luận, luật chung. Phần dưới đây chỉ ghi chỗ **khác**.

## Phiên và vai

| Vai | Tài khoản | Địa chỉ | Mã |
|---|---|---|---|
| PM – điều phối | quản trị HST "Nội thất Mẫu" (đã đăng nhập sẵn) | `pm.localhost:5174` | P |
| Sale | Thử Sale | `sale.localhost:5174` | S |
| Quản đốc xưởng | Thử Sản Xuất | `xuong.localhost:5174` | X |
| Điều phối / đội lắp | Thử Lắp Đặt | `lapdat.localhost:5174` | L |
| Kế toán (công nợ + kho, mua hàng) | Thử Kế Toán | `ketoan.localhost:5174` | K |

Mã phiên từng vai: PM ghi ở `ghi-chu-pm.md`. Máy chủ dev (web 5174, API 4001) chạy dưới phiên PM.

## Kết cục: chấm mỗi tình huống một mức

| Mức | Nghĩa |
|---|---|
| **Đã khỏi** | QLCV-2 làm đúng như "hành vi đúng" |
| **Khỏi một phần** | Đúng ý chính, còn sót (ghi sót gì) |
| **Còn lỗi** | Lặp lại lỗi cũ, hoặc lỗi khác cùng chỗ |
| **Không thử được** | Giao diện không có chức năng đó, hoặc thiếu điều kiện (ghi lý do) |

Mỗi tình huống thêm mức nặng nếu còn lỗi: **chặn việc / gây phiền / nhỏ**.

## Dữ liệu

- **Dự án chung** để các vai sau có thẻ làm: Sale dựng ngay đầu vòng (bước S0), xong ghi mã thẻ vào bình luận deal, @ mọi vai, đánh thức PM.
  Deal `[THỬ-V12] Bếp + tủ áo — anh Thử Mười Hai`, khách giả, SĐT `0900000120`, công ty Nhôm Kính Phúc Đạt, báo giá ~100 tr, 2 đợt (cọc 50% · sau nghiệm thu 50%).
  Đi tới: chốt → hoá đơn → bàn giao Sản xuất. Xưởng đi tiếp tới bàn giao Lắp đặt.
- Tình huống riêng của từng vai: thẻ riêng tên `[THỬ-V12-<mã vai>] …`, SĐT `0900000121`–`0900000129`.
- Được **xem** (không sửa) thẻ `[THỬ-V10]` / `[THỬ-V11-*]` cũ khi cần thẻ đã ở chặng sau. Không đụng thẻ thật.
- Cổng chốt đòi ảnh (Chrome không chọn được tệp): nhắn PM. PM tạm bỏ "Bắt buộc" như vòng 11 rồi bật lại cuối vòng.

## Lưu ý về mã đang chạy

Thư mục làm việc có thay đổi **chưa commit** (migration 565–568, 572; `HopDoiCongTyCrm.jsx`; sửa ở `ChiTietBanGhi`, `KhoiSanXuat`, `DoiXuongSx`, `dotCoc`). Web dev chạy bản này. Không biết CSDL dev đã áp 565–572 chưa.
Gặp lỗi kiểu "không tìm thấy hàm …" hay nút mới báo lỗi máy chủ: ghi lại, đánh dấu "có thể do bản chưa áp", không tính vào kết quả.

## Tình huống

Cột "Nguồn QLCV1" ghi chỗ lỗi đã xảy ra ở phần mềm cũ.

### Sale (S)
| # | Tình huống (bấm lại lỗi cũ) | Hành vi đúng | Nguồn QLCV1 |
|---|---|---|---|
| S0 | Dựng dự án chung (mục Dữ liệu) | — | — |
| S1 | Tạo lead ở **khu vực / pipeline khác mặc định** | Thẻ nằm cột đầu của đúng pipeline đó, thấy ngay trên Kanban | `ba952d1f` 14/07 |
| S2 | Tìm: (a) theo SĐT chỉ lưu ở khách; (b) bấm kết quả rồi đổi bộ lọc công ty / người; (c) gõ tìm + chọn khoảng ngày | (a) ra deal; (b) thẻ hiện, kết quả cũ bị bỏ, không cần F5; (c) lọc theo **cả hai** | `1a2854a4`, `ae7a8e25`, WL:4523, phiên 5fa0daaa |
| S3 | Hộp chuyển Lead → Deal | Điền sẵn tên, SĐT, địa chỉ từ lead; không chặn oan vì việc của Lead chưa xong | worktree lead-deal-conversion-form, `0b86673f9` |
| S4 | Kéo deal **lùi** một cột; kéo deal sang **Thua / Huỷ** có lý do; rồi kéo về lại cột đang làm | Lùi có hỏi xác nhận và cột đổi thật; Thua / Huỷ tắt hạn, hết nhắc, ra khỏi danh sách quá hạn; kéo về: hết khối "Lý do thua", Lịch sử ghi người kéo, lý do cũ vẫn xem được | PR #500, `52f5d740c`, WL:4534, phiên 8e8f5514, b4f0e48e |
| S5 | Để một việc **chặn cột** chưa xong, kéo sang cột sau | Bị chặn, câu báo nói rõ việc nào | `4123cf8ed` |
| S6 | Sửa hạn thẻ; tick "đã tương tác" trên thẻ có hạn | Báo lưu thành công (không báo lỗi giả), Lịch sử không ghi trùng; thẻ vẫn ở danh sách hạn | WL:4136, WL:3687 |
| S7 | Báo giá có **hàng tặng 0 đ**, có VAT, có dòng tính theo **diện tích**; lưu, đóng, mở lại; lập đơn / hoá đơn từ báo giá | Số tiền từng dòng và tổng không đổi sau khi mở lại; VAT cộng một lần; đơn / hoá đơn cùng tổng | `619c3a748`, `61de00978` |
| S8 | Gộp hai lead cùng khách, cả hai có bình luận và việc | Gộp được, còn một thẻ, giữ đủ việc, bình luận, lịch sử | `bd9678ab9`, phiên 7aa0a7ed |
| S9 | Xoá một việc ở tab Công việc của deal; tạo nhiệm vụ thường rồi mở tab / trang Phát sinh | Xoá được, câu báo rõ nếu không có quyền; nhiệm vụ thường **không** lọt vào Phát sinh | phiên d49c17f5, `27d502c67`, phiên 88c5edcd |
| S10 | Deal dự án chung đã bàn giao SX: **đổi tên deal** | Tên thẻ SX không bị đổi theo ngoài ý muốn (hoặc đổi theo có chủ đích, ghi lại); tìm tên nào cũng ra | phiên 5fa0daaa 10/10 |
| S11 | **Dời ngày lắp** từ deal | Có nút; có dòng ở Bình luận (không chỉ Lịch sử); xưởng, đội lắp nhận chuông; hạn thẻ SX, Lắp đặt, sự kiện lịch dời theo | WL:869, worktree new-architecture-review |
| S12 | Tạo **sự kiện** (lịch hẹn khách) | Hiện ngay trên lịch, không phải tạo lại | phiên 412576a5, `52d283e5` |
| S13 | Sau khi bàn giao SX: tìm đơn ở các trang **ngoài CRM** (Dự án, Sản xuất, ô tìm trên cùng) | Tìm thấy, hoặc nói rõ vì sao không thấy | phiên fc5711e9 |
| S14 | Bàn giao SX **lần hai** cùng xưởng, cùng phân loại cho cùng deal | Có cho phép không, có cảnh báo trùng không (ghi lại; QLCV1 đã quyết bỏ chặn trùng) | phiên a676330a, `ebc280b8` |

### Xưởng (X)
| # | Tình huống | Hành vi đúng | Nguồn QLCV1 |
|---|---|---|---|
| X1 | Kéo thẻ SX qua các cột giữa (Hoàn thiện → Kiểm tra chất lượng) | Không tự đẩy sang Lắp đặt; chỉ bước bàn giao mới đẩy | phiên 5fa0daaa 14/10 |
| X2 | Bấm ô tròn một việc **một lần**; đánh xong tiến độ / giai đoạn | Việc sang xong, hết đỏ, không giật về; việc tương ứng tự đóng | CUR:1525, `89071292`, phiên 534f221c |
| X3 | Kéo thẻ vào cột **tắt hạn** / Huỷ / đã giao | Hết quá hạn ở thẻ và việc; việc các cột trước tự xong hoặc không còn nhắc; không bị đếm "đang SX" | WL:1025, WL:1446, worktree hcb-overdue-tasks-check (lặp ≥ 5 phiên) |
| X4 | Kéo thẻ vào cột **bắt buộc hạn** mà không nhập hạn | Không lỗi máy chủ; hạn tự tính hoặc hỏi rõ | `bfcfdfa52` |
| X5 | Sale dời ngày lắp (S11), xưởng mở thẻ SX | Hạn thẻ và hạn từng việc dời theo ngày lắp; xưởng nhận chuông | WL:2830, CUR:1791, phiên 1b3315a1 |
| X6 | Sau khi **bàn giao Lắp đặt** | Thẻ vẫn lọc được ở xưởng; xưởng vẫn xem được thẻ Lắp đặt; kéo được sang cột cuối | WL:2298, `ccc970e1`, phiên 5fa0daaa |
| X7 | Xưởng xem deal / thẻ SX / bình luận / tài liệu | Không thấy giá bán, tiền cọc, file báo giá của bên bán (chỉ thấy phần gia công nếu có) | WL:723 (T-240), worktree supabase-trang-chuan-bi-project |
| X8 | Bấm tin chuông về việc SX | Mở thẳng thẻ SX, không bị đưa vào CRM, không 403, tên đúng thẻ của xưởng | `5e84805a6`, phiên fc5711e9, af449cdb |
| X9 | Kéo thẻ sang cột khác, tải lại trang | Thẻ giữ chỗ mới; Lịch sử ghi lần kéo | phiên 3cc3fa8f |
| X10 | Xoá một việc có việc con / có phát sinh gắn | Hỏi trước, hoặc xoá theo; không để việc con mồ côi | phiên 77893e0c |
| X11 | Bình luận trên thẻ SX, @Thử Sale | Sale nhận chuông và **thấy được bình luận** (trên deal hoặc mở được thẻ SX) | WL:4555, `80500a4a` |
| X12 | Tạo phát sinh / việc thiếu hàng bằng `/task` trong bình luận | Bắt buộc có hạn, có người phụ trách | phiên 88c5edcd, eb5796f3 |

### Điều phối / đội lắp (L)
| # | Tình huống | Hành vi đúng | Nguồn QLCV1 |
|---|---|---|---|
| L1 | Xưởng bàn giao Lắp đặt (X6): đội lắp tìm thẻ | Đội lắp thấy thẻ ở Kanban / Danh sách, chuông có tin; xưởng vẫn xem được | phiên 5fa0daaa ("chuyển cho vc-ld thì không thấy đơn") |
| L2 | Điều phối **sửa lịch lắp** (ngày + giờ) | Có nút; lưu được, không lỗi ngầm; giờ không lệch (08:00 vẫn 08:00); deal và thẻ SX thấy ngày mới | WL:4776, CUR:1297, worktree permissions-data-architecture |
| L3 | SX đã giao, Lắp đặt **chưa tiếp nhận** | Không báo trễ lắp oan; sang cột Lắp đặt thì hết hạn lắp | WL:3323, WL:3243 |
| L4 | Ô đếm ở Lắp đặt (Tổng quan / Bảng điều phối / Lịch tuần) | Thẻ chờ tiếp nhận không bị đếm vào "đang vận chuyển / đang lắp" | WL:4444 |
| L5 | Tạo phát sinh khối Lắp đặt trên deal | Chọn được người của công ty lắp (kể cả khác công ty deal) | WL:12 28/11, phiên 67044af1 |
| L6 | Tạo sự kiện / lịch lắp mới | Hiện ngay trên Lịch lắp tuần | WL:54 |
| L7 | Bình luận và tài liệu trên thẻ Lắp đặt | Thấy đủ bình luận, tài liệu cần cho lắp (bản vẽ); không thấy giá bán | phiên 8da35c99, 5fa0daaa |

### Kế toán (K)
| # | Tình huống | Hành vi đúng | Nguồn QLCV1 |
|---|---|---|---|
| K1 | Ghi thu: bấm **Lưu hai lần thật nhanh**; rồi cố ý ghi hai khoản cùng số tiền (khách trả hai lần) | Bấm đúp ra một khoản; hai lần thu thật ra hai khoản | `4949f8285`, quyết định N-23 |
| K2 | Ghi thu **0 đ**, số âm, chữ; ghi **vượt** số còn phải thu | Chặn số sai; vượt thì cảnh báo, có ghi vết | `3655f6db`, `aecf7fb1`, `42ced0386` |
| K3 | Sửa dòng hàng của đơn / hoá đơn; sửa hoá đơn đã có khoản thu | Tổng tự tính lại từ dòng; hoá đơn đã thu / đã phát hành bị khoá hoặc hỏi lý do | `c7bd1064`, `2a14e0cc5` |
| K4 | So "Đã thu" ở deal, Công nợ, trang Kế toán, Lãi gộp | Cùng một số, bằng tổng các khoản thu | `3655f6db` |
| K5 | Deal thu đủ / sang cột chốt công nợ | Tắt quá hạn ở thẻ, việc | phiên 23eed084, 842dacbf |
| K6 | Đổi người phụ trách cột / việc Công nợ, Thu tiền | Việc đang làm đổi sang người mới, việc đã xong giữ nguyên | phiên 8da35c99 |
| K7 | Mua hàng: chọn nhà cung cấp khi lập đơn mua | Chỉ thấy NCC của công ty mình, không lẫn công ty khác | `5c2e26373` |

Kế toán không có nút ghi thu (vòng 9–11): K1, K2 nhờ Sale bấm, Kế toán kiểm số ở trang mình. Ghi rõ ai bấm.

### PM (P)
| # | Tình huống | Hành vi đúng | Nguồn QLCV1 |
|---|---|---|---|
| P0 | Cấp quyền tạm Thử Kế Toán như vòng 10–11 | **Thu hồi cuối vòng** | — |
| P1 | Khi Sale tạo lead / hoá đơn ở dự án chung | Quản trị nhận chuông; ô "Giá trị đang theo" khác 0 và khớp | `bfcfdfa52` |
| P2 | So ô đếm **Quá hạn** ở CRM / Tổng quan với danh sách lọc Quá hạn; lọc theo khu vực con | Số đếm khớp danh sách; lọc khu vực con chỉ ra người / thẻ khu vực đó | phiên 5f18f24c ("241 quá hạn chỉ thấy 23") |
| P3 | Trang Phát sinh / quản lý phát sinh | Không lẫn việc thường; phát sinh giao cho người công ty khác vẫn thấy; bộ lọc công ty đủ | CUR:296–340, `aa58a3e9`, phiên 67044af1 |
| P4 | Tạo lead cùng SĐT với khách đã có ở **công ty khác** trong HST | Có cảnh báo trùng; không lộ thông tin khách của công ty kia cho người không có quyền | WL:3997, worktree new-architecture-review |
| P5 | Theo dõi chuông của các vai báo về: tin có tới, bấm có mở đúng chỗ | Tin tới, mở đúng | phiên fc5711e9 |
| P6 | Gom kết quả | `bao-cao-tong-hop.md` | — |

## Không thử vòng này (ghi để biết)

- Lỗi chỉ hiện khi dữ liệu lớn (> 200 deal, > 1.000 sự kiện / thông báo, số chuông > 50): dev không đủ dữ liệu, dựng tay quá lâu.
- Kênh Facebook / Zalo OA thật (tên lead FB, lọc theo OA, lead gọi đến sống lại): đụng kênh thật, cấm.
- Nhập báo giá từ Excel, gắn ảnh: Chrome không chọn được tệp.
- Phát hành hoá đơn MISA, trang cũ sau deploy, việc trùng do đồng bộ: không có trên dev / không bấm được.
- Khoá tài khoản sale để thử chia lead: đổi trạng thái tài khoản, không làm.

## Biên bản

Như vòng 10: `sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`, PM ghi `ghi-chu-pm.md` và `bao-cao-tong-hop.md`.
Mỗi tình huống một mục: diễn biến (bấm ở đâu) · **mức kết cục** · so với QLCV1 (lỗi cũ còn / khỏi) · chỗ còn lỗi, mức nặng · đề xuất (đổi hiển thị thì kèm phương án giữ như cũ).

Chạy một lượt. Lượt 1 sinh lỗi mới đáng thử thì PM giao thêm một lượt, tối đa 2 lượt.
Xong phần mình: đánh thức PM một câu (số tình huống, số "Còn lỗi", số chặn việc).
