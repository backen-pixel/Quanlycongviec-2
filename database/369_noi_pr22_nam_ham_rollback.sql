-- Hoàn tác 369: phục hồi 8 hàm (ds_ban_ghi, chuyen_lead_noi_bo, chuyen_buoc, luong_den, tao_the_khach, gop_doi_tac, duoc_vao_kenh, sua_ban_ghi) về ĐÚNG trạng thái thực tế
--   ngay trước 369 (định nghĩa pg_get_functiondef + quyền thực thi PUBLIC / anon / authenticated), đọc từ bảng sao_luu_369.ham do 369 lưu.
--   Không phụ thuộc thứ tự chạy số: CSDL đã chạy 195 rồi 183 thì lui về bản đang chạy đó; trước 369 không có bản 2 tham số thì không dựng lại.
--   Bản chữ ký chỉ có sau 369 bị drop. KHÔNG hoàn tác phần quyền thực thi mục 6 (thay_hang_hoa, tao_the_san_xuat, kpi_nhat_ky_moi):
--   mở lại là mở lỗ, giữ nguyên đã revoke. Lui xong xoá schema sao_luu_369 (chỉ lui được một lần).
begin;

select sao_luu_369.lui();
drop schema sao_luu_369 cascade;

delete from public.schema_migrations where ten = '369_noi_pr22_nam_ham';
commit;
