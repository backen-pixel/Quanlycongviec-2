# Quy tắc giao diện QLCV2

Áp dụng cho **mọi trang mới và khi sửa trang cũ**. Mục tiêu: người dùng chuyển từ Nhân sự sang CRM, Lương, Chat… vẫn thấy cùng một sản phẩm.

Gốc phong cách: Stitch "Executive Precision" (`design/stitch-erp/DESIGN.md`) **đã làm mềm** — bo tròn hơn, có màu nhấn xanh → chàm, bóng có màu, thanh bên navy đậm. Khi DESIGN.md và file này khác nhau, **file này thắng** (nó mô tả đúng mã đang chạy).

---

## 0. Năm nguyên tắc

1. **Dùng đồ có sẵn trước.** Có component / class dùng chung (mục 5) thì dùng, không tự viết lại bằng Tailwind rời.
2. **Không viết mã màu (`#xxxxxx`) trong JSX.** Màu đi qua token (mục 1) hoặc component (`Nhan`, `BaoLoi`, `ThongBao`).
3. **Số liệu thật, chữ thật.** Không số bịa, không lời khen bịa, không "SLA 99,9%". Chưa có dữ liệu → nói thẳng "Chưa có".
4. **Tiếng Việt có dấu, câu ngắn, nói điều sẽ xảy ra.** Nút: động từ + đối tượng ("Lưu hồ sơ", "Gửi đơn"), không "OK", "Submit".
5. **Điện thoại là màn chính thứ hai**, không phải phụ: mọi màn phải dùng được ở 375px.

---

## 1. Màu

Token khai báo ở `frontend/src/index.css` (`@theme`). Dùng qua class Tailwind: `bg-navy-900`, `text-accent-600`…

| Vai trò | Token | Dùng cho |
|---|---|---|
| Nền chữ / nút chính | `navy-900` `#0f172a`, `navy-800`, `navy-950` | Chữ chính, nút chính, thanh bên |
| Nhấn | `accent-600` `#2563eb`, `accent-700`, `accent-50/100` | Liên kết, mục đang chọn, số nổi bật, thanh biểu đồ |
| Nhấn phụ (gradient) | `cham-500` `#6366f1`, `cham-600` | Chỉ đi cặp với accent trong gradient `from-accent-600 to-cham-500` |
| Chữ phụ | `slate-500` (phụ), `slate-400` (rất phụ, chỉ cho chữ ≥ 13px đậm hoặc biểu tượng) | Mô tả, nhãn, thời gian |
| Viền / nền nhạt | `slate-200` viền, `slate-100` vạch chia, `slate-50` nền ô | |

**Màu trạng thái** — chỉ dùng cho trạng thái, không dùng để trang trí, và **luôn kèm chữ hoặc biểu tượng** (không để màu tự nói):

| Ý nghĩa | Dùng | Ví dụ |
|---|---|---|
| Tốt / xong / đang làm | `Nhan mau="xanh"` | Chính thức, Đã duyệt |
| Cần chú ý | `Nhan mau="vang"` | Thử việc, Chờ duyệt, Chưa đổi mật khẩu |
| Lỗi / nguy hiểm / đã nghỉ | `Nhan mau="do"`, `BaoLoi`, `nut-huy` | Bị khoá, Từ chối |
| Thông tin / đang chọn | `Nhan mau="lam"` | Phạm vi quyền |
| Trung tính / tắt | `Nhan mau="xam"` | Ngừng dùng, Sắp có |

Gradient lớn (`from-navy-900 via-[#1e3a8a] to-cham-600`) **chỉ** cho: hero App Hub, dải đầu hồ sơ, nút tròn nổi (chat, "Thêm"). Không thêm chỗ mới nếu không có lý do.

## 2. Chữ

Font **Inter** (đã nạp), số dùng class `so` (chữ số đều cột).

Thang cỡ chữ — **chỉ dùng các mức này** cho chỗ mới:

| Mức | Class | Dùng cho |
|---|---|---|
| Tiêu đề trang | `DauTrang` (30px) | H1, một lần mỗi trang |
| Tiêu đề thẻ | `text-lg font-semibold` (18px) hoặc `TieuDeThe` | H2 của khối |
| Tiêu đề nhỏ | `font-semibold` (14px) | H3, tên dòng |
| Thân | 14px (mặc định `body`) | Đoạn văn, ô nhập |
| Phụ | `text-[13px]` | Mô tả, ô bảng, thông báo |
| Nhỏ | `text-xs` (12px) | Thời gian, ghi chú dưới số |
| Nhãn | `nhan-nho` (11px IN HOA) / `text-[11px]` | Nhãn trường, đầu cột bảng, chip |

Không dùng thêm 10.5 / 11.5 / 12.5 / 13.5px ở chỗ mới (mã cũ còn — xem mục 16). Dưới 11px chỉ cho nhãn thanh đáy điện thoại.

Tiêu đề tự cân dòng (`text-wrap: balance` đã bật cho h1–h3).

## 3. Bo góc, bóng, khoảng cách

| Thứ | Bo góc |
|---|---|
| Thẻ lớn (`.the`) | 16px (có sẵn trong class) |
| Hộp thoại, bảng menu đáy | `rounded-2xl` / `rounded-t-3xl` |
| Khối nhỏ bên trong thẻ, ô số | `rounded-lg` |
| Nút, ô nhập, chip vuông | `rounded` (= 10px) — có sẵn trong `nut`, `o-nhap` |
| Huy hiệu tròn, avatar, nút tròn | `rounded-full` |

Bóng: dùng `.the` (bóng nhẹ có màu) và `.the-noi` (nổi lên khi rê chuột cho thẻ bấm được). Không tự đặt `shadow-*` mới trừ nút tròn nổi và hộp nổi.

Khoảng cách: lề trang `p-4 md:p-8`; giữa các khối `space-y-6` / `gap-6`; trong thẻ `p-5` hoặc `p-6`; giữa ô trong lưới số `gap-3 sm:gap-4`.

## 4. Bố cục trang

```
DauTrang (đường dẫn ≤ 3 cấp · H1 · mô tả 1 dòng · nút bên phải)
[thông báo trạng thái]
[hàng ô số liệu TheSo — tuỳ trang]
[ô tìm kiếm + HopLoc]                       ← nếu có danh sách
nội dung chính  |  cột phải 360–380px (xl trở lên)
```

- Đường dẫn: tối đa 3 cấp, mục cuối là tên ngắn (ví dụ `Nhân sự › Danh sách nhân viên › NV00015`).
- Mỗi trang một H1. Nút trên `DauTrang` tối đa 3; quá thì gom vào menu "Thao tác".
- Lưới số liệu: `grid-cols-2 xl:grid-cols-4`.
- Cột phải chỉ cho thông tin phụ (chỉ số, dòng thời gian, nhật ký). Tiêu đề cột phải ngắn để không gãy dòng.
- Ngăn chi tiết thẻ (`ChiTietBanGhi`) là ngoại lệ: cột thông tin 320px bên TRÁI ở dạng chữ, bấm Sửa mới thành ô nhập; vùng làm việc theo tab bên phải; dưới lg cột thông tin là tab "Thông tin".

## 5. Thành phần dùng chung — dùng, đừng viết lại

| Cần | Dùng | File |
|---|---|---|
| Tiêu đề trang | `DauTrang` | `components/HuyHieu.jsx` |
| Ô số liệu (KPI) | `TheSo` (có số đếm lên) | `components/HuyHieu.jsx` |
| Nhãn trạng thái | `Nhan`, `HuyHieuTrangThai`, `HuyHieuVaiTro` | `components/HuyHieu.jsx` |
| Avatar chữ cái | `ChuCai` (`ti` / `nho` / `vua` / `lon`) | `components/HuyHieu.jsx` |
| Hộp thoại | `HopThoai` | `components/HuyHieu.jsx` |
| Lỗi | `BaoLoi` | `components/HuyHieu.jsx` |
| Bộ lọc | `HopLoc` (mục 9) | `components/HopLoc.jsx` |
| Phân trang | `PhanTrang` | `components/PhanTrang.jsx` |
| Tiêu đề khối có biểu tượng | `TieuDeThe` | `components/hoSo/TheHoSo.jsx` |
| Ô thông tin nhãn + giá trị | `O` | `components/hoSo/TheHoSo.jsx` |
| Biểu đồ cột | `CotNgang`, `CotNgay` | `components/BieuDoCot.jsx` |
| Kanban | `Kanban` | `components/module/Kanban.jsx` |
| Khối có tiêu đề + ghi chú phải + chân (trang CRM), lớp đầu cột bảng `TH` | `Khoi`, `TH` | `components/module/Khoi.jsx` |
| Dòng xem nhãn: giá trị không khung, nút chữ đầu mục (Sửa / Xong gọi `roiO` trước khi gỡ ô nhập) | `DongXem`, `NUT_CHU`, `roiO` | `components/module/Khoi.jsx` |
| Chọn khoảng ngày / lịch | `ChonKhoangNgay`, `LichNghi` | `components/nghiPhep/` |

Class CSS dùng chung (`index.css`): `the`, `the-noi`, `nut` + `nut-chinh|nut-nhan|nut-phu|nut-huy`, `o-nhap`, `nhan-truong`, `nhan-nho`, `chu-nhan`, `so`, và các class hoạt họa ở mục 10.

Cần một thành phần mới dùng ở ≥ 2 trang → đặt vào `components/`, ghi thêm vào bảng này.

## 6. Nút

| Loại | Class | Khi nào |
|---|---|---|
| Chính | `nut nut-chinh` (navy) | Hành động chính của màn / hộp thoại: Lưu, Tạo, Gửi. **Tối đa 1 nút chính mỗi vùng.** |
| Nổi bật | `nut nut-nhan` (gradient) | Hành động cần được nhìn thấy nhưng không phải "lưu": Cấp mật khẩu, Xem thông tin nhạy cảm, Tính lương. Tối đa 1 mỗi màn. |
| Phụ | `nut nut-phu` | Mọi nút còn lại: Huỷ, Xuất, Chuyển… |
| Nguy hiểm | `nut nut-huy` | Xoá, Khoá, Cho nghỉ việc — luôn qua bước xác nhận |

- Nút chỉ có biểu tượng phải có `aria-label` và `title`.
- Đang gửi: `disabled` + `Loader2 animate-spin` thay biểu tượng, giữ nguyên chữ.
- Trên điện thoại, nút phụ được ẩn chữ (`<span className="max-sm:sr-only">`), nút chính giữ chữ.
- Vùng chạm tối thiểu 40px (nút chuẩn cao 40px; nút nhỏ `!h-9` chỉ trong thanh công cụ dày).

## 7. Biểu mẫu

- Mỗi ô có nhãn thấy được: `<label><span className="nhan-truong">Tên *</span><input className="o-nhap" /></label>`. Không dùng placeholder thay nhãn.
- Trường bắt buộc có dấu `*`. Lỗi đặt **ngay dưới ô** hoặc `BaoLoi` cuối form; không chỉ báo ở đầu trang.
- Nút ở chân form/hộp thoại, căn phải: `[Huỷ] [Hành động chính]`.
- Ô số tiền / số: `so` + căn phải trong bảng.
- Dữ liệu nhạy cảm (CCCD, lương, tài khoản ngân hàng, MST): **mặc định che** (`••••••` mờ), có nút `nut-nhan` "Xem…", ghi rõ "mỗi lần xem đều ghi nhật ký".
- **Ngày luôn `dd/mm/yyyy`, giờ `HH:mm` (24h), tháng `mm/yyyy`** — ở mọi nơi: bảng, thẻ, chat, thông báo, tooltip, CSV xuất.
  - Hiển thị: `ngayVN(iso)`, `ngayCuaLuc(thời_điểm)`, `gioNgayVN` (`HH:mm dd/mm/yyyy`), `gioCuaLuc`, `thuNgayVN` trong `lib/dinhDang.js`.
    **Không** dùng `toLocaleDateString` / `toLocaleString` cho ngày (mỗi máy ra một kiểu, có máy ra năm 2 chữ số).
  - Nhập: `components/ONgay.jsx` (`<ONgay thang>` cho tháng) — **không** dùng `<input type="date|month">` trần: trình duyệt hiện theo ngôn ngữ máy (hay ra mm/dd/yyyy).
    Giá trị vào / ra vẫn ISO `yyyy-mm-dd` nên thay thế trực tiếp.
  - Ngoại lệ duy nhất: nhãn trục biểu đồ được rút còn `dd/mm`; tooltip và bảng số vẫn đủ `dd/mm/yyyy`.

## 8. Bốn trạng thái của mọi vùng dữ liệu

| Trạng thái | Làm thế nào |
|---|---|
| Đang tải | Khung chờ: `<div className="h-… animate-pulse rounded-lg bg-slate-100" />` (tự thành vệt lấp lánh). Không dùng chữ "Đang tải…" trơn. Nút đang gửi dùng `Loader2`. |
| Trống | Một câu nói **vì sao trống + làm gì tiếp** ("Chưa có đơn nào. Chọn ngày trên lịch để xin nghỉ."). Kiểu: `py-10 text-center text-[13px] text-slate-500`, kèm nút nếu có hành động. |
| Lỗi | `BaoLoi` với lời giải thích dễ hiểu (backend đã dịch lỗi sang tiếng Việt). |
| Thành công | Thông báo xanh `role="status"` ở đầu vùng, tự hết khi đổi màn. |

Không có quyền → nói rõ "Cần quyền …" thay vì ẩn trống trơn.

## 9. Bộ lọc luôn thu gọn, mở ra là hộp thoại kéo được

- Trên trang chỉ có **một nút "Bộ lọc"** (kèm số bộ lọc đang áp dụng). Không đặt hàng ô chọn / chip lọc trải trên trang.
- Bấm nút → **hộp thoại nổi, kéo được** bằng thanh tiêu đề (chuột, cảm ứng, hoặc phím mũi tên khi thanh tiêu đề đang chọn). Hộp nhớ vị trí đã kéo cho lần mở sau.
- Hộp **không che kín trang**: đổi lọc là danh sách cập nhật ngay phía sau. Đóng bằng "Xong", ✕ hoặc Esc.
- Khi hộp đóng, bộ lọc đang áp dụng hiện thành **chip cạnh nút** (bấm chip = bỏ lọc đó).
- Ô **tìm kiếm** không phải bộ lọc: để ngoài, luôn hiện.
- Không tính là bộ lọc: chọn **kỳ** (tháng lương, năm ngày lễ), **kiểu xem** (Kanban / Danh sách / Hoạt động), **tab**.

```jsx
<HopLoc khoa="nhan-vien" tieuDe="Bộ lọc" onXoa={xoaBoLoc}
  chip={[{ khoa: 'phong_ban_id', nhan: 'Phòng: Kế toán', bo: () => datLoc('phong_ban_id', '') }]}>
  {/* các ô chọn của bộ lọc */}
</HopLoc>
```

Đang dùng ở: Danh sách nhân viên, trang module (CRM / Sản xuất / Lắp đặt).

## 10. Hoạt họa

CSS thuần trong `index.css`, không thêm thư viện. Gắn class, không tự viết `@keyframes` mới nếu đã có loại tương tự.

| Class | Dùng cho |
|---|---|
| `vao-trang` | Đã gắn sẵn ở `<main>` — mỗi lần đổi trang |
| `hien-mo` | Nền mờ phía sau hộp thoại / ngăn kéo |
| `hop-vao` | Hộp thoại, form nổi |
| `truot-phai` / `truot-trai` | Ngăn chi tiết bên phải / menu bên trái |
| `noi-len` | Khung nổi từ một nút góc (chat) |
| `hien-dan` | Đặt trên **lưới cha** để các thẻ con hiện lần lượt (≤ 12 thẻ) |
| `moc-ngang` / `moc-dung` | Thanh / cột biểu đồ |
| `nay` | Huy hiệu số vừa đổi (đặt `key={so}` để chạy lại) |

Quy tắc:
- Vào 180–320ms, đường cong `var(--de-ra)`; hover/đổi màu 150ms (`transition`).
- Chỉ animate `opacity` và `transform`, không animate `width/height/top`.
- Không hoạt họa trên bảng dài / danh sách > 12 dòng.
- Máy bật "giảm chuyển động" → mọi hiệu ứng tự tắt (đã có quy tắc chung). Hoạt họa bằng JS phải tự kiểm `prefers-reduced-motion` và có đường dự phòng khi tab bị ẩn (xem `useDemLen`).

## 11. Điện thoại (< 768px)

- Thanh đáy `ThanhDay`: Trang chủ + tối đa 3 mục chính của phân hệ + nút tròn "Thêm" **ở giữa**. Mục chính khai báo trong `lib/phanHe.js` (`chinh: true`).
- Mọi chức năng còn lại vào bảng "Thêm" (trượt từ dưới lên).
- Không cuộn ngang trang. Bảng rộng: bọc `overflow-x-auto` + cột đầu dính trái; hoặc đổi sang danh sách thẻ.
- Hàng nút: nút chính giữ chữ, nút phụ chỉ biểu tượng.
- Kiểm ở 375px, 768px, 1440px trước khi xong.

## 12. Biểu đồ

- Dùng `CotNgang` (hạng mục) / `CotNgay` (theo ngày) trước khi nghĩ đến thư viện.
- Một chuỗi = một màu `accent-600`. Nhiều chuỗi: theo skill `dataviz` (chạy bộ kiểm bảng màu), có chú giải.
- Luôn có bảng số ẩn cho trình đọc màn hình (đã có trong `BieuDoCot`), tooltip khi rê / Tab.
- Không biểu đồ hai trục. Không số bịa.

## 13. Truy cập (bắt buộc)

- Viền focus thấy được (đã bật chung) — không `outline-none` nếu không thay bằng vòng khác.
- Nút biểu tượng: `aria-label`. Biểu tượng trang trí: `aria-hidden`.
- Tương phản chữ ≥ 4,5:1 (đừng dùng `slate-400` cho chữ thường nhỏ).
- Không truyền nghĩa chỉ bằng màu (trạng thái luôn có chữ).
- Hộp thoại: `role="dialog"`, `aria-modal`, Esc để đóng, bấm nền để đóng.

## 14. Biểu tượng

Chỉ dùng **lucide-react**, cỡ `size-4` (trong nút / dòng), `size-5` (tiêu đề thẻ), `size-6` (nút tròn). Không dùng emoji làm biểu tượng (kể cả ⚠ ✓).

## 15. Danh sách kiểm trước khi coi một màn là xong

- [ ] Dùng `DauTrang`, đường dẫn ≤ 3 cấp, một H1
- [ ] Không mã màu hex mới trong JSX; cỡ chữ trong thang mục 2
- [ ] Đủ 4 trạng thái: tải / trống / lỗi / thành công
- [ ] Bộ lọc qua `HopLoc`; tìm kiếm để ngoài
- [ ] ≤ 1 nút chính mỗi vùng; nút nguy hiểm có xác nhận
- [ ] Dữ liệu nhạy cảm bị che, xem phải bấm và ghi nhật ký
- [ ] 375px không cuộn ngang, nút đủ to; đã xem 768px và 1440px
- [ ] Bàn phím đi hết được; nút biểu tượng có nhãn
- [ ] Đã mở trên trình duyệt và nhìn tận mắt (không chỉ đọc mã)

## 16. Nợ giao diện hiện có (sửa dần)

Đo ngày 17/11/2026:

| Vấn đề | Hiện trạng | Hướng sửa |
|---|---|---|
| Thông báo thành công tự viết, nhiều kiểu | ≥ 5 chỗ chép tay class `border-[#a7f3d0] bg-[#ecfdf5]…` hoặc `bg-accent-50` | Tạo `ThongBao` (mau: `xanh` / `lam` / `vang`) trong `HuyHieu.jsx`, thay hết |
| Mã màu hex trong JSX | ~80 chỗ (chủ yếu màu trạng thái) | Thêm token `tot-*`, `chu-y-*`, `loi-*` vào `@theme`, dùng trong `Nhan`, `BaoLoi`, `ThongBao` |
| Cỡ chữ lẻ | 11 mức (9.5 → 15px) | Gộp 10.5→11, 11.5→12, 12.5→13, 13.5→14 khi sửa từng trang |
| Ô trống 4 kiểu | `py-8`/`py-10`/`p-8`/`p-10` | Tạo `TrongRong` (biểu tượng + câu + nút) |
| Xác nhận bằng `window.confirm` | 9 chỗ | Tạo `HopXacNhan` dựa trên `HopThoai` (nút `nut-huy`, gõ lại tên khi xoá vĩnh viễn) |
| Emoji làm biểu tượng | 2 chỗ (⚠) | Đổi sang `AlertTriangle` |
| Nút xoá vai trò lồng trong nút chọn (Phân quyền) | 1 chỗ | Tách thành hai nút cạnh nhau |
