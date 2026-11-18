# 12 — Khối và Marketing chung

Lập 18/11/2026; anh đã chốt đề xuất. Migration `031_khoi_marketing_chung.sql`. Tài liệu này **thay mục "công ty bật module"
của 020**.

## Vì sao sửa

Migration 020 hiểu "khối" của QLCV1 thành *công ty bật / tắt từng module* (`cong_ty_module`). Như vậy là sai. Ở QLCV1, công ty
thuộc khối (Kinh doanh, Sản xuất, VC–Lắp đặt), và **khối quyết định module**. Một công ty có thể kiêm nhiều khối; ví dụ Phúc Đạt
và Vạn Phú Thành đều kiêm thêm VC–Lắp đặt.

Anh muốn thêm: **Marketing là khối chung, nơi nhận dữ liệu đầu vào**. QLCV1 chưa có điều này: ở đó lead vào thẳng một công ty
theo Trang; Trang chưa gắn công ty thì lead bị bỏ, và muốn chuyển lead thì admin làm tay.

## Cấu trúc

```
Hệ sinh thái
 ├─ Marketing (chung)        module: Marketing     đơn vị: "Marketing chung" (cong_ty loai 'chung')
 │     Trang Facebook / Zalo OA / web nối vào đây → thẻ lead → "Chuyển cho công ty"
 ├─ Khối Kinh doanh          module: CRM           công ty: PD, VPT…
 ├─ Khối Sản xuất            module: Sản xuất      công ty: PD, Hucabi, Metalla…
 └─ Khối Vận chuyển – Lắp đặt module: LĐVC
```

| Bảng / hàm | Vai trò |
|---|---|
| `khoi` | Khối của một HST. `loai` là `chuc_nang` hoặc `chung` (mỗi HST đúng một khối chung) |
| `khoi_module`, `cong_ty_khoi` | Khối dùng module nào; công ty thuộc khối nào (một công ty thuộc được nhiều khối) |
| `cong_ty_module` | **Tự tính** = hợp các module của mọi khối công ty thuộc. Không sửa tay. Phân quyền và RLS cũ giữ nguyên |
| `cong_ty.loai = 'chung'` | Đơn vị Marketing chung. Đội Marketing là thành viên đơn vị này, nên dùng lại nguyên phân quyền 6 cấp |
| `chuyen_lead_cong_ty()` | Tạo thẻ CRM ở công ty nhận, chép khách sang (trùng SĐT thì dùng lại), nối liên kết, chuyển thẻ gốc sang thắng, báo quản lý công ty nhận |
| `hoi_thoai_cua_the()` | Công ty nhận xem được hội thoại khách đã nói với Marketing |

**Mặc định:**
- HST mới: có sẵn 4 khối và đơn vị Marketing chung.
- Công ty mới: tự vào mọi khối chức năng, giữ thói quen cũ "tạo công ty là có CRM / Sản xuất / LĐVC". Công ty mới **không** vào khối chung.
- Module tự tạo: không tự vào khối nào; quản trị HST gán.

**Chuyển dữ liệu cũ:**
- Công ty đang dùng module X thì vào khối của X.
- Mỗi module tự tạo thành một khối riêng.
- Migration tự kiểm và dừng nếu có công ty bị mất module. Đã thử trên bản sao giống DB thật: không công ty nào mất module.

## Giao diện

- **Quy trình → Khối:** xem và sửa khối (module, công ty), tạo và xoá khối. Form Sửa module không còn ô "công ty dùng".
- **Marketing → thẻ → "Chia lead cho công ty":** chọn công ty kinh doanh thuộc khối có CRM. Cần quyền chốt thẻ.
- **Marketing › Mạng xã hội** (`/modules/marketing/social`): tab Facebook (nối Trang, hội thoại gần đây), tab Zalo (chưa có). Dùng ở đơn vị Marketing chung.

## Chưa làm

- Luồng canvas tự chia lead theo điều kiện (ví dụ theo khu vực, theo sản phẩm); hiện chia bằng tay.
- Chuyển Trang Facebook đã nối với một công ty thường sang Marketing chung (hiện chưa có Trang nào nối).
- Đơn vị chung đang hiện trong ô chọn công ty, giống một công ty. Có thể cần đổi nhãn hoặc biểu tượng.
