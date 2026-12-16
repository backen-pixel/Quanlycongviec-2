-- Hoàn tác 561: bỏ hai hàm chỉ đọc của trang Kế toán.
begin;
drop function public.ke_toan_phai_thu(uuid);
drop function public.ke_toan_lai_gop(uuid);
delete from public.schema_migrations where ten = '561_ke_toan_phai_thu_lai_gop';
commit;
