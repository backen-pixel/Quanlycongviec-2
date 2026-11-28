-- Hoàn tác 369: phục hồi 6 hàm (ds_ban_ghi, chuyen_lead_noi_bo, luong_den, tao_the_khach, duoc_vao_kenh, nhac_viec_phat_sinh), bỏ trigger khoa_dong_hang_the_ket_thuc về ĐÚNG trạng thái thực tế
--   ngay trước 369 (định nghĩa pg_get_functiondef + toàn bộ ACL proacl, kể cả quyền cấp riêng cho vai khác), đọc từ bảng sao_luu_369.ham do 369 lưu.
--   Không phụ thuộc thứ tự chạy số: CSDL đã chạy 195 rồi 183 thì lui về bản đang chạy đó; trước 369 không có bản 2 tham số thì không dựng lại.
--   Bản chữ ký chỉ có sau 369 bị drop. KHÔNG hoàn tác phần quyền thực thi mục 6 (thay_hang_hoa, kpi_nhat_ky_moi):
--   mở lại là mở lỗ, giữ nguyên đã revoke. Lui xong xoá schema sao_luu_369 (chỉ lui được một lần).
begin;

select sao_luu_369.lui();
drop trigger if exists khoa_dong_hang_the_ket_thuc on public.ban_ghi_dong;
drop function if exists public.khoa_dong_hang_the_ket_thuc();
alter table public.thong_bao drop column if exists viec_id;   -- cột chống lặp nhắc việc do 369 thêm
drop schema sao_luu_369 cascade;

delete from public.schema_migrations where ten = '369_noi_pr22_nam_ham';
commit;
