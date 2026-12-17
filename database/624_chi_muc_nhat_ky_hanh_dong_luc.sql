-- 624: chỉ mục nhat_ky (hanh_dong, luc desc) cho các câu lọc theo loại hành động rồi theo thời gian.
--   Dùng ở: Trang chủ (GET /tong-quan: đếm đăng nhập / đăng nhập sai hôm nay, đăng nhập 14 ngày) và trang Nhật ký truy cập
--   (GET /nhat-ky?loai=dang_nhap | dang_nhap_sai, sắp theo luc giảm dần).
--   Đo trên CSDL dev 17/12 (chỉ đọc, 22.651 dòng, vai quản trị): các câu này đang đi nhat_ky_luc_idx rồi lọc hanh_dong (14 ngày: bỏ 12.515 dòng
--   để lấy 114), riêng loai=dang_nhap_sai quét cả bảng rồi sắp. Hôm nay còn nhanh vì bảng nhỏ; nhat_ky lớn nhanh (mỗi lần xem / sửa một dòng)
--   nên số dòng phải bỏ tăng theo cả bảng, còn với chỉ mục này chỉ tăng theo số lần đăng nhập.
--   KHÔNG giải quyết: điều kiện RLS vẫn chạy trên từng dòng khớp (~1,3 ms / dòng trên dev) — đó là phần chính của thời gian hiện nay.
--   Không đụng trigger, policy, hàm quyền của nhat_ky. SIẾT / NỚI: không. Hoàn tác: 624_chi_muc_nhat_ky_hanh_dong_luc_rollback.sql.
--   Lưu ý khi áp: create index thường khoá ghi nhat_ky trong lúc dựng (dev 22 nghìn dòng: dưới một giây).
begin;

create index nhat_ky_hanh_dong_luc_idx on public.nhat_ky (hanh_dong, luc desc);

commit;
