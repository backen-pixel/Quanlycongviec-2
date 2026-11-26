-- Hoàn tác 238: bỏ ba hàm (pipeline đã xoá / đã chép không khôi phục).
begin;
drop function public.xoa_pipeline(uuid);
drop function public.sao_chep_pipeline(uuid, uuid, uuid, text);
drop function public.dua_the_ve_pipeline(uuid, uuid, text);
delete from public.schema_migrations where ten = '238_xoa_sao_chep_pipeline';
commit;
