-- Hoàn tác 272: bỏ hàm kế hoạch xưởng và hai cột (mất ngày xong kế hoạch + sức làm đã xếp).
begin;
drop function public.dat_suc_lam(uuid, int);
drop function public.dat_ngay_xong_kh(uuid, date);
drop function public.ke_hoach_xuong(uuid, date, date);
drop function public.han_xuong(uuid);
alter table public.cong_ty_module drop column suc_lam_ngay;
alter table public.ban_ghi drop column ngay_xong_kh;
commit;
