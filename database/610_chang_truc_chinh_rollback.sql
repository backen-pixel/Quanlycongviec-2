-- Lui 610: bỏ hàm đếm, hàm lưu và cột cờ chặng trục chính (mất các cờ đã đặt).
drop function if exists public.dem_chang_truc(uuid);
drop function if exists public.luu_chang_truc(uuid, jsonb);
alter table public.module_buoc drop column if exists chang_truc;
