-- Hoàn tác 359: bỏ trigger chặn sửa / xoá nhật ký, hàm chặn, và bảng dấu giao dịch public._cho_sua_nhat_ky.
--   LƯU Ý THỨ TỰ: bốn hàm ngoại lệ (an_danh_hoa, an_danh_khach, chuyen_nhat_ky_ca_nhan_cu, chuyen_nhat_ky_ban_ghi_cu) và gop_doi_tac (369) ghi dấu vào bảng này;
--   trước khi chạy file này phải trả chúng về bản trước (chạy lại phần create or replace của 351 / 354 / 356 và bản 071 của gop_doi_tac, hoặc chạy lui 369 trước),
--   nếu không các hàm đó lỗi vì thiếu bảng dấu. Cột cong_ty_id của nhat_ky không đổi ở 359 nên không cần lui.
begin;

drop trigger if exists bat_cong_ty on public.nhat_ky;
drop trigger if exists chan_sua_xoa on public.nhat_ky;
drop trigger if exists chan_rong on public.nhat_ky;
drop trigger if exists chan_sua_xoa on public.luong_nhat_ky;
drop trigger if exists chan_rong on public.luong_nhat_ky;
drop trigger if exists chan_sua_xoa on public.tu_dong_nhat_ky;
drop trigger if exists chan_rong on public.tu_dong_nhat_ky;
drop trigger if exists chan_sua_xoa on public.nhat_ky_tien;
drop trigger if exists chan_rong on public.nhat_ky_tien;
drop trigger if exists chan_sua_xoa on public.nhat_ky_ca_nhan;
drop trigger if exists chan_rong on public.nhat_ky_ca_nhan;
drop trigger if exists chan_sua_xoa on public.nhat_ky_ban_ghi_noi_dung;
drop trigger if exists chan_rong on public.nhat_ky_ban_ghi_noi_dung;
drop function if exists public.chan_sua_nhat_ky();
drop function if exists public.bat_cong_ty_nhat_ky();
drop table if exists public._cho_sua_nhat_ky;

delete from public.schema_migrations where ten = '359_nhat_ky_khong_xoa';
commit;
