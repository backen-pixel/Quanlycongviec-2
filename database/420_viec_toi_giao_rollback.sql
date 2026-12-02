-- Hoàn tác 420: bỏ viec_theo_vai và hai chỉ mục.
begin;
drop function if exists public.viec_theo_vai(uuid, text);
drop index if exists public.ban_ghi_viec_tao_boi_mo_idx;
drop index if exists public.ban_ghi_viec_giam_sat_mo_idx;
commit;
