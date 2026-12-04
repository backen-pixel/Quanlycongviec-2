-- Hoàn tác 487: bỏ hàm báo quản lý đề nghị chờ lâu, danh sách deal không người giữ, cột leo_thang_luc. Thông báo đã gửi giữ nguyên.
begin;

drop function if exists public.nhac_de_nghi_cho();
drop function if exists public.deal_khong_nguoi_giu(uuid);
alter table public.de_nghi_doi_han drop column if exists leo_thang_luc;

delete from public.schema_migrations where ten = '487_de_nghi_leo_thang';

commit;
