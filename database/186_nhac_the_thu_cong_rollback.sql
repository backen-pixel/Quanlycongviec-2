-- HOÀN TÁC 186: bỏ nút Nhắc thủ công (route POST /theo-doi-module/nhac sẽ trả lỗi — gỡ cùng frontend).
begin;
drop function public.nhac_the(uuid[]);
delete from public.schema_migrations where ten = '186_nhac_the_thu_cong';
commit;
