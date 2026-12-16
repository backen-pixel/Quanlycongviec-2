-- Hoàn tác 440. Mất cờ gap của các tin đã có (nội dung tin giữ nguyên).
begin;
drop function if exists public.danh_dau_thong_bao_du_an(uuid);
drop function if exists public.thong_bao_du_an(uuid);
drop function if exists public.nhom_thong_bao(uuid);
drop trigger if exists dat_gap on public.thong_bao;
drop function if exists public.thong_bao_dat_gap();
alter table public.thong_bao drop column if exists gap;
commit;
