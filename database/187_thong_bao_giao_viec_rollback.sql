-- HOÀN TÁC 187: thôi báo khi giao việc / đổi người phụ trách (thông báo đã gửi vẫn còn).
begin;
drop trigger bao_doi_phu_trach on public.ban_ghi;
drop trigger bao_giao_viec on public.ban_ghi_viec;
drop function public.bao_doi_phu_trach();
drop function public.bao_giao_viec();
delete from public.schema_migrations where ten = '187_thong_bao_giao_viec';
commit;
