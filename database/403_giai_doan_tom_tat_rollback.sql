-- Hoàn tác 403: bỏ 5 giai đoạn tóm tắt (tên và cờ đã đặt mất theo cột).
begin;
drop function if exists public.giai_doan_du_an(uuid);
drop function if exists public.luu_giai_doan_tt(uuid, text[], jsonb);
drop function if exists public.gd_tt_pipeline(uuid);
drop function if exists public.ten_gd_tt(uuid);
alter table public.module_buoc drop column if exists giai_doan_tt;
alter table public.module drop column if exists ten_giai_doan_tt;
commit;
