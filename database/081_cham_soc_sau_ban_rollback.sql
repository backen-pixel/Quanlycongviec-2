-- Hoàn tác 081: bỏ ba hàm, bảng ban_ghi_cham_soc (mất lịch sử chăm sóc) và cột module.cham_soc_ngay.
begin;

drop function public.ds_cham_soc(uuid, uuid);
drop function public.danh_dau_cham_soc(uuid, text);
drop function public.dat_cham_soc_ngay(uuid, int);
drop table public.ban_ghi_cham_soc;
alter table public.module drop column cham_soc_ngay;
delete from public.schema_migrations where ten = '081_cham_soc_sau_ban';
commit;
