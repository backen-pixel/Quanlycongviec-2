-- HOÀN TÁC 189: bỏ hàm của trang "Việc của tôi" (gỡ route /viec-cua-toi và trang frontend cùng lúc).
begin;
drop function public.viec_cua_toi(uuid);
delete from public.schema_migrations where ten = '189_viec_cua_toi';
commit;
