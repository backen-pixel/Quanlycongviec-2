-- Hoàn tác 076: bỏ hàm và hai bảng nhãn (MẤT nhãn đã gắn). Chạy SAU khi hoàn tác 077 (ds_ban_ghi đọc ban_ghi_nhan).
begin;

drop function public.dat_nhan_ban_ghi(uuid, uuid[]);
drop function public.luu_module_nhan(uuid, jsonb);
drop table public.ban_ghi_nhan;
drop table public.module_nhan;

delete from public.schema_migrations where ten = '076_nhan_the';
commit;
