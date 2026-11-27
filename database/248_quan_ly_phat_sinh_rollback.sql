-- Gỡ 248: bỏ hàm trang Quản lý phát sinh.
begin;
drop function if exists public.nhac_viec_phat_sinh(uuid);
drop function if exists public.ds_phat_sinh(uuid, uuid);
commit;
