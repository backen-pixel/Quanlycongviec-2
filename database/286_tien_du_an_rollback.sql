-- Hoàn tác 286: bỏ hàm đọc tiền dự án (không có bảng, không có dữ liệu để mất).
begin;
drop function public.tien_du_an(uuid);
commit;
