-- Hoàn tác 611: bỏ hai hàm và bảng đánh dấu xác nhận (mất các dấu xác nhận đã ghi; không đụng khoản thu, không đổi số tiền nào).
drop function if exists public.ds_xac_nhan_khoan_thu(uuid);
drop function if exists public.xac_nhan_khoan_thu(uuid, boolean);
drop table if exists public.khoan_thu_xac_nhan;
