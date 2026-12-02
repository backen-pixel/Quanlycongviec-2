-- Hoàn tác 422 (mất các dòng sổ quyết định / rủi ro đã ghi).
begin;
drop function if exists public.quyen_du_an(uuid);
drop function if exists public.ghi_nhat_ky_du_an(uuid, text, text);
drop function if exists public.ds_nhat_ky_du_an(uuid);
drop function if exists public.kiem_deal_du_an(uuid);
drop table if exists public.du_an_nhat_ky;
commit;
