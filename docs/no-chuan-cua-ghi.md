# Nợ chuẩn: cửa ghi chuẩn (T-454 K7, ADR-QLCV2-02 §5.1, đặc tả QLCV2-B1-cua-ghi-chuan.md)

Chuẩn (migration 367): mỗi cửa ghi nghiệp vụ nhận `request_id` (chống ghi trùng; gửi lại → kết quả cũ, `lap_lai: true`) và `version`
(lệch → `PT409` / HTTP 409 `ma: LECH_PHIEN_BAN`), khoá dòng + kiểm quyền / công ty ở server trước khi trả kết quả cũ, ghi nhật ký
(`nhat_ky.request_id`, `version_truoc`, `version_sau`) trong cùng giao dịch, trả `{ id, version, trang_thai, lap_lai }`.
Mẫu: `tinh_ky_luong`, `sua_phieu_luong`, `chot_ky_luong`, `mo_chot_ky_luong` (database/367). Hàm tiện ích: `toi_hoac_chan`,
`yeu_cau_bat_dau`, `yeu_cau_xong`, `nem_lech_phien_ban`; trigger `giu_version`. Backend: `helpers/cuaGhi.js` (`docCuaGhi`, `goiCuaGhi`
có đồng hồ chặn 10 giây), `helpers/loiSupabase.js` trả `{ loi, ma }` (mã ở HINT của SQL).

Quy tắc ADR §5.1: **mã mới theo chuẩn; mã cũ sửa khi đụng tới**, trừ nhóm hồi tố có chủ đích (lương, ma trận quyền).

## Đã chuyển (367)
- Nhóm lương (K7): `tinh_ky_luong`, `sua_phieu_luong`, `chot_ky_luong`, `mo_chot_ky_luong` (chốt kỳ, phiếu lương).
- Ma trận quyền (K7b, mục 8): `luu_vai_tro`, `dat_quyen_vai_tro`, `xoa_vai_tro`, `dat_quyen_rieng`. Phiên bản = số phiên bản lớn nhất của HST
  trong `ma_tran_phien_ban` (GET `/api/phan-quyen` trả `version`). `yeu_cau_ghi.cong_ty_id` trống cho việc cấp HST. Route
  `POST /phan-quyen/:hst` (thêm + "chép từ") gọi 2 cửa: cửa thứ hai dùng request_id con tất định (`requestIdCon`), phiên bản = kết quả cửa thứ nhất.

## Nợ chuẩn (chưa chuyển; sửa khi đụng tới)
Hàm DEFINER ghi mở cho `authenticated` lúc 367 (đếm bằng PGlite). Chưa có `request_id` / `version`.

| Miền | Hàm |
|---|---|
| Lương / hồ sơ tiền (ngoài nhóm chốt kỳ / phiếu) | `ghi_rieng_tu`, `luu_nguoi_phu_thuoc`, `xoa_nguoi_phu_thuoc` |
| Nghỉ phép | `gui_don_nghi`, `duyet_don_nghi`, `huy_don_nghi` |
| Thẻ / bản ghi module | `tao_ban_ghi`, `sua_ban_ghi`, `chuyen_buoc` (giữ chữ ký cũ chạy song song khi chuyển, đặc tả mục 9 câu 6), `binh_luan_ban_ghi`, `dat_nguoi_ban_ghi`, `gan_doi_tac`, `gan_goc_ban_ghi`, `go_goc_ban_ghi`, `chuyen_lead_cong_ty` |
| Luồng duyệt / module | `luu_luong`, `phat_hanh_luong`, `duyet_luong`, `luu_module`, `dat_chuc_nang_module`, `luu_khoi`, `dat_khoi`, `xoa_khoi` |
| Tổ chức / nhân sự | `tao_cong_ty`, `tao_nhan_vien`, `chuyen_cong_tac`, `chuyen_han_cong_ty`, `cho_nghi_viec`, `xac_nhan_chinh_thuc`, `luu_chuc_danh`, `them_quan_tri_hst`, `bo_quan_tri_hst`, `dat_ai_cong_ty` |
| Tài khoản | `de_nghi_khoa_tai_khoan`, `duyet_khoa_tai_khoan`, `huy_de_nghi_khoa_tai_khoan`, `khoa_khan_tai_khoan`, `da_doi_mat_khau` |
| Đối tác | `luu_doi_tac` |
| Kênh / hộp thư / tự động | `gui_tin_khach`, `hop_thu_da_doc`, `go_ket_noi_kenh`, `dat_so_huu_ket_noi`, `dat_tu_dong_ket_noi`, `dat_chay_tu_dong`, `tin_vao_chay_lai`, `app_kenh_xoa` |
| Chat | `gui_tin_nhan`, `thu_hoi_tin`, `ghim_tin`, `tha_cam_xuc`, `tao_nhom_chat`, `mo_chat_truc_tiep`, `them_vao_nhom`, `bo_khoi_nhom`, `doi_ten_nhom`, `danh_dau_da_doc` |
| Báo cáo ngày | `bcn_luu`, `bcn_luu_mau`, `bcn_nhan_xet` |
| Ẩn danh (quyền xoá dữ liệu cá nhân) | `an_danh_hoa`, `an_danh_khach` |

Không tính là cửa ghi nghiệp vụ (đọc có ghi nhật ký XEM / đánh dấu đã đọc / phiên đăng nhập): `xem_ky_luong`, `xem_rieng_tu`, `xem_thue`,
`xem_ho_so_ca_nhan`, `bcn_xem`, `bcn_cua_toi`, `chi_tiet_ban_ghi`, `ds_ban_ghi`, `ds_hoi_thoai`, `danh_dau_thong_bao`, `ghi_dang_nhap`, `ghi_dang_xuat`.

## Nợ khác của K7
Cổng trước deploy (ca đồng thời AC 7/8 + T0-a), có kịch bản chạy ngay: `docs/kiem-truoc-deploy-367.md`.
- Ca đồng thời (AC 7, 8: hai kết nối cùng `request_id` / cùng `version`) chưa chạy: PGlite một phiên; chạy ở CI-PG.
- Phép thử T0-a (PostgREST thật trả `code: PT409`, HTTP 409, một lượt, < 5 giây) chưa chạy: cần CSDL thử QLCV-2 hoặc `supabase start`.
  Phải chạy trước khi miền tiền dùng cửa ghi. Trượt → đổi hằng trong `nem_lech_phien_ban()` sang `TB409` (backend đã ánh xạ sẵn).
- `mo_chot_ky_luong` vẫn ghi lý do chữ tự do vào `nhat_ky.ly_do` (đã chặn SĐT / email / CCCD bằng trigger 364); chặng 2: sổ chỉ giữ mã.
- Cửa đọc `nhat_ky_ban_ghi` theo khuôn (trần + `next`) chưa làm: `ban_ghi` chưa chuyển sang khuôn.
