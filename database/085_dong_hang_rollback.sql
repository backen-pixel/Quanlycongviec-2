-- HOÀN TÁC 085: bỏ dòng hàng trên thẻ và khoá "chung_tu" (giá trị thẻ đã tính từ dòng hàng giữ nguyên). Chạy sau 086_rollback.
begin;

drop function public.luu_dong_ban_ghi(uuid, jsonb);
drop function public.ds_dong_ban_ghi(uuid);
drop table public.ban_ghi_dong;
update public.module set chuc_nang = chuc_nang - 'chung_tu' where ma = 'crm';
update public.module_mau set chuc_nang = chuc_nang - 'chung_tu' where ma = 'crm';
delete from public.schema_migrations where ten = '085_dong_hang';

commit;
