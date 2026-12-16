-- Hoàn tác 493: bỏ ghi_phat_sinh_dao, rut_han_theo_phat_sinh, hai trigger và cột dao_id / rut_han_luc (mất liên kết "đảo phát sinh nào";
--   hạn đã rút và phát sinh giảm đã ghi giữ nguyên).
begin;

drop trigger bao_xuong_phat_sinh_giam on public.ban_ghi_phat_sinh;
drop trigger chan_gia_han_phat_sinh_da_dao on public.ban_ghi_phat_sinh;
drop function public.bao_xuong_phat_sinh_giam();
drop function public.chan_gia_han_phat_sinh_da_dao();
drop function public.ghi_phat_sinh_dao(uuid, jsonb, uuid);
drop function public.rut_han_theo_phat_sinh(uuid, uuid[]);
drop index public.ban_ghi_phat_sinh_dao_uq;
alter table public.ban_ghi_phat_sinh drop column dao_id, drop column rut_han_luc;

commit;
