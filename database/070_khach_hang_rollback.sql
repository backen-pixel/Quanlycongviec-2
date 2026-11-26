-- Hoàn tác 070 (chạy sau khi đã hoàn tác 071, 072 — chúng dùng sdt9). Không đụng dữ liệu.
begin;
drop function if exists public.chi_tiet_doi_tac(uuid);
drop function if exists public.ds_doi_tac(uuid, text, jsonb, int, int);
drop index if exists public.doi_tac_sdt9_idx;
drop function if exists public.sdt9(text);
delete from public.schema_migrations where ten = '070_khach_hang';
commit;
