-- Hoàn tác 285: bỏ hàm đọc chi tiết dự án (không có dữ liệu để mất).
begin;
drop function public.chi_tiet_du_an(uuid);
commit;
