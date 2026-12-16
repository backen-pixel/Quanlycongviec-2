-- Hoàn tác 289: bỏ hàm đọc vật tư của Tổng quan dự án (không có bảng, không có dữ liệu để mất).
begin;
drop function public.tong_quan_vat_tu(uuid);
commit;
