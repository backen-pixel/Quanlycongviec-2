-- Hoàn tác 290: bỏ hàm đọc tiền gộp của Tổng quan dự án (không có bảng, không có dữ liệu để mất).
begin;
drop function public.tien_cac_du_an(uuid);
commit;
