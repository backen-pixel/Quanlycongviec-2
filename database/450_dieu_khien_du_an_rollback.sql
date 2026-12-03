-- Hoàn tác 450: bỏ hàm đọc của bảng điều khiển dự án. Không có dữ liệu nào bị mất.
begin;
drop function if exists public.dieu_khien_du_an(uuid);
commit;
