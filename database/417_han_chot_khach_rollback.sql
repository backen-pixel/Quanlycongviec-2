-- Hoàn tác 417: bỏ hạn chốt của khách (bảng + hàm). Các mốc đã ghi mất theo.
begin;
drop function if exists public.nhac_han_chot_khach();
drop function if exists public.xoa_han_chot_khach(uuid);
drop function if exists public.luu_han_chot_khach(uuid, uuid, text, date, boolean);
drop function if exists public.ds_han_chot_khach(uuid);
drop table if exists public.han_chot_khach;
commit;
