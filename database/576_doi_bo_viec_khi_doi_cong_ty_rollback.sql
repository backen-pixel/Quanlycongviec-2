-- Hoàn tác 576: bỏ trigger đổi bộ việc khi thẻ đổi công ty. Việc / bộ đã gỡ không về lại.
begin;
drop trigger if exists doi_viec_khi_doi_cong_ty on public.ban_ghi;
drop function if exists public.doi_viec_khi_doi_cong_ty();
commit;
